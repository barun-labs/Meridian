// node state/build.js  writes a property into Prefs.qml for each setting in model/Settings.js.
// Each has a type, so a change of one setting is told only to what hangs on that one.
const fs = require("node:fs"), path = require("node:path"), { SHAPE } = require("../model/Settings.js")
const file = path.join(__dirname, "Prefs.qml"), type = { boolean: "bool", number: "int", string: "string" }
const lines = Object.entries(SHAPE).map(([name, shape]) => shape.check
  // By its text, for the same reason.
  ? `  readonly property string ${name}Text: JSON.stringify(values.${name})\n  readonly property var ${name}: JSON.parse(${name}Text)`
  : `  readonly property ${type[typeof shape.start]} ${name}: values.${name}`)
const whole = fs.readFileSync(file, "utf8"), next = whole.replace(/(  \/\/ <made by build.js>\n)[\s\S]*?(  \/\/ <\/made>)/, (_, a, b) => a + lines.join("\n") + "\n" + b)
if (process.argv[2] === "check") process.exit(next === whole ? 0 : 1)
fs.writeFileSync(file, next)
