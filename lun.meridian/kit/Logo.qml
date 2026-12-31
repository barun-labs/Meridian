import QtQuick
import QtQuick.Effects
import qs.Commons
import "../state"

// The mark at the start of the bar, as chosen in the settings: the sun as it stands
// over this place, a sign, some letters, or a picture.
Item {
  id: root
  property string kind: Prefs.logo
  property string letters: Prefs.logoLetters
  property string file: Prefs.logoPicture
  property string tone: Prefs.logoColor
  property color ink: "white"
  property real size: Style.space(17)
  readonly property color drawn: tone === "accent" ? Meridian.accent : tone === "light" ? Meridian.lamp : ink
  readonly property var signs: ({ omarchy: ["\ue900", "omarchy"], arch: ["\uf303", ""], hyprland: ["\uf359", ""], sign: [Prefs.logoSign, ""] })
  // A picture that cannot be shown, or letters not yet typed, leave the sun.
  readonly property string shown: kind === "picture" && (!file || picture.status === Image.Error) || kind === "letters" && !letters.trim() ? "sun" : kind
  implicitWidth: shown === "letters" ? Math.ceil(word.implicitWidth) : shown === "picture" ? picture.width : size
  implicitHeight: size

  Item {
    visible: root.shown === "sun"
    anchors.centerIn: parent
    width: root.size
    height: Math.round(root.size * 0.94)
    readonly property int stroke: Math.max(1, Math.round(root.size * 0.12))
    Item {
      width: parent.width
      height: parent.height - parent.stroke * 1.5
      clip: true
      Rectangle {
        // On the horizon at sunrise and sunset, clear of it at noon.
        readonly property real rise: Util.clamp(0.52 + 0.62 * Math.abs(Meridian.height), 0.52, 1)
        width: Math.round(root.size * 0.64); height: width; radius: width / 2
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - Math.round(height * rise)
        color: root.tone === "accent" ? Meridian.accent : Meridian.lamp
      }
    }
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: parent.stroke; radius: height / 2; color: root.ink; opacity: 0.85 }
  }

  Icon {
    visible: !!root.signs[root.shown]
    anchors.centerIn: parent
    size: root.size
    text: visible ? root.signs[root.shown][0] : ""
    fontFamily: visible && root.signs[root.shown][1] || Style.font.resolvedFamily
    color: root.drawn
    plain: true
    set: "Material"
  }

  Label {
    id: word
    visible: root.shown === "letters"
    anchors.centerIn: parent
    text: root.letters.trim()
    color: root.drawn
    font { pixelSize: Math.round(root.size * 0.94); weight: Font.Bold }
  }

  Image {
    id: picture
    readonly property bool wide: implicitWidth > implicitHeight * 1.2
    visible: root.shown === "picture" && root.tone === "own"
    anchors.centerIn: parent
    height: root.size
    width: status === Image.Ready && implicitHeight > 0 ? Math.min(root.size * 3, Math.round(root.size * implicitWidth / implicitHeight)) : root.size
    source: root.kind === "picture" && root.file ? Util.fileUrl(root.file) : ""
    sourceSize.height: root.size * Screen.devicePixelRatio
    fillMode: Image.PreserveAspectFit
    asynchronous: true
  }
  // In one colour: made white, then that.
  MultiEffect {
    visible: root.shown === "picture" && root.tone !== "own" && picture.status === Image.Ready
    source: picture
    anchors.fill: picture
    brightness: 1
    colorization: 1
    colorizationColor: root.drawn
  }
}
