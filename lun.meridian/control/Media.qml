import QtQuick
import QtQuick.Effects
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "../kit"
import "../state"
import "../model/Icons.js" as Icons

// What is playing, with its cover, and how far along it is.
Item {
  id: root
  readonly property var player: Controls.player
  readonly property bool playing: !!player && player.isPlaying
  property bool active: false
  property real position: 0
  onPlayerChanged: position = active && player && player.positionSupported ? player.position : 0
  readonly property real length: player && player.lengthSupported ? player.length : 0
  implicitHeight: Style.space(Math.max(72, Prefs.mediaArt + 22))

  // The players do not say when they move on, so they are asked, while it is seen.
  Timer { interval: 1000; repeat: true; triggeredOnStart: true; running: root.active && !!root.player; onTriggered: root.position = root.player.positionSupported ? root.player.position : 0 }

  Rectangle { anchors.fill: parent; radius: Style.space(16); color: Commons.Color.popups.text; opacity: 0.075 }
  Rectangle {
    id: cover
    x: Style.space(11); anchors.verticalCenter: parent.verticalCenter
    width: Math.min(Style.space(Prefs.mediaArt), Math.max(0, root.width - Style.space(230))); height: width; visible: width > 0 && !Prefs.presentation
    radius: Style.space(10)
    color: Util.alpha(Commons.Color.popups.text, 0.12)
    Icon { anchors.centerIn: parent; text: Icons.music; size: Style.space(22); opacity: 0.5; visible: art.status !== Image.Ready }
    Rectangle { id: shape; anchors.fill: parent; radius: parent.radius; visible: false; layer.enabled: true }
    Ui.SizedImage {
      id: art
      anchors.fill: parent
      crop: true
      cache: false
      visible: status === Image.Ready
      // Looked up only while it is seen, and kept for the next time.
      Binding on url { when: root.active; value: !Prefs.presentation && root.player && root.player.trackArtUrl || ""; restoreMode: Binding.RestoreNone }
      layer.enabled: visible
      layer.effect: MultiEffect { maskEnabled: true; maskSource: shape; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
    }
  }
  Column {
    anchors { left: cover.right; leftMargin: Style.space(12); right: keys.left; rightMargin: Style.space(8); verticalCenter: parent.verticalCenter }
    spacing: Style.space(2)
    Label { width: parent.width; elide: Text.ElideRight; text: Prefs.presentation ? (Meridian.words ? Meridian.words.t("media.private") : "") : root.player ? root.player.trackTitle || root.player.identity : ""; font.weight: Font.DemiBold }
    Press {
      id: source
      width: parent.width
      height: performer.implicitHeight
      enabled: Controls.players.length > 1 && !Prefs.presentation
      buttons: Qt.LeftButton | Qt.RightButton
      onPressed: function(button) { if (button === Qt.RightButton) Controls.selectedPlayer = null; else Controls.nextPlayer() }
      Label {
        id: performer
        width: parent.width
        elide: Text.ElideRight
        text: !Prefs.presentation && root.player ? source.enabled ? "⇄  " + root.player.identity : root.player.trackArtist || root.player.trackAlbum || root.player.identity : ""
        color: source.enabled ? Meridian.accent : Commons.Color.popups.text
        opacity: source.held ? 1 : Meridian.soft
        font.pixelSize: Style.font.bodySmall
      }
    }
    Item { width: 1; height: Style.space(4) }
    Rectangle {
      visible: root.length > 0
      width: parent.width; height: Style.space(3); radius: height / 2
      color: Util.alpha(Commons.Color.popups.text, 0.14)
      MouseArea {
        anchors { fill: parent; topMargin: -Style.space(6); bottomMargin: -Style.space(6) }
        enabled: !!root.player && root.player.canSeek && root.length > 0
        cursorShape: Qt.PointingHandCursor
        onClicked: function(event) {
          root.position = root.length * Util.clamp(event.x / width, 0, 1)
          root.player.position = root.position
        }
      }
      Rectangle { width: Math.max(height, parent.width * Math.min(1, root.position / Math.max(1, root.length))); height: parent.height; radius: height / 2; color: Meridian.accent }
    }
  }
  Row {
    id: keys
    anchors { right: parent.right; rightMargin: Style.space(10); verticalCenter: parent.verticalCenter }
    spacing: Style.space(2)
    Round { anchors.verticalCenter: parent.verticalCenter; size: Style.space(30); quiet: true; icon: Icons.previous; enabled: !!root.player && root.player.canGoPrevious; onPressed: root.player.previous() }
    Round { anchors.verticalCenter: parent.verticalCenter; size: Style.space(38); icon: root.playing ? Icons.pause : Icons.play; iconSize: Style.space(18); enabled: !!root.player && root.player.canTogglePlaying; onPressed: root.player.togglePlaying() }
    Round { anchors.verticalCenter: parent.verticalCenter; size: Style.space(30); quiet: true; icon: Icons.next; enabled: !!root.player && root.player.canGoNext; onPressed: root.player.next() }
  }
}
