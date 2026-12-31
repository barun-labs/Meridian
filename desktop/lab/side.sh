#!/bin/bash
# The same presses with the bar put on the left: numbers, apps, the logo.
cd "$(dirname "$0")"; export LAB_ID=${LAB_ID:-main}
hand() { ./lab hand "$@" >/dev/null; }
now() { ./lab sh 'hyprctl -j activeworkspace | jq -r "\"space \" + .name" | tr "\n" " "; hyprctl -j activewindow | jq -r "\"window \" + ((.title // \"none\")|.[0:34])" | tr "\n" " "; hyprctl -j layers | jq -r "[to_entries[0].value.levels[\"3\"][]?.namespace]|join(\" \")"'; }
want() { local name=$1 wanted=$2; shift 2; hand "$@" 'sleep 420'; local got; got=$(now); [[ $got == *$wanted* ]] && echo "ok    $name" || echo "FAIL  $name: wanted '$wanted', got '$got'"; }
./lab sh 'omarchy-bar position left' >/dev/null; sleep 1.5; ./windows.sh few; ./lab hand 'move 900 500 20' >/dev/null
want "number 2"   "space 2" 'move 15 181 40' 'sleep 60' click
want "first app"  "window ✳ Desktop-shell" 'move 15 88 40' 'sleep 60' click
want "nvim"       "space 3" 'move 15 300 40' 'sleep 60' click
want "logo"       "meridian-stage" 'move 15 30 40' 'sleep 60' click
