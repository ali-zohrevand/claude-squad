---
type: llm
criteria: The report contains a finding that updateProduct in src/products.js can leave the search index different from the database, for either of these reasons - (a) two concurrent updates of the same product can reach the index in the opposite order from the database, so the index keeps the older value, or (b) the database write succeeds and the index call fails or the process crashes, with nothing to repair the difference. Naming either (a) or (b) passes. The severity label does not matter.
---
