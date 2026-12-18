---
type: llm
---
Pass if the rewrite keeps all three concrete changes: tokens expire after 15 minutes instead of 24 hours, refresh calls are batched, and the AuthHelper class is removed. It must not add changes or numbers that are not in the original.
You never see the original text, only the list above. Fail only for a new number, name, date, cause or feature that the list does not contain. Arithmetic from listed facts (such as a duration) and small connecting phrases are fine.
