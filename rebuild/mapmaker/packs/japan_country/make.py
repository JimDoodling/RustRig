"""Writes Japan's what-grows-where table (game/data/maps/japan/country.json): run python3 make.py, then
check_country.py on the pack folder. Written by a helper and corrected by a critic, 2026-12-09."""
import json
import os
HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, '..', '..', '..', 'game', 'data', 'maps')
OUT = os.path.join(GAME, 'japan', 'country.json')
NA = json.load(open(os.path.join(GAME, 'north_america', 'country.json')))
S = {}
def st(name, creeks, about, tree, shrub, ground, thing, floor, stones=None):
    d = {"creeks": creeks, "about": about, "tree": tree, "shrub": shrub, "ground": ground, "thing": thing}
    if stones: d["stones"] = stones
    d["floor"] = floor
    assert name not in S, name
    S[name] = d
E = [0, {}]
GREY = "8e8a82"

# ---------------- Japan: the warm south-west and the Pacific lowlands ----------------
st("laurel_forest", "wet", "Warm evergreen laurel forest (shoyojurin) as it still stands round shrines, on steep gorge sides and in the reserves of the south-west (Aya, Kasuga-yama, the Kii and Tosa coasts): a dark, even dome of glossy chinquapin (sudajii, kojii), the evergreen oaks (the kashi) and tabunoki, a camphor here and there, momi fir and tsuga on the ridges, a patch of planted sugi and hinoki at the edges, camellia, aucuba and sakaki in the shade beneath (shown by the rhododendron's pictures), and in the far south the maruhachi tree fern; ferns over a deep, dry leaf litter and mossy boulders.",
   [650, {"evergreen_oak": 6, "camphor_tree": 0.6, "momi_fir": 0.4, "western_hemlock": 0.15, "sugi": 0.7, "hinoki": 0.3}],
   [1300, {"rhododendron": 3, "tree_fern": 0.6, "sasa": 0.3, "azalea": 0.5}],
   [8000, {"sword_fern": 6, "bracken": 0.8, "green_tussock": 0.5}],
   [60, {"log_wet": 4, "granite_mossy": 3, "sandstone_rock": 0.8}], ["leaves", 1.0, "4a3a28"])
st("satoyama_warm", "some", "Satoyama of the warm lowlands: the farm woods on the low hills behind the villages, once cut every twenty years for firewood and charcoal and now grown up: konara and kunugi coppice rising in several stems from old stools, evergreen oaks coming back, red pines on the dry ridges (many standing dead from pine wilt), a few sugi and hinoki planted in the hollows, groves of moso bamboo spreading from the village edge, a wild cherry here and there; azalea, dwarf bamboo and kudzu at the margins, susuki and bracken in the gaps.",
   [450, {"konara_oak": 4, "evergreen_oak": 2, "japanese_red_pine": 1.5, "dead_tree": 0.3, "sugi": 1.5, "hinoki": 0.8, "bamboo": 1.2, "camphor_tree": 0.5, "mountain_cherry": 0.5, "zelkova": 0.3}],
   [1800, {"azalea": 3, "sasa": 3, "kudzu": 1.5, "rhododendron": 0.8}],
   [12000, {"susuki": 3, "bracken": 2.5, "sword_fern": 2, "green_tussock": 1}],
   [30, {"log_wet": 2, "granite_boulder": 1.5}], ["leaves", 0.8, "7a5230"])
st("warm_forest_mosaic", "wet", "The planted forest of the warm hills, the commonest forest of Shikoku, Kyushu and southern Honshu: compartment after compartment of dark sugi in the hollows and on the lower slopes and hinoki on the drier ridges, close-set, even-aged and uniform, with thinned logs left lying, and between them patches of the laurel forest that was there before (evergreen oaks, camphor, momi fir) and of konara coppice, and bamboo creeping in from below.",
   [900, {"sugi": 4.6, "hinoki": 3.2, "evergreen_oak": 2.4, "konara_oak": 1.0, "momi_fir": 0.4, "camphor_tree": 0.3, "japanese_red_pine": 0.6, "bamboo": 0.4}],
   [1200, {"sasa": 2, "rhododendron": 1.5, "azalea": 1, "kudzu": 0.4}],
   [7000, {"sword_fern": 5, "bracken": 1.5, "green_tussock": 0.5}],
   [70, {"log_conifer": 5, "log_wet": 1, "granite_mossy": 1.5, "sandstone_rock": 0.8}], ["needles", 0.9, "6a4a30"])
st("momi_tsuga_forest", "wet", "The intermediate-temperate forest of the south-western mountains, between the laurel forest and the beech (about 800 to 1200 m): momi fir and tsuga with natural hinoki on the rocky ridges and planted sugi in the valleys, the last evergreen oaks below and the first beech and mizunara above, dwarf bamboo, shakunage and azalea beneath.",
   [600, {"momi_fir": 3.5, "western_hemlock": 3, "hinoki": 1.5, "sugi": 1.5, "evergreen_oak": 1, "japanese_beech": 0.8, "mongolian_oak": 0.6, "japanese_maple": 0.5, "conifer_snag": 0.2}],
   [1500, {"sasa": 3, "rhododendron": 1.5, "azalea": 1.2}],
   [7000, {"sword_fern": 4, "blueberry_heath": 1, "bracken": 0.8}],
   [80, {"log_conifer": 4, "granite_mossy": 3, "talus": 0.8}], ["needles", 0.9, "5a4630"])
st("village_fringe", "some", "Open ground in the lowlands of Honshu, Shikoku and Kyushu: the edges of towns and villages, abandoned paddies and fields gone to susuki, embankments and roadsides smothered in kudzu, groves of bamboo, a planted cherry by the school, a zelkova by the shrine, and now and then the shrine's red gate or a stone lantern or a roadside jizo.",
   [90, {"bamboo": 2.5, "konara_oak": 1.5, "japanese_red_pine": 0.8, "sugi": 1, "camphor_tree": 0.6, "zelkova": 0.8, "mountain_cherry": 1, "evergreen_oak": 0.5, "japanese_alder": 0.5, "dead_tree": 0.1}, 0.03],
   [600, {"kudzu": 4, "azalea": 1.5, "sasa": 1.5}, 0.1],
   [24000, {"susuki": 5, "green_tussock": 2, "bracken": 1, "pasture": 1, "reeds": 0.5}, 0.4],
   [1.2, {"granite_boulder": 1, "stone_lantern": 0.07, "torii": 0.035}], ["grass", 0.7, "7f9048"])
st("pacific_paddy_farm", "some", "Farmland of the Pacific side and the south-west: rice paddies wall to wall on the plains and terraced up the valleys, barley and wheat after the rice in Kyushu and the Kanto, a little corn and vegetables, tea gardens on the terraces and tablelands of Shizuoka, Uji, Sayama and Kagoshima; homestead groves of bamboo, sugi, zelkova and camphor round the farmhouses, alders on the levees, rice drying racks in autumn, a shrine gate or a stone lantern at the edge of a field.",
   [25, {"bamboo": 2, "sugi": 1.2, "camphor_tree": 0.6, "zelkova": 1, "konara_oak": 0.5, "evergreen_oak": 0.5, "japanese_alder": 0.6, "japanese_red_pine": 0.3}, 0.03],
   [40, {"kudzu": 1, "azalea": 0.5}, 0.05],
   [45000, {"tea_rows": 0.3, "rice_paddy": 7, "wheat": 1, "corn": 0.3, "hay_meadow": 0.4, "susuki": 0.3}, 0.8],
   [0.7, {"hasa_rack": 0.12, "granite_boulder": 0.45, "stone_lantern": 0.05, "torii": 0.025}], ["crop", 1.0, "8a7a50"])
st("lowland_river", "wet", "A river of the Japanese and southern Korean lowlands on its wide gravel bed between levees: willow thickets on the bars, alder and zelkova along the banks, flood-break groves of bamboo, cherries planted on the embankments, kudzu over everything, and reed beds and susuki on the flood plain.",
   [250, {"river_willow": 4, "japanese_alder": 2, "zelkova": 0.8, "bamboo": 1.2, "konara_oak": 0.3, "mountain_cherry": 0.3}, 0.4],
   [800, {"kudzu": 2.5, "sasa": 1}, 0.2],
   [16000, {"reeds": 4, "susuki": 3, "green_tussock": 1.5, "cattail": 0.5}, 0.5],
   [12, {"log_river": 2, "granite_boulder": 2, "driftwood": 0.3}], ["grit", 0.8, "6a6660"], [0.5, GREY])
st("reed_marsh", "wet", "A lowland marsh of Japan or Korea: tall yoshi reed beds with sedge, cattail and ogi grass, alder (hannoki) and willow standing in the wet.",
   [60, {"japanese_alder": 4, "river_willow": 3}, 0.1], E,
   [26000, {"reeds": 6, "green_tussock": 3, "cattail": 1.5, "susuki": 0.8}, 0.6],
   [2, {"log_river": 1}], ["mud", 0.7, "3a2f28"])
st("tidal_reed_flat", "wet", "Tidal marsh on the mud flats of the Ariake Sea, the Inland Sea and Korea's west and south coasts: reed beds and sedge over grey mud, glasswort and sea aster on the open flats, driftwood on the tide line; a little mangrove (mehirugi) in the far south of Kyushu.",
   [15, {"mangrove": 1}, 0.0], E,
   [24000, {"reeds": 6, "green_tussock": 3, "cattail": 0.8}, 0.6],
   [3, {"driftwood": 1, "log_river": 0.5}], ["mud", 0.9, "3a3028"])
st("pine_coast", "some", "The shores of Honshu, Shikoku and Kyushu: belts of black pine planted on the dunes against wind and sand (many thinned by pine wilt), wind-shorn evergreen oak and tabunoki on the headlands, tobera and masaki scrub (shown by the rhododendron's pictures) with kudzu on the slopes and sotetsu on the rocks of the far south, sedge and susuki on the sand, paddies on the coastal flats behind, sandstone ledges and dark volcanic rock on the shore, driftwood, and a fishing village's shrine gate.",
   [260, {"japanese_black_pine": 7, "mongolian_oak": 0.3, "camphor_tree": 0.3, "evergreen_oak": 1, "japanese_red_pine": 0.4, "dead_tree": 0.3}, 0.1],
   [900, {"cycad": 0.3, "rhododendron": 1.5, "kudzu": 1, "sasa": 0.6, "azalea": 0.4}, 0.15],
   [14000, {"green_tussock": 3, "susuki": 2, "rice_paddy": 1, "sword_fern": 0.5, "pasture": 0.3}, 0.4],
   [12, {"driftwood": 3, "granite_boulder": 1, "basalt_rock": 1, "sandstone_rock": 1, "sandstone_ledge": 0.8, "stone_lantern": 0.04, "torii": 0.03}], ["sand", 0.8, "6a5a44"])
st("volcanic_waste", "dry", "The raw ground of Japan's live volcanoes (Sakurajima, Unzen, Kirishima, Aso, the Izu islands, Usu and Tarumae): fields of blocky lava and ash, scattered black pine and the pioneer alder (ohba-yashabushi) on the older flows, Kirishima azalea, susuki and itadori in the cinders, wind-blown larch on the northern ones.",
   [60, {"japanese_black_pine": 4, "japanese_larch": 1, "japanese_alder": 1, "evergreen_oak": 0.4}, 0.02],
   [300, {"azalea": 1, "kudzu": 0.5, "rhododendron": 0.3}, 0.1],
   [3500, {"susuki": 4, "green_tussock": 1, "bracken": 0.5}, 0.2],
   [260, {"lava_aa": 6, "basalt_heap": 2, "basalt_rock": 2, "talus": 1}], ["clinker", 0.9, "2e2a28"], [0.6, "3a3634"])

# ---------------- Japan: the cool mountains and the snow country ----------------
st("cool_forest_mosaic", "wet", "Forest of the lower mountain slopes, Pacific side: planted sugi and hinoki in the valleys and on the slopes (larch in the central highlands), and between the plantations the natural cool-temperate forest of konara and mizunara, beech, maples and momi fir, with dwarf bamboo, azalea and shakunage beneath.",
   [800, {"sugi": 3.5, "hinoki": 2.5, "japanese_larch": 1.2, "konara_oak": 1.5, "mongolian_oak": 1.2, "japanese_beech": 1, "japanese_maple": 0.6, "momi_fir": 0.4, "japanese_red_pine": 0.5, "mountain_cherry": 0.3, "zelkova": 0.2}],
   [2200, {"sasa": 4, "azalea": 1.2, "rhododendron": 0.6}],
   [8000, {"sword_fern": 3, "bracken": 2, "susuki": 0.6, "green_tussock": 0.5}],
   [70, {"log_conifer": 4, "granite_mossy": 2, "talus": 0.8, "granite_boulder": 0.8}], ["needles", 0.9, "6a4a30"])
st("cool_forest_mosaic_north", "wet", "Forest of the lower mountain slopes of Pacific Tohoku (the Kitakami and Abukuma uplands, the eastern foot of the Ou range): planted sugi in the valleys, larch plantations on the uplands and the Nanbu red pine on the dry ridges, and between them konara and mizunara coppice, chestnut, beech higher up, maples and a little momi fir in the south; hinoki is rarely planted this far north. Dwarf bamboo, azalea and ferns beneath.",
   [800, {"sugi": 4, "japanese_larch": 1.8, "japanese_red_pine": 1.2, "konara_oak": 1.8, "mongolian_oak": 1.5, "japanese_beech": 1, "japanese_maple": 0.6, "paper_birch": 0.3, "hinoki": 0.2, "momi_fir": 0.3, "mountain_cherry": 0.3, "zelkova": 0.2}],
   [2200, {"sasa": 4, "azalea": 1.2, "rhododendron": 0.4}],
   [8000, {"sword_fern": 3, "bracken": 2, "susuki": 0.6, "green_tussock": 0.5}],
   [70, {"log_conifer": 4, "granite_mossy": 2, "talus": 0.8, "granite_boulder": 0.8}], ["leaves", 0.9, "6a4a30"])
st("snow_forest_mosaic", "wet", "Forest of the snow country (the Sea of Japan side, where two to four metres of snow lie all winter): great plantations of Akita and Tateyama sugi, konara and mizunara coppice, beech, hiba and asunaro (shown by the hinoki's pictures) and maples, the stems of the broadleaves bowed at the foot by creeping snow, a dense mat of dwarf bamboo beneath.",
   [800, {"sugi": 5, "konara_oak": 1.5, "mongolian_oak": 1.5, "japanese_beech": 1.5, "hinoki": 0.6, "japanese_maple": 0.5, "japanese_red_pine": 0.4, "mountain_cherry": 0.3, "japanese_alder": 0.3}],
   [3500, {"sasa": 5, "azalea": 0.8, "rhododendron": 0.5}, 0.15],
   [7000, {"sword_fern": 3, "bracken": 1.5, "susuki": 0.5}],
   [60, {"log_conifer": 3, "log_wet": 1.5, "granite_mossy": 2}], ["leaves", 0.9, "6a4a30"])
st("snow_country_satoyama", "some", "The farm woods of the Sea of Japan lowlands (Hokuriku, Niigata, the San'in, the Shonai and Akita plains): konara coppice and sugi plantations on the hills behind the villages, red pine on the dry ridges, tabunoki and evergreen oak near the coast in the south, alder in the wet hollows, bamboo by the farmhouses, dwarf bamboo, azalea and kudzu at the edges.",
   [450, {"konara_oak": 3.5, "sugi": 3, "japanese_red_pine": 1, "evergreen_oak": 0.8, "bamboo": 0.8, "japanese_alder": 0.6, "zelkova": 0.4, "mountain_cherry": 0.4, "dead_tree": 0.2}],
   [2000, {"sasa": 3, "azalea": 1.5, "kudzu": 1.2, "rhododendron": 0.6}],
   [12000, {"susuki": 3, "bracken": 2.5, "sword_fern": 2, "green_tussock": 1}],
   [25, {"granite_boulder": 1.5, "log_wet": 1.5}], ["leaves", 0.8, "7a5230"])
st("snow_country_paddy", "some", "Rice country of the snow belt and the north (Niigata, Toyama, the Shonai, Akita and the Tohoku basins): paddies almost to the exclusion of all else, a few hay and buckwheat fields, rows of alder (hasa-gi) along the levees, sugi windbreak groves (igune) round the farmhouses, drying racks hung with sheaves after the harvest, a shrine gate and a stone lantern at the edge of the village.",
   [25, {"japanese_alder": 3, "sugi": 2.5, "zelkova": 0.6, "konara_oak": 0.5, "bamboo": 0.4, "river_willow": 0.4, "hinoki": 0.3}, 0.03],
   [30, {"kudzu": 1, "sasa": 0.5}, 0.05],
   [45000, {"rice_paddy": 9, "hay_meadow": 0.4, "wheat": 0.3, "corn": 0.2, "susuki": 0.2}, 0.8],
   [0.8, {"hasa_rack": 0.35, "granite_boulder": 0.35, "stone_lantern": 0.05, "torii": 0.03}], ["crop", 1.0, "8a7a50"])
st("highland_farm", "some", "Farms of the mountain basins and highlands of central and northern Honshu (Nagano, Yamanashi, the Yatsugatake and Kitakami uplands): terraced paddies on the valley floors, buckwheat and vegetable fields, hay and dairy pasture on the plateaus, larch windbreaks and birch along the lanes, drying racks in autumn, a roadside jizo and a shrine gate.",
   [30, {"japanese_larch": 2, "paper_birch": 0.8, "sugi": 1, "konara_oak": 1, "japanese_red_pine": 0.6, "zelkova": 0.4, "japanese_alder": 0.4}, 0.03],
   [40, {"sasa": 1, "azalea": 0.3}, 0.05],
   [40000, {"rice_paddy": 4, "hay_meadow": 2, "wheat": 1, "corn": 1, "pasture": 1.2}, 0.8],
   [1.5, {"granite_boulder": 1, "hasa_rack": 0.4, "stone_lantern": 0.05, "torii": 0.03}], ["crop", 1.0, "7a6a48"])
st("larch_highland", "wet", "The volcanic highlands of central Honshu below the subalpine forest (the foot of Asama, Yatsugatake, Fuji and the Kiso and Ina valleys): larch planted everywhere in straight-ruled stands, golden in autumn, with mizunara, white birch and red pine (the matsutake pine) in the natural woods, beech on the moister slopes, hinoki and tsuga (on the lava of Aokigahara, and the natural hinoki of the Kiso valleys), a little konara and sugi lower down, renge azalea and dwarf bamboo beneath, susuki on the old grazing commons.",
   [700, {"japanese_larch": 5, "mongolian_oak": 2, "paper_birch": 1.5, "japanese_red_pine": 1, "konara_oak": 1, "japanese_beech": 0.6, "hinoki": 0.8, "western_hemlock": 0.3, "sugi": 0.5, "japanese_maple": 0.5}],
   [2500, {"sasa": 3, "azalea": 1.5, "rhododendron": 0.3}],
   [10000, {"susuki": 2, "bracken": 2, "sword_fern": 1.5, "green_tussock": 1}],
   [50, {"log_conifer": 3, "basalt_rock": 1.5, "granite_boulder": 1, "lava_aa": 0.3}], ["leaves", 0.8, "8a6a3a"])
st("pacific_beech_forest", "wet", "Beech forest of the Pacific side, where the winters are dry and the snow light: tall straight buna with inubuna, mizunara and maples, tsuga and momi fir on the ridges, a wild cherry, and a waist-high understory of suzutake dwarf bamboo.",
   [450, {"japanese_beech": 5, "mongolian_oak": 2, "japanese_maple": 1.2, "western_hemlock": 1, "momi_fir": 0.5, "hinoki": 0.4, "mountain_cherry": 0.3, "conifer_snag": 0.2}],
   [4000, {"sasa": 6, "rhododendron": 0.6, "azalea": 0.8}, 0.3],
   [6000, {"sword_fern": 2.5, "blueberry_heath": 0.6, "bracken": 0.5}],
   [70, {"log_wet": 3, "granite_mossy": 3, "talus": 0.6}], ["leaves", 1.0, "8a5a34"])
st("snow_beech_forest", "wet", "Beech forest of the snowy Sea of Japan side (Shirakami, the Hakusan and Tateyama foothills, the Ou mountains): almost pure buna, the trunks smooth and pale grey, bowed at the foot by creeping snow, over a dense wall of chishima-zasa and chimaki-zasa; a little mizunara, maples, Ohyama cherry and natural sugi on the ridges.",
   [480, {"japanese_beech": 8, "mongolian_oak": 1.5, "japanese_maple": 0.8, "sugi": 0.3, "mountain_cherry": 0.3}],
   [5500, {"sasa": 8, "rhododendron": 0.4, "azalea": 0.3}, 0.35],
   [5000, {"sword_fern": 2, "blueberry_heath": 0.5}],
   [60, {"log_wet": 3, "granite_mossy": 2, "talus": 0.5}], ["leaves", 1.0, "8a5a34"])
st("subalpine_fir_forest", "wet", "Subalpine conifer forest of Honshu and Shikoku (about 1500 to 2500 m in the centre, lower to the north): shirabiso and oshirabiso firs (in Tohoku the Aomori fir) with tohi spruce and kometsuga, Ermans birch in the gaps, grey waves of standing dead firs where the wind opens the canopy and young ones come up beneath, shakunage, dwarf bamboo, bilberry and deep moss.",
   [950, {"veitch_fir": 5, "yezo_spruce": 1.8, "western_hemlock": 1.2, "ermans_birch": 1.6, "conifer_snag": 0.8, "japanese_larch": 0.3}],
   [1800, {"rhododendron": 2.5, "sasa": 2.5, "azalea": 0.4}],
   [9000, {"blueberry_heath": 4, "sword_fern": 2, "green_tussock": 0.5, "alpine_meadow": 0.3}],
   [120, {"log_conifer": 5, "granite_mossy": 3, "talus": 1.5, "snow_patch": 0.2}], ["moss", 0.9, "3f5a2c"], [0.08, GREY])
st("alpine_creeping_pine", "some", "The alpine zone above the tree line (about 2500 m in the Japan Alps, 1500 m on Daisetsuzan, lower on the snowy northern peaks): head-high mats of creeping pine (haimatsu) over the ridges, a last crooked Ermans birch or dwarfed fir, Hakusan shakunage, and between them flower meadows of Nikko kisuge, Hakusan ichige and chinguruma, crowberry and bilberry heath, scree, cirque moraines and snow patches lying into August. Fuji has none of this: too young and too loose for creeping pine or the heath, its cinders above the larch carry only scattered clumps of ontade and other pioneer herbs (shown by the sedge's pictures).",
   [30, {"ermans_birch": 2, "veitch_fir": 0.8, "yezo_spruce": 0.6}, 0.0],
   [1600, {"dwarf_siberian_pine": 7, "green_tussock": 0.4, "rhododendron": 1}, 0.4],
   [16000, {"tundra_heath": 3, "green_tussock": 1.5, "alpine_meadow": 3, "blueberry_heath": 2, "cottongrass_tussock": 0.3}, 0.4],
   [170, {"talus": 5, "granite_boulder": 1.5, "moraine_rubble": 1.5, "glacial_erratic": 0.8, "snow_patch": 2.2}], ["moss", 0.6, "6e7446"], [0.35, GREY])
st("alpine_fellfield", "some", "The summits of the high Alps and the Daisetsuzan: frost-shattered granite and andesite, scree and gravel with cushions of komakusa, iwaume and diapensia, a last mat of creeping pine in the lee, and snow patches that last the summer; on Fuji's summit cone bare red and black scoria with a few clumps of pioneer herbs and no creeping pine.",
   E, [300, {"dwarf_siberian_pine": 2, "green_tussock": 0.5, "rhododendron": 0.3}, 0.1],
   [3000, {"tundra_heath": 3, "green_tussock": 1, "alpine_meadow": 2}, 0.3],
   [220, {"talus": 6, "moraine_rubble": 2, "granite_boulder": 1.5, "glacial_erratic": 1, "snow_patch": 3, "lava_aa": 0.5}], ["rock", 0.9, "3a3632"], [0.75, GREY])
st("snow_pseudo_alpine", "wet", "The treeless upper slopes of the snowiest northern peaks (Gassan, Chokai, Iide): so much snow lies so late that the subalpine conifers are missing, and above the beech come crooked Ermans birch and dwarf beech, a sea of chishima-zasa, shakunage and creeping pine, and snowbed meadows of Nikko kisuge, cotton sedge and bilberry round snow patches that never quite melt.",
   [120, {"ermans_birch": 4, "japanese_beech": 1, "veitch_fir": 0.5}, 0.0],
   [4400, {"sasa": 5, "rhododendron": 1, "dwarf_siberian_pine": 1, "azalea": 0.4}, 0.35],
   [18000, {"alpine_meadow": 3.5, "blueberry_heath": 2, "green_tussock": 2, "cottongrass_tussock": 0.6, "tundra_heath": 1}, 0.5],
   [90, {"snow_patch": 3, "talus": 2, "basalt_rock": 1.5, "moraine_rubble": 0.5}], ["grass", 0.6, "7f9048"])
st("high_crags", "some", "Bare rocky ground high in the mountains: the granite walls and scree of the Alps and the Hidaka, and the cinder slopes, lava and crater rims of Fuji, Ontake, Asama, Tokachi-dake and Paektu, with a few crooked larch and Ermans birch at the tree line (as on Fuji), shakunage and cliff azaleas in the lee of the rocks, alpine flowers, sedge and susuki in the cinders (on Fuji only the pioneer herbs), snow in the gullies; the creeping pine keeps to the vegetated ground about them, not the bare rock.",
   [25, {"ermans_birch": 2, "japanese_larch": 1.5, "yezo_spruce": 0.5}, 0.0],
   [250, {"rhododendron": 1, "azalea": 0.6, "green_tussock": 0.8}, 0.1],
   [2500, {"tundra_heath": 2, "green_tussock": 1, "alpine_meadow": 2, "susuki": 0.5}, 0.2],
   [260, {"talus": 6, "lava_aa": 3, "basalt_heap": 1.5, "granite_boulder": 1.5, "moraine_rubble": 1.5, "glacial_erratic": 0.5, "snow_patch": 1.2}], ["rock", 0.8, "3a3632"], [0.7, "5a524c"])
st("mountain_crags", "some", "Steep rocky ground below the alpine zone: cliffs, scree and limestone (the Shikoku and Chichibu karsts, Akiyoshidai), with red pine, natural hinoki and tsuga clinging to the ledges, cliff azaleas and shakunage, susuki and ferns in the cracks.",
   [200, {"japanese_red_pine": 3, "hinoki": 1, "western_hemlock": 1, "konara_oak": 0.6, "japanese_maple": 0.4}, 0.05],
   [1000, {"azalea": 3, "rhododendron": 1.5, "sasa": 1.5}, 0.2],
   [5000, {"susuki": 2, "sword_fern": 1.5, "green_tussock": 1}, 0.3],
   [240, {"talus": 5, "granite_boulder": 2.5, "granite_tor": 1, "basalt_rock": 1.5, "sandstone_ledge": 0.6, "limestone_karren": 0.4, "limestone_pavement": 0.2}], ["rock", 0.8, "3a3632"], [0.5, GREY])
st("mountain_stream", "wet", "A mountain stream of Japan (keiryu): a boulder-choked bed of clear water under maples, tochinoki, sawagurumi and katsura (shown by the maple's and zelkova's pictures), alder and willow on the bars, beech and planted sugi up the sides, satsuki azalea on the wet rocks, dwarf bamboo and ferns on the banks, mossy boulders and jammed logs.",
   [380, {"japanese_maple": 2.5, "japanese_alder": 1.5, "zelkova": 1, "japanese_beech": 0.8, "sugi": 1.2, "mountain_cherry": 0.4, "river_willow": 0.6, "western_hemlock": 0.3}, 0.5],
   [2500, {"sasa": 3, "azalea": 1, "rhododendron": 0.6}, 0.3],
   [9000, {"sword_fern": 4, "green_tussock": 1, "susuki": 0.6, "reeds": 0.5}, 0.4],
   [110, {"granite_mossy": 4, "granite_boulder": 3, "log_wet": 2, "log_river": 1.5}], ["grit", 0.7, "5a5a52"], [0.6, GREY])
st("mountain_moor", "wet", "A mountain moor (Oze, Kirigamine, the Hakkoda and Hachimantai): a level sphagnum mire with pools, sheets of cotton sedge and sedge, Nikko kisuge and mizubasho, bog bilberry and dwarf heath shrubs, ringed by spruce, larch and white birch.",
   [40, {"paper_birch": 1.5, "japanese_larch": 1, "yezo_spruce": 1, "japanese_alder": 0.8}, 0.05],
   [300, {"sasa": 1, "rhododendron": 0.5, "azalea": 0.6}, 0.1],
   [24000, {"green_tussock": 4, "cottongrass_tussock": 2.5, "alpine_meadow": 2, "blueberry_heath": 1.5, "reeds": 0.6}, 0.6],
   [3, {"log_conifer": 1}], ["moss", 0.9, "6a6a34"])

# ---------------- Hokkaido ----------------
st("hokkaido_lowland_forest", "wet", "The lowland forest of Hokkaido: mizunara and kashiwa oak, white birch where it has been cut or burnt, itaya maple and alder, todomatsu fir natural and planted and larch in ruled plantations (this region lies wholly east of the Kuromatsunai lowland, the beech's northern limit, so no beech and no sugi: those belong to the Oshima peninsula, which the map gives to the Honshu and Nihonkai regions), and everywhere beneath a solid mat of kuma-zasa and chishima-zasa.",
   [550, {"mongolian_oak": 3.5, "sakhalin_fir": 1.8, "paper_birch": 2, "japanese_larch": 1.5, "conifer_snag": 0.2, "japanese_maple": 1, "japanese_alder": 0.8, "konara_oak": 0.4}],
   [4800, {"sasa": 8, "azalea": 0.2}, 0.3],
   [6000, {"sword_fern": 2.5, "bracken": 1, "green_tussock": 1}],
   [70, {"log_conifer": 2, "log_wet": 2, "granite_mossy": 1}], ["leaves", 0.9, "7a5230"])
st("hokkaido_conifer_mixed", "wet", "The pan-mixed forest of Hokkaido's hills and mountains: todomatsu fir and Yezo spruce with mizunara, maples and birch, larch and fir planted on the cut-over, fallen trunks rotting on the forest floor with young spruce growing in lines along them, and a sea of chishima-zasa head high beneath.",
   [700, {"sakhalin_fir": 4, "yezo_spruce": 2.5, "mongolian_oak": 1.5, "japanese_maple": 1, "ermans_birch": 0.8, "paper_birch": 0.6, "japanese_larch": 0.8, "conifer_snag": 0.4}],
   [5000, {"sasa": 8, "rhododendron": 0.2}, 0.3],
   [6000, {"sword_fern": 2.5, "blueberry_heath": 1, "green_tussock": 0.5}],
   [100, {"log_conifer": 5, "granite_mossy": 2, "basalt_rock": 0.6}], ["moss", 0.8, "4a5c30"])
st("hokkaido_subalpine", "wet", "The upper conifer forest of Hokkaido's mountains: Yezo and Sakhalin spruce with todomatsu fir and Ermans birch, dark and mossy, the conifers thinning upward into birch, with chishima-zasa, bilberry and shakunage beneath.",
   [650, {"yezo_spruce": 4, "sakhalin_fir": 3, "ermans_birch": 2.5, "conifer_snag": 0.6}],
   [4800, {"sasa": 7, "rhododendron": 0.6}, 0.3],
   [8000, {"blueberry_heath": 3, "sword_fern": 1.5, "green_tussock": 0.6}],
   [110, {"log_conifer": 5, "granite_mossy": 2, "basalt_rock": 1, "talus": 0.8}], ["moss", 0.9, "3f5a2c"])
st("ermans_birch_belt", "wet", "The forest's upper edge in Hokkaido: crooked Ermans birch, white and peeling pink, bent downhill by the snow, a last dwarfed spruce and fir, chishima-zasa between, and creeping pine coming in from above.",
   [300, {"ermans_birch": 6, "yezo_spruce": 1, "sakhalin_fir": 0.8}, 0.1],
   [3800, {"sasa": 5, "dwarf_siberian_pine": 2, "rhododendron": 1}, 0.3],
   [10000, {"blueberry_heath": 2.5, "green_tussock": 1.5, "alpine_meadow": 1}, 0.3],
   [100, {"talus": 2, "basalt_rock": 1.5, "log_conifer": 1, "snow_patch": 0.6}], ["moss", 0.7, "4a5c30"])
st("hokkaido_mire", "wet", "A Hokkaido mire (Kushiro, Sarobetsu, Kiritappu): reed and sedge fen to the horizon with alder (hannoki) standing in the wet, sphagnum hummocks with cotton sedge, bog bilberry and Ezo kisuge, a few Sakhalin spruce and larch on the drier ground.",
   [120, {"japanese_alder": 5, "river_willow": 1, "yezo_spruce": 0.5, "japanese_larch": 0.3}, 0.05],
   [150, {"sasa": 1}, 0.05],
   [26000, {"reeds": 4, "green_tussock": 4, "cottongrass_tussock": 1.2, "blueberry_heath": 1, "cattail": 0.5, "alpine_meadow": 0.3}, 0.6],
   [3, {"log_wet": 1}], ["moss", 0.8, "6a6a34"])
st("hokkaido_river", "wet", "A Hokkaido river on its gravel bars: willow thickets and alder (kehannoki), spruce and todomatsu on the terraces, maples, white birch, giant butterbur and dwarf bamboo on the banks, log jams and cobbles.",
   [300, {"river_willow": 4, "japanese_alder": 2.5, "yezo_spruce": 0.8, "sakhalin_fir": 0.6, "japanese_maple": 0.6, "paper_birch": 0.6}, 0.5],
   [2500, {"sasa": 4}, 0.3],
   [12000, {"reeds": 2.5, "green_tussock": 2.5, "sword_fern": 2, "cattail": 0.3}, 0.5],
   [40, {"log_river": 3, "log_conifer": 1.5, "driftwood": 0.4, "granite_boulder": 1}], ["grit", 0.7, "6a6660"], [0.5, GREY])
st("hokkaido_open", "some", "Open ground in Hokkaido: old fields and clearings gone to grass, dwarf bamboo and white birch, willow and alder in the hollows, larch windbreaks, the edges of towns.",
   [70, {"paper_birch": 3, "mongolian_oak": 1.5, "river_willow": 1, "japanese_larch": 1, "japanese_alder": 0.8}, 0.03],
   [1500, {"sasa": 6}, 0.2],
   [24000, {"green_tussock": 3, "hay_meadow": 2.5, "pasture": 1.5, "susuki": 1, "bracken": 1}, 0.4],
   [1.5, {"granite_boulder": 1, "log_conifer": 0.5, "torii": 0.03, "stone_lantern": 0.02}], ["grass", 0.8, "7f9048"])
st("hokkaido_mixed_farm", "some", "Farmland of west and central Hokkaido (the Ishikari plain, Sorachi, Kamikawa, Furano): big rectangular paddies and wheat fields, hay and pasture, silage corn, with long larch and kashiwa windbreaks and white birch along the roads.",
   [25, {"japanese_larch": 3, "paper_birch": 1.5, "mongolian_oak": 1, "sakhalin_fir": 0.6, "river_willow": 0.5, "japanese_alder": 0.5}, 0.03],
   [30, {"sasa": 1}, 0.05],
   [45000, {"rice_paddy": 4, "wheat": 2, "hay_meadow": 1.5, "pasture": 1, "corn": 1}, 0.8],
   [0.5, {"granite_boulder": 1, "torii": 0.03}], ["crop", 1.0, "7a6a48"])
st("hokkaido_dairy_farm", "some", "Farmland of eastern Hokkaido: the great fields of Tokachi (wheat, sugar beet, potatoes and beans, shown by the wheat's pictures) and the dairy country of Konsen, Nemuro and Kushiro, all hay meadow and pasture with silage corn, cut into squares by long windbreaks of larch and kashiwa oak.",
   [25, {"japanese_larch": 4, "mongolian_oak": 1.5, "paper_birch": 1, "sakhalin_fir": 0.5, "japanese_alder": 0.4}, 0.03],
   [30, {"sasa": 1}, 0.05],
   [45000, {"pasture": 4, "hay_meadow": 4, "wheat": 2, "corn": 1.5}, 0.8],
   [0.4, {"granite_boulder": 1, "torii": 0.02}], ["grass", 1.0, "6f9440"])
st("northern_coast", "some", "The shores of Hokkaido and northern Tohoku: wind-cropped kashiwa oak woods, birch and a few todomatsu behind the beach, rugosa rose and dwarf bamboo, lyme grass, sedge and hay meadow on the terraces, piles of driftwood, dark volcanic headlands.",
   [80, {"mongolian_oak": 4, "paper_birch": 1, "sakhalin_fir": 0.8, "japanese_alder": 0.5}, 0.05],
   [300, {"sasa": 3}, 0.1],
   [14000, {"green_tussock": 4, "hay_meadow": 1.5, "susuki": 0.6, "pasture": 0.5, "reeds": 0.4}, 0.4],
   [20, {"driftwood": 4, "basalt_rock": 1.5, "granite_boulder": 1}], ["sand", 0.7, "5a5048"])

# ---------------- The Nansei islands (Ryukyu, Amami, Tokara, Yakushima) ----------------
st("ryukyu_evergreen_forest", "wet", "Subtropical evergreen forest of the Ryukyu and Amami hills (Yanbaru, Amami-Oshima, Iriomote): a billowing canopy of itajii (Okinawa chinquapin) with evergreen oaks, Ryukyu pine on the ridges and where it was cut, camphor and a banyan; under it hego tree ferns thick in the wet gullies, evergreen shrubs and ferns.",
   [700, {"evergreen_oak": 6, "ryukyu_pine": 1.5, "camphor_tree": 0.4, "banyan": 0.3}],
   [1500, {"tree_fern": 2, "rhododendron": 1.5, "pandanus": 0.4, "azalea": 0.4}],
   [9000, {"sword_fern": 6, "green_tussock": 0.6}],
   [50, {"log_wet": 4, "sandstone_rock": 1.5, "limestone_karren": 0.4}], ["jungle", 0.9, "5a4228"])
st("ryukyu_open", "some", "Open ground and villages of the southern islands: fukugi trees in dark rows round the houses and along the lanes, banyans by the sacred groves (utaki), Ryukyu pines, pandanus and sotetsu, and grassland of susuki and cogon on the old fields and hills.",
   [120, {"ryukyu_pine": 2, "evergreen_oak": 0.6, "fukugi": 2, "banyan": 1.5, "pandanus": 0.6, "japanese_black_pine": 0.4}, 0.03],
   [500, {"cycad": 1, "pandanus": 1, "kudzu": 0.5, "azalea": 0.3}, 0.1],
   [22000, {"susuki": 4, "green_tussock": 2.5, "pasture": 1, "bracken": 0.5}, 0.4],
   [3, {"limestone_karren": 1}], ["grass", 0.7, "8a9048"])
st("ryukyu_cane_farm", "some", "Farmland of the southern islands: sugar cane taller than a man on the red and grey soils, cattle pasture, a few paddies and fields, fukugi windbreaks round the farmsteads, banyans and Ryukyu pines along the lanes, sotetsu on the field banks.",
   [30, {"fukugi": 3, "banyan": 1, "ryukyu_pine": 0.8, "pandanus": 0.5}, 0.03],
   [40, {"cycad": 0.5, "pandanus": 0.5}, 0.05],
   [40000, {"sugar_cane": 6, "pasture": 1.2, "rice_paddy": 0.5, "hay_meadow": 0.5}, 0.8],
   [1, {"limestone_karren": 1}], ["crop", 1.0, "8a5a3a"])
st("ryukyu_coast", "some", "The shores of the southern islands: pandanus thickets on the coral sand and raised reef, casuarina windbreaks (shown by the black pine's pictures; north of Tokara, where pandanus stops, the real black pine), terihaboku, momotamana and hasunohagiri (shown by the evergreen oak's) with fukugi and banyan behind, sotetsu on the limestone, sedge and susuki, cane fields running down to the shore, jagged coral limestone and driftwood.",
   [200, {"pandanus": 3, "japanese_black_pine": 1.5, "fukugi": 1, "banyan": 0.6, "evergreen_oak": 1, "ryukyu_pine": 0.5}, 0.1],
   [700, {"pandanus": 2, "cycad": 1.5}, 0.15],
   [14000, {"green_tussock": 3, "susuki": 1.5, "sugar_cane": 0.8, "sword_fern": 0.5}, 0.4],
   [20, {"limestone_karren": 3, "limestone_pavement": 1.5, "driftwood": 2, "basalt_rock": 0.5}], ["sand", 0.9, "b8ae94"])
st("ryukyu_mangrove", "wet", "Mangrove at the river mouths of the southern islands (Iriomote's Nakama and Urauchi, Amami's Sumiyo, Okinawa's Gesashi): ohirugi, mehirugi and yaeyama-hirugi on stilt roots over the tidal mud, pandanus at the landward edge, reeds where the water freshens.",
   [500, {"mangrove": 8, "pandanus": 0.6}, 0.2],
   [100, {"pandanus": 1}, 0.05],
   [5000, {"reeds": 2, "green_tussock": 1}, 0.2],
   [3, {"driftwood": 1, "log_wet": 0.5}], ["mud", 1.0, "3a2f28"])
st("ryukyu_stream", "wet", "A stream in the southern islands' forest: banyans and evergreen oaks arching over a rocky bed, hego tree ferns and pandanus crowding the banks, ferns and reeds, waterfalls over dark sandstone.",
   [400, {"banyan": 2, "evergreen_oak": 2, "pandanus": 1}, 0.5],
   [2000, {"tree_fern": 3, "pandanus": 1, "rhododendron": 0.5}, 0.3],
   [12000, {"sword_fern": 5, "reeds": 1.5, "green_tussock": 1}, 0.5],
   [50, {"log_wet": 2, "sandstone_rock": 2, "log_river": 1}], ["grit", 0.6, "5a5246"], [0.4, "7a7266"])
st("ryukyu_limestone", "some", "Raised coral limestone of the southern islands: a jagged grey karst of pinnacles and pavements with sotetsu thick in the cracks, pandanus, banyans rooting over the rock, a few Ryukyu pines and stunted evergreen oaks, sedge and susuki.",
   [150, {"banyan": 2.5, "ryukyu_pine": 1.5, "evergreen_oak": 1, "pandanus": 1}, 0.05],
   [800, {"cycad": 4, "pandanus": 2}, 0.2],
   [6000, {"green_tussock": 2, "susuki": 2, "sword_fern": 1}, 0.3],
   [200, {"limestone_karren": 5, "limestone_pavement": 3}], ["rock", 0.8, "b0a890"], [0.4, "c8c0aa"])
st("subtropical_marsh", "wet", "A freshwater marsh in the southern islands: reeds and cattail with sedge, pandanus and a banyan at the edge, mangroves where it meets the tide.",
   [40, {"pandanus": 2, "banyan": 1, "mangrove": 1}, 0.05], E,
   [26000, {"reeds": 6, "cattail": 1.5, "green_tussock": 2}, 0.6],
   [2, {"log_wet": 1}], ["mud", 0.8, "3a2f28"])
st("yakushima_cedar_forest", "wet", "The cloud forest of Yakushima's mountains (about 800 to 1600 m): huge ancient yakusugi, thousands of years old, with tsuga and momi fir and a few evergreen oaks and himeshara, everything under a thick fur of moss in the endless rain, shakunage and yakuzasa beneath, granite boulders and fallen giants furred green.",
   [500, {"sugi": 5, "western_hemlock": 2.5, "momi_fir": 1.2, "evergreen_oak": 1, "japanese_maple": 0.5, "conifer_snag": 0.4}],
   [2500, {"rhododendron": 2, "sasa": 2, "azalea": 0.5}],
   [9000, {"sword_fern": 5, "blueberry_heath": 0.4}],
   [180, {"granite_mossy": 6, "log_wet": 4, "granite_boulder": 1.5}], ["moss", 1.0, "2f4a24"])
st("yakushima_summit_bamboo", "some", "The summits of Yakushima above the trees (Miyanoura-dake, Kuromi-dake): a close sward of yakuzasa dwarf bamboo with Yakushima shakunage and azalea, a dwarfed sugi or tsuga in the lee, and great tors of pale granite.",
   [20, {"sugi": 1, "western_hemlock": 1}, 0.0],
   [5000, {"sasa": 7, "rhododendron": 2, "azalea": 0.8}, 0.4],
   [12000, {"green_tussock": 2, "blueberry_heath": 1, "alpine_meadow": 0.8}, 0.3],
   [150, {"granite_tor": 3, "granite_boulder": 3, "granite_mossy": 1}], ["grass", 0.6, "7f9048"], [0.2, "a8a49a"])

# ---------------- Ogasawara ----------------
st("ogasawara_scrub", "dry", "The dry evergreen scrub of the Bonin Islands (Chichijima, Hahajima): a low, dense, wind-trimmed thicket of shimaiseki, munin-hime-tsubaki and shima-tobera (shown by the evergreen oak's pictures), the Bonin pandanus (takonoki), invading casuarina (shown by the black pine's) and planted Ryukyu pine, Munin azalea and other small evergreen shrubs (the rhododendron's pictures), Bonin susuki on the open ridges, dark boninite rock.",
   [300, {"evergreen_oak": 3, "pandanus": 2, "japanese_black_pine": 1.5, "ryukyu_pine": 0.5, "banyan": 0.6}],
   [1500, {"rhododendron": 3, "pandanus": 1, "tree_fern": 0.3}],
   [8000, {"susuki": 2, "green_tussock": 2, "sword_fern": 1}],
   [80, {"basalt_rock": 4, "basalt_heap": 1, "talus": 0.5}], ["leaves", 0.6, "6a5a40"], [0.15, "4a4440"])
st("ogasawara_wet_forest", "wet", "The moist forest of the Bonin valleys and of Hahajima's heights: akagi (Bischofia, an invader that now dominates) and figs (shown by the banyan's pictures), munin-hime-tsubaki and other evergreens, Bonin tree ferns (marumi-heigoh) thick in the gullies, takonoki, ferns.",
   [550, {"evergreen_oak": 3, "banyan": 2.5, "pandanus": 1}],
   [1800, {"tree_fern": 3, "rhododendron": 1.5, "pandanus": 1}],
   [9000, {"sword_fern": 5, "green_tussock": 0.5}],
   [60, {"log_wet": 3, "basalt_rock": 2}], ["jungle", 0.9, "4a3a28"])
st("ogasawara_coast", "some", "The shores of the Bonin Islands: takonoki (Bonin pandanus) and casuarina (shown by the black pine's pictures) on the beaches, hamabo and evergreen scrub behind, white coral sand, dark volcanic rock and the limestone of Minamijima.",
   [150, {"pandanus": 4, "japanese_black_pine": 3, "banyan": 0.5}, 0.1],
   [500, {"pandanus": 2, "rhododendron": 0.8}, 0.15],
   [12000, {"green_tussock": 3, "susuki": 1.5, "sword_fern": 0.5}, 0.4],
   [30, {"basalt_rock": 3, "driftwood": 2, "limestone_karren": 0.6}], ["sand", 0.9, "c8bea4"])

# ---------------- Korea ----------------
st("korean_pine_oak", "some", "The hill forest of central and northern Korea: Korean red pine (sonamu) on every ridge and dry slope, oaks (mongolian, sawtooth and konara: shown by the mizunara's and konara's pictures) taking over the moister slopes, Japanese larch and alder planted in the reforestation of the 1970s, Korean azalea (jindallae) pink in spring beneath, sedge and susuki, granite showing through.",
   [600, {"japanese_red_pine": 5, "mongolian_oak": 2.5, "konara_oak": 2, "japanese_larch": 0.7, "zelkova": 0.3, "japanese_alder": 0.4, "dead_tree": 0.15}],
   [1500, {"azalea": 4, "sasa": 0.8}],
   [10000, {"green_tussock": 3, "bracken": 1.5, "susuki": 1.5, "sword_fern": 0.5}],
   [60, {"granite_boulder": 3, "granite_tor": 0.6, "log_wet": 1}], ["leaves", 0.8, "8a6a40"], [0.12, "a09888"])
st("korean_warm_forest", "some", "The hill forest of southern Korea and Jeju: red pine and, near the sea, black pine, with the evergreen oaks and camellia of the old warm forest in the valleys and on the islands, konara and sawtooth oak, sugi and hinoki planted (on Jeju above all), bamboo groves by the villages (Damyang), azalea and dwarf bamboo beneath.",
   [600, {"japanese_red_pine": 3, "japanese_black_pine": 1.2, "evergreen_oak": 1.5, "konara_oak": 1.5, "sugi": 0.8, "hinoki": 0.4, "bamboo": 0.6}],
   [1500, {"azalea": 2, "sasa": 1.5, "rhododendron": 0.8, "kudzu": 0.6}],
   [9000, {"green_tussock": 2.5, "susuki": 2, "sword_fern": 1.5, "bracken": 1}],
   [50, {"granite_boulder": 2.5, "basalt_rock": 1, "log_wet": 1}], ["needles", 0.8, "7a5a38"])
st("korean_mountain_hardwoods", "wet", "The upper slopes of Korea's mountains (Seoraksan, Odaesan, Jirisan, the middle of Hallasan): mongolian oak above all, with maples, birches (Betula costata and schmidtii, shown by the Ermans birch's pictures), a little red pine and Manchurian fir on the ridges, and Sasa borealis and azaleas beneath, among granite.",
   [550, {"mongolian_oak": 5, "japanese_maple": 1.2, "ermans_birch": 0.8, "japanese_red_pine": 1, "konara_oak": 0.5, "sakhalin_fir": 0.3, "zelkova": 0.3}],
   [2500, {"sasa": 3, "azalea": 2, "rhododendron": 0.5}],
   [8000, {"sword_fern": 2, "green_tussock": 2, "bracken": 1}],
   [90, {"granite_boulder": 3, "granite_mossy": 2, "granite_tor": 0.5, "log_wet": 2}], ["leaves", 0.9, "8a5a34"])
st("korean_fir_subalpine", "wet", "The tops of Korea's high mountains (Hallasan, Jirisan, Deogyusan; in the north Kwanmobong and the Rangrim range): Korean fir (gusang-namu, shown by the Sakhalin fir's pictures) with Ermans birch, spruce and wind-stunted mongolian oak, grey ranks of dead firs, dwarf bamboo, azalea and rhododendron, alpine grassland on the summits.",
   [450, {"sakhalin_fir": 4, "ermans_birch": 2, "yezo_spruce": 1, "mongolian_oak": 1, "conifer_snag": 0.8}],
   [2500, {"sasa": 3, "rhododendron": 1.5, "azalea": 1}],
   [10000, {"green_tussock": 2.5, "blueberry_heath": 1.5, "alpine_meadow": 1, "sword_fern": 1}],
   [120, {"granite_boulder": 2, "basalt_rock": 2, "talus": 1.5, "log_conifer": 2}], ["moss", 0.7, "4a5c30"])
st("korean_village_edge", "some", "Open ground in Korea: the edges of towns and villages, the guardian zelkova at the village gate, red pines on the grave mounds, willows by the streams, old fields gone to susuki and sedge, kudzu and azalea on the banks.",
   [90, {"zelkova": 1.5, "japanese_red_pine": 2, "konara_oak": 1, "river_willow": 1, "japanese_alder": 0.6, "bamboo": 0.3, "mountain_cherry": 0.4}, 0.03],
   [500, {"kudzu": 2, "azalea": 1.5}, 0.1],
   [24000, {"green_tussock": 3, "susuki": 3, "pasture": 1, "bracken": 0.5}, 0.4],
   [1.5, {"granite_boulder": 1}], ["grass", 0.7, "7f9048"])
st("korean_paddy_farm", "some", "Farmland of Korea: rice paddies on every valley floor and plain, barley and wheat after the rice in the south, corn, peppers and cabbages on the dry fields, tea on the terraces of Boseong and Hadong, a guardian zelkova and red pines by the village, willows along the ditches.",
   [25, {"zelkova": 2, "japanese_red_pine": 2, "river_willow": 1, "japanese_alder": 0.5, "konara_oak": 0.4, "bamboo": 0.3}, 0.03],
   [30, {"kudzu": 1}, 0.05],
   [45000, {"tea_rows": 0.08, "rice_paddy": 7, "wheat": 1, "corn": 0.6, "hay_meadow": 0.4, "pasture": 0.2}, 0.8],
   [0.8, {"granite_boulder": 1}], ["crop", 1.0, "8a7a50"])
st("korean_river", "wet", "A Korean river on its wide bed of pale granite sand: willow thickets and alder on the bars, a zelkova or a pine on the bank, reed beds and susuki on the flood plain, kudzu on the levees.",
   [220, {"river_willow": 4, "japanese_alder": 2, "zelkova": 0.6, "japanese_red_pine": 0.4}, 0.4],
   [600, {"kudzu": 1.5, "azalea": 0.4}, 0.2],
   [16000, {"reeds": 4, "susuki": 2.5, "green_tussock": 2}, 0.5],
   [15, {"granite_boulder": 3, "log_river": 1.5}], ["sand", 0.6, "7a6a54"], [0.55, "a09888"])
st("korean_coast", "some", "The shores of Korea: groves of black pine on the dunes and headlands, red pine behind, azalea and kudzu on the slopes, sedge and reeds on the sand and the edge of the flats, paddies on the reclaimed land, granite boulders and driftwood.",
   [200, {"japanese_black_pine": 6, "japanese_red_pine": 2, "mongolian_oak": 0.5}, 0.1],
   [500, {"azalea": 1, "kudzu": 1, "rhododendron": 0.3}, 0.15],
   [14000, {"green_tussock": 3, "susuki": 2, "reeds": 1, "rice_paddy": 1}, 0.4],
   [15, {"granite_boulder": 3, "driftwood": 1.5, "granite_tor": 0.3, "basalt_rock": 0.5}], ["sand", 0.7, "6a5a44"])
st("granite_pine_crags", "some", "Bare granite domes and ridges of Korea and Manchuria (Bukhansan, Seoraksan, the Diamond Mountains, the Changbai foothills): red pines rooted in the cracks, a few oaks, azaleas, sedge and susuki on the ledges, tors, boulders and grus.",
   [150, {"japanese_red_pine": 5, "mongolian_oak": 1, "konara_oak": 0.5}, 0.05],
   [800, {"azalea": 3, "rhododendron": 0.6}, 0.2],
   [4000, {"green_tussock": 2, "susuki": 1.5, "sword_fern": 0.5}, 0.3],
   [260, {"granite_boulder": 4, "granite_tor": 3, "talus": 2}], ["rock", 0.9, "8a8478"], [0.5, "a09888"])

# ---------------- Manchuria and the Russian Far East ----------------
st("manchurian_mixed_forest", "wet", "The Korean pine and broadleaf forest of Manchuria, Changbai and the Ussuri: Korean pine (shown, sparingly, by the red pine's pictures: it has no picture of its own, and the red pine's orange bark and flat crown are not its own, though the true red pine of the Changbai foothills is here too) with mongolian oak, maples, Manchurian ash, elm and linden (shown by the zelkova's), white and Daurian birch, Olga larch, Manchurian fir and spruce, hazel, Lespedeza and azaleas beneath (the azalea's pictures), ferns and sedge, mossy logs.",
   [650, {"japanese_red_pine": 1.4, "mongolian_oak": 3.5, "japanese_maple": 1.2, "paper_birch": 1.2, "zelkova": 0.8, "japanese_larch": 1, "sakhalin_fir": 0.8, "yezo_spruce": 0.5, "japanese_alder": 0.3, "conifer_snag": 0.2}],
   [900, {"azalea": 2, "rhododendron": 0.6}],
   [9000, {"sword_fern": 2.5, "green_tussock": 2.5, "bracken": 1, "alpine_meadow": 0.3}],
   [80, {"log_conifer": 2.5, "log_wet": 2, "granite_mossy": 1.5, "granite_boulder": 1}], ["leaves", 0.9, "7a5230"])
st("manchurian_spruce_fir", "wet", "Dark spruce-fir taiga of the Changbai and Sikhote-Alin uplands: Yezo (Ayan) spruce and white-barked fir (shown by the Sakhalin fir's pictures), Ermans birch and Olga larch, a few Korean pines lower down, a deep carpet of moss, bilberry and ferns, and fallen trunks everywhere.",
   [800, {"yezo_spruce": 4.5, "sakhalin_fir": 3, "ermans_birch": 1.5, "japanese_larch": 0.8, "japanese_red_pine": 0.4, "conifer_snag": 0.6}],
   [500, {"rhododendron": 1, "azalea": 0.5}],
   [10000, {"blueberry_heath": 3, "sword_fern": 2, "green_tussock": 1}],
   [120, {"log_conifer": 5, "granite_mossy": 2.5, "basalt_rock": 1}], ["moss", 0.9, "3f5a2c"])
st("changbai_birch_belt", "some", "The Ermans birch belt at the top of the forest on Changbai (Paektu) and the Sikhote-Alin: crooked birches and a last larch and spruce over tall grass and flowers, golden rhododendron in the open.",
   [280, {"ermans_birch": 6, "japanese_larch": 1, "yezo_spruce": 0.6}, 0.1],
   [600, {"rhododendron": 3, "dwarf_siberian_pine": 0.4}, 0.2],
   [16000, {"alpine_meadow": 3, "green_tussock": 2, "tundra_heath": 1, "blueberry_heath": 1}, 0.4],
   [80, {"basalt_rock": 2, "talus": 1.5, "log_conifer": 1, "snow_patch": 0.3}], ["grass", 0.6, "7f9048"])
st("changbai_tundra", "some", "Alpine tundra on the volcanic cone of Paektu (Changbai): golden rhododendron and mountain avens, sedge and alpine flowers on pumice and basalt scree, with snow in the gullies late into summer.",
   E, [600, {"rhododendron": 3, "dwarf_siberian_pine": 0.5}, 0.2],
   [16000, {"tundra_heath": 4, "alpine_meadow": 3, "green_tussock": 2, "cottongrass_tussock": 0.3}, 0.4],
   [200, {"lava_aa": 3, "basalt_heap": 2, "basalt_rock": 2, "talus": 3, "snow_patch": 1.5}], ["moss", 0.5, "6e7446"], [0.5, "6a625a"])
st("manchurian_forest_meadow", "some", "Forest meadow of the Manchurian plains and the Khanka lowland: open groves of mongolian oak and Daurian and white birch (shown by the white birch's pictures) in tall meadow of reedgrass, sedge and Miscanthus, bright with lilies, peonies and iris in summer, willow and alder along the wet hollows.",
   [100, {"mongolian_oak": 4, "paper_birch": 2.5, "japanese_alder": 0.8, "river_willow": 0.8, "zelkova": 0.5}, 0.03],
   [500, {"azalea": 1}, 0.1],
   [26000, {"green_tussock": 4, "hay_meadow": 3, "alpine_meadow": 0.8, "susuki": 0.6, "reeds": 0.5}, 0.5],
   [2, {"granite_boulder": 1}], ["grass", 0.8, "86904a"])
st("manchurian_meadow_steppe", "some", "Meadow steppe of the Manchurian plain: needlegrass, Leymus and sedge with forbs, grazed, with a lone elm (shown by the zelkova's pictures) and willows by the water.",
   [15, {"zelkova": 2, "mongolian_oak": 1, "river_willow": 1}, 0.0], E,
   [26000, {"green_tussock": 3, "hay_meadow": 3, "pasture": 2, "alpine_meadow": 0.5}, 0.5],
   [1, {"granite_boulder": 1}], ["grass", 0.8, "9a9a5a"])
st("manchurian_farm", "some", "Farmland of Manchuria and the Primorye: corn and soybeans (shown by the wheat's pictures) to the horizon, wheat, paddies where Korean settlers brought rice, hay, and long windbreaks of poplar and willow (the willow's pictures), with larch and birch.",
   [20, {"river_willow": 3, "japanese_larch": 1, "paper_birch": 1, "zelkova": 0.6, "mongolian_oak": 0.4}, 0.03], E,
   [45000, {"corn": 5, "wheat": 2.5, "rice_paddy": 1.5, "hay_meadow": 0.5, "pasture": 0.4}, 0.8],
   [0.3, {"granite_boulder": 1}], ["crop", 1.0, "6a5a40"])
st("manchurian_marsh", "wet", "A marsh of the Manchurian and Ussuri lowlands (Lake Khanka, the Sanjiang plain): reed and sedge to the horizon with cattail, tussock sedge and cotton grass, willow and alder thickets, a larch bog on the higher ground.",
   [40, {"japanese_alder": 2, "river_willow": 2, "japanese_larch": 1, "paper_birch": 1}, 0.05], E,
   [26000, {"reeds": 5, "green_tussock": 4, "cattail": 1.2, "cottongrass_tussock": 0.3}, 0.6],
   [2, {"log_wet": 1}], ["mud", 0.8, "3a2f28"])
st("manchurian_river", "wet", "A Manchurian river: willow and chosenia on the gravel bars, alder, elm and ash (shown by the zelkova's pictures) on the banks, white birch, reed and sedge meadows, log jams.",
   [260, {"river_willow": 4, "japanese_alder": 2, "zelkova": 1, "paper_birch": 1, "mongolian_oak": 0.4}, 0.4], [500, {"azalea": 0.5}, 0.1],
   [14000, {"reeds": 3, "green_tussock": 3, "cattail": 0.5}, 0.5],
   [25, {"log_river": 3, "granite_boulder": 1.5}], ["grit", 0.7, "6a6660"], [0.45, GREY])
st("manchurian_coast", "some", "The shores of the Primorye and north-eastern Korea: wind-cropped mongolian oak and birch on the headlands, a few pines, sedge and meadow on the terraces, driftwood and dark rock.",
   [80, {"mongolian_oak": 4, "paper_birch": 1, "japanese_red_pine": 0.5}, 0.05],
   [200, {"azalea": 1}, 0.1],
   [14000, {"green_tussock": 4, "hay_meadow": 1.5, "reeds": 0.5}, 0.4],
   [20, {"driftwood": 3, "granite_boulder": 1.5, "basalt_rock": 1}], ["sand", 0.6, "5a5048"])

# ---------------- the ecoregions ----------------
R = {}
def jp_low(plain, farm, extra):
    pass
R["Hokkaido deciduous forests"] = {"split": {"lon": 142.6, "west": "Hokkaido lowlands, the west", "east": "Hokkaido lowlands, the east"}}
hk_low = {"plain": "hokkaido_lowland_forest", "rock": "volcanic_waste", "creek": "hokkaido_river", "swamp": "hokkaido_mire", "coast": "northern_coast", "mangrove": "hokkaido_mire",
          "open": [0.3, "hokkaido_open"], "high": [[450, "hokkaido_conifer_mixed"], [800, "hokkaido_subalpine"], [1200, "ermans_birch_belt"], [1450, "alpine_creeping_pine"]]}
R["Hokkaido lowlands, the west"] = dict(hk_low, farm="hokkaido_mixed_farm")
R["Hokkaido lowlands, the east"] = dict(hk_low, farm="hokkaido_dairy_farm")
R["Hokkaido montane conifer forests"] = {"plain": "hokkaido_conifer_mixed", "rock": "high_crags", "creek": "hokkaido_river", "swamp": "hokkaido_mire", "coast": "northern_coast", "farm": "hokkaido_mixed_farm",
          "open": [0.3, "hokkaido_open"], "high": [[650, "hokkaido_subalpine"], [1150, "ermans_birch_belt"], [1450, "alpine_creeping_pine"], [1900, "alpine_fellfield"]]}
R["Honshu alpine conifer forests"] = {"split": {"lat": 38.0, "north": "Honshu alpine conifer forests, Tohoku", "south": "Honshu alpine conifer forests, central Honshu"}}
R["Honshu alpine conifer forests, central Honshu"] = {"plain": "larch_highland", "rock": "high_crags", "creek": "mountain_stream", "swamp": "mountain_moor", "coast": "pine_coast", "farm": "highland_farm",
          "open": [0.3, "village_fringe"], "high": [[1600, "subalpine_fir_forest"], [2500, "alpine_creeping_pine"], [2900, "alpine_fellfield"]]}
R["Honshu alpine conifer forests, Tohoku"] = {"plain": "snow_forest_mosaic", "rock": "high_crags", "creek": "mountain_stream", "swamp": "mountain_moor", "coast": "pine_coast", "farm": "snow_country_paddy",
          "open": [0.3, "village_fringe"], "high": [[500, "snow_beech_forest"], [1050, "subalpine_fir_forest"], [1550, "alpine_creeping_pine"], [1900, "alpine_fellfield"]]}
R["Nihonkai montane deciduous forests"] = {"split": {"lat": 37.0, "north": "Nihonkai montane deciduous forests, north", "south": "Nihonkai montane deciduous forests, south"}}
R["Nihonkai montane deciduous forests, south"] = {"plain": "snow_forest_mosaic", "rock": "high_crags", "creek": "mountain_stream", "swamp": "mountain_moor", "coast": "pine_coast", "farm": "snow_country_paddy",
          "open": [0.3, "village_fringe"], "high": [[700, "snow_beech_forest"], [1650, "subalpine_fir_forest"], [2450, "alpine_creeping_pine"], [2850, "alpine_fellfield"]]}
R["Nihonkai montane deciduous forests, north"] = {"plain": "snow_forest_mosaic", "rock": "high_crags", "creek": "mountain_stream", "swamp": "mountain_moor", "coast": "pine_coast", "farm": "snow_country_paddy",
          "open": [0.3, "village_fringe"], "high": [[450, "snow_beech_forest"], [1250, "snow_pseudo_alpine"], [1750, "alpine_creeping_pine"]]}
R["Nihonkai evergreen forests"] = {"plain": "snow_country_satoyama", "rock": "mountain_crags", "creek": "lowland_river", "swamp": "reed_marsh", "coast": "pine_coast", "mangrove": "tidal_reed_flat", "farm": "snow_country_paddy",
          "open": [0.3, "village_fringe"], "high": [[200, "snow_forest_mosaic"], [650, "snow_beech_forest"], [1600, "subalpine_fir_forest"]]}
R["Taiheiyo evergreen forests"] = {"split": {"lat": 35.3, "north": "Taiheiyo evergreen forests, Kanto and the Tohoku coast", "south": "Taiheiyo evergreen forests, the south-west"}}
R["Taiheiyo evergreen forests, the south-west"] = {"plain": "satoyama_warm", "rock": "volcanic_waste", "creek": "lowland_river", "swamp": "reed_marsh", "coast": "pine_coast", "mangrove": "tidal_reed_flat", "farm": "pacific_paddy_farm",
          "open": [0.3, "village_fringe"], "dense": [0.97, "laurel_forest"], "high": [[150, "warm_forest_mosaic"], [850, "momi_tsuga_forest"], [1250, "pacific_beech_forest"], [1750, "subalpine_fir_forest"]]}
R["Taiheiyo evergreen forests, Kanto and the Tohoku coast"] = {"plain": "satoyama_warm", "rock": "volcanic_waste", "creek": "lowland_river", "swamp": "reed_marsh", "coast": "pine_coast", "mangrove": "tidal_reed_flat", "farm": "pacific_paddy_farm",
          "open": [0.3, "village_fringe"], "high": [[150, "warm_forest_mosaic"], [600, "cool_forest_mosaic"], [1000, "pacific_beech_forest"], [1600, "subalpine_fir_forest"]]}
R["Taiheiyo montane deciduous forests"] = {"split": {"lat": 37.5, "north": "Taiheiyo montane deciduous forests, north", "south": "Taiheiyo montane deciduous forests, south and centre"}}
R["Taiheiyo montane deciduous forests, south and centre"] = {"plain": "cool_forest_mosaic", "rock": "mountain_crags", "creek": "mountain_stream", "swamp": "mountain_moor", "coast": "pine_coast", "farm": "highland_farm",
          "open": [0.3, "village_fringe"], "high": [[1000, "pacific_beech_forest"], [1700, "subalpine_fir_forest"], [2550, "alpine_creeping_pine"], [2950, "alpine_fellfield"]]}
R["Taiheiyo montane deciduous forests, north"] = {"plain": "cool_forest_mosaic_north", "rock": "mountain_crags", "creek": "mountain_stream", "swamp": "mountain_moor", "coast": "pine_coast", "farm": "highland_farm",
          "open": [0.3, "village_fringe"], "high": [[700, "pacific_beech_forest"], [1300, "subalpine_fir_forest"], [1650, "alpine_creeping_pine"]]}
R["Nansei Islands subtropical evergreen forests"] = {"plain": "ryukyu_evergreen_forest", "rock": "ryukyu_limestone", "creek": "ryukyu_stream", "swamp": "subtropical_marsh", "coast": "ryukyu_coast", "mangrove": "ryukyu_mangrove", "farm": "ryukyu_cane_farm",
          "open": [0.4, "ryukyu_open"], "high": [[800, "yakushima_cedar_forest"], [1600, "yakushima_summit_bamboo"]]}
R["Ogasawara subtropical moist forests"] = {"plain": "ogasawara_scrub", "creek": "ogasawara_wet_forest", "swamp": "subtropical_marsh", "coast": "ogasawara_coast", "dense": [0.75, "ogasawara_wet_forest"]}
kor = {"rock": "granite_pine_crags", "creek": "korean_river", "swamp": "reed_marsh", "coast": "korean_coast", "mangrove": "tidal_reed_flat", "farm": "korean_paddy_farm", "open": [0.3, "korean_village_edge"]}
R["Central Korean deciduous forests"] = dict(plain="korean_pine_oak", **kor, high=[[700, "korean_mountain_hardwoods"], [1500, "korean_fir_subalpine"]])
R["Southern Korea evergreen forests"] = dict(plain="korean_warm_forest", **kor, high=[[600, "korean_mountain_hardwoods"], [1400, "korean_fir_subalpine"]])
R["Manchurian mixed forests"] = {"split": {"lat": 40.0, "north": "Manchurian mixed forests, Manchuria", "south": "Manchurian mixed forests, northern Korea"}}
R["Manchurian mixed forests, northern Korea"] = dict(plain="korean_pine_oak", **kor, high=[[800, "korean_mountain_hardwoods"], [1400, "manchurian_spruce_fir"]])
man = {"creek": "manchurian_river", "swamp": "manchurian_marsh", "farm": "manchurian_farm"}
R["Manchurian mixed forests, Manchuria"] = dict(plain="manchurian_mixed_forest", rock="granite_pine_crags", coast="manchurian_coast", **man, open=[0.3, "manchurian_forest_meadow"], high=[[1000, "manchurian_spruce_fir"], [1700, "changbai_birch_belt"]])
R["Changbai Mountains mixed forests"] = dict(plain="manchurian_mixed_forest", rock="high_crags", **man, open=[0.3, "manchurian_forest_meadow"], high=[[1100, "manchurian_spruce_fir"], [1750, "changbai_birch_belt"], [2050, "changbai_tundra"]])
R["Northeast China Plain deciduous forests"] = dict(plain="manchurian_forest_meadow", rock="granite_pine_crags", **man, open=[0.15, "manchurian_meadow_steppe"], dense=[0.55, "manchurian_mixed_forest"])
R["Mongolian-Manchurian grassland"] = dict(plain="manchurian_meadow_steppe", **man)
R["Okhotsk-Manchurian taiga"] = dict(plain="manchurian_spruce_fir", creek="manchurian_river", swamp="manchurian_marsh", high=[[1500, "changbai_birch_belt"]])
R["Suiphun-Khanka meadows and forest meadows"] = dict(plain="manchurian_forest_meadow", rock="granite_pine_crags", **man, dense=[0.55, "manchurian_mixed_forest"])
R["Ussuri broadleaf and mixed forests"] = dict(plain="manchurian_mixed_forest", rock="granite_pine_crags", coast="manchurian_coast", **man, open=[0.3, "manchurian_forest_meadow"], high=[[750, "manchurian_spruce_fir"], [1400, "changbai_birch_belt"]])

LIMITS = {
    "sugi": {"south_of": 42.6},
    "hinoki": {"south_of": 41.6},
    "japanese_beech": {"north_of": 31.3, "south_of": 42.8, "east_of": 129.6},
    "konara_oak": {"south_of": 43.5},
    "camphor_tree": {"south_of": 36.4},
    "evergreen_oak": {"south_of": 38.8},
    "momi_fir": {"north_of": 30.2, "south_of": 40.0},
    "western_hemlock": {"north_of": 30.2, "south_of": 41.3},
    "veitch_fir": {"north_of": 33.6, "south_of": 41.3, "east_of": 132.5},
    "dwarf_siberian_pine": {"north_of": 35.42},
    "tundra_heath": {"north_of": 35.42},
    "paper_birch": {"north_of": 35.0},
    "japanese_larch": {"north_of": 34.5},
    "japanese_black_pine": {"south_of": 42.2},
    "bamboo": {"south_of": 41.0},
    "kudzu": {"south_of": 43.0},
    "ryukyu_pine": {"south_of": 29.6},
    "banyan": {"south_of": 30.6},
    "fukugi": {"south_of": 28.6},
    "pandanus": {"south_of": 30.0},
    "cycad": {"south_of": 31.8},
    "sugar_cane": {"south_of": 31.0},
    "mangrove": {"south_of": 31.5},
    "tree_fern": {"south_of": 33.6},
    "tea_rows": {"north_of": 31.2, "south_of": 35.9, "east_of": 126.95, "west_of": 139.6},
}

ABOUT = open(os.path.join(HERE, 'about.txt')).read().strip()
data = {"format": 1, "about": ABOUT}
data["layers"] = NA["layers"]
tell = dict(NA["telling"])
tell["about"] = NA["telling"]["about"].replace("ice: the surface is ice, or at least this share of the ground is under snow and ice the year round.", "ice: the surface is ice, or at least this share of the ground is under snow and ice the year round (nowhere here: no region names it).") + " high_not: kinds of ground that the high steps under high_not_under_m do not change: bare rock keeps its own stand (crags, cinders, scree) at any height short of the summits' stone, and a mire is a mire at any height (the mountain moors of Oze and the Hakkoda)."
tell["high_not"] = ["rock", "swamp"]
tell["high_not_under_m"] = 2850
data["telling"] = tell
data["floors"] = {"about": "A stand's `floor` is the fine detail painted into its ground near the eye (backdrop.gdshader): [kind, how strongly 0 to 1, the colour of its things]. Kinds: sand (wind ripples and a few dark bits), clay (cracked into plates), salt (a crust in wide polygons with pale rims), litter (leaves, bark and sticks), grit (small stones), grass (short tufts), crop (stubble in drill rows), mud (standing water and peg roots), rock (jointed sheets), snow (wind-packed snow in low ridges, with blue shadows), moss (a soft mat of moss and lichen in cushions), lava (smooth lava: billows with a silver sheen, ropes and dark cracks), clinker (rubble lava: sharp blocks and cinders of the colour, close packed), needles (conifer forest: a rusty mat of fallen needles, twigs, a few cones), leaves (broadleaf forest: fallen leaves of many colours, brown, tan, rust and yellow, with sticks), jungle (tropical forest: big fallen leaves, brown and dark with a few fresh ones, and sticks). A forest floor (litter, needles, leaves, jungle) also gives far ground its leaves' colour. Jim, 2026-12-10: \"need dropped leaves as ground texture, like you did with the pebbles. use the right version of this everywhere in the world it applies\".  Jim, 2026-12-06: 'paint more fine texture detail into the terrain, region appropriate and critic checked'."}
data["scarce"] = {"about": NA["scarce"]["about"], "sandstone_ledge": 0.05}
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
