"""The real colour of the ground, for a pack whose map is fine enough to show it: ESA WorldCover's Sentinel-2
composites (the median of the cloud-free pictures of 2021 at each 10 m pixel; red, green, blue and near
infrared as reflectance x 10000; CC BY 4.0, contains modified Copernicus Sentinel data), kept on disk as
1 degree tiles in the pack's SATELLITE_TILES folder. Each map pixel takes the mean of the readings that fall
in it. The composite stops a little way out to sea and has the odd hole on land: there it has no reading."""
import os

import numpy as np

import fine_tiles
from grid import Grid

RED, GREEN, BLUE, INFRARED, READINGS = range(5)
FULL = 10000.0  # the composite's number for a surface that sends back all the light that falls on it
BAND = 128      # map rows worked on at a time, to keep memory down


def load(grid: Grid, work: str, folder: str) -> np.ndarray:
    """(rows, columns, 5) of whole numbers: the mean red, green, blue and near infrared of the composite's
    readings in each map pixel, and how many readings there were (0: none, and the colours are 0 too). Worked
    out once and kept in the work folder, and handed back as a file read from disk as it is needed, so it
    costs next to no memory."""
    kept = os.path.join(work, "satellite", f"{grid.west}_{grid.east}_{grid.north}_{grid.south}_{grid.width}.npy")
    if not os.path.exists(kept):
        os.makedirs(os.path.dirname(kept), exist_ok=True)
        tiles = fine_tiles.Tiles(os.path.join(work, folder), 1, 4)
        first_row, first_column, rows, columns = fine_tiles.box(grid)
        # the map row and column each 10 m row and column falls in (by its centre)
        map_row = np.rint(grid.rows_of(90.0 - (first_row + np.arange(rows) + 0.5) / fine_tiles.PER_DEGREE)).astype(np.int64)
        map_column = np.rint(grid.columns_of((first_column + np.arange(columns) + 0.5) / fine_tiles.PER_DEGREE - 180.0)).astype(np.int64)
        inside = (map_column >= 0) & (map_column < grid.width)
        out = np.lib.format.open_memmap(kept + ".part", "w+", np.uint16, grid.shape + (5,))
        for start in range(0, grid.height, BAND):
            stop = min(start + BAND, grid.height)
            a, b = np.searchsorted(map_row, [start, stop])
            block = tiles.read(first_row + a, first_column, b - a, columns)[:, :, inside]
            seen = block.any(axis=0)
            flat = ((map_row[a:b] - start)[:, None] * grid.width + map_column[inside][None, :])[seen]
            readings = np.bincount(flat, minlength=(stop - start) * grid.width)
            for band in range(4):
                total = np.bincount(flat, weights=block[band][seen], minlength=len(readings))
                out[start:stop, :, band] = np.rint(total / np.maximum(readings, 1)).reshape(stop - start, grid.width)
            out[start:stop, :, READINGS] = readings.reshape(stop - start, grid.width)
        out.flush()
        del out
        os.replace(kept + ".part", kept)
    return np.load(kept, mmap_mode="r")
