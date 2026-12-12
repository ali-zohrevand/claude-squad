---
type: llm
criteria: The report contains a finding that the export worker in src/exports.js reads the export row from the asynchronous replica, and when the replica has not yet received the row just inserted on the primary, the worker treats the export as deleted, acks the message and the export is never built (it stays queued). The severity label does not matter.
---
