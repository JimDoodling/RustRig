#!/usr/bin/env python3
"""A finer copy of a pack's map picture, for the map screen to show when it is looked at close: `times` as many
pixels each way as the picture.jpg build_maps.py made, worked out the same way (picture.py: the ground's colour
from its land cover, shaded by the relief) from finer readings of the same sources: the height tiles one zoom
finer for each doubling, and the land cover read for each of the finer pixels. The finer picture is far too
big for one image (North America at 2x is 32768 x 18204), so it is cut into sheets the game loads only where
the map is looked at close: fine/<row>_<column>.sheet, JPEGs SHEET pixels square plus BORDER pixels of the
sheets about them on every side (so the game's smooth reading of a sheet meets the next with no seam). Sheets
that would be all sea are not written: the game shows picture.jpg there. map.json is told of them ("fine").

The work is done a block of sheets at a time, with MARGIN pixels of the ground round the block, so that what is
blurred (the tints of the surfaces, the biomes' colours) runs on over the block's edges as it does on the whole map.

  python3 fine_picture.py --pack north_america --work /home/claude/mapdata/na --out ../game/data/maps/north_america

--only row,column works out the one block (counted in blocks), to look at; --jobs works out that many blocks
at once (each takes some 3 GB). Run again, it does only the blocks whose sheets are not all there yet."""
import argparse
import importlib
import json
import math
import os
import time
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from scipy import ndimage
from PIL import Image

import build_maps
import country
import heights
import picture
import surfaces
from grid import Grid

SHEET = 2048    # pixels across a sheet, less its border
BORDER = 8      # pixels of the next sheets kept round each sheet's own
BLOCK = 2       # sheets across a block worked out at once
MARGIN = 192    # pixels of ground worked out round a block and then cut off: three times the widest blur (picture.DUNE_BLEND)
QUALITY = 86
SEA_BLUR = 6.0  # pixels: the coarse sea floor is smoothed this much, so its own tile squares do not show
FOLDER = "fine"


def part(whole: Grid, times: int, top: int, bottom: int, left: int, right: int) -> Grid:
    """The grid of the rows top..bottom and the columns left..right of the map `times` as fine as `whole`."""
    across = (whole.east - whole.west) / (whole.width * times)
    down = (whole.north - whole.south) / (whole.height * times)
    out = Grid.__new__(Grid)
    out.west, out.east = whole.west + left * across, whole.west + right * across
    out.north, out.south = whole.north - top * down, whole.north - bottom * down
    out.width, out.height = right - left, bottom - top
    out.lon = out.west + (np.arange(out.width) + 0.5) * across
    out.lat = out.north - (np.arange(out.height) + 0.5) * down
    return out


class Patchy:
    """picture.Colours.patchy over the whole finer map, so a sand sea's patches run on from one block to the next."""

    def __init__(self, rows: int, columns: int, top: int, left: int):
        every = picture.DUNE_PATCHES
        self.knots = (np.random.default_rng(7).random((rows // every + 4, columns // every + 4)).astype(np.float32),
                      np.random.default_rng(8).random((rows // (every // 4) + 4, columns // (every // 4) + 4)).astype(np.float32))
        self.top, self.left = top, left

    def __call__(self, rows: slice, columns: int) -> np.ndarray:
        from scipy import ndimage
        out = 0.0
        for knots, every, weight in ((self.knots[0], picture.DUNE_PATCHES, 0.7), (self.knots[1], picture.DUNE_PATCHES // 4, 0.3)):
            y = (np.arange(self.top + rows.start, self.top + rows.stop, dtype=np.float32) / every)[:, None]
            x = (np.arange(self.left, self.left + columns, dtype=np.float32) / every)[None, :]
            out = out + weight * ndimage.map_coordinates(knots, np.broadcast_arrays(y, x), order=3, mode="nearest")
        return np.clip(0.1 + 0.9 * (out - 0.25) / 0.5, 0.1, 1.0)


def has_land(out: str, whole: Grid, times: int, top: int, bottom: int, left: int, right: int) -> bool:
    """Whether the pack's own surfaces map (as build_maps.py wrote it) has any land under these finer rows and columns."""
    info = json.load(open(os.path.join(out, "map.json")))
    size = info["surfaces"]["sheet"]
    rows = range(top // times // size, (bottom - 1) // times // size + 1)
    columns = range(left // times // size, (right - 1) // times // size + 1)
    for row in rows:
        for column in columns:
            sheet = np.asarray(Image.open(os.path.join(out, info["surfaces"]["folder"], f"{row}_{column}.sheet")))
            y0, x0 = row * size, column * size
            seen = sheet[max(top // times - y0, 0):max((bottom + times - 1) // times - y0, 0), max(left // times - x0, 0):max((right + times - 1) // times - x0, 0)]
            if (seen != surfaces.SEA).any():
                return True
    return False


def block(job) -> str:
    pack_name, work, out, times, block_row, block_column = job
    started = time.time()
    pack = importlib.import_module("packs." + pack_name)
    whole = Grid(pack.WEST, pack.EAST, pack.NORTH, pack.SOUTH, pack.WIDTH)
    rows, columns = whole.height * times, whole.width * times
    top, left = block_row * BLOCK * SHEET, block_column * BLOCK * SHEET
    bottom, right = min(top + BLOCK * SHEET, rows), min(left + BLOCK * SHEET, columns)
    folder = os.path.join(out, FOLDER)
    sheets = [(row, column) for row in range(top // SHEET, -(-bottom // SHEET)) for column in range(left // SHEET, -(-right // SHEET))]
    if all(os.path.exists(os.path.join(folder, f"{row}_{column}.sheet")) or os.path.exists(os.path.join(folder, f"{row}_{column}.sea"))
           for row, column in sheets):
        return f"block {block_row},{block_column}: done before"
    if not has_land(out, whole, times, top, bottom, left, right):
        for row, column in sheets:
            open(os.path.join(folder, f"{row}_{column}.sea"), "w").close()
        return f"block {block_row},{block_column}: all sea"
    # the ground worked out: the block and its margin, even each way (the land map is half as fine)
    y0, x0 = max(top - MARGIN, 0) // 2 * 2, max(left - MARGIN, 0) // 2 * 2
    y1, x1 = min(bottom + MARGIN, rows), min(right + MARGIN, columns)
    y1, x1 = y0 + (y1 - y0) // 2 * 2, x0 + (x1 - x0) // 2 * 2
    grid = part(whole, times, y0, y1, x0, x1)
    zoom = getattr(pack, "HEIGHT_ZOOM", heights.ZOOM) + int(round(math.log2(times)))
    metres = heights.load(grid, work, pack.MEND_HEIGHTS, zoom)
    metres, cover = build_maps.ground_of(pack, grid, work, metres)
    slope = surfaces.slope_of(metres, grid)
    soil = surfaces.soil_on_slopes(slope, cover, pack.SOIL_ON_SLOPES) if hasattr(pack, "SOIL_ON_SLOPES") else None
    surface = surfaces.classify(slope, cover, *importlib.import_module(pack.SAND).find(grid, work, cover, slope, pack), soil,
                                sand_as_found=getattr(pack, "SAND_AS_FOUND", False))
    del slope, soil
    shrink = build_maps.LAND_SHRINK
    sea = country.is_sea(surface, shrink)
    land_grid = part(whole, times * 1.0 / shrink, y0 // shrink, y1 // shrink, x0 // shrink, x1 // shrink)
    regions, _, biomes = country.ecoregions(land_grid, ~sea, work, pack.REALMS, pack.ECOREGIONS_LEFT_OUT)
    colours = picture.Colours(pack, regions, biomes, shrink)
    colours.patchy = Patchy(rows, columns, y0, x0)
    # the sea's depth from the coarser tiles the picture itself was made from, smoothed: the finer tiles hold no
    # depths at all off some coasts (flat 0 m in tile-sized squares, which come out as pale squares of shallows)
    sea_floor = ndimage.gaussian_filter(heights.load(grid, work, False, getattr(pack, "HEIGHT_ZOOM", heights.ZOOM)), SEA_BLUR)
    metres = np.where(surface == surfaces.SEA, np.minimum(sea_floor, 0.0), metres)
    del sea_floor
    image = picture.render(grid, metres, cover, surface, colours)
    is_sea = surface == surfaces.SEA
    del metres, cover, surface, regions
    os.makedirs(folder, exist_ok=True)
    for row, column in sheets:
        a, b = row * SHEET, min((row + 1) * SHEET, rows)            # the sheet's own rows and columns
        c, d = column * SHEET, min((column + 1) * SHEET, columns)
        if is_sea[a - y0:b - y0, c - x0:d - x0].all():
            open(os.path.join(folder, f"{row}_{column}.sea"), "w").close()
            continue
        cut = image[max(a - BORDER, 0) - y0:min(b + BORDER, rows) - y0, max(c - BORDER, 0) - x0:min(d + BORDER, columns) - x0]
        Image.fromarray(cut).save(os.path.join(folder, f"{row}_{column}.sheet"), format="JPEG", quality=QUALITY, subsampling=0)
    return f"block {block_row},{block_column}: {len(sheets)} sheets in {time.time() - started:.0f} s"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--pack", required=True)
    parser.add_argument("--work", required=True)
    parser.add_argument("--out", required=True)
    parser.add_argument("--times", type=int, default=2)
    parser.add_argument("--only", default="")
    parser.add_argument("--jobs", type=int, default=1)
    args = parser.parse_args()
    Image.MAX_IMAGE_PIXELS = None
    os.makedirs(args.work, exist_ok=True)
    pack = importlib.import_module("packs." + args.pack)
    whole = Grid(pack.WEST, pack.EAST, pack.NORTH, pack.SOUTH, pack.WIDTH)
    rows, columns = whole.height * args.times, whole.width * args.times
    blocks = [(r, c) for r in range(-(-rows // (BLOCK * SHEET))) for c in range(-(-columns // (BLOCK * SHEET)))]
    if args.only:
        blocks = [tuple(int(n) for n in args.only.split(","))]
    jobs = [(args.pack, args.work, args.out, args.times, r, c) for r, c in blocks]
    if args.jobs > 1:
        with ProcessPoolExecutor(args.jobs) as pool:
            for line in pool.map(block, jobs):
                print(line, flush=True)
    else:
        for job in jobs:
            print(block(job), flush=True)
    if args.only:
        return
    path = os.path.join(args.out, "map.json")
    info = json.load(open(path, encoding="utf-8"))
    info["fine"] = {"about": "The picture again, `times` as fine each way, cut into sheets `sheet` pixels square (the last row and "
                             "column hold what is left over), each with `border` pixels of the sheets about it on every side "
                             "(fewer at the map's edge). A sheet that would be all sea is left out. Built by "
                             "rebuild/mapmaker/fine_picture.py.",
                    "folder": FOLDER, "as": "jpg", "times": args.times, "sheet": SHEET, "border": BORDER,
                    "width": columns, "height": rows}
    with open(path, "w", encoding="utf-8") as file:
        json.dump(info, file, indent="\t", ensure_ascii=False)
        file.write("\n")
    for name in os.listdir(os.path.join(args.out, FOLDER)):
        if name.endswith(".sea"):
            os.remove(os.path.join(args.out, FOLDER, name))
    sizes = [os.path.getsize(os.path.join(args.out, FOLDER, name)) for name in os.listdir(os.path.join(args.out, FOLDER))]
    print(f"{len(sizes)} sheets, {sum(sizes) / 1e6:.0f} MB")


if __name__ == "__main__":
    main()
