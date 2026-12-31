#!/bin/bash
# Presses everything on the left of the bar with the mouse and says where that led. Opens
# its own windows, for a 1920x1080 lab with the bar on top at the user's text size (13).
cd "$(dirname "$0")"; export LAB_ID=${LAB_ID:-main}
hand() { ./lab hand "$@" >/dev/null; }
now() { ./lab sh 'hyprctl -j clients >/tmp/c; hyprctl -j activeworkspace | jq -r "\"space \" + .name + \", \"" | tr -d "\n"; omarchy-hyprland-workspace-layout-current | tr "\n" " "; hyprctl -j activewindow | jq -r "\"window \" + ((.title // \"none\")|.[0:34]) + \" on \" + (.workspace.name // \"-\")" | tr "\n" " "; hyprctl -j layers | jq -r "[to_entries[0].value.levels[\"3\"][]?.namespace]|join(\" \")"'; }
want() { local name=$1 wanted=$2; shift 2; hand "$@" 'sleep 420'; local got; got=$(now); [[ $got == *$wanted* ]] && echo "ok    $name" || echo "FAIL  $name: wanted '$wanted', got '$got'"; }
at() { echo "move $1 16 40"; }
./windows.sh many; ./lab sh "hyprctl dispatch 'hl.dsp.window.move({ workspace = \"special:minimized\", follow = false })'" >/dev/null; sleep 0.5
want "number 2"             "space 2"                         "$(at 254)" 'sleep 60' click
want "number 1"             "space 1"                         "$(at 62)" 'sleep 60' click
want "first app"            "window ✳ Desktop-shell meridian on 1" "$(at 85)" 'sleep 60' click
want "third app"            "window Quickshell docs"          "$(at 141)" 'sleep 60' click
want "app on another space" "window Alacritty on 2"           "$(at 278)" 'sleep 60' click
want "nvim's space"         "space 3"                         "$(at 361)" 'sleep 60' click
want "more, +2"             "space 1"                         "$(at 224)" 'sleep 60' click
want "a window put away"    "window Discord on 1"             "$(at 398)" 'sleep 60' click
want "wheel to the next"    "space 2"                         "$(at 62)" 'sleep 60' 'scroll 1' 'sleep 200'
want "wheel back"           "space 1"                         'scroll -1' 'sleep 200'
want "right click: layout"  "space 1, floating"               'sleep 60' 'click right' 'sleep 1100'
want "and the next"         "space 1, scrolling"              'click right' 'sleep 1100'
want "logo: launcher"       "meridian-stage"                  "$(at 28)" 'sleep 60' click 'sleep 200'
want "logo again: closed"   "on 1 omarchy-notifications"      click 'sleep 200'
want "logo, right: menu"    "omarchy-menu"                    'click right' 'sleep 400'
hand 'key Escape' 'sleep 300'
want "title, middle: close" "space 1"                         "$(at 470)" 'sleep 60' 'click middle' 'sleep 300'
[[ $(./lab sh 'hyprctl -j clients | jq length') == 10 ]] && echo "ok    ten of eleven windows left" || echo "FAIL  the title's middle click closed nothing"
./lab log 6
