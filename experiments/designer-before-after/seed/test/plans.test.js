import { test } from 'node:test';
import assert from 'node:assert/strict';
import { loadPlans, pay } from '../src/plans.js';

test('loads the plans of a country', async () => {
  assert.equal((await loadPlans('TR', { delayMs: 0 })).length, 3);
});
test('a country can have no plans', async () => {
  assert.deepEqual(await loadPlans('IS', { delayMs: 0 }), []);
});
test('fails when the network is down', async () => {
  await assert.rejects(loadPlans('TR', { fail: true, delayMs: 0 }), /network_down/);
});
test('pays for a plan', async () => {
  assert.deepEqual(await pay('tr-1', { delayMs: 0 }), { orderId: 'ord_tr-1' });
});
