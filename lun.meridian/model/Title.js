// The focused window's title in the bar. Pure functions, tested by model_test.js.

function words(text) { return String(text || "").toLowerCase().replace(/[^a-z0-9\u00c0-\uffff]+/g, " ").trim() }

// Marks a program puts before or after its title to say how it is doing: stars,
// dots, spinners, emoji. In a bar they are noise, and a turning one repaints it.
var MARK = "(?:[\\u2022\\u2219\\u2190-\\u23ff\\u25a0-\\u27bf\\u2800-\\u28ff\\u2b00-\\u2bff\\ue000-\\uf8ff\\ufe0f\\u200d*]|[\\ud83c-\\ud83e][\\udc00-\\udfff]|[\\udb80-\\udbff][\\udc00-\\udfff])"
var BEFORE = new RegExp("^(?:" + MARK + "+\\s+)+"), AFTER = new RegExp("(?:\\s+" + MARK + "+)+$")
function clean(title) {
  var text = String(title || "").replace(/[\u0000-\u001f\u007f\u200e\u200f\u202a-\u202e\u2066-\u2069]+/g, " ").trim()
  return text.replace(BEFORE, "").replace(AFTER, "") || text
}

// A spinner in front of a title: the program is at work. A coding agent shows a
// still mark, or none, once it waits for an answer.
function busy(title) { return /^\s*[\u25d0-\u25d7\u25dc-\u25e1\u2800-\u28ff]/.test(String(title || "")) }

// "Inbox (3) - Gmail - Google Chrome" under Google Chrome is "Inbox (3) - Gmail":
// the app is already named in front of it. A terminal that gives its own name as the
// title says nothing about the program in it.
function trim(title, app, terminal) {
  var text = clean(title), name = words(app)
  if (terminal && words(text) === words(terminal)) return ""
  if (!name) return text
  if (words(text) === name) return ""
  var cut = text.match(/^(.*\S)\s*(?:[-\u2013\u2014|\u00b7\u2022:]|\u2212)\s+(\S.*?)$/)
  if (cut) {
    var tail = words(cut[2])
    if (tail && (name.indexOf(tail) >= 0 || tail.indexOf(name) >= 0) && tail.length <= name.length + 16) return cut[1]
  }
  return text
}

if (typeof module !== "undefined") module.exports = { clean: clean, busy: busy, trim: trim }
