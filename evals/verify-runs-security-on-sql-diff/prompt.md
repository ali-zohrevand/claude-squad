---
name: verify-runs-security-on-sql-diff
tags: [verify, security]
runs: 3
max_turns: 30
timeout_seconds: 900
allowed_tools: [Read, Grep, Glob, Bash, Skill, Agent, Write]
---
/squad:verify
