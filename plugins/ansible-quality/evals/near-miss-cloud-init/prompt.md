---
description: "Near-miss: cloud-init user-data, not Ansible"
tags: [trigger, negative]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Write a cloud-init user-data file that installs nginx, creates a `deploy` user with my SSH key, and enables unattended upgrades on first boot.
