#!/usr/bin/env bash
# Summarise the log that hooks/skill-usage-log.sh writes.
# Usage: skill-usage-report.sh [days]   (default: all of the log)
# Prints uses per skill split into typed (/name) and model (loaded on its own),
# then the skills in claude/skills that never appear in the window.
set -euo pipefail

log="${SKILL_USAGE_LOG:-$HOME/.claude/skill-usage.jsonl}"
skills_dir="$(cd "$(dirname "$0")/../skills" && pwd)"
days="${1:-}"

[ -s "$log" ] || { echo "No log yet at $log"; exit 0; }

since=0
[ -n "$days" ] && since=$(( $(date +%s) - days * 86400 ))

first=$(head -1 "$log" | jq -r .ts)
echo "Log starts $first${days:+, showing last $days days}"
echo

used=$(jq -r --argjson since "$since" \
  'select((.ts | fromdate) >= $since) | [(.skill | sub("^[^:]+:"; "")), .how] | @tsv' "$log")

printf '%-28s %6s %6s %6s\n' skill total typed model
echo "$used" | awk -F'\t' 'NF==2 { t[$1]++; c[$1,$2]++ }
  END { for (s in t) printf "%-28s %6d %6d %6d\n", s, t[s], c[s,"typed"], c[s,"model"] }' \
  | sort -k2 -nr

echo
echo "Never used in this window:"
for d in "$skills_dir"/*/; do
  name=$(basename "$d")
  echo "$used" | cut -f1 | grep -qx "$name" || echo "  $name"
done
