import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "../kit"
import "../state"
import "../model/Icons.js" as Icons

// Wi-Fi, Bluetooth while something is connected, sound and the battery, as one
// thing to press: it opens the control centre. Scroll turns the volume, a right
// click mutes it.
Ui.WidgetButton {
  id: button
  required property var host
  readonly property var strings: host.strings
  property real wheel: 0

  bar: host.bar
  hasVisualContent: true
  labelVisible: false
  fixedWidth: host.vertical ? host.barSize : signs.width + Style.space(20)
  fixedHeight: host.vertical ? signs.height + Style.space(16) : host.barSize
  tooltipText: {
    if (host.opened) return ""
    var parts = [Controls.cable && !Controls.network ? strings.t("cable") : Controls.network ? strings.t("wifiBand").arg(Controls.band).trim() : strings.t("offline")]
    Controls.connected.forEach(function(device) { parts.push(device.name + (device.battery >= 0 ? " " + strings.t("percent").arg(Commons.I18n.formatNumber(Math.round(device.battery * 100))) : "")) })
    parts.push(Controls.muted ? strings.t("muted") : strings.t("volumeAt").arg(Commons.I18n.formatNumber(Math.round(Controls.volume * 100))))
    return parts.join("\n")
  }
  onPressed: function(which) { which === Qt.RightButton ? Controls.toggleMute() : host.toggle() }
  onWheelMoved: function(delta) {
    var turned = Util.wheelSteps(wheel, delta)
    wheel = turned.remainder
    if (!turned.steps) return
    Controls.setVolume(Math.round((Controls.volume + turned.steps * 0.05) * 20) / 20)
    Osd.open(JSON.stringify({ icon: "volume", value: Math.round(Controls.volume * 100) }))
  }

  component Sign: Icon { size: Style.space(15); color: button.foreground; scale: button.pressScale }
  Grid {
    id: signs
    anchors.centerIn: parent
    columns: button.host.vertical ? 1 : 5
    columnSpacing: Style.space(11)
    rowSpacing: Style.space(10)
    verticalItemAlignment: Grid.AlignVCenter
    horizontalItemAlignment: Grid.AlignHCenter
    Sign { text: Controls.linkIcon; opacity: Controls.network || Controls.cable ? 1 : 0.5 }
    Sign { visible: Controls.connected.length > 0; text: Icons.bluetoothOn; size: Style.space(13) }
    Sign { text: Controls.volumeIcon; opacity: Controls.muted ? 0.5 : 1 }
    Row {
      visible: Controls.hasBattery
      spacing: Style.space(3)
      Sign { text: Controls.batteryIcon; color: Controls.low ? button.activeColor : button.foreground; anchors.verticalCenter: parent.verticalCenter }
      Text {
        visible: !button.host.vertical
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: Commons.I18n.formatNumber(Math.round(Controls.charge * 100))
        color: Controls.low ? button.activeColor : button.foreground
        font { family: Style.font.family; pixelSize: Style.font.bodySmall; weight: Font.DemiBold; features: ({ tnum: 1 }) }
        renderType: Text.NativeRendering
      }
    }
  }
}
