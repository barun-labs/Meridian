#!/usr/bin/env bash
# Exercise the live panel and launcher in a disposable desktop/lab session.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
export LAB_ID=${LAB_ID:-main}
state() { ./lab ipc meridian.focus state; }
# Leave sessions already running in this lab alone.
state | jq -e '.active == false' >/dev/null
./lab sh 'set -e
  home="$HOME/.config/omarchy"
  mkdir "$home/.before-layout-test"
  for name in meridian.json meridian-focus.json; do
    if test -f "$home/$name"; then cp "$home/$name" "$home/.before-layout-test/"; fi
  done'
restore() {
  ./lab ipc meridian close || true
  ./lab ipc meridian.launcher close || true
  ./lab ipc meridian.focus finish || true
  ./lab sh 'set -e
    sleep .6
    cd "$HOME/.config/omarchy"
    test -d .before-layout-test
    for name in meridian.json meridian-focus.json; do
      if test -f ".before-layout-test/$name"; then mv ".before-layout-test/$name" "$name"
      else rm -f "$name"; fi
    done
    rmdir .before-layout-test'
}
trap restore EXIT
./lab ipc meridian.layouts list | jq -e '[.[] | select(startswith("stock/"))] | length == 7' >/dev/null
[[ $(./lab ipc meridian.layouts apply stock/missing) == "unknown layout" ]]
./lab ipc meridian open
for id in focus world monitor sound light minimal classic; do
  [[ $(./lab ipc meridian.layouts apply "stock/$id") == ok ]]
  sleep .32
done
./lab ipc meridian close
./lab hand 'sleep 300' 'key logo+space' 'sleep 300' 'type day focus' 'sleep 240' 'key Return' 'sleep 720' >/dev/null
./lab sh 'jq -e ".dayParts == \"focus pins song\" and .dayHeader == \"ribbon\"" ~/.config/omarchy/meridian.json' | grep -qx true
./lab ipc meridian close
./lab hand 'sleep 320' 'key logo+space' 'sleep 300' 'type focus 25' 'sleep 240' 'key Return' 'sleep 450' >/dev/null
state | jq -e '.running and (.remaining > 1490 and .remaining <= 1500)' >/dev/null
./lab ipc meridian.focus pause
paused=$(state)
jq -e '.active and (.running == false)' <<<"$paused" >/dev/null
sleep .5
./lab restart >/dev/null
for i in {1..25}; do
  if state 2>/dev/null | grep -q active; then break; fi
  sleep .4
done
[[ $(state) == "$paused" ]]
./lab ipc meridian.focus resume
state | jq -e '.running' >/dev/null
./lab ipc meridian.focus finish
state | jq -e '.active == false' >/dev/null
echo "All seven layouts, launcher commands and timer restart passed."
