"""Which of the game's surfaces each map pixel is, worked out from measurements: land cover (ESA WorldCover),
how steep the real ground is (the height map) and where the sand is (the pack says which module knows)."""
import numpy as np
from scipy import ndimage

from grid import Grid
from landcover import Cover

NAMES = ["sea", "water", "mud", "sand", "dirt", "rock", "ice", "dunes"]  # a pixel's value in the surface map is its place here
SEA, WATER, MUD, SAND, DIRT, ROCK, ICE, DUNES = range(8)  # new ones go on the end: maps already built keep their values

WATER_SHARE = 0.5        # of the pixel under open water
WETLAND_SHARE = 0.3      # under swamp or mangrove: mud
SALT_LAKE_BARE = 0.8     # a salt lake is bare,
SALT_LAKE_SLOPE = 0.004  # dead flat, and not sand: crust over mud
ROCK_SLOPE = 0.03        # real slope (rise over run across ~1 km) of range country
ICE_SHARE = 0.5          # under snow and ice the year round


def slope_of(metres: np.ndarray, grid: Grid) -> np.ndarray:
    ns, ew = grid.pixel_metres()
    down, across = np.gradient(metres)
    return np.hypot(down / ns, across / ew[:, None]).astype(np.float32)


def soil_on_slopes(slope: np.ndarray, cover: Cover, rule: dict) -> np.ndarray:
    """Where sloping ground keeps its soil, by a pack's rule: under forest (at least `forest` of the ground
    under trees) unless steeper than `forest_slope`, on grassed hills (at least `grass` under grass, crops or
    the moss and lichen of the tundra) unless steeper than `grass_slope`. Without this every hill is taken
    for bare range country."""
    green = cover["grass"] + cover["crop"] + cover["moss"]
    return ((cover["tree"] >= rule["forest"]) & (slope < rule["forest_slope"])) | ((green >= rule["grass"]) & (slope < rule["grass_slope"]))


def classify(slope: np.ndarray, cover: Cover, sand: np.ndarray, no_sand: np.ndarray, dunes: np.ndarray, soil: np.ndarray | None = None) -> np.ndarray:
    """`sand` is where the ground is sand; `no_sand` where it is surely not, so that bare flat ground is a
    crust; `dunes` where the land is a dune field: sand there is the dunes surface, and steep ground there is
    not taken for rock; `soil` where sloping ground is not rock."""
    wet = (cover["mapped"] < 0.5) | (cover["water"] >= WATER_SHARE)
    # the sea is the water joined to the edge of the map; any other water is a lake or a river
    regions, _ = ndimage.label(wet)
    edge = np.unique(np.concatenate([regions[0], regions[-1], regions[:, 0], regions[:, -1]]))
    sea = np.isin(regions, edge[edge > 0])

    first = np.full(slope.shape, DIRT, np.uint8)
    first[sand] = SAND
    rock = (slope >= ROCK_SLOPE) & ~dunes
    if soil is not None:
        rock &= ~soil
    first[rock] = ROCK
    salt_lake = (cover["bare"] >= SALT_LAKE_BARE) & (slope < SALT_LAKE_SLOPE) & no_sand
    first[salt_lake | (cover["wetland"] >= WETLAND_SHARE)] = MUD
    first[cover["snow"] >= ICE_SHARE] = ICE
    # a lone odd pixel is noise at this scale: each land pixel takes the commonest surface of the 3 x 3 around it
    out = np.empty_like(first)
    most = np.full(slope.shape, -1.0, np.float32)
    for kind in (MUD, SAND, DIRT, ROCK, ICE):
        votes = ndimage.uniform_filter((first == kind).astype(np.float32), 3)
        out[votes > most] = kind
        np.maximum(most, votes, out=most)
    # sand is dunes where most of the sand around it lies in a dune field. Told apart after the vote, in which
    # the two are one, so that marking dunes moves no edge between sand and anything else
    in_field = ndimage.uniform_filter(((first == SAND) & dunes).astype(np.float32), 3)
    out[(out == SAND) & (in_field >= 0.5 * most)] = DUNES
    out[wet] = WATER
    out[sea] = SEA
    return out
