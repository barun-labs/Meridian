// Looks that come with Meridian: a name in the catalogue of strings, and what each sets.
// What one does not name is as Meridian starts. model_test.js checks every value.
var LOOKS = [
  { name: "sky", values: {} },
  { name: "drift", values: { barShape: "floating", barMargin: 7, barCorners: 16, corners: 22, lineGlow: 60, barGround: "glass", barGlass: 60, signs: "Phosphor", winCorners: 16, winGaps: "medium" } },
  { name: "islands", values: { barShape: "islands", barMargin: 5, barCorners: 18, barSize: 32, line: false, spaceMark: "pill", appMark: "dot", corners: 24, signs: "Phosphor Bold", barGround: "solid", winCorners: 18 } },
  { name: "tide", values: { accent: "cyan", accentMode: "solar", nightAccent: "#76baff", skyNight: "#10294e", skyDusk: "#267faf", skyRose: "#6be9e0", skyGold: "#ffe295", skyDay: "#5fceca", landscape: "sea", starDensity: 170, barShape: "floating", barSize: 34, barSky: 25, lineGlow: 140, lineWidth: 3, corners: 22, spaceMark: "pill", appMark: "dot", signs: "Phosphor", winGaps: "medium" } },
  { name: "solstice", values: { accent: "orange", accentMode: "hour", skyNight: "#3d2147", skyDusk: "#ae4475", skyRose: "#ff7c5e", skyGold: "#ffca56", skyDay: "#71b9f2", landscape: "peaks", sunSize: 150, barSky: 20, lineWidth: 3, lineAhead: 63, lineSun: 150, hourLight: 160, spaceNames: "roman", appMark: "plate", corners: 12, winCorners: 8, signs: "Lucide" } },
  { name: "orbit", values: { accent: "magenta", skyNight: "#231b54", skyDusk: "#8957ff", skyRose: "#fd8edb", skyGold: "#ffa895", skyDay: "#879eff", landscape: "none", starDensity: 240, sunPath: 45, barShape: "islands", barGround: "glass", barSize: 36, barMargin: 8, barSky: 35, lineGlow: 170, lineWidth: 1, workspaces: "dots", spaceNames: "circles", spaceMark: "none", corners: 28, winCorners: 20, winGaps: "large", signs: "Phosphor Fill", arrival: "grow" } },
  { name: "quiet", values: { line: false, barGround: "clear", workspaces: "dots", workspacesShown: 3, windowTitle: "off", windowIcon: false, loadShows: "", hourLight: 0, signs: "Phosphor Light", barWeight: "regular", clockWeight: "medium", spaceMark: "none", winBorder: 0 } },
  { name: "compact", values: { barSize: 24, barIcons: 13, barText: -1, textSize: -1, workspaces: "numbers", barSpace: 70, appSize: 16, lineWidth: 1, lineGlow: 50, lineSun: 60, corners: 12, roominess: 90, launcherColumns: 8, launcherIcon: 36, launcherWidth: 620, winGaps: "small", winCorners: 8 } },
  { name: "roomy", values: { barSize: 42, barIcons: 19, barText: 2, textSize: 1, appSize: 26, barSpace: 130, corners: 26, roominess: 110, lineWidth: 3, lineSun: 140, launcherColumns: 5, launcherIcon: 60, winGaps: "large", winCorners: 20 } },
  { name: "ink", values: { accent: "ink", signs: "Lucide", lineColor: "ink", lineGlow: 0, lineSun: 80, hourLight: 0, barSky: 0, corners: 14, outline: 20, spaceMark: "line", winShadow: 0 } },
  { name: "terminal", values: { barGround: "solid", barSky: 0, line: false, corners: 0, winCorners: 0, winShadow: 0, winBorder: 2, shadow: 0, outline: 44, glass: 100, hourLight: 0, workspaces: "numbers", spaceMark: "pill", signs: "Tabler", motion: "quick", winMotion: "none", winGaps: "small" } },
  { name: "aurora", values: { barSky: 45, lineGlow: 200, lineWidth: 4, lineAhead: 77, hourLight: 200, glass: 65, corners: 26, barGround: "glass", barGlass: 45, signs: "Colour", appMark: "plate", lineSun: 170, winShadow: 40 } }
]

// Script names are independent of translation. A personal look called "tide"
// can coexist with the built-in one.
function catalogue(saved) {
  return saved.map(function(look) { return { id: "own/" + look.name, name: look.name, values: look.values, own: true } })
    .concat(LOOKS.map(function(look) { return { id: "stock/" + look.name, name: look.name, values: look.values, own: false } }))
}

if (typeof module !== "undefined") module.exports = { LOOKS: LOOKS, catalogue: catalogue }
