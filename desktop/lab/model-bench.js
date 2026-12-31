// node desktop/lab/model-bench.js [path/to/lun.meridian]
// CPU work in the JS models only. bench.py panel measures actual input to display.
const fs = require("node:fs"), path = require("node:path")
const dir = path.resolve(process.argv[2] || "lun.meridian")
const L = require(path.join(dir, "model/Launcher.js")), S = require(path.join(dir, "model/Settings.js"))
const labels = require(path.join(dir, "i18n/en.json"))
const menu = L.entries(fs.readFileSync("/usr/share/omarchy/default/omarchy/omarchy-menu.jsonc", "utf8"), "")
const prepared = L.prepare && L.prepare(menu)
const queries = ["gr", "gro", "grok", "font", "setup", "sound", "editor", "terminal"]
const windows = [{ address: "1", app: "Foot", title: "Grok Bot", icon: "foot", space: 1 }]
const saved = Array.from({ length: 12 }, (_, at) => ({ name: "Look " + at, values: { barSize: 30 + at, barGround: "glass", corners: 8 + at } }))
const prefs = S.clean({ looks: saved })
const describe = name => {
  const shape = S.SHAPE[name], page = shape.on.split("/")[0]
  return { title: labels["set." + name], more: [labels["page." + page], labels["page." + page + ".about"], labels["set." + name + ".note"]].join(" ") }
}
const settings = S.searchIndex ? S.searchIndex(describe) : describe
function measure(name, count, task) {
  let check = 0
  for (let i = 0; i < 100; i++) check += task(i)
  const samples = []
  for (let run = 0; run < 7; run++) {
    const start = performance.now()
    for (let i = 0; i < count; i++) check += task(i)
    samples.push((performance.now() - start) * 1000 / count)
  }
  console.log(name, samples.sort((a, b) => a - b)[3].toFixed(2), "µs/op", "checksum", check)
}
console.log("Meridian", require(path.join(dir, "manifest.json")).version, menu.length, "menu entries")
measure("launcher menu and windows", 500, i => {
  const q = queries[i % queries.length]
  return (prepared ? L.ranked(q, L.candidates(q, [], prepared, {}, 0, true), windows, 24, false) : L.results(q, [], windows, menu, {}, 0, 24)).length
})
measure("settings search", 500, i => S.find(queries[i % queries.length], settings).length)
measure("slider with 12 looks", 250, i => {
  const edit = { glass: 40 + (i % 60) }
  return (S.patch ? S.patch(prefs, edit) : S.clean(Object.assign({}, prefs, edit))).glass
})
