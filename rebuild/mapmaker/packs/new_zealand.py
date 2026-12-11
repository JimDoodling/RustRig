"""The New Zealand pack: the North Island (Te Ika-a-Māui), the South Island (Te Waipounamu), Stewart Island
(Rakiura) and the islands round them, from the Three Kings to Ruapuke. The Southern Alps and their glaciers, the
volcanoes of the Volcanic Plateau, Fiordland, the Canterbury Plains and the braided rivers, the Mackenzie Basin and
Central Otago, the kauri north and the dunes of Te Paki and Pouto. The box holds nothing but New Zealand: the
Chatham Islands (176.5 W), the Kermadecs and the subantarctic islands lie outside it. Every ecoregion that reaches the
land of the box is kept (10 of them). Like Japan's, the map is fine enough (139 m a pixel) to show the beaches: the
sand is found on the shore (see find)."""
from packs.new_zealand_names import BIG_WATERS, BY_HAND, CAPITALS, CREEKS, NAMES_LEFT_OUT, OTHER_KIND, RENAMED, TOWNS_FIRST, TOWNS_LEFT_OUT  # the hand lists of names

NAME = "New Zealand"
WEST, EAST = 166.0, 178.9  # from Fiordland's outer coast and the Solander Islands (166.9) to East Cape (178.55); the
# Chatham Islands (176.5 W) are 800 km further east, past the date line, and are left out
NORTH, SOUTH = -34.0, -47.6  # -34.0 takes in the Three Kings Islands (-34.15) and Cape Reinga (-34.43); -47.6 Stewart
# Island's south end (South Cape, -47.29) and the islets off it
WIDTH = 10320  # pixels across: the grid's pixels are square in degrees (grid.py). 12.9 by 13.6 degrees makes the height
# 10880 (exactly, and even, as the land map needs: the width a multiple of 129), 112.3 million pixels, under the Middle
# East's 119.7 million (the most the map builder's memory holds with the land cover read). The next step up, 10578 by
# 11152 (118.0 million), was left for the room it leaves the machine. A pixel is 139 m north to south, and east to west
# 115 m at the north edge, 94 m at the south
MEND_HEIGHTS = True
HEIGHT_ZOOM = 10   # of the height tiles: about 115 m a tile pixel at 41 S, a little finer than the map (zoom 8's 460 m
# would blur the Alps; Japan's pack reads zoom 10 the same way)
COVER_READ = 4500  # pixels across a 3 degree WorldCover tile as read (its 1/8 copy: 74 m north to south, about three
# readings to a map pixel). The continents' 2250 (160 m) is coarser than this map, and would leave pixels unread
COUNTRIES = {"NZ"}  # whose towns the map names: only New Zealand's land is in the box

REALMS = ("Australasia",)  # of Ecoregions 2017: all of New Zealand. Rock and Ice (N/A) has no land in the box: the
# Southern Alps' glaciers lie in the South Island's own ecoregions, and come out as ice from the land cover
ECOREGIONS_LEFT_OUT = ()
RIVER_FILES = ("ne_10m_rivers_lake_centerlines",)  # of Natural Earth
LAKE_FILES = ("ne_10m_lakes",)

# As on the other maps: sloping ground is rock unless it keeps its soil. This map's pixels are three times finer than
# the continents', so its slopes read steeper, and the rule is looser than theirs: tussock and pasture keep their soil
# up to a rise of 0.3 over a pixel, forest to 0.8. Tried on the height tiles and the land cover before the build
# (2026-12-11), as the share of the land that is rock: the Taihape hill country's soft papa hills 4 % (at the East Asia
# pack's 0.12, 37 %), Central Otago's schist ranges 13 %, the Mackenzie Basin and its ranges 21 %, Fiordland's fiord
# walls 30 %, the Seaward Kaikōura Range 58 %, the Alps round Aoraki 69 %, the Canterbury Plains none. A judgement.
SOIL_ON_SLOPES = {"forest": 0.35, "forest_slope": 0.8, "grass": 0.5, "grass_slope": 0.3}
SAND = "packs.new_zealand"  # this module's find, below: the beaches on the shore, and the dune fields by hand
SAND_AS_FOUND = True  # a strip of beach one pixel wide is real, not noise for the map's 3 x 3 vote to take away (as Japan's)
SALT_PANS = []  # none: New Zealand has no salt pans
DUNE_FIELDS = [  # name, longitude, latitude, half width (km east-west), half height (km north-south), and the least share of
    # a pixel bare for it to be dunes: ovals round the open dune fields of Muse's checked dune list. The ovals were set
    # (2026-12-11) round the bare ground WorldCover maps at each field, read at 74 m. The Manawatū field (900 km2) is
    # nearly all held by grass and pine now, and so is soil: only its bare coastal fronts are dunes. The Aupōuri
    # foredunes behind Ninety Mile Beach show too little bare ground to draw; the beach itself is found as sand
    ("Te Paki Sand Dunes", 172.762, -34.538, 2.7, 2.8, 0.5),          # the bare gold sand at the north end of Ninety Mile Beach
    ("Hokianga North Head dunes", 173.358, -35.515, 1.6, 1.2, 0.5),   # the bleached dunes on the harbour mouth's north head
    ("Pouto dunes", 174.03, -36.30, 4.5, 10.0, 0.5),                  # the Kaipara mouth's north side, along the Ripiro coast
    ("Lake Wainamu dunes", 174.452, -36.887, 1.2, 1.0, 0.3),          # the black ironsand dunes behind Te Henga / Bethells Beach
    ("Manawatū dunes", 175.22, -40.38, 3.0, 14.0, 0.3),               # the coastal fronts between the Rangitīkei and Manawatū mouths
    ("Farewell Spit, west", 172.785, -40.508, 5.0, 0.8, 0.5), ("Farewell Spit, east", 172.90, -40.519, 5.5, 1.0, 0.5),  # its barchans
    ("Mason Bay dunes", 167.77, -46.92, 2.3, 1.9, 0.5),               # Rakiura's west coast
]

COVER_COLOURS = {  # what each kind of cover looks like from above, where the biome does not say otherwise
    "tree": (30, 62, 40), "shrub": (92, 106, 66), "grass": (112, 146, 76), "crop": (136, 150, 86),
    "built": (152, 146, 138), "bare": (150, 146, 140), "wetland": (78, 98, 72), "water": (72, 132, 170),
    "snow": (242, 245, 250), "moss": (120, 120, 98),
}
BIOME_COLOURS = {  # by Ecoregions 2017's biome: the kinds of cover that look different there
    "Temperate Broadleaf & Mixed Forests": {"tree": (28, 58, 38), "shrub": (86, 104, 64), "grass": (104, 146, 72), "crop": (132, 150, 84), "bare": (146, 142, 136)},  # the dark podocarp and beech forest, the bright pasture; bare ground the greywacke grey
    "Temperate Grasslands, Savannas & Shrublands": {"tree": (40, 66, 44), "shrub": (120, 118, 80), "grass": (150, 146, 92), "crop": (138, 150, 86), "bare": (176, 174, 170)},  # the Canterbury and Otago tussock, the plains' paddocks, the pale braided riverbeds (Muse's #B8B4AC)
    "Montane Grasslands & Shrublands": {"tree": (38, 62, 42), "shrub": (118, 112, 78), "grass": (170, 150, 98), "bare": (150, 148, 146)},  # the golden snow tussock (Muse's #B49B5E), the grey scree
}
SURFACE_TINT = {  # the surface the rig will meet shows through the cover: its colour, and how strongly
    "mud": ((84, 76, 62), 0.35), "sand": ((206, 194, 160), 0.3), "dunes": ((214, 186, 128), 0.6),  # the east coast's pale sand, Te Paki's gold (Muse's #D9B36A, dulled)
    "dirt": ((108, 90, 70), 0.12), "rock": ((126, 126, 128), 0.35), "ice": ((244, 247, 250), 0.7),
}

CREDITS = [
    "Heights: Terrain Tiles (Mapzen/Tilezen on AWS). SRTM and GMTED2010 data courtesy of the U.S. Geological Survey. Global ETOPO1 terrain data U.S. National Oceanic and Atmospheric Administration. Contains data sourced from the LINZ Data Service, CC BY 4.0.",
    "Land cover: (c) ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium, CC BY 4.0.",
    "Sand: bare ground at the shore in the same land cover, with the known dune fields put in by hand.",
    "Place names and rivers: Natural Earth, public domain. Towns: GeoNames (via the cities.json list), CC BY 4.0.",
    "Ecoregions: Ecoregions 2017 (Dinerstein et al.), (c) Resolve, CC BY 4.0.",
]


def find(grid, work, cover, slope, pack):
    """As on the Japan map (coast_sand's find): the beaches, bare and gently sloping ground on the shore; and the dune
    fields, each the ground in its oval at least as bare as its share (see the East Asia pack's dune_fields). Nothing
    measures the sand's colour: the map's one sand is the east coast's pale quartz, and the west coast's black ironsand
    (Muse's #2B2926 to #686B68) is not drawn apart."""
    import numpy as np
    from scipy import ndimage

    import coast_sand
    from packs import east_asia

    sea = coast_sand._sea(cover, grid.shape)
    shore = ndimage.binary_dilation(sea, iterations=coast_sand.SHORE_PIXELS) & ~sea
    del sea
    sand = np.zeros(grid.shape, bool)
    for start in range(0, grid.height, coast_sand.BAND):
        rows = slice(start, min(start + coast_sand.BAND, grid.height))
        sand[rows] = shore[rows] & (cover.share("bare", rows) >= coast_sand.BEACH_BARE) & (slope[rows] < coast_sand.BEACH_STEEPEST)
    del shore
    dunes = east_asia.dune_fields(grid, work, cover, pack)  # every field here has a bare share of its own: no relief is read
    sand |= dunes
    return sand, np.zeros(grid.shape, bool), dunes
