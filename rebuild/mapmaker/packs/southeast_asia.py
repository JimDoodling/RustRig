"""The Southeast Asia pack: Indochina (Myanmar's south and east, Thailand, Laos, Cambodia and Vietnam), Malaysia,
Singapore, Brunei, Indonesia to the New Guinea border at 141 E, the Philippines and Timor-Leste, with the volcano
chains of Sumatra, Java, the Lesser Sundas, Sulawesi, the Moluccas and the Philippines, Borneo's rainforest, the
Mekong, the Irrawaddy and the Chao Phraya, and New Guinea's Central Range. The box overlaps the East Asia pack's
south edge a little (Hanoi, the Red River delta, Luzon's north tip), and also takes in south China's coast from
Hong Kong to the Vietnam border, Hainan, Taiwan's south tip, the Andaman and Nicobar Islands, Palau, Christmas
Island, a strip of Papua New Guinea east of 141 E and the islets off Arnhem Land: that land is mapped, and named
lightly by hand. Every ecoregion that reaches the land of the box is kept (90 of them, under the country map's
255), so Wallacea, Timor and New Guinea keep their Australasian ones and Palau its Oceanian one."""
from packs.southeast_asia_names import BIG_WATERS, BY_HAND, CAPITALS, CREEKS, NAMES_LEFT_OUT, OTHER_KIND, RENAMED, TOWNS_FIRST, TOWNS_LEFT_OUT  # the hand lists of names

NAME = "Southeast Asia"
WEST, EAST = 92.1, 141.1  # from the Andamans' east side and Myanmar's Rakhine coast (Sittwe, 92.9) to the Indonesia and
# Papua New Guinea border at 141 E (Jayapura, 140.7; Merauke, 140.4)
NORTH, SOUTH = 22.8, -11.2  # 22.8 takes in Hanoi (21.0), Mandalay (22.0), the Batanes (20.5) and Hong Kong (22.3), and
# overlaps the East Asia pack's 18 N; -11.2 takes in Timor (-10.4), Rote (-10.9) and Sumba (-10.3)
WIDTH = 13034  # pixels across: 49 by 34 degrees makes the height 9044 (exactly, and even, as the land map needs),
# 117.9 million pixels, a little under the Middle East's 119.7 million (the most the map builder's memory holds with
# the land cover read); a pixel is 418 m north to south, and east to west 418 m at the equator and 386 m at the north edge
MEND_HEIGHTS = True
COUNTRIES = {  # whose towns the map names: Myanmar, Thailand, Laos, Cambodia, Vietnam, Malaysia, Singapore, Brunei,
    # Indonesia, the Philippines and Timor-Leste. China (Hainan, Guangdong's and Guangxi's coast, Hong Kong and Macau),
    # Taiwan, India (the Andamans and Nicobars), Bangladesh, Palau, Papua New Guinea and Australia are other packs'
    # country, named by hand with their big towns and the towns of the overland routes
    "MM", "TH", "LA", "KH", "VN", "MY", "SG", "BN", "ID", "PH", "TL"}

REALMS = ("Indomalayan", "Australasia", "Oceania", "N/A")  # of Ecoregions 2017: Sundaland, Indochina and the Philippines are
# Indomalayan; Sulawesi, the Moluccas, the Lesser Sundas east of Bali, Timor and New Guinea Australasian (Wallace's line);
# Palau Oceanian; N/A the rock and ice of Puncak Jaya
ECOREGIONS_LEFT_OUT = (  # whose outlines' boxes reach the map but whose land does not: the Maldives' and the Pacific's
    "Maldives-Lakshadweep-Chagos Archipelago tropical moist forests", "Western Polynesian tropical moist forests",
)
RIVER_FILES = ("ne_10m_rivers_lake_centerlines",)  # of Natural Earth
LAKE_FILES = ("ne_10m_lakes",)

# As on the other continents: sloping ground is rock unless it keeps its soil. Nearly all of this land is rainforest,
# plantation or terraced paddy, which keeps its soil on steep slopes; the volcanoes' bare cones and the limestone
# karst (Ha Long, Phang Nga, Vang Vieng, Mulu) are rock. There is no lava ground: a bare volcano is rock. A judgement.
SOIL_ON_SLOPES = {"forest": 0.35, "forest_slope": 0.6, "grass": 0.6, "grass_slope": 0.12}
SAND = "packs.southeast_asia"  # nothing measures the sand here either, so a guess: this module's find, below
SAND_ECOREGIONS = ()  # there is no desert: no ecoregion's bare, gently sloping ground is taken for sand
SANDY_ECOREGIONS = ()
SANDY_COVERED = 0.5  # of a pixel under crops, trees, buildings or water, above which a sandy ecoregion's ground is not called sand
SALT_PANS = []  # none to speak of: the salt fields of the coast (Bac Lieu, Madura, Samut Sakhon) are pans a field wide
DUNE_FIELDS = [  # name, longitude, latitude, half width (km east-west), half height (km north-south), and the least share of
    # a pixel bare for it to be dunes: ovals round the few coastal dune fields, from general knowledge (Muse's reviewed
    # lists of 2026-12-10 name none here). All are a few km long, so a few pixels; each has a bare share of its own, so
    # none is drawn by relief (see dune_fields)
    # The ovals were set (2026-12-11) round the bare ground WorldCover maps at each field, read at 90 m
    ("Parangkusumo dunes", 110.315, -8.02, 2.0, 1.0, 0.15),           # Java's south coast below Yogyakarta: grey volcanic sand, half grassed
    ("Mui Ne red dunes", 108.33, 10.99, 4.5, 5.5, 0.3),               # the red sand hills behind Mui Ne, from the fishing village to Hon Rom
    ("Bau Trang white dunes", 108.445, 11.08, 5.5, 4.5, 0.3),         # the white dunes round the Bau Trang lakes, north-east of Mui Ne
    ("Nam Cuong dunes", 108.99, 11.46, 3.0, 6.0, 0.3),                # Ninh Thuan's coast, south of Phan Rang
    ("Quang Phu dunes", 106.56, 17.585, 2.5, 4.0, 0.3),               # Quang Binh's coast, north of Dong Hoi
    ("Paoay dunes", 120.495, 18.10, 3.5, 5.0, 0.3),                   # La Paz and Suba, on Ilocos Norte's coast west of Laoag
]
VOLCANIC_SANDS = [  # name, longitude, latitude, half width and half height (km), the least share of a pixel bare: the
    # flat floors of calderas that are sand and ash, not rock or soil (sand, not dunes). Only where it is clear: Bromo's
    # Laut Pasir (some 5,250 ha of grey volcanic sand inside the Tengger caldera, from Muse's reviewed ground list)
    ("Tengger Sand Sea", 112.955, -7.94, 4.0, 3.0, 0.4),
]

COVER_COLOURS = {  # what each kind of cover looks like from above, where the biome does not say otherwise
    "tree": (30, 70, 38), "shrub": (104, 124, 70), "grass": (132, 148, 82), "crop": (140, 152, 86),
    "built": (152, 146, 138), "bare": (172, 132, 100), "wetland": (70, 100, 74), "water": (72, 132, 170),
    "snow": (242, 245, 250), "moss": (120, 120, 98),
}
BIOME_COLOURS = {  # by Ecoregions 2017's biome: the kinds of cover that look different there
    "Tropical & Subtropical Moist Broadleaf Forests": {"tree": (24, 66, 34), "shrub": (88, 118, 60), "grass": (118, 146, 72), "crop": (132, 152, 80), "bare": (176, 124, 96)},  # the dark rainforest and the bright paddy; bare ground the red earth (Muse's #D07858, Ratanakiri, dulled)
    "Tropical & Subtropical Dry Broadleaf Forests": {"tree": (62, 90, 50), "shrub": (140, 130, 86), "grass": (166, 152, 100), "crop": (160, 152, 98), "bare": (184, 148, 110)},  # the Khorat's and the Irrawaddy dry zone's tan, Timor's and Sumba's dry hills
    "Tropical & Subtropical Coniferous Forests": {"tree": (40, 70, 44), "shrub": (108, 116, 72), "grass": (136, 144, 88)},  # the Benguet and Sumatran pine
    "Tropical & Subtropical Grasslands, Savannas & Shrublands": {"tree": (58, 86, 50), "shrub": (124, 128, 78), "grass": (150, 150, 92), "bare": (182, 150, 116)},  # the Trans-Fly savanna, Arnhem Land
    "Montane Grasslands & Shrublands": {"tree": (40, 68, 44), "shrub": (110, 116, 80), "grass": (130, 132, 92), "bare": (140, 134, 124)},  # Kinabalu's and the Central Range's alpine meadows
    "Mangroves": {"tree": (26, 66, 40), "wetland": (30, 70, 44)},  # the Sundarbans-like mangrove coasts of Sumatra, Borneo and Papua: dark
    "N/A": {"bare": (150, 148, 146)},  # Puncak Jaya's rock and ice
}
SURFACE_TINT = {  # the surface the rig will meet shows through the cover: its colour, and how strongly
    "mud": ((86, 84, 70), 0.35), "sand": ((206, 192, 160), 0.3), "dunes": ((214, 180, 136), 0.6),  # the coast's pale sand, Mui Ne's gold
    "dirt": ((140, 104, 80), 0.12), "rock": ((120, 116, 108), 0.35), "ice": ((244, 247, 250), 0.7),
}

CREDITS = [
    "Heights: Terrain Tiles (Mapzen/Tilezen on AWS). SRTM and GMTED2010 data courtesy of the U.S. Geological Survey. Global ETOPO1 terrain data U.S. National Oceanic and Atmospheric Administration.",
    "Land cover: (c) ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium, CC BY 4.0.",
    "Sand: not measured. A guess from land cover and slope, with the known dune fields and Bromo's sand sea put in by hand.",
    "Place names and rivers: Natural Earth, public domain. Towns: GeoNames (via the cities.json list), CC BY 4.0.",
    "Ecoregions: Ecoregions 2017 (Dinerstein et al.), (c) Resolve, CC BY 4.0.",
]


def find(grid, work, cover, slope, pack):
    """As on the East Asia map (its find, with no desert or sandy ecoregions here and no salt pans): the dune fields
    (DUNE_FIELDS, each the ground in its oval at least as bare as its share), and the volcanic sand of the calderas
    (VOLCANIC_SANDS: the same, but sand and not dunes)."""
    import numpy as np

    import sand_guess
    from packs import east_asia

    dunes = east_asia.dune_fields(grid, work, cover, pack)  # every field here has a bare share of its own: no relief is read
    sand = dunes.copy()
    for _, lon, lat, across_km, down_km, least in pack.VOLCANIC_SANDS:
        oval = sand_guess._oval(grid, lon, lat, across_km, down_km)
        rows = np.nonzero(oval.any(axis=1))[0]
        if len(rows) == 0:
            continue
        band = slice(rows[0], rows[-1] + 1)
        sand[band] |= oval[band] & (cover.share("bare", band) >= least)
    salt = east_asia.salt_pans(grid, work, pack) if pack.SALT_PANS else np.zeros(grid.shape, bool)
    return sand, salt & ~sand, dunes
