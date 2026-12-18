---
name: adr-warranted
tags: [adr]
max_turns: 10
allowed_tools: [Read, Glob, Write, Skill]
---

Record this decision for the repo. We decided to keep every order change as an append-only event log and rebuild current order state from it, instead of updating order rows in place. We picked it because finance needs an exact audit trail for refunds and disputes; the cost is that every read goes through a projection, and moving back to plain rows later would mean a data migration across the whole order history. We also considered CRUD rows plus a separate audit table, but two sources of truth drifted at our last company.
