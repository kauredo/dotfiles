#!/usr/bin/env bash
set -euo pipefail
mkdir -p src/jobs src/admin src/subscriptions src/api src/payments src/misc
pad() { for i in $(seq 1 "$1"); do echo "const filler$i = $i;"; done; }
call() { echo "  await chargeCard(order.customerId, order.totalCents);"; }
{ pad 11; call; pad 18; call; pad 5; } >src/checkout.js
{ pad 7; call; pad 10; } >src/jobs/retry.js
{ pad 19; call; pad 6; } >src/admin/refunds.js
{ pad 14; call; pad 24; call; pad 3; } >src/subscriptions/renew.js
{ pad 4; call; } >src/api/pay.js
{ pad 2; echo "async function chargeCard(customerId, cents) {"; echo "  return provider.charge(customerId, cents);"; echo "}"; } >src/payments/card.js
{ pad 3; echo "// chargeCard( is the old entry point; see payments/card.js"; } >src/docs.js
for i in $(seq 1 25); do pad 40 >"src/misc/module$i.js"; done
