// What can be chosen in the settings panel, what it is to begin with, and what a
// file that anyone can edit is taken to say. Pure functions, tested by model_test.js.

var CITIES = [
  { name: "Kuala Lumpur", zone: "Asia/Kuala_Lumpur", lat: 3.14, lon: 101.69 },
  { name: "Dubai", zone: "Asia/Dubai", lat: 25.08, lon: 55.31 },
  { name: "London", zone: "Europe/London", lat: 51.51, lon: -0.13 },
  { name: "New York", zone: "America/New_York", lat: 40.71, lon: -74.01 },
  { name: "Los Angeles", zone: "America/Los_Angeles", lat: 34.05, lon: -118.24 }
]

// One line for each setting: what it starts as, and what else it can be: one `of` a
// list, a whole number `from` and `to`, a text no longer than `long`, or a check.
var SHAPE = {
  typeface: { start: "Google Sans Flex", long: 80 },
  textSize: { start: 0, from: -2, to: 4 },
  logo: { start: "sun", of: ["sun", "omarchy", "arch", "hyprland", "letters", "picture"] },
  logoLetters: { start: "", long: 3 },
  logoPicture: { start: "", long: 1000 },
  logoColor: { start: "ink", of: ["ink", "accent", "light", "own"] },
  workspaces: { start: "apps", of: ["apps", "dots", "numbers"] },
  workspacesShown: { start: 5, from: 1, to: 10 },
  minimized: { start: true },
  windowTitle: { start: "both", of: ["both", "app", "title", "off"] },
  windowIcon: { start: true },
  date: { start: true },
  cities: { start: CITIES, check: cities }
}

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

function one(name, value) {
  var shape = SHAPE[name]
  if (value === undefined || value === null) return shape.start
  if (shape.check) { var checked = shape.check(value); return checked === undefined ? shape.start : checked }
  if (shape.of) return shape.of.indexOf(value) >= 0 ? value : shape.start
  if (shape.from !== undefined) { var number = Number(value); return isFinite(number) && typeof value !== "boolean" ? Math.max(shape.from, Math.min(shape.to, Math.round(number))) : shape.start }
  if (shape.long) return typeof value === "string" ? value.slice(0, shape.long) : shape.start
  return typeof value === "boolean" ? value : shape.start
}

// Every setting, whatever the file held.
function clean(raw) {
  var from = raw && typeof raw === "object" && !Array.isArray(raw) ? raw : {}, out = {}
  Object.keys(SHAPE).forEach(function(name) { out[name] = one(name, from[name]) })
  return out
}

// null for a text that is no settings file, which is not the same as an empty one.
function read(text) {
  if (String(text).trim() === "") return {}
  try { var raw = JSON.parse(text); return raw && typeof raw === "object" && !Array.isArray(raw) ? raw : null } catch (error) { return null }
}

// What goes into the file: only what was chosen, so a better start in a later
// version still reaches the rest.
function chosen(values) {
  var out = {}
  Object.keys(SHAPE).forEach(function(name) { if (JSON.stringify(values[name]) !== JSON.stringify(SHAPE[name].start)) out[name] = values[name] })
  return out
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

if (typeof module !== "undefined") module.exports = { SHAPE: SHAPE, clean: clean, read: read, chosen: chosen, add: add, drop: drop, shift: shift, faces: faces, cities: cities }
