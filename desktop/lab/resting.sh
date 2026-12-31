#!/bin/bash
# resting.sh <lab>: a pointer that only rests where a panel opens must choose nothing. Photos r1..r6.
export LAB_ID=$1; cd "$(dirname "$(readlink -f "$0")")"
photo() { ./lab shot "shots/$1.png"; }
./lab hand 'move 985 480 0' 'sleep 600' 'key logo+space' 'sleep 600' >/dev/null; photo r1            # launcher, on the second row
./lab hand 'type s' 'sleep 500' >/dev/null; photo r2                                                  # results come up under it
./lab hand 'key Down' 'sleep 300' >/dev/null; photo r3                                                # the arrow has to hold
./lab hand 'key Escape' 'key Escape' 'sleep 300' 'move 1100 560 0' 'sleep 600' 'key logo+d' 'sleep 600' >/dev/null; photo r4   # the day, on the timeline
./lab hand 'key Escape' 'sleep 300' 'move 1880 630 0' 'sleep 600' 'key logo+n' 'sleep 600' >/dev/null; photo r5   # controls, on the power button
./lab hand 'key Down' 'sleep 300' >/dev/null; photo r6; ./lab hand 'key Escape' 'sleep 200' 'move 1200 1000 0' >/dev/null
magick montage shots/r1.png shots/r2.png shots/r3.png -crop 760x420+590+200 +repage -tile 3x1 -geometry +4+4 -background '#444' shots/ra.png
magick montage \( shots/r4.png -crop 960x640+480+40 +repage \) \( shots/r5.png -crop 480x640+1436+40 +repage \) \( shots/r6.png -crop 480x640+1436+40 +repage \) -tile 3x1 -geometry +4+4 -background '#444' shots/rb.png
magick shots/ra.png shots/rb.png -background '#444' -append shots/r.png
