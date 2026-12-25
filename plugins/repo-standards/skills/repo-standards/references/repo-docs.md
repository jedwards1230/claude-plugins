# Repo docs — README / CONTRIBUTING / AGENTS.md

Beyond settings and rulesets, a repo's root docs each own a distinct job. Keep them
non-overlapping. (This file owns the *split* between the root docs; `knowledge-base.md` owns
what sits underneath — the agent map, focused guides, invariants and authority boundaries.
[Verification](verification.md) covers testing and evidence.)

| File | Audience / job | Owns |
|------|----------------|------|
| `README.md` | users / consumers | what it is, install/quickstart/usage, badges, license, a short `## Contributing` link |
| `CONTRIBUTING.md` | contributors | prerequisites, links to setup and checks, PR workflow, release and doc upkeep |
| `AGENTS.md` | coding agents | gotchas, invariants, authority limits and task-based links to deeper context |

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

Use ordinary relative links with task cues, as in [the map template](../templates/AGENTS.template.md).
For example: `Before opening a PR, read [CONTRIBUTING.md](CONTRIBUTING.md).` Use the actual
relative path in the target repo. An `@` import loads the whole file in Claude Code even for
unrelated tasks; don't require it or depend on other tools expanding it.

> **Don't symlink `CLAUDE.md` → `AGENTS.md`.** Claude Code's Edit and Write tools refuse to
> write through the symlink, so agents can't maintain the file they load.

### Migrating a legacy `CLAUDE.md`

- **`CLAUDE.md` holds the canonical content** (no `AGENTS.md`): `git mv CLAUDE.md AGENTS.md`,
  retitle the H1 `# AGENTS.md`, and fix any doc that pointed at the old name.
- **`CLAUDE.md` is a thin wrapper** (`@AGENTS.md` + `@CONTRIBUTING.md` over an existing
  `AGENTS.md`): preserve critical rules in the map, turn other imports into task links, then
  delete the wrapper. Do the same for existing eager imports when migrating a canonical file.
- **`.claude/CLAUDE.md`**: same treatment — merge it into the root `AGENTS.md` and delete it.

## Repos that deploy into `$HOME`

In a dotfiles repo managed with yadm, a bare git repo or stow, the repo root maps onto the home
directory. **Never put `AGENTS.md` or `CONTRIBUTING.md` at the root of such a repo** (or at the top
of a stow package): it lands in `~`, and agents load it as a parent instruction file for every
session below it, in every unrelated project.

- These repos are usually lightweight tier, so neither file is required. If one is needed, put it in
  `.github/`. Adjust links to root docs to start with `../`. Claude Code doesn't load
  `.github/AGENTS.md` at session start, only when it
  reads a file in `.github/`, so point to it from the README.
- A tracked `.claude/CLAUDE.md` is the user-level `~/.claude/CLAUDE.md`, not a legacy repo file.
  Leave it where it is; the migration above doesn't apply.

## Rules that keep them from drifting back into duplication

- **Route, don't erase.** Move detailed run, serve, deploy and debug commands to the relevant
  guide before trimming the map. Preserve unique examples and safety constraints. Don't duplicate
  build/test/lint blocks between the map, contributor guide and testing guide.
- **Docs point at `AGENTS.md`, never at a repo `CLAUDE.md`.** The repo has no `CLAUDE.md`, so a
  "see CLAUDE.md for X" pointer in README, CONTRIBUTING, `AGENTS.md` or `docs/**` is stale — repoint
  it at `AGENTS.md`. (A bare filename in a changelog/files-touched manifest is a record, not a
  pointer, and is fine. So is a mention of the user-level `~/.claude/CLAUDE.md`.)
- **`CONTRIBUTING.md` owns the contribution process.** Link to the verification strategy and
  detailed setup. Keep commands in one place; check them against real scripts and workflows.
  Distinguish local equivalents, CI-only jobs and actual merge gates.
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
| Agent map and Pull requests → visual evidence | the repo has a visual surface; link its [capture and attachment procedure](verification.md#visual-evidence-in-the-pr) |
| Pull requests → automated-review line | the repo runs an automated PR review (e.g. a Claude review workflow) on pull requests |
| Releases → variant A / B / C | A = opt-in `semver:*` label (versioned artifact); B = no versioned release (continuous-deploy / GitOps / ops); C = bespoke (describe + link the workflow) |

State merge policy separately from enforcement. Class A/B require a PR and resolved threads,
not an approval or green checks by themselves. Verify actual required contexts before claiming a gate.

## Applying to a repo

For a repo that [deploys into `$HOME`](#repos-that-deploy-into-home), skip these steps if it needs
neither file. Otherwise follow them with two changes: create `AGENTS.md` and `CONTRIBUTING.md` in
`.github/` instead of the root (the README links to `.github/CONTRIBUTING.md`), and leave a tracked
`.claude/CLAUDE.md` alone in step 1.

1. If the repo has a `CLAUDE.md` or `.claude/CLAUDE.md`, migrate it first (see
   [Migrating a legacy `CLAUDE.md`](#migrating-a-legacy-claudemd)). Otherwise start `AGENTS.md`
   from `../templates/AGENTS.template.md`.
2. Adapt `../templates/CONTRIBUTING.template.md` to the real workflow. Preserve useful existing guidance.
3. Follow [knowledge-base.md](knowledge-base.md) and [verification.md](verification.md) to map existing
   answers, fill gaps and route tasks to the appropriate guides. Don't invent commands or results.
4. Link CONTRIBUTING from README and the map. Repoint stale agent links and check relative paths.
5. Use a branch, Conventional signed commit and PR; never merge.
