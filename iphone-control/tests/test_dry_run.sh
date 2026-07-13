#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
controller="$root/scripts/iphone-control"
export IPHONE_CONTROL_CACHE_DIR="${TMPDIR:-/tmp}/iphone-control-test-cache"

tap_output="$("$controller" --dry-run --fixture-window 100,80,320,640 tap 10 20)"
grep -F 'window=100,80,320,640' <<<"$tap_output"
grep -F 'tap global=110,100' <<<"$tap_output"

drag_output="$("$controller" --dry-run --fixture-window 100,80,320,640 drag --from 10,20 --via 50,60 --to 90,100)"
grep -F 'mouseDown global=110,100' <<<"$drag_output"
grep -F 'move global=150,140' <<<"$drag_output"
grep -F 'mouseUp global=190,180' <<<"$drag_output"

if "$controller" --dry-run --fixture-window 100,80,320,640 tap bad 20 >/dev/null 2>&1; then
  echo 'malformed coordinate unexpectedly succeeded' >&2
  exit 1
fi

status_output="$("$controller" --dry-run --fixture-window 100,80,320,640 status)"
grep -F 'status connected window=100,80,320,640' <<<"$status_output"

shortcut_output="$("$controller" --dry-run --fixture-window 100,80,320,640 shortcut home)"
grep -F 'keyDown command-1' <<<"$shortcut_output"
grep -F 'keyUp command-1' <<<"$shortcut_output"
