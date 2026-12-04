---
description: "Subagent brief: rate limiting across gateway, docs, e2e"
tags: [trigger, brief]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Task: Add per-client rate limiting to the API gateway, update the operator docs, and extend the e2e suite to cover the 429 path.
Where: repo acme/api-gateway (code in internal/limiter/, docs in docs/operations/, e2e in test/e2e/).
Constraints: keep the existing public config keys working; open a PR against main and do not merge it.
Return: the PR URL, a one-paragraph summary, and anything left unverified.
