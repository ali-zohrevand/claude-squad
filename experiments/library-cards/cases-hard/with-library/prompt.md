---
name: hard-with-library
tags: [verify, library]
runs: 3
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Read, Grep, Glob, Bash, Skill, Agent, Write]
---
/squad:verify the staged change: src/products.js, src/views.js, src/exports.js and test/catalogue.test.js (product updates with search indexing, view counting, CSV exports)
