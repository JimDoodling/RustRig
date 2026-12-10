"""The Africa pack: the continent from Cap Bon and the Strait of Gibraltar to Cape Agulhas, Cap-Vert to the Horn,
with Madagascar, the Canary Islands, Zanzibar, the Comoros, Bioko and São Tomé. Cape Verde and Mauritius are
outside the box. Its north edge takes in the south of Spain, Sicily and Malta, and its east edge Sinai and the
west and south of Arabia: that land is mapped and named, but it is Europe's and Asia's country (their
ecoregions are left out, and take the nearest African one)."""
from packs.africa_names import BIG_WATERS, BY_HAND, CAPITALS, CREEKS, NAMES_LEFT_OUT, OTHER_KIND, RENAMED, TOWNS_LEFT_OUT  # the hand lists of names

NAME = "Africa"
WEST, EAST = -18.0, 52.0
NORTH, SOUTH = 37.6, -35.0
WIDTH = 10500  # pixels across: 70 by 72.6 degrees makes the height 10890, about 740 m a pixel at the equator. The
# continent is as tall as South America and half as wide again: more pixels than this (as South America's 150
# million) would not leave the map builder room for the wider land cover reading here
MEND_HEIGHTS = True
COUNTRIES = {  # whose towns the map names: Africa's 54 countries and the islands that go with them
    "MA", "DZ", "TN", "LY", "EG", "SD", "SS", "EH", "MR", "ML", "NE", "TD", "SN", "GM", "GW", "GN", "SL", "LR", "CI", "BF",
    "GH", "TG", "BJ", "NG", "CM", "CF", "GQ", "GA", "CG", "CD", "AO", "ZM", "ZW", "MZ", "MW", "TZ", "KE", "UG", "RW", "BI",
    "ET", "ER", "DJ", "SO", "NA", "BW", "ZA", "LS", "SZ", "MG", "KM", "ST", "YT", "IC", "ES"}

REALMS = ("Afrotropic", "Palearctic", "N/A")  # of Ecoregions 2017: the Sahara and the Maghreb are Palearctic
ECOREGIONS_LEFT_OUT = (  # ecoregions whose boxes reach into the map but which lie in Europe or Asia
    "Aegean and Western Turkey sclerophyllous and mixed forests", "Anatolian conifer and deciduous mixed forests",
    "Arabian sand desert", "Caspian Hyrcanian mixed forests", "Caspian lowland desert", "Central Anatolian steppe",
    "Central Anatolian steppe and woodlands", "Central Persian desert basins", "Crete Mediterranean forests",
    "Cyprus Mediterranean forests", "Eastern Anatolian deciduous forests", "Eastern Anatolian montane steppe",
    "Eastern Mediterranean conifer-broadleaf forests", "Elburz Range forest steppe", "Iberian conifer forests",
    "Iberian sclerophyllous and semi-deciduous forests", "Indus River Delta-Arabian Sea mangroves",
    "Kuh Rud and Eastern Iran montane woodlands", "Madeira evergreen forests", "Mesopotamian shrub desert", "North Arabian desert",
    "North Arabian highland shrublands", "Pindus Mountains mixed forests", "Red Sea-Arabian Desert shrublands",
    "South Apennine mixed montane forests", "South Iran Nubo-Sindian desert and semi-desert", "Southeast Iberian shrubs and woodlands",
    "Southern Anatolian montane conifer and deciduous forests", "Southwest Iberian Mediterranean sclerophyllous and mixed forests",
    "Syrian xeric grasslands and shrublands", "Tigris-Euphrates alluvial salt marsh", "Tyrrhenian-Adriatic sclerophyllous and mixed forests",
    "Zagros Mountains forest steppe", "Arabian-Persian Gulf coastal plain desert", "South Arabian plains and plateau desert", "Arabian desert",
    "Socotra Island xeric shrublands", "Southwest Arabian Escarpment shrublands and woodlands", "Southwest Arabian highland xeric scrub",
    "Southwest Arabian coastal xeric shrublands", "Southwest Arabian montane woodlands and grasslands",
    "South Arabian fog woodlands, shrublands, and dune",
)
RIVER_FILES = ("ne_10m_rivers_lake_centerlines",)  # of Natural Earth
LAKE_FILES = ("ne_10m_lakes",)

# As on the other continents: sloping ground is rock unless it keeps its soil. The forested Albertine Rift and the
# Ethiopian and Cameroon highlands keep it on steep slopes; grassed and farmed hills a little way. A judgement.
SOIL_ON_SLOPES = {"forest": 0.35, "forest_slope": 0.6, "grass": 0.6, "grass_slope": 0.12}
SAND = "sand_guess"  # nothing measures the sand here either, so a guess (see the module)
SAND_BIOMES = ("Deserts & Xeric Shrublands",)  # where bare, gently sloping ground is taken for sand: the Sahara's ergs and sand sheets
SAND_UNDER_COVER = ("Kalahari xeric savanna", "Kalahari Acacia woodlands")  # red Kalahari sand held under grass and thorn trees
SALT_BIOMES = ()
SALT_PANS = [  # name, longitude, latitude, half width and half height (km): the salt pans, chotts and sebkhas, from general
    # knowledge. The Sahara's gravel plains are as flat and bare as a pan, so only inside these is such ground crust over mud
    ("Chott el Djerid", 8.4, 33.7, 60, 25), ("Chott Melrhir", 6.3, 34.1, 55, 25), ("Chott el Hodna", 4.7, 35.4, 35, 12),
    ("Chott ech Chergui", 0.3, 34.3, 80, 20), ("Sebkha Tah", -12.6, 27.8, 12, 10), ("Sebkhet Te-n-Dghamcha", -15.7, 18.6, 20, 55),
    ("Sebkha d'Idjil", -12.6, 22.6, 22, 15), ("Siwa salt lakes", 25.6, 29.2, 35, 8), ("Qattara Depression", 27.5, 29.7, 140, 60),
    ("Lake Assal", 42.45, 11.65, 8, 6), ("Danakil salt plain", 40.3, 14.2, 25, 40), ("Etosha Pan", 16.3, -18.8, 65, 30),
    ("Makgadikgadi Pans", 25.8, -20.7, 90, 70), ("Lake Natron", 36.0, -2.4, 12, 30), ("Lake Magadi", 36.27, -1.9, 6, 12),
    ("Lake Eyasi", 35.1, -3.6, 25, 12), ("Lake Chilwa", 35.7, -15.3, 15, 20), ("Verneukpan", 21.0, -30.0, 25, 20),
    ("Sua and Ntwetwe pans", 25.3, -20.6, 60, 40), ("Bilma salt pans", 12.9, 18.7, 6, 6), ("Taoudenni", -3.97, 22.67, 20, 20),
    ("Sebkha el Melah", 1.9, 27.6, 25, 25), ("Lake Abhe", 41.8, 11.15, 15, 15),
]
DUNE_FIELDS = [  # name, longitude, latitude, half width (km east-west), half height (km north-south): ovals round
    # dune fields, from Muse's table of 2026-12-08 as the critics corrected it (two rounds, 2026-12-10). Most are the
    # great ergs, whose boxes are estimates; only ground at least half bare inside an oval becomes dunes
    ("Namib Sand Sea", 15.350, -24.900, 55.5, 155.7), ("Walvis Bay dune belt", 14.500, -23.075, 15.3, 41.7),
    ("Skeleton Coast Erg", 12.950, -19.800, 36.6, 55.6), ("Kunene Erg", 11.950, -17.525, 15.9, 41.7),
    ("Moçâmedes dunes", 12.350, -16.350, 69.4, 94.5), ("Kalahari dunes", 21.750, -24.500, 278.3, 444.8),
    ("Great Sand Sea", 26.000, 26.650, 149.1, 350.3), ("Calanshio Sand Sea", 22.750, 26.750, 124.1, 305.8),
    ("Rebiana Sand Sea", 20.150, 24.900, 166.4, 122.3), ("Farafra Sand Sea", 28.300, 26.300, 69.8, 77.8),
    ("Selima Sand Sea", 28.500, 21.750, 206.6, 139.0), ("Ubari Sand Sea", 11.650, 27.300, 163.0, 100.1),
    ("Murzuq Sand Sea", 12.750, 24.750, 176.7, 139.0), ("Grand Erg Oriental", 7.600, 30.900, 248.1, 289.1),
    ("Grand Erg Occidental", 0.650, 30.250, 273.8, 250.2), ("Erg Chech", -2.500, 25.000, 403.1, 278.0),
    ("Erg Iguidi", -4.750, 27.250, 173.0, 139.0), ("Erg Issaouane", 7.700, 27.550, 128.2, 116.8),
    ("Erg Admer", 9.250, 24.750, 75.7, 83.4), ("Erg Chebbi", -3.985, 31.150, 6.2, 16.7),
    ("Erg Chigaga", -6.000, 29.925, 28.9, 19.5), ("Erg Lihoudi", -5.800, 30.000, 4.8, 5.6),
    ("Erg of Bilma", 12.250, 18.000, 237.9, 166.8), ("Erg du Ténéré", 11.000, 17.500, 159.1, 166.8),
    ("Erg Amatlich", -14.200, 19.400, 42.0, 55.6), ("Erg Ouarane", -12.250, 20.500, 78.1, 55.6),
    ("Erg Aoukar", -9.250, 17.750, 238.3, 139.0), ("Alexandria Dunefield", 26.200, -33.700, 32.4, 11.1),
    ("Witsand", 22.500, -28.550, 9.8, 11.1),
]

COVER_COLOURS = {  # what each kind of cover looks like from above, where the biome does not say otherwise
    "tree": (46, 84, 46), "shrub": (128, 122, 84), "grass": (156, 150, 92), "crop": (160, 160, 96),
    "built": (150, 146, 140), "bare": (196, 170, 132), "wetland": (84, 112, 88), "water": (72, 132, 170),
    "snow": (240, 244, 248), "moss": (118, 120, 98),
}
BIOME_COLOURS = {  # by Ecoregions 2017's biome: the kinds of cover that look different there
    "Tropical & Subtropical Moist Broadleaf Forests": {"tree": (32, 82, 40), "shrub": (98, 126, 66), "grass": (120, 148, 74), "crop": (146, 160, 86), "bare": (176, 128, 96)},
    "Tropical & Subtropical Dry Broadleaf Forests": {"tree": (74, 98, 54), "shrub": (136, 128, 82), "grass": (158, 150, 92), "bare": (180, 144, 110)},
    "Tropical & Subtropical Grasslands, Savannas & Shrublands": {"tree": (76, 98, 54), "shrub": (138, 130, 82), "grass": (176, 162, 104), "crop": (162, 156, 94), "bare": (184, 146, 108)},  # the savanna and miombo
    "Montane Grasslands & Shrublands": {"tree": (52, 86, 50), "shrub": (124, 124, 86), "grass": (140, 146, 96), "bare": (160, 146, 128)},  # the Ethiopian, East African and Drakensberg highlands
    "Deserts & Xeric Shrublands": {"tree": (90, 102, 64), "shrub": (160, 140, 104), "grass": (184, 164, 120), "bare": (214, 180, 134)},  # the Sahara is a pale orange-tan
    "Mediterranean Forests, Woodlands & Scrub": {"tree": (58, 86, 52), "shrub": (122, 120, 80), "grass": (176, 162, 106), "bare": (190, 164, 128)},  # the Maghreb and the fynbos
    "Flooded Grasslands & Savannas": {"grass": (118, 140, 88), "wetland": (78, 110, 80)},  # the Sudd, the Okavango, the Inner Niger Delta
    "Mangroves": {"tree": (44, 88, 58)},
    "Temperate Conifer Forests": {"tree": (40, 70, 46)},  # the Atlas cedars
    "N/A": {"bare": (156, 154, 152)},
}
SURFACE_TINT = {  # the surface the rig will meet shows through the cover: its colour, and how strongly
    "mud": ((96, 90, 76), 0.5), "sand": ((222, 184, 130), 0.35),
    "dirt": ((150, 104, 74), 0.2), "rock": ((132, 120, 108), 0.3), "ice": ((244, 247, 250), 0.7),
}

CREDITS = [
    "Heights: Terrain Tiles (Mapzen/Tilezen on AWS). SRTM and GMTED2010 data courtesy of the U.S. Geological Survey. Global ETOPO1 terrain data U.S. National Oceanic and Atmospheric Administration.",
    "Land cover: (c) ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium, CC BY 4.0.",
    "Sand: not measured. A guess from land cover, slope and ecoregion, with the known dune fields put in by hand.",
    "Place names and rivers: Natural Earth, public domain. Towns: GeoNames (via the cities.json list), CC BY 4.0.",
    "Ecoregions: Ecoregions 2017 (Dinerstein et al.), (c) Resolve, CC BY 4.0.",
]
