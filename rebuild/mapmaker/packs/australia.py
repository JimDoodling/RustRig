"""The Australia pack: everything the map builder is told about this continent and no other."""

NAME = "Australia"
WEST, EAST = 112.0, 154.0
NORTH, SOUTH = -10.0, -44.0
WIDTH = 8192  # pixels across: about 500 m a pixel, the sharpest the free height tiles give at zoom 8
COUNTRIES = {"AU"}  # whose towns the map names
MEND_HEIGHTS = False  # the height tiles' bad pixels (121 here, some of them 2 km off the ground) are left in, as in
# the map the game first shipped with: mending them changes the height of 318 pixels of land

REALMS = ("Australasia",)  # of Ecoregions 2017
ECOREGIONS_LEFT_OUT = (  # ecoregions whose boxes reach the map's edge but which lie outside the continent: land
    # there is still mapped, and takes the nearest ecoregion that is not left out
    "Sumba deciduous forests", "Timor and Wetar deciduous forests", "New Guinea mangroves",
    "Louisiade Archipelago rain forests", "Southeast Papuan rain forests", "Trobriand Islands rain forests")
RIVER_FILES = ("ne_10m_rivers_lake_centerlines", "ne_10m_rivers_australia")  # of Natural Earth
LAKE_FILES = ("ne_10m_lakes", "ne_10m_lakes_australia")
SAND = "silica"  # the module that says where the sand is: measured here, by ASTER
DUNE_REGIONS = (  # ecoregions (Ecoregions 2017) whose sand is dune fields: from general knowledge, not a measurement.
    # The Simpson (with the Strzelecki) and the Great Sandy are long parallel dunes, the Great Victoria dunes and
    # sandhills. Left out: the Gibson (mostly gravel plains), the Tirari-Sturt stony desert (gibber, though the
    # Tirari itself has dunes), the mallee's old dunes under scrub, and the sand plains of the west
    "Simpson desert", "Great Sandy-Tanami desert", "Great Victoria desert")

COVER_COLOURS = {  # what each kind of cover looks like from above
    "tree": (58, 92, 52), "shrub": (150, 112, 74), "grass": (176, 128, 80), "crop": (186, 170, 96),
    "built": (150, 146, 140), "bare": (196, 142, 96), "wetland": (84, 112, 88), "water": (72, 132, 170),
    "snow": (240, 244, 248), "moss": (128, 124, 92),
}
BIOME_COLOURS = {}  # the same everywhere
SURFACE_TINT = {  # the surface the rig will meet shows through the cover: its colour, and how strongly
    "mud": ((112, 104, 88), 0.55), "sand": ((224, 160, 92), 0.55),
    "dirt": ((170, 92, 60), 0.35), "rock": ((132, 116, 104), 0.45), "ice": ((240, 244, 248), 0.55),
}

CREDITS = [
    "Heights: Terrain Tiles (Mapzen/Tilezen on AWS). SRTM data courtesy of the U.S. Geological Survey. Australia terrain data (c) Commonwealth of Australia (Geoscience Australia) 2017, CC BY 4.0. Global ETOPO1 terrain data U.S. National Oceanic and Atmospheric Administration.",
    "Land cover: (c) ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium, CC BY 4.0.",
    "Sand: ASTER Geoscience Map of Australia, silica index, (c) CSIRO and Geoscience Australia, CC BY 4.0.",
    "Place names and rivers: Natural Earth, public domain.",
    "Ecoregions: Ecoregions 2017 (Dinerstein et al.), (c) Resolve, CC BY 4.0.",
]

# The names the map can show (names.py). Natural Earth and GeoNames give most; these are the hand lists.
CAPITALS = {"Admin-0 capital", "Admin-1 capital"}  # the kinds of place, in Natural Earth's words, marked as capitals: the states' too
NAMES_LEFT_OUT = {"AUSTRALIA", "Sumba", "TIMOR", "Louisiade Archipelago", "D’Entrecasteaux Islands", "Bonaparte", "Savu Sea", "Rowley Shoals"}  # names Natural Earth has inside the box that are not this map's to show
CREEKS = {"Cooper", "Eyre", "Sturt", "Strzelecki"}  # rivers that are called creeks
RENAMED = {"Fraser Island": "K'gari (Fraser Island)", "Great Anabranch of Darling": "Great Darling Anabranch"}
OTHER_KIND = {"Arnhem Land": "country"}  # names Natural Earth files under a kind that does not suit them
BIG_WATERS = {"Indian Ocean": 1.0, "Southern Ocean": 1.0, "Tasman Sea": 1.0, "Coral Sea": 1.0, "Arafura Sea": 1.3}  # hand-placed waters and the level each shows at

# Places too small for either list, and peaks, ranges, country and waters that Natural Earth leaves out, put
# in from general knowledge: good to a few kilometres, heights the commonly given ones.
# name, longitude, latitude (and for a peak, metres)
BY_HAND = {
    "town": [
        ("Birdsville", 139.35, -25.90), ("Oodnadatta", 135.45, -27.55), ("Innamincka", 140.74, -27.71), ("Marree", 138.06, -29.65),
        ("Marble Bar", 119.75, -21.17), ("Eucla", 128.88, -31.68), ("Tibooburra", 142.01, -29.43), ("Wilcannia", 143.38, -31.56),
        ("Boulia", 139.91, -22.91), ("Camooweal", 138.12, -19.92), ("Borroloola", 136.30, -16.07), ("Meekatharra", 118.49, -26.59),
        ("Wiluna", 120.22, -26.59), ("Norseman", 121.78, -32.20), ("Wyndham", 128.12, -15.49), ("Woomera", 136.82, -31.20),
        ("Leigh Creek", 138.40, -30.59), ("Thargomindah", 143.82, -27.99), ("Windorah", 142.66, -25.42), ("Bedourie", 139.47, -24.36),
        ("William Creek", 136.34, -28.91), ("Yulara", 130.99, -25.24), ("Halls Creek", 127.67, -18.23), ("Fitzroy Crossing", 125.57, -18.19),
        ("Daly Waters", 133.37, -16.25), ("Mataranka", 133.07, -14.92), ("Elliott", 133.54, -17.55), ("Barrow Creek", 133.89, -21.53),
        ("Ti Tree", 133.42, -22.13), ("Kulgera", 133.30, -25.84), ("Marla", 133.62, -27.30), ("Glendambo", 135.74, -30.97),
        ("Nullarbor Roadhouse", 130.90, -31.45), ("Balladonia", 123.62, -32.35), ("Caiguna", 125.49, -32.27), ("Cocklebiddy", 126.10, -32.04),
        ("Madura", 127.02, -31.90), ("Border Village", 129.00, -31.64), ("Penong", 133.01, -31.93), ("Cameron Corner", 141.00, -29.00),
        ("Poeppel Corner", 138.00, -26.00), ("Surveyor Generals Corner", 129.00, -26.00), ("Dalhousie Springs", 135.50, -26.42),
        ("Mount Dare", 135.25, -26.07), ("Warburton", 126.58, -26.13), ("Giles", 128.30, -25.03), ("Kiwirrkurra", 127.76, -22.82),
        ("Kintore", 129.38, -23.27), ("Papunya", 131.91, -23.21), ("Yuendumu", 131.80, -22.26), ("Hermannsburg", 132.78, -23.94),
        ("Kalumburu", 126.64, -14.30), ("Sandfire Roadhouse", 121.14, -19.77), ("Nanutarra", 115.50, -22.54), ("Burketown", 139.55, -17.74),
        ("Normanton", 141.08, -17.67), ("Karumba", 140.83, -17.49), ("Coen", 143.20, -13.94), ("Laura", 144.45, -15.56),
        ("Bamaga", 142.39, -10.89), ("Hungerford", 144.41, -29.00), ("White Cliffs", 143.09, -30.85), ("Menindee", 142.42, -32.39),
        ("Silverton", 141.22, -31.88), ("Lightning Ridge", 147.98, -29.43), ("Arkaroola", 139.34, -30.31), ("Blinman", 138.68, -31.09),
        ("Parachilna", 138.40, -31.13), ("Mungerannie", 138.66, -28.02), ("Lyndhurst", 138.35, -30.29), ("Finke", 134.58, -25.58),
        ("Docker River", 129.10, -24.87), ("Telfer", 122.23, -21.71), ("Nullagine", 120.11, -21.89), ("Wittenoom", 118.34, -22.24),
        ("Cue", 117.90, -27.42), ("Mount Magnet", 117.85, -28.06), ("Sandstone", 119.30, -27.99), ("Leonora", 121.33, -28.88),
        ("Laverton", 122.40, -28.63), ("Menzies", 121.03, -29.69),
    ],
    "peak": [
        ("Mount Townsend", 148.26, -36.42, 2209), ("Mount Jagungal", 148.39, -36.14, 2061), ("Mount Feathertop", 147.13, -36.90, 1922),
        ("Bimberi Peak", 148.79, -35.66, 1913), ("Mount Hotham", 147.13, -36.98, 1861), ("Mount Howitt", 146.67, -37.17, 1742),
        ("Mount Buffalo", 146.78, -36.73, 1723), ("Ben Lomond", 147.67, -41.53, 1572), ("Mount Baw Baw", 146.27, -37.84, 1567),
        ("Point Lookout", 152.41, -30.49, 1563), ("Cradle Mountain", 145.95, -41.68, 1545), ("Mount Kaputar", 150.16, -30.27, 1510),
        ("Frenchmans Cap", 145.83, -42.27, 1446), ("Mount Woodroffe", 131.74, -26.32, 1435), ("Mount Field West", 146.52, -42.66, 1434),
        ("Mount Anne", 146.42, -42.95, 1423), ("Mount Canobolas", 148.98, -33.34, 1397), ("Mount Sonder", 132.57, -23.58, 1380),
        ("Mount Superbus", 152.46, -28.22, 1375), ("Thornton Peak", 145.38, -16.17, 1374), ("Mount Barney", 152.69, -28.28, 1359),
        ("Bellenden Ker", 145.86, -17.26, 1593), ("Mount Wellington", 147.24, -42.90, 1271), ("Mount Bruce", 118.14, -22.61, 1234),
        ("Federation Peak", 146.47, -43.27, 1224), ("Mount Elliot", 146.98, -19.50, 1218), ("Mount Exmouth", 148.99, -31.31, 1206),
        ("Mount William", 142.60, -37.29, 1167), ("Bunya Mountains", 151.55, -26.83, 1135), ("Mount Nameless", 117.76, -22.72, 1128),
        ("Mount Augustus", 116.83, -24.33, 1105), ("Kata Tjuta", 130.73, -25.30, 1066), ("Toolbrunup", 118.05, -34.39, 1052),
        ("Mount Macedon", 144.58, -37.38, 1001), ("Mount Remarkable", 138.16, -32.80, 960), ("Walshs Pyramid", 145.79, -17.12, 922),
        ("Mount Imlay", 149.74, -37.18, 886), ("Mount Conner", 131.90, -25.50, 859), ("Central Mount Stuart", 133.42, -21.90, 846),
        ("Mount Dromedary", 150.03, -36.30, 806), ("Mount Lofty", 138.71, -34.97, 727), ("Pigeon House Mountain", 150.26, -35.35, 720),
        ("Peak Charles", 121.16, -32.88, 651), ("Glass House Mountains", 152.95, -26.90, 556), ("Mount Arapiles", 141.83, -36.75, 369),
        ("Mount Gambier", 140.78, -37.84, 190),
    ],
    "landmark": [
        ("Kings Canyon", 131.49, -24.25), ("Chambers Pillar", 133.83, -24.87), ("Devils Marbles", 134.26, -20.57),
        ("Wolfe Creek Crater", 127.80, -19.17), ("Bungle Bungle Range", 128.40, -17.48), ("Wave Rock", 118.90, -32.44),
        ("The Pinnacles", 115.16, -30.60), ("Gosses Bluff", 132.31, -23.82), ("Wilpena Pound", 138.60, -31.53),
        ("Twelve Apostles", 143.10, -38.66), ("Katherine Gorge", 132.42, -14.31), ("Windjana Gorge", 124.98, -17.41),
        ("Carnarvon Gorge", 148.21, -25.06),
    ],
    "range": [
        ("Snowy Mountains", 148.4, -36.2), ("Grampians", 142.45, -37.2), ("Stirling Range", 118.0, -34.4), ("Musgrave Ranges", 131.5, -26.3),
        ("Petermann Ranges", 129.5, -25.0), ("Gawler Ranges", 135.5, -32.5), ("Davenport Range", 134.9, -20.8), ("Barrier Range", 141.5, -31.6),
        ("King Leopold Ranges", 125.8, -17.3), ("Carnarvon Range", 148.2, -25.1), ("Warrumbungle Range", 149.0, -31.3),
        ("Mount Lofty Ranges", 138.9, -34.8),
    ],
    "country": [
        ("Pilbara", 118.8, -22.2), ("Top End", 132.5, -13.5), ("Channel Country", 141.0, -25.5), ("Gulf Country", 139.5, -18.2),
        ("Mallee", 141.5, -35.2), ("Wheatbelt", 117.8, -31.5), ("Goldfields", 121.5, -30.5), ("Kakadu", 132.6, -12.9), ("Monaro", 149.1, -36.4),
        ("New England", 151.6, -30.3), ("Gippsland", 147.0, -38.0), ("Wimmera", 142.2, -36.6), ("Central Highlands", 146.5, -42.0),
    ],
    "desert": [("Little Sandy Desert", 122.5, -24.3), ("Sturt Stony Desert", 139.7, -27.2), ("Tirari Desert", 138.3, -28.3)],
    "cape": [
        ("Eyre Peninsula", 135.6, -33.6), ("Yorke Peninsula", 137.6, -34.6), ("Cape Leveque", 122.93, -16.40), ("Cape Tribulation", 145.47, -16.07),
        ("Cape Naturaliste", 115.0, -33.53), ("South East Cape", 146.82, -43.64), ("Cape Grim", 144.68, -40.68), ("Bunda Cliffs", 130.2, -31.6),
    ],
    "sea": [
        ("Indian Ocean", 113.3, -27.5), ("Southern Ocean", 127.0, -36.5), ("Tasman Sea", 153.0, -38.5), ("Coral Sea", 151.5, -17.0),
        ("Arafura Sea", 135.0, -10.4), ("Spencer Gulf", 137.2, -33.9), ("Port Phillip", 144.87, -38.1), ("Moreton Bay", 153.25, -27.3),
        ("Exmouth Gulf", 114.3, -22.2), ("King Sound", 123.5, -16.9), ("Van Diemen Gulf", 132.0, -11.9), ("Encounter Bay", 138.8, -35.7),
    ],
}
