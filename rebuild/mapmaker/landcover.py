"""What covers the ground at each map pixel, from ESA WorldCover 2021 (10 m land cover, CC BY 4.0,
(c) ESA WorldCover project 2021 / contains modified Copernicus Sentinel data). A map pixel is some hundreds
of metres across, so each one gets the share of its area under each kind of cover, not a single class.
A pack whose map is much finer says how finely to read the tiles (its COVER_READ) and may keep whole tiles
on disk (its COVER_TILES) to be read in place of the network."""
import os
from concurrent.futures import ThreadPoolExecutor

import numpy as np
import rasterio
from rasterio.windows import Window

from grid import Grid

URL = "/vsicurl/https://esa-worldcover.s3.eu-central-1.amazonaws.com/v200/2021/map/ESA_WorldCover_10m_2021_v200_{name}_Map.tif"
TILE_DEGREES = 3
TILE = 36000  # pixels across a whole tile: 10 m
READ = 2250   # pixels across a tile as read unless the pack says otherwise (its 1/16 overview: 160 m)
BAND = 1024   # rows of a tile laid on the map at a time, to keep memory down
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
    """One tile over the network as an array of class codes `read` pixels across, kept in the work folder;
    None where there is no tile (open sea)."""
    name, folder, read = job
    kept = name if read == READ else f"{name}_{read}"
    path, no_tile = os.path.join(folder, kept + ".npy"), os.path.join(folder, name + ".sea")
    if os.path.exists(path):
        return np.load(path)
    if os.path.exists(no_tile):
        return None
    try:
        with rasterio.open(URL.format(name=name)) as tile:
            data = tile.read(1, out_shape=(read, read))
    except rasterio.errors.RasterioIOError as error:
        if "404" not in str(error):
            raise
        open(no_tile, "w").close()
        return None
    np.save(path + ".part", data)
    os.replace(path + ".part.npy", path)
    return data


def _rows_of(tile, read: int, first_row: int, rows: int, first_column: int, columns: int) -> np.ndarray:
    """Some rows of a tile, `read` pixels across the whole of it: of one held in memory, or of one open on disk."""
    if isinstance(tile, np.ndarray):
        return tile[first_row:first_row + rows, first_column:first_column + columns]
    finer = TILE / read
    window = Window(first_column * finer, first_row * finer, columns * finer, rows * finer)
    return tile.read(1, window=window, out_shape=(rows, columns))


def load(grid: Grid, work: str, read: int = READ, on_disk: str | None = None) -> Cover:
    """`read` is how many pixels across each tile is read; `on_disk` a folder holding whole tiles (<name>.tif),
    read in place of the network. A tile that is not there is still asked of the network, which knows the ones
    that do not exist (open sea)."""
    folder = os.path.join(work, "worldcover")
    os.makedirs(folder, exist_ok=True)
    if on_disk:  # whole tiles are read once, a band at a time: the reader need keep little of what it has read (MB;
        os.environ.setdefault("GDAL_CACHEMAX", "128")  # it would keep a twentieth of the machine's memory)
    floor = lambda degrees: int(degrees // TILE_DEGREES) * TILE_DEGREES
    corners = [(lat, lon) for lat in range(floor(grid.south), int(np.ceil(grid.north)), TILE_DEGREES)
               for lon in range(floor(grid.west), int(np.ceil(grid.east)), TILE_DEGREES)]
    names = [f"{'S' if lat < 0 else 'N'}{abs(lat):02d}{'W' if lon < 0 else 'E'}{abs(lon):03d}" for lat, lon in corners]
    held = {name: os.path.join(on_disk, name + ".tif") for name in names if on_disk and os.path.exists(os.path.join(on_disk, name + ".tif"))}
    with rasterio.Env(GDAL_DISABLE_READDIR_ON_OPEN="EMPTY_DIR"), ThreadPoolExecutor(8) as pool:
        tiles = list(pool.map(_read, [(name, folder, read) for name in names if name not in held]))
    tiles = dict(zip([name for name in names if name not in held], tiles))

    cover = Cover(grid.shape)
    kind_of = np.full(256, len(KINDS), np.intp)  # class code: place in cover.kinds; a code of no kind is only "mapped"
    for place, codes in enumerate(KINDS.values()):
        kind_of[list(codes)] = place
    kinds = len(cover.kinds)
    step = TILE_DEGREES / read
    for (lat, lon), name in zip(corners, names):
        cols = np.rint(grid.columns_of(lon + (np.arange(read) + 0.5) * step)).astype(int)
        rows = np.rint(grid.rows_of(lat + TILE_DEGREES - (np.arange(read) + 0.5) * step)).astype(int)
        keep_c = (cols >= 0) & (cols < grid.width)
        keep_r = (rows >= 0) & (rows < grid.height)
        if not keep_c.any() or not keep_r.any():
            continue
        first_row, first_column = int(np.argmax(keep_r)), int(np.argmax(keep_c))  # the kept rows and columns are one run
        cols, rows = cols[keep_c], rows[keep_r]
        tile = rasterio.open(held[name]) if name in held else tiles[name]
        wide = cols[-1] - cols[0] + 1
        across = slice(cols[0], cols[-1] + 1)
        for start in range(0, len(rows), BAND):
            some = rows[start:start + BAND]
            here = (slice(some[0], some[-1] + 1), across)  # the part of the map these rows of the tile cover
            high = some[-1] - some[0] + 1
            flat = ((some - some[0])[:, None] * wide + (cols - cols[0])[None, :]).ravel()
            cover.of[here] += np.bincount(flat, minlength=high * wide).reshape(high, wide).astype(np.uint8)
            if tile is None:
                continue
            codes = _rows_of(tile, read, first_row + start, len(some), first_column, len(cols)).ravel()
            mapped = codes > 0
            seen = np.bincount(flat[mapped] * kinds + kind_of[codes[mapped]], minlength=high * wide * kinds)
            seen = seen.reshape(high, wide, kinds).transpose(2, 0, 1)
            seen[-1] = seen.sum(axis=0)
            cover.readings[(slice(None),) + here] += seen.astype(np.uint8)
        if name in held:
            tile.close()
    return cover
