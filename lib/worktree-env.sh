#!/bin/bash
# Git post-checkout hook, set for every repo in gitconfig. `git worktree add`
# leaves ignored files behind, so an app starts there with no .env and its
# tests fail on every request. This copies the env files and Rails keys over
# from the main checkout. It never replaces a file and never fails the checkout.
#
# Args from git: <previous HEAD> <new HEAD> <1 for a branch checkout>
# Check: lib/worktree-env.test.sh

# A new worktree has no previous HEAD. Any other checkout stops here.
[[ "$1" =~ ^0+$ ]] || exit 0

here="$(git rev-parse --show-toplevel 2>/dev/null)" || exit 0
# Git points these at the new worktree, and the calls below read the main one.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_PREFIX
main="$(git -C "$here" worktree list --porcelain | sed -n '1s/^worktree //p')"
[ -n "$main" ] && [ -d "$main" ] && [ "$main" != "$here" ] || exit 0

copied=()
while IFS= read -r -d '' file; do
  case "/$file" in
    */.env | */.env.* | */config/master.key | */config/credentials/*.key) ;;
    *) continue ;;
  esac
  [ -e "$here/$file" ] && continue
  mkdir -p "$here/$(dirname "$file")" &&
    /bin/cp -p "$main/$file" "$here/$file" &&
    copied+=("$file")
done < <(git -C "$main" ls-files -z --others --ignored --exclude-standard --directory 2>/dev/null)

[ ${#copied[@]} -gt 0 ] && echo "worktree-env: copied from the main checkout: ${copied[*]}" >&2
exit 0
