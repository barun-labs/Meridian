// The launcher's sums and its order of results. Pure functions, tested by
// model_test.js. Nothing typed is ever run as code.

// ---- a small calculator: + - * / ^ %, brackets, "15% of 80", "200 + 10%",
// roots and logs, pi and e. Returns a number, or null when it is not a sum.
var NAMES = { pi: Math.PI, "\u03c0": Math.PI, e: Math.E, tau: 2 * Math.PI }
var CALLS = {
  sqrt: Math.sqrt, abs: Math.abs, round: Math.round, floor: Math.floor, ceil: Math.ceil, ln: Math.log, log: Math.log10, exp: Math.exp,
  sin: function(d) { return Math.sin(d * Math.PI / 180) }, cos: function(d) { return Math.cos(d * Math.PI / 180) }, tan: function(d) { return Math.tan(d * Math.PI / 180) }
}

function tokens(text) {
  var out = [], rest = String(text).toLowerCase().replace(/\u00d7/g, "*").replace(/\u00f7/g, "/").replace(/\u2212/g, "-").replace(/\*\*/g, "^")
  while ((rest = rest.replace(/^\s+/, ""))) {
    var match = rest.match(/^(0x[0-9a-f]+|0b[01]+|(?:\d[\d,_]*)?\.?\d+(?:e[+-]?\d+)?|\d+\.|[a-z\u03c0]+|[-+*\/^%()])/)
    if (!match) return null
    out.push(match[0]); rest = rest.slice(match[0].length)
  }
  return out
}

function calculate(text) {
  if (String(text).length > 200) return null
  var list = tokens(text), at = 0, sums = 0, depth = 0
  if (!list || list.length < 2) return null
  function take(token) { if (list[at] === token) { at++; return true } return false }
  function expression() {
    if (++depth > 60) throw "deep"
    var value = term()
    for (;;) {
      var sign = list[at] === "+" ? 1 : list[at] === "-" ? -1 : 0
      if (!sign) { depth--; return value.value !== undefined ? value : { value: value } }
      at++; sums++
      var right = term()
      value = { value: value.value + sign * (right.percent ? value.value * right.value : right.value) }
    }
  }
  function term() {
    var value = power()
    for (;;) {
      var op = list[at]
      if (op === "*" || op === "/" || op === "of" || op === "mod") at++
      else return value
      sums++
      var right = power()
      value = { value: op === "/" ? value.value / right.value : op === "mod" ? value.value % right.value : value.value * right.value }
    }
  }
  function power() {
    if (take("-")) return { value: -power().value }
    if (take("+")) return power()
    var base = atom()
    if (take("^")) { sums++; base = { value: Math.pow(base.value, power().value) } }
    if (take("%")) { sums++; base = { value: base.value / 100, percent: true } }
    return base
  }
  function atom() {
    var token = list[at++]
    if (token === undefined) throw "end"
    if (token === "(") { var inside = expression(); if (!take(")")) throw "open"; return { value: inside.value } }
    if (/^[\d.]/.test(token)) { var n = Number(token.replace(/[,_]/g, "")); if (isNaN(n)) throw "number"; return { value: n } }
    if (NAMES.hasOwnProperty(token)) return { value: NAMES[token] }
    if (CALLS.hasOwnProperty(token) && take("(")) { var argument = expression(); if (!take(")")) throw "open"; sums++; return { value: CALLS[token](argument.value) } }
    throw "word"
  }
  try {
    var result = expression().value
    return at === list.length && sums && isFinite(result) ? Number(result.toPrecision(12)) : null
  } catch (error) { return null }
}

// ---- order: how well it matches, then how often and how lately it is used

// `used` is { id: [times, last use in ms] }. A week without use halves the weight.
function habit(used, id, now) {
  var entry = used && used[id]
  return entry ? Math.log2(1 + entry[0]) * Math.pow(0.5, Math.max(0, now - entry[1]) / (7 * 86400000)) : 0
}

function note(used, id, now) {
  var next = {}
  Object.keys(used || {}).forEach(function(key) { if (now - used[key][1] < 180 * 86400000) next[key] = used[key] })
  next[id] = [((next[id] || [0])[0] || 0) + 1, now]
  return next
}

// Every word typed has to be found; whole starts count most.
function match(text, query) {
  var words = String(query).toLowerCase().split(/\s+/).filter(Boolean), hay = String(text || "").toLowerCase(), score = 0
  for (var i = 0; i < words.length; i++) {
    var at = hay.indexOf(words[i])
    if (at < 0) return 0
    score += at === 0 ? 3 : /[^a-z0-9]/.test(hay.charAt(at - 1)) ? 2 : 1
  }
  return words.length ? score / words.length : 0
}

// ---- Omarchy's menu, read from its own definition: every row by its path, as
// { id, label, path, words, names, also, glyph, needs, unless }. `needs` are the
// shell conditions it, or a menu above it, is shown under; `unless` greys it out.
// `more` gives rows further names, as { id: "one, another" }.
function read(text) {
  try { return JSON.parse(String(text || "").replace(/^\s*\/\/[^\n]*(\n|$)/gm, "").replace(/,(\s*[}\]])/g, "$1") || "{}") } catch (error) { return {} }
}

function entries(text, userText, more) {
  var all = read(text), mine = read(userText), alternates = {}
  Object.keys(mine).forEach(function(id) { all[id] = Object.assign({}, all[id], mine[id]) })
  Object.keys(all).forEach(function(id) { if (all[id] && all[id].alt) alternates[all[id].alt] = true })
  function parent(id) { return all[id] && all[id].parent !== undefined ? all[id].parent : id.indexOf(".") >= 0 ? id.slice(0, id.lastIndexOf(".")) : "" }
  return Object.keys(all).filter(function(id) { return id !== "root" && id !== "apps" && !!all[id] && !!all[id].label && !alternates[id] }).map(function(id) {
    var row = all[id], path = [], needs = []
    for (var up = id, steps = 0; up && up !== "root" && all[up] && steps < 12; up = parent(up), steps++) {
      if (up !== id) path.unshift(all[up].label || up)
      if (all[up].when) needs.push(all[up].when)
    }
    return { id: id, label: String(row.label), path: path.join(" \u203a "), words: [].concat(row.aliases || [], row.description || []).join(" "), names: [].concat(row.aliases || []), also: ((more || {})[id] || "").split(", "), glyph: row.icon || "", needs: needs, unless: row.disabled || "" }
  })
}

// What cannot be taken back is asked for twice.
function final(id) { return /^system\.(shutdown|reboot|firmware|logout|hibernate)$/.test(id) }

// ---- one list out of everything, best first. `apps` come scored by Omarchy's own
// search, 0 to 10000: from 7000 for a name, less for a word in what the app says
// of itself, which is a weak reason ("load" is in every download manager).
// Each result is { kind, key, title, note, icon, glyph, score }.
// `also` says whether sums are worked out and the web is offered, which comes last.
function results(query, apps, windows, menu, used, now, limit, also) {
  var text = String(query).trim(), found = [], sum = also && !also.sums ? null : calculate(text)
  if (!text) return []
  if (sum !== null) found.push({ kind: "sum", key: String(sum), title: String(sum), note: text, icon: "", glyph: "", score: 100 })
  apps.forEach(function(app) { found.push({ kind: "app", key: app.id, title: app.name, note: app.note, icon: app.icon, glyph: "", score: app.score / 1000 - (app.score < 7000 ? 1.8 : 0) + 1.5 * habit(used, app.id, now) }) })
  if (text.length > 1) windows.forEach(function(window) {
    var how = Math.max(match(window.app, text), match(window.title, text) * 0.9)
    if (how) found.push({ kind: "window", key: window.address, title: window.title || window.app, note: window.app, icon: window.icon, glyph: window.glyph || "", space: window.space, score: 5 + how })
  })
  if (text.length > 1) menu.forEach(function(row) {
    var typed = text.toLowerCase(), label = row.label.toLowerCase(), depth = row.kind || !row.path ? 0 : row.path.split("\u203a").length
    // One of the upper rows, called by its name, comes before an app that only has
    // the word somewhere in its name.
    var named = depth > 1 || row.deep ? 0 : label === typed || (row.also || []).indexOf(typed) >= 0 ? 8.6 : depth === 0 && label.indexOf(typed) === 0 || (row.names || []).indexOf(typed) >= 0 ? 8.4 : 0
    var how = Math.max(match(row.label, text), match(row.words, text) * 0.95, match(row.path + " " + row.label, text) * 0.6)
    if (!named && !how) return
    found.push({ kind: row.kind || "menu", key: row.id, title: row.label, note: row.path, icon: "", glyph: row.glyph, needs: row.needs, unless: row.unless, score: (named || (row.deep ? 2.2 : row.kind ? 3.6 : 2.6) + how) - depth * 0.05 - (/^remove\./.test(row.id) ? 1.2 : 0) })
  })
  found.sort(function(a, b) { return b.score - a.score || a.title.length - b.title.length || a.title.localeCompare(b.title) })
  // It keeps a line of its own under a few that were found, and is the answer when nothing was.
  if (also && also.web && text.length > 1) found.splice(Math.min(found.length, 5), 0, { kind: "web", key: text, title: text, note: "", icon: "", glyph: "", score: 0 })
  return found.slice(0, limit)
}

if (typeof module !== "undefined") module.exports = { calculate: calculate, habit: habit, note: note, match: match, entries: entries, final: final, results: results }
