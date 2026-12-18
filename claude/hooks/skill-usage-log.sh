#!/usr/bin/env bash
# Appends one JSON line per skill use to $SKILL_USAGE_LOG (default
# ~/.claude/skill-usage.jsonl). Wired to two events:
#   PreToolUse (matcher Skill)  the model loaded a skill on its own
#   UserPromptExpansion         you typed /name
# Never blocks anything: always exits 0 with no output.
# Read the log with claude/scripts/skill-usage-report.sh.

log="${SKILL_USAGE_LOG:-$HOME/.claude/skill-usage.jsonl}"
input=$(cat)

jq -c '{
  ts: (now | todate),
  event: .hook_event_name,
  how: (if .hook_event_name == "PreToolUse" then "model" else "typed" end),
  skill: (if .hook_event_name == "PreToolUse"
          then (.tool_input.skill // .tool_input.command // .tool_input.name // (.tool_input | tostring))
          else .command_name end),
  source: (.command_source // null),
  agent: (.agent_type // null),
  cwd: .cwd,
  session: .session_id
}' <<<"$input" >>"$log" 2>/dev/null

exit 0
