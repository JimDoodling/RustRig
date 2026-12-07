#!/usr/bin/env python3
"""Builds the names the map can show (the GPS layer): towns, mountains and landmarks, rivers and lakes,
deserts and other country, capes, islands and seas.

  australia_names.json   every name with its kind, place and the zoom it first shows at; and the river lines

Usage: python3 names.py --work <scratch folder for downloads> --out ../game/data/maps
Needs numpy, pillow and pyshp, and the height map already built in --out (every peak is moved
to the highest ground near where its source put it).

Where the names come from:
  Natural Earth 10m (public domain): populated places, rivers, lakes, geographic regions, elevation points,
    marine areas.
  GeoNames (CC BY 4.0), by way of the cities.json list (github.com/lutangar/cities.json): towns of over
    a thousand people. It gives no head counts, so after Natural Earth's places the towns are shown in
    the order that fills the map most evenly: the most out-of-the-way first.
  BY_HAND below: outback places too small for either list, and peaks, ranges, country and waters that
    Natural Earth leaves out, put in from general knowledge. Their places are good to a few kilometres
    and their heights are the commonly given ones; they are marked "hand" so they can be checked."""
import argparse
import json
import math
import os
import urllib.request
import zipfile

import numpy as np
import shapefile
from PIL import Image

import places
from grid import EAST, NORTH, SOUTH, WEST

NATURAL_EARTH = "https://naturalearth.s3.amazonaws.com/10m_physical/{name}.zip"
TOWNS = "https://raw.githubusercontent.com/lutangar/cities.json/master/cities.json"
RIVER_FILES = ("ne_10m_rivers_lake_centerlines", "ne_10m_rivers_australia")
CREDIT = "More place names: GeoNames, CC BY 4.0."

# A name's `level` is how far the map must be zoomed in before it shows: 1 is the whole map in view, 2 is
# twice as close. Within a kind, names are given levels so that those showing at any zoom keep about
# SPACING screen pixels apart (the game still drops any that would overlap on the day).
WHOLE_MAP = 0.163    # screen pixels to a map pixel with the whole map in view on a 1080p screen
MAP_WIDTH = 8192
SPACING = {"town": 80.0, "peak": 150.0}
CLOSEST = 30.0
CITY = 100000        # people: from here up a town is drawn as a city
CAPITALS = {"Sydney", "Melbourne", "Brisbane", "Perth", "Adelaide", "Hobart", "Darwin", "Canberra"}
NOT_HERE = {"AUSTRALIA", "Sumba", "TIMOR", "Louisiade Archipelago", "D’Entrecasteaux Islands", "Bonaparte", "Savu Sea", "Rowley Shoals"}
SPELT_OUT = {"Ra.": "Range", "Mts.": "Mountains", "I.": "Island", "Pen.": "Peninsula", "Pen": "Peninsula", "St.": "St"}
CREEKS = {"Cooper", "Eyre", "Sturt", "Strzelecki"}
REGION_KINDS = {"Island": "island", "Island group": "island", "Range/mtn": "range", "Pen/cape": "cape", "Plateau": "country", "Desert": "desert",
                "Plain": "country", "Coast": "cape", "Geoarea": "country", "Basin": "country", "cape": "cape",
                "sea": "sea", "gulf": "sea", "bay": "sea", "strait": "sea", "reef": "sea"}
LEVEL_BY_RANK = [(2, 1.0), (3, 1.3), (4, 1.9), (5, 2.6), (6, 3.6), (8, 5.0), (10, 7.0), (99, 9.0)]
RIVER_LEVELS = [(1000.0, 1.5), (500.0, 2.4), (250.0, 3.6), (120.0, 5.5), (0.0, 8.0)]   # km long: level
RIVER_TRUE = 0.004   # degrees a river line may be off after it is thinned: under one map pixel

# name, longitude, latitude (and for a peak, metres)
BY_HAND = {
    "town": [
        ("Birdsville", 139.35, -25.90), ("Oodnadatta", 135.45, -27.55), ("Innamincka", 140.74, -27.71), ("Marree", 138.06, -29.65),
        ("Marble Bar", 119.75, -21.17), ("Eucla", 128.88, -31.68), ("Tibooburra", 142.01, -29.43), ("Wilcannia", 143.38, -31.56),
        ("Boulia", 139.91, -22.91), ("Camooweal", 138.12, -19.92), ("Borroloola", 136.30, -16.07), ("Meekatharra", 118.49, -26.59),
        ("Wiluna", 120.22, -26.59), ("Norseman", 121.78, -32.20), ("Wyndham", 128.12, -15.49), ("Woomera", 136.82, -31.20),
        ("Leigh Creek", 138.40, -30.59), ("Thargomindah", 143.82, -27.99), ("Windorah", 142.66, -25.42), ("Bedourie", 139.47, -24.36),
        ("William Creek", 136.34, -28.91), ("Yulara", 130.99, -25.24), ("Halls Creek", 127.67, -18.23), ("Fitzroy Crossing", 125.57, -18.19),
        ("Daly Waters", 133.37, -16.25), ("Mataranka", 133.07, -14.92), ("Elliott", 133.54, -17.55), ("Barrow Creek", 133.89, -21.53),
        ("Ti Tree", 133.42, -22.13), ("Kulgera", 133.30, -25.84), ("Marla", 133.62, -27.30), ("Glendambo", 135.74, -30.97),
        ("Nullarbor Roadhouse", 130.90, -31.45), ("Balladonia", 123.62, -32.35), ("Caiguna", 125.49, -32.27), ("Cocklebiddy", 126.10, -32.04),
        ("Madura", 127.02, -31.90), ("Border Village", 129.00, -31.64), ("Penong", 133.01, -31.93), ("Cameron Corner", 141.00, -29.00),
        ("Poeppel Corner", 138.00, -26.00), ("Surveyor Generals Corner", 129.00, -26.00), ("Dalhousie Springs", 135.50, -26.42),
        ("Mount Dare", 135.25, -26.07), ("Warburton", 126.58, -26.13), ("Giles", 128.30, -25.03), ("Kiwirrkurra", 127.76, -22.82),
        ("Kintore", 129.38, -23.27), ("Papunya", 131.91, -23.21), ("Yuendumu", 131.80, -22.26), ("Hermannsburg", 132.78, -23.94),
        ("Kalumburu", 126.64, -14.30), ("Sandfire Roadhouse", 121.14, -19.77), ("Nanutarra", 115.50, -22.54), ("Burketown", 139.55, -17.74),
        ("Normanton", 141.08, -17.67), ("Karumba", 140.83, -17.49), ("Coen", 143.20, -13.94), ("Laura", 144.45, -15.56),
        ("Bamaga", 142.39, -10.89), ("Hungerford", 144.41, -29.00), ("White Cliffs", 143.09, -30.85), ("Menindee", 142.42, -32.39),
        ("Silverton", 141.22, -31.88), ("Lightning Ridge", 147.98, -29.43), ("Arkaroola", 139.34, -30.31), ("Blinman", 138.68, -31.09),
        ("Parachilna", 138.40, -31.13), ("Mungerannie", 138.66, -28.02), ("Lyndhurst", 138.35, -30.29), ("Finke", 134.58, -25.58),
        ("Docker River", 129.10, -24.87), ("Telfer", 122.23, -21.71), ("Nullagine", 120.11, -21.89), ("Wittenoom", 118.34, -22.24),
        ("Cue", 117.90, -27.42), ("Mount Magnet", 117.85, -28.06), ("Sandstone", 119.30, -27.99), ("Leonora", 121.33, -28.88),
        ("Laverton", 122.40, -28.63), ("Menzies", 121.03, -29.69),
    ],
    "peak": [
        ("Mount Townsend", 148.26, -36.42, 2209), ("Mount Jagungal", 148.39, -36.14, 2061), ("Mount Feathertop", 147.13, -36.90, 1922),
        ("Bimberi Peak", 148.79, -35.66, 1913), ("Mount Hotham", 147.13, -36.98, 1861), ("Mount Howitt", 146.67, -37.17, 1742),
        ("Mount Buffalo", 146.78, -36.73, 1723), ("Ben Lomond", 147.67, -41.53, 1572), ("Mount Baw Baw", 146.27, -37.84, 1567),
        ("Point Lookout", 152.41, -30.49, 1563), ("Cradle Mountain", 145.95, -41.68, 1545), ("Mount Kaputar", 150.16, -30.27, 1510),
        ("Frenchmans Cap", 145.83, -42.27, 1446), ("Mount Woodroffe", 131.74, -26.32, 1435), ("Mount Field West", 146.52, -42.66, 1434),
        ("Mount Anne", 146.42, -42.95, 1423), ("Mount Canobolas", 148.98, -33.34, 1397), ("Mount Sonder", 132.57, -23.58, 1380),
        ("Mount Superbus", 152.46, -28.22, 1375), ("Thornton Peak", 145.38, -16.17, 1374), ("Mount Barney", 152.69, -28.28, 1359),
        ("Bellenden Ker", 145.86, -17.26, 1593), ("Mount Wellington", 147.24, -42.90, 1271), ("Mount Bruce", 118.14, -22.61, 1234),
        ("Federation Peak", 146.47, -43.27, 1224), ("Mount Elliot", 146.98, -19.50, 1218), ("Mount Exmouth", 148.99, -31.31, 1206),
        ("Mount William", 142.60, -37.29, 1167), ("Bunya Mountains", 151.55, -26.83, 1135), ("Mount Nameless", 117.76, -22.72, 1128),
        ("Mount Augustus", 116.83, -24.33, 1105), ("Kata Tjuta", 130.73, -25.30, 1066), ("Toolbrunup", 118.05, -34.39, 1052),
        ("Mount Macedon", 144.58, -37.38, 1001), ("Mount Remarkable", 138.16, -32.80, 960), ("Walshs Pyramid", 145.79, -17.12, 922),
        ("Mount Imlay", 149.74, -37.18, 886), ("Mount Conner", 131.90, -25.50, 859), ("Central Mount Stuart", 133.42, -21.90, 846),
        ("Mount Dromedary", 150.03, -36.30, 806), ("Mount Lofty", 138.71, -34.97, 727), ("Pigeon House Mountain", 150.26, -35.35, 720),
        ("Peak Charles", 121.16, -32.88, 651), ("Glass House Mountains", 152.95, -26.90, 556), ("Mount Arapiles", 141.83, -36.75, 369),
        ("Mount Gambier", 140.78, -37.84, 190),
    ],
    "landmark": [
        ("Kings Canyon", 131.49, -24.25), ("Chambers Pillar", 133.83, -24.87), ("Devils Marbles", 134.26, -20.57),
        ("Wolfe Creek Crater", 127.80, -19.17), ("Bungle Bungle Range", 128.40, -17.48), ("Wave Rock", 118.90, -32.44),
        ("The Pinnacles", 115.16, -30.60), ("Gosses Bluff", 132.31, -23.82), ("Wilpena Pound", 138.60, -31.53),
        ("Twelve Apostles", 143.10, -38.66), ("Katherine Gorge", 132.42, -14.31), ("Windjana Gorge", 124.98, -17.41),
        ("Carnarvon Gorge", 148.21, -25.06),
    ],
    "range": [
        ("Snowy Mountains", 148.4, -36.2), ("Grampians", 142.45, -37.2), ("Stirling Range", 118.0, -34.4), ("Musgrave Ranges", 131.5, -26.3),
        ("Petermann Ranges", 129.5, -25.0), ("Gawler Ranges", 135.5, -32.5), ("Davenport Range", 134.9, -20.8), ("Barrier Range", 141.5, -31.6),
        ("King Leopold Ranges", 125.8, -17.3), ("Carnarvon Range", 148.2, -25.1), ("Warrumbungle Range", 149.0, -31.3),
        ("Mount Lofty Ranges", 138.9, -34.8),
    ],
    "country": [
        ("Pilbara", 118.8, -22.2), ("Top End", 132.5, -13.5), ("Channel Country", 141.0, -25.5), ("Gulf Country", 139.5, -18.2),
        ("Mallee", 141.5, -35.2), ("Wheatbelt", 117.8, -31.5), ("Goldfields", 121.5, -30.5), ("Kakadu", 132.6, -12.9), ("Monaro", 149.1, -36.4),
        ("New England", 151.6, -30.3), ("Gippsland", 147.0, -38.0), ("Wimmera", 142.2, -36.6), ("Central Highlands", 146.5, -42.0),
    ],
    "desert": [("Little Sandy Desert", 122.5, -24.3), ("Sturt Stony Desert", 139.7, -27.2), ("Tirari Desert", 138.3, -28.3)],
    "cape": [
        ("Eyre Peninsula", 135.6, -33.6), ("Yorke Peninsula", 137.6, -34.6), ("Cape Leveque", 122.93, -16.40), ("Cape Tribulation", 145.47, -16.07),
        ("Cape Naturaliste", 115.0, -33.53), ("South East Cape", 146.82, -43.64), ("Cape Grim", 144.68, -40.68), ("Bunda Cliffs", 130.2, -31.6),
    ],
    "sea": [
        ("Indian Ocean", 113.3, -27.5), ("Southern Ocean", 127.0, -36.5), ("Tasman Sea", 153.0, -38.5), ("Coral Sea", 151.5, -17.0),
        ("Arafura Sea", 135.0, -10.4), ("Spencer Gulf", 137.2, -33.9), ("Port Phillip", 144.87, -38.1), ("Moreton Bay", 153.25, -27.3),
        ("Exmouth Gulf", 114.3, -22.2), ("King Sound", 123.5, -16.9), ("Van Diemen Gulf", 132.0, -11.9), ("Encounter Bay", 138.8, -35.7),
    ],
}
HAND_LEVELS = {"landmark": 3.0, "range": 2.6, "country": 2.2, "desert": 2.2, "cape": 3.0, "sea": 1.6}
BIG_WATERS = {"Indian Ocean": 1.0, "Southern Ocean": 1.0, "Tasman Sea": 1.0, "Coral Sea": 1.0, "Arafura Sea": 1.3}


def fetched(work: str, folder: str, name: str, url: str = NATURAL_EARTH) -> str:
    """The path of a Natural Earth layer (without .shp), downloaded and unpacked if it is not there."""
    into = os.path.join(work, folder, name)
    if not any(file.endswith(".shp") for file in (os.listdir(into) if os.path.isdir(into) else [])):
        os.makedirs(into, exist_ok=True)
        packed = into + ".zip"
        urllib.request.urlretrieve(url.format(name=name), packed)
        with zipfile.ZipFile(packed) as files:
            files.extractall(into)
    return os.path.join(into, name)


def records(path: str):
    """(fields with lower-case names, shape) of each thing in a layer."""
    reader = shapefile.Reader(path, encoding="utf-8")
    names = [field[0].lower() for field in reader.fields[1:]]
    for entry in reader.iterShapeRecords():
        yield dict(zip(names, entry.record)), entry.shape


def on_map(lon: float, lat: float) -> bool:
    return WEST < lon < EAST and SOUTH < lat < NORTH


def said(name: str) -> str:
    """A name as it is said: Natural Earth shouts the big ones and shortens the long ones."""
    words = name.replace("’", "'").split()
    if name.isupper():
        words = ["-".join(part.capitalize() for part in word.split("-")) for word in words]
    words = ["of" if word == "Of" else SPELT_OUT.get(word, word) for word in words]
    return " ".join(words)


def level_of_rank(rank: float) -> float:
    return next(level for most, level in LEVEL_BY_RANK if rank <= most)


def middle(shape) -> tuple[float, float]:
    """About the middle of a shape's biggest part: where its name goes."""
    points = np.asarray(shape.points, np.float64)
    parts = list(shape.parts) + [len(points)]
    best, most = points, -1.0
    for a, b in zip(parts[:-1], parts[1:]):
        ring = points[a:b]
        x, y = ring[:, 0], ring[:, 1]
        area = abs(float(np.dot(x[:-1], y[1:]) - np.dot(x[1:], y[:-1]))) * 0.5
        if area > most:
            best, most = ring, area
    x, y = best[:, 0], best[:, 1]
    cross = x[:-1] * y[1:] - x[1:] * y[:-1]
    if abs(cross.sum()) < 1e-9:
        return float(x.mean()), float(y.mean())
    return float(((x[:-1] + x[1:]) * cross).sum() / (3.0 * cross.sum())), float(((y[:-1] + y[1:]) * cross).sum() / (3.0 * cross.sum()))


def spaced(rows: list[dict], spacing: float) -> None:
    """Give each row, taken in the order given, the level at which it is `spacing` screen pixels clear of
    every row before it."""
    at = np.array([[(row["lon"] - WEST) / (EAST - WEST), (NORTH - row["lat"]) / (EAST - WEST)] for row in rows]) * MAP_WIDTH * WHOLE_MAP
    for n, row in enumerate(rows):
        clear = float(np.sqrt(((at[:n] - at[n]) ** 2).sum(axis=1)).min()) if n else 1e9
        row["level"] = round(min(max(spacing / max(clear, 1e-6), 1.0), CLOSEST), 2)


def towns(work: str) -> list[dict]:
    rows = [{"name": place["name"], "kind": "capital" if place["name"] in CAPITALS else "city" if place["people"] >= CITY else "town",
             "lon": place["lon"], "lat": place["lat"]} for place in places.load(work)]
    known = len(rows)
    path = os.path.join(work, "names", "towns.json")
    if not os.path.exists(path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        urllib.request.urlretrieve(TOWNS, path)
    with open(path, encoding="utf-8") as file:
        more = [(town["name"], float(town["lng"]), float(town["lat"]), "") for town in json.load(file) if town["country"] == "AU"]
    more += [(name, lon, lat, "hand") for name, lon, lat in BY_HAND["town"]]
    where = np.array([[row["lon"], row["lat"]] for row in rows])
    for name, lon, lat, by in more:
        if not on_map(lon, lat):
            continue
        apart = np.abs(where - (lon, lat)).max(axis=1)
        same = np.array([row["name"] == name for row in rows])
        if (apart < 0.02).any() or (same & (apart < 0.4)).any():
            continue
        rows.append({"name": name, "kind": "town", "lon": round(lon, 4), "lat": round(lat, 4), **({"by": by} if by else {})})
        where = np.vstack([where, (lon, lat)])
    # Natural Earth's places come biggest first; the rest in the order that fills the map most evenly
    rest = list(range(known, len(rows)))
    flat = where * (np.cos(np.radians(-27.0)), 1.0)
    clear = np.sqrt(((flat[rest][:, None, :] - flat[None, :known, :]) ** 2).sum(axis=2)).min(axis=1)
    order = list(range(known))
    for _ in rest:
        pick = int(np.argmax(clear))
        order.append(rest[pick])
        clear = np.minimum(clear, np.sqrt(((flat[rest] - flat[rest[pick]]) ** 2).sum(axis=1)))
        clear[pick] = -1.0
    rows = [rows[n] for n in order]
    spaced(rows, SPACING["town"])
    return rows


def peaks(work: str, out: str) -> list[dict]:
    rows = []
    for record, shape in records(fetched(work, "names", "ne_10m_geography_regions_elevation_points")):
        lon, lat = shape.points[0]
        if on_map(lon, lat) and record["name"] and record["featurecla"] == "mountain":
            rows.append({"name": said(record["name"]), "kind": "peak", "lon": round(lon, 4), "lat": round(lat, 4), "m": int(record["elevation"]), "rank": record["scalerank"]})
    rows.sort(key=lambda row: (row.pop("rank"), -row["m"]))
    for name, lon, lat, m in sorted(BY_HAND["peak"], key=lambda peak: -peak[3]):
        if not any(row["name"] == name for row in rows):
            rows.append({"name": name, "kind": "peak", "lon": lon, "lat": lat, "m": m, "by": "hand"})
    # each to the highest ground the height map has within about 5 km, so its name stands on its top
    heights = np.asarray(Image.open(os.path.join(out, "australia_heights.png")).convert("RGB"), np.int64)
    metres = (heights[:, :, 0] * 65536 + heights[:, :, 1] * 256 + heights[:, :, 2]) * 0.1 - 10000.0
    high, wide = metres.shape
    for row in rows:
        j, i = int((NORTH - row["lat"]) / (NORTH - SOUTH) * high), int((row["lon"] - WEST) / (EAST - WEST) * wide)
        patch = metres[max(j - 10, 0):j + 11, max(i - 10, 0):i + 11]
        dj, di = np.unravel_index(int(np.argmax(patch)), patch.shape)
        row["lat"] = round(NORTH - (max(j - 10, 0) + dj + 0.5) / high * (NORTH - SOUTH), 4)
        row["lon"] = round(WEST + (max(i - 10, 0) + di + 0.5) / wide * (EAST - WEST), 4)
    spaced(rows, SPACING["peak"])
    return rows


def regions(work: str) -> list[dict]:
    rows = []
    for layer in ("ne_10m_geography_regions_polys", "ne_10m_geography_regions_points", "ne_10m_geography_marine_polys"):
        for record, shape in records(fetched(work, "names", layer)):
            name = record["name"]
            kind = REGION_KINDS.get(record["featurecla"])
            if not name or name in NOT_HERE or kind is None:
                continue
            lon, lat = shape.points[0] if len(shape.points) == 1 else middle(shape)
            if not on_map(lon, lat):
                continue
            name = said(name)
            if name == "Fraser Island":
                name = "K'gari (Fraser Island)"
            rows.append({"name": name, "kind": "country" if name == "Arnhem Land" else kind, "lon": round(lon, 3), "lat": round(lat, 3), "level": level_of_rank(record["scalerank"])})
    for kind in ("landmark", "range", "country", "desert", "cape", "sea"):
        for name, lon, lat in BY_HAND[kind]:
            if not any(row["name"] == name for row in rows):
                rows.append({"name": name, "kind": kind, "lon": lon, "lat": lat, "level": BIG_WATERS.get(name, HAND_LEVELS[kind]), "by": "hand"})
    return rows


def lakes(work: str) -> list[dict]:
    rows = {}
    for layer in ("ne_10m_lakes", "ne_10m_lakes_australia"):
        for record, shape in records(fetched(work, "names", layer)):
            lon, lat = middle(shape)
            if record["name"] and on_map(lon, lat) and record["name"] not in rows:
                rows[record["name"]] = {"name": record["name"], "kind": "lake", "lon": round(lon, 3), "lat": round(lat, 3), "level": level_of_rank(record["scalerank"] + 1)}
    return list(rows.values())


def thinned(line: np.ndarray, true: float) -> np.ndarray:
    """A line with the points it does not need left out (Douglas and Peucker)."""
    keep = np.zeros(len(line), bool)
    keep[[0, -1]] = True
    spans = [(0, len(line) - 1)]
    while spans:
        a, b = spans.pop()
        if b - a < 2:
            continue
        along = line[b] - line[a]
        from_a = line[a + 1:b] - line[a]
        off = np.abs(along[0] * from_a[:, 1] - along[1] * from_a[:, 0]) / max(float(np.hypot(*along)), 1e-12)
        worst = int(np.argmax(off))
        if off[worst] > true:
            keep[a + 1 + worst] = True
            spans += [(a, a + 1 + worst), (a + 1 + worst, b)]
    return line[keep]


def km_long(line: np.ndarray) -> float:
    steps = np.diff(line, axis=0) * (np.cos(np.radians(line[:-1, 1]))[:, None] * (1.0, 0.0) + (0.0, 1.0))
    return float(np.hypot(steps[:, 0], steps[:, 1]).sum() * 111.19)


def rivers(work: str) -> tuple[list[dict], list[list]]:
    """The rivers' names, each at the middle of its longest reach, and their lines."""
    reaches = []   # name, line
    for layer in RIVER_FILES:
        for record, shape in records(fetched(work, "rivers", layer)):
            points = np.asarray(shape.points, np.float64)
            parts = list(shape.parts) + [len(points)]
            for a, b in zip(parts[:-1], parts[1:]):
                line = points[a:b]
                if len(line) > 1 and on_map(*line[len(line) // 2]):
                    reaches.append((record["name"], line))
    # reaches of one name that lie near each other are one river (there are two Fitzroys and three Mitchells)
    group = list(range(len(reaches)))

    def root(n):
        while group[n] != n:
            group[n] = group[group[n]]
            n = group[n]
        return n

    boxes = [(line.min(axis=0) - 0.3, line.max(axis=0) + 0.3) for _, line in reaches]
    for a in range(len(reaches)):
        for b in range(a):
            if reaches[a][0] and reaches[a][0] == reaches[b][0] and (boxes[a][0] <= boxes[b][1]).all() and (boxes[b][0] <= boxes[a][1]).all():
                group[root(a)] = root(b)
    together = {}
    for n, reach in enumerate(reaches):
        together.setdefault(root(n) if reach[0] else -1 - n, []).append(reach)
    names, lines = [], []
    for river in together.values():
        name = river[0][0]
        long = sum(km_long(line) for _, line in river)
        level = next(level for least, level in RIVER_LEVELS if long >= least)
        for _, line in river:
            lines.append([level, [round(float(v), 3) for v in thinned(line, RIVER_TRUE).ravel()]])
        if not name:
            continue
        if name == "Great Anabranch of Darling":
            name = "Great Darling Anabranch"
        elif not name.endswith(("River", "Canal")):
            name += " Creek" if name in CREEKS else " River"
        ordered = sorted((line for _, line in river), key=km_long, reverse=True)
        marks = []
        for n, line in enumerate(ordered[:3]):
            at = line[len(line) // 2]
            if n and (km_long(line) < 150.0 or any(np.hypot(*(at - mark)) < 2.5 for mark in marks)):
                continue
            marks.append(at)
            names.append({"name": name, "kind": "river", "lon": round(float(at[0]), 3), "lat": round(float(at[1]), 3), "level": level + (1.5 if n else 0.0)})
    return names, lines


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--work", required=True)
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    river_names, river_lines = rivers(args.work)
    rows = towns(args.work) + peaks(args.work, args.out) + regions(args.work) + lakes(args.work) + river_names
    kinds = sorted({row["kind"] for row in rows})
    listing = {
        "format": 1,
        "about": "The names the map can show, built by rebuild/mapmaker/names.py; do not edit by hand. names: [name, kind (a place "
                 "in `kinds`), longitude, latitude, level, metres above the sea (peaks; else 0), 1 if it was put in by hand "
                 "from general knowledge and is good only to a few kilometres]. A name's level is how far the map must be "
                 "zoomed in before it shows: 1 is the whole map in view, 2 twice as close. rivers: [level, [longitude, "
                 "latitude, longitude, latitude ...]] for each reach of a river.",
        "credit": CREDIT,
        "kinds": kinds,
        "names": [[row["name"], kinds.index(row["kind"]), row["lon"], row["lat"], row["level"], row.get("m", 0), int(row.get("by") == "hand")] for row in rows],
        "rivers": river_lines,
    }
    path = os.path.join(args.out, "australia_names.json")
    with open(path, "w", encoding="utf-8") as out:
        json.dump(listing, out, ensure_ascii=False, separators=(",", ":"))
        out.write("\n")
    count = {kind: sum(row["kind"] == kind for row in rows) for kind in kinds}
    print(f"{len(rows)} names ({', '.join(f'{n} {kind}' for kind, n in count.items())}), {len(river_lines)} reaches of river, "
          f"{sum(len(line[1]) for line in river_lines) // 2} points, {os.path.getsize(path) / 1e3:.0f} kB")


if __name__ == "__main__":
    main()
