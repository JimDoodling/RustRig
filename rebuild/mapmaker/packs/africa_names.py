"""The Africa pack's names: the hand lists the names step (names.py) is told. Natural Earth has the cities, big
rivers, lakes, seas and the highest peaks; GeoNames (cities.json) has the towns. Here are put in the oases and
desert towns, the peaks Natural Earth leaves out, deserts, ranges, country, capes, islands and sights a driver
would look for. Oases, towns, peaks, deserts and ranges are from Muse's list of 2026-12-10 as the critics checked
it (two rounds); the rest are from general knowledge, good to a few kilometres. Checked against the heights and
the land cover by check_names_on_land.py.

Spelling: the English or French spelling a driver's map and the road signs use (Tamanrasset, Ouagadougou,
Kilimanjaro), with the local one where no other is known. Western Sahara is named as a territory without
taking a side."""

CAPITALS = {"Admin-0 capital"}
NAMES_LEFT_OUT = {"AFRICA", "Gees Gwardafuy"}  # Natural Earth's names in the box that are not this map's to show (Guardafui is put in by hand)
TOWNS_LEFT_OUT = set()
CREEKS = set()
RENAMED = {  # Natural Earth's spellings, as a driver knows them
    "Volcan Karisimbi": "Karisimbi", "Mont Cameroun": "Mount Cameroon", "Gebel Katherna": "Mount Catherine", "Ras Dejen": "Ras Dashen",
    "Mount Kilimanjaro": "Kilimanjaro", "Loma Mansa": "Bintumani", "Jabal al Uwaynt": "Jebel Uweinat", "Ra’s Banäs": "Ras Banas",
    "Ponta São Sebastio": "Ponta São Sebastião", "Tahat": "Mount Tahat", "Jebel Toubkal": "Toubkal",
}
OTHER_KIND = {"Qattara Depression": "country", "Er Richat Depression": "landmark"}
BIG_WATERS = {"Atlantic Ocean": 1.0, "Indian Ocean": 1.0, "Mediterranean Sea": 1.0, "Red Sea": 1.3}

# name, longitude, latitude (and for a peak, metres)
BY_HAND = {
    "town": [  # oases and desert and bush towns on the overland routes (the first from Muse's checked list)
        ("Siwa", 25.519, 29.205), ("Ghadames", 9.500, 30.133), ("Timbuktu", -3.009, 16.776), ("Agadez", 7.991, 16.972),
        ("Tamanrasset", 5.526, 22.789), ("Bilma", 12.919, 18.687), ("Kufra", 23.283, 24.183), ("Mut", 28.979, 25.492),
        ("Kharga", 30.540, 25.449), ("In Salah", 2.483, 27.195), ("Djenné", -4.555, 13.906), ("Chinguetti", -12.362, 20.463),
        ("Ouadane", -11.617, 20.917), ("Faya-Largeau", 19.104, 17.926), ("Bawiti", 28.862, 28.351), ("Oualata", -7.025, 17.300),
        ("Djanet", 9.484, 24.554), ("Arlit", 7.386, 18.739), ("Iferouane", 8.425, 19.072), ("Merzouga", -4.013, 31.099),
        ("Zagora", -5.838, 30.332), ("M'Hamid", -5.722, 29.825), ("Tindouf", -8.147, 27.674), ("Bordj Badji Mokhtar", 0.947, 21.329),
        ("Kidal", 1.408, 18.442), ("Abéché", 20.832, 13.829), ("Bardaï", 16.996, 21.356), ("Ounianga Kébir", 20.497, 19.063),
        ("Dongola", 30.476, 19.181), ("Wadi Halfa", 31.344, 21.802), ("Abu Simbel", 31.611, 22.346), ("Marsabit", 37.990, 2.334),
        ("Loiyangalani", 36.716, 2.763), ("Moyale", 39.058, 3.524), ("Lodwar", 35.597, 3.119), ("Isiolo", 37.582, 0.354),
        ("Kasane", 25.153, -17.798), ("Maun", 23.416, -19.983), ("Ghanzi", 21.786, -21.698), ("Sesriem", 15.799, -24.488),
        ("Solitaire", 15.995, -23.892), ("Twyfelfontein", 14.373, -20.590), ("Opuwo", 13.840, -18.061), ("Purros", 12.947, -18.740),
        ("Lüderitz", 15.160, -26.648), ("Sani Pass", 29.369, -29.586), ("Mpika", 31.445, -11.836), ("Mbala", 31.379, -8.845),
        ("Kigoma", 29.627, -4.877), ("Kisangani", 25.191, 0.516), ("Buta", 24.727, 2.792), ("Bumba", 22.462, 2.191),
        ("Ouesso", 16.054, 1.614), ("Bangassou", 22.818, 4.741), ("Mbandaka", 18.256, 0.048), ("Ilebo", 20.583, -4.317),
        ("Kananga", 22.418, -5.896), ("Tshikapa", 20.799, -6.416), ("Tete", 33.589, -16.156), ("Lichinga", 35.243, -13.313),
        ("Morondava", 44.284, -20.284), ("Tuléar", 43.669, -23.350), ("Maroantsetra", 49.741, -15.437), ("Gondar", 37.467, 12.600),
        ("Lalibela", 39.048, 12.033), ("Debark", 37.900, 13.156), ("Hamer", 36.646, 4.909), ("Turmi", 36.497, 4.968),
    ],
    "peak": [  # peaks Natural Earth leaves out, from Muse's checked list
        ("Mount Speke", 29.8925, 0.398, 4890), ("Mount Baker", 29.893, 0.361, 4844), ("Mount Emin", 29.900, 0.428, 4798),
        ("Mount Gessi", 29.918, 0.422, 4715), ("Mount Meru", 36.750, -3.244, 4566), ("Tullu Demtu", 39.819, 6.827, 4377),
        ("Ighil Mgoun", -6.444, 31.508, 4068), ("Nyiragongo", 29.254, -1.518, 3470), ("Mount Nimba", -8.406, 7.623, 1752),
        ("Ol Doinyo Lengai", 35.914, -2.764, 2962), ("Mount Mulanje", 35.594, -15.950, 3002), ("Jebel Marra", 24.270, 13.170, 3042),
    ],
    "landmark": [
        ("Sossusvlei", 15.290, -24.730), ("Fish River Canyon", 17.600, -27.600), ("Victoria Falls", 25.857, -17.925), ("Ngorongoro Crater", 35.588, -3.175),
        ("Okavango Delta", 22.900, -19.300), ("Makgadikgadi Pans", 25.700, -20.700), ("Etosha Pan", 16.300, -18.800), ("Lake Natron", 36.000, -2.400),
        ("Erta Ale", 40.670, 13.600), ("Dallol", 40.300, 14.240), ("Ennedi arches", 22.300, 16.900), ("Lakes of Ounianga", 20.500, 19.050),
        ("Valley of the Kings", 32.601, 25.740), ("Pyramids of Giza", 31.134, 29.979), ("White Desert", 27.970, 27.270), ("Ahaggar", 5.700, 23.300),
        ("Bandiagara Escarpment", -3.500, 14.300), ("Serengeti", 34.800, -2.300), ("Masai Mara", 35.100, -1.500), ("Kruger", 31.600, -24.000),
        ("Skeleton Coast", 12.700, -19.300), ("Kalahari Pans", 23.400, -21.000), ("Avenue of the Baobabs", 44.418, -20.251), ("Tsingy de Bemaraha", 44.800, -18.700),
        ("Sudd", 30.500, 7.500), ("Inner Niger Delta", -4.300, 15.000), ("Kaokoland", 13.300, -18.300), ("Danakil Depression", 40.500, 13.800),
    ],
    "desert": [  # from Muse's checked list, the Sahara put in its middle
        ("Sahara", 10.0, 23.5), ("Namib", 15.276, -24.752), ("Kalahari", 22.0, -23.0), ("Nubian Desert", 33.0, 20.5), ("Danakil Desert", 40.3, 13.6),
        ("Chalbi Desert", 37.350, 3.171), ("Ténéré", 10.917, 17.583), ("Eastern Desert", 32.600, 27.300), ("Nyiri Desert", 37.261, -2.397),
        ("Ogaden", 44.30, 7.28), ("Libyan Desert", 25.0, 24.0), ("Karoo", 22.0, -32.3), ("Tanezrouft", 0.5, 23.5),
    ],
    "range": [  # from Muse's checked list, set over the middle of each range rather than its highest peak
        ("Atlas Mountains", -5.5, 32.0), ("Hoggar Mountains", 5.6, 23.6), ("Tibesti", 18.0, 21.0), ("Aïr Mountains", 8.6, 18.4),
        ("Ennedi Plateau", 22.0, 17.2), ("Tassili n'Ajjer", 9.0, 25.5), ("Adrar des Ifoghas", 1.750, 19.6), ("Rwenzori", 29.95, 0.6),
        ("Drakensberg", 29.4, -29.0), ("Simien Mountains", 38.1, 13.25), ("Bale Mountains", 39.8, 7.0), ("Virunga Mountains", 29.4, -1.4),
        ("Mitumba Mountains", 28.691, -2.249), ("Tsaratanana Massif", 49.0, -14.0), ("Ankaratra", 47.2, -19.4), ("Loma Mountains", -11.1, 9.3),
        ("Ethiopian Highlands", 38.5, 10.0), ("Cederberg", 19.1, -32.3), ("Eastern Arc Mountains", 37.5, -6.5), ("Aberdare Range", 36.7, -0.4),
    ],
    "country": [
        ("Sahel", 2.0, 14.5), ("Maghreb", 2.0, 34.0), ("Congo Basin", 21.0, -1.0), ("Great Rift Valley", 36.2, 0.5), ("Serengeti Plains", 35.0, -2.8),
        ("Highveld", 28.0, -26.5), ("Bushveld", 28.5, -24.5), ("Miombo", 30.0, -11.0), ("Fynbos", 19.5, -33.8), ("Horn of Africa", 46.0, 8.5),
        ("Barotseland", 23.0, -15.5), ("Ogooué", 11.5, -0.8), ("Ituri", 28.5, 1.5), ("Damaraland", 14.5, -20.5),
    ],
    "cape": [
        ("Cape Guardafui", 51.27, 11.83), ("Ras Hafun", 51.39, 10.44),
    ],
    "island": [
        ("Madagascar", 46.5, -19.5), ("Zanzibar", 39.35, -6.15), ("Pemba", 39.75, -5.15), ("Bioko", 8.75, 3.5), ("São Tomé", 6.6, 0.25),
        ("Canary Islands", -15.6, 28.3), ("Comoros", 43.6, -11.9), ("Mafia", 39.7, -7.85), ("Lamu", 40.9, -2.27), ("Djerba", 10.9, 33.8),
        ("Bazaruto", 35.5, -21.7), ("Nosy Be", 48.27, -13.33), ("Île Sainte-Marie", 49.88, -17.0), ("Bijagós Islands", -16.0, 11.2),
    ],
    "sea": [
        ("Atlantic Ocean", -12.0, -10.0), ("Indian Ocean", 50.0, -25.0), ("Mozambique Channel", 41.0, -18.0), ("Gulf of Guinea", 3.0, 2.0),
        ("Somali Sea", 50.0, 3.0),
    ],
}
