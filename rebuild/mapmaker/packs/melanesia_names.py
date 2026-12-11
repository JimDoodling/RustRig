"""The Melanesia pack's names: the hand lists the names step (names.py) is told. Natural Earth has the cities, big
rivers, lakes, seas, ranges, islands and the highest peaks; GeoNames (cities.json) has the towns of the countries the
pack names (see COUNTRIES: Papua New Guinea, the Solomon Islands, Vanuatu, New Caledonia, Fiji, and Indonesia for
Papua's and the south-east Moluccas' towns). GeoNames knows few of Papua New Guinea's towns, so its provincial,
highland, river and island stations are put in here; so are northern Australia's towns (the Australia pack's
country, named lightly by hand), and the atolls' (Tuvalu, Nauru); the crossings, peaks and volcanoes, ranges,
country, capes, islands, seas, lakes, beaches, dune fields and sights a driver would look for. Capitals, towns, peaks,
lakes, ranges, islands, river mouths, beaches, the dune field, hub towns and crossings are from Muse's lists of
2026-12-08 and 2026-12-10 as the critics checked them (their moved points and corrected spellings are used); the
rest are from general knowledge, good to a few kilometres. Checked against the heights and the land cover by
check_names_on_land.py.

Spelling: the spelling the country's own maps and road signs use: English in Papua New Guinea, the Solomons, Vanuatu
(Port Vila, not Port-Vila), Fiji and Australia; French with its accents in New Caledonia (Nouméa, Koné, Houaïlou,
Hienghène); Indonesian in Papua (Jayapura, Wamena, Sorong). GeoNames' quarters of Nouméa and Honiara are left out:
the map shows the city. The box stops at 179.95 E, short of the date line: Fiji's islands east of it (the Lau Group,
Taveuni's east side, Rabi's east end and Qamea) are not on the map. The map names no countries."""

CAPITALS = {"Admin-0 capital"}
NAMES_LEFT_OUT = {  # Natural Earth's names in the box that are not this map's to show, or that the hand lists put better
    "MELANESIA",  # the whole map
    "VANUATU", "FIJI", "TUVALU", "NOUVELLE-CALÉDONIE", "SOLOMON ISANDS",  # countries: the map names no countries
    "New Georgia Is.",  # the group: the hand list names New Georgia itself, nearly on the same spot
    "Lau Group",  # its middle is on the map's east edge, and nearly all of it east of 180, off the map
    # peaks whose Natural Earth spelling is not a driver's (names.py's peaks() takes no notice of RENAMED): put in by hand
    "Gunung Umsini", "Tomanivi", "Takuan",
}
TOWNS_LEFT_OUT = {
    # GeoNames' quarters of Nouméa, Honiara and Fiji's capital, and its entries that are not towns
    "Anse-Vata", "Artillerie", "Aérodrome", "Baie Des Citrons", "Ducos", "Faubourg Blanchot", "Haut-Magenta", "Logicoop", "Magenta",
    "Montravel", "N'Géa", "Normandie", "Nouville", "Orphelinat", "Ouémo", "Portes de Fer", "Quartier Latin", "Quatrième Kilomètre",
    "Receiving", "Rivière-Salée", "Septième Kilomètre", "Sixième Kilomètre", "Tina", "Trianon", "Val Plaisance", "Vallée des Colons",
    "Vallée du Génie", "Vallée du Tir", "Zone industriel Ducos", "Kaméré", "Tindu",
    "Kukum", "Rove - Lengakiki", "Mataniko", "Panatina", "Vavaea", "Vura", "Nggosi", "Mbumburu", "Kola'a",
    "Silo Number 1", "Moskona Barat",
    "Nandi",  # Natural Earth's old spelling of Nadi, which GeoNames has
}
TOWNS_FIRST = (  # towns shown first after Natural Earth's, best known first: the hub, ferry and route towns of the
    # overland routes and the towns of the wild places, which GeoNames' crowd of villages would otherwise push in until
    # the map is zoomed close (Lae, Goroka, Mount Hagen, Kundiawa and Luganville are Muse's checked hub towns)
    "Kundiawa", "Kainantu", "Wabag", "Tari", "Kokoda", "Kerema", "Kiunga", "Tabubil", "Maprik", "Angoram", "Ambunti", "Kokopo",
    "Buka", "Arawa", "Bulolo", "Wau", "Salamaua", "Finschhafen", "Wamena", "Timika", "Merauke", "Tanah Merah", "Nabire",
    "Lenakel", "Isangel", "Lakatoro", "Saratamata", "Koné", "Koumac", "Hienghène", "Thio", "Wé", "Tadine", "Fayaoué",
    "Rakiraki", "Nausori", "Korovou", "Nabouwalu", "Pacific Harbour", "Navala", "Auki", "Kirakira", "Lata", "Buala", "Tigoa",
    "Darwin", "Cairns", "Townsville", "Mount Isa", "Katherine", "Thursday Island", "Weipa", "Cooktown", "Normanton",
    "Tennant Creek", "Nhulunbuy", "Funafuti", "Yaren",
)
CREEKS = set()
RENAMED = {
    # towns: Natural Earth's and GeoNames' spellings, as a driver's map has them
    "Mt.  Hagen": "Mount Hagen", "Port-Vila": "Port Vila", "Port-Olry": "Port Olry", "Angoram Village": "Angoram",
    "Kokas Kota": "Kokas", "Yaté-Barrage": "Yaté", "Vaileka": "Rakiraki",
    # islands, ranges and country (after names.py has spelt them out)
    "Anatom": "Aneityum", "Éfaté": "Efate", "Île de Pins": "Isle of Pines", "Îles Loyauté": "Loyalty Islands",
    "San Cristobal": "Makira", "Rennell": "Rennell Island", "Manus": "Manus Island", "Yos Sudarso Island": "Kolepom Island",
    "Pentecost": "Pentecost Island", "Îles Chesterfield": "Chesterfield Islands", "Maoke Mountains": "Maoke Mountains",
    "New Guinea Highlands": "New Guinea Highlands", "NEW BRITAIN": "New Britain",
    # seas
    "Selat Dampier": "Dampier Strait",
    # rivers (a name here is used as it stands: no "River" is put after it)
    "Digul": "Digul River", "Mamberamo": "Mamberamo River", "Taritatu": "Taritatu River", "Baliem": "Baliem River",
}
OTHER_KIND = {}
BIG_WATERS = {"Pacific Ocean": 1.0, "Coral Sea": 1.0}

# name, longitude, latitude (and for a peak, metres)
BY_HAND = {
    "town": [
        # Papua New Guinea: the provincial, highland, river and island stations GeoNames leaves out (Mingende, Navala from
        # Muse's checked hub towns)
        ("Wapenamanda", 143.89, -5.64), ("Laiagam", 143.5068, -5.5368), ("Kopiago", 142.49, -5.39), ("Koroba", 142.74, -5.69),
        ("Nipa", 143.45, -6.15), ("Pangia", 144.112, -6.371), ("Kerowagi", 144.85, -5.92), ("Gembogl", 145.09, -5.88),
        ("Banz", 144.62, -5.80), ("Chuave", 145.12, -6.12), ("Mingende", 144.93, -6.05), ("Okapa", 145.6245, -6.5218),
        ("Henganofi", 145.55, -6.29), ("Kaiapit", 146.26, -6.27), ("Nadzab", 146.73, -6.57), ("Mumeng", 146.62, -6.97),
        ("Menyamya", 146.02, -7.21), ("Aseki", 146.19, -7.35), ("Garaina", 147.147, -7.8829), ("Salamaua", 147.0558, -7.0512),
        ("Kikori", 144.24, -7.41), ("Moro", 143.24, -6.36), ("Balimo", 142.94, -8.05), ("Lake Murray", 141.484, -7.0104),
        ("Telefomin", 141.64, -5.13), ("Malalaua", 146.15, -8.07), ("Kairuku", 146.53, -8.82),
        ("Kupiano", 148.2369, -10.084), ("Sogeri", 147.43, -9.42), ("Tufi", 149.32, -9.08),
        ("Oro Bay", 148.48, -8.90), ("Esa'ala", 150.81, -9.74), ("Losuia", 151.051, -8.541), ("Bwagaoia", 152.83, -10.69),
        ("Bogia", 144.97, -4.27), ("Saidor", 146.47, -5.62), ("Kinim", 145.9335, -4.5571), ("Maprik", 143.05, -3.63),
        ("Lumi", 142.04, -3.48), ("Nuku", 142.48, -3.67), ("Bialla", 151.01, -5.33),
        ("Pomio", 151.5216, -5.5231), ("Talasea", 150.01, -5.27), ("Konos", 151.7715, -3.1315), ("Momote", 147.42, -2.06),
        ("Buin", 155.69, -6.74), ("Wakunai", 155.2208, -5.8603), ("Torokina", 155.0673, -6.2239),
        # the Solomon Islands, Vanuatu, New Caledonia and Fiji: island stations and towns GeoNames leaves out
        ("Tigoa", 160.1438, -11.5478), ("Seghe", 157.87, -8.57), ("Lenakel", 169.2675, -19.533),
        ("Lolowai", 167.9928, -15.2891), ("Craig Cove", 167.93, -16.26), ("Ipota", 169.286, -18.8565), ("Anelghowhat", 169.7815, -20.2408),
        ("Fayaoué", 166.55, -20.65), ("Nausori", 178.56, -18.03), ("Korovou", 178.53, -17.80), ("Nabouwalu", 178.70, -16.99),
        ("Pacific Harbour", 178.08, -18.25), ("Navala", 177.82, -17.667), ("Matei", 179.8777, -16.6893),
        # northern Australia (the Australia pack's country)
        ("Darwin", 130.84, -12.46), ("Palmerston", 130.98, -12.48), ("Katherine", 132.26, -14.47), ("Jabiru", 132.84, -12.67),
        ("Nhulunbuy", 136.78, -12.18), ("Alyangula", 136.42, -13.85), ("Borroloola", 136.30, -16.07), ("Tennant Creek", 134.19, -19.65),
        ("Elliott", 133.54, -17.55), ("Mataranka", 133.07, -14.92), ("Pine Creek", 131.83, -13.82), ("Adelaide River", 131.10, -13.24),
        ("Maningrida", 134.23, -12.06), ("Ngukurr", 134.73, -14.73), ("Daly Waters", 133.37, -16.25), ("Galiwin'ku", 135.6186, -11.9613),
        ("Gunbalanya", 133.07, -12.33), ("Camooweal", 138.12, -19.92), ("Mount Isa", 139.49, -20.73), ("Cloncurry", 140.51, -20.71),
        ("Julia Creek", 141.75, -20.66), ("Richmond", 143.14, -20.73), ("Hughenden", 144.20, -20.84), ("Winton", 143.04, -22.39),
        ("Boulia", 139.91, -22.91), ("Normanton", 141.07, -17.67), ("Karumba", 140.84, -17.49), ("Burketown", 139.55, -17.74),
        ("Doomadgee", 138.83, -17.94), ("Gununa", 139.18, -16.666), ("Weipa", 141.87, -12.63), ("Bamaga", 142.39, -10.89),
        ("Thursday Island", 142.22, -10.58), ("Coen", 143.20, -13.95), ("Lockhart River", 143.34, -12.79), ("Laura", 144.45, -15.56),
        ("Cooktown", 145.25, -15.47), ("Port Douglas", 145.4608, -16.4802), ("Mossman", 145.37, -16.46), ("Cairns", 145.77, -16.92),
        ("Kuranda", 145.64, -16.82), ("Mareeba", 145.42, -17.00), ("Atherton", 145.48, -17.27), ("Innisfail", 146.03, -17.52),
        ("Tully", 145.92, -17.93), ("Cardwell", 146.03, -18.27), ("Ingham", 146.16, -18.65), ("Townsville", 146.82, -19.26),
        ("Ayr", 147.40, -19.57), ("Charters Towers", 146.26, -20.07), ("Bowen", 148.25, -20.01), ("Proserpine", 148.58, -20.40),
        ("Airlie Beach", 148.72, -20.27), ("Mackay", 149.185, -21.14), ("Sarina", 149.22, -21.42), ("Moranbah", 148.05, -22.00),
        ("Clermont", 147.64, -22.82), ("Collinsville", 147.84, -20.55), ("Georgetown", 143.55, -18.29), ("Croydon", 142.24, -18.20),
        ("Chillagoe", 144.52, -17.15), ("Kowanyama", 141.75, -15.48), ("Pormpuraaw", 141.6077, -14.8976), ("Aurukun", 141.72, -13.35),
        # the atolls of Tuvalu and Nauru (Fiji's Rotuma is not on the map: WorldCover has no tile of it, so it is sea)
        ("Funafuti", 179.1951, -8.5218), ("Yaren", 166.925, -0.54556),
    ],
    "peak": [  # peaks and volcanoes, from Muse's checked list and general knowledge
        ("Mount Giluwe", 143.88667, -6.04333, 4367), ("Mount Yasur", 169.44833, -19.52833, 361), ("Mount Tomanivi", 178.0182, -17.6147, 1324),
        ("Puncak Trikora", 138.683, -4.267, 4750), ("Puncak Mandala", 140.2897, -4.7083, 4760), ("Mount Umsini", 133.983, -1.15, 2940),
        ("Mount Takuan", 155.6091, -6.4434, 2243), ("Mount Lamington", 148.15, -8.95, 1680), ("Mount Bosavi", 142.83, -6.60, 2507),
        ("Bagana", 155.19, -6.14, 1855), ("Manam", 145.04, -4.08, 1807), ("Karkar", 145.9779, -4.6779, 1839),
        ("Mount Garet", 167.83, -15.40, 1496), ("Mount Marum", 168.12, -16.25, 1270),
        ("Mount Michael", 145.315, -6.4049, 3647), ("Mount Albert Edward", 147.403, -8.4124, 3990),
    ],
    "landmark": [
        # crossings and ferries (from Muse's checked crossings list): the Highlands Highway, the bridges and the sea links
        ("Yalu Bridge", 146.85, -6.64), ("Markham Bridge", 146.97, -6.72), ("Daulo Pass", 145.18, -5.99),
        ("Yonki Dam (Highlands Highway)", 145.99, -6.23), ("Kokoda Track, Owers' Corner", 147.42, -9.37),
        ("Natovi Landing ferry", 178.55, -17.66), ("Nabouwalu ferry", 178.70, -16.99),
        # sights and wild places
        ("Kuk Swamp", 144.33, -5.78), ("Plaine des Lacs", 166.88, -22.25), ("Yasur ash plain", 169.42, -19.52),
        ("Million Dollar Point", 167.17722, -15.51444), ("Port Resolution", 169.4953, -19.5206),
        # beaches (Muse's checked list, with the critics' moved points): coral sand but where noted
        ("Ela Beach", 147.15616, -9.47965), ("Champagne Beach", 167.12038, -15.14379), ("Natadola Beach", 177.3191, -18.1011),
        ("Fayaoué Beach", 166.5369, -20.6484), ("Denarau Beach", 177.373, -17.773), ("Pacific Harbour Beach", 178.0623, -18.2603),
    ],
    "desert": [  # the dune field, set over the middle of the sand (Muse's checked dune list)
        ("Sigatoka Sand Dunes", 177.4889, -18.1666),
    ],
    "range": [  # set over the middle of each range (Muse's checked list, and general knowledge)
        ("Adelbert Range", 145.25, -4.71667), ("Bismarck Range", 144.75, -5.5), ("Finisterre Range", 146.375, -5.95417),
        ("Saruwaged Range", 147.09083, -6.31083), ("Star Mountains", 141.0, -5.0), ("Torricelli Range", 142.25, -3.38333),
        ("Prince Alexander Mountains", 143.5, -3.6), ("Kubor Range", 144.6, -6.1), ("Nakauvadra Range", 178.15, -17.45),
        ("Great Dividing Range", 145.0, -17.8),
    ],
    "country": [
        ("Sepik Plains", 142.8, -4.0), ("Trans-Fly", 142.0, -8.6), ("Baliem Valley", 138.95, -4.05), ("Wahgi Valley", 144.5, -5.85),
        ("Markham Valley", 146.3, -6.4), ("Ramu Valley", 145.6, -5.6), ("Bird's Head Peninsula", 132.5, -1.3),
        ("Huon Peninsula", 147.0, -6.2), ("Papuan Peninsula", 149.5, -9.7), ("Gulf Country", 140.0, -17.8),
    ],
    "cape": [
        ("East Cape", 150.85, -10.23), ("Cape Nelson", 149.25, -9.0),
    ],
    "island": [
        ("Grande Terre", 165.35, -21.28333), ("Lifou", 167.2, -20.9), ("Maré", 167.9833, -21.5167), ("Ouvéa", 166.56194, -20.65222),
        ("Long Island", 147.117, -5.35), ("Umboi Island", 147.867, -5.533), ("Fergusson Island", 150.675, -9.5175),
        ("Normanby Island", 151.0, -10.0), ("Kiriwina", 151.051, -8.541), ("Woodlark Island", 152.73611, -9.12083),
        ("Misima", 152.71667, -10.68333), ("Tagula Island", 153.43333, -11.5), ("Rossel Island", 154.15, -11.35),
        ("Kolombangara", 157.06667, -7.96667), ("New Georgia", 157.5, -8.25), ("Ambae", 167.83333, -15.4), ("Maewo", 168.1634, -15.1757),
        ("Ovalau", 178.79056, -17.68806), ("Taveuni", 179.8896, -16.7783), ("Lihir Island", 152.6, -3.1), ("Yapen", 136.2, -1.75),
        ("Kai Islands", 132.7, -5.6), ("Denarau Island", 177.373, -17.773), ("Gaua", 167.5193, -14.27),
    ],
    "sea": [
        ("Pacific Ocean", 170.0, -5.0), ("Grand Lagon Sud", 166.9, -22.5), ("Cenderawasih Bay", 135.5, -2.5), ("Huon Gulf", 147.3, -7.0), ("Milne Bay", 150.6, -10.4),
        ("Bligh Water", 178.0, -17.0), ("Koro Sea", 179.3, -17.6), ("Vitiaz Strait", 147.4, -5.8), ("St George's Channel", 152.5, -4.4),
        ("New Georgia Sound", 158.5, -8.3), ("Iron Bottom Sound", 160.0, -9.2),
        # lakes Natural Earth leaves out (Muse's checked list)
        ("Lake Kutubu", 143.33333, -6.4), ("Lake Letas", 167.53333, -14.28333), ("Lake Tegano", 160.435, -11.741),
        ("Lake Sentani", 140.53, -2.61), ("Lake Paniai", 136.35, -3.90), ("Chambri Lakes", 143.12, -4.27), ("Lac de Yaté", 166.95, -22.15),
    ],
}
