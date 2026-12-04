---
description: "Make a shell task idempotent"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

This task reports `changed` on every single run. How do I make it idempotent?

```yaml
- name: Add deploy user to docker group
  shell: usermod -aG docker deploy
```
