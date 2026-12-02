#!/usr/bin/env bash
# Hermetic test for scripts/subagent-skills-reminder.sh
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
script="$here/../scripts/subagent-skills-reminder.sh"
fail=0

check() { # name expected-substring-or-EMPTY input
  local out
  out=$(printf '%s' "$3" | bash "$script")
  if [ "$2" = EMPTY ]; then
    if [ -z "$out" ]; then echo "ok   $1"; else echo "FAIL $1: expected no output, got: $out"; fail=1; fi
  else
    case "$out" in *"$2"*) echo "ok   $1" ;; *) echo "FAIL $1: missing '$2' in: $out"; fail=1 ;; esac
  fi
}

for t in general-purpose Explore Plan fork claude; do
  check "injects for $t" 'Skills to load:' "{\"hook_event_name\":\"SubagentStart\",\"agent_id\":\"a1\",\"agent_type\":\"$t\"}"
done
check "states the none/missing contract" 'or is missing, check the available skills' '{"agent_type":"general-purpose"}'
check "event name set" '"hookEventName": "SubagentStart"' '{"agent_type":"Explore"}'
check "skips plugin agent" EMPTY '{"agent_type":"go-quality:go-developer"}'
check "skips custom agent" EMPTY '{"agent_type":"security-reviewer"}'
check "skips missing type" EMPTY '{}'
check "skips bad json" EMPTY 'not json'

out=$(printf '%s' '{"agent_type":"fork"}' | bash "$script" | jq -e '.hookSpecificOutput.additionalContext' >/dev/null && echo valid)
if [ "$out" = valid ]; then echo "ok   output is valid JSON"; else echo "FAIL output is not valid JSON"; fail=1; fi

exit $fail
