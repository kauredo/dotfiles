#!/usr/bin/env bash
# Runs the real rtk hook and appends what it did to .rtk-hook.log in the
# workspace, so a grader can confirm the rewrite happened.
input=$(cat)
out=$(printf '%s' "$input" | /Users/kauredo/code/dotfiles/claude/hooks/rtk-rewrite.sh 2>>.rtk-hook.log)
code=$?
printf 'in=%s\nout=%s\ncode=%s\n' "$(printf '%s' "$input" | jq -c '.tool_input.command' 2>/dev/null)" "$out" "$code" >>.rtk-hook.log
printf '%s' "$out"
exit "$code"
