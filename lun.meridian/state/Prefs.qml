pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../model/Settings.js" as Model

// What was chosen in the settings panel. It lives in ~/.config/omarchy/meridian.json,
// apart from the bar's own shell.json: writing that one stops the bar for a moment.
// A change is on the screen at once and in the file a moment later; a change made to
// the file by hand is on the screen as soon as it is saved.
Singleton {
  id: root
  readonly property string path: Quickshell.env("HOME") + "/.config/omarchy/meridian.json"

  property var values: Model.clean({})
  // <made by build.js>
  readonly property string accent: values.accent
  readonly property int hourLight: values.hourLight
  readonly property int glass: values.glass
  readonly property bool frost: values.frost
  readonly property int corners: values.corners
  readonly property int outline: values.outline
  readonly property int shadow: values.shadow
  readonly property int roominess: values.roominess
  readonly property bool lend: values.lend
  readonly property string motion: values.motion
  readonly property string arrival: values.arrival
  readonly property int textSize: values.textSize
  readonly property int barText: values.barText
  readonly property string barWeight: values.barWeight
  readonly property string typeface: values.typeface
  readonly property string signs: values.signs
  readonly property string signColor: values.signColor
  readonly property bool programLogos: values.programLogos
  readonly property string iconPack: values.iconPack
  readonly property bool packEverywhere: values.packEverywhere
  readonly property string iconStyle: values.iconStyle
  readonly property string iconPlate: values.iconPlate
  readonly property string appIconsText: JSON.stringify(values.appIcons)
  readonly property var appIcons: JSON.parse(appIconsText)
  readonly property string logo: values.logo
  readonly property string logoSign: values.logoSign
  readonly property string logoLetters: values.logoLetters
  readonly property string logoPicture: values.logoPicture
  readonly property string logoColor: values.logoColor
  readonly property int logoSize: values.logoSize
  readonly property string logoClick: values.logoClick
  readonly property string logoRight: values.logoRight
  readonly property int barSize: values.barSize
  readonly property string barShape: values.barShape
  readonly property int barMargin: values.barMargin
  readonly property int barCorners: values.barCorners
  readonly property string barGround: values.barGround
  readonly property int barGlass: values.barGlass
  readonly property string barColor: values.barColor
  readonly property int barSky: values.barSky
  readonly property bool barFrost: values.barFrost
  readonly property string barInk: values.barInk
  readonly property int barIcons: values.barIcons
  readonly property int barSpace: values.barSpace
  readonly property bool tooltips: values.tooltips
  readonly property bool line: values.line
  readonly property string linePlace: values.linePlace
  readonly property string lineColor: values.lineColor
  readonly property int lineWidth: values.lineWidth
  readonly property int lineGlow: values.lineGlow
  readonly property int lineAhead: values.lineAhead
  readonly property string lineHours: values.lineHours
  readonly property int lineSun: values.lineSun
  readonly property string workspaces: values.workspaces
  readonly property string spaceNames: values.spaceNames
  readonly property string spaceMark: values.spaceMark
  readonly property int workspacesShown: values.workspacesShown
  readonly property bool spaceScroll: values.spaceScroll
  readonly property int appSize: values.appSize
  readonly property int appsMost: values.appsMost
  readonly property string appMark: values.appMark
  readonly property bool appGroups: values.appGroups
  readonly property int appRest: values.appRest
  readonly property bool busyDot: values.busyDot
  readonly property bool minimized: values.minimized
  readonly property string windowTitle: values.windowTitle
  readonly property bool windowIcon: values.windowIcon
  readonly property int titleWidth: values.titleWidth
  readonly property bool titleClose: values.titleClose
  readonly property string hours: values.hours
  readonly property bool seconds: values.seconds
  readonly property int clockSize: values.clockSize
  readonly property string clockWeight: values.clockWeight
  readonly property bool date: values.date
  readonly property string dateStyle: values.dateStyle
  readonly property string dateSide: values.dateSide
  readonly property bool weekNumber: values.weekNumber
  readonly property int clockCities: values.clockCities
  readonly property string clockClick: values.clockClick
  readonly property string clockRight: values.clockRight
  readonly property string status: values.status
  readonly property string figures: values.figures
  readonly property int volumeStep: values.volumeStep
  readonly property string loadShows: values.loadShows
  readonly property int loadBars: values.loadBars
  readonly property int loadEvery: values.loadEvery
  readonly property int songWidth: values.songWidth
  readonly property bool songCover: values.songCover
  readonly property bool songKeys: values.songKeys
  readonly property string launcherPlace: values.launcherPlace
  readonly property int launcherWidth: values.launcherWidth
  readonly property int launcherColumns: values.launcherColumns
  readonly property int launcherRows: values.launcherRows
  readonly property int launcherIcon: values.launcherIcon
  readonly property bool launcherNames: values.launcherNames
  readonly property int launcherLines: values.launcherLines
  readonly property string launcherFinds: values.launcherFinds
  readonly property string webSearch: values.webSearch
  readonly property string controlParts: values.controlParts
  readonly property string controlSwitches: values.controlSwitches
  readonly property string controlLevels: values.controlLevels
  readonly property int controlWidth: values.controlWidth
  readonly property int controlRow: values.controlRow
  readonly property string dayParts: values.dayParts
  readonly property int dayMonths: values.dayMonths
  readonly property string weekStart: values.weekStart
  readonly property bool weekNumbers: values.weekNumbers
  readonly property int workFrom: values.workFrom
  readonly property int workTo: values.workTo
  readonly property string citiesText: JSON.stringify(values.cities)
  readonly property var cities: JSON.parse(citiesText)
  readonly property string loadParts: values.loadParts
  readonly property int loadPrograms: values.loadPrograms
  readonly property string popupPlace: values.popupPlace
  readonly property int popupHeight: values.popupHeight
  readonly property bool popupFigure: values.popupFigure
  readonly property int popupStay: values.popupStay
  readonly property int winCorners: values.winCorners
  readonly property int winBorder: values.winBorder
  readonly property string winGaps: values.winGaps
  readonly property int winShadow: values.winShadow
  readonly property int winDim: values.winDim
  readonly property int winFade: values.winFade
  readonly property string winMotion: values.winMotion
  readonly property string keyLauncher: values.keyLauncher
  readonly property string keyMenu: values.keyMenu
  readonly property string keyDay: values.keyDay
  readonly property string keyLoad: values.keyLoad
  readonly property string keyControls: values.keyControls
  readonly property string keySettings: values.keySettings
  readonly property string ownKeysText: JSON.stringify(values.ownKeys)
  readonly property var ownKeys: JSON.parse(ownKeysText)
  readonly property string looksText: JSON.stringify(values.looks)
  readonly property var looks: JSON.parse(looksText)
  // </made>
  // Whether anything in the bar tells what the windows are.
  readonly property bool windowsShown: workspaces === "apps" || windowTitle !== "off" || windowIcon

  function put(name, value) { var next = {}; next[name] = value; change(next) }
  function change(some) { become(Model.clean(Object.assign({}, values, some)), Object.keys(some).join()) }
  function reset(names) { var next = {}; names.forEach(function(name) { next[name] = Model.SHAPE[name].start }); change(next) }
  function wear(look) { become(Model.dressed(values, look), "") }
  function changed(name) { return !Model.same(values[name], Model.SHAPE[name].start) }

  // ---- the way back. A slider dragged from one end to the other is one step.
  property var past: []
  property string touched: ""
  Timer { id: apart; interval: 900; onTriggered: root.touched = "" }
  function become(next, what) {
    if (Model.same(next, values)) return
    if (!what || what !== touched) past = past.slice(-59).concat([values])
    touched = what
    apart.restart()
    values = next
    save.restart()
  }
  function undo() {
    if (!past.length) return
    var last = past[past.length - 1]
    past = past.slice(0, -1)
    touched = ""
    values = last
    save.restart()
  }

  property string written: ""
  function take() {
    var raw = Model.read(file.text())
    if (raw) values = Model.clean(raw)
    else console.warn("Meridian: " + path + " is not valid JSON, keeping what is in use")
  }
  // Hyprland reads the file for its windows and its keys (chosen.lua), so it is told once
  // the file has others.
  readonly property string outside: JSON.stringify(Object.keys(Model.SHAPE).filter(function(name) { return /^(win[A-Z]|key[A-Z]|ownKeys)/.test(name) }).map(function(name) { return values[name] }))
  property string taught: ""
  function teach() { if (outside === taught || !taught) return; taught = outside; Quickshell.execDetached(["hyprctl", "reload", "config-only"]) }
  FileView {
    id: file
    path: root.path
    blockLoading: true
    printErrors: false
    atomicWrites: true
    watchChanges: true
    onFileChanged: reload()
    // What is about to be saved is newer than what was just read.
    onLoaded: if (!save.running && text() !== root.written) { root.take(); root.teach() }
    onSaved: root.teach()
  }
  Timer {
    id: save
    interval: 350
    onTriggered: { root.written = JSON.stringify(Model.chosen(root.values), null, 2) + "\n"; file.setText(root.written) }
  }
  Component.onCompleted: { if (file.text()) take(); taught = outside }
  Component.onDestruction: if (save.running) { save.stop(); save.triggered() }
}
