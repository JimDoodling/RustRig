"""The Melanesia pack: New Guinea (the whole island, its Indonesian west half too, which the Southeast Asia pack
also maps west of 141.1 E), the Bismarck Archipelago (New Britain, New Ireland, Manus), Bougainville and Buka, the
Solomon Islands, Vanuatu, New Caledonia and the Loyalty Islands, and Fiji west of the date line. New Guinea's Central
Range, its glaciers' rock (Puncak Jaya) and alpine grassland, the Sepik and the Fly, the Highlands Highway, the
volcanoes of New Britain, Bougainville, Vanuatu (Yasur) and the Solomons. The box also takes in northern Australia
north of 23 S (the Top End, Arnhem Land, the Gulf Country, Cape York and north Queensland down to Mackay), the
Aru, Kai and Tanimbar Islands and the east end of Seram, Nauru, Tuvalu, and the south of Kiribati's Gilberts: that
land is mapped, and named lightly by hand. Every ecoregion that reaches the land of the box is kept (39 of them),
northern Australia's with them, but for three whose only land here is a few atolls or one stray outline (see
ECOREGIONS_LEFT_OUT)."""
from packs.melanesia_names import BIG_WATERS, BY_HAND, CAPITALS, CREEKS, NAMES_LEFT_OUT, OTHER_KIND, RENAMED, TOWNS_FIRST, TOWNS_LEFT_OUT  # the hand lists of names

NAME = "Melanesia"
WEST, EAST = 130.8, 179.95  # from New Guinea's west end (the Bird's Head at Sorong, 131.25; Salawati to 130.6 is cut a
# little) to just short of the date line: 180 itself would ask the height tiles for a column past the last. Fiji's
# islands east of 179.95 are cut: the Lau Group, Taveuni's east coast (Somosomo, Waiyevo), Qamea, Laucala and Rabi's
# east end. Viti Levu (to 178.7), Vanua Levu (to 179.95 at Udu Point) and Kadavu are in
NORTH, SOUTH = 0.0, -23.0  # 0 takes in New Guinea's north coast (Biak, -0.9; Manokwari, -0.9; the Bird's Head to -0.3),
# Manus (-2.0) and Nauru (-0.5); -23 New Caledonia's south end (the Isle of Pines, -22.6; Nouméa, -22.3)
WIDTH = 15728  # pixels across: 49.15 by 23 degrees makes the height 7360 (exactly, and even, as the land map needs: the
# width a multiple of 983), 115.8 million pixels, under the Middle East's 119.7 million (the most the map builder's
# memory holds with the land cover read). Most of it is sea. A pixel is 347 m north to south, and east to west 347 m
# at the equator and 320 m at the south edge
MEND_HEIGHTS = True
COUNTRIES = {  # whose towns the map names: Papua New Guinea, the Solomon Islands, Vanuatu, New Caledonia, Fiji, and
    # Indonesia (Papua's provinces, and the Aru, Kai and Tanimbar Islands). Australia, Tuvalu and Nauru are other packs'
    # country or none's, named by hand with their towns
    "PG", "SB", "VU", "NC", "FJ", "ID"}

REALMS = ("Australasia", "Oceania")  # of Ecoregions 2017: New Guinea, the Bismarcks, the Solomons, Vanuatu, New
# Caledonia and northern Australia are Australasian; Fiji Oceanian. Rock and Ice (N/A) has no land in the box: Puncak
# Jaya's ice lies in the Central Range's sub-alpine grasslands, and comes out as ice from the land cover
ECOREGIONS_LEFT_OUT = (  # whose outlines' boxes reach the map but whose land here is next to none: the land takes the
    # nearest ecoregion kept
    "Sulawesi lowland rain forests",  # a stray outline of 7 pixels on Mussau, in the St Matthias Islands
    "Western Polynesian tropical moist forests",  # Tuvalu's atolls
    "Eastern Micronesia tropical moist forests",  # the south Gilberts' atolls and Banaba
)
RIVER_FILES = ("ne_10m_rivers_lake_centerlines",)  # of Natural Earth
LAKE_FILES = ("ne_10m_lakes",)

# As on the Southeast Asia map: sloping ground is rock unless it keeps its soil. Nearly all of this land is rainforest,
# garden or savanna, which keeps its soil on steep slopes; the volcanoes' bare cones and the limestone of the Southern
# Highlands and New Ireland are rock. A judgement.
SOIL_ON_SLOPES = {"forest": 0.35, "forest_slope": 0.6, "grass": 0.6, "grass_slope": 0.12}
SAND = "packs.melanesia"  # nothing measures the sand here either, so a guess: this module's find, below
SAND_ECOREGIONS = ()  # there is no desert of New Guinea's or the islands': no ecoregion's bare, gently sloping ground is
SANDY_ECOREGIONS = ()  # taken for sand. Northern Australia's sandplains (the Tanami's and the Simpson's north edge) are
# left as dirt here: the Australia pack maps them as they are
SANDY_COVERED = 0.5
SALT_PANS = []  # none to speak of
DUNE_FIELDS = [  # name, longitude, latitude, half width (km east-west), half height (km north-south), and the least share of
    # a pixel bare for it to be dunes: Muse's checked dune list has one in the box, Sigatoka. The oval was set
    # (2026-12-11) round the bare ground WorldCover maps there, read at 160 m: its dunes are mostly grassed and wooded
    # now, and at this map's scale only a few pixels show bare sand
    ("Sigatoka Sand Dunes", 177.49, -18.168, 2.5, 1.0, 0.15),  # the parabolic dunes west of the Sigatoka River mouth: dark grey sand
]
VOLCANIC_SANDS = [  # name, longitude, latitude, half width and half height (km), the least share of a pixel bare: the
    # ash plains that are sand, not rock or soil (sand, not dunes): Tanna's, round Yasur (Muse's #3A352D, near black).
    # At 347 m a pixel the bare ground there reads as the cone's slope, so the 2026-12-11 build drew it as rock, not sand
    ("Yasur ash plain", 169.43, -19.522, 1.6, 1.6, 0.5),
]

COVER_COLOURS = {  # what each kind of cover looks like from above, where the biome does not say otherwise
    "tree": (28, 68, 36), "shrub": (100, 120, 68), "grass": (130, 146, 80), "crop": (138, 150, 84),
    "built": (152, 146, 138), "bare": (160, 118, 92), "wetland": (68, 98, 72), "water": (72, 132, 170),
    "snow": (242, 245, 250), "moss": (120, 120, 98),
}
BIOME_COLOURS = {  # by Ecoregions 2017's biome: the kinds of cover that look different there
    "Tropical & Subtropical Moist Broadleaf Forests": {"tree": (22, 64, 32), "shrub": (86, 116, 58), "grass": (116, 146, 70), "crop": (128, 150, 78), "bare": (150, 100, 76)},  # the dark rainforest and the bright gardens; bare ground the highlands' red-brown clay (Muse's #553D37 to #816F62)
    "Tropical & Subtropical Dry Broadleaf Forests": {"tree": (58, 86, 48), "shrub": (132, 126, 82), "grass": (160, 150, 98), "bare": (147, 96, 63)},  # New Caledonia's west coast and Fiji's dry side; bare ground the nickel country's red laterite (Muse's #93603F)
    "Tropical & Subtropical Grasslands, Savannas & Shrublands": {"tree": (60, 86, 50), "shrub": (128, 128, 78), "grass": (158, 150, 92), "bare": (176, 128, 92)},  # the Trans-Fly, Cape York and the Gulf Country
    "Montane Grasslands & Shrublands": {"tree": (40, 66, 44), "shrub": (108, 114, 78), "grass": (128, 132, 90), "bare": (140, 134, 126)},  # the Central Range's alpine grassland and scree
    "Mangroves": {"tree": (24, 64, 38), "wetland": (30, 70, 44)},  # the Gulf of Papua's and the south coast's mangroves: dark
    "Deserts & Xeric Shrublands": {"shrub": (150, 128, 86), "grass": (176, 152, 100), "bare": (182, 120, 80)},  # northern Australia's red sandplain and spinifex
}
SURFACE_TINT = {  # the surface the rig will meet shows through the cover: its colour, and how strongly
    "mud": ((80, 74, 60), 0.35), "sand": ((212, 202, 180), 0.3), "dunes": ((150, 140, 124), 0.6),  # the coral sand (Muse's #E0D8CB, dulled); Sigatoka's dark grey
    "dirt": ((128, 90, 70), 0.12), "rock": ((116, 112, 106), 0.35), "ice": ((244, 247, 250), 0.7),
}

CREDITS = [
    "Heights: Terrain Tiles (Mapzen/Tilezen on AWS). SRTM and GMTED2010 data courtesy of the U.S. Geological Survey. Global ETOPO1 terrain data U.S. National Oceanic and Atmospheric Administration.",
    "Land cover: (c) ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium, CC BY 4.0.",
    "Sand: not measured. A guess from land cover and slope, with the known dune field and Yasur's ash plain put in by hand.",
    "Place names and rivers: Natural Earth, public domain. Towns: GeoNames (via the cities.json list), CC BY 4.0.",
    "Ecoregions: Ecoregions 2017 (Dinerstein et al.), (c) Resolve, CC BY 4.0.",
]


def find(grid, work, cover, slope, pack):
    """As on the Southeast Asia map (its find): the dune field (DUNE_FIELDS, the ground in its oval at least as bare as
    its share), and the volcanic sand of the ash plains (VOLCANIC_SANDS: the same, but sand and not dunes). Nothing
    measures the beaches at this scale: the coral sand is too narrow to show."""
    from packs import southeast_asia

    return southeast_asia.find(grid, work, cover, slope, pack)
