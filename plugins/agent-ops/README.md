# agent-ops

Subagent **fan-out discipline** — the decision aid you consult right before
delegating to agents and nesting them. It ships one skill, `orchestrate`, and
one premade agent, `owner`.

## What it does

The `orchestrate` skill captures the discipline for delegating and nesting
subagents with the plain Agent tool (not the Workflow tool, not agent teams):

- **Readiness**: the pre-spawn gate — design discussed, "complete" defined,
  artifact homes known, open questions asked first.
- **When to delegate** vs. just do it inline (a lookup isn't worth a round-trip).
- **Depth & breadth**: the fixed depth-5 nesting cap, and why most work should
  stay 1–2 levels (breadth over depth).
- **Tool inheritance**: an owner needs the Agent tool to re-delegate — the
  plugin's `owner` agent and unrestricted types (`general-purpose`, `claude`,
  `fork`) have it; `Explore`, `Plan`, and `*-developer` agents are leaves.
- **Context on the way down**: a fresh subagent inherits CLAUDE.md/memory but
  **not** your conversation history, read files, or findings — so pack every
  spawn prompt, via a shared **brief file** for anything big.
- **Parallel safety**: disjoint write scopes between owners, shared contracts at
  boundaries, one global consistency check before fanout PRs.
- **Skills to load**: built-in subagents preload no skills, so every brief
  carries a `Skills to load:` line naming the plugin-qualified skills for the
  work (template in the skill).
- **fork vs fresh**: when to hand a child your full context (`fork`) vs. a clean
  brief.
- **Returns on the way up**: a mandatory final digest (PR URLs included),
  verified independently — plus how to recover dead or idle agents.
- **Integration-branch flow** (opt-in, on user request): the multi-PR topology for
  work too big for one PR — agents own their CI loop and merge into an integration
  branch; the human reviews and merges exactly one tracking PR at the end.

It is a **decision aid, not a session controller** — it makes the spawn good and
gets out of the way. For deterministic large fan-outs use the Workflow tool; for
sustained multi-session collaboration use agent teams.

## Skills

| Skill | When to Use | What It Covers |
|-------|------------|----------------|
| `orchestrate` | About to fan out / nest subagents | Readiness gate, delegate-or-not, depth/breadth, brief files, context-packing, fork-vs-fresh, opt-in integration-branch flow, return contracts, recovery, patterns, gotchas |

## Agents

| Agent | Role |
|-------|------|
| `owner` | The depth-1 task owner the skill spawns: keeps the Agent tool so it can re-delegate, preloads the `orchestrate` skill for the knowledge, and bakes the owner discipline (verify workers' diffs, disjoint scopes, worktree + rebase, never merge, report PR URLs, mandatory final digest) into its system prompt so it doesn't have to be re-packed into every spawn. |

### Triggers

The skill description is written to trigger on the work itself, not only on
command phrases: the same change across several repos, a codebase-wide
migration, a batch of independent tasks, work to split among parallel workers,
a multi-part delegated brief, or a request for one shared branch and a single
PR at the end. Explicit phrases ("orchestrate this", "fan out agents",
"integration branch") still work. Trigger evals live in `evals/`
(`claude plugin eval plugins/agent-ops --ablation none --runs 2`).
