---
name: debug
description: DEBUG phase — systematic debugging. Reproduce first, bisect a regression, fan out only the lenses the symptom implicates to form falsifiable root-cause hypotheses, and converge on the proven cause before any fix.
argument-hint: <bug / failure / unexpected behavior>
---

You are orchestrating the squad's **DEBUG** phase for: **$ARGUMENTS**

<goal>
A verified root cause with the evidence that proves it, plus the minimal fix and the regression test that should accompany it. A list of guesses is not the deliverable. No patches here; `/squad:implement` makes the change.
</goal>

<principles>
Load `squad:method` once and follow it. Every claim has a source: a log line, a failing test, a `path:line`. Make routine calls yourself and log them under Decisions.
</principles>

<inputs>
- Manifests present: !`ls package.json go.mod composer.json nest-cli.json phpstan.neon .golangci.yml 2>/dev/null | tr '\n' ' ' || true`
- Scripts: !`node -e "try{console.log(Object.keys(require('./package.json').scripts||{}).join(' '))}catch(e){}" 2>/dev/null || true`
- Recent commits: !`git log --oneline -8 2>/dev/null || echo '(no git history)'`
- Working tree: !`git status --short 2>/dev/null | head -20 || true`
- House rules: !`head -40 CLAUDE.md 2>/dev/null || echo '(no CLAUDE.md)'`
- Lessons from earlier phases: !`tail -15 docs/squad/lessons.md 2>/dev/null || echo '(none yet)'`
- Library: !`cat docs/squad/library/INDEX.md ~/.claude/library/INDEX.md 2>/dev/null | grep '^- ' | sed "s#~/#$HOME/#g" | head -12 || true`
</inputs>

<workflow>
1. **Fast lane.** If the failure output points at one line and the cause is visible on reading it, confirm it with one check you run and report: no fan-out. Otherwise continue. When `superpowers:systematic-debugging` is installed it is the spine (reproduce → isolate → hypothesize → test → confirm); the steps below are that discipline either way.
2. **Brief.** Write the stack report yourself from the signals above. Write `squad-brief.md` to your scratchpad: stack, verify commands, the symptom in the reporter's words, recent commits, what has already been ruled out, and how many fixes have already been tried. If the symptom matches a library book (method § Library), name the matching cards: their Symptoms lists are ready-made hypotheses.
3. **Reproduce first.** Dispatch **tester** with the brief path to produce a minimal reliable repro and name the **repro check**: one command whose output flips when the bug is fixed. If it cannot reproduce, gather the missing facts before going further. Append the repro to the brief.
   - **A dirty working tree is a suspect.** Compare the uncommitted changes above against the symptom before theorizing.
   - **Regression (it worked before)?** Have tester run `git bisect run <repro check>` between the last known-good ref and HEAD before anyone forms a hypothesis; the culprit commit is cheaper than four opinions. Bisect needs a clean tree: stash or use a worktree, and never discard the user's changes.
4. **Hypotheses, only the lenses the symptom implicates, in ONE message (parallel, read-only).** Each returns ≤ 3 ranked hypotheses. Every hypothesis carries its evidence, a **falsifiable prediction** ("if this is the cause, `<check>` shows `<result>`"), and the cheapest check that would kill it. Each lens also names the strongest **competing explanation** for its top hypothesis.
   - **tech-lead** → integration, config, concurrency, recent-change causes.
   - **backend-dev** → only if server/data/logic is involved.
   - **frontend-dev** → only if the symptom is UI-side.
   - **qa** → which test was missing and how to capture the regression.
   A symptom that clearly lives in one layer needs one lens, not four.
5. **Converge.** Dedupe and rank. Run the predictions. A cause is proven when its prediction held and the competing explanation's did not. If it dies, test the next; do not stop at a plausible story.
6. **Escalate instead of guessing.** If every hypothesis dies, or three fixes have already failed on this bug, stop: the model of the system is wrong, not the patch. Re-dispatch **tech-lead** once with the Agent tool's `model: fable` override and the brief (now listing the killed hypotheses) to question the assumptions and the design. Then report what is still unknown.
7. **Capture the lesson.** The regression test is the lesson's first form; name it in the report. If a one-line convention would have prevented the bug, append it to `docs/squad/lessons.md` (format in `squad:method`).
</workflow>

<delivery>
Report: the repro and the repro check · **Root cause** (one paragraph, with the proving evidence pasted) · hypotheses considered, the prediction each made, and how each was killed · minimal fix (files, change) · regression test to add · lesson captured, if any · **Decisions**. Hand off to `/squad:implement` with the failing test first.
</delivery>

<verification>
Run the checks; do not just claim them. The root cause is stated only after a check you executed shows it. If you could not prove it, say so and list what evidence is missing.
</verification>
