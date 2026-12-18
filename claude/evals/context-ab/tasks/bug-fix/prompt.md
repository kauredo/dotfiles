---
max_turns: 3
allowed_tools: [Read]
---

This function should return the last `n` items of a list, but it returns one too few. Fix it. Reply with only the corrected function in a code block.

```js
function lastN(items, n) {
  if (n <= 0) return [];
  var start = items.length - n + 1;
  return items.slice(start);
}
```
