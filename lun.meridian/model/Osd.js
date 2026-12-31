// What a request for the pop-up asks to see. Pure functions, tested by model_test.js.

// The name in Icons.js for one of the names Omarchy's scripts send. A name that is
// none of them is the glyph itself.
var signs = {
  "volume-muted": "volumeOff", "volume-mute": "volumeOff", "muted": "volumeOff", "mute": "volumeOff",
  "volume": "volume", "volume-low": "volume", "volume-medium": "volume", "volume-high": "volume", "": "volume",
  "microphone-muted": "microphoneOff", "microphone-off": "microphoneOff", "mic-muted": "microphoneOff", "mic-off": "microphoneOff", "microphone": "microphone", "mic": "microphone",
  "brightness": "sun", "display": "sun", "keyboard": "keyboard", "touchpad": "touchpad", "touch": "touch", "touchscreen": "touch",
  "reboot": "restart", "restart": "restart", "shutdown": "power", "power": "power", "poweroff": "power", "logout": "logout", "sign-out": "logout", "leave": "logout",
  "media": "music", "player": "music", "media-source": "music", "player-source": "music", "media-play": "play", "player-play": "play",
  "media-pause": "pause", "player-pause": "pause", "media-next": "next", "player-next": "next", "media-previous": "previous", "player-previous": "previous"
}
function sign(name) {
  var known = signs[String(name || "").toLowerCase()]
  return known || String(name)
}

// { sign, level 0 to 1 or -1 for none, text, muted, duration in ms, 0 to stay }
function asked(payload) {
  var p
  try { p = JSON.parse(payload || "{}") } catch (error) { return null }
  if (!p || typeof p !== "object") return null
  var text = String(p.message || "").slice(0, 300), value = parseInt(p.value, 10), most = Math.max(1, parseInt(p.max, 10) || 100), duration = parseInt(p.duration, 10)
  var name = sign(p.icon)
  return {
    sign: name, text: text, muted: /Off$/.test(name),
    level: text === "" && !isNaN(value) ? Math.max(0, Math.min(1, value / most)) : -1,
    sink: String(p.audioSink || ""), duration: isNaN(duration) ? 1200 : Math.max(0, duration)
  }
}

if (typeof module !== "undefined") module.exports = { sign: sign, asked: asked }
