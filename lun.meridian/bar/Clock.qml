import QtQuick
import qs.Commons
import qs.Ui as Ui
import "../state"

// The date and the time, in the middle of the day line. A click opens the day.
Ui.WidgetButton {
  id: button
  required property var host

  bar: host.bar
  hasVisualContent: true
  labelVisible: false
  pressFeedbackButtons: Qt.NoButton
  fixedWidth: host.vertical ? host.barSize : Math.round(label.width) + Style.space(24)
  fixedHeight: host.vertical ? Math.round(label.height) + Style.space(16) : host.barSize
  onPressed: host.toggle()

  component Part: Text {
    textFormat: Text.PlainText
    color: button.foreground
    renderType: Text.NativeRendering
    font { family: Style.font.family; pixelSize: Style.font.subtitle; weight: Font.DemiBold; features: ({ tnum: 1 }) }
  }
  Grid {
    id: label
    anchors.centerIn: parent
    columns: button.host.vertical || !Prefs.date ? 1 : 2
    columnSpacing: Style.space(9)
    horizontalItemAlignment: Grid.AlignHCenter
    Part { visible: !button.host.vertical && Prefs.date; text: Meridian.now.toLocaleString(Meridian.locale, "ddd d MMM"); opacity: Math.max(0.68, Meridian.soft); font.weight: Font.Medium }
    Part { visible: button.host.vertical; text: Meridian.now.toLocaleString(Meridian.locale, "HH") }
    Part { text: Meridian.now.toLocaleString(Meridian.locale, button.host.vertical ? "mm" : "HH:mm") }
  }
}
