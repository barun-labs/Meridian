import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../state"

// What a window or a program looks like, as Apps tells it: its icon, or a sign from
// the icon font for a program that has none.
Item {
  id: root
  property var app: null
  property real size: Style.space(17)
  property color ink: Commons.Color.popups.text
  readonly property string picture: Apps.picture(app)
  width: size
  height: size
  AppIcon { visible: root.picture !== ""; size: root.size; source: root.picture; ink: root.ink }
  Icon { visible: root.picture === "" && !!root.app; anchors.centerIn: parent; size: root.size * 0.9; text: root.app ? root.app.sign : ""; color: root.ink }
}
