"""What covers the ground at each map pixel, from ESA WorldCover 2021 (10 m land cover, CC BY 4.0,
(c) ESA WorldCover project 2021 / contains modified Copernicus Sentinel data). A map pixel is some hundreds
of metres across, so each one gets the share of its area under each kind of cover, not a single class."""
import os
from concurrent.futures import ThreadPoolExecutor

import numpy as np
import rasterio

from grid import Grid

URL = "/vsicurl/https://esa-worldcover.s3.eu-central-1.amazonaws.com/v200/2021/map/ESA_WorldCover_10m_2021_v200_{name}_Map.tif"
TILE_DEGREES = 3
READ = 2250  # pixels across a tile as read (its 1/16 overview: 160 m)
KINDS = {  # our name: WorldCover class codes
    "tree": (10,), "shrub": (20,), "grass": (30,), "crop": (40,), "built": (50,), "bare": (60,),
    "snow": (70,), "water": (80,), "wetland": (90, 95), "moss": (100,),
}


class Cover:
    """cover[kind] is the share (0..1, float32) of every map pixel under that kind; cover["mapped"] the
    share WorldCover covers at all (where that is low the pixel is open sea). Kept as the number of readings
    of each kind that fell in each pixel, which takes a quarter of the room."""

    def __init__(self, shape: tuple[int, int]):
        self.kinds = list(KINDS) + ["mapped"]
        self.readings = np.zeros((len(self.kinds),) + shape, np.uint8)
        self.of = np.zeros(shape, np.uint8)

    def __getitem__(self, kind: str) -> np.ndarray:
        return self.share(kind, slice(None))

    def share(self, kind: str, rows: slice) -> np.ndarray:
        """cover[kind] for some rows of the map only."""
        return self.readings[self.kinds.index(kind), rows].astype(np.float32) / np.maximum(self.of[rows].astype(np.float32), 1.0)


def _read(job):
    """One tile as an array of class codes, kept in the work folder; None where there is no tile (open sea)."""
    name, folder = job
    path, no_tile = os.path.join(folder, name + ".npy"), os.path.join(folder, name + ".sea")
    if os.path.exists(path):
        return np.load(path)
    if os.path.exists(no_tile):
        return None
    try:
        with rasterio.open(URL.format(name=name)) as tile:
            data = tile.read(1, out_shape=(READ, READ))
    except rasterio.errors.RasterioIOError as error:
        if "404" not in str(error):
            raise
        open(no_tile, "w").close()
        return None
    np.save(path + ".part", data)
    os.replace(path + ".part.npy", path)
    return data


def load(grid: Grid, work: str) -> Cover:
    folder = os.path.join(work, "worldcover")
    os.makedirs(folder, exist_ok=True)
    floor = lambda degrees: int(degrees // TILE_DEGREES) * TILE_DEGREES
    corners = [(lat, lon) for lat in range(floor(grid.south), int(np.ceil(grid.north)), TILE_DEGREES)
               for lon in range(floor(grid.west), int(np.ceil(grid.east)), TILE_DEGREES)]
    names = [f"{'S' if lat < 0 else 'N'}{abs(lat):02d}{'W' if lon < 0 else 'E'}{abs(lon):03d}" for lat, lon in corners]
    with rasterio.Env(GDAL_DISABLE_READDIR_ON_OPEN="EMPTY_DIR"), ThreadPoolExecutor(8) as pool:
        tiles = list(pool.map(_read, [(name, folder) for name in names]))

    cover = Cover(grid.shape)
    kind_of = np.full(256, len(KINDS), np.intp)  # class code: place in cover.kinds; a code of no kind is only "mapped"
    for place, codes in enumerate(KINDS.values()):
        kind_of[list(codes)] = place
    step = TILE_DEGREES / READ
    for (lat, lon), tile in zip(corners, tiles):
        cols = np.rint(grid.columns_of(lon + (np.arange(READ) + 0.5) * step)).astype(int)
        rows = np.rint(grid.rows_of(lat + TILE_DEGREES - (np.arange(READ) + 0.5) * step)).astype(int)
        keep_c = (cols >= 0) & (cols < grid.width)
        keep_r = (rows >= 0) & (rows < grid.height)
        if not keep_c.any() or not keep_r.any():
            continue
        cols, rows = cols[keep_c], rows[keep_r]
        here = (slice(rows[0], rows[-1] + 1), slice(cols[0], cols[-1] + 1))  # the part of the map the tile covers
        high, wide = rows[-1] - rows[0] + 1, cols[-1] - cols[0] + 1
        flat = ((rows - rows[0])[:, None] * wide + (cols - cols[0])[None, :]).ravel()
        cover.of[here] += np.bincount(flat, minlength=high * wide).reshape(high, wide).astype(np.uint8)
        if tile is None:
            continue
        tile = tile[keep_r][:, keep_c].ravel()
        mapped = tile > 0
        kinds = len(cover.kinds)
        seen = np.bincount(flat[mapped] * kinds + kind_of[tile[mapped]], minlength=high * wide * kinds)
        seen = seen.reshape(high, wide, kinds).transpose(2, 0, 1)
        seen[-1] = seen.sum(axis=0)
        cover.readings[(slice(None),) + here] += seen.astype(np.uint8)
    return cover
