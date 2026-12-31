#!/bin/bash
# load.sh: the load panel by mouse and by keys. A terminal on workspace 2 keeps one processor
# busy: its row comes first and leads to it. Enter alone opens btop, Tab goes to the next panel.
# For a 1920x1080 lab with the bar on top at the user's text size (13).
cd "$(dirname "$0")"; export LAB_ID=${LAB_ID:-main}
hand() { ./lab hand "$@" >/dev/null; }
now() { ./lab sh 'hyprctl -j activewindow | jq -r "\"window \" + (.title // \"none\") + \" on \" + (.workspace.name // \"-\")" | tr "\n" " "; hyprctl -j layers | jq -r "[.[].levels[\"3\"][]?|select(.namespace==\"meridian-stage\")|\"stage \\(.x),\\(.y)\"]|join(\" \")"'; }
want() { local name=$1 wanted=$2 got; shift 2; hand "$@"; for _ in {1..12}; do got=$(now); [[ $got == $wanted ]] && { echo "ok    $name"; return; }; sleep 0.15; done; echo "FAIL  $name: wanted '$wanted', got '$got'"; }
home() { ./lab sh "hyprctl dispatch 'o.workspaces.focus(1, \"WAYLAND-1\")'" >/dev/null; }
./lab sh "hyprctl dispatch 'o.workspaces.focus(2, \"WAYLAND-1\")' >/dev/null; alacritty -T burn -e bash -c 'while :; do :; done' >/dev/null 2>&1 & sleep 1"; home
want "first row by mouse"   "window burn on 2 "    'key logo+u' 'sleep 2300' 'move 1660 501 40' 'sleep 60' click 'sleep 400'; home
want "first row by keys"    "window burn on 2 "    'key logo+u' 'sleep 2300' 'key Down' 'key Return' 'sleep 400'; home
want "Enter alone: btop"    "window *btop* on 1 "  'key logo+u' 'sleep 400' 'key Return' 'sleep 1800'
want "again, by its words"  "window *btop* on 1 "  'key logo+u' 'sleep 400' 'move 1500 716 40' 'sleep 60' click 'sleep 900'
[[ $(./lab sh 'hyprctl -j clients | jq "[.[]|select(.class|test(\"btop\"))]|length"') == 1 ]] && echo "ok    still one btop" || echo "FAIL  btop was opened twice"
want "open"                 "*stage *"             'key logo+u' 'sleep 400'; first=$(now)
want "Tab: another panel"   "*stage *"             'key Tab' 'sleep 400'; [[ $(now) != "$first" ]] && echo "ok    it is another" || echo "FAIL  the same panel after Tab"
want "Escape closes"        "window *btop* on 1 "  'key Escape' 'sleep 400'
./lab sh 'pkill -f "while :; do :; done"'; ./lab log 5
