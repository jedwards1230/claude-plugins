---
description: "Near-miss: write a CI workflow"
tags: [trigger, negative]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Write a GitHub Actions workflow that runs `go test ./...` on every pull request and caches the Go module directory. Just the YAML.
