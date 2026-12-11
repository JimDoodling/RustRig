"""The South Asia pack's names: the hand lists the names step (names.py) is told. Natural Earth has the cities, big
rivers, lakes, seas, ranges and the highest peaks; GeoNames (cities.json) has the towns of the countries the pack
names (see COUNTRIES: India, Pakistan, Bangladesh, Sri Lanka, Nepal, Bhutan and the Maldives). Here are put in
the big towns of Afghanistan, Iran's south-east, Tibet, Myanmar and Aceh, which are other packs' country; the pass
and trek towns GeoNames leaves out; the passes, peaks, ranges, country, capes, islands, seas, beaches and sights a
driver would look for. Peaks, passes, hub towns, beaches and wild places are from Muse's lists of 2026-12-10 as the
critics checked them (two rounds); the rest are from general knowledge, good to a few kilometres. Checked against
the heights and the land cover by check_names_on_land.py.

Spelling: the English spelling a driver's map and the road signs use (Darjeeling, Keylong, Kanyakumari, Irrawaddy),
with GeoNames' scholarly long vowels (Dārjiling, Rishīkesh) spelt plain. Disputed places (Kashmir, Aksai Chin,
Arunachal, Baltistan) are named as places, without taking a side: the map names no countries."""

CAPITALS = {"Admin-0 capital"}
NAMES_LEFT_OUT = {  # Natural Earth's names in the box that are not this map's to show, or that the hand lists put better
    "INDIA",  # a subcontinent, and a country's name
    "Vale of Kashmir",  # set 130 km south-east of the valley; Kashmir is named by hand
    # peaks whose Natural Earth spelling or point is not a driver's (names.py's peaks() takes no notice of RENAMED): put in by hand
    "Mount Everest",  # Natural Earth's point is 4.5 km west of the summit, too far for the name to find its top
    "Obasta Tsukai", "Anai Mudi", "Kanchenjunga", "Kailash", "Liushi Shan", "Batura Mustagh I", "Kuh-e Taftan", "Muztag Feng",
    "Doda Betta", "Nyainqentanglha Feng", "Gangkar Punsum", "Guru Sikhar",  # Obasta Tsukai's point stands 700 m below its height: left out
}
TOWNS_LEFT_OUT = set()
TOWNS_FIRST = (  # towns shown first after Natural Earth's, best known first: the hand list's big towns of the neighbours,
    # and the pass, trek and desert towns of the overland routes, which GeoNames' crowd of villages would otherwise push in
    # until the map is zoomed close
    "Kabul", "Yangon", "Mandalay", "Lhasa", "Kandahar", "Herat", "Naypyidaw", "Zahedan", "Shigatse", "Banda Aceh",
    "Leh", "Gilgit", "Sost", "Karimabad", "Skardu", "Chitral", "Kargil", "Manali", "Keylong", "Kaza", "Darjeeling", "Tawang",
    "Jaisalmer", "Bhuj", "Murthal", "Namche Bazaar", "Lukla", "Jomsom", "Lo Manthang", "Khorog", "Hotan", "Shiquanhe", "Cox's Bazar",
    "Taftan", "Dalbandin", "Gwadar", "Moreh", "Tamu", "Sittwe", "Chaman", "Torkham", "Diskit", "Padum", "Kanyakumari", "Rameswaram",
    "Port Blair", "Malé",
)
CREEKS = set()
RENAMED = {
    # towns and cities: Natural Earth's and GeoNames' spellings, as a driver's map has them
    "Haora": "Howrah", "Vishakhapatnam": "Visakhapatnam", "Nasik": "Nashik", "Allahabad": "Prayagraj", "Sholapur": "Solapur",
    "Jullundur": "Jalandhar", "Dehra Dun": "Dehradun", "Sialkote": "Sialkot", "Sheikhu Pura": "Sheikhupura", "Simla": "Shimla",
    "Puttalan": "Puttalam", "Raurkela": "Rourkela", "Wangdue Prodrang": "Wangdue Phodrang", "Dandeldhura": "Dadeldhura",
    "Saidu": "Saidu Sharif", "Dārjiling": "Darjeeling", "Tawang Town": "Tawang", "Cox’s Bāzār": "Cox's Bazar", "Mustāng": "Lo Manthang",
    "Kyelang": "Keylong", "Phuntsholing": "Phuentsholing", "Kanniyākumāri": "Kanyakumari", "Male": "Malé", "Kalimpong, Крукети": "Kalimpong",
    "Khā̃dbāri̇̄": "Khandbari", "Khairpur Mir’s": "Khairpur", "Un’goofaaru": "Ungoofaaru", "Kolavallúr": "Kolavallur", "Mawlai-Mawïong": "Mawlai",
    "Nok Kundi": "Nokkundi", "Geylegphug": "Gelephu", "Ābu": "Mount Abu", "Ella Town": "Ella", "Mirissa city": "Mirissa", "Padam": "Padum",
    # ranges, deserts and country (after names.py has spelt them out)
    "Central Bruhui Range": "Central Brahui Range", "Arvalli Range": "Aravalli Range", "Chota Nägpur Plateau": "Chota Nagpur Plateau",
    "Rigestan": "Registan Desert", "Margo Desert": "Dasht-e Margo", "Baluchistan": "Balochistan", "Plateau of Tibet": "Tibetan Plateau",
    "Karakoram Range": "Karakoram", "Central Makran": "Central Makran Range", "Tsangpo Gorge": "Yarlung Tsangpo Gorge",
    # islands, capes and seas
    "Laccadive Islands": "Lakshadweep", "S. Andaman": "South Andaman", "N. Andaman": "North Andaman", "Gulf of Khambhät": "Gulf of Khambhat",
    # lakes and reservoirs (names.py's lakes() takes no notice of NAMES_LEFT_OUT, only of this)
    "Banggong Co": "Pangong Tso", "Alesayqin Ha": "Aksai Chin Lake", "Mapam Yumco": "Lake Manasarovar", "Langa Co": "Rakshastal",
    "Yamzho Yumco": "Yamdrok Tso", "Aqqikkol Hu": "Aqqikkol Lake", "Hoh Xil Hu": "Hoh Xil Lake", "Hoh Sai Hu": "Hoh Sai Lake",
    "Ngoring Hu": "Ngoring Lake", "Gyaring Hu": "Gyaring Lake", "Hinakud Dam": "Hirakud Reservoir", "Tarbela Dam": "Tarbela Reservoir",
    "Nagarjuna Sagar Dam": "Nagarjuna Sagar", "Gandhi Sagar Dam": "Gandhi Sagar", "Tungabhadra": "Tungabhadra Reservoir",
    "Gobind Sagar Reservoir": "Gobind Sagar",
    # rivers (a name here is used as it stands: no "River" is put after it)
    "Ghäghara": "Ghaghara River", "Godävari": "Godavari River", "Mahäna Nadï": "Mahanadi River", "Ayeyarwady": "Irrawaddy River",
    "Irrawaddy Delta": "Irrawaddy River", "Harirud": "Hari Rud", "Yurungkax": "Yurungkash River", "Yarlung": "Yarlung Tsangpo",
    "Dihang": "Siang River", "Luhit": "Lohit River", "Mytinge": "Myitnge River", "Mytitha": "Myittha River", "Sittong": "Sittaung River",
    "Kolidam": "Kollidam River", "Sapt": "Kosi River", "Za": "Za Qu", "Zi": "Zi Qu", "Dam": "Dam Qu", "Za’gya": "Zagya Zangbo",
    "Huang": "Yellow River", "Ganges": "Ganges",
}


class _Spelt(dict):
    """RENAMED, which also spells a town the way a driver's map does when GeoNames gives it with the marks of a
    scholarly transliteration (Rishīkesh, Uttarkāshi, Bāgluṅ): as Rishikesh, Uttarkashi, Baglung. Only `get` does
    this, which is how names.py looks up towns, regions and lakes; rivers are looked up by key alone."""

    MARKS = set("āīūēōĀĪŪĒŌḩḨḑḐţŢẕẔḏḎṯṮṉṟṬṭḤḥṢṣḌḍẒẓṅṄñṃṂ‘ʿʾ`̧̱̄̇̃")

    def get(self, name, default=None):
        if name in self:
            return self[name]
        if any(mark in self.MARKS for mark in name):
            import re
            import unicodedata
            name = re.sub("ṅ(?=[gGkK])", "n", name).replace("ṅ", "ng")  # Nepali's velar n: Bāgluṅ is Baglung, Malaṅgawā Malangawa
            plain = "".join(c for c in unicodedata.normalize("NFKD", name.replace("‘", "'").replace("’", "'").replace("`", "'")) if not unicodedata.combining(c))
            return plain.replace("ı", "i")
        return default


RENAMED = _Spelt(RENAMED)
OTHER_KIND = {"Punjab": "country", "Kathiawar Peninsula": "country", "Malabar Coast": "country", "Coromandel Coast": "country"}
BIG_WATERS = {}

# name, longitude, latitude (and for a peak, metres)
BY_HAND = {
    "town": [  # the neighbours' big towns, and the pass, trek and border towns GeoNames leaves out
        # Afghanistan
        ("Kabul", 69.1783, 34.5253), ("Kandahar", 65.71, 31.61), ("Herat", 62.20, 34.35), ("Jalalabad", 70.45, 34.43), ("Ghazni", 68.42, 33.55),
        ("Lashkar Gah", 64.36, 31.59), ("Zaranj", 61.88, 30.96), ("Farah", 62.12, 32.37), ("Bamyan", 67.83, 34.82), ("Mazar-i-Sharif", 67.11, 36.71),
        ("Kunduz", 68.86, 36.73), ("Faizabad", 70.58, 37.12), ("Taloqan", 69.53, 36.74), ("Pul-e Khumri", 68.71, 35.94), ("Charikar", 69.17, 35.01),
        ("Gardez", 69.22, 33.60), ("Khost", 69.92, 33.34), ("Asadabad", 71.15, 34.87), ("Chaghcharan", 65.25, 34.52), ("Qalat", 66.90, 32.10),
        ("Tarinkot", 65.87, 32.63), ("Spin Boldak", 66.40, 31.01), ("Delaram", 63.42, 32.17), ("Shindand", 62.13, 33.30), ("Maymana", 64.77, 35.92),
        ("Sheberghan", 65.75, 36.67), ("Islam Qala", 61.07, 34.66), ("Torkham", 71.09, 34.11),
        # Iran, Turkmenistan and Tajikistan
        ("Zahedan", 60.86, 29.50), ("Zabol", 61.49, 31.03), ("Chabahar", 60.64, 25.29), ("Iranshahr", 60.69, 27.20), ("Khash", 61.21, 28.22),
        ("Saravan", 62.33, 27.37), ("Mirjaveh", 61.45, 29.02), ("Nikshahr", 60.21, 26.23), ("Taybad", 60.79, 34.74), ("Torbat-e Jam", 60.62, 35.24),
        ("Serhetabat", 62.33, 35.28), ("Khorog", 71.5557, 37.4920), ("Ishkashim", 71.61, 36.73), ("Langar", 72.65, 37.04),
        # Tibet, the Tarim's edge and the Qaidam
        ("Lhasa", 91.1175, 29.6539), ("Shigatse", 88.88, 29.27), ("Gyantse", 89.60, 28.91), ("Tsetang", 91.77, 29.24), ("Nyingchi", 94.36, 29.65),
        ("Shiquanhe", 80.10, 32.50), ("Purang", 81.18, 30.29), ("Darchen", 81.31, 30.97), ("Saga", 85.23, 29.33), ("Tingri", 87.13, 28.66),
        ("Lhatse", 87.63, 29.08), ("Nyalam", 85.98, 28.16), ("Zhangmu", 85.98, 27.99), ("Kyirong", 85.33, 28.39), ("Yadong", 88.90, 27.48),
        ("Nagqu", 92.05, 31.48), ("Chamdo", 97.17, 31.14), ("Gerze", 84.06, 32.30), ("Rutog", 79.72, 33.38), ("Tholing", 79.80, 31.48),
        ("Coqen", 85.15, 31.02), ("Shuanghu", 88.83, 33.19), ("Amdo", 91.68, 32.26), ("Bomi", 95.77, 29.86), ("Medog", 95.33, 29.33),
        ("Zayu", 97.47, 28.66), ("Mainling", 94.12, 29.22), ("Golmud", 94.90, 36.40), ("Hotan", 79.92, 37.11), ("Keriya", 81.66, 36.86),
        ("Niya", 82.69, 37.07), ("Qira", 80.80, 37.02),
        # Myanmar
        ("Yangon", 96.1561, 16.8053), ("Mandalay", 96.0844, 21.9831), ("Naypyidaw", 96.1150, 19.7475), ("Bago", 96.48, 17.33), ("Mawlamyine", 97.63, 16.49),
        ("Pathein", 94.73, 16.78), ("Sittwe", 92.90, 20.15), ("Monywa", 95.13, 22.11), ("Magway", 94.93, 20.15), ("Pakokku", 95.09, 21.33),
        ("Nyaung-U", 94.92, 21.19), ("Myitkyina", 97.39, 25.38), ("Bhamo", 97.24, 24.27), ("Kalay", 94.03, 23.19), ("Tamu", 94.31, 24.22),
        ("Taunggyi", 97.04, 20.78), ("Pyay", 95.22, 18.82), ("Hpa-an", 97.63, 16.89), ("Lashio", 97.75, 22.93), ("Meiktila", 95.86, 20.88),
        ("Thandwe", 94.37, 18.46), ("Mrauk U", 93.19, 20.59), ("Hakha", 93.61, 22.64), ("Falam", 93.68, 22.91), ("Kyaukphyu", 93.55, 19.43),
        ("Shwebo", 95.70, 22.57), ("Sagaing", 95.98, 21.88), ("Hinthada", 95.46, 17.65), ("Taungoo", 96.43, 18.94), ("Pyin Oo Lwin", 96.47, 22.03),
        ("Mogok", 96.51, 22.92), ("Hsipaw", 97.30, 22.62), ("Putao", 97.40, 27.33), ("Homalin", 94.91, 24.87), ("Kalewa", 94.30, 23.20),
        ("Thaton", 97.37, 16.92),
        # Aceh
        ("Banda Aceh", 95.32, 5.55), ("Sabang", 95.32, 5.89), ("Lhokseumawe", 97.14, 5.18), ("Meulaboh", 96.13, 4.14), ("Sigli", 95.96, 5.38),
        ("Bireuen", 96.70, 5.20), ("Takengon", 96.85, 4.62), ("Calang", 95.58, 4.63), ("Langsa", 97.97, 4.47),
        # the Karakoram, the Hindu Kush and Baluchistan
        ("Sost", 74.81, 36.69), ("Passu", 74.88, 36.48), ("Besham", 72.88, 34.93), ("Naran", 73.65, 34.91), ("Balakot", 73.35, 34.55),
        ("Kalam", 72.58, 35.47), ("Astore", 74.86, 35.37),
        # the Indian Himalaya, Ladakh and the north-east
        ("Kaza", 78.07, 32.23), ("Reckong Peo", 78.27, 31.54), ("Sarchu", 77.59, 32.91), ("Diskit", 77.55, 34.55),
        ("Turtuk", 76.83, 34.85), ("Hanle", 78.97, 32.78), ("Nyoma", 78.64, 33.18), ("Drass", 75.75, 34.43), ("Sonamarg", 75.30, 34.30),
        ("Badrinath", 79.49, 30.74), ("Kedarnath", 79.07, 30.73), ("Gangotri", 78.94, 30.99), ("Dirang", 92.24, 27.36), ("Cherrapunji", 91.73, 25.27),
        ("Murthal", 77.07, 29.03),
        # Nepal and Bhutan
        ("Lukla", 86.73, 27.69), ("Jomsom", 83.72, 28.78), ("Muktinath", 83.87, 28.82),
        # the plains and the coasts
        ("Somnath", 70.40, 20.89), ("Kuakata", 90.12, 21.82),
    ],
    "peak": [  # peaks Natural Earth leaves out, from Muse's checked list (heights as the critics left them) and general knowledge
        ("Mount Everest", 86.9253, 27.9883, 8849), ("Lhotse", 86.9333, 27.9617, 8516), ("Makalu", 87.0889, 27.8897, 8485), ("Cho Oyu", 86.6608, 28.0942, 8188),
        ("Manaslu", 84.5619, 28.5494, 8163), ("Annapurna I", 83.8203, 28.5961, 8091), ("Gasherbrum I", 76.6964, 35.7244, 8080),
        ("Broad Peak", 76.5653, 35.8136, 8051), ("Gasherbrum II", 76.6533, 35.7583, 8035), ("Shishapangma", 85.7797, 28.3522, 8027),
        ("Kamet", 79.5917, 30.92, 7756), ("Rakaposhi", 74.489, 36.1425, 7788), ("Machapuchare", 83.9494, 28.4947, 6993), ("Ama Dablam", 86.8611, 27.8617, 6812),
        ("Masherbrum", 76.3033, 35.6411, 7821), ("Haramosh", 74.8994, 35.8394, 7409), ("Distaghil Sar", 75.1883, 36.3256, 7885), ("Ultar Sar", 74.6853, 36.3972, 7388),
        ("Saltoro Kangri", 76.8483, 35.3992, 7742), ("Stok Kangri", 77.4931, 33.9845, 6153), ("Trisul", 79.7764, 30.3122, 7120), ("Chomolhari", 89.2667, 27.8333, 7326),
        ("Kula Kangri", 90.6156, 28.2264, 7538), ("Gauri Shankar", 86.335, 27.953, 7134), ("Langtang Lirung", 85.5167, 28.2564, 7234), ("Jannu", 88.0436, 27.6813, 7711),
        ("Adam's Peak", 80.4994, 6.8096, 2243), ("Saddle Peak", 93.0167, 13.15, 732), ("Haramukh", 74.90, 34.40, 5142),
        # Natural Earth's own, under the names a driver's map uses (its points and heights)
        ("Kangchenjunga", 88.1467, 27.7025, 8586), ("Mount Kailash", 81.3125, 31.0667, 6638), ("Anamudi", 77.067, 10.17, 2695), ("Kunlun Goddess", 80.93, 35.32, 7167),
        ("Batura Sar", 74.5242, 36.5103, 7795), ("Taftan", 61.133, 28.600, 3941), ("Ulugh Muztagh", 87.3833, 36.4167, 6973), ("Doddabetta", 76.73, 11.40, 2637),
        ("Nyenchen Tanglha", 90.589, 30.39, 7162), ("Gangkhar Puensum", 90.46, 28.05, 7570), ("Guru Shikhar", 72.778, 24.657, 1722),
    ],
    "landmark": [
        # passes and crossings (from Muse's checked crossings list, and general knowledge)
        ("Khunjerab Pass", 75.4283, 36.85), ("Khardung La", 77.6042, 34.2783), ("Zoji La", 75.4719, 34.2789), ("Atal Tunnel", 77.15, 32.4),
        ("Nathu La", 88.831, 27.3868), ("Khyber Pass", 71.21, 34.08), ("Chaman-Spin Boldak", 66.4447, 30.9222), ("Wagah-Attari", 74.5731, 31.6047),
        ("Moreh-Tamu", 94.3031, 24.2477), ("Taglang La", 77.77, 33.51), ("Baralacha La", 77.42, 32.76), ("Rohtang Pass", 77.2477, 32.3716),
        ("Kunzum La", 77.6378, 32.3967), ("Shipki La", 78.75, 31.82), ("Lipulekh Pass", 80.98, 30.23), ("Sela Pass", 92.10, 27.50),
        ("Babusar Pass", 74.0306, 35.1450), ("Lowari Pass", 71.80, 35.35), ("Shandur Pass", 72.55, 36.07), ("Chang La", 77.93, 34.04),
        ("Bolan Pass", 67.62, 29.82), ("Benapole-Petrapole", 88.90, 23.04), ("Nimati Ghat ferry", 94.21, 26.83),
        # sights and wild places (the Karakoram, the Western Ghats and the Sundarbans from Muse's wild places)
        ("Taj Mahal", 78.0421, 27.1751), ("Golden Temple", 74.8765, 31.62), ("Fairy Meadows", 74.58, 35.39), ("Silent Valley", 76.467, 11.133),
        ("Kaziranga", 93.36, 26.67), ("Everest Base Camp", 86.8528, 28.0043), ("Annapurna Base Camp", 83.878, 28.53), ("Rongbuk Monastery", 86.8278, 28.1975),
        ("Sam Sand Dunes", 70.50694, 26.82972), ("White Rann", 69.67, 23.85), ("Mohenjo-daro", 68.1386, 27.3294), ("Bagan", 94.86, 21.17),
        ("Sigiriya Rock", 80.7597, 7.957), ("Ajanta Caves", 75.70, 20.55), ("Ellora Caves", 75.18, 20.03), ("Khajuraho", 79.92, 24.85),
        ("Konark Sun Temple", 86.0945, 19.8876), ("Ranthambore", 76.50, 26.02), ("Gir Forest", 70.80, 21.13), ("Jim Corbett", 78.77, 29.53),
        ("Chitwan", 84.33, 27.50), ("Yala", 81.40, 6.37), ("Horton Plains", 80.80, 6.80), ("Valley of Flowers", 79.60, 30.73),
        ("Potala Palace", 91.1172, 29.6578), ("Key Monastery", 78.0117, 32.2978), ("Lamayuru", 76.77, 34.28), ("Passu Cones", 74.89, 36.47),
        ("Hingol", 65.50, 25.55), ("Dhanushkodi", 79.413, 9.17975), ("Katpana Desert", 75.56, 35.30), ("Hunder dunes", 77.48, 34.58),
        # beaches (from Muse's checked beach list, and a few from general knowledge)
        ("Clifton Beach", 67.0468, 24.7841), ("Kund Malir Beach", 65.4854, 25.3823), ("Mandvi Beach", 69.35825, 22.82228), ("Baga-Candolim Beach", 73.7512, 15.5581),
        ("Ganpatipule Beach", 73.2664, 17.1447), ("Om Beach", 74.32, 14.52), ("Kovalam Lighthouse Beach", 76.9783, 8.38612), ("Varkala Beach", 76.7023, 8.7366),
        ("Marina Beach", 80.28368, 13.05418), ("Ramakrishna Beach", 83.323628, 17.71423), ("Puri Golden Beach", 85.8313, 19.7965), ("Digha Beach", 87.5093, 21.6275),
        ("Cox's Bazar Beach", 91.9686, 21.4296), ("Kuakata Beach", 90.12258, 21.8138), ("Ngapali Beach", 94.3184, 18.4331), ("Radhanagar Beach", 92.95, 11.985),
        ("Negombo Beach", 79.8409322, 7.2442572), ("Mirissa Beach", 80.45972, 5.94583), ("Arugam Bay Beach", 81.83205, 6.84962),
    ],
    "desert": [  # set over the middle of the sand or the salt
        ("Cholistan", 71.8, 28.5), ("Thal Desert", 71.6, 31.4), ("Kharan Desert", 65.0, 28.15), ("Nara Desert", 69.45, 26.55),
        ("Great Rann of Kutch", 70.75, 24.15), ("Little Rann of Kutch", 71.25, 23.35),
    ],
    "range": [  # set over the middle of each range
        ("Pir Panjal", 74.6, 33.6), ("Zanskar Range", 77.0, 33.4), ("Ladakh Range", 77.8, 34.25), ("Dhauladhar", 76.5, 32.3), ("Mahabharat Range", 84.5, 27.75),
        ("Nilgiri Hills", 76.75, 11.45), ("Cardamom Hills", 77.2, 9.7), ("Palni Hills", 77.5, 10.3), ("Garo Hills", 90.4, 25.5), ("Jaintia Hills", 92.3, 25.4),
        ("Patkai", 95.8, 27.0), ("Mishmi Hills", 96.0, 28.3), ("Lushai Hills", 92.9, 23.3), ("Toba Kakar Range", 67.8, 30.9), ("Spin Ghar", 70.2, 34.1),
        ("Hindu Raj", 73.0, 36.2), ("Nyenchen Tanglha Mountains", 92.5, 30.6), ("Transhimalaya", 83.0, 30.9), ("Bago Yoma", 95.9, 18.8),
        ("Maikal Hills", 81.2, 22.4), ("Knuckles Range", 80.8, 7.42), ("Makran Coast Range", 64.5, 25.6), ("Chagai Hills", 63.5, 29.3),
        ("Rajmahal Hills", 87.5, 24.8), ("Ajanta Range", 75.8, 20.45),
    ],
    "country": [
        ("Ladakh", 77.5, 34.2), ("Zanskar", 76.9, 33.5), ("Spiti Valley", 78.0, 32.2), ("Lahaul", 77.0, 32.6), ("Kashmir", 74.9, 34.1),
        ("Aksai Chin", 79.5, 35.2), ("Baltistan", 75.6, 35.3), ("Hunza Valley", 74.65, 36.32), ("Nubra Valley", 77.6, 34.7), ("Changtang", 82.0, 34.0),
        ("Deosai Plains", 75.45, 35.0), ("Upper Mustang", 83.9, 29.05), ("Khumbu", 86.75, 27.9), ("Terai", 83.5, 27.6), ("Kutch", 69.8, 23.35),
        ("Konkan", 73.3, 17.5), ("Bundelkhand", 79.3, 25.0), ("Malwa Plateau", 76.0, 23.5), ("Sundarbans", 89.2, 22.1), ("Chittagong Hill Tracts", 92.3, 22.3),
        ("Brahmaputra Valley", 93.0, 26.4), ("Shillong Plateau", 91.5, 25.6), ("Arunachal", 94.0, 28.0), ("Swat Valley", 72.4, 35.1), ("Kaghan Valley", 73.6, 34.85),
        ("Neelum Valley", 74.0, 34.7), ("Potohar Plateau", 72.8, 33.3), ("Sistan", 61.6, 30.9), ("Wakhan Corridor", 72.5, 36.95), ("Hazarajat", 66.5, 34.0),
        ("Jaffna Peninsula", 80.15, 9.75), ("Hill Country", 80.75, 7.0), ("Dooars", 89.5, 26.75),
    ],
    "cape": [
        ("Point Calimere", 79.8547, 10.2878), ("Point Pedro", 80.2330, 9.8294), ("Cape Negrais", 94.1998, 16.0298), ("Cape Monze", 66.66, 24.84),
        ("Indira Point", 93.8337, 6.7574), ("Point Palmyras", 87.0502, 20.7426), ("Ras Ormara", 64.6, 25.18),
    ],
    "island": [
        ("Pamban Island", 79.3, 9.25), ("Majuli", 94.2, 26.95), ("Bhola", 90.7, 22.3), ("Hatiya", 91.1, 22.3), ("Sandwip", 91.45, 22.5),
        ("Saint Martin's Island", 92.32, 20.62), ("Ramree Island", 93.85, 19.1), ("Cheduba Island", 93.55, 18.8), ("Mannar Island", 79.85, 9.05),
        ("Delft Island", 79.69, 9.52), ("Sagar Island", 88.1, 21.75), ("Kutubdia", 91.86, 21.82), ("Astola Island", 63.853, 25.123),
        ("Car Nicobar", 92.82, 9.17), ("Barren Island", 93.858, 12.278), ("Narcondam", 94.2751, 13.4417), ("Swaraj Dweep", 93.0, 11.97),
        ("Little Andaman", 92.55, 10.65), ("Elephanta Island", 72.93, 18.96), ("Diu", 70.98, 20.71), ("Weh Island", 95.32, 5.85),
        ("North Malé Atoll", 73.646, 4.374), ("Thiladhunmathi Atoll", 73.07, 6.62),
    ],
    "sea": [
        ("Ten Degree Channel", 92.6, 10.0), ("Nine Degree Channel", 73.0, 9.0), ("Eight Degree Channel", 73.0, 7.6), ("Palk Bay", 79.3, 9.7),
        ("Chilika Lake", 85.35, 19.7), ("Vembanad Lake", 76.38, 9.6), ("Pulicat Lake", 80.2, 13.55), ("Meghna Estuary", 90.95, 22.05),
    ],
}
