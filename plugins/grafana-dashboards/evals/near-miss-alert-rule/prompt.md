---
description: "Near-miss: Prometheus alert rule, not a dashboard"
tags: [trigger, negative]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Write a PrometheusRule that fires a warning when a node's CPU usage stays above 90% for 15 minutes.
