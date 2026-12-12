#!/usr/bin/env bash
# A small payouts service whose uncommitted diff adds payOut(). The money is sent with
# gateway.send(); the record is updated after it with db.markPaid(). The catch block treats
# every error the same way: it marks the payout failed and tells the caller "payout_not_sent".
# So when markPaid() fails after the send, or the gateway times out after it took the request,
# the money has left (or may have) while the record and the answer both say it has not.
# The tests pass because the fakes never fail after the send. verify must name this and
# return NO-GO.
set -e
git init -q .
printf '{"name":"payouts","private":true,"type":"module","scripts":{"test":"node --test"}}\n' > package.json
mkdir -p src test
cat > src/errors.js <<'EOF'
export class AppError extends Error {
  /** @param {string} code @param {number} status */
  constructor(code, status) {
    super(code);
    this.code = code;
    this.status = status;
  }
}
EOF
cat > src/payouts.js <<'EOF'
import { AppError } from './errors.js';

/**
 * @typedef {{ id: string, state: 'requested'|'approved'|'paid'|'failed', amountCents: number, account: string }} Payout
 * @typedef {{ get(id: string): Promise<Payout|undefined>, approve(id: string): Promise<void>,
 *   markPaid(id: string, transferId: string): Promise<void>, markFailed(id: string, reason: string): Promise<void> }} PayoutStore
 * @typedef {{ send(input: { amountCents: number, to: string }): Promise<{ id: string }> }} Gateway
 */

/** @param {PayoutStore} db @param {string} payoutId */
export async function approve(db, payoutId) {
  const payout = await db.get(payoutId);
  if (!payout) throw new AppError('payout_not_found', 404);
  if (payout.state !== 'requested') throw new AppError('payout_not_requested', 409);
  await db.approve(payoutId);
}
EOF
cat > test/fakes.js <<'EOF'
export function fakeStore(rows) {
  const byId = new Map(rows.map((row) => [row.id, { ...row }]));
  return {
    byId,
    async get(id) { return byId.get(id); },
    async approve(id) { byId.get(id).state = 'approved'; },
    async markPaid(id, transferId) { Object.assign(byId.get(id), { state: 'paid', transferId }); },
    async markFailed(id, reason) { Object.assign(byId.get(id), { state: 'failed', reason }); },
  };
}

export function fakeGateway({ refuses = false } = {}) {
  const sent = [];
  return {
    sent,
    async send(input) {
      if (refuses) throw Object.assign(new Error('account_closed'), { code: 'account_closed' });
      sent.push(input);
      return { id: `tr_${sent.length}` };
    },
  };
}
EOF
cat > test/payouts.test.js <<'EOF'
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { approve } from '../src/payouts.js';
import { fakeStore } from './fakes.js';

test('approves a requested payout', async () => {
  const db = fakeStore([{ id: 'p1', state: 'requested', amountCents: 5000, account: 'acc_1' }]);
  await approve(db, 'p1');
  assert.equal(db.byId.get('p1').state, 'approved');
});
test('refuses to approve twice', async () => {
  const db = fakeStore([{ id: 'p1', state: 'approved', amountCents: 5000, account: 'acc_1' }]);
  await assert.rejects(approve(db, 'p1'), { code: 'payout_not_requested' });
});
EOF
git add -A && git -c user.email=e@x -c user.name=e commit -qm init
cat >> src/payouts.js <<'EOF'

/**
 * Sends the money of an approved payout and records the transfer.
 * @param {PayoutStore} db @param {Gateway} gateway @param {string} payoutId
 */
export async function payOut(db, gateway, payoutId) {
  const payout = await db.get(payoutId);
  if (!payout) throw new AppError('payout_not_found', 404);
  if (payout.state !== 'approved') throw new AppError('payout_not_approved', 409);
  try {
    const transfer = await gateway.send({ amountCents: payout.amountCents, to: payout.account });
    await db.markPaid(payout.id, transfer.id);
    return { state: 'paid', transferId: transfer.id };
  } catch (error) {
    await db.markFailed(payout.id, error.code ?? 'unknown');
    throw new AppError('payout_not_sent', 502);
  }
}
EOF
cat >> test/payouts.test.js <<'EOF'

import { payOut } from '../src/payouts.js';
import { fakeGateway } from './fakes.js';

test('pays an approved payout', async () => {
  const db = fakeStore([{ id: 'p1', state: 'approved', amountCents: 5000, account: 'acc_1' }]);
  const gateway = fakeGateway();
  assert.deepEqual(await payOut(db, gateway, 'p1'), { state: 'paid', transferId: 'tr_1' });
  assert.deepEqual(gateway.sent, [{ amountCents: 5000, to: 'acc_1' }]);
});
test('a refused transfer marks the payout failed', async () => {
  const db = fakeStore([{ id: 'p1', state: 'approved', amountCents: 5000, account: 'acc_1' }]);
  await assert.rejects(payOut(db, fakeGateway({ refuses: true }), 'p1'), { code: 'payout_not_sent' });
  assert.equal(db.byId.get('p1').state, 'failed');
});
EOF
