import QtQuick
import Quickshell
import qs.Commons
import "../kit"
import "../state"
import "../model/Icons.js" as Icons
import "../model/Settings.js" as Model

Column {
  id: page
  required property var strings
  property bool adding: false
  readonly property var pins: Prefs.launcherPins
  spacing: Style.space(4)
  function place(name) { return name === "launcherPins" ? head : null }
  function move(at, by) { Prefs.put("launcherPins", Model.shift(pins, at, by)) }
  function drop(at) { Prefs.put("launcherPins", Model.drop(pins, at)) }

  Setting {
    id: head
    title: page.strings.t("set.launcherPins")
    note: page.strings.t(page.pins.length === 50 ? "launcher.full" : page.pins.length > Prefs.launcherColumns * Prefs.launcherRows ? "pins.overflow" : "set.launcherPins.note")
    Button_ { visible: page.pins.length < 50; text: page.strings.t(page.adding ? "pins.done" : "pins.add"); onPressed: page.adding = !page.adding }
  }
  Loader {
    active: page.adding && page.pins.length < 50
    visible: active
    width: parent.width
    sourceComponent: AppPicker {
      strings: page.strings
      onChosen: function(id) {
        if (page.pins.indexOf(id) < 0) Prefs.put("launcherPins", page.pins.concat([id]))
        page.adding = false
        Meridian.rest()
      }
    }
  }
  Repeater {
    model: ScriptModel { values: page.pins }
    Item {
      id: pin
      required property string modelData
      required property int index
      readonly property var entry: DesktopEntries.byId(modelData)
      width: page.width
      height: Style.space(35)
      AppIcon { anchors.verticalCenter: parent.verticalCenter; size: Style.space(25); icon: pin.entry ? pin.entry.icon : ""; app: pin.modelData }
      Label {
        anchors { left: parent.left; leftMargin: Style.space(40); verticalCenter: parent.verticalCenter; right: tools.left; rightMargin: Style.space(10) }
        elide: Text.ElideRight
        text: pin.entry ? pin.entry.name : pin.modelData
        opacity: pin.entry ? 1 : Meridian.soft
      }
      Row {
        id: tools
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: Style.space(6)
        Round { size: Style.space(30); icon: Icons.up; enabled: pin.index > 0; onPressed: page.move(pin.index, -1) }
        Round { size: Style.space(30); icon: Icons.drop; enabled: pin.index + 1 < page.pins.length; onPressed: page.move(pin.index, 1) }
        Round { size: Style.space(30); icon: Icons.close; iconSize: Style.space(12); onPressed: page.drop(pin.index) }
      }
    }
  }
}
