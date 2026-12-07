#!/usr/bin/env python3
"""Checks a pack's hand-placed names (its BY_HAND lists, see names.py) against measured data: is each one
where its kind of thing can be? Names put in from general knowledge are good to a few kilometres, which on a
coast is the difference between a town and the open sea.

    python3 check_names_on_land.py --pack hawaii_names --cover <folder of WorldCover tiles> --tiles <folder to keep height tiles in>

What it reads: ESA WorldCover 2021 land cover at 10 m (any GeoTIFFs of it in the folder; class 80 is water,
0 is no data, which is the open sea, 50 is built ground, 60 bare ground: beach sand is that), and for the
peaks the Terrain Tiles heights at zoom 12 (about 36 m a pixel; fetched and kept).

What it asks of each kind:
  town       on land, with built ground within TOWN_BUILT_M (WorldCover maps a village's roofs and roads)
  peak       on land; its summit is within HEIGHT_TRUE_M of the height given. Its summit is the one it
             stands on, if there is one within SUMMIT_AT_M of it, and otherwise the highest within
             SUMMIT_WITHIN_M (a summit is ground higher than everything within SUMMIT_STANDS_M of it, so the
             side of a bigger mountain is not one). The peak is moved to its summit: the moved list is printed.
  landmark   on land; one with "Beach" in its name: the sea within BEACH_SEA_M, and open ground (not only
             buildings) within BEACH_OPEN_M
  range, country, desert      on land
  cape       the sea within CAPE_SEA_M, and land within CAPE_LAND_M
  island     land within ISLAND_LAND_M
  sea        on water

"The sea" here is any water or unmapped pixel: a lake or a reservoir counts, which is wrong but rare.
It prints every name that fails with what was found near it (the nearest land, built ground or sandy shore),
so the list can be mended by hand, and exits 1 if any fail. Needs numpy, rasterio and pillow."""
import argparse
import importlib
import math
import os
import sys
import urllib.request

import numpy as np
import rasterio
from PIL import Image
from rasterio.windows import from_bounds

TILE_URL = "https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png"
ZOOM = 12
TILE = 256
M_PER_DEGREE = 111195.0
WATER, UNMAPPED, BUILT, BARE = 80, 0, 50, 60

TOWN_BUILT_M = 1000.0
SUMMIT_AT_M = 150.0
SUMMIT_WITHIN_M = 1500.0
SUMMIT_STANDS_M = 300.0
HEIGHT_TRUE_M = 150.0
BEACH_SEA_M = 300.0
BEACH_OPEN_M = 150.0
CAPE_SEA_M = 1000.0
CAPE_LAND_M = 300.0
ISLAND_LAND_M = 300.0
LOOK_M = 3000.0   # how far round a name that fails the nearest right ground is looked for


class Cover:
    """WorldCover's classes round a place, from whichever tiles in a folder hold it."""

    def __init__(self, folder: str):
        self.tiles = [rasterio.open(os.path.join(folder, name)) for name in sorted(os.listdir(folder)) if name.endswith(".tif")]
        if not self.tiles:
            raise SystemExit(f"no WorldCover tiles in {folder}")

    def patch(self, lon: float, lat: float, reach_m: float):
        """(classes, metres east of the place of each column, metres north of it of each row) out to
        reach_m each way. Ground no tile holds is unmapped: open sea."""
        step = abs(self.tiles[0].transform.a)
        east_m = M_PER_DEGREE * math.cos(math.radians(lat))
        half_x = int(math.ceil(reach_m / (step * east_m)))
        half_y = int(math.ceil(reach_m / (step * M_PER_DEGREE)))
        out = np.zeros((2 * half_y + 1, 2 * half_x + 1), np.uint8)
        west, north = lon - (half_x + 0.5) * step, lat + (half_y + 0.5) * step
        for tile in self.tiles:
            bounds = tile.bounds
            left, right = max(west, bounds.left), min(west + out.shape[1] * step, bounds.right)
            bottom, top = max(north - out.shape[0] * step, bounds.bottom), min(north, bounds.top)
            if left >= right or bottom >= top:
                continue
            window = from_bounds(left, bottom, right, top, tile.transform).round_offsets().round_lengths()
            data = tile.read(1, window=window)
            i, j = round((left - west) / step), round((north - top) / step)
            data = data[:out.shape[0] - j, :out.shape[1] - i]
            out[j:j + data.shape[0], i:i + data.shape[1]] = data
        xs = (np.arange(out.shape[1]) - half_x) * step * east_m
        ys = (half_y - np.arange(out.shape[0])) * step * M_PER_DEGREE
        return out, xs, ys


class Heights:
    """The Terrain Tiles heights round a place."""

    def __init__(self, folder: str):
        self.folder = folder
        self.held = {}
        os.makedirs(folder, exist_ok=True)

    def _tile(self, x: int, y: int) -> np.ndarray:
        if (x, y) not in self.held:
            path = os.path.join(self.folder, f"{ZOOM}_{x}_{y}.png")
            if not os.path.exists(path):
                request = urllib.request.Request(TILE_URL.format(z=ZOOM, x=x, y=y), headers={"User-Agent": "map-builder"})
                with urllib.request.urlopen(request, timeout=60) as reply, open(path + ".part", "wb") as out:
                    out.write(reply.read())
                os.replace(path + ".part", path)
            rgb = np.asarray(Image.open(path).convert("RGB"), np.float64)
            self.held[(x, y)] = rgb[:, :, 0] * 256.0 + rgb[:, :, 1] + rgb[:, :, 2] / 256.0 - 32768.0
        return self.held[(x, y)]

    def patch(self, lon: float, lat: float, reach_m: float):
        """(metres above the sea, longitude of each column, latitude of each row) out to reach_m each way."""
        def to_x(lon):
            return (lon + 180.0) / 360.0 * 2 ** ZOOM * TILE

        def to_y(lat):
            return (1.0 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2.0 * 2 ** ZOOM * TILE

        dlat = reach_m / M_PER_DEGREE
        dlon = dlat / math.cos(math.radians(lat))
        x0, x1 = int(to_x(lon - dlon)), int(to_x(lon + dlon)) + 1
        y0, y1 = int(to_y(lat + dlat)), int(to_y(lat - dlat)) + 1
        out = np.zeros((y1 - y0, x1 - x0))
        for ty in range(y0 // TILE, (y1 - 1) // TILE + 1):
            for tx in range(x0 // TILE, (x1 - 1) // TILE + 1):
                tile = self._tile(tx, ty)
                a, b = max(x0, tx * TILE), min(x1, (tx + 1) * TILE)
                c, d = max(y0, ty * TILE), min(y1, (ty + 1) * TILE)
                out[c - y0:d - y0, a - x0:b - x0] = tile[c - ty * TILE:d - ty * TILE, a - tx * TILE:b - tx * TILE]
        lons = (np.arange(x0, x1) + 0.5) / (2 ** ZOOM * TILE) * 360.0 - 180.0
        rows = (np.arange(y0, y1) + 0.5) / (2 ** ZOOM * TILE)
        lats = np.degrees(np.arctan(np.sinh(math.pi * (1.0 - 2.0 * rows))))
        return out, lons, lats


def nearest(mask: np.ndarray, xs: np.ndarray, ys: np.ndarray):
    """(metres to the nearest pixel of a mask, metres east, metres north), or (inf, 0, 0) if it is empty."""
    if not mask.any():
        return math.inf, 0.0, 0.0
    away = np.hypot(xs[None, :], ys[:, None])
    j, i = np.unravel_index(int(np.argmin(np.where(mask, away, np.inf))), mask.shape)
    return float(away[j, i]), float(xs[i]), float(ys[j])


def moved(lon: float, lat: float, east_m: float, north_m: float) -> str:
    return f"{lon + east_m / (M_PER_DEGREE * math.cos(math.radians(lat))):.4f}, {lat + north_m / M_PER_DEGREE:.4f}"


def summit(heights: Heights, lon: float, lat: float):
    """(metres, longitude, latitude) of the summit a place stands on (the highest within SUMMIT_AT_M), or if
    it stands on none the highest within SUMMIT_WITHIN_M; None if the ground there only slopes."""
    metres, lons, lats = heights.patch(lon, lat, SUMMIT_WITHIN_M + SUMMIT_STANDS_M)
    x = (lons - lon) * M_PER_DEGREE * math.cos(math.radians(lat))
    y = (lats - lat) * M_PER_DEGREE
    pixel = abs(x[1] - x[0])
    stands = int(round(SUMMIT_STANDS_M / pixel))
    best = {SUMMIT_AT_M: None, SUMMIT_WITHIN_M: None}
    for j in range(stands, metres.shape[0] - stands):
        for i in range(stands, metres.shape[1] - stands):
            here = metres[j, i]
            if here < metres[j - stands:j + stands + 1, i - stands:i + stands + 1].max():
                continue
            for within in best:
                if math.hypot(x[i], y[j]) <= within and (best[within] is None or here > best[within][0]):
                    best[within] = (float(here), float(lons[i]), float(lats[j]))
    return best[SUMMIT_AT_M] or best[SUMMIT_WITHIN_M]


def check(pack, cover: Cover, heights: Heights):
    """(the faults, the peaks as moved to their summits, how many names of each kind were looked at)."""
    faults = []
    peaks = []
    counts = {}
    seen = {}
    for kind, rows in pack.BY_HAND.items():
        counts[kind] = len(rows)
        for row in rows:
            name, lon, lat = row[0], row[1], row[2]
            if (kind, name) in seen:
                faults.append((kind, name, "is listed twice"))
            seen[(kind, name)] = True
            classes, xs, ys = cover.patch(lon, lat, LOOK_M)
            away = np.hypot(xs[None, :], ys[:, None])
            sea = (classes == WATER) | (classes == UNMAPPED)
            here = classes[len(ys) // 2, len(xs) // 2]
            on_land = here not in (WATER, UNMAPPED)
            to_sea, _, _ = nearest(sea, xs, ys)
            to_land, land_x, land_y = nearest(~sea, xs, ys)

            def off_land():
                if math.isinf(to_land):
                    return f"is in the sea, with no land within {LOOK_M / 1000:.0f} km"
                return f"is in the sea, {to_land:.0f} m from land (at {moved(lon, lat, land_x, land_y)})"

            if kind == "sea":
                if on_land:
                    faults.append((kind, name, f"is on land, {to_sea:.0f} m from water"))
            elif kind == "cape":
                if to_sea > CAPE_SEA_M:
                    faults.append((kind, name, f"is {to_sea:.0f} m from the sea" if not math.isinf(to_sea) else "has no sea near it"))
                elif to_land > CAPE_LAND_M:
                    faults.append((kind, name, off_land()))
            elif kind == "island":
                if to_land > ISLAND_LAND_M:
                    faults.append((kind, name, off_land()))
            elif not on_land:
                if kind == "landmark" and "Beach" in name:
                    shore = (classes == BARE) & (away <= LOOK_M)
                    to_sand, sand_x, sand_y = nearest(shore, xs, ys)
                    faults.append((kind, name, off_land() + (f"; the nearest bare ground is {to_sand:.0f} m off at {moved(lon, lat, sand_x, sand_y)}" if not math.isinf(to_sand) else "")))
                else:
                    faults.append((kind, name, off_land()))
            elif kind == "town":
                to_built, built_x, built_y = nearest(classes == BUILT, xs, ys)
                if to_built > TOWN_BUILT_M:
                    faults.append((kind, name, "has no built ground near it" if math.isinf(to_built) else
                                   f"is {to_built:.0f} m from the nearest built ground (at {moved(lon, lat, built_x, built_y)})"))
            elif kind == "landmark" and "Beach" in name:
                open_ground = ~sea & (classes != BUILT) & (away <= BEACH_OPEN_M)
                if to_sea > BEACH_SEA_M:
                    to_sand, sand_x, sand_y = nearest((classes == BARE) & (away <= LOOK_M), xs, ys)
                    faults.append((kind, name, f"is {to_sea:.0f} m from the sea" + (f"; the nearest bare ground is {to_sand:.0f} m off at {moved(lon, lat, sand_x, sand_y)}" if not math.isinf(to_sand) else "")))
                elif not open_ground.any():
                    faults.append((kind, name, f"has only buildings and water within {BEACH_OPEN_M:.0f} m"))
            if kind == "peak":
                top = summit(heights, lon, lat)
                if top is None:
                    faults.append((kind, name, f"has no summit within {SUMMIT_WITHIN_M / 1000:.1f} km: the ground only slopes"))
                    peaks.append(row)
                    continue
                if abs(top[0] - row[3]) > HEIGHT_TRUE_M:
                    faults.append((kind, name, f"is given as {row[3]} m, but its summit is {top[0]:.0f} m (at {top[1]:.4f}, {top[2]:.4f})"))
                    peaks.append(row)
                else:
                    peaks.append((name, round(top[1], 4), round(top[2], 4), row[3], round(top[0])))
    return faults, peaks, counts


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--pack", required=True, help="the module in packs/ that holds BY_HAND")
    parser.add_argument("--cover", required=True, help="a folder of WorldCover GeoTIFFs")
    parser.add_argument("--tiles", required=True, help="a folder to keep the height tiles in")
    args = parser.parse_args()
    pack = importlib.import_module("packs." + args.pack)
    faults, peaks, counts = check(pack, Cover(args.cover), Heights(args.tiles))
    total = sum(counts.values())
    print(f"check_names_on_land: {total} names by hand ({', '.join(f'{n} {kind}' for kind, n in counts.items())})")
    print("peaks, each at the summit found (name, longitude, latitude, metres given; then the metres the tiles have):")
    for peak in peaks:
        place_moved = math.hypot((peak[1] - next(row for row in pack.BY_HAND["peak"] if row[0] == peak[0])[1]) * math.cos(math.radians(peak[2])),
                                 peak[2] - next(row for row in pack.BY_HAND["peak"] if row[0] == peak[0])[2]) * M_PER_DEGREE
        print(f"    (\"{peak[0]}\", {peak[1]}, {peak[2]}, {peak[3]}),   # tiles: {peak[4] if len(peak) > 4 else '?'} m, {place_moved:.0f} m from where it was")
    for kind, name, fault in faults:
        print(f"  FAULT: {kind} {name} {fault}")
    failed = len({(kind, name) for kind, name, _ in faults})
    print(f"{total - failed} of {total} are where they can be" + (f"; {failed} are not" if failed else ""))
    return 1 if faults else 0


if __name__ == "__main__":
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    sys.exit(main())
