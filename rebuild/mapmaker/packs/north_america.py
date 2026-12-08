"""The North America pack: everything the map builder is told about this continent and no other. The box
runs from mainland Alaska to Panama and Newfoundland, with Hawaii and the Caribbean inside it; the strip of
Greenland in its north-east corner and the coast of South America along its south edge are mapped as land but
are not this map's country."""

NAME = "North America"
WEST, EAST = -169.0, -52.0
NORTH, SOUTH = 72.0, 7.0
WIDTH = 16384  # pixels across, the widest a single picture can be: about 800 m a pixel at the south edge
MEND_HEIGHTS = True  # the height tiles' bad pixels are taken out (see heights.py)
COUNTRIES = {  # whose towns the map names
    "US", "CA", "MX", "GT", "BZ", "SV", "HN", "NI", "CR", "PA", "CU", "JM", "HT", "DO", "BS", "PR", "VI", "VG", "KY", "TC",
    "BM", "AG", "KN", "DM", "LC", "VC", "GD", "BB", "TT", "GP", "MQ", "AW", "CW", "BQ", "SX", "MF", "BL", "AI", "MS", "PM"}

REALMS = ("Nearctic", "Neotropic", "Oceania", "N/A")  # of Ecoregions 2017; "N/A" is its one region of rock and ice
ECOREGIONS_LEFT_OUT = (  # ecoregions whose boxes reach into the map but which lie outside the continent: land
    # there is still mapped, and takes the nearest ecoregion that is not left out
    "Kalaallit Nunaat Arctic steppe", "Central Polynesian tropical moist forests",
    "Clipperton Island shrub and grasslands", "Northwest Hawai'i scrub",  # in the box, but islets too small for a pixel of land
    "Amazon-Orinoco-Southern Caribbean mangroves", "Apure-Villavicencio dry forests", "Araya and Paria xeric scrub",
    "Catatumbo moist forests", "Cauca Valley dry forests", "Cauca Valley montane forests", "Cordillera La Costa montane forests",
    "Cordillera Oriental montane forests", "Cordillera de Merida páramo", "Guajira-Barranquilla xeric scrub",
    "Guianan Highlands moist forests", "Guianan lowland moist forests", "Guianan piedmont moist forests",
    "La Costa xeric shrublands", "Lara-Falcón dry forests", "Llanos", "Magdalena Valley montane forests",
    "Magdalena-Urabá moist forests", "Maracaibo dry forests", "Northern Andean páramo", "Northwest Andean montane forests",
    "Orinoco Delta swamp forests", "Orinoco wetlands", "Pantepui forests & shrublands", "Paraguaná xeric scrub",
    "Santa Marta montane forests", "Santa Marta páramo", "Sinú Valley dry forests", "Venezuelan Andes montane forests")
RIVER_FILES = ("ne_10m_rivers_lake_centerlines", "ne_10m_rivers_north_america")  # of Natural Earth
LAKE_FILES = ("ne_10m_lakes", "ne_10m_lakes_north_america")

# Sloping ground is rock (range country) unless it keeps its soil: forested hills and mountainsides do until
# they are very steep (0.45 is 24 degrees over a kilometre: cliffs and couloirs), grassed and farmed hills
# and tundra until 0.12. Desert and shrub steppe slopes stay rock. A judgement, not a measurement: without it
# 31% of the continent's land came out as rock, the Appalachians and the boreal hills with it.
SOIL_ON_SLOPES = {"forest": 0.35, "forest_slope": 0.45, "grass": 0.6, "grass_slope": 0.12}
SAND = "sand_guess"  # the module that says where the sand is: nothing measures it here, so a guess (see the module)
SAND_BIOMES = ("Deserts & Xeric Shrublands",)  # where bare, gently sloping ground is taken for sand
SAND_UNDER_COVER = ("Nebraska Sand Hills mixed grasslands",)  # ecoregions that are sand under their grass
DUNE_FIELDS = [  # name, longitude, latitude, half width (km east-west), half height (km north-south): ovals round
    # dune fields, from general knowledge
    ("Gran Desierto de Altar", -114.25, 32.0, 50, 35), ("Algodones Dunes", -115.22, 33.08, 7, 7),
    ("Algodones Dunes", -115.05, 32.90, 7, 7), ("Algodones Dunes", -114.90, 32.75, 7, 7), ("Kelso Dunes", -115.72, 34.90, 7, 5),
    ("White Sands", -106.30, 32.83, 14, 20), ("Great Sand Dunes", -105.55, 37.77, 7, 9), ("Samalayuca Dunes", -106.45, 31.35, 20, 30),
    ("Killpecker Dunes", -108.95, 41.98, 30, 8), ("Little Sahara", -112.35, 39.68, 9, 10), ("Monahans Sandhills", -102.85, 31.65, 18, 15),
    ("St. Anthony Dunes", -111.75, 44.0, 18, 8), ("Athabasca Sand Dunes", -109.05, 59.08, 50, 12),
    ("Great Kobuk Sand Dunes", -158.95, 67.04, 8, 7),
    # smaller fields, from a list looked up for this map on 2026-12-07; the sizes are kept tight on purpose
    ("Oregon Dunes", -124.12, 43.69, 4, 35), ("Winnemucca Dunes", -117.70, 41.11, 25, 6), ("Vizcaino Dunes", -114.20, 27.80, 12, 14),
    ("Christmas Valley Dunes", -120.40, 43.34, 7, 5), ("Sleeping Bear Dunes", -86.03, 44.90, 3, 10), ("Coral Pink Sand Dunes", -112.71, 37.05, 2, 5),
    ("Mesquite Flat Dunes", -117.11, 36.62, 4, 3), ("Dumont Dunes", -116.22, 35.68, 3, 3), ("Bruneau Dunes", -115.70, 42.90, 3, 2),
    ("Big Dune", -116.58, 36.65, 2, 2), ("Little Sahara", -98.88, 36.53, 3, 3), ("Eureka Dunes", -117.68, 37.10, 2, 4),
    ("Dunas de Bilbao", -102.89, 25.42, 3, 3), ("Jockey's Ridge", -75.63, 35.96, 1.5, 1.5),
]

COVER_COLOURS = {  # what each kind of cover looks like from above, where the biome does not say otherwise
    "tree": (52, 84, 48), "shrub": (128, 122, 84), "grass": (150, 148, 92), "crop": (160, 162, 96),
    "built": (150, 146, 140), "bare": (176, 160, 136), "wetland": (84, 112, 88), "water": (72, 132, 170),
    "snow": (240, 244, 248), "moss": (118, 120, 98),
}
BIOME_COLOURS = {  # by Ecoregions 2017's biome: the kinds of cover that look different there
    "Tundra": {"tree": (62, 86, 60), "shrub": (104, 110, 76), "grass": (120, 122, 86), "bare": (146, 142, 136)},
    "Boreal Forests/Taiga": {"tree": (44, 74, 50), "shrub": (104, 110, 74), "grass": (124, 128, 84), "bare": (150, 146, 138), "wetland": (96, 108, 80)},
    "Temperate Conifer Forests": {"tree": (40, 72, 48), "bare": (160, 152, 140)},
    "Temperate Broadleaf & Mixed Forests": {"tree": (58, 96, 52), "grass": (132, 150, 86), "crop": (160, 166, 98)},
    "Temperate Grasslands, Savannas & Shrublands": {"shrub": (140, 130, 90), "grass": (170, 158, 110), "crop": (150, 158, 94)},
    "Deserts & Xeric Shrublands": {"tree": (86, 100, 62), "shrub": (164, 140, 106), "grass": (178, 156, 112), "bare": (204, 176, 138)},
    "Mediterranean Forests, Woodlands & Scrub": {"shrub": (128, 120, 78), "grass": (176, 160, 104)},
    "Tropical & Subtropical Moist Broadleaf Forests": {"tree": (40, 92, 46), "shrub": (104, 130, 70), "grass": (120, 150, 76), "crop": (150, 164, 90)},
    "Tropical & Subtropical Dry Broadleaf Forests": {"tree": (78, 104, 56), "shrub": (140, 130, 84), "grass": (158, 152, 92)},
    "Tropical & Subtropical Coniferous Forests": {"tree": (56, 90, 54)},
    "Flooded Grasslands & Savannas": {"grass": (120, 140, 90)},
    "Mangroves": {"tree": (50, 90, 60)},
    "N/A": {"bare": (156, 154, 152)},
}
SURFACE_TINT = {  # the surface the rig will meet shows through the cover: its colour, and how strongly
    "mud": ((104, 100, 84), 0.5), "sand": ((220, 196, 150), 0.3),
    "dirt": ((134, 112, 86), 0.2), "rock": ((128, 122, 114), 0.3), "ice": ((244, 247, 250), 0.7),
}

CREDITS = [
    "Heights: Terrain Tiles (Mapzen/Tilezen on AWS). 3DEP, SRTM and GMTED2010 data courtesy of the U.S. Geological Survey. Canada terrain data contains information licensed under the Open Government Licence - Canada. Mexico terrain data source: INEGI, Continental relief, 2016. ArcticDEM terrain data DEM(s) were created from DigitalGlobe, Inc., imagery and funded under National Science Foundation awards 1043681, 1559691, and 1542736. Global ETOPO1 terrain data U.S. National Oceanic and Atmospheric Administration.",
    "Land cover: (c) ESA WorldCover project 2021 / Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover consortium, CC BY 4.0.",
    "Sand: not measured. A guess from land cover, slope and ecoregion, with the known dune fields put in by hand.",
    "Place names and rivers: Natural Earth, public domain.",
    "Ecoregions: Ecoregions 2017 (Dinerstein et al.), (c) Resolve, CC BY 4.0.",
]

# The names the map can show (names.py). Natural Earth and GeoNames give most; these are the hand lists.
CAPITALS = {"Admin-0 capital"}  # the kinds of place, in Natural Earth's words, marked as capitals: the countries' own
NAMES_LEFT_OUT = {  # names Natural Earth has inside the box that are not this map's to show, or that are put in by hand
    "NORTH AMERICA", "CORDILLERA ORIENTAL", "Cord. de Mérida", "LLANOS", "Pen. de la Guajira", "Margarita", "Golfo de Urabá",
    "Boca Grande", "Lago de Maracaibo", "Qeqertarsuaq", "Uummannaq Fjord", "CANADIAN SHIELD", "I. Guadalupe", "I. Clarión",
    "Columbia River", "Saint Lawrence River", "WEST INDIES", "HAWAIIAN ISLANDS",
    "Pico Bolívar", "Pico Cristóbal Colón", "Pico Naiguatá", "Cerro El Copey", "Town Hill", "Blue Hills", "Crocus Hill", "The Bluff",
    "Mount Alvernia"}
CREEKS = set()  # rivers that are called creeks
RENAMED = {
    "Peninsula De Yucatán": "Yucatán Peninsula", "Péninsule D'ungava": "Ungava Peninsula", "Island of Newfoundland": "Newfoundland",
    "Alti-Planicie Mexicana": "Mexican Plateau", "Columbia Plat.": "Columbia Plateau", "Cumberland Plat.": "Cumberland Plateau",
    "Horn Plat.": "Horn Plateau", "Les Laurentides": "Laurentian Mountains", "Golfo de California": "Gulf of California",
    "Golfo de Panamá": "Gulf of Panama", "Golfo de Tehuantepec": "Gulf of Tehuantepec", "Bahía de Campeche": "Bay of Campeche",
    "Costa de los Mosquitos": "Mosquito Coast", "Island de Cozumel": "Cozumel", "î. d'Anticosti": "Anticosti Island",
    "Peninsula de Azuero": "Azuero Peninsula", "Peninsula de Nicoya": "Nicoya Peninsula", "Peninsula de Osa": "Osa Peninsula",
    "Pt. Eugenia": "Punta Eugenia", "Is. de Panamá": "Isthmus of Panama", "Istmo de Tehuantepec": "Isthmus of Tehuantepec",
    "Is. Revillagigedo": "Revillagigedo Islands", "Virgin Is.": "Virgin Islands", "Prince ALbert Sound": "Prince Albert Sound",
    "Läna‘i": "Lāna‘i", "Sierra Chiapas": "Sierra Madre de Chiapas", "Washington,  D.C.": "Washington, D.C.",
    "Rio Grande": "Rio Grande", "Bayou Lafourche": "Bayou Lafourche", "Iliamna Lake Outlet": "Kvichak River",
    "R. des Outaouais": "Ottawa River", "Grande Rivire de la Baleine": "Great Whale River", "Pend Orielle": "Pend Oreille River",
    "Lago de Nicaragua": "Lake Nicaragua", "Lago Gatun": "Gatun Lake", "Lago Enriquillo": "Lake Enriquillo",
}
OTHER_KIND = {  # names Natural Earth files under a kind that does not suit them
    "Labrador": "country", "Darien Gap": "country", "Sea Islands": "island", "Big Bend": "country", "Florida": "country",
    "Les Laurentides": "range", "Costa de los Mosquitos": "country"}
BIG_WATERS = {"Pacific Ocean": 1.0, "Atlantic Ocean": 1.0, "Bering Sea": 1.3, "Beaufort Sea": 1.3}  # hand-placed waters and the level each shows at

# Places too small for either list, and peaks, ranges, country and waters that Natural Earth leaves out, put
# in from general knowledge: good to a few kilometres, heights the commonly given ones.
# name, longitude, latitude (and for a peak, metres)
BY_HAND = {
    "town": [
        ("Deadhorse", -148.46, 70.20), ("Coldfoot", -150.18, 67.25), ("Wiseman", -150.11, 67.41), ("Chicken", -141.94, 64.07),
        ("Tok", -142.99, 63.34), ("McCarthy", -142.92, 61.43), ("Glennallen", -145.55, 62.11), ("Dawson City", -139.43, 64.06),
        ("Eagle Plains", -136.72, 66.37), ("Fort McPherson", -134.88, 67.44), ("Tuktoyaktuk", -133.03, 69.44),
        ("Beaver Creek", -140.88, 62.38), ("Haines Junction", -137.51, 60.75), ("Watson Lake", -128.71, 60.06),
        ("Dease Lake", -130.03, 58.44), ("Fort Simpson", -121.35, 61.86), ("Stewart", -129.99, 55.94), ("Bella Coola", -126.75, 52.37),
        ("Churchill", -94.17, 58.77), ("Radisson", -77.62, 53.79), ("Red Bay", -56.43, 51.73), ("Furnace Creek", -116.87, 36.46),
        ("Baker", -116.07, 35.27), ("Amboy", -115.74, 34.56), ("Tonopah", -117.23, 38.07), ("Gerlach", -119.36, 40.65),
        ("Rachel", -115.75, 37.65), ("Mexican Hat", -109.87, 37.15), ("Hanksville", -110.71, 38.37), ("Escalante", -111.60, 37.77),
        ("Silverton", -107.66, 37.81), ("Terlingua", -103.62, 29.32), ("Quartzsite", -114.23, 33.66), ("Cooke City", -109.93, 45.02),
        ("Wall", -102.24, 43.99), ("Valentine", -100.55, 42.87), ("Cataviña", -114.72, 29.73), ("Bahía de los Ángeles", -113.56, 28.95),
        ("San Ignacio", -112.90, 27.28), ("Creel", -107.63, 27.75), ("Batopilas", -107.74, 27.03), ("Real de Catorce", -100.89, 23.69),
    ],
    "peak": [
        ("Mount Saint Elias", -140.93, 60.29, 5489), ("Mount Foraker", -151.40, 62.96, 5304), ("Iztaccíhuatl", -98.64, 19.18, 5230),
        ("Mount Sanford", -144.13, 62.21, 4949), ("Nevado de Toluca", -99.76, 19.11, 4680), ("Blanca Peak", -105.49, 37.58, 4374),
        ("Pikes Peak", -105.04, 38.84, 4302), ("Mauna Loa", -155.60, 19.48, 4169), ("Mount Marcus Baker", -147.75, 61.44, 4016),
        ("Cloud Peak", -107.17, 44.38, 4013), ("Granite Peak", -109.81, 45.16, 3904),
        ("Mount Adams", -121.49, 46.20, 3743), ("Charleston Peak", -115.70, 36.27, 3633),
        ("Mount Assiniboine", -115.65, 50.87, 3618), ("Volcán Irazú", -83.85, 9.98, 3432), ("Telescope Peak", -117.09, 36.17, 3368),
        ("Mount Graham", -109.87, 32.70, 3269), ("Lassen Peak", -121.51, 40.49, 3187), ("Mount Edziza", -130.63, 57.72, 2786),
        ("Mount St. Helens", -122.19, 46.19, 2549), ("Emory Peak", -103.30, 29.25, 2385),
        ("Volcán Arenal", -84.70, 10.46, 1670),
    ],
    "landmark": [
        ("Death Valley", -116.85, 36.35), ("Monument Valley", -110.10, 36.99), ("Yosemite Valley", -119.59, 37.74),
        ("Old Faithful", -110.83, 44.46), ("Devils Tower", -104.72, 44.59), ("Mount Rushmore", -103.46, 43.88),
        ("Meteor Crater", -111.02, 35.03), ("Carlsbad Caverns", -104.44, 32.18), ("Great Sand Dunes", -105.58, 37.75),
        ("Bonneville Salt Flats", -113.85, 40.78), ("Zion Canyon", -112.95, 37.25), ("Bryce Canyon", -112.17, 37.62),
        ("Arches", -109.57, 38.73), ("Shiprock", -108.84, 36.69), ("Canyon de Chelly", -109.47, 36.13), ("Badlands", -102.3, 43.75),
        ("Four Corners", -109.05, 37.00), ("Hoover Dam", -114.74, 36.02), ("Chaco Canyon", -107.96, 36.06),
        ("Black Canyon of the Gunnison", -107.72, 38.57), ("Craters of the Moon", -113.5, 43.4), ("Racetrack Playa", -117.56, 36.68),
        ("Mammoth Cave", -86.10, 37.19), ("Copper Canyon", -107.8, 27.5), ("Paricutín", -102.25, 19.49), ("Teotihuacán", -98.84, 19.69),
        ("Chichén Itzá", -88.57, 20.68), ("Tikal", -89.62, 17.22), ("Kīlauea", -155.29, 19.41), ("Columbia Icefield", -117.3, 52.15),
        ("Virginia Falls", -125.59, 61.61), ("Hubbard Glacier", -139.5, 60.02), ("Mount Thor", -65.32, 66.53),
        ("Volcán de Fuego", -90.88, 14.47),
    ],
    "range": [
        ("Canadian Rockies", -117.0, 52.5), ("Saint Elias Mountains", -139.5, 60.5), ("Aleutian Range", -154.9, 58.3),
        ("Talkeetna Mountains", -148.5, 62.2), ("Kenai Mountains", -149.5, 60.3), ("Richardson Mountains", -136.2, 67.5),
        ("Olympic Mountains", -123.6, 47.8), ("Blue Mountains", -118.5, 45.2), ("Sawtooth Range", -115.0, 44.0),
        ("Absaroka Range", -109.9, 44.6), ("Bighorn Mountains", -107.3, 44.4), ("Teton Range", -110.8, 43.75),
        ("Wind River Range", -109.5, 43.0), ("Uinta Mountains", -110.4, 40.75), ("Ruby Mountains", -115.45, 40.5),
        ("Toiyabe Range", -117.3, 38.9), ("Sawatch Range", -106.4, 39.0), ("San Juan Mountains", -107.5, 37.7),
        ("Sangre de Cristo Mountains", -105.4, 37.3), ("La Sal Mountains", -109.25, 38.45), ("Henry Mountains", -110.8, 38.0),
        ("Panamint Range", -117.1, 36.3), ("San Gabriel Mountains", -117.9, 34.3), ("Peninsular Ranges", -116.5, 33.0),
        ("Sacramento Mountains", -105.7, 32.9), ("Guadalupe Mountains", -104.85, 32.0), ("Davis Mountains", -104.1, 30.7),
        ("Chisos Mountains", -103.3, 29.27), ("Great Smoky Mountains", -83.5, 35.6), ("Allegheny Mountains", -79.5, 38.8),
        ("Catskill Mountains", -74.4, 42.1), ("Green Mountains", -72.8, 44.0), ("White Mountains", -71.4, 44.2),
        ("Chic-Choc Mountains", -66.0, 48.9), ("Long Range Mountains", -57.5, 49.5), ("Sierra de San Pedro Mártir", -115.4, 30.9),
        ("Sierra de la Giganta", -111.6, 25.75), ("Trans-Mexican Volcanic Belt", -100.0, 19.4), ("Sierra de los Cuchumatanes", -91.5, 15.5),
        ("Cordillera de Talamanca", -83.4, 9.4), ("Sierra Maestra", -76.8, 20.0), ("Cordillera Central", -70.8, 19.0),
    ],
    "country": [
        ("Canadian Shield", -74.0, 52.0), ("Canadian Prairies", -106.0, 51.0), ("Klondike", -139.0, 63.9), ("Cariboo", -122.0, 52.5),
        ("Okanagan", -119.3, 49.9), ("Mackenzie Delta", -134.5, 68.6), ("New England", -71.5, 43.5), ("Everglades", -80.9, 25.8),
        ("Okefenokee Swamp", -82.3, 30.75), ("Nebraska Sandhills", -101.0, 42.0), ("Texas Hill Country", -99.0, 30.2),
        ("Palouse", -117.5, 46.8), ("Willamette Valley", -123.0, 44.9), ("Snake River Plain", -114.0, 43.0), ("Yellowstone", -110.5, 44.6),
        ("Imperial Valley", -115.5, 33.0), ("Bajío", -101.0, 20.8), ("Petén", -90.0, 16.9),
    ],
    "desert": [
        ("Mojave Desert", -116.0, 35.0), ("Painted Desert", -110.6, 35.6), ("Red Desert", -108.3, 41.8),
        ("Gran Desierto de Altar", -114.2, 32.0), ("Vizcaíno Desert", -113.5, 27.5), ("Bolsón de Mapimí", -103.8, 27.0),
    ],
    "cape": [
        ("Cape Prince of Wales", -168.09, 65.60), ("Cape Lisburne", -166.2, 68.88),
        ("Cape Chidley", -64.4, 60.4), ("Cape Flattery", -124.71, 48.38), ("Olympic Peninsula", -123.8, 47.7), ("Point Reyes", -123.0, 38.0),
        ("Cape Spear", -52.62, 47.52), ("Cape Race", -53.07, 46.66), ("Avalon Peninsula", -53.3, 47.3), ("Bruce Peninsula", -81.3, 45.0),
        ("Upper Peninsula", -87.5, 46.4), ("Delmarva Peninsula", -75.6, 38.6), ("Montauk Point", -71.86, 41.07), ("Outer Banks", -75.47, 35.6),
        ("Cabo Catoche", -87.07, 21.6), ("Cabo San Antonio", -84.95, 21.87), ("Punta Maisí", -74.13, 20.21),
    ],
    "island": [
        ("Aleutian Islands", -166.5, 53.9), ("Hawaiian Islands", -157.4, 20.4), ("Prince of Wales Island", -132.8, 55.6), ("Manitoulin Island", -82.2, 45.8),
        ("Isle Royale", -88.75, 48.03), ("Îles de la Madeleine", -61.75, 47.4), ("Nantucket", -70.05, 41.28), ("Martha's Vineyard", -70.63, 41.4),
        ("Padre Island", -97.38, 26.9), ("Florida Keys", -81.09, 24.71), ("Isla Guadalupe", -118.28, 29.03), ("Isla Cedros", -115.2, 28.2),
        ("Isla Ángel de la Guarda", -113.4, 29.3), ("Isla Tiburón", -112.37, 29.0), ("Isla de la Juventud", -82.8, 21.7),
        ("Roatán", -86.5, 16.33), ("Ometepe", -85.58, 11.5), ("Isla de Coiba", -81.75, 7.45),
    ],
    "sea": [
        ("Pacific Ocean", -135.0, 30.0), ("Atlantic Ocean", -62.0, 34.0), ("Bering Sea", -167.0, 58.0), ("Beaufort Sea", -140.0, 71.2),
        ("Chukchi Sea", -166.5, 69.5), ("Baffin Bay", -64.0, 71.3), ("Coronation Gulf", -112.0, 68.1), ("Queen Maud Gulf", -102.0, 68.3),
        ("Glacier Bay", -136.2, 58.7), ("Yakutat Bay", -139.9, 59.8), ("Strait of Georgia", -123.6, 49.3),
        ("Strait of Juan de Fuca", -124.0, 48.25), ("Puget Sound", -122.45, 47.6), ("Sebastián Vizcaíno Bay", -114.6, 28.3),
        ("Galveston Bay", -94.85, 29.5), ("Mobile Bay", -87.95, 30.45), ("Tampa Bay", -82.55, 27.7),
        ("Florida Bay", -80.9, 25.0), ("Gulf of Batabanó", -82.5, 22.2), ("Windward Passage", -73.9, 19.9), ("Mona Passage", -67.9, 18.3),
        ("Gulf of Gonâve", -73.3, 19.0), ("Gulf of Fonseca", -87.75, 13.2), ("Gulf of Chiriquí", -82.3, 7.9), ("Gulf of Darién", -77.0, 9.2),
    ],
}
