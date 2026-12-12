# Changelog

## 0.6.0

### Added

- **Reference library.** The squad can use your own reference cards: short notes distilled from books or team standards, kept in `docs/squad/library/` (per repo) or `~/.claude/library/` (per user). Every phase loads one line per book. When a book's topics match the task, the orchestrator picks at most 3 cards and names them in the brief next to the lens that should read each one. The squad ships no cards and no book text. See "Reference library" in the README for the folder layout.
- A finding that came from a card still needs `path:line` and the sequence of events that goes wrong, so a card cannot produce "consider X" findings.
- Eval `plan-uses-library-cards`: with a sample library in the repo, the plan phase opens the matching cards and cites them (2 of 2 runs).

### Measured

- **Cards did not change what `verify` catches, on the bugs tested.** Two experiments planted six data bugs (overbooking race, double charge on retry, stale replica read, search index left with older data, double count after redelivery, job dropped on replica lag). Without cards the squad reported all of them in all 6 runs; with cards, the same. In runs with no agents, reading cards added about $0.06 to a $0.31 run, so those lanes skip the library. Numbers and limits are in `experiments/library-cards/README.md`.

## 0.5.0

### Changed

- **Writers own their tests.** In `/squad:implement`, `backend-dev` and `frontend-dev` write the failing tests for their own slice, then make them pass. `qa` designs the test plan and writes only the tests for acceptance criteria that cross slices. Measured in `experiments/qa-split/`: the same hidden-acceptance and planted-bug scores (13/13 and 13/13 in every run), about 20% cheaper, closer to the plan.
- Tests cover what the acceptance criteria say; behavior the plan leaves unspecified becomes an open question instead of a test.

### Fixed

- **`squad:verify-fanout` workflow, found by its first end-to-end run.** Lenses cited the line number inside the patch file instead of the source file, so one bug raised by two lenses looked like two bugs, and the validator "refuted" real duplicates for the wrong line. Lenses now cite source lines, and the validator can return DUPLICATE (merged into the original, lenses credited) or CONFIRMED with a corrected line. Same rule in `/squad:verify` and the tech-lead validator mode.

## 0.4.0

Requires Claude Code 2.1.323 or later.

### Added

- **Validated findings.** `verify` sends every Critical/High finding to one fresh `tech-lead` in validator mode, which tries to refute it. Refuted findings are dropped, unproven ones are marked, and a NO-GO needs a failing check or a confirmed blocker.
- **Fast lane.** Every phase first asks whether the squad is needed. A trivial change gets one agent or none.
- **Durable plans.** `plan` saves to `docs/squad/plans/<date>-<slug>.md` instead of a temp directory, and its reply carries the chosen direction, the Decisions, and the open questions.
- **Lessons log.** A corrected mistake is captured as a regression test, or as one line in `docs/squad/lessons.md` that `plan`, `debug`, and `implement` read back.
- **Sharper debug.** A named repro check, `git bisect` for regressions, a falsifiable prediction and a competing explanation per hypothesis, "a dirty tree is a suspect", and escalation after three failed fixes.
- **Capped fix loop and baseline run.** `implement` takes a baseline test run before the first edit and stops after three fix rounds per failing check.
- **Fable escalation.** `tech-lead` can be re-dispatched once per phase with `model: fable` for an unsettled design fork or a root cause that survived a debug pass. No agent pins `fable`.
- **Browser check.** `verify` adds the Playwright run for frontend diffs when the repo has a Playwright config.
- **`squad:verify-fanout` workflow.** The verify fan-out as a Workflow script, used when multi-agent workflows are opted into. Its merge and validation logic is tested in `tests/verify-fanout.test.mjs`.
- **Eval cases.** Planted-bug catch, security dispatch on a small injectable diff, and root-cause proof without patching.

### Changed

- The four phases moved from `commands/` to `skills/<phase>/SKILL.md`. The slash names are unchanged.
- `security-owasp` audits against OWASP Top 10 (2025) and runs `osv-scanner` when installed.
- A small diff that is security-sensitive now still reaches `security-owasp`; the cost gate used to route it to the single reviewer only.
- superpowers, code-review, feature-dev, and context7 are used when installed and have inline fallbacks otherwise. squad has no hard dependencies.
- Acceptance criteria are written as WHEN/THEN, and an unknown that would change the goal is marked `[NEEDS CLARIFICATION]` instead of guessed.
- `tester` starts without `CLAUDE.md` (`omitClaudeMd`); the brief carries the house rules.

### Fixed

- The plan eval graded the final message for a section that lives in the plan file, and its scaffold carried a stray uncommitted edit.
- The `GO|NO-GO` grader matched any text containing "GO".

## 0.3.0

Studio-style phases, the shared `method` skill, the brief-by-path token model, and the first eval cases.
