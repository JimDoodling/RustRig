"""The flood map: the water every place drains to, how high it normally stands and how far it rises in a flood,
so that a flood can be told from the land and not from a water map.

Water runs downhill from every pixel to its lowest neighbour (country.py's drains: hollows filled level first).
Followed down, each pixel comes to water: one of the rivers the map draws (at the level waters.json gives it), a
lake, a creek line worked out from the heights, the floor of an inland basin, or the sea. In a flood each of those
rises: a great river by many metres, a creek by one or two, a lake by less than the river that feeds it, the sea
not at all. The water then stands level at its new height over all the ground that drains to it and lies lower:
between high valley sides a river in flood stays narrow, on open flats it spreads for kilometres, a side valley
is backed up by the river it joins, and low ground behind a bank fills. And where the land beside it lies lower
than the flood, whatever it drains to, the water runs out over it, falling a little as it goes, until higher
ground holds it: new sheets of water, ponds and channels on land that had none.

Of all the waters below a pixel, the one that reaches highest in the worst flood governs it. Three numbers a
pixel, on the land map's grid:
  base    how high that water normally stands, in metres above the sea
  rise    how far it rises in the worst flood (0: the place drains straight to the sea or off the map, and never floods)
  starts  the strength of flood from which the water reaches the place at all: it has first to come over the lip
          of a hollow the place lies in, or over the land between, if it is water that ran out from elsewhere
Snow and ice (the surface ice) never floods: it is frozen the year round (a flat ice shelf is not a flood plain).
In a flood of strength w (0 to 1) that has reached it, the water about a place stands at base + w * rise, and
the place is under it if its ground is lower. The heights used here are the lowest of the map's pixels in each
of the land map's, so ground is not put under water it stands above.

Run on a pack that is built already (it reads the pack's own heights, surfaces, names and waters):
  python floods.py --map ../game/data/maps/north_america --pack north_america
It writes the pack's `flood` sheets and says so in its map.json. build_maps.py runs it as its last step.
"""
import argparse
import heapq
import importlib
import json
import os

import numba
import numpy as np
from PIL import Image
from scipy import ndimage

import country
import sheets
import waters
from grid import Grid

Image.MAX_IMAGE_PIXELS = None

SHRINK = 2            # the flood map is on the land map's grid: this many of the map's pixels to one, each way
SHEET = 1024
BASE_STEP = 0.125     # metres to a step of `base` (two bytes),
BASE_FROM = -500.0    # which starts here
RISE_STEP = 0.05      # metres to a step of `rise`
RISE_LEAST = 1.0      # metres the smallest creek rises in the worst flood,
RISE_MOST = 10.0      # and the greatest river, whose
AREA_MOST = 1.0e6     # km2 of land drain through it (the value runs with the logarithm between)
RIVER_RISE = ((1.5, 10.0), (2.4, 8.0), (3.6, 6.0), (5.5, 4.0), (8.0, 2.5))   # a mapped river's level in names.json, and its rise
LAKE_SHARE = 0.5      # a lake rises by this share of what a river gathering as much land would,
LAKE_HOLDS = 50.0     # if it is at least a fiftieth as big as the land that drains to it (a lesser one is a wide place in a river)
CREEK_UNDER = 2.0     # metres a creek worked out from the heights runs under the ground the height map has there
LINE_STEP = 0.5       # a river's line is laid on the grid this often, in pixels
SPILL_FALL = 0.25     # metres in a kilometre that flood water falls as it runs out over land that drains elsewhere
SPILL_LEAST = 0.1     # and the least depth of it that runs on. The most is about as deep as the flood stands over the water's
                      # own bed: land lower than that beside it is down a slope the water would run down, not stand on (a
                      # creek's flood does not fill the valley below it). For a creek that is its rise less CREEK_UNDER; for a
SPILL_PERCHED = 1.3   # river or a lake the map draws, this many times its rise: a great river on flat land runs a little
                      # above the land beside it, between banks of its own making


def ground(folder: str, info: dict, grid: Grid) -> tuple[np.ndarray, np.ndarray]:
    """The pack's heights in metres and its surfaces, with the sea floor's depths taken out of tidal water (as waters.build has them)."""
    coded = waters.layer(folder, info["heights"], grid.shape).astype(np.uint32)
    metres = ((coded[..., 0] * 65536 + coded[..., 1] * 256 + coded[..., 2]) * info["heights"]["metres_per_step"] + info["heights"]["offset_m"]).astype(np.float32)
    del coded
    surface = waters.layer(folder, info["surfaces"], grid.shape)
    sea = surface == info["surfaces"]["values"].index("sea")
    wet = sea | (surface == info["surfaces"]["values"].index("water")) | ~waters.lowest_about(~sea, waters.BY_SEA)
    metres[wet] = np.maximum(metres[wet], 0.0)
    return metres, surface


def rise_of(km2: np.ndarray, least_km2: float) -> np.ndarray:
    share = np.clip(np.log(np.maximum(km2, least_km2) / least_km2) / np.log(AREA_MOST / least_km2), 0.0, 1.0)
    return RISE_LEAST + (RISE_MOST - RISE_LEAST) * share


@numba.njit(cache=True)
def _govern(order, toward, reaches, base, rise, under):
    """Hand each pixel the water below it that reaches highest in the worst flood: its own, if it is water and
    reaches higher than what lies downstream. `order` has every pixel after the one it drains to."""
    for at in order:
        down = toward[at]
        if down != at and reaches[down] > reaches[at]:
            reaches[at] = reaches[down]
            base[at] = base[down]
            rise[at] = rise[down]
            under[at] = under[down]


@numba.njit(cache=True)
def _spill(metres, sea, base, rise, under, top, starts, fall, rows, columns):
    """Let the worst flood run out over lower land beside it, whatever water that land drains to. `top` is how high
    each pixel's water reaches (base + rise). Going from the highest water down, a pixel under water passes it on
    to each neighbour whose ground lies below it but no deeper under it than `under` (about as low as the water's
    own bed), a little lower for the distance
    (`fall`, metres to a pixel, by row). Such a neighbour takes the water's two numbers, its base that much lower:
    it is under the same level water as the land the water came over, if its ground is lower. And in `starts` it
    takes the strength of flood at which the water has got over everything on its way there: until then it is dry.
    Returns which pixels were reached."""
    heap = [(0.0, 0)]
    heap.pop()
    for at in range(rows * columns):
        if rise[at] > 0.0 and top[at] > metres[at] and not sea[at]:
            heap.append((-top[at], at))
    heapq.heapify(heap)
    spilled = np.zeros(rows * columns, np.bool_)
    while len(heap) > 0:
        level, at = heapq.heappop(heap)
        if -level < top[at]:
            continue   # (it has been reached by higher water since)
        row, column = at // columns, at % columns
        for down in (-1, 0, 1):
            for across in (-1, 0, 1):
                r, c = row + down, column + across
                if (down == 0 and across == 0) or r < 0 or r >= rows or c < 0 or c >= columns:
                    continue
                other = r * columns + c
                if sea[other]:
                    continue
                step = fall[row] * (1.4142 if down != 0 and across != 0 else 1.0)
                reaches = top[at] - step
                if reaches > metres[other] + SPILL_LEAST and reaches - metres[other] <= under[at] and reaches > top[other] + 1e-6:
                    top[other] = reaches
                    base[other] = base[at] - step
                    rise[other] = rise[at]
                    under[other] = under[at]
                    starts[other] = max(starts[at], (metres[other] - base[other]) / rise[other])
                    spilled[other] = True
                    heapq.heappush(heap, (-reaches, other))
    return spilled


@numba.njit(cache=True)
def _into_basins(order, toward, basin, metres, rows, columns):
    """The pixels at the edge of an inland basin's floor drain into it: to the lowest of its pixels beside them."""
    for at in order:
        if toward[at] != at:
            continue
        row, column = at // columns, at % columns
        lowest = np.inf
        for down in (-1, 0, 1):
            for across in (-1, 0, 1):
                r, c = row + down, column + across
                if r < 0 or r >= rows or c < 0 or c >= columns:
                    continue
                other = r * columns + c
                if basin[other] and metres[other] < lowest:
                    lowest = metres[other]
                    toward[at] = other


def build(folder: str, least_km2: float = country.CREEK_FROM_KM2) -> np.ndarray:
    with open(os.path.join(folder, "map.json"), encoding="utf-8") as file:
        info = json.load(file)
    with open(os.path.join(folder, "names.json"), encoding="utf-8") as file:
        rivers = json.load(file)["rivers"]
    levels = []
    if os.path.exists(os.path.join(folder, "waters.json")):
        with open(os.path.join(folder, "waters.json"), encoding="utf-8") as file:
            levels = json.load(file)["levels"]
    grid = Grid(info["west"], info["east"], info["north"], info["south"], info["width"])
    metres, surface = ground(folder, info, grid)
    names = info["surfaces"]["values"]
    sea = country.is_sea(surface, SHRINK)
    lake = country.shrink((surface == names.index("water")).astype(np.float32), SHRINK) > 0.5
    frozen = country.shrink((surface == names.index("ice")).astype(np.float32), SHRINK) > 0.5   # snow and ice: never under a flood
    whole =(metres.shape[0] // SHRINK * SHRINK, metres.shape[1] // SHRINK * SHRINK)
    metres = metres[:whole[0], :whole[1]].reshape(whole[0] // SHRINK, SHRINK, whole[1] // SHRINK, SHRINK).min(axis=(1, 3)).astype(np.float64)   # the lowest of each
    del surface
    metres[sea] = 0.0
    grid = grid.coarser(SHRINK)
    shape = metres.shape
    rows, columns = shape

    # where the water runs, and how much land drains through each pixel: to the sea, or inside an inland basin
    # (country._drain) to the lowest point of its floor
    _, _, filled = country._flood_from(metres, sea)
    inside = ~sea & (filled.reshape(shape) - metres > country.BASIN_M)
    del filled
    order, toward, lip = country._flood_from(metres, sea | inside)
    lip = lip.reshape(shape)   # the ground, and in a hollow the level of its lip
    pits = np.zeros(0, np.int64)
    if inside.any():
        basins, count = ndimage.label(inside, np.ones((3, 3), bool))
        pits = np.array([row * columns + column for row, column in ndimage.minimum_position(metres, basins, np.arange(1, count + 1))], np.int64)
        del basins
        reached = ~inside
        reached.ravel()[pits] = True
        within = np.empty(int(inside.sum()), np.int64)
        count = country._flood(metres.ravel(), reached.ravel(), toward, pits, within, lip.ravel(), rows, columns)
        _into_basins(order, toward, inside.ravel(), metres.ravel(), rows, columns)
        order = np.concatenate([within[:count], order])   # every pixel still comes after the one it drains to
        del reached, within
    ns, ew = grid.pixel_metres()
    area = np.repeat(ns * ew / 1e6, columns)
    area = country._gather(order, toward, area).reshape(shape)

    base = np.full(shape, np.inf)     # how high each water normally stands (not water: none)
    rise = np.zeros(shape)            # and how far it rises in the worst flood
    under = np.zeros(shape)           # and the deepest its flood stands over land beside it that it runs out over (_spill)
    # the floors of inland basins: each fills from its lowest point
    base.ravel()[pits] = metres.ravel()[pits]
    rise.ravel()[pits] = LAKE_SHARE * rise_of(area.ravel()[pits], least_km2)
    under.ravel()[pits] = SPILL_PERCHED * rise.ravel()[pits]
    # creeks worked out from the heights
    creek = (area >= least_km2) & ~sea
    base[creek] = lip[creek] - CREEK_UNDER
    rise[creek] = rise_of(area[creek], least_km2)
    under[creek] = rise[creek] - CREEK_UNDER
    # lakes, and rivers wide enough to be water on the map
    bodies, count = ndimage.label(lake & ~sea, np.ones((3, 3), bool))
    if count:
        index = np.arange(1, count + 1)
        gathers = ndimage.maximum(area, bodies, index)
        size = ndimage.sum(np.broadcast_to((ns * ew / 1e6)[:, None], shape), bodies, index)
        stands = ndimage.median(lip, bodies, index)
        share = np.where(size * LAKE_HOLDS >= gathers, LAKE_SHARE, 1.0)
        inside = bodies > 0
        base[inside] = np.minimum(base[inside], stands[bodies[inside] - 1])
        rise[inside] = np.maximum(rise[inside], (share * rise_of(gathers, least_km2))[bodies[inside] - 1])
        under[inside] = SPILL_PERCHED * rise[inside]
    # the rivers the map draws, at the levels the water map gives them
    by_level = np.array(RIVER_RISE)
    for n, (level, line) in enumerate(rivers):
        line = np.asarray(line, np.float64).reshape(-1, 2)
        if len(line) < 2:
            continue
        across = grid.columns_of(line[:, 0])
        down = grid.rows_of(line[:, 1])
        counts = np.maximum(1, np.ceil(np.hypot(np.diff(across), np.diff(down)) / LINE_STEP).astype(int))
        leg = np.concatenate([np.full(count, k) for k, count in enumerate(counts)] + [[len(counts) - 1]])
        part = np.concatenate([np.arange(count) / count for count in counts] + [[1.0]])
        i = np.rint(across[leg] + (across[leg + 1] - across[leg]) * part).astype(int)
        j = np.rint(down[leg] + (down[leg + 1] - down[leg]) * part).astype(int)
        on = (i >= 0) & (i < columns) & (j >= 0) & (j < rows)
        i, j, leg, part = i[on], j[on], leg[on], part[on]
        on = ~sea[j, i]
        i, j, leg, part = i[on], j[on], leg[on], part[on]
        if n < len(levels):
            stands = np.asarray(levels[n], np.float64)
            water = stands[leg] + (stands[leg + 1] - stands[leg]) * part
        else:
            water = lip[j, i] - CREEK_UNDER
        water = np.minimum(water, lip[j, i])   # (never above the ground it is laid in)
        np.minimum.at(base, (j, i), water)
        np.maximum.at(rise, (j, i), np.interp(level, by_level[:, 0], by_level[:, 1]))
        under[j, i] = SPILL_PERCHED * rise[j, i]
    base[sea] = 0.0
    rise[sea] = 0.0

    water = np.isfinite(base) & ~sea   # the pixels that are themselves water: a river's, a lake's, a creek's, a basin's floor
    reaches = np.where(np.isfinite(base), base + rise, -np.inf)
    base = np.where(np.isfinite(base), base, 0.0)
    _govern(order, toward, reaches.ravel(), base.ravel(), rise.ravel(), under.ravel())
    # The strength of flood at which each pixel's water first reaches it: when it stands as high as the pixel's
    # ground, or the lip of the hollow the pixel lies in (a hollow is dry until the flood comes over its lip, and
    # then it is under the same water as the land around it). Water rises in its own bed from the first.
    starts = np.where(np.isfinite(reaches) & (rise > 0.0), np.maximum(lip - base, 0.0) / np.maximum(rise, 1e-9), np.inf)
    starts[water & (rise > 0.0)] = 0.0
    del water
    own = starts.copy()
    # the flood runs out over lower land beside it that drains elsewhere
    fall = SPILL_FALL * np.sqrt(ns * ew) / 1000.0 * np.ones(rows)
    spilled = _spill(metres.ravel(), sea.ravel(), base.ravel(), rise.ravel(), under.ravel(), reaches.ravel(), starts.ravel(), fall, rows, columns).reshape(shape)
    del under
    starts = np.minimum(starts, own)   # (ground its own water reaches sooner is wet from then)
    del own
    print(f"the worst flood runs out over {100.0 * spilled.sum() / (~sea).sum():.1f} % of the land beyond what drains to it")
    # snow and ice (the surface ice: glaciers, ice caps, the Antarctic ice sheet and its flat shelves) is frozen the year
    # round and is never under a flood, however low and flat it lies
    never = ~np.isfinite(reaches) | sea | (rise <= 0.0) | (starts >= 1.0) | frozen
    wet = (base + rise > metres) & ~never
    half = (base + 0.5 * rise > metres) & (starts <= 0.5) & ~never
    tenth = (base + 0.1 * rise > metres) & (starts <= 0.1) & ~never
    land = ~sea
    print(f"{100.0 * wet.sum() / land.sum():.1f} % of the land is under water in the worst flood; {100.0 * half.sum() / land.sum():.1f} % in one half as bad, {100.0 * tenth.sum() / land.sum():.1f} % in one a tenth as bad; "
          f"{100.0 * (~never).sum() / land.sum():.0f} % of it can be reached by water that has risen at all")
    coded = np.clip(np.rint((np.where(never, 0.0, base) - BASE_FROM) / BASE_STEP), 0, 65535).astype(np.uint16)
    return np.dstack([coded >> 8, coded & 255, np.clip(np.ceil(np.where(never, 0.0, rise / RISE_STEP)), 0, 255),
                      255 - np.clip(np.ceil(np.where(never, 0.0, starts) * 255.0), 0, 255)]).astype(np.uint8)


def write(folder: str, flood: np.ndarray) -> None:
    sheets.write(os.path.join(folder, "flood"), flood, SHEET, "png")
    path = os.path.join(folder, "map.json")
    with open(path, encoding="utf-8") as file:
        info = json.load(file)
    told = {
        "about": "On the land map's grid, built by rebuild/mapmaker/floods.py. Each pixel has the water that floods it (a river, a "
                 "lake, a creek, a basin's floor). red * 256 + green: how high that water normally stands, in steps above "
                 "base_from_m; blue: how far it rises in the worst flood, in steps (0: the place never floods); 255 less alpha, "
                 "over 255: the strength of flood from which the water reaches the place at all. In a flood of strength w (0 to "
                 "1) that has reached it, the water about a place stands at base + w * rise, and the place is under it if its "
                 "ground is lower.",
        "folder": "flood", "as": "png", "sheet": SHEET, "width": flood.shape[1], "height": flood.shape[0],
        "base_m_per_step": BASE_STEP, "base_from_m": BASE_FROM, "rise_m_per_step": RISE_STEP,
    }
    ordered = {}
    for key, value in info.items():   # after the country map, before the credits
        if key == "flood":
            continue
        ordered[key] = value
        if key == "country":
            ordered["flood"] = told
    ordered.setdefault("flood", told)
    with open(path, "w", encoding="utf-8") as out:
        json.dump(ordered, out, indent="\t", ensure_ascii=False)
        out.write("\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--map", required=True, help="the pack's folder, with its map.json")
    parser.add_argument("--pack", help="the pack's name (packs/<name>.py), for how much land makes a creek there")
    parser.add_argument("--look", help="write a picture of the worst flood here, for looking at")
    args = parser.parse_args()
    least = country.CREEK_FROM_KM2
    if args.pack:
        least = getattr(importlib.import_module(f"packs.{args.pack}"), "CREEK_KM2", (least,))[0]
    flood = build(args.map, least)
    write(args.map, flood)
    if args.look:   # the worst flood (pale, and where it is more than a metre deep), one half as bad, and one a tenth as bad (darkest)
        with open(os.path.join(args.map, "map.json"), encoding="utf-8") as file:
            info = json.load(file)
        metres, _ = ground(args.map, info, Grid(info["west"], info["east"], info["north"], info["south"], info["width"]))
        whole = (metres.shape[0] // SHRINK * SHRINK, metres.shape[1] // SHRINK * SHRINK)
        metres = metres[:whole[0], :whole[1]].reshape(whole[0] // SHRINK, SHRINK, whole[1] // SHRINK, SHRINK).min(axis=(1, 3))
        base = (flood[..., 0].astype(np.float32) * 256.0 + flood[..., 1]) * BASE_STEP + BASE_FROM
        rise = flood[..., 2].astype(np.float32) * RISE_STEP
        starts = (255.0 - flood[..., 3]) / 255.0
        shown = np.full(flood.shape[:2] + (3,), 60, np.uint8)
        shown[rise > 0] = (150, 140, 110)
        shown[(rise > 0) & (base + rise > metres)] = (120, 170, 230)
        shown[(rise > 0) & (base + rise > metres + 1.0)] = (60, 110, 210)
        shown[(rise > 0) & (base + 0.5 * rise > metres) & (starts <= 0.5)] = (30, 70, 180)
        shown[(rise > 0) & (base + 0.1 * rise > metres) & (starts <= 0.1)] = (10, 20, 100)
        Image.fromarray(shown).save(args.look)


if __name__ == "__main__":
    main()
