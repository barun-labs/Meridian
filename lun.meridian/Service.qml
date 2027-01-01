import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons
import "state"
import "model/Layouts.js" as Layouts

// Meridian's always-on half: the sky line on every screen, the look it lends to
// Omarchy's own surfaces, and the keys. Everything here is gone when it is off.
Scope {
  id: root
  property var shell: null

  Skin {}
  // Only the transition changes the Day layout. A manual choice survives until
  // the following boundary. Delay the switch while the editor is in use.
  property string period: ""
  property string pending: ""
  function checkDay() {
    var next = Layouts.period(Prefs.daySwitch, Meridian.minute, Meridian.sunTimes, Prefs.dayMorning, Prefs.dayEvening)
    if (!next || !period) pending = ""
    else if (period !== next) pending = next
    period = next
    if (pending && (!Meridian.current || Meridian.current.part !== "settings")) {
      var preset = Layouts.stock(pending === "light" ? Prefs.dayLightLayout : Prefs.dayDarkLayout)
      pending = ""
      Prefs.change(preset)
    }
  }
  Component.onCompleted: Qt.callLater(checkDay)
  Connections {
    target: Meridian
    function onMinuteChanged() { Qt.callLater(root.checkDay) }
    function onCurrentChanged() { if (root.pending) Qt.callLater(root.checkDay) }
  }
  Connections {
    target: Prefs
    function onDaySwitchChanged() { root.period = ""; Qt.callLater(root.checkDay) }
    function onDayMorningChanged() { root.period = ""; Qt.callLater(root.checkDay) }
    function onDayEveningChanged() { root.period = ""; Qt.callLater(root.checkDay) }
  }
  // Omarchy's own app list, search and way of starting things.
  Binding { target: Meridian; property: "library"; value: root.shell ? root.shell.appLibrary : null }
  Binding { target: Meridian; property: "edge"; value: root.shell && root.shell.bar && root.shell.bar.position || "top" }

  Variants {
    model: Quickshell.screens
    SkyLine {
      required property var modelData
      screen: modelData
      bar: root.shell ? root.shell.bar : null
    }
  }

  Stage { bar: root.shell ? root.shell.bar : null }
  Popup {}

  // The settings have no widget. A panel whose widget was taken off the bar still opens
  // by its key, in the middle.
  Instantiator {
    model: ["mark", "clock", "pulse", "status", "settings"]
    Item {
      id: spare
      required property string modelData
      readonly property string part: modelData
      readonly property bool loose: true
      readonly property bool centered: true
      readonly property var bar: null
      readonly property string screenName: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
      property bool opened: false
      function open() { opened = true }
      function close() { opened = false }
      function toggle() { opened = !opened }
      onOpenedChanged: opened ? Meridian.opened(spare) : Meridian.closed(spare)
      Component.onCompleted: Meridian.enrol(spare)
      Component.onDestruction: Meridian.leave(spare)
    }
  }

  // Hyprland calls these straight into the shell, so a key starts no process.
  component Key: GlobalShortcut { appid: "meridian" }
  Key { name: "day"; description: "Meridian: the day"; onPressed: Meridian.toggle("clock") }
  Key { name: "load"; description: "Meridian: load"; onPressed: Meridian.toggle("pulse") }
  Key { name: "controls"; description: "Meridian: control centre"; onPressed: Meridian.toggle("status") }
  Key { name: "launcher"; description: "Meridian: launcher"; onPressed: Meridian.toggle("mark") }
  Key { name: "settings"; description: "Meridian: settings"; onPressed: Meridian.toggle("settings") }

  // For scripts, and for keys bound before the shortcuts existed. (A property on
  // one of these would be a signal to Quickshell, so the part goes by the target.)
  readonly property var doors: ({ "meridian": "clock", "meridian.pulse": "pulse", "meridian.controls": "status", "meridian.launcher": "mark", "meridian.settings": "settings" })
  component Door: ShellIpc {
    function toggle(): void { Meridian.toggle(root.doors[target]) }
    function open(): void { Meridian.open(root.doors[target]) }
    function close(): void { Meridian.close(root.doors[target]) }
    // A page of it, or one thing on that: `omarchy-shell meridian.settings page icons`, `… page bar/barSize`.
    function page(name: string): void { var way = name.split("/"); Meridian.openAt(root.doors[target], way[0], way[1]) }
  }
  Door { target: "meridian" }
  Door { target: "meridian.pulse" }
  Door { target: "meridian.controls" }
  Door { target: "meridian.launcher" }
  Door { target: "meridian.settings" }
  // Only known looks can be applied. The same selection of parts and undo
  // history are used from settings, the launcher and personal shortcuts.
  ShellIpc {
    target: "meridian.looks"
    function list(): string { return JSON.stringify(Prefs.catalogue.map(function(look) { return look.id })) }
    function apply(name: string): string {
      var look = Prefs.catalogue.find(function(row) { return row.id === name })
      if (!look) return "unknown look"
      Prefs.wear(look.values)
      return "ok"
    }
  }
  ShellIpc {
    target: "meridian.layouts"
    function list(): string { return JSON.stringify(Layouts.catalogue(Prefs.layouts, Meridian.words).map(function(row) { return row.id })) }
    function apply(id: string): string {
      var row = Layouts.catalogue(Prefs.layouts, Meridian.words).find(function(row) { return row.id === id })
      if (!row) return "unknown layout"
      Prefs.change(row.values)
      return "ok"
    }
  }
  ShellIpc {
    target: "meridian.focus"
    function state(): string { return JSON.stringify({ active: Focus.active, running: Focus.running, remaining: Focus.remaining, rest: Focus.isBreak }) }
    function start(minutes: int): string {
      if (Focus.active || minutes < 1 || minutes > 120) return "busy or invalid duration"
      Focus.start(minutes)
      return "ok"
    }
    function pause(): void { Focus.pause() }
    function resume(): void { Focus.resume() }
    function finish(): void { Focus.finish() }
  }
  // Omarchy's own name for the pop-up, which its scripts call.
  ShellIpc {
    target: "osd"
    function show(payload: string): string { return Osd.open(payload) ? "ok" : "invalid payload: " + payload }
    function close(): string { Osd.close(); return "ok" }
    function state(): string { return Osd.shown ? "open" : "closed" }
    function ping(): string { return "ok" }
  }
}
