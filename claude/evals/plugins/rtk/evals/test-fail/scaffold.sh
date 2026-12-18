#!/usr/bin/env bash
set -euo pipefail
mkdir -p test
node - <<'JS'
const fs = require("fs");
for (let f = 0; f < 15; f++) {
  let body = 'const test = require("node:test");\nconst assert = require("node:assert");\n';
  for (let t = 0; t < 20; t++) {
    const name = `module${f} case${t} handles input ${t * 7}`;
    const broken = (f === 4 && t === 13) || (f === 11 && t === 2);
    body += `test(${JSON.stringify(name)}, () => { console.log("checking ${name} with a fairly long diagnostic line that pads the output ${"x".repeat(60)}"); assert.strictEqual(${t} + ${f}, ${broken ? t + f + 1 : t + f}); });\n`;
  }
  fs.writeFileSync(`test/module${f}.test.js`, body);
}
fs.writeFileSync("package.json", JSON.stringify({ name: "suite", scripts: { test: "node --test" } }, null, 2));
JS
