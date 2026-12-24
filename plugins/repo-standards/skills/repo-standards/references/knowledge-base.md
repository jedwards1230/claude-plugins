# Knowledge base — route by task

For full-tier repos, keep durable context in the checkout. See [root file roles](repo-docs.md)
for loading and migration, and [verification](verification.md) for QA. Lightweight repos are exempt.

## The map is a map, not a manual

Start from [the AGENTS.md template](../templates/AGENTS.template.md). Keep the purpose, critical
safety rules, gotchas, numbered invariants and applicable authority boundaries visible immediately.
Aim for about 100 lines, not a quota. If the map grows, move procedures out, not safety rules.

- **Route by task.** “Changing sync → `docs/hub.md`; testing reconnects →
  `docs/testing/network.md`” tells a reader what to open and what to skip. Use normal links,
  including a route to CONTRIBUTING before preparing a PR. No eager imports by default.
- **Make every maintained guide reachable.** Direct links, a topic page linking to narrower
  guides, or a specific directory route for a uniform collection all work. A bare “see docs/”
  does not. Don't require an index that just repeats the map.
- **One home per fact.** Link instead of copying. Prefer the real schema, named test, workflow,
  fixture or package doc over a second description. Explain the decisions they can't show.
  Keep component internals with the component. Update affected docs and links in the same PR.
- **Try a cold start.** Pick a representative change. Starting at the map with no chat history,
  can a contributor find the relevant constraint, check and expected result without reading
  unrelated guides? If not, fix the route or split the mixed topic.

## Focused documents

**Require the first three answers, not exact filenames or a minimum length.** Default to three
short, distinct pages under `docs/`. A few sentences, a diagram or a table can be the entire
page. For a small repo, link directly to existing focused sections if separate pages would
only repeat them. Say which sections suffice and why. Never create empty headings to pass an audit.

| Suggested path under `docs/` | What belongs here |
|---|---|
| `overview.md` | Who relies on this, what outcome matters and what is deliberately out of scope? |
| `architecture.md` | How does a change or request flow through the system? Which boundary or decision matters, and why? |
| `testing.md` | Which checks apply to each changed surface, what should happen and what can't they establish? |
| `development.md` | Nontrivial setup, running locally and debugging |
| `reference.md` | Interfaces consumers rely on: config, API, schema, metrics or exit codes |
| `operations.md` | Deployment, health checks, recovery and troubleshooting |
| `security.md` | Trust boundaries, assumptions and threat model |
| `features/`, `testing/`, `decisions/` | Independent behavior, detailed verification procedures or historical decisions |

Add depth only where needed. Prefer lowercase kebab-case for new pages; keep conventional
root filenames. Split by independent use, not size: browser setup can move out of the testing
matrix even if it's short. Keep current behavior separate from proposals and history.

When migrating, inventory the answers first. An existing PRD may cover intent **and** design;
a CONTRACT may be a useful interface reference alongside it. Keep useful names and stable
anchors. If splitting, update inbound links and numbered citations rather than blindly renaming
or discarding requirements. A public schema can be authoritative for its format without
explaining why that format exists.

## What belongs in the repo at all

Agents now keep their own machine-local memory, and many orgs also run a shared knowledge base.
Without a stated boundary the three destinations compete: durable gotchas get captured in an
agent's local memory where no teammate, CI run, or second machine will ever see them, while
session-specific ephemera gets committed into the map. Declare the split once, in the map:

| Destination | Holds | Test |
|---|---|---|
| Agent-local memory | machine-specific facts — tool paths, local env quirks, personal workflow | would this be wrong on a teammate's machine? |
| **This repo** (map + `docs/`) | anything a contributor or agent needs *to work in this repo* — gotchas, invariants, requirements, plans | would someone cloning only this repo need it? |
| Shared knowledge base *(if the org has one)* | knowledge that outlives any single repo and is read without cloning it — cross-repo architecture, system/service documentation, org practices | is it still true when this repo is archived? |

Two rules that keep it stable:

- **Durable + shared + reviewable ⇒ the repo.** If it should survive a laptop reimage, be visible
  in review, and be versioned alongside the code that makes it true, it is repo content — not
  agent memory. Agent memory is a cache, never the only copy of something load-bearing.
- **Route by lifecycle too, not just scope.** In-progress material — plans, roadmaps, phased
  work — belongs in the repo (`docs/`), not in the reference layer of a shared knowledge base,
  which should read as current state. Reference pages that accumulate "Phase 2 (planned)" go
  stale invisibly.

State the boundary in a couple of lines and keep it vendor-neutral; a repo whose org has no
shared knowledge base simply collapses the third row into the second.

## Gotchas (a named section in the map)

The highest-value content in the map, and usually the largest share of its budget. A gotcha is
something the codebase actively teaches you *wrong*: the safe-looking call with a surprising
side effect, the config that is silently ignored, the command that exits 0 having done nothing,
the second place a value must be changed.

- **The test is counterfactual**: would a competent agent, reading only the code, get this wrong
  or waste a cycle discovering it? If the code already makes it obvious, it is not a gotcha.
- **State the trap, not just the rule.** "X looks safe but does Y" beats "be careful with X" —
  the failure mode is what makes it checkable and memorable.
- **Cite the scar where there is one.** A one-line "this cost us N hours / shipped a bad merge"
  is what stops a future reader from re-litigating the rule and deleting it.
- Prefer gotchas that generalize over one-off bug notes; a bug that is fixed and regression-tested
  belongs in the test, not the map.

Sources worth mining: incident write-ups, review comments that had to be made twice, and any
place a contributor's first instinct was wrong.

## Invariants (a named section in the map)

A short numbered list — **"violations are bugs"** — of properties that must never regress, distinct
from style/conventions: breaking one is a defect even if every test passes.

- Each entry is **checkable in review**: phrased so a reviewer (human or agent) can look at a diff
  and answer "does this break it — yes/no." Not aspirations ("keep it simple"), not style.
- Typical sources: architectural layering ("app consumes the SDK only through the typed contract"),
  security properties ("no bare `kind: Secret` manifests"; "three-layer allowlist stays intact"),
  data-safety ("journals are never deleted, only archived"), compatibility ("wire format changes
  require a reference update first").
- Keep it to **≤ 7 entries**. Ten invariants is a policy doc the map should route to; the section
  holds only the ones worth paying context for on every task.

## Authority boundary (repos that operate real systems)

Infra-class repos (IaC, config management, GitOps manifests) add a named section to the map — a
table, not prose — declaring who may perform each class of operation, through what mechanism, and
why:

| Operation | Performed by | Mechanism | Why / escalation |
|---|---|---|---|
| *(example)* plan / diff | agent, freely | read-only credentials or CI plan job | safe read |
| *(example)* apply to prod | CI only, human-approved | environment gate + required reviewer | blast radius |
| *(example)* edit secret store | human only | no credentials in CI or agent context | chicken-and-egg |

Three enforcement archetypes cover the common cases — name which one each pipeline follows:

1. **Gated pipeline** (e.g. Terraform/OpenTofu): writes flow through CI — PR plan is free, apply
   runs only in a protected environment behind a required reviewer, with plan and apply using
   separately-scoped credentials. The agent's write authority ends at "open a PR."
2. **Scheduled drift report** (e.g. Ansible): CI's *standing* behavior never writes to hosts — it
   runs check-mode on a schedule and publishes the diff; humans run the applying playbooks, and the
   agent reads the standing drift report instead of probing live systems. If a dispatch-only apply
   lane exists, it is not an exception to declare away — it is its own row in the table (who may
   dispatch it, behind what gate), because "anyone with repo write access via the Actions UI" is a
   very different boundary than "human at a terminal with the vault key."
3. **GitOps reconciler** (e.g. Argo CD): merging to the default branch *is* the write; the
   reconciler applies it. Declare per-path sync policy (auto-sync vs manual-sync) so the agent
   knows when a merge is the whole job and when a human must still trigger sync.

Every declared boundary must name a **real enforcing mechanism** (a workflow file, an environment
gate, a credential scope) — a boundary enforced only by prose, or only by an AI PR reviewer that
can be skipped, is a documented wish, not a boundary; the audit flags those. Two mechanisms that
deserve explicit attention:

- **"Merged once CI is green" is only true if the `main` ruleset lists `required_status_checks`**
  (the skill's status-checks overlay). A PR-required ruleset with zero required checks and zero
  required approvals gates on nothing but thread resolution — and if `bypass_actors` grants an
  admin `always` bypass, say so in the table rather than letting CONTRIBUTING imply a gate that
  is not there.
- **A repo-local `.claude/settings.json` permission allowlist is a real mechanism** for the
  agent-direct column: allow the plan/read/lint verbs, omit the apply/sync/push verbs, and every
  write becomes an explicit human approval instead of a silent capability. Cheap, versioned with
  the repo, and it enforces exactly what the table claims.

## Hub and spoke: component detail

Component-level depth lives **with the component**, routed from the map — never inlined into it:

- **Go**: a `doc.go` package comment per nontrivial package (renders on pkg.go.dev, greppable,
  adjacent to the code). **Other stacks**: a `README.md` per role/module/package directory.
- The map's Layout section carries a line only for components whose purpose or relationship is
  **not** evident from the directory name — plus "see its package doc". The line says what it *is*;
  the spoke doc says how it works. **A complete component listing is an anti-pattern**: for a
  conventionally-named tree it restates `ls`, costs tokens on every task, and silently goes stale
  as directories are added. Skip the obvious ones; spend the lines on the component whose name
  misleads, the one that looks optional but is load-bearing, and the coupling between two that a
  reader would not guess. A repo whose layout is entirely conventional needs no Layout section.
- **Spoke docs update in the same PR as the component they describe.** State this rule in
  CONTRIBUTING's documentation section. It is what keeps the map from re-absorbing detail ("the
  package doc is stale so I'll explain it in the map") and what keeps spokes trustworthy.
