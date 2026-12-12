---
name: verify
description: VERIFY phase — review a change from every lens that applies (tech-lead, tester, and conditionally PO, frontend, backend, QA, security/OWASP) in parallel, have a fresh reviewer try to refute each blocking finding, then consolidate into one severity-ranked, high-signal GO / NO-GO.
argument-hint: [scope — path, ref range, or empty for the current diff]
---

You are orchestrating the squad's **VERIFY** phase. Scope: **$ARGUMENTS** (default: staged + unstaged changes plus unpushed commits).

<goal>
One trustworthy GO / NO-GO with only findings that matter, each with `path:line`, why it matters, and a concrete fix. A long list of nitpicks is not the deliverable, and neither is a blocker nobody checked.
</goal>

<principles>
Load `squad:method` once and follow it. Skip a lens before you shrink one. Every finding has a source. Make routine calls yourself and log them under Decisions.
</principles>

<inputs>
Already read for you; do not dispatch an agent to rediscover them:
- Manifests present: !`ls package.json go.mod composer.json nest-cli.json phpstan.neon .golangci.yml 2>/dev/null | tr '\n' ' ' || true`
- Scripts: !`node -e "try{console.log(Object.keys(require('./package.json').scripts||{}).join(' '))}catch(e){}" 2>/dev/null || true`
- Changed files: !`git diff --stat HEAD 2>/dev/null | tail -25 || true`
- Unpushed commits: !`git log --oneline @{upstream}..HEAD 2>/dev/null | head -10 || true`
- Browser tests: !`ls playwright.config.ts playwright.config.js playwright.config.mjs 2>/dev/null | tr '\n' ' ' || true`
- Recent plans: !`ls -t docs/squad/plans 2>/dev/null | head -3 || true`
- Design system: !`ls -d DESIGN.md docs/DESIGN.md pubspec.yaml app.json ios android 2>/dev/null | tr '\n' ' ' || true`
- House rules: !`head -40 CLAUDE.md 2>/dev/null || echo '(no CLAUDE.md)'`
- Library: !`cat docs/squad/library/INDEX.md ~/.claude/library/INDEX.md 2>/dev/null | grep '^- ' | sed "s#~/#$HOME/#g" | head -12 || true`
</inputs>

<workflow>
1. **Classify (you, not an agent).** From the changed files decide which areas are touched: frontend, visible UI (markup, styles, components, or copy that changes what people see or touch), backend, tests, docs-only, and security-sensitive (auth, data access, input handling, secrets, external/LLM calls). Write the stack report from the signals above.
2. **Brief.** Capture the diff once (`git diff HEAD` plus `git diff @{upstream}..HEAD` when there are unpushed commits, or the diff for the given scope) into `squad-diff.patch` in your scratchpad, and write `squad-brief.md` next to it with the stack, verify commands, touched areas, and the acceptance criteria from the plan this change implements when one of the recent plans matches. Add any library cards that match the touched areas (method § Library). If frontend files changed and a Playwright config is listed above, add the Playwright run to the verify commands, scoped to the specs that cover the changed components when the suite is large. Pass both paths; never paste the diff into delegations. Tell every lens to cite a finding by its line number in the source file, not its line number inside the patch file; two lenses that cite the same bug at different lines look like two bugs.
3. **Cost gate.** Pick the cheapest lane that fits.
   - **Docs-only or pure formatting:** tester only.
   - **Tiny** (one file, a few dozen changed lines, not security-sensitive): review it yourself. You did not write it, so yours is the fresh context; if this session did write the change, use the next lane instead. Run the suite yourself and confirm any blocker by running it: a repro is a stronger proof than a second opinion. No agents; go to step 6.
   - **Small and single-domain** (one area, a handful of files): **tester** in the background and **tech-lead** as the single reviewer, plus **security-owasp** when the change is security-sensitive, however small it is, and **ux-designer** when it is visible UI; then go to step 5.
   - **Large or spanning domains:** fan out (step 4).
4. **Fan out, only the lenses that apply, in ONE message (parallel, read-only).**
   - **tester** → always, `run_in_background`: run the verify suite, PASS/FAIL with output.
   - **tech-lead** → always: correctness, conventions, reuse vs duplication, complexity.
   - **product-owner** → only if acceptance criteria exist or the change is user-facing: MET / NOT MET per criterion.
   - **frontend-dev** → only if frontend files changed: states, accessibility, data flow; a user-facing flow in the diff with no browser spec is reported as a coverage gap.
   - **ux-designer** → only if the change is visible UI: can everyone finish the task, does every state exist, does it follow the design system and the platform. It reviews the rendered screens from screenshots when the UI can be run, and says so when it could not.
   - **backend-dev** → only if backend files changed: contracts, data integrity, error handling, hot spots; migrations and queries on large tables when the diff touches them.
   - **qa** → only if logic changed: which edge case is untested.
   - **security-owasp** → only if security-sensitive code changed. Optionally also run the built-in `/security-review` as a second gate.
   Agents run at their pinned effort; do not raise it unless a finding needs deeper analysis. If the user has opted into multi-agent workflows (ultracode / "use a workflow"), run this plugin's `squad:verify-fanout` workflow with `args: {briefPath, diffPath, lenses}` instead (`lenses` is the list of agent names you would have dispatched, without tester); it performs steps 4 and 5 and returns the checks and the validated findings. Otherwise use the Agent tool.
5. **Validate the blockers.** Collect the background tester result. Merge and dedupe the findings, confidence ≥ 80 only. A blocker you reproduced by running it is already CONFIRMED. If any other are Critical or High, dispatch ONE fresh **tech-lead** (a new agent, not the reviewer continued) in validator mode with the diff path and the list: it tries to refute each and returns CONFIRMED (with the line that proves it), REFUTED (why), or UNPROVEN. Drop REFUTED findings. Keep UNPROVEN ones, marked "unconfirmed". A real defect cited at the wrong line is CONFIRMED with the line corrected, not refuted, and the same defect raised twice is merged into one finding. No Critical or High findings: skip this step.
6. **Consolidate.** ONE report by severity (Critical → High → Medium). A NO-GO needs a failing check or at least one CONFIRMED blocker; unconfirmed findings alone make it "GO with items for a human look". If the `ReportFindings` tool is available, also report the findings through it, with the validator's verdict on each. If a confirmed finding shows a convention the repo is missing, append one line to `docs/squad/lessons.md` (format in `squad:method`).
</workflow>

<delivery>
Report: verify table (PASS/FAIL per command) · findings, each `path:line` · what is wrong · why it matters · concrete fix · validator verdict for Critical/High · acceptance verdicts when criteria exist · **GO / NO-GO** with the ordered blockers if no-go · **Decisions** (which lenses were skipped and why, which findings were dropped by validation).
</delivery>

<verification>
Every finding cites a line that exists in the diff; every PASS cites command output from tester, not a claim; every blocker behind a NO-GO was confirmed by the validator, reproduced by a command you ran, or is a failing check. A NO-GO names at least one blocker a writer can act on.
</verification>
