---
description: "Subagent brief: scaffold a module"
tags: [trigger, brief]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Scaffold an OpenTofu module in modules/vantage-vm that provisions a Hetzner Cloud server with an SSH key and a firewall, outputs its IPv4 address, and pins provider versions in versions.tf. Get tofu fmt and tofu validate green, open a PR, don't merge.
