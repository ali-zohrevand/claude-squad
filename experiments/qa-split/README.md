# Experiment: who writes the tests in `/squad:implement`?

**Question.** Anthropic's multi-agent guidance says the agent building a feature should also write its tests, because a hand-off between a test writer and an implementer loses context. squad 0.4.0 had `qa` write the failing tests and `backend-dev` / `frontend-dev` make them pass. Does splitting the roles buy quality, and what does it cost?

**Answer (2026-12-12).** On this task, no measurable quality difference, and the split costs about 20% more. squad 0.5.0 lets the writer own its tests and keeps `qa` for the plan and for tests that cross slices.

## Setup

- **Task.** `cases/implement-coupons/`: a ready plan for `applyCoupons(cart, coupons, now)` with ten WHEN/THEN acceptance criteria (percent and fixed coupons, rounding, expiry, validation, dedupe, clamping). Big enough to be past squad's fast lane, so `/squad:implement` goes through its writers.
- **Variant A** — squad 0.4.0 as released: `qa` writes the failing tests, `backend-dev` makes them pass.
- **Variant B** — identical except step 6 of `skills/implement/SKILL.md`: `backend-dev` writes its own failing tests, then makes them pass.
- **Runs.** 3 per variant, `claude plugin eval --ablation none`, Claude Code 2.1.332, same machine, same session model.

## How it was scored

`score.mjs` copies only `src/coupons.js` and the agent's coupon tests out of each run, then measures:

| Measure | What it is |
|---|---|
| Acceptance | `hidden/acceptance.test.js` (13 cases the agents never see) against the agent's implementation |
| Bugs caught | 13 mutants of `hidden/reference.js` (`mutants.mjs`), each breaking one criterion. A mutant counts as caught when a test that passes on the reference fails on it |
| Beyond spec | agent tests that fail on the reference: rules for input the plan never specifies |

`node selfcheck.mjs` proves the yardstick first: the reference passes all 13 hidden cases and the hidden test catches all 13 mutants.

The yardstick was itself caught once. The agents' tests failed on the first reference because `Math.round(3000 * 1.15 / 100)` is 34, not the 35 the plan's "round half up" asks for (float noise). The reference was fixed, the case added to the hidden test, and a `float-noise` mutant added, before the results below were scored.

## Results

| | A: qa writes tests | B: writer writes tests |
|---|---|---|
| Hidden acceptance | 13/13, 13/13, 13/13 | 13/13, 13/13, 13/13 |
| Bugs caught by the agent's tests | 13/13, 13/13, 13/13 | 13/13, 13/13, 13/13 |
| Cost per run | $1.20, $1.25, $1.30 (mean $1.25) | $1.03, $1.08, $1.03 (mean $1.05) |
| Wall time (mean) | 227 s | 205 s |
| Tests written (mean) | 43 | 28 |
| Beyond-spec tests (mean) | 3.0 | 1.0 |
| Agents dispatched | qa, backend-dev, tester, tech-lead, qa, backend-dev | (tester), backend-dev, tester, tech-lead, backend-dev |

## Limits

- **Ceiling.** Both variants scored perfectly on both quality measures, so this task cannot show a quality *gain* from either; it shows that removing the split lost nothing here. A harder task could separate them.
- **One writer, backend only.** Nothing here measures a change that spans frontend and backend. That is why `qa` still writes the tests for criteria that cross slices.
- **n = 3 per variant.** Enough to see a consistent cost gap (no overlap between the arms), not enough to rule out a small quality effect.

## Re-running

```bash
S=$(mktemp -d)
node experiments/qa-split/selfcheck.mjs
# variant A is the plugin as it was at squad 0.4.0 (git worktree at tag squad--v0.4.0);
# variant B is that worktree with step 6 changed as described above
claude plugin eval <plugin-dir> --eval-dir experiments/qa-split/cases --scaffold --trust-plugin \
  --ablation none --keep-temp --allow-tools Bash Write Edit --max-cost-usd 12 --json $S/result.json
node experiments/qa-split/score.mjs $S/result.json A
```

Each variant costs about $3.50 for 3 runs.
