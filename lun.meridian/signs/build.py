"""Builds the sign sets: a small font for each, with every sign of model/Icons.js at the
place the icon font has it, so choosing another set changes a font name and nothing else.
  uv run --with fonttools python build.py <folder with the fonts as downloaded>
Phosphor (MIT), Lucide (ISC), Tabler (MIT) and Material Symbols (Apache 2.0); see LICENSES.txt."""
import json, re, sys
from pathlib import Path
from fontTools.ttLib import TTFont
from fontTools.subset import Subsetter, Options
from fontTools.varLib import instancer

here, src = Path(__file__).resolve().parent, Path(sys.argv[1])

def icons():
    """{name: character}, `wifi.0` for the first of a row"""
    out = {}
    for name, value in re.findall(r'\b(\w+) = (\[[^\]]*\]|"[^"]*")', (here / "../model/Icons.js").read_text()):
        found = [int(code, 16) for code in re.findall(r"\\u\{([0-9A-F]+)\}", value)]
        out.update({f"{name}.{at}": code for at, code in enumerate(found)} if value[0] == "[" else {name: found[0]})
    return out

def phosphor(weight):
    """Several names share a drawing: "a, b" """
    return {name.strip(): row["properties"]["code"] for row in json.loads((src / f"ph/{weight}.json").read_text())["icons"] for name in row["properties"]["name"].split(",")}

signs = icons()
rows = [line.split() for line in (here / "names.txt").read_text().splitlines() if line and line[0] != "#"]
missing = set(signs) ^ {row[0] for row in rows}
if missing: sys.exit(f"names.txt and Icons.js differ: {sorted(missing)}")

lucide = {name: int(row["encodedCode"][1:], 16) for name, row in json.loads((src / "luc/info.json").read_text()).items()}
tabler = {name: int(code, 16) for name, code in re.findall(r'\.ti-([\w-]+):before\s*\{\s*content:\s*"\\([0-9a-f]+)', (src / "tab/tabler.css").read_text())}
symbols = {line.split()[0]: int(line.split()[1], 16) for line in (src / "nf/ms.codepoints").read_text().splitlines()}
symbols.update(check=0xE5CA, search=0xE8B6, category=0xE574, language=0xE894)   # moved since the font Arch ships
rounded = "/usr/share/fonts/TTF/MaterialSymbolsRounded[FILL,GRAD,opsz,wght].ttf"
SETS = [
    ("Phosphor", src / "ph/Phosphor.ttf", 1, phosphor("regular"), ""), ("Phosphor Thin", src / "ph/Phosphor-Thin.ttf", 1, phosphor("thin"), "-thin"),
    ("Phosphor Light", src / "ph/Phosphor-Light.ttf", 1, phosphor("light"), "-light"),
    ("Phosphor Bold", src / "ph/Phosphor-Bold.ttf", 1, phosphor("bold"), "-bold"), ("Phosphor Fill", src / "ph/Phosphor-Fill.ttf", 1, phosphor("fill"), "-fill"),
    ("Lucide", src / "luc/lucide.ttf", 2, lucide, ""), ("Tabler", src / "tab/tabler.ttf", 3, tabler, ""),
    ("Symbols", rounded, 4, symbols, dict(FILL=0, GRAD=0, opsz=24, wght=400)), ("Symbols Fill", rounded, 4, symbols, dict(FILL=1, GRAD=0, opsz=24, wght=400)),
]
for family, source, column, codes, extra in SETS:
    ending = extra if isinstance(extra, str) else ""
    want = {row[0]: codes.get(row[column] + ending, codes.get(row[column])) for row in rows}
    lost = [f"{name} ({row[column]})" for row in rows for name in [row[0]] if want[name] is None]
    if lost: print(f"{family}: not found: {', '.join(lost)}"); continue
    font = TTFont(source)
    names = font.getBestCmap()
    lost = [f"{name} {hex(code)}" for name, code in want.items() if code not in names]
    if lost: print(f"{family}: not in the font: {', '.join(lost)}"); continue
    if "fvar" in font: font = instancer.instantiateVariableFont(font, extra)
    for layout in ("GSUB", "GPOS", "GDEF"):   # their words-into-signs tables, one of them broken
        if layout in font: del font[layout]
    keep = Options(); keep.layout_features = []; keep.hinting = False; keep.name_IDs = [1, 2, 4, 6]; keep.notdef_outline = True
    cutter = Subsetter(keep); cutter.populate(unicodes=set(want.values())); cutter.subset(font)
    # A place past U+FFFF needs a table of its own.
    if family == "Phosphor Fill":   # which has these cut out of a square
        bold = TTFont(src / "ph/Phosphor-Bold.ttf"); bolds, places = phosphor("bold"), bold.getBestCmap()
        for row in rows:
            if row[1] in ("plus", "minus", "check", "x"):
                to, came = names[want[row[0]]], places[bolds[row[1] + "-bold"]]
                font["glyf"][to] = bold["glyf"][came]; font["hmtx"][to] = bold["hmtx"][came]
    from fontTools.ttLib.tables._c_m_a_p import cmap_format_12
    table = cmap_format_12(12); table.platformID, table.platEncID, table.language, table.format, table.reserved, table.length, table.nGroups = 3, 10, 0, 12, 0, 0, 0
    table.cmap = {signs[name]: names[code] for name, code in want.items()}
    font["cmap"].tables = [table]
    name = "Meridian " + family
    font["name"].names = [record for record in font["name"].names if record.nameID in (1, 2, 4, 6)]
    for record in font["name"].names: record.string = {1: name, 2: "Regular", 4: name, 6: name.replace(" ", "")}[record.nameID]
    font["OS/2"].usWeightClass = 400
    out = here / (family.replace(" ", "") + ".ttf"); font.save(out)
    print(f"{family}: {len(table.cmap)} signs, {out.stat().st_size // 1024} KB")
