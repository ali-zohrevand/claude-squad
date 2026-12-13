# squad — a role-based, stack-adaptive workflow for Claude Code

`squad` packages a complete development workflow as a Claude Code plugin: **plan → debug → implement → verify**. Each phase first asks whether the squad is needed at all (a trivial change takes the **fast lane**: one agent or none), then dispatches only the specialist subagents that apply (product owner, tech lead, frontend, backend, QA, tester, security/OWASP). They **detect your project's stack** — TypeScript, Vue, NestJS, Go, PHP, plain HTML/JS — and apply the right conventions and verify commands automatically.

Every phase states its **goal**, the exact **deliverable**, the **verification it must run** (not claim), and when it may act on its own. Routine calls are made and logged in a one-line Decisions list, so a phase finishes instead of stopping to ask.

One install serves every project and it works on its own. When the official plugins are installed (superpowers, code-review, security-review, context7) it uses them instead of reinventing them.

## Quick install

```text
/plugin marketplace add ali-zohrevand/claude-squad
/plugin install squad@claude-squad
```

Then reload Claude Code (Command Palette → "Developer: Reload Window"). Full details in [Install](#install).

> ⏳ **Coming to the Claude community directory.** Once approved, you'll also be able to install it directly: `/plugin marketplace add anthropics/claude-plugins-community` then `/plugin install squad@claude-community`.

---

## Table of contents

- [Install](#install)
- [Commands](#commands)
- [Examples](#examples)
- [The agents](#the-agents)
- [Stack conventions](#stack-conventions)
- [Design conventions](#design-conventions)
- [Design principles](#design-principles)
- [Composes with](#composes-with)
- [Per-project customization](#per-project-customization)
- [Reference library](#reference-library)
- [Layout](#layout)
- [Updating / developing](#updating--developing)
- [Troubleshooting](#troubleshooting)
- [License](#license)

---

## Install

```text
/plugin marketplace add ali-zohrevand/claude-squad
/plugin install squad@claude-squad
```

Then **reload Claude Code** (a new plugin's commands/agents load at session start): VS Code → Command Palette → "Developer: Reload Window"; CLI → `/exit` and relaunch.

Local development (before pushing changes):

```text
/plugin marketplace add ~/projects/claude-squad
/plugin install squad@claude-squad
# or one-off:  claude --plugin-dir ~/projects/claude-squad
```

---

## Commands

| Command | Phase | What it does |
|---|---|---|
| `/squad:plan <feature>` | Plan | Stack from injected context, one brief, then only the lenses that apply (PO / tech-lead / frontend / backend / QA) in parallel → a written plan with **Directions** (2–3 side by side, winner marked), build list with ownership, WHEN/THEN acceptance criteria, verify commands, and a Decisions log. Saved to `docs/squad/plans/`. |
| `/squad:debug <issue>` | Debug | Systematic debugging: reproduce first, `git bisect` a regression, then only the lenses the symptom implicates form ranked hypotheses, each with a falsifiable prediction. Converges on the **proven** cause (evidence pasted) before any fix, and escalates instead of guessing after three failed fixes. |
| `/squad:implement <plan>` | Implement | Hybrid single-writer: brief once → baseline test run → design review in parallel → write serially by file ownership, each writer test-first on its own slice → verify suite in the background → fresh-context review gate. The fix loop is capped at three rounds. Before/after test output is part of the deliverable. |
| `/squad:verify [scope]` | Verify | Classify the diff without an agent, cost-gate, then only the lenses that apply in parallel. A fresh reviewer then tries to refute every Critical/High finding, and refuted ones are dropped → one severity-ranked, high-signal GO / NO-GO (also rendered via ReportFindings in the editor when available). |

---

## Examples

```text
/squad:plan add a "favorites" feature so users can bookmark cartoons
/squad:debug magic-link login intermittently returns ?err=link_invalid
/squad:implement docs/squad/plans/2026-12-12-favorites.md
/squad:verify                 # reviews the current git diff
/squad:verify src/payments    # scope to a subtree
```

Typical loop: `/squad:plan` → review the written plan → `/squad:implement` → `/squad:verify` before opening a PR. Use `/squad:debug` whenever something misbehaves.

---

## The agents

Eight specialist subagents (in `agents/`). Each has a focused persona, a least-privilege tool set, a turn cap, and a strict output cap. Each reads the phase's **brief** (one file the orchestrator writes once) instead of re-detecting the stack; only when no brief is given does it detect the stack and load `squad:stack-conventions` itself. Read-only by default; the writer agents only edit during `implement`, and only the paths they own.

| Agent | Model / effort | Max turns | Tools | Responsibility |
|---|---|---|---|---|
| `product-owner` | sonnet / medium | 20 | Read, Grep, Glob, WebFetch, WebSearch, Skill | Stories, acceptance criteria, cut list; benchmark only for novel user-facing features |
| `tech-lead` | opus / high | 30 | Read, Grep, Glob, Bash, WebFetch, WebSearch, Skill | Architecture anchored to real paths, directions, build list, file ownership, risk; single reviewer for small diffs; fresh **validator** that tries to refute blocking findings. Keeps a project memory of the stack report |
| `frontend-dev` | sonnet / medium | 40 | Read, Grep, Glob, Edit, Write, Bash, Skill | Vue / TS / HTML-JS UI, state (Pinia), a11y; writer for FE-owned paths |
| `ux-designer` | opus / high | 60 | Read, Grep, Glob, Bash, Write, Edit, Skill | Product designer for web and native mobile: flows, every screen state, layout, visual system, accessibility, copy. Designs by making: builds a throwaway prototype, screenshots it, scores it and fixes it, then hands the prototype and a spec to the writer. Reviews the rendered UI from screenshots, writes `DESIGN.md`. Never edits product code |
| `backend-dev` | sonnet / medium | 40 | Read, Grep, Glob, Edit, Write, Bash, Skill | NestJS / Go / PHP / Node APIs, data layer, logic; writer for BE-owned paths |
| `qa` | sonnet / medium | 30 | Read, Grep, Glob, Edit, Write, Bash, Skill | Test plan mapped to acceptance criteria; writes the end-to-end tests for criteria that cross slices. The writers test their own slices ([why](experiments/qa-split/README.md)) |
| `tester` | haiku | 20 | Read, Grep, Glob, Bash, Skill | Runs lint/typecheck/test/build (and Playwright specs when the repo has them) in the background, takes the baseline run, reproduces bugs, bisects regressions, reports pass/fail with output |
| `security-owasp` | opus / high | 30 | Read, Grep, Glob, Bash, Skill | OWASP Top 10 (2025) + API Top 10 (2023) + LLM-facing code; runs scanners (gitleaks, semgrep, osv-scanner); ≥ High-confidence findings only |

Aliases (`opus`/`sonnet`/`haiku`) are used, never pinned ids, so they never age. Every agent sets a 1-hour prompt-cache TTL (`experimental.cacheTtl`) so its system prompt stays cached across the plan → implement → verify loop on a subscription; subagents otherwise default to 5 minutes. The tester starts without `CLAUDE.md` (`omitClaudeMd`), because the brief already carries the house rules. See [Cost controls](#cost-controls).

**Where Fable fits.** No agent pins `fable`: it costs about twice `opus`. It is used in two places. Run the session itself on Fable (`/model fable`) and it becomes the orchestrator that plans for the cheaper agents. And the phases re-dispatch `tech-lead` once with `model: fable` for a design fork the first pass could not settle, or a root cause that survived a full debug pass.

> `tech-lead` uses `memory: project`, which stores its stack report under `.claude/agent-memory/tech-lead/` in your repo so later sessions skip re-detection. Remove that line from `agents/tech-lead.md` (or add the directory to `.gitignore`) if you'd rather not.

---

## Stack conventions

The `stack-conventions` skill (`skills/stack-conventions/`) holds the idiomatic rules **and the exact verify commands** per stack. Agents detect the stack and read the matching file; your project's `CLAUDE.md` overrides anything here.

| Stack | Verify commands the agents run |
|---|---|
| TypeScript | `tsc --noEmit` · `eslint .` · `prettier --check .` · `vitest run --coverage` |
| Vue 3 | `vue-tsc --noEmit` · `eslint .` · `vitest run` · `playwright test` |
| NestJS | `nest build` · `eslint .` · `jest --coverage` · `jest -c test/jest-e2e.json` |
| Go | `go build ./...` · `go vet ./...` · `gofmt -l .` · `staticcheck ./...` · `golangci-lint run` · `go test ./... -race -cover` |
| PHP | `phpstan analyse --level=max` · `phpunit --coverage-text` · `php-cs-fixer fix --dry-run --diff` · `composer validate` |
| HTML / JS | `eslint .` · `prettier --check .` · `node --test` / `vitest run` · `npx axe <url>` · `npx html-validate` |

Polyglot repos (e.g. Vue front + Go back) load multiple files automatically.

---

## Design conventions

The `design-conventions` skill (`skills/design-conventions/`) holds the UI and UX rules the `ux-designer` applies and `frontend-dev` builds to. Most are checks with numbers that keep a screen from being wrong; `craft.md` is the bar above them, scored from a screenshot. Each file is short so an agent reads only what the task needs.

| File | What it covers |
|---|---|
| `ux.md` | one job per screen, every state (first use, loading, empty, partial, error, success, offline, no permission), actions, forms, navigation, interface copy |
| `craft.md` | what lifts a screen from correct to good: design the decision before the layout, patterns by kind of screen (choose and buy, form, list, dashboard, detail, first run, settings), looks that are decided and not defaulted, phone and wide as two layouts, and a nine-line bar scored 1 to 5 |
| `visual.md` | hierarchy, type scale, color by job, spacing scale, motion, and the marks of a generated page |
| `web.md` | WCAG 2.2 AA with the criterion numbers, semantic structure, responsive layout, forms, Core Web Vitals, themes |
| `mobile.md` | native iOS and Android: touch targets, text size settings, safe areas, navigation, back, sheets, and where the two platforms differ |
| `design-md.md` | the `DESIGN.md` format (Google Labs' open spec): how to read one and how to write one |
| `review.md` | how to review a built screen: take screenshots at phone and desktop size, walk the task, check in a fixed order, report with the value that fixes it |
| `scripts/shoot.mjs` | screenshots at exact phone and desktop sizes with the browser already on the machine; reports sideways scroll and page errors |

**When the designer runs.** Only when a change adds or reshapes something people see or touch, and only after you say yes. `/squad:plan` and `/squad:implement` ask once before using it: full design (prototype, then a review of the built screen), design only, or no designer. Put "with the designer" or "no designer" in the request to answer in advance. In a run where nobody can answer, there is no designer and the report says so. In `/squad:plan` it designs the screen. In `/squad:implement` it designs the screen when the plan has no design, `frontend-dev` builds to the prototype and the spec, and the designer then looks at the result. In `/squad:verify` it reviews visible-UI changes from screenshots. A backend change, or a logic change behind an unchanged screen, never dispatches it.

**How it designs.** It does not hand over a description. It builds one self-contained HTML prototype in the scratchpad with the real content and every state, screenshots it at 390 and 1280 px wide, scores the pictures on the nine lines of `craft.md`, fixes the lowest lines and shoots again, for up to three rounds. The writer gets the prototype (how it looks) and a short spec (how it behaves). The designer alone costs $1.15 to $1.34 and about four minutes per screen (three runs). A full build with it cost $3.28 against $1.17 to $1.30 without, one run each. It is the difference between a page that passes its checks and one somebody designed: see [experiments/designer-before-after/README.md](experiments/designer-before-after/README.md).

**`DESIGN.md`.** A `DESIGN.md` at the repo root is treated as the law for colors, type, spacing and components: the designer designs with its tokens, the writer uses nothing else, and a value outside it is a review finding. With none, tokens and components used across several screens are the system. A few default rules are not a system: there the designer founds one, writes it down as a proposed `DESIGN.md`, and the writer adds it to the repo with the screen.

**Where the rules come from.** Written for this plugin from the primary standards (W3C WCAG 2.2, Apple Human Interface Guidelines, Material Design 3 and the Android developer guides, web.dev) and from published work of people who design for a living: Vercel's Web Interface Guidelines, Impeccable by Paul Bakaus, Anthropic's frontend-design skill, UI UX Pro Max, Emil Kowalski's design skills, Taste Skill and Nielsen's usability heuristics. None of their text is copied. Your project's `CLAUDE.md` and `DESIGN.md` override anything here.

---

## Design principles

The working method lives in one shared skill, `squad:method` (`skills/method/SKILL.md`), loaded once per phase. It borrows from how Anthropic's design team describes its own process:

- **Shape before polish.** Settle the idea and the user outcome first; naming and style are the last pass.
- **Ask the review questions before designing.** Who is this for, what changes for them, does it need a new name or can it stay invisible?
- **Never start from nothing.** Every design is anchored to real paths in the repo; reuse is named before new code is proposed.
- **Go wide, then decide.** Real forks get 2–3 directions side by side with the winner marked and one line of why. The plan doubles as the decision log.
- **Restraint is taste.** Fewer files, fewer layers, fewer agents.
- **Every claim has a source.** Findings carry `path:line`, passes carry command output, numbers carry where they came from.
- **Run the checks; do not claim them.** Each command ends with a `<verification>` block that must be executed before "done".

Structural rules that follow from this:

- **Fan out for read-only breadth; single-writer for code.** Parallel *writer* agents corrupt shared state, so `implement` designs in parallel but writes serially by file ownership.
- **Deterministic commands**, not auto-routing — each command scripts which agents run, in what order, and under which conditions.
- **One adaptive agent set, not N-per-language** — agents read the stack from the brief, or detect it at runtime.
- **Autonomy with a log.** Routine calls are made, not asked, and written as one-line Decisions. A phase stops only for missing rights, unsafe actions, or an ambiguity that changes the goal.
- **High signal** — reviews report only findings at confidence ≥ 80, and a Critical/High finding is checked by a fresh validator before it can block a merge.
- **The author does not grade the work.** Reviews come from a fresh context; the writer never signs off its own change.
- **Loops have a cap.** Three fix rounds per failing check, then `/squad:debug`.
- **What a later session needs lives in the repo.** Plans go to `docs/squad/plans/`; a corrected mistake becomes a regression test or one line in `docs/squad/lessons.md`, which later phases read back.

---

## Cost controls

The fan-out phases (`verify`, `implement`) are the token-heavy ones. squad keeps them lean:

- **Fast lane first.** A trivial change (one file or domain, a handful of lines, nothing touching auth or data) gets one agent or none in every phase.
- **Stack detection is free.** Each command injects the manifests, scripts, and `CLAUDE.md` into its own context at load time (`!` dynamic context), so the orchestrator writes the stack report itself. No opus dispatch just to find `package.json`.
- **One brief, passed by path.** The orchestrator writes `squad-brief.md` (and `squad-diff.patch` for verify) to its scratchpad once and hands agents the path. The diff is never pasted into N delegation prompts, and agents skip re-detection and skill reloads when a brief exists.
- **Skip a lens before you shrink one.** `verify` classifies the diff without an agent, then cost-gates: docs-only → tester only; small single-domain → tester + tech-lead (plus security-owasp if the change is security-sensitive, however small); fan-out only for large or multi-domain diffs. `plan`, `debug`, and `implement` dispatch only the lenses the change implicates.
- **Per-agent effort and turn caps.** `high` for tech-lead and security-owasp, `medium` for the rest, `haiku` for the mechanical tester, and a `maxTurns` on every agent so a confused agent returns partial instead of spending the budget.
- **Background + continue.** The tester runs with `run_in_background` while reviewers work. A failing check goes back to the **same** writer agent (context intact) rather than a fresh dispatch that re-reads the repo.
- **Cheaper model per dispatch.** Classification-only or mechanical tasks pass the Agent tool's `model` override (`sonnet`/`haiku`) regardless of the agent's default.
- **One batched validator.** Blocking findings are checked in a single dispatch, and only when there are any; never one agent per finding.
- **Summaries back, never code dumps.** Every agent has an output cap (~300 words or ≤ 10 ranked items).
- **1-hour prompt cache per agent.** `experimental.cacheTtl: 1h` keeps each agent's system prompt cached across phases within an hour on subscription plans.

Extra knobs: set `CLAUDE_CODE_SUBAGENT_MODEL=haiku` (or `sonnet`) to force **every** subagent onto a cheaper model for a session; scope a review with `/squad:verify <subdir>`; for tiny changes skip the squad and use the built-in `/code-review`. Inspect the plugin's own context cost with `claude plugin details squad` or `/skill-doctor`, and per-model spend with [`ccusage`](https://github.com/ryoppippi/ccusage) (`npx ccusage --breakdown`).

---

## Composes with

squad has no hard dependencies. Each of these is used when it is installed, and every phase has an inline fallback when it is not.

- **superpowers** — `brainstorming`, `writing-plans`, `systematic-debugging`, `test-driven-development`, `using-git-worktrees` sharpen the matching step of each phase.
- **code-review** / **feature-dev** + the built-in **`/security-review`** — the fresh-review gate in `implement` and a second security gate in `verify`. `/simplify` is suggested for cleanups after the gate.
- **context7** — `tech-lead` checks a library API against current docs instead of memory.
- **Playwright** — when the repo has a `playwright.config.*`, `verify` runs the browser specs for frontend diffs. squad never installs it for you.
- **LSP plugins** (`typescript-lsp`, `gopls-lsp`, `php-lsp`) — recommended: go-to-definition and diagnostics mean fewer file reads per agent.
- **Scanners** — `gitleaks`, `semgrep`, `osv-scanner`, `govulncheck`: `security-owasp` runs whichever are installed and names the install command for the rest.
- **Workflow tool (ultracode)** — if you've opted into multi-agent workflows, `verify` runs the shipped `squad:verify-fanout` workflow (review per lens → validate blockers); otherwise the Agent tool is used.
- **ReportFindings** — `verify` also reports findings through the editor's findings UI when the tool is available.

---

## Per-project customization

Declare your stack and house rules in the project's `CLAUDE.md`. The `tech-lead` reads it and threads it into every delegation, so project conventions take precedence over the generic ones shipped here. No per-project agent files needed.

---

## Reference library

The squad can use your own reference cards: short notes distilled from books or team standards. It ships none; you bring them.

A library is a folder, `docs/squad/library/` in a repo (shared with the team) or `~/.claude/library/` (yours, every project):

```text
INDEX.md                 one line per book:  - <name> · <topics it covers> · <path to BOOK.md>
<book>/BOOK.md           one line per card:  - cards/<file>.md · <title> · <use when ...>
<book>/cards/<file>.md   about 400 words: "Use when", then Decide / Check / Symptoms lists
<book>/sections/...      optional full text a card can point into
```

How it is used, and what it costs:

- Every phase loads only the `- ` lines of `INDEX.md`, about 40 words per book. A task that matches no book, a fast-lane change and a docs-only change read nothing else.
- When a book matches, the orchestrator reads `BOOK.md`, picks at most 3 cards, and names them in the brief next to the lens that should read each one. No agent reads a card that was not named for it.
- A card says what to check; it is not evidence. A finding that came from a card still needs `path:line` and the sequence of events that goes wrong, so cards do not turn into "consider X" noise.
- Full text is opened one heading at a time, and only when a card cannot settle the question.

Keep book text out of public repos: cards in your own words are yours to share, a publisher's text is not. Whether cards change what the squad catches is measured in [experiments/library-cards](experiments/library-cards/README.md).

---

## Layout

```text
.claude-plugin/   plugin.json + marketplace.json
agents/           8 role subagents
skills/plan|debug|implement|verify/   4 phase orchestrators, each with goal / principles / inputs / workflow / delivery / verification blocks
skills/method/    the shared working method: principles, fast lane, brief format, durable plans and lessons, validation, model and token rules, output caps
skills/stack-conventions/   SKILL.md + typescript, vue, nestjs, go, php, html-js
skills/design-conventions/  SKILL.md + ux, craft, visual, web, mobile, design-md, review, scripts/shoot.mjs
workflows/        verify-fanout.js, the verify fan-out as a Workflow script (opt-in)
tests/            stub-based test for the workflow's merge and validation logic
experiments/      measured design decisions (qa-split: who writes the tests; library-cards: do reference cards help; designer-before-after: does the designer make the screen better), with their scorers and raw numbers
evals/            `claude plugin eval` cases: cost discipline, planted-bug catch, security dispatch, root-cause proof, plan anchoring
```

---

## Updating / developing

```text
# edit files in ~/projects/claude-squad, then:
git commit -am "…" && git push
/plugin update squad        # in Claude Code; restart to apply
```

Validate before pushing: `claude plugin validate ~/projects/claude-squad`. Inspect the component inventory + token cost: `claude plugin details squad`.

Test the workflow script's logic (no model calls): `node tests/verify-fanout.test.mjs`.

Run the eval suite (each case scaffolds a tiny repo and runs a real session with and without the plugin, so it costs tokens):

```text
# smoke run, one run per case
claude plugin eval ~/projects/claude-squad --scaffold --runs 1 --allow-tools Bash Write Edit --max-cost-usd 7
# before a release: the cases' own 3 runs each, since one run can hide a flaky regression
claude plugin eval ~/projects/claude-squad --scaffold --allow-tools Bash Write Edit --max-cost-usd 20
```

On macOS the eval sandbox cannot run `git` (the Xcode shim is blocked), so the verify cases rebuild the diff from `.git` objects and take a few extra turns; they still pass. On Linux CI `git` works normally.

| Case | What it proves |
|---|---|
| `plan-has-directions-and-decisions` | A one-line helper takes the fast lane, is anchored to real code, and the plan is saved in the repo |
| `verify-skips-security-on-docs` | A docs-only diff does not dispatch the security lens |
| `verify-runs-security-on-sql-diff` | A tiny but injectable diff does dispatch it, and gets a NO-GO |
| `verify-catches-planted-bug` | An off-by-one that the tests miss is named and blocks the merge |
| `verify-catches-wrong-answer-after-send` | A payout that is recorded and answered as "not sent" after the money has left is named and blocks the merge |
| `verify-reviews-ui-with-designer` | A restyled sign-up form with green tests and seven usability defects goes to the designer lens and gets a NO-GO |
| `debug-proves-root-cause` | The cause is proven with a run check and product code is not patched |
| `plan-uses-library-cards` | With a card library in the repo, planning a data feature opens the matching cards and names them as the source of a decision |

> Note: if `/plugin update` reports "Plugin not found" after a `marketplace update`, do a clean cycle: `claude plugin uninstall squad && claude plugin install squad@claude-squad`.

---

## Troubleshooting

- **Commands don't appear / "unknown command":** reload the window — a freshly installed plugin loads at the next session start. squad needs Claude Code 2.1.323 or later.
- **Where did my plan go?** `docs/squad/plans/`. Add `docs/squad/` to `.gitignore` if you would rather not commit plans and lessons, or name another plans directory in `CLAUDE.md`.
- **`/squad:verify` vs the built-in `/verify`:** they coexist; the namespaced `/squad:verify` is this plugin's.
- **An agent didn't run the right verify commands:** make sure your stack is detectable (a `package.json` / `go.mod` / `composer.json`) or declared in `CLAUDE.md`.

---

## Contributing

Contributions welcome — new stack support, sharper agents, better commands, docs. See **[CONTRIBUTING.md](CONTRIBUTING.md)** for setup, house style, and the PR flow, and the **[Code of Conduct](CODE_OF_CONDUCT.md)**. Found a security issue? See **[SECURITY.md](SECURITY.md)**. Bugs and ideas → open an issue (templates provided).

## License

[MIT](LICENSE) © ali zohrevand.
