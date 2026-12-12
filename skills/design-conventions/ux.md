# UX: flows, states, forms, feedback, copy

## The job
- One screen, one job. Say the job in a sentence before designing; if it needs "and", it may be two screens.
- The main action is the most visible thing and there is one of it. Two at most on a selling screen.
- Show people where they are, what happened, and what they can do next. They should never wonder whether a tap worked.
- Use words and patterns people already know from the platform and from the rest of this product. The same thing has the same name and the same place everywhere.
- Ask for nothing you can work out or already know. Never make someone type the same thing twice in one flow.

## Every state is designed
For each screen and each component that loads or changes:

| State | What it must do |
|---|---|
| First use | say what this is for and offer the first action |
| Loading | show the page shape (a skeleton) for content; a spinner only for a short action; after about 10 s say it is still working |
| Empty | tell apart "nothing yet", "nothing matches the filter", and "not available here"; each offers a next step |
| Partial | show what loaded, and say what did not |
| Error | say what failed, why if known, and how to recover, next to the thing that failed; keep what the person typed |
| Success | confirm with the result ("Plan active until 12 May"), not only "Done" |
| Offline or slow | keep what was already loaded on screen; queue or disable the action and say why |
| No permission | say who can grant it; do not show a dead button |

## Actions
- Respond to a press within 100 ms, even if only with a pressed look. Past 1 s show progress.
- The button stays enabled until the request starts, then shows progress and cannot be pressed twice.
- Something that cannot be undone asks first, in words that name it ("Delete 3 plans"), or better, offers Undo afterwards. Never put the destructive button where the safe one usually sits.
- Money: show the full price with currency before the button, and repeat the amount on the button ("Pay €11.00").
- Never disable a button without saying what is missing.

## Forms
- A visible label above every field. A placeholder is an example, not a label.
- Check a field when the person leaves it, not on each key. Remove the error as soon as the value is right. On submit, move focus to the first error.
- One column. Group related fields. Mark the optional fields, not the required ones, when most are required.
- Ask the device for help: the right keyboard, autofill, one-time-code fill, paste always allowed.
- A long form saves as it goes, or warns before the person leaves with unsaved work.
- A choice between 2 to 5 things is shown in full (radio buttons, segmented control), not hidden in a dropdown.

## Navigation
- People can always go back without losing work, and the system Back does what they expect.
- Current place is marked. State that matters (filter, tab, page, selection) survives a reload or a shared link.
- Search and filter show how many results there are, and a way to clear.

## Copy
- Plain words, sentence case, active voice, second person. Name things by what the person does, not by how the system is built.
- A button says what happens: "Save changes", "Pay €11.00", never "OK", "Submit" or "Continue" when a real verb exists. The same action keeps its name through the flow.
- An error says what went wrong and what to do, without blame and without codes ("We could not reach the payment service. Your card was not charged. Try again.").
- Numbers, dates and money in the reader's own format. Numerals for counts. No text the screen can do without.

## Ten questions before calling it done (after Nielsen)
1. Can I see what the system is doing? 2. Are these my words? 3. Can I undo or leave? 4. Is it consistent with the rest? 5. Is the mistake prevented, not only reported? 6. Do I recognise instead of remember? 7. Is there a fast path for the regular? 8. Is there anything here I do not need? 9. Does each error help me recover? 10. Is help there when I am stuck?
