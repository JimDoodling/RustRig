"""The names the map can show (the GPS layer): towns, mountains and landmarks, rivers and lakes, deserts and
other country, capes, islands and seas. Every name has its kind, its place and the zoom it first shows at;
the river lines go with them.

Where the names come from:
  Natural Earth 10m (public domain): populated places, rivers, lakes, geographic regions, elevation points,
    marine areas.
  GeoNames (CC BY 4.0), by way of the cities.json list (github.com/lutangar/cities.json): towns of over
    a thousand people. It gives no head counts, so after Natural Earth's places the towns are shown in
    the order that fills the map most evenly: the most out-of-the-way first. A pack may say which towns of
    either list it leaves out (TOWNS_LEFT_OUT) and which it shows first (TOWNS_FIRST, best known first).
  The pack's BY_HAND: places too small for either list, and peaks, ranges, country and waters that
    Natural Earth leaves out, put in from general knowledge. Their places are good to a few kilometres
    and their heights are the commonly given ones; they are marked "hand" so they can be checked."""
import json
import os
import urllib.request
import zipfile

import numpy as np
import shapefile

import places
from grid import Grid

NATURAL_EARTH = "https://naturalearth.s3.amazonaws.com/10m_physical/{name}.zip"
TOWNS = "https://raw.githubusercontent.com/lutangar/cities.json/master/cities.json"
CREDIT = "More place names: GeoNames, CC BY 4.0."

# A name's `level` is how far the map must be zoomed in before it shows: 1 is the whole map in view, 2 is
# twice as close. Within a kind, names are given levels so that those showing at any zoom keep about
# SPACING screen pixels apart (the game still drops any that would overlap on the day).
SCREEN = (1920.0, 1080.0)
SPACING = {"town": 80.0, "peak": 150.0}
CLOSEST = 30.0
CITY = 100000        # people: from here up a town is drawn as a city
SPELT_OUT = {"Ra.": "Range", "Mts.": "Mountains", "I.": "Island", "Pen.": "Peninsula", "Pen": "Peninsula", "St.": "St"}
RIVER_SPELT_OUT = {"Fk.": "Fork", "Br.": "Branch", "Cr.": "Creek", "N.": "North", "S.": "South", "E.": "East", "W.": "West", "M.": "Middle",
                   "N.E.": "Northeast", "N.W.": "Northwest", "S.E.": "Southeast", "S.W.": "Southwest"}
REGION_KINDS = {"Island": "island", "Island group": "island", "island": "island", "Range/mtn": "range", "Pen/cape": "cape", "cape": "cape", "Coast": "cape",
                "Plateau": "country", "Plain": "country", "Geoarea": "country", "Basin": "country", "Valley": "country", "Delta": "country",
                "Tundra": "country", "Isthmus": "country", "Foothills": "country", "Desert": "desert", "Gorge": "landmark", "waterfall": "landmark",
                "Lake": "lake", "sea": "sea", "gulf": "sea", "bay": "sea", "strait": "sea", "reef": "sea", "sound": "sea", "channel": "sea",
                "lagoon": "sea", "inlet": "sea", "fjord": "sea"}
LEVEL_BY_RANK = [(2, 1.0), (3, 1.3), (4, 1.9), (5, 2.6), (6, 3.6), (8, 5.0), (10, 7.0), (99, 9.0)]
RIVER_LEVELS = [(1000.0, 1.5), (500.0, 2.4), (250.0, 3.6), (120.0, 5.5), (0.0, 8.0)]   # km long: level
RIVER_TRUE = 0.004   # degrees a river line may be off after it is thinned: under one map pixel

HAND_LEVELS = {"landmark": 3.0, "range": 2.6, "country": 2.2, "desert": 2.2, "cape": 3.0, "island": 3.0, "sea": 1.6}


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
    """(fields with lower-case names, shape) of each thing in a layer that has a shape."""
    reader = shapefile.Reader(path, encoding="utf-8")
    names = [field[0].lower() for field in reader.fields[1:]]
    for entry in reader.iterShapeRecords():
        if entry.shape.points:  # a few rows of some tables have no shape
            yield dict(zip(names, entry.record)), entry.shape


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


def spaced(grid: Grid, rows: list[dict], spacing: float) -> None:
    """Give each row, taken in the order given, the level at which it is `spacing` screen pixels clear of
    every row before it."""
    whole_map = round(min(SCREEN[0] / grid.width, SCREEN[1] / grid.height), 3)  # screen pixels to a map pixel with the whole map in view
    across = grid.east - grid.west
    at = np.array([[(row["lon"] - grid.west) / across, (grid.north - row["lat"]) / across] for row in rows]) * grid.width * whole_map
    for n, row in enumerate(rows):
        clear = float(np.sqrt(((at[:n] - at[n]) ** 2).sum(axis=1)).min()) if n else 1e9
        row["level"] = round(min(max(spacing / max(clear, 1e-6), 1.0), CLOSEST), 2)


def towns(grid: Grid, pack, work: str) -> list[dict]:
    left_out = getattr(pack, "TOWNS_LEFT_OUT", ())  # names of either list that a pack does not show as towns
    rows = []
    for row in places.rows(grid, work, pack.COUNTRIES):
        place = places.listed(row)
        if place["name"] in left_out:
            continue
        kind = "capital" if row["featurecla"] in pack.CAPITALS else "city" if place["people"] >= CITY else "town"
        rows.append({"name": pack.RENAMED.get(place["name"], place["name"]), "kind": kind, "lon": place["lon"], "lat": place["lat"]})
    known = len(rows)
    path = os.path.join(work, "names", "towns.json")
    if not os.path.exists(path):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        urllib.request.urlretrieve(TOWNS, path)
    with open(path, encoding="utf-8") as file:
        more = [(pack.RENAMED.get(town["name"], town["name"]), float(town["lng"]), float(town["lat"]), "") for town in json.load(file)
                if town["country"] in pack.COUNTRIES and town["name"] not in left_out]
    more += [(name, lon, lat, "hand") for name, lon, lat in pack.BY_HAND["town"]]
    where = np.array([[row["lon"], row["lat"]] for row in rows] + [(lon, lat) for _, lon, lat, _ in more])
    side_by_side = getattr(pack, "TOWNS_SIDE_BY_SIDE", ())  # hand towns that stand next door to others and are kept all the same
    # (Antarctica's stations: Frei, Bellingshausen and Escudero are a few hundred metres apart)
    for name, lon, lat, by in more:
        if not grid.holds(lon, lat):
            continue
        apart = np.abs(where[:len(rows)] - (lon, lat)).max(axis=1)
        if ((apart < 0.02).any() and name not in side_by_side) or any(rows[n]["name"] == name for n in np.flatnonzero(apart < 0.4)):
            continue
        where[len(rows)] = (lon, lat)
        rows.append({"name": name, "kind": "town", "lon": round(lon, 4), "lat": round(lat, 4), **({"by": by} if by else {})})
    where = where[:len(rows)]
    ranked = list(getattr(pack, "TOWNS_FIRST", ()))  # towns a pack ranks by hand, best known first: they follow Natural Earth's
    if ranked:
        order = sorted(range(known, len(rows)), key=lambda n: ranked.index(rows[n]["name"]) if rows[n]["name"] in ranked else len(ranked))
        rows[known:], where[known:] = [rows[n] for n in order], where[order]
        known += sum(row["name"] in ranked for row in rows[known:])
    # Natural Earth's places come biggest first; the rest in the order that fills the map most evenly
    rest = list(range(known, len(rows)))
    flat = where * (np.cos(np.radians((grid.north + grid.south) * 0.5)), 1.0)
    clear = np.sqrt(((flat[rest][:, None, :] - flat[None, :known, :]) ** 2).sum(axis=2)).min(axis=1)
    order = list(range(known))
    for _ in rest:
        pick = int(np.argmax(clear))
        order.append(rest[pick])
        clear = np.minimum(clear, np.sqrt(((flat[rest] - flat[rest[pick]]) ** 2).sum(axis=1)))
        clear[pick] = -1.0
    rows = [rows[n] for n in order]
    spaced(grid, rows, SPACING["town"])
    return rows


def peaks(grid: Grid, pack, work: str, metres: np.ndarray) -> list[dict]:
    """`metres` is the height map as the game has it."""
    rows = []
    for record, shape in records(fetched(work, "names", "ne_10m_geography_regions_elevation_points")):
        lon, lat = shape.points[0]
        if grid.holds(lon, lat) and record["name"] and record["name"] not in pack.NAMES_LEFT_OUT and record["featurecla"] == "mountain":
            rows.append({"name": said(record["name"]), "kind": "peak", "lon": round(lon, 4), "lat": round(lat, 4), "m": int(record["elevation"]), "rank": record["scalerank"]})
    rows.sort(key=lambda row: (row.pop("rank"), -row["m"]))
    for name, lon, lat, m in sorted(pack.BY_HAND["peak"], key=lambda peak: -peak[3]):
        if not any(row["name"] == name for row in rows):
            rows.append({"name": name, "kind": "peak", "lon": lon, "lat": lat, "m": m, "by": "hand"})
    # each to the highest ground the height map has within about 5 km, so its name stands on its top
    high, wide = metres.shape
    for row in rows:
        j = int((grid.north - row["lat"]) / (grid.north - grid.south) * high)
        i = int((row["lon"] - grid.west) / (grid.east - grid.west) * wide)
        patch = metres[max(j - 10, 0):j + 11, max(i - 10, 0):i + 11]
        dj, di = np.unravel_index(int(np.argmax(patch)), patch.shape)
        row["lat"] = round(grid.north - (max(j - 10, 0) + dj + 0.5) / high * (grid.north - grid.south), 4)
        row["lon"] = round(grid.west + (max(i - 10, 0) + di + 0.5) / wide * (grid.east - grid.west), 4)
    spaced(grid, rows, SPACING["peak"])
    return rows


def regions(grid: Grid, pack, work: str) -> list[dict]:
    rows = []
    for layer in ("ne_10m_geography_regions_polys", "ne_10m_geography_regions_points", "ne_10m_geography_marine_polys"):
        for record, shape in records(fetched(work, "names", layer)):
            name = record["name"]
            kind = REGION_KINDS.get(record["featurecla"])
            if not name or name in pack.NAMES_LEFT_OUT or kind is None:
                continue
            lon, lat = shape.points[0] if len(shape.points) == 1 else middle(shape)
            if not grid.holds(lon, lat):
                continue
            name = said(name)
            rows.append({"name": pack.RENAMED.get(name, name), "kind": pack.OTHER_KIND.get(name, kind), "lon": round(lon, 3), "lat": round(lat, 3), "level": level_of_rank(record["scalerank"])})
    for kind in HAND_LEVELS:
        for name, lon, lat in pack.BY_HAND.get(kind, ()):
            if not any(row["name"] == name for row in rows):
                rows.append({"name": name, "kind": kind, "lon": lon, "lat": lat, "level": pack.BIG_WATERS.get(name, HAND_LEVELS[kind]), "by": "hand"})
    return rows


def lakes(grid: Grid, pack, work: str) -> list[dict]:
    rows = {}
    for layer in pack.LAKE_FILES:
        for record, shape in records(fetched(work, "names", layer)):
            lon, lat = middle(shape)
            if record["name"] and grid.holds(lon, lat) and record["name"] not in rows:
                rows[record["name"]] = {"name": pack.RENAMED.get(record["name"], record["name"]), "kind": "lake", "lon": round(lon, 3), "lat": round(lat, 3), "level": level_of_rank(record["scalerank"] + 1)}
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


def rivers(grid: Grid, pack, work: str) -> tuple[list[dict], list[list]]:
    """The rivers' names, each at the middle of its longest reach, and their lines."""
    reaches = []   # name, line
    for layer in pack.RIVER_FILES:
        for record, shape in records(fetched(work, "rivers", layer)):
            points = np.asarray(shape.points, np.float64)
            parts = list(shape.parts) + [len(points)]
            for a, b in zip(parts[:-1], parts[1:]):
                line = points[a:b]
                if len(line) > 1 and grid.holds(*line[len(line) // 2]):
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
        if name in pack.RENAMED:
            name = pack.RENAMED[name]
        else:
            name = " ".join(RIVER_SPELT_OUT.get(word, word) for word in name.split())
            if not name.endswith(("River", "Canal", "Creek")) and not name.startswith(("Rio ", "Río ")):
                name += " Creek" if name in pack.CREEKS else " River"
        ordered = sorted((line for _, line in river), key=km_long, reverse=True)
        marks = []
        for n, line in enumerate(ordered[:3]):
            at = line[len(line) // 2]
            if n and (km_long(line) < 150.0 or any(np.hypot(*(at - mark)) < 2.5 for mark in marks)):
                continue
            marks.append(at)
            names.append({"name": name, "kind": "river", "lon": round(float(at[0]), 3), "lat": round(float(at[1]), 3), "level": level + (1.5 if n else 0.0)})
    return names, lines


def build(grid: Grid, pack, work: str, metres: np.ndarray) -> dict:
    """Everything the names file holds. `metres` is the height map as the game has it."""
    river_names, river_lines = rivers(grid, pack, work)
    rows = towns(grid, pack, work) + peaks(grid, pack, work, metres) + regions(grid, pack, work) + lakes(grid, pack, work) + river_names
    kinds = sorted({row["kind"] for row in rows})
    count = {kind: sum(row["kind"] == kind for row in rows) for kind in kinds}
    print(f"{len(rows)} names ({', '.join(f'{n} {kind}' for kind, n in count.items())}), {len(river_lines)} reaches of river, "
          f"{sum(len(line[1]) for line in river_lines) // 2} points")
    return {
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
