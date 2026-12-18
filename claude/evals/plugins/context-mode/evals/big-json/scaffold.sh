#!/usr/bin/env bash
set -euo pipefail
node - <<'JS'
let s = 11; const r = () => (s = (s * 1103515245 + 12345) % 2147483648) / 2147483648;
const roles = ["member", "member", "member", "editor", "admin"];
const statuses = ["active", "active", "active", "invited", "suspended"];
const users = [];
for (let i = 0; i < 12000; i++) {
  users.push({
    id: `u_${100000 + i}`,
    email: `user${i}@example.com`,
    role: roles[Math.floor(r() * roles.length)],
    status: statuses[Math.floor(r() * statuses.length)],
    last_login: new Date(Date.UTC(2025, 0, 1) + Math.floor(r() * 600) * 86400000 + Math.floor(r() * 86400) * 1000).toISOString(),
    teams: Array.from({ length: 1 + Math.floor(r() * 4) }, () => `team_${Math.floor(r() * 300)}`),
  });
}
require("fs").writeFileSync("users.json", JSON.stringify({ exported_at: "2026-12-01T00:00:00Z", users }, null, 2));
JS
