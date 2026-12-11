"""The Antarctic Peninsula pack: Graham Land and the north of Palmer Land, with the South Shetland Islands (King
George Island's stations, Livingston, Deception Island's flooded caldera), Elephant Island, the Trinity Peninsula,
Joinville and James Ross Islands, Seymour Island, the Palmer Archipelago (Anvers, Brabant), the Gerlache Strait and
the west coast down past Vernadsky to Adelaide Island and Marguerite Bay, the north end of Alexander Island and the
George VI Ice Shelf, and on the Weddell side the Larsen C Ice Shelf. The box stops at 72 S, short of the Ronne Ice
Shelf and the base of the Peninsula; the South Orkneys (45 W) lie east of it.

Antarctica is not mapped the way the other packs are: the land cover, the land's heights and the sand come from
packs/antarctica.py (Copernicus DEM heights, Ecoregions 2017's ice-free outlines, snow and ice everywhere else).
The ice shelves are land at the height of their top: Larsen C stands some 30 to 50 m above the sea at its front.
The sea ice is not drawn. Every ecoregion that reaches the land of the box is kept: the Antarctic tundra of the
ice-free ground, and Rock and Ice for the ice."""
import sys

from packs import antarctica
from packs.antarctic_peninsula_names import BIG_WATERS, BY_HAND, CAPITALS, CREEKS, NAMES_LEFT_OUT, OTHER_KIND, RENAMED, STATIONS, TOWNS_FIRST, TOWNS_LEFT_OUT, TOWNS_SIDE_BY_SIDE  # the hand lists of names

NAME = "Antarctic Peninsula"
WEST, EAST = -70.5, -53.5  # from Adelaide Island's west coast (-69.4), Marguerite Bay and the north end of Alexander Island
# (to -70.5) to Elephant and Clarence Islands (-54.1) and the Weddell Sea off Larsen C
NORTH, SOUTH = -61.0, -72.0  # -61.0 takes in the South Shetlands (King George Island's north coast, -61.9) and Elephant
# Island (-61.05 at its north); -72.0 the George VI Ice Shelf's north half, Fossil Bluff, Mount Jackson (-71.4)
WIDTH = 13260  # pixels across: the grid's pixels are square in degrees (grid.py). 17 by 11 degrees makes the height 8580
# (exactly, and even, as the land map needs: the width a multiple of 34), 113.8 million pixels, under the Middle East's
# 119.7 million (the most the builder's memory holds). A pixel is 142 m north to south, and east to west 69 m at the
# north edge, 44 m at the south: a pixel is 2 to 3 times taller than wide on the ground
MEND_HEIGHTS = True
COUNTRIES = {"AQ"}  # whose places map.json lists: Natural Earth's Antarctic stations. The map's names of the stations are
# all put in by hand (see the names module)

REALMS = ("Antarctica", "N/A")  # of Ecoregions 2017: the Antarctic tundra ecoregions are the ice-free ground's own outlines;
# the ice between them is Rock and Ice, realm N/A
ECOREGIONS_LEFT_OUT = ()
RIVER_FILES = ("ne_10m_rivers_lake_centerlines",)  # of Natural Earth: it maps none here
LAKE_FILES = ("ne_10m_lakes",)

# The ground (see packs/antarctica.py). Snow does not lie on ground steeper than about 40 degrees: a rise of STEEP_BARE
# over a pixel is bare however the outlines have it (the Peninsula's fjord walls and the ridges of Anvers and Brabant).
# Bare ground steeper than ROCK's slope is rock, gentler is gravel (dirt). Tried on the Copernicus heights before the
# build (2026-12-11): see the build log for the shares. A judgement.
STEEP_BARE = 0.85
ICE_FREE_LEFT_OUT = ("Scotia Sea Islands tundra",)  # its outlines are the South Shetlands' whole coastlines, ice caps and all; the
# Northwest Antarctic Peninsula tundra has their ice-free ground (the Fildes Peninsula, Deception's ash slopes) outline by outline
ROCK = {"bare": 2.0, "slope": 0.25}  # bare: never (a share over 1) - rock only by slope
SAND = "packs.antarctic_peninsula"  # this module's find, below
SAND_STEEPEST = 0.15
SAND_PATCHES = [  # name, longitude, latitude, half width (km east-west), half height (km north-south): ovals in which the
    # gentle ice-free ground is sand. Deception Island's black ash beaches and ash flats (Whalers Bay, Pendulum Cove, Telefon
    # Bay, Baily Head: Muse's checked coast list), the whole island but its glaciers
    ("Deception Island", -60.64, -62.96, 8.0, 7.5),
]

COVER_COLOURS = {  # what each kind of cover looks like from above
    "tree": (34, 58, 40), "shrub": (96, 102, 70), "grass": (110, 120, 84), "crop": (150, 150, 94),
    "built": (120, 116, 110), "bare": (92, 84, 74), "wetland": (88, 100, 78), "water": (72, 132, 170),
    "snow": (229, 234, 241), "moss": (96, 110, 74),
}
BIOME_COLOURS = {  # by Ecoregions 2017's biome
    "Tundra": {"bare": (90, 82, 72)},  # the ice-free ground: dark rock and gravel (Muse's bare rock #382D23 is the overcast
    # dark end; sunlit granite and the South Shetlands' gravel read lighter, #6E675C)
    "N/A": {"bare": (78, 70, 62)},  # Rock and Ice: cliffs and ridges bare of snow in the ice sheet
}
SURFACE_TINT = {  # the surface the rig will meet shows through the cover: its colour, and how strongly
    "mud": ((84, 76, 62), 0.35), "sand": ((52, 48, 44), 0.6), "dunes": ((52, 48, 44), 0.6),  # Deception's black ash (Muse's #2E2A26, #3E3A36)
    "dirt": ((110, 103, 92), 0.4),  # the Fildes Peninsula's gravel (Muse's #6E675C)
    "rock": ((66, 56, 46), 0.45),   # Muse's bare rock #382D23, lifted a little for the sunlit faces
    "ice": ((236, 240, 245), 0.5),  # firn and the ice shelves' top (Muse's #E8EBEF, #E9EDF2)
}

CREDITS = antarctica.CREDITS


def ground(grid, work, metres):
    return antarctica.ground(grid, work, metres, sys.modules[__name__])


def find(grid, work, cover, slope, pack):
    return antarctica.find(grid, work, cover, slope, pack)
