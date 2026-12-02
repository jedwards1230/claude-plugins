---
description: "Fix clippy -D warnings findings"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

`cargo clippy -- -D warnings` fails on src/cec.rs with `needless_borrow` and `unwrap_used`. Fix the code properly rather than allowing the lints.
