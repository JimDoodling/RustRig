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
import an_ground
import as_ground
import as_shrubs
import as_trees
import eu_ground
import eu_shrubs
import eu_trees
import oc_ground
import oc_shrubs
import oc_trees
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
# The three trees of 2026-12-11 (as_trees): monkeypod and plumeria are wild in Mexico, Central America and the
# Caribbean and northern South America, the Indian banyan (and the other two) planted in tropical towns everywhere:
# Hawaii (North America's pictures), Florida and Central America, Africa's and northern Australia's towns
SERVE_IN_NORTH_AMERICA_FROM_ASIA = ("indian_banyan", "monkeypod", "plumeria")
SERVE_IN_SOUTH_AMERICA_FROM_ASIA = ("monkeypod", "plumeria")
SERVE_IN_AFRICA_FROM_ASIA = ("indian_banyan", "monkeypod", "plumeria")
SERVE_IN_AUSTRALIA_FROM_ASIA = ("indian_banyan", "monkeypod", "plumeria")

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
    "australia": {**plants.KINDS, **{kind: as_trees.KINDS[kind] for kind in SERVE_IN_AUSTRALIA_FROM_ASIA}},
    "north_america": {**{kind: plants.KINDS[kind] for kind in SERVE_IN_NORTH_AMERICA}, **_NORTH_AMERICA_KINDS,
                      **{kind: as_trees.KINDS[kind] for kind in SERVE_IN_NORTH_AMERICA_FROM_ASIA}},
    "japan": {**{kind: plants.KINDS[kind] for kind in SERVE_IN_JAPAN_FROM_AUSTRALIA},
              **{kind: _NORTH_AMERICA_KINDS[kind] for kind in SERVE_IN_JAPAN_FROM_NORTH_AMERICA},
              **{kind: spec for module in JAPAN for kind, spec in module.KINDS.items()}},
    "south_america": {**{kind: plants.KINDS[kind] for kind in SERVE_IN_SOUTH_AMERICA_FROM_AUSTRALIA},
                      **{kind: _NORTH_AMERICA_KINDS[kind] for kind in SERVE_IN_SOUTH_AMERICA_FROM_NORTH_AMERICA},
                      **{kind: spec for module in JAPAN for kind, spec in module.KINDS.items() if kind in SERVE_IN_SOUTH_AMERICA_FROM_JAPAN},
                      **{kind: spec for module in SOUTH_AMERICA for kind, spec in module.KINDS.items()},
                      **{kind: as_trees.KINDS[kind] for kind in SERVE_IN_SOUTH_AMERICA_FROM_ASIA}},
    "africa": {**{kind: plants.KINDS[kind] for kind in SERVE_IN_AFRICA_FROM_AUSTRALIA},
               **{kind: _NORTH_AMERICA_KINDS[kind] for kind in SERVE_IN_AFRICA_FROM_NORTH_AMERICA},
               **{kind: spec for module in JAPAN for kind, spec in module.KINDS.items() if kind in SERVE_IN_AFRICA_FROM_JAPAN},
               **{kind: spec for module in AFRICA for kind, spec in module.KINDS.items()},
               **{kind: as_trees.KINDS[kind] for kind in SERVE_IN_AFRICA_FROM_ASIA}},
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
    "arctic_willow", "areca_palm", "arolla_pine", "ash", "aspen", "balanites", "bamboo", "banana", "baobab", "basalt_heap", "basalt_rock",
    "beaver_lodge", "beech", "bilberry", "black_alder", "black_poplar", "blackberry", "blackthorn", "boscia_shrub", "bottle_tree", "bracken", "broom",
    "calligonum", "calotropis", "candelabra_euphorbia", "caragana", "carob", "cassava", "casuarina", "cattail", "ceiba", "chir_pine", "chorten", "cistus",
    "coconut_palm", "commiphora", "conifer_snag", "cordgrass", "cork_oak", "corn", "cornulaca", "cotton", "cottongrass_tussock", "creeping_willow",
    "crowberry", "cushion_plant", "date_palm", "dead_tree", "deodar", "desert_panicum", "dipterocarp", "dog_rose", "doum_palm", "dragon_tree",
    "driftwood", "dry_grass", "dune_grass", "dwarf_birch", "dwarf_juniper", "eastern_white_pine", "elder", "elephant_grass", "ephedra", "esparto",
    "eucalyptus", "european_larch", "evergreen_oak", "faidherbia", "feather_grass", "field_maple", "fireweed", "french_lavender", "fynbos_heath",
    "gamba_grass", "giant_lobelia", "glacial_erratic", "granary", "granite_boulder", "granite_mossy", "granite_red_boulder", "granite_red_tor",
    "granite_sheet", "granite_tor", "green_tussock", "guinea_woodland", "gum_arabic", "hawthorn", "hay_bales", "hay_meadow", "haystack", "hazel",
    "heather", "himalayan_birch", "holm_oak", "hoodoo", "hornbeam", "indian_banyan", "italian_cypress", "juniper_scrub", "kans_grass", "karoo_bush", "kermes_oak",
    "khejri", "kigelia", "lantana", "laterite_block", "lava_aa", "lavender_field", "limestone_floaters", "limestone_karren", "limestone_pavement",
    "lingonberry", "log_arid", "log_boreal", "log_conifer", "log_dry", "log_river", "log_savanna", "log_wet", "lombardy_poplar", "lupine", "lyme_grass",
    "mango_tree", "mangrove", "marram", "mastic", "meadow_flowers", "mesquite", "monkeypod", "moraine_rubble", "moss_carpet", "mountain_birch", "mountain_pine",
    "mustard", "neem", "nere", "nipa_palm", "nitraria", "noble_rhubarb", "norway_spruce", "oil_palm", "oleander", "olive", "ovoo", "palmyra_palm",
    "papyrus", "pasture", "pearl_millet", "pedunculate_oak", "peepal", "persian_oak", "phoenician_juniper", "pinyon_pine", "pistachio_wild", "plumeria", "potato",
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
    "himalayan_birch", "indian_banyan", "holm_oak", "juniper_scrub", "kans_grass", "khejri", "lalang", "lantana", "laterite_block", "limestone_floaters",
    "limestone_karren", "log_arid", "log_conifer", "log_dry", "log_river", "log_wet", "lombardy_poplar", "mango_tree", "mangrove", "meadow_flowers",
    "mesquite", "monkeypod", "moraine_rubble", "mustard", "neem", "nipa_palm", "nitraria", "noble_rhubarb", "norway_spruce", "oil_palm", "olive", "ovoo",
    "palmyra_palm", "pandanus", "paperbark", "pearl_millet", "peepal", "pinyon_pine", "pistachio_wild", "plumeria", "potato", "prayer_flags", "prickly_pear",
    "rainforest_canopy", "rainforest_tree", "rattan", "red_mangrove", "red_oat_grass", "reeds", "rhododendron_scrub", "rhododendron_tree", "rice_paddy",
    "rice_terraces", "river_willow", "road_cairn", "road_marker", "roadside_shrine", "robinia", "rubber_tree", "russian_olive", "sal", "saltbush",
    "saman", "samphire", "sandstone_buff_ledge", "sandstone_buff_rock", "sandstone_red_rock", "sandstone_rock", "sasa", "saxaul", "sea_buckthorn",
    "sea_lavender", "siberian_larch", "silver_birch", "silver_fir", "snow_patch", "sorghum", "spanish_juniper", "steppe_fescue", "sugar_beet",
    "sugar_cane", "sugar_palm", "sundari", "sword_fern", "sycamore", "talus", "tamarisk", "tamarisk_shrub", "tea_rows", "teak", "termite_cone",
    "tibetan_sedge", "tree_fern", "tropical_dry_tree", "turanga_poplar", "umbrella_thorn", "varnished_boulders", "wattle", "western_hemlock", "wheat",
    "wild_apple", "wild_ginger", "wormwood", "yurt",
)
KINDS["south_asia"] = {kind: KINDS["asia_art"][kind] for kind in SOUTH_ASIA}
# East Asia's pack (east_asia): the kinds its stands use (mapmaker/packs/east_asia_country)
EAST_ASIA = (
    "achnatherum", "alder_thicket", "alhagi", "almond", "alpine_meadow", "ant_mound", "arctic_willow", "areca_palm", "aspen", "azalea", "bamboo",
    "banana", "banyan", "basalt_heap", "basalt_rock", "beaver_lodge", "benguet_pine", "bilberry", "black_alder", "black_poplar", "blackthorn",
    "blueberry_heath", "boscia_shrub", "bracken", "calligonum", "calotropis", "camphor_tree", "candelabra_euphorbia", "caragana", "cassava",
    "casuarina", "cattail", "ceiba", "chinese_tallow", "chir_pine", "chorten", "coconut_palm", "conifer_snag", "cordgrass", "corn", "cotton",
    "cottongrass_tussock", "creeping_willow", "crowberry", "cushion_plant", "cycad", "dead_tree", "deodar", "dipterocarp", "dog_rose", "driftwood",
    "dry_grass", "dune_grass", "dwarf_birch", "dwarf_juniper", "dwarf_siberian_pine", "eastern_white_pine", "elder", "elephant_grass", "ephedra",
    "ermans_birch", "eucalyptus", "evergreen_oak", "feather_grass", "field_maple", "fireweed", "fukugi", "glacial_erratic", "granite_boulder",
    "granite_mossy", "granite_sheet", "granite_tor", "green_tussock", "gum_arabic", "hasa_rack", "hay_bales", "hay_meadow", "hazel", "heather",
    "himalayan_birch", "indian_banyan", "hinoki", "hornbeam", "japanese_alder", "japanese_beech", "japanese_black_pine", "japanese_larch", "japanese_maple",
    "japanese_red_pine", "juniper_scrub", "kans_grass", "karst_pinnacle", "konara_oak", "korean_pine", "kudzu", "lalang", "lantana", "laterite_block",
    "lava_aa", "limestone_floaters", "limestone_karren", "limestone_pavement", "lingonberry", "log_arid", "log_boreal", "log_conifer", "log_dry",
    "log_river", "log_wet", "lombardy_poplar", "lupine", "mango_tree", "mangrove", "masson_pine", "meadow_flowers", "mesquite", "monkeypod", "momi_fir",
    "mongolian_oak", "moraine_rubble", "moss_carpet", "mountain_cherry", "mustard", "neem", "nipa_palm", "nitraria", "noble_rhubarb", "norway_spruce",
    "ovoo", "palmyra_palm", "pandanus", "paper_birch", "paperbark", "pasture", "pearl_millet", "pedunculate_oak", "peepal", "plumeria", "potato", "prayer_flags",
    "prickly_pear", "rainforest_canopy", "rainforest_tree", "rapeseed", "rattan", "red_mangrove", "red_oat_grass", "reeds", "reindeer_lichen",
    "rhododendron", "rhododendron_scrub", "rhododendron_tree", "rice_paddy", "rice_terraces", "river_willow", "road_cairn", "roadside_shrine",
    "robinia", "rowan", "rubber_tree", "russian_olive", "ryukyu_pine", "sakhalin_fir", "sal", "saltbush", "saman", "samphire", "sandstone_buff_rock",
    "sandstone_ledge", "sandstone_red_ledge", "sandstone_red_rock", "sandstone_rock", "sasa", "saxaul", "schrenk_spruce", "scots_pine",
    "sea_buckthorn", "sea_lavender", "siberian_fir", "siberian_larch", "siberian_pine", "silver_birch", "silver_fir", "snow_patch", "sorghum",
    "spanish_juniper", "sphagnum_bog", "steppe_fescue", "stone_lantern", "sugar_beet", "sugar_cane", "sugar_palm", "sugi", "sundari", "sunflower",
    "susuki", "sword_fern", "sycamore", "talus", "tamarisk", "tamarisk_shrub", "tea_rows", "teak", "termite_cone", "tibetan_sedge", "torii",
    "tree_fern", "tropical_dry_tree", "tundra_heath", "turanga_poplar", "varnished_boulders", "veitch_fir", "western_hemlock", "wheat", "wild_apple",
    "wild_ginger", "windmill_palm", "wormwood", "yezo_spruce", "yurt", "zelkova",
)
KINDS["east_asia"] = {kind: KINDS["asia_art"][kind] for kind in EAST_ASIA}
# Southeast Asia's pack (southeast_asia): the kinds its stands use (mapmaker/packs/southeast_asia_country)
SOUTHEAST_ASIA = (
    "alder_thicket", "alpine_meadow", "areca_palm", "azalea", "bamboo", "banana", "banyan", "basalt_heap", "basalt_rock", "benguet_pine",
    "black_alder", "bloodwood", "blueberry_heath", "bluebush", "boscia_shrub", "box", "bracken", "calotropis", "camphor_tree", "candelabra_euphorbia",
    "cassava", "casuarina", "cattail", "ceiba", "chinese_tallow", "chir_pine", "coconut_palm", "conifer_snag", "cordgrass", "corn", "cotton",
    "cottongrass_tussock", "creeping_willow", "cycad", "dead_tree", "deodar", "dipterocarp", "dog_rose", "driftwood", "dry_grass", "dune_grass",
    "elephant_grass", "eucalyptus", "evergreen_oak", "everlasting", "fan_palm", "field_maple", "ghost_gum", "granite_boulder", "granite_mossy",
    "granite_sheet", "granite_tor", "grass_tree", "green_tussock", "grevillea", "gum_arabic", "heath", "himalayan_birch", "indian_banyan", "hinoki", "hop_bush",
    "ironbark", "japanese_alder", "japanese_maple", "japanese_red_pine", "juniper_scrub", "kangaroo_grass", "kans_grass", "karst_pinnacle",
    "konara_oak", "kudzu", "lalang", "lantana", "laterite_block", "lava_aa", "limestone_floaters", "limestone_karren", "limestone_pavement",
    "log_arid", "log_conifer", "log_dry", "log_river", "log_savanna", "log_wet", "mango_tree", "mangrove", "masson_pine", "meadow_flowers",
    "melaleuca_scrub", "mesquite", "monkeypod", "moraine_rubble", "moss_carpet", "mustard", "myrtle_beech", "neem", "nipa_palm", "norway_spruce", "oil_palm",
    "palmyra_palm", "pandanus", "paperbark", "pasture", "pearl_millet", "peepal", "plumeria", "potato", "prickly_pear", "rainforest_canopy", "rainforest_tree",
    "rapeseed", "rattan", "red_mangrove", "red_oat_grass", "reeds", "rhododendron", "rhododendron_scrub", "rhododendron_tree", "rice_paddy",
    "rice_terraces", "river_red_gum", "river_willow", "roadside_shrine", "robinia", "rubber_tree", "ryukyu_pine", "sal", "saltbush", "saman",
    "samphire", "sand_palm", "sandstone_ledge", "sandstone_red_ledge", "sandstone_red_rock", "sandstone_rock", "sasa", "she_oak", "siberian_larch",
    "silver_fir", "snow_grass", "snow_patch", "sorghum", "spanish_juniper", "speargrass", "spinifex_green", "stringybark", "sugar_cane", "sugar_palm",
    "sugi", "sundari", "susuki", "sword_fern", "talus", "tamarisk_shrub", "tea_rows", "tea_tree", "teak", "termite_cathedral", "termite_cone",
    "termite_magnetic", "tree_fern", "tropical_dry_tree", "veitch_fir", "wattle", "western_hemlock", "wheat", "wild_ginger", "windmill_palm",
    "woollybutt", "yezo_spruce",
)
KINDS["southeast_asia"] = {kind: KINDS["asia_art"][kind] for kind in SOUTHEAST_ASIA}
# Siberia's pack (siberia): the kinds its stands use (mapmaker/packs/siberia_country)
SIBERIA = (
    "achnatherum", "alder_thicket", "alhagi", "almond", "alpine_meadow", "ant_mound", "arctic_willow", "arolla_pine", "ash", "aspen", "azalea",
    "basalt_heap", "basalt_rock", "beaver_lodge", "bilberry", "black_alder", "black_poplar", "blackthorn", "blueberry_heath", "bracken", "broom",
    "calligonum", "caragana", "cattail", "conifer_snag", "corn", "cotton", "cottongrass_tussock", "creeping_willow", "crowberry", "cushion_plant",
    "dead_tree", "dog_rose", "driftwood", "dry_grass", "dune_grass", "dwarf_birch", "dwarf_juniper", "dwarf_siberian_pine", "elder", "ephedra",
    "ermans_birch", "european_larch", "feather_grass", "field_maple", "fireweed", "glacial_erratic", "granite_boulder", "granite_mossy",
    "granite_sheet", "granite_tor", "green_tussock", "hawthorn", "hay_bales", "hay_meadow", "haystack", "hazel", "heather", "ice_block",
    "japanese_alder", "japanese_larch", "japanese_maple", "japanese_red_pine", "juniper_scrub", "kans_grass", "karst_pinnacle", "konara_oak",
    "korean_pine", "lava_aa", "limestone_floaters", "limestone_karren", "lingonberry", "log_arid", "log_boreal", "log_conifer", "log_dry",
    "log_river", "log_wet", "lombardy_poplar", "lupine", "lyme_grass", "marram", "meadow_flowers", "mongolian_oak", "moraine_rubble", "moss_carpet",
    "mountain_birch", "nitraria", "norway_spruce", "ovoo", "paper_birch", "pasture", "pedunculate_oak", "potato", "purple_moor_grass", "rapeseed",
    "reeds", "reindeer_lichen", "rhododendron", "rice_paddy", "river_willow", "road_cairn", "robinia", "rowan", "russian_olive", "sakhalin_fir",
    "saltbush", "samphire", "sandstone_buff_rock", "sasa", "saxaul", "scots_pine", "sea_buckthorn", "sea_lavender", "sessile_oak", "siberian_fir",
    "siberian_larch", "siberian_pine", "silver_birch", "silver_fir", "small_leaved_lime", "snow_patch", "sphagnum_bog", "steppe_fescue", "sugar_beet",
    "sunflower", "susuki", "sword_fern", "sycamore", "talus", "tamarisk", "tamarisk_shrub", "tibetan_sedge", "tundra_heath", "turanga_poplar",
    "varnished_boulders", "veitch_fir", "wayside_cross", "wheat", "wild_apple", "wild_cherry", "wormwood", "yezo_spruce", "yurt", "zelkova",
)
KINDS["siberia"] = {kind: KINDS["asia_art"][kind] for kind in SIBERIA}

# ---- Oceania ----
OCEANIA = (oc_trees, oc_shrubs, oc_ground)
# Oceania's map packs share one set of pictures to choose from, like Asia's: everything painted before (asia_art),
# then Oceania's own (the oc_ modules). Each pack takes out only the kinds that really grow in it: its own, and the
# ones already painted for another pack that are the same plant or stone (the SERVE_IN_..._FROM_ELSEWHERE lists)
KINDS["oceania_art"] = {**KINDS["asia_art"], **{kind: spec for module in OCEANIA for kind, spec in module.KINDS.items()}}
# New Zealand's (new_zealand): the podocarp-broadleaf and beech forests, tree ferns, tussock and the alpine cushions
NEW_ZEALAND_OWN = (
    "kauri", "rimu", "kahikatea", "totara", "matai", "miro", "northern_rata", "pohutukawa", "tawa", "kamahi", "puriri", "cabbage_tree",
    "nikau", "mamaku", "ponga", "wheki", "red_beech", "silver_beech", "black_beech", "hard_beech", "mountain_beech", "kanuka", "radiata_pine",
    "gorse_scrub", "inaka", "snow_totara", "harakeke", "snow_tussock", "red_tussock", "vegetable_sheep", "toetoe", "avicennia",
)
SERVE_IN_NEW_ZEALAND_FROM_ELSEWHERE = (
    "pasture",          # Australia's sown pasture: the same ryegrass and clover
    "bracken",          # Pteridium esculentum, the same fern as Australia's
    "tea_tree",         # Leptospermum: manuka is L. scoparium, which grows in Australia too
    "blackberry",       # the same invasive Rubus fruticosus
    "cattail",          # raupo, Typha orientalis
    "broom", "marram", "lupine",                      # Cytisus scoparius, Ammophila arenaria, Russell lupin: the same introduced plants
    "moss_carpet", "sphagnum_bog",
    "granite_boulder", "granite_mossy", "basalt_rock", "basalt_heap", "limestone_karren", "limestone_pavement", "lava_aa",
    "talus", "moraine_rubble", "glacial_erratic", "snow_patch", "ice_block",
    "log_wet", "log_river", "dead_tree", "driftwood",
)
NEW_ZEALAND = NEW_ZEALAND_OWN + SERVE_IN_NEW_ZEALAND_FROM_ELSEWHERE
KINDS["new_zealand"] = {kind: KINDS["oceania_art"][kind] for kind in NEW_ZEALAND}
# Melanesia's (melanesia): New Guinea, the Solomons, Vanuatu, New Caledonia and Fiji, lowland and hill rainforest,
# mangrove and sago swamps, the strand, kunai grassland and gardens
MELANESIA_OWN = (
    "binuang", "taun", "kwila", "klinki", "castanopsis", "rhizophora", "bruguiera", "sonneratia", "avicennia", "sago_palm", "barringtonia",
    "tamanu", "beach_almond", "beach_hibiscus", "cook_pine", "pacific_kauri", "breadfruit", "naupaka", "maquis", "qato_fern", "kunai",
    "mission_grass", "pitpit", "taro", "sweet_potato",
)
SERVE_IN_MELANESIA_FROM_ELSEWHERE = (
    "coconut_palm",     # Cocos nucifera (painted 19.5 m; the research gives up to 25)
    "nipa_palm", "rattan", "wild_ginger",             # Nypa, Calamus and Alpinia: the same plants as Southeast Asia's
    "casuarina",        # Casuarina equisetifolia of the strand
    "paperbark",        # Melaleuca: the Trans-Fly savanna, and niaouli on New Caledonia
    "pandanus", "tree_fern", "bracken",
    "sugar_cane", "banana", "cassava",                # garden crops (sugar cane and banana were first grown in New Guinea)
    "basalt_rock", "basalt_heap", "lava_aa", "limestone_karren", "karst_pinnacle", "laterite_block",
    "log_wet", "log_river", "dead_tree", "driftwood",
    # added with the country table (mapmaker/packs/melanesia_country), 2026-12-11:
    "banyan",           # the strangling figs (Ficus microcarpa, the painted gajumaru, grows wild in New Guinea too); Vanuatu's banyans
    "rainforest_tree",  # Australia's wet-tropics tree: the Queensland rain forest's, and the many-species canopy of New Guinea and the islands
    "fan_palm", "cycad", "lantana", "reeds", "green_tussock", "tea_tree", "heath", "snow_grass",   # Livistona and Licuala, Cycas, the invasive
    # lantana, Phragmites, Leptospermum and the heaths and tussock of New Guinea's high mountains: on both sides of the Torres Strait
    "sword_fern",       # Nephrolepis, the tropical sword fern, under the forest
    "moss_carpet", "rhododendron_scrub",              # the mossy forest's floor and New Guinea's vireya rhododendrons
    "monkeypod", "plumeria",                          # town trees of Port Moresby, Suva and Nouméa (flora.gd TOWN_TREES)
    "ghost_gum", "bloodwood", "stringybark", "ironbark", "box", "woollybutt", "snappy_gum", "river_red_gum", "coolabah", "blue_gum",
    "gidgee", "mulga", "myall", "brigalow", "boab", "boab_bare", "bottle_tree", "kurrajong", "cypress_pine", "desert_oak",
    "desert_oak_young", "she_oak", "mallee", "sand_palm", "grass_tree", "wattle", "grevillea", "hop_bush", "senna", "emu_bush",
    "witchetty", "melaleuca_scrub", "saltbush", "bluebush", "lignum", "samphire", "everlasting", "mulla_mulla",
    "speargrass", "kangaroo_grass", "dry_grass", "mitchell_grass", "cane_grass", "spinifex", "spinifex_green", "spinifex_ring", "pasture",
    "termite_cathedral", "termite_cathedral_red", "termite_cone", "termite_dome", "termite_grey", "termite_magnetic", "termite_small",
    "termite_spinifex", "granite_boulder", "granite_mossy", "granite_red_boulder", "granite_red_stack", "granite_red_tor",
    "sandstone_rock", "sandstone_ledge", "sandstone_red_rock", "sandstone_red_ledge", "sandstone_buff_rock", "sandstone_buff_ledge",
    "banded_iron", "breakaway", "quartz_blow", "log_dry", "log_arid", "log_savanna", "dead_mulga",
    # northern Australia north of 23 S (the Top End, the Kimberley's east, the Gulf, Cape York, the Tanami's north and north
    # Queensland) as Australia's map has it; the white gums, bloodwoods, paperbarks, cycads, Themeda and speargrass of the
    # Trans-Fly and the Port Moresby savanna are the same trees and grasses
)
MELANESIA = MELANESIA_OWN + SERVE_IN_MELANESIA_FROM_ELSEWHERE
KINDS["melanesia"] = {kind: KINDS["oceania_art"][kind] for kind in MELANESIA}

# ---- Antarctica ----
# The two Antarctic packs take their pictures from everything painted before (oceania_art) and Antarctica's own
# (an_ground): only what is really there. No trees and no shrubs at all; the two flowering plants (hair grass and
# pearlwort) and the deep moss banks only on the Peninsula's maritime coasts; everywhere else stone, snow and ice
KINDS["antarctic_art"] = {**KINDS["oceania_art"], **an_ground.KINDS}
SERVE_IN_ANTARCTICA_FROM_ELSEWHERE = (
    "moss_carpet",      # Europe's Racomitrium carpet: the wet moss carpets of the maritime Antarctic (Sanionia, Warnstorfia, Andreaea)
    "snow_patch", "ice_block", "glacial_erratic", "talus", "moraine_rubble",   # North America's: the same snow, ice, scree and till
    "lava_aa",          # scoria and clinker: Deception Island's and Ross Island's young cones and flows
    "basalt_rock", "basalt_heap",                    # the volcanic coasts (Deception, James Ross Island, Ross Island)
    "granite_boulder",  # the Peninsula's granodiorite and Victoria Land's granite
)
# the Antarctic Peninsula's (antarctic_peninsula): the maritime Antarctic's plants, moss and lichen, its ice and stone
ANTARCTIC_PENINSULA = ("hair_grass", "pearlwort", "moss_bank", "lichen_boulder", "sastrugi", "pressure_ridge") + SERVE_IN_ANTARCTICA_FROM_ELSEWHERE
KINDS["antarctic_peninsula"] = {kind: KINDS["antarctic_art"][kind] for kind in ANTARCTIC_PENINSULA}
# the Ross Sea's (ross_sea): no flowering plants and no moss banks; lichen on the coast rocks, the Dry Valleys' stones,
# ice and snow
ROSS_SEA = ("lichen_boulder", "ventifact", "desert_pavement", "sastrugi", "pressure_ridge") + tuple(kind for kind in SERVE_IN_ANTARCTICA_FROM_ELSEWHERE if kind != "moss_carpet")
KINDS["ross_sea"] = {kind: KINDS["antarctic_art"][kind] for kind in ROSS_SEA}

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
    **{name: painter for module in NORTH_AMERICA + JAPAN + SOUTH_AMERICA + AFRICA + EUROPE + ASIA + OCEANIA + (an_ground,) for name, painter in module.PAINTERS.items()},
}
