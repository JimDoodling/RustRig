"""The Antarctic Peninsula pack's names: the hand lists the names step (names.py) is told. Natural Earth has the big
islands, Graham Land and Palmer Land, a few capes and the seas, and Mount Jackson; it has most of the stations too,
under the names of its own, but they are all put in here by hand from Muse's checked station list (COMNAP's
positions, with the critics' fixes) so that each is spelt as a driver's map has it and stands where the station does.
Antarctica has no towns: the stations are the map's towns, the places a job starts and ends. Peaks, islands, ice
shelves, capes, beaches and seas are from Muse's lists of 2026-12-10 as the critics checked them; the rest
(the stations Muse's list leaves out, a few peaks, islands, straits and ranges) are from general knowledge, good to
a few kilometres. Checked against the map's own land by check_names_on_land.py (with a land cover made from the built
surfaces: WorldCover stops at 60 S) and the peaks against the map's own heights (the height tiles the checker reads
are wrong here). Stations, beaches and capes that fell a pixel or two into the sea on this map's coastline were put on
the nearest land; Cuverville Island (2 km across) is too small for the map's coast and its landing is left out.

Spelling: the English the stations' own programmes use (San Martín Base, Cámara Base, Comandante Ferraz Station).
The map names no countries and no claims."""

CAPITALS = set()
NAMES_LEFT_OUT = {
    "Drake Passage",  # Natural Earth's middle of the passage falls on Anvers Island in this box: put in by hand
}
TOWNS_LEFT_OUT = {  # Natural Earth's stations: all put in by hand (Elephant Island is no station: a refuge hut)
    "Artigas Base", "Capitan Arturo Prat Station", "Marambio Base", "Rothera Station", "Palmer Station", "Base Presidente Montalva",
    "Carlini Base", "King Sejong Station", "Great Wall Station", "Escudero Base", "Elephant Island", "San Martín Base",
    "Gen. O'Higgins Base", "Esperanza Base",
}

STATIONS = [  # name, longitude, latitude[, metres of bare ground about it]: the stations, from Muse's checked list (COMNAP's
    # positions as the critics fixed them) and, after it, general knowledge. Year-round first
    ("Rothera Research Station", -68.130, -67.568, 500), ("Palmer Station", -64.0532, -64.7750), ("Vernadsky Station", -64.257, -65.246),
    ("Esperanza Base", -56.9968, -63.3955, 450), ("Marambio Base", -56.657, -64.245, 700), ("San Martín Base", -67.102, -68.130),
    ("Frei Station", -58.967, -62.200, 500), ("Bellingshausen Station", -58.961, -62.197), ("Great Wall Station", -58.962, -62.217, 400),
    ("King Sejong Station", -58.787, -62.223, 400), ("Arctowski Station", -58.474, -62.160), ("Comandante Ferraz Station", -58.391, -62.083),
    ("Artigas Base", -58.904, -62.184), ("Escudero Base", -58.963, -62.201), ("Carlini Base", -58.6673, -62.2378),
    ("O'Higgins Station", -57.8994, -63.3212), ("Prat Base", -59.665, -62.479),
    ("Cámara Base", -59.9186, -62.5947, 250),  # on Half Moon Island (Muse's checked coast list)
    # general knowledge: the summer stations of Livingston and Deception Islands and the Danco Coast, Machu Picchu on
    # King George Island, Fossil Bluff on Alexander Island
    ("Juan Carlos I Base", -60.389, -62.663, 250), ("St. Kliment Ohridski Base", -60.364, -62.641, 250),
    ("Gabriel de Castilla Base", -60.675, -62.977, 250), ("Decepción Base", -60.7071, -62.9724, 250),
    ("Almirante Brown Station", -62.8686, -64.8981, 250), ("González Videla Station", -62.857, -64.823, 200),
    ("Yelcho Base", -63.5827, -64.8763, 200), ("Machu Picchu Base", -58.471, -62.092, 250), ("Fossil Bluff", -68.283, -71.333, 250),
]
TOWNS_FIRST = tuple(name for name, *_ in STATIONS)  # the stations, year-round first (TOWNS_FIRST is how names.py ranks hand towns)
TOWNS_SIDE_BY_SIDE = set(TOWNS_FIRST)  # the Fildes Peninsula's stations stand a few hundred metres apart: all are kept
CREEKS = set()
RENAMED = {}
OTHER_KIND = {}
BIG_WATERS = {"Weddell Sea": 1.0, "Bellingshausen Sea": 1.0, "Drake Passage": 1.0}

# name, longitude, latitude (and for a peak, metres)
BY_HAND = {
    "town": [(name, lon, lat) for name, lon, lat, *_ in STATIONS],
    "peak": [  # from Muse's checked list (heights and places from each peak's own article), then general knowledge
        ("Mount Hope", -64.4545, -69.7981, 3239),  # Eternity Range: the Peninsula's highest. Muse's point (-64.555, -69.760) has
        # no summit near it in the map's heights: this is the highest ground (3,187 m) within 6 km of it
        ("Mount Stephenson", -69.717, -69.817, 2987),  # Alexander Island's highest
        ("Mount Français", -63.450, -64.633, 2825),  # Anvers Island
        ("Mount Parry", -62.417, -64.267, 2520),  # Brabant Island
        ("Mount Foster", -62.5519, -62.9955, 2025),  # Smith Island. Muse's point (unverified) is in the sea: this is
        # the island's summit in the map's heights (2,031 m), 6 km from it
        ("Mount Friesland", -60.186, -62.671, 1700),  # Livingston Island
    ],
    "landmark": [  # beaches and landings (Muse's checked coast list)
        ("Whalers Bay", -60.5673, -62.9788),  # black volcanic sand, steam at the waterline, the whaling station's ruins
        ("Baily Head", -60.5019, -62.9673),  # Deception's outer coast: a headland between black sand beaches
        ("Fildes Peninsula", -58.9506, -62.1981),  # ice-free gravel, the stations' tracks
    ],
    "range": [
        ("Eternity Range", -64.6, -69.75),  # Mount Hope's range (Muse's checked list)
    ],
    "country": [  # the ice shelves (Muse's checked list)
        ("Larsen C Ice Shelf", -62.5, -67.5), ("George VI Ice Shelf", -68.25, -71.75),
        ("Trinity Peninsula", -57.8, -63.5),  # general knowledge
    ],
    "cape": [
    ],
    "island": [  # Muse's checked list (the ones Natural Earth does not have), then general knowledge
        ("Snow Hill Island", -57.2, -64.467), ("Seymour Island", -56.75, -64.283), ("Alexander Island", -69.6, -71.0),
        ("Half Moon Island", -59.912, -62.597),
        ("Smith Island", -62.5417, -62.9506), ("Greenwich Island", -59.75, -62.52), ("Nelson Island", -59.05, -62.30),
        ("Robert Island", -59.40, -62.40), ("Wiencke Island", -63.42, -64.83), ("Clarence Island", -54.13, -61.20),
    ],
    "sea": [  # Muse's checked list puts the seas' middles outside the box: here are their parts in it (general knowledge)
        ("Weddell Sea", -56.5, -66.5), ("Bellingshausen Sea", -70.0, -66.2), ("Drake Passage", -61.5, -61.3),
        ("Gerlache Strait", -62.0, -64.4), ("Port Foster", -60.65, -62.95), ("Admiralty Bay", -58.45, -62.12),
        ("Maxwell Bay", -58.85, -62.24), ("Lemaire Channel", -63.9737, -65.0788), ("Prince Gustav Channel", -58.2109, -63.8917),
    ],
}
