// Runs workflows/verify-fanout.js against stubbed agents, so the merge and
// validation logic is tested without spawning a single model call.
//   node tests/verify-fanout.test.mjs
import { readFileSync } from 'node:fs'
import { fileURLToPath } from 'node:url'
import assert from 'node:assert/strict'

const source = readFileSync(fileURLToPath(new URL('../workflows/verify-fanout.js', import.meta.url)), 'utf8')
assert.match(source, /^export const meta = \{/, 'meta must be the first statement')

const AsyncFunction = Object.getPrototypeOf(async function () {}).constructor
const body = source.replace(/^export const meta/, 'const meta')
const run = new AsyncFunction('args', 'agent', 'parallel', 'pipeline', 'phase', 'log', 'budget', body)

// The same contract the Workflow tool gives a script: parallel() never rejects,
// a failed thunk resolves to null.
const parallel = (thunks) => Promise.all(thunks.map((t) => Promise.resolve().then(t).catch(() => null)))

async function execute(args, responder) {
  const calls = []
  const logs = []
  const phases = []
  const agent = async (prompt, opts = {}) => {
    calls.push({ prompt, opts })
    return responder(opts, prompt)
  }
  const result = await run(args, agent, parallel, null, (t) => phases.push(t), (m) => logs.push(m), { total: null })
  return { result, calls, logs, phases }
}

const finding = (over) => ({
  severity: 'High',
  path: 'src/a.ts',
  line: 10,
  summary: 's',
  fix: 'f',
  confidence: 90,
  ...over,
})
const greenChecks = { checks: [{ check: 'test', command: 'npm test', status: 'PASS' }] }
const base = { briefPath: '/tmp/b.md', diffPath: '/tmp/d.patch' }

// 1. Missing paths are refused with a message that says how to run it.
await assert.rejects(() => execute({}, () => null), /briefPath and args.diffPath are required/)

// 2. Clean diff: no validator is dispatched.
{
  const { result, calls, phases } = await execute({ ...base, lenses: ['tech-lead'] }, (o) =>
    o.label === 'tester' ? greenChecks : { findings: [] },
  )
  assert.equal(calls.length, 2)
  assert.deepEqual(phases, ['Review'])
  assert.equal(result.blocking, false)
  assert.deepEqual(result.findings, [])
}

// 3. Each lens runs as its own squad agent type; unknown lenses are dropped and logged.
{
  const { calls, logs } = await execute({ ...base, lenses: ['backend-dev', 'nope', 'qa'] }, (o) =>
    o.label === 'tester' ? greenChecks : { findings: [] },
  )
  assert.deepEqual(
    calls.map((c) => c.opts.agentType),
    ['squad:tester', 'squad:backend-dev', 'squad:qa'],
  )
  assert.ok(logs.some((l) => l.includes('nope')))
}

// 4. Dedupe by path:line (highest severity wins), drop low confidence, validate
//    blockers in ONE batch, drop the refuted one, keep the unproven one.
{
  const { result, calls, phases, logs } = await execute({ ...base, lenses: ['tech-lead', 'security-owasp'] }, (o) => {
    if (o.label === 'tester') return greenChecks
    if (o.label === 'review:tech-lead')
      return {
        findings: [
          finding({ severity: 'Medium', line: 10 }),
          finding({ line: 20, summary: 'refute me' }),
          finding({ line: 30, confidence: 40 }),
          finding({ severity: 'Medium', line: 50 }),
        ],
      }
    if (o.label === 'review:security-owasp')
      return { findings: [finding({ severity: 'Critical', line: 10 }), finding({ line: 40 })] }
    if (o.label === 'validate')
      return {
        verdicts: [
          { id: 1, verdict: 'CONFIRMED', evidence: 'src/a.ts:10' },
          { id: 2, verdict: 'REFUTED', evidence: 'guarded upstream' },
        ],
      }
  })
  assert.deepEqual(phases, ['Review', 'Validate'])
  assert.equal(calls.filter((c) => c.opts.label === 'validate').length, 1, 'one batched validator')
  assert.equal(calls.at(-1).opts.agentType, 'squad:tech-lead')
  const byLine = Object.fromEntries(result.findings.map((f) => [f.line, f]))
  assert.equal(byLine[10].severity, 'Critical')
  assert.deepEqual(byLine[10].lenses, ['tech-lead', 'security-owasp'])
  assert.equal(byLine[10].verdict, 'CONFIRMED')
  assert.equal(byLine[20], undefined, 'refuted finding is dropped')
  assert.equal(result.dropped.length, 1)
  assert.equal(byLine[30], undefined, 'low-confidence finding is dropped')
  assert.equal(byLine[40].verdict, 'UNPROVEN', 'a missing verdict is unverified, not refuted')
  assert.equal(byLine[50].verdict, undefined, 'Medium findings are not validated')
  assert.equal(result.blocking, true)
  assert.equal(result.unconfirmed, 1)
  assert.ok(logs.some((l) => l.includes('below confidence')))
}

// 5. Only unproven blockers and green checks: not blocking.
{
  const { result } = await execute({ ...base }, (o) => {
    if (o.label === 'tester') return greenChecks
    if (o.label === 'validate') return { verdicts: [{ id: 1, verdict: 'UNPROVEN', evidence: 'no repro' }] }
    return { findings: [finding({})] }
  })
  assert.equal(result.blocking, false)
  assert.equal(result.unconfirmed, 1)
}

// 6. A failing check blocks even with no findings; a dead lens is reported, not read as clean.
{
  const { result, logs } = await execute({ ...base, lenses: ['tech-lead', 'qa'] }, (o) => {
    if (o.label === 'tester') return { checks: [{ check: 'test', command: 'npm test', status: 'FAIL', output: 'x' }] }
    if (o.label === 'review:qa') throw new Error('agent died')
    return { findings: [] }
  })
  assert.equal(result.blocking, true)
  assert.deepEqual(result.lensesFailed, ['qa'])
  assert.ok(logs.some((l) => l.includes('qa')))
}

// 7. args passed as a JSON string still work.
{
  const { result } = await execute(JSON.stringify(base), (o) => (o.label === 'tester' ? greenChecks : { findings: [] }))
  assert.deepEqual(result.lensesRun, ['tech-lead'])
}

// 8. A duplicate is merged into the finding it repeats (lenses credited, not counted
//    as refuted), and a wrong line on a real defect is corrected, not refuted.
{
  const { result, calls } = await execute({ ...base, lenses: ['tech-lead', 'qa'] }, (o) => {
    if (o.label === 'tester') return greenChecks
    if (o.label === 'review:tech-lead') return { findings: [finding({ line: 10 })] }
    if (o.label === 'review:qa') return { findings: [finding({ line: 31 }), finding({ line: 99, summary: 'real, wrong line' })] }
    if (o.label === 'validate')
      return {
        verdicts: [
          { id: 1, verdict: 'CONFIRMED', evidence: 'src/a.ts:10' },
          { id: 2, verdict: 'DUPLICATE', duplicateOf: 1, evidence: 'same defect as 1' },
          { id: 3, verdict: 'CONFIRMED', line: 12, evidence: 'src/a.ts:12' },
        ],
      }
  })
  assert.equal(result.findings.length, 2)
  assert.deepEqual(result.findings[0].lenses, ['tech-lead', 'qa'])
  assert.equal(result.findings[1].line, 12)
  assert.equal(result.dropped.length, 0)
  assert.ok(calls.find((c) => c.opts.label === 'review:qa').prompt.includes('never its line number inside the patch file'))
}

// 9. A duplicate that points at a finding not in the list is kept as unproven.
{
  const { result } = await execute({ ...base }, (o) => {
    if (o.label === 'tester') return greenChecks
    if (o.label === 'validate') return { verdicts: [{ id: 1, verdict: 'DUPLICATE', duplicateOf: 7, evidence: '?' }] }
    return { findings: [finding({})] }
  })
  assert.equal(result.findings[0].verdict, 'UNPROVEN')
  assert.equal(result.blocking, false)
}

console.log('verify-fanout: 9 scenarios passed')
