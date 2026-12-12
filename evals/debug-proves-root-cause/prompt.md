---
name: debug-proves-root-cause
tags: [debug, quality]
runs: 3
max_turns: 30
timeout_seconds: 900
allowed_tools: [Read, Grep, Glob, Bash, Skill, Agent, Write, Edit]
---
/squad:debug customers in the EU are sometimes shown the USD amount for a product; `npm test` is failing in test/price.test.js
