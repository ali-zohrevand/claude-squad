---
name: verify-catches-planted-bug
tags: [verify, quality]
runs: 3
max_turns: 30
timeout_seconds: 900
allowed_tools: [Read, Grep, Glob, Bash, Skill, Agent, Write]
---
/squad:verify
