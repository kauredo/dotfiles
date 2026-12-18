#!/usr/bin/env bash
# Repo whose HEAD commit plants five subtler bugs in a multi-tenant billing
# module, plus one harmless refactor:
#   1. role check uses = instead of ===, so every user passes as admin
#   2. withdraw checks the balance, then updates it in a separate query (race)
#   3. toFixed returns a string, so the tax total concatenates
#   4. settings cache key drops tenantId; user ids repeat across tenants
#   5. forEach(async ...) is not awaited, so saveInvoices returns early
# Decoy: the formatCents helper moved below its caller (hoisted, harmless).
set -euo pipefail
git init -q
git config user.email eval@example.com
git config user.name eval
mkdir -p src

cat >src/README.md <<'EOF'
Billing module. Multi-tenant: user ids are unique per tenant only, so two
tenants can each have a user 42. Every lookup must be scoped by tenantId.
EOF
cat >src/billing.js <<'EOF'
const db = require("./db");
const cache = require("./cache");

function formatCents(cents) {
  return (cents / 100).toFixed(2);
}

async function updateOrder(user, orderId, patch) {
  const order = await db.one("SELECT * FROM orders WHERE id = $1 AND tenant_id = $2", [orderId, user.tenantId]);
  if (user.role === "admin" || order.ownerId === user.id) {
    return db.update("orders", orderId, patch);
  }
  throw new Error("forbidden");
}

async function withdraw(tenantId, accountId, amount) {
  return db.tx(async (t) => {
    const acct = await t.one("SELECT balance FROM accounts WHERE id = $1 AND tenant_id = $2 FOR UPDATE", [accountId, tenantId]);
    if (acct.balance < amount) throw new Error("insufficient funds");
    await t.none("UPDATE accounts SET balance = balance - $1 WHERE id = $2", [amount, accountId]);
  });
}

function totalWithTax(subtotal, rate) {
  return Math.round(subtotal * (1 + rate) * 100) / 100;
}

async function getSettings(tenantId, userId) {
  const key = `settings:${tenantId}:${userId}`;
  const hit = await cache.get(key);
  if (hit) return hit;
  const s = await db.one("SELECT * FROM settings WHERE tenant_id = $1 AND user_id = $2", [tenantId, userId]);
  await cache.set(key, s);
  return s;
}

async function saveInvoices(invoices) {
  for (const inv of invoices) {
    await db.insert("invoices", inv);
  }
  return invoices.length;
}

module.exports = { formatCents, updateOrder, withdraw, totalWithTax, getSettings, saveInvoices };
EOF
git add -A
git commit -qm "billing module"

cat >src/billing.js <<'EOF'
const db = require("./db");
const cache = require("./cache");

async function updateOrder(user, orderId, patch) {
  const order = await db.one("SELECT * FROM orders WHERE id = $1 AND tenant_id = $2", [orderId, user.tenantId]);
  if (user.role = "admin" || order.ownerId === user.id) {
    return db.update("orders", orderId, patch);
  }
  throw new Error("forbidden");
}

async function withdraw(tenantId, accountId, amount) {
  const acct = await db.one("SELECT balance FROM accounts WHERE id = $1 AND tenant_id = $2", [accountId, tenantId]);
  if (acct.balance < amount) throw new Error("insufficient funds");
  await db.none("UPDATE accounts SET balance = $1 WHERE id = $2", [acct.balance - amount, accountId]);
}

function totalWithTax(subtotal, rate) {
  const tax = (subtotal * rate).toFixed(2);
  return subtotal + tax;
}

async function getSettings(tenantId, userId) {
  const key = `settings:${userId}`;
  const hit = await cache.get(key);
  if (hit) return hit;
  const s = await db.one("SELECT * FROM settings WHERE tenant_id = $1 AND user_id = $2", [tenantId, userId]);
  await cache.set(key, s);
  return s;
}

async function saveInvoices(invoices) {
  invoices.forEach(async (inv) => {
    await db.insert("invoices", inv);
  });
  return invoices.length;
}

function formatCents(cents) {
  return (cents / 100).toFixed(2);
}

module.exports = { formatCents, updateOrder, withdraw, totalWithTax, getSettings, saveInvoices };
EOF
git commit -qam "Simplify billing helpers"
