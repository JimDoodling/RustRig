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
BAND = 1024              # rows worked on at a time


def _in_bands(shape: tuple, of_rows) -> np.ndarray:
    """A yes-or-no map worked out BAND rows at a time (`of_rows` gives it for a slice of rows), to keep memory down."""
    out = np.empty(shape, bool)
    for start in range(0, shape[0], BAND):
        rows = slice(start, min(start + BAND, shape[0]))
        out[rows] = of_rows(rows)
    return out


def slope_of(metres: np.ndarray, grid: Grid) -> np.ndarray:
    ns, ew = grid.pixel_metres()
    out = np.empty(metres.shape, np.float32)
    for start in range(0, metres.shape[0], BAND):  # in bands, to keep memory down
        stop = min(start + BAND, metres.shape[0])
        wider = slice(max(start - 1, 0), min(stop + 1, metres.shape[0]))  # the slope of each row needs the rows either side of it
        inner = slice(start - wider.start, stop - wider.start)
        down, across = np.gradient(metres[wider])
        out[start:stop] = np.hypot(down[inner] / ns, across[inner] / ew[start:stop, None])
    return out


def soil_on_slopes(slope: np.ndarray, cover: Cover, rule: dict) -> np.ndarray:
    """Where sloping ground keeps its soil, by a pack's rule: under forest (at least `forest` of the ground
    under trees) unless steeper than `forest_slope`, on grassed hills (at least `grass` under grass, crops or
    the moss and lichen of the tundra) unless steeper than `grass_slope`. Without this every hill is taken
    for bare range country."""
    green = cover["grass"] + cover["crop"] + cover["moss"]
    return ((cover["tree"] >= rule["forest"]) & (slope < rule["forest_slope"])) | ((green >= rule["grass"]) & (slope < rule["grass_slope"]))


def seen_rock(slope: np.ndarray, cover: Cover, rule: dict) -> np.ndarray:
    """Where the ground is rock, by the rule of a pack whose map is fine enough to show single lava flows and
    cliffs (its ROCK): at least `bare` of the pixel bare, or steeper than `slope`. On such a map this takes
    the place of ROCK_SLOPE, which is a slope across a kilometre."""
    return _in_bands(slope.shape, lambda rows: (cover.share("bare", rows) >= rule["bare"]) | (slope[rows] >= rule["slope"]))


def real_lakes(wet: np.ndarray, sea: np.ndarray, metres: np.ndarray, rule: dict) -> np.ndarray:
    """Which of the water that is not the sea is a lake, by a pack's rule (its LAKES): WorldCover takes some
    black lava for water, in patches from one pixel to half a square kilometre. A real lake is level and
    not tiny: a body of at least `hectares`, the middle four fifths of whose heights lie within `level_m`."""
    bodies, count = ndimage.label(wet & ~sea)
    real = np.zeros(count + 1, bool)
    for number, place in enumerate(ndimage.find_objects(bodies), 1):
        here = bodies[place] == number
        low, high = np.percentile(metres[place][here], (10, 90))
        real[number] = here.sum() * rule["pixel_hectares"] >= rule["hectares"] and high - low <= rule["level_m"]
    return real[bodies]


def classify(slope: np.ndarray, cover: Cover, sand: np.ndarray, no_sand: np.ndarray, dunes: np.ndarray, soil: np.ndarray | None = None,
             rock: np.ndarray | None = None, sand_as_found: bool = False, lakes: tuple | None = None) -> np.ndarray:
    """`sand` is where the ground is sand; `no_sand` where it is surely not, so that bare flat ground is a
    crust; `dunes` where the land is a dune field: sand there is the dunes surface, and steep ground there is
    not taken for rock; `soil` where sloping ground is not rock. For a fine map: `rock` is where the ground is
    rock, in place of the slope rule; with `sand_as_found` the sand is just what was found (it was found at a
    finer scale than the map: a strip of it one pixel wide is a beach and not noise, and it is land even where
    WorldCover's own waterline, drawn up the beach, puts most of the pixel in the water); `lakes` is (the
    heights, a pack's rule) to tell lakes from lava by."""
    wet = _in_bands(slope.shape, lambda rows: (cover.share("mapped", rows) < 0.5) | (cover.share("water", rows) >= WATER_SHARE))
    if sand_as_found:
        wet &= ~sand
    # the sea is the water joined to the edge of the map; any other water is a lake or a river
    regions, count = ndimage.label(wet)
    at_edge = np.zeros(count + 1, bool)
    at_edge[np.concatenate([regions[0], regions[-1], regions[:, 0], regions[:, -1]])] = True
    at_edge[0] = False
    sea = at_edge[regions]
    del regions
    if lakes is not None:
        wet = sea | real_lakes(wet, sea, *lakes)

    first = np.full(slope.shape, DIRT, np.uint8)
    first[sand] = SAND
    if rock is not None:
        rock = rock & ~sand
    else:
        rock = (slope >= ROCK_SLOPE) & ~dunes
    if soil is not None:
        rock &= ~soil
    first[rock] = ROCK
    first[_in_bands(slope.shape, lambda rows: ((cover.share("bare", rows) >= SALT_LAKE_BARE) & (slope[rows] < SALT_LAKE_SLOPE) & no_sand[rows])
                    | (cover.share("wetland", rows) >= WETLAND_SHARE))] = MUD
    first[_in_bands(slope.shape, lambda rows: cover.share("snow", rows) >= ICE_SHARE)] = ICE
    # a lone odd pixel is noise at this scale: each land pixel takes the commonest surface of the 3 x 3 around it
    out = np.empty_like(first)
    for start in range(0, slope.shape[0], BAND):  # in bands, each with the row above and the row below it
        stop = min(start + BAND, slope.shape[0])
        wider = slice(max(start - 1, 0), min(stop + 1, slope.shape[0]))
        inner = slice(start - wider.start, stop - wider.start)
        most = np.full((stop - start, slope.shape[1]), -1.0, np.float32)
        for kind in (MUD, DIRT, ROCK, ICE) if sand_as_found else (MUD, SAND, DIRT, ROCK, ICE):
            votes = ndimage.uniform_filter((first[wider] == kind).astype(np.float32), 3)[inner]
            out[start:stop][votes > most] = kind
            np.maximum(most, votes, out=most)
        if not sand_as_found:
            # sand is dunes where most of the sand around it lies in a dune field. Told apart after the vote, in
            # which the two are one, so that marking dunes moves no edge between sand and anything else
            in_field = ndimage.uniform_filter(((first[wider] == SAND) & dunes[wider]).astype(np.float32), 3)[inner]
            band = out[start:stop]
            band[(band == SAND) & (in_field >= 0.5 * most)] = DUNES
    if sand_as_found:
        out[sand] = SAND
        out[sand & dunes] = DUNES
    out[wet] = WATER
    out[sea] = SEA
    return out
