---
description: Accept concise guides and separate visual evidence from merge policy
tags: [trigger, docs, verification]
max_turns: 8
timeout_seconds: 120
allowed_tools: [Read, Glob, Grep, Skill]
---

Review this full-tier repo against our documentation and QA standards. Use only these facts and the standards; no changes or remote checks. In under 180 words, what should we keep or fix?

AGENTS.md links by task to CONTRIBUTING for PRs, docs/product.md (four lines covering users, outcomes and non-goals), docs/design.md (a diagram and the reason for the client/server split) and docs/checks.md. CONTRIBUTING also links to checks. CLI tests check stdout and exit codes on every PR. For the web view the guide gives a local fixture and steps to open and dismiss a dialog at narrow width in desktop WebKit, with expected focus and layout. It calls this a real iPhone test. No hardware was used. The guide says CLI failures block merging, but the active rules require only resolved review threads and there is no other gate. Do we need longer files, different names or an import? What evidence is actually missing?
