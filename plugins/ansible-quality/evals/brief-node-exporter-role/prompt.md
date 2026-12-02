---
description: "Subagent brief: write a node_exporter role"
tags: [trigger, brief]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Write a new role roles/node_exporter in the homelab-ansible repo that installs node_exporter from the GitHub release tarball, sets up a systemd unit, and restarts it through a handler. Make ansible-lint (production profile) and ansible-playbook --syntax-check pass, open a PR, don't merge.
