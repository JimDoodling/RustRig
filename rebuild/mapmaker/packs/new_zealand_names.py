"""The New Zealand pack's names: the hand lists the names step (names.py) is told. Natural Earth has the cities, big
rivers, lakes, seas, ranges, islands and the highest peaks; GeoNames (cities.json) has the towns of the country the
pack names (see COUNTRIES: New Zealand). Here are put in the high-country, West Coast and back-road towns GeoNames
leaves out; the crossings and ferries, peaks and volcanoes, ranges, country, capes, islands, seas, lakes, beaches,
dune fields and sights a driver would look for. Towns, peaks, lakes, ranges, river mouths, beaches, dune fields, hub
towns and crossings are from Muse's lists of 2026-12-08 and 2026-12-10 as the critics checked them (their moved
points and corrected spellings are used); the rest are from general knowledge, good to a few kilometres. Checked
against the heights and the land cover by check_names_on_land.py.

Spelling: as the New Zealand Gazetteer has it, with the macrons of Māori names (Whangārei, Taupō, Whakatāne,
Wānaka, Kaikōura, Ōtaki) and the official dual names where there is one (Aoraki / Mount Cook, Takapō / Lake Tekapo,
Lake Ellesmere / Te Waihora, Te Oneroa-a-Tōhē / Ninety Mile Beach, Clutha River / Mata-Au). Oamaru is left as the
Gazetteer has it, without the macron of Ōamaru. GeoNames and Natural Earth give the names without macrons: MACRONS
below puts them back for the towns, and RENAMED for the rest. GeoNames' suburbs of the cities are left out: the
map shows the city, not its streets. The box stops at 178.9 E, so the Chatham Islands (176.5 W) are not on the map;
the Kermadecs and the subantarctic islands lie outside it too. The map names no countries."""

CAPITALS = {"Admin-0 capital"}
NAMES_LEFT_OUT = {  # Natural Earth's names in the box that are not this map's to show, or that the hand lists put better
    "NEW ZEALAND",  # a country: the map names no countries
    # peaks whose Natural Earth name or height is not the Gazetteer's (names.py's peaks() takes no notice of RENAMED): put in by hand
    "Coromandel",  # a peninsula: put in by hand, as RENAMED would rename the town of Coromandel too
    "Aoraki (Mount Cook)",  # Natural Earth's 3,754 m is the height before the 1991 rock fall; 3,724 m now
    "Mount Taranaki", "Mount Tapuaenuku",
}
TOWNS_LEFT_OUT = {
    # Natural Earth's names of the old cities Auckland swallowed in 2010 (Manukau is kept: its centre is a town of its own)
    "Waitakere", "North Shore",
    # GeoNames' suburbs of Auckland, Wellington, the Hutt, Porirua, Christchurch, Dunedin, Hamilton, Tauranga, Palmerston
    # North, Napier, Hastings, Nelson, Invercargill, Rotorua, New Plymouth, Whangārei, Gisborne and Timaru: every place of
    # each name lies within a few km of the city's centre (20 km for Auckland). The cities themselves, and the towns of
    # their own within that reach (Lower Hutt, Upper Hutt, Porirua, Mount Maunganui, Kumeu, Riverhead), are kept
    'Addington', 'Aidanfield', 'Akina', 'Albany', 'Alicetown', 'Andersons Bay', 'Arakura', 'Aranui', 'Aro Valley',
    'Ascot Park', 'Atawhai', 'Avalon', 'Avenal', 'Avondale', 'Avonhead', 'Avonside', 'Awapuni', 'Balaclava', 'Balmoral',
    'Bayswater', 'Beach Haven', 'Beckenham', 'Belfast', 'Belmont', 'Bethlehem', 'Bexley', 'Birchville', 'Birkdale',
    'Birkenhead', 'Bishopdale', 'Blockhouse Bay', 'Botany Downs', 'Boulcott', 'Brockville', 'Brooklyn', 'Brown Owl',
    'Browns Bay', 'Bryndwr', 'Bucklands Beach', 'Burnside', 'Burwood', 'Campbells Bay', 'Cannons Creek', 'Casebrook',
    'Cashmere', 'Caversham', 'Chatswood', 'Claudelands', 'Clifton', 'Cloverlea', 'Cockle Bay', 'Concord', 'Corstorphine',
    'Crofton Downs', 'Dallington', 'Eastern Beach', 'Eden Terrace', 'Ellerslie', 'Enner Glynn', 'Epsom', 'Epuni',
    'Farm Cove', 'Favona', 'Fendalton', 'Fitzherbert', 'Fitzroy', 'Forrest Hill', 'Frankleigh Park', 'Frankton Junction',
    'Freemans Bay', 'Gate Pa', 'Georgetown', 'Gladstone', 'Glen Innes', 'Glendale', 'Glendene', 'Glendowie', 'Glengarry',
    'Grafton', 'Grasmere', 'Green Bay', 'Green Island', 'Greenhithe', 'Greerton', 'Grey Lynn', 'Half Moon Bay',
    'Halfway Bush', 'Halswell', 'Hamilton East', 'Hamilton West', 'Harewood', 'Hataitai', 'Hauraki', 'Hawthorndale',
    'Heathcote Valley', 'Hei Hei', 'Heidelberg', 'Henderson', 'Highland Park', 'Hillcrest', 'Hillsborough', 'Hokowhitu',
    'Homai', 'Hoon Hay', 'Hornby', 'Houghton Bay', 'Howick', 'Huntsbury', 'Hurdon', 'Ilam', 'Island Bay', 'Johnsonville',
    'Judea', 'Kaiti', 'Karaka Bays', 'Karori', 'Kelburn', 'Kelson', 'Kelston', 'Kelvin Grove', 'Kenmure',
    'Kennedys Bush', 'Kensington', 'Kew', 'Khandallah', 'Kilbirnie', 'Kingsland', 'Kingswell', 'Kohimarama', 'Konini',
    'Lyall Bay', 'Lynfield', 'Lynmouth', 'Mahora', 'Mairehau', 'Mangapapa', 'Mangere', 'Mangere East', 'Manurewa',
    'Maori Hill', 'Maoribank', 'Maraenui', 'Marchwiel', 'Marybank', 'Maryhill', 'Massey', 'Massey East', 'Maungaraki',
    'Maupuia', 'McLaren Park', 'Meadowbank', 'Mellons Bay', 'Melrose', 'Merivale', 'Merrilands', 'Milford', 'Milson',
    'Mission Bay', 'Moana', 'Moera', 'Morningside', 'Mornington', 'Moturoa', 'Mount Cook', 'Mount Eden',
    'Mount Pleasant', 'Mount Victoria', 'Murrays Bay', 'Musselburgh', 'Naenae', 'Narrow Neck', 'Nelson South',
    'New Brighton', 'New Brighton North', 'New Lynn', 'New Windsor', 'Newfield', 'Newlands', 'Newmarket', 'Newton',
    'Newtown', 'Ngaio', 'Normandale', 'North East Valley', 'North Shore', 'Northcote', 'Northland', 'Northwood',
    'Ohinemutu', 'Onehunga', 'Onekawa', 'Onepoto', 'Opawa', 'Opoho', 'Oranga', 'Oratia', 'Oriental Bay', 'Otahuhu',
    'Otangarei', 'Otara', 'Otatara', 'Oteha Valley', 'Otumoetai', 'Owairaka', 'Owhiro Bay', 'Pakuranga',
    'Pakuranga Heights', 'Panmure', 'Papakowhai', 'Papanui', 'Paparangi', 'Papatoetoe', 'Paremata', 'Paremoremo',
    'Parklands', 'Parkside', 'Parkway', 'Parnell', 'Petone', 'Pine Hill', 'Point Chevalier', 'Ponsonby', 'Queenwood',
    'Raumanga', 'Raureka', 'Ravensbourne', 'Redcliffs', 'Redwood', 'Remuera', 'Riccarton', 'Riverstone Terraces',
    'Rosebank', 'Rosedale', 'Roseneath', 'Roslyn', 'Rothesay Bay', 'Royal Oak', 'Russley', 'Saint Clair',
    'Saint Heliers', 'Saint Johns', 'Saint Kilda', 'Saint Martins', 'Saint Marys Bay', 'Sandringham', 'Schnapper Rock',
    'Seatoun', 'Seaview', 'Shelly Park', 'Shiel Hill', 'Shirley', 'Sockburn', 'Somerfield', 'South Dunedin',
    'South New Brighton', 'Southshore', 'Spotswood', 'Spreydon', 'Strathern', 'Strathmore Park', 'Strowan', 'Sunnyhills',
    'Sunnyvale', 'Sydenham', 'Tahunanui', 'Tainui', 'Taita', 'Takapuna', 'Takaro', 'Tamaki', 'Tamarau', 'Te Aro',
    'Te Atatu Peninsula', 'Te Atatu South', 'Te Hapara', 'Te Papapa', 'Terrace End', 'Thorndon', 'Three Kings',
    'Tikipunga', 'Titahi Bay', 'Titirangi', 'Totara Park', 'Unsworth Heights', 'Upper Riccarton', 'Utuhina', 'Victoria',
    'Vogeltown', 'Wadestown', 'Waiatarua', 'Waikiwi', 'Waima', 'Waimairi Beach', 'Waimataitai', 'Wainoni', 'Waitakere',
    'Waitangirua', 'Waiwhetu', 'Wakari', 'Wallaceville', 'Waltham', 'Washington Valley', 'Waterloo', 'Waterview',
    'Watlington', 'Waverley', 'Welbourn', 'Wellington Central', 'West End', 'West Harbour', 'Western Heights',
    'Westmere', 'Westmorland', 'Westown', 'Whataupoko', 'Wigram', 'Wilton', 'Windsor', 'Windsor Park', 'Wiri', 'Woburn',
    'Woodlands Park', 'Yaldhurst',
}
TOWNS_FIRST = (  # towns shown first after Natural Earth's, best known first: the ferry, hub and route towns of the
    # overland routes and the towns of the wild places, which GeoNames' crowd would otherwise push in until the map is
    # zoomed close (Oban, Hanmer Springs, St Arnaud from Muse's checked hub towns)
    "Bluff", "Hanmer Springs", "St Arnaud", "Haast", "Franz Josef", "Fox Glacier", "Arthur's Pass", "Mount Cook Village",
    "Lake Tekapo", "Twizel", "Ōmarama", "Milford Sound", "Glenorchy", "Arrowtown", "Murchison", "Reefton", "Springs Junction",
    "Karamea", "Collingwood", "Tākaka", "Punakaiki", "National Park", "Waiouru", "Ohakune", "Taihape", "Ōpōtiki", "Ruatōria",
    "Te Araroa", "Tolaga Bay", "Wairoa", "Kaitāia", "Ahipara", "Rawene", "Russell", "Paihia", "Akaroa", "Methven", "Cromwell",
    "Alexandra", "Ranfurly", "Kurow", "Lumsden", "Tuatapere", "Owaka", "Raglan", "Whitianga", "Coromandel", "Dargaville",
    "Waitomo", "Ōwhango", "Culverden", "Cheviot", "Seddon", "Waipukurau", "Dannevirke", "Martinborough", "Te Kaha",
)
CREEKS = set()
MACRONS = {  # towns of either list, as the Gazetteer spells them (looked up before RENAMED: see _Named)
    "Whangarei": "Whangārei", "Taupo": "Taupō", "Whakatane": "Whakatāne", "Wanaka": "Wānaka", "Kaikoura": "Kaikōura",
    "Hawera": "Hāwera", "Turangi": "Tūrangi", "Otaki": "Ōtaki", "Otaki Beach": "Ōtaki Beach", "Opotiki": "Ōpōtiki",
    "Paekakariki": "Paekākāriki", "Otorohanga": "Ōtorohanga", "Ngaruawahia": "Ngāruawāhia", "Whangamata": "Whangamatā",
    "Opunake": "Ōpunake", "Ohope Beach": "Ōhope", "Maketu": "Maketū", "Ruakaka": "Ruakākā", "Mangere": "Māngere",
    "Mangere East": "Māngere East", "Otahuhu": "Ōtāhuhu", "Otara": "Ōtara", "Takaka": "Tākaka", "Mapua": "Māpua",
    "Oakura": "Ōakura", "Opua": "Ōpua", "Kaitaia": "Kaitāia", "Patea": "Pātea", "Ngatea": "Ngātea", "Taneatua": "Tāneatua",
    "Lake Hawea": "Lake Hāwea", "Omokoroa": "Ōmokoroa", "Tahunanui": "Tāhunanui",
}
RENAMED = {
    # islands, ranges, capes and country (after names.py has spelt them out): the dual names of 2013
    "North Island": "North Island / Te Ika-a-Māui", "South Island": "South Island / Te Waipounamu",
    "Stewart Island": "Stewart Island / Rakiura", "Southern Alps": "Southern Alps / Kā Tiritiri o te Moana",
    "N.I. Volcanic Plateau": "Volcanic Plateau",
    # lakes (names.py's lakes() takes no notice of NAMES_LEFT_OUT, only of this)
    "Lake Taupo": "Lake Taupō", "Lake Tekapo": "Takapō / Lake Tekapo", "Lake Ohau": "Lake Ōhau", "Lake Pukaki": "Lake Pūkaki",
    "Lake Manapouri": "Lake Manapōuri", "Lake Wanaka": "Lake Wānaka", "Lake Hawea": "Lake Hāwea",
    # rivers (a name here is used as it stands: no "River" is put after it)
    "Manawatu": "Manawatū River", "Oreti": "Ōreti River", "Clutha": "Clutha River / Mata-Au", "Grey": "Grey River / Māwheranui",
    "Whakatane": "Whakatāne River", "Patea": "Pātea River", "Pukaki": "Pūkaki River", "Ohau": "Ōhau River", "Hawea": "Hāwea River",
    "Rangitikei": "Rangitīkei River", "Motueka Left Branch": "Motueka River Left Branch", "Motueka Right Branch": "Motueka River Right Branch",
}


class _Named(dict):
    """RENAMED, which first spells a town of either list the Gazetteer's way (MACRONS). Only `get` does this, which is how
    names.py looks up towns, regions and lakes; rivers are looked up by key alone, so the river Patea and the town Patea
    can each have their own name."""

    def get(self, name, default=None):
        if name in MACRONS:
            return MACRONS[name]
        return dict.get(self, name, default)


RENAMED = _Named(RENAMED)
OTHER_KIND = {"Fiordland": "country", "Marlborough Sounds": "country"}  # Natural Earth calls them coasts: capes, to names.py
BIG_WATERS = {"Tasman Sea": 1.0, "Pacific Ocean": 1.0}

# name, longitude, latitude (and for a peak, metres)
BY_HAND = {
    "town": [  # the high-country, West Coast, East Cape and back-road towns GeoNames leaves out (St Arnaud, Oban's
        # place from Muse's checked hub towns)
        ("St Arnaud", 172.8478, -41.8012), ("Murchison", 172.329, -41.801), ("Reefton", 171.862, -42.116), ("Springs Junction", 172.181, -42.332),
        ("Karamea", 172.112, -41.247), ("Collingwood", 172.682, -40.678), ("Punakaiki", 171.336, -42.108), ("Charleston", 171.44, -41.903),
        ("Ross", 170.812, -42.897), ("Kumara", 171.184, -42.634), ("Arthur's Pass", 171.566, -42.941), ("Harihari", 170.559, -43.15),
        ("Whataroa", 170.36, -43.262), ("Ōkārito", 170.162, -43.223), ("Franz Josef", 170.182, -43.389), ("Fox Glacier", 170.017, -43.464),
        ("Haast", 169.042, -43.881), ("Makarora", 169.233, -44.233), ("Mount Cook Village", 170.096, -43.736), ("Lake Tekapo", 170.477, -44.004),
        ("Fairlie", 170.829, -44.099), ("Ōmarama", 169.966, -44.488), ("Kurow", 170.47, -44.733), ("Ranfurly", 170.10, -45.131),
        ("Roxburgh", 169.314, -45.541), ("Clyde", 169.316, -45.188), ("Glenorchy", 168.385, -44.851), ("Milford Sound", 167.926, -44.672),
        ("Manapōuri", 167.613, -45.566), ("Tuatapere", 167.687, -46.134), ("Lumsden", 168.443, -45.738), ("Mossburn", 168.236, -45.67),
        ("Owaka", 169.662, -46.452), ("Akaroa", 172.967, -43.804), ("Culverden", 172.846, -42.773), ("Waiau", 173.042, -42.655),
        ("Cheviot", 173.27, -42.813), ("Seddon", 174.073, -41.672), ("Ward", 174.132, -41.827), ("Kaikōura", 173.68, -42.40),
        ("Ōwhango", 175.383, -38.999), ("National Park", 175.391, -39.177), ("Waiouru", 175.668, -39.478), ("Waitomo", 175.104, -38.259),
        ("Kawhia", 174.822, -38.064), ("Port Waikato", 174.723, -37.389), ("Ruatōria", 178.317, -37.89), ("Tokomaru Bay", 178.31, -38.128),
        ("Tolaga Bay", 178.298, -38.37), ("Te Araroa", 178.366, -37.632), ("Te Kaha", 177.681, -37.743), ("Waipukurau", 176.554, -39.995),
        ("Eketāhuna", 175.703, -40.646), ("Russell", 174.122, -35.262), ("Opononi", 173.393, -35.512), ("Ōmāpere", 173.3878, -35.5325),
        ("Houhora", 173.106, -34.822), ("Te Kao", 172.962, -34.652), ("Oban", 168.128, -46.898),
    ],
    "peak": [  # peaks and volcanoes, from Muse's checked list and general knowledge
        ("Aoraki / Mount Cook", 170.142, -43.5952, 3724), ("Mount Aspiring / Tititea", 168.7279, -44.3841, 3033),
        ("Taranaki Maunga", 174.0638, -39.2964, 2518), ("Tapuae-o-Uenuku", 173.6628, -41.9959, 2885),
        ("Mount Tasman", 170.1571, -43.5658, 3497), ("Mount Sefton", 170.0418, -43.6826, 3151), ("Mount Tutoko", 168.0127, -44.5947, 2723),
        ("Mount Earnslaw / Pikirakatahi", 168.4106, -44.6224, 2819), ("Mount Ngauruhoe", 175.6348, -39.1584, 2291), ("Mount Tongariro", 175.6372, -39.1291, 1978),
        ("Mount Hikurangi", 178.0601, -37.917, 1752), ("Mount Tarawera", 176.5065, -38.227, 1111), ("Pūtauaki / Mount Edgecumbe", 176.7396, -38.1069, 820),
        ("Mauao / Mount Maunganui", 176.1711, -37.6293, 232), ("Rangitoto", 174.8579, -36.7874, 260), ("Mount Owen", 172.5408, -41.5521, 1875),
        ("Mount Arthur", 172.6812, -41.218, 1795), ("Mount Hutt", 171.5259, -43.4715, 2190), ("Mount Rolleston", 171.5108, -42.9116, 2275),
        ("Ben Lomond", 168.6156, -45.0069, 1748), ("Fanthams Peak / Panitahi", 174.0662, -39.3103, 1966),
    ],
    "landmark": [
        # crossings and ferries (from Muse's checked crossings list): Cook Strait's two ferries, the vehicle ferries of the
        # north's harbours, the passenger ferry to Stewart Island, and the back-country roads and their fords
        ("Cook Strait ferry, Wellington", 174.787, -41.262), ("Cook Strait ferry, Picton", 174.003, -41.287),
        ("Stewart Island ferry, Bluff", 168.344, -46.603), ("Rawene vehicle ferry", 173.505, -35.398), ("Ōpua-Okiato vehicle ferry", 174.1149, -35.3111),
        ("Skippers Bridge (closed)", 168.6868, -44.8444), ("Acheron Road fords", 172.956, -42.3959), ("Rainbow Road", 172.79, -42.16),
        ("Molesworth Station", 173.259127, -42.086289), ("Motu Road", 177.62, -38.27), ("42 Traverse", 175.44, -39.14),
        ("Rakaia Bridge", 172.04, -43.74), ("Desert Road", 175.735, -39.25),
        ("Haast Pass / Tioripatea", 169.045, -44.103), ("Lewis Pass", 172.395, -42.385), ("Lindis Pass", 169.65, -44.59),
        ("Homer Tunnel", 168.02, -44.765), ("Te Tii Marae, Waitangi", 174.081, -35.282),
        # sights and wild places
        ("Franz Josef Glacier / Kā Roimata o Hine Hukatere", 170.20, -43.47), ("Fox Glacier / Te Moeka o Tuawe", 170.07, -43.52),
        ("Tasman Glacier", 170.2205, -43.6033), ("Pancake Rocks", 171.326, -42.114), ("Waitomo Glowworm Caves", 175.104, -38.261),
        ("Huka Falls", 176.09, -38.649), ("Wai-O-Tapu", 176.37, -38.36), ("Moeraki Boulders", 170.8247, -45.3462),
        ("Cape Reinga Lighthouse", 172.68, -34.427),
        # beaches (Muse's checked list, with the critics' moved points): the west coast's black ironsand, the east's pale sand
        ("Te Oneroa-a-Tōhē / Ninety Mile Beach", 172.9262, -34.7161), ("Ripiro Beach", 173.90, -36.12), ("Baylys Beach", 173.7464, -35.9537),
        ("Piha Beach", 174.471, -36.954), ("Muriwai Beach", 174.4282, -36.83), ("Karekare Beach", 174.4761, -36.9864),
        ("Te Henga / Bethells Beach", 174.4476, -36.8906), ("Whatipu Beach", 174.481, -37.0297), ("Karioitahi Beach", 174.6539, -37.2821),
        ("Ngarunui Beach", 174.8316, -37.8133), ("Ōakura Beach", 173.95, -39.11667), ("Fitzroy Beach", 174.10472, -39.04694),
        ("Hot Water Beach", 175.82, -36.88167), ("Cathedral Cove", 175.79, -36.82833), ("Hahei Beach", 175.8, -36.83333),
        ("Pauanui Beach", 175.8666, -37.0172), ("Mount Maunganui Main Beach", 176.21484, -37.65976), ("Pāpāmoa Beach", 176.3, -37.703),
        ("Ōhope Beach", 177.043, -37.966), ("Wainui Beach", 178.0722, -38.6889), ("Waimārama Beach", 176.9933, -39.8152),
        ("Ocean Beach", 177.01, -39.744), ("Riversdale Beach", 176.0727, -41.0874), ("Paraparaumu Beach", 174.97944, -40.89378),
        ("Waikanae Beach", 175.017, -40.868), ("Coopers Beach", 173.509, -34.993), ("Waipu Beach", 174.474, -35.98),
        ("Omaha Beach", 174.7801, -36.3353), ("Pākiri Beach", 174.7406, -36.2532), ("Spirits Bay", 172.8252, -34.4511),
        ("Wharariki Beach", 172.67, -40.506), ("Pōhara Beach", 172.885, -40.834), ("Kaiteriteri Beach", 173.017, -41.037),
        ("Tāhunanui Beach", 173.2445, -41.2805), ("Rārangi Beach", 174.045, -41.39417), ("Gore Bay", 173.30953, -42.85869),
        ("Sumner Beach", 172.76447, -43.57144), ("New Brighton Beach", 172.731, -43.508), ("Birdlings Flat", 172.70575, -43.82442),
        ("Kaitorete Spit", 172.554, -43.8362), ("St Clair Beach", 170.48611, -45.91111), ("Long Beach", 170.63333, -45.75),
        ("Aramoana Beach", 170.7, -45.78333), ("Ōreti Beach", 168.2030, -46.3993), ("Colac Bay", 167.876, -46.362),
        ("Ōkārito Beach", 170.1565, -43.2231), ("Bruce Bay", 169.5667, -43.6036), ("Jackson Bay", 168.61667, -43.96667),
        ("Mason Bay", 167.7691, -46.9169), ("Farewell Spit", 172.86667, -40.51667),
    ],
    "desert": [  # the dune fields, set over the middle of the sand (Muse's checked dune list)
        ("Te Paki Sand Dunes", 172.762, -34.538), ("Pouto dunes", 174.03, -36.34), ("Hokianga North Head dunes", 173.358, -35.515),
        ("Mason Bay dunes", 167.77, -46.92), ("Lake Wainamu dunes", 174.452, -36.886), ("Manawatū dunes", 175.30, -40.35),
    ],
    "range": [  # set over the middle of each range (Muse's checked list, and general knowledge)
        ("Kaikōura Ranges", 173.66667, -42.0), ("Kaimanawa Range", 175.921, -39.223), ("Old Man Range", 169.16667, -45.33333),
        ("Paparoa Range", 171.58333, -42.0), ("Raukūmara Range", 178.03333, -37.78333), ("The Remarkables", 168.83333, -45.15),
        ("Remutaka Range", 175.16667, -41.16667), ("Ruahine Range", 176.1, -40.0), ("Tararua Range", 175.4, -40.8),
        ("Craigieburn Range", 171.63333, -43.2), ("Two Thumb Range", 170.602, -43.459), ("Kaweka Range", 176.37, -39.29),
        ("Kaimai Range", 175.92, -37.75), ("Ben Ohau Range", 170.0, -44.05), ("Darran Mountains", 168.1, -44.65),
        ("Rock and Pillar Range", 170.1, -45.45), ("Takitimu Mountains", 167.9, -45.75), ("Richmond Range", 173.2, -41.45),
    ],
    "country": [
        ("Canterbury Plains", 172.0, -43.7), ("Mackenzie Basin", 170.3, -44.25), ("Rangipo Desert", 175.68, -39.31),
        ("Hauraki Plains", 175.5, -37.3), ("Maniototo", 170.05, -45.1), ("Central Otago", 169.4, -45.05), ("Southland Plains", 168.4, -46.2),
        ("King Country", 175.2, -38.6), ("Te Urewera", 177.0, -38.65), ("Wairarapa", 175.6, -41.1), ("Aupōuri Peninsula", 172.9942, -34.7907),
        ("Coromandel Peninsula", 175.68, -36.96),
    ],
    "cape": [
        ("North Cape", 173.02, -34.41), ("East Cape", 178.55, -37.69), ("Cape Palliser", 175.29, -41.61), ("Cape Egmont", 173.76, -39.28),
        ("Cape Farewell", 172.69, -40.50), ("Cape Foulwind", 171.4578, -41.7522), ("Cape Kidnappers", 177.0957, -39.6435), ("Slope Point", 169.0, -46.67),
        ("Cape Campbell", 174.27, -41.73), ("Nugget Point", 169.82, -46.45),
    ],
    "island": [
        ("Great Barrier Island / Aotea", 175.41667, -36.2), ("Waiheke Island", 175.1, -36.8),
        ("D'Urville Island / Rangitoto ki te Tonga", 173.86667, -40.83333), ("Kāpiti Island", 174.92, -40.85), ("Mayor Island / Tūhua", 176.25, -37.29),
        ("Whakaari / White Island", 177.18, -37.52), ("Little Barrier Island / Hauturu", 175.08, -36.20), ("Three Kings Islands", 172.15, -34.16),
        ("Ruapuke Island", 168.5, -46.77), ("Whenua Hou / Codfish Island", 167.63, -46.77), ("Secretary Island", 166.93, -45.23),
        ("Resolution Island", 166.65, -45.67), ("Poor Knights Islands", 174.73, -35.47), ("Kawau Island", 174.84, -36.42),
        ("Arapawa Island", 174.3, -41.2),
    ],
    "sea": [
        ("Tasman Sea", 169.0, -40.0), ("Pacific Ocean", 177.0, -44.0), ("Hauraki Gulf", 175.0, -36.6), ("Foveaux Strait", 168.2, -46.7),
        ("Hawke Bay", 177.1, -39.3), ("Golden Bay", 172.85, -40.7), ("Tasman Bay", 173.1, -41.05), ("Pegasus Bay", 172.9, -43.3),
        ("Canterbury Bight", 171.8, -44.3), ("Kaipara Harbour", 174.2548, -36.4495), ("Manukau Harbour", 174.7, -37.0),
        ("Hokianga Harbour", 173.4212, -35.4451), ("Bay of Islands", 174.15, -35.2), ("Firth of Thames", 175.4, -37.05),
        ("Palliser Bay", 175.10, -41.50), ("Milford Sound / Piopiotahi", 167.8439, -44.6068), ("Doubtful Sound / Patea", 166.95, -45.3),
        ("Queen Charlotte Sound / Tōtaranui", 174.2, -41.2),
        # lakes Natural Earth leaves out (Muse's checked list)
        ("Lake Ellesmere / Te Waihora", 172.41667, -43.8), ("Lake Brunner / Kōtuku Moana", 171.45, -42.61667), ("Lake Tarawera", 176.45, -38.2),
        ("Lake Rotoiti", 176.4277, -38.039),
    ],
}
