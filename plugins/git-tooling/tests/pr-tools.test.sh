#!/usr/bin/env bash
# Tests for ci-watch.py --wait and gh-resolve-threads, against a fake `gh`.
#
# --wait is what a coding agent without a background monitor relies on: it must
# return at the first line that needs attention, and never outlive its time cap.
#
# Run: bash plugins/git-tooling/tests/pr-tools.test.sh

set -uo pipefail

PLUGIN="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SANDBOX="$(mktemp -d)"
trap 'rm -rf "$SANDBOX"' EXIT
mkdir -p "$SANDBOX/bin"
cat >"$SANDBOX/bin/gh" <<'FAKE'
#!/usr/bin/env bash
# Prints a warning on stderr even on success, as the real gh can.
echo "gh: a warning" >&2
[ "$1" = auth ] || cat "$GH_RESPONSE"
FAKE
chmod +x "$SANDBOX/bin/gh"
export PATH="$SANDBOX/bin:$PATH" GH_RESPONSE="$SANDBOX/response.json"

pass=0
fail=0

# expect <name> <exit code> <output pattern> <command...>
expect() {
  local name="$1" want_rc="$2" want_out="$3" out rc
  shift 3
  out="$("$@" 2>&1)"; rc=$?
  if [ "$rc" -eq "$want_rc" ] && grep -qE -- "$want_out" <<<"$out"; then
    pass=$((pass + 1)); printf '  ok   %s\n' "$name"
  else
    fail=$((fail + 1)); printf '  FAIL %s\n     want: exit %s, /%s/\n      got: exit %s, %s\n' \
      "$name" "$want_rc" "$want_out" "$rc" "$out"
  fi
}

# pr_response <state> <check conclusion, or "" while it runs>
pr_response() {
  jq -n --arg state "$1" --arg c "$2" '{data: {r0: {pullRequest: {
    state: $state, isDraft: false, mergeable: "MERGEABLE", mergeStateStatus: "BLOCKED",
    headRefName: "feat", baseRefName: "main",
    timelineItems: {nodes: []}, reviewRequests: {totalCount: 0},
    reviewThreads: {nodes: []}, latestReviews: {nodes: []},
    commits: {nodes: [{commit: {oid: "abc", statusCheckRollup: {contexts: {
      pageInfo: {hasNextPage: false},
      nodes: [{name: "build", status: (if $c == "" then "IN_PROGRESS" else "COMPLETED" end),
               conclusion: (if $c == "" then null else $c end)}]}}}}]}
  }}}}' >"$GH_RESPONSE"
}

ci_watch() { python3 "$PLUGIN/skills/ci-watch/scripts/ci-watch.py" "$@"; }

echo "ci-watch.py --wait"
pr_response OPEN ""
expect "pending checks run into the time cap" 124 'nothing needed attention in 1s' ci_watch --wait 1 'o/r#1'
pr_response OPEN FAILURE
expect "a failed check ends the wait" 0 'FAIL\[build\]' ci_watch --wait 60 'o/r#1'
expect "--until replaces the default pattern" 124 'nothing needed attention' ci_watch --wait 1 --until MERGED 'o/r#1'
pr_response MERGED SUCCESS
expect "a merged PR ends the watch" 0 'all watched PRs reached a terminal state' ci_watch --wait 60 'o/r#1'
expect "--wait needs a number" 1 'needs a number of seconds' ci_watch --wait soon 'o/r#1'
expect "--until needs --wait" 1 'until needs --wait' ci_watch --until MERGED 'o/r#1'

echo "gh-resolve-threads"
threads="$PLUGIN/bin/gh-resolve-threads"
jq -n '{data: {repository: {pullRequest: {reviewThreads: {
  pageInfo: {hasNextPage: false, endCursor: null},
  nodes: [{id: "T1", isResolved: false, comments: {nodes: [{path: "a.go", line: 3, body: "fix"}]}}]}}}}}' >"$GH_RESPONSE"
expect "a warning on stderr doesn't break listing" 0 'T1 \| a.go:3 \| fix' "$threads" 1 --repo o/r
expect "--resolve without ids is an error" 1 'requires at least one thread id' "$threads" 1 --repo o/r --resolve

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
