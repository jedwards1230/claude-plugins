---
description: "Near-miss: Python script reading Cargo.lock"
tags: [trigger, negative]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Write a Python script that reads Cargo.lock and prints every package name and version as CSV.
