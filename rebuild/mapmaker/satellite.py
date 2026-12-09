"""The real colour of the ground, for a pack whose map is fine enough to show it: ESA WorldCover's Sentinel-2
composites (the median of the cloud-free pictures of 2021 at each 10 m pixel; red, green, blue and near
infrared as reflectance x 10000; CC BY 4.0, contains modified Copernicus Sentinel data), kept on disk as
1 degree tiles in the pack's SATELLITE_TILES folder. Each map pixel takes the mean of the readings that fall
in it. From that come the map the player looks at and the land map (see picture.py for what those are).

What is done to the colour, and why:

  holes    the composite has holes on land a few hundred metres across (no reading at all). Each takes the
           colour of the nearest land that was seen
  cloud    over the wet windward mountains the year had too few clear days, and the median kept thin white
           cloud and the dark shadows of cloud. This is looked for only on ground WorldCover maps as under
           plants (VEGETATED of the pixel), where the right answer is known to be green. There, blue light as
           strong as the red is haze: what there is of it over CLEAR_BLUE is taken off all three colours, which
           keeps the ground's own pattern under thin cloud. Where it was thick (over THICK_HAZE), or the
           ground is as dark in the near infrared as only shadow makes plants (under SHADOW_INFRARED; this
           takes the deep shade of gulches too), the pixel takes the mean colour of the clear plant cover
           about it, so a cloud becomes a smooth patch of forest colour with no detail in it. Cloud over towns,
           lava and bare ground is left as it is: nothing says what colour should be under it (the Kona
           airport keeps a few pale smudges)
  tone     reflectance is turned to a picture with one gain, one curve and a lift in colourfulness for the
           whole map (GAIN, CURVE, COLOURFUL), chosen by eye so forest, grass and lava sit near the colours
           the other packs' maps give them. A judgement, not a measurement
  the sea  is the builder's own depth colour (picture.py), since the composite stops a few kilometres out
           and its deep water is grey with sun glint. Where the composite shows shallow water over reef and
           sand (green well brighter than red) the sea keeps the composite's turquoise, by an amount that
           runs smoothly to nothing as that fades
  sand     where the surface map has sand the colour is pulled toward the pack's SAND_TINT, so a beach
           narrower than a pixel still shows; less so where the ground is dark, so black sand stays dark
  relief   the composite carries the sun's own light and shade (from the south-east, mid morning). The map
           adds a gentle shade from the heights, lit from the north-west like the other packs' maps; the land
           map adds none, though the composite's own shade is in it"""
import os

import numpy as np
from scipy import ndimage

import fine_tiles
import picture
import surfaces
from grid import Grid
from landcover import Cover

RED, GREEN, BLUE, INFRARED, READINGS = range(5)
FULL = 10000.0  # the composite's number for a surface that sends back all the light that falls on it
BAND = 128      # map rows of the composite laid on the grid at a time, to keep memory down
ROWS = 512      # map rows coloured at a time,
HOLE = 12       # map pixels: a gap in the composite's sea no further than this from seen sea is filled from it
ROUND = 48      # and how many more are read either side of them, for what looks at a pixel's surroundings

PLANT_COVER = ("tree", "shrub", "grass", "wetland", "moss")
VEGETATED = 0.7         # of a pixel under plants, for cloud to be looked for on it
CLEAR_BLUE = 0.045      # blue light a clear pixel of plant cover sends back, at most (forest measures 0.03 to 0.04)
WHITE = 0.9             # blue over red, from which the light is white enough to be haze (dry grass measures 0.65)
THICK_HAZE = 0.05       # haze over which nothing of the ground is to be trusted
SHADOW_INFRARED = 0.10  # plants darker than this in the near infrared are in shadow (in the open they measure 0.2 to 0.5)
MEND_ROUND = 6.0        # pixels (the blur's sigma) round a spoiled pixel that its new colour is the mean of
GAIN, CURVE = 2.3, 2.0  # shown = (reflectance x GAIN) ^ (1 / CURVE)
COLOURFUL = 1.3         # how far each colour is pushed from the pixel's grey (1.45 made the red dirt of the dry sides neon, 1.15 left the forest dull)
REEF_FROM, REEF_FULL = 0.012, 0.03  # green less red (reflectance): the open sea measures 0.003 to 0.010, water over reef 0.02 to 0.09
SAND_DARK, SAND_PALE = 60.0, 130.0  # shown brightness (0..255) below which sand gets no tint, and from which it gets all of it
RELIEF = 0.55           # how strongly the heights shade the map: 0 none, 1 as a matt surface in that light would be


def load(grid: Grid, work: str, folder: str, per_degree: int = fine_tiles.PER_DEGREE) -> str:
    """The file that holds (rows, columns, 5) of whole numbers: the mean red, green, blue and near infrared of
    the composite's readings in each map pixel, and how many readings there were (0: none, and the colours are
    0 too). Worked out once and kept in the work folder; read some rows of it with `rows_of`. With
    `per_degree` less than the composite's own, its smaller copies are fetched over the network (see fine_tiles.fetch)."""
    kept = os.path.join(work, "satellite", f"{grid.west}_{grid.east}_{grid.north}_{grid.south}_{grid.width}.npy")
    if per_degree != fine_tiles.PER_DEGREE and not os.path.exists(kept):
        fine_tiles.fetch(grid, os.path.join(work, folder), per_degree)
    if not os.path.exists(kept):
        os.makedirs(os.path.dirname(kept), exist_ok=True)
        tiles = fine_tiles.Tiles(os.path.join(work, folder), 1, 4, per_degree)
        first_row, first_column, rows, columns = fine_tiles.box(grid, per_degree)
        # the map row and column each 10 m row and column falls in (by its centre)
        map_row = np.rint(grid.rows_of(90.0 - (first_row + np.arange(rows) + 0.5) / per_degree)).astype(np.int64)
        map_column = np.rint(grid.columns_of((first_column + np.arange(columns) + 0.5) / per_degree - 180.0)).astype(np.int64)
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
    return kept


def rows_of(kept: str, rows: slice) -> np.ndarray:
    """Some rows of the file `load` keeps, as numbers with a fraction (the file is let go of again at once)."""
    return np.load(kept, mmap_mode="r")[rows].astype(np.float32)


def _rows(height: int):
    return [slice(start, min(start + ROWS, height)) for start in range(0, height, ROWS)]


def _shown(reflectance: np.ndarray) -> np.ndarray:
    """Reflectance (.., 3) as the colour drawn (0..255, float)."""
    shown = np.clip(reflectance * GAIN, 0.0, 1.0) ** (1.0 / CURVE) * 255.0
    grey = shown.mean(axis=-1, keepdims=True)
    return np.clip(grey + (shown - grey) * COLOURFUL, 0.0, 255.0)


def ground(kept: str, cover: Cover, surface: np.ndarray, sand_tint: tuple, reef_reach: float | None = None) -> tuple[np.ndarray, np.ndarray]:
    """The colour drawn for every map pixel with no light or shade added (rows, columns, 3; 0..255), and how
    much of it the sea keeps; `kept` is the file `load` gives (rows, columns; 0..255: nothing but over reef and sand shallows)."""
    high, wide = surface.shape
    colour, reef = np.empty((high, wide, 3), np.uint8), np.empty((high, wide), np.uint8)
    for rows in _rows(high):
        wider = slice(max(rows.start - ROUND, 0), min(rows.stop + ROUND, high))
        inner = slice(rows.start - wider.start, rows.stop - wider.start)
        block = rows_of(kept, wider)
        seen = block[..., READINGS] > 0
        light = block[..., :INFRARED + 1] / FULL
        dry = surface[wider] != surfaces.SEA
        # holes: the nearest land that was seen; and for a hole in the sea near seen sea, the nearest of that
        for kind in (dry, ~dry):
            if (kind & ~seen).any() and (kind & seen).any():
                far, nearest = ndimage.distance_transform_edt(~(kind & seen), return_indices=True)
                hole = kind & ~seen & (far <= HOLE if kind is not dry else True)
                light[hole] = light[nearest[0][hole], nearest[1][hole]]
                seen |= hole
        # cloud and its shadow, over plant cover
        plants = sum(cover.share(kind, wider) for kind in PLANT_COVER) >= VEGETATED
        plants &= dry & (surface[wider] != surfaces.WATER)
        red, blue, infrared = light[..., RED], light[..., BLUE], light[..., INFRARED]
        haze = np.where(plants & (blue >= WHITE * red), np.maximum(blue - CLEAR_BLUE, 0.0), 0.0)
        light[..., :INFRARED] = np.maximum(light[..., :INFRARED] - haze[..., None], 0.004)
        spoiled = plants & ((haze > THICK_HAZE) | (infrared < SHADOW_INFRARED))
        if spoiled.any():
            clear = (plants & ~spoiled).astype(np.float32)
            weight = ndimage.gaussian_filter(clear, MEND_ROUND)
            mend = spoiled & (weight > 0.02)
            for band in (RED, GREEN, BLUE):
                about = ndimage.gaussian_filter(light[..., band] * clear, MEND_ROUND)
                light[..., band][mend] = about[mend] / weight[mend]
        shown = _shown(light[..., :INFRARED])
        # sand shows through, more where the ground is pale
        sand = surface[wider] == surfaces.SAND
        strength = sand_tint[1] * np.clip((shown[sand].mean(axis=-1) - SAND_DARK) / (SAND_PALE - SAND_DARK), 0.0, 1.0)[:, None]
        shown[sand] = shown[sand] * (1.0 - strength) + np.array(sand_tint[0], np.float32) * strength
        shallow = np.clip((light[..., GREEN] - light[..., RED] - REEF_FROM) / (REEF_FULL - REEF_FROM), 0.0, 1.0) * (seen & ~dry)
        shallow = ndimage.gaussian_filter(shallow, 1.5) * (seen & ~dry)
        if reef_reach is not None:  # a pack may keep the composite's sea colour only this many pixels from land, fading out to
            # there: off long open coasts (Japan's) the composite's own coastal water ends in square steps, and its silt
            # plumes read as reef
            far = ndimage.distance_transform_edt(~dry)
            shallow *= np.clip(1.0 - far / reef_reach, 0.0, 1.0)
        colour[rows] = np.rint(shown[inner])
        reef[rows] = np.rint(shallow[inner] * 255.0)
    return colour, reef


def land(surface: np.ndarray, colour: np.ndarray, shrink: int) -> np.ndarray:
    """The land map: ground colour, fresh water and sea, `shrink` map pixels to each of its own."""
    high, wide = surface.shape[0] // shrink, surface.shape[1] // shrink
    out = np.empty((high, wide, 3), np.uint8)
    for rows in _rows(high * shrink):
        band = colour[rows].astype(np.float32)
        band[surface[rows] == surfaces.WATER] = picture.FRESH_WATER
        band[surface[rows] == surfaces.SEA] = picture.SEA_FROM_SHORE
        blocks = band[:, :wide * shrink].reshape(-1, shrink, wide, shrink, 3)
        out[rows.start // shrink:rows.stop // shrink] = np.clip(np.rint(blocks.mean(axis=(1, 3))), 0, 255)
    return out


def render(grid: Grid, metres: np.ndarray, sea_floor: np.ndarray, surface: np.ndarray, colour: np.ndarray, reef: np.ndarray) -> np.ndarray:
    """The map the player looks at. `metres` shades the land; `sea_floor` (heights too) colours the sea."""
    ns, ew = grid.pixel_metres()
    sun = np.array([-0.5, 0.5, 0.7]); sun /= np.linalg.norm(sun)  # from the north-west, as on the other packs' maps
    out = np.empty(grid.shape + (3,), np.uint8)
    for rows in _rows(grid.height):
        wider = slice(max(rows.start - 1, 0), min(rows.stop + 1, grid.height))  # the slope of each row needs the rows either side of it
        inner = slice(rows.start - wider.start, rows.stop - wider.start)
        down, across = np.gradient(metres[wider])
        dzdy, dzdx = -down[inner] / ns, across[inner] / ew[rows, None]  # +y north, +x east
        lit = (-dzdx * sun[0] - dzdy * sun[1] + sun[2]) / np.sqrt(dzdx ** 2 + dzdy ** 2 + 1.0)
        shade = np.clip(1.0 + RELIEF * (lit / sun[2] - 1.0), 0.55, 1.3)
        sea = surface[rows] == surfaces.SEA
        shade[sea | (surface[rows] == surfaces.WATER)] = 1.0
        band = colour[rows] * shade[..., None]
        depth = (np.clip(-sea_floor[rows] / 4000.0, 0.0, 1.0) ** 0.5)[..., None]
        deep = np.array(picture.SHALLOW_SEA, np.float32) * (1.0 - depth) + np.array(picture.DEEP_SEA, np.float32) * depth
        keep = (reef[rows] / 255.0)[..., None]
        out[rows] = np.clip(np.where(sea[..., None], deep * (1.0 - keep) + band * keep, band), 0, 255)
    return out
