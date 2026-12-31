#!/bin/bash
# newer.sh <lab> <theme>...: the bar's left half, the load panel and the settings in each theme: shots/newer-<theme>.png
cd "$(dirname "$0")"; export LAB_ID=$1; shift; hand() { ./lab hand "$@" >/dev/null; }
./windows.sh few >/dev/null
for theme in "$@"; do
  ./live.sh "$LAB_ID" "$theme" >/dev/null 2>&1; sleep 1; f=shots/n-$LAB_ID
  hand 'move 1200 1050 0' 'sleep 100'; ./lab shot $f-bar.png "0,0 1000x34"
  hand 'key logo+u' 'sleep 2200'; ./lab shot $f-load.png "1410,36 510x720"
  hand 'key Escape' 'sleep 200' 'key logo+shift+i' 'sleep 450' 'move 660 338 40' 'sleep 60' click 'sleep 300'; ./lab shot $f-logo.png "556,210 830x560"
  hand 'move 660 381 40' 'sleep 60' click 'sleep 300'; ./lab shot $f-set.png "556,210 830x560"
  hand 'move 660 296 40' 'sleep 60' click 'sleep 300' 'key Escape' 'sleep 200'
  magick \( $f-bar.png -resize 1660x \) \( $f-logo.png $f-set.png +append \) -append \( $f-load.png -resize x616 -gravity center -extent 510x616 \) -background '#777' +append "shots/newer-$theme.png"
done
./lab log 5
