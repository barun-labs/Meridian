#!/bin/bash
# edges.sh <lab>: the bar on each edge, with the day panel, the control centre and the launcher.
export LAB_ID=$1; cd "$(dirname "$(readlink -f "$0")")"
for edge in bottom left right top; do
  ./lab sh "omarchy-bar position $edge" >/dev/null; sleep 1.5
  for part in d n u shift+i; do ./lab hand 'move 1000 700 0' "key logo+$part" 'sleep 450' >/dev/null; ./lab shot "shots/e-$edge-$part.png"; ./lab hand 'key Escape' 'sleep 250' >/dev/null; done
done
for edge in bottom left right; do magick montage shots/e-$edge-d.png shots/e-$edge-n.png shots/e-$edge-u.png shots/e-$edge-shift+i.png -tile 4x1 -geometry 960x540+4+4 -background '#444' shots/e-$edge.png; done
