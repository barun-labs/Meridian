pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../model/Settings.js" as Model

// What was chosen in the settings panel. It lives in ~/.config/omarchy/meridian.json,
// apart from the bar's own shell.json: writing that one stops the bar for a moment.
// A change is on the screen at once and in the file a moment later; a change made to
// the file by hand is on the screen as soon as it is saved.
Singleton {
  id: root
  readonly property string path: Quickshell.env("HOME") + "/.config/omarchy/meridian.json"

  property var values: Model.clean({})
  readonly property string typeface: values.typeface
  readonly property int textSize: values.textSize
  readonly property string logo: values.logo
  readonly property string logoLetters: values.logoLetters
  readonly property string logoPicture: values.logoPicture
  readonly property string logoColor: values.logoColor
  readonly property string workspaces: values.workspaces
  readonly property int workspacesShown: values.workspacesShown
  readonly property bool minimized: values.minimized
  readonly property string windowTitle: values.windowTitle
  readonly property bool windowIcon: values.windowIcon
  readonly property bool date: values.date
  // Whether anything in the bar tells what the windows are.
  readonly property bool windowsShown: workspaces === "apps" || windowTitle !== "off" || windowIcon
  // By its text, so that changing anything else does not count as a change of these.
  readonly property string cityText: JSON.stringify(values.cities)
  readonly property var cities: JSON.parse(cityText)

  function put(name, value) {
    var next = Object.assign({}, values)
    next[name] = value
    values = Model.clean(next)
    save.restart()
  }

  property string written: ""
  function take() {
    var raw = Model.read(file.text())
    if (raw) values = Model.clean(raw)
    else console.warn("Meridian: " + path + " is not valid JSON, keeping what is in use")
  }
  FileView {
    id: file
    path: root.path
    blockLoading: true
    printErrors: false
    atomicWrites: true
    watchChanges: true
    onFileChanged: reload()
    // What is about to be saved is newer than what was just read.
    onLoaded: if (!save.running && text() !== root.written) root.take()
  }
  Timer {
    id: save
    interval: 350
    onTriggered: { root.written = JSON.stringify(Model.chosen(root.values), null, 2) + "\n"; file.setText(root.written) }
  }
  Component.onCompleted: if (file.text()) take()
  Component.onDestruction: if (save.running) { save.stop(); save.triggered() }
}
