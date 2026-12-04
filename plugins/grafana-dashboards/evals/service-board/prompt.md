---
description: "Build a service overview board"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

I need a Grafana board for our mcp-proxy service: request rate, p95 latency and error ratio, plus a logs panel. We deploy these through the Grafana Operator.
