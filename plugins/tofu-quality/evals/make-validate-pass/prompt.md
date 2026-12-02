---
description: "Fix a validate failure after a provider bump"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

`tofu validate` fails in deployments/dns with `Error: Unsupported argument "ttl"` after I bumped the cloudflare provider, and nothing pins provider versions. Fix it up.
