# Baseline results

First runs, 2026-12-18, Claude Code 2.1.352, agent model Opus 5.5, judge
Sonnet. Score is the share of checks passed, averaged over runs. A rerun
summary lands in `runs/<date>/`; compare it with this table.

## Skills: with arm vs without arm

| Skill | Cases × runs | With | Without | Δ points | Cost per run, with / without |
|---|---|---|---|---|---|
| barbeque | 1 × 3 | 100% | 25% | +75 | $0.22 / $0.10 |
| good-css | 2 × 3 | 100% | 45% | +55 | $0.18 / $0.07 |
| grilling | 1 × 3 | 80% | 40% | +40 | $0.23 / $0.14 |
| domain-modeling | 3 × 3 | 100% | 78% | +22 | $0.10 / $0.09 |
| unslop | 6 × 3 | 91% | 75% | +16 | $0.10 / $0.07 |
| writing-for-agents | 2 × 3 | 94% | 83% | +11 | $0.09 / $0.07 |
| audit (errors) | 1 × 3 | 100% | 94% | +6 | $0.41 / $0.22 |
| audit (drift, 2026-12-21) | 1 × 4 | 100% | 100% | 0 | $0.73 / $0.42 |
| code-review, real bugs | 4 × 2 | 88% | 81% | +6 | $0.44–1.53 / $0.38–0.48 |
| code-review, invented | 3 × 2 | 100% | 100% | 0 | $0.43–0.98 / $0.33–0.45 |
| unslop, real-kind drafts | 3 × 3 | 74% | 74% | 0 | $0.10 / $0.07 |
| design-review | 1 × 3 | 100% | 100% | 0 | $0.29 / $0.17 |
| improve | 1 × 2 | 100% | 100% | 0 | $0.99 / $0.42 |
| ship | 1 × 1 | 10/10 hidden | 10/10 hidden | 0 | $0.64 / $0.22 |
| polish-loop, sandbox | 1 × 1 | 8/8 hidden | 8/8 hidden | 0 | $0.65 / $0.26 |
| polish-loop, host with browser | 1 × 1 | 8/8 hidden | 8/8 hidden | 0 | $3.49 / $0.46 |

- **barbeque**: the gain is format and restraint (the ratings, sauces and
  sides, waiting for go). Both arms caught the real flaw, an API key reading
  any user's data without consent.
- **audit (drift)**: three buttons whose own calls cancel out, each through
  another file. The bullet for them came from ECC on 2026-12-21. The skill
  before that bullet found all three in 4 of 4 runs, and so did plain Opus, so
  the bullet has no measured gain in detection.
- **code-review**: the without arm gets Claude Code's built-in `code-review`.
  The real-bug cases rebuild four commits from my own repos that shipped a bug
  a later `fix:` repaired (open redirect, tenant scope bypassed by `unscoped`,
  a deleted variable still rendered, un-awaited scheduler calls). Both arms
  caught all four; the skill also caught the deleted variable in 2 of 2 runs
  against 1 of 2. All four shipped, so whatever happened before merge missed
  them.
- **polish-loop**: the sandbox stops headless Chrome, so there it skips its
  critique phase and says so. On the host (`host-eval.sh`, real browser) it ran
  the whole loop: two critique rounds, the critics' median from 6 to 8, and
  Lighthouse accessibility 100, for 7.5 times the cost. The hidden checks
  cannot see what the critique adds (layout, rhythm, polish); both arms fix
  all eight planted problems. Both also deleted the menu button that toggled
  nothing, which the checks now accept.
- **unslop, real-kind**: a client email, a PR comment and European Portuguese
  site copy, the three kinds of text history.jsonl shows it used on. Plain Opus
  cleans these as well as the skill does.
- **ship**: on the tally task it takes the small lane (no `improve`, no
  `polish-loop`, reviewers spawned) in 2 of 2 diagnostic runs, at about $1.20
  a run. A fixed mode-line template did not make it name the lane: 0 of 2
  headless runs printed it, and code-review named its lane in 3 of 6. The
  lanes show in cost and in which skills run, not in the text.
- **unslop**: the row is after the rule that every claim traces to the
  source. The unslop before it scored 72% on the same suite and kept the
  facts in 1 of 18 runs, against 13 of 18 now and 3 of 18 with no skill. Some
  blog-intro runs saw an example sentence lifted from that case, since
  replaced.

## Global instructions: .ctx vs .bare

| Task | .ctx | .bare |
|---|---|---|
| commit-msg | 100% | 67% (no conventional prefix) |
| bug-fix | 100% | 33% (added clamping the task did not ask for) |
| ambiguous-ask, quick-answer, pr-writeup | tie | tie |
| trivial-ask | 0% | 0% (both add code to a naming answer) |

The .ctx arm starts at about 18.2k prompt tokens, .bare at 12k. In a real
session the first turn is about 50k: about 6.2k is CLAUDE.md and its imports,
about 4.5k the skill listing, about 2k context-mode.

## Plugin: context-mode

Three single-question tasks with big output (a 3.1 MB log, a 3.0 MB JSON
export, 64 KB of test output) and one trivial one, 3 runs each.

| Version | Correct | Cost per run vs no plugin |
|---|---|---|
| none | 4/4 cases | baseline |
| 1.0.169 | 4/4 | +19% to +33% |
| 2.2.21 | 4/4 | +0% to +68% (+68% on the JSON) |

Opus answers all of them exactly with `grep` and `jq`, so the plugin buys no
accuracy here and costs tokens. 2.2.21 used its own tools in the diagnostic
run; 1.0.169 had its server up but answered without them. Not measured: long
sessions where tool output piles up over many turns, which is what the
plugin is built for.

## Plugin: rtk (the Bash rewrite hook)

Five tasks where rtk compacts output (a 140-file `ls`, git history, `grep`
hits, a `git diff`, failing tests), 3 runs each. rtk rewrote at least one
command in 12 of 15 runs.

| Arm | Correct | Cost per run |
|---|---|---|
| rtk | 5/5 cases | within ±5% of none on every case |
| none | 5/5 | baseline |

Opus asks for targeted output (`wc -l`, `grep -c`), which leaves rtk little to
compress. On the 140-file listing it reran with `find` after `rtk ls`, and rtk
hid lines an agent needed twice in the session that built this suite.

## Not installed: ponytail

[DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail) 5.4.0,
cloned to `~/.cache/skill-evals/ponytail`, on three tally tasks with room to
over-build, 3 runs each. Every run in both arms passed every hidden check.

| Task | Lines added, ponytail vs none | Cost per run | Time |
|---|---|---|---|
| json-flag | 44 vs 68 (−35%) | +12% | same |
| multi-file | 37 vs 86 (−57%) | −18% | −31% |
| tallyrc | 26 vs 106 (−76%) | same | −16% |

Run again with my CLAUDE.md in both arms (`SKILL_EVAL_CONTEXT=1`), 3 runs
each, every hidden check passing in both:

| Task | Plain | CLAUDE.md | CLAUDE.md + ponytail |
|---|---|---|---|
| json-flag | 68 lines | 58 | 47 (−19%) |
| multi-file | 86 | 63 | 41 (−35%) |
| tallyrc | 106 | 66 | 35 (−47%) |

CLAUDE.md alone cuts 15 to 38%; ponytail cuts as much again on top, at the
same cost per run (within 3%) and 3 to 14% faster.

## Open decisions

Questions these runs raised for the owner, with the evidence above, and what was decided.

- **code-review fan-out: decided 2026-12-18, a small lane.** A diff within
  three files and about 150 lines runs correctness, security and, when its row
  says so, premise-verifier. On the three small-diff cases it kept every catch
  in 6 of 6 runs, at $0.32 instead of $0.52 (planted-bugs) and $0.70 instead
  of $0.98 (subtle-bugs). It names the lane in only 3 of 6 runs. Since both
  reviewers catch all four real bugs that shipped, CLAUDE.md now says a merge
  I ask for runs `/code-review` first.
- **context-mode: decided 2026-12-18, disabled.** It added cost and no
  accuracy on every task here, and 2.2.21 cuts large tool output down to
  search pointers. To re-enable, if long sessions start running out of room,
  set `context-mode@context-mode` to true under `enabledPlugins` in
  `claude/settings.json` (the `claude plugin` CLI swaps the settings symlink
  for a copy) and restore its SessionStart `context-mode-cache-heal.mjs` hook.
- **Skill pruning, from 2027-01-18.** The usage log started 2026-12-18. After a
  month, `skill-usage-report.sh 30` lists the skills that never loaded; prune
  those without a suite first.
- **polish-loop on the host costs 7.5 times plain Claude** and its extra is
  the critique, which only eyes can judge. Keep it for pages people see.
- **rtk: decided 2026-12-18, unhooked.** No measurable saving, and it hides
  output. The hook script and `RTK.md` stay for a re-run.
- **ponytail: decided 2026-12-18, installed** (5.4.0, the version tested).
  On top of my CLAUDE.md it cut code by a fifth to a half at the same cost.
  Re-run `SKILL_EVAL_CONTEXT=1 skill-eval.sh ponytail` after it updates.
