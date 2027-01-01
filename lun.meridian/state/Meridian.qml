pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Commons
import "../model/Day.js" as Day
import "../model/Sky.js" as Sky
import "../model/Settings.js" as Choices

// What Meridian's parts share: the time, the sun, the theme's sky, and where each
// panel is. One copy serves every monitor, and it only wakes on the minute.
Singleton {
  id: root

  // ---- the theme's sky
  property var palette: Sky.palette("")
  readonly property var themeSky: Sky.sky(palette)
  readonly property var sky: Sky.painted(palette, themeSky, Prefs)
  readonly property bool light: palette.light
  readonly property color accent: Prefs.accentMode === "hour" ? Sky.accent(palette, sky, height)
    : colour(Prefs.accentMode === "solar" && height < Math.sin(-0.833 * Math.PI / 180) ? Prefs.nightAccent : Prefs.accent, palette.accent)
  readonly property color accentInk: Sky.readable(palette, String(accent))
  // A colour chosen in the settings: one of the theme's by its name, or one of its own.
  function colour(chosen, otherwise) { return chosen === "theme" ? otherwise : chosen.charAt(0) === "#" ? chosen : palette[chosen] || otherwise }
  // How strongly a second line of text is drawn, and a hint: as much as this theme needs.
  readonly property real soft: Sky.strength(palette, 5.2, 0.6)
  readonly property real faint: Sky.strength(palette, 3.4, 0.45)
  readonly property real veil: Sky.veil(palette, soft)
  // The sun's colour now, or the moon's: the one light everything is lit by.
  readonly property real height: Sky.height(sun, minute)
  readonly property color lamp: Sky.lamp(palette, sky, height)

  FileView {
    id: colors
    path: Color.currentThemePath + "/colors.toml"
    printErrors: false
    onLoaded: root.palette = Sky.palette(text())
  }
  Timer { id: rethemed; interval: 30; onTriggered: colors.reload() }
  Connections {
    target: Color
    function onBackgroundChanged() { rethemed.restart() }
    function onForegroundChanged() { rethemed.restart() }
    function onAccentChanged() { rethemed.restart() }
    function onUrgentChanged() { rethemed.restart() }
  }

  // The corner of every panel, wider than a window's.
  readonly property int radius: Style.space(Prefs.corners)

  // ---- the time, here and in the cities chosen in the settings
  readonly property date now: clock.date
  readonly property int minute: now.getHours() * 60 + now.getMinutes()
  // The date apart from the time: what hangs on it is worked out once a day.
  readonly property int year: now.getFullYear()
  readonly property int month: now.getMonth()
  readonly property int day: now.getDate()
  readonly property int offset: -now.getTimezoneOffset()
  readonly property var locale: Qt.locale(I18n.formatLocale)
  readonly property int week: Day.isoWeek(year, month, day)
  function timeFormat(seconds) { return (Prefs.hours === "12" ? "h:mm" : "HH:mm") + (seconds ? ":ss" : "") + (Prefs.hours === "12" ? " AP" : "") }
  function clockText(minute) { return Day.clockText(minute, Prefs.hours === "12") }
  function clockThere(zone, minute) { return offsets[zone] === undefined ? "" : clockText(Day.there(minute, offsets[zone], offset).minute) }
  readonly property var cities: Prefs.cities
  property var offsets: ({})
  readonly property var here: Day.hereCity(cities, offsets, offset)
  // Without a city in this time zone: the equator, at the zone's own noon.
  readonly property var sun: sunOver(here ? here.lat : 0, here ? here.lon : offset / 4)
  readonly property var sunTimes: Sky.times(sun)
  SystemClock { id: clock; precision: SystemClock.Minutes }

  // A place's sun, on this desktop's clock.
  function sunOver(lat, lon) { return Sky.path(year, month, day, lat, lon, offset) }

  // QML knows no time zone but its own, so `date` is asked, on the hour for a
  // change to or from summer time.
  function probe() { learn(cities.map(function(city) { return city.zone }), true) }
  // Asks for the zones not known yet, or for all of them again.
  property var wanted: []
  function learn(list, again) {
    list.forEach(function(zone) { if ((again || offsets[zone] === undefined) && wanted.indexOf(zone) < 0) wanted.push(zone) })
    if (!wanted.length || zones.running) return
    zones.command = ["bash", "-c", "export TZ; for zone; do TZ=$zone; printf '%s %(%z)T\\n' \"$zone\" -1; done", "bash"].concat(wanted)
    wanted = []
    zones.running = true
  }
  onCitiesChanged: probe()
  onMinuteChanged: if (minute % 60 === 0) probe()
  Process {
    id: zones
    stdout: StdioCollector { onStreamFinished: root.offsets = Object.assign({}, root.offsets, Day.parseOffsets(text)) }
    onExited: if (root.wanted.length) root.learn([])
  }

  // ---- panels. A place is what a panel belongs to: a widget in some monitor's bar,
  // or the launcher, which belongs to none. One is open at a time, and Stage draws it.
  property var places: []
  property var current: null
  function enrol(place) { places = places.concat([place]) }
  function leave(place) {
    if (current === place) current = null
    places = places.filter(function(other) { return other !== place })
  }

  // The bar closes any other panel, its own or one of Omarchy's, when a place asks for the floor.
  function opened(place) {
    var last = current
    current = place
    pointer = null
    arrival.restart()
    if (last && last !== place) last.close()
    if (place.bar) place.bar.requestPopout(place.owner)
  }
  function closed(place) {
    if (current === place) current = null
    if (place.bar) place.bar.releasePopout(place.owner)
  }

  // A key opens the one on the monitor in use, or the spare one without a widget.
  function place(part) {
    var focused = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
    var mine = places.filter(function(place) { return place.part === part })
    return mine.find(function(place) { return !place.loose && !place.suppressed && place.screenName === focused }) || mine.find(function(place) { return place.loose }) || null
  }
  function toggle(part) { var found = place(part); if (found) found.toggle() }
  function open(part) { var found = place(part); if (found) found.open() }
  // On a page of its own, which the control centre has.
  property string page: ""
  property string spot: ""      // the setting to point out there
  function openAt(part, page, spot) { root.spot = spot || ""; root.page = page || ""; open(part) }
  function close(part) { places.forEach(function(place) { if (place.part === part) place.close() }) }
  // Tab goes round these three. The bar's own way of switching mixes up two
  // widgets of one plugin in the same section.
  readonly property var ring: ["clock", "pulse", "status"]
  function next(place, direction) {
    var at = ring.indexOf(place.part)
    if (at >= 0) open(ring[(at + direction + ring.length) % ring.length])
  }

  // A shortcut is being typed: every key is for the panel.
  property bool listening: false

  // What the pointer is on, or the arrow keys have come to. One for the screen.
  property var cursor: null
  // Qt reports a resting pointer whenever something slides or changes under it. It
  // chooses something only by moving: not by where a new panel finds it, nor while
  // that panel is still arriving.
  property var pointer: null
  Timer { id: arrival; interval: 200 }
  function pointed(area) {
    var at = area.mapToItem(null, area.mouseX, area.mouseY), found = pointer
    if (found && Math.abs(at.x - found.x) + Math.abs(at.y - found.y) < 2) return false
    Qt.callLater(root.follow, at)   // whatever else lies there is asked in the same moment
    return !!found && !arrival.running
  }
  function follow(at) { pointer = at }

  // Where a file that comes with Meridian lies, for a command or a reader of files.
  function path(url) { return decodeURIComponent(String(url).replace(/^[a-z]+:\/\//, "")) }

  property var words: null       // the strings, for what is not told them
  signal rest()                  // the typing in a field is over
  property var library: null
  property string edge: "top"    // the one of the screen the bar is on
  property bool samples: false   // the settings were opened, which show every typeface in itself

  // What a click can be set to do (ACTS in model/Settings.js).
  readonly property var doors: ({ launcher: "mark", day: "clock", load: "pulse", controls: "status", settings: "settings" })
  function act(name, host) {
    var part = doors[name]
    if (part) host && host.part === part ? host.toggle() : toggle(part)
    else if (name === "menu") menu("root")
    else if (name === "power") menu("system")
    else if (name === "theme") pick("themes")
    else if (name === "background") pick("backgrounds")
    else if (name === "lock") Quickshell.execDetached(["omarchy-system-lock"])
  }
  // Omarchy's own pickers for the rest of the look.
  function pick(source) { var what = JSON.stringify({ source: source }); ask("shell", "summon", ["omarchy.image-picker", what], ["omarchy-shell", "shell", "summon", "omarchy.image-picker", what]) }

  // The sections of each screen's bar, as Omarchy laid them out: { left, centerBegin,
  // center, centerEnd, right }. SkyLine draws the ground of a bar in islands by them.
  property var sections: ({})
  property var arrived: []
  function laid(place) { if (arrived.indexOf(place) < 0) arrived.push(place); settle.restart() }
  Timer { id: settle; interval: 60; onTriggered: { var seen = {}; root.arrived.forEach(function(place) { if (place && place.screenName && !seen[place.screenName]) { seen[place.screenName] = true; root.survey(place) } }); root.arrived = [] } }
  function survey(place) {
    var window = place && place.QsWindow ? place.QsWindow.window : null
    if (!window || !window.contentItem) return
    var found = {}
    function look(item, depth) {
      for (var i = 0; i < item.children.length; i++) {
        var child = item.children[i]
        if (typeof child.region === "string" && child.rowMemo !== undefined) { if (!found[child.region] || child.visible) found[child.region] = child }
        else if (depth < 10) look(child, depth + 1)
      }
    }
    look(window.contentItem, 0)
    var next = Object.assign({}, sections)
    next[place.screenName] = found
    sections = next
  }

  // How wide the parts of each bar are that another has to make room for.
  property var spans: ({})
  function span(screen, part, width) { var next = Object.assign({}, spans); next[screen + "/" + part] = width; spans = next }

  // ---- Omarchy's own services answer calls inside the shell. Where one has moved
  // since, its command is started instead. Returns the answer, or null.
  function ask(target, method, args, command) {
    var answer = IpcRegistry.call(target, method, args || [])
    if (answer.ran) return answer.output
    if (command) Quickshell.execDetached(command)
    return null
  }
  function moveBar(edge) { Quickshell.execDetached(["omarchy-bar", "position", edge]) }

  // A picture, by the desktop's own file window. That one takes the keyboard, so the
  // settings step aside and come back to `page` with what was picked.
  function choosePicture(title, page, take, spot) {
    if (picker.running) return
    if (current) current.close()
    picker.page = page
    picker.spot = spot || ""
    picker.take = take
    picker.command = ["omarchy-file-select", "--title", title, "--extensions", "svg png webp jpg jpeg"]
    picker.running = true
  }
  function chooseLogo(title) { choosePicture(title, "logo", function(file) { Prefs.change({ logoPicture: file, logo: "picture" }) }) }
  Process {
    id: picker
    property string page
    property string spot
    property var take
    stdout: StdioCollector { id: picked }
    onExited: {
      var file = picked.text.split("\n")[0]
      if (file) take(file)
      root.openAt("settings", page, spot)
    }
  }
  // The colour under a click anywhere on the screen, for a setting.
  function pickColour(name) {
    if (dropper.running) return
    if (current) current.close()
    dropper.name = name
    dropper.running = true
  }
  Process {
    id: dropper
    property string name: ""
    command: ["bash", "-c", "sleep 0.2; hyprpicker -f hex"]
    stdout: StdioCollector { id: dropped }
    onExited: {
      var found = dropped.text.match(/#[0-9a-f]{6}/i)
      if (found) Prefs.put(name, found[0].toLowerCase())
      root.openAt("settings", Choices.SHAPE[name].on.split("/")[0], name)
    }
  }
  function menu(route) { return ask("shell", "summon", ["omarchy.menu", JSON.stringify({ menu: route })], ["omarchy-menu", "summon", route]) }
}
