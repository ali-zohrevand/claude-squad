---
name: implement-coupons
tags: [implement, experiment]
runs: 3
max_turns: 60
timeout_seconds: 1800
allowed_tools: [Read, Grep, Glob, Bash, Skill, Agent, Write, Edit]
---
/squad:implement docs/squad/plans/2026-12-12-coupons.md
