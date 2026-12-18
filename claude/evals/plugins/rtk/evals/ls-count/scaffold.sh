#!/usr/bin/env bash
set -euo pipefail
mkdir -p migrations
for i in $(seq 1 140); do
  n=$(printf '%04d' "$i")
  if [ $((i % 4)) -eq 1 ] || [ "$i" -eq 137 ]; then
    [ "$i" -eq 137 ] && name="${n}_add_refund_reason.sql" || name="${n}_change_${i}.sql"
  elif [ $((i % 4)) -eq 2 ]; then name="${n}_notes_${i}.md"
  else name="${n}_fixture_${i}.json"; fi
  echo "-- migration $i" >"migrations/$name"
done
