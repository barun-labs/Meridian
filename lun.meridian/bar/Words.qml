import QtQuick
import qs.Commons
import "../state"

// Text in the bar, in the size and weight chosen for it.
Text {
  textFormat: Text.PlainText
  font { family: Style.font.family; pixelSize: Look.barFont; weight: Look.barWeight; features: ({ tnum: 1 }) }
  renderType: Text.NativeRendering
}
