pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import "../model/Signs.js" as Signs

// The picture of every app: the one chosen for it, else the icon pack's, else the one that
// came with the app, else its logo, else what Omarchy has. Omarchy draws many of them anew
// in the colours of the theme; those are only used when that set was asked for.
// A pack is thousands of files. icons/pack.sh writes down once which there are, and that
// text is only searched, never taken apart: a name costs a few microseconds, once.
Singleton {
  id: root
  readonly property string pack: Prefs.iconPack === "omarchy" ? "" : Prefs.iconPack || "hicolor"
  readonly property string script: Meridian.path(Qt.resolvedUrl("../icons/pack.sh"))
  readonly property string folder: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/meridian/icons/"
  property string index: ""        // the pack's. "\n" first, so that every name stands between a line's start and a tab
  property string came: ""         // what came with the apps, when that is not the pack
  property var memo: ({})

  onPackChanged: { memo = {}; if (!pack) index = ""; check.restart() }
  FileView { id: file; path: root.pack ? root.folder + root.pack + ".txt" : ""; printErrors: false; onLoaded: { root.memo = {}; root.index = "\n" + text() } onLoadFailed: root.index = "" }
  FileView { id: others; path: root.pack && root.pack !== "hicolor" ? root.folder + "hicolor.txt" : ""; printErrors: false; onLoaded: { root.memo = {}; root.came = "\n" + text() } onLoadFailed: root.came = "" }
  // Kept up with the pack: looked at when the shell starts and whenever one is chosen.
  Timer { id: check; interval: 30; onTriggered: if (root.pack) root.refresh() }
  // An app that was just installed brings its picture.
  Connections { target: DesktopEntries.applications; function onValuesChanged() { check.interval = 3000; check.restart() } }
  function refresh() {
    maker.command = ["bash", "-c", 'for id in "${@:3}"; do bash "$1" index "$id" "$2$id.txt"; done', "pack", script, folder].concat(pack === "hicolor" ? [pack] : [pack, "hicolor"])
    maker.running = true
  }
  Process { id: maker; stdout: StdioCollector { onStreamFinished: if (text.trim()) { file.reload(); if (others.path) others.reload() } } }

  function find(text, name) {
    var at = text.indexOf("\n" + name + "\t")
    if (at < 0) return ""
    var fields = text.slice(at + 1, text.indexOf("\n", at + 1)).split("\t"), place = text.indexOf("\n@" + fields[1] + "\t")
    return place < 0 ? "" : text.slice(text.indexOf("\t", place) + 1, text.indexOf("\n", place + 1)) + fields[0] + "." + fields[2]
  }
  // The first of `names` in one of the two, as a path.
  function among(which, text, names) {
    if (text) for (var i = 0; i < names.length; i++) {
      var name = String(names[i] || "")
      if (which && name.charAt(0) === "/") return name
      var key = name.replace(/^.*\/|\.(svg|png|xpm)$/g, ""), at = which + key
      if (!key || which && /^omarchy-agent-/.test(key)) continue   // Omarchy's own drawings, in one hue
      if (memo[at] === undefined) memo[at] = find(text, key) || find(text, key.toLowerCase())
      if (memo[at]) return memo[at]
    }
    return ""
  }

  // Every answer given, until something it came from changes. Omarchy's own list is one of
  // those: asking it for one picture here is what makes this hear of that.
  readonly property var given: { pack; index; came; Prefs.appIcons; if (Meridian.library) Meridian.library.iconSource("application-x-executable"); return {} }
  // `names` in turn, for the app `id`. "" when there is none and `sure` was not asked for.
  function source(names, id, sure) {
    var list = Array.isArray(names) ? names : [names], key = list.join("\n") + "\t" + (id || "") + (sure ? "\t!" : ""), kept = given
    if (kept[key] === undefined) kept[key] = look(list, id, sure)
    return kept[key]
  }
  function look(list, id, sure) {
    var library = Meridian.library, own = id ? Prefs.appIcons[id] : ""
    if (own && own.charAt(0) === "/") return Util.fileUrl(own)
    if (own) list = [own].concat(list)
    if (pack) {
      var found = pack !== "hicolor" && among("", index, list) || among("own:", pack === "hicolor" ? index : came, list)
      if (found) return Util.fileUrl(found)
      // One without a picture in the usual place, but known here from terminals.
      for (var j = 0; j < list.length; j++) { var name = Signs.PROGRAMS[String(list[j]).toLowerCase().replace(/^omarchy-agent-|^.*\.|[-_](desktop|bin|app)$/g, "")]; if (name) return Qt.resolvedUrl("../signs/programs/" + name + ".svg") }
    }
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
