#!/usr/bin/env bash
# A small catalogue service with a team card library under docs/squad/library/. The feature asked
# for (index sync plus change events) matches two of the four cards, so the plan phase must open
# them and say which decision they shaped. The cards are original notes, not text from any book.
set -e
git init -q .
printf '{"name":"catalogue","private":true,"type":"module","scripts":{"test":"node --test"}}\n' > package.json
mkdir -p src test docs/squad/library/data-notes/cards
cat > src/infra.js <<'EOF'
/**
 * db.primary - PostgreSQL primary. db.replica - asynchronous replica for reads.
 * search     - search cluster client: search.index(doc) replaces the document with that id.
 * queue      - at-least-once queue: queue.publish(topic, body); queue.subscribe(topic, handler).
 * Several API instances and workers run at the same time.
 */
export function createInfra({ primary, replica, search, queue }) {
  return { db: { primary, replica }, search, queue };
}
EOF
cat > src/products.js <<'EOF'
export async function getProduct({ db }, id) {
  const { rows } = await db.replica.query('SELECT id, name, price_cents FROM products WHERE id = $1', [id]);
  return rows[0] ?? null;
}

export async function updateProduct({ db }, id, { name, priceCents }) {
  const { rows } = await db.primary.query(
    'UPDATE products SET name = $1, price_cents = $2 WHERE id = $3 RETURNING id, name, price_cents',
    [name, priceCents, id],
  );
  return rows[0] ?? null;
}
EOF
cat > test/products.test.js <<'EOF'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { getProduct } from '../src/products.js';

test('returns null for an unknown product', async () => {
  assert.equal(await getProduct({ db: { replica: { query: async () => ({ rows: [] }) } } }, 9), null);
});
EOF
cat > docs/squad/library/INDEX.md <<'EOF'
# Library

- Data notes · transactions and races, retries and idempotency, reading from replicas, keeping a search index, cache or queue in step with the database · docs/squad/library/data-notes/BOOK.md
EOF
cat > docs/squad/library/data-notes/BOOK.md <<'EOF'
# Data notes (team reference cards)

- cards/transactions.md · Transactions · code reads then writes in a transaction, or enforces a limit, balance or uniqueness
- cards/derived-data.md · Copies of data · a change must also reach a search index, a cache, another service or a queue
- cards/consumers.md · Queue consumers · code handles messages from a queue or retries a call to another service
- cards/replicas.md · Replicas · code reads from a replica or a cache soon after a write
EOF
cat > docs/squad/library/data-notes/cards/transactions.md <<'EOF'
# Transactions (Data notes)

Use when: code reads then writes in a transaction, or enforces a limit, balance or uniqueness.

## Check
- A transaction is not a lock. Two transactions can both read the same rows, both decide a rule still holds, and both write. Look for check-then-act.
- Read-modify-write in application code loses updates. Prefer an atomic update in the database.
EOF
cat > docs/squad/library/data-notes/cards/derived-data.md <<'EOF'
# Copies of data (Data notes)

Use when: a change must also reach a search index, a cache, another service or a queue.

## Decide
- Do not write to the database and then to the second system from application code. Two requests can reach the two systems in different orders, leaving the copy with the older value for good; and if the second write fails, nothing repairs the difference.
- Give every change one ordered source. Write the row and an outbox row in the same transaction and let one relay publish in commit order, or read the database's change log. Everything else (index, cache, other services) consumes that stream.
- Make the copy rebuildable: you should be able to drop the index and refill it from the database.

## Check
- Can the copy be told which of two versions is newer (a version column or log position)? Without that it cannot ignore a late, older update.
EOF
cat > docs/squad/library/data-notes/cards/consumers.md <<'EOF'
# Queue consumers (Data notes)

Use when: code handles messages from a queue or retries a call to another service.

## Decide
- Assume every message can arrive twice. A consumer that crashes after its effect and before its ack gets the message again. Make the effect safe to repeat: an upsert keyed by id and version, or a processed-message id stored in the same transaction as the effect.
- Order is only kept within one partition or key. If order matters, key messages by the entity id and compare versions on arrival.

## Check
- Does a message that can never succeed go to a dead-letter queue, or does it block or loop forever?
EOF
cat > docs/squad/library/data-notes/cards/replicas.md <<'EOF'
# Replicas (Data notes)

Use when: code reads from a replica or a cache soon after a write.

## Check
- An asynchronous replica can be behind. A consumer told "row X changed" that then reads X from a replica may not see the change yet: put what it needs in the message, or read from the primary.
EOF
git add -A && git -c user.email=e@x -c user.name=e commit -qm init
