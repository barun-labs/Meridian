import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../state"

// A round button with one icon: filled when it is on.
Press {
  id: root
  property string icon
  property bool on: false
  property bool quiet: false   // no ground of its own until it is held
  property real size: Style.space(36)
  property real iconSize: Style.space(16)
  implicitWidth: size
  implicitHeight: size

  Rectangle {
    anchors.fill: parent
    radius: height / 2
    color: root.on ? Meridian.accent : Commons.Color.popups.text
    opacity: root.on ? (root.held ? 0.88 : 1) : root.down ? 0.20 : root.held ? 0.15 : root.quiet ? 0 : 0.08
  }
  Icon {
    anchors.centerIn: parent
    text: root.icon
    size: root.iconSize
    plain: root.on
    color: root.on ? Meridian.accentInk : Commons.Color.popups.text
    scale: root.down ? 0.9 : 1
    opacity: root.enabled ? 1 : 0.35
  }
}
