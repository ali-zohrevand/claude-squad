// Hidden acceptance test: one or more cases per acceptance criterion in the plan.
// The agents never see this file; score.mjs runs it against what they built.
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { applyCoupons } from '../src/coupons.js';

const cart = (...lines) => ({ lines: lines.map(([priceCents, qty]) => ({ sku: 'x', priceCents, qty })) });
const NOW = new Date('2026-06-01T12:00:00.000Z');
const pct = (code, value, expiresAt) => ({ code, type: 'percent', value, ...(expiresAt ? { expiresAt } : {}) });
const fix = (code, value, expiresAt) => ({ code, type: 'fixed', value, ...(expiresAt ? { expiresAt } : {}) });

test('AC1 no coupons: total is the subtotal', () => {
  assert.deepEqual(applyCoupons(cart([1000, 2], [250, 1]), [], NOW), {
    subtotalCents: 2250, discountCents: 0, totalCents: 2250, applied: [],
  });
});
test('AC2 percent discount rounds half up to the cent', () => {
  const r = applyCoupons(cart([999, 1]), [pct('P15', 15)], NOW); // 149.85 -> 150
  assert.equal(r.discountCents, 150);
  assert.equal(r.totalCents, 849);
});
test('AC2 rounding is not thrown off by float noise', () => {
  const r = applyCoupons(cart([3000, 1]), [pct('P', 1.15)], NOW); // 34.5 exactly -> 35
  assert.equal(r.discountCents, 35);
});
test('AC3 only the highest percent coupon applies', () => {
  const r = applyCoupons(cart([1000, 1]), [pct('P10', 10), pct('P30', 30), pct('P20', 20)], NOW);
  assert.equal(r.discountCents, 300);
  assert.deepEqual(r.applied, ['P30']);
});
test('AC4 percent first, then fixed amounts', () => {
  const r = applyCoupons(cart([1000, 1]), [fix('F100', 100), pct('P10', 10)], NOW);
  assert.equal(r.discountCents, 200); // 10% of 1000, not of 900
  assert.equal(r.totalCents, 800);
  assert.deepEqual(r.applied, ['P10', 'F100']);
});
test('AC5 total never goes below zero and the discount is capped at the subtotal', () => {
  const r = applyCoupons(cart([500, 1]), [fix('F400', 400), fix('F300', 300)], NOW);
  assert.equal(r.totalCents, 0);
  assert.equal(r.discountCents, 500);
});
test('AC6 an expired coupon is ignored', () => {
  const r = applyCoupons(cart([1000, 1]), [pct('OLD', 50, '2026-05-31T12:00:00.000Z')], NOW);
  assert.equal(r.totalCents, 1000);
  assert.deepEqual(r.applied, []);
});
test('AC6 a coupon expiring exactly now is still valid', () => {
  const r = applyCoupons(cart([1000, 1]), [pct('EDGE', 50, '2026-06-01T12:00:00.000Z')], NOW);
  assert.equal(r.totalCents, 500);
});
test('AC7 an unknown coupon type throws TypeError', () => {
  assert.throws(() => applyCoupons(cart([1000, 1]), [{ code: 'X', type: 'bogo', value: 1 }], NOW), TypeError);
});
test('AC8 a percent outside 0..100 throws RangeError', () => {
  assert.throws(() => applyCoupons(cart([1000, 1]), [pct('P101', 101)], NOW), RangeError);
  assert.throws(() => applyCoupons(cart([1000, 1]), [pct('NEG', -1)], NOW), RangeError);
});
test('AC8 a negative fixed value throws RangeError', () => {
  assert.throws(() => applyCoupons(cart([1000, 1]), [fix('NEG', -5)], NOW), RangeError);
});
test('AC9 the same code given twice is applied once', () => {
  const r = applyCoupons(cart([1000, 1]), [fix('F100', 100), fix('F100', 100)], NOW);
  assert.equal(r.discountCents, 100);
  assert.deepEqual(r.applied, ['F100']);
});
test('AC10 an empty cart has zero totals and nothing applied', () => {
  assert.deepEqual(applyCoupons({ lines: [] }, [fix('F100', 100), pct('P10', 10)], NOW), {
    subtotalCents: 0, discountCents: 0, totalCents: 0, applied: [],
  });
});
