#!/bin/bash
# monitors.sh <lab>: each panel is opened on a second screen, back on the first, and on the
# second again, which is then pulled out with the panel open. Says only what is wrong.
export LAB_ID=$1; cd "$(dirname "$(readlink -f "$0")")"; wrong=0
strays() { ./lab sh 'hyprctl clients -j | jq "[.[]|select(.class==\"org.quickshell\")]|length"'; }
stage() { ./lab sh 'hyprctl layers -j | jq -rc "[to_entries[]|.key as \$m|.value.levels|to_entries[]|.key as \$k|.value[]|select(.namespace==\"meridian-stage\")|\$m+\" \"+\$k]|join(\",\")"'; }
want() { local got; got=$(stage); [[ $got == "$2" ]] && return; wrong=$((wrong + 1)); echo "  $1: wanted '$2', got '$got'"; }
on() { ./lab sh "hyprctl dispatch 'hl.dsp.focus({ monitor = \"$1\" })' >/dev/null"; sleep 0.5; }
shell=$(./lab sh 'pgrep -xo quickshell')
for key in logo+d logo+n logo+space logo+u; do
  ./lab sh 'hyprctl output create headless SECOND >/dev/null'; sleep 1.5
  on SECOND; want "$key resting on the second" "SECOND 1"
  ./lab hand "key $key" 'sleep 350' >/dev/null; want "$key open on the second" "SECOND 3"
  ./lab sh "grim -o SECOND $PWD/shots/second-${key#logo+}.png"
  ./lab hand 'key Escape' 'sleep 250' >/dev/null; want "$key closed on the second" "SECOND 1"
  on WAYLAND-1; ./lab hand "key $key" 'sleep 350' >/dev/null; want "$key open on the first" "WAYLAND-1 3"
  ./lab hand 'key Escape' 'sleep 250' >/dev/null
  on SECOND; ./lab hand "key $key" 'sleep 350' >/dev/null; want "$key open on the second again" "SECOND 3"
  ./lab sh 'hyprctl output remove SECOND >/dev/null'; sleep 0.8; want "$key after pulling it out" "WAYLAND-1 1"
  (($(strays))) && { wrong=$((wrong + 1)); echo "  $key left $(strays) blank windows"; }
  ./lab hand "key $key" 'sleep 350' >/dev/null; want "$key open after that" "WAYLAND-1 3"
  ./lab shot "shots/back-${key#logo+}.png"; ./lab hand 'key Escape' 'sleep 250' >/dev/null
done
[[ $(./lab sh 'pgrep -xo quickshell') == "$shell" ]] || { wrong=$((wrong + 1)); echo "  the shell was restarted"; }
echo "monitors: $wrong wrong"; ./lab log 12
