---
name: plan-uses-library-cards
tags: [plan, library]
runs: 3
max_turns: 30
timeout_seconds: 900
allowed_tools: [Read, Grep, Glob, Bash, Skill, Agent, Write]
---
/squad:plan when a product is updated, keep the search index up to date, and let other services react to the change through the message queue
