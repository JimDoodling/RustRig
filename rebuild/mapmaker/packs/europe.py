"""The Europe pack: the continent from Iceland and Cabo da Roca to the Urals, the Caucasus and the north shore
of the Caspian, and from Nordkapp to Crete and Cyprus. Svalbard and Novaya Zemlya are north of the box, the
Canaries and Madeira south-west of it. The box also takes in the north of Morocco, Algeria and Tunisia, most
of Anatolia, the south Caucasus, the north-west of Iran and the Caspian lowlands of Kazakhstan, and a corner of
east Greenland round Scoresby Sund: that land is mapped and lightly named, as stand-in country. Every ecoregion
that reaches the box is kept (85 of them, well under the country map's 255), so North Africa and Anatolia keep
their own."""
from packs.europe_names import BIG_WATERS, BY_HAND, CAPITALS, CREEKS, NAMES_LEFT_OUT, OTHER_KIND, RENAMED, TOWNS_LEFT_OUT  # the hand lists of names

NAME = "Europe"
WEST, EAST = -25.0, 60.0
NORTH, SOUTH = 71.5, 34.5
WIDTH = 16384  # pixels across, the widest picture allowed: 85 by 37 degrees makes the height 7132 (even, as the
# land map needs), a pixel 577 m north to south, and east to west 475 m at Crete and 183 m at Nordkapp
MEND_HEIGHTS = True
COUNTRIES = {  # whose towns the map names: Europe's countries and dependencies, Russia, Türkiye, the Caucasus,
    # Kazakhstan west of the Urals, Cyprus, Iceland and the Faroes. Natural Earth gives Kosovo (and Northern Cyprus)
    # the code -99; GeoNames gives Kosovo XK
    "AL", "AD", "AT", "BY", "BE", "BA", "BG", "HR", "CY", "CZ", "DK", "EE", "FI", "FR", "DE", "GR", "HU", "IS", "IE", "IT",
    "XK", "-99", "LV", "LI", "LT", "LU", "MT", "MD", "MC", "ME", "NL", "MK", "NO", "PL", "PT", "RO", "RU", "SM", "RS", "SK",
    "SI", "ES", "SE", "CH", "UA", "GB", "VA", "TR", "GE", "AM", "AZ", "KZ", "FO", "GI", "IM", "JE", "GG", "AX"}

REALMS = ("Palearctic", "Nearctic", "N/A")  # of Ecoregions 2017: east Greenland's corner of the box is Nearctic, the glaciers N/A
ECOREGIONS_LEFT_OUT = ()
RIVER_FILES = ("ne_10m_rivers_lake_centerlines", "ne_10m_rivers_europe")  # of Natural Earth: Europe has its own finer layer
LAKE_FILES = ("ne_10m_lakes", "ne_10m_lakes_europe")

# As on the other continents: sloping ground is rock unless it keeps its soil. Europe's mountainsides are forested
# up to the tree line (the Alps, Carpathians, Dinarides, Norway's fjord walls), and keep their soil there; its
# hill farms and moors (Wales, the Pennines, the Highlands, the fells) are grass, heather and moss, and keep it
# on moderate slopes. Above the tree line it is rock and scree. A judgement, not a measurement.
SOIL_ON_SLOPES = {"forest": 0.35, "forest_slope": 0.6, "grass": 0.6, "grass_slope": 0.15}
SAND = "sand_guess"  # nothing measures the sand here either, so a guess (see the module)
SAND_BIOMES = ("Deserts & Xeric Shrublands",)  # where bare, gently sloping ground is taken for sand: the Caspian lowland and the edge of the Sahara
SAND_UNDER_COVER = ()
SALT_BIOMES = ()
SALT_PANS = [  # name, longitude, latitude, half width and half height (km): the salt lakes, from general knowledge. The
    # plateaus of the Ustyurt and Mangyshlak, east of the Caspian, are as flat and bare as a pan (the first build took
    # the whole of them for salt), so only inside these is such ground crust over mud. The great sors out there
    # (Mertvyi Kultuk, Kaydak, the dry bed of the Aral) were tried as ovals and drawn as white ovals: they lie outside
    # Europe, and are left as dirt like the rest of the plateau
    ("Lake Elton", 46.65, 49.13, 9, 8), ("Lake Baskunchak", 46.90, 48.20, 7, 6), ("Sivash", 34.6, 45.9, 45, 30),
    ("Tuz Gölü", 33.4, 38.8, 25, 40), ("Lake Urmia", 45.4, 37.7, 35, 70), ("Garabogazköl shores", 53.6, 41.3, 95, 75),
    ("Chott el Hodna", 4.7, 35.4, 35, 12), ("Sebkha d'Oran", -0.85, 35.53, 16, 7), ("Sebkhet Sidi el Hani", 10.45, 35.55, 12, 10),
]
DUNE_FIELDS = [  # name, longitude, latitude, half width (km east-west), half height (km north-south): ovals round
    # dune fields, from Muse's table of 2026-12-08 as the critics corrected it (boxes turned into ovals); only
    # ground at least half bare inside one becomes dunes. Most of Europe's dunes are small or held by pine and
    # grass, so few pixels qualify: the open faces of the Pilat, Łeba, the Curonian Spit and Råbjerg Mile
    ("Dune du Pilat", -1.2115, 44.590, 1.0, 1.6), ("Łeba moving dunes", 17.435, 54.750, 5.5, 3.3),
    ("Curonian Spit, Nida", 20.990, 55.300, 5.0, 9.0), ("Curonian Spit, Epha dune", 20.830, 55.150, 4.0, 7.0),
    ("Råbjerg Mile", 10.415, 57.655, 2.1, 2.8), ("Błędów Desert", 19.500, 50.345, 3.6, 2.8),
    ("Deliblato Sands", 21.100, 44.890, 19.7, 12.2), ("Oleshky Sands", 32.925, 46.625, 13.4, 8.3),
    ("Ryn-Peski", 48.300, 47.400, 110.0, 70.0),  # the Naryn sands between the Volga and the Ural: grass-held hummocks with open blowouts (general knowledge)
    ("Sarykum", 47.230, 43.010, 2.5, 2.5),  # a single great dune in Dagestan (general knowledge)
]

COVER_COLOURS = {  # what each kind of cover looks like from above, where the biome does not say otherwise
    "tree": (44, 76, 46), "shrub": (110, 114, 78), "grass": (128, 146, 84), "crop": (150, 156, 96),
    "built": (150, 146, 142), "bare": (160, 150, 136), "wetland": (88, 106, 82), "water": (72, 132, 170),
    "snow": (242, 245, 250), "moss": (122, 122, 98),
}
BIOME_COLOURS = {  # by Ecoregions 2017's biome: the kinds of cover that look different there
    "Temperate Broadleaf & Mixed Forests": {"tree": (42, 78, 42), "shrub": (98, 116, 70), "grass": (114, 150, 74), "crop": (146, 158, 92), "bare": (150, 134, 112)},  # the green farmland of the Atlantic and the middle
    "Temperate Conifer Forests": {"tree": (38, 66, 44), "shrub": (98, 110, 76), "grass": (124, 144, 86), "bare": (140, 138, 134)},  # the dark Alpine and Carpathian spruce, grey rock above
    "Boreal Forests/Taiga": {"tree": (32, 56, 40), "shrub": (88, 96, 66), "grass": (116, 124, 80), "crop": (138, 146, 90), "wetland": (96, 102, 76), "moss": (116, 116, 92), "bare": (96, 94, 94)},  # dark taiga, brown bog; Iceland's bare ground is black lava and sand
    "Tundra": {"tree": (62, 80, 56), "shrub": (110, 106, 80), "grass": (128, 124, 92), "moss": (132, 126, 102), "wetland": (104, 104, 82), "bare": (140, 136, 130)},  # grey-brown fell and tundra
    "Mediterranean Forests, Woodlands & Scrub": {"tree": (60, 80, 48), "shrub": (124, 118, 80), "grass": (186, 168, 112), "crop": (182, 164, 110), "bare": (196, 172, 136)},  # tawny in summer: stubble, dry grass, maquis
    "Temperate Grasslands, Savannas & Shrublands": {"tree": (62, 88, 54), "shrub": (144, 134, 94), "grass": (176, 162, 108), "crop": (166, 156, 100), "bare": (188, 172, 140)},  # the steppe, tawny in summer
    "Deserts & Xeric Shrublands": {"tree": (86, 100, 64), "shrub": (164, 148, 110), "grass": (184, 168, 124), "crop": (164, 156, 100), "bare": (204, 184, 146)},  # the Caspian lowland and the edge of the Sahara
    "Montane Grasslands & Shrublands": {"shrub": (140, 130, 94), "grass": (162, 150, 106), "bare": (170, 154, 132)},
    "Flooded Grasslands & Savannas": {"grass": (150, 146, 100), "wetland": (100, 108, 82), "bare": (200, 186, 154)},
    "N/A": {"bare": (138, 136, 134)},  # the rock and ice of the glaciers
}
SURFACE_TINT = {  # the surface the rig will meet shows through the cover: its colour, and how strongly
    "mud": ((90, 86, 72), 0.35), "sand": ((214, 196, 154), 0.3),
    "dirt": ((128, 108, 84), 0.12), "rock": ((136, 134, 130), 0.45), "ice": ((244, 247, 250), 0.7),
}

CREDITS = [
    "Heights: Terrain Tiles (Mapzen/Tilezen on AWS). SRTM and GMTED2010 data courtesy of the U.S. Geological Survey. Global ETOPO1 terrain data U.S. National Oceanic and Atmospheric Administration.",
    "Land cover: (c) ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium, CC BY 4.0.",
    "Sand: not measured. A guess from land cover, slope and ecoregion, with the known dune fields put in by hand.",
    "Place names and rivers: Natural Earth, public domain. Towns: GeoNames (via the cities.json list), CC BY 4.0.",
    "Ecoregions: Ecoregions 2017 (Dinerstein et al.), (c) Resolve, CC BY 4.0.",
]
