---
description: "Large logging migration split across workers"
tags: [trigger]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Big job: migrate logging from winston to pino across the whole monorepo, update the tests, and write up what changed. Have a few workers each take a piece and report back to you when they're finished.
