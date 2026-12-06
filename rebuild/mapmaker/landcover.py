"""What covers the ground at each map pixel, from ESA WorldCover 2021 (10 m land cover, CC BY 4.0,
(c) ESA WorldCover project 2021 / contains modified Copernicus Sentinel data). A map pixel is about 500 m
across, so each one gets the share of its area under each kind of cover, not a single class."""
import os
from concurrent.futures import ThreadPoolExecutor

import numpy as np
import rasterio

from grid import EAST, NORTH, SOUTH, WEST, Grid

URL = "/vsicurl/https://esa-worldcover.s3.eu-central-1.amazonaws.com/v200/2021/map/ESA_WorldCover_10m_2021_v200_{name}_Map.tif"
TILE_DEGREES = 3
READ = 2250  # pixels across a tile as read (its 1/16 overview: 160 m)
KINDS = {  # our name: WorldCover class codes
    "tree": (10,), "shrub": (20,), "grass": (30,), "crop": (40,), "built": (50,),
    "bare": (60,), "water": (80,), "wetland": (90, 95),
}


def _read(name):
    try:
        with rasterio.open(URL.format(name=name)) as tile:
            return tile.read(1, out_shape=(READ, READ))
    except rasterio.errors.RasterioIOError:
        return None  # no tile: open sea


def load(grid: Grid, work: str) -> dict[str, np.ndarray]:
    """Per kind, the share (0..1, float32) of every map pixel under it. "mapped" is the share WorldCover
    covers at all; where that is low the pixel is open sea."""
    cache = os.path.join(work, f"landcover_{grid.width}.npz")
    if os.path.exists(cache):
        return dict(np.load(cache))
    corners = [(lat, lon) for lat in range(int(SOUTH) - int(SOUTH) % TILE_DEGREES, int(NORTH), TILE_DEGREES)
               for lon in range(int(WEST) - int(WEST) % TILE_DEGREES, int(EAST), TILE_DEGREES)]
    names = [f"{'S' if lat < 0 else 'N'}{abs(lat):02d}E{lon:03d}" for lat, lon in corners]
    with rasterio.Env(GDAL_DISABLE_READDIR_ON_OPEN="EMPTY_DIR"), ThreadPoolExecutor(8) as pool:
        tiles = list(pool.map(_read, names))

    sums = {kind: np.zeros(grid.shape, np.float32) for kind in list(KINDS) + ["mapped"]}
    count = np.zeros(grid.shape, np.float32)
    step = TILE_DEGREES / READ
    for (lat, lon), tile in zip(corners, tiles):
        cols = np.rint(grid.columns_of(lon + (np.arange(READ) + 0.5) * step)).astype(int)
        rows = np.rint(grid.rows_of(lat + TILE_DEGREES - (np.arange(READ) + 0.5) * step)).astype(int)
        keep_c = (cols >= 0) & (cols < grid.width)
        keep_r = (rows >= 0) & (rows < grid.height)
        if not keep_c.any() or not keep_r.any():
            continue
        flat = (rows[keep_r][:, None] * grid.width + cols[keep_c][None, :]).ravel()
        size = grid.width * grid.height
        count += np.bincount(flat, minlength=size).reshape(grid.shape)
        if tile is None:
            continue
        tile = tile[keep_r][:, keep_c].ravel()
        sums["mapped"] += np.bincount(flat, weights=tile > 0, minlength=size).reshape(grid.shape)
        for kind, codes in KINDS.items():
            sums[kind] += np.bincount(flat, weights=np.isin(tile, codes), minlength=size).reshape(grid.shape)
    shares = {kind: (total / np.maximum(count, 1.0)).astype(np.float32) for kind, total in sums.items()}
    np.savez(cache, **shares)
    return shares
