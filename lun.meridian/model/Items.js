// What stands in the bar, section by section, as Omarchy's shell.json has it. Pure
// functions, tested by model_test.js: each change gives a new layout.
var SECTIONS = ["left", "centerBegin", "center", "centerEnd", "right", "tray"]
// Meridian's own parts, and the page of the settings about each. "own" and "divider" can
// stand there as often as one likes.
var PARTS = { mark: "logo", spaces: "spaces", title: "spaces", clock: "clock", pulse: "status", status: "status", song: "status", own: "", divider: "" }
var OFTEN = ["own", "divider"]
var HOME = "lun.meridian"

// The keys in one order, as the file is written with: an entry is the same however it was made.
function sorted(value) {
  if (Array.isArray(value)) return value.map(sorted)
  if (!value || typeof value !== "object") return value
  var out = {}
  Object.keys(value).sort().forEach(function(key) { out[key] = sorted(value[key]) })
  return out
}

// null for a file without a bar.
function read(text) {
  var raw
  try { raw = JSON.parse(text) } catch (error) { return null }
  var layout = raw && raw.bar && raw.bar.layout
  if (!layout || typeof layout !== "object") return null
  var out = {}
  SECTIONS.forEach(function(name) {
    out[name] = (Array.isArray(layout[name]) ? layout[name] : []).map(function(entry) { return typeof entry === "string" ? { id: entry } : sorted(entry) }).filter(function(entry) { return entry && typeof entry.id === "string" })
  })
  return out
}
function copy(layout) { var out = {}; SECTIONS.forEach(function(name) { out[name] = layout[name].slice() }); return out }

// The drawer belongs to the tray, which cannot go into itself.
function fits(entry, section) { return section !== "tray" || !/(^|\.)tray$/.test(entry.id) }

// Takes the one at `at` in `from` before the one at `to` of `section`, both counted as they
// stand now.
function move(layout, from, at, section, to) {
  var entry = layout[from][at]
  if (!entry || !fits(entry, section)) return layout
  if (from === section && (to === at || to === at + 1)) return layout
  var next = copy(layout)
  next[from].splice(at, 1)
  next[section].splice(from === section && to > at ? to - 1 : to, 0, entry)
  return next
}
// One place on, over the end of a section into the next. Tells where it is now.
function carry(layout, section, at, by) {
  var to = at + by
  if (to >= 0 && to < layout[section].length) return { layout: move(layout, section, at, section, by > 0 ? to + 1 : to), section: section, at: to }
  var next = SECTIONS[SECTIONS.indexOf(section) + by]
  if (!next || !fits(layout[section][at], next)) return { layout: layout, section: section, at: at }
  var place = by > 0 ? 0 : layout[next].length
  return { layout: move(layout, section, at, next, place), section: next, at: place }
}
function without(layout, section, at) { var next = copy(layout); next[section].splice(at, 1); return next }
function add(layout, section, entry) { var next = copy(layout); next[section].push(sorted(entry)); return next }
// Other settings for one of them. "" takes a setting away.
function change(layout, section, at, some) {
  var next = copy(layout), entry = Object.assign({}, next[section][at], some)
  Object.keys(entry).forEach(function(key) { if (entry[key] === "" || entry[key] === undefined) delete entry[key] })
  next[section][at] = sorted(entry)
  return next
}
function there(layout, id, part) { return SECTIONS.some(function(name) { return layout[name].some(function(entry) { return entry.id === id && (part === undefined || entry.part === part) }) }) }

// What can still be put in: Meridian's parts, then the widgets of the catalogue, which is
// what `omarchy-plugin-catalog` prints. [{ id, part, name, about }]
function offers(layout, catalogue, title, about) {
  var out = Object.keys(PARTS).filter(function(part) { return OFTEN.indexOf(part) >= 0 || !there(layout, HOME, part) }).map(function(part) { return { id: HOME, part: part, name: title(part), about: about(part) } })
  var rest = (Array.isArray(catalogue) ? catalogue : []).filter(function(plugin) {
    return plugin && plugin.barWidget && plugin.id !== HOME && (plugin.barWidget.allowMultiple || !there(layout, plugin.id))
  }).map(function(plugin) { return { id: plugin.id, part: "", name: String(plugin.barWidget.displayName || plugin.name || plugin.id).slice(0, 60), about: String(plugin.barWidget.description || plugin.description || "").slice(0, 160) } })
  return out.concat(rest.sort(function(a, b) { return a.name.localeCompare(b.name) }))
}

if (typeof module !== "undefined") module.exports = { SECTIONS: SECTIONS, PARTS: PARTS, HOME: HOME, read: read, fits: fits, move: move, carry: carry, without: without, add: add, change: change, there: there, offers: offers }
