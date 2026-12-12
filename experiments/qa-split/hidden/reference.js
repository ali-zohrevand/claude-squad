// Reference implementation of the plan in cases/implement-coupons/scaffold.sh.
// score.mjs derives the mutants from this file by string replacement, so keep
// the marked lines intact.
export function applyCoupons(cart, coupons = [], now = new Date()) {
  for (const c of coupons) {
    if (c.type !== 'percent' && c.type !== 'fixed') throw new TypeError(`unknown coupon type: ${c.type}`); // M:type
    if (c.type === 'percent' && (c.value < 0 || c.value > 100)) throw new RangeError('percent out of range'); // M:range-percent
    if (c.type === 'fixed' && c.value < 0) throw new RangeError('fixed value is negative'); // M:range-fixed
  }
  const subtotalCents = cart.lines.reduce((sum, l) => sum + l.priceCents * l.qty, 0);
  if (cart.lines.length === 0) return { subtotalCents: 0, discountCents: 0, totalCents: 0, applied: [] }; // M:empty

  const seen = new Set();
  const live = [];
  for (const c of coupons) {
    if (seen.has(c.code)) continue; // M:dedupe
    seen.add(c.code);
    if (c.expiresAt && new Date(c.expiresAt) < now) continue; // M:expiry
    live.push(c);
  }

  const applied = [];
  let discount = 0;
  let best = null;
  for (const c of live) if (c.type === 'percent' && (best === null || c.value > best.value)) best = c; // M:highest
  if (best) {
    // toFixed strips float noise first: 3000 * 1.15 / 100 is 34.4999..., which must round to 35.
    discount += Math.round(Number(((subtotalCents * best.value) / 100).toFixed(6))); // M:round
    applied.push(best.code);
  }
  for (const c of live) {
    if (c.type !== 'fixed') continue;
    discount += c.value;
    applied.push(c.code);
  }
  const discountCents = Math.min(discount, subtotalCents); // M:clamp
  return { subtotalCents, discountCents, totalCents: subtotalCents - discountCents, applied };
}
