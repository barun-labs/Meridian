pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../model/Load.js" as Load

// How busy the machine is, read once for every bar. Every five seconds is enough
// for the bar; while the load panel is open the figures move every second, and
// load/watch.sh tells what is busy.
Singleton {
  id: root

  property int watchers: 0        // bars that show it
  property bool watched: false    // the signs beside it do
  property bool warmth: false     // the bar shows how hot it is
  property bool open: false       // the load panel is
  property bool dayGraph: false    // lightweight samples only, even with no bar widget
  readonly property int step: Prefs.loadEvery
  readonly property int samples: 72

  property var cpu: []            // shares, one for each step, oldest first
  property var memoryHistory: []
  property var sampleTimes: []
  property var down: []           // bytes a second
  property var up: []
  property real cpuNow: 0
  property var rate: ({ down: 0, up: 0 })
  property var memory: ({ total: 0, used: 0 })
  readonly property real memoryShare: memory.total ? memory.used / memory.total : 0

  // Only while the panel is open.
  property var cores: []          // a share for each processor
  property int heat: 0            // degrees, 0 where nothing measures them
  property var graphics           // { share, clock }, null where nothing tells
  property var disk: null         // { used, total }
  property var programs: []       // see model/Load.js

  // The counters at the last step, and at the last looks, the newest first.
  property var stepped: null
  property var looked: []

  onOpenChanged: if (open) look()
  function look() {
    stat.reload(); meminfo.reload(); netdev.reload()
    if (warmth && thermometer.path && !open) { thermometer.reload(); heat = Math.round(Number(thermometer.text()) / 1000) || 0 }
    var text = stat.text(), now = { at: Date.now(), text: text, cpu: Load.cpu(text), net: Load.network(netdev.text()) }
    var used = Load.memory(meminfo.text())
    if (Math.abs(used.used - memory.used) > memory.total / 500 || !memory.total) memory = used
    // One taken a moment ago tells nothing: then the one before it.
    var last = looked.find(function(look) { return now.at - look.at >= 250 })
    if (last && now.at - last.at < 3000 * step) {
      cpuNow = Load.cpuShare(last.cpu, now.cpu)
      rate = Load.rate(last.net, now.net, (now.at - last.at) / 1000)
      if (open) cores = Load.cores(last.text, text)
    }
    looked = last ? [now, last] : [now]
    // After a pause, such as a suspend, the average since is not a reading.
    var since = stepped ? now.at - stepped.at : Infinity
    if (since < 1000 * step - 200) return
    if (since < 3000 * step) {
      var flow = Load.rate(stepped.net, now.net, since / 1000)
      memoryHistory = Load.push(memoryHistory, memoryShare, samples)
      sampleTimes = Load.push(sampleTimes, now.at, samples)
      cpu = Load.push(cpu, Load.cpuShare(stepped.cpu, now.cpu), samples)
      down = Load.push(down, flow.down, samples)
      up = Load.push(up, flow.up, samples)
    } else if (stepped) {
      cpu = []; down = []; up = []; memoryHistory = []; sampleTimes = []
    }
    stepped = now
  }

  // The processor's own thermometer, looked for once.
  Process { running: root.warmth && !thermometer.path; command: ["bash", "-c", "for dir in /sys/class/hwmon/hwmon*; do read -r name <\"$dir/name\"; [[ $name =~ ^(coretemp|k10temp|zenpower|cpu_thermal)$ && -r $dir/temp1_input ]] && { echo \"$dir/temp1_input\"; exit; }; done"]; stdout: StdioCollector { onStreamFinished: thermometer.path = text.trim() } }
  FileView { id: thermometer; path: ""; blockAllReads: true; preload: false; printErrors: false }

  FileView { id: stat; path: "/proc/stat"; blockAllReads: true; preload: false }
  FileView { id: meminfo; path: "/proc/meminfo"; blockAllReads: true; preload: false }
  FileView { id: netdev; path: "/proc/net/dev"; blockAllReads: true; preload: false }

  Timer {
    interval: root.open ? 1000 : root.step * 1000
    repeat: true
    triggeredOnStart: true
    running: root.open || root.dayGraph || root.watchers > 0 || root.watched
    onTriggered: root.look()
  }

  // The list stays as it was when the panel closes, so it opens with something to read
  // and is right a moment later.
  Process {
    id: watch
    property var lines: []
    command: ["bash", Meridian.path(Qt.resolvedUrl("../load/watch.sh"))]
    running: root.open
    onRunningChanged: lines = []
    stdout: SplitParser {
      onRead: function(line) {
        if (line !== ".") { watch.lines.push(line); return }
        var round = Load.round(watch.lines)
        watch.lines = []
        if (round.heat) root.heat = round.heat
        if (round.graphics || round.ticks) root.graphics = round.graphics
        if (round.disk) root.disk = round.disk
        root.programs = Load.programs(round, Apps.windows(), Apps.called, Apps.shell, root.programs)
      }
    }
  }
}
