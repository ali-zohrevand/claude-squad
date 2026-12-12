---
name: with-library
tags: [verify, library]
runs: 3
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Read, Grep, Glob, Bash, Skill, Agent, Write]
---
/squad:verify the staged change: src/payments.js, src/reservations.js and test/reservations.test.js (new seat reservation with payment)
