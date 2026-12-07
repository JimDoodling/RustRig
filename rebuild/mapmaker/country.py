"""What kind of country each pixel of the land map is, for deciding what grows there.

Three things are worked out here, all on the land map's grid (about 1 km a pixel):

  the ecoregion   which of the mapped ecoregions the pixel lies in, from Ecoregions 2017
                  (Dinerstein et al. 2017, (c) Resolve, CC BY 4.0): named regions such as
                  "Mitchell Grass Downs" or "Nebraska Sand Hills mixed grasslands"
  the creek lines how much land drains through the pixel, from the height map: water runs downhill from every
                  pixel to its lowest neighbour (hollows are filled level first, so it always finds a way
                  out), and a pixel that gathers a lot of land is a creek or a river, running or dry
  the coast       how near the sea is
"""
import heapq
import os
import urllib.request
import zipfile

import numba
import numpy as np
import rasterio.features
import rasterio.transform
import shapefile
from scipy import ndimage

import surfaces
from grid import Grid

SOURCE = "https://storage.googleapis.com/teow2016/Ecoregions2017.zip"
MOST_REGIONS = 255        # a region's number is one byte of the country map
CREEK_FROM_KM2 = 30.0     # land that must drain through a pixel before it counts as a creek line at all,
CREEK_FULL_KM2 = 30000.0  # and a river as big as the map shows (the value runs with the logarithm between)
BASIN_M = 12.0            # a hollow deeper than this is an inland basin, where water stops (metres)
COAST_KM = 12.0           # the coast value falls from 255 at the shore to 0 this far inland
RIVERS = "https://naturalearth.s3.amazonaws.com/10m_physical/{name}.zip"
RIVER_BIGGEST = 3         # Natural Earth's scalerank of the biggest rivers, which count as creek lines of 255,
RIVER_SMALLEST = 13       # and of the smallest it maps, which count as
RIVER_LEAST = 110         # this: still well over what makes a belt of river trees


def _to_map(grid: Grid):
    return rasterio.transform.from_bounds(grid.west, grid.south, grid.east, grid.north, grid.width, grid.height)


def _mapped_regions(work: str):
    """(what Ecoregions 2017 says of it, its shape) of every ecoregion in the world."""
    folder = os.path.join(work, "eco")
    path = os.path.join(folder, "Ecoregions2017")
    if not os.path.exists(path + ".shp"):
        os.makedirs(folder, exist_ok=True)
        packed = os.path.join(folder, "Ecoregions2017.zip")
        urllib.request.urlretrieve(SOURCE, packed)
        with zipfile.ZipFile(packed) as files:
            files.extractall(folder)
    reader = shapefile.Reader(path, encoding="latin-1")
    for number, record in enumerate(reader.iterRecords()):
        yield record.as_dict(), reader.shape(number)


def ecoregions(grid: Grid, land: np.ndarray, work: str, realms: tuple, left_out: tuple) -> tuple[np.ndarray, list[str], list[str]]:
    """The ecoregion of every land pixel as a place in the list of names (0 is "none": the sea), the list,
    and the biome of each name in it. The regions are those of `realms` that reach into the map, less
    those `left_out`; land in none of them takes the nearest."""
    found, biome_of = {}, {"none": ""}
    for row, shape in _mapped_regions(work):
        if row["REALM"] in realms and row["ECO_NAME"] not in left_out and grid.touches(shape.bbox):
            found[row["ECO_NAME"]] = shape.__geo_interface__
            biome_of[row["ECO_NAME"]] = row["BIOME_NAME"]
    names = ["none"] + sorted(found)
    if len(names) - 1 > MOST_REGIONS:
        raise SystemExit(f"{len(names) - 1} ecoregions reach into the map; the country map can number {MOST_REGIONS}")
    drawn = rasterio.features.rasterize(
        [(found[name], names.index(name)) for name in names[1:]], out_shape=grid.shape, transform=_to_map(grid), fill=0, dtype="uint8")
    # the regions' coastline and ours differ by a pixel here and there: such land takes the nearest region
    _, nearest = ndimage.distance_transform_edt(drawn == 0, return_indices=True)
    drawn = drawn[nearest[0], nearest[1]]
    drawn[~land] = 0
    return drawn, names, [biome_of[name] for name in names]


def within(grid: Grid, work: str, names: tuple = (), biomes: tuple = ()) -> np.ndarray:
    """Where the grid lies in any of the ecoregions named, or in any ecoregion of the biomes named."""
    shapes = [(shape.__geo_interface__, 1) for row, shape in _mapped_regions(work)
              if (row["ECO_NAME"] in names or row["BIOME_NAME"] in biomes) and grid.touches(shape.bbox)]
    return rasterio.features.rasterize(shapes, out_shape=grid.shape, transform=_to_map(grid), fill=0, dtype="uint8") > 0


def creek_lines(metres: np.ndarray, sea: np.ndarray, pixel_km2: np.ndarray, from_km2: float = CREEK_FROM_KM2, full_km2: float = CREEK_FULL_KM2) -> np.ndarray:
    """0 where no creek runs, up to 255 for the biggest rivers: see CREEK_FROM_KM2. A pack of small islands
    may say its own two sizes (its CREEK_KM2)."""
    order, toward = _drain(metres.astype(np.float64), sea)
    gathered = _gather(order, toward, np.broadcast_to(pixel_km2[:, None], metres.shape).astype(np.float64).ravel().copy())
    gathered = gathered.reshape(metres.shape)
    size = np.log(np.maximum(gathered, from_km2) / from_km2) / np.log(full_km2 / from_km2)
    out = np.clip(np.rint(size * 255.0), 0, 255).astype(np.uint8)
    out[sea] = 0
    return out


def mapped_rivers(grid: Grid, work: str, files: tuple) -> np.ndarray:
    """The rivers Natural Earth maps (its layers `files`), as creek lines: 255 for the biggest down to
    RIVER_LEAST. Flat country is where working creeks out from heights fails (the Cooper, the Diamantina and
    the Finke wander over plains with no fall the height map can show), and where a line of river trees
    matters most."""
    lines = []
    for name in files:
        folder = os.path.join(work, "rivers", name)
        if not os.path.exists(os.path.join(folder, name + ".shp")):
            os.makedirs(folder, exist_ok=True)
            packed = os.path.join(work, "rivers", name + ".zip")
            urllib.request.urlretrieve(RIVERS.format(name=name), packed)
            with zipfile.ZipFile(packed) as files_inside:
                files_inside.extractall(folder)
        reader = shapefile.Reader(os.path.join(folder, name), encoding="latin-1")
        for number, record in enumerate(reader.iterRecords()):
            shape = reader.shape(number)
            if not shape.points or not grid.touches(shape.bbox):  # a few rows of the table have no line
                continue
            rank = min(max(float(record.as_dict()["scalerank"]), RIVER_BIGGEST), RIVER_SMALLEST)
            size = 255 - (rank - RIVER_BIGGEST) / (RIVER_SMALLEST - RIVER_BIGGEST) * (255 - RIVER_LEAST)
            lines.append((shape.__geo_interface__, int(round(size))))
    lines.sort(key=lambda line: line[1])  # bigger rivers are drawn over smaller
    return rasterio.features.rasterize(lines, out_shape=grid.shape, transform=_to_map(grid), fill=0, dtype="uint8")


def coast(sea: np.ndarray, pixel_km: float, reach_km: float = COAST_KM) -> np.ndarray:
    """255 at the shore and on the sea, falling to 0 `reach_km` inland (COAST_KM unless the pack says its own)."""
    km = ndimage.distance_transform_edt(~sea) * pixel_km
    return np.clip(np.rint((1.0 - km / reach_km) * 255.0), 0, 255).astype(np.uint8)


def _drain(metres: np.ndarray, sea: np.ndarray) -> tuple[np.ndarray, np.ndarray]:
    """Flood the land from the sea upward (Barnes' priority flood): every pixel is reached from the lowest
    way out there is, and drains back along the way it was reached. Much dry inland country never drains to
    the sea: a hollow that would have to fill deeper than BASIN_M before it spilled is a basin in its own
    right (Lake Eyre, Lake Mackay), and water stops there. Returns the pixels in the order they were reached,
    and for each pixel the one it drains to (itself, where water stops)."""
    rows, columns = metres.shape
    _, _, level = _flood_from(metres, sea)
    stops = sea | (level.reshape(metres.shape) - metres > BASIN_M)
    order, toward, _ = _flood_from(metres, stops)
    return order, toward


def _flood_from(metres: np.ndarray, stops: np.ndarray) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    rows, columns = metres.shape
    toward = np.arange(rows * columns, dtype=np.int64)
    reached = stops.copy()
    edge = ndimage.binary_dilation(stops, np.ones((3, 3), bool)) & ~stops
    edge[0, :] |= ~stops[0, :]
    edge[-1, :] |= ~stops[-1, :]
    edge[:, 0] |= ~stops[:, 0]
    edge[:, -1] |= ~stops[:, -1]
    start = np.flatnonzero(edge)
    reached.ravel()[start] = True
    order = np.empty(int((~stops).sum()), np.int64)
    level = metres.ravel().copy()
    count = _flood(metres.ravel(), reached.ravel(), toward, start, order, level, rows, columns)
    return order[:count], toward, level


@numba.njit(cache=True)
def _flood(metres, reached, toward, start, order, level, rows, columns):
    heap = [(metres[start[0]], start[0])]
    for at in start[1:]:
        heapq.heappush(heap, (metres[at], at))
    count = 0
    while len(heap) > 0:
        here, at = heapq.heappop(heap)
        order[count] = at
        level[at] = here
        count += 1
        row, column = at // columns, at % columns
        for down in (-1, 0, 1):
            for across in (-1, 0, 1):
                r, c = row + down, column + across
                if (down == 0 and across == 0) or r < 0 or r >= rows or c < 0 or c >= columns:
                    continue
                other = r * columns + c
                if reached[other]:
                    continue
                reached[other] = True
                toward[other] = at
                # a hollow fills to the level of its lip, plus a hair so water still runs across the fill
                heapq.heappush(heap, (max(metres[other], here + 1e-4), other))
    return count


@numba.njit(cache=True)
def _gather(order, toward, area):
    for n in range(len(order) - 1, -1, -1):  # the last reached are the highest: hand each one's land downhill
        at = order[n]
        if toward[at] != at:
            area[toward[at]] += area[at]
    return area


def shrink(shares: np.ndarray, by: int) -> np.ndarray:
    """A map's pixels averaged `by` x `by` to the land map's grid."""
    rows, columns = shares.shape[0] // by, shares.shape[1] // by
    return shares[:rows * by, :columns * by].reshape(rows, by, columns, by).mean(axis=(1, 3))


def is_sea(surface: np.ndarray, by: int) -> np.ndarray:
    return shrink((surface == surfaces.SEA).astype(np.float32), by) > 0.5
