"""ESA's 10 m tiles read from a folder on disk as if they were one picture of the world. WorldCover's land cover
(3 degree tiles) and its Sentinel-2 composites (1 degree tiles) share one grid: 12000 pixels to a degree, a
pixel about 9.3 m from north to south. A place in that grid is (row, column): row 0 at the north pole,
column 0 at 180 W. Where there is no tile on disk (open sea) every reading is 0, which both sets use for
"no data"."""
import math
import os

import numpy as np
import rasterio
from rasterio.windows import Window

PER_DEGREE = 12000
os.environ.setdefault("GDAL_CACHEMAX", "128")  # MB the tile reader may keep of what it has read: its usual twentieth of the
# machine's memory is more than reading each block once needs


def rows_of(lat):
    """Fractional row of each latitude (a pixel's north edge is at a whole number)."""
    return (90.0 - np.asarray(lat, np.float64)) * PER_DEGREE


def columns_of(lon):
    return (np.asarray(lon, np.float64) + 180.0) * PER_DEGREE


class Tiles:
    def __init__(self, folder: str, tile_degrees: int, bands: int):
        self.folder, self.degrees, self.bands = folder, tile_degrees, bands
        self.across = tile_degrees * PER_DEGREE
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


def box(grid) -> tuple[int, int, int, int]:
    """(first row, first column, rows, columns) of the 10 m pixels a map grid covers."""
    row, column = math.floor(rows_of(grid.north)), math.floor(columns_of(grid.west))
    return row, column, math.ceil(rows_of(grid.south)) - row, math.ceil(columns_of(grid.east)) - column
