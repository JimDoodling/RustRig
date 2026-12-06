"""Which of the game's surfaces each map pixel is, worked out from measurements:
land cover (ESA WorldCover), how steep the real ground is (the height map) and how sandy it is (ASTER silica)."""
import numpy as np
from scipy import ndimage

from grid import Grid

NAMES = ["sea", "water", "mud", "sand", "dirt", "rock"]  # a pixel's value in the surface map is its place here
SEA, WATER, MUD, SAND, DIRT, ROCK = range(6)

WATER_SHARE = 0.5        # of the pixel under open water
WETLAND_SHARE = 0.3      # under swamp or mangrove: mud
SALT_LAKE_BARE = 0.8     # a salt lake is bare,
SALT_LAKE_SLOPE = 0.004  # dead flat,
SALT_LAKE_SILICA = 60.0  # and not sand: crust over mud
ROCK_SLOPE = 0.03        # real slope (rise over run across ~1 km) of range country
SAND_SILICA = 90.0       # ASTER silica index of the dune fields and sand plains


def slope_of(metres: np.ndarray, grid: Grid) -> np.ndarray:
    ns, ew = grid.pixel_metres()
    down, across = np.gradient(metres)
    return np.hypot(down / ns, across / ew[:, None]).astype(np.float32)


def classify(grid: Grid, metres: np.ndarray, cover: dict[str, np.ndarray], silica: np.ndarray) -> np.ndarray:
    slope = slope_of(metres, grid)
    wet = (cover["mapped"] < 0.5) | (cover["water"] >= WATER_SHARE)
    # the sea is the water joined to the edge of the map; any other water is a lake or a river
    regions, _ = ndimage.label(wet)
    edge = np.unique(np.concatenate([regions[0], regions[-1], regions[:, 0], regions[:, -1]]))
    sea = np.isin(regions, edge[edge > 0])

    out = np.full(grid.shape, DIRT, np.uint8)
    out[silica >= SAND_SILICA] = SAND
    out[slope >= ROCK_SLOPE] = ROCK
    salt_lake = (cover["bare"] >= SALT_LAKE_BARE) & (slope < SALT_LAKE_SLOPE) & (silica < SALT_LAKE_SILICA)
    out[salt_lake | (cover["wetland"] >= WETLAND_SHARE)] = MUD
    # a lone odd pixel is noise at this scale: each land pixel takes the commonest surface of the 3 x 3 around it
    votes = np.stack([ndimage.uniform_filter((out == kind).astype(np.float32), 3) for kind in (MUD, SAND, DIRT, ROCK)])
    out = np.array([MUD, SAND, DIRT, ROCK], np.uint8)[votes.argmax(axis=0)]
    out[wet] = WATER
    out[sea] = SEA
    return out
