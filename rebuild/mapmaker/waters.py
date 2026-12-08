"""The water map: how high the water stands along every river the map draws, so that each one runs downhill
from its source to its mouth and meets the rivers it joins at their level.

A height map's pixels are far wider than a river, so the heights along a river's line are those of its valley
sides as much as its bed, and go up and down. A river does not. Each reach is followed from its higher end to
its lower; its water is never higher than it was upstream (it cuts through what stands in its way), and where
two reaches meet, the water of both stands at the lower of the two. The game lays the river at this level and
cuts the land beside it down to its banks (Waters in the game), so the ground agrees with the water and not
the other way about: what looks right wins over what the height map says.

Run on a pack that is built already (it reads the pack's own heights, surfaces and names):
  python waters.py --map ../game/data/maps/north_america --pack north_america --work <work folder>
It first cleans the pack's own layers (clean: thin water along rivers back to land, lakes made level), then
writes waters.json beside names.json. build_maps.py runs both as its last step.
"""
import argparse
import json
import os

import numpy as np
from PIL import Image

from scipy import ndimage

import sheets
from grid import Grid

Image.MAX_IMAGE_PIXELS = None

STEP = 0.5        # the heights along a reach are read this often, in map pixels
ABOUT = 1         # a river lies in the lowest ground within this many pixels of its line: the line is good to about a pixel
BY_SEA = 3        # pixels from the sea within which a height below it is the sea floor's and not the land's
PIT_REACH = 20    # readings each way a pit in a river's bed is told by (see without_pits)
PIT_SHARE = 20    # per cent
BASIN = 3         # pixels about a pixel below the sea that say whether the land there is (a dry basin) or only a channel
LEVEL_SHARE = 30  # per cent: where a river's bed as mapped will not fall, its water is put this far up the heights it has there
THIN = 2          # a run of water that no square of 2 * THIN + 1 pixels fits in is a river's, not a lake's
BY_LINE = 4       # pixels from a river's line within which such a run is that river
LAKE_MOST = 20000 # pixels: a body of water bigger than this is left as the heights have it (the great lakes are level there)
LAKE_LEVEL = 3.0  # metres between the low and the high of the heights under a body that is level already
LAKE_DROP_MOST = 250.0   # and under one that is too far from level to be a lake at all
LAKE_RIM_SHARE = 5       # per cent: a lake stands as high as the lowest of its rim (this far up its heights: one pixel may be wrong)
LAKE_RIM_UP = 1.0        # metres its rim is brought to above it
WIDTH_ABOUT = 2   # pixels about a river's line whose heights say how closely the land holds it in
OPEN_LAND = 5.0   # metres that land stands above the river where it is open flats: the river runs WIDE,
HELD_IN = 120.0   # and where it is a valley's sides: it runs NARROW
WIDE = 1.6        # shares of the width a river's rank gives it
NARROW = 0.75
WIDTH_SMOOTH = 2  # points of the line either way the width is smoothed over
JOIN = 0.012      # degrees: an end of a reach this near a point of another meets it there
ROUNDS = 200      # at most; the levels settle in a few rounds more than the longest chain of reaches is long


def layer(folder: str, info: dict, shape: tuple) -> np.ndarray:
    """A layer of the map put back together from its sheets."""
    sheet = info["sheet"]
    whole = None
    for row in range(0, shape[0], sheet):
        for column in range(0, shape[1], sheet):
            part = np.asarray(Image.open(os.path.join(folder, info["folder"], f"{row // sheet}_{column // sheet}.sheet")))
            if whole is None:
                whole = np.zeros(shape + part.shape[2:], part.dtype)
            whole[row:row + part.shape[0], column:column + part.shape[1]] = part
    return whole


def lowest_about(metres: np.ndarray, reach: int) -> np.ndarray:
    """The lowest height within `reach` pixels of each pixel."""
    low = metres.copy()
    for way in (0, 1):
        was = low.copy()
        for by in range(1, reach + 1):
            ahead = [slice(None)] * 2
            behind = [slice(None)] * 2
            ahead[way], behind[way] = slice(by, None), slice(None, -by)
            np.minimum(low[tuple(behind)], was[tuple(ahead)], out=low[tuple(behind)])
            np.minimum(low[tuple(ahead)], was[tuple(behind)], out=low[tuple(ahead)])
    return low


def along(line: np.ndarray, grid: Grid, low: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """The valley floor along a reach, read every STEP pixels: the heights, and which reading each point of the line is."""
    columns = grid.columns_of(line[:, 0])
    rows = grid.rows_of(line[:, 1])
    counts = np.maximum(1, np.ceil(np.hypot(np.diff(columns), np.diff(rows)) / STEP).astype(int))
    at = np.concatenate([[0], np.cumsum(counts)])
    share = np.concatenate([np.arange(count) / count for count in counts] + [[0.0]])
    leg = np.concatenate([np.full(count, n) for n, count in enumerate(counts)] + [[len(counts) - 1]])
    share[-1] = 1.0
    i = np.clip(np.rint(columns[leg] + (columns[leg + 1] - columns[leg]) * share).astype(int), 0, grid.width - 1)
    j = np.clip(np.rint(rows[leg] + (rows[leg + 1] - rows[leg]) * share).astype(int), 0, grid.height - 1)
    return low[j, i].astype(np.float64), at


def write_changed(folder: str, info: dict, was: np.ndarray, now: np.ndarray) -> int:
    """Write the sheets of a layer that differ from what they were. The number written."""
    sheet = info["sheet"]
    written = 0
    for row in range(0, now.shape[0], sheet):
        for column in range(0, now.shape[1], sheet):
            part = now[row:row + sheet, column:column + sheet]
            if not np.array_equal(part, was[row:row + sheet, column:column + sheet]):
                Image.fromarray(part).save(os.path.join(folder, info["folder"], f"{row // sheet}_{column // sheet}.sheet"), **sheets.SAVE_AS[info["as"]])
                written += 1
    return written


def clean(folder: str, dry: set = frozenset()) -> None:
    """Make the map's own water agree with water's ways, in the pack's layers as they stand:

    - The surface map's water pixels are far wider than most rivers. Where a thin run of them follows a river
      that has a line (and runs all year), they are made land again, like the land next to them: the river is
      its line, at its own width, and the game lays it. The land's colour and what covers it are filled in
      there from the land nearby, so the banks are not painted water-blue and bare, and so is the picture the
      player sees (the map screen draws the river's line over it).
    - A lake stands level. Where a body of water lies over heights that slope (a reservoir filled since the
      heights were measured, a pond on a hillside), the heights under it are set to one level, the lowest of
      the land round its rim, and the rim itself is brought to just above it: the lake fills the space
      between the slopes round it instead of lying across them.

    Doing it twice changes nothing more."""
    with open(os.path.join(folder, "map.json"), encoding="utf-8") as file:
        info = json.load(file)
    with open(os.path.join(folder, "names.json"), encoding="utf-8") as file:
        reaches = [np.asarray(reach[1], np.float64).reshape(-1, 2) for reach in json.load(file)["rivers"]]
    grid = Grid(info["west"], info["east"], info["north"], info["south"], info["width"])
    values = info["surfaces"]["values"]
    sea_value, water_value = values.index("sea"), values.index("water")
    surface_was = layer(folder, info["surfaces"], grid.shape)
    surface = surface_was.copy()
    water = surface == water_value

    # 1. thin water along a running river's line goes back to land
    by_line = np.zeros(grid.shape, bool)
    for line in reaches:
        if tuple(round(float(v), 3) for v in (*line[0], *line[-1])) in dry:
            continue
        columns, rows = grid.columns_of(line[:, 0]), grid.rows_of(line[:, 1])
        counts = np.maximum(1, np.ceil(np.hypot(np.diff(columns), np.diff(rows)) / STEP).astype(int))
        for n, count in enumerate(counts):
            share = np.arange(count + 1) / count
            i = np.rint(columns[n] + (columns[n + 1] - columns[n]) * share).astype(int)
            j = np.rint(rows[n] + (rows[n + 1] - rows[n]) * share).astype(int)
            inside = (i >= 0) & (i < grid.width) & (j >= 0) & (j < grid.height)
            by_line[j[inside], i[inside]] = True
    by_line = ndimage.binary_dilation(by_line, structure=np.ones((3, 3), bool), iterations=BY_LINE)
    wide = ndimage.binary_opening(water, structure=np.ones((2 * THIN + 1, 2 * THIN + 1), bool))
    to_land = water & ~wide & by_line
    land = (surface != sea_value) & ~water
    nearest = ndimage.distance_transform_edt(~land, return_distances=False, return_indices=True)
    surface[to_land] = surface[nearest[0][to_land], nearest[1][to_land]]
    del nearest, by_line, wide
    print(f"{int(to_land.sum())} of {int(water.sum())} water pixels lay in thin runs along rivers that have lines: land again")
    written = write_changed(folder, info["surfaces"], surface_was, surface)
    print(f"surfaces: {written} sheets written")

    # the picture the player sees: those pixels are painted as the land by them, not left water-blue
    picture_path = os.path.join(folder, info.get("picture", "picture.jpg"))
    if to_land.any() and os.path.exists(picture_path):
        Image.MAX_IMAGE_PIXELS = None
        seen = np.array(Image.open(picture_path).convert("RGB"))
        if seen.shape[:2] == grid.shape:
            wet_was = water | (surface_was == sea_value)
            # the picture's water runs a little into the pixels next to it
            paint = ndimage.binary_dilation(to_land, structure=np.ones((3, 3), bool)) & (surface != water_value) & (surface != sea_value)
            source = ~ndimage.binary_dilation(wet_was, structure=np.ones((3, 3), bool)) & ~paint
            nearest = ndimage.distance_transform_edt(~source, return_distances=False, return_indices=True)
            seen[paint] = seen[nearest[0][paint], nearest[1][paint]]
            del nearest, source, wet_was
            Image.fromarray(seen).save(picture_path, quality=88, subsampling=0)
            print(f"picture: {int(paint.sum())} pixels painted as land")
        del seen

    # the land's colour and cover there, from the nearest land that had no water by it
    land_info = info["land"]
    shape = (land_info["height"], land_info["width"])
    by = grid.width // land_info["width"]
    whole = (shape[0] * by, shape[1] * by)

    def coarse(mask: np.ndarray) -> np.ndarray:   # any of a land pixel's surface pixels
        return mask[:whole[0], :whole[1]].reshape(shape[0], by, shape[1], by).any(axis=(1, 3))

    fill = ndimage.binary_dilation(coarse(to_land), structure=np.ones((3, 3), bool))
    wet_by = ndimage.binary_dilation(coarse(water | (surface_was == sea_value)), structure=np.ones((3, 3), bool))
    nearest = ndimage.distance_transform_edt(wet_by, return_distances=False, return_indices=True)
    layers = [("land", land_info)]
    country = info.get("country", {})
    for key in ("cover", "cover2", "cover3"):
        if key in country:
            layers.append((key, {"folder": country[key], "as": country["covers_as"], "sheet": country["sheet"]}))
    for name, layer_info in layers:
        was = layer(folder, layer_info, shape)
        now = was.copy()
        now[fill] = was[nearest[0][fill], nearest[1][fill]]
        print(f"{name}: {write_changed(folder, layer_info, was, now)} sheets written")
    del nearest

    # 2. a lake stands level
    water = surface == water_value
    coded_was = layer(folder, info["heights"], grid.shape)
    step, offset = info["heights"]["metres_per_step"], info["heights"]["offset_m"]
    wide_coded = coded_was.astype(np.uint32)
    metres = ((wide_coded[..., 0] * 65536 + wide_coded[..., 1] * 256 + wide_coded[..., 2]) * step + offset).astype(np.float32)
    del wide_coded
    bodies, count = ndimage.label(water, structure=np.ones((3, 3), bool))
    # for a land pixel: the body it lies by, and where two bodies lie by it, the one numbered highest and the one lowest
    rim_of = ndimage.maximum_filter(bodies, size=3)
    rim_of[water | (surface == sea_value)] = 0
    rim_too = ndimage.minimum_filter(np.where(bodies > 0, bodies, count + 1), size=3)
    rim_too[(rim_too > count) | (rim_too == rim_of) | water | (surface == sea_value)] = 0
    by_sea = ndimage.maximum_filter(np.where(surface == sea_value, bodies.max() + 1, 0).astype(bodies.dtype), size=3)
    tidal = np.unique(bodies[(by_sea > 0) & water])   # bodies that touch the sea stand at the sea's level already
    # each body's pixels and its rim's, found by sorting only the pixels that are water or rim
    def by_body(numbers: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
        at = np.flatnonzero(numbers)
        at = at[np.argsort(numbers.ravel()[at], kind="stable")]
        return at, np.searchsorted(numbers.ravel()[at], np.arange(1, count + 2))

    order, starts = by_body(bodies)
    rim_order, rim_starts = by_body(rim_of)
    too_order, too_starts = by_body(rim_too)
    del rim_of, rim_too, by_sea
    rim_level = np.full(metres.size, -np.inf, np.float32)   # the highest of the levelled lakes each rim pixel lies by
    flat = metres.ravel()
    levelled = 0
    pixels = 0
    touched_list = []
    levels_found = []   # set once every lake's level is known: a lake's rim is read as the heights had it
    is_tidal = np.zeros(count + 2, bool)
    is_tidal[tidal] = True
    for body in range(1, count + 1):
        inside = order[starts[body - 1]:starts[body]]
        rim = np.concatenate([rim_order[rim_starts[body - 1]:rim_starts[body]], too_order[too_starts[body - 1]:too_starts[body]]])
        if is_tidal[body] or len(inside) > LAKE_MOST or len(rim) == 0:
            continue
        under = flat[inside]
        low, high = np.percentile(under, (5, 95))
        if high - low <= LAKE_LEVEL or high - low > LAKE_DROP_MOST:
            continue   # level already; or so far from level that it is no lake (a river with no line: left as it is)
        level = float(np.percentile(flat[rim], LAKE_RIM_SHARE))
        levels_found.append((inside, level))
        rim_level[rim] = np.maximum(rim_level[rim], level)
        touched_list += [inside, rim]
        levelled += 1
        pixels += len(inside)
    for inside, level in levels_found:
        flat[inside] = level
    by_lake = np.isfinite(rim_level)
    flat[by_lake] = rim_level[by_lake] + LAKE_RIM_UP   # between two lakes the land stands above the higher
    print(f"{levelled} of {count} bodies of water lay over sloping heights: levelled ({pixels} pixels)")
    touched_at = np.concatenate(touched_list) if touched_list else np.zeros(0, np.int64)
    coded = np.clip(np.rint((metres.astype(np.float64) - offset) / step), 0, 2 ** 24 - 1).astype(np.uint32)
    recoded = np.dstack([(coded >> 16) & 255, (coded >> 8) & 255, coded & 255]).astype(np.uint8)
    touched = np.zeros(grid.shape, bool)
    touched.ravel()[touched_at] = True
    recoded[~touched] = coded_was[~touched]   # a pixel that was not touched keeps its bytes exactly
    print(f"heights: {write_changed(folder, info['heights'], coded_was, recoded)} sheets written")


def without_pits(floor: np.ndarray) -> np.ndarray:
    """The valley floor along a reach with its pits filled. A river's bed is never lower than it is further down,
    so a reading well under those about it is not the river: it is a hole in the height map, or the bottom of a
    deep lake or of a dredged channel. Each reading is raised to the height that a fifth of the readings within
    PIT_REACH of it lie under."""
    padded = np.pad(floor, PIT_REACH, constant_values=np.nan)
    about = np.lib.stride_tricks.sliding_window_view(padded, 2 * PIT_REACH + 1)
    return np.maximum(floor, np.nanpercentile(about, PIT_SHARE, axis=1))


def falling(floor: np.ndarray) -> np.ndarray:
    """The heights along a reach, listed going downstream, made never to rise. Where they do rise, neither the
    low ground before the rise nor the high ground after it is taken at its word (a hole in the map, the bottom
    of a lake; a valley's side, a dam): the stretch that will not fall is levelled at the height a LEVEL_SHARE
    of its readings lie under, and so again with its neighbours until the whole reach falls."""
    blocks = []   # [the readings in it, its level]
    for value in floor:
        blocks.append([[value], value])
        while len(blocks) > 1 and blocks[-2][1] < blocks[-1][1]:
            last = blocks.pop()
            blocks[-1][0].extend(last[0])
            blocks[-1][1] = float(np.percentile(blocks[-1][0], LEVEL_SHARE))
    return np.concatenate([np.full(len(readings), level) for readings, level in blocks])


def dry_reaches(work: str, pack) -> set:
    """The reaches Natural Earth maps as rivers that run only now and then, each told by its two ends (as names.json
    writes them: to three places). They are dry beds most of the year: the game lays no water in them."""
    import names
    dry = set()
    for layer_name in pack.RIVER_FILES:
        for record, shape in names.records(names.fetched(work, "rivers", layer_name)):
            if "Intermittent" not in record["featurecla"]:
                continue
            points = np.asarray(shape.points, np.float64)
            parts = list(shape.parts) + [len(points)]
            for a, b in zip(parts[:-1], parts[1:]):
                if b - a > 1:
                    dry.add(tuple(round(float(v), 3) for v in (*points[a], *points[b - 1])))
    return dry


def build(folder: str, dry: set = frozenset()) -> dict:
    with open(os.path.join(folder, "map.json"), encoding="utf-8") as file:
        info = json.load(file)
    with open(os.path.join(folder, "names.json"), encoding="utf-8") as file:
        reaches = [np.asarray(reach[1], np.float64).reshape(-1, 2) for reach in json.load(file)["rivers"]]
    grid = Grid(info["west"], info["east"], info["north"], info["south"], info["width"])
    coded = layer(folder, info["heights"], grid.shape).astype(np.uint32)
    metres = ((coded[..., 0] * 65536 + coded[..., 1] * 256 + coded[..., 2]) * info["heights"]["metres_per_step"] + info["heights"]["offset_m"]).astype(np.float32)
    del coded
    # Tidal water and the land right by the sea have the sea floor's depths in them here and there: no river runs
    # below the sea there. (Dry basins that do lie below it, well inland, are left as they are.)
    surface = layer(folder, info["surfaces"], grid.shape)
    sea = surface == info["surfaces"]["values"].index("sea")
    by_sea = ~lowest_about(~sea, BY_SEA)   # within that many pixels of the sea
    wet = sea | (surface == info["surfaces"]["values"].index("water")) | by_sea
    metres[wet] = np.maximum(metres[wet], 0.0)
    del surface, sea, by_sea, wet
    # A river's own channel can be mapped below the sea too, far inland (the lower Mississippi is dredged that deep).
    # Ground below the sea is believed only where the land about it is: a pixel takes the middle height of the
    # pixels within BASIN of it if that is higher, and the sea's level if that is higher still.
    rows, columns = np.nonzero(metres < 0.0)
    if len(rows):
        reach = np.arange(-BASIN, BASIN + 1)
        about = metres[np.clip(rows[:, None, None] + reach[None, :, None], 0, grid.height - 1), np.clip(columns[:, None, None] + reach[None, None, :], 0, grid.width - 1)]
        metres[rows, columns] = np.maximum(metres[rows, columns], np.minimum(np.median(about.reshape(len(rows), -1), axis=1), 0.0))
    low = lowest_about(metres, ABOUT)
    around = ndimage.uniform_filter(metres, size=2 * WIDTH_ABOUT + 1)   # the land about each pixel, valley sides and all
    del metres

    floors, marks, down = [], [], []
    for line in reaches:
        floor, at = along(line, grid, low)
        floor = without_pits(floor)
        third = max(1, len(floor) // 3)
        falls = floor[:third].mean() >= floor[-third:].mean()   # as its points are listed, or the other way
        floors.append(floor)
        marks.append(at)
        down.append(bool(falls))
    # the water at each point of each line: to begin with, the valley floor there made to fall all the way
    levels = []
    for floor, at, falls in zip(floors, marks, down):
        run = falling(floor if falls else floor[::-1])
        levels.append((run if falls else run[::-1])[at])

    # where an end of a reach meets a point of another reach, the two are one water
    cells = {}
    for r, line in enumerate(reaches):
        for k, (lon, lat) in enumerate(line):
            cells.setdefault((int(np.floor(lon / JOIN)), int(np.floor(lat / JOIN))), []).append((r, k))
    joins = []
    for r, line in enumerate(reaches):
        for end in (0, len(line) - 1):
            lon, lat = line[end]
            narrowing = np.cos(np.radians(lat))
            best, best_away = None, JOIN
            for di in (-1, 0, 1):
                for dj in (-1, 0, 1):
                    for s, k in cells.get((int(np.floor(lon / JOIN)) + di, int(np.floor(lat / JOIN)) + dj), ()):
                        if s == r:
                            continue
                        away = np.hypot((reaches[s][k, 0] - lon) * narrowing, reaches[s][k, 1] - lat)
                        if away < best_away:
                            best, best_away = (s, k), away
            if best is not None:
                joins.append((r, end, best[0], best[1]))
    # Water goes one way. A reach's mouth and the water it runs into stand at the lower of the two, and from there
    # down both rivers are no higher; a reach that leaves another starts no higher than the water it leaves.
    rounds = 0
    changed = True
    while changed and rounds < ROUNDS:
        changed = False
        rounds += 1
        for r, end, s, k in joins:
            mouth = (end != 0) == down[r]
            lower = min(levels[r][end], levels[s][k])
            if levels[r][end] > lower + 1e-6:
                levels[r][end] = lower
                changed = True
            if mouth and levels[s][k] > lower + 1e-6:
                levels[s][k] = lower
                changed = True
        if changed:
            for r, falls in enumerate(down):
                levels[r] = np.minimum.accumulate(levels[r]) if falls else np.minimum.accumulate(levels[r][::-1])[::-1]

    # How wide each river runs is for the land to say: between high valley sides it is held narrow, on open
    # flats it spreads. A share of the width its rank gives it, at each point of its line, smoothed along it.
    widths = []
    for line, level in zip(reaches, levels):
        i = np.clip(np.rint(grid.columns_of(line[:, 0])).astype(int), 0, grid.width - 1)
        j = np.clip(np.rint(grid.rows_of(line[:, 1])).astype(int), 0, grid.height - 1)
        held = np.clip((around[j, i] - level - OPEN_LAND) / (HELD_IN - OPEN_LAND), 0.0, 1.0)
        held = held * held * (3.0 - 2.0 * held)
        share = WIDE + (NARROW - WIDE) * held
        padded = np.pad(share, WIDTH_SMOOTH, mode="edge")
        widths.append(np.convolve(padded, np.full(2 * WIDTH_SMOOTH + 1, 1.0 / (2 * WIDTH_SMOOTH + 1)), mode="valid"))

    cut = np.concatenate([floor[at] - level for floor, at, level in zip(floors, marks, levels)]) if reaches else np.zeros(1)
    print(f"{len(reaches)} reaches, {len(joins)} places where one meets another, settled in {rounds} rounds; the water lies "
          f"{np.median(cut):.1f} m under the valley floor at the middle point, {np.percentile(cut, 90):.0f} m at one in ten, {cut.max():.0f} m at the most")
    return {
        "format": 1,
        "about": "The water map, built by rebuild/mapmaker/waters.py; do not edit by hand. levels: for each reach of a river "
                 "in names.json, in the same order, the height its water stands at (metres above the sea) at each point of "
                 "its line. Along a reach the water never rises going downstream, and reaches that meet stand level where "
                 "they meet. widths: how wide the river runs at each point, as a share of the width its rank gives it: "
                 "narrow where the land stands high about it, wide on open flats. down: 1 if the reach's points are listed going downstream, 0 if upstream. dry: 1 if it runs "
                 "only now and then (a dry bed most of the year, with no water laid in it).",
        "levels": [[round(float(v), 1) for v in level] for level in levels],
        "widths": [[round(float(v), 2) for v in width] for width in widths],
        "down": [int(falls) for falls in down],
        "dry": [int(tuple(round(float(v), 3) for v in (*line[0], *line[-1])) in dry) for line in reaches],
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--map", required=True, help="the pack's folder, with its map.json")
    parser.add_argument("--pack", help="the pack's name (packs/<name>.py), to tell the rivers that run only now and then")
    parser.add_argument("--work", help="with --pack: the folder Natural Earth's layers are kept in (fetched if not there)")
    args = parser.parse_args()
    dry = frozenset()
    if args.pack and args.work:
        import importlib
        dry = dry_reaches(args.work, importlib.import_module(f"packs.{args.pack}"))
    clean(args.map, dry)
    with open(os.path.join(args.map, "waters.json"), "w", encoding="utf-8") as out:
        json.dump(build(args.map, dry), out, separators=(",", ":"))
        out.write("\n")


if __name__ == "__main__":
    main()
