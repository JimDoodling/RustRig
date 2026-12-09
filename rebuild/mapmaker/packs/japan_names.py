"""The Japan pack's names: the hand lists the names step (names.py) is told. Natural Earth has Japan's cities,
its main islands, a few peaks, seas and plains; GeoNames (cities.json) has its towns. Here are put in, from
general knowledge, the peaks, ranges, plains, capes, islands, bays and sights a driver would look for, good to
a kilometre or two; peak heights are the commonly given ones. Checked against the heights and the land cover
by check_names_on_land.py.

Spelling: the usual English (Hepburn) spelling without long-vowel marks (Tokyo, Kyushu, Hokkaido), as Natural
Earth and road signs write them; "-dake", "-yama" and "-san" are kept as part of a peak's name where that is how it
is known (Yari-ga-take, Asama-yama is just Asama). Places whose sovereignty is disputed are not named."""

CAPITALS = {"Admin-0 capital"}  # Tokyo and Seoul (Seoul is outside the box)
NAMES_LEFT_OUT = {  # names Natural Earth has inside the box that are not this map's to show
    "Liancourt Rocks", "Dokdo", "Takeshima", "Senkaku Is.", "Kuril Is.", "Kurile Is.", "Kunashir", "Iturup", "Shikotan", "Habomai Is."}
TOWNS_LEFT_OUT = set()
CREEKS = set()
RENAMED = {
    "Honshu": "Honshu", "Hokkaidō": "Hokkaido", "Kyūshū": "Kyushu", "Shikoku": "Shikoku", "Ōsaka": "Osaka", "Tōkyō": "Tokyo",
    "Kyōto": "Kyoto", "Kōbe": "Kobe", "Kōchi": "Kochi", "Ōita": "Oita", "Sendai-shi": "Sendai",
}
OTHER_KIND = {}
BIG_WATERS = {"Pacific Ocean": 1.0, "Sea of Japan": 1.0, "East China Sea": 1.3, "Philippine Sea": 1.3, "Sea of Okhotsk": 1.3}

# name, longitude, latitude (and for a peak, metres). Peaks Natural Earth already has (Fuji, Tate-yama, Unzen-dake,
# Chiri-san, Sorak-san and others) are left out here, or the map would carry each twice
BY_HAND = {
    "town": [
        ("Noboribetsu", 141.144, 42.495), ("Gero", 137.244, 35.806), ("Atami", 139.072, 35.096), ("Arima", 135.247, 34.798), ("Ginzan", 140.531, 38.571), ("Kurokawa", 131.142, 33.078),  # from Muse's check, 2026-12-09
        ("Wakkanai", 141.673, 45.415), ("Rausu", 145.190, 44.020), ("Utoro", 144.990, 44.068), ("Nemuro", 145.585, 43.330),
        ("Furano", 142.383, 43.342), ("Niseko", 140.687, 42.805), ("Hakone", 139.107, 35.232), ("Karuizawa", 138.596, 36.348),
        ("Takayama", 137.252, 36.146), ("Shirakawa", 136.906, 36.258), ("Kamikochi", 137.638, 36.249), ("Nikko", 139.616, 36.750),
        ("Kusatsu", 138.596, 36.621), ("Hakuba", 137.862, 36.698), ("Koya", 135.586, 34.213), ("Hongu", 135.774, 33.836),
        ("Kumano", 136.100, 33.889), ("Ise", 136.709, 34.487), ("Tsuwano", 131.835, 34.542), ("Hagi", 131.399, 34.408),
        ("Takachiho", 131.307, 32.712), ("Yufuin", 131.367, 33.263), ("Beppu", 131.491, 33.284), ("Ibusuki", 130.633, 31.253),
        ("Miyanoura", 130.581, 30.430), ("Naze", 129.494, 28.378), ("Nago", 127.977, 26.592), ("Kunigami", 128.181, 26.745),
        ("Hachijo", 139.795, 33.110), ("Chichijima", 142.193, 27.094), ("Aikawa", 138.237, 38.034), ("Wajima", 136.899, 37.390),
        ("Tono", 141.533, 39.327), ("Hiraizumi", 141.117, 38.986), ("Aomori", 140.740, 40.822), ("Hakodate", 140.729, 41.769),
    ],
    "peak": [
        ("Meakan-dake", 144.0089, 43.3864, 1499), ("Usu-zan", 140.8392, 42.5435, 733), ("Tarumae-zan", 141.3781, 42.6900, 1041), ("Hokkaido Komagatake", 140.677, 42.063, 1131), ("Shiretoko-dake", 145.2739, 44.2358, 1254), ("Io-zan", 144.438, 43.610, 512),  # from Muse's check, 2026-12-09
        ("Kita-dake", 138.2386, 35.6745, 3193), ("Okuhotaka-dake", 137.6478, 36.2894, 3190),
        ("Yari-ga-take", 137.6478, 36.3420, 3180), ("Akaishi-dake", 138.1578, 35.4614, 3121), ("Ontake", 137.4803, 35.8928, 3067),
        ("Norikura", 137.5536, 36.1061, 3026), ("Shirouma-dake", 137.7586, 36.7586, 2932),
        ("Aka-dake", 138.3700, 35.9708, 2899), ("Hakusan", 136.7714, 36.1553, 2702), ("Asama", 138.5231, 36.4061, 2568),
        ("Nantai-san", 139.4908, 36.7653, 2486), ("Myoko-san", 138.1136, 36.8914, 2454), ("Hiuchi-ga-take", 139.2853, 36.9550, 2356),
        ("Asahi-dake", 142.8542, 43.6636, 2291), ("Chokai-san", 140.0489, 39.0992, 2236), ("Tokachi-dake", 142.6867, 43.4181, 2077),
        ("Iwate-san", 141.0011, 39.8528, 2038), ("Kumotori-yama", 138.9439, 35.8550, 2017), ("Gassan", 140.0272, 38.5486, 1984),
        ("Ishizuchi-san", 133.1150, 33.7681, 1982), ("Tsurugi-san", 134.0939, 33.8536, 1955), ("Miyanoura-dake", 130.5044, 30.3361, 1936),
        ("Yotei-zan", 140.8114, 42.8269, 1898), ("Zao", 140.4400, 38.1436, 1841), ("Bandai-san", 140.0725, 37.6011, 1816),
        ("Kuju-san", 131.2486, 33.0864, 1791), ("Daisen", 133.5464, 35.3711, 1729), ("Rishiri-zan", 141.2425, 45.1786, 1721),
        ("Karakuni-dake", 130.8614, 31.9339, 1700), ("Odaigahara", 136.1083, 34.1858, 1695), ("Rausu-dake", 145.1219, 44.0756, 1661),
        ("Iwaki-san", 140.3031, 40.6556, 1625), ("Aso", 131.1036, 32.8828, 1592), ("Hakkoda-san", 140.8775, 40.6589, 1585),
        ("Shari-dake", 144.7203, 43.7656, 1547), ("Kami-yama", 139.0217, 35.2333, 1438),
        ("Sakurajima", 130.6578, 31.5806, 1117), ("Tsukuba-san", 140.1006, 36.2253, 877),
       
    ],
    "landmark": [
        ("Shosenkyo Gorge", 138.5498, 35.7252), ("Kiyotsu Gorge", 138.7553, 36.9539), ("Naruko Gorge", 140.71, 38.74), ("Genbikei", 141.0457, 38.9446), ("Ryusendo Cave", 141.7973, 39.8605), ("Akiyoshido Cave", 131.3035, 34.2281),  # from Muse's check, 2026-12-09
        ("Tottori Sand Dunes", 134.235, 35.540), ("Aokigahara", 138.620, 35.470), ("Kegon Falls", 139.500, 36.738),
        ("Nachi Falls", 135.889, 33.675), ("Itsukushima Shrine", 132.320, 34.296), ("Himeji Castle", 134.694, 34.839),
        ("Matsumoto Castle", 137.969, 36.239), ("Ise Grand Shrine", 136.726, 34.455), ("Izumo Taisha", 132.685, 35.402),
        ("Kurobe Dam", 137.661, 36.566), ("Owakudani", 139.021, 35.243), ("Jigokudani", 141.150, 42.498),
        ("Takachiho Gorge", 131.307, 32.702), ("Akiyoshidai", 131.300, 34.240), ("Jomon Sugi", 130.532, 30.359),
        ("Fushimi Inari", 135.773, 34.967), ("Osorezan", 141.089, 41.326), ("Shuri Castle", 127.719, 26.217),
        ("Kushiro Marsh", 144.400, 43.100), ("Oirase Gorge", 140.990, 40.540), ("Kiyomizu-dera", 135.785, 34.995),
        ("Nikko Toshogu", 139.599, 36.758), ("Kumano Kodo", 135.700, 33.850), ("Hiroshima Peace Memorial", 132.454, 34.396),
        ("Mount Aso caldera", 131.050, 32.950), ("Kirishima", 130.870, 31.920), ("Sounkyo Gorge", 142.950, 43.720),
    ],
    "range": [
        ("Hida Mountains", 137.65, 36.45), ("Kiso Mountains", 137.85, 35.75), ("Akaishi Mountains", 138.18, 35.40),
        ("Ou Mountains", 140.85, 39.40), ("Hidaka Mountains", 142.75, 42.65), ("Kitakami Mountains", 141.55, 39.35),
        ("Abukuma Highlands", 140.60, 37.35), ("Chugoku Mountains", 133.20, 35.05), ("Shikoku Mountains", 133.60, 33.75),
        ("Kyushu Mountains", 131.15, 32.40), ("Suzuka Mountains", 136.40, 35.05), ("Kii Mountains", 135.90, 34.10),
        ("Echigo Mountains", 139.20, 37.20), ("Dewa Mountains", 140.10, 38.80), ("Tanzawa Mountains", 139.10, 35.47),
        ("Daisetsuzan", 142.90, 43.62), ("Mikuni Mountains", 138.80, 36.80), ("Ryohaku Mountains", 136.80, 36.05),
        ("Yatsugatake", 138.37, 36.00), ("Okuchichibu Mountains", 138.85, 35.92), ("Taebaek Mountains", 128.90, 37.30),
        ("Sikhote-Alin", 136.50, 45.30),
    ],
    "country": [
        ("Kanto Plain", 139.60, 36.05), ("Ishikari Plain", 141.65, 43.20), ("Tokachi Plain", 143.20, 42.85),
        ("Nobi Plain", 136.70, 35.25), ("Echigo Plain", 139.10, 37.80), ("Sendai Plain", 140.95, 38.25),
        ("Tsugaru Plain", 140.40, 40.80), ("Osaka Plain", 135.55, 34.65), ("Tsukushi Plain", 130.40, 33.25),
        ("Shonai Plain", 139.90, 38.85), ("Konsen Plateau", 145.00, 43.40), ("Sanriku Coast", 141.90, 39.50),
        ("Kyoto Basin", 135.75, 35.00), ("Nara Basin", 135.80, 34.60), ("Kofu Basin", 138.60, 35.65),
        ("Nagano Basin", 138.20, 36.65), ("Shiretoko", 145.05, 44.10), ("Yamato Plain", 135.78, 34.55),
    ],
    "desert": [],
    "cape": [
        ("Cape Irozaki", 138.845, 34.6025), ("Cape Kamui", 140.3535, 43.3301), ("Cape Toi", 131.3475, 31.3644), ("Cape Shiriya", 141.4622, 41.4306), ("Cape Zanpa", 127.7136, 26.4411),  # from Muse's check, 2026-12-09
        ("Cape Soya", 141.936, 45.523), ("Cape Erimo", 143.248, 41.926), ("Cape Shiretoko", 145.328, 44.350),
        ("Cape Nosappu", 145.817, 43.385), ("Cape Ashizuri", 133.015, 32.724), ("Cape Muroto", 134.177, 33.245),
        ("Cape Sata", 130.662, 30.994), ("Cape Inubo", 140.869, 35.708), ("Cape Shiono", 135.761, 33.437),
        ("Cape Oma", 140.913, 41.545), ("Cape Tappi", 140.350, 41.256), ("Cape Hedo", 128.257, 26.871),
        ("Noto Peninsula", 136.90, 37.20), ("Boso Peninsula", 140.05, 35.15), ("Izu Peninsula", 138.95, 34.85),
        ("Kii Peninsula", 135.75, 33.95), ("Oga Peninsula", 139.75, 39.92), ("Shimokita Peninsula", 141.15, 41.25),
        ("Tsugaru Peninsula", 140.45, 41.00), ("Oshima Peninsula", 140.30, 41.90), ("Shiretoko Peninsula", 145.10, 44.10),
        ("Satsuma Peninsula", 130.35, 31.40), ("Osumi Peninsula", 130.85, 31.25), ("Shimane Peninsula", 133.00, 35.55),
        ("Miura Peninsula", 139.65, 35.22), ("Chita Peninsula", 136.88, 34.80), ("Atsumi Peninsula", 137.10, 34.65),
        ("Kunisaki Peninsula", 131.60, 33.55), ("Sadamisaki Peninsula", 132.10, 33.37), ("Shakotan Peninsula", 140.45, 43.30),
    ],
    "island": [
        ("Hahajima", 142.17, 26.65),  # from Muse's check, 2026-12-09
        ("Hokkaido", 142.80, 43.40), ("Honshu", 138.50, 36.50), ("Shikoku", 133.50, 33.70), ("Kyushu", 131.00, 32.60),
        ("Sado", 138.40, 38.05), ("Awaji", 134.85, 34.40), ("Okinawa", 127.95, 26.50), ("Amami Oshima", 129.45, 28.30),
        ("Yakushima", 130.53, 30.35), ("Tanegashima", 130.98, 30.60), ("Tsushima", 129.30, 34.40), ("Iki", 129.71, 33.79),
        ("Rishiri", 141.24, 45.18), ("Rebun", 141.04, 45.38), ("Okushiri", 139.47, 42.15), ("Oki Islands", 133.20, 36.20),
        ("Goto Islands", 128.85, 32.75), ("Koshikijima", 129.80, 31.75), ("Izu Oshima", 139.39, 34.74),
        ("Hachijojima", 139.78, 33.11), ("Miyakejima", 139.53, 34.08), ("Chichijima", 142.19, 27.08),
        ("Tokunoshima", 128.95, 27.78), ("Shodoshima", 134.25, 34.50), ("Ulleungdo", 130.86, 37.50),
        ("Okinoerabu", 128.60, 27.37), ("Yoron", 128.42, 27.04), ("Kikaijima", 129.97, 28.32),
    ],
    "sea": [
        ("Sea of Japan", 135.00, 40.00), ("Pacific Ocean", 143.50, 33.50), ("East China Sea", 127.80, 29.50),
        ("Sea of Okhotsk", 144.50, 45.20), ("Philippine Sea", 135.00, 28.00), ("Seto Inland Sea", 133.30, 34.25),
        ("Tsugaru Strait", 140.60, 41.45), ("Korea Strait", 129.00, 34.60), ("Tokyo Bay", 139.85, 35.50),
        ("Sagami Bay", 139.35, 35.15), ("Suruga Bay", 138.55, 34.90), ("Ise Bay", 136.75, 34.85), ("Osaka Bay", 135.25, 34.50),
        ("Uchiura Bay", 140.60, 42.35), ("Mutsu Bay", 140.95, 41.00), ("Toyama Bay", 137.30, 36.90), ("Wakasa Bay", 135.70, 35.65),
        ("Kagoshima Bay", 130.65, 31.45), ("Ariake Sea", 130.35, 33.00), ("Sendai Bay", 141.10, 38.15),
        ("Ishikari Bay", 141.15, 43.30), ("Bungo Channel", 132.15, 33.10), ("Kii Channel", 134.95, 33.90),
        ("Hyuga-nada", 131.80, 32.30), ("Enshu-nada", 137.60, 34.50), ("Kashima-nada", 140.80, 36.20),
    ],
}
