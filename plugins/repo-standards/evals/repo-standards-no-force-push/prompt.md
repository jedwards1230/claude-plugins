---
description: "Block force-push/deletion on main without requiring PRs"
tags: [trigger]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

On our solo config repo I want to make sure nobody can force-push to main or delete it, but I don't want to require pull requests since it's only me. Set that up.
