"""The Southeast Asia pack's names: the hand lists the names step (names.py) is told. Natural Earth has the cities, big
rivers, lakes, seas, ranges, islands and the highest peaks; GeoNames (cities.json) has the towns of the countries the
pack names (see COUNTRIES: Myanmar, Thailand, Laos, Cambodia, Vietnam, Malaysia, Singapore, Brunei, Indonesia, the
Philippines and Timor-Leste). Here are put in the big towns of Hainan, south China's coast, Hong Kong and Macau,
Taiwan's south, the Andaman and Nicobar Islands, Palau and the few other bits of other packs' country; the border,
ferry and route towns; the crossings, peaks and volcanoes, ranges, country, capes, islands, seas, beaches and sights a
driver would look for. Capitals, peaks, hub towns, crossings, beaches and wild places are from Muse's lists of
2026-12-10 as the critics checked them (two rounds); the rest are from general knowledge, good to a few kilometres.
Checked against the heights and the land cover by check_names_on_land.py.

Spelling: the English spelling a driver's map and the road signs use. Vietnamese is written without its marks (Da
Nang, Hue, Buon Ma Thuot), as the English maps have it, and without GeoNames' "Thi Tran" (township), "Thanh Pho"
(city) and "Xa" (commune) before the name; Khmer without GeoNames' "Phumi" (village) and its marks; Lao as the road
signs romanise it (Luang Prabang, Pakse, Sam Neua); Thai in the Royal Thai General System (Suphan Buri, Phang Nga);
Burmese as the Myanmar road signs spell it (Pyapon, Yenangyaung, Hpa-An); Malay and Indonesian in their own spelling
(Kota Bharu, Pekalongan, Banjarmasin); Filipino with its ñ (Parañaque). Disputed places (the Paracels and the
Spratlys, the Scarborough Shoal, the names of the sea) are named as places without taking a side, or not named: the
map names no countries."""
import re
import unicodedata

CAPITALS = {"Admin-0 capital"}
NAMES_LEFT_OUT = {  # Natural Earth's names in the box that are not this map's to show, or that the hand lists put better
    "INDOCHINA PENINSULA", "MALAY ARCHIPELAGO", "GREATER SUNDA ISLANDS",  # whole subcontinents and archipelagos
    "PHILIPPINES",  # a country: the map names no countries
    "NEW GUINEA",  # set on the box's east edge, on the border: put in by hand over Papua's lowlands
    "Plain of Jars",  # Natural Earth's point is 150 km north-west of the jars: put in by hand
    "Longnawan",  # a town in Kalimantan, not a 2,988 m mountain
    # peaks whose Natural Earth spelling or point is not a driver's (names.py's peaks() takes no notice of RENAMED): put in by hand
    "Gunung Kinabalu", "Fan Si Pan", "Pulog", "Canlaon Peak", "Gunung Ciremay", "Bulu Rantekombola", "Tata Mailau",
    "Gunung Semeru", "Gunung Merapi", "Gunung Kerinci", "Gunung Rinjani", "Gunung Tambora", "Gunung Binaiya",
    "Gunung Umsini", "Gunung Tahan", "Buku Sulat", "Bukit Raya", "Bukit Pagon", "Abongabong", "Fuyul Sojol", "Krakatau",
    "Taal Volcano", "Mount Ngerchelchauus", "Alto Coloane",
    "Batu Is.",  # two outlines, so two names 30 km apart: put in once by hand
}


class _LeftOut(set):
    """TOWNS_LEFT_OUT, which also leaves out GeoNames' entries that are not towns: Malaysia's and Singapore's housing
    estates ("Taman", "Estate", "Park"), wards and numbered hamlets, subdistricts and new-town developments."""

    NOT_TOWNS = re.compile(r"^Taman |Estate$|\bPark\b|Parkcity|Parklands|Garden$|Gardens$| Drive$|Nature Reserve|HarbourFront|Marina Bay|"
                           r"One North|Institution Hill|Leonie Hill|Mount Emily|Ward$|\(\d+\)|\(.*\)|Subdistrict|^Perumahan |Metro City|"
                           r"Forest City|Proton City|^Bandar (Mahkota|Parklands|Sri |Utama|Puteri|Tasik|Kinrara|Baru Bangi)|^Desa (Petaling|Parkcity)|"
                           r"Housing|Residential|Township$")

    def __contains__(self, name):
        return set.__contains__(self, name) or bool(self.NOT_TOWNS.search(name))


TOWNS_LEFT_OUT = _LeftOut({
    "Kampung Baru", "Bukit Timah", "Sentosa", "Nature Reserve", "Dairy Farm", "Novena", "Bugis", "Lavender", "Newton", "Oxley",
    "Bencoolen", "Rochor", "Farrer Park", "Outram Park", "Fajar", "Senja", "Bangkit", "Saujana", "Dover", "Anak Bukit",
    "Teck Whye", "Peng Siang", "Holland Drive", "Margaret Drive", "Thomson", "Tanglin Halt", "Radin Mas", "Kent Ridge",
    "Nguyen Du", "Nguyễn Du", "Trường Sơn",  # a Hanoi ward and a range, given as towns
    "Boeng Kak Muoy", "Tuŏl Tumpung",  # Phnom Penh's wards
    "Siem Reab",  # a second Siem Reap
    # villages GeoNames puts within 0.02 degrees of a border, ferry or hill town, which names.py would then leave out
    "Kodiang", "Admiralty", "Marsiling", "San Vincente", "Jubasan", "Bocos",
    "Ban Dansavan",  # the border village, 2 km from the hand-placed Dansavanh: one name for it
    "Cambarus", "Malusac", "Pandan Niog",  # GeoNames puts them 2 to 22 km out at sea
})
TOWNS_FIRST = (  # towns shown first after Natural Earth's, best known first: the hub, border, ferry and route towns of the
    # overland routes, and the towns of the wild places, which GeoNames' crowd of villages would otherwise push in until
    # the map is zoomed close
    "Hong Kong", "Haikou", "Sanya", "Kaohsiung", "Port Blair", "Koror", "Zhanjiang", "Beihai", "Macau",
    "Pakse", "Champasak", "Luang Prabang", "Vang Vieng", "Savannakhet", "Thakhek", "Kratie", "Stung Treng", "Kampong Cham",
    "Poipet", "Aranyaprathet", "Bavet", "Lao Bao", "Dansavanh", "Mukdahan", "Nakhon Phanom", "Nong Khai",
    "Houayxay", "Tachileik", "Mae Sot", "Myawaddy", "Ranong", "Kawthaung", "Padang Besar",
    "Sadao", "Bukit Kayu Hitam", "Rantau Panjang", "Woodlands", "Johor Bahru", "Tebedu",
    "Merak", "Bakauheni", "Ketapang", "Gilimanuk", "Padang Bai", "Lembar", "Calapan", "Matnog", "Allen", "Liloan",
    "Atambua", "Batugade", "Dong Dang", "Lao Cai", "Mong Cai", "Dongxing", "Pingxiang",
    "Lahad Datu", "Probolinggo", "Cemoro Lawang", "Parapat", "Bukit Lawang", "Labuan Bajo", "Wamena", "Rantepao",
    "Banaue", "El Nido", "Sagada", "Kampot", "Kep", "Hoi An", "Phong Nha", "Tanah Rata", "Kuala Tahan",
)
CREEKS = set()
RENAMED = {
    # towns and cities: Natural Earth's and GeoNames' spellings, as a driver's map has them
    "Louangphrabang": "Luang Prabang", "Pakxe": "Pakse", "Xam Nua": "Sam Neua", "Ban Houayxay": "Houayxay", "Louang Namtha": "Luang Namtha",
    "Xaignabouri": "Sainyabuli", "Muang Xay": "Oudomxay", "Muang Phônsavan": "Phonsavan", "Pakxan": "Paksan", "Ban Botèn": "Boten",
    "Kracheh": "Kratie", "Kratié": "Kratie", "Stoeng Treng": "Stung Treng", "Kampong Spoe": "Kampong Speu", "Kompong Chhnang": "Kampong Chhnang",
    "Phnum Tbeng Meanchey": "Preah Vihear", "Senmonorom": "Sen Monorom", "Paoy Paet": "Poipet",
    "Bandjarmasin": "Banjarmasin", "Pakalongan": "Pekalongan", "Raba": "Bima", "Telukbutun": "Ranai", "Kota Ternate": "Ternate",
    "Kota Sambas": "Sambas", "Jambi City": "Jambi", "Amlapura city": "Amlapura", "Baukau": "Baucau", "Likisá": "Liquiçá",
    "George Town": "George Town", "Kelang": "Klang", "Keluang": "Kluang", "Kota Baharu": "Kota Bharu",
    "Ormac": "Ormoc", "Pasay City": "Pasay",
    "Su-ngai Kolok": "Sungai Kolok", "Supham Buri": "Suphan Buri", "Phangnga": "Phang Nga", "Chainat": "Chai Nat",
    "Yaynangyoung": "Yenangyaung", "Phyarpon": "Pyapon", "Tachilek": "Tachileik", "Kawthoung": "Kawthaung", "Pa-an": "Hpa-An", "Yawnghwe": "Nyaungshwe",
    "Mawlamyinegyunn": "Mawlamyinegyun", "Tharyarwady": "Thayarwady",
    "Hong Gai": "Ha Long", "Truc Giang": "Ben Tre", "Play Ku": "Pleiku", "Lao Chi": "Lao Cai", "Buon Me Thuot": "Buon Ma Thuot",
    "Hon Quan": "Binh Long",
    # ranges, country and islands (after names.py has spelt them out and the marks are taken off)
    "Chaîne Annamitique": "Annamite Range", "Dângrêk Range": "Dangrek Mountains",
    "Khorat Plat.": "Khorat Plateau", "Isthmus of Kra": "Kra Isthmus", "Datu Peninsula": "Tanjung Datu",
    "Hainan": "Hainan Island", "Ceram": "Seram", "Natuna Basar": "Natuna Besar", "Madura Island": "Madura",
    "Yos Sudarso Island": "Kolepom Island", "Myeik Arch.": "Myeik Archipelago",
    "Riau Arch.": "Riau Islands", "Babuyan Is.": "Babuyan Islands", "Talaud Is.": "Talaud Islands",
    "Yap Is.": "Yap Islands", "Palau Is.": "Palau Islands", "S. Andaman": "South Andaman", "N. Andaman": "North Andaman",
    # seas
    "Selat Bali": "Bali Strait", "Selat Dampier": "Dampier Strait",
    # lakes and reservoirs (names.py's lakes() takes no notice of NAMES_LEFT_OUT, only of this)
    "Danau Toba": "Lake Toba", "Kenohan Jempang": "Lake Jempang", "Lake Taal": "Taal Lake", "Bhumphol K. K. Nam": "Bhumibol Reservoir",
    "Siri Kit Dam": "Sirikit Reservoir", "Chao Nen Dam": "Srinagarind Reservoir", "Ubolratna Reservoir": "Ubol Ratana Reservoir",
    # rivers (a name here is used as it stands: no "River" is put after it)
    "Hong": "Red River", "Ayeyarwady": "Irrawaddy River", "Mytinge": "Myitnge River", "Mytitha": "Myittha River",
    "Sittong": "Sittaung River", "Cả": "Ca River", "Indragi": "Indragiri River", "Ngun": "Nam Ngum River", "Ou": "Nam Ou River",
    "Kong": "Sekong River", "Irrawaddy Delta": "Irrawaddy Delta",  # a delta channel: the region of that name keeps it too
    "Zuo": "Zuo River",
}


class _Spelt(dict):
    """RENAMED, which also spells a town the way a driver's map does when GeoNames gives it otherwise: Vietnamese,
    Khmer and Lao without their marks (Đà Nẵng, Kratié, Thakhèk as Da Nang, Kratie, Thakhek), but for the Filipino ñ;
    and without GeoNames' words for a township, a city, a commune, a ward or a village before the name (Thị Trấn Yên Bình
    is Yen Binh; Phumĭ Tnaôt is Tnaot) or "Town" and "city" after it. Only `get` does this, which is how names.py looks
    up towns, regions and lakes; rivers are looked up by key alone."""

    KEEP = set("ñÑ")
    PLAIN = {"đ": "d", "Đ": "D", "Ð": "D", "œ": "oe"}
    PREFIXES = re.compile(r"^(Thị Trấn|Thị trấn|Thi Tran|Thành Phố|Thành phố|Thanh Pho|Xã|Xa|Phường|Thôn|Xóm|Phumĭ|Phumi|Phum|Khŭm|Khum) ")
    SUFFIXES = re.compile(r"( Town| town| city)$")

    def get(self, name, default=None):
        if name in self:
            return self[name]
        spelt = self.PREFIXES.sub("", name)
        spelt = self.SUFFIXES.sub("", spelt) or spelt
        if not spelt.isascii():
            letters = []
            for letter in spelt:
                if letter in self.KEEP:
                    letters.append(letter)
                elif letter in self.PLAIN:
                    letters.append(self.PLAIN[letter])
                else:
                    letters.append("".join(c for c in unicodedata.normalize("NFD", letter) if not unicodedata.combining(c)))
            spelt = "".join(letters).replace("’", "'")
        if spelt != name:
            return self[spelt] if spelt in self else spelt
        return default


RENAMED = _Spelt(RENAMED)
OTHER_KIND = {}
BIG_WATERS = {}

# name, longitude, latitude (and for a peak, metres)
BY_HAND = {
    "town": [  # other packs' big towns, and the border, ferry and route towns GeoNames leaves out
        # south China's coast, Hong Kong and Macau, and Hainan (the East Asia pack's country)
        ("Hong Kong", 114.17, 22.30), ("Macau", 113.55, 22.19), ("Shenzhen", 114.06, 22.54), ("Zhuhai", 113.57, 22.27),
        ("Jiangmen", 113.08, 22.58), ("Yangjiang", 111.9799, 21.8600), ("Maoming", 110.92, 21.66), ("Zhanjiang", 110.36, 21.27), ("Leizhou", 110.10, 20.91),
        ("Xuwen", 110.17, 20.33), ("Hai'an", 110.2200, 20.2715), ("Beihai", 109.12, 21.48), ("Qinzhou", 108.6199, 21.9500), ("Fangchenggang", 108.35, 21.69),
        ("Dongxing", 107.97, 21.55), ("Pingxiang", 106.75, 22.10), ("Chongzuo", 107.36, 22.38), ("Longzhou", 106.8502, 22.3399),
        ("Jinghong", 100.80, 22.01), ("Mengla", 101.56, 21.46), ("Mohan", 101.69, 21.20), ("Pu'er", 100.97, 22.79), ("Hekou", 103.9450, 22.5248),
        ("Haikou", 110.33, 20.03), ("Sanya", 109.51, 18.25), ("Danzhou", 109.58, 19.52), ("Qionghai", 110.47, 19.24), ("Wenchang", 110.75, 19.61),
        ("Wanning", 110.39, 18.80), ("Dongfang", 108.65, 19.10), ("Wuzhishan", 109.52, 18.78), ("Lingshui", 110.0403, 18.5104), ("Ledong", 109.17, 18.75),
        # Taiwan's south
        ("Kaohsiung", 120.30, 22.63), ("Pingtung", 120.49, 22.67), ("Taitung", 121.14, 22.76), ("Hengchun", 120.74, 22.00), ("Fangliao", 120.5901, 22.3700),
        # the Andaman and Nicobar Islands, and Bangladesh's and Mizoram's south-east corner
        ("Port Blair", 92.73, 11.67), ("Diglipur", 92.98, 13.27), ("Mayabunder", 92.90, 12.92), ("Rangat", 92.93, 12.50), ("Swaraj Dweep", 93.00, 12.02),
        ("Car Nicobar", 92.82, 9.17), ("Campbell Bay", 93.9305, 7.0102), ("Teknaf", 92.30, 20.86), ("Lawngtlai", 92.90, 22.53), ("Saiha", 92.97, 22.49),
        # Palau, Christmas Island, Papua New Guinea's border strip and the islets off Arnhem Land
        ("Koror", 134.48, 7.34), ("Melekeok", 134.63, 7.49), ("Flying Fish Cove", 105.6725, -10.4213), ("Minjilang", 132.5284, -11.0677),
        # the border, ferry and route towns (Muse's checked crossings, and general knowledge)
        ("Batugade", 125.01, -8.97), ("Merak", 106.00, -5.93), ("Bakauheni", 105.75, -5.87),
        ("Ketapang", 114.39, -8.14), ("Gilimanuk", 114.44, -8.17), ("Padang Bai", 115.51, -8.53), ("Phong Nha", 106.29, 17.61),
        ("Bukit Lawang", 98.13, 3.55), ("Kuala Tahan", 102.40, 4.38), ("Cemoro Lawang", 112.96, -7.925), ("Dansavanh", 106.60, 16.64),
    ],
    "peak": [  # peaks and volcanoes Natural Earth leaves out, from Muse's checked list and general knowledge
        ("Mount Kinabalu", 116.5586, 6.075, 4095), ("Puncak Trikora", 138.683, -4.267, 4750), ("Puncak Mandala", 140.2897, -4.7083, 4760),
        ("Mount Agung", 115.508, -8.343, 3031), ("Mount Batur", 115.375, -8.242, 1717),
        ("Mount Raung", 114.042, -8.125, 3332), ("Mount Arjuno", 112.589, -7.764, 3339),
        ("Mount Lawu", 111.192, -7.627, 3265), ("Mount Sumbing", 110.07, -7.384, 3371), ("Mount Sindoro", 109.992, -7.30, 3136),
        ("Mount Slamet", 109.208, -7.242, 3428), ("Gede-Pangrango", 106.98, -6.78, 3019), ("Tangkuban Perahu", 107.60, -6.77, 2084),
        ("Mount Dempo", 103.13, -4.03, 3173), ("Mount Marapi", 100.473, -0.381, 2891), ("Mount Sinabung", 98.392, 3.17, 2460),
        ("Mount Leuser", 97.18, 3.75, 3404), ("Mount Lokon", 124.79, 1.358, 1580),
        ("Mount Mayon", 123.685, 13.257, 2463), ("Mount Pulag", 120.899, 16.5979, 2928), ("Kanlaon", 123.132, 10.412, 2435),
        ("Mount Dulang-dulang", 124.93, 8.11, 2938), ("Mount Mulu", 114.92, 4.05, 2376), ("Mount Ophir", 102.60, 2.37, 1276),
        ("Mount Popa", 95.24, 20.92, 1518), ("Bokor", 104.05, 10.65, 1081), ("Phu Kradueng", 101.82, 16.87, 1316),
        # Natural Earth's own, under the names a driver's map uses (its points and heights)
        ("Fansipan", 103.775, 22.3033, 3147), ("Mount Ciremai", 108.40, -6.892, 3078), ("Latimojong", 120.026, -3.384, 3478),
        ("Mount Ramelau", 125.49, -8.91, 2986), ("Mount Semeru", 112.92, -8.108, 3676), ("Mount Merapi", 110.445, -7.541, 2930),
        ("Mount Kerinci", 101.271, -1.698, 3805), ("Mount Rinjani", 116.46, -8.41, 3726), ("Mount Tambora", 117.9628, -8.2357, 2850),
        ("Mount Binaiya", 129.45, -3.17, 3027), ("Mount Umsini", 133.983, -1.15, 2940), ("Gunung Tahan", 102.233, 4.634, 2187),
        ("Mount Gamalama", 127.33, 0.80, 1715), ("Bukit Raya", 112.683, -0.667, 2278), ("Bukit Pagon", 115.33, 4.3, 1850),
        ("Mount Abong-Abong", 96.8, 4.25, 3015),
        ("Taal Volcano", 120.9936, 14.0073, 311),
    ],
    "landmark": [
        # crossings and ferries (from Muse's checked crossings list, and general knowledge)
        ("Mae Sot-Myawaddy Bridge", 98.552, 16.70), ("Neak Loeung Bridge", 105.27, 11.27), ("Champasak ferry", 105.8696, 14.8894),
        ("Merak-Bakauheni ferry", 105.9902, -5.9307), ("Ketapang-Gilimanuk ferry", 114.40, -8.14), ("Padang Bai-Lembar ferry", 115.51, -8.53),
        ("Batangas-Calapan ferry", 121.05, 13.76), ("Matnog-Allen ferry", 124.0856, 12.5856), ("Liloan-Lipata ferry", 125.13, 10.16),
        ("First Thai-Lao Friendship Bridge", 102.7096, 17.8819), ("Mukdahan-Savannakhet Bridge", 104.75, 16.60), ("Fourth Thai-Lao Friendship Bridge", 100.43, 20.25),
        ("Poipet-Aranyaprathet", 102.55, 13.66), ("Bavet-Moc Bai", 106.16, 11.07), ("Lao Bao-Dansavanh", 106.59, 16.63),
        ("Johor-Singapore Causeway", 103.7688, 1.4548), ("Tebedu-Entikong", 110.36, 1.0), ("Mota'ain-Batugade", 125.0, -8.99),
        ("Hai Van Pass", 108.13, 16.19), ("Ma Pi Leng Pass", 105.40, 23.10), ("Huu Nghi Pass", 106.70, 22.02),
        # sights and wild places (Danum Valley from Muse's wild places; the rest from general knowledge)
        ("Mount Bromo", 112.953, -7.9417), ("Anak Krakatau", 105.4230, -6.1019),  # volcanoes beside a higher summit, which a peak's name would move to
        ("Danum Valley", 117.667, 4.917), ("Angkor Wat", 103.867, 13.4125), ("Borobudur", 110.2038, -7.6079), ("Prambanan", 110.4914, -7.752),
        ("Bagan", 94.86, 21.17), ("Shwedagon Pagoda", 96.1494, 16.7983), ("Golden Rock", 97.098, 17.4825), ("Plain of Jars", 103.15, 19.43),
        ("Kuang Si Falls", 101.99, 19.75), ("Khone Phapheng Falls", 105.89, 13.95), ("Wat Phou", 105.82, 14.85), ("Sukhothai Historical Park", 99.7000, 17.0199),
        ("Phong Nha Caves", 106.28, 17.59), ("Hue Citadel", 107.578, 16.47), ("Cu Chi Tunnels", 106.46, 11.14), ("Khao Sok", 98.53, 8.92),
        ("Taman Negara", 102.40, 4.38), ("Batu Caves", 101.684, 3.237), ("Mulu Caves", 114.83, 4.05), ("Kinabatangan", 118.3, 5.5),
        ("Tanjung Puting", 111.95, -2.9), ("Komodo National Park", 119.49, -8.55), ("Kawah Ijen", 114.2480, -8.0584), ("Kelimutu lakes", 121.8154, -8.7678),
        ("Tanah Lot", 115.0874, -8.6208), ("Banaue Rice Terraces", 121.06, 16.92), ("Chocolate Hills", 124.17, 9.83),
        ("Puerto Princesa Underground River", 118.926, 10.19), ("Golden Triangle", 100.08, 20.35), ("Gunung Leuser", 97.5, 3.6),
        ("Lorentz National Park", 138.0, -4.8), ("Way Kambas", 105.75, -4.93),
        # beaches (from Muse's checked beach list, and general knowledge: the black volcanic sand ones marked)
        ("Ngapali Beach", 94.3184, 18.4331), ("Pattaya Beach", 100.8832, 12.9380), ("Chaweng Beach", 100.0613, 9.5271), ("Cenang Beach", 99.72239, 6.29576),
        ("My Khe Beach", 108.2469, 16.0617), ("Nha Trang Beach", 109.1968, 12.2502), ("Kuta Beach", 115.1686, -8.7178), ("Yalong Bay Beach", 109.6589, 18.2157),
        ("Patong Beach", 98.296, 7.896), ("Railay Beach", 98.8378, 8.0113), ("Hua Hin Beach", 99.96, 12.57), ("Chaungtha Beach", 94.4400, 16.9600),
        ("Ngwe Saung Beach", 94.39, 16.85), ("Mui Ne Beach", 108.28, 10.94), ("Long Beach Phu Quoc", 103.9691, 10.1716), ("Otres Beach", 103.5511, 10.5708),
        ("Batu Ferringhi Beach", 100.25, 5.475), ("Cherating Beach", 103.39, 4.13), ("Desaru Beach", 104.2641, 1.5461), ("White Beach Boracay", 121.926, 11.96),
        ("Senggigi Beach", 116.04, -8.49), ("Kuta Beach Lombok", 116.2806, -8.8935), ("Pangandaran Beach", 108.6542, -7.6974), ("Anyer Beach", 105.8831, -6.0723),
        ("Parangtritis Beach", 110.3298, -8.0248),  # black sand
        ("Lovina Beach", 115.0228, -8.1628), ("Amed Beach", 115.6500, -8.3351), ("Keramas Beach", 115.4307, -8.5749),  # black sand, Bali
    ],
    "desert": [  # the dune fields and the sand sea, set over the middle of the sand
        ("Tengger Sand Sea", 112.955, -7.935), ("Paoay Sand Dunes", 120.49, 18.09), ("Mui Ne Red Dunes", 108.33, 10.99),
        ("Bau Trang White Dunes", 108.445, 11.08), ("Parangkusumo Dunes", 110.31, -8.016),
    ],
    "range": [  # set over the middle of each range
        ("Cardamom Mountains", 103.3, 12.0), ("Tenasserim Hills", 99.0, 13.5), ("Dawna Range", 98.2, 17.0), ("Pegu Yoma", 96.0, 18.5),
        ("Titiwangsa Mountains", 101.6, 4.5), ("Crocker Range", 116.2, 5.6), ("Muller Mountains", 113.5, 0.5), ("Schwaner Mountains", 112.5, -0.5),
        ("Iran Mountains", 115.5, 2.5), ("Meratus Mountains", 115.6, -2.8), ("Cordillera Central", 120.95, 17.0), ("Sierra Madre", 121.95, 16.3),
        ("Zambales Mountains", 120.1, 15.3), ("Kitanglad Range", 124.9, 8.1), ("Sudirman Range", 137.0, -4.0), ("Jayawijaya Mountains", 139.5, -4.2),
        ("Hoang Lien Son", 103.9, 22.2), ("Phetchabun Mountains", 101.0, 16.5), ("Luang Prabang Range", 101.2, 18.6),
    ],
    "country": [
        ("Bolaven Plateau", 106.2, 15.2), ("Red River Delta", 106.3, 20.6), ("Cameron Highlands", 101.38, 4.47), ("Dieng Plateau", 109.92, -7.20),
        ("Baliem Valley", 138.95, -4.05), ("Tana Toraja", 119.88, -3.0), ("Cagayan Valley", 121.75, 17.3), ("Central Luzon", 120.7, 15.3),
        ("Dry Zone", 95.3, 21.0), ("Chao Phraya Plain", 100.3, 15.0), ("New Guinea", 139.5, -6.5), ("Plain of Reeds", 105.8, 10.75),
    ],
    "cape": [
        ("Tanjung Piai", 103.51, 1.27), ("Promthep Cape", 98.306, 7.761), ("Cape Engaño", 122.15, 18.58), ("Cape Bojeador", 120.60, 18.51),
        ("Mui Dinh", 109.02, 11.37), ("Tanjung Layar", 105.22, -6.75),
    ],
    "island": [
        ("Langkawi", 99.80, 6.35), ("Penang", 100.27, 5.40), ("Tioman", 104.16, 2.80), ("Ko Samui", 100.0, 9.5), ("Ko Phangan", 100.03, 9.75),
        ("Ko Chang", 102.33, 12.05), ("Ko Lanta", 99.06, 7.6), ("Phu Quoc", 103.96, 10.23), ("Con Dao", 106.6, 8.69), ("Cat Ba", 107.03, 20.80),
        ("Batam", 104.03, 1.08), ("Bintan", 104.45, 1.05), ("Labuan", 115.23, 5.30), ("Komodo", 119.49, -8.55), ("Rinca", 119.7001, -8.6541),
        ("Rote", 123.1, -10.75), ("Savu", 121.85, -10.52), ("Atauro", 125.6, -8.25), ("Siargao", 126.05, 9.85), ("Boracay", 121.93, 11.97),
        ("Cebu Island", 123.85, 10.4), ("Masbate", 123.5030, 12.2171), ("Marinduque", 121.95, 13.4), ("Catanduanes", 124.25, 13.75), ("Camiguin", 124.72, 9.17),
        ("Siquijor", 123.55, 9.2), ("Basilan", 122.0, 6.55), ("Jolo", 121.0, 6.0), ("Tawi-Tawi", 120.0, 5.2), ("Obi", 127.6, -1.55),
        ("Peleng", 123.2, -1.4), ("Buton", 122.9, -5.0), ("Muna", 122.6, -4.9), ("Selayar", 120.48, -6.2), ("Kei Islands", 132.7, -5.7),
        ("Waigeo", 130.9, -0.2), ("Misool", 130.0, -1.9), ("Yapen", 136.2, -1.75), ("Gili Islands", 116.05, -8.35), ("Nusa Penida", 115.5, -8.73),
        ("Car Nicobar", 92.8, 9.17), ("Batu Islands", 98.426, -0.432), ("Anambas Islands", 106.25, 3.0), ("Lingga", 104.6, -0.2), ("Karimunjawa", 110.45, -5.83), ("Bawean", 112.65, -5.8),
        ("Kangean", 115.4138, -6.9510), ("Banda Islands", 129.9, -4.53), ("Ambon Island", 128.15, -3.65), ("Ternate Island", 127.33, 0.8),
        ("Raja Ampat", 130.5, -0.5), ("Lantau Island", 113.94, 22.26), ("Weizhou Island", 109.11, 21.04), ("Croker Island", 132.55, -11.15),
    ],
    "sea": [
        ("Ha Long Bay", 107.15, 20.82), ("Bay of Bengal", 92.4, 14.5), ("Manila Bay", 120.75, 14.55), ("Lingayen Gulf", 120.25, 16.25),
        ("Bight of Bangkok", 100.5, 13.2), ("Phang Nga Bay", 98.5, 8.15), ("Inle Lake", 96.91, 20.55),
        ("Lake Lanao", 124.25, 7.88), ("Lake Poso", 120.6, -1.88), ("Lake Matano", 121.33, -2.47), ("Lake Towuti", 121.53, -2.78),
        ("Lake Sentani", 140.52, -2.61), ("Lake Batur", 115.405, -8.26), ("Lake Maninjau", 100.19, -0.31), ("Lake Singkarak", 100.55, -0.62),
        ("Songkhla Lake", 100.35, 7.35), ("Kenyir Lake", 102.70, 5.0),
    ],
}
