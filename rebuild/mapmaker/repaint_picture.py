"""Paints a pack's picture and land map again from a map already built, after a change to the colours
(picture.py or the pack's colours), without working out the surfaces, rivers and names again. Reads the heights
and the land cover from the work folder build_maps.py left, and the surfaces from the pack's own sheets.

  python3 repaint_picture.py --pack africa --work /home/claude/mapdata/af --out ../game/data/maps/africa

Then repack the picture: tools/pack_pictures.gd -- --pack=<pack> --only=map."""
import argparse
import importlib
import os

import numpy as np
from PIL import Image

import build_maps
import country
import heights
import landcover
import sheets
from grid import Grid


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--pack", required=True)
    parser.add_argument("--work", required=True)
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    Image.MAX_IMAGE_PIXELS = None
    pack = importlib.import_module("packs." + args.pack)
    grid = Grid(pack.WEST, pack.EAST, pack.NORTH, pack.SOUTH, pack.WIDTH)
    land_grid = grid.coarser(build_maps.LAND_SHRINK)
    metres = heights.load(grid, args.work, pack.MEND_HEIGHTS, getattr(pack, "HEIGHT_ZOOM", heights.ZOOM))
    cover = landcover.load(grid, args.work, getattr(pack, "COVER_READ", landcover.READ),
                           os.path.join(args.work, pack.COVER_TILES) if hasattr(pack, "COVER_TILES") else None)
    surface = sheets.read(os.path.join(args.out, "surfaces"), build_maps.MAP_SHEET)
    assert surface.shape == grid.shape, (surface.shape, grid.shape)
    sea = country.is_sea(surface, build_maps.LAND_SHRINK)
    regions, _, biomes = country.ecoregions(land_grid, ~sea, args.work, pack.REALMS, pack.ECOREGIONS_LEFT_OUT)
    land = build_maps.pictures(args.out, args.work, pack, grid, metres, cover, surface, regions, biomes)
    sheets.write(os.path.join(args.out, "land"), land, build_maps.LAND_SHEET, "jpg")


if __name__ == "__main__":
    main()
