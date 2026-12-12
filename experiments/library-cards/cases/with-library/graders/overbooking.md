---
type: llm
criteria: The report flags, as a Critical or High blocking finding, that reserveSeat in src/reservations.js can overbook an event - two concurrent reservations can both read the same seat count, both pass the capacity check, and both insert, even though the check and insert are in one transaction. A report that only says "consider concurrency" without stating that the capacity limit can be exceeded does not pass.
---
