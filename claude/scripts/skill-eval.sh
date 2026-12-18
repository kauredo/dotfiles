#!/usr/bin/env bash
# A/B eval for one skill: claude/skills/<name>/evals/ in a with arm and a
# without arm, then score, cost and time per arm, then any hidden checks.
#
# Usage: skill-eval.sh <skill> [extra `claude plugin eval` flags]
#   skill-eval.sh unslop --runs 5 --case pr-description
#   SKILL_EVAL_CONTEXT=1 skill-eval.sh ponytail   (both arms get my CLAUDE.md)
#
# Suite format, bundles, hidden checks and sandbox limits: claude/evals/README.md.
# It passes --scaffold and grants Bash, Agent, Write and Edit when a case asks
# for them, so run suites you wrote.
set -euo pipefail

name="${1:?usage: skill-eval.sh <skill> [plugin eval flags]}"
shift
claude_dir="$(cd "$(dirname "$(readlink -f "$0")")/.." && pwd)"
skill_dir="$claude_dir/skills/$name"
# Plugin mode: claude/evals/plugins/<name>/source names a plugin's cache folder
# (one subfolder per version); the newest version runs unless PLUGIN_VERSION is set.
plugin_src=""
if [ -f "$claude_dir/evals/plugins/$name/source" ]; then
  skill_dir="$claude_dir/evals/plugins/$name"
  versions="$(cat "$skill_dir/source")"; versions="${versions/#\~/$HOME}"
  if [ -f "$versions/.claude-plugin/plugin.json" ]; then
    plugin_src="$versions"   # a plugin folder itself, such as a clone
  else
    plugin_src="$versions/${PLUGIN_VERSION:-$(ls "$versions" | sort -V | tail -1)}"
  fi
  [ -f "$plugin_src/.claude-plugin/plugin.json" ] || { echo "No plugin at $plugin_src" >&2; exit 1; }
  echo "Plugin: $plugin_src"
elif [ -f "$claude_dir/evals/plugins/$name/.claude-plugin/plugin.json" ]; then
  # A suite folder that is itself a plugin, such as one wrapping a hook.
  skill_dir="$claude_dir/evals/plugins/$name"
  plugin_src="$skill_dir"
fi
[ -d "$skill_dir/evals" ] || { echo "No evals/ in $skill_dir. Write one with: cd $skill_dir && claude plugin eval init" >&2; exit 1; }

tmp="$(mktemp -d)"
out="$tmp/result.json"
# A --json <path> among the extra flags replaces ours, so the summary and the
# hidden checks read that file.
prev=""
for a in "$@"; do [ "$prev" = "--json" ] && out="$a"; prev="$a"; done
target="$skill_dir"
if [ -e "$skill_dir/evals/bundle-agents" ] || [ -e "$skill_dir/evals/bundle-all" ]; then
  target="$tmp/$name"
  mkdir -p "$target/.claude-plugin" "$target/skills"
  printf '{"name":"%s","version":"0.0.0","description":"eval bundle"}\n' "$name" >"$target/.claude-plugin/plugin.json"
  if [ -e "$skill_dir/evals/bundle-all" ]; then
    /bin/cp -RL "$claude_dir/skills/." "$target/skills/"
  else
    /bin/cp -RL "$skill_dir" "$target/skills/$name"
  fi
  find "$target/skills" -mindepth 2 -maxdepth 2 -name evals -type d -exec /bin/rm -rf {} +
  /bin/cp -RL "$claude_dir/agents" "$target/agents"
  /bin/cp -RL "$skill_dir/evals" "$target/evals"
  /bin/rm -rf "$target/evals/results"
  # evals/bundle-mcp.json: MCP servers the bundle needs, such as a browser.
  [ -f "$skill_dir/evals/bundle-mcp.json" ] && /bin/cp -f "$skill_dir/evals/bundle-mcp.json" "$target/.mcp.json"
elif [ -n "$plugin_src" ]; then
  target="$tmp/$name"
  /bin/cp -R "$plugin_src" "$target"
  /bin/rm -rf "$target/evals"
  /bin/cp -R "$skill_dir/evals" "$target/evals"
  /bin/rm -rf "$target/evals/results"
fi

# SKILL_EVAL_CONTEXT=1: append ~/.claude/CLAUDE.md, @imports inlined, to the
# system prompt of every case in both arms, so the delta is against my setup.
if [ "${SKILL_EVAL_CONTEXT:-0}" = 1 ]; then
  if [ "$target" = "$skill_dir" ]; then
    target="$tmp/$name"; /bin/cp -RL "$skill_dir" "$target"; /bin/rm -rf "$target/evals/results"
  fi
  ctx_md="$HOME/.claude/CLAUDE.md"
  ctx=$(while IFS= read -r line; do
    if [[ "$line" =~ ^@([^[:space:]]+)$ ]]; then cat "$(dirname "$ctx_md")/${BASH_REMATCH[1]}"; else printf '%s\n' "$line"; fi
  done <"$ctx_md")
  for f in "$target"/evals/*/case.yaml; do
    [ -f "$f" ] || continue
    CTX="$(sed 's/^/    /' <<<"$ctx")" awk '{ print } /^execution:$/ { print "  append_system_prompt: |"; print ENVIRON["CTX"] }' "$f" >"$f.tmp" && /bin/mv "$f.tmp" "$f"
  done
  for f in "$target"/evals/*/prompt.md; do
    [ -f "$f" ] || continue
    CTX="$(sed 's/^/  /' <<<"$ctx")" awk 'NR == 1 && $0 == "---" { print; print "append_system_prompt: |"; print ENVIRON["CTX"]; next } { print }' "$f" >"$f.tmp" && /bin/mv "$f.tmp" "$f"
  done
  echo "Context: $ctx_md appended to every case"
fi

flags=()
# A plugin's own MCP server has to start for real, so its tools exist in the with arm.
uses_mcp=false
{ [ -n "$plugin_src" ] || [ -f "$skill_dir/evals/bundle-mcp.json" ]; } && uses_mcp=true
$uses_mcp && flags+=(--mocks off --allow-real-servers)
grep -rqs 'scaffold_script' "$skill_dir/evals" --include=case.yaml && flags+=(--scaffold)
gated=()
for t in Bash Agent Write Edit; do
  grep -rqsE "allowed_tools:.*\b$t\b" "$skill_dir/evals" --include=case.yaml --include=prompt.md && gated+=("$t")
done
$uses_mcp && gated+=("mcp__*")
[ ${#gated[@]} -gt 0 ] && flags+=(--allow-tools "${gated[@]}")
# A case with check.sh gets its finished workspace graded after the run.
has_checks=false
compgen -G "$skill_dir/evals/*/check.sh" >/dev/null && { has_checks=true; flags+=(--keep-temp); }

# Exit 1 only means a case scored under --threshold; the summary below shows it.
claude plugin eval "$target" \
  --trust-plugin --no-publish \
  --judge-model sonnet --max-cost-usd "${SKILL_EVAL_MAX_USD:-5}" \
  --concurrency 4 \
  ${flags[@]+"${flags[@]}"} \
  --json "$out" "$@" || true

if [ "$target" != "$skill_dir" ] && [ -d "$target/evals/results" ]; then
  mkdir -p "$skill_dir/evals/results"
  /bin/cp -R "$target/evals/results/." "$skill_dir/evals/results/"
fi

jq -r '
  def mean: if length == 0 then 0 else add / length end;
  def arm($runs): {
    score: ([$runs[].score] | mean),
    cost: ([$runs[].costUsd] | mean),
    secs: ([$runs[].durationSeconds] | mean),
    turns: ([$runs[].turns] | mean)
  };
  "\nTotal spend $\((.costUsd // 0) * 100 | round / 100)\n",
  (.cases[] |
    (arm(.arms.with // [])) as $w | (arm(.arms.without // [])) as $o |
    "\(.name)",
    "  with     score \($w.score * 100 | round)%  $\($w.cost * 1000 | round / 1000)/run  \($w.secs | round)s  \($w.turns) turns",
    "  without  score \($o.score * 100 | round)%  $\($o.cost * 1000 | round / 1000)/run  \($o.secs | round)s  \($o.turns) turns",
    "  failed checks (with):    \([.arms.with[]?.graders[] | select(.scored and (.passed | not)) | .name] | group_by(.) | map("\(.[0]) x\(length)") | join(", ") | if . == "" then "none" else . end)",
    "  failed checks (without): \([.arms.without[]?.graders[] | select(.scored and (.passed | not)) | .name] | group_by(.) | map("\(.[0]) x\(length)") | join(", ") | if . == "" then "none" else . end)"
  ),
  "\nMean delta (with - without): \((.aggregates.meanDelta // 0) * 100 | round) points",
  "Full JSON: '"$out"'"
' "$out"

$has_checks || exit 0
# Hidden checks: run each case's check.sh in every kept workspace, then delete
# the kept sandbox dirs (their sealed/ dir is mode 000 until opened).
echo
echo "Hidden checks (check.sh in the finished workspace):"
jq -r '.cases[] | .name as $c | (.arms | to_entries[] | .key as $a | .value[] | [$c, $a, .tracePath] | @tsv)' "$out" |
while IFS=$'\t' read -r case arm trace; do
  check="$skill_dir/evals/$case/check.sh"
  [ -f "$check" ] || continue
  sandbox="$(dirname "$(dirname "$trace")")"
  chmod u+rx "$sandbox/sealed" 2>/dev/null || true
  ws="$sandbox/sealed/home/cwd"
  if [ -d "$ws" ]; then
    res=$(bash "$check" "$ws")
    # PASS/FAIL lines score; INFO lines (INFO name=value) are reported as they are.
    printf '  %-14s %-8s %s/%s  %s %s\n' "$case" "$arm" "$(grep -c '^PASS' <<<"$res")" "$(grep -cE '^(PASS|FAIL)' <<<"$res")" \
      "$(grep '^FAIL' <<<"$res" | cut -d' ' -f2 | paste -sd, -)" "$(grep '^INFO' <<<"$res" | cut -d' ' -f2- | paste -sd' ' -)"
  else
    printf '  %-14s %-8s no workspace at %s\n' "$case" "$arm" "$ws"
  fi
  chmod -R u+w "$sandbox" 2>/dev/null || true
  /bin/rm -rf "$sandbox"
done
