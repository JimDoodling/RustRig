"""Writes Melanesia's what-grows-where table (game/data/maps/melanesia/country.json): run python3 make.py, then
check_country.py on the pack folder. Written by a helper on Southeast Asia's pattern, 2026-12-11.
Some of this box is also in another pack's: northern Australia north of 23 S in Australia's; western New Guinea to
141.1 E, the Aru, Kai and Tanimbar Islands and Seram's east end in Southeast Asia's. Those entries are the other packs'
own, read from their country.json. Australia's stands come with them as they are (their mangrove is drawn with this
pack's four mangroves; the Indian banyan and the blackberry, which do not grow here, are left out). Southeast Asia's
New Guinea stands were drawn with Asia's stand-in pictures (the dipterocarp, the myrtle beech, the hinoki, the sugar
palm for the sago); this pack has the real plants painted, so each of those stands is copied under its own name with
its kinds picked again from this pack's pictures and its description rewritten. The Bismarcks, the Solomons, Vanuatu,
New Caledonia, Fiji, the Huon Peninsula, the Papuan peninsula, the Louisiades and the Trobriands are new. The reasoning
is in about.txt and in each stand's about."""
import copy
import json
import os
HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, '..', '..', '..', 'game', 'data', 'maps')
OUT = os.path.join(GAME, 'melanesia', 'country.json')
SE = json.load(open(os.path.join(GAME, 'southeast_asia', 'country.json')))
AU = json.load(open(os.path.join(GAME, 'australia', 'country.json')))
MAPPED = [name for name in json.load(open(os.path.join(GAME, 'melanesia', 'map.json')))["country"]["ecoregions"] if name != "none"]
PAINTED = set(json.load(open(os.path.join(GAME, 'melanesia', 'sprites.json')))["plants"])
NEW = {}      # the stands written here
REDONE = set()   # of them, Southeast Asia's stands copied under their own names with this pack's kinds
def st(name, creeks, about, tree, shrub, ground, thing, floor, stones=None, redo=False):
    d = {"creeks": creeks, "about": about, "tree": tree, "shrub": shrub, "ground": ground, "thing": thing}
    if stones: d["stones"] = stones
    d["floor"] = floor
    assert name not in NEW and name not in AU["stands"], name
    assert (name in SE["stands"]) == redo, name
    NEW[name] = d
    if redo:
        REDONE.add(name)
E = [0, {}]
# ground colours: Muse's reviewed samples (2026-12-10-oceania-ground-beaches-and-names.md)
PNG_CLAY = "553d37"     # the Eastern Highlands' red-brown road earth
NC_LATERITE = "93603f"  # New Caledonia's southern red country (the nickel laterite)
NC_LAKESHORE = "765c4e" # the laterite browner with litter and wet (Yaté, the Plaine des Lacs)
RABAUL_ASH = "918a86"   # Rabaul's weathered 1994 ash
TANNA_ASH = "3a352d"    # the Yasur ash plain, near black
TANNA_ASH_RED = "302221"
CORAL_SAND = "ddd5c4"   # Naviti, in the Yasawas
CORAL_WHITE = "e4dcd1"  # Lalomanu's bright coral sand

# ---------------- Southeast Asia's New Guinea and Moluccan stands, the kinds picked again from this pack's pictures ----------------
st("ng_lowland_rainforest", "wet", "The lowland and hill rain forest of New Guinea, the Bismarcks, the Admiralties, the Solomons, the Louisiades and the Trobriands (the Mamberamo's and the Sepik's basins, the Bird's Head's lowlands, the Fly's and the Kikori's forests, the Ramu, Madang's and Morobe's hills, Wanang, the Gulf Province, New Britain's and New Ireland's lowlands, Manus, Bougainville, Guadalcanal's, Malaita's, Makira's and Kolombangara's slopes, Rossel and Sudest): an uneven canopy thirty to forty metres high of taun (Pometia, the commonest tree, its young leaves flushed red), kwila with its rounded buttresses, Canarium, Terminalia and a hundred others (the rain forest tree), strangling figs (the banyan), and on the river flats binuang (Octomeles) standing clear of the canopy to sixty metres; a few kauri pines on the ridges; rattan, screw pines, wild gingers, fan palms and ferns beneath.",
   [580, {"taun": 4, "rainforest_tree": 3, "kwila": 1, "banyan": 1, "binuang": 0.6, "pacific_kauri": 0.15}], [1000, {"rattan": 1.5, "pandanus": 1.2, "wild_ginger": 1.2, "fan_palm": 0.8, "tree_fern": 0.2}, 0.2],
   [8000, {"sword_fern": 2.5, "green_tussock": 0.6}], [50, {"log_wet": 4, "limestone_karren": 0.3}], ["jungle", 1.0, "463626"], redo=True)
st("ng_montane_forest", "wet", "The lower mountain forest of New Guinea and New Britain (about 1000-2600 m: the Central Range's flanks above the Baliem, the Wahgi and Tari, the Kubor's and Bismarck Range's slopes, Bulolo's and Wau's klinki country, the Owen Stanleys above Kokoda, the Saruwaged and the Finisterre, the Arfak, Tamrau and Foja, the Cyclops, New Britain's Whiteman and Nakanai ranges): Castanopsis (and on New Britain its kin Lithocarpus) in dark, almost pure stands forty metres high, klinki pines rising over them in whorled tiers to sixty metres from about 550 to 2100 m on the mainland, kauri pines (the Pacific kauri's pictures) and podocarps (the rain forest tree), southern beech not drawn; tree ferns, screw pines and rhododendrons beneath, moss on the trunks and cloud from mid-morning.",
   [620, {"castanopsis": 3.5, "klinki": 1.2, "pacific_kauri": 0.6, "rainforest_tree": 2, "tree_fern": 0.6}], [1000, {"tree_fern": 1.5, "pandanus": 1, "rhododendron_scrub": 0.6, "wild_ginger": 0.4, "rattan": 0.3}, 0.18],
   [8000, {"sword_fern": 3, "moss_carpet": 1, "green_tussock": 0.4}], [70, {"log_wet": 3, "limestone_karren": 1, "granite_mossy": 1}], ["leaves", 1.0, "443626"], redo=True)
st("ng_upper_montane_forest", "wet", "The mossy forest of New Guinea's high ranges (about 2600 m to the tree line near 3900 m: Mount Wilhelm's, Giluwe's, Hagen's and Kubor's upper slopes, the Snow Mountains below Puncak Jaya and Trikora, the Star Mountains, Albert Edward and Victoria in the Owen Stanleys, the Saruwaged's top): gnarled trees ten to twenty metres high, podocarps, Papuacedrus and Dacrycarpus (the rain forest tree), Leptospermum (the tea tree, the same genus), every trunk and branch thick with moss, tree ferns, rhododendrons and heath, the ground a spongy mat of moss and roots, frost on clear nights.",
   [600, {"rainforest_tree": 2.5, "tea_tree": 2, "tree_fern": 0.8, "dead_tree": 0.2}], [1200, {"rhododendron_scrub": 2.5, "heath": 1, "tree_fern": 1, "tea_tree": 0.6}, 0.25],
   [9000, {"moss_carpet": 3, "sword_fern": 1, "snow_grass": 0.6}], [60, {"log_wet": 2, "limestone_karren": 1.5, "granite_mossy": 1}], ["moss", 0.9, "4a4630"], redo=True)
st("papuan_subalpine_grassland", "some", "The sub-alpine grassland of New Guinea's highest mountains (above about 2800-3200 m: Mount Wilhelm's Pindaunde valley, Giluwe's plateau, the Snow Mountains round Puncak Jaya and Lake Habbema, the Star Mountains, the Saruwaged's tops, Albert Edward): tussock grass (the snow grass) in wet, frosty meadows, tree ferns standing alone in the grass like palms, Leptospermum and rhododendron scrub and heath in the hollows, moss and cushion bogs, limestone showing on the ridges.",
   [20, {"tree_fern": 3, "tea_tree": 1}, 0.0], [600, {"rhododendron_scrub": 2, "heath": 2, "tea_tree": 1}, 0.08],
   [28000, {"snow_grass": 4, "green_tussock": 1.5, "moss_carpet": 1}, 0.6], [80, {"limestone_karren": 3, "basalt_rock": 0.5}], ["grass", 0.8, "5e6040"], redo=True)
st("carstensz_rock", "some", "The bare limestone of Puncak Jaya and the Snow Mountains' tops (above about 4300 m: the Carstensz Pyramid, Ngga Pulu, the Meren valley): grey limestone walls, pinnacles and scree, a moss cushion and a tuft of tussock in the cracks, a dwarf heath here and there.",
   E, [10, {"heath": 1}, 0.0], [600, {"moss_carpet": 2, "snow_grass": 1}, 0.02], [300, {"limestone_karren": 4, "karst_pinnacle": 1.5}], ["rock", 0.9, "a3a09a"], [0.7, "8a8884"], redo=True)
st("ice_cap", "dry", "The last glaciers of New Guinea (the Carstensz glaciers below Puncak Jaya, small and shrinking fast): snow and ice, grey limestone where the ice ends.",
   E, E, E, [30, {"limestone_karren": 2}], ["snow", 1.0, "c8d6e6"], [0.05, "55524e"], redo=True)
st("sago_swamp", "wet", "The sago and freshwater swamp forest of New Guinea, the Moluccas and the Solomons (the Sepik's and the Ramu's backswamps, the Mamberamo's and the Digul's plains, the Fly's and the Kikori's swamps, the Asmat coast, the Bintuni lowlands, Seram's wet hollows, Guadalcanal's and Malaita's coastal swamps): thickets of sago palm with their stems in black water, swamp trees and paperbarks over them, screw pines and climbing palms, reeds, pitpit and ferns, the water still and brown.",
   [380, {"sago_palm": 6, "rainforest_tree": 1.5, "paperbark": 0.6, "dead_tree": 0.2}, 0.1], [700, {"pandanus": 3, "nipa_palm": 0.5, "rattan": 0.6}, 0.15],
   [14000, {"reeds": 2.5, "sword_fern": 2, "pitpit": 1, "green_tussock": 0.6}, 0.4], [10, {"log_wet": 2}], ["mud", 1.0, "322a20"], redo=True)
st("wet_tropic_mangrove", "wet", "The mangroves of New Guinea and the islands (Bintuni Bay's, the Asmat coast's and the Fly delta's great forests, the Gulf of Papua's, the Sepik's and the Purari's mouths, Milne Bay, New Britain's and the Solomons' lagoons, Fiji's Rewa delta and Vanuatu's and New Caledonia's bays): Rhizophora on arching stilt roots at the sea's edge ten to fifteen metres high, Sonneratia on the new mud with its cones of breathing roots, Bruguiera with its knees behind them, grey Avicennia on the landward side with its pencil roots, nipa palm thick along the brackish creeks.",
   [700, {"rhizophora": 4, "bruguiera": 2, "sonneratia": 1, "avicennia": 1.5}, 0.2], [500, {"nipa_palm": 3, "rhizophora": 0.6}, 0.1],
   E, [6, {"log_river": 1, "driftwood": 1}], ["mud", 1.0, "3e3a30"], redo=True)
st("tropical_island_coast", "some", "The beach strand of New Guinea and the islands (Ela Beach and the Papuan coast, Madang's and Wewak's shores, the Bismarcks' and the Solomons' beaches, Champagne Beach and Port Olry on Santo, Natadola, the Yasawas and the Coral Coast, the Loyalty Islands' and the islets' coral sand): coconut palms leaning over the sand, she-oaks (Casuarina equisetifolia), beach almond with its tiered crowns, Barringtonia's big glossy leaves, tamanu's spreading limbs and beach hibiscus at the back of the beach, naupaka and screw pines in low thickets on the dune, a little grass, driftwood on the tide line.",
   [60, {"coconut_palm": 3, "casuarina": 2, "beach_almond": 1.2, "barringtonia": 1, "tamanu": 1, "beach_hibiscus": 0.8}, 0.03], [400, {"naupaka": 3, "pandanus": 3, "beach_hibiscus": 0.6}, 0.06],
   [3000, {"green_tussock": 1}, 0.05], [6, {"driftwood": 2, "limestone_karren": 0.6}], ["sand", 1.0, CORAL_SAND], redo=True)
st("tropical_stream", "wet", "Streams and rivers of the wet lowlands and hills (the Sepik's, the Ramu's, the Markham's and the Fly's tributaries, the Purari and the Kikori, the Bird's Head's rivers, the islands' streams): a gallery of binuang leaning over the water, taun, figs (the banyan) and sago in the wet bends, wild gingers, screw pines and rattan on the banks, pitpit and wild cane on the sand and gravel bars, boulders and logs.",
   [120, {"binuang": 2, "taun": 1.5, "rainforest_tree": 1.5, "banyan": 0.6, "sago_palm": 0.4}, 0.05], [900, {"wild_ginger": 1.5, "pandanus": 0.8, "rattan": 0.6, "tree_fern": 0.3}, 0.2],
   [10000, {"pitpit": 2.5, "green_tussock": 2, "sword_fern": 1, "reeds": 0.6}, 0.3], [120, {"basalt_rock": 1.5, "granite_mossy": 1.5, "limestone_karren": 0.5, "log_river": 1}], ["grit", 0.8, "6a6660"], [0.45, "6e6962"], redo=True)
st("karst_tower", "some", "The limestone of New Guinea's mountains and islands (the Southern Highlands' and Hela's karst round Tari and Mount Bosavi's foot, the Kikori's tower karst, the Muller Range, the Nakanai on New Britain, New Ireland's ridges, the Bird's Head's limestone): grey pinnacles and sinkholes, figs rooting over the rock, the rain forest trees on every ledge, cycads, screw pines and gingers in the cracks, ferns and grass.",
   [120, {"banyan": 2, "rainforest_tree": 2, "kwila": 0.4, "pandanus": 0.6}, 0.05], [700, {"pandanus": 1, "cycad": 0.6, "wild_ginger": 0.6, "tree_fern": 0.4}, 0.12],
   [6000, {"sword_fern": 2, "kunai": 1, "green_tussock": 1}, 0.2], [300, {"karst_pinnacle": 4, "limestone_karren": 4}], ["rock", 0.9, "a5a29d"], [0.7, "a5a29d"], redo=True)
st("ryukyu_limestone", "some", "Raised coral limestone of the islands (Biak and Numfoor, the Trobriands, the Kai islands, Nauru's topside, the Loyalty Islands, the Admiralties' and New Ireland's raised reefs): a jagged grey coral rock of pinnacles and pavements, figs (the banyan) rooting over it, tamanu, kwila and screw pines, cycads thick in the cracks, beach hibiscus and naupaka toward the shore, grass and fern in the hollows.",
   [150, {"banyan": 2.5, "tamanu": 0.6, "kwila": 0.6, "pandanus": 1, "beach_hibiscus": 0.4}, 0.05], [800, {"cycad": 2, "pandanus": 2, "naupaka": 0.4}, 0.2],
   [6000, {"green_tussock": 2, "sword_fern": 1.5}, 0.3], [200, {"limestone_karren": 5, "karst_pinnacle": 0.6}], ["rock", 0.8, "b0a890"], [0.4, "c8c0aa"], redo=True)
st("jhum_regrowth", "wet", "Old garden land and regrowth in the lowlands and hills (round the villages of the Sepik and the Ramu, the Markham's and the Bird's Head's valleys, the islands' fallows, logged land growing back): kunai and pitpit taller than a man, mission grass on the burnt ground, bracken, young softwoods (Macaranga and the rest: the rain forest tree) and a binuang or a fig left standing, wild gingers and screw pines in the wet, a dead tree from the last fire.",
   [40, {"rainforest_tree": 3, "binuang": 0.4, "banyan": 0.2, "dead_tree": 0.3}, 0.05], [1200, {"wild_ginger": 2, "pandanus": 1, "tree_fern": 0.3}, 0.25],
   [26000, {"kunai": 4, "pitpit": 2.5, "mission_grass": 0.6, "bracken": 0.6}, 0.6], [20, {"log_wet": 2}], ["grass", 0.8, "6a7040"], redo=True)
st("cogon_grassland", "dry", "The grass hills of the Moluccas (Seram's and the Kai islands' burnt slopes): kunai (Imperata) in a pale sea, Themeda (the kangaroo grass) and pitpit, a cajuput (the paperbark) or a rain forest tree standing alone, screw pines in the gullies, the grass burnt every dry season.",
   [10, {"rainforest_tree": 1, "paperbark": 0.6, "banyan": 0.3}, 0.0], [300, {"pandanus": 1, "wild_ginger": 0.3}, 0.04],
   [34000, {"kunai": 6, "kangaroo_grass": 1, "pitpit": 0.6}, 0.65], [6, {"basalt_rock": 0.4, "limestone_karren": 0.4}], ["grass", 0.8, "7a7a48"], redo=True)
st("wallacea_papua_garden", "wet", "Gardens of the lowlands and the islands (the Sepik's, Madang's, Lae's and the Bird's Head's villages, the Bismarcks', the Solomons', Vanuatu's and Fiji's wet side's gardens, the Trobriands' yam gardens): taro, sweet potato, cassava and banana in fenced plots cut from the forest, sugar cane, breadfruit trees round the houses, sago in the wet hollows; kunai and pitpit on the fallows. Coconut is left to the beaches here.",
   [40, {"breadfruit": 1.5, "sago_palm": 1, "rainforest_tree": 0.6}, 0.04], [40, {"pandanus": 0.6, "wild_ginger": 0.3}, 0.02],
   [40000, {"banana": 2, "cassava": 1.5, "taro": 1.5, "sweet_potato": 2, "sugar_cane": 0.6, "kunai": 1, "pitpit": 0.6}, 0.8], E, ["crop", 0.8, "5a4434"], redo=True)
st("baliem_garden", "some", "The highland gardens of New Guinea (the Baliem valley round Wamena, the Wahgi round Mount Hagen, Goroka's and Kundiawa's valleys, Tari's and Mendi's basins, Enga's Wabag): sweet potato on round mounds or square beds between ditches, taro, banana and sugar cane, casuarinas planted along the fences and in the fallows, screw pines (the karuka) round the houses, the red-brown earth showing between the mounds; kunai, pitpit and bracken on the old ground.",
   [40, {"casuarina": 4, "tree_fern": 0.3}, 0.04], [30, {"pandanus": 0.8, "tree_fern": 0.3}, 0.02],
   [40000, {"sweet_potato": 5, "taro": 0.8, "banana": 1, "sugar_cane": 0.6, "kunai": 1.5, "pitpit": 1, "bracken": 0.4}, 0.8], E, ["crop", 0.85, PNG_CLAY], redo=True)
st("moluccan_rainforest", "wet", "The rain forest of Seram's east end and the islands off it (Seram Laut, Gorong): a tall forest of taun, kwila and Canarium (the rain forest tree), figs (the banyan) and binuang along the rivers, kauri pines on the ridges, rattan and screw pines, gingers and fan palms beneath, sago in every wet hollow.",
   [540, {"taun": 3, "rainforest_tree": 3, "kwila": 1, "banyan": 1, "binuang": 0.4, "pacific_kauri": 0.3}], [900, {"rattan": 2, "pandanus": 1.5, "wild_ginger": 0.8, "fan_palm": 0.4}, 0.2],
   [8000, {"sword_fern": 2.5, "green_tussock": 1}], [50, {"log_wet": 3, "basalt_rock": 0.4, "limestone_karren": 0.3}], ["jungle", 1.0, "4a3a2a"], redo=True)
st("wallacea_montane_forest", "wet", "The mountain forest of Seram (about 1000-2200 m): oaks and chestnuts (the Castanopsis), kauri pines, podocarps and laurels (the rain forest tree), tree ferns, rattan and gingers, rhododendrons and moss higher up.",
   [600, {"castanopsis": 2.5, "rainforest_tree": 2.5, "pacific_kauri": 0.8, "tree_fern": 0.6}], [900, {"tree_fern": 1, "rattan": 0.8, "wild_ginger": 0.6, "rhododendron_scrub": 0.4}, 0.15],
   [8000, {"sword_fern": 2.5, "green_tussock": 1, "moss_carpet": 0.6}], [60, {"log_wet": 3, "limestone_karren": 1}], ["leaves", 1.0, "4a3a2a"], redo=True)
st("upper_montane_mossy_forest", "wet", "The mossy forest of the high ridges of Seram and New Britain and New Ireland (above about 1800-2200 m: Binaia's top, the Whiteman and Nakanai ranges' crests, Ulawun's and the Hans Meyer Range's upper slopes): stunted, gnarled trees under ten metres to fifteen, podocarps and myrtles (the rain forest tree and the tea tree), tree ferns, rhododendrons, every trunk thick with moss, the ground a spongy mat of moss and roots, cloud most of the day.",
   [700, {"rainforest_tree": 2.5, "tea_tree": 1.5, "tree_fern": 1}], [1300, {"rhododendron_scrub": 2, "tree_fern": 1.5, "pandanus": 0.6, "heath": 0.6}, 0.25],
   [9000, {"moss_carpet": 3, "sword_fern": 2}], [60, {"log_wet": 2, "granite_mossy": 2, "limestone_karren": 0.6}], ["moss", 0.9, "4a4630"], redo=True)
st("lesser_sunda_monsoon_forest", "some", "The dry monsoon forest of the Banda Sea's islands (the Tanimbar islands, the Kai islands' and Babar's dry sides): deciduous trees bare in the dry season, kwila, figs and the rain forest's trees, white-trunked gums (Eucalyptus alba, shown by the ghost gum) and cajuput (the paperbark) on the drier ridges, tamanu toward the shore, cycads and screw pines beneath, Themeda and speargrass burnt every dry season.",
   [300, {"rainforest_tree": 3, "kwila": 1, "banyan": 0.6, "ghost_gum": 0.6, "paperbark": 0.6, "tamanu": 0.3}, 0.05], [400, {"pandanus": 1, "cycad": 0.6}, 0.08],
   [16000, {"kangaroo_grass": 2.5, "speargrass": 1.5, "kunai": 1.5, "dry_grass": 1}, 0.35], [40, {"log_dry": 2, "limestone_karren": 1, "basalt_rock": 0.4}], ["leaves", 0.7, "7a5a3a"], redo=True)
st("lesser_sunda_savanna", "dry", "The savanna of the Banda Sea's islands (the Tanimbar islands' and Babar's grass hills): a gold and tan sea of Themeda (the kangaroo grass), speargrass and kunai, white-trunked Eucalyptus alba (the ghost gum) and cajuput (the paperbark) standing apart, screw pines and cycads, limestone showing, the grass burnt black in the dry season.",
   [20, {"ghost_gum": 2, "paperbark": 1.5, "pandanus": 0.6, "rainforest_tree": 0.3}, 0.0], [120, {"cycad": 0.6, "pandanus": 0.6, "wattle": 0.4}, 0.02],
   [30000, {"kangaroo_grass": 4, "speargrass": 2.5, "kunai": 1.5, "dry_grass": 1.5}, 0.6], [12, {"limestone_karren": 1.5, "termite_cone": 0.3}], ["grass", 0.8, "a89464"], redo=True)

# ---------------- New Guinea, new here ----------------
st("png_highland_kunai", "some", "The grass of New Guinea's highland valleys and old garden land (about 1000-2600 m: the Wahgi, Asaro and Goroka valleys, Chimbu's slopes, the Markham's and the Ramu's upper grass plains, the Baliem's slopes, the Eastern Highlands' rolling hills round Kainantu): kunai (Imperata) a metre or two high and pitpit (Miscanthus) taller in the damp, Themeda (the kangaroo grass) on the dry slopes, bracken, casuarinas standing in twos and threes, a tree fern alone, the grass burnt black in patches every dry season.",
   [15, {"casuarina": 3, "tree_fern": 1, "dead_tree": 0.3}, 0.0], [120, {"pandanus": 0.6, "tree_fern": 0.4, "wild_ginger": 0.3}, 0.02],
   [32000, {"kunai": 6, "pitpit": 2, "kangaroo_grass": 1, "bracken": 1}, 0.65], [10, {"basalt_rock": 0.6, "limestone_karren": 0.6, "log_dry": 0.4}], ["grass", 0.8, "7a7448"])
st("papuan_eucalypt_savanna", "dry", "The dry savanna of the Papuan coast in the mountains' rain shadow (the hills round Port Moresby, Varirata's foot, the Sogeri road's lower slopes, the Central Province's coast from Kairuku to Abau, Popondetta's grass plains): white-trunked gums (Eucalyptus alba and the ghost gum, Corymbia papuana, the same tree as the picture's kin) and bloodwoods standing apart, broad-leaved paperbark in the hollows, cycads, screw pines and wattles, kunai, Themeda (the kangaroo grass) and speargrass gold by August and burnt in patches, termite mounds, rock showing on the ridges.",
   [60, {"ghost_gum": 3, "bloodwood": 1.5, "paperbark": 2}, 0.1], [150, {"cycad": 1, "pandanus": 1, "wattle": 1, "grevillea": 0.5}, 0.03],
   [26000, {"kunai": 3, "kangaroo_grass": 3, "speargrass": 2.5, "dry_grass": 1}, 0.55], [40, {"termite_cone": 3, "log_savanna": 1, "basalt_rock": 0.6}], ["grass", 0.8, "a89464"])

# ---------------- the Solomons, Vanuatu and Fiji ----------------
st("sw_pacific_rainforest", "wet", "The rain forest of Vanuatu, Fiji's wet side and the Santa Cruz islands (Santo's and Malakula's lowlands, Erromango's kauri forest, Tanna's and Efate's hills, Viti Levu's east from Namosi to the Rewa, Vanua Levu's and Taveuni's wet slopes, Kadavu): figs (Vanuatu's great banyans) with their curtains of roots, taun (dawa), kwila (vesi), the rain forest's trees, the Pacific kauri (dakua makadre) standing clear of the canopy to forty metres in Fiji, on Erromango and in the Santa Cruz islands; tree ferns, gingers, screw pines and climbing palms beneath.",
   [520, {"rainforest_tree": 3.5, "taun": 2, "banyan": 1.5, "kwila": 0.8, "pacific_kauri": 0.8}], [900, {"tree_fern": 1, "wild_ginger": 1, "pandanus": 1, "rattan": 0.6}, 0.2],
   [8000, {"sword_fern": 2.5, "green_tussock": 0.8}], [50, {"log_wet": 3, "basalt_rock": 0.6}], ["jungle", 1.0, "463626"])
st("island_cloud_forest", "wet", "The cloud forest of the high islands' tops (Guadalcanal's Popomanaseu and the Kavo Range, Kolombangara's crater rim, Bougainville's Crown Prince Range, Santo's Tabwemasana, Viti Levu's Tomanivi and Monasavu, Taveuni's Des Voeux Peak, New Caledonia's Panié and Humboldt): stunted trees under fifteen metres, the rain forest's trees and a few kauri pines, tree ferns in crowds, screw pines and climbing gingers, every trunk thick with moss and filmy ferns, the ground a wet mat of moss, cloud most of the day.",
   [700, {"rainforest_tree": 4, "tree_fern": 1.5, "pacific_kauri": 0.3}], [1300, {"tree_fern": 2, "pandanus": 1, "wild_ginger": 0.5}, 0.25],
   [9000, {"moss_carpet": 3, "sword_fern": 2}], [50, {"log_wet": 2, "basalt_rock": 1}], ["moss", 0.9, "4a4630"])
st("pacific_volcanic_crag", "some", "The volcanic rock of the high islands (Fiji's basalt plugs and gorges, Joske's Thumb and the Sleeping Giant's ridges, Vanuatu's and the Solomons' cliffs, the Louisiades' and the Papuan peninsula's crags): dark basalt and agglomerate in walls and boulders, figs and screw pines rooted in the cracks, qato fern and grass on the ledges, a tree fern in a wet gully.",
   [60, {"banyan": 1, "rainforest_tree": 1, "pandanus": 1}, 0.05], [500, {"qato_fern": 1, "pandanus": 1, "tree_fern": 0.3}, 0.1],
   [4000, {"sword_fern": 1, "green_tussock": 1}, 0.15], [250, {"basalt_rock": 4, "basalt_heap": 2}], ["rock", 0.9, "5a5650"], [0.6, "4e4a46"])
st("tanna_ash_plain", "dry", "The ash plains and cones of Vanuatu's live volcanoes (Yasur on Tanna and its grey-black ash plain, Ambrym's Marum and Benbow, Lopevi, Ambae's Manaro, Gaua): fresh dark ash and cinders that bog like snow, lava blocks and flows at the cones' feet, a casuarina, a screw pine or a tuft of grass here and there, dead trees on the ash's edge.",
   [3, {"casuarina": 1, "dead_tree": 1}, 0.0], [30, {"pandanus": 1}, 0.01],
   [1200, {"mission_grass": 1, "green_tussock": 1, "bracken": 0.3}, 0.02], [120, {"lava_aa": 3, "basalt_heap": 2, "basalt_rock": 2}], ["grit", 0.9, TANNA_ASH], [0.5, TANNA_ASH_RED])
st("rabaul_ash", "dry", "The volcanoes of New Britain, Bougainville and the Solomons (Rabaul's Tavurvur and Vulcan and their 1994 ash, Ulawun's and Pago's cones, Bagana on Bougainville, Savo, the Admiralties' and New Ireland's few bare cones): pale grey weathered ash and cinders, lava blocks, casuarinas and grass coming back over the ash, screw pines, dead trees still standing in the old ashfall.",
   [6, {"casuarina": 2, "dead_tree": 1}, 0.0], [60, {"pandanus": 1, "beach_hibiscus": 0.3}, 0.01],
   [1800, {"kunai": 1, "green_tussock": 1, "mission_grass": 0.5}, 0.03], [120, {"lava_aa": 2, "basalt_heap": 2, "basalt_rock": 2}], ["grit", 0.9, RABAUL_ASH], [0.5, "7a7470"])
st("fiji_dry_forest", "some", "The dry forest of Fiji's leeward side (the hills behind Nadi, Lautoka and Ba, the Sigatoka valley's slopes, Vanua Levu's dry north round Labasa and Bua, the Yasawas and the Mamanucas): what is left of a low, semi-deciduous forest of vesi (the kwila), figs and the rain forest's trees, she-oaks and screw pines on the ridges, beach hibiscus in the gullies, lantana and qato fern in the gaps, mission grass and pitpit on the burnt edges.",
   [260, {"rainforest_tree": 2.5, "kwila": 1.5, "banyan": 0.6, "casuarina": 0.6, "pandanus": 0.6, "beach_hibiscus": 0.4}, 0.05], [500, {"lantana": 1, "pandanus": 0.6, "qato_fern": 0.6}, 0.1],
   [16000, {"mission_grass": 2, "kunai": 1, "pitpit": 1, "green_tussock": 1}, 0.35], [40, {"log_dry": 2, "basalt_rock": 1}], ["leaves", 0.8, "7a5a3a"])
st("fiji_talasiga", "dry", "Talasiga, the sunburnt land of Fiji's leeward hills (the Nausori Highlands' grass slopes behind Nadi and Lautoka, the Sigatoka valley's ridges, the hills round Ba, Tavua and Rakiraki, Vanua Levu's west and north): grass and fern burnt year after year, tall mission grass (an invader, now the main fuel), bracken and thickets of qato fern, pitpit (Miscanthus) in the hollows, a lone she-oak or screw pine, red-brown earth in the erosion scars; green in the wet season, burnt to bare earth and ash from July to October.",
   [10, {"casuarina": 2, "pandanus": 1.5, "kwila": 0.3, "dead_tree": 0.3}, 0.0], [400, {"qato_fern": 4, "lantana": 0.6}, 0.06],
   [32000, {"mission_grass": 4, "bracken": 2, "pitpit": 1.5, "green_tussock": 1.5}, 0.6], [12, {"basalt_rock": 1, "laterite_block": 0.4}], ["grass", 0.8, "8a6448"])
st("fiji_cane_farm", "some", "Fiji's cane belt (the flats and low hills round Nadi, Lautoka, Ba, Tavua and Rakiraki, Labasa's plain on Vanua Levu): sugar cane head-high in every paddock, taro and cassava in the house gardens, she-oaks and screw pines along the drains and the roads; mission grass and grass on the field edges. Near the towns only: breadfruit round the houses, rain trees (monkeypod) along the roads and frangipani (plumeria) at the houses and the temples.",
   [20, {"casuarina": 1, "pandanus": 0.6, "breadfruit": 0.5, "monkeypod": 0.5, "plumeria": 0.3}, 0.03], [30, {"lantana": 1}, 0.02],
   [42000, {"sugar_cane": 6, "cassava": 0.6, "taro": 0.4, "mission_grass": 1.5, "green_tussock": 1}, 0.85], E, ["crop", 0.85, "6a4a34"])

# ---------------- New Caledonia ----------------
st("nc_rainforest", "wet", "The rain forest of New Caledonia (the east coast's valleys from Hienghène to Yaté, the Panié's and the central chain's slopes, the Rivière Bleue, the forests on the Loyalty Islands): a dense, uneven canopy of the island's own trees (the rain forest tree), kauri (Agathis lanceolata and moorei, the Pacific kauri's pictures) standing over it, araucarias (the Cook pine's pictures) on the steep ground, tall tree ferns, figs, screw pines and ferns beneath.",
   [520, {"rainforest_tree": 4, "pacific_kauri": 1.2, "cook_pine": 0.6, "tree_fern": 0.8, "banyan": 0.4}], [900, {"tree_fern": 1.5, "pandanus": 1}, 0.2],
   [8000, {"sword_fern": 2.5, "green_tussock": 0.6}], [50, {"log_wet": 3, "laterite_block": 0.4, "basalt_rock": 0.4}], ["jungle", 1.0, "4a3828"])
st("nc_maquis", "some", "The maquis minier of New Caledonia's ultramafic country (the Grand Sud: the Plaine des Lacs, Prony, the Montagne des Sources; the west coast's massifs, Koniambo, Kopéto, Boulinda and Tiébaghi; the mine scars): a low, hard-leaved, twisted scrub one to four metres high on deep red laterite, much of it endemic and metal-tolerant, araucarias (the Cook pine's pictures) and niaouli (the paperbark) standing over it, qato-like fern (Dicranopteris) and sedge in the gaps, bare red hardpan and ironstone between; stunted is its wild state.",
   [40, {"cook_pine": 1.5, "paperbark": 1.5, "pacific_kauri": 0.3, "dead_tree": 0.3}, 0.02], [2400, {"maquis": 8, "qato_fern": 1, "pandanus": 0.3}, 0.4],
   [6000, {"green_tussock": 1.5}, 0.15], [60, {"laterite_block": 3, "basalt_rock": 1}], ["grit", 0.9, NC_LATERITE], [0.3, NC_LAKESHORE])
st("nc_niaouli_savanna", "dry", "The niaouli savanna of New Caledonia's west coast (the plains and foothills from Koumac and Koné to Bourail, La Foa and Païta): niaouli (Melaleuca quinquenervia, the paperbark) with its white papery bark standing open over speargrass and Themeda (the kangaroo grass), lantana in thickets, the grass burnt in the dry season and grazed by cattle and deer.",
   [50, {"paperbark": 6, "dead_tree": 0.2}, 0.1], [200, {"lantana": 1.5, "pandanus": 0.3}, 0.04],
   [28000, {"speargrass": 3, "kangaroo_grass": 1.5, "kunai": 1, "green_tussock": 1}, 0.6], [8, {"laterite_block": 0.6, "log_dry": 1}], ["grass", 0.8, "a08c5c"])
st("nc_dry_forest", "some", "The last dry sclerophyll forest of New Caledonia's west coast (Pindaï, the Ouen Toro above Nouméa, Tiéa, Népoui, the Gouaro-Deva peninsula): a low, dense forest of the island's own hard-leaved trees (the rain forest tree), kwila and figs, niaouli on its edges, lantana in the gaps, grass and limestone showing.",
   [280, {"rainforest_tree": 3, "kwila": 0.6, "paperbark": 1, "banyan": 0.4}, 0.05], [500, {"lantana": 1, "pandanus": 0.6}, 0.1],
   [12000, {"speargrass": 2, "green_tussock": 1.5}, 0.3], [30, {"log_dry": 2, "limestone_karren": 0.4, "basalt_rock": 0.4}], ["leaves", 0.8, "7a5a3a"])
st("cook_pine_coast", "some", "The coasts of New Caledonia and the Loyalty Islands (the Isle of Pines' Kuto and Kanuméra bays, Ouvéa's long lagoon beach at Fayaoué, Lifou's and Maré's coves, Grande Terre's east coast and its islets): columns of Cook pines (Araucaria columnaris) lining the shore, all leaning toward the equator, she-oaks, tamanu, beach hibiscus, Barringtonia and a few coconut palms, naupaka and screw pines on the dune, white coral sand.",
   [80, {"cook_pine": 3, "casuarina": 1.5, "tamanu": 1, "beach_hibiscus": 1, "barringtonia": 0.6, "coconut_palm": 0.6, "beach_almond": 0.6}, 0.03], [400, {"naupaka": 3, "pandanus": 2.5}, 0.06],
   [3000, {"green_tussock": 1}, 0.05], [8, {"driftwood": 1.5, "limestone_karren": 1}], ["sand", 1.0, CORAL_WHITE])
st("nc_farm", "some", "Farms of New Caledonia (the west coast's cattle stations from Koumac to Païta, the market gardens round Nouméa and La Foa, the tribal gardens of the east coast and the Loyalty Islands): rough pasture with niaouli left standing, yams, taro, cassava and banana in the gardens; speargrass and lantana on the edges. Near the towns only: rain trees (monkeypod) and frangipani (plumeria) along the streets and round the houses.",
   [40, {"paperbark": 2, "monkeypod": 0.3, "plumeria": 0.3}, 0.04], [40, {"lantana": 2}, 0.05],
   [42000, {"pasture": 4, "speargrass": 2, "green_tussock": 1, "cassava": 0.4, "taro": 0.3, "banana": 0.3}, 0.8], E, ["grass", 0.9, "7a8a48"])

# ---------------- the other pack's stands: Australia's, as they are but for these ----------------
AU_DROP = ("indian_banyan", "blackberry")   # neither grows in this box: the Indian banyan is a town tree of other maps,
# and the blackberry keeps south of 28.5 S on Australia's map
AU_KIND_SWAP = {"mangrove": {"rhizophora": 0.4, "avicennia": 0.3, "bruguiera": 0.2, "sonneratia": 0.1}}   # this pack's four mangroves
ABOUT = {
    "tropical_mangrove": "Mangrove forest on the tidal mud of the northern Australian coast and the Trans Fly (the Gulf of Carpentaria's, Arnhem Land's and Cape York's estuaries, the Torres Strait's islands, the Fly's mouth): Rhizophora on stilt roots at the water, Avicennia's grey crowns on the landward flats, Bruguiera and Sonneratia between.",
    "cape_york_woodland": "Stringybark and bloodwood woodland of Cape York and the Trans Fly (Wasur and the Merauke plain's dry country, the Bensbach and the Morehead, Cape York's own over the strait): broad-leaved paperbark, grass trees and cycads, magnetic and cathedral termite mounds, the tall mounds (musamus) of Wasur.",
}
# the other pack's stands that are swapped here: the Brigalow's wheat and its southern swamps belong to its southern half,
# south of this box
SWAP = {"wheat_east": "tropical_pasture", "southern_swamp": "paperbark_swamp"}
PACKS = {"se": SE, "au": AU}

# ---------------- the ecoregions ----------------
R = {}
FROM = {}   # the pack each entry is read from
def region(plain, base=None, **more):
    return dict(dict(base or {}, plain=plain), **more)
def keep(name, pack, from_name=None, **changes):
    """The other pack's entry, its stands swapped as above, then changed (a change to None drops it)."""
    entry = copy.deepcopy(PACKS[pack]["ecoregions"][from_name or name])
    assert "split" not in entry, name
    for ground, value in list(entry.items()):
        if isinstance(value, str):
            entry[ground] = SWAP.get(value, value)
        elif ground in ("open", "dense"):
            value[1] = SWAP.get(value[1], value[1])
        elif ground == "high":
            entry[ground] = [[step[0], SWAP.get(step[1], step[1])] + step[2:] for step in value]
    for ground, value in changes.items():
        if value is None:
            entry.pop(ground, None)
        else:
            entry[ground] = value
    R[name] = entry
    FROM[name] = pack
def split(name, how, at, first, second):
    R[name] = {"split": {"lat": at, "north": first, "south": second}} if how == "lat" else {"split": {"lon": at, "west": first, "east": second}}

# ---- northern Australia north of 23 S: Australia's entries
for name in ("Arnhem Land tropical savanna", "Cape York Peninsula tropical savanna", "Carpentaria tropical savanna", "Central Ranges xeric scrub",
             "Einasleigh upland savanna", "Kimberly tropical savanna", "Mitchell Grass Downs", "Queensland tropical rain forests", "Simpson desert",
             "Victoria Plains tropical savanna"):
    keep(name, "au")
# the Brigalow belt is split on Australia's map at 29 S; only its north half reaches this box, so its entry is the whole
keep("Brigalow tropical savanna", "au", "Brigalow belt, north")
# the Great Sandy-Tanami is split at 22.5 S; both halves reach the box (the south one a strip). Its coast is the
# Kimberley's, west of this box
split("Great Sandy-Tanami desert", "lat", -22.5, "Great Sandy-Tanami desert, north", "Great Sandy-Tanami desert, south")
for half in ("Great Sandy-Tanami desert, north", "Great Sandy-Tanami desert, south"):
    keep(half, "au", coast=None, mangrove=None)

# ---- New Guinea, the Moluccas and the Banda Sea's islands: Southeast Asia's entries, which ran to 141.1 E
for name in ("Vogelkop-Aru lowland rain forests", "Northern New Guinea lowland rain and freshwater swamp forests", "Southern New Guinea lowland rain forests",
             "Biak-Numfoor rain forests", "Yapen rain forests", "Southern New Guinea freshwater swamp forests", "New Guinea mangroves",
             "Trans Fly savanna and grasslands", "Banda Sea Islands moist deciduous forests", "Seram rain forests", "Papuan Central Range sub-alpine grasslands"):
    keep(name, "se")
# the mountains: the valleys' kunai and gardens where the trees are few, the forest where they are many
highland = [[1000, "png_highland_kunai"], [1000, "ng_montane_forest", 0.35], [2800, "papuan_subalpine_grassland"], [2800, "ng_upper_montane_forest", 0.35]]
keep("Central Range Papuan montane rain forests", "se", high=highland)
north_high = [[1000, "png_highland_kunai"], [1000, "ng_montane_forest", 0.35], [2600, "papuan_subalpine_grassland"], [2600, "ng_upper_montane_forest", 0.35]]
keep("Northern New Guinea montane rain forests", "se", high=north_high)
keep("Vogelkop montane rain forests", "se", high=north_high)

# ---- the rest of New Guinea and its islands
papua = {"creek": "tropical_stream", "swamp": "sago_swamp", "coast": "tropical_island_coast", "sand": "tropical_island_coast", "mangrove": "wet_tropic_mangrove",
         "salt": "wet_tropic_mangrove", "farm": "wallacea_papua_garden", "rock": "karst_tower", "open": [0.35, "jhum_regrowth"]}
R["Huon Peninsula montane rain forests"] = region("ng_lowland_rainforest", papua, high=north_high)
split("Southeast Papuan rain forests", "lon", 148.3, "Southeast Papuan rain forests, the Central Province and the Owen Stanleys",
      "Southeast Papuan rain forests, Milne Bay")
R["Southeast Papuan rain forests, the Central Province and the Owen Stanleys"] = region("ng_lowland_rainforest", papua, open=[0.4, "papuan_eucalypt_savanna"],
    rock="pacific_volcanic_crag", high=highland)
R["Southeast Papuan rain forests, Milne Bay"] = region("ng_lowland_rainforest", papua, rock="pacific_volcanic_crag",
    high=[[1000, "ng_montane_forest"], [2600, "ng_upper_montane_forest"]])
R["Louisiade Archipelago rain forests"] = region("ng_lowland_rainforest", papua, rock="pacific_volcanic_crag")
R["Trobriand Islands rain forests"] = region("ng_lowland_rainforest", papua, rock="ryukyu_limestone", open=[0.45, "jhum_regrowth"])
R["Admiralty Islands lowland rain forests"] = region("ng_lowland_rainforest", papua, rock="ryukyu_limestone")
R["New Britain-New Ireland lowland rain forests"] = region("ng_lowland_rainforest", papua, rock="rabaul_ash", high=[[1000, "ng_montane_forest", 0.4]])
R["New Britain-New Ireland montane rain forests"] = region("ng_lowland_rainforest", papua, rock="rabaul_ash",
    high=[[900, "ng_montane_forest"], [1800, "upper_montane_mossy_forest"]])
R["Solomon Islands rain forests"] = region("ng_lowland_rainforest", papua, rock="rabaul_ash", high=[[1000, "island_cloud_forest"]])

# ---- Vanuatu and Fiji
islands = dict(papua, rock="pacific_volcanic_crag")
R["Vanuatu rain forests"] = region("sw_pacific_rainforest", islands, rock="tanna_ash_plain", high=[[900, "island_cloud_forest"]])
R["Fiji tropical moist forests"] = region("sw_pacific_rainforest", islands, open=[0.35, "fiji_talasiga"], high=[[900, "island_cloud_forest"]])
R["Fiji tropical dry forests"] = region("fiji_dry_forest", islands, open=[0.45, "fiji_talasiga"], dense=[0.85, "sw_pacific_rainforest"], farm="fiji_cane_farm",
    high=[[900, "island_cloud_forest", 0.5]])

# ---- New Caledonia: the Grand Sud's ultramafic plateau is maquis; the creeks carry the forest down through it
caledonia = {"creek": "nc_rainforest", "swamp": "paperbark_swamp", "coast": "cook_pine_coast", "sand": "cook_pine_coast", "mangrove": "wet_tropic_mangrove",
             "salt": "wet_tropic_mangrove", "farm": "nc_farm", "rock": "nc_maquis"}
split("New Caledonia rain forests", "lat", -21.75, "New Caledonia rain forests, the north and the chain", "New Caledonia rain forests, the Grand Sud")
R["New Caledonia rain forests, the north and the chain"] = region("nc_rainforest", caledonia, open=[0.4, "nc_maquis"], high=[[1000, "island_cloud_forest"]])
R["New Caledonia rain forests, the Grand Sud"] = region("nc_maquis", caledonia, high=[[1000, "island_cloud_forest", 0.6]])
R["New Caledonia dry forests"] = region("nc_niaouli_savanna", caledonia, dense=[0.8, "nc_dry_forest"], creek="nc_dry_forest")

for name in R:
    R[name] = {k: v for k, v in R[name].items() if v is not None}
    FROM.setdefault(name, "new")

# every ecoregion of the map, and nothing else but the halves of the splits
halves = {h for r in R.values() if "split" in r for h in list(r["split"].values())[1:]}
assert set(MAPPED) == set(R) - halves, (set(MAPPED) - set(R), set(R) - halves - set(MAPPED))

# the stands: Australia's that the entries name, then the ones written here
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
S = {}
for stand in sorted(used - set(NEW)):
    assert stand in AU["stands"], stand + ": a Southeast Asia stand not written again with this pack's kinds"
    s = copy.deepcopy(AU["stands"][stand])
    for layer in ("tree", "shrub", "ground", "thing"):
        kinds = {}
        for kind, share in s[layer][1].items():
            if kind in AU_DROP:
                continue
            for into, part in AU_KIND_SWAP.get(kind, {kind: 1.0}).items():
                kinds[into] = round(kinds.get(into, 0) + share * part, 3)
        s[layer][1] = kinds
    if stand in ABOUT:
        s["about"] = ABOUT[stand]
    S[stand] = s
for name, stand in NEW.items():
    assert name in used, name
    S[name] = stand
for name in ABOUT:
    assert name in S, name

USED = {kind for s in S.values() for layer in ("tree", "shrub", "ground", "thing") for kind in s[layer][1]}
# where a kind grows: outside its box a stand's next kind takes its place (flora.gd). Australia's limits are kept where
# they still cut something in this box (130.8-179.95 E, 0 to 23 S) but for two: its sugar cane (Queensland's cane
# coast east of 145 E there) is a garden crop of New Guinea and Fiji here, and its tree ferns (east of 140 E there)
# grow in the Bird's Head's mountains too. Four are new
def cuts(box):
    for i in range(50):
        for j in range(24):
            lon, lat = 130.8 + i * 49.15 / 49, 0.0 - j * 23.0 / 23
            inside = all((side == "north_of" and lat > v) or (side == "south_of" and lat < v) or (side == "east_of" and lon > v) or
                         (side == "west_of" and lon < v) for side, v in box.items() if side != "or_south_of")
            if not inside and "or_south_of" in box:
                inside = lat < box["or_south_of"]
            if not inside:
                return True
    return False
LIMITS = {}
for kind, box in AU["limits"].items():
    if kind in USED and kind not in ("sugar_cane", "tree_fern") and cuts(box):
        LIMITS[kind] = box
LIMITS["cook_pine"] = {"south_of": -19.5, "east_of": 163.5, "west_of": 168.3}   # Araucaria columnaris: New Caledonia and the Loyalty Islands
LIMITS["klinki"] = {"west_of": 148.1}   # Araucaria hunsteinii: mainland New Guinea (to the Huon Peninsula), not New Britain
LIMITS["binuang"] = {"west_of": 163.0}  # Octomeles: west of the Solomons' east end; not Vanuatu, Fiji or New Caledonia
LIMITS["maquis"] = {"south_of": -19.5, "east_of": 163.5, "west_of": 168.3}   # the ultramafic scrub is New Caledonia's own
for kind in LIMITS:
    assert kind in USED, kind

MISSING = sorted(USED - PAINTED)
UNUSED = sorted(PAINTED - USED)

ABOUT_TEXT = open(os.path.join(HERE, 'about.txt')).read().strip()
data = {"format": 1, "about": ABOUT_TEXT}
data["layers"] = copy.deepcopy(SE["layers"])
data["telling"] = dict(SE["telling"])
floors = dict(SE["floors"])
floors["about"] = SE["floors"]["about"].split(" The colours are ")[0] + " The colours are Muse's reviewed ground samples where there is one (the Eastern Highlands' red-brown earth under the highland gardens, New Caledonia's red laterite under the maquis, Rabaul's pale weathered ash and Tanna's near-black ash under the volcanoes, Fiji's and Samoa's coral sand on the beaches), Australia's own for its stands, and the forest floors and the other stands' ground picked to sit beside them."
data["floors"] = floors
scarce = {"about": AU["scarce"]["about"]}
scarce.update({kind: share for kind, share in AU["scarce"].items() if kind != "about" and kind in USED})
data["scarce"] = scarce   # only the kinds this pack has
data["patchiness"] = SE["patchiness"]
data["limits"] = LIMITS
data["creeks"] = SE["creeks"]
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
print("written", len(S), "stands (", len(NEW), "written here,", len(REDONE), "of them Southeast Asia's redone )", len(R), "regions", len(LIMITS), "limits")
print("kinds:", len(USED), " ".join(sorted(USED)))
if MISSING:
    print("NOT IN sprites.json (add to SERVE_IN_MELANESIA_FROM_ELSEWHERE):", len(MISSING), " ".join(MISSING))
if UNUSED:
    print("in sprites.json but unused:", " ".join(UNUSED))
