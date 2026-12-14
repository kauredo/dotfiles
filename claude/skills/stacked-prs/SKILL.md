---
name: stacked-prs
description: Split work that would be one large PR into a chain of small PRs, each based on the one below it, using the `gh stack` extension. Use whenever a task produces more than one reviewable change, when a plan set has an execution order, or when the user says "stack the PRs", "one by one", or "separate reviewable PRs".
---

# Stacked PRs

One 2,000-line PR gets a rubber stamp. Six 300-line PRs get read. A stack keeps
each PR small and reviewable while the branches still build on each other, so
you never wait for review round one before starting round two.

Reference: <https://gh.io/stacks-overview>

**Default to a stack whenever work splits into more than one reviewable change.**
The alternative, one branch with one giant diff, is what this exists to avoid.

## When not to stack

- One self-contained change. A stack of one is a PR.
- Changes with no ordering between them that touch disjoint files. Open them as
  independent PRs off the trunk instead; a stack implies "read these in order".
- The repo uses a merge queue you have not checked works with stacks. `gh stack
  merge` adds the whole stack to the queue; confirm that is what the team wants.

## Prerequisites

`gh stack` is a `gh` extension, not built in:

```bash
gh extension list | grep -q stack || gh extension install github/gh-stack
gh stack --help
```

If the extension will not install, fall back to plain chained PRs: create each
branch off the one below it, open it with `gh pr create --base <parent-branch>`
(the trunk for the bottom one), and say in each body which PR it stacks on. That
gets the review ergonomics without the tooling. Merging then follows
[Merging by hand](#merging-by-hand-without-the-extension).

## The shape

Each branch is based on the previous one, and each PR targets its parent rather
than the trunk. So a PR's diff shows only its own change:

```
main
 └── 01-plans-index        PR #40  base: main
      └── 02-tenant-scope   PR #41  base: 01-plans-index
           └── 03-tests     PR #42  base: 02-tenant-scope
```

## Naming

Prefix each branch with its position, zero-padded: `01-`, `02-`, `03-`. The
prefix survives `git branch` output, `gh stack view` and the PR list, so the
read order is visible without opening anything. After the prefix, use the repo's
normal convention (`fix/`, `feat/`, `test/`), for example `01-fix/tenant-scope`.

Where the work comes from a numbered plan set, **order the stack by execution
order, not by plan number**, and put the plan number in the PR title so the two
stay linkable.

## Workflow

### 1. Plan the split before touching a branch

Write the list down first: one line per PR, in the order a reviewer should read
them. Each entry needs a reason it is its own PR. If you cannot say why two
entries are separate, they are one PR.

The split that reviews best is usually by **reason to change**, not by file.
Tests that pin current behaviour, then the behaviour change that inverts them,
is two PRs even though they touch the same file.

Put the safest layers at the bottom (renames, tests, pure refactors) and the
riskiest on top (behaviour changes, migrations). The lower half can then merge
while the risky review is still going, and a revert of the top layer leaves the
rest intact.

When you are splitting an existing branch, leave it untouched as the reference.
Cut the layers from a copy (`git branch <original>-reference <original>`) and
keep the original until the split is proven in step 3.

### 2. Create the stack

Every `gh stack` command acts on the worktree it runs in: it checks out
branches there and writes the stack metadata there. Agent shells reset the
working directory after each command, so pin every call to the stack worktree:
`git -C ../<repo>-stack ...` for git, and for `gh stack` a scratchpad script
that runs `cd ../<repo>-stack && exec "$@"` (called `instack.sh` below).

```bash
git worktree add ../<repo>-stack -b 01-<slug>   # keep the user's checkout clean
sh instack.sh gh stack init 01-<slug>           # trunk defaults to the default branch
```

To adopt branches that already have PRs, pass them bottom to top
(`sh instack.sh gh stack init branch-a branch-b`), then
`sh instack.sh gh stack rebase --no-trunk` so each one sits on the branch below
it.

Then, for each subsequent PR:

```bash
# ...make the changes for this layer, run the checks...
git add <files by name>
git commit -m "fix(api): ..."
gh stack add 02-<slug>        # branches from the current tip
```

`gh stack add -Am "msg" <branch>` stages and commits in one go. Do not use it
here: `-A` stages untracked files indiscriminately, which is exactly the
`git add -A` this user's rules prohibit. Stage by name, commit, then `gh stack
add <branch>` with no flags.

### 3. Verify: full suite on the top, light checks below

**After splitting an existing branch, the top layer must show an empty diff
against the original:** `git diff <original> <top-branch>` prints nothing. Any
output is a hunk that fell between layers or got added along the way. Fix it
before submitting, then delete the reference copy.

**The full suite runs once, on the top branch.** The top holds every layer, so
one green full run there covers the stack. Running it on every layer multiplies
the cost by the stack's height and, on a laptop, makes the machine unusable.

**Each lower layer stays green on what it touches.** A layer that only compiles
because of a fix in the layer above is a broken commit in the history, and the
typecheck is what catches it cheaply.

**Run budget:**

- **Inside a layer:** the typecheck plus the test files the layer touches.
- **Closing a layer:** the same, before the next `gh stack add`. A layer that
  cannot pass its own tests alone belongs merged into its parent.
- **After a cascade** (`gh stack rebase`): typecheck every layer; rerun a
  layer's touched tests only where the rebase hit conflicts.
- **Before `gh stack submit`:** typecheck every layer bottom to top, then the
  full suite once on the top branch. A failure found on the top is fixed on the
  layer that owns it (step 6), then the top runs again.
- **CI:** where the repo's CI runs on every PR of a stack, the result that
  gates the merge is the top PR's. A red lower PR whose failure the top run does
  not show is a layer-isolation bug: fix it on that layer.

One command at a time. Suites, builds and typechecks run sequentially, never in
parallel with each other or with another builder's suite. Wrap anything that
can hang in `timeout` (`timeout 900 npm test`) and report a timed-out command
with where it stopped.

**Review once, on the whole stack.** The full multi-agent review reads the top
branch's diff against the trunk (`git diff <trunk>...<top-branch>`), one pass
for the stack. Each finding is fixed on the layer that owns the code, then
cascaded (step 6).

The same holds for prose. A layer's changelog entry, docs and any measured
number (bundle size, query count, benchmark) describe that layer alone, so
re-measure per layer. A figure taken from the full branch is wrong on every
layer below the top.

### 4. Submit

```bash
gh stack submit --auto --open
```

`--auto` skips the interactive editor (which needs a TTY an agent does not
have). `--open` marks them ready for review rather than draft. Then set the real
titles and bodies per PR:

```bash
gh pr edit <n> --title "..." --body-file <path>
```

`--auto` generates titles from commit subjects, which are terse. Write each body
properly; the per-PR body is most of a stack's value.

**PRs that already exist** can join a stack without local tracking. List them
bottom to top:

```bash
gh stack link 41 42 43     # PR numbers, URLs or branch names; add --base <trunk> if not the default
gh stack link 7 48         # 7 is a stack number: appends 48 to the top of that stack
```

`link` pushes branch arguments, opens PRs for branches that have none, and adds
to a stack that already exists without removing its members.

### 5. Each body says where it sits

Every PR in a stack opens with its position, because a reviewer landing on PR 4
from a notification has no idea what is below it. GitHub shows the stack in its
own PR UI, but `gh stack submit` writes only a footer into the body, so the
position line is the body's only navigation:

```markdown
**Stack position 4 of 7.** Based on #42 (plan 003, characterization tests).
Review #40 → #41 → #42 first, since this diff assumes them.
```

Then the usual What & why / Changes / Testing.

### 6. After a review fix on a lower PR

Fix it on the branch that owns it, then cascade:

```bash
git switch 02-<slug>
# ...fix, stage by name, commit...
gh stack sync          # rebases every branch above onto the new tip and force-pushes
```

`gh stack sync` uses `--force-with-lease --atomic`. On a conflict it restores
every branch to its original state and tells you to run `gh stack rebase` to
resolve interactively. Never fix a lower layer's problem in a higher layer; that
is how a stack rots into a single unreviewable blob.

### 7. Merging

```bash
gh stack merge --squash --yes        # everything in the stack, atomically
gh stack merge <pr-number> --squash  # everything up to and including that PR
```

Land a stack with `gh stack merge` (or the GitHub stack button), never by
merging one layer at a time. The tool merges the chosen PR and everything below
it as one all-or-nothing operation; a layer merged alone skips that guarantee
and strands the PRs above it on a stale base.

The merge is all-or-nothing: if one PR cannot merge, none do. Merge bottom-up
and only as far as review has actually reached. `gh stack merge` with no
argument takes the whole stack, so pass the PR number when only the lower half
is approved.

Sync the stack onto the trunk first (`gh stack sync`), or the merge replays a
stale base. `gh stack merge --squash` produces **one squash commit per PR**, not
one for the whole stack, so the per-PR history survives on the trunk.

**The GitHub button does the same thing.** Once `gh stack submit` has linked
the PRs, the top PR's merge box shows **Squash and merge stack (N)**. It lands
the whole stack atomically, as one squash commit per PR, exactly like
`gh stack merge --squash --yes` (confirmed 2026-09-24: four PRs became four
commits on `main`). Hand the user either one, and never merge a stack PR by PR
from the web UI.

**Run every out-of-band deploy before the merge, from the top branch.** When
the trunk's CI ships only part of the system (Vercel ships a Next.js frontend
but not the Convex backend, for example), deploy the rest by hand before the
merge, from the top branch, because only the top holds every layer's change.
Deploying from the trunk ships none of it. Check the deploy landed (a function
list, a health check), then merge.

Afterwards, in this order, from the stack's own worktree:

```bash
gh stack sync --prune                # drop local branches for merged PRs
git worktree remove ../<repo>-stack  # once the whole stack has landed
```

Prune first: `gh stack` only runs from the worktree that created the stack, so
once that worktree is removed, the merged branches have to be deleted by hand.

Prune always leaves one branch behind: the one the stack worktree has checked
out. It cannot switch that worktree to the trunk while the user's checkout holds
the trunk. Remove the worktree, then `git branch -D` that last branch. The
merged branches also stay on the remote; delete the ones the stack created with
`git push origin --delete <branch>...`, listing each by name.

#### Merging by hand, without the extension

This is where a stack gets damaged. Two rules, both learned the hard way:

**Retarget every child to the trunk BEFORE merging its parent.** Merging the
bottom PR with `--delete-branch` does not retarget the next one, it **closes**
it. A closed PR can be neither reopened (`Could not open the pull request`) nor
retargeted (`Cannot change the base branch of a closed pull request`), so the
only recovery is opening a fresh PR for the same branch and losing the review
thread. Retarget first, then the deletion is harmless:

```bash
for n in <children>; do gh pr edit $n --base <trunk>; done
```

**Rebase each branch with `--onto`, never plain `rebase <trunk>`.** Squashing
gives the parent a new sha the child's history does not contain, so a plain
rebase replays the whole ancestry and conflicts:

```bash
git rebase --onto origin/<trunk> <old-parent-head>   # replays only this branch's commits
```

Capture every branch head sha up front, before merging anything: you need the
old parent head after its remote branch is gone. Check the commit count is
unchanged after each rebase rather than checking the tree is identical, because
a moving trunk legitimately changes the tree.

Then **poll `gh pr view <n> --json mergeable` until it returns MERGEABLE**
before calling `gh pr merge`. GitHub recomputes mergeability asynchronously
after a force-push, and an immediate merge fails on a branch that is fine.

#### Mixed stacks

A PR created by `gh stack` refuses a manual retarget: `Cannot change the base
branch because the pull request is part of a stack`. A branch you added later
with plain git is not part of the stack and `gh stack` will not see it.

The extension's metadata lives in `.git/worktrees/<name>/gh-stack`, so `gh
stack` only runs **from the worktree that created the stack**, and only while
that worktree is on a branch the stack owns. `gh stack view` saying "current
branch is not part of a stack" usually means you are in the wrong worktree or on
a hand-made branch, not that the stack is gone.

So for a mixed stack: retarget the hand-made PRs to the trunk, let `gh stack`
land the managed ones, then rebase and merge each hand-made branch by hand.

## House rules that still apply

- Stage files by name. Never `git add -A` or `git add .`, and never stage `.env`
  or anything holding a credential.
- Conventional commits, matching the repo's existing `git log`.
- Never mention Claude or Anthropic in a commit message, a PR body, or a
  co-author line.
- A pre-commit hook failure gets a new commit, never an amend. In a stack an
  amend on a lower branch orphans every branch above it, so this matters more
  here than usual.
- PR bodies follow `~/.claude/writing-style.md`, tier 2.

## Reporting back

Give the user the stack as a list, bottom first, with each PR's number, title
and one-line scope, plus the single `gh stack merge` line that lands it. A wall
of seven PR URLs with no order is worse than one big PR.
