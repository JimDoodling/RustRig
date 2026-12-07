"""Where the beaches are, for a pack whose map is fine enough to show them, read from the change of colour at
the water's edge in ESA WorldCover's 10 m Sentinel-2 composite (see satellite.py) with WorldCover's own land
cover beside it. Worked out at the full 10 m and then laid on the map grid.

  the sea  what WorldCover maps as water and the sea beyond the edge of its map, with any pixels joined to
           those that the composite shows as water (dark in the near infrared, green brighter than it), where
           that makes a body of SEA_HECTARES or more. Smaller water is a pond, a pool or a patch of black lava
           that WorldCover took for water, and has no beach. Bright sand is never water: WorldCover draws its
           waterline a pixel or two up many beaches
  sand     bare, bright, sand-coloured ground: bright in red, green and blue, red the strongest (surf is as
           bright but white or blue), near infrared as bright as red (so not wet), next to no plant cover by the
           near infrared (NDVI), and not what WorldCover calls built
  beach    sand within WATERLINE_M of the sea, and the sand reached from there through sand (across gaps of up
           to GAP_M: a line of bushes, a track), out to BEACH_REACH_M from the sea, where there is BEACH_HECTARES
           of it or more. Roofs, dry grass and bare ground inland are bright too, but are not joined to the
           waterline through sand, so they do not count. Bare pale ground that does touch the sea is taken for
           beach wrongly: the fill and concrete of harbour shores (Pearl Harbor), and ground cleared for building
  dunes    sand reached the same way further inland than that, where it is one body of DUNE_HECTARES or more
           and has the relief of dunes (DUNE_SLOPE, from the height map): flat pale ground behind a beach is
           coral fill, cleared building ground or a dry lake bed more often than sand

Black, grey, red and green sand is no brighter than the lava beside it, so colour cannot find it: the pack
lists such beaches by hand (its DARK_BEACHES: name, longitude, latitude, metres along the shore; from general
knowledge and good to a few hundred metres). Round each, bare ground within DARK_BEACH_M of the sea is taken
for sand, and so is the wet strip WorldCover gives to the sea but the composite shows is no deep water. That
takes in the surf, and any rocks at the water's edge that lie inside the circle.

On the map grid a pixel is sand where at least SAND_SHARE of it is beach or dunes, so a beach some 15 to
20 m wide is still an unbroken strip. A strip narrower than a pixel would come out two pixels wide wherever
it lies across the line between two rows, so of two such pixels side by side across the shore only the
sandier stays, unless both are at least WIDE_SHARE sand. So a narrow beach is drawn one pixel (40 m) wide,
wider than it is; one narrower than about 15 m, or hidden under trees, is missed."""
import os

import numpy as np
from scipy import ndimage

import fine_tiles
from grid import EARTH_RADIUS_M, Grid
from landcover import Cover

FULL = 10000.0            # the composite's number for a surface that sends back all the light that falls on it
SAND_BRIGHT = 0.16        # mean of red, green and blue, as a share of the light sent back: Hawaii's pale beaches measure
                          # 0.2 to 0.4, its dry bare soil 0.07 to 0.11, its lava 0.03 to 0.07
SAND_WARM = 1.18          # red over blue, at least: coral and shell sand measures 1.3 to 1.7, surf and concrete about 1.0
SAND_RED = 2.3            # and at most: redder than this is bare red dirt
SAND_DRY = 0.8            # near infrared over red, at least: water in the pixel pulls it down
SAND_NDVI = 0.25          # (near infrared - red) / (near infrared + red), below which the ground is all but bare
WATER_INFRARED = 0.06     # the composite's water: near infrared darker than this,
WATER_GREENER = 0.3       # and (green - near infrared) / (green + near infrared) above this
SEA_HECTARES = 200.0      # water in one body this big is the sea (or a lake big enough to have a beach)
WATERLINE_M = 30.0        # sand this near the sea is at the waterline (the swash between is neither)
GAP_M = 40.0              # sand this near other sand is the same body of sand
BEACH_HECTARES = 0.15     # less sand than this in one body is not a beach: a boat ramp, a pier, a patch of bare fill
BEACH_REACH_M = 120.0     # how far up from the water a beach runs; the widest in Hawaii are about 100 m
DUNE_HECTARES = 2.0       # sand further up than that is dunes, if it is a body this big
DUNE_SLOPE = 0.02         # and, on the map, one whose middle pixel slopes at least this much (rise over run across 80 m):
                          # Hawaii's dune fields measure 0.04 to 0.15, its flat pale fill and lake beds under 0.015
DARK_BEACH_M = 60.0       # at a listed dark beach: bare ground this near the sea,
DARK_BEACH_SLACK_M = 150.0  # within half the beach's length and this of the place given,
DARK_BEACH_NDVI = 0.3     # with no more plant cover than this;
DARK_WET_INFRARED = 0.08  # and what WorldCover calls water but is this bright in the near infrared (deep water is under 0.05)
SAND_SHARE = 0.15         # of a map pixel beach or dunes, for the pixel to be sand
WIDE_SHARE = 0.4          # of a map pixel, from which it is sand whatever lies beside it
BLOCK, MARGIN = 1536, 384  # the 10 m pixels worked on at a time, and how far round them is read as well (3.5 km:
                           # further than any beach or dune here runs from the water)
MAP_BAND = 1024           # map rows worked on at a time
WATER, BUILT, TREES = 80, 50, 10  # WorldCover's class codes


def beach_and_dunes(colours: np.ndarray, classes: np.ndarray, pixel_m: tuple, dark: np.ndarray | None = None) -> tuple[np.ndarray, np.ndarray]:
    """Where a block of 10 m pixels is beach (dunes among it), and where it is dunes. `colours` is the
    composite's (4, rows, columns), `classes` WorldCover's, `pixel_m` a pixel's size (north-south, east-west),
    `dark` where a listed dark beach may lie."""
    red, green, blue, infrared = (band.astype(np.float32) / FULL for band in colours)
    seen = colours.any(axis=0)
    bare = (infrared - red) < SAND_NDVI * (infrared + red)
    sand = (seen & (red + green + blue >= 3.0 * SAND_BRIGHT) & (red >= SAND_WARM * blue) & (red <= SAND_RED * blue)
            & (infrared >= SAND_DRY * red) & bare & (classes != BUILT))
    nothing = np.zeros(sand.shape, bool)
    if not (sand.any() or dark is not None):
        return nothing, nothing
    mapped_water = ~sand & ((classes == WATER) | (classes == 0))
    seen_water = seen & ~sand & (infrared < WATER_INFRARED) & (green - infrared > WATER_GREENER * (green + infrared))
    water = ndimage.binary_propagation(mapped_water, mask=mapped_water | seen_water)
    bodies, count = ndimage.label(water)
    big = np.bincount(bodies.ravel(), minlength=count + 1) * pixel_m[0] * pixel_m[1] >= SEA_HECTARES * 10000.0
    big[0] = False
    sea = big[bodies]
    if not sea.any():
        return nothing, nothing
    from_sea = ndimage.distance_transform_edt(~sea, sampling=pixel_m).astype(np.float32)
    near_sand = ndimage.distance_transform_edt(~sand, sampling=pixel_m) <= GAP_M * 0.5  # two bodies GAP_M apart meet
    reached = sand & ndimage.binary_propagation(sand & (from_sea <= WATERLINE_M), mask=near_sand)
    bodies, count = ndimage.label(near_sand)
    hectares = lambda where: np.bincount(bodies[where], minlength=count + 1) * (pixel_m[0] * pixel_m[1] / 10000.0)
    reached &= (hectares(reached) >= BEACH_HECTARES)[bodies]
    beach = reached & (from_sea <= BEACH_REACH_M)
    dunes = reached & ~beach
    dunes &= (hectares(dunes) >= DUNE_HECTARES)[bodies]
    if dark is not None:
        dark_bare = seen & ((infrared - red) < DARK_BEACH_NDVI * (infrared + red)) & (classes != BUILT) & (classes != TREES)
        from_land = ndimage.distance_transform_edt(sea, sampling=pixel_m)
        wet_strip = sea & (classes == WATER) & seen & (infrared >= DARK_WET_INFRARED) & (from_land <= DARK_BEACH_M)
        beach |= dark & ((~water & dark_bare & (from_sea <= DARK_BEACH_M)) | wet_strip)
    return beach | dunes, dunes


def on_the_map(beach_in: np.ndarray, dunes_in: np.ndarray, in_row: np.ndarray, in_column: np.ndarray, sea: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Which map pixels are sand, and which of those dunes, from how many of each one's 10 m pixels (`in_row` times
    `in_column` of them) are beach (dunes among them) and dunes. `sea` is where the map has sea: it says which way the shore runs."""
    sand, dunes = np.zeros(sea.shape, bool), np.zeros(sea.shape, bool)
    for start in range(0, sea.shape[0], MAP_BAND):  # in bands, to keep memory down; each with a few rows more round it
        stop = min(start + MAP_BAND, sea.shape[0])
        wider = slice(max(start - 8, 0), min(stop + 8, sea.shape[0]))
        inner = slice(start - wider.start, stop - wider.start)
        share = beach_in[wider] / np.maximum(in_row[wider, None] * in_column[None, :], 1).astype(np.float32)
        some = share >= SAND_SHARE
        if not some.any():
            continue
        dune = some & (dunes_in[wider] * 2.0 >= beach_in[wider])
        # across the shore (north-south or east-west, whichever the sea's edge runs more nearly square to), a
        # pixel with a sandier one beside it is that one's beach lying over the line between them
        blurred = ndimage.gaussian_filter(sea[wider].astype(np.float32), 2.0)
        north_south = np.abs(np.gradient(blurred, axis=0)) >= np.abs(np.gradient(blurred, axis=1))
        padded = np.pad(share, 1)
        beside = np.where(north_south, np.maximum(padded[:-2, 1:-1], padded[2:, 1:-1]), np.maximum(padded[1:-1, :-2], padded[1:-1, 2:]))
        some &= dune | (share >= WIDE_SHARE) | (share >= beside)
        sand[start:stop], dunes[start:stop] = some[inner], dune[inner]
    return sand, dunes


def find(grid: Grid, work: str, cover: Cover, slope: np.ndarray, pack) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Where the ground is sand, where bare dead flat ground is a dry lake (nowhere: nothing here says so),
    and where steep ground is dunes."""
    colours = fine_tiles.Tiles(os.path.join(work, pack.SATELLITE_TILES), 1, 4)
    classes = fine_tiles.Tiles(os.path.join(work, pack.COVER_TILES), 3, 1)
    first_row, first_column, rows, columns = fine_tiles.box(grid)
    # the map row and column each 10 m row and column falls in (by its centre); -1 for those off the map
    map_row = np.rint(grid.rows_of(90.0 - (first_row + np.arange(rows) + 0.5) / fine_tiles.PER_DEGREE)).astype(np.int64)
    map_column = np.rint(grid.columns_of((first_column + np.arange(columns) + 0.5) / fine_tiles.PER_DEGREE - 180.0)).astype(np.int64)
    map_row[(map_row < 0) | (map_row >= grid.height)] = -1
    map_column[(map_column < 0) | (map_column >= grid.width)] = -1
    wet = np.concatenate([(cover.share("mapped", band) < 0.5) | (cover.share("water", band) >= 0.5)
                          for band in (slice(start, start + 1024) for start in range(0, grid.height, 1024))])  # in bands, to keep memory down
    north_south = np.radians(1.0 / fine_tiles.PER_DEGREE) * EARTH_RADIUS_M
    dark_at = [(fine_tiles.rows_of(lat) - first_row, fine_tiles.columns_of(lon) - first_column, long_m * 0.5 + DARK_BEACH_SLACK_M)
               for _, lon, lat, long_m in getattr(pack, "DARK_BEACHES", ())]

    beach_in = np.zeros(grid.shape, np.uint8)  # how many 10 m pixels of each map pixel are beach,
    dunes_in = np.zeros(grid.shape, np.uint8)  # and dunes (a map pixel holds a few dozen at most)
    for top in range(0, rows, BLOCK):
        for left in range(0, columns, BLOCK):
            over = (slice(max(map_row[top], 0), map_row[min(top + BLOCK, rows) - 1] + 1),
                    slice(max(map_column[left], 0), map_column[min(left + BLOCK, columns) - 1] + 1))
            if wet[over].all():  # only blocks with some land in them need a look
                continue
            a, b = max(top - MARGIN, 0), min(top + BLOCK + MARGIN, rows)
            c, d = max(left - MARGIN, 0), min(left + BLOCK + MARGIN, columns)
            east_west = north_south * np.cos(np.radians(90.0 - (first_row + (a + b) * 0.5) / fine_tiles.PER_DEGREE))
            dark = None
            near = [(row, column, round_m) for row, column, round_m in dark_at if a <= row < b and c <= column < d]
            if near:
                dark = np.zeros((b - a, d - c), bool)
                down, across = np.ogrid[a:b, c:d]
                for row, column, round_m in near:
                    dark |= ((down - row) * north_south) ** 2 + ((across - column) * east_west) ** 2 <= round_m ** 2
            beach, dunes = beach_and_dunes(colours.read(first_row + a, first_column + c, b - a, d - c),
                                           classes.read(first_row + a, first_column + c, b - a, d - c)[0], (north_south, east_west), dark)
            inner = (slice(top - a, top - a + BLOCK), slice(left - c, left - c + BLOCK))
            on_map = (map_row[top:top + BLOCK, None] >= 0) & (map_column[None, left:left + BLOCK] >= 0)
            for found, counted in ((beach, beach_in), (dunes, dunes_in)):
                down, across = np.nonzero(found[inner] & on_map)
                np.add.at(counted, (map_row[top + down], map_column[left + across]), 1)
    in_row, in_column = np.bincount(map_row[map_row >= 0], minlength=grid.height), np.bincount(map_column[map_column >= 0], minlength=grid.width)
    sand, dunes = on_the_map(beach_in, dunes_in, in_row, in_column, wet)
    # dunes have relief. Pale bare ground that is flat is something else: coral fill and ground cleared for
    # building (the 'Ewa plain), a dry lake bed (Ni'ihau), a graded sand flat
    if dunes.any():
        down, across = np.nonzero(dunes)
        box = (slice(down.min(), down.max() + 1), slice(across.min(), across.max() + 1))  # labelling the whole map would take much memory
        bodies, count = ndimage.label(dunes[box], np.ones((3, 3), bool))
        among = np.nonzero(bodies)
        flat = np.zeros(grid.shape, bool)
        flat[box] = np.concatenate([[False], ndimage.median(slope[box][among], bodies[among], np.arange(1, count + 1)) < DUNE_SLOPE])[bodies]
        beach_in[flat] -= dunes_in[flat]
        dunes_in[flat] = 0
        sand, dunes = on_the_map(beach_in, dunes_in, in_row, in_column, wet)
    return sand, np.zeros(grid.shape, bool), dunes
