"""Which plants and things each continent pack is painted with, and the painters that make them.

Australia's are plants.KINDS. North America's are its own modules' kinds, with the Australian-painted
kinds that serve there as they are (stone is stone, and a fallen log is a fallen log)."""
import forms
import jp_broadleaf
import jp_conifers
import jp_ground
import mounds
import na_broadleaf
import na_conifers
import na_dryland
import na_ground
import na_things
import af_ground
import af_succulents
import af_trees
import eu_ground
import eu_shrubs
import eu_trees
import plants
import sa_ground
import sa_palms
import sa_trees
import stone
import timber
import tufts
import wood

SERVE_IN_NORTH_AMERICA = (
    "granite_boulder", "granite_tor", "granite_sheet", "granite_mossy", "sandstone_rock", "sandstone_ledge", "sandstone_red_rock",
    "sandstone_red_ledge", "sandstone_buff_rock", "sandstone_buff_ledge", "limestone_pavement", "limestone_karren", "limestone_floaters",
    "basalt_rock", "basalt_heap", "quartz_blow", "log_wet", "log_dry", "log_arid", "log_river", "dead_tree", "reeds", "bracken",
    "blackberry", "pasture", "dry_grass", "green_tussock", "wheat", "sugar_cane", "tree_fern",
)
NORTH_AMERICA = (na_conifers, na_broadleaf, na_dryland, na_ground, na_things)

# Japan's own kinds are in the jp_ modules; these painted for the other packs serve there as they are: its stone,
# logs, lava, reeds, bracken and fields, the tree fern, pandanus, cycad and mangrove of its subtropical south, the
# heath and lichen of its high mountains, and a few trees close enough to Japan's own to stand in for them
# (paper_birch for the Japanese white birch, western_hemlock for tsuga, river_willow, cattail)
SERVE_IN_JAPAN_FROM_AUSTRALIA = (
    "granite_boulder", "granite_mossy", "granite_tor", "sandstone_rock", "sandstone_ledge", "limestone_karren", "limestone_pavement",
    "basalt_rock", "basalt_heap", "log_wet", "log_river", "dead_tree", "reeds", "bracken", "pasture", "green_tussock", "wheat",
    "sugar_cane", "tree_fern", "pandanus", "cycad", "mangrove",
)
SERVE_IN_JAPAN_FROM_NORTH_AMERICA = (
    "western_hemlock", "conifer_snag", "paper_birch", "river_willow", "cattail", "sword_fern", "rhododendron", "blueberry_heath",
    "cottongrass_tussock", "tundra_heath", "hay_meadow", "corn", "lava_aa", "talus", "moraine_rubble", "snow_patch", "log_conifer",
    "driftwood", "glacial_erratic",
)
JAPAN = (jp_conifers, jp_broadleaf, jp_ground)
# South America's own kinds are in the sa_ modules; these painted for the other packs serve there as they are:
# stone, logs, reeds and fields everywhere; the kapok (ceiba), the rain forest canopy, red mangrove, the tree fern,
# royal and coconut palms and the dry tropical trees of the north; creosote (Larrea: the jarilla of the Monte is
# the same genus), prickly pear and the lupine of the high country; the glaciers' rubble and snow in the south
SERVE_IN_SOUTH_AMERICA_FROM_AUSTRALIA = (
    "granite_boulder", "granite_mossy", "granite_tor", "granite_sheet", "sandstone_rock", "sandstone_ledge", "sandstone_red_rock",
    "sandstone_red_ledge", "sandstone_buff_rock", "sandstone_buff_ledge", "limestone_pavement", "limestone_karren", "basalt_rock",
    "basalt_heap", "quartz_blow", "log_wet", "log_dry", "log_arid", "log_river", "log_savanna", "dead_tree", "reeds", "bracken",
    "blackberry", "pasture", "dry_grass", "green_tussock", "wheat", "sugar_cane", "tree_fern", "mangrove", "termite_cone",
    "termite_dome", "saltbush", "samphire",
)
SERVE_IN_SOUTH_AMERICA_FROM_NORTH_AMERICA = (
    "ceiba", "rainforest_canopy", "red_mangrove", "royal_palm", "coconut_palm", "tropical_dry_tree", "creosote", "prickly_pear",
    "lupine", "cattail", "cordgrass", "sawgrass", "corn", "cotton", "hay_meadow", "river_willow", "talus", "moraine_rubble",
    "snow_patch", "glacial_erratic", "lava_aa", "conifer_snag", "log_conifer", "driftwood", "varnished_boulders", "ant_mound", "beaver_lodge",
)
SERVE_IN_SOUTH_AMERICA_FROM_JAPAN = ("bamboo", "rice_paddy")
SOUTH_AMERICA = (sa_trees, sa_palms, sa_ground)
# Africa's own kinds are in the af_ modules; these painted for the other packs serve there as they are: stone,
# logs, reeds and fields; the termite mounds of Australia (Macrotermes builds the same cathedrals and domes), the
# mangroves, the kapok (Ceiba pentandra is African too), the rain forest canopy and dry tropical trees, the tree
# fern and bamboo of the mountains, prickly pear (naturalised across the Maghreb, the Karoo and Ethiopia), sisal
# (an agave), the salt and dune grasses, saltbush, and the snow and rubble of Kilimanjaro and the Rwenzori
SERVE_IN_AFRICA_FROM_AUSTRALIA = (
    "granite_boulder", "granite_mossy", "granite_tor", "granite_sheet", "granite_stack", "granite_red_boulder", "granite_red_tor",
    "sandstone_rock", "sandstone_ledge", "sandstone_red_rock", "sandstone_red_ledge", "sandstone_buff_rock", "sandstone_buff_ledge",
    "limestone_pavement", "limestone_karren", "basalt_rock", "basalt_heap", "quartz_blow", "banded_iron", "laterite_block",
    "log_wet", "log_dry", "log_arid", "log_river", "log_savanna", "dead_tree", "reeds", "bracken", "pasture", "dry_grass",
    "green_tussock", "wheat", "sugar_cane", "tree_fern", "mangrove", "saltbush", "samphire", "termite_cathedral",
    "termite_cathedral_red", "termite_cone", "termite_dome", "termite_small",
)
SERVE_IN_AFRICA_FROM_NORTH_AMERICA = (
    "ceiba", "rainforest_canopy", "red_mangrove", "coconut_palm", "prickly_pear", "agave", "cattail",
    "cordgrass", "corn", "cotton", "hay_meadow", "river_willow", "talus", "moraine_rubble", "snow_patch", "lava_aa",
    "varnished_boulders", "driftwood", "ant_mound",
)
SERVE_IN_AFRICA_FROM_JAPAN = ("bamboo", "rice_paddy")
AFRICA = (af_trees, af_succulents, af_ground)
# Europe's own kinds are in the eu_ modules; these painted for the other packs serve there as they are: stone,
# logs, reeds, bracken, bramble and fields from Australia (Rubus and Pteridium are European plants anyway); the
# tundra, bog, mountain and Iceland kinds of North America (dwarf birch, arctic willow, reindeer lichen,
# cottongrass, Nootka lupine, fireweed, green alder, Sitka spruce and lodgepole pine planted in Iceland and
# Scotland, lava); rice for the Po and the Albufera; and from Africa the olive, Aleppo pine, cork oak,
# tamarisk and eucalyptus (Iberia's plantations), with prickly pear and agave naturalised round the Mediterranean
SERVE_IN_EUROPE_FROM_AUSTRALIA = (
    "granite_boulder", "granite_mossy", "granite_tor", "granite_sheet", "sandstone_rock", "sandstone_ledge", "sandstone_red_rock",
    "sandstone_red_ledge", "sandstone_buff_rock", "sandstone_buff_ledge", "limestone_pavement", "limestone_karren", "basalt_rock",
    "basalt_heap", "log_wet", "log_dry", "log_river", "dead_tree", "reeds", "bracken", "blackberry", "pasture", "dry_grass",
    "green_tussock", "wheat", "samphire", "saltbush", "limestone_floaters",
)
SERVE_IN_EUROPE_FROM_NORTH_AMERICA = (
    "dwarf_birch", "arctic_willow", "reindeer_lichen", "cottongrass_tussock", "tundra_heath", "lupine", "fireweed", "alder_thicket",
    "sitka_spruce", "lodgepole_pine", "krummholz", "conifer_snag", "log_conifer", "log_boreal", "talus", "moraine_rubble",
    "snow_patch", "glacial_erratic", "lava_aa", "lava_pahoehoe", "driftwood", "cattail", "cordgrass", "corn",
    "hay_meadow", "river_willow", "beaver_lodge", "prickly_pear", "agave", "ant_mound",
)
SERVE_IN_EUROPE_FROM_JAPAN = ("rice_paddy", "alpine_meadow")
SERVE_IN_EUROPE_FROM_AFRICA = ("olive", "aleppo_pine", "cork_oak", "tamarisk", "eucalyptus")
EUROPE = (eu_trees, eu_shrubs, eu_ground)
_NORTH_AMERICA_KINDS = {kind: spec for module in NORTH_AMERICA for kind, spec in module.KINDS.items()}

KINDS = {
    "australia": plants.KINDS,
    "north_america": {**{kind: plants.KINDS[kind] for kind in SERVE_IN_NORTH_AMERICA}, **_NORTH_AMERICA_KINDS},
    "japan": {**{kind: plants.KINDS[kind] for kind in SERVE_IN_JAPAN_FROM_AUSTRALIA},
              **{kind: _NORTH_AMERICA_KINDS[kind] for kind in SERVE_IN_JAPAN_FROM_NORTH_AMERICA},
              **{kind: spec for module in JAPAN for kind, spec in module.KINDS.items()}},
    "south_america": {**{kind: plants.KINDS[kind] for kind in SERVE_IN_SOUTH_AMERICA_FROM_AUSTRALIA},
                      **{kind: _NORTH_AMERICA_KINDS[kind] for kind in SERVE_IN_SOUTH_AMERICA_FROM_NORTH_AMERICA},
                      **{kind: spec for module in JAPAN for kind, spec in module.KINDS.items() if kind in SERVE_IN_SOUTH_AMERICA_FROM_JAPAN},
                      **{kind: spec for module in SOUTH_AMERICA for kind, spec in module.KINDS.items()}},
    "africa": {**{kind: plants.KINDS[kind] for kind in SERVE_IN_AFRICA_FROM_AUSTRALIA},
               **{kind: _NORTH_AMERICA_KINDS[kind] for kind in SERVE_IN_AFRICA_FROM_NORTH_AMERICA},
               **{kind: spec for module in JAPAN for kind, spec in module.KINDS.items() if kind in SERVE_IN_AFRICA_FROM_JAPAN},
               **{kind: spec for module in AFRICA for kind, spec in module.KINDS.items()}},
    "europe": {**{kind: plants.KINDS[kind] for kind in SERVE_IN_EUROPE_FROM_AUSTRALIA},
               **{kind: _NORTH_AMERICA_KINDS[kind] for kind in SERVE_IN_EUROPE_FROM_NORTH_AMERICA},
               **{kind: spec for module in JAPAN for kind, spec in module.KINDS.items() if kind in SERVE_IN_EUROPE_FROM_JAPAN},
               **{kind: spec for module in AFRICA for kind, spec in module.KINDS.items() if kind in SERVE_IN_EUROPE_FROM_AFRICA},
               **{kind: spec for module in EUROPE for kind, spec in module.KINDS.items()}},
}

# name -> how it grows a plant from (rng, spec), how far its top leans in a steady breeze as a share of its
# height (stone does not move), and whether it lies on the ground and takes its slope (a plant stands upright)
PAINTERS = {
    "tree": {"grow": wood.grow, "sway": 0.012, "lies": False},
    "tussock": {"grow": tufts.tussock, "sway": 0.05, "lies": False},
    "hummock": {"grow": tufts.hummock, "sway": 0.01, "lies": False},
    "stems": {"grow": tufts.stems, "sway": 0.05, "lies": False},
    "rosette": {"grow": forms.rosette, "sway": 0.03, "lies": False},
    "thicket": {"grow": forms.thicket, "sway": 0.015, "lies": False},
    "rocks": {"grow": stone.rocks, "sway": 0.0, "lies": True},
    "mound": {"grow": mounds.mound, "sway": 0.0, "lies": True},
    "log": {"grow": timber.logs, "sway": 0.0, "lies": True},
    **{name: painter for module in NORTH_AMERICA + JAPAN + SOUTH_AMERICA + AFRICA + EUROPE for name, painter in module.PAINTERS.items()},
}
