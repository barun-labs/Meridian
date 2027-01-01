import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Icons.js" as Icons
import "../model/Launcher.js" as Model
import "../model/Settings.js" as Choices
import "../model/Pages.js" as Pages
import "../model/Title.js" as Title
import "../model/Layouts.js" as Layouts

// The launcher: apps, open windows, sums, Meridian's panels and every entry of
// Omarchy's menu, from one field. Empty, it shows what is opened most.
Item {
  id: view
  required property var host
  required property bool active
  property bool priming: false
  readonly property var strings: host.strings
  readonly property int inset: Style.space(14)
  readonly property int columns: Prefs.launcherColumns
  readonly property int cells: columns * Prefs.launcherRows
  readonly property int rowHeight: Style.space(Prefs.launcherRowHeight)
  readonly property int room: Math.max(rowHeight, host.availableHeight - Style.space(120))
  readonly property int lines: Math.min(Prefs.launcherLines, Math.floor(room / rowHeight))
  readonly property int cellHeight: Math.min(Style.space(Prefs.launcherIcon + (Prefs.launcherNames ? 54 : 26)), Math.floor(room / Prefs.launcherRows))
  function finds(kind) { return Choices.has(Prefs.launcherFinds, kind) }
  readonly property string query: field.text.trim()
  readonly property bool searching: query !== ""
  readonly property bool choosingLook: query.charAt(0) === "~" && finds("panels")
  readonly property color ink: Commons.Color.popups.text
  implicitWidth: Style.space(Prefs.launcherWidth)
  implicitHeight: body.y + Math.max(Style.space(52), searching ? list.height : grid.height) + foot.height + Style.space(6)

  property int index: 0
  property int first: 0
  property var selected: null
  property string armed: ""      // the final row that has been asked for once
  property var used: ({})
  property int revision: 0       // counts changes of the app list

  // What there is to open, worked out while this is open. A closed launcher keeps what
  // it showed, so it closes as it was and opens with little to change.
  property var windows: []
  property var favourites: []
  readonly property var runs: active && (searching || Prefs.launcherFill === "frequent") ? running() : null
  onRunsChanged: if (runs) windows = runs
  readonly property var history: Prefs.launcherHistory ? used : ({})
  readonly property var catalogue: {
    revision
    var library = Meridian.library
    return library ? library.sortedEntries("").map(function(row) {
      return { id: row.entry.id, name: library.entryName(row.entry), icon: row.entry.icon }
    }) : []
  }
  readonly property string runningIds: windows.map(function(window) { return window.id }).join("\n")
  // Load app pictures while the stage draws its warm-up frame. Keep the same
  // delegates on re-open if the ordering and catalogue entries still match.
  readonly property var liked: (active || priming) && !searching ? Model.grid(catalogue, Prefs.launcherPins, Prefs.launcherFill, history, runningIds.split("\n"), Date.now(), cells) : null
  onLikedChanged: if (liked) {
    if (liked.length !== favourites.length || liked.some(function(app, i) { return app !== view.favourites[i] })) favourites = liked
    index = Math.max(0, Math.min(index, liked.length - 1))
  }
  function running() {
    return Hyprland.toplevels.values.filter(function(window) { return !!window && !!window.wayland }).map(function(window) {
      var app = Apps.who(window)
      return { id: app.id, address: window.address, title: Prefs.presentation ? app.name : Title.clean(window.title), app: app.name, icon: Apps.picture(app), glyph: app.sign, space: window.workspace ? window.workspace.id : 0 }
    })
  }
  readonly property string currentApp: searching ? (results[index] && results[index].kind === "app" ? results[index].key : "") : (favourites[index] ? favourites[index].id : "")
  function pin(id) {
    var pins = Prefs.launcherPins, at = pins.indexOf(id)
    if (id && (at >= 0 || pins.length < 50)) Prefs.put("launcherPins", at < 0 ? pins.concat([id]) : Choices.drop(pins, at))
  }
  property var menu: []
  readonly property var panels: !finds("panels") ? [] : [["status/wifi", "wifi", Icons.wifi[4]], ["status/bluetooth", "bluetooth", Icons.bluetooth], ["status/sound", "sound", Icons.volume[2]], ["status", "controls", Icons.tune],
    ["clock", "day", Icons.calendar], ["pulse", "load", Icons.pulse], ["settings", "settings", Icons.cog]].map(function(panel) {
    return { kind: "panel", id: panel[0], label: strings.t(panel[1]), path: strings.t("panel." + panel[1]), words: strings.t("words." + panel[1]), glyph: panel[2], needs: [], unless: "" }
  }).concat(settings)
  // Every page of the settings, and every setting on it.
  readonly property var settings: Pages.all().map(function(page) {
    return { kind: "panel", id: "settings/" + page, label: strings.t("page." + page), path: strings.t("settings"), words: strings.t("page." + page + ".about"), glyph: Icons[Pages.SIGNS[page]], needs: [], unless: "" }
  }).concat(Object.keys(Choices.SHAPE).filter(function(name) { return !Choices.SHAPE[name].check }).map(function(name) {
    var page = Choices.SHAPE[name].on.split("/")[0]
    return { kind: "panel", id: "settings/" + page + "/" + name, label: strings.t("set." + name), path: strings.t("settings") + " \u203a " + strings.t("page." + page), words: [strings.t("page." + page), strings.t("group." + Choices.SHAPE[name].on.replace("/", "."), ""), strings.t("set." + name), strings.t("set." + name + ".note", "")].join(" "), glyph: Icons[Pages.SIGNS[page]], needs: [], unless: "", deep: true }
  }))

  // Entries of Omarchy's menu can depend on the machine. The conditions of the ones
  // found are tried then, once, and a row waits for its answer.
  property var known: ({})
  readonly property var catalogueIndex: Model.prepare(finds("menu") ? panels.concat(menu) : panels)
  readonly property var candidates: {
    if (!searching || choosingLook) return []
    revision
    var library = Meridian.library
    var apps = library && finds("apps") ? library.sortedEntries(query).map(function(row) {
      return { id: row.entry.id, name: library.entryName(row.entry), note: library.entrySubtext(row.entry), icon: row.entry.icon, score: row.score }
    }) : []
    return Model.candidates(query, apps, catalogueIndex, history, Date.now(), finds("sums"))
  }
  function looks() {
    var typed = query.slice(1).trim()
    return Prefs.catalogue.map(function(look, at) {
      var name = look.own ? look.name : strings.t("look." + look.name)
      return { kind: "look", key: look.id, title: name, note: look.own ? strings.t("looks.own") : "", glyph: Icons.looks, values: look.values, score: typed ? Model.match(name, typed) : 1, at: at }
    }).filter(function(row) { return row.score > 0 }).sort(function(a, b) { return b.score - a.score || a.at - b.at })
  }
  readonly property var quick: {
    if (!searching || !finds("panels")) return []
    var text = query.toLowerCase()
    if (/^day( |$)/.test(text)) {
      var term = text.slice(3).trim()
      return Layouts.catalogue(Prefs.layouts, strings).filter(function(entry) {
        return !term || entry.name.toLowerCase().indexOf(term) >= 0 || entry.id.slice(6) === term
      }).map(function(entry) {
        return { kind: "layout", key: entry.id, title: entry.name, note: strings.t("launcher.layoutHint"), glyph: Icons.calendar, values: entry.values }
      })
    }
    var match = /^focus(?: (\d{1,3}))?$/.exec(text)
    if (match || /^(pause|resume|end) focus$/.test(text) || text === "break") {
      var rows = [], minutes = match && match[1] ? Number(match[1]) : Prefs.focusMinutes
      function add(action, title) { rows.push({ kind: "timer", key: action, title: title, glyph: Icons.coffee, minutes: minutes }) }
      if (Focus.active) {
        if (text !== "end focus") add("toggle", strings.t(Focus.running ? "launcher.pause" : "launcher.go"))
        add("finish", strings.t("launcher.stop"))
      } else if (match && minutes >= 1 && minutes <= 120) add("start", strings.t("launcher.focus").arg(minutes))
      else if (text === "break") add("break", strings.t("launcher.break"))
      return rows
    }
    if (text === "restore app icons" || text === "remove icons") return [{ kind: "panel", key: "settings/icons", title: strings.t("launcher.resetIcons"), glyph: Icons.packs }]
    if (text === "edit clock") return [{ kind: "panel", key: "settings/clock", title: strings.t("page.clock"), glyph: Icons.clock }]
    if (text === "presentation") return [{ kind: "privacy", key: "mask", title: strings.t("launcher.privacyToggle"), glyph: Icons.windows }]
    return []
  }
  readonly property var matches: !searching ? [] : choosingLook ? looks() : quick.concat(Model.ranked(query, candidates, finds("windows") ? windows : [], 24, finds("web"), Prefs.launcherOrder === "grouped" ? Prefs.launcherFinds.split(" ") : null)).slice(0, 24)
  readonly property var results: matches.filter(function(row) {
    return row.kind !== "menu" || (row.needs.every(function(test) { return view.known[test] === true }) && (!row.unless || view.known[row.unless] === false))
  })
  onMatchesChanged: Qt.callLater(ask)
  onResultsChanged: if (searching) restoreSelection()
  onLinesChanged: if (searching) restoreSelection()
  function restoreSelection() {
    var place = Model.position(results, selected, index, first, lines)
    index = place.index
    first = place.first
    if (selected) selected = results[index] || null
    if (armed && (!selected || selected.kind !== "menu" || selected.key !== armed)) armed = ""
  }
  function resetSelection() { selected = null; index = 0; first = 0; armed = "" }
  function select(at) {
    if (index !== at) armed = ""
    index = at
    selected = searching ? results[at] : null
    if (searching) first = Math.max(0, at - lines + 1, Math.min(first, at))
  }
  function ask() {
    if (!active || tests.running) return
    var open = []
    matches.forEach(function(row) { if (row.kind === "menu") row.needs.concat(row.unless ? [row.unless] : []).forEach(function(test) { if (view.known[test] === undefined && open.indexOf(test) < 0) open.push(test) }) })
    if (!open.length) return
    tests.asked = open.slice(0, 24)
    tests.command = ["bash", "-c", "for test; do if (eval \"$test\") >/dev/null 2>&1; then echo 1; else echo 0; fi; done", "bash"].concat(tests.asked)
    tests.running = true
  }
  Process {
    id: tests
    property var asked: []
    stdout: StdioCollector {
      onStreamFinished: {
        var next = Object.assign({}, view.known), answers = text.trim().split("\n")
        tests.asked.forEach(function(test, at) { next[test] = answers[at] === "1" })
        view.known = next
      }
    }
    onExited: Qt.callLater(view.ask)
  }

  FileView { id: stock; path: Quickshell.env("OMARCHY_PATH") + "/default/omarchy/omarchy-menu.jsonc"; printErrors: false; onLoaded: view.index_() }
  FileView { id: mine; path: Quickshell.env("HOME") + "/.config/omarchy/extensions/omarchy-menu.jsonc"; printErrors: false; watchChanges: true; onFileChanged: reload(); onLoaded: view.index_() }
  function index_() {
    var more = {}
    ;["reboot", "shutdown", "suspend", "logout"].forEach(function(name) { more["system." + name] = strings.t("words." + name) })
    menu = Model.entries(stock.text(), mine.loaded ? mine.text() : "", more)
  }
  FileView {
    id: habits
    path: Quickshell.statePath("meridian-launches.json")
    printErrors: false
    atomicWrites: true
    onLoaded: { try { view.used = JSON.parse(text()) || {} } catch (error) { view.used = {} } }
  }
  Connections { target: Meridian.library; function onAppsChanged() { view.revision++ } }

  function shown() {
    field.text = ""; resetSelection(); known = {}
    if (Date.now() - looked > 300000) look.restart()
    field.forceActiveFocus()
  }
  // Omarchy hears of new apps by itself, and of their pictures when it is asked: a thousand
  // files, so not while this opens and not every time.
  property double looked: 0
  Timer { id: look; interval: 900; onTriggered: { view.looked = Date.now(); if (Meridian.library) Meridian.library.refreshIcons() } }
  function launch(id, name) {
    if (Prefs.launcherHistory) {
      used = Model.note(used, id, Date.now())
      habits.setText(JSON.stringify(used))
    }
    Meridian.library.launch(id, name)
  }
  function run(row) {
    if (!row) return
    if (row.kind === "menu" && Model.final(row.key) && armed !== row.key) { selected = row; armed = row.key; return }
    if (row.kind === "layout") { Prefs.change(row.values); Meridian.open("clock"); return }
    if (row.kind === "privacy") { Prefs.put("presentation", !Prefs.presentation); host.close(); return }
    if (row.kind === "timer") {
      if (row.key === "start") Focus.start(row.minutes)
      else if (row.key === "finish") Focus.finish()
      else if (row.key === "break") Focus.takeBreak()
      else Focus.toggle()
      host.close()
      return
    }
    if (row.kind === "look") { host.close(); Prefs.wear(row.values); return }
    if (row.kind === "panel") { Meridian.openAt.apply(Meridian, row.key.split("/")); return }
    if (row.kind === "web") { host.close(); Quickshell.execDetached(["xdg-open", web + encodeURIComponent(row.key)]); return }
    host.close()
    if (row.kind === "app") launch(row.key, row.title)
    else if (row.kind === "window") Apps.go(Apps.windowAt(row.key))
    else if (row.kind === "sum") Quickshell.execDetached(["wl-copy", "--", row.key])
    else Meridian.menu(row.key)
  }
  readonly property string web: ({ duckduckgo: "https://duckduckgo.com/?q=", google: "https://www.google.com/search?q=", brave: "https://search.brave.com/search?q=", kagi: "https://kagi.com/search?q=", startpage: "https://www.startpage.com/sp/search?query=" })[Prefs.webSearch]
  function enter() { if (searching) run(results[index]); else if (favourites[index]) { host.close(); launch(favourites[index].id, favourites[index].name) } }
  function move(dx, dy) {
    var last = (searching ? results.length : favourites.length) - 1
    var next = searching ? index + (dy || 0) : index + dx + dy * columns
    if (next >= 0 && next <= last) select(next)
    else if (searching && last >= 0 && Prefs.launcherWrap) select(next < 0 ? last : 0)
    armed = ""
  }

  // ---- the field
  Icon { id: glass; x: view.inset + Style.space(12); y: Style.space(23); size: Style.space(20); text: Icons.search; opacity: 0.55 }
  Label {
    anchors { left: field.left; leftMargin: Style.space(3); verticalCenter: glass.verticalCenter }
    text: view.strings.t("launcher.placeholder")
    visible: field.text === ""
    opacity: Meridian.faint
    font.pixelSize: Style.space(20)
  }
  TextInput {
    id: field
    anchors { left: glass.right; leftMargin: Style.space(14); right: parent.right; rightMargin: Style.space(24); verticalCenter: glass.verticalCenter }
    height: Style.space(40)
    verticalAlignment: TextInput.AlignVCenter
    clip: true
    color: view.ink
    selectionColor: Meridian.accent
    selectedTextColor: Meridian.accentInk
    font { family: Style.font.family; pixelSize: Style.space(20) }
    renderType: Text.NativeRendering
    maximumLength: 200
    focus: true
    onTextChanged: view.resetSelection()
    cursorDelegate: Rectangle { width: Style.space(2); radius: 1; color: Meridian.accent; visible: field.activeFocus }
    Keys.priority: Keys.BeforeItem
    Keys.onPressed: function(event) {
      var control = event.modifiers & Qt.ControlModifier, bare = !view.searching
      var move = event.key === Qt.Key_Down || (control && (event.key === Qt.Key_J || event.key === Qt.Key_N)) ? [0, 1] : event.key === Qt.Key_Up || (control && (event.key === Qt.Key_K || event.key === Qt.Key_P)) ? [0, -1]
        : event.key === Qt.Key_Tab ? (bare ? [1, 0] : [0, 1]) : event.key === Qt.Key_Backtab ? (bare ? [-1, 0] : [0, -1])
        : bare && event.key === Qt.Key_Right ? [1, 0] : bare && event.key === Qt.Key_Left ? [-1, 0] : null
      if (move) view.move(move[0], move[1])
      else if (control && event.key === Qt.Key_D && view.currentApp) view.pin(view.currentApp)
      else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) view.enter()
      else if (event.key === Qt.Key_Escape) { if (view.searching) field.text = ""; else view.host.close() }
      else return
      event.accepted = true
    }
  }
  Rectangle { y: Style.space(66); x: view.inset; width: parent.width - x * 2; height: 1; color: view.ink; opacity: 0.09 }

  Item {
    id: body
    y: Style.space(76)
    x: view.inset
    width: parent.width - x * 2

    // ---- opened most. Cells that change what they show, like the lines below.
    Grid {
      id: grid
      visible: !view.searching
      columns: view.columns
      Repeater {
        model: view.cells
        Item {
          id: cell
          required property int index
          readonly property var app: view.favourites[index] || null
          readonly property bool held: view.index === index
          visible: !!app
          width: Math.floor(body.width / view.columns)
          height: view.cellHeight
          Rectangle { anchors { fill: parent; margins: Style.space(3) } radius: Style.space(14); color: view.ink; opacity: cell.held ? 0.11 : 0 }
          AppIcon {
            id: face
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.max(0, Math.round((cell.height - size - Style.space(Prefs.launcherNames ? 22 : 0)) / 2))
            size: Math.max(1, Math.min(Style.space(Prefs.launcherIcon), cell.width - Style.space(12), cell.height - Style.space(Prefs.launcherNames ? 38 : 12)))
            icon: cell.app ? cell.app.icon : ""
            app: cell.app ? cell.app.id : ""
          }
          Label { visible: Prefs.launcherNames; anchors { top: face.bottom; topMargin: Style.space(8); horizontalCenter: parent.horizontalCenter } width: parent.width - Style.space(16); horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: cell.app ? cell.app.name : ""; font.pixelSize: Style.font.bodySmall; opacity: cell.held ? 1 : Math.max(0.75, Meridian.soft) }
          Icon { visible: !!cell.app && Prefs.launcherPins.indexOf(cell.app.id) >= 0; x: Style.space(9); y: Style.space(9); size: Style.space(12); text: Icons.star; color: Meridian.accent; plain: true }
          MouseArea {
            id: over
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onPositionChanged: if (Meridian.pointed(over)) view.select(cell.index)
            onClicked: function(event) { view.select(cell.index); if (event.button === Qt.RightButton) view.pin(cell.app.id); else view.enter() }
          }
        }
      }
    }

    // ---- found, in lines that are there already: typing builds nothing.
    Column {
      id: list
      visible: view.searching
      width: parent.width
      Repeater {
        model: view.lines
        Item {
          id: line
          required property int index
          readonly property int at: view.first + index
          readonly property var row: view.results[at] || null
          readonly property bool held: view.index === at
          readonly property bool armed: !!row && row.kind === "menu" && view.armed === row.key
          visible: !!row
          width: list.width
          height: view.rowHeight
          Rectangle { anchors.fill: parent; radius: Style.space(12); color: line.armed ? Commons.Color.urgent : view.ink; opacity: line.held ? (line.armed ? 0.22 : 0.11) : 0 }
          Rectangle { visible: line.held; x: Style.space(3); width: Style.space(3); height: Style.space(18); radius: width / 2; anchors.verticalCenter: parent.verticalCenter; color: Meridian.accent }
          AppIcon { visible: !!line.row && !!line.row.icon; x: Style.space(16); anchors.verticalCenter: parent.verticalCenter; size: Style.space(28); icon: line.row ? line.row.icon : ""; app: line.row && line.row.kind === "app" ? line.row.key : "" }
          Rectangle {
            visible: !!line.row && !line.row.icon
            x: Style.space(16); width: Style.space(28); height: width; radius: Style.space(9)
            anchors.verticalCenter: parent.verticalCenter
            color: Util.alpha(view.ink, 0.10)
            Icon { anchors.centerIn: parent; size: Style.space(15); text: !line.row ? "" : line.row.kind === "sum" ? Icons.calculator : line.row.kind === "web" ? Icons.web : line.row.glyph || Icons.open }
          }
          Label {
            id: name
            x: Style.space(56)
            width: Math.min(implicitWidth, parent.width - x - kind.width - Style.space(40))
            anchors.verticalCenter: parent.verticalCenter
            elide: Text.ElideRight
            text: !line.row ? "" : line.armed ? view.strings.t("launcher.again").arg(line.row.title) : line.row.kind === "web" ? view.strings.t("launcher.web.for").arg(line.row.title) : line.row.title
            font { pixelSize: Style.font.title; weight: Font.Medium; features: ({ tnum: 1 }) }
          }
          Label {
            anchors { left: name.right; leftMargin: Style.space(10); right: kind.left; rightMargin: Style.space(12); baseline: name.baseline }
            elide: Text.ElideRight
            text: Prefs.launcherDetails && line.row && !line.armed && line.row.note !== line.row.title ? line.row.note : ""
            opacity: Meridian.soft
          }
          Label {
            id: kind
            anchors { right: parent.right; rightMargin: Style.space(16); verticalCenter: parent.verticalCenter }
            text: !line.row ? "" : line.row.kind === "window" ? (line.row.space > 0 ? view.strings.t("launcher.window").arg((line.row.space - 1) % 10 + 1) : view.strings.t("launcher.window.away")) : view.strings.t("launcher." + line.row.kind)
            opacity: Meridian.faint
            font.pixelSize: Style.font.bodySmall
          }
          MouseArea {
            id: onLine
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onPositionChanged: if (Meridian.pointed(onLine) && view.index !== line.at) view.select(line.at)
            onClicked: function(event) {
              view.select(line.at)
              if (event.button === Qt.LeftButton) view.run(line.row)
              else if (line.row.kind === "app") view.pin(line.row.key)
            }
            onWheel: function(event) { if (event.angleDelta.y) view.move(0, event.angleDelta.y > 0 ? -1 : 1) }
          }
        }
      }
    }
    Label {
      visible: view.searching ? !view.results.length : !view.favourites.length
      height: Style.space(52)
      x: Style.space(16)
      verticalAlignment: Text.AlignVCenter
      width: parent.width - x * 2
      elide: Text.ElideRight
      text: view.searching ? view.strings.t("launcher.nothing").arg(view.query) : view.strings.t("launcher.empty")
      opacity: Meridian.soft
    }
  }

  Item {
    id: foot
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
    height: Style.space(36)
    Label {
      anchors { left: parent.left; leftMargin: view.inset + Style.space(12); right: hint.left; rightMargin: Style.space(8); verticalCenter: parent.verticalCenter }
      elide: Text.ElideRight
      text: view.currentApp ? view.strings.t(Prefs.launcherPins.indexOf(view.currentApp) >= 0 ? "launcher.unpin" : Prefs.launcherPins.length === 50 ? "launcher.full" : "launcher.pin")
        : view.results.length > view.lines ? view.strings.t("launcher.position").arg(Commons.I18n.formatNumber(view.index + 1)).arg(Commons.I18n.formatNumber(view.results.length)) : ""
      opacity: Meridian.soft
      font.pixelSize: Style.font.bodySmall
    }
    Label { id: hint; anchors { right: parent.right; rightMargin: view.inset + Style.space(12); verticalCenter: parent.verticalCenter } text: view.strings.t(!view.searching ? "launcher.hint" : view.choosingLook ? "launcher.hint.look" : view.results[view.index] && view.results[view.index].kind === "sum" ? "launcher.hint.sum" : "launcher.hint.found"); opacity: Meridian.faint; font.pixelSize: Style.font.bodySmall }
  }
}
