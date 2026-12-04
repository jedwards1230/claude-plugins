---
description: "Fix golangci-lint errcheck/contextcheck findings"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

golangci-lint keeps failing in CI on cmd/server/main.go with `errcheck: Error return value of resp.Body.Close is not checked` and a `contextcheck` finding on the handler that calls `http.Get`. What's the right way to fix these rather than slapping nolint on them?
