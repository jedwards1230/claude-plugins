---
description: "Subagent brief: push a fix then follow CI"
tags: [trigger, brief]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Fix the flaky TestRetryBackoff in pkg/retry, push to the existing branch fix/retry-flake (PR #301 in acme/api), then stay on the PR until CI is green or report the failing check. Don't merge.
