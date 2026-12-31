# themes.sh <lab-id> <theme>...   photographs the desk, the day panel, the control centre
# and the launcher in each theme, as shots/theme-<name>.png (two by two, half size)
cd "$(dirname "$0")"; export LAB_ID=$1; shift; M=~/.config/omarchy/plugins/lun.meridian
[[ -S run/$LAB_ID/ctl.sock ]] || ./lab up 2>/dev/null
for theme in "$@"; do
  ./lab sh "hyprctl clients -j | jq -r '.[].pid' | xargs -r kill 2>/dev/null; OMARCHY_THEME_HEADLESS=1 omarchy-theme-set '$theme' >/dev/null 2>&1"
  ./lab restart >/dev/null
  ./lab sh "cd $M; setsid alacritty -T 'Stage.qml: nvim' -e nvim -R $M/Stage.qml >/dev/null 2>&1 & sleep 0.7
    setsid alacritty -T '~/Projects/meridian: zsh' -e bash -c 'cd $M; eza --icons -la --group-directories-first; sleep 3600' >/dev/null 2>&1 & sleep 2.6; hyprctl configerrors"
  shot() { ./lab shot "shots/t-$LAB_ID-$1.png"; }
  ./lab hand 'move 1200 1000 0' 'sleep 60' >/dev/null; shot desk
  ./lab hand 'key logo+d' 'sleep 450' >/dev/null; shot day
  ./lab hand 'key Escape' 'sleep 150' 'key logo+n' 'sleep 450' >/dev/null; shot cc
  ./lab hand 'key Escape' 'sleep 150' 'key logo+space' 'sleep 200' 'type set' 'sleep 450' >/dev/null; shot launch; ./lab hand 'key Escape' 'key Escape' >/dev/null
  magick montage "shots/t-$LAB_ID-desk.png" "shots/t-$LAB_ID-day.png" "shots/t-$LAB_ID-cc.png" "shots/t-$LAB_ID-launch.png" -tile 2x2 -geometry 960x540+2+2 -define png:color-type=2 "shots/theme-$theme.png"
  echo "$theme $(./lab log 4 | head -4)"
done
