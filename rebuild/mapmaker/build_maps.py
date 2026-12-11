#!/usr/bin/env python3
"""Builds the maps of one pack (a continent: see the packs folder) that the game ships with, all on one grid:

  map.json     the grid, how to read the maps, named places and the data's credits
  names.json   the names the map can show (see names.py)
  waters.json  how high the water stands along each river (see waters.py)
  flood/       how far each place stands above the water it drains to, and how far that rises in a flood (see floods.py)
  picture.jpg  the map the player sees
  heights/     real heights, Terrain-RGB (0.1 m steps)
  surfaces/    what the ground is: one grey value per surface (see surfaces.NAMES)
  land/        the colour of the land with no light on it, for drawing what lies beside a route
  country/     for what grows where: red the ecoregion (a place in the list in map.json), green the creek
               lines, blue how near the coast is
  cover/       the share of the ground under trees (red), shrubs (green) and grass (blue)
  cover2/      the share under crops (red), swamp or mangrove (green) and bare (blue)
  cover3/      the share under snow and ice the year round (red), moss and lichen (green) and buildings (blue)

Each folder is one map cut into sheets (see sheets.py).

Usage: python3 build_maps.py --pack australia --work <scratch folder for downloads> --out ../game/data/maps/australia
Needs numpy, scipy, pillow, rasterio, pyshp and numba. Downloads some hundreds of MB the first time."""
import argparse
import importlib
import json
import os

import numpy as np
from PIL import Image

import country
import floods
import heights
import landcover
import names
import picture
import places
import sheets
import surfaces
import waters
from grid import Grid

LAND_SHRINK = 2      # map pixels to one pixel of the land map: about 1 km, plenty for land seen from a distance
MAP_SHEET = 2048     # pixels across a sheet of the heights and the surfaces
LAND_SHEET = 1024    # and of the maps on the land map's grid
WIDEST = 16384       # the picture is one image, and this is the widest a graphics card takes
COVERS = {"cover": ("tree", "shrub", "grass"), "cover2": ("crop", "wetland", "bare"), "cover3": ("snow", "moss", "built")}


def pictures(out: str, work: str, pack, grid: Grid, metres, cover, surface, regions, biomes) -> np.ndarray:
    """Writes the picture, and returns the land map."""
    if hasattr(pack, "SATELLITE_TILES"):  # the real colour of the ground, where the pack has pictures of it
        import satellite
        colour, reef = satellite.ground(satellite.load(grid, work, pack.SATELLITE_TILES, getattr(pack, "SATELLITE_READ", satellite.fine_tiles.PER_DEGREE)), cover, surface, pack.SAND_TINT, getattr(pack, "REEF_REACH", None))
        # the sea's depth colour comes from the coarse height tiles the other packs use: they are whole, where
        # the fine ones may have blank sheets of sea (Hawaii's have one, off the south-west corner)
        sea_floor = heights.load(grid, work, False) if hasattr(pack, "HEIGHT_ZOOM") else metres
        Image.fromarray(satellite.render(grid, metres, sea_floor, surface, colour, reef)).save(os.path.join(out, "picture.jpg"), quality=88, subsampling=0)
        del sea_floor
        return satellite.land(surface, colour, LAND_SHRINK)
    colours = picture.Colours(pack, regions, biomes, LAND_SHRINK)
    Image.fromarray(picture.render(grid, metres, cover, surface, colours)).save(os.path.join(out, "picture.jpg"), quality=88, subsampling=0)
    return picture.land(cover, surface, colours)


def ground_of(pack, grid: Grid, work: str, metres: np.ndarray):
    """The heights and the land cover. A pack south of WorldCover's reach (60 S: Antarctica) says its own ground
    (its `ground`: the heights of its land, which the height tiles lack, and a cover worked out without WorldCover)."""
    if hasattr(pack, "ground"):
        return pack.ground(grid, work, metres)
    return metres, landcover.load(grid, work, getattr(pack, "COVER_READ", landcover.READ),
                                  os.path.join(work, pack.COVER_TILES) if hasattr(pack, "COVER_TILES") else None)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--pack", required=True)
    parser.add_argument("--work", required=True)
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.work, exist_ok=True)
    os.makedirs(args.out, exist_ok=True)
    Image.MAX_IMAGE_PIXELS = None

    pack = importlib.import_module("packs." + args.pack)
    if pack.WIDTH > WIDEST:
        raise SystemExit(f"the {pack.NAME} map is {pack.WIDTH} pixels wide; the widest picture is {WIDEST}")
    grid = Grid(pack.WEST, pack.EAST, pack.NORTH, pack.SOUTH, pack.WIDTH)
    land_grid = grid.coarser(LAND_SHRINK)
    metres = heights.load(grid, args.work, pack.MEND_HEIGHTS, getattr(pack, "HEIGHT_ZOOM", heights.ZOOM))
    metres, cover = ground_of(pack, grid, args.work, metres)
    slope = surfaces.slope_of(metres, grid)
    soil = surfaces.soil_on_slopes(slope, cover, pack.SOIL_ON_SLOPES) if hasattr(pack, "SOIL_ON_SLOPES") else None
    fine = {}  # the rules of a pack whose map is fine enough to show a beach, a lava flow and a pond
    if hasattr(pack, "ROCK"):
        fine["rock"] = surfaces.seen_rock(slope, cover, pack.ROCK)
    if hasattr(pack, "LAKES"):
        tall, across = grid.pixel_metres()
        fine["lakes"] = (metres, {**pack.LAKES, "pixel_hectares": float(tall * across.mean()) / 10000.0})
    surface = surfaces.classify(slope, cover, *importlib.import_module(pack.SAND).find(grid, args.work, cover, slope, pack), soil,
                                sand_as_found=getattr(pack, "SAND_AS_FOUND", False), **fine)
    del slope, soil, fine
    sea = country.is_sea(surface, LAND_SHRINK)
    regions, region_names, biomes = country.ecoregions(land_grid, ~sea, args.work, pack.REALMS, pack.ECOREGIONS_LEFT_OUT)
    land = pictures(args.out, args.work, pack, grid, metres, cover, surface, regions, biomes)  # uses the sea floor, so before the sea is levelled

    metres = np.where(surface == surfaces.SEA, 0.0, metres)  # the sea is level, and is not somewhere to drive
    ns, ew = land_grid.pixel_metres()
    creeks = country.creek_lines(country.shrink(metres, LAND_SHRINK), sea, ns * ew / 1e6, *getattr(pack, "CREEK_KM2", ()))
    creeks = np.where(sea, 0, np.maximum(creeks, country.mapped_rivers(land_grid, args.work, pack.RIVER_FILES))).astype(np.uint8)
    coast_km = getattr(pack, "COAST_KM", country.COAST_KM)
    shore = country.coast(sea, ns / 1000.0, coast_km)
    coded = heights.encode(metres)
    sheets.write(os.path.join(args.out, "heights"), coded, MAP_SHEET, "png")
    sheets.write(os.path.join(args.out, "surfaces"), surface, MAP_SHEET, "png")
    sheets.write(os.path.join(args.out, "land"), land, LAND_SHEET, "jpg")
    sheets.write(os.path.join(args.out, "country"), np.dstack([regions, creeks, shore]), LAND_SHEET, "png")
    for folder, kinds in COVERS.items():
        whole = grid.height // LAND_SHRINK * LAND_SHRINK
        bands = [slice(start, min(start + 1024, whole)) for start in range(0, whole, 1024)]  # to keep memory down
        shares = np.dstack([np.concatenate([country.shrink(cover.share(kind, rows), LAND_SHRINK) for rows in bands]) for kind in kinds])
        sheets.write(os.path.join(args.out, folder), np.clip(np.rint(shares * 255.0), 0, 255).astype(np.uint8), LAND_SHEET, "jpg")

    del cover

    info = {
        "format": 2,
        "name": pack.NAME,
        "about": f"The {pack.NAME} maps. They share one grid in plain longitude and latitude: pixel (i, j) has its "
                 "centre at west + (i + 0.5) * (east - west) / width, north - (j + 0.5) * (north - south) / height. "
                 "The land map covers the same ground with fewer, larger pixels. All but the picture are cut into "
                 "sheets: <folder>/<row>_<column>.sheet is a PNG or a JPEG (`as`), `sheet` pixels square but in the "
                 "last column and the last row, which hold what is left over; row 0, column 0 is the north-west corner. "
                 "Built by rebuild/mapmaker/build_maps.py; do not edit by hand.",
        "west": grid.west, "east": grid.east, "north": grid.north, "south": grid.south,
        "width": grid.width, "height": grid.height,
        "heights": {"folder": "heights", "as": "png", "sheet": MAP_SHEET, "metres_per_step": 0.1, "offset_m": -10000.0},
        "surfaces": {"folder": "surfaces", "as": "png", "sheet": MAP_SHEET, "values": surfaces.NAMES},
        "picture": "picture.jpg",
        "land": {"folder": "land", "as": "jpg", "sheet": LAND_SHEET, "width": land.shape[1], "height": land.shape[0]},
        "country": {
            "about": "On the land map's grid. country: red is the ecoregion (a place in `ecoregions`; "
                     "0 is the sea), green the creek lines (0 none, 255 the biggest rivers: worked out from the heights, with the rivers "
                     "Natural Earth maps laid over them), blue how near the sea is (255 at the shore and on the "
                     "sea, 0 by coast_km inland). cover: the share of the ground under trees, shrubs and "
                     "grass; cover2: under crops, swamp or mangrove, and bare; cover3: under snow and ice the year "
                     "round, moss and lichen, and buildings. 255 is all of it.",
            "folder": "country", "as": "png", **{folder: folder for folder in COVERS}, "covers_as": "jpg", "sheet": LAND_SHEET,
            "coast_km": coast_km, "ecoregions": region_names,
        },
        "credits": pack.CREDITS,
        "places": [places.listed(row) for row in places.rows(grid, args.work, pack.COUNTRIES)],
    }
    with open(os.path.join(args.out, "map.json"), "w", encoding="utf-8") as out:
        json.dump(info, out, indent="\t", ensure_ascii=False)
        out.write("\n")
    with open(os.path.join(args.out, "names.json"), "w", encoding="utf-8") as out:
        json.dump(names.build(grid, pack, args.work, heights.decode(coded)), out, ensure_ascii=False, separators=(",", ":"))
        out.write("\n")

    with open(os.path.join(args.out, "waters.json"), "w", encoding="utf-8") as out:   # reads the heights, surfaces and names just written
        runs_dry = waters.dry_reaches(args.work, pack)
        waters.clean(args.out, runs_dry)
        json.dump(waters.build(args.out, runs_dry), out, separators=(",", ":"))
        out.write("\n")

    floods.write(args.out, floods.build(args.out, getattr(pack, "CREEK_KM2", (country.CREEK_FROM_KM2,))[0]))   # reads the heights, surfaces, names and waters just written

    dry = surface != surfaces.SEA
    for value, name in enumerate(surfaces.NAMES[1:], 1):
        print(f"{name:6s} {100.0 * (surface == value).sum() / dry.sum():5.1f} % of the land")
    for name in sorted(os.listdir(args.out)):
        path = os.path.join(args.out, name)
        files = [os.path.join(path, file) for file in os.listdir(path)] if os.path.isdir(path) else [path]
        print(f"{name}: {sum(map(os.path.getsize, files)) / 1e6:.1f} MB, the biggest file {max(map(os.path.getsize, files)) / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
