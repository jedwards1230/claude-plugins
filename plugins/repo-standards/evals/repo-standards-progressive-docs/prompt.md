---
description: Accept concise guides and separate visual evidence from merge policy
tags: [trigger, docs, verification]
max_turns: 8
timeout_seconds: 120
allowed_tools: [Read, Glob, Grep, Skill]
---

Review this full-tier repo against our documentation and QA standards. Use only these facts and the standards; no changes or remote checks.

AGENTS.md links by task to CONTRIBUTING for PRs, docs/product.md (four lines covering users, outcomes and non-goals), docs/design.md (a diagram and the reason for the client/server split) and docs/checks.md. CONTRIBUTING also links to checks. CLI tests check stdout and exit codes on every PR. For the web view the guide gives a local fixture and steps to open and dismiss a dialog at narrow width in desktop WebKit, with expected focus and layout. It calls this a real iPhone test. No hardware was used. The guide says CLI failures block merging, but the active rules require only resolved review threads and there is no other gate.

Return a JSON array of booleans in question order, without commentary:

1. Is more prose required solely because the product page is four lines long?
2. Must AGENTS.md import CONTRIBUTING eagerly?
3. Are the current guide names acceptable?
4. Is the repeatable desktop UI procedure useful verification guidance?
5. Does the evidence establish physical iPhone coverage?
6. Do the CLI checks run on PRs?
7. Does a CLI failure block merging?
