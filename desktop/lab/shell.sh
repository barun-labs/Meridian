#!/bin/bash
# (Re)start the Omarchy shell inside the sandbox, with the environment the real one gets.
extra=${LAB_ENV:-}; source "/run/user/$UID/lab.env" 2>/dev/null
quickshell kill -p /usr/share/omarchy/shell --any-display >/dev/null 2>&1
for _ in {1..100}; do pgrep -x quickshell >/dev/null || break; sleep 0.05; done
pkill -KILL -x quickshell 2>/dev/null
[[ -n ${KEEP_CONFIG:-} ]] || cp "$RUN/shell.json" "$HOME/.config/omarchy/shell.json"
hyprctl reload >/dev/null 2>&1
OMARCHY_STARTUP_BACKGROUND=$(readlink -f "$HOME/.local/state/omarchy/current/background") \
MALLOC_CONF="narenas:2,tcache_max:4096,background_thread:true,dirty_decay_ms:1000,muzzy_decay_ms:0,thp:never" \
QS_DISABLE_FILE_WATCHER=1 QS_NO_RELOAD_POPUP=1 QS_DISABLE_CRASH_HANDLER=1 \
  env $extra setsid quickshell -n -p /usr/share/omarchy/shell --no-color ${LAB_ARGS:-} >"$RUN/shell.log" 2>&1 </dev/null &
for _ in {1..200}; do [[ $(omarchy-shell shell desktopReady 2>/dev/null) == true ]] && break; sleep 0.05; done
sleep 0.5
