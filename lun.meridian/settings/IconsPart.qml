import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Icons.js" as Icons

// Every icon there is: the set the signs are drawn in, the pack the apps' pictures come
// from, and a picture of its own for any app.
Column {
  id: page
  required property var strings
  required property var host
  required property bool active
  property var packs: []         // { id, name, files } of those on this machine
  readonly property int across: Math.floor((width - Style.space(30)) / 4)
  property var drawn: []         // the sets Omarchy draws, by name
  property string drawnNow: ""
  Process { running: true; command: ["bash", "-c", "omarchy-icons-current; omarchy-icons-list"]; stdout: StdioCollector { onStreamFinished: { var names = text.split("\n").filter(Boolean); page.drawnNow = names[0] || ""; page.drawn = names.slice(1) } } }
  readonly property var signs: [Icons.wifi[4], Icons.volume[2], Icons.cog, Icons.calendar, Icons.battery[9]]
  // Packs of Omarchy's own package sources, for a pack more.
  readonly property var shelf: [
    { id: "Papirus", name: "Papirus", get: "papirus-icon-theme" }, { id: "Tela-circle", name: "Tela Circle", get: "tela-circle-icon-theme-standard" },
    { id: "Yaru", name: "Yaru", get: "yaru-icon-theme" }, { id: "Pop", name: "Pop", get: "pop-icon-theme" }, { id: "elementary", name: "elementary", get: "elementary-icon-theme" },
    { id: "Obsidian", name: "Obsidian", get: "obsidian-icon-theme" }, { id: "bloom", name: "Deepin", get: "deepin-icon-theme" }, { id: "oxygen", name: "Oxygen", get: "oxygen-icons" }]
  readonly property var missing: packs.length ? shelf.filter(function(pack) { return !page.packs.some(function(have) { return have.id.toLowerCase().indexOf(pack.id.toLowerCase()) === 0 }) }) : []
  spacing: Style.space(4)

  onActiveChanged: if (active) lister.running = true
  Process {
    id: lister
    running: true
    command: ["bash", Packs.script, "list"]
    stdout: StdioCollector { onStreamFinished: page.packs = text.split("\n").filter(Boolean).map(function(line) { var fields = line.split("\t"); return { id: fields[0], name: fields[1].slice(0, 40), files: fields.slice(2, 7) } }) }
  }

  // ---- the signs
  Heading { first: true; text: page.strings.t("icons.signs") }
  Grid {
    columns: 4
    spacing: Style.space(10)
    Repeater {
      model: Look.sets
      Card {
        id: sample
        required property string modelData
        readonly property bool named: modelData !== "Material" && modelData !== "Colour"
        width: page.across
        tall: Style.space(78)
        title: page.strings.t("signs." + modelData, modelData)
        on: Prefs.signs === modelData
        onPressed: Prefs.put("signs", modelData)
        Loader { id: face; active: sample.named; sourceComponent: FontLoader { source: Look.fileOf(sample.modelData) } }
        Row {
          anchors { centerIn: parent; verticalCenterOffset: Style.space(5) }
          spacing: Style.space(9)
          Repeater { model: page.signs; Icon { required property string modelData; text: modelData; set: sample.modelData; size: Style.space(18); visible: !sample.named || !!face.item && face.item.status === FontLoader.Ready } }
        }
      }
    }
  }

  // ---- the packs
  Heading { text: page.strings.t("icons.packs") }
  Grid {
    columns: 4
    spacing: Style.space(10)
    Repeater {
      model: ScriptModel { values: page.packs.slice(0, 1).concat([{ id: "omarchy", name: "Omarchy", files: [] }], page.packs.slice(1)); objectProp: "id" }
      Card {
        id: pack
        required property var modelData
        readonly property var pictures: modelData.id !== "omarchy" ? modelData.files.map(function(file) { return Util.fileUrl(file) })
          : ["firefox", "chromium", "Alacritty", "spotify", "btop", "nvim"].map(function(name) { return Meridian.library ? Meridian.library.iconSource([name]) : "" }).filter(function(source, at, all) { return source && source !== Packs.blank && all.indexOf(source) === at })
        width: page.across
        tall: Style.space(86)
        title: modelData.id ? modelData.name : page.strings.t("icons.pack.own")
        on: Prefs.iconPack === modelData.id
        onPressed: Prefs.put("iconPack", modelData.id)
        Row {
          anchors { centerIn: parent; verticalCenterOffset: Style.space(5) }
          spacing: Style.space(6)
          Repeater { model: pack.pictures.slice(0, 5); Image { required property string modelData; width: Style.space(25); height: width; source: modelData; sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio); fillMode: Image.PreserveAspectFit; asynchronous: true } }
        }
      }
    }
  }
  Setting {
    visible: page.drawn.length > 1
    title: page.strings.t("icons.drawn")
    note: page.strings.t("icons.drawn.note")
    Choice { options: page.drawn.map(function(name) { return [name, name] }); value: page.drawnNow; onChosen: function(name) { page.drawnNow = name; Quickshell.execDetached(["omarchy-icons-set", name]) } }
  }
  Setting {
    visible: page.missing.length > 0
    title: page.strings.t("icons.get")
    note: page.strings.t("icons.get.note")
    wide: true
    Flow {
      width: page.width
      spacing: Style.space(6)
      Repeater {
        model: page.missing
        Press {
          id: offer
          required property var modelData
          width: offerName.implicitWidth + Style.space(40); height: Style.space(30)
          onPressed: { page.host.close(); Quickshell.execDetached(["omarchy-launch-floating-terminal-with-presentation", "omarchy-pkg-add " + modelData.get]) }
          Rectangle { anchors.fill: parent; radius: Style.space(10); color: Commons.Color.popups.text; opacity: offer.held ? 0.15 : 0.07 }
          Icon { x: Style.space(12); anchors.verticalCenter: parent.verticalCenter; size: Style.space(12); text: Icons.plus; opacity: 0.7 }
          Label { id: offerName; x: Style.space(29); anchors.verticalCenter: parent.verticalCenter; text: offer.modelData.name; font { pixelSize: Style.font.bodySmall; weight: Font.Medium } }
        }
      }
    }
  }

  // ---- one app's own
  property string app: ""
  readonly property var entry: app ? DesktopEntries.byId(app) : null
  readonly property var own: Object.keys(Prefs.appIcons).map(function(id) { return DesktopEntries.byId(id) || { id: id, name: id, icon: id } })
  property var found: []
  function give(picture) { var next = Object.assign({}, Prefs.appIcons); if (picture) next[app] = picture; else delete next[app]; Prefs.put("appIcons", next) }
  function ask(id) { app = id; found = []; words.text = ""; var entry = DesktopEntries.byId(id); seek(entry ? String(entry.icon || "").replace(/^.*[\/.]/, "").replace(/[-_]?(desktop|bin|app)$/i, "") || entry.name : id) }
  function seek(text) { seeker.next = text.toLowerCase().replace(/[^a-z0-9 ._+-]/g, "").trim(); if (!seeker.running) seeker.go(); }
  Process {
    id: seeker
    property string next
    function go() { if (!next) return; command = ["bash", Packs.script, "find", Packs.folder].concat(next.split(/\s+/)); next = ""; running = true }
    stdout: StdioCollector { onStreamFinished: page.found = text.split("\n").filter(Boolean) }
    onExited: go()
  }
  Heading { text: page.strings.t("icons.own") }
  AppPicker { visible: !page.app; width: page.width; strings: page.strings; first: page.own; onChosen: function(id) { page.ask(id); clear(); Meridian.rest() } }
  Label { visible: !page.app; width: page.width; topPadding: Style.space(4); wrapMode: Text.WordWrap; text: page.strings.t(page.own.length ? "icons.own.some" : "icons.own.none"); opacity: Meridian.soft; font.pixelSize: Style.font.bodySmall }
  function place(spot) { if (spot.indexOf("app:")) return null; ask(spot.slice(4)); return one }
  Column {
    id: one
    visible: page.app !== ""
    width: page.width
    spacing: Style.space(8)
    Item {
      width: parent.width; height: Style.space(48)
      AppIcon { id: now; anchors.verticalCenter: parent.verticalCenter; size: Style.space(40); icon: page.entry ? page.entry.icon : page.app; app: page.app }
      Label { anchors { left: now.right; leftMargin: Style.space(14); right: does.left; rightMargin: Style.space(10); verticalCenter: parent.verticalCenter } elide: Text.ElideRight; text: page.entry ? page.entry.name : page.app; font { pixelSize: Style.font.title; weight: Font.DemiBold } }
      Row {
        id: does
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        spacing: Style.space(8)
        Button_ { visible: !!Prefs.appIcons[page.app]; text: page.strings.t("icons.own.back"); onPressed: page.give("") }
        Button_ { text: page.strings.t("icons.own.file"); onPressed: { var app = page.app; Meridian.choosePicture(page.strings.t("icons.own.choose"), "icons", function(file) { var next = Object.assign({}, Prefs.appIcons); next[app] = file; Prefs.put("appIcons", next) }, "app:" + app) } }
        Button_ { text: page.strings.t("icons.own.done"); onPressed: page.app = "" }
      }
    }
    Field { id: words; width: parent.width; icon: Icons.search; hint: page.strings.t("icons.own.find"); onTextChanged: if (typing) wait.restart(); onAccepted: Meridian.rest(); onDone: Meridian.rest(); onEscaped: Meridian.rest(); Timer { id: wait; interval: 160; onTriggered: if (words.text.trim().length > 1) page.seek(words.text) } }
    Grid {
      id: shown
      readonly property int many: 12
      columns: many
      spacing: Style.space(6)
      Repeater {
        model: page.found.slice(0, 60)
        Press {
          id: choice
          required property string modelData
          readonly property bool on: Prefs.appIcons[page.app] === modelData
          width: Math.floor((page.width - Style.space(6) * (shown.many - 1)) / shown.many); height: width
          onPressed: page.give(modelData)
          Rectangle { anchors.fill: parent; radius: Style.space(11); color: Util.alpha(Commons.Color.popups.text, choice.held ? 0.14 : 0.05); border { width: choice.on ? Style.space(2) : 0; color: Meridian.accent } }
          Image { anchors.centerIn: parent; width: Style.space(32); height: width; source: Util.fileUrl(choice.modelData); sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio); fillMode: Image.PreserveAspectFit; asynchronous: true }
        }
      }
    }
  }
  Item { width: 1; height: Style.space(4) }
}
