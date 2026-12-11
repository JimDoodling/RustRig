"""Writes the Middle East and Central Asia's what-grows-where table (game/data/maps/middle_east/country.json): run
python3 make.py, then check_country.py on the pack folder. Written by a helper on Europe's and Africa's pattern,
2026-12-10. The stands of the box's European, Anatolian, Caucasian and Caspian corners and of its Saharan, Nile,
Sahel and Ethiopian corners are those packs' own (kept as they were, their place names trimmed to this box and their
desert and tugai stands redrawn with Asia's own pictures: saxaul, calligonum, the Euphrates poplar, the pink tamarisk);
Arabia, Iran's south, Afghanistan, Central Asia's mountains, Xinjiang, the Altai, Tibet, the Himalaya and northern and
central India are new. The reasoning is in about.txt and in each stand's about."""
import json
import os
HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, '..', '..', '..', 'game', 'data', 'maps')
OUT = os.path.join(GAME, 'middle_east', 'country.json')
NA = json.load(open(os.path.join(GAME, 'north_america', 'country.json')))
S = {}
def st(name, creeks, about, tree, shrub, ground, thing, floor, stones=None):
    d = {"creeks": creeks, "about": about, "tree": tree, "shrub": shrub, "ground": ground, "thing": thing}
    if stones: d["stones"] = stones
    d["floor"] = floor
    assert name not in S, name
    S[name] = d
E = [0, {}]
# ground colours: Muse's reviewed samples where there is one (2026-12-10-asia-ground-beaches-and-names-v2.md, and
# Europe's 2026-12-10 table for the European corner)
RUB = "a07a66"         # the Rub' al Khali's sand, sunlit dune faces east of Liwa
TAKLA = "b0a470"       # the Taklamakan's dunes near Yarkand
GOBI = "c1a27c"        # Gobi gravel, Dornogovi
TIBET = "8d854e"       # the Tibetan plateau's alpine steppe
LOESS = "ba9a75"       # sunlit loess
REGUR = "5a442f"       # the Deccan's black cotton soil, dry
LATERITE = "8d4f46"    # Kerala's laterite
DECCAN_BASALT = "8d8178"
MORAINE = "7a7572"     # the Khumbu's moraine
KAVIR = "d4d4d4"       # the Dasht-e Kavir's salt
CHERNOZEM = "453a34"
KARST = "a5a29d"
SCREE = "6c6e72"
GRANITE = "6e6962"
BASALT = "3a3634"
GREY = "8e8a82"
MEADOW = "6f9440"
REG = "5e4a3a"         # the Sahara's varnished gravel (Africa's)
ERG = "d8a46a"         # its sand (Africa's)
PEAT = "4a342b"        # Europe's colours, for the stands brought from its pack
TERRA_ROSSA = "b65930"
HEATH_SAND = "aa8d6e"
GARRIGUE = "908d82"

# ---------------- the steppe and the forest steppe (Europe's stands) ----------------
st("meadow_steppe", "some", "Meadow steppe and steppe grassland (the Streletskaya steppe, the Askania-Nova virgin steppe, the Kazakh steppe's north and the Siberian forest steppe, the unploughed slopes): knee-high feather grass silvery in the wind, fescue and sage, flowers in spring, wormwood on the grazed ground, blackthorn and dog rose in the gully heads, no trees.",
   [1, {"pedunculate_oak": 1, "wild_apple": 0.5}, 0.0], [60, {"blackthorn": 1, "dog_rose": 1, "wormwood": 1}, 0.04],
   [36000, {"feather_grass": 4, "steppe_fescue": 4, "meadow_flowers": 1, "wormwood": 1, "green_tussock": 1}, 0.6],
   [6, {"ant_mound": 1}], ["grass", 0.8, "8a8a50"])
st("dry_steppe", "dry", "Dry fescue and feather-grass steppe and wormwood steppe (the Black Sea steppe's south, Kalmykia's edge, the trans-Volga and Ural steppes, the Kazakh steppe): a low grey-green and straw sward, feather grass and Volga fescue, wormwood on the poorer and saltier ground, bare earth between the tufts.",
   E, [80, {"wormwood": 3, "saltbush": 0.4}, 0.05],
   [26000, {"steppe_fescue": 5, "feather_grass": 3, "wormwood": 2, "dry_grass": 2}, 0.4],
   [4, {"ant_mound": 1, "sandstone_buff_rock": 0.2}], ["grass", 0.7, "9a8a58"])
st("steppe_farm", "some", "The black-earth farmland of Ukraine, southern Russia and Moldova: endless fields of wheat, sunflowers and maize on the chernozem, rape and sugar beet in the forest steppe, the fields cut by shelterbelts of black locust, poplar, oak and Russian olive planted since the 1930s, straw bales.",
   [8, {"robinia": 3, "black_poplar": 2, "pedunculate_oak": 1, "russian_olive": 1, "field_maple": 0.5, "lombardy_poplar": 0.5}, 0.02],
   [15, {"blackthorn": 1, "dog_rose": 0.6, "elder": 0.5, "wormwood": 1}, 0.02],
   [46000, {"wheat": 5, "sunflower": 3, "corn": 2, "rapeseed": 0.6, "sugar_beet": 0.4, "dry_grass": 0.5}, 0.9],
   [0.6, {"hay_bales": 1}], ["crop", 1.0, CHERNOZEM])
st("forest_steppe_farm", "some", "Farmland of the forest steppe (the Ukrainian left bank, Kursk, Voronezh, Tambov, Penza, Tatarstan, Bashkiria, Chelyabinsk and the Kazakh north): wheat, sugar beet, sunflower, maize and potatoes on black earth, birch and poplar shelterbelts, oak woods in the gullies.",
   [10, {"silver_birch": 2, "black_poplar": 2, "pedunculate_oak": 1, "robinia": 0.8, "aspen": 0.5}, 0.02],
   [15, {"blackthorn": 1, "dog_rose": 0.6, "elder": 0.6}, 0.02],
   [46000, {"wheat": 5, "sunflower": 2, "sugar_beet": 1.2, "corn": 1.2, "potato": 0.8, "rapeseed": 0.4, "dry_grass": 0.4, "green_tussock": 0.3}, 0.9],
   [0.6, {"hay_bales": 1}], ["crop", 1.0, CHERNOZEM])
st("dry_steppe_farm", "dry", "Dry farming of the Volga, Ural and Kazakh steppes: wide wheat fields on chestnut soil, fallow and sunflower, a thin line of Siberian elm or Russian olive along the road (the elm shown by the poplar), hay stacked on the field edge.",
   [3, {"russian_olive": 2, "black_poplar": 1, "silver_birch": 0.5}, 0.01], [8, {"wormwood": 2}, 0.02],
   [42000, {"wheat": 6, "sunflower": 1.5, "dry_grass": 1, "steppe_fescue": 0.5}, 0.85],
   [0.5, {"hay_bales": 1}], ["crop", 0.9, "6a5a44"])
st("steppe_balka", "some", "Gullies (balki) and river valleys of the steppe: willows, black and white poplars and Russian olive along the water, reeds, blackthorn, dog rose and hawthorn scrub on the gully sides, oak woods in the bigger ravines.",
   [140, {"river_willow": 3, "black_poplar": 2, "russian_olive": 1.5, "pedunculate_oak": 0.8, "robinia": 0.6}, 0.08],
   [900, {"blackthorn": 3, "dog_rose": 2, "hawthorn": 1.5, "elder": 0.6, "creeping_willow": 1}, 0.15],
   [18000, {"reeds": 3, "green_tussock": 3, "meadow_flowers": 0.5, "cattail": 0.5}, 0.4],
   [8, {"log_river": 2, "sandstone_buff_rock": 0.4}], ["mud", 0.6, "3a3028"])
st("forest_steppe_oakwood", "some", "The oak woods of the forest steppe (the Voronezh and Kursk woods, the Moldavian and Ukrainian forest steppe, the gully woods): pedunculate oak with small-leaved lime, ash and field maple (and the Norway and Tatar maples), wild apple and pear at the edges, hazel and blackthorn below.",
   [480, {"pedunculate_oak": 5, "small_leaved_lime": 2, "ash": 1, "field_maple": 1.2, "wild_apple": 0.4, "silver_birch": 0.6, "aspen": 0.4}],
   [400, {"hazel": 3, "blackthorn": 1, "hawthorn": 0.6, "dog_rose": 0.5}, 0.12], [9000, {"green_tussock": 3, "meadow_flowers": 0.6, "steppe_fescue": 0.4}],
   [40, {"log_dry": 2, "log_wet": 1}], ["leaves", 0.9, "4a3a2a"])
st("steppe_birch_kolki", "some", "Birch and aspen groves (kolki) of the steppe's northern edge east of the Volga and in the Kazakh forest steppe, set in meadow steppe.",
   [400, {"silver_birch": 6, "aspen": 2.5, "scots_pine": 0.5}, 0.15], [300, {"dog_rose": 1, "blackthorn": 1, "creeping_willow": 0.6}, 0.1],
   [16000, {"green_tussock": 3, "steppe_fescue": 1, "meadow_flowers": 1, "feather_grass": 0.4}], [20, {"log_dry": 1}], ["grass", 0.8, "6a7a40"])
st("solonchak", "dry", "Salt flats and salt-crusted hollows (the Caspian's sors, the Manych, Baskunchak's and Elton's shores, Tuz Gölü, the Aral's dried bed and the Central Asian takyrs' salty hollows): white crust and mud, glasswort and saltwort on the rims, tamarisk.",
   E, [80, {"saltbush": 3, "tamarisk": 1}, 0.05], [1500, {"samphire": 4, "sea_lavender": 1, "dry_grass": 1}, 0.05],
   E, ["salt", 1.0, "ece6d8"])
st("caspian_reed_delta", "wet", "The deltas and reedbeds of the Volga, the Ural, the Terek, the Kura, the Amu Darya and the Syr Darya: walls of reed four metres high, reedmace, floating reed islands, willow and white poplar on the levees, lotus and water chestnut in the channels.",
   [40, {"river_willow": 4, "black_poplar": 2, "tamarisk": 0.5}, 0.03], [200, {"creeping_willow": 2, "tamarisk": 1}, 0.05],
   [32000, {"reeds": 8, "cattail": 2, "green_tussock": 1}, 0.8], [2, {"log_river": 1}], ["mud", 1.0, "3a3028"])
st("pontic_coast", "dry", "The shores of the Black Sea, the Sea of Azov and the Caspian (the Kinburn and Arabat spits, the Dobruja's and Crimea's beaches, the Caspian's sandy coast): shell and sand beaches, sea kale and lyme grass, saltwort, tamarisk and sea buckthorn, reeds at the limans.",
   [3, {"tamarisk": 2, "russian_olive": 1, "black_poplar": 0.3}, 0.0], [300, {"tamarisk": 2, "sea_buckthorn": 1.5, "saltbush": 1.5}, 0.06],
   [8000, {"lyme_grass": 2, "dry_grass": 3, "samphire": 1, "reeds": 1, "marram": 0.6}, 0.2], [2, {"driftwood": 1}], ["sand", 0.9, "c8b898"])
st("crimean_farm", "dry", "Farms of the Crimea and the Black Sea's northern shore (the Kerch and Taman peninsulas, Bessarabia's south): wheat and sunflower, the lavender fields of Bakhchysarai and the Crimean foothills, orchards, poplar and black locust windbreaks.",
   [8, {"robinia": 2, "black_poplar": 1.5, "lombardy_poplar": 1, "wild_apple": 0.6, "almond": 0.4}, 0.02], [15, {"dog_rose": 1, "blackthorn": 0.6, "wormwood": 0.6}, 0.02],
   [44000, {"wheat": 4, "sunflower": 2, "lavender_field": 0.8, "corn": 0.6, "dry_grass": 1.5}, 0.88], [0.4, {"hay_bales": 1}], ["crop", 0.9, CHERNOZEM])

# ---------------- the plains, the Carpathians and the Balkans' eastern edge (Europe's stands) ----------------
st("reed_fen", "wet", "Reed fen and river marsh (the Pripet and Polesie, the Dnieper's and the Desna's marshes, the Danube's lower reaches): a sea of reeds and reedmace, sedge, black alder carr and willows standing in the water.",
   [80, {"black_alder": 4, "river_willow": 2, "silver_birch": 0.6}, 0.05], [600, {"creeping_willow": 2, "alder_thicket": 1}, 0.1],
   [30000, {"reeds": 6, "cattail": 2, "green_tussock": 2}, 0.7], [3, {"log_wet": 1, "beaver_lodge": 0.15}], ["mud", 1.0, "3a3028"])
st("raised_bog", "wet", "Raised bogs and fens of the lowlands (the Polesie marshes, the Belarusian and Smolensk bogs, the Meshchera): sphagnum hummocks and lawns, heather and cottongrass, stunted pine and birch, reed and sedge fen and black alder carr round the edge.",
   [100, {"scots_pine": 3, "silver_birch": 2, "black_alder": 1.5, "dead_tree": 0.3}, 0.1], [500, {"creeping_willow": 2, "dwarf_birch": 1, "alder_thicket": 1}, 0.12],
   [26000, {"sphagnum_bog": 4, "cottongrass_tussock": 2, "heather": 2, "reeds": 2, "purple_moor_grass": 1}, 0.6],
   [3, {"log_wet": 1, "beaver_lodge": 0.1}], ["moss", 1.0, PEAT])
st("lowland_river", "some", "Rivers of the plains (the Dnieper, the Desna, the Pripet, the Dniester, the Prut, the lower Danube, the Don above the steppe): white willows and black poplars on the banks and islands, black alder and ash, hybrid poplar rows, reeds in the backwaters, logs washed up on the gravel; beavers back on most of them.",
   [220, {"river_willow": 4, "black_poplar": 3, "black_alder": 2, "ash": 1, "pedunculate_oak": 0.5, "lombardy_poplar": 0.3}, 0.12],
   [700, {"creeping_willow": 2, "hawthorn": 0.6, "elder": 0.8, "blackberry": 1.2, "alder_thicket": 0.6}, 0.2],
   [16000, {"reeds": 3, "green_tussock": 3, "cattail": 0.6, "meadow_flowers": 0.4}, 0.4],
   [10, {"log_river": 3, "beaver_lodge": 0.1}], ["mud", 0.6, "4a3a2c"])
st("central_mixed_forest", "some", "The forest of the North European Plain from the Elbe to the Dnieper (Polesie and the Belarusian woods, Ukraine's north-west, the Bryansk forests): Scots pine above all (well over half of Belarus' and northern Ukraine's forest), birch, oak and spruce among it, lime, hornbeam and Norway maple (the sycamore's pictures) where the ground is better, black alder in the wet, aspen in the gaps, hazel below; fallen giants lie where they fell.",
   [620, {"scots_pine": 5, "silver_birch": 2, "pedunculate_oak": 1.4, "norway_spruce": 1.2, "small_leaved_lime": 0.6, "hornbeam": 0.6, "black_alder": 0.6, "aspen": 0.5, "sycamore": 0.3, "beech": 0.2, "conifer_snag": 0.2}],
   [350, {"hazel": 3, "rowan": 0.6, "alder_thicket": 0.4, "elder": 0.3}, 0.1], [9000, {"bilberry": 2, "green_tussock": 2, "bracken": 1.5, "lingonberry": 0.6}],
   [80, {"log_wet": 3, "log_boreal": 2, "glacial_erratic": 1, "ant_mound": 0.6}], ["needles", 0.9, "4a3e2c"])
st("northern_pasture", "some", "Open grass of the plains of Belarus, northern Ukraine and western Russia (water meadows, hay meadows, the abandoned fields of the collective farms going back to birch): pasture and hay with birch and willow clumps, alder by the ditches, grey boulders.",
   [12, {"silver_birch": 3, "river_willow": 1.5, "black_alder": 1, "pedunculate_oak": 0.5, "aspen": 0.5}, 0.03],
   [80, {"alder_thicket": 1, "hawthorn": 1, "dog_rose": 0.6, "creeping_willow": 0.6}, 0.05],
   [36000, {"pasture": 4, "hay_meadow": 3, "green_tussock": 2, "meadow_flowers": 0.5, "fireweed": 0.2}, 0.7],
   [1.5, {"hay_bales": 1, "glacial_erratic": 1.5}], ["grass", 1.0, MEADOW])
st("central_farm", "some", "Farms of Belarus, western and northern Ukraine and the Smolensk and Bryansk country: long strips of wheat, rye and triticale, rape, potatoes, maize and beet, old pear and apple trees and lime avenues along the roads, birch and willow by the field ditches, a cross or a little shrine at the crossroads in western Ukraine.",
   [14, {"silver_birch": 2, "wild_apple": 1.5, "small_leaved_lime": 1, "river_willow": 1, "pedunculate_oak": 0.8, "black_poplar": 0.6, "wild_cherry": 0.6}, 0.03],
   [40, {"blackthorn": 1, "hawthorn": 1, "elder": 1, "dog_rose": 0.6, "hazel": 0.4}, 0.03],
   [44000, {"wheat": 5, "rapeseed": 2, "potato": 1.2, "corn": 1.5, "sugar_beet": 0.8, "hay_meadow": 1, "meadow_flowers": 0.15}, 0.88],
   [0.8, {"hay_bales": 1, "wayside_cross": 0.06, "glacial_erratic": 0.2}], ["crop", 0.9, "5a4834"])
st("oak_hornbeam_forest", "some", "Oak and hornbeam forest of the plains (the Codri of Moldova, Moldavia's and Podolia's woods, Transylvania's lowland woods, the Danube plain's last stands): pedunculate and sessile oak over a hornbeam storey, small-leaved lime, ash, field maple and wild cherry, hazel and hawthorn below, bramble and bracken.",
   [520, {"pedunculate_oak": 3, "sessile_oak": 2, "hornbeam": 3, "small_leaved_lime": 1, "ash": 0.8, "field_maple": 0.5, "wild_cherry": 0.4, "beech": 0.6}],
   [400, {"hazel": 3, "hawthorn": 1, "elder": 0.4, "blackberry": 1}, 0.12], [8000, {"green_tussock": 2, "bracken": 1.5, "meadow_flowers": 0.2}],
   [60, {"log_wet": 3, "dead_tree": 0.3}], ["leaves", 1.0, "5a4030"])
st("puszta", "dry", "The puszta (the Bărăgan's last grass, the Budjak, the Moldavian steppe): short grazed fescue and feather grass on salty or sandy ground, sheep and grey cattle, wormwood, a well sweep, a lone poplar or robinia clump far off, hay stacked.",
   [2, {"black_poplar": 1, "robinia": 1, "russian_olive": 0.5, "wild_apple": 0.3}, 0.0], [60, {"wormwood": 2, "hawthorn": 0.4, "dwarf_juniper": 0.3}, 0.04],
   [34000, {"steppe_fescue": 5, "pasture": 2, "feather_grass": 1.5, "wormwood": 1, "meadow_flowers": 0.6}, 0.6],
   [1, {"hay_bales": 1}], ["grass", 0.8, "8a8a50"])
st("pannonian_farm", "some", "Farms of the Wallachian and Bulgarian Danube plain, Moldavia, Moldova and the Budjak: maize and wheat by the square kilometre, sunflowers, rape and beet, black locust copses, Lombardy and hybrid poplar rows, walnut and mulberry along the villages, crucifixes at the field corners.",
   [8, {"robinia": 3, "black_poplar": 1.5, "lombardy_poplar": 1, "russian_olive": 0.5, "wild_cherry": 0.4, "pedunculate_oak": 0.4}, 0.02],
   [20, {"elder": 1, "blackthorn": 1, "dog_rose": 0.6, "hawthorn": 0.6}, 0.02],
   [46000, {"corn": 4, "wheat": 4, "sunflower": 2, "rapeseed": 1, "sugar_beet": 0.3, "meadow_flowers": 0.4}, 0.9],
   [0.6, {"hay_bales": 1, "wayside_cross": 0.03}], ["crop", 1.0, "4a3e34"])
st("sarmatic_forest", "some", "The mixed forest of the Russian heartland round Moscow, Smolensk, Vladimir, Nizhny Novgorod and Kazan: Norway spruce, birch and Scots pine in about equal measure, aspen in every gap, oak, small-leaved lime and Norway maple (the sycamore's pictures) on the richer ground, grey alder thickets along the old fields; hazel below, bilberry and wood sorrel, ant mounds.",
   [640, {"norway_spruce": 3.5, "silver_birch": 3, "scots_pine": 2.5, "aspen": 1.2, "pedunculate_oak": 0.6, "small_leaved_lime": 0.5, "black_alder": 0.5, "sycamore": 0.3, "ash": 0.2, "conifer_snag": 0.2}],
   [400, {"hazel": 2.5, "rowan": 0.8, "alder_thicket": 1, "elder": 0.3}, 0.1], [10000, {"bilberry": 2.5, "green_tussock": 2, "bracken": 1, "lingonberry": 0.6, "fireweed": 0.2}],
   [80, {"log_boreal": 3, "log_wet": 2, "glacial_erratic": 1.5, "ant_mound": 0.8}], ["needles", 0.9, "4a3e2c"])
st("pine_heath_forest", "some", "Scots pine forest on the sands of the North European Plain (the Polesie and Meshchera sands, the Donets' and the Don's sandy terraces, the Oleshky sands' planted pines): straight orange-topped pines, a few birches and oaks, heather, bilberry and wavy hair-grass beneath, sand showing on the tracks.",
   [560, {"scots_pine": 8, "silver_birch": 1, "sessile_oak": 0.6, "norway_spruce": 0.4}],
   [200, {"dwarf_juniper": 0.5, "broom": 0.6, "sessile_oak": 0.4}, 0.06], [14000, {"heather": 3, "bilberry": 3, "green_tussock": 2, "reindeer_lichen": 0.4}, 0.3],
   [30, {"log_conifer": 2, "glacial_erratic": 1, "ant_mound": 0.6}], ["sand", 0.6, HEATH_SAND])
st("beech_forest", "some", "Beech high forest (the Carpathian foothills, the Bukovina, the Codri's hills, the Crimean mountains): a cathedral of smooth grey trunks 30-35 m tall under a closed ceiling, almost nothing below, sessile oak, sycamore, ash and hornbeam mixed in, deep brown leaf litter.",
   [480, {"beech": 8, "sessile_oak": 1, "sycamore": 0.6, "ash": 0.5, "hornbeam": 0.6, "wild_cherry": 0.2}],
   [120, {"hazel": 1, "beech": 1, "elder": 0.3}, 0.05], [2500, {"green_tussock": 1, "bracken": 0.3}, 0.1],
   [50, {"log_wet": 3, "dead_tree": 0.2, "sandstone_rock": 0.4, "sandstone_ledge": 0.3}], ["leaves", 1.0, "6a4a30"])
st("beech_fir_forest", "wet", "The mountain beech-fir forest of the Eastern Carpathians, the Rhodopes and the Balkan range (with spruce): beech and silver fir 40 m tall, spruce and sycamore mixed in, little light on the floor, mossy boulders and fallen trunks.",
   [560, {"beech": 4, "silver_fir": 3, "norway_spruce": 2, "sycamore": 0.6, "ash": 0.3}],
   [200, {"hazel": 0.6, "elder": 0.4, "beech": 1, "silver_fir": 0.6}, 0.06], [6000, {"green_tussock": 1.5, "bilberry": 1, "bracken": 1}, 0.1],
   [80, {"log_wet": 2, "log_conifer": 2, "limestone_floaters": 1, "granite_mossy": 1}], ["needles", 1.0, "5a4030"])
st("montane_spruce", "wet", "Montane and subalpine spruce forest (the Carpathians' upper forest, the Rhodopes' upper slopes, the Pontic mountains' oriental spruce): dark, close Norway spruce with some fir and larch, bilberry and moss beneath, rock and fallen trunks, wood ants' mounds.",
   [600, {"norway_spruce": 8, "silver_fir": 1, "european_larch": 0.8, "sycamore": 0.2, "rowan": 0.3, "conifer_snag": 0.3}],
   [200, {"rowan": 0.6, "alder_thicket": 0.4, "dwarf_juniper": 0.3}, 0.06], [9000, {"bilberry": 4, "green_tussock": 1.5, "lingonberry": 0.6, "fireweed": 0.2}],
   [100, {"log_conifer": 3, "granite_mossy": 1.5, "limestone_floaters": 1, "ant_mound": 0.6, "talus": 0.5}], ["needles", 0.9, "4a3e2c"])
st("carpathian_hay_meadow", "some", "The Carpathian and Balkan hay meadows (Maramureș, the Bucovina, Transylvania's eastern hills, the Hutsul country): steep flower-rich meadows mown by hand, the hay built into tall stacks round a pole, scattered old pear, apple and walnut trees, beech and spruce woods at the edges, a wooden cross by the road.",
   [16, {"wild_apple": 2, "wild_cherry": 1, "beech": 1, "norway_spruce": 1, "hornbeam": 0.5, "silver_birch": 0.4}, 0.04],
   [80, {"hawthorn": 2, "hazel": 2, "dog_rose": 1, "blackthorn": 1, "dwarf_juniper": 0.6}, 0.06],
   [38000, {"hay_meadow": 4, "meadow_flowers": 3, "pasture": 2, "green_tussock": 1}, 0.75],
   [2.5, {"haystack": 1, "wayside_cross": 0.012}], ["grass", 1.0, MEADOW])
st("carpathian_farm", "some", "Village farms of the Carpathians and the Balkan hills: small strips of potatoes, maize, wheat, oats and hay, plum, apple and walnut trees, haystacks by the barns, a painted wayside cross or a troiță at the village end.",
   [14, {"wild_apple": 2, "wild_cherry": 1.5, "black_poplar": 0.5, "silver_birch": 0.4}, 0.04], [50, {"hazel": 1, "hawthorn": 1, "elder": 1, "dog_rose": 0.6}, 0.04],
   [42000, {"potato": 2, "corn": 2.5, "wheat": 2, "hay_meadow": 2.5, "pasture": 1}, 0.85],
   [1.5, {"haystack": 1, "wayside_cross": 0.02}], ["crop", 0.9, "5a4834"])
st("carpathian_treeline", "some", "The Carpathians' and the Balkan ranges' treeline (Chornohora, Rodna, the Călimani, the Rila's eastern end): spruce shrinking to the timberline at about 1500-1700 m, with stone pine in the Carpathians and the Rila, then a belt of mountain pine krummholz and green alder, bilberry heath and juniper; grazing has pushed it all down.",
   [120, {"norway_spruce": 4, "arolla_pine": 1, "european_larch": 0.3, "rowan": 0.3}, 0.05],
   [2400, {"mountain_pine": 6, "alder_thicket": 1.5, "dwarf_juniper": 1.5}, 0.35],
   [18000, {"bilberry": 3, "green_tussock": 3, "alpine_meadow": 1.5, "lingonberry": 1}, 0.4],
   [120, {"granite_boulder": 2, "talus": 2, "granite_mossy": 1, "limestone_floaters": 0.6}], ["moss", 0.7, "5a6040"], [0.3, SCREE])
st("balkan_alpine", "dry", "The alpine grassland of the Carpathians, the Balkan ranges and the Dinarides' high tops (the Rodna and Chornohora ridges, the Balkan range's crest): mat-grass and fescue swards grazed by sheep, bilberry and juniper, rock and scree, snow patches into summer, cairns on the ridge paths.",
   E, [200, {"dwarf_juniper": 2, "mountain_pine": 1}, 0.05], [22000, {"alpine_meadow": 4, "green_tussock": 3, "bilberry": 1, "meadow_flowers": 0.5}, 0.4],
   [220, {"talus": 4, "granite_boulder": 2, "limestone_floaters": 1, "moraine_rubble": 1, "snow_patch": 1, "road_cairn": 0.02}], ["grass", 0.7, "6a7044"], [0.5, SCREE])
st("alpine_stream", "wet", "Mountain torrents of the Carpathians, the Caucasus and the Pontic and Elburz ranges: grey alder and willow scrub on the gravel, boulders and braided bars of white glacier-milk water, sycamore and ash lower down.",
   [100, {"sycamore": 1.5, "ash": 1, "norway_spruce": 1.5, "river_willow": 1, "european_larch": 0.4}, 0.05],
   [1500, {"alder_thicket": 4, "creeping_willow": 2, "arctic_willow": 0.5}, 0.3],
   [9000, {"green_tussock": 3, "meadow_flowers": 1, "fireweed": 0.5}, 0.3],
   [140, {"granite_boulder": 3, "moraine_rubble": 2, "glacial_erratic": 1.5, "log_river": 0.5}], ["grit", 0.9, "7a7670"], [0.5, GREY])
st("submediterranean_oakwood", "some", "The sub-Mediterranean oak woods of the eastern Balkans, the Crimea and western Anatolia: Turkey, Hungarian and downy oaks (shown by the two oaks' pictures), hop-hornbeam and oriental hornbeam (the hornbeam), manna ash, field maple and wild cherry, coppiced low on the poor hills, dogwood, hawthorn and blackthorn below.",
   [460, {"sessile_oak": 3, "pedunculate_oak": 2.5, "hornbeam": 2, "ash": 0.6, "field_maple": 0.6, "wild_cherry": 0.3, "small_leaved_lime": 0.3}],
   [500, {"hawthorn": 1.5, "blackthorn": 1, "hazel": 1, "dog_rose": 0.6, "dwarf_juniper": 0.4}, 0.12],
   [10000, {"green_tussock": 3, "dry_grass": 1, "meadow_flowers": 0.4}, 0.2],
   [50, {"log_dry": 2, "limestone_floaters": 1, "sandstone_rock": 0.3}], ["leaves", 0.9, "6a5038"])
st("balkan_farm", "some", "Farms of Bulgaria, Thrace and the Dobruja: wheat, maize and sunflower, tobacco on the hills, the rose and lavender fields of the Kazanlak and Thracian valleys, black locust, walnut and poplar along the roads, haystacks in the hill villages.",
   [8, {"robinia": 2, "black_poplar": 1.5, "lombardy_poplar": 1, "wild_cherry": 0.6, "pedunculate_oak": 0.5}, 0.02],
   [20, {"elder": 1, "blackthorn": 1, "dog_rose": 1, "hawthorn": 0.6}, 0.02],
   [46000, {"wheat": 4, "corn": 2.5, "sunflower": 2.5, "lavender_field": 0.4, "rapeseed": 0.4, "dry_grass": 0.6}, 0.9],
   [0.6, {"hay_bales": 1, "haystack": 0.3}], ["crop", 1.0, "6a5240"])
st("balkan_pasture", "some", "Grazed lowland and hill pasture of the Balkans, Thrace, the Dobruja and the Caucasus' foothills: short sheep-bitten grass gone gold by July, thistles and spurge, wild pear and oak left standing as shade trees, thickets of hawthorn, blackthorn, dog rose and Christ's thorn (the blackthorn's pictures), prickly juniper, a hay stack by the fold.",
   [4, {"wild_apple": 2, "pedunculate_oak": 1.5, "black_poplar": 0.5, "robinia": 0.4}, 0.02],
   [300, {"blackthorn": 3, "hawthorn": 2, "dog_rose": 1.5, "dwarf_juniper": 0.6, "elder": 0.3}, 0.06],
   [30000, {"pasture": 3, "dry_grass": 3, "green_tussock": 1.5, "meadow_flowers": 0.6, "steppe_fescue": 0.6}, 0.45],
   [15, {"limestone_floaters": 1, "haystack": 0.15, "hay_bales": 0.1}], ["grass", 0.8, "8a8650"])
st("balkan_pine_forest", "some", "The pine forests of the Balkan and Anatolian mountains (black pine on the Rhodopes, Uludağ and the Anatolian ranges, and the Crimea's Pallas pine; shown by the Scots pine's pictures, with Scots pine itself higher up), with Greek and Bulgarian fir (the silver fir) and beech in the gullies, on limestone and serpentine.",
   [420, {"scots_pine": 6, "silver_fir": 2, "beech": 1, "conifer_snag": 0.3}, 0.1],
   [250, {"dwarf_juniper": 1.5, "hawthorn": 0.4}, 0.08], [10000, {"green_tussock": 2, "dry_grass": 2, "bilberry": 0.5}, 0.2],
   [90, {"limestone_floaters": 2, "log_conifer": 1.5, "talus": 1}], ["needles", 0.8, "6a5038"], [0.2, KARST])
st("greek_fir_forest", "some", "The fir forests of the Anatolian mountains (Trojan fir on Kaz Dağı, Uludağ's and the Bolu mountains' Bornmüller and Nordmann firs, Cilician fir on the Taurus; the silver fir's pictures), with black pine and junipers on the open ridges.",
   [480, {"silver_fir": 7, "scots_pine": 1.5, "spanish_juniper": 0.4, "conifer_snag": 0.3}],
   [200, {"dwarf_juniper": 1.5, "kermes_oak": 0.4}, 0.06], [7000, {"dry_grass": 2, "green_tussock": 2}, 0.15],
   [100, {"limestone_floaters": 3, "log_conifer": 1.5}], ["needles", 0.8, "6a5038"], [0.25, KARST])
st("mountain_village_farm", "some", "Farms of the southern mountains (the Rhodopes, the Taurus and the Pontic and Caucasus valleys): small terraced fields of wheat, maize and potatoes, hay meadows, walnut, chestnut, apple and plum trees, haystacks, terraces abandoned to scrub.",
   [16, {"sweet_chestnut": 1.5, "wild_apple": 1.5, "wild_cherry": 1, "pedunculate_oak": 0.6, "black_poplar": 0.4}, 0.04],
   [60, {"hawthorn": 1.5, "blackthorn": 1, "dog_rose": 1, "hazel": 1, "dwarf_juniper": 0.4}, 0.05],
   [42000, {"wheat": 2.5, "corn": 2, "hay_meadow": 3, "potato": 1, "pasture": 1}, 0.85],
   [1.2, {"haystack": 1, "hay_bales": 0.5, "limestone_floaters": 0.4}], ["crop", 0.9, "6a5240"])

# ---------------- the Urals and the taiga's edge (Europe's stands) ----------------
st("urals_taiga", "some", "Mountain taiga of the Urals: Siberian spruce, Siberian fir and Siberian stone pine (shown by the spruce, the silver fir and the arolla), Siberian larch (the larch) and birch on the slopes, pine on the eastern dry ridges, quartzite and granite tors on the crests.",
   [650, {"norway_spruce": 4, "silver_fir": 2, "arolla_pine": 1, "european_larch": 1, "silver_birch": 1.5, "scots_pine": 1, "conifer_snag": 0.3}],
   [250, {"rowan": 0.6, "dwarf_juniper": 0.4, "alder_thicket": 0.6}, 0.1],
   [11000, {"bilberry": 4, "lingonberry": 2, "green_tussock": 1.5, "fireweed": 0.4}],
   [100, {"log_boreal": 3, "log_conifer": 1, "granite_mossy": 1.5, "granite_tor": 0.5, "ant_mound": 0.4}], ["needles", 0.8, "4a3e2c"])
st("urals_subalpine", "some", "The Urals' treeline: crooked birch and low stone pine and larch in open groves, juniper and dwarf birch, tall herb and bilberry glades, stone rivers (kurums) of lichened boulders.",
   [180, {"mountain_birch": 4, "european_larch": 1.5, "arolla_pine": 1.5, "norway_spruce": 1}, 0.1],
   [700, {"dwarf_birch": 3, "dwarf_juniper": 1.5, "alder_thicket": 1}, 0.2],
   [16000, {"bilberry": 2, "green_tussock": 2, "reindeer_lichen": 2, "crowberry": 2}, 0.4],
   [180, {"talus": 4, "granite_boulder": 2, "glacial_erratic": 1, "snow_patch": 0.4}], ["moss", 0.8, "6a6a44"], [0.5, GREY])
st("urals_south_forest", "some", "The forests of the Southern Urals (Bashkiria's ranges, the Zilair plateau, Shulgan-Tash, the Ufa plateau): small-leaved lime, Norway maple (the sycamore's pictures), wych elm and pedunculate oak on the western slopes, birch, aspen, Scots pine and larch on the eastern ones, spruce and fir only in the high cold valleys; hazel, rowan and dog rose below, tall herbs and bracken in the glades.",
   [560, {"small_leaved_lime": 3, "silver_birch": 3, "scots_pine": 2, "pedunculate_oak": 1.2, "sycamore": 1.2, "aspen": 1, "european_larch": 0.4, "norway_spruce": 0.4}],
   [350, {"hazel": 3, "rowan": 0.8, "dog_rose": 0.6, "elder": 0.3}, 0.1],
   [10000, {"green_tussock": 3, "meadow_flowers": 0.8, "bracken": 1, "bilberry": 0.4, "fireweed": 0.2}],
   [70, {"log_wet": 2, "log_boreal": 1, "limestone_floaters": 0.6, "ant_mound": 0.4}], ["leaves", 0.9, "4a3e2c"])
st("taiga_clearing", "some", "Felled and burnt taiga growing back, and the cleared ground round the villages: a thicket of young birch, aspen and pine among stumps and slash, fireweed blazing pink, raspberry and grass, a few seed pines left standing.",
   [200, {"silver_birch": 4, "aspen": 2, "scots_pine": 1.5, "norway_spruce": 1, "conifer_snag": 0.4}, 0.1],
   [900, {"silver_birch": 2, "rowan": 0.6, "dwarf_juniper": 0.6, "alder_thicket": 1}, 0.2],
   [22000, {"fireweed": 4, "green_tussock": 4, "bilberry": 1, "lingonberry": 1, "bracken": 0.5}, 0.5],
   [80, {"log_boreal": 5, "dead_tree": 0.5, "glacial_erratic": 1.5}], ["leaves", 0.7, "5a4a34"])
st("taiga_bog", "wet", "The taiga's raised bogs and fens (the Urals' and western Siberia's ryams, the Vasyugan's southern edge): open sphagnum lawns and hummocks with heather, cottongrass and cranberry, stunted Scots pine and birch dotted over them, pools and wet sedge flarks.",
   [90, {"scots_pine": 5, "silver_birch": 1.5, "dead_tree": 0.3}, 0.1], [700, {"dwarf_birch": 3, "dwarf_juniper": 0.3}, 0.15],
   [26000, {"sphagnum_bog": 5, "cottongrass_tussock": 3, "heather": 1.5, "green_tussock": 1.5, "crowberry": 0.6}, 0.6],
   [3, {"log_boreal": 1, "beaver_lodge": 0.1}], ["moss", 1.0, "6a6040"])
st("taiga_river", "wet", "Rivers and lake shores of the taiga: grey alder and willow thickets, black alder in the south, birch and spruce leaning over the water, reeds and sedge in the bays, beaver dams and lodges, logs washed up.",
   [260, {"silver_birch": 3, "black_alder": 2, "norway_spruce": 2, "river_willow": 1.5, "aspen": 0.6}, 0.1],
   [1500, {"alder_thicket": 4, "arctic_willow": 1, "creeping_willow": 1}, 0.3],
   [14000, {"reeds": 2, "green_tussock": 3, "cattail": 0.5, "fireweed": 0.5}, 0.4],
   [12, {"log_river": 3, "beaver_lodge": 0.3, "glacial_erratic": 1}], ["mud", 0.6, "3a3028"])
st("taiga_farm", "some", "Farms of the taiga (the Urals' and western Siberia's forest villages): hay and pasture with white-wrapped silage bales, barley and oats, potatoes, birches and rowans by the houses and along the field ditches, the forest close round.",
   [14, {"silver_birch": 4, "rowan": 1, "aspen": 0.6, "norway_spruce": 0.5}, 0.03], [40, {"alder_thicket": 1, "arctic_willow": 0.5}, 0.04],
   [40000, {"hay_meadow": 4, "wheat": 2.5, "pasture": 2, "potato": 0.4, "rapeseed": 0.2, "lupine": 0.2, "fireweed": 0.2}, 0.85],
   [0.8, {"hay_bales": 1, "glacial_erratic": 0.3}], ["crop", 0.9, "5a4a34"])
st("taiga_pine", "some", "Pine taiga on the drier and thinner ground, sand, eskers and rock (the Urals' eastern foothills and the Tobol's and the Irtysh's sandy terraces, the ribbon pine forests of the Kulunda): tall orange-barked Scots pine, more open than the spruce, a few birches and spruces among them, over a floor of lingonberry, heather, crowberry and bilberry with pale reindeer lichen on the driest knolls, granite boulders.",
   [480, {"scots_pine": 7, "silver_birch": 1.2, "norway_spruce": 1.2, "conifer_snag": 0.4}, 0.2],
   [150, {"dwarf_juniper": 1, "dwarf_birch": 0.4}, 0.1],
   [16000, {"lingonberry": 3, "reindeer_lichen": 2.5, "heather": 2, "crowberry": 1.5, "bilberry": 2}, 0.4],
   [70, {"glacial_erratic": 2, "granite_mossy": 1.5, "granite_sheet": 1, "log_boreal": 1, "ant_mound": 0.5}], ["moss", 0.7, "9a9478"])
st("fell_high", "dry", "The high stone fields of the Urals (the Iremel's and Yamantau's kurums): boulder fields and frost-sorted gravel, moss and lichen in patches, a few grass tufts, snow beds lying into August.",
   E, [20, {"arctic_willow": 1}, 0.0],
   [4000, {"reindeer_lichen": 3, "tundra_heath": 2, "green_tussock": 1, "moss_carpet": 0.5}, 0.1],
   [260, {"talus": 5, "moraine_rubble": 3, "glacial_erratic": 2, "granite_boulder": 1.5, "snow_patch": 2.5, "road_cairn": 0.01}], ["rock", 0.9, "5e5a56"], [0.8, SCREE])

# ---------------- the Mediterranean corner: Crete, Cyprus, western and southern Anatolia, the Levant (Europe's stands) ----------------
st("maquis", "dry", "Maquis on the acid rocks of the Mediterranean (the Aegean islands, western Anatolia, Cyprus' Troodos foothills): a dark, dense evergreen scrub about three metres high of holm oak coppice, strawberry tree, mastic, wild olive, tree heath and cistus, with Aleppo and Turkish pines leaning out of it.",
   [60, {"aleppo_pine": 2, "holm_oak": 2, "olive": 1, "stone_pine": 0.4, "cork_oak": 0.4}, 0.03],
   [3200, {"holm_oak": 2, "strawberry_tree": 2, "mastic": 3, "kermes_oak": 1.5, "cistus": 2, "olive": 1, "broom": 0.6, "phoenician_juniper": 0.3}, 0.4],
   [9000, {"dry_grass": 3, "rosemary": 1, "french_lavender": 0.6, "green_tussock": 0.6}, 0.2],
   [60, {"granite_boulder": 1.5, "limestone_floaters": 1.5, "log_dry": 0.6}], ["grit", 0.8, "8a6a50"], [0.2, GARRIGUE])
st("garrigue", "dry", "Garrigue and phrygana on the limestone (Crete and the Aegean islands, Cyprus, the Levant's hills): knee-high cushions of kermes oak, rosemary, thyme, French lavender and cistus over bare white rock and red earth, a few Aleppo pines and wild olives, spiny broom.",
   [12, {"aleppo_pine": 3, "olive": 1, "holm_oak": 0.6, "carob": 0.3}, 0.0],
   [2800, {"kermes_oak": 4, "rosemary": 3, "cistus": 2, "broom": 1, "mastic": 1, "phoenician_juniper": 0.4}, 0.3],
   [9000, {"thyme": 3, "french_lavender": 1.5, "dry_grass": 3, "esparto": 0.3}, 0.2],
   [120, {"limestone_floaters": 3, "limestone_karren": 1.5}], ["rock", 0.6, GARRIGUE], [0.4, KARST])
st("olive_grove_country", "dry", "Olive groves where they cover the land (Crete, Lesbos, the Aegean coast of Turkey, the Galilee and the Syrian north-west): old grey-silver olives in rows at full height on red or pale earth, a little grass and thistle between, a carob, almond or cypress by the farm.",
   [160, {"olive": 9, "almond": 0.4, "carob": 0.3, "italian_cypress": 0.2}, 0.3], [20, {"prickly_pear": 1, "retama": 0.6, "oleander": 0.2}, 0.02],
   [12000, {"dry_grass": 4, "wheat": 0.6, "meadow_flowers": 0.4}, 0.25], [4, {"limestone_floaters": 1}], ["clay", 0.6, TERRA_ROSSA])
st("med_rocky_coast", "dry", "The Mediterranean's rocky shores (the Aegean islands, Turkey's headlands, Cyprus, the Lebanese coast): limestone and granite headlands with Phoenician juniper, mastic, rosemary and samphire in the spray, Aleppo pines bent seaward, prickly pear and agave run wild.",
   [20, {"aleppo_pine": 4, "stone_pine": 1, "olive": 0.6, "carob": 0.3}, 0.02], [700, {"phoenician_juniper": 2, "mastic": 2, "rosemary": 1.5, "prickly_pear": 1, "agave": 0.6, "saltbush": 0.6}, 0.15],
   [6000, {"dry_grass": 3, "samphire": 1, "thyme": 1}, 0.15],
   [120, {"limestone_karren": 2, "limestone_floaters": 2, "granite_boulder": 1}], ["rock", 0.7, GARRIGUE], [0.4, KARST])
st("med_dunes", "dry", "The Mediterranean's sandy shores (the Turkish and Cypriot beaches, the Levant's coast from Haifa to Gaza): marram on the foredunes, Phoenician juniper and mastic on the fixed dunes, stone pine behind, the sand burning white in summer.",
   [12, {"stone_pine": 3, "phoenician_juniper": 1, "tamarisk": 0.5}, 0.0], [400, {"phoenician_juniper": 2, "mastic": 1, "retama": 1}, 0.08],
   [3500, {"marram": 5, "lyme_grass": 0.4, "dry_grass": 1}, 0.1], [3, {"driftwood": 1}], ["sand", 1.0, "e0d0a8"])
st("med_lagoon", "wet", "The Mediterranean's deltas and lagoons (the Evros, Göksu and Seyhan deltas, the Büyük Menderes' lagoons, Larnaca's salt lake): reedbeds, salicornia flats white with salt in summer, tamarisk thickets, flamingos on the étangs.",
   [20, {"tamarisk": 3, "black_poplar": 0.6, "river_willow": 0.6}, 0.02], [500, {"tamarisk": 3, "saltbush": 2}, 0.1],
   [24000, {"reeds": 4, "samphire": 3, "sea_lavender": 1, "cattail": 1, "cordgrass": 0.4}, 0.6], [1, {"driftwood": 0.5}], ["mud", 1.0, "5a5040"])
st("aegean_farm", "dry", "Farms of western and southern Anatolia's valleys and plains (the Menderes and Gediz valleys, Çukurova, the Amik plain): wheat and cotton (the maize stands for it), sunflower, olives and figs, tobacco, poplar rows by the irrigation canals.",
   [12, {"olive": 3, "lombardy_poplar": 1, "black_poplar": 1, "italian_cypress": 0.4, "almond": 0.4}, 0.03], [20, {"oleander": 0.6, "prickly_pear": 0.4, "blackberry": 0.4}, 0.02],
   [44000, {"wheat": 4, "corn": 2.5, "sunflower": 0.8, "rice_paddy": 0.2, "dry_grass": 1.2}, 0.88],
   [0.5, {"hay_bales": 1}], ["crop", 0.9, "8a7458"])
st("south_med_farm", "dry", "Farms of Crete and Cyprus: durum wheat on the bare hills, olive and almond trees, carobs in the field corners, prickly pear hedges and agaves gone wild, cypress by the farms.",
   [14, {"olive": 4, "almond": 1.5, "carob": 1, "italian_cypress": 0.5}, 0.04], [40, {"prickly_pear": 2, "agave": 0.6, "mastic": 0.5, "oleander": 0.2}, 0.04],
   [44000, {"wheat": 5, "dry_grass": 3, "sunflower": 0.2}, 0.85],
   [1, {"limestone_floaters": 1, "hay_bales": 0.4}], ["crop", 0.9, "a08060"])
st("aleppo_pine_forest", "dry", "Aleppo pine forest (Crete's and the Levant's hills, the Turkish shores with the Turkish pine): open stands of pale, twisted pines over a garrigue of rosemary, kermes oak, mastic and esparto; burnt slopes growing back.",
   [360, {"aleppo_pine": 8, "holm_oak": 1, "stone_pine": 0.3, "conifer_snag": 0.2}, 0.1],
   [1200, {"rosemary": 2, "kermes_oak": 2, "mastic": 2, "cistus": 1.5, "broom": 0.6}, 0.2],
   [9000, {"dry_grass": 3, "thyme": 1, "esparto": 1}, 0.2],
   [60, {"limestone_floaters": 2, "log_dry": 1}], ["needles", 0.7, "8a7458"], [0.2, GARRIGUE])
st("badlands", "dry", "Clay and gypsum badlands (the Cappadocian and Anatolian marls, the Iranian plateau's red and green gypsum hills, the Tajik and Afghan foothills' badlands): bare buff and grey clay cut into gullies and flat-topped cabezos, saltbush and thyme on the flats, a few Aleppo pines and junipers.",
   [2, {"aleppo_pine": 1, "phoenician_juniper": 1}, 0.0], [200, {"saltbush": 2, "rosemary": 1, "retama": 1, "wormwood": 1}, 0.04],
   [3000, {"dry_grass": 3, "esparto": 1, "thyme": 1}, 0.08],
   [40, {"sandstone_buff_rock": 3, "sandstone_buff_ledge": 0.6, "limestone_floaters": 0.6}], ["clay", 1.0, "b8a07c"], [0.2, "c0a888"])
st("oromed_scrub", "dry", "The high Mediterranean mountains above the trees (Crete's high ground, the Taurus, Mount Lebanon and the Anti-Lebanon, the Troodos' top): rounded cushions of broom and dwarf juniper, thorny hedgehog shrubs and thyme, fescue tufts, rock and scree.",
   [3, {"scots_pine": 1, "spanish_juniper": 0.5}, 0.0], [1600, {"dwarf_juniper": 3, "broom": 3, "kermes_oak": 0.4}, 0.2],
   [14000, {"steppe_fescue": 3, "dry_grass": 2, "thyme": 1.5, "alpine_meadow": 0.6}, 0.3],
   [200, {"talus": 3, "granite_boulder": 1.5, "limestone_floaters": 2, "snow_patch": 0.4, "road_cairn": 0.01}], ["grit", 0.8, "7a7670"], [0.5, SCREE])
st("oromed_summit", "dry", "Summits of the southern mountains (the Lefka Ori and Psiloritis, the Taurus' and the Aladağlar's tops, Erciyes and Hasan Dağı): bare scree and frost-shattered rock, cushion plants far apart, snow fields into June.",
   E, [60, {"dwarf_juniper": 1}, 0.0], [2000, {"steppe_fescue": 2, "alpine_meadow": 1}, 0.05],
   [300, {"talus": 6, "moraine_rubble": 1, "limestone_floaters": 1, "granite_boulder": 1, "snow_patch": 2, "road_cairn": 0.006}], ["rock", 1.0, "6a6660"], [0.85, SCREE])
st("med_river", "dry", "Rivers and ramblas of the Mediterranean (the Anatolian and Levantine rivers, the Orontes and the Jordan's banks, Crete's and Cyprus' torrents): white poplar, black poplar and willow where the water lasts, oleander flowering pink in the dry gravel beds, tamarisk, giant reed and bramble.",
   [120, {"black_poplar": 3, "river_willow": 2, "tamarisk": 1.5, "ash": 0.6, "robinia": 0.3}, 0.05],
   [900, {"oleander": 4, "tamarisk": 2, "blackberry": 1.5, "creeping_willow": 0.6}, 0.15],
   [12000, {"reeds": 4, "dry_grass": 3, "cattail": 0.4}, 0.3], [30, {"log_river": 1, "limestone_floaters": 2}], ["grit", 0.7, "a09070"], [0.4, "a8a098"])

# ---------------- Anatolia, the Caucasus, the Elburz and the Caspian (Europe's stands) ----------------
st("euxine_forest", "wet", "The rain-soaked forests of the Black Sea's south and east shore (the Turkish Pontic coast, Colchis in Georgia, the Strandzha): oriental beech, hornbeam, sweet chestnut, alder and oak, oriental spruce and Nordmann fir higher up, a thick understorey of rhododendron and cherry laurel (the alpenrose's and the hazel's pictures stand in), ferns and moss.",
   [560, {"beech": 4, "hornbeam": 2, "sweet_chestnut": 1.5, "black_alder": 1, "sessile_oak": 1, "norway_spruce": 0.8, "silver_fir": 0.6}],
   [800, {"alpenrose": 3, "hazel": 2, "blackberry": 1}, 0.2], [10000, {"bracken": 3, "green_tussock": 2}],
   [60, {"log_wet": 3, "basalt_rock": 0.6, "granite_mossy": 0.6}], ["leaves", 1.0, "5a4030"])
st("hazelnut_farm", "wet", "Farms of the Black Sea's south coast and Colchis (Giresun, Ordu, Trabzon, Samegrelo): hazelnut orchards covering every slope (half the world's hazelnuts), tea gardens higher up, maize in the valleys, alder and chestnut along the streams.",
   [10, {"black_alder": 2, "sweet_chestnut": 1, "black_poplar": 0.5}, 0.03], [1600, {"hazel": 8, "blackberry": 0.6}, 0.3],
   [38000, {"corn": 3, "pasture": 2, "green_tussock": 1}, 0.8], [0.3, {"hay_bales": 1}], ["grass", 0.9, "5f7a3c"])
st("hyrcanian_forest", "wet", "The Hyrcanian forest on the Caspian face of the Elburz and the Talysh: chestnut-leaved oak, oriental beech, hornbeam, ironwood and Caucasian alder (the oaks', beech's, hornbeam's and alder's pictures), box and Danae below, mist and moss.",
   [580, {"beech": 3, "sessile_oak": 2, "hornbeam": 2.5, "black_alder": 1, "sycamore": 0.6, "ash": 0.4}],
   [500, {"hazel": 1.5, "blackberry": 1.5, "elder": 0.6}, 0.12], [9000, {"bracken": 2, "green_tussock": 3}],
   [60, {"log_wet": 3, "limestone_floaters": 0.6}], ["leaves", 1.0, "5a4030"])
st("hyrcanian_lowland", "wet", "The open ground of the Caspian plain and the Hyrcanian foothills below the forest (Gilan, Mazandaran, Golestan, Lankaran): grazed grass and rushes round the villages, tea gardens and citrus groves, clumps of alder, ironwood, wingnut and poplar, pomegranate and medlar run wild in the hedges (the hawthorn's and the blackthorn's pictures), blackberry everywhere, reeds in the ditches.",
   [14, {"black_alder": 2, "black_poplar": 1.5, "hornbeam": 1, "sessile_oak": 0.6, "river_willow": 0.6}, 0.03],
   [300, {"blackberry": 3, "hawthorn": 1, "blackthorn": 1, "elder": 0.6, "hazel": 0.4}, 0.06],
   [30000, {"pasture": 4, "green_tussock": 3, "reeds": 0.6, "meadow_flowers": 0.4, "bracken": 0.4}, 0.6],
   [2, {"log_wet": 1, "hay_bales": 0.2}], ["grass", 1.0, MEADOW])
st("caspian_rice_farm", "wet", "The rice country of Gilan and Mazandaran and the Lankaran lowland: flooded paddies by the thousand on the Caspian plain, tea and citrus on the first slopes, alder and poplar rows, reed marsh at the lagoons' edges.",
   [12, {"black_alder": 2, "black_poplar": 2, "river_willow": 1}, 0.03], [30, {"blackberry": 1, "elder": 0.4}, 0.03],
   [46000, {"rice_paddy": 7, "corn": 0.6, "pasture": 0.6}, 0.9], E, ["mud", 0.8, "4a4434"])
st("anatolian_steppe", "dry", "The Anatolian and Iranian plateau steppe (the Konya and Ankara plains' unploughed ground, the Elburz's and Zagros' dry foothills, Armenia's semi-desert): a grey-green sward of fescue, feather grass and wormwood, thyme and thorny cushions, bare earth between, grazed hard by sheep.",
   [1, {"black_poplar": 1}, 0.0], [300, {"wormwood": 3, "dwarf_juniper": 0.4, "almond": 0.2}, 0.05],
   [22000, {"steppe_fescue": 4, "feather_grass": 2, "wormwood": 2, "dry_grass": 2, "thyme": 0.6}, 0.35],
   [30, {"limestone_floaters": 1.5, "basalt_rock": 0.6, "sandstone_buff_rock": 0.6}], ["grit", 0.6, "a08a68"], [0.2, "9a8a70"])
st("anatolian_farm", "dry", "Farms of the Anatolian plateau, Armenia's and Azerbaijan's valleys and the Iranian highlands: wheat and barley to the horizon, sugar beet and sunflower on the irrigated land, Lombardy poplar rows round the villages and along the canals, apricot and almond trees round the villages.",
   [6, {"lombardy_poplar": 3, "black_poplar": 1, "almond": 1, "russian_olive": 0.6, "river_willow": 0.4}, 0.02], [10, {"wormwood": 1, "dog_rose": 0.4}, 0.01],
   [44000, {"wheat": 6, "sugar_beet": 0.6, "sunflower": 0.6, "corn": 0.3, "dry_grass": 0.4}, 0.88],
   [0.4, {"hay_bales": 1}], ["crop", 0.9, "8a7458"])
st("anatolian_oak_woodland", "dry", "The open oak and juniper woodland of the Anatolian and Zagros mountains' flanks (the Lebanon, Brant's and Valonia oaks, with Greek and Syrian juniper and wild pistachio, almond and pear): low, wide-spaced, often lopped oaks over dry grass and thorny scrub.",
   [140, {"sessile_oak": 4, "holm_oak": 2, "spanish_juniper": 1.5, "almond": 0.6, "wild_apple": 0.3}, 0.1], [500, {"hawthorn": 1, "dog_rose": 1, "kermes_oak": 1, "dwarf_juniper": 0.6}, 0.1],
   [16000, {"dry_grass": 3, "steppe_fescue": 2, "thyme": 0.6}, 0.3], [60, {"limestone_floaters": 2, "log_dry": 0.6}], ["grit", 0.6, "9a7a5a"], [0.25, "a8907a"])
st("east_anatolian_meadow", "some", "The high pastures of eastern Anatolia, Armenia and the Lesser Caucasus (Erzurum, Kars, Ardahan, the Elburz's alpine belt): wide green and flower-rich grassland on volcanic ground, cut for hay, grazed by the nomads' flocks in summer, basalt boulders.",
   E, [80, {"dwarf_juniper": 1, "dog_rose": 0.6}, 0.03], [30000, {"alpine_meadow": 3, "pasture": 3, "meadow_flowers": 1.5, "steppe_fescue": 1}, 0.55],
   [60, {"basalt_rock": 2, "basalt_heap": 0.6, "talus": 1}], ["grass", 0.8, "6a7a44"], [0.25, BASALT])
st("caucasus_steppe_farm", "dry", "Farms of Georgia's and Azerbaijan's lowlands and the Kura-Araz valley (Kakheti, the Shirvan and Mil steppes): wheat, cotton and maize under irrigation, pomegranates, poplar rows, the wormwood steppe between.",
   [8, {"lombardy_poplar": 2, "black_poplar": 1, "russian_olive": 1, "almond": 0.5}, 0.02], [15, {"tamarisk": 0.6, "wormwood": 1}, 0.01],
   [44000, {"wheat": 4, "corn": 2, "pasture": 0.6, "dry_grass": 1.5}, 0.88], [0.4, {"hay_bales": 1}], ["crop", 0.9, "7a6848"])
st("turkish_pine_forest", "dry", "The Turkish (Calabrian) pine forests of the Aegean and Mediterranean coasts of Turkey, Cyprus and the eastern islands (the Aleppo pine's pictures): open stands of tall, pale pines with a maquis of kermes oak, mastic, myrtle and strawberry tree beneath.",
   [380, {"aleppo_pine": 8, "stone_pine": 0.4, "holm_oak": 0.4, "conifer_snag": 0.2}, 0.1], [1400, {"kermes_oak": 3, "mastic": 2, "strawberry_tree": 1, "cistus": 1}, 0.2],
   [8000, {"dry_grass": 3, "thyme": 1}, 0.2], [60, {"limestone_floaters": 2, "log_dry": 1}], ["needles", 0.7, "8a7458"], [0.2, KARST])
st("taurus_conifer_forest", "dry", "The Taurus and the Anatolian mountains' conifer belt (Cilician fir, Lebanon cedar and black pine, 1000-2000 m, with tree junipers above; the silver fir's, the Scots pine's and the Spanish juniper's pictures): open stands on white limestone.",
   [300, {"silver_fir": 3, "scots_pine": 3, "spanish_juniper": 2, "holm_oak": 0.4}, 0.1], [400, {"dwarf_juniper": 2, "kermes_oak": 1}, 0.08],
   [9000, {"dry_grass": 3, "steppe_fescue": 1, "thyme": 0.6}, 0.2], [140, {"limestone_floaters": 3, "limestone_karren": 1, "log_conifer": 0.6}], ["grit", 0.7, "a09080"], [0.35, KARST])
st("juniper_mountain_steppe", "dry", "The juniper woodland and mountain steppe of the Kopet Dag, the eastern Elburz and the Iranian ranges: Turkestan and Greek junipers standing far apart (the Spanish juniper's pictures), almond and wild pistachio, wormwood and grass, bare rock.",
   [30, {"spanish_juniper": 6, "almond": 1}, 0.05], [300, {"wormwood": 3, "dog_rose": 0.4, "dwarf_juniper": 0.5}, 0.05],
   [12000, {"steppe_fescue": 3, "dry_grass": 3, "wormwood": 1}, 0.25], [100, {"limestone_floaters": 3, "talus": 1}], ["grit", 0.8, "a08a70"], [0.4, "9a8a76"])
st("syrian_steppe_farm", "dry", "Rain-fed farming of the Jazira, northern Syria, Iraq's north and the Turkish Harran: wheat and barley to the horizon, cotton and maize where the Euphrates' canals reach, olive groves round Aleppo, Afrin and Gaziantep, pistachio, tells and mud villages.",
   [6, {"olive": 3, "black_poplar": 1, "lombardy_poplar": 0.6, "almond": 0.4}, 0.02], [10, {"wormwood": 1, "saltbush": 0.4}, 0.01],
   [44000, {"wheat": 7, "corn": 0.8, "dry_grass": 0.5}, 0.85], E, ["crop", 0.9, "9a8060"])
st("syrian_steppe", "dry", "The Syrian and Mesopotamian steppe (the Badia, the Jazira's grazing land): wormwood and saltwort over pale earth, annual grasses green for a month in spring, sheep and goat flocks, basalt in the Hauran and the Karacadağ.",
   E, [300, {"wormwood": 3, "saltbush": 2, "tamarisk": 0.2}, 0.05], [6000, {"dry_grass": 4, "steppe_fescue": 1}, 0.1],
   [16, {"basalt_rock": 1, "limestone_floaters": 1, "sandstone_buff_rock": 0.5}], ["grit", 0.7, "b09a78"], [0.2, "a09078"])
st("caucasus_forest", "wet", "Forests of the Caucasus' northern and southern slopes: oriental beech, hornbeam and Caucasian oak lower down, Nordmann fir and oriental spruce (the silver fir's and the spruce's pictures) above about 1200 m, maple and ash in the gorges, cherry laurel and rhododendron below.",
   [540, {"beech": 4, "silver_fir": 2.5, "norway_spruce": 1.5, "hornbeam": 1, "sessile_oak": 0.6, "sycamore": 0.6, "conifer_snag": 0.2}],
   [400, {"hazel": 2, "alpenrose": 1, "elder": 0.4}, 0.1], [8000, {"green_tussock": 2, "bracken": 1, "meadow_flowers": 0.4}, 0.1],
   [80, {"log_wet": 2, "log_conifer": 1, "granite_mossy": 1, "limestone_floaters": 0.6}], ["leaves", 1.0, "5a4030"])
st("caucasus_birch_treeline", "some", "The Caucasus' treeline at about 2000-2500 m: crooked Caucasian birch and Litvinov birch (the mountain birch), Sosnowsky's pine on the dry side, rowan, the Caucasian rhododendron's dense thickets, tall-herb meadows.",
   [200, {"mountain_birch": 6, "scots_pine": 1.5, "rowan": 0.5}, 0.08], [1600, {"alpenrose": 4, "dwarf_juniper": 1.5}, 0.3],
   [24000, {"alpine_meadow": 3, "green_tussock": 3, "meadow_flowers": 1.5}, 0.5],
   [120, {"talus": 2, "granite_boulder": 2, "basalt_rock": 1}], ["grass", 0.8, "6a7a44"], [0.3, SCREE])
st("alpine_grassland", "dry", "The alpine meadow above the krummholz (2500-3000 m in the Caucasus, 2800-3300 m on the Elburz and in eastern Anatolia): short sedge and fescue turf starred with gentians, edelweiss, alpine asters and pasque flowers, dwarf willow in the snow hollows, scree and moraine, cairns on the ridges.",
   E, [120, {"dwarf_juniper": 2, "alpenrose": 1, "arctic_willow": 0.6}, 0.05],
   [24000, {"alpine_meadow": 6, "green_tussock": 2, "meadow_flowers": 0.6, "tundra_heath": 0.6}, 0.45],
   [220, {"talus": 4, "moraine_rubble": 2, "granite_boulder": 1.5, "limestone_floaters": 1.5, "snow_patch": 1, "road_cairn": 0.02}], ["grass", 0.7, "6a7044"], [0.5, SCREE])
st("alpine_rock", "dry", "The high rock of the Caucasus, eastern Anatolia and the Elburz: scree slopes, rock walls and moraine, cushion plants and lichen in the cracks, snow fields lying all summer.",
   E, E, [2500, {"alpine_meadow": 2, "green_tussock": 1, "tundra_heath": 0.5}, 0.05],
   [320, {"talus": 6, "moraine_rubble": 3, "granite_boulder": 1.5, "limestone_floaters": 1, "snow_patch": 3, "road_cairn": 0.006}], ["rock", 1.0, "5e5a56"], [0.85, SCREE])
st("ice_cap", "dry", "The ice caps and glaciers (the Caucasus' glaciers on Elbrus and Kazbek, the Karakoram's Baltoro, Siachen and Hispar, the Pamir's Fedchenko, the Tian Shan's Inylchek, the Himalaya's and the Hindu Kush's ice): snow and ice, a few dirty snow banks, moraine where the ice ends.",
   E, E, E,
   [30, {"snow_patch": 5, "moraine_rubble": 1.5, "talus": 0.6}], ["snow", 1.0, "c8d6e6"], [0.05, "55524e"])

# ---------------- the Sahara, the Nile, the Red Sea's African shore and Sinai (Africa's stands) ----------------
st("sahara_reg", "dry", "Reg and hamada, the Sahara's gravel and stone plains: dead flat ground of dark, sun-varnished pebbles and flat stones, pale chert and quartz between, hour after hour with no plant taller than a tuft; a tussock of desert panicum or a cushion of Cornulaca in a shallow hollow now and then, a lone wadi acacia a landmark for a day, cairns and oil-drum markers along the piste.",
   [20, {"umbrella_thorn": 1}, 0.0005],
   E,
   [50, {"desert_panicum": 1, "cornulaca": 1}, 0.0],
   [6, {"varnished_boulders": 3, "quartz_blow": 0.6, "sandstone_buff_rock": 1, "road_marker": 1}], ["grit", 0.9, "4e3e30"], [0.6, REG])
st("libyan_reg", "dry", "The hyperarid heart of the eastern Sahara (the Libyan Desert, the Selima sand sheet, the Gilf Kebir plain, the Nubian desert's west): gravel and sand sheet flat to the horizon, where years pass between rains and nothing grows at all but in the odd hollow a dead tuft; the piste is marked by cairns and drums.",
   E, E,
   [12, {"desert_panicum": 1, "cornulaca": 1}, 0.0],
   [4, {"varnished_boulders": 3, "quartz_blow": 1, "sandstone_buff_rock": 0.6, "road_marker": 1}], ["grit", 0.9, "6a5240"], [0.5, "6e5642"])
st("north_saharan_reg", "dry", "The northern Sahara's hamadas and regs (Egypt's Western Desert north of the oases, the Libyan plateau behind the coast): pale limestone and chert pavements and gravel, a scatter of low grey chenopod bushes (Anabasis, Haloxylon: shown by Cornulaca) and tufts of desert panicum and drinn in every shallow fold, a wadi acacia in the bigger ones.",
   [20, {"umbrella_thorn": 1}, 0.001],
   E,
   [300, {"cornulaca": 3, "desert_panicum": 2, "dry_grass": 1}, 0.0],
   [8, {"limestone_pavement": 1.5, "varnished_boulders": 2, "quartz_blow": 0.5, "sandstone_buff_rock": 1, "road_marker": 1}], ["grit", 0.9, "8a7058"], [0.55, "7a6450"])
st("sahara_erg", "dry", "An erg, a sand sea of the Sahara (the Great Sand Sea, the Abu Muharik dunes, the Selima's dune belts): dune after dune of clean orange and gold sand, and nothing on it; a tuft of drinn (Stipagrostis pungens, shown by the dune grass) or a Cornulaca cushion at a dune's foot, the odd drum marking the piste round it.",
   E, E,
   [50, {"dune_grass": 2, "cornulaca": 1}, 0.0],
   [0.05, {"road_marker": 1}], ["sand", 1.0, ERG])
st("sahara_sand_sheet", "dry", "Sand sheets and low dunes of the Sahara's edge (the Great Sand Sea's skirts, the Nubian and Bayuda sands, northern Kordofan): rippled sand with tufts of drinn and desert panicum and grey Cornulaca hummocks spaced far apart, more of them after a wet year.",
   [20, {"umbrella_thorn": 2, "balanites": 1}, 0.002],
   [20, {"cornulaca": 1}, 0.0],
   [500, {"dune_grass": 2, "desert_panicum": 2, "cornulaca": 1.5}, 0.0],
   [0.2, {"road_marker": 1}], ["sand", 1.0, "d0a070"])
st("hyperarid_wadi", "dry", "A wadi of the hyperarid Sahara: a shallow sandy bed winding between gravel banks, dry for years at a time; a few wadi acacias (Vachellia tortilis raddiana) and athel tamarisks strung along it far apart, many of them dead, tussocks of desert panicum in the bed.",
   [40, {"umbrella_thorn": 3, "tamarisk": 1, "dead_tree": 0.4}, 0.008],
   [40, {"cornulaca": 1}, 0.01],
   [500, {"desert_panicum": 3, "dry_grass": 1}, 0.0],
   [4, {"log_arid": 1, "varnished_boulders": 2}], ["sand", 0.8, "c49a6a"], [0.3, REG])
st("sahara_wadi", "dry", "A wadi of the northern and southern Sahara and its mountains: the only place the desert has trees, a single line of flat-topped wadi acacias and desert dates down the sandy bed, athel tamarisks where the water is salty, doum palms in the south (Upper Egypt and Nubia), Panicum tussocks and Cornulaca in the sand, flood debris caught round the trunks.",
   [80, {"doum_palm": 0.6, "umbrella_thorn": 4, "tamarisk": 2, "balanites": 1, "dead_tree": 0.3}, 0.02],
   [120, {"cornulaca": 1.5, "boscia_shrub": 1}, 0.03],
   [5000, {"desert_panicum": 4, "dry_grass": 1.5, "cornulaca": 0.5}, 0.0],
   [8, {"log_arid": 2, "varnished_boulders": 2, "sandstone_buff_rock": 0.6}], ["sand", 0.8, "c09468"], [0.3, REG])
st("guelta_wadi", "some", "A mountain wadi of the Saharan massifs with water near the surface (the Gilf Kebir's and Jebel Uweinat's wadis): wadi acacias, desert dates and tamarisks in a ribbon, doum palms and a few feral date palms at the pools, reeds and bulrush at the water, Panicum on the sand banks.",
   [200, {"doum_palm": 1.5, "date_palm": 0.6, "umbrella_thorn": 3, "tamarisk": 2, "balanites": 1}, 0.04],
   [200, {"boscia_shrub": 1, "cornulaca": 1}, 0.04],
   [6000, {"desert_panicum": 3, "reeds": 1.5, "cattail": 0.6, "dry_grass": 1}, 0.05],
   [30, {"sandstone_rock": 2, "granite_boulder": 1, "log_arid": 1.5, "basalt_rock": 0.6}], ["sand", 0.7, "b89468"], [0.35, "6e5644"])
st("sahara_oasis", "dry", "An oasis palm grove of the Sahara and its edges (Siwa, Bahariya, Farafra, the Kharga and Dakhla, Kufra): a dense wood of tall date palms over little walled plots of alfalfa, barley and vegetables, athel tamarisk windbreaks against the sand, reeds in the drains; the desert begins at the last wall.",
   [450, {"date_palm": 10, "tamarisk": 0.6}],
   [200, {"date_palm": 1, "tamarisk": 0.5}, 0.05],
   [24000, {"hay_meadow": 3, "wheat": 2, "reeds": 1, "green_tussock": 1}, 0.3],
   [2, {"log_arid": 1}], ["sand", 0.6, "b08a5a"])
st("desert_oasis_farm", "dry", "Irrigated farmland in the desert: oasis gardens and the new centre-pivot fields of the New Valley, East Uweinat and Toshka, wheat and barley and alfalfa under date palms and tamarisk windbreaks, sand blowing in at the edges.",
   [60, {"date_palm": 6, "tamarisk": 0.6}, 0.12],
   [40, {"tamarisk": 1}, 0.03],
   [36000, {"wheat": 3, "hay_meadow": 3, "green_tussock": 0.3}, 0.5],
   [1, {"road_marker": 1}], ["crop", 0.8, "b09060"])
st("sahara_salt", "dry", "A chott, sebkha or salt plain (the Qattara and Siwa depressions, the Danakil's salt plain and Lake Assal): a white or grey salt crust over mud, dead flat, crossed on a causeway; round its edges samphire, salt bushes (Atriplex halimus, shown by the saltbush) and tamarisks on hummocks of blown sand.",
   [8, {"tamarisk": 1}, 0.0],
   [150, {"saltbush": 2, "tamarisk": 0.4}, 0.02],
   [1500, {"samphire": 3, "dry_grass": 0.5}, 0.02],
   [1, {"road_marker": 1}], ["salt", 0.9, "e6ddcc"])
st("saharan_sandstone_massif", "dry", "The sandstone plateaus and canyons of the Saharan massifs (the Gilf Kebir, the Abu Ras plateau, the Nubian sandstone scarps): pink, ochre and black-varnished sandstone in towers, arches and ledges, sand banked against the cliffs, the plateau tops bare stone; an acacia in a crack.",
   [10, {"umbrella_thorn": 2, "balanites": 0.5}, 0.002],
   [10, {"cornulaca": 1}, 0.0],
   [100, {"desert_panicum": 1, "dry_grass": 1}, 0.0],
   [90, {"sandstone_red_rock": 3, "sandstone_buff_rock": 2, "sandstone_red_ledge": 1.5, "sandstone_buff_ledge": 1, "varnished_boulders": 2, "talus": 1}], ["rock", 0.8, "7a4a34"], [0.55, "6a4636"])
st("saharan_crystalline_massif", "dry", "The granite and volcanic massifs of the central Sahara (the Jebel Uweinat, Jebel Kissu, the Bayuda's volcanoes, the Nubian desert's granite hills): dark basalt plateaus and organ-pipe plugs, pink and grey granite domes and boulder heaps, black gravel, and the black sandstone of the tassilis that ring them; no plant on the open ground.",
   [10, {"umbrella_thorn": 2}, 0.001],
   [10, {"cornulaca": 1}, 0.0],
   [80, {"desert_panicum": 1, "dry_grass": 1}, 0.0],
   [100, {"basalt_rock": 2.5, "basalt_heap": 1, "granite_red_boulder": 1.5, "granite_boulder": 1.5, "granite_red_tor": 0.6, "sandstone_rock": 1, "sandstone_red_ledge": 0.6, "varnished_boulders": 2, "talus": 1.5}], ["grit", 0.9, "3e3430"], [0.6, "4a3e36"])
st("saharan_high_massif", "dry", "The tops of the Saharan massifs above about 1800 m (the Jebel Uweinat's top): frost-shattered basalt and phonolite, cinder cones and lava, a few grey cushions and tufts and the relict Saharan olive (Olea laperrinei, the olive) and Saharan cypress (no picture) in the gullies; snow some winters.",
   [6, {"olive": 1, "umbrella_thorn": 0.6}, 0.0],
   [40, {"cornulaca": 2}, 0.0],
   [250, {"dry_grass": 2, "desert_panicum": 1}, 0.0],
   [140, {"basalt_rock": 3, "lava_aa": 1.5, "basalt_heap": 1.5, "talus": 2, "varnished_boulders": 1}], ["clinker", 0.6, "3a3230"], [0.65, "3e3632"])
st("sinai_massif", "dry", "The granite mountains of southern Sinai (Gebel Musa, Gebel Katherina, Umm Shomer, above about 1000 m) and of Edom's edge: red and grey granite domes, dykes and boulder fields, white wormwood and Anabasis cushions (shown by the Karoo bush and Cornulaca) between the stones, a hawthorn or a wild fig in a gully, the Bedouin's walled gardens of olive, almond and apricot in the wadis, snow some winters.",
   [10, {"olive": 2, "umbrella_thorn": 0.5}, 0.003],
   [200, {"karoo_bush": 2, "cornulaca": 1.5}, 0.02],
   [1500, {"dry_grass": 1, "desert_panicum": 1}, 0.0],
   [120, {"granite_red_boulder": 3, "granite_red_tor": 1, "granite_boulder": 1.5, "talus": 2, "varnished_boulders": 1}], ["grit", 0.8, "6a4a3c"], [0.55, "7a5444"])
st("nile_farm", "some", "The farmland of the Nile valley and delta: tiny fields of wheat, berseem clover (shown by the hay meadow), cotton and maize, rice in the northern delta, sugar cane in Upper Egypt, date palm groves and sycamore figs (the dry tropical tree) along the canals, eucalyptus and casuarina windbreaks, olive groves on the desert's edge of the delta and in North Sinai; mud-brick villages; the desert begins at the last canal.",
   [60, {"date_palm": 4, "tropical_dry_tree": 1, "eucalyptus": 1, "olive": 0.4}, 0.08],
   [60, {"tamarisk": 1}, 0.02],
   [44000, {"wheat": 3, "hay_meadow": 2.5, "rice_paddy": 1.2, "cotton": 1, "sugar_cane": 1, "corn": 1.5}, 0.7],
   [1, {"log_dry": 0.3}], ["crop", 1.0, "5a4a38"])
st("nile_bank", "wet", "The bank of the Nile in Egypt and Nubia: a strip of date palms and doum palms (south of about 27 N), sycamore figs and acacias, giant reed and Phragmites at the water (the papyrus of the pharaohs is long gone from Egypt), feluccas; then sand.",
   [200, {"doum_palm": 1, "date_palm": 4, "tropical_dry_tree": 1, "umbrella_thorn": 0.6}, 0.06],
   [200, {"tamarisk": 1}, 0.04],
   [24000, {"reeds": 3, "green_tussock": 2, "cattail": 0.4}, 0.3],
   [2, {"log_river": 1}], ["mud", 0.7, "4a3e30"])
st("mediterranean_coast", "dry", "The Mediterranean coast of Egypt (Mersa Matruh, El Alamein, the Arish dunes): sand beaches and dunes held by marram and dune grass, tamarisk and retama, Aleppo pine planted on the dunes and the dune juniper (Juniperus turbinata, the African juniper), limestone headlands with maquis and wild olive, salt marsh with samphire at the lagoons.",
   [40, {"aleppo_pine": 2, "tamarisk": 1.5, "african_juniper": 0.5, "olive": 0.4, "date_palm": 0.4}, 0.01],
   [300, {"boscia_shrub": 1, "saltbush": 1, "karoo_bush": 1}, 0.04],
   [8000, {"dune_grass": 3, "dry_grass": 1, "samphire": 0.6}, 0.08],
   [6, {"limestone_karren": 1, "driftwood": 1}], ["sand", 1.0, "e0d2b0"])

# ---------------- the Sahel, the Sudan and Ethiopia's north (Africa's stands) ----------------
st("sahel_north", "dry", "The northern Sahel, the Sahara's edge (northern Kordofan and Darfur, the Butana's north, the Bayuda's edge): red-brown and pale sand under a thin cram-cram sward, straw-gold most of the year, with wadi acacias, desert dates and gum arabic trees spaced 50 m and more apart, Boscia bushes, Panicum tussocks on the dunes.",
   [200, {"balanites": 4, "umbrella_thorn": 4, "gum_arabic": 2}, 0.004],
   [300, {"boscia_shrub": 5, "gum_arabic": 1}, 0.03],
   [16000, {"sahel_grass": 6, "desert_panicum": 2, "dry_grass": 1}, 0.05],
   [3, {"termite_small": 0.6, "log_arid": 1, "road_marker": 0.5}], ["sand", 0.8, "c49060"])
st("sahel_south", "dry", "The Sahel proper (Darfur and Kordofan, the Butana, the Gezira's edges, the Eritrean western lowlands): open thorn savanna on red sand, about a dozen small trees to the hectare (desert dates, gum arabic, wadi acacias, a Faidherbia standing green in the dry season, a baobab now and then near a village), scruffy evergreen Boscia bushes the commonest woody plant, Commiphora; a knee-high green carpet in the rains, straw and bare red ground the rest of the year.",
   [320, {"balanites": 3, "gum_arabic": 3, "umbrella_thorn": 2.5, "faidherbia": 0.5, "baobab": 0.25}, 0.035],
   [500, {"boscia_shrub": 5, "commiphora": 1, "gum_arabic": 1}, 0.04],
   [24000, {"sahel_grass": 7, "dry_grass": 2, "desert_panicum": 0.6}, 0.05],
   [4, {"termite_small": 1, "log_arid": 1, "granary": 0.1}], ["sand", 0.7, "b8784a"])
st("sahel_dunes", "dry", "The old fixed dunes of the Sahel (the qoz of Kordofan and Darfur): rolling pale sand under cram-cram and drinn, scattered gum arabic and desert dates, Boscia and Leptadenia bushes, the dune crests blowing.",
   [150, {"gum_arabic": 3, "balanites": 3, "umbrella_thorn": 1}, 0.015],
   [250, {"boscia_shrub": 4, "cornulaca": 1}, 0.03],
   [14000, {"sahel_grass": 5, "dune_grass": 1.5, "desert_panicum": 2}, 0.05],
   [1, {"log_arid": 1, "road_marker": 0.3}], ["sand", 1.0, "d0a070"])
st("sahel_farm", "dry", "Farms of the Sahel: fields of pearl millet (and sorghum on the heavier soils) taller than a man in the rains, stubble and bare sand the rest of the year, cowpea and groundnut between (no pictures); the desert dates, gum arabic trees, baobabs and Faidherbias of the old bush left standing in the fields; mud granaries under straw hats at every village.",
   [200, {"faidherbia": 2.5, "balanites": 2, "gum_arabic": 1.5, "baobab": 0.6}, 0.03],
   [200, {"boscia_shrub": 3, "gum_arabic": 1}, 0.03],
   [40000, {"pearl_millet": 6, "sorghum": 2, "sahel_grass": 1}, 0.6],
   [2, {"granary": 1, "termite_small": 1, "log_arid": 0.5}], ["crop", 0.8, "b8845a"])
st("sahel_river", "some", "A river course, pond (mare) or flood flat of the Sahel: Acacia nilotica and Acacia seyal (shown by the gum arabic and umbrella thorn), doum palms, desert dates, Faidherbia and a big tamarind or two, reed and cattail (Typha) in the water, rice and sorghum on the falling flood.",
   [260, {"doum_palm": 2.5, "gum_arabic": 2, "umbrella_thorn": 1.5, "faidherbia": 1.5, "balanites": 1, "tropical_dry_tree": 0.6}, 0.08],
   [300, {"boscia_shrub": 2, "gum_arabic": 1}, 0.05],
   [20000, {"sahel_grass": 3, "reeds": 1.5, "cattail": 1, "green_tussock": 1.5}, 0.2],
   [4, {"log_arid": 1.5, "termite_small": 0.5}], ["mud", 0.6, "6a5040"])
st("sahel_rock", "dry", "The rocky hills and escarpments of the Sahel (the Nuba mountains' granite, the Meidob and Jebel Marra's outliers, the Red Sea hills' western foot): red sandstone towers and ledges, black laterite caps, granite domes, with Commiphora, gum arabic and candelabra-less thorn scrub in the cracks.",
   [40, {"gum_arabic": 2, "balanites": 1, "baobab": 0.4}, 0.01],
   [200, {"commiphora": 2, "boscia_shrub": 2}, 0.03],
   [4000, {"sahel_grass": 3, "dry_grass": 2}, 0.05],
   [120, {"sandstone_red_rock": 3, "sandstone_red_ledge": 1.5, "laterite_block": 2, "granite_boulder": 1, "talus": 1}], ["rock", 0.8, "7a4430"], [0.5, "6a4434"])
st("sudan_parkland", "some", "The farmed parkland of the Sudan savanna: shea trees and néré kept standing over fallows and old fields, about thirty to fifty to the hectare, with Faidherbia, baobabs and tamarinds (the dry tropical tree) round the villages, Andropogon and cram-cram grass and stubble between; termite mounds, laterite gravel and mud granaries.",
   [300, {"shea": 5, "nere": 2, "faidherbia": 1.2, "baobab": 0.5, "balanites": 0.6, "tropical_dry_tree": 1}, 0.06],
   [300, {"boscia_shrub": 1.5, "tropical_dry_tree": 1, "gum_arabic": 0.5}, 0.04],
   [30000, {"gamba_grass": 2, "sahel_grass": 2, "dry_grass": 2, "sorghum": 0.4}, 0.2],
   [5, {"termite_cathedral": 1, "termite_small": 1, "laterite_block": 0.6, "log_savanna": 0.4, "granary": 0.2}], ["grass", 0.7, "a8784a"])
st("east_sudan_woodland", "some", "The East Sudanian savanna (the Central African Republic's north, southern Chad, South Sudan, the lowlands of western Ethiopia and northern Uganda): Combretum, Terminalia and Anogeissus woodland (the dry tropical tree and the Guinea woodland tree) with Acacia seyal and A. polyacantha (the gum arabic tree), Borassus palms in the low ground (shown by the doum palm), shea in the south, tall grass burnt every year, red-earth termite cathedrals.",
   [340, {"tropical_dry_tree": 3, "guinea_woodland": 2, "gum_arabic": 1.5, "shea": 1, "balanites": 0.6, "doum_palm": 0.4, "baobab": 0.1, "kigelia": 0.1}],
   [700, {"tropical_dry_tree": 2, "gum_arabic": 1, "boscia_shrub": 0.6}, 0.05],
   [24000, {"gamba_grass": 3, "dry_grass": 2, "elephant_grass": 0.4, "green_tussock": 1}],
   [8, {"termite_cathedral_red": 1.5, "termite_small": 1, "log_savanna": 1.2, "laterite_block": 0.4}], ["grass", 0.8, "9a7448"])
st("east_sudan_farm", "some", "Farms of the East Sudanian belt (southern Chad, the Nuba Mountains, South Sudan's Equatoria, western Ethiopia, northern Uganda): sorghum before all else, groundnuts, sesame and maize, cassava further south, cotton in places; the shea, gum and Borassus trees of the bush left in the fields; round thatched huts and granaries.",
   [150, {"shea": 2, "gum_arabic": 2, "doum_palm": 1, "balanites": 1, "tropical_dry_tree": 1}, 0.05],
   [100, {"tropical_dry_tree": 1, "boscia_shrub": 0.6}, 0.03],
   [42000, {"sorghum": 6, "corn": 1.5, "cassava": 1, "cotton": 0.6, "pearl_millet": 0.6, "sahel_grass": 0.6}, 0.6],
   [2, {"granary": 1, "termite_cathedral_red": 0.4}], ["crop", 0.8, "9a6e48"])
st("savanna_gallery", "some", "A gallery forest of the West African and Sudanian savannas: a ribbon of tall evergreen trees down every stream (African mahogany, Cola, Diospyros and figs, shown by the rain forest canopy and the dry tropical tree), kapok, sausage trees and Borassus palms (shown by the doum palm), oil palms in the south, elephant grass and reeds at the water.",
   [360, {"rainforest_canopy": 2.5, "tropical_dry_tree": 3, "kigelia": 0.6, "doum_palm": 0.6, "ceiba": 0.2, "oil_palm": 0.4}, 0.15],
   [500, {"tropical_dry_tree": 1.5, "bamboo": 0.3}, 0.1],
   [16000, {"elephant_grass": 2, "gamba_grass": 1.5, "reeds": 1, "green_tussock": 1}, 0.2],
   [16, {"log_river": 2, "log_savanna": 1, "termite_cathedral": 0.3}], ["mud", 0.5, "5a4a38"])
st("sudd_grassland", "wet", "The Sudd and the flooded grasslands of the White Nile, the Sobat and the Bahr el Ghazal: seasonally flooded plains of tall wild rice, Echinochloa and Vossia grass (shown by green tussock and reeds), papyrus and Typha in the permanent swamp, Borassus and doum palms and Acacia seyal on the ridges, cattle camps.",
   [40, {"doum_palm": 3, "gum_arabic": 2, "balanites": 1, "tropical_dry_tree": 1}, 0.02],
   [200, {"gum_arabic": 1, "tropical_dry_tree": 1}, 0.03],
   [36000, {"green_tussock": 4, "reeds": 2, "elephant_grass": 1, "cattail": 0.6}, 0.6],
   [3, {"termite_cathedral_red": 0.5, "log_river": 0.5}], ["mud", 0.8, "4a4034"])
st("ethiopian_highland_grassland", "some", "Grazing land, fallow and degraded hills of the Ethiopian highlands: short tussock grass with Acacia abyssinica, wild olive and candelabra euphorbia, prickly pear and aloe in the dry north, blue gum woodlots, basalt boulders and terraced fields' ruins.",
   [60, {"umbrella_thorn": 2, "eucalyptus": 2, "african_juniper": 0.6, "candelabra_euphorbia": 0.8, "olive": 0.5, "tropical_dry_tree": 0.3}, 0.03],
   [300, {"tropical_dry_tree": 2, "olive": 0.3, "prickly_pear": 0.15, "agave": 0.1}, 0.05],
   [30000, {"green_tussock": 3, "red_oat_grass": 2, "pasture": 2, "dry_grass": 1}, 0.4],
   [20, {"basalt_rock": 3, "basalt_heap": 1, "sandstone_rock": 0.5}], ["grass", 0.8, "5a4a34"], [0.3, BASALT])
st("ethiopian_juniper_forest", "some", "Dry Afromontane forest of the Ethiopian highlands (church forests, Wondo Genet, Menagesha, the Simien's lower slopes and the Bale's northern face, about 1800-3000 m): tall East African pencil cedar (Juniperus procera) and Podocarpus (both shown by the African juniper), African wild olive (Olea europaea cuspidata, the olive), Hagenia and Croton (the dry tropical tree), Acacia abyssinica at the edges, beard lichen.",
   [380, {"african_juniper": 5, "olive": 1.5, "tropical_dry_tree": 1, "umbrella_thorn": 0.6}],
   [500, {"tropical_dry_tree": 1, "tree_heath": 0.3}, 0.1],
   [10000, {"green_tussock": 3, "dry_grass": 1}],
   [24, {"basalt_rock": 2, "log_dry": 2}], ["needles", 0.9, "4a3a28"], [0.15, BASALT])
st("ethiopian_highland_farm", "some", "The farmed Ethiopian highlands (about 1800-3000 m: Tigray, Eritrea's plateau, Wollo's and Gondar's north): fields to every horizon of teff, barley, wheat and chickpeas (the grains shown by the wheat), maize and sorghum lower down, blue gum woodlots round every village and church, juniper and wild olive in the church forests, flat-topped Acacia abyssinica (shown by the umbrella thorn) left in the fields, candelabra euphorbia hedges, prickly pear in the north; round thatched tukuls, basalt everywhere.",
   [60, {"eucalyptus": 4, "umbrella_thorn": 1.5, "african_juniper": 0.8, "candelabra_euphorbia": 0.5}, 0.04],
   [200, {"tropical_dry_tree": 1, "prickly_pear": 0.2, "agave": 0.2, "candelabra_euphorbia": 0.3}, 0.05],
   [40000, {"wheat": 6, "corn": 1.5, "sorghum": 1, "pasture": 1}, 0.6],
   [6, {"basalt_rock": 2, "granary": 0.6, "basalt_heap": 0.6}], ["crop", 0.8, "5a3a2a"], [0.15, BASALT])
st("ethiopian_heath", "some", "The Erica belt of the Ethiopian highlands (about 3200-3800 m: the Simien, Bale, Guna, Choke and Abune Yosef): tree heaths (Erica arborea and E. trimera) in a moss-hung forest up to 8 m, shrinking to head-high scrub above, Hypericum, tussock grass and everlastings between, barley fields cut into it.",
   [300, {"tree_heath": 8, "african_juniper": 0.5}],
   [900, {"tree_heath": 4}, 0.2],
   [20000, {"green_tussock": 4, "dry_grass": 1}, 0.2],
   [40, {"basalt_rock": 2, "basalt_heap": 1, "talus": 0.6}], ["moss", 0.7, "5a5a3a"], [0.2, BASALT])
st("ethiopian_high_pasture", "some", "The grazing land of the Ethiopian plateaus above about 3000 m (the Simien's and Guna's shoulders, the Bale and Arsi uplands, the Choke and Abune Yosef): short tussock grass and everlastings grazed by sheep and horses, patches of Erica and Hypericum scrub, a giant lobelia standing alone, eucalyptus round the villages, barley fields and stone walls, basalt everywhere.",
   [20, {"eucalyptus": 2, "tree_heath": 2}, 0.01],
   [400, {"tree_heath": 3, "giant_lobelia": 0.4, "fynbos_heath": 0.6}, 0.04],
   [30000, {"green_tussock": 4, "pasture": 2, "dry_grass": 1}, 0.4],
   [30, {"basalt_rock": 3, "basalt_heap": 1, "talus": 0.6}], ["grass", 0.8, "6a6448"], [0.3, BASALT])
st("ethiopian_barley_farm", "some", "The highest farms in Africa (about 3000-3800 m on the Ethiopian plateaus): barley and wheat fields, potatoes, sheep pasture and stone-walled tukuls, tree heath and lobelia left on the field edges, eucalyptus round the villages.",
   [30, {"eucalyptus": 3, "tree_heath": 1}, 0.03],
   [200, {"tree_heath": 1, "giant_lobelia": 0.3}, 0.05],
   [38000, {"wheat": 6, "pasture": 2, "green_tussock": 1}, 0.6],
   [6, {"basalt_rock": 2, "granary": 0.4}], ["crop", 0.8, "5a4a38"], [0.2, BASALT])
st("ethiopian_afroalpine", "some", "The afroalpine moorland of Ethiopia (above about 3800 m: the Sanetti plateau, Ras Dashen and the Simien heights, Guna, Choke): short tussock grass and silver everlastings, giant lobelias (Lobelia rhynchopetalum) standing alone or in groves with their dead black spikes, heather cushions, basalt crags and scree; the gelada and the Ethiopian wolf.",
   [0, {}],
   [500, {"giant_lobelia": 3, "tree_heath": 1.5, "fynbos_heath": 1}, 0.1],
   [24000, {"green_tussock": 5, "dry_grass": 2}, 0.3],
   [80, {"basalt_rock": 3, "talus": 1.5, "basalt_heap": 1}], ["grass", 0.8, "6a6448"], [0.35, BASALT])
st("papyrus_swamp", "wet", "A papyrus swamp of the African lakes and rivers (the Sudd's northern edge, the Blue Nile's and the Atbara's swamps, Lake Tana): solid walls of papyrus taller than a vehicle over floating mats, with Phragmites, Typha and Vossia grass, a wild date palm or fig on a termite island.",
   [10, {"wild_date_palm": 2, "tropical_dry_tree": 1}, 0.01],
   [100, {"tropical_dry_tree": 1}, 0.02],
   [36000, {"papyrus": 6, "reeds": 2, "cattail": 1, "green_tussock": 1}, 0.6],
   [1, {"log_river": 1}], ["mud", 1.0, "2e2a20"])
st("afar_scrub", "dry", "The Afar lowlands and the Awash valley and the dry coast of Djibouti and Eritrea: thin thorn scrub of wadi acacia and Prosopis (shown by the umbrella thorn), doum palms and Salvadora along the river courses, grey Commiphora on the stony slopes, short dry grass grazed to the ground, black lava and red rift scarps.",
   [80, {"umbrella_thorn": 4, "doum_palm": 1, "balanites": 1}, 0.02],
   [300, {"commiphora": 2, "boscia_shrub": 1.5, "gum_arabic": 1}, 0.05],
   [6000, {"dry_grass": 3, "sahel_grass": 1, "desert_panicum": 1}, 0.05],
   [24, {"basalt_rock": 2, "lava_aa": 1, "varnished_boulders": 1, "termite_cathedral_red": 0.2}], ["grit", 0.8, "6a5a4a"], [0.4, "4a403a"])
st("danakil_lava", "dry", "The Afar and the Danakil: black basalt flows and cinder cones of the rift, shattered lava pavements and fissures, ash, salt plains and sulphur; it is among the hottest places on earth and nothing grows on the lava.",
   E, E,
   [30, {"dry_grass": 1}, 0.0],
   [160, {"lava_aa": 4, "basalt_rock": 3, "basalt_heap": 2, "talus": 0.6}], ["clinker", 0.9, "2e2826"], [0.7, "2e2a28"])
st("lugga", "dry", "A lugga, the dry sand river of the Horn and Eritrea's lowlands: doum palms in a line down a white sand bed, big Acacia tortilis and elegans, Salvadora and tamarinds, wells dug in the sand; bare stony bush on either side.",
   [200, {"doum_palm": 4, "umbrella_thorn": 3, "balanites": 1, "tropical_dry_tree": 0.6}, 0.06],
   [300, {"boscia_shrub": 1, "commiphora": 1}, 0.05],
   [6000, {"dry_grass": 2, "desert_panicum": 1, "green_tussock": 0.5}, 0.05],
   [10, {"log_arid": 2, "granite_boulder": 0.6}], ["sand", 0.8, "c8b090"])
st("afar_farm", "dry", "Farms of the Afar and the Eritrean and Djiboutian lowlands, few and far between: irrigated cotton and sugar cane on the Awash (Amibara, Tendaho, Asaita), flood-fed sorghum where the spate is spread over the fields (the Eritrean lowlands' spate irrigation), Prosopis thickets choking every canal and field edge, doum palms; bare lava and sand at the field's edge.",
   [40, {"umbrella_thorn": 3, "doum_palm": 1}, 0.03],
   [200, {"umbrella_thorn": 1, "boscia_shrub": 1}, 0.05],
   [30000, {"cotton": 3, "sorghum": 3, "sugar_cane": 1, "dry_grass": 2}, 0.3],
   [4, {"basalt_rock": 1, "log_arid": 0.5}], ["crop", 0.7, "7a6450"])
st("red_sea_mangrove", "wet", "Mangrove of the dry coasts (the Red Sea, the Gulf of Aden, the Gulf, the Arabian Sea's khors): low grey mangroves (Avicennia marina) in a thin fringe on the coral-sand mud of the bays and creek mouths, a few stilt-rooted Rhizophora, bare salt flats behind.",
   [500, {"mangrove": 6, "red_mangrove": 0.5}, 0.2],
   [100, {"mangrove": 1}, 0.05],
   [800, {"samphire": 2}, 0.05],
   [4, {"driftwood": 1}], ["mud", 1.0, "6a6052"])
st("red_sea_coast", "dry", "The shores of the Red Sea, the Gulf of Aden and Arabia: coral-sand beaches and raised reef limestone, salt flats and low dunes, a few doum palms and Salvadora bushes, samphire and salt bushes on the flats, driftwood and fishing boats drawn up.",
   [10, {"doum_palm": 2, "umbrella_thorn": 1}, 0.002],
   [80, {"saltbush": 2, "boscia_shrub": 1}, 0.02],
   [600, {"samphire": 2, "dune_grass": 1, "cordgrass": 0.5}, 0.02],
   [6, {"driftwood": 2, "limestone_karren": 1}], ["sand", 1.0, "dccaa8"])
st("red_sea_desert", "dry", "The deserts of the Red Sea and of Arabia (Egypt's Eastern Desert, the Nubian Desert, the Hijaz's and Midian's mountains, the Hadramawt's plateau): dark granite and schist mountains and gravel fans, bare sand plains and black lava fields; a tuft or a dwarf shrub in the hollows, an acacia in the larger wadis, and the rest bare.",
   [20, {"umbrella_thorn": 1}, 0.001],
   [20, {"cornulaca": 1}, 0.0],
   [150, {"desert_panicum": 1, "cornulaca": 1, "dry_grass": 0.5}, 0.0],
   [20, {"varnished_boulders": 3, "granite_boulder": 1.5, "basalt_rock": 1, "talus": 1, "road_marker": 0.3}], ["grit", 0.9, "6a5444"], [0.55, "5a4a3e"])
st("red_sea_wadi", "dry", "A wadi of the Red Sea hills, the Horn and Arabia: wadi acacias (Vachellia tortilis and V. ehrenbergiana), desert dates, Salvadora and doum palms (south of about 27 N) strung along a sandy bed between bare mountains, Panicum tussocks, wells with camel troughs.",
   [80, {"doum_palm": 1, "umbrella_thorn": 4, "balanites": 1.5, "tamarisk": 1}, 0.02],
   [100, {"boscia_shrub": 1, "cornulaca": 1}, 0.02],
   [4000, {"desert_panicum": 4, "dry_grass": 1}, 0.0],
   [8, {"log_arid": 2, "granite_boulder": 1, "varnished_boulders": 1.5}], ["sand", 0.8, "b8986e"], [0.3, "5a4a3e"])
st("red_sea_hills_scrub", "dry", "The fog-wetted tops of the Red Sea hills and the Horn's escarpments above about 1000 m (Gebel Elba, Erkowit, the Daallo and Cal Madow, the Asir's lower slopes): grey rock with dragon trees (Dracaena ombet) on the crags, Euphorbia candelabras, Commiphora and acacia bush, grass tufts between the stones.",
   [60, {"umbrella_thorn": 3, "dragon_tree": 1.5, "candelabra_euphorbia": 1}, 0.03],
   [300, {"commiphora": 3, "boscia_shrub": 1, "cornulaca": 0.5}, 0.05],
   [3000, {"dry_grass": 3, "desert_panicum": 1}, 0.05],
   [60, {"granite_boulder": 2, "talus": 2, "basalt_rock": 1, "limestone_pavement": 0.6}], ["grit", 0.8, "6a5848"], [0.4, "5e5044"])
st("arabian_juniper", "some", "Juniper woodland of the Arabian and Somali highlands above about 1900 m (the Asir and the Yemen mountains, the Cal Madow and Daallo of Somaliland): African pencil cedar (Juniperus procera) in open stands on the cloud-wetted slopes, wild olive and dragon trees with it, Euphorbia, terraced fields below.",
   [200, {"african_juniper": 6, "olive": 1.2, "dragon_tree": 0.6, "tropical_dry_tree": 0.3, "candelabra_euphorbia": 0.4}, 0.05],
   [400, {"commiphora": 1, "boscia_shrub": 1}, 0.05],
   [9000, {"dry_grass": 3, "green_tussock": 1}, 0.1],
   [40, {"basalt_rock": 1.5, "talus": 1.5, "granite_boulder": 1, "log_dry": 0.6}], ["needles", 0.6, "6a5a46"], [0.25, "5e5248"])
st("arabian_terrace_farm", "some", "Farms of the Yemen and Asir highlands and of the Hadramawt's wadis: terraced fields of sorghum, wheat and barley on the mountain sides, alfalfa, qat and coffee (no pictures), date palms in the wadis below.",
   [25, {"date_palm": 3, "umbrella_thorn": 1, "african_juniper": 0.5}, 0.03],
   [30, {"agave": 1, "prickly_pear": 1}, 0.03],
   [36000, {"sorghum": 3, "wheat": 3, "hay_meadow": 1}, 0.6],
   [4, {"basalt_rock": 1, "limestone_pavement": 0.4}], ["crop", 0.8, "9a8060"])
st("mesopotamian_marsh", "wet", "The marshes of the desert: the reed beds of Mesopotamia and the lower Nile, the Hawizeh and the Hammar, the lakes of the Egyptian oases (Siwa's and the Fayum's shores): giant reed and Phragmites walls, cattail, date palms and tamarisk on the levees, mud.",
   [40, {"date_palm": 3, "tamarisk": 2, "river_willow": 1}, 0.03],
   [100, {"tamarisk": 1}, 0.05],
   [30000, {"reeds": 5, "cattail": 2, "green_tussock": 1}, 0.5],
   [2, {"log_river": 1}], ["mud", 0.9, "4a4034"])

# ---------------- the deserts and river forests of Central Asia and the Caspian, redrawn with Asia's own pictures ----------------
st("wormwood_semi_desert", "dry", "Semi-desert of the Caspian lowland, Kalmykia's Black Lands, the Ryn sands' edges, the Ustyurt's north and the Kazakh semi-desert round the Aral, the Betpak-Dala and Balkhash: grey wormwood and saltwort over grey-brown earth, feather grass and fescue thinning out, camelthorn and ephedra on the sandier ground, tamarisk in the hollows, bare earth showing between everything.",
   E, [600, {"wormwood": 4, "saltbush": 2, "alhagi": 0.6, "ephedra": 0.4, "tamarisk_shrub": 0.2}, 0.1],
   [12000, {"steppe_fescue": 3, "dry_grass": 3, "feather_grass": 1, "wormwood": 2}, 0.2],
   [2, {"ant_mound": 0.5}], ["clay", 0.6, "9a8a6a"])
st("sand_desert", "dry", "The sand deserts of Central Asia and the Caspian (the Karakum and Kyzylkum, the Ryn and Volga-Ural sands, the Muyunkum, the Moyynkum and the Saryesik-Atyrau by Balkhash): ridged and hummocky grey-yellow sand held by white saxaul, small gnarled trees two to five metres high with drooping green twigs, and by the leafless switches of calligonum, ephedra and the odd pink tamarisk, sand sedge and three-awn grass in tufts between, the dune crests bare.",
   [30, {"saxaul": 1}, 0.25], [500, {"calligonum": 3, "saxaul": 1.5, "ephedra": 1, "tamarisk_shrub": 0.4, "wormwood": 0.5}, 0.15],
   [3000, {"dry_grass": 3, "dune_grass": 1.5, "steppe_fescue": 0.3}, 0.05],
   [1, {"log_dry": 1}], ["sand", 1.0, "c8b48a"])
st("saxaul_woodland", "dry", "Black saxaul woodland of the Central Asian and Junggar deserts' damp hollows and old river beds (the Kyzylkum's and the Karakum's depressions, the Ili's and the Syr Darya's old deltas, the Junggar's south): grey-barked, crooked saxaul trees four to eight metres high, standing ten to thirty metres apart, their crowns of jointed green twigs hanging like a weeping willow's, over grey takyr clay and sand, saltwort and wormwood between.",
   [140, {"saxaul": 6, "dead_tree": 0.4}, 0.2], [400, {"saxaul": 2, "wormwood": 2, "saltbush": 1.5, "nitraria": 0.5}, 0.1],
   [3000, {"dry_grass": 3, "steppe_fescue": 0.5}, 0.05], [6, {"log_dry": 2, "log_arid": 1}], ["clay", 0.7, "a89a7e"])
st("clay_desert", "dry", "The clay and gravel deserts of the Ustyurt plateau, Mangyshlak and the Turan lowland and the takyrs of the Karakum: bare grey-buff takyr clay and gravel, sparse wormwood, saltwort and black saxaul bushes far apart, chalk and sandstone escarpments (the Ustyurt's chinks, Mangyshlak's Bozzhyra).",
   E, [150, {"wormwood": 2, "saltbush": 2, "saxaul": 0.6, "ephedra": 0.3}, 0.05], [600, {"dry_grass": 2, "steppe_fescue": 0.5}, 0.02],
   [12, {"sandstone_buff_rock": 2, "sandstone_buff_ledge": 0.5, "limestone_floaters": 0.6}], ["clay", 0.8, "b0a080"], [0.25, "9a8a70"])
st("tugai", "some", "Tugai, the river forest of the desert rivers (the Amu Darya and the Syr Darya, the Zarafshan, the Ili, the Chu, the Kura and Araks, the Ural, the Euphrates and the Tigris): a green ribbon of Euphrates poplar (turanga), short-trunked and wide-crowned, gold in autumn, with willows and Russian olive, pink tamarisk thickets and their sand mounds, walls of reed, plume grass and liquorice, camelthorn on the dry banks, dead grey poplars where the water has gone.",
   [180, {"turanga_poplar": 5, "river_willow": 1.5, "russian_olive": 1.5, "dead_tree": 0.3}, 0.08], [800, {"tamarisk_shrub": 3, "russian_olive": 0.6, "alhagi": 1, "sea_buckthorn": 0.3}, 0.15],
   [16000, {"reeds": 4, "kans_grass": 1, "dry_grass": 2, "green_tussock": 0.6, "cattail": 0.3}, 0.4], [6, {"log_river": 2, "log_dry": 1}], ["mud", 0.6, "6a5a44"])
st("oasis_farm", "dry", "Irrigated farms of the Iranian, Turkmen and Afghan oases and the qanat villages (Merv and Tejen, the Atrek, Mashhad's and Kerman's plains, Herat, Balkh): wheat and cotton, melons and sugar beet, pistachio, pomegranate and apricot gardens inside mud walls (no pictures; the almond shows the apricot), mulberry, plane, poplar and Russian olive rows along the canals and the qanat lines.",
   [16, {"lombardy_poplar": 2, "black_poplar": 1.5, "russian_olive": 1.5, "almond": 1, "river_willow": 0.6, "sycamore": 0.4}, 0.03], [20, {"tamarisk_shrub": 1, "alhagi": 0.6}, 0.02],
   [44000, {"wheat": 4, "cotton": 2.5, "sugar_beet": 0.5, "corn": 0.6, "dry_grass": 0.5}, 0.85], E, ["crop", 0.9, "8a7656"])
st("turan_cotton_farm", "dry", "The cotton country of the Turan's rivers (the Fergana valley, the Tashkent and Hungry steppes, the Zarafshan round Samarkand and Bukhara, Khorezm and Karakalpakstan, the Vakhsh and the Kashkadarya, the Syr Darya's Kyzylorda rice lands): cotton and winter wheat field after field, rice in Khorezm and on the lower Syr Darya, mulberry rows along every canal (shown by the wild apple), tall white and Lombardy poplars round the villages, apricot and walnut in the courtyards, the loess dust over everything.",
   [18, {"lombardy_poplar": 3, "black_poplar": 1.5, "wild_apple": 1.5, "river_willow": 0.8, "almond": 0.6, "sycamore": 0.3}, 0.03], [20, {"tamarisk_shrub": 0.6, "alhagi": 1}, 0.02],
   [46000, {"cotton": 5, "wheat": 3, "rice_paddy": 0.8, "corn": 0.5, "dry_grass": 0.4}, 0.88], E, ["crop", 0.9, "8a7656"])

# ---------------- the Kazakh uplands and the Siberian edge ----------------
st("kazakh_upland_steppe", "dry", "The Kazakh uplands (the Saryarka's granite hills, the Kokshetau and Karkaraly, the Bayanaul and the Ulytau): fescue and feather-grass steppe over low rocky hills, wormwood on the stony ground, Caragana and spiraea bushes in the hollows, grey and pink granite tors and boulder piles on every crest; pine and birch islands on the granite massifs.",
   [3, {"scots_pine": 1, "silver_birch": 1}, 0.0], [250, {"caragana": 2, "wormwood": 2, "dog_rose": 0.6}, 0.05],
   [24000, {"steppe_fescue": 4, "feather_grass": 3, "wormwood": 1.5, "dry_grass": 1}, 0.35],
   [40, {"granite_tor": 1, "granite_boulder": 3, "granite_sheet": 1, "ant_mound": 0.5}], ["grass", 0.7, "9a8a58"], [0.2, GRANITE])
st("granite_pine_forest", "some", "Pine forest on the Kazakh uplands' granite massifs and the Kulunda's ribbon forests (Burabay, Karkaraly, Bayanaul): tall Scots pines and birches among rounded granite towers and lakes, juniper and wild rose below, the steppe right up to the edge.",
   [420, {"scots_pine": 6, "silver_birch": 2.5, "aspen": 0.5, "conifer_snag": 0.2}, 0.1], [300, {"dwarf_juniper": 1, "dog_rose": 1, "caragana": 0.5}, 0.08],
   [12000, {"steppe_fescue": 2, "green_tussock": 2, "bilberry": 0.4, "meadow_flowers": 0.4}, 0.3],
   [80, {"granite_tor": 1.5, "granite_boulder": 3, "granite_sheet": 1.5, "log_conifer": 1}], ["needles", 0.7, "5a4632"], [0.2, GRANITE])
st("siberian_birch_forest", "some", "The birch and aspen forest of western Siberia's southern edge and the Altai's foothills (the Ishim and Baraba steppes' groves, the Tobol and the Irtysh, the Ob's left bank): white birch above all, aspen in the gaps, Scots pine on the sandy terraces, wild rose and willow scrub, tall grass and flowers beneath; marshy hollows and lakes between the groves.",
   [480, {"silver_birch": 6, "aspen": 2, "scots_pine": 1, "dead_tree": 0.1}], [300, {"dog_rose": 0.8, "creeping_willow": 0.6, "alder_thicket": 0.3}, 0.1],
   [14000, {"green_tussock": 3, "meadow_flowers": 1, "fireweed": 0.3, "bracken": 0.4}], [30, {"log_wet": 1, "log_boreal": 1, "ant_mound": 0.3}], ["leaves", 0.8, "5a4a34"])
st("siberian_farm", "some", "Farms of the Siberian and Kazakh forest steppe (the Altai Krai, Novosibirsk's and Omsk's black earth, the Kostanay and Petropavlovsk wheatlands): wheat and barley to the horizon, oats and rape, sunflower in the Altai Krai, hay and fallow, birch shelterbelts and poplar rows along the roads.",
   [8, {"silver_birch": 3, "black_poplar": 1, "aspen": 0.5}, 0.02], [10, {"dog_rose": 0.6, "creeping_willow": 0.4}, 0.02],
   [44000, {"wheat": 6, "rapeseed": 0.4, "sunflower": 0.5, "hay_meadow": 0.8, "steppe_fescue": 0.3}, 0.88], [0.5, {"hay_bales": 1}], ["crop", 1.0, CHERNOZEM])

# ---------------- the Altai, the Sayan, the Junggar and Mongolia's west ----------------
st("altai_mountain_steppe", "dry", "Mountain steppe of the Altai and the Saur and Tarbagatai (the Chuya and Kurai steppes, the Ukok's edge, the Bukhtarma, Mongolia's Bayan-Ölgii): feather grass and fescue on gravel, wormwood and thyme on the stony slopes, Caragana and spiraea bushes, a larch grove on the shaded side of each valley, granite tors; a ger or two in summer and an ovoo on the pass.",
   [3, {"siberian_larch": 1}, 0.0], [220, {"caragana": 2, "wormwood": 1, "juniper_scrub": 0.4, "dog_rose": 0.6}, 0.05],
   [20000, {"feather_grass": 3, "steppe_fescue": 3, "wormwood": 1, "achnatherum": 0.4, "meadow_flowers": 0.3}, 0.3],
   [40, {"granite_boulder": 2, "granite_tor": 0.6, "talus": 1, "yurt": 0.1, "ovoo": 0.05}], ["grass", 0.7, "8a8a50"], [0.25, GRANITE])
st("altai_larch_forest", "some", "The larch and Siberian pine forest of the Altai and the Sayan's south side (the Katun's and the Chuya's valleys, Lake Teletskoye's south, the Kazakh Altai): tall, open Siberian larch, grass-green in summer and gold in October, Siberian stone pine higher up and on the shaded slopes, birch and aspen lower down, juniper and wild rose under them, tall grass and flowers in the glades.",
   [450, {"siberian_larch": 6, "siberian_pine": 1.5, "silver_birch": 1, "aspen": 0.4, "conifer_snag": 0.3}], [300, {"juniper_scrub": 0.6, "dog_rose": 0.6, "caragana": 0.4, "alder_thicket": 0.3}, 0.1],
   [14000, {"green_tussock": 3, "meadow_flowers": 1, "steppe_fescue": 0.6, "bilberry": 0.4}], [60, {"log_conifer": 2, "log_boreal": 1, "granite_mossy": 1, "talus": 0.6}], ["needles", 0.8, "5a4632"])
st("sayan_dark_taiga", "wet", "The dark taiga of the Sayan, the Kuznetsk Alatau and the Altai's wet north-west (the Salair, the Biya's headwaters): close Siberian fir and Siberian stone pine with Siberian spruce, birch and aspen in the gaps, tall herbs and ferns head-high in the clearings, moss and fallen trunks under the trees.",
   [650, {"siberian_fir": 4, "siberian_pine": 3, "norway_spruce": 1, "silver_birch": 1, "aspen": 1, "conifer_snag": 0.3}], [300, {"rowan": 0.6, "alder_thicket": 0.6, "elder": 0.3}, 0.1],
   [12000, {"bilberry": 2, "green_tussock": 2, "bracken": 0.6, "fireweed": 0.4}], [90, {"log_boreal": 3, "log_conifer": 1, "granite_mossy": 1, "ant_mound": 0.3}], ["needles", 0.9, "4a3e2c"])
st("altai_treeline", "some", "The treeline of the Altai and the Sayan at about 1900-2400 m: open groves of Siberian stone pine and larch, crooked and wind-cut, dwarf birch and willow scrub between, grass, lichen and bilberry, boulders and snow beds.",
   [180, {"siberian_pine": 3, "siberian_larch": 3, "conifer_snag": 0.3}, 0.08], [900, {"dwarf_birch": 3, "arctic_willow": 1, "juniper_scrub": 1}, 0.2],
   [16000, {"alpine_meadow": 2, "green_tussock": 2, "tundra_heath": 1, "bilberry": 1}, 0.4], [120, {"talus": 2, "granite_boulder": 2, "glacial_erratic": 1}], ["moss", 0.8, "6a6a44"], [0.3, SCREE])
st("altai_tundra", "some", "Mountain tundra of the Altai and the Sayan above the trees (the Ukok plateau, the Chikhachev range, Mongolia's Tavan Bogd foothills): dwarf birch and willow knee-high, lichen, moss and mountain avens, sedge and grass in the hollows, frost-sorted stone and boulder fields, snow beds and a stone ovoo on the pass.",
   E, [600, {"dwarf_birch": 3, "arctic_willow": 1, "juniper_scrub": 0.4}, 0.1],
   [18000, {"tundra_heath": 2, "reindeer_lichen": 2, "alpine_meadow": 2, "green_tussock": 1, "tibetan_sedge": 1}, 0.4],
   [160, {"talus": 3, "moraine_rubble": 2, "glacial_erratic": 1.5, "snow_patch": 1, "ovoo": 0.02}], ["moss", 0.8, "6a6a44"], [0.45, SCREE])
st("junggar_desert", "dry", "The Junggar's and Balkhash's deserts (the Gurbantünggüt's fixed dunes, the Junggar Gate, the Ili's sands, the Karamay gravel): saxaul trees and bushes a few metres apart on the sand ridges, calligonum, ephedra and nitraria, wormwood and needle grass on the gravel, sand sedge greening briefly in spring.",
   [40, {"saxaul": 1}, 0.2], [600, {"saxaul": 1, "calligonum": 1.5, "ephedra": 1, "nitraria": 0.6, "wormwood": 2, "tamarisk_shrub": 0.3}, 0.08],
   [4000, {"dry_grass": 2, "feather_grass": 0.6, "achnatherum": 0.4}, 0.05], [3, {"log_dry": 1, "varnished_boulders": 1}], ["grit", 0.8, GOBI], [0.25, "8a7a63"])
st("gobi_desert_steppe", "dry", "The desert steppe of Mongolia's Great Lakes basin and the Junggar's rim (Uvs Nuur's and Khyargas' shores, the Khovd, the Altai's Gobi foot): short Stipa needle grass and onion tufts on grey gravel, wormwood and Caragana bushes, ephedra, Nitraria hummocks round the salt lakes; a white ger far off, an ovoo of stones and blue scarves on the rise.",
   E, [200, {"caragana": 2, "wormwood": 1, "ephedra": 0.5, "nitraria": 0.3}, 0.03],
   [10000, {"feather_grass": 3, "steppe_fescue": 1, "dry_grass": 1, "wormwood": 1}, 0.15],
   [10, {"granite_boulder": 1, "varnished_boulders": 1, "yurt": 0.2, "ovoo": 0.1}], ["grit", 0.8, GOBI], [0.3, "8a7a63"])

# ---------------- Xinjiang: the Taklamakan and the Tarim ----------------
st("taklamakan_erg", "dry", "The Taklamakan's sand sea: dune chains and star dunes of grey-buff sand to the horizon, the heart of it utterly bare, a dead poplar trunk or a tamarisk cone at a dune's foot near the old river beds.",
   E, [3, {"tamarisk_shrub": 1}, 0.0], [10, {"dune_grass": 1}, 0.0],
   [0.2, {"log_dry": 1}], ["sand", 1.0, TAKLA])
st("taklamakan_edge", "dry", "The Taklamakan's rim and the Tarim's dry channels: sand heaped into cones round pink tamarisks two to five metres high, nitraria hummocks, dead grey Euphrates poplars standing where the rivers moved away, a living one here and there, reed and camelthorn in the damp hollows.",
   [30, {"turanga_poplar": 2, "dead_tree": 1.5}, 0.03], [300, {"tamarisk_shrub": 4, "nitraria": 1, "alhagi": 1}, 0.05],
   [1500, {"dry_grass": 1, "reeds": 1}, 0.02], [3, {"log_dry": 2, "log_arid": 1}], ["sand", 1.0, TAKLA])
st("tarim_tugai", "some", "The Tarim's poplar forest, the largest Euphrates poplar forest on earth (along the Tarim, the Yarkand, the Khotan and the Keriya): wide-crowned turanga poplars, gnarled and often half dead, gold in October, standing in sand and grey silt among pink tamarisk thickets, camelthorn and liquorice, reed in the old channels.",
   [220, {"turanga_poplar": 8, "dead_tree": 0.8}, 0.08], [800, {"tamarisk_shrub": 3, "nitraria": 0.6, "alhagi": 1.5}, 0.12],
   [12000, {"reeds": 3, "dry_grass": 2, "green_tussock": 0.4}, 0.2], [10, {"log_dry": 2, "log_river": 1}], ["clay", 0.6, "a89a78"])
st("xinjiang_oasis_farm", "dry", "The oases of Xinjiang (Kashgar, Yarkand, Khotan, Aksu, Korla, Turpan, Ürümqi's and Shihezi's plains): cotton by the square kilometre, wheat and maize, walls of tall Xinjiang poplars round every field and along every road, willows and Russian olive by the canals, apricot, walnut and jujube round the mud-brick villages.",
   [20, {"lombardy_poplar": 4, "river_willow": 1, "russian_olive": 1, "almond": 0.6, "sycamore": 0.3}, 0.03], [15, {"tamarisk_shrub": 0.5, "alhagi": 0.5}, 0.02],
   [46000, {"cotton": 5, "wheat": 2, "corn": 1, "hay_meadow": 0.4}, 0.88], E, ["crop", 0.9, "9a8a68"])

# ---------------- the Tian Shan, the Pamir-Alai and the Fergana ----------------
st("ephemeral_steppe", "dry", "The loess foothills of the Tian Shan and the Pamir-Alai (round Tashkent, Samarkand, Dushanbe, Osh and Bishkek, the Fergana's rim, the Nuratau's foot): a sward of bulbous bluegrass and desert sedge green and full of tulips in April, burnt straw-yellow by June, wormwood and camelthorn on the grazed ground, wild barley, a lone pistachio or almond on the hills.",
   [2, {"pistachio_wild": 1, "almond": 0.5}, 0.0], [80, {"wormwood": 2, "alhagi": 1, "dog_rose": 0.2}, 0.03],
   [26000, {"dry_grass": 4, "steppe_fescue": 2, "wormwood": 1, "meadow_flowers": 0.4}, 0.4],
   [3, {"sandstone_buff_rock": 0.5, "ant_mound": 0.3}], ["grass", 0.7, LOESS])
st("pistachio_savanna", "dry", "Wild pistachio woodland (the Badghyz and the Karabil, the Kopet Dag's and Tajikistan's southern foothills, Afghanistan's north-west, the Fergana range's lower slopes): pistachio trees four to eight metres high, many-stemmed, standing twenty to fifty metres apart over ephemeral grass and sedge, almond and wild rose in the gullies.",
   [80, {"pistachio_wild": 6, "almond": 0.6}, 0.2], [150, {"almond": 0.6, "wormwood": 2, "dog_rose": 0.4, "alhagi": 0.4}, 0.04],
   [20000, {"dry_grass": 4, "steppe_fescue": 1.5, "meadow_flowers": 0.3}, 0.3],
   [8, {"log_dry": 1, "sandstone_buff_rock": 0.6}], ["grass", 0.6, "b8a070"])
st("walnut_fruit_forest", "some", "The walnut and fruit forests of the Fergana and Chatkal ranges (Arslanbob, Kara-Alma, Sary-Chelek's lower slopes): tall wild walnuts (shown by the sycamore's spreading crown), wild apple, Turkestan maple, wild plum and pear in an open, sunlit forest, hawthorn and rose below, tall grass and flowers; cows and walnut-gatherers' camps.",
   [420, {"sycamore": 3, "wild_apple": 3, "field_maple": 1.5, "almond": 0.4, "pistachio_wild": 0.3, "aspen": 0.2}], [400, {"hawthorn": 1.5, "dog_rose": 1.5, "elder": 0.3}, 0.1],
   [14000, {"green_tussock": 3, "meadow_flowers": 1.2, "dry_grass": 0.6}], [30, {"log_dry": 1, "log_wet": 1}], ["leaves", 0.8, "5a4630"])
st("juniper_archa_woodland", "dry", "The archa, the juniper woods of the Pamir-Alai, the Gissar, the Zarafshan and the western Tian Shan (about 1500-3200 m): Zarafshan, Turkestan and Semenov junipers (the Spanish juniper's pictures), dark, gnarled and wind-cut, standing far apart on the dry stony slopes, low creeping juniper above them, wild rose, barberry and honeysuckle, steppe grass and wormwood between.",
   [140, {"spanish_juniper": 6, "dead_tree": 0.2}, 0.06], [400, {"juniper_scrub": 3, "dog_rose": 1, "caragana": 0.3}, 0.06],
   [12000, {"steppe_fescue": 3, "dry_grass": 2, "wormwood": 1, "alpine_meadow": 0.4}, 0.2],
   [80, {"talus": 2, "limestone_floaters": 1.5, "granite_boulder": 1, "log_dry": 0.6}], ["needles", 0.5, "6a5a44"], [0.3, SCREE])
st("tian_shan_spruce", "some", "Schrenk's spruce forest of the Tian Shan (the Kungey and Teskey Ala-Too round Issyk-Kul, the Zailiysky Alatau above Almaty, the Borohoro, the Bogda, the Naryn valleys; about 1500-2700 m): tall, very narrow, near-black spruce spires packed on the north-facing slopes, a few aspens and rowans, juniper and wild rose in the gaps, flowery meadow between the stands, the sunny slopes bare grass.",
   [600, {"schrenk_spruce": 8, "aspen": 0.6, "rowan": 0.4, "conifer_snag": 0.3}], [300, {"juniper_scrub": 2, "dog_rose": 0.6, "alder_thicket": 0.3}, 0.1],
   [12000, {"alpine_meadow": 2, "green_tussock": 2, "meadow_flowers": 0.6}], [60, {"log_conifer": 2, "granite_mossy": 1, "talus": 1}], ["needles", 0.9, "4a3e2c"])
st("tian_shan_steppe", "dry", "The foothill and montane steppe of the Tian Shan (the Kyrgyz and Kazakh ranges' lower slopes, the Naryn and At-Bashy valleys, the Kegen and Suusamyr, the Ili's terraces): feather grass and fescue, wormwood on the stony ground, tall pale tussocks of chiy grass in the flats, Caragana and wild rose bushes, juniper creeping on the higher slopes.",
   E, [200, {"caragana": 1.5, "dog_rose": 1, "juniper_scrub": 0.5, "wormwood": 1}, 0.04],
   [22000, {"feather_grass": 3, "steppe_fescue": 3, "wormwood": 1, "achnatherum": 0.6, "dry_grass": 1}, 0.3],
   [20, {"granite_boulder": 1, "talus": 1, "ant_mound": 0.3}], ["grass", 0.7, "9a8a58"], [0.2, SCREE])
st("jailoo", "some", "The jailoo, the high summer pastures of the Tian Shan, the Alai and the Pamir's valleys (Son-Kul, Song-Köl's and Kel-Suu's meadows, the Suusamyr, the Alai valley, the Kazakh Alatau's shoulders; about 2500-3400 m): a smooth, rolling sward of grass, sedge and flowers grazed by horses, sheep and yaks, creeping juniper on the rocky slopes, a white yurt camp in every valley in summer, snow on the ridges above.",
   E, [200, {"juniper_scrub": 1.5, "caragana": 0.3, "dog_rose": 0.2}, 0.03],
   [30000, {"alpine_meadow": 4, "green_tussock": 3, "meadow_flowers": 1.5, "tibetan_sedge": 0.6}, 0.55],
   [30, {"talus": 1.5, "granite_boulder": 1, "moraine_rubble": 0.6, "yurt": 0.4}], ["grass", 0.8, "6a7a44"], [0.15, SCREE])
st("syrt_cold_steppe", "dry", "The syrts, the cold high plateaus of the inner Tian Shan and the Alai (the Arabel and Ak-Shyirak, the At-Bashy's upper basin, the Chatyr-Kul's shore; about 3300-4000 m): short Kobresia sedge and fescue turf in patches, cushion plants on the gravel, permafrost mounds, frost-sorted stone, salty lakes, snow most of the year.",
   E, [40, {"juniper_scrub": 0.5}, 0.0], [12000, {"tibetan_sedge": 3, "steppe_fescue": 2, "cushion_plant": 1.5, "alpine_meadow": 0.6}, 0.15],
   [80, {"talus": 2, "moraine_rubble": 2, "glacial_erratic": 1, "snow_patch": 0.6}], ["grit", 0.8, "7a7468"], [0.4, MORAINE])
st("high_asia_scree", "dry", "The high scree and moraine of High Asia's ranges (the Tian Shan's, the Pamir's, the Hindu Kush's, the Karakoram's and the Himalaya's upper slopes below the ice): grey and brown rubble, moraine ridges and boulder fans, a cushion plant or a tuft in the lee of a stone, snow beds, cairns on the passes.",
   E, [10, {"juniper_scrub": 1}, 0.0], [1500, {"cushion_plant": 2, "steppe_fescue": 1, "tibetan_sedge": 0.6}, 0.02],
   [320, {"talus": 6, "moraine_rubble": 3, "glacial_erratic": 1.5, "granite_boulder": 1, "snow_patch": 2, "road_cairn": 0.006}], ["rock", 1.0, "6a6662"], [0.85, MORAINE])
st("mountain_river_ca", "wet", "The rivers of Central Asia's mountains (the Naryn, the Chu's gorge, the Vakhsh and the Panj, the Zarafshan, the Gunt, the Hunza's and the Kokcha's upper courses): grey glacier water over boulders and braided gravel, sea buckthorn thickets orange with berries in autumn, willows and Tian Shan birch, turanga poplar lower down, tamarisk on the bars.",
   [90, {"river_willow": 2, "silver_birch": 1, "turanga_poplar": 1, "aspen": 0.4}, 0.04], [1500, {"sea_buckthorn": 4, "tamarisk_shrub": 1, "creeping_willow": 1.5, "dog_rose": 0.5}, 0.25],
   [9000, {"green_tussock": 3, "dry_grass": 1, "reeds": 0.5}, 0.25], [120, {"granite_boulder": 3, "moraine_rubble": 2, "glacial_erratic": 1, "log_river": 0.4}], ["grit", 0.9, "7a7670"], [0.5, GREY])
st("pamir_desert", "dry", "The high desert of the eastern Pamir (Murghab, the Ak-Baital, Karakul's and Rangkul's basins, the Alichur; 3600-4700 m): wide grey-brown gravel plains and stony fans under bare ranges, teresken and wormwood dwarf shrubs a hand high (shown by the wormwood) far apart, cushion plants, a strip of sedge turf where a stream spreads out, salt crust round the lakes, a cairn at the pass.",
   E, [120, {"wormwood": 3, "ephedra": 0.4}, 0.04], [4000, {"cushion_plant": 2, "steppe_fescue": 1.5, "tibetan_sedge": 0.8}, 0.03],
   [140, {"talus": 3, "moraine_rubble": 2, "granite_boulder": 1, "snow_patch": 0.3, "road_cairn": 0.01}], ["grit", 0.9, "7a7064"], [0.6, MORAINE])
st("mountain_valley_farm", "some", "The irrigated mountain villages of the Pamir, the Hindu Kush, the Karakoram and the Tian Shan's valleys (the Wakhan and the Gunt, Badakhshan, Chitral, Hunza and Nagar, Baltistan, the Bamyan and Panjshir valleys, the Alai's and Naryn's villages): small stone-walled fields of wheat and barley, maize and potatoes, lucerne, tall poplars and willows in lines along the water channels, apricot, walnut and mulberry round the houses, sea buckthorn hedges, the bare mountain straight above.",
   [24, {"lombardy_poplar": 4, "river_willow": 2, "almond": 1.5, "sycamore": 0.6, "wild_apple": 0.4}, 0.04], [60, {"sea_buckthorn": 1.5, "dog_rose": 0.6}, 0.04],
   [40000, {"wheat": 4, "corn": 1, "potato": 0.6, "hay_meadow": 1.2, "green_tussock": 0.4}, 0.8], [6, {"granite_boulder": 1, "moraine_rubble": 1}], ["crop", 0.9, "8a7458"])

# ---------------- Iran, Afghanistan and Baluchistan ----------------
st("persian_desert_plain", "dry", "The gravel plains and fans of the Iranian plateau's desert basins (round the Dasht-e Kavir and the Lut, Yazd, Kerman, Tabas, Sistan, Afghanistan's Dasht-i Margo): pale grey and brown gravel, wormwood and Zygophyllum bushes a few to the hectare, saxaul planted against the sand in lines near the towns, bare ridges of red and green rock.",
   [6, {"saxaul": 1}, 0.03], [120, {"wormwood": 2, "saltbush": 1.5, "saxaul": 0.5, "calligonum": 0.3}, 0.03],
   [500, {"dry_grass": 1.5, "steppe_fescue": 0.5}, 0.0], [14, {"varnished_boulders": 2, "sandstone_buff_rock": 1, "sandstone_red_rock": 0.6, "road_marker": 0.2}], ["grit", 0.9, "a08a6a"], [0.5, "8a7660"])
st("lut_desert", "dry", "The Dasht-e Lut, one of the hottest places on earth: wind-carved clay ridges (kaluts) like a fleet of ships in rows, black gravel pavements, sand seas on the east, and no plant at all over most of it; a tamarisk in a dry channel at the edge.",
   E, [2, {"tamarisk_shrub": 1}, 0.0], E,
   [12, {"hoodoo": 1, "varnished_boulders": 2, "sandstone_buff_rock": 1}], ["grit", 1.0, "8a6448"], [0.6, "6e5040"])
st("kavir_salt", "dry", "The salt deserts of Iran, Afghanistan and Baluchistan (the Dasht-e Kavir's salt crust, the Namak lake, the Jaz Murian's floor, the Hamun-i Mashkel, Sistan's dried lakes): dead flat white crust broken into plates over wet mud, glasswort and saltwort on the rims, tamarisk hummocks.",
   E, [60, {"saltbush": 2, "tamarisk_shrub": 1}, 0.02], [800, {"samphire": 3, "dry_grass": 0.5}, 0.02],
   E, ["salt", 1.0, KAVIR])
st("registan_dunes", "dry", "The red sand deserts of southern Afghanistan and Baluchistan (the Registan, the Dasht-i Margo's edge, the Chagai and Kharan sands, the Sistan dunes): long ridges of red-orange sand, calligonum and white saxaul bushes on their flanks, three-awn grass after rain, the crests bare and blowing.",
   [10, {"saxaul": 1}, 0.1], [150, {"calligonum": 3, "saxaul": 1, "ephedra": 0.4}, 0.04], [800, {"dune_grass": 2, "dry_grass": 1}, 0.02],
   [0.3, {"log_dry": 1}], ["sand", 1.0, "c08a5e"])
st("thorn_cushion_steppe", "dry", "The thorn-cushion steppe of the high Irano-Turanian mountains (the Zagros' and the Elburz's crests, the Kuh-e Dena and Zard Kuh, the Hindu Kush's and Koh-i Baba's slopes, the Kopet Dag's tops; about 2500-3800 m): spiny grey cushions of milk vetch and prickly thrift a hand to knee high (the cushion plant), wormwood and fescue between, a creeping juniper in a gully, bare scree.",
   E, [200, {"juniper_scrub": 0.6, "wormwood": 2}, 0.04], [14000, {"cushion_plant": 4, "steppe_fescue": 2, "dry_grass": 1, "alpine_meadow": 0.4}, 0.25],
   [180, {"talus": 4, "limestone_floaters": 2, "granite_boulder": 1, "snow_patch": 0.4, "road_cairn": 0.01}], ["grit", 0.8, "7a7670"], [0.55, SCREE])
st("afghan_mountain_steppe", "dry", "The dry mountain steppe of Afghanistan and eastern Iran (the Hazarajat's lower valleys, the Paropamisus and the Band-i Turkestan, the hills of Herat, Ghazni and Kandahar's north, Khorasan's ranges): wormwood and grass on brown stony hills, spiny cushions, a wild almond or pistachio here and there on the rock, the slopes otherwise bare; nomads' flocks.",
   [3, {"pistachio_wild": 1, "almond": 1}, 0.0], [220, {"wormwood": 3, "almond": 0.3, "ephedra": 0.4}, 0.04],
   [8000, {"dry_grass": 3, "steppe_fescue": 2, "cushion_plant": 1, "wormwood": 1}, 0.1],
   [40, {"talus": 2, "sandstone_buff_rock": 1, "limestone_floaters": 1, "granite_boulder": 0.6}], ["grit", 0.8, "9a8466"], [0.45, "8a7a66"])
st("afghan_alpine_meadow", "some", "The alpine meadows of the Hindu Kush, the Koh-i Baba and the Ghorat (the Band-e Amir's plateau, the Shibar and Salang heights, Nuristan's and Badakhshan's high pastures): short turf and flowers in summer, thorn cushions on the dry slopes, creeping juniper, the nomads' black tents and stone shelters, snow from October to May.",
   E, [150, {"juniper_scrub": 1, "wormwood": 0.6}, 0.03], [22000, {"alpine_meadow": 3, "steppe_fescue": 2, "cushion_plant": 1, "green_tussock": 1}, 0.3],
   [120, {"talus": 3, "limestone_floaters": 1, "granite_boulder": 1, "snow_patch": 0.4}], ["grass", 0.7, "7a7a50"], [0.35, SCREE])
st("east_afghan_conifer", "some", "The conifer forests of eastern Afghanistan and north-west Pakistan (Nuristan, Kunar and Paktia, the Safed Koh, Waziristan, Swat's and Dir's upper slopes): holm oak (Quercus baloot) on the lower slopes, chilgoza nut pine (shown by the pinyon), then deodar and blue pine (the white pine's picture), with Pindrow fir and spruce (the silver fir and the spruce) above; much of it thinned and cut.",
   [380, {"deodar": 3, "eastern_white_pine": 2, "holm_oak": 2, "pinyon_pine": 1, "silver_fir": 0.6, "norway_spruce": 0.4, "conifer_snag": 0.2}, 0.1],
   [300, {"juniper_scrub": 0.6, "dog_rose": 0.6, "holm_oak": 1}, 0.08], [10000, {"dry_grass": 2, "green_tussock": 2, "steppe_fescue": 0.6}, 0.2],
   [60, {"log_conifer": 2, "talus": 1, "granite_boulder": 1}], ["needles", 0.8, "6a5038"])
st("ziarat_juniper", "dry", "The juniper forests of Baluchistan and the Sulaiman range (Ziarat, Zarghun, the Takatu, the Sulaiman's crest; about 2000-3300 m): old, slow-growing Persian junipers (the Spanish juniper's pictures), some thousands of years old, standing far apart on stony slopes, wormwood and ephedra beneath, snow in winter.",
   [120, {"spanish_juniper": 6, "pistachio_wild": 0.3, "olive": 0.2, "dead_tree": 0.3}, 0.05], [300, {"wormwood": 3, "ephedra": 1, "juniper_scrub": 0.4}, 0.04],
   [6000, {"dry_grass": 2, "steppe_fescue": 1, "cushion_plant": 0.4}, 0.1], [80, {"limestone_floaters": 2, "talus": 2, "log_dry": 0.6}], ["grit", 0.7, "8a7a66"], [0.4, "8a8070"])
st("baluchistan_scrub", "dry", "The dry hills of Baluchistan and the Makran ranges, the Kirthar and the Sulaiman's foot (Quetta's and Kalat's ranges, the Chagai hills, Iran's Sistan and Baluchestan): bare brown and grey rock folded like cloth, wild pistachio and wild olive far apart in the gullies, dwarf palm, wormwood, ephedra and Periploca bushes, grass tufts; date palms where a spring comes out.",
   [8, {"pistachio_wild": 1.5, "olive": 1, "khejri": 0.4, "date_palm": 0.3}, 0.01], [150, {"wormwood": 2, "ephedra": 1.5, "calotropis": 0.4, "boscia_shrub": 0.4}, 0.03],
   [1500, {"dry_grass": 2, "desert_panicum": 1, "steppe_fescue": 0.4}, 0.02], [24, {"limestone_floaters": 2, "sandstone_buff_rock": 1.5, "talus": 1.5, "varnished_boulders": 1}], ["grit", 0.9, "8a7458"], [0.5, "7a6a58"])
st("nubo_sindian_desert", "dry", "The hot deserts of the Gulf's Iranian side, the Makran and Sindh's west (Bushehr's and Hormozgan's plains, the Jaz Murian, the Makran coast's hinterland, Las Bela): gravel and silt plains with ghaf (khejri), wadi acacias and Christ's thorn jujube (shown by the desert date) far apart, Sodom's apple and Salvadora bushes, grass tufts; date gardens at every spring.",
   [30, {"khejri": 2, "gum_arabic": 1.5, "balanites": 1.5, "umbrella_thorn": 0.4, "date_palm": 0.3}, 0.02], [120, {"calotropis": 1.5, "boscia_shrub": 1, "cornulaca": 0.6}, 0.03],
   [1500, {"desert_panicum": 2, "dry_grass": 1.5}, 0.02], [10, {"varnished_boulders": 1.5, "sandstone_buff_rock": 1, "limestone_floaters": 0.6, "road_marker": 0.2}], ["grit", 0.9, "a08a6a"], [0.45, "8a7660"])
st("zagros_oak_woodland", "dry", "The Persian oak woodland of the Zagros (Lorestan, Kohgiluyeh, Ilam, Kermanshah, Iraqi Kurdistan, Turkey's south-east round Siirt and Hakkari; about 900-2400 m), the largest oak woodland of the Middle East: low, round-crowned Persian oaks six to fifteen metres high, many of them coppiced and lopped for fodder, wild pistachio (Pistacia atlantica), Montpellier maple, wild almond and pear, spaced apart over grass and thistles, bare limestone between.",
   [260, {"persian_oak": 7, "pistachio_wild": 1.2, "field_maple": 0.5, "almond": 0.5, "wild_apple": 0.2}, 0.1], [400, {"persian_oak": 1, "hawthorn": 1.2, "almond": 0.6, "dog_rose": 0.5}, 0.08],
   [14000, {"dry_grass": 4, "steppe_fescue": 1.5, "thyme": 0.4}, 0.3], [40, {"limestone_floaters": 2, "limestone_karren": 0.6, "log_dry": 1}], ["leaves", 0.5, "7a6248"], [0.25, "a8a090"])
st("zagros_oak_steppe", "dry", "The open, cut-over oak country of the Zagros and Kurdistan (the slopes round Khorramabad, Yasuj, Sanandaj, Sulaymaniyah and Erbil): grassy and stony hills grazed hard, Persian oaks standing alone or in small clumps, wild almond and pistachio, thorn cushions, the oak woods thickening in the gullies.",
   [140, {"persian_oak": 5, "pistachio_wild": 1.2, "almond": 0.6}, 0.06], [200, {"wormwood": 1.5, "almond": 0.5, "hawthorn": 0.5, "cushion_plant": 0.5}, 0.04],
   [14000, {"dry_grass": 4, "steppe_fescue": 2, "wormwood": 0.6}, 0.3], [30, {"limestone_floaters": 2, "talus": 1}], ["grit", 0.7, "a08a68"], [0.3, "a8a090"])
st("mesopotamian_farm", "dry", "The farms of Mesopotamia and the Iranian lowlands (the Tigris and the Euphrates from Mosul to Basra, the Diyala, Khuzestan's plain): wheat and barley on the canal lands, rice and maize in the south, Euphrates poplar rows and eucalyptus along the canals, date gardens round every village, the ground white with salt where the water stood too long.",
   [30, {"date_palm": 3, "turanga_poplar": 1.5, "eucalyptus": 1, "river_willow": 0.5}, 0.03], [20, {"tamarisk_shrub": 1, "alhagi": 0.6}, 0.02],
   [42000, {"wheat": 5, "rice_paddy": 0.6, "corn": 0.6, "cotton": 0.3, "dry_grass": 0.6}, 0.8], E, ["crop", 0.9, "a8905c"])
st("north_arabian_hamada", "dry", "The Syrian and North Arabian desert (the Badiyat al-Sham, the Hamad, Iraq's Western Desert, the Widyan, the Tabuk and Jawf plateaus): flat limestone and flint hamada and gravel to every horizon, low white wormwood and Haloxylon bushes in the shallow runnels, grass and flowers for a few weeks after winter rain, a lone acacia or Christ's thorn in a wadi, cairns on the old tracks.",
   [4, {"gum_arabic": 1, "balanites": 0.6}, 0.0], [200, {"wormwood": 2, "cornulaca": 2, "saltbush": 0.6}, 0.03],
   [2000, {"dry_grass": 2, "desert_panicum": 0.6, "steppe_fescue": 0.4}, 0.02], [14, {"limestone_floaters": 2, "varnished_boulders": 1.5, "quartz_blow": 0.4, "road_marker": 0.2}], ["grit", 0.9, "a8906c"], [0.5, "8a7a64"])
st("harrat_basalt", "dry", "The harrats, the black basalt lava fields of Arabia and the Levant (the Harrat al-Sham across Syria, Jordan and Saudi Arabia, the Harrat Khaybar, Rahat and Uwayrid, the Leja): a plain of black boulders and broken lava to the horizon, cinder cones, silt pans in the hollows; almost nothing grows but wormwood in the cracks.",
   E, [60, {"wormwood": 2, "cornulaca": 1}, 0.01], [400, {"dry_grass": 2}, 0.0],
   [200, {"basalt_rock": 4, "basalt_heap": 2, "lava_aa": 1.5, "varnished_boulders": 1}], ["grit", 1.0, BASALT], [0.8, BASALT])

# ---------------- Arabia ----------------
st("arabian_gravel_plain", "dry", "The gravel and stone plains of Arabia (the Najd, the Summan and the Dibdibah, the Hisma, the Shield's pediments, Oman's interior): flat or gently rolling gravel and sand between low ridges, rimth and arfaj dwarf shrubs (shown by the Karoo bush and Cornulaca) and Panicum tussocks in the shallow rawdhas, a small Arabian acacia (the gum arabic tree) in a runnel now and then, nothing at all on the open pavement; camel tracks and the odd piste marker.",
   [6, {"gum_arabic": 1}, 0.004], [150, {"cornulaca": 2, "karoo_bush": 1.5, "calligonum": 0.2}, 0.02],
   [600, {"desert_panicum": 2, "dry_grass": 1}, 0.0], [12, {"varnished_boulders": 2, "limestone_floaters": 1, "quartz_blow": 0.5, "sandstone_buff_rock": 0.6, "road_marker": 0.3}], ["grit", 0.9, "a8865e"], [0.55, "7a6450"])
st("arabian_erg", "dry", "Arabia's sand seas (the Rub' al Khali, the Nafud, the Dahna, the Jafurah, the Wahiba Sands): long chains of red-orange and tawny dunes a hundred metres high and more, star dunes in the east, gravel and gypsum floors between the chains; on the dune flanks a white saxaul bush, a calligonum or a tuft of Stipagrostis and Cyperus grass far apart, the crests bare.",
   E, [30, {"calligonum": 2, "saxaul": 1, "cornulaca": 0.6}, 0.01], [300, {"dune_grass": 2, "dry_grass": 1}, 0.0],
   [0.05, {"road_marker": 1}], ["sand", 1.0, RUB])
st("arabian_sand_plain", "dry", "Arabia's sand sheets and the low dunes at the sand seas' edges (the Liwa crescent's fringe, the Al Ain and Dubai inland sands, Oman's Sharqiya, the Nafud's skirts): rolling tawny sand with ghaf trees standing alone or in groves, dome-shaped and evergreen, calligonum and Leptadenia bushes (the ephedra), Sodom's apple, Stipagrostis grass; a camel farm's fence now and then.",
   [30, {"khejri": 4, "gum_arabic": 1}, 0.04], [200, {"calligonum": 2, "ephedra": 1, "calotropis": 0.6, "cornulaca": 0.6}, 0.03],
   [1500, {"dune_grass": 2, "desert_panicum": 1, "dry_grass": 0.6}, 0.01], [0.5, {"log_dry": 1, "road_marker": 0.5}], ["sand", 1.0, "b98a62"])
st("gulf_sabkha", "dry", "The sabkhas of the Gulf's and Arabia's coasts (the Sabkhat Matti behind Abu Dhabi, the Umm as-Samim's quicksand flats, the coast from Qatar to Kuwait, the Bahr al-Milh, Iran's Persian Gulf shore): a dead flat salt crust over dark wet mud that looks solid and is not, the white crust broken and puckered, glasswort and saltwort on the low hummocks round the edge.",
   E, [40, {"saltbush": 1.5, "tamarisk_shrub": 0.6}, 0.01], [600, {"samphire": 3}, 0.01],
   [0.2, {"road_marker": 1}], ["salt", 1.0, "e0dace"])
st("gulf_coast", "dry", "The shores of the Gulf, the Gulf of Oman and the Arabian Sea (the Kuwaiti, Qatari and Emirati coasts, the Batinah, Masirah, the Makran's beaches): white and shelly sand, low dunes with salt grass and Zygophyllum, glasswort on the flats behind, driftwood and fishing boats drawn up, a mangrove creek in the khors.",
   [3, {"khejri": 1, "date_palm": 0.5}, 0.0], [80, {"saltbush": 2, "calotropis": 0.4, "cornulaca": 0.6}, 0.02],
   [1500, {"dune_grass": 2, "samphire": 1.5, "dry_grass": 0.5}, 0.03], [6, {"driftwood": 2, "limestone_karren": 0.6}], ["sand", 1.0, "e0cfae"])
st("arabian_wadi", "dry", "The wadis of Arabia, Baluchistan and the Iranian Gulf coast (the Hijaz's and Najd's wadis, Wadi Hanifa and Wadi ar-Rummah, the Hadramawt's side wadis, the Hajar's wadis, the Makran's and Baluchistan's dry rivers): a ribbon of Arabian acacias (Vachellia tortilis and raddiana, three to six metres high on most wadis, ten on the best: the gum arabic tree and the umbrella thorn), Christ's thorn and Salvadora (the desert date and Boscia), Sodom's apple and Panicum tussocks along a dry bed of sand and cobbles; a few date palms by a well.",
   [80, {"gum_arabic": 3, "umbrella_thorn": 1.5, "balanites": 1.5, "date_palm": 0.4, "dead_tree": 0.3}, 0.02], [150, {"calotropis": 1.5, "boscia_shrub": 1, "cornulaca": 0.6}, 0.02],
   [4000, {"desert_panicum": 4, "dry_grass": 1}, 0.0], [10, {"log_arid": 2, "granite_boulder": 1, "varnished_boulders": 1.5}], ["sand", 0.8, "b8946a"], [0.3, "6a5444"])
st("arabian_date_oasis", "dry", "The date-palm oases of Arabia, the Gulf and southern Iran (al-Ahsa and Qatif, al-Kharj and Qassim, Liwa, al-Ain and Buraimi, the Batinah's and the Hajar's falaj villages, Basra's Shatt al-Arab, Bam, Minab and the Makran's palm groves): a dense forest of tall date palms over walled plots of alfalfa, wheat and vegetables, water channels and reeds, the desert beginning at the last wall.",
   [450, {"date_palm": 10, "khejri": 0.3, "tamarisk": 0.3}], [200, {"date_palm": 1, "calotropis": 0.2}, 0.05],
   [24000, {"hay_meadow": 3, "wheat": 1.5, "green_tussock": 1, "reeds": 0.5}, 0.3], [2, {"log_arid": 1}], ["sand", 0.6, "b08a5a"])
st("arabian_pivot_farm", "dry", "Irrigated farms of the Arabian and Jordanian deserts (Wadi as-Sirhan, al-Jawf, Tabuk, Hail, Qassim, Wadi ad-Dawasir, the Disi): green circles of wheat and alfalfa a kilometre across under centre pivots, a line of tamarisk or eucalyptus and a date palm grove at the farm buildings, bare desert between the circles.",
   [8, {"date_palm": 2, "tamarisk": 1, "eucalyptus": 0.5}, 0.02], [10, {"calotropis": 0.5, "cornulaca": 0.5}, 0.01],
   [38000, {"wheat": 4, "hay_meadow": 3, "dry_grass": 0.4}, 0.6], [1, {"road_marker": 1}], ["crop", 0.9, "a8865e"])
st("hajar_foothills", "dry", "The gravel plains and foothills of the Hajar and the Musandam (the Batinah's inland fans, al-Dhahirah, the Sharqiya's edge, Ras al Khaimah and Fujairah's hinterland): dark brown ophiolite hills and wadi fans of cobbles, Arabian acacias, ghaf and Christ's thorn spaced far apart, Sodom's apple and Euphorbia bushes, grass tufts; date gardens at the falaj villages.",
   [40, {"gum_arabic": 3, "khejri": 1.5, "balanites": 1, "umbrella_thorn": 0.4}, 0.02], [120, {"calotropis": 1, "boscia_shrub": 0.6, "cornulaca": 0.6}, 0.02],
   [1500, {"desert_panicum": 2, "dry_grass": 1}, 0.01], [30, {"varnished_boulders": 3, "basalt_rock": 1.5, "talus": 1}], ["grit", 0.9, "5e4a3e"], [0.55, "5a463a"])
st("hajar_montane", "dry", "The Hajar's high ground (the Jebel Akhdar's Saiq plateau, the Jebel Shams, the Jebel Harim; about 1500-3000 m): wild olive and Arabian juniper (the olive's and the Spanish juniper's pictures) standing apart on grey limestone, wild almond and Sideroxylon, Dodonaea bushes, the terraced villages of pomegranate, walnut and rose gardens in the gullies, sheer canyons.",
   [120, {"olive": 3, "spanish_juniper": 2, "gum_arabic": 0.6, "almond": 0.4}, 0.05], [250, {"boscia_shrub": 1.5, "juniper_scrub": 0.4, "cornulaca": 0.6}, 0.04],
   [3000, {"dry_grass": 2, "desert_panicum": 0.6}, 0.03], [90, {"limestone_floaters": 3, "limestone_karren": 1, "talus": 2}], ["grit", 0.8, "8a8070"], [0.55, KARST])
st("dhofar_fog_woodland", "some", "The monsoon woodland of Dhofar and the Mahra's escarpment (the Jebel Qara and Qamar above Salalah, the Hawf): soaked by the summer fog of the khareef, a grey-green deciduous woodland of Anogeissus (the dry tropical tree), Commiphora and fig on steep limestone slopes, a few baobabs, candelabra euphorbias on the crags, lush grass green from June to September and brown the rest of the year, camels and cattle everywhere.",
   [380, {"tropical_dry_tree": 5, "commiphora": 1.5, "candelabra_euphorbia": 0.6, "gum_arabic": 0.6, "baobab": 0.1}, 0.1], [400, {"boscia_shrub": 1.5, "commiphora": 1, "calotropis": 0.3}, 0.06],
   [16000, {"green_tussock": 3, "dry_grass": 2}, 0.3], [40, {"limestone_floaters": 2, "limestone_karren": 1, "log_dry": 1}], ["leaves", 0.5, "6a5a40"], [0.3, KARST])
st("frankincense_scrub", "dry", "The dry side of the Dhofar and Mahra mountains and the Hadramawt's wadi sides (the Nejd behind the Qara, Wadi Dawkah, the Hadramawt's escarpment): the frankincense tree (shown by the Commiphora) twisted and many-stemmed on bare limestone, Commiphora and acacia, wild date and Christ's thorn in the wadis, grass tufts.",
   [40, {"commiphora": 4, "gum_arabic": 1, "balanites": 0.6}, 0.02], [120, {"boscia_shrub": 1, "cornulaca": 1, "calotropis": 0.4}, 0.02],
   [600, {"dry_grass": 2, "desert_panicum": 1}, 0.0], [30, {"limestone_floaters": 2, "limestone_pavement": 1, "talus": 1}], ["grit", 0.9, "b0a080"], [0.55, "a09478"])
st("jol_plateau", "dry", "The jol, the high stony limestone plateaus of the Hadramawt and southern Arabia, and the gravel desert north of them toward the Empty Quarter: flat pale limestone pavement and chert to the horizon, cut by deep wadis, a dwarf shrub in a crack, nothing else.",
   [2, {"gum_arabic": 1}, 0.001], [20, {"cornulaca": 1, "karoo_bush": 0.6}, 0.0], [150, {"desert_panicum": 1, "dry_grass": 1}, 0.0],
   [10, {"limestone_pavement": 2, "limestone_floaters": 1.5, "varnished_boulders": 1, "road_marker": 0.3}], ["grit", 0.9, "c0aa84"], [0.55, "a8987c"])
st("tihama_scrub", "dry", "The Tihama, the hot coastal plain of the Red Sea below the Arabian escarpment (from Jizan to Mocha, and the Gulf of Aden's coast to Aden and Mukalla): sand and silt with doum palms, Arabian acacias and Salvadora bushes, Sodom's apple and Leptadenia, Panicum and Lasiurus tussocks, dunes near the shore.",
   [40, {"doum_palm": 2, "gum_arabic": 2, "umbrella_thorn": 0.6, "balanites": 0.6}, 0.02], [200, {"boscia_shrub": 2, "calotropis": 1.5, "ephedra": 0.4}, 0.03],
   [3000, {"desert_panicum": 3, "dry_grass": 1}, 0.02], [3, {"log_arid": 1}], ["sand", 0.9, "c8aa80"])
st("tihama_farm", "dry", "Farms of the Tihama and the Yemeni coast (Zabid, Bayt al-Faqih, Wadi Mawr, Abyan, Lahij): sorghum and pearl millet watered by the spate floods off the mountains, cotton and sesame, doum and date palms, mango and banana gardens by the wells, acacia hedges.",
   [30, {"doum_palm": 2, "date_palm": 1.5, "gum_arabic": 1, "mango_tree": 0.4}, 0.03], [30, {"calotropis": 1, "boscia_shrub": 0.6}, 0.02],
   [38000, {"sorghum": 4, "pearl_millet": 2, "cotton": 0.6, "dry_grass": 0.8}, 0.7], [1, {"log_arid": 0.5}], ["crop", 0.9, "9a7a58"])
st("yemen_highland_scrub", "dry", "The highlands of Yemen and the Asir's plateau (Sana'a's, Dhamar's and Ibb's basins, Abha's and Taif's uplands; about 1700-2800 m): black and brown volcanic hills, Arabian acacias, candelabra euphorbias and dragon trees on the crags, wild olive in the gullies, grass and thorny bushes between, terraced fields on every slope below the villages.",
   [40, {"gum_arabic": 2, "candelabra_euphorbia": 1, "olive": 0.6, "dragon_tree": 0.3, "african_juniper": 0.2}, 0.02], [300, {"boscia_shrub": 1.5, "commiphora": 1, "cornulaca": 0.6}, 0.04],
   [6000, {"dry_grass": 3, "green_tussock": 0.6}, 0.08], [40, {"basalt_rock": 2, "talus": 1.5, "limestone_floaters": 0.6}], ["grit", 0.8, "5e4e44"], [0.45, "4e443e"])
st("socotra_scrub", "dry", "Socotra: grey limestone plateaus and the granite of the Haggier, dragon's blood trees standing like opened umbrellas on the heights, the swollen desert rose and cucumber trees (the bottle tree's picture), frankincense and Commiphora, Croton bushes and grass between, white sand and dunes on the coast.",
   [60, {"dragon_tree": 3, "bottle_tree": 1.5, "commiphora": 1, "candelabra_euphorbia": 0.4}, 0.05], [300, {"commiphora": 1.5, "boscia_shrub": 1.5, "cornulaca": 1}, 0.05],
   [6000, {"dry_grass": 3, "desert_panicum": 1}, 0.08], [60, {"limestone_karren": 2, "limestone_floaters": 2, "granite_boulder": 1}], ["grit", 0.8, "a8a08c"], [0.4, KARST])

# ---------------- the Thar, the Indus and the plains of northern India ----------------
st("thar_desert", "dry", "The Thar (Jaisalmer, Barmer and Bikaner's sands, the Cholistan and Tharparkar, the Nara's edge): longitudinal and crescent dunes of pale sand, grass-covered on their flanks in a good year, khejri trees standing alone, phog (calligonum) and Leptadenia (the ephedra) bushes, Sodom's apple and ber bushes, sewan and three-awn grass, villages of round huts with thorn fences.",
   [20, {"khejri": 4, "gum_arabic": 1}, 0.04], [300, {"calligonum": 2, "ephedra": 1.5, "calotropis": 1.5, "boscia_shrub": 1}, 0.04],
   [5000, {"dry_grass": 3, "desert_panicum": 1.5, "dune_grass": 1}, 0.04], [1, {"log_arid": 1}], ["sand", 1.0, "d0ae80"])
st("thar_farm", "dry", "Farms of the Thar's edge and the Indus valley's rain-fed land (Bikaner, Jodhpur, Nagaur, Churu and Sikar, Tharparkar): pearl millet in the monsoon, mustard and gram (shown by the wheat) in winter on the sandy fields, khejri trees left standing in every field, Sodom's apple and ber bushes on the field bunds, thorn hedges.",
   [24, {"khejri": 5, "gum_arabic": 1, "neem": 0.4}, 0.04], [60, {"calotropis": 2, "boscia_shrub": 1, "calligonum": 0.4}, 0.03],
   [36000, {"pearl_millet": 4, "mustard": 1, "wheat": 0.6, "dry_grass": 1.5}, 0.7], [0.5, {"roadside_shrine": 0.5, "log_arid": 0.5}], ["sand", 0.8, "c8a878"])
st("indus_punjab_farm", "dry", "The canal country of the Indus plain and the Punjab (Punjab on both sides of the border, Haryana, the Bahawalpur and Multan doabs, upper Sindh round Sukkur and Larkana): wheat in winter, rice and cotton in summer, sugar cane, mustard yellow in February, Indian rosewood (the shisham, shown by the robinia), kikar (the gum arabic tree), neem and eucalyptus along the canals and roads, a peepal at the village well, mango gardens, mesquite on the waste ground, brick kilns. Frangipani (plumeria) by the temples and houses, near the towns only.",
   [24, {"eucalyptus": 2, "robinia": 1.5, "gum_arabic": 1.5, "neem": 1, "peepal": 0.4, "mango_tree": 0.6, "khejri": 0.3, "indian_banyan": 0.3, "plumeria": 0.2}, 0.03], [30, {"calotropis": 1, "mesquite": 1}, 0.02],
   [46000, {"wheat": 4, "rice_paddy": 2, "cotton": 1.5, "sugar_cane": 1, "mustard": 0.8, "sorghum": 0.3, "dry_grass": 0.5}, 0.88], [0.4, {"roadside_shrine": 0.3, "hay_bales": 0.3}], ["crop", 0.9, "8a7458"])
st("indus_scrub", "dry", "The uncultivated land of the Indus plain and the Thal (the Thal and Cholistan's edges, the bars between the canal colonies, upper Sindh's kachho): salty silt and sand with jand (the khejri), kikar and Salvadora, mesquite thickets spreading everywhere, Sodom's apple, tamarisk on the river's old beds, coarse grass.",
   [40, {"khejri": 2, "gum_arabic": 1.5, "mesquite": 1.5}, 0.03], [300, {"mesquite": 2, "calotropis": 1.5, "boscia_shrub": 1, "tamarisk_shrub": 0.6}, 0.04],
   [4000, {"dry_grass": 3, "desert_panicum": 1, "kans_grass": 0.3}, 0.04], [1, {"log_arid": 1}], ["clay", 0.7, "a89470"])
st("gangetic_farm", "some", "The farms of the Ganges and Yamuna plain (western and eastern Uttar Pradesh, Bihar, the Doab, Delhi's and Haryana's east): wheat in winter and rice in the monsoon, sugar cane, mustard yellow in February, small fields with earth banks, mango groves round every village, peepal and banyan at the shrine and the well, neem, palmyra, Indian rosewood and eucalyptus along the roads, bamboo clumps, brick kilns' chimneys. Rain trees (monkeypod) shade the roads and village squares and frangipani (plumeria) stands by the temples and houses, near the towns only.",
   [30, {"mango_tree": 3, "neem": 1, "peepal": 0.8, "eucalyptus": 1, "indian_banyan": 0.4, "palmyra_palm": 0.4, "robinia": 0.6, "gum_arabic": 0.4, "monkeypod": 0.3, "plumeria": 0.3}, 0.03], [40, {"bamboo": 0.6, "calotropis": 0.6, "lantana": 0.4}, 0.02],
   [46000, {"wheat": 4, "rice_paddy": 3, "sugar_cane": 1.5, "mustard": 1.2, "corn": 0.3, "green_tussock": 0.4, "kans_grass": 0.2}, 0.88], [0.4, {"roadside_shrine": 0.5, "hay_bales": 0.2}], ["crop", 0.9, "7a6448"])
st("bengal_farm", "wet", "The rice country of Bengal, the Ganges delta and the Orissa and Andhra coasts (West Bengal, Bangladesh, the Mahanadi and Godavari deltas): flooded paddies to the horizon, two or three crops a year, jute in summer, mustard in winter, every village a dark island of coconut, areca, palmyra and banana, mango, bamboo and ponds. Rain trees (monkeypod) shade the roads and village squares and frangipani (plumeria) stands by the temples and houses, near the towns only.",
   [40, {"coconut_palm": 1.5, "areca_palm": 1.5, "palmyra_palm": 1.5, "mango_tree": 1.5, "peepal": 0.3, "neem": 0.3, "indian_banyan": 0.3, "monkeypod": 0.5, "plumeria": 0.3}, 0.04], [60, {"bamboo": 1.5, "lantana": 0.4}, 0.03],
   [46000, {"rice_paddy": 6, "mustard": 0.6, "sugar_cane": 0.3, "banana": 0.4, "green_tussock": 0.3}, 0.88], E, ["mud", 0.8, "4a4434"])
st("deccan_farm", "dry", "The black cotton soil farms of the Deccan, Malwa and Saurashtra (Vidarbha, Marathwada, the Malwa plateau, the Narmada and Tapti valleys, Gujarat's plains): cotton and sorghum on the cracking black earth, soya, pigeon pea and gram (shown by the wheat), pearl millet on the lighter soils, sugar cane under the canals, neem, babul (the gum arabic tree), banyan and tamarind (the dry tropical tree) in the fields, prickly pear and euphorbia hedges, a shrine under a peepal. Rain trees (monkeypod) shade the roads and village squares and frangipani (plumeria) stands by the temples and houses, near the towns only.",
   [20, {"neem": 2, "gum_arabic": 1.5, "indian_banyan": 0.5, "tropical_dry_tree": 0.6, "mango_tree": 0.5, "palmyra_palm": 0.4, "peepal": 0.3, "monkeypod": 0.3, "plumeria": 0.3}, 0.03], [40, {"calotropis": 1, "candelabra_euphorbia": 0.5, "prickly_pear": 0.5, "lantana": 0.5, "agave": 0.3}, 0.02],
   [44000, {"cotton": 3, "sorghum": 2.5, "pearl_millet": 1, "wheat": 1, "sugar_cane": 0.8, "corn": 0.4, "dry_grass": 0.4}, 0.85], [0.4, {"roadside_shrine": 0.4, "termite_cone": 0.2}], ["crop", 0.9, REGUR])
st("red_soil_farm", "dry", "The red-soil farms of the southern and eastern Deccan and the Chota Nagpur (Karnataka's and Telangana's plateaus, Rayalaseema, Jharkhand, Chhattisgarh, Odisha's interior): rice under the village tanks, finger millet, groundnut and pulses (shown by the pearl millet and the wheat), cotton, palmyra palms and tamarinds along the bunds, mango and neem round the villages, granite boulder hills standing out of the fields. Rain trees (monkeypod) shade the roads and village squares and frangipani (plumeria) stands by the temples and houses, near the towns only.",
   [24, {"palmyra_palm": 2, "tropical_dry_tree": 1, "mango_tree": 1, "neem": 1, "indian_banyan": 0.4, "gum_arabic": 0.6, "monkeypod": 0.4, "plumeria": 0.3}, 0.03], [40, {"lantana": 0.8, "calotropis": 0.6, "agave": 0.3}, 0.02],
   [42000, {"rice_paddy": 3, "pearl_millet": 2, "cotton": 1, "sorghum": 1, "wheat": 0.5, "dry_grass": 0.6}, 0.8], [3, {"granite_boulder": 2, "granite_tor": 0.5, "roadside_shrine": 0.2}], ["crop", 0.9, "8a5a40"])
st("indian_thorn_scrub", "dry", "The thorn scrub of north-western and peninsular India (the Aravallis' west, Kutch and Saurashtra, the Deccan's rain shadow, the Mysore plateau's dry east): open grey-green thorny country, babul and other acacias (the gum arabic tree), khejri, mesquite gone wild, neem and Euphorbia, ber and Capparis bushes (the Boscia), Sodom's apple and Lantana, short grass and bare red or grey earth, termite mounds; the canopy never closes.",
   [120, {"gum_arabic": 3, "khejri": 1.5, "mesquite": 2, "neem": 0.6, "candelabra_euphorbia": 0.6, "umbrella_thorn": 0.3}, 0.05], [600, {"boscia_shrub": 2, "calotropis": 2, "mesquite": 1, "lantana": 1, "candelabra_euphorbia": 0.4}, 0.1],
   [9000, {"dry_grass": 4, "red_oat_grass": 0.6, "desert_panicum": 0.4}, 0.2], [12, {"termite_cone": 0.6, "granite_boulder": 1, "log_arid": 0.6}], ["grit", 0.7, "9a7a5a"], [0.25, "8a7460"])
st("teak_forest", "dry", "The dry deciduous forests of central and western India (the Satpura and Vindhya ranges, Gir, the Narmada and Tapti hills, Melghat, Kanha's west, the Deccan's teak country): teak with its huge leaves, bare and grey from March to June, with Anogeissus, tendu, flame of the forest and Boswellia (the dry tropical tree), clumps of bamboo, Lantana thickets, tall grass burnt every dry season, termite mounds. The Indian banyan, wild here, stands here and there over the rest: a dark dome on a few fused props, cords hanging short of the ground.",
   [420, {"teak": 5, "tropical_dry_tree": 2, "neem": 0.3, "mango_tree": 0.2, "dead_tree": 0.1, "indian_banyan": 0.15}], [500, {"bamboo": 2, "lantana": 2, "boscia_shrub": 0.4}, 0.1],
   [10000, {"dry_grass": 3, "red_oat_grass": 1, "kans_grass": 0.4}], [30, {"termite_cone": 1, "log_dry": 1, "basalt_rock": 0.6, "granite_boulder": 0.4}], ["leaves", 0.8, "7a5a3a"])
st("sal_forest", "wet", "The sal forests of eastern and central India and the Himalaya's foot (the Chota Nagpur, Simlipal, Kanha and Bastar, the Eastern Ghats' north, the Terai and Bhabar, the Siwaliks of Nepal and Uttarakhand): tall straight sal trees, the new leaves copper in spring, with Terminalia, mahua and kusum (the dry tropical tree), Lantana and climbers beneath, sal leaves deep on the ground. The Indian banyan, wild here, stands here and there over the rest: a dark dome on a few fused props, cords hanging short of the ground.",
   [520, {"sal": 8, "tropical_dry_tree": 1.5, "mango_tree": 0.2, "dead_tree": 0.1, "indian_banyan": 0.1}], [400, {"lantana": 2, "bamboo": 0.8, "wild_ginger": 0.3}, 0.1],
   [9000, {"green_tussock": 2, "dry_grass": 1, "kans_grass": 0.6}], [30, {"termite_cone": 0.6, "log_wet": 1, "log_dry": 1}], ["jungle", 0.8, "5a4430"])
st("terai_grassland", "wet", "The tall grasslands of the Terai and the Duars (Chitwan, Bardia and Shuklaphanta, Dudhwa, Corbett's chaurs, the Jaldapara): elephant grass and kans grass over head height, plumed white in autumn, burnt in spring, silk-cotton trees, khair and Indian rosewood (the kapok, the gum arabic tree and the robinia) on the river islands, sal forest at the edge.",
   [40, {"ceiba": 1.5, "gum_arabic": 1, "robinia": 1, "sal": 0.6}, 0.03], [200, {"lantana": 0.6, "tamarisk_shrub": 0.4}, 0.04],
   [30000, {"kans_grass": 4, "elephant_grass": 3, "reeds": 1}, 0.6], [4, {"log_river": 1, "termite_cone": 0.3}], ["grass", 0.9, "8a8a50"])
st("indian_river", "some", "The rivers of the Indian and Pakistani plains (the Indus, the Ganges and the Yamuna, the Chambal, the Narmada, the Godavari and the Krishna, the Mahanadi): wide sand banks and islands under kans grass and tamarisk, Indian rosewood, babul and arjun (the robinia, the gum arabic tree and the peepal) along the banks, ghats and temples at the towns. The Indian banyan, wild here, stands here and there over the rest: a dark dome on a few fused props, cords hanging short of the ground.",
   [80, {"robinia": 1.5, "gum_arabic": 1.5, "peepal": 0.6, "neem": 0.4, "eucalyptus": 0.4, "indian_banyan": 0.5}, 0.03], [600, {"tamarisk_shrub": 2, "calotropis": 0.4, "mesquite": 0.6}, 0.1],
   [16000, {"kans_grass": 4, "reeds": 1.5, "green_tussock": 1}, 0.4], [3, {"log_river": 1}], ["sand", 0.7, "c0a880"])
st("rann_salt", "dry", "The Rann of Kutch: a dead flat salt flat of grey silt and white crust, flooded in the monsoon and dry and white by winter, the wild ass's country; mesquite thickets and Salvadora on the islands (bets) and round the edge, saltwort and Suaeda on the rims.",
   E, [80, {"mesquite": 1.5, "boscia_shrub": 0.6, "saltbush": 1}, 0.02], [1200, {"samphire": 3, "dry_grass": 0.5}, 0.02],
   E, ["salt", 1.0, KAVIR])
st("indian_coast", "some", "The sandy coasts of India and Pakistan (the Konkan's and Gujarat's beaches, the Coromandel coast, Puri's and the Sundarbans' sea face, Karachi's and the Makran's beaches): wide sand beaches with goat's-foot creeper and dune grass, casuarina and coconut planted along the shore, palmyra palms behind, fishing boats drawn up.",
   [40, {"casuarina": 3, "coconut_palm": 2, "palmyra_palm": 1}, 0.02], [100, {"calotropis": 0.6, "lantana": 0.4, "mesquite": 0.4}, 0.02],
   [5000, {"dune_grass": 3, "dry_grass": 1}, 0.05], [3, {"driftwood": 2}], ["sand", 1.0, "d8c49c"])
st("konkan_farm", "wet", "Farms of India's west coast (the Konkan, Goa's and Karnataka's coast, Kerala's north): rice paddies in the monsoon on the coastal plain, coconut, areca and mango groves round the villages, cashew on the laterite hills, the Western Ghats' forest behind. Rain trees (monkeypod) shade the roads and village squares and frangipani (plumeria) stands by the temples and houses, near the towns only.",
   [40, {"coconut_palm": 3, "areca_palm": 1.5, "mango_tree": 1.5, "peepal": 0.3, "indian_banyan": 0.2, "monkeypod": 0.4, "plumeria": 0.4}, 0.05], [60, {"bamboo": 0.8, "lantana": 0.6}, 0.03],
   [42000, {"rice_paddy": 5, "green_tussock": 1, "banana": 0.3}, 0.85], [0.6, {"laterite_block": 1, "roadside_shrine": 0.3}], ["mud", 0.8, "4a3a30"])
st("ghats_rainforest", "wet", "The evergreen rain forest of the Western Ghats (Silent Valley's northern kin, the Agumbe and Kudremukh forests, Mahabaleshwar's evergreen woods, Goa's Bhagwan Mahavir): tall dipterocarps (Dipterocarpus indicus) and Calophyllum over a closed canopy, wild nutmeg and ironwood, canes, wild ginger and cardamom beneath, ferns and moss, monsoon streams.",
   [600, {"dipterocarp": 1.5, "rainforest_canopy": 5, "tropical_dry_tree": 0.6, "mango_tree": 0.3}], [800, {"wild_ginger": 2, "rattan": 1.5, "bamboo": 0.6, "tree_fern": 0.3}, 0.2],
   [10000, {"sword_fern": 2, "green_tussock": 1.5, "bracken": 0.5}], [60, {"log_wet": 3, "laterite_block": 0.6, "granite_mossy": 1}], ["jungle", 1.0, "4a3a2a"])
st("ghats_moist_forest", "wet", "The moist deciduous forests of the Western Ghats' slopes and the Konkan's hills (Dandeli, Bhadra, Radhanagari, the Sahyadri's lower slopes): teak, rosewood, Terminalia and Lagerstroemia (the dry tropical tree), bamboo thickets, Lantana, wild ginger in the damp, the trees bare for a few weeks before the monsoon, red laterite showing on the paths. The Indian banyan, wild here, stands here and there over the rest: a dark dome on a few fused props, cords hanging short of the ground.",
   [500, {"teak": 3, "tropical_dry_tree": 3, "mango_tree": 0.4, "rainforest_canopy": 0.6, "indian_banyan": 0.15}], [600, {"bamboo": 2.5, "lantana": 1.5, "wild_ginger": 0.6}, 0.12],
   [10000, {"green_tussock": 2, "dry_grass": 1.5, "red_oat_grass": 0.6}], [40, {"termite_cone": 0.6, "log_dry": 1, "laterite_block": 1}], ["jungle", 0.8, "6a4a34"])
st("deccan_plateau_rock", "dry", "The flat-topped basalt hills and laterite plateaus of the Deccan and the Ghats' crest (the Sahyadri's mesas, Kas and Panchgani's tablelands, Ajanta's and Ellora's scarps): bare black basalt steps and red laterite pavement, short grass and flowers in the monsoon, Euphorbia and a few stunted trees in the cracks.",
   [10, {"tropical_dry_tree": 1, "khejri": 0.3}, 0.01], [100, {"candelabra_euphorbia": 1, "lantana": 0.6, "boscia_shrub": 0.6}, 0.02],
   [8000, {"dry_grass": 3, "red_oat_grass": 1, "meadow_flowers": 0.3}, 0.1], [120, {"basalt_rock": 3, "basalt_heap": 1.5, "laterite_block": 1.5, "talus": 1}], ["rock", 0.8, DECCAN_BASALT], [0.5, DECCAN_BASALT])
st("sundarbans_mangrove", "wet", "The Sundarbans, the largest mangrove forest on earth (the Ganges, Brahmaputra and Meghna's sea face in India and Bangladesh): sundari trees with their breathing roots standing out of the mud, Excoecaria and Ceriops, grey Avicennia and stilt-rooted mangroves on the creek banks, nipa palm along the channels, golpata thickets, tidal creeks everywhere, the tiger's country.",
   [700, {"sundari": 5, "mangrove": 2, "red_mangrove": 1}, 0.2], [500, {"nipa_palm": 2, "mangrove": 1}, 0.1],
   [3000, {"reeds": 1, "cordgrass": 1}, 0.05], [4, {"log_river": 1}], ["mud", 1.0, "3e3a30"])
st("indian_mangrove", "wet", "The mangroves of India's and Pakistan's west and east coasts outside the Sundarbans (the Indus delta's creeks, Kutch's and the Konkan's creeks, the Godavari and Krishna deltas, Bhitarkanika): grey Avicennia and stilt-rooted Rhizophora a few metres high on tidal mud, nipa in the Godavari, mudflats with glasswort behind.",
   [500, {"mangrove": 5, "red_mangrove": 2}, 0.15], [200, {"mangrove": 1, "nipa_palm": 0.3}, 0.05],
   [1500, {"samphire": 2, "cordgrass": 0.6}, 0.05], [3, {"driftwood": 1}], ["mud", 1.0, "5a5244"])
st("bengal_river", "wet", "The great rivers of Bengal and the Brahmaputra plain (the Padma, the Hooghly, the Jamuna's chars): shifting sand and silt islands under kans grass, tamarisk scrub and reed, bamboo and areca villages on the higher chars, boats.",
   [30, {"areca_palm": 1, "coconut_palm": 1, "peepal": 0.4}, 0.02], [300, {"tamarisk_shrub": 1, "bamboo": 1}, 0.05],
   [20000, {"kans_grass": 5, "reeds": 2, "green_tussock": 1}, 0.5], [2, {"log_river": 1}], ["mud", 0.7, "6a6050"])
st("marsh_india", "wet", "The jheels and haors of the Indian plains (Keoladeo, the Gangetic oxbows, the Sundarbans' freshwater fringe, Bengal's beels): shallow lakes and swamps with reeds, wild rice and water hyacinth, babul and jamun (the gum arabic tree and the mango) on the bunds, kans grass on the edges.",
   [30, {"gum_arabic": 1, "mango_tree": 0.6, "palmyra_palm": 0.4}, 0.02], [100, {"tamarisk_shrub": 0.6}, 0.03],
   [30000, {"reeds": 4, "cattail": 1.5, "kans_grass": 1, "green_tussock": 1}, 0.6], [1, {"log_river": 1}], ["mud", 1.0, "3e3a30"])

# ---------------- the Himalaya ----------------
st("himalayan_subtropical_forest", "wet", "The subtropical broadleaf forest of the Himalaya's lower hills (Nepal's Mahabharat range and midhills, Sikkim's and Darjeeling's lower slopes, Kumaon's south): Schima and chestnut oak (shown by the evergreen oak) with sal in the valleys, chir pine on the dry ridges, alder by the streams, bamboo, wild ginger, Lantana and ferns below.",
   [520, {"evergreen_oak": 3, "sal": 2, "chir_pine": 0.6, "tropical_dry_tree": 1, "black_alder": 0.4}], [500, {"bamboo": 1.5, "wild_ginger": 1, "lantana": 1}, 0.12],
   [9000, {"green_tussock": 2, "bracken": 1, "kans_grass": 0.5, "sword_fern": 0.4}], [40, {"log_wet": 2, "granite_mossy": 1}], ["jungle", 0.8, "5a4430"])
st("chir_pine_forest", "dry", "Chir pine forest, the Himalaya's roadside pine (about 500-2000 m from the Hazara and Jammu hills through Himachal and Uttarakhand to central Nepal): tall pines with long drooping needles in bunches of three and thick, deeply plated bark, standing open on the dry south slopes, a floor of slippery fallen needles and grass burnt most springs, Lantana and wild rose below, banj oak in the cooler gullies.",
   [380, {"chir_pine": 9, "evergreen_oak": 0.4, "rhododendron_tree": 0.3, "conifer_snag": 0.2}, 0.1], [300, {"lantana": 1.5, "dog_rose": 0.6, "boscia_shrub": 0.4}, 0.05],
   [12000, {"dry_grass": 3, "green_tussock": 1.5, "red_oat_grass": 1}, 0.3], [40, {"log_conifer": 1.5, "talus": 1, "granite_boulder": 1}], ["needles", 0.9, "8a6a48"])
st("himalayan_oak_forest", "wet", "The oak and rhododendron forest of the Himalaya's middle hills (about 1500-3300 m: banj, moru and kharsu oaks, shown by the evergreen oak, from Kashmir's Pir Panjal to Nepal and Sikkim): dark evergreen oaks hung with moss and ferns, tree rhododendrons crimson from March to May, maples, a few deodars, ringal bamboo, ferns and moss on the ground.",
   [560, {"evergreen_oak": 6, "rhododendron_tree": 2.5, "deodar": 0.5, "field_maple": 0.4}], [400, {"bamboo": 0.6, "dog_rose": 0.6, "alder_thicket": 0.3, "rhododendron_scrub": 0.3}, 0.1],
   [9000, {"green_tussock": 2, "bracken": 1.5, "sword_fern": 0.6}], [50, {"log_wet": 2, "granite_mossy": 1.5}], ["leaves", 0.9, "5a4634"])
st("deodar_forest", "some", "Deodar and blue pine forest of the western Himalaya (about 1800-3200 m: Kashmir, Kishtwar, Chamba, Kullu and Shimla, Uttarakhand's Yamuna and Bhagirathi valleys, Swat and the Hazara): great deodar cedars with drooping tiers of grey-green branches, blue pine (the white pine's picture), with Pindrow fir and Morinda spruce (the silver fir and the spruce) on the shaded slopes, grass, flowers and ferns beneath.",
   [480, {"deodar": 6, "eastern_white_pine": 2, "silver_fir": 0.6, "norway_spruce": 0.6, "evergreen_oak": 0.4, "conifer_snag": 0.2}], [250, {"dog_rose": 0.6, "juniper_scrub": 0.3, "alder_thicket": 0.3}, 0.06],
   [10000, {"green_tussock": 3, "meadow_flowers": 0.6, "bracken": 0.6}], [50, {"log_conifer": 2, "granite_mossy": 1, "talus": 0.6}], ["needles", 0.9, "5a4630"])
st("himalayan_fir_birch", "some", "The Himalaya's subalpine forest and treeline (about 3000-4000 m: Gulmarg's and Sonamarg's upper slopes, Kedarnath and Valley of Flowers, Langtang, the Khumbu below Tengboche, Sikkim's Yumthang): silver fir (Abies spectabilis, the silver fir's picture) and Himalayan birch with its peeling pinkish-white bark, tree rhododendrons, then a belt of rhododendron and juniper scrub as the trees give out; flowers and tall herbs in the glades.",
   [450, {"silver_fir": 4, "himalayan_birch": 3, "rhododendron_tree": 1, "eastern_white_pine": 0.4, "conifer_snag": 0.3}], [900, {"rhododendron_scrub": 3, "juniper_scrub": 1}, 0.15],
   [14000, {"alpine_meadow": 2, "green_tussock": 2, "meadow_flowers": 1}], [80, {"log_conifer": 1.5, "talus": 1.5, "granite_mossy": 1}], ["needles", 0.8, "4e4030"])
st("himalayan_alpine_meadow", "some", "The Himalaya's alpine meadows (the bugyals and kharkas, about 3500-4800 m: Bedni and Auli, Rohtang's slopes, Gosaikunda, the Khumbu's yak pastures): short turf of sedge, grass and flowers, primulas and gentians, knee-high rhododendron and juniper scrub on the slopes, boulders and moraine, yak herders' stone huts, prayer flags on the passes of the Buddhist valleys.",
   E, [600, {"rhododendron_scrub": 3, "juniper_scrub": 2}, 0.1],
   [26000, {"alpine_meadow": 5, "meadow_flowers": 1.5, "tibetan_sedge": 1, "cushion_plant": 0.4}, 0.45],
   [160, {"talus": 3, "moraine_rubble": 2, "granite_boulder": 1.5, "prayer_flags": 0.05, "road_cairn": 0.01}], ["grass", 0.7, "6a7044"], [0.35, MORAINE])
st("himalayan_high_scree", "dry", "The Himalaya's highest ground below the ice (about 4800-5800 m: Everest's and Annapurna's moraines, the Kanchenjunga's, the Nanda Devi's and the Gangotri's): grey moraine and scree, a few cushion plants and woolly saussureas in the lee of the stones, the noble rhubarb's pale towers on the Nepalese and Sikkimese slopes, snow beds and glaciers, stone cairns and prayer flags at the passes.",
   E, [20, {"rhododendron_scrub": 1, "juniper_scrub": 0.5}, 0.0], [1500, {"cushion_plant": 3, "tibetan_sedge": 1, "noble_rhubarb": 0.2}, 0.02],
   [320, {"talus": 6, "moraine_rubble": 3, "glacial_erratic": 1.5, "snow_patch": 2, "prayer_flags": 0.03, "road_cairn": 0.006}], ["rock", 1.0, MORAINE], [0.85, MORAINE])
st("himalayan_terrace_farm", "some", "The terraced farms of the Himalaya's middle hills (Nepal's midhills, Kumaon and Garhwal, Himachal's lower valleys, Darjeeling's and Sikkim's slopes): terraces stepped up every slope, rice in the monsoon on the lower ones, maize and millet above, wheat and mustard in winter, alder and chir pine on the edges, bamboo and banana round the houses, a peepal and its stone platform where the path rests.",
   [24, {"black_alder": 1.5, "chir_pine": 0.6, "peepal": 0.3, "mango_tree": 0.3, "evergreen_oak": 0.4}, 0.03], [40, {"bamboo": 1, "lantana": 0.3, "dog_rose": 0.3}, 0.02],
   [40000, {"rice_terraces": 1.5, "corn": 2, "wheat": 1.5, "mustard": 0.8, "rice_paddy": 0.6, "green_tussock": 0.4}, 0.8], [1, {"granite_boulder": 1, "roadside_shrine": 0.2}], ["crop", 0.9, "7a5a40"])
st("kashmir_valley_farm", "some", "The farms of the Himalaya's wide valleys (the Vale of Kashmir, the Kullu and Kangra valleys, Swat, the Kathmandu valley's rim): rice paddies and mustard, maize and wheat, willows and Lombardy poplars in rows along the channels and roads, great chinar planes (the sycamore's picture) by the shrines and gardens, walnut, apple and apricot trees round the villages.",
   [30, {"lombardy_poplar": 3, "river_willow": 2, "sycamore": 1, "wild_apple": 0.8, "almond": 0.6}, 0.04], [30, {"dog_rose": 0.6, "alder_thicket": 0.3}, 0.02],
   [44000, {"rice_paddy": 2.5, "mustard": 1.5, "wheat": 1.5, "corn": 1, "hay_meadow": 1}, 0.85], [0.4, {"hay_bales": 0.3}], ["crop", 0.9, "5a4a38"])
st("himalayan_torrent", "wet", "The Himalaya's rivers (the Jhelum's and the Chenab's gorges, the Sutlej, the Beas, the Bhagirathi and the Alaknanda, Nepal's Kali Gandaki, Trishuli and Arun, the Teesta): grey glacier water roaring over boulders, alder and willow on the banks, sea buckthorn higher up, suspension bridges, cobble bars.",
   [80, {"black_alder": 2, "river_willow": 1.5, "chir_pine": 0.4}, 0.03], [1200, {"sea_buckthorn": 1.5, "creeping_willow": 2, "alder_thicket": 1}, 0.2],
   [9000, {"green_tussock": 3, "kans_grass": 0.4}, 0.25], [140, {"granite_boulder": 4, "moraine_rubble": 2, "glacial_erratic": 1, "log_river": 0.4}], ["grit", 0.9, "7a7670"], [0.55, GREY])
st("ladakh_cold_desert", "dry", "The cold desert of the Trans-Himalaya (Ladakh and Zanskar, Baltistan's high ground, Spiti and Lahaul's upper valleys, Upper Mustang and Dolpo): bare brown, grey and ochre mountains, scree fans and gravel terraces, a spiny Caragana or a tuft of ephedra and wormwood far apart, cushion plants, chortens and mani walls by the tracks, prayer flags on every pass.",
   E, [120, {"caragana": 1.5, "ephedra": 1.5, "wormwood": 1, "juniper_scrub": 0.2}, 0.03], [2500, {"cushion_plant": 2, "dry_grass": 1.5, "steppe_fescue": 1}, 0.02],
   [140, {"talus": 3, "moraine_rubble": 2, "granite_boulder": 1, "chorten": 0.01, "prayer_flags": 0.01, "road_cairn": 0.01}], ["grit", 0.9, "8a7c6a"], [0.6, MORAINE])
st("ladakh_oasis_farm", "some", "The village fields of the Trans-Himalaya (Ladakh's Indus valley, Nubra, Zanskar, Kargil, Baltistan's Skardu and Shigar, Spiti, Upper Mustang, the Tibetan border valleys): little terraced fields of barley and wheat, peas and lucerne, green against the bare mountain, walled by stone, poplars and willows in lines along the channels, apricot trees round the whitewashed houses, sea buckthorn by the stream, chortens and prayer flags at the village end.",
   [24, {"lombardy_poplar": 4, "river_willow": 2, "almond": 1.5}, 0.04], [60, {"sea_buckthorn": 1.5, "dog_rose": 0.4, "caragana": 0.3}, 0.04],
   [40000, {"wheat": 4, "hay_meadow": 1.5, "potato": 0.3, "green_tussock": 0.4}, 0.8], [3, {"moraine_rubble": 1, "chorten": 0.2, "prayer_flags": 0.2}], ["crop", 0.9, "8a7458"])

# ---------------- Tibet ----------------
st("tibetan_steppe", "dry", "The alpine steppe of the Tibetan plateau (the Changtang's south, Ngari, the lake basins of Nam Tso, Siling Tso and Pangong; about 4500-5200 m): a thin, gold-brown sward of purple feather grass and Moorcroft's sedge, short and wiry, cushion plants on the gravel, bare stony ground between, salt-rimmed turquoise lakes, wild asses and antelope; a prayer-flag cairn on the rise.",
   E, [40, {"caragana": 0.5, "wormwood": 0.5}, 0.01], [16000, {"feather_grass": 3, "tibetan_sedge": 2, "steppe_fescue": 1, "cushion_plant": 1}, 0.15],
   [30, {"talus": 1, "moraine_rubble": 1, "granite_boulder": 0.6, "prayer_flags": 0.01}], ["grass", 0.7, TIBET], [0.3, "8a8070"])
st("tibetan_meadow", "some", "The Kobresia meadows of the Tibetan plateau's wetter south and east (Yarlung's side valleys, the Nyainqêntanglha's slopes, the Himalaya's northern foot; about 4200-5200 m): a close, lawn-short turf of sedge one to four centimetres high, grazed by yaks, the turf broken into blocks and pedestals where it is overgrazed, dwarf rhododendron, juniper and shrubby cinquefoil on the slopes, yak-hair tents in summer.",
   E, [300, {"rhododendron_scrub": 1, "juniper_scrub": 1, "caragana": 0.5}, 0.03], [30000, {"tibetan_sedge": 6, "alpine_meadow": 1.5, "cushion_plant": 0.5}, 0.5],
   [40, {"talus": 1, "moraine_rubble": 1, "prayer_flags": 0.01}], ["grass", 0.8, "7a7a44"], [0.15, MORAINE])
st("tibetan_alpine_desert", "dry", "The alpine desert of the northern Tibetan plateau and the Kunlun (the Changtang's north, Aksai Chin, the Arka Tagh, Qaidam's rim; about 4800-5400 m): bare grey and red gravel plains and frost-shattered hills, a cushion plant or a tuft of needle grass every few metres, salt lakes and dry pans, no people.",
   E, [10, {"wormwood": 1}, 0.0], [3000, {"cushion_plant": 2, "steppe_fescue": 1, "feather_grass": 1}, 0.03],
   [60, {"talus": 2, "moraine_rubble": 2, "granite_boulder": 0.6, "snow_patch": 0.2}], ["grit", 0.9, "8a8070"], [0.55, "7a7468"])
st("tibetan_wet_meadow", "wet", "The wet sedge meadows and bogs of the Tibetan plateau and the Pamir (the source lakes' shores, the Yarlung's upper flats, the Alichur's and the syrts' springs): tussocks and hummocks of Kobresia sedge in standing water, green against the bare plain, pools, frost mounds.",
   E, [20, {"caragana": 0.3}, 0.0], [30000, {"tibetan_sedge": 5, "green_tussock": 2, "cottongrass_tussock": 0.4}, 0.6],
   [2, {"moraine_rubble": 1}], ["mud", 0.6, "4a4434"])
st("tibet_barley_farm", "some", "The farms of the Yarlung Tsangpo's valley and its side valleys (Shigatse, Gyantse, Lhatse, the Nyang chu): fields of highland barley and winter wheat, rape bright yellow in July (the mustard), potatoes, rows of poplars and willows along the channels and the roads, stone-walled villages with prayer flags on every roof.",
   [20, {"lombardy_poplar": 3, "river_willow": 3}, 0.03], [40, {"sea_buckthorn": 1, "caragana": 0.6}, 0.03],
   [40000, {"wheat": 5, "mustard": 1.2, "potato": 0.4, "green_tussock": 0.4}, 0.8], [2, {"moraine_rubble": 1, "prayer_flags": 0.2, "chorten": 0.1}], ["crop", 0.9, "8a7a5a"])
st("yarlung_steppe", "dry", "The arid valley steppe of the Yarlung Tsangpo and its tributaries (from Saga to Lhatse and Shigatse; about 3800-4600 m): Sophora shrubs (shown by the Caragana) and grey wormwood bushes on gravel terraces, feather grass and Pennisetum tufts, sand blown into dunes along the river's braided bed.",
   E, [300, {"caragana": 3, "wormwood": 1, "ephedra": 0.5}, 0.05], [12000, {"feather_grass": 2, "dry_grass": 2, "steppe_fescue": 1, "tibetan_sedge": 0.5}, 0.15],
   [30, {"talus": 1, "moraine_rubble": 1, "granite_boulder": 0.6, "prayer_flags": 0.01}], ["grass", 0.6, "9a8a60"], [0.35, "8a8070"])

# ---------------- groves and plains between the farms ----------------
st("village_grove_north", "some", "The groves and uncultivated corners of the northern Indian plains (the Doab's and Awadh's mango groves, the Chambal's and the Yamuna's ravines, the village commons): big old mango trees in open groves, neem, peepal and banyan by the shrine and the pond, babul and Indian rosewood on the waste, grass grazed short, Sodom's apple and Lantana.",
   [260, {"mango_tree": 5, "neem": 1.5, "peepal": 0.6, "indian_banyan": 0.4, "gum_arabic": 1, "robinia": 0.6, "palmyra_palm": 0.3}], [200, {"calotropis": 1, "lantana": 1, "mesquite": 0.6}, 0.04],
   [12000, {"dry_grass": 3, "green_tussock": 2, "kans_grass": 0.4}, 0.3], [1, {"roadside_shrine": 0.4, "log_dry": 0.6}], ["leaves", 0.6, "6a5236"])
st("bengal_village_grove", "wet", "The homestead groves and village land of Bengal and the delta (between the paddies of West Bengal and Bangladesh): a dark wall of coconut, areca and palmyra palms, mango, jackfruit and bamboo round every house and pond, water hyacinth on the ponds, grass on the bunds.",
   [400, {"areca_palm": 2, "coconut_palm": 2, "mango_tree": 2, "palmyra_palm": 1, "peepal": 0.4, "bamboo": 1, "indian_banyan": 0.3}], [300, {"bamboo": 1.5, "lantana": 0.6}, 0.05],
   [12000, {"green_tussock": 3, "reeds": 0.6, "kans_grass": 0.4}, 0.3], [1, {"log_wet": 1}], ["leaves", 0.6, "4a3e30"])
st("coastal_palm_grove", "wet", "The palm groves of India's west coast (the Konkan's, Goa's and Kanara's coastal strip, the Malabar's north): coconut palms by the thousand over red laterite and sand, areca and mango, cashew and jackfruit in the gardens, Lantana and grass between, the houses hidden under the trees.",
   [380, {"coconut_palm": 6, "areca_palm": 1.5, "mango_tree": 1, "casuarina": 0.3}], [300, {"lantana": 1, "bamboo": 0.6}, 0.05],
   [10000, {"green_tussock": 3, "dry_grass": 1}, 0.3], [2, {"laterite_block": 1, "log_wet": 0.5}], ["jungle", 0.6, "6a4a34"])
st("mesopotamian_plain", "dry", "The uncultivated alluvium of lower Mesopotamia and Khuzestan (between Baghdad and Basra, the old canal levees, the Karun's plain): flat grey-brown silt white with salt in patches, camelthorn, Prosopis farcta and saltwort, tamarisk on the old levees and canal banks, the mounds of ancient cities.",
   [6, {"turanga_poplar": 1, "date_palm": 0.6, "tamarisk": 0.6}, 0.01], [300, {"alhagi": 2, "saltbush": 1.5, "tamarisk_shrub": 1}, 0.04],
   [3000, {"dry_grass": 2, "samphire": 0.6, "reeds": 0.4}, 0.03], [2, {"log_dry": 0.5}], ["clay", 0.8, "a89a7c"])

# ---------------- the ecoregions ----------------
R = {}
def region(plain, base=None, **more):
    return dict(dict(base or {}, plain=plain), **more)

# the four ecoregions that have no land on this map (East Siberian taiga, the Maldives and Lakshadweep, Somalia's
# bushland, which only touch the box's edges in the source map) are listed so that every ecoregion has an entry

# ---- the European corner: Europe's own entries (the Balkans, the Carpathians, Ukraine and Russia's west, the Urals)
plains = {"creek": "lowland_river", "swamp": "raised_bog", "salt": "solonchak", "mangrove": "reed_fen", "coast": "pontic_coast", "sand": "pine_heath_forest"}
alps = {"open": [0.3, "carpathian_hay_meadow"], "farm": "carpathian_farm", "creek": "alpine_stream", "swamp": "raised_bog", "ice": "ice_cap"}
med = {"coast": "med_rocky_coast", "sand": "med_dunes", "creek": "med_river", "swamp": "med_lagoon", "salt": "med_lagoon", "mangrove": "med_lagoon"}
taiga = {"creek": "taiga_river", "swamp": "taiga_bog", "farm": "taiga_farm", "coast": "taiga_river", "sand": "taiga_pine", "ice": "ice_cap", "salt": "solonchak", "mangrove": "taiga_bog"}
steppe = {"creek": "steppe_balka", "swamp": "caspian_reed_delta", "salt": "solonchak", "coast": "pontic_coast", "sand": "pontic_coast", "mangrove": "caspian_reed_delta"}
R["Carpathian montane forests"] = region("beech_fir_forest", alps,
    high=[[1200, "carpathian_hay_meadow"], [1200, "montane_spruce", 0.3], [1550, "carpathian_treeline"], [1850, "balkan_alpine"], [2300, "alpine_rock"]])
R["Rodope montane mixed forests"] = region("beech_fir_forest", alps, farm="mountain_village_farm",
    high=[[1100, "balkan_pine_forest", 0.3], [1500, "balkan_alpine"], [1500, "montane_spruce", 0.3], [2050, "carpathian_treeline"], [2300, "balkan_alpine"], [2700, "alpine_rock"]])
R["Balkan mixed forests"] = {"plain": "submediterranean_oakwood", "open": [0.3, "balkan_pasture"], "farm": "balkan_farm", "creek": "lowland_river", "swamp": "reed_fen",
    "coast": "pontic_coast", "sand": "pontic_coast", "salt": "med_lagoon", "high": [[500, "carpathian_hay_meadow"], [500, "submediterranean_oakwood", 0.3], [800, "beech_fir_forest", 0.3],
    [1500, "montane_spruce", 0.3], [1700, "balkan_alpine"]]}
# on this map only Transylvania's south-eastern corner (Brașov and the Olt) is in the box: Europe's Transylvanian half, unsplit
R["Pannonian mixed forests"] = {"plain": "oak_hornbeam_forest", "open": [0.25, "carpathian_hay_meadow"], "farm": "carpathian_farm", "creek": "lowland_river", "swamp": "reed_fen",
    "high": [[700, "beech_forest", 0.3]]}
R["Central European mixed forests"] = {"split": {"lat": 48.0, "north": "Central European mixed forests, Belarus and Ukraine's west", "south": "Central European mixed forests, Moldavia and Moldova"}}
R["Central European mixed forests, Belarus and Ukraine's west"] = region("central_mixed_forest", plains, open=[0.3, "northern_pasture"], farm="central_farm", high=[[700, "montane_spruce", 0.4]])
R["Central European mixed forests, Moldavia and Moldova"] = region("oak_hornbeam_forest", plains, open=[0.3, "puszta"], farm="pannonian_farm", swamp="reed_fen",
    high=[[250, "carpathian_hay_meadow"], [250, "oak_hornbeam_forest", 0.3], [550, "beech_forest", 0.3]])
# on this map only the Russian part (and Belarus's and Lithuania's eastern edge) is in the box: Europe's Russian half, unsplit
R["Sarmatic mixed forests"] = region("sarmatic_forest", plains, open=[0.3, "northern_pasture"], farm="central_farm", creek="taiga_river")
R["Urals montane forest and taiga"] = {"split": {"lat": 55.5, "north": "Urals montane forest and taiga, the middle Urals", "south": "Urals montane forest and taiga, the Southern Urals"}}
R["Urals montane forest and taiga, the middle Urals"] = region("urals_taiga", taiga, open=[0.3, "taiga_clearing"], high=[[800, "urals_subalpine"], [800, "urals_taiga", 0.5], [1050, "fell_high"]])
R["Urals montane forest and taiga, the Southern Urals"] = {"plain": "urals_south_forest", "open": [0.3, "meadow_steppe"], "farm": "forest_steppe_farm", "creek": "taiga_river", "swamp": "reed_fen",
    "high": [[750, "urals_taiga", 0.3], [1100, "urals_subalpine"], [1300, "fell_high"]]}
R["West Siberian taiga"] = region("urals_taiga", taiga, open=[0.3, "taiga_clearing"])
R["East Siberian taiga"] = region("sayan_dark_taiga", taiga, open=[0.3, "taiga_clearing"])
# the steppe and the forest steppe; the Pontic steppe is cut at 44 E, the Volga's line, as in Europe's pack
R["Pontic steppe"] = {"split": {"lon": 44.0, "west": "Pontic steppe, Ukraine, the Don and the Kuban", "east": "Pontic steppe, the Volga, the Urals' south and the Caucasus' foothills"}}
R["Pontic steppe, Ukraine, the Don and the Kuban"] = region("meadow_steppe", steppe, dense=[0.3, "forest_steppe_oakwood"], farm="steppe_farm")
R["Pontic steppe, the Volga, the Urals' south and the Caucasus' foothills"] = region("dry_steppe", steppe, dense=[0.3, "forest_steppe_oakwood"], farm="dry_steppe_farm",
    high=[[600, "meadow_steppe"], [600, "caucasus_forest", 0.3], [1800, "east_anatolian_meadow"], [2800, "alpine_rock"]])
R["East European forest steppe"] = region("meadow_steppe", steppe, dense=[0.3, "forest_steppe_oakwood"], farm="forest_steppe_farm", swamp="reed_fen", sand="pine_heath_forest")
R["Crimean Submediterranean forest complex"] = region("submediterranean_oakwood", steppe, open=[0.3, "meadow_steppe"], farm="crimean_farm",
    high=[[600, "balkan_pine_forest", 0.3], [800, "beech_forest", 0.3], [1050, "balkan_pasture"]])
R["Kazakh forest steppe"] = region("meadow_steppe", steppe, dense=[0.15, "steppe_birch_kolki"], farm="forest_steppe_farm", swamp="reed_fen", sand="taiga_pine")
R["Kazakh steppe"] = region("dry_steppe", steppe, dense=[0.15, "steppe_birch_kolki"], farm="dry_steppe_farm")
R["Kazakh semi-desert"] = region("wormwood_semi_desert", steppe, sand="sand_desert", farm="dry_steppe_farm")
# the Kazakh uplands (Saryarka): granite hills with pine on them (Karkaraly, Bayanaul, Kokshetau)
R["Kazakh upland steppe"] = region("kazakh_upland_steppe", steppe, dense=[0.12, "granite_pine_forest"], farm="dry_steppe_farm", sand="granite_pine_forest", high=[[900, "granite_pine_forest", 0.06]])
# West Siberia's south and the Kuznetsk basin
R["Western Siberian hemiboreal forests"] = region("siberian_birch_forest", taiga, open=[0.2, "meadow_steppe"], dense=[0.65, "taiga_pine"], farm="siberian_farm", swamp="taiga_bog")
R["South Siberian forest steppe"] = region("meadow_steppe", taiga, dense=[0.3, "siberian_birch_forest"], farm="siberian_farm", swamp="reed_fen", high=[[350, "sayan_dark_taiga", 0.5]])

# ---- the Mediterranean, Anatolia, the Caucasus and the Caspian: Europe's entries, with Iran's own stands in Iran's mountains
R["Aegean and Western Turkey sclerophyllous and mixed forests"] = {"split": {"lon": 27.6, "west": "Aegean and Western Turkey sclerophyllous and mixed forests, the Aegean coast",
    "east": "Aegean and Western Turkey sclerophyllous and mixed forests, Muğla and Lycia"}}
R["Aegean and Western Turkey sclerophyllous and mixed forests, the Aegean coast"] = region("maquis", med, open=[0.15, "garrigue"], dense=[0.45, "olive_grove_country"], farm="aegean_farm",
    high=[[350, "turkish_pine_forest", 0.45], [900, "submediterranean_oakwood", 0.3], [1100, "greek_fir_forest", 0.3], [1700, "oromed_scrub"], [2300, "oromed_summit"]])
R["Aegean and Western Turkey sclerophyllous and mixed forests, Muğla and Lycia"] = region("maquis", med, open=[0.15, "garrigue"], dense=[0.45, "turkish_pine_forest"], farm="aegean_farm",
    high=[[1100, "taurus_conifer_forest", 0.3], [1900, "oromed_scrub"], [2400, "oromed_summit"]])
R["Crete Mediterranean forests"] = region("garrigue", med, dense=[0.3, "olive_grove_country"], farm="south_med_farm",
    high=[[700, "garrigue"], [700, "aleppo_pine_forest", 0.3], [1500, "oromed_scrub"], [2200, "oromed_summit"]])
R["Cyprus Mediterranean forests"] = region("maquis", med, open=[0.15, "garrigue"], dense=[0.45, "turkish_pine_forest"], farm="south_med_farm", high=[[1100, "balkan_pine_forest", 0.2]])
R["Eastern Mediterranean conifer-broadleaf forests"] = region("garrigue", med, dense=[0.3, "turkish_pine_forest"], farm="aegean_farm", high=[[1000, "taurus_conifer_forest", 0.15]])
R["Southern Anatolian montane conifer and deciduous forests"] = {"plain": "turkish_pine_forest", "open": [0.2, "garrigue"], "farm": "mountain_village_farm", "coast": "med_rocky_coast", "creek": "med_river",
    "high": [[1000, "anatolian_steppe"], [1000, "taurus_conifer_forest", 0.15], [2100, "oromed_scrub"], [2700, "oromed_summit"]]}
R["Anatolian conifer and deciduous mixed forests"] = {"plain": "submediterranean_oakwood", "open": [0.25, "anatolian_steppe"], "dense": [0.55, "balkan_pine_forest"], "farm": "anatolian_farm",
    "creek": "med_river", "high": [[1200, "balkan_pine_forest", 0.3], [1500, "greek_fir_forest", 0.4], [1900, "balkan_alpine"]]}
R["Northern Anatolian conifer and deciduous forests"] = {"plain": "anatolian_oak_woodland", "open": [0.2, "anatolian_steppe"], "dense": [0.4, "balkan_pine_forest"], "farm": "anatolian_farm",
    "creek": "med_river", "ice": "ice_cap", "high": [[1500, "greek_fir_forest", 0.4], [2000, "east_anatolian_meadow"], [2900, "alpine_rock"]]}
R["Central Anatolian steppe"] = {"plain": "anatolian_steppe", "farm": "anatolian_farm", "creek": "med_river", "salt": "solonchak", "swamp": "reed_fen"}
R["Central Anatolian steppe and woodlands"] = {"plain": "anatolian_steppe", "dense": [0.12, "anatolian_oak_woodland"], "farm": "anatolian_farm", "creek": "med_river", "salt": "solonchak",
    "rock": "badlands", "high": [[2400, "oromed_scrub"], [3100, "oromed_summit"]]}
# the Taurus' eastern end, Malatya and the Euphrates' gorges: oak woods of the Zagros kind (Brant's and Aleppo oak)
R["Eastern Anatolian deciduous forests"] = {"plain": "anatolian_steppe", "dense": [0.06, "zagros_oak_woodland"], "farm": "anatolian_farm", "creek": "med_river",
    "high": [[1800, "east_anatolian_meadow"], [2800, "alpine_rock"]]}
R["Eastern Anatolian montane steppe"] = {"plain": "anatolian_steppe", "farm": "anatolian_farm", "creek": "med_river", "salt": "solonchak", "swamp": "reed_fen", "ice": "ice_cap",
    "high": [[1900, "east_anatolian_meadow"], [3100, "alpine_rock"]]}
R["Euxine-Colchic broadleaf forests"] = {"split": {"lon": 29.3, "west": "Euxine-Colchic broadleaf forests, Istanbul's forests",
    "east": "Euxine-Colchic broadleaf forests, the Pontic coast and Colchis"}}
R["Euxine-Colchic broadleaf forests, Istanbul's forests"] = {"plain": "euxine_forest", "open": [0.35, "balkan_pasture"], "farm": "balkan_farm", "coast": "pontic_coast",
    "creek": "lowland_river", "swamp": "reed_fen"}
R["Euxine-Colchic broadleaf forests, the Pontic coast and Colchis"] = {"plain": "euxine_forest", "open": [0.35, "hazelnut_farm"], "farm": "hazelnut_farm", "coast": "pontic_coast", "creek": "alpine_stream",
    "swamp": "reed_fen", "high": [[800, "east_anatolian_meadow"], [800, "euxine_forest", 0.35], [1500, "montane_spruce", 0.3], [2100, "caucasus_birch_treeline"], [2500, "alpine_grassland"], [3100, "alpine_rock"]]}
R["Caucasus mixed forests"] = {"plain": "caucasus_forest", "open": [0.3, "balkan_pasture"], "farm": "caucasus_steppe_farm", "creek": "alpine_stream", "ice": "ice_cap", "swamp": "reed_fen",
    "high": [[1000, "east_anatolian_meadow"], [1000, "caucasus_forest", 0.3], [2000, "caucasus_birch_treeline"], [2500, "alpine_grassland"], [3100, "alpine_rock"]]}
R["Azerbaijan shrub desert and steppe"] = {"plain": "wormwood_semi_desert", "creek": "tugai", "swamp": "caspian_reed_delta", "salt": "solonchak", "sand": "pontic_coast", "coast": "pontic_coast",
    "mangrove": "caspian_reed_delta", "farm": "caucasus_steppe_farm", "high": [[600, "anatolian_steppe"], [1200, "anatolian_oak_woodland", 0.1]]}
R["Caspian Hyrcanian mixed forests"] = {"plain": "hyrcanian_forest", "open": [0.25, "hyrcanian_lowland"], "farm": "caspian_rice_farm", "coast": "pontic_coast", "swamp": "caspian_reed_delta",
    "creek": "alpine_stream", "high": [[1000, "east_anatolian_meadow"], [1000, "hyrcanian_forest", 0.25], [2600, "east_anatolian_meadow"], [3300, "alpine_rock"]]}
# the Elburz's dry southern face and the Talysh's and Golestan's backs: steppe with juniper, the thorn cushions above
R["Elburz Range forest steppe"] = {"plain": "anatolian_steppe", "dense": [0.15, "juniper_mountain_steppe"], "farm": "anatolian_farm", "creek": "med_river", "ice": "ice_cap", "rock": "badlands",
    "high": [[2800, "thorn_cushion_steppe"], [3600, "oromed_summit"]]}
# the Zagros: the dry steppe of the low foothills, the Persian oak woodland from about 900 m (thick where the map has trees,
# a grazed steppe with scattered oaks elsewhere), the thorn cushions above the oaks' limit and bare rock on the high crests
R["Zagros Mountains forest steppe"] = {"plain": "syrian_steppe", "farm": "anatolian_farm", "creek": "med_river", "salt": "solonchak", "swamp": "reed_fen", "rock": "badlands",
    "high": [[900, "zagros_oak_steppe"], [900, "zagros_oak_woodland", 0.05], [2400, "thorn_cushion_steppe"], [3400, "alpine_rock"]]}
R["Syrian xeric grasslands and shrublands"] = {"plain": "syrian_steppe", "farm": "syrian_steppe_farm", "creek": "med_river", "swamp": "reed_fen", "salt": "solonchak"}
R["Caspian lowland desert"] = {"plain": "wormwood_semi_desert", "creek": "tugai", "swamp": "caspian_reed_delta", "salt": "solonchak", "sand": "sand_desert", "farm": "dry_steppe_farm",
    "coast": "pontic_coast", "mangrove": "caspian_reed_delta"}

# ---- the Turan deserts, Iran's plateau and Afghanistan
desert = {"creek": "tugai", "swamp": "caspian_reed_delta", "salt": "solonchak", "sand": "sand_desert", "farm": "turan_cotton_farm", "coast": "pontic_coast", "mangrove": "caspian_reed_delta"}
R["Central Asian northern desert"] = region("wormwood_semi_desert", desert, rock="clay_desert", dense=[0.08, "saxaul_woodland"])
R["Central Asian southern desert"] = region("clay_desert", desert, dense=[0.08, "saxaul_woodland"])
R["Central Asian riparian woodlands"] = region("tugai", desert)
R["Kopet Dag semi-desert"] = region("clay_desert", desert, farm="oasis_farm", high=[[150, "ephemeral_steppe"]])
R["Kopet Dag woodlands and forest steppe"] = region("ephemeral_steppe", desert, farm="oasis_farm",
    high=[[600, "afghan_mountain_steppe"], [1200, "juniper_mountain_steppe"], [2500, "thorn_cushion_steppe"]])
# Badkhyz and Karabil: the pistachio savanna of the hills above the Murghab and the Tejen
R["Badghyz and Karabil semi-desert"] = region("ephemeral_steppe", desert, farm="oasis_farm", high=[[600, "pistachio_savanna"], [1500, "afghan_mountain_steppe"]])
# Iran's central basins: the Lut's floor below 600 m, the gravel plains and fans above, the mountain steppe on the ranges
R["Central Persian desert basins"] = region("lut_desert", desert, farm="oasis_farm", salt="kavir_salt", rock="badlands",
    high=[[600, "persian_desert_plain"], [1800, "afghan_mountain_steppe"], [2700, "thorn_cushion_steppe"]])
R["Kuh Rud and Eastern Iran montane woodlands"] = region("persian_desert_plain", desert, farm="oasis_farm", salt="kavir_salt", rock="badlands",
    high=[[1800, "afghan_mountain_steppe"], [2600, "thorn_cushion_steppe"]])
# Sistan, Helmand's Dasht-i Margo and the Registan: gravel plains, the red dunes, the Hamun's reeds
R["Registan-North Pakistan sandy desert"] = region("persian_desert_plain", desert, farm="oasis_farm", salt="kavir_salt", sand="registan_dunes", high=[[1100, "baluchistan_scrub"]])
iran_south = {"creek": "arabian_wadi", "salt": "gulf_sabkha", "coast": "gulf_coast", "mangrove": "red_sea_mangrove", "sand": "registan_dunes", "swamp": "caspian_reed_delta",
              "farm": "oasis_farm", "dense": [0.05, "arabian_date_oasis"]}
R["South Iran Nubo-Sindian desert and semi-desert"] = region("nubo_sindian_desert", iran_south, high=[[900, "baluchistan_scrub"]])
R["Baluchistan xeric woodlands"] = region("baluchistan_scrub", iran_south, salt="solonchak", rock="badlands",
    high=[[1800, "afghan_mountain_steppe"], [1800, "ziarat_juniper", 0.08], [3000, "afghan_alpine_meadow"]])
afghan = {"creek": "mountain_river_ca", "farm": "mountain_valley_farm", "salt": "solonchak", "swamp": "tibetan_wet_meadow", "sand": "registan_dunes", "ice": "ice_cap", "rock": "high_asia_scree"}
R["Paropamisus xeric woodlands"] = region("ephemeral_steppe", afghan, high=[[900, "pistachio_savanna"], [2000, "afghan_mountain_steppe"], [3200, "afghan_alpine_meadow"]])
R["Afghan Mountains semi-desert"] = region("afghan_mountain_steppe", afghan, high=[[3400, "afghan_alpine_meadow"]])
R["Central Afghan Mountains xeric woodlands"] = region("afghan_mountain_steppe", afghan, rock="badlands", high=[[3200, "afghan_alpine_meadow"]])
R["Ghorat-Hazarajat alpine meadow"] = region("afghan_mountain_steppe", afghan, high=[[3100, "afghan_alpine_meadow"], [4000, "high_asia_scree"]])
R["Hindu Kush alpine meadow"] = region("afghan_mountain_steppe", afghan, high=[[3000, "afghan_alpine_meadow"], [4300, "high_asia_scree"]])
# Nuristan, Kunar, Paktia and Pakistan's Kurram and Waziristan: the deodar, pine and oak forests of the eastern slopes
R["East Afghan montane conifer forests"] = region("afghan_mountain_steppe", afghan, dense=[0.05, "east_afghan_conifer"],
    high=[[2000, "east_afghan_conifer", 0.04], [3300, "afghan_alpine_meadow"], [4200, "high_asia_scree"]])
# the Sulaiman and the Toba Kakar: the juniper woods of Ziarat
R["Sulaiman Range alpine meadows"] = region("afghan_mountain_steppe", afghan, dense=[0.06, "ziarat_juniper"], high=[[2000, "ziarat_juniper", 0.04], [3000, "afghan_alpine_meadow"]])

# ---- Central Asia's mountains, the Altai and Xinjiang
mount = {"creek": "mountain_river_ca", "farm": "mountain_valley_farm", "salt": "solonchak", "swamp": "tibetan_wet_meadow", "sand": "sand_desert", "ice": "ice_cap", "rock": "high_asia_scree"}
# the loess foothills of Tashkent, Samarkand and the Fergana valley, and the western Tian Shan's ranges
R["Alai-Western Tian Shan steppe"] = region("ephemeral_steppe", mount, farm="turan_cotton_farm", creek="tugai",
    high=[[700, "tian_shan_steppe"], [1000, "pistachio_savanna", 0.03], [1300, "walnut_fruit_forest", 0.2], [1600, "juniper_archa_woodland", 0.05], [2800, "jailoo"], [3600, "high_asia_scree"]])
R["Gissaro-Alai open woodlands"] = region("ephemeral_steppe", mount, farm="turan_cotton_farm",
    high=[[900, "tian_shan_steppe"], [900, "pistachio_savanna", 0.05], [1200, "walnut_fruit_forest", 0.3], [1600, "juniper_archa_woodland", 0.05], [1600, "walnut_fruit_forest", 0.3],
          [2100, "juniper_archa_woodland", 0.05], [2800, "jailoo"], [2800, "juniper_archa_woodland", 0.05], [3600, "high_asia_scree"]])
R["Pamir alpine desert and tundra"] = region("pamir_desert", mount, high=[[4700, "high_asia_scree"]])
# the Tian Shan: cut at 74 E, the Talas Ala-Too's end (the western ranges' walnut and archa woods west of it, the spruce of the northern slopes east)
R["Tian Shan montane steppe and meadows"] = {"split": {"lon": 74.0, "west": "Tian Shan montane steppe and meadows, the Talas and Chatkal ranges",
    "east": "Tian Shan montane steppe and meadows, the central and eastern Tian Shan"}}
R["Tian Shan montane steppe and meadows, the Talas and Chatkal ranges"] = region("tian_shan_steppe", mount,
    high=[[1300, "walnut_fruit_forest", 0.2], [1700, "juniper_archa_woodland", 0.05], [2800, "jailoo"], [3400, "syrt_cold_steppe"], [3900, "high_asia_scree"]])
R["Tian Shan montane steppe and meadows, the central and eastern Tian Shan"] = region("tian_shan_steppe", mount,
    high=[[1700, "tian_shan_spruce", 0.1], [2800, "jailoo"], [3200, "syrt_cold_steppe"], [3900, "high_asia_scree"]])
R["Tian Shan montane conifer forests"] = region("tian_shan_steppe", mount, dense=[0.15, "tian_shan_spruce"],
    high=[[1500, "jailoo"], [1500, "tian_shan_spruce", 0.1], [2800, "jailoo"], [3300, "syrt_cold_steppe"], [3700, "high_asia_scree"]])
R["Tian Shan foothill arid steppe"] = region("wormwood_semi_desert", mount, farm="turan_cotton_farm", creek="tugai",
    high=[[900, "tian_shan_steppe"], [1700, "tian_shan_spruce", 0.25], [2700, "jailoo"], [3500, "syrt_cold_steppe"], [3900, "high_asia_scree"]])
R["Emin Valley steppe"] = region("dry_steppe", mount, farm="dry_steppe_farm", creek="tugai", high=[[1300, "altai_mountain_steppe"], [2200, "jailoo"]])
R["Altai steppe and semi-desert"] = region("wormwood_semi_desert", mount, farm="dry_steppe_farm", creek="tugai",
    high=[[600, "dry_steppe"], [1100, "altai_mountain_steppe"], [1600, "altai_larch_forest", 0.2]])
altai = {"creek": "mountain_river_ca", "farm": "siberian_farm", "swamp": "taiga_bog", "salt": "solonchak", "sand": "taiga_pine", "ice": "ice_cap", "rock": "high_asia_scree"}
R["Altai montane forest and forest steppe"] = region("altai_larch_forest", altai, open=[0.2, "altai_mountain_steppe"], dense=[0.6, "sayan_dark_taiga"],
    high=[[1900, "altai_treeline"], [2400, "altai_tundra"], [3000, "high_asia_scree"]])
R["Altai alpine meadow and tundra"] = region("altai_mountain_steppe", altai,
    high=[[1800, "altai_treeline"], [1800, "altai_larch_forest", 0.3], [2300, "altai_tundra"], [3000, "high_asia_scree"]])
R["Sayan montane conifer forests"] = region("sayan_dark_taiga", altai, open=[0.3, "taiga_clearing"], high=[[1500, "altai_treeline"], [1900, "altai_tundra"]])
R["Sayan alpine meadows and tundra"] = region("altai_larch_forest", altai, open=[0.2, "altai_tundra"], high=[[1800, "altai_treeline"], [2300, "altai_tundra"], [2900, "high_asia_scree"]])
R["Great Lakes Basin desert steppe"] = region("gobi_desert_steppe", altai, high=[[2600, "altai_tundra"]])
xinjiang = {"creek": "tarim_tugai", "farm": "xinjiang_oasis_farm", "salt": "solonchak", "swamp": "caspian_reed_delta", "sand": "taklamakan_erg", "ice": "ice_cap", "rock": "high_asia_scree"}
R["Junggar Basin semi-desert"] = region("junggar_desert", xinjiang, sand="saxaul_woodland", high=[[1000, "gobi_desert_steppe"], [1800, "tian_shan_steppe"]])
R["Taklimakan desert"] = region("taklamakan_edge", xinjiang, dense=[0.05, "tarim_tugai"], high=[[2000, "gobi_desert_steppe"], [3200, "pamir_desert"]])
R["Tarim Basin deciduous forests and steppe"] = region("taklamakan_edge", xinjiang, dense=[0.03, "tarim_tugai"])
R["Qaidam Basin semi-desert"] = region("gobi_desert_steppe", xinjiang, high=[[3900, "tibetan_alpine_desert"]])

# ---- Tibet, the Karakoram and the Himalaya
tibet = {"creek": "tibetan_wet_meadow", "swamp": "tibetan_wet_meadow", "salt": "solonchak", "ice": "ice_cap", "sand": "tibetan_alpine_desert", "farm": "tibet_barley_farm", "rock": "high_asia_scree"}
R["Central Tibetan Plateau alpine steppe"] = region("tibetan_steppe", tibet, high=[[5400, "tibetan_alpine_desert"]])
R["North Tibetan Plateau-Kunlun Mountains alpine desert"] = region("pamir_desert", tibet, high=[[4300, "tibetan_alpine_desert"]])
R["Tibetan Plateau alpine shrublands and meadows"] = region("tibetan_meadow", tibet)
R["Yarlung Zanbo arid steppe"] = region("yarlung_steppe", tibet, high=[[4800, "tibetan_meadow"]])
R["Karakoram-West Tibetan Plateau alpine steppe"] = region("ladakh_cold_desert", tibet, farm="ladakh_oasis_farm", creek="mountain_river_ca", high=[[5200, "high_asia_scree"]])
R["Rock and Ice"] = {"plain": "high_asia_scree", "rock": "high_asia_scree", "ice": "ice_cap"}
hima = {"creek": "himalayan_torrent", "ice": "ice_cap", "swamp": "tibetan_wet_meadow", "farm": "himalayan_terrace_farm", "salt": "solonchak", "rock": "himalayan_high_scree", "sand": "himalayan_torrent"}
R["Northwestern Himalayan alpine shrub and meadows"] = region("himalayan_alpine_meadow", hima, farm="ladakh_oasis_farm", dense=[0.25, "himalayan_fir_birch"], high=[[4700, "himalayan_high_scree"]])
R["Western Himalayan alpine shrub and meadows"] = region("himalayan_alpine_meadow", hima, farm="ladakh_oasis_farm", dense=[0.3, "himalayan_fir_birch"], high=[[4900, "himalayan_high_scree"]])
R["Eastern Himalayan alpine shrub and meadows"] = region("himalayan_alpine_meadow", hima, farm="tibet_barley_farm", dense=[0.3, "himalayan_fir_birch"], high=[[5100, "himalayan_high_scree"]])
R["Western Himalayan subalpine conifer forests"] = region("chir_pine_forest", hima, farm="kashmir_valley_farm",
    high=[[1800, "deodar_forest"], [2800, "himalayan_fir_birch"], [3600, "himalayan_alpine_meadow"], [4400, "himalayan_high_scree"]])
# cut at 76.5 E: Kashmir, Hazara and Chamba west of it (deodar, blue pine and the Kashmir valley's farms), Himachal, Uttarakhand and western Nepal east (the banj and kharsu oaks, terraced rice)
R["Western Himalayan broadleaf forests"] = {"split": {"lon": 76.5, "west": "Western Himalayan broadleaf forests, Kashmir and Hazara", "east": "Western Himalayan broadleaf forests, Himachal, Uttarakhand and western Nepal"}}
R["Western Himalayan broadleaf forests, Kashmir and Hazara"] = region("chir_pine_forest", hima, farm="kashmir_valley_farm",
    high=[[1700, "deodar_forest"], [2700, "himalayan_fir_birch"], [3500, "himalayan_alpine_meadow"], [4300, "himalayan_high_scree"]])
R["Western Himalayan broadleaf forests, Himachal, Uttarakhand and western Nepal"] = region("chir_pine_forest", hima,
    high=[[1600, "himalayan_oak_forest"], [2700, "himalayan_fir_birch"], [3500, "himalayan_alpine_meadow"], [4400, "himalayan_high_scree"]])
R["Himalayan subtropical pine forests"] = region("himalayan_subtropical_forest", hima, high=[[800, "chir_pine_forest"], [1900, "himalayan_oak_forest"]])
R["Himalayan subtropical broadleaf forests"] = region("himalayan_subtropical_forest", hima, open=[0.3, "terai_grassland"], high=[[900, "chir_pine_forest", 0.3], [1500, "himalayan_oak_forest"]])
R["Eastern Himalayan broadleaf forests"] = region("himalayan_subtropical_forest", hima,
    high=[[1500, "himalayan_oak_forest"], [2800, "himalayan_fir_birch"], [3800, "himalayan_alpine_meadow"]])
R["Eastern Himalayan subalpine conifer forests"] = region("himalayan_oak_forest", hima,
    high=[[2800, "himalayan_fir_birch"], [3900, "himalayan_alpine_meadow"], [4800, "himalayan_high_scree"]])

# ---- India and Pakistan
india = {"creek": "indian_river", "swamp": "marsh_india", "coast": "indian_coast", "sand": "indian_river", "mangrove": "indian_mangrove", "salt": "rann_salt"}
R["Aravalli west thorn scrub forests"] = region("indus_scrub", india, farm="indus_punjab_farm", sand="thar_desert", dense=[0.15, "village_grove_north"], high=[[400, "indian_thorn_scrub"]])
R["Indus Valley desert"] = region("thar_desert", india, farm="indus_punjab_farm")
R["Thar desert"] = region("thar_desert", india, farm="thar_farm", sand="thar_desert")
R["Rann of Kutch seasonal salt marsh"] = region("rann_salt", india, farm="thar_farm", high=[[10, "indian_thorn_scrub"]])
R["Indus River Delta-Arabian Sea mangroves"] = {"split": {"lon": 62.0, "west": "Indus River Delta-Arabian Sea mangroves, the Gulf and the Makran", "east": "Indus River Delta-Arabian Sea mangroves, the Indus delta and Gujarat"}}
R["Indus River Delta-Arabian Sea mangroves, the Gulf and the Makran"] = region("red_sea_mangrove", iran_south, swamp="red_sea_mangrove")
R["Indus River Delta-Arabian Sea mangroves, the Indus delta and Gujarat"] = region("indian_mangrove", india, farm="indus_punjab_farm", swamp="indian_mangrove")
# on this map 9 square km of the Indus delta's creeks near Karachi carry this name
R["South China-Vietnam subtropical evergreen forests"] = region("indian_mangrove", india, farm="indus_punjab_farm")
R["Upper Gangetic Plains moist deciduous forests"] = region("indian_thorn_scrub", india, dense=[0.3, "village_grove_north"], farm="gangetic_farm")
R["Terai-Duar savanna and grasslands"] = region("terai_grassland", india, dense=[0.45, "sal_forest"], farm="gangetic_farm")
R["Lower Gangetic Plains moist deciduous forests"] = region("bengal_village_grove", india, farm="bengal_farm", creek="bengal_river")
R["Brahmaputra Valley semi-evergreen forests"] = region("bengal_village_grove", india, farm="bengal_farm", creek="bengal_river", dense=[0.5, "sal_forest"])
R["Meghalaya subtropical forests"] = region("himalayan_subtropical_forest", india, open=[0.3, "bengal_village_grove"], farm="bengal_farm", creek="bengal_river")
R["Sundarbans freshwater swamp forests"] = region("bengal_village_grove", india, farm="bengal_farm", creek="bengal_river", mangrove="sundarbans_mangrove")
R["Sundarbans mangroves"] = region("sundarbans_mangrove", india, farm="bengal_farm", creek="bengal_river", swamp="sundarbans_mangrove", mangrove="sundarbans_mangrove", sand="indian_coast")
R["Godavari-Krishna mangroves"] = region("indian_mangrove", india, farm="bengal_farm", swamp="indian_mangrove", sand="indian_coast")
R["Orissa semi-evergreen forests"] = region("bengal_village_grove", india, farm="bengal_farm", dense=[0.5, "sal_forest"], sand="indian_coast")
R["Khathiar-Gir dry deciduous forests"] = region("indian_thorn_scrub", india, dense=[0.2, "teak_forest"], farm="deccan_farm", rock="deccan_plateau_rock")
R["Narmada Valley dry deciduous forests"] = region("indian_thorn_scrub", india, dense=[0.15, "teak_forest"], farm="deccan_farm", rock="deccan_plateau_rock")
R["Central Deccan Plateau dry deciduous forests"] = region("indian_thorn_scrub", india, dense=[0.15, "teak_forest"], farm="deccan_farm", rock="deccan_plateau_rock")
# cut at 16 N, the Krishna: the black cotton soil of Maharashtra and north Karnataka north of it, the red soils south
R["Deccan thorn scrub forests"] = {"split": {"lat": 16.0, "north": "Deccan thorn scrub forests, the black-soil Deccan", "south": "Deccan thorn scrub forests, the red-soil south"}}
R["Deccan thorn scrub forests, the black-soil Deccan"] = region("indian_thorn_scrub", india, dense=[0.2, "teak_forest"], farm="deccan_farm", rock="deccan_plateau_rock")
R["Deccan thorn scrub forests, the red-soil south"] = region("indian_thorn_scrub", india, dense=[0.2, "teak_forest"], farm="red_soil_farm", rock="deccan_plateau_rock")
R["South Deccan Plateau dry deciduous forests"] = region("indian_thorn_scrub", india, dense=[0.2, "teak_forest"], farm="red_soil_farm", rock="deccan_plateau_rock")
R["East Deccan dry-evergreen forests"] = region("indian_thorn_scrub", india, dense=[0.3, "teak_forest"], farm="red_soil_farm", sand="indian_coast")
R["East Deccan moist deciduous forests"] = region("teak_forest", india, open=[0.2, "indian_thorn_scrub"], dense=[0.5, "sal_forest"], farm="red_soil_farm", rock="deccan_plateau_rock")
R["North Deccan dry deciduous forests"] = region("sal_forest", india, open=[0.25, "indian_thorn_scrub"], farm="red_soil_farm", rock="deccan_plateau_rock")
R["Chhota-Nagpur dry deciduous forests"] = region("sal_forest", india, open=[0.25, "indian_thorn_scrub"], farm="red_soil_farm", rock="deccan_plateau_rock")
R["Malabar Coast moist forests"] = region("coastal_palm_grove", india, dense=[0.4, "ghats_moist_forest"], farm="konkan_farm", sand="indian_coast")
R["North Western Ghats moist deciduous forests"] = region("ghats_moist_forest", india, open=[0.3, "indian_thorn_scrub"], farm="konkan_farm", rock="deccan_plateau_rock")
R["North Western Ghats montane rain forests"] = region("ghats_rainforest", india, open=[0.4, "ghats_moist_forest"], farm="konkan_farm", rock="deccan_plateau_rock")
R["South Western Ghats moist deciduous forests"] = region("ghats_moist_forest", india, farm="konkan_farm")
R["South Western Ghats montane rain forests"] = region("ghats_rainforest", india, open=[0.4, "ghats_moist_forest"], farm="konkan_farm")
R["Maldives-Lakshadweep-Chagos Archipelago tropical moist forests"] = region("coastal_palm_grove", india, sand="indian_coast")

# ---- Arabia, Mesopotamia and the Gulf
arabia = {"creek": "arabian_wadi", "salt": "gulf_sabkha", "coast": "gulf_coast", "mangrove": "red_sea_mangrove", "sand": "arabian_erg", "swamp": "mesopotamian_marsh",
          "farm": "arabian_pivot_farm", "dense": [0.1, "arabian_date_oasis"]}
R["Arabian desert"] = region("arabian_gravel_plain", arabia, rock="red_sea_desert")
R["Arabian sand desert"] = region("arabian_gravel_plain", arabia)
# cut at 53 E: Qatar's and al-Hasa's gravel and sabkha west of it, Abu Dhabi's and Dubai's sand plain with ghaf trees east
R["Arabian-Persian Gulf coastal plain desert"] = {"split": {"lon": 53.0, "west": "Arabian-Persian Gulf coastal plain desert, al-Hasa, Kuwait and Qatar", "east": "Arabian-Persian Gulf coastal plain desert, the Emirates"}}
R["Arabian-Persian Gulf coastal plain desert, al-Hasa, Kuwait and Qatar"] = region("arabian_gravel_plain", arabia)
R["Arabian-Persian Gulf coastal plain desert, the Emirates"] = region("arabian_sand_plain", arabia)
R["East Arabian fog shrublands and sand desert"] = region("arabian_gravel_plain", arabia)
R["Al-Hajar foothill xeric woodlands and shrublands"] = region("hajar_foothills", arabia, high=[[1300, "hajar_montane"]])
R["Al-Hajar montane woodlands and shrublands"] = region("hajar_foothills", arabia, high=[[1300, "hajar_montane"]])
R["North Arabian desert"] = region("north_arabian_hamada", arabia, rock="harrat_basalt")
R["North Arabian highland shrublands"] = region("north_arabian_hamada", arabia, rock="harrat_basalt")
R["Mesopotamian shrub desert"] = region("north_arabian_hamada", arabia, farm="mesopotamian_farm", creek="tugai", salt="solonchak")
R["Tigris-Euphrates alluvial salt marsh"] = region("mesopotamian_plain", arabia, farm="mesopotamian_farm", creek="tugai", dense=[0.05, "arabian_date_oasis"])
R["Red Sea-Arabian Desert shrublands"] = region("red_sea_desert", arabia, rock="harrat_basalt", farm="arabian_terrace_farm", high=[[1200, "red_sea_hills_scrub"]])
R["Southwest Arabian coastal xeric shrublands"] = region("tihama_scrub", arabia, farm="tihama_farm", coast="red_sea_coast")
R["Southwest Arabian Escarpment shrublands and woodlands"] = region("tihama_scrub", arabia, farm="arabian_terrace_farm", coast="red_sea_coast",
    high=[[500, "red_sea_hills_scrub"], [1500, "yemen_highland_scrub"], [2000, "arabian_juniper", 0.02]])
R["Southwest Arabian montane woodlands and grasslands"] = region("yemen_highland_scrub", arabia, farm="arabian_terrace_farm", dense=[0.04, "arabian_juniper"], high=[[2000, "arabian_juniper", 0.02]])
R["Southwest Arabian highland xeric scrub"] = region("yemen_highland_scrub", arabia, farm="arabian_terrace_farm", rock="harrat_basalt")
# Dhofar and al-Mahra: the monsoon-fog woods on the seaward slopes between about 400 and 1100 m, the frankincense country behind and below
R["South Arabian fog woodlands, shrublands, and dune"] = region("frankincense_scrub", arabia, high=[[400, "dhofar_fog_woodland"], [1100, "frankincense_scrub"]])
R["South Arabian plains and plateau desert"] = region("jol_plateau", arabia)
R["Socotra Island xeric shrublands"] = region("socotra_scrub", arabia, sand="red_sea_coast")

# ---- Egypt, the Red Sea, Sudan and Ethiopia's north: Africa's entries
sahara = {"sand": "sahara_erg", "creek": "sahara_wadi", "salt": "sahara_salt", "farm": "desert_oasis_farm", "swamp": "mesopotamian_marsh", "dense": [0.12, "sahara_oasis"]}
reds = {"creek": "red_sea_wadi", "salt": "sahara_salt", "coast": "red_sea_coast", "mangrove": "red_sea_mangrove", "sand": "sahara_erg", "swamp": "mesopotamian_marsh"}
R["East Sahara Desert"] = region("libyan_reg", sahara, creek="hyperarid_wadi", rock="saharan_sandstone_massif")
R["South Sahara desert"] = {"split": {"lat": 20.0, "north": "South Sahara desert, the Libyan desert's south", "south": "South Sahara desert, the Sahelian edge"}}
R["South Sahara desert, the Libyan desert's south"] = region("libyan_reg", sahara, creek="hyperarid_wadi", rock="saharan_sandstone_massif")
R["South Sahara desert, the Sahelian edge"] = region("sahara_reg", sahara, sand="sahara_sand_sheet", rock="sahel_rock")
R["North Saharan Xeric Steppe and Woodland"] = region("north_saharan_reg", sahara, rock="saharan_sandstone_massif", coast="mediterranean_coast")
R["Saharan halophytics"] = region("north_saharan_reg", sahara)
R["Mediterranean dry woodlands and steppe"] = region("north_saharan_reg", sahara, farm="nile_farm", coast="mediterranean_coast", creek="nile_bank")
R["Tibesti-Jebel Uweinat montane xeric woodlands"] = region("libyan_reg", sahara, creek="guelta_wadi", rock="saharan_crystalline_massif", high=[[1800, "saharan_high_massif"]])
R["Nile Delta flooded savanna"] = region("red_sea_desert", reds, farm="nile_farm", creek="nile_bank", coast="mediterranean_coast", dense=[0.1, "sahara_oasis"], high=[[1500, "sinai_massif"]])
R["Red Sea coastal desert"] = {"split": {"lat": 26.0, "north": "Red Sea coastal desert, Sinai and the Gulf of Suez", "south": "Red Sea coastal desert, the Red Sea hills"}}
R["Red Sea coastal desert, Sinai and the Gulf of Suez"] = region("red_sea_desert", reds, farm="desert_oasis_farm", high=[[1000, "sinai_massif"]])
R["Red Sea coastal desert, the Red Sea hills"] = region("red_sea_desert", reds, farm="desert_oasis_farm", high=[[1000, "red_sea_hills_scrub"]])
R["Red Sea mangroves"] = region("red_sea_mangrove", reds, farm="tihama_farm")
R["Sahelian Acacia savanna"] = {"split": {"lat": 16.0, "north": "Sahelian Acacia savanna, the Saharan edge", "south": "Sahelian Acacia savanna, the Sahel"}}
R["Sahelian Acacia savanna, the Saharan edge"] = {"plain": "sahel_north", "sand": "sahel_dunes", "creek": "sahara_wadi", "swamp": "sahel_river", "farm": "sahel_farm", "rock": "sahel_rock", "salt": "sahara_salt", "dense": [0.12, "sahara_oasis"]}
R["Sahelian Acacia savanna, the Sahel"] = {"plain": "sahel_south", "sand": "sahel_dunes", "creek": "sahel_river", "swamp": "sahel_river", "farm": "sahel_farm", "rock": "sahel_rock", "salt": "sahara_salt", "dense": [0.25, "east_sudan_woodland"]}
R["East Sudanian savanna"] = {"plain": "east_sudan_woodland", "open": [0.12, "sudan_parkland"], "farm": "east_sudan_farm", "creek": "savanna_gallery", "swamp": "sudd_grassland", "rock": "sahel_rock",
    "high": [[1600, "ethiopian_highland_grassland"]]}
afar = {"plain": "afar_scrub", "rock": "danakil_lava", "salt": "sahara_salt", "creek": "lugga", "sand": "sahara_sand_sheet", "swamp": "papyrus_swamp", "coast": "red_sea_coast",
        "mangrove": "red_sea_mangrove", "high": [[1500, "ethiopian_highland_grassland"]]}
R["Djibouti xeric shrublands"] = dict(afar, farm="afar_farm")
R["Eritrean coastal desert"] = {"plain": "afar_scrub", "rock": "danakil_lava", "salt": "sahara_salt", "creek": "lugga", "sand": "sahara_sand_sheet", "coast": "red_sea_coast",
    "mangrove": "red_sea_mangrove", "farm": "arabian_terrace_farm", "high": [[1500, "red_sea_hills_scrub"]]}
R["Somali Acacia-Commiphora bushlands and thickets"] = {"plain": "afar_scrub", "creek": "lugga", "farm": "afar_farm", "swamp": "papyrus_swamp"}
R["Ethiopian montane grasslands and woodlands"] = {"plain": "ethiopian_highland_grassland", "dense": [0.3, "ethiopian_juniper_forest"], "farm": "ethiopian_highland_farm", "swamp": "papyrus_swamp",
    "creek": "savanna_gallery", "high": [[3200, "ethiopian_heath"], [3800, "ethiopian_afroalpine"]]}
R["Ethiopian montane moorlands"] = {"plain": "ethiopian_heath", "open": [0.06, "ethiopian_high_pasture"], "farm": "ethiopian_barley_farm", "high": [[3700, "ethiopian_afroalpine"]]}

# where a kind grows: outside its box a stand's next kind takes its place (flora.gd). Europe's and Africa's own limits
# for the kinds their stands bring, and the new ones of this box
LIMITS = {
    "olive": {"south_of": 46.0},
    "holm_oak": {"south_of": 48.8},
    "stone_pine": {"south_of": 46.0},
    "carob": {"south_of": 41.6},
    "italian_cypress": {"south_of": 46.5},
    "almond": {"south_of": 47.0},
    "prickly_pear": {"south_of": 44.0},
    "agave": {"south_of": 44.0},
    "oleander": {"south_of": 43.8},
    "phoenician_juniper": {"south_of": 45.5},
    "kermes_oak": {"south_of": 45.0},
    "mastic": {"south_of": 45.0},
    "cistus": {"south_of": 46.0},
    "rosemary": {"south_of": 46.0},
    "thyme": {"south_of": 47.0},
    "french_lavender": {"south_of": 45.0},
    "alpenrose": {"south_of": 43.4},   # the Caucasus' and the Pontic mountains' own rhododendrons; not the Carpathians
    "tamarisk": {"south_of": 51.0},   # to the Ural's and the Irtysh's steppe
    "haystack": {"north_of": 40.5, "south_of": 50.5, "west_of": 30.5},   # the Carpathians and the Balkans
    "wayside_cross": {"north_of": 36.5, "south_of": 56.5, "west_of": 28.5, "or_south_of": 50.6},   # as Europe's: Romania, Moldova's west and Ukraine's west
    "sunflower": {"south_of": 54.0},
    "rice_paddy": {"south_of": 47.8},
    "dragon_tree": {"south_of": 22.5},   # the Red Sea hills, Socotra and southern Arabia
    "candelabra_euphorbia": {"south_of": 23.0},
    "doum_palm": {"south_of": 27.6},
    "coconut_palm": {"south_of": 26.0, "east_of": 52.0},   # India's coasts and Bengal, Dhofar and Socotra; not the Red Sea's Arabian shore
    "baobab": {"north_of": 16.5, "south_of": 17.6, "east_of": 53.0, "or_south_of": 16.5},   # the Sudan's and, east of 53 E, Dhofar's few
    "oil_palm": {"south_of": 13.5, "west_of": 41.0},
    "shea": {"south_of": 14.5, "west_of": 35.0},
    "nere": {"south_of": 14.5, "west_of": 34.0},
    "kigelia": {"south_of": 16.0},
    "date_palm": {"south_of": 35.0},
    "cotton": {"south_of": 43.5},   # to Kazakhstan's Turkestan and the Syr Darya's middle course
    "achnatherum": {"east_of": 46.0},   # chiy grass: the Caspian's east, Central Asia, Xinjiang and Tibet
    "noble_rhubarb": {"east_of": 80.0, "south_of": 31.0},   # the Nepal and Sikkim Himalaya
    "rice_terraces": {"east_of": 76.0, "south_of": 32.5},   # the Himalaya's south face from Himachal east
    "prayer_flags": {"east_of": 75.8, "south_of": 36.0},   # Ladakh, Zanskar, Lahaul and Spiti, Nepal's north, Tibet
    "chorten": {"east_of": 75.8, "south_of": 36.0},
    "roadside_shrine": {"east_of": 74.6, "south_of": 32.8, "west_of": 88.6, "or_south_of": 23.6},   # India and Nepal; not Pakistan's Punjab or Sind, Bangladesh north of the Tropic
    "yurt": {"north_of": 36.8, "east_of": 50.0},   # Kazakhs, Kyrgyz, Mongols and the Pamir's herders
    "ovoo": {"north_of": 45.0, "east_of": 83.0},   # the Altai's and Mongolia's cairns
    "khejri": {"south_of": 32.0},
}

# bales and haystacks are few (Jim: the things are few): the counts written above are the field in the weeks after the cut,
# and the year round there are about two fifths of them
for stand in S.values():
    if "hay_bales" in stand["thing"][1] or "haystack" in stand["thing"][1]:
        stand["thing"][0] = round(stand["thing"][0] * 0.4, 4)

# one to so many hectares, wherever a stand names one
ONE_IN_HA = {"road_marker": 25.0, "wayside_cross": 40.0, "road_cairn": 30.0, "yurt": 150.0, "ovoo": 250.0, "chorten": 120.0, "prayer_flags": 60.0, "roadside_shrine": 60.0}
for stand in S.values():
    count, kinds = stand["thing"][0], stand["thing"][1]
    for kind, ha in ONE_IN_HA.items():
        if kind in kinds:
            others = sum(v for k, v in kinds.items() if k != kind)
            if others == 0:
                stand["thing"][0] = round(1.0 / ha, 4)
            else:
                kinds[kind] = round(others / (count * ha - 1.0), 4)   # count * share / (others + share) = 1 / ha

# a limit may only name a kind that has pictures in this pack (flora.gd): keep those the stands use
USED = {kind for s in S.values() for layer in ("tree", "shrub", "ground", "thing") for kind in s[layer][1]}
LIMITS = {kind: box for kind, box in LIMITS.items() if kind in USED}

ABOUT = open(os.path.join(HERE, 'about.txt')).read().strip()
data = {"format": 1, "about": ABOUT}
layers = json.loads(json.dumps(NA["layers"]))
layers["ground"]["follows"]["bare"] = 0.02   # bare ground stays bare (Jim's rule): the deserts' few tufts come from the stands' own numbers
data["layers"] = layers
tell = dict(NA["telling"])
tell["about"] = NA["telling"]["about"].replace(
    "ice: the surface is ice, or at least this share of the ground is under snow and ice the year round.",
    "ice: the surface is ice, or at least this share of the ground is under snow and ice the year round (the glaciers of the Caucasus, the Pamir, the Tian Shan, the Hindu Kush, the Karakoram, the Himalaya and the Kunlun).") + \
    " high_not: kinds of ground that the high steps under high_not_under_m do not change: here a bog or a marsh keeps its own stand at every height (a sedge bog on the Tibetan plateau is still a bog)." + \
    " coast_not_on: the surfaces that keep their own ground by the sea: here the sand and the dunes, so that a beach or a dune by the sea is told by the region's sand stand, not by its coast stand."
tell["high_not"] = ["swamp"]
tell["high_not_under_m"] = 7000
tell["coast_not_on"] = ["sand", "dunes"]
data["telling"] = tell
data["floors"] = {"about": "A stand's `floor` is the fine detail painted into its ground near the eye (backdrop.gdshader): [kind, how strongly 0 to 1, the colour of its things]. Kinds: sand (wind ripples and a few dark bits), clay (cracked into plates), salt (a crust in wide polygons with pale rims), litter (leaves, bark and sticks), grit (small stones), grass (short tufts), crop (stubble in drill rows), mud (standing water and peg roots), rock (jointed sheets), snow (wind-packed snow in low ridges, with blue shadows), moss (a soft mat of moss and lichen in cushions), lava (smooth lava: billows with a silver sheen, ropes and dark cracks), clinker (rubble lava: sharp blocks and cinders of the colour, close packed), needles (conifer forest: a rusty mat of fallen needles, twigs, a few cones), leaves (broadleaf forest: fallen leaves of many colours, brown, tan, rust and yellow, with sticks), jungle (tropical forest: big fallen leaves, brown and dark with a few fresh ones, and sticks). A forest floor (litter, needles, leaves, jungle) also gives far ground its leaves' colour. Jim, 2026-12-10: \"need dropped leaves as ground texture, like you did with the pebbles. use the right version of this everywhere in the world it applies\".  Jim, 2026-12-06: 'paint more fine texture detail into the terrain, region appropriate and critic checked'. The colours are Muse's reviewed ground samples where there is one (the Rub' al Khali's and the Taklamakan's sand, Gobi gravel, the Tibetan steppe, loess, the Deccan's black soil, laterite, moraine, the Kavir's salt, and Europe's chernozem, karst, scree and granite)."}
data["scarce"] = dict(NA["scarce"])
data["patchiness"] = NA["patchiness"]
data["limits"] = LIMITS
data["creeks"] = NA["creeks"]
data["stands"] = S
data["ecoregions"] = R

# write in North America's layout
def j(x): return json.dumps(x, ensure_ascii=False)
lines = ["{", '\t"format": 1,', f'\t"about": {j(ABOUT)},']
for k in ("layers", "telling", "floors", "scarce", "patchiness"):
    lines.append(f'\t"{k}": {j(data[k])},')
lines.append('\t"limits": {')
lines.append(",\n".join(f'\t\t"{k}": {j(v)}' for k, v in LIMITS.items()))
lines.append('\t},')
c = j(data["creeks"]["about"])
lines.append('\t"creeks": { "about": ' + c + ' },')
lines.append('\t"stands": {')
out = []
for name, s in S.items():
    head = f'\t\t"{name}": {{ "creeks": "{s["creeks"]}", "about": {j(s["about"])},'
    l2 = f'\t\t\t"tree": {j(s["tree"])}, "shrub": {j(s["shrub"])},'
    tail = f'\t\t\t"ground": {j(s["ground"])}, "thing": {j(s["thing"])}'
    if "stones" in s: tail += f', "stones": {j(s["stones"])}'
    tail += f', "floor": {j(s["floor"])} }}'
    out.append("\n".join([head, l2, tail]))
lines.append(",\n".join(out))
lines.append('\t},')
lines.append('\t"ecoregions": {')
lines.append(",\n".join(f'\t\t{j(k)}: {j(v)}' for k, v in R.items()))
lines.append('\t}')
lines.append('}')
text = "\n".join(lines) + "\n"
assert json.loads(text) == json.loads(json.dumps(data))
os.makedirs(os.path.dirname(OUT), exist_ok=True)
open(OUT, "w").write(text)
print("written", len(S), "stands", len(R), "regions")
