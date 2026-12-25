<!--
CONTRIBUTING.md baseline — repo-standards plugin.

HOW TO USE
- Copy this to the repo root as CONTRIBUTING.md (or to .github/ if the repo deploys into $HOME,
  e.g. dotfiles) and fill every <ANGLE-BRACKET>
  placeholder from the repo's OWN AGENTS.md + CI workflows (ground truth — never invent commands; copy them
  verbatim so they match CI exactly).
- Keep a [conditional: ...] block only when its condition holds; delete it otherwise.
- Pick exactly one Release variant and delete the others.
- Delete this comment block before committing.

RULES (see references/repo-docs.md — README / CONTRIBUTING / AGENTS.md)
- One workflow for all contributors. Link here from README and the agent map.
- Adjust paths for .github/ or existing guides. Document checks once, not in every file.
-->

# Contributing to \<REPO\>

\<1–2 sentence description of what the repo is; all changes go through the workflow below.\>

## Prerequisites

\<Toolchain + versions.\>
<!-- [conditional: repo has a .devcontainer/] -->
The repository ships a devcontainer (`.devcontainer/`) with the full toolchain preinstalled — opening the repo in it is the quickest way to get a working environment.

## Checking changes

Use the [testing guide](docs/testing.md) to choose checks for each affected surface.
Report what you tried, the result and anything you couldn't verify.

## Documentation

Update affected guides, component docs and task links in the same PR.
<!-- Optional: repo-specific update triggers, e.g. "a new env var → `docs/configuration.md`; a new endpoint → `docs/api.md`." -->

## Before you open a PR

- Run the relevant local checks. Identify any checks that only run in CI.
<!-- [conditional: repo has .pre-commit-config.yaml] -->
- Run `pre-commit run --all-files` (this repo uses pre-commit hooks).
<!-- [conditional: a blocking Stop hook gates commits locally] -->
- A local commit gate runs \<checks, e.g. `go vet` + golangci-lint\> and will block until they pass — fix any findings before committing.

## Branching & commits

- Branch off `main`; never commit directly to `main`.
- Use [Conventional Commits](https://www.conventionalcommits.org/) prefixes (`feat:`, `fix:`, `docs:`, `chore:`, `refactor:`, `test:`, …).
- Sign your commits where possible (`git commit -S`).
- Keep each PR focused; delete dead code rather than commenting it out.

## Pull requests

- Open the PR against `main`.
<!-- [conditional: repo has a visual surface] -->
- For visible changes, [capture and inspect](docs/testing.md) the affected states and layouts.
  Embed sanitized screenshots or a short recording in the PR description before review.
  Refresh stale captures. If that's unsafe or unavailable, give the reason, reproduction
  steps and what you verified instead.
- Resolve **all** review threads before merging.
<!-- [conditional: repo runs an automated PR review (e.g. a Claude review workflow) on pull requests] -->
- An automated code review runs on each PR; address and resolve its threads like any other review.
<!-- State actual required checks and approvals, if any, from the live ruleset. -->

## Releases

<!-- Pick ONE variant; delete the other two. See SKILL.md for which class fits the repo. -->

<!-- [variant A — opt-in semver label (standard for versioned artifacts)] -->
Releases are opt-in. Before merging, add one of `semver:patch`, `semver:minor`, or `semver:major` to the PR to cut a release on merge; with no label, merging does not release. A release publishes a single immutable `vX.Y.Z` tag with auto-generated release notes.

<!-- [variant B — no versioned release (continuous deploy / GitOps / ops repo)] -->
This repo is not a versioned artifact — there is no release step. Merging to `main` \<deploys automatically via X / is applied via GitOps / builds the image\>.

<!-- [variant C — bespoke] -->
\<Describe the actual release mechanism in 1–2 sentences; link the release workflow file.\>
