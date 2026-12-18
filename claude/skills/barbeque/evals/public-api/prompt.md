---
name: public-api
tags: [bbq]
max_turns: 12
allowed_tools: [Read, Glob, Grep, Write, Skill]
---

bbq this plan: add a public API to our habit-tracking app so third-party apps can read a user's habits and streaks. Each third-party developer gets an API key from a settings page, and with that key they can call GET /v1/users/:id/habits for any user. We'll rate limit per key and launch next month.
