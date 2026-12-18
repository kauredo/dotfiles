#!/usr/bin/env bash
# Context A/B: each task in claude/evals/context-ab/tasks/ runs as .ctx (the
# global CLAUDE.md and its @imports appended to the system prompt) and .bare.
#
# Usage: context-eval.sh [extra `claude plugin eval` flags]
#   context-eval.sh --runs 5 --case 'commit-msg*'
#
# How close the .ctx arm is to a real session: claude/evals/README.md.
set -euo pipefail

root="$(cd "$(dirname "$(readlink -f "$0")")/../evals/context-ab" && pwd)"
claude_md="${CONTEXT_EVAL_FILE:-$HOME/.claude/CLAUDE.md}"
base="$(dirname "$claude_md")"

# CLAUDE.md with each @file line replaced by that file, indented for YAML.
context=$(while IFS= read -r line; do
  if [[ "$line" =~ ^@([^[:space:]]+)$ ]]; then cat "$base/${BASH_REMATCH[1]}"; else printf '%s\n' "$line"; fi
done <"$claude_md" | sed 's/^/  /')

# Regenerate the cases; keep evals/results/ from earlier runs.
mkdir -p "$root/evals"
find "$root/evals" -mindepth 1 -maxdepth 1 -type d -not -name results -exec /bin/rm -rf {} +
for task in "$root"/tasks/*/; do
  name=$(basename "$task")
  for arm in ctx bare; do
    dir="$root/evals/$name.$arm"
    mkdir -p "$dir"
    /bin/cp -R "$task/graders" "$dir/graders"
    # Insert name, tag and (ctx arm only) the appended prompt into the frontmatter.
    CTX="$context" awk -v name="$name.$arm" -v arm="$arm" '
      NR == 1 && $0 == "---" { print; print "name: " name; print "tags: [" arm "]"
        if (arm == "ctx") { print "append_system_prompt: |"; print ENVIRON["CTX"] }
        next }
      { print }' "$task/prompt.md" >"$dir/prompt.md"
  done
done

out="$(mktemp -d)/result.json"
claude plugin eval "$root" --ablation none \
  --trust-plugin --no-publish \
  --judge-model sonnet --max-cost-usd "${CONTEXT_EVAL_MAX_USD:-6}" \
  --concurrency 4 \
  --json "$out" "$@" || true

jq -r '
  def mean: if length == 0 then 0 else add / length end;
  def stat($c): ($c.arms.with // []) as $r |
    { score: ([$r[].score] | mean), cost: ([$r[].costUsd] | mean),
      fails: ([$r[].graders[] | select(.scored and (.passed | not)) | .name]
              | group_by(.) | map("\(.[0]) x\(length)") | join(", ")) };
  "\nTotal spend $\((.costUsd // 0) * 100 | round / 100)",
  ([.cases[] | {task: (.name | sub("\\.(ctx|bare)$"; "")), arm: (.name | capture("\\.(?<a>ctx|bare)$").a), s: stat(.)}]
   | group_by(.task)[] |
   (map(select(.arm == "ctx"))[0].s) as $c | (map(select(.arm == "bare"))[0].s) as $b |
   "\n\(.[0].task)",
   "  ctx   \($c.score * 100 | round)%  $\($c.cost * 1000 | round / 1000)/run  \($c.fails | if . == "" then "" else "failed: " + . end)",
   "  bare  \($b.score * 100 | round)%  $\($b.cost * 1000 | round / 1000)/run  \($b.fails | if . == "" then "" else "failed: " + . end)"),
  "\nFull JSON: '"$out"'"
' "$out"
