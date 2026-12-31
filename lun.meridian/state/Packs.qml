pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import "../model/Signs.js" as Signs

// The picture of every app: the one chosen for it, else the icon pack's, else Omarchy's.
// Without a pack it is the one that came with the app: Omarchy draws many of them anew in
// the colours of the theme, which has to be asked for. A pack is thousands of files. icons/pack.sh writes down once which there are, and that
// text is only searched, never taken apart: a name costs a few microseconds, once.
Singleton {
  id: root
  readonly property string pack: Prefs.iconPack === "omarchy" ? "" : Prefs.iconPack || "hicolor"
  readonly property string script: Meridian.path(Qt.resolvedUrl("../icons/pack.sh"))
  readonly property string folder: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/meridian/icons/"
  property string index: ""        // "\n" first, so that every name stands between a line's start and a tab
  property var memo: ({})

  onPackChanged: { if (!pack) index = ""; check.restart() }
  FileView { id: file; path: root.pack ? root.folder + root.pack + ".txt" : ""; printErrors: false; onLoaded: { root.memo = {}; root.index = "\n" + text() } onLoadFailed: root.index = "" }
  // Kept up with the pack: looked at when the shell starts and whenever one is chosen.
  Timer { id: check; interval: 30; onTriggered: if (root.pack) root.refresh() }
  // An app that was just installed brings its picture.
  Connections { target: DesktopEntries.applications; function onValuesChanged() { check.interval = 3000; check.restart() } }
  function refresh() { maker.command = ["bash", script, "index", pack, folder + pack + ".txt"]; maker.running = true }
  Process { id: maker; stdout: StdioCollector { onStreamFinished: if (text.trim()) file.reload() } }

  function has(name) { return find(index, name) !== "" }
  function find(text, name) {
    var at = text.indexOf("\n" + name + "\t")
    if (at < 0) return ""
    var fields = text.slice(at + 1, text.indexOf("\n", at + 1)).split("\t"), place = text.indexOf("\n@" + fields[1] + "\t")
    return place < 0 ? "" : text.slice(text.indexOf("\t", place) + 1, text.indexOf("\n", place + 1)) + fields[0] + "." + fields[2]
  }
  function inPack(name) {
    var key = String(name || "").replace(/^.*\/|\.(svg|png|xpm)$/g, "")
    if (!key) return ""
    if (memo[key] === undefined) memo[key] = find(index, key) || find(index, key.toLowerCase())
    return memo[key]
  }

  // `names` in turn, for the app `id`. "" when there is none and `sure` was not asked for.
  function source(names, id, sure) {
    var library = Meridian.library, list = Array.isArray(names) ? names : [names], own = id ? Prefs.appIcons[id] : ""
    if (own && own.charAt(0) === "/") return Util.fileUrl(own)
    if (own) list = [own].concat(list)
    var drawn = pack === "hicolor" ? /^omarchy-agent-/ : /^$/   // Omarchy's own drawings, in one hue
    if (index) for (var i = 0; i < list.length; i++) {
      if (drawn.test(list[i])) continue
      if (pack === "hicolor" && String(list[i]).charAt(0) === "/") return Util.fileUrl(list[i])
      var found = inPack(list[i])
      if (found) return Util.fileUrl(found)
    }
    // An app without one in the usual place, but known here from terminals.
    if (pack === "hicolor") for (var j = 0; j < list.length; j++) { var name = Signs.PROGRAMS[String(list[j]).toLowerCase().replace(/^omarchy-agent-|^.*\.|[-_](desktop|bin|app)$/g, "")]; if (name) return Qt.resolvedUrl("../signs/programs/" + name + ".svg") }
    if (!library) return Quickshell.iconPath(list[0] || "", "application-x-executable")
    var source = library.iconSource(list)
    return source === blank && !sure ? "" : source
  }
  readonly property string blank: Meridian.library ? Meridian.library.iconSource("application-x-executable") : ""

  // A program in a terminal, by its own logo.
  function logo(program) { var name = Prefs.programLogos ? Signs.PROGRAMS[program] : ""; return name ? Qt.resolvedUrl("../signs/programs/" + name + ".svg") : "" }

  // ---- in every other app too, where Omarchy sets its own with each theme
  readonly property string everywhere: Prefs.packEverywhere && pack !== "hicolor" ? pack : ""
  property string told: ""
  onEverywhereChanged: tell.restart()
  Connections { target: Meridian; function onPaletteChanged() { if (root.everywhere) { root.told = ""; tell.restart() } } }
  Timer { id: tell; interval: 2500; onTriggered: { if (root.everywhere === root.told) return; Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "icon-theme", root.everywhere || "Adwaita"]); root.told = root.everywhere } }
}
