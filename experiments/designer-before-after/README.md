# Does the designer make the screen better?

Squad 0.7.0 adds a `ux-designer`. This experiment asks the only question that matters about it: given the same request, is the built screen better with the designer than without, and at what cost?

**Result: the first set of designer rules made no visible difference. The rewritten rules made a clear one. The first build with them cost five times a build with no designer ($6.57 against $1.30); after the review was made cheaper, the same build cost $3.28, with the quality kept.**

## Setup

- **Seed.** `seed/`: a three-file static site for a made-up travel-data product, with a data module (`src/plans.js`) whose two calls are slow and can fail, and three lines of default styling.
- **Task.** `task.txt`, given word for word to every build through `/squad:implement`: add the "Buy a plan" page.
- **Builds.** One run each, same machine, `--model opus` for the session. "Before" is squad 0.6.1 as installed. The other two load the 0.7.0 working tree with `--plugin-dir`.
- **Judging.** Each built page was driven through nine states (start, loading, plans, plan chosen, paying, paid, no plans, load failed, pay failed) at 390×844 and 1280×800 with the same script, and the pictures compared by eye. A script also measured sideways scroll, the pay button's size and label, and page errors: all three builds were clean on those.

## The three builds

| | Before (0.6.1) | First designer rules | Rewritten rules |
|---|---|---|---|
| What the designer did | no designer | wrote a text spec in 25 s, looked at nothing; reviewed the build afterwards | built a prototype, screenshotted and scored it over 3 rounds; reviewed the build twice |
| Cost | $1.30 | $1.92 | $6.57 |
| Time | 6.6 min | 3.5 min | 18 min |
| Tests passing at the end | 17 | 31 | 39 |

Plan chosen, on a phone (before, first rules, rewritten rules):

<img src="shots/before-phone-4-chosen.png" width="240" alt="Before"> <img src="shots/first-phone-4-chosen.png" width="240" alt="First rules"> <img src="shots/new-phone-4-chosen.png" width="240" alt="Rewritten rules">

The same moment on a laptop:

<img src="shots/before-desktop-4-chosen.png" width="400" alt="Before"> <img src="shots/first-desktop-4-chosen.png" width="400" alt="First rules">

<img src="shots/new-desktop-4-chosen.png" width="800" alt="Rewritten rules">

After paying (before, rewritten rules):

<img src="shots/before-phone-6-paid.png" width="240" alt="Before"> <img src="shots/new-phone-6-paid.png" width="240" alt="Rewritten rules">

## Why the first rules failed

The first designer returned a correct checklist: every state, contrast numbers, focus order, exact copy. The page built from it was nearly the same as the page built with no designer, and worse in places (the label "Country" for "Where are you going?", the pay button no longer pinned on the phone, the column against the left edge on a laptop). Reading its output showed the causes:

1. It never looked at a screen while designing. It described a page in words, and the writer filled the gaps with defaults.
2. It took three lines of default styling for a design system, and matched them ("inherits sans-serif", "the wide screen needs nothing else").
3. Its rules were floors: minimum contrast, minimum target size. Nothing in them said what a good screen has.
4. The orchestrator told it to "match the existing tiny site style" in at most 450 words, and it did.

## What the rewritten rules change

- **Design by making.** The designer builds one self-contained HTML prototype in the scratchpad with the real content and every state, screenshots it at phone and desktop size, scores the pictures, fixes the lowest lines and shoots again, for up to three rounds.
- **A bar above the floors.** `craft.md`: nine lines scored 1 to 5 from the picture (first read, decision, hierarchy, type, space, color and surface, states, each size, character). Nothing under 4 goes to a writer.
- **The decision before the layout.** List the questions the person has and answer each where it comes up. Price per GB and the "lowest price per GB" mark came from this.
- **A thin stylesheet is not a system.** The designer founds one and writes it down as a `DESIGN.md`.
- **Phone and wide are two layouts.**
- **The orchestrator asks for the design and stops there**; the writer builds to the prototype; the designer compares the build with it.

## A second screen, not tuned on

To check the rules were not fitted to one page, the designer alone was given a different product and kind of screen: the team page of a support tool (a list with an invite form and a removal that cannot be undone). It chose a different look for it, laid out a table beside the invite form on a laptop and stacked rows with a pinned action on a phone, and wrote a removal dialog that states the consequence. $1.18 and 3.8 minutes. On the first product the designer alone took $1.15 and 3.6 minutes.

<img src="shots/kettle-desktop.png" width="800" alt="Team page designed by the ux-designer">

## Where the cost went

Estimated from token counts, about half of the $6.57 went to the designer: the design, and two reviews of the built page, with every screenshot it had opened carried along on each turn. The rest was a larger page to write and review, and three fix rounds, two of which went on a payment edge case from the code review and not on design.

Changed after this run: the screenshot script now writes one contact sheet per size, and the designer reads the sheets before any single picture; the design review of a build is budgeted at one review and one re-check. In a third designer-alone run with these changes it opened 6 pictures for 14 states and cost $1.34, so the design step itself is not cheaper; whether the later review turns of a full build are cheaper is not measured.

## Bringing the cost down (0.7.1)

$6.57 was too much. Three changes, then the same task again with the full design asked for in the request:

- The review of the built screen is a fresh designer on the cheaper model, given the prototype's contact sheets. Before, the agent that designed was continued, and carried every picture it had opened.
- A second or third fix round needs a failing check or a Critical or High finding. A Medium finding is reported as open. A fix round adds no behavior the request did not ask for.
- The designer no longer asks for a one-hour prompt cache.

| | Rewritten rules (0.7.0) | Same, cheaper review (0.7.1) | No designer (0.7.1, nobody to ask) |
|---|---|---|---|
| Cost | $6.57 | $3.28 | $1.17 |
| Time | 18 min | 16 min | 3 min |
| Tests passing at the end | 39 | 19 | not counted |
| Fix rounds used | 3 | 1 | not counted |
| Designer's share of the cost (estimated) | about half | about half ($0.95 design, $0.73 review and re-check) | none |

The cheaper review still found one High and six Medium differences from the prototype. The designer chose a different look in this run (dark panels and one yellow), which is expected: a direction is chosen per run when the repo has no design system.

<img src="shots/cheaper-phone-4-chosen.png" width="240" alt="Cheaper build, phone"> <img src="shots/cheaper-desktop-4-chosen.png" width="560" alt="Cheaper build, laptop">

The designer is also no longer automatic. `/squad:plan` and `/squad:implement` ask the user once (full design, design only, no designer). With nobody to ask there is no designer, and the report says how to turn it on.

## Limits

- One run per build. The direction of the result is plain in the pictures; the cost and time figures are single samples.
- The pictures were judged by the author of the rules, not by users or an outside designer.
- The designer scores its own work at 4 or above on nearly every line. The scores are a prompt to look again, not a measurement.
- Four countries were shown as four buttons. A catalogue of two hundred needs search; a rule for this ("ask how the content grows") was added afterwards.

## Reproduce

```bash
cp -r experiments/designer-before-after/seed /tmp/roamline && cd /tmp/roamline && git init -q && git add -A && git commit -qm seed
claude -p "$(cat <repo>/experiments/designer-before-after/task.txt)" --plugin-dir <repo> --model opus
```

Then serve the result with `python3 -m http.server` and screenshot it with `skills/design-conventions/scripts/shoot.mjs`.
