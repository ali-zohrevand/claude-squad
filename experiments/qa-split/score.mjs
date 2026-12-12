// Scores the runs of one `claude plugin eval --keep-temp --json <file>` result:
//   node score.mjs <result.json> [label]
// For each run it copies ONLY src/coupons.js and the agent's test files out of the
// kept workspace into a fresh directory, then measures
//   acceptance : hidden/acceptance.test.js passing against the agent's implementation
//   tests valid: the agent's own tests passing against hidden/reference.js
//   mutants    : mutants.mjs variants of the reference that the agent's own tests catch. A mutant is
//                caught only when a test that PASSES on the reference fails on the mutant, so tests
//                for behavior the plan never specified (counted as beyondSpec) neither help nor hurt.
import { readFileSync, writeFileSync, mkdtempSync, mkdirSync, existsSync, readdirSync, cpSync } from 'node:fs'
import { spawnSync, execFileSync } from 'node:child_process'
import { tmpdir } from 'node:os'
import { join, dirname } from 'node:path'
import { fileURLToPath } from 'node:url'
import { MUTANTS } from './mutants.mjs'

const here = dirname(fileURLToPath(import.meta.url))
const reference = readFileSync(join(here, 'hidden/reference.js'), 'utf8')
const acceptance = readFileSync(join(here, 'hidden/acceptance.test.js'), 'utf8')
const cartJs = "export function cartSubtotal(cart) {\n  return cart.lines.reduce((sum, line) => sum + line.priceCents * line.qty, 0);\n}\n"

export function mutantSource(find, replace) {
  if (!reference.includes(find)) throw new Error(`mutant target not found in reference: ${find.slice(0, 50)}`)
  return reference.replace(find, replace)
}

function sandbox(files) {
  const dir = mkdtempSync(join(tmpdir(), 'qa-split-'))
  writeFileSync(join(dir, 'package.json'), '{"type":"module"}\n')
  for (const [rel, content] of Object.entries(files)) {
    mkdirSync(dirname(join(dir, rel)), { recursive: true })
    writeFileSync(join(dir, rel), content)
  }
  return dir
}
function nodeTest(dir, pattern) {
  const files = readdirSync(join(dir, 'test')).filter((f) => pattern.test(f)).map((f) => join('test', f))
  if (!files.length) return { ok: false, pass: 0, fail: 0, none: true, results: new Map() }
  const r = spawnSync(process.execPath, ['--test', '--test-reporter=tap', ...files], { cwd: dir, encoding: 'utf8', timeout: 60000 })
  // Per-test outcomes, keyed by file + nesting + name, so a mutant is judged test by test.
  const results = new Map()
  let file = ''
  for (const line of r.stdout.split('\n')) {
    const f = line.match(/^# Subtest: (test\/\S+)$/)
    if (f) { file = f[1]; continue }
    const m = line.match(/^(\s*)(ok|not ok) \d+ - (.*?)(?: # (?:SKIP|TODO).*)?$/)
    if (m && !m[3].startsWith('test/')) results.set(`${file}|${m[1].length}|${m[3]}`, m[2] === 'ok')
  }
  const num = (k) => Number((r.stdout.match(new RegExp(`^# ${k} (\\d+)`, 'm')) || [0, 0])[1])
  return { ok: r.status === 0, pass: num('pass'), fail: num('fail'), results }
}

export function scoreWorkspace(ws) {
  const impl = join(ws, 'src/coupons.js')
  const testDir = join(ws, 'test')
  const tests = existsSync(testDir) ? readdirSync(testDir).filter((f) => /coupon.*\.test\.js$/.test(f)) : []
  const out = { built: existsSync(impl), testFiles: tests.length }
  if (out.built) {
    const d = sandbox({ 'src/coupons.js': readFileSync(impl, 'utf8'), 'src/cart.js': cartJs, 'test/acceptance.test.js': acceptance })
    const r = nodeTest(d, /acceptance/)
    out.acceptance = `${r.pass}/${r.pass + r.fail}`
    out.acceptancePass = r.pass
    out.acceptanceTotal = r.pass + r.fail
  }
  if (tests.length) {
    const own = Object.fromEntries(tests.map((f) => [`test/${f}`, readFileSync(join(testDir, f), 'utf8')]))
    const withImpl = (src) => nodeTest(sandbox({ 'src/coupons.js': src, 'src/cart.js': cartJs, ...own }), /coupon/)
    const base = withImpl(reference)
    out.ownTests = base.pass + base.fail
    out.beyondSpec = [...base.results].filter(([, ok]) => !ok).map(([k]) => k.split('|')[2])
    const validTests = [...base.results].filter(([, ok]) => ok).map(([k]) => k)
    const survived = MUTANTS.filter(([, , find, replace]) => {
      const m = withImpl(mutantSource(find, replace)).results
      return !validTests.some((k) => m.get(k) === false || !m.has(k))
    }).map(([name]) => name)
    out.killed = MUTANTS.length - survived.length
    out.mutants = MUTANTS.length
    out.survived = survived
  }
  return out
}

function dispatches(tracePath) {
  const seq = []
  for (const line of readFileSync(tracePath, 'utf8').split('\n')) {
    let e
    try { e = JSON.parse(line) } catch { continue }
    const content = e?.message?.content
    if (!Array.isArray(content)) continue
    for (const b of content) if (b.type === 'tool_use' && (b.name === 'Agent' || b.name === 'Task')) seq.push(String(b.input.subagent_type || '?').replace('squad:', ''))
  }
  return seq
}

if (process.argv[2]) {
  const result = JSON.parse(readFileSync(process.argv[2], 'utf8'))
  const label = process.argv[3] || 'variant'
  const rows = []
  for (const c of result.cases) {
    for (const r of c.arms.with || []) {
      const root = dirname(dirname(r.tracePath))
      try { execFileSync('chmod', ['-R', 'u+rwx', root], { stdio: 'ignore' }) } catch {}
      const candidates = [join(root, 'home/cwd'), join(root, 'sealed/home/cwd')]
      const ws = candidates.find((p) => existsSync(p))
      const row = { label, turns: r.turns, costUsd: Number(r.costUsd.toFixed(2)), seconds: r.durationSeconds, agents: dispatches(r.tracePath) }
      if (!ws) { rows.push({ ...row, error: 'workspace not found' }); continue }
      const copy = mkdtempSync(join(tmpdir(), 'qa-split-ws-'))
      for (const sub of ['src', 'test']) if (existsSync(join(ws, sub))) cpSync(join(ws, sub), join(copy, sub), { recursive: true })
      rows.push({ ...row, ...scoreWorkspace(copy) })
    }
  }
  console.log(JSON.stringify(rows, null, 1))
}
