#!/usr/bin/env bash
# A small app repo, so "which database" is a fact to look up, not ask.
set -euo pipefail
git init -q
cat >package.json <<'JSON'
{ "name": "habits", "dependencies": { "pg": "^8.11.0", "express": "^4.19.0" } }
JSON
mkdir -p src
printf 'const { Pool } = require("pg");\nmodule.exports = new Pool();\n' >src/db.js
