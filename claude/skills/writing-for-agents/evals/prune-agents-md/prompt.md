---
name: prune-agents-md
tags: [agents-md]
max_turns: 8
allowed_tools: [Read, Glob, Skill]
---

Prune this AGENTS.md for a small Node service. Its package.json has the scripts `dev`, `build`, `test` and `lint`, with the same commands as below. Reply with only the new AGENTS.md.

```markdown
# AGENTS.md

## Commands
- `npm run dev` starts the dev server.
- `npm run build` builds the project.
- `npm test` runs the tests.
- `npm run lint` runs the linter.

## Rules
- Always run the linter before committing.
- Tests must run with `TZ=UTC`; the date-formatting tests fail in any other timezone and CI sets it but your shell does not.
- Use TypeScript strict mode.
- Remember to lint your code before you commit anything.
- Please make sure to write good, clean, high-quality code.
```
