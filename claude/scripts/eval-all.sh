#!/usr/bin/env bash
# Runs every skill suite (claude/skills/*/evals) and the context A/B, one after
# another, and saves each summary to claude/evals/runs/<date>/<name>.txt.
# Compare the summaries with the baseline in claude/evals/RESULTS.md.
#
# Usage: eval-all.sh [name ...]   (default: every skill and plugin with an evals/ folder)
# Costs roughly $50 to $60 for everything (code-review alone about $14); EVAL_ALL_MAX_USD caps each suite.
set -uo pipefail

claude_dir="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
out="$claude_dir/evals/runs/$(date +%Y-%m-%d)"
mkdir -p "$out"

skills=("$@")
if [ ${#skills[@]} -eq 0 ]; then
  for d in "$claude_dir"/skills/*/evals "$claude_dir"/evals/plugins/*/evals; do
    skills+=("$(basename "$(dirname "$d")")")
  done
fi

for s in "${skills[@]}"; do
  echo "== $s"
  SKILL_EVAL_MAX_USD="${EVAL_ALL_MAX_USD:-15}" "$claude_dir/scripts/skill-eval.sh" "$s" 2>&1 \
    | grep -v '^Note:\|^Ablation:' | tee "$out/$s.txt" | grep -E 'Mean delta|Total spend'
done

if [ $# -eq 0 ]; then
  echo "== context"
  CONTEXT_EVAL_MAX_USD="${EVAL_ALL_MAX_USD:-15}" "$claude_dir/scripts/context-eval.sh" 2>&1 \
    | tee "$out/context.txt" | grep -E 'Total spend'
fi

echo "Summaries: $out"
