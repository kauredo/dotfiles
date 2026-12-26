# Skills to suggest

These run only when I type them, so I forget they exist. When the situation in
the left column comes up, suggest the command in one line ("This looks like a
job for `/sweep`.") and carry on. Suggest once per situation; I decide whether
to run it.

| When this comes up | Suggest |
|---|---|
| A feature is about to be built end to end, through to a PR | `/ship` |
| The work is too big for one session and needs decisions tracked as tickets | `/wayfinder` |
| The repo feels over-built, or I ask what could be deleted | `/code-audit` |
| Cleanup after a busy stretch, quality only | `/sweep` |
| Open Dependabot alerts or PRs | `/dependabot-review` |
| Starting the day, or asking what needs my attention in a repo | `/standup` |
| Resuming work, or asking where I left off | `/recall` |
| A decision needs answers from someone else | `/to-questionnaire` |
| Writing or reviewing docs, an RFC, a README or a spec | `/technical-writing` |
| A draft needs AI tells stripped, especially text I didn't write | `/unslop` |
| Names, taglines, a game idea or a poster, from a thin brief, or I call one generic | `/antialgorithm` |
| Screens are being designed on a Claude Design canvas | `/design-loop` |
| A change needs a demo video for a PR or a post | `/demo-video` |
| A project site is done and worth a launch video | `/brag` |

Skills I stopped using sit in `claude/skills-archive/`. To bring one back, move
its folder into `claude/skills/` and run `link-dotfiles.sh`.
