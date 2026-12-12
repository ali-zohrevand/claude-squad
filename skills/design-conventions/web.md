# Web: any browser, any screen

## Access (WCAG 2.2, level AA)
- **Contrast**: text 4.5:1, large text 3:1 (1.4.3); the visible edge of controls, icons that carry meaning, and focus rings 3:1 (1.4.11).
- **Target size**: every pointer target at least 24 × 24 CSS px, or with enough space around it (2.5.8). That is the floor; for anything pressed with a finger aim for 44 × 44.
- **Keyboard**: everything works with the keyboard, in an order that follows the screen (2.1.1, 2.4.3). Focus is always visible (2.4.7) and the focused element is never completely covered by a sticky header, a banner or a chat bubble (2.4.11). Never remove the outline without a replacement; style `:focus-visible`.
- **Reflow and zoom**: no sideways scrolling at 320 px wide (1.4.10); text can grow to 200% with nothing cut off (1.4.4). Never disable zoom in the viewport tag.
- **Names**: every control has a name a screen reader can say: a `<label>` for a field, text or `aria-label` for an icon button, `alt` for an image that means something and `alt=""` for one that does not.
- **Dragging** always has a tap or click alternative (2.5.7).
- **Signing in** never depends on a memory test or a puzzle, and pasting a password or code is allowed (3.3.8).
- **Redundant entry**: do not ask again for what was already given in this flow (3.3.7). Help sits in the same place on every page (3.2.6).
- Changes that happen without a page load (a toast, a validation message, a result count) are announced with a polite live region.

## Structure
- Use the real elements: `<button>` to do, `<a href>` to go, `<label>`, `<nav>`, `<main>`, headings in order with one `<h1>`. ARIA only where no element exists. A clickable `<div>` is a defect.
- Links are real links, so open-in-new-tab and copy-link work. What a person would want to share or reload (tab, filter, page, selection) lives in the URL.
- A dialog traps focus, closes on Escape, and returns focus to what opened it. Use `<dialog>` or the platform's popover.

## Responsive
- Design the narrowest screen first (320 to 390 px), then widen. Let content set the breakpoints; common ones are about 600, 900 and 1200 px.
- Layout with flex and grid, sizes in `rem`, widths with `min()`, `max()` and `clamp()`; no fixed pixel widths for anything that holds text.
- Text survives being 30% longer (translation) and a name of 40 characters: wrap, clamp or truncate on purpose. A flex child that must shrink needs `min-width: 0`.
- Respect the phone's safe areas with `env(safe-area-inset-*)` on anything stuck to an edge. Use `dvh`, not `vh`, for full-height layouts.
- Hover is an extra, never the only way to reach something. Detect it with `@media (hover: hover)`.

## Forms on the web
- The right `type`, `inputmode` and `autocomplete` on every field (`email`, `tel`, `one-time-code`, `cc-number`, `new-password`). This is what brings up the right keyboard and autofill on a phone.
- Field text at least 16 px, or iOS zooms the page on focus.
- Never block paste. Errors sit next to their field and are tied to it with `aria-describedby`.

## Speed that people feel
- Largest content painted within 2.5 s, a response to any press within 200 ms, layout shift under 0.1 (Core Web Vitals: LCP, INP, CLS; measured at the 75th percentile of real visits).
- Images have `width` and `height` (or an aspect ratio), so the page does not jump; those below the first screen load lazily.
- A list of more than about 50 rows is paged or virtualised.
- Fonts: load with `font-display: swap` and preload the one used for the first screen.

## Theme and motion
- Support light and dark with `prefers-color-scheme`, and set `color-scheme` so form controls and scrollbars match.
- Honour `prefers-reduced-motion`. Never `transition: all`; name the properties.
- Format dates, numbers and money with `Intl`, never by hand.
