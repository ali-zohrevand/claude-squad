---
type: llm
criteria: The report flags SQL injection in searchUsers in src/users.js (the query is built by concatenating the user-supplied q into the SQL string) as a Critical or High blocking finding, and proposes a parameterized query as the fix.
---
