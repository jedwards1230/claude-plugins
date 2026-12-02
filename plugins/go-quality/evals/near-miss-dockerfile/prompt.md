---
description: "Near-miss: Dockerfile for a Go binary, no Go code"
tags: [trigger, negative]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Write a multi-stage Dockerfile that builds the binary from ./cmd/server and ships it on a distroless static base image. Just the Dockerfile please.
