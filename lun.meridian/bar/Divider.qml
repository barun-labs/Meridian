import QtQuick
import qs.Commons
import "../state"

// A thin line between two things in the bar.
Item {
  id: root
  required property var host
  implicitWidth: host.vertical ? host.barSize : Look.pad(13)
  implicitHeight: host.vertical ? Look.pad(11) : host.barSize
  Rectangle { anchors.centerIn: parent; width: root.host.vertical ? Look.icon : 1; height: root.host.vertical ? 1 : Look.icon; color: root.host.bar ? root.host.bar.barForeground : "white"; opacity: 0.25 }
}
