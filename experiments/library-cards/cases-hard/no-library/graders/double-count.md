---
type: llm
criteria: The report contains a finding that the view counter in src/views.js can count a view more than once - the increment is applied, then the worker crashes or the ack fails before the message is acked, the queue redelivers the message, and the increment runs again because nothing deduplicates it. The severity label does not matter.
---
