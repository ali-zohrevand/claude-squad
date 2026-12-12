---
name: design-conventions
description: Checkable UI and UX rules for web and native mobile (iOS, Android) that the squad's ux-designer and frontend-dev apply — flows and states, visual system, accessibility numbers, platform conventions, the DESIGN.md format, and how to review a screen from screenshots. Use when designing, building or reviewing anything people see or touch.
---

# Design conventions

Rules a reviewer can check, with the number where there is one. Most of them are floors: they keep a screen from being wrong. `craft.md` is the bar above the floor, and a screen is scored on it from a screenshot. Read only the files that fit the task; each is short on purpose.

| File | Read it when |
|---|---|
| [ux.md](ux.md) | always: flows, states, forms, feedback, navigation, interface copy |
| [craft.md](craft.md) | always when designing or scoring a screen: what lifts it from correct to good, patterns by kind of screen, and the nine-line bar |
| [visual.md](visual.md) | choosing or judging how something looks: hierarchy, type, color, spacing, motion, and the marks of a generated page |
| [web.md](web.md) | the UI runs in a browser, on any screen size |
| [mobile.md](mobile.md) | the UI is a native iOS or Android app (React Native, Flutter, SwiftUI, Compose) |
| [design-md.md](design-md.md) | the repo has a `DESIGN.md`, or one is to be written |
| [review.md](review.md) | before reviewing a built screen |

## What wins when rules meet

1. **The repo's own system.** `DESIGN.md`, then the tokens and components already in the code, then `CLAUDE.md` house rules. A rule here never overrides a decision the product has made, except rule 2.
2. **Access.** A person who cannot see, cannot use a mouse, or holds a small phone must still finish the task. These rules are not traded for looks.
3. **The platform.** What the browser, iOS or Android already does for free beats a custom version of it.
4. **Usability** before **appearance**, and appearance before **motion**.

## How to use a rule

A rule is a check, not a finding. A finding names the screen and element (`path:line` or a screenshot), what the person experiences, and the value that fixes it. "Improve contrast" is not a finding; "the plan price is #9A9A9A on white, 2.8:1, needs 4.5:1; use the `text-secondary` token (#5F6368, 6.0:1)" is.

## Sources

Written for this plugin from primary standards and from published work of people who design for a living; none of their text is copied. Standards: W3C WCAG 2.2, Apple Human Interface Guidelines, Google Material Design 3, web.dev Core Web Vitals. Practice: Vercel's Web Interface Guidelines (MIT), Impeccable by Paul Bakaus (Apache-2.0), Anthropic's frontend-design skill, UI UX Pro Max (MIT), Emil Kowalski's design skills (MIT), Taste Skill (MIT), Nielsen's ten usability heuristics, and the DESIGN.md format by Google Labs (Apache-2.0). Standards change: when a number here and the live standard disagree, the standard is right.
