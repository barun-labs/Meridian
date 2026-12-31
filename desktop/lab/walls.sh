#!/bin/bash
# walls.sh <lab> <theme>...   the bar of each theme over the wallpaper that is worst for it and a busy one: shots/wall-<lab>.png
cd "$(dirname "$0")"; export LAB_ID=$1; shift; files=()
mkdir -p shots; for flat in white black; do magick -size 1920x1080 "xc:$flat" "shots/bg-$flat.png"; done
[[ -f shots/bg-busy.png ]] || magick -size 1920x1080 -seed 7 plasma:fractal -modulate 100,220 shots/bg-busy.png
./lab up 2>/dev/null; sleep 3
./lab sh 'setsid foot -T "nvim ~/Work/notes.md" sleep 600 >/dev/null 2>&1 & sleep 0.5; true'
for theme in "$@"; do
  ./live.sh "$LAB_ID" "$theme" >/dev/null 2>&1; sleep 0.6
  # a light ground is darkened by a black wallpaper, a dark one lightened by a white one
  light=$(./lab sh "sed -n 's/^background *= *\"#\\(..\\)\\(..\\)\\(..\\).*/\\1 \\2 \\3/p' ~/.local/state/omarchy/current/theme/colors.toml" | { read -r r g b; (( 16#$r + 16#$g + 16#$b > 384 )) && echo black || echo white; })
  for wall in "$light" busy; do
    ./lab sh "omarchy-theme-bg-set $PWD/shots/bg-$wall.png >/dev/null 2>&1; sleep 1.4"
    ./lab shot "shots/wl-$theme-$wall.png" "0,0 1920x34"; files+=("shots/wl-$theme-$wall.png")
  done
done
magick "${files[@]}" -background '#ff00aa' -splice 0x2 -append "shots/wall-$LAB_ID.png"
./lab log 6; ./lab down
