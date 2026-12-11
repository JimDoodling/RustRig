"""What the two Antarctic packs (antarctic_peninsula, ross_sea) share: their ground, worked out without the sources
the other packs read, which stop short of Antarctica.

  heights     the Terrain Tiles (heights.py) have the sea floor under the ice shelves, not the ice (the Ross Ice
              Shelf reads -660 m there, Larsen C -550 m), and on the land they are coarse. The land's heights are
              the Copernicus DEM GLO-90 instead (90 m, heights above the EGM2008 geoid, so above the sea like the
              tiles'; on AWS as 1 degree tiles, the ocean set to 0 in them): it has the top of the ice, shelves
              and all (the Ross Ice Shelf stands 45 to 50 m out from its front). Land is where it is not 0. The sea
              keeps the tiles' depths, for the picture's sea colour
  land cover  ESA WorldCover stops at 60 S. Here every pixel of the land is snow and ice but:
              - the ice-free ground: Ecoregions 2017's Antarctic ecoregions (realm Antarctica: Marielandia,
                South Victoria Land tundra and the rest) are drawn as the ice-free ground itself, thousands of
                outlines of nunataks, coastal oases and the Dry Valleys, which are bare. The ice sheet round them
                is the one ecoregion Rock and Ice (realm N/A)
              - ground too steep to hold snow (the pack's STEEP_BARE, a rise over a pixel), bare too: cliffs
                and ridges the outlines are too coarse to have
              - round each station (the pack's STATIONS), bare ground, and built at the middle: the gravel pads,
                roads and huts
              The sea is water. Nothing else is measured: no moss, no lichen, no blue ice
  surfaces    from that the builder's rules give snow and ice on the snow (surfaces.ICE), and on the bare ground
              rock where it is steeper than the pack's ROCK slope, and dirt (gravel) where it is not: the Dry
              Valleys' floors, the stations, the gentle ground of the coastal oases. The pack's SAND_PATCHES are
              ovals in which gentle bare ground is sand (black volcanic ash and scoria)."""
import math
import os
import urllib.request
from concurrent.futures import ThreadPoolExecutor

import numpy as np
import rasterio
import rasterio.features
import rasterio.transform
from scipy import ndimage

import country
import surfaces
from landcover import Cover

COPERNICUS = "https://copernicus-dem-90m.s3.amazonaws.com/Copernicus_DSM_COG_30_{name}_DEM/Copernicus_DSM_COG_30_{name}_DEM.tif"
TILE_LIST = "https://copernicus-dem-90m.s3.amazonaws.com/tileList.txt"
BAND = 1024           # map rows worked on at a time
STATION_M = 350.0     # the bare ground round a station unless the pack says another; built within half of it
CREDITS = [
    "Heights of the land and the ice shelves: Copernicus DEM GLO-90, (c) DLR e.V. 2010-2014 and (c) Airbus Defence and Space GmbH 2014-2018, provided under COPERNICUS by the European Union and ESA; all rights reserved. Depths of the sea: Terrain Tiles (Mapzen/Tilezen on AWS), Global ETOPO1 terrain data U.S. National Oceanic and Atmospheric Administration.",
    "Ice-free ground and ecoregions: Ecoregions 2017 (Dinerstein et al.), (c) Resolve, CC BY 4.0. Snow and ice everywhere else: not measured. Bare rock on ground too steep to hold snow, read from the heights.",
    "Sand: not measured. Gentle ice-free ground in a few hand-drawn ovals (volcanic ash and scoria).",
    "Place names: Natural Earth, public domain. Stations, peaks and features put in by hand from published positions.",
]


def _name(lat: int, lon: int) -> str:
    """The Copernicus tile whose south-west corner is (lat, lon)."""
    return f"{'S' if lat < 0 else 'N'}{abs(lat):02d}_00_{'W' if lon < 0 else 'E'}{abs(lon):03d}_00"


def _fetch(job):
    url, path = job
    if os.path.exists(path):
        return
    for attempt in range(5):
        try:
            with urllib.request.urlopen(url, timeout=120) as reply:
                data = reply.read()
            break
        except OSError:
            if attempt == 4:
                raise
    with open(path + ".part", "wb") as out:
        out.write(data)
    os.replace(path + ".part", path)


def copernicus(grid, work: str) -> tuple[np.ndarray, np.ndarray]:
    """The Copernicus DEM's height at every map pixel (bilinear; float32) and where it is land (its nearest
    reading is not the ocean's 0). Tiles that do not exist are open sea."""
    folder = os.path.join(work, "copernicus")
    os.makedirs(folder, exist_ok=True)
    listed = os.path.join(folder, "tileList.txt")
    if not os.path.exists(listed):
        urllib.request.urlretrieve(TILE_LIST, listed)
    with open(listed) as file:
        there = {line.strip() for line in file}
    corners = [(lat, lon) for lat in range(math.floor(grid.south), math.ceil(grid.north))
               for lon in range(math.floor(grid.west), math.ceil(grid.east))]
    corners = [corner for corner in corners if f"Copernicus_DSM_COG_30_{_name(*corner)}_DEM" in there]
    with ThreadPoolExecutor(8) as pool:
        list(pool.map(_fetch, [(COPERNICUS.format(name=_name(*corner)), os.path.join(folder, _name(*corner) + ".tif")) for corner in corners]))
    metres = np.zeros(grid.shape, np.float32)
    land = np.zeros(grid.shape, bool)
    for lat, lon in corners:
        rows = np.flatnonzero((grid.lat >= lat) & (grid.lat < lat + 1))
        cols = np.flatnonzero((grid.lon >= lon) & (grid.lon < lon + 1))
        if not len(rows) or not len(cols):
            continue
        with rasterio.open(os.path.join(folder, _name(lat, lon) + ".tif")) as tile:
            data = tile.read(1).astype(np.float32)
            step_x, top, left, step_y = tile.transform.a, tile.transform.f, tile.transform.c, -tile.transform.e
        at_r = (top - grid.lat[rows]) / step_y - 0.5
        at_c = (grid.lon[cols] - left) / step_x - 0.5
        r, c = np.meshgrid(at_r, at_c, indexing="ij")
        here = (slice(rows[0], rows[-1] + 1), slice(cols[0], cols[-1] + 1))
        metres[here] = ndimage.map_coordinates(data, [r, c], order=1, mode="nearest")
        land[here] = ndimage.map_coordinates(data, [r, c], order=0, mode="nearest") != 0.0
    return metres, land


def ice_free(grid, work: str, left_out: tuple = ()) -> np.ndarray:
    """Where Ecoregions 2017 draws one of its Antarctic ecoregions: the ice-free ground. Those `left_out` are drawn
    as whole islands, ice and all, not as their ice-free ground (the Scotia Sea Islands tundra on the South Shetlands)."""
    shapes = [(shape.__geo_interface__, 1) for row, shape in country._mapped_regions(work)
              if row["REALM"] == "Antarctica" and row["ECO_NAME"] not in left_out and grid.touches(shape.bbox)]
    return rasterio.features.rasterize(shapes, out_shape=grid.shape, transform=country._to_map(grid), fill=0, dtype="uint8") > 0


def stations(grid, pack) -> tuple[np.ndarray, np.ndarray]:
    """(bare, built): the ground round each of the pack's STATIONS (name, longitude, latitude[, metres across
    the bare ground's half])."""
    ns, ew = grid.pixel_metres()
    bare = np.zeros(grid.shape, bool)
    built = np.zeros(grid.shape, bool)
    for station in pack.STATIONS:
        lon, lat = station[1], station[2]
        reach = station[3] if len(station) > 3 else STATION_M
        if not grid.holds(lon, lat):
            continue
        j, i = int(grid.rows_of(lat) + 0.5), int(grid.columns_of(lon) + 0.5)
        across = ew[j]
        dj, di = int(reach / ns) + 1, int(reach / across) + 1
        rows = slice(max(j - dj, 0), j + dj + 1)
        cols = slice(max(i - di, 0), i + di + 1)
        y = (np.arange(rows.start, rows.stop) - j)[:, None] * ns
        x = (np.arange(cols.start, cols.stop) - i)[None, :] * across
        far = np.hypot(x, y)
        bare[rows, cols] |= far <= reach
        built[rows, cols] |= far <= max(reach * 0.5, 0.6 * ns)
    return bare, built


def ground(grid, work: str, metres: np.ndarray, pack) -> tuple[np.ndarray, Cover]:
    """The heights (the land's from Copernicus, the sea's from the tiles) and the land cover (see the top)."""
    land_m, land = copernicus(grid, work)
    metres = np.where(land, land_m, np.minimum(metres, -1.0)).astype(np.float32)
    del land_m
    print(f"land: {100.0 * land.mean():.1f} % of the map")
    slope = surfaces.slope_of(metres, grid)
    free = ice_free(grid, work, getattr(pack, "ICE_FREE_LEFT_OUT", ()))
    station_bare, built = stations(grid, pack)
    bare = land & (free | (slope >= pack.STEEP_BARE) | station_bare) & ~built
    print(f"ice-free outlines {100.0 * (free & land).sum() / land.sum():.1f} %, steep {100.0 * (land & (slope >= pack.STEEP_BARE) & ~free).sum() / land.sum():.1f} % more of the land")
    del slope, free, station_bare
    cover = Cover(grid.shape)
    cover.of[:] = 1
    kinds = cover.kinds
    cover.readings[kinds.index("mapped")] = 1
    for start in range(0, grid.height, BAND):
        rows = slice(start, min(start + BAND, grid.height))
        cover.readings[kinds.index("water"), rows] = ~land[rows]
        cover.readings[kinds.index("bare"), rows] = bare[rows]
        cover.readings[kinds.index("built"), rows] = land[rows] & built[rows]
        cover.readings[kinds.index("snow"), rows] = land[rows] & ~bare[rows] & ~built[rows]
    return metres, cover


def find(grid, work, cover, slope, pack):
    """The sand: in each of the pack's SAND_PATCHES (name, longitude, latitude, half width and half height in km),
    the bare ground gentler than SAND_STEEPEST. Nothing is a salt crust and nothing is dunes."""
    ns, ew = grid.pixel_metres()
    sand = np.zeros(grid.shape, bool)
    for name, lon, lat, half_w, half_h in pack.SAND_PATCHES:
        j, i = grid.rows_of(lat), grid.columns_of(lon)
        dj, di = int(half_h * 1000.0 / ns) + 1, int(half_w * 1000.0 / ew[int(j)]) + 1
        rows = slice(max(int(j) - dj, 0), min(int(j) + dj + 1, grid.height))
        cols = slice(max(int(i) - di, 0), min(int(i) + di + 1, grid.width))
        y = (np.arange(rows.start, rows.stop) - j)[:, None] * ns / (half_h * 1000.0)
        x = (np.arange(cols.start, cols.stop) - i)[None, :] * ew[rows][:, None] / (half_w * 1000.0)
        oval = x * x + y * y <= 1.0
        here = oval & (cover.share("bare", rows)[:, cols] >= 0.5) & (cover.share("built", rows)[:, cols] < 0.5) & (slope[rows, cols] < pack.SAND_STEEPEST)
        sand[rows, cols] |= here
        print(f"{name}: {int(here.sum())} pixels of sand")
    nothing = np.zeros(grid.shape, bool)
    return sand, nothing, nothing
