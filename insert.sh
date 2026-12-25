#!/bin/bash
# Insert or copy a nerd icon.
# Self-contained helper for the zafon.nerd-icons plugin.
# Usage: insert.sh <icon> [insert|copy]

icon="${1:-}"
mode="${2:-insert}"
copy_pid=""

[[ -n $icon ]] || exit

if [[ $mode == "copy" ]]; then
  printf '%s' "$icon" | wl-copy --type text/plain || true
  exit 0
fi

printf '%s' "$icon" | wl-copy --type text/plain --sensitive --foreground &
copy_pid=$!

sleep 0.15
wtype -M shift -k Insert -m shift 2>/dev/null || true
sleep 0.2

kill "$copy_pid" 2>/dev/null || true
