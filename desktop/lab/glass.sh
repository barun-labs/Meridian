#!/bin/bash
# glass.sh <lab>: the patch under the current workspace must be smooth after a reload, and after
# Omarchy's Glassy toggle goes off and on. Prints the largest step between neighbouring rows of it.
export LAB_ID=$1; cd "$(dirname "$(readlink -f "$0")")"
step() { ./lab shot shots/glass.png "52,0 24x33"; magick shots/glass.png -colorspace Gray -crop 24x12+0+21 +repage -resize '1x12!' -depth 8 gray:- | od -An -tu1 | tr -s ' ' '\n' | command grep . | awk -v n="$1" 'NR>1 { d=$1-p; if (d<0) d=-d; if (d>m) m=d } { p=$1; s=s" "$1 } END { printf "%-22s largest step %3d  rows%s\n", n, m, s }'; }
step "at start"
./lab sh 'hyprctl reload' >/dev/null; sleep 0.8; step "after a reload"
./lab sh 'mv ~/.local/state/omarchy/toggles/hypr/window-glassy.lua $RUN/wg.lua; hyprctl reload' >/dev/null; sleep 0.8; step "Glassy off"
./lab sh 'cp /usr/share/omarchy/default/hypr/toggles/bar-glassy.lua ~/.local/state/omarchy/toggles/hypr/; hyprctl reload' >/dev/null; sleep 0.8; step "Glassy bar only"
./lab sh 'mv $RUN/wg.lua ~/.local/state/omarchy/toggles/hypr/window-glassy.lua; hyprctl reload' >/dev/null; sleep 0.8; step "both"
./lab sh 'hyprctl configerrors'
