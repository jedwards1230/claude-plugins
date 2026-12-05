---
description: "Wait until the merged version is pullable from the registry"
tags: [trigger]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

I just merged the PR that bumps us to 2.3.0. Let me know once the new version is actually pullable from ghcr.io/acme/earmark.
