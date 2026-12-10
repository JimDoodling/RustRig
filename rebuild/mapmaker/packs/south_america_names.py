"""The South America pack's names: the hand lists the names step (names.py) is told. Natural Earth has the
cities, the big rivers, lakes, ranges and seas; GeoNames (cities.json) has the towns. Here are put in the small
overland towns, the peaks, salt flats, deserts, ranges, capes, islands and sights a driver would look for. The
peaks, salt flats, deserts and ranges are from Muse's list of 2026-12-10 as the critics checked it (two rounds);
the rest are from general knowledge, good to a few kilometres. Checked against the heights and the land cover by
check_names_on_land.py.

Spelling: the local Spanish or Portuguese spelling with its accents (Potosí, Brasília), as road signs write it,
except where an English name is the one a driver knows (Amazon River, Cape Horn, Falkland Islands). Places whose
sovereignty is disputed are named by their English name without taking a side."""

CAPITALS = {"Admin-0 capital"}
NAMES_LEFT_OUT = {"SOUTH AMERICA", "AMAZONIA", "Isthmus of Panama", "Is. de Panamá",
    # Natural Earth's copies of names the hand list below has (from Muse's checked list), or misspelt
    "Cerro Aconcagua", "Nevado Ojos del Salado", "Nevado Huascarán", "Volcán Llullaillaco", "Cerro Tupungato", "Nevado Sajama",
    "Nevado Coropuna", "Nevado Illimani", "Nevado Auzangate", "Cerro San Valentín", "Monte Tronador", "Monte Fitz Roy", "Volcaán Villarrica",
    "Mount Roraima", "Torres del Paine", "Salto Angel", "Iguazu Falls", "Desierto De Atacama", "Caatingas", "Cabo de Hornos",
    "Estrecho de Magellanes", "Cord. de Mérida", "Golfo de Guayaquil", "Ilha de Marajó", "Isla de Chiloé", "Margarita", "Península de Taitao"}  # names Natural Earth has in the box that are not this map's to show
TOWNS_LEFT_OUT = set()
CREEKS = set()
RENAMED = {"Is. Malvinas": "Falkland Islands", "Falkland Is.": "Falkland Islands", "Tierra del Fuego I.": "Tierra del Fuego",
    "Cero Raya": "Cerro Raya", "Serra dos Carajás-Pico": "Serra dos Carajás", "Cord. Central": "Cordillera Central", "Cord. Occidental": "Cordillera Occidental",
    "S. do Piaui": "Serra do Piauí", "S. do Cachimbo": "Serra do Cachimbo", "S. Dourada": "Serra Dourada", "S. dos Gradaús": "Serra dos Gradaús",
    "S. de Pakaraima": "Pakaraima Mountains", "Lago de  Erepecu": "Lago de Erepecu", "Repressa de Jupia": "Represa de Jupiá",
    "Represa Agua Vermetha": "Represa Água Vermelha", "Professor Doctor Ingenieur W. J. Van Blommestein Meer": "Brokopondo Reservoir",
    "Bay Inútil": "Bahía Inútil", "Island San Félix": "Isla San Félix", "Island San Ambrosio": "Isla San Ambrosio",
    "Island Alejandro Selkirk": "Isla Alejandro Selkirk", "Island Robinson Crusoe": "Isla Robinson Crusoe", "Tierra Del Fuego": "Tierra del Fuego",
    "Nahuel Huapí": "Nahuel Huapi", "Lago Nahuel Huapí": "Lago Nahuel Huapi"}
OTHER_KIND = {"Darien Gap": "country"}
BIG_WATERS = {"Pacific Ocean": 1.0, "Atlantic Ocean": 1.0, "Caribbean Sea": 1.0}

# name, longitude, latitude (and for a peak, metres)
BY_HAND = {
    "town": [  # small towns on the overland routes that the lists may miss
        ("San Pedro de Atacama", -68.202, -22.91), ("Uyuni", -66.825, -20.463), ("Nazca", -74.937, -14.828), ("Tupiza", -65.716, -21.444),
        ("Villazón", -65.594, -22.087), ("Humahuaca", -65.350, -23.205), ("Purmamarca", -65.500, -23.745), ("Cafayate", -65.976, -26.073),
        ("Fiambalá", -67.608, -27.687), ("Antofagasta de la Sierra", -67.405, -26.060), ("Tinogasta", -67.565, -28.067), ("Chilecito", -67.495, -29.163),
        ("Malargüe", -69.585, -35.475), ("Chos Malal", -70.270, -37.379), ("Esquel", -71.309, -42.911), ("El Chaltén", -72.886, -49.331),
        ("El Calafate", -72.276, -50.340), ("Perito Moreno", -70.930, -46.590), ("Gobernador Gregores", -70.250, -48.750), ("Puerto Natales", -72.507, -51.723),
        ("Ushuaia", -68.303, -54.801), ("Río Grande", -67.700, -53.787), ("Porvenir", -70.369, -53.295), ("Puerto Williams", -67.617, -54.934),
        ("Coyhaique", -72.067, -45.571), ("Chaitén", -72.709, -42.917), ("Cochrane", -72.550, -47.254), ("Villa O'Higgins", -72.566, -48.467),
        ("Puerto Río Tranquilo", -72.669, -46.624), ("Futaleufú", -71.867, -43.185), ("Putre", -69.560, -18.195), ("Ollagüe", -68.256, -21.224),
        ("Colchani", -66.910, -20.300), ("Villa Mar", -67.507, -21.762), ("Quetena Chico", -67.400, -22.258), ("Coroico", -67.726, -16.191),
        ("Rurrenabaque", -67.528, -14.441), ("Riberalta", -66.067, -11.008), ("Guayaramerín", -65.358, -10.826), ("Cobija", -68.769, -11.026),
        ("Puerto Maldonado", -69.189, -12.593), ("Iñapari", -69.583, -10.950), ("Assis Brasil", -69.573, -10.942), ("Humaitá", -63.020, -7.506),
        ("Lábrea", -64.798, -7.259), ("Careiro", -60.355, -3.767), ("Realidade", -63.233, -7.050), ("Itaituba", -55.983, -4.276),
        ("Jacareacanga", -57.776, -6.222), ("Novo Progresso", -55.380, -7.140), ("Poconé", -56.623, -16.257), ("Porto Jofre", -56.773, -17.364),
        ("Corumbá", -57.653, -19.009), ("Bonito", -56.483, -21.127), ("Filadelfia", -60.033, -22.350), ("Mariscal Estigarribia", -60.617, -22.030),
        ("Infante Rivarola", -62.268, -21.660), ("Boyuibe", -63.283, -20.433), ("Lethem", -59.800, 3.380), ("Santa Elena de Uairén", -61.110, 4.601),
        ("Pacaraima", -61.147, 4.479), ("Annai", -59.120, 3.950), ("Kurupukari", -58.680, 4.670), ("Mitú", -70.234, 1.253),
        ("Leticia", -69.940, -4.215), ("Tabatinga", -69.938, -4.253), ("Nuquí", -77.270, 5.710), ("Cabo de la Vela", -72.170, 12.200),
        ("Punta Gallinas", -71.668, 12.450), ("Uribia", -72.267, 11.714), ("Barreirinhas", -42.826, -2.757), ("Atins", -42.742, -2.570),
        ("Jijoca de Jericoacoara", -40.512, -2.893), ("Chachapoyas", -77.869, -6.229), ("Huaraz", -77.528, -9.527), ("Caraz", -77.810, -9.048),
        ("Chivay", -71.598, -15.637), ("Ollantaytambo", -72.263, -13.258), ("Aguas Calientes", -72.525, -13.155), ("Paracas", -76.252, -13.836),
        ("Baños", -78.424, -1.396), ("Tena", -77.814, -0.989), ("Coca", -76.987, -0.462), ("Vilcabamba", -79.218, -4.262),
        ("Diamantina", -43.600, -18.249), ("Lençóis", -41.390, -12.562), ("Alto Paraíso de Goiás", -47.510, -14.133), ("São Raimundo Nonato", -42.700, -9.015),
    ],
    "peak": [  # from Muse's checked list. Natural Earth has some of them too; check_names_on_land.py lists those twice
        ("Aconcagua", -70.0117, -32.6531, 6961), ("Ojos del Salado", -68.541, -27.109, 6893), ("Monte Pissis", -68.783, -27.75, 6792), ("Cerro Bonete", -68.75, -28.017, 6759),
        ("Tupungato", -69.771, -33.353, 6570), ("Mercedario", -70.1125, -31.9792, 6720), ("Llullaillaco", -68.531, -24.72, 6739), ("Incahuasi", -68.297, -27.033, 6621),
        ("Huascarán", -77.6, -9.117, 6768), ("Yerupajá", -76.9, -10.267, 6634), ("Salkantay", -72.5444, -13.3336, 6271), ("Ausangate", -71.231, -13.789, 6380),
        ("Sajama", -68.883, -18.1, 6542), ("Illimani", -67.785, -16.654, 6438), ("Ancohuma", -68.541, -15.853, 6427), ("Huayna Potosí", -68.154, -16.263, 6088),
        ("Chimborazo", -78.8175, -1.4692, 6263), ("Cotopaxi", -78.4378, -0.6806, 5897), ("Cayambe", -77.9889, 0.025, 5790), ("Antisana", -78.1408, -0.4814, 5753),
        ("El Misti", -71.409, -16.294, 5821), ("Alpamayo", -77.6537, -8.8792, 5947), ("Pico Bolívar", -71.0458, 8.5417, 4978), ("Pico Humboldt", -70.9961, 8.5497, 4925),
        ("Pico Cristóbal Colón", -73.687, 10.838, 5713), ("Nevado del Ruiz", -75.323, 4.893, 5321), ("Nevado del Tolima", -75.3294, 4.6583, 5276),
        ("Fitz Roy", -73.0432, -49.2713, 3405), ("Cerro Torre", -73.1, -49.29, 3128), ("Cerro Paine Grande", -73.0867, -50.9951, 2884), ("Monte Roraima", -60.7625, 5.1433, 2810),
        ("Pico da Neblina", -66.0067, 0.8047, 2995), ("Licancabur", -67.883, -22.833, 5916), ("Parinacota", -69.142, -18.166, 6348), ("Lanín", -71.500, -39.637, 3776),
        ("Osorno", -72.493, -41.100, 2652), ("Villarrica", -71.939, -39.420, 2847), ("Tronador", -71.883, -41.157, 3470), ("San Valentín", -73.333, -46.595, 4058),
        ("Sangay", -78.341, -2.005, 5230), ("Tungurahua", -78.442, -1.467, 5023), ("Coropuna", -72.651, -15.517, 6377), ("Pico da Bandeira", -41.797, -20.434, 2892),
    ],
    "landmark": [  # salt flats from Muse's checked list, and sights
        ("Salar de Uyuni", -67.489, -20.134), ("Salar de Atacama", -68.25, -23.5), ("Salar de Coipasa", -68.133, -19.383), ("Salinas Grandes", -65.8, -23.6),
        ("Salar de Arizaro", -67.733, -24.717), ("Salar del Hombre Muerto", -67.1, -25.333), ("Salar de Maricunga", -69.1, -27.0), ("Salinas Grandes", -64.9, -29.9),
        ("Iguazú Falls", -54.437, -25.686), ("Angel Falls", -62.536, 5.967), ("Kaieteur Falls", -59.480, 5.175), ("Machu Picchu", -72.545, -13.163),
        ("Nazca Lines", -75.130, -14.735), ("Laguna Colorada", -67.783, -22.200), ("Laguna Verde", -67.817, -22.792), ("Valle de la Luna", -68.300, -22.920),
        ("Perito Moreno Glacier", -73.050, -50.480), ("Torres del Paine", -73.000, -50.950), ("Colca Canyon", -71.900, -15.610), ("Quebrada de Humahuaca", -65.380, -23.300),
        ("Talampaya", -67.850, -29.800), ("Ischigualasto", -67.950, -30.150), ("Marble Caves", -72.615, -46.655), ("Caño Cristales", -73.790, 2.260),
        ("Serra da Capivara", -42.550, -8.830), ("Chapada dos Veadeiros", -47.700, -14.100), ("Chapada Diamantina", -41.400, -12.700), ("Tatacoa", -75.167, 3.233),
        ("Mamirauá", -64.900, -2.300), ("Emas National Park", -52.900, -18.100), ("Kaa-Iya", -61.000, -19.000), ("Chingaza", -73.750, 4.600),
        ("Pan de Azúcar", -70.600, -26.100), ("Ojos del Caburé", -64.130, -22.860),
    ],
    "desert": [
        ("Atacama Desert", -69.25, -23.5), ("Sechura Desert", -80.4, -5.75), ("Patagonian Desert", -69.0, -46.0), ("Monte Desert", -68.5, -32.5),
        ("La Guajira Desert", -71.5978, 12.0717), ("Puna de Atacama", -67.500, -25.500), ("Altiplano", -67.800, -18.500),
    ],
    "range": [
        ("Cordillera Occidental", -72.0, -15.5), ("Cordillera Oriental", -68.5, -16.0), ("Cordillera Blanca", -77.583, -9.167), ("Cordillera Real", -68.25, -16.25),
        ("Sierra Nevada de Santa Marta", -73.72, 10.867), ("Cordillera de Mérida", -71.167, 8.667), ("Cordillera de la Costa", -71.75, -33.0), ("Cordillera Darwin", -69.25, -54.75),
        ("Serra do Mar", -48.0, -24.5), ("Serra da Mantiqueira", -44.75, -22.417), ("Sierras de Córdoba", -64.75, -31.5), ("Guiana Highlands", -62.0, 5.0),
        ("Cordillera Huayhuash", -76.900, -10.300), ("Serra do Espinhaço", -43.600, -17.500), ("Sierra de la Ventana", -61.950, -38.130),
    ],
    "country": [
        ("Pantanal", -57.0, -18.0), ("Gran Chaco", -61.5, -22.5), ("Pampas", -61.5, -35.5), ("Llanos", -69.0, 6.5), ("Cerrado", -48.0, -14.0),
        ("Caatinga", -40.5, -8.5), ("Gran Sabana", -61.3, 5.2), ("Patagonia", -68.5, -44.0), ("Yungas", -66.5, -16.5), ("Mato Grosso", -55.5, -13.0),
        ("Chiquitanía", -61.0, -17.0), ("Tierra del Fuego", -68.5, -54.0), ("Araucanía", -72.3, -38.7), ("Gran Pajonal", -74.5, -11.0),
    ],
    "cape": [
        ("Cape Horn", -67.272, -55.977), ("Punta Gallinas", -71.668, 12.458), ("Ponta do Seixas", -34.793, -7.155), ("Península Valdés", -64.0, -42.5),
        ("Paraguaná Peninsula", -70.0, 11.9), ("Taitao Peninsula", -75.0, -46.4), ("Brunswick Peninsula", -71.3, -53.5), ("Cabo San Diego", -65.130, -54.650),
    ],
    "island": [
        ("Chiloé", -73.9, -42.6), ("Isla de los Estados", -64.3, -54.8), ("Marajó", -49.5, -0.9), ("Isla Margarita", -63.95, 11.0),
        ("Falkland Islands", -59.5, -51.75), ("South Georgia", -36.7, -54.3), ("Ilha Grande", -44.25, -23.15), ("Ilha de Santa Catarina", -48.5, -27.6),
    ],
    "sea": [
        ("Pacific Ocean", -78.0, -30.0), ("Atlantic Ocean", -38.0, -25.0), ("Caribbean Sea", -76.0, 12.5), ("Drake Passage", -64.0, -55.8),
        ("Strait of Magellan", -70.5, -53.2), ("Beagle Channel", -68.0, -54.88), ("Río de la Plata", -57.0, -35.0), ("Golfo San Jorge", -66.5, -46.0),
        ("Golfo San Matías", -64.5, -41.5), ("Gulf of Guayaquil", -80.3, -3.0), ("Gulf of Venezuela", -71.0, 11.5), ("Gulf of Paria", -62.0, 10.4),
        ("Golfo de Penas", -75.3, -47.4), ("Bahía Blanca", -62.0, -39.0), ("Todos os Santos Bay", -38.6, -12.8),
    ],
}
