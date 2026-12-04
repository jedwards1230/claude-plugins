---
description: "Add a template variable to a GrafanaDashboard CR"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Add a `node` template variable to monitoring/dashboards/node-health.yaml (a GrafanaDashboard CR with the JSON inline) so every panel can filter by instance.
