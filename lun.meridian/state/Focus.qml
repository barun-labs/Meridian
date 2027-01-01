pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../model/Session.js" as Session

Singleton {
  id: root
  property var session: null
  property double now: Date.now()
  readonly property bool active: !!session
  readonly property bool running: active && session.end > 0
  readonly property bool paused: active && !running
  readonly property bool isBreak: active && session.rest
  readonly property int remaining: active ? Session.remaining(session, now) : Prefs.focusMinutes * 60
  readonly property real progress: active ? 1 - remaining / session.duration : 0
  readonly property string display: Session.display(remaining)

  FileView {
    id: file
    path: Quickshell.env("HOME") + "/.config/omarchy/meridian-focus.json"
    atomicWrites: true
    blockLoading: true
    printErrors: false
  }
  function keep(next) {
    now = Date.now()
    session = next
    file.setText(JSON.stringify(next) + "\n")
  }
  function start(minutes) { keep(Session.start(minutes || Prefs.focusMinutes, false, Date.now())) }
  function takeBreak() { keep(Session.start(Prefs.breakMinutes, true, Date.now())) }
  function pause() { if (running) keep(Session.adjust(session, "pause", Date.now())) }
  function resume() { if (paused) keep(Session.adjust(session, "resume", Date.now())) }
  function toggle() { if (running) pause(); else if (paused) resume(); else start(Prefs.focusMinutes) }
  function extend(minutes) { if (active) keep(Session.adjust(session, "extend", Date.now(), minutes)) }
  function finish() { if (active) keep(null) }
  function refresh() {
    now = Date.now()
    if (!running || remaining > 0) return
    var key = isBreak ? "focus.breakDone" : "focus.complete"
    finish()
    if (Prefs.focusNotify && Meridian.words) Osd.open(JSON.stringify({ icon: "coffee", message: Meridian.words.t(key), duration: 4200 }))
  }
  Timer { running: root.running; repeat: true; interval: 1000; onTriggered: root.refresh() }
  Component.onCompleted: {
    session = Session.read(file.text(), Date.now())
    Qt.callLater(refresh)
  }
}
