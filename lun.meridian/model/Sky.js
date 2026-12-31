// The sun over a place, and the colours of the sky in a theme's own palette.
// Pure functions, tested by model_test.js. The shaders in sky/ do the same sums
// per pixel: the sine of the sun's height at a time of day is
//   a + b * cos(2 pi (time - noon)),   time and noon as shares of a day.

var RAD = Math.PI / 180

function dayOfYear(year, month, day) {
  return Math.round((Date.UTC(year, month, day) - Date.UTC(year, 0, 1)) / 86400000) + 1
}

// `offset` is the time zone the answer is in, in minutes from UTC (NOAA's short form).
function path(year, month, day, lat, lon, offset) {
  var g = 2 * Math.PI / 365 * (dayOfYear(year, month, day) - 0.5)
  var equation = 229.18 * (0.000075 + 0.001868 * Math.cos(g) - 0.032077 * Math.sin(g) - 0.014615 * Math.cos(2 * g) - 0.040849 * Math.sin(2 * g))
  var tilt = 0.006918 - 0.399912 * Math.cos(g) + 0.070257 * Math.sin(g) - 0.006758 * Math.cos(2 * g)
    + 0.000907 * Math.sin(2 * g) - 0.002697 * Math.cos(3 * g) + 0.00148 * Math.sin(3 * g)
  var noon = (720 - 4 * lon - equation + offset) / 1440
  return { a: Math.sin(lat * RAD) * Math.sin(tilt), b: Math.cos(lat * RAD) * Math.cos(tilt), noon: noon - Math.floor(noon) }
}

function height(sun, minute) { return sun.a + sun.b * Math.cos(2 * Math.PI * (minute / 1440 - sun.noon)) }

// Rise and set in minutes, or null for both in the polar day and night. The
// sun counts as up from 0.833 degrees below, as its edge and the air allow.
function times(sun) {
  var noon = sun.noon * 1440, cosine = (Math.sin(-0.833 * RAD) - sun.a) / sun.b
  if (Math.abs(cosine) > 1) return { rise: null, noon: noon, set: null }
  var half = Math.acos(cosine) / (2 * Math.PI) * 1440
  return { rise: (noon - half + 1440) % 1440, noon: noon, set: (noon + half) % 1440 }
}

// ---- colours, as [r, g, b] from 0 to 1

function rgb(hex) {
  var n = parseInt(String(hex).slice(1), 16)
  return [(n >> 16 & 255) / 255, (n >> 8 & 255) / 255, (n & 255) / 255]
}
function hex(c) { return "#" + c.map(function(v) { return ("0" + Math.round(Math.min(1, Math.max(0, v)) * 255).toString(16)).slice(-2) }).join("") }
function mix(a, b, share) { return a.map(function(v, i) { return v + (b[i] - v) * share }) }

function luminance(c) {
  var l = c.map(function(v) { return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4) })
  return 0.2126 * l[0] + 0.7152 * l[1] + 0.0722 * l[2]
}
function contrast(a, b) {
  var x = luminance(a), y = luminance(b)
  return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05)
}

// A theme's colors.toml. Every colour the sky needs, with the nearest kin of one
// a theme leaves out.
function palette(text) {
  var found = {}
  String(text || "").split("\n").forEach(function(line) {
    var match = line.match(/^\s*([a-z0-9_]+)\s*=\s*["']?(#[0-9A-Fa-f]{6})["']?/)
    if (match) found[match[1]] = match[2]
  })
  var pick = function() {
    for (var i = 0; i < arguments.length; i++) if (found[arguments[i]]) return found[arguments[i]]
    return "#808080"
  }
  var ground = pick("background", "color0"), ink = pick("foreground", "color7")
  var names = ["red", "orange", "yellow", "green", "cyan", "blue", "magenta"], all = []
  names.concat(names.map(function(name) { return "bright_" + name }), ["accent"], found.red ? [] : [1, 2, 3, 4, 5, 6, 9, 10, 11, 12, 13, 14].map(function(n) { return "color" + n }))
    .forEach(function(name) { if (found[name]) all.push(found[name]) })
  return {
    all: all,
    ground: ground, ink: ink, accent: pick("accent", "blue", "color4"),
    red: pick("red", "color1", "accent"), orange: pick("orange", "bright_red", "red", "color1"), yellow: pick("yellow", "color3", "orange"),
    green: pick("green", "color2", "accent"), cyan: pick("cyan", "color6", "accent"), blue: pick("blue", "color4", "accent"),
    magenta: pick("magenta", "color5", "accent"), light: luminance(rgb(ground)) > luminance(rgb(ink))
  }
}

// Hue in degrees, saturation from 0 to 1, and how much colour there is to see: a
// near black can be saturated and still be a black.
function hue(c) {
  var most = Math.max(c[0], c[1], c[2]), span = most - Math.min(c[0], c[1], c[2])
  var at = !span ? 0 : most === c[0] ? (c[1] - c[2]) / span : most === c[1] ? 2 + (c[2] - c[0]) / span : 4 + (c[0] - c[1]) / span
  return { degrees: (at * 60 + 360) % 360, strength: most ? span / most : 0, colour: span }
}

// The theme's colour nearest to a hue. Told by hue, not by name, as a theme may
// well call its pink "cyan". A theme without one near keeps the colour it names.
function nearest(p, degrees, named) {
  var best = named, least = 62
  p.all.forEach(function(colour) {
    var it = hue(rgb(colour)), away = Math.abs((it.degrees - degrees + 540) % 360 - 180) + (1 - it.strength) * 24
    if (it.colour > 0.09 && away < least) { least = away; best = colour }
  })
  return rgb(best)
}

// The five colours the sky passes through as the sun climbs.
function sky(p) {
  var calm = hue(rgb(p.cyan)).strength < hue(rgb(p.blue)).strength ? p.cyan : p.blue
  var dusk = nearest(p, 295, p.magenta), deep = mix(nearest(p, 228, p.blue), dusk, 0.2)
  return {
    night: hex(mix(rgb(p.ground), deep, p.light ? 0.75 : 0.5)),
    dusk: hex(mix(dusk, rgb(p.red), 0.15)),
    rose: hex(mix(nearest(p, 5, p.red), nearest(p, 24, p.orange), 0.3)),
    gold: hex(mix(nearest(p, 24, p.orange), nearest(p, 46, p.yellow), 0.6)),
    day: hex(nearest(p, 207, calm))
  }
}

var STOPS = { skyNight: "night", skyDusk: "dusk", skyRose: "rose", skyGold: "gold", skyDay: "day" }
var PALETTES = {
  theme: ["theme", "theme", "theme", "theme", "theme"],
  ember: ["#291b48", "#9a5098", "#ff6869", "#ffbc62", "#6dabdc"],
  lagoon: ["#072e46", "#287783", "#ff9580", "#ffe192", "#40d6c5"],
  polar: ["#101d46", "#706bdb", "#68e5b4", "#c5ffdf", "#66c9ff"],
  iris: ["#292051", "#905aff", "#fa8cdf", "#ffceb1", "#a6a2ff"],
  pearl: ["#303849", "#778499", "#c6a59f", "#f0ddc2", "#b8d3e4"]
}
function colours(name) {
  var out = {}
  Object.keys(STOPS).forEach(function(key, i) { out[key] = PALETTES[name][i] })
  return out
}
function painted(p, theme, values) {
  var out = {}
  Object.keys(STOPS).forEach(function(key) {
    var stop = STOPS[key], value = values[key]
    out[stop] = !value || value === "theme" ? theme[stop] : value.charAt(0) === "#" ? value : p[value] || theme[stop]
  })
  return out
}

function step(from, to, value) { var x = Math.min(1, Math.max(0, (value - from) / (to - from))); return x * x * (3 - 2 * x) }

// The sky's colour under a sun that high, as common.glsl has it.
function at(sky, height) {
  var c = mix(rgb(sky.night), rgb(sky.dusk), step(-0.34, -0.13, height))
  c = mix(c, rgb(sky.rose), step(-0.15, -0.01, height))
  c = mix(c, rgb(sky.gold), step(-0.02, 0.12, height))
  return mix(c, rgb(sky.day), step(0.10, 0.42, height))
}

// The light of the hour: the sun's while it is up, the moon's when it is not.
function lamp(p, sky, height) {
  var sun = mix(at(sky, height), [1, 1, 1], p.light ? 0 : 0.45), moon = mix(rgb(p.ink), rgb(sky.night), 0.15)
  return hex(mix(moon, sun, step(-0.12, 0.02, height)))
}

// A sky colour that can carry small text against the theme's background.
function accent(p, sky, height) {
  var tone = at(sky, height), ground = rgb(p.ground), ink = rgb(p.ink)
  if (contrast(ground, tone) >= 4.6) return hex(tone)
  return hex(mix(tone, ink, least(0, 1, function(t) { return contrast(ground, mix(tone, ink, t)) >= 4.6 })))
}

// ---- reading

// The theme's ground or ink, whichever is read better over `color`.
function readable(p, color) { return contrast(rgb(color), rgb(p.ground)) >= contrast(rgb(color), rgb(p.ink)) ? p.ground : p.ink }

// The least value from `low` to `high` that `good` accepts, or `high`.
function least(low, high, good) {
  if (good(low)) return low
  for (var i = 0; i < 9; i++) { var middle = (low + high) / 2; if (good(middle)) high = middle; else low = middle }
  return high
}

// How strongly the ink is drawn to stand out from the ground by `ratio`. Themes
// differ: a second line reads at half strength in one, and needs 0.8 in another.
function strength(p, ratio, floor) {
  var ground = rgb(p.ground), ink = rgb(p.ink)
  return least(floor, 1, function(share) { return contrast(mix(ground, ink, share), ground) >= ratio })
}

// How solid the bar's ground is, so that the quiet text on it, drawn at `strength`,
// reads over any wallpaper: at worst a white one behind a dark theme, or a black one
// behind a light theme.
function veil(p, strength) {
  var ground = rgb(p.ground), ink = rgb(p.ink), worst = p.light ? [0, 0, 0] : [1, 1, 1]
  return least(0.62, 1, function(share) { var back = mix(worst, ground, share); return contrast(back, mix(back, ink, strength)) >= 4.5 })
}

// The day panel's sky at `up` (0 on the land, 1 overhead), as scene.frag paints it
// with these shares of the sky's colours over the theme's ground.
function atmosphere(p, sky, height) {
  var ground = rgb(p.ground), daylight = step(-0.18, 0.22, height), low = step(-0.30, -0.02, height) * (1 - step(0.10, 0.55, height))
  var zenith = mix(rgb(sky.night), rgb(sky.day), step(-0.12, 0.45, height) * 0.8)
  var rim = mix(at(sky, height), [1, 1, 1], p.light ? 0 : 0.12 * daylight)
  var belt = mix(rgb(sky.rose), rgb(sky.dusk), 0.5)
  return function(up, overhead, along) {
    var rise = Math.pow(up, 0.55)
    return mix(mix(mix(ground, rim, along), mix(ground, zenith, overhead), rise), mix(ground, belt, along * 0.75),
      low * 0.75 * step(0.05, 0.45, rise) * (1 - step(0.45, 1, rise)))
  }
}
function air(p, sky, height, up, overhead, along) { return atmosphere(p, sky, height)(up, overhead, along) }

// How strongly small text is drawn over the sky.
function over(p) { return strength(p, 5.4, 0.85) }

// Those shares for one moment, and how far the sky steps back behind the date: as
// much sky as the theme's ink can still be read over.
function shares(p, sky, height, drawn) {
  var ground = rgb(p.ground), ink = rgb(p.ink), daylight = step(-0.18, 0.22, height), along = 0.42 + 0.32 * daylight
  var sample = atmosphere(p, sky, height)
  if (drawn === undefined) drawn = over(p)
  function reads(back) { return contrast(back, mix(back, ink, drawn)) >= 4.5 }
  var most = 0.26 + 0.18 * daylight
  // A custom sky can be pure white or black. If even the horizon's spill
  // washes out the caption, reduce that before choosing the overhead colour.
  if (!reads(sample(0.85, 0, along))) {
    var desired = along
    along -= least(0, desired, function(less) { return reads(sample(0.85, 0, desired - less)) })
  }
  var overhead = most - least(0, most, function(less) { return reads(sample(0.85, most - less, along)) })
  var back = sample(0.22, overhead, along)
  var veil = least(0, 0.92, function(share) { return reads(mix(back, ground, share)) })
  return { overhead: overhead, along: along, veil: veil }
}

if (typeof module !== "undefined") module.exports = {
  PALETTES: PALETTES, STOPS: STOPS, colours: colours, painted: painted, accent: accent,
  at: at, lamp: lamp, hue: hue, nearest: nearest, readable: readable, strength: strength, veil: veil, air: air, shares: shares, over: over, path: path, height: height, times: times, rgb: rgb, hex: hex, mix: mix, luminance: luminance, contrast: contrast, palette: palette, sky: sky, dayOfYear: dayOfYear
}
