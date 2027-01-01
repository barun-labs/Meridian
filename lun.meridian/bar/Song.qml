import QtQuick
import QtQuick.Effects
import qs.Commons
import qs.Ui as Ui
import "../kit"
import "../state"
import "../model/Icons.js" as Icons

// What is playing. A click pauses it, a right click goes to the next one, a scroll turns
// the volume. Nothing is there while nothing plays or is paused.
Item {
  id: root
  required property var host
  readonly property var player: Controls.player
  readonly property bool there: !!player
  readonly property bool upright: host.vertical
  readonly property string title: Prefs.presentation ? host.strings.t("media.private") : player ? player.trackTitle || player.identity : ""
  readonly property string artist: !Prefs.presentation && player ? player.trackArtist || "" : ""
  implicitWidth: !there ? 0.01 : upright ? host.barSize : line.width
  implicitHeight: !there ? 0.01 : upright ? line.height : host.barSize
  visible: there

  Grid {
    id: line
    columns: root.upright ? 1 : 4
    component Key: Ui.WidgetButton {
      id: key
      property string sign
      signal go()
      visible: Prefs.songKeys && root.there
      bar: root.host.bar
      hasVisualContent: true
      labelVisible: false
      fixedWidth: !visible ? 0.01 : root.upright ? root.host.barSize : Look.icon + Look.pad(10)
      fixedHeight: root.upright ? Look.icon + Look.pad(10) : root.host.barSize
      onPressed: go()
      Icon { anchors.centerIn: parent; size: Math.round(Look.icon * 0.9); text: key.sign; color: key.foreground; scale: key.pressScale; opacity: key.tooltipHovered ? 1 : 0.85 }
    }
    Ui.WidgetButton {
      id: button
      property real wheel: 0
      readonly property bool playing: !!root.player && root.player.isPlaying
      readonly property int side: Look.sized(Prefs.appSize)
      readonly property real words: Math.min(Style.space(Prefs.songWidth), name.implicitWidth + (by.text ? by.implicitWidth + Look.pad(7) : 0))
      bar: root.host.bar
      hasVisualContent: true
      labelVisible: false
      fixedWidth: root.upright ? root.host.barSize : cover.width + Look.pad(8) + words + Look.pad(16)
      fixedHeight: root.upright ? side + Look.pad(12) : root.host.barSize
      tooltipText: Prefs.tooltips && (root.upright || words < name.implicitWidth + by.implicitWidth) ? [root.title, root.artist].filter(Boolean).join("\n") : ""
      onPressed: function(which) { if (!root.player) return; which === Qt.RightButton ? root.player.canGoNext && root.player.next() : which === Qt.MiddleButton ? root.player.canGoPrevious && root.player.previous() : root.player.canTogglePlaying && root.player.togglePlaying() }
      onWheelMoved: function(delta) { var turned = Util.wheelSteps(wheel, delta); wheel = turned.remainder; if (turned.steps) { Controls.setVolume(Controls.volume + turned.steps * Prefs.volumeStep / 100); Osd.open(JSON.stringify({ icon: "volume", value: Math.round(Controls.volume * 100) })) } }

      Item {
        id: cover
        x: root.upright ? Math.round((parent.width - width) / 2) : Look.pad(8)
        anchors.verticalCenter: parent.verticalCenter
        width: button.side; height: button.side
        scale: button.pressScale
        Rectangle { id: shape; anchors.fill: parent; radius: Look.sized(5); visible: false; layer.enabled: true }
        Ui.SizedImage { id: art; anchors.fill: parent; crop: true; cache: false; visible: !Prefs.presentation && Prefs.songCover && status === Image.Ready; url: !Prefs.presentation && Prefs.songCover && root.player ? root.player.trackArtUrl || "" : ""; opacity: button.playing ? 1 : 0.5; layer.enabled: visible; layer.effect: MultiEffect { maskEnabled: true; maskSource: shape; maskThresholdMin: 0.5; maskSpreadAtMin: 1 } }
        Icon { visible: !art.visible; anchors.centerIn: parent; size: Look.icon; text: button.playing ? Icons.music : Icons.pause; color: button.foreground }
      }
      Words { id: name; visible: !root.upright; anchors.verticalCenter: parent.verticalCenter; x: cover.x + cover.width + Look.pad(8); width: Math.min(implicitWidth, button.words); elide: Text.ElideRight; text: root.title; color: button.foreground; font.weight: Look.barStrong; opacity: button.playing ? 1 : Meridian.soft }
      Words { id: by; visible: !root.upright; anchors.verticalCenter: parent.verticalCenter; x: name.x + name.width + Look.pad(7); width: Math.max(0, name.x + button.words - x); elide: Text.ElideRight; text: root.artist; color: button.foreground; font.weight: Look.barFine; opacity: Meridian.soft }
    }
    Key { sign: Icons.previous; onGo: if (root.player.canGoPrevious) root.player.previous() }
    Key { sign: root.player && root.player.isPlaying ? Icons.pause : Icons.play; onGo: if (root.player.canTogglePlaying) root.player.togglePlaying() }
    Key { sign: Icons.next; onGo: if (root.player.canGoNext) root.player.next() }
  }
}
