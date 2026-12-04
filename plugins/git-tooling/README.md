# git-tooling

Git tooling for Claude Code. Branch and push guards, merged-branch cleanup, PR-aware push reminders, on-demand CI + release status watching, and a Release Ticker status line that follows each merge to its published release — bundled into one plugin so any Claude session that touches git stays well-behaved.

## Features

- **Default-branch commit prompt** (hook) — routes `git commit` through Claude Code's permission prompt when HEAD is on the repo's default branch (discovered dynamically — works with `main`, `master`, `trunk`, etc.), so the user gets a "pause and consider" moment to switch to a worktree -> branch -> PR workflow
- **Push reminder** (hook) — after every `git push`, nudge the agent to update the PR title/description if the pushed scope drifted from the original PR text
- **Bulk worktree force-remove guard** (hook) — routes a *bulk* `git worktree remove --force` (a loop/pipe/glob/multiple targets) through the permission prompt, so an unscoped force-removal can't silently wipe other sessions' worktrees and their uncommitted work. Single literal-path removals pass untouched.
- **Force-push guard** (hook) — routes a `git push` through the permission prompt when it uses a *non-lease* force (`--force`/`-f`/`+refspec`) or targets the repo's default/protected branch. Stays silent for the normal feature-branch flow, including pre-approved `--force-with-lease` rebase hygiene on feature branches. Catches the case where a *subagent* is instructed to force-push (settings don't gate subagent Bash; this hook does).
- **`wt-done`** (bin) — finish a single merged branch: verifies it's actually merged, then checks out + pulls the default branch, removes the worktree, deletes the local branch, and prunes. Handles the two chronic failure modes of hand-rolling this: a squash-merged branch that `git branch -d` refuses (falls back to `-D`, but only because the merge was already verified), and a dirty worktree that `git worktree remove` refuses (`--force` required, with the discarded state printed first). Single-target only — never a bulk sweep.
- **`gh-resolve-threads`** (bin) — list a PR's unresolved review threads, or resolve specific ones by id, without hand-writing the GraphQL each time. Paginates past the 100-thread-per-page GraphQL limit. No `--resolve-all` — resolution stays per-thread, on purpose.
- **CI status watching** (skill `ci-watch`) — invoke the `Monitor` tool with a bundled poller that streams pass/fail/pending/review/merge transitions for open PRs and exits when every watched PR is merged or closed. Reports a `READY` milestone when a PR is mergeable, then keeps watching until the actual merge. Only runs when you ask for it; no always-on background process.
- **Release watching** (skill `release-watch`) — the sibling of `ci-watch` that begins where it ends (at `MERGED`). Invoke the `Monitor` tool with a bundled poller that follows a release through to publication: the GitHub release workflow run, the git tag + GitHub Release, **and** GHCR container/chart package publishes (a new image version — or a moving tag like `latest` repointed to a new digest — at `ghcr.io/<owner>/<pkg>`, incl. nested names like `charts/hermes`). Emits on success **and** failure terminals (a failed release workflow is surfaced, never silent). Public GHCR packages read anonymously; private ones need the `gh` token to carry `read:packages` (else that target fails gracefully without crashing the watch).
- **Release Ticker** (mod) — after a `gh pr merge` that actually merged, a status line under the prompt walks the merge through its release in plain words — `workflow` → `tag` → `GitHub release` → `image` — and a toast reports the published version (or the failure / timeout / "nothing to release"). Nags when a configured floating tag (e.g. `v1`) wasn't moved to the new release. Visible only while a release is in flight; token-neutral (status line and toasts only, nothing reaches the model).

## Prerequisites

- `git` (2.15+)
- `gh` (GitHub CLI, authenticated) — for PR-based workflows, push reminder, and CI/release watch
- `jq` — used by the push-reminder hook (and other hook scripts)

> The `ci-watch` and `release-watch` scripts use only the Python 3 standard library (no `pip`/Docker/`jq`) and need `python3` (3.8+).
>
> The Release Ticker is a [mod](https://code.claude.com/docs/en/plugins/mods/overview) (a TypeScript hooks module, `hooks/release-ticker/`) and needs a Claude Code version that loads mods; it needs only `gh`.

## Usage

### Default-branch commit prompt

Two hooks work together to catch accidental commits on the default branch:

- **`SessionStart`** runs `scripts/session-start-default-branch-cache.sh`, which resolves the current repo's default branch (via `git symbolic-ref refs/remotes/origin/HEAD`, falling back to `gh repo view`) and caches it.
- **`PreToolUse(Bash)`** runs `scripts/precommit-default-branch-guard.sh`. If the Bash command is a real `git commit ...` invocation and HEAD matches the cached default branch, the hook returns `permissionDecision: "ask"` with an explanatory message — Claude Code then surfaces a permission prompt so the user (or the surrounding permission mode) can decide whether to proceed.

Cache location: `${CLAUDE_PLUGIN_DATA}/default-branches.json` (or `${CLAUDE_PLUGIN_ROOT}/.cache/` if `CLAUDE_PLUGIN_DATA` is unset). Entries older than 24h are re-resolved; the guard also resolves on-the-fly on cache miss.

Bypass — set `GIT_TOOLING_ALLOW_DEFAULT_BRANCH_COMMIT=1` for a single invocation when you already know you want to commit on the default branch and don't want the prompt (release chores, hotfixes, etc.):

```bash
GIT_TOOLING_ALLOW_DEFAULT_BRANCH_COMMIT=1 git commit -m "..."
```

> Note: `permissionDecision: "ask"` semantics across all of Claude Code's permission modes (`acceptEdits`, `bypassPermissions`, headless, subagents) aren't fully documented at the time of writing. Expected behavior is that the prompt flows through whatever the surrounding mode would do for an unallowlisted tool call — auto-allow under `bypassPermissions`, real prompt in default interactive mode. If you hit unexpected behavior in a specific mode, open an issue.

### Bulk worktree force-remove guard

**`PreToolUse(Bash)`** runs `scripts/worktree-remove-guard.sh`. It returns `permissionDecision: "ask"` **only** when a Bash command both (1) force-removes worktrees (`--force`/`-f` with `git worktree remove`) **and** (2) targets a bulk/dynamic set — an enumerate-then-remove pipe (`git worktree list | … remove`), a `for`/`while`/`xargs` loop, a glob target (`worktrees/*`), or two-plus `remove` invocations.

The hazard: a bulk `git worktree remove --force` discards uncommitted work and can wipe *other* sessions' worktrees, not just yours. Plain `git worktree remove` (no `--force`) already refuses a dirty/unmerged tree, so the guard nudges you to drop `--force` and let git's own per-target safety do the filtering.

Intentionally narrow — a single literal-path removal (the normal post-merge cleanup) is **not** bulk and passes silently.

Bypass — set `GIT_TOOLING_ALLOW_FORCE_WORKTREE_REMOVE=1` for a deliberate bulk force-remove:

```bash
GIT_TOOLING_ALLOW_FORCE_WORKTREE_REMOVE=1 git worktree list | xargs git worktree remove --force
```

### Force-push guard

**`PreToolUse(Bash)`** runs `scripts/force-push-guard.sh`. It returns `permissionDecision: "ask"` when a `git push` crosses a gated boundary, while staying silent for the normal feature-branch flow. It fires when **either**:

1. the push uses a **non-lease force** — `--force`, `-f`, or a `+refspec` (these overwrite the remote unconditionally and can clobber another session's/teammate's commits), **or**
2. the push **targets the default/protected branch** — the cached repo default branch (see the commit-prompt cache above) or a literal `main`/`master`. Covers both direct-to-main pushes and force-pushes to main.

It deliberately does **not** fire on:

- a plain `git push` of a feature branch (the normal PR flow), or
- `--force-with-lease` / `--force-if-includes` to a **non-default** branch — the pre-approved "rebase onto moved main" hygiene on feature branches.

Why a hook rather than a settings rule: `git push` isn't allow-listed, so the gate is behavioral — and the realistic failure mode is a *subagent* being told to force-push as part of a rebase. Settings don't reliably gate subagent Bash calls; a plugin hook fires for them too. The guard reuses the same `default-branches.json` cache as the commit prompt and does no network calls on the hot path.

Bypass — set `GIT_TOOLING_ALLOW_FORCE_PUSH=1` for a deliberate force-push:

```bash
GIT_TOOLING_ALLOW_FORCE_PUSH=1 git push --force origin main
```

### How both guards decide which repo they're looking at

A `PreToolUse` payload's `cwd` is the **session's** directory. It is not where the
command runs — the hook fires before the command does, so `cd other-repo && git
push` executes somewhere the payload never mentions. Both guards therefore
resolve the directory from the command string itself (`scripts/lib/git-context.sh`),
honouring `cd`, `git -C`, and command prefixes like `sudo`/`env`/`xargs`.

**They fail closed.** Once a real `git push` / `git commit` is recognised, a
context the resolver cannot establish produces an `ask`, never silence. That
covers an unevaluable `cd` target (`cd "$SOMEWHERE"`), a target that doesn't
exist, `pushd`/subshell directory changes, `--git-dir`/`--work-tree` repointing
git at another repo, and bodies handed to another shell (`bash -c '...'`,
`eval "..."`, `env -C`). Silence is only ever an answer to "I know, and nothing
is gated" — never to "I can't tell".

The reason for the emphasis: every fail-open in these guards *is* silence, which
is indistinguishable from a correct pass unless the exit code and stderr are
checked too. `tests/guards.test.sh` asserts all three on every case for exactly
that reason, and is mutation-tested against a do-nothing hook.

### Push reminder hook

Runs automatically after every `Bash(git push ...)` and `Bash(gh pr create ...)`. If the pushed branch has an open PR — or a PR was just created — the hook reminds the agent to check whether the PR title/description still match what got pushed. Silent for any other Bash call.

**It never emits a command for you to run.** The hook reports what it observed — branch pushed, which PR appears to be open for it, that the PR body predates this push, that CI is unwatched — and leaves the decision to you. This is deliberate: PR identity is inferred, and inference can be wrong, so the design goal is that being wrong is *harmless*. An earlier version printed a ready-to-run `gh pr edit <n> --title … --body …`; when it named the wrong PR, following that command would have overwritten an unrelated PR's description.

Identification is layered so it fails silent rather than wrong:

- **The trigger is parsed, not substring-matched.** `git push` / `gh pr create` must appear as an actual command word. `rg 'git push' docs/` and `gh pr comment N --body 'use gh pr create next time'` are read-only commands that mention the phrase, and both used to fire.
- **Identity comes from the command's own output, never the working directory.** The pushed branch is read from git's ref-update block, anchored to exactly one `To <remote>` line; a created PR's number and repo come from a PR URL occupying a whole line. A session's working directory is not necessarily where the command ran — with `cd other-worktree && git push`, or a session sitting in a worktree checked out to a different branch, resolving from `HEAD` names an unrelated PR.
- **Anything ambiguous is silence.** No output, a `--dry-run` / `-n` push, "Everything up-to-date", a *rejected* push, a branch deletion, a multi-ref or multi-remote push, or a `gh pr create` that printed no PR URL all produce nothing.

Referenced commands carry `-R owner/repo` so they cannot be run against the right number in the wrong repo.

### `wt-done` — finish a merged branch

`bin/wt-done` is auto-added to `PATH` in Claude Code sessions — call it as a bare command.

```
wt-done [--force] [<branch>|<worktree-path>]
```

With no target, and the current directory is inside a linked worktree, that worktree is used. Otherwise: exactly one target, a literal branch name or worktree path — this is intentionally **not** a bulk-remove tool (multiple args or anything glob-like is rejected outright; see the bulk worktree force-remove guard above for why bulk force-removal is dangerous).

Steps, in order:

1. Verifies the branch is actually merged — a merged PR's state via `gh pr view` when one exists, else a local `git merge-base --is-ancestor` fallback. **No bypass flag** here: if it can't verify the merge, it refuses and you finish manually.
2. Moves to the main checkout (handles being invoked from inside the worktree it's about to remove), checks out the default branch if needed, and `git pull --prune --rebase --autostash`.
3. Removes the worktree. A dirty worktree is refused with its `git status --short` printed; re-run with `--force` to discard that state (the tool prints exactly what it's about to discard before doing so).
4. Deletes the local branch with `git branch -d`, falling back to `-D` **only** when `-d` refuses with "not fully merged" — which happens for a legitimately squash-merged branch, since git's own ancestry check doesn't recognize a squash merge, even though step 1 already verified it.
5. `git worktree prune`.

Degrades gracefully when `gh` is absent or unauthenticated (falls back to the git-only merge check).

### `gh-resolve-threads` — PR review-thread triage

`bin/gh-resolve-threads` is auto-added to `PATH` — call it as a bare command.

```
gh-resolve-threads <pr-number> [--repo owner/repo]
gh-resolve-threads <pr-number> [--repo owner/repo] --resolve <id> [<id>...]
```

With no `--repo`, the repo is inferred from the current directory's `origin` remote. Default (no `--resolve`) lists **unresolved** review threads, one per line — `<thread-id> | <path>:<line> | <first ~100 chars of the first comment>` — followed by a count summary. `--resolve <id> [<id>...]` runs the `resolveReviewThread` mutation per id and reports each result. Paginates past GraphQL's 100-thread page limit via a cursor loop.

There is deliberately no `--resolve-all` — this project's review policy is "only resolve threads actually addressed" (see `.claude/rules/code-review.md` in home-orchestration), so resolution stays per-id.

### CI watch skill

Activates on prompts like:

```
> Watch CI for this PR
> Are the checks green yet?
> Tell me when CI passes
> Follow the build for PR #48
> Keep an eye on PR #212 and tell me if anything goes red
> Push the fix, then stay on the PR until CI is green
```

It also activates proactively right after `gh pr create` or a push to a branch with an open PR, and steers away from writing CI workflow files. Trigger evals for it live in `evals/` (`claude plugin eval plugins/git-tooling --ablation none --runs 2`).

Internally invokes the `Monitor` tool with `scripts/ci-watch.py`. The script polls open-PR status every 30s (60s once all PRs are ready), emits one notification per state transition, and exits when every watched PR is merged or closed. Use `TaskStop` to cancel early.

### Release watch skill

Activates on prompts like:

```
> Watch the release for owner/repo
> Did the release publish yet?
> Wait for tag v1.4.0 to publish
> Watch for the new ghcr image
> Did the chart push to ghcr?
> Is the build for the tag done, and are the release notes up?
> Merge PR #212, then confirm the release and image went out
```

Trigger evals for it are the `release-watch-*` cases in `evals/` (`claude plugin eval plugins/git-tooling --ablation none --runs 2 --case 'release-watch-*'`).

Internally invokes the `Monitor` tool with `scripts/release-watch.py`. Argument forms mix freely in one call:

```
release-watch.py owner/repo                       # release workflow run + newest release tag
release-watch.py owner/repo --tag v1.4.0          # wait for a specific GitHub Release
release-watch.py --ghcr owner/pkg                 # new GHCR image version vs baseline at start
release-watch.py --ghcr owner/charts/hermes       # nested package name
release-watch.py --ghcr owner/pkg --tag v1.4.0    # wait for a specific image tag
release-watch.py owner/svc --ghcr owner/svc       # both halves of one release in one watcher
```

`--tag T` binds to the immediately preceding target. The script polls every 30s (override via `GIT_TOOLING_RELEASE_POLL_SECONDS`), emits one notification per transition, and exits when every target is published or its release workflow concludes — exit 1 if any target hit a failure terminal (release workflow failed, or a private package the token can't read). Pass `--tag` for an already-published release/version and it reports it and exits at once. Use `TaskStop` to cancel early.

Each notification is one line per transition — good terminals (`RELEASED <tag>`, `PUBLISHED <pkg>:<tag>`, `PUBLISHED <pkg>:latest repointed -> <digest>`), neutral terminals (`RUN success — no new release`, `idle — no release in flight`), and failure terminals (`RUN failure — release workflow failed (<url>)`, `INACCESSIBLE — … needs read:packages`). The full signature/output reference is the table in [`skills/release-watch/SKILL.md`](skills/release-watch/SKILL.md) (its source of truth), the same way `ci-watch`'s lives in its own SKILL.md.

### Release Ticker (mod)

A status line that follows each merge to its published release, then gets out of the way.

**What it shows.** While a release is in flight, one short line under the prompt: the repo (owner dropped), the PR, which step of how many, and what it is waiting for. The stages, named the same in the status line, the toasts and here:

1. `workflow` — the `releaseWorkflow` run for the merge commit;
2. `tag` — a new git tag on the merge commit or a release commit after it;
3. `GitHub release` — the GitHub Release for that tag;
4. `image` — the `ghcr.io` package version for that tag. Only for a repo that publishes a container package named after it (decided when the watch arms); otherwise the walk has 3 steps.

```
widget #12 · 1/4 · waiting for workflow to start
widget #12 · 1/4 · workflow queued
widget #12 · 1/4 · workflow running 1m 40s
widget #12 · 2/4 · workflow done, waiting for tag
widget #12 · 3/4 · tagged v1.2.3, waiting for GitHub release
widget #12 · 4/4 · v1.2.3 released, waiting for image
workflows #7 · 1/3 · dispatch release.yml to move v1
```

The running time counts from the run start GitHub reports. The line stays within 66 characters, so with Claude Code's ` ⚠ git-tooling: ` prefix it fits an 82-column terminal: a long repo name or version is cut with `…`, the running time is dropped, and `GitHub release` shortens to `release` before anything else is cut. With several repos in flight the segments share the line (`a #3 · 1/3 · workflow queued | b #12 · 1/3 · workflow running 40s`, newest first) when they fit; otherwise the newest is shown with `| +N more`.

The line disappears on any terminal, and a toast reports it:

- `owner/repo #12: v1.2.3 published (GitHub release)` — the GitHub release is out and there is no image stage;
- `owner/repo #12: v1.2.3 published (GitHub release + ghcr.io image sha256:…)` — and the registry has the image for that tag;
- `owner/repo #12: v1.2.3 published (GitHub release; ghcr.io image not checked)` — the registry could not be read;
- `owner/repo #12: v1.2.3 published (GitHub release; no ghcr.io image after 20 min)` — the release is out but no matching image showed up before `timeoutMin`;
- `owner/repo #12: release.yml failed (<conclusion>)` — any conclusion other than `success`, `skipped` or `neutral` (`failure`, `cancelled`, `timed_out`, `startup_failure`, `action_required`, …);
- `owner/repo #12: release.yml ran but cut no new version (nothing to release)` — the run succeeded (or was skipped) and no new tag appeared within 90 s of it finishing. A release workflow tags inside its own run, so this is the usual outcome of a merge that needs no version bump (a `chore:` PR), and it ends within about two minutes, not at the timeout;
- `owner/repo #12: tagged v1.2.3, but no GitHub release appeared` — a new tag, but no release for it within 2 minutes;
- `owner/repo #12: still waiting for the <stage> after 20 min — gave up` — `timeoutMin` reached at the `workflow`, `tag` or `GitHub release` stage.

**Arming rule.** It arms only on a Bash `gh pr merge` tool call (`--repo`/`-R`, a PR URL, `GH_REPO=`, a number or branch selector, or a bare merge of the current branch's PR — read before the merge runs, so `--delete-branch` can't switch it away), and only once the call completed and `gh pr view` confirms the PR is `MERGED` within the last 5 minutes — a failed or denied merge, `gh pr merge --auto` that merely enabled auto-merge, or re-running `gh pr merge` on a PR merged long ago arms nothing. The command may chain (`git push && gh pr merge 12`), redirect (`2>&1`, `> log`) or start with `cd dir &&` (gh then runs in `dir`; a relative `dir` resolves against the session's working directory, and `~` is not expanded). A merge wrapped in `bash -c`, `sh -c`, `sudo`, `eval` or a script is not detected. It then:

- **falls through silently** (no status, no toast) when the repo has no `releaseWorkflow` file;
- polls every 30 s with bounded `gh` calls (15 s each), never inside the tool call: the release run for the merge commit (`workflow`) → a new tag (`tag`) → that tag's GitHub Release (`GitHub release`) → the registry digest (`image`);
- takes as the release tag only a tag that did not exist at merge time and sits on the merge commit or a commit descending from it (a release commit), reading the newest tags by commit date — so an unrelated tag pushed meanwhile (a nightly, another branch) is ignored, however many tags the repo has;
- skips the `image` stage unless the repo publishes a container package named after it (looked up through the GitHub Packages API, so only `ghcr.io` is read; a token without `read:packages` or any query failure just skips the stage);
- gives up quietly if no release run appears within 3 minutes (a path-filtered or label-gated release that didn't fire), and stops hard at `timeoutMin`.

One watch per repo: a newer merge in the same repo replaces the older watch; merges in different repos are watched side by side. Ending the session cancels the watches and clears the line.

**Floating tags.** Some repos publish through a floating tag that only moves when a workflow is dispatched (merging ships nothing). For a repo listed in `floatingTagRepos`, the ticker keeps waiting for a (dispatched) release run until the timeout — a `workflow_dispatch` run created after the merge counts even when another merge moved the default branch first, so its head isn't this merge commit — shows `dispatch <releaseWorkflow> to move <tag>` in the status line, and — when the release resolves or the watch times out — toasts a nag such as `owner/repo #12: floating tag v1 not moved — dispatch release.yml to move it` if the tag doesn't point at the new release tag's commit (or at the merge commit when no release was cut).

**Options** (`userConfig`, all optional):

| Key | Default | Meaning |
|-----|---------|---------|
| `releaseWorkflow` | `release.yml` | Workflow file under `.github/workflows/` to follow. A repo without it is skipped silently. |
| `registry` | `ghcr.io` | Registry for the `image` stage. Only `ghcr.io` is read; any other value drops the stage (3 steps). |
| `floatingTagRepos` | *(empty)* | `owner/repo:tag` entries (a list; several entries comma-separated). |
| `timeoutMin` | `20` | Hard stop for a watch, in minutes after the merge (minimum 1). |

Set them with `/plugin configure`, or from the shell (use the plugin id `claude plugin list` shows):

```bash
echo '{"floatingTagRepos": "jedwards1230/release-workflows:v1", "timeoutMin": "30"}' \
  | claude plugin configure git-tooling@jedwards1230-plugins --values-stdin
```

`configure` saves each value as a string, so list several floating-tag repos comma-separated (`"owner/a:v1, owner/b:v2"`); the ticker also accepts a real list or a JSON array string. Restart Claude Code to apply.

**Token-neutral.** The mod only calls `$.ui.status` and `$.ui.toast`: no context is injected into the conversation and no model calls are made. The `tool.call` hook hands `gh pr merge`'s result back verbatim.

**Relationship to `release-watch`.** The ticker is the passive, always-on glance: it arms itself on a merge and needs no prompt. The [`release-watch`](#release-watch-skill) skill is the on-demand, agent-facing tool: it streams transitions to the agent through `Monitor`, takes explicit targets (any repo, specific tags, several GHCR packages), and is what to reach for when the agent should act on the outcome.

The logic is tested with fixture `gh` output under `tests/` (`claude plugin test plugins/git-tooling`), which CI runs.
