import QtQuick
import Quickshell
import qs.Commons
import qs.Ui as Ui
import "bar"
import "state"
import "model/Items.js" as Items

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
  readonly property var profile: Prefs.screenOptions.find(function(row) { return row.name === root.screenName }) || null
  readonly property bool suppressed: !!profile && profile.hide.split(" ").indexOf(part) >= 0
  readonly property real density: profile ? profile.density / 100 : 1
  function itemStyle(name, fallback) { var value = setting(name, null), entry = {}; entry[name] = value; return Items.styleValue(entry, name, fallback) }
  readonly property string treatment: String(itemStyle("treatment", Prefs.barItemTreatment))
  readonly property int itemPad: itemStyle("pad", Prefs.barItemPad)
  readonly property int itemRadius: itemStyle("radius", Prefs.barItemRadius)
  readonly property int itemFill: itemStyle("fill", Prefs.barItemFill)
  readonly property int itemOutline: itemStyle("outline", Prefs.barItemOutline)
  readonly property int itemIcon: itemStyle("icon", Prefs.barItemIcon)
  readonly property int itemGap: itemStyle("gap", Prefs.barItemGap)

  readonly property bool hasContent: !suppressed && loader.implicitWidth > 1 && loader.implicitHeight > 1
  readonly property int extraPad: !hasContent || treatment === "inherit" ? 0 : Style.space(itemPad * 2)
  implicitWidth: suppressed ? 0.01 : (loader.implicitWidth + (vertical ? 0 : extraPad)) * (vertical ? 1 : density)
  implicitHeight: suppressed ? 0.01 : (loader.implicitHeight + (vertical ? extraPad : 0)) * (vertical ? density : 1)

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }
  readonly property alias strings: strings

  Loader {
    id: loader
    active: !root.suppressed
    scale: Math.min(1, root.density)
    anchors.centerIn: parent
    sourceComponent: ({ mark: mark, spaces: spaces, title: title, clock: clock, pulse: pulse, status: status, song: song, focus: focus, daylight: daylight, countdown: countdown, own: own, divider: divider })[root.part] || null
  }
  Component { id: mark; Mark { host: root } }
  Component { id: spaces; Spaces { host: root } }
  Component { id: title; Title { host: root } }
  Component { id: clock; Clock { host: root } }
  Component { id: pulse; Pulse { host: root } }
  Component { id: status; Status { host: root } }
  Component { id: song; Song { host: root } }
  Component { id: focus; FocusWidget { host: root } }
  Component { id: daylight; Daylight { host: root } }
  Component { id: countdown; CountdownWidget { host: root } }
  Component { id: own; Own { host: root } }
  Component { id: divider; Divider { host: root } }

  Treatment { host: root; z: -1 }

  // The mark under a widget whose panel is open. The bar has one that fades in and out, for
  // which the whole bar is drawn anew a dozen times, so it is told of a stand-in, which has no
  // place in the bar, and the mark is there at once. The tray's drawer stays open for the real one.
  readonly property bool tucked: !!bar && !!bar.layoutConfig && (bar.layoutConfig.tray || []).some(function(entry) { return entry && entry.id === root.moduleName && entry.part === root.part })
  readonly property QtObject owner: tucked ? root : standIn
  QtObject {
    id: standIn
    readonly property bool opened: root.opened
    function close() { root.close() }
  }
  Rectangle {
    visible: root.opened && !root.tucked
    readonly property string edge: root.bar ? root.bar.position : "top"
    readonly property int inset: Style.space(2)
    readonly property int reach: Math.max(Style.space(10), Math.round((root.vertical ? root.height : root.width) * 0.55))
    width: root.vertical ? Style.space(2) : reach; height: root.vertical ? reach : Style.space(2); radius: Style.space(1)
    x: root.vertical ? edge === "left" ? root.width - width - inset : inset : Math.floor((root.width - width) / 2)
    y: root.vertical ? Math.floor((root.height - height) / 2) : edge === "top" ? root.height - height - inset : inset
    color: Meridian.accent
    opacity: 0.9
  }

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
