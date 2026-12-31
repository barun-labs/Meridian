import QtQuick
import Quickshell
import qs.Commons
import qs.Commons as Commons
import "../state"
import "../model/Settings.js" as Model
import "../model/Sky.js" as Sky

// A small desktop with a look on: its bar and its line, two windows and a panel.
Rectangle {
  id: desk
  property var look
  readonly property var v: Prefs.lookParts === Model.SHAPE.lookParts.start ? Model.clean(look) : Model.dressed(Prefs.values, look || {}, Prefs.lookParts)
  readonly property var sky: Sky.painted(Meridian.palette, Meridian.themeSky, v)
  readonly property bool apart: v.barShape !== "edge"
  readonly property real gap: ({ omarchy: 4, none: 0, small: 2, medium: 5, large: 8 })[v.winGaps]
  readonly property real high: Math.max(7, v.barSize * 0.32)
  readonly property color shade: v.accentMode === "hour" ? Sky.accent(Meridian.palette, sky, Meridian.height)
    : Meridian.colour(v.accentMode === "solar" && Meridian.height < -0.01454 ? v.nightAccent : v.accent, Meridian.palette.accent)
  readonly property color lineInk: v.lineColor === "accent" ? shade : Meridian.palette.ink
  readonly property color ground: Meridian.colour(v.barColor, Meridian.palette.ground)
  anchors { fill: parent; margins: Style.space(8); bottomMargin: Style.space(8) }
  radius: Style.space(9)
  clip: true
  color: Util.mix(Meridian.palette.ground, Meridian.palette.accent, 0.25)
  Image { anchors.fill: parent; source: Util.fileUrl(Quickshell.env("HOME") + "/.local/state/omarchy/current/background"); sourceSize.width: 320; fillMode: Image.PreserveAspectCrop; asynchronous: true }
  Rectangle {
    anchors.fill: parent
    opacity: desk.v.skyNight === "theme" ? 0.15 : 0.65
    gradient: Gradient {
      GradientStop { position: 0; color: desk.sky.night }
      GradientStop { position: 0.55; color: desk.sky.dusk }
      GradientStop { position: 0.85; color: desk.sky.rose }
      GradientStop { position: 1; color: desk.sky.gold }
    }
  }
  Item {
    id: strip
    x: desk.apart ? 5 : 0; y: desk.apart ? 4 : 0
    width: parent.width - x * 2; height: desk.high
    component Ground: Rectangle { height: parent.height; radius: desk.apart ? Math.min(height / 2, desk.v.barCorners * 0.35) : 0; color: Util.alpha(desk.ground, desk.v.barGround === "clear" ? 0 : desk.v.barGround === "solid" ? 1 : 0.72) }
    Ground { visible: desk.v.barShape !== "islands"; width: parent.width }
    Ground { visible: desk.v.barShape === "islands"; width: parent.width * 0.32 }
    Ground { visible: desk.v.barShape === "islands"; x: parent.width * 0.41; width: parent.width * 0.18 }
    Ground { visible: desk.v.barShape === "islands"; x: parent.width - width; width: parent.width * 0.22 }
    Row {
      x: 6; anchors.verticalCenter: parent.verticalCenter; spacing: 3
      Repeater { model: 5; Rectangle { required property int index; width: Math.max(2.5, desk.high * (desk.v.workspaces === "apps" ? 0.52 : 0.3)); height: width; radius: desk.v.workspaces === "apps" ? width * 0.3 : width / 2; color: index === 1 ? desk.shade : Meridian.palette.ink; opacity: index === 1 ? 1 : 0.55 } }
    }
    Rectangle { anchors.centerIn: parent; width: 18; height: 3; radius: 1.5; color: Meridian.palette.ink; opacity: 0.9 }
    Row { anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter } spacing: 3; Repeater { model: 3; Rectangle { width: 3; height: 3; radius: 1.5; color: Meridian.palette.ink; opacity: 0.7 } } }
  }
  Rectangle {
    visible: desk.v.line
    y: strip.y + strip.height - (desk.apart ? height : 0); x: strip.x + (desk.apart ? 5 : 0); width: strip.width - (desk.apart ? 10 : 0); height: Math.max(1, desk.v.lineWidth * 0.7)
    gradient: Gradient {
      orientation: Gradient.Horizontal
      GradientStop { position: 0; color: desk.v.lineColor === "sky" ? desk.sky.night : desk.lineInk }
      GradientStop { position: 0.28; color: desk.v.lineColor === "sky" ? desk.sky.rose : desk.lineInk }
      GradientStop { position: 0.5; color: desk.v.lineColor === "sky" ? desk.sky.day : desk.lineInk }
      GradientStop { position: 0.75; color: desk.v.lineColor === "sky" ? desk.sky.gold : desk.lineInk }
      GradientStop { position: 1; color: desk.v.lineColor === "sky" ? desk.sky.dusk : desk.lineInk }
    }
  }
  Repeater {
    model: 2
    Rectangle {
      required property int index
      readonly property real top_: strip.y + strip.height + desk.gap + 2
      x: desk.gap + index * (width + desk.gap); y: top_
      width: (desk.width - desk.gap * 3) / 2; height: desk.height - top_ - desk.gap
      radius: desk.v.winCorners * 0.32
      color: Util.alpha(Meridian.palette.ground, 0.78)
      opacity: index ? 1 - desk.v.winDim / 100 * 2 : 1
      border { width: desk.v.winBorder ? Math.max(1, desk.v.winBorder * 0.5) : 0; color: index ? Util.alpha(Meridian.palette.ink, 0.25) : desk.shade }
    }
  }
  Rectangle {
    anchors.horizontalCenter: parent.horizontalCenter
    y: strip.y + strip.height + 7; width: parent.width * 0.52; height: parent.height * 0.55
    radius: desk.v.corners * 0.32
    color: Util.alpha(Meridian.palette.ground, Math.max(0.5, desk.v.glass / 100))
    border { width: 1; color: Util.alpha(Meridian.palette.ink, 0.1 + desk.v.outline / 200) }
    Rectangle {
      anchors { fill: parent; margins: 1 }
      radius: parent.radius
      opacity: Math.min(0.95, desk.v.hourLight / 190)
      gradient: Gradient {
        GradientStop { position: 0; color: desk.sky.night }
        GradientStop { position: 0.33; color: desk.sky.dusk }
        GradientStop { position: 0.57; color: desk.sky.rose }
        GradientStop { position: 0.75; color: desk.sky.gold }
        GradientStop { position: 1; color: Meridian.palette.ground }
      }
    }
    Rectangle { x: 7; y: 7; width: parent.width * 0.27; height: 4; radius: 2; color: Meridian.palette.ink }
    Rectangle { x: 7; y: 14; width: parent.width * 0.19; height: 2; radius: 1; color: Meridian.palette.ink; opacity: 0.6 }
    Rectangle { x: parent.width * 0.72; y: parent.height * 0.36; width: 7 * desk.v.sunSize / 100; height: width; radius: width / 2; color: desk.sky.gold }
    Rectangle { anchors { bottom: parent.bottom; bottomMargin: 5; horizontalCenter: parent.horizontalCenter } width: parent.width - 14; height: 2; radius: 1; color: desk.shade }
  }
}
