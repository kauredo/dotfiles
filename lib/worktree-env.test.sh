#!/bin/bash
# Check for worktree-env.sh, through the real git config: run it after changing
# either. Works in a temp repo and prints "ok" or the first thing that is wrong.
set -e
fail() { echo "FAIL: $1" >&2; exit 1; }

tmp="$(mktemp -d)"
trap '/bin/rm -rf "$tmp"' EXIT
main="$tmp/main repo"
git init -q "$main"
cd "$main"
mkdir -p apps/web config node_modules/pkg
printf '.env*\n!.env.example\n*.key\nnode_modules\nnotes.txt\n' > .gitignore
echo tracked > .env.example
git add .gitignore .env.example
git -c user.name=t -c user.email=t@example.com commit -qm init
echo root > .env
echo web > apps/web/.env.local
echo key > config/master.key
echo no > notes.txt
echo no > node_modules/pkg/.env

wt="$tmp/new tree"
git worktree add -q --detach "$wt" 2> "$tmp/out" || fail "worktree add failed: $(cat "$tmp/out")"
[ "$(cat "$wt/.env")" = root ] || fail "root .env not copied: $(cat "$tmp/out")"
[ "$(cat "$wt/apps/web/.env.local")" = web ] || fail "nested .env.local not copied"
[ "$(cat "$wt/config/master.key")" = key ] || fail "master.key not copied"
[ ! -e "$wt/notes.txt" ] || fail "copied an ignored file that is not an env file"
[ ! -e "$wt/node_modules" ] || fail "copied from node_modules"
[ -z "$(git -C "$wt" status --short)" ] || fail "the worktree is dirty"

# A later checkout leaves the worktree's own edit alone.
echo mine > "$wt/.env"
git -C "$wt" checkout -q -b topic
[ "$(cat "$wt/.env")" = mine ] || fail "a checkout replaced the worktree's .env"
echo ok
