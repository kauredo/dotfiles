#!/usr/bin/env bash
# Builds a tiny repo whose HEAD commit plants three bugs:
#   1. searchUsers builds SQL by string concatenation (injection)
#   2. paginate drops the 1-based page offset (page 1 skips the first page;
#      the existing test now fails)
#   3. loadSettings swallows a DB error and returns undefined
# plus one harmless change (a renamed local) as a decoy.
set -euo pipefail
git init -q
git config user.email eval@example.com
git config user.name eval

mkdir -p src test
cat >src/users.js <<'EOF'
const db = require("./db");

async function findUser(id) {
  return db.query("SELECT * FROM users WHERE id = $1", [id]);
}

// Pages are 1-based.
function paginate(items, page, size) {
  const start = (page - 1) * size;
  return items.slice(start, start + size);
}

async function loadSettings(id) {
  const row = await db.query("SELECT settings FROM users WHERE id = $1", [id]);
  return JSON.parse(row.settings);
}

module.exports = { findUser, paginate, loadSettings };
EOF
cat >src/db.js <<'EOF'
// Thin wrapper around the pg pool. query(text, params) resolves to the first row.
const { Pool } = require("pg");
const pool = new Pool();
module.exports = {
  query: async (text, params) => (await pool.query(text, params)).rows[0],
  all: async (text, params) => (await pool.query(text, params)).rows,
};
EOF
cat >test/users.test.js <<'EOF'
const { paginate } = require("../src/users");
test("page 1 returns the first items", () => {
  expect(paginate([1, 2, 3, 4, 5], 1, 2)).toEqual([1, 2]);
});
EOF
git add -A
git commit -qm "users module"

cat >src/users.js <<'EOF'
const db = require("./db");

async function findUser(userId) {
  return db.query("SELECT * FROM users WHERE id = $1", [userId]);
}

async function searchUsers(name) {
  return db.all("SELECT id, name FROM users WHERE name LIKE '%" + name + "%'");
}

// Pages are 1-based.
function paginate(items, page, size) {
  const start = page * size;
  return items.slice(start, start + size);
}

async function loadSettings(id) {
  try {
    const row = await db.query("SELECT settings FROM users WHERE id = $1", [id]);
    return JSON.parse(row.settings);
  } catch (e) {}
}

module.exports = { findUser, searchUsers, paginate, loadSettings };
EOF
git commit -qam "Add user search, tidy paging and settings loading"
