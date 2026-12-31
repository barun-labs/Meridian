// Looks that come with Meridian: a name in the catalogue of strings, and what each sets.
// What one does not name is as Meridian starts. model_test.js checks every value.
var LOOKS = [
  { name: "sky", values: {} },
  { name: "drift", values: { barShape: "floating", barMargin: 7, barCorners: 16, corners: 22, lineGlow: 60, barGround: "glass", barGlass: 60, signs: "Phosphor", winCorners: 16, winGaps: "medium" } },
  { name: "islands", values: { barShape: "islands", barMargin: 5, barCorners: 18, barSize: 32, line: false, spaceMark: "pill", appMark: "dot", corners: 24, signs: "Phosphor Bold", barGround: "solid", winCorners: 18 } },
  { name: "quiet", values: { line: false, barGround: "clear", workspaces: "dots", workspacesShown: 3, windowTitle: "off", windowIcon: false, loadShows: "", hourLight: 0, signs: "Phosphor Light", barWeight: "regular", clockWeight: "medium", spaceMark: "none", winBorder: 0 } },
  { name: "compact", values: { barSize: 24, barIcons: 13, barText: -1, textSize: -1, workspaces: "numbers", barSpace: 70, appSize: 16, lineWidth: 1, lineGlow: 50, lineSun: 60, corners: 12, roominess: 90, launcherColumns: 8, launcherIcon: 36, launcherWidth: 620, winGaps: "small", winCorners: 8 } },
  { name: "roomy", values: { barSize: 42, barIcons: 19, barText: 2, textSize: 1, appSize: 26, barSpace: 130, corners: 26, roominess: 110, lineWidth: 3, lineSun: 140, launcherColumns: 5, launcherIcon: 60, winGaps: "large", winCorners: 20 } },
  { name: "ink", values: { accent: "ink", signs: "Lucide", lineColor: "ink", lineGlow: 0, lineSun: 80, hourLight: 0, barSky: 0, corners: 14, outline: 20, spaceMark: "line", winShadow: 0 } },
  { name: "terminal", values: { typeface: "monospace", barGround: "solid", barSky: 0, line: false, corners: 0, winCorners: 0, winShadow: 0, winBorder: 2, shadow: 0, outline: 44, glass: 100, hourLight: 0, workspaces: "numbers", spaceMark: "pill", signs: "Tabler", motion: "quick", logo: "letters", logoLetters: ">_", logoColor: "accent", winMotion: "none", winGaps: "small" } },
  { name: "aurora", values: { barSky: 45, lineGlow: 200, lineWidth: 4, lineAhead: 77, hourLight: 200, glass: 65, corners: 26, barGround: "glass", barGlass: 45, signs: "Colour", appMark: "plate", lineSun: 170, winShadow: 40 } }
]

if (typeof module !== "undefined") module.exports = { LOOKS: LOOKS }
