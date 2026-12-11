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
import as_ground
import as_shrubs
import as_trees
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
ASIA = (as_trees, as_shrubs, as_ground)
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
# Asia's five map packs share one set of pictures to choose from: every kind painted for the other packs (Japan's,
# Europe's, Africa's and the rest: Asia has most of their plants or near kin), then Asia's own (the as_ modules).
# Each Asia pack takes its own list of kinds out of this set (ASIA_PACKS below, filled in as each is made)
KINDS["asia_art"] = {**{kind: spec for pack in ("australia", "north_america", "south_america", "japan", "europe", "africa") for kind, spec in KINDS[pack].items()},
                     **{kind: spec for module in ASIA for kind, spec in module.KINDS.items()}}
# the Middle East and Central Asia's pack (middle_east): the kinds its stands use (mapmaker/packs/middle_east_country)
MIDDLE_EAST = (
    "achnatherum", "african_juniper", "agave", "alder_thicket", "aleppo_pine", "alhagi", "almond", "alpenrose", "alpine_meadow", "ant_mound",
    "arctic_willow", "areca_palm", "arolla_pine", "ash", "aspen", "balanites", "bamboo", "banana", "banyan", "baobab", "basalt_heap", "basalt_rock",
    "beaver_lodge", "beech", "bilberry", "black_alder", "black_poplar", "blackberry", "blackthorn", "boscia_shrub", "bottle_tree", "bracken", "broom",
    "calligonum", "calotropis", "candelabra_euphorbia", "caragana", "carob", "cassava", "casuarina", "cattail", "ceiba", "chir_pine", "chorten", "cistus",
    "coconut_palm", "commiphora", "conifer_snag", "cordgrass", "cork_oak", "corn", "cornulaca", "cotton", "cottongrass_tussock", "creeping_willow",
    "crowberry", "cushion_plant", "date_palm", "dead_tree", "deodar", "desert_panicum", "dipterocarp", "dog_rose", "doum_palm", "dragon_tree",
    "driftwood", "dry_grass", "dune_grass", "dwarf_birch", "dwarf_juniper", "eastern_white_pine", "elder", "elephant_grass", "ephedra", "esparto",
    "eucalyptus", "european_larch", "evergreen_oak", "faidherbia", "feather_grass", "field_maple", "fireweed", "french_lavender", "fynbos_heath",
    "gamba_grass", "giant_lobelia", "glacial_erratic", "granary", "granite_boulder", "granite_mossy", "granite_red_boulder", "granite_red_tor",
    "granite_sheet", "granite_tor", "green_tussock", "guinea_woodland", "gum_arabic", "hawthorn", "hay_bales", "hay_meadow", "haystack", "hazel",
    "heather", "himalayan_birch", "holm_oak", "hoodoo", "hornbeam", "italian_cypress", "juniper_scrub", "kans_grass", "karoo_bush", "kermes_oak",
    "khejri", "kigelia", "lantana", "laterite_block", "lava_aa", "lavender_field", "limestone_floaters", "limestone_karren", "limestone_pavement",
    "lingonberry", "log_arid", "log_boreal", "log_conifer", "log_dry", "log_river", "log_savanna", "log_wet", "lombardy_poplar", "lupine", "lyme_grass",
    "mango_tree", "mangrove", "marram", "mastic", "meadow_flowers", "mesquite", "moraine_rubble", "moss_carpet", "mountain_birch", "mountain_pine",
    "mustard", "neem", "nere", "nipa_palm", "nitraria", "noble_rhubarb", "norway_spruce", "oil_palm", "oleander", "olive", "ovoo", "palmyra_palm",
    "papyrus", "pasture", "pearl_millet", "pedunculate_oak", "peepal", "persian_oak", "phoenician_juniper", "pinyon_pine", "pistachio_wild", "potato",
    "prayer_flags", "prickly_pear", "purple_moor_grass", "quartz_blow", "rainforest_canopy", "rapeseed", "rattan", "red_mangrove", "red_oat_grass",
    "reeds", "reindeer_lichen", "retama", "rhododendron_scrub", "rhododendron_tree", "rice_paddy", "rice_terraces", "river_willow", "road_cairn",
    "road_marker", "roadside_shrine", "robinia", "rosemary", "rowan", "russian_olive", "sahel_grass", "sal", "saltbush", "samphire",
    "sandstone_buff_ledge", "sandstone_buff_rock", "sandstone_ledge", "sandstone_red_ledge", "sandstone_red_rock", "sandstone_rock", "saxaul",
    "schrenk_spruce", "scots_pine", "sea_buckthorn", "sea_lavender", "sessile_oak", "shea", "siberian_fir", "siberian_larch", "siberian_pine",
    "silver_birch", "silver_fir", "small_leaved_lime", "snow_patch", "sorghum", "spanish_juniper", "sphagnum_bog", "steppe_fescue", "stone_pine",
    "strawberry_tree", "sugar_beet", "sugar_cane", "sundari", "sunflower", "sweet_chestnut", "sword_fern", "sycamore", "talus", "tamarisk",
    "tamarisk_shrub", "teak", "termite_cathedral", "termite_cathedral_red", "termite_cone", "termite_small", "thyme", "tibetan_sedge", "tree_fern",
    "tree_heath", "tropical_dry_tree", "tundra_heath", "turanga_poplar", "umbrella_thorn", "varnished_boulders", "wayside_cross", "wheat", "wild_apple",
    "wild_cherry", "wild_date_palm", "wild_ginger", "wormwood", "yurt",
)
KINDS["middle_east"] = {kind: KINDS["asia_art"][kind] for kind in MIDDLE_EAST}
# South Asia's pack (south_asia): the kinds its stands use (mapmaker/packs/south_asia_country)
SOUTH_ASIA = (
    "achnatherum", "agave", "alder_thicket", "alhagi", "almond", "alpine_meadow", "ant_mound", "arctic_willow", "areca_palm", "aspen", "balanites",
    "bamboo", "banana", "banyan", "basalt_heap", "basalt_rock", "benguet_pine", "black_alder", "black_poplar", "boscia_shrub", "bracken", "calligonum",
    "calotropis", "camphor_tree", "candelabra_euphorbia", "caragana", "cassava", "casuarina", "cattail", "ceiba", "chir_pine", "chorten",
    "coconut_palm", "conifer_snag", "cordgrass", "corn", "cornulaca", "cotton", "cottongrass_tussock", "creeping_willow", "cushion_plant", "cycad",
    "date_palm", "dead_tree", "deodar", "desert_panicum", "dipterocarp", "dog_rose", "driftwood", "dry_grass", "dune_grass", "dwarf_juniper",
    "eastern_white_pine", "elder", "elephant_grass", "ephedra", "eucalyptus", "evergreen_oak", "feather_grass", "field_maple", "glacial_erratic",
    "granite_boulder", "granite_mossy", "granite_sheet", "granite_tor", "green_tussock", "gum_arabic", "hawthorn", "hay_bales", "hay_meadow",
    "himalayan_birch", "holm_oak", "juniper_scrub", "kans_grass", "khejri", "lalang", "lantana", "laterite_block", "limestone_floaters",
    "limestone_karren", "log_arid", "log_conifer", "log_dry", "log_river", "log_wet", "lombardy_poplar", "mango_tree", "mangrove", "meadow_flowers",
    "mesquite", "moraine_rubble", "mustard", "neem", "nipa_palm", "nitraria", "noble_rhubarb", "norway_spruce", "oil_palm", "olive", "ovoo",
    "palmyra_palm", "pandanus", "paperbark", "pearl_millet", "peepal", "pinyon_pine", "pistachio_wild", "potato", "prayer_flags", "prickly_pear",
    "rainforest_canopy", "rainforest_tree", "rattan", "red_mangrove", "red_oat_grass", "reeds", "rhododendron_scrub", "rhododendron_tree", "rice_paddy",
    "rice_terraces", "river_willow", "road_cairn", "road_marker", "roadside_shrine", "robinia", "rubber_tree", "russian_olive", "sal", "saltbush",
    "saman", "samphire", "sandstone_buff_ledge", "sandstone_buff_rock", "sandstone_red_rock", "sandstone_rock", "sasa", "saxaul", "sea_buckthorn",
    "sea_lavender", "siberian_larch", "silver_birch", "silver_fir", "snow_patch", "sorghum", "spanish_juniper", "steppe_fescue", "sugar_beet",
    "sugar_cane", "sugar_palm", "sundari", "sword_fern", "sycamore", "talus", "tamarisk", "tamarisk_shrub", "tea_rows", "teak", "termite_cone",
    "tibetan_sedge", "tree_fern", "tropical_dry_tree", "turanga_poplar", "umbrella_thorn", "varnished_boulders", "wattle", "western_hemlock", "wheat",
    "wild_apple", "wild_ginger", "wormwood", "yurt",
)
KINDS["south_asia"] = {kind: KINDS["asia_art"][kind] for kind in SOUTH_ASIA}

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
    **{name: painter for module in NORTH_AMERICA + JAPAN + SOUTH_AMERICA + AFRICA + EUROPE + ASIA for name, painter in module.PAINTERS.items()},
}
