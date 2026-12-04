---
description: "Subagent brief: add an axum endpoint"
tags: [trigger, brief]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Add an axum GET /metrics endpoint to the input daemon (daemon/src/http.rs) that exposes evdev event counts in Prometheus text format, behind the `dev-endpoints` cargo feature. Get cargo fmt, clippy and test green, open a PR, don't merge.
