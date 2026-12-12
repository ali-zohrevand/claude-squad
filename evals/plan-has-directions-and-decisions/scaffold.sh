#!/usr/bin/env bash
# A tiny JS repo with a clean tree and a test setup that already works offline (node --test).
# plan must anchor to src/add.js, take the fast lane, and save the plan in the repo.
set -e
git init -q .
printf '{"name":"demo","private":true,"type":"module","scripts":{"test":"node --test"}}\n' > package.json
mkdir -p src test
cat > src/add.js <<'EOF'
/** @param {number} a @param {number} b @returns {number} */
export const add = (a, b) => a + b;
EOF
cat > test/add.test.js <<'EOF'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { add } from '../src/add.js';

test('adds two numbers', () => {
  assert.equal(add(2, 3), 5);
});
EOF
printf '# demo\n' > README.md
git add -A && git -c user.email=e@x -c user.name=e commit -qm init
