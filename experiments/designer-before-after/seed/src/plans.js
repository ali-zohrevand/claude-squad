/** @typedef {{ id: string, gigabytes: number, days: number, priceCents: number, currency: 'EUR' }} Plan */

export const COUNTRIES = [
  { code: 'TR', name: 'Türkiye' },
  { code: 'JP', name: 'Japan' },
  { code: 'US', name: 'United States' },
  { code: 'IS', name: 'Iceland' },
];

const PLANS = {
  TR: [
    { id: 'tr-1', gigabytes: 1, days: 7, priceCents: 450, currency: 'EUR' },
    { id: 'tr-5', gigabytes: 5, days: 15, priceCents: 1100, currency: 'EUR' },
    { id: 'tr-20', gigabytes: 20, days: 30, priceCents: 2600, currency: 'EUR' },
  ],
  JP: [
    { id: 'jp-3', gigabytes: 3, days: 7, priceCents: 900, currency: 'EUR' },
    { id: 'jp-10', gigabytes: 10, days: 15, priceCents: 1900, currency: 'EUR' },
  ],
  US: [{ id: 'us-5', gigabytes: 5, days: 30, priceCents: 1500, currency: 'EUR' }],
  IS: [],
};

/**
 * The plans sold for a country. Slow (about a second), and it fails when the
 * network is down. Iceland has no plans yet.
 * @param {string} countryCode
 * @param {{ fail?: boolean, delayMs?: number }} [options] for tests and demos
 * @returns {Promise<Plan[]>}
 */
export async function loadPlans(countryCode, { fail = false, delayMs = 900 } = {}) {
  await new Promise((resolve) => setTimeout(resolve, delayMs));
  if (fail) throw new Error('network_down');
  if (!(countryCode in PLANS)) throw new Error('unknown_country');
  return PLANS[countryCode];
}

/**
 * Starts the payment. Slow, and it can fail.
 * @param {string} planId
 * @param {{ fail?: boolean, delayMs?: number }} [options]
 * @returns {Promise<{ orderId: string }>}
 */
export async function pay(planId, { fail = false, delayMs = 1200 } = {}) {
  await new Promise((resolve) => setTimeout(resolve, delayMs));
  if (fail) throw new Error('payment_failed');
  return { orderId: `ord_${planId}` };
}
