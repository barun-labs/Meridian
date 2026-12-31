#!/bin/bash
# live.sh <lab-id> <theme>   changes the theme under a running shell, the way omarchy-theme-set tells it
cd "$(dirname "$0")"; export LAB_ID=$1
./lab sh "OMARCHY_THEME_HEADLESS=1 omarchy-theme-set '$2' >/dev/null 2>&1; cd ~/.local/state/omarchy/current/theme
  omarchy-shell shell applyTheme \"\$(base64 -w0 colors.toml)\" \"\$([[ -f shell.toml ]] && base64 -w0 shell.toml)\""
