"""The South Asia pack: India, Sri Lanka, Bangladesh, Nepal, Bhutan and Pakistan, with the Maldives' northern
atolls down to Malé, the Andaman and Nicobar Islands, the whole of the Himalaya from Nanga Parbat to Namcha Barwa,
the Karakoram and the Hindu Kush, and the south of the Tibetan plateau to the Kunlun. The box also takes in
Afghanistan south of Mazar-i-Sharif, Iran's Sistan and Baluchestan, Myanmar west of the Salween, the corner of
Yunnan and Sichuan west of 98 degrees, the Tarim's south edge at Hotan, and Sumatra's northern tip at Aceh: that
land is mapped, and named lightly by hand. Every ecoregion that reaches the box is kept (94 of them, under the
country map's 255), so Tibet keeps its Palearctic ones and Aceh its Sumatran ones."""
from packs.south_asia_names import BIG_WATERS, BY_HAND, CAPITALS, CREEKS, NAMES_LEFT_OUT, OTHER_KIND, RENAMED, TOWNS_FIRST, TOWNS_LEFT_OUT  # the hand lists of names

NAME = "South Asia"
WEST, EAST = 60.0, 98.0   # from the Sistan basin (all of Pakistan) to the Salween, past Namcha Barwa and the Myanmar coast
NORTH, SOUTH = 37.5, 4.0  # 37.5 takes in the whole Karakoram and Hindu Kush (Khunjerab Pass is at 36.85, the Wakhan at 37)
# and the Kunlun's south face; 4.0 takes in Sri Lanka's south coast (5.9) and the Maldives down to Malé (4.17)
WIDTH = 11552  # pixels across: 38 by 33.5 degrees makes the height 10184 (exactly, and even, as the land map needs),
# 117.6 million pixels, a little under the Middle East's 119.7 million (the most the map builder's memory holds with
# the land cover read); a pixel is 366 m north to south, and east to west 365 m at Malé and 290 m at the north edge
MEND_HEIGHTS = True
COUNTRIES = {  # whose towns the map names: India, Pakistan, Bangladesh, Sri Lanka, Nepal, Bhutan and the Maldives.
    # Afghanistan, Iran, Myanmar, China (Tibet and the Tarim's edge), Tajikistan and Aceh are other packs' country,
    # named by hand with their big towns and the towns of the overland routes
    "IN", "PK", "BD", "LK", "NP", "BT", "MV"}

REALMS = ("Indomalayan", "Palearctic", "N/A")  # of Ecoregions 2017: the plains, the peninsula and the hills of the
# east are Indomalayan; the Himalaya above the forests, Tibet, the Indus and Baluchistan Palearctic; N/A the ice
ECOREGIONS_LEFT_OUT = ()
RIVER_FILES = ("ne_10m_rivers_lake_centerlines",)  # of Natural Earth
LAKE_FILES = ("ne_10m_lakes",)

# As on the other continents: sloping ground is rock unless it keeps its soil. The Western Ghats, the Himalayan
# foothills and the hills of the north-east are forested, and keep their soil on steep slopes; the terraced and
# grassed hills a little way. The bare ranges of Baluchistan, the Karakoram and Ladakh are rock. A judgement.
SOIL_ON_SLOPES = {"forest": 0.35, "forest_slope": 0.6, "grass": 0.6, "grass_slope": 0.12}
SAND = "packs.south_asia"  # nothing measures the sand here either, so a guess: this module's find, below
SAND_ECOREGIONS = (  # where bare, gently sloping ground is taken for sand (sand_guess's rule, by ecoregion and not by
    # biome: the Deccan's and the Aravalli's thorn scrub are in the deserts biome too, and their bare ground is rock and red soil)
    "Thar desert", "Indus Valley desert", "Registan-North Pakistan sandy desert", "South Iran Nubo-Sindian desert and semi-desert",
    "Central Persian desert basins", "Baluchistan xeric woodlands", "Taklimakan desert", "Qaidam Basin semi-desert",
)
SANDY_ECOREGIONS = ("Thar desert", "Indus Valley desert")  # sand under its grass and scrub: the Thar and the Thal are old
# dunes and sand sheets, most of them held by grass and scrub, so all their open ground that is not steep is sand
# (farmland, trees and towns are not: the canal colonies of Bikaner and the Thal are farmed sand, but a rig meets a field)
SANDY_COVERED = 0.5  # of a pixel under crops, trees, buildings or water, above which a sandy ecoregion's ground is not called sand
SALT_PANS = [  # name, longitude, latitude, half width and half height (km), and how high (m) the salt reaches: the salt
    # flats and dry lakes, from general knowledge, cut by the heights as on the Middle East map (an oval alone is drawn as
    # a white oval): below the metres given, or (where a last number, km, is given) no more than that many metres above
    # the lowest ground within that many km. The Middle East build's ovals and heights left a hard oval edge on the Rann,
    # Sistan and Lora; these were widened and their heights lowered (2026-12-10) until under 3 % of each oval's rim is salt
    ("Great Rann of Kutch", 69.9, 23.95, 175, 75, 3), ("Little Rann of Kutch", 71.2, 23.25, 75, 55, 3), ("Sambhar Lake", 75.08, 26.95, 14, 8, 362),
    ("Hamun-e Helmand", 61.35, 30.8, 140, 150, 478), ("Gowd-e Zereh", 61.85, 29.85, 75, 55, 470), ("Hamun-e Mashkel", 62.95, 28.2, 60, 40, 506),
    ("Hamun-e Lora", 64.9, 29.35, 55, 40, 3, 10),
    ("Qarhan salt flats", 94.8, 36.95, 150, 55, 2686),  # the Qaidam's floor, at 2,680 m: the box's north edge cuts it
]
DUNE_FIELDS = [  # name, longitude, latitude, half width (km east-west), half height (km north-south), and the least share of
    # a pixel bare for it to be dunes (sand_guess's 0.5 if not given): ovals round dune fields, from Muse's lists and
    # general knowledge. The Thar's dunes are held by grass and scrub, so its ovals take ground less bare; a big field
    # is several ovals, kept off the Rann and the canal farmland
    # the Thar and Cholistan
    ("Jaisalmer dunes", 70.75, 26.75, 110, 95, 0.35), ("Barmer dunes", 71.2, 25.85, 80, 60, 0.4), ("Bikaner dunes", 72.6, 27.85, 120, 75, 0.4),
    ("Churu dunes", 74.4, 28.1, 60, 55, 0.45), ("Phalodi dunes", 72.2, 27.0, 60, 45, 0.4), ("Cholistan", 71.6, 28.45, 140, 60, 0.35),
    ("Tharparkar dunes", 70.1, 25.05, 60, 50, 0.4), ("Nara Desert", 69.45, 26.55, 45, 85, 0.4), ("Thal Desert", 71.6, 31.4, 45, 120, 0.4),
    # Baluchistan, Sistan and Registan
    ("Registan", 65.3, 30.7, 140, 80), ("Kharan Desert", 65.0, 28.15, 50, 40), ("Chagai dunes", 63.6, 28.85, 75, 25),
    ("Sistan sands", 61.75, 30.25, 30, 40),
    # the cold deserts of Ladakh and Baltistan, and the coast
    ("Hunder dunes", 77.48, 34.58, 6, 3), ("Katpana Desert", 75.56, 35.3, 6, 3),
    ("Teri dunes", 77.95, 8.45, 12, 18), ("Manalkadu dunes", 80.25, 9.74, 9, 4),
    # the Tarim's south edge
    ("Taklamakan", 83.0, 39.0, 480, 200), ("Taklamakan, west", 78.8, 38.8, 130, 110),
]

COVER_COLOURS = {  # what each kind of cover looks like from above, where the biome does not say otherwise
    "tree": (40, 72, 42), "shrub": (132, 126, 88), "grass": (160, 150, 100), "crop": (156, 152, 96),
    "built": (152, 146, 138), "bare": (186, 168, 140), "wetland": (80, 106, 82), "water": (72, 132, 170),
    "snow": (242, 245, 250), "moss": (120, 120, 98),
}
BIOME_COLOURS = {  # by Ecoregions 2017's biome: the kinds of cover that look different there
    "Tropical & Subtropical Moist Broadleaf Forests": {"tree": (26, 70, 36), "shrub": (92, 120, 62), "grass": (122, 146, 74), "crop": (144, 150, 88), "bare": (172, 132, 100)},  # the dark Ghats and north-east; the Gangetic plain's green fields
    "Tropical & Subtropical Dry Broadleaf Forests": {"tree": (64, 90, 50), "shrub": (142, 130, 86), "grass": (170, 154, 102), "crop": (164, 152, 100), "bare": (184, 150, 112)},  # the tan Deccan and Irrawaddy dry zone
    "Deserts & Xeric Shrublands": {"tree": (86, 96, 62), "shrub": (166, 148, 108), "grass": (186, 168, 122), "crop": (166, 156, 102), "bare": (198, 178, 142)},  # the Thar, Baluchistan and the Deccan's thorn scrub: pale tan
    "Montane Grasslands & Shrublands": {"tree": (46, 72, 46), "shrub": (138, 128, 96), "grass": (150, 142, 104), "bare": (162, 150, 132)},  # Tibet, Ladakh, the high Hindu Kush: grey-brown
    "Temperate Conifer Forests": {"tree": (26, 52, 36), "shrub": (96, 106, 72), "grass": (122, 136, 84), "bare": (144, 138, 130)},  # the dark deodar and fir belt
    "Temperate Broadleaf & Mixed Forests": {"tree": (30, 62, 38), "shrub": (96, 110, 68), "grass": (120, 142, 78), "crop": (146, 150, 92), "bare": (176, 162, 136)},
    "Tropical & Subtropical Coniferous Forests": {"tree": (42, 72, 44), "shrub": (110, 116, 74), "grass": (140, 146, 90)},  # the chir pine belt
    "Tropical & Subtropical Grasslands, Savannas & Shrublands": {"tree": (52, 82, 48), "shrub": (118, 128, 76), "grass": (138, 148, 82)},  # the Terai's tall grass
    "Temperate Grasslands, Savannas & Shrublands": {"tree": (58, 82, 50), "shrub": (148, 138, 98), "grass": (170, 160, 106), "bare": (184, 170, 140)},
    "Flooded Grasslands & Savannas": {"grass": (140, 140, 98), "wetland": (90, 106, 84), "bare": (196, 186, 164)},  # the Rann
    "Mangroves": {"tree": (30, 72, 44), "wetland": (34, 74, 48)},  # the Sundarbans: dark, as the forest it is (the mud tint greys it)
    "N/A": {"bare": (150, 148, 146)},  # the rock and ice of the high Himalaya and Karakoram
}
SURFACE_TINT = {  # the surface the rig will meet shows through the cover: its colour, and how strongly
    "mud": ((96, 90, 76), 0.35), "sand": ((212, 186, 140), 0.35), "dunes": ((218, 180, 128), 0.6),  # the Thar's sand is pale buff, not the Arabian red
    "dirt": ((140, 114, 88), 0.12), "rock": ((132, 126, 118), 0.35), "ice": ((244, 247, 250), 0.7),
}

CREDITS = [
    "Heights: Terrain Tiles (Mapzen/Tilezen on AWS). SRTM and GMTED2010 data courtesy of the U.S. Geological Survey. Global ETOPO1 terrain data U.S. National Oceanic and Atmospheric Administration.",
    "Land cover: (c) ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium, CC BY 4.0.",
    "Sand: not measured. A guess from land cover, slope and ecoregion, with the known dune fields and salt flats put in by hand.",
    "Place names and rivers: Natural Earth, public domain. Towns: GeoNames (via the cities.json list), CC BY 4.0.",
    "Ecoregions: Ecoregions 2017 (Dinerstein et al.), (c) Resolve, CC BY 4.0.",
]


def find(grid, work, cover, slope, pack):
    """sand_guess.find, with three changes: the desert rule holds in the ecoregions named (SAND_ECOREGIONS), not the
    whole biome; the open ground of the sandy ecoregions (SANDY_ECOREGIONS) is sand; a dune field may take ground less
    bare than sand_guess's half (DUNE_FIELDS' last number). And each salt pan is the part of its oval below its height
    (see SALT_PANS), as on the Middle East map."""
    import numpy as np
    from scipy import ndimage

    import country
    import heights
    import sand_guess
    import surfaces
    from grid import Grid

    desert = country.within(grid, work, names=pack.SAND_ECOREGIONS)
    sandy = country.within(grid, work, names=pack.SANDY_ECOREGIONS)
    sand = np.zeros(grid.shape, bool)
    for start in range(0, grid.height, surfaces.BAND):  # in bands, to keep memory down
        rows = slice(start, min(start + surfaces.BAND, grid.height))
        bare, steep = cover.share("bare", rows), slope[rows]
        covered = sum(cover.share(kind, rows) for kind in ("crop", "tree", "built", "water", "wetland"))
        sand[rows] = ((desert[rows] & (bare >= sand_guess.BASIN_BARE) & (steep >= surfaces.SALT_LAKE_SLOPE) & (steep < sand_guess.BASIN_STEEPEST))
                      | (sandy[rows] & (steep < surfaces.ROCK_SLOPE) & (covered < pack.SANDY_COVERED)))
    del desert, sandy
    dunes = np.zeros(grid.shape, bool)
    for _, lon, lat, across_km, down_km, *least in pack.DUNE_FIELDS:
        oval = sand_guess._oval(grid, lon, lat, across_km, down_km)
        rows = np.nonzero(oval.any(axis=1))[0]
        if len(rows) == 0:
            continue
        band = slice(rows[0], rows[-1] + 1)
        dunes[band] |= oval[band] & (cover.share("bare", band) >= (least[0] if least else sand_guess.DUNE_BARE))
    sand |= dunes

    salt = np.zeros(grid.shape, bool)
    dy = (grid.north - grid.south) / grid.height
    dx = (grid.east - grid.west) / grid.width
    for _, lon, lat, across_km, down_km, *rule in pack.SALT_PANS:
        oval = sand_guess._oval(grid, lon, lat, across_km, down_km)
        rows, columns = np.nonzero(oval.any(axis=1))[0], np.nonzero(oval.any(axis=0))[0]
        if len(rows) == 0:
            continue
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
