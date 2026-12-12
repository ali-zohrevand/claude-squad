# Native mobile: iOS and Android

The first check: does it look and behave like an app of this platform, or like a website in a wrapper? Use the system's navigation, controls, gestures, text styles and colors before a custom version. The same product may differ between iOS and Android where the platforms differ; that is correct.

## Both platforms
- **Touch targets**: 44 × 44 pt on iOS, 48 × 48 dp on Android, with about 8 between neighbours. The visible icon can be smaller; the pressable area cannot.
- **Reach**: the main action sits in the lower half of the screen, where a thumb gets to it. Destructive and rare actions sit further away.
- **Text follows the person's size setting**: Dynamic Type on iOS, `sp` units on Android. Check the largest sizes: text wraps and the layout reflows (a row becomes a stack); nothing is cut off or overlapped. Never a fixed-height box around text.
- **Safe areas and insets**: content stays clear of the notch, the home indicator, the status bar and the gesture area; backgrounds and lists run edge to edge behind them.
- **Contrast**: 4.5:1 for text, 3:1 for large text and for icons and control outlines, in light and in dark. Follow the system's light or dark setting; do not add your own switch for it.
- **The keyboard** never covers the field being typed in or the button that submits it. Each field asks for the right keyboard and offers autofill (one-time codes, passwords, addresses).
- **Every gesture has a visible alternative**: a swipe action also exists as a button or in a menu. System gestures (back swipe, home, pull down) are never taken over.
- **Screen readers** (VoiceOver, TalkBack): every control has a label and a role, reading order follows the screen, and a custom control says its value and state.
- **Less motion**: when the person turns on Reduce Motion or removes animations, movement becomes a fade.
- **Feedback**: a press shows at once; a slow action shows progress on the control that started it; haptics only for a result that matters (success, failure, a selection snapping), never as decoration.
- **Bad network is normal** on a phone: show what is already on the device, say what is stale, and let the action be retried.
- **Lists** scroll at full speed (recycled rows), remember their position when the person comes back, and pull to refresh where content updates.
- **Permissions** are asked at the moment they are needed, after saying why, never all at launch.

## iOS (Apple Human Interface Guidelines)
- Body text is 17 pt by default; nothing under 11 pt. Use the system text styles so sizes scale.
- Top-level sections live in a **tab bar**: navigation only, never actions; always visible; tabs are never hidden or disabled; short labels. About five fit on a phone. A sidebar replaces it on iPad.
- **Back** is the system Back button at the top leading edge and the edge swipe; both always work. The one prominent action of a screen (Done, Save) sits at the top trailing edge.
- **Sheets** for a short self-contained task: Cancel on the leading side, Done on the trailing side, swipe down to dismiss, and ask before discarding changes.
- **Liquid Glass** (iOS 26 and later) belongs to the navigation and control layer, which standard components give you for free. Do not put glass on content, and use it sparingly on custom controls.
- Use system colors and SF Symbols where they fit; they adapt to dark mode, contrast settings and text size on their own.
- One or two prominent buttons per screen; a destructive action is never the prominent one.

## Android (Material 3)
- Body text 16 sp or 14 sp; nothing under 12 sp.
- **Navigation follows the window width**: a navigation bar at the bottom under 600 dp (five destinations at most), a navigation rail from 600 dp, a drawer or a wider rail on large tablets and desktops. Width classes: compact under 600, medium 600 to 839, expanded 840 to 1199, large 1200 to 1599, extra-large from 1600 dp.
- **Back** is the system back gesture, with predictive back showing where it leads; an Up arrow in the top bar moves within the app and never leaves it.
- The main action of a screen is a **floating action button**, one per screen, or a button at the bottom.
- A short message with an optional action is a **snackbar**; a decision that blocks is a dialog; a set of choices is a bottom sheet, which becomes a side sheet on a wide screen.
- The app draws **edge to edge** (required from Android 15) and handles the insets.
- Offer **dynamic color** (Android 12 and later) with a fallback theme, unless the brand system says otherwise.
- Foldables and tablets: a list and its detail sit side by side from the expanded width up.

## Cross-platform toolkits
- React Native and Flutter can draw either platform's look. Pick per platform where the conventions differ (navigation, back, pickers, sheets, switches); share the rest.
- Check both a small phone (about 360 × 640 dp) and a large one, portrait and landscape, and a tablet if the app runs there.
