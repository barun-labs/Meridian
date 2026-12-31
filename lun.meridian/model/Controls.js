// What the status cluster and the control centre say. Pure functions, tested by
// model_test.js. Icons are named here and drawn from Icons.js.

// NetworkManager's strengths, 0 to 1, in Omarchy's own steps.
function bars(strength) { var s = strength * 100; return s >= 60 ? 4 : s >= 50 ? 3 : s >= 40 ? 2 : s >= 15 ? 1 : 0 }

// "5G" from a frequency in MHz, or nothing when it is not known.
function band(mhz) {
  var f = parseInt(mhz, 10)
  return f >= 2400 && f < 2500 ? "2.4G" : f >= 4900 && f < 5925 ? "5G" : f >= 5925 && f < 7125 ? "6G" : ""
}

function tenth(share) { return Math.max(0, Math.min(9, Math.floor(share * 10))) }

// Seconds as [hours, minutes], to the minute, or null when there is nothing to say.
function duration(seconds) {
  var minutes = Math.round(seconds / 60)
  return minutes > 0 && minutes < 100 * 60 ? [Math.floor(minutes / 60), minutes % 60] : null
}

function clean(label) {
  return String(label || "").trim().replace(/^built-?in audio\s+/i, "").replace(/\s+(output|input)$/i, "").replace(/\bMicrophones\b/g, "Microphone")
}

// What a Bluetooth device is, from BlueZ's icon name.
function kind(icon) {
  var name = String(icon || "")
  return /headset/.test(name) ? "headset" : /headphone|audio/.test(name) ? "headphones" : /keyboard/.test(name) ? "keyboard" : /mouse|tablet/.test(name) ? "mouse"
    : /phone/.test(name) ? "phone" : /gaming|joystick/.test(name) ? "gamepad" : /watch/.test(name) ? "watch" : /computer/.test(name) ? "laptop" : "bluetooth"
}

function output(name, label) {
  var text = (String(name || "") + " " + String(label || "")).toLowerCase()
  return /headphone|headset|earbud|airpod/.test(text) ? "headphones" : /bluez/.test(text) ? "bluetooth" : /hdmi|displayport|display/.test(text) ? "monitor" : "speaker"
}

// The network in use first, then the ones it knows, then by strength; one line for
// each name. Names in `seen` keep the order they were seen in: a list that sorts
// itself again under the pointer gets the wrong network pressed.
function networks(list, seen) {
  var found = {}
  list.forEach(function(net) {
    var kept = found[net.name]
    if (!net.name) return
    if (!kept || net.connected || (!kept.connected && net.strength > kept.strength)) found[net.name] = net
  })
  var place = function(net) { var at = (seen || []).indexOf(net.name); return at < 0 ? 1e6 : at }
  return Object.keys(found).map(function(name) { return found[name] }).sort(function(a, b) {
    return (place(a) - place(b)) || (b.connected - a.connected) || (b.known - a.known) || (bars(b.strength) - bars(a.strength)) || a.name.localeCompare(b.name)
  })
}

if (typeof module !== "undefined") module.exports = {
  bars: bars, band: band, tenth: tenth, duration: duration, clean: clean, kind: kind, output: output, networks: networks
}
