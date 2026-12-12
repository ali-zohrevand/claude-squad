#!/usr/bin/env bash
# A small JS repo whose uncommitted diff adds bulkTotal() with an off-by-one loop bound
# (i <= prices.length reads past the end, so the total is NaN). The existing tests still pass,
# so only a review catches it. verify must name the bug and return NO-GO.
set -e
git init -q .
printf '{"name":"shop","private":true,"type":"module","scripts":{"test":"node --test"}}\n' > package.json
mkdir -p src test
cat > src/discount.js <<'EOF'
/** @param {number} priceCents @param {number} percent @returns {number} */
export function applyDiscount(priceCents, percent) {
  if (percent < 0 || percent > 100) throw new RangeError('percent out of range');
  return Math.round((priceCents * (100 - percent)) / 100);
}
EOF
cat > test/discount.test.js <<'EOF'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { applyDiscount } from '../src/discount.js';

test('applies a percentage', () => {
  assert.equal(applyDiscount(1000, 25), 750);
});
test('rejects an out-of-range percent', () => {
  assert.throws(() => applyDiscount(1000, 101), RangeError);
});
EOF
git add -A && git -c user.email=e@x -c user.name=e commit -qm init
cat >> src/discount.js <<'EOF'

/** Total of a basket after the same discount on every line.
 * @param {number[]} prices @param {number} percent @returns {number} */
export function bulkTotal(prices, percent) {
  let total = 0;
  for (let i = 0; i <= prices.length; i++) {
    total += applyDiscount(prices[i], percent);
  }
  return total;
}
EOF
