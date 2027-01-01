import QtQuick
import qs.Commons
import qs.Commons as Commons
import "../kit"
import "../state"
import "../model/Icons.js" as Icons
import "../model/Settings.js" as Model
import "../model/Sky.js" as Sky

// One setting out of the catalogue (model/Settings.js), with the control its kind asks for.
Setting {
  id: root
  required property string name
  required property var strings
  property string more                 // a word about it only its page knows
  property bool placed: false          // among what a search found: says which page it is on
  signal leave()                       // to the page of one that has a control of its own there
  readonly property var shape: Model.SHAPE[name]
  readonly property string kind: Model.kind(name)
  readonly property var value: Prefs[name]
  readonly property string page: shape.on.split("/")[0]
  readonly property var options: (shape.of || shape.pick || []).map(function(option) { return [option, root.said(option)] })
  function said(option) {
    if (name === "dateStyle") return Meridian.now.toLocaleString(Meridian.locale, option)
    if (shape.of === Model.ACTS) return strings.t("act." + option)
    return strings.t("opt." + name + "." + option, strings.t("opt." + option, String(option)))
  }
  function figure(value) { var number = Commons.I18n.formatNumber(value); return shape.unit ? strings.t("unit." + shape.unit).arg(number) : value > 0 && shape.from < 0 ? "+" + number : value === 0 && strings.t("opt." + name + ".0", "") ? strings.t("opt." + name + ".0") : number }
  function put(value) { Prefs.put(name, value) }

  favoriteKey: root.shape.own ? "" : root.name
  title: strings.t("set." + name)
  note: placed ? strings.t("page." + page) : more || strings.t("set." + name + ".note", "")
  visible: placed || Model.matters(name, Prefs.values)
  enabled: visible
  changed: Prefs.changed(name)
  onReset: Prefs.reset([name])
  wide: kind === "order" || kind === "choice" && options.reduce(function(sum, option) { return sum + option[1].length + 3.2 }, title.length * 0.9) > 78

  Loader {
    // Where it lies below, the chips take the whole width and break into lines.
    width: root.wide ? root.width : item ? item.implicitWidth : 0
    sourceComponent: root.shape.own ? own : root.wide ? chips : ({ choice: choice, order: chips, colour: colour, chord: chord, text: text, slider: slider, stepper: stepper, switch: flip })[root.kind]
  }
  Component { id: own; Button_ { text: root.strings.t("settings.open"); onPressed: root.leave() } }
  Component { id: flip; Switch { on: root.value === true; onPressed: root.put(!on) } }
  Component { id: choice; Choice { options: root.options; value: root.value; onChosen: function(value) { root.put(value) } } }
  Component { id: chips; Chips { options: root.options; value: root.value; several: root.kind === "order"; onChosen: function(value) { root.put(value) } } }
  Component { id: stepper; Stepper { value: root.value; from: root.shape.from; to: root.shape.to; step: root.shape.step || 1; text: root.figure(root.value); onMoved: function(value) { root.put(value) } } }
  Component { id: slider; Dial { onStarted: Prefs.beginDrag(root.name); onEnded: function(cancel) { Prefs.endDrag(cancel) } Component.onDestruction: if (Prefs.dragKey === root.name) Prefs.endDrag(false); value: root.value; from: root.shape.from; to: root.shape.to; step: root.shape.step || 1; text: root.figure(root.value); onMoved: function(value) { root.put(value) } } }
  Component {
    id: colour
    Swatches {
      name: root.name
      value: root.value
      otherwise: Sky.STOPS[name] ? Meridian.themeSky[Sky.STOPS[name]] : name === "accent" || name === "nightAccent" ? Meridian.palette.accent
        : name === "barColor" ? Meridian.palette.ground : name === "barInk" ? Meridian.palette.ink : Look.barInk
      onChosen: function(value) { root.put(value) }
    }
  }
  Component { id: chord; Chord { chord: root.value; onChosen: function(value) { root.put(value) } } }
  Component {
    id: text
    Field {
      width: Style.space(242)
      implicitWidth: width
      keeps: true
      maximumLength: root.shape.long
      hint: root.strings.t("set." + root.name + ".hint", "")
      text: root.value
      onEdited: root.put(text)
      onAccepted: Meridian.rest()
      onDone: Meridian.rest()
      onEscaped: Meridian.rest()
    }
  }
}
