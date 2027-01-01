import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Controls.js" as Model
import "../model/Icons.js" as Icons
import "../model/Settings.js" as Choices

// The control centre: what is turned on, off, up and down in a day, on one card.
// Wi-Fi, Bluetooth and sound open a page of their own; anything rarer is one step
// away in Omarchy's own panels.
Item {
  id: view
  required property var host
  required property bool active
  readonly property var strings: host.strings
  readonly property int inset: Style.space(Prefs.controlInset)
  property string page: ""   // "", "wifi", "bluetooth" or "sound"
  readonly property Item card: page === "wifi" ? wifi : page === "bluetooth" ? bluetooth : page === "sound" ? sound : main
  implicitWidth: Style.space(Prefs.controlWidth)
  implicitHeight: card.implicitHeight + inset * 2

  function shown() { scroll.contentY = 0; page = Meridian.page; Meridian.page = ""; Meridian.cursor = null; keys.forceActiveFocus() }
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

  // The parts of the first page, in the order chosen.
  readonly property var parts: ({ tiles: tiles, switches: switches, levels: levelled, song: song, foot: foot })
  // The round switches: a sign, whether it is on, what it is called and what it does.
  function step(command) { host.close(); Quickshell.execDetached(["bash", "-c", "sleep 0.15; " + command]) }
  readonly property var knobs: ({
    quiet: [Icons.bellOff, Controls.quiet, "quiet", Controls.toggleQuiet],
    night: [Icons.moon, Controls.night, "night", Controls.toggleNight],
    awake: [Icons.coffee, Controls.awake, "awake", Controls.toggleAwake],
    profile: [Icons[Controls.profileName(Controls.profile)], Controls.profileName(Controls.profile) !== "balanced", "profile." + Controls.profileName(Controls.profile), Controls.cycleProfile],
    microphone: [Controls.inputMuted ? Icons.microphoneOff : Icons.microphone, Controls.inputMuted, "knob.microphone", Controls.toggleInputMute],
    background: [Icons.picture, false, "knob.background", function() { Quickshell.execDetached(["omarchy-theme-bg-next"]) }],
    screenshot: [Icons.photo, false, "knob.screenshot", function() { view.step("omarchy-capture-screenshot") }],
    record: [Icons.record, false, "knob.record", function() { view.step("omarchy-capture-screenrecording --status && omarchy-capture-screenrecording --stop-recording || omarchy-capture-screenrecording") }],
    words: [Icons.words, false, "knob.words", function() { view.step("omarchy-capture-text") }],
    dropper: [Icons.dropper, false, "knob.dropper", function() { view.step("hyprpicker -a") }],
    clipboard: [Icons.clipboard, false, "knob.clipboard", function() { view.step("omarchy-menu-clipboard") }],
    emoji: [Icons.emoji, false, "knob.emoji", function() { view.step("omarchy-menu-emoji") }],
    lock: [Icons.lock, false, "act.lock", function() { view.step("omarchy-system-lock") }],
    sleep: [Icons.sleep, false, "knob.sleep", function() { view.step("systemctl suspend") }]
  })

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
    id: rows
    property int most: 8
    width: parent.width
    height: Math.min(contentHeight, Style.space(38) * most)
    clip: true
    interactive: contentHeight > height
    boundsBehavior: Flickable.StopAtBounds
    cacheBuffer: Style.space(400)
    Wheel { area: rows }
  }
  component Small: Label { x: Style.space(12); opacity: Meridian.soft; font { pixelSize: Style.font.bodySmall; weight: Font.Medium } }

  Page {
    id: keys
    anchors { fill: parent; margins: view.inset }
    onLeave: view.page ? view.turn("") : view.host.close()
    onTabRequested: function(direction) { view.host.switchPanel(direction) }

    // ---- the first page
    Flickable {
      id: scroll
      anchors.fill: parent
      visible: view.page === ""
      contentHeight: main.height
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      Wheel { area: scroll }
      Connections {
        target: Meridian
        enabled: view.active && scroll.visible
        function onCursorChanged() { scroll.reveal(Meridian.cursor) }
      }
      function reveal(item) {
        if (!item || moving || height >= contentHeight) return
        var y = item.mapToItem(main, 0, 0).y
        contentY = Math.max(0, Math.min(y, Math.max(contentY, y + item.height - height)))
      }
      Column {
        id: main
        width: scroll.width
        spacing: Style.space(Prefs.controlGap)

      Repeater {
        model: Prefs.controlParts ? Prefs.controlParts.split(" ") : []
        Loader { required property string modelData; width: main.width; sourceComponent: view.parts[modelData]; visible: modelData !== "song" || !!Controls.player }
      }
        Button_ {
          visible: !Choices.has(Prefs.controlParts, "foot")
          text: view.strings.t("controls.edit")
          onPressed: Meridian.openAt("settings", "controls")
        }
      }
    }
    Component {
      id: tiles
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
    }
    Component {
      id: switches
      Grid {
        id: knobs
        readonly property var names: Prefs.controlSwitches ? Prefs.controlSwitches.split(" ") : []
        columns: Math.max(1, Math.min(Prefs.controlRow, names.length, Math.floor(main.width / Style.space(Prefs.controlSize + 6))))
        Repeater {
          model: knobs.names
          Item {
            id: knob
            required property string modelData
            readonly property var is: view.knobs[modelData] || []
            width: main.width / knobs.columns
            height: Style.space(Prefs.controlSize + (Prefs.controlLabels ? 26 : 4))
            Round { id: button; anchors.horizontalCenter: parent.horizontalCenter; y: Style.space(2); size: Style.space(Prefs.controlSize); icon: knob.is[0]; on: knob.is[1]; iconSize: Style.space(Math.min(Prefs.controlSize - 10, Prefs.controlIcons)); onPressed: knob.is[3]() }
            Label { visible: Prefs.controlLabels; anchors { top: button.bottom; topMargin: Style.space(6); horizontalCenter: parent.horizontalCenter } width: Math.min(implicitWidth, parent.width - Style.space(4)); elide: Text.ElideRight; text: view.strings.t(knob.is[2]); opacity: knob.is[1] ? 1 : Meridian.soft; font.pixelSize: Style.font.caption }
          }
        }
      }
    }
    Component {
      id: levelled
      Item {
        width: parent.width
        height: levels.height > 0 ? levels.height + Style.space(14) : 0
        Rectangle { anchors.fill: parent; radius: Style.space(16); color: Commons.Color.popups.text; opacity: 0.075 }
        Column {
          id: levels
          x: Style.space(8)
          anchors.verticalCenter: parent.verticalCenter
          width: parent.width - Style.space(16)
          Repeater {
            model: Prefs.controlLevels ? Prefs.controlLevels.split(" ") : []
            Item {
              id: levelRow
              required property string modelData
              readonly property bool volume: modelData === "volume"
              readonly property bool mic: modelData === "microphone"
              visible: volume || (mic ? Controls.hasInput : Controls.brightness >= 0)
              width: levels.width
              height: Style.space(Prefs.levelHeight)
              Level {
                width: parent.width - more.width
                icon: levelRow.volume ? Controls.volumeIcon : !levelRow.mic ? Icons.sun : Controls.inputMuted ? Icons.microphoneOff : Icons.microphone
                mutes: levelRow.volume || levelRow.mic
                value: levelRow.volume ? Controls.volume : levelRow.mic ? Controls.inputVolume : Controls.brightness
                off: levelRow.volume ? Controls.muted : levelRow.mic && Controls.inputMuted
                onMoved: function(value) {
                  if (levelRow.volume) Controls.setVolume(value)
                  else if (levelRow.mic) Controls.setInput(value)
                  else Controls.setBrightness(value)
                }
                onMuted: levelRow.volume ? Controls.toggleMute() : Controls.toggleInputMute()
              }
              Press {
                id: more
                visible: levelRow.volume || levelRow.mic
                anchors.right: parent.right
                width: Style.space(20); height: parent.height
                onPressed: view.turn("sound")
                Icon { anchors.centerIn: parent; text: Icons.right; size: Style.space(11); opacity: more.held ? 1 : 0.45 }
              }
            }
          }
          Row {
            width: parent.width
            readonly property var pinned: Prefs.soundPins.map(function(name) {
              return Controls.outputs.find(function(row) { return row.node === name })
            }).filter(Boolean)
            spacing: Style.space(4)
            Repeater {
              model: parent.pinned
              Line {
                required property var modelData
                width: (parent.width + parent.spacing) / Math.max(1, parent.pinned.length) - parent.spacing
                title: modelData.name
                icon: modelData.icon
                on: modelData.on
                onPressed: Controls.choose(modelData, true)
              }
            }
          }
        }
      }
    }
    Component {
      id: song
      Media { active: view.active && view.page === "" }
    }
    Component {
      id: foot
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
          Label { text: Controls.hasBattery ? view.batteryText() : ""; width: Math.max(0, buttons.x - parent.x - x - Style.space(8)); elide: Text.ElideRight; opacity: Meridian.soft }
        }
        Row {
          id: buttons
          anchors.right: parent.right
          spacing: Style.space(6)
          Button_ { visible: main.width >= Style.space(346); text: view.strings.t("controls.edit"); onPressed: Meridian.openAt("settings", "controls") }
          Round { visible: main.width < Style.space(346); size: Style.space(32); icon: Icons.cog; onPressed: Meridian.openAt("settings", "controls") }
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
        delegate: Row {
          id: outRow
          required property var modelData
          width: ListView.view.width
          Line { width: parent.width - pin.width; icon: outRow.modelData.icon; title: outRow.modelData.name; on: outRow.modelData.on; onPressed: Controls.choose(outRow.modelData, true) }
          Press {
            id: pin
            readonly property bool pinned: Prefs.soundPins.indexOf(outRow.modelData.node) >= 0
            width: Style.space(36)
            height: Style.space(38)
            onPressed: {
              var node = outRow.modelData.node
              Prefs.put("soundPins", pinned ? Prefs.soundPins.filter(function(name) { return name !== node }) : Prefs.soundPins.slice(-1).concat([node]))
            }
            Icon { anchors.centerIn: parent; text: Icons.star; size: Style.space(14); color: pin.pinned ? Meridian.accent : Commons.Color.popups.text; opacity: pin.pinned || pin.held ? 1 : 0.4 }
          }
        }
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
