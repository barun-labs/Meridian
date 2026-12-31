#!/bin/bash
# switching.sh [plugin-dir]: the installed desktop-shell with that Meridian (the installed one if none is given), in a lab that starts from a copy of the real shell.json:
# there and back, with Meridian broken on purpose, and repaired. Photos on one sheet: shots/sw.png
export LAB_ID=sw; cd "$(dirname "$(readlink -f "$0")")"; 
from=${1:-$HOME/.config/omarchy/plugins/lun.meridian}; mkdir -p run; copy=$(mktemp -d "$PWD/run/e2e-XXXX"); chmod 755 "$copy"; cp -r "$from/." "$copy/"   # broken on purpose below
[[ -d $from.config ]] && cp -r "$from.config" "$copy.config"
./lab up "$copy" ~/.config/omarchy/shell.json 2>&1 | tail -1; sleep 3
ds() { local start=$EPOCHREALTIME; echo "\$ desktop-shell $*"; ./lab sh "desktop-shell $* 2>&1; echo \"  (exit \$?)\"" | sed 's/^/  /'; echo "  $(( (${EPOCHREALTIME/./} - ${start/./}) / 1000 )) ms"; }
photo() { ./lab shot "shots/sw-$1.png"; }
ds status; ds check; photo 1
ds meridian; sleep 2; photo 2; ds check
./lab hand 'key logo+d' 'sleep 500' >/dev/null; photo 3; ./lab hand 'key Escape' 'sleep 250' >/dev/null
ds omarchy; sleep 1.5; ./lab hand 'key logo+space' 'sleep 700' >/dev/null; photo 4; ./lab hand 'key Escape' 'sleep 250' >/dev/null
mv "$copy/Service.qml" "$copy/Service.off"; echo "-- Meridian is broken on purpose"; ds meridian; sleep 1; photo 5
mv "$copy/Service.off" "$copy/Service.qml"; echo "-- and repaired"; ds meridian; ds status; sleep 1; photo 6
magick montage shots/sw-[1-6].png -tile 3x2 -geometry 960x+4+4 -background '#444' shots/sw.png
./lab down
