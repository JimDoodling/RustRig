"""Real heights for the map grid, from the public Terrain Tiles set (Mapzen "terrarium" tiles on AWS:
SRTM, GA and other sources, see https://github.com/tilezen/joerd/blob/master/docs/attribution.md)."""
import http.client
import math
import os
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor

import numpy as np
from PIL import Image

from grid import Grid

TILE_URL = "https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png"
TILE = 256
ZOOM = 8           # the zoom read unless the pack says another (its HEIGHT_ZOOM): about 600 m a tile pixel at the
                   # equator, finer toward the poles. Each zoom up halves that: 12 is about 36 m at Hawaii
SPIKE_M = 500.0    # further than this from all four of its neighbours, a tile pixel is a fault in the tiles
ONE_READING = 1.5  # tile pixels (by area) to the map's biggest pixel, up to which one reading a pixel will do


def _tile_x(lon, zoom):
    return (lon + 180.0) / 360.0 * 2 ** zoom


def _tile_y(lat, zoom):
    return (1.0 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2.0 * 2 ** zoom


def _fetch(job):
    url, path = job
    if not os.path.exists(path) or os.path.getsize(path) == 0:
        for attempt in range(5):  # the network drops a connection now and then over thousands of tiles
            try:
                with urllib.request.urlopen(url, timeout=60) as reply:
                    data = reply.read()
                break
            except (OSError, http.client.HTTPException):  # (a reply cut short is an HTTPException, not an OSError)
                if attempt == 4:
                    raise
                time.sleep(2 + 3 * attempt)
        with open(path + ".part", "wb") as out:
            out.write(data)
        os.replace(path + ".part", path)


def _span(centres: np.ndarray, step: float, to_tile) -> np.ndarray:
    """How many tile pixels each map pixel spans along one direction."""
    return np.abs(to_tile(centres + step * 0.5) - to_tile(centres - step * 0.5)) * TILE


def _readings(centres: np.ndarray, step: float, to_tile, first_tile: int, count: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Where along one direction each map pixel reads the tiles: `count` readings spread evenly across it.
    Returns (place in the mosaic, weight) of every reading: each (most readings, pixels)."""
    nth = np.arange(int(count.max()))[:, None]
    shift = np.where(nth < count, ((nth + 0.5) / count - 0.5) * step, 0.0)
    return (to_tile(centres + shift) - first_tile) * TILE - 0.5, ((nth < count) / count).astype(np.float32)


def _mend(mosaic: np.ndarray) -> int:
    """The tiles have the odd bad pixel, hundreds or thousands of metres off the ground about it (most along
    the joins of the surveys they were put together from). A pixel that stands more than SPIKE_M above all four
    of its neighbours, or lies that far below them all, takes their mean. Returns how many were mended."""
    mended = 0
    for _ in range(2):  # twice: some come in pairs
        for start in range(1, mosaic.shape[0] - 1, 1024):  # in bands, to keep memory down
            stop = min(start + 1024, mosaic.shape[0] - 1)
            inner = mosaic[start:stop, 1:-1]
            up, down, left, right = mosaic[start - 1:stop - 1, 1:-1], mosaic[start + 1:stop + 1, 1:-1], mosaic[start:stop, :-2], mosaic[start:stop, 2:]
            highest = np.maximum(np.maximum(up, down), np.maximum(left, right))
            lowest = np.minimum(np.minimum(up, down), np.minimum(left, right))
            bad = (inner - highest > SPIKE_M) | (lowest - inner > SPIKE_M)
            inner[bad] = ((up + down + left + right) * 0.25)[bad]
            mended += int(bad.sum())
    return mended


def load(grid: Grid, work: str, mend: bool, zoom: int = ZOOM) -> np.ndarray:
    """Heights in metres above sea level at every pixel of the grid (float32), read from the tiles of `zoom`;
    with `mend`, without the tiles' bad pixels."""
    folder = os.path.join(work, "tiles")
    os.makedirs(folder, exist_ok=True)
    tile_x = lambda lon: _tile_x(lon, zoom)
    tile_y = np.vectorize(lambda lat: _tile_y(lat, zoom))
    x0, x1 = int(tile_x(grid.west)), int(tile_x(grid.east))
    y0, y1 = int(tile_y(grid.north)), int(tile_y(grid.south))
    jobs = [(TILE_URL.format(z=zoom, x=x, y=y), os.path.join(folder, f"{zoom}_{x}_{y}.png"))
            for x in range(x0, x1 + 1) for y in range(y0, y1 + 1)]
    with ThreadPoolExecutor(16) as pool:
        list(pool.map(_fetch, jobs))

    mosaic = np.empty(((y1 - y0 + 1) * TILE, (x1 - x0 + 1) * TILE), np.float32)
    for x in range(x0, x1 + 1):
        for y in range(y0, y1 + 1):
            rgb = np.asarray(Image.open(os.path.join(folder, f"{zoom}_{x}_{y}.png")).convert("RGB"), np.float32)
            metres = rgb[..., 0] * 256.0 + rgb[..., 1] + rgb[..., 2] / 256.0 - 32768.0
            mosaic[(y - y0) * TILE:(y - y0 + 1) * TILE, (x - x0) * TILE:(x - x0 + 1) * TILE] = metres

    if mend:
        print(f"{_mend(mosaic)} bad pixels of the height tiles mended")

    # The tiles are in web mercator; the grid is in plain degrees. Columns line up with longitude in both,
    # rows do not, so the two directions are blended separately (bilinear at each reading).
    # A map as fine as the tiles takes one reading at each pixel's centre. A coarser one takes as many readings
    # as the tile pixels each of its own spans, so that none is passed over and the fine relief is averaged,
    # not picked from.
    tall, wide = (grid.north - grid.south) / grid.height, (grid.east - grid.west) / grid.width
    row_span, col_span = _span(grid.lat, tall, tile_y), _span(grid.lon, wide, tile_x)
    if row_span.max() * col_span.max() <= ONE_READING:
        row_span, col_span = np.ones_like(row_span), np.ones_like(col_span)
    rows, row_weight = _readings(grid.lat, tall, tile_y, y0, np.ceil(row_span))
    cols, col_weight = _readings(grid.lon, wide, tile_x, x0, np.ceil(col_span))
    r0 = np.clip(np.floor(rows).astype(int), 0, mosaic.shape[0] - 2)
    fr = (rows - r0).astype(np.float32)[..., None]
    c0 = np.clip(np.floor(cols).astype(int), 0, mosaic.shape[1] - 2)
    fc = (cols - c0).astype(np.float32)[:, None, :]
    out = np.zeros(grid.shape, np.float32)
    for start in range(0, grid.height, 512):  # in bands, to keep memory down
        band = slice(start, start + 512)
        down = np.zeros((len(grid.lat[band]), mosaic.shape[1]), np.float32)
        for at, part, weight in zip(r0[:, band], fr[:, band], row_weight[:, band]):
            down += (mosaic[at] * (1.0 - part) + mosaic[at + 1] * part) * weight[:, None]
        for at, part, weight in zip(c0, fc, col_weight):
            out[band] += (down[:, at] * (1.0 - part) + down[:, at + 1] * part) * weight
    return out


def encode(metres: np.ndarray) -> np.ndarray:
    """Terrain-RGB: height = (R * 65536 + G * 256 + B) * 0.1 - 10000 metres."""
    out = np.empty(metres.shape + (3,), np.uint8)
    for start in range(0, metres.shape[0], 512):  # in bands, to keep memory down
        band = slice(start, start + 512)
        code = np.rint((metres[band].astype(np.float64) + 10000.0) / 0.1).astype(np.uint32)
        out[band] = np.dstack([(code >> 16) & 255, (code >> 8) & 255, code & 255])
    return out


def decode(coded: np.ndarray) -> np.ndarray:
    """The heights a Terrain-RGB picture holds, in metres."""
    out = np.empty(coded.shape[:2], np.float64)
    for start in range(0, coded.shape[0], 512):
        band = coded[start:start + 512]
        steps = (band[..., 0].astype(np.uint32) << 16) | (band[..., 1].astype(np.uint32) << 8) | band[..., 2]
        out[start:start + 512] = steps * 0.1 - 10000.0
    return out
