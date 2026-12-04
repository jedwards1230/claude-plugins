---
description: "Subagent brief: add a healthz endpoint"
tags: [trigger, brief]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Implement a GET /healthz endpoint in the MCP server repo (entrypoint cmd/server/main.go, handlers in internal/mcp/). It should ping the pgx pool with a 2s timeout and return 503 on failure. Add a table-driven test, get go vet, go test and golangci-lint green, open a PR, and don't merge it.
