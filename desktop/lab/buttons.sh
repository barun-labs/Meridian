# Presses each button of the control centre and prints what changed in Omarchy itself.
cd "$(dirname "$0")"; export LAB_ID=${LAB_ID:-main}
state() { ./lab sh 'echo "dnd=$(omarchy-shell notifications isDnd) night=$(omarchy-shell nightlight status | jq -c .enabled) awake=$(omarchy-shell idle status | jq -c .stayAwake) vol=$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null | cut -d" " -f2-) mic=$(wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null | cut -d" " -f2-) bright=$(cat $RUN/brightness 2>/dev/null)"'; }
hand() { ./lab hand "$@" >/dev/null; }
: >"run/$LAB_ID/calls.log"
hand 'key logo+n' 'sleep 500'
try() { local name=$1; shift; hand "$@" 'sleep 350'; echo "$name | $(state) | $(tr '\n' ';' <"run/$LAB_ID/calls.log")"; : >"run/$LAB_ID/calls.log"; }
try start 'sleep 10'
try quiet 'move 1543 167 0' click
try quiet-again click
try night 'move 1642 167 0' click
try night-again click
try awake 'move 1742 167 0' click
try awake-again click
try profile 'move 1841 167 0' click
try volume-drag 'move 1700 254 0' press 'move 1650 254 120' release
try volume-wheel-up 'scroll -1'
try volume-mute 'move 1517 254 0' click
try volume-mute-again click
try mic-right-click 'move 1650 291 0' 'click right'
try mic-again 'click right'
try brightness 'move 1650 328 0' click
try brightness-wheel 'scroll 2'
try wifi 'move 1525 95 0' click
try bluetooth 'move 1730 95 0' click
hand 'key Escape' 'sleep 200'
