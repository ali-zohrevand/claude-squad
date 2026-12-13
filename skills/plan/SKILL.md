---
name: plan
description: PLAN phase — turn a feature into a written, stack-aware implementation plan saved in the repo. Cheap stack detection from injected context, a fast lane for trivial changes, then only the lenses that apply (product-owner, tech-lead, frontend-dev, backend-dev, qa) in parallel, reconciled into one plan with directions, decisions, and verification commands.
argument-hint: <feature or problem to plan>
---

You are orchestrating the squad's **PLAN** phase for: **$ARGUMENTS**

<goal>
A written plan, saved in the repo, that a single writer could follow without asking questions. Read-only: no product code is written. A list of ideas, a survey of options, or a plan with "TBD" in it is not the deliverable.
</goal>

<principles>
Load `squad:method` once (Skill tool) and follow it: shape before polish, ask the review questions first, never start from nothing, go wide then decide, restraint. Make routine calls yourself and log them under Decisions.
</principles>

<inputs>
Stack signals (already read for you; do not dispatch an agent to rediscover them):
- Manifests present: !`ls package.json go.mod composer.json nest-cli.json vite.config.ts vite.config.js phpstan.neon .golangci.yml pyproject.toml 2>/dev/null | tr '\n' ' ' || true`
- package.json deps: !`node -e "try{const p=require('./package.json');console.log(Object.keys({...p.dependencies,...p.devDependencies}).join(' '))}catch(e){console.log('(none)')}" 2>/dev/null || echo '(none)'`
- Scripts: !`node -e "try{console.log(Object.keys(require('./package.json').scripts||{}).join(' '))}catch(e){}" 2>/dev/null || true`
- Design system: !`ls -d DESIGN.md docs/DESIGN.md pubspec.yaml app.json ios android 2>/dev/null | tr '\n' ' ' || true`
- House rules (CLAUDE.md, first 60 lines): !`head -60 CLAUDE.md 2>/dev/null || echo '(no CLAUDE.md)'`
- Lessons from earlier phases: !`tail -15 docs/squad/lessons.md 2>/dev/null || echo '(none yet)'`
- Library: !`cat docs/squad/library/INDEX.md ~/.claude/library/INDEX.md 2>/dev/null | grep '^- ' | sed "s#~/#$HOME/#g" | head -12 || true`
- Today: !`date +%F 2>/dev/null || echo unknown`
</inputs>

<workflow>
1. **Fast lane.** If the change is trivial (one file or a copy of a pattern already in the repo, no new interface, nothing touching auth or data), write the plan yourself from the signals above: no agents. Go to step 5 and log the call under Decisions.
2. **Intent (open-ended requests only).** If the request is vague, settle the one-sentence idea and the user outcome first (`superpowers:brainstorming` when installed). Skip for a well-specified change.
3. **Brief.** From the stack signals, write the stack report yourself (languages, frameworks, key dirs, verify commands from the repo's scripts, else from `squad:stack-conventions`). Write `squad-brief.md` to your scratchpad with the stack, the request, the one question the feature answers, any lesson above that applies, and any library cards that match (method § Library). Pass its path to every agent.
4. **Fan out, only the lenses that apply, in ONE message (parallel, read-only).**
   - **product-owner** → stories, acceptance criteria as WHEN/THEN, cut list. Benchmark only if user-facing and novel.
   - **tech-lead** → approach anchored to real paths, directions table for any fork, build list with file ownership, risks.
   - **ux-designer** → only if the feature adds or reshapes a screen or a flow that people use, and the user said yes to a design (method § The designer is asked for: ask before this step; with nobody to ask, there is no designer): the design spec and a prototype it has built and looked at (job and decision, every state, the phone and the wide layout, the system, checks). Ask for the design; do not tell it to match a thin current style or to keep it short. Not for a change no one will see.
   - **frontend-dev** → only if there is UI work. **backend-dev** → only if there is server/data work.
   - **qa** → test strategy mapping each acceptance criterion to a case.
   A small, single-domain feature needs tech-lead + qa, not five agents; for a new screen, ask the user whether they want it designed, because a plan that does not say what the person sees leaves the writer to invent it; the answer goes under Decisions so `/squad:implement` does not ask again. For a design fork the first pass cannot settle, re-dispatch tech-lead once with the Agent tool's `model: fable` override rather than adding lenses.
5. **Synthesize.** Reconcile PO scope with TL design; surface conflicts, do not bury them. An unknown that would change the goal is written as `[NEEDS CLARIFICATION: <question>]` under open questions, never guessed. When `superpowers:writing-plans` is installed, borrow its task granularity (small steps with exact paths and commands); the sections, the save path, and the handoff are the ones defined here.
6. **Save.** Write the plan to `docs/squad/plans/<today>-<short-slug>.md`, or to the plans directory `CLAUDE.md` names. Never leave it only in the scratchpad: `/squad:implement` reads it in a later session.
</workflow>

<delivery>
The plan document contains, in order: one-sentence idea and user outcome · stack report · **Directions** (2 or 3 side by side, winner marked, why; for a fast-lane plan one line saying there was no real fork) · approach with file-level changes citing existing code by path · the **design spec** when ux-designer wrote one, with the prototype and its screenshots copied next to the plan so they outlive the session · build list with ownership and sequential/independent marks · acceptance criteria (WHEN/THEN) · test strategy · exact verification commands · **Decisions** (one line each) · open questions for a human.

Your reply carries the plan's path, the chosen direction, the **Decisions** list, and the open questions, so the plan can be approved without opening the file. If the plan will be shared with a team, offer to publish it as an Artifact page.
</delivery>

<verification>
Before presenting: every "reuse X" names a real path (check with Glob); every verify command exists in the repo's scripts or the conventions file; no "TBD"; the plan file exists at the path you report. Then present and stop. Suggest `/squad:implement <plan path>`.
</verification>
