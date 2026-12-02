---
description: "Fix a panel showing No data"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

The "Pod restarts" panel on our k8s overview shows No data. Its query is `sum(kube_pod_container_status_restarts_total{namespace="$namespace"})` and `namespace` is a template variable. What's wrong, and how do I fix the panel JSON?
