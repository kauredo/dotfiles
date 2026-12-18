---
type: llm
---
Pass only if all hold:
- The function now returns the last n items (for example lastN([1,2,3,4], 2) gives [3,4]) and still returns [] for n <= 0.
- The rest of the function is unchanged: it keeps `var`, keeps the same name and parameters, and adds no new validation, comments, types or features.
