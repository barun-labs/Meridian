"""Makes cities.txt out of GeoNames' cities15000.zip (geonames.org, CC BY 4.0):
    python3 -I build.py cities15000.zip > cities.txt
Largest first, so the first match of a search is the likeliest one."""
import sys
import unicodedata
import zipfile

# Names people type that are not the city's name on the map.
ALSO = {
    ("Kuala Lumpur", "MY"): "KL", ("Johor Bahru", "MY"): "JB", ("George Town", "MY"): "Penang, Georgetown", ("Malacca", "MY"): "Melaka",
    ("Kota Kinabalu", "MY"): "KK", ("New York City", "US"): "NYC", ("Los Angeles", "US"): "LA", ("San Francisco", "US"): "SF",
    ("Washington", "US"): "DC, Washington DC", ("Ho Chi Minh City", "VN"): "Saigon, HCMC", ("Mumbai", "IN"): "Bombay", ("Bengaluru", "IN"): "Bangalore",
    ("Chennai", "IN"): "Madras", ("Kolkata", "IN"): "Calcutta", ("Guangzhou", "CN"): "Canton", ("Beijing", "CN"): "Peking", ("Kyiv", "UA"): "Kiev",
    ("Rio de Janeiro", "BR"): "Rio", ("Hong Kong", "HK"): "HK", ("Singapore", "SG"): "SG", ("Yangon", "MM"): "Rangoon",
}
NAMES = {("New York City", "US"): "New York"}   # shown so in the panel
LANDS = {"GB": "United Kingdom", "KR": "South Korea", "KP": "North Korea", "CD": "DR Congo", "CG": "Congo", "AS": "American Samoa", "WS": "Samoa",
         "VI": "US Virgin Islands", "VG": "British Virgin Islands", "SX": "Sint Maarten", "MF": "Saint Martin"}

with zipfile.ZipFile(sys.argv[1]) as pack:
    rows = [line.split("\t") for line in pack.read("cities15000.txt").decode("utf-8").splitlines()]
countries = [line.rstrip("\n").split("\t") for line in open("/usr/share/zoneinfo/iso3166.tab", encoding="utf-8") if line[0] != "#"]

seen, lines = set(), []
for row in sorted(rows, key=lambda r: -int(r[14] or 0)):
    name, plain, lat, lon, kind, code, people, zone = row[1], row[2], float(row[4]), float(row[5]), row[7], row[8], int(row[14] or 0), row[17]
    # A part of a city is not a city; capitals and state seats count at any size.
    if kind in ("PPLX", "PPLH", "PPLQ", "PPLW") or not zone or (people < 50000 and kind not in ("PPLC", "PPLA")):
        continue
    if "|" in name + plain or (name, code, zone) in seen or (code == "FR" and any(c.isdigit() for c in name)):   # the districts of Paris
        continue
    seen.add((name, code, zone))
    shown = NAMES.get((name, code), name)
    bare = "".join(c for c in unicodedata.normalize("NFD", name) if not unicodedata.combining(c))   # Zürich, Zurich
    also = [text for text in dict.fromkeys((bare, plain, ALSO.get((name, code), ""))) if text and text not in (shown, name)]
    lines.append(f"{shown}|{code}|{lat:.2f}|{lon:.2f}|{zone}|{', '.join(also)}")

print("# Cities of 50 000 people and more, capitals and state seats, the largest first.")
print("# Made by build.py from GeoNames (geonames.org), licensed CC BY 4.0. name|country|lat|lon|zone|other names")
for code, name in countries:
    print(f"={code}|{LANDS.get(code, name)}")
print("\n".join(lines))
missing = [key for key in ALSO if not any(line.startswith(f"{NAMES.get(key, key[0])}|{key[1]}|") for line in lines)]
print(len(lines), "cities; not found:", missing, file=sys.stderr)
