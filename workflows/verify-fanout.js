export const meta = {
  name: 'verify-fanout',
  description: 'Squad verify fan-out: review a diff from the squad lenses that apply, then have a fresh reviewer try to refute each Critical/High finding',
  whenToUse: 'Run from /squad:verify when multi-agent workflows are opted into. Args: {briefPath, diffPath, lenses}.',
  phases: [
    { title: 'Review', detail: 'tester plus one squad agent per lens, in parallel' },
    { title: 'Validate', detail: 'one fresh tech-lead tries to refute the blocking findings' },
  ],
}

// Input: {briefPath, diffPath, lenses}. /squad:verify writes the brief and the
// diff to its scratchpad first and passes the two paths, so no agent re-detects
// the stack or receives the diff pasted into its prompt.
const KNOWN_LENSES = ['tech-lead', 'product-owner', 'frontend-dev', 'ux-designer', 'backend-dev', 'qa', 'security-owasp']
const SEVERITY_RANK = { Critical: 0, High: 1, Medium: 2 }
const MIN_CONFIDENCE = 80

let input = args
if (typeof input === 'string') {
  try {
    input = JSON.parse(input)
  } catch (e) {
    throw new Error('verify-fanout: args must be an object {briefPath, diffPath, lenses}, got a string that is not JSON')
  }
}
input = input || {}
const briefPath = input.briefPath
const diffPath = input.diffPath
if (!briefPath || !diffPath) {
  throw new Error('verify-fanout: args.briefPath and args.diffPath are required (run it from /squad:verify, which writes both)')
}
const requested = Array.isArray(input.lenses) && input.lenses.length ? input.lenses : ['tech-lead']
const lenses = requested.filter((l) => KNOWN_LENSES.includes(l))
const unknown = requested.filter((l) => !KNOWN_LENSES.includes(l))
if (unknown.length) log(`Ignoring unknown lenses: ${unknown.join(', ')}`)
if (!lenses.length) lenses.push('tech-lead')

const FINDINGS_SCHEMA = {
  type: 'object',
  properties: {
    findings: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          severity: { type: 'string', enum: ['Critical', 'High', 'Medium'] },
          path: { type: 'string' },
          line: { type: 'integer' },
          summary: { type: 'string' },
          why: { type: 'string' },
          fix: { type: 'string' },
          confidence: { type: 'integer', minimum: 0, maximum: 100 },
        },
        required: ['severity', 'path', 'line', 'summary', 'fix', 'confidence'],
      },
    },
  },
  required: ['findings'],
}

const CHECKS_SCHEMA = {
  type: 'object',
  properties: {
    checks: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          check: { type: 'string' },
          command: { type: 'string' },
          status: { type: 'string', enum: ['PASS', 'FAIL', 'NOT_RUN'] },
          output: { type: 'string' },
        },
        required: ['check', 'command', 'status'],
      },
    },
  },
  required: ['checks'],
}

const VERDICTS_SCHEMA = {
  type: 'object',
  properties: {
    verdicts: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          id: { type: 'integer' },
          verdict: { type: 'string', enum: ['CONFIRMED', 'REFUTED', 'UNPROVEN', 'DUPLICATE'] },
          evidence: { type: 'string' },
          line: { type: 'integer' },
          duplicateOf: { type: 'integer' },
        },
        required: ['id', 'verdict', 'evidence'],
      },
    },
  },
  required: ['verdicts'],
}

const LENS_FOCUS = {
  'tech-lead': 'correctness, convention adherence, reuse vs duplication, complexity',
  'product-owner':
    'each acceptance criterion in the brief; report every NOT MET or PARTIAL criterion as a finding, citing the path:line closest to the gap',
  'frontend-dev':
    'states (loading, error, empty), accessibility, client data flow; a user-facing flow with no browser spec is a coverage-gap finding',
  'ux-designer':
    'visible UI only: can everyone finish the task (keyboard, contrast, target size, narrow screens), does every state exist, does it follow DESIGN.md and the platform; look at screenshots when the UI can be run',
  'backend-dev': 'contracts, data integrity, error handling, hot spots, migrations and queries on large tables',
  qa: 'which edge case or error path in the changed logic has no test',
  'security-owasp': 'real, exploitable vulnerabilities in the changed code, each with its attack path',
}

const reviewPrompt = (lens) =>
  [
    `Objective: review the change as the ${lens} lens. Focus: ${LENS_FOCUS[lens]}.`,
    `Brief: ${briefPath}`,
    `Diff: ${diffPath}`,
    'Output: findings only, at most 8, each with severity, path, line, summary, why it matters, a concrete fix, and your confidence 0-100. An empty list means clean.',
    'Tools: read the brief first, then the diff, then only the code you need around a cited line.',
    'Boundary: read-only. Every finding cites a changed line by its path and its line number in the source file, never its line number inside the patch file.',
  ].join('\n')

const testerPrompt = [
  'Objective: run the verify suite for this change.',
  `Brief: ${briefPath}`,
  'Output: one entry per command in the brief with PASS, FAIL, or NOT_RUN (tool missing), plus the relevant output lines for anything not PASS.',
  'Tools: run exactly the verify commands the brief lists.',
  'Boundary: read-only except for running commands. Never report a PASS you did not see.',
].join('\n')

phase('Review')
// Barrier on purpose: findings are deduplicated across all lenses before the
// validation step, and validation is skipped entirely when nothing blocks.
const [checksResult, ...reviews] = await parallel([
  () => agent(testerPrompt, { agentType: 'squad:tester', label: 'tester', phase: 'Review', schema: CHECKS_SCHEMA }),
  ...lenses.map(
    (lens) => () =>
      agent(reviewPrompt(lens), {
        agentType: `squad:${lens}`,
        label: `review:${lens}`,
        phase: 'Review',
        schema: FINDINGS_SCHEMA,
      }),
  ),
])

const lensesFailed = lenses.filter((_, i) => !reviews[i])
if (lensesFailed.length) log(`No result from: ${lensesFailed.join(', ')} (their findings are missing, not clean)`)
if (!checksResult) log('No result from tester: treat every check as not run')

// Merge by path:line. The highest severity wins and the lenses that raised it are kept.
const merged = new Map()
let belowConfidence = 0
reviews.forEach((review, i) => {
  if (!review) return
  for (const f of review.findings || []) {
    if ((f.confidence || 0) < MIN_CONFIDENCE) {
      belowConfidence++
      continue
    }
    const key = `${f.path}:${f.line}`
    const prev = merged.get(key)
    if (!prev) {
      merged.set(key, { ...f, lenses: [lenses[i]] })
    } else {
      if (!prev.lenses.includes(lenses[i])) prev.lenses.push(lenses[i])
      if (SEVERITY_RANK[f.severity] < SEVERITY_RANK[prev.severity]) {
        merged.set(key, { ...f, lenses: prev.lenses })
      }
    }
  }
})
if (belowConfidence) log(`Dropped ${belowConfidence} finding(s) below confidence ${MIN_CONFIDENCE}`)

const findings = [...merged.values()]
  .sort((a, b) => SEVERITY_RANK[a.severity] - SEVERITY_RANK[b.severity])
  .map((f, i) => ({ id: i + 1, ...f }))
const blockers = findings.filter((f) => f.severity !== 'Medium')
const dropped = []

if (blockers.length) {
  phase('Validate')
  const list = blockers
    .map((f) => `${f.id}. [${f.severity}] ${f.path}:${f.line} — ${f.summary}${f.why ? ` (${f.why})` : ''}`)
    .join('\n')
  const verdicts = await agent(
    [
      'Objective: validator mode. Try to REFUTE each finding below; do not agree to be agreeable and do not raise new findings.',
      `Brief: ${briefPath}`,
      `Diff: ${diffPath}`,
      'Findings:',
      list,
      'Output: one verdict per finding id: CONFIRMED (quote the path:line that proves it), REFUTED (what actually happens), UNPROVEN (what evidence is missing), or DUPLICATE (the same defect as another finding in this list; set duplicateOf to that finding id).',
      'A wrong line number is not a refutation: if the defect is real but cited at the wrong line, return CONFIRMED and set line to the correct source line.',
      'Tools: open each cited line and trace the claimed path end to end in the code.',
      'Boundary: read-only.',
    ].join('\n'),
    { agentType: 'squad:tech-lead', label: 'validate', phase: 'Validate', schema: VERDICTS_SCHEMA },
  )
  const byId = new Map(((verdicts && verdicts.verdicts) || []).map((v) => [v.id, v]))
  for (const f of blockers) {
    // A missing verdict is unverified, not refuted.
    const v = byId.get(f.id)
    f.verdict = v ? v.verdict : 'UNPROVEN'
    f.evidence = v ? v.evidence : 'validator returned no verdict for this finding'
    if (v && v.verdict === 'CONFIRMED' && Number.isInteger(v.line)) f.line = v.line
    if (v && v.verdict === 'DUPLICATE') {
      const original = findings.find((o) => o.id === v.duplicateOf && o.id !== f.id)
      if (original) {
        // Same defect raised twice: keep one finding, credit both sets of lenses.
        for (const l of f.lenses) if (!original.lenses.includes(l)) original.lenses.push(l)
        f.mergedInto = original.id
      } else {
        f.verdict = 'UNPROVEN'
        f.evidence = 'validator called this a duplicate of a finding that is not in the list'
      }
    }
  }
  for (const f of blockers.filter((b) => b.verdict === 'REFUTED')) dropped.push(f)
  if (dropped.length) log(`Validation refuted ${dropped.length} of ${blockers.length} blocking finding(s)`)
  const merged = blockers.filter((b) => b.mergedInto).length
  if (merged) log(`Merged ${merged} duplicate finding(s) into the finding they repeat`)
}

const kept = findings.filter((f) => f.verdict !== 'REFUTED' && !f.mergedInto)
const checks = (checksResult && checksResult.checks) || []
const failingChecks = checks.filter((c) => c.status === 'FAIL')
const confirmedBlockers = kept.filter((f) => f.verdict === 'CONFIRMED')

return {
  checks,
  testerMissing: !checksResult,
  findings: kept,
  dropped,
  lensesRun: lenses.filter((_, i) => reviews[i]),
  lensesFailed,
  // /squad:verify writes the report; this is the rule it applies.
  blocking: failingChecks.length > 0 || confirmedBlockers.length > 0,
  unconfirmed: kept.filter((f) => f.verdict === 'UNPROVEN').length,
}
