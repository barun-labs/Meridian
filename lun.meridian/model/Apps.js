// What a window is: which picture it gets and what it is called. A terminal is named
// after the program running in it, a web app after its own launcher. Pure functions,
// tested by model_test.js.

function base(path) { return String(path || "").split("/").pop() }
function low(text) { return String(text || "").toLowerCase() }

var SHELLS = /^(ba|z|fi|da|k|tc|c|xon|nu)?sh$|^(nu|elvish|pwsh|login)$/
var RUNNERS = /^(node|nodejs|bun|bunx|deno|npx|python[\d.]*|pypy[\d.]*|uvx?|ruby|perl|php|java|electron[\d.]*)$/
var CARRIERS = /^(sudo|doas|env|nice|ionice|nohup|time|stdbuf|setsid|uwsm-app|systemd-run|xdg-terminal-exec)$/

// The program a command line runs: "sudo -E btop" is btop, "node /usr/bin/claude"
// is claude, "bash /usr/bin/omarchy-update" is omarchy-update, "-zsh" is zsh. `line` is as /proc has it, the words apart by zeros.
function program(line) {
  var words = String(line || "").split("\0").filter(function(word) { return word !== "" })
  // Some programs write their whole title into the first word.
  if (words.length === 1) words = words[0].trim().split(/\s+/)
  function skip() { while (words.length && (/^-/.test(words[0]) || /^\w+=/.test(words[0]))) words.shift() }
  while (words.length) {
    var name = base(words[0]).replace(/^-/, "").replace(/:$/, "")
    if (CARRIERS.test(name)) { words.shift(); skip(); continue }
    // A shell given a file is that script; one given a command, or nothing, is a shell.
    if (SHELLS.test(name) && words[1] && !/^-/.test(words[1])) { words.shift(); name = base(words[0]) }
    if (!RUNNERS.test(name)) return name.replace(/\.(sh|py|rb|pl|js|AppImage)$/i, "").slice(0, 40)
    words.shift()
    var module = /^(python|pypy)/.test(name) && words.indexOf("-m") >= 0 ? words[words.indexOf("-m") + 1] : ""
    if (module) return module.split(".")[0]
    if (words[0] === "-c" || words[0] === "-e") return name
    skip()
    if (words[0] === "run" || words[0] === "x" || words[0] === "exec") { words.shift(); skip() }
    if (!words.length) return name
    var script = words[0].replace(/@[\d.^~]+$/, ""), short = base(script).replace(/\.([mc]?[jt]s|py|rb|pl|php|jar)$/, "")
    // .../claude-code/cli.js is claude-code
    if (/^(index|main|cli|bin|app|__main__|start)$/.test(short)) short = base(script.split("/").slice(0, -1).join("/").replace(/\/(bin|dist|lib|src|build|out)$/, "")) || short
    return short.slice(0, 40) || name
  }
  return ""
}
function shell(name) { return SHELLS.test(name) }
// A name that says what it is written in, or was cut off after fifteen letters.
function vague(name) { return RUNNERS.test(name) || /^(node-MainThread|MainThread)$/.test(name) || String(name).length === 15 }

// ---- what is installed, by the names a window or a program may go under
function lend(entry) { return { id: String(entry.id || ""), name: String(entry.name || ""), icon: String(entry.icon || "") } }

function book(entries) {
  var programs = {}, weaker = {}, hosts = [], ids = {}
  ;(entries || []).forEach(function(entry) {
    if (!entry || !entry.id) return
    var words = Array.prototype.slice.call(entry.command || []), line = words.length ? words.join(" ") : String(entry.execString || "")
    var agent = line.match(/omarchy-agent --agent (\S+)/), inside = line.match(/--app-id[= ]"?TUI\.\S*.*? -e (.*)$/), web = line.match(/(?:omarchy-launch-webapp|--app=)\s*"?https?:\/\/([^\/\s"?#]+)/)
    var mine = lend(entry)
    ids[low(entry.id)] = mine
    if (web && mine.icon) hosts.push({ host: low(web[1]), entry: mine })
    if (!mine.icon) return
    if (agent) programs[low(agent[1])] = mine
    else if (inside) { var run = low(program(inside[1].replace(/["']/g, "").split(/\s+/).join("\0"))); if (run && !programs[run]) programs[run] = mine }
    else if (entry.runInTerminal) { var name = low(program(words.join("\0") || line.split(/\s+/).join("\0"))); if (name && !programs[name]) programs[name] = mine }
    // "herdr-app" is what herdr looks like, when nothing says so better.
    ;[low(entry.id), low(entry.id).replace(/[-.](app|desktop|cli|gui|ide|bin|stable|client)$/, "")].forEach(function(key) { if (!weaker[key] && !entry.noDisplay) weaker[key] = mine })
  })
  return { programs: programs, weaker: weaker, hosts: hosts, ids: ids }
}

// A program without a picture of its own gets a sign from the icon font.
var SIGNS = {
  "\u{F08A9}": "ssh mosh sshfs autossh", "\u{F0317}": "ping ping6 mtr traceroute tracepath nmap iperf iperf3 tcpdump tshark dig nslookup host nc ncat ip ss netstat snmpwalk snmpget bmon iftop nload",
  "\u{F018D}": "telnet minicom picocom cu tio", "\u{F062C}": "git tig lazygit gitui gh", "\u{F0868}": "docker lazydocker podman dive ctop containerlab clab", "\u{F10FE}": "kubectl k9s helm stern",
  "\u{F0320}": "python python3 ipython pytest pip pip3 uv", "\u{F0399}": "node npm npx pnpm yarn bun deno vite", "\u{F1617}": "cargo rustc rustup bacon", "\u{F07D3}": "go", "\u{F01BC}": "psql pgcli mysql mariadb mycli sqlite3 litecli redis-cli mongosh",
  "\u{F03D6}": "pacman yay paru makepkg flatpak omarchy-update omarchy-pkg-install", "\u{F01DA}": "curl wget rsync scp sftp aria2c yt-dlp rclone", "\u{F1323}": "make cmake ninja gcc g++ clang meson just gradle mvn ansible ansible-playbook terraform tofu",
  "\u{F09ED}": "less more man bat cat tail journalctl most lnav glow", "\u{F0DC9}": "vim vi nano hx helix emacs micro kak ed", "\u{F04E9}": "tmux zellij screen", "\u{F0A07}": "htop top btm bottom nvtop glances iotop atop powertop s-tui",
  "\u{F06A9}": "claude opencode codex gemini aider crush goose amp droid cursor-agent copilot qwen kimi grok hermes devin kilo kiro-cli pi omp ori muse agy dsh ollama llm", "\u{F075A}": "ncmpcpp cmus spotify_player rmpc mocp pipewire pipewire-pulse wireplumber", "\u{F061A}": "kernel", "\u{F0379}": "quickshell hyprland xwayland"
}
var signs = {}
Object.keys(SIGNS).forEach(function(sign) { SIGNS[sign].split(" ").forEach(function(name) { signs[name] = sign }) })

function terminal(id, entry) {
  return /^(org\.omarchy\.|tui\.)/i.test(id) || (!!entry && Array.prototype.indexOf.call(entry.categories || [], "TerminalEmulator") >= 0)
    || /^(alacritty|kitty|foot|footclient|ghostty|com\.mitchellh\.ghostty|wezterm|org\.wezfurlong\.wezterm|konsole|xterm|rio|st|urxvt)$/i.test(id)
}

// An app id as a name, for the ones with no desktop entry.
function plainName(id) {
  var text = String(id || ""), web = text.match(/^(?:chrome|chromium|brave|msedge|vivaldi|helium)-(.+?)__/)
  if (web) return web[1].replace(/^www\./, "")
  var last = text.split(".").pop().replace(/[-_]+/g, " ").trim() || text
  return last.charAt(0).toUpperCase() + last.slice(1)
}

var CALLED = { "claude-code": "claude", "opencode-ai": "opencode" }
function known(name) { return CALLED[low(name)] || low(name) }

// What to call a program, apart from any window. Omarchy has a picture for every coding
// agent, also for one that was not installed through it.
var AGENT = "\u{F06A9}"
function called(name, shelf) {
  var key = known(name), found = shelf.programs[key] || shelf.weaker[key] || null, sign = signs[key] || "", agent = !found && sign === AGENT
  return { name: found && found.name ? found.name : agent ? plainName(name) : name, icons: found ? [found.icon] : agent ? ["omarchy-agent-" + key, key] : [key], sign: sign, other: [], inside: name, id: found ? found.id : key }
}

// { name, icons, sign, inside }: what to call a window, the pictures to try in turn, a
// sign for when none exists, and the program in it if it is a terminal. `front` is
// that program, "" for a bare shell, and null when it is not known.
function who(id, entry, front, title, shelf) {
  var own = entry ? lend(entry) : null, app = String(id || ""), name = own && own.name ? own.name : plainName(app)
  if (terminal(app, entry)) {
    if (front === null || front === undefined) front = guess(app, title, shelf)
    if (front && !shell(front)) {
      var program = called(front, shelf)
      program.other = own ? [own.icon] : [app]
      program.terminal = name
      return program
    }
    return { name: /^(org\.omarchy\.|tui\.)/i.test(app) && !own ? "Terminal" : name, icons: own ? [own.icon] : [app, low(app), "omarchy-terminal"], sign: "", other: [], inside: "", id: own ? own.id : app }
  }
  var web = app.match(/^(?:chrome|chromium|brave|msedge|vivaldi|helium)-([^_]+)_/)
  if (web && !own) {
    var host = low(web[1]), site = shelf.hosts.filter(function(row) { return row.host === host || host.slice(-row.host.length - 1) === "." + row.host || row.host.slice(-host.length - 1) === "." + host })[0]
    if (site) return { name: site.entry.name, icons: [site.entry.icon], sign: "", other: [], inside: "", id: site.entry.id }
    var parts = host.split("."), word = parts.length > 1 ? parts[parts.length - 2] : host
    return { name: name, icons: [word], sign: "\u{F059F}", other: [], inside: "", id: app }
  }
  var last = app.split(".").pop(), kin = own ? null : shelf.ids[low(app)] || shelf.weaker[low(app)] || shelf.weaker[low(last)]
  return { name: kin && kin.name ? kin.name : name, icons: (own && own.icon ? [own.icon] : kin ? [kin.icon] : []).concat([app, low(app), last, low(last)]), sign: "", other: [], inside: "", id: own ? own.id : kin ? kin.id : app }
}

// Without a look inside, the window's own words: the id Omarchy gives what it opens
// in a terminal, or a program the title names.
function guess(id, title, shelf) {
  var named = String(id).match(/^org\.omarchy\.(.+)$/i)
  if (named && !/^(terminal|omarchy)$/i.test(named[1])) return named[1]
  var words = low(title).split(/[^a-z0-9_.+-]+/).slice(0, 6)
  for (var i = 0; i < words.length; i++) if (shelf.programs[words[i]] || signs[words[i]]) return words[i]
  return ""
}

if (typeof module !== "undefined") module.exports = { program: program, shell: shell, vague: vague, book: book, called: called, who: who, terminal: terminal, plainName: plainName, signs: signs }
