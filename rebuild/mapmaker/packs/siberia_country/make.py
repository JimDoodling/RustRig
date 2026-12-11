"""Writes Siberia's what-grows-where table (game/data/maps/siberia/country.json): run python3 make.py, then
check_country.py on the pack folder. Written by a helper on Southeast Asia's and East Asia's pattern, 2026-12-11.
Much of this box is also in another pack's: the Urals, the Pechora taiga, the Bolshezemelskaya tundra, the Sarmatic
forest and the Pontic and East European steppes' east ends in Europe's; the Kazakh steppes and uplands, the Altai, the
Sayan, the Junggar and western Siberia's birch forest steppe in the Middle East's; Dauria, the Selenge and the Orkhon,
Transbaikalia, the Khangai, the Da Hinggan, the Amur, Manchuria, the Ussuri and the lower Amur's spruce-fir taiga in
East Asia's; the Commander and western Aleutian Islands in North America's. Those entries and stands are the other
packs' own, read from their country.json, with their descriptions trimmed or widened to this box where they named
places outside it. The West Siberian plain's taiga and bogs, the larch taiga of central and north-eastern Siberia,
Yakutia's alases and tukulans, the Arctic tundra and polar desert, Chukotka, the Bering coast, Kamchatka, Sakhalin
and the Okhotsk coast are new. The reasoning is in about.txt and in each stand's about."""
import copy
import json
import os
HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, '..', '..', '..', 'game', 'data', 'maps')
OUT = os.path.join(GAME, 'siberia', 'country.json')
ME = json.load(open(os.path.join(GAME, 'middle_east', 'country.json')))
EA = json.load(open(os.path.join(GAME, 'east_asia', 'country.json')))
EU = json.load(open(os.path.join(GAME, 'europe', 'country.json')))
JP = json.load(open(os.path.join(GAME, 'japan', 'country.json')))
NA = json.load(open(os.path.join(GAME, 'north_america', 'country.json')))
MAPPED = [name for name in json.load(open(os.path.join(GAME, 'siberia', 'map.json')))["country"]["ecoregions"] if name != "none"]
PACKS = {"me": ME, "ea": EA, "eu": EU, "jp": JP, "na": NA}
ORDER = ("me", "ea", "eu", "jp", "na")   # where two packs have a stand of one name, the first one's is taken (their layers
# are the same but for Europe's and North America's arctic_coast and salt_marsh, where Europe's is taken)
NEW = {}
def st(name, creeks, about, tree, shrub, ground, thing, floor, stones=None):
    d = {"creeks": creeks, "about": about, "tree": tree, "shrub": shrub, "ground": ground, "thing": thing}
    if stones: d["stones"] = stones
    d["floor"] = floor
    assert name not in NEW and all(name not in p["stands"] for p in PACKS.values()), name
    NEW[name] = d
E = [0, {}]
# ground colours: Muse's reviewed sample where there is one (2026-12-10-asia-ground-beaches-and-names-v2.md)
PERMAFROST_MUD = "877d6c"   # Siberian permafrost mud, the Kolyma road's verge near Nizhny Bestyakh (dry state)
# not reviewed samples, picked to sit beside it and the other packs' tundra and taiga floors
TUKULAN = "ceba8c"    # the pale tukulan sand (the map's own dune tint)
LICHEN = "aca88e"     # the grey-white reindeer lichen of the pine and larch woods
BASALT = "4a4440"     # Kamchatka's cinders and the trap basalt
SCREE = "6c6e72"

# ---------------- the West Siberian plain ----------------
st("west_siberian_dark_taiga", "wet", "The middle and southern taiga of the West Siberian plain (the Ob's and the Irtysh's country round Tobolsk, Khanty-Mansiysk and Surgut's south, the Konda and the Demyanka, Tomsk's north, the Ket, the Tym and the Vasyugan's forested rims, the Yenisei's left bank round Yeniseysk): on the better-drained ground along the rivers, a dark mixed forest of Siberian stone pine, Siberian spruce (the spruce's pictures) and Siberian fir with birch and aspen in every gap and Scots pine on the sandier rises, a little larch, the floor a carpet of moss, bilberry, lingonberry and horsetail, fallen trunks everywhere, the bogs never far off.",
   [620, {"siberian_pine": 2.5, "norway_spruce": 2, "siberian_fir": 2, "silver_birch": 2, "aspen": 1, "scots_pine": 1, "siberian_larch": 0.3, "conifer_snag": 0.3}],
   [300, {"rowan": 0.6, "alder_thicket": 0.4, "dog_rose": 0.3, "dwarf_juniper": 0.2}, 0.1],
   [12000, {"bilberry": 3, "moss_carpet": 2, "lingonberry": 1.5, "green_tussock": 1.5, "fireweed": 0.3}],
   [80, {"log_boreal": 4, "log_conifer": 1.5, "ant_mound": 0.6, "beaver_lodge": 0.05}], ["needles", 0.9, "4a3e2c"])
st("vasyugan_bog", "wet", "The great bogs of the West Siberian plain (the Vasyugan between the Ob and the Irtysh, the largest bog on earth, and the bogs of the Konda, the Demyanka, the Tym and the Ket): domes of sphagnum kilometres across, ridges and pools in long patterns over their middles, stunted Scots pine a few metres high scattered thinly over the moss (the ryam), dwarf birch, Labrador tea and bog bilberry (the blueberry heath), cranberry and cloudberry, cottongrass and sedge in the hollows, dark lakes, a fringe of birch where the bog meets the forest.",
   [80, {"scots_pine": 5, "silver_birch": 1, "siberian_pine": 0.4, "dead_tree": 0.4}, 0.05], [700, {"dwarf_birch": 3, "blueberry_heath": 1.5, "creeping_willow": 0.3}, 0.15],
   [28000, {"sphagnum_bog": 6, "cottongrass_tussock": 2.5, "crowberry": 1, "green_tussock": 1, "reeds": 0.4}, 0.7], [2, {"log_boreal": 1}], ["moss", 1.0, "5e5438"])
st("west_siberian_pine_lichen", "some", "The northern taiga of the West Siberian plain (the Surgut Polesye, the Kazym, the Nadym's, the Pur's and the Taz's sand plains round Noyabrsk, Kogalym and Nadym): open forest on pale sand, Scots pine with Siberian larch and Siberian stone pine, birch and a little spruce on the river banks, standing apart over a grey-white carpet of reindeer lichen, crowberry and lingonberry, fire-killed stems standing and lying, bogs and lakes between every ridge.",
   [320, {"scots_pine": 5, "siberian_larch": 2, "siberian_pine": 1.2, "silver_birch": 1, "norway_spruce": 0.4, "conifer_snag": 0.6}, 0.12],
   [400, {"dwarf_birch": 2, "blueberry_heath": 1, "dwarf_juniper": 0.4}, 0.12],
   [18000, {"reindeer_lichen": 5, "crowberry": 2, "lingonberry": 2, "moss_carpet": 1, "bilberry": 0.6}, 0.45],
   [40, {"log_boreal": 3, "dead_tree": 0.4, "ant_mound": 0.3}], ["moss", 0.8, LICHEN])
st("west_siberian_lake_bog", "wet", "The lake bogs and flat frozen mires of the West Siberian plain's north (the Surgut Polesye's and the Nadym's mires, the land between the Pur and the Taz, the Siberian Uvaly's wet tops): a flat country more water than ground, countless round lakes and pools set in sphagnum and sedge, frozen peat mounds (palsas) with dwarf birch, Labrador tea (the blueberry heath) and lichen on their backs, a few stunted pines and larches, cottongrass white in July.",
   [20, {"scots_pine": 3, "siberian_larch": 2, "dead_tree": 0.3}, 0.0], [500, {"dwarf_birch": 4, "blueberry_heath": 1.5, "arctic_willow": 0.4}, 0.12],
   [26000, {"sphagnum_bog": 5, "cottongrass_tussock": 3, "reindeer_lichen": 1.2, "crowberry": 1, "green_tussock": 1}, 0.6], [1, {"log_boreal": 1}], ["moss", 1.0, "6a6040"])
st("siberian_floodplain", "wet", "The floodplains of the West Siberian plain's great rivers (the Ob, the Irtysh, the Tobol, the Konda, the Ket, the Vakh and the Taz, the Yenisei below Krasnoyarsk): channels, oxbows and sand bars kilometres wide, flooded every spring, willow thickets and tree willows on the bars, Siberian and laurel poplars (the black poplar) and birch on the higher levees, a few Siberian spruce, sedge and reed meadows mown for hay in August, haystacks on the meadows, logs and driftwood on every bar.",
   [160, {"river_willow": 3, "black_poplar": 2, "silver_birch": 1.5, "aspen": 0.4, "norway_spruce": 0.3}, 0.06], [1400, {"creeping_willow": 3, "arctic_willow": 1, "alder_thicket": 0.6, "dog_rose": 0.4}, 0.25],
   [20000, {"green_tussock": 3, "reeds": 2, "hay_meadow": 1.5, "meadow_flowers": 0.6, "cattail": 0.4}, 0.5], [12, {"log_river": 3, "driftwood": 0.8, "haystack": 0.15}], ["mud", 0.7, "4a4236"])

# ---------------- the larch taiga of central Siberia and Yakutia ----------------
st("east_siberian_larch_taiga", "some", "The larch taiga on the permafrost of central and eastern Siberia (the Central Siberian Plateau from the Angara's north and the Lower Tunguska to the Vilyuy, Evenkia round Tura, the Lena's and the Vilyuy's basins round Mirny, Lensk and Olyokminsk, the plains round Yakutsk, the Aldan's basin): Dahurian and Cajander larch (the Siberian larch's thin, short, leaning permafrost forms among taller ones) standing open with light on the ground, gold in September and bare for eight months, Scots pine on the dry sandy terraces and the river bluffs, white birch (the paper birch's pictures) in the burns, a few Siberian spruce along the streams; a thick floor of lingonberry, Labrador tea (the blueberry heath), bilberry, moss and lichen over ground that thaws a metre down at most, trees tilted every way where the ice beneath has melted.",
   [420, {"siberian_larch": 7, "scots_pine": 1, "paper_birch": 1.2, "norway_spruce": 0.3, "conifer_snag": 0.6}],
   [500, {"blueberry_heath": 1.5, "dwarf_birch": 1, "alder_thicket": 0.6, "dog_rose": 0.3, "creeping_willow": 0.3}, 0.1],
   [14000, {"lingonberry": 3, "moss_carpet": 2, "bilberry": 1, "reindeer_lichen": 1, "green_tussock": 1}],
   [60, {"log_boreal": 3, "dead_tree": 0.3, "ant_mound": 0.3}], ["needles", 0.8, "5a4632"])
st("larch_burn", "some", "Burnt larch and pine taiga growing back (the great fire scars of Evenkia, the Vilyuy and the Lena-Aldan, the cut-over land round the mining towns): silver and black larch snags standing and fallen in jackstraws, white birch (the paper birch), aspen and young larch coming up thick, willow and dwarf birch, fireweed pink over everything in July, lingonberry and grass.",
   [220, {"conifer_snag": 3, "paper_birch": 3, "siberian_larch": 2, "aspen": 1, "scots_pine": 0.4}, 0.1], [1200, {"creeping_willow": 2, "dwarf_birch": 1.5, "alder_thicket": 1, "dog_rose": 0.4}, 0.25],
   [20000, {"fireweed": 4, "green_tussock": 3, "lingonberry": 1.5, "moss_carpet": 0.6}, 0.5], [80, {"log_boreal": 6, "dead_tree": 0.6}], ["needles", 0.5, "3a3430"])
st("yakutian_alas", "some", "The alases of central Yakutia (the Lena-Amga and Lena-Vilyuy plains round Yakutsk, Churapcha, Amga and Vilyuysk): round sunken meadows hundreds of metres to kilometres across where the frozen ground has thawed and sunk, a shallow lake or a dry salt-white bed in the middle, rings of sedge and reed round it, then grass, and on the warm upper slopes patches of far-northern steppe with fescue, wormwood and needle grass; a fringe of birch and larch round the rim, horses and cattle grazing, haystacks, and here and there a frost mound (bulgunnyakh) bulging out of the meadow.",
   [12, {"paper_birch": 3, "siberian_larch": 2, "river_willow": 0.4}, 0.0], [80, {"creeping_willow": 1, "dog_rose": 0.6, "dwarf_birch": 0.3}, 0.03],
   [32000, {"green_tussock": 3, "hay_meadow": 2, "steppe_fescue": 1.5, "reeds": 1, "meadow_flowers": 0.6, "wormwood": 0.6, "feather_grass": 0.4, "samphire": 0.2}, 0.6],
   [1.5, {"haystack": 1, "ant_mound": 0.3}], ["grass", 0.8, "7e7e4c"])
st("northern_hay_farm", "some", "Farms of the far north and the Far East's north (central Yakutia round Yakutsk, Pokrovsk and Namtsy, the Vilyuy's villages, the Kolyma's and Magadan's farms, the Kamchatka valley round Yelizovo and Milkovo, northern Sakhalin, the Okhotsk coast's and the tundra towns' plots): hay meadows and pasture above all, mown and stacked, potatoes and cabbages (shown by the potato), a little oats and barley (the wheat) in central Yakutia, horses and cattle, birch, willow and larch along the fences; the wild meadow's grass on the field edges.",
   [10, {"paper_birch": 3, "siberian_larch": 2, "river_willow": 1}, 0.02], [30, {"creeping_willow": 1, "dog_rose": 0.4}, 0.03],
   [40000, {"hay_meadow": 4, "pasture": 3, "potato": 1, "wheat": 0.6, "green_tussock": 1.5, "fireweed": 0.2}, 0.82], [0.4, {"haystack": 1, "hay_bales": 0.3}], ["crop", 0.8, PERMAFROST_MUD])
st("tukulan_dunes", "dry", "The tukulans of central Yakutia (the open dune fields of the Vilyuy's lower course and of the Lena's left bank north of Yakutsk): pale sand blown into dunes and ridges in the middle of the larch taiga, the crests bare and moving, Scots pine and Dahurian larch standing alone or in thin groves on the held sand, bearberry, lingonberry and lichen on the dune feet, a few tufts of grass.",
   [25, {"scots_pine": 3, "siberian_larch": 2, "dead_tree": 0.4}, 0.01], [150, {"creeping_willow": 1, "dwarf_juniper": 0.6, "dwarf_birch": 0.3}, 0.03],
   [3000, {"dry_grass": 2, "reindeer_lichen": 1.5, "dune_grass": 1, "lingonberry": 0.6}, 0.04], [2, {"log_dry": 1, "log_boreal": 0.6}], ["sand", 1.0, TUKULAN])
st("larch_taiga_river", "wet", "The rivers of the larch taiga and the Far East's north (the Angara and the Tunguskas, the Lena, the Vilyuy, the Aldan and the Olyokma, the Yana, the Indigirka and the Kolyma, the Anadyr's upper course, the Kamchatka river, the Okhotsk coast's salmon rivers): wide braided channels between gravel and sand bars, chosenia and tall willows on the bars (the river willow), sweet poplar in groves on the islands (the black poplar), larch, birch and Siberian spruce on the terraces, alder and willow thickets, horsetail and sedge in the backwaters, logs piled on the bars after the spring flood, the river icings (naledi) lingering into summer.",
   [200, {"river_willow": 3, "black_poplar": 2, "siberian_larch": 2, "paper_birch": 1, "norway_spruce": 0.6}, 0.08], [1600, {"creeping_willow": 3, "alder_thicket": 2, "arctic_willow": 1}, 0.25],
   [12000, {"green_tussock": 3, "reeds": 1, "fireweed": 0.6, "hay_meadow": 0.6}, 0.35], [30, {"log_river": 3, "driftwood": 1, "granite_boulder": 0.4, "ice_block": 0.1}], ["grit", 0.8, "7a7670"], [0.4, "8e8a82"])
st("larch_bog", "wet", "Larch bogs and tussock fens of the permafrost taiga and the Far East (the frozen flats of the Vilyuy, the Yana, the Indigirka and the Kolyma, the Okhotsk coast's and northern Sakhalin's flats, the Kamchatka valley's mires): sedge and cottongrass tussocks and sphagnum, thin crooked larches a few metres high standing far apart, many of them dead, dwarf birch, Labrador tea and bog bilberry (the blueberry heath) on the hummocks, cloudberry and cranberry, pools and frost mounds.",
   [90, {"siberian_larch": 6, "dead_tree": 0.6, "paper_birch": 0.4}, 0.05], [900, {"dwarf_birch": 3, "blueberry_heath": 2, "creeping_willow": 0.6}, 0.15],
   [26000, {"cottongrass_tussock": 4, "sphagnum_bog": 3, "green_tussock": 2, "crowberry": 0.6}, 0.6], [2, {"log_boreal": 1}], ["moss", 1.0, "5e5a3a"])
st("siberian_crags", "dry", "The bare rock of Siberia's plateaus and ranges (the Putorana's basalt steps and canyon walls, the Lena Pillars' limestone towers, the cliffs of the Lena's, the Aldan's, the Angara's and the Yenisei's gorges, the Verkhoyansk's and the Chersky's scree, the Okhotsk coast's crags): stepped cliffs of dark trap basalt, pale limestone pillars and slabs, scree aprons, a larch or a dwarf pine rooted on a ledge, lichen on every stone.",
   [15, {"siberian_larch": 2, "scots_pine": 0.5}, 0.0], [150, {"dwarf_siberian_pine": 1, "dwarf_juniper": 0.5, "arctic_willow": 0.3}, 0.03],
   [2500, {"reindeer_lichen": 2, "tundra_heath": 1, "green_tussock": 0.6}, 0.03], [300, {"talus": 4, "basalt_heap": 2, "basalt_rock": 2, "karst_pinnacle": 1, "limestone_karren": 1}],
   ["rock", 0.9, "6a6662"], [0.8, "6c6a66"])
st("larch_forest_tundra", "wet", "The forest tundra and the upper edge of the larch (the Ob's and the Taz's lower courses, the Taimyr's south and the Khatanga, the Putorana's and the Anabar's slopes, the lower Lena and the Yana, the Kolyma lowland's edge, the tops of the Central Siberian Plateau; the larch reaches farther north than any other tree, past 72 N at Ary-Mas): larch a few metres high, thin and crooked, standing far apart or in island groves over a tundra of dwarf birch, willow, lichen and moss, many trees dead or bent, the groves thinning to nothing on the ridges.",
   [110, {"siberian_larch": 7, "conifer_snag": 0.6, "dead_tree": 0.3}, 0.08], [1200, {"dwarf_birch": 4, "arctic_willow": 2, "alder_thicket": 0.6, "dwarf_siberian_pine": 0.4}, 0.25],
   [20000, {"reindeer_lichen": 3, "tundra_heath": 2, "crowberry": 1.5, "moss_carpet": 1.5, "cottongrass_tussock": 1, "lingonberry": 1}, 0.5],
   [20, {"log_boreal": 1.5, "glacial_erratic": 0.6, "snow_patch": 0.2}], ["moss", 0.9, "7a7656"])
st("siberian_mountain_tundra", "some", "The mountain tundra (the goltsy) of central and north-eastern Siberia above the larch (the Putorana's plateau tops, the Anabar's and the Byrranga's uplands, the Verkhoyansk, the Chersky and the Suntar-Khayata, the Momsky, the Kolyma upland, the Dzhugdzhur over the Okhotsk coast, the Aldan highland's bald tops): stone fields and stone rivers (kurums) of lichen-grey boulders, mats of mountain avens, dwarf willow and arctic heather (the tundra heath), Kobresia and sedge in the hollows (the Tibetan sedge's pictures), dwarf birch in the lee, snow beds into July.",
   E, [300, {"dwarf_birch": 2, "arctic_willow": 2, "dwarf_siberian_pine": 0.6}, 0.1],
   [12000, {"tundra_heath": 3, "reindeer_lichen": 3, "crowberry": 1, "green_tussock": 1, "tibetan_sedge": 0.6}, 0.3],
   [200, {"talus": 4, "moraine_rubble": 1.5, "granite_boulder": 1.5, "basalt_rock": 1, "snow_patch": 1}], ["moss", 0.7, "6a6a50"], [0.5, SCREE])

# ---------------- north-eastern Siberia ----------------
st("ne_siberian_larch_woodland", "some", "The open larch woodland of north-eastern Siberia (the Yana's, the Indigirka's and the Kolyma's basins round Batagay, Ust-Nera, Zyryanka and Srednekolymsk, the Oymyakon valley, the upper Kolyma round Susuman, Magadan's hinterland, the Omolon and the upper Anadyr): Cajander larch (the Siberian larch's short permafrost forms) in a thin open woodland ten to fifteen metres high, dwarf Siberian pine sprawling beneath on the slopes, dwarf birch, Labrador tea and bog bilberry (the blueberry heath), lingonberry, lichen and moss, tussock hollows; poplar, chosenia and willow along the gravel rivers.",
   [250, {"siberian_larch": 8, "paper_birch": 0.4, "conifer_snag": 0.6}, 0.08], [1200, {"dwarf_siberian_pine": 2.5, "dwarf_birch": 2.5, "blueberry_heath": 1.5, "alder_thicket": 0.8, "arctic_willow": 0.5}, 0.2],
   [18000, {"reindeer_lichen": 3, "lingonberry": 2, "moss_carpet": 2, "cottongrass_tussock": 1, "crowberry": 1}, 0.45], [40, {"log_boreal": 2, "talus": 0.6, "granite_boulder": 0.4}], ["moss", 0.8, "7a7656"])
st("cherskii_mountain_tundra", "some", "The mountain tundra of the Chersky and Kolyma ranges and the high Verkhoyansk (the Chersky's ridges round Ust-Nera and Pobeda, the Suntar-Khayata, the Momsky, the upper Kolyma's ranges round Susuman, the Okhotsk-Kolyma divide): grey-brown stone and frost-shattered scree from the valley tops upward, kurum stone rivers, mats of dwarf willow, mountain avens and lichen, dwarf Siberian pine in thick sprawling mats on the lower slopes and in the hollows where snow lies, thin larch only along the valley floors, river icings (naledi) into summer.",
   [6, {"siberian_larch": 3, "conifer_snag": 0.4}, 0.0], [700, {"dwarf_siberian_pine": 3, "arctic_willow": 2, "dwarf_birch": 1.5, "alder_thicket": 0.5}, 0.15],
   [10000, {"reindeer_lichen": 3, "tundra_heath": 3, "green_tussock": 1, "tibetan_sedge": 0.5}, 0.25], [240, {"talus": 5, "moraine_rubble": 2, "granite_boulder": 1, "snow_patch": 1.2, "ice_block": 0.1}],
   ["moss", 0.6, "6a6650"], [0.6, "6c6a66"])

# ---------------- the Arctic tundra and the polar desert ----------------
st("arctic_typical_tundra", "wet", "The typical and arctic tundra of the Siberian north (the Yamal's and the Gydan's north, the Taimyr's lowland and coast, the Lena-Anabar plain, the New Siberian Islands' south, Wrangel Island's valleys): low and open, a patterned carpet of moss, lichen and sedge broken by frost cracks and bare mud circles, mats of polar and net-leaved willow (the arctic willow) a hand high, mountain avens (the tundra heath), cottongrass in the wet polygons, dwarf birch only in a sheltered hollow, thaw lakes everywhere, snow beds into July; no shrub taller than a boot.",
   E, [200, {"arctic_willow": 3, "dwarf_birch": 0.6}, 0.1], [16000, {"moss_carpet": 3, "tundra_heath": 2.5, "reindeer_lichen": 1.5, "cottongrass_tussock": 1.5, "green_tussock": 1.5}, 0.35],
   [10, {"snow_patch": 0.6, "glacial_erratic": 0.4, "driftwood": 0.1}], ["moss", 0.9, "6e6a4a"])
st("kolyma_lowland_tundra", "wet", "The tundra of the north-east's coastal lowlands (the Yana-Indigirka and Kolyma lowlands round Chokurdakh and Chersky, the Alazeya's plain, the Chaun lowland round Pevek): flat ice-rich ground (the yedoma) cut by thousands of thaw lakes and drained lake beds, tussocks of cottongrass and sedge to the horizon, dwarf birch, Labrador tea (the blueberry heath) and willow knee high between, grassy mounds (baydzharakhs) left standing where the ice wedges round them melted, slumping lake shores, willow thickets along the channels.",
   E, [800, {"dwarf_birch": 3, "arctic_willow": 2.5, "blueberry_heath": 1}, 0.2], [26000, {"cottongrass_tussock": 6, "green_tussock": 2, "tundra_heath": 1.5, "moss_carpet": 1, "reindeer_lichen": 0.6}, 0.6],
   [3, {"driftwood": 0.4, "snow_patch": 0.3}], ["moss", 0.9, "6a6440"])
st("arctic_polar_desert", "dry", "The polar desert of the Arctic islands and the far north (Novaya Zemlya's northern island, the New Siberian Islands' north, Bennett and the De Long islands, Cape Chelyuskin): frost-shattered stone and grey-brown silt sorted into polygons and stripes, most of the ground bare, patches of moss and crust lichen, cushions of purple saxifrage and polar poppy (the cushion plant's pictures), tufts of polar grass and wood-rush, a mat of polar willow in a sheltered hollow, snow lying in the lee all summer.",
   E, [20, {"arctic_willow": 1}, 0.0], [4000, {"moss_carpet": 2.5, "reindeer_lichen": 1.5, "cushion_plant": 1.5, "green_tussock": 1}, 0.05],
   [140, {"talus": 3, "moraine_rubble": 2, "snow_patch": 2.5, "glacial_erratic": 1, "driftwood": 0.2}], ["grit", 0.9, "6e6a62"], [0.6, "6a6660"])
st("arctic_salt_marsh", "wet", "The salt marshes and tidal flats of the northern seas (the Ob's and the Taz's gulfs, the Yenisei's, the Khatanga's, the Lena's and the Kolyma's mouths, the Pechora Sea's bays, the Okhotsk coast's and Kamchatka's lagoons, the Anadyr's estuary): grey silt flooded by the storm tides, a short turf of alkali grass and sedge (the green tussock), arctic willow mats on the higher ground, lyme grass on the ridges, driftwood logs from the Siberian rivers piled along the tide line.",
   E, [40, {"arctic_willow": 1}, 0.02], [16000, {"green_tussock": 4, "lyme_grass": 1, "cottongrass_tussock": 0.6, "tundra_heath": 0.4}, 0.3], [12, {"driftwood": 4}], ["mud", 0.9, "4a4840"])

# ---------------- Chukotka and the Bering coast ----------------
st("chukotka_tundra", "wet", "The tundra of Chukotka's uplands and coasts west of the date line (the Anadyr's and the Chaun's hills, the Chukotka upland round Egvekinot, the Amguema's valley): bare stony ridges and rounded hills with mats of mountain avens, arctic willow and lichen, cottongrass tussock and sedge on the gentle slopes and in the valleys, dwarf birch and Labrador tea (the blueberry heath) in the lee, willow thickets along the rivers, snow beds and frost-sorted stone everywhere; no trees.",
   E, [400, {"arctic_willow": 3, "dwarf_birch": 1.5, "blueberry_heath": 0.6}, 0.15], [18000, {"tundra_heath": 3, "cottongrass_tussock": 2.5, "reindeer_lichen": 2, "green_tussock": 1.5, "moss_carpet": 1}, 0.4],
   [90, {"talus": 3, "glacial_erratic": 1, "moraine_rubble": 1, "snow_patch": 1}], ["moss", 0.8, "6e6a4a"], [0.3, "8e8a82"])
st("bering_shrub_tundra", "wet", "The shrub tundra of the Bering Sea's shores, the Koryak country and northern Kamchatka (the Anadyr's lowland, the Koryak coast from Korf to Navarin, the Penzhina's mouth, the Parapolsky Dol, the Karaginsky coast): tussock and sedge flats with dwarf birch, willow and Labrador tea, and on every slope and ridge thickets of Siberian alder (the alder thicket) and dwarf Siberian pine, head high and sprawling, crowberry and lichen on the stony knolls, fog off the sea.",
   E, [2000, {"alder_thicket": 3, "dwarf_siberian_pine": 2.5, "dwarf_birch": 2.5, "arctic_willow": 2, "blueberry_heath": 0.6}, 0.3],
   [22000, {"cottongrass_tussock": 3, "tundra_heath": 2.5, "green_tussock": 2, "crowberry": 1.5, "reindeer_lichen": 1, "fireweed": 0.2}, 0.5],
   [15, {"talus": 1, "basalt_rock": 0.6, "snow_patch": 0.4, "driftwood": 0.2}], ["moss", 0.8, "6a6a44"])

# ---------------- Kamchatka, the northern Kurils, Sakhalin and the Okhotsk coast ----------------
st("kamchatka_stone_birch", "wet", "The stone birch forest of Kamchatka and the northern Kurils (the hills of the east and west coasts and the volcanoes' lower slopes round Petropavlovsk, Yelizovo, Nalychevo and Kronotsky, the southern tip round Kuril Lake, Paramushir's and Shumshu's sheltered slopes): Erman's stone birch, cream-white and peeling, gnarled, leaning and many-stemmed, standing apart in a park ten to fifteen metres high, lower and more crooked toward the sea and the treeline, with rowan and alder between, and under them a head-high summer meadow of meadowsweet, cow parsnip and Kamchatka thistle, reedgrass and ferns (shown by the meadow flowers, the fireweed, the grass and the sword fern), elder, dwarf pine creeping in from above.",
   [260, {"ermans_birch": 8, "rowan": 0.6, "japanese_alder": 0.4}, 0.06], [700, {"alder_thicket": 2, "dwarf_siberian_pine": 1, "elder": 0.6, "dog_rose": 0.3}, 0.12],
   [24000, {"meadow_flowers": 3, "green_tussock": 3, "fireweed": 1.5, "sword_fern": 1, "hay_meadow": 0.6}, 0.5], [40, {"log_wet": 1.5, "basalt_rock": 1, "lava_aa": 0.3}], ["leaves", 0.8, "5a4a34"])
st("kamchatka_elfin_wood", "some", "The elfin wood of Kamchatka, the northern Kurils and the Koryak country (the belt between the stone birch and the mountain tundra, from 600-800 m in the south down to the sea's edge in the north, and whole hillsides of the Sredinny and the Koryak ranges): Siberian alder (the alder thicket) and dwarf Siberian pine two to four metres high in thickets so dense and springy they are all but impassable, a crooked stone birch here and there, golden rhododendron (the rhododendron), crowberry and meadow in the openings, snow lying in the gullies into July.",
   [20, {"ermans_birch": 3}, 0.0], [3500, {"alder_thicket": 5, "dwarf_siberian_pine": 4, "arctic_willow": 0.6, "rhododendron": 0.5}, 0.35],
   [12000, {"green_tussock": 2, "crowberry": 1.5, "tundra_heath": 1, "meadow_flowers": 1, "fireweed": 0.4}, 0.35], [60, {"basalt_rock": 2, "talus": 1, "snow_patch": 0.6}], ["leaves", 0.6, "5a4e36"])
st("kamchatka_tall_herb_meadow", "wet", "The tall-herb meadows of Kamchatka and the northern Kurils (the coastal terraces, the burnt and cleared hills, the avalanche tracks and the river flats round Petropavlovsk, Ust-Kamchatsk and Ust-Bolsheretsk, Shumshu's and Paramushir's lowlands): a summer jungle of Kamchatka meadowsweet, cow parsnip, Kamchatka thistle and groundsel up to three metres high by August (shown by the meadow flowers, the fireweed and the hay meadow), reedgrass and ferns below, a lone stone birch or an alder clump, bears' paths through it.",
   [6, {"ermans_birch": 3, "japanese_alder": 0.5}, 0.0], [150, {"alder_thicket": 1.5, "elder": 0.5}, 0.03],
   [34000, {"meadow_flowers": 4, "green_tussock": 2.5, "fireweed": 2, "hay_meadow": 1.5, "sword_fern": 1}, 0.7], [4, {"basalt_rock": 1, "log_wet": 0.5}], ["grass", 0.9, "6a7a40"])
st("kamchatka_volcano", "dry", "The volcanoes of Kamchatka and the northern Kurils (Klyuchevskaya and its group, Kronotsky, Koryaksky and Avachinsky above Petropavlovsk, Mutnovsky, Gorely, Tolbachik's lava fields, Shiveluch, Karymsky, Alaid on Atlasov Island, Ebeko on Paramushir): black and rust-red cinders, fresh and old lava flows, grey ash and pumice drifted into dunes, a tuft of grass or a mat of willow on the older ground, the yellow stains of the fumaroles, snow and ice on the cones.",
   E, [40, {"arctic_willow": 1, "alder_thicket": 0.5, "dwarf_siberian_pine": 0.5}, 0.01], [1500, {"green_tussock": 1, "tundra_heath": 0.6, "moss_carpet": 0.6}, 0.02],
   [260, {"lava_aa": 5, "basalt_heap": 2, "basalt_rock": 2, "snow_patch": 1}], ["clinker", 0.9, "3a3432"], [0.6, BASALT])
st("kamchatka_valley_forest", "some", "The forest of central Kamchatka's valley (the Kamchatka river's basin round Milkovo, Kozyrevsk and Klyuchi, between the Sredinny and the Eastern ranges): the peninsula's only conifer forest, Cajander larch (the Siberian larch) and Ayan spruce (the Yezo spruce, the same tree) tall and open on the dry terraces, white birch and Erman's stone birch among them, sweet poplar (the black poplar) in the floodplains, alder and rowan, dwarf pine on the slopes above, tall herbs in every opening, Klyuchevskaya's cone over it all.",
   [450, {"siberian_larch": 4, "yezo_spruce": 2.5, "paper_birch": 1.5, "ermans_birch": 1, "black_poplar": 0.4, "conifer_snag": 0.4}],
   [600, {"alder_thicket": 1.5, "rowan": 0.6, "dwarf_siberian_pine": 0.6, "dog_rose": 0.3}, 0.1],
   [14000, {"green_tussock": 2.5, "lingonberry": 1.5, "meadow_flowers": 1, "moss_carpet": 1, "bilberry": 0.6, "fireweed": 0.4}],
   [60, {"log_conifer": 2, "log_boreal": 1.5, "basalt_rock": 0.6, "ant_mound": 0.3}], ["needles", 0.8, "4a3e2c"])
st("sakhalin_dark_taiga", "wet", "The dark conifer taiga of Sakhalin north of 48 N (the slopes of the Eastern and the Western Sakhalin mountains, the Tym's and the Poronay's valleys, the Schmidt peninsula): Ayan spruce (the Yezo spruce, the same tree) and Sakhalin fir dark and close, Erman's stone birch and white birch in the gaps, Kuril larch (the Japanese larch's pictures) on the drier and burnt ground, a dense undergrowth of Kuril bamboo (the dwarf bamboo) in the south and the middle of the island giving way to bilberry, moss and ferns northward, mossy logs everywhere, fog off the Sea of Okhotsk.",
   [680, {"yezo_spruce": 4, "sakhalin_fir": 3, "ermans_birch": 1.2, "japanese_larch": 1, "paper_birch": 0.8, "conifer_snag": 0.5}],
   [2500, {"sasa": 5, "alder_thicket": 0.8, "rowan": 0.3, "rhododendron": 0.3}, 0.2], [9000, {"bilberry": 2, "sword_fern": 2, "moss_carpet": 2, "green_tussock": 1}],
   [100, {"log_conifer": 4, "granite_mossy": 1.5, "basalt_rock": 0.4}], ["needles", 0.9, "3f4a2c"])
st("okhotsk_coast", "some", "The shores of the Sea of Okhotsk, Kamchatka, Sakhalin and the northern Kurils (Magadan's bays, the Okhotsk coast round Ayan and Okhotsk, the Shantar islands, Sakhalin's lagoon coasts, Kamchatka's black sand beaches round Khalaktyrka, Paramushir's shores): grey shingle and black volcanic sand under dark headlands, a ridge of beach rye (the lyme grass) and sea pea, crowberry heath and dwarf Siberian pine on the old beach ridges behind, rugosa rose (the dog rose), wind-cropped stone birch and alder in the gullies, bleached driftwood and kelp along the tide line, fog much of the summer.",
   [15, {"ermans_birch": 3, "siberian_larch": 1}, 0.0], [500, {"dwarf_siberian_pine": 3, "alder_thicket": 1.5, "dog_rose": 0.6, "arctic_willow": 0.6}, 0.08],
   [10000, {"lyme_grass": 3, "green_tussock": 2.5, "crowberry": 1.5, "tundra_heath": 0.6}, 0.3], [25, {"driftwood": 4, "basalt_rock": 1.5, "granite_boulder": 1}], ["sand", 0.7, BASALT], [0.3, "5a5650"])

# ---------------- the other packs' stands: their descriptions trimmed or widened to this box ----------------
ABOUT = {
    # Europe's
    "taiga_north": "Northern taiga of the Pechora and the Urals' western foot (the Komi north round Inta and the Usa, the Pechora's middle course): low, thin spruce (the Siberian spruce, drawn as the spruce) and pine far apart, birch thickening toward the forest's edge, lichen and crowberry under them, bogs everywhere between.",
    "taiga_spruce": "Spruce taiga on the moister, richer ground of the Pechora basin and the Urals' western slopes: a dark wall of Siberian spruce (drawn as the spruce), Scots pine on the drier knolls, birch and aspen in the gaps, bilberry and moss beneath.",
    "fell_birch": "The birch belt of the northern and Polar Urals: crooked, many-stemmed birches 2-6 m high in an open park, heather, crowberry, bilberry and pale reindeer lichen between the trunks, dwarf birch and juniper, a few rowans; the birch thins and shrinks upward and stops.",
    "fell_heath": "The low mountain heath of the northern and Polar Urals above the birch: an ankle-high carpet of crowberry, dwarf birch, lichen and arctic heather, mountain avens on lime, willow in the wet hollows, bare rock and boulders, cairns on the passes.",
    "fell_high": "The high tops of the Urals (the Polar and Subpolar Urals' ridges round Narodnaya, the northern Urals' stone fields): boulder fields and frost-sorted gravel, moss and lichen in patches, a few grass tufts, snow beds lying into August.",
    "fell_bog": "The mires of the Urals' northern foothills and the Pechora: string bogs of sedge, cottongrass and sphagnum with dwarf birch and cloudberry on the ridges, pools between.",
    "fell_stream": "The streams of the northern Urals and the Bolshezemelskaya tundra: willow scrub, dwarf birch and a few birches along the banks, braided gravel bars and boulders, sedge and grass.",
    "forest_tundra": "Forest tundra west of the Urals (the Pechora's lower course, the Usa round Vorkuta): open stands of low crooked birch and Siberian spruce (the spruce) far apart over a lichen and crowberry heath with dwarf birch, the trees thinning out toward the tundra.",
    "shrub_tundra": "The southern shrub tundra of the Siberian north and the Bolshezemelskaya (the Bolshezemelskaya round Vorkuta, the Yamal's and the Gydan's south, the Taimyr's south, the Putorana's northern foot, the Anabar): knee-high dwarf birch and willow scrub over a carpet of crowberry, lichen, cloudberry and moss, cottongrass in every hollow, a little alder in the valleys, no trees but along the rivers' sheltered banks.",
    "tundra_bog": "Palsa and polygon mires of the tundra, the forest tundra and Kamchatka's lowlands (the Bolshezemelskaya's and the Yamal's south, the Commander Islands' flats, western Kamchatka's great coastal bogs): frozen peat mounds and wet sedge and cottongrass hollows, sphagnum, dwarf birch and cloudberry on the hummocks.",
    "arctic_coast": "The Arctic, Bering and Pacific islands' shores (the Kara and Laptev Seas' shores, the Yamal's and the Taimyr's coasts, the East Siberian Sea's, the Commander and Near Islands' beaches): lyme grass on the sand and shingle, a salt turf in the bays, silvery drifted logs from the Siberian rivers piled on every beach.",
    "taiga_farm": "Farms of the taiga's edge (the Angara's and the upper Lena's forest villages, the Sayan's foothills, the Urals' and the West Siberian plain's forest villages round Tobolsk, Tomsk's north and Kolpashevo, the Pechora's): hay and pasture with white-wrapped silage bales, barley and oats, potatoes, birches and rowans by the houses and along the field ditches, lupins on the verges, the forest close round.",
    "taiga_clearing": "Felled and burnt taiga growing back, and the cleared ground round the villages (the Urals', the Pechora's and the Angara's logged land, the burns of Transbaikalia and the Da Hinggan): a thicket of young birch, aspen and pine among stumps and slash, fireweed blazing pink, raspberry and grass, a few seed trees left standing.",
    "ice_cap": "The glaciers and ice fields (Novaya Zemlya's ice cap, the Byrranga's and the Polar Urals' small glaciers, the Altai's round Belukha, the Kodar's, the Suntar-Khayata's and the Chersky's, the Koryak's and Kamchatka's volcano glaciers): snow and ice, a few dirty snow banks, moraine where the ice ends.",
    "solonchak": "Salt flats and salt-crusted hollows (the Kulunda's and the Baraba's salt lakes, the Kazakh steppe's sors, the soda flats of the Daurian and Hulunbuir lakes, the dry salt beds of Yakutia's alases): white crust and mud, glasswort and saltwort on the rims, tamarisk in the south.",
    # the Middle East's and East Asia's: the steppe, the Altai, the Junggar's edge and the Kazakh semi-desert
    "meadow_steppe": "Meadow steppe and steppe grassland (the Kazakh steppe's north, the Ishim, Baraba and Kulunda steppes, the Krasnoyarsk, Kansk and Irkutsk steppes, the Southern Urals' eastern foot, the unploughed slopes): knee-high feather grass silvery in the wind, fescue and sage, flowers in spring, wormwood on the grazed ground, blackthorn and dog rose in the gully heads, no trees.",
    "dry_steppe": "Dry fescue and feather-grass steppe and wormwood steppe (the Ural steppes round Orsk, the Turgay's, the Kazakh steppe south of Kostanay and Astana): a low grey-green and straw sward, feather grass and fescue, wormwood on the poorer and saltier ground, bare earth between the tufts.",
    "dry_steppe_farm": "Dry farming of the Ural and Kazakh steppes (round Orsk, Kostanay and Astana): wide wheat fields on chestnut soil, fallow and sunflower, a thin line of Siberian elm or Russian olive along the road (the elm shown by the poplar), hay stacked on the field edge.",
    "forest_steppe_farm": "Farmland of the forest steppe's east end (Chelyabinsk, Kurgan, Bashkiria's east, the Kazakh north round Petropavlovsk): wheat, sugar beet, sunflower, maize and potatoes on black earth, birch and poplar shelterbelts, oak woods in the gullies of the west.",
    "forest_steppe_oakwood": "The oak woods of the forest steppe's east end (the gully woods of the Belaya and the Ufa, the Southern Urals' western foot, the Orenburg steppe's ravines): pedunculate oak with small-leaved lime, ash and field maple (and the Norway and Tatar maples), wild apple and pear at the edges, hazel and blackthorn below.",
    "pine_heath_forest": "Scots pine forest on the sandy terraces of the forest steppe's rivers (the Belaya's, the Ufa's and the Ural's upper course): straight orange-topped pines, a few birches and oaks, heather, bilberry and wavy hair-grass beneath, sand showing on the tracks.",
    "pontic_coast": "The sandy shores of the steppe's big lakes where they lie near the box's edge (Tengiz, Chany, Zaysan, the Kulunda's lakes): shell and sand beaches, lyme grass and saltwort, tamarisk and sea buckthorn, reeds in the bays.",
    "caspian_reed_delta": "The reedbeds of the steppe's rivers and lakes (the Ural's and the Tobol's backwaters, the Ishim's and the Irtysh's flood lakes, Tengiz's, Chany's and the Kulunda's lake shores, Zaysan's and the Black Irtysh's delta): walls of reed four metres high, reedmace, floating reed islands, willow and white poplar on the levees.",
    "reed_fen": "Reed fen and river marsh of the Urals' foot and southern Siberia (the Belaya's marshes, the Tobol's and the Iset's, the Angara's and the Oka's backwaters, the Selenga's delta into Baikal, the Irkut's flats): a sea of reeds and reedmace, sedge, alder carr and willows standing in the water.",
    "sarmatic_forest": "The mixed forest of the box's north-western corner (the Kama's and the Chusovaya's country at the Urals' western foot): spruce (the Siberian spruce), birch and Scots pine in about equal measure, aspen in every gap, oak, small-leaved lime and Norway maple (the sycamore's pictures) on the richer ground, grey alder thickets along the old fields; hazel below, bilberry and wood sorrel, ant mounds.",
    "raised_bog": "Raised bogs and fens of the mixed forest's east end (the Kama's and the Urals' western foot's bogs): sphagnum hummocks and lawns, heather and cottongrass, stunted pine and birch, reed and sedge fen and alder carr round the edge.",
    "northern_pasture": "Open grass of the mixed forest's east end (water meadows and hay meadows by the Kama's tributaries, the abandoned fields of the collective farms going back to birch): pasture and hay with birch and willow clumps, alder by the ditches, grey boulders.",
    "central_farm": "Farms of the mixed forest's east end (the Kama's and the Chusovaya's country at the Urals' western foot): long strips of wheat, rye and triticale, rape, potatoes, maize and beet, old apple trees and lime avenues along the roads, birch and willow by the field ditches.",
    "sand_desert": "The sand deserts of the Kazakh semi-desert's north (the Turgay's and the Irgiz's sands, the Big Barsuki's northern end): ridged and hummocky grey-yellow sand held by white saxaul, small gnarled trees two to five metres high with drooping green twigs, and by the leafless switches of calligonum, ephedra and the odd pink tamarisk, sand sedge and three-awn grass in tufts between, the dune crests bare.",
    "saxaul_woodland": "Black saxaul woodland of the Zaysan basin's and the Kazakh semi-desert's damp hollows and old river beds: grey-barked, crooked saxaul trees four to eight metres high, standing ten to thirty metres apart, their crowns of jointed green twigs hanging like a weeping willow's, over grey takyr clay and sand, saltwort and wormwood between.",
    "junggar_desert": "The deserts of the Zaysan basin and the Black Irtysh's plain, the Junggar's north-western edge: saxaul trees and bushes a few metres apart on the sand ridges, calligonum, ephedra and nitraria, wormwood and needle grass on the gravel, sand sedge greening briefly in spring.",
    "tarim_tugai": "The poplar groves of the desert rivers at the box's southern edge (the Black Irtysh and the Zaysan basin's streams): wide-crowned turanga poplars, gnarled and often half dead, gold in October, standing in sand and grey silt among pink tamarisk thickets, camelthorn and liquorice, reed in the old channels.",
    "tugai": "Tugai, the river forest of the box's dry south (the Irtysh's banks below Zaysan, the Ural's and the Tobol's upper courses, the Kazakh semi-desert's rivers): a green ribbon of Euphrates poplar (turanga), short-trunked and wide-crowned, gold in autumn, with willows and Russian olive, pink tamarisk thickets and their sand mounds, walls of reed, plume grass and liquorice, camelthorn on the dry banks, dead grey poplars where the water has gone.",
    "tian_shan_steppe": "The foothill and montane steppe of the Saur and the Tarbagatai at the box's southern edge: feather grass and fescue, wormwood on the stony ground, tall pale tussocks of chiy grass in the flats, Caragana and wild rose bushes, juniper creeping on the higher slopes.",
    "xinjiang_oasis_farm": "The irrigated farms of the Zaysan basin and the Black Irtysh's valley at the box's southern edge: wheat and maize (the cotton of Xinjiang's oases does not grow this far north), walls of tall poplars round every field and along every road, willows and Russian olive by the canals, apricot round the villages.",
    "high_asia_scree": "The high scree and moraine of the box's southern ranges (the Altai's round Belukha and the Tavan Bogd, the Sayan's round Munku-Sardyk, the Khangai's round Otgontenger, the Kodar's): grey and brown rubble, moraine ridges and boulder fans, a cushion plant or a tuft in the lee of a stone, snow beds, cairns on the passes.",
    "mountain_river_ca": "The rivers of the Altai, the Sayan and Mongolia (the Katun, the Chuya and the Bukhtarma, the Khovd and the Yenisei's Tuvan headwaters, the Selenge, the Orkhon and the Tuul): grey or clear water over boulders and braided gravel, sea buckthorn thickets orange with berries in autumn, willows and birch, poplar lower down, tamarisk on the bars.",
    "altai_mountain_steppe": "Mountain steppe of the Altai and Tuva (the Chuya and Kurai steppes, the Ukok's edge, the Bukhtarma, Mongolia's Bayan-Ölgii and Khovd, Tuva's and the Minusinsk basin's steppe, the Khangai's dry slopes): feather grass and fescue on gravel, wormwood and thyme on the stony slopes, Caragana and spiraea bushes, a larch grove on the shaded side of each valley, granite tors; a ger or two in summer and an ovoo on the pass.",
    "tibetan_wet_meadow": "The wet sedge meadows and bogs of Mongolia's and Tuva's high valleys (the Khangai's and the Darkhad's wet valleys, Tuva's lake shores, the Great Lakes basin's springs, the Altai's and the Sayan's high flats): tussocks and hummocks of Kobresia sedge in standing water, green against the bare plain, pools, frost mounds.",
    # East Asia's: the Amur's edge
    "granite_pine_crags": "Bare granite domes and ridges of the Amur's and the Ussuri's hills (the Lesser Khingan's crags, the Bureya's and the Sikhote-Alin's outcrops): pines rooted in the cracks (the red pine's pictures), a few oaks, azaleas, sedge and silver grass on the ledges, tors, boulders and grus.",
    "manchurian_coast": "The shores of the Tatar Strait's southern coast (the Sikhote-Alin's coast round Sovetskaya Gavan and Vanino): wind-cropped Mongolian oak and birch on the headlands, a few pines, sedge and meadow on the terraces, driftwood and dark rock.",
    "manchurian_meadow_steppe": "Meadow steppe of the Amur's and the Nen's plains at the box's southern edge (the Nen's upper plain, the Zeya-Bureya plain's dry rises): needlegrass, Leymus and sedge with forbs, grazed, with a lone elm (shown by the zelkova's pictures) and willows by the water.",
    # North America's
    "north_slope_river": "A river of the tundra on its gravel bars (the Yamal's, the Taimyr's, the Kolyma lowland's and Chukotka's rivers): thickets of willow, river beauty and sedge, stranded driftwood; no trees this far north.",
    "wet_sedge_tundra": "Wet tundra of the Arctic coastal plains and the river deltas (the Lena's, the Yana's, the Indigirka's and the Kolyma's deltas, the Taimyr's and the Yamal's lake country): water sedge and cottongrass in flooded polygons round thaw ponds, low willow on the rims.",
    "arctic_alpine_tundra": "Mountain tundra of the far north-east, above and beyond any tree (Chukotka's and the Koryak's ranges, Kamchatka's ridges above the elfin wood, the Commander and Near Islands' tops): a thin turf of mountain avens, crowberry, sedge and lichen with prostrate willow and dwarf birch in the hollows, frost-shattered rock, and snow that lasts the summer.",
    "fellfield": "Polar desert and the frost-shattered heights of the northern mountains (the Byrranga's, the Putorana's and the Chersky's highest tops, Novaya Zemlya's and Wrangel Island's ranges, Chukotka's and the Koryak's peaks): bare broken rock and gravel with scattered cushions of purple saxifrage, mountain avens and lichen, and snow lying late in the hollows.",
    "aleutian_heath": "Treeless maritime tundra of the Commander Islands and the Near and Rat Islands of the Aleutians: crowberry heath and deep wind-combed grass and sedge with Nootka lupine, on dark volcanic rock.",
    # East Asia's
    "goltsy_dwarf_pine": "The bald mountains (goltsy) of Transbaikalia, the Amur's ranges and the north-east above the larch (about 700-1700 m: the Khamar-Daban's and the Khentii's tops, the Yablonovy, the Dzhagdy, the Tukuringra, the Bureya and the Badzhal, the Aldan highland, the Dzhugdzhur, the Verkhoyansk's, the Chersky's and the Kolyma upland's lower slopes, Magadan's hills): head-high thickets of dwarf Siberian pine sprawling over the boulder fields, a last stunted larch and stone birch, dwarf birch and willow, lichen-grey stone rivers, reindeer lichen and crowberry, snow beds into July.",
    "manchurian_spruce_fir": "Dark spruce-fir taiga of the Lesser Khingan's tops, the Sikhote-Alin and the Bureya uplands, the lower Amur and the Okhotsk coast north to Ayan and Okhotsk: Ayan spruce (the Yezo spruce) and white-barked fir (shown by the Sakhalin fir's pictures), Erman's birch and larch, a few Korean pines in the south, a deep carpet of moss, bilberry and ferns, and fallen trunks rotting under them.",
    "dahurian_larch_forest": "The light larch forest of the box's south-east (the Da Hinggan from Hulunbuir to Mohe, the Dzhagdy and the Tukuringra, Transbaikalia round Chita, the Shilka's and the Argun's valleys, the Zeya's and the Bureya's upper basins): Dahurian larch (the Siberian larch's pictures) standing open and light, pale green in summer and gold in September, Asian white birch (the paper birch's pictures) thick in the burns, Scots pine on the sandy and rocky ridges, Mongolian oak and black birch on the warm lower slopes in the east, Dahurian rhododendron (the azalea) pink in May, lingonberry, bilberry and moss beneath, fire scars everywhere.",
    # Japan's
    "hokkaido_river": "A Sakhalin river on its gravel bars (the Tym, the Poronay and the short rivers of the east coast): willow thickets and alder, spruce and fir on the terraces, white birch, giant butterbur and dwarf bamboo on the banks, log jams and cobbles.",
    "ermans_birch_belt": "The forest's upper edge on Sakhalin's mountains (the Eastern and Western Sakhalin ranges, from about 600 m): crooked Erman's birch, white and peeling pink, bent downhill by the snow, a last dwarfed spruce and fir, Kuril bamboo (the dwarf bamboo) between, and creeping pine coming in from above.",
    "alpine_creeping_pine": "The tops of Sakhalin's mountains above the trees (about 1000 m and up: Lopatin and the Eastern Sakhalin range's ridges): head-high mats of creeping pine (dwarf Siberian pine) over the ridges, a last crooked Erman's birch or dwarfed fir, golden rhododendron, mountain heath and flower meadows, stone fields and snow beds.",
}
SWAP = {}   # none: every stand named in a kept entry is kept

# ---------------- the ecoregions ----------------
R = {}
FROM = {}   # the pack each entry is read from
def region(plain, base=None, **more):
    return dict(dict(base or {}, plain=plain), **more)
def keep(name, pack, from_name=None, **changes):
    """The other pack's entry, then changed (a change to None drops it)."""
    entry = copy.deepcopy(PACKS[pack]["ecoregions"][from_name or name])
    assert "split" not in entry, name
    for ground, value in changes.items():
        if value is None:
            entry.pop(ground, None)
        else:
            entry[ground] = value
    R[name] = entry
    FROM[name] = pack
def split(name, how, at, first, second):
    R[name] = {"split": {"lat": at, "north": first, "south": second}} if how == "lat" else {"split": {"lon": at, "west": first, "east": second}}

# ---- the Middle East's: the Kazakh steppes and uplands, the Altai, the Sayan, the Junggar, the West Siberian forest
# steppe, the East European forest steppe, the Pontic steppe's and the Sarmatic forest's east ends
for name in ("Altai alpine meadow and tundra", "Altai montane forest and forest steppe", "Altai steppe and semi-desert", "Junggar Basin semi-desert",
             "Kazakh forest steppe", "Kazakh semi-desert", "Kazakh steppe", "Kazakh upland steppe", "Sayan alpine meadows and tundra",
             "Sayan montane conifer forests", "South Siberian forest steppe", "Western Siberian hemiboreal forests", "East European forest steppe"):
    keep(name, "me")
keep("Sarmatic mixed forests", "me", coast="taiga_river")   # the Kama's and the Urals' foot: no sea
# the whole of this box is east of 44 E: the eastern half of the Middle East's (and Europe's) split, its Caucasus steps
# swapped for the Southern Urals' forest
keep("Pontic steppe", "me", "Pontic steppe, the Volga, the Urals' south and the Caucasus' foothills",
     high=[[600, "meadow_steppe"], [600, "urals_south_forest", 0.3]])

# ---- Europe's: the Urals, the Pechora taiga and the Bolshezemelskaya tundra (no sea there but the Arctic's)
inland = dict(coast="taiga_river", salt="taiga_bog", mangrove="taiga_bog")
R["Scandinavian and Russian taiga"] = copy.deepcopy(EU["ecoregions"]["Scandinavian and Russian taiga"])
R["Urals montane forest and taiga"] = copy.deepcopy(EU["ecoregions"]["Urals montane forest and taiga"])
for half in ("Scandinavian and Russian taiga, the northern taiga", "Scandinavian and Russian taiga, the middle and southern taiga",
             "Urals montane forest and taiga, the middle and northern Urals"):
    keep(half, "eu", **inland)
keep("Urals montane forest and taiga, the Southern Urals", "eu")
keep("Northwest Russian-Novaya Zemlya tundra", "eu", salt="arctic_salt_marsh", mangrove="arctic_salt_marsh")

# ---- East Asia's: Dauria, the Selenge, Transbaikalia, the Khangai, the Da Hinggan, the Amur, Manchuria, the Ussuri
for name in ("Amur meadow steppe", "Da Hinggan-Dzhagdy Mountains conifer forests", "Daurian forest steppe", "Great Lakes Basin desert steppe",
             "Khangai Mountains alpine meadow", "Khangai Mountains conifer forests", "Northeast China Plain deciduous forests",
             "Sayan Intermontane steppe", "Selenge-Orkhon forest steppe", "Trans-Baikal Bald Mountain tundra", "Trans-Baikal conifer forests",
             "Ussuri broadleaf and mixed forests"):
    keep(name, "ea")
keep("Manchurian mixed forests", "ea", "Manchurian mixed forests, Manchuria")   # all of it here is north of East Asia's cut at 40 N
R["Mongolian-Manchurian grassland"] = copy.deepcopy(EA["ecoregions"]["Mongolian-Manchurian grassland"])
for half in R["Mongolian-Manchurian grassland"]["split"].values():
    if isinstance(half, str):
        keep(half, "ea", high=None)   # its step to north China's pine and oak at 1600 m: no such height in this box's part
# the Okhotsk-Manchurian taiga runs from the Sikhote-Alin's north up the Okhotsk coast to Ayan and Okhotsk: East Asia's
# entry south of 54 N (the lower Amur, Sovetskaya Gavan, De-Kastri), the colder coast north of it new
split("Okhotsk-Manchurian taiga", "lat", 54.0, "Okhotsk-Manchurian taiga, the Okhotsk coast and the Dzhugdzhur", "Okhotsk-Manchurian taiga, the lower Amur")
keep("Okhotsk-Manchurian taiga, the lower Amur", "ea", "Okhotsk-Manchurian taiga", coast="okhotsk_coast", sand="okhotsk_coast")

# ---- North America's: the Commander Islands and the Near and Rat Islands
keep("Aleutian Islands tundra", "na", ice="ice_cap", creek="north_slope_river", swamp="tundra_bog", salt="arctic_salt_marsh",
     mangrove="arctic_salt_marsh", sand="arctic_coast", rock="fellfield")

# ---- new: the West Siberian plain (cut at 61 N, between the middle taiga and the northern taiga)
ws = {"creek": "siberian_floodplain", "swamp": "vasyugan_bog", "mangrove": "vasyugan_bog", "farm": "taiga_farm", "sand": "taiga_pine",
      "salt": "solonchak", "ice": "ice_cap", "coast": "siberian_floodplain"}
split("West Siberian taiga", "lat", 61.0, "West Siberian taiga, the northern taiga", "West Siberian taiga, the middle and southern taiga")
R["West Siberian taiga, the middle and southern taiga"] = region("west_siberian_dark_taiga", ws, open=[0.25, "vasyugan_bog"])
R["West Siberian taiga, the northern taiga"] = region("west_siberian_pine_lichen", ws, swamp="west_siberian_lake_bog", mangrove="west_siberian_lake_bog",
    sand="west_siberian_pine_lichen", open=[0.2, "west_siberian_lake_bog"], dense=[0.6, "west_siberian_dark_taiga"], high=[[350, "larch_forest_tundra"]])

# ---- new: the larch taiga of central Siberia and Yakutia (East Siberian taiga cut at 116 E: the Central Siberian
# Plateau and the Angara west, Yakutia and the Aldan east)
yk = {"creek": "larch_taiga_river", "swamp": "larch_bog", "mangrove": "larch_bog", "farm": "northern_hay_farm", "sand": "tukulan_dunes",
      "salt": "solonchak", "ice": "ice_cap", "rock": "siberian_crags", "coast": "larch_taiga_river"}
split("East Siberian taiga", "lon", 116.0, "East Siberian taiga, the Central Siberian Plateau", "East Siberian taiga, Yakutia")
R["East Siberian taiga, the Central Siberian Plateau"] = region("east_siberian_larch_taiga", yk, farm="taiga_farm", sand="taiga_pine",
    open=[0.3, "larch_burn"], dense=[0.7, "sayan_dark_taiga"], high=[[750, "larch_forest_tundra"], [1050, "siberian_mountain_tundra"]])
R["East Siberian taiga, Yakutia"] = region("east_siberian_larch_taiga", yk, open=[0.3, "yakutian_alas"],
    high=[[1000, "goltsy_dwarf_pine"], [1500, "siberian_mountain_tundra"]])
R["Northeast Siberian taiga"] = region("ne_siberian_larch_woodland", yk, coast="okhotsk_coast", sand="larch_taiga_river", dense=[0.55, "east_siberian_larch_taiga"],
    high=[[800, "goltsy_dwarf_pine"], [1300, "siberian_mountain_tundra"], [2000, "fellfield"]])
R["Cherskii-Kolyma mountain tundra"] = region("cherskii_mountain_tundra", yk, swamp="wet_sedge_tundra", mangrove="wet_sedge_tundra", sand="larch_taiga_river",
    rock="fellfield", dense=[0.2, "ne_siberian_larch_woodland"], high=[[1600, "fellfield"]])
R["Okhotsk-Manchurian taiga, the Okhotsk coast and the Dzhugdzhur"] = region("manchurian_spruce_fir", yk, coast="okhotsk_coast", sand="okhotsk_coast",
    salt="arctic_salt_marsh", mangrove="arctic_salt_marsh", open=[0.35, "ne_siberian_larch_woodland"], high=[[700, "goltsy_dwarf_pine"], [1200, "siberian_mountain_tundra"]])

# ---- new: the Arctic tundra and the polar desert
tu = {"creek": "north_slope_river", "swamp": "wet_sedge_tundra", "coast": "arctic_coast", "sand": "arctic_coast", "salt": "arctic_salt_marsh",
      "mangrove": "arctic_salt_marsh", "ice": "ice_cap", "rock": "fellfield", "farm": "northern_hay_farm"}
split("Yamal-Gydan tundra", "lat", 70.0, "Yamal-Gydan tundra, the arctic tundra", "Yamal-Gydan tundra, the shrub tundra")
R["Yamal-Gydan tundra, the arctic tundra"] = region("arctic_typical_tundra", tu)
R["Yamal-Gydan tundra, the shrub tundra"] = region("shrub_tundra", tu, swamp="tundra_bog", dense=[0.08, "larch_forest_tundra"])
split("Taimyr-Central Siberian tundra", "lat", 72.0, "Taimyr-Central Siberian tundra, the Taimyr's north and the Byrranga",
      "Taimyr-Central Siberian tundra, the Taimyr lowland's south, the Putorana and the Anabar")
R["Taimyr-Central Siberian tundra, the Taimyr's north and the Byrranga"] = region("arctic_typical_tundra", tu, high=[[350, "fellfield"]])
R["Taimyr-Central Siberian tundra, the Taimyr lowland's south, the Putorana and the Anabar"] = region("shrub_tundra", tu, swamp="tundra_bog",
    rock="siberian_crags", dense=[0.08, "larch_forest_tundra"], high=[[500, "siberian_mountain_tundra"], [1100, "fellfield"]])
R["Northeast Siberian coastal tundra"] = region("kolyma_lowland_tundra", tu, dense=[0.08, "larch_forest_tundra"], high=[[300, "siberian_mountain_tundra"]])
R["Novosibirsk Islands Arctic desert"] = region("arctic_polar_desert", tu)
R["Russian Arctic desert"] = region("arctic_polar_desert", tu, high=[[300, "fellfield"]])
R["Wrangel Island Arctic desert"] = region("arctic_typical_tundra", tu, high=[[300, "fellfield"]])

# ---- new: Chukotka and the Bering coast
R["Chukchi Peninsula tundra"] = region("chukotka_tundra", tu, high=[[400, "arctic_alpine_tundra"], [900, "fellfield"]])
R["Russian Bering tundra"] = region("bering_shrub_tundra", tu, open=None, dense=[0.15, "larch_taiga_river"], high=[[500, "arctic_alpine_tundra"], [1000, "fellfield"]])

# ---- new: Kamchatka and the northern Kurils
ka = {"creek": "larch_taiga_river", "swamp": "tundra_bog", "mangrove": "arctic_salt_marsh", "coast": "okhotsk_coast", "sand": "okhotsk_coast",
      "salt": "arctic_salt_marsh", "ice": "ice_cap", "rock": "kamchatka_volcano", "farm": "northern_hay_farm"}
R["Kamchatka taiga"] = region("kamchatka_valley_forest", ka, swamp="larch_bog", open=[0.3, "kamchatka_tall_herb_meadow"],
    high=[[600, "kamchatka_stone_birch"], [900, "kamchatka_elfin_wood"], [1400, "arctic_alpine_tundra"], [2200, "kamchatka_volcano"]])
R["Kamchatka-Kurile meadows and sparse forests"] = region("kamchatka_stone_birch", ka, open=[0.25, "kamchatka_tall_herb_meadow"],
    high=[[600, "kamchatka_elfin_wood"], [1000, "arctic_alpine_tundra"], [1700, "kamchatka_volcano"]])
R["Kamchatka tundra"] = region("bering_shrub_tundra", ka, dense=[0.25, "kamchatka_stone_birch"],
    high=[[500, "kamchatka_elfin_wood"], [900, "arctic_alpine_tundra"], [1500, "fellfield"]])

# ---- new: Sakhalin north of 48 N
R["Sakhalin Island taiga"] = region("sakhalin_dark_taiga", {"creek": "hokkaido_river", "swamp": "larch_bog", "mangrove": "arctic_salt_marsh",
    "coast": "okhotsk_coast", "sand": "okhotsk_coast", "salt": "arctic_salt_marsh", "farm": "northern_hay_farm"},
    open=[0.3, "larch_bog"], high=[[600, "ermans_birch_belt"], [1000, "alpine_creeping_pine"]])

for name in R:
    R[name] = {k: v for k, v in R[name].items() if v is not None}
    FROM.setdefault(name, "new")

# every ecoregion of the map, and nothing else but the halves of the splits
halves = {h for r in R.values() if "split" in r for h in list(r["split"].values())[1:]}
assert set(MAPPED) == set(R) - halves, (set(MAPPED) - set(R), set(R) - halves - set(MAPPED))

# the stands: the other packs' that the entries name (the Middle East's first, then East Asia's, Europe's, Japan's and
# North America's), then the new ones
def named_in(r):
    out = set()
    for ground, value in r.items():
        if ground == "split":
            continue
        if isinstance(value, str):
            out.add(value)
        elif ground in ("open", "dense"):
            out.add(value[1])
        elif ground == "high":
            out.update(step[1] for step in value)
    return out
used = set().union(*(named_in(r) for r in R.values()))
def source(stand):
    return next(p for p in ORDER if stand in PACKS[p]["stands"])
S = {}
STAND_FROM = {}
for stand in sorted(used - set(NEW), key=lambda s: (ORDER.index(source(s)), s)):
    S[stand] = copy.deepcopy(PACKS[source(stand)]["stands"][stand])
    STAND_FROM[stand] = source(stand)
    if stand in ABOUT:
        S[stand]["about"] = ABOUT[stand]
# Jim's rule, every farm stand with some wild grass or herbs in its ground layer as well as its crops: two farm stands
# brought from the other packs have only hay and pasture there, and are given a little of their country's wild grass
WILD = {"xinjiang_oasis_farm": {"dry_grass": 0.4}, "manchurian_farm": {"green_tussock": 0.4}}
for stand, more in WILD.items():
    assert stand in S and not set(more) & set(S[stand]["ground"][1]), stand
    S[stand]["ground"][1].update(more)
for name, stand in NEW.items():
    assert name in used, name
    S[name] = stand
    STAND_FROM[name] = "new"
missing = [name for name in ABOUT if name not in S]
assert not missing, missing

USED = {kind for s in S.values() for layer in ("tree", "shrub", "ground", "thing") for kind in s[layer][1]}
# where a kind grows: outside its box a stand's next kind takes its place (flora.gd). The other packs' limits are kept
# where they still cut something in this box (57.9-179.9 E, 48-78 N), East Asia's first; a few are left out and three
# are new
def cuts(box):
    for i in range(61):
        for j in range(31):
            lon, lat = 57.9 + i * 122.0 / 60, 78.0 - j * 30.0 / 30
            inside = all((side == "north_of" and lat > v) or (side == "south_of" and lat < v) or (side == "east_of" and lon > v) or
                         (side == "west_of" and lon < v) for side, v in box.items() if side != "or_south_of")
            if not inside and "or_south_of" in box:
                inside = lat < box["or_south_of"]
            if not inside:
                return True
    return False
LEFT_OUT = ("lupine",     # Europe's (Nootka lupine only in Iceland's and Scotland's north): here it is native on the Commander and
                          # Aleutian islands (52-55 N) and garden lupins line the taiga's verges
            "haystack")   # Europe's (the Balkans' and the Carpathians' stacks only): Siberia stacks its hay the same way
LIMITS = {}
for pack in ("ea", "me", "eu", "jp", "na"):
    for kind, box in PACKS[pack]["limits"].items():
        if kind in USED and kind not in LIMITS and kind not in LEFT_OUT and cuts(box):
            LIMITS[kind] = box
LIMITS["dwarf_siberian_pine"] = {"east_of": 100.0}   # Pinus pumila: from the Baikal country and the Lena eastward, not on the
# Putorana, the Anabar or the West Siberian plain (East Asia's and Japan's limit, north of 35.42 N, cuts nothing here)
LIMITS["sasa"] = {"south_of": 51.5}     # Kuril bamboo: Sakhalin's south and middle, not its north
LIMITS["yezo_spruce"] = {"east_of": 125.0}   # Ayan spruce: the Far East, the Okhotsk coast, Kamchatka and Sakhalin
for kind in LIMITS:
    assert kind in USED, kind

ABOUT_TEXT = open(os.path.join(HERE, 'about.txt')).read().strip()
data = {"format": 1, "about": ABOUT_TEXT}
data["layers"] = copy.deepcopy(EA["layers"])
tell = dict(EA["telling"])
tell["about"] = EA["telling"]["about"].replace(
    "(the glaciers of the eastern Himalaya, the Nyainqêntanglha, the Hengduan and Gongga, the Kunlun, the Qilian, the Bogda and the Altai)",
    "(Novaya Zemlya's ice cap, the Byrranga's and the Polar Urals' glaciers, the Altai's round Belukha, the Kodar's, the Suntar-Khayata's and the Chersky's, the Koryak's and Kamchatka's volcano glaciers)").replace(
    "(a sedge bog on the Tibetan plateau is still a bog)", "(a bog on the Putorana's tops or in a Sayan valley is still a bog)")
assert tell["about"].count("Novaya Zemlya") == 1 and "Putorana" in tell["about"]
data["telling"] = tell
floors = dict(EA["floors"])
floors["about"] = EA["floors"]["about"].split(" The colours are ")[0] + " The colours are Muse's reviewed ground sample where there is one (Siberian permafrost mud, #877D6C from the Kolyma road's verge in Yakutia, under the far north's hay farms), the other packs' own for the stands brought from them, and the new stands' forest floors, the lichen's grey-white, the tukulans' pale sand, Kamchatka's black cinders and the tundra's moss picked to sit beside them."
data["floors"] = floors
scarce = {"about": EA["scarce"]["about"]}
for pack in ("ea", "me", "eu"):
    scarce.update({kind: share for kind, share in PACKS[pack]["scarce"].items() if kind != "about" and kind in USED})
data["scarce"] = scarce   # only the kinds this pack has
data["patchiness"] = EA["patchiness"]
data["limits"] = LIMITS
data["creeks"] = EA["creeks"]
data["stands"] = S
data["ecoregions"] = R

# write in North America's layout
def j(x): return json.dumps(x, ensure_ascii=False)
lines = ["{", '\t"format": 1,', f'\t"about": {j(ABOUT_TEXT)},']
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
print("written", len(S), "stands (", len(NEW), "new )", len(R), "regions", len(LIMITS), "limits")
print("from:", {p: sum(1 for v in STAND_FROM.values() if v == p) for p in ("new",) + ORDER})
print("kinds:", " ".join(sorted(USED)))
