pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../model/Settings.js" as Model
import "../model/Looks.js" as Looks

// What was chosen in the settings panel. It lives in ~/.config/omarchy/meridian.json,
// apart from the bar's own shell.json: writing that one stops the bar for a moment.
// A change is on the screen at once and in the file a moment later; a change made to
// the file by hand is on the screen as soon as it is saved.
Singleton {
  id: root
  readonly property string path: Quickshell.env("HOME") + "/.config/omarchy/meridian.json"

  property var values: Model.clean({})
  // Edits reuse unchanged lists. Keep their last encoding so an unrelated edit
  // neither serialises a whole library of looks nor wakes its delegates.
  property var encodings: ({})
  function encoded(key) {
    var old = encodings[key], value = values[key]
    if (old && old.value === value) return old.text
    var text = JSON.stringify(value)
    encodings[key] = { value: value, text: text }
    return text
  }
  // <made by build.js>
  readonly property string accent: values.accent
  readonly property string accentMode: values.accentMode
  readonly property string nightAccent: values.nightAccent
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
  readonly property string skyNight: values.skyNight
  readonly property string skyDusk: values.skyDusk
  readonly property string skyRose: values.skyRose
  readonly property string skyGold: values.skyGold
  readonly property string skyDay: values.skyDay
  readonly property string landscape: values.landscape
  readonly property int starDensity: values.starDensity
  readonly property int sunSize: values.sunSize
  readonly property int sunPath: values.sunPath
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
  readonly property string appIconsText: encoded("appIcons")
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
  readonly property string spaceLabels: values.spaceLabels
  readonly property string spaceActive: values.spaceActive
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
  readonly property string clockInk: values.clockInk
  readonly property bool date: values.date
  readonly property string dateStyle: values.dateStyle
  readonly property string dateFormat: values.dateFormat
  readonly property string dateInk: values.dateInk
  readonly property string dateSide: values.dateSide
  readonly property bool weekNumber: values.weekNumber
  readonly property int clockCities: values.clockCities
  readonly property string clockClick: values.clockClick
  readonly property string clockRight: values.clockRight
  readonly property string clockMiddle: values.clockMiddle
  readonly property string status: values.status
  readonly property string figures: values.figures
  readonly property int volumeStep: values.volumeStep
  readonly property string loadShows: values.loadShows
  readonly property int loadBars: values.loadBars
  readonly property int loadEvery: values.loadEvery
  readonly property int songWidth: values.songWidth
  readonly property bool songCover: values.songCover
  readonly property bool songKeys: values.songKeys
  readonly property string barItemTreatment: values.barItemTreatment
  readonly property int barItemPad: values.barItemPad
  readonly property int barItemRadius: values.barItemRadius
  readonly property int barItemFill: values.barItemFill
  readonly property int barItemOutline: values.barItemOutline
  readonly property int barItemIcon: values.barItemIcon
  readonly property int barItemGap: values.barItemGap
  readonly property bool barFocusClock: values.barFocusClock
  readonly property string screenOptionsText: encoded("screenOptions")
  readonly property var screenOptions: JSON.parse(screenOptionsText)
  readonly property bool presentation: values.presentation
  readonly property string launcherPlace: values.launcherPlace
  readonly property int launcherWidth: values.launcherWidth
  readonly property bool launcherInstant: values.launcherInstant
  readonly property int launcherColumns: values.launcherColumns
  readonly property int launcherRows: values.launcherRows
  readonly property int launcherIcon: values.launcherIcon
  readonly property bool launcherNames: values.launcherNames
  readonly property string launcherPinsText: encoded("launcherPins")
  readonly property var launcherPins: JSON.parse(launcherPinsText)
  readonly property string launcherFill: values.launcherFill
  readonly property bool launcherHistory: values.launcherHistory
  readonly property int launcherLines: values.launcherLines
  readonly property int launcherRowHeight: values.launcherRowHeight
  readonly property bool launcherDetails: values.launcherDetails
  readonly property bool launcherWrap: values.launcherWrap
  readonly property string launcherOrder: values.launcherOrder
  readonly property string launcherFinds: values.launcherFinds
  readonly property string webSearch: values.webSearch
  readonly property string soundPinsText: encoded("soundPins")
  readonly property var soundPins: JSON.parse(soundPinsText)
  readonly property string controlParts: values.controlParts
  readonly property string controlSwitches: values.controlSwitches
  readonly property string controlLevels: values.controlLevels
  readonly property int controlWidth: values.controlWidth
  readonly property int controlRow: values.controlRow
  readonly property int controlTileHeight: values.controlTileHeight
  readonly property int controlSize: values.controlSize
  readonly property int controlIcons: values.controlIcons
  readonly property bool controlLabels: values.controlLabels
  readonly property int controlGap: values.controlGap
  readonly property int controlInset: values.controlInset
  readonly property int levelHeight: values.levelHeight
  readonly property string levelStyle: values.levelStyle
  readonly property int levelTrack: values.levelTrack
  readonly property int mediaArt: values.mediaArt
  readonly property string dayParts: values.dayParts
  readonly property string dayWide: values.dayWide
  readonly property string dayHeader: values.dayHeader
  readonly property string layoutsText: encoded("layouts")
  readonly property var layouts: JSON.parse(layoutsText)
  readonly property int dayWidth: values.dayWidth
  readonly property int daySkyHeight: values.daySkyHeight
  readonly property int dayClockScale: values.dayClockScale
  readonly property int dayRowHeight: values.dayRowHeight
  readonly property int dayGap: values.dayGap
  readonly property int dayInset: values.dayInset
  readonly property int daySplit: values.daySplit
  readonly property int dayCardFill: values.dayCardFill
  readonly property int dayCardRadius: values.dayCardRadius
  readonly property int focusMinutes: values.focusMinutes
  readonly property int breakMinutes: values.breakMinutes
  readonly property bool focusNotify: values.focusNotify
  readonly property string countdownLabel: values.countdownLabel
  readonly property string countdownDate: values.countdownDate
  readonly property int meetingMinutes: values.meetingMinutes
  readonly property string daySwitch: values.daySwitch
  readonly property int dayMorning: values.dayMorning
  readonly property int dayEvening: values.dayEvening
  readonly property string dayLightLayout: values.dayLightLayout
  readonly property string dayDarkLayout: values.dayDarkLayout
  readonly property int dayMonths: values.dayMonths
  readonly property string weekStart: values.weekStart
  readonly property bool weekNumbers: values.weekNumbers
  readonly property int workFrom: values.workFrom
  readonly property int workTo: values.workTo
  readonly property string citiesText: encoded("cities")
  readonly property var cities: JSON.parse(citiesText)
  readonly property string loadParts: values.loadParts
  readonly property int loadPrograms: values.loadPrograms
  readonly property int loadWidth: values.loadWidth
  readonly property int loadHeight: values.loadHeight
  readonly property int loadFill: values.loadFill
  readonly property string loadChart: values.loadChart
  readonly property int loadWindow: values.loadWindow
  readonly property int loadGap: values.loadGap
  readonly property int loadRow: values.loadRow
  readonly property string loadUnits: values.loadUnits
  readonly property int loadAlert: values.loadAlert
  readonly property string popupStyle: values.popupStyle
  readonly property int popupWidth: values.popupWidth
  readonly property int popupTrack: values.popupTrack
  readonly property int popupIcon: values.popupIcon
  readonly property int popupOffset: values.popupOffset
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
  readonly property string ownKeysText: encoded("ownKeys")
  readonly property var ownKeys: JSON.parse(ownKeysText)
  readonly property string starredText: encoded("starred")
  readonly property var starred: JSON.parse(starredText)
  readonly property string lookParts: values.lookParts
  readonly property string looksText: encoded("looks")
  readonly property var looks: JSON.parse(looksText)
  // </made>
  // Whether anything in the bar tells what the windows are.
  readonly property bool windowsShown: workspaces === "apps" || windowTitle !== "off" || windowIcon
  readonly property var catalogue: Looks.catalogue(looks)

  // Apply each live preview in memory and commit just once, even after a long pause.
  property string dragKey: ""
  property var dragStart
  function beginDrag(key) {
    endDrag(false)
    dragKey = key
    dragStart = values[key]
    touched = ""
    save.stop()
  }
  function endDrag(cancel) {
    if (!dragKey) return
    var edit = {}
    edit[dragKey] = dragStart
    var before = Model.patch(values, edit)
    dragKey = ""
    if (cancel) values = before
    else if (before !== values) { past = past.slice(-59).concat([before]); future = [] }
    save.restart()
  }
  function put(name, value) { var next = {}; next[name] = value; change(next) }
  function change(some) {
    var names = Object.keys(some), name = names[0]
    if (dragKey) {
      if (names.length === 1 && name === dragKey) { values = Model.patch(values, some); return }
      endDrag(false)
    }
    var group = names.length === 1 && ["slider", "stepper", "text"].indexOf(Model.kind(name)) >= 0
    become(Model.patch(values, some), group ? name : "")
  }
  function reset(names) { var next = {}; names.forEach(function(name) { next[name] = Model.SHAPE[name].start }); change(next) }
  function wear(look) { become(Model.dressed(values, look, lookParts), "") }
  function changed(name) { return !Model.same(values[name], Model.SHAPE[name].start) }

  // ---- the way back. A slider dragged from one end to the other is one step.
  property var past: []
  property var future: []
  property string touched: ""
  Timer { id: apart; interval: 900; onTriggered: root.touched = "" }
  function become(next, what) {
    if (next === values) return
    if (!what || what !== touched) past = past.slice(-59).concat([values])
    if (future.length) future = []
    touched = what
    apart.restart()
    values = next
    save.restart()
  }
  function undo() {
    if (dragKey) { endDrag(true); return }
    if (!past.length) return
    future = future.concat([values])
    var last = past[past.length - 1]
    past = past.slice(0, -1)
    touched = ""
    values = last
    save.restart()
  }
  function redo() {
    if (!future.length) return
    past = past.concat([values])
    touched = ""
    values = future[future.length - 1]
    future = future.slice(0, -1)
    save.restart()
  }

  property string written: ""
  function take() {
    var raw = Model.read(file.text())
    if (raw) {
      var next = Model.clean(raw)
      if (!Model.same(values, next)) { dragKey = ""; past = []; future = []; touched = ""; values = next }
    }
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
