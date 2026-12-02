---
description: "Subagent brief: add a protocol message"
tags: [trigger, brief]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Add a session/cancel message to the local SPM package Packages/ACPClient: model it as a Codable struct with a typed decode error, wire it into the SwiftUI app's SessionViewModel, add package unit tests, get swift test and SwiftLint green, open a PR, don't merge.
