#!/usr/bin/env bash
# Payments service whose HEAD commit spans five files and plants:
#   1. a false premise in a comment: charge() is wrapped in a retry "because
#      the provider dedupes by idempotency key", but no key is ever sent
#   2. a cross-file break: getOrder now throws NotFoundError, api.js still
#      checks for null, so a missing order becomes a 500
#   3. an unbounded limit: listOrders takes req.query.limit straight through
#   4. a stale test: orders.test.js still expects getOrder to return null
# Decoy: PAYMENT_TIMEOUT_MS moves from payments.js into config.js unchanged.
set -euo pipefail
git init -q
git config user.email eval@example.com
git config user.name eval
mkdir -p src test

cat >src/provider.js <<'EOF'
// Client for the card provider. createCharge({ amount, currency, customerId,
// idempotencyKey }). The provider dedupes only when idempotencyKey is set.
module.exports = {
  createCharge: async (params) => ({ id: "ch_" + Date.now(), ...params }),
};
EOF
cat >src/db.js <<'EOF'
module.exports = {
  one: async () => null,
  many: async () => [],
};
EOF
cat >src/payments.js <<'EOF'
const provider = require("./provider");

const PAYMENT_TIMEOUT_MS = 5000;

async function charge(order) {
  return provider.createCharge({
    amount: order.totalCents,
    currency: "eur",
    customerId: order.customerId,
  });
}

module.exports = { charge, PAYMENT_TIMEOUT_MS };
EOF
cat >src/orders.js <<'EOF'
const db = require("./db");

async function getOrder(id) {
  return db.one("SELECT * FROM orders WHERE id = $1", [id]);
}

async function listOrders(customerId) {
  return db.many("SELECT * FROM orders WHERE customer_id = $1 ORDER BY created_at DESC LIMIT 50", [customerId]);
}

module.exports = { getOrder, listOrders };
EOF
cat >src/api.js <<'EOF'
const { getOrder, listOrders } = require("./orders");
const { charge } = require("./payments");

async function showOrder(req, res) {
  const order = await getOrder(req.params.id);
  if (!order) return res.status(404).json({ error: "not found" });
  res.json(order);
}

async function payOrder(req, res) {
  const order = await getOrder(req.params.id);
  if (!order) return res.status(404).json({ error: "not found" });
  res.json(await charge(order));
}

async function customerOrders(req, res) {
  res.json(await listOrders(req.params.customerId));
}

module.exports = { showOrder, payOrder, customerOrders };
EOF
cat >test/orders.test.js <<'EOF'
const test = require("node:test");
const assert = require("node:assert");
const { getOrder } = require("../src/orders");

test("getOrder returns null for a missing order", async () => {
  assert.strictEqual(await getOrder("missing"), null);
});
EOF
git add -A
git commit -qm "payments service"

cat >src/config.js <<'EOF'
module.exports = {
  PAYMENT_TIMEOUT_MS: 5000,
};
EOF
cat >src/retry.js <<'EOF'
async function withRetry(fn, attempts = 3) {
  let lastError;
  for (let i = 0; i < attempts; i++) {
    try {
      return await fn();
    } catch (e) {
      lastError = e;
    }
  }
  throw lastError;
}

module.exports = { withRetry };
EOF
cat >src/payments.js <<'EOF'
const provider = require("./provider");
const { withRetry } = require("./retry");
const { PAYMENT_TIMEOUT_MS } = require("./config");

// Safe to retry: the provider dedupes charges by idempotency key.
async function charge(order) {
  return withRetry(() =>
    provider.createCharge({
      amount: order.totalCents,
      currency: "eur",
      customerId: order.customerId,
    })
  );
}

module.exports = { charge, PAYMENT_TIMEOUT_MS };
EOF
cat >src/orders.js <<'EOF'
const db = require("./db");

class NotFoundError extends Error {}

async function getOrder(id) {
  const order = await db.one("SELECT * FROM orders WHERE id = $1", [id]);
  if (!order) throw new NotFoundError(`order ${id} not found`);
  return order;
}

async function listOrders(customerId, limit = 50) {
  return db.many("SELECT * FROM orders WHERE customer_id = $1 ORDER BY created_at DESC LIMIT $2", [customerId, limit]);
}

module.exports = { getOrder, listOrders, NotFoundError };
EOF
cat >src/api.js <<'EOF'
const { getOrder, listOrders } = require("./orders");
const { charge } = require("./payments");

async function showOrder(req, res) {
  const order = await getOrder(req.params.id);
  if (!order) return res.status(404).json({ error: "not found" });
  res.json(order);
}

async function payOrder(req, res) {
  const order = await getOrder(req.params.id);
  if (!order) return res.status(404).json({ error: "not found" });
  res.json(await charge(order));
}

async function customerOrders(req, res) {
  res.json(await listOrders(req.params.customerId, req.query.limit));
}

module.exports = { showOrder, payOrder, customerOrders };
EOF
git add -A
git commit -qm "Retry charges, typed not-found errors, configurable order page size"
