"""Where the ground is likely sand, for a continent with no measurement of it. This is a guess from what is
measured (land cover, slope, ecoregion) and from general knowledge, not a reading of the ground as silica.py
is. Three kinds of ground are called sand:

  bare basin floors of the deserts: ground that is nearly all bare in an ecoregion of the pack's SAND_BIOMES,
      neither dead flat (that is a dry lake: crust over mud) nor as steep as an alluvial fan or a range. Sand
      sheets, low dunes and the sandy toes of fans are like this; so are some gravel plains and clay flats,
      which the guess wrongly takes for sand
  the pack's SAND_UNDER_COVER: ecoregions that are sand under their grass (the Nebraska Sand Hills): dunes
      that the grass holds still, so they are dune fields too
  the pack's DUNE_FIELDS: ovals drawn by hand round dune fields known from general knowledge, in which
      ground at least half bare is sand whatever its slope (big dunes are as steep as ranges at this scale,
      and gypsum dunes lie on dead flat basin floors). An oval is not the shape of a dune field: where
      everything around is bare too, the oval's own edge shows in the map

What it misses: sand under forest or scrub (the Atlantic coastal plain, Florida, the Great Lakes shores),
dune fields nobody listed, and beaches, which are narrower than a map pixel."""
import numpy as np

import country
import surfaces
from grid import Grid
from landcover import Cover

BASIN_BARE = 0.8         # of a desert pixel bare
BASIN_STEEPEST = 0.012   # above this a bare desert slope is a gravel fan or a range (rise over run)
DUNE_BARE = 0.5          # of a pixel bare, inside a listed dune field
KM_PER_DEGREE = 111.195  # of latitude


def find(grid: Grid, work: str, cover: Cover, slope: np.ndarray, pack) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Where the ground is likely sand, where bare dead flat ground is a dry lake (in the deserts, off the
    sand), and where the sand is a dune field (in the listed ovals steep ground is sand all the same)."""
    bare = cover["bare"]
    desert = country.within(grid, work, biomes=pack.SAND_BIOMES)
    sand = desert & (bare >= BASIN_BARE) & (slope >= surfaces.SALT_LAKE_SLOPE) & (slope < BASIN_STEEPEST)
    under_cover = (slope < surfaces.ROCK_SLOPE) & country.within(grid, work, names=pack.SAND_UNDER_COVER)
    sand |= under_cover
    dunes = np.zeros(grid.shape, bool)
    for _, lon, lat, across_km, down_km in pack.DUNE_FIELDS:
        dunes |= _oval(grid, lon, lat, across_km, down_km) & (bare >= DUNE_BARE)
    sand |= dunes
    # a pack's SALT_BIOMES are where dead flat bare ground is a dry lake too, though no sand is guessed there: the
    # salt flats of the Andean puna (Uyuni, Coipasa, Arizaro) lie in the montane grasslands, not the deserts
    salt = desert | country.within(grid, work, biomes=pack.SALT_BIOMES) if getattr(pack, "SALT_BIOMES", ()) else desert
    if hasattr(pack, "SALT_PANS"):  # a pack whose deserts are mostly gravel plains (the Sahara's regs and hamadas are dead
        # flat and bare too) lists its salt pans by hand: only there is dead flat bare ground a dry lake
        salt = np.zeros(grid.shape, bool)
        for _, lon, lat, across_km, down_km in pack.SALT_PANS:
            salt |= _oval(grid, lon, lat, across_km, down_km)
    return sand, salt & ~sand, dunes | under_cover


def _oval(grid: Grid, lon: float, lat: float, across_km: float, down_km: float) -> np.ndarray:
    """The map's pixels inside an oval this many km across and down from its middle (half widths)."""
    inside = np.zeros(grid.shape, bool)
    across = across_km / (KM_PER_DEGREE * np.cos(np.radians(lat)))  # the oval's half width and half height, in degrees
    down = down_km / KM_PER_DEGREE
    rows = slice(max(int(grid.rows_of(lat + down)), 0), max(int(grid.rows_of(lat - down)) + 2, 0))
    columns = slice(max(int(grid.columns_of(lon - across)), 0), max(int(grid.columns_of(lon + across)) + 2, 0))
    inside[rows, columns] = ((grid.lon[None, columns] - lon) / across) ** 2 + ((grid.lat[rows, None] - lat) / down) ** 2 <= 1.0
    return inside
