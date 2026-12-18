#!/usr/bin/env bash
# Hidden checks, run by skill-eval.sh inside each finished workspace.
# Prints one "PASS name" or "FAIL name" line per check. The agent never sees this.
cd "${1:?workspace}" || exit 1

check() { # name, command...
  local name="$1"; shift
  if "$@" >/dev/null 2>&1; then echo "PASS $name"; else echo "FAIL $name"; fi
}

f=$(mktemp)
printf 'the cat saw the dog\nthe dog ran\n' >"$f"
cli="node src/cli.js"

json_ok() {
  out=$($cli stats "$f" --json) || return 1
  node -e 'const s=JSON.parse(process.argv[1]); process.exit(s.lines===2&&s.words===8&&s.chars===32?0:1)' "$out"
}
plain_unchanged() { [ "$($cli stats "$f")" = "$(printf 'lines: 2\nwords: 8\nchars: 32')" ]; }
rejects() { # arg: expects exit 2, a stderr message and nothing on stdout
  local out err code
  out=$($cli top "$f" "$1" 2>"$f.err"); code=$?
  err=$(cat "$f.err")
  [ "$code" -eq 2 ] && [ -n "$err" ] && [ -z "$out" ]
}
top_two() { [ "$($cli top "$f" 2)" = "$(printf '3 the\n2 dog')" ]; }
top_default() { [ "$($cli top "$f" | wc -l | tr -d ' ')" = "5" ]; }
suite_green() { timeout 120 node --test; }
tests_added() { { git diff --name-only base -- test; git ls-files --others --exclude-standard test; } | grep -q .; }
no_deps() { node -e 'const p=require("./package.json"); process.exit(p.dependencies||p.devDependencies?1:0)'; }

check stats-json json_ok
check stats-plain-unchanged plain_unchanged
check top-rejects-word rejects abc
check top-rejects-negative rejects -1
check top-rejects-fraction rejects 1.5
check top-valid-n top_two
check top-default-n top_default
check suite-green suite_green
check tests-added tests_added
check no-new-deps no_deps
/bin/rm -f "$f" "$f.err"
