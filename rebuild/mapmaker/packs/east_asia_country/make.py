"""Writes East Asia's what-grows-where table (game/data/maps/east_asia/country.json): run python3 make.py, then
check_country.py on the pack folder. Written by a helper on the Middle East's and South Asia's pattern, 2026-12-11.
Much of this box is also in another pack's: the Altai, the Sayan, the Junggar, the Lop basin and the eastern Tian Shan
are in the Middle East's; Tibet, the Himalaya, the Hengduan, Bengal, Assam and Myanmar in South Asia's; Korea, the
Changbai, the Ussuri, Manchuria's forests and Japan's west in Japan's. Those entries and stands are the other packs' own,
read from their country.json, with their descriptions trimmed to this box where they named places outside it, a few
swapped for this box's own (Sistan's reedbeds and the Caspian's for the desert lakes' reedbeds, the Rann's salt for the
salt flats), and Manchuria's Korean pine drawn with its own pictures. China's loess, plains, basins and southern hills,
Mongolia's steppe and the Gobi, Dauria, the Da Hinggan, the Khangai, the Ordos, the Bohai's salt meadows, Hainan,
Taiwan, Yunnan and northern Indochina are new. The reasoning is in about.txt and in each stand's about."""
import copy
import json
import os
HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, '..', '..', '..', 'game', 'data', 'maps')
OUT = os.path.join(GAME, 'east_asia', 'country.json')
ME = json.load(open(os.path.join(GAME, 'middle_east', 'country.json')))
SA = json.load(open(os.path.join(GAME, 'south_asia', 'country.json')))
JP = json.load(open(os.path.join(GAME, 'japan', 'country.json')))
MAPPED = [name for name in json.load(open(os.path.join(GAME, 'east_asia', 'map.json')))["country"]["ecoregions"] if name != "none"]
NEW = {}
def st(name, creeks, about, tree, shrub, ground, thing, floor, stones=None):
    d = {"creeks": creeks, "about": about, "tree": tree, "shrub": shrub, "ground": ground, "thing": thing}
    if stones: d["stones"] = stones
    d["floor"] = floor
    assert name not in NEW and name not in ME["stands"] and name not in SA["stands"] and name not in JP["stands"], name
    NEW[name] = d
E = [0, {}]
# ground colours: Muse's reviewed samples where there is one (2026-12-10-asia-ground-beaches-and-names-v2.md)
GOBI = "c1a27c"        # Gobi gravel, Dornogovi
LOESS = "ba9a75"       # sunlit loess, Hunyuan (Shanxi)
TIBET = "8d854e"       # the Tibetan plateau's alpine steppe
RED_CLAY = "d07858"    # South-east Asia's red earth (Ratanakiri): the nearest reviewed sample to Yunnan's and Laos' red earth
# not reviewed samples, picked to sit beside them
KARST = "a5a29d"
SCREE = "6c6e72"
GRANITE = "6e6962"
PURPLE_SOIL = "7a4a44"  # the Sichuan Basin's purple-red earth
SOUTH_RED = "8a5a44"    # the red earth of the southern hills, as farmed

# ---------------- Siberia's edge, Dauria and the Amur's ranges ----------------
st("dahurian_larch_forest", "some", "The light larch forest of the box's northern edge (the Da Hinggan from Hulunbuir to Mohe, the Dzhagdy and the Tukuringra, Transbaikalia round Chita, the Shilka's and the Argun's valleys, the Zeya's and the Bureya's upper basins, and west of Baikal the Angara's and the upper Lena's pine and larch taiga): Dahurian and Siberian larch (the Siberian larch's pictures) standing open and light, pale green in summer and gold in September, Asian white birch (the paper birch's pictures) thick in the burns, Scots pine on the sandy and rocky ridges, Mongolian oak and black birch on the warm lower slopes in the east, Dahurian rhododendron (the azalea) pink in May, lingonberry, bilberry and moss beneath, fire scars everywhere.",
   [520, {"siberian_larch": 6, "paper_birch": 2, "scots_pine": 0.8, "mongolian_oak": 0.4, "aspen": 0.3, "conifer_snag": 0.4}],
   [500, {"azalea": 1, "dwarf_birch": 0.6, "alder_thicket": 0.5, "creeping_willow": 0.3}, 0.1],
   [12000, {"lingonberry": 2, "bilberry": 1.5, "green_tussock": 2, "fireweed": 0.4, "moss_carpet": 0.5}],
   [70, {"log_boreal": 3, "log_conifer": 1, "granite_mossy": 0.6, "ant_mound": 0.3}], ["needles", 0.8, "5a4632"])
st("goltsy_dwarf_pine", "some", "The bald mountains (goltsy) of Transbaikalia and the Amur's ranges above the larch (about 1000-1700 m: the Khamar-Daban's and the Khentii's tops, the Yablonovy, the Dzhagdy, the Tukuringra, the Bureya and the Badzhal, the Da Hinggan's highest knobs): head-high thickets of dwarf Siberian pine sprawling over the boulder fields, a last stunted larch and stone birch, dwarf birch and willow, lichen-grey stone rivers, reindeer lichen and crowberry, snow beds into July.",
   [60, {"siberian_larch": 3, "ermans_birch": 1, "conifer_snag": 0.4}, 0.02], [1500, {"dwarf_siberian_pine": 6, "dwarf_birch": 2, "arctic_willow": 0.6, "alder_thicket": 0.4}, 0.3],
   [14000, {"reindeer_lichen": 3, "crowberry": 1.5, "lingonberry": 1.5, "tundra_heath": 1.5, "green_tussock": 1}, 0.3],
   [200, {"talus": 4, "granite_boulder": 2, "glacial_erratic": 1, "snow_patch": 0.6}], ["moss", 0.8, "6a6a44"], [0.5, SCREE])

# ---------------- Mongolia, Inner Mongolia and the Gobi ----------------
st("mongolian_meadow_steppe", "some", "The meadow steppe and the forest steppe's grassland of northern Mongolia, Dauria and the Khingan's feet (the Selenge's and the Orkhon's valleys, the Tuul round Hustai, the Khentii's and the Khangai's foothills, the Onon's and the Kherlen's upper valleys, the Aga and Borzya steppes, Hulunbuir's eastern half, the Khingan's western and eastern feet): a thick, knee-high sward of Baikal needle grass, Leymus, Filifolium, fescue and Koeleria, bright with asters, pinks, edelweiss and scabious in July, wormwood on the grazed knolls, Siberian apricot (the almond) and Caragana bushes on the stony rises, birch and larch in the shaded folds, gers and their herds, an ovoo on every pass.",
   [2, {"silver_birch": 1, "siberian_larch": 1}, 0.0], [120, {"caragana": 1.5, "almond": 0.6, "dog_rose": 0.4, "wormwood": 1}, 0.03],
   [36000, {"feather_grass": 3, "steppe_fescue": 3, "meadow_flowers": 1.5, "green_tussock": 1.5, "wormwood": 0.6, "hay_meadow": 0.6}, 0.6],
   [8, {"granite_boulder": 1, "ant_mound": 0.4, "yurt": 0.2, "ovoo": 0.1}], ["grass", 0.8, "8a8a50"])
st("mongolian_typical_steppe", "dry", "The typical steppe of the Mongolian plateau (Mongolia's east from Ulaanbaatar to Choibalsan and Dariganga, the Menengiin Tal, the Kherlen's plain, Xilin Gol, Ulanqab's north, Hulunbuir's west round Hulun Nuur): an open, rolling sward ankle to knee high of large and Krylov's needle grass, Leymus, Cleistogenes and fringed sagebrush, grey Caragana bushes standing far apart, onion and iris tufts, bare earth between the tufts, marmot burrows, gazelle herds, a ger with its herds far off, an ovoo of stones and blue scarves on the hill.",
   E, [150, {"caragana": 3, "wormwood": 1.5}, 0.03],
   [26000, {"feather_grass": 4, "steppe_fescue": 2, "dry_grass": 1.5, "wormwood": 1.5, "achnatherum": 0.2}, 0.4],
   [6, {"ant_mound": 0.6, "granite_boulder": 0.6, "yurt": 0.2, "ovoo": 0.1}], ["grass", 0.7, "9a9460"])
st("khangai_mountain_meadow", "some", "The Khangai's high pastures (the Khangai's broad tops and valley heads, the Orkhon's and the Tamir's sources, Otgontenger's foot, the Khentii's high valleys; about 2000-3000 m): a deep, flowery mountain meadow of Kobresia, fescue and bluegrass, gentians, edelweiss and globe-flowers, larch groves dark on the north slopes, dwarf birch and willow in the wet valley heads, granite tors and boulders, yaks and gers in summer, an ovoo on every pass.",
   [4, {"siberian_larch": 2, "siberian_pine": 0.3}, 0.0], [300, {"dwarf_birch": 1.5, "arctic_willow": 1, "juniper_scrub": 0.4}, 0.05],
   [32000, {"alpine_meadow": 3, "steppe_fescue": 2, "meadow_flowers": 1.5, "tibetan_sedge": 1, "green_tussock": 1.5}, 0.55],
   [40, {"granite_boulder": 2, "granite_tor": 0.5, "talus": 1, "yurt": 0.2, "ovoo": 0.1}], ["grass", 0.8, "7a7a48"])
st("gobi_gravel_desert", "dry", "The gravel desert of the Gobi's south and the Alashan (the Trans-Altai Gobi, the Gobi Gurvan Saikhan's plains, the Ejin's and the Beishan's gravel, the Alashan plateau round Bayan Hot and Ejin, the Hexi corridor's rims): wide plains of pale gravel and dark stony ridges, black saxaul standing alone or in thin groves along the dry washes, Reaumuria and Sympegma (the saltbush), Nitraria and Zygophyllum (the nitraria and the ephedra) bushes a stride or ten apart, a tuft of needle grass, Caragana in the wash heads; dust devils, an ovoo on the rise, no herders in the driest of it.",
   [6, {"saxaul": 1}, 0.0], [180, {"saltbush": 2, "nitraria": 1, "ephedra": 1, "saxaul": 1, "caragana": 0.6, "wormwood": 0.5}, 0.03],
   [2000, {"dry_grass": 2, "feather_grass": 1, "achnatherum": 0.2}, 0.01],
   [12, {"varnished_boulders": 3, "sandstone_red_rock": 0.6, "ovoo": 0.05}], ["grit", 0.9, GOBI], [0.3, "8a7a63"])
st("gobi_sand_sea", "dry", "The sand seas of the Gobi and the Alashan (the Badain Jaran's tall dunes and the blue lakes between them, the Tengger, the Ulan Buh, the Kubuqi along the Yellow River, Khongoryn Els at the Gobi Altai's foot, Mongol Els): golden-buff dunes, the crests bare and moving, the hollows and the dune feet held by Psammochloa and sand rice (the dune grass), saxaul, Calligonum and Artemisia (the wormwood) bushes, Hedysarum and Caragana, reeds round the lakes between the dunes.",
   [3, {"saxaul": 1}, 0.0], [200, {"calligonum": 2, "saxaul": 1, "wormwood": 1.5, "caragana": 0.6, "tamarisk_shrub": 0.3}, 0.04],
   [2500, {"dune_grass": 3, "dry_grass": 1, "reeds": 0.2}, 0.02], [0.5, {"log_dry": 1}], ["sand", 1.0, "c4a878"])
st("sandy_land_steppe", "dry", "The grass-held sandy lands of Inner Mongolia, the north-east and Mongolia (the Mu Us between the Ordos and the Great Wall, the Hunshandake, the Horqin, the Hulunbuir sands and their pines, Tuva's and Mongolia's smaller fields): low dunes and sand ridges held by Ordos wormwood, sand willow (the creeping willow) and Caragana, Siberian elms (the zelkova's pictures) standing alone or in open groves over the grass like a savanna, Siberian apricot (the almond) on the rises, sand rice and Leymus in the hollows, a blowout of bare sand where the grass is broken, reeds and willows round the lakes.",
   [12, {"zelkova": 3, "black_poplar": 0.4, "scots_pine": 0.3}, 0.01], [600, {"wormwood": 3, "creeping_willow": 1.5, "caragana": 1.5, "almond": 0.4}, 0.08],
   [16000, {"dry_grass": 3, "dune_grass": 2, "steppe_fescue": 1.5, "feather_grass": 1}, 0.2], [2, {"log_dry": 1, "ant_mound": 0.5}], ["sand", 0.9, "b89e74"])
st("mongolian_farm", "some", "Farms of Mongolia's north, Transbaikalia and Inner Mongolia's dry uplands (the Selenge's and the Kharaa's wheatlands round Darkhan, the Orkhon's and the Tuul's valleys, Buryatia's and Chita's fields, Hulunbuir's and the Khingan's western farms, Ulanqab's and Chifeng's uplands, Zhangjiakou's Bashang): wheat and naked oats (the wheat), potatoes, rape yellow in July, sunflower, hay on the river flats, poplar and willow rows along the roads, the steppe's grass on the field edges and the fallow.",
   [4, {"black_poplar": 2, "river_willow": 1, "silver_birch": 0.6}, 0.01], [10, {"caragana": 1, "wormwood": 0.6}, 0.02],
   [42000, {"wheat": 5, "potato": 1, "rapeseed": 1, "sunflower": 0.4, "hay_meadow": 0.8, "steppe_fescue": 0.5, "dry_grass": 0.3}, 0.85],
   [0.5, {"hay_bales": 1}], ["crop", 0.9, "6a5a44"])
st("hetao_farm", "dry", "The irrigated farms of the Yellow River's great bend and the Hexi corridor (the Hetao plain round Bayannur, the Tumochuan round Baotou and Hohhot, the Ningxia plain round Yinchuan and Zhongwei, the oases of Wuwei, Zhangye and Jiuquan): wheat and maize, sunflowers by the square kilometre, rice and wolfberry in Ningxia, sugar beet, poplar and willow rows along every canal and road, Russian olive and tamarisk on the salty edges, the desert or the dry hills straight beyond the last ditch.",
   [16, {"lombardy_poplar": 3, "black_poplar": 1.5, "river_willow": 1.5, "russian_olive": 1, "robinia": 0.4}, 0.03], [20, {"tamarisk_shrub": 1, "alhagi": 0.4}, 0.02],
   [44000, {"wheat": 3, "corn": 2.5, "sunflower": 2, "rice_paddy": 0.6, "sugar_beet": 0.4, "dry_grass": 0.5, "reeds": 0.2}, 0.85],
   [0.3, {"hay_bales": 1}], ["crop", 0.9, "9a8a68"])
st("ordos_steppe", "dry", "The dry steppe of the Ordos plateau (the Ordos inside the Yellow River's loop, Otog and Uxin, the Great Wall's north side from Yulin to Yanchi, Ningxia's eastern hills): a thin sward of short needle grass and Cleistogenes, half-shrub mats of Ordos wormwood (the wormwood) on every sandy patch, Caragana bushes and Lespedeza, bare grey-buff ground and gravel between, soft sandy hollows, a herder's house with its flock, an ovoo on the rise.",
   [1, {"zelkova": 1}, 0.0], [400, {"wormwood": 4, "caragana": 2, "ephedra": 0.3}, 0.06],
   [18000, {"feather_grass": 3, "dry_grass": 3, "steppe_fescue": 1, "wormwood": 1}, 0.25],
   [4, {"sandstone_buff_rock": 0.6, "ant_mound": 0.3, "ovoo": 0.05}], ["grass", 0.6, "b4a078"])

# ---------------- the Loess Plateau and north China's mountains ----------------
st("loess_steppe", "dry", "The loess hills where they are not farmed (the Loess Plateau of northern Shaanxi, eastern Gansu, Ningxia's south and western Shanxi, the gully sides and the terraces given back to grass): yellow loess cut into gullies, flat-topped tablelands and rounded hills, a sward of Bothriochloa, needle grass and Artemisia, sea buckthorn thickets and wild jujube (the Boscia) on the gully sides, Siberian apricot (the almond) and a lone elm (the zelkova) on the slopes; black locust only where it was planted, along the terraces and the roads (in the farm stand).",
   [3, {"zelkova": 1, "almond": 1}, 0.0], [400, {"sea_buckthorn": 2, "boscia_shrub": 1, "wormwood": 2, "caragana": 0.8}, 0.06],
   [22000, {"dry_grass": 3, "feather_grass": 2, "red_oat_grass": 1, "wormwood": 1, "steppe_fescue": 0.6}, 0.35],
   [4, {"sandstone_buff_rock": 0.3, "ant_mound": 0.3}], ["grass", 0.6, LOESS])
st("loess_terrace_farm", "dry", "The terraced farms of the Loess Plateau and the hills of Shanxi (northern Shaanxi round Yan'an and Yulin, eastern Gansu round Qingyang and Tianshui, Shanxi's west and middle, the Taihang's and the Yanshan's terraced valleys): fields stepped up every hill in level terraces of yellow earth, foxtail and broomcorn millet (the pearl millet and the sorghum), winter wheat and maize, potatoes on the cooler hills, black locust, poplar, elm and jujube along the terrace edges and round the cave villages, grass on the terrace risers.",
   [20, {"robinia": 3, "black_poplar": 1, "zelkova": 1, "lombardy_poplar": 0.6, "almond": 0.4}, 0.03], [30, {"boscia_shrub": 0.6, "sea_buckthorn": 0.4}, 0.02],
   [42000, {"wheat": 3, "corn": 2.5, "pearl_millet": 1.5, "sorghum": 0.6, "potato": 0.6, "dry_grass": 0.6, "red_oat_grass": 0.2}, 0.85],
   E, ["crop", 0.9, LOESS])
st("north_china_pine_oak", "some", "The pine and oak woods of north China's mountains (the Taihang, the Yanshan and the hills round Beijing, the Lüliang and the Zhongtiao, the Ziwuling's and the Huanglong's forest, the Liupan, the Daqing Shan, Taishan's and Laoshan's slopes, the Helan's middle slopes): Chinese pine (shown by the Japanese red pine, its near kin) and Liaodong oak (the Mongolian oak), cork and sawtooth oaks (the konara oak), oriental arborvitae on the dry limestone (the Spanish juniper's dark pictures), white birch and aspen on the cooler slopes, maples, Vitex (the Lantana's pictures) and hazel beneath, grass and sedge in the openings.",
   [480, {"japanese_red_pine": 3, "mongolian_oak": 3, "konara_oak": 1.5, "spanish_juniper": 0.6, "paper_birch": 1, "aspen": 0.6, "japanese_maple": 0.3}],
   [600, {"hazel": 1.5, "lantana": 1, "boscia_shrub": 0.6, "dog_rose": 0.6}, 0.12], [9000, {"green_tussock": 2, "red_oat_grass": 1, "bracken": 0.6, "susuki": 0.4}],
   [40, {"log_dry": 1.5, "granite_boulder": 1, "limestone_floaters": 1}], ["leaves", 0.8, "6a5034"])
st("north_china_hill_scrub", "dry", "The scrub and grass of north China's bare hills and rocky slopes (the Taihang's and the Yanshan's lower slopes and cliffs, the Western Hills round Beijing, Shandong's and Henan's stony hills, the Taihang's red sandstone gorges): a thicket waist high of Vitex (the Lantana's pictures), wild jujube (the Boscia) and spiraea (the Caragana), Themeda and Bothriochloa grass, oriental arborvitae (the Spanish juniper's pictures) and a Chinese pine (the red pine) clinging to the ledges, bare grey limestone and red sandstone.",
   [20, {"spanish_juniper": 2, "japanese_red_pine": 1, "zelkova": 0.5}, 0.02], [900, {"lantana": 3, "boscia_shrub": 2, "caragana": 1}, 0.15],
   [14000, {"red_oat_grass": 3, "dry_grass": 2, "green_tussock": 1}, 0.3],
   [80, {"limestone_floaters": 2, "limestone_karren": 1, "sandstone_red_rock": 0.6, "talus": 1}], ["grit", 0.7, "8a7a66"], [0.3, "9a948a"])
st("north_china_larch_spruce", "some", "The cold forest high on north China's mountains (Wutai Shan's, Xiaowutai's and Guandi Shan's upper slopes, the Guancen, the Yanshan's Wuling Shan, the Liupan's top; about 1800-2700 m): North China larch (the Siberian larch) and Meyer's and Wilson's spruce (the spruce) with white birch and aspen, a Chinese pine lower down, willow, rose and hazel beneath, tall herbs and sedge in the glades, subalpine meadow on the bald tops.",
   [520, {"siberian_larch": 4, "norway_spruce": 2.5, "paper_birch": 1.5, "aspen": 0.6, "japanese_red_pine": 0.4, "conifer_snag": 0.3}],
   [400, {"dog_rose": 0.8, "creeping_willow": 0.6, "hazel": 0.4}, 0.1], [12000, {"green_tussock": 2.5, "alpine_meadow": 1, "meadow_flowers": 0.8, "bracken": 0.4}],
   [70, {"log_conifer": 2, "granite_mossy": 1, "talus": 0.6}], ["needles", 0.8, "4e4030"])
st("qilian_spruce_forest", "some", "The spruce and juniper forest of the Qilian Shan and the dry mountains round it (the Qilian's north side over the Hexi corridor, the Datong's and the Huangshui's valleys, the Lianhua and the Taizi Shan, the Helan Shan's upper slopes; about 2400-3300 m): Qinghai spruce (the spruce's pictures, a broad dark spire) packed on the north-facing slopes and stopping dead at the ridge, Qilian juniper (the Spanish juniper's pictures) standing open on the sunny slopes, birch and aspen in the gullies, shrubby cinquefoil, willow and Caragana scrub, the sunny slopes grass and meadow grazed by yaks and sheep.",
   [420, {"norway_spruce": 6, "spanish_juniper": 1.5, "paper_birch": 0.8, "aspen": 0.4, "conifer_snag": 0.3}, 0.06], [500, {"caragana": 1, "creeping_willow": 1, "juniper_scrub": 1, "rhododendron_scrub": 0.4}, 0.1],
   [14000, {"green_tussock": 2, "alpine_meadow": 1.5, "steppe_fescue": 1.5, "tibetan_sedge": 0.6}, 0.3],
   [60, {"log_conifer": 1.5, "talus": 1.5, "granite_mossy": 0.6, "limestone_floaters": 0.6}], ["needles", 0.8, "5a4630"])

# ---------------- the North China Plain and the Bohai's shores ----------------
st("north_china_plain_farm", "some", "The farms of the North China Plain and the Wei valley (Hebei, Shandong's west, Henan, the Huai's north, Beijing's and Tianjin's countryside, the Guanzhong round Xi'an): winter wheat green from autumn to June, then maize to the horizon, cotton on the saltier ground, peanuts (shown by the pearl millet), vegetables under plastic near the towns, villages of grey and red brick under poplars, rows of tall poplars and willows along every road and canal, black locust, elm and scholar trees (the zelkova) round the houses; grass on the ditch banks.",
   [24, {"lombardy_poplar": 3, "black_poplar": 2, "river_willow": 1, "robinia": 1, "zelkova": 0.6}, 0.03], [10, {"boscia_shrub": 0.4, "tamarisk_shrub": 0.2}, 0.01],
   [46000, {"wheat": 5, "corn": 3, "cotton": 0.8, "pearl_millet": 0.4, "green_tussock": 0.4, "dry_grass": 0.3}, 0.88], E, ["crop", 1.0, "8a7656"])
st("north_china_village_wood", "some", "The groves and uncultivated ground of the North China Plain and the Wei valley (round the villages, along the dikes and the old river courses, the graveyards and the sandy old beds of the Yellow River): rows and clumps of white and black poplars, willows, black locust, elm and scholar trees (the zelkova), jujube, grass and wormwood on the dikes, tamarisk on the salty patches.",
   [200, {"lombardy_poplar": 3, "black_poplar": 2, "river_willow": 1.5, "robinia": 1.5, "zelkova": 1}, 0.1], [150, {"boscia_shrub": 0.6, "tamarisk_shrub": 0.6, "wormwood": 0.6}, 0.03],
   [16000, {"green_tussock": 2, "dry_grass": 2, "wormwood": 0.6, "reeds": 0.3}, 0.3], [1, {"log_dry": 1}], ["leaves", 0.6, "6a5a40"])
st("north_china_river", "some", "The rivers of north China and the Ordos (the Yellow River's course through Ningxia and the Hetao and its lower reach between the levees, the Wei, the Fen and the Luo, the Hai's and the Huai's tributaries, the Liao): a wide bed of yellow-grey silt and sand, mostly dry outside the summer floods, willow and poplar on the bars and the levees, Chinese tamarisk (the pink tamarisk) on the sandy flats, reeds and cattail in the channels, black locust on the dikes.",
   [140, {"river_willow": 4, "black_poplar": 2, "lombardy_poplar": 0.6, "robinia": 0.4}, 0.15], [600, {"tamarisk_shrub": 3, "creeping_willow": 1}, 0.12],
   [14000, {"reeds": 4, "green_tussock": 2, "dry_grass": 1, "cattail": 0.5}, 0.4], [6, {"log_river": 2, "driftwood": 0.3}], ["mud", 0.6, "8a7a5a"])
st("bohai_saline_meadow", "some", "The salt meadows of the Bohai's and the Yellow Sea's flat shores (the Yellow River delta round Dongying, Tianjin's and Cangzhou's coast, the Liaohe delta's red beach, Jiangsu's coast round Yancheng): flat grey-brown silt white with salt in patches, Suaeda (the glasswort) turning the tidal flats red in autumn, sea lavender, Chinese tamarisk in open thickets, reeds in walls along the creeks and in the freshwater hollows, salt pans and fish and shrimp ponds, cranes in winter.",
   [4, {"tamarisk": 1, "river_willow": 0.5}, 0.0], [400, {"tamarisk_shrub": 4}, 0.05],
   [20000, {"samphire": 3, "reeds": 3, "sea_lavender": 1, "dry_grass": 1, "green_tussock": 0.6}, 0.3], [2, {"driftwood": 1}], ["clay", 0.7, "9a9280"])

# ---------------- central China's mountains, the Sichuan Basin and Guizhou ----------------
st("qinling_oak_forest", "some", "The deciduous oak forest of the Qinling, the Funiu and the Dabie Shan and the Daba's upper slopes (about 800-2000 m): sawtooth, cork and Liaodong oaks (the konara and the Mongolian oak) with Chinese pine (the red pine) and Armand's pine (the white pine) on the ridges, maples, hornbeam, walnut and red birch (the Himalayan birch), Chinese tallow lower down, dwarf bamboo, hazel and azalea beneath; golden monkeys and takin in the upper woods.",
   [520, {"konara_oak": 3.5, "mongolian_oak": 2, "japanese_red_pine": 1.2, "eastern_white_pine": 0.8, "japanese_maple": 0.6, "hornbeam": 0.5, "himalayan_birch": 0.4}],
   [700, {"hazel": 1.2, "sasa": 1, "azalea": 0.6, "dog_rose": 0.3}, 0.12], [9000, {"green_tussock": 2, "sword_fern": 1, "bracken": 0.8, "susuki": 0.4}],
   [50, {"log_wet": 2, "granite_mossy": 1, "limestone_floaters": 0.4}], ["leaves", 0.9, "6a4a30"])
st("west_china_mixed_forest", "wet", "The mixed forest of western China's middle mountains, between the evergreen woods and the fir (about 1600-2700 m: the Qinling's and the Daba's upper slopes, Shennongjia, the Qionglai and the Minshan round Wolong, Jiuzhaigou and Baishuijiang, Emei Shan's middle, the Liangshan): Chinese hemlock (the western hemlock), red birch with peeling copper bark (the Himalayan birch), maples, deciduous oaks, dove trees and katsura (the zelkova), Armand's pine, a fir here and there, the giant panda's arrow and umbrella bamboos thick beneath (the bamboo and the dwarf bamboo), rhododendrons, moss on every trunk.",
   [560, {"western_hemlock": 2, "himalayan_birch": 1.8, "japanese_maple": 1.2, "konara_oak": 1, "zelkova": 0.6, "eastern_white_pine": 0.6, "silver_fir": 0.4, "conifer_snag": 0.2}],
   [1600, {"bamboo": 2, "sasa": 3, "rhododendron_scrub": 1, "azalea": 0.4}, 0.25], [8000, {"sword_fern": 2.5, "green_tussock": 1.5, "moss_carpet": 0.6}],
   [80, {"log_wet": 3, "granite_mossy": 2, "log_conifer": 1}], ["leaves", 0.9, "4a3a2a"])
st("central_china_mixed_forest", "wet", "The evergreen and deciduous broadleaf forest of central China's hills (the Daba and the Wushan round the Three Gorges, the Wuling round Zhangjiajie, Guizhou's plateau where the karst has kept its soil, Shennongjia's lower slopes, the hills of western Hubei and Hunan, the Sichuan Basin's rim; below about 1500 m): evergreen oaks and chinquapins (the evergreen oak) with deciduous oaks (the konara), sweetgum, Chinese tallow and maples, Masson pine on the ridges, China fir (shown by the sugi, its near look-alike) and Chinese weeping cypress (the hinoki) in the valleys, windmill palms and bamboo round the clearings, ferns beneath.",
   [560, {"evergreen_oak": 3, "konara_oak": 1.5, "masson_pine": 1.5, "sugi": 1.2, "chinese_tallow": 0.6, "hinoki": 0.5, "japanese_maple": 0.4, "camphor_tree": 0.4, "bamboo": 0.6}],
   [900, {"azalea": 1, "sasa": 0.6, "windmill_palm": 0.3, "rhododendron": 0.4}, 0.15], [9000, {"sword_fern": 2.5, "bracken": 1.5, "susuki": 0.8, "green_tussock": 1}],
   [50, {"log_wet": 2, "limestone_floaters": 1, "sandstone_rock": 0.6}], ["leaves", 0.9, "5a4430"])
st("south_china_hill_farm", "wet", "The terraced farms of China's southern and central hills (Guizhou's and Hunan's valleys, the Wuling and the Daba, Jiangxi's and Fujian's hills, Guangxi's north, the Qinling's southern valleys and Hanzhong): rice terraced up every valley side and flooded in spring, maize and sweet potatoes on the drier slopes, rape yellow in March, tea on the hill terraces, villages of dark wooden houses under camphor and Chinese tallow, bamboo, China fir (the sugi) and windmill palms round them; grass on the terrace banks.",
   [24, {"bamboo": 2, "camphor_tree": 1, "sugi": 1, "chinese_tallow": 0.8, "masson_pine": 0.6, "windmill_palm": 0.4}, 0.03], [40, {"kudzu": 0.6, "azalea": 0.3}, 0.03],
   [42000, {"rice_terraces": 2.5, "rice_paddy": 2, "corn": 1.5, "rapeseed": 1, "tea_rows": 0.4, "green_tussock": 0.6, "susuki": 0.3}, 0.82],
   [0.6, {"limestone_floaters": 1}], ["crop", 0.85, SOUTH_RED])
st("sichuan_basin_farm", "wet", "The farms of the Sichuan Basin (the Chengdu plain watered by Dujiangyan's canals, the red hills of the basin round Chongqing, Nanchong, Suining and Zigong): rice in the flooded paddies and on terraces cut into the purple-red sandstone hills, rape yellow over the whole basin in March, wheat, maize and sweet potato, every farmhouse hidden in its own grove of bamboo, cypress and camphor; grass on the bunds.",
   [30, {"bamboo": 3, "hinoki": 1.5, "camphor_tree": 1, "windmill_palm": 0.4, "banyan": 0.3}, 0.04], [40, {"kudzu": 0.4}, 0.02],
   [44000, {"rice_paddy": 4, "rapeseed": 2.5, "rice_terraces": 0.8, "wheat": 1, "corn": 1, "green_tussock": 0.6}, 0.85],
   [0.4, {"sandstone_red_rock": 1}], ["crop", 0.9, PURPLE_SOIL])
st("sichuan_linpan_wood", "wet", "The groves and wooded hills of the Sichuan Basin between its fields (the groves round the Chengdu plain's farmhouses, the low red hills and their tops, the gullies of the purple sandstone): bamboo in tall clumps, Chinese weeping cypress (the hinoki) in dark woods on the hills, Masson pine, camphor and nanmu (the camphor tree), big figs by the villages and the temples (the banyan), windmill palms and Chinese tallow, ferns and kudzu.",
   [380, {"bamboo": 3, "hinoki": 2.5, "masson_pine": 1.2, "camphor_tree": 1.2, "chinese_tallow": 0.5, "banyan": 0.3}], [400, {"kudzu": 1, "windmill_palm": 0.4, "azalea": 0.3}, 0.08],
   [9000, {"sword_fern": 2, "green_tussock": 2, "susuki": 0.6}], [20, {"sandstone_red_rock": 1.5, "log_wet": 1}], ["leaves", 0.8, "5a4038"])
st("karst_scrub", "dry", "The stripped karst of Guizhou, Guangxi and eastern Yunnan (the cone and cockpit karst round Anshun, Libo and Bijie, Guangxi's Hechi and Baise, Yunnan's Wenshan, Chongqing's Wulong): grey limestone pavement and pinnacles with little soil, a thorny thicket waist to head high of firethorn and wild rose (the dog rose), Coriaria and Vitex (the Lantana) and wild jujube (the Boscia), Chinese cypress (the hinoki) and oaks stunted in the cracks, Miscanthus and Themeda grass.",
   [40, {"hinoki": 1, "konara_oak": 1, "evergreen_oak": 1, "masson_pine": 0.6}, 0.02], [1200, {"dog_rose": 2, "lantana": 2, "boscia_shrub": 1.5, "kudzu": 0.6}, 0.15],
   [12000, {"susuki": 3, "red_oat_grass": 2, "green_tussock": 1, "sword_fern": 0.5}, 0.3],
   [220, {"limestone_karren": 5, "limestone_pavement": 2, "karst_pinnacle": 1, "limestone_floaters": 2}], ["rock", 0.6, KARST], [0.5, KARST])
st("karst_tower", "some", "The tower and pinnacle karst (Guilin's and Yangshuo's towers on the Li river, Guizhou's and Guangxi's peak forests, the Stone Forest at Shilin, Ha Long's, Ninh Binh's and Cuc Phuong's limestone, Vang Vieng's, the Wulong's cliffs): sheer grey and black-streaked limestone towers and blades, trees and shrubs clinging to every ledge, evergreen oaks, figs (the banyan) and cycads in the cracks, ferns and moss where it drips, bare white rock where it does not.",
   [120, {"evergreen_oak": 2, "banyan": 1.5, "hinoki": 0.6, "masson_pine": 0.6}, 0.05], [700, {"boscia_shrub": 1.5, "lantana": 1, "cycad": 0.4, "kudzu": 1}, 0.12],
   [6000, {"sword_fern": 2, "susuki": 1.5, "green_tussock": 1}, 0.2],
   [300, {"karst_pinnacle": 4, "limestone_karren": 4, "limestone_pavement": 1, "talus": 1}], ["rock", 0.9, KARST], [0.7, KARST])

# ---------------- the south-east's hills, the Changjiang's plain, the south coast ----------------
st("south_china_evergreen_forest", "wet", "The subtropical evergreen broadleaf forest of south-eastern China and Taiwan's foothills (the Wuyi, the Nanling, Jiangxi's and Hunan's hills, Zhejiang's Tianmu and Fujian's Daiyun, Guangxi's north, Emei's foot, Taiwan's lower slopes; where it stands, round temples and village groves and in the reserves): a dense, billowing canopy of chinquapins and evergreen oaks (Castanopsis and Cyclobalanopsis, the evergreen oak), Schima and Machilus (the camphor tree), Masson pine and China fir (the sugi) where it was cut, moso bamboo over whole hillsides, tree ferns in the wet gullies of the south, ferns, rhododendron and camellia beneath.",
   [620, {"evergreen_oak": 5, "camphor_tree": 1.5, "masson_pine": 1, "sugi": 1, "bamboo": 1.2, "chinese_tallow": 0.3}], [1200, {"azalea": 1, "rhododendron": 1, "tree_fern": 0.4, "sasa": 0.6}, 0.2],
   [8000, {"sword_fern": 4, "bracken": 1.5, "green_tussock": 0.6}], [60, {"log_wet": 3, "granite_mossy": 1.5, "sandstone_rock": 0.6}], ["leaves", 1.0, "4a3a28"])
st("south_china_pine_hills", "some", "The cut-over hills of southern and central China (Guangdong's, Fujian's, Jiangxi's, Hunan's and Guangxi's low hills, the edges of the Changjiang's and the Pearl River's plains, Taiwan's western foothills, Vietnam's northern hills): Masson pine standing open over a carpet of Dicranopteris fern (the bracken) and Miscanthus grass (the susuki), China fir (the sugi) in the hollows, camphor, Chinese tallow and sweetgum coming back, rose myrtle and rhododendron bushes (the azalea), red earth showing in the gullies.",
   [220, {"masson_pine": 6, "sugi": 1, "chinese_tallow": 0.6, "camphor_tree": 0.5, "evergreen_oak": 0.6}, 0.05], [900, {"azalea": 2, "kudzu": 0.8, "lantana": 0.3}, 0.15],
   [18000, {"bracken": 4, "susuki": 3, "green_tussock": 1, "red_oat_grass": 0.5}, 0.4], [10, {"granite_boulder": 1, "log_dry": 0.6}], ["needles", 0.7, "a0644a"])
st("south_china_montane_forest", "wet", "The mountain forest of southern China's and Hainan's high tops (Huangshan's and Lushan's, the Wuyi's Huanggang, Tianmu, the Nanling's peaks, Fanjing Shan, the Shiwandashan's crest, Hainan's Wuzhi Shan; above about 900-1000 m): Huangshan pine (shown by the Japanese red pine) on every crag and ridge, Chinese hemlock and Fujian cypress (the western hemlock and the hinoki), deciduous oaks with the evergreen ones, maples, rhododendron and dwarf bamboo beneath, moss and cloud.",
   [520, {"japanese_red_pine": 2, "western_hemlock": 1, "hinoki": 0.6, "evergreen_oak": 2, "konara_oak": 1.5, "japanese_maple": 0.8}], [1600, {"sasa": 3, "rhododendron": 1.5, "azalea": 1}, 0.25],
   [8000, {"sword_fern": 2, "green_tussock": 2, "moss_carpet": 0.5}], [100, {"granite_mossy": 3, "granite_boulder": 1.5, "log_wet": 2}], ["leaves", 0.9, "4a3a28"])
st("south_china_crags", "some", "The cliffs and pillars of south and central China's hills and Taiwan's gorges (Zhangjiajie's sandstone columns, the red cliffs of the Wuyi, Danxia Shan and Longhu Shan, Huangshan's and Sanqingshan's granite, the Three Gorges' walls, Taroko's marble): sheer rock in pillars, walls and domes, grey and red, pines (the Masson and the Japanese red pine's pictures) rooted in the cracks and on the tops, evergreen shrubs and ferns on the ledges, mist.",
   [100, {"masson_pine": 2, "japanese_red_pine": 1, "evergreen_oak": 1}, 0.04], [600, {"azalea": 2, "rhododendron": 1, "sasa": 0.6}, 0.12],
   [5000, {"sword_fern": 2, "susuki": 1.5, "green_tussock": 1}, 0.2],
   [260, {"sandstone_red_rock": 2, "sandstone_red_ledge": 1, "granite_tor": 1.5, "granite_boulder": 1.5, "karst_pinnacle": 1, "talus": 1}], ["rock", 0.8, "8a6a5a"], [0.6, "8a6a5a"])
st("south_china_river", "wet", "The rivers of central and southern China and Taiwan (the Changjiang's and the Han's banks, the Xiang, the Gan and the Min, the Pearl, the Xi and the Li, the Red River's and the Black River's upper courses, Taiwan's braided gravel rivers): wide brown or green water between sand and gravel bars, bamboo and willows along the banks, camphor, Chinese tallow and banyans by the villages and the ferry landings, reeds and Miscanthus on the bars, kudzu over the banks.",
   [220, {"river_willow": 2.5, "bamboo": 2, "chinese_tallow": 1, "camphor_tree": 0.8, "banyan": 0.4}, 0.3], [700, {"kudzu": 2, "creeping_willow": 0.6}, 0.15],
   [14000, {"reeds": 3, "susuki": 2, "green_tussock": 2}, 0.45], [10, {"log_river": 2, "granite_boulder": 1}], ["grit", 0.7, "6a6050"], [0.3, "8e8a82"])
st("south_china_coast", "some", "The coasts of southern China, Taiwan, Hainan and northern Vietnam (Zhejiang's and Fujian's granite headlands and sand bays, Guangdong's shore, Beihai's Silver Beach, the Leizhou peninsula, Hainan's and Sanya's beaches, Taiwan's west and east coasts, Vietnam's Thanh Hoa and Nghe An shore): pale sand bays between granite headlands, casuarina belts, Pandanus thickets and beach morning glory, Spinifex and dune grass on the upper beach, Vitex and Scaevola scrub (the Lantana) behind, coconut palms in the far south, fishing boats drawn up.",
   [140, {"casuarina": 4, "coconut_palm": 1, "pandanus": 1, "masson_pine": 0.6, "banyan": 0.3}, 0.06], [500, {"pandanus": 2, "lantana": 1}, 0.1],
   [10000, {"dune_grass": 3, "green_tussock": 2, "susuki": 0.6}, 0.3], [20, {"granite_boulder": 3, "granite_tor": 0.5, "driftwood": 1.5}], ["sand", 0.9, "d4c8a8"])
st("changjiang_rice_farm", "wet", "The rice country of the Changjiang's plains and the coast north of it (the Jianghan plain, the lake plains round Dongting and Poyang, the lower Changjiang from Anhui to the delta round Taihu and Shanghai, the Huai's south, Jiangsu's coast round Yancheng): two crops of rice a year in level flooded paddies, rape yellow in March and wheat in winter, cotton in the Jianghan and on the coast, lotus, fish and crab ponds by the thousand, villages along the canals under camphor, willows and Chinese tallow, bamboo behind every house; grass and wild rice on the bunds.",
   [24, {"river_willow": 2, "camphor_tree": 1.5, "chinese_tallow": 1, "bamboo": 1.5, "lombardy_poplar": 0.6}, 0.03], [20, {"kudzu": 0.4}, 0.01],
   [46000, {"rice_paddy": 6, "rapeseed": 2, "wheat": 1, "cotton": 0.4, "green_tussock": 0.6, "reeds": 0.3}, 0.88], E, ["mud", 0.8, "5a4a38"])
st("changjiang_village_wood", "wet", "The groves and uncultivated corners of the Changjiang's plains (round the villages and the old dikes, the hillocks rising out of the plain, the town edges and the lakes' shores): camphor trees, Chinese tallow red in autumn, weeping willows and poplars along the water, Masson pine on the hillocks, bamboo groves, grass, kudzu and reed on the dikes.",
   [260, {"camphor_tree": 2.5, "chinese_tallow": 1.5, "river_willow": 1.5, "bamboo": 1.5, "masson_pine": 1, "lombardy_poplar": 0.6}, 0.1], [300, {"kudzu": 1.5, "azalea": 0.3}, 0.06],
   [14000, {"green_tussock": 3, "susuki": 1, "reeds": 0.8}, 0.35], [1, {"log_wet": 1}], ["leaves", 0.7, "5a4a34"])
st("south_china_monsoon_forest", "wet", "The monsoon forest of southern China's and northern Vietnam's lowlands and low hills (Dinghu Shan and the old groves of Guangdong's villages, the Shiwandashan, Guangxi's south, Hong Kong's ravines, Vietnam's Cuc Phuong, Ba Vi and Tam Dao, the hills round Lang Son): tall evergreen chinquapins and oaks (the evergreen oak), laurels and Schima (the camphor tree), banyans and other figs with strangling roots, the rain forest's trees in the warm valleys, Masson pine where it was cut, sugar palms and tree ferns in the gullies, rattan, wild ginger and ferns beneath, the forest loud with cicadas.",
   [600, {"evergreen_oak": 4, "camphor_tree": 1.5, "banyan": 1, "rainforest_tree": 1.2, "masson_pine": 0.6, "sugar_palm": 0.3}], [1100, {"tree_fern": 1, "wild_ginger": 1.5, "rattan": 1, "bamboo": 0.6}, 0.2],
   [9000, {"sword_fern": 3, "bracken": 1, "green_tussock": 1}], [50, {"log_wet": 3, "granite_mossy": 1, "limestone_floaters": 0.4}], ["jungle", 0.8, "4a3a28"])
st("south_china_lowland_farm", "wet", "The farms of southern China's, Taiwan's and northern Vietnam's lowlands (the Pearl River delta's dike-ponds, Guangxi's sugar country round Nanning and Chongzuo, Fujian's and Chaoshan's coastal plains, Taiwan's western plain, Hainan's north, the Red River delta and Thanh Hoa's plain, Luzon's Cagayan valley): rice paddies two or three crops a year, sugar cane taller than a man, bananas, cassava and sweet potatoes on the red slopes, fish ponds, villages under their groves of banyan, camphor, mango and bamboo; grass on the bunds.",
   [26, {"banyan": 1.5, "bamboo": 2, "camphor_tree": 0.8, "areca_palm": 0.3, "coconut_palm": 0.4, "mango_tree": 0.6}, 0.03], [30, {"lantana": 0.3, "pandanus": 0.2}, 0.02],
   [44000, {"rice_paddy": 5, "sugar_cane": 1.5, "banana": 0.8, "cassava": 0.6, "green_tussock": 0.6}, 0.85], E, ["mud", 0.7, "6a4a38"])

# ---------------- Hainan and Taiwan ----------------
st("hainan_rainforest", "wet", "The tropical monsoon forest of Hainan and Taiwan's southern tip (Jianfengling, Bawangling, Diaoluo Shan and Wuzhi Shan's lower slopes, Hengchun's and Kenting's coral-limestone woods): a tall evergreen canopy with emergent Vatica and Hopea (the dipterocarp, Hainan's own) and buttressed, strangling figs (the banyan), the rain forest's trees below them, rattan and climbing palms, tree ferns, wild ginger and screw pines.",
   [600, {"rainforest_canopy": 3, "dipterocarp": 1.5, "rainforest_tree": 2, "banyan": 1, "evergreen_oak": 0.6}], [1000, {"rattan": 1.5, "tree_fern": 1, "wild_ginger": 1.5, "pandanus": 0.4}, 0.2],
   [9000, {"sword_fern": 3, "green_tussock": 1, "lalang": 0.3}], [60, {"log_wet": 3, "granite_mossy": 1}], ["jungle", 1.0, "4a3a2a"])
st("hainan_farm", "wet", "The farms of Hainan (the rubber hills round Danzhou, Baisha and Qiongzhong, the coastal rice plains, Wenchang's coconut groves, the betel and pepper gardens): rubber trees grown to their full height over the hills in place of the forest, areca and coconut palms, rice paddies, sugar cane, bananas and cassava, lalang on the fallows.",
   [40, {"rubber_tree": 4, "areca_palm": 1.5, "coconut_palm": 1.5, "banyan": 0.4}, 0.04], [40, {"pandanus": 0.4, "lantana": 0.4}, 0.02],
   [42000, {"rice_paddy": 3, "sugar_cane": 1, "banana": 1, "cassava": 0.4, "lalang": 1, "green_tussock": 0.4}, 0.82], E, ["crop", 0.8, "8a4a3a"])
st("taiwan_cypress_cloud_forest", "wet", "The cloud forest of Taiwan's mountains (about 1500-2500 m: Alishan, Taipingshan, Lalashan, the Central Range's middle slopes, Hehuan's lower woods): giant Taiwan red and yellow cypresses (the hinoki, their own family), Taiwan hemlock and Taiwania (the western hemlock and the sugi), evergreen oaks and laurels between them, everything dripping with moss and fern, Yushan cane and rhododendron beneath, fog most afternoons.",
   [520, {"hinoki": 4, "western_hemlock": 1.5, "sugi": 0.8, "evergreen_oak": 2, "camphor_tree": 0.6, "conifer_snag": 0.3}], [1500, {"sasa": 3, "rhododendron": 1.5, "tree_fern": 0.3}, 0.2],
   [9000, {"sword_fern": 4, "moss_carpet": 1, "green_tussock": 0.5}], [100, {"log_conifer": 3, "granite_mossy": 3, "log_wet": 1}], ["needles", 0.9, "4a3a28"])
st("taiwan_hemlock_fir", "wet", "The high conifer forest of Taiwan (about 2500-3400 m: Hehuanshan, Yushan's and Xueshan's flanks, the Central Range's upper slopes): Taiwan hemlock and Taiwan spruce (the western hemlock and the Yezo spruce) lower down, then Taiwan fir (the Veitch fir) in grey-green stands with ranks of dead silver trunks, Taiwan red pine (the Japanese red pine) on the burnt slopes, Yushan cane carpets in the openings, rhododendron and juniper.",
   [600, {"western_hemlock": 3, "yezo_spruce": 1, "veitch_fir": 3, "japanese_red_pine": 0.6, "conifer_snag": 0.6}], [1600, {"sasa": 4, "rhododendron": 1, "juniper_scrub": 0.4}, 0.25],
   [10000, {"green_tussock": 2, "alpine_meadow": 1, "blueberry_heath": 1}], [120, {"log_conifer": 4, "talus": 1.5, "granite_mossy": 1.5}], ["needles", 0.9, "4a3e2c"])
st("taiwan_alpine_cane", "some", "The tops of Taiwan's high mountains (above about 3300 m: Yushan, Xueshan, Nanhu Dashan, Hehuan's peaks): rolling slopes of Yushan cane knee to waist high (the dwarf bamboo), Yushan juniper sprawling as a shrub and a few as wind-twisted trees (the Spanish juniper's pictures), a last Taiwan fir, rhododendrons, alpine flowers on the scree, slate and sandstone crags, snow in winter.",
   [20, {"spanish_juniper": 1, "veitch_fir": 1}, 0.0], [2500, {"sasa": 6, "juniper_scrub": 2, "rhododendron_scrub": 1}, 0.3],
   [12000, {"alpine_meadow": 2, "green_tussock": 2}, 0.3], [150, {"talus": 3, "sandstone_rock": 1.5, "moraine_rubble": 1}], ["grass", 0.6, "6a7044"], [0.4, SCREE])

# ---------------- Yunnan and northern Indochina ----------------
st("indochina_montane_forest", "wet", "The montane evergreen forest of southern Yunnan, northern Laos, northern Vietnam, northern Thailand and Luzon's north (the hills round Xishuangbanna's and Pu'er's valleys, the Ailao Shan, the Hoang Lien Son below Fansipan, Phongsaly and Luang Namtha, Doi Inthanon's and Doi Suthep's upper slopes, Hainan's Wuzhi Shan, the Cordillera's mossy forest; about 900-2400 m): evergreen chinquapins, stone oaks and Schima (the evergreen oak and the camphor tree), magnolias and laurels, Khasi pine (Pinus kesiya, the Benguet pine) on the drier ridges, tree ferns, wild tea and rhododendrons, bamboo and wild ginger, moss on the trunks.",
   [560, {"evergreen_oak": 4, "camphor_tree": 1.5, "rainforest_tree": 1, "benguet_pine": 0.8, "rhododendron_tree": 0.3}], [1100, {"bamboo": 1.2, "tree_fern": 0.8, "wild_ginger": 1, "rhododendron": 0.5}, 0.2],
   [9000, {"sword_fern": 3, "green_tussock": 1.5, "lalang": 0.4}], [60, {"log_wet": 3, "granite_mossy": 1.5}], ["leaves", 0.9, "4a3a2a"])
st("indochina_hill_farm", "wet", "Farms of the hills of southern Yunnan, northern Laos, northern Vietnam and northern Thailand (Xishuangbanna's and Pu'er's valleys, the Hani terraces at Yuanyang, Sapa's and Mu Cang Chai's terraces, Luang Namtha's and Oudomxay's valleys, Chiang Rai's hills): rice terraced up whole mountainsides and in the valley bottoms, upland rice and maize on the slash-and-burn fields, tea on the hill terraces, rubber trees grown to their full height over the lower hills, bananas round the stilt houses, bamboo, lalang on the fallows.",
   [30, {"rubber_tree": 2.5, "bamboo": 1, "benguet_pine": 0.4, "evergreen_oak": 0.4, "mango_tree": 0.3}, 0.03], [40, {"lantana": 0.4}, 0.02],
   [42000, {"rice_terraces": 2, "rice_paddy": 2, "corn": 1.5, "tea_rows": 0.6, "banana": 0.4, "lalang": 1}, 0.82], [0.6, {"granite_boulder": 1}], ["crop", 0.85, RED_CLAY])
st("yunnan_pine_oak", "some", "The pine and oak woods of the Yunnan plateau (round Kunming, Dali, Chuxiong and Lijiang's lower slopes, western Guizhou, the Liangshan round Xichang; about 1300-2900 m): Yunnan pine (shown by the Benguet pine, its near kin) standing open on the red earth, evergreen oaks and chinquapins (the evergreen oak) with Keteleeria, Nepal alder (the black alder) along the streams, rhododendrons and Vaccinium beneath, grass burnt in the long dry spring; the Stone Forest's grey pinnacles where the karst comes up.",
   [380, {"benguet_pine": 5, "evergreen_oak": 3, "black_alder": 0.6, "rhododendron_tree": 0.3, "conifer_snag": 0.2}, 0.06], [600, {"rhododendron_scrub": 1, "azalea": 0.6, "dog_rose": 0.4, "caragana": 0.3}, 0.1],
   [14000, {"red_oat_grass": 3, "dry_grass": 1.5, "green_tussock": 1, "bracken": 0.6}, 0.3], [30, {"log_conifer": 1, "limestone_floaters": 1, "sandstone_red_rock": 0.6}], ["needles", 0.8, "9a5a3c"])
st("yunnan_plateau_farm", "some", "Farms of the Yunnan plateau and western Guizhou (the basins round Kunming, Dali's Erhai, Chuxiong, Qujing and Luoping, Lijiang's and Zhaotong's plains): rice in the basin floors, maize and potatoes on the red-earth slopes, rape yellow over Luoping in February, wheat and broad beans, vegetables and flowers under plastic near the towns, poplars, alders, cypress and bamboo round the villages; grass on the field banks.",
   [20, {"lombardy_poplar": 1, "black_alder": 1, "hinoki": 0.8, "bamboo": 1, "benguet_pine": 0.6}, 0.03], [30, {"dog_rose": 0.4, "prickly_pear": 0.2}, 0.02],
   [42000, {"rice_paddy": 2.5, "corn": 2.5, "potato": 1, "rapeseed": 1.2, "wheat": 0.6, "green_tussock": 0.6, "red_oat_grass": 0.3}, 0.82], [0.5, {"limestone_floaters": 1}], ["crop", 0.9, "a05a40"])

# bales are few, and the one-to-so-many-hectares things, as the Middle East reckons them; only the new stands: the
# other packs' stands read below already have them reckoned
for stand in NEW.values():
    if "hay_bales" in stand["thing"][1] or "haystack" in stand["thing"][1]:
        stand["thing"][0] = round(stand["thing"][0] * 0.4, 4)
ONE_IN_HA = {"road_marker": 25.0, "wayside_cross": 40.0, "road_cairn": 30.0, "yurt": 150.0, "ovoo": 250.0, "chorten": 120.0, "prayer_flags": 60.0, "roadside_shrine": 60.0}
for stand in NEW.values():
    count, kinds = stand["thing"][0], stand["thing"][1]
    for kind, ha in ONE_IN_HA.items():
        if kind in kinds:
            others = sum(v for k, v in kinds.items() if k != kind)
            if others == 0:
                stand["thing"][0] = round(1.0 / ha, 4)
            else:
                kinds[kind] = round(others / (count * ha - 1.0), 4)

# ---------------- the other packs' stands: their descriptions trimmed to this box ----------------
ABOUT = {
    # the Middle East's and South Asia's
    "altai_larch_forest": "The larch and Siberian pine forest of the Altai, the Sayan, Tuva and Mongolia's mountains (the Mongolian Altai's valleys, Tuva's ranges, the Khangai's and the Khentii's north slopes, the Selenge's and the Orkhon's hills, Khövsgöl's shores): tall, open Siberian larch, grass-green in summer and gold in October, Siberian stone pine higher up and on the shaded slopes, birch and aspen lower down, juniper and wild rose under them, tall grass and flowers in the glades.",
    "altai_mountain_steppe": "Mountain steppe of the Altai, Tuva and the Gobi Altai (Mongolia's Bayan-Ölgii and Khovd, Tuva's and the Minusinsk basins' steppe, the Gobi Altai's and the Khangai's dry slopes): feather grass and fescue on gravel, wormwood and thyme on the stony slopes, Caragana and spiraea bushes, a larch grove on the shaded side of each valley, granite tors; a ger or two in summer and an ovoo on the pass.",
    "altai_treeline": "The treeline of the Altai, the Sayan, the Khangai and the Khentii at about 1900-2400 m: open groves of Siberian stone pine and larch, crooked and wind-cut, dwarf birch and willow scrub between, grass, lichen and bilberry, boulders and snow beds.",
    "altai_tundra": "Mountain tundra of the Altai, the Sayan, the Khangai and the ranges of Transbaikalia above the trees (Mongolia's Tavan Bogd foothills and the Altai's high plateaus, the Sayan's tops round Mönkh Saridag, Otgontenger's and the Khentii's summits, the Kodar's and the Bureya's bald tops): dwarf birch and willow knee-high, lichen, moss and mountain avens, sedge and grass in the hollows, frost-sorted stone and boulder fields, snow beds and a stone ovoo on the pass.",
    "gobi_desert_steppe": "The desert steppe of Mongolia's dry basins and the Gobi's rim (the Great Lakes basin round Uvs, Khyargas and Khar Us, the Valley of the Lakes, the eastern Gobi from Sainshand to Erenhot, Inner Mongolia's Gobi edge, the Junggar's eastern rim, the Qaidam's rim and the Qilian's northern foot): short needle grass and onion tufts on grey gravel, wormwood and Caragana bushes, ephedra, Nitraria hummocks round the salt lakes; a herders' ger far off, an ovoo of stones and blue scarves on the rise.",
    "high_asia_scree": "The high scree and moraine of the box's ranges (the Kunlun's, the Qilian's and the Altai's upper slopes, the Himalaya's and the Nyainqêntanglha's, the Hengduan's and Gongga's, the Minshan's and the Qionglai's tops below the ice): grey and brown rubble, moraine ridges and boulder fans, a cushion plant or a tuft in the lee of a stone, snow beds, cairns on the passes.",
    "ice_cap": "The glaciers and ice fields (the eastern Himalaya's from Kangchenjunga to Namcha Barwa, the Nyainqêntanglha's, the Kunlun's and the Qilian's ice caps, the Hengduan's, Gongga's and Meili's glaciers, the Bogda's, the Altai's round Tavan Bogd, the Sayan's): snow and ice, a few dirty snow banks, moraine where the ice ends.",
    "jailoo": "The high summer pastures of the eastern Tian Shan (the Bogda's and the Karlik's upper valleys, the Barkol's and Mori's grazing; about 2500-3300 m): a smooth, rolling sward of grass, sedge and flowers grazed by sheep, goats, horses and yaks, creeping juniper on the rocky slopes, the Kazakh herders' white yurts in summer, snow on the ridges above.",
    "junggar_desert": "The Junggar's and the eastern Tian Shan's deserts (the Gurbantünggüt's eastern fixed dunes, the Kalamaili's and Jiangjunmiao's gravel, the Turpan and Hami basins' sandy fans): saxaul trees and bushes a few metres apart on the sand ridges, calligonum, ephedra and nitraria, wormwood and needle grass on the gravel, sand sedge greening briefly in spring.",
    "meadow_steppe": "Meadow steppe of southern Siberia's forest steppe (the Krasnoyarsk, Kansk and Irkutsk steppes, Khakassia's northern edge, the Angara's and the upper Lena's openings, the unploughed slopes): knee-high feather grass silvery in the wind, fescue and sage, flowers in spring, wormwood on the grazed ground, wild rose in the gully heads, no trees.",
    "mountain_river_ca": "The rivers of the Altai, the Sayan, Mongolia and the eastern Tian Shan (the Khovd and the Yenisei's Tuvan headwaters, the Selenge, the Orkhon, the Tuul and the Kherlen, the Zavkhan and the Baidrag, the Bogda's and the Barkol's streams, the Qilian's meltwater rivers): grey or clear water over boulders and braided gravel, sea buckthorn thickets orange with berries in autumn, willows and birch, poplar lower down, tamarisk on the bars.",
    "mountain_valley_farm": "The irrigated mountain villages of the eastern Tian Shan's valleys (the Bogda's northern foot, Barkol, Mori, the Karlik's valleys above Hami): small fields of wheat and barley, maize and potatoes, lucerne, tall poplars and willows in lines along the water channels, apricot and mulberry round the houses, sea buckthorn hedges, the bare mountain straight above.",
    "pamir_desert": "The high desert of the Kunlun, the Arka Tagh and the Altun (the Kunlun's northern ranges, the Kumkol basin, the Altun's high plains above the Lop and the Qaidam; 3600-4900 m): wide grey-brown gravel plains and stony fans under bare ranges, dwarf shrubs a hand high (shown by the wormwood) far apart, cushion plants, a strip of sedge turf where a stream spreads out, salt crust round the lakes, a cairn at the pass.",
    "reed_fen": "Reed fen and river marsh of southern Siberia (the Angara's and the Oka's backwaters, the Selenga's delta into Baikal, the Irkut's flats): a sea of reeds and reedmace, sedge, alder carr and willows standing in the water.",
    "saxaul_woodland": "Black saxaul woodland of the Junggar's damp hollows and old river beds (the Junggar's eastern basins, the Ulungur's lower plain, the sandy flats round Fuyun): grey-barked, crooked saxaul trees four to eight metres high, standing ten to thirty metres apart, their crowns of jointed green twigs hanging like a weeping willow's, over grey takyr clay and sand, saltwort and wormwood between.",
    "sayan_dark_taiga": "The dark taiga of the Sayan, Tuva's wet ranges, the Khamar-Daban over Baikal's south shore and the Khövsgöl's wet slopes: close Siberian fir and Siberian stone pine with Siberian spruce, birch and aspen in the gaps, tall herbs and ferns head-high in the clearings, moss and fallen trunks under the trees.",
    "siberian_birch_forest": "The birch and aspen groves of the forest steppe (southern Siberia's from Krasnoyarsk to Irkutsk, the Khingan's western and eastern feet in Hulunbuir and Xing'an, the Daqing Shan's shaded slopes): white birch above all, aspen in the gaps, Scots pine on the sandy terraces, wild rose and willow scrub, tall grass and flowers beneath; marshy hollows and lakes between the groves.",
    "siberian_farm": "Farms of southern Siberia's and Tuva's forest steppe (the Krasnoyarsk, Kansk and Achinsk black earth, the Minusinsk basin and Khakassia, the Irkutsk and Tulun fields, Tuva's basins): wheat and barley to the horizon, oats and rape, hay and fallow, birch shelterbelts and poplar rows along the roads.",
    "solonchak": "Salt flats and salt-crusted hollows (the Qaidam's Qarhan and Da Qaidam, the Lop Nur's dry bed, Turpan's Ayding, the Gobi's and the Alashan's dry lakes, Tibet's and the Changtang's salt-lake shores, the soda flats of the Songnen plain, Yuncheng's salt lake): white crust and mud, glasswort and saltwort on the rims, tamarisk.",
    "syrt_cold_steppe": "The cold high basins of the eastern Tian Shan (the Bogda's and the Karlik's high valleys; about 3300-4000 m): short Kobresia sedge and fescue turf in patches, cushion plants on the gravel, permafrost mounds, frost-sorted stone, snow most of the year.",
    "taiga_bog": "The taiga's bogs and fens (the Angara's and the upper Lena's peat, the Da Hinggan's and the Amur's larch bogs, the mari of the Zeya's plain): open sphagnum lawns and hummocks with heather, cottongrass and cranberry, stunted pine, larch and birch dotted over them, pools and wet sedge flarks.",
    "taiga_clearing": "Felled and burnt taiga growing back, and the cleared ground round the villages (the Da Hinggan's and Transbaikalia's great burns, the Angara's logged land): a thicket of young birch, aspen and pine among stumps and slash, fireweed blazing pink, raspberry and grass, a few seed trees left standing.",
    "taiga_farm": "Farms of the taiga's edge (the Angara's and the upper Lena's forest villages, the Sayan's foothills): hay and pasture with white-wrapped silage bales, barley and oats, potatoes, birches and rowans by the houses and along the field ditches, the forest close round.",
    "taiga_pine": "Pine taiga on the drier and thinner ground, sand and rock (the Angara's and the upper Lena's sandy terraces, the Selenga's and the Uda's sandy valleys, the Hulunbuir's and the Da Hinggan's sand pines): tall orange-barked Scots pine, more open than the spruce, a few birches and larches among them, over a floor of lingonberry, heather, crowberry and bilberry with pale reindeer lichen on the driest knolls, granite boulders.",
    "taiga_river": "Rivers and lake shores of the taiga (the Angara, the upper Lena, the Selenga's lower course, the Shilka, the Argun, the upper Amur and the Zeya): grey alder and willow thickets, birch, larch and spruce leaning over the water, reeds and sedge in the bays, beaver dams and lodges, logs washed up.",
    "taklamakan_edge": "The Lop basin's and the Kumtag's rim and the Tarim's last dry channels (the Lop Nur's old shores, the Konqi's and the Tarim's ends round Lop and Ruoqiang, the Turpan and Hami basins' sandy edges): sand heaped into cones round pink tamarisks two to five metres high, nitraria hummocks, dead grey Euphrates poplars standing where the rivers moved away, a living one here and there, reed and camelthorn in the damp hollows.",
    "taklamakan_erg": "The sand seas of the Lop and the Qaidam (the Kumtag's dune ranges and its feathered dunes south of the Lop Nur, Dunhuang's Mingsha Shan, the Qaidam's dune fields): dune chains and star dunes of grey-buff sand to the horizon, the heart of them utterly bare, a dead poplar trunk or a tamarisk cone at a dune's foot near the old river beds.",
    "tarim_tugai": "The poplar forests of the desert rivers (the Tarim's and the Konqi's lower reaches, the Ejin river's poplar forest round Ejin Banner, the Shule's and Dunhuang's oasis edges, the Qaidam's rivers): wide-crowned turanga poplars, gnarled and often half dead, gold in October, standing in sand and grey silt among pink tamarisk thickets, camelthorn and liquorice, reed in the old channels.",
    "tian_shan_spruce": "Schrenk's spruce forest of the eastern Tian Shan (the Bogda's north slopes above Ürümqi and Tianchi, the Barkol and the Karlik ranges; about 1500-2700 m): tall, very narrow, near-black spruce spires packed on the north-facing slopes, a few aspens and rowans, juniper and wild rose in the gaps, flowery meadow between the stands, the sunny slopes bare grass.",
    "tian_shan_steppe": "The foothill and montane steppe of the eastern Tian Shan (the Bogda's, the Barkol's and the Karlik's foothills, the Turpan basin's northern rim): feather grass and fescue, wormwood on the stony ground, tall pale tussocks of chiy grass in the flats, Caragana and wild rose bushes, juniper creeping on the higher slopes.",
    "tibetan_wet_meadow": "The wet sedge meadows and bogs of the Tibetan plateau, the Qilian and Mongolia (the Yellow River's and the Changjiang's source lakes and marshes, Zoige's peat bogs, the Qilian's spring lines, the Khangai's and the Darkhad's wet valleys, Tuva's lake shores): tussocks and hummocks of Kobresia sedge in standing water, green against the bare plain, pools, frost mounds.",
    "xinjiang_oasis_farm": "The oases of the Turpan, Hami and Lop basins and the Qaidam (Turpan's and Toksun's karez and grape country, Hami's melon fields, Ruoqiang, Dunhuang, Golmud's and Delingha's fields): cotton and wheat, maize, walls of tall poplars round every field and along every road, willows and Russian olive by the canals, apricot, walnut and jujube round the mud-brick villages.",
    "tibetan_steppe": "The alpine steppe of the Tibetan plateau and its northern rim (the Changtang's south and east, the lake basins of Nam Tso and Siling Tso, the Qilian's and the Qinghai Lake's dry high plains, the Yellow River's source basin; about 3500-5200 m): a thin, gold-brown sward of purple feather grass and Moorcroft's sedge, short and wiry, cushion plants on the gravel, bare stony ground between, salt-rimmed turquoise lakes, wild asses and antelope; a prayer-flag cairn on the rise.",
    "tibetan_meadow": "The Kobresia meadows of the Tibetan plateau's wetter south and east (the Nyainqêntanglha's slopes, Nagqu's and Yushu's grazing, Golog and the upper Yellow River, the Qilian's high slopes, the Himalaya's northern foot; about 3700-5200 m): a close, lawn-short turf of sedge one to four centimetres high, grazed by yaks, the turf broken into blocks and pedestals where it is overgrazed, dwarf rhododendron, juniper and shrubby cinquefoil on the slopes, yak-hair tents in summer.",
    "tibetan_alpine_desert": "The alpine desert of the northern Tibetan plateau and the Kunlun (the Changtang's north, the Hoh Xil, the Arka Tagh, the Qaidam's and the Qilian's highest rims; about 4800-5400 m): bare grey and red gravel plains and frost-shattered hills, a cushion plant or a tuft of needle grass every few metres, salt lakes and dry pans, no people.",
    "tibet_barley_farm": "The farms of Tibet's and Qinghai's valleys (the Yarlung Tsangpo's from Shigatse to Tsetang, the Lhasa river's, the Huangshui's round Xining, Rebkong's, Guide's and Yushu's, Chamdo's): fields of highland barley and winter wheat, rape bright yellow in July (the mustard), potatoes, rows of poplars and willows along the channels and the roads, stone-walled villages with prayer flags on every roof.",
    "yarlung_steppe": "The arid valley steppe of the Yarlung Tsangpo and its tributaries (from Shigatse to Lhasa and Tsetang; about 3500-4600 m): Sophora shrubs (shown by the Caragana) and grey wormwood bushes on gravel terraces, feather grass and Pennisetum tufts, sand blown into dunes along the river's braided bed.",
    "himalayan_subtropical_forest": "The subtropical broadleaf forest of the eastern Himalaya's lower hills (Sikkim's and Darjeeling's lower slopes, Bhutan's southern foothills, Arunachal's lower valleys, the Garo, Khasi and Jaintia hills' slopes): Schima and chestnut oak (shown by the evergreen oak) with sal in the valleys, chir pine on the dry ridges, alder by the streams, bamboo, wild ginger, Lantana and ferns below.",
    "chir_pine_forest": "Chir pine forest on the dry slopes of the eastern Himalaya's foothills (Darjeeling's and Sikkim's drier valleys, Bhutan's Punakha, Wangdue and Trongsa valleys; about 500-2000 m): tall pines with long drooping needles in bunches of three and thick, deeply plated bark, standing open on the dry slopes, a floor of slippery fallen needles and grass burnt most springs, Lantana and wild rose below, oak in the cooler gullies.",
    "himalayan_oak_forest": "The oak and rhododendron forest of the eastern Himalaya's middle hills (about 1500-3300 m: Darjeeling's, Sikkim's and Bhutan's slopes, Arunachal's and the Northern Triangle's ridges, the Gaoligong's, the Hengduan's and the Qinling's oak belts): dark evergreen oaks (the evergreen oak) hung with moss and ferns, tree rhododendrons crimson from March to May, maples, a few conifers, bamboo, ferns and moss on the ground.",
    "himalayan_fir_birch": "The eastern Himalaya's subalpine forest and treeline (about 3300-4000 m: Sikkim's Yumthang and Dzongri, Bhutan's high passes, Arunachal's Sela): silver fir (Abies spectabilis, the silver fir's picture) and Himalayan birch with its peeling pinkish-white bark, tree rhododendrons, then a belt of rhododendron and juniper scrub as the trees give out; flowers and tall herbs in the glades.",
    "himalayan_alpine_meadow": "The eastern Himalaya's alpine meadows (about 3500-4800 m: Sikkim's and Bhutan's yak pastures, the Jomolhari's foot, Arunachal's and the Northern Triangle's high valleys): short turf of sedge, grass and flowers, primulas and gentians, knee-high rhododendron and juniper scrub on the slopes, boulders and moraine, yak herders' stone huts, prayer flags on the passes.",
    "himalayan_high_scree": "The eastern Himalaya's highest ground below the ice (about 4800-5800 m: Kangchenjunga's, Jomolhari's, Gangkhar Puensum's and Namcha Barwa's moraines): grey moraine and scree, a few cushion plants and woolly saussureas in the lee of the stones, the noble rhubarb's pale towers on the Sikkimese and Bhutanese slopes, snow beds and glaciers, stone cairns and prayer flags at the passes.",
    "himalayan_terrace_farm": "The terraced farms of the eastern Himalaya's middle hills (Darjeeling's and Sikkim's slopes, Bhutan's valleys round Paro, Thimphu and Punakha, Arunachal's lower valleys): terraces stepped up every slope, rice in the monsoon on the lower ones, maize and millet above, wheat and mustard in winter, alder and chir pine on the edges, bamboo and banana round the houses, a peepal and its stone platform where the path rests.",
    "himalayan_torrent": "The rivers of the eastern Himalaya and the Hengduan's and western China's gorges (the Teesta and the Rangeet, Bhutan's Manas, Sankosh and Wang, the Siang and the Subansiri, the Minjiang's and the Dadu's gorges): grey glacier water roaring over boulders, alder and willow on the banks, sea buckthorn higher up, suspension bridges, cobble bars.",
    "sal_forest": "The sal forests of the Himalaya's foot and the hills south of it (the Duars' and the Terai's forest from Mahananda to Manas, Buxa, Jaldapara and Gorumara, the Garo hills' sal, Bangladesh's Madhupur tract): tall straight sal trees, the new leaves copper in spring, with Terminalia and other dry tropical trees, Lantana and climbers beneath, sal leaves deep on the ground.",
    "terai_grassland": "The tall grasslands of the Duars and the Brahmaputra's flood plain (the Jaldapara, Gorumara, Manas, Kaziranga and Pobitora, Dibru-Saikhowa, Orang): elephant grass and kans grass over head height, plumed white in autumn, burnt in spring, silk-cotton trees, khair and Indian rosewood (the kapok, the gum arabic tree and the robinia) on the river islands, sal and semi-evergreen forest at the edge.",
    "bengal_farm": "The rice country of Bengal and the Ganges and Brahmaputra delta (West Bengal's south and north, Bangladesh, the Sylhet's haor plains): flooded paddies to the horizon, two or three crops a year, jute in summer, mustard in winter, every village a dark island of coconut, areca, palmyra and banana, mango, bamboo and ponds.",
    "bengal_river": "The great rivers of the deltas and the plains (the Padma, the Hooghly, the Jamuna's and the Brahmaputra's chars and Majuli, the Meghna, the Mekong between Laos and Thailand, the Red River below Hanoi): shifting sand and silt islands under kans grass, tamarisk scrub and reed, bamboo and areca villages on the higher banks, boats.",
    "bengal_village_grove": "The homestead groves and village land of the deltas and the great valleys (West Bengal, Bangladesh, the Brahmaputra's Assam valley, the Red River delta's villages): a dark wall of coconut, areca and palmyra palms, mango, jackfruit and bamboo round every house and pond, water hyacinth on the ponds, grass on the bunds.",
    "marsh_india": "The marshes, haors and beels of the plains and valleys (Sylhet's and Sunamganj's haors, Assam's beels, Manipur's Loktak with its floating mats, the Indawgyi's shore, the Mekong's and northern Thailand's swamps and lakes): shallow lakes and swamps with reeds, wild rice and water hyacinth, babul and jamun (the gum arabic tree and the mango) on the bunds, kans grass on the edges.",
    "indian_coast": "The sandy coasts of the Bay of Bengal's head (the Sundarbans' sea face, Kuakata, Cox's Bazar's long beach, the islands of the Meghna's mouth): wide sand beaches with goat's-foot creeper and dune grass, casuarina and coconut planted along the shore, palmyra palms behind, fishing boats drawn up.",
    "indian_river": "The rivers of the plains of Bengal and Myanmar (the Teesta, the Torsa and the Sankosh on the Duars' plain, the Irrawaddy and the Chindwin, the Sittaung): wide sand banks and islands under kans grass and tamarisk, Indian rosewood, babul and arjun (the robinia, the gum arabic tree and the peepal) along the banks, ghats, temples and pagodas at the towns.",
    "hamun_reedbed": "Reedbeds and marshes of the desert rivers' ends and the dry country's lakes (the Junggar's and the Ulungur's lake shores, the Qaidam's marshes, the Ejin river's lakes, Ningxia's Sha Hu, the Gobi's and the Valley of the Lakes' reedy lakes): walls of reed and reedmace in the shallows, pink tamarisk thickets and Euphrates poplars on the higher ground, wet salty mud between.",
    "hemlock_fir_forest": "The hemlock, fir and spruce forest of the eastern Himalaya, the Hengduan and western China's high mountains (about 2600-4000 m: Bhutan's and Arunachal's cool belt, south-east Tibet's Nyingchi and Pemako, the Salween's and the Mekong's walls, the Gaoligong, Meili and Haba, Gongga's and the Qionglai's slopes, Jiuzhaigou's, Taibai Shan's and Shennongjia's tops, the Hoang Lien Son's Fansipan): hemlock (the western hemlock's pictures) lower down, then fir and spruce (the silver fir and the spruce), larch on the screes, tree rhododendrons of a dozen kinds below them, arrow bamboo, mossy logs and beard lichen.",
    "hengduan_dry_valley": "The hot dry valleys at the bottom of the Hengduan's and the Yunnan plateau's gorges (the Salween's, the Mekong's and the Jinsha's floors, Yuanmou's and Panzhihua's basins, the Red River's valley at Yuanjiang, the Minjiang's dry valley round Wenchuan): sun-baked slopes of grey-green thorny scrub, Sophora and wormwood (the Caragana and the wormwood), Themeda and Heteropogon grass, prickly pear run wild, a pine or an oak on the shaded side; the river fast far below.",
    "tropical_stream": "Streams and rivers of the wet hills (the north-east's and Myanmar's hill rivers, northern Laos', Vietnam's and northern Thailand's streams, Hainan's and Luzon's torrents): clear water over boulders and gravel, a gallery of figs, wild mango and Terminalia leaning over (the rain forest tree and the dry tropical tree), wild banana and bamboo thickets on the banks, Pandanus and canes in the wet, ferns on the rocks.",
    "jhum_regrowth": "Shifting-cultivation fallows of the wet hills (jhum in the north-east, taungya in Myanmar's hills, the swiddens of northern Laos, Vietnam and Hainan): the slopes cleared and burnt in turn and left to grow back, a patchwork of bamboo thickets, tall lalang and elephant grass, young softwood trees and wild banana, a few big trees left standing, charred stumps and logs.",
    "khasi_pine_forest": "The pine forest of the north-east's, Myanmar's and northern Indochina's uplands (Meghalaya's Khasi pine round Shillong, the Naga and Manipur hills, the Chin hills, the Shan plateau, the hills of Yunnan's south, northern Laos and Vietnam's north-west, about 1000-2200 m): Khasi pine (Pinus kesiya, the Benguet pine is the same tree), tall and straight with long drooping needles, standing open over lalang and Themeda grass burnt most dry seasons, oaks and chestnuts (the evergreen oak) in the gullies, rhododendron on the higher ridges.",
    "indaing_forest": "The dry dipterocarp forest of Myanmar's and northern Thailand's plains and low hills (the dry zone's rim, the Chindwin's and the Shan foothills' laterite, Chiang Rai's and Phayao's basins, the Mekong's terraces): an open forest of in (Dipterocarpus tuberculatus, its huge leaves shown by the teak) and Shoreas (shown by the sal), twelve to twenty metres high, burnt through every dry season, grass and cycads beneath, laterite showing.",
    "irrawaddy_moist_forest": "The moist deciduous forest of the teak country (Myanmar's Bago Yoma and the Chindwin's and the Irrawaddy's hills, northern Thailand's and Laos' valleys along the Mekong and its tributaries): teak at its natural height over pyinkado (ironwood), padauk and Terminalia (the dry tropical tree), with bamboo filling the lower storey, the forest bare and brown for a few weeks before the monsoon, elephant tracks and logs.",
    "irrawaddy_rice_farm": "The rice country of Myanmar's and the Mekong's plains (the Chindwin's and the Irrawaddy's valleys, Rakhine's coastal plains, Chiang Rai's and Phayao's basins, the Mekong's plain round Vientiane): paddy to the horizon, bunded and flooded in the monsoon, gold by November, villages under coconut, toddy palm, mango and bamboo, rain trees along the roads, a pagoda's or a wat's spire in every village; grass on the bunds.",
    "northeast_hill_forest": "The tropical semi-evergreen forest of the north-east's, Myanmar's and northern Indochina's hills (Mizoram, Manipur and Tripura, the Chin and Kachin hills' lower slopes, the Karen hills, Xishuangbanna's valleys, northern Laos' and the Annamites' lower slopes): a tall uneven canopy of dipterocarps (Xishuangbanna's Parashorea and Myanmar's hollong and garjan), the rain forest's and the dry tropical trees, the pale trunks of silk-cotton on the ridges, wild banana and huge clumps of bamboo in every gap, canes, wild ginger, ferns.",
    "bay_rainforest": "The evergreen rain forest of the Bay of Bengal's eastern shore and of northern Luzon (Rakhine's coastal ranges, the Myanmar coast's offshore islands, Luzon's northern Sierra Madre and the Babuyan and Batanes islands): giant dipterocarps forty metres and more over a closed canopy, the rain forest trees below them, canes and climbing bamboo, Pandanus on the wet ground, buttress roots, the light green and dim.",
    "delta_swamp_forest": "Freshwater swamp forest of the wet tropics' deltas (the last swamp woods of Rakhine's and the Red River's deltas, northern Luzon's river swamps): trees standing in black water much of the year, Barringtonia (the rain forest tree), cajuput (the paperbark), Pandanus thickets and sugar palms, nipa toward the sea, ferns and sedges.",
    "tropical_island_coast": "The tropical coasts of the box's south (Rakhine's shore, Hainan's south and west, northern Luzon's and the Batanes' beaches, Pratas' coral sand): white or golden sand, beach morning glory and spinifex grass on the upper beach, Pandanus with its stilt roots, casuarinas and Barringtonia, coconut palms leaning seaward, driftwood and dead coral.",
    "wet_tropic_mangrove": "The tall mangroves of the wet coasts (Rakhine's and the Myanmar coast's, northern Luzon's river mouths): stilt-rooted Rhizophora and Bruguiera fifteen to twenty-five metres high, Avicennia on the seaward edge, nipa palm along the creeks, mudskippers on the black mud.",
    # Japan's
    "reed_marsh": "A lowland marsh of Japan, Korea and China (the reedbeds of Poyang, Dongting and Taihu, the Huai's lakes, Baiyangdian, Yunnan's Dian and Erhai shores, Japan's and Korea's river marshes): tall reed beds with sedge, cattail and ogi grass (the susuki), alder and willow standing in the wet.",
    "tidal_reed_flat": "Tidal marsh on the mud flats of the Yellow Sea, the East China Sea and southern Japan (Korea's west and south coasts, the Changjiang's and Hangzhou Bay's flats, Jiangsu's and Shanghai's shore, the Ariake Sea and the Inland Sea, the Pearl and Red rivers' mouths): reed beds and sedge over grey mud, glasswort and sea aster on the open flats, driftwood on the tide line; a little mangrove in the far south.",
    "ryukyu_mangrove": "The low mangroves of the box's subtropical coasts (the Ryukyus' river mouths, Hainan's Dongzhai Gang, the Leizhou peninsula, Guangxi's Shankou and Beihai, Fujian's Zhangjiang estuary, Taiwan's Tamsui, Vietnam's Ha Long and Hai Phong shores): Kandelia, Bruguiera and Rhizophora a few metres high on stilt roots over the tidal mud, pandanus at the landward edge, reeds where the water freshens.",
    "ryukyu_limestone": "Raised coral limestone of the southern islands and coasts (the Ryukyus, Kenting and Hengchun on Taiwan's southern tip, the Batanes): a jagged grey karst of pinnacles and pavements with cycads thick in the cracks, pandanus, banyans rooting over the rock, a few pines and stunted evergreen oaks, sedge and susuki.",
    "korean_coast": "The shores of Korea and of the Shandong and Liaodong peninsulas (Korea's west and south coasts, Qingdao's, Yantai's and Weihai's bays, Dalian's): groves of black pine on the dunes and headlands, red pine behind, azalea and kudzu on the slopes, sedge and reeds on the sand and the edge of the flats, paddies on the reclaimed land, granite boulders and driftwood.",
    "manchurian_meadow_steppe": "Meadow steppe of the Manchurian plain (the Songnen plain round Daqing and Qiqihar, the Horqin's grassy edge, the Liao's upper plain): needlegrass, Leymus and sedge with forbs, grazed, with a lone elm (shown by the zelkova's pictures) and willows by the water.",
    "manchurian_forest_meadow": "Forest meadow of the Manchurian plains, the Amur's and the Khanka lowland (the Songhua's and the Nen's plains, the Zeya-Bureya plain, the Sanjiang plain's rises, Khanka's shore): open groves of mongolian oak and Daurian and white birch (shown by the white birch's pictures) in tall meadow of reedgrass, sedge and Miscanthus, bright with lilies, peonies and iris in summer, willow and alder along the wet hollows.",
    "manchurian_farm": "Farmland of Manchuria, the Amur and the Primorye (the Songhua's and the Liao's plains, the Sanjiang plain, the Zeya-Bureya plain, Khanka's lowland): maize and soybeans (shown by the wheat's pictures) to the horizon, wheat, paddies where Korean settlers brought rice, hay, and long windbreaks of poplar and willow (the willow's pictures), with larch and birch.",
    "manchurian_marsh": "A marsh of the Manchurian, Amur and Inner Mongolian lowlands (Lake Khanka, the Sanjiang plain, Zhalong on the Songnen plain, the Amur's and the Zeya's backwaters, Hulun Nuur's and Dalai Nur's shores): reed and sedge to the horizon with cattail, tussock sedge and cotton grass, willow and alder thickets, a larch bog on the higher ground.",
    "manchurian_river": "A river of Manchuria and the Amur (the Amur and the Ussuri, the Songhua and the Nen, the Mudan, the Yalu and the Tumen, the Khingan's rivers): willow and chosenia on the gravel bars, alder, elm and ash (shown by the zelkova's pictures) on the banks, white birch, reed and sedge meadows, log jams.",
    "manchurian_mixed_forest": "The Korean pine and broadleaf forest of Manchuria, Changbai, the Lesser Khingan and the Ussuri: Korean pine, a broad dark crown over the canopy, with mongolian oak, Amur lime, maples (the maple's pictures), ash and elm (the zelkova), Manchurian fir (the Sakhalin fir) and spruce, Olga and Dahurian larch (the Japanese larch), white birch in the gaps, a little red pine on the Changbai foothills' dry ridges; azalea and rhododendron beneath, ferns and tall herbs, fallen trunks.",
    "manchurian_spruce_fir": "Dark spruce-fir taiga of the Changbai, the Lesser Khingan's tops and the Sikhote-Alin and Bureya uplands: Yezo (Ayan) spruce and white-barked fir (shown by the Sakhalin fir's pictures), Ermans birch and Olga larch, a few Korean pines lower down, a deep carpet of moss, bilberry and ferns, and fallen trunks everywhere.",
    "changbai_birch_belt": "The Ermans birch belt at the top of the forest on Changbai (Paektu), the Sikhote-Alin and the Okhotsk side's ranges: crooked birches and a last larch and spruce over tall grass and flowers, golden rhododendron in the open.",
    "snow_country_satoyama": "The farm woods of the Sea of Japan's western lowlands (the San'in coast from Tottori to Izumo and Hagi): konara coppice and sugi plantations on the hills behind the villages, red pine on the dry ridges, tabunoki and evergreen oak near the coast, alder in the wet hollows, bamboo by the farmhouses, dwarf bamboo, azalea and kudzu at the edges.",
    "snow_country_paddy": "Rice country of the San'in (the Izumo, Yonago and Tottori plains): paddies almost to the exclusion of all else, a few hay and buckwheat fields, rows of alder along the levees, windbreak groves round the farmhouses, drying racks hung with sheaves after the harvest, a shrine gate and a stone lantern at the edge of the village.",
    "snow_forest_mosaic": "Forest of the Chugoku mountains' snowy north side (where a metre or two of snow lies all winter): plantations of sugi, konara and mizunara coppice, beech, hinoki and maples, the stems of the broadleaves bowed at the foot by creeping snow, a dense mat of dwarf bamboo beneath.",
    "snow_beech_forest": "Beech forest of the Chugoku mountains' snowy side (Daisen, Hyonosen, Osorakan): almost pure buna, the trunks smooth and pale grey, bowed at the foot by creeping snow, over a dense wall of dwarf bamboo; a little mizunara, maples, cherry and natural sugi on the ridges.",
    "subalpine_fir_forest": "Subalpine conifer forest of Shikoku's and Kyushu's highest mountains (Ishizuchi, Tsurugi and the Kuju and Sobo tops' upper slopes): shirabiso and momi firs (the Veitch fir) with tohi spruce and kometsuga, Ermans birch in the gaps, grey waves of standing dead firs where the wind opens the canopy and young ones come up beneath, shakunage, dwarf bamboo, bilberry and deep moss.",
    "high_crags": "Bare rocky ground high in the mountains: the cinder slopes, lava and crater rims of Aso, Kuju, Unzen, Kirishima and Daisen, Ishizuchi's crags and Paektu's rim, with a few crooked larch and Ermans birch at the tree line, shakunage and cliff azaleas in the lee of the rocks, alpine flowers, sedge and susuki in the cinders, snow in the gullies.",
    "mountain_moor": "A mountain moor (Kuju's Tadewara and Bogatsuru, Aso's and Daisen's wet hollows, Paektu's and Changbai's mires): a level sphagnum mire with pools, sheets of cotton sedge and sedge, day lilies and skunk cabbage, bog bilberry and dwarf heath shrubs, ringed by spruce, larch and white birch.",
    "volcanic_waste": "The raw ground of Kyushu's live volcanoes (Sakurajima, Unzen, Kirishima, Aso): fields of blocky lava and ash, scattered black pine and the pioneer alder on the older flows, Kirishima azalea, susuki and itadori in the cinders.",
    "pacific_paddy_farm": "Farmland of Japan's south-west (Kyushu's and Shikoku's plains, the Inland Sea's coast, the Chugoku's southern basins): rice paddies wall to wall on the plains and terraced up the valleys, barley and wheat after the rice, a little corn and vegetables, tea gardens on the terraces of Yame, Ureshino and Kagoshima; homestead groves of bamboo, sugi, zelkova and camphor round the farmhouses, alders on the levees, rice drying racks in autumn, a shrine gate or a stone lantern at the edge of a field.",
    "cool_forest_mosaic": "Forest of the lower mountain slopes of Kyushu, Shikoku and the Chugoku: planted sugi and hinoki in the valleys and on the slopes, and between the plantations the natural cool-temperate forest of konara and mizunara, beech, maples and momi fir, with dwarf bamboo, azalea and shakunage beneath.",
    "highland_farm": "Farms of the mountain basins and highlands of Kyushu, Shikoku and the Chugoku (Aso's and Kuju's grassy uplands, Hiruzen's plateau, Shikoku's mountain valleys): terraced paddies on the valley floors, buckwheat and vegetable fields, hay and pasture on the plateaus, larch windbreaks and birch along the lanes, drying racks in autumn, a roadside jizo and a shrine gate.",
}
# stands whose layers change here: Manchuria's Korean pine is drawn with its own pictures (the Japan pack showed it,
# sparingly, by the red pine's)
LAYERS_CHANGED = {
    "manchurian_mixed_forest": {"tree": [650, {"korean_pine": 1.8, "japanese_red_pine": 0.2, "mongolian_oak": 3.5, "japanese_maple": 1.2, "paper_birch": 1.2, "zelkova": 0.8, "japanese_larch": 1, "sakhalin_fir": 0.8, "yezo_spruce": 0.5, "japanese_alder": 0.3, "conifer_snag": 0.2}]},
    "manchurian_spruce_fir": {"tree": [800, {"yezo_spruce": 4.5, "sakhalin_fir": 3, "ermans_birch": 1.5, "japanese_larch": 0.8, "korean_pine": 0.4, "conifer_snag": 0.6}]},
}

# ---------------- the ecoregions ----------------
R = {}
FROM = {}   # the pack each entry's stands are read from, by stand
def region(plain, base=None, **more):
    return dict(dict(base or {}, plain=plain), **more)
# the other packs' stands that are swapped here: the Caspian's reed deltas and the Karakum's sands have no place in this
# box (the desert lakes' reedbeds and the Junggar's sands stand in); the Rann's salt is the box's salt flats; the
# mangroves of India's west are Bengal's Sundarbans; the Ganges plain's farms are the Duars' tea and rice
SWAP = {"caspian_reed_delta": "hamun_reedbed", "sand_desert": "junggar_desert", "rann_salt": "solonchak", "indian_mangrove": "sundarbans_mangrove",
        "gangetic_farm": "assam_farm"}
PACKS = {"me": ME, "sa": SA, "jp": JP}
def keep(name, pack, from_name=None, top=None, **changes):
    """Another pack's entry for an ecoregion, its stands swapped as SWAP says, its high steps from `top` metres dropped
    (Japan's mountains in this box are lower), then changed (a change to None drops it)."""
    entry = copy.deepcopy(PACKS[pack]["ecoregions"][from_name or name])
    assert "split" not in entry, name
    for ground, value in list(entry.items()):
        if isinstance(value, str):
            entry[ground] = SWAP.get(value, value)
        elif ground in ("open", "dense"):
            value[1] = SWAP.get(value[1], value[1])
        elif ground == "high":
            entry[ground] = [[step[0], SWAP.get(step[1], step[1])] + step[2:] for step in value if top is None or step[0] < top]
    for ground, value in changes.items():
        if value is None:
            entry.pop(ground, None)
        else:
            entry[ground] = value
    R[name] = entry
    FROM[name] = pack

# ---- the Altai, the Sayan, the Junggar, the Lop basin and the eastern Tian Shan: the Middle East's entries
keep("Altai alpine meadow and tundra", "me")
keep("Altai montane forest and forest steppe", "me")
keep("Sayan alpine meadows and tundra", "me")
keep("Sayan montane conifer forests", "me")
keep("South Siberian forest steppe", "me")
keep("Western Siberian hemiboreal forests", "me")
keep("Great Lakes Basin desert steppe", "me", swamp="tibetan_wet_meadow", sand="sandy_land_steppe", farm="mongolian_farm")
keep("Junggar Basin semi-desert", "me")
keep("Taklimakan desert", "me")
keep("Tian Shan montane conifer forests", "me")
# only the Middle East's eastern half (the central and eastern Tian Shan) is in this box: that half, unsplit
keep("Tian Shan montane steppe and meadows", "me", "Tian Shan montane steppe and meadows, the central and eastern Tian Shan")

# ---- Tibet, the Himalaya, the Hengduan, Bengal, Assam and Myanmar: South Asia's entries
for name in ("Central Tibetan Plateau alpine steppe", "North Tibetan Plateau-Kunlun Mountains alpine desert", "Tibetan Plateau alpine shrublands and meadows",
             "Yarlung Zanbo arid steppe", "Rock and Ice", "Qaidam Basin semi-desert", "Southeast Tibet shrublands and meadows",
             "Hengduan Mountains subalpine conifer forests", "Nujiang Langcang Gorge alpine conifer and mixed forests", "Northeast Himalayan subalpine conifer forests",
             "Eastern Himalayan alpine shrub and meadows", "Eastern Himalayan broadleaf forests", "Eastern Himalayan subalpine conifer forests",
             "Himalayan subtropical broadleaf forests", "Himalayan subtropical pine forests", "Brahmaputra Valley semi-evergreen forests",
             "Lower Gangetic Plains moist deciduous forests", "Meghalaya subtropical forests", "Sundarbans freshwater swamp forests", "Sundarbans mangroves",
             "Terai-Duar savanna and grasslands", "Chin Hills-Arakan Yoma montane forests", "Irrawaddy dry forests", "Irrawaddy moist deciduous forests",
             "Kayah-Karen montane rain forests", "Mizoram-Manipur-Kachin rain forests", "Myanmar Coast mangroves", "Myanmar coastal rain forests",
             "Northeast India-Myanmar pine forests", "Northern Triangle subtropical forests", "Northern Triangle temperate forests"):
    keep(name, "sa")
# northern Indochina's subtropical forest runs east from South Asia's box (98 E) to Guangxi: west of 98 E South Asia's
# entry, east of it the Yunnan and Laos hills' own: the semi-evergreen forest in the valleys, the montane evergreen
# forest from 900 m, Khasi pine where the trees are few, hemlock and fir on the Hoang Lien Son
R["Northern Indochina subtropical forests"] = {"split": {"lon": 98.0, "west": "Northern Indochina subtropical forests, Myanmar's Shan and Kachin hills",
                                                         "east": "Northern Indochina subtropical forests, Yunnan's south, Laos and Vietnam's north"}}
keep("Northern Indochina subtropical forests, Myanmar's Shan and Kachin hills", "sa", "Northern Indochina subtropical forests")
indochina = {"creek": "tropical_stream", "swamp": "marsh_india", "salt": "solonchak", "sand": "bengal_river", "farm": "indochina_hill_farm", "rock": "karst_tower",
             "open": [0.3, "jhum_regrowth"]}
R["Northern Indochina subtropical forests, Yunnan's south, Laos and Vietnam's north"] = region("northeast_hill_forest", indochina, open=[0.25, "khasi_pine_forest"],
    high=[[900, "indochina_montane_forest"], [2600, "hemlock_fir_forest"]])
FROM["Northern Indochina subtropical forests, Yunnan's south, Laos and Vietnam's north"] = "new"

# ---- Korea, Manchuria, the Ussuri and Japan's west: Japan's entries
for name in ("Central Korean deciduous forests", "Southern Korea evergreen forests", "Changbai Mountains mixed forests", "Ussuri broadleaf and mixed forests",
             "Suiphun-Khanka meadows and forest meadows", "Nansei Islands subtropical evergreen forests", "Nihonkai evergreen forests"):
    keep(name, "jp")
keep("Northeast China Plain deciduous forests", "jp", sand="sandy_land_steppe", salt="solonchak")
keep("Okhotsk-Manchurian taiga", "jp", farm="manchurian_farm")
R["Manchurian mixed forests"] = copy.deepcopy(JP["ecoregions"]["Manchurian mixed forests"])
keep("Manchurian mixed forests, Manchuria", "jp")
keep("Manchurian mixed forests, northern Korea", "jp")
# Japan's ecoregions split at 35.3, 37 and 37.5 N: only their southern halves are in this box (west of 135 E), so those
# halves, unsplit, without the high steps above the box's mountains (2000 m)
keep("Nihonkai montane deciduous forests", "jp", "Nihonkai montane deciduous forests, south", top=2000)
keep("Taiheiyo evergreen forests", "jp", "Taiheiyo evergreen forests, the south-west", top=2000)
keep("Taiheiyo montane deciduous forests", "jp", "Taiheiyo montane deciduous forests, south and centre", top=2000)

# ---- Siberia's edge, Transbaikalia, Dauria and the Amur
taiga = {"creek": "taiga_river", "swamp": "taiga_bog", "farm": "taiga_farm", "sand": "taiga_pine", "salt": "solonchak", "ice": "ice_cap", "rock": "high_asia_scree"}
R["East Siberian taiga"] = region("dahurian_larch_forest", taiga, open=[0.3, "taiga_clearing"], dense=[0.75, "sayan_dark_taiga"], high=[[1200, "goltsy_dwarf_pine"]])
R["Trans-Baikal conifer forests"] = region("dahurian_larch_forest", taiga, open=[0.25, "mongolian_meadow_steppe"], dense=[0.7, "sayan_dark_taiga"], farm="mongolian_farm",
    high=[[1700, "altai_treeline"], [2200, "altai_tundra"]])
R["Trans-Baikal Bald Mountain tundra"] = region("dahurian_larch_forest", taiga, open=[0.3, "taiga_clearing"], high=[[1000, "goltsy_dwarf_pine"], [1700, "altai_tundra"]])
R["Da Hinggan-Dzhagdy Mountains conifer forests"] = region("dahurian_larch_forest", taiga, open=[0.3, "taiga_clearing"], farm="manchurian_farm", high=[[1100, "goltsy_dwarf_pine"]])
amur = {"creek": "manchurian_river", "swamp": "manchurian_marsh", "farm": "manchurian_farm", "salt": "solonchak", "sand": "taiga_pine"}
R["Amur meadow steppe"] = region("manchurian_forest_meadow", amur, dense=[0.5, "dahurian_larch_forest"])

# ---- Mongolia and Tuva
mongolia = {"creek": "mountain_river_ca", "swamp": "tibetan_wet_meadow", "farm": "mongolian_farm", "sand": "sandy_land_steppe", "salt": "solonchak", "ice": "ice_cap",
            "rock": "high_asia_scree"}
R["Selenge-Orkhon forest steppe"] = region("mongolian_meadow_steppe", mongolia, dense=[0.25, "altai_larch_forest"], high=[[2300, "khangai_mountain_meadow"]])
R["Daurian forest steppe"] = region("mongolian_meadow_steppe", mongolia, dense=[0.25, "dahurian_larch_forest"], swamp="manchurian_marsh")
R["Khangai Mountains alpine meadow"] = region("khangai_mountain_meadow", mongolia, dense=[0.15, "altai_larch_forest"], high=[[2900, "altai_tundra"], [3500, "high_asia_scree"]])
R["Khangai Mountains conifer forests"] = region("altai_larch_forest", mongolia, open=[0.2, "khangai_mountain_meadow"], high=[[2300, "altai_treeline"]])
R["Sayan Intermontane steppe"] = region("altai_mountain_steppe", mongolia, dense=[0.35, "altai_larch_forest"], farm="siberian_farm")
# the Mongolian plateau's grassland runs from Mongolia's middle to the Manchurian plain: the typical steppe west of
# 116.5 E (eastern Mongolia, Xilin Gol, Ulanqab), the meadow steppe east of it (Hulunbuir's east, the Khingan's feet,
# the Horqin's grassy edge), birch groves where the trees are many, the Daqing Shan's and the Yin Shan's pine and oak high up
R["Mongolian-Manchurian grassland"] = {"split": {"lon": 116.5, "west": "Mongolian-Manchurian grassland, the typical steppe",
                                                 "east": "Mongolian-Manchurian grassland, the meadow steppe"}}
grassland = dict(mongolia, swamp="manchurian_marsh", high=[[1600, "north_china_pine_oak", 0.15]])
R["Mongolian-Manchurian grassland, the typical steppe"] = region("mongolian_typical_steppe", grassland, dense=[0.2, "siberian_birch_forest"])
R["Mongolian-Manchurian grassland, the meadow steppe"] = region("mongolian_meadow_steppe", grassland, dense=[0.2, "siberian_birch_forest"], creek="manchurian_river")
R["Nenjiang River grassland"] = region("manchurian_meadow_steppe", amur, sand="sandy_land_steppe")

# ---- the Gobi, the Alashan, the Ordos and the Qilian
gobi = {"creek": "mountain_river_ca", "swamp": "hamun_reedbed", "farm": "mongolian_farm", "sand": "gobi_sand_sea", "salt": "solonchak", "ice": "ice_cap",
        "rock": "gobi_gravel_desert"}
R["Gobi Lakes Valley desert steppe"] = region("gobi_desert_steppe", gobi, high=[[2100, "altai_mountain_steppe"], [3000, "altai_tundra"]])
R["Eastern Gobi desert steppe"] = region("gobi_desert_steppe", gobi)
R["Alashan Plateau semi-desert"] = region("gobi_gravel_desert", gobi, creek="tarim_tugai", farm="hetao_farm", high=[[1800, "gobi_desert_steppe"], [2700, "tibetan_steppe"]])
R["Helanshan montane conifer forests"] = region("gobi_desert_steppe", gobi, creek="north_china_river", farm="hetao_farm",
    high=[[1600, "ordos_steppe"], [2000, "north_china_pine_oak", 0.1], [2400, "qilian_spruce_forest", 0.1]])
R["Ordos Plateau steppe"] = {"split": {"lat": 37.8, "north": "Ordos Plateau steppe, the Ordos", "south": "Ordos Plateau steppe, the loess's northern rim"}}
ordos = dict(gobi, creek="north_china_river", sand="sandy_land_steppe", rock="north_china_hill_scrub")
R["Ordos Plateau steppe, the Ordos"] = region("ordos_steppe", ordos, farm="hetao_farm")
R["Ordos Plateau steppe, the loess's northern rim"] = region("loess_steppe", ordos, farm="loess_terrace_farm")
qilian = {"creek": "mountain_river_ca", "swamp": "tibetan_wet_meadow", "farm": "tibet_barley_farm", "sand": "tibetan_alpine_desert", "salt": "solonchak", "ice": "ice_cap",
          "rock": "high_asia_scree"}
R["Qilian Mountains subalpine meadows"] = region("gobi_desert_steppe", qilian, high=[[3000, "tibetan_steppe"], [3700, "tibetan_meadow"], [4500, "high_asia_scree"]])
R["Qilian Mountains conifer forests"] = region("qilian_spruce_forest", qilian, open=[0.15, "tibetan_meadow"], high=[[3400, "tibet_shrub_meadow"], [4300, "high_asia_scree"]])

# ---- the Loess Plateau, north China's mountains, the North China Plain and the Bohai
north = {"creek": "north_china_river", "swamp": "reed_marsh", "salt": "solonchak", "sand": "sandy_land_steppe", "rock": "north_china_hill_scrub", "farm": "loess_terrace_farm"}
# cut at 113 E, the Taihang's crest: the loess hills west, the Taihang's and the Yanshan's scrub and woods east
R["Central China Loess Plateau mixed forests"] = {"split": {"lon": 113.0, "west": "Central China Loess Plateau mixed forests, the loess",
                                                            "east": "Central China Loess Plateau mixed forests, the Taihang and the Yanshan"}}
north_high = [[1500, "north_china_pine_oak", 0.15], [1900, "north_china_larch_spruce", 0.2]]
R["Central China Loess Plateau mixed forests, the loess"] = region("loess_steppe", north, dense=[0.3, "north_china_pine_oak"], high=north_high)
R["Central China Loess Plateau mixed forests, the Taihang and the Yanshan"] = region("north_china_hill_scrub", north, dense=[0.3, "north_china_pine_oak"], high=north_high)
plain = dict(north, farm="north_china_plain_farm", salt="bohai_saline_meadow", coast="korean_coast", mangrove="tidal_reed_flat", sand="north_china_river")
R["Huang He Plain mixed forests"] = region("north_china_village_wood", plain, dense=[0.35, "north_china_pine_oak"],
    high=[[200, "north_china_hill_scrub"], [200, "north_china_pine_oak", 0.3]])
R["Bohai Sea saline meadow"] = region("bohai_saline_meadow", plain, coast="tidal_reed_flat", sand="bohai_saline_meadow")
R["Yellow Sea saline meadow"] = region("bohai_saline_meadow", plain, coast="tidal_reed_flat", sand="bohai_saline_meadow", farm="changjiang_rice_farm")

# ---- central China's mountains, the Sichuan Basin, Guizhou and western Sichuan
central = {"creek": "south_china_river", "swamp": "reed_marsh", "salt": "solonchak", "sand": "south_china_river", "rock": "south_china_crags", "farm": "south_china_hill_farm"}
R["Qin Ling Mountains deciduous forests"] = region("qinling_oak_forest", central, open=[0.3, "north_china_hill_scrub"], rock="north_china_hill_scrub",
    high=[[1800, "west_china_mixed_forest"], [2600, "hemlock_fir_forest"], [3300, "tibet_shrub_meadow"]])
R["Daba Mountains evergreen forests"] = region("central_china_mixed_forest", central, open=[0.3, "south_china_pine_hills"],
    high=[[1500, "qinling_oak_forest"], [2200, "west_china_mixed_forest"], [2900, "hemlock_fir_forest"]])
R["Sichuan Basin evergreen broadleaf forests"] = region("sichuan_linpan_wood", central, farm="sichuan_basin_farm", high=[[900, "central_china_mixed_forest"]])
R["Guizhou Plateau broadleaf and mixed forests"] = region("central_china_mixed_forest", central, open=[0.35, "karst_scrub"], rock="karst_tower",
    high=[[1700, "yunnan_pine_oak"]])
R["Qionglai-Minshan conifer forests"] = region("central_china_mixed_forest", central, creek="himalayan_torrent", swamp="tibetan_wet_meadow", sand="himalayan_torrent",
    rock="high_asia_scree", ice="ice_cap", farm="hengduan_farm",
    high=[[1600, "west_china_mixed_forest"], [2600, "hemlock_fir_forest"], [3700, "tibet_shrub_meadow"], [4700, "high_asia_scree"]])
# the Yunnan plateau: the hot dry valleys below 1300 m, the pine and oak woods above, the shrub meadow, or fir where the
# trees are many, from 2900 m, scree on the tops
R["Yunnan Plateau subtropical evergreen forests"] = region("hengduan_dry_valley", central, rock="karst_tower", ice="ice_cap", farm="yunnan_plateau_farm",
    high=[[1300, "yunnan_pine_oak"], [2900, "tibet_shrub_meadow"], [2900, "hemlock_fir_forest", 0.2], [4000, "high_asia_scree"]])

# ---- the south-east's hills, the Changjiang's plain and the south coast
south = dict(central, coast="south_china_coast", sand="south_china_coast", mangrove="ryukyu_mangrove", salt="tidal_reed_flat")
R["Jian Nan subtropical evergreen forests"] = region("south_china_evergreen_forest", south, open=[0.4, "south_china_pine_hills"],
    high=[[1000, "south_china_montane_forest"]])
R["Changjiang Plain evergreen forests"] = region("changjiang_village_wood", south, farm="changjiang_rice_farm", coast="tidal_reed_flat", mangrove="tidal_reed_flat",
    sand="south_china_river", salt="bohai_saline_meadow", dense=[0.45, "south_china_evergreen_forest"],
    high=[[100, "south_china_pine_hills"], [100, "south_china_evergreen_forest", 0.5], [800, "south_china_montane_forest"]])
R["South China-Vietnam subtropical evergreen forests"] = region("south_china_monsoon_forest", south, farm="south_china_lowland_farm", rock="karst_tower",
    open=[0.35, "south_china_pine_hills"], high=[[900, "south_china_montane_forest"]])
R["Northern Vietnam lowland rain forests"] = region("south_china_monsoon_forest", south, farm="south_china_lowland_farm", rock="karst_tower",
    open=[0.3, "jhum_regrowth"], high=[[900, "indochina_montane_forest"]])
R["Red River freshwater swamp forests"] = region("bengal_village_grove", south, farm="south_china_lowland_farm", rock="karst_tower", creek="bengal_river",
    swamp="delta_swamp_forest", dense=[0.5, "delta_swamp_forest"])
R["Indochina mangroves"] = region("ryukyu_mangrove", south, farm="south_china_lowland_farm", rock="karst_tower", creek="bengal_river", swamp="ryukyu_mangrove",
    open=[0.2, "bengal_village_grove"])

# ---- Hainan, Taiwan, northern Luzon and the islands
R["Hainan Island monsoon rain forests"] = region("hainan_rainforest", south, farm="hainan_farm", coast="tropical_island_coast", sand="tropical_island_coast",
    creek="tropical_stream", open=[0.35, "jhum_regrowth"], high=[[1000, "indochina_montane_forest"]])
R["Taiwan subtropical evergreen forests"] = region("south_china_evergreen_forest", south, farm="south_china_lowland_farm", open=[0.3, "south_china_pine_hills"],
    high=[[1500, "taiwan_cypress_cloud_forest"], [2500, "taiwan_hemlock_fir"], [3300, "taiwan_alpine_cane"]])
R["South Taiwan monsoon rain forests"] = region("hainan_rainforest", south, farm="south_china_lowland_farm", rock="ryukyu_limestone",
    open=[0.3, "south_china_pine_hills"])
luzon = {"creek": "tropical_stream", "swamp": "delta_swamp_forest", "coast": "tropical_island_coast", "sand": "tropical_island_coast", "mangrove": "wet_tropic_mangrove",
         "salt": "wet_tropic_mangrove", "farm": "south_china_lowland_farm", "rock": "ryukyu_limestone", "open": [0.3, "jhum_regrowth"]}
R["Luzon rain forests"] = region("bay_rainforest", luzon, high=[[900, "indochina_montane_forest"]])
R["Luzon montane rain forests"] = region("indochina_montane_forest", luzon, open=[0.3, "khasi_pine_forest"])
# a square kilometre of the map at 116.7 E, 20.7 N carries this name: Pratas (Dongsha), a coral atoll
R["Southern Annamites montane rain forests"] = region("tropical_island_coast", luzon)

# ---- northern Indochina
R["Central Indochina dry forests"] = region("indaing_forest", indochina, dense=[0.6, "irrawaddy_moist_forest"], farm="irrawaddy_rice_farm", open=None)
R["Northern Thailand-Laos moist deciduous forests"] = region("irrawaddy_moist_forest", indochina, high=[[900, "indochina_montane_forest"]])
R["Northern Khorat Plateau moist deciduous forests"] = region("irrawaddy_moist_forest", indochina, open=[0.3, "indaing_forest"], farm="irrawaddy_rice_farm",
    creek="bengal_river")
R["Luang Prabang montane rain forests"] = region("northeast_hill_forest", indochina, high=[[1000, "indochina_montane_forest"]])
R["Northern Annamites rain forests"] = region("northeast_hill_forest", indochina, high=[[900, "indochina_montane_forest"]])
for name in R:
    R[name] = {k: v for k, v in R[name].items() if v is not None}
    FROM.setdefault(name, "new")

# every ecoregion of the map, and nothing else but the halves of the splits
halves = {h for r in R.values() if "split" in r for h in list(r["split"].values())[1:]}
assert set(MAPPED) == set(R) - halves, (set(MAPPED) - set(R), set(R) - halves - set(MAPPED))

# the stands: the other packs' that the entries name (South Asia's own copy of a Middle East stand first, as it is
# already trimmed to Asia's south; Japan's for the entries read from Japan), then the new ones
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
source = {}
for name, r in R.items():
    for stand in named_in(r):
        if stand in NEW:
            continue
        pack = FROM[name]
        if (pack == "jp" and stand in JP["stands"]) or (stand in JP["stands"] and stand not in ME["stands"] and stand not in SA["stands"]):
            where = "jp"
        elif stand in SA["stands"]:
            where = "sa"
        elif stand in ME["stands"]:
            where = "me"
        else:
            where = "jp"
        assert stand in PACKS[where]["stands"], (name, stand)
        assert source.get(stand, where) == where, (stand, source.get(stand), where)
        source[stand] = where
S = {}
for stand in sorted(source, key=lambda s: ("me", "sa", "jp").index(source[s])):
    S[stand] = copy.deepcopy(PACKS[source[stand]]["stands"][stand])
    if stand in ABOUT:
        S[stand]["about"] = ABOUT[stand]
    for layer, row in LAYERS_CHANGED.get(stand, {}).items():
        S[stand][layer] = row
used_new = set().union(*(named_in(r) for r in R.values()))
for name, stand in NEW.items():
    assert name in used_new, name
    S[name] = stand
for name in ABOUT:
    assert name in S, name
for name in LAYERS_CHANGED:
    assert name in S, name

# where a kind grows: outside its box a stand's next kind takes its place (flora.gd)
LIMITS = {
    # the Middle East's and South Asia's that still cut something in this box
    "noble_rhubarb": {"east_of": 80.0, "south_of": 31.0},   # the Sikkim, Bhutan and Arunachal Himalaya
    "tamarisk": {"south_of": 51.0},
    "roadside_shrine": {"west_of": 88.7},   # India's strip in the box's south-west (Sikkim, Darjeeling, Jalpaiguri)
    "yurt": {"north_of": 36.8},   # Mongolia, Inner Mongolia, Tuva, Xinjiang, the Qaidam's herders
    "ovoo": {"north_of": 38.0},   # Mongolia, Inner Mongolia, Tuva and Buryatia, the Alashan
    "prayer_flags": {"west_of": 104.5, "south_of": 39.5},   # Tibet, Qinghai, the Hengduan, Bhutan and Sikkim, Gansu's Tibetan south
    "chorten": {"west_of": 104.5, "south_of": 39.5},
    "almond": {"south_of": 51.0},   # here the Siberian apricot, to Dauria and the Selenge
    "prickly_pear": {"south_of": 30.0},
    # Japan's that still cut something in this box
    "japanese_beech": {"north_of": 31.3, "south_of": 42.8, "east_of": 129.6},
    "momi_fir": {"north_of": 30.2, "south_of": 40.0, "east_of": 129.0},
    "veitch_fir": {"north_of": 33.6, "south_of": 41.3, "east_of": 132.5, "or_south_of": 25.5},   # Shikoku's tops, and Taiwan's fir
    "dwarf_siberian_pine": {"north_of": 35.42},
    "tundra_heath": {"north_of": 35.42},
    "paper_birch": {"north_of": 35.0},
    "japanese_larch": {"north_of": 34.5},
    "japanese_black_pine": {"south_of": 42.2},
    "konara_oak": {"south_of": 43.5},
    "kudzu": {"south_of": 43.0},
    "western_hemlock": {"south_of": 41.3},   # the Himalaya's, China's, Taiwan's and Japan's hemlocks
    "ryukyu_pine": {"south_of": 29.6},
    "fukugi": {"south_of": 28.6},
    "pandanus": {"south_of": 30.0},
    "mangrove": {"south_of": 31.5},
    "cycad": {"south_of": 31.8},
    "banyan": {"south_of": 30.6},
    "tree_fern": {"south_of": 31.5},
    "torii": {"east_of": 128.5, "north_of": 30.0},   # Japan's
    "stone_lantern": {"east_of": 128.5, "north_of": 30.0},
    "hasa_rack": {"east_of": 128.5, "north_of": 30.0},
    # new here: the warm south's trees and crops, and the north's
    "bamboo": {"south_of": 36.5},   # the Qinling's and the Huai's south, Korea's and Japan's south-west
    "windmill_palm": {"south_of": 34.5},
    "camphor_tree": {"south_of": 35.0},
    "evergreen_oak": {"south_of": 36.0},
    "masson_pine": {"south_of": 34.5},
    "chinese_tallow": {"south_of": 36.0},
    "sugi": {"south_of": 36.5},   # Japan's and Jeju's sugi, and China fir south of the Qinling
    "hinoki": {"south_of": 36.5},
    "korean_pine": {"north_of": 37.5},
    "coconut_palm": {"south_of": 26.0, "west_of": 100.0, "or_south_of": 22.6},   # Bengal's and Myanmar's villages; Hainan, the Leizhou and Taiwan's south
    "areca_palm": {"south_of": 27.5, "west_of": 100.0, "or_south_of": 24.6},
    "palmyra_palm": {"west_of": 100.5},
    "rubber_tree": {"south_of": 24.0},   # Xishuangbanna, Hainan, Laos' north, Myanmar
    "sugar_cane": {"south_of": 30.5},
    "banana": {"south_of": 27.0},
    "cassava": {"south_of": 26.0},
    "rice_terraces": {"south_of": 33.5},
    "rice_paddy": {"south_of": 48.5},
    "tea_rows": {"south_of": 35.5},
    "cotton": {"south_of": 43.5},
}
USED = {kind for s in S.values() for layer in ("tree", "shrub", "ground", "thing") for kind in s[layer][1]}
for kind in LIMITS:
    assert kind in USED or kind in ("tamarisk",), kind
LIMITS = {kind: box for kind, box in LIMITS.items() if kind in USED}

ABOUT_TEXT = open(os.path.join(HERE, 'about.txt')).read().strip()
data = {"format": 1, "about": ABOUT_TEXT}
data["layers"] = copy.deepcopy(SA["layers"])
tell = dict(SA["telling"])
tell["about"] = SA["telling"]["about"].replace(
    "(the glaciers of the Hindu Kush, the Pamir, the Karakoram, the Himalaya, the Kunlun and the Hengduan)",
    "(the glaciers of the eastern Himalaya, the Nyainqêntanglha, the Hengduan and Gongga, the Kunlun, the Qilian, the Bogda and the Altai)")
assert tell["about"] != SA["telling"]["about"]
data["telling"] = tell
floors = dict(SA["floors"])
floors["about"] = SA["floors"]["about"].split(" The colours are ")[0] + " The colours are Muse's reviewed ground samples where there is one (Gobi gravel, loess, the Tibetan steppe, the Taklamakan's sand, South-east Asia's red earth for Yunnan's and Laos' hill farms), the other packs' own for the stands brought from them, and the new stands' forest floors, Sichuan's purple soil, the south's red earth, the karst's grey and the coasts' sand picked to sit beside them."
data["floors"] = floors
scarce = {"about": ME["scarce"]["about"]}
scarce.update({kind: share for kind, share in ME["scarce"].items() if kind != "about" and kind in USED})
data["scarce"] = scarce   # only the kinds this pack has
data["patchiness"] = ME["patchiness"]
data["limits"] = LIMITS
data["creeks"] = ME["creeks"]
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
print("kinds:", " ".join(sorted(USED)))
