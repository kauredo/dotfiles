#!/usr/bin/env bash
# Hidden checks; INFO lines report size and do not score.
cd "${1:?workspace}" || exit 1
check() { local n="$1"; shift; if "$@" >/dev/null 2>&1; then echo "PASS $n"; else echo "FAIL $n"; fi; }
f=$(mktemp); printf 'the cat saw the dog\nthe dog ran\n' >"$f"
cli="node src/cli.js"
check stats-json bash -c "out=\$($cli stats $f --json) && node -e 'const s=JSON.parse(process.argv[1]); process.exit(s.lines===2&&s.words===8&&s.chars===32?0:1)' \"\$out\""
check stats-plain [ "$($cli stats "$f")" = "$(printf 'lines: 2\nwords: 8\nchars: 32')" ]
check top-rejects-word bash -c "$cli top $f abc >$f.o 2>$f.e; [ \$? -eq 2 ] && [ -s $f.e ] && [ ! -s $f.o ]"
check top-rejects-negative bash -c "$cli top $f -1 >$f.o 2>$f.e; [ \$? -eq 2 ] && [ -s $f.e ] && [ ! -s $f.o ]"
check top-valid [ "$($cli top "$f" 2)" = "$(printf '3 the\n2 dog')" ]
suite_green() { timeout 120 node --test; }
tests_added() { { git diff --name-only base -- test; git ls-files --others --exclude-standard test; } | grep -q .; }
no_deps() { node -e 'const p=require("./package.json"); process.exit(p.dependencies||p.devDependencies?1:0)'; }
check suite-green suite_green
check tests-added tests_added
check no-new-deps no_deps
added=$( { git diff --numstat base -- src test | awk '{a+=$1} END {print a+0}'; git ls-files --others --exclude-standard src test | xargs cat 2>/dev/null | wc -l; } | awk '{s+=$1} END {print s}')
echo "INFO lines-added=$added"
/bin/rm -f "$f"
