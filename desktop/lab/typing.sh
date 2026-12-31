#!/bin/bash
# typing.sh [rounds]: types into the launcher straight after its key, one letter each 20 ms, and
# counts the letters that still went to the window behind it. Works for Omarchy's launcher too.
cd "$(dirname "$0")"; export LAB_ID=${LAB_ID:-main}; early=()
./lab sh "alacritty -T behind -e bash -c 'stty raw -echo; exec cat >>/tmp/behind' >/dev/null 2>&1 & sleep 1.2" >/dev/null
for ((i = 0; i < ${1:-10}; i++)); do
  ./lab sh ': >/tmp/behind'; ./lab hand 'key logo+space' 'type 999999999999999999999999999999' 'sleep 200' 'key Escape' 'sleep 120' 'key Escape' 'sleep 400' >/dev/null
  early+=("$(./lab sh 'tr -cd 9 </tmp/behind | wc -c')")
done
echo "letters of 30 that went to the window behind:" $(printf '%s\n' "${early[@]}" | sort -n)
