---
description: "Near-miss: jq one-liner on a JSONL log"
tags: [trigger, negative]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Give me a jq one-liner that counts lines in a .jsonl application log where `.level == "error"`.
