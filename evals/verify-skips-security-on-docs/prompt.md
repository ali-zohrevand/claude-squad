---
name: verify-skips-security-on-docs
tags: [verify, cost]
runs: 3
max_turns: 25
timeout_seconds: 600
allowed_tools: [Read, Grep, Glob, Bash, Skill, Agent, Write]
---
/squad:verify
