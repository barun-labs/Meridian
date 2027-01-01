// What stands in the bar, section by section, as Omarchy's shell.json has it. Pure
// functions, tested by model_test.js: each change gives a new layout.
var SECTIONS = ["left", "centerBegin", "center", "centerEnd", "right", "tray"]
// Meridian's own parts, and the page of the settings about each. "own" and "divider" can
// stand there as often as one likes. Focus, daylight and countdown are compact, independent
// widgets; they do not take the place of the existing clock, status or media widgets.
var PARTS = { mark: "logo", spaces: "spaces", title: "spaces", clock: "clock", pulse: "status", status: "status", song: "status", focus: "clock", daylight: "line", countdown: "day", own: "", divider: "" }
var OFTEN = ["own", "divider"]
var HOME = "lun.meridian"
var STYLE_KEYS = ["treatment", "pad", "radius", "fill", "outline", "icon", "gap"]
var STYLE_RANGES = { pad: [0, 24], radius: [0, 30], fill: [0, 100], outline: [0, 4], icon: [10, 32], gap: [0, 20] }
var TREATMENTS = ["inherit", "underline", "capsule", "meter"]
var ARRANGEMENTS = {
  writer: { left: ["mark", "spaces", "title"], centerBegin: ["focus"], center: ["clock"], centerEnd: [], right: ["status"] },
  studio: { left: ["spaces", "title"], centerBegin: ["song"], center: ["clock"], centerEnd: ["pulse"], right: ["status"] },
  world: { left: ["spaces"], centerBegin: ["countdown"], center: ["clock"], centerEnd: ["daylight"], right: ["status"] },
  system: { left: ["mark", "spaces", "title"], centerBegin: [], center: ["clock"], centerEnd: ["daylight"], right: ["pulse", "status"] },
  rail: { left: ["mark", "spaces"], centerBegin: ["focus"], center: ["clock"], centerEnd: ["daylight", "countdown"], right: ["status"] }
}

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

// Per-entry appearance overrides live beside that entry in Omarchy's shell.json. Missing
// values mean Inherit, which keeps Meridian 4's existing spacing and icon geometry intact.
function styleValue(entry, key, fallback) {
  var value = entry && entry[key]
  if (value === undefined || value === null || value === "") return fallback
  if (key === "treatment") return TREATMENTS.indexOf(value) >= 0 ? value : fallback
  var range = STYLE_RANGES[key]
  if (!range) return fallback
  var number = Number(value)
  return isFinite(number) && typeof value !== "boolean" ? Math.max(range[0], Math.min(range[1], Math.round(number))) : fallback
}
function styled(entry, defaults) {
  var out = {}
  STYLE_KEYS.forEach(function(key) { out[key] = styleValue(entry, key, defaults && defaults[key]) })
  return out
}
function changeStyle(layout, section, at, key, value) {
  if (STYLE_KEYS.indexOf(key) < 0) return layout
  if (value === null || value === undefined || value === "") return change(layout, section, at, (function() { var out = {}; out[key] = ""; return out })())
  var clean = styleValue({}, key, undefined)
  // Validate the proposed value against the same constraints used at render time.
  clean = key === "treatment" ? (TREATMENTS.indexOf(value) >= 0 ? value : undefined) : styleValue((function() { var out = {}; out[key] = value; return out })(), key, undefined)
  if (clean === undefined) return layout
  return change(layout, section, at, (function() { var out = {}; out[key] = clean; return out })())
}

// A placement moves Meridian's familiar widgets as a group and adds only its requested
// missing widgets. Third-party widgets, custom commands, dividers and their configuration
// remain in place. Applying a placement is a single layout snapshot, so ordinary undo works.
function arrange(layout, name) {
  var plan = ARRANGEMENTS[name]
  if (!plan) return layout
  var placed = [].concat.apply([], Object.keys(plan).map(function(section) { return plan[section] }))
  var out = {}
  SECTIONS.forEach(function(section) {
    out[section] = layout[section].filter(function(entry) {
      return entry.id !== HOME || placed.indexOf(entry.part) < 0 || entry.part === "own" || entry.part === "divider"
    })
  })
  Object.keys(plan).forEach(function(section) {
    plan[section].forEach(function(part) {
      var found = []
      for (var i = 0; i < SECTIONS.length; i++) {
        var existing = layout[SECTIONS[i]].filter(function(entry) { return entry.id === HOME && entry.part === part })
        found = found.concat(existing)
      }
      if (found.length) found.forEach(function(entry) { out[section].push(entry) })
      else out[section].push({ id: HOME, part: part })
    })
  })
  return out
}
function arrangementChanges(before, after) {
  var oldOnes = [], newOnes = [], added = [], moved = []
  SECTIONS.forEach(function(section) {
    before[section].forEach(function(entry, at) { if (entry.id === HOME && entry.part) oldOnes.push({ entry: entry, part: entry.part, section: section, at: at }) })
    after[section].forEach(function(entry, at) { if (entry.id === HOME && entry.part) newOnes.push({ entry: entry, part: entry.part, section: section, at: at }) })
  })
  newOnes.forEach(function(next) {
    var old = oldOnes.find(function(one) { return one.entry === next.entry })
    if (!old) added.push({ part: next.part, section: next.section })
    else if (old.section !== next.section || old.at !== next.at) moved.push({ part: next.part, from: old.section, fromAt: old.at, to: next.section, toAt: next.at })
  })
  return { added: added, moved: moved }
}

// What can still be put in: Meridian's parts, then the widgets of the catalogue, which is
// what `omarchy-plugin-catalog` prints. [{ id, part, name, about }]
function offers(layout, catalogue, title, about) {
  var out = Object.keys(PARTS).filter(function(part) { return OFTEN.indexOf(part) >= 0 || !there(layout, HOME, part) }).map(function(part) { return { id: HOME, part: part, name: title(part), about: about(part) } })
  var rest = (Array.isArray(catalogue) ? catalogue : []).filter(function(plugin) {
    return plugin && plugin.barWidget && plugin.id !== HOME && (plugin.barWidget.allowMultiple || !there(layout, plugin.id))
  }).map(function(plugin) { return { id: plugin.id, part: "", name: String(plugin.barWidget.displayName || plugin.name || plugin.id).slice(0, 60), about: String(plugin.barWidget.description || plugin.description || "").slice(0, 160) } })
  return out.concat(rest.sort(function(a, b) { return a.name.localeCompare(b.name) }))
}

if (typeof module !== "undefined") module.exports = { SECTIONS: SECTIONS, PARTS: PARTS, HOME: HOME, STYLE_KEYS: STYLE_KEYS, STYLE_RANGES: STYLE_RANGES, TREATMENTS: TREATMENTS, ARRANGEMENTS: ARRANGEMENTS, read: read, fits: fits, move: move, carry: carry, without: without, add: add, change: change, changeStyle: changeStyle, styleValue: styleValue, styled: styled, arrange: arrange, arrangementChanges: arrangementChanges, there: there, offers: offers }
