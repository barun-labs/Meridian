import QtQuick
import Quickshell
import qs.Commons
import "../kit"
import "../state"

Column {
  id: page
  required property var strings
  required property string edge
  property string picked: ""
  readonly property var screens: Quickshell.screens.map(function(output) { return output.name })
  readonly property string name: screens.indexOf(picked) >= 0 ? picked : screens[0] || ""
  readonly property var profile: Prefs.screenOptions.find(function(row) { return row.name === page.name }) || null
  function place(spot) { return spot === "screenOptions" ? targets : null }
  function patch(some) {
    if (!name) return
    var rows = Prefs.screenOptions.filter(function(row) { return row.name !== page.name })
    if (some) rows.unshift(Object.assign({ name: name, hours: "auto", hide: "", density: 100, title: 0 }, profile || {}, some))
    Prefs.put("screenOptions", rows)
  }
  Setting {
    title: page.strings.t("bar.edge")
    Choice { options: ["top", "bottom", "left", "right"].map(function(key) { return [key, page.strings.t("bar.edge." + key)] }); value: page.edge; onChosen: function(value) { Meridian.moveBar(value) } }
  }
  Heading { text: page.strings.t("display.heading"); first: true }
  Setting {
    id: targets
    title: page.name
    note: page.strings.t(page.profile ? "display.local" : "display.global")
    changed: !!page.profile
    onReset: page.patch(null)
    Switch { on: !!page.profile; onPressed: page.patch(on ? null : {}) }
  }
  Chips {
    visible: page.screens.length > 1
    width: page.width
    options: page.screens.map(function(name) { return [name, name] })
    value: page.name
    onChosen: function(name) { page.picked = name }
  }
  Column {
    visible: !!page.profile
    width: parent.width
    Setting {
      title: page.strings.t("display.hours")
      Choice {
        options: [["auto", page.strings.t("display.inherit")], ["12", "12 h"], ["24", "24 h"]]
        value: page.profile ? page.profile.hours : "auto"
        onChosen: function(value) { page.patch({ hours: value }) }
      }
    }
    Setting {
      title: page.strings.t("display.density")
      Dial {
        from: 65; to: 125; value: page.profile ? page.profile.density : 100
        text: value + "%"
        onStarted: Prefs.beginDrag("screenOptions")
        onEnded: function(cancel) { Prefs.endDrag(cancel) }
        onMoved: function(value) { page.patch({ density: value }) }
      }
    }
    Setting {
      title: page.strings.t("display.title")
      Dial {
        from: 0; to: 1200; step: 20; value: page.profile ? page.profile.title : 0
        text: value ? value + " px" : page.strings.t("display.inherit")
        onStarted: Prefs.beginDrag("screenOptions")
        onEnded: function(cancel) { Prefs.endDrag(cancel) }
        onMoved: function(value) { page.patch({ title: value }) }
      }
    }
    Setting {
      title: page.strings.t("display.hide")
      wide: true
      Chips {
        width: page.width
        several: true
        options: ["title", "song", "pulse", "focus", "daylight", "countdown"].map(function(key) { return [key, page.strings.t("part." + key)] })
        value: page.profile ? page.profile.hide : ""
        onChosen: function(value) { page.patch({ hide: value }) }
      }
    }
  }
}
