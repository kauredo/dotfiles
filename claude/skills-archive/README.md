# Archived skills

Skills moved out of `claude/skills/` on 2026-12-14 after none of them ran in six
weeks of transcripts (Nov 1 to Dec 14). `link-dotfiles.sh` only links folders
under `claude/skills/`, so nothing here loads into a session.

To bring one back: `mv claude/skills-archive/<name> claude/skills/` and run
`./link-dotfiles.sh`.

| Skill | Why it went |
|---|---|
| agent-watchdog | T3 Code shows delegate results; review goes through `code-review` |
| blast-radius | `code-review` covers it; only `feature-review` called it |
| create-verification-skill | The built-in `run` skill launches and checks apps |
| maintain-verification-skill | Pair of the above |
| diagram-design | The built-in `artifact-diagramming` covers diagrams |
| efficient-fable | Not running Fable for orchestration |
| efficient-frontier | Same, and it wraps `efficient-fable` |
| feature-review | `code-review` and `improve` cover it |
| plan-arbiter | `barbeque` is the plan tool in use |
| plow-ahead | Never invoked |
| quick-recap | Never invoked |
| remotion-best-practices | No project uses Remotion; HyperFrames does the video work |
| resolving-merge-conflicts | Small stub, never invoked |
| rewind | Never invoked |
| svg-character-animation | Never invoked |
| tdd | Never invoked; the CLAUDE.md test-first rule stays |
| visual-edit | Needs Claude Design, which is not connecting |
| wait-what | Stub, never invoked |
