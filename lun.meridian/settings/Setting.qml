import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Icons.js" as Icons

// A setting: what it is on the left and the control for it on the right, or below where
// it needs the width. A small arrow after its name puts it back as it was at first.
Item {
  id: root
  property string title
  property string favoriteKey: ""
  property string note
  property bool wide: false
  property bool changed: false
  property bool lit: false             // pointed out, for one that was searched for
  signal reset()
  default property alias control: place.data
  width: parent ? parent.width : 0
  implicitHeight: wide ? head.height + place.height + Style.space(24) : Math.max(head.height + Style.space(20), place.height + Style.space(14))

  Rectangle { anchors { fill: parent; leftMargin: -Style.space(10); rightMargin: -Style.space(10) } radius: Style.space(11); color: Meridian.accent; opacity: root.lit ? 0.16 : 0; Behavior on opacity { NumberAnimation { duration: Look.time(260) } } }
  Column {
    id: head
    anchors { left: parent.left; right: root.wide ? parent.right : place.left; rightMargin: root.wide ? 0 : Style.space(14) }
    y: root.wide ? Style.space(9) : Math.round((parent.height - height) / 2)
    spacing: Style.space(2)
    Item {
      width: parent.width
      height: name.height
      Label { id: name; width: Math.min(implicitWidth, parent.width - Style.space(root.favoriteKey ? 49 : 24)); elide: Text.ElideRight; text: root.title; font.weight: Font.Medium }
      Item {
        visible: root.favoriteKey !== ""
        readonly property bool saved: visible && Prefs.starred.indexOf(root.favoriteKey) >= 0
        width: Style.space(22); height: width
        anchors { left: name.right; leftMargin: Style.space(root.changed ? 26 : 3); verticalCenter: name.verticalCenter }
        Icon { anchors.centerIn: parent; size: Style.space(12); text: Icons.star; color: parent.saved ? Meridian.accent : Commons.Color.popups.text; opacity: parent.saved || star.containsMouse ? 1 : 0.35 }
        MouseArea {
          id: star
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          hoverEnabled: true
          onClicked: Prefs.put("starred", parent.saved ? Prefs.starred.filter(function(key) { return key !== root.favoriteKey }) : Prefs.starred.concat([root.favoriteKey]))
        }
      }
      Press {
        id: back
        visible: root.changed
        anchors { left: name.right; leftMargin: Style.space(5); verticalCenter: name.verticalCenter }
        width: Style.space(20); height: width
        onPressed: root.reset()
        Rectangle { anchors.fill: parent; radius: width / 2; color: Commons.Color.popups.text; opacity: back.held ? 0.14 : 0 }
        Icon { anchors.centerIn: parent; size: Style.space(12); text: Icons.undo; color: Meridian.accent; opacity: back.held ? 1 : 0.8 }
      }
    }
    Label { width: parent.width; visible: root.note !== ""; text: root.note; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight; opacity: Meridian.soft; font.pixelSize: Style.font.bodySmall }
  }
  Item {
    id: place
    anchors { right: parent.right; left: root.wide ? parent.left : undefined }
    y: root.wide ? head.y + head.height + Style.space(8) : Math.round((parent.height - height) / 2)
    width: childrenRect.width
    height: childrenRect.height
  }
}
