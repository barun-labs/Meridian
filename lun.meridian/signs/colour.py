"""Draws the signs in full colour, one picture each in signs/colour, collects the logos of
the programs that run in a terminal in signs/programs, and writes model/Signs.js.
  uv run --with fonttools python colour.py <folder with the sets as downloaded>
Fluent Color (MIT) where it has a sign, Devicon (MIT) and Logos (CC0) for the programs.
The others are drawn here, or are Phosphor's shapes (MIT) in a colour of their own."""
import json, re, shutil, sys
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.boundsPen import BoundsPen

here, src = Path(__file__).resolve().parent, Path(sys.argv[1]) / "color"
fluent, devicon, logos = (json.loads((src / f"{name}.json").read_text()) for name in ("fluent-color", "devicon", "logos"))

# What a sign is like: light and deep, the ends of its gradient.
HUES = dict(blue=("#5cc0ff", "#1a6dff"), indigo=("#a3a0ff", "#5b4be8"), violet=("#d49bff", "#8a3ffc"), pink=("#ff9ccf", "#e0338f"), red=("#ff8a80", "#e5342b"),
            orange=("#ffc067", "#f56a1c"), amber=("#ffe066", "#f5a800"), green=("#7be495", "#1fa851"), teal=("#66e3d6", "#0d9aa3"), slate=("#b3bdcc", "#74809a"))
SIGNS = """
blue: wifi.0 wifi.1 wifi.2 wifi.3 wifi.4 ethernet monitor bar web windows download search bluetooth bluetoothOn touchpad touch spaces disk glass phone laptop
indigo: moon night gamepad packs logout sleep looks
violet: volume.0 volume.1 volume.2 headphones headset speaker mark letters apps rocket
pink: music play pause next previous palette emoji
red: battery.0 battery.1 power trash record calendar heat
orange: microphone performance battery.2 battery.3 city clipboard coffee restart motion
amber: sun star bolt files lock bell daylight wifiLimited dropper shade pencil home
green: battery.4 battery.5 battery.6 battery.7 battery.8 battery.9 charging.0 charging.1 charging.2 charging.3 charging.4 charging.5 charging.6 charging.7 charging.8 charging.9 saver card save picture message puzzle
teal: balanced tune chip ram pulse speed clock calculator items photo watch words
slate: wifiOff volumeOff microphoneOff bluetoothOff bellOff cog keyboard mouse eye eyeOff gap press
"""
FLUENT = dict(calendar="calendar", headphones="headphones", headset="headset", laptop="laptop", phone="phone", lock="lock-closed", cog="settings", home="home", picture="image", photo="camera", palette="paint-brush",
              letters="text-edit-style", apps="apps", clock="clock", star="star", web="globe", bell="alert", puzzle="puzzle-piece", clipboard="clipboard", microphone="mic", message="chat", city="building-multiple", tune="options", record="video", pencil="edit", looks="design-ideas")
PROGRAMS = """docker=docker,lazydocker,ctop git=git,tig,lazygit,gitui github=gh kubernetes=kubectl,k9s,stern helm=helm python=python,python3,ipython,pip,pip3,uv pytest=pytest nodejs=node npm=npm,npx yarn=yarn pnpm=pnpm bun=bun,bunx denojs=deno
vitejs=vite rust=cargo,rustc,rustup,bacon go=go postgresql=psql,pgcli mysql=mysql,mycli mariadb=mariadb sqlite=sqlite3,litecli redis=redis-cli mongodb=mongosh vim=vim,vi neovim=nvim emacs=emacs helix=hx,helix tmux=tmux ansible=ansible,ansible-playbook
terraform=terraform opentofu=tofu cmake=cmake gradle=gradle maven=mvn gcc=gcc,g++ lua=lua bash=bash archlinux=pacman,yay,paru,makepkg,omarchy-update,omarchy-pkg-install ssh=ssh,mosh,autossh podman=podman ruby=ruby,irb php=php perl=perl java=java powershell=pwsh
claude=claude gemini=gemini codex=codex cursor=cursor,cursor-agent opencode=opencode grok=grok copilot=copilot kimi=kimi devin=devin agy=agy qwen=qwen deepseek=deepseek ollama=ollama nginx=nginx wireshark=wireshark,tshark,termshark""".split()
# Black or nearly so, which a dark bar would swallow: these stand on white.
DARK = "opencode grok copilot kimi devin agy codex cursor ollama wireshark rust github ansible mariadb gradle mysql helm bash denojs powershell lua".split()
def key(): return svg("<rect x='1.5' y='3.5' width='21' height='17' rx='4.5' fill='url(#a)'/><path d='M6 9l3.4 3L6 15M12 15.2h5.6' fill='none' stroke='#fff' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'/>", gradient("a", "teal"))

AGENTS = Path("/usr/share/omarchy/shell/plugins/agents/assets")
def agent(name):
    """The logos of coding agents that come with Omarchy, in the ink for a light ground."""
    file = next((file for file in (AGENTS / f"{name}-light.svg", AGENTS / f"{name}.svg") if file.exists()), None) if name in "opencode grok copilot kimi devin agy qwen".split() else None
    if not file: return None
    text = re.sub(r"<\?xml.*?\?>|<!--.*?-->", "", file.read_text(), flags=re.S).strip().replace('"', "'")
    if "viewBox" not in text: wide, high = (re.search(rf"\b{side}='([0-9.]+)", text)[1] for side in ("width", "height")); text = text.replace("<svg", f"<svg viewBox='0 0 {wide} {high}'", 1)
    return re.sub(r"<svg[^>]*?(viewBox='[^']*')[^>]*>", lambda found: f"<svg xmlns='http://www.w3.org/2000/svg' {found[1]}>" , text, count=1)

def colour(name): return next(line.split(":")[0] for line in SIGNS.strip().splitlines() if name in line.split(":")[1].split())
def gradient(key, hue, box="x1='0' y1='0' x2='1' y2='1'"): light, deep = HUES[hue]; return f"<linearGradient id='{key}' {box}><stop stop-color='{light}'/><stop offset='1' stop-color='{deep}'/></linearGradient>"
def svg(body, *shades, view="0 0 24 24"): return f"<svg xmlns='http://www.w3.org/2000/svg' viewBox='{view}'><defs>{''.join(shades)}</defs>{body}</svg>"

GREY, SLASH = "#8d97a8", "<path d='M4 4l16 16' stroke='#ff4d42' stroke-width='2.4' stroke-linecap='round'/>"
def wifi(level, off=False, hue="blue"):
    """Four steps: the dot and three arcs. Those not reached are grey."""
    arcs = ["M8.6 14.9a4.8 4.8 0 0 1 6.8 0", "M5.6 11.6a9 9 0 0 1 12.8 0", "M2.6 8.4a13.3 13.3 0 0 1 18.8 0"]
    lit = lambda at: f"stroke='{GREY}' stroke-opacity='.45'" if off or level <= at else "stroke='url(#a)'"
    body = "".join(f"<path d='{path}' fill='none' {lit(at + 1)} stroke-width='2.5' stroke-linecap='round'/>" for at, path in enumerate(arcs))
    dot = f"<circle cx='12' cy='18.6' r='2.1' " + (f"fill='{GREY}' fill-opacity='.45'/>" if off or not level else "fill='url(#a)'/>")
    return svg(body + dot + (SLASH if off else ""), gradient("a", hue, "gradientUnits='userSpaceOnUse' x1='4' y1='5' x2='18' y2='21'"))
def battery(level, charging=False):
    hue = "green" if charging or level > .32 else "orange" if level > .16 else "red"
    body = f"<rect x='1.5' y='6.2' width='18.4' height='11.6' rx='3.6' fill='{GREY}' fill-opacity='.42'/><rect x='21' y='9.8' width='1.9' height='4.4' rx='.95' fill='{GREY}' fill-opacity='.8'/>"
    body += f"<rect x='3.3' y='8' width='{max(2.4, 14.8 * level):.1f}' height='8' rx='2' fill='url(#a)'/>"
    if charging: body += "<path d='M11.9 5.2l-4.7 7.4h3l-1 6.2 5-7.6h-3.1z' fill='#ffd43b' stroke='#7a5200' stroke-opacity='.55' stroke-width='.7' stroke-linejoin='round'/>"
    return svg(body, gradient("a", hue, "x1='0' y1='0' x2='0' y2='1'"))
def volume(waves, off=False):
    body = f"<path d='M3.4 9h2.9l4.5-3.8c.7-.6 1.7-.1 1.7.8v12c0 .9-1 1.4-1.7.8L6.3 15H3.4C2.6 15 2 14.4 2 13.6v-3.2C2 9.6 2.6 9 3.4 9z' fill='{GREY if off else 'url(#a)'}'/>"
    if off: body += "<path d='M15.8 9.3l5.2 5.4m0-5.4l-5.2 5.4' stroke='#ff4d42' stroke-width='2.2' stroke-linecap='round'/>"
    else: body += "".join(f"<path d='{path}' fill='none' stroke='url(#b)' stroke-width='2.1' stroke-linecap='round'/>" if at < waves else "" for at, path in enumerate(["M15.4 9.2a4 4 0 0 1 0 5.6", "M18.2 6.6a7.7 7.7 0 0 1 0 10.8"]))
    return svg(body, gradient("a", "violet"), gradient("b", "pink", "gradientUnits='userSpaceOnUse' x1='15' y1='6' x2='21' y2='18'"))
def rune(state):
    ground = f"fill='{GREY}'" if state == "off" else "fill='url(#a)'"
    body = f"<rect x='5.6' y='1.6' width='12.8' height='20.8' rx='6.4' {ground}/><path d='M8.9 8.7l6.2 6.2-3.1 2.9V6.2l3.1 2.9-6.2 6.2' fill='none' stroke='#fff' stroke-width='1.6' stroke-linejoin='round' stroke-linecap='round'/>"
    if state == "on": body += "<circle cx='2.4' cy='12' r='1.5' fill='#33c06a'/><circle cx='21.6' cy='12' r='1.5' fill='#33c06a'/>"
    return svg(body, gradient("a", "blue", "x1='0' y1='0' x2='0' y2='1'"))
def sun():
    rays = "".join(f"<path d='M12 1.6v2.5' transform='rotate({turn} 12 12)' stroke='url(#b)' stroke-width='2.2' stroke-linecap='round'/>" for turn in range(0, 360, 45))
    return svg(rays + "<circle cx='12' cy='12' r='5.4' fill='url(#a)'/>", "<radialGradient id='a'><stop stop-color='#fff2a8'/><stop offset='1' stop-color='#ffb300'/></radialGradient>", gradient("b", "orange", "gradientUnits='userSpaceOnUse' x1='12' y1='1' x2='12' y2='5'"))
DRAWN = {**{f"wifi.{at}": wifi(at) for at in range(5)}, "wifiOff": wifi(0, True), "wifiLimited": wifi(4, hue="orange"), "sun": sun(), "daylight": sun(),
         **{f"battery.{at}": battery((at + 1) / 10) for at in range(10)}, **{f"charging.{at}": battery((at + 1) / 10, True) for at in range(10)},
         **{f"volume.{at}": volume(at) for at in range(3)}, "volumeOff": volume(0, True), "bluetooth": rune(""), "bluetoothOn": rune("on"), "bluetoothOff": rune("off")}

def taken(pack, name):
    """A picture out of a set, with names of its own for its gradients."""
    icon = pack["icons"].get(name)
    if not icon: return None
    wide, high = icon.get("width", pack.get("width", 16)), icon.get("height", pack.get("height", 16))
    return svg(icon["body"], view=f"{icon.get('left', 0)} {icon.get('top', 0)} {wide} {high}").replace("<defs></defs>", "")
def fluent_(name): return next((found for size in (24, 28, 20, 32, 48, 16) if (found := taken(fluent, f"{name}-{size}"))), None)

font = TTFont(here / "PhosphorFill.ttf"); glyphs, places = font.getGlyphSet(), font.getBestCmap()
def filled(code, hue):
    pen, bounds = SVGPathPen(glyphs, lambda v: f"{v:.0f}"), BoundsPen(glyphs)
    glyphs[places[code]].draw(pen); glyphs[places[code]].draw(bounds)
    left, low, right, high = bounds.bounds; size = max(right - left, high - low) * 1.04
    view = f"{(left + right - size) / 2:.0f} {-(low + high + size) / 2:.0f} {size:.0f} {size:.0f}"
    return svg(f"<path transform='scale(1 -1)' d='{pen.getCommands()}' fill='url(#a)'/>", gradient("a", hue, "x1='0' y1='1' x2='1' y2='0'"), view=view)

icons = {}
for name, value in re.findall(r'\b(\w+) = (\[[^\]]*\]|"[^"]*")', (here / "../model/Icons.js").read_text()):
    found = [int(code, 16) for code in re.findall(r"\\u\{([0-9A-F]+)\}", value)]
    icons.update({f"{name}.{at}": code for at, code in enumerate(found)} if value[0] == "[" else {name: found[0]})

for folder in ("colour", "programs"): shutil.rmtree(here / folder, ignore_errors=True); (here / folder).mkdir()
rows, plain = [], []
for name, code in icons.items():
    try: hue = colour(name)
    except StopIteration: plain.append(name); rows.append(f'  "\\u{{{code:X}}}": []'); continue   # an arrow, a cross: no colour of its own
    base = name if name in DRAWN or name in FLUENT else ""
    picture = DRAWN.get(name) or (fluent_(FLUENT[name]) if name in FLUENT else None)
    if name in FLUENT and not picture: print("not in Fluent Color:", name, FLUENT[name])
    if name == "microphoneOff": picture = fluent_("mic").replace("</svg>", "") + "<path d='M4 4l16 16' stroke='#ff4d42' stroke-width='2.6' stroke-linecap='round'/></svg>"
    (here / "colour" / f"{name}.svg").write_text(picture or filled(code, hue))
    rows.append(f'  "\\u{{{code:X}}}": ["{name}", "{HUES[hue][0]}", "{HUES[hue][1]}"]')
known = {}
for row in PROGRAMS:
    logo, names = row.split("=")
    picture = key() if logo == "ssh" else taken(logos, logo) if logo == "go" else taken(logos, "google-gemini-icon") if logo == "gemini" else agent(logo) or taken(devicon, logo) or taken(logos, logo)
    if logo in DARK:
        x, y, wide, high = map(float, re.search(r"viewBox='([^']*)'", picture)[1].split()); size = max(wide, high) * 1.36
        left, top = x + (wide - size) / 2, y + (high - size) / 2
        picture = re.sub(r"viewBox='[^']*'>", f"viewBox='{left:.2f} {top:.2f} {size:.2f} {size:.2f}'><rect x='{left:.2f}' y='{top:.2f}' width='{size:.2f}' height='{size:.2f}' rx='{size * .24:.2f}' fill='#fff'/>", picture, count=1)
    if not picture: print("no logo:", logo); continue
    (here / "programs" / f"{logo}.svg").write_text(picture)
    known.update({name: logo for name in names.split(",")})
(here / "../model/Signs.js").write_text("// Made by signs/colour.py: every sign there is, with its picture in full colour and the colour\n// it has on a dark and on a light ground. A sign without any is an arrow or the like.\nvar SIGNS = {\n" + ",\n".join(rows) + "\n}\n"
    + "// The programs of a terminal there is a logo for, in signs/programs.\nvar PROGRAMS = " + json.dumps(known) + "\n\nif (typeof module !== \"undefined\") module.exports = { SIGNS: SIGNS, PROGRAMS: PROGRAMS }\n")
size = lambda folder: sum(file.stat().st_size for file in (here / folder).iterdir()) // 1024
print(f"{len(rows)} signs, {len(rows) - len(plain)} in colour ({size('colour')} KB), {len(set(known.values()))} logos ({size('programs')} KB) for {len(known)} programs. Without colour: {' '.join(plain)}")
