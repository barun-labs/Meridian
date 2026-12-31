#!/bin/bash
# In a running lab, two windows match the same query. One changes its title
# continuously. Down must stay on the second result until Return focuses it.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
export LAB_ID=${LAB_ID:-main}
./lab ipc meridian.launcher close
./lab sh 'foot -T meridiannav -e sleep 15 >/dev/null 2>&1 &
  foot -e bash -c '\''for i in {1..220}; do printf "\033]2;meridiannav changing %d\007" "$i"; sleep 0.06; done'\'' >/dev/null 2>&1 &
  sleep 0.9'
titles=$(./lab sh "hyprctl clients -j | jq -r '.[].title | select(startswith(\"meridiannav\"))'")
[[ $(wc -l <<<"$titles") == 2 ]] || { echo "Expected two test windows, got $titles" >&2; exit 1; }
# The first result has the shorter title. Test both directions, including
# after the terminal updates and the launcher's delayed icon refresh.
for key in Down Up; do
  steps=('key Down' 'sleep 250')
  if [[ $key == Up ]]; then steps+=('key Up'); fi
  ./lab hand 'key logo+space' 'sleep 250' 'type meridiannav' 'sleep 300' "${steps[@]}" 'sleep 750' 'key Return' 'sleep 450' >/dev/null
  title=$(./lab sh 'hyprctl activewindow -j | jq -r .title')
  if [[ $key == Down && $title == "meridiannav changing "* || $key == Up && $title == meridiannav ]]; then
    echo "$key focused $title"
  else
    echo "$key focused the wrong window ($title)" >&2
    exit 1
  fi
done
