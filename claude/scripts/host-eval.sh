#!/usr/bin/env bash
# With/without eval on this machine, outside plugin eval's sandbox, for skills
# that need what the sandbox blocks (a real browser). Each run gets a fresh
# temp copy of the case's fixture and my real setup: skills, MCP servers,
# hooks, CLAUDE.md. The with arm types the skill; the without arm sends the
# same request with --disable-slash-commands, so no skill loads. Both are graded
# by the case's check.sh.
#
# Usage: host-eval.sh <skill> <case> [runs]
# The case folder holds scaffold.sh, check.sh and host-prompt.txt (the request,
# without the slash command). HOST_EVAL_MAX_USD caps each run (default 8).
set -uo pipefail

skill="${1:?usage: host-eval.sh <skill> <case> [runs]}"
case="${2:?usage: host-eval.sh <skill> <case> [runs]}"
runs="${3:-1}"
claude_dir="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
dir="$claude_dir/skills/$skill/evals/$case"
for f in scaffold.sh check.sh host-prompt.txt; do
  [ -f "$dir/$f" ] || { echo "Missing $dir/$f" >&2; exit 1; }
done
request="$(cat "$dir/host-prompt.txt")"
root="$(mktemp -d)"
echo "Workspaces under $root"

run_arm() { # arm, n
  local ws="$root/$1-$2"
  mkdir -p "$ws"
  (cd "$ws" && bash "$dir/scaffold.sh") || { echo "scaffold failed for $ws" >&2; return; }
  local prompt="$request" extra=()
  if [ "$1" = with ]; then prompt="/$skill $request"; else extra=(--disable-slash-commands); fi
  local json
  json=$(cd "$ws" && SKILL_USAGE_LOG=/dev/null claude -p ${extra[@]+"${extra[@]}"} \
    --permission-mode bypassPermissions --no-session-persistence \
    --max-budget-usd "${HOST_EVAL_MAX_USD:-8}" --output-format json -- "$prompt" 2>/dev/null)
  local res
  res=$(bash "$dir/check.sh" "$ws")
  printf '  %-8s run %s  %s/%s  $%s  %s turns  %ss  %s\n' "$1" "$2" \
    "$(grep -c '^PASS' <<<"$res")" "$(grep -c . <<<"$res")" \
    "$(jq -r '.total_cost_usd // 0 | . * 100 | round / 100' <<<"$json")" \
    "$(jq -r '.num_turns // "?"' <<<"$json")" \
    "$(jq -r '(.duration_ms // 0) / 1000 | round' <<<"$json")" \
    "$(grep '^FAIL' <<<"$res" | cut -d' ' -f2 | paste -sd, -)"
  jq -r '.result // ""' <<<"$json" >"$ws.final.txt"
}

echo "$skill / $case"
for n in $(seq 1 "$runs"); do run_arm with "$n"; run_arm without "$n"; done
echo "Final messages: $root/*.final.txt"
