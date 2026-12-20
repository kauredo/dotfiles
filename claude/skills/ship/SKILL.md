---
name: ship
description: Take a task from plan to opened PR with screenshots. Unattended by default; `--gated` puts the approval gates back.
disable-model-invocation: true
argument-hint: "<task description> [--gated|--ask] [--full-approve|-y|--fix-all] [--no-pr] [--ui|--no-ui] [--recap] [--local] [--base <branch>] [--plan <path>|--no-plan] [--grill|--no-grill]"
---

You are driving a task from idea to opened PR. Run the pipeline below in order. By default the run is **unattended**: approve the plan yourself, apply every vetted substantive review fix, and open the PR without stopping. Pass `--gated` to get the three approval gates (plan, review-fix selection, PR) back. Keep your own narration minimal, the user wants the work done and the artifacts, not a play-by-play.

> **Voice, applies to the PR body and any GitHub text.** Write like a developer talking to a teammate: plain, short sentences, no significance-inflation words ("crucial", "robust", "comprehensive"), no rule-of-three padding, no tidy summary closers, no em-dash drama. Follow `~/.claude/writing-style.md`. If a draft sounds like AI, rewrite it.

## Step 0: Parse args and set the mode

`$ARGUMENTS` holds the task description plus any flags. Strip the flags; what remains is the task.

Flags (default behavior is **unattended**: every gate open, every vetted substantive review fix applied, PR created. It still stops on a real failure or genuine ambiguity.):
- `--gated` / `--ask`, restore ALL three approval gates: plan, review-fix selection, PR title + body. Nothing lands without the user saying yes.
- `--full-approve` / `-y` / `--fix-all`, accepted but no-ops, since that is now the default. Don't complain about them, just run.
- `--no-pr`: stop after polish; commit but don't open a PR.
- `--ui` / `--no-ui`, force or skip the screenshot phase, overriding auto-detection.
- `--recap`: after the PR is opened, generate an interactive visual recap of it via the `visual-recap` skill (local-files mode). Off by default.
- `--local`: implement in the current working directory instead of an isolated worktree. **Worktree is the default**, `/ship` does the work in a fresh git worktree so your current checkout stays untouched. Pass `--local` only when you want to work in place.
- `--base <branch>`: base branch for the PR (default: the repo's default branch).
- `--plan <path>`: pin the plan file this run executes, when auto-detection would guess wrong. See Step 6b.
- `--no-plan`: this run answers to no plan file, so skip the Step 6b bookkeeping entirely.
- `--grill`: force the Step 0.5 question round even when the task looks clear.
- `--no-grill`: skip it even when the task looks underspecified, and plan on stated assumptions instead.

Once Step 0.5 has picked the shape and lane, print the mode line, every slot filled, and proceed:

`Mode: <unattended|gated> · <worktree|local> · UI <auto|on|off> · base <branch> · shape <1|2|3> · <small|full> lane`

If the task description is empty, ask for it.

## Step 0.5: Size the task, then pick the entry point

`/ship` is meant to be the one command for a piece of work, including a brand new idea. It gets there by starting the chain at the right link rather than by treating every task as ready to build. Do this before Step 1, in your head, in a few seconds.

Three shapes:

**1. Buildable now.** The task names what should change and what "done" looks like is checkable. Most tasks. Go straight to Step 1.

Then pick the **lane**. The **small lane** fits a buildable task whose diff you expect to stay within three files and about 150 changed lines, touching no UI, schema or migration and adding no module. It cuts two steps: Step 1 plans inline instead of calling `improve`, and Step 4 is skipped. Steps 1.5, 2, 3, 5 and 6 run in full, so the reviewers still read the diff. Every other task takes the **full lane**. When the diff outgrows the bound mid-build, switch to the full lane and run the steps you cut.

**2. Underspecified, but it still fits one session.** You would have to invent requirements to proceed, and different reasonable guesses produce different work. Call the Skill tool for `grilling` and let it run in rounds until its frontier is empty, then go to Step 1 with the answers. This is the default for a genuinely new idea, and it is what makes `/ship <new idea>` work end to end. `--no-grill` trades this for plan-on-stated-assumptions; `--grill` forces it.

**3. Foggy, and bigger than one session.** Several decisions are unmade *and* depend on each other, or the work obviously spans many PRs before anything is shippable. **Stop and hand back**, with the exact line to run: `/wayfinder <the idea>`.

Shape 3 is a real stop, for two reasons that both hold. `wayfinder` sets `disable-model-invocation: true`, so `/ship` cannot call it even if it wanted to, and that setting is deliberate. And wayfinder exists for work too big for one agent session, which is precisely the work one `/ship` run cannot hold. Cutting a shape-3 task down to something ship can finish silently discards the decisions nobody made yet.

Signals for shape 3, in rough order of reliability: the user's own framing (*rework*, *rethink*, *from scratch*, *how should we*), more than one unmade architectural decision in the same task, or a change that has to land across several repos before any of it is usable. One unmade decision on its own is shape 2: ask it and move on.

If it is shape 3, the mode line and the `/wayfinder` line are the whole output.

## Step 1: Plan (via the `improve` skill)

**Small lane:** write the plan yourself (steps, the verify check for each, one "done when" line), sort its open questions into the four bins below, and go to Step 1.5.

Invoke the **`improve`** skill (Skill tool) as `improve plan <task>` to produce a scoped, self-contained implementation plan. Bare `improve` runs a full audit and waits for the user to pick findings; the `plan` variant skips both. `improve` is read-only, it surveys and plans, it doesn't edit.

**If the task names an existing plan file, read that file yourself before invoking `improve`, and read it whole.** A status cell in an index is a summary someone wrote at one moment; the plan body is where the executor notes live, and the two drift. Verify the plan's remaining work still exists in the code before building it: check for the artifacts it says it will create. A plan that turns out to be finished is a STOP, not a rebuild, and the index row that said otherwise is then the thing to fix (Step 6b). Also pass `improve` any wayfinder map the task names, per "Composing with wayfinder" below.

**Sort every open question** the plan raises into one of four bins: the code answers it (go read), a safe default exists (take it and note it), a real fork (send it to `grilling`; unattended, record your recommendation in the plan), or a one-way door (ask the user, always, unattended included). `~/.claude/one-way-doors.md` says what counts as one.

**Goldfish review.** `improve plan` ends with one, run against the task text from `$ARGUMENTS` with the flags stripped. Its rules live in `~/.claude/skills/improve/references/goldfish-review.md`. A blocker that review leaves standing stops the run.

**Gate (only with `--gated`):** show the plan as a short numbered list (steps + the verify check for each, plus one "done when" line for the whole task) and ask the user to approve, adjust, or cancel via `AskUserQuestion`. Don't touch code until approved. Without `--gated`, state the plan in a few lines, including the "done when" line, and start building.

## Step 1.5: Load the target repo's own shipping rules

Claude Code loaded the `CLAUDE.md` and `AGENTS.md` of the directory you started in. It did not load the rules of the repo the plan changes, and it does not know whether that repo has a shipping skill of its own. Do this once for every repo the plan touches, before building in it.

1. **Walk up from the repo root to `$HOME`.** In every directory on the way, read `AGENTS.md`, `CLAUDE.md`, the `AGENTS-*.md` files those two link to, and any `.claude/skills/*/SKILL.md` or `.agents/skills/*/SKILL.md` whose name or description covers shipping, PRs, review or release. Most of these live in a monorepo umbrella above the service repo.
2. **Check the skills this session already has.** A plugin skill whose description says it ships or opens PRs for this codebase (for example `upspeech:upship`) is the repo's own `/ship`. Read its `SKILL.md`, and the skills it delegates to, from the plugin's install path.
3. **Pull out every prerequisite and write it into `STATE.md`** as an unticked checklist under `## Repo rules: <repo>`, each with the file it came from. A prerequisite is anything the repo requires before or around opening a PR: base branch, branch naming, a question to ask before building (a feature flag, say), gates to run, a command or status that must pass after the push, PR body lines, screenshot hosting, linked issues, docs or parity records to update, labels, reviewers.
4. **The repo's rule wins** wherever it and this command disagree about the repo: base branch, gates, PR format, where screenshots go, who reviews. This command still owns the pipeline: plan, review, polish, behaviour check. Treat the local skill as a source of prerequisites and run this pipeline, so review and PR steps happen once.
5. **Questions the rules say to ask before building** go through `AskUserQuestion` now, unattended included, with your recommendation first.

Done when every repo the plan touches has a `## Repo rules` section in `STATE.md`, an empty one included, and every pre-build question is answered.

## Step 2: Implement

1. **Branch + worktree.** Pick a feature branch name (`feat/<short-slug>` from the task, or the JIRA ticket if the task names one). **By default, create it in a fresh git worktree** (see the `stacked-prs` skill's Workflow step 2, "Create the stack", for the same pattern), e.g. `git worktree add ../<repo>-<slug> -b <branch>`, and do all implementation there so the user's current checkout stays untouched. Note the worktree path; every later step (review, tests, screenshots, PR) runs from it. With `--local`, skip the worktree and create the branch in place; never implement directly on `main`/`master`/`develop`. Leave the feature worktree in place when the run ends (the branch isn't merged yet), report its path in the summary and offer to remove it (`git worktree remove <path>`) once the PR merges.
2. **Build it.** Execute the approved plan. Offload research/exploration to `Explore` and `Plan` subagents to keep your context clean; keep one focused task per subagent. Parallel subagents only edit files; you make the commits yourself, one at a time. At most two builders run at once, because each one runs tests and the laptop carries them all; queue the rest. Follow the user's coding rules from `~/.claude/CLAUDE.md` (simplicity-first, surgical changes, no speculative features).
3. **Comments are rare and short.** Write a comment only where the code cannot say it itself: a non-obvious constraint, a workaround and what forces it, a unit or an invariant. Default to none. A comment that restates the line below it, narrates the change, or cites a plan number, a PR, a ticket or a date is noise, and a reviewer reading the diff has that context already. Never open a file or a function with a multi-paragraph banner explaining the feature. Where a decision genuinely needs recording, it goes in the commit message, the PR body or an ADR (Step 7), all of which are searchable and none of which are re-read on every future edit. This applies to your own new comments and to any you touch while editing.
4. **Frontend work.** When a step builds or changes UI, invoke the **`build-ui`** skill and follow it through its Phase 5 Quality Gate (the branch, Design Context, Shape and directions, the build, LINT and `/impeccable critique`, then the gate). **Stop after the gate.** Its close-out (`/code-review`, `/polish-loop`) is Steps 3 and 4 below, and running it here does that work twice. Reaching for `frontend-design` alone loses the direction step and the outside critique.
5. **Verify as you go.** After each meaningful chunk, run the project's checks, tests, typecheck, lint/format (detect from `package.json` scripts, `Gemfile`, etc.). Treat the task's success criteria as the goal: changed behavior should have a test that passes. **Gate:** no green suite, no Step 3. A red or skipped suite is not a reason to keep going and mention it later; fix it, or stop and report what is failing. The same gate applies at Step 3 to Step 4: unapplied CRIT or HIGH findings block polish.

   Mid-work and for every inversion below, run the affected test files and the typecheck. Builders stop there: the full suite is yours, run once per chunk from the main session. One command at a time: suites, builds and typechecks run sequentially, never alongside another suite. A stack follows the run budget in the `stacked-prs` skill, step 3: the full suite runs once, on the top branch. Wrap anything that can hang in `timeout`. A subagent stuck 30 minutes on one step stops and reports where it is. Copy these rules into every builder or fixer brief.
6. **Every schema object the diff adds gets a test at the level the app uses it.** A migration spec asserting the index exists passes just as happily once you drop the index, so on its own it guards nothing. Cover each kind the diff introduces:
   - **Unique index**: a duplicate write through the app raises, and any code relying on conflict tolerance (`insert_all`, upsert, `create_or_find_by`) tolerates a staged conflicting row instead of raising.
   - **NOT NULL, default, or check**: the app's own write path honours it.
   - **Read index**: the consumer's query still lists it in `EXPLAIN`'s `possible_keys`. Assert `possible_keys` rather than `key`, since which index the optimizer picks depends on table size and a fixture is always tiny.
   - **Batch or chunk constant**: stub it small and assert the loop chunks. A constant of 1,000 is never reached by a fixture, so it ships unexercised.

   Each lands with an **inversion**: remove the object, watch the test fail, put it back. Done means every object the diff adds has been through that.
7. **Keep a run log.** Maintain `.ship/<slug>/STATE.md` with one line per plan step and the commit sha once it lands. Add `.ship/` to `.gitignore` if it is missing. In a new session, resume from STATE.md plus `git log`, and trust both over what the chat remembers.

## Step 3: Code review + apply

Run the full multi-agent review on the diff (the `/code-review` workflow, inlined here):

1. Assemble the diff (`git diff <base>...HEAD`; on a stack, the top branch against the trunk, reviewed once for the whole stack, with each finding fixed on the layer that owns it) and read project context (`CLAUDE.md`, `AGENTS.md`, manifests).
2. **Triage, then fan out.** Read Step 3 of `~/.claude/skills/code-review/SKILL.md` and apply its table to the changed paths. Its "Skip when" column names what drops each reviewer. Invoke the ones it selects **in parallel, in one message**, and name the ones you dropped and what dropped them. On a small diff that adds no table, index or new module, also drop `performance-reviewer` and `architecture-reviewer`. `security-reviewer` and `correctness-reviewer` always run.
3. **Vet** the findings, open the cited code and confirm each CRIT/HIGH and any finding resting on a factual claim before trusting it. Drop the ones whose premise doesn't hold. (Reviewers over-report.)
4. Aggregate into the severity table + per-file format.

**Default:** apply every vetted substantive finding (all CRIT/HIGH, plus substantive MED), skipping pure nits unless they're trivial, and say in one line what you applied. **Gate (only with `--gated`):** present the vetted findings and ask which to apply via `AskUserQuestion` (default selection: all CRIT/HIGH + substantive MED, nits optional).

Apply the chosen fixes, then re-run the project checks to confirm still-green.

## Step 4: Polish

**Small lane:** skip this step.

Invoke the **`polish-loop`** skill (audit → fix → critique-loop until clean). Let it run to a clean pass. Re-run checks once more if it touched code.

## Step 5: Run it, then UI screenshots

**Behaviour check, for any change in behaviour, backend included.** A green suite alone proves little here. Write down the result you expect to observe on every path the change touches, run the real app (the `run` skill), and record PASS, FAIL, or COULDN'T-VERIFY next to each in STATE.md. FAIL goes back to Step 2.

**Shape dev until every path runs.** When a path needs state dev lacks (a record of the kind the change touches, an account on the plan or role it needs, data in the format it handles), build a **fixture** through the app or its API with the seeded test accounts. When no account can reach a rule today (a date gate, a grandfathering cutoff, a trial), deploy a temporary **dev-only backend** that lifts it, run the check, then redeploy the branch's own code and confirm dev answers as before. Script each fixture and backend switch so the next run can repeat it. All of this happens on dev or staging; production, real email and real payments stay out of it. List every change you made to dev in STATE.md and in the PR's Testing section.

COULDN'T-VERIFY is reserved for what no environment you control can reach (a store review, a third party's live system). It names what would verify it, and the PR reports it as such. Done when every expected result reads PASS, or COULDN'T-VERIFY with that name.

**Extremes sweep, for any change that renders, stores or computes a value that comes from data.** A name, a title, a list, a count, a date, an optional field: anything a real user or the database supplies rather than the code. The happy path tests one ordinary value; the bugs live at the extremes.

1. **Map the extremes.** Give an `Explore` subagent the diff and have it return a table: one row per data-driven value the diff touches, the surfaces that show or use it (component, endpoint, job), and the extremes that apply from this list:
   - **Text**: empty, one or two characters, the longest real value, one long word with no space to break at (60 characters), accents and non-Latin script, the longest translation of every string around it.
   - **Collections**: zero, one, exactly a page, one past a page, hundreds.
   - **Numbers and dates**: zero, negative, very large, today, far past, a timezone or DST boundary.
   - **Optional fields**: null or missing, as the API actually sends it.
   - **Layout**: the narrowest width the surface renders at, dark mode, and any neighbour that changes its width (a sidebar collapsing, a panel opening).
   - **State**: the value changing mid-action (a selection that moves while a request is in flight).
2. **Probe, two at a time.** Spawn one subagent per surface in the table, at most two running at once. Each writes a test or story per extreme that asserts the visible result (fits its container, wraps, truncates with the full value reachable, shows an empty state, rejects, paginates), reads its own surface's code, and reports which extremes it expects to fail and why. Probes write files only; they run nothing.
3. **Run once, then fix.** Run every probe's tests together in one scoped run, so the machine carries one suite at a time. Fix each failure on the branch, and prove each fix by inversion: undo it, watch its test go red, put it back.
4. **Look at it.** For UI, the screenshots below include the worst extreme of each surface that changed, captured in the real app where the data can be shaped (a route that rewrites an API answer is enough).

Done when every row in the table is either covered by a passing test that failed before its fix, or marked unreachable with the constraint that makes it so (a column limit, a validation, an enum). Record the table in STATE.md; its summary goes in the PR's Testing section.

**Done-when check.** Give a fresh subagent the final diff and the plan's "done when" line. It names each clause the diff leaves unmet. Any unmet clause is a stop.

Decide whether this is frontend work: `--ui` forces yes, `--no-ui` forces no; otherwise auto-detect, does the diff touch components/pages/styles/templates (`.tsx`, `.jsx`, `.vue`, `.svelte`, `.css`, view templates, Storybook)? If no UI, skip to Step 6.

If UI:
1. Launch the app (use the `run` skill or the project's dev script). Wait for it to be ready.
2. With the **chrome-devtools** MCP, navigate to each affected route/page, set a sensible viewport, and `take_screenshot`, capture the before/after-relevant screens (and a mobile width if the change is responsive). Save them to a temp dir.
3. **Inspect every capture.** Open each image file you took, whichever step took it, and go over the whole frame, including the parts the diff left alone. Log it in STATE.md as `clean`, or with one line per **defect**: content clipped or spilling out of its container, siblings out of line, text truncated beside free space, text or a control too faint to see, the same thing in two colours, a wrong value or label. Something the fixture caused is logged as that, with the cause.
4. **Fix every defect in this run, whoever introduced it.** Fix the cause, grep for the other places that share it, and fix those too. It goes on this branch in its own commit, or in its own PR when it sits on a screen the task never touches. Then recapture and go back to 3. One that needs a decision from the user is asked as a question in the summary. Done when the latest capture of every screen is logged `clean`.
5. The `clean` captures get published to the `pr-assets` branch in Step 6. Stop the dev server when done.

For a native/mobile target, the same list applies with the simulator's own screenshot tool (XcodeBuildMCP or `simctl`). Where no simulator can run it, note that screenshots need a manual capture.

## Step 6: PR + open

**If the run produced more than one reviewable change, stack the PRs.** Invoke
the **`stacked-prs`** skill and follow it instead of opening one branch with a
combined diff. That is the default whenever the task has an execution order
(several plans, "one by one", "separate reviewable PRs", fixes that must land in
sequence). One self-contained change stays one PR; the rest of this step is then
the whole of it.

Unless `--no-pr`:

0. **Tick the Step 1.5 checklist.** Every item in `STATE.md` is done, or marked as not applying with a reason. An open item means no PR. Items that need a pushed branch or an open PR, such as a command that posts a commit status, run right after `gh pr create` in item 6, and the summary reports their result.
1. Commit anything uncommitted with a concise conventional-commit message (`feat:`/`fix:`/`refactor:`…). **Never mention Claude or Anthropic** in commits or PR text.
2. Squash WIP and fixup commits before pushing, without `rebase -i`: `git reset --soft <base>` then recommit, or `GIT_SEQUENCE_EDITOR=: git rebase --autosquash <base>`. Then push the branch.
3. **Publish screenshots to the `pr-assets` branch** (only if Step 5 captured any). This is how UpSpeech PRs embed images, they live on a dedicated orphan branch, so they get permanent GitHub-hosted URLs without polluting the feature-branch diff:
   - Derive `<owner>/<repo>` from `gh repo view --json nameWithOwner -q .nameWithOwner`.
   - Use a throwaway worktree so the working tree is untouched: `git worktree add --detach /tmp/<repo>-pr-assets`. Inside it, check out the branch if it exists (`git fetch origin pr-assets` then `git switch pr-assets`), else create it orphan (`git switch --orphan pr-assets` then `git rm -rf .` to empty the tree).
   - Copy the screenshots into a per-PR subfolder named for the branch slug: `<branch-slug>/<screen>-<viewport>.png` (e.g. `feat-roi-calc/dashboard-desktop.png`).
   - `git add` them, commit (`chore: pr-assets for <branch>`), `git push origin pr-assets`, then `git worktree remove /tmp/<repo>-pr-assets`.
   - The raw URL for each is `https://github.com/<owner>/<repo>/blob/pr-assets/<branch-slug>/<file>.png?raw=true`. Embed each as a click-to-zoom self-link `[![alt](<url>)](<url>)`; lay before/after or responsive shots in a `| Desktop | Mobile |` markdown table.
4. Draft the PR body in the user's plain voice, with the screenshot URLs from step 3 embedded:
   - **What & why**: 2–4 sentences.
   - **Links**: when the run answers to a plan, a one-line row under What & why linking the plan file, any decision record it rests on, and **the plan's board issue**. Find the issue by its plan title with `gh issue list --repo <owner>/<plans-repo> --search "<plan title>" --state all`. Write a cross-repo issue reference in full (`UpSpeech/upspeech#187`), never a bare `#187`, which would point at the code repo. Do not write `Closes`/`Fixes` on it: GitHub does not auto-close across repositories, so the keyword reads as done and closes nothing. A plan whose issue you cannot find gets the plan link alone, plus one line in the summary saying the issue is missing, because a plan with no card is invisible on the board.
   - **Changes**: short bullets of the substantive changes.
   - **Door**: one-way or two-way, judged by `~/.claude/one-way-doors.md`.
   - **Blast radius**: what breaks, and for whom, if this is wrong.
   - **Review**: one line: findings applied / how many vetted-and-dropped.
   - **Testing**: what you ran and that it's green, the Step 5 behaviour check result, and the extremes the sweep covered, naming the ones that found a bug.
   - **Evidence**: before → after for the behaviour that changed, with the `pr-assets` screenshots embedded for UI work. Where nothing was captured, write "Not captured" and describe no results.
5. **Gate (only with `--gated`):** show the drafted title + body and confirm before creating via `AskUserQuestion`. Without it, go straight to creating the PR.
6. Create the PR: `gh pr create` against `--base` (or the default branch) with that body. **Never mention Claude or Anthropic** in the PR text. Then open it (`gh pr view --web`) and show the screenshots inline in the chat summary.
7. **Critique rounds (only when a `critique-loop` ran before the PR, in Step 2 or Step 4).** Post its saved `round-N/` comments on the new PR, one per round, in order, each as `critique-loop` step 11 defines it. Done when the PR shows every round.
8. **Visual recap (only with `--recap`).** Invoke the `visual-recap` skill on the just-opened PR to produce an interactive recap (diagrams, file map, annotated diff). It defaults to **local-files mode**, never publish to a hosted shareable link, since these diffs can touch patient-data code. Skip silently if the skill isn't installed. Without `--recap`, don't run it.

## Step 6b: Record it in `plans/`

Skip with `--no-plan`, or when the repo has no `plans/` directory and no equivalent plan index.

A plan whose status row still says TODO after it shipped costs someone a wasted run: they pick a finished plan off the index, build against it, and find the work already in the tree. Closing that loop is part of shipping, not paperwork after it.

1. **Find the plan.** Use `--plan` if given. Otherwise match the task against `plans/` by number and by title. If nothing matches, say so in one line and skip the rest of this step. Do not invent a plan file.
2. **Update its status row** in the plan index (`plans/README.md` or equivalent) to record this PR: the repo, the PR link, and what the PR actually contains. Keep it evidence-first in the index's existing house style, and **name the plan, never just its number**, because the reader does not know plans by number.
3. **Update the plan file itself** where it carries executor notes or a stage list, marking the stage this run delivered. Where the plan turned out to be wrong about the codebase, record the correction next to the claim rather than deleting it. That note is worth more than the original text.
4. **Add a promotion-checklist row** when the plan ships onto a staging branch with a prod-side action attached (a data migration to run, a flag to flip, a constant to pin). The index's own instructions say to keep that list current; this is where it gets kept.
5. **Open the plan update as its own PR** when `plans/` lives in a different repo from the code, which is the normal case in a multi-repo workspace. One PR per repo touched, so a code PR and a plan PR is two PRs, both reported in the summary.
6. **The board issue is closed by hand, from the last PR that finishes the plan.** Cross-repo auto-close does not fire, and a plan spanning three repos is only done when the last of them merges. Until then leave the issue open with its PR links on it. When the plan has no issue, file one in the same sitting (`node plans/sync-board.mjs sync --only NNN` in this workspace) rather than leaving the row uncarded.

## Step 7: Summary

**Decisions first.** When the run settled something hard to reverse, surprising without context, and a real trade-off, judged against what shipped and not what the plan intended, record an ADR through the `domain-modeling` skill.

Close with a tight recap: branch, worktree path (and the `git worktree remove` one-liner for after merge), PR URL, the plan row you updated (Step 6b), what the review caught and what you applied, test status, and (for UI) the screenshots. No preamble, no filler.

## Step 8: After the merge

Not part of the unattended run: `/ship` opens PRs and never merges them, so this step fires later, when the merge actually happens. Run it when the user merges in this session (the common case, "ok merge it" right after the PR), or when `/ship` is pointed at a PR that is already merged.

1. **Move the status row from in-review to merged**, recording the squash sha and the branch it landed on. A row that names a PR but not its sha cannot be checked later against the tree.
2. **Say whether it reached production.** On a staging-first repo, merging to the staging branch is not shipping to users. Write which of the two happened, so nobody reads "MERGED" as "live".
3. **Tick or add the promotion-checklist row** from Step 6b item 4, with the command that has to run and the environment it runs against.
4. **Record what the merge taught you**, if anything: a defect found on the way, a claim in the plan that did not survive contact with the code, an ordering constraint between repos. This is the part that stops the next executor repeating the run.
5. **Remove the feature worktree** (`git worktree remove <path>`) once its branch is merged.

## Composing with wayfinder

`wayfinder` and `/ship` sit at opposite ends of one pipeline and never overlap:

**wayfinder decides what to do** (a map of decision tickets under `.scratch/<effort>/`), **`improve` specifies how to do it here** (a self-contained plan in `plans/`), **`/ship` builds and opens the PR.** Step 1 already calls `improve`, and `improve` already globs `.scratch/*/map.md`, so a run inherits the map without being told about it. The rules below are the parts that need saying out loud.

- **`/ship` cannot invoke wayfinder, by design.** `/ship` and `wayfinder` both set `disable-model-invocation: true`, so each runs only when you type it. The rest of the chain (`grilling`, `prototype`, `research`, `domain-modeling`, `improve`) is model-invocable, which is why Step 0.5 can escalate a vague task to `grilling` on its own but hands a foggy one back to you.
- **Most new work never needs a map.** Wayfinder's own charting step says so: if breadth-first questioning surfaces no fog, and the journey fits one session, there is no map to draw. That is Step 0.5 shape 2, and `/ship` handles it start to finish.
- **Never resolve a wayfinder ticket with `/ship`.** Wayfinder is plan-don't-do, one ticket per session, and most of its ticket types are HITL: the human answers for themselves. An unattended executor resolving a grilling ticket has answered its own question, which is the exact failure that skill warns about. If the task names a ticket rather than a plan, stop and point at `/wayfinder`.
- **Pass the map through.** When the task names an effort or a map, hand `improve` the map path along with the task, so **Decisions so far** binds the plan instead of being rediscovered.
- **Fog is a STOP condition.** If building needs an answer sitting in the map's **Not yet specified**, do not pick one. Stop, name the open ticket, and hand back. Guessing there silently overwrites a decision the human has not made.
- **Out of scope is out of scope.** Work the map ruled out does not re-enter through a plan, a review finding, or a polish pass.
- **Refer to maps and tickets by name**, never a bare id, in the PR body and in the summary. Same rule the plan index gets in Step 6b, for the same reason.
- **The map and `plans/` are separate artifacts.** Step 6b writes to `plans/`. It does not close tickets, edit `map.md`, or touch Decisions-so-far; only a wayfinder session does that.

## Important

- **Unattended is the default.** `--gated` puts the three approval gates back. Skipping the gates is not license to guess: on genuine ambiguity, or a call the user would clearly want to make, still stop and ask.
- **Verify a plan before building it.** An index row is a claim about the code, not the code. Check the artifacts exist before executing a plan, and treat a finished plan as a STOP.
- **Stop on red.** A failing suite or a genuine ambiguity halts the pipeline and surfaces to the user; don't push through it.
- Reuse the existing skills/agents (`improve`, `polish-loop`, `frontend-design`, `stacked-prs`, the reviewer subagents) rather than reimplementing their logic here.
- This is one command; if the user only wants part of the flow, point them at the underlying skill (`/improve`, `/code-review`, `/polish-loop`) instead of running the whole thing.
