#!/bin/bash
# moving.sh <lab>: a pointer that moves must choose. Photos m1..m4.
export LAB_ID=$1; cd "$(dirname "$(readlink -f "$0")")"
./lab hand 'move 1200 1000 0' 'key logo+space' 'sleep 500' 'move 1000 480 150' 'sleep 200' >/dev/null; ./lab shot shots/m1.png
./lab hand 'type s' 'sleep 300' 'move 1000 520 80' 'sleep 200' >/dev/null; ./lab shot shots/m2.png
./lab hand 'key Escape' 'key Escape' 'sleep 300' 'key logo+d' 'sleep 500' 'move 1200 420 150' 'sleep 300' >/dev/null; ./lab shot shots/m3.png
./lab hand 'key Escape' 'key Escape' 'sleep 300' 'key logo+n' 'sleep 500' 'move 1742 167 200' 'sleep 200' >/dev/null; ./lab shot shots/m4.png
./lab hand 'key Escape' 'sleep 200' 'move 1200 1000 0' >/dev/null
magick montage \( shots/m1.png -crop 760x420+590+200 +repage \) \( shots/m2.png -crop 760x420+590+200 +repage \) \( shots/m3.png -crop 960x640+480+40 +repage \) \( shots/m4.png -crop 480x640+1436+40 +repage \) -tile 4x1 -geometry +4+4 -background '#444' shots/m.png
