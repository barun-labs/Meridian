import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui as Ui
import "../kit"
import "../state"
import "../model/Icons.js" as Icons
import "../model/Load.js" as Amounts
import "../model/Settings.js" as Model

// Wi-Fi, Bluetooth while something is connected, sound and the battery, or whichever
// were chosen, as one thing to press: it opens the control centre. Scroll turns the
// volume, a right click mutes it.
Ui.WidgetButton {
  id: button
  required property var host
  readonly property var strings: host.strings
  property real wheel: 0
  readonly property var chosen: Prefs.status ? Prefs.status.split(" ") : []

  bar: host.bar
  hasVisualContent: true
  labelVisible: false
  fixedWidth: host.vertical ? host.barSize : signs.width + Look.pad(20)
  fixedHeight: host.vertical ? signs.height + Look.pad(16) : host.barSize
  tooltipText: {
    if (host.opened || !Prefs.tooltips) return ""
    var parts = [Controls.cable && !Controls.network ? strings.t("cable") : Controls.network ? strings.t("wifiBand").arg(Controls.band).trim() : strings.t("offline")]
    Controls.connected.forEach(function(device) { parts.push(device.name + (device.battery >= 0 ? " " + strings.t("percent").arg(Commons.I18n.formatNumber(Math.round(device.battery * 100))) : "")) })
    parts.push(Controls.muted ? strings.t("muted") : strings.t("volumeAt").arg(Commons.I18n.formatNumber(Math.round(Controls.volume * 100))))
    return parts.join("\n")
  }
  onPressed: function(which) { which === Qt.RightButton ? Controls.toggleMute() : host.toggle() }
  onWheelMoved: function(delta) {
    var turned = Util.wheelSteps(wheel, delta), step = Prefs.volumeStep / 100
    wheel = turned.remainder
    if (!turned.steps) return
    Controls.setVolume(Math.round((Controls.volume + turned.steps * step) / step) * step)
    Osd.open(JSON.stringify({ icon: "volume", value: Math.round(Controls.volume * 100) }))
  }
  Binding { target: Load; property: "watched"; value: true; when: Model.has(Prefs.status, "speed"); restoreMode: Binding.RestoreBindingOrValue }
  Binding { target: Controls; property: "told"; value: true; when: /quiet|night|awake/.test(Prefs.status); restoreMode: Binding.RestoreBindingOrValue }

  function short(bytes) { var size = Amounts.size(bytes); return Commons.I18n.formatNumber(size[0], size[0] < 10 && size[1] ? 1 : 0) + size[2].charAt(0) }
  function percent(share) { return Commons.I18n.formatNumber(Math.round(share * 100)) }
  // Each sign: what it is now, whether it is there at all, how strong, and its figure.
  function sign(name) {
    switch (name) {
    case "link": return [Controls.linkIcon, true, Controls.network || Controls.cable ? 1 : 0.5, ""]
    case "speed": return [Load.rate.up > Load.rate.down ? Icons.arrowUp : Icons.arrowDown, true, 0.8, short(Math.max(Load.rate.up, Load.rate.down))]
    case "bluetooth": return [Icons.bluetoothOn, Controls.connected.length > 0, 1, ""]
    case "microphone": return [Controls.inputMuted ? Icons.microphoneOff : Icons.microphone, Controls.hasInput, Controls.inputMuted ? 0.5 : 1, ""]
    case "volume": return [Controls.volumeIcon, true, Controls.muted ? 0.5 : 1, percent(Controls.volume)]
    case "brightness": return [Icons.sun, Controls.brightness >= 0, 1, percent(Math.max(0, Controls.brightness))]
    case "profile": return [Icons[Controls.profileName(Controls.profile)], true, 1, ""]
    case "quiet": return [Icons.bellOff, Controls.quiet, 1, ""]
    case "night": return [Icons.moon, Controls.night, 1, ""]
    case "awake": return [Icons.coffee, Controls.awake, 1, ""]
    default: return [Controls.batteryIcon, Controls.hasBattery, 1, percent(Controls.charge)]
    }
  }

  Grid {
    id: signs
    anchors.centerIn: parent
    columns: button.host.vertical ? 1 : 20
    columnSpacing: Look.pad(11)
    rowSpacing: Look.pad(10)
    verticalItemAlignment: Grid.AlignVCenter
    horizontalItemAlignment: Grid.AlignHCenter
    Repeater {
      model: button.chosen
      Row {
        id: mark
        required property string modelData
        readonly property var is: button.sign(modelData)
        readonly property color ink: modelData === "battery" && Controls.low ? button.activeColor : button.foreground
        visible: is[1]
        spacing: Look.pad(3)
        Icon { anchors.verticalCenter: parent.verticalCenter; size: button.host.treatment === "inherit" ? (mark.modelData === "bluetooth" ? Math.round(Look.icon * 0.87) : Look.icon) : Look.sized(button.host.itemIcon); text: mark.is[0]; color: mark.ink; opacity: mark.is[2]; scale: button.pressScale }
        Words {
          visible: !button.host.vertical && mark.is[3] !== "" && (mark.modelData === "speed" || Model.has(Prefs.figures, mark.modelData))
          anchors.verticalCenter: parent.verticalCenter
          text: mark.is[3]
          color: mark.ink
          font { pixelSize: Look.barSmall; weight: Look.barStrong }
        }
      }
    }
    // With everything off or away there is still something to press.
    Icon { visible: !button.chosen.some(function(name) { return button.sign(name)[1] }); size: Look.icon; text: Icons.tune; color: button.foreground; scale: button.pressScale }
  }
}
