"""The Middle East and Central Asia pack: Anatolia from its Aegean coast (the islands are Europe's), the Levant,
Mesopotamia, Arabia to Aden and Socotra's west, Iran, Afghanistan and Pakistan, the Caspian and the Aral, the
Kazakh steppe up to the edge of the Siberian forest, and the oases and ranges of Turkestan east to the Tarim
basin, the Tian Shan and the west of Dzungaria. The box also takes in Egypt and Sinai, the east of the Balkans
and of Ukraine, European Russia from Moscow to the Urals, the Caucasus, the Horn of Africa's north, and India and
Nepal north of Bengaluru with the Himalaya: that land is mapped and named, but much of it is shared with (or is)
other packs' country. Every ecoregion that reaches the box is kept (151 of them, under the country map's 255), so
south Arabia keeps its Afrotropic ones and India its Indomalayan ones."""
from packs.middle_east_names import BIG_WATERS, BY_HAND, CAPITALS, CREEKS, NAMES_LEFT_OUT, OTHER_KIND, RENAMED, TOWNS_FIRST, TOWNS_LEFT_OUT  # the hand lists of names

NAME = "Middle East and Central Asia"
WEST, EAST = 25.0, 90.0
NORTH, SOUTH = 56.0, 12.0
WIDTH = 13298  # pixels across: 65 by 44 degrees makes the height 9002 (even, as the land map needs), 119.7 million
# pixels, about as many as the map builder's memory holds with the wide land cover read here; a pixel is 543 m
# north to south, and east to west 531 m at Aden and 304 m at the north edge
MEND_HEIGHTS = True
COUNTRIES = {  # whose towns the map names: the Middle East, the Caucasus, Central Asia, Iran, Afghanistan and
    # Pakistan, with Egypt, Russia and China's Xinjiang, which the box holds much of. India, Nepal, Bangladesh,
    # Bhutan, Ukraine, the Balkans and the Horn are other packs' country, named lightly by hand (GeoNames has
    # 5,500 Indian towns in the box alone)
    "TR", "CY", "SY", "LB", "IL", "PS", "JO", "IQ", "SA", "YE", "OM", "AE", "QA", "BH", "KW", "IR", "AF", "PK",
    "TM", "UZ", "KZ", "KG", "TJ", "GE", "AM", "AZ", "EG", "RU", "CN", "MN"}

REALMS = ("Palearctic", "Afrotropic", "Indomalayan", "N/A")  # of Ecoregions 2017: south Arabia's escarpments and fog woodlands are Afrotropic
ECOREGIONS_LEFT_OUT = ()
RIVER_FILES = ("ne_10m_rivers_lake_centerlines",)  # of Natural Earth
LAKE_FILES = ("ne_10m_lakes",)

# As on the other continents: sloping ground is rock unless it keeps its soil. The forests of the Caucasus, the
# Pontic coast, the Elburz and the Tian Shan keep it on steep slopes; the grassed hills of the steppe and the
# Anatolian plateau a little way. The bare ranges of Iran, Arabia and the Pamir are rock. A judgement.
SOIL_ON_SLOPES = {"forest": 0.35, "forest_slope": 0.6, "grass": 0.6, "grass_slope": 0.12}
SAND = "packs.middle_east"  # nothing measures the sand here either, so a guess: sand_guess.py's, with the salt pans cut by the heights (find, below)
SAND_BIOMES = ("Deserts & Xeric Shrublands",)  # where bare, gently sloping ground is taken for sand: Arabia's sand sheets, the Turan deserts
SAND_UNDER_COVER = ()  # the Karakum's and Kyzylkum's ridges are held by saxaul and grass, but their ecoregions take in the oases too
SALT_BIOMES = ()
SALT_PANS = [  # name, longitude, latitude, half width and half height (km), and how high (m) the salt reaches: the salt
    # flats, kavirs, sabkhas and dry lakes, from general knowledge. The gravel plains of Arabia, the Iranian plateau and
    # the Ustyurt are as flat and bare as a pan (and a plain that falls a few metres a kilometre is "dead flat" at this
    # scale), so only inside these is such ground crust over mud. An oval drawn alone comes out as a white oval, so
    # each is cut by the heights as well: below the metres given, or (where a last number, km, is given) no more than
    # that many metres above the lowest ground within that many km, for a sabkha that falls along a valley. The
    # heights' contour, not the oval, then draws the pan's edge. The heights were read off the first build (2026-12-10)
    # Iran
    ("Dasht-e Kavir", 54.6, 34.7, 300, 115, 738), ("Daryacheh-ye Namak", 51.85, 34.72, 80, 60, 792), ("Hoz-e Soltan", 51.0, 34.95, 22, 18, 809),
    ("Lake Urmia", 45.4, 37.7, 40, 75, 1275), ("Gavkhouni", 52.85, 32.2, 38, 38, 1456), ("Bakhtegan and Tashk", 53.9, 29.4, 45, 20, 1563),
    ("Maharloo", 52.8, 29.47, 12, 9, 1462), ("Jaz Murian", 58.95, 27.4, 90, 50, 371), ("Kavir-e Abarkuh", 53.55, 30.95, 45, 35, 1463),
    ("Hamun-e Helmand", 61.3, 30.85, 90, 110, 478),
    # Afghanistan and Pakistan
    ("Gowd-e Zereh", 61.85, 29.9, 50, 40, 470), ("Hamun-e Mashkel", 62.95, 28.2, 60, 40, 506), ("Hamun-e Lora", 64.9, 29.35, 35, 25, 849),
    ("Great Rann of Kutch", 70.0, 24.0, 150, 55, 4), ("Little Rann of Kutch", 71.25, 23.35, 45, 30, 5), ("Sambhar Lake", 75.08, 26.95, 14, 8, 362),
    # Arabia and the Levant
    ("Umm as Samim", 55.9, 21.45, 85, 50, 60), ("Abu Dhabi coast sabkhas", 53.4, 24.05, 130, 35, 8),
    ("Sabkhat al Jabbul", 37.55, 36.05, 18, 10, 314), ("Qa' al Jafr", 36.25, 30.3, 25, 25, 853), ("Dead Sea salt pans", 35.42, 31.1, 9, 12, -388),
    ("Qatar south sabkhas", 51.0, 24.75, 30, 20, 10),
    # Egypt (as on the Africa map)
    ("Siwa salt lakes", 25.6, 29.2, 50, 14, -12), ("Qattara Depression", 27.5, 29.7, 190, 90, -40),
    # Central Asia, the Caspian and the steppe
    ("Aral Sea dry bed", 59.9, 45.0, 175, 185, 47),
    ("Garabogazköl shores", 53.6, 41.3, 85, 70, -20), ("Ebinur Lake", 82.9, 44.9, 35, 25, 200), ("Ayding Lake", 89.25, 42.65, 22, 15, -150),
    ("Lake Elton", 46.65, 49.13, 10, 9, -18), ("Lake Baskunchak", 46.90, 48.20, 8, 7, -24), ("Tuz Gölü", 33.4, 38.8, 30, 45, 908),
    ("Sivash", 34.6, 45.9, 45, 30, 3),
]
DUNE_FIELDS = [  # name, longitude, latitude, half width (km east-west), half height (km north-south): ovals round
    # dune fields, from Muse's table of 2026-12-08 as the critics corrected it (boxes turned into ovals, trimmed off
    # the towns the critics flagged), with a few more from general knowledge. A big irregular sand sea is several
    # ovals; the Dahna, a thin arc, a chain of small ones. Only ground at least half bare inside an oval becomes dunes
    # Arabia
    ("Rub' al Khali", 50.0, 19.8, 480, 300), ("Rub' al Khali, east", 54.5, 22.2, 200, 110), ("Rub' al Khali, west", 45.8, 18.4, 130, 110),
    ("Ramlat al Sab'atayn", 46.3, 15.7, 90, 45), ("Great Nafud", 41.0, 28.3, 145, 112), ("Wahiba Sands", 58.72, 21.62, 39, 92),
    ("Jafurah", 49.8, 24.8, 45, 130), ("Nafud ad Dahy", 44.4, 22.8, 35, 110),
    ("Dahna 1", 43.0, 27.7, 35, 30), ("Dahna 2", 44.0, 27.3, 35, 30), ("Dahna 3", 45.0, 26.9, 35, 30), ("Dahna 4", 45.9, 26.4, 35, 30),
    ("Dahna 5", 46.6, 25.85, 32, 32), ("Dahna 6", 47.2, 25.25, 30, 35), ("Dahna 7", 47.55, 24.55, 28, 40), ("Dahna 8", 47.8, 23.75, 28, 45),
    ("Dahna 9", 48.05, 22.9, 28, 45), ("Dahna 10", 48.3, 22.0, 30, 45),
    ("North Sinai dunes", 33.4, 30.85, 75, 25),
    # Egypt's Western Desert (as on the Africa map)
    ("Great Sand Sea", 26.000, 26.650, 149.1, 350.3), ("Farafra Sand Sea", 28.300, 26.300, 69.8, 77.8), ("Selima Sand Sea", 28.500, 21.750, 206.6, 139.0),
    # Iran, Afghanistan, Pakistan, India (Rig-e Jenn, in the Kavir, was tried and cut the salt flat with an oval)
    ("Rig-e Yalan (Lut sand sea)", 59.2, 30.0, 50, 75), ("Maranjab sands", 51.95, 34.2, 25, 12),
    ("Registan", 65.3, 30.7, 140, 80), ("Kharan Desert", 65.0, 28.15, 50, 40), ("Thar Desert", 71.5, 26.8, 240, 290), ("Thal Desert", 71.6, 31.4, 45, 120),
    # Turan and the Kazakh deserts
    ("Karakum, central", 59.5, 39.6, 230, 155), ("Karakum, west", 56.5, 40.3, 140, 100), ("Karakum, south-east", 63.0, 38.8, 100, 85),
    ("Kyzylkum", 63.5, 42.3, 250, 230), ("Aral Karakum", 63.0, 46.7, 125, 90), ("Large Barsuki", 59.5, 47.2, 55, 75),
    ("Muyunkum", 71.9, 43.9, 150, 80), ("Saryesik-Atyrau", 76.5, 45.3, 150, 65), ("Taukum", 75.5, 44.3, 100, 35),
    ("Ryn-Peski", 48.300, 47.400, 110.0, 70.0), ("Sarykum", 47.230, 43.010, 2.5, 2.5),
    # the Tarim and Dzungaria
    ("Taklamakan", 83.0, 39.0, 480, 200), ("Taklamakan, west", 78.8, 38.8, 130, 110), ("Gurbantunggut", 87.3, 45.4, 190, 95),
]

COVER_COLOURS = {  # what each kind of cover looks like from above, where the biome does not say otherwise
    "tree": (44, 72, 44), "shrub": (138, 128, 92), "grass": (164, 154, 102), "crop": (152, 152, 94),
    "built": (152, 146, 138), "bare": (190, 172, 142), "wetland": (84, 108, 84), "water": (72, 132, 170),
    "snow": (242, 245, 250), "moss": (120, 120, 98),
}
BIOME_COLOURS = {  # by Ecoregions 2017's biome: the kinds of cover that look different there
    "Deserts & Xeric Shrublands": {"tree": (88, 98, 64), "shrub": (162, 146, 112), "grass": (184, 168, 126), "crop": (154, 152, 96), "bare": (196, 176, 144)},  # the grey-tan of the Iranian plateau and the gravel plains; the sand seas get their colour from the dunes
    "Temperate Grasslands, Savannas & Shrublands": {"tree": (58, 82, 50), "shrub": (148, 138, 98), "grass": (170, 160, 106), "crop": (164, 156, 100), "bare": (184, 170, 140)},  # the khaki Kazakh steppe
    "Montane Grasslands & Shrublands": {"tree": (48, 74, 48), "shrub": (140, 130, 98), "grass": (150, 144, 104), "bare": (166, 154, 136)},  # the Pamir, Tibet, the Iranian ranges: grey-brown
    "Temperate Conifer Forests": {"tree": (28, 54, 36), "shrub": (98, 108, 74), "grass": (124, 138, 84), "bare": (146, 140, 132)},  # dark spruce and juniper of the Tian Shan, the Elburz
    "Temperate Broadleaf & Mixed Forests": {"tree": (32, 64, 38), "shrub": (98, 112, 70), "grass": (122, 146, 78), "crop": (148, 154, 92), "bare": (186, 170, 140)},  # the dark Caucasus and Hyrcanian forests, the farmland of Russia; its bare ground is the Tarim's river forests among the sand
    "Boreal Forests/Taiga": {"tree": (30, 54, 38), "shrub": (88, 96, 66), "grass": (116, 124, 80), "wetland": (96, 102, 76)},
    "Mediterranean Forests, Woodlands & Scrub": {"tree": (58, 80, 48), "shrub": (128, 120, 82), "grass": (186, 168, 114), "crop": (180, 164, 112), "bare": (196, 174, 140)},  # tawny Anatolian and Levantine coasts
    "Flooded Grasslands & Savannas": {"grass": (130, 138, 92), "wetland": (78, 104, 78), "bare": (200, 188, 160)},  # the Mesopotamian marshes, the Rann
    "Mangroves": {"tree": (44, 88, 58)},
    "Tropical & Subtropical Moist Broadleaf Forests": {"tree": (32, 80, 40), "shrub": (98, 124, 66), "grass": (124, 148, 76), "crop": (140, 156, 84), "bare": (176, 136, 104)},
    "Tropical & Subtropical Dry Broadleaf Forests": {"tree": (72, 96, 54), "shrub": (136, 128, 82), "grass": (160, 150, 94), "crop": (156, 150, 92), "bare": (182, 148, 112)},
    "Tropical & Subtropical Grasslands, Savannas & Shrublands": {"tree": (74, 96, 54), "shrub": (140, 132, 88), "grass": (174, 162, 108), "bare": (196, 170, 130)},  # the Sahel and south Arabia's fog woodlands
    "Tropical & Subtropical Coniferous Forests": {"tree": (46, 76, 48)},
    "N/A": {"bare": (150, 148, 146)},  # the rock and ice of the high Himalaya and Karakoram
}
SURFACE_TINT = {  # the surface the rig will meet shows through the cover: its colour, and how strongly
    "mud": ((96, 90, 76), 0.35), "sand": ((214, 186, 140), 0.3), "dunes": ((226, 148, 90), 0.7),  # the sand seas pale orange-red
    "dirt": ((140, 114, 88), 0.12), "rock": ((134, 128, 120), 0.35), "ice": ((244, 247, 250), 0.7),
}

CREDITS = [
    "Heights: Terrain Tiles (Mapzen/Tilezen on AWS). SRTM and GMTED2010 data courtesy of the U.S. Geological Survey. Global ETOPO1 terrain data U.S. National Oceanic and Atmospheric Administration.",
    "Land cover: (c) ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium, CC BY 4.0.",
    "Sand: not measured. A guess from land cover, slope and ecoregion, with the known dune fields and salt flats put in by hand.",
    "Place names and rivers: Natural Earth, public domain. Towns: GeoNames (via the cities.json list), CC BY 4.0.",
    "Ecoregions: Ecoregions 2017 (Dinerstein et al.), (c) Resolve, CC BY 4.0.",
]


def find(grid, work, cover, slope, pack):
    """sand_guess.find, but each salt pan is the part of its oval below its height (see SALT_PANS)."""
    import numpy as np
    from scipy import ndimage

    import heights
    import sand_guess
    from grid import Grid

    from types import SimpleNamespace
    plain = SimpleNamespace(SAND_BIOMES=pack.SAND_BIOMES, SAND_UNDER_COVER=pack.SAND_UNDER_COVER, DUNE_FIELDS=pack.DUNE_FIELDS, SALT_PANS=[])
    sand, _, dunes = sand_guess.find(grid, work, cover, slope, plain)  # its salt pans would be the bare ovals
    salt = np.zeros(grid.shape, bool)
    dx, dy = (grid.east - grid.west) / grid.width, (grid.north - grid.south) / grid.height
    for _, lon, lat, across_km, down_km, *rule in pack.SALT_PANS:
        oval = sand_guess._oval(grid, lon, lat, across_km, down_km)
        if not rule:
            salt |= oval
            continue
        rows, columns = np.nonzero(oval.any(axis=1))[0], np.nonzero(oval.any(axis=0))[0]
        margin = int(np.ceil(rule[1] / sand_guess.KM_PER_DEGREE / dy)) if len(rule) > 1 else 0  # room for the lowest ground round the edge
        r0, r1 = max(rows[0] - margin, 0), min(rows[-1] + 1 + margin, grid.height)
        c0, c1 = max(columns[0] - margin, 0), min(columns[-1] + 1 + margin, grid.width)
        part = Grid(grid.west + c0 * dx, grid.west + c1 * dx, grid.north - r0 * dy, grid.north - r1 * dy, c1 - c0)
        assert part.shape == (r1 - r0, c1 - c0), (part.shape, r1 - r0, c1 - c0)
        metres = heights.load(part, work, True)
        if len(rule) > 1:  # no more than rule[0] m above the lowest ground within rule[1] km
            reach = max(int(rule[1] / sand_guess.KM_PER_DEGREE / dy), 1)
            low = ndimage.minimum_filter(metres, size=2 * reach + 1)
            under = metres <= low + rule[0]
        else:
            under = metres <= rule[0]
        salt[r0:r1, c0:c1] |= oval[r0:r1, c0:c1] & under
    return sand, salt & ~sand, dunes
