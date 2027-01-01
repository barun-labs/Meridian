import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"

// A slider with what it is in front, and its value behind.
Item {
  id: root
  property string icon
  property alias value: slider.value
  property alias off: slider.off
  property bool mutes: true
  signal moved(real value)
  signal muted()
  height: Style.space(Prefs.levelHeight)

  Round { id: sign; visible: root.mutes; anchors.verticalCenter: parent.verticalCenter; size: Style.space(30); icon: root.icon; quiet: true; onPressed: root.muted() }
  Icon { visible: !root.mutes; anchors.centerIn: sign; text: root.icon; size: sign.iconSize }
  Slider {
    id: slider
    style: Prefs.levelStyle
    track: Prefs.levelTrack
    anchors { left: sign.right; leftMargin: Style.space(4); right: figure.left; rightMargin: Style.space(6); verticalCenter: parent.verticalCenter }
    onMoved: function(value) { root.moved(value) }
    onMuted: if (root.mutes) root.muted()
  }
  Label {
    id: figure
    anchors { right: parent.right; rightMargin: Style.space(6); verticalCenter: parent.verticalCenter }
    width: Style.space(30)
    horizontalAlignment: Text.AlignRight
    text: Commons.I18n.formatNumber(Math.round(slider.shown * 100))
    opacity: root.off ? 0.4 : 0.8
    font { weight: Font.DemiBold; features: ({ tnum: 1 }) }
  }
}
