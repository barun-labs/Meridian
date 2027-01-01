// Parsers for the load readings in /proc. Pure functions, tested by model_test.js.

// The first line of /proc/stat: time spent busy and in all, since boot.
function cpu(text) {
  var fields = String(text).split("\n")[0].trim().split(/\s+/)
  if (fields[0] !== "cpu" || fields.length < 6) return null
  var times = fields.slice(1, 9).map(Number)
  var total = times.reduce(function(sum, time) { return sum + time }, 0)
  return { busy: total - times[3] - times[4], total: total }
}

function cpuShare(before, now) {
  if (!before || !now || now.total <= before.total) return 0
  return Math.min(1, Math.max(0, (now.busy - before.busy) / (now.total - before.total)))
}

function memory(text) {
  var read = function(key) {
    var match = String(text).match(new RegExp("^" + key + ":\\s+(\\d+) kB", "m"))
    return match ? Number(match[1]) * 1024 : 0
  }
  var total = read("MemTotal")
  return { total: total, used: Math.max(0, total - read("MemAvailable")) }
}

// Bytes in and out over the real network links: a VPN or a container bridge
// carries traffic that a real link carries too, and would count it twice.
function network(text) {
  var sum = { down: 0, up: 0 }
  String(text).split("\n").forEach(function(line) {
    var match = line.match(/^\s*((?:en|eth|wl|ww)[^:\s]*):\s*(.*)$/)
    if (!match) return
    var fields = match[2].trim().split(/\s+/).map(Number)
    sum.down += fields[0]
    sum.up += fields[8]
  })
  return sum
}

function rate(before, now, seconds) {
  if (!before || seconds <= 0) return { down: 0, up: 0 }
  return { down: Math.max(0, (now.down - before.down) / seconds), up: Math.max(0, (now.up - before.up) / seconds) }
}

// A size in the unit that keeps it under four digits: [number, decimals, unit].
function size(bytes) {
  var units = ["B", "KB", "MB", "GB", "TB"]
  var unit = 0
  while (bytes >= 1000 && unit < units.length - 1) { bytes /= 1024; unit++ }
  return [bytes, unit > 1 && bytes < 100 ? 1 : 0, units[unit]]
}

// The share each processor was busy between two readings of /proc/stat.
function cores(before, now) {
  function read(text) {
    return (String(text).match(/^cpu\d+ .*$/gm) || []).map(function(line) { return cpu(line.replace(/^cpu\d+/, "cpu")) })
  }
  var was = read(before), is = read(now)
  return is.map(function(core, at) { return cpuShare(was[at], core) })
}

// One round of watch.sh, which says what each of its lines is.
function round(lines) {
  var out = { ticks: 0, heat: 0, graphics: null, disk: null, list: [] }
  lines.forEach(function(line) {
    var fields = String(line).split(" ")
    if (fields[0] === "T") out.ticks = Number(fields[1]) || 0
    else if (fields[0] === "C") out.heat = Number(fields[1]) || 0
    else if (fields[0] === "G") out.graphics = { share: Math.min(1, (Number(fields[1]) || 0) / 100), clock: Number(fields[2]) || 0 }
    else if (fields[0] === "D") out.disk = { used: Number(fields[1]) || 0, total: Number(fields[2]) || 0 }
    else if (/^\d+$/.test(fields[0]) && fields.length > 4) out.list.push({ pid: Number(fields[0]), up: Number(fields[1]), ticks: Number(fields[2]), size: Number(fields[3]) * 1024, name: fields.slice(4).join(" ") })
  })
  return out
}

// Who is using the machine. What a window's process started counts as that window's
// app, what was started in a terminal as the program typed there, and anything else
// under its own name. `windows` are { pid, address, app, terminal }, `called` tells the
// app of a process, given the terminal it is in, and `shell` whether it is one. `last` is the list before this one:
// a share is evened out over a few rounds, so the rows keep their places.
// Each row is { key, app, share, size, window }, the busy ones first, then the largest.
var BUSY = 0.005
function programs(round, windows, called, shell, last) {
  var by = {}, homes = {}, rows = {}, was = {}
  round.list.forEach(function(entry) { by[entry.pid] = entry })
  windows.forEach(function(window) { if (window.pid && !homes[window.pid]) homes[window.pid] = window })
  ;(last || []).forEach(function(row) { was[row.key] = row })
  round.list.forEach(function(entry) {
    var home = null, typed = null
    for (var at = entry, steps = 0; at && steps < 40; at = by[at.up], steps++) {
      if (homes[at.pid]) { home = homes[at.pid]; break }
      if (!shell(at.name)) typed = at
    }
    if (!entry.ticks && !entry.size) return
    var app = !home ? called(entry) : home.terminal && typed ? called(typed, home.app) : home.app
    var row = rows[app.id] || (rows[app.id] = { key: app.id, app: app, share: 0, size: 0, window: "", most: -1 })
    var share = round.ticks ? entry.ticks / round.ticks : 0
    row.share += share
    row.size += entry.size
    // A program in several windows leads to the one where it does the most.
    if (home) { if (share + entry.size / 1e13 > row.most) { row.most = share + entry.size / 1e13; row.window = home.address } }
  })
  return Object.keys(rows).map(function(key) {
    var row = rows[key], before = was[key]
    if (before) row.share = round.ticks ? before.share * 0.4 + row.share * 0.6 : before.share
    row.busy = row.share >= (before && before.busy ? BUSY * 0.6 : BUSY)
    return row
  }).sort(function(a, b) { return b.busy - a.busy || (a.busy ? b.share - a.share : b.size - a.size) || (a.key < b.key ? -1 : 1) })
}

// A smooth line through `values` (0 to 1, oldest first, the last at the right
// edge) as an SVG path, `count` values wide, and the hill under it. It never swings
// past a value: the slopes are held to Fritsch and Carlson's limit.
function histogram(values, count, width, height) {
  if (!count || width <= 0 || height <= 0) return { line: "", hill: "" }
  var dx = width / count, w = Math.max(dx * 0.65, dx - 2), path = ""
  var data = values.slice(-count)
  for (var i = 0; i < data.length; i++) {
    var x = (count - data.length + i) * dx, y = height * (1 - Math.min(1, Math.max(0, data[i])))
    path += "M" + x + " " + height + "V" + y + "h" + w + "V" + height + "Z"
  }
  return { line: "", hill: path }
}

function curve(values, count, width, height) {
  var n = values.length
  if (n < 2) return { line: "", hill: "" }
  var step = width / (count - 1), from = width - (n - 1) * step
  var y = values.map(function(v) { return (1 - Math.min(1, Math.max(0, v))) * height })
  var rise = [], slope = []
  for (var i = 0; i < n - 1; i++) rise.push(y[i + 1] - y[i])
  for (i = 0; i < n; i++) {
    var a = rise[i - 1], b = rise[i]
    slope.push(a === undefined ? b : b === undefined ? a : a * b <= 0 ? 0 : 2 * a * b / (a + b))
  }
  var at = function(v) { return Math.round(v * 100) / 100 }
  var path = "M" + at(from) + " " + at(y[0])
  for (i = 0; i < n - 1; i++)
    path += "C" + [from + (i + 1 / 3) * step, y[i] + slope[i] / 3, from + (i + 2 / 3) * step, y[i + 1] - slope[i + 1] / 3, from + (i + 1) * step, y[i + 1]].map(at).join(" ")
  return { line: path, hill: path + "L" + at(width) + " " + at(height) + "L" + at(from) + " " + at(height) + "Z" }
}

function push(history, value, length) {
  return history.concat([value]).slice(-length)
}

if (typeof module !== "undefined") module.exports = {
  cpu: cpu, cpuShare: cpuShare, memory: memory, network: network, rate: rate, size: size, cores: cores, round: round, programs: programs, curve: curve, histogram: histogram, push: push
}
