#!/usr/bin/env bash
set -euo pipefail
git init -q
git config user.email eval@example.com
git config user.name eval
mkdir -p src
api=0
for i in $(seq 1 60); do
  if [ $((i % 7)) -eq 3 ] || [ "$i" -eq 59 ] || [ "$i" -eq 60 ] || [ "$i" -eq 2 ] || [ "$i" -eq 5 ] || [ "$i" -eq 44 ] || [ "$i" -eq 46 ] || [ "$i" -eq 48 ]; then
    api=$((api + 1))
    echo "// change $i" >>src/api.js
    [ "$api" -eq 1 ] && msg="api: first draft of the orders endpoint" || msg="api: change $i"
  else
    echo "change $i" >>"src/other$((i % 5)).js"
    msg="other: change $i"
  fi
  git add -A
  git commit -qm "$msg"
done
