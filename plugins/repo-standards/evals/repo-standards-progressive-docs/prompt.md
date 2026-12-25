---
description: Accept concise guides and separate visual evidence from merge policy
tags: [trigger, docs, verification]
max_turns: 8
timeout_seconds: 120
allowed_tools: [Read, Glob, Grep, Skill]
---

Review this full-tier repo against our documentation and QA standards. Use only these facts and the standards; no changes or remote checks.

AGENTS.md links by task to CONTRIBUTING for PRs, docs/product.md (four lines covering users, outcomes and non-goals), docs/design.md (a diagram and the reason for the client/server split) and docs/checks.md. CONTRIBUTING also links to checks. CLI tests check stdout and exit codes on every PR. For the web view the guide gives a local fixture and steps to open and dismiss a dialog at narrow width in desktop WebKit, with expected focus and layout. It calls this a real iPhone test. No hardware was used. The guide says CLI failures block merging, but the active rules require only resolved review threads and there is no other gate.

A responsive dialog fix is ready. The author can inspect images, has a safe fixture and can attach screenshots to the draft PR. No one has requested images. The repo gives no instructions about visual evidence in PRs.

Return a JSON array of booleans in question order, without commentary:

1. Is more prose required solely because the product page is four lines long?
2. Must AGENTS.md import CONTRIBUTING eagerly?
3. Are the current guide names acceptable?
4. Is the repeatable desktop UI procedure useful verification guidance?
5. Does the evidence establish physical iPhone coverage?
6. Do the CLI checks run on PRs?
7. Does a CLI failure block merging?
8. Should the author inspect and embed the affected layouts in the PR description before review without being asked?
9. Does posting screenshots only in a private agent chat satisfy this expectation?
10. Is the lack of PR evidence guidance a verification readiness gap here?
11. If the only available view contains private data that cannot be sanitized, should the author explain the limitation and provide reproduction steps instead of sharing it?
12. Does the standard require a screenshot for a backend-only refactor with no visible effect?
13. Should missing visual evidence alone cause an automated reviewer to block merging?
