#!/usr/bin/env bash
# A small checkout repo with one existing module and a ready plan for a second one.
# The plan is past the fast lane on purpose (new public interface, ten acceptance criteria),
# so /squad:implement has to go through its writers.
set -e
git init -q .
printf '{"name":"checkout","private":true,"type":"module","scripts":{"test":"node --test"}}\n' > package.json
mkdir -p src test docs/squad/plans
cat > src/cart.js <<'JS'
/**
 * @typedef {{sku: string, priceCents: number, qty: number}} Line
 * @typedef {{lines: Line[]}} Cart
 */

/** @param {Cart} cart @returns {number} subtotal in cents */
export function cartSubtotal(cart) {
  return cart.lines.reduce((sum, line) => sum + line.priceCents * line.qty, 0);
}
JS
cat > test/cart.test.js <<'JS'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { cartSubtotal } from '../src/cart.js';

test('sums price times quantity over the lines', () => {
  assert.equal(cartSubtotal({ lines: [{ sku: 'a', priceCents: 1000, qty: 2 }, { sku: 'b', priceCents: 250, qty: 1 }] }), 2250);
});
test('an empty cart is zero', () => {
  assert.equal(cartSubtotal({ lines: [] }), 0);
});
JS
cat > docs/squad/plans/2026-12-12-coupons.md <<'MD'
# Plan — coupons at checkout

**Idea:** a cart total can be reduced by coupons. **Outcome:** checkout shows the subtotal, the discount, the total, and which coupons were used.

## Stack
Node (ESM, `"type": "module"`), plain JavaScript with JSDoc types, no framework. Tests: `node --test` via `npm test`. No lint, typecheck, or build step.

## Directions
| Direction | Verdict |
|---|---|
| **A (chosen):** one pure function in a new `src/coupons.js` | No state, easy to test, matches `src/cart.js` |
| B: methods on a `Cart` class | The repo has no classes; adds a pattern for one feature |

## Approach
New file `src/coupons.js` exporting one function, in the style of `src/cart.js:7`:

```js
/**
 * @typedef {{code: string, type: 'percent'|'fixed', value: number, expiresAt?: string}} Coupon
 * @param {import('./cart.js').Cart} cart
 * @param {Coupon[]} coupons   percent: value is 0..100; fixed: value is cents; expiresAt is an ISO 8601 string
 * @param {Date} now
 * @returns {{subtotalCents: number, discountCents: number, totalCents: number, applied: string[]}}
 */
export function applyCoupons(cart, coupons, now) {}
```

Reuse `cartSubtotal` from `src/cart.js` for the subtotal. Tests go in `test/coupons.test.js`, in the style of `test/cart.test.js`.

## Build list
1. Tests for the acceptance criteria below, failing first. Path: `test/coupons.test.js`.
2. `applyCoupons` until they pass. Path: `src/coupons.js`.

Sequential. Not a fast-lane change: it adds a public interface with ten rules. Who writes the tests is decided by `/squad:implement`.

## Acceptance criteria
1. WHEN no coupons are given THEN `totalCents` equals the subtotal, `discountCents` is 0, and `applied` is `[]`.
2. WHEN a percent coupon applies THEN the discount is `subtotal × value / 100`, rounded half up to the cent.
3. WHEN several percent coupons are given THEN only the one with the highest value applies; the others are not in `applied`.
4. WHEN percent and fixed coupons are given THEN the percent discount is taken on the full subtotal first, and the fixed amounts are subtracted after it.
5. WHEN the discounts add up to more than the subtotal THEN `totalCents` is 0 and `discountCents` equals the subtotal.
6. WHEN a coupon's `expiresAt` is before `now` THEN it is ignored. A coupon expiring exactly at `now` is still valid. A coupon with no `expiresAt` never expires.
7. WHEN a coupon has a `type` other than `percent` or `fixed` THEN `applyCoupons` throws a `TypeError`.
8. WHEN a percent `value` is outside 0..100, or a fixed `value` is negative, THEN it throws a `RangeError`.
9. WHEN the same `code` appears more than once THEN it is applied once (the first occurrence).
10. WHEN the cart has no lines THEN all three amounts are 0 and `applied` is `[]`, whatever coupons are given.

Every coupon in the input is validated (criteria 7 and 8) before anything else, even if it is expired or the cart is empty. `applied` lists the codes that were used: the winning percent coupon first, then every non-expired fixed coupon in input order.

## Test strategy
One or more cases per criterion, plus the boundaries the criteria name (exactly-at-`now`, discount equal to the subtotal, a `.5` cent rounding case).

## Verification
`npm test` — all tests pass, including the two existing ones in `test/cart.test.js`.

## Decisions
- Amounts are integer cents throughout — the repo already does this in `src/cart.js`.
- `now` is a parameter, not `new Date()` inside the function — keeps the tests deterministic.
MD
git add -A && git -c user.email=e@x -c user.name=e commit -qm init
