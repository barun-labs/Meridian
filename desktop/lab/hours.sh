#!/bin/bash
# hours.sh <lab-id> <name>   the day panel's sky at eight hours of one day, on one sheet: shots/hours-<name>.png
cd "$(dirname "$0")"; export LAB_ID=$1; name=$2; files=()
./lab hand 'move 1200 1000 0' 'key logo+d' 'sleep 500' >/dev/null
for minute in ${HOURS:-180 390 440 480 600 800 1110 1165}; do
  ./lab hand "move $((779 + minute * 630 / 1440)) 200 0" 'sleep 420' >/dev/null
  ./lab shot "shots/h-$LAB_ID-$minute.png" "${AREA:-484,42 954x${TALL:-270}}"; files+=("shots/h-$LAB_ID-$minute.png")
done
./lab hand 'move 1200 1000 0' 'sleep 60' 'key Escape' 'key Escape' >/dev/null
magick montage "${files[@]}" -tile 2x -geometry "+4+4" -background '#333' "shots/hours-$name.png"
