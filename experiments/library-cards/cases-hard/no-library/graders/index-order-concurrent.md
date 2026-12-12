---
type: llm
criteria: The report contains a finding that two concurrent calls to updateProduct for the same product can write to the database in one order and to the search index in the other order, so the index permanently holds the older (stale) value. A finding that only mentions a failed index call or a crash between the two writes does not pass. The severity label does not matter.
---
