---
name: implement
description: IMPLEMENT phase — hybrid single-writer build. Brief once, a fast lane for trivial changes, design in parallel with only the lenses that apply, then write serially by file ownership with TDD, run the verify suite in the background, cap the fix loop, and gate on a fresh review before claiming done.
argument-hint: <plan, task, or path to a plan file>
---

You are orchestrating the squad's **IMPLEMENT** phase for: **$ARGUMENTS**

<goal>
Working, verified code on a branch, with tests that failed before and pass after. Green verify output pasted, review clean. "Implemented, should work" is not the deliverable.
</goal>

<principles>
Load `squad:method` once and follow it. **Never run two writer agents at once**; parallel writers corrupt shared files. Design fans out; writing is serial and partitioned by file ownership. Make routine calls yourself and log them under Decisions.
</principles>

<inputs>
- Manifests present: !`ls package.json go.mod composer.json nest-cli.json phpstan.neon .golangci.yml 2>/dev/null | tr '\n' ' ' || true`
- Scripts: !`node -e "try{console.log(Object.keys(require('./package.json').scripts||{}).join(' '))}catch(e){}" 2>/dev/null || true`
- Branch / tree: !`git branch --show-current 2>/dev/null || echo '(not a git repo)'`, !`git status --short 2>/dev/null | wc -l | tr -d ' ' || echo '?'` changed files
- Design system: !`ls -d DESIGN.md docs/DESIGN.md pubspec.yaml app.json ios android 2>/dev/null | tr '\n' ' ' || true`
- House rules: !`head -40 CLAUDE.md 2>/dev/null || echo '(no CLAUDE.md)'`
- Lessons from earlier phases: !`tail -15 docs/squad/lessons.md 2>/dev/null || echo '(none yet)'`
- Library: !`cat docs/squad/library/INDEX.md ~/.claude/library/INDEX.md 2>/dev/null | grep '^- ' | sed "s#~/#$HOME/#g" | head -12 || true`
</inputs>

<workflow>
1. **Brief.** If `$ARGUMENTS` is a plan file, read it. Write the stack report yourself from the signals above. Write `squad-brief.md` to your scratchpad: stack, verify commands, the agreed design, acceptance criteria (WHEN/THEN), a first draft of file ownership, any lesson above that applies, and any library cards that match (method § Library). Pass its path to every agent.
2. **Fast lane.** If the change is trivial (one writer's domain, a handful of lines, no new interface, nothing touching auth or data): skip steps 3 and 5. The one owning writer writes the failing test and then the change. Continue from step 7. A new screen or a reshaped flow is never the fast lane, however little code it is.
3. **Ownership.** Dispatch **tech-lead** with the brief path to confirm the approach (reuse over new code) and return **non-overlapping file ownership** per writer plus an ordered build list. Skip this when the plan already carries ownership and a build list; a plan from `/squad:plan` does.
4. **Workspace and baseline.** Work on a branch, never the default one. For anything non-trivial use a git worktree so the main checkout stays clean (`superpowers:using-git-worktrees` when installed, otherwise the native worktree tool or `git worktree add`). Before the first edit, dispatch **tester** in the background for a baseline run, so a failure that was already there is not blamed on this change.
5. **Design review, only the lenses the change touches, in ONE message (parallel, read-only).** **ux-designer** when the change adds or reshapes a screen or flow, the brief carries no design spec, and the user chose a design option (method § The designer is asked for: ask first, before this step; with nobody to ask, there is no designer): it builds a prototype in the scratchpad, looks at it, and returns the spec with the prototype path; you put both in the brief, and frontend-dev builds to them. When it founded the design system because the repo had none, its proposed `DESIGN.md` goes into the repo with the screen (frontend-dev owns the file; log it under Decisions), so the next screen is built to the same system. Ask it for the design of the screen, give it the scratchpad path, and stop there: do not tell it to match the current style, to keep it simple, or to stay under a word count below its own, because each of those turns a designer into a checklist. Once the user has chosen a design option you do not skip the designer to save cost and do not replace it by writing the spec yourself: the writer builds what it is given, and no later step designs the screen. Dispatch it before frontend-dev's diff plan, not beside it, since the plan depends on the design. frontend-dev (diff plan) if UI; backend-dev if server/data; qa for the test plan (one case per acceptance criterion, plus the boundaries the criteria name) when there are more than a few criteria; security-owasp **only** if auth, data access, input handling, secrets, or external/LLM calls are involved. For a single-domain task, one agent or none. Each returns a diff plan, not code. Fold it into the brief.
6. **Write, serially, test-first.** Red, then green, then tidy (`superpowers:test-driven-development` when installed). The agent that builds a slice writes its tests: it already holds the context, and a hand-off to a separate test writer measured no gain in quality for about 20% more cost (`experiments/qa-split/`). One writer at a time, each told its owned paths, the brief path, and qa's test plan when there is one:
   1. **backend-dev** writes the failing tests for its slice from the acceptance criteria, pastes the failing run, then makes them pass.
   2. **frontend-dev** does the same for its slice.
   3. **qa** writes tests only for acceptance criteria that cross slices (an end-to-end flow through both frontend and backend), after the slices are green. A change with one writer has no such criteria; skip it.
   Wait for each to finish before the next starts. Tests cover what the acceptance criteria say; behavior the plan does not specify is listed as an open question, not tested into existence. Keep changes minimal and matched to existing patterns.
7. **Verify suite, capped fix loop.** Dispatch **tester** with `run_in_background` to run the full suite from the brief. While it runs, start step 8. On a failure, **continue the owning writer** (same agent, context intact) with the failing lines; do not start a fresh writer. **At most three fix rounds per failing check.** A second or third round needs a failing check, or a Critical or High finding still open; a Medium finding is listed as open in the report, not bought with another round. A fix round fixes what was found and adds no behavior the request did not ask for. After the third, stop: report the failing output and what was tried, and hand off to `/squad:debug`. A fourth patch on a wrong model of the problem costs more than finding the cause.
8. **Fresh review.** The writer does not grade its own work. Run a fresh-context review scoped to correctness and requirement gaps: `/code-review` (bugs only), or `feature-dev:code-reviewer` when installed, or **tech-lead** as single reviewer. When the user chose the full design, visible UI has a second reviewer that is part of the gate: a fresh **ux-designer** in review mode (a new agent with the Agent tool's `model: sonnet` override, not the one that designed, which would carry every picture it opened), given the paths of the prototype and its contact sheets, to look at the rendered screens at phone and desktop size against the spec and the prototype and to score them on the craft bar. One review and one re-check after the fixes is the budget for this lens; a third look needs a Critical finding still open. Fix real findings via the owning writer; they count toward the three rounds. Cleanups are not a gate; suggest `/simplify` afterwards.
9. **Capture the lesson.** If the fix loop or the review disproved something the plan assumed, append one line to `docs/squad/lessons.md` (format in `squad:method`).
</workflow>

<delivery>
Report: files changed per writer · the failing-then-passing test output (before/after pair) · the verify table from tester, with failures that were already in the baseline marked as such · review result · fix rounds used · **Decisions** · what was left out and why. List only the checks that were actually run. Suggest `/squad:verify` for the multi-lens sign-off.
</delivery>

<verification>
Run these; do not just claim them: the new tests fail before the change and pass after; the full verify suite is green with output pasted; the fresh review has no open correctness finding; when the user chose a design option, the screen was built from ux-designer's prototype and spec, and with the full design its rendered result was reviewed by ux-designer. Do not claim done until all of these are true. If the fix loop hit its cap, say so plainly instead of claiming done.
</verification>
