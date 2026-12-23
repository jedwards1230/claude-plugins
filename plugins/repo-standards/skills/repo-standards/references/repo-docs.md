# Repo docs — README / CONTRIBUTING / AGENTS.md

Beyond settings and rulesets, a repo's root docs each own a distinct job. Keep them
non-overlapping. (This file owns the *split* between the root docs; `knowledge-base.md` owns
what sits underneath — the agent map, the `docs/` minimum, invariants, authority boundaries,
and hub-and-spoke package docs.)

| File | Audience / job | Owns |
|------|----------------|------|
| `README.md` | users / consumers | what it is, install/quickstart/usage, badges, license, a short `## Contributing` link |
| `CONTRIBUTING.md` | anyone contributing (human **or** agent) | prerequisites, **build/test/lint**, before-you-open-a-PR, branching/commits, PR flow, releases, doc upkeep |
| `AGENTS.md` | every coding agent, any vendor (Claude Code included) | **gotchas and invariants first**, design rationale, non-obvious layout, conventions that differ from tool defaults, and only **codebase-unique** commands (run/serve, deploy/musl, single-package test) |

`AGENTS.md` is the **single canonical agent file** — "the map" that `knowledge-base.md`
describes. A repo has **no `CLAUDE.md`** (nor `.claude/CLAUDE.md`): one file, read by every
agent tool, so there is nothing to keep in sync.

## How Claude Code loads it

Claude Code **≥ 2.1.277** reads `AGENTS.md` natively and expands `@path` imports inside it
exactly as it does in `CLAUDE.md` ([memory docs](https://code.claude.com/docs/en/memory)).
`.claude/rules/` (including `paths:`-scoped rules) keeps loading alongside it, and a
subdirectory `AGENTS.md` loads lazily when Claude reads a file in that directory. Two rules
shape the standard:

- **A `CLAUDE.md` shadows `AGENTS.md`.** Under the default Project instructions setting
  (`claude-md-or-agents-md`), `AGENTS.md` is **ignored** when a `CLAUDE.md`, `.claude/CLAUDE.md`
  or `CLAUDE.local.md` exists in the working directory **or any parent**. That is why a repo
  carries no `CLAUDE.md`: next to an `AGENTS.md` it silently unloads the canonical file.
- **Nested checkouts need `claude-md-and-agents-md`.** If a checkout sits under a directory
  that has its own `CLAUDE.md` (an umbrella repo, a home directory with project notes), the
  parent file still shadows the repo's `AGENTS.md`. Anyone working that way sets Project
  instructions to `claude-md-and-agents-md` (`/config` → Project instructions, or
  `pluginConfigs."cc-plugin-agents-md@builtin".options.instructionFiles` in `settings.json`),
  which loads both.

User-level `~/.claude/CLAUDE.md` and managed-policy `CLAUDE.md` files don't count toward the
shadowing check and stay `CLAUDE.md`. There is no `AGENTS.local.md`.

## The shape

`AGENTS.md` carries the import on the line right after its H1 — see
`../templates/AGENTS.template.md`:

```markdown
# AGENTS.md

@CONTRIBUTING.md

…purpose, gotchas, invariants, routing index, run/ops commands…
```

The `@CONTRIBUTING.md` line injects the whole contributing doc into Claude Code's context;
other agent tools see a one-line pointer to the same file, which they can open.

> **Don't symlink `CLAUDE.md` → `AGENTS.md`.** Claude Code's Edit and Write tools refuse to
> write through the symlink, so agents can't maintain the file they load.

### Migrating a legacy `CLAUDE.md`

- **`CLAUDE.md` holds the canonical content** (no `AGENTS.md`): `git mv CLAUDE.md AGENTS.md`,
  retitle the H1 `# AGENTS.md`, and fix any doc that pointed at the old name.
- **`CLAUDE.md` is a thin wrapper** (`@AGENTS.md` + `@CONTRIBUTING.md` over an existing
  `AGENTS.md`): delete it and move its imports, minus `@AGENTS.md`, into `AGENTS.md` right
  after the H1. Fold any Claude-Code-specific lines it held into `AGENTS.md` too.
- **`.claude/CLAUDE.md`**: same treatment — merge it into the root `AGENTS.md` and delete it.

## Repos that deploy into `$HOME`

In a dotfiles repo managed with yadm, a bare git repo or stow, the repo root maps onto the home
directory. **Never put `AGENTS.md` or `CONTRIBUTING.md` at the root of such a repo** (or at the top
of a stow package): it lands in `~`, and agents load it as a parent instruction file for every
session below it, in every unrelated project.

- These repos are usually lightweight tier, so neither file is required. If one is needed, put it in
  `.github/`. `@CONTRIBUTING.md` still resolves there, because imports are relative to the importing
  file. The trade-off: Claude Code doesn't load `.github/AGENTS.md` at session start, only when it
  reads a file in `.github/`, so point to it from the README.
- A tracked `.claude/CLAUDE.md` is the user-level `~/.claude/CLAUDE.md`, not a legacy repo file.
  Leave it where it is; the migration above doesn't apply.

## Rules that keep them from drifting back into duplication

- **`AGENTS.md` carries the import(s), immediately after its H1 title** — the H1 stays the first
  line; the import(s) are the next content line(s), NOT above the title. That import is the *only*
  link between the two files; `AGENTS.md` does **not** restate build/test/lint (delete that block —
  don't leave a "see CONTRIBUTING.md" pointer; the import already injects it).
- **Delete the build/test/lint duplication *only* — keep run/serve/deploy/ops commands.**
  `AGENTS.md` still owns codebase-unique *operational* commands: how to run/serve/deploy the
  thing, run a single package's tests, requeue a job, exec into the daemon. Litmus: a "how do I
  **build/test/lint before a PR**" command moves to CONTRIBUTING; a "how do I **run/operate** this
  code" command stays. Deleting the whole `## Commands` section is a common over-trim — e.g. an ops
  repo lost its `ansible-playbook --limit/--tags/--check` and cluster-ops examples along with the lint
  block and drew a blocking review.
- **Docs point at `AGENTS.md`, never at a repo `CLAUDE.md`.** The repo has no `CLAUDE.md`, so a
  "see CLAUDE.md for X" pointer in README, CONTRIBUTING, `AGENTS.md` or `docs/**` is stale — repoint
  it at `AGENTS.md`. (A bare filename in a changelog/files-touched manifest is a record, not a
  pointer, and is fine. So is a mention of the user-level `~/.claude/CLAUDE.md`.)
- **`CONTRIBUTING.md` is the single canonical home** for build/test/lint and the PR/release process.
  Copy commands **verbatim from CI** — never invent them.
- **One set of rules for all contributors.** No "for AI agents" section; never distinguish humans
  from agents anywhere.
- **`README.md`** gets a short `## Contributing` link to CONTRIBUTING; trim contributor-only checks
  (test/fmt/lint) out of any user-facing "build" section, leaving only deploy/artifact steps.

## CONTRIBUTING.md baseline

A fill-in template lives at `../templates/CONTRIBUTING.template.md` (next to the ruleset class JSONs).
Copy it to the repo root, fill the `<…>` placeholders from the repo's own CI + `AGENTS.md`
(ground truth), and keep only the `[conditional]` blocks that apply:

| Section / block | Include when |
|-----------------|--------------|
| Prerequisites → devcontainer note | the repo has a `.devcontainer/` |
| Before you open a PR → `pre-commit run --all-files` | the repo has a `.pre-commit-config.yaml` |
| Before you open a PR → blocking-gate note | a Stop hook (or similar) blocks commits locally |
| Pull requests → automated-review line | the repo runs an automated PR review (e.g. a Claude review workflow) on pull requests |
| Releases → variant A / B / C | A = opt-in `semver:*` label (versioned artifact); B = no versioned release (continuous-deploy / GitOps / ops); C = bespoke (describe + link the workflow) |

The "Pull requests" merge line should match what the ruleset class actually enforces: Class A/B
require a PR + **all review threads resolved** (approvals are `0`), so say *"merged once CI is green
and all review threads are resolved"* — not "approved".

## Applying to a repo

For a repo that [deploys into `$HOME`](#repos-that-deploy-into-home), skip these steps if it needs
neither file. Otherwise follow them with two changes: create `AGENTS.md` and `CONTRIBUTING.md` in
`.github/` instead of the root (the README links to `.github/CONTRIBUTING.md`), and leave a tracked
`.claude/CLAUDE.md` alone in step 1.

1. If the repo has a `CLAUDE.md` or `.claude/CLAUDE.md`, migrate it first (see
   [Migrating a legacy `CLAUDE.md`](#migrating-a-legacy-claudemd)). Otherwise start `AGENTS.md`
   from `../templates/AGENTS.template.md`.
2. Copy `../templates/CONTRIBUTING.template.md` → repo-root `CONTRIBUTING.md`; fill placeholders from CI + `AGENTS.md`.
3. Add `@CONTRIBUTING.md` to `AGENTS.md` on the line **right after its H1 title** (the H1 stays first — do NOT make an import line 1).
4. Delete the now-duplicated build/test/lint block from `AGENTS.md` — **only** that block (keep run/serve/deploy/ops commands; see the over-trim rule above).
5. Add a `## Contributing` link to `README.md`; repoint any doc→`CLAUDE.md` pointers at `AGENTS.md`.
6. Branch `docs/add-contributing`, Conventional + signed commit, open a PR; never merge.
