"""The Siberia pack's names: the hand lists the names step (names.py) is told. Natural Earth has the cities, big
rivers, lakes, seas, ranges, islands and the highest peaks; GeoNames (cities.json) has the towns of the country the
pack names (see COUNTRIES: Russia). Here are put in the big towns of Kazakhstan's north, Mongolia's north and China's
far north-east (Hulunbuir and the Heilongjiang bank of the Amur), which are other packs' country, named lightly; the
route, ferry and river towns GeoNames leaves out; the crossings, peaks and volcanoes, ranges, country, capes, islands,
seas, beaches, dune fields and sights a driver would look for. Towns, ranges, river mouths, hub towns, crossings, the
beach and the wild places are from Muse's lists of 2026-12-08 and 2026-12-10 as the critics checked them (two
rounds); the rest are from general knowledge, good to a few kilometres. Checked against the heights and the land
cover by check_names_on_land.py.

Spelling: the English spelling a driver's map and the road signs use. Russian in the plain transliteration the
English maps use: without the soft and hard signs GeoNames and Natural Earth mark (Ust'-Kut, Sysert' as Ust-Kut,
Sysert), with -sky, -ny and -y for GeoNames' -skiy, -nyy and -iy (Reftinskiy, Svobodnyy, Nizhniy Bestyakh as
Reftinsky, Svobodny, Nizhny Bestyakh), and yo for ё (Olyokminsk); "Ozero" (lake) put into English. Kazakhstan's
towns in the Kazakh spelling its road signs now use (Petropavl, Oskemen, Kostanay); Mongolia's as the East Asia
pack spells them (Ölgii, Mörön); China's in pinyin. The box stops at 179.9 E, short of the date line, so the
Chukchi Peninsula's east end (Provideniya, Lavrentiya, Uelen, Egvekinot, Cape Dezhnev) is not on the map. The
map names no countries."""
import re
import unicodedata

CAPITALS = {"Admin-0 capital"}
NAMES_LEFT_OUT = {  # Natural Earth's names in the box that are not this map's to show, or that the hand lists put better
    "SIBERIA",  # the whole map
    "Lyakhov Islands",  # two outlines, so two names 100 km apart: put in once by hand
    # peaks whose Natural Earth spelling is not a driver's (names.py's peaks() takes no notice of RENAMED): put in by hand
    "Gora Golets-Oblachnyy", "Gora Khuvkhoitun", "Gora Chen", "Gora Konzhakovskiy Kamen", "Gora Lopatina", "Koryakskaya Sopka",
    "Klyuchevskaya Sopka", "Gora Ledyanaya", "Gora Mus-Khaya", "Pik Aborigen", "Gora Korolenko", "Gora Burun-Shibertuy",
    "Skalistyy Golets", "Inyaptuk Golets", "Grandiozny Peak", "Gora Munku-Sardyk", "Vulkan Alaid", "Tavan Bogd Uul", "Pik BAM",
    "Gora Tardoki-Yani", "Gora Pobeda", "Gora Kamen", "Gora Cherskoga", "Gora Narodnaya", "Gora Yamantau", "Belukha",
}
TOWNS_LEFT_OUT = {
    "Noginsk", "Nakhodka", "Boyarka",  # Natural Earth puts the head counts of Noginsk (by Moscow), Nakhodka (Primorye) and
    # Boyarka (by Kyiv) on Siberian hamlets of those names
    "Nizhenvartovsk",  # Natural Earth's misspelling: GeoNames has Nizhnevartovsk
    "Novyy Uoyin",  # Natural Earth's spelling of Novy Uoyan, which GeoNames also has, 4 km away
    # coast towns whose points (Natural Earth's, and GeoNames' where it has them) fall a pixel or two out at sea on this
    # map's coastline (2026-12-11): put in by hand on the nearest land pixel with built ground near it. Siglan, Bolsheretsk,
    # Ilpyrsky, Sagastyr and Ambarchik have no built ground WorldCover maps near them (an abandoned village, polar stations):
    # left out
    "Uglegorsk", "Makarov", "Okhotsk", "De-Kastri", "Oktyabrsky", "Ayan", "Amderma", "Siglan", "Bol'sheretsk", "Il'pyrskiy",
    "Sagastyr", "Ust-Olenyok", "Ambarchik", "Tilichiki",
}
TOWNS_FIRST = (  # towns shown first after Natural Earth's, best known first: the big towns of the neighbours, and the hub,
    # ferry and route towns of the overland routes (the Kolyma, Lena, Amur, Vilyuy and Chuysky roads, the BAM, the winter
    # roads), which GeoNames' crowd of villages would otherwise push in until the map is zoomed close
    "Astana", "Karaganda", "Pavlodar", "Semey", "Oskemen", "Petropavl", "Kostanay", "Kokshetau", "Hailar", "Manzhouli", "Heihe",
    "Erdenet", "Darkhan", "Ulaangom", "Ölgii", "Mörön", "Choibalsan", "Sükhbaatar",
    "Nizhny Bestyakh", "Labytnangi", "Yelizovo", "Severobaykalsk", "Ust-Kut", "Novaya Chara", "Tommot", "Aldan", "Nizhny Kuranakh",
    "Kosh-Agach", "Tashanta", "Listvyanka", "Khuzhir", "Esso", "Kozyrevsk", "Talnakh", "Lensk", "Aykhal", "Nyurba",
    "Yagodnoye", "Seymchan", "Tomtor", "Kyusyur", "Sabetta", "Yar-Sale", "Mys-Kamenny", "Antipayuta", "Krasnoselkup", "Tarko-Sale",
    "Arshan", "Mondy", "Kyren", "Orlik", "Taksimo", "Bagdarin", "Mohe", "Zabaykalsk", "Altanbulag",
)
CREEKS = set()
RENAMED = {
    # towns: Natural Earth's spellings, as a driver's map has them
    "Komsomolsk na Amure": "Komsomolsk-on-Amur", "Nikolayevsk-on-Amure": "Nikolayevsk-on-Amur", "Leninsk Kuznetsky": "Leninsk-Kuznetsky",
    "Anzhero Sudzhensk": "Anzhero-Sudzhensk", "Usolye Sibirskoye": "Usolye-Sibirskoye", "Gorno Altaysk": "Gorno-Altaysk",
    "Khanty Mansiysk": "Khanty-Mansiysk", "Kamenna Obi": "Kamen-na-Obi", "Kamensk Uralskiy": "Kamensk-Uralsky",
    "Zheleznogorsk Ilimskiy": "Zheleznogorsk-Ilimsky", "Petrovsk Zabaykalskiy": "Petrovsk-Zabaykalsky", "Ust' Ordynskiy": "Ust-Ordynsky",
    "Aleksandrovsk Sakhalinskiy": "Aleksandrovsk-Sakhalinsky", "Severo Kurilsk": "Severo-Kurilsk", "Ust Kuyga": "Ust-Kuyga",
    "Novy Urengoy": "Novy Urengoy", "Put Lenina": "Put Lenina", "Isikul": "Isilkul", "Mys-Kamennyy": "Mys-Kamenny",
    # ranges, peninsulas, islands and country (after names.py has spelt them out)
    "Hentiyn Mountains": "Khentii Mountains", "Bureinskiy Range": "Bureya Range", "Yam Alin' Range": "Yam-Alin Range",
    "Momskiy Mountains": "Momsky Range", "Abakanskiy Range": "Abakan Range", "Western Sayan Mountains": "Western Sayan",
    "Eastern Sayan Mountains": "Eastern Sayan", "Sredinnyy Range": "Sredinny Range", "Cherskiy Range": "Chersky Range",
    "Yablonovyy Range": "Yablonovy Range", "Kazakh Upland": "Kazakh Uplands", "Western Siberian Plain": "West Siberian Plain",
    "Novaya Sibir' Island": "Novaya Sibir", "Kotel'nyy Island": "Kotelny Island", "Belyy Island": "Bely Island",
    "Bol'shoy Begichev Island": "Bolshoy Begichev Island", "Karaginskiy Island": "Karaginsky Island", "Bear Is.": "Bear Islands",
    "P'yagina Peninsula": "Pyagina Peninsula", "Sakhalin": "Sakhalin Island", "Paramushir": "Paramushir Island",
    "Pt. Yuzhnyy": "Cape Yuzhny", "Cape Olyutorskiy": "Cape Olyutorsky",
    # seas
    "Vil'kitskogo Strait": "Vilkitsky Strait", "Kronotskiy Gulf": "Kronotsky Gulf", "Gulf of Olen‘k": "Olenyok Gulf",
    "Karaginskiy Gulf": "Karaginsky Gulf", "Yenisey Gulf": "Yenisei Gulf", "Guba Gusinaya": "Gusinaya Bay",
    "Ozero Mogotoyevo": "Lake Mogotoyevo",
    # lakes (names.py's lakes() takes no notice of NAMES_LEFT_OUT, only of this; "Ozero" is put into English below)
    "Khövsgöl Nuur": "Lake Khövsgöl", "Uvs Nuur": "Uvs Lake", "Khyargas Nuur": "Khyargas Lake", "Har Us Nuur": "Khar-Us Lake",
    "Achit Nuur": "Achit Lake", "Telmen Nuur": "Telmen Lake", "Sangiyn Dalay Nuur": "Sangiin Dalai Lake",
    "Dood-Tsagaan Nuur": "Dood Tsagaan Lake", "Reg Nuur": "Reg Lake", "Hh Nuur": "Khökh Lake", "Hulun Nuur": "Hulun Lake",
    "Airag Lake": "Airag Lake", "Marqakol": "Lake Markakol", "Lake Zaysan": "Lake Zaysan", "Tengiz Köli": "Lake Tengiz",
    "Qusmuryn Köli": "Lake Kushmurun", "Siletitengiz Kli": "Lake Siletiteniz", "Qyzylqaq Kli": "Lake Kyzylkak",
    "Žalauly Kli": "Lake Zhalauly", "Shreksor Kli": "Lake Shureksor", "Qarasor Kli": "Lake Karasor", "Qiyakty Kli": "Lake Kiyakty",
    "Kerey Kli": "Lake Kerey", "Qozhakl": "Lake Kozhakol", "Yke Lake": "Lake Uyke", "Saryqopa Kli": "Lake Sarykopa",
    "Shaghalalytengiz Kli": "Lake Shagalalyteniz", "Zharman Kli": "Lake Zharman", "Iken Aqsuat Kli": "Lake Ulken Aksuat",
    "Koybaghar Kli": "Lake Koybagar", "Imantau Kli": "Lake Imantau", "Qalybek Kli": "Lake Kalybek", "Kishi Qaraoy Kli": "Lake Kishi Karaoy",
    "Qypshaq Kli": "Lake Kypshak", "Ozero Shalkar": "Lake Shalkar", "Ebeyty Lake": "Lake Ebeyty", "Iken Zhbolat Lake": "Lake Ulken Zhbolat",
    "Ozero Chrtovo": "Lake Chyortovo", "Ozero Bol'šoe Morskoe": "Lake Bolshoye Morskoye", "Ozero Bolshoy Olr": "Lake Bolshoy Oler",
    "Ozero Kulundinskoye": "Kulunda Lake", "Ozero Kuchukskoye": "Kuchuk Lake", "Ozero Teletskoye": "Lake Teletskoye",
    "Ozero Khantayskoye": "Lake Khantayskoye", "Ozero Pyasino": "Lake Pyasino", "Ozero Elgygytgyn": "Lake Elgygytgyn",
    "Ozero Kronotskoye": "Kronotskoye Lake", "Ozero Gusinoye": "Lake Gusinoye", "Ozero Arakhley": "Lake Arakhley",
    "Ozero Bolshaya Kharga": "Lake Bolshaya Kharga", "Ozero Bolshoye Yeravnoye": "Lake Bolshoye Yeravnoye", "Ozero Irgen": "Lake Irgen",
    "Ozero Isinginskoye": "Lake Isinga", "Lake Taymyr": "Lake Taymyr",
    # rivers (a name here is used as it stands: no "River" is put after it)
    "Ob": "Ob River", "Malaya Ob": "Malaya Ob River", "Yenisey": "Yenisei River", "Bol’shoy Yenisey": "Bolshoy Yenisey River",
    "Malyy Yenisey": "Maly Yenisey River", "Verkhniy Yenisey": "Upper Yenisey River", "Ertis": "Irtysh River", "Esil": "Ishim River",
    "Amgun’": "Amgun River", "Anadyr’": "Anadyr River", "Argun’": "Argun River", "Bol’shaya Kuonamka": "Bolshaya Kuonamka River",
    "Bol’shoy Anyuy": "Bolshoy Anyuy River", "Bol’shoy Yugan": "Bolshoy Yugan River", "Severnaya Sos’va": "Severnaya Sosva River",
    "Tom’": "Tom River", "Olenëk": "Olenyok River", "Olëkma": "Olyokma River", "Heilong Jiang": "Amur River", "Amur": "Amur River",
    "Lower Tunguska": "Lower Tunguska River", "Podkamennaya Tunguska": "Podkamennaya Tunguska River",
    "Nizhnyaya Taymyra": "Lower Taymyra River", "Verkhnyaya Taymyra": "Upper Taymyra River", "Orhon": "Orkhon River",
    "Ideriyn": "Ider River", "Shishhid Gol": "Shishged River", "Nanweng": "Nanweng River",
    "Bykovskaya Protoka": "Bykovskaya Channel", "Olenekskaya Protoka": "Olenyok Channel", "Trofimovskaya Protoka": "Trofimovskaya Channel",
    "Tumatskaya Protoka": "Tumatskaya Channel",
}


class _Spelt(dict):
    """RENAMED, which also spells a Russian town, lake or region the way a driver's map does when GeoNames or Natural
    Earth gives it otherwise: without the soft and hard signs (’, ʹ, ', ‘), with -y for a word's -yy and -iy
    (Svobodnyy, Nizhniy, Reftinskiy as Svobodny, Nizhny, Reftinsky), yo for ë (o after ch, sh and zh), and "Ozero X"
    as "Lake X". Only `get` does this, which is how names.py looks up towns, regions and lakes; rivers are looked up
    by key alone."""

    SIGNS = re.compile("[’ʹ'‘`]")
    ENDING = re.compile(r"(?<=[^aeiouy\W])(yy|iy)\b")  # Svobodnyy, Nizhniy, Reftinskiy; not Kiy or Bey
    PLAIN = {"š": "sh", "Š": "Sh", "ž": "zh", "Ž": "Zh", "č": "ch", "Č": "Ch"}

    def spelt(self, name):
        name = "".join(self.PLAIN.get(letter, letter) for letter in name)
        name = re.sub(r"(?<=[cszCSZ]h)ë", "o", name)
        name = name.replace("ë", "yo").replace("Ë", "Yo")
        name = self.SIGNS.sub("", name)
        name = self.ENDING.sub("y", name)
        if name.startswith("Ozero "):
            name = "Lake " + name[len("Ozero "):]
        return name

    def get(self, name, default=None):
        if name in self:
            return self[name]
        spelt = self.spelt(name)
        if spelt != name:
            return self[spelt] if spelt in self else spelt
        return default


RENAMED = _Spelt(RENAMED)
OTHER_KIND = {"Okhotsk-Kolyma Upland": "range", "Ozero Mogotoyevo": "sea"}
BIG_WATERS = {}

# name, longitude, latitude (and for a peak, metres)
BY_HAND = {
    "town": [  # the neighbours' big towns, and the route, ferry and river towns GeoNames leaves out
        # Kazakhstan's north (the Middle East pack's country)
        ("Astana", 71.43, 51.13), ("Karaganda", 73.10, 49.80), ("Temirtau", 72.96, 50.06), ("Pavlodar", 76.95, 52.29),
        ("Ekibastuz", 75.32, 51.72), ("Semey", 80.25, 50.41), ("Oskemen", 82.61, 49.95), ("Ridder", 83.51, 50.35),
        ("Petropavl", 69.15, 54.87), ("Kokshetau", 69.39, 53.28), ("Shchuchinsk", 70.36, 52.93), ("Kostanay", 63.62, 53.21),
        ("Rudny", 63.12, 52.96), ("Arkalyk", 66.91, 50.25), ("Atbasar", 68.36, 51.81), ("Stepnogorsk", 71.89, 52.35),
        # Mongolia's north (the East Asia pack's country)
        ("Ulaangom", 92.07, 49.98), ("Ölgii", 89.97, 48.97), ("Mörön", 100.16, 49.64), ("Khatgal", 100.16, 50.44),
        ("Erdenet", 104.07, 49.03), ("Darkhan", 105.95, 49.47), ("Sükhbaatar", 106.20, 50.24), ("Altanbulag", 106.49, 50.32),
        ("Bulgan", 103.53, 48.81), ("Choibalsan", 114.49, 48.07),
        # China's far north-east (the East Asia pack's country)
        ("Hailar", 119.76, 49.21), ("Manzhouli", 117.43, 49.60), ("Yakeshi", 120.73, 49.29), ("Genhe", 121.52, 50.78),
        ("Ergun", 120.18, 50.24), ("Jiagedaqi", 124.12, 50.42), ("Mohe", 122.53, 52.97), ("Beiji", 122.35, 53.48),
        ("Tahe", 124.71, 52.33), ("Huma", 126.65, 51.73), ("Heihe", 127.49, 50.24), ("Xunke", 128.47, 49.58), ("Fuyuan", 134.29, 48.36),
        # Russia: route, ferry and river towns GeoNames leaves out
        ("Tomtor", 143.24, 63.25), ("Kyusyur", 127.37, 70.68), ("Arshan", 102.42, 51.92), ("Mondy", 100.96, 51.67),
        ("Sabetta", 72.05, 71.27), ("Antipayuta", 76.8502, 69.0989), ("Krasnoselkup", 82.4712, 65.7012), ("Kayerkan", 87.7603, 69.3501),
        ("Gremyachinsk", 108.0733, 52.7853), ("Bykovsky", 129.1094, 72.0044),  # the village at the Lena's Bykovskaya mouth (Muse's checked point)
        # coast towns on the nearest land pixel of the map (see TOWNS_LEFT_OUT)
        ("Uglegorsk", 142.0381, 49.0784), ("Makarov", 142.7918, 48.6381), ("Okhotsk", 143.2470, 59.3769), ("De-Kastri", 140.7843, 51.4739),
        ("Oktyabrsky", 156.2396, 52.6679), ("Ayan", 138.1724, 56.4515), ("Amderma", 61.6799, 69.7649), ("Ust-Olenyok", 119.8142, 72.9888),
        ("Tilichiki", 166.0530, 60.4291),
    ],
    "peak": [  # peaks and volcanoes, from Muse's checked list and general knowledge
        ("Kronotsky", 160.5382, 54.7523, 3528), ("Shiveluch", 161.36, 56.65, 3283), ("Tolbachik", 160.33, 55.83, 3682),
        ("Ichinsky", 157.73, 55.68, 3621), ("Avachinsky", 158.83, 53.26, 2741), ("Mutnovsky", 158.20, 52.45, 2323),
        ("Mongun-Taiga", 90.1196, 50.2796, 3976), ("Manaraga", 59.75, 65.04, 1662),
        # Natural Earth's own, under the names a driver's map uses (its points and heights; Belukha's height Muse's)
        ("Klyuchevskaya Sopka", 160.64, 56.06, 4750), ("Koryaksky", 158.71, 53.32, 3456), ("Khuvkhoitun", 160.6769, 57.9213, 2616),
        ("Mount Chen", 141.8048, 65.2848, 2690), ("Konzhakovsky Kamen", 59.1, 59.6, 1569),
        ("Mount Lopatin", 143.1417, 50.8518, 1609), ("Ledyanaya", 171.1699, 61.8896, 2453), ("Mus-Khaya", 140.941, 62.6045, 2959),
        ("Korolenko", 115.0, 58.3, 1647), ("Burin-Shibertui", 109.983, 49.7, 2519),
        ("Skalisty Golets", 119.1, 56.4, 2467), ("Inyaptuk", 111.647, 56.3562, 2641), ("Grandiozny", 96.0045, 53.8957, 2891),
        ("Munku-Sardyk", 100.617, 51.716, 3491), ("Alaid", 155.5649, 50.8611, 2339), ("Khüiten Peak", 87.8194, 49.1463, 4374),
        ("Pik BAM", 117.5048, 56.8774, 3072), ("Tardoki-Yani", 138.0, 48.9, 2090), ("Pobeda", 146.0, 65.2, 3003),
        ("Mount Kamen", 95.0789, 69.1338, 1701), ("Chersky Peak", 108.7065, 55.0393, 2588), ("Narodnaya", 60.1139, 65.0359, 1895),
        ("Yamantau", 58.1041, 54.2553, 1638), ("Belukha", 86.6, 49.8, 4509),
    ],
    "landmark": [
        # crossings (from Muse's checked crossings list): summer ferries and winter ice roads over the big rivers
        ("Lena ferry and ice road", 129.75, 62.03), ("Lena Bridge works", 129.6679, 61.7985), ("Salekhard-Labytnangi ferry and ice road", 66.6, 66.533),
        ("Olkhon ferry", 106.86, 52.97), ("Kuanda bridge", 116.13, 56.33), ("Seminsky Pass", 85.60, 51.05), ("Chike-Taman Pass", 86.30, 50.65),
        ("Kosh-Agach-Tashanta", 89.21, 49.70), ("Kyakhta-Altanbulag", 106.47, 50.33), ("Zabaykalsk-Manzhouli", 117.40, 49.62),
        ("Blagoveshchensk-Heihe Bridge", 127.47, 50.24), ("Vanino-Kholmsk ferry", 140.27, 49.08),
        # sights and wild places (Baikal, the Valley of Geysers, the Lena Pillars, Putorana and Yamal from Muse's wild places)
        ("Valley of Geysers", 160.139, 54.431), ("Lena Pillars", 127.585, 61.146), ("Yamal crater", 68.370, 69.971),
        ("Uzon Caldera", 159.97, 54.50), ("Stolby", 92.75, 55.93), ("Kodar glaciers", 117.75, 56.95),
        ("Ergaki", 93.33, 52.83), ("Shaman Rock", 107.3388, 53.2042), ("Pole of Cold", 142.77, 63.46), ("Batagaika crater", 134.77, 67.58),
        # the beach (Muse's checked list: black volcanic sand)
        ("Khalaktyrsky Beach", 158.8164, 52.9653),
    ],
    "desert": [  # the dune fields, set over the middle of the sand
        ("Chara Sands", 118.13, 56.84), ("Vilyuy tukulans", 122.3, 63.96), ("Lena tukulans", 125.6, 63.61),
    ],
    "range": [  # set over the middle of each range (Verkhoyansk, Stanovoy and the Urals from Muse's checked list)
        ("Altai Mountains", 87.5, 50.5), ("Kodar Range", 117.6, 56.9), ("Barguzin Range", 110.0, 54.3), ("Baikal Range", 107.5, 54.8),
        ("Khamar-Daban", 104.0, 51.3), ("Sikhote-Alin", 137.5, 48.6), ("Kuznetsk Alatau", 88.5, 54.5), ("Salair Ridge", 85.5, 54.2),
        ("Byrranga Mountains", 102.0142, 75.5009), ("Polar Urals", 66.0, 67.5), ("Anyuy Range", 165.0, 67.5), ("Sette-Daban", 137.5, 61.0),
        ("Ulakhan-Bom", 136.5, 64.2), ("Dzhugdzhur", 137.1, 56.9), ("Tukuringra Range", 126.5, 54.4), ("Patom Highlands", 116.0, 58.5),
        ("Vitim Plateau", 113.5, 53.5), ("Olyokma-Chara Plateau", 119.5, 57.6), ("Sangilen", 96.5, 50.3),
    ],
    "country": [
        ("Kulunda Steppe", 79.5, 52.6), ("Baraba Steppe", 78.5, 55.3), ("Vasyugan Swamp", 79.5, 57.5), ("Kuznetsk Basin", 86.8, 54.3),
        ("Minusinsk Basin", 91.5, 53.4), ("Tunka Valley", 101.5, 51.75), ("Barguzin Valley", 110.0, 53.8), ("Chara Valley", 118.0, 56.7),
        ("Central Yakutian Lowland", 125.0, 63.0), ("Yana-Indigirka Lowland", 145.0, 70.5), ("Oymyakon Plateau", 143.0, 63.5),
        ("Lena Plateau", 113.0029, 60.0047), ("Vilyuy Plateau", 108.0, 65.5), ("Anadyr Lowland", 173.0, 64.5), ("Yugra", 70.0, 62.0),
        ("Ukok Plateau", 87.6, 49.3), ("Chuya Steppe", 88.4, 50.1), ("Daurian Steppe", 116.5, 50.4), ("Zeya-Bureya Plain", 128.5, 50.8),
        ("Hulunbuir Grassland", 119.5, 49.3), ("Great Lakes Depression", 93.5, 49.0), ("Darkhad Valley", 99.4, 51.3),
    ],
    "cape": [  # capes Natural Earth leaves out
        ("Cape Kronotsky", 162.1, 54.75), ("Cape Shipunsky", 160.0016, 53.1059), ("Cape Kamchatsky", 163.2837, 56.1492), ("Cape Billings", 175.75, 69.88),
        ("Cape Shelagsky", 170.6, 70.1), ("Cape Svyatoy Nos", 140.7103, 72.8635),
    ],
    "island": [
        ("Olkhon Island", 107.35, 53.15), ("Wrangel Island", 179.0, 71.2), ("Shumshu", 156.35, 50.75), ("Atlasov Island", 155.55, 50.86),
        ("Medny Island", 167.7, 54.7), ("Sibiryakov Island", 79.2, 72.8), ("Lyakhov Islands", 141.3, 73.6), ("Attu", 173.0, 52.9),
        ("Kiska", 177.5, 51.98), ("Faddeyevsky Island", 144.5, 75.4), ("Bennett Island", 149.0, 76.7),
    ],
    "sea": [
        ("Taz Estuary", 77.5821, 67.9958), ("Baydaratskaya Bay", 67.5, 69.0), ("Penzhina Bay", 162.9735, 61.8047), ("Gizhiga Bay", 159.0, 61.5),
        ("Anadyr Gulf", 178.8107, 63.6027), ("Avacha Bay", 158.6, 52.95), ("Bering Sea", 172.0, 58.0), ("Pacific Ocean", 165.0, 50.0),
        ("Barguzin Bay", 108.9732, 53.4963), ("Chivyrkuy Bay", 109.1, 53.75), ("Maloye More", 106.892, 53.1358), ("Lake Kanas", 87.03, 48.80),
        ("Lake Labynkyr", 143.5754, 62.5017), ("Kara Gates", 58.1, 70.4), ("Kurile Lake", 157.08, 51.45),
    ],
}
