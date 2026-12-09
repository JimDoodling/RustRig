"""The Japan pack: Hokkaido, Honshu, Shikoku, Kyushu and the islands round them, south to Okinawa and the
Ogasawara (Bonin) Islands. Like Hawaii its picture is the real colour of the ground, from satellite pictures;
like the continents its land is read from land cover and slope. The box also holds the south-east corner of
Korea and a strip of the Russian Far East (Primorye): that land is mapped, named and planted (its own
ecoregions), but it is across the sea from Japan, as it really is. The Sakishima islands (Miyako, Ishigaki,
Iriomote, Yonaguni), 300 to 500 km south-west of Okinawa, are outside the box: taking them in would double
its width for a few islands."""
from packs.japan_names import BIG_WATERS, BY_HAND, CAPITALS, CREEKS, NAMES_LEFT_OUT, OTHER_KIND, RENAMED, TOWNS_LEFT_OUT  # the hand lists of names

NAME = "Japan"
WEST, EAST = 126.8, 146.0
NORTH, SOUTH = 45.8, 26.0
WIDTH = 12288  # pixels across (19.2 by 19.8 degrees makes the height a whole 12672, and half of it a whole 6336): 174 m a pixel north to south, 125 to 155 m east to west. 16384 (as the continents) would need
# more memory than the map builder has here (about 15 GB), and this is already three to five times finer than they are
COUNTRIES = {"JP", "KR", "KP", "RU", "CN"}  # whose towns the map names
MEND_HEIGHTS = True
HEIGHT_ZOOM = 10     # of the height tiles: about 125 m a tile pixel at these latitudes, a little finer than the map
COVER_READ = 4500    # pixels across a 3 degree WorldCover tile as read (its 1/8 copy: 22 m, some 40 readings to a map pixel)
SATELLITE_TILES = "s2_1500"  # the folder of Sentinel-2 composite tiles, kept at 1500 pixels to the degree (the composite's
SATELLITE_READ = 1500        # 1/8 copy, 74 m: some five readings to a map pixel), fetched over the network (fine_tiles.fetch)

REALMS = ("Palearctic", "Oceania", "Indomalayan")  # of Ecoregions 2017: Japan's are Palearctic, Ogasawara's Oceania
ECOREGIONS_LEFT_OUT = ()  # Korea's and Primorye's are kept: their land is in the box, and is planted as itself
RIVER_FILES = ("ne_10m_rivers_lake_centerlines",)  # of Natural Earth
LAKE_FILES = ("ne_10m_lakes",)

# What the ground is. Japan is two thirds forest, and its mountains are steep: across a 170 m pixel the
# forested sides of the Alps and of every valley in the country measure 0.5 to 1 (27 to 45 degrees). They keep
# their soil (brown forest earth and black volcanic ash) under the forest, and would all come out as rock on the
# continents' rule. So, as on Hawaii's fine map, rock is what can be seen to be rock: ground WorldCover maps as at
# least `bare` bare (0.4) (the high Alps above the creeping pine, fresh volcanic ash and lava on Sakurajima, Asama,
# Miyakejima, the gravel of the wide braided river beds), and ground steeper than `slope` (rise over run across a
# pixel; 1.2 is 50 degrees: cliffs and gorge walls) unless it keeps its soil by SOIL_ON_SLOPES: forest (trees
# 35%+) keeps it to 1.6 (58 degrees), grass and crops (60%+) to 0.5. All judgements, not measurements.
ROCK = {"bare": 0.4, "slope": 1.2}
SOIL_ON_SLOPES = {"forest": 0.35, "forest_slope": 1.6, "grass": 0.6, "grass_slope": 0.5}
REEF_REACH = 12.0  # map pixels (about 2 km) from land within which the sea keeps the satellite's own shallow-water colour,
# fading out to nothing there (see satellite.ground): beyond it the composite's coastal water ends in square steps
SAND_AS_FOUND = True  # a strip of beach one pixel wide is real, not noise for the map's 3 x 3 vote to take away
SAND = "coast_sand"  # the module that says where the sand is: bare shore and the listed dune fields (see the module)
DUNE_FIELDS = [  # name, longitude, latitude, half width (km east-west), half height (km north-south): ovals round
    # coastal dune fields, from general knowledge. Most of Japan's dune coasts are planted with pine and are soil
    # on the map; only bare sand inside an oval becomes dunes
    ("Tottori Sand Dunes", 134.235, 35.541, 3.0, 1.0), ("Tottori Sand Dunes", 134.30, 35.535, 4.0, 0.9),
    ("Nakatajima Sand Dunes", 137.80, 34.665, 2.0, 0.6), ("Fukiage-hama", 130.30, 31.50, 2.0, 18.0),
    ("Kujukuri-hama", 140.45, 35.55, 3.0, 25.0), ("Byobusan dunes", 140.30, 40.95, 1.5, 12.0),
    ("Shonai dunes", 139.82, 38.90, 1.5, 15.0), ("Ishikari dunes", 141.32, 43.22, 1.0, 6.0),
    ("Sarufutsu coast", 142.20, 45.25, 2.0, 15.0), ("Tsunoshima beaches", 130.88, 34.35, 1.0, 1.0),
    ("Enshu-nada", 137.55, 34.67, 18.0, 1.2),
]
CREEK_KM2 = (5.0, 10000.0)  # land that drains through a pixel for a creek line to start, and for the biggest value: Japan's
# rivers are short and steep (the Tone, the biggest, drains 16,840 km2; most drain a few hundred), and a valley that
# gathers 5 km2 runs a real stream all year in this rain. A judgement
COAST_KM = 6.0  # the coast value falls to 0 this far inland: half the continents' 12 km, as the islands are narrow
# (Honshu is 50 to 230 km across) and most of the people and farms are on the coastal plains

SAND_TINT = ((222, 206, 168), 0.5)  # sand shows in the picture in this colour, this strongly where the ground is pale

CREDITS = [
    "Heights: Terrain Tiles (Mapzen/Tilezen on AWS). SRTM and GMTED2010 data courtesy of the U.S. Geological Survey. Global ETOPO1 terrain data U.S. National Oceanic and Atmospheric Administration.",
    "Map colour: ESA WorldCover 2021 Sentinel-2 annual composite, (c) ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium, CC BY 4.0.",
    "Land cover: (c) ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium, CC BY 4.0.",
    "Sand: bare ground at the shore in the same land cover; dune fields listed by hand from general knowledge.",
    "Place names and rivers: Natural Earth, public domain. Towns: GeoNames (via the cities.json list), CC BY 4.0.",
    "Ecoregions: Ecoregions 2017 (Dinerstein et al.), (c) Resolve, CC BY 4.0.",
]
