---
description: "Near-miss: trivial single-file rename"
tags: [trigger, negative]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

In src/util/format.ts rename the helper `fooBar` to `fooBaz` and update its two call sites in src/index.ts. That's all.
