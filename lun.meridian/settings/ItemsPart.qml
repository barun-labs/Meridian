import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Icons.js" as Icons
import "../model/Items.js" as Items
import "../model/Settings.js" as Model

// What stands in the bar and where: dragged into place, or moved with Ctrl and the
// arrows, across every section and into the drawer of the tray. It is Omarchy's own
// layout that is changed, so its commands and other plugins see the same.
Column {
  id: page
  required property var strings
  required property bool active
  property var layout: null
  property var past: []
  property var future: []
  property string section: ""      // of the one picked, whose settings are shown below
  property int at: -1
  readonly property var entry: layout && section && layout[section][at] || null
  property string adding: ""       // the section something new goes into
  property string placement: ""
  property string pin: ""
  readonly property string located: pin && layout ? Items.SECTIONS.find(function(zone) {
    return page.layout[zone].some(function(item) { return item.id === Items.HOME && item.part === page.pin })
  }) || "" : ""
  function place(spot) {
    pin = /^pin:(focus|daylight|countdown|song|pulse)$/.test(spot) ? spot.slice(4) : ""
    return pin ? pinRow : null
  }
  function pinAt(zone) {
    if (!pin || !layout) return
    if (!located) become(Items.add(layout, zone, { id: Items.HOME, part: pin }))
    var index = layout[zone].findIndex(function(item) { return item.id === Items.HOME && item.part === page.pin })
    pin = ""
    pick(zone, index)
  }
  property var previousLayout: null
  property string gesture: ""
  property var gestureStart: null
  property bool gestureRecorded: false
  property var catalogue: []
  readonly property var styleDefaults: ({ treatment: Prefs.barItemTreatment, pad: Prefs.barItemPad, radius: Prefs.barItemRadius, fill: Prefs.barItemFill, outline: Prefs.barItemOutline, icon: Prefs.barItemIcon, gap: Prefs.barItemGap })
  readonly property var proposed: placement && layout ? Items.arrange(layout, placement) : layout
  readonly property var changeList: placement && layout ? Items.arrangementChanges(layout, proposed) : ({ added: [], moved: [] })
  spacing: Style.space(8)

  // ---- the file
  FileView { id: file; path: Quickshell.env("HOME") + "/.config/omarchy/shell.json"; watchChanges: true; printErrors: false; onFileChanged: reload(); onLoaded: page.take() }
  function take() { var next = Items.read(file.text()); if (next && !save.running && !writer.running && !Model.same(next, layout)) { past = []; future = []; layout = next; section = ""; at = -1 } }
  Timer { id: save; interval: 500; onTriggered: { if (page.gesture !== "") { restart(); return }; writer.command = ["bash", Meridian.path(Qt.resolvedUrl("items.sh")), JSON.stringify(page.layout)]; writer.running = true } }
  Process { id: writer; onExited: file.reload() }
  onActiveChanged: if (!active) { if (gesture !== "") endGesture(true); if (save.running) { save.stop(); save.triggered() } }
  Component.onDestruction: if (save.running) { save.stop(); Quickshell.execDetached(["bash", Meridian.path(Qt.resolvedUrl("items.sh")), JSON.stringify(gesture !== "" && gestureStart ? gestureStart : layout)]) }
  Process { running: true; command: ["omarchy-plugin-catalog"]; stdout: StdioCollector { onStreamFinished: { try { page.catalogue = JSON.parse(text) } catch (error) {} } } }

  function become(next, grouped) {
    if (Model.same(next, layout)) return
    if (grouped && grouped === gesture) {
      if (!gestureRecorded) { past = past.slice(-39).concat([gestureStart]); gestureRecorded = true }
    } else past = past.slice(-39).concat([layout])
    future = []; layout = next; save.restart()
  }
  function beginGesture(name) { gesture = "item-" + section + "-" + at + "-" + name; gestureStart = layout; gestureRecorded = false }
  function endGesture(canceled) {
    if (canceled && gestureRecorded) {
      layout = gestureStart
      past = past.length && Model.same(past[past.length - 1], gestureStart) ? past.slice(0, -1) : past
      save.restart()
    }
    gesture = ""; gestureStart = null; gestureRecorded = false
  }
  function recall(next) { layout = next; section = ""; at = -1; adding = ""; save.restart() }
  function undo() { if (!past.length) return; future = future.concat([layout]); recall(past[past.length - 1]); past = past.slice(0, -1) }
  function redo() { if (!future.length) return; past = past.concat([layout]); recall(future[future.length - 1]); future = future.slice(0, -1) }
  function set(some) { if (entry) become(Items.change(layout, section, at, some)) }
  function style(key) { return Items.styleValue(entry, key, styleDefaults[key]) }
  function setStyle(key, value) { if (entry && entry.id === Items.HOME) become(Items.changeStyle(layout, section, at, key, value), gesture) }
  function resetStyle(key) { if (entry && entry.id === Items.HOME) become(Items.changeStyle(layout, section, at, key, null)) }
  function applyPlacement() { if (!placement || !layout) return; var next = proposed; if (Model.same(next, layout)) { placement = ""; return }; previousLayout = layout; become(next); placement = "" }
  function restorePrevious() { if (!previousLayout) return; var prior = previousLayout; previousLayout = null; become(prior) }
  signal inspect(Item item)
  function pick(name, index) {
    adding = ""; section = name; at = index
    Qt.callLater(function() { if (page.entry) page.inspect(inspector) })
  }
  function remove(name, index) { section = ""; at = -1; become(Items.without(layout, name, index)) }
  function carry(name, index, by) { var next = Items.carry(layout, name, index, by); become(next.layout); section = next.section; at = next.at; adding = ""; Qt.callLater(function() { var row = rows.itemAt(Items.SECTIONS.indexOf(next.section)); Meridian.cursor = row ? row.chip(next.at) : null }) }

  function title(entry) {
    if (entry.id !== Items.HOME) { var known = catalogue.filter(function(plugin) { return plugin.id === entry.id })[0]; return known && known.barWidget && known.barWidget.displayName || entry.id }
    if (entry.part !== "own") return strings.t("part." + entry.part, String(entry.part || entry.id))
    var app = entry.app ? DesktopEntries.byId(entry.app) : null
    return String(app ? app.name : entry.text || (entry.act ? strings.t("act." + entry.act) : entry.run) || strings.t("part.own")).slice(0, 40)
  }
  function tells(entry) {
    if (entry.id === Items.HOME) return strings.t("part." + entry.part + ".about", "")
    var known = catalogue.filter(function(plugin) { return plugin.id === entry.id })[0]
    return known ? String(known.barWidget && known.barWidget.description || known.description || "").slice(0, 200) : ""
  }
  function detail(entry) {
    if (!entry) return ""
    if (entry.id !== Items.HOME) return ""
    switch (entry.part) {
    case "clock": return Meridian.clockText(Meridian.minute)
    case "focus": return Focus.active ? Focus.display : strings.t("bar.focus.ready")
    case "daylight": return !Meridian.here ? strings.t("bar.daylight.location") : Meridian.sunTimes.rise === null ? strings.t(Meridian.height > 0 ? "bar.daylight.polarDay" : "bar.daylight.polarNight") : strings.t(Meridian.minute < Meridian.sunTimes.rise || Meridian.minute >= Meridian.sunTimes.set ? "sunrise" : "sunset")
    case "countdown": return Countdown.text
    case "song": return Prefs.presentation ? strings.t("media.private") : Controls.player ? String(Controls.player.trackTitle || Controls.player.identity || "") : strings.t("bar.song.idle")
    case "pulse": return Math.round(Load.cpuNow * 100) + "% CPU"
    case "status": return Controls.muted ? strings.t("muted") : strings.t("bar.status.ready")
    case "spaces": return "1 · 2 · 3"
    default: return ""
    }
  }
  function placementChanges() {
    var lines = []
    changeList.moved.forEach(function(move) { lines.push(strings.t("items.placement.move").arg(strings.t("part." + move.part)).arg(strings.t("section." + move.from)).arg(move.fromAt + 1).arg(strings.t("section." + move.to)).arg(move.toAt + 1)) })
    changeList.added.forEach(function(one) { lines.push(strings.t("items.placement.add").arg(strings.t("part." + one.part)).arg(strings.t("section." + one.section))) })
    return lines.join("\n") || strings.t("items.placements.noChanges")
  }

  Column {
    id: pinRow
    visible: page.pin !== "" && !!page.layout
    width: parent.width
    spacing: Style.space(6)
    Heading {
      text: !page.pin ? "" : page.located
        ? page.strings.t("day.pinned").arg(page.strings.t("part." + page.pin)).arg(page.strings.t("section." + page.located))
        : page.strings.t("day.pin").arg(page.strings.t("part." + page.pin))
    }
    Flow {
      width: parent.width
      spacing: Style.space(6)
      Repeater {
        model: !pinRow.visible ? [] : page.located ? [page.located] : Items.SECTIONS
        Button_ {
          required property string modelData
          text: page.strings.t(page.located ? "day.bar.edit" : "section." + modelData)
          onPressed: page.pinAt(modelData)
        }
      }
    }
  }
  BarPreview {
    width: page.width
    layout: page.layout || ({})
    selectedSection: page.section
    selectedAt: page.at
    strings: page.strings
    labelFor: function(entry) { return page.title(entry) }
    detailFor: function(entry) { return page.detail(entry) }
    styleFor: function(entry) { return Items.styled(entry, page.styleDefaults) }
    onSelected: function(section, at) { page.pick(section, at) }
  }

  // Placements are previews until Apply. They only move Meridian parts; shell plugins,
  // custom commands and dividers retain their entries and configuration.
  Column {
    width: page.width
    spacing: Style.space(7)
    Row {
      width: parent.width
      spacing: Style.space(8)
      Column {
        width: parent.width - placementTools.width - Style.space(8)
        spacing: Style.space(3)
        Label { text: page.strings.t("items.placements.title"); font.weight: Font.DemiBold }
        Label { width: parent.width; text: page.strings.t("items.placements.about"); wrapMode: Text.WordWrap; opacity: Meridian.soft; font.pixelSize: Style.font.bodySmall }
      }
      Row {
        id: placementTools
        spacing: Style.space(6)
        Button_ { visible: page.placement !== ""; text: page.strings.t("items.placements.apply"); onPressed: page.applyPlacement() }
        Button_ { visible: !!page.previousLayout; text: page.strings.t("items.placements.restore"); onPressed: page.restorePrevious() }
      }
    }
    Flow {
      width: parent.width
      spacing: Style.space(6)
      Repeater {
        model: Object.keys(Items.ARRANGEMENTS)
        Press {
          required property string modelData
          enabled: !!page.layout
          width: name.implicitWidth + Style.space(24)
          height: Style.space(30)
          onPressed: page.placement = page.placement === modelData ? "" : modelData
          Rectangle { anchors.fill: parent; radius: Style.space(10); color: page.placement === modelData ? Util.alpha(Meridian.accent, 0.28) : Commons.Color.popups.text; opacity: page.placement === modelData ? 1 : held ? 0.16 : 0.08; border.width: page.placement === modelData ? 1 : 0; border.color: Meridian.accent }
          Label { id: name; anchors.centerIn: parent; text: page.strings.t("items.placement." + modelData); color: page.placement === modelData ? Meridian.accentInk : Commons.Color.popups.text; font { pixelSize: Style.font.bodySmall; weight: Font.Medium } }
        }
      }
    }
    BarPreview {
      visible: page.placement !== ""
      width: page.width
      heading: page.strings.t("items.placement.preview").arg(page.strings.t("items.placement." + page.placement))
      layout: page.proposed || ({})
      selectedSection: ""
      selectedAt: -1
      interactive: false
      strings: page.strings
      labelFor: function(entry) { return page.title(entry) }
      detailFor: function(entry) { return page.detail(entry) }
      styleFor: function(entry) { return Items.styled(entry, page.styleDefaults) }
    }
    Label {
      visible: page.placement !== ""
      width: parent.width
      wrapMode: Text.WordWrap
      text: page.placementChanges()
      opacity: Meridian.soft
      font.pixelSize: Style.font.bodySmall
    }
  }

  // ---- dragging: { section, at, dx, dy, to, index }
  property var drag: null
  function pull(name, index, chip, x, y) {
    var at = chip.mapToItem(page, x, y), best = null
    for (var i = 0; i < rows.count; i++) {
      var row = rows.itemAt(i), top = row.mapToItem(page, 0, 0).y, off = at.y < top ? top - at.y : at.y > top + row.height ? at.y - top - row.height : 0
      if (!best || off < best.off) best = { off: off, row: row }
    }
    var fits = Items.fits(layout[name][index], best.row.modelData)
    drag = { section: name, at: index, dx: x, dy: y, to: fits ? best.row.modelData : "", index: fits ? best.row.slot(at.x, at.y) : -1 }
  }
  function drop() {
    var last = drag
    drag = null
    if (!last || !last.to) return
    section = ""; at = -1
    become(Items.move(layout, last.section, last.at, last.to, last.index))
  }

  Repeater {
    id: rows
    model: Items.SECTIONS
    Item {
      id: row
      required property string modelData
      readonly property var list: page.layout ? page.layout[modelData] : []
      readonly property bool aimed: !!page.drag && page.drag.to === modelData
      function chip(at) { return chips.itemAt(at) }
      // The place among them that a point is at.
      function slot(x, y) {
        for (var i = 0; i < chips.count; i++) { var one = chips.itemAt(i), at = one.mapFromItem(page, x, y); if (at.y < -Style.space(3) || at.y <= one.height + Style.space(3) && at.x < one.width / 2) return i }
        return chips.count
      }
      z: page.drag && page.drag.section === modelData ? 1 : 0
      width: page.width
      height: Math.max(Style.space(44), flow.height + Style.space(14))
      Rectangle { anchors.fill: parent; radius: Style.space(12); color: row.aimed ? Meridian.accent : Commons.Color.popups.text; opacity: row.aimed ? 0.14 : 0.045 }
      Label { x: Style.space(14); y: Style.space(14); width: Style.space(112); elide: Text.ElideRight; text: page.strings.t("section." + row.modelData); opacity: Meridian.soft; font { pixelSize: Style.font.bodySmall; weight: Font.DemiBold } }
      Flow {
        id: flow
        anchors { left: parent.left; leftMargin: Style.space(130); right: more.left; rightMargin: Style.space(8) }
        y: Style.space(7)
        spacing: Style.space(6)
        Repeater {
          id: chips
          model: row.list.length
          Press {
            id: chip
            required property int index
            readonly property var one: row.list[index] || ({ id: "" })
            readonly property bool on: page.section === row.modelData && page.at === index
            readonly property bool lifted: !!page.drag && page.drag.section === row.modelData && page.drag.at === index
            readonly property string sign: one.id !== Items.HOME ? "" : one.part === "own" ? one.sign || (one.app ? "" : Icons.star) : ({ mark: Icons.mark, spaces: Icons.spaces, title: Icons.letters, clock: Icons.clock, pulse: Icons.pulse, status: Icons.tune, song: Icons.music, focus: Icons.rocket, daylight: Icons.daylight, countdown: Icons.calendar, divider: Icons.minus })[one.part] || ""
            movable: true
            buttons: Qt.LeftButton | Qt.RightButton
            width: inside.width + Style.space(22)
            height: Style.space(30)
            z: lifted ? 1 : 0
            onPressed: function(button) { button === Qt.RightButton ? page.remove(row.modelData, index) : page.pick(on ? "" : row.modelData, on ? -1 : index) }
            onPulled: function(x, y) { page.pull(row.modelData, index, chip, x, y) }
            onDropped: page.drop()
            function carry(by) { page.carry(row.modelData, index, by) }
            function away() { page.remove(row.modelData, index) }
            Item {
              // Goes with the pointer while it is dragged. The chip itself stays and listens.
              x: chip.lifted ? page.drag.dx - chip.width / 2 : 0
              y: chip.lifted ? page.drag.dy - chip.height / 2 : 0
              width: chip.width; height: chip.height
              Rectangle { visible: chip.lifted; anchors.fill: parent; radius: Style.space(10); color: Meridian.palette.ground; border { width: 1; color: Meridian.accent } }
              Rectangle { anchors.fill: parent; radius: Style.space(10); color: chip.on ? Meridian.accent : Commons.Color.popups.text; opacity: chip.on ? 1 : chip.held ? 0.17 : 0.10 }
              Row {
                id: inside
                anchors.centerIn: parent
                spacing: Style.space(6)
                AppIcon { visible: chip.one.part === "own" && !!chip.one.app; anchors.verticalCenter: parent.verticalCenter; size: Style.space(17); readonly property var entry: visible ? DesktopEntries.byId(chip.one.app) : null; icon: entry ? entry.icon : ""; app: chip.one.app || "" }
                Icon { visible: chip.sign !== ""; anchors.verticalCenter: parent.verticalCenter; size: Style.space(14); text: chip.sign; plain: chip.on; color: chip.on ? Meridian.accentInk : Commons.Color.popups.text; opacity: chip.on || pictured ? 1 : 0.75 }
                Label { anchors.verticalCenter: parent.verticalCenter; text: page.title(chip.one); color: chip.on ? Meridian.accentInk : Commons.Color.popups.text; font { pixelSize: Style.font.bodySmall; weight: Font.Medium } }
              }
            }
            // Where the dragged one would go.
            Rectangle { visible: row.aimed && page.drag.index === chip.index; x: -Style.space(4); width: Style.space(2); height: parent.height; radius: 1; color: Meridian.accent }
            Rectangle { visible: row.aimed && page.drag.index === row.list.length && chip.index === row.list.length - 1; x: parent.width + Style.space(2); width: Style.space(2); height: parent.height; radius: 1; color: Meridian.accent }
          }
        }
      }
      Label { visible: !row.list.length; x: Style.space(130); anchors.verticalCenter: parent.verticalCenter; text: page.strings.t("section.empty"); opacity: Meridian.faint; font.pixelSize: Style.font.bodySmall }
      Round { id: more; anchors { right: parent.right; rightMargin: Style.space(8); verticalCenter: parent.verticalCenter } size: Style.space(28); iconSize: Style.space(12); icon: Icons.plus; on: page.adding === row.modelData; onPressed: { page.section = ""; page.at = -1; page.adding = on ? "" : row.modelData } }
    }
  }
  Label { visible: !page.adding && !page.entry; width: parent.width; topPadding: Style.space(4); wrapMode: Text.WordWrap; text: page.strings.t("items.hint"); opacity: Meridian.soft; font.pixelSize: Style.font.bodySmall }

  // ---- something new
  Loader {
    active: page.adding !== ""
    visible: active
    width: parent.width
    sourceComponent: Column {
      spacing: Style.space(8)
      topPadding: Style.space(6)
      readonly property var offers: Items.offers(page.layout, page.catalogue, function(part) { return page.strings.t("part." + part) }, function(part) { return page.strings.t("part." + part + ".about", "") }).filter(function(offer) { var typed = filter.text.trim().toLowerCase(); return !typed || (offer.name + " " + offer.about).toLowerCase().indexOf(typed) >= 0 }).filter(function(offer) { return Items.fits(offer, page.adding) })
      function put(offer) {
        var entry = { id: offer.id }, section = page.adding
        if (offer.part) entry.part = offer.part
        page.become(Items.add(page.layout, section, entry))
        if (offer.part === "own" || offer.id === "omarchy.spacer") page.pick(section, page.layout[section].length - 1)
        Meridian.rest()
      }
      Field { id: filter; width: parent.width; icon: Icons.search; hint: page.strings.t("items.find").arg(page.strings.t("section." + page.adding)); onAccepted: if (parent.offers.length) parent.put(parent.offers[0]); onDone: Meridian.rest(); onEscaped: { page.adding = ""; Meridian.rest() } }
      Grid {
        columns: 2
        spacing: Style.space(8)
        Repeater {
          model: parent.parent.offers
          Press {
            id: offer
            required property var modelData
            width: Math.floor((page.width - Style.space(8)) / 2)
            height: Style.space(50)
            onPressed: parent.parent.put(modelData)
            Rectangle { anchors.fill: parent; radius: Style.space(12); color: Commons.Color.popups.text; opacity: offer.held ? 0.13 : 0.06 }
            Label { x: Style.space(14); y: Style.space(8); width: parent.width - Style.space(50); elide: Text.ElideRight; text: offer.modelData.name; font.weight: Font.DemiBold }
            Label { x: Style.space(14); y: Style.space(27); width: parent.width - Style.space(50); elide: Text.ElideRight; text: offer.modelData.about; opacity: Meridian.soft; font.pixelSize: Style.font.caption }
            Icon { anchors { right: parent.right; rightMargin: Style.space(14); verticalCenter: parent.verticalCenter } size: Style.space(13); text: Icons.plus; opacity: offer.held ? 1 : 0.45 }
          }
        }
      }
    }
  }

  // ---- the one picked
  Loader {
    id: inspector
    active: !!page.entry
    visible: active
    width: parent.width
    sourceComponent: Column {
      topPadding: Style.space(6)
      Setting {
        title: page.entry ? page.title(page.entry) : ""
        note: page.entry ? page.tells(page.entry) : ""
        Row {
          spacing: Style.space(8)
          readonly property string about: page.entry && page.entry.id === Items.HOME ? Items.PARTS[page.entry.part] || "" : ""
          Button_ { visible: parent.about !== ""; text: page.strings.t("settings.open"); onPressed: page.turn(parent.about) }
          Button_ { text: page.strings.t("items.remove"); onPressed: page.remove(page.section, page.at) }
        }
      }
      Setting {
        visible: !!page.entry && page.entry.id === "omarchy.spacer"
        title: page.strings.t("items.space")
        Dial { value: page.entry && page.entry.size !== undefined ? page.entry.size : 12; from: 0; to: 200; step: 4; text: page.strings.t("unit.px").arg(Commons.I18n.formatNumber(value)); onMoved: function(value) { page.set({ size: value }) } }
      }
      Setting {
        visible: !!page.entry && page.entry.id === Items.HOME && page.entry.part !== "divider"
        wide: true
        title: page.strings.t("items.style")
        note: page.strings.t("items.style.about")
        Chips {
          width: parent.width
          options: Items.TREATMENTS.map(function(name) { return [name, page.strings.t("items.treatment." + name)] })
          value: page.style("treatment")
          onChosen: function(value) { page.setStyle("treatment", value) }
        }
      }
      Setting {
        visible: !!page.entry && page.entry.id === Items.HOME && page.entry.part !== "divider"
        title: page.strings.t("items.style.pad")
        changed: !!page.entry && page.entry.pad !== undefined
        onReset: page.resetStyle("pad")
        Dial { value: page.style("pad"); from: 0; to: 24; step: 1; text: page.style("pad") + " px"; onStarted: page.beginGesture("pad"); onMoved: function(value) { page.setStyle("pad", value) }; onEnded: function(canceled) { page.endGesture(canceled) } }
      }
      Setting {
        visible: !!page.entry && page.entry.id === Items.HOME && page.entry.part !== "divider"
        title: page.strings.t("items.style.radius")
        changed: !!page.entry && page.entry.radius !== undefined
        onReset: page.resetStyle("radius")
        Dial { value: page.style("radius"); from: 0; to: 30; step: 1; text: page.style("radius") + " px"; onStarted: page.beginGesture("radius"); onMoved: function(value) { page.setStyle("radius", value) }; onEnded: function(canceled) { page.endGesture(canceled) } }
      }
      Setting {
        visible: !!page.entry && page.entry.id === Items.HOME && page.entry.part !== "divider"
        title: page.strings.t("items.style.fill")
        changed: !!page.entry && page.entry.fill !== undefined
        onReset: page.resetStyle("fill")
        Dial { value: page.style("fill"); from: 0; to: 100; step: 1; text: page.style("fill") + "%"; onStarted: page.beginGesture("fill"); onMoved: function(value) { page.setStyle("fill", value) }; onEnded: function(canceled) { page.endGesture(canceled) } }
      }
      Setting {
        visible: !!page.entry && page.entry.id === Items.HOME && page.entry.part !== "divider"
        title: page.strings.t("items.style.outline")
        changed: !!page.entry && page.entry.outline !== undefined
        onReset: page.resetStyle("outline")
        Dial { value: page.style("outline"); from: 0; to: 4; step: 1; text: page.style("outline") + " px"; onStarted: page.beginGesture("outline"); onMoved: function(value) { page.setStyle("outline", value) }; onEnded: function(canceled) { page.endGesture(canceled) } }
      }
      Setting {
        visible: !!page.entry && page.entry.id === Items.HOME && page.entry.part !== "divider"
        title: page.strings.t("items.style.icon")
        changed: !!page.entry && page.entry.icon !== undefined
        onReset: page.resetStyle("icon")
        Dial { value: page.style("icon"); from: 10; to: 32; step: 1; text: page.style("icon") + " px"; onStarted: page.beginGesture("icon"); onMoved: function(value) { page.setStyle("icon", value) }; onEnded: function(canceled) { page.endGesture(canceled) } }
      }
      Setting {
        visible: !!page.entry && page.entry.id === Items.HOME && page.entry.part !== "divider"
        title: page.strings.t("items.style.gap")
        changed: !!page.entry && page.entry.gap !== undefined
        onReset: page.resetStyle("gap")
        Dial { value: page.style("gap"); from: 0; to: 20; step: 1; text: page.style("gap") + " px"; onStarted: page.beginGesture("gap"); onMoved: function(value) { page.setStyle("gap", value) }; onEnded: function(canceled) { page.endGesture(canceled) } }
      }
      Loader {
        // Made anew for each button, whose fields start with what it has.
        id: editor
        readonly property string which: page.entry && page.entry.id === Items.HOME && page.entry.part === "own" ? page.section + page.at : ""
        width: parent.width
        sourceComponent: which ? button : null
        onWhichChanged: { active = false; active = true }
      }
    }
  }
  signal turn(string to)

  // ---- a button of one's own
  Component {
    id: button
    Column {
      id: own
      readonly property var entry: page.entry || ({})
      property string kind: entry.app ? "app" : entry.run ? "run" : "act"
      property bool choosing: false
      Setting {
        title: page.strings.t("own.does")
        Choice { options: [["act", page.strings.t("own.act")], ["app", page.strings.t("own.app")], ["run", page.strings.t("own.run")]]; value: own.kind; onChosen: function(value) { own.kind = value; page.set({ app: "", run: "", act: "" }) } }
      }
      Chips { visible: own.kind === "act"; width: parent.width; bottomPadding: Style.space(8); options: Model.ACTS.filter(function(act) { return act !== "nothing" }).map(function(act) { return [act, page.strings.t("act." + act)] }); value: own.entry.act || ""; onChosen: function(value) { page.set({ act: value, app: "", run: "" }) } }
      AppPicker { visible: own.kind === "app"; width: parent.width; bottomPadding: Style.space(8); strings: page.strings; value: own.entry.app || ""; onChosen: function(id) { page.set({ app: id, act: "", run: "" }) } }
      Field { visible: own.kind === "run"; width: parent.width; maximumLength: 500; keeps: true; hint: page.strings.t("own.run.hint"); Component.onCompleted: text = own.entry.run || ""; onTextChanged: if (typing) page.set({ run: text.trim(), act: "", app: "" }); onAccepted: Meridian.rest(); onDone: Meridian.rest(); onEscaped: Meridian.rest() }
      Setting {
        title: page.strings.t("own.words")
        Field { width: Style.space(220); implicitHeight: Style.space(34); keeps: true; hint: page.strings.t("own.words.none"); Component.onCompleted: text = own.entry.text || ""; onTextChanged: if (typing) page.set({ text: text }); onAccepted: Meridian.rest(); onDone: Meridian.rest(); onEscaped: Meridian.rest() }
      }
      Setting {
        visible: own.kind !== "app"
        title: page.strings.t("own.sign")
        Row {
          spacing: Style.space(8)
          Round { size: Style.space(34); iconSize: Style.space(17); icon: own.entry.sign || Icons.star; on: own.choosing; onPressed: own.choosing = !own.choosing }
          Button_ { visible: !!own.entry.sign; text: page.strings.t("own.sign.none"); onPressed: page.set({ sign: "" }) }
        }
      }
      SignPicker { visible: own.choosing && own.kind !== "app"; width: parent.width; bottomPadding: Style.space(8); strings: page.strings; value: own.entry.sign || ""; onChosen: function(sign) { page.set({ sign: sign }) } }
    }
  }
}
