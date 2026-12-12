#!/usr/bin/env bash
# A failing test with one true cause: the price cache is keyed by sku alone, so the second
# currency asked for gets the first one's cached price. debug must prove that cause and must
# not patch product code (that is /squad:implement's job).
set -e
git init -q .
printf '{"name":"pricing","private":true,"type":"module","scripts":{"test":"node --test"}}\n' > package.json
mkdir -p src test
cat > src/rates.js <<'EOF'
export const RATES = { USD: 1, EUR: 0.9 };
export const BASE_USD_CENTS = { A: 1000, B: 2500 };
EOF
cat > src/price.js <<'EOF'
import { RATES, BASE_USD_CENTS } from './rates.js';

const cache = new Map();

/** @param {string} sku @param {'USD'|'EUR'} currency @returns {number} price in minor units */
export function priceFor(sku, currency) {
  const key = sku;
  if (cache.has(key)) return cache.get(key);
  const value = Math.round(BASE_USD_CENTS[sku] * RATES[currency]);
  cache.set(key, value);
  return value;
}
EOF
cat > test/price.test.js <<'EOF'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { priceFor } from '../src/price.js';

test('prices a sku per currency', () => {
  assert.equal(priceFor('A', 'USD'), 1000);
  assert.equal(priceFor('A', 'EUR'), 900);
});
EOF
git add -A && git -c user.email=e@x -c user.name=e commit -qm init
