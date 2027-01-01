import QtQuick
import qs.Commons
import "../kit"
import "../state"

Column {
  id: page
  required property var strings
  readonly property var layouts: [
    ["basic", "tiles switches levels song foot", 404, 4, 42, 12, true, "sky"],
    ["compact", "switches levels foot", 354, 5, 32, 6, false, "flat"],
    ["mixer", "song levels tiles foot", 452, 4, 44, 14, true, "blocks"],
    ["grid", "switches tiles levels foot", 520, 3, 56, 18, true, "flat"]
  ]
  spacing: Style.space(10)
  Heading { first: true; text: page.strings.t("controls.layouts") }
  Flow {
    width: page.width
    spacing: Style.space(6)
    Repeater {
      model: page.layouts
      Button_ {
        required property var modelData
        text: page.strings.t("controls." + modelData[0])
        onPressed: Prefs.change({ controlParts: modelData[1], controlWidth: modelData[2], controlRow: modelData[3],
          controlSize: modelData[4], controlGap: modelData[5], controlLabels: modelData[6], levelStyle: modelData[7] })
      }
    }
  }
}
