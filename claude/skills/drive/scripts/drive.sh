#!/bin/bash
# drive.sh: drive macOS apps with screenshots, clicks and pasted text.
#
#   drive.sh focus APP                 bring APP (process name) to the front
#   drive.sh bounds APP                print the front window's x,y,w,h in points
#   drive.sh shot OUT.png [DELAY] [X,Y,W,H] [MAXPX]
#                                      screenshot (whole screen or a region),
#                                      downscaled so 1 px = 1 point (or to MAXPX)
#   drive.sh click X Y | rclick X Y | move X Y | scroll X Y DY
#   drive.sh paste TEXT                paste TEXT as UTF-8 at the focus; restores
#                                      the clipboard afterwards
#   drive.sh paste-file FILE           same, from a file (multi-line, YAML, Markdown)
#   drive.sh key NAME|CODE [MODS]      e.g. key return, key escape, key a command
#   drive.sh ink FILE.png              dark-pixel span, to check a field without reading it
#
# Needs Accessibility and Screen Recording for the app that runs the shell.
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
BIN="$HERE/bin/mac"

mac() {
  if [ ! -x "$BIN" ] || [ "$HERE/mac.swift" -nt "$BIN" ]; then
    mkdir -p "$HERE/bin"
    swiftc -O -o "$BIN" "$HERE/mac.swift" >&2
  fi
  "$BIN" "$@"
}

points_width() {
  osascript -e 'tell application "Finder" to get bounds of window of desktop' | awk -F', ' '{print $3}'
}

keycode() {
  case "$1" in
    return|enter) echo 36 ;; escape|esc) echo 53 ;; tab) echo 48 ;; delete|backspace) echo 51 ;;
    space) echo 49 ;; left) echo 123 ;; right) echo 124 ;; down) echo 125 ;; up) echo 126 ;;
    end) echo 119 ;; home) echo 115 ;; *) echo "" ;;
  esac
}

paste_text() {
  local saved; saved="$(mktemp)"
  pbpaste > "$saved" 2>/dev/null || true
  LANG=en_US.UTF-8 pbcopy
  osascript -e 'tell application "System Events" to keystroke "v" using command down'
  sleep 0.4
  LANG=en_US.UTF-8 pbcopy < "$saved"; rm -f "$saved"
}

cmd="${1:-}"; shift || true
case "$cmd" in
  focus)
    osascript -e "tell application \"System Events\" to tell process \"$1\" to set frontmost to true"
    sleep 0.5 ;;
  bounds)
    osascript -e "tell application \"System Events\" to tell process \"$1\" to get {position, size} of window 1" ;;
  shot)
    out="$1"; delay="${2:-0.6}"; region="${3:-}"; max="${4:-}"
    sleep "$delay"
    if [ -n "$region" ]; then screencapture -x -R"$region" "$out"; else screencapture -x "$out"; fi
    if [ -n "$max" ]; then sips -Z "$max" "$out" >/dev/null
    elif [ -z "$region" ]; then sips -Z "$(points_width)" "$out" >/dev/null
    else sips -Z "$(echo "$region" | cut -d, -f3)" "$out" >/dev/null; fi ;;
  click|rclick|move|scroll|ink) mac "$cmd" "$@" ;;
  paste) printf '%s' "$1" | paste_text ;;
  paste-file) paste_text < "$1" ;;
  key)
    k="$1"; mods="${2:-}"; code="$(keycode "$k")"
    using=""; [ -n "$mods" ] && using=" using {$(echo "$mods" | sed 's/[^,][^,]*/& down/g')}"
    if [ -n "$code" ]; then osascript -e "tell application \"System Events\" to key code $code$using"
    elif [[ "$k" =~ ^[0-9]+$ ]]; then osascript -e "tell application \"System Events\" to key code $k$using"
    else osascript -e "tell application \"System Events\" to keystroke \"$k\"$using"; fi ;;
  *) sed -n '2,17p' "$0"; exit 2 ;;
esac
