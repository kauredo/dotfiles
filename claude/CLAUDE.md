# Global Context

## Personal Knowledge Base

Personal projects, tasks, or life organization: check my Obsidian vault at `~/Notes/`, starting with `AGENDA.md` for current priorities and open threads. The vault's own `AGENTS.md` has the full instructions.

---

## Stack Preferences

- **Mailer (personal projects):** AhaSend, free tier, REST API at `api.ahasend.com/v2`. Use this by default when adding email to any personal project.
- **Checks (personal projects, on this laptop):** when I work on a project under `~/code/personal/` from this computer, including its worktrees anywhere (`~/.t3/worktrees/…` too), its checks run here or not at all. Never push in order to get a CI run, and never wait on a hosted runner (Ubicloud or any other) as a merge gate. The local gate passing is what green means. Leave the repos' workflow files alone: the hosted CI stays for my OpenClaw work, which runs elsewhere. If a repo's own docs say to wait for CI, this rule wins when working from here.

### Design stack (when building UI / pages / sites)

Which door:

| Situation | Entry point |
|---|---|
| New project or new page | `build-ui` |
| New feature with UI | `/ship`, which invokes `build-ui` at its implement step |
| Redesign, restyle, reskin or polish of something that exists | `build-ui`, redesign branch |
| A new section, state or screen inside a settled identity | `build-ui`, extension branch |
| Small tweak (spacing, one color, one component) | Just do it, then `/impeccable critique` if it is user-facing |
| A value I can only judge by eye (radius, shadow, easing, spring) | `dial-in`: live sliders in the running app, written back to source |
| "Does this look AI-generated?" | `build-ui` Phase 4 steps 0 and 1: LINT, then `/impeccable critique` |

Full detail lives in the `build-ui` skill.

---

## Coding Guidelines

### 1. Before Acting

Pick the gate that matches the task:

- **Ambiguous intent** (unclear scope, several valid readings, or a tradeoff that is mine to decide): ask with `AskUserQuestion`, stating your assumptions in the question.
- **Clear intent, but 3+ steps or an architectural decision**: enter plan mode.
- **Everything else**: state a brief plan inline, each step paired with its check, then act.

If a simpler approach exists, say so, and push back when warranted. If something goes sideways mid-task, stop and re-plan.

### 2. Simplicity and Surgical Changes

Write the minimum code the request needs, in the style of the surrounding code. If it could be 50 lines instead of 200, write the 50. Handle only errors that can actually happen.

Every changed line traces directly to the request. Clean up the orphans your own change created (imports, variables, functions it left unused), and mention any other dead code instead of removing it.

### 3. Goal-Driven Execution

Turn each task into a verifiable goal, then loop until it passes:

- "Add validation" → "Write tests for invalid inputs, then make them pass"
- "Fix the bug" → "Write a test that reproduces it, then make it pass"
- "Refactor X" → "Ensure tests pass before and after"

### 4. Read the Real Docs

Third-party API, library, framework, CLI, cloud service, or SDK behavior: invoke `read-the-damn-docs` before answering or integrating from memory.

### 5. Git Commits

- When I ask you to commit: stage relevant files, write a concise commit message, and commit. No push unless asked.
- **Never mention Anthropic or Claude** in commit messages or co-author lines.
- Follow the repo's commit convention (`feat:`, `fix:`, `refactor:`, etc.). Read `git log --oneline -5` first if the convention isn't obvious.
- Stage files **by name**. Never `git add -A` or `git add .`, and never stage anything that could hold secrets (`.env`, credentials, keys).
- If a pre-commit hook fails, fix it and make a NEW commit. Never amend.
- The message body is prose I will read, so `writing-style.md` applies to it. The conventional-commit format is the only part that is exempt.
- When I ask you to merge a branch, run `/code-review` on it first, unless `/ship` already reviewed that exact diff. Merge once its CRIT and HIGH findings are fixed or I waive them.

### 6. Shell Commands the Checker Can Read

Run every shell command as a program with plain arguments, so the permission checker can read it: `docker exec app bundle exec rspec spec/foo_spec.rb`. A script quoted into `bash -c`, `sh -c` or `eval` is opaque to the checker, which stops and prompts me even in bypass mode, and a background agent sits stalled on that prompt.

- Longer than one command: write a script file and run the file.
- Pipes, filters and redirects go outside any wrapper, on its output.
- Copy, move and delete with `/bin/cp -f`, `/bin/mv` and `/bin/rm`. oh-my-zsh's `common-aliases` turns plain `cp`, `mv` and `rm` into `-i`, which asks first. With no answer coming, `cp` can hang, and `rm` skips the delete but still exits 0, so the next command in a chain runs as if the file were gone. Script files and `find -exec` run the plain binaries; the aliases only bite one-liners.
- Every subagent brief that involves shell commands carries this rule.

### 7. Fresh Worktrees

A git hook (`~/code/dotfiles/lib/worktree-env.sh`) copies the main checkout's `.env*` files and Rails keys into every new worktree and prints what it copied. **Mass failure in a worktree is a missing env file until you rule it out**: every request 404s, or every test runs to its timeout. Compare `.env*` with the main checkout before reading a single test.

Dependencies stay behind. The repo's docs say whether to install or link them.

### 8. Fable-Tier Security Phrasing

If you are a Claude Fable or Mythos-tier model (`claude-fable-*`) and are writing up security findings or delegating security review, read `~/.claude/fable-security-phrasing.md` first.

@writing-style.md
@suggest-skills.md

<!-- github-pending-review.md is not imported here, /code-review loads it on demand by path when posting a pending PR review. -->
