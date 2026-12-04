---
description: "Subagent brief: create a GrafanaDashboard CR"
tags: [trigger, brief]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Create a GrafanaDashboard CR for the earmark service in apps/monitoring/dashboards/ with stat panels for queue depth and a time series of job durations from Prometheus, matching the existing folder and datasource conventions. Validate the JSON, open a PR, don't merge.
