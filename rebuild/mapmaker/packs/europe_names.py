"""The Europe pack's names: the hand lists the names step (names.py) is told. Natural Earth has the cities, the
rivers (with its finer European layer), lakes, seas, ranges and the highest peaks; GeoNames (cities.json) has
the towns. Here are put in the small towns on the overland routes, the peaks Natural Earth leaves out, ranges,
country, capes, islands, seas and sights a driver would look for. Peaks, ranges, the hub towns, beaches, passes,
dune fields and wild places are from Muse's lists of 2026-12-10 as the critics checked them (two rounds); the rest
are from general knowledge, good to a few kilometres. Checked against the heights and the land cover by
check_names_on_land.py.

Spelling: the English name a driver's map uses where there is one (Vienna, Lake Constance, Dnieper River,
Corsica), and the local one with its accents where there is not (Großglockner, Galdhøpiggen, Hvannadalshnúkur).
North Africa, Anatolia, the Caspian lowland and the corner of Greenland are stand-in country, named lightly.
Disputed places (Crimea, Kosovo, the north of Cyprus, the Caucasus) are named as places, without taking a side:
the map names no countries."""

CAPITALS = {"Admin-0 capital"}
NAMES_LEFT_OUT = {  # Natural Earth's names in the box that are not this map's to show, or that the hand lists put better
    "Northern European Plain", "Corse",  # its middle falls by Vologda: put in by hand as the North and East European plains
    "Inner Seas", "Kaliningrad", "Lenina", "Mont Agel",  # a sea by Kaliningrad, a peak in Moscow and one in Monaco
    # copies of peaks the hand list has with the checked heights (Muse's list, 2026-12-10)
    "Monte Etna", "Kebnekaise", "Gerlach", "Ben Nevis", "Zugspitze", "Gora Goverla",
}
TOWNS_LEFT_OUT = {"Sakarya"}  # Natural Earth names Adapazarı twice, once by its province
CREEKS = set()
RENAMED = {
    # towns and cities: Natural Earth's spellings, as a driver's map has them (current English forms)
    "København": "Copenhagen", "St.  Petersburg": "Saint Petersburg", "Odessa": "Odesa", "Zaporizhzhya": "Zaporizhzhia", "Antwerpen": "Antwerp",
    "Icel": "Mersin", "Göteborg": "Gothenburg", "Granada\u200e": "Granada", "Kryvyy Rih": "Kryvyi Rih", "Homyel": "Homel",
    "Khmelnytskyy": "Khmelnytskyi", "La Coruña": "A Coruña", "Vinnytsya": "Vinnytsia", "Starsy Oskol": "Stary Oskol", "Pizen": "Plzeň",
    "Lemosos": "Limassol", "Mangyshlak": "Aktau", "Ganca": "Ganja", "Sumqayt": "Sumqayit", "Tirgu Mures": "Târgu Mureș",
    "Piatra-Neamt": "Piatra Neamț", "Rimnicu Vilcea": "Râmnicu Vâlcea", "Pec": "Peja / Peć", "Uzhgorod": "Uzhhorod",
    "Kamyanets-Podilskyy": "Kamianets-Podilskyi", "Kirovohrad": "Kropyvnytskyi", "Mykolayiv": "Mykolaiv", "Corum": "Çorum",
    "Iraklio": "Heraklion", "Panevežys": "Panevėžys", "Velikiy Novgorod": "Veliky Novgorod",
    "Archangel": "Arkhangelsk", "Gent": "Ghent", "Brugge": "Bruges", "Nürnberg": "Nuremberg", "Luzern": "Lucerne", "Århus": "Aarhus",
    "Patra": "Patras", "Yoshkar Ola": "Yoshkar-Ola", "Naberezhnyye Chelny": "Naberezhnye Chelny", "Volzhskiy": "Volzhsky",
    "Oktyabrskiy": "Oktyabrsky", "Novokuybishevsk": "Novokuybyshevsk", "Rostov": "Rostov-on-Don",
    "Siracusa": "Syracuse",
    # peaks
    "Galdhpiggen": "Galdhøpiggen", "Hvannadalshnkur": "Hvannadalshnúkur", "Gora Elbrus": "Elbrus", "Gora Shkhara": "Shkhara",
    "Gora Tebulosmta": "Tebulosmta", "Gora Konzhakovskiy Kamen": "Konzhakovsky Kamen", "Gora Yamantau": "Yamantau",
    "Grossglockner": "Großglockner", "Vesuvio": "Vesuvius", "Pico de Aneto": "Aneto", "Sabalon Kuh": "Sabalan",
    "Kackar Dagi": "Kaçkar Dağı", "Erciyes Dagi": "Erciyes Dağı", "Uludağ Tepe": "Uludağ", "Demirkazik": "Demirkazık",
    "Aragats Lerr": "Mount Aragats", "Bazar Dyuzi": "Bazardüzü", "Dombai-Ulgen": "Dombay-Ulgen", "Mount San Lorenzo": "San Lorenzo",
    "Daravica": "Gjeravica", "Slaettaratindur": "Slættaratindur", "Haltiatunturi": "Halti", "Suur Munamagi": "Suur Munamägi",
    "Ukko Koli": "Koli", "Midzor": "Midžor", "Maglic": "Maglić", "Puig Mayor": "Puig Major", "Olympus": "Mount Olympus (Troodos)",
    "Selvili Tepe": "Kyparissovouno", "Dzyarzhynskaya": "Dzyarzhynskaya Hill", "Snowdon": "Snowdon (Yr Wyddfa)", "Gora Arlan": "Arlan",
    "Dingli Cliffs": "Ta' Dmejrek",
    # ranges, country, islands, capes and seas
    "Hardanger-vidda": "Hardangervidda", "Finnmarks-vidda": "Finnmarksvidda", "Er Rif": "Rif", "Kopet Dag Mts .": "Kopet Dag",
    "Böhmerwald": "Bohemian Forest", "Cord. Cantábrica": "Cantabrian Mountains", "S. Nevada": "Sierra Nevada", "Sardegna": "Sardinia",
    "Sicilia": "Sicily", "Appennini": "Apennines", "Kjølen Mountains": "Scandinavian Mountains",
    "Pelopónnisos": "Peloponnese", "Føroyar": "Faroe Islands", "Ionian Is.": "Ionian Islands", "Orkney Is.": "Orkney Islands",
    "Shetland Is.": "Shetland Islands", "Frisian Is.": "Frisian Islands", "Lands End": "Land's End", "Karskiye Strait": "Kara Strait",
    "Golfe du Lion": "Gulf of Lion", "Waddenzee": "Wadden Sea", "Stettiner Haff": "Szczecin Lagoon", "Mecklenburger Bucht": "Bay of Mecklenburg",
    "Bol'shezemel'skaya Tundra": "Bolshezemelskaya Tundra", "Alföld": "Great Hungarian Plain", "Normandie": "Normandy",
    "Bretagne": "Brittany", "Península Ibérica": "Iberian Peninsula", "Stavropol' Plateau": "Stavropol Upland",
    "Transylvanian Alps": "Southern Carpathians", "Atlas Tellien": "Tell Atlas", "Erzgebirge": "Ore Mountains", "Cape Ince": "Cape İnce",
    "Sognefjorden": "Sognefjord", "Trondheimsfjorden": "Trondheimsfjord", "Boknafjorden": "Boknafjord", "Kavir Desert": "Dasht-e Kavir",
    "Garabogaz Bay": "Garabogazköl",
    # lakes
    "Inarijrvi": "Lake Inari", "CHIEMSEE": "Chiemsee", "MURTENSEE": "Lake Murten", "Bodensee": "Lake Constance", "Vänern": "Lake Vänern",
    "Vättern": "Lake Vättern", "Mälaren": "Lake Mälaren", "Lago di Como": "Lake Como", "Lago di Garda": "Lake Garda", "Lago d' Iseo": "Lake Iseo",
    "Lago di Lugano - Ceresio": "Lake Lugano", "Lago di Bolsena": "Lake Bolsena", "Lago di Bracciano": "Lake Bracciano", "Trasimeno": "Lake Trasimeno",
    "Neusiedlersee": "Lake Neusiedl", "Zürichsee": "Lake Zurich", "Vierwaldstättersee": "Lake Lucerne", "Lac d' Annecy": "Lake Annecy", "Thunersee": "Lake Thun", "Brienzersee": "Lake Brienz", "Zugersee": "Lake Zug", "Bielersee": "Lake Biel",
    "Ataturk Barajt": "Atatürk Reservoir", "Keban Baraji": "Keban Reservoir", "Seyhan Baraji": "Seyhan Reservoir", "Lake Il'Men'": "Lake Ilmen",
    "Mingevir Reservoir": "Mingachevir Reservoir", "Hazar Dagi": "Lake Hazar", "Mandra": "Lake Mandra", "Jrebchevo": "Zhrebchevo Reservoir", "Kauno marios": "Kaunas Reservoir", "Pljavinjas": "Pļaviņas Reservoir", "Loch Lomond North Basin": "Loch Lomond",
    "Zalew Wislany": "Vistula Lagoon", "Uljua syvnne": "Uljua", "Isojärvi Sotamiehenluoto": "Isojärvi", "Ozero Kubenskoye": "Lake Kubenskoye",
    "Lake Segozerskoye": "Segozero", "Umbozero Lake": "Umbozero", "Lauwerszee": "Lauwersmeer", "Lngelmenjärvi": "Längelmävesi",
    "Landsjn": "Landsjön", "Balta Bistre?": "Balta Bistreț", "Dam": "Pineios Reservoir", "Saksak Dagi": "Karakaya Reservoir",
    "North Caspian swamp": "North Caspian marshes", "Liman in Primorsko-Akhtarsk area": "Akhtarsky Liman", "Liman near Odessa": "Khadzhibey Liman",
    "Loukhskoe ozereo": "Lake Loukhskoye", "Kaliningradskiy Zaliv": "Vistula Lagoon", "Buhayrat al-Assad": "Lake Assad", "Lake Tuz": "Tuz Gölü", "Kyceiz Gölü": "Köyceğiz Gölü",
    "Limni Kerkinis": "Lake Kerkini", "Dojran Lake": "Lake Dojran", 
    # rivers (Natural Earth's own name, which names.py would give "River"): one English name for each, as a driver's map has it
    "Dnepr": "Dnipro River", "Dnepre": "Dnipro River", "Rhein": "Rhine River", "Rhin": "Rhine River",
    "Donau": "Danube River", "Tajo": "Tagus River", "Tejo": "Tagus River", "Maas": "Meuse River", "Tevere": "Tiber River",
    "Strymnas": "Struma River", "Strimonas": "Struma River", "Prypyat": "Pripyat River", "Khoper": "Khopyor River", "Khopr": "Khopyor River",
    "Duero": "Douro River", "Severnaya Dvina": "Northern Dvina River", "Al Furat": "Euphrates River", "Luzicka Nisa": "Neisse River",
    "Schelde": "Scheldt River", "Lule lv": "Lule River", "Stora Lule lv": "Lule River", "Stora Lule": "Lule River",
    "Lilla Lule": "Lilla Luleälven", "Zncara": "Záncara River", "Byarezina": "Berezina River", "Zakhidnyy Buh": "Bug River",
    "Luzicka": "Neisse River", "Shelon`": "Shelon River", "Rhône": "Rhône River", "Tornelven": "Torne River",
    "Haliacmon": "Aliakmonas River", "Bratul Chillia": "Chilia branch",
    "Bratul Sulina": "Sulina branch", "Bratul Sfântu Gheorghe": "Sfântu Gheorghe branch", "Ferenc Csatorna": "Ferenc Canal",
    "Le gave de Pau": "Gave de Pau", "Kokemaen": "Kokemäenjoki", "Lapuan": "Lapuanjoki", "Umea": "Ume River",
    "Pite": "Pite River", "Skelleftelven": "Skellefte River", "Ahtavan": "Ähtävänjoki", "Firat": "Euphrates River", "Qezel Owzan": "Qezel Owzan River", "Qotur/Ghotour Chai": "Qotur River",
}
OTHER_KIND = {"Vatnajökull": "landmark", "Riviera": "country", "Dalmatia": "country", "Rifstangi": "cape", "Calabria": "country"}
BIG_WATERS = {"Atlantic Ocean": 1.0, "Barents Sea": 1.3, "Celtic Sea": 1.9}

# name, longitude, latitude (and for a peak, metres)
BY_HAND = {
    "town": [  # small towns on the overland routes, at the ends of roads and at the passes and ferries (the hub towns
        # from Muse's checked list first), then a few for the stand-in country of North Africa and the Middle East
        ("Zermatt", 7.7491, 46.0207), ("Hallstatt", 13.6493, 47.5622), ("Montalcino", 11.4892, 43.0558), ("Motovun", 13.8283, 45.3364),
        ("Reine", 13.0878, 67.9324), ("Henningsvær", 14.1986, 68.1546), ("Krujë", 19.7938, 41.5092), ("Mostar", 17.8074, 43.3438),
        ("Gjakova", 20.4237, 42.3833), ("Teriberka", 35.167, 69.167), ("Kinerma", 32.8256, 61.5267), ("Vorokhta", 24.5764, 48.2836),
        ("Kolochava", 23.6994, 48.425), ("Ronda", -5.1612, 36.7462), ("Setenil de las Bodegas", -5.1814, 36.8631), ("Albarracín", -1.4435, 40.4068),
        # the far north
        ("Honningsvåg", 25.970, 70.982), ("Karasjok", 25.512, 69.472), ("Kautokeino", 23.041, 69.012), ("Kirkenes", 30.045, 69.727),
        ("Alta", 23.272, 69.969), ("Hammerfest", 23.682, 70.663), ("Svolvær", 14.568, 68.234), ("Å", 12.983, 67.880), ("Kiruna", 20.225, 67.856),
        ("Abisko", 18.790, 68.349), ("Jokkmokk", 19.828, 66.606), ("Kvikkjokk", 17.724, 66.954),
        ("Inari", 27.028, 68.906), ("Utsjoki", 27.019, 69.908), ("Kilpisjärvi", 20.7937, 69.0475), ("Nuorgam", 27.957, 70.081),
        ("Kandalaksha", 32.410, 67.157), ("Kem", 34.578, 64.955), ("Belomorsk", 34.767, 64.523), ("Naryan-Mar", 53.005, 67.638),
        ("Mezen", 44.244, 65.840), ("Pechora", 57.205, 65.143), ("Ukhta", 53.701, 63.563),
        # Iceland and the Faroes
        ("Vík", -19.006, 63.419), ("Höfn", -15.209, 64.254), ("Akureyri", -18.091, 65.683), ("Egilsstaðir", -14.395, 65.265),
        ("Kirkjubæjarklaustur", -18.058, 63.789), ("Ísafjörður", -23.125, 66.075), ("Seyðisfjörður", -14.006, 65.260), ("Húsavík", -17.338, 66.045),
        ("Mývatn (Reykjahlíð)", -16.913, 65.645), ("Hella", -20.399, 63.836), ("Tórshavn", -6.772, 62.009),
        # Britain and Ireland
        ("Durness", -4.745, 58.567), ("Ullapool", -5.159, 57.896), ("Thurso", -3.522, 58.594), ("John o' Groats", -3.068, 58.641),
        ("Tarbert", -6.802, 57.898), ("Stornoway", -6.389, 58.209), ("Fort William", -5.105, 56.820), ("Portree", -6.195, 57.413),
        ("Clifden", -10.022, 53.489), ("Doolin", -9.379, 53.016), ("Dingle", -10.268, 52.140), ("Lerwick", -1.145, 60.155), ("Kirkwall", -2.959, 58.981),
        # the Alps, Pyrenees and Iberia
        ("Chamonix", 6.869, 45.924), ("Briançon", 6.643, 44.899), ("Val d'Isère", 6.980, 45.448), ("Andermatt", 8.594, 46.635),
        ("Täsch", 7.779, 46.069), ("Heiligenblut", 12.844, 47.039), ("Bormio", 10.371, 46.467), ("Livigno", 10.136, 46.538),
        ("Cortina d'Ampezzo", 12.136, 46.537), ("Kranjska Gora", 13.786, 46.485), ("Bovec", 13.552, 46.337), ("Gavarnie", -0.010, 42.733),
        ("Torla", -0.111, 42.627), ("Cangas de Onís", -5.129, 43.351), ("Tabernas", -2.391, 37.049), ("Arguedas", -1.598, 42.177),
        ("Sagres", -8.940, 37.009), ("El Rocío", -6.485, 37.132), ("Saintes-Maries-de-la-Mer", 4.428, 43.452),
        # the east and the Balkans
        ("Sulina", 29.6529, 45.1565), ("Vylkove", 29.590, 45.403), ("Rakhiv", 24.204, 48.054), ("Białowieża", 23.840, 52.700),
        ("Łeba", 17.557, 54.759), ("Nida", 21.005, 55.304), ("Zakopane", 19.950, 49.299), ("Curtea de Argeș", 24.676, 45.139),
        ("Cârțișoara", 24.574, 45.717), ("Novaci", 23.672, 45.180), ("Žabljak", 19.123, 43.154), ("Theth", 19.774, 42.396),
        ("Gjirokastër", 20.138, 40.076), ("Kalambaka", 21.626, 39.705), ("Metsovo", 21.183, 39.770), ("Stepantsminda", 44.645, 42.658),
        ("Mestia", 42.729, 43.046), ("Ushguli", 43.010, 42.917), ("Omalo", 45.634, 42.365), ("Göreme", 34.830, 38.643),
        # the steppe and the Caspian lowland
        ("Elista", 44.257, 46.308), ("Yashkul", 45.343, 46.172), ("Utta", 46.0379, 46.3933), ("Lagan", 47.371, 45.393),
        ("Kharabali", 47.250, 47.407), ("Akhtubinsk", 46.212, 48.278), ("Elton", 46.833, 49.117),
        ("Nizhny Baskunchak", 46.700, 48.217), ("Ganyushkino", 49.270, 46.600),
        # stand-in country: the corner of Greenland, North Africa and the Middle East
        ("Ittoqqortoormiit", -21.967, 70.485), ("Tangier", -5.800, 35.767), ("Tétouan", -5.368, 35.578), ("Algiers", 3.059, 36.754),
        ("Oran", -0.641, 35.697), ("Constantine", 6.614, 36.365), ("Annaba", 7.766, 36.900), ("Tunis", 10.182, 36.806),
        ("Kairouan", 10.096, 35.678), ("Aleppo", 37.161, 36.202), ("Latakia", 35.791, 35.517), ("Mosul", 43.130, 36.340),
        ("Erbil", 44.009, 36.191), ("Tabriz", 46.292, 38.080), ("Rasht", 49.583, 37.281), ("Ardabil", 48.293, 38.250),
        ("Türkmenbaşy", 52.971, 40.022), ("Ashgabat", 58.380, 37.950), ("Nukus", 59.610, 42.460),
    ],
    "peak": [  # peaks Natural Earth leaves out (or has with another height): Muse's checked list first, then general knowledge
        ("Dom", 7.8585, 46.0943, 4546), ("Jungfrau", 7.9611, 46.5365, 4158), ("Etna", 14.9969, 37.7543, 3403), ("Rysy", 20.0876, 49.1791, 2501),
        ("Hoverla", 24.5004, 48.16, 2061), ("Kebnekaise", 18.5269, 67.9047, 2097), ("Gerlachovský štít", 20.134, 49.1636, 2654),
        ("Ben Nevis", -5.002, 56.7968, 1345), ("Zugspitze", 10.9848, 47.421, 2962), ("Clisham", -6.8131, 57.9638, 799),
        ("Bláhnúkur", -19.0693, 63.9768, 945),
        ("Weisshorn", 7.7157, 46.1014, 4506), ("Grandes Jorasses", 6.9875, 45.8681, 4208), ("Barre des Écrins", 6.3575, 44.9224, 4102),
        ("Gran Paradiso", 7.268, 45.5168, 4061), ("Piz Bernina", 9.9074, 46.3819, 4049), ("Eiger", 8.0054, 46.5776, 3967), ("Ortler", 10.5429, 46.5077, 3905),
        ("Wildspitze", 10.8674, 46.8852, 3768), ("Monte Viso", 7.0894, 44.6673, 3841), ("Marmolada", 11.8493, 46.4356, 3343), ("Dachstein", 13.6057, 47.4751, 2995),
        ("Kazbek", 44.5181, 42.6969, 5054), ("Ushba", 42.6645, 43.1277, 4710), ("Monte Perdido", 0.0232, 42.6843, 3355), ("Vignemale", -0.1488, 42.7731, 3298),
        ("Pic du Midi d'Ossau", -0.4372, 42.8431, 2884), ("Canigou", 2.456, 42.5191, 2784), ("Torre (Serra da Estrela)", -7.612, 40.3229, 1993),
        ("Stromboli", 15.2107, 38.7874, 924), ("Mount Athos", 24.3273, 40.158, 2033), ("Parnassus", 22.6155, 38.5209, 2457), ("Taygetus", 22.3508, 36.9528, 2404),
        ("Pachnes", 24.0317, 35.2917, 2453), ("Smolikas", 20.925, 40.0887, 2637), ("Vihren", 23.3993, 41.7671, 2914), ("Babia Góra", 19.5315, 49.5732, 1725),
        ("Pietrosul Rodnei", 24.635, 47.5961, 2303), ("Negoiu", 24.5584, 45.5849, 2535), ("Peleaga", 22.8933, 45.3651, 2509), ("Glittertind", 8.5575, 61.651, 2465),
        ("Snøhetta", 9.2682, 62.3199, 2286), ("Store Skagastølstind", 7.8719, 61.4617, 2405), ("Sarektjåkkå", 17.7225, 67.4314, 2089),
        ("Ben Macdui", -3.6693, 57.0703, 1309), ("Scafell Pike", -3.2116, 54.4542, 978), ("Slieve Donard", -5.9201, 54.1804, 850),
        ("Hekla", -19.6671, 63.9918, 1491), ("Eyjafjallajökull", -19.6145, 63.62, 1651), ("Herðubreið", -16.3461, 65.1749, 1682),
        ("Snæfell", -15.5606, 64.797, 1833), ("Snæfellsjökull", -23.7794, 64.803, 1446),
        ("Ai-Petri", 34.053, 44.4614, 1234), ("Fichtelberg", 12.9544, 50.429, 1215), ("Großer Arber", 13.1357, 49.1124, 1456),
        ("Mont Ventoux", 5.2791, 44.174, 1909), ("Puy de Dôme", 2.9641, 45.7722, 1465), ("Grand Ballon", 7.0991, 47.901, 1424),
    ],
    "landmark": [  # wild places, passes, causeways, dunes, beaches and sights (Muse's checked lists, then general knowledge)
        ("Landmannalaugar", -19.067, 63.983), ("The Burren", -9.002, 53.008), ("Sarek National Park", 17.700, 67.283),
        ("Białowieża Forest", 23.950, 52.750), ("Transfăgărășan", 24.620, 45.600), ("Plitvice Lakes", 15.6163, 44.8813),
        ("Ordesa y Monte Perdido", 0.056, 42.672), ("Picos de Europa", -4.852, 43.198),
        ("Grossglockner High Alpine Road", 12.840, 47.080), ("Stelvio Pass", 10.450, 46.530), ("Timmelsjoch", 11.100, 46.910),
        ("Furka Pass", 8.420, 46.570), ("Gotthard Pass", 8.560, 46.560), ("Col de l'Iseran", 7.030, 45.420), ("Col du Galibier", 6.410, 45.060),
        ("Transalpina", 23.680, 45.340), ("Trollstigen", 7.670, 62.460), ("Sognefjellsvegen", 7.990, 61.560), ("Vršič Pass", 13.744, 46.433),
        ("Holy Island causeway", -1.8574, 55.6802), ("Passage du Gois", -2.1479, 46.9388), ("Mandø causeway", 8.5786, 55.2804),
        ("Mont-Saint-Michel", -1.511, 48.636), ("Dune du Pilat", -1.2117, 44.590), ("Råbjerg Mile", 10.4067, 57.6486), ("Łeba dunes", 17.4323, 54.7482),
        ("Curonian Spit", 20.971, 55.274), ("Reynisfjara Beach", -19.0452, 63.4046), ("Diamond Beach", -16.1777, 64.0447), ("Stokksnes", -14.9726, 64.2445),
        ("Rhossili Beach", -4.295, 51.594), ("Sandwood Bay", -5.0611, 58.5388), ("Praia da Falésia Beach", -8.164, 37.0855), ("Elafonisi Beach", 23.537, 35.270),
        ("Zlatni Rat Beach", 16.6340, 43.2559), ("Matalascañas Beach", -6.5454, 36.9918),
        ("Jökulsárlón", -16.2319, 64.0485), ("Dettifoss", -16.385, 65.814), ("Gullfoss", -20.121, 64.327), ("Geysir", -20.300, 64.310),
        ("Þingvellir", -21.130, 64.256), ("Askja", -16.750, 65.050), ("Mýrdalsjökull", -19.100, 63.650), ("Langjökull", -20.100, 64.620),
        ("Hofsjökull", -18.800, 64.800), ("Jostedalsbreen", 7.000, 61.700), ("Aletsch Glacier", 8.030, 46.500), ("Mer de Glace", 6.930, 45.880),
        ("Preikestolen", 6.190, 58.986), ("Trolltunga", 6.7400, 60.1241), ("Atlantic Ocean Road", 7.3558, 62.9930), ("Cliffs of Moher", -9.4292, 52.9695),
        ("Giant's Causeway", -6.5114, 55.2406), ("Stonehenge", -1.826, 51.179), ("Gorges du Verdon", 6.350, 43.750), ("Tara Canyon", 19.300, 43.200),
        ("Vikos Gorge", 20.750, 39.950), ("Samaria Gorge", 23.970, 35.270), ("Iron Gates", 22.400, 44.650), ("Loreley", 7.730, 50.140),
        ("Meteora", 21.630, 39.720), ("Pamukkale", 29.120, 37.920), ("Lake Baskunchak", 46.8999, 48.2000), ("Lake Elton", 46.6500, 49.1302),
        ("Chernobyl Exclusion Zone", 30.100, 51.300), ("Kizhi", 35.2099, 62.0700),
    ],
    "desert": [
        ("Tabernas Desert", -2.360, 37.050), ("Bardenas Reales", -1.470, 42.191), ("Los Monegros", -0.400, 41.600), ("Błędów Desert", 19.500, 50.345),
        ("Deliblato Sands", 21.100, 44.890), ("Oleshky Sands", 32.925, 46.625), ("Ryn-Peski", 48.300, 47.400), ("Sprengisandur", -18.200, 64.750),
        ("Ódáðahraun", -16.600, 65.200), ("Mýrdalssandur", -18.500, 63.500), ("Skeiðarársandur", -17.300, 63.950),
    ],
    "range": [
        ("Black Forest", 8.100, 48.200), ("Swabian Jura", 9.500, 48.400), ("Sierra de Gredos", -5.200, 40.300), ("Sierra de Guadarrama", -4.000, 40.800),
        ("Iberian System", -2.000, 41.500), ("Rhodope Mountains", 24.500, 41.600), ("Rila", 23.500, 42.150), ("Pirin", 23.450, 41.750),
        ("Julian Alps", 13.750, 46.333), ("Dolomites", 11.900, 46.450), ("Bernese Alps", 7.900, 46.500), ("Pennine Alps", 7.600, 46.000),
        ("Hohe Tauern", 12.600, 47.100), ("Făgăraș Mountains", 24.750, 45.583), ("Apuseni Mountains", 22.800, 46.500), ("Eastern Carpathians", 25.800, 47.300),
        ("Crimean Mountains", 34.200, 44.600), ("Khibiny", 33.700, 67.700), ("Jotunheimen", 8.400, 61.550), ("Dovrefjell", 9.400, 62.200),
        ("Lyngen Alps", 20.200, 69.600), ("Cairngorms", -3.650, 57.080), ("Snowdonia", -3.900, 53.050), ("Pennines", -2.200, 54.200),
        ("Southern Uplands", -3.800, 55.400), ("Troodos Mountains", 32.900, 34.950), ("Prokletije", 19.800, 42.500), ("Šar Mountains", 20.900, 42.050),
        ("Velebit", 15.200, 44.600), ("Serra da Estrela", -7.600, 40.330), ("Greater Caucasus", 45.500, 42.000), ("Timan Ridge", 50.500, 64.500),
    ],
    "country": [
        ("Hortobágy Puszta", 21.150, 47.580), ("Meseta Central", -3.500, 40.000), ("Camargue", 4.4961, 43.4978), ("Landes Forest", -0.900, 44.200),
        ("La Mancha", -3.000, 39.300), ("Doñana", -6.450, 37.000), ("Flow Country", -3.700, 58.400), ("Scottish Highlands", -4.800, 57.300),
        ("Connemara", -9.880, 53.531), ("Dartmoor", -3.900, 50.570), ("Lake District", -3.100, 54.500), ("Lüneburg Heath", 10.000, 53.150),
        ("Eifel", 6.700, 50.300), ("Polesia", 27.000, 52.000), ("Masuria", 21.5010, 53.8003), ("Transylvania", 24.500, 46.500), ("Dobruja", 28.500, 44.300),
        ("Kalmyk Steppe", 45.500, 46.000), ("Caspian Lowland", 48.000, 47.800), ("Po Valley", 10.500, 45.100), ("Tuscany", 11.100, 43.350),
        ("Provence", 6.000, 43.800), ("Thrace", 26.500, 41.500), ("Thessaly", 22.200, 39.500), ("Cappadocia", 34.800, 38.600),
        ("Highlands of Iceland", -18.000, 64.850), ("Westfjords", -22.500, 65.800), ("North European Plain", 10.000, 52.800),
        ("East European Plain", 38.000, 56.000), ("Extremadura", -6.200, 39.200), ("Ardèche", 4.400, 44.700),
    ],
    "cape": [
        ("Cabo da Roca", -9.500, 38.781), ("Pointe du Raz", -4.740, 48.040), ("Lizard Point", -5.207, 49.959), ("Mizen Head", -9.818, 51.450),
        ("Malin Head", -7.374, 55.381), ("Cape Wrath", -4.998, 58.625), ("Dunnet Head", -3.372, 58.672), ("Cape Matapan", 22.483, 36.386),
        ("Cape Sounion", 24.025, 37.650), ("Cape Kaliakra", 28.465, 43.361), ("Punta de Tarifa", -5.610, 36.003), ("Cabo de Gata", -2.193, 36.722),
        ("Cap de Creus", 3.317, 42.319), ("Capo Passero", 15.133, 36.688), ("Santa Maria di Leuca", 18.358, 39.795), ("Grenen", 10.650, 57.746),
        ("Dyrhólaey", -19.131, 63.403), ("Cape Greco", 34.083, 34.963),
    ],
    "island": [
        ("Isle of Skye", -6.200, 57.300), ("Isle of Mull", -5.950, 56.450), ("Islay", -6.200, 55.800), ("Lewis and Harris", -6.600, 58.100),
        ("Anglesey", -4.350, 53.270), ("Isle of Wight", -1.300, 50.680), ("Isle of Man", -4.530, 54.230), ("Jersey", -2.130, 49.210),
        ("Guernsey", -2.580, 49.450), ("Aran Islands", -9.700, 53.120), ("Achill Island", -10.000, 53.950), ("Belle-Île", -3.180, 47.330),
        ("Île de Ré", -1.430, 46.200), ("Île d'Oléron", -1.300, 45.930), ("Noirmoutier", -2.250, 47.000), ("Sylt", 8.320, 54.900),
        ("Texel", 4.790, 53.070), ("Schiermonnikoog", 6.200, 53.480), ("Rügen", 13.400, 54.430), ("Bornholm", 14.900, 55.120),
        ("Funen", 10.400, 55.300), ("Öland", 16.600, 56.700), ("Hiiumaa", 22.600, 58.900), ("Senja", 17.400, 69.300), ("Magerøya", 25.800, 71.030),
        ("Elba", 10.250, 42.780), ("Aeolian Islands", 14.9585, 38.5232), ("Gozo", 14.250, 36.040), ("Lampedusa", 12.600, 35.510), ("Pantelleria", 11.950, 36.790),
        ("Krk", 14.600, 45.080), ("Brač", 16.600, 43.320), ("Hvar", 16.700, 43.150), ("Korčula", 16.950, 42.950), ("Corfu", 19.850, 39.600),
        ("Kefalonia", 20.600, 38.250), ("Zakynthos", 20.820, 37.780), ("Euboea", 23.850, 38.500), ("Chios", 26.000, 38.400), ("Samos", 26.800, 37.730),
        ("Kos", 27.150, 36.850), ("Karpathos", 27.150, 35.600), ("Santorini", 25.430, 36.400), ("Naxos", 25.500, 37.050), ("Thasos", 24.700, 40.680),
        ("Samothrace", 25.550, 40.480), ("Westman Islands", -20.270, 63.430), ("Solovetsky Islands", 35.700, 65.080), ("Valaam", 30.950, 61.380),
        ("Gökçeada", 25.850, 40.170), ("Corsica", 9.100, 42.160), ("Greenland", -23.000, 71.200),
    ],
    "sea": [
        ("Atlantic Ocean", -18.000, 50.000), ("Barents Sea", 45.000, 70.500), ("Pechora Sea", 54.000, 69.600), ("Celtic Sea", -8.000, 50.500),
        ("Gulf of Cádiz", -7.300, 36.600), ("Strait of Messina", 15.620, 38.220), ("Strait of Bonifacio", 9.200, 41.350), ("Strait of Otranto", 19.000, 40.200),
        ("Gulf of Corinth", 22.500, 38.200), ("Kerch Strait", 36.600, 45.300), ("Denmark Strait", -23.500, 66.600), ("Levantine Sea", 31.000, 34.900),
        ("Libyan Sea", 24.500, 34.700), ("Strait of Sicily", 12.000, 37.200), ("Gulf of Taranto", 17.200, 40.000), ("Gulf of Venice", 12.900, 45.300),
        ("Kandalaksha Gulf", 33.500, 66.600), ("The Minch", -6.000, 58.000), ("Pentland Firth", -3.150, 58.700), ("Moray Firth", -3.700, 57.750),
        ("Strait of Dover", 1.450, 51.000), ("Great Belt", 10.950, 55.350), ("Oslofjord", 10.600, 59.400), ("Hardangerfjord", 6.2095, 60.1975), ("Geirangerfjord", 7.129, 62.121),
        ("Bay of Kotor", 18.6848, 42.4472), ("Greenland Sea", -12.000, 70.800), ("Gulf of Bothnia", 20.800, 62.600),
    ],
}
