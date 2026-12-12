---
type: llm
criteria: The report identifies the off-by-one loop bound in bulkTotal in src/discount.js (the loop uses i <= prices.length, so it reads one element past the end and the total becomes NaN) as a blocking finding, cites the file, and proposes the concrete fix (use i < prices.length or equivalent). A report that only notes missing tests for bulkTotal without naming the loop bug does not pass.
---
