#!/usr/bin/env bash
# Fixture-only icon ownership and uninstall checks. No host pacman database or
# theme directories are read or changed; all package commands are test doubles.
set -euo pipefail

repo=$(cd "$(dirname "$0")/../.." && pwd)
cd "$repo"
script="$repo/lun.meridian/icons/pack.sh"
temp=$(mktemp -d "${TMPDIR:-/tmp}/meridian-icons.XXXXXX")
trap 'rm -rf "$temp"' EXIT
mkdir -p "$temp/bin" "$temp/cache"
export HOME="$temp/home"
export XDG_CACHE_HOME="$temp/cache"
export FAKE_ICON_DB="$temp/packages.tsv"
mkdir -p "$HOME"

cat >"$temp/bin/pacman" <<'PACMAN'
#!/usr/bin/env bash
set -euo pipefail
db=$FAKE_ICON_DB
verb=${1:-}; shift || true
while [[ ${1:-} == -- ]]; do shift; done
case $verb in
  -Qq)
    pkg=${1:-}
    awk -F '\t' -v pkg="$pkg" '$1 == pkg { found = 1 } END { exit !found }' "$db" && printf '%s\n' "$pkg"
    ;;
  -Qlq)
    pkg=${1:-}
    awk -F '\t' -v pkg="$pkg" '$1 == pkg { print $2 }' "$db"
    ;;
  -Qoq)
    file=${1:-}
    awk -F '\t' -v file="$file" '$2 == file { print $1; found = 1 } END { exit !found }' "$db"
    ;;
  -R)
    pkg=${1:-}
    if [[ ${FAKE_BLOCKED:-} == "$pkg" ]]; then echo 'fixture dependency blocks removal' >&2; exit 1; fi
    awk -F '\t' -v pkg="$pkg" '$1 != pkg' "$db" >"$db.next"
    [[ -s $db.next ]] || : >"$db.next"
    mv "$db.next" "$db"
    ;;
  *) echo "unexpected pacman fixture command: $verb $*" >&2; exit 90 ;;
esac
PACMAN

cat >"$temp/bin/pkexec" <<'PKEXEC'
#!/usr/bin/env bash
if [[ ${FAKE_PKEXEC_EXIT:-} ]]; then exit "$FAKE_PKEXEC_EXIT"; fi
exec "$@"
PKEXEC
chmod +x "$temp/bin/pacman" "$temp/bin/pkexec"
export PATH="$temp/bin:$PATH"

fail() { echo "FAIL: $*" >&2; exit 1; }
run() { bash "$script" "$@"; }
seed_tela() {
  cat >"$FAKE_ICON_DB" <<'DB'
tela-circle-icon-theme-standard	/usr/share/icons/Tela-circle/index.theme
tela-circle-icon-theme-standard	/usr/share/icons/Tela-circle-light/index.theme
tela-circle-icon-theme-standard	/usr/share/icons/Tela-circle-dark/index.theme
DB
}
status() { cat "$XDG_CACHE_HOME/meridian/icons/transactions/$1.status"; }

# The standard Tela package is verified as owner of all three variants.
seed_tela
printf 'unmanaged-icon-theme\t/usr/share/icons/Unmanaged/index.theme\n' >>"$FAKE_ICON_DB"
owners=$(run owners)
[[ $owners == $'tela-circle-icon-theme-standard\tTela-circle\tTela Circle\tTela-circle,Tela-circle-light,Tela-circle-dark' ]] || fail "Tela ownership was not grouped or unmanaged ownership leaked: $owners"

# A confirmed removal targets one exact package and leaves the transaction result.
run uninstall tela-circle-icon-theme-standard success1 || fail 'fixture removal unexpectedly failed'
[[ $(status success1) == success ]] || fail 'successful removal status missing'
if grep -q '^tela-circle-icon-theme-standard[[:space:]]' "$FAKE_ICON_DB"; then fail 'the owning package was not removed from the fixture database'; fi

# The ordinary pacman dependency check can block removal; no package state is lost.
seed_tela
if FAKE_BLOCKED=tela-circle-icon-theme-standard run uninstall tela-circle-icon-theme-standard blocked1 2>/dev/null; then fail 'dependency-blocked removal returned success'; fi
[[ $(status blocked1) == failed && -s $FAKE_ICON_DB ]] || fail 'blocked removal changed fixture ownership'

# A dismissed polkit prompt is reported as cancellation, with package and themes intact.
if FAKE_PKEXEC_EXIT=126 run uninstall tela-circle-icon-theme-standard cancel1; then fail 'cancelled authorization returned success'; fi
[[ $(status cancel1) == cancelled && -s $FAKE_ICON_DB ]] || fail 'cancelled removal changed fixture ownership'

# A stale confirmation fails closed after an external removal.
: >"$FAKE_ICON_DB"
if run uninstall tela-circle-icon-theme-standard missing1 2>/dev/null; then fail 'missing package returned success'; fi
[[ $(status missing1) == missing ]] || fail 'missing package was not reported'

# An arbitrary display name or package cannot grant a removal capability.
if run uninstall tela-circle-theme removedisplay1 2>/dev/null; then fail 'unsupported target was accepted'; fi
[[ $(status removedisplay1) == failed ]] || fail 'unsupported target was not reported'

# A shelf pack installed before Meridian is still found by its verified owner.
printf 'papirus-icon-theme\t/usr/share/icons/Papirus/index.theme\n' >"$FAKE_ICON_DB"
owners=$(run owners)
[[ $owners == $'papirus-icon-theme\tPapirus\tPapirus\tPapirus' ]] || fail "previously installed shelf pack was not recognized: $owners"

# QML's pure state rules cover variants, restart restoration and global ownership.
node <<'NODE'
const assert = require('node:assert/strict')
const IconState = require(process.cwd() + '/lun.meridian/icons/State.js')
const owner = { package: 'tela-circle-icon-theme-standard', family: 'Tela-circle', name: 'Tela Circle',
  themes: ['Tela-circle', 'Tela-circle-light', 'Tela-circle-dark'] }
const cards = IconState.grouped(owner.themes.map(id => ({ id, name: id, files: [] })), [owner])
assert.equal(cards.length, 1)
assert.deepEqual(cards[0].themeIds, owner.themes)
assert.equal(cards[0].owners[0].package, owner.package)

assert.equal(IconState.effectivePack('Tela-circle-light', ['Tela-circle-light', 'hicolor']), 'Tela-circle-light')
assert.equal(IconState.repairedPreference('Tela-circle-light', ['Tela-circle-dark', 'hicolor']), '')
assert.equal(IconState.repairedPreference('Tela-circle-dark', ['Tela-circle-dark', 'hicolor']), 'Tela-circle-dark') // inactive sibling removed
assert.equal(IconState.effectivePack('Tela-circle-light', ['hicolor']), 'hicolor') // external removal or an old saved look
assert.equal(IconState.effectivePack('Tela-circle-light', ['Tela-circle-light', 'hicolor']), 'Tela-circle-light') // reinstall

assert.equal(IconState.everywhere(true, 'Tela-circle', ['Tela-circle', 'hicolor']), 'Tela-circle')
assert.equal(IconState.everywhere(false, 'Tela-circle', ['Tela-circle', 'hicolor']), '')
const set = IconState.globalPlan(null, 'Adwaita', 'Tela-circle')
assert.deepEqual(set, { action: 'set', value: 'Tela-circle', record: { previous: 'Adwaita', applied: 'Tela-circle' } })
assert.deepEqual(IconState.globalPlan(set.record, 'Tela-circle', ''), { action: 'set', value: 'Adwaita', record: null }) // shell restart / uninstall
assert.deepEqual(IconState.globalPlan(set.record, 'User-theme', ''), { action: 'none', record: null }) // external change wins
console.log('icon state fixtures passed')
NODE

echo 'icon package fixtures passed'
