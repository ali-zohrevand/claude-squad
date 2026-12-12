// Each mutant breaks exactly one acceptance criterion of the reference.
// [name, criterion, text to find in hidden/reference.js, replacement]
export const MUTANTS = [
  ['round-floor', 'AC2', 'Math.round(Number(((subtotalCents * best.value) / 100).toFixed(6)))', 'Math.floor((subtotalCents * best.value) / 100)'],
  ['percent-lowest-wins', 'AC3', 'c.value > best.value)) best = c;', 'c.value < best.value)) best = c;'],
  ['percent-stacks', 'AC3', "    discount += Math.round(Number(((subtotalCents * best.value) / 100).toFixed(6))); // M:round\n    applied.push(best.code);",
    "    for (const c of live) if (c.type === 'percent') { discount += Math.round((subtotalCents * c.value) / 100); applied.push(c.code); }"],
  ['float-noise', 'AC2', 'Math.round(Number(((subtotalCents * best.value) / 100).toFixed(6)))', 'Math.round((subtotalCents * best.value) / 100)'],
  ['fixed-before-percent', 'AC4', 'discount += Math.round(Number(((subtotalCents * best.value) / 100).toFixed(6))); // M:round',
    "discount += Math.round(((subtotalCents - live.filter((c) => c.type === 'fixed').reduce((s, c) => s + c.value, 0)) * best.value) / 100);"],
  ['no-clamp', 'AC5', 'Math.min(discount, subtotalCents); // M:clamp', 'discount;'],
  ['expired-not-ignored', 'AC6', 'if (c.expiresAt && new Date(c.expiresAt) < now) continue; // M:expiry', ''],
  ['expiry-off-by-one', 'AC6', 'new Date(c.expiresAt) < now) continue;', 'new Date(c.expiresAt) <= now) continue;'],
  ['unknown-type-ignored', 'AC7', "if (c.type !== 'percent' && c.type !== 'fixed') throw new TypeError(`unknown coupon type: ${c.type}`); // M:type", ''],
  ['no-percent-range-check', 'AC8', "if (c.type === 'percent' && (c.value < 0 || c.value > 100)) throw new RangeError('percent out of range'); // M:range-percent", ''],
  ['no-fixed-range-check', 'AC8', "if (c.type === 'fixed' && c.value < 0) throw new RangeError('fixed value is negative'); // M:range-fixed", ''],
  ['no-dedupe', 'AC9', 'if (seen.has(c.code)) continue; // M:dedupe', ''],
  ['empty-cart-applies', 'AC10', "if (cart.lines.length === 0) return { subtotalCents: 0, discountCents: 0, totalCents: 0, applied: [] }; // M:empty", ''],
];
