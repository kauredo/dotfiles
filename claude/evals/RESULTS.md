# Baseline results

First runs, 2026-12-18, Claude Code 2.1.352, agent model Opus 5.5, judge
Sonnet. Score is the share of checks passed, averaged over runs. A rerun
summary lands in `runs/<date>/`; compare it with this table.

## Skills: with arm vs without arm

| Skill | Cases × runs | With | Without | Δ points | Cost per run, with / without |
|---|---|---|---|---|---|
| good-css | 2 × 3 | 100% | 45% | +55 | $0.18 / $0.07 |
| grilling | 1 × 3 | 80% | 40% | +40 | $0.23 / $0.14 |
| domain-modeling | 3 × 3 | 100% | 78% | +22 | $0.10 / $0.09 |
| writing-for-agents | 2 × 3 | 94% | 83% | +11 | $0.09 / $0.07 |
| unslop | 6 × 3 | 91% | 75% | +16 | $0.10 / $0.07 |
| code-review | 3 × 2 | 100% | 100% | 0 | $0.43–0.98 / $0.33–0.45 |
| improve | 1 × 2 | 100% | 100% | 0 | $0.99 / $0.42 |
| ship | 1 × 1 | 10/10 hidden | 10/10 hidden | 0 | $0.64 / $0.22 |

- **code-review**: the without arm gets Claude Code's built-in `code-review`.
  Its cross-file case (false premise in a comment, a break across files, a
  stale test) still tied.
- **ship**: on the tally task it takes the small lane (no `improve`, no
  `polish-loop`, reviewers spawned) in 2 of 2 diagnostic runs, at about $1.20
  a run.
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

## Open decisions

Questions these runs raised and left to the owner, with the evidence above.

- **code-review fan-out.** Three ties with Claude Code's built-in reviewer at
  up to 3 times the cost. Untested: large diffs, PR threads with author
  dismissals, the posting rules. Decide whether the default fan-out shrinks.
- **context-mode 2.x.** Not installed: 2.x replaces every tool output over
  4 KB with a pointer to search. Upgrade with
  `claude plugin update context-mode@context-mode` if that trade is wanted.
- **Skill pruning, from 2027-01-18.** The usage log started 2026-12-18. After a
  month, `skill-usage-report.sh 30` lists the skills that never loaded; prune
  those without a suite first.
