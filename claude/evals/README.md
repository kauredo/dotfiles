# Evals

| Question | Run |
|---|---|
| Which skills get used at all? | `claude/scripts/skill-usage-report.sh [days]` |
| Does a skill beat plain Claude? | `claude/scripts/skill-eval.sh <skill>` |
| Does the global CLAUDE.md help or hurt? | `claude/scripts/context-eval.sh` |
| Does a skill or plugin beat my setup, not just plain Claude? | `SKILL_EVAL_CONTEXT=1 claude/scripts/skill-eval.sh <name>` |
| All of the above, saved for comparison | `claude/scripts/eval-all.sh [skill ...]` |
| A skill that needs a real browser | `claude/scripts/host-eval.sh <skill> <case> [runs]` |

`host-eval.sh` runs outside the sandbox, on this machine with my real setup,
because the sandbox will not start Chrome. The case folder holds
`scaffold.sh`, `check.sh` and `host-prompt.txt`; the with arm types the skill
and the without arm runs with `--disable-slash-commands`. It runs with
`--permission-mode bypassPermissions` in a temp folder, so give it cases I
wrote.

## Rerunning

Rerun a skill's suite after editing that skill, and everything after a model
or Claude Code upgrade. Compare the output with `RESULTS.md`, the first-run
baseline; `eval-all.sh` saves each summary to `runs/<date>/`.

Each suite spends real money ($1 to $5, ship and code-review the most), and
the whole set about $50 to $60, all from your own plan's rate limit. It needs:

- `claude` signed in on this laptop. Ship's scaffold copies reference files
  from `/Users/kauredo/code/dotfiles/claude`, so it runs here only.
- `node` 24 or newer, `jq`, `git` and Homebrew's `timeout`.
- Network access, and a usage window with room: check `/usage` first, or run
  big batches through the `stay-within-limits` skill.

## Usage log

`hooks/skill-usage-log.sh` appends a line to `~/.claude/skill-usage.jsonl` each
time a skill loads: PreToolUse on `Skill` logs the model loading one
(`how: model`), and UserPromptExpansion logs a typed `/name` (`how: typed`),
which never reaches PreToolUse. `claude -p /skill-doctor` is the built-in view:
listing cost per turn and uses over the last 7 days.

## Skill A/B

`skill-eval.sh` wraps `claude plugin eval --ablation with-without`. Each case
runs in two arms, 3 times each unless the case sets `runs`: the **with arm** has the skill installed, the
**without arm** has nothing installed. Both run in a fresh sandbox with a new
config dir and HOME, judged by Sonnet.

### Writing a suite

1. **Case.** Make `claude/skills/<name>/evals/<case>/prompt.md`: frontmatter
   (`max_turns`, `allowed_tools`, `tags`, `runs`) and the prompt. A case that
   needs starting files uses `case.yaml` instead: `schema_version: "1.1"`,
   `execution: {prompt, max_turns, timeout_seconds, allowed_tools}`,
   `context: {scaffold_script}`, `graders: [...]`. Model:
   `skills/code-review/evals/planted-bugs/`.
2. **Graders**, one file per check in `graders/` (or one list entry in
   `case.yaml`). `plugin eval` has no public docs, so the fields are cached
   here:
   - `type: regex`: `pattern`, `match: contains | not_contains | count:N`
     (exactly N), `flags`, `target: files`, `trace` (every event of the run,
     as JSON lines) or `{source: file, path: ...}` (default: the final reply).
   - `type: llm`: the body (or `criteria`) is the rubric.
   - `type: file_exists`: `path`, a glob.
   - `type: tool_used`: `tool`, `input_match`. `tool: Skill` alone is the
     trigger check and stays out of the score.
3. **Hidden check**, for anything a grader cannot do, such as running tests:
   `check.sh <workspace>` beside the case, printing one `PASS name` or
   `FAIL name` line per check, plus `INFO name=value` lines for numbers that
   report without scoring (lines added, say). The script then keeps each
   finished workspace, runs the check in it and deletes the sandbox. Model:
   `skills/ship/evals/tally-flags/`; for `INFO`, `evals/plugins/ponytail/`.
4. **Bundle**, for a skill that calls others: an empty `evals/bundle-agents`
   packs the skill with `claude/agents/`; `evals/bundle-all` packs every skill
   with the agents. Inside a bundle each skill is `<bundle>:<skill>`, so a
   typed prompt reads `/ship:ship`. An `evals/bundle-mcp.json` (an
   `mcpServers` object) becomes the bundle's `.mcp.json` and its servers
   start for real; polish-loop's carries a headless chrome-devtools.
   - **Real history.** `skills/code-review/evals/real-scaffold.sh <repo> <sha>`
     rebuilds a two-commit repo from one of my repos: the parent, then the
     commit that shipped a bug a later `fix:` commit repaired. The grader
     states the bug from the fix. These beat invented fixtures; see the
     `real-*` cases.
   - **A plugin**, not a skill: put its suite in `claude/evals/plugins/<name>/`
     with a `source` file naming either a plugin folder (a clone, so a plugin I
     have not installed: ponytail's points at `~/.cache/skill-evals/ponytail`)
     or a cache folder with one subfolder per version (the newest runs unless
     `PLUGIN_VERSION=<v>`). `skill-eval.sh <name>` copies it and starts its MCP
     server. Read a third-party plugin's hooks before the first run: they run
     as me.
   - **A hook**: make the suite folder itself a plugin whose `hooks/hooks.json`
     calls the hook, as `evals/plugins/rtk/` does. Its `hooks/wrap.sh` logs
     each rewrite to the workspace, so a hidden check can confirm the hook
     acted.
5. **Validate, then run.** A hidden check is ready when it fails on the
   untouched fixture and passes on a reference solution. After the first run,
   if both arms score 100%, harden the inputs once before calling it a tie:
   plain Opus already strips obvious AI tells and finds obvious bugs, so aim
   each case at what the skill claims to add.

### Grader rules

- **Self-contained rubric.** An llm grader sees the reply, not the prompt.
  List the facts it checks against; "nothing the original did not say" leaves
  it guessing.
- **One check per grader**, so a failure names its cause.
- **Diagnostic graders** show which steps a pipeline skill ran: `tool_used`
  with `input_match` (say `tool: Skill`, `input_match: 'polish-loop'`), run
  with `--ablation none`, removed afterwards because they also score the
  without arm. They see the main thread only, not a subagent's tools. A regex
  with `target: trace` catches what the run said along the way, such as
  ship's mode line naming its lane.

### What the sandbox lacks

- **No CLAUDE.md** in either arm, and nothing at `~/.claude/<file>`. A scaffold
  can copy files a skill reads by path into the sandbox HOME; ship's does.
- **No other skills**, so a trigger check runs against an empty list. The
  usage log shows the real trigger rate.
- **Built-in skills remain.** Claude Code's own `code-review` is there, so a
  without arm told to use "the code-review skill" gets the built-in one.

## Context A/B

`context-eval.sh` runs each task in `context-ab/tasks/` in two arms: `.ctx`
with `~/.claude/CLAUDE.md` and its `@` imports appended to the system prompt,
`.bare` without. Real sessions send CLAUDE.md in a user-turn context block, so
the match is close, not exact. Skills, MCP tools and hooks are in neither arm.
