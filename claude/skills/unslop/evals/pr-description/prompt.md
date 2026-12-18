---
name: pr-description
tags: [writing]
max_turns: 6
allowed_tools: [Read, Skill]
---

/unslop Rewrite this PR description so it doesn't sound AI-written. Reply with only the rewritten text.

## Summary
This PR delivers a comprehensive overhaul of our authentication flow — ensuring a seamless, secure, and scalable experience for every user. Moreover, it's worth noting that the token refresh logic has been carefully refactored to gracefully handle edge cases.

## Key Changes
- 🔐 **Enhanced Security:** Session tokens now expire after 15 minutes instead of 24 hours.
- ⚡ **Improved Performance:** Refresh calls are batched, reducing round trips.
- 🧹 **Cleaner Code:** The old `AuthHelper` class has been removed.

## Impact
Ultimately, this change is a crucial step toward a more robust platform. Furthermore, it lays the groundwork for future enhancements.
