#!/usr/bin/env bash
# Regression tests for backfill.sh --remote.
#
# Hermetic: a throwaway HOME, a local mirror in a temp dir, and `command` targets
# that append to a file, so nothing here touches the network or a real archive.
#
# The headline case is the connection flood this was fixed for: every run used to
# push every session ever archived, so a 3-minute timer over ~1,300 sessions
# opened hundreds of thousands of SSH logins a day against the target.
#
# Run: bash plugins/session-archiver/tests/backfill-remote.test.sh

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKFILL="${SCRIPT_DIR}/../scripts/backfill.sh"

if ! command -v jq >/dev/null 2>&1; then
  echo "SKIP: jq not installed"
  exit 0
fi

SANDBOX="$(mktemp -d)"
trap 'rm -rf "$SANDBOX"' EXIT

# Drop anything from the caller's environment that would point at real data.
unset CLAUDE_CONFIG_DIR CLAUDE_PLUGIN_DATA SESSION_ARCHIVER_ENABLED SESSION_ARCHIVER_MODE
export HOME="$SANDBOX/home"
export SESSION_ARCHIVER_DATA="$SANDBOX/data"
export SESSION_ARCHIVER_CONFIG="$SANDBOX/config.json"
export SESSION_ARCHIVER_HOST="testhost"
export PUSHES="$SANDBOX/pushes"
PROJECTS="$SANDBOX/projects"
mkdir -p "$HOME" "$PROJECTS/proj"

pass=0
fail=0

# write_config <mode> <target-name>... — each target logs "<name> <session>",
# and fails while $SANDBOX/fail-<name> exists.
write_config() {
  local mode="$1" t targets="[]"
  shift
  for t in "$@"; do
    targets="$(jq -c --arg n "$t" --arg f "$SANDBOX/fail-$t" \
      '. + [{name:$n, type:"command", enabled:true,
             run:("[ ! -e \($f) ] && echo \($n) {session} >> \"$PUSHES\"")}]' <<<"$targets")"
  done
  jq -n --arg m "$SANDBOX/mirror" --arg mode "$mode" --argjson t "$targets" \
    '{enabled:true, local_mirror:$m, sync_mode:$mode, targets:$t}' > "$SESSION_ARCHIVER_CONFIG"
}

# expect <description> <expected pushes, sorted, comma-separated> [backfill args]
expect() {
  local desc="$1" want="$2" got out
  shift 2
  : > "$PUSHES"
  if ! out="$(bash "$BACKFILL" --projects-dir "$PROJECTS" "$@" 2>&1)"; then
    fail=$((fail + 1)); echo "FAIL: $desc — backfill exited non-zero"; echo "$out"; return
  fi
  got="$(sort "$PUSHES" | paste -sd, -)"
  if [ "$got" = "$want" ]; then
    pass=$((pass + 1)); echo "ok: $desc"
  else
    fail=$((fail + 1)); echo "FAIL: $desc"; echo "  want: [$want]"; echo "  got:  [$got]"
  fi
}

echo one > "$PROJECTS/proj/s1.jsonl"
echo two > "$PROJECTS/proj/s2.jsonl"

write_config inline a
expect "without --remote nothing is pushed" ""
expect "sessions mirrored earlier are pushed on the first --remote run" "a s1,a s2" --remote
expect "unchanged sessions are not pushed again" "" --remote

echo more >> "$PROJECTS/proj/s1.jsonl"
expect "a changed session is pushed, others are not" "a s1" --remote
expect "and only once" "" --remote

echo more >> "$PROJECTS/proj/s2.jsonl"
touch "$SANDBOX/fail-a"
expect "a failing target records nothing" "" --remote
rm "$SANDBOX/fail-a"
expect "a failed push is retried" "a s2" --remote
expect "and stops once it succeeds" "" --remote

write_config inline a b
touch "$SANDBOX/fail-b"
expect "a new target re-offers every session" "a s1,a s2" --remote
rm "$SANDBOX/fail-b"
expect "one failing target of two keeps the session pending" "a s1,a s2,b s1,b s2" --remote
expect "and both settle" "" --remote

expect "--force-remote --dry-run pushes nothing" "" --force-remote --dry-run
expect "--force-remote pushes everything again" "a s1,a s2,b s1,b s2" --force-remote
expect "and the next --remote run is quiet" "" --remote

# The hook's own push counts: backfill must not repeat it. "blocking" runs the
# hook's push in the foreground, so there is nothing to wait for.
write_config blocking a b
echo more >> "$PROJECTS/proj/s1.jsonl"
: > "$PUSHES"
jq -nc --arg t "$PROJECTS/proj/s1.jsonl" '{transcript_path:$t, hook_event_name:"SessionEnd"}' \
  | bash "$SCRIPT_DIR/../hooks/archive.sh"
if [ "$(sort "$PUSHES" | paste -sd, -)" = "a s1,b s1" ]; then
  pass=$((pass + 1)); echo "ok: the hook pushes a changed session"
else
  fail=$((fail + 1)); echo "FAIL: the hook pushes a changed session"
fi
expect "backfill does not repeat the hook's push" "" --remote

# A target that reads stdin (as ssh does) must not eat the rest of the list.
write_config inline a b
jq '.targets[0].run = "cat >/dev/null; " + .targets[0].run' "$SESSION_ARCHIVER_CONFIG" > "$SANDBOX/c" \
  && mv "$SANDBOX/c" "$SESSION_ARCHIVER_CONFIG"
expect "a target that reads stdin doesn't hide the next one" "a s1,a s2,b s1,b s2" --remote

# A session whose state can't be recorded would be re-pushed forever: fail instead.
# (A directory in the state file's place blocks the write even when run as root.)
mkdir "$SESSION_ARCHIVER_DATA/state/s3"
echo three > "$PROJECTS/proj/s3.jsonl"
: > "$PUSHES"
if ! bash "$BACKFILL" --projects-dir "$PROJECTS" --remote >/dev/null 2>&1 && [ ! -s "$PUSHES" ]; then
  pass=$((pass + 1)); echo "ok: an unwritable state file fails the run and pushes nothing"
else
  fail=$((fail + 1)); echo "FAIL: an unwritable state file fails the run and pushes nothing"
fi
rmdir "$SESSION_ARCHIVER_DATA/state/s3"
expect "and the session is pushed once state is writable" "a s3,b s3" --remote

# The periodic re-check repairs a remote copy that went missing. Uses a real
# rsync target (a local path), since the repair itself is the point.
if command -v rsync >/dev/null 2>&1; then
  REMOTE="$SANDBOX/remote"
  set_recheck() {
    jq -n --arg m "$SANDBOX/mirror" --arg d "$REMOTE/{session}" --argjson h "$1" \
      '{enabled:true, local_mirror:$m, sync_mode:"inline", recheck_hours:$h,
        targets:[{name:"r", type:"rsync", enabled:true, dest:$d}]}
       | if $h == null then del(.recheck_hours) else . end' > "$SESSION_ARCHIVER_CONFIG"
  }
  # check <description> <missing|restored> — run backfill, then look for s1
  check() {
    local got=missing
    bash "$BACKFILL" --projects-dir "$PROJECTS" --remote >/dev/null 2>&1
    cmp -s "$PROJECTS/proj/s1.jsonl" "$REMOTE/s1/s1.jsonl" && got=restored
    if [ "$got" = "$2" ]; then pass=$((pass + 1)); echo "ok: $1"
    else fail=$((fail + 1)); echo "FAIL: $1 (s1 is $got)"; fi
  }
  age_marker() { touch -t 200001010000 "$SESSION_ARCHIVER_DATA/state/synced/s1"; }

  set_recheck null
  check "rsync target gets the session" restored
  rm -r "$REMOTE/s1"
  check "a lost remote copy waits for the re-check" missing
  age_marker
  check "the re-check (on by default) restores it" restored
  rm -r "$REMOTE/s1"
  check "and renews the marker, so the next run is quiet" missing
  set_recheck 0
  age_marker
  check "recheck_hours 0 turns it off" missing
  set_recheck '"soon"'
  check "an invalid recheck_hours falls back to the default" restored
fi

# A long run must keep its lock fresh, or another run reclaims it as stale. The
# target ages the lock after each push, and only logs if it found it fresh.
LOCK="$SESSION_ARCHIVER_DATA/locks/backfill.lock"
touch -t 200101010000 "$SANDBOX/ref"
write_config inline a
jq --arg l "$LOCK" --arg r "$SANDBOX/ref" \
  '.targets[0].run = "[ -z \"$(find \($l) -prune -newer \($r))\" ] || " + (.targets[0].run | sub("^.*&& "; "")) + "; touch -t 200001010000 \($l)"' \
  "$SESSION_ARCHIVER_CONFIG" > "$SANDBOX/c" && mv "$SANDBOX/c" "$SESSION_ARCHIVER_CONFIG"
expect "the lock is refreshed for every session" "a s1,a s2,a s3" --force-remote

write_config local-only a
expect "local-only never pushes" "" --force-remote

echo "passed=$pass failed=$fail"
[ "$fail" -eq 0 ]
