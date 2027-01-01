// Everything that can be chosen in the settings: where it stands, what it starts as and
// what else it can be. The pages, the search, going back to the start, the saved looks
// and the file are all made from this list. Pure functions, tested by model_test.js.

var CITIES = [
  { name: "Kuala Lumpur", zone: "Asia/Kuala_Lumpur", lat: 3.14, lon: 101.69 },
  { name: "Dubai", zone: "Asia/Dubai", lat: 25.08, lon: 55.31 },
  { name: "London", zone: "Europe/London", lat: 51.51, lon: -0.13 },
  { name: "New York", zone: "America/New_York", lat: 40.71, lon: -74.01 },
  { name: "Los Angeles", zone: "America/Los_Angeles", lat: 34.05, lon: -118.24 }
]

// What a click can do, on the logo and the clock and in a button of one's own.
var ACTS = ["launcher", "menu", "day", "load", "controls", "settings", "theme", "background", "lock", "power", "nothing"]

// One line for each setting. `on` is its page and the group in it. What it can be is one
// `of` a list; a whole number `from` and `to`, by `step`; a `colour`; a text no longer than
// `long`; some of the names in `pick`, in any order; or what `check` lets through. A plain
// true or false needs none. `when` says for which other choices it matters, `unit` what a
// number counts. `keep` is no matter of looks, and `mine` one a look leaves alone unless it
// names it, as those that were saved here do.
var DAY_MODES = ["classic", "focus", "world", "monitor", "sound", "light", "minimal"]
var DAY_CARDS = ["cities", "calendar", "focus", "pins", "song", "load", "overlap", "daylight", "levels", "countdown"]
var SHAPE = {
  // ---- colours and glass
  accent: { on: "look/colour", start: "theme", colour: true },
  accentMode: { on: "look/colour", start: "fixed", of: ["fixed", "solar", "hour"] },
  nightAccent: { on: "look/colour", start: "magenta", colour: true, when: function(v) { return v.accentMode === "solar" } },
  hourLight: { on: "look/colour", start: 100, from: 0, to: 200, step: 10, unit: "%" },
  glass: { slider: true, on: "look/panels", start: 80, from: 40, to: 100, step: 5, unit: "%" },
  frost: { on: "look/panels", start: true, when: function(v) { return v.glass < 100 } },
  corners: { on: "look/panels", start: 18, from: 0, to: 32, step: 2, unit: "px" },
  outline: { slider: true, on: "look/panels", start: 12, from: 0, to: 60, step: 4, unit: "%" },
  shadow: { slider: true, on: "look/panels", start: 40, from: 0, to: 80, step: 10, unit: "%" },
  roominess: { slider: true, on: "look/panels", start: 100, from: 80, to: 130, step: 5, unit: "%" },
  lend: { on: "look/panels", start: true },
  motion: { on: "look/motion", start: "normal", of: ["none", "quick", "normal", "calm"] },
  arrival: { on: "look/motion", start: "slide", of: ["slide", "grow", "fade"], when: function(v) { return v.motion !== "none" } },

  // ---- the five stops used by all the sky shaders
  skyNight: { on: "sky/colours", start: "theme", colour: true },
  skyDusk: { on: "sky/colours", start: "theme", colour: true },
  skyRose: { on: "sky/colours", start: "theme", colour: true },
  skyGold: { on: "sky/colours", start: "theme", colour: true },
  skyDay: { on: "sky/colours", start: "theme", colour: true },
  landscape: { on: "sky/scene", start: "hills", of: ["hills", "peaks", "sea", "none"] },
  starDensity: { on: "sky/scene", start: 100, from: 0, to: 250, step: 10, unit: "%" },
  sunSize: { on: "sky/scene", start: 100, from: 0, to: 200, step: 10, unit: "%" },
  sunPath: { on: "sky/scene", start: 100, from: 0, to: 100, step: 5, unit: "%" },

  // ---- text
  textSize: { slider: true, on: "text/size", start: 0, from: -3, to: 8 },
  barText: { slider: true, on: "text/size", start: 0, from: -3, to: 6 },
  barWeight: { on: "text/size", start: "medium", of: ["light", "regular", "medium", "bold"] },
  typeface: { on: "text/face", mine: true, start: "Google Sans Flex", long: 80, own: true },

  // ---- icons
  signs: { on: "icons/signs", start: "Material", long: 40, own: true },
  signColor: { on: "icons/signs", start: "ink", of: ["ink", "own"], when: function(v) { return v.signs !== "Colour" } },
  programLogos: { on: "icons/apps", start: true },
  // "" is every app's own icon, in its real colours. "omarchy" is the set Omarchy draws in
  // those of the theme, and the rest are the icon themes on this machine.
  iconPack: { on: "icons/apps", start: "", long: 80, own: true },
  packEverywhere: { on: "icons/apps", start: false, keep: true, when: function(v) { return v.iconPack !== "" && v.iconPack !== "omarchy" } },
  iconStyle: { on: "icons/apps", start: "own", of: ["own", "grey", "tinted", "accent"] },
  iconPlate: { on: "icons/apps", start: "none", of: ["none", "round", "square"] },
  appIcons: { on: "icons/apps", start: {}, check: appIcons, keep: true, own: true },

  // ---- the logo
  logo: { on: "logo/mark", mine: true, start: "sun", of: ["sun", "omarchy", "arch", "hyprland", "sign", "letters", "picture"], own: true },
  logoSign: { on: "logo/mark", mine: true, start: "\u{F0463}", long: 2, own: true },
  logoLetters: { on: "logo/mark", mine: true, start: "", long: 3, own: true },
  logoPicture: { on: "logo/mark", start: "", long: 1000, keep: true, own: true },
  logoColor: { on: "logo/mark", mine: true, start: "ink", of: ["ink", "accent", "light", "own"], own: true },
  logoSize: { on: "logo/use", start: 17, from: 10, to: 32, step: 1, unit: "px" },
  logoClick: { on: "logo/use", start: "launcher", of: ACTS, keep: true },
  logoRight: { on: "logo/use", start: "menu", of: ACTS, keep: true },

  // ---- the bar's body
  barSize: { on: "bar/body", start: 30, from: 22, to: 60, step: 2, unit: "px" },
  barShape: { on: "bar/body", start: "edge", of: ["edge", "floating", "islands"] },
  barMargin: { slider: true, on: "bar/body", start: 6, from: 2, to: 20, step: 1, unit: "px", when: function(v) { return v.barShape !== "edge" } },
  barCorners: { slider: true, on: "bar/body", start: 14, from: 0, to: 30, step: 2, unit: "px", when: function(v) { return v.barShape !== "edge" } },
  barGround: { on: "bar/ground", start: "auto", of: ["auto", "glass", "solid", "clear"] },
  barGlass: { on: "bar/ground", start: 50, from: 5, to: 95, step: 5, unit: "%", when: function(v) { return v.barGround === "glass" } },
  barColor: { on: "bar/ground", start: "theme", colour: true, when: function(v) { return v.barGround !== "clear" } },
  barSky: { slider: true, on: "bar/ground", start: 5, from: 0, to: 60, step: 5, unit: "%", when: function(v) { return v.barGround !== "clear" } },
  barFrost: { on: "bar/ground", start: true, when: function(v) { return v.barGround !== "solid" && v.barGround !== "clear" } },
  barInk: { on: "bar/content", start: "theme", colour: true },
  barIcons: { on: "bar/content", start: 15, from: 10, to: 28, step: 1, unit: "px" },
  barSpace: { slider: true, on: "bar/content", start: 100, from: 40, to: 200, step: 10, unit: "%" },
  tooltips: { on: "bar/content", start: true, keep: true },

  // ---- the day line
  line: { on: "line/line", start: true },
  linePlace: { on: "line/line", start: "inside", of: ["inside", "outside"], when: lined },
  lineColor: { on: "line/line", start: "sky", of: ["sky", "accent", "ink"], when: lined },
  lineWidth: { slider: true, on: "line/line", start: 2, from: 1, to: 8, step: 1, unit: "px", when: lined },
  lineGlow: { on: "line/light", start: 100, from: 0, to: 250, step: 10, unit: "%", when: lined },
  lineAhead: { on: "line/light", start: 42, from: 0, to: 98, step: 7, unit: "%", when: lined },
  lineHours: { on: "line/marks", start: "three", of: ["none", "six", "three", "one"], when: lined },
  lineSun: { on: "line/marks", start: 100, from: 0, to: 250, step: 10, unit: "%", when: lined },

  // ---- workspaces and the window in use
  workspaces: { on: "spaces/spaces", start: "apps", of: ["apps", "dots", "numbers"] },
  spaceNames: { on: "spaces/spaces", start: "digits", of: ["digits", "roman", "letters", "kanji", "circles", "none"] },
  spaceLabels: { on: "spaces/spaces", start: "", long: 129, keep: true },
  spaceActive: { on: "spaces/spaces", start: "theme", colour: true },
  spaceMark: { on: "spaces/spaces", start: "light", of: ["light", "pill", "line", "none"] },
  workspacesShown: { on: "spaces/spaces", start: 5, from: 0, to: 10 },
  spaceScroll: { on: "spaces/spaces", start: true, keep: true },
  appSize: { slider: true, on: "spaces/apps", start: 20, from: 12, to: 36, step: 1, unit: "px", when: pictures },
  appsMost: { on: "spaces/apps", start: 6, from: 1, to: 12, when: function(v) { return v.workspaces !== "numbers" } },
  appMark: { on: "spaces/apps", start: "line", of: ["line", "dot", "plate", "none"], when: pictures },
  appGroups: { on: "spaces/apps", start: false, when: pictures },
  appRest: { slider: true, on: "spaces/apps", start: 90, from: 30, to: 100, step: 10, unit: "%", when: pictures },
  busyDot: { on: "spaces/apps", start: true, when: pictures },
  minimized: { on: "spaces/apps", start: true },
  windowTitle: { on: "spaces/title", start: "both", of: ["both", "app", "title", "off"] },
  windowIcon: { on: "spaces/title", start: true },
  titleWidth: { slider: true, on: "spaces/title", start: 400, from: 100, to: 1200, step: 50, unit: "px", when: function(v) { return v.windowTitle !== "off" } },
  titleClose: { on: "spaces/title", start: true, keep: true },

  // ---- the clock
  hours: { on: "clock/time", start: "24", of: ["24", "12"], keep: true },
  seconds: { on: "clock/time", start: false },
  clockSize: { slider: true, on: "clock/time", start: 0, from: -3, to: 12 },
  clockWeight: { on: "clock/time", start: "bold", of: ["light", "regular", "medium", "bold"] },
  clockInk: { on: "clock/time", start: "theme", colour: true },
  date: { on: "clock/date", start: true },
  dateStyle: { on: "clock/date", start: "ddd d MMM", of: ["ddd d MMM", "d MMM", "dddd d MMMM", "ddd", "d.M.", "dd/MM/yyyy", "yyyy-MM-dd"], keep: true, when: function(v) { return v.date } },
  dateFormat: { on: "clock/date", start: "", long: 48, keep: true, when: function(v) { return v.date } },
  dateInk: { on: "clock/date", start: "theme", colour: true, when: function(v) { return v.date } },
  dateSide: { on: "clock/date", start: "before", of: ["before", "after", "below"], when: function(v) { return v.date } },
  weekNumber: { on: "clock/date", start: false, keep: true, when: function(v) { return v.date } },
  clockCities: { on: "clock/more", start: 0, from: 0, to: 4, keep: true },
  clockClick: { on: "clock/more", start: "day", of: ACTS, keep: true },
  clockRight: { on: "clock/more", start: "nothing", of: ACTS, keep: true },
  clockMiddle: { on: "clock/more", start: "nothing", of: ACTS, keep: true },

  // ---- the signs and the load in the bar
  status: { on: "status/signs", start: "link bluetooth volume battery", pick: ["link", "speed", "bluetooth", "microphone", "volume", "brightness", "profile", "quiet", "night", "awake", "battery"] },
  figures: { on: "status/signs", start: "battery", pick: ["volume", "brightness", "battery"] },
  volumeStep: { slider: true, on: "status/signs", start: 5, from: 1, to: 10, unit: "%", keep: true },
  loadShows: { on: "status/load", start: "graph memory", pick: ["graph", "processor", "memory", "ram", "heat", "speed"] },
  loadBars: { on: "status/load", start: 14, from: 6, to: 40, step: 2, when: function(v) { return has(v.loadShows, "graph") } },
  loadEvery: { on: "status/load", start: 5, from: 1, to: 15, unit: "s", keep: true },
  songWidth: { slider: true, on: "status/song", start: 220, from: 80, to: 500, step: 20, unit: "px" },
  songCover: { on: "status/song", start: true },
  songKeys: { on: "status/song", start: false },

  barItemTreatment: { on: "bar/widgets", start: "inherit", of: ["inherit", "underline", "capsule", "meter"] },
  barItemPad: { on: "bar/widgets", start: 8, from: 0, to: 24, step: 1, unit: "px" },
  barItemRadius: { on: "bar/widgets", start: 12, from: 0, to: 30, step: 1, unit: "px" },
  barItemFill: { on: "bar/widgets", start: 12, from: 0, to: 100, step: 1, unit: "%" },
  barItemOutline: { slider: true, on: "bar/widgets", start: 0, from: 0, to: 4, step: 1, unit: "px" },
  barItemIcon: { on: "bar/widgets", start: 15, from: 10, to: 32, step: 1, unit: "px" },
  barItemGap: { on: "bar/widgets", start: 5, from: 0, to: 20, step: 1, unit: "px" },
  barFocusClock: { on: "bar/widgets", start: true },

  screenOptions: { on: "bar/content", start: [], own: true, keep: true, check: displays },
  presentation: { on: "bar/content", start: false, keep: true },

  // ---- the launcher
  launcherPlace: { on: "launcher/card", start: "upper", of: ["upper", "middle", "logo"] },
  launcherWidth: { on: "launcher/card", start: 680, from: 480, to: 900, step: 20, unit: "px" },
  launcherInstant: { on: "launcher/card", start: true, keep: true },
  launcherColumns: { on: "launcher/grid", start: 6, from: 3, to: 10 },
  launcherRows: { on: "launcher/grid", start: 2, from: 1, to: 5 },
  launcherIcon: { on: "launcher/grid", start: 44, from: 24, to: 80, step: 4, unit: "px" },
  launcherNames: { on: "launcher/grid", start: true },
  launcherPins: { on: "launcher/grid", start: [], check: pins, keep: true, own: true },
  launcherFill: { on: "launcher/grid", start: "frequent", of: ["frequent", "recents", "alphabetical", "pinned"], keep: true },
  launcherHistory: { on: "launcher/grid", start: true, keep: true },
  launcherLines: { on: "launcher/find", start: 8, from: 4, to: 12 },
  launcherRowHeight: { on: "launcher/find", start: 46, from: 36, to: 58, step: 2, unit: "px" },
  launcherDetails: { on: "launcher/find", start: true },
  launcherWrap: { on: "launcher/find", start: true, keep: true },
  launcherOrder: { on: "launcher/find", start: "best", of: ["best", "grouped"], keep: true },
  launcherFinds: { on: "launcher/find", start: "apps windows sums panels menu web", pick: ["apps", "windows", "sums", "panels", "menu", "web"], keep: true },
  webSearch: { on: "launcher/find", start: "duckduckgo", of: ["duckduckgo", "google", "brave", "kagi", "startpage"], keep: true, when: function(v) { return has(v.launcherFinds, "web") } },

  // ---- the control centre
  soundPins: { on: "controls/parts", start: [], own: true, keep: true, check: function(list) { return Array.isArray(list) ? pins(list).slice(-2) : undefined } },
  controlParts: { on: "controls/parts", start: "tiles switches levels song foot", pick: ["tiles", "switches", "levels", "song", "foot"] },
  controlSwitches: { on: "controls/parts", start: "quiet night awake profile", pick: ["quiet", "night", "awake", "profile", "microphone", "background", "screenshot", "record", "words", "dropper", "clipboard", "emoji", "lock", "sleep"], when: function(v) { return has(v.controlParts, "switches") } },
  controlLevels: { on: "controls/parts", start: "volume microphone brightness", pick: ["volume", "microphone", "brightness"], when: function(v) { return has(v.controlParts, "levels") } },
  controlWidth: { slider: true, on: "controls/card", start: 404, from: 340, to: 560, step: 20, unit: "px" },
  controlRow: { on: "controls/card", start: 4, from: 3, to: 7 },

  controlTileHeight: { on: "controls/card", start: 62, from: 46, to: 96, unit: "px" },
  controlSize: { on: "controls/card", start: 42, from: 28, to: 64, unit: "px" },
  controlIcons: { on: "controls/card", start: 18, from: 12, to: 32, unit: "px" },
  controlLabels: { on: "controls/card", start: true },
  controlGap: { on: "controls/card", start: 12, from: 2, to: 28, unit: "px" },
  controlInset: { on: "controls/card", start: 18, from: 8, to: 32, unit: "px" },
  levelHeight: { on: "controls/levels", start: 34, from: 30, to: 64, unit: "px" },
  levelStyle: { on: "controls/levels", start: "sky", of: ["sky", "flat", "blocks"] },
  levelTrack: { on: "controls/levels", start: 6, from: 2, to: 20, unit: "px", when: function(v) { return v.levelStyle !== "sky" } },
  mediaArt: { on: "controls/levels", start: 56, from: 24, to: 96, unit: "px" },

  // ---- the day panel
  dayParts: { on: "day/parts", start: "cities calendar", pick: DAY_CARDS, mine: true },
  dayWide: { on: "day/parts", start: "", pick: ["focus", "pins", "song", "load", "overlap", "daylight", "levels", "countdown"], mine: true },
  dayHeader: { on: "day/parts", start: "full", of: ["full", "ribbon", "off"], mine: true },
  layouts: { on: "day/parts", start: [], check: layouts, keep: true, own: true },
  dayWidth: { on: "day/size", start: 880, from: 520, to: 960, step: 10, unit: "px" },
  daySkyHeight: { on: "day/size", start: 262, from: 150, to: 320, unit: "px", when: function(v) { return v.dayHeader === "full" } },
  dayClockScale: { on: "day/size", start: 100, from: 70, to: 130, unit: "%", when: function(v) { return v.dayHeader !== "off" } },
  dayRowHeight: { on: "day/size", start: 34, from: 26, to: 60, unit: "px", when: function(v) { return has(v.dayParts, "cities") } },
  dayGap: { on: "day/size", start: 10, from: 0, to: 32, unit: "px" },
  dayInset: { on: "day/size", start: 26, from: 8, to: 44, unit: "px" },
  daySplit: { on: "day/size", start: 50, from: 30, to: 70, unit: "%" },
  dayCardFill: { on: "day/size", start: 6, from: 0, to: 30, unit: "%" },
  dayCardRadius: { on: "day/size", start: 14, from: 0, to: 30, unit: "px" },
  focusMinutes: { on: "day/timers", start: 25, from: 1, to: 120, unit: "min", keep: true },
  breakMinutes: { on: "day/timers", start: 5, from: 1, to: 30, unit: "min", keep: true },
  focusNotify: { on: "day/timers", start: true, keep: true },
  countdownLabel: { on: "day/timers", start: "", long: 40, keep: true },
  countdownDate: { on: "day/timers", start: "", long: 10, keep: true },
  meetingMinutes: { on: "day/hours", start: 30, from: 15, to: 120, step: 5, unit: "min", keep: true },
  daySwitch: { on: "day/schedule", start: "off", of: ["off", "solar", "hours"], keep: true },
  dayMorning: { on: "day/schedule", start: 8, from: 0, to: 23, unit: "h", when: function(v) { return v.daySwitch === "hours" }, keep: true },
  dayEvening: { on: "day/schedule", start: 19, from: 0, to: 23, unit: "h", when: function(v) { return v.daySwitch === "hours" }, keep: true },
  dayLightLayout: { on: "day/schedule", start: "classic", of: DAY_MODES, when: switching, keep: true },
  dayDarkLayout: { on: "day/schedule", start: "minimal", of: DAY_MODES, when: switching, keep: true },
  dayMonths: { on: "day/calendar", start: 3, from: 1, to: 3, when: calendar },
  weekStart: { on: "day/calendar", start: "auto", of: ["auto", "monday", "sunday", "saturday"], keep: true, when: calendar },
  weekNumbers: { on: "day/calendar", start: false, keep: true, when: calendar },
  workFrom: { on: "day/hours", start: 9, from: 0, to: 23, unit: "h", keep: true },
  workTo: { on: "day/hours", start: 18, from: 1, to: 24, unit: "h", keep: true },
  cities: { on: "cities/cities", start: CITIES, check: cities, keep: true, own: true },

  // ---- the load panel and the pop-up
  loadParts: { on: "load/parts", start: "processor gauges network programs", pick: ["processor", "gauges", "network", "programs"] },
  loadPrograms: { on: "load/parts", start: 6, from: 3, to: 12, when: function(v) { return has(v.loadParts, "programs") } },
  loadWidth: { on: "load/charts", start: 460, from: 400, to: 760, step: 10, unit: "px" },
  loadHeight: { on: "load/charts", start: 62, from: 48, to: 180, unit: "px" },
  loadFill: { on: "load/charts", start: 34, from: 0, to: 100, unit: "%" },
  loadChart: { on: "load/charts", start: "area", of: ["area", "line", "bars"] },
  loadWindow: { on: "load/charts", start: 72, from: 12, to: 72 },
  loadGap: { on: "load/charts", start: 10, from: 2, to: 28, unit: "px" },
  loadRow: { on: "load/charts", start: 30, from: 26, to: 50, unit: "px" },
  loadUnits: { on: "load/charts", start: "c", of: ["c", "f"], keep: true },
  loadAlert: { on: "load/charts", start: 85, from: 40, to: 100, unit: "%" },
  popupStyle: { on: "popup/popup", start: "sky", of: ["sky", "flat", "blocks", "numeric", "vertical"] },
  popupWidth: { on: "popup/popup", start: 186, from: 90, to: 340, step: 2, unit: "px", when: function(v) { return v.popupStyle !== "numeric" } },
  popupTrack: { on: "popup/popup", start: 8, from: 2, to: 22, unit: "px", when: function(v) { return ["flat", "blocks", "vertical"].indexOf(v.popupStyle) >= 0 } },
  popupIcon: { on: "popup/popup", start: 19, from: 12, to: 32, unit: "px" },
  popupOffset: { on: "popup/popup", start: 24, from: 0, to: 160, unit: "px" },
  popupPlace: { on: "popup/popup", start: "bottom", of: ["bottom", "middle", "top", "left", "right"] },
  popupHeight: { on: "popup/popup", start: 52, from: 36, to: 80, step: 4, unit: "px" },
  popupFigure: { on: "popup/popup", start: true },
  popupStay: { slider: true, on: "popup/popup", start: 100, from: 50, to: 300, step: 25, unit: "%", keep: true },

  // ---- windows, which are Hyprland's
  winCorners: { on: "windows/frame", start: 12, from: 0, to: 30, step: 1, unit: "px" },
  winBorder: { on: "windows/frame", start: 1, from: 0, to: 6, unit: "px" },
  winGaps: { on: "windows/frame", start: "omarchy", of: ["omarchy", "none", "small", "medium", "large"] },
  winShadow: { on: "windows/frame", start: 22, from: 0, to: 60, step: 2, unit: "px" },
  winDim: { on: "windows/rest", start: 8, from: 0, to: 50, step: 2, unit: "%" },
  winFade: { on: "windows/rest", start: 100, from: 50, to: 100, step: 5, unit: "%" },
  winMotion: { on: "windows/motion", start: "omarchy", of: ["omarchy", "none", "quick", "calm"] },

  // ---- keys, as Hyprland writes them; "" for none
  keyLauncher: { on: "keys/keys", start: "SUPER + SPACE", chord: true, keep: true },
  keyMenu: { on: "keys/keys", start: "SUPER + ALT + SPACE", chord: true, keep: true },
  keyDay: { on: "keys/keys", start: "SUPER + D", chord: true, keep: true },
  keyLoad: { on: "keys/keys", start: "SUPER + U", chord: true, keep: true },
  keyControls: { on: "keys/keys", start: "SUPER + N", chord: true, keep: true },
  keySettings: { on: "keys/keys", start: "SUPER + SHIFT + I", chord: true, keep: true },

  ownKeys: { on: "keys/own", start: [], check: ownKeys, keep: true, own: true },

  starred: { on: "looks/own", start: [], keep: true, own: true, check: function(list) {
    return Array.isArray(list) ? list.slice(0, 100).filter(function(key, at) {
      return typeof key === "string" && Object.prototype.hasOwnProperty.call(SHAPE, key) && !SHAPE[key].own && list.indexOf(key) === at
    }) : undefined
  } },
  lookParts: { on: "looks/parts", start: "style sky bar panels windows", pick: ["style", "sky", "bar", "panels", "windows"], nonempty: true, keep: true, own: true },
  looks: { on: "looks/own", start: [], check: looks, keep: true, own: true }
}

var LAYOUT_KEYS = ["dayParts", "dayWide", "dayHeader", "dayMonths", "dayWidth", "daySkyHeight", "dayClockScale", "dayRowHeight", "dayGap", "dayInset", "daySplit", "dayCardFill", "dayCardRadius"]
function layout(values) {
  var out = {}
  LAYOUT_KEYS.forEach(function(key) { out[key] = one(key, values[key]) })
  return out
}
function layouts(list) {
  if (!Array.isArray(list)) return undefined
  var names = Object.create(null), out = []
  for (var i = 0; i < list.length && out.length < 16; i++) {
    var row = list[i], name = row && typeof row.name === "string" ? row.name.trim().slice(0, 30) : ""
    if (!name || names[name] || !plain(row.values)) continue
    names[name] = true
    out.push({ name: name, values: layout(row.values) })
  }
  return out
}

function switching(v) { return v.daySwitch !== "off" }
function lined(v) { return v.line }
function pictures(v) { return v.workspaces === "apps" }
function calendar(v) { return has(v.dayParts, "calendar") }
function has(list, name) { return (" " + list + " ").indexOf(" " + name + " ") >= 0 }

function labels(text) {
  return text.split(",").slice(0, 10).map(function(label) { return Array.from(label.replace(/[\x00-\x1f]/g, " ").trim()).slice(0, 12).join("") })
}

function displays(list) {
  if (!Array.isArray(list)) return undefined
  var out = [], seen = Object.create(null)
  list.slice(0, 24).forEach(function(row) {
    if (!plain(row) || typeof row.name !== "string" || !row.name || row.name.length > 128 || seen[row.name]) return
    seen[row.name] = true
    var hide = String(row.hide || "").split(" ").filter(function(id, i, ids) {
      return ["title", "song", "pulse", "focus", "daylight", "countdown"].indexOf(id) >= 0 && ids.indexOf(id) === i
    })
    out.push({ name: row.name, hours: ["12", "24"].indexOf(row.hours) >= 0 ? row.hours : "auto",
      density: Math.max(65, Math.min(125, Math.round(Number(row.density)) || 100)),
      title: Math.max(0, Math.min(1200, Math.round(Number(row.title)) || 0)), hide: hide.join(" ") })
  })
  return out
}

function pins(list) {
  if (!Array.isArray(list)) return undefined
  var out = []
  for (var i = 0; i < list.length && out.length < 50; i++) {
    var id = list[i]
    if (typeof id === "string" && /^[^/\x00-\x1f]{1,200}$/.test(id) && id.trim() && out.indexOf(id) < 0) out.push(id)
  }
  return out
}

// ---- what a file that anyone can edit is taken to say

// The zone goes to a command, and the rest onto the screen.
function cities(list) {
  if (!Array.isArray(list)) return undefined
  return list.filter(function(city) {
    return city && typeof city.name === "string" && city.name.trim() !== "" && /^[A-Za-z0-9_+\-]+(\/[A-Za-z0-9_+\-]+)*$/.test(String(city.zone))
  }).slice(0, 8).map(function(city) {
    var placed = isFinite(city.lat) && isFinite(city.lon) && city.lat !== null && city.lon !== null && Math.abs(city.lat) <= 90 && Math.abs(city.lon) <= 180
    return { name: city.name.trim().slice(0, 40), zone: String(city.zone), lat: placed ? Number(city.lat) : null, lon: placed ? Number(city.lon) : null }
  })
}

// { app: the name of an icon, or the path of a picture }
function appIcons(map) {
  if (!plain(map)) return undefined
  var out = {}
  Object.keys(map).slice(0, 300).forEach(function(id) { if (typeof map[id] === "string" && map[id] && map[id].length < 1000 && id !== "__proto__") out[id] = map[id] })
  return out
}

// Shortcuts of one's own: the keys, and an app or a command. keys.lua reads them too.
function ownKeys(list) {
  if (!Array.isArray(list)) return undefined
  return list.filter(plain).slice(0, 40).map(function(row) {
    var out = { chord: typeof row.chord === "string" && /^[A-Za-z0-9_: +]{0,60}$/.test(row.chord) ? row.chord : "" }
    if (typeof row.app === "string" && /^[A-Za-z0-9][A-Za-z0-9._+-]{0,150}$/.test(row.app)) { out.app = row.app; out.name = String(row.name || row.app).slice(0, 60) }
    else out.run = typeof row.run === "string" ? row.run.replace(/[\x00-\x1f]/g, " ").slice(0, 500) : ""
    return out
  })
}

// Looks of one's own: a name, and what differs from the start.
function looks(list) {
  if (!Array.isArray(list)) return undefined
  var seen = Object.create(null), out = []
  for (var i = 0; i < list.length && out.length < 24; i++) {
    var look = list[i], name = look && typeof look.name === "string" ? look.name.trim().slice(0, 30) : ""
    if (!name || !plain(look.values) || seen[name]) continue
    seen[name] = true
    // Only read style fields. In particular never descend into another list of looks.
    out.push({ name: name, values: savedStyle(look.values) })
  }
  return out
}

function plain(value) { return !!value && typeof value === "object" && !Array.isArray(value) }

var COLOURS = ["theme", "ink", "red", "orange", "yellow", "green", "cyan", "blue", "magenta"]

function one(name, value) {
  var shape = SHAPE[name]
  if (value === undefined || value === null) return shape.start
  if (shape.check) { var checked = shape.check(value); return checked === undefined ? shape.start : checked }
  if (shape.of) return shape.of.indexOf(value) >= 0 ? value : shape.start
  if (shape.from !== undefined) { var number = Number(value); return isFinite(number) && typeof value !== "boolean" && value !== "" ? Math.max(shape.from, Math.min(shape.to, Math.round(number))) : shape.start }
  if (shape.pick) {
    if (typeof value !== "string") return shape.start
    var picked = value.split(/\s+/).filter(function(part, at, all) { return shape.pick.indexOf(part) >= 0 && all.indexOf(part) === at }).join(" ")
    return picked || (shape.nonempty ? shape.start : "")
  }
  if (shape.colour) return COLOURS.indexOf(value) >= 0 ? value : typeof value === "string" && /^#[0-9a-f]{6}$/i.test(value) ? value.toLowerCase() : shape.start
  if (shape.chord) return typeof value === "string" && value.length < 60 && /^$|^((SUPER|CTRL|ALT|SHIFT) \+ )*(code:\d{1,3}|[A-Za-z0-9_]+)$/.test(value) ? value : shape.start
  if (shape.long) return typeof value === "string" ? value.slice(0, shape.long) : shape.start
  return typeof value === "boolean" ? value : shape.start
}

// Every setting, whatever the file held.
function clean(raw) {
  var from = plain(raw) ? raw : {}, out = {}
  Object.keys(SHAPE).forEach(function(name) { out[name] = one(name, from[name]) })
  return out
}

// The current snapshot is already clean. A slider should not validate all the
// saved looks, cities and app icons on every pixel of a drag.
function patch(values, edits) {
  var next = values
  Object.keys(edits).forEach(function(name) {
    if (!Object.prototype.hasOwnProperty.call(SHAPE, name)) return
    var value = one(name, edits[name])
    if (same(value, values[name])) return
    if (next === values) next = Object.assign({}, values)
    next[name] = value
  })
  return next
}

// null for a text that is no settings file, which is not the same as an empty one.
function read(text) {
  if (String(text).trim() === "") return {}
  try { var raw = JSON.parse(text); return plain(raw) ? raw : null } catch (error) { return null }
}

function same(a, b) { return a === b || (typeof a === "object" && JSON.stringify(a) === JSON.stringify(b)) }

// What goes into the file: only what was chosen, so a better start in a later
// version still reaches the rest.
function chosen(values) {
  var out = {}
  Object.keys(SHAPE).forEach(function(name) { if (!same(values[name], SHAPE[name].start)) out[name] = values[name] })
  return out
}

// ---- looks

var STYLE_KEYS = Object.keys(SHAPE).filter(function(key) { return !SHAPE[key].keep })
var SECTION = {}
STYLE_KEYS.forEach(function(key) {
  var page = SHAPE[key].on.split("/")[0]
  SECTION[key] = /^(look|text|icons|logo)$/.test(page) ? "style" : /^(bar|spaces|clock|status)$/.test(page) ? "bar" :
    /^(sky|line)$/.test(page) ? "sky" : page === "windows" ? "windows" : "panels"
})

// Clipboard presets are a selection of scalar appearance settings. Exclude paths,
// bindings, arbitrary strings, machine-specific IDs and device preferences.
var SHARE_KEYS = STYLE_KEYS.filter(function(key) {
  var shape = SHAPE[key]
  return !shape.own && !shape.long && !shape.check && !shape.chord && SECTION[key] !== "windows"
    && !/^(launcherFinds|controlSwitches|controlLevels|controlParts|status|figures|workspacesShown)$/.test(key)
})
function portable(values, parts) {
  var out = {}
  SHARE_KEYS.forEach(function(key) {
    if (has(parts, SECTION[key]) && values[key] !== undefined) out[key] = one(key, values[key])
  })
  return JSON.stringify({ meridian: 1, values: out })
}
function unpack(text, parts) {
  if (!text || typeof text !== "string" || text.length > 16384) return null
  var data = read(text)
  if (!data || data.meridian !== 1 || !plain(data.values)) return null
  var patch = {}, keys = Object.keys(data.values)
  for (var i = 0; i < keys.length; i++) {
    var key = keys[i], value = data.values[key]
    if (SHARE_KEYS.indexOf(key) < 0 || !has(parts, SECTION[key])) continue
    if (value !== one(key, value)) return null
    patch[key] = value
  }
  var count = Object.keys(patch).length
  return count ? { values: patch, count: count, skipped: keys.length - count } : null
}

// The part of the settings a look is made of.
function styled(values) {
  var out = {}
  Object.keys(SHAPE).forEach(function(name) { if (!SHAPE[name].keep) out[name] = values[name] })
  return out
}
// The settings with another look on: what it does not name goes back to its start.
function included(name, look, parts) {
  return !(SHAPE[name].mine && look[name] === undefined) && (parts === undefined || has(parts, SECTION[name]))
}
function dressed(values, look, parts) {
  var edits = {}
  STYLE_KEYS.forEach(function(name) { if (included(name, look, parts)) edits[name] = look[name] })
  return patch(values, edits)
}
function wears(values, look, parts) {
  return parts !== "" && STYLE_KEYS.every(function(name) {
    return !included(name, look, parts) || same(values[name], one(name, look[name]))
  })
}
function savedStyle(values) {
  var out = {}
  STYLE_KEYS.forEach(function(name) {
    if (values[name] === undefined) return
    var value = one(name, values[name])
    if (SHAPE[name].mine || !same(value, SHAPE[name].start)) out[name] = value
  })
  return out
}
function kept(values) { return savedStyle(values) }

// ---- the pages

// [[group, [names]]] of a page, without what has a control of its own there.
function groups(page) {
  var out = []
  Object.keys(SHAPE).forEach(function(name) {
    var at = SHAPE[name].on.split("/")
    if (at[0] !== page || SHAPE[name].own) return
    var group = out.filter(function(row) { return row[0] === at[1] })[0]
    if (!group) out.push(group = [at[1], []])
    group[1].push(name)
  })
  return out
}
function matters(name, values) { var when = SHAPE[name].when; return !when || !!when(values) }
function kind(name) {
  var shape = SHAPE[name]
  return shape.of ? "choice" : shape.pick ? "order" : shape.colour ? "colour" : shape.chord ? "chord" : shape.long ? "text"
    : shape.from !== undefined ? (shape.slider || (shape.to - shape.from) / (shape.step || 1) > 12 ? "slider" : "stepper") : "switch"
}

// What a search finds, best first. `words(name)` is what a setting is called on the
// screen: { title, more }. Every word typed has to be somewhere in it.
function searchIndex(words) {
  var aliases = {
    dayParts: "replace calendar change calendar widgets",
    glass: "transparency opacity", barGlass: "transparency opacity",
    dayInset: "padding", controlInset: "padding", barItemPad: "padding",
    iconPack: "remove icons restore app icons uninstall theme",
    focusMinutes: "timer pomodoro", daySwitch: "schedule automatic layouts"
  }
  return Object.keys(SHAPE).map(function(name) {
    var said = words(name), title = said.title.toLowerCase()
    return { name: name, title: title, all: title + " " + said.more.toLowerCase() + " " + name.toLowerCase() + " " + (aliases[name] || "") }
  })
}
function find(query, words) {
  var typed = String(query).toLowerCase().split(/\s+/).filter(Boolean)
  if (!typed.length) return []
  var index = typeof words === "function" ? searchIndex(words) : words
  return index.map(function(row, at) {
    var title = row.title, all = row.all, score = 0
    for (var i = 0; i < typed.length; i++) {
      if (all.indexOf(typed[i]) < 0) return null
      score += title.indexOf(typed[i]) === 0 ? 4 : title.indexOf(" " + typed[i]) >= 0 ? 3 : title.indexOf(typed[i]) >= 0 ? 2 : all.indexOf(" " + typed[i]) >= 0 ? 1 : 0.5
    }
    return { name: row.name, score: score, at: at }
  }).filter(Boolean).sort(function(a, b) { return b.score - a.score || a.at - b.at }).map(function(row) { return row.name })
}

// ---- lists of names, each change giving a new list
function flip(list, name, all) {
  var names = list ? list.split(" ") : [], at = names.indexOf(name)
  if (at >= 0) names.splice(at, 1)
  else {
    // It goes back to where the full list has it, as near as the chosen order allows.
    var before = all.slice(0, all.indexOf(name)).reverse().filter(function(other) { return names.indexOf(other) >= 0 })[0]
    names.splice(before ? names.indexOf(before) + 1 : 0, 0, name)
  }
  return names.join(" ")
}
function nudge(list, name, by) {
  var names = list.split(" "), at = names.indexOf(name), to = at + by
  if (at < 0 || to < 0 || to >= names.length) return list
  names.splice(to, 0, names.splice(at, 1)[0])
  return names.join(" ")
}

// ---- the list of cities, each change giving a new list
function add(list, city) { return list.some(function(other) { return other.name === city.name && other.zone === city.zone }) || list.length >= 8 ? list : list.concat([{ name: city.name, zone: city.zone, lat: city.lat, lon: city.lon }]) }
function drop(list, at) { return list.filter(function(_, index) { return index !== at }) }
function shift(list, at, by) {
  var to = at + by, next = list.slice()
  if (to < 0 || to >= list.length) return list
  next.splice(to, 0, next.splice(at, 1)[0])
  return next
}

// ---- typefaces. `list` is what fc-list says of fonts that can write English.
var ODD = /emoji|symbol|icon|awesome|math|dingbat|signwriting|rotated|omarchy|barcode|braille|music|^noto (sans|serif|naskh|kufi|nastaliq|rashi) .|\b(mono|code|console|terminal|typewriter|nerd font.*)\b/i
var PLAIN = /^noto (sans|serif)( display)?$/i
function faces(list, first) {
  var seen = {}, rest = []
  first.concat(String(list).split("\n")).forEach(function(line) {
    var name = line.split(",")[0].trim()
    if (!name || seen[name] || (ODD.test(name) && !PLAIN.test(name) && first.indexOf(name) < 0)) return
    seen[name] = true
    if (first.indexOf(name) < 0) rest.push(name)
  })
  return first.concat(rest.sort(function(a, b) { return a.localeCompare(b) }))
}

if (typeof module !== "undefined") module.exports = { SHAPE: SHAPE, portable: portable, unpack: unpack, layout: layout, ACTS: ACTS, COLOURS: COLOURS, has: has, clean: clean, read: read, chosen: chosen, one: one, same: same, styled: styled, dressed: dressed, wears: wears, kept: kept,
  groups: groups, matters: matters, kind: kind, find: find, searchIndex: searchIndex, patch: patch, labels: labels, pins: pins, flip: flip, nudge: nudge, add: add, drop: drop, shift: shift, faces: faces, cities: cities, appIcons: appIcons, looks: looks }
