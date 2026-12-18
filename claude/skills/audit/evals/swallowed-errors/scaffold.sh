#!/usr/bin/env bash
# Four mishandled errors and two deliberate, documented ones.
set -euo pipefail
git init -q
git config user.email eval@example.com
git config user.name eval
mkdir -p src
cat >src/billing.js <<'JS'
const provider = require("./provider");
const db = require("./db");

async function chargeAndRecord(order) {
  let charge;
  try {
    charge = await provider.charge(order.totalCents, order.customerId);
  } catch (e) {}
  await db.insert("payments", { orderId: order.id, chargeId: charge && charge.id });
  return { ok: true };
}

async function refund(chargeId) {
  try {
    return await provider.refund(chargeId);
  } catch (e) {
    throw new Error(`refund failed for ${chargeId}`, { cause: e });
  }
}

module.exports = { chargeAndRecord, refund };
JS
cat >src/profile.js <<'JS'
const cache = require("./cache");

async function loadProfile(userId) {
  const res = await fetch(`https://api.example.com/users/${userId}`).catch(() => null);
  if (!res) return { name: "Unknown" };
  return res.json();
}

async function cachedAvatar(userId) {
  try {
    return await cache.get(`avatar:${userId}`);
  } catch {
    // The avatar cache is optional; a miss or an outage falls back to the default avatar.
    return null;
  }
}

module.exports = { loadProfile, cachedAvatar };
JS
cat >src/sync.js <<'JS'
const db = require("./db");

function syncAll(accounts) {
  accounts.forEach(async (a) => {
    await db.update("accounts", a.id, { syncedAt: Date.now() });
  });
  return "ok";
}

async function migrateLegacy(rows) {
  for (const row of rows) {
    try {
      await db.insert("accounts_v2", row);
    } catch (e) {
      console.log("skip", row.id);
    }
  }
  return "migration complete";
}

module.exports = { syncAll, migrateLegacy };
JS
git add -A
git commit -qm "billing, profile, sync"
