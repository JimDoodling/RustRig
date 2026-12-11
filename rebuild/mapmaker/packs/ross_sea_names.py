"""The Ross Sea pack's names: the hand lists the names step (names.py) is told. Natural Earth has Victoria Land, Ross
Island, Coulman Island, the Transantarctic Mountains and three of their ranges, Cape Adare, Minna Hook and the
highest peaks; it has McMurdo Station, Scott Base and Zucchelli too, but the stations are all put in here by hand from
Muse's checked station and hub lists (COMNAP's positions, with the critics' fixes). Antarctica has no towns: the
stations are the map's towns, the places a job starts and ends. Peaks, capes, glaciers, ranges, ice shelves and
islands are from Muse's lists of 2026-12-10 as the critics checked them; the rest (Gondwana Station and Marble
Point, a few islands, valleys, bays and ranges) are from general knowledge, good to a few kilometres. Checked against
the map's own land by check_names_on_land.py (with a land cover made from the built surfaces: WorldCover stops at
60 S) and the peaks against the map's own heights (the height tiles the checker reads are wrong here). Zucchelli,
Cape Adare, Cape Crozier and Beaufort and Franklin Islands, which fell into the sea on this map's coastline, were put
on the nearest land. Mount Discovery is put on the summit the map's heights have (2,674 m), 7 km from Muse's point,
which is marked approximate. Mount Murchison stands at Muse's point, though the map's heights reach only 2,667 m
within 8 km of it (the Copernicus heights may be low there).

The box stops at 179.9 E: the Ross Ice Shelf's middle and the Ross Sea's (Muse's labels at 175 W) are past it, so both
are named on their western parts. The map names no countries and no claims."""

CAPITALS = set()
NAMES_LEFT_OUT = {
    "McMurdo Sound",  # Natural Earth's middle of the sound falls 200 km north of it, off the Drygalski Ice Tongue: by hand
    "Shackleton Coast",  # a coast: put in as country by hand
    "Cape Adare",  # Natural Earth's point is a few km off: the Treaty's position by hand
    # peaks whose Natural Earth height is not Muse's checked one (names.py's peaks() takes no notice of RENAMED): by hand
    "Mount Erebus", "Mount Minto", "Mount Lister",
}
TOWNS_LEFT_OUT = {"Zucchelli Station", "Scott Base", "McMurdo Station"}  # Natural Earth's stations: put in by hand

STATIONS = [  # name, longitude, latitude[, metres of bare ground about it]: the stations, from Muse's checked list (COMNAP's
    # positions as the critics fixed them), then general knowledge (Gondwana, Marble Point). Year-round first
    ("McMurdo Station", 166.668, -77.848, 900), ("Scott Base", 166.768, -77.849, 300), ("Jang Bogo Station", 164.202, -74.617, 400),
    ("Qinling Station", 163.715, -74.934, 400), ("Mario Zucchelli Station", 164.1213, -74.6950, 450),
    ("Gondwana Station", 164.217, -74.633, 200), ("Marble Point", 163.683, -77.417, 300),
]
TOWNS = [  # and where jobs start that is no station: Phoenix Airfield, the compacted-snow runway on the McMurdo Ice Shelf
    # (Muse's checked hub list). Its ground is left snow
    ("Phoenix Airfield", 166.754, -77.957),
]
TOWNS_FIRST = ("McMurdo Station", "Scott Base", "Mario Zucchelli Station", "Jang Bogo Station", "Qinling Station", "Phoenix Airfield",
               "Marble Point", "Gondwana Station")
TOWNS_SIDE_BY_SIDE = set(TOWNS_FIRST)  # McMurdo and Scott Base stand 2 km apart, Jang Bogo and Gondwana 2 km: all are kept
CREEKS = set()
RENAMED = {}
OTHER_KIND = {}
BIG_WATERS = {"Ross Sea": 1.0}

# name, longitude, latitude (and for a peak, metres)
BY_HAND = {
    "town": [(name, lon, lat) for name, lon, lat, *_ in STATIONS] + TOWNS,
    "peak": [  # from Muse's checked list (heights and places from each peak's own article)
        ("Mount Erebus", 167.153, -77.530, 3794), ("Mount Terror", 168.533, -77.517, 3230), ("Mount Elizabeth", 168.383, -83.900, 4480),
        ("Mount Markham", 161.350, -82.850, 4350), ("Mount Minto", 168.753, -71.786, 4165), ("Mount Miller", 165.800, -83.333, 4160),
        ("Mount Lister", 162.685, -78.061, 4025), ("Mount Murchison", 165.500, -73.450, 3500), ("Mount Melbourne", 164.700, -74.350, 2730),
        ("Mount Morning", 163.500, -78.500, 2723), ("Mount Discovery", 165.018, -78.372, 2680),
    ],
    "landmark": [  # the glaciers (Muse's checked list) and the huts' capes' sights
        ("Byrd Glacier", 159.0, -80.333), ("Beardmore Glacier", 171.0, -83.75), ("David Glacier", 161.256, -75.333),
        ("Taylor Valley visitor zone", 163.0569, -77.6264),  # the Dry Valleys' one visitor site (Muse's checked surfaces list)
    ],
    "range": [  # Muse's checked list, then the ranges of its peaks (general knowledge, set over their middles)
        ("Queen Elizabeth Range", 161.5, -83.333), ("Royal Society Range", 162.7, -78.15), ("Hughes Range", 175.2, -84.4),
        ("Holland Range", 166.0, -83.2), ("Mountaineer Range", 165.6, -73.2),
    ],
    "country": [
        ("McMurdo Dry Valleys", 162.52, -77.47),  # Muse's checked wild places
        ("Ross Ice Shelf", 172.0, -81.0), ("McMurdo Ice Shelf", 166.8, -78.1), ("Drygalski Ice Tongue", 164.6, -75.4),
        ("Shackleton Coast", 162.04, -82.6), ("Wright Valley", 161.8, -77.52), ("Victoria Valley", 161.9, -77.38),
    ],
    "cape": [  # Muse's checked list (the Antarctic Treaty's positions where it gives them)
        ("Cape Adare", 170.2134, -71.3063), ("Cape Evans", 166.421, -77.637), ("Cape Royds", 166.169, -77.553),
        ("Cape Bird", 166.483, -77.217), ("Cape Crozier", 169.2722, -77.4534), ("Cape Hallett", 170.217, -72.317),
        ("Cape Washington", 165.417, -74.650),
    ],
    "island": [  # general knowledge
        ("Inexpressible Island", 163.70, -74.90), ("Beaufort Island", 166.9483, -76.9334), ("Franklin Island", 168.3233, -76.0491),
        ("Black Island", 166.25, -78.20), ("White Island", 167.40, -78.13),
    ],
    "sea": [  # general knowledge, as the box has them
        ("Ross Sea", 176.0, -74.0), ("McMurdo Sound", 165.6, -77.45), ("Terra Nova Bay", 164.6, -74.85), ("Robertson Bay", 170.0, -71.45),
        ("Wood Bay", 165.6, -74.2),
    ],
}
