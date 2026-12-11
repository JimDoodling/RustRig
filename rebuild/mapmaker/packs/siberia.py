"""The Siberia pack: Russia east of the Urals to the Pacific, with West Siberia's plain and bogs, the Yamal and Gydan
tundra, the Central Siberian Plateau and Putorana, the Taymyr, Yakutia and the Lena, the Verkhoyansk and Chersky
ranges, the Kolyma, Chukotka west of the date line, the Russian Far East and the Amur, Kamchatka's volcanoes,
Sakhalin north of 48 N, Lake Baikal and the Sayan and Altai, and the Arctic coast and islands (the New Siberian
Islands, Novaya Zemlya's east side, Wrangel Island's west end; Severnaya Zemlya lies north of the box). The box
also takes in Kazakhstan's north (the Kazakh steppe and uplands, Astana, Karaganda), Mongolia's north (the Great
Lakes Depression, Khövsgöl, the Selenge), China's far north-east (Hulunbuir and the Amur's right bank), the north
Kurils, the Commander Islands and the Near and Rat Islands of the Aleutians, which lie west of 180: that land is
mapped, and named lightly by hand. Every ecoregion that reaches the land of the box is kept (52 of them, under the
country map's 255), with the Aleutian Islands tundra (Nearctic) for the Commander and Near Islands."""
from packs.siberia_names import BIG_WATERS, BY_HAND, CAPITALS, CREEKS, NAMES_LEFT_OUT, OTHER_KIND, RENAMED, TOWNS_FIRST, TOWNS_LEFT_OUT  # the hand lists of names

NAME = "Siberia"
WEST, EAST = 57.9, 179.9  # from the Urals' east foot (Yekaterinburg, 60.6; Chelyabinsk, 61.4; Vorkuta, 64.0; the Kara Gates,
# 58.1) to just short of the date line: 180 itself would ask the height tiles for a column past the last (x = 2^zoom).
# The Chukchi Peninsula's east end (Provideniya, Lavrentiya, Uelen, Egvekinot, Cape Dezhnev) lies past 180 and is
# left out; Anadyr (177.5), Pevek, Bilibino and Cape Navarin (179.1) are in
NORTH, SOUTH = 78.0, 48.0  # 78 takes in Cape Chelyuskin (77.7), the Taymyr, the New Siberian Islands (to 76.7 at Bennett) and
# Novaya Zemlya's north end (77.0); 48 takes in Khabarovsk (48.5), Sakhalin north of Uglegorsk, Astana and Karaganda
WIDTH = 16348  # pixels across: the grid's pixels are square in degrees (grid.py), so the height follows from the width, and
# a picture is at most 16384 wide (build_maps.WIDEST). 122 by 30 degrees makes the height 4020 (exactly, and even, as the
# land map needs) at 16348, the widest under 16384 that does. That is 65.7 million pixels, well under the Middle East's
# 119.7 million: the box is too wide for the pixel count to be the limit. A pixel is 830 m north to south, and east to
# west 555 m at the south edge, 284 m at 70 N and 173 m at the north edge
MEND_HEIGHTS = True
COUNTRIES = {"RU"}  # whose towns the map names: Russia. Kazakhstan's north, Mongolia's north, China's far north-east and
# the Aleutians are other packs' country (or none's), named by hand with their big towns and border towns

REALMS = ("Palearctic", "Nearctic")  # of Ecoregions 2017: all of Siberia, Kazakhstan, Mongolia and the Kurils is
# Palearctic; the Commander Islands and the Near and Rat Islands are the Aleutian Islands tundra, Nearctic. Novaya
# Zemlya's ice is not mapped as Rock and Ice (N/A), so N/A is left out (it would only add a name with no land)
ECOREGIONS_LEFT_OUT = ()
RIVER_FILES = ("ne_10m_rivers_lake_centerlines",)  # of Natural Earth
LAKE_FILES = ("ne_10m_lakes",)

# As on the other continents: sloping ground is rock unless it keeps its soil. The taiga keeps it on steep slopes; the
# mountain tundra (the golets of the Putorana, the Verkhoyansk, Chersky, Kodar and Sayan ranges: moss, lichen and
# scree over rock) only on gentle ones, so grass_slope is lower than the East Asia pack's 0.12. Tried on the height
# tiles and the land cover before the build (2026-12-11): at 0.07 about a third of the Putorana's and the
# Verkhoyansk's boxes is rock (at 0.12, a sixth), and the West Siberian plain, Yamal and the lowland taiga none. A judgement.
SOIL_ON_SLOPES = {"forest": 0.35, "forest_slope": 0.6, "grass": 0.6, "grass_slope": 0.07}
SAND = "packs.siberia"  # nothing measures the sand here either, so a guess: this module's find, below
SAND_ECOREGIONS = ()  # there is no desert: no ecoregion's bare, gently sloping ground is taken for sand
SANDY_ECOREGIONS = ()
SANDY_COVERED = 0.5  # of a pixel under crops, trees, buildings or water, above which a sandy ecoregion's ground is not called sand
SALT_PANS = [  # name, longitude, latitude, half width and half height (km), and how high (m) the salt reaches (see the East
    # Asia pack): the crusted shores of the Kulunda plain's salt lakes. Most of the Kulunda's and the Baraba's (Kuchuk,
    # Kulunda, Chany's shore, Baraba's sors) are a few km across, and at this map's scale no more than 5 pixels of any is
    # at least 80 % bare, which the surface map needs for a crust: they were tried and left out. Ülken Zhbolat, on the
    # plain's Kazakh side east of the Irtysh, has a ring of crust 15 km across round its water. The oval and height set
    # (read off the height tiles before the build, 2026-12-11) so that 2.4 % of the oval's rim is salt
    ("Ulken Zhbolat", 77.36, 53.25, 14, 12, 93),
]
DUNE_FIELDS = [  # name, longitude, latitude, half width (km east-west), half height (km north-south), and the least share of
    # a pixel bare for it to be dunes: ovals round Siberia's few open dune fields, from general knowledge (Muse's reviewed
    # lists name none here). Each has a bare share of its own, so none is drawn by relief (see the East Asia pack's
    # dune_fields). The ovals were set (2026-12-11) round the bare ground WorldCover maps at each field, read at 160 m.
    # The Kuzhebar sands (Minusinsk basin) were looked for and not found in WorldCover's bare ground: left out
    ("Chara Sands", 118.13, 56.84, 4.5, 3.5, 0.3),             # the Chara valley at the Kodar's foot, by Novaya Chara: a desert of sand in the taiga
    # the tukulans: open dune fields of the Lena and Vilyuy lowland in central Yakutia
    ("Vilyuy tukulan, west", 122.14, 63.94, 8.5, 7.0, 0.3), ("Vilyuy tukulan, east", 122.46, 63.98, 4.5, 8.5, 0.3),
    ("Lena tukulan, north", 125.29, 63.73, 4.5, 3.5, 0.3), ("Lena tukulan, middle", 125.59, 63.61, 6.5, 6.5, 0.3),
    ("Lena tukulan, south", 125.73, 63.49, 5.0, 7.5, 0.3),
]

COVER_COLOURS = {  # what each kind of cover looks like from above, where the biome does not say otherwise
    "tree": (34, 58, 40), "shrub": (96, 102, 70), "grass": (128, 132, 88), "crop": (150, 150, 94),
    "built": (152, 146, 138), "bare": (150, 140, 124), "wetland": (88, 100, 78), "water": (72, 132, 170),
    "snow": (242, 245, 250), "moss": (122, 120, 96),
}
BIOME_COLOURS = {  # by Ecoregions 2017's biome: the kinds of cover that look different there
    "Boreal Forests/Taiga": {"tree": (32, 54, 38), "shrub": (88, 96, 66), "grass": (116, 124, 80), "wetland": (92, 100, 74), "moss": (110, 112, 84), "bare": (140, 132, 116)},  # the dark larch and pine taiga, its bogs
    "Tundra": {"tree": (58, 74, 52), "shrub": (112, 110, 84), "grass": (128, 124, 92), "moss": (126, 122, 96), "wetland": (96, 102, 80), "bare": (148, 142, 132)},  # khaki moss and lichen, grey scree
    "Temperate Grasslands, Savannas & Shrublands": {"tree": (56, 80, 48), "shrub": (140, 134, 94), "grass": (158, 154, 98), "crop": (158, 152, 100), "bare": (176, 162, 134)},  # the Kazakh, Kulunda and Daurian steppe
    "Temperate Broadleaf & Mixed Forests": {"tree": (34, 64, 40), "shrub": (96, 112, 70), "grass": (122, 144, 80), "crop": (148, 150, 92)},  # the birch forest-steppe of West Siberia, the Ussuri
    "Temperate Conifer Forests": {"tree": (26, 52, 36), "shrub": (96, 106, 72), "grass": (122, 136, 84), "bare": (144, 138, 130)},  # the Sayan's and the Altai's dark fir and cedar
    "Montane Grasslands & Shrublands": {"tree": (46, 72, 46), "shrub": (122, 118, 86), "grass": (136, 132, 86), "bare": (150, 144, 132)},  # the alpine meadows of the Altai and Sayan
    "Deserts & Xeric Shrublands": {"shrub": (160, 144, 110), "grass": (178, 162, 120), "bare": (186, 166, 130)},  # Kazakhstan's semi-desert, the Great Lakes basin
    "Flooded Grasslands & Savannas": {"grass": (134, 140, 92), "wetland": (78, 104, 78)},  # the Amur's meadows
}
SURFACE_TINT = {  # the surface the rig will meet shows through the cover: its colour, and how strongly
    "mud": ((135, 125, 108), 0.35), "sand": ((200, 186, 150), 0.3), "dunes": ((206, 186, 140), 0.6),  # mud: Muse's Siberian permafrost mud (#877D6C, Kolyma road verge); the pale tukulan sand
    "dirt": ((126, 112, 92), 0.12), "rock": ((128, 124, 118), 0.35), "ice": ((244, 247, 250), 0.7),
}

CREDITS = [
    "Heights: Terrain Tiles (Mapzen/Tilezen on AWS). SRTM and GMTED2010 data courtesy of the U.S. Geological Survey. Global ETOPO1 terrain data U.S. National Oceanic and Atmospheric Administration.",
    "Land cover: (c) ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium, CC BY 4.0.",
    "Sand: not measured. A guess from land cover and slope, with the known dune fields and salt flats put in by hand.",
    "Place names and rivers: Natural Earth, public domain. Towns: GeoNames (via the cities.json list), CC BY 4.0.",
    "Ecoregions: Ecoregions 2017 (Dinerstein et al.), (c) Resolve, CC BY 4.0.",
]


def find(grid, work, cover, slope, pack):
    """As on the Southeast Asia map (the East Asia map's find, with no desert or sandy ecoregions here): the dune fields
    (DUNE_FIELDS, each the ground in its oval at least as bare as its share) and the salt pans (SALT_PANS, each oval
    cut by the heights)."""
    from packs import east_asia

    dunes = east_asia.dune_fields(grid, work, cover, pack)  # every field here has a bare share of its own: no relief is read
    sand = dunes.copy()
    salt = east_asia.salt_pans(grid, work, pack)
    return sand, salt & ~sand, dunes
