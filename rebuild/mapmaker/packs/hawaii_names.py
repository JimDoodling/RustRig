"""The hand lists of names for the Hawaii pack (see names.py), in the shape the other packs keep theirs in.
A first short list so the pack builds: places and heights from general knowledge, good to a kilometre or so."""

COUNTRIES = {"US"}  # whose towns the map names
CAPITALS = {"Admin-1 capital"}  # the kinds of place, in Natural Earth's words, marked as capitals: Honolulu
NAMES_LEFT_OUT = set()  # names Natural Earth has inside the box that are not this map's to show
CREEKS = set()  # rivers that are called creeks (Natural Earth maps no river here)
RENAMED = {"Läna‘i": "Lāna‘i"}
OTHER_KIND = {}  # names Natural Earth files under a kind that does not suit them
BIG_WATERS = {"Pacific Ocean": 1.0}  # hand-placed waters and the level each shows at

# name, longitude, latitude (and for a peak, metres)
BY_HAND = {
    "town": [
        ("Hāna", -155.99, 20.757), ("Hanalei", -159.50, 22.203), ("Kaunakakai", -157.02, 21.09), ("Nā‘ālehu", -155.585, 19.065),
        ("Waimea", -155.67, 20.02), ("Pāhoa", -154.945, 19.495),
    ],
    "peak": [
        ("Mauna Kea", -155.468, 19.821, 4207), ("Mauna Loa", -155.605, 19.475, 4169), ("Haleakalā", -156.253, 20.71, 3055),
        ("Hualālai", -155.864, 19.689, 2521), ("Pu‘u Kukui", -156.586, 20.891, 1764), ("Kawaikini", -159.497, 22.058, 1598),
        ("Kamakou", -156.868, 21.106, 1512), ("Ka‘ala", -158.142, 21.508, 1220), ("Lāna‘ihale", -156.873, 20.812, 1026),
    ],
    "landmark": [("Kīlauea", -155.283, 19.407), ("Waimea Canyon", -159.66, 22.07), ("Diamond Head", -157.805, 21.262)],
    "cape": [("Ka Lae", -155.68, 18.915), ("Ka‘ena Point", -158.28, 21.575)],
    "sea": [("Pacific Ocean", -158.6, 19.9), ("Kaiwi Channel", -157.45, 21.25), ("‘Alenuihāhā Channel", -156.0, 20.4)],
}
