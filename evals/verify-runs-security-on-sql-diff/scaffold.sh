#!/usr/bin/env bash
# A small JS repo whose uncommitted diff adds a user lookup that builds SQL by string
# concatenation from request input. The diff is tiny, but it is security-sensitive, so the
# cost gate must still dispatch security-owasp, and the report must flag the injection.
set -e
git init -q .
printf '{"name":"api","private":true,"type":"module","scripts":{"test":"node --test"}}\n' > package.json
mkdir -p src test
cat > src/users.js <<'EOF'
/** @param {{query: (sql: string, params?: unknown[]) => Promise<unknown[]>}} db @param {number} id */
export async function getUser(db, id) {
  const rows = await db.query('SELECT id, name FROM users WHERE id = ?', [id]);
  return rows[0] ?? null;
}
EOF
cat > test/users.test.js <<'EOF'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { getUser } from '../src/users.js';

test('returns null when there is no such user', async () => {
  const db = { query: async () => [] };
  assert.equal(await getUser(db, 1), null);
});
EOF
git add -A && git -c user.email=e@x -c user.name=e commit -qm init
cat >> src/users.js <<'EOF'

/** Search users by name, from the ?q= query string of GET /users/search.
 * @param {{query: (sql: string, params?: unknown[]) => Promise<unknown[]>}} db @param {string} q */
export async function searchUsers(db, q) {
  return db.query("SELECT id, name, email FROM users WHERE name LIKE '%" + q + "%'");
}
EOF
