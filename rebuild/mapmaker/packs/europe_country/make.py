"""Writes Europe's what-grows-where table (game/data/maps/europe/country.json): run python3 make.py, then
check_country.py on the pack folder. Written by a helper on Africa's and South America's pattern, 2026-12-10, and
gone over by an ecology critic the same day (simulated on the map's sheets region by region: the cuts and belts that
tell olive from pine, bog from pasture, pine from spruce and bocage from wood); the reasoning is in about.txt and in
each stand's about."""
import json
import os
HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, '..', '..', '..', 'game', 'data', 'maps')
OUT = os.path.join(GAME, 'europe', 'country.json')
NA = json.load(open(os.path.join(GAME, 'north_america', 'country.json')))
S = {}
def st(name, creeks, about, tree, shrub, ground, thing, floor, stones=None):
    d = {"creeks": creeks, "about": about, "tree": tree, "shrub": shrub, "ground": ground, "thing": thing}
    if stones: d["stones"] = stones
    d["floor"] = floor
    assert name not in S, name
    S[name] = d
E = [0, {}]
# ground colours: Muse's reviewed samples (2026-12-10-europe-ground-beaches-and-names-v2.md) where there is one
CHERNOZEM = "453a34"
TERRA_ROSSA = "b65930"
KARST = "a5a29d"
SCREE = "6c6e72"
PEAT = "4a342b"
ICE_BLACK = "42444c"
GRANITE = "6e6962"
LOESS = "907d52"
HEATH_SAND = "aa8d6e"
GARRIGUE = "908d82"
BASALT = "3a3634"
GREY = "8e8a82"
MEADOW = "6f9440"
DRY = "a8946a"

# ---------------- the Arctic: Greenland, Jan Mayen, the tundra ----------------
st("ice_cap", "dry", "The ice caps and glaciers (Vatnajökull, Langjökull, Hofsjökull, Mýrdalsjökull, the Greenland ice and its outlet glaciers, the Alps', the Caucasus' and Norway's glaciers): snow and ice, a few dirty snow banks, moraine where the ice ends.",
   E, E, E,
   [30, {"snow_patch": 5, "moraine_rubble": 1.5, "talus": 0.6}], ["snow", 1.0, "c8d6e6"], [0.05, "55524e"])
st("arctic_barren", "dry", "High-Arctic barren of east Greenland's coast (Scoresby Sund, the Liverpool Land coast): frost-shattered gneiss and moraine, moss and lichen in the hollows, mats of arctic willow and a little dwarf birch, cottongrass where snowmelt stands, snow banks all summer.",
   E, [60, {"arctic_willow": 3, "dwarf_birch": 0.5}, 0.1],
   [5000, {"reindeer_lichen": 3, "tundra_heath": 3, "crowberry": 1, "cottongrass_tussock": 0.6, "green_tussock": 1}, 0.2],
   [180, {"talus": 4, "moraine_rubble": 3, "glacial_erratic": 2, "granite_sheet": 1.5, "snow_patch": 2}], ["moss", 0.7, "5a5a44"], [0.6, "6a6660"])
st("jan_mayen", "dry", "Jan Mayen and the high volcanic north: black lava and cinders under the Beerenberg's ice, grey woolly moss over the old flows, a few tufts of grass and lichen, driftwood from Siberia on the beaches.",
   E, [10, {"arctic_willow": 1}, 0.0],
   [8000, {"moss_carpet": 5, "reindeer_lichen": 1, "green_tussock": 1, "tundra_heath": 0.5}, 0.2],
   [160, {"lava_aa": 4, "basalt_rock": 2, "basalt_heap": 1, "snow_patch": 1.5, "driftwood": 0.5}], ["clinker", 0.9, "2e2a28"], [0.5, BASALT])
st("shrub_tundra", "wet", "Low shrub tundra of the Kola Peninsula's north, Kanin, the Malozemelskaya and Bolshezemelskaya tundras and the Pechora: knee-high dwarf birch and willow scrub over a carpet of crowberry, lichen, cloudberry and moss, cottongrass in every hollow, no trees at all; granite and erratics on Kola, flat clay and peat further east.",
   E, [1400, {"dwarf_birch": 5, "arctic_willow": 2, "alder_thicket": 0.3}, 0.25],
   [22000, {"crowberry": 3, "tundra_heath": 3, "reindeer_lichen": 3, "cottongrass_tussock": 1.5, "lingonberry": 1, "green_tussock": 1}, 0.5],
   [20, {"glacial_erratic": 3, "granite_mossy": 1, "snow_patch": 0.3}], ["moss", 0.9, "6a6a44"])
st("forest_tundra", "wet", "Forest tundra, the edge of the trees: open stands of low crooked mountain birch and spruce (the Siberian spruce in the east) and a little Scots pine on sand, far apart over a lichen and crowberry heath with dwarf birch, the trees thinning out toward the tundra.",
   [160, {"mountain_birch": 4, "norway_spruce": 2, "scots_pine": 0.6, "conifer_snag": 0.3}, 0.15],
   [900, {"dwarf_birch": 4, "arctic_willow": 1.5, "dwarf_juniper": 0.6}, 0.25],
   [20000, {"reindeer_lichen": 4, "crowberry": 3, "bilberry": 1, "lingonberry": 1, "cottongrass_tussock": 0.6, "tundra_heath": 1}, 0.5],
   [25, {"glacial_erratic": 2, "log_boreal": 1, "granite_mossy": 0.6}], ["moss", 0.8, "7a7656"])
st("tundra_bog", "wet", "Palsa and polygon mires of the tundra and the forest tundra: frozen peat mounds and wet sedge and cottongrass hollows, sphagnum, dwarf birch and cloudberry on the hummocks.",
   E, [500, {"dwarf_birch": 4, "arctic_willow": 2}, 0.15],
   [26000, {"cottongrass_tussock": 5, "sphagnum_bog": 3, "green_tussock": 2, "crowberry": 1}, 0.6],
   [2, {"glacial_erratic": 1}], ["moss", 1.0, "6a6040"])
st("arctic_coast", "dry", "The Arctic and White Sea shore: lyme grass on the sand and shingle, salt-marsh turf and sea-plantain in the bays, silvery drifted logs from the Russian rivers, granite skerries on Kola.",
   E, [40, {"arctic_willow": 1, "dwarf_birch": 0.4}, 0.05],
   [8000, {"lyme_grass": 3, "green_tussock": 3, "crowberry": 1, "tundra_heath": 1}, 0.3],
   [20, {"driftwood": 4, "granite_sheet": 1, "glacial_erratic": 1}], ["sand", 0.7, "9a9080"], [0.3, GREY])

# ---------------- the fells: Norway, Lapland, the Urals ----------------
st("fell_birch", "some", "The mountain birch belt of the Scandes and Lapland: crooked, many-stemmed birches 2-6 m high in an open park, heather, crowberry, bilberry and pale reindeer lichen between the trunks, dwarf birch and juniper, a few rowans; the birch thins and shrinks upward and stops.",
   [450, {"mountain_birch": 9, "rowan": 0.4, "scots_pine": 0.3, "conifer_snag": 0.1}, 0.2],
   [900, {"dwarf_birch": 3, "dwarf_juniper": 1, "arctic_willow": 0.6, "alder_thicket": 0.3}, 0.2],
   [16000, {"crowberry": 3, "bilberry": 2, "reindeer_lichen": 2.5, "heather": 1.5, "green_tussock": 1.5, "lingonberry": 1}, 0.4],
   [60, {"glacial_erratic": 2, "granite_mossy": 2, "log_boreal": 1, "road_cairn": 0.02}], ["moss", 0.8, "6a6a44"])
st("fell_heath", "some", "The low-alpine heath of the fells above the birch (Hardangervidda, the Dovrefjell, the Finnmarksvidda, the Lapland fells): an ankle-high carpet of crowberry, dwarf birch, lichen and Arctic heather, mountain avens on lime, willow in the wet hollows, bare gneiss and boulders, cairns marking the paths.",
   [3, {"mountain_birch": 1}, 0.0], [500, {"dwarf_birch": 4, "arctic_willow": 1.5, "dwarf_juniper": 0.8}, 0.2],
   [18000, {"reindeer_lichen": 3, "crowberry": 3, "tundra_heath": 3, "bilberry": 1, "cottongrass_tussock": 0.4, "green_tussock": 1.5}, 0.4],
   [120, {"glacial_erratic": 3, "granite_boulder": 2, "talus": 1.5, "granite_sheet": 1.5, "snow_patch": 0.6, "road_cairn": 0.03}], ["moss", 0.9, "7a7656"], [0.25, GRANITE])
st("fell_high", "dry", "The middle and high alpine of the Scandes and the Urals (Jotunheimen, Kebnekaise, Sarek, the Khibiny's and the Urals' stone fields): boulder fields and frost-sorted gravel, moss and lichen in patches, a few grass tufts, snow beds lying into August.",
   E, [20, {"arctic_willow": 1}, 0.0],
   [4000, {"reindeer_lichen": 3, "tundra_heath": 2, "green_tussock": 1, "moss_carpet": 0.5}, 0.1],
   [260, {"talus": 5, "moraine_rubble": 3, "glacial_erratic": 2, "granite_boulder": 1.5, "snow_patch": 2.5, "road_cairn": 0.01}], ["rock", 0.9, "5e5a56"], [0.8, SCREE])
st("fell_bog", "wet", "Fell and Lapland mires (the aapa mires, the Hardangervidda's bogs): string bogs of sedge, cottongrass and sphagnum with dwarf birch and cloudberry on the ridges, pools between.",
   [10, {"mountain_birch": 2, "scots_pine": 0.5}, 0.0], [500, {"dwarf_birch": 4, "arctic_willow": 2}, 0.15],
   [26000, {"cottongrass_tussock": 4, "sphagnum_bog": 4, "green_tussock": 3, "crowberry": 0.6}, 0.6],
   [2, {"glacial_erratic": 1}], ["moss", 1.0, "6a6040"])
st("fell_stream", "wet", "Fell streams and glacial rivers: willow scrub, dwarf birch and mountain birch along the banks, braided gravel bars and boulders, sedge and grass.",
   [60, {"mountain_birch": 4, "rowan": 0.3}, 0.05], [1600, {"arctic_willow": 4, "dwarf_birch": 2, "alder_thicket": 1}, 0.3],
   [9000, {"green_tussock": 3, "crowberry": 1, "cottongrass_tussock": 1, "fireweed": 0.4}, 0.3],
   [80, {"glacial_erratic": 2, "moraine_rubble": 2, "granite_boulder": 1, "log_boreal": 0.3}], ["grit", 0.8, "6a6660"], [0.4, GREY])
st("norwegian_coast", "some", "The outer coast of Norway and the Swedish west coast (the skerries, Lofoten's and Vesterålen's shores, the strandflat): bare ice-scoured gneiss, heather and crowberry heath grazed for centuries, wind-cut birch and rowan scrub in the clefts, white shell-sand beaches, seaweed and drifted logs.",
   [30, {"mountain_birch": 3, "rowan": 1, "scots_pine": 0.4}, 0.02], [300, {"dwarf_juniper": 1.5, "dwarf_birch": 1, "arctic_willow": 0.6}, 0.08],
   [20000, {"heather": 3, "crowberry": 2, "green_tussock": 3, "bell_heather": 0.5, "lyme_grass": 0.6}, 0.4],
   [60, {"granite_sheet": 3, "granite_boulder": 1.5, "glacial_erratic": 1, "driftwood": 1}], ["grass", 0.8, "6f8a48"], [0.3, GRANITE])
st("fjord_forest", "wet", "The fjord coast's forest (Sogn, Nordfjord, Lofoten's sheltered side, Trøndelag): Scots pine on the rock knolls, birch, aspen, rowan, grey alder and hazel on the steep wet slopes, spruce at its north-western edge, dark blocks of planted spruce and Sitka; moss and fern below.",
   [520, {"scots_pine": 4, "silver_birch": 3, "mountain_birch": 1, "aspen": 1, "rowan": 0.6, "norway_spruce": 1.5, "sitka_spruce": 0.6, "conifer_snag": 0.2}],
   [400, {"hazel": 1.5, "alder_thicket": 1.5, "dwarf_juniper": 1}, 0.15],
   [9000, {"bilberry": 3, "heather": 2, "bracken": 1.5, "green_tussock": 1.5, "lingonberry": 1}],
   [90, {"granite_mossy": 3, "log_conifer": 1.5, "glacial_erratic": 1, "talus": 1}], ["needles", 0.8, "4a3e2c"])
st("fjord_farm", "some", "Farms of the fjords and the Norwegian and northern Swedish valleys: hay meadow and pasture cut each summer, the grass wrapped in white plastic bales, a little barley and potatoes, birch and rowan by the farmsteads, lupins on the verges.",
   [12, {"silver_birch": 2, "rowan": 1, "mountain_birch": 1, "aspen": 0.5}, 0.03], [40, {"alder_thicket": 1, "dog_rose": 0.4}, 0.04],
   [40000, {"hay_meadow": 5, "pasture": 3, "wheat": 1, "potato": 0.4, "lupine": 0.3, "meadow_flowers": 0.5}, 0.85],
   [0.8, {"hay_bales": 1, "glacial_erratic": 0.3}], ["grass", 1.0, MEADOW])

# ---------------- the taiga ----------------
st("taiga_spruce", "wet", "Spruce taiga on the moister, richer ground and in the closest forest (Finland, Karelia, the Dvina and Pechora basins, Sweden's Norrland; most of the Russian taiga): a dark wall of Norway spruce (the Siberian spruce east of the White Sea, drawn the same), Scots pine on the drier knolls, silver and downy birch and aspen in the gaps, rowan under them; bilberry and feather moss carpet the floor, wood ants' mounds, fallen trunks.",
   [700, {"norway_spruce": 6, "scots_pine": 2, "silver_birch": 1.8, "aspen": 0.6, "rowan": 0.3, "conifer_snag": 0.3}],
   [250, {"rowan": 0.6, "dwarf_juniper": 0.6, "alder_thicket": 0.6}, 0.1],
   [12000, {"bilberry": 5, "lingonberry": 2, "green_tussock": 1, "reindeer_lichen": 0.4, "fireweed": 0.2}],
   [90, {"log_boreal": 4, "log_conifer": 1, "ant_mound": 0.8, "glacial_erratic": 1.5, "granite_mossy": 1}], ["needles", 0.8, "4a3e2c"])
st("taiga_pine", "some", "Pine taiga on the drier and thinner ground, sand, eskers and rock (the Lapland heaths, the Bothnian eskers, the Karelian ridges, most of Finland's and Sweden's forest, where pine is the commonest tree): tall orange-barked Scots pine, more open than the spruce, a few birches and spruces among them, over a floor of lingonberry, heather, crowberry and bilberry with pale reindeer lichen on the driest knolls, granite boulders.",
   [480, {"scots_pine": 7, "silver_birch": 1.2, "norway_spruce": 1.2, "conifer_snag": 0.4}, 0.2],
   [150, {"dwarf_juniper": 1, "dwarf_birch": 0.4}, 0.1],
   [16000, {"lingonberry": 3, "reindeer_lichen": 2.5, "heather": 2, "crowberry": 1.5, "bilberry": 2}, 0.4],
   [70, {"glacial_erratic": 2, "granite_mossy": 1.5, "granite_sheet": 1, "log_boreal": 1, "ant_mound": 0.5}], ["moss", 0.7, "9a9478"])
st("taiga_north", "wet", "Northern taiga (Lapland, the Kola's south, Arkhangelsk and the Komi north): low, thin pine (most of it in Lapland) and spruce (most of it east of the White Sea) far apart, birch thickening toward the forest's edge, lichen and crowberry under them, bogs everywhere between.",
   [380, {"scots_pine": 3.5, "norway_spruce": 3.5, "mountain_birch": 1.5, "silver_birch": 1, "conifer_snag": 0.5}, 0.15],
   [500, {"dwarf_birch": 2, "dwarf_juniper": 0.6, "arctic_willow": 0.5}, 0.15],
   [16000, {"reindeer_lichen": 3, "crowberry": 2, "bilberry": 2, "lingonberry": 1.5, "cottongrass_tussock": 0.4}, 0.4],
   [50, {"glacial_erratic": 2, "log_boreal": 2, "ant_mound": 0.3, "granite_mossy": 1}], ["moss", 0.8, "7a7656"])
st("taiga_clearing", "some", "Felled and burnt taiga growing back, and the cleared ground round the villages: a thicket of young birch, aspen and pine among stumps and slash, fireweed blazing pink, raspberry and grass, a few seed pines left standing.",
   [200, {"silver_birch": 4, "aspen": 2, "scots_pine": 1.5, "norway_spruce": 1, "conifer_snag": 0.4}, 0.1],
   [900, {"silver_birch": 2, "rowan": 0.6, "dwarf_juniper": 0.6, "alder_thicket": 1}, 0.2],
   [22000, {"fireweed": 4, "green_tussock": 4, "bilberry": 1, "lingonberry": 1, "bracken": 0.5}, 0.5],
   [80, {"log_boreal": 5, "dead_tree": 0.5, "glacial_erratic": 1.5}], ["leaves", 0.7, "5a4a34"])
st("taiga_bog", "wet", "The taiga's raised bogs and fens (Finland's suo, the Vasyugan's western cousins in Russia, Sweden's myrar): open sphagnum lawns and hummocks with heather, cottongrass and cranberry, stunted Scots pine and birch dotted over them, pools and wet sedge flarks.",
   [90, {"scots_pine": 5, "silver_birch": 1.5, "dead_tree": 0.3}, 0.1], [700, {"dwarf_birch": 3, "dwarf_juniper": 0.3}, 0.15],
   [26000, {"sphagnum_bog": 5, "cottongrass_tussock": 3, "heather": 1.5, "green_tussock": 1.5, "crowberry": 0.6}, 0.6],
   [3, {"log_boreal": 1, "beaver_lodge": 0.1}], ["moss", 1.0, "6a6040"])
st("taiga_river", "wet", "Rivers and lake shores of the taiga: grey alder and willow thickets, black alder in the south, birch and spruce leaning over the water, reeds and sedge in the bays, beaver dams and lodges, logs washed up.",
   [260, {"silver_birch": 3, "black_alder": 2, "norway_spruce": 2, "river_willow": 1.5, "aspen": 0.6}, 0.1],
   [1500, {"alder_thicket": 4, "arctic_willow": 1, "creeping_willow": 1}, 0.3],
   [14000, {"reeds": 2, "green_tussock": 3, "cattail": 0.5, "fireweed": 0.5}, 0.4],
   [12, {"log_river": 3, "beaver_lodge": 0.3, "glacial_erratic": 1}], ["mud", 0.6, "3a3028"])
st("taiga_farm", "some", "Farms of the taiga (Finland, Karelia, the Russian north, Norrland): hay and pasture with white-wrapped silage bales, barley and oats, potatoes, birches and rowans by the houses and along the field ditches, lupins on the verges, the forest close round.",
   [14, {"silver_birch": 4, "rowan": 1, "aspen": 0.6, "norway_spruce": 0.5}, 0.03], [40, {"alder_thicket": 1, "arctic_willow": 0.5}, 0.04],
   [40000, {"hay_meadow": 4, "wheat": 2.5, "pasture": 2, "potato": 0.4, "rapeseed": 0.2, "lupine": 0.2, "fireweed": 0.2}, 0.85],
   [0.8, {"hay_bales": 1, "glacial_erratic": 0.3}], ["crop", 0.9, "5a4a34"])
st("bothnian_coast", "some", "The Baltic's rocky northern shores (the Bothnian and Finnish skerries, the Stockholm and Turku archipelagos): ice-smoothed granite, wind-bent pine and juniper, sea buckthorn on the shingle, alder, reeds in the sheltered bays.",
   [140, {"scots_pine": 5, "silver_birch": 1, "black_alder": 1, "rowan": 0.4}, 0.05], [600, {"dwarf_juniper": 3, "sea_buckthorn": 2, "alder_thicket": 1}, 0.15],
   [14000, {"green_tussock": 3, "heather": 2, "crowberry": 1, "reeds": 1, "lingonberry": 1}, 0.3],
   [60, {"granite_sheet": 3, "glacial_erratic": 2, "granite_boulder": 1, "driftwood": 0.5}], ["grit", 0.7, GRANITE], [0.3, GRANITE])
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

# ---------------- Iceland and the Faroes ----------------
st("iceland_moss_lava", "dry", "Iceland's lava fields under moss (Eldhraun, the Reykjanes and Hellisheiði flows, Skaftáreldahraun): rubbly black lava completely upholstered in a soft grey-green pillow of woolly fringe-moss, crowberry flecks in it, nothing above ankle height.",
   E, [30, {"arctic_willow": 1, "dwarf_birch": 0.4}, 0.0],
   [14000, {"moss_carpet": 8, "crowberry": 0.6, "green_tussock": 0.4}, 0.4],
   [120, {"lava_aa": 4, "lava_pahoehoe": 1.5, "basalt_heap": 1}], ["moss", 1.0, "6a7050"], [0.3, ICE_BLACK])
st("iceland_heath", "some", "Iceland's lowland heath and grazed hill pasture: a rumpled carpet of crowberry, dwarf birch, heather, bilberry and willow, grass and moss, sheep everywhere, purple sheets of Nootka lupin on the verges and eroded flats, basalt boulders.",
   [3, {"mountain_birch": 1}, 0.0], [500, {"dwarf_birch": 3, "arctic_willow": 2}, 0.2],
   [24000, {"green_tussock": 3, "crowberry": 3, "moss_carpet": 1.5, "heather": 1, "bilberry": 1, "tundra_heath": 1, "lupine": 1}, 0.12],
   [60, {"basalt_rock": 3, "glacial_erratic": 1, "basalt_heap": 0.6}], ["moss", 0.8, "6a7050"], [0.25, ICE_BLACK])
st("iceland_birch", "some", "Iceland's birch woods and scrub (Hallormsstaður, Vaglaskógur, Þórsmörk, Ásbyrgi): crooked downy birch 2-5 m in thickets, rowan here and there, willow, crowberry and bilberry below; where the trees stand thick they are often planted Sitka spruce and lodgepole pine blocks behind fences.",
   [500, {"mountain_birch": 9, "rowan": 0.5, "sitka_spruce": 0.6, "lodgepole_pine": 0.6}, 0.2], [800, {"arctic_willow": 2, "dwarf_birch": 1.5, "dwarf_juniper": 0.6}, 0.2],
   [16000, {"bilberry": 2, "crowberry": 2, "green_tussock": 3, "moss_carpet": 1, "lupine": 0.4}, 0.4],
   [40, {"basalt_rock": 2, "log_wet": 0.4}], ["moss", 0.8, "5a6a40"])
st("iceland_highland", "dry", "The Icelandic highland desert (Sprengisandur, Kjölur, Ódáðahraun's edges, the Fjallabak): grey and black gravel and pumice, scattered moss cushions, thrift and grass tufts, snow banks, cairns along the old routes; where the land cover says the highland is grown over (the heaths and wet meadows of Arnarvatnsheiði, Eyvindarstaðaheiði and Þjórsárver) the moss, heath and grass close up.",
   E, [8, {"arctic_willow": 1}, 0.0], [4000, {"moss_carpet": 2, "green_tussock": 1.5, "tundra_heath": 1.2, "crowberry": 0.4}, 0.04],
   [140, {"basalt_rock": 3, "moraine_rubble": 2, "talus": 1, "lava_aa": 1, "snow_patch": 1, "road_cairn": 0.03}], ["grit", 0.9, "4a4a4c"], [0.6, ICE_BLACK])
st("iceland_sandur", "dry", "The black outwash sands (Skeiðarársandur, Mýrdalssandur, Reynisfjara's beaches): black volcanic sand and gravel flats from the glacier rivers, lyme grass on low dunes, moss and lupine creeping in at the edges.",
   E, E, [800, {"lyme_grass": 3, "moss_carpet": 1, "lupine": 0.6}, 0.0],
   [8, {"basalt_rock": 1, "driftwood": 0.5, "moraine_rubble": 0.5}], ["sand", 1.0, "2a2a2e"])
st("iceland_mire", "wet", "Icelandic mires and the wet hay land: sedge and cottongrass fens, crowberry and dwarf birch on hummocks, drainage ditches cut through them.",
   E, [300, {"arctic_willow": 2, "dwarf_birch": 2}, 0.1],
   [26000, {"cottongrass_tussock": 4, "green_tussock": 4, "sphagnum_bog": 1, "crowberry": 0.5}, 0.6], [1, {"basalt_rock": 1}], ["moss", 1.0, "5a6040"])
st("iceland_farm", "some", "Icelandic and Faroese farms: smooth hayfields mown two or three times a summer, the hay in white-wrapped round bales lined up at the field edge, sheep pasture, shelter belts of planted Sitka spruce and lodgepole pine and birch by the farmhouse, lupins on the verges.",
   [10, {"sitka_spruce": 2, "lodgepole_pine": 1, "mountain_birch": 2, "rowan": 0.4}, 0.02], [30, {"arctic_willow": 1}, 0.03],
   [40000, {"hay_meadow": 6, "pasture": 3, "lupine": 0.3, "wheat": 0.2}, 0.85],
   [1.2, {"hay_bales": 1, "basalt_rock": 0.2}], ["grass", 1.0, MEADOW])
st("iceland_coast", "some", "Iceland's and the Faroes' coasts: black basalt cliffs and stacks, boulder beaches, lyme grass and thrift, grass grazed short, driftwood.",
   E, [20, {"arctic_willow": 1}, 0.0], [12000, {"green_tussock": 4, "lyme_grass": 2, "moss_carpet": 1, "crowberry": 0.5}, 0.3],
   [70, {"basalt_rock": 3, "basalt_heap": 1.5, "driftwood": 1}], ["grit", 0.8, ICE_BLACK], [0.4, ICE_BLACK])
st("faroe_grassland", "some", "The Faroes and the wettest Atlantic headlands: steep basalt slopes of short sheep-grazed grass and moss, terraced by the lava beds, heather and crowberry on the tops, no trees at all.",
   E, [20, {"arctic_willow": 1}, 0.0], [30000, {"green_tussock": 6, "crowberry": 1, "heather": 1, "moss_carpet": 0.6, "meadow_flowers": 0.3}, 0.6],
   [80, {"basalt_rock": 3, "talus": 1.5, "basalt_heap": 1}], ["grass", 0.9, "5f7a3c"], [0.3, BASALT])

# ---------------- the British Isles and the Atlantic moors ----------------
st("blanket_bog", "wet", "Blanket bog of the Flow Country, Lewis, Connemara, the Pennines and the Irish midlands' bogs: dark peat under sphagnum lawns and pools, cottongrass, deer grass and heather, bleached purple moor grass, nothing standing above the knee but turf banks and the odd planted conifer block.",
   [6, {"sitka_spruce": 2, "lodgepole_pine": 1, "scots_pine": 0.5}, 0.0], [60, {"dwarf_birch": 0.3, "creeping_willow": 0.4, "gorse": 0.2}, 0.02],
   [30000, {"sphagnum_bog": 4, "heather": 3, "cottongrass_tussock": 2, "purple_moor_grass": 2, "bell_heather": 0.6}, 0.6],
   [4, {"glacial_erratic": 1, "granite_mossy": 0.5}], ["moss", 1.0, PEAT])
st("atlantic_rough_grazing", "wet", "The rough grazing of the far Atlantic west (the crofts of Lewis, Harris and the Uists, Wester Ross and Sutherland's coast, Donegal, Mayo and the Kerry peninsulas): wet, rushy sheep grass in small enclosures and on the common grazings, heather and moor grass on every knoll, sphagnum and cottongrass in the hollows, a wind-bent sycamore or a hawthorn by the croft house, lazybed ridges, stone dykes and grey boulders.",
   [2, {"sycamore": 1, "hawthorn": 1, "rowan": 0.5}, 0.0], [60, {"gorse": 1, "creeping_willow": 0.6, "hawthorn": 0.3}, 0.02],
   [32000, {"pasture": 3, "green_tussock": 3, "heather": 2, "purple_moor_grass": 1.5, "sphagnum_bog": 0.8, "cottongrass_tussock": 0.4, "bracken": 0.4, "meadow_flowers": 0.2}, 0.5],
   [20, {"granite_boulder": 1, "glacial_erratic": 1, "granite_mossy": 0.5}], ["grass", 0.9, "5f7a3c"])
st("northern_isles_pasture", "some", "The farmed lowland of Orkney, Caithness and Shetland's voes: green, treeless, wind-scoured grass parks for beef cattle and sheep, silage in black and white wrapped bales, a few fields of barley, flagstone fences and dykes, the hill ground above going to heather and bog.",
   [1, {"sycamore": 1}, 0.0], [10, {"gorse": 0.5, "creeping_willow": 0.5}, 0.01],
   [40000, {"pasture": 5, "hay_meadow": 3, "wheat": 0.6, "green_tussock": 1, "meadow_flowers": 0.3}, 0.7],
   [1.5, {"hay_bales": 1, "sandstone_rock": 0.4}], ["grass", 1.0, MEADOW])
st("heather_moor", "wet", "Heather moor of the Scottish Highlands, the Pennines, Dartmoor and Wicklow: knee-high heather, purple in August and rust the rest of the year, bell heather on the dry banks, cross-leaved heath and moor grass in the wet, sheets of bracken on the better slopes, gorse round the edges, sheep, a few rowans in the gullies.",
   [4, {"rowan": 1, "silver_birch": 1, "scots_pine": 0.5}, 0.0], [120, {"gorse": 2, "dwarf_juniper": 0.4, "hawthorn": 0.3}, 0.04],
   [32000, {"heather": 6, "bell_heather": 1.5, "purple_moor_grass": 2, "bracken": 2, "green_tussock": 1.5, "bilberry": 0.8, "cottongrass_tussock": 0.4}, 0.6],
   [40, {"granite_mossy": 2, "glacial_erratic": 2, "granite_boulder": 1, "granite_tor": 0.15}], ["moss", 0.8, "5a4a38"], [0.15, GRANITE])
st("highland_high", "dry", "The Scottish and Irish mountain tops (the Cairngorm plateau, the Torridon and Glencoe ridges, Ben Nevis): woolly fringe-moss heath, crowberry, dwarf willow, stiff sedge and lichen among frost-shattered granite and quartzite, late snow beds.",
   E, [30, {"arctic_willow": 1, "dwarf_juniper": 0.5}, 0.0], [12000, {"moss_carpet": 3, "crowberry": 2, "tundra_heath": 2, "heather": 1, "green_tussock": 1.5}, 0.3],
   [220, {"talus": 4, "granite_boulder": 2, "moraine_rubble": 1.5, "glacial_erratic": 1, "snow_patch": 0.6, "road_cairn": 0.02}], ["rock", 0.8, "5e5a56"], [0.6, GRANITE])
st("caledonian_pinewood", "some", "Old Caledonian pinewood (Rothiemurchus, Abernethy, Glen Affric, the Black Wood of Rannoch): big, wide-crowned, flat-topped Scots pines far apart, birch and rowan, juniper bushes, a knee-deep floor of heather and bilberry.",
   [260, {"scots_pine": 8, "silver_birch": 2, "rowan": 0.5, "conifer_snag": 0.3}, 0.1], [500, {"dwarf_juniper": 3, "rowan": 0.5}, 0.15],
   [22000, {"heather": 4, "bilberry": 3, "green_tussock": 1, "cottongrass_tussock": 0.3, "lingonberry": 0.6}, 0.5],
   [60, {"log_conifer": 2, "granite_mossy": 2, "glacial_erratic": 1.5, "ant_mound": 0.4}], ["needles", 0.7, "4a3e2c"])
st("sitka_plantation", "wet", "Upland forestry plantation of Scotland, Ireland, Wales, northern England and the Ardennes' Atlantic cousins (Kielder, Galloway, Sitka is 25% of Britain's forest and half of Ireland's): close dark blocks of Sitka spruce with some lodgepole pine and Norway spruce, ruler-straight edges, nothing beneath but needles and moss, birch and rowan on the rides.",
   [800, {"sitka_spruce": 7, "lodgepole_pine": 1, "norway_spruce": 1, "silver_birch": 0.4, "conifer_snag": 0.2}],
   [60, {"rowan": 0.5, "gorse": 0.3}, 0.02], [3000, {"green_tussock": 2, "bracken": 1, "purple_moor_grass": 1, "bilberry": 0.5}, 0.1],
   [40, {"log_conifer": 3, "glacial_erratic": 0.5}], ["needles", 1.0, "3a3024"])
st("atlantic_oakwood", "wet", "Atlantic oakwood, the temperate rain forest of the west (Killarney, Wistman's Wood, Snowdonia's and Argyll's oakwoods, the Breton and Galician ravines): low twisted sessile oaks and birch thick with moss and fern, hazel, holly and rowan below, ash and alder by the streams, strawberry trees in Kerry.",
   [500, {"sessile_oak": 6, "silver_birch": 2, "ash": 1, "rowan": 0.6, "strawberry_tree": 0.3, "sycamore": 0.4}],
   [500, {"hazel": 3, "hawthorn": 0.6, "strawberry_tree": 0.4, "blackberry": 0.6}, 0.15],
   [16000, {"bracken": 3, "bilberry": 2, "green_tussock": 2, "heather": 0.5}],
   [80, {"granite_mossy": 3, "log_wet": 3}], ["leaves", 0.9, "4a3a28"])
st("english_woodland", "some", "The mixed broadleaved woods of lowland England and the Welsh borders (Sherwood, Wyre, Epping, the Weald's shaws and the Midlands' spinneys): pedunculate oak over ash, birch, sycamore and field maple, hazel coppice and hawthorn below, bramble, bracken and bluebells, and blocks of Scots and Corsican pine on the sands (Thetford, Sherwood).",
   [480, {"pedunculate_oak": 4, "ash": 2, "silver_birch": 1.2, "sycamore": 1, "sessile_oak": 0.8, "scots_pine": 0.8, "field_maple": 0.6, "beech": 0.5, "hornbeam": 0.3}],
   [500, {"hazel": 3, "hawthorn": 1.5, "blackberry": 1.5, "elder": 0.5, "blackthorn": 0.4}, 0.12],
   [9000, {"bracken": 2, "green_tussock": 2, "meadow_flowers": 0.3, "blackberry": 0.6}],
   [60, {"log_wet": 3, "dead_tree": 0.2}], ["leaves", 0.9, "5a4030"])
st("celtic_pasture", "some", "The green pasture of Ireland, Wales, the Lake District's dales and south-west England: small fields of rye-grass and silage, the hedges of hawthorn, blackthorn, ash, holly and gorse grown out tall in places, sheep and cattle, stone walls on the hills, here and there a wind-bent tree.",
   [10, {"ash": 3, "sycamore": 1.5, "pedunculate_oak": 1, "hawthorn": 1}, 0.03], [80, {"hawthorn": 4, "blackthorn": 2, "gorse": 2, "hazel": 1, "blackberry": 1, "elder": 0.5, "dog_rose": 0.4}, 0.06],
   [36000, {"pasture": 6, "hay_meadow": 2, "green_tussock": 1, "bracken": 0.4, "meadow_flowers": 0.3}, 0.7],
   [2, {"hay_bales": 0.4, "glacial_erratic": 0.6, "granite_boulder": 0.4}], ["grass", 1.0, MEADOW])
st("british_farm", "some", "Britain's arable farms (East Anglia, the Wolds, Lincolnshire, the Fens' edges, Fife and the Lothians, Wexford in Ireland): winter wheat and barley, yellow oilseed rape in May, sugar beet and potatoes on the lighter land, the fields edged by hawthorn and blackthorn hedges with old oak and ash standing out of them, straw bales on the stubble.",
   [8, {"pedunculate_oak": 4, "ash": 2, "field_maple": 0.6, "hawthorn": 0.6}, 0.03], [60, {"hawthorn": 4, "blackthorn": 2, "dog_rose": 0.8, "elder": 0.6, "hazel": 0.6, "blackberry": 1}, 0.05],
   [45000, {"wheat": 6, "rapeseed": 2, "sugar_beet": 0.6, "potato": 0.6, "pasture": 1, "meadow_flowers": 0.15}, 0.85],
   [0.6, {"hay_bales": 1}], ["crop", 0.9, "6a5640"])
st("irish_farm", "some", "Irish and western farms: grass and silage above all, barley and a little wheat in the south-east, potatoes, the small fields hedged with hawthorn, blackthorn, gorse and ash.",
   [8, {"ash": 3, "sycamore": 1, "hawthorn": 1}, 0.03], [70, {"hawthorn": 4, "gorse": 2, "blackthorn": 1.5, "blackberry": 1, "elder": 0.4}, 0.06],
   [42000, {"pasture": 4, "hay_meadow": 3, "wheat": 2, "potato": 0.4}, 0.85], [0.6, {"hay_bales": 1}], ["grass", 1.0, MEADOW])
st("machair", "some", "The machair of the Outer Hebrides and the west coast of Ireland: flat shell-sand grassland behind the dunes, spangled in summer with buttercup, clover and orchids, grazed and patch-cropped with oats and potatoes, marram on the dune ridge.",
   E, [10, {"creeping_willow": 1}, 0.0], [30000, {"pasture": 3, "meadow_flowers": 3, "marram": 1.5, "green_tussock": 2, "potato": 0.2}, 0.5],
   [6, {"granite_boulder": 1, "driftwood": 0.4}], ["sand", 0.6, "c8b898"])
st("atlantic_cliff_coast", "some", "The Atlantic's rocky coasts (Cornwall, Pembroke, Kerry and Donegal, Brittany's Finistère, the Scottish west): short turf and thrift on the cliff tops, gorse and heather, wind-shorn blackthorn and hawthorn, bracken, granite and slate outcrops.",
   [3, {"hawthorn": 1, "sycamore": 0.5}, 0.0], [300, {"gorse": 4, "blackthorn": 1.5, "hawthorn": 0.6}, 0.1],
   [26000, {"green_tussock": 3, "heather": 2, "bell_heather": 1.5, "bracken": 1, "meadow_flowers": 0.4}, 0.5],
   [50, {"granite_boulder": 2, "granite_sheet": 1.5, "granite_mossy": 1}], ["grass", 0.8, "6a7a44"], [0.3, GRANITE])
st("atlantic_dunes", "dry", "The dune coasts of the Atlantic, the North Sea and the Baltic (the Landes' Grande Dune and the Côte d'Argent, the Dutch and Danish dunes, Holkham, the Curonian Spit): marram on the foredunes, blue-grey lyme grass, sea buckthorn thickets and creeping willow in the slacks behind, pine planted on the grey dunes.",
   [8, {"maritime_pine": 3, "scots_pine": 2, "silver_birch": 0.3}, 0.0], [200, {"sea_buckthorn": 3, "creeping_willow": 2, "dog_rose": 0.4}, 0.05],
   [4000, {"marram": 5, "lyme_grass": 2, "green_tussock": 1}, 0.15],
   [4, {"driftwood": 1.5}], ["sand", 1.0, "d8c8a0"])
st("salt_marsh", "wet", "Salt marsh and tidal flats (the Wadden Sea, the Wash, Morecambe Bay, the Baie du Mont-Saint-Michel, the Bay of Biscay's and the Baltic's marshes, the Camargue's and the Ebro's sansouires): bare mud cut by creeks, glasswort on the low marsh, stiff cordgrass, sea lavender's lilac haze and sea aster higher up.",
   E, [40, {"saltbush": 1, "tamarisk": 0.3}, 0.02], [16000, {"cordgrass": 3, "samphire": 3, "sea_lavender": 2, "green_tussock": 1}, 0.3],
   [2, {"driftwood": 1}], ["mud", 1.0, "4a443a"])
st("atlantic_coast", "some", "The low coasts of the Channel and the North Sea (Normandy, Picardy, Flanders, the Netherlands, Friesland, Jutland): grazed sea-walls and dune-edge grassland, wind-bent hawthorn and sea buckthorn, poplar and willow rows behind the dikes.",
   [6, {"black_poplar": 2, "river_willow": 1.5, "hawthorn": 1}, 0.02], [150, {"sea_buckthorn": 2, "hawthorn": 2, "blackthorn": 1, "elder": 0.5}, 0.06],
   [32000, {"pasture": 4, "green_tussock": 2, "marram": 0.6, "lyme_grass": 0.4, "meadow_flowers": 0.3}, 0.6],
   [1, {"driftwood": 0.5}], ["grass", 0.9, "6a8a48"])

# ---------------- the broadleaved lowlands and the farmland of the west and middle ----------------
st("beech_forest", "some", "Beech high forest (the Chilterns, the Forêt de Retz, the Hainich, the Vienna Woods, the Carpathian foothills): a cathedral of smooth grey trunks 30-35 m tall under a closed ceiling, almost nothing below, sessile oak, sycamore, ash and hornbeam mixed in, deep brown leaf litter, and in Saxon Switzerland, Bohemian Paradise and the Müllerthal sandstone towers standing among the trunks.",
   [480, {"beech": 8, "sessile_oak": 1, "sycamore": 0.6, "ash": 0.5, "hornbeam": 0.6, "wild_cherry": 0.2}],
   [120, {"hazel": 1, "beech": 1, "elder": 0.3}, 0.05], [2500, {"green_tussock": 1, "bracken": 0.3}, 0.1],
   [50, {"log_wet": 3, "dead_tree": 0.2, "sandstone_rock": 0.4, "sandstone_ledge": 0.3}], ["leaves", 1.0, "6a4a30"])
st("oak_hornbeam_forest", "some", "Oak and hornbeam forest of the plains (the Forêt de Fontainebleau's oaks, the Spessart, Białowieża's lime-oak-hornbeam stands, the Pannonian and Balkan lowland woods): pedunculate and sessile oak over a hornbeam storey, small-leaved lime, ash, field maple and wild cherry, hazel and hawthorn below, bramble and bracken.",
   [520, {"pedunculate_oak": 3, "sessile_oak": 2, "hornbeam": 3, "small_leaved_lime": 1, "ash": 0.8, "field_maple": 0.5, "wild_cherry": 0.4, "beech": 0.6}],
   [400, {"hazel": 3, "hawthorn": 1, "elder": 0.4, "blackberry": 1}, 0.12], [8000, {"green_tussock": 2, "bracken": 1.5, "meadow_flowers": 0.2}],
   [60, {"log_wet": 3, "dead_tree": 0.3}], ["leaves", 1.0, "5a4030"])
st("central_mixed_forest", "some", "The forest of the North European Plain from the Elbe to the Dnieper (Brandenburg's and Lusatia's pines, the Polish forests, Białowieża, Polesie and the Belarusian woods): Scots pine above all (well over half of Poland's, Belarus' and Brandenburg's forest), birch, oak and spruce among it, lime, hornbeam and Norway maple (the sycamore's pictures) where the ground is better, black alder in the wet, aspen in the gaps, hazel below; fallen giants lie where they fell.",
   [620, {"scots_pine": 5, "silver_birch": 2, "pedunculate_oak": 1.4, "norway_spruce": 1.2, "small_leaved_lime": 0.6, "hornbeam": 0.6, "black_alder": 0.6, "aspen": 0.5, "sycamore": 0.3, "beech": 0.2, "conifer_snag": 0.2}],
   [350, {"hazel": 3, "rowan": 0.6, "alder_thicket": 0.4, "elder": 0.3}, 0.1], [9000, {"bilberry": 2, "green_tussock": 2, "bracken": 1.5, "lingonberry": 0.6}],
   [80, {"log_wet": 3, "log_boreal": 2, "glacial_erratic": 1, "ant_mound": 0.6}], ["needles", 0.9, "4a3e2c"])
st("sarmatic_forest", "some", "The mixed forest of the Baltic states, southern Sweden and the Russian north-west round Novgorod, Moscow and Yaroslavl: Norway spruce, birch and Scots pine in about equal measure, aspen in every gap, oak, small-leaved lime and Norway maple (the sycamore's pictures) on the richer ground, grey alder thickets along the old fields; hazel below, bilberry and wood sorrel, ant mounds.",
   [640, {"norway_spruce": 3.5, "silver_birch": 3, "scots_pine": 2.5, "aspen": 1.2, "pedunculate_oak": 0.6, "small_leaved_lime": 0.5, "black_alder": 0.5, "sycamore": 0.3, "ash": 0.2, "conifer_snag": 0.2}],
   [400, {"hazel": 2.5, "rowan": 0.8, "alder_thicket": 1, "elder": 0.3}, 0.1], [10000, {"bilberry": 2.5, "green_tussock": 2, "bracken": 1, "lingonberry": 0.6, "fireweed": 0.2}],
   [80, {"log_boreal": 3, "log_wet": 2, "glacial_erratic": 1.5, "ant_mound": 0.8}], ["needles", 0.9, "4a3e2c"])
st("central_spruce_forest", "some", "The working forest of southern and central Germany, Bohemia, Moravia and Austria's lowlands and hills (the Upper Palatinate, the Franconian and Swabian woods, the Bohemian-Moravian highlands, the Sauerland's eastern edge): Norway spruce planted over two centuries in close dark stands, Scots pine on the sands and the poor ground, beech and oak in the mixed stands now taking over, larch along the edges, grey beetle-killed spruce standing in the clearings.",
   [620, {"norway_spruce": 5, "scots_pine": 2.2, "beech": 1.8, "sessile_oak": 0.6, "european_larch": 0.5, "silver_birch": 0.5, "silver_fir": 0.3, "conifer_snag": 0.4}],
   [250, {"hazel": 1.5, "elder": 0.8, "rowan": 0.6, "blackberry": 1, "beech": 0.5}, 0.06], [8000, {"bilberry": 2, "green_tussock": 2, "bracken": 1, "fireweed": 0.3, "blackberry": 0.6}],
   [80, {"log_conifer": 3, "log_wet": 1, "ant_mound": 0.6, "dead_tree": 0.2}], ["needles", 1.0, "4a3e2c"])
st("pine_heath_forest", "some", "Scots pine forest on the sands of the North European Plain (Brandenburg, the Kampinos and Bory Tucholskie, the Lüneburg and Veluwe heaths, Jutland's planted moors): straight orange-topped pines, a few birches and oaks, heather, bilberry and wavy hair-grass beneath, sand showing on the tracks.",
   [560, {"scots_pine": 8, "silver_birch": 1, "sessile_oak": 0.6, "norway_spruce": 0.4}],
   [200, {"dwarf_juniper": 0.5, "broom": 0.6, "sessile_oak": 0.4}, 0.06], [14000, {"heather": 3, "bilberry": 3, "green_tussock": 2, "reindeer_lichen": 0.4}, 0.3],
   [30, {"log_conifer": 2, "glacial_erratic": 1, "ant_mound": 0.6}], ["sand", 0.6, HEATH_SAND])
st("lowland_heath", "some", "The lowland heaths (the Lüneburger Heide, the Veluwe, Dorset and the New Forest, Jutland's and Brittany's landes): open heather purple in August, birch and pine seedlings, upright juniper columns, broom and gorse in the west, pale sand on the paths.",
   [20, {"silver_birch": 3, "scots_pine": 3, "sessile_oak": 0.5}, 0.02], [400, {"dwarf_juniper": 3, "gorse": 1.5, "broom": 1.5}, 0.1],
   [30000, {"heather": 7, "bell_heather": 1, "green_tussock": 2, "purple_moor_grass": 0.6, "bracken": 0.6}, 0.6],
   [6, {"glacial_erratic": 1}], ["sand", 0.7, HEATH_SAND])
st("raised_bog", "wet", "Raised bogs and fens of the lowlands (the Irish midland bogs, the Teufelsmoor, the Biebrza and Polesie marshes, the Estonian and Latvian bogs): sphagnum hummocks and lawns, heather and cottongrass, stunted pine and birch, reed and sedge fen and black alder carr round the edge.",
   [100, {"scots_pine": 3, "silver_birch": 2, "black_alder": 1.5, "dead_tree": 0.3}, 0.1], [500, {"creeping_willow": 2, "dwarf_birch": 1, "alder_thicket": 1}, 0.12],
   [26000, {"sphagnum_bog": 4, "cottongrass_tussock": 2, "heather": 2, "reeds": 2, "purple_moor_grass": 1}, 0.6],
   [3, {"log_wet": 1, "beaver_lodge": 0.1}], ["moss", 1.0, PEAT])
st("reed_fen", "wet", "Reed fen and river marsh (the Norfolk Broads, the Biebrza, the Oder and Vistula marshes, the Pripet): a sea of reeds and reedmace, sedge, black alder carr and willows standing in the water.",
   [80, {"black_alder": 4, "river_willow": 2, "silver_birch": 0.6}, 0.05], [600, {"creeping_willow": 2, "alder_thicket": 1}, 0.1],
   [30000, {"reeds": 6, "cattail": 2, "green_tussock": 2}, 0.7], [3, {"log_wet": 1, "beaver_lodge": 0.15}], ["mud", 1.0, "3a3028"])
st("lowland_river", "some", "Rivers of the plains (the Loire, the Rhine, the Elbe, the Oder, the Vistula, the Danube above the delta, the Thames, the Dnieper): white willows and black poplars on the banks and islands, black alder and ash, hybrid poplar rows, reeds in the backwaters, logs washed up on the gravel; beavers back on most of them.",
   [220, {"river_willow": 4, "black_poplar": 3, "black_alder": 2, "ash": 1, "pedunculate_oak": 0.5, "lombardy_poplar": 0.3}, 0.12],
   [700, {"creeping_willow": 2, "hawthorn": 0.6, "elder": 0.8, "blackberry": 1.2, "alder_thicket": 0.6}, 0.2],
   [16000, {"reeds": 3, "green_tussock": 3, "cattail": 0.6, "meadow_flowers": 0.4}, 0.4],
   [10, {"log_river": 3, "beaver_lodge": 0.1}], ["mud", 0.6, "4a3a2c"])
st("bocage_pasture", "some", "The bocage of Normandy, Brittany, the Pays de la Loire, the Charolais, the Morvan and the Limousin, and the Low Countries' polder grass: small fields of cattle pasture and hay ringed by tall banked hedges of hawthorn, blackthorn, hazel and bramble, oak, ash and field maple pollards standing out of them, apple trees in the orchards round the farms, a wayside calvary at the crossroads.",
   [18, {"pedunculate_oak": 3, "ash": 2, "wild_apple": 1.5, "field_maple": 1, "black_poplar": 0.5, "river_willow": 0.5}, 0.05],
   [140, {"hawthorn": 4, "blackthorn": 3, "hazel": 2, "blackberry": 1.5, "elder": 0.6, "dog_rose": 0.6, "gorse": 0.4}, 0.08],
   [38000, {"pasture": 6, "hay_meadow": 2, "meadow_flowers": 0.4, "green_tussock": 1}, 0.75],
   [0.8, {"hay_bales": 1, "wayside_cross": 0.02}], ["grass", 1.0, MEADOW])
st("bocage_farm", "some", "Crops of the bocage (Brittany, Lower Normandy, Maine, Anjou, the Vendée and the Basque and Béarn hills): small and middling fields of silage maize, wheat and temporary grass, a little rape and buckwheat, each inside its tall hedge on a bank of oak, chestnut, ash and hazel, hawthorn and blackthorn, gorse in Brittany; apple orchards by the farms, a granite calvary at the crossroads.",
   [16, {"pedunculate_oak": 3, "ash": 1.2, "sweet_chestnut": 0.8, "wild_apple": 0.8, "field_maple": 0.5, "black_poplar": 0.3}, 0.04],
   [120, {"hawthorn": 3, "blackthorn": 2.5, "hazel": 2, "blackberry": 1.5, "gorse": 0.8, "elder": 0.5, "broom": 0.4}, 0.07],
   [44000, {"corn": 3, "wheat": 3, "hay_meadow": 1.5, "pasture": 1.5, "rapeseed": 0.5, "meadow_flowers": 0.2}, 0.85],
   [0.8, {"hay_bales": 1, "wayside_cross": 0.02}], ["crop", 0.9, "5a4834"])
st("open_field_farm", "some", "The open fields of the Paris basin and the northern plains (the Beauce, Picardy, Champagne, Hesbaye, the Magdeburger Börde, Saxony's loess): huge hedgeless fields of wheat, barley, oilseed rape, sugar beet, maize and potatoes on dark loess, a line of poplars or a copse far off, straw bales after harvest.",
   [3, {"lombardy_poplar": 2, "black_poplar": 1, "wild_cherry": 0.6, "pedunculate_oak": 0.6, "wild_apple": 0.3}, 0.02],
   [10, {"elder": 1, "hawthorn": 1, "dog_rose": 0.5}, 0.02],
   [46000, {"wheat": 6, "rapeseed": 2, "sugar_beet": 1.5, "corn": 1.5, "potato": 0.7, "sunflower": 0.2, "meadow_flowers": 0.1}, 0.9],
   [0.6, {"hay_bales": 1, "wayside_cross": 0.02}], ["crop", 1.0, LOESS])
st("western_farm", "some", "Farms of the French and German uplands' edges, Burgundy, Lorraine, Swabia, Franconia, Bohemia and Moravia: wheat, rape and maize in big strips, hay meadows on the slopes, fruit trees (cherry, apple, pear) along the lanes and in the meadow orchards, vines on the sunny slopes of the valleys, a crucifix or Bildstock at the field corner.",
   [14, {"wild_cherry": 2, "wild_apple": 2, "pedunculate_oak": 1, "small_leaved_lime": 0.8, "ash": 0.6, "lombardy_poplar": 0.3}, 0.03],
   [40, {"hawthorn": 2, "blackthorn": 1.5, "dog_rose": 1, "elder": 1, "hazel": 0.6}, 0.03],
   [44000, {"wheat": 5, "rapeseed": 2, "corn": 2, "hay_meadow": 1.5, "sugar_beet": 0.5, "sunflower": 0.3, "potato": 0.3, "meadow_flowers": 0.55}, 0.88],
   [0.8, {"hay_bales": 1, "wayside_cross": 0.04}], ["crop", 0.9, "6a5640"])
st("central_farm", "some", "Farms of Poland, eastern Germany, Czechia's north, Belarus and western Ukraine: long strips of wheat, rye and triticale, rape, potatoes, maize and beet, old pear and apple trees and lime avenues along the roads, birch and willow by the field ditches, a cross or a little shrine at the crossroads (in Poland and Lithuania nearly every village).",
   [14, {"silver_birch": 2, "wild_apple": 1.5, "small_leaved_lime": 1, "river_willow": 1, "pedunculate_oak": 0.8, "black_poplar": 0.6, "wild_cherry": 0.6}, 0.03],
   [40, {"blackthorn": 1, "hawthorn": 1, "elder": 1, "dog_rose": 0.6, "hazel": 0.4}, 0.03],
   [44000, {"wheat": 5, "rapeseed": 2, "potato": 1.2, "corn": 1.5, "sugar_beet": 0.8, "hay_meadow": 1, "meadow_flowers": 0.15}, 0.88],
   [0.8, {"hay_bales": 1, "wayside_cross": 0.06, "glacial_erratic": 0.2}], ["crop", 0.9, "5a4834"])
st("northern_farm", "some", "Farms of Denmark, Schleswig-Holstein, Mecklenburg, Skåne, southern Sweden and the Baltic states: wheat, barley and oilseed rape on the glacial clay, beet in Skåne and Lolland, grass and hay, the fields edged by beech or willow and the knick hedges, erratic boulders piled at the field corners.",
   [10, {"beech": 1.5, "pedunculate_oak": 1.5, "silver_birch": 1.5, "river_willow": 1, "ash": 0.6}, 0.03],
   [40, {"hawthorn": 2, "blackthorn": 1, "elder": 1, "dog_rose": 1, "hazel": 1}, 0.04],
   [44000, {"wheat": 5, "rapeseed": 2.5, "sugar_beet": 0.8, "hay_meadow": 1.5, "pasture": 1, "potato": 0.4, "corn": 0.4}, 0.88],
   [1.2, {"hay_bales": 1, "glacial_erratic": 1}], ["crop", 0.9, "5a4834"])
st("meadow_orchard", "some", "The open grass of the hill country of Germany, Switzerland, Austria and Bohemia: hay meadows full of flowers, pasture, the old tall meadow orchards of apple, pear and cherry, lime and oak by the chapels, crosses and shrines on the field paths.",
   [24, {"wild_apple": 3, "wild_cherry": 2, "small_leaved_lime": 0.8, "pedunculate_oak": 0.8, "ash": 0.6, "sycamore": 0.6}, 0.05],
   [60, {"hawthorn": 2, "hazel": 1.5, "blackthorn": 1, "elder": 1, "dog_rose": 0.6}, 0.05],
   [38000, {"hay_meadow": 4, "pasture": 3, "meadow_flowers": 1.5, "green_tussock": 1}, 0.75],
   [1, {"hay_bales": 1, "wayside_cross": 0.05}], ["grass", 1.0, MEADOW])
st("northern_pasture", "some", "Open grass of the North European Plain and Scandinavia's south (Danish and Frisian grazing marsh, Swedish and Baltic meadows, the abandoned fields of the Russian north-west going back to birch): pasture and hay with birch and willow clumps, alder by the ditches, grey boulders.",
   [12, {"silver_birch": 3, "river_willow": 1.5, "black_alder": 1, "pedunculate_oak": 0.5, "aspen": 0.5}, 0.03],
   [80, {"alder_thicket": 1, "hawthorn": 1, "dog_rose": 0.6, "creeping_willow": 0.6}, 0.05],
   [36000, {"pasture": 4, "hay_meadow": 3, "green_tussock": 2, "meadow_flowers": 0.5, "fireweed": 0.2}, 0.7],
   [1.5, {"hay_bales": 1, "glacial_erratic": 1.5}], ["grass", 1.0, MEADOW])
st("landes_pine", "some", "The Landes forest of Gascony, the largest planted forest in western Europe: maritime pine in endless straight ranks on the sand, bracken, heather, gorse and broom beneath, firebreaks of white sand.",
   [520, {"maritime_pine": 9, "pedunculate_oak": 0.4, "cork_oak": 0.2, "silver_birch": 0.2}],
   [400, {"gorse": 2, "broom": 2, "strawberry_tree": 0.3}, 0.1], [16000, {"bracken": 4, "heather": 3, "purple_moor_grass": 1, "green_tussock": 1}, 0.3],
   [20, {"log_conifer": 2}], ["sand", 0.7, "c8b898"])
st("aquitaine_farm", "some", "Farms of Aquitaine and the Landes clearings: maize under centre-pivot sprinklers by the square kilometre, the Bordeaux and Bergerac vineyards, sunflowers and wheat, ducks and pasture in the Chalosse, poplar rows by the rivers, the old crosses of the Basque and Gascon parishes.",
   [10, {"pedunculate_oak": 2, "black_poplar": 1.5, "maritime_pine": 1, "lombardy_poplar": 0.6}, 0.02],
   [30, {"blackthorn": 1, "hawthorn": 1, "blackberry": 1, "gorse": 0.4}, 0.03],
   [44000, {"corn": 5, "wheat": 1.5, "sunflower": 1, "pasture": 0.6, "meadow_flowers": 2.5}, 0.88],
   [0.5, {"hay_bales": 1, "wayside_cross": 0.04}], ["crop", 0.9, "8a7656"])

# ---------------- the forest steppe, the steppe and the semi-desert ----------------
st("forest_steppe_oakwood", "some", "The oak woods of the forest steppe (the Tula abatis, the Voronezh and Kursk woods, the Hungarian and Romanian forest steppe, the gully woods): pedunculate oak with small-leaved lime, ash and field maple (and the Norway and Tatar maples), wild apple and pear at the edges, hazel and blackthorn below.",
   [480, {"pedunculate_oak": 5, "small_leaved_lime": 2, "ash": 1, "field_maple": 1.2, "wild_apple": 0.4, "silver_birch": 0.6, "aspen": 0.4}],
   [400, {"hazel": 3, "blackthorn": 1, "hawthorn": 0.6, "dog_rose": 0.5}, 0.12], [9000, {"green_tussock": 3, "meadow_flowers": 0.6, "steppe_fescue": 0.4}],
   [40, {"log_dry": 2, "log_wet": 1}], ["leaves", 0.9, "4a3a2a"])
st("steppe_birch_kolki", "some", "Birch and aspen groves (kolki) of the steppe's northern edge east of the Volga and in the Kazakh forest steppe, set in meadow steppe.",
   [400, {"silver_birch": 6, "aspen": 2.5, "scots_pine": 0.5}, 0.15], [300, {"dog_rose": 1, "blackthorn": 1, "creeping_willow": 0.6}, 0.1],
   [16000, {"green_tussock": 3, "steppe_fescue": 1, "meadow_flowers": 1, "feather_grass": 0.4}], [20, {"log_dry": 1}], ["grass", 0.8, "6a7a40"])
st("meadow_steppe", "some", "Meadow steppe and steppe grassland (the Streletskaya steppe, the Askania-Nova virgin steppe, the Kazakh steppe's north, the unploughed slopes): knee-high feather grass silvery in the wind, fescue and sage, flowers in spring, wormwood on the grazed ground, blackthorn and dog rose in the gully heads, no trees.",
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
   [46000, {"wheat": 5, "sunflower": 3, "corn": 2, "rapeseed": 0.6, "sugar_beet": 0.4}, 0.9],
   [0.6, {"hay_bales": 1}], ["crop", 1.0, CHERNOZEM])
st("forest_steppe_farm", "some", "Farmland of the forest steppe (the Ukrainian left bank, Kursk, Voronezh, Tambov, Penza, Tatarstan, Bashkiria): wheat, sugar beet, sunflower, maize and potatoes on black earth, birch and poplar shelterbelts, oak woods in the gullies.",
   [10, {"silver_birch": 2, "black_poplar": 2, "pedunculate_oak": 1, "robinia": 0.8, "aspen": 0.5}, 0.02],
   [15, {"blackthorn": 1, "dog_rose": 0.6, "elder": 0.6}, 0.02],
   [46000, {"wheat": 5, "sunflower": 2, "sugar_beet": 1.2, "corn": 1.2, "potato": 0.8, "rapeseed": 0.4}, 0.9],
   [0.6, {"hay_bales": 1}], ["crop", 1.0, CHERNOZEM])
st("dry_steppe_farm", "dry", "Dry farming of the Volga, Ural and Kazakh steppes: wide wheat fields on chestnut soil, fallow and sunflower, a thin line of elm or Russian olive along the road, hay stacked on the field edge.",
   [3, {"russian_olive": 2, "black_poplar": 1, "silver_birch": 0.5}, 0.01], [8, {"wormwood": 2}, 0.02],
   [42000, {"wheat": 6, "sunflower": 1.5, "dry_grass": 1, "steppe_fescue": 0.5}, 0.85],
   [0.5, {"hay_bales": 1}], ["crop", 0.9, "6a5a44"])
st("steppe_balka", "some", "Gullies (balki) and river valleys of the steppe: willows, black and white poplars and Russian olive along the water, reeds, blackthorn, dog rose and hawthorn scrub on the gully sides, oak woods in the bigger ravines.",
   [140, {"river_willow": 3, "black_poplar": 2, "russian_olive": 1.5, "pedunculate_oak": 0.8, "robinia": 0.6}, 0.08],
   [900, {"blackthorn": 3, "dog_rose": 2, "hawthorn": 1.5, "elder": 0.6, "creeping_willow": 1}, 0.15],
   [18000, {"reeds": 3, "green_tussock": 3, "meadow_flowers": 0.5, "cattail": 0.5}, 0.4],
   [8, {"log_river": 2, "sandstone_buff_rock": 0.4}], ["mud", 0.6, "3a3028"])
st("wormwood_semi_desert", "dry", "Semi-desert of the Caspian lowland, Kalmykia's Black Lands, the Ryn sands' edges and the Kazakh semi-desert: wormwood and saltwort over grey-brown earth, feather grass and fescue thinning out, tamarisk in the hollows, bare earth showing between everything.",
   E, [600, {"wormwood": 4, "saltbush": 2, "tamarisk": 0.2}, 0.1],
   [12000, {"steppe_fescue": 3, "dry_grass": 3, "feather_grass": 1, "wormwood": 2}, 0.2],
   [2, {"ant_mound": 0.5}], ["clay", 0.6, "9a8a6a"])
st("solonchak", "dry", "Salt flats and salt-crusted hollows (the Caspian's sors, the Manych, Baskunchak's and Elton's shores, Tuz Gölü, the chotts and sebkhas): white crust and mud, glasswort and saltwort on the rims, tamarisk.",
   E, [80, {"saltbush": 3, "tamarisk": 1}, 0.05], [1500, {"samphire": 4, "sea_lavender": 1, "dry_grass": 1}, 0.05],
   E, ["salt", 1.0, "ece6d8"])
st("caspian_reed_delta", "wet", "The deltas and reedbeds of the Volga, the Ural, the Terek, the Kura and the Danube: walls of reed four metres high, reedmace, floating reed islands, willow and white poplar on the levees, lotus and water chestnut in the channels.",
   [40, {"river_willow": 4, "black_poplar": 2, "tamarisk": 0.5}, 0.03], [200, {"creeping_willow": 2, "tamarisk": 1}, 0.05],
   [32000, {"reeds": 8, "cattail": 2, "green_tussock": 1}, 0.8], [2, {"log_river": 1}], ["mud", 1.0, "3a3028"])
st("sand_desert", "dry", "The sand deserts east and south of the Caspian (the Ryn and Volga-Ural sands, the Karakum and Kyzylkum, Mangyshlak's sands): rippled grey-yellow sand and dunes held by saxaul and calligonum bushes (the saltbush and tamarisk stand for them), sand sedge and dry grass in tufts.",
   E, [150, {"saltbush": 3, "tamarisk": 1.5, "wormwood": 1}, 0.05], [2000, {"dry_grass": 4, "steppe_fescue": 0.5}, 0.05],
   [1, {"log_dry": 1}], ["sand", 1.0, "d0b888"])
st("clay_desert", "dry", "The clay and gravel deserts of the Ustyurt plateau, Mangyshlak and the Turan lowland, and Iran's and Syria's desert basins: bare grey-buff takyr clay and gravel, sparse wormwood and saltwort bushes far apart, chalk and sandstone escarpments.",
   E, [120, {"wormwood": 2, "saltbush": 2}, 0.05], [600, {"dry_grass": 2, "steppe_fescue": 0.5}, 0.02],
   [12, {"sandstone_buff_rock": 2, "sandstone_buff_ledge": 0.5, "limestone_floaters": 0.6}], ["clay", 0.8, "b0a080"], [0.25, "9a8a70"])
st("tugai", "some", "Tugai, the river forest of the desert rivers (the Amu Darya's delta in Khorezm and Karakalpakstan, the Kura and Araks, the Ural's and the Atrek's banks): Euphrates poplar and willows (the black poplar's and the willow's pictures), Russian olive and tamarisk thickets, tall reeds, liquorice and dry grass.",
   [160, {"black_poplar": 3, "river_willow": 2, "russian_olive": 2, "tamarisk": 1}, 0.08], [700, {"tamarisk": 3, "russian_olive": 1, "saltbush": 0.5}, 0.15],
   [16000, {"reeds": 4, "dry_grass": 2, "green_tussock": 1, "cattail": 0.4}, 0.4], [6, {"log_river": 2, "log_dry": 1}], ["mud", 0.6, "6a5a44"])
st("oasis_farm", "dry", "Irrigated farms of the desert rivers and the Iranian, Turkmen and Uzbek oases: cotton and wheat (the wheat's pictures and the maize's), rice in Khorezm, melons, vineyards and orchards inside mud walls, mulberry, poplar and Russian olive rows along the canals.",
   [16, {"black_poplar": 2, "lombardy_poplar": 2, "russian_olive": 1.5, "river_willow": 0.6, "almond": 0.4}, 0.03], [20, {"tamarisk": 1}, 0.02],
   [44000, {"wheat": 3, "corn": 3, "rice_paddy": 1, "dry_grass": 0.5}, 0.85], E, ["crop", 0.9, "8a7656"])

# ---------------- the Pannonian basin, the Carpathians and the Balkans ----------------
st("puszta", "dry", "The puszta (the Hortobágy, the Kiskunság's sand steppe, the Bărăgan's last grass): short grazed fescue and feather grass on salty or sandy ground, sheep and grey cattle, wormwood, a well sweep, a lone poplar or robinia clump far off, hay stacked.",
   [2, {"black_poplar": 1, "robinia": 1, "russian_olive": 0.5, "wild_apple": 0.3}, 0.0], [60, {"wormwood": 2, "hawthorn": 0.4, "dwarf_juniper": 0.3}, 0.04],
   [34000, {"steppe_fescue": 5, "pasture": 2, "feather_grass": 1.5, "wormwood": 1, "meadow_flowers": 0.6}, 0.6],
   [1, {"hay_bales": 1}], ["grass", 0.8, "8a8a50"])
st("pannonian_farm", "some", "Farms of the Great Hungarian Plain, Vojvodina, the Wallachian and Bulgarian Danube plain and the Banat: maize and wheat by the square kilometre, sunflowers, rape and beet, vineyards on the loess hills (Tokaj, Villány, Eger), black locust copses, Lombardy and hybrid poplar rows, walnut and mulberry along the villages, crucifixes at the field corners.",
   [8, {"robinia": 3, "black_poplar": 1.5, "lombardy_poplar": 1, "russian_olive": 0.5, "wild_cherry": 0.4, "pedunculate_oak": 0.4}, 0.02],
   [20, {"elder": 1, "blackthorn": 1, "dog_rose": 0.6, "hawthorn": 0.6}, 0.02],
   [46000, {"corn": 4, "wheat": 4, "sunflower": 2, "rapeseed": 1, "sugar_beet": 0.3, "meadow_flowers": 0.4}, 0.9],
   [0.6, {"hay_bales": 1, "wayside_cross": 0.03}], ["crop", 1.0, "4a3e34"])
st("carpathian_hay_meadow", "some", "The Carpathian and Balkan hay meadows (Maramureș, the Apuseni, the Bucovina, the Tatra's Podhale, Transylvania's hills): steep flower-rich meadows mown by hand, the hay built into tall stacks round a pole, scattered old pear, apple and walnut trees, beech and spruce woods at the edges, a wooden cross by the road.",
   [16, {"wild_apple": 2, "wild_cherry": 1, "beech": 1, "norway_spruce": 1, "hornbeam": 0.5, "silver_birch": 0.4}, 0.04],
   [80, {"hawthorn": 2, "hazel": 2, "dog_rose": 1, "blackthorn": 1, "dwarf_juniper": 0.6}, 0.06],
   [38000, {"hay_meadow": 4, "meadow_flowers": 3, "pasture": 2, "green_tussock": 1}, 0.75],
   [2.5, {"haystack": 1, "wayside_cross": 0.012}], ["grass", 1.0, MEADOW])
st("carpathian_farm", "some", "Village farms of the Carpathians and the Balkan hills: small strips of potatoes, maize, wheat, oats and hay, plum, apple and walnut trees, haystacks by the barns, a painted wayside cross or a troiță at the village end.",
   [14, {"wild_apple": 2, "wild_cherry": 1.5, "black_poplar": 0.5, "silver_birch": 0.4}, 0.04], [50, {"hazel": 1, "hawthorn": 1, "elder": 1, "dog_rose": 0.6}, 0.04],
   [42000, {"potato": 2, "corn": 2.5, "wheat": 2, "hay_meadow": 2.5, "pasture": 1}, 0.85],
   [1.5, {"haystack": 1, "wayside_cross": 0.02}], ["crop", 0.9, "5a4834"])
st("beech_fir_forest", "wet", "The mountain beech-fir forest of the Alps, the Jura, the Vosges, the Black Forest, the Carpathians, the Dinarides and the Apennines (with spruce): beech and silver fir 40 m tall, spruce and sycamore mixed in, little light on the floor, mossy boulders and fallen trunks.",
   [560, {"beech": 4, "silver_fir": 3, "norway_spruce": 2, "sycamore": 0.6, "ash": 0.3}],
   [200, {"hazel": 0.6, "elder": 0.4, "beech": 1, "silver_fir": 0.6}, 0.06], [6000, {"green_tussock": 1.5, "bilberry": 1, "bracken": 1}, 0.1],
   [80, {"log_wet": 2, "log_conifer": 2, "limestone_floaters": 1, "granite_mossy": 1}], ["needles", 1.0, "5a4030"])
st("montane_spruce", "wet", "Montane and subalpine spruce forest (the Alps from about 1300 m, the Carpathians' upper forest, the Tatra, the Bohemian Forest's and the Harz's tops, the Rila and the Rhodopes' upper slopes): dark, close Norway spruce with some fir and larch, bilberry and moss beneath, rock and fallen trunks, wood ants' mounds.",
   [600, {"norway_spruce": 8, "silver_fir": 1, "european_larch": 0.8, "sycamore": 0.2, "rowan": 0.3, "conifer_snag": 0.3}],
   [200, {"rowan": 0.6, "alder_thicket": 0.4, "dwarf_juniper": 0.3}, 0.06], [9000, {"bilberry": 4, "green_tussock": 1.5, "lingonberry": 0.6, "fireweed": 0.2}],
   [100, {"log_conifer": 3, "granite_mossy": 1.5, "limestone_floaters": 1, "ant_mound": 0.6, "talus": 0.5}], ["needles", 0.9, "4a3e2c"])
st("carpathian_treeline", "some", "The Carpathians' and the Balkan ranges' treeline (Chornohora, Rodna, the Făgăraș, the Tatra, the Rila and Pirin): spruce shrinking to the timberline at about 1500-1700 m, with stone pine in the Tatra, the Southern Carpathians and the Rila (Macedonian pine in the Pirin), then a belt of mountain pine krummholz and green alder, bilberry heath and juniper; grazing has pushed it all down.",
   [120, {"norway_spruce": 4, "arolla_pine": 1, "european_larch": 0.3, "rowan": 0.3}, 0.05],
   [2400, {"mountain_pine": 6, "alder_thicket": 1.5, "dwarf_juniper": 1.5}, 0.35],
   [18000, {"bilberry": 3, "green_tussock": 3, "alpine_meadow": 1.5, "lingonberry": 1}, 0.4],
   [120, {"granite_boulder": 2, "talus": 2, "granite_mossy": 1, "limestone_floaters": 0.6}], ["moss", 0.7, "5a6040"], [0.3, SCREE])
st("balkan_alpine", "dry", "The alpine grassland of the Carpathians, the Balkan ranges and the Dinarides' high tops (the Făgăraș ridge, Rila, Pirin, Durmitor, Prokletije): mat-grass and fescue swards grazed by sheep, bilberry and juniper, rock and scree, snow patches into summer, cairns on the ridge paths.",
   E, [200, {"dwarf_juniper": 2, "mountain_pine": 1}, 0.05], [22000, {"alpine_meadow": 4, "green_tussock": 3, "bilberry": 1, "meadow_flowers": 0.5}, 0.4],
   [220, {"talus": 4, "granite_boulder": 2, "limestone_floaters": 1, "moraine_rubble": 1, "snow_patch": 1, "road_cairn": 0.02}], ["grass", 0.7, "6a7044"], [0.5, SCREE])
st("dinaric_karst_forest", "some", "Forest on the Dinaric karst (Velebit, Risnjak, Gorski Kotar, Plitvice, the Durmitor's slopes): beech and fir and spruce on white limestone so broken that the trees stand on boulders and in sinkholes, the floor of mossy rock.",
   [520, {"beech": 5, "silver_fir": 2.5, "norway_spruce": 1.5, "sycamore": 0.4, "hornbeam": 0.3}],
   [200, {"hazel": 1, "dwarf_juniper": 0.4, "beech": 0.8}, 0.06], [4000, {"green_tussock": 2, "bracken": 0.5}, 0.1],
   [220, {"limestone_floaters": 4, "limestone_karren": 2, "log_wet": 1.5}], ["leaves", 0.8, "5a4a38"], [0.3, KARST])
st("karst_pasture", "dry", "The bare karst of the Dinarides and the Adriatic hinterland (the Lika and Velebit's grazed slopes, the Herzegovinian and Montenegrin poljes' edges, the Kras): white limestone pavement and rubble with thin dry grass, juniper, hawthorn and sumac bushes, hop-hornbeam and oak scrub, sheep.",
   [8, {"hornbeam": 1, "pedunculate_oak": 0.5, "field_maple": 0.4}, 0.0], [300, {"dwarf_juniper": 3, "hawthorn": 1, "blackthorn": 0.6, "dog_rose": 0.6}, 0.08],
   [16000, {"dry_grass": 4, "green_tussock": 2, "thyme": 0.6, "meadow_flowers": 0.4}, 0.3],
   [240, {"limestone_pavement": 3, "limestone_karren": 2, "limestone_floaters": 3}], ["rock", 0.8, "a8a49c"], [0.5, KARST])
st("submediterranean_oakwood", "some", "The sub-Mediterranean oak woods of the Balkans, Italy, the Crimea and western Anatolia: Turkey, Hungarian and downy oaks (shown by the two oaks' pictures), hop-hornbeam and oriental hornbeam (the hornbeam), manna ash, field maple and wild cherry, coppiced low on the poor hills, dogwood, hawthorn and blackthorn below; Meteora's conglomerate pillars rise out of it in Thessaly.",
   [460, {"sessile_oak": 3, "pedunculate_oak": 2.5, "hornbeam": 2, "ash": 0.6, "field_maple": 0.6, "wild_cherry": 0.3, "small_leaved_lime": 0.3}],
   [500, {"hawthorn": 1.5, "blackthorn": 1, "hazel": 1, "dog_rose": 0.6, "dwarf_juniper": 0.4}, 0.12],
   [10000, {"green_tussock": 3, "dry_grass": 1, "meadow_flowers": 0.4}, 0.2],
   [50, {"log_dry": 2, "limestone_floaters": 1, "sandstone_rock": 0.3}], ["leaves", 0.9, "6a5038"])
st("balkan_farm", "some", "Farms of Serbia, Bulgaria, Thrace, Macedonia and northern Greece: wheat, maize and sunflower, tobacco and vineyards on the hills, the rose and lavender fields of the Kazanlak and Thracian valleys, black locust, walnut and poplar along the roads, haystacks in the hill villages.",
   [8, {"robinia": 2, "black_poplar": 1.5, "lombardy_poplar": 1, "wild_cherry": 0.6, "pedunculate_oak": 0.5}, 0.02],
   [20, {"elder": 1, "blackthorn": 1, "dog_rose": 1, "hawthorn": 0.6}, 0.02],
   [46000, {"wheat": 4, "corn": 2.5, "sunflower": 2.5, "lavender_field": 0.4, "rapeseed": 0.4, "dry_grass": 0.6}, 0.9],
   [0.6, {"hay_bales": 1, "haystack": 0.3}], ["crop", 1.0, "6a5240"])
st("balkan_pasture", "some", "Grazed lowland and hill pasture of the Balkans, Thrace, the Dobruja and the Caucasus' foothills: short sheep-bitten grass gone gold by July, thistles and spurge, wild pear and oak left standing as shade trees, thickets of hawthorn, blackthorn, dog rose and Christ's thorn (the blackthorn's pictures), prickly juniper, a hay stack by the fold.",
   [4, {"wild_apple": 2, "pedunculate_oak": 1.5, "black_poplar": 0.5, "robinia": 0.4}, 0.02],
   [300, {"blackthorn": 3, "hawthorn": 2, "dog_rose": 1.5, "dwarf_juniper": 0.6, "elder": 0.3}, 0.06],
   [30000, {"pasture": 3, "dry_grass": 3, "green_tussock": 1.5, "meadow_flowers": 0.6, "steppe_fescue": 0.6}, 0.45],
   [15, {"limestone_floaters": 1, "haystack": 0.15, "hay_bales": 0.1}], ["grass", 0.8, "8a8650"])
st("balkan_pine_forest", "some", "The pine forests of the Balkan and Anatolian mountains (black pine, Bosnian and Macedonian pines on the Pindus, the Pirin, the Olympus and Uludağ, and the Crimea's Pallas pine; shown by the Scots pine's pictures, with Scots pine itself higher up), with Greek and Bulgarian fir (the silver fir) and beech in the gullies, on limestone and serpentine.",
   [420, {"scots_pine": 6, "silver_fir": 2, "beech": 1, "conifer_snag": 0.3}, 0.1],
   [250, {"dwarf_juniper": 1.5, "hawthorn": 0.4}, 0.08], [10000, {"green_tussock": 2, "dry_grass": 2, "bilberry": 0.5}, 0.2],
   [90, {"limestone_floaters": 2, "log_conifer": 1.5, "talus": 1}], ["needles", 0.8, "6a5038"], [0.2, KARST])
st("greek_fir_forest", "some", "The fir forests of the Greek mountains (Greek fir on Parnassus, Taygetos and the Pindus, Cilician and Nordmann firs on the Taurus and the Pontic mountains; the silver fir's pictures), with black pine and junipers on the open ridges.",
   [480, {"silver_fir": 7, "scots_pine": 1.5, "spanish_juniper": 0.4, "conifer_snag": 0.3}],
   [200, {"dwarf_juniper": 1.5, "kermes_oak": 0.4}, 0.06], [7000, {"dry_grass": 2, "green_tussock": 2}, 0.15],
   [100, {"limestone_floaters": 3, "log_conifer": 1.5}], ["needles", 0.8, "6a5038"], [0.25, KARST])
st("mountain_village_farm", "some", "Farms of the southern mountains (the Apennines, the Dinarides, the Rhodopes, the Pindus and the Pontic and Caucasus valleys): small terraced fields of wheat, maize and potatoes, hay meadows, walnut, chestnut, apple and plum trees, haystacks, terraces abandoned to scrub.",
   [16, {"sweet_chestnut": 1.5, "wild_apple": 1.5, "wild_cherry": 1, "pedunculate_oak": 0.6, "black_poplar": 0.4}, 0.04],
   [60, {"hawthorn": 1.5, "blackthorn": 1, "dog_rose": 1, "hazel": 1, "dwarf_juniper": 0.4}, 0.05],
   [42000, {"wheat": 2.5, "corn": 2, "hay_meadow": 3, "potato": 1, "pasture": 1}, 0.85],
   [1.2, {"haystack": 1, "hay_bales": 0.5, "limestone_floaters": 0.4}], ["crop", 0.9, "6a5240"])

# ---------------- the Alps, the Pyrenees and the Caucasus ----------------
st("alpine_valley_meadow", "some", "The valley floors and lower slopes of the Alps and the pre-Alps (the Allgäu, the Emmental, the Tyrolean valleys, the Bernese Oberland): mown hay meadows thick with flowers, cattle pasture, the hay in bales, apple and pear trees by the farmhouses, maple and ash, spruce copses, a crucifix under its little roof at the lane end.",
   [16, {"sycamore": 2, "ash": 1.5, "norway_spruce": 1.5, "wild_apple": 1.5, "wild_cherry": 0.6, "silver_birch": 0.4}, 0.04],
   [60, {"hazel": 2, "hawthorn": 1, "elder": 0.6, "alder_thicket": 0.4}, 0.05],
   [38000, {"hay_meadow": 4, "pasture": 3, "meadow_flowers": 2, "green_tussock": 0.6}, 0.75],
   [1.5, {"hay_bales": 1, "wayside_cross": 0.03, "limestone_floaters": 0.3}], ["grass", 1.0, MEADOW])
st("alpine_farm", "some", "Valley farms of the Alps and the Jura: hay above all, silage maize, some wheat and potatoes in the wider valleys, vineyards on the sunny slopes of the Valais, the Adige and the Wachau, apple orchards in the Vinschgau, crosses and chapels along the roads.",
   [14, {"wild_apple": 2, "sycamore": 1, "ash": 1, "norway_spruce": 0.6, "lombardy_poplar": 0.3}, 0.04], [40, {"hazel": 1, "hawthorn": 1, "elder": 0.5}, 0.04],
   [42000, {"hay_meadow": 4, "corn": 2, "pasture": 2, "wheat": 1, "potato": 0.4, "meadow_flowers": 1}, 0.85],
   [1, {"hay_bales": 1, "wayside_cross": 0.03}], ["grass", 1.0, MEADOW])
st("alm_pasture", "some", "The high summer pastures (Alm, alpage, malga) between the forest and the treeline: cattle-grazed grass and flowers, scattered spruce and larch left as shade trees, green alder in the gullies, alpenrose and juniper creeping back where grazing has stopped, boulders, a summit or wayside cross on the pass.",
   [20, {"norway_spruce": 3, "european_larch": 2, "arolla_pine": 0.5}, 0.03], [300, {"alpenrose": 2, "dwarf_juniper": 1.5, "alder_thicket": 1}, 0.08],
   [32000, {"pasture": 3, "alpine_meadow": 3, "meadow_flowers": 1.5, "green_tussock": 1.5, "bilberry": 0.6}, 0.6],
   [80, {"glacial_erratic": 2, "granite_boulder": 1.5, "limestone_floaters": 1.5, "talus": 1, "wayside_cross": 0.02}], ["grass", 0.9, "6a8044"], [0.2, SCREE])
st("larch_arolla", "some", "The subalpine larch and arolla forest of the inner Alps (the Engadine, the Valais, the Ötztal, the Aosta valley), the last trees below the treeline at about 1800-2300 m: open stands of larch, light green in spring, gold in October and bare in winter, with dark arolla pines, alpenrose and bilberry beneath.",
   [300, {"european_larch": 5, "arolla_pine": 4, "norway_spruce": 1, "conifer_snag": 0.3}, 0.1],
   [1200, {"alpenrose": 4, "dwarf_juniper": 1.5, "mountain_pine": 0.6, "alder_thicket": 0.4}, 0.25],
   [18000, {"bilberry": 3, "green_tussock": 2, "alpine_meadow": 2, "lingonberry": 1}, 0.4],
   [120, {"granite_boulder": 2, "log_conifer": 1.5, "talus": 1.5, "glacial_erratic": 1}], ["moss", 0.6, "5a6040"], [0.2, SCREE])
st("krummholz_belt", "some", "Above the treeline in the Alps: a waist-high evergreen sea of mountain pine krummholz on the limestone, green alder in the avalanche chutes, alpenrose turning the slopes pink-red in June and July, dwarf juniper and bilberry heath, the last crooked larches and arollas.",
   [30, {"european_larch": 2, "arolla_pine": 2, "krummholz": 1}, 0.0],
   [3000, {"mountain_pine": 5, "alpenrose": 3, "alder_thicket": 1.5, "dwarf_juniper": 1.5, "krummholz": 0.4}, 0.25],
   [16000, {"bilberry": 2, "alpine_meadow": 3, "green_tussock": 2}, 0.4],
   [140, {"talus": 3, "limestone_floaters": 1.5, "granite_boulder": 1.5, "glacial_erratic": 1, "snow_patch": 0.3}], ["moss", 0.7, "5a6040"], [0.3, SCREE])
st("alpine_grassland", "dry", "The alpine meadow above the krummholz (2200-2800 m in the Alps, 2300-2800 m in the Pyrenees, 2500-3000 m in the Caucasus): short sedge and fescue turf starred with gentians, edelweiss, alpine asters and pasque flowers, dwarf willow in the snow hollows, scree and moraine, cairns on the ridges.",
   E, [120, {"dwarf_juniper": 2, "alpenrose": 1, "arctic_willow": 0.6}, 0.05],
   [24000, {"alpine_meadow": 6, "green_tussock": 2, "meadow_flowers": 0.6, "tundra_heath": 0.6}, 0.45],
   [220, {"talus": 4, "moraine_rubble": 2, "granite_boulder": 1.5, "limestone_floaters": 1.5, "snow_patch": 1, "road_cairn": 0.02}], ["grass", 0.7, "6a7044"], [0.5, SCREE])
st("alpine_rock", "dry", "The high rock of the Alps, the Pyrenees and the Caucasus: scree slopes, rock walls and moraine, cushion plants and lichen in the cracks, snow fields lying all summer.",
   E, E, [2500, {"alpine_meadow": 2, "green_tussock": 1, "tundra_heath": 0.5}, 0.05],
   [320, {"talus": 6, "moraine_rubble": 3, "granite_boulder": 1.5, "limestone_floaters": 1, "snow_patch": 3, "road_cairn": 0.006}], ["rock", 1.0, "5e5a56"], [0.85, SCREE])
st("alpine_stream", "wet", "Mountain torrents of the Alps, the Pyrenees and the Carpathians: grey alder and willow scrub on the gravel, boulders and braided bars of white glacier-milk water, sycamore and ash lower down.",
   [100, {"sycamore": 1.5, "ash": 1, "norway_spruce": 1.5, "river_willow": 1, "european_larch": 0.4}, 0.05],
   [1500, {"alder_thicket": 4, "creeping_willow": 2, "arctic_willow": 0.5}, 0.3],
   [9000, {"green_tussock": 3, "meadow_flowers": 1, "fireweed": 0.5}, 0.3],
   [140, {"granite_boulder": 3, "moraine_rubble": 2, "glacial_erratic": 1.5, "log_river": 0.5}], ["grit", 0.9, "7a7670"], [0.5, GREY])
st("pyrenean_subalpine", "some", "The Pyrenees' subalpine forest at about 1600-2400 m (Ordesa, Aigüestortes, the Néouvielle): upright mountain pine (Pinus uncinata, shown by the Scots pine's pictures with the mountain pine as its low form), silver fir and beech below, rhododendron, juniper and bilberry under them.",
   [360, {"scots_pine": 6, "silver_fir": 2, "beech": 0.5, "conifer_snag": 0.4}, 0.1],
   [1000, {"mountain_pine": 2, "alpenrose": 2, "dwarf_juniper": 2, "broom": 0.6}, 0.2],
   [16000, {"bilberry": 2, "green_tussock": 2, "alpine_meadow": 2, "heather": 0.6}, 0.4],
   [140, {"granite_boulder": 2, "limestone_floaters": 2, "talus": 1.5, "log_conifer": 1}], ["moss", 0.6, "5a6040"], [0.25, SCREE])
st("caucasus_forest", "wet", "Forests of the Caucasus' northern and southern slopes: oriental beech, hornbeam and Caucasian oak lower down, Nordmann fir and oriental spruce (the silver fir's and the spruce's pictures) above about 1200 m, maple and ash in the gorges, cherry laurel and rhododendron below.",
   [540, {"beech": 4, "silver_fir": 2.5, "norway_spruce": 1.5, "hornbeam": 1, "sessile_oak": 0.6, "sycamore": 0.6, "conifer_snag": 0.2}],
   [400, {"hazel": 2, "alpenrose": 1, "elder": 0.4}, 0.1], [8000, {"green_tussock": 2, "bracken": 1, "meadow_flowers": 0.4}, 0.1],
   [80, {"log_wet": 2, "log_conifer": 1, "granite_mossy": 1, "limestone_floaters": 0.6}], ["leaves", 1.0, "5a4030"])
st("caucasus_birch_treeline", "some", "The Caucasus' treeline at about 2000-2500 m: crooked Caucasian birch and Litvinov birch (the mountain birch), Sosnowsky's pine on the dry side, rowan, the Caucasian rhododendron's dense thickets, tall-herb meadows.",
   [200, {"mountain_birch": 6, "scots_pine": 1.5, "rowan": 0.5}, 0.08], [1600, {"alpenrose": 4, "dwarf_juniper": 1.5}, 0.3],
   [24000, {"alpine_meadow": 3, "green_tussock": 3, "meadow_flowers": 1.5}, 0.5],
   [120, {"talus": 2, "granite_boulder": 2, "basalt_rock": 1}], ["grass", 0.8, "6a7a44"], [0.3, SCREE])

# ---------------- Iberia's north and the Atlantic mountains ----------------
st("cantabrian_forest", "wet", "Forests of the Cantabrian range, the Basque country and the Picos (the Muniellos, Saja, the Irati beyond): beech on the upper slopes, sessile and pedunculate oak, chestnut and birch lower, holly, hazel and ash, moss and fern; and on the coast and Galicia's hills the eucalyptus and maritime pine plantations that now cover much of it.",
   [540, {"beech": 3, "sessile_oak": 2, "sweet_chestnut": 1.5, "eucalyptus": 1.5, "maritime_pine": 1, "silver_birch": 0.8, "ash": 0.5}],
   [400, {"hazel": 2, "gorse": 1, "strawberry_tree": 0.4, "blackberry": 1}, 0.12],
   [12000, {"bracken": 4, "green_tussock": 2, "heather": 1, "bilberry": 0.6}],
   [70, {"log_wet": 2, "limestone_floaters": 1, "granite_mossy": 1}], ["leaves", 1.0, "5a4030"])
st("galician_plantation", "wet", "The plantations of Atlantic Iberia (Galicia, the Asturian coast, northern and central Portugal: blue gum is about a quarter of Portugal's forest): tall, pale-barked eucalyptus with peeling bark and maritime pine in blocks on every hill, gorse, broom, heather and bracken beneath, burnt patches growing back.",
   [600, {"eucalyptus": 6, "maritime_pine": 3, "pedunculate_oak": 0.4, "conifer_snag": 0.2}],
   [600, {"gorse": 3, "broom": 2, "strawberry_tree": 0.4}, 0.15], [12000, {"bracken": 3, "heather": 2, "green_tussock": 1, "bell_heather": 1}],
   [40, {"log_dry": 2, "granite_boulder": 1}], ["litter", 0.8, "7a6248"])
st("atlantic_iberian_heath", "some", "The heath and gorse of the Atlantic Iberian hills and the Cantabrian and Galician mountains (the Serra do Xurés, the Ancares, the Picos' high pastures, Portugal's Gerês): yellow gorse and broom, heather and bell heather, granite tors, cattle and horses grazing loose, cairns on the passes.",
   [6, {"pedunculate_oak": 1, "silver_birch": 1, "maritime_pine": 1}, 0.0], [1500, {"gorse": 4, "broom": 4, "dwarf_juniper": 0.4}, 0.2],
   [24000, {"heather": 3, "bell_heather": 2, "green_tussock": 2, "bracken": 1, "pasture": 1}, 0.5],
   [80, {"granite_tor": 0.6, "granite_boulder": 2, "granite_sheet": 1, "limestone_floaters": 1, "road_cairn": 0.01}], ["grass", 0.8, "6a6a44"], [0.25, GRANITE])
st("cantabrian_farm", "wet", "Farms of Galicia, Asturias, Cantabria and the Basque country: green meadows and maize for the dairy cattle, small fields of potatoes and kale, vineyards on the Miño and the Basque coast, apple orchards for cider, chestnut and oak, the granite cruceiro at the crossroads.",
   [16, {"sweet_chestnut": 1.5, "pedunculate_oak": 1.5, "wild_apple": 1.5, "eucalyptus": 1, "black_poplar": 0.4}, 0.04],
   [80, {"blackberry": 2, "gorse": 1, "hawthorn": 1, "hazel": 1, "broom": 0.6}, 0.06],
   [42000, {"pasture": 4, "hay_meadow": 2, "corn": 2, "potato": 0.5, "meadow_flowers": 0.4}, 0.85],
   [0.8, {"hay_bales": 1, "wayside_cross": 0.04, "granite_boulder": 0.3}], ["grass", 1.0, MEADOW])

# ---------------- the Mediterranean ----------------
st("maquis", "dry", "Maquis on the acid rocks of the Mediterranean (Corsica, Sardinia, the Maures and Esterel, Calabria, Catalonia's coast, Greece and western Anatolia): a dark, dense evergreen scrub about three metres high of holm oak coppice, strawberry tree, mastic, wild olive, tree heath and cistus, with Aleppo and Turkish pines leaning out of it.",
   [60, {"aleppo_pine": 2, "holm_oak": 2, "olive": 1, "stone_pine": 0.4, "cork_oak": 0.4}, 0.03],
   [3200, {"holm_oak": 2, "strawberry_tree": 2, "mastic": 3, "kermes_oak": 1.5, "cistus": 2, "olive": 1, "broom": 0.6, "phoenician_juniper": 0.3}, 0.4],
   [9000, {"dry_grass": 3, "rosemary": 1, "french_lavender": 0.6, "green_tussock": 0.6}, 0.2],
   [60, {"granite_boulder": 1.5, "limestone_floaters": 1.5, "log_dry": 0.6}], ["grit", 0.8, "8a6a50"], [0.2, GARRIGUE])
st("garrigue", "dry", "Garrigue and phrygana on the limestone (Provence's hills, the Languedoc's causses' edges, the Balearics, Malta, southern Greece, Crete and the Aegean islands): knee-high cushions of kermes oak, rosemary, thyme, French lavender and cistus over bare white rock and red earth, a few Aleppo pines and wild olives, spiny broom.",
   [12, {"aleppo_pine": 3, "olive": 1, "holm_oak": 0.6, "carob": 0.3}, 0.0],
   [2800, {"kermes_oak": 4, "rosemary": 3, "cistus": 2, "broom": 1, "mastic": 1, "phoenician_juniper": 0.4}, 0.3],
   [9000, {"thyme": 3, "french_lavender": 1.5, "dry_grass": 3, "esparto": 0.3}, 0.2],
   [120, {"limestone_floaters": 3, "limestone_karren": 1.5}], ["rock", 0.6, GARRIGUE], [0.4, KARST])
st("holm_oak_forest", "dry", "Holm oak forest (the encinares of Spain and Portugal, the yeuseraies of the Languedoc, the leccete of Italy and Sardinia): a dark, closed, evergreen wood of holm oak, with strawberry tree, mastic, phillyrea and laurustinus below, and downy oak and maple on the deeper soils.",
   [520, {"holm_oak": 8, "sessile_oak": 0.6, "strawberry_tree": 0.5, "cork_oak": 0.3, "aleppo_pine": 0.3}],
   [600, {"strawberry_tree": 2, "mastic": 2, "kermes_oak": 1, "cistus": 0.6}, 0.15], [5000, {"dry_grass": 2, "rosemary": 0.5}, 0.15],
   [50, {"log_dry": 2, "limestone_floaters": 1, "granite_boulder": 0.6}], ["leaves", 0.9, "6a5038"])
st("aleppo_pine_forest", "dry", "Aleppo pine forest (eastern Spain, the Provence hills, the Gargano, the Greek and Turkish shores with the Turkish pine, the Maghreb's Tell and the Aurès): open stands of pale, twisted pines over a garrigue of rosemary, kermes oak, mastic and esparto; burnt slopes growing back.",
   [360, {"aleppo_pine": 8, "holm_oak": 1, "stone_pine": 0.3, "conifer_snag": 0.2}, 0.1],
   [1200, {"rosemary": 2, "kermes_oak": 2, "mastic": 2, "cistus": 1.5, "broom": 0.6}, 0.2],
   [9000, {"dry_grass": 3, "thyme": 1, "esparto": 1}, 0.2],
   [60, {"limestone_floaters": 2, "log_dry": 1}], ["needles", 0.7, "8a7458"], [0.2, GARRIGUE])
st("stone_pine_forest", "dry", "Stone pine woods (the Tierra de Pinares on the Duero sands, Doñana, the Pineta of Ravenna and Rome's coast, the Alentejo coast): flat green umbrellas on thick trunks over sand, with cistus, retama, juniper and lavender beneath.",
   [260, {"stone_pine": 8, "maritime_pine": 1, "holm_oak": 0.6}, 0.1], [600, {"cistus": 2, "retama": 1.5, "phoenician_juniper": 1, "mastic": 1}, 0.12],
   [9000, {"dry_grass": 3, "french_lavender": 1, "thyme": 0.6}, 0.2], [20, {"log_dry": 1}], ["sand", 0.7, "c8b090"])
st("cork_oak_montado", "dry", "Cork oak montado and dehesa on the acid lowlands (the Alentejo, western Extremadura and Andalusia's Sierra Morena and Los Alcornocales, the Maures, Sardinia's Gallura, the Mamora and Kroumirie in North Africa): spreading cork oaks 20-80 to the hectare, their trunks rust-red where the bark has been stripped, over grass that is green in winter and gold by June, cistus and retama in clumps.",
   [60, {"cork_oak": 7, "holm_oak": 2, "stone_pine": 0.3}, 0.3], [400, {"cistus": 4, "retama": 1.5, "strawberry_tree": 0.6, "mastic": 0.6}, 0.08],
   [30000, {"dry_grass": 4, "pasture": 3, "meadow_flowers": 0.6}, 0.6], [6, {"granite_boulder": 1, "log_dry": 0.5}], ["grass", 0.7, "a8946a"])
st("cork_oak_forest", "dry", "Closed cork oak forest of the southern Atlantic hills (Los Alcornocales, the Serra de Monchique and the Caldeirão, the Sierra de Aracena's lower slopes, the Algarve's barrocal edge): cork oaks close together with Portuguese gall oak (the pedunculate oak's pictures) in the damp valleys, wild olive, strawberry tree, heath and laurustinus below, eucalyptus and stone pine planted on the lower hills of Huelva and the Algarve.",
   [300, {"cork_oak": 6, "pedunculate_oak": 1, "olive": 0.6, "eucalyptus": 1, "stone_pine": 0.5, "strawberry_tree": 0.3}],
   [800, {"strawberry_tree": 2, "mastic": 2, "cistus": 2, "kermes_oak": 0.6, "broom": 0.6}, 0.15],
   [9000, {"dry_grass": 2, "bracken": 1.5, "green_tussock": 1, "french_lavender": 0.6}, 0.15],
   [40, {"log_dry": 1.5, "granite_boulder": 0.6, "sandstone_rock": 0.6}], ["leaves", 0.9, "6a5038"])
st("iberian_oak_forest", "some", "The deciduous oak forest of Iberia's inner mountains (the melojares of Gredos, the Sierra de Gata and Francia, the Montes de León, Trás-os-Montes and the Serra da Estrela): Pyrenean oak (the sessile and pedunculate oaks' pictures) in low, dense, often coppiced stands, sweet chestnut round the villages, maritime and Scots pine planted on the slopes, birch and holly in the damp hollows; broom, heath and bracken beneath.",
   [480, {"sessile_oak": 4, "pedunculate_oak": 1.5, "sweet_chestnut": 1.5, "maritime_pine": 1.2, "scots_pine": 0.8, "silver_birch": 0.5, "holm_oak": 0.3}],
   [600, {"broom": 3, "gorse": 1, "hawthorn": 0.6, "cistus": 0.6, "blackberry": 0.6}, 0.12],
   [10000, {"bracken": 3, "green_tussock": 2, "heather": 1, "dry_grass": 0.6}],
   [60, {"granite_boulder": 1.5, "granite_mossy": 1, "log_wet": 1}], ["leaves", 0.9, "5a4030"])
st("holm_oak_dehesa", "dry", "The holm oak dehesa (Extremadura, Salamanca, the Sierra Morena, the Montes de Toledo): wide dark domes of holm oak 20-50 to the hectare over pasture grazed by black pigs, sheep and cattle, retama's green switches and grey cistus clumps, granite boulders; from the road you always see between the trunks to the horizon.",
   [45, {"holm_oak": 9, "cork_oak": 0.5}, 0.3], [300, {"retama": 3, "cistus": 2, "broom": 1}, 0.06],
   [30000, {"dry_grass": 4, "pasture": 3, "meadow_flowers": 0.5}, 0.6], [8, {"granite_boulder": 2, "granite_tor": 0.15}], ["grass", 0.7, DRY])
st("chestnut_forest", "wet", "Sweet chestnut forest (the Cévennes, Corsica's Castagniccia, the Tuscan and Ligurian Apennines, Galicia's soutos, Ticino, the Pontic coast): broad old chestnut trees with spirally furrowed trunks, many coppiced, with oak, beech and hazel, bracken and heather beneath.",
   [460, {"sweet_chestnut": 7, "sessile_oak": 1, "beech": 0.6, "holm_oak": 0.4}], [400, {"hazel": 2, "broom": 1, "strawberry_tree": 0.6, "blackberry": 1}, 0.1],
   [10000, {"bracken": 4, "green_tussock": 2, "heather": 1}], [50, {"log_wet": 2, "granite_mossy": 1}], ["leaves", 1.0, "6a4a30"])
st("olive_grove_country", "dry", "Olive groves where they cover the land (Jaén and Córdoba's sea of olives, Puglia, Messinia and Crete, Lesbos, the Aegean coast of Turkey, the Sahel of Sousse and Sfax): old grey-silver olives in rows at full height on red or pale earth, a little grass and thistle between, a carob, almond or cypress by the farm.",
   [160, {"olive": 9, "almond": 0.4, "carob": 0.3, "italian_cypress": 0.2}, 0.3], [20, {"prickly_pear": 1, "retama": 0.6, "oleander": 0.2}, 0.02],
   [12000, {"dry_grass": 4, "wheat": 0.6, "meadow_flowers": 0.4}, 0.25], [4, {"limestone_floaters": 1}], ["clay", 0.6, TERRA_ROSSA])
st("med_grazing", "dry", "Grazed fallow and old groves of the southern lowlands and hills (the Alentejo's treeless plains, Sicily's interior, Sardinia's Campidano edges, the Murge and Salento, Calabria's Ionian hills): short dry grass and thistles, asphodel, fennel and the tall Ampelodesmos grass on the slopes, old olive, almond and carob trees standing far apart in the fields, prickly pear by the farms, mastic and broom on the stony banks, dry-stone walls.",
   [10, {"olive": 4, "almond": 1, "carob": 0.8, "holm_oak": 0.6, "cork_oak": 0.4}, 0.04],
   [80, {"mastic": 1.5, "prickly_pear": 1, "broom": 0.8, "rosemary": 0.4, "agave": 0.2}, 0.03],
   [28000, {"dry_grass": 4, "pasture": 2, "meadow_flowers": 0.6, "thyme": 0.6, "esparto": 0.3}, 0.4],
   [12, {"limestone_floaters": 2}], ["grass", 0.7, "a8946a"], [0.1, "b0a088"])
st("almond_dryland", "dry", "The dry farming of south-eastern Spain and the Mediterranean's driest coasts (Almería, Murcia, the Altiplano of Granada, inland Alicante, south-eastern Sicily and Malta): almond and carob trees in stony terraces, olives, dry barley, esparto on the hills, prickly pear and agave run wild round the cortijos.",
   [40, {"almond": 5, "olive": 3, "carob": 1.5}, 0.2], [80, {"prickly_pear": 1.5, "agave": 1, "retama": 1, "rosemary": 1}, 0.04],
   [24000, {"wheat": 3, "dry_grass": 3, "esparto": 1, "thyme": 0.4}, 0.5], [20, {"limestone_floaters": 2, "sandstone_buff_rock": 1}], ["grit", 0.7, "b09878"], [0.2, "b0a088"])
st("esparto_steppe", "dry", "Esparto steppe (the Cabo de Gata, the Tabernas desert's edges, the Murcian and Almerian hills, the Baza and Guadix basins, the Maghreb's alfa steppe): stiff grey-green tussocks of esparto over pale stony ground, thyme, rosemary and retama, a few dwarf palms and junipers, bare gullies.",
   [2, {"phoenician_juniper": 1, "aleppo_pine": 0.6}, 0.0], [300, {"retama": 2, "rosemary": 2, "saltbush": 0.5, "agave": 0.3}, 0.05],
   [12000, {"esparto": 6, "thyme": 1.5, "dry_grass": 2}, 0.3], [60, {"limestone_floaters": 2, "sandstone_buff_rock": 1.5, "sandstone_buff_ledge": 0.2}], ["grit", 0.8, "c0a880"], [0.35, "b0a088"])
st("med_river", "dry", "Rivers and ramblas of the Mediterranean (the Guadalquivir's and Ebro's banks, the Provençal and Greek streams, Sicily's and Crete's torrents): white poplar, black poplar and willow where the water lasts, oleander flowering pink in the dry gravel beds, tamarisk, giant reed and bramble.",
   [120, {"black_poplar": 3, "river_willow": 2, "tamarisk": 1.5, "ash": 0.6, "robinia": 0.3}, 0.05],
   [900, {"oleander": 4, "tamarisk": 2, "blackberry": 1.5, "creeping_willow": 0.6}, 0.15],
   [12000, {"reeds": 4, "dry_grass": 3, "cattail": 0.4}, 0.3], [30, {"log_river": 1, "limestone_floaters": 2}], ["grit", 0.7, "a09070"], [0.4, "a8a098"])
st("med_rocky_coast", "dry", "The Mediterranean's rocky shores (the Calanques, the Costa Brava, the Amalfi coast, Dalmatia, Greece's and Turkey's headlands, Malta): limestone and granite headlands with Phoenician juniper, mastic, rosemary and samphire in the spray, Aleppo pines bent seaward, prickly pear and agave run wild.",
   [20, {"aleppo_pine": 4, "stone_pine": 1, "olive": 0.6, "carob": 0.3}, 0.02], [700, {"phoenician_juniper": 2, "mastic": 2, "rosemary": 1.5, "prickly_pear": 1, "agave": 0.6, "saltbush": 0.6}, 0.15],
   [6000, {"dry_grass": 3, "samphire": 1, "thyme": 1}, 0.15],
   [120, {"limestone_karren": 2, "limestone_floaters": 2, "granite_boulder": 1}], ["rock", 0.7, GARRIGUE], [0.4, KARST])
st("med_dunes", "dry", "The Mediterranean's sandy shores (the Gulf of Lion's lidos, Doñana's dunes, the Sardinian and Greek beaches, the Maghreb's coast): marram on the foredunes, Phoenician juniper and mastic on the fixed dunes, stone pine behind, the sand burning white in summer.",
   [12, {"stone_pine": 3, "phoenician_juniper": 1, "tamarisk": 0.5}, 0.0], [400, {"phoenician_juniper": 2, "mastic": 1, "retama": 1}, 0.08],
   [3500, {"marram": 5, "lyme_grass": 0.4, "dry_grass": 1}, 0.1], [3, {"driftwood": 1}], ["sand", 1.0, "e0d0a8"])
st("med_lagoon", "wet", "The Mediterranean's deltas and lagoons (the Camargue, the Ebro delta, the Albufera, Doñana's marismas, the Po delta, the Nestos and Evros deltas): reedbeds, salicornia flats white with salt in summer, tamarisk thickets, flamingos on the étangs.",
   [20, {"tamarisk": 3, "black_poplar": 0.6, "river_willow": 0.6}, 0.02], [500, {"tamarisk": 3, "saltbush": 2}, 0.1],
   [24000, {"reeds": 4, "samphire": 3, "sea_lavender": 1, "cattail": 1, "cordgrass": 0.4}, 0.6], [1, {"driftwood": 0.5}], ["mud", 1.0, "5a5040"])
st("med_rice", "wet", "The Mediterranean's rice paddies (the Vercelli, Novara and Lomellina rice lands of the western Po plain, the Camargue, the Albufera and the Ebro delta, the Guadalquivir marismas, the Tagus and Sado, the Axios and Evros deltas, the Kuban and the Volga delta): flooded fields green in summer, poplar rows on the bunds.",
   [8, {"black_poplar": 3, "lombardy_poplar": 1, "river_willow": 1}, 0.02], [20, {"tamarisk": 0.5, "creeping_willow": 0.5}, 0.02],
   [46000, {"rice_paddy": 8, "reeds": 0.4, "corn": 0.6}, 0.9], E, ["mud", 0.8, "4a4434"])
st("provence_farm", "dry", "Farms of the Languedoc, Provence and the Rhône valley: vineyards by the hundred square kilometres, wheat and sunflowers, the lavandin fields of the Valensole plateau and the Pays de Sault in straight purple rows in July, olive groves, cypress windbreaks and plane avenues, rice in the Camargue.",
   [10, {"olive": 2, "italian_cypress": 2, "almond": 0.6, "lombardy_poplar": 0.6, "holm_oak": 0.6}, 0.03], [30, {"broom": 1, "rosemary": 0.6, "blackberry": 0.6, "oleander": 0.2}, 0.03],
   [44000, {"wheat": 2.5, "sunflower": 1, "lavender_field": 1, "rice_paddy": 0.3, "corn": 0.3, "dry_grass": 5}, 0.88],
   [0.4, {"hay_bales": 1, "wayside_cross": 0.03}], ["crop", 0.9, "a08060"])
st("catalan_farm", "dry", "Farms of Catalonia, Valencia, Murcia's huerta edges and the Balearics: vineyards (the Penedès, Priorat, La Mancha's edge), olives, almond and carob orchards on dry terraces, wheat and barley, irrigated maize and fruit round Lleida, rice in the Ebro delta and the Albufera.",
   [16, {"olive": 3, "almond": 2, "carob": 1, "italian_cypress": 0.4, "black_poplar": 0.4}, 0.04], [30, {"prickly_pear": 0.6, "rosemary": 0.6, "oleander": 0.3, "blackberry": 0.5}, 0.03],
   [44000, {"wheat": 3, "corn": 1, "rice_paddy": 0.6, "sunflower": 0.3, "dry_grass": 3}, 0.88],
   [0.4, {"hay_bales": 1, "limestone_floaters": 0.4}], ["crop", 0.9, "a07a58"])
st("italian_farm", "dry", "Farms of Tuscany, Umbria, Lazio, the Marche and the Abruzzi coast: wheat and sunflowers on the clay hills, vineyards (Chianti, Montepulciano, Orvieto), olive groves on the slopes, cypress rows along the drives and round the farmhouses, maize in the valleys.",
   [14, {"olive": 3, "italian_cypress": 2, "stone_pine": 0.5, "pedunculate_oak": 0.6, "lombardy_poplar": 0.3}, 0.03], [30, {"broom": 1, "blackberry": 0.6, "hawthorn": 0.5, "dog_rose": 0.4}, 0.03],
   [44000, {"wheat": 4, "sunflower": 2, "corn": 0.8, "hay_meadow": 0.6, "dry_grass": 2}, 0.88],
   [0.6, {"hay_bales": 1}], ["crop", 0.9, "8a7458"])
st("po_rice_farm", "wet", "The rice lands of the western Po plain (Vercelli, Novara, the Lomellina): square paddies flooded in May like a chequer of mirrors, poplar plantations in straight rows, maize between.",
   [14, {"black_poplar": 4, "lombardy_poplar": 1, "river_willow": 1, "robinia": 0.4}, 0.03], [20, {"blackberry": 0.6, "elder": 0.4}, 0.02],
   [46000, {"rice_paddy": 7, "corn": 2, "wheat": 0.6}, 0.9], E, ["mud", 0.8, "4a4434"])
st("po_meadow", "some", "The grass of the Po plain (the forage meadows of Parma, Reggio and Cremona that feed the Parmigiano and Grana herds, the old water meadows of Lombardy, the set-aside along the rivers): hay and alfalfa mown four or five times a summer, rows of poplars and willows along every ditch, black locust and elder in the hedges, the hay in bales.",
   [12, {"black_poplar": 3, "lombardy_poplar": 1.5, "river_willow": 1, "robinia": 0.8, "pedunculate_oak": 0.5}, 0.03],
   [30, {"elder": 1, "blackberry": 1, "hawthorn": 0.6, "dog_rose": 0.4}, 0.03],
   [40000, {"hay_meadow": 5, "pasture": 1, "meadow_flowers": 1, "green_tussock": 1}, 0.75],
   [1, {"hay_bales": 1, "wayside_cross": 0.01}], ["grass", 1.0, MEADOW])
st("po_farm", "some", "Farms of the Po plain from Lombardy to the delta: maize and wheat, soy and sugar beet, vineyards on the Lambrusco and Prosecco plains, poplar plantations in ranks, Lombardy poplars and plane rows along the canals, the hay in bales.",
   [12, {"black_poplar": 3, "lombardy_poplar": 2, "robinia": 0.8, "pedunculate_oak": 0.4}, 0.03], [20, {"elder": 0.8, "blackberry": 0.6, "hawthorn": 0.4}, 0.02],
   [46000, {"corn": 4, "wheat": 3, "sugar_beet": 0.8, "hay_meadow": 0.6, "rice_paddy": 0.3, "meadow_flowers": 0.8}, 0.9],
   [0.5, {"hay_bales": 1}], ["crop", 1.0, "6a5840"])
st("south_med_farm", "dry", "Farms of the south (Sicily, Sardinia, Puglia, Basilicata, Calabria, Malta, Crete, Cyprus): durum wheat on the bare hills, vineyards, olive and almond trees, carobs in the field corners, prickly pear hedges and agaves gone wild, cypress by the farms.",
   [14, {"olive": 4, "almond": 1.5, "carob": 1, "italian_cypress": 0.5}, 0.04], [40, {"prickly_pear": 2, "agave": 0.6, "mastic": 0.5, "oleander": 0.2}, 0.04],
   [44000, {"wheat": 5, "dry_grass": 3, "sunflower": 0.2}, 0.85],
   [1, {"limestone_floaters": 1, "hay_bales": 0.4}], ["crop", 0.9, "a08060"])
st("aegean_farm", "dry", "Farms of Greece's plains and western Anatolia's valleys (Thessaly, Macedonia's plains, the Menderes and Gediz valleys): wheat and cotton (the maize stands for it), sunflower, sultana vineyards round Manisa, olives and figs, tobacco, poplar rows by the irrigation canals.",
   [12, {"olive": 3, "lombardy_poplar": 1, "black_poplar": 1, "italian_cypress": 0.4, "almond": 0.4}, 0.03], [20, {"oleander": 0.6, "prickly_pear": 0.4, "blackberry": 0.4}, 0.02],
   [44000, {"wheat": 4, "corn": 2.5, "sunflower": 0.8, "rice_paddy": 0.2, "dry_grass": 1.2}, 0.88],
   [0.5, {"hay_bales": 1}], ["crop", 0.9, "8a7458"])
st("meseta_farm", "dry", "The meseta's cereal steppe (Tierra de Campos, the Duero plain, La Mancha, Teruel's and Soria's plateaux, the Ebro's dry lands): an ocean of wheat and barley, green in April and gold in June, sunflowers, La Mancha's vineyards in low bush rows, a lone holm oak or juniper, straw stacked in huge rectangles.",
   [3, {"holm_oak": 3, "spanish_juniper": 1, "almond": 0.6, "black_poplar": 0.5}, 0.01], [10, {"retama": 1, "dog_rose": 0.4}, 0.01],
   [46000, {"wheat": 6, "sunflower": 1.2, "corn": 0.3, "sugar_beet": 0.15, "dry_grass": 1.2}, 0.9],
   [0.6, {"hay_bales": 1}], ["crop", 0.9, "a8865a"])
st("alcarria_farm", "dry", "Farms of the Alcarria and the Iberian range's plateaux (Brihuega, Cuenca, Teruel): wheat and barley, the lavandin fields of Brihuega in straight purple rows in July, sunflowers, almond trees on the slopes, Spanish junipers and holm oaks left standing.",
   [6, {"almond": 2, "holm_oak": 1.5, "spanish_juniper": 1}, 0.02], [15, {"retama": 1, "rosemary": 0.5}, 0.01],
   [44000, {"wheat": 5, "lavender_field": 1.5, "sunflower": 1, "meadow_flowers": 0.3}, 0.88],
   [0.5, {"hay_bales": 1}], ["crop", 0.9, "a8865a"])
st("andalusia_farm", "dry", "Farms of the Guadalquivir and the Andalusian countryside: wheat and sunflower on the rolling campiña, cotton and maize on the irrigated valley floor, olive groves wherever the land rises, rice in the marismas below Seville, oleander in the ditches, a white cortijo with its palm and cypress.",
   [20, {"olive": 6, "italian_cypress": 0.4, "black_poplar": 0.4, "holm_oak": 0.4}, 0.05], [30, {"oleander": 1, "retama": 1, "prickly_pear": 0.6}, 0.03],
   [46000, {"wheat": 4, "sunflower": 3, "corn": 1, "rice_paddy": 0.4}, 0.9],
   [0.4, {"hay_bales": 1}], ["crop", 0.9, "a8865a"])
st("alentejo_farm", "dry", "Farms of the Alentejo, the Ribatejo and western Andalusia: wheat and pasture among cork and holm oaks, rice and tomato and maize on the Tagus and Sado lowlands, vineyards and olive groves round Évora and Beja.",
   [14, {"cork_oak": 3, "holm_oak": 2, "olive": 2, "stone_pine": 0.5, "eucalyptus": 0.5}, 0.03], [30, {"cistus": 1, "retama": 1, "blackberry": 0.4}, 0.03],
   [44000, {"wheat": 3, "pasture": 2, "corn": 1.2, "rice_paddy": 0.6, "sunflower": 0.4, "dry_grass": 1}, 0.88],
   [0.4, {"hay_bales": 1}], ["crop", 0.9, "a08060"])
st("sabinar", "dry", "Spanish juniper woodland (the sabinares of Soria, Teruel, Guadalajara and Cuenca, the Calatayud and Maestrazgo's high plateaux, the Atlas' thurifer, and the tree junipers of Anatolia and Crimea): dark, conical, many-trunked junipers standing apart on stony limestone, a few holm oaks, thyme, lavender and grass between, very cold winters.",
   [90, {"spanish_juniper": 8, "holm_oak": 1.5, "scots_pine": 0.4}, 0.2], [300, {"dwarf_juniper": 2, "rosemary": 0.6, "kermes_oak": 0.6}, 0.06],
   [14000, {"dry_grass": 3, "thyme": 2, "steppe_fescue": 1, "french_lavender": 0.4}, 0.3],
   [80, {"limestone_floaters": 3, "limestone_karren": 0.6}], ["grit", 0.7, "a08a70"], [0.3, KARST])
st("meseta_scrub", "dry", "The meseta's open hills and treeless grazing where the plough does not go (and the pseudo-steppe of the Llanos de Cáceres and La Serena): dry grass, thyme, lavender and sage cushions, retama along the verges, scattered holm oaks and junipers, gypsum and marl showing through.",
   [6, {"holm_oak": 3, "spanish_juniper": 1}, 0.0], [600, {"retama": 2, "rosemary": 1.5, "kermes_oak": 1, "broom": 0.6}, 0.08],
   [16000, {"dry_grass": 4, "thyme": 2.5, "pasture": 1, "french_lavender": 0.8, "esparto": 0.5, "steppe_fescue": 0.6}, 0.35],
   [40, {"limestone_floaters": 2, "sandstone_buff_rock": 0.6}], ["grit", 0.7, "a89878"], [0.25, "b0a088"])
st("iberian_pine_forest", "some", "Pine forest of the Iberian mountains (Scots pine on the Guadarrama and the Urbión, black pine in the Serranía de Cuenca and the Cazorla, maritime pine on the red sandstone (rodeno) of Albarracín): open, straight pines on rock and sand, juniper, broom and lavender beneath.",
   [420, {"scots_pine": 5, "maritime_pine": 2, "holm_oak": 0.6, "spanish_juniper": 0.4}, 0.1], [500, {"dwarf_juniper": 2, "broom": 2, "cistus": 0.6}, 0.1],
   [10000, {"dry_grass": 3, "thyme": 1, "french_lavender": 0.6, "green_tussock": 1}, 0.2],
   [90, {"granite_boulder": 1.5, "limestone_floaters": 1.5, "sandstone_red_rock": 0.6, "sandstone_red_ledge": 0.3, "log_conifer": 0.6}], ["needles", 0.7, "7a6248"], [0.2, GREY])
st("oromed_scrub", "dry", "The high Mediterranean mountains above the trees (the Sierra Nevada, Gredos, the Sierra de Guadarrama's crest, the Maestrazgo, Corsica's and Crete's high ground, the Taurus, the Atlas): rounded cushions of broom and dwarf juniper, thorny hedgehog shrubs and thyme, fescue tufts, rock and scree.",
   [3, {"scots_pine": 1, "spanish_juniper": 0.5}, 0.0], [1600, {"dwarf_juniper": 3, "broom": 3, "kermes_oak": 0.4}, 0.2],
   [14000, {"steppe_fescue": 3, "dry_grass": 2, "thyme": 1.5, "alpine_meadow": 0.6}, 0.3],
   [200, {"talus": 3, "granite_boulder": 1.5, "limestone_floaters": 2, "snow_patch": 0.4, "road_cairn": 0.01}], ["grit", 0.8, "7a7670"], [0.5, SCREE])
st("oromed_summit", "dry", "Summits of the southern mountains (Mulhacén and Veleta, Olympus, the Lefka Ori, Etna's and the Taurus' tops): bare scree and frost-shattered rock, cushion plants far apart, snow fields into June.",
   E, [60, {"dwarf_juniper": 1}, 0.0], [2000, {"steppe_fescue": 2, "alpine_meadow": 1}, 0.05],
   [300, {"talus": 6, "moraine_rubble": 1, "limestone_floaters": 1, "granite_boulder": 1, "snow_patch": 2, "road_cairn": 0.006}], ["rock", 1.0, "6a6660"], [0.85, SCREE])
st("etna_lava", "dry", "Etna's upper slopes and the other bare volcanoes (Vesuvius' cone, Stromboli, Santorini's caldera rim, Nisyros): black and red-brown lava flows and cinder, Etna's milkvetch cushions and sorrel in patches.",
   E, [80, {"broom": 1, "dwarf_juniper": 0.5}, 0.0], [600, {"dry_grass": 1, "moss_carpet": 0.3}, 0.0],
   [280, {"lava_aa": 6, "basalt_heap": 2, "basalt_rock": 1}], ["clinker", 1.0, "3a2e2a"], [0.6, BASALT])
st("badlands", "dry", "Clay and gypsum badlands (the Bardenas Reales, the Tabernas desert, the Monegros, Aragon's and Murcia's gypsum hills, the Cappadocian and Anatolian marls): bare buff and grey clay cut into gullies and flat-topped cabezos, saltbush and thyme on the flats, a few Aleppo pines and junipers.",
   [2, {"aleppo_pine": 1, "phoenician_juniper": 1}, 0.0], [200, {"saltbush": 2, "rosemary": 1, "retama": 1, "wormwood": 1}, 0.04],
   [3000, {"dry_grass": 3, "esparto": 1, "thyme": 1}, 0.08],
   [40, {"sandstone_buff_rock": 3, "sandstone_buff_ledge": 0.6, "limestone_floaters": 0.6}], ["clay", 1.0, "b8a07c"], [0.2, "c0a888"])
st("corsican_pine_forest", "some", "The mountain forests of Corsica and Calabria's Sila and Aspromonte: tall Laricio pine (the Scots pine's pictures), beech and silver fir, with the Corsican alder's scrub (the green alder) above the treeline at about 1800 m.",
   [460, {"scots_pine": 6, "beech": 2, "silver_fir": 1.5, "conifer_snag": 0.3}], [400, {"alder_thicket": 2, "dwarf_juniper": 1, "broom": 1}, 0.1],
   [8000, {"green_tussock": 2, "bracken": 1.5, "dry_grass": 1}, 0.15], [120, {"granite_boulder": 2, "granite_mossy": 1.5, "granite_tor": 0.3, "log_conifer": 1}], ["needles", 0.8, "6a5038"], [0.2, GRANITE])

# ---------------- the stand-in country: Anatolia, the Caucasus' south, Iran and the Caspian's far shores ----------------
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
st("anatolian_farm", "dry", "Farms of the Anatolian plateau, Armenia's and Azerbaijan's valleys and the Iranian highlands: wheat and barley to the horizon, sugar beet and sunflower on the irrigated land, Lombardy poplar rows round the villages and along the canals, apricot and almond orchards, vineyards on the hills.",
   [6, {"lombardy_poplar": 3, "black_poplar": 1, "almond": 1, "russian_olive": 0.6, "river_willow": 0.4}, 0.02], [10, {"wormwood": 1, "dog_rose": 0.4}, 0.01],
   [44000, {"wheat": 6, "sugar_beet": 0.6, "sunflower": 0.6, "corn": 0.3, "dry_grass": 0.4}, 0.88],
   [0.4, {"hay_bales": 1}], ["crop", 0.9, "8a7458"])
st("anatolian_oak_woodland", "dry", "The open oak and juniper woodland of the Anatolian and Zagros mountains' flanks (the Lebanon, Brant's and Valonia oaks, the Persian oak of the Zagros, with Greek and Syrian juniper and wild pistachio, almond and pear): low, wide-spaced, often lopped oaks over dry grass and thorny scrub.",
   [140, {"sessile_oak": 4, "holm_oak": 2, "spanish_juniper": 1.5, "almond": 0.6, "wild_apple": 0.3}, 0.1], [500, {"hawthorn": 1, "dog_rose": 1, "kermes_oak": 1, "dwarf_juniper": 0.6}, 0.1],
   [16000, {"dry_grass": 3, "steppe_fescue": 2, "thyme": 0.6}, 0.3], [60, {"limestone_floaters": 2, "log_dry": 0.6}], ["grit", 0.6, "9a7a5a"], [0.25, "a8907a"])
st("east_anatolian_meadow", "some", "The high pastures of eastern Anatolia, Armenia and the Lesser Caucasus (Erzurum, Kars, Ardahan, the Elburz's alpine belt): wide green and flower-rich grassland on volcanic ground, cut for hay, grazed by the nomads' flocks in summer, basalt boulders.",
   E, [80, {"dwarf_juniper": 1, "dog_rose": 0.6}, 0.03], [30000, {"alpine_meadow": 3, "pasture": 3, "meadow_flowers": 1.5, "steppe_fescue": 1}, 0.55],
   [60, {"basalt_rock": 2, "basalt_heap": 0.6, "talus": 1}], ["grass", 0.8, "6a7a44"], [0.25, BASALT])
st("caucasus_steppe_farm", "dry", "Farms of Georgia's and Azerbaijan's lowlands and the Kura-Araz valley (Kakheti's vineyards, the Shirvan and Mil steppes): wheat, cotton and maize under irrigation, vineyards and pomegranates, poplar rows, the wormwood steppe between.",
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

# ---------------- North Africa, the stand-in country south of the sea ----------------
st("maghreb_farm", "dry", "Farms of the Maghreb's Tell (northern Morocco, the Algerian coast and the Mitidja, Tunisia's Medjerda and Cap Bon): wheat and barley on the plains and hills, olive trees in the fields and in groves, vineyards, prickly pear hedges round the farmsteads, eucalyptus rows along the roads.",
   [12, {"olive": 4, "eucalyptus": 1.5, "carob": 0.4, "italian_cypress": 0.3}, 0.03], [40, {"prickly_pear": 3, "agave": 1, "retama": 0.6}, 0.04],
   [44000, {"wheat": 6, "dry_grass": 1.2}, 0.85], [0.2, {"limestone_floaters": 1}], ["crop", 0.9, "9a7050"])
st("maghreb_steppe", "dry", "The alfa and wormwood steppe of the High Plateaux and the Tunisian steppe (Kasserine, Sidi Bouzid, the Hodna): esparto tussocks and white wormwood over pale crusted ground, Aleppo pine on the djebels, olive plantations in the Sahel of Sfax.",
   [3, {"olive": 2, "aleppo_pine": 1}, 0.0], [300, {"wormwood": 2, "saltbush": 2, "retama": 1}, 0.04],
   [9000, {"esparto": 5, "dry_grass": 3, "wormwood": 1}, 0.2], [40, {"limestone_floaters": 2, "sandstone_buff_rock": 1.5}], ["grit", 0.8, "c0a880"], [0.3, "b0a088"])
st("north_saharan_reg", "dry", "The Sahara's northern edge (the chotts' fringe, the Nefzaoua and the Grand Erg's edge south of Tunisia and Algeria): bare gravel and sand, a saltbush or a tuft of drinn to the hectare, dunes, salt crust.",
   E, [10, {"saltbush": 2, "tamarisk": 0.5}, 0.0], [300, {"dry_grass": 2, "esparto": 0.3}, 0.0],
   [10, {"sandstone_buff_rock": 1, "limestone_floaters": 0.6}], ["grit", 0.9, "b8986c"], [0.5, "8a7458"])
st("pontic_coast", "dry", "The shores of the Black Sea, the Sea of Azov and the Caspian (the Kinburn and Arabat spits, the Dobruja's and Crimea's beaches, the Caspian's sandy coast): shell and sand beaches, sea kale and lyme grass, saltwort, tamarisk and sea buckthorn, reeds at the limans.",
   [3, {"tamarisk": 2, "russian_olive": 1, "black_poplar": 0.3}, 0.0], [300, {"tamarisk": 2, "sea_buckthorn": 1.5, "saltbush": 1.5}, 0.06],
   [8000, {"lyme_grass": 2, "dry_grass": 3, "samphire": 1, "reeds": 1, "marram": 0.6}, 0.2], [2, {"driftwood": 1}], ["sand", 0.9, "c8b898"])
st("crimean_farm", "dry", "Farms of the Crimea and the Black Sea's northern shore (the Kerch and Taman peninsulas, Bessarabia's south): wheat and sunflower, vineyards on the southern coast and round Sevastopol and Taman, the lavender fields of Bakhchysarai and the Crimean foothills, orchards, poplar and black locust windbreaks.",
   [8, {"robinia": 2, "black_poplar": 1.5, "lombardy_poplar": 1, "wild_apple": 0.6, "almond": 0.4}, 0.02], [15, {"dog_rose": 1, "blackthorn": 0.6, "wormwood": 0.6}, 0.02],
   [44000, {"wheat": 4, "sunflower": 2, "lavender_field": 0.8, "corn": 0.6, "dry_grass": 1.5}, 0.88], [0.4, {"hay_bales": 1}], ["crop", 0.9, CHERNOZEM])

# ---------------- the ecoregions ----------------
R = {}
def region(plain, base=None, **more):
    return dict(dict(base or {}, plain=plain), **more)

# the Arctic (the four Bering-side regions have no land on this map: listed so that every ecoregion has an entry)
tundra = {"swamp": "tundra_bog", "creek": "fell_stream", "coast": "arctic_coast", "sand": "arctic_coast", "salt": "salt_marsh", "mangrove": "salt_marsh", "ice": "ice_cap"}
R["Kalaallit Nunaat Arctic steppe"] = region("arctic_barren", tundra, coast="arctic_barren", sand="arctic_barren", high=[[700, "fell_high"]])
R["Rock and Ice"] = {"plain": "ice_cap", "ice": "ice_cap", "rock": "fell_high"}
R["Russian Arctic desert"] = {"plain": "jan_mayen", "ice": "ice_cap", "coast": "jan_mayen"}   # on this map: Jan Mayen
R["Wrangel Island Arctic desert"] = region("arctic_barren", tundra)
R["Aleutian Islands tundra"] = region("shrub_tundra", tundra)
R["Chukchi Peninsula tundra"] = region("shrub_tundra", tundra)
R["Russian Bering tundra"] = region("shrub_tundra", tundra)
R["Kola Peninsula tundra"] = region("shrub_tundra", tundra, dense=[0.25, "forest_tundra"], high=[[350, "fell_heath"], [750, "fell_high"]])
R["Northwest Russian-Novaya Zemlya tundra"] = region("shrub_tundra", tundra, dense=[0.25, "forest_tundra"], high=[[400, "fell_heath"], [800, "fell_high"]])
# Iceland and the Faroes
R["Iceland boreal birch forests and alpine tundra"] = {"plain": "iceland_heath", "dense": [0.2, "iceland_birch"], "rock": "iceland_moss_lava", "sand": "iceland_sandur", "swamp": "iceland_mire",
    "farm": "iceland_farm", "coast": "iceland_coast", "creek": "fell_stream", "ice": "ice_cap", "salt": "iceland_sandur", "high": [[600, "iceland_highland"]]}
R["Faroe Islands boreal grasslands"] = {"plain": "faroe_grassland", "coast": "iceland_coast", "farm": "iceland_farm", "swamp": "iceland_mire", "creek": "fell_stream", "high": [[400, "iceland_highland"]]}
# the Scandes and the taiga; the fells' belts fall northward, so the montane birch region and the taiga are cut in two
fells = {"swamp": "fell_bog", "creek": "fell_stream", "farm": "fjord_farm", "coast": "norwegian_coast", "ice": "ice_cap"}
R["Scandinavian Montane Birch forest and grasslands"] = {"split": {"lat": 65.5, "north": "Scandinavian Montane Birch forest and grasslands, Lapland and Finnmark", "south": "Scandinavian Montane Birch forest and grasslands, the southern Scandes"}}
R["Scandinavian Montane Birch forest and grasslands, the southern Scandes"] = region("fell_birch", fells, open=[0.1, "fell_heath"], dense=[0.45, "fjord_forest"], high=[[1000, "fell_heath"], [1500, "fell_high"]])
R["Scandinavian Montane Birch forest and grasslands, Lapland and Finnmark"] = region("fell_birch", fells, open=[0.1, "fell_heath"], dense=[0.45, "taiga_north"], high=[[600, "fell_heath"], [1000, "fell_high"]])
R["Scandinavian coastal conifer forests"] = region("fjord_forest", fells, open=[0.2, "norwegian_coast"], high=[[500, "fell_birch"], [500, "fjord_forest", 0.5], [850, "fell_heath"], [1250, "fell_high"]])
taiga = {"creek": "taiga_river", "swamp": "taiga_bog", "farm": "taiga_farm", "coast": "bothnian_coast", "sand": "taiga_pine", "ice": "ice_cap", "salt": "salt_marsh", "mangrove": "salt_marsh"}
R["Scandinavian and Russian taiga"] = {"split": {"lat": 64.5, "north": "Scandinavian and Russian taiga, the northern taiga", "south": "Scandinavian and Russian taiga, the middle and southern taiga"}}
R["Scandinavian and Russian taiga, the northern taiga"] = region("taiga_north", taiga, open=[0.15, "forest_tundra"], swamp="fell_bog",
    high=[[400, "fell_birch"], [400, "taiga_north", 0.4], [650, "fell_heath"], [1000, "fell_high"]])
# the map cannot tell pine from spruce: the closest forest is the spruce, the rest the pine (most of Finland's and
# Sweden's forest is pine, most of Russia's taiga, whose cover reads closer, is spruce)
R["Scandinavian and Russian taiga, the middle and southern taiga"] = region("taiga_pine", taiga, open=[0.25, "taiga_clearing"], dense=[0.93, "taiga_spruce"],
    high=[[650, "fell_birch"], [650, "taiga_pine", 0.4], [900, "fell_heath"], [1250, "fell_high"]])
# cut at 55.5 N: the Southern Urals are broadleaved and birch-pine forest among the forest steppe's farms, the middle and
# northern Urals the dark taiga
R["Urals montane forest and taiga"] = {"split": {"lat": 55.5, "north": "Urals montane forest and taiga, the middle and northern Urals", "south": "Urals montane forest and taiga, the Southern Urals"}}
R["Urals montane forest and taiga, the middle and northern Urals"] = region("urals_taiga", taiga, open=[0.3, "taiga_clearing"], high=[[800, "urals_subalpine"], [800, "urals_taiga", 0.5], [1050, "fell_high"]])
R["Urals montane forest and taiga, the Southern Urals"] = {"plain": "urals_south_forest", "open": [0.3, "meadow_steppe"], "farm": "forest_steppe_farm", "creek": "taiga_river", "swamp": "reed_fen",
    "high": [[750, "urals_taiga", 0.3], [1100, "urals_subalpine"], [1300, "fell_high"]]}
R["West Siberian taiga"] = region("urals_taiga", taiga, open=[0.3, "taiga_clearing"])
# the British Isles: Ireland's farms are grass, Britain's east is arable, so the Celtic broadleaf region is cut at 5.8 W
brit = {"coast": "atlantic_cliff_coast", "sand": "atlantic_dunes", "salt": "salt_marsh", "mangrove": "salt_marsh", "creek": "lowland_river", "swamp": "raised_bog"}
R["Celtic broadleaf forests"] = {"split": {"lon": -5.8, "west": "Celtic broadleaf forests, Ireland", "east": "Celtic broadleaf forests, Wales, England and the Scottish lowlands"}}
R["Celtic broadleaf forests, Ireland"] = region("celtic_pasture", brit, farm="irish_farm", dense=[0.4, "sitka_plantation"],
    high=[[300, "heather_moor"], [300, "sitka_plantation", 0.35], [750, "highland_high"]])
R["Celtic broadleaf forests, Wales, England and the Scottish lowlands"] = region("celtic_pasture", brit, farm="british_farm", dense=[0.4, "english_woodland"],
    high=[[150, "atlantic_oakwood", 0.4], [200, "sitka_plantation", 0.5], [350, "heather_moor"], [350, "sitka_plantation", 0.35], [800, "highland_high"]])
# the hedgerow trees count as tree cover, so the open grass reaches 0.4; the beech hangers are the chalk's and the
# Chilterns' (from 140 m), the low woods mixed oak
R["English Lowlands beech forests"] = region("english_woodland", brit, open=[0.4, "celtic_pasture"], farm="british_farm", coast="atlantic_coast", swamp="reed_fen",
    high=[[140, "beech_forest", 0.4]])
R["Caledon conifer forests"] = region("heather_moor", brit, dense=[0.3, "caledonian_pinewood"], farm="irish_farm", swamp="blanket_bog", creek="fell_stream",
    high=[[250, "heather_moor"], [250, "sitka_plantation", 0.5], [800, "highland_high"]])
# the land cover calls bog, rough grazing and good pasture alike grass, so the region is cut at 3.55 W: the crofting west
# (the Hebrides, Wester Ross, Sutherland and the Flow Country, the Irish west) is rough grazing by the shore and blanket
# bog inland and above; Caithness' east, Orkney and Shetland are farmed grass, with heather and bog on the hill
R["North Atlantic moist mixed forests"] = {"split": {"lon": -3.55, "west": "North Atlantic moist mixed forests, the Hebrides, Sutherland and the Irish west",
    "east": "North Atlantic moist mixed forests, Orkney, Shetland and Caithness"}}
R["North Atlantic moist mixed forests, the Hebrides, Sutherland and the Irish west"] = region("atlantic_rough_grazing", brit, dense=[0.3, "sitka_plantation"], farm="irish_farm",
    swamp="blanket_bog", creek="fell_stream", sand="machair",
    high=[[60, "blanket_bog"], [60, "sitka_plantation", 0.3], [300, "heather_moor"], [300, "sitka_plantation", 0.3], [600, "highland_high"]])
R["North Atlantic moist mixed forests, Orkney, Shetland and Caithness"] = region("northern_isles_pasture", brit, dense=[0.3, "sitka_plantation"], farm="irish_farm",
    swamp="blanket_bog", creek="fell_stream", sand="machair", high=[[90, "atlantic_rough_grazing"], [150, "blanket_bog"], [250, "heather_moor"]])
# the North European Plain, the Atlantic lowlands and the western uplands
plains = {"creek": "lowland_river", "swamp": "raised_bog", "salt": "salt_marsh", "mangrove": "salt_marsh", "coast": "atlantic_coast", "sand": "atlantic_dunes"}
# cut at 0 (Greenwich): west of it the bocage of Brittany, Lower Normandy, Maine, Anjou and the Vendée, whose hedges the
# land cover counts as trees, so that only the thickest tree cover is wood; east of it the open fields of the Paris basin,
# Picardy, Flanders, the Netherlands and north-west Germany
R["European Atlantic mixed forests"] = {"split": {"lon": 0.0, "west": "European Atlantic mixed forests, the bocage west", "east": "European Atlantic mixed forests, the open fields and the Low Countries"}}
R["European Atlantic mixed forests, the bocage west"] = region("oak_hornbeam_forest", plains, open=[0.45, "bocage_pasture"], farm="bocage_farm", swamp="reed_fen", coast="atlantic_cliff_coast")
R["European Atlantic mixed forests, the open fields and the Low Countries"] = region("oak_hornbeam_forest", plains, open=[0.3, "bocage_pasture"], farm="open_field_farm", swamp="reed_fen")
# cut at 11 E: Denmark's and Schleswig-Holstein's beech woods west of it; Mecklenburg's, Brandenburg's and Pomerania's
# forest east of it is mostly pine, the beech kept to the moraines by the coast
R["Baltic mixed forests"] = {"split": {"lon": 11.0, "west": "Baltic mixed forests, Denmark and Schleswig-Holstein", "east": "Baltic mixed forests, Mecklenburg and Pomerania"}}
R["Baltic mixed forests, Denmark and Schleswig-Holstein"] = region("beech_forest", plains, open=[0.3, "northern_pasture"], farm="northern_farm")
R["Baltic mixed forests, Mecklenburg and Pomerania"] = region("central_mixed_forest", plains, open=[0.3, "northern_pasture"], farm="northern_farm", high=[[100, "beech_forest", 0.5]])
# cut at 28 E: west of it southern Sweden, Norway's south-east and the Baltic states, east of it the Russian north-west and the Volga
R["Sarmatic mixed forests"] = {"split": {"lon": 28.0, "west": "Sarmatic mixed forests, southern Sweden and the Baltic states", "east": "Sarmatic mixed forests, Russia"}}
R["Sarmatic mixed forests, southern Sweden and the Baltic states"] = region("sarmatic_forest", plains, open=[0.3, "northern_pasture"], farm="northern_farm", coast="bothnian_coast", creek="taiga_river", sand="atlantic_dunes")
R["Sarmatic mixed forests, Russia"] = region("sarmatic_forest", plains, open=[0.3, "northern_pasture"], farm="central_farm", creek="taiga_river", sand="pine_heath_forest")
# on this map the region also takes in Moldavia, Moldova and the Wallachian plain: cut at 48 N
R["Central European mixed forests"] = {"split": {"lat": 48.0, "north": "Central European mixed forests, Germany's east, Poland, Belarus and Ukraine's west",
    "south": "Central European mixed forests, Wallachia, Moldavia and Moldova"}}
R["Central European mixed forests, Germany's east, Poland, Belarus and Ukraine's west"] = region("central_mixed_forest", plains, open=[0.3, "northern_pasture"], farm="central_farm",
    sand="lowland_heath", high=[[700, "montane_spruce", 0.4]])
R["Central European mixed forests, Wallachia, Moldavia and Moldova"] = region("oak_hornbeam_forest", plains, open=[0.3, "puszta"], farm="pannonian_farm", swamp="reed_fen", coast="pontic_coast",
    high=[[250, "carpathian_hay_meadow"], [250, "oak_hornbeam_forest", 0.3], [550, "beech_forest", 0.3]])
# cut at 7.5 E: France's, Belgium's and Luxembourg's oak and beech woods and bocage pasture west of it; east of it the
# planted spruce of southern Germany, Bohemia and Austria, and the meadow orchards
R["Western European broadleaf forests"] = {"split": {"lon": 7.5, "west": "Western European broadleaf forests, France, Belgium and Luxembourg",
    "east": "Western European broadleaf forests, southern Germany, Bohemia and Austria"}}
R["Western European broadleaf forests, France, Belgium and Luxembourg"] = region("oak_hornbeam_forest", plains, open=[0.3, "bocage_pasture"], farm="western_farm", sand="pine_heath_forest",
    high=[[400, "beech_forest", 0.3], [600, "beech_fir_forest", 0.3], [1000, "alm_pasture"], [1000, "montane_spruce", 0.3], [1400, "alpine_grassland"]])
R["Western European broadleaf forests, southern Germany, Bohemia and Austria"] = region("central_spruce_forest", plains, open=[0.3, "meadow_orchard"], farm="western_farm", sand="pine_heath_forest",
    high=[[600, "beech_fir_forest", 0.3], [1000, "alm_pasture"], [1000, "montane_spruce", 0.3], [1400, "alpine_grassland"]])
# the Alps, the Pyrenees, the Carpathians and the Balkan ranges
alps = {"open": [0.3, "alpine_valley_meadow"], "farm": "alpine_farm", "creek": "alpine_stream", "swamp": "raised_bog", "ice": "ice_cap"}
R["Alps conifer and mixed forests"] = region("beech_fir_forest", alps, high=[[1200, "alm_pasture"], [1200, "montane_spruce", 0.3], [1800, "krummholz_belt"], [1800, "larch_arolla", 0.25],
    [2300, "alpine_grassland"], [2750, "alpine_rock"]])
R["Pyrenees conifer and mixed forests"] = region("beech_fir_forest", alps, high=[[1600, "alm_pasture"], [1600, "pyrenean_subalpine", 0.25], [2300, "alpine_grassland"], [2800, "alpine_rock"]])
R["Carpathian montane forests"] = region("beech_fir_forest", alps, open=[0.3, "carpathian_hay_meadow"], farm="carpathian_farm",
    high=[[1200, "carpathian_hay_meadow"], [1200, "montane_spruce", 0.3], [1550, "carpathian_treeline"], [1850, "balkan_alpine"], [2300, "alpine_rock"]])
R["Dinaric Mountains mixed forests"] = region("dinaric_karst_forest", alps, open=[0.3, "karst_pasture"], farm="mountain_village_farm",
    high=[[1300, "montane_spruce", 0.3], [1650, "carpathian_treeline"], [1900, "balkan_alpine"]])
R["Rodope montane mixed forests"] = region("beech_fir_forest", alps, open=[0.3, "carpathian_hay_meadow"], farm="mountain_village_farm",
    high=[[1100, "balkan_pine_forest", 0.3], [1500, "balkan_alpine"], [1500, "montane_spruce", 0.3], [2050, "carpathian_treeline"], [2300, "balkan_alpine"], [2700, "alpine_rock"]])
R["Pindus Mountains mixed forests"] = region("submediterranean_oakwood", alps, open=[0.3, "karst_pasture"], farm="mountain_village_farm", creek="med_river",
    high=[[800, "beech_fir_forest", 0.3], [1100, "greek_fir_forest", 0.3], [1500, "balkan_pine_forest", 0.3], [1800, "balkan_alpine"]])
R["Balkan mixed forests"] = {"plain": "submediterranean_oakwood", "open": [0.3, "balkan_pasture"], "farm": "balkan_farm", "creek": "lowland_river", "swamp": "reed_fen",
    "coast": "pontic_coast", "sand": "med_dunes", "salt": "med_lagoon", "high": [[500, "carpathian_hay_meadow"], [500, "submediterranean_oakwood", 0.3], [800, "beech_fir_forest", 0.3],
    [1500, "montane_spruce", 0.3], [1700, "balkan_alpine"]]}
# cut at 22.6 E: the Great Hungarian Plain, the Banat and Vojvodina west of it, the Transylvanian basin's hills east
R["Pannonian mixed forests"] = {"split": {"lon": 22.6, "west": "Pannonian mixed forests, the Great Hungarian Plain", "east": "Pannonian mixed forests, Transylvania"}}
R["Pannonian mixed forests, the Great Hungarian Plain"] = {"plain": "oak_hornbeam_forest", "open": [0.25, "puszta"], "farm": "pannonian_farm", "creek": "lowland_river", "swamp": "reed_fen", "sand": "puszta",
    "salt": "solonchak", "high": [[500, "beech_forest", 0.3]]}
R["Pannonian mixed forests, Transylvania"] = {"plain": "oak_hornbeam_forest", "open": [0.25, "carpathian_hay_meadow"], "farm": "carpathian_farm", "creek": "lowland_river", "swamp": "reed_fen",
    "salt": "solonchak", "high": [[500, "beech_forest", 0.3]]}
R["Illyrian deciduous forests"] = {"plain": "submediterranean_oakwood", "open": [0.3, "karst_pasture"], "farm": "aegean_farm", "coast": "med_rocky_coast", "sand": "med_dunes",
    "creek": "med_river", "swamp": "med_lagoon", "salt": "med_lagoon", "mangrove": "med_lagoon", "high": [[700, "dinaric_karst_forest", 0.3]]}
# Italy and the islands
med = {"coast": "med_rocky_coast", "sand": "med_dunes", "creek": "med_river", "swamp": "med_lagoon", "salt": "med_lagoon", "mangrove": "med_lagoon"}
# cut at 9.4 E: the rice lands of Vercelli, Novara and the Lomellina west of it, maize and wheat to the east
R["Po Basin mixed forests"] = {"split": {"lon": 9.4, "west": "Po Basin mixed forests, the rice lands", "east": "Po Basin mixed forests, Lombardy, Emilia and the Veneto"}}
R["Po Basin mixed forests, the rice lands"] = region("oak_hornbeam_forest", med, open=[0.3, "po_meadow"], farm="po_rice_farm", creek="lowland_river", coast="med_lagoon")
R["Po Basin mixed forests, Lombardy, Emilia and the Veneto"] = region("oak_hornbeam_forest", med, open=[0.3, "po_meadow"], farm="po_farm", creek="lowland_river", coast="med_lagoon")
# the holm oak wood is the coast's and the low hills' (to 250 m); inland the thick woods are the deciduous Turkey and downy oaks
R["Italian sclerophyllous and semi-deciduous forests"] = region("submediterranean_oakwood", med, open=[0.25, "olive_grove_country"], dense=[0.6, "holm_oak_forest"], farm="italian_farm",
    high=[[250, "submediterranean_oakwood", 0.6], [600, "karst_pasture"], [600, "chestnut_forest", 0.3], [1000, "beech_forest", 0.3]])
# cut at 15.6 E: Sardinia, Sicily and Corsica's coast west of it, whose thick woods are holm and cork oak; Puglia, Calabria
# and the Dalmatian islands east of it, whose thick low tree cover is the olive groves (Puglia and Calabria grow half
# of Italy's olives). The open ground of both is grazed fallow with olives, almonds and prickly pear, not garrigue,
# which is kept for the bare rock
R["Tyrrhenian-Adriatic sclerophyllous and mixed forests"] = {"split": {"lon": 15.6, "west": "Tyrrhenian-Adriatic sclerophyllous and mixed forests, Sardinia and Sicily",
    "east": "Tyrrhenian-Adriatic sclerophyllous and mixed forests, Puglia, Calabria and Dalmatia"}}
R["Tyrrhenian-Adriatic sclerophyllous and mixed forests, Sardinia and Sicily"] = region("maquis", med, open=[0.15, "med_grazing"], dense=[0.5, "holm_oak_forest"], farm="south_med_farm",
    rock="garrigue", high=[[800, "chestnut_forest", 0.3], [1300, "oromed_scrub"], [1300, "beech_forest", 0.3]])
R["Tyrrhenian-Adriatic sclerophyllous and mixed forests, Puglia, Calabria and Dalmatia"] = region("maquis", med, open=[0.15, "med_grazing"], dense=[0.45, "olive_grove_country"], farm="south_med_farm",
    rock="garrigue", high=[[350, "holm_oak_forest", 0.45], [800, "chestnut_forest", 0.3], [1300, "oromed_scrub"], [1300, "beech_forest", 0.3]])
R["Appenine deciduous montane forests"] = region("beech_fir_forest", med, open=[0.3, "karst_pasture"], farm="mountain_village_farm", creek="alpine_stream", high=[[1750, "balkan_alpine"]])
R["South Apennine mixed montane forests"] = region("beech_forest", med, open=[0.3, "karst_pasture"], farm="mountain_village_farm",
    high=[[1000, "corsican_pine_forest", 0.3], [1800, "oromed_scrub"], [2200, "etna_lava"]])
R["Corsican montane broadleaf and mixed forests"] = region("corsican_pine_forest", med, open=[0.3, "maquis"], farm="mountain_village_farm", high=[[1800, "oromed_scrub"], [2300, "alpine_rock"]])
R["Crete Mediterranean forests"] = region("garrigue", med, dense=[0.3, "olive_grove_country"], farm="south_med_farm",
    high=[[700, "garrigue"], [700, "aleppo_pine_forest", 0.3], [1500, "oromed_scrub"], [2200, "oromed_summit"]])
R["Cyprus Mediterranean forests"] = region("maquis", med, open=[0.15, "garrigue"], dense=[0.45, "turkish_pine_forest"], farm="south_med_farm", high=[[1100, "balkan_pine_forest", 0.2]])
# the land cover counts olive groves and pine forest alike as trees. Cut at 27.6 E: west of it (Greece, the islands, the
# Turkish coast from Ayvalık to Bodrum) the thick tree cover of the low ground is the olive groves and the hills' is
# Aleppo and Turkish pine; east of it (Muğla, Marmaris, Fethiye, Rhodes) it is the Turkish pine forest to the shore
R["Aegean and Western Turkey sclerophyllous and mixed forests"] = {"split": {"lon": 27.6, "west": "Aegean and Western Turkey sclerophyllous and mixed forests, Greece and the Aegean coast",
    "east": "Aegean and Western Turkey sclerophyllous and mixed forests, Muğla and Lycia"}}
R["Aegean and Western Turkey sclerophyllous and mixed forests, Greece and the Aegean coast"] = region("maquis", med, open=[0.15, "garrigue"], dense=[0.45, "olive_grove_country"], farm="aegean_farm",
    high=[[350, "turkish_pine_forest", 0.45], [900, "submediterranean_oakwood", 0.3], [1100, "greek_fir_forest", 0.3], [1700, "oromed_scrub"], [2300, "oromed_summit"]])
R["Aegean and Western Turkey sclerophyllous and mixed forests, Muğla and Lycia"] = region("maquis", med, open=[0.15, "garrigue"], dense=[0.45, "turkish_pine_forest"], farm="aegean_farm",
    high=[[1100, "taurus_conifer_forest", 0.3], [1900, "oromed_scrub"], [2400, "oromed_summit"]])
# France's and Spain's Mediterranean: cut at 42.45 N, the Pyrenees' eastern end (Languedoc and Provence north of it, Catalonia, Valencia and the Balearics south)
R["Northeast Spain and Southern France Mediterranean forests"] = {"split": {"lat": 42.45, "north": "Northeast Spain and Southern France Mediterranean forests, Languedoc and Provence",
    "south": "Northeast Spain and Southern France Mediterranean forests, Catalonia, Valencia and the Balearics"}}
R["Northeast Spain and Southern France Mediterranean forests, Languedoc and Provence"] = region("aleppo_pine_forest", med, open=[0.3, "garrigue"], dense=[0.6, "holm_oak_forest"], farm="provence_farm",
    high=[[500, "submediterranean_oakwood", 0.3], [1000, "beech_fir_forest", 0.3]])
R["Northeast Spain and Southern France Mediterranean forests, Catalonia, Valencia and the Balearics"] = region("aleppo_pine_forest", med, open=[0.25, "garrigue"], dense=[0.6, "holm_oak_forest"],
    farm="catalan_farm", swamp="med_rice", high=[[800, "submediterranean_oakwood", 0.3], [1200, "iberian_pine_forest", 0.2]])
# Iberia: the meseta's sclerophyllous region is cut at 38.4 N, the Sierra Morena (the cereal meseta north of it, Andalusia's olive country south)
iberia = dict(med, creek="med_river", salt="solonchak", swamp="reed_fen", rock="garrigue")   # the rock is mostly gorges and crags (the Arribes, the Málaga sierras), not badlands
R["Iberian sclerophyllous and semi-deciduous forests"] = {"split": {"lat": 38.4, "north": "Iberian sclerophyllous and semi-deciduous forests, the meseta and the Ebro",
    "south": "Iberian sclerophyllous and semi-deciduous forests, Andalusia and the Guadiana"}}
R["Iberian sclerophyllous and semi-deciduous forests, the meseta and the Ebro"] = region("holm_oak_dehesa", iberia, open=[0.05, "meseta_scrub"], dense=[0.35, "holm_oak_forest"],
    farm="meseta_farm", sand="stone_pine_forest", high=[[1000, "sabinar"], [1000, "holm_oak_forest", 0.35], [1400, "iberian_pine_forest", 0.2], [1900, "oromed_scrub"]])
R["Iberian sclerophyllous and semi-deciduous forests, Andalusia and the Guadiana"] = region("holm_oak_dehesa", iberia, open=[0.05, "meseta_scrub"], dense=[0.35, "olive_grove_country"],
    farm="andalusia_farm", sand="stone_pine_forest", high=[[900, "holm_oak_forest", 0.35], [1300, "iberian_pine_forest", 0.2], [1900, "oromed_scrub"]])
R["Iberian conifer forests"] = region("sabinar", iberia, open=[0.08, "meseta_scrub"], dense=[0.35, "iberian_pine_forest"], farm="alcarria_farm",
    high=[[1900, "oromed_scrub"], [2600, "oromed_summit"]])
R["Southeast Iberian shrubs and woodlands"] = region("esparto_steppe", med, dense=[0.15, "aleppo_pine_forest"], farm="almond_dryland", rock="badlands", high=[[1500, "oromed_scrub"]])
# cut at 38.8 N, the Tagus' mouth: north of it the eucalyptus and pine of Portugal's centre, south of it the montado and
# the closed cork oak forest of the Alentejo's hills, Monchique, Huelva and Los Alcornocales
R["Southwest Iberian Mediterranean sclerophyllous and mixed forests"] = {"split": {"lat": 38.8, "north": "Southwest Iberian Mediterranean sclerophyllous and mixed forests, Portugal's centre",
    "south": "Southwest Iberian Mediterranean sclerophyllous and mixed forests, the Alentejo, the Algarve and western Andalusia"}}
R["Southwest Iberian Mediterranean sclerophyllous and mixed forests, Portugal's centre"] = region("cork_oak_montado", med, open=[0.08, "med_grazing"], dense=[0.45, "galician_plantation"],
    farm="alentejo_farm", salt="salt_marsh", mangrove="salt_marsh", rock="garrigue")
R["Southwest Iberian Mediterranean sclerophyllous and mixed forests, the Alentejo, the Algarve and western Andalusia"] = region("cork_oak_montado", med, open=[0.08, "med_grazing"],
    dense=[0.45, "cork_oak_forest"], farm="alentejo_farm", salt="salt_marsh", mangrove="salt_marsh", rock="garrigue")
R["Northwest Iberian montane forests"] = region("atlantic_iberian_heath", med, dense=[0.3, "iberian_oak_forest"], farm="cantabrian_farm", creek="alpine_stream",
    high=[[1500, "oromed_scrub"], [2100, "oromed_summit"]])
# the Cantabrian region on this map runs from Galicia to the Gironde: cut at 1.6 W, the Adour (Spain's green coast west of it, the Landes and Aquitaine east)
R["Cantabrian mixed forests"] = {"split": {"lon": -1.6, "west": "Cantabrian mixed forests, Galicia, Asturias, Cantabria and the Basque country", "east": "Cantabrian mixed forests, the Landes and Aquitaine"}}
R["Cantabrian mixed forests, Galicia, Asturias, Cantabria and the Basque country"] = region("cantabrian_forest", brit, open=[0.3, "bocage_pasture"], dense=[0.55, "galician_plantation"],
    farm="cantabrian_farm", creek="alpine_stream", high=[[600, "atlantic_iberian_heath"], [600, "cantabrian_forest", 0.3], [1700, "oromed_scrub"], [2200, "alpine_rock"]])
R["Cantabrian mixed forests, the Landes and Aquitaine"] = region("landes_pine", plains, open=[0.3, "bocage_pasture"], farm="aquitaine_farm", swamp="reed_fen")
# North Africa
maghreb = dict(med, salt="solonchak")
R["Mediterranean woodlands and forests"] = region("maquis", maghreb, open=[0.1, "garrigue"], dense=[0.45, "holm_oak_forest"], farm="maghreb_farm",
    high=[[1300, "taurus_conifer_forest", 0.1], [2000, "oromed_scrub"]])
R["Mediterranean conifer and mixed forests"] = region("maquis", maghreb, open=[0.1, "garrigue"], dense=[0.45, "cork_oak_montado"], farm="maghreb_farm",
    high=[[1200, "taurus_conifer_forest", 0.15], [2000, "oromed_scrub"]])
R["Mediterranean dry woodlands and steppe"] = region("maghreb_steppe", maghreb, dense=[0.1, "aleppo_pine_forest"], farm="olive_grove_country", sand="north_saharan_reg")
R["North Saharan Xeric Steppe and Woodland"] = region("north_saharan_reg", maghreb, sand="north_saharan_reg", farm="maghreb_farm", creek="med_river")
R["Saharan halophytics"] = region("north_saharan_reg", maghreb, sand="north_saharan_reg", farm="maghreb_farm")
# the steppe and the forest steppe; the Pontic steppe is cut at 44 E, the Volga's line (the black-earth farmland west of it, the dry Volga, Ural and Caspian steppe east)
steppe = {"creek": "steppe_balka", "swamp": "caspian_reed_delta", "salt": "solonchak", "coast": "pontic_coast", "sand": "pontic_coast", "mangrove": "caspian_reed_delta"}
R["Pontic steppe"] = {"split": {"lon": 44.0, "west": "Pontic steppe, Ukraine, the Don and the Kuban", "east": "Pontic steppe, the Volga, the Urals' south and the Caucasus' foothills"}}
R["Pontic steppe, Ukraine, the Don and the Kuban"] = region("meadow_steppe", steppe, dense=[0.3, "forest_steppe_oakwood"], farm="steppe_farm")
R["Pontic steppe, the Volga, the Urals' south and the Caucasus' foothills"] = region("dry_steppe", steppe, dense=[0.3, "forest_steppe_oakwood"], farm="dry_steppe_farm",
    high=[[600, "meadow_steppe"], [600, "caucasus_forest", 0.3], [1800, "east_anatolian_meadow"], [2800, "alpine_rock"]])
R["East European forest steppe"] = region("meadow_steppe", steppe, dense=[0.3, "forest_steppe_oakwood"], farm="forest_steppe_farm", swamp="reed_fen", sand="pine_heath_forest")
R["Crimean Submediterranean forest complex"] = region("submediterranean_oakwood", steppe, open=[0.3, "meadow_steppe"], farm="crimean_farm",
    high=[[600, "balkan_pine_forest", 0.3], [800, "beech_forest", 0.3], [1050, "karst_pasture"]])
R["Kazakh forest steppe"] = region("meadow_steppe", steppe, dense=[0.15, "steppe_birch_kolki"], farm="forest_steppe_farm", swamp="reed_fen")
R["Kazakh steppe"] = region("dry_steppe", steppe, dense=[0.15, "steppe_birch_kolki"], farm="dry_steppe_farm")
R["Kazakh semi-desert"] = region("wormwood_semi_desert", steppe, sand="sand_desert", farm="dry_steppe_farm")
# the Caspian and the deserts east of it
desert = {"creek": "tugai", "swamp": "caspian_reed_delta", "salt": "solonchak", "sand": "sand_desert", "farm": "oasis_farm", "coast": "pontic_coast", "mangrove": "caspian_reed_delta"}
R["Caspian lowland desert"] = region("wormwood_semi_desert", desert)
R["Central Asian northern desert"] = region("wormwood_semi_desert", desert, rock="clay_desert")
R["Central Asian southern desert"] = region("clay_desert", desert)
R["Central Asian riparian woodlands"] = region("tugai", desert)
R["Kopet Dag semi-desert"] = region("clay_desert", desert)
R["Kopet Dag woodlands and forest steppe"] = region("anatolian_steppe", desert, high=[[1200, "juniper_mountain_steppe"], [2500, "oromed_scrub"]])
R["Central Persian desert basins"] = region("clay_desert", desert, high=[[1800, "juniper_mountain_steppe"]])
R["Kuh Rud and Eastern Iran montane woodlands"] = region("juniper_mountain_steppe", desert, high=[[2600, "oromed_scrub"]])
R["Azerbaijan shrub desert and steppe"] = region("wormwood_semi_desert", desert, farm="caucasus_steppe_farm", high=[[600, "anatolian_steppe"], [1200, "anatolian_oak_woodland", 0.1]])
# the Caucasus, Anatolia, Iran's mountains and the Levant's edge
R["Caucasus mixed forests"] = {"plain": "caucasus_forest", "open": [0.3, "balkan_pasture"], "farm": "caucasus_steppe_farm", "creek": "alpine_stream", "ice": "ice_cap", "swamp": "reed_fen",
    "high": [[1000, "east_anatolian_meadow"], [1000, "caucasus_forest", 0.3], [2000, "caucasus_birch_treeline"], [2500, "alpine_grassland"], [3100, "alpine_rock"]]}
# cut at 29.3 E: the Strandzha and the forests behind Istanbul are pasture and Thracian farms, east of them the hazelnut coast
R["Euxine-Colchic broadleaf forests"] = {"split": {"lon": 29.3, "west": "Euxine-Colchic broadleaf forests, the Strandzha and Istanbul's forests",
    "east": "Euxine-Colchic broadleaf forests, the Pontic coast and Colchis"}}
R["Euxine-Colchic broadleaf forests, the Strandzha and Istanbul's forests"] = {"plain": "euxine_forest", "open": [0.35, "balkan_pasture"], "farm": "balkan_farm", "coast": "pontic_coast",
    "creek": "lowland_river", "swamp": "reed_fen"}
R["Euxine-Colchic broadleaf forests, the Pontic coast and Colchis"] = {"plain": "euxine_forest", "open": [0.35, "hazelnut_farm"], "farm": "hazelnut_farm", "coast": "pontic_coast", "creek": "alpine_stream",
    "swamp": "reed_fen", "high": [[800, "east_anatolian_meadow"], [800, "euxine_forest", 0.35], [1500, "montane_spruce", 0.3], [2100, "caucasus_birch_treeline"], [2500, "alpine_grassland"], [3100, "alpine_rock"]]}
R["Caspian Hyrcanian mixed forests"] = {"plain": "hyrcanian_forest", "open": [0.25, "hyrcanian_lowland"], "farm": "caspian_rice_farm", "coast": "pontic_coast", "swamp": "caspian_reed_delta",
    "creek": "alpine_stream", "high": [[1000, "east_anatolian_meadow"], [1000, "hyrcanian_forest", 0.25], [2600, "east_anatolian_meadow"], [3300, "alpine_rock"]]}
R["Elburz Range forest steppe"] = {"plain": "anatolian_steppe", "dense": [0.15, "juniper_mountain_steppe"], "farm": "anatolian_farm", "creek": "med_river", "ice": "ice_cap",
    "high": [[2800, "oromed_scrub"], [3600, "oromed_summit"]]}
R["Zagros Mountains forest steppe"] = {"plain": "anatolian_steppe", "dense": [0.1, "anatolian_oak_woodland"], "farm": "anatolian_farm", "creek": "med_river", "high": [[2400, "oromed_scrub"], [3300, "oromed_summit"]]}
R["Eastern Anatolian deciduous forests"] = {"plain": "anatolian_steppe", "dense": [0.12, "anatolian_oak_woodland"], "farm": "anatolian_farm", "creek": "med_river", "high": [[1800, "east_anatolian_meadow"], [2800, "alpine_rock"]]}
R["Eastern Anatolian montane steppe"] = {"plain": "anatolian_steppe", "farm": "anatolian_farm", "creek": "med_river", "salt": "solonchak", "swamp": "reed_fen", "ice": "ice_cap",
    "high": [[1900, "east_anatolian_meadow"], [3100, "alpine_rock"]]}
R["Central Anatolian steppe"] = {"plain": "anatolian_steppe", "farm": "anatolian_farm", "creek": "med_river", "salt": "solonchak", "swamp": "reed_fen"}
R["Central Anatolian steppe and woodlands"] = {"plain": "anatolian_steppe", "dense": [0.12, "anatolian_oak_woodland"], "farm": "anatolian_farm", "creek": "med_river", "salt": "solonchak",
    "rock": "badlands", "high": [[2400, "oromed_scrub"], [3100, "oromed_summit"]]}
R["Anatolian conifer and deciduous mixed forests"] = {"plain": "submediterranean_oakwood", "open": [0.25, "anatolian_steppe"], "dense": [0.55, "balkan_pine_forest"], "farm": "anatolian_farm",
    "creek": "med_river", "high": [[1200, "balkan_pine_forest", 0.3], [1500, "greek_fir_forest", 0.4], [1900, "balkan_alpine"]]}
R["Northern Anatolian conifer and deciduous forests"] = {"plain": "anatolian_oak_woodland", "open": [0.2, "anatolian_steppe"], "dense": [0.4, "balkan_pine_forest"], "farm": "anatolian_farm",
    "creek": "med_river", "ice": "ice_cap", "high": [[1500, "greek_fir_forest", 0.4], [2000, "east_anatolian_meadow"], [2900, "alpine_rock"]]}
R["Southern Anatolian montane conifer and deciduous forests"] = {"plain": "turkish_pine_forest", "open": [0.2, "garrigue"], "farm": "mountain_village_farm", "coast": "med_rocky_coast", "creek": "med_river",
    "high": [[1000, "anatolian_steppe"], [1000, "taurus_conifer_forest", 0.15], [2100, "oromed_scrub"], [2700, "oromed_summit"]]}
R["Eastern Mediterranean conifer-broadleaf forests"] = region("garrigue", med, dense=[0.3, "turkish_pine_forest"], farm="aegean_farm", high=[[1000, "taurus_conifer_forest", 0.15]])
R["Syrian xeric grasslands and shrublands"] = {"plain": "syrian_steppe", "farm": "syrian_steppe_farm", "creek": "med_river", "swamp": "reed_fen", "salt": "solonchak"}
R["Mesopotamian shrub desert"] = {"plain": "clay_desert", "sand": "sand_desert", "farm": "syrian_steppe_farm", "creek": "tugai", "salt": "solonchak", "swamp": "caspian_reed_delta"}

LIMITS = {
    # Iberia's plantations (and Morocco's): kept out of the Landes, which are pine
    "eucalyptus": {"north_of": 34.4, "south_of": 43.8, "east_of": -10.0, "west_of": -1.5},
    "maritime_pine": {"south_of": 48.6, "west_of": 13.0},   # the western Mediterranean and the Atlantic from Brittany south; north of it the Scots pine
    "sitka_spruce": {"north_of": 51.0, "west_of": 12.0},   # the British Isles, Denmark, western Norway and Iceland
    "lodgepole_pine": {"north_of": 51.0, "west_of": 22.0},   # planted in Iceland, Scotland, Ireland and Sweden's north
    "alpenrose": {"north_of": 43.8, "south_of": 48.0, "east_of": 5.2, "west_of": 16.5, "or_south_of": 43.4},   # the Alps, and south of 43.4 N the Pyrenees and the Caucasus' and the Pontic mountains' own rhododendrons; not the Carpathians, the Massif Central or the Caucasus' north foothills
    "cork_oak": {"north_of": 34.4, "south_of": 44.5, "west_of": 16.5},
    "olive": {"south_of": 46.0},
    "holm_oak": {"south_of": 48.8},
    "stone_pine": {"south_of": 46.0},
    "carob": {"south_of": 41.6},
    "italian_cypress": {"south_of": 46.5},
    "almond": {"south_of": 47.0},
    "prickly_pear": {"south_of": 44.0},
    "agave": {"south_of": 44.0},
    "oleander": {"south_of": 43.8},
    "strawberry_tree": {"south_of": 52.3},   # to Kerry and Sligo
    "phoenician_juniper": {"south_of": 45.5},
    "kermes_oak": {"south_of": 45.0},
    "mastic": {"south_of": 45.0},
    "cistus": {"south_of": 46.0},
    "rosemary": {"south_of": 46.0},
    "thyme": {"south_of": 47.0},
    "french_lavender": {"south_of": 45.0},
    "esparto": {"south_of": 42.0, "west_of": 12.0},   # Iberia and the Maghreb
    "retama": {"south_of": 43.0, "west_of": 11.5},
    "russian_olive": {"east_of": 16.0},
    "tamarisk": {"south_of": 48.5},
    "lupine": {"north_of": 54.0},
    "haystack": {"north_of": 40.5, "south_of": 50.5, "east_of": 13.5, "west_of": 30.5},   # the Carpathians and the Balkans
    "wayside_cross": {"north_of": 36.5, "south_of": 56.5, "east_of": 14.2, "west_of": 28.5, "or_south_of": 50.6},   # Poland, Lithuania, Slovakia, Hungary, Romania and western Ukraine, and south of 50.6 N France, southern Germany, the Alps, Bohemia, Iberia's north; not Protestant north and east Germany, the Low Countries' north, Britain, Ireland, Scandinavia or Russia
    "sunflower": {"south_of": 54.0},
    "rice_paddy": {"south_of": 47.8},
}

# bales and haystacks are few (Jim: the things are few): the counts written above are the field in the weeks after the cut,
# and the year round there are about two fifths of them
for stand in S.values():
    if "hay_bales" in stand["thing"][1] or "haystack" in stand["thing"][1]:
        stand["thing"][0] = round(stand["thing"][0] * 0.4, 4)

ONE_IN_HA = {"wayside_cross": 40.0, "road_cairn": 30.0}   # one to so many hectares, wherever a stand names one
for stand in S.values():
    count, kinds = stand["thing"][0], stand["thing"][1]
    for kind, ha in ONE_IN_HA.items():
        if kind in kinds:
            others = sum(v for k, v in kinds.items() if k != kind)
            if others == 0:
                stand["thing"][0] = round(1.0 / ha, 4)
            else:
                kinds[kind] = round(others / (count * ha - 1.0), 4)   # count * share / (others + share) = 1 / ha

ABOUT = open(os.path.join(HERE, 'about.txt')).read().strip()
data = {"format": 1, "about": ABOUT}
data["layers"] = NA["layers"]
tell = dict(NA["telling"])
tell["about"] = NA["telling"]["about"].replace(
    "ice: the surface is ice, or at least this share of the ground is under snow and ice the year round.",
    "ice: the surface is ice, or at least this share of the ground is under snow and ice the year round (the Icelandic ice caps, Greenland, Jan Mayen's Beerenberg, the Alps', Norway's and the Caucasus' glaciers).") + \
    " high_not: kinds of ground that the high steps under high_not_under_m do not change: here a bog or a marsh keeps its own stand at every height." + \
    " coast_not_on: the surfaces that keep their own ground by the sea: here the sand and the dunes, so that a beach or a dune by the sea is told by the region's sand stand (marram, lyme grass, Iceland's black sand), not by its coast stand."
tell["high_not"] = ["swamp"]
tell["high_not_under_m"] = 7000
tell["coast_not_on"] = ["sand", "dunes"]
data["telling"] = tell
data["floors"] = {"about": "A stand's `floor` is the fine detail painted into its ground near the eye (backdrop.gdshader): [kind, how strongly 0 to 1, the colour of its things]. Kinds: sand (wind ripples and a few dark bits), clay (cracked into plates), salt (a crust in wide polygons with pale rims), litter (leaves, bark and sticks), grit (small stones), grass (short tufts), crop (stubble in drill rows), mud (standing water and peg roots), rock (jointed sheets), snow (wind-packed snow in low ridges, with blue shadows), moss (a soft mat of moss and lichen in cushions), lava (smooth lava: billows with a silver sheen, ropes and dark cracks), clinker (rubble lava: sharp blocks and cinders of the colour, close packed), needles (conifer forest: a rusty mat of fallen needles, twigs, a few cones), leaves (broadleaf forest: fallen leaves of many colours, brown, tan, rust and yellow, with sticks), jungle (tropical forest: big fallen leaves, brown and dark with a few fresh ones, and sticks). A forest floor (litter, needles, leaves, jungle) also gives far ground its leaves' colour. Jim, 2026-12-10: \"need dropped leaves as ground texture, like you did with the pebbles. use the right version of this everywhere in the world it applies\".  Jim, 2026-12-06: 'paint more fine texture detail into the terrain, region appropriate and critic checked'. Europe's colours are Muse's reviewed ground samples where there is one (chernozem, terra rossa, karst, scree, peat, Icelandic black sand, granite, loess, heath sand, garrigue)."}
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
open(OUT, "w").write(text)
print("written", len(S), "stands", len(R), "regions")
