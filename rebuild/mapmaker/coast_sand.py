"""Where the ground is sand, for a pack of wet, green islands (Japan) whose sand is nearly all on its coasts:
beaches and the belts of coastal dunes behind them. Nothing measures sand there, so it is found from what
WorldCover saw, read finely (some twenty readings to a map pixel):

  beaches    land touching the sea (within SHORE_PIXELS of it) that is at least BEACH_BARE bare and gently
             sloping. Bare ground there is a beach: rock shores and harbour concrete are bare too, and the
             rule takes some of them for sand (a sea wall is a pixel wide, a beach often less)
  dunes      the pack's DUNE_FIELDS, ovals drawn by hand round coastal dune fields known from general
             knowledge (Tottori and the like), in which ground at least DUNE_BARE bare is dunes, whatever
             its slope. Where pine has been planted over old dunes (most of Japan's dune coasts), the dunes
             are under forest and the rule leaves them as soil: that is what the driver would meet

What it misses: sand under pine or grass behind a beach, sand bars in rivers (WorldCover's bare gravel there
is not near the sea and stays rock or dirt), and beaches narrower than a fifth of a pixel."""
import numpy as np
from scipy import ndimage

import sand_guess
from grid import Grid
from landcover import Cover

SHORE_PIXELS = 1      # land this many pixels or fewer from the sea is shore
BEACH_BARE = 0.3      # of a shore pixel bare, for it to be a beach
BEACH_STEEPEST = 0.2  # rise over run across a pixel: a beach is gentler than this; steeper bare shore is rock
DUNE_BARE = 0.35      # of a pixel bare, inside a listed dune field
BAND = 1024


def _sea(cover: Cover, shape: tuple) -> np.ndarray:
    """Open water joined to the edge of the map, as surfaces.classify finds it."""
    wet = np.empty(shape, bool)
    for start in range(0, shape[0], BAND):
        rows = slice(start, min(start + BAND, shape[0]))
        wet[rows] = (cover.share("mapped", rows) < 0.5) | (cover.share("water", rows) >= 0.5)
    regions, count = ndimage.label(wet)
    at_edge = np.zeros(count + 1, bool)
    at_edge[np.concatenate([regions[0], regions[-1], regions[:, 0], regions[:, -1]])] = True
    at_edge[0] = False
    return at_edge[regions]


def find(grid: Grid, work: str, cover: Cover, slope: np.ndarray, pack) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    sea = _sea(cover, grid.shape)
    shore = ndimage.binary_dilation(sea, iterations=SHORE_PIXELS) & ~sea
    del sea
    sand = np.zeros(grid.shape, bool)
    for start in range(0, grid.height, BAND):
        rows = slice(start, min(start + BAND, grid.height))
        sand[rows] = shore[rows] & (cover.share("bare", rows) >= BEACH_BARE) & (slope[rows] < BEACH_STEEPEST)
    del shore
    dunes = np.zeros(grid.shape, bool)
    bare = None
    for _, lon, lat, across_km, down_km in pack.DUNE_FIELDS:
        across = across_km / (sand_guess.KM_PER_DEGREE * np.cos(np.radians(lat)))
        down = down_km / sand_guess.KM_PER_DEGREE
        rows = slice(max(int(grid.rows_of(lat + down)), 0), int(grid.rows_of(lat - down)) + 2)
        columns = slice(max(int(grid.columns_of(lon - across)), 0), int(grid.columns_of(lon + across)) + 2)
        inside = ((grid.lon[None, columns] - lon) / across) ** 2 + ((grid.lat[rows, None] - lat) / down) ** 2 <= 1.0
        bare = cover.share("bare", rows)[:, columns]
        dunes[rows, columns] |= inside & (bare >= DUNE_BARE)
    sand |= dunes
    return sand, np.zeros(grid.shape, bool), dunes
