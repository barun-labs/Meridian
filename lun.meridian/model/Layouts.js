// Applying a layout changes presentation only. Pins, hardware and timers stay as they were.
var STOCK = [
  ["classic", "cities calendar", "full", ""],
  ["focus", "focus pins song", "ribbon", "song"],
  ["world", "cities overlap", "full", "overlap"],
  ["monitor", "load levels song", "ribbon", "song"],
  ["sound", "song levels pins", "off", "song"],
  ["light", "daylight cities", "full", "daylight"],
  ["minimal", "", "full", ""]
]
function period(mode, minute, sun, morning, evening) {
  if (mode === "off") return ""
  var rise = mode === "solar" ? sun.rise : morning * 60
  var set = mode === "solar" ? sun.set : evening * 60
  if (rise === null || set === null || rise === set) return ""
  var light = rise < set ? minute >= rise && minute < set : minute >= rise || minute < set
  return light ? "light" : "dark"
}
function stock(id) {
  var row = STOCK.find(function(entry) { return entry[0] === id })
  return row ? { dayParts: row[1], dayHeader: row[2], dayWide: row[3] } : null
}
function catalogue(layouts, strings) {
  return STOCK.map(function(row) { return { id: "stock/" + row[0], name: strings.t("day.layout." + row[0]), values: stock(row[0]) } })
    .concat(layouts.map(function(row) { return { id: "own/" + row.name, name: row.name, values: row.values, own: true } }))
}
function replace(parts, from, to) {
  if (!parts || !from || from === to) return parts
  var items = parts.split(" ")
  if (items.indexOf(from) < 0) return parts
  return items.filter(function(name) { return name !== to }).map(function(name) { return name === from ? to : name }).filter(Boolean).join(" ")
}
if (typeof module !== "undefined") module.exports = { stock, catalogue, replace, period }
