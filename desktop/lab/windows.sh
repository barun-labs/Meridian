#!/bin/bash
# Opens windows like the user's: terminals with programs in them and stand-ins for apps.
# windows.sh [few|many]
cd "$(dirname "$0")"; export LAB_ID=${LAB_ID:-main}
# One after another, so their order is known.
open() { ./lab sh "n=\$(hyprctl -j clients | jq length); $1 >/dev/null 2>&1 & for _ in {1..80}; do sleep 0.1; ((\$(hyprctl -j clients | jq length) > n)) && break; done; sleep 0.15"; }
app() { open "alacritty --class $1,$1 -T '$2' -e sleep 9999"; }
term() { open "alacritty -e zsh -ic '$1; exec zsh' "; }
# In Omarchy's usual layout: a lab starts with the ones the user keeps.
go() { ./lab sh "hyprctl dispatch 'o.workspaces.focus($1, \"WAYLAND-1\")'; omarchy-hyprland-workspace-layout-toggle dwindle" >/dev/null 2>&1; }
go 1
term "$PWD/fakes/claude still \"Desktop-shell meridian\""
term btop
app zen "Quickshell docs — Zen Browser"
[[ ${1:-few} == many ]] && { app code "Stage.qml - meridian - Visual Studio Code"; app spotify "Spotify"; app obsidian "Omarchy Shell Setup - Obsidian"; app google-chrome "Inbox (3) - Gmail - Google Chrome"; app discord "Discord"; }
go 2
term "ssh -F none -o ProxyCommand=\"sleep 9999\" nowhere"
term "$PWD/fakes/claude busy \"Fix the load panel\""
go 3
term "nvim -u NONE /tmp/notes.txt"
go 1
