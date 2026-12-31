import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Controls.js" as Model
import "../model/Icons.js" as Icons

// The control centre: what is turned on, off, up and down in a day, on one card.
// Wi-Fi, Bluetooth and sound open a page of their own; anything rarer is one step
// away in Omarchy's own panels.
Item {
  id: view
  required property var host
  required property bool active
  readonly property var strings: host.strings
  readonly property int inset: Style.space(18)
  property string page: ""   // "", "wifi", "bluetooth" or "sound"
  readonly property Item card: page === "wifi" ? wifi : page === "bluetooth" ? bluetooth : page === "sound" ? sound : main
  implicitWidth: Style.space(404)
  implicitHeight: card.implicitHeight + inset * 2

  function shown() { page = Meridian.page; Meridian.page = ""; Meridian.cursor = null; keys.forceActiveFocus() }
  function turn(to) { Meridian.cursor = null; page = to }
  Binding { target: Controls; property: "open"; value: view.active }
  Binding { target: Controls; property: "scanning"; value: view.active && view.page === "wifi" && Controls.wifiOn }

  // Omarchy's own panel, for what this card leaves out.
  function hand(target) { host.close(); Meridian.ask(target, "open", [], ["omarchy-shell", target, "open"]) }

  function batteryText() {
    var battery = Controls.battery, time = Model.duration(Controls.mains ? battery.timeToFull : battery.timeToEmpty)
    var span = !time ? "" : time[0] && time[1] ? strings.t("hoursMinutes").arg(time[0]).arg(time[1]) : time[0] ? strings.t("hours").arg(time[0]) : strings.t("minutes").arg(time[1])
    if (Controls.mains) return Controls.charge >= 0.99 ? strings.t("battery.full") : span ? strings.t("battery.until").arg(span) : strings.t("battery.mains")
    return span ? strings.t("battery.left").arg(span) : strings.t("battery.on")
  }

  component Heading: Item {
    id: heading
    property string title
    property bool switches: false
    property bool on: false
    signal flipped()
    width: parent.width
    height: Style.space(38)
    Round { id: back; size: Style.space(30); quiet: true; icon: Icons.left; iconSize: Style.space(13); anchors.verticalCenter: parent.verticalCenter; onPressed: view.turn("") }
    Label { anchors { left: back.right; leftMargin: Style.space(8); verticalCenter: parent.verticalCenter } text: heading.title; font { pixelSize: Style.font.heading; weight: Font.DemiBold } }
    Switch { visible: heading.switches; on: heading.on; anchors { right: parent.right; rightMargin: Style.space(8); verticalCenter: parent.verticalCenter } onPressed: heading.flipped() }
  }
  component Rows: ListView {
    property int most: 8
    width: parent.width
    height: Math.min(contentHeight, Style.space(38) * most)
    clip: true
    interactive: contentHeight > height
    boundsBehavior: Flickable.StopAtBounds
    cacheBuffer: Style.space(400)
  }
  component Small: Label { x: Style.space(12); opacity: Meridian.soft; font { pixelSize: Style.font.bodySmall; weight: Font.Medium } }

  Page {
    id: keys
    anchors { fill: parent; margins: view.inset }
    onLeave: view.page ? view.turn("") : view.host.close()
    onTabRequested: function(direction) { view.host.switchPanel(direction) }

    // ---- the first page
    Column {
      id: main
      visible: view.page === ""
      width: parent.width
      spacing: Style.space(12)

      Row {
        width: parent.width
        spacing: Style.space(10)
        Tile {
          width: (parent.width - parent.spacing) / 2
          on: Controls.wifiOn && !!Controls.radio
          icon: Controls.radio ? Controls.wifiIcon : Icons.ethernet
          // Not the network's name: this card may be on a shared screen.
          title: Controls.radio ? view.strings.t("wifiBand").arg(Controls.band).trim() : view.strings.t("cable")
          note: !Controls.radio ? view.strings.t(Controls.cable ? "wifi.connected" : "offline")
            : Controls.cable && !Controls.network ? view.strings.t("wifi.cable") : !Controls.wifiOn ? view.strings.t("off")
            : Controls.portal ? view.strings.t("wifi.portal") : Controls.network ? view.strings.t(["wifi.weak", "wifi.weak", "wifi.fair", "wifi.good", "wifi.strong"][Model.bars(Controls.strength)]) : view.strings.t("offline")
          onToggled: Controls.toggleWifi()
          onOpened: view.turn("wifi")
        }
        Tile {
          width: (parent.width - parent.spacing) / 2
          on: Controls.bluetoothOn
          icon: Controls.connected.length ? Icons.bluetoothOn : Controls.bluetoothOn ? Icons.bluetooth : Icons.bluetoothOff
          title: view.strings.t("bluetooth")
          note: !Controls.bluetoothOn ? view.strings.t("off") : Controls.connected.length === 1 ? Controls.connected[0].name
            : Controls.connected.length ? view.strings.tn("devices", Controls.connected.length).arg(Controls.connected.length) : view.strings.t("on")
          onToggled: Controls.toggleBluetooth()
          onOpened: view.turn("bluetooth")
        }
      }

      Row {
        width: parent.width
        Repeater {
          model: [
            { icon: Icons.bellOff, on: Controls.quiet, name: "quiet", act: Controls.toggleQuiet },
            { icon: Icons.moon, on: Controls.night, name: "night", act: Controls.toggleNight },
            { icon: Icons.coffee, on: Controls.awake, name: "awake", act: Controls.toggleAwake },
            { icon: Icons[Controls.profileName(Controls.profile)], on: Controls.profileName(Controls.profile) !== "balanced", name: "profile." + Controls.profileName(Controls.profile), act: Controls.cycleProfile }
          ]
          Item {
            required property var modelData
            width: main.width / 4
            height: Style.space(68)
            Round { id: knob; anchors.horizontalCenter: parent.horizontalCenter; y: Style.space(2); size: Style.space(42); icon: parent.modelData.icon; on: parent.modelData.on; iconSize: Style.space(18); onPressed: parent.modelData.act() }
            Label { anchors { top: knob.bottom; topMargin: Style.space(6); horizontalCenter: parent.horizontalCenter } text: view.strings.t(parent.modelData.name); opacity: parent.modelData.on ? 1 : Meridian.soft; font.pixelSize: Style.font.caption }
          }
        }
      }

      Item {
        width: parent.width
        height: levels.height + Style.space(14)
        Rectangle { anchors.fill: parent; radius: Style.space(16); color: Commons.Color.popups.text; opacity: 0.075 }
        Column {
          id: levels
          x: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          width: parent.width - Style.space(16)
          Item {
            width: parent.width
            height: Style.space(34)
            Level { width: parent.width - more.width; icon: Controls.volumeIcon; value: Controls.volume; off: Controls.muted; onMoved: function(value) { Controls.setVolume(value) } onMuted: Controls.toggleMute() }
            Press {
              id: more
              anchors.right: parent.right
              width: Style.space(20); height: parent.height
              onPressed: view.turn("sound")
              Icon { anchors.centerIn: parent; text: Icons.right; size: Style.space(11); opacity: more.held ? 1 : 0.45 }
            }
          }
          Level { width: parent.width - Style.space(20); visible: Controls.hasInput; icon: Controls.inputMuted ? Icons.microphoneOff : Icons.microphone; value: Controls.inputVolume; off: Controls.inputMuted; onMoved: function(value) { Controls.setInput(value) } onMuted: Controls.toggleInputMute() }
          Level { width: parent.width - Style.space(20); visible: Controls.brightness >= 0; mutes: false; icon: Icons.sun; value: Controls.brightness; onMoved: function(value) { Controls.setBrightness(value) } }
        }
      }

      Media { width: parent.width; visible: !!Controls.player; active: view.active && view.page === "" }

      Item {
        width: parent.width
        height: Style.space(32)
        Row {
          visible: Controls.hasBattery
          x: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          spacing: Style.space(7)
          Icon { text: Controls.batteryIcon; size: Style.space(17); color: Controls.low ? Commons.Color.urgent : Commons.Color.popups.text; anchors.verticalCenter: parent.verticalCenter }
          Label { text: view.strings.t("percent").arg(Commons.I18n.formatNumber(Math.round(Controls.charge * 100))); font { weight: Font.DemiBold; features: ({ tnum: 1 }) } }
          Label { text: Controls.hasBattery ? view.batteryText() : ""; opacity: Meridian.soft }
        }
        Row {
          anchors.right: parent.right
          spacing: Style.space(6)
          Round { size: Style.space(32); icon: Icons.cog; onPressed: Meridian.openAt("settings") }
          Round { size: Style.space(32); icon: Icons.lock; iconSize: Style.space(15); onPressed: { view.host.close(); Quickshell.execDetached(["omarchy-system-lock"]) } }
          Round { size: Style.space(32); icon: Icons.power; onPressed: { view.host.close(); Meridian.menu("system") } }
        }
      }
    }

    // ---- networks in range
    Column {
      id: wifi
      visible: view.page === "wifi"
      width: parent.width
      spacing: Style.space(4)
      Heading { title: view.strings.t("wifi"); switches: true; on: Controls.wifiOn; onFlipped: Controls.toggleWifi() }
      Rows {
        model: ScriptModel { values: wifi.visible ? Controls.networks : []; objectProp: "name" }
        delegate: Network {
          required property int index
          width: ListView.view.width
          strings: view.strings
          onAskingChanged: if (asking) ListView.view.positionViewAtIndex(index, ListView.Contain)
          onLogin: view.hand("omarchy.network")
          onDone: keys.forceActiveFocus()
        }
      }
      Small { visible: !Controls.networks.length; height: Style.space(38); verticalAlignment: Text.AlignVCenter; text: view.strings.t(Controls.wifiOn ? "wifi.searching" : "wifi.isOff") }
      Line { width: parent.width; faint: true; icon: Icons.cog; title: view.strings.t("wifi.more"); onPressed: view.hand("omarchy.network") }
    }

    // ---- paired devices
    Column {
      id: bluetooth
      visible: view.page === "bluetooth"
      width: parent.width
      spacing: Style.space(4)
      Heading { title: view.strings.t("bluetooth"); switches: true; on: Controls.bluetoothOn; onFlipped: Controls.toggleBluetooth() }
      Rows {
        model: ScriptModel { values: bluetooth.visible ? Controls.devices : []; objectProp: "address" }
        delegate: Line {
          required property var modelData
          width: ListView.view.width
          icon: modelData.icon
          title: modelData.name
          on: modelData.connected
          note: modelData.busy ? view.strings.t("connecting") : modelData.battery >= 0 ? view.strings.t("percent").arg(Commons.I18n.formatNumber(Math.round(modelData.battery * 100))) : ""
          onPressed: Controls.pair(modelData)
        }
      }
      Small { visible: !Controls.devices.length; height: Style.space(38); verticalAlignment: Text.AlignVCenter; text: view.strings.t(Controls.bluetoothOn ? "bluetooth.none" : "bluetooth.isOff") }
      Line { width: parent.width; faint: true; icon: Icons.cog; title: view.strings.t("bluetooth.more"); onPressed: view.hand("omarchy.bluetooth") }
    }

    // ---- where sound comes out and goes in
    Column {
      id: sound
      visible: view.page === "sound"
      width: parent.width
      spacing: Style.space(4)
      Heading { title: view.strings.t("sound") }
      Small { text: view.strings.t("sound.out") }
      Rows {
        most: 5
        model: ScriptModel { values: sound.visible ? Controls.outputs : []; objectProp: "id" }
        delegate: Line { required property var modelData; width: ListView.view.width; icon: modelData.icon; title: modelData.name; on: modelData.on; onPressed: Controls.choose(modelData, true) }
      }
      Small { text: view.strings.t("sound.in"); topPadding: Style.space(6); visible: Controls.inputs.length > 0 }
      Rows {
        most: 4
        model: ScriptModel { values: sound.visible ? Controls.inputs : []; objectProp: "id" }
        delegate: Line { required property var modelData; width: ListView.view.width; icon: modelData.icon; title: modelData.name; on: modelData.on; onPressed: Controls.choose(modelData, false) }
      }
      Line { width: parent.width; faint: true; icon: Icons.cog; title: view.strings.t("sound.more"); onPressed: view.hand("omarchy.audio") }
    }
  }
}
