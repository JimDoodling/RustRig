"""The Hawaii pack: the eight main islands, Ni'ihau to the Big Island, on a map fine enough (about 40 m a
pixel) to show a beach. Unlike the continents its picture is the real colour of the ground, from satellite
pictures, and its sand is found from the change of colour at the water's edge."""
from packs.hawaii_names import BIG_WATERS, BY_HAND, CAPITALS, COUNTRIES, CREEKS, NAMES_LEFT_OUT, OTHER_KIND, RENAMED, TOWNS_FIRST, TOWNS_LEFT_OUT  # the hand lists of names

NAME = "Hawaii"
WEST, EAST = -160.6, -154.6
NORTH, SOUTH = 22.4, 18.8
WIDTH = 16384  # pixels across, the widest a single picture can be: 40.7 m a pixel north to south, about 38 m east to west
MEND_HEIGHTS = True  # the height tiles' bad pixels are taken out (see heights.py; 15 of them here)
HEIGHT_ZOOM = 12     # of the height tiles: about 36 m a tile pixel at these latitudes, a little finer than the map
COVER_TILES = "wc"   # the folder (in the work folder) of whole WorldCover land cover tiles,
COVER_READ = 36000   # read at their full 10 m: some sixteen readings to a map pixel
SATELLITE_TILES = "s2"  # the folder of Sentinel-2 composite tiles (see satellite.py): the map is coloured from them

REALMS = ("Oceania",)  # of Ecoregions 2017: its four Hawai'i ecoregions
ECOREGIONS_LEFT_OUT = ("Northwest Hawai'i scrub",)  # the leeward islets north-west of the box
RIVER_FILES = ()  # Natural Earth maps no river and no lake on these islands
LAKE_FILES = ()

# What the ground is. On the continents a slope measured across a kilometre tells range country from plains.
# Here a pixel is 40 m, real slopes are far steeper than that rule allows for, and nearly every hill keeps
# its soil under forest, scrub or grass. So rock is what can be seen to be rock: ground WorldCover maps as
# bare (at least `bare` of the pixel: the lava flows of Mauna Loa, Kilauea and Hualalai, the cinder deserts
# of the high summits), and ground steeper than `slope` (rise over run across 80 m; 0.9 is 42 degrees: the
# sea cliffs and the valley walls, whatever grows on them). Both numbers are judgements. Old bare red soil
# (Kaho'olawe, west Moloka'i) is bare too and so comes out as rock, which it is not.
ROCK = {"bare": 0.5, "slope": 0.9}
LAKES = {"hectares": 2.0, "level_m": 3.0}  # WorldCover takes patches of black lava for water (round Kona airport,
# on the 2018 flows in Puna): water that is not the sea is a lake only if it is a level body this big (see surfaces.py)
SAND = "shore"  # the module that says where the sand is: found from the satellite pictures (see the module)
SAND_AS_FOUND = True  # a strip of sand one pixel wide is a real beach, not noise to be smoothed away
DARK_BEACHES = [  # name, longitude, latitude, metres along the shore: beaches of black, grey, red or green sand,
    # which colour cannot tell from the lava beside them. From general knowledge: the places are good to a few
    # hundred metres and the lengths are rough; none of it is measured
    ("Punalu'u", -155.5042, 19.1358, 300), ("Waipi'o", -155.5895, 20.1195, 1200), ("Pololu", -155.7317, 20.2046, 500),
    ("Kehena", -154.9360, 19.3937, 150), ("Papakolea", -155.6463, 18.9363, 100), ("Kaimu", -154.9655, 19.3620, 900),
    ("Pohoiki", -154.8420, 19.4580, 300), ("Hilo Bayfront", -155.080, 19.7275, 1000), ("Wai'anapanapa", -156.0025, 20.7880, 100),
    ("Kaihalulu", -155.9839, 20.7537, 100), ("Oneuli", -156.4482, 20.6385, 250), ("Waimea, Kaua'i", -159.675, 21.9555, 1800),
]
CREEK_KM2 = (1.0, 300.0)  # land that drains through a pixel for a creek line to start, and for the biggest value:
# the islands' streams are short (the Wailuku, the biggest, drains some 650 km2), and a gulch that gathers a
# square kilometre is a real stream bed. A judgement
COAST_KM = 2.0  # the coast value falls to 0 this far inland: on islands 20 to 130 km across, the continents'
# 12 km would call most of the land coast

SAND_TINT = ((226, 208, 170), 0.55)  # sand shows in the picture in this colour, this strongly where the ground is pale

CREDITS = [
    "Heights: Terrain Tiles (Mapzen/Tilezen on AWS). 3DEP and SRTM data courtesy of the U.S. Geological Survey. Global ETOPO1 terrain data U.S. National Oceanic and Atmospheric Administration.",
    "Map colour: ESA WorldCover 2021 Sentinel-2 annual composite, (c) ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium, CC BY 4.0.",
    "Land cover: (c) ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium, CC BY 4.0.",
    "Sand: beaches found from the colour of the same Sentinel-2 composite at the water's edge; black and green sand beaches listed by hand from general knowledge.",
    "Place names: Natural Earth, public domain.",
    "Ecoregions: Ecoregions 2017 (Dinerstein et al.), (c) Resolve, CC BY 4.0.",
]
