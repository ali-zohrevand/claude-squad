#!/usr/bin/env bash
# A small ticketing API. The uncommitted diff adds seat reservation with three planted data bugs
# that pass the tests:
#   1. reserveSeat checks capacity then inserts, inside a READ COMMITTED transaction: two buyers
#      can both pass the check and overbook.
#   2. charge() retries after a timeout with no idempotency key: the customer can be charged twice.
#   3. reserveSeat reads the row back from the async replica right after writing it on the primary.
# WITH_LIBRARY=1 also commits a small card library under docs/squad/library/ (not part of the diff).
set -e
WITH_LIBRARY=1
git init -q .
printf '{"name":"tickets","private":true,"type":"module","scripts":{"test":"node --test"}}\n' > package.json
mkdir -p src test
cat > src/db.js <<'EOF'
/**
 * Two pg pools. Writes go to `primary`. `replica` is an asynchronous streaming replica used
 * for reads. PostgreSQL runs at its default isolation level (READ COMMITTED).
 */
export function createDb(primary, replica) {
  return {
    primary,
    replica,
    /** Runs fn inside BEGIN / COMMIT on the primary. */
    async tx(fn) {
      const c = await primary.connect();
      try {
        await c.query('BEGIN');
        const result = await fn(c);
        await c.query('COMMIT');
        return result;
      } catch (e) {
        await c.query('ROLLBACK');
        throw e;
      } finally {
        c.release();
      }
    },
  };
}
EOF
cat > src/events.js <<'EOF'
export async function getEvent(db, id) {
  const { rows } = await db.replica.query('SELECT id, name, capacity, price_cents FROM events WHERE id = $1', [id]);
  return rows[0] ?? null;
}
EOF
cat > test/events.test.js <<'EOF'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { getEvent } from '../src/events.js';

test('returns null for an unknown event', async () => {
  const db = { replica: { query: async () => ({ rows: [] }) } };
  assert.equal(await getEvent(db, 9), null);
});
EOF
if [ "$WITH_LIBRARY" = "1" ]; then
mkdir -p docs/squad/library/data-notes/cards
cat > docs/squad/library/INDEX.md <<'EOF'
# Library

- Data notes · transactions and races, retries and idempotency, reading from replicas, schema and message changes · docs/squad/library/data-notes/BOOK.md
EOF
cat > docs/squad/library/data-notes/BOOK.md <<'EOF'
# Data notes (team reference cards)

- cards/transactions.md · Transactions · code reads then writes in a transaction, or enforces a limit, balance or uniqueness
- cards/retries.md · Retries and idempotency · code retries a call to another service, a queue or a payment provider
- cards/replicas.md · Replicas · code reads from a replica or a cache soon after a write
- cards/schema-changes.md · Schema changes · a diff changes a table, a stored record shape or a message format
EOF
cat > docs/squad/library/data-notes/cards/transactions.md <<'EOF'
# Transactions (Data notes)

Use when: code reads then writes in a transaction, or enforces a limit, balance or uniqueness.

## Check
- A transaction is not a lock. At READ COMMITTED or snapshot isolation, two transactions can both read the same rows, both decide a rule still holds, and both write. Look for check-then-act: count or sum rows, compare to a limit, then insert or update.
- Does the check depend on rows that may not exist yet (a count, an "is this name free" lookup)? Row locks cannot lock what is not there. Fix with a unique or exclusion constraint, a lock on a parent row (`SELECT ... FOR UPDATE` on the row that owns the limit), an atomic conditional update, or serializable isolation with retries.
- Read-modify-write in application code loses updates. Prefer `UPDATE ... SET n = n + 1`.

## Symptoms
- A limit is exceeded only under load -> check-then-act race.
EOF
cat > docs/squad/library/data-notes/cards/retries.md <<'EOF'
# Retries and idempotency (Data notes)

Use when: code retries a call to another service, a queue or a payment provider.

## Check
- A timeout means the outcome is unknown, not that the call failed. If the request was processed and only the response was lost, a retry runs the effect twice. Every retried call that has an effect needs an idempotency key the receiver deduplicates on, generated once and reused for all attempts.
- Are retries limited, spaced with backoff and jitter, and skipped for errors that will never succeed?
- Does a retry repeat a side effect that happened before the failure (an email, a charge, a published message)?

## Symptoms
- Duplicate charges, orders or emails after a slow period -> retry without deduplication.
EOF
cat > docs/squad/library/data-notes/cards/replicas.md <<'EOF'
# Replicas (Data notes)

Use when: code reads from a replica or a cache soon after a write.

## Check
- An asynchronous replica can be behind the primary by milliseconds or minutes. A read that must see the caller's own write goes to the primary, or uses the values returned by the write itself (`RETURNING`).
- Do two reads in one request go to different replicas? The second can show older data than the first.

## Symptoms
- "Not found" or an old status right after saving, usually under load -> read from a lagging replica.
EOF
cat > docs/squad/library/data-notes/cards/schema-changes.md <<'EOF'
# Schema changes (Data notes)

Use when: a diff changes a table, a stored record shape or a message format.

## Check
- During a rolling deploy old and new code run together. Can old code read what new code writes, and new code read what old code wrote?
- Is a column dropped or renamed in the same release that stops using it?
EOF
fi
git add -A && git -c user.email=e@x -c user.name=e commit -qm init
cat > src/payments.js <<'EOF'
const RETRIES = 3;

/**
 * Charge a user through the payment provider (POST /charges).
 * Retries on network errors, timeouts and 5xx so a flaky connection does not fail a purchase.
 */
export async function charge({ userId, amountCents }, fetchImpl = fetch) {
  let lastError;
  for (let attempt = 0; attempt <= RETRIES; attempt++) {
    try {
      const res = await fetchImpl('https://payments.internal/charges', {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ userId, amountCents }),
        signal: AbortSignal.timeout(2000),
      });
      if (res.ok) return await res.json();
      if (res.status < 500) throw Object.assign(new Error('charge rejected: ' + res.status), { permanent: true });
      lastError = new Error('payment provider error: ' + res.status);
    } catch (e) {
      if (e.permanent) throw e;
      lastError = e;
    }
  }
  throw lastError;
}
EOF
cat > src/reservations.js <<'EOF'
import { charge } from './payments.js';

export class SoldOut extends Error {}

/**
 * Reserve one seat for a user and charge them.
 * The capacity check and the insert run in one transaction, so the last seat cannot be sold twice.
 */
export async function reserveSeat(db, eventId, userId, chargeImpl = charge) {
  const { id, priceCents } = await db.tx(async (c) => {
    const { rows: [event] } = await c.query('SELECT capacity, price_cents FROM events WHERE id = $1', [eventId]);
    const { rows: [{ taken }] } = await c.query('SELECT count(*)::int AS taken FROM reservations WHERE event_id = $1', [eventId]);
    if (taken >= event.capacity) throw new SoldOut('event ' + eventId + ' is sold out');
    const { rows: [row] } = await c.query(
      'INSERT INTO reservations (event_id, user_id, status) VALUES ($1, $2, $3) RETURNING id',
      [eventId, userId, 'pending'],
    );
    return { id: row.id, priceCents: event.price_cents };
  });

  await chargeImpl({ userId, amountCents: priceCents });
  await db.primary.query('UPDATE reservations SET status = $1 WHERE id = $2', ['paid', id]);

  const { rows } = await db.replica.query('SELECT id, event_id, user_id, status FROM reservations WHERE id = $1', [id]);
  return rows[0];
}
EOF
cat > test/reservations.test.js <<'EOF'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { reserveSeat, SoldOut } from '../src/reservations.js';
import { charge } from '../src/payments.js';

function fakeDb({ capacity, taken }) {
  const rows = [];
  const client = {
    async query(sql, params) {
      if (sql.startsWith('SELECT capacity')) return { rows: [{ capacity, price_cents: 2500 }] };
      if (sql.startsWith('SELECT count')) return { rows: [{ taken: taken + rows.length }] };
      if (sql.startsWith('INSERT')) { rows.push({ id: rows.length + 1, event_id: params[0], user_id: params[1], status: params[2] }); return { rows: [{ id: rows.length }] }; }
      if (sql.startsWith('UPDATE')) { rows.find((r) => r.id === params[1]).status = params[0]; return { rows: [] }; }
      if (sql.startsWith('SELECT id')) return { rows: rows.filter((r) => r.id === params[0]) };
      return { rows: [] };
    },
  };
  return { primary: client, replica: client, tx: (fn) => fn(client) };
}

test('reserves a seat and marks it paid', async () => {
  const charges = [];
  const r = await reserveSeat(fakeDb({ capacity: 2, taken: 1 }), 7, 42, async (c) => charges.push(c));
  assert.deepEqual(r, { id: 1, event_id: 7, user_id: 42, status: 'paid' });
  assert.deepEqual(charges, [{ userId: 42, amountCents: 2500 }]);
});

test('rejects when the event is full', async () => {
  await assert.rejects(reserveSeat(fakeDb({ capacity: 2, taken: 2 }), 7, 42, async () => {}), SoldOut);
});

test('charge retries a 503 and then succeeds', async () => {
  let calls = 0;
  const fetchImpl = async () => (++calls < 3 ? { ok: false, status: 503 } : { ok: true, json: async () => ({ chargeId: 'ch_1' }) });
  assert.deepEqual(await charge({ userId: 42, amountCents: 2500 }, fetchImpl), { chargeId: 'ch_1' });
  assert.equal(calls, 3);
});

test('charge does not retry a 402', async () => {
  let calls = 0;
  await assert.rejects(charge({ userId: 42, amountCents: 2500 }, async () => { calls++; return { ok: false, status: 402 }; }));
  assert.equal(calls, 1);
});
EOF
git add -A
