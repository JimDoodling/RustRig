"""The East Asia pack: China east of the Middle East pack's 90 E (and of 88 E, Turpan and the Lop basin), Mongolia,
both Koreas, Taiwan and Hainan, with the Gobi and its sand seas (Badain Jaran, Tengger, Kumtag, Kubuqi, Mu Us,
Hunshandake, Horqin), the Loess Plateau, the Ordos, the Qaidam, the north and east of the Tibetan plateau, the
Hengduan's gorges, Inner Mongolia's grassland, Manchuria and the Amur. The box also takes in Russia from Lake
Baikal, Tuva and Khakassia to the Amur and Vladivostok, Bhutan, Bengal and the Indian north-east east of 88 E,
Bangladesh, northern Myanmar, Laos, Thailand and Vietnam north of 18 N, the north tip of Luzon, the Ryukyus, and
Japan's western edge (Kyushu, Shikoku and Honshu west of 135 E): that land is mapped, and named lightly by hand.
Every ecoregion that reaches the box is kept (102 of them, under the country map's 255), so Taiwan, Hainan and the
south keep their Indomalayan ones and Tibet and the Gobi their Palearctic ones."""
from packs.east_asia_names import BIG_WATERS, BY_HAND, CAPITALS, CREEKS, NAMES_LEFT_OUT, OTHER_KIND, RENAMED, TOWNS_FIRST, TOWNS_LEFT_OUT  # the hand lists of names

NAME = "East Asia"
WEST, EAST = 88.0, 135.0  # from Turpan, the Lop basin and Kangchenjunga to the Ussuri and Vladivostok (Khabarovsk, at
# 135.07, is just outside)
NORTH, SOUTH = 54.0, 18.0  # 54 takes in the south half of Lake Baikal, the Amur's whole course and Skovorodino;
# 18 takes in Hainan's south coast at Sanya (18.2) and the north of Luzon, Laos and Vietnam
WIDTH = 12408  # pixels across: 47 by 36 degrees makes the height 9504 (exactly, and even, as the land map needs),
# 117.9 million pixels, a little under the Middle East's 119.7 million (the most the map builder's memory holds with
# the land cover read); a pixel is 421 m north to south, and east to west 400 m at Sanya and 248 m at the north edge
MEND_HEIGHTS = True
COUNTRIES = {  # whose towns the map names: China (with Tibet, Inner Mongolia and Xinjiang east of 88 E), Mongolia, the
    # two Koreas, Taiwan, Hong Kong and Macau. Russia, Japan, India, Bangladesh, Bhutan, Myanmar, Laos, Thailand, Vietnam
    # and the Philippines are other packs' country, named by hand with their big towns and the towns of the overland routes
    "CN", "MN", "KR", "KP", "TW", "HK", "MO"}

REALMS = ("Palearctic", "Indomalayan", "N/A")  # of Ecoregions 2017: south China, Taiwan, Hainan, Indochina and Bengal are
# Indomalayan; the rest of China, Mongolia, Korea, Siberia and Japan Palearctic; N/A the ice
ECOREGIONS_LEFT_OUT = ()
RIVER_FILES = ("ne_10m_rivers_lake_centerlines",)  # of Natural Earth
LAKE_FILES = ("ne_10m_lakes",)

# As on the other continents: sloping ground is rock unless it keeps its soil. The forests of south China, Taiwan,
# Korea, Manchuria and the Hengduan keep it on steep slopes; the loess hills and the grassed steppe a little way.
# The bare ranges of the Gobi Altai, the Beishan, the Kunlun and the Qilian's dry side are rock. A judgement.
SOIL_ON_SLOPES = {"forest": 0.35, "forest_slope": 0.6, "grass": 0.6, "grass_slope": 0.12}
SAND = "packs.east_asia"  # nothing measures the sand here either, so a guess: this module's find, below
SAND_ECOREGIONS = (  # where bare, gently sloping ground is taken for sand (sand_guess's rule, by ecoregion and not by
    # biome): the Lop basin and the Kumtag (the Taklamakan's ecoregion) and the Qaidam. The Gobi is mostly gravel: its
    # ecoregions (the Alashan, the Eastern Gobi, the Great Lakes and the Gobi Lakes basins, Dzungaria) are left out, so
    # their bare plains stay hard ground, and their sand seas are the dune fields below
    "Taklimakan desert", "Qaidam Basin semi-desert",
)
SANDY_ECOREGIONS = ()  # no ecoregion here is sand all through: the sandy lands of the Ordos, the Horqin and the
# Hunshandake lie within the steppe's and the loess's ecoregions, and are dune fields below, with a lower bare share
SANDY_COVERED = 0.5  # of a pixel under crops, trees, buildings or water, above which a sandy ecoregion's ground is not called sand
SALT_PANS = [  # name, longitude, latitude, half width and half height (km), and how high (m) the salt reaches: the salt
    # flats and dry lakes, from general knowledge, cut by the heights as on the South Asia map: below the metres given,
    # or (where a last number, km, is given) no more than that many metres above the lowest ground within that many km.
    # The ovals were moved and widened and the heights set (read off the height tiles before the build, 2026-12-11) until
    # under 3 % of each oval's rim is salt. Sogo Nur, Kunteyi and Mahai were tried and left out: their low ground did not
    # sit where the ovals put them, or ran on far outside
    # the Lop basin (the dry "Great Ear", 791 m), Turpan (Ayding, 150 m below the sea) and Barkol
    ("Lop Nur", 90.6, 40.15, 130, 65, 791), ("Ayding Lake", 89.3, 42.65, 30, 15, -150), ("Barkol Lake", 92.8, 43.67, 14, 8, 1581),
    # the Qaidam (its floor at 2,680 m)
    ("Qarhan salt flats", 95.0, 36.95, 160, 55, 2686), ("Xitai and Dongtai Jinair", 93.6, 37.45, 45, 20, 2686),
    ("Da Qaidam salt lake", 95.22, 37.85, 14, 8, 3151), ("Chaka Salt Lake", 99.08, 36.72, 22, 10, 3061),
    # the Alashan and the Ejin (the Juyan basin's dry lakes, which fall along the Ejin river: by the lowest ground)
    ("Jilantai salt lake", 105.65, 39.72, 20, 15, 1022), ("Gaxun Nur", 100.65, 42.4, 30, 24, 4, 30),
    # Mongolia: the Ongi river's dry end
    ("Ulaan Nuur", 103.65, 44.52, 22, 15, 5, 30),
    # Shanxi
    ("Yuncheng salt lake", 110.95, 34.98, 25, 10, 322),
]
DUNE_FIELDS = [  # name, longitude, latitude, half width (km east-west), half height (km north-south), and the least share of
    # a pixel bare for it to be dunes (sand_guess's 0.5 if not given): ovals round dune fields, from Muse's reviewed dune
    # table (2026-12-08) and beach and wild-place lists (2026-12-10), and general knowledge. The sandy lands of the Mu Us,
    # Inner Mongolia, the Horqin and Mongolia's grass-held fields take ground less bare; a long field is several ovals.
    # A field with no bare share of its own is a sand sea of the bare desert, drawn by its relief (see dune_fields)
    # the Lop basin, the Kumtag and the Hexi corridor
    ("Taklamakan", 83.0, 39.0, 480, 200), ("Kumtag Desert", 92.5, 40.15, 150, 65), ("Mingsha Shan", 94.72, 39.97, 35, 14),
    ("Gurbantunggut", 87.3, 45.4, 190, 95),
    # the Alashan: Badain Jaran (Wikipedia's centre, 49,000 km2), Tengger, Ulan Buh
    ("Badain Jaran", 102.2, 40.1, 135, 110), ("Tengger Desert", 104.5, 38.7, 100, 115), ("Ulan Buh Desert", 106.4, 40.0, 45, 65),
    # the Ordos: the Kubuqi (a strip along the Yellow River's south bank) and the Mu Us
    ("Kubuqi, west", 107.9, 40.25, 60, 30), ("Kubuqi, middle", 109.0, 40.25, 70, 30), ("Kubuqi, east", 110.3, 40.25, 60, 25),
    ("Mu Us", 108.9, 38.5, 150, 95, 0.35),
    # Inner Mongolia and the north-east
    ("Hunshandake", 114.8, 42.8, 170, 55, 0.35), ("Horqin", 121.5, 43.2, 170, 90, 0.35), ("Hulunbuir sands", 119.0, 49.0, 90, 30, 0.35),
    # Mongolia: Khongoryn Els (a strip 100 km long and 6-12 km wide at the foot of the Gobi Altai, round 43.78 N 102.25 E)
    ("Khongoryn Els, west", 101.6, 43.9, 22, 6), ("Khongoryn Els, middle", 102.1, 43.83, 22, 6), ("Khongoryn Els, east", 102.6, 43.73, 22, 6),
    ("Mongol Els", 97.6, 47.65, 80, 12, 0.3), ("Elsen Tasarkhai", 103.75, 47.33, 40, 5, 0.3), ("Böörög Deliin Els", 93.6, 50.0, 60, 18, 0.3),
    # Korea's coast
    ("Sinduri dunes", 126.185, 36.845, 2, 1),
]

# A sand sea in the bare desert (a DUNE_FIELDS entry with no bare share of its own) is all bare, so an oval drawn there
# comes out as an oval of dunes. There the dunes are found by their relief instead: the heights' ripple a few km
# across (the heights less their mean over DUNE_RIPPLE pixels; its spread over DUNE_SPREAD pixels) stands out over a
# sand sea and not over a gravel plain, so ground that ripples more than DUNE_RELIEF_M on a broad slope under
# DUNE_BROAD_SLOPE (ranges ripple too, but on a slope) is dunes; out past 0.7 of the oval it must ripple more (the
# threshold grows e-fold for each further third of the oval), out to DUNE_REACH times the oval, and only where it joins
# the field's core. The core is the middle of the oval, its edge made ragged by a smooth noise (DUNE_NOISE
# pixels between knots) so that no oval shows. A judgement, tuned on the Badain Jaran and the Tengger (2026-12-11)
DUNE_RIPPLE, DUNE_SPREAD, DUNE_BROAD = 6.0, 4.0, 15.0  # pixels (sigma of the gaussian)
DUNE_RELIEF_M = 8.0
DUNE_BROAD_SLOPE = 0.02
DUNE_CORE = 0.6
DUNE_REACH = 1.5
DUNE_NOISE = 64

COVER_COLOURS = {  # what each kind of cover looks like from above, where the biome does not say otherwise
    "tree": (38, 70, 42), "shrub": (128, 124, 88), "grass": (156, 150, 100), "crop": (150, 150, 94),
    "built": (152, 146, 138), "bare": (186, 166, 136), "wetland": (80, 106, 82), "water": (72, 132, 170),
    "snow": (242, 245, 250), "moss": (120, 120, 98),
}
BIOME_COLOURS = {  # by Ecoregions 2017's biome: the kinds of cover that look different there
    "Deserts & Xeric Shrublands": {"tree": (86, 96, 62), "shrub": (160, 144, 110), "grass": (178, 162, 120), "crop": (156, 152, 98), "bare": (193, 162, 124)},  # the Gobi's gravel (Muse's #C1A27C, Dornogovi); the sand seas get their colour from the dunes
    "Temperate Grasslands, Savannas & Shrublands": {"tree": (56, 80, 48), "shrub": (140, 134, 94), "grass": (158, 154, 98), "crop": (158, 154, 98), "bare": (180, 164, 134)},  # the khaki Mongolian and Inner Mongolian steppe
    "Montane Grasslands & Shrublands": {"tree": (46, 72, 46), "shrub": (128, 122, 88), "grass": (141, 133, 78), "bare": (162, 150, 132)},  # Tibet's alpine steppe (Muse's #8D854E), the Khangai
    "Temperate Conifer Forests": {"tree": (26, 52, 36), "shrub": (96, 106, 72), "grass": (122, 136, 84), "bare": (144, 138, 130)},  # dark larch, spruce and fir of the Altai, the Khangai, the Qilian and the Hengduan
    "Temperate Broadleaf & Mixed Forests": {"tree": (30, 64, 38), "shrub": (96, 112, 70), "grass": (122, 144, 80), "crop": (148, 150, 92), "bare": (186, 154, 117)},  # Korea's and Manchuria's dark forests, the North China Plain's fields; bare ground the loess (Muse's #BA9A75)
    "Boreal Forests/Taiga": {"tree": (30, 54, 38), "shrub": (88, 96, 66), "grass": (116, 124, 80), "wetland": (96, 102, 76)},
    "Tundra": {"shrub": (112, 110, 84), "grass": (128, 124, 92), "bare": (148, 142, 132)},
    "Flooded Grasslands & Savannas": {"grass": (134, 140, 92), "wetland": (78, 104, 78), "bare": (190, 180, 156)},  # the Amur's meadows, the Bohai's saline flats
    "Mangroves": {"tree": (30, 72, 44), "wetland": (34, 74, 48)},  # the Sundarbans: dark, as the forest it is
    "Tropical & Subtropical Moist Broadleaf Forests": {"tree": (26, 70, 36), "shrub": (92, 120, 62), "grass": (122, 146, 74), "crop": (140, 152, 86), "bare": (172, 132, 100)},  # south China's, Taiwan's and Indochina's dark green hills; the red earth
    "Tropical & Subtropical Dry Broadleaf Forests": {"tree": (64, 90, 50), "shrub": (142, 130, 86), "grass": (170, 154, 102), "crop": (164, 152, 100), "bare": (184, 150, 112)},  # the Irrawaddy's dry zone
    "Tropical & Subtropical Grasslands, Savannas & Shrublands": {"tree": (52, 82, 48), "shrub": (118, 128, 76), "grass": (138, 148, 82)},  # the Terai's and the Dooars' tall grass
    "Tropical & Subtropical Coniferous Forests": {"tree": (42, 72, 44), "shrub": (110, 116, 74), "grass": (140, 146, 90)},
    "N/A": {"bare": (150, 148, 146)},  # the rock and ice of the eastern Himalaya and Namcha Barwa
}
SURFACE_TINT = {  # the surface the rig will meet shows through the cover: its colour, and how strongly
    "mud": ((96, 90, 76), 0.35), "sand": ((210, 184, 138), 0.3), "dunes": ((218, 164, 96), 0.65),  # the Alashan's sand gold (Muse's #D9A15C, Badain Jaran), not the Arabian red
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
    """sand_guess.find, with three changes, as on the South Asia map: the desert rule holds in the ecoregions named
    (SAND_ECOREGIONS), not the whole biome; the open ground of the sandy ecoregions (SANDY_ECOREGIONS, none here) is
    sand; a dune field may take ground less bare than sand_guess's half (DUNE_FIELDS' last number). A sand sea in the
    bare desert is drawn by the dunes' own relief, not by its oval (see dune_fields). And each salt pan is the part of
    its oval below its height (see SALT_PANS), with no dunes on it."""
    import numpy as np
    from scipy import ndimage

    import country
    import heights
    import sand_guess
    import surfaces
    from grid import Grid

    desert = country.within(grid, work, names=pack.SAND_ECOREGIONS)
    sandy = country.within(grid, work, names=pack.SANDY_ECOREGIONS) if pack.SANDY_ECOREGIONS else np.zeros(grid.shape, bool)
    sand = np.zeros(grid.shape, bool)
    for start in range(0, grid.height, surfaces.BAND):  # in bands, to keep memory down
        rows = slice(start, min(start + surfaces.BAND, grid.height))
        bare, steep = cover.share("bare", rows), slope[rows]
        covered = sum(cover.share(kind, rows) for kind in ("crop", "tree", "built", "water", "wetland"))
        sand[rows] = ((desert[rows] & (bare >= sand_guess.BASIN_BARE) & (steep >= surfaces.SALT_LAKE_SLOPE) & (steep < sand_guess.BASIN_STEEPEST))
                      | (sandy[rows] & (steep < surfaces.ROCK_SLOPE) & (covered < pack.SANDY_COVERED)))
    del desert, sandy
    salt = salt_pans(grid, work, pack)
    dunes = dune_fields(grid, work, cover, pack) & ~salt  # a salt pan is the lowest, flattest ground: where a dune field's
    # core reaches one (the Kumtag's west end meets the Lop Nur's), the pan's edge follows the heights and not the core's
    sand |= dunes
    return sand, salt & ~sand, dunes


def salt_pans(grid, work, pack):
    """Where SALT_PANS puts salt: each oval cut by the heights."""
    import numpy as np
    from scipy import ndimage

    import heights
    import sand_guess
    from grid import Grid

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
    return salt


def dune_fields(grid, work, cover, pack):
    """Where DUNE_FIELDS puts dunes: in a field with a bare share of its own (the grass-held sandy lands), the ground in
    its oval at least that bare; in a sand sea of the bare desert, the ground its relief shows to be dunes (see
    DUNE_RELIEF_M), at least half bare."""
    import numpy as np
    from scipy import ndimage

    import heights
    import sand_guess
    from grid import Grid

    dunes = np.zeros(grid.shape, bool)
    dy = (grid.north - grid.south) / grid.height
    dx = (grid.east - grid.west) / grid.width
    knots = np.random.default_rng(11).random((grid.height // DUNE_NOISE + 4, grid.width // DUNE_NOISE + 4)).astype(np.float32)
    for _, lon, lat, across_km, down_km, *least in pack.DUNE_FIELDS:
        if least:
            oval = sand_guess._oval(grid, lon, lat, across_km, down_km)
            rows = np.nonzero(oval.any(axis=1))[0]
            if len(rows) == 0:
                continue
            band = slice(rows[0], rows[-1] + 1)
            dunes[band] |= oval[band] & (cover.share("bare", band) >= least[0])
            continue
        reach = sand_guess._oval(grid, lon, lat, across_km * DUNE_REACH, down_km * DUNE_REACH)
        rows, columns = np.nonzero(reach.any(axis=1))[0], np.nonzero(reach.any(axis=0))[0]
        if len(rows) == 0:
            continue
        del reach
        margin = int(3 * DUNE_BROAD)  # room for the filters round the edge
        r0, r1 = max(rows[0] - margin, 0), min(rows[-1] + 1 + margin, grid.height)
        c0, c1 = max(columns[0] - margin, 0), min(columns[-1] + 1 + margin, grid.width)
        part = Grid(grid.west + c0 * dx, grid.west + c1 * dx, grid.north - r0 * dy, grid.north - r1 * dy, c1 - c0)
        assert part.shape == (r1 - r0, c1 - c0), (part.shape, r1 - r0, c1 - c0)
        metres = heights.load(part, work, True).astype(np.float32)
        ripple = metres - ndimage.gaussian_filter(metres, DUNE_RIPPLE)
        relief = np.sqrt(ndimage.gaussian_filter(ripple * ripple, DUNE_SPREAD))
        north, east = np.gradient(ndimage.gaussian_filter(metres, DUNE_BROAD))
        tall, across = part.pixel_metres()
        broad = np.hypot(north / tall, east / across[:, None])
        del metres, ripple, north, east
        half_lon = across_km / (sand_guess.KM_PER_DEGREE * np.cos(np.radians(lat)))
        half_lat = down_km / sand_guess.KM_PER_DEGREE
        rho = np.sqrt(((part.lon[None, :] - lon) / half_lon) ** 2 + ((part.lat[:, None] - lat) / half_lat) ** 2)
        y = np.arange(r0, r1, dtype=np.float32)[:, None] / DUNE_NOISE
        x = np.arange(c0, c1, dtype=np.float32)[None, :] / DUNE_NOISE
        noise = ndimage.map_coordinates(knots, np.broadcast_arrays(y, x), order=3, mode="nearest")
        core = rho < DUNE_CORE * (0.75 + 0.5 * noise)
        grown = (relief > DUNE_RELIEF_M * np.exp(np.minimum(3.0 * np.maximum(rho - 0.7, 0.0), 30.0))) & (broad < DUNE_BROAD_SLOPE) & (rho < DUNE_REACH)
        joined, _ = ndimage.label(grown | core)
        field = np.isin(joined, np.unique(joined[core])) & (joined > 0)
        field = ndimage.binary_opening(ndimage.binary_closing(field, iterations=2), iterations=1)
        dunes[r0:r1, c0:c1] |= field & (cover.share("bare", slice(r0, r1))[:, c0:c1] >= sand_guess.DUNE_BARE)
    return dunes
