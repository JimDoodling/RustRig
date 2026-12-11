"""The Ross Sea pack: McMurdo Sound and Ross Island (McMurdo Station, Scott Base, Erebus and Terror, the capes of
Scott's and Shackleton's huts), the McMurdo Dry Valleys, Victoria Land's coast north past the Drygalski Ice Tongue
and Terra Nova Bay (Mario Zucchelli, Jang Bogo, Qinling) to Cape Hallett and Cape Adare, the western Ross Ice Shelf
and the Transantarctic Mountains south to the Byrd and Beardmore Glaciers and the Queen Alexandra Range (Mount
Kirkpatrick).

The box stops at 179.9 E, short of the date line: the map grid is plain longitude and latitude with its west edge
less than its east (grid.py), the height tiles have no column past 180 (heights.py), and the game reads a pack's
places and names in that one run of longitude, so a box across 180 would need all of them taught to wrap. The Ross
Ice Shelf's eastern half (to 155 W), Roosevelt Island, the Leverett Glacier (147.6 W), up which the McMurdo-South
Pole traverse climbs to the plateau, and the Axel Heiberg are past it and are not on the map; the traverse's first
leg, across the McMurdo and Ross Ice Shelves south-east from McMurdo, is. The south edge is 85 S, where the height
tiles (web Mercator, to 85.05 S) stop: the sea's depths come from them, though the land's heights here do not.

Antarctica is not mapped the way the other packs are: the land cover, the land's heights and the sand come from
packs/antarctica.py (Copernicus DEM heights, Ecoregions 2017's ice-free outlines, snow and ice everywhere else).
The Ross Ice Shelf is land at the height of its top, some 45 to 50 m above the sea at its front and rising to the
south. The sea ice of McMurdo Sound is not drawn. Every ecoregion that reaches the land of the box is kept: the
Antarctic tundra of the ice-free ground (North and South Victoria Land, the Transantarctic Mountains), and Rock and
Ice for the ice."""
import sys

from packs import antarctica
from packs.ross_sea_names import BIG_WATERS, BY_HAND, CAPITALS, CREEKS, NAMES_LEFT_OUT, OTHER_KIND, RENAMED, STATIONS, TOWNS_FIRST, TOWNS_LEFT_OUT, TOWNS_SIDE_BY_SIDE  # the hand lists of names

NAME = "Ross Sea"
WEST, EAST = 157.0, 179.9  # from the polar plateau west of the Dry Valleys and the Byrd Glacier (159 E) to just short of the
# date line (see above)
NORTH, SOUTH = -71.0, -85.0  # -71.0 takes in Cape Adare (-71.3) and Robertson Bay; -85.0 Mount Kaplan (-84.55), Mount
# Kirkpatrick (-84.33) and the head of the Beardmore Glacier
WIDTH = 13282  # pixels across: the grid's pixels are square in degrees (grid.py). 22.9 by 14 degrees makes the height 8120
# (exactly, and even, as the land map needs: the width a multiple of 229 and even), 107.8 million pixels, under the
# Middle East's 119.7 million. A pixel is 192 m north to south, and east to west 62 m at the north edge, 40 m at 78 S
# and 17 m at the south edge: a pixel is 3 times taller than wide on the ground at Cape Adare, 5 times at McMurdo and
# 11 times at the Beardmore's head (Siberia's is 5 times at its north edge)
MEND_HEIGHTS = True
COUNTRIES = {"AQ"}  # whose places map.json lists: Natural Earth's Antarctic stations. The map's names of the stations are
# all put in by hand (see the names module)

REALMS = ("Antarctica", "N/A")  # of Ecoregions 2017: the Antarctic tundra ecoregions are the ice-free ground's own outlines;
# the ice between them is Rock and Ice, realm N/A
ECOREGIONS_LEFT_OUT = ()
RIVER_FILES = ("ne_10m_rivers_lake_centerlines",)  # of Natural Earth: it maps none here (the Onyx River is too small)
LAKE_FILES = ("ne_10m_lakes",)

# The ground (see packs/antarctica.py): as the Peninsula pack's. Snow does not lie on ground steeper than about 40 degrees;
# bare ground steeper than ROCK's slope is rock, gentler is gravel (dirt): the Dry Valleys' floors. A judgement
STEEP_BARE = 0.85
ROCK = {"bare": 2.0, "slope": 0.25}  # bare: never (a share over 1) - rock only by slope
SAND = "packs.ross_sea"  # this module's find, below
SAND_STEEPEST = 0.15
SAND_PATCHES = [  # name, longitude, latitude, half width (km east-west), half height (km north-south): ovals in which the
    # gentle ice-free ground is sand: Ross Island's volcanic scoria and ash (general knowledge: the cones and flows of
    # Hut Point Peninsula, and the capes of the huts and the penguin colonies)
    ("Hut Point Peninsula", 166.75, -77.81, 5.0, 6.0), ("Cape Royds", 166.20, -77.55, 2.0, 1.5),
    ("Cape Evans", 166.42, -77.635, 1.5, 1.2), ("Cape Bird", 166.45, -77.22, 3.0, 2.0), ("Cape Crozier", 169.25, -77.46, 3.0, 2.0),
]

COVER_COLOURS = {  # what each kind of cover looks like from above
    "tree": (34, 58, 40), "shrub": (96, 102, 70), "grass": (110, 120, 84), "crop": (150, 150, 94),
    "built": (118, 116, 112), "bare": (84, 84, 88), "wetland": (88, 100, 78), "water": (72, 132, 170),
    "snow": (229, 234, 241), "moss": (96, 110, 74),
}
BIOME_COLOURS = {  # by Ecoregions 2017's biome
    "Tundra": {"bare": (80, 80, 88)},  # the ice-free ground: the Dry Valleys' grey gravel (Muse's #4D4F5C), dark rock
    "N/A": {"bare": (70, 66, 62)},  # Rock and Ice: cliffs and ridges bare of snow
}
SURFACE_TINT = {  # the surface the rig will meet shows through the cover: its colour, and how strongly
    "mud": ((84, 76, 62), 0.35), "sand": ((61, 61, 59), 0.6), "dunes": ((61, 61, 59), 0.6),  # Ross Island's scoria (Muse's volcanic debris #3D3D3B)
    "dirt": ((86, 88, 100), 0.45),  # the Dry Valleys' gravel (Muse's ground-level #4D4F5C, a little lifted for the sun)
    "rock": ((62, 56, 50), 0.45),   # dark basalt and dolerite (Muse's #3A352F, #382D23, lifted a little for the sunlit faces)
    "ice": ((236, 240, 245), 0.5),  # firn and the ice shelf's top (Muse's #E8EBEF, #E9EDF2)
}

CREDITS = antarctica.CREDITS


def ground(grid, work, metres):
    return antarctica.ground(grid, work, metres, sys.modules[__name__])


def find(grid, work, cover, slope, pack):
    return antarctica.find(grid, work, cover, slope, pack)
