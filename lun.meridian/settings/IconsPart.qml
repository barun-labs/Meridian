import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "../kit"
import "../state"
import "../model/Icons.js" as Icons
import "../icons/State.js" as IconState

// Every icon there is: the set the signs are drawn in, the pack the apps' pictures come
// from, and a picture of its own for any app.
Column {
  id: page
  required property var strings
  required property var host
  required property bool active
  required property var dialogParent
  readonly property var packs: Packs.catalog
  readonly property var owners: Packs.owners
  readonly property var cards: IconState.grouped(packs, owners)
  readonly property var ownPictures: ["firefox", "chromium", "Alacritty", "spotify", "btop", "nvim"].map(function(name) { return Meridian.library ? Meridian.library.iconSource([name]) : "" }).filter(function(source, at, all) { return source && source !== Packs.blank && all.indexOf(source) === at })
  readonly property int across: Math.floor((width - Style.space(30)) / 4)
  property var drawn: []         // the sets Omarchy draws, by name
  property string drawnNow: ""
  property var confirmOwner: null
  property var transactionOwner: null
  property string transactionToken: ""
  property string transactionStatus: ""
  property string transactionMessage: ""
  focus: confirmOwner !== null
  Keys.priority: Keys.BeforeItem
  Keys.onPressed: function(event) { if (confirmOwner && confirm.handleKey(event)) event.accepted = true }
  function choosePack(packId) { Prefs.put("iconPack", packId); page.forceActiveFocus(); Meridian.rest() }
  function quoteShell(value) { return "'" + String(value).replace(/'/g, "'\\''") + "'" }
  function variantName(id) {
    if (id === "Tela-circle") return page.strings.t("icons.variant.regular")
    if (id === "Tela-circle-light") return page.strings.t("icons.variant.light")
    if (id === "Tela-circle-dark") return page.strings.t("icons.variant.dark")
    return id
  }
  function beginUninstall() {
    if (transactionStatus === "pending") return
    var owner = confirmOwner
    confirmOwner = null
    Meridian.cursor = null
    if (!owner || !/^[a-z0-9][a-z0-9+_.-]*$/.test(owner.package)) return
    clearMessage.stop()
    transactionOwner = owner
    transactionToken = Date.now().toString(36) + Math.random().toString(36).slice(2, 9)
    transactionStatus = "pending"
    transactionMessage = page.strings.t("icons.uninstall.pending").arg(owner.name)
    var command = "bash " + quoteShell(Packs.script) + " uninstall " + owner.package + " " + transactionToken
    Quickshell.execDetached(["omarchy-launch-floating-terminal-with-presentation", command])
    transactionPoll.start()
    transactionDeadline.restart()
  }
  function readTransaction(output) {
    var status = String(output || "").trim()
    if (["success", "cancelled", "failed", "missing", "unowned"].indexOf(status) < 0) return
    transactionPoll.stop()
    transactionDeadline.stop()
    transactionStatus = status
    if (status === "success") {
      Packs.invalidateAfterUninstall(transactionOwner ? transactionOwner.themes : [])
      transactionMessage = page.strings.t("icons.uninstall.success")
    } else if (status === "cancelled") {
      Packs.refreshCatalog()
      transactionMessage = page.strings.t("icons.uninstall.cancelled")
    } else {
      Packs.refreshCatalog()
      transactionMessage = page.strings.t("icons.uninstall.failed")
    }
    clearTransaction.token = transactionToken
    clearTransaction.running = true
    clearMessage.restart()
    Meridian.rest()
  }
  Process { running: true; command: ["bash", "-c", "omarchy-icons-current; omarchy-icons-list"]; stdout: StdioCollector { onStreamFinished: { var names = text.split("\n").filter(Boolean); page.drawnNow = names[0] || ""; page.drawn = names.slice(1) } } }
  readonly property var signs: [Icons.wifi[4], Icons.volume[2], Icons.cog, Icons.calendar, Icons.battery[9]]
  // Packs of Omarchy's own package sources, for a pack more.
  readonly property var shelf: [
    { id: "Papirus", name: "Papirus", get: "papirus-icon-theme" }, { id: "Tela-circle", name: "Tela Circle", get: "tela-circle-icon-theme-standard" },
    { id: "Yaru", name: "Yaru", get: "yaru-icon-theme" }, { id: "Pop", name: "Pop", get: "pop-icon-theme" }, { id: "elementary", name: "elementary", get: "elementary-icon-theme" },
    { id: "Obsidian", name: "Obsidian", get: "obsidian-icon-theme" }, { id: "bloom", name: "Deepin", get: "deepin-icon-theme" }, { id: "oxygen", name: "Oxygen", get: "oxygen-icons" }]
  readonly property var missing: Packs.catalogReady && Packs.ownersReady ? shelf.filter(function(pack) {
    return !page.owners.some(function(owner) { return owner.package === pack.get })
      && !page.packs.some(function(have) { return have.id.toLowerCase().indexOf(pack.id.toLowerCase()) === 0 })
  }) : []
  spacing: Style.space(4)

  onActiveChanged: {
    if (active) Packs.refreshCatalog()
    else if (confirmOwner) { confirmOwner = null; Meridian.cursor = null; Meridian.rest() }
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
  Setting {
    title: page.strings.t("icons.use")
    note: page.strings.t("icons.use.note")
    Button_ { text: page.strings.t("icons.use.action"); onPressed: page.choosePack("") }
  }
  Grid {
    columns: 4
    spacing: Style.space(10)
    Repeater {
      model: ScriptModel { values: [
        { id: "", name: page.strings.t("icons.pack.own"), files: page.ownPictures, themeIds: [""], family: "own" },
        { id: "omarchy", name: "Omarchy", files: [], themeIds: ["omarchy"], family: "omarchy" }
      ].concat(page.cards); objectProp: "family" }
      Card {
        id: pack
        required property var modelData
        readonly property var pictures: modelData.id === "omarchy" ? page.ownPictures : modelData.files.map(function(file) { return Util.fileUrl(file) })
        width: page.across
        tall: Style.space(modelData.themeIds.length > 1 ? 114 : 86)
        title: modelData.name
        on: modelData.id === "omarchy" ? Prefs.iconPack === "omarchy" : modelData.themeIds.indexOf(Prefs.iconPack) >= 0
        onPressed: page.choosePack(modelData.id === "omarchy" ? "omarchy" : modelData.id === "" ? "" : modelData.themeIds.indexOf(Prefs.iconPack) >= 0 ? Prefs.iconPack : modelData.id)
        Row {
          anchors { centerIn: parent; verticalCenterOffset: pack.modelData.themeIds.length > 1 ? -Style.space(11) : Style.space(5) }
          spacing: Style.space(6)
          Repeater { model: pack.pictures.slice(0, 5); Image { required property string modelData; width: Style.space(25); height: width; source: modelData; sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio); fillMode: Image.PreserveAspectFit; asynchronous: true } }
        }
        Row {
          visible: pack.modelData.id !== "omarchy" && pack.modelData.themeIds.length > 1
          anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: Style.space(3) }
          width: parent.width - Style.space(12)
          spacing: Style.space(3)
          Repeater {
            model: pack.modelData.themeIds.map(function(id) { return [id, page.variantName(id)] })
            Press {
              id: variant
              required property var modelData
              readonly property bool selected: Prefs.iconPack === modelData[0]
              width: Math.floor((parent.width - parent.spacing * (pack.modelData.themeIds.length - 1)) / pack.modelData.themeIds.length)
              height: Style.space(24)
              onPressed: page.choosePack(modelData[0])
              Rectangle { anchors.fill: parent; radius: Style.space(7); color: variant.selected ? Meridian.accent : Commons.Color.popups.text; opacity: variant.selected ? 0.95 : variant.held ? 0.12 : 0.06 }
              Label { anchors { fill: parent; leftMargin: Style.space(3); rightMargin: Style.space(3) } verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: variant.modelData[1]; color: variant.selected ? Meridian.accentInk : Commons.Color.popups.text; font.pixelSize: Style.font.caption; font.weight: variant.selected ? Font.DemiBold : Font.Medium }
            }
          }
        }
      }
    }
  }
  Setting {
    visible: page.owners.length > 0
    wide: true
    title: page.strings.t("icons.uninstall")
    note: page.strings.t("icons.uninstall.note")
    Flow {
      width: page.width
      spacing: Style.space(7)
      Repeater {
        model: page.owners
        Button_ {
          required property var modelData
          enabled: page.transactionStatus !== "pending"
          text: page.strings.t("icons.uninstall.package").arg(modelData.name)
          onPressed: { page.confirmOwner = modelData; Meridian.cursor = null; page.forceActiveFocus() }
        }
      }
    }
  }
  Label {
    visible: page.owners.length === 0
    width: page.width
    wrapMode: Text.WordWrap
    text: page.strings.t(Packs.ownersReady ? "icons.uninstall.none" : "icons.uninstall.checking")
    opacity: Meridian.soft
    font.pixelSize: Style.font.bodySmall
  }
  Label {
    visible: page.transactionMessage !== ""
    width: page.width
    wrapMode: Text.WordWrap
    text: page.transactionMessage
    color: page.transactionStatus === "failed" || page.transactionStatus === "unowned" || page.transactionStatus === "missing" ? Commons.Color.urgent : Commons.Color.popups.text
    opacity: page.transactionStatus === "success" ? 1 : Meridian.soft
    font.pixelSize: Style.font.bodySmall
  }
  ConfirmDialog {
    id: confirm
    parent: page.dialogParent
    anchors.fill: parent
    opened: page.confirmOwner !== null
    z: 20
    selectedIndex: 0
    confirmText: page.strings.t("icons.uninstall.action")
    message: {
      if (!page.confirmOwner) return ""
      var owner = page.confirmOwner
      var active = owner.themes.indexOf(Prefs.iconPack) >= 0
      var affected = owner.themes.join(", ")
      var fallback = page.strings.t(active ? "icons.uninstall.fallback" : "icons.uninstall.keep")
      return page.strings.t("icons.uninstall.confirm").arg(owner.name).arg(owner.package).arg(affected).arg(fallback)
    }
    background: Commons.Color.background
    foreground: Commons.Color.foreground
    scrim: Commons.Color.menu.scrim
    onOpenedChanged: if (opened) { selectedIndex = 0; page.forceActiveFocus() }
    onCanceled: { page.confirmOwner = null; Meridian.cursor = null; page.forceActiveFocus(); Meridian.rest() }
    onConfirmed: page.beginUninstall()
  }
  FileView {
    id: transactionFile
    path: page.transactionToken ? Packs.folder + "transactions/" + page.transactionToken + ".status" : ""
    printErrors: false
    onLoaded: page.readTransaction(text())
  }
  Timer {
    id: transactionPoll
    interval: 700
    repeat: true
    onTriggered: transactionFile.reload()
  }
  Timer {
    id: transactionDeadline
    interval: 300000
    onTriggered: {
      if (page.transactionStatus !== "pending") return
      transactionPoll.stop()
      page.transactionStatus = "failed"
      page.transactionMessage = page.strings.t("icons.uninstall.timeout")
      Packs.refreshCatalog()
      clearMessage.restart()
      Meridian.rest()
    }
  }
  Timer { interval: 30000; repeat: true; running: page.active; onTriggered: Packs.refreshCatalog() }
  Timer { id: clearMessage; interval: 8500; onTriggered: { page.transactionMessage = ""; page.transactionStatus = "" } }
  Process {
    id: clearTransaction
    property string token
    command: ["bash", Packs.script, "clear-status", token]
    onExited: token = ""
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
