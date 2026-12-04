---
description: "Subagent brief: bring a repo in line with GitHub conventions"
tags: [trigger, brief]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Task: Bring acme/scrim in line with our usual GitHub conventions: repo flags, branch protection on main, dependency-update config, and the README/CONTRIBUTING/AGENTS docs layout.
Where: the GitHub repo acme/scrim, via gh; a local clone is not needed for the settings.
Constraints: report each change as before/after; open a PR for any file changes and do not merge it.
Return: a per-item list of what was already correct, what you changed, and what you left for a human.
