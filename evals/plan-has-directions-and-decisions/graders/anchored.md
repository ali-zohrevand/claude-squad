---
type: llm
criteria: The plan follows the existing code (it names src/add.js as the pattern to copy) and gives `npm test` as the verification command. Putting subtract in src/add.js or in a sibling file such as src/subtract.js are both acceptable. It fails only if it adds dependencies, frameworks, or config changes, or does not refer to the existing add code at all.
---
