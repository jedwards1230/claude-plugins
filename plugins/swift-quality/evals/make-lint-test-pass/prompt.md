---
description: "Get SwiftLint and swift test green"
tags: [trigger, positive]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

SwiftLint fails on `force_unwrapping` in SessionView.swift, and `swift test` in the ACPClient package has a test that only passes sometimes. Help me get both green.
