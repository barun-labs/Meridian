#!/bin/bash
# Runs as the first process of the sandbox `lab up` makes.
set -u; ulimit -c 0
LAB=$(dirname "$(readlink -f "$0")"); export LAB
[[ $(stat -f -c %T "$HOME/.config") == overlayfs && $(stat -f -c %T "$HOME/.local") == overlayfs && ! -w $HOME && $$ -lt 50 && ! -S /run/dbus/system_bus_socket ]] || { echo "not isolated, stopping"; exit 1; }
export XDG_RUNTIME_DIR=/run/user/$UID DBUS_SYSTEM_BUS_ADDRESS=unix:path=$RUN/sysbus DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$UID/bus
export PATH=$LAB/stubs:/usr/share/omarchy/bin:$HOME/.local/bin:/usr/local/bin:/usr/bin OMARCHY_PATH=/usr/share/omarchy
[[ ! -s /dev/rfkill && $(stat -c %t:%T /dev/rfkill 2>/dev/null) == 1:3 ]] || { echo "radios reachable, stopping"; exit 1; }
unset HYPRLAND_INSTANCE_SIGNATURE WAYLAND_DISPLAY DISPLAY QT_IM_MODULE SDL_IM_MODULE CLAUDECODE XDG_SESSION_ID
cp "$RUN/shell.json" "$HOME/.config/omarchy/shell.json"
# The lab's monitor has workspaces 1 to 10, as the only monitor of a desk would.
printf '0\tWAYLAND-1\tWAYLAND-1\n1\tSECOND\tSECOND\n' >"$HOME/.local/state/omarchy/monitors/workspaces"
[[ -d $PLUGIN.config ]] && cp -r "$PLUGIN.config/." "$HOME/.config/"   # the files an install would change

dbus-daemon --nofork --config-file="$LAB/bus.conf" &
for _ in {1..100}; do [[ -S $XDG_RUNTIME_DIR/bus ]] && break; sleep 0.02; done

mkdir -p "$HOME/.config/pipewire/pipewire.conf.d" "$HOME/.config/wireplumber/wireplumber.conf.d"
cp "$LAB/sinks.conf" "$HOME/.config/pipewire/pipewire.conf.d/"; cp "$LAB/quiet.conf" "$HOME/.config/wireplumber/wireplumber.conf.d/"
pipewire >"$RUN/pipewire.log" 2>&1 & sleep 0.3; wireplumber >"$RUN/wireplumber.log" 2>&1 & pipewire-pulse >"$RUN/pulse.log" 2>&1 &

sed "s/@SIZE@/$(<"$RUN/size")/" "$LAB/sway.conf" >"$RUN/sway.conf"
WLR_BACKENDS=headless WLR_LIBINPUT_NO_DEVICES=1 WLR_RENDER_DRM_DEVICE=/dev/dri/renderD128 SWAYSOCK=$XDG_RUNTIME_DIR/sway.sock \
  LD_PRELOAD=$LAB/xdg6.so sway -c "$RUN/sway.conf" >"$RUN/sway.log" 2>&1 &
for _ in {1..100}; do [[ -S $XDG_RUNTIME_DIR/wayland-1 ]] && break; sleep 0.05; done
sleep 0.3
export LAB_SIZE=$(<"$RUN/size")
WAYLAND_DISPLAY=wayland-1 XDG_SESSION_TYPE=wayland Hyprland -c "$LAB/hyprland.lua" >"$RUN/hyprland.log" 2>&1 &
for _ in {1..200}; do sockets=("$XDG_RUNTIME_DIR"/hypr/*/.socket.sock); [[ -S ${sockets[0]} && -S $XDG_RUNTIME_DIR/wayland-2 ]] && break; sleep 0.05; done
signature=$(basename "$(dirname "${sockets[0]}")")
export HYPRLAND_INSTANCE_SIGNATURE=$signature WAYLAND_DISPLAY=wayland-2 SWAYSOCK=$XDG_RUNTIME_DIR/sway.sock XDG_SESSION_TYPE=wayland QT_QPA_PLATFORM=wayland
(umask 077; declare -px >"$XDG_RUNTIME_DIR/lab.env")   # may hold secrets: never on the disk
"$LAB/hand/hand" "$RUN/hand.sock" "$LAB_SIZE" >"$RUN/hand.log" 2>&1 &
bash "$LAB/shell.sh"
python3 "$LAB/ctl.py" serve "$RUN" &
for _ in {1..100}; do [[ -S $RUN/ctl.sock ]] && break; sleep 0.02; done
touch "$RUN/ready"
wait
