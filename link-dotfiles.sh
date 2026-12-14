#!/bin/bash

# Symlinks the tracked dotfiles into $HOME so edits in this repo are live.
# Existing real files/dirs at the destination are moved aside to
# <name>.bak.<timestamp> before linking; existing symlinks are replaced.
#
# Machine-specific config that should NOT be tracked goes in the untracked
# escape-hatch files, which the tracked dotfiles source if present:
#   ~/.zshrc.local   ~/.aliases.local   ~/.gitconfig.local

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

link() {
  local target="$1" dest="$2"
  if [ -L "$dest" ]; then
    rm "$dest"
  elif [ -e "$dest" ]; then
    local bak
    bak="$dest.bak.$(date +%s)"
    mv "$dest" "$bak"
    echo "WARNING: $dest was a real file, not a link. Moved to $bak." >&2
    echo "  A tool may have rewritten it with newer content; diff it against $target before deleting." >&2
  fi
  ln -s "$target" "$dest"
  echo "linked $dest -> $target"
}

# Like link(), but never clobbers something that is already there pointing
# elsewhere. Used for the secondary agent tools, where a skill of the same name
# may already be sourced from ~/.agents/skills and repointing it silently would
# change which copy that tool loads.
link_soft() {
  local target="$1" dest="$2"
  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$target" ]; then
    return 0
  fi
  if [ -e "$dest" ] || [ -L "$dest" ]; then
    echo "skipped $dest (already present, not ours)"
    return 0
  fi
  ln -s "$target" "$dest"
  echo "linked $dest -> $target"
}

# Verify the rtk hook matches its recorded checksum before linking it. The hook
# rewrites every bash command Claude Code runs, so a tampered copy must not be
# linked silently.
verify_hook_integrity() {
  local dir="$1"
  [ -f "$dir/.rtk-hook.sha256" ] || return 0
  local sha_cmd
  if command -v sha256sum >/dev/null 2>&1; then
    sha_cmd="sha256sum"
  else
    sha_cmd="shasum -a 256"
  fi
  if (cd "$dir" && $sha_cmd -c .rtk-hook.sha256 >/dev/null 2>&1); then
    echo "rtk hook integrity verified."
    return 0
  fi
  echo "WARNING: rtk-rewrite.sh does not match .rtk-hook.sha256." >&2
  echo "If you changed it on purpose, regenerate the checksum:" >&2
  echo "  (cd $dir && $sha_cmd rtk-rewrite.sh > .rtk-hook.sha256)" >&2
  return 1
}

# This repo's own git hooks (githooks/pre-commit checks skill references).
git -C "$SCRIPT_DIR" config core.hooksPath githooks

# Shell and git dotfiles (repo name -> ~/.name)
link "$SCRIPT_DIR/zshrc"            "$HOME/.zshrc"
link "$SCRIPT_DIR/aliases"          "$HOME/.aliases"
link "$SCRIPT_DIR/gitconfig"        "$HOME/.gitconfig"
link "$SCRIPT_DIR/gitignore_global" "$HOME/.gitignore_global"

# Claude Code config
SRC="$SCRIPT_DIR/claude"
DST="$HOME/.claude"
mkdir -p "$DST/skills"

# Link every top-level claude/*.md (CLAUDE.md, RTK.md, writing-style.md, etc.)
# plus settings.json — so new context files are symlinked by default.
for f in "$SRC"/*.md "$SRC/settings.json"; do
  [ -e "$f" ] && link "$f" "$DST/$(basename "$f")"
done

# Link the contents of each config dir individually (not the dir itself) so any
# plugin-managed files Claude Code places alongside them are left untouched.
for d in commands agents scripts; do
  # Drop a whole-dir symlink left by the previous scheme; otherwise mkdir/link
  # below would resolve through it and write back into this repo.
  [ -L "$DST/$d" ] && rm "$DST/$d"
  mkdir -p "$DST/$d"
  for f in "$SRC/$d"/*; do
    [ -e "$f" ] && link "$f" "$DST/$d/$(basename "$f")"
  done
done

# hooks: verify the rtk hook checksum before linking anything in here.
[ -L "$DST/hooks" ] && rm "$DST/hooks"
mkdir -p "$DST/hooks"
if verify_hook_integrity "$SRC/hooks"; then
  for f in "$SRC/hooks"/*; do
    [ -e "$f" ] && link "$f" "$DST/hooks/$(basename "$f")"
  done
else
  echo "Skipped linking hooks due to the integrity check failure above." >&2
fi

# Hand-written skills (linked individually so plugin-managed skills in
# ~/.claude/skills are left untouched)
for d in "$SRC/skills"/*/; do
  name="$(basename "$d")"
  link "$SRC/skills/$name" "$DST/skills/$name"
done

# Second Claude account (the `claude-b` / `ccc` aliases). CLAUDE_CONFIG_DIR keeps
# its own login, and everything else points back at ~/.claude so both accounts
# share memories, transcripts, skills and settings. sessions/, session-env/,
# shell-snapshots/ and cache/ stay per-account because they are per-process.
DST_B="$HOME/.claude-b"
mkdir -p "$DST_B"
for f in "$DST"/*.md "$DST/settings.json" "$DST/history.jsonl"; do
  [ -e "$f" ] && link "$f" "$DST_B/$(basename "$f")"
done
for d in agents commands hooks scripts skills plugins projects plans file-history context-mode; do
  mkdir -p "$DST/$d"
  link "$DST/$d" "$DST_B/$d"
done
# .claude.json holds the login too, so it cannot be linked. Copy only the
# user-scope MCP servers across; re-run after `claude mcp add` to sync them.
if command -v python3 >/dev/null 2>&1 && [ -f "$HOME/.claude.json" ]; then
  python3 - "$HOME/.claude.json" "$DST_B/.claude.json" <<'PY'
import json, os, sys
src, dst = sys.argv[1], sys.argv[2]
servers = json.load(open(src)).get("mcpServers", {})
data = json.load(open(dst)) if os.path.exists(dst) else {}
data["mcpServers"] = servers
with open(dst, "w") as f:
    json.dump(data, f, indent=2)
os.chmod(dst, 0o600)
print(f"synced {len(servers)} MCP servers into {dst}")
PY
fi

# ~/.agents/skills is the cross-tool user-scope skills path. Codex reads it on
# every session, from the working directory up to the repo root and then here.
# Antigravity (agy) reads it too, which `agy --print` listing these skills shows.
# Created rather than probed for, because it is the one location we actively
# want populated, not merely kept in step if it happens to exist.
mkdir -p "$HOME/.agents/skills"
for d in "$SRC/skills"/*/; do
  name="$(basename "$d")"
  link_soft "$SRC/skills/$name" "$HOME/.agents/skills/$name"
done

# Same skills for tools that read their own ~/.<tool>/skills directory. Only
# tools already set up on this machine are touched, and link_soft leaves any
# same-named skill sourced from ~/.agents/skills alone.
for tool_dir in "$HOME/.cursor" "$HOME/.gemini"; do
  [ -d "$tool_dir/skills" ] || continue
  for d in "$SRC/skills"/*/; do
    name="$(basename "$d")"
    link_soft "$SRC/skills/$name" "$tool_dir/skills/$name"
  done
done

# Drop links to skills that left claude/skills (archived or deleted). Only
# dangling links that pointed into this repo are removed.
for dir in "$DST/skills" "$HOME/.agents/skills" "$HOME/.cursor/skills" \
           "$HOME/.gemini/skills"; do
  [ -d "$dir" ] || continue
  for l in "$dir"/*; do
    [ -L "$l" ] && [ ! -e "$l" ] || continue
    case "$(readlink "$l")" in
      "$SRC/skills/"*) /bin/rm "$l"; echo "pruned $l" ;;
    esac
  done
done

# Codex reads none of the above formats for its instructions or its subagents,
# and it has no commands directory at all. Render those three from the same
# sources, the way the launchd plists below are rendered rather than linked.
# Everything it writes is generated; edit the originals under claude/.
if command -v python3 >/dev/null 2>&1; then
  python3 "$SCRIPT_DIR/lib/render-agent-configs.py"
else
  echo "skipped Codex config rendering (no python3 on PATH)" >&2
fi

# macOS LaunchAgents (scheduled jobs, e.g. the weekly OS audit). launchd expands
# nothing, so absolute paths have to be literal. This repo serves machines with
# different usernames, so these are rendered from *.plist.template with __HOME__
# substituted, rather than symlinked. Re-run this script after editing one.
# Load once with: launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/<name>.plist
if [ "$(uname)" = "Darwin" ] && [ -d "$SCRIPT_DIR/launchd" ]; then
  mkdir -p "$HOME/Library/LaunchAgents"
  for f in "$SCRIPT_DIR/launchd"/*.plist.template; do
    [ -e "$f" ] || continue
    dest="$HOME/Library/LaunchAgents/$(basename "$f" .template)"
    rm -f "$dest"                       # never sed through a stale symlink
    sed "s|__HOME__|$HOME|g" "$f" > "$dest"
    echo "rendered $dest"
  done
fi

echo "Dotfiles linked."
