---
name: pr-comment
tags: [writing, real-kind]
max_turns: 6
allowed_tools: [Read, Skill]
---

/unslop This is the review comment you drafted for a teammate's PR. Make it sound like me before I post it. Reply with only the rewritten text.

Great work on this PR! 🎉 The new reports page looks fantastic and the code is really clean overall. Just one small thought — it looks like `ReportsController#index` might potentially be loading each report's author inside the loop on line 42, which could possibly lead to an N+1 query as the number of reports grows. It might be worth considering adding `.includes(:author)` to the query. That said, totally up to you, and feel free to ignore if this has already been considered! Otherwise, LGTM! 🚀
