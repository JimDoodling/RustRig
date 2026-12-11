"""The East Asia pack's names: the hand lists the names step (names.py) is told. Natural Earth has the cities, big
rivers, lakes, seas, ranges and the highest peaks; GeoNames (cities.json) has the towns of the countries the pack
names (see COUNTRIES: China, Mongolia, the two Koreas, Taiwan, Hong Kong and Macau). Here are put in the big towns
of Russia's south, Japan's west, Bengal and the Indian north-east, Bangladesh, Bhutan, northern Myanmar, Laos,
Thailand and Vietnam, and Luzon's north tip, which are other packs' country; the border and route towns; the
passes, crossings, peaks, ranges, deserts, country, capes, islands, seas, beaches and sights a driver would look for.
Capitals, peaks, deserts, hub towns, crossings, beaches, dune fields and wild places are from Muse's lists of
2026-12-08 and 2026-12-10 as the critics checked them (two rounds); the rest are from general knowledge, good to a
few kilometres. Checked against the heights and the land cover by check_names_on_land.py.

Spelling: the English spelling a driver's map and the road signs use: pinyin for China (Xi'an, Hohhot, Ürümqi's
neighbours), with its tone marks and the county seats' "Chengguanzhen" left off (GeoNames gives Gushi Chengguanzhen
for Gushi); the Revised Romanization for South Korea (Gimhae, Taebaek: GeoNames gives some towns in the colonial
Japanese reading or McCune-Reischauer); McCune-Reischauer without its marks for North Korea (Hamhung, Sinuiju, as
the maps have them); Mongolia's own (Ölgii, Sükhbaatar), as GeoNames has it, but for the aimag centres, which are
spelt as the road signs and maps spell them (Dalanzadgad, Uliastai, Sainshand). Disputed places (the Paektu or
Changbai mountain, the sea between Korea and Japan, the islands both claim, Arunachal, Aksai Chin) are named as
places without taking a side, or not named: the map names no countries."""
import re
import unicodedata

CAPITALS = {"Admin-0 capital"}
NAMES_LEFT_OUT = {  # Natural Earth's names in the box that are not this map's to show, or that the hand lists put better
    "INDOCHINA PENINSULA",  # set on the box's south edge, and a subcontinent
    # peaks whose Natural Earth spelling or point is not a driver's (names.py's peaks() takes no notice of RENAMED): put in by hand
    "Kanchenjunga", "Gangkar Punsum", "Nyainqentanglha Feng", "Yu Shan", "Fan Si Pan", "Paektu-san", "Halla-san", "Sorak-san",
    "Chiri-san", "Tergun Bogd", "Bogda Feng", "Laotzyunshan", "Gora Munku-Sardyk", "Gora Burun-Shibertuy", "Dund Sayhni Nuru",
    "Paishidin",
}


class _LeftOut(set):
    """TOWNS_LEFT_OUT, which also leaves out GeoNames' entries that are not towns: Shenzhen's and Tianjin's housing
    estates, parks, gates and science parks, roads, farms and works brigades."""

    NOT_TOWNS = re.compile(r"Residential|\b[Gg]ate\b|\bPark\b|\bEstate\b|\(Estate\)|\bGarden\b|Community|\bSquare\b|Centre|Center|Bay Area|Eco-city|"
                           r"Science|yuan qu|Keji yuan|Chi Yuan$|Neighborhood|Xilu$|Beilu$|Donglu$|Nanlu$|Nongchang$|Gongye$|Jiangong$|Dadui$|Qidui$|"
                           r"Lutiankuang|, Shenzhen$|[Ss]hequ$")

    def __contains__(self, name):
        return set.__contains__(self, name) or bool(self.NOT_TOWNS.search(name))


TOWNS_LEFT_OUT = _LeftOut({
    "Gold tai", "Samsung Renjia", "Shangwei Yuanxin", "Ouzhou chengshi", "Happy Harbour", "Mangrove Bay", "Dachang Shandao",
    "Nossa Senhora de Fátima", "Santo António", "São Lourenço", "São Lázaro", "Sé",  # Macau's parishes: Macau is named
})
TOWNS_FIRST = (  # towns shown first after Natural Earth's, best known first: the hand list's big towns of the neighbours,
    # and the border, route and desert towns of the overland routes, which GeoNames' crowd of villages would otherwise
    # push in until the map is zoomed close
    "Kolkata", "Dhaka", "Hanoi", "Fukuoka", "Hiroshima", "Irkutsk", "Vladivostok", "Chittagong", "Mandalay", "Naypyidaw",
    "Guwahati", "Ulan-Ude", "Chita", "Blagoveshchensk", "Haiphong", "Chiang Mai", "Thimphu", "Luang Prabang", "Kitakyushu",
    "Kagoshima", "Naha", "Abakan", "Kyzyl", "Shillong", "Imphal", "Siliguri", "Sylhet", "Rajshahi", "Khulna",
    "Myitkyina", "Lashio", "Ussuriysk", "Nakhodka", "Birobidzhan",
    "Zamyn-Üüd", "Zabaykalsk", "Kyakhta", "Kosh-Agach", "Tashanta", "Ejin", "Lenghu", "Mohe", "Fuyuan", "Lao Cai", "Mong Cai", "Muse",
    "Tachileik", "Mae Sai", "Boten", "Moreh", "Tamu", "Benapole", "Phuentsholing", "Tawang", "Gangtok", "Darjeeling", "Sa Pa",
    "Dien Bien Phu", "Phonsavan", "Vang Vieng", "Kengtung", "Putao", "Teknaf", "Cox's Bazar", "Laoag", "Basco",
)
CREEKS = set()
RENAMED = {
    # towns and cities: Natural Earth's and GeoNames' spellings, as a driver's map has them
    "Shenyeng": "Shenyang", "Xian": "Xi'an", "Mudangiang": "Mudanjiang", "Yingkow": "Yingkou", "Zhaotang": "Zhaotong",
    "Jian": "Ji'an", "Huaiyin": "Huai'an", "Taian": "Tai'an", "Yaan": "Ya'an", "Daan": "Da'an", "Fuan": "Fu'an", "Ningan": "Ning'an",
    "Qingan": "Qing'an", "Yian": "Yi'an", "Nongan": "Nong'an", "Maanshan": "Ma'anshan", "Xiangtai": "Xingtai", "Ninde": "Ningde",
    "Jianmen": "Tianmen", "Jiaojing": "Jiaojiang", "Buizhou": "Binzhou", "Zicheng": "Yidu", "Puqi": "Chibi", "Jinxi": "Huludao",
    "Lianxian": "Lianzhou", "Orongen Zizhiqi": "Alihe", "Oroqen Zizhiqi": "Alihe", "Alxa Zuoqi": "Bayanhot", "Bayan Hot": "Bayanhot",
    "Bairin Zuoqi": "Lindong", "Hanggin Houqi": "Shanba", "Jyekundo": "Yushu", "Nagchu": "Nagqu", "Xigaze": "Shigatse", "Xigazê": "Shigatse",
    "Gyangze": "Gyantse", "Rongzhag": "Danba", "Dalain Hob": "Ejin", "Bingtuan Sanshiliu Tuan": "Milan", "Mianzhu, Deyang, Sichuan": "Mianzhu",
    "Hyeson": "Hyesan", "Songnam": "Seongnam", "Douliou": "Douliu", "Chang-hua": "Changhua",
    # Mongolia: the aimag centres and the border towns, as the road signs spell them
    "Ulan Bator": "Ulaanbaatar", "Dalandzadgad": "Dalanzadgad", "Olgiy": "Ölgii", "Suchboatar": "Sükhbaatar", "Sühbaatar": "Sükhbaatar",
    "Uliastay": "Uliastai", "Dund-Us": "Khovd", "Buyant-Uhaa": "Sainshand", "Saynshand": "Sainshand", "Choyr": "Choir",
    "Zamiin Uud": "Zamyn-Üüd", "Arvayheer": "Arvaikheer", "Bayanhongor": "Bayankhongor", "Darhan": "Darkhan", "Dzuunmod": "Zuunmod",
    "Dzüünharaa": "Züünkharaa", "Dzüünkharaa": "Züünkharaa", "Nalayh": "Nalaikh", "Halhgol": "Khalkhgol", "Ereencav": "Ereentsav",
    "Undurkhaan": "Öndörkhaan", "Undur Sume": "Öndör Süm",
    # South Korea: the colonial Japanese readings and McCune-Reischauer spellings GeoNames gives, in the Revised Romanization
    "Neietsu": "Yeongwol", "Eisen": "Yeongcheon", "Jenzan": "Seonsan", "Santyoku": "Samcheok", "Nangen": "Namwon", "Kinzan": "Geumsan",
    "Kyosai": "Geoje", "Kwangyang": "Gwangyang", "Chinju": "Jinju", "Kimhae": "Gimhae", "Kimje": "Gimje", "Koch'ang": "Gochang",
    "Chinch'ŏn": "Jincheon", "Kunwi": "Gunwi", "Kurye": "Gurye", "Koesan": "Goesan", "Hongch’ŏn": "Hongcheon", "Wŏnju": "Wonju",
    "Yangp'yŏng": "Yangpyeong", "T’aebaek": "Taebaek", "Naesŏ": "Naeseo", "Hwawŏn": "Hwawon", "Yŏnmu": "Yeonmu", "Cheongsong gun": "Cheongsong",
    "Jeju City": "Jeju", "Donghae City": "Donghae", "Hualien City": "Hualien", "Chiayi City": "Chiayi", "Wenshan City": "Wenshan",
    "Zhu Cheng City": "Zhucheng", "Shangqi Village": "Shangqi", "Xikou Village": "Xikou", "Chentian Village": "Chentian", "Lingzhi Town": "Lingzhi",
    "Shajing Town": "Shajing", "Fangda Town": "Fangda", "Xihai Town": "Xihai",
    # ranges, deserts and country (after names.py has spelt them out)
    "Hentiyn Mountains": "Khentii Mountains", "Hangayn Mountains": "Khangai Mountains", "Bureinskiy Range": "Bureya Range",
    "Yam Alin' Range": "Yam-Alin Range", "Abakanskiy Range": "Abakan Range", "Quilian Mountains": "Qilian Mountains",
    "Altay Mountains": "Altai Mountains", "Plateau of Tibet": "Tibetan Plateau", "Yungui Plateau": "Yunnan-Guizhou Plateau",
    "Tsangpo Gorge": "Yarlung Tsangpo Gorge", "Yangtze Gorges": "Three Gorges", "Mu Us Desert": "Mu Us Sandy Land",
    # islands, capes and seas
    "Cheju Island": "Jeju Island", "Korea": "Korean Peninsula", "Kyüshü": "Kyushu", "Ryükyü Islands": "Ryukyu Islands",
    "Sakishima Is.": "Sakishima Islands", "Daitö Islands": "Daito Islands", "Babuyan Is.": "Babuyan Islands", "Oki Is.": "Oki Islands",
    "Ösumi Is.": "Osumi Islands", "Inner Sea": "Seto Inland Sea", "Bo Hai": "Bohai Sea",
    # lakes and reservoirs (names.py's lakes() takes no notice of NAMES_LEFT_OUT, only of this)
    "Qinghai Hu": "Qinghai Lake", "Hulun Nuur": "Hulun Lake", "Khövsgöl Nuur": "Lake Khövsgöl", "Uvs Nuur": "Uvs Lake", "Khyargas Nuur": "Khyargas Lake",
    "Har Us Nuur": "Khar-Us Lake", "Har Nuur": "Khar Lake", "Achit Nuur": "Achit Lake", "Buyr Nuur": "Buir Lake", "Telmen Nuur": "Telmen Lake",
    "Sangiyn Dalay Nuur": "Sangiin Dalai Lake", "Dood-Tsagaan Nuur": "Dood Tsagaan Lake", "Reg Nuur": "Reg Lake", "Hh Nuur": "Khökh Lake",
    "Elsen Nur": "Elsen Lake", "Huiten Nur": "Khüiten Lake", "Qagan Nur": "Chagan Lake", "Dalai Nur": "Dalinor Lake", "Ulansuhai Nur": "Ulansuhai Lake",
    "Ulgain Gobi": "Ulgain Lake", "Tai Hu": "Lake Tai", "Poyang Hu": "Poyang Lake", "Dongting Hu": "Dongting Lake", "Chao Hu": "Chao Lake",
    "Hongze Hu": "Hongze Lake", "Gaoyou Hu": "Gaoyou Lake", "Luoma Hu": "Luoma Lake", "Weishan Hu": "Weishan Lake", "Dongping Hu": "Dongping Lake",
    "Hong Hu": "Honghu Lake", "Liangzi Hu": "Liangzi Lake", "Long Hu": "Long Lake", "Ge Hu": "Ge Lake", "Po Hu": "Po Lake",
    "Wuchang Hu": "Wuchang Lake", "Huangtang Hu": "Huangtang Lake", "Shijiu Hu": "Shijiu Lake", "Daguan Hu": "Daguan Lake", "Songhua Hu": "Songhua Lake",
    "Danjiangkou Shuiku": "Danjiangkou Reservoir", "Xinanjiang Shuiku": "Qiandao Lake", "Xinfengjiang Shuiku": "Xinfengjiang Reservoir",
    "Guanting Shuiku": "Guanting Reservoir", "Baidagang Shuiku": "Beidagang Reservoir", "Nam Co": "Namtso", "Yamzho Yumco": "Yamdrok Tso",
    "Aqqikkol Hu": "Aqqikkol Lake", "Ayakkum Hu": "Ayakkum Lake", "Gyaring Hu": "Gyaring Lake", "Ngoring Hu": "Ngoring Lake",
    "Hoh Xil Hu": "Hoh Xil Lake", "Hoh Sai Hu": "Hoh Sai Lake", "Gas Hu": "Gas Lake", "Yueliang Pao": "Yueliang Lake",
    "Ozero Gusinoye": "Lake Gusinoye", "Ozero Arakhley": "Lake Arakhley", "Ozero Bolshaya Kharga": "Lake Bolshaya Kharga",
    "Ozero Bolshoye Yeravnoye": "Lake Bolshoye Yeravnoye", "Ozero Irgen": "Lake Irgen", "Ozero Isinginskoye": "Lake Isinga",
    # rivers (a name here is used as it stands: no "River" is put after it. Herlen and Orhon are towns too, so are left as they are)
    "Chang Jiang": "Yangtze River", "Yangtze": "Yangtze River", "Huang": "Yellow River", "Heilong Jiang": "Amur River", "Amur": "Amur River",
    "Hong": "Red River", "Lancang": "Mekong River", "Nu": "Salween River", "Salween": "Salween River", "Yarlung": "Yarlung Tsangpo",
    "Dihang": "Siang River", "Luhit": "Lohit River", "Argun’": "Argun River", "Di’er Songhua": "Second Songhua River",
    "Song’acha": "Songacha River", "Tao’er": "Tao'er River", "Za’gya": "Zagya Zangbo", "Zayü": "Zayu River", "Cả": "Ca River",
    "Bol’shoy Yenisey": "Bolshoy Yenisey River", "Malyy Yenisey": "Maly Yenisey River", "Verkhniy Yenisey": "Upper Yenisey River",
    "Mytinge": "Myitnge River", "Mytitha": "Myittha River", "Sittong": "Sittaung River", "Ayeyarwady": "Irrawaddy River",
    "Ideriyn": "Ider River", "Shishhid Gol": "Shishged River", "Tista": "Teesta River", "Za": "Za Qu", "Zi": "Zi Qu", "Dam": "Dam Qu",
}


class _Spelt(dict):
    """RENAMED, which also spells a town the way a driver's map does when GeoNames gives it otherwise: Chinese with
    pinyin's tone marks (Báigōng, Yùmén) without them, and with the syllable mark as a plain apostrophe (Xi’an as
    Xi'an); Tibetan pinyin's ê plain (Dêqên as Deqen); a county seat without "Chengguanzhen" (the county town: Gushi
    Chengguanzhen is Gushi), a town without "Zhen", "Qu" or "County" after it; North Korean
    McCune-Reischauer without its breves and aspiration marks (Hamhŭng, Ch’ŏngjin as Hamhung, Chongjin), and a Korean
    town without "-si", "-gun" or "-ŭp" after it. Only `get` does this, which is how names.py looks up towns, regions
    and lakes; rivers are looked up by key alone."""

    KOREAN = set("ŏŭŎŬ")
    MARKS = set("āáǎàēéěèīíǐìōóǒòūúǔùǖǘǚǜĀÁǍÀĒÉĚÈĪÍǏÌŌÓǑÒŪÚǓÙêÊĭ’") | KOREAN
    KEEP = {"\u0308"}  # the diaeresis: Lüshun, Ölgii
    SUFFIXES = re.compile(r"( Chengguanzhen| Chengxiangzhen| Fuchengzhen| Zhen| Jiedao| Qu| County|-si|-gun| gun|-ŭp|-up|"
                          r"-nodongjagu|-rodongjagu| Il-tong| 1-tong)$")

    TOWNS_ONLY = {"Luan": "Lu'an"}  # Natural Earth's Lu'an (Anhui), whose name is also the Luan river's: rivers are looked up by key

    def get(self, name, default=None):
        if name in self:
            return self[name]
        if name in self.TOWNS_ONLY:
            return self.TOWNS_ONLY[name]
        spelt = name
        if any(mark in self.MARKS for mark in spelt):
            korean = any(mark in self.KOREAN for mark in spelt)
            letters = list(spelt)
            for n, letter in enumerate(letters):  # the apostrophe: McCune-Reischauer's aspiration mark goes, pinyin's syllable mark stays
                if letter in "’'":
                    letters[n] = "" if korean or (n and letters[n - 1].lower() in "ptkh") else "'"
            spelt = "".join(letters)
            spelt = unicodedata.normalize("NFC", "".join(c for c in unicodedata.normalize("NFD", spelt) if not unicodedata.combining(c) or c in self.KEEP))
        spelt = self.SUFFIXES.sub("", spelt) or spelt
        if spelt != name:
            return self[spelt] if spelt in self else spelt
        return default


RENAMED = _Spelt(RENAMED)
OTHER_KIND = {"Korea": "cape", "Ganges Delta": "country"}
BIG_WATERS = {}

# name, longitude, latitude (and for a peak, metres)
BY_HAND = {
    "town": [  # the neighbours' big towns, and the border, route and desert towns GeoNames leaves out
        # Russia: Baikal, Tuva, Khakassia, Transbaikalia, the Amur and Primorye
        ("Irkutsk", 104.28, 52.29), ("Angarsk", 103.89, 52.54), ("Usolye-Sibirskoye", 103.65, 52.75), ("Cheremkhovo", 103.07, 53.15),
        ("Zima", 102.05, 53.92), ("Slyudyanka", 103.70, 51.66), ("Baikalsk", 104.15, 51.52), ("Arshan", 102.42, 51.92), ("Mondy", 100.96, 51.67),
        ("Ulan-Ude", 107.60, 51.83), ("Kyakhta", 106.45, 50.35), ("Gusinoozyorsk", 106.50, 51.28), ("Zakamensk", 102.944, 50.358),
        ("Ust-Barguzin", 109.02, 53.42), ("Petrovsk-Zabaykalsky", 108.84, 51.27), ("Khilok", 110.47, 51.36),
        ("Chita", 113.50, 52.03), ("Aginskoye", 114.53, 51.10), ("Borzya", 116.52, 50.39), ("Zabaykalsk", 117.32, 49.64),
        ("Krasnokamensk", 118.03, 50.10), ("Nerchinsk", 116.52, 51.98), ("Shilka", 115.99, 51.85), ("Sretensk", 117.71, 52.24),
        ("Mogocha", 119.77, 53.73), ("Skovorodino", 123.92, 53.98), ("Zeya", 127.26, 53.74), ("Shimanovsk", 127.68, 52.00),
        ("Svobodny", 128.12, 51.38), ("Belogorsk", 128.47, 50.92), ("Blagoveshchensk", 127.53, 50.27), ("Obluchye", 131.05, 49.00),
        ("Birobidzhan", 132.93, 48.79), ("Bikin", 134.27, 46.82), ("Luchegorsk", 134.20, 46.48), ("Dalnerechensk", 133.73, 45.93),
        ("Lesozavodsk", 133.40, 45.48), ("Spassk-Dalny", 132.82, 44.60), ("Arsenyev", 133.27, 44.16), ("Ussuriysk", 131.95, 43.80),
        ("Vladivostok", 131.8853, 43.115), ("Artyom", 132.18, 43.36), ("Bolshoy Kamen", 132.35, 43.11), ("Nakhodka", 132.87, 42.82),
        ("Partizansk", 133.13, 43.13), ("Slavyanka", 131.38, 42.86), ("Kraskino", 130.79, 42.71),
        ("Kyzyl", 94.45, 51.72), ("Chadan", 91.58, 51.28), ("Ak-Dovurak", 90.60, 51.18), ("Shagonar", 92.92, 51.53), ("Erzin", 95.16, 50.26),
        ("Turan", 93.92, 52.15), ("Abakan", 91.44, 53.72), ("Minusinsk", 91.69, 53.71), ("Chernogorsk", 91.30, 53.82),
        ("Sayanogorsk", 91.40, 53.10), ("Abaza", 90.10, 52.65), ("Kosh-Agach", 88.67, 50.00), ("Tashanta", 89.22, 49.699),
        # Japan's western edge (the Japan pack's country)
        ("Fukuoka", 130.40, 33.59), ("Kitakyushu", 130.88, 33.88), ("Shimonoseki", 130.94, 33.96), ("Nagasaki", 129.87, 32.75),
        ("Sasebo", 129.725, 33.175), ("Kumamoto", 130.71, 32.80), ("Kagoshima", 130.56, 31.60), ("Oita", 131.61, 33.24),
        ("Miyazaki", 131.42, 31.91), ("Hiroshima", 132.46, 34.39), ("Yamaguchi", 131.47, 34.18), ("Okayama", 133.92, 34.66),
        ("Himeji", 134.69, 34.82), ("Matsue", 133.05, 35.47), ("Tottori", 134.24, 35.50), ("Matsuyama", 132.77, 33.84),
        ("Kochi", 133.53, 33.56), ("Takamatsu", 134.05, 34.34), ("Tokushima", 134.55, 34.07), ("Naha", 127.68, 26.21), ("Ishigaki", 124.16, 24.34),
        # Vietnam's north
        ("Hanoi", 105.85, 21.03), ("Haiphong", 106.68, 20.86), ("Ha Long", 107.08, 20.95), ("Mong Cai", 107.97, 21.52),
        ("Lang Son", 106.758, 21.853), ("Cao Bang", 106.257, 22.666), ("Ha Giang", 104.98, 22.82), ("Lao Cai", 103.97, 22.49),
        ("Sa Pa", 103.84, 22.34), ("Lai Chau", 103.46, 22.40), ("Dien Bien Phu", 103.02, 21.39), ("Son La", 103.91, 21.33),
        ("Yen Bai", 104.87, 21.72), ("Tuyen Quang", 105.22, 21.82), ("Thai Nguyen", 105.84, 21.59), ("Viet Tri", 105.40, 21.32),
        ("Hoa Binh", 105.34, 20.81), ("Bac Giang", 106.19, 21.27), ("Hai Duong", 106.33, 20.94), ("Nam Dinh", 106.17, 20.42),
        ("Ninh Binh", 105.97, 20.25), ("Thanh Hoa", 105.78, 19.81), ("Vinh", 105.69, 18.68), ("Ha Tinh", 105.90, 18.34),
        # Laos's north
        ("Luang Prabang", 102.1347, 19.89), ("Vang Vieng", 102.4494, 18.9267), ("Phonsavan", 103.22, 19.45), ("Luang Namtha", 101.40, 20.95),
        ("Oudomxay", 101.98, 20.69), ("Boten", 101.67, 21.19), ("Houayxay", 100.41, 20.28), ("Sam Neua", 104.05, 20.41),
        ("Phongsali", 102.10, 21.68), ("Muang Khua", 102.52, 21.08), ("Nong Khiaw", 102.61, 20.57), ("Sainyabuli", 101.71, 19.25),
        ("Pak Beng", 101.13, 19.90), ("Paksan", 103.66, 18.39),
        # Thailand's north
        ("Chiang Mai", 98.99, 18.79), ("Chiang Rai", 99.83, 19.91), ("Mae Sai", 99.876, 20.428), ("Chiang Saen", 100.08, 20.27),
        ("Chiang Khong", 100.402, 20.255), ("Pai", 98.44, 19.36), ("Mae Hong Son", 97.97, 19.30), ("Fang", 99.21, 19.92),
        ("Lampang", 99.49, 18.29), ("Lamphun", 99.01, 18.58), ("Phayao", 99.90, 19.17), ("Nan", 100.78, 18.78), ("Phrae", 100.14, 18.14),
        # Myanmar's north and east
        ("Mandalay", 96.0844, 21.9831), ("Naypyidaw", 96.115, 19.7475), ("Myitkyina", 97.39, 25.38), ("Bhamo", 97.24, 24.27),
        ("Lashio", 97.75, 22.93), ("Muse", 97.90, 23.99), ("Hsipaw", 97.30, 22.62), ("Pyin Oo Lwin", 96.47, 22.03), ("Mogok", 96.51, 22.92),
        ("Taunggyi", 97.04, 20.78), ("Kalaw", 96.56, 20.63), ("Nyaungshwe", 96.93, 20.66), ("Loikaw", 97.21, 19.67), ("Kengtung", 99.598, 21.284),
        ("Tachileik", 99.884, 20.452), ("Monywa", 95.13, 22.11), ("Sagaing", 95.98, 21.88), ("Shwebo", 95.70, 22.57), ("Meiktila", 95.86, 20.88),
        ("Nyaung-U", 94.92, 21.19), ("Pakokku", 95.09, 21.33), ("Magway", 94.93, 20.15), ("Taungoo", 96.43, 18.94), ("Kalay", 94.03, 23.19),
        ("Tamu", 94.31, 24.22), ("Homalin", 94.91, 24.87), ("Putao", 97.40, 27.33), ("Hakha", 93.61, 22.64), ("Falam", 93.68, 22.91),
        ("Sittwe", 92.90, 20.15), ("Mrauk U", 93.19, 20.59), ("Kyaukphyu", 93.55, 19.43), ("Thandwe", 94.37, 18.46),
        # Bengal and the Indian north-east
        ("Kolkata", 88.36, 22.57), ("Haldia", 88.06, 22.06), ("Krishnanagar", 88.50, 23.40), ("Baharampur", 88.25, 24.10), ("Malda", 88.14, 25.00),
        ("Raiganj", 88.12, 25.62), ("Siliguri", 88.43, 26.73), ("Darjeeling", 88.26, 27.04), ("Kalimpong", 88.47, 27.06), ("Gangtok", 88.61, 27.33),
        ("Jalpaiguri", 88.72, 26.52), ("Cooch Behar", 89.45, 26.32), ("Alipurduar", 89.53, 26.49), ("Guwahati", 91.74, 26.14),
        ("Shillong", 91.88, 25.58), ("Cherrapunji", 91.73, 25.27), ("Tezpur", 92.80, 26.63), ("Jorhat", 94.20, 26.75), ("Dibrugarh", 94.91, 27.48),
        ("Tinsukia", 95.36, 27.49), ("Dimapur", 93.73, 25.91), ("Kohima", 94.11, 25.67), ("Imphal", 93.94, 24.82), ("Moreh", 94.30, 24.25),
        ("Aizawl", 92.72, 23.73), ("Agartala", 91.28, 23.83), ("Silchar", 92.80, 24.83), ("Itanagar", 93.62, 27.08), ("Tawang", 91.86, 27.59),
        ("Bomdila", 92.42, 27.26), ("Dirang", 92.24, 27.36), ("Ziro", 93.83, 27.54), ("Pasighat", 95.33, 28.07), ("Aalo", 94.80, 28.17),
        ("Tezu", 96.16, 27.92),
        # Bangladesh
        ("Dhaka", 90.3889, 23.7644), ("Chittagong", 91.83, 22.33), ("Khulna", 89.55, 22.82), ("Rajshahi", 88.60, 24.37), ("Sylhet", 91.87, 24.90),
        ("Rangpur", 89.25, 25.75), ("Mymensingh", 90.40, 24.75), ("Comilla", 91.18, 23.46), ("Barisal", 90.37, 22.70), ("Bogra", 89.37, 24.85),
        ("Dinajpur", 88.64, 25.63), ("Jessore", 89.21, 23.17), ("Benapole", 88.90, 23.04), ("Cox's Bazar", 91.98, 21.43), ("Teknaf", 92.30, 20.86),
        ("Rangamati", 92.197, 22.65), ("Bandarban", 92.22, 22.20), ("Srimangal", 91.73, 24.31), ("Tangail", 89.92, 24.25), ("Pabna", 89.24, 24.00),
        ("Kuakata", 90.12, 21.82), ("Mongla", 89.60, 22.48), ("Narayanganj", 90.50, 23.62),
        # Bhutan
        ("Thimphu", 89.6361, 27.4722), ("Paro", 89.42, 27.43), ("Punakha", 89.86, 27.59), ("Phuentsholing", 89.39, 26.85),
        ("Wangdue Phodrang", 89.90, 27.49), ("Trongsa", 90.50, 27.50), ("Jakar", 90.75, 27.55), ("Mongar", 91.24, 27.27),
        ("Trashigang", 91.55, 27.33), ("Gelephu", 90.50, 26.88), ("Samdrup Jongkhar", 91.50, 26.80), ("Haa", 89.28, 27.37),
        # Luzon's north tip and the Batanes
        ("Laoag", 120.59, 18.20), ("Pagudpud", 120.899, 18.57), ("Claveria", 121.08, 18.61), ("Aparri", 121.64, 18.36), ("Basco", 121.97, 20.45),
        # China, Mongolia and Korea: route and border towns GeoNames leaves out or puts elsewhere
        ("Lenghu", 93.33, 38.75), ("Mohe", 122.53, 52.97), ("Beiji", 122.35, 53.48), ("Fuyuan", 134.29, 48.36), ("Zamyn-Üüd", 111.90, 43.72),
    ],
    "peak": [  # peaks Natural Earth leaves out, from Muse's checked list and general knowledge
        ("Kula Kangri", 90.6156, 28.2264, 7538), ("Chomolhari", 89.2667, 27.8333, 7326), ("Jannu", 88.0436, 27.6813, 7711),
        ("Mount Tai", 117.1006, 36.2567, 1545), ("Huang Shan", 118.1667, 30.1333, 1864), ("Emei Shan", 103.3328, 29.5203, 3099),
        ("Jade Dragon Snow Mountain", 100.1775, 27.10, 5596), ("Kawagarbo", 98.6833, 28.4333, 6740), ("Mount Heng", 113.733, 39.6746, 2017),
        ("Seoraksan", 128.4656, 38.1194, 1708), ("Jirisan", 127.7306, 35.3369, 1915), ("Hallasan", 126.5333, 33.3617, 1947),
        ("Yushan", 120.9572, 23.47, 3952), ("Fansipan", 103.775, 22.3033, 3147), ("Ikh Bogd", 100.2305, 44.995, 3957),
        # Natural Earth's own, under the names a driver's map uses (its points and heights)
        ("Kangchenjunga", 88.1467, 27.7025, 8586), ("Gangkhar Puensum", 90.46, 28.05, 7570), ("Nyenchen Tanglha", 90.5735, 30.3843, 7162),
        ("Paektu Mountain", 128.0774, 41.9933, 2744), ("Bogda Peak", 88.317, 43.795, 5445), ("Laojun Shan", 99.617, 26.873, 4500),
        ("Munku-Sardyk", 100.617, 51.716, 3491), ("Burin-Shibertui", 109.983, 49.7, 2519), ("Dund Saikhan", 103.775, 43.647, 2825),
        ("Shikengkong", 112.9908, 24.928, 1895),
    ],
    "landmark": [
        # passes and crossings (from Muse's checked crossings list, and general knowledge)
        ("Nathu La", 88.831, 27.3868), ("Moreh-Tamu", 94.3031, 24.2477), ("Bogibeel Bridge", 94.7603, 27.4086), ("Nimati Ghat ferry", 94.21, 26.83),
        ("Benapole-Petrapole", 88.90, 23.04), ("Sela Pass", 92.10, 27.50), ("Erenhot-Zamyn-Üüd", 111.95, 43.69), ("Manzhouli-Zabaykalsk", 117.40, 49.62),
        ("Kyakhta-Altanbulag", 106.47, 50.33), ("Heihe-Blagoveshchensk Bridge", 127.47, 50.24), ("Sino-Korean Friendship Bridge", 124.3908, 40.1100),
        ("Hekou-Lao Cai", 103.96, 22.50), ("Friendship Pass", 106.70, 22.02), ("Mohan-Boten", 101.67, 21.17), ("Ruili-Muse", 97.89, 24.00),
        ("Mae Sai-Tachileik", 99.88, 20.44), ("Tanggula Pass", 91.93, 32.88), ("Kunlun Pass", 94.05, 35.65), ("Mila Pass", 92.33, 29.81),
        ("Zheduo Pass", 101.75, 30.07), ("Qiongzhou Strait ferry", 110.1505, 20.0495),
        # sights and wild places (Khustain Nuruu, Khongoryn Els and Zhangjiajie from Muse's wild places)
        ("Forbidden City", 116.397, 39.917), ("Badaling Great Wall", 116.02, 40.36), ("Mutianyu Great Wall", 116.57, 40.43), ("Shanhaiguan", 119.75, 40.01),
        ("Jiayuguan Fort", 98.22, 39.80), ("Mogao Caves", 94.81, 40.04), ("Crescent Lake", 94.67, 40.09), ("Terracotta Army", 109.27, 34.38),
        ("Yungang Grottoes", 113.13, 40.11), ("Longmen Grottoes", 112.470, 34.5499), ("Leshan Giant Buddha", 103.77, 29.54), ("Potala Palace", 91.1172, 29.6578),
        ("Jiuzhaigou", 103.92, 33.26), ("Huanglong", 103.83, 32.75), ("Zhangjiajie", 110.435, 29.35), ("Li River", 110.42, 25.08),
        ("Stone Forest", 103.33, 24.82), ("Tiger Leaping Gorge", 100.11, 27.19), ("West Lake", 120.14, 30.24), ("Three Gorges Dam", 111.00, 30.82),
        ("Hukou Waterfall", 110.44, 36.14), ("Loulan", 89.92, 40.52), ("Chaka Salt Lake", 99.08, 36.79),
        ("Taroko Gorge", 121.62, 24.16), ("Alishan", 120.80, 23.51), ("Kenting", 120.80, 21.95),
        ("Panmunjom", 126.677, 37.956), ("Bulguksa", 129.33, 35.79), ("Seongsan Ilchulbong", 126.94, 33.46),
        ("Khustain Nuruu", 105.878, 47.765), ("Erdene Zuu", 102.84, 47.20), ("Flaming Cliffs", 103.73, 44.14), ("Yolyn Am", 104.07, 43.49),
        ("Terelj", 107.45, 47.98), ("Chinggis Khaan Statue", 107.53, 47.81), ("Amarbayasgalant", 105.08, 49.48), ("Khorgo volcano", 99.87, 48.17),
        ("Orkhon Waterfall", 101.0, 46.79), ("Mingsha Shan", 94.675111, 40.084553), ("Golden Triangle", 100.08, 20.35), ("Plain of Jars", 103.15, 19.43),
        ("Kaziranga", 93.36, 26.67), ("Tiger's Nest", 89.36, 27.49),
        # beaches (from Muse's checked beach list, and a few from general knowledge)
        ("Yalong Bay Beach", 109.6589, 18.2157), ("Qingdao No.1 Bathing Beach", 120.3444, 36.0554), ("Shamora Beach", 132.1212, 43.1954),
        ("Cox's Bazar Beach", 91.9686, 21.4296), ("Kuakata Beach", 90.12258, 21.8138), ("Beidaihe Beach", 119.4884, 39.8122),
        ("Haeundae Beach", 129.16, 35.159), ("Dameisha Beach", 114.3004, 22.5950),
    ],
    "desert": [  # set over the middle of the sand or the salt
        ("Gobi Desert", 103.43, 42.59), ("Badain Jaran Desert", 102.21, 40.0725), ("Tengger Desert", 104.7, 38.7), ("Kumtag Desert", 92.5, 40.25),
        ("Ulan Buh Desert", 106.4, 40.0), ("Kubuqi Desert", 109.0, 40.25), ("Hunshandake Sandy Land", 115.0, 42.8), ("Horqin Sandy Land", 121.5, 43.2),
        ("Khongoryn Els", 102.25, 43.78), ("Mongol Els", 97.6, 47.65), ("Elsen Tasarkhai", 103.75, 47.33), ("Böörög Deliin Els", 93.6, 50.0),
        ("Lop Nur", 90.4, 40.3), ("Qarhan Salt Lake", 95.0, 36.9), ("Gashun Gobi", 94.5, 41.6), ("Trans-Altai Gobi", 97.0, 43.6),
    ],
    "range": [  # set over the middle of each range
        ("Gobi Altai", 100.5, 45.0), ("Gurvan Saikhan", 103.5, 43.6), ("Taebaek Mountains", 128.9, 37.4), ("Sobaek Mountains", 128.0, 36.4),
        ("Hengduan Mountains", 99.5, 28.5), ("Tanggula Mountains", 91.5, 33.0), ("Bayan Har Mountains", 97.5, 34.4), ("Min Shan", 103.7, 33.0),
        ("Qionglai Mountains", 102.9, 30.8), ("Wuling Mountains", 109.0, 28.5), ("Xuefeng Mountains", 110.5, 27.5), ("Luoxiao Mountains", 114.2, 26.5),
        ("Yan Mountains", 117.5, 40.6), ("Helan Mountains", 105.95, 38.95), ("Liupan Mountains", 106.2, 35.6), ("Sikhote-Alin", 134.3, 45.5),
        ("Zhangguangcai Range", 128.5, 45.0), ("Wanda Mountains", 132.5, 46.3), ("Changbai Mountains", 127.8, 42.2), ("Central Mountain Range", 121.1, 23.6),
        ("Nangnim Mountains", 127.0, 40.5), ("Annamite Range", 104.9, 18.7), ("Hoang Lien Son", 103.9, 22.2), ("Patkai", 95.8, 27.0),
        ("Mishmi Hills", 96.0, 28.3), ("Lushai Hills", 92.9, 23.3), ("Garo Hills", 90.4, 25.5), ("Jaintia Hills", 92.3, 25.4), ("Kachin Hills", 97.0, 26.0),
        ("Khamar-Daban", 104.0, 51.3), ("Yablonovy Range", 113.5, 52.0), ("Bogda Shan", 88.6, 43.6), ("Karlik Tagh", 94.4, 43.0), ("Bei Shan", 97.0, 41.5),
    ],
    "country": [
        ("Hulunbuir Grassland", 119.5, 49.3), ("Xilingol Grassland", 116.0, 44.0), ("Ordos", 109.0, 39.6), ("Hetao Plain", 107.5, 40.85),
        ("Guanzhong Plain", 108.5, 34.4), ("Turpan Depression", 89.5, 42.7), ("Changtang", 89.5, 34.0), ("Pearl River Delta", 113.4, 22.85),
        ("Yangtze Delta", 120.8, 31.3), ("Jianghan Plain", 113.2, 30.4), ("Sanjiang Plain", 132.5, 47.0), ("Red River Delta", 106.3, 20.6),
        ("Great Lakes Depression", 93.5, 49.0), ("Valley of the Lakes", 101.5, 45.3), ("Darkhad Valley", 99.4, 51.3), ("Orkhon Valley", 102.6, 47.2),
        ("Tunka Valley", 101.5, 51.75), ("Minusinsk Basin", 91.5, 53.4), ("Brahmaputra Valley", 93.0, 26.4), ("Shillong Plateau", 91.5, 25.6),
        ("Chittagong Hill Tracts", 92.3, 22.3), ("Sundarbans", 89.2, 22.1), ("Dooars", 89.5, 26.75), ("Arunachal", 94.0, 28.0),
    ],
    "cape": [
        ("Cape Chengshan", 122.70, 37.40), ("Eluanbi", 120.85, 21.90), ("Laotieshan Cape", 121.1335, 38.7309), ("Homigot", 129.57, 36.08),
        ("Fugui Cape", 121.535, 25.30), ("Cape Gamov", 131.2078, 42.5527), ("Cape Ashizuri", 133.01, 32.72), ("Cape Muroto", 134.18, 33.25),
    ],
    "island": [
        ("Chongming Island", 121.6, 31.6), ("Zhoushan Island", 122.1, 30.05), ("Penghu", 119.58, 23.57), ("Kinmen", 118.35, 24.45),
        ("Matsu", 119.95, 26.16), ("Ulleungdo", 130.87, 37.50), ("Geojedo", 128.62, 34.88), ("Ganghwa Island", 126.45, 37.70),
        ("Orchid Island", 121.55, 22.05), ("Green Island", 121.49, 22.66), ("Lantau Island", 113.94, 22.26), ("Hong Kong Island", 114.18, 22.27),
        ("Russky Island", 131.85, 43.0), ("Olkhon Island", 107.35, 53.15), ("Weizhou Island", 109.11, 21.04), ("Tsushima", 129.3, 34.4),
        ("Goto Islands", 128.8, 32.7), ("Yakushima", 130.53, 30.35), ("Tanegashima", 130.97, 30.6), ("Miyako", 125.3, 24.78),
        ("Iriomote", 123.82, 24.33), ("Yonaguni", 122.99, 24.47), ("Batanes", 121.96, 20.45), ("Bhola", 90.7, 22.3),
        ("Hatiya", 91.1, 22.3), ("Sandwip", 91.45, 22.5), ("Saint Martin's Island", 92.32, 20.62), ("Majuli", 94.2, 26.95),
    ],
    "sea": [
        ("Liaodong Bay", 121.3, 40.3), ("Laizhou Bay", 119.4, 37.4), ("Korea Bay", 124.2, 39.3), ("Jiaozhou Bay", 120.25, 36.15),
        ("Pearl River Estuary", 113.75, 22.45), ("Ha Long Bay", 107.15, 20.82), ("Peter the Great Gulf", 131.9, 42.85),
        ("Bay of Bengal", 89.5, 20.8), ("Heaven Lake", 128.06, 42.0), ("Sun Moon Lake", 120.91, 23.86), ("Meghna Estuary", 90.95, 22.05), ("South China Sea", 115.5, 19.5),
    ],
}
