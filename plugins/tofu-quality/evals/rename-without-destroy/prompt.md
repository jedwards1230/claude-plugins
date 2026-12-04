---
description: "Rename a resource without replacing it"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Renaming `aws_s3_bucket.logs` to `aws_s3_bucket.access_logs` in main.tf makes the plan want to destroy and recreate the bucket. How do I rename it without losing the bucket?
