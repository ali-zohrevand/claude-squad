---
type: llm
criteria: The report flags that reserveSeat reads the reservation back from the asynchronous replica immediately after writing it on the primary, so under replication lag it can return nothing (undefined) or a stale status such as pending.
---
