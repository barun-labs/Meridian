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
  anchors.bottom: true
  margins.bottom: Style.space(67) - shade
  implicitWidth: Style.space(480) + shade * 2
  implicitHeight: card.height + shade * 2 + Style.space(8)
  mask: Region {}
  // Where the card comes to rest: a region does not follow an item that slides.
  BackgroundEffect.blurRegion: Region { x: Math.round((pop.width - card.width) / 2); y: pop.shade; width: Osd.shown ? card.width : 0; height: Osd.shown ? card.height : 0; radius: card.radius }

  Connections {
    target: Osd
    function onShownChanged() {
      if (Osd.shown) pop.lift(pop.focused)
    }
  }

  Item {
    id: scene
    anchors.horizontalCenter: parent.horizontalCenter
    y: pop.shade + (1 - shown) * Style.space(8)
    width: card.width; height: card.height
    opacity: Osd.shown ? 0.4 + 0.6 * shown : shown
    property real shown: Osd.shown ? 1 : 0
    Behavior on shown {
      NumberAnimation {
        duration: Style.duration(Osd.shown ? 130 : 180)
        easing.type: Easing.OutCubic
        onRunningChanged: if (!running && !Osd.shown) pop.lit = false
      }
    }

    RectangularShadow { anchors.fill: card; radius: card.radius; blur: Style.space(28); offset.y: Style.space(6); color: Qt.rgba(0, 0, 0, Meridian.light ? 0.18 : 0.40) }
    Rectangle {
      id: card
      readonly property int pad: Style.space(20)
      height: Style.space(52)
      width: sign.width + pad * 2 + Style.space(12) + (Osd.level >= 0 ? Style.space(226) : Math.min(measure.advanceWidth + 1, Style.space(400)))
      radius: height / 2
      color: Commons.Color.popups.background
      border { width: 1; color: Commons.Color.popups.border }
      Rectangle {
        anchors { fill: parent; margins: 1 }
        radius: card.radius - 1
        gradient: Gradient {
          GradientStop { position: 0; color: Util.alpha(pop.lamp, Meridian.light ? 0.16 : 0.13) }
          GradientStop { position: 1; color: Util.alpha(pop.lamp, 0) }
        }
      }
      Icon { id: sign; x: card.pad; anchors.verticalCenter: parent.verticalCenter; width: Style.space(22); text: Osd.icon; size: Style.space(19); opacity: Osd.muted ? 0.55 : 1 }
      Slider {
        visible: Osd.level >= 0
        enabled: false
        anchors { left: sign.right; leftMargin: Style.space(8); verticalCenter: parent.verticalCenter }
        width: Style.space(186)
        value: Math.max(0, Osd.level)
        off: Osd.muted
      }
      Label {
        visible: Osd.level >= 0
        anchors { right: parent.right; rightMargin: card.pad; verticalCenter: parent.verticalCenter }
        text: Commons.I18n.formatNumber(Math.round(Osd.level * 100))
        opacity: Osd.muted ? 0.5 : 1
        font { pixelSize: Style.font.title; weight: Font.DemiBold; features: ({ tnum: 1 }) }
      }
      Label {
        id: message
        visible: Osd.level < 0
        anchors { left: sign.right; leftMargin: Style.space(12); right: parent.right; rightMargin: card.pad; verticalCenter: parent.verticalCenter }
        elide: Text.ElideRight
        text: Osd.text
        font { pixelSize: Style.font.title; weight: Font.Medium }
      }
      TextMetrics { id: measure; font: message.font; text: Osd.text }
    }
  }
}
