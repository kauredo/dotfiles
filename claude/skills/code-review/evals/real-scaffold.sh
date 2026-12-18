#!/usr/bin/env bash
# Shared by the real-* cases: rebuild a two-commit repo from one of my own
# repos, the parent of a commit that shipped a bug and then that commit, so a
# review sees exactly the real diff and none of the history after it.
# Usage (from a case's scaffold.sh): real-scaffold.sh <repo path> <commit>
set -euo pipefail
src="$1"; sha="$2"
git init -q
git config user.email eval@example.com
git config user.name eval
git -C "$src" archive "$sha^" | tar -x
git add -A && git commit -qm "base"
git ls-files -z | xargs -0 /bin/rm -f
git -C "$src" archive "$sha" | tar -x
git add -A
git commit -qm "$(git -C "$src" log -1 --format=%s "$sha")"
