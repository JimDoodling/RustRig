"""ESA's 10 m tiles read from a folder on disk as if they were one picture of the world. WorldCover's land cover
(3 degree tiles) and its Sentinel-2 composites (1 degree tiles) share one grid: 12000 pixels to a degree, a
pixel about 9.3 m from north to south. A place in that grid is (row, column): row 0 at the north pole,
column 0 at 180 W. Where there is no tile on disk (open sea) every reading is 0, which both sets use for
"no data".

A pack whose map is coarser than that (Japan: some 150 m a pixel) need not keep the 10 m tiles: `fetch`
reads each 1 degree composite tile over the network at one of its own smaller sizes (the composite keeps
copies at a half, a quarter, an eighth and a sixteenth) and keeps that on disk instead, and the reader is
told how many pixels to a degree those copies have."""
import math
import os
from concurrent.futures import ThreadPoolExecutor

import numpy as np
import rasterio
import rasterio.errors
import rasterio.transform
from rasterio.windows import Window

PER_DEGREE = 12000
os.environ.setdefault("GDAL_CACHEMAX", "128")  # MB the tile reader may keep of what it has read: its usual twentieth of the
# machine's memory is more than reading each block once needs


def rows_of(lat, per_degree: int = PER_DEGREE):
    """Fractional row of each latitude (a pixel's north edge is at a whole number)."""
    return (90.0 - np.asarray(lat, np.float64)) * per_degree


def columns_of(lon, per_degree: int = PER_DEGREE):
    return (np.asarray(lon, np.float64) + 180.0) * per_degree


class Tiles:
    def __init__(self, folder: str, tile_degrees: int, bands: int, per_degree: int = PER_DEGREE):
        self.folder, self.degrees, self.bands = folder, tile_degrees, bands
        self.across = tile_degrees * per_degree
        self.open = {}

    def _tile(self, down: int, along: int):
        """The tile `down` tiles from the north pole and `along` from 180 W, or None if it is not on disk."""
        if (down, along) not in self.open:
            lat, lon = 90 - (down + 1) * self.degrees, along * self.degrees - 180
            name = f"{'S' if lat < 0 else 'N'}{abs(lat):02d}{'W' if lon < 0 else 'E'}{abs(lon):03d}.tif"
            path = os.path.join(self.folder, name)
            self.open[(down, along)] = rasterio.open(path) if os.path.exists(path) else None
        return self.open[(down, along)]

    def read(self, row: int, column: int, high: int, wide: int) -> np.ndarray:
        """The (bands, high, wide) block whose north-west pixel is (row, column)."""
        out = None
        for down in range(row // self.across, (row + high - 1) // self.across + 1):
            for along in range(column // self.across, (column + wide - 1) // self.across + 1):
                tile = self._tile(down, along)
                if tile is None:
                    continue
                top, left = max(row, down * self.across), max(column, along * self.across)
                bottom, right = min(row + high, (down + 1) * self.across), min(column + wide, (along + 1) * self.across)
                part = tile.read(window=Window(left - along * self.across, top - down * self.across, right - left, bottom - top))
                if out is None:
                    out = np.zeros((self.bands, high, wide), part.dtype)
                out[:, top - row:bottom - row, left - column:right - column] = part
        return out if out is not None else np.zeros((self.bands, high, wide), np.uint8)


def box(grid, per_degree: int = PER_DEGREE) -> tuple[int, int, int, int]:
    """(first row, first column, rows, columns) of the 10 m pixels (or of copies `per_degree` to a degree) a map grid covers."""
    row, column = math.floor(rows_of(grid.north, per_degree)), math.floor(columns_of(grid.west, per_degree))
    return row, column, math.ceil(rows_of(grid.south, per_degree)) - row, math.ceil(columns_of(grid.east, per_degree)) - column


COMPOSITE = "/vsicurl/https://esa-worldcover-s2.s3.eu-central-1.amazonaws.com/rgbnir/2021/{band}/ESA_WorldCover_10m_2021_v200_{name}_S2RGBNIR.tif"


def _fetch_one(job):
    lat, lon, folder, per_degree = job
    name = f"{'S' if lat < 0 else 'N'}{abs(lat):02d}{'W' if lon < 0 else 'E'}{abs(lon):03d}"
    path, no_tile = os.path.join(folder, name + ".tif"), os.path.join(folder, name + ".sea")
    if os.path.exists(path) or os.path.exists(no_tile):
        return
    band = name[:3]  # the composite's folders are named by the tiles' south edge
    try:
        with rasterio.open(COMPOSITE.format(band=band, name=name)) as tile:
            data = tile.read(out_shape=(4, per_degree, per_degree))
    except rasterio.errors.RasterioIOError:
        open(no_tile, "w").close()  # no tile: open sea
        return
    profile = {"driver": "GTiff", "dtype": "uint16", "count": 4, "width": per_degree, "height": per_degree, "compress": "deflate",
               "crs": "EPSG:4326", "transform": rasterio.transform.from_bounds(lon, lat, lon + 1, lat + 1, per_degree, per_degree)}
    with rasterio.open(path + ".part", "w", **profile) as out:
        out.write(data)
    os.replace(path + ".part", path)


def fetch(grid, folder: str, per_degree: int) -> None:
    """Every 1 degree composite tile the map touches, `per_degree` pixels to a degree, into `folder`."""
    os.makedirs(folder, exist_ok=True)
    jobs = [(lat, lon, folder, per_degree) for lat in range(math.floor(grid.south), math.ceil(grid.north))
            for lon in range(math.floor(grid.west), math.ceil(grid.east))]
    with ThreadPoolExecutor(8) as pool:
        list(pool.map(_fetch_one, jobs))
