# Opens and closes each panel N times by its key and counts the times the stage did not follow.
# "late" had not followed when first asked, but had 400 ms after that.
cd "$(dirname "$0")"; export LAB_ID=${LAB_ID:-main}; n=${1:-12}
level() { ./lab sh 'hyprctl layers -j | jq -r "to_entries[0].value.levels | to_entries[] | select(any(.value[]; .namespace==\"meridian-stage\")) | .key"'; }
for key in ${KEYS:-d u n space}; do miss=0 stay=0 slow=0 late=0
  for ((i = 0; i < n; i++)); do
    ./lab hand "key logo+$key" 'sleep 90' >/dev/null; [[ $(level) == 3 ]] || { slow=$((slow + 1)); sleep 0.4; [[ $(level) == 3 ]] || miss=$((miss + 1)); }
    ./lab hand "key ${CLOSE:-Escape}" 'sleep 160' >/dev/null; [[ $(level) == 1 ]] || { late=$((late + 1)); sleep 0.4; [[ $(level) == 1 ]] || stay=$((stay + 1)); }
  done; echo "super+$key: $n presses, opened late $slow, never $miss; closed late $late, never $stay"; done
