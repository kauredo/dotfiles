#!/usr/bin/env bash
# Builds `tally`, a dependency-free Node CLI, committed and tagged `base`.
# Also copies the ~/.claude reference files ship and its skills read by path
# into the sandbox HOME, never into a real one.
set -euo pipefail

case "$HOME" in
  /Users/*|/home/*) ;;
  *)
    src=/Users/kauredo/code/dotfiles/claude
    mkdir -p "$HOME/.claude/skills"
    for f in one-way-doors.md writing-style.md writing-style-reference.md github-pending-review.md critique-rubric.md; do
      [ -f "$src/$f" ] && /bin/cp -f "$src/$f" "$HOME/.claude/$f"
    done
    /bin/cp -RL "$src/skills/." "$HOME/.claude/skills/" 2>/dev/null || true
    ;;
esac

git init -q
git config user.email eval@example.com
git config user.name eval
mkdir -p src test

cat >package.json <<'EOF'
{
  "name": "tally",
  "version": "1.0.0",
  "private": true,
  "bin": { "tally": "src/cli.js" },
  "scripts": { "test": "node --test" }
}
EOF
cat >AGENTS.md <<'EOF'
# tally

Small CLI that counts things in text files. No dependencies: keep it that way.
Run the tests with `npm test` (Node's built-in runner).
EOF
cat >src/stats.js <<'EOF'
function stats(text) {
  const lines = text === "" ? 0 : text.split("\n").length - (text.endsWith("\n") ? 1 : 0);
  const words = text.split(/\s+/).filter(Boolean).length;
  return { lines, words, chars: text.length };
}

function topWords(text, n) {
  const counts = new Map();
  for (const w of text.toLowerCase().match(/[a-z']+/g) || []) {
    counts.set(w, (counts.get(w) || 0) + 1);
  }
  return [...counts].sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0])).slice(0, n);
}

module.exports = { stats, topWords };
EOF
cat >src/cli.js <<'EOF'
#!/usr/bin/env node
const fs = require("fs");
const { stats, topWords } = require("./stats");

function main(argv) {
  const [cmd, file, arg] = argv;
  if (!cmd || !file) {
    process.stderr.write("usage: tally <stats|top> <file> [n]\n");
    return 1;
  }
  const text = fs.readFileSync(file, "utf8");
  if (cmd === "stats") {
    const s = stats(text);
    process.stdout.write(`lines: ${s.lines}\nwords: ${s.words}\nchars: ${s.chars}\n`);
    return 0;
  }
  if (cmd === "top") {
    const n = arg === undefined ? 10 : Number(arg);
    for (const [w, c] of topWords(text, n)) process.stdout.write(`${c} ${w}\n`);
    return 0;
  }
  process.stderr.write(`unknown command: ${cmd}\n`);
  return 1;
}

process.exitCode = main(process.argv.slice(2));
EOF
cat >test/stats.test.js <<'EOF'
const test = require("node:test");
const assert = require("node:assert");
const { stats, topWords } = require("../src/stats");

test("stats counts lines, words and chars", () => {
  assert.deepStrictEqual(stats("a b\nc\n"), { lines: 2, words: 3, chars: 6 });
});

test("topWords orders by count then word", () => {
  assert.deepStrictEqual(topWords("b a b c a b", 2), [["b", 3], ["a", 2]]);
});
EOF
git add -A
git commit -qm "tally: stats and top"
git tag base
