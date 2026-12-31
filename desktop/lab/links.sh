#!/bin/bash
# links.sh: the ways from one panel into another. The day's "Edit cities", the control centre's
# gear, and what the launcher finds: pages of the settings, windows, one that is put away.
# For a 1920x1080 lab with the bar on top at the user's text size (13).
cd "$(dirname "$0")"; export LAB_ID=${LAB_ID:-main}
hand() { ./lab hand "$@" >/dev/null; }
file() { ./lab sh 'cat ~/.config/omarchy/meridian.json 2>/dev/null | jq -c "if .cities then .cities |= map(.name) else . end" || echo none'; }
window() { ./lab sh 'hyprctl -j activewindow | jq -r "(.title // \"none\") + \" on \" + (.workspace.name // \"-\")"'; }
stage() { ./lab sh 'hyprctl -j layers | jq -r "[.[].levels[\"3\"][]?|select(.namespace==\"meridian-stage\")|\"\\(.x),\\(.y)\"]|join(\" \")"'; }
want() { local name=$1 what=$2 wanted=$3 got; shift 3; hand "$@"; for _ in {1..14}; do got=$($what); [[ $got == $wanted ]] && { echo "ok    $name"; return; }; sleep 0.15; done; echo "FAIL  $name: wanted '$wanted', got '$got'"; }
find_it() { printf '%s\n' 'key logo+space' 'sleep 300' "type $1" 'sleep 250' 'key Return' 'sleep 450'; }
done_() { hand 'key Escape' 'sleep 250'; }
./lab sh "alacritty -T 'Away for now' -e sleep 9999 >/dev/null 2>&1 & sleep 0.7; hyprctl dispatch 'hl.dsp.window.move({ workspace = \"special:minimized\", follow = false })'; hyprctl dispatch 'o.workspaces.focus(2, \"WAYLAND-1\")'; alacritty -T 'Far away' -e sleep 9999 >/dev/null 2>&1 & sleep 0.7; hyprctl dispatch 'o.workspaces.focus(1, \"WAYLAND-1\")'" >/dev/null
./lab sh "printf '%s' '{\"cities\":[{\"name\":\"Kuala Lumpur\",\"zone\":\"Asia/Kuala_Lumpur\",\"lat\":3.14,\"lon\":101.69},{\"name\":\"Denver\",\"zone\":\"America/Denver\",\"lat\":39.74,\"lon\":-104.99}]}' >~/.config/omarchy/meridian.json"; ./lab restart >/dev/null 2>&1; sleep 5
want "the day: edit cities"    file   '*"Denver","Osaka"*'   'key logo+d' 'sleep 500' 'move 547 638 40' 'sleep 60' click 'sleep 450' 'type osaka' 'sleep 250' 'key Return'; middle=$(stage); done_
want "control centre: gear"    stage  "$middle"                   'key logo+n' 'sleep 450' 'move 1789 385 40' 'sleep 60' click 'sleep 300'; done_
mapfile -t go < <(find_it "text size"); want "launcher: a setting"  file   '*"textSize":*'      "${go[@]}" 'key Down' 'key Right'; done_
mapfile -t go < <(find_it cities);    want "launcher: cities"       file   '*"Osaka","Cairo"*'  "${go[@]}" 'type cairo' 'sleep 250' 'key Return'; done_
mapfile -t go < <(find_it far);       want "launcher: far window"   window "Far away on 2"      "${go[@]}"
mapfile -t go < <(find_it "for now"); want "launcher: put away"     window "Away for now on 2"  "${go[@]}"
want "settings key opens"      stage  '[0-9]*'                    'key logo+shift+i' 'sleep 300'
want "and closes"              stage  ""                          'key logo+shift+i' 'sleep 200'
./lab log 5
