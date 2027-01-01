pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import "../icons/State.js" as IconState
import "../model/Signs.js" as Signs

// The icon picture pipeline plus the verified icon-theme catalog. Package
// ownership is queried from pacman; theme labels and directory names never
// become package-removal targets.
Singleton {
  id: root
  readonly property string script: Meridian.path(Qt.resolvedUrl("../icons/pack.sh"))
  readonly property string folder: (Quickshell.env("XDG_CACHE_HOME") || Quickshell.env("HOME") + "/.cache") + "/meridian/icons/"
  readonly property string statePath: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/meridian/icon-theme.json"

  property var catalog: []
  property var owners: []
  property bool catalogReady: false
  property bool ownersReady: false
  property bool catalogAgain: false
  property bool ownersAgain: false
  property string catalogOutput: ""
  property string ownersOutput: ""
  property var removedThemes: []
  property var clearAfterRemoval: []
  property int generation: 0

  readonly property var available: catalog.map(function(pack) { return pack.id }).filter(function(id) { return removedThemes.indexOf(id) < 0 }).concat(["hicolor"])
  readonly property string pack: IconState.effectivePack(Prefs.iconPack, available)
  readonly property string everywhere: catalogReady ? IconState.everywhere(Prefs.packEverywhere, Prefs.iconPack, available) : ""
  property string index: ""
  property string came: ""
  property var memo: ({})

  function parseList(output) {
    return String(output || "").split("\n").filter(Boolean).map(function(line) {
      var fields = line.split("\t"), id = fields.shift()
      if (!id) return null
      return { id: id, name: String(fields.shift() || id).slice(0, 40), files: fields.filter(Boolean).slice(0, 5) }
    }).filter(Boolean)
  }
  function parseOwners(output) {
    return String(output || "").split("\n").filter(Boolean).map(function(line) {
      var fields = line.split("\t")
      if (fields.length !== 4 || !/^[a-z0-9][a-z0-9+_.-]*$/.test(fields[0])) return null
      return { package: fields[0], family: fields[1], name: fields[2], themes: fields[3].split(",").filter(function(id) { return /^[A-Za-z0-9._+-]+$/.test(id) }) }
    }).filter(function(owner) { return owner && owner.themes.length })
  }
  function refreshCatalog(themesOnly) {
    if (catalogProcess.running) catalogAgain = true
    else { catalogOutput = ""; catalogProcess.running = true }
    if (themesOnly) return
    if (ownersProcess.running) ownersAgain = true
    else { ownersOutput = ""; ownersProcess.running = true }
  }
  function replaceCatalog(output) {
    var next = parseList(output), changed = JSON.stringify(next) !== JSON.stringify(catalog)
    catalog = next
    catalogReady = true
    removedThemes = []
    if (changed) resetCaches()
    if (clearAfterRemoval.length) {
      var removed = clearAfterRemoval.slice()
      clearAfterRemoval = []
      if (removed.indexOf(Prefs.iconPack) >= 0 && !IconState.has(available, Prefs.iconPack)) Prefs.put("iconPack", "")
    }
    if (globalRecordLoaded) tell.restart()
  }
  function replaceOwners(output) { owners = parseOwners(output); ownersReady = true }
  function resetCaches() {
    memo = ({})
    index = ""
    came = ""
    generation++
    if (file.path) file.reload()
    if (others.path) others.reload()
    check.restart()
  }
  function invalidateAfterUninstall(themes) {
    var checked = Array.isArray(themes) ? themes.filter(function(id) { return /^[A-Za-z0-9._+-]+$/.test(id) }) : []
    removedThemes = checked
    clearAfterRemoval = checked
    resetCaches()
    refreshCatalog()
  }

  Process {
    id: catalogProcess
    command: ["bash", root.script, "list"]
    stdout: StdioCollector { onStreamFinished: root.catalogOutput = text }
    onExited: function(exitCode) {
      if (root.catalogAgain) { root.catalogAgain = false; root.catalogOutput = ""; catalogProcess.running = true }
      else root.replaceCatalog(root.catalogOutput)
    }
  }
  Process {
    id: ownersProcess
    command: ["bash", root.script, "owners"]
    stdout: StdioCollector { onStreamFinished: root.ownersOutput = text }
    onExited: function(exitCode) {
      if (root.ownersAgain) { root.ownersAgain = false; root.ownersOutput = ""; ownersProcess.running = true }
      else root.replaceOwners(root.ownersOutput)
    }
  }
  // The bar needs theme paths. Ask pacman about ownership only in the picker.
  Component.onCompleted: refreshCatalog(true)

  onPackChanged: resetCaches()
  FileView { id: file; path: root.pack ? root.folder + root.pack + ".txt" : ""; printErrors: false; onLoaded: { root.memo = ({}); root.index = "\n" + text() } onLoadFailed: root.index = "" }
  FileView { id: others; path: root.pack && root.pack !== "hicolor" ? root.folder + "hicolor.txt" : ""; printErrors: false; onLoaded: { root.memo = ({}); root.came = "\n" + text() } onLoadFailed: root.came = "" }
  Timer { id: check; interval: 30; onTriggered: if (root.pack) root.refresh() }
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
  function among(which, text, names) {
    if (text) for (var i = 0; i < names.length; i++) {
      var name = String(names[i] || "")
      if (which && name.charAt(0) === "/") return name
      var key = name.replace(/^.*\/|\.(svg|png|xpm)$/g, ""), at = which + key
      if (!key || which && /^omarchy-agent-/.test(key)) continue
      if (memo[at] === undefined) memo[at] = find(text, key) || find(text, key.toLowerCase())
      if (memo[at]) return memo[at]
    }
    return ""
  }
  readonly property var given: { pack; index; came; Prefs.appIcons; generation; if (Meridian.library) Meridian.library.iconSource("application-x-executable"); return {} }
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
      for (var j = 0; j < list.length; j++) { var name = Signs.PROGRAMS[String(list[j]).toLowerCase().replace(/^omarchy-agent-|^.*\.|[-_](desktop|bin|app)$/g, "")]; if (name) return Qt.resolvedUrl("../signs/programs/" + name + ".svg") }
    }
    if (!library) return Quickshell.iconPath(list[0] || "", "application-x-executable")
    var source = library.iconSource(list)
    return source === blank && !sure ? "" : source
  }
  readonly property string blank: Meridian.library ? Meridian.library.iconSource("application-x-executable") : ""
  function logo(program) { var name = Prefs.programLogos ? Signs.PROGRAMS[program] : ""; return name ? Qt.resolvedUrl("../signs/programs/" + name + ".svg") : "" }

  // Own the global setting only while the live value still matches our last
  // successful write. Persist the pre-Meridian value across shell restarts.
  property var globalRecord: null
  property bool globalRecordLoaded: false
  property bool stateDirectoryPrepared: false
  property int globalGeneration: 0
  property var globalWork: null
  property string globalOutput: ""
  FileView {
    id: globalFile
    path: root.statePath
    printErrors: false
    atomicWrites: true
    onLoaded: {
      try {
        var value = JSON.parse(text())
        root.globalRecord = value && typeof value.previous === "string" && typeof value.applied === "string" ? value : null
      } catch (_) { root.globalRecord = null }
      root.globalRecordLoaded = true
      tell.restart()
    }
    onLoadFailed: {
      root.globalRecord = null
      if (!root.stateDirectoryPrepared) prepareState.running = true
      else { root.globalRecordLoaded = true; tell.restart() }
    }
  }
  Process {
    id: prepareState
    command: ["bash", root.script, "prepare-state"]
    onExited: function(exitCode) {
      root.stateDirectoryPrepared = true
      if (exitCode === 0) globalFile.reload()
      else { root.globalRecordLoaded = true; tell.restart() }
    }
  }
  function recordGlobal(value) {
    globalRecord = value
    if (value) globalFile.setText(JSON.stringify(value) + "\n")
    else globalFile.setText("{}\n")
  }
  function startGlobalSync() {
    if (!globalRecordLoaded || !catalogReady || (!globalRecord && !everywhere)) return
    if (globalRead.running || globalWrite.running) { tell.restart(); return }
    globalWork = { generation: globalGeneration, target: everywhere }
    globalOutput = ""
    globalRead.running = true
  }
  function finishGlobalRead(code) {
    if (!globalWork) return
    if (code !== 0) { globalWork = null; return }
    var actual = globalOutput.trim().replace(/^'(.*)'$/, "$1")
    if (globalWork.generation !== globalGeneration || globalWork.target !== everywhere) { globalWork = null; tell.restart(); return }
    var plan = IconState.globalPlan(globalRecord, actual, globalWork.target)
    if (plan.action === "none") { if (JSON.stringify(globalRecord) !== JSON.stringify(plan.record)) recordGlobal(plan.record); globalWork = null; return }
    globalWork.record = plan.record
    globalWrite.command = ["gsettings", "set", "org.gnome.desktop.interface", "icon-theme", plan.value]
    globalWrite.running = true
  }
  function finishGlobalWrite(code) {
    if (!globalWork) return
    if (code === 0) recordGlobal(globalWork.record)
    globalWork = null
    if (code === 0 && everywhere !== (globalRecord ? globalRecord.applied : "")) tell.restart()
  }
  Process {
    id: globalRead
    command: ["gsettings", "get", "org.gnome.desktop.interface", "icon-theme"]
    stdout: StdioCollector { onStreamFinished: root.globalOutput = text }
    onExited: function(exitCode) { root.finishGlobalRead(exitCode) }
  }
  Process { id: globalWrite; onExited: function(exitCode) { root.finishGlobalWrite(exitCode) } }
  onEverywhereChanged: { globalGeneration++; tell.restart() }
  Connections {
    target: Meridian
    function onPaletteChanged() { if (root.everywhere) { root.globalGeneration++; tell.restart() } }
  }
  Timer { id: tell; interval: 1200; onTriggered: root.startGlobalSync() }
  onCatalogReadyChanged: if (catalogReady && globalRecordLoaded) tell.restart()
}
