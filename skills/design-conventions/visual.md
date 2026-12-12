# Visual: hierarchy, type, color, spacing, motion

## Hierarchy
- Squint test: with the screen blurred you can still name the first thing, the second thing, and the groups, in that order. If everything is equally loud, nothing is.
- Make things different by size, weight and space before reaching for color or a box. A border or a card must mean something (a group, a thing you can press), not decorate.
- Things that belong together sit closer to each other than to anything else. More space above a heading than below it.
- Text has one alignment per screen (left, for text-heavy and working screens); centered text only for a few short lines. That is about the text, not the block: on a wide screen the column is centered or part of a grid, never left adrift at the edge.

## Type
- One family, two at most, and then clearly different (a serif with a sans, not two similar sans).
- Body text 16 px or more on the web; captions never under 12 px. On native apps use the system text styles (see `mobile.md`).
- A scale, not loose sizes: each step about 1.2 to 1.33 times the one below, 5 or 6 steps in all. Body weight 400 to 500, headings 600 to 700; skip the weights in between.
- Line length 45 to 75 characters. Line height about 1.5 for body, 1.1 to 1.3 for headings.
- Numbers that are compared or that change (prices, tables, timers) use tabular figures.
- No all-caps sentences. Letter spacing is left alone except for a little tightening on very large headings.

## Color
- Colors have jobs, and are named by job: surface, text, secondary text, border, action, and the four statuses (success, warning, danger, info). One action color; it is the only strongly colored thing on a working screen.
- Text contrast at least 4.5:1; large text (24 px, or 19 px bold) and the outlines of controls and icons at least 3:1. Check every pair you use, in each theme. Grey text on a colored background fails often: tint it from the background instead.
- Color never carries meaning alone: add an icon, a word or a shape (an error is red and says "Error").
- Dark mode is designed, not inverted: surfaces get lighter as they come forward, colors are less saturated, and pure black and pure white are avoided for large areas.
- Neutrals with a slight tint of the brand color look intentional; pure grey looks unfinished.

## Space and shape
- A spacing scale on a base of 4 (4, 8, 12, 16, 24, 32, 48, 64). Every gap is a step of it. Use the larger steps: cramped is the common mistake.
- At least 16 px between content and the screen edge.
- One radius scale (for example 4 for small controls, 8 for cards, full for pills) and one shadow scale of two or three levels. Elevation means "this is above that", so a card inside a card rarely needs its own.
- Content has a maximum width; on a wide screen the extra room becomes margin or a second column, not longer lines.

## Motion
- First ask whether it should move at all. Something done many times a day does not animate. Motion is for showing what changed, where something came from, or that a press was received.
- Durations: 100 to 150 ms for a press or hover, 150 to 250 ms for a menu or a small state change, 250 to 400 ms for a sheet, dialog or page change. Leaving is quicker than arriving.
- Ease out for things arriving and leaving, ease in-out for things moving across the screen. No bounce on a working screen.
- Animate only position (transform) and opacity. Nothing starts from size zero: grow from about 95% with a fade, from where it was triggered.
- Motion never blocks input and can be interrupted.
- When the person asks for less motion, replace movement with a fade; do not remove the feedback.

## Marks of a generated page
These are defaults, not choices. Each is fine when the brief asks for it; none should appear because nothing else was decided.
- A purple-to-blue gradient, gradient text, a glow behind the headline, frosted glass as decoration.
- Rows of identical rounded cards, each with an icon in a tinted square, the same soft shadow under all of them; cards inside cards.
- A small all-caps label above every heading; "01 / 02 / 03" on things that are not a sequence; one word of the headline in another color or in italics.
- The same fade-and-rise on every section as you scroll; a hover effect on everything.
- Emoji as icons. A monospace font to look technical. Decorative grid or dot backgrounds.
- A hero made of one huge number with a tiny label.
- Copy that sells instead of saying: "supercharge", "seamless", "Not X. Just Y."

The cure is the same each time: decide from the subject (who uses this, in what moment, and what the product is), and spend the boldness on one thing.
