#!/usr/bin/env python3
"""Builds the Australia maps the game ships with, all on the same grid:

  australia_heights.png   real heights, Terrain-RGB (0.1 m steps)
  australia_surfaces.png  what the ground is: one grey value per surface (see surfaces.NAMES)
  australia_picture.jpg   the map the player sees
  australia_land.jpg      the colour of the land with no light on it, for drawing what lies beside a route
  australia.json          the grid, how to read the maps, named places and the data's credits

Usage: python3 build_australia_maps.py --work <scratch folder for downloads> --out ../game/data/maps
Needs numpy, scipy, pillow and rasterio. Downloads about 100 MB the first time."""
import argparse
import json
import os

import numpy as np
from PIL import Image

import heights
import landcover
import picture
import places
import silica
import surfaces
from grid import EAST, NORTH, SOUTH, WEST, Grid

WIDTH = 8192     # pixels across: about 500 m a pixel, the sharpest the free height tiles give at zoom 8
HEIGHT_ZOOM = 8
LAND_SHRINK = 2  # map pixels to one pixel of the land map: about 1 km, plenty for land seen from a distance

CREDITS = [
    "Heights: Terrain Tiles (Mapzen/Tilezen on AWS), from SRTM (NASA/USGS), Geoscience Australia and others.",
    "Land cover: (c) ESA WorldCover project 2021, contains modified Copernicus Sentinel data, CC BY 4.0.",
    "Sand: ASTER Geoscience Map of Australia, silica index, CSIRO and Geoscience Australia, CC BY.",
    "Place names: Natural Earth, public domain.",
]


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--work", required=True)
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.work, exist_ok=True)
    os.makedirs(args.out, exist_ok=True)
    Image.MAX_IMAGE_PIXELS = None

    grid = Grid(WIDTH)
    metres = heights.load(grid, HEIGHT_ZOOM, args.work)
    cover = landcover.load(grid, args.work)
    sandiness = silica.load(grid, args.work)
    surface = surfaces.classify(grid, metres, cover, sandiness)
    image = picture.render(grid, metres, cover, surface)  # uses the sea floor, so before the sea is levelled
    land = picture.land(cover, surface, LAND_SHRINK)

    metres = np.where(surface == surfaces.SEA, 0.0, metres)  # the sea is level, and is not somewhere to drive
    Image.fromarray(heights.encode(metres)).save(os.path.join(args.out, "australia_heights.png"), compress_level=9)
    Image.fromarray(surface).save(os.path.join(args.out, "australia_surfaces.png"), compress_level=9)
    Image.fromarray(image).save(os.path.join(args.out, "australia_picture.jpg"), quality=88, subsampling=0)
    Image.fromarray(land).save(os.path.join(args.out, "australia_land.jpg"), quality=90, subsampling=0)

    info = {
        "format": 1,
        "about": "The Australia maps. They share one grid in plain longitude and latitude: pixel (i, j) has its "
                 "centre at west + (i + 0.5) * (east - west) / width, north - (j + 0.5) * (north - south) / height. "
                 "The land map covers the same ground with fewer, larger pixels. "
                 "Built by rebuild/mapmaker/build_australia_maps.py; do not edit by hand.",
        "west": WEST, "east": EAST, "north": NORTH, "south": SOUTH,
        "width": grid.width, "height": grid.height,
        "heights": {"file": "australia_heights.png", "metres_per_step": 0.1, "offset_m": -10000.0},
        "surfaces": {"file": "australia_surfaces.png", "values": surfaces.NAMES},
        "picture": "australia_picture.jpg",
        "land": {"file": "australia_land.jpg", "width": land.shape[1], "height": land.shape[0]},
        "credits": CREDITS,
        "places": places.load(args.work),
    }
    with open(os.path.join(args.out, "australia.json"), "w", encoding="utf-8") as out:
        json.dump(info, out, indent="\t", ensure_ascii=False)
        out.write("\n")

    dry = surface != surfaces.SEA
    for value, name in enumerate(surfaces.NAMES[1:], 1):
        print(f"{name:6s} {100.0 * (surface == value).sum() / dry.sum():5.1f} % of the land")
    for name in ("australia_heights.png", "australia_surfaces.png", "australia_picture.jpg", "australia_land.jpg"):
        print(f"{name}: {os.path.getsize(os.path.join(args.out, name)) / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
