pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.Commons
import "../model/Controls.js" as Model
import "../model/Icons.js" as Icons

// What the status cluster shows and the control centre turns. NetworkManager,
// BlueZ, PipeWire, UPower and the players tell us when something changes, so
// nothing here is polled. Changes go through Omarchy's own commands, so they are
// remembered the way Omarchy remembers them.
Singleton {
  id: root

  // Set while the control centre is open, for what is only worth knowing then.
  property bool open: false

  // ---- Wi-Fi and cable
  readonly property var links: Networking.devices ? Networking.devices.values : []
  readonly property var radio: links.find(function(link) { return link && link.type === DeviceType.Wifi }) || null
  // NetworkManager can leave a cable to something else, and then calls it unconnected.
  readonly property bool cable: links.some(function(link) { return link && link.type === DeviceType.Wired && (link.connected || (!link.nmManaged && link.hasLink)) })
  readonly property bool wifiOn: Networking.wifiEnabled
  readonly property var network: radio ? radio.networks.values.find(function(net) { return net && net.connected }) || null : null
  readonly property string networkName: network ? network.name : ""
  readonly property real strength: network ? network.signalStrength : 0
  readonly property bool portal: Networking.connectivity === NetworkConnectivity.Portal
  property string band: ""
  readonly property string linkIcon: cable && !network ? Icons.ethernet : wifiIcon
  readonly property string wifiIcon: !wifiOn || !network ? Icons.wifiOff
    : portal || Networking.connectivity === NetworkConnectivity.Limited ? Icons.wifiLimited : Icons.wifi[Model.bars(strength)]

  // Rows of plain values: a row that held the network itself would crash the shell
  // when it goes out of range at the wrong moment.
  readonly property var networks: {
    if (!open || !radio || !wifiOn) return []
    var rows = Model.networks(radio.networks.values.filter(function(net) { return !!net }).map(function(net) {
      return { name: net.name, strength: net.signalStrength, connected: net.connected, known: net.known, busy: net.stateChanging,
        open: net.security === WifiSecurityType.Open || net.security === WifiSecurityType.Owe,
        login: [WifiSecurityType.WpaEap, WifiSecurityType.Wpa2Eap, WifiSecurityType.Wpa3SuiteB192, WifiSecurityType.Leap, WifiSecurityType.DynamicWep].indexOf(net.security) >= 0 }
    }), settled ? seen.names : [])
    seen.names = rows.map(function(row) { return row.name })
    return rows
  }
  readonly property var seen: ({ names: [] })
  // The first networks come in one by one, and may sort themselves for a moment.
  property bool settled: false
  Timer { interval: 1500; running: root.scanning; onTriggered: root.settled = true }

  function toggleWifi() { Quickshell.execDetached(["omarchy-network-wifi", wifiOn ? "off" : "on"]) }
  // Joins a network or leaves it. One with a password not known yet is asked for
  // it (`asking`), and the answer is "login" when it wants a name as well.
  function join(row) {
    var net = radio ? radio.networks.values.find(function(net) { return net && net.name === row.name }) : null
    settled = true
    if (!net || joining) return ""
    refused = ""
    var ask = !net.connected && !net.known && !row.open
    asking = ask && !row.login && asking !== row.name ? row.name : ""
    if (net.connected) net.disconnect()
    else if (!ask) net.connect()
    return ask && row.login ? "login" : ""
  }
  property string asking: ""    // the network whose password is being typed
  property string joining: ""   // the one trying it
  property string refused: ""   // the one that did not take it
  // Omarchy's command gets the password on its input, never on its command line.
  function joinWith(name, password) {
    if (joiner.running) return
    asking = ""
    refused = ""
    joining = name
    joiner.secret = password
    joiner.command = ["omarchy-network-wifi", "connect", "--password-stdin", "--", name]
    joiner.running = true
  }
  Process {
    id: joiner
    property string secret: ""
    stdinEnabled: true
    onStarted: { write(secret + "\n"); secret = "" }
    onExited: function(code) {
      if (code !== 0) { root.refused = root.joining; if (root.scanning) root.asking = root.joining }
      root.joining = ""
    }
  }
  // Only while the list is on screen: a scan costs the radio time.
  property bool scanning: false
  onScanningChanged: { if (radio) radio.scannerEnabled = scanning; settled = false; asking = ""; refused = "" }

  // The band is not in the network's own properties.
  onNetworkNameChanged: { band = ""; if (networkName) link.running = true }
  Process {
    id: link
    command: ["omarchy-network-status"]
    stdout: StdioCollector { onStreamFinished: root.band = Model.band(text.trim().split("\t")[3]) }
  }

  // ---- Bluetooth
  readonly property var adapter: Bluetooth.defaultAdapter
  readonly property bool bluetoothOn: !!adapter && adapter.enabled
  readonly property var devices: (Bluetooth.devices ? Bluetooth.devices.values : []).filter(function(device) {
    return !!device && (device.connected || device.paired || device.bonded || device.trusted) && !!(device.deviceName || device.name)
  }).map(function(device) {
    return { address: device.address, name: device.deviceName || device.name, icon: Icons[Model.kind(device.icon)], connected: device.connected,
      busy: device.state === BluetoothDeviceState.Connecting || device.state === BluetoothDeviceState.Disconnecting, battery: device.batteryAvailable ? device.battery : -1 }
  }).sort(function(a, b) { return (b.connected - a.connected) || a.name.localeCompare(b.name) })
  readonly property var connected: devices.filter(function(device) { return device.connected })

  function toggleBluetooth() { if (adapter) Quickshell.execDetached(["omarchy-bluetooth", bluetoothOn ? "off" : "on"]) }
  function pair(row) { Quickshell.execDetached(["omarchy-bluetooth", row.connected ? "disconnect" : "connect", "--", row.address]) }

  // ---- sound. A tuning or an effects chain can be the output without being where
  // loudness lives; Omarchy's command finds the real one behind it.
  readonly property var sink: Pipewire.defaultAudioSink
  readonly property var source: Pipewire.defaultAudioSource
  property string behind: ""
  readonly property var output: {
    var name = behind
    var found = name && sink && name !== sink.name ? Pipewire.nodes.values.find(function(node) { return node && node.isSink && !node.isStream && node.name === name && node.audio }) : null
    return found || sink
  }
  onSinkChanged: {
    var name = sink ? String(sink.name) : ""
    if (!name || /^(alsa|bluez)_output\./.test(name)) behind = name
    else resolve.running = true
  }
  Process { id: resolve; command: ["omarchy-audio-output-sink"]; stdout: StdioCollector { onStreamFinished: root.behind = text.trim() } }
  PwObjectTracker { objects: [root.sink, root.output, root.source].filter(function(node) { return !!node }) }

  readonly property real volume: output && output.audio ? output.audio.volume : 0
  readonly property bool muted: !!output && !!output.audio && output.audio.muted
  readonly property string outputName: Model.clean(output ? output.nickname || output.description || output.name : "")
  readonly property string outputKind: {
    var port = PulseAudio.portFor(output)
    return port && port.headphones ? "headphones" : Model.output(output ? output.name : "", output ? output.description : "")
  }
  function volumeIconAt(volume) { return muted || volume <= 0 ? Icons.volumeOff : outputKind === "headphones" ? Icons.headphones : Icons.volume[volume >= 0.67 ? 2 : volume >= 0.34 ? 1 : 0] }
  readonly property string volumeIcon: volumeIconAt(volume)
  function setVolume(value) { if (output && output.audio) { output.audio.volume = Math.max(0, Math.min(1, value)); if (muted && value > 0) output.audio.muted = false } }
  function toggleMute() { if (output && output.audio) output.audio.muted = !muted }

  // A filtered microphone has no volume of its own in Quickshell; UntypedInput has.
  readonly property bool hasInput: !!source && (!!source.audio || (UntypedInput.active && UntypedInput.known))
  readonly property real inputVolume: UntypedInput.active ? UntypedInput.volume : source && source.audio ? source.audio.volume : 0
  readonly property bool inputMuted: UntypedInput.active ? UntypedInput.muted : !!source && !!source.audio && source.audio.muted
  readonly property string inputName: Model.clean(source ? source.nickname || source.description || source.name : "")
  function setInput(value) { if (UntypedInput.active) UntypedInput.setVolume(value); else if (source && source.audio) source.audio.volume = Math.max(0, Math.min(1, value)) }
  function toggleInputMute() { if (UntypedInput.active) UntypedInput.setMuted(!UntypedInput.muted); else if (source && source.audio) source.audio.muted = !source.audio.muted }

  // Devices to choose from, as plain rows again. Ones with nothing plugged in are left out.
  property var ports: ({})
  function rows(want) {
    if (!open) return []
    return Pipewire.nodes.values.filter(function(node) {
      if (!node || node.isStream || node.name === "quickshell" || AudioNodes.isShellLevelMeter(node.name)) return false
      if (want === "out") return node.isSink && root.ports[node.name] !== false
      return !node.isSink && (!!node.audio || root.ports[node.name] !== undefined) && root.ports[node.name] !== false
    }).map(function(node) {
      var name = Model.clean(node.nickname || node.description || node.name)
      return { id: node.id, node: node.name, name: name, icon: want === "out" ? Icons[Model.output(node.name, node.description)] : Icons.microphone,
        on: node === (want === "out" ? root.sink : root.source) }
    }).sort(function(a, b) { return a.name.localeCompare(b.name) })
  }
  readonly property var outputs: rows("out")
  readonly property var inputs: rows("in")
  Process {
    id: portReader
    command: ["bash", "-c", "omarchy-audio-sink-availability; omarchy-audio-sink-availability sources"]
    stdout: StdioCollector {
      onStreamFinished: {
        var next = {}
        text.split("\n").forEach(function(line) { var fields = line.trim().split("\t"); if (fields.length > 1) next[fields[0]] = fields[1] !== "0" })
        root.ports = next
      }
    }
  }
  function choose(row, output) {
    var node = Pipewire.nodes.values.find(function(node) { return node && node.id === row.id && node.name === row.node })
    if (!node) return
    if (output) Pipewire.preferredDefaultAudioSink = node
    else if (node.audio) Pipewire.preferredDefaultAudioSource = node
    Quickshell.execDetached([output ? "omarchy-audio-output-set-default" : "omarchy-audio-input-set-default", String(row.id), row.node])
  }

  // ---- the display's brightness, 0 to 1, or -1 when it cannot be set. A monitor
  // on a cable answers slowly, so what was asked for is shown at once.
  property real brightness: -1
  property string display: ""
  property real wanted: -1
  function readBrightness() {
    display = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
    if (display && !lamp.running && !dim.running) lamp.running = true
  }
  function setBrightness(value) {
    brightness = Math.max(0.01, Math.min(1, value))
    wanted = brightness
    if (!dim.running) send()
  }
  function send() {
    dim.command = ["omarchy-brightness-display", "--no-osd", "--monitor", display, Math.round(wanted * 100) + "%"]
    wanted = -1
    dim.running = true
  }
  Process {
    id: lamp
    command: ["omarchy-brightness-display", "--monitor", root.display]
    stdout: StdioCollector { onStreamFinished: { var level = parseInt(text, 10); if (!dim.running) root.brightness = isNaN(level) ? -1 : level / 100 } }
  }
  Process { id: dim; onExited: if (root.wanted >= 0) root.send() }
  Timer { interval: 4000; running: true; onTriggered: root.readBrightness() }

  // ---- small switches, asked of Omarchy's services when the panel opens
  property bool quiet: false
  property bool night: false
  property bool awake: false
  readonly property int profile: PowerProfiles.profile
  readonly property var profiles: PowerProfiles.hasPerformanceProfile ? [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance] : [PowerProfile.PowerSaver, PowerProfile.Balanced]
  function profileName(profile) { return profile === PowerProfile.PowerSaver ? "saver" : profile === PowerProfile.Performance ? "performance" : "balanced" }

  // Asked now and then too, while the bar shows one of them.
  property bool told: false
  onToldChanged: if (told) readSwitches()
  Connections { target: Meridian; enabled: root.told; function onMinuteChanged() { root.readSwitches() } }
  function readSwitches() {
    quiet = Meridian.ask("notifications", "isDnd") === "on"
    night = says(Meridian.ask("nightlight", "status"), "enabled")
    awake = says(Meridian.ask("idle", "status"), "stayAwake")
  }
  function says(answer, key) { try { return JSON.parse(answer || "{}")[key] === true } catch (error) { return false } }
  function toggleQuiet() { quiet = !quiet; Meridian.ask("notifications", "setDnd", [quiet ? "on" : "off"], ["omarchy-toggle-notification-silencing"]) }
  function toggleNight() { night = !night; Meridian.ask("nightlight", night ? "enable" : "disable", [], ["omarchy-toggle-nightlight"]) }
  function toggleAwake() { awake = !awake; Meridian.ask("idle", awake ? "disable" : "enable", [], ["omarchy-toggle-idle", awake ? "stay-awake" : "allow-idle"]) }
  function cycleProfile() {
    var next = profiles[(profiles.indexOf(profile) + 1) % profiles.length]
    Quickshell.execDetached(["omarchy-powerprofiles-set", "autodetect", next === PowerProfile.PowerSaver ? "power-saver" : next === PowerProfile.Performance ? "performance" : "balanced"])
  }

  onOpenChanged: if (open) {
    readSwitches()
    readBrightness()
    portReader.running = true
    if (networkName) link.running = true
  } else scanning = false

  // ---- the player in use: the one playing, else the last that was
  readonly property var players: (Mpris.players ? Mpris.players.values : []).filter(function(player) {
    return !!player && !/playerctld/i.test(player.dbusName) && !!(player.trackTitle || player.trackArtist)
  })
  property var last: null
  property var selectedPlayer: null
  onPlayersChanged: if (selectedPlayer && players.indexOf(selectedPlayer) < 0) selectedPlayer = null
  readonly property var player: selectedPlayer || players.find(function(player) { return player.isPlaying }) || (players.indexOf(last) >= 0 ? last : players[0]) || null
  function nextPlayer() {
    if (players.length > 1) selectedPlayer = players[(players.indexOf(player) + 1) % players.length]
  }
  onPlayerChanged: if (player && player.isPlaying) last = player

  // ---- the battery
  readonly property var battery: UPower.displayDevice
  readonly property bool hasBattery: !!battery && battery.isPresent
  readonly property real charge: hasBattery ? battery.percentage : 0
  readonly property bool mains: !UPower.onBattery
  readonly property string batteryIcon: (mains && battery && battery.state === UPowerDeviceState.Charging ? Icons.charging : Icons.battery)[Model.tenth(charge)]
  readonly property bool low: hasBattery && !mains && charge <= 0.15
}
