import QtQuick
import Quickshell
import "../state"

// An app's icon, decoded once at the size it is drawn.
Image {
  property var icon   // a name, or several to try in turn
  property real size: 24
  width: size
  height: size
  sourceSize: Qt.size(size * Screen.devicePixelRatio, size * Screen.devicePixelRatio)
  source: Meridian.library ? Meridian.library.iconSource(icon) : Quickshell.iconPath(icon, "application-x-executable")
  fillMode: Image.PreserveAspectFit
  asynchronous: true
  smooth: true
}
