---
name: release-watch
description: >-
  This skill should be used whenever a task ends in confirming that a release
  actually shipped, even when merging a PR or pushing a tag is the main step:
  checking that the release workflow run finished, that the version tag and
  GitHub Release (with its notes) exist, and that a new container image or Helm
  chart version is published and pullable from GHCR. Typical asks are whether a
  release, a tag's build or an image push is done yet, a request to be told when
  a new version lands, or a delegated brief to merge a PR and then verify the
  resulting tag, release and image. Load it before starting such a task, and
  proactively right after any merge to the default branch, where ci-watch stops.
  It streams publish and failure transitions from a background watcher (the
  Monitor tool where there is one) instead of polling by hand for one or many
  repos. Short triggers: "watch the release",
  "is the release out yet", "wait for the new image on ghcr". Not for writing
  release notes or changelogs, nor for watching CI checks on an open PR (that is
  ci-watch).
allowed-tools:
- Bash(python3:*)
- Bash(gh repo view:*)
- Bash(gh release list:*)
- Bash(gh release view:*)
- Bash(gh run list:*)
- Monitor
- TaskStop
example_prompts:
- watch the release for this repo
- did the release publish yet
- wait for tag v1.4.0 to publish
- tell me when the GitHub Release is up
- watch for the new ghcr image
- did the chart push to ghcr
- watch the release and the container build
permalink: tooling/claude-plugins/plugins/git-tooling/skills/release-watch/skill
---

# Release Watch

Watch a release through to publication without manually polling. This skill is the sibling of `ci-watch`: where ci-watch ends — at `MERGED` — release-watch begins. After a merge to the default branch, the release workflow fires and publishes a git tag + GitHub Release and, for many repos, a new container/chart image to GHCR. This skill runs `release-watch.py` in the background, which prints one line per state transition and exits when every watched target reaches a terminal state.

It covers **both halves** of a release in one call:

- **GitHub repo release** — the release workflow run (`release.yml` / `auto-release.yml`, or any workflow whose name contains "release"), the git tag, and the GitHub Release object appearing.
- **GHCR package publish** — a new image version appearing at `ghcr.io/<owner>/<pkg>`: a new tag, or a moving tag like `latest` repointed to a new digest (so deploy-on-`latest` repos like discord-ops are covered too). Nested package names like `charts/hermes` work.

**Requirements:** `python3` (3.8+) and `gh` (authenticated). The script uses only the Python standard library (`urllib` for GHCR) — no `pip`/Docker needed. Works on macOS and Linux.

## When to run it

Run release-watch **after a PR merges** when that merge is expected to cut a release — i.e. it carries a `semver:*` label, or the repo releases on every push to main. It's the natural follow-on to ci-watch: ci-watch reports `MERGED`, then release-watch confirms the release actually published.

- **In the background it's safe to start unconditionally.** A background watch never blocks other work, and ends at its time cap or the moment every watched target reaches a terminal state. Without background jobs the watch blocks the session: finish your other work first.
- **Watch the whole release.** If the release publishes both a GitHub Release **and** a GHCR image (the common case for a service repo), watch both in one call (`owner/repo --ghcr owner/pkg`) rather than starting two watchers.
- **The valid skip** is a merge that cuts no release (no `semver:*` label on an opt-in repo, a docs/chore-only change). If no release is expected, don't start a watcher.

## How to Use

### Step 1 — Determine what to watch

| User intent | Target token |
|---|---|
| "watch the release for owner/repo" | `owner/repo` (most-recent release workflow run + newest release tag) |
| "wait for tag vX.Y.Z" | `owner/repo --tag vX.Y.Z` |
| "watch for the new ghcr image / chart" | `--ghcr owner/pkg` (new version vs the baseline at start) |
| "wait for image tag vX.Y.Z" | `--ghcr owner/pkg --tag vX.Y.Z` |
| Release publishes Release **and** image | `owner/repo --ghcr owner/pkg` (one watcher, both halves) |
| Several releases across repos/packages | mix freely: `owner/a owner/b --ghcr owner/charts/c` |

`--tag T` binds to the **immediately preceding** target (the repo or `--ghcr` package it follows). GHCR package names may be nested (`owner/charts/hermes`); a bare `owner/repo` (exactly two segments) is always a repo target — packages must use `--ghcr`.

### Step 2 — Start the watch

`scripts/release-watch.py` is in this skill's folder, the one that holds this file. Write its absolute path in place of `<skill folder>`, and always run it with `python3` so that it doesn't depend on the executable bit.

**With a background monitor** that turns each output line into a notification, use that. In Claude Code it is the `Monitor` tool; always use it there, and load it first if it is listed as a deferred tool:

```
Monitor(
  description: "Release for owner/repo",
  command: "python3 '<skill folder>/scripts/release-watch.py' <targets>",
  persistent: false,
  timeout_ms: 1800000
)
```

**Only without one**, add `--wait SECONDS`. The script then ends when every target is done, as soon as one fails (exit 1), or when the time is up with the release still in flight (exit 124; run it again):

```bash
python3 '<skill folder>/scripts/release-watch.py' --wait 600 <targets>
```

- If long commands move to the background and report back when they end (omp), use a longer wait, such as 3300, with the command's own timeout set above it, and carry on with other work.
- If the command holds the session until it ends (Pi), say what you are waiting for first, and keep `--wait` at 600 or less.
- Without `--tag`, each run compares against what is published when it starts. Before you run it again, check `gh release view` for a release that landed in between, or pass `--tag`.

Argument forms (mix freely in one call):
- Repo release: `... release-watch.py owner/repo`
- Specific tag: `... release-watch.py owner/repo --tag v1.4.0`
- GHCR package: `... release-watch.py --ghcr owner/pkg`
- Both halves: `... release-watch.py owner/svc --ghcr owner/svc --tag v1.4.0`

### Step 3 — Pick the time cap

The script exits naturally when all targets reach a terminal state, so the cap is just a safety net. Releases usually publish within a few minutes of the workflow firing, but artifact builds (images, charts) can take longer. For the `Monitor` tool:

| Scenario | `timeout_ms` | `persistent` |
|---|---|---|
| Repo release only (**default**) | `1800000` (30 min) | `false` |
| Release with image/chart build | `3600000` (60 min, max) | `false` |
| Unpredictable / "keep watching" | any | `true` |

If the watch times out before publication, tell the user and offer to start it again.

### Step 4 — Act on what it prints

Each line is `<target>: <signature>`:

| Line | Meaning |
|---|---|
| `repo: RUN=in_progress,latest v1.3.0 (waiting)` | Release workflow running; newest published release is still v1.3.0 |
| `repo: RELEASED v1.4.0 (completed/success)` | New GitHub Release published — terminal (good) |
| `repo: RUN success — no new release (latest v1.3.0)` | Release workflow finished green but published nothing (e.g. no `semver:*` label) — terminal (neutral) |
| `repo: RUN failure — release workflow failed (<url>)` | Release workflow concluded failure/cancelled/timed_out — **terminal (failure)**, surface the URL |
| `repo: RUN failure — v1.4.0 not published (<url>)` | (`--tag` mode) the release run that would cut the tag failed — terminal (failure) |
| `repo: idle — no release in flight (latest v1.3.0)` | No release workflow run is in flight (nothing merged is releasing) — terminal (neutral) |
| `ghcr:owner/pkg: PUBLISHED owner/pkg:v1.4.0` | The requested image tag appeared — terminal (good) |
| `ghcr:owner/pkg: PUBLISHED owner/pkg new tag(s): v1.4.0` | A new image tag appeared vs baseline — terminal (good) |
| `ghcr:owner/pkg: PUBLISHED owner/pkg:latest repointed -> sha256:abc…` | A moving tag (`latest`) now points at a new digest — terminal (good) |
| `ghcr:owner/pkg: owner/pkg: 22 tags, no new version` | Still polling; no new version yet |
| `ghcr:owner/pkg: owner/pkg: not published yet (waiting)` | The package 404s — not published yet (common on a first-ever publish). Still polling inside the grace window; **not terminal** |
| `ghcr:owner/pkg: INACCESSIBLE — registry denied (… read:packages scope …)` | The package is private and the gh token can't read it (401/403) — **terminal (failure)** at once, fails gracefully without crashing the watch |
| `ghcr:owner/pkg: INACCESSIBLE — package not found` | The package stayed 404 for the whole grace window (`GIT_TOOLING_RELEASE_GHCR_GRACE_SECONDS`, default 600s) — never appeared — **terminal (failure)** |
| `release-watch: all targets reached a terminal state` | Final line; script exits (exit 1 if any target hit a failure terminal, else 0) |

How to react:

- **`RELEASED` / `PUBLISHED`** — the release is out. Report the version. If you were running a deploy/version-bump follow-up (e.g. bumping the image tag in your deployment repo), this is your go signal — but first confirm the tag carries your change (rapid merges can each cut their own version).
- **`RUN failure …`** — the release workflow failed; the release didn't publish. Surface the run URL and investigate (`gh run view <id> --log-failed`).
- **`RUN success — no new release` / `idle …`** — nothing published. Usually the merge carried no `semver:*` label (opt-in repos) or wasn't a release. If a release *was* expected, check the PR's labels and the release workflow's `detect` job.
- **`not published yet (waiting)`** — the package 404s but the watch keeps polling. On a first-ever publish the package legitimately doesn't exist until the release run pushes the image (minutes later), so this is expected early on, not a failure. It only becomes terminal if it stays 404 for the whole grace window.
- **`INACCESSIBLE`** — either the GHCR package is private and this token lacks `read:packages` (a 401/403 scope denial — terminal at once), or it stayed 404 for the entire grace window and never appeared (terminal after the window). The watch continues for any other targets and exits non-zero. To read private packages, the `gh` token needs the `read:packages` scope (public packages read anonymously).

If the user changes their mind mid-watch, stop the background task (`TaskStop` in Claude Code).

## Notes

- Poll interval defaults to 30s (remote-API-safe). Override via `GIT_TOOLING_RELEASE_POLL_SECONDS` only if the user explicitly wants faster/slower polling (respect rate limits).
- **First-publish grace window**: a brand-new GHCR package 404s until the release run pushes it. The watcher treats a 404 as `not published yet (waiting)` and keeps polling, so a first-ever publish is caught instead of dropped. A package that stays 404 for `GIT_TOOLING_RELEASE_GHCR_GRACE_SECONDS` (default 600s, measured from the target's first 404) then goes terminal `INACCESSIBLE — package not found`. Raise this for slow image builds; set it to `0` to fail on the first 404 (the old behavior). Note this applies only to 404; a `read:packages` scope denial (401/403) is still terminal immediately.
- **GHCR detection** uses the GitHub REST packages API (`/users/<owner>/packages/container/<pkg>/versions`) when the token has `read:packages` — authoritative, newest-first, with full tag metadata. Nested package names are URL-encoded (`charts/hermes` → `charts%2Fhermes`). When that scope is absent, it falls back to the anonymous OCI registry (`ghcr.io/v2/<pkg>/tags/list`), which reads **public** packages with no special scope. Private packages with an unscoped token fail gracefully (`INACCESSIBLE`), never crash.
- **No-`--tag` GHCR** watches for any *new* tag (set difference vs the start baseline) **or** the reference tag (`latest`, or your `--tag`) repointing to a new digest — so both "new immutable version tag" and "moving `latest` re-pushed to a new build" count as a publish.
- **Repo release** anchors on the most recent run of the release workflow (file basename `release.yml`/`auto-release.yml`, or a workflow whose name contains "release") plus `releases/latest`. A change to `releases/latest` vs the baseline is the publish signal; the workflow run's conclusion is what makes a *failure* visible instead of silent.
- **Already-published detection**: pass `--tag` for a tag that already exists and the script reports it and exits immediately (like ci-watch detecting an already-merged PR).
- The script prints one state change per line. Claude Code's Monitor tool batches lines within 200ms.
- For a one-shot snapshot without watching, use `gh release view <tag>` or `gh run list --workflow release.yml -L 1`.
