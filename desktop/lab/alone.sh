#!/bin/bash
# alone.sh <lab> [rounds]: the only screen goes away, as when its cable or power is pulled, and comes back.
# Every other time a panel is open. Prints how long Meridian's windows took to be there again.
export LAB_ID=$1; cd "$(dirname "$(readlink -f "$0")")"; wrong=0
here() { ./lab sh 'hyprctl layers -j | jq -rc "[..|objects|select(.namespace)|.namespace|select(startswith(\"meridian\"))]|sort|join(\" \")"; hyprctl clients -j | jq "[.[]|select(.class==\"org.quickshell\")]|length"' | tr '\n' '|'; }
back() { local start=$EPOCHREALTIME; for _ in {1..40}; do [[ $(here) == "meridian-day meridian-osd meridian-stage|0|" ]] && { printf ' %d ms' $((10#${EPOCHREALTIME/./} / 1000 - 10#${start/./} / 1000)); return; }; sleep 0.1; done; wrong=$((wrong + 1)); echo; echo "  $1: $(here)"; }
shell=$(./lab sh 'pgrep -xo quickshell')
for ((round = 1; round <= ${2:-6}; round++)); do
  ((round % 2)) || ./lab hand 'key logo+n' 'sleep 300' >/dev/null
  ./lab sh "hyprctl eval 'hl.monitor({ output = \"WAYLAND-1\", disabled = true })' >/dev/null"; back "round $round, gone"
  ./lab sh "hyprctl eval 'hl.monitor({ output = \"WAYLAND-1\", disabled = false, mode = \"$(<"run/$1/size")@144\", position = \"0x0\", scale = 1 })' >/dev/null"; back "round $round, back"
done; echo
./lab hand 'key logo+d' 'sleep 500' >/dev/null; ./lab shot "shots/alone.png"; ./lab hand 'key Escape' >/dev/null
[[ $(./lab sh 'pgrep -xo quickshell') == "$shell" ]] || { wrong=$((wrong + 1)); echo "  the shell was restarted"; }
echo "lone screen: $wrong wrong"
