"""The Middle East and Central Asia pack's names: the hand lists the names step (names.py) is told. Natural Earth
has the cities, big rivers, lakes, seas, ranges and the highest peaks; GeoNames (cities.json) has the towns of
the countries the pack names (see COUNTRIES). Here are put in the oases and Silk Road towns, the passes, the peaks
Natural Earth leaves out, deserts, ranges, country, capes, islands, seas and sights a driver would look for. Peaks,
passes, hub towns, beaches, dune fields and wild places are from Muse's lists of 2026-12-08 and 2026-12-10 as the
critics checked them (two rounds); the rest are from general knowledge, good to a few kilometres. Checked against
the heights and the land cover by check_names_on_land.py.

Spelling: the English spelling a driver's map and the road signs use (Bukhara, Kashgar, Isfahan, Dasht-e Kavir),
with the local one where no English one is settled (Doğubayazıt, Kaçkar Dağı). India, Nepal, the Horn, Ukraine
and the Balkans are other packs' country and are named lightly, by hand. Disputed places (Kashmir, Aksai Chin,
the Caucasus, Crimea, Cyprus, the Levant) are named as places, without taking a side: the map names no
countries, and the Gulf is named as the Gulf."""

CAPITALS = {"Admin-0 capital"}
NAMES_LEFT_OUT = {  # Natural Earth's names in the box that are not this map's to show, or that the hand lists put better
    "EUROPE", "INDIA", "Lenina", "Dzyarzhynskaya", "Bălănești",  # a continent, a subcontinent and three hillocks
    "Persian Gulf",  # named by hand as the Gulf, without taking a side between the Persian and the Arabian
    "Obasta Tsukai",  # a name no map a driver carries uses; the Sulaiman Range is named
    # peaks whose Natural Earth spelling is not a driver's (names.py's peaks() takes no notice of RENAMED): put in by hand
    "Gebel Katherna", "Ras Dejen", "Kongkoerh", "Pik Imeni Ismail Samani", "Pik Pobeda", "Gora Elbrus", "Kanchenjunga", "Kailash", "Har Meron",
    "Gora Shkhara", "Gora Tebulosmta", "Bazar Dyuzi", "Aragats Lerr", "Kackar Dagi", "Erciyes Dagi", "Demirkazik", "Kizlar Sivrisi", "Qurnat as Sawdā",
    "Jabal ash Shaykh", "Sabalon Kuh", "Kuh-e Taftan", "Gora Manas", "Pik Talghar", "Gora Tastau", "Gora Yamantau", "Gora Arlan", "Tavan Bogd Uul",
    "Bogda Feng", "Muztag Feng", "Olympus", "Uludağ Tepe", "Kuh-e Dinar", "Jabal Sawdā", "Jabal an-Nabi Shu’aib", "Pik Karakol", "Liushi Shan",
    "Batura Mustagh I",
}
TOWNS_LEFT_OUT = {"Jerusalem", "Ramallah", "shokhaibٍ"}  # Natural Earth makes Jerusalem a capital, which takes a side: it is put in by
# hand as a town, and Ramallah with it (so that Natural Earth's Ramallah, 16 km off, does not keep Jerusalem's name hidden until the map is zoomed close)
TOWNS_FIRST = (  # towns shown first after Natural Earth's, best known first: the hand list's Jerusalem, and the oases and pass
    # towns of the overland routes, which GeoNames' crowd of villages would otherwise push in until the map is zoomed close
    "Jerusalem", "Ramallah", "Khiva", "Kashgar", "Leh", "Khorog", "Murghab", "Tashkurgan", "Sost", "Karimabad", "Gilgit", "Skardu", "Chitral", "Keriya",
    "Niya", "Cherchen", "Shiquanhe", "Naryn", "Sary-Tash", "Moynaq", "Kunya-Urgench", "Darvaza", "Siwa", "Bawiti", "Saint Catherine", "Wadi Musa",
    "AlUla", "Tayma", "Shaybah", "Sharurah", "Shibam", "Nizwa", "Shahdad", "Tabas", "Garmeh", "Doğubayazıt", "Stepantsminda", "Mestia",
)
CREEKS = set()
RENAMED = {
    # towns and cities: Natural Earth's and GeoNames' spellings, as a driver's map has them
    "Ürümqi": "Urumqi", "Makkah": "Mecca", "Rostov": "Rostov-on-Don", "Shache": "Yarkand", "Icel": "Mersin", "Ismaïlia": "Ismailia",
    "Bur Said": "Port Said", "Ṭarābulus": "Tripoli", "Sialkote": "Sialkot", "Kuqa": "Kucha", "Damanhûr": "Damanhur", "Bandar-e-Abbas": "Bandar Abbas",
    "Qaraghandy": "Karaganda", "Qurghonteppa": "Bokhtar", "Ganca": "Ganja", "Qyzylorda": "Kyzylorda", "Dumyat": "Damietta", "Sumqayt": "Sumqayit",
    "Al Khalil": "Hebron", "Az Aubayr": "Az Zubayr", "Oostanay": "Kostanay", "Kondoz": "Kunduz", "Jalal Abad": "Jalal-Abad", "Türkmenabat": "Turkmenabat",
    "Starsy Oskol": "Stary Oskol", "Sabzewar": "Sabzevar", "Denow": "Denov", "Daşoguz": "Dashoguz", "Urgentch": "Urgench", "Khiwa": "Khiva",
    "Mangyshlak": "Aktau", "Lemosos": "Limassol", "Uroteppa": "Istaravshan", "Corum": "Çorum", "Aqtobe": "Aktobe", "Qoqon": "Kokand",
    "Fargona": "Fergana", "Sheikhu Pura": "Sheikhupura", "Nur-Sultan": "Astana", "Al Ayn": "Al Ain", "Suhar": "Sohar",
    "Novokuybishevsk": "Novokuybyshevsk", "Leninsk Kuznetsky": "Leninsk-Kuznetsky", "Volzhskiy": "Volzhsky", "Oktyabrskiy": "Oktyabrsky", "Rudniy": "Rudny",
    "Az Zarqa": "Zarqa", "At Taif": "Taif", "Hail": "Ha'il", "Matruh": "Marsa Matruh", "Yanbu al Bahr": "Yanbu", "Quiemo": "Cherchen", "Xigaze": "Shigatse",
    "Khorugh": "Khorog", "Qaghiliq": "Kargilik", "Mugala": "Keriya", "Ishqoshim": "Ishkashim", "Rŭshon": "Rushan", "At Bashy": "At-Bashy",
    "Muynoq": "Moynaq", "Koneurgench": "Kunya-Urgench", "Al-`Ula": "AlUla", "Tayma'": "Tayma", "Dawmat al Jandal": "Dumat al-Jandal", "Bahla'": "Bahla",
    "Hayma'": "Haima", "Thamarit": "Thumrait", "Nuwaybi'a": "Nuweiba", "Gar": "Shiquanhe",
    "Baykonur": "Baikonur", "Murghob": "Murghab", "Balqash": "Balkhash", "Taldyqorghan": "Taldykorgan", "Qarqaraly": "Karkaraly",
    # deserts, ranges and country (after names.py has spelt them out)
    "Taklimakan Desert": "Taklamakan Desert", "Garagum Desert": "Karakum Desert", "Qizilqum Desert": "Kyzylkum Desert", "Rigestan": "Registan Desert",
    "Kavir Desert": "Dasht-e Kavir", "Lut Desert": "Dasht-e Lut", "An Nafud Desert": "Nafud", "Rub' Al Khali": "Rub' al Khali", "Betpaqdala Desert": "Betpak-Dala",
    "Margo Desert": "Dasht-e Margo", "Kopet Dag Mts .": "Kopet Dag", "Elburz Mountains": "Alborz", "Caucasus Mountains": "Greater Caucasus",
    "Karakoram Range": "Karakoram", "Central Bruhui Range": "Central Brahui Range", "Arvalli Range": "Aravalli Range", "Tuwayq Mountains": "Tuwaiq Mountains",
    "Jilf al Kabir Plateau": "Gilf Kebir", "Chota Nägpur Plateau": "Chota Nagpur Plateau", "Stavropol' Plateau": "Stavropol Plateau", "Tihāmah": "Tihama",
    "Baluchistan": "Balochistan", "Abakanskiy Range": "Abakan Range", "Alataw Mountains": "Dzungarian Alatau", "Tarbagatay Range": "Tarbagatai Range",
    "Kazakh Upland": "Kazakh Uplands", "Hadhramaut": "Hadhramaut Mountains", "Hasa Plain": "Al-Hasa",
    # capes and seas
    "Ra's Banäs": "Ras Banas", "Ra's Fartak": "Ras Fartak", "Ra's Kasr": "Ras Kasar", "Ra's al Had": "Ras al Hadd", "Gulf of Khambhät": "Gulf of Khambhat",
    "Garabogaz Bay": "Garabogazköl",
    # lakes and reservoirs (names.py's lakes() takes no notice of NAMES_LEFT_OUT, only of this)
    "Bosten Hu": "Bosten Lake", "Ebinur Hu": "Ebinur Lake", "Sarygamysh Köli": "Sarygamysh Lake", "Tengiz Köli": "Lake Tengiz", "Qusmuryn Köli": "Lake Kushmurun",
    "Aydar Ko‘l": "Aydar Lake", "Lake Tuz": "Tuz Gölü", "Syvash": "Sivash", "Ataturk Barajt": "Atatürk Reservoir", "Keban Baraji": "Keban Reservoir",
    "Buhayrat al-Assad": "Lake Assad", "Buhayrat ath Tharthar": "Lake Tharthar", "Shardara Bgeni": "Shardara Reservoir", "Toktogul Suu Saktagychy": "Toktogul Reservoir",
    "Obanbori Qayroqum": "Kayrakkum Reservoir", "Saksak Dagi": "Karakaya Reservoir", "Kapchagay Reservoir": "Kapshagay Reservoir", "Hinakud Dam": "Hirakud Reservoir",
    "Ozero Kulundinskoye": "Lake Kulunda", "Ozero Teletskoye": "Lake Teletskoye", "Aqqikkol Hu": "Aqqikkol Lake", "Alesayqin Ha": "Aksai Chin Lake",
    "Khashm el Girba Dam": "Khashm el Girba Reservoir", "Siletitengiz Kli": "Lake Siletiteniz", "Qarasor Kli": "Lake Karasor",
    "Qyzylqaq Kli": "Lake Kyzylkak", "Žalauly Kli": "Lake Zhalauly", "Shreksor Kli": "Lake Shreksor", "Qiyakty Kli": "Lake Kiyakty", "Kerey Kli": "Lake Kerey",
    "Qozhakl": "Lake Kozhakol", "Saryqopa Kli": "Lake Sarykopa", "Shaghalalytengiz Kli": "Lake Shagalalyteniz", "Zharman Kli": "Lake Zharman",
    "Iken Aqsuat Kli": "Lake Ulken Aksuat", "Koybaghar Kli": "Lake Koibagar", "Imantau Kli": "Lake Imantau", "Qalybek Kli": "Lake Kalybek",
    "Kishi Qaraoy Kli": "Lake Kishi Karaoy", "Qypshaq Kli": "Lake Kypshak", "Ozero Chërnoye": "Lake Chyornoye", "Ozero Beloye": "Lake Beloye",
    "Ozero Bol'shoye Topol'noye": "Lake Bolshoye Topolnoye", "Ozero Kuchukskoye": "Lake Kuchuk", "Ozero Maraldy": "Lake Maraldy", "Ozero Gorkoye": "Lake Gorkoye",
    "Ozero Tandovo": "Lake Tandovo", "Ozero Teke": "Lake Teke", "Ozero Sartlan": "Lake Sartlan", "Ozero Shalkar": "Lake Shalkar", "Ayakkum Hu": "Ayakkum Lake",
    "Tarbela Dam": "Tarbela Reservoir", "Nagarjuna Sagar Dam": "Nagarjuna Sagar", "Gandhi Sagar Dam": "Gandhi Sagar", "Kiev Reservoir": "Kyiv Reservoir",
    "Dahlak Arch.": "Dahlak Archipelago", "Zarafshon": "Zeravshan River",
    # rivers (a name here is used as it stands: no "River" is put after it)
    "Dicle": "Tigris", "Firat": "Euphrates", "Al Furat": "Euphrates", "Ertis": "Irtysh River", "Ertix": "Irtysh River", "Dnepre": "Dnieper River",
    "Dnipro": "Dnieper River", "Ile": "Ili River", "Esil": "Ishim River", "Ghäghara": "Ghaghara River", "Godävari": "Godavari River",
    "Mahäna Nadï": "Mahanadi River", "Tom’": "Tom River", "El Bahr el Azraq": "Blue Nile", "Sefīd": "Sefid Rud", "Shatt al-Arab": "Shatt al-Arab",
    "Hindiyah Channel": "Hindiyah Channel", "Shatt al Hillah": "Shatt al-Hillah", "Rosetta Branch": "Rosetta Branch", "Damietta Branch": "Damietta Branch",
    "Bratul Chillia": "Chilia Branch", "Bratul Sfântu Gheorghe": "St George Branch", "Bratul Sulina": "Sulina Branch", "Yurungkax": "Yurungkash River",
    "Harirud": "Hari Rud", "Amu Darya": "Amu Darya", "Syr Darya": "Syr Darya", "Konqi": "Kongque River", "Qezel Owzan": "Qezel Owzan",
    "Tigris": "Tigris", "Euphrates": "Euphrates", "Nile": "Nile", "Ganges": "Ganges", "Gharraf Canal": "Gharraf Canal", "Talkeh": "Talkheh Rud",
}


class _Spelt(dict):
    """RENAMED, which also spells a town the way a driver's map does when GeoNames gives it with the marks of a
    scholarly transliteration of Arabic, Persian or Pashto (Ḩājjīābād, Raḩmatābād, Ţal‘at): as Hajjiabad,
    Rahmatabad, Tal'at. The marks a Turkic or Russian name is written with (ş, ı, ğ, ö, ’) are kept: a name is
    spelt plain only if it has one of the scholar's marks, which those alphabets do not use. Only `get` does
    this, which is how names.py looks up towns, regions and lakes; rivers are looked up by key alone."""

    MARKS = set("āīūēōĀĪŪĒŌḩḨḑḐţŢẕẔḏḎṯṮṉṟṬṭḤḥṢṣḌḍẒẓ‘ʿʾ`\u0327\u0331")

    def get(self, name, default=None):
        if name in self:
            return self[name]
        if any(mark in self.MARKS for mark in name):
            import unicodedata
            plain = "".join(c for c in unicodedata.normalize("NFKD", name.replace("‘", "'").replace("’", "'").replace("`", "'")) if not unicodedata.combining(c))
            return plain.replace("ı", "i")
        return default


RENAMED = _Spelt(RENAMED)
OTHER_KIND = {"Punjab": "country", "Arabian Peninsula": "country", "Qattara Depression": "country", "Turpan Depression": "country", "Khyber Pass": "landmark",
              "Crimea": "country", "Levant Coast": "country", "Malabar Coast": "country", "Absheron Peninsula": "country", "Musandam Peninsula": "country", "Kathiawar Peninsula": "country"}
BIG_WATERS = {"The Gulf": 1.0}

# name, longitude, latitude (and for a peak, metres)
BY_HAND = {
    "town": [  # oases, Silk Road and overland towns, border and pass towns (the first from Muse's checked lists)
        # the Silk Road, Turkestan and the Pamir
        ("Kashgar", 75.9938, 39.4681), ("Bukhara", 64.4231, 39.7667), ("Samarkand", 66.9758, 39.6547), ("Khiva", 60.3636, 41.3783),
        ("Turpan", 89.1895, 42.9512), ("Urumqi", 87.6125, 43.8225), ("Almaty", 76.950, 43.233), ("Osh", 72.800, 40.530), ("Khorog", 71.5557, 37.4920),
        ("Tashkurgan", 75.2272, 37.7724), ("Yarkand", 77.27, 38.42), ("Hotan", 79.92, 37.11), ("Kargilik", 77.41, 37.88), ("Keriya", 81.66, 36.86),
        ("Niya", 82.69, 37.07), ("Cherchen", 85.53, 38.14), ("Charkhlik", 88.17, 39.02), ("Kucha", 82.96, 41.72), ("Aksu", 80.26, 41.17),
        ("Korla", 86.15, 41.76), ("Tazhong", 83.6503, 38.9890), ("Shiquanhe", 80.1000, 32.4997),
        ("Murghab", 73.97, 38.17), ("Sary-Tash", 73.25, 39.73), ("Ishkashim", 71.61, 36.73), ("Langar", 72.65, 37.04),
        ("Qalai Khumb", 70.77, 38.46), ("Rushan", 71.55, 37.95), ("Naryn", 76.0, 41.43), ("Karakol", 78.39, 42.49), ("Kochkor", 75.75, 42.21),
        ("At-Bashy", 75.80, 41.17), ("Kazarman", 74.04, 41.40), ("Arslanbob", 72.94, 41.33), ("Moynaq", 59.02, 43.77), ("Nukus", 59.60, 42.46),
        ("Kunya-Urgench", 59.15, 42.32), ("Turkmenabat", 63.58, 39.08), ("Mary", 61.83, 37.60), ("Serhetabat", 62.33, 35.28), ("Sarakhs", 61.16, 36.54),
        ("Beyneu", 55.20, 45.32), ("Kuryk", 51.67, 43.17), ("Aralsk", 61.67, 46.80), ("Turkistan", 68.25, 43.30), ("Baikonur", 63.31, 45.62),
        # Iran and Afghanistan
        ("Shahdad", 57.70, 30.42), ("Tabas", 56.92, 33.60), ("Khur", 55.08, 33.78), ("Garmeh", 54.9180, 33.6516), ("Bam", 58.36, 29.11),
        ("Yazd", 54.37, 31.90), ("Kashan", 51.44, 33.98), ("Zahedan", 60.86, 29.50), ("Zabol", 61.49, 31.03), ("Mirjaveh", 61.45, 29.02),
        ("Herat", 62.20, 34.35), ("Bamyan", 67.83, 34.82), ("Faizabad", 70.58, 37.12), ("Mazar-i-Sharif", 67.11, 36.71), ("Kandahar", 65.71, 31.61),
        # Pakistan, the Karakoram and the Himalaya
        ("Gilgit", 74.31, 35.92), ("Karimabad", 74.66, 36.32), ("Passu", 74.88, 36.48), ("Sost", 74.81, 36.69), ("Skardu", 75.63, 35.30), ("Chitral", 71.79, 35.85),
        ("Chilas", 74.10, 35.42), ("Besham", 72.88, 34.93), ("Taftan", 61.60, 28.96), ("Dalbandin", 64.40, 28.89), ("Nokkundi", 62.75, 28.82),
        ("Leh", 77.585, 34.164), ("Kargil", 76.13, 34.55), ("Srinagar", 74.80, 34.08), ("Manali", 77.19, 32.24), ("Shimla", 77.17, 31.10),
        ("Jammu", 74.86, 32.73), ("Amritsar", 74.87, 31.63), ("Murthal", 77.07, 29.03), ("Dehradun", 78.03, 30.32),
        ("Kathmandu", 85.32, 27.71), ("Pokhara", 83.9889, 28.2083), ("Thimphu", 89.6361, 27.4722), ("Darjeeling", 88.26, 27.04), ("Gangtok", 88.61, 27.33),
        # India and the Bay of Bengal, lightly (another pack's country)
        ("New Delhi", 77.2089, 28.6139), ("Mumbai", 72.88, 19.08), ("Kolkata", 88.36, 22.57), ("Chennai", 80.2701, 13.0800), ("Bengaluru", 77.59, 12.97),
        ("Hyderabad", 78.47, 17.39), ("Ahmedabad", 72.58, 23.03), ("Jaipur", 75.79, 26.91), ("Lucknow", 80.95, 26.85), ("Patna", 85.14, 25.60),
        ("Varanasi", 82.97, 25.32), ("Agra", 78.01, 27.18), ("Chandigarh", 76.78, 30.73), ("Jaisalmer", 70.91, 26.92), ("Jodhpur", 73.02, 26.24),
        ("Bikaner", 73.31, 28.02), ("Bhuj", 69.67, 23.25), ("Nagpur", 79.09, 21.15), ("Bhopal", 77.41, 23.26), ("Pune", 73.86, 18.52),
        ("Panaji", 73.83, 15.49), ("Visakhapatnam", 83.2185, 17.6868), ("Bhubaneswar", 85.82, 20.30), ("Indore", 75.86, 22.72), ("Udaipur", 73.71, 24.58),
        # Arabia
        ("Liwa", 53.78, 23.13), ("Shaybah", 54.00, 22.51), ("Sharurah", 47.12, 17.47), ("Shibam", 48.627, 15.927), ("Tarim", 49.00, 16.05),
        ("AlUla", 37.92, 26.62), ("Tayma", 38.55, 27.63), ("Dumat al-Jandal", 39.87, 29.81), ("Jubbah", 40.93, 28.02), ("Nizwa", 57.53, 22.93),
        ("Bahla", 57.30, 22.97), ("Ibri", 56.52, 23.23), ("Bidiyah", 58.79, 22.45), ("Duqm", 57.7003, 19.6673), ("Haima", 56.28, 19.96),
        ("Thumrait", 54.02, 17.67), ("Wadi Musa", 35.48, 30.32), ("Azraq", 36.82, 31.83), ("Rutba", 40.28, 33.04),
        # Egypt, Sinai, Sudan and the Horn
        ("Siwa", 25.519, 29.205), ("Bawiti", 28.862, 28.351), ("Farafra", 27.97, 27.06), ("Mut", 28.979, 25.492), ("Kharga", 30.540, 25.449),
        ("Abu Simbel", 31.611, 22.346), ("Saint Catherine", 33.95, 28.56), ("Dahab", 34.51, 28.50), ("Nuweiba", 34.66, 29.03),
        ("Wadi Halfa", 31.344, 21.802), ("Dongola", 30.476, 19.181), ("Khartoum", 32.53, 15.59), ("Port Sudan", 37.22, 19.62), ("Kassala", 36.40, 15.45),
        ("Asmara", 38.93, 15.33), ("Massawa", 39.45, 15.61), ("Aksum", 38.72, 14.13), ("Mekele", 39.47, 13.50), ("Gondar", 37.467, 12.600), ("Lalibela", 39.048, 12.033),
        # the Caucasus and the edge of Europe, lightly
        ("Stepantsminda", 44.64, 42.66), ("Mestia", 42.73, 43.05), ("Ushguli", 43.0167, 42.9167), ("Doğubayazıt", 44.08, 39.55), ("Göreme", 34.83, 38.64),
        ("Jerusalem", 35.212, 31.760), ("Ramallah", 35.202, 31.902), ("Kyiv", 30.52, 50.45), ("Odesa", 30.73, 46.48), ("Kharkiv", 36.23, 49.99), ("Dnipro", 35.04, 48.46), ("Minsk", 27.56, 53.90),
        ("Bucharest", 26.10, 44.43), ("Chișinău", 28.86, 47.01), ("Varna", 27.91, 43.21), ("Vilnius", 25.28, 54.69),
    ],
    "peak": [  # peaks Natural Earth leaves out, from Muse's checked list (heights as the critics left them) and general knowledge
        ("Lenin Peak", 72.8775, 39.3425, 7134), ("Khan Tengri", 80.1750, 42.2108, 7010), ("Muztagh Ata", 75.1167, 38.2833, 7509),
        ("Rakaposhi", 74.489, 36.1425, 7788), ("Gasherbrum I", 76.6964, 35.7244, 8080), ("Broad Peak", 76.5653, 35.8136, 8051),
        ("Gasherbrum II", 76.6533, 35.7583, 8035), ("Lhotse", 86.9333, 27.9617, 8516), ("Makalu", 87.0889, 27.8897, 8485),
        ("Cho Oyu", 86.6608, 28.0942, 8188), ("Manaslu", 84.5619, 28.5494, 8163), ("Annapurna I", 83.8203, 28.5961, 8091),
        ("Shishapangma", 85.7797, 28.3522, 8027), ("Kamet", 79.5917, 30.92, 7756), ("Kazbek", 44.5183, 42.6997, 5054),
        ("Mount Sinai", 33.9754, 28.5392, 2285), ("Alam Kuh", 50.9608, 36.3633, 4850), ("Süphan Dağı", 42.82, 38.93, 4058),
        ("Hasan Dağı", 34.17, 38.13, 3268), ("Jebel Hafeet", 55.775, 24.06, 1249), ("Ushba", 42.68, 43.13, 4710),
        # Natural Earth's own, under the names a driver's map uses (its points and heights)
        ("Mount Catherine", 33.95, 28.51, 2629), ("Ras Dashen", 38.37, 13.24, 4533), ("Kongur Tagh", 75.3133, 38.5942, 7649),
        ("Ismoil Somoni Peak", 72.0161, 38.9433, 7495), ("Jengish Chokusu", 80.125, 42.0375, 7439), ("Mount Elbrus", 42.4392, 43.355, 5642),
        ("Kangchenjunga", 88.1467, 27.7025, 8586), ("Mount Kailash", 81.3125, 31.0667, 6638), ("Mount Meron", 35.41, 33.00, 1208),
        ("Shkhara", 43.10, 43.00, 5200), ("Tebulosmta", 45.3106, 42.5753, 4493), ("Bazardüzü", 47.86, 41.21, 4466), ("Mount Aragats", 44.20, 40.53, 4090),
        ("Kaçkar Dağı", 41.1628, 40.8347, 3937), ("Mount Erciyes", 35.45, 38.53, 3917), ("Demirkazık", 35.1678, 37.8278, 3756),
        ("Qurnat as Sawda'", 36.117, 34.300, 3088), ("Mount Hermon", 35.86, 33.41, 2814), ("Mount Sabalan", 47.8347, 38.2658, 4811), ("Taftan", 61.133, 28.600, 3941),
        ("Talgar Peak", 77.33, 43.11, 4979), ("Yamantau", 58.12, 54.24, 1638),
        ("Mount Arlan", 54.54, 39.67, 1880), ("Khüiten Peak", 87.819, 49.146, 4374), ("Bogda Peak", 88.333, 43.800, 5445), ("Ulugh Muztagh", 87.3833, 36.4167, 6973),
        ("Mount Olympus", 32.8636, 34.9364, 1952), ("Uludağ", 29.2214, 40.0703, 2543), ("Dena", 51.44, 30.95, 4409), ("Jabal Sawda", 42.36, 18.26, 3000),
        ("Jabal an-Nabi Shu'ayb", 43.97, 15.28, 3666), ("Karakol Peak", 78.46, 42.16, 5216), ("Kunlun Goddess", 80.93, 35.32, 7167), ("Batura Sar", 74.5242, 36.5103, 7795),
    ],
    "landmark": [
        # passes and crossings (from Muse's checked crossings list)
        ("Khunjerab Pass", 75.4283, 36.85), ("Torugart Pass", 75.4167, 40.5833), ("Irkeshtam Pass", 73.91, 39.68), ("Kulma Pass", 74.8014, 38.1494),
        ("Kyzyl-Art Pass", 73.3225, 39.3843), ("Ak-Baital Pass", 73.5976, 38.5608), ("Khardung La", 77.6042, 34.2783), ("Zoji La", 75.4719, 34.2789),
        ("Atal Tunnel", 77.15, 32.4), ("Nathu La", 88.831, 27.3868), ("Torkham", 71.1031, 34.1217), ("Khyber Pass", 71.21, 34.08), ("Chaman-Spin Boldak", 66.4447, 30.9222),
        ("Wagah-Attari", 74.5731, 31.6047), ("Salang Pass", 69.06, 35.32), ("Darial Gorge", 44.63, 42.74), ("Jvari Pass", 44.72, 42.51),
        ("Taglang La", 77.77, 33.51), ("Baralacha La", 77.42, 32.76),
        # sights
        ("Petra", 35.4444, 30.3286), ("Wadi Rum", 35.42, 29.58), ("Masada", 35.354, 31.3156), ("Saint Catherine's Monastery", 33.976, 28.5559),
        ("Pyramids of Giza", 31.134, 29.979), ("Valley of the Kings", 32.601, 25.740), ("White Desert", 27.970, 27.270), ("Hegra", 37.953, 26.791),
        ("Palmyra", 38.27, 34.55), ("Persepolis", 52.8916, 29.9353), ("Arg-e Bam", 58.37, 29.12), ("Kaluts", 57.9, 30.5), ("Rig-e Yalan", 59.2, 30.0),
        ("Darvaza Crater", 58.4397, 40.2525), ("Merv", 61.84, 37.66), ("Moynaq ship graveyard", 59.03, 43.79), ("Baikonur Cosmodrome", 63.305, 45.965),
        ("Charyn Canyon", 79.08, 43.35), ("Song-Kul", 75.0, 41.95), ("Lake Karakul", 73.43, 39.02), ("Lake Sarez", 72.7, 38.25), ("Tash Rabat", 75.29, 40.82),
        ("Otrar", 68.30, 42.85), ("Fairy Meadows", 74.58, 35.39), ("Cappadocia", 34.83, 38.65), ("Pamukkale", 29.12, 37.92), ("Ephesus", 27.341, 37.939),
        ("Troy", 26.239, 39.957), ("Ani", 43.5725, 40.5075), ("Sumela Monastery", 39.6586, 40.6903), ("Nemrut Dağı", 38.775, 37.981),
        ("Göbekli Tepe", 38.9225, 37.2231), ("Vardzia", 43.284, 41.381), ("Tatev Monastery", 46.25, 39.38), ("Gobustan", 49.375, 40.10), ("Barsa-Kelmes", 59.95, 45.65),
        ("Ubar", 53.65, 18.25), ("Moreeb Dune", 53.7862, 22.9797), ("Abu Simbel temples", 31.6258, 22.3372), ("Dragon blood trees of Firmihin", 54.02, 12.48),
        ("Detwah Lagoon", 53.52, 12.65), ("Sam Sand Dunes", 70.50694, 26.82972), ("Dzungarian Gate", 82.5, 45.2),
        # beaches (from Muse's checked beach list)
        ("Clifton Beach", 67.0468, 24.7841), ("Al Mughsail Beach", 53.79885, 16.8832), ("Ras al Jinz Beach", 59.8385, 22.4238), ("Saadiyat Beach", 54.4314, 24.5458),
        ("Khor Fakkan Beach", 56.3627, 25.3445), ("Fuwairit Beach", 51.366963, 26.039893), ("Mandvi Beach", 69.3585, 22.8221),
        ("Baga-Candolim Beach", 73.7512, 15.5581), ("Ganpatipule Beach", 73.2664, 17.1447), ("Puri Golden Beach", 85.8313, 19.7965),
        ("Digha Beach", 87.5093, 21.6275), ("Ramakrishna Beach", 83.323628, 17.71423), ("Marina Beach", 80.28368, 13.05418),
    ],
    "desert": [  # from Muse's checked lists and general knowledge, set over the middle of the sand or the gravel
        ("Ad Dahna", 47.3, 25.2), ("Ramlat al Sab'atayn", 46.3, 15.7), ("Jafurah", 49.8, 24.6), ("Aral Karakum", 63.0, 46.7), ("Muyunkum", 71.9, 43.9),
        ("Saryesik-Atyrau", 76.5, 45.3), ("Ryn Sands", 48.3, 47.4), ("Gurbantünggüt Desert", 87.3, 45.4), ("Kharan Desert", 65.0, 28.15),
        ("Cholistan", 72.0, 28.5), ("Thal Desert", 71.6, 31.4), ("Aralkum", 59.8, 45.0), ("Sinai Desert", 33.9, 29.9),
    ],
    "range": [  # set over the middle of each range
        ("Altai Mountains", 87.5, 50.0), ("Southern Urals", 58.5, 53.5), ("Alay Range", 72.0, 39.7), ("Fergana Range", 73.8, 41.3), ("Kyrgyz Range", 74.0, 42.6),
        ("Trans-Ili Alatau", 77.0, 43.0), ("Turkestan Range", 69.0, 39.5), ("Spin Ghar", 70.2, 34.1), ("Anti-Lebanon Mountains", 36.2, 33.7),
        ("Talysh Mountains", 48.4, 38.7), ("Mugodzhar Hills", 58.5, 48.5), ("Kuznetsk Alatau", 88.0, 54.5), ("Altyn-Tagh", 88.5, 38.5), ("Koh-i-Baba", 67.5, 34.7),
        ("Zeravshan Range", 68.5, 39.3), ("Dhofar Mountains", 54.0, 17.2), ("Sarawat Mountains", 42.0, 20.0), ("Bogda Shan", 88.6, 43.6),
    ],
    "country": [
        ("Najd", 44.5, 25.0), ("Dhofar", 54.6, 17.6), ("Khorasan", 59.0, 35.5), ("Sistan", 61.6, 30.9), ("Wakhan Corridor", 72.4999, 36.9999), ("Ladakh", 77.5, 34.2),
        ("Aksai Chin", 79.5, 35.2), ("Baltistan", 75.6, 35.3), ("Hunza Valley", 74.65, 36.32), ("Semirechye", 78.5, 44.5), ("Hungry Steppe", 68.5, 40.5),
        ("Sinai Peninsula", 33.8, 29.5), ("Armenian Highlands", 43.5, 39.5), ("Iranian Plateau", 56.0, 32.5), ("Changtang", 82.0, 34.0), ("Dzungaria", 86.0, 45.5),
        ("Hejaz", 39.5, 23.5), ("Kashmir", 75.0, 34.3), ("Pamir Plateau", 74.0, 38.0), ("Liwa Oasis", 53.6, 23.05),
    ],
    "cape": [
        ("Ras Muhammad", 34.25, 27.73), ("Ras Tanura", 50.1610, 26.6471), ("Ras Madrakah", 57.82, 18.99), ("Cape Monze", 66.66, 24.84), ("Ras Musandam", 56.3727, 26.3778),
    ],
    "island": [
        ("Masirah", 58.78, 20.45), ("Qeshm", 55.9, 26.8), ("Kish", 53.98, 26.53), ("Hormuz", 56.46, 27.06), ("Kharg", 50.32, 29.25), ("Failaka", 48.33, 29.43),
        ("Abd al Kuri", 52.2, 12.18), ("Farasan Islands", 41.9, 16.75), ("Kamaran", 42.6, 15.35), ("Perim", 43.42, 12.66), ("Tiran", 34.5024, 27.9457),
        ("Ogurja Ada", 53.0595, 38.8497), ("Bahrain", 50.55, 26.05), ("Diu", 70.98, 20.71), ("Bubiyan", 48.2, 29.8),
    ],
    "sea": [
        ("The Gulf", 51.5, 27.2), ("Strait of Hormuz", 56.4, 26.55), ("Kerch Strait", 36.55, 45.3), ("Laccadive Sea", 73.5, 12.5),
    ],
}
