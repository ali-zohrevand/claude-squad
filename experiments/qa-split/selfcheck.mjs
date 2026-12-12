// Proves the yardstick before it measures anything: the hidden acceptance test passes
// on the reference and fails on every mutant.   node selfcheck.mjs
import { mkdtempSync, mkdirSync, writeFileSync, readFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import assert from 'node:assert/strict'
import { scoreWorkspace, mutantSource } from './score.mjs'
import { MUTANTS } from './mutants.mjs'

const here = new URL('.', import.meta.url).pathname
const ws = (impl) => {
  const d = mkdtempSync(join(tmpdir(), 'qa-self-'))
  mkdirSync(join(d, 'src')); mkdirSync(join(d, 'test'))
  writeFileSync(join(d, 'src/coupons.js'), impl)
  writeFileSync(join(d, 'test/coupons.test.js'), readFileSync(join(here, 'hidden/acceptance.test.js'), 'utf8'))
  return d
}
const ref = scoreWorkspace(ws(readFileSync(join(here, 'hidden/reference.js'), 'utf8')))
assert.equal(ref.acceptance, '13/13', 'reference passes every hidden case')
assert.equal(ref.killed, MUTANTS.length, `hidden test kills every mutant, survived: ${ref.survived}`)
for (const [name, , find, replace] of MUTANTS) {
  const r = scoreWorkspace(ws(mutantSource(find, replace)))
  assert.ok(r.acceptancePass < r.acceptanceTotal, `mutant ${name} must fail the hidden acceptance test`)
}
console.log(`selfcheck: reference 13/13, all ${MUTANTS.length} mutants killed`)
