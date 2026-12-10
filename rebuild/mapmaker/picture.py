"""The map the player looks at: the real ground's colour worked out from what covers it, shaded by the real
relief, with the sea darkening as it deepens. And the land map: the same ground colour with no light on it,
for the game to light itself when it draws the land beside a route. The colours are the pack's: one for each
kind of cover, which a pack may change from biome to biome (grass is not the same colour on the prairie
and on the tundra)."""
import numpy as np
from scipy import ndimage

import surfaces
from grid import Grid
from landcover import Cover

SALT = (226, 220, 208)
FRESH_WATER = (84, 150, 190)
SHALLOW_SEA, DEEP_SEA = (70, 128, 168), (22, 52, 92)
SEA_FROM_SHORE = (52, 104, 146)  # the sea seen across its surface
RELIEF = 9.0  # how much taller the relief is drawn than it is, so ranges read at continent scale
BIOME_BLEND = 8.0  # pixels of the land map over which one biome's colours run into the next's
BAND = 1024  # rows worked on at a time, to keep memory down
TINT_BLEND = 20.0  # map pixels over which one surface's tint runs into the next's, so no surface ends on a hard line
DUNE_BLEND = 60.0  # and the dunes': a sand sea fades out over several km, and a dune field put in by hand as an oval
DUNE_PATCHES = 96  # map pixels between the knots of the noise that makes a sand sea patchy, so it is not drawn as an oval


class Colours:
    """What each kind of cover looks like from above, at every map pixel."""

    def __init__(self, pack, regions: np.ndarray, biomes: list[str], shrink: int):
        """`regions` is the ecoregion of each pixel of the land map (`shrink` map pixels to one of its own),
        `biomes` the biome of each ecoregion."""
        self.cover, self.shrink = pack.COVER_COLOURS, shrink
        self.tint = {"dunes": pack.SURFACE_TINT["sand"], **pack.SURFACE_TINT}  # dunes look like sand unless the pack says otherwise
        self.by_biome = []  # (how much of the land about each land map pixel is the biome, its own colours)
        for biome, colours in pack.BIOME_COLOURS.items():
            here = np.isin(regions, [n for n, name in enumerate(biomes) if name == biome])
            self.by_biome.append((ndimage.gaussian_filter(here.astype(np.float32), BIOME_BLEND), colours))
        self.land = ndimage.gaussian_filter((regions > 0).astype(np.float32), BIOME_BLEND) if self.by_biome else None
        rows, columns = regions.shape[0] * shrink, regions.shape[1] * shrink
        knots = np.random.default_rng(7).random((rows // DUNE_PATCHES + 4, columns // DUNE_PATCHES + 4)).astype(np.float32)
        fine = np.random.default_rng(8).random((rows // (DUNE_PATCHES // 4) + 4, columns // (DUNE_PATCHES // 4) + 4)).astype(np.float32)
        self.knots = (knots, fine)

    def patchy(self, rows: slice, columns: int) -> np.ndarray:
        """0.1..1 over the map rows `rows`: how strongly a sand sea shows, in soft patches a few tens of km across."""
        out = 0.0
        for knots, every, weight in ((self.knots[0], DUNE_PATCHES, 0.7), (self.knots[1], DUNE_PATCHES // 4, 0.3)):
            y = (np.arange(rows.start, rows.stop, dtype=np.float32) / every)[:, None]
            x = (np.arange(columns, dtype=np.float32) / every)[None, :]
            out = out + weight * ndimage.map_coordinates(knots, np.broadcast_arrays(y, x), order=3, mode="nearest")
        return np.clip(0.1 + 0.9 * (out - 0.25) / 0.5, 0.1, 1.0)

    def of(self, kind: str, rows: slice, columns: int) -> np.ndarray:
        """The colour of `kind` over the map rows `rows`: one colour, or one for each pixel."""
        base = np.array(self.cover[kind], np.float32)
        changed = [(share, colours[kind]) for share, colours in self.by_biome if kind in colours]
        if not changed:
            return base
        coarse = slice(rows.start // self.shrink, -(-rows.stop // self.shrink))
        out = np.zeros(self.land[coarse].shape + (3,), np.float32)
        for share, colour in changed:
            out += (share[coarse] / np.maximum(self.land[coarse], 1e-3))[..., None] * (np.array(colour, np.float32) - base)
        out = (out + base).repeat(self.shrink, axis=0).repeat(self.shrink, axis=1)
        pad = ((0, max(rows.stop - rows.start - out.shape[0], 0)), (0, max(columns - out.shape[1], 0)), (0, 0))
        return np.pad(out, pad, mode="edge")[:rows.stop - rows.start, :columns]


def _bands(rows: int):
    return [slice(start, min(start + BAND, rows)) for start in range(0, rows, BAND)]


def _ground_colour(cover: Cover, surface: np.ndarray, colours: Colours, rows: slice) -> np.ndarray:
    """The colour of the land over the map rows `rows` with no light or shade on it (float, 0..255)."""
    whole, surface = surface, surface[rows]
    colour = np.zeros(surface.shape + (3,), np.float32)
    weight = np.zeros(surface.shape, np.float32)
    for kind in colours.cover:
        share = cover.share(kind, rows)
        colour += share[..., None] * colours.of(kind, rows, surface.shape[1])
        weight += share
    colour /= np.maximum(weight, 1e-3)[..., None]
    margin = int(3 * DUNE_BLEND)  # the tints are blurred, so they need the rows either side of the band
    wider = slice(max(rows.start - margin, 0), min(rows.stop + margin, whole.shape[0]))
    inner = slice(rows.start - wider.start, rows.stop - wider.start)
    for kind, (rgb, strength) in colours.tint.items():
        blend = DUNE_BLEND if kind == "dunes" else TINT_BLEND
        here = ndimage.gaussian_filter((whole[wider] == surfaces.NAMES.index(kind)).astype(np.float32), blend)[inner] * strength
        if kind == "dunes":
            here = here * colours.patchy(rows, surface.shape[1])
        colour += here[..., None] * (np.array(rgb, np.float32) - colour)
    salt = (surface == surfaces.MUD) & (cover.share("bare", rows) > 0.8)
    colour[salt] = SALT
    return colour


def land(cover: Cover, surface: np.ndarray, colours: Colours) -> np.ndarray:
    """The land map: ground colour, fresh water and sea, `colours.shrink` map pixels to each of its own."""
    shrink = colours.shrink
    high, wide = surface.shape[0] // shrink, surface.shape[1] // shrink
    out = np.empty((high, wide, 3), np.uint8)
    for rows in _bands(high * shrink):
        colour = _ground_colour(cover, surface, colours, rows)
        colour[surface[rows] == surfaces.WATER] = FRESH_WATER
        colour[surface[rows] == surfaces.SEA] = SEA_FROM_SHORE
        blocks = colour[:, :wide * shrink].reshape(-1, shrink, wide, shrink, 3)
        out[rows.start // shrink:rows.stop // shrink] = np.clip(np.rint(blocks.mean(axis=(1, 3))), 0, 255)
    return out


def render(grid: Grid, metres: np.ndarray, cover: Cover, surface: np.ndarray, colours: Colours) -> np.ndarray:
    ns, ew = grid.pixel_metres()
    light = np.array([-0.5, 0.5, 0.7]); light /= np.linalg.norm(light)  # from the north-west
    out = np.empty(grid.shape + (3,), np.uint8)
    for rows in _bands(grid.height):
        # the slope of each row needs the rows either side of it
        wider = slice(max(rows.start - 1, 0), min(rows.stop + 1, grid.height))
        inner = slice(rows.start - wider.start, rows.stop - wider.start)
        down, across = np.gradient(metres[wider])
        dzdy, dzdx = -down[inner] / ns * RELIEF, across[inner] / ew[rows, None] * RELIEF  # +y north, +x east, drawn taller than life
        shade = (-dzdx * light[0] - dzdy * light[1] + light[2]) / np.sqrt(dzdx ** 2 + dzdy ** 2 + 1.0)
        shade = np.clip(0.35 + 0.95 * shade, 0.25, 1.35)
        lit = _ground_colour(cover, surface, colours, rows) * shade[..., None]

        depth = (np.clip(-metres[rows] / 4000.0, 0.0, 1.0) ** 0.5)[..., None]
        sea = np.array(SHALLOW_SEA, np.float32) * (1.0 - depth) + np.array(DEEP_SEA, np.float32) * depth
        band = np.where((surface[rows] == surfaces.SEA)[..., None], sea, lit)
        band[surface[rows] == surfaces.WATER] = FRESH_WATER
        out[rows] = np.clip(band, 0, 255)
    return out
