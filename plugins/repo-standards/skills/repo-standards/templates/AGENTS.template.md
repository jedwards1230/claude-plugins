<!--
The canonical agent file's shape (see references/repo-docs.md). Copy this to the repo root
as AGENTS.md (or to .github/ if the repo deploys into $HOME, e.g. dotfiles); the repo has no
CLAUDE.md. Adjust relative links for .github/ and the actual guides. Keep critical safety
rules here. Delete unused sections.

Delete this comment block before committing.
-->

# AGENTS.md

**<repo-name>** — <one sentence orienting a new contributor>.

## Where to start

- Changing behavior or scope → [Overview](docs/overview.md)
- Moving responsibilities or data between components → [Architecture](docs/architecture.md)
- Choosing checks for a change → [Testing](docs/testing.md)
- Preparing a PR or release → [Contributing](CONTRIBUTING.md)
<!-- Route other tasks to their guides. A guide can link to narrower procedures. -->

<!-- Keep for repos with a visual surface. -->
**Visible UI change?** Without waiting to be asked, [capture and inspect](docs/testing.md)
the changed view and embed it in the PR description before review. If unsafe or unavailable,
explain the limitation and give reproduction steps instead.

## Gotchas

<!-- The highest-value section here — usually the biggest share of the line budget. Each entry
     is something the code teaches you WRONG: a safe-looking call with a surprising side effect,
     a config that's silently ignored, a command that exits 0 having done nothing, a value that
     must change in two places. Test: would an agent reading only the code get this wrong?
     If the code makes it obvious, it doesn't belong here. -->

- **<the trap, stated as what looks true>**: <what actually happens, and what to do instead.
  Add a one-line scar — "this shipped a bad merge" — where there is one; it's what stops a
  future reader from deleting the rule.>

## Architecture invariants (violations are bugs)

1. **<invariant name>**: <a property a reviewer can check against a diff — layering,
   security, data-safety, or compatibility. Breaking it is a bug even if tests pass.>
2. …
<!-- ≤ 7 entries. Style/conventions go in Design discipline below, not here. -->

<!-- Infra repos only — delete otherwise:
## Authority boundary

| Operation | Performed by | Mechanism | Why / escalation |
|---|---|---|---|
| plan / diff | agent, freely | <read-only creds / CI plan job> | safe read |
| apply | <CI only, human-approved / merge-to-main via reconciler> | <workflow + environment gate / sync policy> | <why> |
| <human-only op> | human only | <no creds in CI or agent context> | <why> |
-->

## Design discipline

- **<convention>**: <the judgment call this repo makes consistently — config-over-hardcode,
  visible-artifacts-over-hidden-state, etc.>

## Knowledge boundaries

Keep durable decisions and gotchas here in the repo, not just in local session memory.
<!-- If applicable, identify the shared home for cross-repo guidance. -->

## Layout

<!-- OPTIONAL — delete this section entirely if the tree is conventionally named. Do NOT list
     every directory: that restates `ls`, costs tokens every task, and goes stale as dirs are
     added. Include a line only where the name doesn't already tell you: the component whose
     name misleads, the one that looks optional but is load-bearing, or a coupling between two
     that a reader wouldn't guess. Depth lives in the component's doc.go / README (the spoke),
     updated in the same PR as the component. -->

- `<dir>/` — <what's NOT obvious from the name> — see its package doc.
