// The pages of the settings, in their groups, and the sign of each.
var GROUPS = [
  ["style", ["looks", "sky", "look", "text", "icons", "logo", "windows"]],
  ["bar", ["items", "bar", "line", "spaces", "clock", "status"]],
  ["panels", ["launcher", "controls", "day", "cities", "load", "popup"]],
  ["keys", ["keys"]]
]
var SIGNS = { looks: "looks", look: "glass", text: "letters", icons: "packs", logo: "mark", windows: "windows", items: "items", bar: "bar", line: "daylight", spaces: "spaces", clock: "clock", status: "bolt", launcher: "rocket",
  controls: "tune", day: "calendar", cities: "city", load: "pulse", popup: "message", keys: "keyboard", sky: "sun" }
function all() { return [].concat.apply([], GROUPS.map(function(group) { return group[1] })) }

if (typeof module !== "undefined") module.exports = { GROUPS: GROUPS, SIGNS: SIGNS, all: all }
