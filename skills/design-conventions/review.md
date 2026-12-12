# Reviewing a built screen

Code shows what was written. Only the rendered screen shows what a person gets. Do both, pictures first.

## 1. Get pictures
Save them in the scratchpad, never in the repo. Take the smallest set that shows the change: the changed screen at phone and desktop size, plus one per state you can reach.

- **A web page**: the script beside this file, which drives the browser already on the machine at exact sizes and reports sideways scroll and page errors. In the scratchpad, once: `npm i playwright-core` (the driver only; no browser is downloaded). Then `node <this skill's folder>/scripts/shoot.mjs <out-dir> 390x844,1280x800 <label>=<url> [<label>=<url> ...]`, with `--full` for the whole page instead of the first screen. Never install it into the repo.
- **A repo that already has Playwright**: `npx playwright screenshot --viewport-size=390,844 <url> phone.png`, and again with `1280,800`.
- **Do not use plain headless Chrome for a phone width** (`--window-size=390,844 --screenshot`): it will not draw narrower than about 500 px, so the picture shows a layout no phone gets. It is fine for the desktop size when nothing else works.
- **The URL**: the dev server from the brief's commands when one is running or cheap to start; for a static page, `file://` with the absolute path, or `python3 -m http.server` in the folder when the page loads modules.
- **States**: reach them the way the code allows (a query parameter, a fixture, a flag in the test setup). Do not edit product code to force a state.
- **A prototype of your own** (design mode): `file://` with the absolute path and `?state=<name>`, one label per state.
- **iOS simulator**: `xcrun simctl io booted screenshot ios.png`. **Android emulator**: `adb exec-out screencap -p > android.png`. Never judge a native app from a browser.
- Dark mode and 200% text are worth one extra picture each when the change touches color or layout.

The script also writes one contact sheet per size (`sheet-390.png`, `sheet-1280.png`) with every state side by side. Read the sheets with the Read tool, and open a single picture only when you need a detail the sheet is too small to show: every picture you open stays in your context and is paid for on each later turn. If nothing could be rendered, say so in the first line of the report ("Reviewed from code only: no browser available") and lower your confidence on anything about looks.

## 2. Walk the task
Do what the person came to do, in order, on the phone picture first. At each step ask: what do I look at first, is that the right thing, what can I press, what happens if it is slow, empty or fails?

## 3. Check, in this order
1. **Can everyone finish?** Keyboard, focus, names for screen readers, contrast, target size, zoom and narrow width (`web.md` or `mobile.md`).
2. **Does every state exist?** Loading, empty, error, success, and whatever applies from `ux.md`.
3. **Does it follow the system?** `DESIGN.md` tokens or the existing styles; platform conventions.
4. **Is the hierarchy right?** Squint test; one main action; grouping and spacing (`visual.md`).
5. **Are the words right?** Labels, errors, empty messages (`ux.md`).
6. **Is it good, not only correct?** Score the picture on the nine lines of the bar in `craft.md`. Put it beside the prototype when there is one.
7. **Motion and polish** last.

Measure instead of guessing: compute a contrast ratio from the two hex values, read the size of a target from the CSS, count the characters in a line.

## 4. Report
At most 8 findings, most severe first, in this shape:

`<Critical|High|Medium> · <path:line or screenshot + element> · what the person experiences · the rule (file and line of these conventions, or the WCAG number) · the fix, with the value to use · confidence`

Critical: someone cannot finish, or is locked out. High: many people will stumble or make a mistake. Medium: it works but costs trust or effort. A line of the craft bar at 2 or below is a High finding: quote the line. Leave out anything that is only taste, with no rule and no line of the bar behind it. If two findings share a cause (one wrong token), report the cause once.
