#!/usr/bin/env bash
set -euo pipefail
node - <<'JS'
let s = 7; const r = () => (s = (s * 1103515245 + 12345) % 2147483648) / 2147483648;
const lines = [];
const t0 = Date.UTC(2026, 2, 4, 0, 0, 0);
for (let i = 0; i < 40000; i++) {
  const ts = new Date(t0 + i * 2000).toISOString().replace(".000", "");
  const x = r();
  let msg;
  if (x < 0.0006) msg = `ERROR payment timeout order=${1000 + Math.floor(r() * 9000)} provider=acme`;
  else if (x < 0.0016) msg = `ERROR db deadlock table=orders retry=${Math.floor(r() * 3)}`;
  else if (x < 0.05) msg = `WARN slow request path=/api/orders ms=${200 + Math.floor(r() * 3000)}`;
  else msg = `INFO request path=/api/${["orders", "users", "carts"][Math.floor(r() * 3)]} status=200 ms=${Math.floor(r() * 200)} user=${Math.floor(r() * 99999)}`;
  lines.push(`${ts} ${msg}`);
}
require("fs").writeFileSync("app.log", lines.join("\n") + "\n");
JS
