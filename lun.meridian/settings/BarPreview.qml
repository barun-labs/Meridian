import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"

// A small, live map of the user's actual six bar regions. Selecting any chip opens its editor.
Item {
  id: root
  property var layout: ({})
  property string selectedSection: ""
  property int selectedAt: -1
  property string heading: ""
  property bool interactive: true
  property var strings
  property var labelFor
  property var detailFor
  property var styleFor
  signal selected(string section, int at)
  implicitHeight: Style.space(112)
  width: parent ? parent.width : 0

  function zone(names) {
    var out = []
    names.forEach(function(name) { (layout[name] || []).forEach(function(entry, at) { out.push({ section: name, at: at, entry: entry }) }) })
    return out
  }
  Rectangle { anchors.fill: parent; radius: Style.space(15); color: Look.card; border.width: 1; border.color: Look.rim }
  Label {
    x: Style.space(14); y: Style.space(8)
    text: root.heading || root.strings.t("items.preview.title")
    font { pixelSize: Style.font.bodySmall; weight: Font.DemiBold }
    opacity: Meridian.soft
  }
  Row {
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: Style.space(10); rightMargin: Style.space(10); bottomMargin: Style.space(10) }
    height: Style.space(72)
    spacing: Style.space(5)

    component Zone: Column {
      id: zoneBox
      property string title
      property var list: []
      property real share: 1
      readonly property int count: Math.max(1, Math.min(2, Math.floor((width + Style.space(4)) / Style.space(112))))
      readonly property var cards: {
        var shown = list.slice(0, count)
        if (root.selectedSection && root.selectedAt >= 0) {
          var found = list.findIndex(function(one) { return one.section === root.selectedSection && one.at === root.selectedAt })
          if (found >= count) shown = shown.slice(0, Math.max(0, count - 1)).concat([list[found]])
        }
        return shown
      }
      width: (parent.width - parent.spacing * 2) * share / 3.55
      height: parent.height
      spacing: Style.space(4)
      Label { text: zoneBox.title; opacity: Meridian.faint; font { pixelSize: Style.font.caption; weight: Font.DemiBold } }
      Flow {
        width: parent.width
        height: parent.height - Style.space(17)
        spacing: Style.space(4)
        clip: true
        Repeater {
          model: zoneBox.cards
          Press {
            id: chip
            required property var modelData
            readonly property var entry: modelData.entry
            readonly property bool on: root.selectedSection === modelData.section && root.selectedAt === modelData.at
            readonly property var look: root.styleFor ? root.styleFor(entry) : ({ treatment: "inherit", fill: 0, outline: 0, radius: 8 })
            width: Math.min(parent.width, Style.space(108))
            height: Style.space(30)
            enabled: root.interactive
            onPressed: root.selected(modelData.section, modelData.at)
            Rectangle {
              anchors.fill: parent
              radius: Style.space(chip.look.treatment === "capsule" ? chip.look.radius : 9)
              color: chip.on ? Util.alpha(Meridian.accent, chip.look.treatment === "capsule" ? Math.max(0.2, chip.look.fill / 100) : 0.2) : Commons.Color.popups.text
              opacity: chip.on ? 1 : 0.07
              border.width: Style.space(chip.on ? chip.look.outline : 0)
              border.color: Meridian.accent
            }
            Rectangle {
              visible: chip.look.treatment === "underline"
              anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: Style.space(8); rightMargin: Style.space(8); bottomMargin: Style.space(2) }
              height: Style.space(chip.look.outline > 0 ? chip.look.outline : 2)
              radius: height / 2
              color: Meridian.accent
            }
            Row {
              id: inside
              width: chip.width - Style.space(12)
              anchors.centerIn: parent
              spacing: Style.space(4)
              Label {
                id: name
                width: Math.max(Style.space(20), parent.width - (detail.visible ? detail.implicitWidth + parent.spacing : 0))
                text: root.labelFor ? root.labelFor(chip.entry) : chip.entry.part || chip.entry.id
                color: chip.on && chip.look.treatment === "capsule" ? Meridian.accentInk : Commons.Color.popups.text
                font { pixelSize: Style.font.caption; weight: Font.Medium }
                elide: Text.ElideRight
                maximumLineCount: 1
              }
              Label { id: detail; visible: text !== ""; width: Math.min(Style.space(42), implicitWidth); text: root.detailFor ? root.detailFor(chip.entry) : ""; color: Commons.Color.popups.text; opacity: 0.68; font.pixelSize: Style.font.caption; elide: Text.ElideRight; maximumLineCount: 1 }
            }
          }
        }
        Label { visible: zoneBox.list.length > zoneBox.cards.length; text: "+" + (zoneBox.list.length - zoneBox.cards.length); opacity: Meridian.soft; font.pixelSize: Style.font.caption; height: Style.space(30); verticalAlignment: Text.AlignVCenter }
        Label { visible: !zoneBox.list.length; text: root.strings.t("section.empty.short"); opacity: Meridian.faint; font.pixelSize: Style.font.caption }
      }
    }
    Zone { title: root.strings.t("items.preview.left"); list: root.zone(["left"]); share: 1.1 }
    Zone { title: root.strings.t("items.preview.center"); list: root.zone(["centerBegin", "center", "centerEnd"]); share: 1.45 }
    Zone { title: root.strings.t("items.preview.right"); list: root.zone(["right", "tray"]); share: 1 }
  }
}
