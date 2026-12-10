"""The South America pack: the continent from the Caribbean coast of Colombia and Venezuela to Cape Horn, with
Trinidad, the Falkland Islands and South Georgia inside its box. The Galápagos lie 1,000 km off Ecuador, ten
degrees west of the coast, and are left out: taking them in would widen the map by a fifth for a few islands.
The east end of Panama and Costa Rica's south-east corner fall in the box: that land is mapped and named, but
is North America's country (its ecoregions are left out and take the nearest South American one)."""
from packs.south_america_names import BIG_WATERS, BY_HAND, CAPITALS, CREEKS, NAMES_LEFT_OUT, OTHER_KIND, RENAMED, TOWNS_LEFT_OUT  # the hand lists of names

NAME = "South America"
WEST, EAST = -82.0, -34.0
NORTH, SOUTH = 13.0, -56.0
WIDTH = 10240  # pixels across: 48 by 69 degrees makes the height 14720 (half of it a whole 7360), about 520 m a
# pixel at the equator and 300 m east to west at Cape Horn. 16384 across (as North America) would be 386 million
# pixels, more than the map builder's memory holds here (about 15 GB); this is as many as Japan's
MEND_HEIGHTS = True
COUNTRIES = {"CO", "VE", "EC", "PE", "BO", "CL", "AR", "UY", "PY", "BR", "GY", "SR", "GF", "FK", "GS", "TT", "AW", "CW", "BQ", "PA"}  # whose towns the map names

REALMS = ("Neotropic", "Antarctica", "N/A")  # of Ecoregions 2017: South Georgia is in its Antarctic realm
ECOREGIONS_LEFT_OUT = (  # ecoregions whose boxes reach into the map but which lie in Central America or the Lesser
    # Antilles: land there is still mapped, and takes the nearest ecoregion that is not left out
    "Isthmian-Atlantic moist forests", "Isthmian-Pacific moist forests", "Talamancan montane forests", "Panamanian dry forests",
    "Costa Rican seasonal moist forests", "Central American dry forests", "Central American Atlantic moist forests",
    "Southern Mesoamerican Pacific mangroves", "Mesoamerican Gulf-Caribbean mangroves", "Cocos Island moist forests",
    "Windward Islands moist forests", "Leeward Islands moist forests", "Lesser Antillean dry forests", "Galápagos Islands xeric scrub",
    "Malpelo Island xeric scrub",
)
RIVER_FILES = ("ne_10m_rivers_lake_centerlines",)  # of Natural Earth
LAKE_FILES = ("ne_10m_lakes",)

# As on North America: sloping ground is rock unless it keeps its soil. Forested mountainsides keep it (the cloud
# forests of the Andes stand on slopes of 30 to 40 degrees), grassed and farmed hills a little way. The puna,
# páramo and Patagonian steppe slopes are grass and shrub, so stay soil until 0.12. A judgement, not a measurement.
SOIL_ON_SLOPES = {"forest": 0.35, "forest_slope": 0.6, "grass": 0.6, "grass_slope": 0.12}
SAND = "sand_guess"  # nothing measures the sand here either, so a guess (see the module)
SAND_BIOMES = ("Deserts & Xeric Shrublands",)  # where bare, gently sloping ground is taken for sand
SAND_UNDER_COVER = ()
SALT_BIOMES = ("Montane Grasslands & Shrublands",)  # where the salares of the puna lie: dead flat bare ground there is a salt flat (crust over mud), not dirt
DUNE_FIELDS = [  # name, longitude, latitude, half width (km east-west), half height (km north-south): ovals round
    # dune fields, from Muse's table of 2026-12-08 as the critics corrected it on 2026-12-10 (boxes turned into
    # ovals; only ground at least half bare inside one becomes dunes, so a box that takes in sea or farms does no harm)
    ("Sechura Desert dunes", -80.000, -6.000, 90.0, 100.0), ("Delta do Parnaíba dunes", -41.550, -2.800, 38.9, 11.1),
    ("Lençóis Maranhenses", -43.108, -2.534, 41.7, 24.1), ("Paracas dunes", -76.250, -14.050, 21.6, 33.4),
    ("Médanos Grandes", -67.925, -31.925, 26.0, 25.0), ("Copiapó Mar de Dunas", -70.150, -27.125, 19.8, 13.9),
    ("Dunas de Tatón", -67.550, -27.350, 19.8, 22.2), ("Buenos Aires coastal dunes", -57.000, -37.350, 25.0, 72.3),
    ("Médanos de Coro", -69.710, 11.570, 9.8, 16.7), ("Península Valdés dunes", -64.000, -42.575, 32.8, 25.0),
    ("Dunas de Putú", -72.284, -35.170, 4.5, 3.8), ("Huacachina dunes", -75.775, -14.100, 8.1, 8.9),
    ("Cerro Blanco", -74.840, -14.870, 6.4, 5.6), ("Jericoacoara dunes", -40.525, -2.800, 13.9, 5.6),
    ("Cabo Polonio dunes", -53.750, -34.400, 9.2, 5.6), ("Médanos Blancos", -61.375, -39.000, 15.1, 5.6),
    ("Genipabu dunes", -35.200, -5.700, 5.5, 5.6), ("Dunas de Ritoque", -71.515, -32.850, 6.1, 5.6),
    ("Joaquina dunes", -48.460, -27.630, 3.9, 3.3), ("Cerro Dragón", -70.120, -20.265, 3.1, 3.9),
    ("Dunas de Concón", -71.545, -32.945, 3.2, 4.1), ("Taroa dunes", -71.610, 12.435, 4.3, 3.9),
    ("Canoa Quebrada dunes", -37.725, -4.530, 8.3, 5.6), ("Palmira desert dunes", -78.730, -2.050, 5.6, 5.6),
]

COVER_COLOURS = {  # what each kind of cover looks like from above, where the biome does not say otherwise
    "tree": (46, 84, 46), "shrub": (128, 122, 84), "grass": (150, 148, 92), "crop": (160, 162, 96),
    "built": (150, 146, 140), "bare": (176, 160, 136), "wetland": (84, 112, 88), "water": (72, 132, 170),
    "snow": (240, 244, 248), "moss": (118, 120, 98),
}
BIOME_COLOURS = {  # by Ecoregions 2017's biome: the kinds of cover that look different there
    "Tundra": {"tree": (62, 86, 60), "shrub": (104, 110, 76), "grass": (120, 122, 86), "bare": (146, 142, 136)},
    "Temperate Broadleaf & Mixed Forests": {"tree": (42, 74, 48), "grass": (128, 146, 84), "crop": (150, 160, 94)},  # the dark Valdivian and Magellanic forest
    "Temperate Grasslands, Savannas & Shrublands": {"shrub": (150, 136, 96), "grass": (172, 160, 112), "crop": (146, 156, 92), "bare": (190, 172, 140)},
    "Montane Grasslands & Shrublands": {"shrub": (136, 128, 92), "grass": (160, 150, 104), "bare": (168, 150, 128)},  # puna, páramo, altiplano
    "Deserts & Xeric Shrublands": {"tree": (86, 100, 62), "shrub": (156, 138, 104), "grass": (178, 158, 114), "bare": (196, 172, 138)},
    "Mediterranean Forests, Woodlands & Scrub": {"shrub": (124, 120, 78), "grass": (176, 160, 104)},
    "Tropical & Subtropical Moist Broadleaf Forests": {"tree": (34, 86, 40), "shrub": (98, 128, 66), "grass": (118, 150, 74), "crop": (148, 164, 88), "bare": (170, 130, 100)},  # red earth where it is bare
    "Tropical & Subtropical Dry Broadleaf Forests": {"tree": (74, 100, 54), "shrub": (136, 128, 82), "grass": (156, 150, 90), "bare": (176, 144, 112)},
    "Tropical & Subtropical Grasslands, Savannas & Shrublands": {"tree": (70, 98, 52), "shrub": (128, 128, 80), "grass": (166, 160, 96), "bare": (180, 140, 106)},  # cerrado, llanos
    "Flooded Grasslands & Savannas": {"grass": (118, 140, 88)},
    "Mangroves": {"tree": (44, 88, 58)},
    "N/A": {"bare": (156, 154, 152)},
}
SURFACE_TINT = {  # the surface the rig will meet shows through the cover: its colour, and how strongly
    "mud": ((104, 100, 84), 0.5), "sand": ((222, 202, 160), 0.3),
    "dirt": ((140, 108, 82), 0.2), "rock": ((128, 122, 114), 0.3), "ice": ((244, 247, 250), 0.7),
}

CREDITS = [
    "Heights: Terrain Tiles (Mapzen/Tilezen on AWS). SRTM and GMTED2010 data courtesy of the U.S. Geological Survey. Global ETOPO1 terrain data U.S. National Oceanic and Atmospheric Administration.",
    "Land cover: (c) ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium, CC BY 4.0.",
    "Sand: not measured. A guess from land cover, slope and ecoregion, with the known dune fields put in by hand.",
    "Place names and rivers: Natural Earth, public domain. Towns: GeoNames (via the cities.json list), CC BY 4.0.",
    "Ecoregions: Ecoregions 2017 (Dinerstein et al.), (c) Resolve, CC BY 4.0.",
]
