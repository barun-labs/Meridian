// Shortcuts, as Hyprland writes them and as they are on the keys. Pure functions, tested
// by model_test.js. Qt numbers a letter or a digit by its character.
var MODS = ["SUPER", "CTRL", "ALT", "SHIFT"]
var KEYS = { 0x20: "SPACE", 0x01000004: "RETURN", 0x01000005: "KP_ENTER", 0x01000001: "TAB", 0x01000002: "TAB", 0x01000003: "BACKSPACE", 0x01000000: "ESCAPE", 0x01000006: "INSERT", 0x01000007: "DELETE",
  0x01000010: "HOME", 0x01000011: "END", 0x01000016: "PAGE_UP", 0x01000017: "PAGE_DOWN", 0x01000012: "LEFT", 0x01000013: "UP", 0x01000014: "RIGHT", 0x01000015: "DOWN", 0x01000009: "PRINT", 0x01000008: "PAUSE" }
var SHOWN = { SUPER: "Super", CTRL: "Ctrl", ALT: "Alt", SHIFT: "Shift", SPACE: "Space", RETURN: "Enter", KP_ENTER: "Enter", TAB: "Tab", BACKSPACE: "Backspace", ESCAPE: "Esc", INSERT: "Ins", DELETE: "Del", HOME: "Home", END: "End", PAGE_UP: "PgUp", PAGE_DOWN: "PgDn", LEFT: "\u2190", RIGHT: "\u2192", UP: "\u2191", DOWN: "\u2193", PRINT: "Print", PAUSE: "Pause" }
// The keys that give another character with each layout go by their place.
var PLACES = { 10: "1", 11: "2", 12: "3", 13: "4", 14: "5", 15: "6", 16: "7", 17: "8", 18: "9", 19: "0", 20: "-", 21: "=", 34: "[", 35: "]", 47: ";", 48: "'", 49: "`", 51: "\\", 59: ",", 60: ".", 61: "/" }

function modifier(key) { return key >= 0x01000020 && key <= 0x01000026 || key === 0x01001103 || key === 0 || key === 0x01ffffff }
// "" for one that would take a plain letter away from everything else.
function write(key, place, held) {
  var name = KEYS[key] || (key >= 0x41 && key <= 0x5a ? String.fromCharCode(key) : key >= 0x01000030 && key <= 0x01000052 ? "F" + (key - 0x0100002f) : place > 8 ? "code:" + place : "")
  var mods = MODS.filter(function(mod) { return held[mod] })
  if (!name || !/^F\d/.test(name) && !mods.some(function(mod) { return mod !== "SHIFT" })) return ""
  return mods.concat([name]).join(" + ")
}
function read(chord) { return String(chord).split(" + ").filter(Boolean).map(function(key) { var at = key.match(/^code:(\d+)$/); return at ? PLACES[at[1]] || "#" + at[1] : SHOWN[key.toUpperCase()] || key }) }

// The same for every way of writing one, to find what else is on it. `mask` is Hyprland's.
function mark(chord) { var parts = String(chord).toUpperCase().split(" + "), key = parts.pop(), at = key.match(/^CODE:(\d+)$/); return MODS.filter(function(mod) { return parts.indexOf(mod) >= 0 }).join("+") + "|" + (at && PLACES[at[1]] ? PLACES[at[1]] : key) }
var MASK = { SHIFT: 1, CTRL: 4, ALT: 8, SUPER: 64 }
function bound(mask, key, code) { return MODS.filter(function(mod) { return mask & MASK[mod] }).join("+") + "|" + (code ? PLACES[code] || "CODE:" + code : String(key).toUpperCase()) }

if (typeof module !== "undefined") module.exports = { modifier: modifier, write: write, read: read, mark: mark, bound: bound }
