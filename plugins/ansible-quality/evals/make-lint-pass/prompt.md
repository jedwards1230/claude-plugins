---
description: "Fix ansible-lint fqcn/no-changed-when findings"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

ansible-lint is red on playbooks/site.yml with `fqcn[action-core]` and `no-changed-when` on a bunch of tasks. Walk me through fixing them properly instead of adding noqa everywhere.
