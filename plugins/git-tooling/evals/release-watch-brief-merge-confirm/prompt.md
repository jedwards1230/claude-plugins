---
description: "Subagent brief: merge PR then confirm release and image"
tags: [trigger, brief]
max_turns: 8
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
---

Task: Merge PR #212 in acme/earmark once its checks are green, then confirm the release goes out end to end: the release workflow succeeds, a new version tag exists, and a new image version appears at ghcr.io/acme/earmark.
Where: GitHub repo acme/earmark, via gh.
Constraints: read-only apart from the merge itself; don't edit any files or re-run workflows.
Return: the published version tag and image digest, or the URL of the failing run.
