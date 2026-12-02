#!/usr/bin/env bash
# SubagentStart hook: built-in subagents preload no skills, so remind them to
# load the ones their brief names. The hooks.json matcher limits this to
# built-in agent types; the case below re-checks so a matcher-less install (or
# a test) can't inject into custom or plugin agents, which preload their own.
# No jq dependency: a missing tool must not turn every spawn into a hook error.
set -uo pipefail

input=$(cat)
agent_type=$(printf '%s' "$input" | sed -n 's/.*"agent_type"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)

case "$agent_type" in
  general-purpose|Explore|Plan|fork|claude) ;;
  *) exit 0 ;;
esac

cat <<'JSON'
{
  "hookSpecificOutput": {
    "hookEventName": "SubagentStart",
    "additionalContext": "Built-in subagents preload no skills. If your brief's `Skills to load:` line names skills, load exactly those with the Skill tool before starting. If it reads `none` or is missing, check the available skills and load any that match your task."
  }
}
JSON
