import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Icons.js" as Icons
import "../model/Pages.js" as Pages
import "../model/Settings.js" as Model

// The settings: its pages on the left, one of them on the right, and a search through all
// of them. There is nothing to confirm. What is chosen is on the screen at once, behind
// this card, and Ctrl+Z takes it back.
Item {
  id: view
  required property var host
  required property bool active
  readonly property var strings: host.strings
  property string page: "looks"
  readonly property int side: Style.space(212)
  readonly property int inset: Style.space(28)
  property bool modified: false
  property bool favorites: false
  property int limit: 14
  readonly property bool searching: modified || favorites || search.text.trim() !== ""
  implicitWidth: Style.space(940)
  implicitHeight: Style.space(738)

  function shown() {
    modified = false
    favorites = false
    search.text = ""
    if (Pages.all().indexOf(Meridian.page) >= 0) page = Meridian.page
    spot = Meridian.spot
    Meridian.page = ""; Meridian.spot = ""
    Meridian.cursor = null
    Meridian.samples = true
    keys.forceActiveFocus()
    Qt.callLater(begin)
    Qt.callLater(type)
  }
  // A page that is there to type in takes the letters from the start.
  function type() { if (!spot && special.item && special.item.type) special.item.type() }
  // Asked for while it is open already.
  Connections { target: Meridian; enabled: view.active; function onPageChanged() { if (Meridian.page) view.shown() } }
  function turn(to, name) { Meridian.cursor = null; favorites = false; modified = false; search.text = ""; page = to; spot = name || ""; keys.forceActiveFocus(); Qt.callLater(begin) }
  // At the top, or at the one setting that was asked for.
  property string spot: ""
  Timer { id: unlit; interval: 2200; onTriggered: view.spot = "" }
  function begin() {
    var found = null
    scroll.contentY = 0
    for (var i = 0; spot && i < rows.count; i++) { var group = rows.itemAt(i); if (group) found = group.named(spot) || found }
    if (spot && special.item && special.item.place) found = special.item.place(spot) || found
    keys.asked = found
    if (found) { reveal(found, true); unlit.restart() }
  }
  function reveal(item, middle) {
    if (!inside(item)) return
    var at = item.mapToItem(scroll.contentItem, 0, 0), most = Math.max(0, scroll.contentHeight - scroll.height), margin = Style.space(20)
    if (middle) scroll.contentY = Util.clamp(at.y - (scroll.height - item.height) / 2, 0, most)
    else if (at.y < scroll.contentY + margin) scroll.contentY = Util.clamp(at.y - margin, 0, most)
    else if (at.y + item.height > scroll.contentY + scroll.height - margin) scroll.contentY = Util.clamp(at.y + item.height - scroll.height + margin, 0, most)
  }
  function inside(item) { for (var up = item; up; up = up.parent) if (up === scroll.contentItem) return true; return false }
  Connections { target: Meridian; enabled: view.active; function onCursorChanged() { if (Meridian.cursor && !scroll.moving && !wheel.gliding) view.reveal(Meridian.cursor) } function onRest() { keys.forceActiveFocus() } }

  readonly property var here: Object.keys(Model.SHAPE).filter(function(name) { return Model.SHAPE[name].on.split("/")[0] === view.page })
  readonly property bool changedHere: here.some(function(name) { return Prefs.changed(name) })
  function words(name) {
    var shape = Model.SHAPE[name]
    return { title: strings.t("set." + name), more: [strings.t("set." + name + ".note", ""), strings.t("page." + shape.on.split("/")[0]), strings.t("page." + shape.on.split("/")[0] + ".about"), strings.t("group." + shape.on.replace("/", "."), "")].concat((shape.of || shape.pick || []).map(function(option) { return strings.t("opt." + name + "." + option, strings.t("opt." + option, "")) })).join(" ") }
  }
  // The bar's items are in Omarchy's own file, and have a way back of their own.
  readonly property var history: special.item && special.item.past ? special.item : Prefs
  readonly property var index: Model.searchIndex(words)
  readonly property var found: !searching ? [] : search.text.trim() ? Model.find(search.text, index) : Object.keys(Model.SHAPE)
  readonly property var hits: favorites ? Prefs.starred.filter(function(name) { return found.indexOf(name) >= 0 }) : modified ? found.filter(function(name) { return Prefs.changed(name) }) : found
  function startSearch() { limit = 14; scroll.contentY = 0; keys.asked = null }
  onModifiedChanged: startSearch()
  onFavoritesChanged: startSearch()

  Shortcut { sequences: ["Ctrl+Z"]; enabled: view.active; onActivated: view.history.undo() }
  Shortcut { sequences: ["Ctrl+Shift+Z", "Ctrl+Y"]; enabled: view.active; onActivated: view.history.redo() }
  Shortcut { sequences: ["Ctrl+F", "/"]; enabled: view.active && keys.activeFocus; onActivated: search.press() }

  Page {
    id: keys
    anchors.fill: parent
    entry: content
    onLeave: view.host.close()
    onTabRequested: function(direction) { var all = Pages.all(); view.turn(all[(all.indexOf(view.page) + direction + all.length) % all.length]) }

    // ---- the pages
    Field {
      id: search
      x: Style.space(14); y: Style.space(16)
      width: view.side - Style.space(14)
      icon: Icons.search
      hint: view.strings.t("settings.search")
      onTextChanged: view.startSearch()
      onMoved: function(by) { if (by > 0) { Meridian.rest(); keys.go(0, 1) } }
      onAccepted: { Meridian.rest(); keys.go(0, 1) }
      onDone: Meridian.rest()
      onEscaped: view.host.close()
    }
    Flickable {
      id: list
      anchors { left: parent.left; leftMargin: Style.space(14); top: search.bottom; topMargin: Style.space(8); bottom: feet.top; bottomMargin: Style.space(6) }
      width: view.side - Style.space(14)
      contentHeight: names.height
      Wheel { area: list }
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      Column {
        id: names
        width: parent.width
        Repeater {
          model: Pages.GROUPS
          Column {
            id: family
            required property var modelData
            required property int index
            width: parent.width
            Label { x: Style.space(12); height: Style.space(family.index ? 25 : 19); verticalAlignment: Text.AlignBottom; bottomPadding: Style.space(3); text: view.strings.t("pages." + family.modelData[0]); opacity: Meridian.faint; font { pixelSize: Style.font.caption; weight: Font.DemiBold } }
            Repeater {
              model: family.modelData[1]
              Press {
                id: tab
                required property string modelData
                readonly property bool on: view.page === modelData && !view.searching
                width: names.width
                height: Style.space(26)
                onPressed: { view.turn(modelData); Qt.callLater(view.type) }
                Rectangle { anchors.fill: parent; radius: Style.space(9); color: tab.on ? Meridian.accent : Commons.Color.popups.text; opacity: tab.on ? 0.20 : tab.held ? 0.07 : 0 }
                Icon { x: Style.space(12); anchors.verticalCenter: parent.verticalCenter; size: Style.space(15); text: Icons[Pages.SIGNS[tab.modelData]]; color: tab.on ? Meridian.accent : Commons.Color.popups.text; opacity: tab.on || pictured ? 1 : 0.7 }
                Label { anchors { left: parent.left; leftMargin: Style.space(38); right: parent.right; rightMargin: Style.space(6); verticalCenter: parent.verticalCenter } elide: Text.ElideRight; text: view.strings.t("page." + tab.modelData); font.weight: tab.on ? Font.DemiBold : Font.Normal; opacity: tab.on ? 1 : Math.max(0.8, Meridian.soft) }
              }
            }
          }
        }
      }
    }
    // The rest of the look is Omarchy's.
    Row {
      id: feet
      anchors { left: parent.left; leftMargin: Style.space(18); bottom: parent.bottom; bottomMargin: Style.space(14) }
      spacing: Style.space(8)
      Repeater {
        model: [["theme", Icons.palette], ["background", Icons.picture], ["omarchy", Icons.cog]]
        Press {
          id: foot
          required property var modelData
          width: Math.floor((view.side - Style.space(18) - Style.space(16)) / 3)
          height: Style.space(50)
          onPressed: { view.host.close(); modelData[0] === "omarchy" ? Meridian.menu("setup") : Meridian.act(modelData[0]) }
          Rectangle { anchors.fill: parent; radius: Style.space(11); color: Commons.Color.popups.text; opacity: foot.held ? 0.13 : 0.06 }
          Icon { anchors.horizontalCenter: parent.horizontalCenter; y: Style.space(9); size: Style.space(16); text: foot.modelData[1]; opacity: 0.85 }
          Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: Style.space(7) } width: Math.min(implicitWidth, parent.width - Style.space(2)); elide: Text.ElideRight; text: view.strings.t("settings." + foot.modelData[0]); opacity: Meridian.soft; font.pixelSize: Style.font.caption }
        }
      }
    }
    Rectangle { x: view.side + Style.space(14); width: 1; height: parent.height; color: Commons.Color.popups.text; opacity: 0.08 }

    // ---- the page
    Label {
      id: title
      x: view.side + Style.space(14) + view.inset
      y: Style.space(22)
      text: view.favorites ? view.strings.t("starred.title") : view.modified ? view.strings.t("settings.modified") : view.searching ? view.strings.t("settings.found") : view.strings.t("page." + view.page)
      font { pixelSize: Style.font.heading; weight: Font.DemiBold }
    }
    Label {
      id: about
      anchors { left: title.left; right: tools.left; rightMargin: Style.space(12); top: title.bottom; topMargin: Style.space(3) }
      elide: Text.ElideRight
      text: view.favorites && !view.hits.length ? view.strings.t("starred.hint") : view.searching ? view.hits.length ? view.strings.t("settings.found.about") : view.modified && !search.text.trim() ? view.strings.t("settings.defaults") : view.strings.t("settings.found.none").arg(search.text.trim()) : special.item && special.item.about || view.strings.t("page." + view.page + ".about")
      opacity: Meridian.soft
      font.pixelSize: Style.font.bodySmall
    }
    Row {
      id: tools
      anchors { right: parent.right; rightMargin: view.inset }
      y: Style.space(24)
      spacing: Style.space(6)
      Round { size: Style.space(34); icon: Icons.star; on: view.favorites; onPressed: { view.modified = false; view.favorites = !view.favorites } }
      Button_ { text: view.strings.t(view.modified ? "settings.back" : "settings.modified"); onPressed: { view.favorites = false; view.modified = !view.modified } }
      Button_ { visible: view.changedHere && !view.searching && view.page !== "looks"; text: view.strings.t("settings.reset"); onPressed: Prefs.reset(view.here) }
      Round { size: Style.space(34); icon: Icons.undo; iconSize: Style.space(15); enabled: view.history.past.length > 0; onPressed: view.history.undo() }
      Round {
        size: Style.space(34); icon: Icons.undo; iconSize: Style.space(15)
        transform: Scale { origin.x: Style.space(17); xScale: -1 }
        enabled: view.history.future.length > 0
        onPressed: view.history.redo()
      }
    }
    Flickable {
      id: scroll
      anchors { left: title.left; leftMargin: -Style.space(10); right: parent.right; rightMargin: view.inset - Style.space(10); top: about.bottom; topMargin: Style.space(14); bottom: parent.bottom; bottomMargin: 1 }
      contentHeight: content.height + Style.space(22)
      Wheel { id: wheel; area: scroll }
      clip: true
      boundsBehavior: Flickable.StopAtBounds
      Column {
        id: content
        x: Style.space(10)
        width: scroll.width - Style.space(20)
        // The parts of a page that no list could describe.
        Loader {
          id: special
          active: !view.searching
          visible: active && !!item
          width: parent.width
          sourceComponent: ({ day: dayStudio, controls: mixer, popup: indicator, looks: looks, sky: sky, launcher: pins, text: faces, icons: icons, logo: logo, items: items, cities: cities, keys: chords, bar: edge })[view.page] || null
        }
        Repeater {
          id: rows
          model: view.searching ? [] : Model.groups(view.page)
          Column {
            id: group
            required property var modelData
            required property int index
            width: content.width
            function named(name) { for (var i = 0; i < options.count; i++) if (options.itemAt(i).name === name) return options.itemAt(i); return null }
            Heading { text: view.strings.t("group." + view.page + "." + group.modelData[0], ""); first: !group.index && !special.visible }
            Repeater {
              id: options
              model: group.modelData[1]
              Option { required property string modelData; name: modelData; strings: view.strings; lit: view.spot === name; more: special.item && special.item.notes ? special.item.notes[name] || "" : "" }
            }
          }
        }
        Loader { active: view.page === "keys" && !view.searching; visible: active; width: parent.width; sourceComponent: ownKeys }
        Repeater {
          model: ScriptModel { values: view.hits.slice(0, view.limit) }
          Option { required property string modelData; name: modelData; strings: view.strings; placed: true; onLeave: view.turn(page, name) }
        }
        Button_ { visible: view.hits.length > view.limit; text: view.strings.t("settings.more"); onPressed: view.limit += 14 }
      }
    }
    Rectangle {
      visible: scroll.contentHeight > scroll.height
      anchors { right: parent.right; rightMargin: Style.space(6) }
      width: Style.space(4); radius: width / 2
      height: Math.max(Style.space(30), scroll.height * scroll.height / Math.max(1, scroll.contentHeight))
      y: scroll.y + (scroll.height - height) * scroll.contentY / Math.max(1, scroll.contentHeight - scroll.height)
      color: Commons.Color.popups.text
      opacity: 0.18
    }

    Component { id: dayStudio; DayPart { strings: view.strings } }
    Component { id: mixer; MixerPart { strings: view.strings } }
    Component {
      id: indicator
      Row {
        Button_ { text: view.strings.t("option.try"); onPressed: Osd.open(JSON.stringify({ icon: "volume", value: 68, duration: 2400 })) }
      }
    }
    Component { id: looks; LooksPart { strings: view.strings } }
    Component { id: sky; SkyPart { strings: view.strings } }
    Component { id: pins; PinsPart { strings: view.strings } }
    Component { id: faces; FacesPart { strings: view.strings } }
    Component { id: icons; IconsPart { strings: view.strings; host: view.host; active: view.active; dialogParent: view } }
    Component { id: logo; LogoPart { strings: view.strings } }
    Component {
      id: items
      ItemsPart {
        strings: view.strings
        active: view.active
        onTurn: function(to) { view.turn(to) }
        onInspect: function(item) { keys.asked = item; view.reveal(item, true) }
      }
    }
    Component { id: cities; CitiesPart { strings: view.strings; onDone: Meridian.rest(); onEscaped: view.host.close() } }
    Component { id: chords; KeysPart { strings: view.strings } }
    Component { id: ownKeys; OwnKeys { strings: view.strings; bound: special.item && special.item.bound || ({}) } }
    Component { id: edge; DisplayPart { strings: view.strings; edge: view.host.edge } }
  }
}
