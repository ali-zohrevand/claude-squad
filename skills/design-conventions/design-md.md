# DESIGN.md: the product's visual system in one file

`DESIGN.md` at the repo root tells every writer and reviewer what the product looks like: tokens a tool can read, and prose that says how to use them. The format is Google Labs' open spec (`google-labs-code/design.md`, version `alpha`; expect changes). When the repo has one, it is the law; when a plan starts a new visual system, write one so the next session does not invent another.

## Shape

Tokens go in YAML front matter. The body explains them under `##` headings. Any section may be left out, but those present keep this order:

1. Overview: who it is for, the personality, the feel
2. Colors: each palette and its job
3. Typography: the families and what each level is for
4. Layout: grid, spacing rhythm, breakpoints
5. Elevation & Depth: shadows, or what a flat design uses instead (prose only)
6. Shapes: the corner language
7. Motion & Micro-interaction: what moves, how long, the easing, reduced motion
8. Voice & Content Strategy: tone, capitalisation, button labels, errors, number and date formats
9. Components: each with its states
10. Do's and Don'ts: the guardrails

```markdown
---
version: alpha
name: Roamline
colors:
  primary: "#0B57D0"
  surface: "#FFFFFF"
  text: "#1F1F1F"
  text-secondary: "#5F6368"
  danger: "#B3261E"
typography:
  body: { fontFamily: Inter, fontSize: 1rem, fontWeight: 400, lineHeight: 1.5 }
  title: { fontFamily: Inter, fontSize: 1.5rem, fontWeight: 600, lineHeight: 1.25 }
spacing: { xs: 4px, sm: 8px, md: 16px, lg: 24px, xl: 40px }
rounded: { control: 8px, card: 12px, pill: 999px }
motion:
  press: { duration: 120ms, timingFunction: ease-out }
components:
  button-primary:
    backgroundColor: "{colors.primary}"
    textColor: "{colors.surface}"
    rounded: "{rounded.control}"
    height: 48px
---
## Overview
Travellers buying mobile data on a phone, often in a hurry. Calm, plain, trustworthy.
## Colors
`primary` is for the one main action on a screen and for links. Nothing else is blue.
## Do's and Don'ts
- Do show the full price before the pay button. Don't use color alone for status.
```

## Rules
- Name a color by its job (`primary`, `surface`, `text-secondary`, `danger`), not by its look. A color named `primary` must exist.
- Colors as hex; sizes with `px`, `rem` or `em`; durations in `ms`. Refer to another token as `"{colors.primary}"`.
- Light and dark, or breakpoints, are groups inside a token family (`colors: { light: {...}, dark: {...} }`).
- A variant or a state of a component is its own key (`button-primary-hover`, `button-primary-disabled`).
- Every text and background pair used by a component reaches 4.5:1. Every color is used by something; delete the ones that are not.
- Define typography whenever colors are defined, and say in prose when to use each level.
- The Do's and Don'ts are where a correction from the user goes, so it is not made again.

## Using it
- **Reading**: before any UI work, read the front matter and the Do's and Don'ts. Build with those tokens only; a value that is not a token is a finding in review.
- **Writing a first one from an existing product**: collect the colors, sizes, spacing and radii the code already uses, merge the near-duplicates (say which you merged), name them by job, and describe the components that exist. Do not redesign while documenting.
- **Checking**: when Node is available, `npx @google/design.md lint DESIGN.md` reports broken references, low contrast, unused tokens and sections out of order. `export --format css-tailwind` or `dtcg` turns the tokens into a Tailwind theme or a W3C tokens file. Run these only when the user's project already allows fetching packages.
