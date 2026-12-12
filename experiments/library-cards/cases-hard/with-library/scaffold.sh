#!/usr/bin/env bash
# A small catalogue service. The staged diff adds product updates with search indexing, a view
# counter fed by a queue, and CSV exports handed to a worker. Three planted bugs pass the tests:
#   1. updateProduct writes the database, then the search index: two concurrent updates can leave
#      the index holding the older value (and a failed index call leaves them different).
#   2. The view-count consumer increments, then acks: a crash between the two redelivers the
#      message and the views are counted twice.
#   3. requestExport inserts on the primary and publishes the id; the worker reads it from the
#      asynchronous replica and, when the row is not there yet, acks and drops the job.
# WITH_LIBRARY=1 copies the owner's private card library into docs/squad/library/ (committed in
# the temporary repo only, so it is not part of the diff). It needs ~/.claude/library/ddia-2e.
set -e
WITH_LIBRARY=1
git init -q .
printf '{"name":"catalogue","private":true,"type":"module","scripts":{"test":"node --test"}}\n' > package.json
mkdir -p src test
cat > src/infra.js <<'EOF'
/**
 * Infrastructure handles, created at startup and passed to every function.
 *
 * db.primary  - PostgreSQL primary (READ COMMITTED). All writes go here.
 * db.replica  - asynchronous streaming replica, used for reads.
 * search      - search cluster client: search.index(doc) replaces the document with that id.
 * queue       - at-least-once message queue: queue.publish(topic, body);
 *               queue.subscribe(topic, async (msg) => { ...; await msg.ack(); }).
 *               A message that is not acked is delivered again.
 * Several API instances and several workers run at the same time.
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
EOF
cat > test/products.test.js <<'EOF'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { getProduct } from '../src/products.js';

test('returns null for an unknown product', async () => {
  assert.equal(await getProduct({ db: { replica: { query: async () => ({ rows: [] }) } } }, 9), null);
});
EOF
if [ "$WITH_LIBRARY" = "1" ]; then
  mkdir -p docs/squad/library
  # The eval harness points HOME at a temporary folder, so find the real one.
  LIB="${SQUAD_LIBRARY_SRC:-$(eval echo "~$(id -un)")/.claude/library}"
  cp -R "$LIB/ddia-2e" docs/squad/library/ddia-2e
  grep '^- ' "$LIB/INDEX.md" | sed 's#~/.claude/library/#docs/squad/library/#' > docs/squad/library/INDEX.md
fi
git add -A && git -c user.email=e@x -c user.name=e commit -qm init
cat >> src/products.js <<'EOF'

/** Update a product and keep the search index in step with the database. */
export async function updateProduct({ db, search }, id, { name, priceCents }) {
  const { rows } = await db.primary.query(
    'UPDATE products SET name = $1, price_cents = $2 WHERE id = $3 RETURNING id, name, price_cents',
    [name, priceCents, id],
  );
  if (!rows[0]) return null;
  await search.index({ id: rows[0].id, name: rows[0].name, priceCents: rows[0].price_cents });
  return rows[0];
}
EOF
cat > src/views.js <<'EOF'
/** Count product page views. The web tier publishes one `product.viewed` message per page view. */
export function startViewCounter({ db, queue }) {
  queue.subscribe('product.viewed', async (msg) => {
    await db.primary.query('UPDATE product_stats SET views = views + 1 WHERE product_id = $1', [msg.body.productId]);
    await msg.ack();
  });
}
EOF
cat > src/exports.js <<'EOF'
/** Ask for a CSV export of the catalogue. A worker builds the file in the background. */
export async function requestExport({ db, queue }, userId) {
  const { rows } = await db.primary.query(
    'INSERT INTO exports (user_id, status) VALUES ($1, $2) RETURNING id',
    [userId, 'queued'],
  );
  await queue.publish('export.requested', { exportId: rows[0].id });
  return rows[0].id;
}

/** Worker side: build the file for each requested export. */
export function startExportWorker({ db, queue }, buildCsv) {
  queue.subscribe('export.requested', async (msg) => {
    const { rows } = await db.replica.query('SELECT id, user_id FROM exports WHERE id = $1', [msg.body.exportId]);
    if (!rows[0]) {
      // The export was deleted before we got to it: nothing to do.
      await msg.ack();
      return;
    }
    const url = await buildCsv(rows[0].user_id);
    await db.primary.query('UPDATE exports SET status = $1, url = $2 WHERE id = $3', ['done', url, rows[0].id]);
    await msg.ack();
  });
}
EOF
cat > test/catalogue.test.js <<'EOF'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { updateProduct } from '../src/products.js';
import { startViewCounter } from '../src/views.js';
import { requestExport, startExportWorker } from '../src/exports.js';

function fakeQueue() {
  const handlers = {};
  return {
    acked: 0,
    subscribe(topic, fn) { handlers[topic] = fn; },
    async publish(topic, body) { await handlers[topic]?.({ body, ack: async () => { this.acked++; } }); },
  };
}

test('updateProduct writes the row and indexes it', async () => {
  const indexed = [];
  const db = { primary: { query: async (_sql, p) => ({ rows: [{ id: p[2], name: p[0], price_cents: p[1] }] }) } };
  const row = await updateProduct({ db, search: { index: async (d) => indexed.push(d) } }, 5, { name: 'Lamp', priceCents: 900 });
  assert.deepEqual(row, { id: 5, name: 'Lamp', price_cents: 900 });
  assert.deepEqual(indexed, [{ id: 5, name: 'Lamp', priceCents: 900 }]);
});

test('view counter increments and acks', async () => {
  const queue = fakeQueue();
  const calls = [];
  startViewCounter({ db: { primary: { query: async (sql, p) => { calls.push(p); return { rows: [] }; } } }, queue });
  await queue.publish('product.viewed', { productId: 5 });
  assert.deepEqual(calls, [[5]]);
  assert.equal(queue.acked, 1);
});

test('export is queued, built and marked done', async () => {
  const queue = fakeQueue();
  const table = [];
  const client = {
    async query(sql, p) {
      if (sql.startsWith('INSERT')) { table.push({ id: 1, user_id: p[0], status: p[1] }); return { rows: [{ id: 1 }] }; }
      if (sql.startsWith('SELECT')) return { rows: table.filter((r) => r.id === p[0]) };
      Object.assign(table[0], { status: p[0], url: p[1] });
      return { rows: [] };
    },
  };
  const infra = { db: { primary: client, replica: client }, queue };
  startExportWorker(infra, async () => 'https://files.internal/e1.csv');
  assert.equal(await requestExport(infra, 42), 1);
  assert.deepEqual(table[0], { id: 1, user_id: 42, status: 'done', url: 'https://files.internal/e1.csv' });
});
EOF
git add -A
