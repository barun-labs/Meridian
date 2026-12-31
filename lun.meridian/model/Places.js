// Finds cities in data/cities.txt. The text is searched as it lies, so nothing has to
// be read into tables and kept. Pure functions, tested by model_test.js.

var SHORT = { usa: "US", us: "US", uk: "GB", uae: "AE", england: "GB", scotland: "GB", korea: "KR", holland: "NL" }

function escape(text) { return text.replace(/[.*+?^${}()|[\]\\\/-]/g, "\\$&") }

function place(line, countries) {
  var fields = line.split("|")
  return { name: fields[0], country: countries(fields[1]), lat: Number(fields[2]), lon: Number(fields[3]), zone: fields[4] }
}

// The likeliest first: called exactly that, then beginning so, then with a word
// beginning so, and in each the larger city first. A country gives its cities.
function search(text, query, limit) {
  var typed = String(query || "").trim().replace(/\s+/g, " ").slice(0, 60)
  if (!typed || !text) return []
  var q = escape(typed), found = [], names = {}
  function countries(code) {
    if (names[code] === undefined) { var match = text.match(new RegExp("^=" + code + "\\|(.*)$", "m")); names[code] = match ? match[1] : code }
    return names[code]
  }
  function add(pattern, most) {
    var each = new RegExp(pattern, "gim"), match
    while (found.length < limit && most-- > 0 && (match = each.exec(text))) if (found.indexOf(match[0]) < 0) found.push(match[0])
  }
  var land = SHORT[typed.toLowerCase()] || (text.match(new RegExp("^=(..)\\|" + q + "$", "im")) || [])[1]
  if (!land && typed.length > 3) land = (text.match(new RegExp("^=(..)\\|" + q, "im")) || [])[1]
  add("^" + q + "\\|.*$", limit)
  add("^[^=|#\\n][^|\\n]*\\|..\\|[^|\\n]*\\|[^|\\n]*\\|[^|\\n]*\\|(?:[^|\\n]*, )?" + q + "(?:,.*)?$", limit)
  if (land) add("^[^=|#\\n][^|\\n]*\\|" + land + "\\|.*$", limit)
  add("^" + q + "[^|\\n]*\\|.*$", limit)
  add("^[^=|#\\n][^|\\n]*[ '-]" + q + "[^|\\n]*\\|.*$", limit)
  add("^[^=|#\\n][^|\\n]*\\|..\\|[^|\\n]*\\|[^|\\n]*\\|[^|\\n]*\\|(?:[^|\\n]*[ ,])?" + q + ".*$", limit)
  return found.map(function(line) { return place(line, countries) })
}

if (typeof module !== "undefined") module.exports = { search: search }
