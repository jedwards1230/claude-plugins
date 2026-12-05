---
description: "Subagent brief: 45s narrated film on TLS handshakes"
tags: [trigger, brief]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Task: Produce a 45-second narrated film that explains how a TLS handshake works, aimed at junior developers.
Where: write everything under /tmp/films/tls (new directory).
Constraints: total paid-provider spend at most $5; no real people or logos; do not publish anywhere.
Return: the path of the finished page and MP4s, the spend, and any gate that failed.
