"""How sandy the bare ground is at each map pixel, from the ASTER Geoscience Map of Australia "Silica index"
(CSIRO / Geoscience Australia, CC BY; thermal-infrared band ratio 13/10: high where the surface is quartz
sand). It is the one continent-wide measurement that tells sand from clay plains. It does not tell a dune field
from a sand plain: the pack lists the ecoregions that are dune country (DUNE_REGIONS), and the sand in those is dunes."""
import os
import re
import urllib.request
from concurrent.futures import ThreadPoolExecutor

import numpy as np
import rasterio

import country
import surfaces
from grid import Grid

SAND = 90.0     # the index of the dune fields and sand plains
NO_SAND = 60.0  # below this the ground is surely something else
BUCKET = "https://dea-public-data.s3.ap-southeast-2.amazonaws.com"
FOLDER = "ASTER_Geoscience_Map_of_Australia/Silica_Index/"
SHRINK = 4  # read each sheet's 1/4 overview (about 120 m)


def _read(key):
    with rasterio.open(f"/vsicurl/{BUCKET}/{key}") as sheet:
        data = sheet.read(1, out_shape=(sheet.height // SHRINK, sheet.width // SHRINK))
        return data, sheet.bounds


def find(grid: Grid, work: str, cover, slope: np.ndarray, pack) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Where the ground is sand, where it surely is not, and where the sand is a dune field: in the pack's
    dune country, unless it is steep (a steep reading of quartz is taken for a range, there as anywhere)."""
    index = load(grid, work)
    sand = index >= SAND
    dunes = sand & (slope < surfaces.ROCK_SLOPE) & country.within(grid, work, names=pack.DUNE_REGIONS)
    return sand, index < NO_SAND, dunes


def load(grid: Grid, work: str) -> np.ndarray:
    """Silica index 1..255 averaged over each map pixel (float32); 0 where ASTER has no reading."""
    cache = os.path.join(work, f"silica_{grid.width}.npy")
    if os.path.exists(cache):
        return np.load(cache)
    with urllib.request.urlopen(f"{BUCKET}/?prefix={FOLDER}&max-keys=1000", timeout=60) as reply:
        keys = re.findall(r"<Key>([^<]+\.tif)</Key>", reply.read().decode())
    with rasterio.Env(GDAL_DISABLE_READDIR_ON_OPEN="EMPTY_DIR"), ThreadPoolExecutor(8) as pool:
        sheets = list(pool.map(_read, keys))

    size = grid.width * grid.height
    total = np.zeros(size, np.float64)
    count = np.zeros(size, np.float64)
    for data, bounds in sheets:
        height, width = data.shape
        cols = np.rint(grid.columns_of(bounds.left + (np.arange(width) + 0.5) * (bounds.right - bounds.left) / width)).astype(int)
        rows = np.rint(grid.rows_of(bounds.top - (np.arange(height) + 0.5) * (bounds.top - bounds.bottom) / height)).astype(int)
        keep_c = (cols >= 0) & (cols < grid.width)
        keep_r = (rows >= 0) & (rows < grid.height)
        flat = (rows[keep_r][:, None] * grid.width + cols[keep_c][None, :]).ravel()
        values = data[keep_r][:, keep_c].ravel().astype(np.float64)
        total += np.bincount(flat, weights=values, minlength=size)
        count += np.bincount(flat, weights=values > 0, minlength=size)
    out = (total / np.maximum(count, 1.0)).reshape(grid.shape).astype(np.float32)
    np.save(cache, out)
    return out
