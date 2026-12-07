"""The Hawaii pack's names: the hand lists the names step (names.py) is told, in the shape every pack has
them. Natural Earth has seven island names, two peaks and six towns here; GeoNames has some 240 towns, many
of them census blocks of Honolulu. So nearly everything a map of the islands should say is in BY_HAND: put
in from general knowledge, then checked against the land cover and the heights by check_names_on_land.py
(towns on land by built ground, beaches on the shore, capes by the sea, waters on water, peaks on a summit
of about the height given: see that file, and the numbers at the foot of this one).

Spelling: Hawaiian names are written with the kahakō (ā ē ī ō ū) and the ‘okina where the usual spelling is
sure. The ‘okina is written ‘ (U+2018), as Natural Earth and most of GeoNames write it: the game's font has
no ʻ (U+02BB), which would be drawn as an empty box."""

COUNTRIES = {"US"}  # whose towns the map names
CAPITALS = {"Admin-1 capital"}  # the kinds of place, in Natural Earth's words, marked as capitals: Honolulu, the state's

NAMES_LEFT_OUT = {  # names Natural Earth has inside the box that are put in by hand: the islands, so that all
    # eight show with the whole map in view, and the two peaks, which it puts kilometres from their summits
    "Hawai‘i", "Maui", "O‘ahu", "Kaua‘i", "Moloka‘i", "Läna‘i", "Ni‘ihau", "Mauna Kea", "Haleakalā"}
TOWNS_LEFT_OUT = {  # towns of the two lists that are not names a driver looks for: census blocks named for two or
    # three places at once, housing estates and bases, parts of Honolulu, and places given by hand as something
    # else. Wahiawa is Natural Earth's, which counts 175,000 people there and so draws it as a city: GeoNames has
    # the town. The last line is of places that stand within two kilometres of a better known one, which the
    # names step would otherwise show in its place (it keeps the first of two towns that close).
    "Wahiawa", "'A'ala", "Aina Haina-Hawaii Loa Ridge", "Airport", "Ala Moana - Kakaʻako", "Aliamanu / Salt Lakes / Foster Village",
    "Aliamanu Makai", "Barbers Point Housing", "Camp H.M. Smith", "Diamond Head", "Downtown", "East Honolulu", "East Kapolei",
    "East Manoa", "Farrington", "Financial District", "Ford Island", "Haiku-Pauwela", "Hanapēpē Heights", "Hauʻula-Punaluʻu",
    "Hickam Field", "Honaunau-Napoopoo", "Hālawa Heights", "Iwilei-Anuenue", "Joint Base Pearl Harbor Hickam", "Kaanapali Landing",
    "Kahuku-Kawela", "Kailua Town", "Kalaeloa-Campbell Industrial Park", "Kalaheo Hillside", "Kalanipuu", "Kapolei Villages",
    "Kaumakani-Hanapepe", "Kekaha-Waimea", "Kihei Mauka", "Ko ʻOlina-Honokai Hale", "Koloa-Poipu", "Koolauloa", "Kuakini",
    "Kuliouou - Kalani Iki", "Lower Aiea", "Lower McCully", "Lower Palolo", "Lower Pawaa", "Lower Pearl City", "Lower Waiau",
    "Lower Wilhelmina", "Makakilo / Kapolei / Honokai Hale", "Makakilo City", "Makakilo-Makaīwa Hills-Kunia", "Makua Valley",
    "Manana Housing", "Marine Corps Base Hawaii - MCBH", "Mayor Wright Housing", "McCully - Moiliili",
    "Mililani Mauka / Launani Valley", "Moanalua Valley", "Mākaha Valley", "Mākaha-Kaʻena", "Omao-Kukuiula",
    "Palama", "Schofield-Wheeler", "Sunset Beach-Pūpūkea", "Upper Kalihi Valley", "Upper Manoa", "Upper Palolo", "Upper Pauoa",
    "Wahiawā-Whitmore", "Waialae Nui Ridge-Ainakoa", "Waiau-Pacific Palisades", "Wailea-Makena", "Waiʻalae Nui-Country Club",
    "Ward Village", "Wheeler Army Airfield", "ʻEwa Beach-Iroquois Point", "ʻEwa Gentry-West Loch", "ʻEwa Villages-Honouliuli",
    "‘Aiea Heights",
    "Mō‘ili‘ili", "Punahou", "Tantalus", "Ala Moana", "Waimalu", "Newtown", "Hālawa", "‘Ele‘ele", "Dowsett Highlands",
    "Kamehameha Heights", "Fort Shafter", "Helemano", "Keolu Hills", "Enchanted Lake", "‘Ālewa Heights"}
TOWNS_FIRST = [  # the towns shown first, best known first (a judgement): after Natural Earth's six, and before the rest,
    # which come in the order that fills the map most evenly and so begin with the most out-of-the-way
    "Kahului", "Kāne‘ohe", "Kailua", "Lāhainā", "Kīhei", "Kapa‘a", "Waimea", "Pearl City", "Kapolei", "Hale‘iwa", "Kaunakakai",
    "Lāna‘i City", "Hāna", "Wai‘anae", "Waikīkī", "Hanalei", "Pāhoa", "Honoka‘a", "Captain Cook", "Volcano", "Nā‘ālehu", "Hāwī",
    "Kōloa", "Po‘ipū", "Hanapēpē", "Princeville", "Makawao", "Pā‘ia", "Lā‘ie", "Waimānalo", "Mililani", "‘Ewa Beach", "Waipahu",
    "‘Aiea", "Kea‘au", "Waikoloa Village", "Kawaihae", "Pāhala", "Ocean View", "Kekaha", "Kahuku", "Waialua", "Kula", "Kapalua",
    "Mā‘alaea", "Kalaupapa", "Maunaloa", "Pu‘uwai"]
CREEKS = set()  # rivers that are called creeks: Natural Earth maps no river here
RENAMED = {  # the lists' names as they are properly spelt, or as the place is known
    "Läna‘i": "Lāna‘i", "Lihue": "Līhu‘e", "Nuuanu - Punchbowl": "Nu‘uanu",
    "Aina Haina": "‘Āina Haina", "Ainaloa": "‘Āinaloa", "Aliamanu Mauka": "Āliamanu",
    "Diamond Head / Kapahulu / Saint Louis Heights": "Kapahulu", "Discovery Harbor": "Discovery Harbour", "Haliimaile": "Hāli‘imaile",
    "Hana": "Hāna", "Hawaiian Ocean View": "Ocean View", "Haʻikū": "Ha‘ikū", "Kahaluu-Keauhou": "Keauhou", "Kakaʻako": "Kaka‘ako",
    "Kalihi-Palama": "Kalihi", "Kaneohe": "Kāne‘ohe", "Kapaau": "Kapa‘au", "Ko Olina": "Ko ‘Olina", "Koloa": "Kōloa",
    "Lahaina": "Lāhainā", "Lanai City": "Lāna‘i City", "Lawai": "Lāwa‘i", "Liliha - Kapalama": "Liliha",
    "Makiki / Lower Punchbowl / Tantalus": "Makiki", "Manoa": "Mānoa", "Mililani Town": "Mililani", "Mokulēia": "Mokulē‘ia",
    "Nanawale Estates": "Nānāwale Estates", "Napili-Honokowai": "Nāpili-Honokōwai", "Olinda, CDP": "Olinda", "Paia": "Pā‘ia",
    "Palolo": "Pālolo", "Pepeekeo": "Pepe‘ekeo", "Pupukea": "Pūpūkea", "Waialae - Kahala": "Kāhala", "Waialae Iki": "Wai‘alae Iki",
    "Waianae": "Wai‘anae", "Waihee-Waiehu": "Waihe‘e", "Waikoloa": "Waikoloa Village", "Waimanalo": "Waimānalo", "Waipio": "Waipi‘o",
}
OTHER_KIND = {}  # names Natural Earth files under a kind that does not suit them: none here

# Everything put in by hand but the towns and the peaks, with the zoom each first shows at (1 is the whole
# chain in view; an island fills the screen at about 6; 10 and over is a district close up): name,
# longitude, latitude, level. BY_HAND and BIG_WATERS below are made from these rows.
_PLACED = {
    "landmark": [
        # Hawai‘i
        ("Waipi‘o Valley", -155.595, 20.110, 3), ("Pololū Valley", -155.733, 20.202, 6), ("Waimanu Valley", -155.6373, 20.138, 10),
        ("Hi‘ilawe Falls", -155.597, 20.097, 10), ("‘Akaka Falls", -155.1535, 19.8539, 6), ("Rainbow Falls", -155.109, 19.7193, 10),
        ("Halema‘uma‘u", -155.2867, 19.4069, 6), ("Kīlauea Iki", -155.250, 19.4145, 10), ("Moku‘āweoweo", -155.5925, 19.472, 6),
        ("Pu‘u ‘Ō‘ō", -155.105, 19.3885, 6), ("Mauna Ulu", -155.2115, 19.3665, 10), ("Nāhuku (Thurston Lava Tube)", -155.2386, 19.4137, 10),
        ("Hōlei Sea Arch", -155.096, 19.2955, 10), ("Kapoho lava field (2018)", -154.845, 19.497, 6),
        ("Kalapana lava field", -155.03, 19.335, 6), ("Lava Tree State Monument", -154.9035, 19.4835, 10),
        ("Mauna Loa Observatory", -155.576, 19.536, 10), ("Hale Pōhaku", -155.456, 19.7595, 10), ("Lake Waiau", -155.4776, 19.8113, 10),
        ("Pu‘uhonua o Hōnaunau", -155.9103, 19.4216, 6), ("Kaloko-Honokōhau", -156.022, 19.679, 10),
        ("Pu‘ukoholā Heiau", -155.8205, 20.0265, 10),
        ("Hāpuna Beach", -155.8245, 19.991, 6), ("Kauna‘oa Beach", -155.824, 20.0065, 10), ("‘Anaeho‘omalu Beach", -155.8892, 19.9127, 10),
        ("Manini‘ōwali Beach (Kua Bay)", -156.0058, 19.8102, 10), ("Magic Sands Beach", -155.9715, 19.5943, 10),
        ("Kahalu‘u Beach", -155.9665, 19.5795, 10), ("Punalu‘u Black Sand Beach", -155.5045, 19.1357, 6),
        ("Papakōlea Green Sand Beach", -155.6465, 18.9365, 6), ("Pohoiki Beach", -154.846, 19.458, 10),
        ("Kaimū Beach", -154.9674, 19.3577, 10), ("Richardson Beach", -155.0133, 19.7358, 10),
        ("Spencer Beach", -155.8226, 20.0237, 10), ("Makalawena Beach", -156.0297, 19.7908, 10), ("Honoli‘i Beach", -155.0925, 19.7575, 10),
        ("Ho‘okena Beach", -155.901, 19.3815, 10),
        ("Captain Cook Monument", -155.9335, 19.4812, 10), ("Lapakahi", -155.8995, 20.176, 10), ("Mo‘okini Heiau", -155.878, 20.2575, 10),
        ("Kaūmana Caves", -155.1165, 19.6865, 10), ("Pu‘u Loa Petroglyphs", -155.129, 19.289, 10), ("Hilina Pali", -155.31, 19.297, 10),
        ("Maunakea Observatories", -155.474, 19.8235, 6), ("Hu‘ehu‘e lava flow (1801)", -156.035, 19.75, 8),
        # Maui
        ("Haleakalā Crater", -156.17, 20.715, 3), ("‘Īao Valley", -156.545, 20.881, 6), ("‘Ohe‘o Gulch", -156.0445, 20.6625, 6),
        ("Waimoku Falls", -156.057, 20.680, 10), ("Kaupō Gap", -156.13, 20.675, 10), ("Ko‘olau Gap", -156.185, 20.765, 10),
        ("Pi‘ilanihale Heiau", -156.0385, 20.800, 10), ("Pu‘u Ōla‘i", -156.4495, 20.6345, 10), ("Twin Falls", -156.243, 20.9115, 10),
        ("Polipoli", -156.333, 20.6775, 10), ("Kanahā Pond", -156.455, 20.891, 10), ("Keālia Pond", -156.481, 20.7937, 10),
        ("Pu‘u Keka‘a (Black Rock)", -156.6955, 20.927, 10), ("Olowalu Petroglyphs", -156.618, 20.819, 10),
        ("Kā‘anapali Beach", -156.6953, 20.9244, 6), ("Mākena Beach", -156.4474, 20.6317, 6), ("Ho‘okipa Beach", -156.3565, 20.934, 6),
        ("Kama‘ole Beach", -156.4475, 20.7205, 10), ("Baldwin Beach", -156.392, 20.9125, 10), ("Hāmoa Beach", -155.9878, 20.7195, 10),
        ("Wai‘ānapanapa Beach", -156.003, 20.7879, 10), ("D.T. Fleming Beach", -156.6517, 21.0048, 10),
        ("Kaihalulu (Red Sand Beach)", -155.9835, 20.7545, 10), ("Kōkī Beach", -155.9848, 20.7279, 10),
        # Lāna‘i
        ("Keahiakawelo (Garden of the Gods)", -156.997, 20.887, 6), ("Kaunolū", -156.962, 20.7355, 10), ("Pu‘u Pehe", -156.89, 20.7343, 10),
        ("Hulopo‘e Beach", -156.8955, 20.7405, 6), ("Polihua Beach", -157.0362, 20.9217, 10),
        ("Shipwreck Beach (Kaiolohia)", -156.9078, 20.917, 10),
        # Moloka‘i
        ("Hālawa Valley", -156.745, 21.157, 6), ("Pelekunu Valley", -156.876, 21.15, 10), ("Wailau Valley", -156.8369, 21.15, 10),
        ("Moloka‘i Sea Cliffs", -156.925, 21.165, 6), ("Kalaupapa Lookout", -157.006, 21.173, 10), ("Mo‘omomi Dunes", -157.16, 21.197, 6),
        ("Pāpōhaku Beach", -157.25, 21.182, 6), ("Kapuāiwa Coconut Grove", -157.041, 21.0965, 10), ("Waikolu Lookout", -156.932, 21.129, 10),
        ("Kepuhi Beach", -157.249, 21.1923, 10),
        # O‘ahu
        ("Diamond Head", -157.806, 21.2615, 3), ("Punchbowl Crater", -157.848, 21.313, 10), ("Hālona Blowhole", -157.6766, 21.2821, 10),
        ("Nu‘uanu Pali Lookout", -157.7935, 21.367, 6), ("Mānoa Falls", -157.7995, 21.341, 10), ("Kawainui Marsh", -157.755, 21.39, 10),
        ("Kualoa", -157.838, 21.519, 6), ("Kahana Valley", -157.885, 21.535, 10), ("Waimea Valley", -158.050, 21.636, 10),
        ("Dole Plantation", -158.0375, 21.526, 10), ("Kolekole Pass", -158.115, 21.475, 10), ("Mākua Valley", -158.215, 21.527, 10),
        ("Waikīkī Beach", -157.827, 21.276, 3), ("Ala Moana Beach", -157.848, 21.289, 10), ("Sandy Beach", -157.672, 21.2854, 10),
        ("Makapu‘u Beach", -157.661, 21.311, 10), ("Kailua Beach", -157.7269, 21.3979, 6), ("Sunset Beach", -158.0391, 21.6782, 6),
        ("‘Ehukai Beach (Pipeline)", -158.052, 21.665, 6), ("Laniākea Beach", -158.0819, 21.6215, 10), ("Mākaha Beach", -158.2231, 21.4782, 10),
        ("Keawa‘ula Beach (Yokohama Bay)", -158.2472, 21.5535, 10), ("Lanikai Beach", -157.715, 21.3928, 10),
        ("Bellows Beach", -157.7093, 21.3639, 10), ("Kaiaka Bay Beach", -158.121, 21.5825, 10), ("Mokulē‘ia Beach", -158.19, 21.5805, 10),
        ("Turtle Bay", -157.997, 21.705, 10), ("Byodo-In Temple", -157.8325, 21.4305, 10), ("Ho‘omaluhia Garden", -157.805, 21.386, 10),
        ("Kūkaniloko Birthstones", -158.037, 21.505, 10), ("Pu‘u o Mahuka Heiau", -158.0605, 21.6425, 10),
        ("Sacred Falls (Kaliuwa‘a)", -157.93, 21.578, 10), ("‘Iolani Palace", -157.8587, 21.3068, 10),
        ("Makapu‘u Lighthouse", -157.6497, 21.3098, 10),
        # Kaua‘i
        ("Waimea Canyon", -159.66, 22.07, 3), ("Kōke‘e", -159.6575, 22.1305, 6), ("Kalalau Lookout", -159.6465, 22.151, 10),
        ("Kalalau Valley", -159.655, 22.165, 6), ("Wailua Falls", -159.3785, 22.0345, 6), ("‘Ōpaeka‘a Falls", -159.3615, 22.0495, 10),
        ("Spouting Horn", -159.493, 21.8846, 10), ("Waipo‘o Falls", -159.655, 22.106, 10), ("Hanakāpī‘ai Falls", -159.599, 22.185, 10),
        ("Fern Grotto", -159.361, 22.039, 10), ("‘Alekoko (Menehune Fishpond)", -159.3722, 21.9499, 10),
        ("Hanalei Valley Lookout", -159.4705, 22.2115, 10), ("Kīlauea Lighthouse", -159.4018, 22.2315, 10),
        ("Russian Fort Elizabeth", -159.6635, 21.9525, 10),
        ("Kē‘ē Beach", -159.5833, 22.2205, 6), ("Hanakāpī‘ai Beach", -159.5985, 22.2085, 10), ("Kalalau Beach", -159.6567, 22.174, 10),
        ("Lumaha‘i Beach", -159.527, 22.2155, 10), ("‘Anini Beach", -159.4466, 22.2238, 10), ("Po‘ipū Beach", -159.4555, 21.8735, 6),
        ("Kalapakī Beach", -159.3505, 21.9605, 10), ("Polihale Beach", -159.757, 22.085, 6), ("Barking Sands Beach", -159.7836, 22.061, 10),
        ("Tunnels Beach (Makua)", -159.5602, 22.2248, 10), ("Kauapea Beach (Secret Beach)", -159.4147, 22.2236, 10),
        ("Keālia Beach", -159.3049, 22.0979, 10), ("Lydgate Beach", -159.3355, 22.0405, 10), ("Māhā‘ulepū Beach", -159.4175, 21.8905, 10),
        ("Keoneloa Beach (Shipwreck)", -159.4375, 21.8745, 10), ("Salt Pond Beach", -159.6075, 21.9005, 10),
        ("Kekaha Beach", -159.725, 21.971, 10),
    ],
    "range": [
        ("Ko‘olau Range", -157.876, 21.45, 3), ("Wai‘anae Range", -158.096, 21.45, 3), ("West Maui Mountains", -156.61, 20.87, 3),
        ("Makaleha Mountains", -159.42, 22.115, 8),
    ],
    "country": [
        ("Kona", -155.90, 19.55, 2.2), ("Ka‘ū", -155.55, 19.14, 2.2), ("Puna", -154.98, 19.45, 2.2), ("Hāmākua", -155.40, 20.03, 2.5),
        ("North Kohala", -155.80, 20.20, 3), ("South Kohala", -155.78, 19.96, 4), ("Humu‘ula Saddle", -155.47, 19.69, 3),
        ("Hawai‘i Volcanoes National Park", -155.22, 19.33, 5), ("Pōhakuloa", -155.62, 19.73, 6), ("Parker Ranch", -155.58, 19.97, 6),
        ("Kapāpala", -155.43, 19.28, 8), ("Kahuku (Ka‘ū)", -155.69, 19.07, 8),
        ("Upcountry Maui", -156.31, 20.81, 4), ("Kahikinui", -156.28, 20.63, 5), ("Central Maui", -156.46, 20.84, 4),
        ("Hāna Coast", -156.07, 20.79, 4), ("Pālāwai Basin", -156.91, 20.79, 8), ("Kaluako‘i", -157.24, 21.17, 6),
        ("Ho‘olehua Plain", -157.10, 21.17, 6),
        ("North Shore", -158.07, 21.625, 3), ("Windward Coast", -157.87, 21.53, 4), ("Wai‘anae Coast", -158.17, 21.455, 4),
        ("Leilehua Plateau", -158.03, 21.47, 6), ("‘Ewa Plain", -158.04, 21.33, 6),
        ("Nā Pali Coast", -159.62, 22.18, 3), ("Alaka‘i Swamp", -159.58, 22.14, 5), ("Mānā Plain", -159.76, 22.02, 6),
    ],
    "desert": [
        ("Ka‘ū Desert", -155.36, 19.34, 4),
    ],
    "cape": [
        ("Ka Lae (South Point)", -155.681, 18.9115, 3), ("Cape Kumukahi", -154.811, 19.516, 3), ("‘Upolu Point", -155.862, 20.268, 3),
        ("Keāhole Point", -156.0612, 19.7278, 5), ("Leleiwi Point", -155.0035, 19.7358, 8),
        ("Laupāhoehoe Point", -155.2405, 19.9935, 8), ("Kauhola Point", -155.771, 20.2455, 8),
        ("Ka‘uiki Head", -155.9815, 20.755, 10),
        ("Nākālele Point", -156.59, 21.029, 5), ("Ke‘anae Peninsula", -156.146, 20.864, 6), ("Pa‘uwela Point", -156.322, 20.946, 8),
        ("Cape Kīna‘u", -156.434, 20.603, 8), ("McGregor Point", -156.521, 20.777, 10), ("Kealaikahiki Point", -156.6978, 20.5332, 6),
        ("Palaoa Point", -156.9652, 20.7338, 8), ("‘Īlio Point", -157.253, 21.223, 5), ("Lā‘au Point", -157.306, 21.101, 5),
        ("Cape Hālawa", -156.712, 21.158, 5), ("Kalaupapa Peninsula", -156.970, 21.207, 5),
        ("Ka‘ena Point", -158.280, 21.575, 3), ("Kahuku Point", -157.982, 21.711, 5), ("Makapu‘u Point", -157.650, 21.310, 4),
        ("Koko Head", -157.704, 21.262, 6), ("Barbers Point", -158.106, 21.297, 5), ("Mōkapu Point", -157.723, 21.459, 6),
        ("Lā‘ie Point", -157.917, 21.649, 10), ("Kūpikipiki‘ō (Black Point)", -157.796, 21.2575, 10), ("Kualoa Point", -157.8345, 21.511, 10),
        ("Kīlauea Point", -159.402, 22.231, 5), ("Makahū‘ena Point", -159.443, 21.868, 8), ("Mānā Point", -159.787, 22.03, 6),
        ("Ninini Point", -159.336, 21.955, 10), ("Kawaihoa Point", -160.207, 21.785, 6),
    ],
    "island": [
        ("Hawai‘i", -155.50, 19.62, 1), ("Maui", -156.33, 20.80, 1), ("O‘ahu", -157.97, 21.47, 1), ("Kaua‘i", -159.53, 22.06, 1),
        ("Moloka‘i", -157.02, 21.13, 1), ("Lāna‘i", -156.93, 20.83, 1), ("Ni‘ihau", -160.15, 21.90, 1), ("Kaho‘olawe", -156.61, 20.55, 1),
        ("Ka‘ula", -160.54, 21.655, 3), ("Lehua", -160.098, 22.02, 5), ("Molokini", -156.496, 20.633, 6),
        ("Mokuho‘oniki", -156.704, 21.131, 8), ("Mokoli‘i", -157.8297, 21.5093, 10), ("Mānana Island", -157.658, 21.329, 10),
        ("Nā Mokulua", -157.699, 21.391, 10), ("Ford Island", -157.960, 21.364, 10), ("Moku o Lo‘e", -157.787, 21.434, 12),
        ("Moku Manu", -157.7205, 21.4695, 12), ("Sand Island", -157.886, 21.303, 12),
    ],
    "sea": [
        ("Pacific Ocean", -158.3, 19.8, 1),
        ("‘Alenuihāhā Channel", -156.0, 20.42, 1.6), ("Kaiwi Channel", -157.45, 21.22, 1.6), ("Kaua‘i Channel", -158.9, 21.75, 1.6),
        ("Kaulakahi Channel", -159.92, 21.97, 2.5), ("Pailolo Channel", -156.74, 21.06, 2.5), ("‘Au‘au Channel", -156.75, 20.86, 2.5),
        ("Kalohi Channel", -157.0, 20.99, 2.5), ("Kealaikahiki Channel", -156.78, 20.63, 2.5), ("‘Alalākeiki Channel", -156.49, 20.59, 2.5),
        ("Hilo Bay", -155.07, 19.745, 5), ("Kealakekua Bay", -155.932, 19.477, 6), ("Kawaihae Bay", -155.86, 20.02, 8),
        ("Kīholo Bay", -155.925, 19.86, 10), ("Keauhou Bay", -155.9635, 19.5615, 10), ("Hōnaunau Bay", -155.913, 19.424, 10),
        ("Honokōhau Harbor", -156.0265, 19.6695, 10),
        ("Mā‘alaea Bay", -156.485, 20.77, 5), ("Kahului Bay", -156.48, 20.91, 8), ("Honolua Bay", -156.64, 21.016, 10),
        ("Hāna Bay", -155.982, 20.757, 10), ("La Pérouse Bay", -156.42, 20.597, 10), ("Mānele Bay", -156.887, 20.7405, 10),
        ("Kaumālapa‘u Harbor", -156.993, 20.786, 10),
        ("Pearl Harbor", -157.943, 21.368, 3), ("Kāne‘ohe Bay", -157.80, 21.46, 5), ("Māmala Bay", -157.93, 21.26, 5),
        ("Maunalua Bay", -157.74, 21.265, 8), ("Kailua Bay", -157.72, 21.415, 8), ("Waimānalo Bay", -157.68, 21.35, 8),
        ("Hanauma Bay", -157.694, 21.2695, 6), ("Waimea Bay", -158.066, 21.6425, 6), ("Kahana Bay", -157.872, 21.562, 10),
        ("Pōka‘ī Bay", -158.195, 21.442, 10), ("Honolulu Harbor", -157.872, 21.308, 10), ("Ke‘ehi Lagoon", -157.897, 21.322, 10),
        ("Kuapā Pond", -157.711, 21.2855, 10), ("Kaunakakai Harbor", -157.031, 21.08, 10),
        ("Hanalei Bay", -159.51, 22.215, 5), ("Nāwiliwili Bay", -159.35, 21.952, 8), ("Hanapēpē Bay", -159.593, 21.897, 10),
        ("Kalihiwai Bay", -159.4255, 22.2265, 10), ("Wailua Bay", -159.332, 22.047, 10),
    ],
}

# Places too small for either list, and the peaks, landmarks, districts, points, islands and waters, put in
# from general knowledge and then checked (see the top of the file): name, longitude, latitude (and for a
# peak, metres: the commonly given height).
BY_HAND = {
    "town": [
        # Hawai‘i
        ("Pāhoa", -154.945, 19.494), ("Kalapana", -154.975, 19.360), ("Glenwood", -155.153, 19.488), ("Nā‘ālehu", -155.587, 19.066),
        ("Wai‘ōhinu", -155.617, 19.070), ("Miloli‘i", -155.905, 19.186), ("Ho‘okena", -155.893, 19.379), ("Hōnaunau", -155.872, 19.428),
        ("Nāpo‘opo‘o", -155.9185, 19.4708), ("Puakō", -155.848, 19.9673), ("Kawaihae", -155.829, 20.039), ("Pa‘auilo", -155.370, 20.040),
        ("Kukuihaele", -155.569, 20.119), ("‘O‘ōkala", -155.286, 20.017), ("Hakalau", -155.128, 19.898), ("Honomū", -155.117, 19.871),
        ("Keaukaha", -155.040, 19.729), ("Niuli‘i", -155.7447, 20.2247), ("Pu‘uanahulu", -155.84, 19.82),
        # Maui
        ("Kapalua", -156.666, 21.002), ("Olowalu", -156.622, 20.811), ("Mā‘alaea", -156.509, 20.793), ("Mākena", -156.442, 20.654),
        ("‘Ulupalakua", -156.398, 20.651), ("Kaupō", -156.127, 20.636), ("Kīpahulu", -156.068, 20.653), ("Nāhiku", -156.098, 20.823),
        ("Kahakuloa", -156.555, 21.003), ("Pu‘unēnē", -156.451, 20.866),
        # Moloka‘i
        ("Maunaloa", -157.214, 21.131), ("Kalaupapa", -156.983, 21.190), ("Kamalō", -156.876, 21.051), ("Puko‘o", -156.797, 21.073),
        ("‘Ualapu‘e", -156.8325, 21.0612),
        # O‘ahu
        ("Waiāhole", -157.848, 21.483), ("Kunia", -158.063, 21.463),
        # Kaua‘i and Ni‘ihau
        ("Hanalei", -159.500, 22.204), ("Wainiha", -159.542, 22.213), ("Hā‘ena", -159.5645, 22.2205), ("Kaumakani", -159.622, 21.917),
        ("Pākalā Village", -159.649, 21.936),
        ("Keālia", -159.305, 22.100), ("Pu‘uwai", -160.203, 21.898),
    ],
    "peak": [
        ("Mauna Kea", -155.4694, 19.8228, 4207), ("Mauna Loa", -155.6061, 19.4742, 4169), ("Haleakalā", -156.2505, 20.7081, 3055),
        ("Hualālai", -155.8646, 19.689, 2521), ("Pu‘u Kukui", -156.5862, 20.8907, 1764), ("Kohala", -155.7173, 20.0861, 1670),
        ("Kawaikini", -159.4973, 22.0584, 1598), ("Wai‘ale‘ale", -159.498, 22.0708, 1569), ("Kamakou", -156.8685, 21.1068, 1512),
        ("Oloku‘i", -156.8499, 21.1327, 1404), ("‘Eke", -156.5746, 20.9183, 1370), ("Kīlauea", -155.2868, 19.4214, 1247),
        ("Ka‘ala", -158.1425, 21.5079, 1227), ("Pu‘u Wa‘awa‘a", -155.8344, 19.7694, 1208), ("Lāna‘ihale", -156.8733, 20.8124, 1026),
        ("Kōnāhuanui", -157.7882, 21.358, 960), ("Hā‘upu", -159.4018, 21.9254, 700), ("Olomana", -157.7508, 21.3612, 501),
        ("Pu‘u Moa‘ulanui", -156.5653, 20.5593, 452), ("Pu‘u Nānā", -157.1665, 21.1378, 421), ("Pānī‘au", -160.0833, 21.9387, 381),
        ("Nounou", -159.3545, 22.0613, 378), ("Koko Crater", -157.6863, 21.2851, 368),
        ("Pu‘u ‘Ōhi‘a (Tantalus)", -157.815, 21.3327, 614), ("Kāhili", -159.4935, 21.9776, 941),
    ],
    **{kind: [row[:3] for row in rows] for kind, rows in _PLACED.items()},
}
# The level each hand-placed name shows at (the name is from the continents, where it is only for the oceans).
BIG_WATERS = {row[0]: float(row[3]) for rows in _PLACED.values() for row in rows}

# How the hand names stood up to the check (check_names_on_land.py, against WorldCover 2021 and the terrain
# tiles): 349 were put up; 289 were where their kind of thing can be at the first try; 57 were not and were
# moved, most by a few hundred metres on to the shore or the land (the beaches to the nearest bare ground by
# the sea); 4 were dropped because nothing right was near where they were thought to be (Kehena Beach, Kūmimi
# Beach, Hāwea Point, and the Mauna Loa lava flow of 1859, whose place was grass). All 25 peaks stand on the
# summit the tiles have near them, each within 20 m of the height given here. That leaves 345. The check says a
# name is somewhere it can be, not that it is the right such place: the names are still from general knowledge.
