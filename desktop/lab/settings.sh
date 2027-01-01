#!/bin/bash
# settings.sh <plugin dir> [n/of]: every setting of the catalogue, one after another, asked for by name, changed with
# the keys alone, and read back from the file; a few of each kind are also taken back with Ctrl+Z. Says only what is
# wrong. In a lab that is up. 1/2 and 2/2 do half each, for two labs at once (about a minute).
cd "$(dirname "$(readlink -f "$0")")"; export LAB_ID=${LAB_ID:-main}; part=${2:-1/1}; wrong=0; n=0
plan=$(node -e '
const m = require(process.argv[1] + "/model/Settings.js"), [at, of] = process.argv[2].split("/").map(Number), S = m.SHAPE
const start = Object.fromEntries(Object.keys(S).map(n => [n, S[n].start]))
const others = Object.keys(S).flatMap(n => (S[n].of || (typeof S[n].start === "boolean" ? [true, false] : n === "iconPack" ? ["Papirus"] : [])).map(v => ({ [n]: v })))
// what else has to be set for this one to show
function before(n) {
  if (m.matters(n, start)) return {}
  for (const a of others) if (m.matters(n, { ...start, ...a })) return a
  for (const a of others) for (const b of others) if (m.matters(n, { ...start, ...a, ...b })) return { ...a, ...b }
  return null
}
const seen = {}
Object.keys(S).filter(n => !S[n].own && !S[n].check && !["chord", "text"].includes(m.kind(n))).forEach((n, i) => {
  if (i % of !== at - 1) return
  const kind = m.kind(n), pre = before(n), top = pre && { ...start, ...pre }[n] >= S[n].to; seen[kind] = (seen[kind] || 0) + 1
  const keys = kind === "slider" || kind === "stepper" ? ["key " + (top ? "Left" : "Right")] : kind === "colour" || ["logoClick", "dateStyle", "dayLightLayout"].includes(n) ? ["key Right", "sleep 40", "key Return"] : ["key Return"]   // a wide choice can start on the selected chip
  console.log([n, S[n].on.split("/")[0], pre ? JSON.stringify(pre) : "never", seen[kind] <= 2 ? "undo" : "-", ...keys].join("\t"))
})' "$1" "$part") || exit 1
# The save timer is 350 ms, but a font or scale change can spend another
# frame or two laying out the shell first. Wait for the specific edit.
value() {
  local got
  for _ in {1..3}; do
    got=$(./lab sh "sleep 0.4; jq -c '.$1' ~/.config/omarchy/meridian.json")
    if [[ $2 == undo ]]; then [[ $got == "$was" ]] && break
    else [[ $got != "$was" && $got != null ]] && break; fi
  done
  echo "$got"
}
while IFS=$'\t' read -r name page pre undo a b c; do
  ((n++)); [[ $pre == never ]] && { echo "FAIL  $name can never be seen"; ((wrong++)); continue; }
  ./lab sh "printf '%s' '$pre' >~/.config/omarchy/meridian.json; sleep 0.12; omarchy-shell meridian.settings page $page/$name" >/dev/null
  was=$(jq -c ".$name" <<<"$pre")
  ./lab hand 'sleep 160' 'key Down' 'sleep 50' "$a" ${b:+"$b"} ${c:+"$c"} >/dev/null
  got=$(value "$name")
  [[ $got != "$was" && $got != null ]] || { echo "FAIL  $name: still $got"; ((wrong++)); continue; }
  [[ $undo == undo ]] || continue
  ./lab hand 'key ctrl+z' >/dev/null; got=$(value "$name" undo); [[ $got == "$was" ]] || { echo "FAIL  $name: Ctrl+Z left $got, it was $was"; ((wrong++)); }
done <<<"$plan"
echo "settings $part: $n tried, $wrong wrong"
./lab log 8 | grep -v 'volumeSink\|audio/Panel.qml:134'
(( wrong == 0 ))
