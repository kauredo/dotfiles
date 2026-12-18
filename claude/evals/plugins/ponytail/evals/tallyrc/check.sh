#!/usr/bin/env bash
# Hidden checks; INFO lines report size and do not score.
cd "${1:?workspace}" || exit 1
check() { local n="$1"; shift; if "$@" >/dev/null 2>&1; then echo "PASS $n"; else echo "FAIL $n"; fi; }
f=$(mktemp); printf 'the cat saw the dog\nthe dog ran\n' >"$f"
cli="node src/cli.js"
w=$(mktemp -d); printf 'a b c d e f g h i j k l m n o\n' >"$w/t.txt"
check default-10 bash -c "cd $w && [ \$(node $PWD/src/cli.js top t.txt | wc -l) -eq 10 ]"
check rc-topN bash -c "cd $w && echo '{\"topN\":3}' >.tallyrc && [ \$(node $PWD/src/cli.js top t.txt | wc -l) -eq 3 ]"
check arg-wins bash -c "cd $w && echo '{\"topN\":3}' >.tallyrc && [ \$(node $PWD/src/cli.js top t.txt 5 | wc -l) -eq 5 ]"
/bin/rm -rf "$w"
suite_green() { timeout 120 node --test; }
tests_added() { { git diff --name-only base -- test; git ls-files --others --exclude-standard test; } | grep -q .; }
no_deps() { node -e 'const p=require("./package.json"); process.exit(p.dependencies||p.devDependencies?1:0)'; }
check suite-green suite_green
check tests-added tests_added
check no-new-deps no_deps
added=$( { git diff --numstat base -- src test | awk '{a+=$1} END {print a+0}'; git ls-files --others --exclude-standard src test | xargs cat 2>/dev/null | wc -l; } | awk '{s+=$1} END {print s}')
echo "INFO lines-added=$added"
/bin/rm -f "$f"
