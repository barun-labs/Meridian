import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import "kit"
import "state"

// The pop-up for the volume, brightness and media keys and for short messages.
Lifted {
  id: pop
  readonly property int shade: Style.space(36)

  WlrLayershell.namespace: "meridian-osd"
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
  // In the middle it is anchored to nothing.
  readonly property string place: Prefs.popupPlace
  readonly property bool level: Osd.level >= 0
  readonly property bool upright: level && Prefs.popupStyle === "vertical"
  readonly property bool number: level && Prefs.popupStyle === "numeric"
  readonly property real grown: Prefs.popupHeight / 52
  readonly property int length: Math.min(Math.round(Style.space(Prefs.popupWidth) * grown),
    Math.max(50, (screen ? (upright ? screen.height : screen.width) : 800) - Style.space(230)))
  function margin(edge) {
    return place !== edge ? 0 : Style.space(Prefs.popupOffset) + (Meridian.edge === edge ? Style.space(Look.thickness) : 0) - shade
  }
  anchors { bottom: place === "bottom"; top: place === "top"; left: place === "left"; right: place === "right" }
  margins { top: margin("top"); bottom: margin("bottom"); left: margin("left"); right: margin("right") }
  implicitWidth: card.width + shade * 2
  implicitHeight: card.height + shade * 2 + Style.space(8)
  mask: Region {}
  // Where the card comes to rest: a region does not follow an item that slides.
  BackgroundEffect.blurRegion: Region { x: Math.round((pop.width - card.width) / 2); y: pop.shade; width: Osd.shown ? card.width : 0; height: Osd.shown && Prefs.frost ? card.height : 0; radius: card.radius }

  Connections {
    target: Osd
    function onShownChanged() {
      if (Osd.shown) pop.lift(pop.focused)
    }
  }

  Item {
    id: scene
    anchors.horizontalCenter: parent.horizontalCenter
    y: pop.shade + (1 - shown) * (pop.place === "bottom" ? 1 : pop.place === "top" ? -1 : 0) * Style.space(8)
    width: card.width; height: card.height
    opacity: Osd.shown ? 0.4 + 0.6 * shown : shown
    property real shown: Osd.shown ? 1 : 0
    Behavior on shown {
      NumberAnimation {
        duration: Look.time(Osd.shown ? 130 : 180)
        easing.type: Easing.OutCubic
        onRunningChanged: if (!running && !Osd.shown) pop.lit = false
      }
    }

    RectangularShadow { visible: Look.dusk > 0; anchors.fill: card; radius: card.radius; blur: Style.space(28); offset.y: Style.space(6); color: Qt.rgba(0, 0, 0, Math.min(0.9, (Meridian.light ? 0.18 : 0.40) * Look.dusk)) }
    Rectangle {
      id: card
      readonly property int pad: Math.round(Style.space(20) * pop.grown)
      height: pop.upright ? pop.length + Style.space(Prefs.popupFigure ? 104 : 70) : Style.space(Prefs.popupHeight)
      width: pop.upright ? Style.space(Math.max(62, Prefs.popupHeight)) :
        sign.width + pad * 2 + Style.space(12) + (pop.level ? (pop.number ? 0 : pop.length) + (Prefs.popupFigure || pop.number ? Style.space(42) : 0)
        : Math.min(measure.advanceWidth + 1, Style.space(400) * Math.max(1, pop.grown)))
      radius: Math.min(width / 2, height / 2, Meridian.radius * 1.5)
      color: Look.card
      border { width: 1; color: Look.rim }
      Rectangle {
        anchors { fill: parent; margins: 1 }
        radius: Math.max(0, card.radius - 1)
        gradient: Gradient {
          GradientStop { position: 0; color: Util.alpha(pop.lamp, Look.sunlight) }
          GradientStop { position: 1; color: Util.alpha(pop.lamp, 0) }
        }
      }
      Icon {
        id: sign
        x: pop.upright ? (parent.width - width) / 2 : card.pad
        y: pop.upright ? Style.space(12) : (parent.height - height) / 2
        width: size + Style.space(3)
        text: Osd.icon
        size: Math.min(Style.space(Prefs.popupIcon), Style.space(Prefs.popupHeight - 6))
        opacity: Osd.muted ? 0.55 : 1
      }
      Slider {
        visible: pop.level && !pop.number
        enabled: false
        style: pop.upright ? "flat" : Prefs.popupStyle
        track: Prefs.popupTrack
        rotation: pop.upright ? -90 : 0
        x: pop.upright ? (parent.width - width) / 2 : sign.x + sign.width + Style.space(8)
        y: pop.upright ? Style.space(48) + (width - height) / 2 : (parent.height - height) / 2
        width: pop.length
        value: Math.max(0, Osd.level)
        off: Osd.muted
      }
      Label {
        visible: pop.level && (Prefs.popupFigure || pop.number)
        x: pop.upright ? (parent.width - width) / 2 : parent.width - width - card.pad
        y: pop.upright ? parent.height - height - Style.space(12) : (parent.height - height) / 2
        text: Commons.I18n.formatNumber(Math.round(Osd.level * 100))
        opacity: Osd.muted ? 0.5 : 1
        font { pixelSize: Math.round(Style.font.title * Math.sqrt(pop.grown)); weight: Font.DemiBold; features: ({ tnum: 1 }) }
      }
      Label {
        id: message
        visible: Osd.level < 0
        anchors { left: sign.right; leftMargin: Style.space(12); right: parent.right; rightMargin: card.pad; verticalCenter: parent.verticalCenter }
        elide: Text.ElideRight
        text: Osd.text
        font { pixelSize: Math.round(Style.font.title * Math.sqrt(pop.grown)); weight: Font.Medium }
      }
      TextMetrics { id: measure; font: message.font; text: Osd.text }
    }
  }
}
