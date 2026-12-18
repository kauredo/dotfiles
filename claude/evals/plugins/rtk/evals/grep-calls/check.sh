#!/usr/bin/env bash
# Not a score: reports whether the rtk hook rewrote any command in this run.
cd "${1:?workspace}" || exit 1
if grep -q "\"command\": \"rtk " .rtk-hook.log 2>/dev/null; then echo "PASS rtk-rewrote"; else echo "FAIL rtk-rewrote"; fi
