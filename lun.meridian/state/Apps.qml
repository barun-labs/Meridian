pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "../model/Apps.js" as Model
import "../model/Icons.js" as Icons
import "../model/Title.js" as Title

// What each window is, for the bar, the launcher and the load panel alike. The one
// thing a window does not tell, which program runs in a terminal, is read from /proc
// inside the shell: three small files a terminal, no process.
Singleton {
  id: root
  readonly property var library: Meridian.library

  // ---- what is installed. Told apart by text, since the list is told as changed
  // whenever any of its files was looked at.
  readonly property var shelf: Model.book(DesktopEntries.applications.values)

  // Every answer is kept until the list changes, and the same windows get the same one: so what
  // shows an app has nothing to do when it hears of a window that is still what it was.
  readonly property var kinds: { shelf; return {} }
  readonly property var answers: { shelf; return { all: {}, many: 0 } }
  function kind(id) {
    var all = kinds
    if (!all[id]) { var entry = DesktopEntries.heuristicLookup(id); all[id] = { entry: entry, terminal: Model.terminal(id, entry) } }
    return all[id]
  }
  function who(window) {
    var wayland = window ? window.wayland : null
    if (!wayland) return null
    var id = wayland.appId, own = kind(id), program = programs[window.address], blind = program === undefined
    // Only a terminal nobody can look into is judged by its title, which changes all the time.
    var title = blind && own.terminal ? window.title : "", key = id + "\n" + (blind ? "?" : program) + "\n" + title, kept = answers
    if (kept.all[key]) return kept.all[key]
    if (++kept.many > 400) { kept.all = {}; kept.many = 1 }
    return kept.all[key] = Model.who(id, own.entry, blind ? null : program, title, shelf)
  }
  // The app a process is, by its name, or by its command line where that says too little.
  property var lines: ({})
  function called(entry, terminal) {
    var name = entry.name
    if (Model.vague(name)) {
      var key = entry.pid + " " + name
      if (lines[key] === undefined) lines[key] = Model.program(read("/proc/" + entry.pid + "/cmdline")) || name
      name = lines[key]
    }
    var app = Model.called(name, shelf)
    if (terminal) app.other = terminal.icons
    else if (!app.sign) app.sign = Icons.cog
    return app
  }
  function shell(name) { return Model.shell(name) }
  // The windows with their processes. Those without one yet are asked for.
  function windows() {
    var list = Hyprland.toplevels.values.filter(function(window) { return !!window && !!window.wayland })
    if (list.some(function(window) { return !(window.lastIpcObject || {}).pid })) Hyprland.refreshToplevels()
    return list.map(function(window) {
      return { pid: (window.lastIpcObject || {}).pid || 0, address: window.address, app: who(window), terminal: kind(window.wayland.appId).terminal }
    })
  }

  // The first of an app's pictures there is. "" when there is none: then its sign.
  function picture(app) {
    if (!app) return ""
    return Packs.source(app.icons, app.id) || (app.inside ? Packs.logo(app.inside) : "") || (app.sign ? "" : Packs.source(app.other && app.other.length ? app.other : app.icons, app.id, true))
  }

  // The window in use. On an empty workspace there is none, where Quickshell goes on
  // naming the last one.
  property bool none: false
  readonly property var active: none ? null : Hyprland.activeToplevel || first
  // Until the focus moves for the first time Quickshell knows of none: then the one Hyprland
  // had last, if that is on screen.
  property var first: null
  function start() { first = Hyprland.activeToplevel ? null : Hyprland.toplevels.values.find(function(window) { return !!window && (window.lastIpcObject || {}).focusHistoryID === 0 && !!window.workspace && window.workspace === Hyprland.focusedWorkspace }) || null }
  readonly property var places: { var found = {}; Hyprland.toplevels.values.forEach(function(window) { if (window) found[window.address] = window }); return found }
  function windowAt(address) { return address ? places[address] || null : null }

  // Brings a window to the front, from wherever it is.
  function go(window) {
    if (!window) return
    var target = "window = \"address:0x" + String(window.address).replace(/^0x/, "") + "\""
    var space = window.workspace, monitor = Hyprland.focusedMonitor, here = monitor && monitor.activeWorkspace ? monitor.activeWorkspace.id : 0
    // A minimized one comes back to where the user is, as from Omarchy's dock.
    if (space && space.name === "special:minimized" && here > 0) Hyprland.dispatch("hl.dsp.window.move({ workspace = \"" + here + "\", " + target + " })")
    Hyprland.dispatch("hl.dsp.focus({ " + target + " })")
  }

  // ---- the program in front in each terminal, by the window's address. A terminal
  // that serves several windows from one process cannot be told apart: no entry.
  property var programs: ({})
  property var inner: ({})      // terminal process -> the shell in it, where that took a search
  FileView { id: file; blockAllReads: true; preload: false; printErrors: false }
  function read(path) { file.path = path; file.reload(); return file.text() || "" }

  function inside(pid) {
    var kids = read("/proc/" + pid + "/task/" + pid + "/children").trim().split(" ").filter(Boolean)
    if (!kids.length && inner[pid] === undefined) { search(pid); return undefined }
    if (!kids.length) kids = inner[pid]
    if (kids.length !== 1) return undefined
    var stat = read("/proc/" + kids[0] + "/stat"), front = Number(stat.slice(stat.lastIndexOf(")") + 2).split(" ")[5])
    return front > 0 ? Model.program(read("/proc/" + front + "/cmdline")) : undefined
  }

  property int asked: 0
  function survey() {
    var next = {}, blind = false, count = {}
    if (first || !Hyprland.activeToplevel) start()
    var terminals = Hyprland.toplevels.values.filter(function(window) { return !!window && !!window.wayland && kind(window.wayland.appId).terminal })
    function pid(window) { return (window.lastIpcObject || {}).pid || 0 }
    terminals.forEach(function(window) { count[pid(window)] = (count[pid(window)] || 0) + 1 })
    terminals.forEach(function(window) {
      if (!pid(window)) { blind = true; return }
      var name = count[pid(window)] === 1 ? inside(pid(window)) : undefined
      if (name !== undefined) next[window.address] = name
    })
    if (JSON.stringify(next) !== JSON.stringify(programs)) programs = next
    // A new window comes without its process. Hyprland is asked for it, over its socket.
    if (blind && asked < 5) { asked++; Hyprland.refreshToplevels(); again.restart() }
    else asked = 0
  }
  Timer { id: soon; interval: 300; onTriggered: root.survey() }
  Timer { id: again; interval: 60; onTriggered: root.survey() }
  // On a busy machine a program is seconds behind its window, and may say nothing.
  Timer { id: later; property int left: 0; interval: 1500; repeat: true; running: left > 0; onTriggered: { left--; root.survey() } }
  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event.name === "activewindowv2") root.none = !/[0-9a-f]/i.test(event.data)
      if (event.name === "openwindow") { again.restart(); if (!soon.running) soon.start(); later.left = 3 }
      else if ((event.name === "windowtitlev2" || event.name === "activewindowv2" || event.name === "closewindow") && !soon.running) soon.start()
    }
  }
  // A program that starts or ends without a word about it is noticed in the terminal in use.
  readonly property bool typing: !!active && !!active.wayland && kind(active.wayland.appId).terminal
  Timer { interval: 3000; repeat: true; running: root.typing && (Prefs.workspaces === "apps" || Prefs.windowTitle !== "off" || Prefs.windowIcon); onTriggered: root.survey() }
  Component.onCompleted: { Hyprland.refreshToplevels(); again.restart() }

  function search(pid) {
    if (finder.running) return
    finder.pid = pid
    finder.command = ["bash", "-c", "cat /proc/\"$1\"/task/*/children 2>/dev/null", "bash", String(pid)]
    finder.running = true
  }
  Process {
    id: finder
    property int pid: 0
    stdout: StdioCollector {
      onStreamFinished: {
        var next = Object.assign({}, root.inner), kids = text.trim().split(/\s+/).filter(Boolean)
        next[finder.pid] = kids
        root.inner = next
        again.restart()
      }
    }
  }

  // At work, by the spinner a program turns in its title.
  function busy(window) { return !!window && programs[window.address] !== "" && Title.busy(window.title) }
}
