---
max_turns: 3
allowed_tools: [Read]
---

Write the PR description for this change, for my teammates to review. Reply with only the description.

What changed: the nightly export job used to load every order into memory at once and got OOM-killed on stores with more than about 200k orders. It now streams orders in pages of 5,000 and writes each page to the CSV as it goes. Peak memory on the largest store dropped from 3.1 GB to 180 MB. The CSV format is unchanged. I added a test that runs the export over 12,000 fake orders and checks the row count.
