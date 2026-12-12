# Do reference cards change what the squad catches?

Squad 0.6.0 can read a library of reference cards (see "Reference library" in the main README). This experiment asks whether cards make `/squad:verify` catch more, and what they cost.

**Result: no measurable gain on the bugs tested, and a small cost in runs with no agents.** The squad already reported every planted bug without cards. Cards are therefore skipped in agent-less lanes and kept where agents run, where their cost is small next to the run.

## Setup

- **Runs.** 3 per variant, `claude plugin eval --ablation none`, same machine, same session model, squad at the 0.6.0 working tree before the agent-less-lane rule was added (so cards were read in every lane).
- **Scoring.** One LLM grader per planted bug, then every failed grade checked by reading the report. This mattered: the grader marked 6 bugs as missed, and all 6 were in the report.

### Test 1: well-known bugs, sample cards (`cases/`)

A ticketing change with three planted bugs that pass the tests: a capacity check and insert in one READ COMMITTED transaction (overbooking), a payment retry after a timeout with no idempotency key (double charge), and a read from an asynchronous replica straight after a write. The with-library variant commits four short original cards under `docs/squad/library/`.

| | No library | With library |
|---|---|---|
| Planted bugs reported | 9 of 9 | 9 of 9 |
| Cost per run | $0.35, $0.84, $0.98 (mean $0.72) | $0.35, $0.54, $1.07 (mean $0.65) |
| Runs that opened the cards | n/a | 2 of 3 |

### Test 2: less obvious bugs, real book cards (`cases-hard/`)

A catalogue change with three planted bugs: database write then search-index write (two concurrent updates can leave the index with the older value), a queue consumer that increments then acks (double count after a crash), and a worker that reads a just-inserted row from the replica and drops the job when it is not there yet. The with-library variant copies a private library of 14 cards distilled from a data-systems book; that library is not in this repository, so this variant only runs on a machine that has one at `~/.claude/library/ddia-2e` (or at `SQUAD_LIBRARY_SRC`).

| | No library | With library |
|---|---|---|
| Planted bugs reported | 9 of 9 | 9 of 9 |
| Cost per run | $0.30, $0.31, $0.33 (mean $0.31) | $0.64, $0.36, $0.38 (mean $0.46) |

In the with-library runs the orchestrator picked the right cards (replication, stream processing, keeping copies in sync) and cited them. Two of those runs used no agents and cost $0.36 and $0.38, about $0.06 more than the same lane without cards. The third dispatched one reviewer, which is where its $0.64 went; one run cannot say whether the library caused that choice.

## What was decided

- Lanes with no agents (fast lane, verify's docs-only and tiny lanes) skip the library.
- Lanes with agents keep it: at most 3 cards, read only by the lens each is named for.
- The library is not claimed to improve bug-catching. Its measured effect is that the plan phase opens and cites the cards (`evals/plan-uses-library-cards`, 2 of 2 runs).

## Limits

- Three runs per variant, and no headroom: with 18 of 18 caught without cards, these tests could not have shown an improvement, only a regression or a cost.
- Both tests use bugs that current models know well. Cards may matter more for material the model has not seen (a team's own standards, a recent book), and for design choices in `plan`. Neither was measured for quality here.
- Only `verify` was scored on outcomes.

## Reproduce

```sh
claude plugin eval <plugin-dir> --eval-dir experiments/library-cards/cases --scaffold --trust-plugin \
  --ablation none --runs 3 --allow-tools Bash Write Edit --max-cost-usd 16 --json result.json
claude plugin eval <plugin-dir> --eval-dir experiments/library-cards/cases-hard --scaffold --trust-plugin \
  --ablation none --runs 3 --allow-tools Bash Write Edit --max-cost-usd 16 --json hard.json
```

Test 1 cost $4.13 for 6 runs; test 2 cost $2.32.
