---
description: "Five repos need the same Node bump, concurrently"
tags: [trigger]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

I have five repos that each need their Node version bumped to 22, the CI matrix updated, and a PR opened. Can you get all five moving at the same time instead of one after another?
