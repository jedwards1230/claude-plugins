---
name: ci-watch
description: >-
  This skill should be used whenever a GitHub PR's checks need following:
  proactively right after Claude opens a PR (`gh pr create`) or pushes to a
  branch with an open PR, and whenever the user or a brief asks to "watch CI",
  "keep an eye on the PR", "tell me when the checks pass or go red", "did the
  build pass yet", "is CI green", "wait for CI", "track these PRs", "stay on the
  PR until it is green", or "watch until merged". Works for one PR in the
  current repo or many PRs across repos in one call. Runs ci-watch.py in the
  background (under the Monitor tool where there is one) to stream
  pass/fail/pending, review, and merge transitions as notifications instead of
  polling, stopping when every watched PR is merged or
  closed. Not for writing or editing CI workflow files.
allowed-tools:
- Bash(python3:*)
- Bash(gh repo view:*)
- Bash(gh pr list:*)
- Bash(git symbolic-ref:*)
- Bash(git rev-parse:*)
- Monitor
- TaskStop
example_prompts:
- watch CI for this PR
- are the checks green yet
- tell me when CI passes
- follow the build for PR #48
- watch all open PR checks
- ping me when CI finishes
- watch this PR until it merges
permalink: tooling/claude-plugins/plugins/git-tooling/skills/ci-watch/skill
---

# CI Watch

Watch GitHub PR status through to merge without manually polling. This skill runs `ci-watch.py` in the background, which prints one line per state transition and exits only when every watched PR is merged, closed, or gone. CI completion and review status are reported as intermediate milestones — a `READY` flag appears when a PR is mergeable (all checks green, reviews clear, no conflicts) **and** GitHub affirmatively reports it mergeable: `mergeable == MERGEABLE` (not merely "not conflicting") and `mergeStateStatus` is neither blocked nor still being computed. This catches required reviews, ruleset rules, and conversation-resolution gates even when no tracked signal explains them, and avoids a misleading early `READY` in the window right after a push before GitHub has computed mergeability.

The watcher also reports **draft transitions** (`DRAFTED`/`UNDRAFTED`), flags a PR with more than 100 checks (`TRUNC`, counts may be partial), and surfaces a one-time `WARN` if a PR stays unreadable across several polls instead of silently idling. Many PRs (across many repos) are fetched in batched GraphQL requests, and polling backs off automatically when the API errors.

**Requirements:** `python3` (3.8+) and `gh` (authenticated). The script uses only the Python standard library — no `pip` install needed. Works on macOS and Linux without bash-version dependencies (the previous bash implementation needed bash 4+ for associative arrays, which broke on stock macOS bash 3.2).

## When to run it

Run ci-watch **after every PR you open or push to** — not only when the user explicitly asks. Where this plugin's `post-push-or-pr-reminder` hook is installed, it fires on each `gh pr create` / `git push` to a branch with an open PR; treat that reminder as the trigger to start watching.

- **Don't skip on a "trivial PR" judgement.** One-line bumps, config tweaks, and docs PRs still run the shared review/CI workflow in most repos. "It's just a small change" is not a reason to skip.
- **The only valid skip** is when `gh pr checks <pr>` reports *zero* checks — a PR whose changed paths trigger no workflow at all. Verify that with the command; don't assume it.
- **In the background it's safe to start unconditionally.** A background watch never blocks your other work, needs no manual polling, and ends at its time cap or the moment every watched PR reaches a terminal state. This makes it the right tool *instead of* ad-hoc `gh run list` / `gh run watch` loops. Without background jobs the watch blocks the session: finish your other work first.
- **Watch the whole batch.** If you opened or pushed several PRs (one repo or many), watch all of them in a single call — see the multi-repo row in Step 1. Don't watch only the "definitive" one.

## How to Use

### Step 1 — Determine which PR(s) to watch

| User intent | Resolution |
|---|---|
| Named a PR number ("watch PR #48") | Pass that number |
| Said "watch this" / "this PR" with no number | Resolve via `gh pr list --head "$(git symbolic-ref --short HEAD)" --state open --json number -q '.[].number'`. If no PR exists, tell the user and stop. |
| Said "all PRs" or "every open PR" | Pass no PR-number args (script defaults to all open) |
| Several PRs in **one** repo | Pass all the numbers: `ci-watch.py 48 49 50` (or `-R owner/repo 48 49`) |
| PRs across **multiple** repos (batch push, nested-repo work) | Pass `owner/repo#N` tokens: `ci-watch.py owner/repoA#12 owner/repoB#4 owner/repoB#5`. One call covers the whole batch — do not start one watcher per repo, and do not watch only one of them. |

`owner/repo#N` tokens, bare PR numbers, and `-R owner/repo` mix freely in a single invocation (e.g. `ci-watch.py -R owner/repoA 12 13 owner/repoB#4`). Bare numbers apply to the `-R` repo, or the auto-detected repo when no `-R` is given. This is not specific to any multi-repo layout — it works the same for several PRs in one standalone repo and for PRs spread across several repos.

### Step 2 — Start the watch

`scripts/ci-watch.py` is in this skill's folder, the one that holds this file. Write its absolute path in place of `<skill folder>`, and always run it with `python3` so that it doesn't depend on the executable bit.

**With a background monitor** that turns each output line into a notification, use that. In Claude Code it is the `Monitor` tool; always use it there, and load it first if it is listed as a deferred tool:

```
Monitor(
  description: "CI status for PR #N",          # or "CI status for N open PRs"
  command: "python3 '<skill folder>/scripts/ci-watch.py' <PR#>",
  persistent: false,
  timeout_ms: <see Step 3>
)
```

**Only without one**, add `--wait SECONDS`. The script then returns at the first line that needs you (exit 0), or when the time is up (exit 124):

```bash
python3 '<skill folder>/scripts/ci-watch.py' --wait 600 <PR#>
```

- If long commands move to the background and report back when they end (omp), use a longer wait, such as 3300, with the command's own timeout set above it, and carry on with other work.
- If the command holds the session until it ends (Pi), say what you are waiting for first, and keep `--wait` at 600 or less.
- Read the last line to see why it returned. After you act on it, run it again. It starts by printing the current state, so if you already know that state, name what you still want: `--until 'MERGED|CLOSED|GONE'` for a PR that is `READY`, or a pattern without `DRAFT` or `,U=` for ones you are leaving alone. A `READY` with `P=0` right after a push can mean that the checks haven't registered yet: check again.

Argument forms (mix freely in one call):
- Current repo, specific PRs: `... ci-watch.py 48 49`
- Explicit repo: `... ci-watch.py -R owner/repo 48 49` (the `-R` repo applies to bare numbers that follow)
- Across repos (batch): `... ci-watch.py owner/repoA#12 owner/repoB#4 owner/repoB#5`

One watcher covers the entire set — prefer it over one watcher per PR or repo.

### Step 3 — Pick the time cap

The script exits naturally when all watched PRs reach a terminal state, so the cap is just a safety net. For the `Monitor` tool:

| Scenario | `timeout_ms` | `persistent` |
|---|---|---|
| CI-only (user said "tell me when CI passes") | `1800000` (30 min) | `false` |
| Watch until merge (**default**) | `3600000` (60 min, max allowed) | `false` |
| Session-length watching ("keep watching") | any | `true` |

Since the watcher runs until merge (which may take longer than CI alone), default to `3600000`. Set `persistent: true` if the user explicitly asks for indefinite watching or if merge timing is unpredictable. If the watch times out before merge, tell the user and offer to start it again.

### Step 4 — Act on what it prints

Each line looks like:

| Line | Meaning |
|---|---|
| `PR #48: P=3,F=0,W=2` | 3 passed, 0 failed, 2 still waiting |
| `PR #48: P=5,F=0,W=0,READY` | All checks green, reviews done, no conflicts — ready to merge |
| `PR #48: P=4,F=1,W=0,FAIL[build]` | A check failed — `FAIL[…]` names the failing check(s) inline (deduped, capped at 5 with a trailing `+N` overflow marker, e.g. `FAIL[build,lint,+2]`). Only appears when `F>0`. Surface to user |
| `PR #48: P=2,F=0,W=3,CR` | Changes requested by a reviewer |
| `PR #48: P=2,F=0,W=3,U=4` | 4 unresolved review threads |
| `PR #48: P=5,F=0,W=0,RR=1` | All checks green but 1 requested reviewer (e.g. Copilot) hasn't posted yet — keep watching |
| `PR #48: P=5,F=0,W=0,BLOCKED` | GitHub reports the merge blocked for a reason the counts don't show — a required review/ruleset (Copilot/CODEOWNERS), a required check, or an unresolved/conversation-resolution gate. Investigate before merging |
| `PR #48: P=5,F=0,W=0,U=3,DRAFT(by github-actions)` | The PR was converted **back to draft** — usually our `claude-pr-review` reusable's `draft_on_blocking`, which drafts a PR when a review posts blocking comments so re-reviews pause until the author resolves them and marks it ready again. `by <login>` names whoever drafted it (`github-actions` ⇒ the review bot; a human login ⇒ a manual draft). A `U=N`/`CR` on the same line is usually the root cause — those blocking threads are what tripped the draft. `DRAFT` alone = drafted but the actor wasn't in the timeline. READY never appears while drafted. |
| `PR #48: P=3,F=0,W=0,CONFLICT` | Merge conflict |
| `PR #48: DRAFTED,P=5,F=0,W=0,DRAFT(by github-actions)` | The PR just flipped **to** draft this poll — `DRAFTED` is a transition marker prepended to the line (the `DRAFT(by …)` token still shows current state) |
| `PR #48: UNDRAFTED,P=5,F=0,W=0,READY` | The PR just flipped **back to ready-for-review** — `UNDRAFTED` is the transition marker; auto-reviews resume |
| `PR #48: P=5,F=0,W=0,TRUNC` | The head commit has >100 checks; the `P/F/W` counts cover only the first page and may be incomplete. `READY` is suppressed while truncated. Inspect with `gh pr checks <pr>` |
| `PR #48: WARN unreadable after 3 consecutive API errors; still retrying` | The PR couldn't be read for several polls (rate limit / outage). The watcher keeps retrying with exponential backoff — emitted once per error streak, not every poll |
| `PR #48: MERGED — pull latest main and prune local branch feat-x (git checkout main && git pull --prune && git branch -d feat-x)` | PR merged; line carries a copy-pasteable post-merge cleanup suggestion using the PR's real base/head branch names |
| `PR #48: CLOSED` / `PR #48: GONE` | PR finished without merging |
| `ci-watch: all watched PRs reached a terminal state` | Final line, script exits cleanly |

When watching more than one repo, each line is prefixed with `owner/repo#N:` instead of `PR #N:` (e.g. `owner/repoB#4: P=5,F=0,W=0,READY`) so PRs that share a number across repos stay distinct. Single-repo watches keep the familiar `PR #N:` form.

How to react:

- **`READY`** — all checks passed, reviews complete, no conflicts. Tell the user the PR is ready to merge. Ask if they want to merge now. The watcher keeps running — it will report `MERGED` once the merge happens.
- **Any failures** (`F>0`) — surface immediately. The failing check name(s) are already inline in the `FAIL[…]` token, so relay those directly. Run `gh pr checks <pr> -R <owner/repo>` only when you need the full check list or a link to the failing run's logs.
- **`CR` or `U=N`** — point the user at reviewer feedback before merging.
- **`RR=N`** — N reviewers (typically Copilot's auto-review) still owe a verdict. Watcher keeps polling until they post.
- **`BLOCKED`** — GitHub's authoritative merge state is `BLOCKED` but the tracked counts (`F`/`CR`/`U`/`RR`) don't explain why — e.g. a ruleset requiring a Copilot/CODEOWNERS review, a required status check, or a conversation-resolution gate. Run `gh pr view <pr> --json mergeStateStatus,reviewDecision` and inspect the ruleset/branch protection; resolve the gate before merging. The `READY` flag will not appear while the PR is blocked.
- **`DRAFT(by …)`** — the PR was flipped back to draft, pausing auto-reviews. When the actor is `github-actions`, this is almost certainly the `claude-pr-review` reusable's `draft_on_blocking` reacting to blocking review comments — so the work isn't done: read the blocking threads (`gh pr view <pr> --comments`, or the `U=N` count on the same line), fix them, push, then **return the PR to review with `gh pr ready <pr>`** so reviews resume. A human login means someone drafted it deliberately — confirm with the user before marking it ready again. The watcher keeps polling, so it'll report `READY`/`MERGED` once it's back in review and clear.
- **`DRAFTED` / `UNDRAFTED`** — the PR's draft state just flipped this poll. `DRAFTED` = converted to draft (auto-reviews pause; usually `draft_on_blocking` — see the `DRAFT(by …)` token on the same line). `UNDRAFTED` = returned to ready-for-review (reviews resume). These are transition markers, distinct from the steady-state `DRAFT(by …)` token.
- **`TRUNC`** — the head commit has >100 checks, so the `P/F/W` counts are partial and `READY` is withheld. Use `gh pr checks <pr> -R <owner/repo>` for the authoritative list.
- **`WARN unreadable …`** — the PR has been unreadable for several polls (rate limit, network, or a token-scope problem). The watcher keeps retrying with backoff; if it persists, check `gh auth status` and rate limits (`gh api rate_limit`).
- **`CONFLICT`** — offer to rebase against the base branch.
- **`MERGED`** — the PR was merged. Report success. The line includes a brief cleanup suggestion (pull the latest base branch, prune the now-stale local feature branch) with the PR's actual branch names. If you're working in that repo and the local branch exists, offer to run it; otherwise just relay it. The watcher exits once all watched PRs reach this (or `CLOSED`/`GONE`).
- **`CLOSED`** / **`GONE`** — PR was closed without merging or deleted from the API.

If the user changes their mind mid-watch, stop the background task (`TaskStop` in Claude Code).

## Notes

- The script prints one state change per line. Claude Code's Monitor tool batches lines within 200ms into a single notification.
- Poll interval defaults to 30s. Override via `GIT_TOOLING_CI_POLL_SECONDS` env var if the user explicitly wants faster/slower polling (rare — respect GitHub rate limits).
- The script is null-safe for PRs with no checks at all (reports `P=0,F=0,W=0` and only adds `READY` once GitHub confirms `mergeable == MERGEABLE`).
- **Batched fetches:** PRs are queried in aliased GraphQL requests (up to 10 per request), so watching many PRs across many repos costs a handful of API calls per poll rather than one per PR. Partial failures are handled per-PR — one unreadable PR doesn't blank the rest.
- When the token can't read some check-runs (app-authored checks like Copilot's review surface as `null` rollup nodes — common with fine-grained PATs), the script recovers the `P`/`F`/`W` counts **and the `FAIL[…]` names** from the Actions API (workflow run conclusions) for that commit instead of going silent on the PR. The Actions-API fallback paginates, so a commit with many reruns isn't truncated. Other PR-level signals (`U`, `CR`, `RR`, `BLOCKED`, merge state) are unaffected.
- The `FAIL[…]` failing-check names work on both the GraphQL `statusCheckRollup` path and the Actions-API fallback. On the rollup path they're the check/context names; on the fallback path they're the failing workflow names (the only check signal that path can see). Names are part of the emitted line, so a change in *which* checks fail is itself a transition that re-notifies.
- Checks gated on manual approval (`action_required`) and start-up failures are counted as pending/failing rather than ignored, so they can't let a premature `READY` through.
- **Error backoff:** on repeated API errors, the poll interval backs off exponentially (capped at 5 min) and emits a one-time `WARN` per PR after 3 consecutive failures, so a rate-limit or outage is neither hammered nor silently swallowed. A fully-READY PR keeps polling at the normal interval — it's still waiting on a human to merge, not something to ease off watching.
- For a one-shot status snapshot without watching, use `gh pr checks <pr>` or `gh pr view <pr> --json statusCheckRollup`.
