#!/bin/bash
# The icon packs on this machine.
#   pack.sh list                  every pack:  id <tab> name <tab> pictures of a few common apps. The first, without an
#                                 id, is every app's own icon: hicolor, but for what Omarchy draws in a theme's colours
#   pack.sh index <id> <file>     writes which pictures one has, unless <file> is up to date; says "new" if it did
#   pack.sh find <folder> <words> pictures of that name in all of them, by the indexes kept in <folder>
set -u
shopt -s nullglob
places=("$HOME/.local/share/icons" "$HOME/.icons" /usr/local/share/icons /usr/share/icons /var/lib/flatpak/exports/share/icons)

where() { local place; for place in "${places[@]}"; do [[ -f $place/$1/index.theme ]] && { printf '%s\n' "$place/$1"; return 0; }; done; return 1; }

list() {
  local place theme id name seen=" " files="" found sample wanted many=0
  for sample in firefox chromium google-chrome brave-desktop zen-browser code vscode spotify com.spotify.Client org.gnome.Nautilus discord telegram obsidian vlc gimp org.kde.dolphin steam libreoffice-calc onlyoffice-desktopeditors remmina org.remmina.Remmina nvim btop kitty Alacritty mpv; do
    for found in /usr/share/icons/hicolor/{128x128,scalable,64x64,256x256,48x48}/apps/"$sample".{svg,png}; do [[ -e $found ]] && { files+=$'\t'$found; ((++many)); break; }; done
    ((many == 5)) && break
  done
  printf '\t%s\n' "$files"
  for place in "${places[@]}"; do
    for theme in "$place"/*/index.theme; do
      id=${theme%/index.theme}; id=${id##*/}
      case $id in hicolor|default|*[!A-Za-z0-9._+\ -]*) continue ;; esac
      [[ $seen == *" $id "* ]] && continue
      # A pack of pointers has no folders of its own.
      grep -qm1 '^Directories=.*[a-z]' "$theme" || continue
      name=$(grep -m1 '^Name=' "$theme"); name=${name#Name=}; name=${name//$'\t'/ }
      files=""
      for wanted in "firefox chromium google-chrome web-browser" "org.gnome.Nautilus system-file-manager nautilus" "utilities-terminal Alacritty terminal" "code vscode com.visualstudio.code accessories-text-editor" "spotify multimedia-audio-player audio-x-generic" "preferences-system org.gnome.Settings systemsettings" "accessories-calculator org.gnome.Calculator"; do
        found=""
        for sample in $wanted; do
          for found in "$place/$id"/{64x64,64,48x48,48,scalable,96x96}/{apps,categories}/"$sample".{svg,png} "$place/$id"/{apps,categories}/{64,48,scalable,32}/"$sample".{svg,png}; do [[ -e $found ]] && break 2; found=""; done
        done
        [[ -n $found ]] && files+=$'\t'$found
      done
      # Signs for menus and folders alone make no pack of apps.
      [[ $files == *$'\t'*$'\t'* ]] || continue
      seen+="$id "
      printf '%s\t%s%s\n' "$id" "${name:-$id}" "$files"
    done
  done
}

# One line for each folder, "@number <tab> folder", then "name <tab> number <tab> svg or png" for the best picture of
# each name: near 64 pixels, its own before one of a pack it builds on.
index() {
  local id=$1 out=$2 chain=() queue=("$1") base more
  while ((${#queue[@]} && ${#chain[@]} < 8)); do
    id=${queue[0]}; queue=("${queue[@]:1}")
    [[ $id == hicolor && $1 != hicolor ]] && continue
    base=$(where "$id") || continue
    [[ " ${chain[*]} " == *" $base "* ]] && continue
    chain+=("$base")
    # Apps put their own pictures there, in more than one place.
    [[ $id == hicolor ]] && for more in "${places[@]}"; do [[ -d $more/hicolor && $more/hicolor != "$base" ]] && chain+=("$more/hicolor"); done
    IFS=, read -ra more < <(grep -m1 '^Inherits=' "$base/index.theme" | cut -d= -f2-)
    queue+=("${more[@]}")
  done
  ((${#chain[@]})) || { rm -f "$out"; echo gone; return; }
  local fresh=1
  [[ -s $out ]] || fresh=0
  for base in "${chain[@]}"; do [[ $base/index.theme -nt $out || $base -nt $out ]] && fresh=0; [[ $base == */hicolor && -n $(find "$base" -type d -newer "$out" -print -quit 2>/dev/null) ]] && fresh=0; done
  ((fresh)) && return
  mkdir -p "${out%/*}"
  for base in "${chain[@]}"; do
    printf '#%s\n' "$base"
    # Omarchy lays its own drawings over the apps' icons there, as links.
    if [[ $base == */hicolor ]]; then find "$base" -path '*/apps/*' \( -name '*.svg' -o -name '*.png' \) ! -name '*-symbolic*' ! -lname '*/omarchy/current/icons/*'; find /usr/share/pixmaps -maxdepth 1 \( -name '*.svg' -o -name '*.png' \) 2>/dev/null
    else find -L "$base" \( -path '*/apps/*' -o -path '*/categories/*' -o -path '*/devices/*' -o -path '*/places/*' -o -path '*/preferences/*' -o -name 'application-x-executable.*' \) \( -name '*.svg' -o -name '*.png' \) ! -name '*-symbolic*' ! -path '*/symbolic/*' 2>/dev/null; fi
  done | awk '
    /^#/ { depth++; next }
    {
      cut = match($0, /\/[^\/]*$/); folder = substr($0, 1, cut); file = substr($0, cut + 1)
      ending = substr(file, length(file) - 2); name = substr(file, 1, length(file) - 4)
      if (!(folder in rank)) {
        size = 0
        if (folder ~ /scalable/) size = 60
        else if (folder ~ /pixmaps/) size = 400
        else if (match(folder, /\/[0-9]+(x[0-9]+)?(@[0-9]x?)?\//)) size = substr(folder, RSTART + 1) + 0
        off = size - 64; rank[folder] = depth * 10000 + (folder ~ /\/apps\// ? 0 : 1000) + (off < 0 ? -off * 2 : off) + (folder ~ /@/ ? 3 : 0)
      }
      score = rank[folder] + (ending == "png" ? 20 : 0)
      if (!(name in best) || score < best[name]) { best[name] = score; at[name] = folder; end[name] = ending }
    }
    END {
      for (name in best) { if (!(at[name] in number)) { number[at[name]] = ++count; print "@" count "\t" at[name] } }
      for (name in best) print name "\t" number[at[name]] "\t" end[name]
    }' >"$out.part.$$" && mv "$out.part.$$" "$out" && echo new
}

# The path of every picture whose name has all the words in it, the shortest names first and one pack after another.
find_() {
  local folder=$1 id files=(); shift
  while IFS=$'\t' read -r id _; do index "$id" "$folder/$id.txt" >/dev/null; [[ -s $folder/$id.txt ]] && files+=("$folder/$id.txt"); done < <(printf 'hicolor\n'; list | tail -n +2)
  ((${#files[@]})) && awk -F'\t' -v words="${*,,}" '
    BEGIN { many = split(words, word, " ") }
    FNR == 1 { delete place }
    /^@/ { place[substr($1, 2)] = $2; next }
    { name = tolower($1); for (i = 1; i <= many; i++) if (!index(name, word[i])) next
      path = place[$2] $1 "." $3
      # The light and dark twins of a pack draw their apps alike.
      twin = path; sub(/[-_ ]([Dd]ark|[Ll]ight)\//, "/", twin)
      if (!seen[twin]++) printf "%03d\t%s\n", length(name) + (index(name, word[1]) == 1 ? 0 : 20), path }' "${files[@]}" | sort -s -k1,1 | cut -f2 | head -120
}

case ${1:-} in
  find) shift; find_ "$@" ;;
  list) list ;;
  index) index "$2" "$3" ;;
  *) echo "usage: pack.sh list | index <id> <file> | find <folder> <words>" >&2; exit 2 ;;
esac
