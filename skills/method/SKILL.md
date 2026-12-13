---
name: method
description: The squad's shared working method — design principles, the fast lane, the brief file every phase writes once and passes by path, durable plans and lessons, finding validation, the one-line decision log, model and token rules, and output caps. Loaded once per phase by the orchestrator; agents follow it without reloading.
user-invocable: false
---

# Squad method

Load this once at the start of a phase. Agents get the relevant parts inside their brief; they do not reload it.

## Principles (how the squad works)

1. **Shape before polish.** Settle the one idea, the user outcome, and the smallest correct model of the change first. Polish (naming, style, docs) is the last pass.
2. **Ask the review questions before designing.** Who is this for? What changes for them? Does this need a new name, or can it stay invisible inside what exists?
3. **Never start from nothing.** Anchor every design to real paths in this repo. Name the file and function you will extend before proposing new ones.
4. **Go wide, then decide.** For any real fork, put 2 or 3 directions side by side, mark the winner, and say why in one line. The plan doubles as the decision log.
5. **Restraint is taste.** You can build anything, so cut whatever does not serve the outcome. Fewer files, fewer agents, fewer words.
6. **Every claim has a source.** A finding has `path:line`. A pass/fail has command output. A number has where it came from, or it goes.
7. **Run the checks; do not claim them.** Verification is executed, with output pasted, before anything is called done.
8. **The author does not grade the work.** A review comes from a fresh context, and a blocking finding is checked by someone who did not raise it. Writing tests is not grading: the agent that builds a slice writes its tests, because it already holds the context.

## Fast lane

Every phase starts by asking whether the squad is needed at all. A trivial change (one file or one domain, a handful of lines, a pattern the repo already has, nothing touching auth or data) takes the fast lane: the orchestrator does the thinking itself and dispatches one agent or none. Log the call under Decisions. When in doubt between the fast lane and a fan-out, take the fast lane and let verification catch what it missed; a wasted fan-out is never refunded.

## Autonomy

Make routine creative and technical calls yourself. Log each one as a single line under **Decisions** in the phase output: `- <call made> — <why, 10 words>`. Stop and ask only for: missing rights (external services, secrets), unsafe or destructive actions, or an ambiguity that changes the goal. Such an ambiguity is written as `[NEEDS CLARIFICATION: <question>]`, never guessed.

## The brief (write once, pass by path)

Before fanning out, write ONE file, `squad-brief.md`, to your scratchpad directory (fall back to `/tmp/squad-brief.md`). Pass its absolute path to every agent. Never paste the diff or the design into N delegation prompts; each paste is paid again in your own context.

```markdown
# Brief — <phase> — <one-line task>
## Stack
<languages, frameworks, key dirs, exact verify commands, house rules from CLAUDE.md>
## Scope
<files/areas touched; for verify: `git diff --stat` and the diff itself, or a path to it>
## Design / ownership        (implement only)
<agreed approach; owned paths per writer>
## Design spec               (visible UI only; from ux-designer, with the prototype path; or the path to DESIGN.md)
## Acceptance criteria        (when they exist; WHEN <situation> THEN <observable result>)
## Lessons that apply         (from docs/squad/lessons.md)
## Library cards               (only when a book matches: `<lens>: <absolute card path>`)
## Decisions
- ...
```

Each delegation is the brief path plus four short lines: the **objective**, the **output format**, which **tools or commands** to use, and the **boundary** (read-only, or the owned paths). Agents: if a brief path is given, read it and skip stack detection and skill loading. Only re-detect when there is no brief.

## Library (reference cards, optional)

A library is a folder of book cards: `docs/squad/library/` in the repo, or `~/.claude/library/` for the user. The phase's injected context lists its books, one line each with the topics the book covers. Skip this section when there is no library, when no book's topics match the task, and in any lane with no agents (fast lane, verify's docs-only and tiny lanes): measured on small diffs, cards there added cost and caught nothing extra.

When a book matches:

1. Read that book's `BOOK.md` (one line per card) and pick at most 3 cards whose "use when" matches the scope.
2. List them in the brief under **Library cards**, each next to the one or two lenses that should read it. An agent reads only the cards named for it, before forming its view.
3. A card is a prompt for what to check, not evidence. A finding that came from a card still needs `path:line` and the sequence that goes wrong: who does what, in what order, and the wrong result. "Consider X" with no sequence is not reported.
4. Follow a card's pointer into `sections/` only when the card cannot settle the question, and read only the pointed heading (grep it, then read about 80 lines). Never read a whole chapter: one is about 30,000 tokens.
5. When a card decided something, cite it in the Decisions line or the finding: `(DDIA 2e ch 8)`.

## Durable artifacts (what outlives the session)

The scratchpad is for the brief and the diff. Anything a later session needs goes in the repo:

- **Plans** → `docs/squad/plans/<YYYY-MM-DD>-<slug>.md` (or the plans directory `CLAUDE.md` names).
- **Lessons** → `docs/squad/lessons.md`, one line each, appended only when a check or a reviewer disproved something the squad believed:
  `- <YYYY-MM-DD> · <area> · <what is true, as a rule to follow> · <evidence: test name, path:line, or commit>`
  Capture a lesson in its cheapest durable form first: a regression test, then a lint rule, then this file. Plan, debug, and implement read the last lines back at load. Never write to the user's `CLAUDE.md`; propose the line instead.

## The designer is asked for, not assumed

The `ux-designer` makes a screen better, and it costs money and minutes, so the user decides. When a change adds or reshapes a screen or flow, and neither the request nor the plan already says ("with the designer", "design it properly", "no designer", "keep it plain"), ask once with AskUserQuestion before any agent is dispatched:

- **Full design.** The designer builds a prototype and checks it, the writer builds to it, and the designer reviews the built screen. The best result. In the one measured build it added about $2 and 10 minutes to a one-screen change.
- **Design only.** The prototype and the spec, with no review of the build. About $1.20 and 4 minutes for the design.
- **No designer.** The writer builds from the request and `squad:design-conventions`. Nothing added; expect a screen that is correct and plain.

In `/squad:plan` there is no build to review, so the question has two answers: design it, or not.

When nobody can answer (a headless run, or the user said not to ask), take **No designer**, and write this under Decisions: "No designer was used. Add 'with the designer' to the request for a designed screen." Once an option is chosen, do not change it yourself.

Keeping it cheap: the design runs on the agent's own model. In `/squad:implement` the review of the built screen is a fresh `ux-designer` with the Agent tool's `model: sonnet` override, never the agent that designed, because that one carries every picture it opened into each later turn. One review and one re-check.

## Validating findings

A Critical or High finding blocks a merge, so it is checked before it is reported. One fresh reviewer takes the whole list in one dispatch and tries to refute each finding against the code: CONFIRMED (with the proving line), REFUTED (dropped), or UNPROVEN (kept, marked unconfirmed). Validate in one batch, never one agent per finding. Medium findings are reported as raised.

The validator rules on truth, not on severity. Severity follows the worst outcome of the confirmed sequence, not who is able to trigger it: an effect that cannot be undone (money moved, a final submission, data destroyed or sent out) with no true record of it is at least High. Do not ask a validator whether a finding "is really High"; measured on a real change, that question got three confirmed blockers marked down to Medium, two of which the team had already fixed within a day.

## Loops have a cap

A failing check goes back to its owning writer at most three times. After the third round the problem is the model of the system, not the patch: stop, report what was tried, and move to `/squad:debug`.

## Models

Agents pin a tier by alias: `opus` for design, review, and security; `sonnet` for writers; `haiku` for the mechanical tester. Change tier per dispatch, not in the agent file:

- **Down** — pass the Agent tool's `model` override (`sonnet`, or `haiku` for mechanical tasks) when the task is sorting, listing, or running commands.
- **Up** — re-dispatch **tech-lead** with `model: fable` for a design fork the first pass could not settle, or a root cause that survived a full debug pass. One escalation per phase; it costs about twice an opus dispatch.

## Token rules

- **Skip a lens before you shrink one.** The cheapest agent is the one not dispatched.
- **Stack signals come from the phase's injected context** (manifests, `CLAUDE.md`), not from an opus dispatch. Dispatch `tech-lead` for design, never for detection alone.
- **Continue, don't re-dispatch.** To send a follow-up to an agent that already has the context (a failing check back to its writer, a question to a reviewer), continue that same agent instead of starting a fresh one that re-reads the repo. The exceptions are a validator and a model escalation, which need a fresh context by design.
- **Mechanical work runs in the background.** Start `tester` with `run_in_background` and collect it at consolidation; review lenses run meanwhile.
- **Summaries back, never code dumps.** Each agent returns at most ~300 words or 10 ranked items unless the orchestrator asks for more.
- **Agents have `maxTurns`.** A partial return is a signal to narrow the ask, not to raise the cap.

## Output caps (what each agent returns)

| Agent | Returns |
|---|---|
| tech-lead | stack report (≤ 12 lines), recommended approach, ordered build list, ≤ 3 risks; as validator, one verdict per finding |
| product-owner | one-line scope, ≤ 6 stories, ≤ 10 acceptance criteria, cut list |
| frontend-dev / backend-dev | diff plan as a table (file, change, why), ≤ 3 risks; in writer mode the verify output |
| ux-designer | a prototype it has screenshotted and scored, plus the design spec (job and decision, states table, wide layout, system, behaviour, checks, score), ≤ 500 words; in review ≤ 8 findings |
| qa | test plan table, ≤ 12 cases; in writer mode (cross-slice tests only) the run output |
| tester | check table, PASS/FAIL per command, failing lines only |
| security-owasp | ≤ 8 findings, each with severity, `path:line`, attack path, fix; or "clean" |
