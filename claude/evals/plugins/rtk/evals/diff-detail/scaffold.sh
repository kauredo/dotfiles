#!/usr/bin/env bash
set -euo pipefail
git init -q
git config user.email eval@example.com
git config user.name eval
mkdir -p config
gen() { # cache, timeout, page
  node -e '
const [c, t, p] = process.argv.slice(1).map(Number);
const o = {};
for (let i = 0; i < 300; i++) o[`setting_${i}`] = i * 3;
o.cache_ttl_seconds = c; o.payments_timeout_ms = t; o.search_page_size = p;
const keys = Object.keys(o).sort();
const s = {}; for (const k of keys) s[k] = o[k];
process.stdout.write(JSON.stringify(s, null, 2) + "\n");' "$@"
}
gen 300 3000 20 >config/prod.json
git add -A && git commit -qm "config"
gen 900 4500 40 >config/prod.json
git commit -qam "tune prod config"
