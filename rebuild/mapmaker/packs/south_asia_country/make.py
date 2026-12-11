"""Writes South Asia's what-grows-where table (game/data/maps/south_asia/country.json): run python3 make.py, then
check_country.py on the pack folder. Written by a helper on the Middle East's pattern, 2026-12-10. Much of this box is
also in the Middle East's (Afghanistan, Iran's east, Baluchistan, the Pamir and the Hindu Kush, the Tarim's south edge,
Tibet, the Karakoram and the Himalaya, Pakistan and India to the Western Ghats' south and Bengal): those stands and
entries are the Middle East's own, read from its country.json, with their descriptions trimmed to this box where they
named places outside it, and a few redrawn (Sistan's reedbeds and the eastern badlands with this box's own plants). The
peninsula's south, Sri Lanka, the Western Ghats' high sholas, the north-east's hills, Assam, Myanmar, the Andamans and
Nicobars, the Maldives, Aceh and the Hengduan corner are new. The reasoning is in about.txt and in each stand's about."""
import copy
import json
import os
HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, '..', '..', '..', 'game', 'data', 'maps')
OUT = os.path.join(GAME, 'south_asia', 'country.json')
ME = json.load(open(os.path.join(GAME, 'middle_east', 'country.json')))
MAPPED = [name for name in json.load(open(os.path.join(GAME, 'south_asia', 'map.json')))["country"]["ecoregions"] if name != "none"]
NEW = {}
def st(name, creeks, about, tree, shrub, ground, thing, floor, stones=None):
    d = {"creeks": creeks, "about": about, "tree": tree, "shrub": shrub, "ground": ground, "thing": thing}
    if stones: d["stones"] = stones
    d["floor"] = floor
    assert name not in NEW and name not in ME["stands"], name
    NEW[name] = d
E = [0, {}]
# ground colours: Muse's reviewed samples where there is one, as the Middle East uses them
# (2026-12-10-asia-ground-beaches-and-names-v2.md)
TIBET = "8d854e"       # the Tibetan plateau's alpine steppe
REGUR = "5a442f"       # the Deccan's black cotton soil, dry
LATERITE = "8d4f46"    # Kerala's laterite
DECCAN_BASALT = "8d8178"
MORAINE = "7a7572"     # the Khumbu's moraine
KAVIR = "d4d4d4"       # the Dasht-e Kavir's salt
SCREE = "6c6e72"
GRANITE = "6e6962"
# not reviewed samples, picked to sit beside them: the forest floors' leaf colours as the Middle East's tropical
# stands have them, the Myanmar dry zone's red-brown, the atolls' coral sand
JUNGLE_DARK = "4a3a2a"
JUNGLE = "5a4430"
DRY_ZONE = "9a6a4a"
CORAL_SAND = "e4dcc8"

# ---------------- the dry west: redrawn with this box's own plants ----------------
st("dry_badlands", "dry", "Clay and gypsum badlands of the box's dry west (the mud hills of the Makran coast and Hingol, the Kirthar's and the Sulaiman's foot, the Potohar's ravines and the Salt Range, the eroded foothills of Afghanistan and Iran's east): bare buff, grey and red clay cut into gullies and knife ridges, saltbush, ephedra and wormwood on the flats, a khejri or a Sodom's apple in a gully.",
   [2, {"khejri": 1, "gum_arabic": 0.5}, 0.0], [200, {"saltbush": 2, "ephedra": 1, "wormwood": 1, "calotropis": 0.6}, 0.04],
   [2500, {"dry_grass": 3, "desert_panicum": 1}, 0.06],
   [40, {"sandstone_buff_rock": 3, "sandstone_buff_ledge": 0.6, "limestone_floaters": 0.6}], ["clay", 1.0, "b8a07c"], [0.2, "c0a888"])
st("hamun_reedbed", "wet", "Reedbeds and marshes of the desert rivers' ends and the dry country's lakes (Sistan's Hamun lakes in a wet year and the Helmand's delta, the Hamun-i Lora and Mashkel's edges, the Amu Darya's backwaters, the Indus's dhands, the Khotan and Keriya rivers' sinks): walls of reed and reedmace in the shallows, pink tamarisk thickets and Euphrates poplars on the higher ground, wet salty mud between.",
   [30, {"turanga_poplar": 3, "tamarisk": 1, "river_willow": 0.6}, 0.02], [300, {"tamarisk_shrub": 3, "alhagi": 0.6}, 0.06],
   [30000, {"reeds": 8, "cattail": 2, "green_tussock": 0.6}, 0.75], [2, {"log_river": 1}], ["mud", 1.0, "4a4034"])

# ---------------- the peninsula's south and Sri Lanka ----------------
st("dry_evergreen_forest", "dry", "Tropical dry evergreen forest of Sri Lanka's dry zone and the Coromandel coast (Wilpattu, Yala, Minneriya and the Vanni, Point Calimere, Pondicherry's last groves): a low, dense, leathery-leaved forest ten to fifteen metres high of palu, weera and ebony (the dry tropical tree), satinwood and Ceylon oak, banyan and other figs on the rock outcrops, a thorny scrub of Carissa and Ziziphus (the Boscia) between, termite mounds, elephant paths, the ground bare and leaf-strewn.",
   [500, {"tropical_dry_tree": 6, "neem": 0.6, "indian_banyan": 0.4, "palmyra_palm": 0.3, "teak": 0.2}], [600, {"boscia_shrub": 2, "lantana": 1.5, "calotropis": 0.3}, 0.12],
   [6000, {"dry_grass": 3, "red_oat_grass": 1}, 0.15], [40, {"termite_cone": 1.5, "granite_boulder": 1, "granite_tor": 0.3, "log_dry": 1}], ["leaves", 0.8, "7a5a3a"], [0.15, GRANITE])
st("sri_lanka_tank_farm", "some", "Farms of Sri Lanka's dry zone and the Jaffna peninsula (round the old tanks of Anuradhapura and Polonnaruwa, Ampara's and Hambantota's paddies, Jaffna's palmyra country): rice paddies below the tank bunds, the tanks' still water and their dead trees, chena plots of millet and vegetables, palmyra palms in the north, coconut and mango round the villages, kumbuk (arjun, the peepal) on the tank edges, dry grass and scrub on the uncleared land. Indian banyans by the shrines and ponds. Rain trees (monkeypod) along the roads and frangipani (plumeria) by the temples and houses, near the towns only.",
   [30, {"palmyra_palm": 2, "coconut_palm": 1.5, "mango_tree": 1, "peepal": 0.6, "neem": 0.4, "dead_tree": 0.2, "indian_banyan": 0.4, "monkeypod": 0.3, "plumeria": 0.4}, 0.04],
   [40, {"lantana": 1, "calotropis": 0.4, "boscia_shrub": 0.4}, 0.03],
   [42000, {"rice_paddy": 5, "pearl_millet": 0.6, "dry_grass": 1, "green_tussock": 0.6}, 0.85],
   [0.6, {"roadside_shrine": 0.3, "termite_cone": 0.4}], ["mud", 0.7, "5a4a38"])
st("sri_lanka_rainforest", "wet", "The lowland rain forest of Sri Lanka's wet zone (Sinharaja, Kanneliya, Kottawa, the Knuckles' and Peak Wilderness' lower slopes): a closed canopy thirty to forty metres up of hora and the island's own dipterocarps, na (ironwood), doona and keena (the rain forest trees), Calophyllum and mesua, rattan and wild cardamom beneath, tree ferns in the gullies, leeches on the paths.",
   [600, {"dipterocarp": 2.5, "rainforest_canopy": 4, "rainforest_tree": 2, "mango_tree": 0.2}], [800, {"wild_ginger": 2, "rattan": 2, "tree_fern": 0.6, "bamboo": 0.3}, 0.2],
   [9000, {"sword_fern": 2, "green_tussock": 1, "bracken": 0.4}], [60, {"log_wet": 3, "granite_mossy": 1.5}], ["jungle", 1.0, JUNGLE_DARK])
st("shola_forest", "wet", "Shola, the stunted cloud forest of the high hills in the south (the Nilgiris, the Anamalais and the Palnis, Munnar's and Eravikulam's folds, Sri Lanka's Horton Plains, Pidurutalagala and the Knuckles; above about 1600 m in India, 1500 in Sri Lanka): small dense woods tucked into the hollows, gnarled evergreens ten to fifteen metres high (Syzygium, Michelia and laurels: the camphor tree and the rain forest tree), the Nilgiri rhododendron red in spring, trunks thick with moss and orchids, tree ferns by the streams, a sharp edge where the grassland begins.",
   [700, {"rainforest_tree": 3, "camphor_tree": 2, "rhododendron_tree": 2, "evergreen_oak": 1, "tree_fern": 0.4}], [700, {"rhododendron_scrub": 0.6, "wild_ginger": 1, "tree_fern": 1, "sasa": 1.5}, 0.15],
   [9000, {"sword_fern": 2, "green_tussock": 2, "bracken": 0.6}], [60, {"log_wet": 2, "granite_mossy": 2}], ["leaves", 1.0, "4a3a2a"])
st("shola_grassland", "some", "The high grassland round the sholas (the Nilgiris' and the Palnis' downs, Eravikulam's Nilgiri tahr country, Sri Lanka's Horton Plains and its patanas): rolling short grass and Themeda tussocks, gold and green, the shola woods dark in every fold, a rhododendron alone on the slope, Kurinji shrubs, and the planted wattle and eucalyptus run wild along the edges; mist most afternoons.",
   [10, {"rhododendron_tree": 2, "eucalyptus": 1.5, "wattle": 1.5, "rainforest_tree": 0.6}, 0.02], [400, {"rhododendron_scrub": 1, "wattle": 1, "sasa": 1, "bracken": 0.6}, 0.06],
   [30000, {"red_oat_grass": 3, "green_tussock": 4, "meadow_flowers": 0.6, "bracken": 0.6}, 0.55], [40, {"granite_boulder": 2, "granite_sheet": 1, "granite_mossy": 0.6}], ["grass", 0.9, "6a7044"], [0.25, GRANITE])
st("hill_tea_farm", "wet", "The tea estates of the southern hills (the Nilgiris, Munnar, Valparai and the Anamalais, the High Wavys, Sri Lanka's Nuwara Eliya, Dimbula, Uva and Kandy country): tea bushes kept waist-high and close, combed in lines along the contours over every slope, the shade trees above them grown to their full height (silver oak, shown by the eucalyptus, with planted eucalyptus and wattle), the workers' lines and a factory in the fold, shola and grass on the tops, cardamom and pepper below in the forest's shade.",
   [40, {"eucalyptus": 3, "wattle": 1, "rainforest_tree": 0.6, "camphor_tree": 0.3}, 0.04], [80, {"lantana": 0.6, "sasa": 0.4, "tree_fern": 0.2}, 0.03],
   [42000, {"tea_rows": 6, "green_tussock": 1, "red_oat_grass": 0.3, "banana": 0.2}, 0.85], [0.6, {"granite_boulder": 1, "roadside_shrine": 0.2}], ["crop", 0.8, LATERITE])
st("southwest_wet_farm", "wet", "The farms of the wet south-west (Kerala's lowland and midland, Kanyakumari, Sri Lanka's wet zone below the hills, the Andamans' valleys): rice paddies on the valley floors and the backwater polders, and on the laterite slopes the homestead gardens: coconut and areca, rubber in rows grown to its full height, jackfruit and mango, tapioca, banana and pepper vines, a tiled roof under every clump of palms; grass on the bunds and the cut-over hills. Indian banyans by the shrines and ponds. Rain trees (monkeypod) along the roads and frangipani (plumeria) by the temples and houses, near the towns only.",
   [60, {"coconut_palm": 4, "rubber_tree": 2, "areca_palm": 1.5, "mango_tree": 1, "rainforest_tree": 0.5, "indian_banyan": 0.2, "monkeypod": 0.4, "plumeria": 0.3}, 0.06], [80, {"bamboo": 0.6, "lantana": 0.6}, 0.03],
   [42000, {"rice_paddy": 4, "cassava": 1.5, "banana": 1.2, "green_tussock": 1, "red_oat_grass": 0.2}, 0.85], [0.6, {"laterite_block": 1, "roadside_shrine": 0.3}], ["mud", 0.7, LATERITE])
st("tropical_stream", "wet", "Streams and rivers of the wet hills (the Western Ghats' and Sri Lanka's monsoon torrents, the north-east's and Myanmar's hill rivers, the Andamans' and Aceh's streams): clear water over boulders and gravel, a gallery of figs, wild mango and Terminalia leaning over (the rain forest tree and the dry tropical tree), wild banana and bamboo thickets on the banks, Pandanus and canes in the wet, ferns on the rocks. An Indian banyan leans out over the water here and there.",
   [120, {"rainforest_tree": 2, "tropical_dry_tree": 1, "mango_tree": 0.4, "black_alder": 0.3, "indian_banyan": 0.2}, 0.05], [900, {"bamboo": 2, "pandanus": 0.6, "wild_ginger": 1, "rattan": 0.6}, 0.2],
   [10000, {"green_tussock": 3, "sword_fern": 1, "reeds": 0.6, "elephant_grass": 0.6}, 0.3], [120, {"granite_boulder": 3, "granite_mossy": 2, "log_river": 1}], ["grit", 0.8, "6a6660"], [0.45, GRANITE])

# ---------------- the north-east's hills and the Brahmaputra ----------------
st("northeast_hill_forest", "wet", "The tropical semi-evergreen forest of the north-east's hills and Myanmar's western and eastern ranges (Mizoram, Manipur and Tripura, the Barak valley, Nagaland's foothills, the Chin and Kachin hills' lower slopes, the Karen hills): a tall uneven canopy of hollong and garjan (the dipterocarps), gamhar, bonsum and Terminalia (the rain forest and dry tropical trees), the pale trunks of silk-cotton on the ridges, wild banana and huge clumps of bamboo in every gap (muli bamboo covers whole hillsides in Mizoram), canes, wild ginger, ferns.",
   [520, {"rainforest_canopy": 3, "dipterocarp": 1.5, "rainforest_tree": 2, "tropical_dry_tree": 1, "ceiba": 0.3, "sugar_palm": 0.3}], [900, {"bamboo": 4, "wild_ginger": 1.5, "rattan": 1, "tree_fern": 0.3}, 0.2],
   [9000, {"green_tussock": 2, "sword_fern": 1.5, "lalang": 0.6}], [50, {"log_wet": 3, "granite_mossy": 0.6}], ["jungle", 1.0, JUNGLE])
st("jhum_regrowth", "wet", "Shifting-cultivation fallows of the wet hills (jhum in the north-east, taungya in Myanmar's hills, ladang in Aceh): the slopes cleared and burnt in turn and left to grow back, a patchwork of bamboo thickets, tall lalang and elephant grass, young softwood trees and wild banana, a few big trees left standing, charred stumps and logs.",
   [40, {"rainforest_tree": 2, "tropical_dry_tree": 2, "ceiba": 0.4, "dead_tree": 0.3}, 0.05], [1200, {"bamboo": 4, "lantana": 1}, 0.25],
   [26000, {"lalang": 4, "elephant_grass": 2, "kans_grass": 1, "green_tussock": 1}, 0.6], [20, {"log_dry": 2, "log_wet": 1}], ["grass", 0.8, "6a7040"])
st("northeast_hill_farm", "wet", "Farms of the north-east's and Myanmar's hills (Nagaland's and Manipur's terraces, the Apatani valley's wet rice, the Chin hills, the Shan plateau's and the Karen hills' fields, Meghalaya's slopes): wet rice terraced into the valleys, jhum fields of upland rice, maize and millet on the burnt slopes, ginger, potatoes and pineapples, bamboo and banana round the stilt villages, lalang on the fallows.",
   [24, {"rainforest_tree": 1, "benguet_pine": 0.8, "mango_tree": 0.6, "areca_palm": 0.4, "evergreen_oak": 0.4}, 0.03], [60, {"bamboo": 1.5, "lantana": 0.4}, 0.03],
   [40000, {"rice_paddy": 2, "rice_terraces": 1.5, "corn": 1.5, "potato": 0.3, "lalang": 0.8, "green_tussock": 0.4}, 0.8], [1, {"granite_boulder": 1}], ["crop", 0.85, "7a5a40"])
st("ne_hill_grassland", "some", "The grass-covered hills of the north-east and Myanmar's west (the Khasi plateau round Shillong and Sohra, the Jaintia hills, the Dzükou valley's dwarf bamboo, the Chin hills' open ridges, the Shan plateau's grazing): rolling hills under lalang and Themeda, the dwarf bamboo's low green carpet in the high valleys, Khasi pine standing alone or in clumps, bare rock and red earth where the rain has stripped them.",
   [8, {"benguet_pine": 4, "evergreen_oak": 0.6, "rhododendron_tree": 0.4}, 0.02], [300, {"sasa": 3, "lantana": 0.6, "rhododendron_scrub": 0.3}, 0.06],
   [30000, {"lalang": 3, "red_oat_grass": 2, "green_tussock": 2, "meadow_flowers": 0.3}, 0.55], [30, {"sandstone_rock": 1, "granite_boulder": 1, "limestone_karren": 0.3}], ["grass", 0.8, "7a7040"], [0.2, "8a6a5a"])
st("khasi_pine_forest", "some", "The pine forest of the north-east's and Myanmar's uplands (Meghalaya's Khasi pine round Shillong, the Naga and Manipur hills, the Chin hills, the Shan plateau and the Karen hills, about 1000-2200 m): Khasi pine (Pinus kesiya, the Benguet pine is the same tree), tall and straight with long drooping needles, standing open over lalang and Themeda grass burnt most dry seasons, oaks and chestnuts (the evergreen oak) in the gullies, rhododendron on the higher ridges.",
   [320, {"benguet_pine": 8, "evergreen_oak": 1, "rhododendron_tree": 0.3, "conifer_snag": 0.2}, 0.1], [300, {"lantana": 0.6, "sasa": 0.6, "rhododendron_scrub": 0.3}, 0.06],
   [16000, {"lalang": 3, "red_oat_grass": 2, "green_tussock": 1}, 0.35], [40, {"log_conifer": 1.5, "granite_boulder": 1, "sandstone_rock": 0.6}], ["needles", 0.9, "7a5a3c"])
st("assam_valley_forest", "wet", "The semi-evergreen forest of the Brahmaputra and Barak valleys (Dehing Patkai's hollong forest, Kaziranga's and Nameri's woods, the Duars' and Manas' forest, Sylhet's and Cachar's last stands): tall hollong (a dipterocarp) and mekai, silk-cotton, gamari and Terminalia, sal on the higher terraces, canes, bamboo and wild banana below, the floor dark and wet.",
   [560, {"dipterocarp": 2.5, "rainforest_canopy": 2.5, "sal": 1.2, "ceiba": 0.5, "rainforest_tree": 1, "tropical_dry_tree": 0.6}], [800, {"bamboo": 2.5, "rattan": 1.2, "wild_ginger": 1.2}, 0.18],
   [10000, {"green_tussock": 2, "elephant_grass": 1, "sword_fern": 1}], [50, {"log_wet": 3, "log_river": 0.5}], ["jungle", 1.0, JUNGLE])
st("assam_farm", "wet", "Farms of the Brahmaputra and Barak valleys and of Sylhet (upper and lower Assam, the Duars, the Barak valley, Sylhet's and Moulvibazar's hills): rice paddies across the flood plain, mustard yellow in winter, jute in summer (shown by the rice), and the tea gardens on the higher ground: tea bushes kept waist-high and close under a thin canopy of tall shade trees (Albizia, shown by the rain tree, grown to its full height); areca, bamboo and banana round every village, grass on the bunds. Indian banyans by the shrines and ponds. Frangipani (plumeria) by the temples and houses, near the towns only.",
   [36, {"saman": 3, "areca_palm": 1.5, "mango_tree": 1, "coconut_palm": 0.5, "peepal": 0.3, "indian_banyan": 0.2, "plumeria": 0.2}, 0.04], [60, {"bamboo": 1.5, "lantana": 0.4}, 0.03],
   [44000, {"rice_paddy": 5, "tea_rows": 1.5, "mustard": 0.8, "banana": 0.2, "green_tussock": 0.6}, 0.85], [0.5, {"roadside_shrine": 0.2}], ["mud", 0.7, "4a4434"])

# ---------------- the eastern Himalaya's top, south-east Tibet and the Hengduan corner ----------------
st("hemlock_fir_forest", "wet", "The hemlock, fir and spruce forest of the eastern Himalaya and the Hengduan's gorges (about 2700-4000 m: Bhutan's and Arunachal's cool belt, Sela's and Bumdeling's slopes, south-east Tibet's Nyingchi and Pemako, the Salween's and the Mekong's walls, the Gaoligong and the Kachin peaks): Himalayan hemlock (the western hemlock's pictures) lower down, then east Himalayan fir and Likiang and Balfour spruce (the silver fir and the spruce), larch on the screes, tree rhododendrons of a dozen kinds below them, arrow bamboo, mossy logs and beard lichen.",
   [520, {"western_hemlock": 3, "silver_fir": 3, "norway_spruce": 1.5, "rhododendron_tree": 1.5, "siberian_larch": 0.3, "himalayan_birch": 0.4, "conifer_snag": 0.3}],
   [900, {"rhododendron_scrub": 2.5, "sasa": 2, "juniper_scrub": 0.3}, 0.15], [9000, {"green_tussock": 2, "sword_fern": 1, "alpine_meadow": 0.6}],
   [90, {"log_conifer": 3, "granite_mossy": 1.5, "talus": 0.6}], ["needles", 1.0, "4a3a2c"])
st("tibet_shrub_meadow", "some", "The shrub meadows of south-east Tibet and the Hengduan's high ground (Chamdo's and Nagqu's east, Riwoqê, the uplands over the Salween's and the Mekong's gorges, about 3800-4800 m): knee-high thickets of rhododendron, willow, shrubby cinquefoil and honeysuckle (the rhododendron scrub, the dwarf willow and the Caragana) on the shaded slopes, Kobresia turf and flowers on the sunny ones, Tibetan juniper on the dry spurs, yak herds and the herders' black tents, prayer flags at the passes.",
   [2, {"spanish_juniper": 1}, 0.0], [1200, {"rhododendron_scrub": 3, "arctic_willow": 2, "caragana": 1, "juniper_scrub": 1}, 0.2],
   [26000, {"tibetan_sedge": 4, "alpine_meadow": 3, "meadow_flowers": 1}, 0.5], [60, {"talus": 1.5, "moraine_rubble": 1, "granite_boulder": 0.6, "prayer_flags": 0.01}], ["grass", 0.8, "6a7044"], [0.2, MORAINE])
st("hengduan_dry_valley", "dry", "The hot dry valleys at the bottom of the Hengduan's gorges (the Salween's and the Mekong's floors below about 2500 m, the Yarlung's great bend's lower valleys): sun-baked slopes of grey-green thorny scrub, Sophora and wormwood (the Caragana and the wormwood), Themeda and Heteropogon grass, prickly pear run wild, a pine or an oak on the shaded side; the river grey-green and fast far below.",
   [6, {"benguet_pine": 1, "evergreen_oak": 1}, 0.01], [500, {"caragana": 3, "wormwood": 1.5, "prickly_pear": 0.6, "boscia_shrub": 0.6}, 0.08],
   [9000, {"red_oat_grass": 3, "dry_grass": 3, "kans_grass": 0.4}, 0.2], [80, {"talus": 2, "granite_boulder": 1.5, "limestone_floaters": 1}], ["grit", 0.8, "9a8466"], [0.4, "8a7a66"])
st("hengduan_farm", "some", "Farms of the Hengduan's valleys and south-east Tibet's lower valleys (Nyingchi's and Bomi's valleys, the Salween's and the Mekong's terraces, the Kachin border's high villages): small terraced fields of barley and wheat, maize lower down, potatoes and rape, walnut trees (shown by the sycamore) round the villages, poplars and willows by the water, prayer flags and white chortens over the Tibetan villages; grass on the field banks.",
   [24, {"sycamore": 2, "lombardy_poplar": 1.5, "river_willow": 1.5, "wild_apple": 0.6}, 0.04], [60, {"sea_buckthorn": 1, "caragana": 0.6, "dog_rose": 0.4}, 0.04],
   [40000, {"wheat": 3, "corn": 2, "potato": 0.6, "mustard": 0.8, "green_tussock": 0.6}, 0.8], [2, {"granite_boulder": 1, "prayer_flags": 0.2, "chorten": 0.1}], ["crop", 0.9, "7a6448"])

# ---------------- Myanmar ----------------
st("myanmar_dry_scrub", "dry", "The thorn scrub of Myanmar's dry zone (round Mandalay, Magway, Meiktila and Bagan, the Chindwin's lower valley, Mount Popa's foot): low open thorny woodland of sha (cutch, shown by the gum arabic tree), Ziziphus and Capparis bushes (the Boscia), tree euphorbias, toddy palms by the thousand standing over the red earth, grass and bare ground between, eroded gullies.",
   [80, {"gum_arabic": 3, "palmyra_palm": 2, "neem": 0.6, "candelabra_euphorbia": 0.6, "tropical_dry_tree": 0.6}, 0.04], [500, {"boscia_shrub": 2, "candelabra_euphorbia": 0.6, "calotropis": 1, "lantana": 0.6}, 0.08],
   [8000, {"dry_grass": 4, "red_oat_grass": 0.6}, 0.15], [12, {"termite_cone": 0.6, "sandstone_red_rock": 1, "log_arid": 0.6}], ["grit", 0.8, DRY_ZONE], [0.2, "a06a4a"])
st("indaing_forest", "dry", "Indaing, the dry dipterocarp forest of Myanmar's plains and low hills (the dry zone's rim, the Chindwin's and the Shan foothills' laterite, the Bago Yoma's dry side): an open forest of in (Dipterocarpus tuberculatus, its huge leaves shown by the teak) and ingyin and thitya (Shoreas, shown by the sal), twelve to twenty metres high, burnt through every dry season, grass and cycads beneath, laterite showing.",
   [300, {"sal": 4, "teak": 2.5, "tropical_dry_tree": 2, "dead_tree": 0.1}, 0.1], [300, {"cycad": 0.6, "bamboo": 1, "lantana": 0.6}, 0.06],
   [14000, {"dry_grass": 3, "lalang": 1.5, "red_oat_grass": 1}, 0.35], [30, {"laterite_block": 1.5, "termite_cone": 0.6, "log_dry": 1}], ["leaves", 0.8, "7a5a3a"])
st("irrawaddy_moist_forest", "some", "The moist deciduous forest of Myanmar's teak country (the Bago Yoma, the Chindwin's and the Irrawaddy's hills, the Sittaung's and the Thanlwin's foothills): teak at its natural height over pyinkado (ironwood), padauk and Terminalia (the dry tropical tree), with bamboo filling the lower storey, the forest bare and brown for a few weeks before the monsoon, elephant tracks and logs.",
   [460, {"teak": 5, "tropical_dry_tree": 2.5, "rainforest_tree": 0.6, "dipterocarp": 0.4}], [900, {"bamboo": 4, "lantana": 0.6, "wild_ginger": 0.3}, 0.18],
   [10000, {"green_tussock": 2, "dry_grass": 1.5, "lalang": 0.6}], [40, {"log_dry": 2, "termite_cone": 0.6}], ["leaves", 0.9, "6a5038"])
st("dry_zone_farm", "dry", "Farms of Myanmar's dry zone (Mandalay's, Sagaing's and Magway's plains, the Mu and Chindwin valleys): groundnut and sesame (shown by the pearl millet), pulses (the wheat), sorghum and cotton on the red and black soils, rice where the canals reach, toddy palms standing over every field, tamarind and neem round the villages, white pagodas on the rises; dry grass on the field edges. Indian banyans by the shrines and ponds. Rain trees (monkeypod) along the roads and frangipani (plumeria) by the temples and houses, near the towns only.",
   [24, {"palmyra_palm": 4, "neem": 1, "tropical_dry_tree": 1, "gum_arabic": 0.6, "mango_tree": 0.3, "indian_banyan": 0.2, "monkeypod": 0.3, "plumeria": 0.3}, 0.03], [40, {"calotropis": 1, "boscia_shrub": 0.6}, 0.02],
   [40000, {"pearl_millet": 2.5, "sorghum": 1.5, "wheat": 1, "cotton": 0.8, "rice_paddy": 1.5, "dry_grass": 0.8}, 0.8], [0.4, {"termite_cone": 1}], ["crop", 0.85, DRY_ZONE])
st("irrawaddy_rice_farm", "wet", "The rice country of Myanmar's plains and coast (the Irrawaddy delta, the Bago and Sittaung plains, the Kabaw and Chindwin's valleys, Rakhine's and Tanintharyi's coastal plains): paddy to the horizon, bunded and flooded in the monsoon, gold by November, villages under coconut, toddy palm, mango and bamboo, rain trees along the roads, a pagoda's white spire in every village; grass on the bunds. Indian banyans by the shrines and ponds. Frangipani (plumeria) by the temples and houses, near the towns only.",
   [30, {"coconut_palm": 1.5, "palmyra_palm": 1.5, "mango_tree": 1, "saman": 1, "peepal": 0.4, "indian_banyan": 0.2, "plumeria": 0.3}, 0.04], [50, {"bamboo": 1.5}, 0.03],
   [46000, {"rice_paddy": 7, "sugar_cane": 0.3, "green_tussock": 0.8}, 0.88], E, ["mud", 0.85, "4a4434"])
st("delta_swamp_forest", "wet", "Freshwater swamp forest of the wet tropics' deltas (the Irrawaddy delta's last swamp woods, Aceh's coastal peat swamps behind the mangrove): trees standing in black water much of the year, kanazo and Barringtonia (the rain forest tree), cajuput (the paperbark), Pandanus thickets and sugar palms, nipa toward the sea, ferns and sedges.",
   [300, {"rainforest_tree": 3, "paperbark": 2, "sugar_palm": 0.8, "dead_tree": 0.3}, 0.1], [600, {"pandanus": 3, "nipa_palm": 1, "rattan": 0.6}, 0.15],
   [16000, {"reeds": 2, "sword_fern": 2, "cattail": 1, "green_tussock": 1}, 0.4], [8, {"log_wet": 2}], ["mud", 1.0, "3a3028"])
st("wet_tropic_mangrove", "wet", "The tall mangroves of the wet coasts (the Irrawaddy delta's and Rakhine's, the Andamans' and Nicobars', Tanintharyi's and Aceh's, Sri Lanka's lagoons): stilt-rooted Rhizophora and Bruguiera fifteen to twenty-five metres high, Avicennia on the seaward edge, nipa palm along the creeks, mudskippers on the black mud.",
   [700, {"red_mangrove": 5, "mangrove": 2.5}, 0.2], [500, {"nipa_palm": 3, "mangrove": 1}, 0.1], [2000, {"samphire": 0.6, "cordgrass": 1}, 0.05],
   [6, {"log_river": 1, "driftwood": 1}], ["mud", 1.0, "3e3a30"])

# ---------------- the islands of the Bay and the Arabian Sea, and Aceh ----------------
st("bay_rainforest", "wet", "The evergreen rain forest of the Bay of Bengal's eastern shores (the Andaman Islands, Rakhine's and Tanintharyi's coastal ranges, the Myanmar coast's offshore islands): giant gurjan and other dipterocarps forty metres and more over a closed canopy, padauk and white chuglam (the rain forest trees), canes and climbing bamboo, Pandanus on the wet ground, buttress roots, the light green and dim.",
   [600, {"dipterocarp": 3, "rainforest_canopy": 3.5, "rainforest_tree": 2, "sugar_palm": 0.3}], [900, {"rattan": 2.5, "wild_ginger": 1.5, "bamboo": 1, "pandanus": 0.6, "tree_fern": 0.2}, 0.2],
   [8000, {"sword_fern": 2, "green_tussock": 1}], [60, {"log_wet": 3, "limestone_karren": 0.3, "granite_mossy": 0.6}], ["jungle", 1.0, JUNGLE_DARK])
st("nicobar_forest", "wet", "The forests of the Nicobar Islands (Great and Little Nicobar's rain forest, Car Nicobar's and Nancowry's grassland and coconut): a tall evergreen forest of the islands' own trees without the dipterocarps (the rain forest trees), Nicobar breadfruit, tree ferns and the Nicobar cycad, giant Pandanus, coconut along every shore.",
   [520, {"rainforest_canopy": 3, "rainforest_tree": 3, "coconut_palm": 0.6, "tree_fern": 0.4}], [800, {"pandanus": 3, "cycad": 0.6, "rattan": 1, "wild_ginger": 0.6}, 0.18],
   [8000, {"sword_fern": 2, "green_tussock": 1.5, "lalang": 0.4}], [40, {"log_wet": 2, "limestone_karren": 0.6}], ["jungle", 1.0, JUNGLE_DARK])
st("tropical_island_coast", "some", "The wet coasts' beaches (the Andamans' and Nicobars' coral beaches, the Maldives' and Lakshadweep's, the Rakhine and Tanintharyi shores, Aceh's west coast, Sri Lanka's east and south): white or golden sand, beach morning glory and spinifex grass on the upper beach, Pandanus with its stilt roots, casuarinas and Barringtonia, coconut palms leaning seaward, driftwood and dead coral.",
   [60, {"coconut_palm": 4, "casuarina": 2, "rainforest_tree": 0.4}, 0.03], [400, {"pandanus": 3, "lantana": 0.3}, 0.06],
   [5000, {"dune_grass": 3, "green_tussock": 1}, 0.05], [6, {"driftwood": 2, "limestone_karren": 0.6}], ["sand", 1.0, "e0d4b4"])
st("maldives_atoll", "some", "The coral islands of the Maldives and Lakshadweep: low flat islands a metre or two above the sea, white coral sand and rubble, a wall of coconut palms over a thicket of Scaevola, Pandanus and beach heliotrope (the Pandanus and the Lantana stand in), breadfruit and banyan in the villages, the lagoon on every side.",
   [260, {"coconut_palm": 7, "banyan": 0.4, "rainforest_tree": 0.6}, 0.05], [600, {"pandanus": 3, "lantana": 0.6}, 0.1],
   [6000, {"dune_grass": 2, "green_tussock": 2}, 0.1], [6, {"limestone_karren": 1.5, "driftwood": 1}], ["sand", 1.0, CORAL_SAND])
st("sumatra_rainforest", "wet", "The lowland rain forest of Sumatra's northern tip (the Leuser's lowland edge, Aceh's west coast hills, Ulu Masen): the tallest forest in the box, dipterocarps over fifty metres, figs and strangling vines, rattan and sugar palm, wild ginger and gingers beneath, hornbills calling; logged and burnt toward the coast.",
   [640, {"dipterocarp": 3, "rainforest_canopy": 3.5, "rainforest_tree": 2, "sugar_palm": 0.4}], [900, {"rattan": 2.5, "wild_ginger": 2, "bamboo": 0.4, "pandanus": 0.4}, 0.2],
   [8000, {"sword_fern": 2, "green_tussock": 1}], [60, {"log_wet": 3, "granite_mossy": 0.6}], ["jungle", 1.0, JUNGLE_DARK])
st("sumatra_montane_forest", "wet", "The mountain forest of the Leuser and Aceh's Bukit Barisan (above about 1000 m): oaks and chestnuts (the evergreen oak), laurels (the camphor tree), the trees getting lower and mossier upward, tree ferns, rhododendrons and pitcher plants in the cloud, heath and scrub on the highest ridges.",
   [600, {"evergreen_oak": 3, "camphor_tree": 2, "rainforest_tree": 2, "tree_fern": 0.6}], [700, {"tree_fern": 1, "rhododendron_scrub": 1, "rattan": 0.6, "wild_ginger": 0.6}, 0.15],
   [8000, {"sword_fern": 2, "green_tussock": 1.5}], [60, {"log_wet": 2, "granite_mossy": 2}], ["leaves", 1.0, "4a3a2a"])
st("sumatra_pine_forest", "some", "The tropical pine forest of the Gayo and Alas highlands (round Takengon and Lake Laut Tawar, Blangkejeren): Sumatran pine (Pinus merkusii, shown by the Benguet pine), the one pine whose wild range crosses the equator, in open stands over lalang grass, much of it burnt and grazed, coffee and the forest's oaks in the valleys.",
   [280, {"benguet_pine": 8, "evergreen_oak": 0.6, "conifer_snag": 0.2}, 0.1], [200, {"lantana": 0.6, "tree_fern": 0.2}, 0.04],
   [18000, {"lalang": 5, "green_tussock": 1.5, "red_oat_grass": 0.5}, 0.4], [30, {"log_conifer": 1, "granite_boulder": 1}], ["needles", 0.9, "7a5a3c"])
st("aceh_farm", "wet", "Farms of Aceh (the north coast's rice plains round Banda Aceh, Pidie and Lhokseumawe, the west coast, the Gayo highlands): rice paddies on the coastal plain, coconut and areca, oil palm and rubber grown to their full height on the low hills, banana, cassava and maize in the gardens, coffee in the highlands' forest shade (not drawn), lalang on the fallows.",
   [50, {"coconut_palm": 3, "oil_palm": 1.5, "rubber_tree": 1, "areca_palm": 1, "rainforest_tree": 0.4}, 0.05], [60, {"bamboo": 0.6}, 0.03],
   [42000, {"rice_paddy": 5, "cassava": 0.6, "banana": 0.6, "corn": 0.4, "lalang": 0.6, "green_tussock": 0.6}, 0.85], E, ["mud", 0.8, "4a4434"])

# bales and haystacks are few, and the one-to-so-many-hectares things, as the Middle East reckons them; only the new
# stands: the Middle East's stands read below already have them reckoned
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

# ---------------- the Middle East's stands: their descriptions trimmed to this box ----------------
ABOUT = {
    "arabian_date_oasis": "The date-palm oases of Baluchistan, the Makran and Sindh (Panjgur's and Turbat's palm groves, Iranshahr, Saravan and Chabahar's hinterland, Khairpur's date gardens): a dense forest of tall date palms over walled plots of lucerne, wheat and vegetables, water channels and reeds, the desert beginning at the last wall.",
    "arabian_wadi": "The dry rivers of Baluchistan, the Makran and Iran's Baluchestan (the Hingol, the Dasht and the Kech, the Porali, the Bampur and the Sarbaz): a ribbon of acacias (the gum arabic tree and the umbrella thorn, three to six metres high), jujube and Salvadora (the desert date and the Boscia), Sodom's apple and Panicum tussocks along a dry bed of sand and cobbles; a few date palms by a well.",
    "clay_desert": "The clay and gravel desert of the Karakum's southern edge (Turkmenistan's south by the Afghan and Iranian borders, the Murghab's and the Tejen's lower plains): bare grey-buff takyr clay and gravel, sparse wormwood, saltwort and black saxaul bushes far apart.",
    "ephemeral_steppe": "The loess foothills of the dry north-west (the Kopet Dag's foot, the Paropamisus' and the Band-i Turkestan's northern slopes, Herat's, Badghis' and Faryab's hills, the Amu Darya's southern foothills round Mazar and Kunduz, Tajikistan's south): a sward of bulbous bluegrass and desert sedge green and full of tulips in April, burnt straw-yellow by June, wormwood and camelthorn on the grazed ground, wild barley, a lone pistachio or almond on the hills.",
    "gobi_desert_steppe": "The desert steppe of the Qaidam's rim and the Kunlun's and the Altun's northern foot: short Stipa needle grass and onion tufts on grey gravel, wormwood and Caragana bushes, ephedra, Nitraria hummocks round the salt lakes; a herders' ger far off, a cairn of stones and scarves on the rise.",
    "gulf_coast": "The shores of the Arabian Sea's dry north (the Makran's beaches from Chabahar to Gwadar, Ormara and Sonmiani, the Las Bela coast): pale shelly sand, low dunes with salt grass, glasswort on the flats behind, driftwood and fishing boats drawn up, a mangrove creek in the khors.",
    "gulf_sabkha": "The coastal salt flats of the Makran and Las Bela (behind Gwadar's and Pasni's bays, the Hingol's and the Hab's mouths, Iran's Baluchestan coast): a dead flat salt crust over dark wet mud that looks solid and is not, the white crust broken and puckered, glasswort and saltwort on the low hummocks round the edge.",
    "high_asia_scree": "The high scree and moraine of the box's ranges (the Pamir's, the Hindu Kush's, the Karakoram's, the Kunlun's and the Himalaya's upper slopes below the ice): grey and brown rubble, moraine ridges and boulder fans, a cushion plant or a tuft in the lee of a stone, snow beds, cairns on the passes.",
    "ice_cap": "The glaciers and ice fields (the Karakoram's Baltoro, Siachen, Biafo and Hispar, the Hindu Kush's and the Pamir's ice, the Himalaya's from Nanga Parbat to Namcha Barwa, the Kunlun's ice caps, the Hengduan's and Nyainqêntanglha's glaciers): snow and ice, a few dirty snow banks, moraine where the ice ends.",
    "indian_coast": "The sandy coasts of the subcontinent (the Konkan's and Gujarat's beaches, the Coromandel coast, Puri's and the Sundarbans' sea face, Cox's Bazar, Sri Lanka's north and west, Karachi's beaches): wide sand beaches with goat's-foot creeper and dune grass, casuarina and coconut planted along the shore, palmyra palms behind, fishing boats drawn up.",
    "indian_river": "The rivers of the plains (the Indus, the Ganges and the Yamuna, the Chambal, the Narmada, the Godavari and the Krishna, the Mahanadi, Sri Lanka's Mahaweli, the Irrawaddy and the Chindwin): wide sand banks and islands under kans grass and tamarisk, Indian rosewood, babul and arjun (the robinia, the gum arabic tree and the peepal) along the banks, ghats, temples and pagodas at the towns.",
    "jailoo": "The high summer pastures of the Pamir's and the Hindu Kush's valleys (the Wakhan's and the Little Pamir's meadows, the Alai's southern edge, Badakhshan's and Chitral's high grazing; about 2500-3600 m): a smooth, rolling sward of grass, sedge and flowers grazed by sheep, goats and yaks, creeping juniper on the rocky slopes, the Kyrgyz herders' white yurts in the high Wakhan in summer, snow on the ridges above.",
    "mountain_river_ca": "The rivers of the Pamir, the Hindu Kush and the Karakoram (the Panj and the Wakhan river, the Kokcha, the Kunar, the Chitral, the Gilgit and the Hunza, the Shyok and the upper Indus): grey glacier water over boulders and braided gravel, sea buckthorn thickets orange with berries in autumn, willows and birch, poplar lower down, tamarisk on the bars.",
    "oasis_farm": "Irrigated farms of the Afghan, Iranian and Baluch oases and the karez villages (Herat, Farah and Lashkar Gah, Kandahar's Arghandab, Sistan round Zabol and Zaranj, Quetta's and Pishin's valleys, Balkh's and the Amu Darya's south bank): wheat and cotton, melons and sugar beet, pomegranate, apricot and almond gardens inside mud walls (the almond shows the apricot), mulberry, plane, poplar and Russian olive rows along the canals and the karez lines.",
    "red_sea_mangrove": "Mangrove of the dry coasts (the Makran's khors at Jiwani, Gwadar and Kalmat, Sonmiani's and Miani Hor's creeks, Iran's Gwatr bay): low grey mangroves (Avicennia marina) in a thin fringe on the mud of the bays and creek mouths, a few stilt-rooted Rhizophora, bare salt flats behind.",
    "sand_desert": "The sand deserts of the box's north-west corner (the Karakum's southern sands by the Turkmen and Afghan borders, the Dasht-i Leili and the sands south of the Amu Darya): ridged and hummocky grey-yellow sand held by white saxaul, small gnarled trees two to five metres high with drooping green twigs, and by the leafless switches of calligonum, ephedra and the odd pink tamarisk, sand sedge and three-awn grass in tufts between, the dune crests bare.",
    "saxaul_woodland": "Black saxaul woodland of the southern Karakum's and northern Afghanistan's damp hollows and old river beds (the Murghab's and the Tejen's old deltas, the Amu Darya's southern plain): grey-barked, crooked saxaul trees four to eight metres high, standing ten to thirty metres apart, their crowns of jointed green twigs hanging like a weeping willow's, over grey takyr clay and sand, saltwort and wormwood between.",
    "solonchak": "Salt flats and salt-crusted hollows (Tibet's and the Changtang's salt-lake shores, the Qaidam's and the Tarim's edges, Sambhar lake, the Pamir's and the Afghan basins' salty hollows, the lagoon salt pans of Sri Lanka, Tamil Nadu and Myanmar's coast): white crust and mud, glasswort and saltwort on the rims, tamarisk.",
    "terai_grassland": "The tall grasslands of the Terai, the Duars and the Brahmaputra's flood plain (Chitwan, Bardia and Shuklaphanta, Dudhwa, Corbett's chaurs, the Jaldapara, Manas, Kaziranga and Pobitora, Dibru-Saikhowa): elephant grass and kans grass over head height, plumed white in autumn, burnt in spring, silk-cotton trees, khair and Indian rosewood (the kapok, the gum arabic tree and the robinia) on the river islands, sal and semi-evergreen forest at the edge.",
    "thorn_cushion_steppe": "The thorn-cushion steppe of the high Irano-Turanian mountains (the Hindu Kush's and the Koh-i Baba's slopes, the Hazarajat's tops, the Sulaiman's and the Toba Kakar's crests, the Kopet Dag's and eastern Iran's ranges; about 2500-3800 m): spiny grey cushions of milk vetch and prickly thrift a hand to knee high (the cushion plant), wormwood and fescue between, a creeping juniper in a gully, bare scree.",
    "tian_shan_steppe": "The foothill and montane steppe of the Pamir-Alai's southern slopes and Badakhshan's lower valleys (Tajikistan's Khatlon hills, the Kokcha's and the Panj's terraces): feather grass and fescue, wormwood on the stony ground, tall pale tussocks of chiy grass in the flats, Caragana and wild rose bushes, juniper creeping on the higher slopes.",
    "tugai": "Tugai, the river forest of the desert rivers (the Amu Darya and the Panj, the Murghab, the Harirud, the Helmand, the Farah Rud and the Khash Rud): a green ribbon of Euphrates poplar (turanga), short-trunked and wide-crowned, gold in autumn, with willows and Russian olive, pink tamarisk thickets and their sand mounds, walls of reed, plume grass and liquorice, camelthorn on the dry banks, dead grey poplars where the water has gone.",
    "turan_cotton_farm": "The cotton country of the Amu Darya's and the Panj's plains (Afghanistan's Kunduz, Takhar and Balkh, Tajikistan's Vakhsh and Khatlon, Turkmenistan's Murghab and Tejen oases): cotton and winter wheat field after field, rice by the rivers, mulberry rows along every canal (shown by the wild apple), tall white and Lombardy poplars round the villages, apricot and walnut in the courtyards, the loess dust over everything.",
    "walnut_fruit_forest": "The walnut and fruit woods of the Pamir-Alai's and Badakhshan's middle slopes (Tajikistan's Darvaz and Khatlon ranges, the Kokcha's valleys): tall wild walnuts (shown by the sycamore's spreading crown), wild apple, maple, wild plum and pear in an open, sunlit wood, hawthorn and rose below, tall grass and flowers; walnut-gatherers' camps.",
    "xinjiang_oasis_farm": "The oases of the Tarim's south edge (Khotan, Keriya, Niya, Qiemo and Ruoqiang, the Kunlun's foot): cotton and wheat, maize, walls of tall poplars round every field and along every road, willows and Russian olive by the canals, apricot, walnut and jujube round the mud-brick villages.",
    "bengal_village_grove": "The homestead groves and village land of the deltas and the great valleys (West Bengal, Bangladesh, the Brahmaputra's Assam valley, the Irrawaddy delta): a dark wall of coconut, areca and palmyra palms, mango, jackfruit and bamboo round every house and pond, water hyacinth on the ponds, grass on the bunds.",
    "bengal_river": "The great rivers of the deltas and the Brahmaputra plain (the Padma, the Hooghly, the Jamuna's and the Brahmaputra's chars and Majuli, the Meghna, the Irrawaddy delta's channels): shifting sand and silt islands under kans grass, tamarisk scrub and reed, bamboo and areca villages on the higher chars, boats.",
    "marsh_india": "The jheels, haors and beels of the plains and valleys (Keoladeo, the Gangetic oxbows, Sylhet's and Sunamganj's haors, Assam's beels, Manipur's Loktak with its floating mats, Sri Lanka's villus, the Indawgyi's shore): shallow lakes and swamps with reeds, wild rice and water hyacinth, babul and jamun (the gum arabic tree and the mango) on the bunds, kans grass on the edges.",
    "coastal_palm_grove": "The coconut country of the wet coasts (the Konkan's, Goa's and Kanara's coastal strip, Kerala's backwaters, Sri Lanka's coconut triangle, the Lakshadweep, the Nicobars' villages): coconut palms by the thousand over red laterite and sand, areca and mango, cashew and jackfruit in the gardens, Lantana and grass between, the houses hidden under the trees.",
    "juniper_mountain_steppe": "The juniper woodland and mountain steppe of the Kopet Dag's eastern end and eastern Iran's ranges (Khorasan's hills by the Afghan border): Turkestan junipers standing far apart (the Spanish juniper's pictures), almond and wild pistachio, wormwood and grass, bare rock.",
    "juniper_archa_woodland": "The archa, the juniper woods of the Pamir-Alai's southern ranges and Badakhshan (about 1500-3200 m): Zarafshan and Turkestan junipers (the Spanish juniper's pictures), dark, gnarled and wind-cut, standing far apart on the dry stony slopes, low creeping juniper above them, wild rose, barberry and honeysuckle, steppe grass and wormwood between.",
    "pistachio_savanna": "Wild pistachio woodland (the Badghyz and the Karabil, the Kopet Dag's and Tajikistan's southern foothills, Afghanistan's north-west and north): pistachio trees four to eight metres high, many-stemmed, standing twenty to fifty metres apart over ephemeral grass and sedge, almond and wild rose in the gullies.",
    "persian_desert_plain": "The gravel plains and fans of the eastern Iranian plateau's desert basins (the Lut's eastern rim, Sistan, Afghanistan's Dasht-i Margo and Dasht-i Khash, the Helmand's plains): pale grey and brown gravel, wormwood and Zygophyllum bushes a few to the hectare, saxaul planted against the sand in lines near the towns, bare ridges of red and green rock.",
    "nubo_sindian_desert": "The hot deserts of Iran's Baluchestan, the Makran and Sindh's west (the Jaz Murian's eastern edge, the Makran coast's hinterland, Las Bela, the Kirthar's foot): gravel and silt plains with ghaf (khejri), acacias and jujube (shown by the desert date) far apart, Sodom's apple and Salvadora bushes, grass tufts; date gardens at every spring.",
    "kavir_salt": "The salt flats of Sistan, Afghanistan and Baluchistan (the Gowd-e Zereh, Sistan's dried Hamun beds, the Hamun-i Mashkel and the Hamun-i Lora, the Chagai's pans): dead flat white crust broken into plates over wet mud, glasswort and saltwort on the rims, tamarisk hummocks.",
}
for name, text in ABOUT.items():
    assert name in ME["stands"], name

# ---------------- the ecoregions ----------------
MER = ME["ecoregions"]
R = {}
def region(plain, base=None, **more):
    return dict(dict(base or {}, plain=plain), **more)
# the Middle East's stands that are redrawn here: Sistan's and the Tarim's reedbeds, the eastern badlands, Sistan's
# basin (the Lut itself is west of the box); the Black Sea's and the Caspian's shore has no place in this box
SWAP = {"caspian_reed_delta": "hamun_reedbed", "badlands": "dry_badlands", "lut_desert": "persian_desert_plain"}
DROP = {"pontic_coast"}
def keep(name, from_name=None, **changes):
    """The Middle East's entry for an ecoregion, its stands swapped as SWAP says, then changed (a change to None drops it)."""
    entry = copy.deepcopy(MER[from_name or name])
    assert "split" not in entry, name
    for ground, value in list(entry.items()):
        if isinstance(value, str):
            if value in DROP:
                del entry[ground]
            else:
                entry[ground] = SWAP.get(value, value)
        elif ground in ("open", "dense"):
            value[1] = SWAP.get(value[1], value[1])
        elif ground == "high":
            for step in value:
                step[1] = SWAP.get(step[1], step[1])
    for ground, value in changes.items():
        if value is None:
            entry.pop(ground, None)
        else:
            entry[ground] = value
    R[name] = entry

# ---- Afghanistan, Iran's east, Baluchistan and the Pamir: the Middle East's entries
inland = {"coast": None, "mangrove": None}
keep("Afghan Mountains semi-desert")
keep("Badghyz and Karabil semi-desert", **inland)
keep("Baluchistan xeric woodlands", salt="kavir_salt")
keep("Central Afghan Mountains xeric woodlands")
keep("Central Asian southern desert", **inland)
# the box holds the basins' eastern rim (Sistan, the Dasht-i Margo): gravel plains, not the Lut's yardangs
keep("Central Persian desert basins", **inland, high=[[1800, "afghan_mountain_steppe"], [2700, "thorn_cushion_steppe"]])
keep("Kopet Dag woodlands and forest steppe", **inland)
keep("Kuh Rud and Eastern Iran montane woodlands", **inland)
keep("Registan-North Pakistan sandy desert", **inland)
keep("South Iran Nubo-Sindian desert and semi-desert")
keep("Gissaro-Alai open woodlands")
keep("Ghorat-Hazarajat alpine meadow")
keep("Hindu Kush alpine meadow")
keep("East Afghan montane conifer forests")
keep("Sulaiman Range alpine meadows")
keep("Paropamisus xeric woodlands")
keep("Pamir alpine desert and tundra")

# ---- the Indus, the Thar and the plains: the Middle East's entries
keep("Aravalli west thorn scrub forests")
keep("Indus Valley desert")
keep("Thar desert")
keep("Rann of Kutch seasonal salt marsh")
# only the Middle East's eastern half (the Indus delta and Gujarat) is in this box: that half, unsplit
keep("Indus River Delta-Arabian Sea mangroves", "Indus River Delta-Arabian Sea mangroves, the Indus delta and Gujarat")
# as on the Middle East's map, 10 square km of the Indus delta's creeks near Karachi carry this name
keep("South China-Vietnam subtropical evergreen forests")
keep("Upper Gangetic Plains moist deciduous forests")
keep("Terai-Duar savanna and grasslands")
keep("Lower Gangetic Plains moist deciduous forests")
keep("Sundarbans freshwater swamp forests")
keep("Sundarbans mangroves")
keep("Godavari-Krishna mangroves")
keep("Orissa semi-evergreen forests")
# the Brahmaputra and Barak valleys: the village groves and rice, Kaziranga's grass where there are no trees, the
# hollong forest where they are thick, tea on the higher ground
keep("Brahmaputra Valley semi-evergreen forests", open=[0.12, "terai_grassland"], dense=[0.45, "assam_valley_forest"], farm="assam_farm", swamp="marsh_india",
     high=[[200, "assam_valley_forest", 0.3]])
# the Garo, Khasi and Jaintia hills: jhum fallows below, the Khasi plateau's grass, pine and sacred groves above 1000 m
keep("Meghalaya subtropical forests", open=[0.3, "jhum_regrowth"], farm="northeast_hill_farm", creek="tropical_stream",
     high=[[1000, "ne_hill_grassland"], [1000, "khasi_pine_forest", 0.2], [1000, "himalayan_subtropical_forest", 0.6]])

# ---- the Deccan, the Ghats and the south: the Middle East's entries, the south's own stands added
keep("Khathiar-Gir dry deciduous forests")
keep("Narmada Valley dry deciduous forests")
keep("Central Deccan Plateau dry deciduous forests")
R["Deccan thorn scrub forests"] = copy.deepcopy(MER["Deccan thorn scrub forests"])
keep("Deccan thorn scrub forests, the black-soil Deccan")
keep("Deccan thorn scrub forests, the red-soil south")
keep("South Deccan Plateau dry deciduous forests")
# the Coromandel's dry evergreen forest is Sri Lanka's dry zone forest
keep("East Deccan dry-evergreen forests", dense=[0.3, "dry_evergreen_forest"])
keep("East Deccan moist deciduous forests")
keep("North Deccan dry deciduous forests")
keep("Chhota-Nagpur dry deciduous forests")
# cut at 12.8 N, Kerala's northern end: the Konkan's and Kanara's farms north, Kerala's paddy and homestead gardens south
R["Malabar Coast moist forests"] = {"split": {"lat": 12.8, "north": "Malabar Coast moist forests, the Konkan and Kanara", "south": "Malabar Coast moist forests, Kerala"}}
keep("Malabar Coast moist forests, the Konkan and Kanara", "Malabar Coast moist forests")
keep("Malabar Coast moist forests, Kerala", "Malabar Coast moist forests", farm="southwest_wet_farm", creek="tropical_stream", swamp="marsh_india")
keep("North Western Ghats moist deciduous forests")
keep("North Western Ghats montane rain forests", creek="tropical_stream")
keep("South Western Ghats moist deciduous forests", farm="southwest_wet_farm", creek="tropical_stream")
# the Nilgiris, the Anamalais, the Palnis and Munnar: the shola woods and their grassland above about 1600 m, the tea estates
keep("South Western Ghats montane rain forests", farm="hill_tea_farm", creek="tropical_stream",
     high=[[1600, "shola_grassland"], [1600, "shola_forest", 0.35]])
atoll = {"sand": "tropical_island_coast", "coast": "tropical_island_coast", "mangrove": "wet_tropic_mangrove", "swamp": "wet_tropic_mangrove", "salt": "solonchak"}
R["Maldives-Lakshadweep-Chagos Archipelago tropical moist forests"] = region("maldives_atoll", atoll, dense=[0.45, "coastal_palm_grove"])

# ---- Sri Lanka
lanka = {"creek": "indian_river", "swamp": "marsh_india", "coast": "indian_coast", "sand": "indian_coast", "mangrove": "wet_tropic_mangrove", "salt": "solonchak"}
R["Sri Lanka dry-zone dry evergreen forests"] = region("dry_evergreen_forest", lanka, open=[0.25, "indian_thorn_scrub"], farm="sri_lanka_tank_farm", rock="deccan_plateau_rock")
R["Sri Lanka lowland rain forests"] = region("sri_lanka_rainforest", lanka, open=[0.35, "coastal_palm_grove"], farm="southwest_wet_farm", creek="tropical_stream",
    high=[[1100, "shola_forest", 0.3]])
R["Sri Lanka montane rain forests"] = region("shola_forest", lanka, open=[0.3, "shola_grassland"], farm="hill_tea_farm", creek="tropical_stream")

# ---- the Himalaya: the Middle East's entries; the east's hemlock belt put in from 2700-2800 m
keep("Northwestern Himalayan alpine shrub and meadows")
keep("Western Himalayan alpine shrub and meadows")
keep("Eastern Himalayan alpine shrub and meadows")
keep("Western Himalayan subalpine conifer forests")
R["Western Himalayan broadleaf forests"] = copy.deepcopy(MER["Western Himalayan broadleaf forests"])
keep("Western Himalayan broadleaf forests, Kashmir and Hazara")
keep("Western Himalayan broadleaf forests, Himachal, Uttarakhand and western Nepal")
keep("Himalayan subtropical pine forests")
keep("Himalayan subtropical broadleaf forests")
keep("Eastern Himalayan broadleaf forests",
     high=[[1500, "himalayan_oak_forest"], [2700, "hemlock_fir_forest"], [3300, "himalayan_fir_birch"], [3800, "himalayan_alpine_meadow"]])
keep("Eastern Himalayan subalpine conifer forests",
     high=[[2800, "hemlock_fir_forest"], [3400, "himalayan_fir_birch"], [3900, "himalayan_alpine_meadow"], [4800, "himalayan_high_scree"]])

# ---- Tibet, the Karakoram, the Kunlun and the Tarim's edge: the Middle East's entries
keep("Central Tibetan Plateau alpine steppe")
keep("North Tibetan Plateau-Kunlun Mountains alpine desert")
# in this box the region runs east to the Hengduan: spruce and fir in its wooded valleys
keep("Tibetan Plateau alpine shrublands and meadows", dense=[0.15, "hemlock_fir_forest"])
keep("Yarlung Zanbo arid steppe")
keep("Karakoram-West Tibetan Plateau alpine steppe")
keep("Rock and Ice")
keep("Qaidam Basin semi-desert")
keep("Taklimakan desert")
keep("Tarim Basin deciduous forests and steppe")
tibet = {"creek": "tibetan_wet_meadow", "swamp": "tibetan_wet_meadow", "salt": "solonchak", "ice": "ice_cap", "sand": "tibetan_alpine_desert", "farm": "tibet_barley_farm", "rock": "high_asia_scree"}
# two ecoregions that have no land on this map (they touch the box's north-east corner only in the source map)
R["Qilian Mountains subalpine meadows"] = region("tibetan_meadow", tibet)
R["Alashan Plateau semi-desert"] = region("gobi_desert_steppe", tibet)

# ---- south-east Tibet and the Hengduan corner
hengduan = {"creek": "himalayan_torrent", "swamp": "tibetan_wet_meadow", "salt": "solonchak", "ice": "ice_cap", "rock": "high_asia_scree", "sand": "himalayan_torrent", "farm": "hengduan_farm"}
R["Southeast Tibet shrublands and meadows"] = region("tibet_shrub_meadow", hengduan, dense=[0.2, "hemlock_fir_forest"], farm="tibet_barley_farm", high=[[4900, "high_asia_scree"]])
# the gorges: the hot dry valley floors, oak above 2000 m and conifers above 2800 m where the map has trees, the shrub meadow
# above the trees and where there are none, scree on the tops
gorges = [[2000, "himalayan_oak_forest", 0.3], [2800, "tibet_shrub_meadow"], [2800, "hemlock_fir_forest", 0.2], [4400, "tibet_shrub_meadow"], [4900, "high_asia_scree"]]
R["Nujiang Langcang Gorge alpine conifer and mixed forests"] = region("hengduan_dry_valley", hengduan, high=gorges)
R["Hengduan Mountains subalpine conifer forests"] = region("hemlock_fir_forest", hengduan, open=[0.2, "tibet_shrub_meadow"], high=[[4300, "tibet_shrub_meadow"], [4900, "high_asia_scree"]])
# Pemako, Nyingchi and the Yarlung's great bend: subtropical forest in the deep valley, oak, hemlock and fir, then meadow
R["Northeast Himalayan subalpine conifer forests"] = region("himalayan_subtropical_forest", hengduan, open=[0.15, "tibet_shrub_meadow"],
    high=[[1800, "himalayan_oak_forest"], [2800, "hemlock_fir_forest"], [4100, "himalayan_alpine_meadow"], [4900, "himalayan_high_scree"]])

# ---- the north-east's hills and Myanmar's ranges
hills = {"creek": "tropical_stream", "swamp": "marsh_india", "salt": "solonchak", "sand": "indian_river", "farm": "northeast_hill_farm", "open": [0.3, "jhum_regrowth"],
         "coast": "tropical_island_coast", "mangrove": "wet_tropic_mangrove"}
R["Mizoram-Manipur-Kachin rain forests"] = region("northeast_hill_forest", hills,
    high=[[1000, "himalayan_subtropical_forest"], [1500, "khasi_pine_forest", 0.15], [1500, "himalayan_subtropical_forest", 0.5], [2000, "himalayan_oak_forest", 0.3]])
R["Chin Hills-Arakan Yoma montane forests"] = region("northeast_hill_forest", hills,
    high=[[900, "himalayan_subtropical_forest"], [1500, "ne_hill_grassland"], [1500, "khasi_pine_forest", 0.15], [1500, "himalayan_oak_forest", 0.5]])
R["Northeast India-Myanmar pine forests"] = region("khasi_pine_forest", hills, open=[0.15, "ne_hill_grassland"], dense=[0.6, "himalayan_subtropical_forest"],
    high=[[2200, "himalayan_oak_forest", 0.3]])
R["Kayah-Karen montane rain forests"] = region("northeast_hill_forest", hills,
    high=[[1000, "himalayan_subtropical_forest"], [1000, "khasi_pine_forest", 0.15], [1000, "himalayan_subtropical_forest", 0.5], [1800, "himalayan_oak_forest", 0.3]])
R["Northern Indochina subtropical forests"] = region("himalayan_subtropical_forest", hills, open=[0.25, "khasi_pine_forest"],
    high=[[1800, "himalayan_oak_forest"], [2800, "hemlock_fir_forest"]])
R["Northern Triangle subtropical forests"] = region("himalayan_subtropical_forest", hills,
    high=[[1800, "himalayan_oak_forest"], [2700, "hemlock_fir_forest"], [3600, "himalayan_alpine_meadow"]])
R["Northern Triangle temperate forests"] = region("himalayan_oak_forest", hills, open=[0.3, "jhum_regrowth"], ice="ice_cap",
    high=[[2600, "hemlock_fir_forest"], [3600, "himalayan_alpine_meadow"], [4400, "himalayan_high_scree"]])

# ---- Myanmar's plains and coast
myanmar = {"creek": "indian_river", "swamp": "marsh_india", "salt": "solonchak", "sand": "indian_river", "coast": "tropical_island_coast", "mangrove": "wet_tropic_mangrove", "farm": "irrawaddy_rice_farm"}
R["Irrawaddy dry forests"] = region("myanmar_dry_scrub", myanmar, dense=[0.25, "indaing_forest"], farm="dry_zone_farm", high=[[700, "indaing_forest", 0.1]])
R["Irrawaddy moist deciduous forests"] = region("irrawaddy_moist_forest", myanmar, open=[0.25, "indaing_forest"], high=[[1000, "himalayan_subtropical_forest", 0.3]])
R["Irrawaddy freshwater swamp forests"] = region("bengal_village_grove", myanmar, dense=[0.5, "delta_swamp_forest"], swamp="delta_swamp_forest", creek="bengal_river")
R["Myanmar Coast mangroves"] = region("wet_tropic_mangrove", myanmar, swamp="wet_tropic_mangrove", open=[0.2, "bengal_village_grove"])
R["Myanmar coastal rain forests"] = region("bay_rainforest", myanmar, open=[0.3, "jhum_regrowth"], creek="tropical_stream", swamp="delta_swamp_forest",
    high=[[900, "himalayan_subtropical_forest", 0.3]])
R["Tenasserim-South Thailand semi-evergreen rain forests"] = region("bay_rainforest", myanmar, open=[0.3, "jhum_regrowth"], creek="tropical_stream", swamp="delta_swamp_forest")

# ---- the Andaman and Nicobar Islands
islands = {"creek": "tropical_stream", "swamp": "wet_tropic_mangrove", "coast": "tropical_island_coast", "sand": "tropical_island_coast", "mangrove": "wet_tropic_mangrove",
           "salt": "wet_tropic_mangrove", "farm": "southwest_wet_farm"}
R["Andaman Islands rain forests"] = region("bay_rainforest", islands, open=[0.3, "coastal_palm_grove"])
R["Nicobar Islands rain forests"] = region("nicobar_forest", islands, open=[0.35, "coastal_palm_grove"])

# ---- Aceh
aceh = {"creek": "tropical_stream", "swamp": "delta_swamp_forest", "coast": "tropical_island_coast", "sand": "tropical_island_coast", "mangrove": "wet_tropic_mangrove",
        "salt": "wet_tropic_mangrove", "farm": "aceh_farm", "open": [0.3, "jhum_regrowth"]}
R["Sumatran lowland rain forests"] = region("sumatra_rainforest", aceh, high=[[1000, "sumatra_montane_forest", 0.3]])
R["Sumatran montane rain forests"] = region("sumatra_montane_forest", aceh)
R["Sumatran tropical pine forests"] = region("sumatra_pine_forest", aceh, open=[0.2, "jhum_regrowth"], dense=[0.6, "sumatra_montane_forest"])
R["Sumatran freshwater swamp forests"] = region("delta_swamp_forest", aceh)
R["Sunda Shelf mangroves"] = region("wet_tropic_mangrove", aceh, swamp="wet_tropic_mangrove")

# every ecoregion of the map, and nothing else but the halves of the splits
halves = {h for r in R.values() if "split" in r for h in list(r["split"].values())[1:]}
assert set(MAPPED) == set(R) - halves, (set(MAPPED) - set(R), set(R) - halves - set(MAPPED))

# the stands: the Middle East's ones that the entries name, then the new ones
named = set()
for r in R.values():
    for ground, value in r.items():
        if ground == "split":
            continue
        if isinstance(value, str):
            named.add(value)
        elif ground in ("open", "dense"):
            named.add(value[1])
        elif ground == "high":
            named.update(step[1] for step in value)
S = {}
for name, stand in ME["stands"].items():
    if name in named:
        S[name] = copy.deepcopy(stand)
        if name in ABOUT:
            S[name]["about"] = ABOUT[name]
for name, stand in NEW.items():
    assert name in named, name
    S[name] = stand
missing = named - set(S)
assert not missing, missing
for name in ABOUT:
    assert name in S, name

# where a kind grows: outside its box a stand's next kind takes its place (flora.gd). The Middle East's limits that still
# cut something in this box (37.5 N to 4 N, 60 to 98 E), and the new ones
LIMITS = {
    "date_palm": {"south_of": 35.0},
    "khejri": {"south_of": 32.0},
    "coconut_palm": {"south_of": 26.0},   # Bengal's and Bangladesh's villages, India's, Sri Lanka's and Myanmar's coasts; few in upper Assam
    "noble_rhubarb": {"east_of": 80.0, "south_of": 31.0},   # the Nepal, Sikkim, Bhutan and Arunachal Himalaya
    "rice_terraces": {"east_of": 76.0, "south_of": 32.5},   # the Himalaya's south face from Himachal east, the north-east's and Myanmar's hills
    "prayer_flags": {"east_of": 75.8, "south_of": 36.0},   # Ladakh, Zanskar, Lahaul and Spiti, Nepal's north, Sikkim, Bhutan, Tawang, Tibet
    "chorten": {"east_of": 75.8, "south_of": 36.0},
    "roadside_shrine": {"east_of": 74.6, "south_of": 32.8, "west_of": 88.6, "or_south_of": 23.6},   # India, Nepal and Sri Lanka; not Pakistan's Punjab or Sind, Bangladesh north of the Tropic
    "yurt": {"north_of": 36.8},   # the Kyrgyz of the Wakhan and the Pamir, the Qaidam's herders
    "oil_palm": {"south_of": 7.0, "east_of": 94.5},   # Aceh's estates
    "rubber_tree": {"south_of": 24.0},   # Kerala, Sri Lanka, Tripura, Myanmar's south, Aceh
}
USED = {kind for s in S.values() for layer in ("tree", "shrub", "ground", "thing") for kind in s[layer][1]}
LIMITS = {kind: box for kind, box in LIMITS.items() if kind in USED}

ABOUT_TEXT = open(os.path.join(HERE, 'about.txt')).read().strip()
data = {"format": 1, "about": ABOUT_TEXT}
data["layers"] = copy.deepcopy(ME["layers"])
tell = dict(ME["telling"])
tell["about"] = ME["telling"]["about"].replace(
    "(the glaciers of the Caucasus, the Pamir, the Tian Shan, the Hindu Kush, the Karakoram, the Himalaya and the Kunlun)",
    "(the glaciers of the Hindu Kush, the Pamir, the Karakoram, the Himalaya, the Kunlun and the Hengduan)")
assert tell["about"] != ME["telling"]["about"]
data["telling"] = tell
floors = dict(ME["floors"])
floors["about"] = ME["floors"]["about"].split(" The colours are ")[0] + " The colours are Muse's reviewed ground samples where there is one (the Tibetan steppe, the Deccan's black soil, Kerala's laterite, the Deccan's basalt, the Khumbu's moraine, the Kavir's salt), the Middle East's for the stands brought from it, and the new stands' forest floors, the Myanmar dry zone's red earth and the atolls' coral sand picked to sit beside them."
data["floors"] = floors
data["scarce"] = {kind: share for kind, share in ME["scarce"].items() if kind == "about" or kind in USED}   # only the kinds this pack has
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
