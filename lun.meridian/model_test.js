// node --test model_test.js
const assert = require("node:assert/strict")
const fs = require("node:fs")
const path = require("node:path")
const test = require("node:test")
const Day = require("./model/Day.js")
const Load = require("./model/Load.js")
const Sky = require("./model/Sky.js")
const Controls = require("./model/Controls.js")
const Title = require("./model/Title.js")
const Apps = require("./model/Apps.js")
const Settings = require("./model/Settings.js")
const Places = require("./model/Places.js")
const Launcher = require("./model/Launcher.js")
const Osd = require("./model/Osd.js")
const Looks = require("./model/Looks.js")
const Items = require("./model/Items.js")
const Pages = require("./model/Pages.js")
const Chords = require("./model/Chords.js")
const Signs = require("./model/Signs.js")
const Icons = {}; require("node:vm").runInNewContext(fs.readFileSync(path.join(__dirname, "model/Icons.js"), "utf8"), Icons)
const { execFileSync } = require("node:child_process")
const os = require("node:os")
const Keys = require("./kit/Keys.js")

const KL = 480, DUBAI = 240, LONDON = 0, NY = -300, LA = -480, KOLKATA = 330
const near = (actual, clock, slack = 3) => {
  const [h, m] = clock.split(":").map(Number)
  assert.ok(Math.abs(actual - (h * 60 + m)) <= slack, `${Day.clockText(actual)} is not about ${clock}`)
}
const about = (actual, wanted, slack) => assert.ok(Math.abs(actual - wanted) <= slack, `${actual} is not about ${wanted}`)
const read = file => fs.readFileSync(path.join(__dirname, file), "utf8")
const qml = (dir = ".") => fs.readdirSync(path.join(__dirname, dir), { withFileTypes: true }).flatMap(e => e.isDirectory() ? qml(path.join(dir, e.name)) : /\.qml$/.test(e.name) ? [path.join(dir, e.name)] : [])
const themes = ["/usr/share/omarchy/themes", process.env.HOME + "/.config/omarchy/themes"].flatMap(dir => fs.existsSync(dir) ? fs.readdirSync(dir).map(name => [name, path.join(dir, name, "colors.toml")]) : [])
  .filter(([, file]) => fs.existsSync(file)).map(([name, file]) => [name, Sky.palette(fs.readFileSync(file, "utf8"))])

// ---------------------------------------------------------------- the sun and the sky

test("sun times match published ones", () => {
  const at = (...where) => Sky.times(Sky.path(...where))
  const kl = at(2026, 11, 31, 3.139, 101.687, KL)
  near(kl.rise, "07:20"); near(kl.noon, "13:16"); near(kl.set, "19:13")
  const london = at(2026, 5, 21, 51.507, -0.128, 60)
  near(london.rise, "04:43"); near(london.set, "21:21")
  const newYork = at(2026, 2, 20, 40.713, -74.006, -240)
  near(newYork.rise, "06:59"); near(newYork.set, "19:08")
})

test("no sunrise in the polar night, and the sun is highest at noon", () => {
  const tromso = Sky.path(2026, 11, 21, 69.65, 18.96, 60)
  assert.equal(Sky.times(tromso).rise, null)
  near(Sky.times(tromso).noon, "11:42")
  const kl = Sky.path(2026, 11, 31, 3.139, 101.687, KL), noon = Sky.times(kl).noon
  about(Sky.height(kl, noon), Math.sin((90 - 3.139 - 23.1) * Math.PI / 180), 0.01)
  assert.ok(Sky.height(kl, noon) > Sky.height(kl, noon - 60) && Sky.height(kl, noon) > Sky.height(kl, noon + 60))
  about(Sky.height(kl, Sky.times(kl).rise), Math.sin(-0.833 * Math.PI / 180), 0.0001)
})

test("the sky's colours are told by hue, not by name", () => {
  // Rose Pine calls its pink "cyan"; Oxocarbon calls its cyan "red".
  const day = text => Sky.hue(Sky.rgb(Sky.sky(Sky.palette(text)).day)).degrees
  about(day('background = "#faf4ed"\nforeground = "#575279"\ncyan = "#d7827e"\nblue = "#56949f"\nred = "#b4637a"'), 189, 2)
  about(day('background = "#161616"\nforeground = "#f2f4f8"\naccent = "#33b1ff"\nred = "#3ddbd9"\ncyan = "#ff7eb6"\nblue = "#42be65"'), 203, 2)
  // Without a blue in it, a theme keeps what it has, the calmer of the two.
  assert.equal(Sky.sky(Sky.palette('background = "#121212"\nforeground = "#bebebe"\ncyan = "#bebebe"\nblue = "#e68e0d"')).day, "#bebebe")
  // A theme with only the numbered colours, and one with none at all.
  assert.equal(Sky.palette('background = "#000000"\nforeground = "#ffffff"\ncolor4 = "#0088ff"').blue, "#0088ff")
  assert.match(Sky.sky(Sky.palette("")).night, /^#[0-9a-f]{6}$/)
})

test("every installed theme's text can be read over its own sky, all day", () => {
  for (const [name, p] of themes) {
    const s = Sky.sky(p), ink = Sky.rgb(p.ink), ground = Sky.rgb(p.ground), drawn = Sky.over(p)
    for (let height = -1; height <= 1; height += 0.05) {
      const k = Sky.shares(p, s, height)
      const reads = (up, strength, veil) => { const back = Sky.mix(Sky.air(p, s, height, up, k.overhead, k.along), ground, veil); return Sky.contrast(back, Sky.mix(back, ink, strength)) }
      const say = what => `${name}, ${what}, sun at ${height.toFixed(2)}`
      assert.ok(reads(0.85, drawn, 0) >= 4.45, say("sunset line"))
      assert.ok(reads(0.33, drawn, k.veil) >= 4.45, say("date"))
      assert.ok(reads(0.22, drawn, k.veil) >= 4.45, say("week"))
      assert.ok(reads(0.6, 1, k.veil) >= 4.45, say("time"))
      assert.ok(k.veil <= 0.75, say("there is still a sky behind the date"))
    }
  }
})

test("second lines and hints are as strong as each theme needs", () => {
  for (const [name, p] of themes) {
    const drawn = share => Sky.contrast(Sky.mix(Sky.rgb(p.ground), Sky.rgb(p.ink), share), Sky.rgb(p.ground))
    const soft = Sky.strength(p, 5.2, 0.6), faint = Sky.strength(p, 3.4, 0.45)
    // The bar lets some of the wallpaper through, whichever that is.
    const over = back => Sky.contrast(back, Sky.mix(back, Sky.rgb(p.ink), soft)), veil = Sky.veil(p, soft)
    for (const wall of [[1, 1, 1], [0, 0, 0]]) assert.ok(over(Sky.mix(wall, Sky.rgb(p.ground), veil)) >= 4.45, `${name}: the bar over ${wall}`)
    assert.ok(drawn(soft) >= 5.15, `${name} soft`); assert.ok(drawn(faint) >= 3.35, `${name} faint`)
    assert.ok(faint < soft && soft <= 1, name)
  }
})

test("every palette round trips, follows the theme when cleared and gives a readable hourly accent", () => {
  const p = Sky.palette('background = "#191921"\nforeground = "#f4eefb"\naccent = "#8099ee"')
  const theme = Sky.sky(p)
  for (const name of Object.keys(Sky.PALETTES)) {
    assert.ok(strings()["sky." + name])
    const stops = Sky.colours(name)
    assert.deepEqual(Object.keys(stops), Object.keys(Sky.STOPS))
    for (const [key, value] of Object.entries(stops)) assert.equal(Settings.one(key, value), value)
    const sky = Sky.painted(p, theme, Settings.clean(stops))
    assert.deepEqual(name === "theme" ? sky : Object.values(sky), name === "theme" ? theme : Sky.PALETTES[name])
    for (const [, palette] of themes.concat([["fallback", p]])) {
      for (const height of [-1, -0.15, 0.01, 0.2, 1]) {
        assert.ok(Sky.contrast(Sky.rgb(Sky.accent(palette, sky, height)), Sky.rgb(palette.ground)) >= 4.5)
      }
    }
  }
  assert.deepEqual(Sky.painted(p, theme, { skyDusk: "ink" }), { ...theme, dusk: p.ink })
})

test("sky captions remain legible over presets and extreme custom colours", () => {
  const stops = Object.keys(Sky.PALETTES).map(Sky.colours)
  for (const colour of ["#000000", "#ffffff"]) stops.push(Object.fromEntries(Object.keys(Sky.STOPS).map(key => [key, colour])))
  for (const [name, p] of themes) {
    const theme = Sky.sky(p), ground = Sky.rgb(p.ground), ink = Sky.rgb(p.ink), drawn = Sky.over(p)
    for (const values of stops) {
      const sky = Sky.painted(p, theme, values)
      for (const height of [-1, -0.15, 0, 0.2, 0.4, 1]) {
        const k = Sky.shares(p, sky, height, drawn)
        for (const up of [0.22, 0.33, 0.85]) {
          const back = Sky.mix(Sky.air(p, sky, height, up, k.overhead, k.along), ground, up === 0.85 ? 0 : k.veil)
          assert.ok(Sky.contrast(back, Sky.mix(back, ink, drawn)) >= 4.45, name)
        }
      }
    }
  }
})

test("the shader does the sums the model does", () => {
  const scene = read("sky/scene.frag"), common = read("sky/common.glsl"), model = read("model/Sky.js")
  // The numbers in the two of them, side by side.
  for (const [from, to] of [["-0.34", "-0.13"], ["-0.15", "-0.01"], ["-0.02", "0.12"], ["0.10", "0.42"]]) {
    assert.ok(common.includes(`smoothstep(${from}, ${to}, height)`), `common.glsl ${from}`)
    assert.ok(model.includes(`step(${from}, ${to}, height)`), `Sky.js ${from}`)
  }
  for (const [from, to] of [["-0.18", "0.22"], ["-0.30", "-0.02"], ["0.10", "0.55"], ["-0.12", "0.45"], ["0.05", "0.45"]]) {
    assert.ok(scene.includes(`smoothstep(${from}, ${to}, `), `scene.frag ${from}`)
    assert.ok(model.includes(`step(${from}, ${to}, `), `Sky.js ${from}`)
  }
})

// ---------------------------------------------------------------- the day and the load

test("a city's clock, and the day it is on", () => {
  const at = (minute, offset) => { const t = Day.there(minute, offset, KL); return [Day.clockText(t.minute), t.days] }
  assert.deepEqual(at(13 * 60 + 45, DUBAI), ["09:45", 0])
  assert.deepEqual(at(13 * 60 + 45, LA), ["21:45", -1])
  assert.deepEqual(at(0, NY), ["11:00", -1])
  assert.deepEqual(Day.there(23 * 60, KL, NY).days, 1)
  assert.equal(Day.clockText(Day.there(600, KOLKATA, KL).minute), "07:30")
})

test("offsets read as people say them", () => {
  assert.deepEqual([DUBAI, LA, KOLKATA, KL, 540].map(o => Day.offsetText(o, KL)), ["−4h", "−16h", "−2:30h", "", "+1h"])
  assert.deepEqual(Day.parseOffsets("Asia/Dubai +0400\nAsia/Kolkata +0530\nAmerica/New_York -0500\nBad zone x\n"),
    { "Asia/Dubai": 240, "Asia/Kolkata": 330, "America/New_York": -300 })
})

test("the overlap counts who is at work", () => {
  const counts = Day.workCounts([KL, DUBAI, LONDON], KL)
  assert.equal(counts.length, 48)
  assert.equal(counts[17 * 2], 3)      // 17:00 KL, 13:00 Dubai, 09:00 London
  assert.equal(counts[18 * 2], 2)
  assert.equal(counts[4 * 2], 0)
})

test("a list of cities anyone can edit", () => {
  const list = Settings.cities([{ name: "A", zone: "Asia/Dubai", lat: 1, lon: 2 }, { name: "B", zone: "x; rm -rf ~" }, { name: "C", zone: "../etc" },
    null, { zone: "Asia/Dubai" }, { name: "D", zone: "UTC", lat: null, lon: null }])
  assert.deepEqual(list.map(c => [c.name, c.lat]), [["A", 1], ["D", null]])
  assert.equal(Settings.cities("nope"), undefined)
  assert.equal(Settings.cities(Array(20).fill({ name: "A", zone: "UTC" })).length, 8)
  assert.equal(Day.hereCity(list, { "Asia/Dubai": 240, UTC: 480 }, 480), null)
})

test("weeks, days and months", () => {
  assert.equal(Day.isoWeek(2026, 11, 31), 53)
  assert.equal(Day.isoWeek(2027, 0, 1), 53)
  assert.equal(Day.isoWeek(2027, 0, 4), 1)
  assert.equal(Day.dayOfYear(2026, 11, 31), 365)
  assert.equal(Day.dayOfYear(2028, 11, 31), 366)
  const january = Day.month(2026, 11, 1, 1)
  assert.deepEqual([january.year, january.month, january.days.indexOf(1), Math.max(...january.days)], [2027, 0, 4, 31])
})

test("cpu, memory and network readings", () => {
  const a = Load.cpu("cpu  100 0 100 700 100 0 0 0 0 0\ncpu0 1 1 1"), b = Load.cpu("cpu  150 0 150 850 50 0 0 0 0 0")
  assert.equal(Load.cpuShare(a, b), 0.5)
  assert.equal(Load.cpuShare(null, b), 0)
  assert.equal(Load.cpu("garbage"), null)
  assert.deepEqual(Load.memory("MemTotal:  1000 kB\nMemFree: 1 kB\nMemAvailable:  400 kB\n"), { total: 1024000, used: 614400 })
  const dev = "Inter-| Receive\n  lo: 9 0 0 0 0 0 0 0 9 0\nwlan0: 1000 0 0 0 0 0 0 0 50 0\n tailscale0: 500 0 0 0 0 0 0 0 5 0\nenp2s0:7 0 0 0 0 0 0 0 3 0\n"
  assert.deepEqual(Load.network(dev), { down: 1007, up: 53 })
  assert.deepEqual(Load.rate({ down: 7, up: 60 }, { down: 1007, up: 53 }, 2), { down: 500, up: 0 })
  assert.deepEqual([512, 2048, 5 * 1048576, 30 * 1073741824].map(b => Load.size(b).slice(1)), [[0, "B"], [0, "KB"], [1, "MB"], [1, "GB"]])
})

test("what one round of the sampler says", () => {
  const round = Load.round(["D 270 990", "T 400", "C 61", "G 35 1250", "12 1 40 2048 Web Content", "2 0 4 0 kernel", "nonsense", ""])
  assert.deepEqual([round.ticks, round.heat, round.graphics, round.disk], [400, 61, { share: 0.35, clock: 1250 }, { used: 270, total: 990 }])
  assert.deepEqual(round.list, [{ pid: 12, up: 1, ticks: 40, size: 2097152, name: "Web Content" }, { pid: 2, up: 0, ticks: 4, size: 0, name: "kernel" }])
  assert.deepEqual(Load.round([]), { ticks: 0, heat: 0, graphics: null, disk: null, list: [] })
  const stat = (a, b) => `cpu 1 1 1 1 1 1 1 1\ncpu0 ${a} 0 0 100 0 0 0 0 0 0\ncpu1 ${b} 0 0 100 0 0 0 0 0 0\nintr 5`
  assert.deepEqual(Load.cores(stat(0, 0), stat(100, 0)), [1, 0])
  assert.deepEqual(Load.cores("", stat(1, 1)), [0, 0])
})

test("processes count as the app, or the program in a terminal, they belong to", () => {
  const called = entry => ({ id: entry.name, name: entry.name }), windows = [{ pid: 10, address: "w", app: { id: "zen", name: "Zen" }, terminal: false }, { pid: 20, address: "t", app: { id: "alacritty", name: "Alacritty" }, terminal: true }]
  const list = lines => Load.round(["T 1000"].concat(lines))
  const now = (lines, last) => Load.programs(list(lines), windows, called, Apps.shell, last)
  const rows = now(["1 0 0 100 systemd", "10 1 100 1000 zen-bin", "11 10 200 3000 Web Content", "20 1 10 500 alacritty", "21 20 0 10 zsh", "22 21 50 100 claude", "23 22 20 900 node", "30 1 0 9000 onedriver", "31 1 0 0 idle"])
  assert.deepEqual(rows.map(r => [r.key, Math.round(r.share * 1000), r.size / 1024, r.window]), [["zen", 300, 4000, "w"], ["claude", 70, 1000, "t"], ["alacritty", 10, 510, "t"], ["onedriver", 0, 9000, ""], ["systemd", 0, 100, ""]])
  // A share is evened out, and the first round, which has none, keeps what was known.
  assert.equal(Math.round(now(["10 1 0 1000 zen-bin"], rows)[0].share * 1000), 120)
  assert.equal(Load.programs(Load.round(["T 0", "10 1 0 1000 zen-bin"]), windows, called, Apps.shell, rows)[0].share, rows[0].share)
  // Processes that are each other's parents do not hang it.
  assert.equal(now(["5 6 1 1 a", "6 5 1 1 b"]).length, 2)
})

test("a graph's line goes through its values and never past them", () => {
  assert.deepEqual(Load.curve([0.5], 60, 100, 50), { line: "", hill: "" })
  const values = [0, 0.1, 0.9, 0.9, 0.2, 0.2, 1, 0], path = Load.curve(values, 8, 70, 100).line
  const points = path.match(/-?[\d.]+ -?[\d.]+/g).map(pair => pair.split(" ").map(Number))
  assert.deepEqual(points.filter((_, i) => i % 3 === 0), values.map((v, i) => [i * 10, 100 - v * 100]))
  for (let i = 0; i < values.length - 1; i++) {
    const ends = [100 - values[i] * 100, 100 - values[i + 1] * 100]
    for (const control of [points[i * 3 + 1], points[i * 3 + 2]]) assert.ok(control[1] >= Math.min(...ends) - 0.01 && control[1] <= Math.max(...ends) + 0.01)
  }
  assert.match(Load.curve([0, 1], 8, 70, 100).line, /^M60 100C.*70 0$/)              // the newest at the right edge
  assert.match(Load.curve([0, 1], 8, 70, 100).hill, /L70 100L60 100Z$/)
  assert.deepEqual(Load.push([1, 2, 3], 4, 3), [2, 3, 4])
})

// ---------------------------------------------------------------- the control centre and the bar

test("networks: the one in use, then known ones, then by strength, each name once", () => {
  const net = (name, strength, known = false, connected = false) => ({ name, strength, known, connected })
  const list = Controls.networks([net("Cafe", 0.9), net("Home", 0.3, true), net("Office", 0.4, true, true), net("Cafe", 0.5), net("", 1), net("Office", 0.8, true)])
  assert.deepEqual(list.map(n => [n.name, n.strength]), [["Office", 0.4], ["Home", 0.3], ["Cafe", 0.9]])
  // While the list is on the screen its rows stay where they are, and new ones go last.
  const seen = ["Cafe", "Gone", "Home"], later = Controls.networks([net("New", 1, true), net("Home", 0.9, true, true), net("Cafe", 0.1), net("Weak", 0.1)], seen)
  assert.deepEqual(later.map(n => n.name), ["Cafe", "Home", "New", "Weak"])
  assert.deepEqual([0.95, 0.55, 0.45, 0.2, 0.1].map(Controls.bars), [4, 3, 2, 1, 0])
  assert.deepEqual([2437, 5180, 6115, 0, "x"].map(Controls.band), ["2.4G", "5G", "6G", "", ""])
})

test("batteries, outputs and devices in words", () => {
  assert.deepEqual([5400, 59, 20, 0, -5, 1e9].map(Controls.duration), [[1, 30], [0, 1], null, null, null, null])
  assert.deepEqual([0, 0.05, 0.5, 0.99, 1, 2].map(Controls.tenth), [0, 0, 5, 9, 9, 9])
  assert.equal(Controls.clean("Built-in Audio Speaker Output"), "Speaker")
  assert.deepEqual([["alsa_output.hdmi", "HDMI"], ["bluez_output.1", "AirPods Pro"], ["bluez_output.2", "JBL"], ["alsa_output.pci", "Speaker"]].map(a => Controls.output(...a)), ["monitor", "headphones", "bluetooth", "speaker"])
  assert.deepEqual(["audio-headset", "input-mouse", "phone", ""].map(Controls.kind), ["headset", "mouse", "phone", "bluetooth"])
})

test("the window's title leaves out the app it is under", () => {
  const cases = [["Inbox (3) - Gmail - Google Chrome", "Google Chrome", "Inbox (3) - Gmail"], ["main.rs \u2014 Zed", "Zed", "main.rs"], ["Google Chrome", "Google Chrome", ""],
    ["notes - draft two", "Obsidian", "notes - draft two"], ["btop", "Alacritty", "btop"], ["", "Alacritty", ""], ["A - B - Visual Studio Code", "Code", "A - B"]]
  for (const [title, app, wanted] of cases) assert.equal(Title.trim(title, app), wanted, title)
  assert.deepEqual([Title.trim("Alacritty", "Claude Code", "Alacritty"), Title.trim("notes", "Neovim", "Alacritty")], ["", "notes"])
})

test("a program's marks are cut from its title, and a spinner means it is at work", () => {
  const cases = { "\u2733 Improve the bar": "Improve the bar", "\u2802 Improve the bar": "Improve the bar", "\u273b\ufe0f  Done \u2714": "Done", "\u{1f7e2} online": "online", "\uf121 main.rs": "main.rs", "5 * 3": "5 * 3", "* notes": "notes",
    "\u2026/shell/plugins": "\u2026/shell/plugins", "\u2733": "\u2733", "caf\u00e9 \u2014 menu": "caf\u00e9 \u2014 menu", "a\u202eb": "a b", "\u6771\u4eac": "\u6771\u4eac", "": "" }
  for (const [title, wanted] of Object.entries(cases)) assert.equal(Title.clean(title), wanted, JSON.stringify(title))
  assert.deepEqual(["\u2802 thinking", "\u25d0 building", "\u2733 waiting", "plain", ""].map(Title.busy), [true, true, false, false, false])
})

// ---------------------------------------------------------------- what a window is

const entries = [
  { id: "Alacritty", name: "Alacritty", icon: "Alacritty", command: ["alacritty"], categories: ["System", "TerminalEmulator"] },
  { id: "claude-code", name: "Claude Code", icon: "claude", command: ["omarchy-agent", "--agent", "claude"], categories: [] },
  { id: "btop", name: "btop++", icon: "btop", command: ["btop"], runInTerminal: true, categories: [] },
  { id: "herdr-app", name: "Herdr", icon: "herdr", command: ["/opt/herdr"], categories: [] },
  { id: "YouTube", name: "YouTube", icon: "/icons/YouTube.png", command: ["omarchy-launch-webapp", "https://youtube.com/"], categories: [] },
  { id: "zen", name: "Zen Browser", icon: "zen-browser", command: ["zen-bin"], categories: [] }
], shelf = Apps.book(entries), entry = id => entries.find(e => e.id === id) || null

test("the program a command line runs", () => {
  const cases = { "btop": "btop", "/usr/bin/nvim\0a.txt": "nvim", "-zsh": "zsh", "sudo\0-E\0btop": "btop", "env\0A=1\0htop": "htop", "node\0/usr/lib/node_modules/@anthropic-ai/claude-code/cli.js": "claude-code", "node\0--no-warnings\0/usr/bin/gemini": "gemini",
    "python3\0-m\0http.server": "http", "python3\0/home/me/tool.py\0x": "tool", "python3": "python3", "python3\0-c\0print(1)": "python3", "bun\0run\0/x/index.ts": "x", "/bin/bash\0/usr/share/omarchy/bin/omarchy-update\0-y": "omarchy-update", "bash\0-c\0ls": "bash", "bash\0--login": "bash", "ssh\0host": "ssh", "claude --resume": "claude", "nginx: master process": "nginx", "": "" }
  for (const [line, wanted] of Object.entries(cases)) assert.equal(Apps.program(line), wanted, JSON.stringify(line))
  assert.deepEqual(["zsh", "bash", "nu", "ssh", "btop"].map(Apps.shell), [true, true, true, false, false])
  assert.deepEqual(["node-MainThread", "python3", "xdg-desktop-por", "btop"].map(Apps.vague), [true, true, true, false])
})

test("a terminal is what runs in it, and a web app is itself", () => {
  const who = (id, front, title = "") => { const app = Apps.who(id, entry(id), front, title, shelf); return [app.name, app.icons[0], !!app.sign] }
  assert.deepEqual(who("Alacritty", "claude"), ["Claude Code", "claude", true])
  assert.deepEqual(who("Alacritty", "claude-code"), ["Claude Code", "claude", true])         // as its npm folder is called
  assert.deepEqual(who("Alacritty", "btop"), ["btop++", "btop", false])
  assert.deepEqual(who("Alacritty", "herdr"), ["Herdr", "herdr", false])
  assert.deepEqual(who("Alacritty", "ssh"), ["ssh", "ssh", true])
  assert.deepEqual(who("Alacritty", ""), ["Alacritty", "Alacritty", false])
  assert.deepEqual(who("Alacritty", "zsh"), ["Alacritty", "Alacritty", false])
  assert.deepEqual(who("Alacritty", null, "ssh me@host"), ["ssh", "ssh", true])              // nobody could look inside
  assert.deepEqual(who("Alacritty", null, "~/notes"), ["Alacritty", "Alacritty", false])
  assert.deepEqual(who("org.omarchy.btop", null)[0], "btop++")
  assert.deepEqual(who("zen", null), ["Zen Browser", "zen-browser", false])
  assert.deepEqual(who("chrome-youtube.com__-Default", null).slice(0, 2), ["YouTube", "/icons/YouTube.png"])
  assert.deepEqual(who("chrome-app.example.com__-Default", null), ["app.example.com", "example", true])
  assert.deepEqual(who("org.gnome.Nautilus", null).slice(0, 1), ["Nautilus"])
  assert.deepEqual([Apps.called("claude", shelf).id, Apps.called("onedriver", shelf).name], ["claude-code", "onedriver"])
  // a coding agent nobody installed through Omarchy, by the picture Omarchy has for it
  assert.deepEqual(["grok", "cursor-agent", "ssh"].map(name => { const app = Apps.called(name, shelf); return [app.name, app.icons[0], !!app.sign] }),
    [["Grok", "omarchy-agent-grok", true], ["Cursor agent", "omarchy-agent-cursor-agent", true], ["ssh", "ssh", true]])
  assert.deepEqual(["org.gnome.Nautilus", "chrome-www.youtube.com__-Default", "alacritty", ""].map(Apps.plainName), ["Nautilus", "youtube.com", "Alacritty", ""])
})

// ---------------------------------------------------------------- settings

test("whatever the settings file holds, there is a value for everything", () => {
  const start = Settings.clean({})
  for (const raw of [null, [], "x", 5, { typeface: 5, textSize: "big", logo: "cat", workspacesShown: true, minimized: "yes", cities: {} }]) assert.deepEqual(Settings.clean(raw), start)
  assert.equal(start.cities.length, 5)
  const odd = Settings.clean({ textSize: 99, workspacesShown: -3, logoLetters: "abcdef", windowTitle: "off", cities: [], more: 1 })
  assert.deepEqual([odd.textSize, odd.workspacesShown, odd.logoLetters, odd.windowTitle, odd.cities, odd.more], [8, 0, "abc", "off", [], undefined])
  assert.deepEqual([Settings.read(""), Settings.read("{ no"), Settings.read("[1]"), Settings.read('{"logo":"arch"}')], [{}, null, null, { logo: "arch" }])
})

test("the file holds what was chosen and nothing else", () => {
  assert.deepEqual(Settings.chosen(Settings.clean({})), {})
  const mine = Settings.clean({ logo: "arch", textSize: 0, cities: [{ name: "Ipoh", zone: "Asia/Kuala_Lumpur", lat: 4.6, lon: 101.1 }] })
  assert.deepEqual(Object.keys(Settings.chosen(mine)), ["logo", "cities"])
  assert.deepEqual(Settings.clean(Settings.read(JSON.stringify(Settings.chosen(mine)))), mine)
})

test("cities are added once, moved and dropped", () => {
  const city = name => ({ name, zone: "UTC", lat: 1, lon: 1 }), names = list => list.map(c => c.name).join("")
  let list = ["A", "B", "C"].map(city)
  assert.equal(names(Settings.add(list, city("D"))), "ABCD"); assert.equal(Settings.add(list, city("A")), list)
  assert.equal(names(Settings.shift(list, 0, 1)), "BAC"); assert.equal(Settings.shift(list, 0, -1), list); assert.equal(Settings.shift(list, 2, 1), list)
  assert.equal(names(Settings.drop(list, 1)), "AC"); assert.equal(names(list), "ABC")
  const eight = "ABCDEFGH".split("").map(city); assert.equal(Settings.add(eight, city("I")), eight)
})

test("typefaces that can be read, those that come with it first", () => {
  assert.deepEqual(Settings.faces("Rubik\nNoto Color Emoji\nJetBrainsMono Nerd Font\nLato,Lato Light\nLato\nNoto Sans Thai\nNoto Sans\nFont Awesome 6\n", ["Geist"]), ["Geist", "Lato", "Noto Sans", "Rubik"])
  // Both bundled ones are there in every weight the panels use.
  for (const face of ["Geist", "GoogleSansFlex"]) for (const weight of ["Light", "Regular", "Medium", "SemiBold", "Bold"]) assert.ok(fs.statSync(path.join(__dirname, "type", `${face}-${weight}.ttf`)).size > 20000)
})

test("cities are found by their own, their old and their country's name", () => {
  const text = read("data/cities.txt"), first = query => (Places.search(text, query, 5)[0] || {}).name, zone = query => (Places.search(text, query, 5)[0] || {}).zone
  assert.deepEqual(["kuala", "new y", "sao paulo", "san fran", "tokyo"].map(first), ["Kuala Lumpur", "New York", "S\u00e3o Paulo", "San Francisco", "Tokyo"])
  assert.equal(zone("penang") || zone("george town"), "Asia/Kuala_Lumpur")
  assert.equal(zone("bombay"), "Asia/Kolkata")
  assert.ok(Places.search(text, "malaysia", 5).every(c => c.zone.startsWith("Asia/K")))
  assert.deepEqual([Places.search(text, "", 5), Places.search(text, "zzzzqq", 5)], [[], []])
  // Everything in the list passes the check the settings make, and names a zone there is.
  const zones = new Set(text.split("\n").filter(l => l && l[0] !== "=" && l[0] !== "#").map(l => l.split("|")[4]))
  for (const name of zones) assert.ok(fs.existsSync("/usr/share/zoneinfo/" + name), name)
  assert.equal(Settings.cities([...zones].map(zone => ({ name: "x", zone, lat: 0, lon: 0 })).slice(0, 8)).length, 8)
})

test("arrow keys go to the nearest control that way", () => {
  //  0 1
  //  2 3 4
  //  [  5  ]
  const box = (x, y, w = 40, h = 20) => ({ x, y, w, h }), rects = [box(0, 0, 70), box(75, 0, 70), box(0, 30), box(50, 30), box(100, 30), box(0, 60, 145)]
  const go = (from, dx, dy) => Keys.next(rects, from, dx, dy)
  assert.deepEqual([go(-1, 0, 1), go(-1, 0, -1)], [0, 5])
  assert.deepEqual([go(0, 1, 0), go(1, 1, 0), go(1, -1, 0)], [1, -1, 0])
  assert.deepEqual([go(0, 0, 1), go(1, 0, 1), go(3, 0, 1), go(5, 0, -1), go(4, 0, -1)], [2, 4, 5, 3, 1])
  assert.equal(Keys.next([], -1, 0, 1), -1)
})

// ---------------------------------------------------------------- the launcher

test("sums", () => {
  const cases = { "2+2": 4, "2 + 3 * 4": 14, "(2 + 3) * 4": 20, "2^10": 1024, "2^3^2": 512, "-3^2": -9, "10 / 4": 2.5, "15% of 80": 12, "200 + 10%": 220, "200 - 10%": 180, "50%": 0.5,
    "1,000 * 3": 3000, "0.1 + 0.2": 0.3, "sqrt(16)": 4, "sin(30)": 0.5, "log(1000)": 3, "2pi": null, "2 * pi": 6.28318530718, "17 mod 5": 2, "0xff + 1": 256, "3 \u00d7 4": 12, "8 \u00f7 2": 4, "1e3 + 1": 1001 }
  for (const [text, wanted] of Object.entries(cases)) assert.equal(Launcher.calculate(text), wanted, text)
  for (const text of ["", "5", "pi", "1/0", "2+", "(2+3", "firefox", "2 + x", "constructor(1)", "a".repeat(300), "(".repeat(100) + "1+1" + ")".repeat(100), "alert(1)", "1;2"]) assert.equal(Launcher.calculate(text), null, text.slice(0, 20))
})

test("what is used often and lately comes first, and is forgotten", () => {
  const day = 86400000, now = 1e12, used = Launcher.note(Launcher.note({ old: [50, now - 200 * day] }, "a", now), "a", now)
  assert.deepEqual(used, { a: [2, now] })
  assert.ok(Launcher.habit(used, "a", now) > Launcher.habit(used, "a", now + 14 * day) * 3.9)
  assert.equal(Launcher.habit(used, "b", now), 0)
})

test("a live window title and late menu entries leave the launcher on the chosen row", () => {
  const app = { kind: "app", key: "grok" }, editor = { kind: "app", key: "build" }
  const window = { kind: "window", key: "0x91", title: "Grok Bot" }
  const rows = [app, editor, window, { kind: "menu", key: "build" }]
  assert.deepEqual(Launcher.position(rows, editor, 1, 0, 4), { index: 1, first: 0 })
  const changed = [rows[3], app, editor, { ...window, title: "Grok Bot 34" }]
  assert.deepEqual(Launcher.position(changed, editor, 1, 0, 4), { index: 2, first: 0 })
  assert.deepEqual(Launcher.position(changed, window, 2, 0, 3), { index: 3, first: 1 })
  assert.deepEqual(Launcher.position([app, editor], window, 3, 1, 3), { index: 1, first: 0 })
  assert.deepEqual(Launcher.position([], window, 3, 1, 3), { index: 0, first: 0 })
})

test("prepared launcher rows keep scores, can be grouped and can be reused across window changes", () => {
  const menu = [{ id: "foo", label: "Foo Bar", path: "Tools", words: "app launcher", glyph: "" }]
  const apps = [{ id: "foo", name: "Foo", note: "", score: 9900 }]
  const base = Launcher.candidates("foo", apps, Launcher.prepare(menu), {}, 0, true)
  const windows = [{ address: "0x1", app: "Foo", title: "New", space: 1 }]
  const kinds = rows => rows.map(row => row.kind)
  assert.deepEqual(kinds(Launcher.ranked("foo", base, windows, 8, true)), ["app", "window", "menu", "web"])
  assert.deepEqual(kinds(Launcher.ranked("foo", base, windows, 8, true, ["windows", "menu", "apps", "web"])), ["window", "menu", "app", "web"])
  assert.deepEqual(kinds(base), ["app", "menu"])
})

test("launcher pins keep their order and missing apps take no room", () => {
  const catalogue = ["a", "b", "c", "d", "e"].map(id => ({ id }))
  const pins = Settings.pins(["d", "missing", "a", "d", null, "../one", 2, "bad\nname", ""])
  assert.deepEqual(pins, ["d", "missing", "a"])
  assert.equal(Settings.pins(Array.from({ length: 60 }, (_, at) => "app" + at)).length, 50)
  const grid = (fill, used = { c: [3, 99], b: [12, 98] }) => Launcher.grid(catalogue, pins, fill, used, ["e"], 100, 4).map(app => app.id)
  assert.deepEqual(grid("alphabetical"), ["d", "a", "b", "c"])
  assert.deepEqual(grid("pinned"), ["d", "a"])
  assert.deepEqual(grid("frequent"), ["d", "a", "b", "c"])
  assert.deepEqual(grid("recents"), ["d", "a", "c", "b"])
  assert.deepEqual(grid("frequent", {}), ["d", "a", "e", "b"])
})

test("one list out of apps, windows, panels and the menu", () => {
  const app = (name, score, id = name) => ({ id, name, note: "", icon: name, score }), now = 1e12
  const windows = [{ address: "0x1", title: "Settings - Obsidian", app: "Obsidian", icon: "", space: 3 }]
  const menu = [{ id: "status/wifi", kind: "panel", label: "Wi-Fi", path: "", words: "wireless network", glyph: "" }, { id: "setup", label: "Setup", path: "", words: "settings", glyph: "" }, { id: "remove.app", label: "Settings remover", path: "Remove", words: "", glyph: "" }]
  const kinds = (query, apps = [], used = {}) => Launcher.results(query, apps, windows, menu, used, now, 8).map(r => [r.kind, r.key])
  assert.deepEqual(kinds("set", [app("Settings", 10000)]), [["app", "Settings"], ["menu", "setup"], ["window", "0x1"], ["menu", "remove.app"]])
  assert.deepEqual(kinds("wifi"), [])
  assert.deepEqual(kinds("wi-fi"), [["panel", "status/wifi"]])
  assert.deepEqual(kinds("setup", [app("Installer", 6000)]).map(r => r[1]), ["setup", "Installer"])          // only its description says so
  assert.deepEqual(kinds("setup", [app("My setup", 8000)], { "My setup": [6, now] })[0], ["app", "My setup"])   // but one used every day comes first
  assert.deepEqual(kinds("2+2", [app("2048", 5000)])[0], ["sum", "4"])
  assert.deepEqual(kinds("o", [app("One", 9000), app("Other", 8900)], { Other: [9, now] }), [["app", "Other"], ["app", "One"]])
  assert.deepEqual(kinds("  "), [])
  assert.equal(Launcher.results("e", Array.from({ length: 20 }, (_, i) => app("e" + i, 9000)), [], [], {}, now, 8).length, 8)
})

test("a name that starts with what was typed beats one that only contains it", () => {
  const row = (label, path, id) => ({ id, label, path, words: "", glyph: "" })
  const menu = [row("Setup", "", "setup"), row("Lock", "System", "system.lock"), row("Chrome", "Setup \u203a Default \u203a Browser", "setup.default.browser.chrome"), row("Chrome", "Remove", "remove.chrome")]
  const first = (query, name, score) => Launcher.results(query, [{ id: name, name, note: "", icon: "", score }], [], menu, {}, 0, 8)[0].title
  assert.equal(first("set", "Print Settings", 8000), "Setup")
  assert.equal(first("lock", "Clocks", 8000), "Lock")
  assert.equal(first("set", "Settings", 10000), "Settings")               // an app that starts so still comes first
  assert.equal(first("chrome", "Google Chrome", 8000), "Google Chrome")   // a row deep in the menu is about the app, not the app
})

test("Omarchy's own menu can be read", () => {
  const file = "/usr/share/omarchy/default/omarchy/omarchy-menu.jsonc"
  if (!fs.existsSync(file)) return
  const rows = Launcher.entries(fs.readFileSync(file, "utf8"), '{ "mine": { "label": "Mine" }, "system.lock": { "label": "Lock it" } }')
  assert.ok(rows.length > 100, `${rows.length} rows`)
  assert.ok(rows.some(r => r.id === "mine") && rows.some(r => r.id === "system.lock" && r.label === "Lock it"))
  assert.ok(["system.shutdown", "system.reboot"].every(id => rows.some(r => r.id === id) && Launcher.final(id)))
  assert.ok(!Launcher.final("system.lock"))
  assert.deepEqual(Launcher.entries("not json", null), [])
  const more = Launcher.entries(fs.readFileSync(file, "utf8"), "", { "system.reboot": "restart", "system.shutdown": "power off, turn off" })
  const first = query => Launcher.results(query, [{ id: "p", name: "Print Settings", note: "", icon: "", score: 8000 }], [], more, {}, 0, 1).map(r => r.key)[0]
  assert.deepEqual(["restart", "turn off", "settings", "reboot"].map(first), ["system.reboot", "system.shutdown", "setup", "system.reboot"])
})

// ---------------------------------------------------------------- the pop-up

test("requests for the pop-up", () => {
  const ask = p => { const a = Osd.asked(JSON.stringify(p)); return [a.sign, a.level, a.text, a.muted, a.duration] }
  assert.deepEqual(ask({ icon: "volume", value: "40" }), ["volume", 0.4, "", false, 1200])
  assert.deepEqual(ask({ icon: "volume-muted", value: 0 }), ["volumeOff", 0, "", true, 1200])
  assert.deepEqual(ask({ icon: "brightness", value: 300, max: 200, duration: "2000" }), ["sun", 1, "", false, 2000])
  assert.deepEqual(ask({ icon: "media-play", message: "Song", value: "5", duration: 0 }), ["play", -1, "Song", false, 0])
  assert.equal(ask({ message: "x".repeat(1000) })[2].length, 300)
  assert.equal(Osd.sign("\u{f0e7}"), "\u{f0e7}")                                   // a glyph of its own
  assert.equal(Osd.asked("nonsense"), null); assert.equal(Osd.asked("[]") && Osd.asked("3"), null)
})

// ---------------------------------------------------------------- the catalogue of settings

const strings = () => JSON.parse(read("i18n/en.json"))
test("each setting starts as something it can be, on a page that is there", () => {
  const words = strings(), pages = Pages.all()
  for (const [name, shape] of Object.entries(Settings.SHAPE)) {
    const [page, group] = shape.on.split("/")
    assert.ok(pages.includes(page) && group, `${name} is on ${shape.on}`)
    assert.ok(words["set." + name], `${name} has no name`)
    assert.deepEqual(Settings.one(name, shape.start), shape.start, `${name} cannot be what it starts as`)
    if (shape.from !== undefined) assert.ok(shape.from <= shape.start && shape.start <= shape.to, name)
    if (shape.step) assert.equal((shape.to - shape.from) % shape.step, 0, `${name} never reaches its end`)
    if (shape.when) assert.equal(typeof Settings.matters(name, Settings.clean({})), "boolean")
  }
  for (const page of pages) { assert.ok(words["page." + page] && (page === "cities" || words["page." + page + ".about"]), page); assert.ok(Icons[Pages.SIGNS[page]], `${page} has no sign`) }
  // Every option is called something, by itself or for this one setting.
  for (const [name, shape] of Object.entries(Settings.SHAPE)) if (name !== "dateStyle" && !shape.own) for (const option of shape.of || shape.pick || [])
    assert.ok(words[`opt.${name}.${option}`] || words["opt." + option] || (shape.of === Settings.ACTS && words["act." + option]) || /^(24|12)$/.test(option), `${name}: ${option}`)
  execFileSync("node", [path.join(__dirname, "state/build.js"), "check"])                        // Prefs.qml has a property for each
})

test("a look can be worn as it is, and tints no app", () => {
  const names = Looks.LOOKS.map(look => look.name)
  assert.equal(new Set(names).size, names.length)
  for (const { name, values } of Looks.LOOKS) {
    for (const key of Object.keys(values)) { assert.ok(Settings.SHAPE[key], `${name}: ${key}`); assert.deepEqual(Settings.one(key, values[key]), values[key], `${name}: ${key}`); assert.ok(!Settings.SHAPE[key].keep, `${name} changes ${key}`) }
    assert.equal(values.iconStyle, undefined, `${name} tints the icons`)
    assert.ok(Settings.wears(Settings.dressed(Settings.clean({}), values), values))
  }
  assert.deepEqual([Settings.clean({}).iconStyle, Settings.clean({}).iconPack], ["own", ""])
  // What is one's own stays: the typeface, the logo, the cities, the keys.
  const mine = Settings.clean({ typeface: "Lato", logo: "arch", keyDay: "SUPER + J", cities: [], barSize: 40 }), worn = Settings.dressed(mine, Looks.LOOKS[0].values)
  assert.deepEqual([worn.typeface, worn.logo, worn.keyDay, worn.cities, worn.barSize], ["Lato", "arch", "SUPER + J", [], Settings.SHAPE.barSize.start])
})

test("a setting is found by any word about it", () => {
  const words = strings(), about = name => ({ title: words["set." + name], more: words["page." + Settings.SHAPE[name].on.split("/")[0]] })
  assert.equal(Settings.find("frosted", about)[0], "frost")
  assert.ok(Settings.find("corners", about).length >= 3)
  assert.deepEqual([Settings.find("  ", about), Settings.find("zzz", about)], [[], []])
  const index = Settings.searchIndex(about)
  for (const query of ["sky", "clock", "size", "workspaces", "colour glass"]) assert.deepEqual(Settings.find(query, index), Settings.find(query, about))
})

test("a live edit validates only the changed keys, leaving previous snapshots intact", () => {
  const before = Settings.clean({ launcherPins: ["web"], looks: [{ name: "One", values: { corners: 12 } }] })
  const change = JSON.parse('{"glass":150,"corners":-1,"unknown":42,"__proto__":{},"constructor":0}')
  const next = Settings.patch(before, change)
  assert.deepEqual(next, Settings.clean({ ...before, ...change }))
  assert.equal(next.looks, before.looks)
  assert.equal(before.glass, 80)
  assert.equal(Settings.patch(next, { glass: 100, launcherPins: ["web"] }), next)
  assert.deepEqual(Settings.labels(" Code, ,Web, 1234567890123456,☀"), ["Code", "", "Web", "123456789012", "☀"])
  assert.equal(Settings.one("skyNight", ["#020304"]), "theme")
  assert.equal(Settings.one("lookParts", "unknown"), Settings.SHAPE.lookParts.start)
})

test("saved looks remember explicit defaults, ignore nested looks and never absorb personal data", () => {
  const start = Settings.clean({ launcherPins: ["a"], keyDay: "SUPER + X", spaceLabels: "one,two", skyNight: "#334455" })
  const saved = Settings.kept(start)
  let values = saved
  for (let i = 0; i < 5000; i++) values = { ...saved, looks: [{ name: "Nested", values }] }
  const kept = Settings.looks([{ name: "Mine", values }, { name: "Mine", values: {} }])
  assert.deepEqual(kept, [{ name: "Mine", values: saved }])
  assert.equal(saved.typeface, start.typeface)
  assert.equal(saved.logo, "sun")
  for (const key of ["launcherPins", "keyDay", "spaceLabels", "lookParts", "ownKeys", "looks"]) assert.ok(!(key in saved))
  const roundTrip = Settings.clean(JSON.parse(JSON.stringify({ looks: kept })))
  assert.equal(Settings.dressed({ ...start, logo: "arch" }, roundTrip.looks[0].values).logo, "sun")
})

test("only the selected parts of a look change and a second application is a no-op", () => {
  const start = Settings.clean({ winCorners: 0, glass: 100, barShape: "edge", launcherRows: 4, line: false, skyGold: "cyan" })
  const look = Looks.LOOKS.find(row => row.name === "tide").values
  const next = Settings.dressed(start, look, "sky bar")
  assert.deepEqual([next.winCorners, next.glass, next.launcherRows], [0, 100, 4])
  assert.deepEqual([next.barShape, next.line, next.skyGold], ["floating", true, look.skyGold])
  assert.ok(Settings.wears(next, look, "sky bar"))
  assert.equal(Settings.dressed(next, look, "sky bar"), next)
  assert.equal(Settings.wears(next, look), false)
  const catalogue = Looks.catalogue([{ name: "tide", values: { glass: 70 } }])
  assert.equal(catalogue.find(row => row.id === "own/tide").values.glass, 70)
  assert.equal(catalogue.find(row => row.id === "stock/tide").values, look)
})

test("shortcuts of one's own", () => {
  const rows = Settings.clean({ ownKeys: [{ chord: "SUPER + F9", run: "echo\nhi" }, { chord: "x\"; rm", app: "firefox", name: "Firefox" }, { chord: "", app: "../x" }, 5] }).ownKeys
  assert.deepEqual(rows, [{ chord: "SUPER + F9", run: "echo hi" }, { chord: "", app: "firefox", name: "Firefox" }, { chord: "", run: "" }])
})

test("keys, as Hyprland writes them", () => {
  const held = (...mods) => Object.fromEntries(mods.map(mod => [mod, true]))
  assert.equal(Chords.write(0x44, 40, held("SUPER")), "SUPER + D")
  assert.equal(Chords.write(0x01000030 + 8, 75, held()), "F9")
  assert.equal(Chords.write(0x44, 40, held("SHIFT")), "")                                         // or no D could be typed any more
  assert.equal(Chords.write(0x2c, 59, held("SUPER", "SHIFT")), "SUPER + SHIFT + code:59")
  assert.deepEqual(Chords.read("SUPER + SHIFT + code:59"), ["Super", "Shift", ","])
  assert.equal(Chords.mark("SHIFT + SUPER + d"), Chords.mark("SUPER + SHIFT + D"))
  assert.equal(Chords.bound(65, "comma", 59), Chords.mark("SUPER + SHIFT + code:59"))
  for (const [name, shape] of Object.entries(Settings.SHAPE)) if (shape.chord) assert.equal(Settings.one(name, shape.start), shape.start)
  assert.equal(Settings.one("keyDay", "SUPER + D; exec"), "SUPER + D")
})

// Hyprland's half reads the same file by itself, with the starts and the limits written out.
test("Hyprland is told the same starts and limits, and reads what the panel writes", () => {
  let many = 0
  for (const file of ["meridian.lua", "keys.lua"]) for (const [, name, start, from, to] of read(file).matchAll(/(?:chosen|key)\("(\w+)", ("[^"]*"|[\d.]+)(?:, (\d+), (\d+))?/g)) {
    many++
    const shape = Settings.SHAPE[name]
    assert.ok(shape, name); assert.equal(JSON.parse(start), shape.start, name)
    if (from !== undefined) assert.deepEqual([+from, +to], [shape.from, shape.to], name)
  }
  assert.equal(many, Object.keys(Settings.SHAPE).filter(name => /^(win|key)[A-Z]/.test(name)).length)
  const home = fs.mkdtempSync(path.join(os.tmpdir(), "meridian-")), ask = (json, code) => {
    fs.mkdirSync(home + "/.config/omarchy", { recursive: true }); fs.writeFileSync(home + "/.config/omarchy/meridian.json", json)
    return execFileSync("lua", ["-e", `local chosen = dofile("${path.join(__dirname, "chosen.lua")}") ${code}`], { env: { ...process.env, HOME: home }, encoding: "utf8" }).trim()
  }
  const file = JSON.stringify({ winCorners: 99, winMotion: "quick", keyDay: "", winDim: "x", ownKeys: [{ chord: "SUPER + F9", run: 'echo "a\\b" [1, {2}]' }], cities: [{ lat: -3.5, lon: 1e2 }], frost: true }, null, 2)
  assert.equal(ask(file, 'print(chosen("winCorners", 12, 0, 30), chosen("winMotion", "omarchy"))'), "30\tquick\ttrue")
  assert.equal(ask(file, 'print(chosen("winDim", 8, 0, 50))'), "8\tfalse")
  assert.equal(ask(file, 'print("[" .. chosen("keyDay", "SUPER + D") .. "]")'), "[]")
  assert.equal(ask(file, 'print(chosen("ownKeys", {})[1].run)'), 'echo "a\\b" [1, {2}]')
  for (const broken of ["", "{", "[1", '{"a"', "nonsense"]) assert.equal(ask(broken, 'print(chosen("winCorners", 12, 0, 30))'), "12\tfalse")
  fs.rmSync(home, { recursive: true })
})

test("what stands in the bar can be moved, added and taken out", () => {
  const layout = Items.read(JSON.stringify({ bar: { layout: { left: [{ part: "mark", id: "lun.meridian" }, "omarchy.menu"], center: [{ id: "a" }], right: [{ id: "b" }, { id: "omarchy.tray" }], tray: [{ id: "c" }] } } }))
  const ids = (at, section) => at[section].map(entry => entry.id).join(" ")
  assert.equal(Items.read("{"), null); assert.equal(Items.read("{}"), null)
  assert.deepEqual(layout.left[1], { id: "omarchy.menu" }); assert.deepEqual(layout.centerBegin, [])
  assert.equal(ids(Items.move(layout, "left", 0, "left", 2), "left"), "omarchy.menu lun.meridian")
  assert.equal(Items.move(layout, "left", 0, "left", 1), layout)                                  // to where it is
  assert.equal(ids(Items.move(layout, "center", 0, "right", 1), "right"), "b a omarchy.tray")
  assert.equal(Items.move(layout, "right", 1, "tray", 0), layout)                                 // the drawer into itself
  const over = Items.carry(layout, "left", 1, 1)
  assert.deepEqual([over.section, over.at, ids(over.layout, "centerBegin")], ["centerBegin", 0, "omarchy.menu"])
  assert.deepEqual(Items.carry(layout, "left", 0, -1), { layout, section: "left", at: 0 })
  assert.equal(ids(Items.without(layout, "right", 0), "right"), "omarchy.tray")
  assert.deepEqual(Items.change(layout, "center", 0, { width: 10, note: "" }).center[0], { id: "a", width: 10 })
  // The same entry reads the same, whatever order the file has its keys in.
  assert.equal(JSON.stringify(Items.add(layout, "tray", { run: "x", id: "lun.meridian", part: "own" }).tray[1]), '{"id":"lun.meridian","part":"own","run":"x"}')
  const offers = Items.offers(layout, [{ id: "a", name: "A", barWidget: {} }, { id: "z", name: "Z", barWidget: { displayName: "Zed" } }, { id: "panel", name: "P" }], part => part, () => "")
  assert.ok(!offers.some(offer => offer.part === "mark" || offer.id === "a" || offer.id === "panel")); assert.ok(offers.some(offer => offer.part === "own") && offers.at(-1).name === "Zed")
  assert.ok(Object.values(Items.PARTS).every(page => !page || Pages.all().includes(page)))
})

test("every sign is in every set", () => {
  const all = Object.entries(Icons).flatMap(([name, value]) => Array.isArray(value) ? value.map((sign, at) => [`${name}.${at}`, sign]) : typeof value === "string" ? [[name, value]] : [])
  const rows = new Set(read("signs/names.txt").split("\n").filter(line => line && line[0] !== "#").map(line => line.split(/\s+/)[0]))
  for (const [name, sign] of all) {
    assert.ok(rows.has(name), `${name} is not in names.txt`); assert.ok(Signs.SIGNS[sign], `${name} is not in Signs.js`)
    if (Signs.SIGNS[sign].length) assert.ok(fs.existsSync(path.join(__dirname, "signs/colour", Signs.SIGNS[sign][0] + ".svg")), `${name} has no picture`)
  }
  assert.equal(rows.size, all.length)
  for (const logo of Object.values(Signs.PROGRAMS)) assert.ok(fs.existsSync(path.join(__dirname, "signs/programs", logo + ".svg")), logo)
  for (const [, name] of qml().map(read).join("\n").matchAll(/\bIcons\.(\w+)/g)) assert.ok(name === "js" || Icons[name], `no sign called ${name}`)
})

test("icon packs: what there is, and the best picture of each name", () => {
  const home = fs.mkdtempSync(path.join(os.tmpdir(), "meridian-")), put = file => { fs.mkdirSync(path.dirname(path.join(home, file)), { recursive: true }); fs.writeFileSync(path.join(home, file), "<svg/>") }
  const run = (...args) => execFileSync("bash", [path.join(__dirname, "icons/pack.sh"), ...args], { env: { ...process.env, HOME: home }, encoding: "utf8" })
  const icons = ".local/share/icons/"
  for (const pack of ["Test", "Test-Dark"]) for (const file of ["64x64/apps/firefox.svg", "16x16/apps/firefox.svg", "64x64/apps/org.gnome.Nautilus.svg", "48x48/apps/spotify.svg", "64x64/apps/only-sixteen.svg"]) put(`${icons}${pack}/${file}`)
  for (const pack of ["Test", "Test-Dark"]) fs.writeFileSync(path.join(home, icons, pack, "index.theme"), "[Icon Theme]\nName=Test pack\nDirectories=64x64/apps,16x16/apps\n")
  const list = run("list").split("\n").map(line => line.split("\t")), row = list.find(line => line[0] === "Test")
  assert.equal(list[0][0], ""); assert.equal(row[1], "Test pack"); assert.equal(row.length, 5)
  const file = home + "/out.txt"
  assert.equal(run("index", "Test", file).trim(), "new"); assert.equal(run("index", "Test", file), "")   // once is enough
  const text = fs.readFileSync(file, "utf8"), [, at] = text.match(/^firefox\t(\d+)\tsvg$/m)
  assert.match(text, new RegExp(`^@${at}\t.*/Test/64x64/apps/$`, "m"))
  assert.equal(run("find", home, "firefox").split("\n").filter(line => line.includes(icons + "Test")).length, 1)   // of the light and the dark twin, one
  assert.equal(run("index", "Nowhere", file).trim(), "gone")
  fs.rmSync(home, { recursive: true })
})

// A property or a function called what every item already has fails only when it is
// used: a click on a workspace did nothing for as long as its function was `focus`.
test("nothing is named after what an item already has", () => {
  const taken = new Set(("parent data resources children x y z width height opacity enabled visible states transitions state childrenRect anchors left right horizontalCenter top bottom verticalCenter baseline baselineOffset clip focus focusPolicy activeFocus activeFocusOnTab "
    + "rotation scale transformOrigin transform smooth antialiasing implicitWidth implicitHeight containmentMask layer palette grabToImage contains mapFromItem mapToItem mapFromGlobal mapToGlobal forceActiveFocus nextItemInFocusChain childAt ensurePolished objectName destroy toString").split(" "))
  for (const file of qml()) {
    const code = read(file).replace(/ShellIpc \{[\s\S]*?\n {2}\}/g, "")                    // these two are no items
    if (/^pragma Singleton/m.test(code)) continue
    for (const found of code.matchAll(/(?:\bfunction\s+|\bproperty\s+[\w.<>]+\s+|\bsignal\s+)(\w+)/g)) assert.ok(!taken.has(found[1]), `${file}: ${found[0]}`)
  }
})

test("every string the panels ask for is in the catalog, and none is left over", () => {
  const strings = JSON.parse(read("i18n/en.json")), code = qml().map(read).join("\n"), asked = [...code.matchAll(/strings\.tn?\("([^"]+)"/g)].map(m => m[1]).filter(key => !key.endsWith("."))
  for (const key of new Set(asked)) assert.ok(key in strings, `missing: ${key}`)
  for (const key of Object.keys(strings)) assert.ok(code.includes(`"${key}"`) || code.includes(`"${key.split(".")[0]}.`), `unused: ${key}`)
})

const Session = require("./model/Session.js")
const Layouts = require("./model/Layouts.js")
test("a focus session pauses, extends, survives a restart and expires exactly once", () => {
  const now = 1000000, session = Session.start(25, false, now)
  assert.equal(Session.display(Session.remaining(session, now + 90001)), "23:30")
  const paused = Session.adjust(session, "pause", now + 120000)
  assert.equal(Session.remaining(paused, now + 9000000), 23 * 60)
  const extended = Session.adjust(paused, "extend", now + 121000, 5)
  const resumed = Session.adjust(extended, "resume", now + 240000)
  assert.deepEqual(Session.read(JSON.stringify(resumed), now + 241000), resumed)
  assert.equal(Session.remaining(resumed, resumed.end), 0)
  assert.equal(Session.adjust(resumed, "pause", resumed.end), null)
  assert.equal(Session.read('{"end":false,"duration":77,"left":1}', now), null)
  assert.equal(Session.read("broken", now), null)
})

test("countdown dates validate leap days and cross year boundaries", () => {
  assert.equal(Session.days("2028-02-29", 2028, 1, 28), 1)
  assert.equal(Session.days("2027-02-29", 2027, 1, 1), null)
  assert.equal(Session.days("2027-01-01", 2026, 11, 31), 1)
  assert.equal(Session.days("2027-13-01", 2027, 0, 1), null)
})

test("layout presets, replacing and saving retain order and leave personal fields alone", () => {
  const source = Settings.clean({ dayParts: "cities calendar", launcherPins: ["test.app"], focusMinutes: 45, dayWidth: 560 })
  assert.equal(Layouts.replace(source.dayParts, "calendar", "focus"), "cities focus")
  assert.equal(Layouts.replace("song cities calendar", "calendar", "song"), "cities song")
  assert.equal(Layouts.replace("calendar", "calendar", ""), "")
  const rows = Layouts.catalogue([], { t: key => key })
  assert.equal(rows.length, 7)
  for (const row of rows) {
    const next = Settings.patch(source, row.values)
    assert.equal(next.dayParts, row.values.dayParts)
    assert.equal(next.launcherPins, source.launcherPins)
    assert.equal(next.focusMinutes, 45)
  }
  const saved = Settings.one("layouts", [{ name: "One", values: source }, { name: "One", values: {} }, null])
  assert.equal(saved.length, 1)
  assert.deepEqual(saved[0].values, Settings.layout(source))
  assert.equal(saved[0].values.launcherPins, undefined)
  assert.equal(Settings.clean({dayParts:""}).dayParts, "")
  assert.equal(Settings.one("dayParts","unknown song song levels"),"song levels")
  assert.deepEqual(Settings.one("starred", ["dayWidth", "dayWidth", "fake", "layouts", "barGlass"]), ["dayWidth", "barGlass"])
})

test("automatic layout periods handle midnight, skipped sun and exact boundaries", () => {
  const sun = { rise: 420, set: 1170 }
  assert.equal(Layouts.period("solar", 419, sun), "dark")
  assert.equal(Layouts.period("solar", 420, sun), "light")
  assert.equal(Layouts.period("solar", 1170, sun), "dark")
  assert.equal(Layouts.period("hours", 23 * 60, sun, 20, 6), "light")
  assert.equal(Layouts.period("solar", 450, { rise: null, set: null }), "")
  assert.equal(Layouts.period("off", 450, sun), "")
})

test("portable looks exclude personal and executable settings, even for hand-edited imports", () => {
  const source = Settings.clean({ barSize: 38, levelStyle: "blocks", iconPack: "Tela-circle", ownKeys: [{ chord:"SUPER + Q",run:"ignored" }], logoPicture: "/private", countdownLabel: "private event", spaceLabels:"private workspace" })
  const text = Settings.portable(source, "bar panels style windows")
  assert.doesNotMatch(text, /private|iconPack|ownKeys|launcherPins|appIcons|winGaps|starred|layouts|cities":/)
  const preview = Settings.unpack(text, "bar")
  assert.equal(preview.values.barSize, 38)
  assert.equal(preview.values.levelStyle, undefined)
  assert.equal(Settings.unpack('{"meridian":1,"values":{"barSize":900}}', "bar"), null)
  assert.equal(Settings.unpack('{"meridian":1,"values":{"ownKeys":[]}}', "bar"), null)
  assert.equal(Settings.unpack('{"meridian":9,"values":{"barSize":42}}', "bar"), null)
  assert.equal(Settings.unpack("x".repeat(16385), "bar"), null)
})

test("bar presets retain third-party plugins, repeated widgets and private settings", () => {
  const clock = { id: Items.HOME, part: "clock", pad: 6 }
  const other = { id: Items.HOME, part: "clock", radius: 8 }
  const custom = { id: Items.HOME, part: "own", run: "example" }
  const tray = { id: "omarchy.tray", key: "value" }
  const before = { left: [clock, custom], centerBegin: [], center: [other], centerEnd: [], right: [tray], tray: [] }
  for (const name of Object.keys(Items.ARRANGEMENTS)) {
    const after = Items.arrange(before, name)
    assert.deepEqual(after.center, [clock, other])
    assert.ok(after.left.includes(custom) && after.right.includes(tray))
    assert.deepEqual(Items.arrange(after, name), after)
  }
  const edited = Items.changeStyle(before, "left", 0, "pad", 999)
  assert.equal(edited.left[0].pad, 24)
  assert.equal(before.left[0].pad, 6)
  assert.equal(Items.changeStyle(edited, "left", 0, "pad", null).left[0].pad, undefined)
  assert.equal(Items.changeStyle(before, "left", 0, "run", "other"), before)
})

test("paired Day cards preserve order, full rows and narrow displays", () => {
  const parts = "cities focus pins levels load calendar"
  assert.deepEqual(Day.rowPlan(parts, "levels", true).map(row => row.ids),
    [["cities"], ["focus", "pins"], ["levels"], ["load"], ["calendar"]])
  assert.deepEqual(Day.rowPlan(parts, "", false).map(row => row.ids), parts.split(" ").map(id => [id]))
  assert.deepEqual(Day.rowPlan("", "", true), [])
})

test("today's meeting must fit in every zone, including fractional offsets", () => {
  const work = [9 * 60, 18 * 60]
  const cities = [{ offset: 345 }, { offset: 480 }]
  const slot = Day.nextOverlap(cities, 480, 600, work, 45, 2027, 0, 1)
  assert.equal(slot.start, 675)
  assert.equal(slot.end, 720)
  assert.equal(Day.nextOverlap(cities, 480, 1060, work, 30, 2027, 0, 1), null)
  assert.equal(Day.nextOverlap(cities, 480, 600, work, 45, 2027, 0, 2), null)
  assert.equal(Day.nextOverlap([...cities, { offset: -360 }], 480, 600, work, 30, 2027, 0, 1), null)
})

test("device pins and display rules stay on their machine", () => {
  const config = Settings.clean({
    soundPins: ["old", "speaker", "speaker", "headphones"],
    screenOptions: [{ name: "desk", hours: "bad", density: 220, hide: "song song unknown", title: 10000 }, { name: "desk" }]
  })
  assert.deepEqual(config.soundPins, ["speaker", "headphones"])
  assert.deepEqual(config.screenOptions, [{ name: "desk", hours: "auto", density: 125, hide: "song", title: 1200 }])
  assert.doesNotMatch(Settings.portable(config, "bar panels"), /speaker|headphones|screenOptions|soundPins/)
})
