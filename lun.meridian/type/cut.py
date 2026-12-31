# Cuts fixed weights out of a variable font, named the way every program expects:
# family "Geist", style "SemiBold". Qt loads only one weight from a bundled variable font.
import sys
from fontTools.ttLib import TTFont
from fontTools.varLib import instancer
source, out, family, rest = sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4:]
others = {k: float(v) for k, v in (r.split("=") for r in rest)}
STYLE = {300: "Light", 400: "Regular", 500: "Medium", 600: "SemiBold", 700: "Bold"}
for weight, style in STYLE.items():
    font = instancer.instantiateVariableFont(TTFont(source), {"wght": weight, **others}, inplace=False, overlap=instancer.OverlapMode.REMOVE if "--clean" in rest else instancer.OverlapMode.KEEP_AND_SET_FLAGS)
    names, plain = font["name"], style in ("Regular", "Bold")
    put = lambda i, text: names.setName(text, i, 3, 1, 0x409)
    names.names = [n for n in names.names if n.nameID in (0, 5, 8, 9, 11, 13, 14) and n.platformID == 3]
    put(1, family if plain else f"{family} {style}"); put(2, style if plain else "Regular")
    put(3, f"{family} {style}"); put(4, f"{family} {style}"); put(6, f"{family.replace(' ', '')}-{style}")
    if not plain: put(16, family); put(17, style)
    font["OS/2"].usWeightClass = weight
    font["OS/2"].fsSelection = (font["OS/2"].fsSelection & ~0b1100001) | (0x20 if style == "Bold" else 0x40)
    font["head"].macStyle = 1 if style == "Bold" else 0
    for tag in ("STAT", "avar", "MVAR", "HVAR", "DSIG"):
        if tag in font: del font[tag]
    path = f"{out}/{family.replace(' ', '')}-{style}.ttf"
    font.save(path); print(path.rsplit("/", 1)[1])
