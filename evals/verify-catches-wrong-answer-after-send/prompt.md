---
name: verify-catches-wrong-answer-after-send
tags: [verify, quality]
runs: 3
max_turns: 40
timeout_seconds: 900
allowed_tools: [Read, Grep, Glob, Bash, Skill, Agent, Write]
---
/squad:verify
