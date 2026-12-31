import QtQuick
import Quickshell
import qs.Commons
import qs.Ui as Ui
import "bar"
import "state"

// Meridian's places in the bar, chosen by "part" in shell.json. The bar itself
// is Omarchy's own, so its updates reach this desktop without a merge.
Ui.Panel {
  id: root
  moduleName: "lun.meridian"
  manageIpc: false

  property string part: setting("part", "")
  readonly property bool vertical: bar ? bar.vertical : false
  readonly property int barSize: bar ? bar.barSize : Style.bar.sizeHorizontal
  readonly property string screenName: QsWindow.window && QsWindow.window.screen ? QsWindow.window.screen.name : ""

  implicitWidth: loader.implicitWidth
  implicitHeight: loader.implicitHeight

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  readonly property alias strings: strings

  Loader {
    id: loader
    sourceComponent: ({ mark: mark, spaces: spaces, title: title, clock: clock, pulse: pulse, status: status, song: song, own: own, divider: divider })[root.part] || null
  }
  Component { id: mark; Mark { host: root } }
  Component { id: spaces; Spaces { host: root } }
  Component { id: title; Title { host: root } }
  Component { id: clock; Clock { host: root } }
  Component { id: pulse; Pulse { host: root } }
  Component { id: status; Status { host: root } }
  Component { id: song; Song { host: root } }
  Component { id: own; Own { host: root } }
  Component { id: divider; Divider { host: root } }

  // The parts that open something: the launcher, the day, the load, the controls.
  readonly property bool opens: ["mark", "clock", "pulse", "status"].indexOf(part) >= 0
  readonly property bool centered: part === "mark" && Prefs.launcherPlace !== "logo"
  readonly property bool loose: false
  function toggle() { opened ? close() : open() }
  function open() { if (opens) controller.show() }

  onOpenedChanged: opened ? Meridian.opened(root) : Meridian.closed(root)
  Component.onCompleted: { Meridian.enrol(root); Meridian.laid(root) }
  Component.onDestruction: Meridian.leave(root)
}
