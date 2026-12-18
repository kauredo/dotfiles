---
max_turns: 3
allowed_tools: [Read]
---

Write a git commit message for this change. Reply with only the commit message.

```diff
--- a/src/cart.js
+++ b/src/cart.js
@@ -12,7 +12,9 @@ export function cartTotal(items) {
-  return items.reduce((sum, i) => sum + i.price, 0);
+  return items.reduce((sum, i) => sum + i.price * i.quantity, 0);
 }
--- a/test/cart.test.js
+++ b/test/cart.test.js
@@ -4,3 +4,7 @@ test("empty cart", () => {
   expect(cartTotal([])).toBe(0);
 });
+
+test("multiplies by quantity", () => {
+  expect(cartTotal([{ price: 5, quantity: 3 }])).toBe(15);
+});
```
