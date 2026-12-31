import QtQuick
import "state"

// What Omarchy finds here by name. The manifest names its pop-up as this plugin's
// source, so everything that would summon that one summons this. Without a request
// for the pop-up it is the launcher: `omarchy-shell shell toggle lun.meridian`.
Item {
  readonly property bool opened: Osd.shown || (!!Meridian.current && Meridian.current.part === "mark")
  function open(payload) {
    if (String(payload || "").length < 3 || !Osd.open(payload)) Meridian.open("mark")
    return true
  }
  function close() { Osd.shown ? Osd.close() : Meridian.close("mark") }
}
