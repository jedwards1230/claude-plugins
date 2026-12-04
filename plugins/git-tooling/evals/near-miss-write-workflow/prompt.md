---
description: "Near-miss: author a CI workflow, not watch one"
tags: [trigger, negative]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Write a GitHub Actions workflow that runs `go test ./...` on every push and pull request, with Go module caching.
