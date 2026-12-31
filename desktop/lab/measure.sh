#!/bin/bash
# measure.sh <lab> [out]: what a version costs, in about a minute: at rest with no window open, per
# workspace switch and window, from key to panel, and memory. Alone on the machine, in a lab fresh from `lab up`.
cd "$(dirname "$(readlink -f "$0")")"; export LAB_ID=$1; out=${2:-/dev/stdout}
{ ./bench.py memory "$1"; ./bench.py idle "$1" 10 2; ./bench.py events "$1" 3
  while read -r key spot; do ./bench.py panel "$1" "$key" "$spot" 6 | jq -c '{key, first: .first_open.seen_ms, seen: .later_opens.seen_ms, solid: .later_opens.solid_ms, cpu: .later_opens.cpu_ms}'; done <<<"logo+d 960,300,120,120
logo+space 960,300,120,120
logo+n 1700,200,120,120
logo+u 1500,200,120,120
logo+shift+i 960,400,120,120"; ./bench.py memory "$1"; } >"$out" 2>&1
