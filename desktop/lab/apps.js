// apps.js <plugin dir>: what Meridian would call each window that is open right now. Reads only.
const fs = require("fs"), path = require("path"), cp = require("child_process"), os = require("os")
const Model = require(path.join(process.argv[2], "model/Apps.js"))
const dirs = [os.homedir() + "/.local/share/applications", "/usr/local/share/applications", "/usr/share/applications", os.homedir() + "/.local/share/flatpak/exports/share/applications", "/var/lib/flatpak/exports/share/applications"]
const entries = [], seen = {}
for (const dir of dirs) { let files = []; try { files = fs.readdirSync(dir) } catch { continue }
  for (const file of files) { if (!file.endsWith(".desktop") || seen[file]) continue; seen[file] = 1
    let text = ""; try { text = fs.readFileSync(path.join(dir, file), "utf8") } catch { continue }
    const main = text.split(/^\[Desktop Action/m)[0], get = key => (main.match(new RegExp("^" + key + "=(.*)$", "m")) || [])[1] || ""
    if (get("Hidden") === "true") continue
    const exec = get("Exec").replace(/%[a-zA-Z]/g, "").trim()
    entries.push({ id: file.slice(0, -8), name: get("Name"), icon: get("Icon"), execString: exec, command: (exec.match(/"[^"]*"|\S+/g) || []).map(w => w.replace(/^"|"$/g, "")), runInTerminal: get("Terminal") === "true", noDisplay: get("NoDisplay") === "true", startupClass: get("StartupWMClass"), categories: get("Categories").split(";").filter(Boolean) }) } }
const low = s => String(s || "").toLowerCase()
const lookup = id => entries.find(e => e.id === id) || entries.find(e => low(e.id) === low(id)) || entries.find(e => e.startupClass && low(e.startupClass) === low(id)) || entries.find(e => low(e.id.split(".").pop()) === low(id)) || null
const shelf = Model.book(entries), read = p => { try { return fs.readFileSync(p, "utf8") } catch { return "" } }
const roots = [os.homedir() + "/.local/share/icons", os.homedir() + "/.icons", "/usr/share/icons", "/usr/share/pixmaps"]
const icons = new Set(); const walk = (d, deep) => { let l = []; try { l = fs.readdirSync(d, { withFileTypes: true }) } catch { return } for (const f of l) { if (f.isDirectory() || f.isSymbolicLink() && deep < 3) { if (deep < 6) walk(path.join(d, f.name), deep + 1) } else icons.add(f.name.replace(/\.(svg|png|xpm)$/, "")) } }; roots.forEach(r => walk(r, 0))
const has = n => n && (n.startsWith("/") ? fs.existsSync(n) : icons.has(n))
for (const w of JSON.parse(cp.execFileSync("hyprctl", ["-j", "clients"]))) {
  const entry = lookup(w.class); let front = null
  if (Model.terminal(w.class, entry)) { const kids = read(`/proc/${w.pid}/task/${w.pid}/children`).trim().split(" ").filter(Boolean); if (kids.length === 1) { const st = read(`/proc/${kids[0]}/stat`), g = st.slice(st.lastIndexOf(")") + 2).split(" ")[5]; front = Model.program(read(`/proc/${g}/cmdline`)) } }
  const app = Model.who(w.class, entry, front, front === null ? w.title : "", shelf), pic = app.icons.find(has)
  console.log(String(w.workspace.name).padEnd(18), String(w.class).slice(0, 34).padEnd(35), ("front " + (front === null ? "-" : front || "shell")).padEnd(20), "->", app.name.slice(0, 30).padEnd(31), pic ? "icon " + path.basename(pic) : app.sign ? "sign" : "NO PICTURE: " + app.icons.join(","))
}
