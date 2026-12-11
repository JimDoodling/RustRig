"""Writes Southeast Asia's what-grows-where table (game/data/maps/southeast_asia/country.json): run python3 make.py, then
check_country.py on the pack folder. Written by a helper on East Asia's pattern, 2026-12-11.
Some of this box is also in another pack's: Myanmar, Aceh, the Andamans and the Nicobars are in South Asia's; northern
Indochina, Hainan, Taiwan's south tip, the Guangdong coast and Luzon's north in East Asia's; Arnhem Land in Australia's.
Those entries and stands are the other packs' own, read from their country.json, with their descriptions trimmed or
widened to this box. Where an ecoregion runs on past the other pack's edge it is cut at that edge (Sumatra's at 4 N,
South Asia's southern edge; Luzon's and the Indochina mangroves at 18 N, East Asia's; the Myanmar coast's mangroves and
the Tenasserim forest at 10 N, Myanmar's southern tip): the other pack's entry on its own side, a new one beyond.
Sundaland, Java and Bali, the Lesser Sundas and Timor, Sulawesi, the Moluccas, New Guinea, the Philippines, the Khorat,
the Chao Phraya and Mekong plains, Tonle Sap, the Cardamoms and the south of Vietnam are new. The reasoning is in
about.txt and in each stand's about."""
import copy
import json
import os
HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, '..', '..', '..', 'game', 'data', 'maps')
OUT = os.path.join(GAME, 'southeast_asia', 'country.json')
SA = json.load(open(os.path.join(GAME, 'south_asia', 'country.json')))
EA = json.load(open(os.path.join(GAME, 'east_asia', 'country.json')))
AU = json.load(open(os.path.join(GAME, 'australia', 'country.json')))
MAPPED = [name for name in json.load(open(os.path.join(GAME, 'southeast_asia', 'map.json')))["country"]["ecoregions"] if name != "none"]
NEW = {}
def st(name, creeks, about, tree, shrub, ground, thing, floor, stones=None):
    d = {"creeks": creeks, "about": about, "tree": tree, "shrub": shrub, "ground": ground, "thing": thing}
    if stones: d["stones"] = stones
    d["floor"] = floor
    assert name not in NEW and name not in SA["stands"] and name not in EA["stands"] and name not in AU["stands"], name
    NEW[name] = d
E = [0, {}]
# ground colours: Muse's reviewed samples where there is one (2026-12-10-asia-ground-beaches-and-names-v2.md)
RED_CLAY = "d07858"    # South-east Asia's red earth (Ratanakiri's basalt red earth)
ASH = "776f62"         # Indonesian volcanic ash (the Tengger Sand Sea at Bromo)
# not reviewed samples, picked to sit beside them
WHITE_SAND = "e2d8c0"   # the kerangas' bleached quartz sand
PEAT = "2c2219"         # the peat swamps' black water and peat
LIMESTONE = "a3a09a"
GRANITE = "6e6962"

# ---------------- Sundaland: Borneo, Sumatra south of Aceh, the Malay Peninsula, southern Thailand ----------------
st("sunda_lowland_dipterocarp", "wet", "The lowland and hill dipterocarp rain forest of Sundaland (Borneo's Danum Valley, Maliau's rim, the Crocker's foothills, Kalimantan's interior, Sarawak's Lambir and Gunung Mulu's lowlands, Sumatra's Bukit Tiga Puluh, Kerinci Seblat's foot, Way Kambas, the Malay Peninsula's Taman Negara, Endau-Rompin and Belum, southern Thailand's Khao Sok, the Mentawai islands): the tallest tropical forest on earth, a closed canopy at thirty to forty-five metres with the yellow, red and white meranti and keruing (the dipterocarp) standing clear of it to sixty, seventy and on Danum's ridges near a hundred metres, buttress roots higher than a man, strangling figs (the banyan), rattan and climbing palms, wild ginger, ferns and seedlings in the green dusk beneath, logs rotting where the giants fell.",
   [640, {"dipterocarp": 4, "rainforest_canopy": 3, "rainforest_tree": 2, "banyan": 0.4, "sugar_palm": 0.2}], [950, {"rattan": 2.5, "wild_ginger": 2, "pandanus": 0.4, "bamboo": 0.3, "fan_palm": 0.3}, 0.2],
   [7000, {"sword_fern": 2, "green_tussock": 1}], [70, {"log_wet": 4, "granite_mossy": 0.6, "limestone_karren": 0.2}], ["jungle", 1.0, "4a3828"])
st("peat_swamp_forest", "wet", "The peat swamp forest of the Sunda shelf's coastal plains (Sumatra's east coast from Riau to Jambi and South Sumatra, Borneo's Sebangau, Tanjung Puting and the Kapuas' and the Kahayan's lower plains, Sarawak's and Brunei's alan forest, the Malay Peninsula's Pekan and North Selangor swamps): forest standing on peat metres deep, the ground soft and the streams black as tea, ramin, jelutong and meranti (the rain forest trees and the dipterocarp), tall alan in Sarawak's domes, screw pines and stilted palms in the wet, pitcher plants and ferns, the trees lower and thinner toward the middle of each dome.",
   [520, {"rainforest_tree": 4, "rainforest_canopy": 1.5, "dipterocarp": 1, "sugar_palm": 0.3, "dead_tree": 0.2}], [900, {"pandanus": 3, "rattan": 1, "fan_palm": 0.4}, 0.15],
   [9000, {"sword_fern": 3, "reeds": 1, "green_tussock": 0.6}], [30, {"log_wet": 3}], ["mud", 1.0, PEAT])
st("burnt_peatland", "wet", "Drained and burnt peat (the cut-over swamps of Riau, Jambi and Central Kalimantan, the old Mega Rice Project's canals, the fire scars of the dry years): open ground of ferns and sedge on the black peat, grey dead trees standing in rows, gelam paperbark coming back (the paperbark is the same tree), Macaranga and other softwoods (the rain forest tree), screw pines along the canals, lalang on the drier edges, smoke in a dry August.",
   [60, {"dead_tree": 3, "paperbark": 2, "rainforest_tree": 1}, 0.02], [500, {"pandanus": 2, "melaleuca_scrub": 1}, 0.1],
   [22000, {"bracken": 4, "reeds": 2, "lalang": 1.5, "green_tussock": 1}, 0.5], [25, {"log_dry": 2, "log_wet": 1}], ["mud", 0.9, "2a221c"])
st("kerangas_forest", "wet", "The heath forest (kerangas) of Borneo and the Sunda shelf's white sands (Sarawak's Bako and the Bario plateau's edge, Brunei's Badas, Kalimantan's Sebangau and Katingan sand ridges, Bangka and Belitung): a dense, even pole forest twelve to twenty metres high on bleached white sand, thin trunks close together, Gymnostoma (the casuarina's pictures), Tristaniopsis, Dacrydium and a few small dipterocarps (the rain forest tree and the dipterocarp), the light hard and bright, the floor a mat of roots and leathery leaves over the sand, pitcher plants and ant plants, tea-black streams.",
   [900, {"rainforest_tree": 4, "casuarina": 1.5, "dipterocarp": 0.4, "tea_tree": 0.6}], [1200, {"melaleuca_scrub": 1.5, "pandanus": 1, "heath": 0.6, "rattan": 0.4}, 0.2],
   [6000, {"sword_fern": 1.5, "green_tussock": 1.5, "moss_carpet": 0.4}], [20, {"log_wet": 2}], ["jungle", 0.7, "6a5438"])
st("kerangas_padang", "dry", "The open white-sand heaths (padang) of Borneo, Bangka and Belitung (where the heath forest was burnt or the tin dredges left bare sand, Belitung's and Bangka's tailings, Kalimantan's sand ridges, Sarawak's Bako plateau): bleached quartz sand, a low scrub of Leptospermum (the tea tree is the same genus), Melaleuca and Baeckea, screw pines and stunted Gymnostoma (the casuarina), sedge and pitcher plants in the damp, bare sand between, granite boulders on Belitung.",
   [40, {"casuarina": 2, "tea_tree": 1.5, "rainforest_tree": 0.4}, 0.02], [700, {"melaleuca_scrub": 2, "heath": 1.5, "pandanus": 1, "tea_tree": 0.8}, 0.12],
   [5000, {"green_tussock": 2, "reeds": 0.6, "dry_grass": 0.6}, 0.08], [10, {"granite_boulder": 2, "log_dry": 0.5}], ["sand", 0.9, WHITE_SAND])
st("sunda_montane_forest", "wet", "The lower montane forest of the Sunda islands and the Malay Peninsula (about 900-1800 m: Borneo's Crocker Range, Kelabit highlands and Maliau Basin, Kinabalu's and Trus Madi's middle slopes, Sumatra's Bukit Barisan from Kerinci to Dempo, the Main Range at Fraser's Hill, Cameron and Genting, Java's and Bali's volcanoes from Gede-Pangrango and Halimun to Ijen and Batukaru): evergreen oaks and chestnuts (the evergreen oak), laurels (the camphor tree), Agathis and podocarps among them (the rain forest tree), Altingia rising tall on Java, the canopy lower and the trunks hung with moss and orchids as the cloud comes down, tree ferns, rhododendrons, rattan, wild ginger and gingers, bamboo in the gaps.",
   [600, {"evergreen_oak": 3.5, "camphor_tree": 2, "rainforest_tree": 2, "rainforest_canopy": 0.6, "tree_fern": 0.6}], [900, {"tree_fern": 1.2, "rattan": 0.6, "wild_ginger": 1, "bamboo": 0.4, "rhododendron_scrub": 0.4}, 0.15],
   [8000, {"sword_fern": 3, "green_tussock": 1, "moss_carpet": 0.6}], [70, {"log_wet": 3, "granite_mossy": 2}], ["leaves", 1.0, "4a3a2a"])
st("upper_montane_mossy_forest", "wet", "The mossy forest of the high ridges (above about 1500-2000 m: Kinabalu's and Mulu's upper slopes, Murud and the Kelabit's peaks, the Main Range's Gunung Brinchang and Tahan, Kerinci's and Leuser's upper slopes, Sulawesi's Lore Lindu and Latimojong, the Philippines' Pulag, Apo, Kitanglad and Halcon, Seram's Binaia): stunted, gnarled trees six to twelve metres high, every trunk and branch thick with moss, Dacrydium and Phyllocladus (the hinoki's pictures), myrtles (the tea tree), oaks, rhododendrons and Vaccinium (the rhododendron and the blueberry heath), tree ferns, pitcher plants, the ground a spongy mat of moss and roots, cloud most of the day.",
   [700, {"evergreen_oak": 2, "tea_tree": 1.5, "hinoki": 1.2, "rainforest_tree": 1, "tree_fern": 0.6}], [1300, {"rhododendron_scrub": 2, "rhododendron": 1, "blueberry_heath": 1, "tree_fern": 1, "sasa": 0.3}, 0.25],
   [9000, {"moss_carpet": 3, "sword_fern": 2, "green_tussock": 0.6}], [60, {"log_wet": 2, "granite_mossy": 3}], ["moss", 0.9, "4a4630"])
st("kinabalu_summit", "some", "The summit of Kinabalu (above about 2900 m): bare grey granite plates and pinnacles, Low's Peak and the Donkey's Ears, the last trees crouching in the cracks, a dwarf scrub of Leptospermum (the tea tree), Dacrydium and rhododendrons, Kinabalu's own sedges, grasses and buttercups on the thin soil, rain sheeting off the rock, frost on clear nights.",
   [20, {"tea_tree": 2, "hinoki": 0.6}, 0.0], [700, {"tea_tree": 2, "rhododendron_scrub": 2, "heath": 1}, 0.1],
   [5000, {"alpine_meadow": 2, "green_tussock": 2, "moss_carpet": 1}, 0.1], [300, {"granite_sheet": 4, "granite_tor": 1.5, "granite_boulder": 2}], ["rock", 0.9, "7a7670"], [0.6, "8a8680"])
st("sunda_estate_farm", "wet", "The farmed lowlands of the Malay Peninsula, southern Thailand, Sumatra south of Aceh and Borneo (Johor's, Perak's and Selangor's estates, Kedah's and Perlis' rice bowl, Songkhla's and Surat Thani's rubber, Riau's, Jambi's and North Sumatra's oil palm, Lampung's farms, Sabah's east coast from Sandakan to Tawau, Sarawak's Miri and Bintulu, Kalimantan's river plains): oil palm estates by the hundred square kilometres and rubber trees, both at their full wild height (rubber to thirty metres and more, oil palm to twenty), coconut along the coasts, rice paddies on the river plains, the kampung's fruit trees (shown by the mango), banana and cassava in the gardens; lalang and grass on the fallows and the field edges. Near the towns only: a planted Indian banyan by the temple or the square, rain trees (monkeypod) along the roads and frangipani (plumeria) at the temples, graves and houses.",
   [110, {"oil_palm": 4, "rubber_tree": 2.5, "coconut_palm": 1, "mango_tree": 0.3, "areca_palm": 0.2, "monkeypod": 0.4, "plumeria": 0.3}, 0.06], [40, {"bamboo": 0.6, "pandanus": 0.3}, 0.02],
   [40000, {"rice_paddy": 3, "cassava": 0.6, "banana": 0.6, "lalang": 1, "green_tussock": 1}, 0.8], [1, {"log_dry": 1}], ["crop", 0.8, "6a4a34"])
st("sunda_highland_farm", "some", "Farms of the islands' cool highlands (the Cameron Highlands, Kinabalu's Kundasang, Sumatra's Karo plateau round Berastagi and Kerinci's tea, Java's Puncak, Dieng, Pangalengan and the Tengger's slopes, Bali's Bedugul): tea on the slopes (the tea rows), terraced vegetables and potatoes, cabbages and spring onions (shown by the potato), rice in the valley bottoms, casuarina and eucalyptus along the ridges and the roads, the forest's edge above; grass on the terrace banks.",
   [30, {"casuarina": 2, "eucalyptus": 0.6, "evergreen_oak": 0.4, "tree_fern": 0.3}, 0.03], [30, {"bamboo": 0.6, "lantana": 0.3}, 0.02],
   [40000, {"tea_rows": 2, "potato": 2, "rice_paddy": 1, "rice_terraces": 0.6, "green_tussock": 1, "red_oat_grass": 0.3}, 0.8], [1, {"basalt_rock": 1}], ["crop", 0.85, "5a4636"])

# ---------------- Java and Bali ----------------
st("java_lowland_forest", "wet", "The last lowland rain forest of Java and Bali (Ujung Kulon's peninsula, Meru Betiri, Alas Purwo, Bali Barat's wetter slopes, the forest round Halimun's foot): figs and the rain forest's trees, few dipterocarps (Java has few), Arenga sugar palms thick in Ujung Kulon's understorey, bamboo, rattan, screw pines toward the shore, banteng and peacocks on the grazing grounds.",
   [520, {"rainforest_canopy": 2.5, "rainforest_tree": 3, "banyan": 0.6, "sugar_palm": 1, "dipterocarp": 0.3}], [900, {"rattan": 1.5, "bamboo": 1, "wild_ginger": 1, "pandanus": 0.6}, 0.2],
   [8000, {"sword_fern": 2, "green_tussock": 1, "lalang": 0.3}], [50, {"log_wet": 3, "basalt_rock": 0.6}], ["jungle", 1.0, "4a3a2a"])
st("java_teak_monsoon_forest", "some", "The monsoon forest of eastern and central Java's dry lowlands and limestone hills (the Kendeng and Rembang hills, Blora's, Bojonegoro's and Ngawi's teak forests, Baluran's slopes, Madura's, Nusa Penida's and western Bali's dry hills): teak at its full wild height, bare in the long dry season, with the dry tropical trees, Schleichera and tamarind (the dry tropical tree), lontar palms (the palmyra palm) and acacia (the gum arabic tree) in Baluran's savanna edges, bamboo clumps, grass burnt brown by September, limestone showing.",
   [380, {"teak": 5, "tropical_dry_tree": 2, "palmyra_palm": 0.3, "gum_arabic": 0.3, "dead_tree": 0.1}, 0.06], [500, {"bamboo": 1.5, "lantana": 1}, 0.1],
   [16000, {"red_oat_grass": 2, "lalang": 2, "dry_grass": 1.5, "green_tussock": 1}, 0.35], [40, {"log_dry": 2, "limestone_floaters": 1, "limestone_karren": 0.4}], ["leaves", 0.8, "7a5a3a"])
st("java_kampung_garden", "wet", "The village gardens of Java and Bali (pekarangan and talun, round every desa from Banten to Bali's Tabanan and Gianyar): a many-storeyed garden forest of coconut, jackfruit, durian and mango (the mango), Falcataria and other planted softwoods (the rain forest tree), bamboo groves, banana and areca, cassava and taro beneath, the red-tiled roofs hidden under it; grass and herbs between. Near the towns only: a planted Indian banyan by the temple or the square, rain trees (monkeypod) along the roads and frangipani (plumeria) at the temples, graves and houses.",
   [260, {"coconut_palm": 3, "mango_tree": 1.5, "rainforest_tree": 1.5, "areca_palm": 0.8, "sugar_palm": 0.3, "banyan": 0.2, "indian_banyan": 0.2, "monkeypod": 0.4, "plumeria": 0.5}, 0.05], [700, {"bamboo": 2, "lantana": 0.4}, 0.1],
   [16000, {"green_tussock": 3, "lalang": 1, "sword_fern": 0.6}, 0.35], [2, {"log_wet": 1}], ["jungle", 0.6, "5a4430"])
st("java_sawah_farm", "wet", "The rice country of Java, Bali and Lombok's plains (the north coast from Karawang to Indramayu, the Solo and Brantas valleys, the plains round Yogyakarta, Klaten and Kediri, Bali's subak terraces at Jatiluwih and Tegallalang, Lombok's central plain): sawah flooded green or gold in every season, two or three crops a year, terraced up the volcano slopes in Bali and the Priangan, sugar cane in East Java, maize, cassava and tobacco in the dry season, coconut and bamboo along the village edges; grass on the bunds. Near the towns only: a planted Indian banyan by the temple or the square, rain trees (monkeypod) along the roads and frangipani (plumeria) at the temples, graves and houses.",
   [26, {"coconut_palm": 2, "bamboo": 1, "mango_tree": 0.6, "banyan": 0.3, "indian_banyan": 0.2, "monkeypod": 0.4, "plumeria": 0.3}, 0.03], [30, {"bamboo": 0.6}, 0.02],
   [46000, {"rice_paddy": 5, "rice_terraces": 1.2, "sugar_cane": 0.8, "corn": 0.6, "cassava": 0.4, "green_tussock": 0.8}, 0.88], E, ["mud", 0.8, "4a4232"])
st("java_casuarina_upper", "some", "The high volcano belt of Java, Bali and Lombok (about 1800-3000 m: Bromo-Tengger's rim and Semeru's flanks, Arjuno-Welirang, Lawu, Merbabu, Sumbing, Gede's Alun-Alun Suryakencana, Ijen's plateau, Agung's and Rinjani's upper slopes): open stands of mountain casuarina (cemara gunung, the casuarina's pictures) fifteen to twenty-five metres high over grassland, Javanese edelweiss (shown by the everlasting) grey-white on the ash and the crater rims, Vaccinium and Myrica scrub (the blueberry heath and the tea tree), fire scars, cold nights.",
   [120, {"casuarina": 6, "tea_tree": 0.6, "evergreen_oak": 0.3, "dead_tree": 0.3}, 0.03], [600, {"everlasting": 2, "blueberry_heath": 1.5, "tea_tree": 1, "rhododendron_scrub": 0.4}, 0.1],
   [18000, {"green_tussock": 3, "red_oat_grass": 1.5, "alpine_meadow": 1, "dry_grass": 1}, 0.4], [60, {"basalt_rock": 2, "basalt_heap": 1, "log_dry": 0.6}], ["grass", 0.8, "6a6650"])
st("volcano_ash_field", "dry", "The bare tops and fresh flows of the archipelago's volcanoes (Semeru, Bromo's cone, Merapi, Kelud, Raung, Sinabung, Kerinci's summit, Agung, Rinjani's rim, Tambora's crater, Mayon's and Pinatubo's ash, Taal, Lokon, Gamalama, Banda Api): grey ash and cinders, lava blocks and old flows, the scars of the last eruption, a tuft of grass, a fern or a Javanese edelweiss (the everlasting) here and there, fumaroles' yellow stains.",
   [2, {"casuarina": 1, "dead_tree": 1}, 0.0], [60, {"everlasting": 1.5, "tea_tree": 0.5}, 0.01],
   [1500, {"dry_grass": 1.5, "green_tussock": 1, "bracken": 0.4}, 0.02], [120, {"lava_aa": 3, "basalt_heap": 2, "basalt_rock": 2}], ["grit", 0.9, ASH], [0.5, "5a564e"])
st("volcanic_sand", "dry", "The grey volcanic sand and ash plains (the Tengger caldera's Sand Sea under Bromo, Parangkusumo's dunes on Java's south coast, the black sand beaches of Java's and Bali's south and the lahar plains of Pinatubo and Merapi): dark grey sand rippled by the wind, tufts of grass, a few casuarinas and Javanese edelweiss (the everlasting), spinifex runners on the beaches, driftwood.",
   [3, {"casuarina": 1}, 0.0], [40, {"everlasting": 1, "pandanus": 0.4}, 0.01],
   [2500, {"dune_grass": 2, "dry_grass": 1.5, "green_tussock": 0.5}, 0.03], [4, {"basalt_rock": 1, "driftwood": 1}], ["sand", 1.0, ASH])

# ---------------- the Lesser Sundas and Timor ----------------
st("lesser_sunda_monsoon_forest", "some", "The dry monsoon forest of the Lesser Sundas and the Banda Sea's islands (Lombok's south, Sumbawa's, Flores', Komodo's, Rinca's, Alor's and Wetar's slopes, Sumba's and Timor's gullies, Tanimbar, Kai and Babar): deciduous trees bare for half the year, the dry tropical trees with tamarind, kapok (the ceiba) and Sterculia, lontar and gebang palms (the palmyra palm), Eucalyptus alba's white trunks (shown by the ghost gum) and acacia (the gum arabic tree) on the drier ridges, bamboo in the gullies, grass burnt every dry season, Komodo's dragons on the grassy slopes.",
   [300, {"tropical_dry_tree": 4, "palmyra_palm": 1, "ceiba": 0.4, "ghost_gum": 0.6, "gum_arabic": 0.4, "rainforest_tree": 0.6}, 0.05], [400, {"bamboo": 1, "lantana": 1, "boscia_shrub": 0.4}, 0.08],
   [16000, {"red_oat_grass": 2.5, "speargrass": 1.5, "dry_grass": 1.5, "lalang": 1}, 0.35], [40, {"log_dry": 2, "limestone_floaters": 1, "basalt_rock": 0.6}], ["leaves", 0.7, "7a5a3a"])
st("lesser_sunda_savanna", "dry", "The savanna of the Lesser Sundas, Timor and the dry islands (Sumba's rolling grass hills, Timor's and Rote's lowlands, Komodo's and Rinca's grassy slopes, Sumbawa's Dompu and Bima, Flores' east, the Banda islands' dry sides; also Yap's grassy uplands): a gold and tan sea of Themeda and black speargrass (the red oat grass and the speargrass), lontar palms standing alone and in groves (the palmyra palm), Eucalyptus alba's white trunks (the ghost gum), acacia and Ziziphus (the gum arabic tree), limestone showing on the slopes, horses and buffalo grazing, the grass burnt to black in the dry season.",
   [20, {"palmyra_palm": 2.5, "ghost_gum": 1.5, "gum_arabic": 1, "tropical_dry_tree": 0.6}, 0.0], [120, {"lantana": 1, "boscia_shrub": 0.6, "gum_arabic": 0.4}, 0.02],
   [30000, {"red_oat_grass": 4, "speargrass": 2.5, "dry_grass": 2, "lalang": 0.6}, 0.6], [12, {"limestone_floaters": 1.5, "limestone_karren": 0.6, "termite_cone": 0.3}], ["grass", 0.8, "a89464"])
st("timor_highland_eucalypt", "some", "The mountain eucalypt forest of Timor, Wetar and Flores' east (about 1200-2900 m: Mutis and Ramelau, Kabalaki, Tatamailau's slopes): open stands of Eucalyptus urophylla (the eucalyptus' pictures) tall over grassland, with mountain casuarina in the gullies, a few podocarps and laurels, fern and grass beneath, cattle grazing, cloud on the tops.",
   [220, {"eucalyptus": 6, "casuarina": 1, "evergreen_oak": 0.4, "rainforest_tree": 0.3}, 0.04], [300, {"blueberry_heath": 0.6, "lantana": 0.6, "tree_fern": 0.3}, 0.06],
   [20000, {"red_oat_grass": 2, "green_tussock": 2, "bracken": 1, "speargrass": 0.6}, 0.45], [40, {"limestone_floaters": 1, "log_dry": 1}], ["leaves", 0.7, "8a6a48"])
st("lesser_sunda_farm", "some", "Farms of the Lesser Sundas and Timor (Lombok's south and east, Sumbawa's Bima plain, Flores' Ruteng with its spider-web rice fields and Ende's valleys, Sumba's and Timor's maize gardens, Rote's lontar country, Dili's and Baucau's fields): maize and dry rice on the hill gardens, wet rice in the valleys and spread in rings round Ruteng's villages, cassava, lontar and coconut palms, mango and tamarind round the houses; grass on the fallows. Near the towns only: a planted Indian banyan by the temple or the square, rain trees (monkeypod) along the roads and frangipani (plumeria) at the temples, graves and houses.",
   [24, {"palmyra_palm": 1.5, "coconut_palm": 1.5, "mango_tree": 0.8, "tropical_dry_tree": 0.6, "indian_banyan": 0.2, "monkeypod": 0.3, "plumeria": 0.5}, 0.03], [30, {"lantana": 0.6, "bamboo": 0.4}, 0.02],
   [40000, {"corn": 3, "rice_paddy": 2, "rice_terraces": 0.6, "cassava": 1, "red_oat_grass": 0.8, "green_tussock": 0.6}, 0.82], [1, {"limestone_floaters": 1}], ["crop", 0.85, "8a6448"])

# ---------------- Sulawesi and the Moluccas ----------------
st("sulawesi_lowland_forest", "wet", "The lowland rain forest of Sulawesi and its islands (Tangkoko, Bogani Nani Wartabone, the lower Lore Lindu, Morowali, the south-east's forests, the Togeans, Buton, the Sangihe and Talaud islands): a tall forest of figs, Pometia, Canarium and ebony (the rain forest trees, the canopy tree and the banyan) with only a few dipterocarps, Wallace's line being crossed, sugar palms and rattan, screw pines, limestone outcrops in the south.",
   [560, {"rainforest_canopy": 2.5, "rainforest_tree": 3.5, "banyan": 1, "sugar_palm": 0.6, "dipterocarp": 0.2}], [900, {"rattan": 2, "pandanus": 1, "wild_ginger": 1, "bamboo": 0.4}, 0.2],
   [8000, {"sword_fern": 2, "green_tussock": 1}], [50, {"log_wet": 3, "limestone_karren": 0.6}], ["jungle", 1.0, "4a3a2a"])
st("wallacea_montane_forest", "wet", "The mountain forest of Sulawesi and the Moluccas (about 1000-2200 m: Lore Lindu's and Latimojong's slopes, the Quarles range, Mekongga, Halmahera's, Seram's and Buru's mountains): evergreen oaks and chestnuts (the evergreen oak), laurels (the camphor tree), Agathis and podocarps (the rain forest tree and the hinoki), tree ferns, rhododendrons and pitcher plants, moss thick on every trunk higher up.",
   [600, {"evergreen_oak": 3, "camphor_tree": 1.5, "rainforest_tree": 2, "hinoki": 0.5, "tree_fern": 0.6}], [900, {"tree_fern": 1, "rattan": 0.8, "wild_ginger": 0.6, "rhododendron_scrub": 0.4}, 0.15],
   [8000, {"sword_fern": 2.5, "green_tussock": 1, "moss_carpet": 0.6}], [60, {"log_wet": 3, "granite_mossy": 1.5}], ["leaves", 1.0, "4a3a2a"])
st("sulawesi_farm", "wet", "Farms of Sulawesi (the rice plains round Makassar, Sidrap and Bone, Toraja's terraces round Rantepao, Gorontalo's maize, Minahasa's coconut and clove country, Palu's and Kendari's valleys): rice paddies on the plains and terraced in the Toraja hills, maize on the slopes, coconut along every coast, cacao and clove gardens (not drawn: the rain forest trees stand in for the garden trees), sugar palms and bamboo round the villages; lalang and grass on the fallows. Near the towns only: a planted Indian banyan by the temple or the square, rain trees (monkeypod) along the roads and frangipani (plumeria) at the temples, graves and houses.",
   [36, {"coconut_palm": 3, "sugar_palm": 1, "rainforest_tree": 0.6, "mango_tree": 0.4, "monkeypod": 0.3, "plumeria": 0.3}, 0.04], [40, {"bamboo": 1, "lantana": 0.3}, 0.02],
   [42000, {"rice_paddy": 3, "rice_terraces": 0.8, "corn": 2, "cassava": 0.5, "lalang": 0.8, "green_tussock": 0.6}, 0.84], E, ["crop", 0.8, "6a4a38"])
st("moluccan_rainforest", "wet", "The rain forest of the Moluccas (Halmahera's, Seram's and Buru's lowlands and hills, Bacan, Obi, Morotai, the Sula islands): a tall forest of Canarium, Pometia and figs (the canopy tree, the rain forest tree and the banyan), the wild nutmeg and clove's own forest, Eucalyptus deglupta's rainbow trunks along the rivers (not drawn), rattan and screw pines, sago groves in every wet hollow, birds of paradise in the canopy.",
   [540, {"rainforest_canopy": 2.5, "rainforest_tree": 3.5, "banyan": 1, "sugar_palm": 0.6}], [900, {"rattan": 2, "pandanus": 1.5, "wild_ginger": 0.8, "fan_palm": 0.4}, 0.2],
   [8000, {"sword_fern": 2.5, "green_tussock": 1}], [50, {"log_wet": 3, "basalt_rock": 0.4, "limestone_karren": 0.3}], ["jungle", 1.0, "4a3a2a"])
st("sago_swamp", "wet", "The sago swamps of the Moluccas and New Guinea (the Mamberamo's and the Digul's plains, the Asmat coast's backswamps, the Bintuni and Kamundan lowlands, Seram's and Halmahera's wet hollows, the Mentawai's and Siberut's swamps): thickets of sago palm (shown by the sugar palm, its near kin in looks) with their stems in black water, screw pines, swamp trees and paperbarks (the rain forest tree and the paperbark), reeds and ferns, the water still and brown.",
   [380, {"sugar_palm": 5, "rainforest_tree": 2, "paperbark": 1, "dead_tree": 0.2}, 0.1], [700, {"pandanus": 3, "nipa_palm": 0.6, "rattan": 0.6}, 0.15],
   [14000, {"reeds": 2.5, "sword_fern": 2, "green_tussock": 1, "cattail": 0.6}, 0.4], [10, {"log_wet": 2}], ["mud", 1.0, "322a20"])
st("wallacea_papua_garden", "wet", "Gardens and farms of the Moluccas and lowland New Guinea (Ambon's and Ternate's clove and nutmeg slopes, Halmahera's coconut coasts, Sorong's, Manokwari's, Nabire's and Jayapura's valleys, the Merauke plain's new rice and the Trans Fly's villages, the Aru and Kai islands): coconut along every shore, sago, banana, cassava and sweet potato (the potato) in the gardens, wet rice on the Merauke plain, oil palm (left out here: it is new and patchy), the clove and nutmeg trees (the rain forest tree) in Ambon's and Banda's hills; grass and lalang on the fallows.",
   [40, {"coconut_palm": 3, "sugar_palm": 1, "rainforest_tree": 0.8, "mango_tree": 0.4}, 0.04], [40, {"pandanus": 0.6, "bamboo": 0.4}, 0.02],
   [40000, {"banana": 2, "cassava": 2, "potato": 1, "rice_paddy": 1, "lalang": 1, "green_tussock": 1}, 0.8], E, ["crop", 0.8, "5a4434"])

# ---------------- New Guinea ----------------
st("ng_lowland_rainforest", "wet", "The lowland rain forest of western New Guinea and its islands (the Mamberamo's basin, the Bird's Head's lowlands, the Aru islands, Biak, Yapen, Waigeo, the southern lowlands from Timika to the Digul): a tall uneven canopy of Pometia, Intsia (merbau), figs, Terminalia and Canarium (the canopy tree, the rain forest tree and the banyan), a few emergent Hopea and Anisoptera (the dipterocarp), Licuala fan palms (the fan palm's pictures, the same genus) and climbing palms, screw pines, gingers and ferns beneath.",
   [580, {"rainforest_canopy": 3, "rainforest_tree": 3, "banyan": 1, "dipterocarp": 0.4, "sugar_palm": 0.3}], [1000, {"fan_palm": 1.5, "rattan": 1.5, "pandanus": 1.2, "wild_ginger": 1}, 0.2],
   [8000, {"sword_fern": 2.5, "green_tussock": 1}], [50, {"log_wet": 4, "limestone_karren": 0.3}], ["jungle", 1.0, "463626"])
st("ng_montane_forest", "wet", "The mountain forest of New Guinea (about 1000-2800 m: the Central Range's flanks above the Baliem and round Wamena, the Arfak, Tamrau and Fakfak mountains, the Foja, the Cyclops above Jayapura, the Van Rees range): southern beech (shown by the myrtle beech, its Australian kin) standing in great dark stands, oaks and chestnuts (the evergreen oak), Araucaria and podocarps rising above them (the rain forest tree and the hinoki), tree ferns, pandans and rhododendrons beneath, moss and cloud from mid-morning.",
   [620, {"myrtle_beech": 3, "evergreen_oak": 2.5, "rainforest_tree": 1.5, "hinoki": 0.6, "tree_fern": 0.6}], [1000, {"tree_fern": 1.5, "pandanus": 1, "rhododendron_scrub": 0.6, "wild_ginger": 0.4}, 0.18],
   [8000, {"sword_fern": 3, "moss_carpet": 1, "green_tussock": 0.6}], [70, {"log_wet": 3, "limestone_karren": 1, "granite_mossy": 1}], ["leaves", 1.0, "443626"])
st("ng_upper_montane_forest", "wet", "The high mossy forest of New Guinea's Central Range (about 2800-3900 m: the Trikora and Mandala massifs' slopes, the high valleys round Puncak Jaya): low, crooked trees of Papuacedrus and Dacrycarpus (the hinoki's pictures), southern beech (the myrtle beech), myrtles and Rhododendron, every branch thick with moss and lichen, tree ferns in the gaps, the ground a sodden moss carpet, frost in the clearings.",
   [600, {"hinoki": 3, "myrtle_beech": 1.5, "tea_tree": 1, "tree_fern": 0.6, "conifer_snag": 0.3}], [1200, {"rhododendron_scrub": 2, "rhododendron": 1, "blueberry_heath": 1, "tree_fern": 1}, 0.25],
   [9000, {"moss_carpet": 3, "green_tussock": 1.5, "sword_fern": 1}], [60, {"log_wet": 2, "limestone_karren": 1.5, "granite_mossy": 1}], ["moss", 0.9, "4a4630"])
st("papuan_subalpine_grassland", "some", "The subalpine grassland of New Guinea's highest ranges (about 3200-4200 m: round Puncak Jaya and the Carstensz' meadows, the Trikora and Mandala plateaus, Lake Habbema): tussock grassland and sedge bog under a cold sky, tree ferns (Cyathea) standing alone over the tussocks, dwarf rhododendron, Vaccinium and heath (the blueberry heath and the heath), shrubby conifers in the lee of the ridges, grey limestone and pools, frost at dawn.",
   [20, {"tree_fern": 3, "hinoki": 1}, 0.0], [600, {"rhododendron_scrub": 2, "blueberry_heath": 2, "heath": 1}, 0.08],
   [28000, {"snow_grass": 3, "green_tussock": 2.5, "alpine_meadow": 1.5, "cottongrass_tussock": 0.6}, 0.6], [80, {"limestone_karren": 3, "talus": 1, "limestone_pavement": 0.6}], ["grass", 0.8, "5e6040"])
st("carstensz_rock", "some", "The bare limestone of Puncak Jaya and the Carstensz' wall (above about 4200 m): grey limestone in walls, pinnacles and polished slabs, moraine where the ice has drawn back, a few mosses and cushions of grass in the cracks, snow patches.",
   E, [10, {"blueberry_heath": 1}, 0.0], [600, {"moss_carpet": 2, "snow_grass": 1}, 0.02], [300, {"limestone_karren": 3, "limestone_pavement": 2, "talus": 3, "moraine_rubble": 1.5, "snow_patch": 1}], ["rock", 0.9, LIMESTONE], [0.7, "8a8884"])
st("baliem_garden", "some", "The gardens of New Guinea's highland valleys (the Baliem round Wamena, the Lani and Yali valleys, the Paniai lakes, the Bokondini and the Tolikara): sweet potato mounds in ditched beds (shown by the potato), taro and bananas, groves of planted casuarina round the round-house hamlets, Araucaria on the slopes, grass and fern on the fallows, pig fences of stakes.",
   [40, {"casuarina": 4, "rainforest_tree": 0.4}, 0.04], [30, {"pandanus": 0.6, "tree_fern": 0.3}, 0.02],
   [40000, {"potato": 4, "banana": 1, "green_tussock": 2, "bracken": 0.6}, 0.8], E, ["crop", 0.85, "4a3e2e"])

# ---------------- the Philippines ----------------
st("philippine_lowland_forest", "wet", "The lowland dipterocarp forest of the Philippines (the Sierra Madre's south, Quezon's and Bicol's hills, Samar's and Leyte's forests, Mindanao's Agusan and Surigao uplands, Negros' and Panay's last stands, Mindoro's, Palawan's, Sulu's and Tawi-Tawi's): red and white lauan, apitong and yakal (the dipterocarp) above the canopy, narra and figs (the rain forest tree and the banyan), rattan and palms, screw pines, ferns; much of it logged and grown back.",
   [600, {"dipterocarp": 3.5, "rainforest_canopy": 2.5, "rainforest_tree": 2.5, "banyan": 0.5, "sugar_palm": 0.3}], [900, {"rattan": 2, "wild_ginger": 1.5, "pandanus": 0.8, "bamboo": 0.4, "tree_fern": 0.2}, 0.2],
   [8000, {"sword_fern": 2, "green_tussock": 1}], [60, {"log_wet": 3, "basalt_rock": 0.4, "limestone_karren": 0.4}], ["jungle", 1.0, "4a3a2a"])
st("philippine_montane_forest", "wet", "The montane forest of the Philippines (about 900-1800 m: the Cordillera's wetter slopes and the Sierra Madre's crest, Mindanao's Kitanglad, Apo, Malindang and Kalatungan, Mindoro's Halcon, Negros' Kanlaon, Panay's Madja-as): oaks and chestnuts (the evergreen oak), Podocarpus and almaciga (the hinoki and the rain forest tree), laurels (the camphor tree), tree ferns, rattan and rhododendron, moss hanging from the branches as the cloud comes in.",
   [600, {"evergreen_oak": 3.5, "camphor_tree": 1.5, "rainforest_tree": 1.5, "hinoki": 0.6, "tree_fern": 0.6}], [900, {"tree_fern": 1.2, "rattan": 0.8, "rhododendron_scrub": 0.6, "wild_ginger": 0.5}, 0.15],
   [8000, {"sword_fern": 3, "green_tussock": 1, "moss_carpet": 0.6}], [60, {"log_wet": 3, "basalt_rock": 1, "granite_mossy": 0.6}], ["leaves", 1.0, "4a3a2a"])
st("cordillera_pine_forest", "some", "The pine forest of the Cordillera (about 1000-2500 m: Benguet round Baguio, Mountain Province round Sagada and Bontoc, Ifugao's ridges, Pulag's lower slopes): Benguet pine thirty metres and more, standing open and park-like on the steep slopes, over grass that browns and burns in the dry season, oaks and alders in the gullies, the mossy forest above.",
   [260, {"benguet_pine": 8, "evergreen_oak": 0.6, "conifer_snag": 0.3}, 0.1], [200, {"lantana": 0.4, "rhododendron_scrub": 0.4, "blueberry_heath": 0.4}, 0.04],
   [18000, {"red_oat_grass": 2.5, "lalang": 2, "green_tussock": 1.5, "bracken": 0.4}, 0.4], [30, {"log_conifer": 1, "basalt_rock": 1, "limestone_floaters": 0.3}], ["needles", 0.9, "7a5a3c"])
st("cogon_grassland", "dry", "The cogon (lalang, alang-alang) grasslands of the Philippines, Sulawesi and the Moluccas (Mindoro's and Masbate's grass hills, Bukidnon's and Cotabato's uplands, Iloilo's and Antique's hills, Luzon's Cagayan and Isabela hills, Bohol's Chocolate Hills, Sulawesi's south and Palu valley, Seram's and Buru's burnt slopes): a sea of cogon a metre and more high, burnt most dry seasons, a few trees and fig clumps standing alone, Lantana and bamboo in the gullies, buffalo and cattle grazing.",
   [10, {"rainforest_tree": 1, "tropical_dry_tree": 1, "banyan": 0.3, "mango_tree": 0.3}, 0.0], [300, {"lantana": 1.5, "bamboo": 1}, 0.04],
   [34000, {"lalang": 6, "red_oat_grass": 1, "green_tussock": 1, "elephant_grass": 0.6}, 0.65], [6, {"log_dry": 1, "limestone_floaters": 0.4, "basalt_rock": 0.4}], ["grass", 0.8, "7a7a48"])
st("philippine_lowland_farm", "wet", "Farms of the Philippine lowlands (Central Luzon's rice plain, the Bicol and Cagayan valleys, Iloilo's rice, Negros' sugar country, Leyte's and Samar's coconut, Mindanao's Davao banana estates and Cotabato's rice and maize): rice paddies to the hills, sugar cane by the square kilometre in Negros, banana in Davao, maize on the uplands, coconut palms everywhere along the roads and the coasts, mango and bamboo round the barangays; grass on the bunds. Near the towns only: a planted Indian banyan by the temple or the square, rain trees (monkeypod) along the roads and frangipani (plumeria) at the temples, graves and houses.",
   [36, {"coconut_palm": 4, "mango_tree": 0.8, "banyan": 0.2, "rainforest_tree": 0.3, "indian_banyan": 0.1, "monkeypod": 0.6, "plumeria": 0.3}, 0.04], [40, {"bamboo": 1, "lantana": 0.3}, 0.02],
   [44000, {"rice_paddy": 4, "sugar_cane": 1.5, "banana": 1, "corn": 1, "cassava": 0.3, "green_tussock": 0.8, "lalang": 0.4}, 0.86], E, ["mud", 0.75, "4a4232"])
st("cordillera_terrace_farm", "some", "The terraced farms of the Cordillera and the Philippine highlands (Banaue's, Batad's, Hungduan's and Mayoyao's rice terraces, Sagada's and Bontoc's, Benguet's vegetable terraces round La Trinidad and Atok, Bukidnon's highland farms): rice terraced up whole valleys with stone and earth walls, vegetables and potatoes stepped up the slopes (the potato), pine and alder round the villages; grass on the terrace walls.",
   [24, {"benguet_pine": 2, "evergreen_oak": 0.4, "bamboo": 0.4}, 0.03], [30, {"bamboo": 0.6, "lantana": 0.3}, 0.02],
   [40000, {"rice_terraces": 4, "potato": 1.5, "corn": 0.6, "green_tussock": 1, "red_oat_grass": 0.3}, 0.82], [1, {"basalt_rock": 1}], ["crop", 0.85, "5a4636"])

# ---------------- Indochina's plains, the Khorat, Tonle Sap, the Cardamoms and the south of Vietnam ----------------
st("khorat_dry_dipterocarp", "dry", "The dry dipterocarp forest of the Khorat plateau, Cambodia's northern plains and Laos' south (Phu Phan, Yot Dom, Preah Vihear's and Kulen Promtep's forests, Mondulkiri's and Ratanakiri's lowlands, Siphandon's, Xe Pian's and Yok Don's plains): an open forest twelve to twenty-five metres high of Dipterocarpus obtusifolius and tuberculatus (the dipterocarp), Shorea siamensis and obtusa (the sal) and Terminalia (the dry tropical tree), bare and burnt in the hot dry season, cycads and dwarf palms, grass and bamboo beneath, laterite showing in the clearings, seasonal pools.",
   [260, {"dipterocarp": 2.5, "sal": 2.5, "tropical_dry_tree": 2, "teak": 0.3}, 0.05], [300, {"cycad": 0.6, "bamboo": 1, "boscia_shrub": 0.4}, 0.06],
   [20000, {"red_oat_grass": 2.5, "lalang": 2, "dry_grass": 2, "elephant_grass": 0.4}, 0.45], [30, {"laterite_block": 2, "log_dry": 2, "termite_cone": 1}], ["leaves", 0.7, "8a6040"])
st("khorat_rice_farm", "some", "The farms of the Khorat plateau and western Thailand (Isan from Nakhon Ratchasima to Ubon and Udon Thani, the Mun's and the Chi's plains, Laos' Mekong plain round Savannakhet and Pakse, Kanchanaburi's and Suphanburi's uplands): rain-fed rice bunded into small paddies on the sandy plain, cassava and sugar cane on the higher ground, eucalyptus along the bunds grown to its full height, rain trees, mango and tamarind (the saman and the mango) and toddy palms (the palmyra palm) standing in the fields, a wat's roof in every village; grass and herbs on the bunds. Near the towns only: a planted Indian banyan by the temple or the square, rain trees (monkeypod) along the roads and frangipani (plumeria) at the temples, graves and houses.",
   [26, {"palmyra_palm": 1.5, "saman": 1, "mango_tree": 0.8, "eucalyptus": 0.8, "dipterocarp": 0.3, "peepal": 0.2, "indian_banyan": 0.2, "monkeypod": 0.3, "plumeria": 0.4}, 0.03], [30, {"bamboo": 0.8, "lantana": 0.3}, 0.02],
   [44000, {"rice_paddy": 4, "cassava": 1.5, "sugar_cane": 1.2, "corn": 0.4, "dry_grass": 0.8, "green_tussock": 0.4}, 0.86], [0.5, {"laterite_block": 1}], ["crop", 0.85, "b08a60"])
st("central_plain_rice_farm", "wet", "The rice plains of the Chao Phraya, the Mekong's delta and Tonle Sap (Thailand's central plain from Nakhon Sawan to Ayutthaya and Suphanburi, the Mekong delta from Long Xuyen to Can Tho and Ca Mau, Cambodia's plains round Battambang, Kampong Thom and Takeo): rice to the horizon, two or three crops a year in Thailand's central plain and the delta, floating rice once, fruit gardens of mango, coconut and banana along the canals, nipa along the creeks, shrimp ponds toward the coast, toddy palms on Cambodia's paddy bunds; grass on the bunds. Near the towns only: a planted Indian banyan by the temple or the square, rain trees (monkeypod) along the roads and frangipani (plumeria) at the temples, graves and houses.",
   [28, {"coconut_palm": 2, "palmyra_palm": 1.2, "mango_tree": 1, "saman": 0.6, "nipa_palm": 0.3, "indian_banyan": 0.2, "monkeypod": 0.4, "plumeria": 0.4}, 0.03], [30, {"bamboo": 0.8, "nipa_palm": 0.3}, 0.02],
   [46000, {"rice_paddy": 6, "banana": 0.6, "sugar_cane": 0.3, "green_tussock": 0.8, "reeds": 0.2}, 0.88], E, ["mud", 0.85, "4a4434"])
st("tonle_sap_flooded_forest", "wet", "The flooded forest and shrubland round Tonle Sap (the lake's ring from Siem Reap to Kampong Chhnang, Prek Toal, Boeng Tonle Chhmar, the Tonle Sap river's banks): trees standing six to ten metres deep in water in the wet season and on dry cracked mud in the dry, low twisted Barringtonia and Diospyros (the rain forest trees and the dry tropical tree), thickets of flood-tolerant shrubs and climbers (shown by the rattan and the bamboo), sedge and reed, floating villages in the channels, storks and pelicans.",
   [160, {"rainforest_tree": 3, "tropical_dry_tree": 1.5, "dead_tree": 0.3}, 0.05], [900, {"rattan": 1.5, "bamboo": 1}, 0.2],
   [16000, {"reeds": 3, "green_tussock": 2, "cattail": 1}, 0.4], [6, {"log_river": 2}], ["mud", 1.0, "4a4232"])
st("u_minh_melaleuca", "wet", "The Melaleuca forest of the Mekong delta's peat and acid soils (U Minh Thuong and U Minh Ha in Ca Mau and Kien Giang, Tram Chim and the Plain of Reeds, the swamps round Kampot and Koh Kong): close stands of cajuput (the paperbark is the same tree) over black water and peat, ferns and sedge beneath, canals ruled through it, smoke in the dry season.",
   [700, {"paperbark": 8, "dead_tree": 0.3}, 0.1], [300, {"melaleuca_scrub": 1, "pandanus": 0.4}, 0.06],
   [16000, {"bracken": 2, "reeds": 2.5, "green_tussock": 1, "cattail": 0.5}, 0.45], [8, {"log_wet": 2}], ["mud", 1.0, PEAT])
st("cardamom_rainforest", "wet", "The rain forest of the Cardamom and Elephant mountains and Thailand's south-east (Cambodia's Central and Southern Cardamoms, Bokor's slopes, Kirirom's lower hills, Chanthaburi's Khao Soi Dao and Khao Khitchakut): a tall evergreen forest of Dipterocarpus, Hopea and Anisoptera (the dipterocarp), the rain forest's trees beneath them, Dacrydium and podocarps on the higher ridges, sugar palms, rattan and cardamom gingers (the wild ginger), screw pines on the wet coast.",
   [620, {"dipterocarp": 3.5, "rainforest_canopy": 2.5, "rainforest_tree": 2.5, "sugar_palm": 0.3}], [950, {"rattan": 2, "wild_ginger": 2, "bamboo": 0.6, "pandanus": 0.4}, 0.2],
   [7500, {"sword_fern": 2, "green_tussock": 1}], [60, {"log_wet": 3, "granite_mossy": 0.6, "sandstone_rock": 0.4}], ["jungle", 1.0, "4a3a2a"])
st("dalat_pine_forest", "some", "The pine forest of the southern uplands (the Lam Vien plateau round Da Lat, Kon Tum's and Gia Lai's ridges, the Bolaven's edges, Kirirom's and Bokor's plateaus in the Cardamoms; about 700-1700 m): three-needled pine (the Benguet pine, the same tree) on the higher plateaus and the two-needled Merkus pine (shown by it too) on the lower ones, standing open over tall grass burnt most dry seasons, oaks and laurels in the hollows, sandstone and granite showing.",
   [240, {"benguet_pine": 8, "evergreen_oak": 0.6, "conifer_snag": 0.2}, 0.08], [200, {"rhododendron_scrub": 0.4, "lantana": 0.4, "blueberry_heath": 0.3}, 0.04],
   [18000, {"red_oat_grass": 2.5, "lalang": 2, "green_tussock": 1.5}, 0.4], [30, {"log_conifer": 1, "granite_boulder": 1, "sandstone_rock": 0.6}], ["needles", 0.9, "7a5a3c"])
st("indochina_dry_evergreen", "some", "The dry evergreen and semi-evergreen forest of south-east Indochina (Khao Yai's and the Sankamphaeng's lower slopes, Pang Sida, eastern Thailand's hills, Cambodia's Prey Lang and Mondulkiri's hills, Cat Tien and Ma Da in Vietnam's south, the Bolaven's foot): a tall forest of Hopea, Dipterocarpus alatus and Anisoptera (the dipterocarp) and Lagerstroemia (the dry tropical tree), some of the canopy bare late in the dry season, bamboo in great clumps in every gap, rattan, gingers and grass in the clearings.",
   [520, {"dipterocarp": 3, "rainforest_tree": 2, "tropical_dry_tree": 2, "rainforest_canopy": 1}], [900, {"bamboo": 2, "rattan": 1, "wild_ginger": 0.8}, 0.18],
   [9000, {"sword_fern": 1.5, "green_tussock": 1.5, "red_oat_grass": 0.6}], [50, {"log_wet": 2, "log_dry": 1, "laterite_block": 0.4, "sandstone_rock": 0.4}], ["jungle", 0.9, "5a4430"])
st("south_vietnam_thorn_scrub", "dry", "The thorn scrub of Vietnam's driest coast (Ninh Thuan and Binh Thuan round Phan Rang, Ca Na and Mui Ne, Nui Chua): low thorny scrub of acacia and jujube (the gum arabic tree and the Boscia), Calotropis and cactus run wild (the prickly pear), Euphorbia, sparse grass on sand and granite, granite boulders on the hills, the sea close by.",
   [6, {"gum_arabic": 2, "tropical_dry_tree": 1}, 0.0], [500, {"boscia_shrub": 2, "calotropis": 1, "prickly_pear": 1, "gum_arabic": 1, "candelabra_euphorbia": 0.3}, 0.06],
   [6000, {"dry_grass": 3, "red_oat_grass": 1}, 0.08], [60, {"granite_boulder": 3, "granite_tor": 0.6}], ["grit", 0.8, "b4946c"])
st("vietnam_coastal_dunes", "dry", "The sand hills of Vietnam's south-central coast (Mui Ne's red dunes and the white dunes round Bau Trang, Ninh Thuan's Nam Cuong, Quang Binh's dunes): bare sand ridges, the red ones rust-orange and the white ones pale, tufts of grass and creeping beach vines at the foot, casuarina belts planted against the sand, cactus (the prickly pear) and thorn scrub at the edges, lotus ponds between the white dunes.",
   [10, {"casuarina": 3}, 0.0], [80, {"prickly_pear": 1, "pandanus": 0.6, "calotropis": 0.4}, 0.01],
   [1500, {"dune_grass": 3, "dry_grass": 1}, 0.02], [1, {"driftwood": 1}], ["sand", 1.0, "c88a5c"])
st("red_earth_farm", "some", "The farms of the red basalt plateaus and the hills of eastern Cambodia and Thailand (Vietnam's Central Highlands round Buon Ma Thuot, Pleiku and Bao Loc, Ratanakiri and Mondulkiri, the Bolaven plateau, Chanthaburi's and Rayong's fruit and rubber, Kampong Cham's red earth): rubber at its full height in long stands, coffee, pepper and cashew gardens (not drawn: the mango stands in for the cashew trees), maize and cassava on the slopes, upland rice, pine along the ridges round Da Lat; grass and lalang on the field edges. Near the towns only: a planted Indian banyan by the temple or the square, rain trees (monkeypod) along the roads and frangipani (plumeria) at the temples, graves and houses.",
   [60, {"rubber_tree": 4, "mango_tree": 1, "benguet_pine": 0.3, "tropical_dry_tree": 0.4, "monkeypod": 0.3, "plumeria": 0.3}, 0.05], [40, {"bamboo": 0.6, "lantana": 0.4}, 0.02],
   [40000, {"cassava": 2, "corn": 2, "rice_paddy": 1, "sugar_cane": 0.4, "lalang": 1, "green_tussock": 0.6}, 0.8], E, ["crop", 0.85, RED_CLAY])
st("toba_pine_grassland", "some", "The grass highlands round Lake Toba and Sumatra's southern pine (the Toba plateau and Samosir, the Tapanuli and Karo highlands' grass slopes, the Kerinci valley's pine): rolling hills of tall grass burnt and grazed, Merkus pine (shown by the Benguet pine) standing alone and in groves, the one pine that grows wild across the equator, ferns and shrubs in the gullies, the lake's cliffs.",
   [60, {"benguet_pine": 5, "rainforest_tree": 0.4, "evergreen_oak": 0.3}, 0.02], [200, {"lantana": 1, "tree_fern": 0.3, "blueberry_heath": 0.3}, 0.04],
   [26000, {"lalang": 4, "red_oat_grass": 2, "green_tussock": 1.5, "bracken": 0.8}, 0.55], [20, {"basalt_rock": 1.5, "log_conifer": 0.4}], ["grass", 0.8, "7a7448"])

# ---------------- the small oceanic islands ----------------
st("oceanic_island_forest", "wet", "The forests of the small oceanic islands at the box's edges (Palau's Babeldaob and its limestone Rock Islands, Yap's hills, Christmas Island's plateau): a dense forest of figs, Pometia and Terminalia (the rain forest trees and the banyan) on limestone and old volcanic soil, screw pines, cycads and palms, the Rock Islands' green domes over the turquoise sea, red crabs on Christmas Island's floor, taro and coconut round the villages.",
   [480, {"rainforest_tree": 4, "rainforest_canopy": 1.5, "banyan": 1, "coconut_palm": 0.6}], [900, {"pandanus": 2.5, "cycad": 0.6, "fan_palm": 0.4}, 0.18],
   [8000, {"sword_fern": 2.5, "green_tussock": 1}], [60, {"limestone_karren": 2, "log_wet": 2}], ["jungle", 1.0, "4a3a2a"])

# ---------------- the other packs' stands: their descriptions trimmed or widened to this box ----------------
ABOUT = {
    # South Asia's and East Asia's
    "tropical_stream": "Streams and rivers of the wet hills (Myanmar's hill rivers, northern Laos', Vietnam's and northern Thailand's streams, the Andamans' and Aceh's streams, Hainan's and Luzon's torrents): clear water over boulders and gravel, a gallery of figs, wild mango and Terminalia leaning over (the rain forest tree and the dry tropical tree), wild banana and bamboo thickets on the banks, Pandanus and canes in the wet, ferns on the rocks.",
    "wet_tropic_mangrove": "The tall mangroves of the wet coasts (the Irrawaddy delta's and Rakhine's, the Andamans' and Nicobars', Tanintharyi's, Ranong's, the Malay coast's Matang, Sumatra's east coast, Borneo's Sarawak, Mahakam and Berau deltas, the Mekong delta's Ca Mau, New Guinea's Bintuni Bay and the Asmat coast, northern Luzon's river mouths): stilt-rooted Rhizophora and Bruguiera fifteen to twenty-five metres high on the best equatorial shores, a lower green wall of them on the others, Avicennia on the seaward edge, nipa palm along the creeks, mudskippers on the black mud.",
    "tropical_island_coast": "The wet coasts' beaches (the Andamans' and Nicobars' coral beaches, the Rakhine and Tanintharyi shores, Phuket's, Krabi's and Langkawi's, the Malay Peninsula's east coast from Cherating to Desaru, Borneo's, Sumatra's and the Mentawai's, Bali's, Lombok's and Flores', the Philippines' from Palawan to Siargao, the Moluccas' and New Guinea's, the coral cays of the South China Sea and Pratas): white or golden sand, beach morning glory and spinifex runners on the upper beach, Pandanus with its stilt roots, casuarinas and Barringtonia, coconut palms leaning seaward, driftwood and dead coral.",
    "southwest_wet_farm": "The farms of the Andaman and Nicobar islands (the Andamans' valleys round Port Blair, Rangat and Diglipur, Car Nicobar's gardens): rice paddies on the valley floors, and on the slopes the homestead gardens: coconut and areca, rubber grown to its full height, jackfruit and mango, tapioca, banana and pepper vines, a tin roof under every clump of palms; grass on the bunds and the cut-over hills.",
    "coastal_palm_grove": "The coconut country of the wet coasts (the Nicobars' villages, the Andaman coast's from Ranong to Satun, the Malay kampung behind the beaches of Kelantan and Terengganu): coconut palms by the thousand over sand and red earth, areca and mango, cashew and jackfruit in the gardens, Lantana and grass between, the houses hidden under the trees.",
    "bay_rainforest": "The evergreen rain forest of the Bay of Bengal's eastern shores and of northern Luzon (the Andaman Islands, Rakhine's and Tanintharyi's coastal ranges, the Myanmar coast's offshore islands, western Thailand's Kaeng Krachan and Thong Pha Phum, Luzon's northern Sierra Madre and the Batanes): giant gurjan and other dipterocarps forty metres and more over a closed canopy, padauk and white chuglam (the rain forest trees), canes and climbing bamboo, Pandanus on the wet ground, buttress roots, the light green and dim.",
    "marsh_india": "The marshes and lakes of the plains and valleys (the Indawgyi's and Inle's shores, the Irrawaddy's and the Mekong's swamps, Bueng Boraphet on the Chao Phraya, northern Thailand's and Laos' wetlands, the Plain of Reeds' flooded grassland, Mindanao's Agusan marsh): shallow lakes and swamps with reeds, wild rice and water hyacinth, scattered trees and mango (the gum arabic tree and the mango) on the bunds, kans grass on the edges.",
    "indian_river": "The rivers of Myanmar's plains (the Irrawaddy and the Chindwin, the Sittaung, the Salween's lower course, the Kaladan): wide sand banks and islands under kans grass and tamarisk, rosewood, acacia and arjun (the robinia, the gum arabic tree and the peepal) along the banks, ghats, temples and pagodas at the towns.",
    "northeast_hill_farm": "Farms of Myanmar's hills and the Andaman coast's ranges (the Chin hills, the Kachin hills' south, the Shan plateau's and the Karen hills' fields, Kayah's valleys): wet rice terraced into the valleys, swidden fields of upland rice, maize and millet on the burnt slopes, ginger, potatoes and pineapples, bamboo and banana round the stilt villages, lalang on the fallows.",
    "jhum_regrowth": "Shifting-cultivation and logged land growing back in the wet hills and lowlands (taungya in Myanmar's hills, the swiddens of Laos, Vietnam and Hainan, ladang in Aceh, Sumatra and Borneo, the Malay Peninsula's and the Cardamoms' logged belukar, Kalimantan's burnt and cut-over forest): a patchwork of bamboo thickets, tall lalang and elephant grass, Macaranga and other young softwood trees and wild banana, a few big trees left standing, charred stumps and logs.",
    "northeast_hill_forest": "The tropical semi-evergreen forest of Myanmar's and northern Indochina's hills (the Chin and Kachin hills' lower slopes, the Karen hills, the Dawna and Tenasserim ranges, northern Laos' and the Annamites' lower slopes, Vietnam's Phong Nha, Thailand's Nan and Loei hills): a tall uneven canopy of dipterocarps, the rain forest's and the dry tropical trees, the pale trunks of silk-cotton on the ridges, wild banana and huge clumps of bamboo in every gap, canes, wild ginger, ferns.",
    "himalayan_subtropical_forest": "The subtropical broadleaf forest of Myanmar's northern and western hills (the Chin hills' and the Kachin hills' middle slopes, the Shan plateau's and the Karen hills' wetter ridges; about 900-1800 m): Schima and chestnut oak (shown by the evergreen oak) with sal in the valleys, pine (the chir pine) on the dry ridges, alder by the streams, bamboo, wild ginger, Lantana and ferns below.",
    "ne_hill_grassland": "The grass hills of Myanmar's western ranges (the Chin hills' burnt slopes and bald tops round Mount Victoria, the Arakan Yoma's crest): grass and fern on hills burnt year after year, Khasi pine standing alone, a low carpet of dwarf bamboo (the sasa) and oak and rhododendron in the hollows, flowers in the wet season, bare red earth on the steep cuts.",
    "khasi_pine_forest": "The pine forest of Myanmar's and northern Indochina's uplands (the Chin hills, the Shan plateau, the hills of northern Laos and Vietnam's north-west, Luzon's Cordillera, about 1000-2200 m): Khasi pine (Pinus kesiya, the Benguet pine is the same tree), tall and straight with long drooping needles, standing open over lalang and Themeda grass burnt most dry seasons, oaks and chestnuts (the evergreen oak) in the gullies, rhododendron on the higher ridges.",
    "himalayan_oak_forest": "The oak and rhododendron forest of Myanmar's highest hills (about 1500-3000 m: the Chin hills' Mount Victoria, the Kachin hills' and the Shan plateau's top ridges): dark evergreen oaks (the evergreen oak) hung with moss and ferns, tree rhododendrons crimson from March to May, maples (the field maple), a few conifers (the deodar), bamboo, wild rose and alder scrub, ferns and moss on the ground.",
    "indaing_forest": "The dry dipterocarp forest of Myanmar's and northern Thailand's plains and low hills (the dry zone's rim, the Chindwin's and the Shan foothills' laterite, the Bago Yoma's dry side, Chiang Rai's and Phayao's basins, the Mekong's terraces): an open forest of in (Dipterocarpus tuberculatus, its huge leaves shown by the teak) and Shoreas (shown by the sal), twelve to twenty metres high, burnt through every dry season, grass and cycads beneath, laterite showing.",
    "bengal_river": "The great rivers of the deltas and the plains (the Mekong between Laos and Thailand and through Cambodia to its delta, the Tonle Sap river, the Chao Phraya and the Bassac, the Red River below Hanoi, the Irrawaddy's delta mouths): shifting sand and silt islands under kans grass, tamarisk scrub and reed, bamboo and areca villages on the higher banks, boats.",
    "delta_swamp_forest": "Freshwater swamp forest of the wet tropics' deltas and river plains (the last swamp woods of the Irrawaddy's and the Red River's deltas, Aceh's and Sumatra's coastal swamps behind the mangrove, Borneo's Kapuas lakes and Danau Sentarum, Mindanao's Agusan marsh, northern Luzon's river swamps): trees standing in black water much of the year, Barringtonia (the rain forest tree), cajuput (the paperbark), Pandanus thickets and sugar palms, nipa toward the sea, ferns and sedges.",
    "irrawaddy_rice_farm": "The rice country of Myanmar's and the Mekong's plains (the Irrawaddy delta, the Bago and Sittaung plains, the Chindwin's valley, Rakhine's and Tanintharyi's coastal plains, Chiang Rai's and Phayao's basins, the Mekong's plain round Vientiane, Thailand's west round Kanchanaburi and Ratchaburi): paddy to the horizon, bunded and flooded in the monsoon, gold by November, villages under coconut, toddy palm, mango and bamboo, rain trees along the roads, a pagoda's or a wat's spire in every village; grass on the bunds.",
    "bengal_village_grove": "The homestead groves and village land of the deltas and the great plains (the Irrawaddy delta's, the Chittagong coast's, the Red River delta's, the Chao Phraya's and the Mekong's villages): a dark wall of coconut, areca and toddy palms, mango, jackfruit and bamboo round every house and pond, the bodhi trees of the temples (the peepal), water hyacinth on the ponds, grass on the bunds.",
    "irrawaddy_moist_forest": "The moist deciduous forest of the teak country (Myanmar's Bago Yoma and the Irrawaddy's and the Sittaung's hills, northern Thailand's and Laos' valleys along the Mekong and its tributaries, western Thailand's Kanchanaburi and Ratchaburi hills): teak at its natural height over pyinkado (ironwood), padauk and Terminalia (the dry tropical tree), with bamboo filling the lower storey, the forest bare and brown for a few weeks before the monsoon, elephant tracks and logs.",
    "sumatra_rainforest": "The lowland rain forest of Sumatra's northern tip (the Leuser's lowland edge, Aceh's west coast hills, Ulu Masen): dipterocarps over fifty metres, figs and strangling vines, rattan and sugar palm, wild ginger and gingers beneath, hornbills calling; logged and burnt toward the coast.",
    "hemlock_fir_forest": "The hemlock and fir forest of the highest ridges of northern Indochina and Myanmar's north (about 2600-3100 m: the Hoang Lien Son's Fansipan, the Kachin hills' and the Shan plateau's few highest tops): hemlock (the western hemlock's pictures), then fir and spruce (the silver fir and the spruce) with birch and a few larches on the screes, tree rhododendrons below them, arrow bamboo and juniper, moss on every branch.",
    "indochina_montane_forest": "The montane evergreen forest of Indochina and Luzon's north (the hills of northern Laos, northern Vietnam and northern Thailand, Doi Inthanon's and Doi Suthep's upper slopes, the Annamites from Bach Ma to Ngoc Linh, Kon Tum and the Lam Vien plateau, Bokor's and the Cardamoms' tops, Khao Yai's high ridges, Hainan's Wuzhi Shan, the Cordillera's mossy forest; about 900-2400 m): evergreen chinquapins, stone oaks and Schima (the evergreen oak and the camphor tree), magnolias and laurels, Fokienia and podocarps (shown by the rain forest tree), pine (Pinus kesiya, the Benguet pine) on the drier ridges, tree ferns, wild tea and rhododendrons, bamboo and wild ginger, moss on the trunks.",
    "indochina_hill_farm": "Farms of the hills of northern Laos, northern Vietnam and northern Thailand (the Hmong's and the Dao's terraces round Sapa and Mu Cang Chai, Luang Namtha's and Oudomxay's valleys, Chiang Rai's and Nan's hills, the Annamites' valleys): rice terraced up whole mountainsides and in the valley bottoms, upland rice and maize on the slash-and-burn fields, tea on the hill terraces, rubber trees grown to their full height over the lower hills, bananas round the stilt houses, bamboo, lalang on the fallows.",
    "karst_tower": "The limestone karst of the box (Ha Long Bay's and Lan Ha's islets, Ninh Binh's Trang An, Phong Nha's and Khammouane's cliffs, Vang Vieng's towers, Phang Nga Bay, Krabi's Railay and Khao Sok's cliffs, Langkawi's, Gunung Mulu's pinnacles, Sangkulirang, Maros' towers in Sulawesi, Palawan's El Nido and Bohol's Chocolate Hills, Guangxi's coast): grey and black-streaked cliffs, towers and pinnacles straight out of the paddies or the sea, evergreen oaks, figs (the banyan), a cypress or a pine (the hinoki and the Masson pine) and cycads clinging to every ledge, thorny scrub and vines (the Boscia, the Lantana and the kudzu), ferns where it drips, caves.",
    "south_china_coast": "The coasts of southern China and northern and central Vietnam (Guangdong's shore, Beihai's Silver Beach, the Leizhou peninsula, Hainan's and Sanya's beaches, Taiwan's south coast, Vietnam's shore from Thanh Hoa to Hue and Da Nang): pale sand bays between granite headlands, casuarina belts, Pandanus thickets and beach morning glory, spinifex and dune grass on the upper beach, Vitex and Scaevola scrub (the Lantana) behind, coconut palms in the south, fishing boats drawn up.",
    "south_china_river": "The rivers of southern China, Taiwan's south and Vietnam's north (the Pearl's and the Xi's lower courses, the Red River's and the Black River's upper courses, the Ma and the Ca, Taiwan's braided gravel rivers): wide brown or green water between sand and gravel bars, bamboo and willows along the banks, camphor, Chinese tallow and banyans by the villages and the ferry landings, reeds and Miscanthus on the bars, kudzu over the banks.",
    "reed_marsh": "Lowland marshes of southern China and Vietnam's north (the Pearl delta's and Guangxi's reed beds, the Red River's backwaters, Hainan's and Taiwan's river marshes): tall reed beds with sedge, cattail and silver grass (the susuki), alder and willow standing in the wet.",
    "tidal_reed_flat": "Tidal marsh on the mud flats of the South China Sea's northern shore (the Pearl and Red rivers' mouths, the Leizhou and Beibu Gulf's flats, Taiwan's south-west coast): reed beds and sedge over grey mud, glasswort and sea aster on the open flats, driftwood on the tide line; a little mangrove among them.",
    "ryukyu_mangrove": "The low mangroves of the box's northern coasts (Hainan's Dongzhai Gang, the Leizhou peninsula, Guangxi's Shankou and Beihai, Taiwan's south-west, Vietnam's Ha Long and Hai Phong shores): Kandelia, Bruguiera and Rhizophora a few metres high on stilt roots over the tidal mud, pandanus at the landward edge, reeds where the water freshens.",
    "ryukyu_limestone": "Raised coral limestone of the islands and coasts (Kenting on Taiwan's southern tip, the Batanes, Biak and the islands of Cenderawasih Bay, Palau's Rock Islands, Christmas Island's terraces, the Kai islands): a jagged grey karst of pinnacles and pavements with cycads thick in the cracks, pandanus, banyans rooting over the rock, stunted evergreen oaks, a few pines on the islands north of 20 N, sedge and silver grass (the susuki).",
    "south_china_lowland_farm": "The farms of southern China's, Taiwan's south and northern and central Vietnam's lowlands (Guangxi's and Guangdong's coastal plains, Hainan's north, the Red River delta and Thanh Hoa's plain, the coastal plains from Nghe An to Quang Nam, Taiwan's Pingtung plain, Luzon's Cagayan valley): rice paddies two or three crops a year, sugar cane taller than a man, bananas, cassava and sweet potatoes on the red slopes, fish ponds, villages under their groves of banyan, camphor, mango and bamboo; grass on the bunds.",
    "south_china_monsoon_forest": "The monsoon forest of southern China's and Vietnam's lowlands and low hills (Guangxi's south, the Shiwandashan, Vietnam's Cuc Phuong, Ba Vi, Tam Dao and Pu Mat, the hills of Ha Tinh, Quang Binh and Thua Thien-Hue): tall evergreen chinquapins and oaks (the evergreen oak), laurels and Schima (the camphor tree), banyans and other figs with strangling roots, the rain forest's trees in the warm valleys, Masson pine where it was cut, sugar palms and tree ferns in the gullies, rattan, wild ginger and ferns beneath, the forest loud with cicadas.",
    "south_china_pine_hills": "The cut-over hills of southern China, Taiwan's south and Vietnam's north (Guangdong's and Guangxi's low hills, the Pearl River plain's edges, Taiwan's south-western foothills, Vietnam's northern hills): Masson pine standing open over a carpet of Dicranopteris fern (the bracken) and Miscanthus grass (the susuki), China fir (the sugi) in the hollows, camphor, Chinese tallow and sweetgum coming back, rose myrtle and rhododendron bushes (the azalea), red earth showing in the gullies.",
    "south_china_montane_forest": "The mountain forest of southern China's and Vietnam's high tops (Guangdong's and Guangxi's peaks above the coast, the Shiwandashan's crest, Hainan's Wuzhi Shan, Vietnam's Tam Dao and Mau Son; above about 900-1000 m): pines (shown by the Japanese red pine) on the crags and ridges, hemlock and Fujian cypress (the western hemlock and the hinoki), deciduous oaks with the evergreen ones, maples, rhododendron and dwarf bamboo beneath, moss and cloud.",
    "south_china_evergreen_forest": "The subtropical evergreen broadleaf forest of southern China's coast hills and Taiwan's southern foothills (Guangdong's Yunwu and the hills behind Yangjiang and Maoming, Taiwan's lower slopes in Pingtung and Taitung; where it stands, round temples and village groves and in the reserves): a dense, billowing canopy of chinquapins and evergreen oaks (the evergreen oak), Schima and Machilus (the camphor tree), Masson pine and China fir (the sugi) where it was cut, bamboo over whole hillsides, tree ferns in the wet gullies, ferns, rhododendron and camellia beneath.",
    "south_china_crags": "The cliffs of southern China's hills and Taiwan's gorges (Guangdong's granite and red sandstone peaks, Taiwan's southern gorges): sheer rock in walls and domes, grey and red, pines rooted in the cracks and on the tops, evergreen shrubs and ferns on the ledges, mist.",
    "south_china_hill_farm": "The terraced and hill farms of southern China's coastal hills (Guangdong's and Guangxi's hill country behind the coast): rice terraced into the valleys, rape yellow in spring, tea on the slopes, maize on the red earth, bamboo, camphor, Chinese tallow, China fir (the sugi), pine and windmill palms round the villages; grass on the terrace banks.",
    "taiwan_cypress_cloud_forest": "The cloud forest of Taiwan's southern mountains (about 1500-2500 m: the Central Range's southern ridges above Pingtung and Taitung, Beidawu Shan): Taiwan red and yellow cypresses (the hinoki, their own family), Taiwan hemlock and Taiwania (the western hemlock and the sugi), evergreen oaks and laurels between them, everything dripping with moss and fern, Yushan cane and rhododendron beneath, fog most afternoons.",
    "taiwan_hemlock_fir": "The high conifer forest of Taiwan's southern Central Range (about 2500-3100 m: the highest ridges round Beidawu Shan and Guanshan): Taiwan hemlock and Taiwan spruce (the western hemlock and the Yezo spruce) lower down, then Taiwan fir (the Veitch fir), Taiwan red pine (the Japanese red pine) on the burnt slopes, Yushan cane carpets in the openings, rhododendron and juniper.",
    "taiwan_alpine_cane": "The tops of Taiwan's southern high mountains (above about 3000 m, the few peaks of the Central Range's south): Yushan cane knee to waist high (the dwarf bamboo), Yushan juniper sprawling (the Spanish juniper's pictures), a last Taiwan fir, rhododendrons, alpine flowers on the scree, slate crags.",
    "sundarbans_mangrove": "The mangroves of the Bay of Bengal's head at the box's west edge (the Chittagong coast's and the Naf estuary's mangroves, the last of the Sundarbans' kind): sundari trees with their breathing roots standing out of the mud, Excoecaria and Ceriops, grey Avicennia and stilt-rooted mangroves on the creek banks, nipa palm along the channels, tidal creeks everywhere.",
    "indian_coast": "The sandy coast of the Bay of Bengal's head (Cox's Bazar's long beach, Teknaf, the islands off Chittagong): wide sand beaches with goat's-foot creeper and dune grass, casuarina and coconut planted along the shore, palmyra palms behind, fishing boats drawn up.",
    "bengal_farm": "The rice country of the Chittagong coast (the plains round Chittagong and Cox's Bazar): flooded paddies, two or three crops a year, mustard in winter, every village a dark island of coconut, areca, palmyra and banana, mango, bamboo and ponds.",
    "ice_cap": "The last glaciers of New Guinea (the Carstensz glaciers below Puncak Jaya, shrinking fast): snow and ice, a few dirty snow banks, grey limestone moraine where the ice ends.",
}
# Australia's: Arnhem Land's (its stands' descriptions name no places) and the Trans Fly's, which is Cape York's country
# over the strait
ABOUT.update({
    "cape_york_woodland": "Stringybark and bloodwood woodland of the Trans Fly (Wasur and the Merauke plain's dry country, Cape York's own over the strait), with broad-leaved paperbark, grass trees and cycads, and the tall termite mounds (musamus) of Wasur.",
})
# the other packs' stands that are swapped here: South Asia's salt flats are the Qaidam's and the Rann's, which this
# box has none of: inland bare mud is the marshes' edge
SWAP = {"solonchak": "marsh_india"}
PACKS = {"sa": SA, "ea": EA, "au": AU}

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

# ---- Myanmar, the Andamans and the Nicobars: South Asia's entries
for name in ("Andaman Islands rain forests", "Nicobar Islands rain forests", "Chin Hills-Arakan Yoma montane forests", "Irrawaddy dry forests",
             "Irrawaddy freshwater swamp forests", "Irrawaddy moist deciduous forests", "Kayah-Karen montane rain forests", "Mizoram-Manipur-Kachin rain forests",
             "Myanmar coastal rain forests"):
    keep(name, "sa")
# the Myanmar coast's mangroves and the Tenasserim forest run on south of Myanmar (10 N) down Thailand's and Malaysia's
# Andaman coast: South Asia's entry north of it, the rubber and oil palm country's south of it
split("Myanmar Coast mangroves", "lat", 10.0, "Myanmar Coast mangroves, Myanmar", "Myanmar Coast mangroves, Thailand and Malaysia")
keep("Myanmar Coast mangroves, Myanmar", "sa", "Myanmar Coast mangroves")
peninsula = {"creek": "tropical_stream", "swamp": "peat_swamp_forest", "coast": "tropical_island_coast", "sand": "tropical_island_coast", "mangrove": "wet_tropic_mangrove",
             "salt": "wet_tropic_mangrove", "farm": "sunda_estate_farm", "rock": "karst_tower", "open": [0.35, "jhum_regrowth"]}
R["Myanmar Coast mangroves, Thailand and Malaysia"] = region("wet_tropic_mangrove", peninsula, swamp="wet_tropic_mangrove", open=[0.2, "coastal_palm_grove"])
split("Tenasserim-South Thailand semi-evergreen rain forests", "lat", 10.0, "Tenasserim-South Thailand semi-evergreen rain forests, Tanintharyi and western Thailand",
      "Tenasserim-South Thailand semi-evergreen rain forests, southern Thailand")
keep("Tenasserim-South Thailand semi-evergreen rain forests, Tanintharyi and western Thailand", "sa", "Tenasserim-South Thailand semi-evergreen rain forests", rock="karst_tower")
R["Tenasserim-South Thailand semi-evergreen rain forests, southern Thailand"] = region("sunda_lowland_dipterocarp", peninsula, high=[[800, "sunda_montane_forest", 0.5]])
# the Chittagong coast's strip: East Asia's entry (South Asia's with the Sundarbans' mangroves)
keep("Lower Gangetic Plains moist deciduous forests", "ea")

# ---- Sumatra: South Asia's box reaches 4 N, Aceh; south of it the rest of the island is new
sumatra = dict(peninsula, rock="volcano_ash_field", swamp="delta_swamp_forest")
for name, south in (("Sumatran lowland rain forests", region("sunda_lowland_dipterocarp", sumatra, swamp="peat_swamp_forest", high=[[1000, "sunda_montane_forest", 0.4]])),
                    ("Sumatran montane rain forests", region("sunda_montane_forest", sumatra, farm="sunda_highland_farm",
                                                             high=[[1800, "upper_montane_mossy_forest"], [3000, "volcano_ash_field"]])),
                    ("Sumatran freshwater swamp forests", region("delta_swamp_forest", sumatra)),
                    ("Sumatran tropical pine forests", region("toba_pine_grassland", sumatra, open=None, dense=[0.6, "sunda_montane_forest"], farm="sunda_highland_farm"))):
    split(name, "lat", 4.0, name + ", Aceh", name + ", south of Aceh")
    keep(name + ", Aceh", "sa", name)
    R[name + ", south of Aceh"] = south
R["Sumatran peat swamp forests"] = region("peat_swamp_forest", sumatra, swamp="peat_swamp_forest", open=[0.4, "burnt_peatland"])
R["Mentawai Islands rain forests"] = region("sunda_lowland_dipterocarp", sumatra, swamp="sago_swamp", rock="ryukyu_limestone")
# the Sunda shelf's mangroves: South Asia's (Aceh's) entry, its farms the shelf's estates
keep("Sunda Shelf mangroves", "sa", farm="sunda_estate_farm", open=[0.3, "coastal_palm_grove"])

# ---- the Malay Peninsula and Borneo
R["Peninsular Malaysian rain forests"] = region("sunda_lowland_dipterocarp", peninsula, high=[[750, "sunda_montane_forest", 0.5]])
R["Peninsular Malaysian montane rain forests"] = region("sunda_lowland_dipterocarp", peninsula, farm="sunda_highland_farm",
    high=[[800, "sunda_montane_forest"], [1500, "upper_montane_mossy_forest"]])
R["Peninsular Malaysian peat swamp forests"] = region("peat_swamp_forest", peninsula, open=[0.4, "burnt_peatland"])
borneo = dict(peninsula)
R["Borneo lowland rain forests"] = region("sunda_lowland_dipterocarp", borneo, high=[[800, "sunda_montane_forest", 0.5]])
R["Borneo montane rain forests"] = region("sunda_lowland_dipterocarp", borneo, farm="sunda_highland_farm",
    high=[[900, "sunda_montane_forest"], [1800, "upper_montane_mossy_forest"]])
R["Kinabalu montane alpine meadows"] = region("sunda_montane_forest", borneo, farm="sunda_highland_farm", rock="kinabalu_summit",
    high=[[1900, "upper_montane_mossy_forest"], [2900, "kinabalu_summit"]])
R["Borneo peat swamp forests"] = region("peat_swamp_forest", borneo, open=[0.4, "burnt_peatland"])
R["Southwest Borneo freshwater swamp forests"] = region("delta_swamp_forest", borneo, swamp="delta_swamp_forest", open=[0.35, "burnt_peatland"])
R["Sundaland heath forests"] = region("kerangas_forest", borneo, open=[0.4, "kerangas_padang"], sand="kerangas_padang", rock="kerangas_padang")

# ---- Java and Bali
java = {"creek": "tropical_stream", "swamp": "delta_swamp_forest", "coast": "tropical_island_coast", "sand": "volcanic_sand", "mangrove": "wet_tropic_mangrove",
        "salt": "wet_tropic_mangrove", "farm": "java_sawah_farm", "rock": "volcano_ash_field", "open": [0.4, "java_kampung_garden"]}
R["Western Java rain forests"] = region("java_lowland_forest", java, high=[[1000, "sunda_montane_forest", 0.4]])
R["Western Java montane rain forests"] = region("java_lowland_forest", java, farm="sunda_highland_farm",
    high=[[900, "sunda_montane_forest"], [2400, "java_casuarina_upper"], [2900, "volcano_ash_field"]])
R["Eastern Java-Bali rain forests"] = region("java_teak_monsoon_forest", java, dense=[0.75, "java_lowland_forest"], high=[[900, "sunda_montane_forest", 0.4]])
R["Eastern Java-Bali montane rain forests"] = region("java_teak_monsoon_forest", java, farm="sunda_highland_farm",
    high=[[900, "sunda_montane_forest"], [1800, "java_casuarina_upper"], [2900, "volcano_ash_field"]])

# ---- the Lesser Sundas, Timor and the Banda Sea's islands
sundas = {"creek": "tropical_stream", "swamp": "delta_swamp_forest", "coast": "tropical_island_coast", "sand": "tropical_island_coast", "mangrove": "wet_tropic_mangrove",
          "salt": "wet_tropic_mangrove", "farm": "lesser_sunda_farm", "rock": "volcano_ash_field", "open": [0.4, "lesser_sunda_savanna"]}
R["Lesser Sundas deciduous forests"] = region("lesser_sunda_monsoon_forest", sundas,
    high=[[1300, "java_casuarina_upper"], [1300, "sunda_montane_forest", 0.6], [2900, "volcano_ash_field"]])
R["Sumba deciduous forests"] = region("lesser_sunda_savanna", sundas, open=None, dense=[0.55, "lesser_sunda_monsoon_forest"], rock="ryukyu_limestone")
R["Timor and Wetar deciduous forests"] = region("lesser_sunda_savanna", sundas, open=None, dense=[0.55, "lesser_sunda_monsoon_forest"], rock="ryukyu_limestone",
    high=[[1200, "timor_highland_eucalypt"]])
R["Banda Sea Islands moist deciduous forests"] = region("lesser_sunda_monsoon_forest", sundas, farm="wallacea_papua_garden", rock="ryukyu_limestone", swamp="sago_swamp")

# ---- Sulawesi and the Moluccas
wallacea = {"creek": "tropical_stream", "swamp": "sago_swamp", "coast": "tropical_island_coast", "sand": "tropical_island_coast", "mangrove": "wet_tropic_mangrove",
            "salt": "wet_tropic_mangrove", "farm": "sulawesi_farm", "rock": "karst_tower", "open": [0.35, "cogon_grassland"]}
R["Sulawesi lowland rain forests"] = region("sulawesi_lowland_forest", wallacea, swamp="delta_swamp_forest", high=[[1000, "wallacea_montane_forest", 0.4]])
R["Sulawesi montane rain forests"] = region("sulawesi_lowland_forest", wallacea, swamp="delta_swamp_forest",
    high=[[900, "wallacea_montane_forest"], [2200, "upper_montane_mossy_forest"]])
moluccas = dict(wallacea, farm="wallacea_papua_garden", rock="volcano_ash_field")
R["Halmahera rain forests"] = region("moluccan_rainforest", moluccas, high=[[1000, "wallacea_montane_forest", 0.4]])
R["Seram rain forests"] = region("moluccan_rainforest", moluccas, rock="karst_tower", high=[[1000, "wallacea_montane_forest", 0.4], [2200, "upper_montane_mossy_forest"]])
R["Buru rain forests"] = region("moluccan_rainforest", moluccas, high=[[1000, "wallacea_montane_forest", 0.4], [2200, "upper_montane_mossy_forest"]])

# ---- New Guinea
papua = {"creek": "tropical_stream", "swamp": "sago_swamp", "coast": "tropical_island_coast", "sand": "tropical_island_coast", "mangrove": "wet_tropic_mangrove",
         "salt": "wet_tropic_mangrove", "farm": "wallacea_papua_garden", "rock": "karst_tower", "open": [0.35, "jhum_regrowth"]}
for name in ("Vogelkop-Aru lowland rain forests", "Northern New Guinea lowland rain and freshwater swamp forests", "Southern New Guinea lowland rain forests"):
    R[name] = region("ng_lowland_rainforest", papua, high=[[1000, "ng_montane_forest", 0.4]])
R["Biak-Numfoor rain forests"] = region("ng_lowland_rainforest", papua, rock="ryukyu_limestone")
R["Yapen rain forests"] = region("ng_lowland_rainforest", papua, high=[[1000, "ng_montane_forest", 0.4]])
highlands = dict(papua, farm="baliem_garden", open=[0.35, "papuan_subalpine_grassland"])
R["Vogelkop montane rain forests"] = region("ng_lowland_rainforest", papua, high=[[1000, "ng_montane_forest"], [2600, "ng_upper_montane_forest"]])
R["Northern New Guinea montane rain forests"] = region("ng_lowland_rainforest", papua, high=[[1000, "ng_montane_forest"], [2600, "ng_upper_montane_forest"]])
R["Central Range Papuan montane rain forests"] = region("ng_lowland_rainforest", papua, farm="baliem_garden",
    high=[[1000, "ng_montane_forest"], [2800, "papuan_subalpine_grassland"], [2800, "ng_upper_montane_forest", 0.35]])
R["Papuan Central Range sub-alpine grasslands"] = region("papuan_subalpine_grassland", highlands, open=None, dense=[0.5, "ng_upper_montane_forest"], rock="carstensz_rock",
    ice="ice_cap", high=[[4300, "carstensz_rock"]])
R["Rock and Ice"] = region("carstensz_rock", rock="carstensz_rock", ice="ice_cap")
R["Southern New Guinea freshwater swamp forests"] = region("sago_swamp", papua, open=[0.4, "paperbark_swamp"], swamp="sago_swamp")
R["New Guinea mangroves"] = region("wet_tropic_mangrove", papua, swamp="wet_tropic_mangrove", open=[0.2, "sago_swamp"])
# the Trans Fly: Cape York's woodland and swamps over the strait, Australia's own stands
R["Trans Fly savanna and grasslands"] = region("cape_york_woodland", {"rock": "sandstone_tropics", "creek": "monsoon_creek", "swamp": "paperbark_swamp",
    "coast": "tropical_coast_dune", "mangrove": "tropical_mangrove", "salt": "tropical_mangrove", "farm": "wallacea_papua_garden"}, dense=[0.7, "ng_lowland_rainforest"])
keep("Arnhem Land tropical savanna", "au")

# ---- the Philippines (Luzon's north, above 18 N, is East Asia's)
phil = {"creek": "tropical_stream", "swamp": "delta_swamp_forest", "coast": "tropical_island_coast", "sand": "tropical_island_coast", "mangrove": "wet_tropic_mangrove",
        "salt": "wet_tropic_mangrove", "farm": "philippine_lowland_farm", "rock": "volcano_ash_field", "open": [0.35, "cogon_grassland"]}
split("Luzon rain forests", "lat", 18.0, "Luzon rain forests, northern Luzon", "Luzon rain forests, central and southern Luzon")
keep("Luzon rain forests, northern Luzon", "ea", "Luzon rain forests")
R["Luzon rain forests, central and southern Luzon"] = region("philippine_lowland_forest", phil, high=[[900, "philippine_montane_forest", 0.4], [1800, "upper_montane_mossy_forest", 0.4]])
split("Luzon montane rain forests", "lat", 18.0, "Luzon montane rain forests, northern Luzon", "Luzon montane rain forests, the Cordillera and the Sierra Madre")
keep("Luzon montane rain forests, northern Luzon", "ea", "Luzon montane rain forests")
R["Luzon montane rain forests, the Cordillera and the Sierra Madre"] = region("philippine_montane_forest", phil, open=[0.3, "cordillera_pine_forest"], farm="cordillera_terrace_farm",
    high=[[1800, "upper_montane_mossy_forest"]])
R["Luzon tropical pine forests"] = region("cordillera_pine_forest", phil, open=None, dense=[0.75, "philippine_montane_forest"], farm="cordillera_terrace_farm",
    high=[[2200, "upper_montane_mossy_forest", 0.6]])
R["Mindanao-Eastern Visayas rain forests"] = region("philippine_lowland_forest", phil, rock="karst_tower", high=[[900, "philippine_montane_forest", 0.4]])
R["Mindanao montane rain forests"] = region("philippine_montane_forest", phil, high=[[1900, "upper_montane_mossy_forest"], [2700, "volcano_ash_field"]])
R["Greater Negros-Panay rain forests"] = region("philippine_lowland_forest", phil, high=[[900, "philippine_montane_forest", 0.4], [2000, "upper_montane_mossy_forest"]])
R["Mindoro rain forests"] = region("philippine_lowland_forest", phil, high=[[900, "philippine_montane_forest", 0.4], [1800, "upper_montane_mossy_forest"]])
R["Palawan rain forests"] = region("philippine_lowland_forest", phil, rock="karst_tower", high=[[900, "philippine_montane_forest", 0.4]])
R["Sulu Archipelago rain forests"] = region("philippine_lowland_forest", phil, open=[0.35, "coastal_palm_grove"], rock="ryukyu_limestone")

# ---- Hainan, Taiwan's south tip, the Guangdong coast and northern Indochina: East Asia's entries
for name in ("Hainan Island monsoon rain forests", "Jian Nan subtropical evergreen forests", "Taiwan subtropical evergreen forests", "South Taiwan monsoon rain forests",
             "South China-Vietnam subtropical evergreen forests", "Red River freshwater swamp forests", "Northern Vietnam lowland rain forests",
             "Northern Thailand-Laos moist deciduous forests", "Northern Khorat Plateau moist deciduous forests", "Luang Prabang montane rain forests",
             "Northern Annamites rain forests"):
    keep(name, "ea")
R["Northern Indochina subtropical forests"] = copy.deepcopy(EA["ecoregions"]["Northern Indochina subtropical forests"])
for half in R["Northern Indochina subtropical forests"]["split"].values():
    if isinstance(half, str):
        keep(half, "ea")
# the Indochina mangroves run from the Red River's mouth to Ca Mau: East Asia's entry north of 18 N, the Mekong delta's
# and the Gulf of Thailand's tall mangroves and shrimp-pond country south of it
split("Indochina mangroves", "lat", 18.0, "Indochina mangroves, the Gulf of Tonkin", "Indochina mangroves, the Gulf of Thailand and the Mekong delta")
keep("Indochina mangroves, the Gulf of Tonkin", "ea", "Indochina mangroves")
plains = {"creek": "bengal_river", "swamp": "marsh_india", "coast": "tropical_island_coast", "sand": "tropical_island_coast", "mangrove": "wet_tropic_mangrove",
          "salt": "wet_tropic_mangrove", "farm": "central_plain_rice_farm", "rock": "karst_tower"}
R["Indochina mangroves, the Gulf of Thailand and the Mekong delta"] = region("wet_tropic_mangrove", plains, swamp="u_minh_melaleuca", open=[0.2, "bengal_village_grove"])

# ---- the Khorat, the central plains, Tonle Sap and the Mekong delta
R["Central Indochina dry forests"] = region("khorat_dry_dipterocarp", plains, farm="khorat_rice_farm", creek="tropical_stream", sand="bengal_river",
    dense=[0.6, "indochina_dry_evergreen"], high=[[700, "indochina_dry_evergreen", 0.4]])
R["Chao Phraya freshwater swamp forests"] = region("bengal_village_grove", plains)
R["Chao Phraya lowland moist deciduous forests"] = region("irrawaddy_moist_forest", plains, farm="khorat_rice_farm", creek="tropical_stream", open=[0.3, "khorat_dry_dipterocarp"])
R["Tonle Sap freshwater swamp forests"] = region("tonle_sap_flooded_forest", plains, swamp="tonle_sap_flooded_forest", open=[0.2, "marsh_india"])
R["Tonle Sap-Mekong peat swamp forests"] = region("bengal_village_grove", plains, swamp="u_minh_melaleuca", dense=[0.45, "u_minh_melaleuca"])

# ---- the south-east: the dry evergreen forest, the Cardamoms, the southern Annamites and Vietnam's dry coast
southeast = dict(plains, creek="tropical_stream", farm="red_earth_farm", rock="karst_tower", open=[0.35, "jhum_regrowth"])
R["Southeast Indochina dry evergreen forests"] = region("indochina_dry_evergreen", southeast, open=[0.35, "khorat_dry_dipterocarp"],
    high=[[900, "indochina_montane_forest", 0.5]])
R["Southern Vietnam lowland dry forests"] = region("indochina_dry_evergreen", southeast, open=[0.35, "south_vietnam_thorn_scrub"], sand="vietnam_coastal_dunes",
    rock="south_vietnam_thorn_scrub", high=[[900, "indochina_montane_forest", 0.5]])
R["Cardamom Mountains rain forests"] = region("cardamom_rainforest", southeast, swamp="u_minh_melaleuca", high=[[700, "dalat_pine_forest"], [700, "indochina_montane_forest", 0.6]])
# a square kilometre of the map at 116.7 E, 20.7 N carries this name (Pratas, a coral atoll, as on East Asia's map); it
# takes the montane forest with the rest
R["Southern Annamites montane rain forests"] = region("indochina_montane_forest", southeast, open=[0.5, "dalat_pine_forest"])

# ---- the small islands
islands = {"creek": "tropical_stream", "swamp": "delta_swamp_forest", "coast": "tropical_island_coast", "sand": "tropical_island_coast", "mangrove": "wet_tropic_mangrove",
           "salt": "wet_tropic_mangrove", "farm": "wallacea_papua_garden", "rock": "ryukyu_limestone"}
R["Palau tropical moist forests"] = region("oceanic_island_forest", islands, open=[0.3, "lesser_sunda_savanna"])
R["Yap tropical dry forests"] = region("oceanic_island_forest", islands, open=[0.45, "lesser_sunda_savanna"])
R["Christmas and Cocos Islands tropical forests"] = region("oceanic_island_forest", islands)
R["South China Sea Islands"] = region("tropical_island_coast", islands)

for name in R:
    R[name] = {k: v for k, v in R[name].items() if v is not None}
    FROM.setdefault(name, "new")

# every ecoregion of the map, and nothing else but the halves of the splits
halves = {h for r in R.values() if "split" in r for h in list(r["split"].values())[1:]}
assert set(MAPPED) == set(R) - halves, (set(MAPPED) - set(R), set(R) - halves - set(MAPPED))

# the stands: the other packs' that the entries name (South Asia's first, then East Asia's, then Australia's: South
# Asia's and East Asia's shared stands are the same layers), then the new ones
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
for stand in sorted(used - set(NEW), key=lambda s: (0 if s in SA["stands"] else 1 if s in EA["stands"] else 2, s)):
    pack = SA if stand in SA["stands"] else EA if stand in EA["stands"] else AU
    assert stand in pack["stands"], stand
    S[stand] = copy.deepcopy(pack["stands"][stand])
    if stand in ABOUT:
        S[stand]["about"] = ABOUT[stand]
for name, stand in NEW.items():
    assert name in used, name
    S[name] = stand
for name in ABOUT:
    assert name in S, name

USED = {kind for s in S.values() for layer in ("tree", "shrub", "ground", "thing") for kind in s[layer][1]}
# where a kind grows: outside its box a stand's next kind takes its place (flora.gd). The other packs' limits are kept
# where they still cut something in this box (92.1-141.1 E, 22.8 N to 11.2 S); one is new
def cuts(box):
    for i in range(50):
        for j in range(35):
            lon, lat = 92.1 + i * 49.0 / 49, 22.8 - j * 34.0 / 34
            inside = all((side == "north_of" and lat > v) or (side == "south_of" and lat < v) or (side == "east_of" and lon > v) or
                         (side == "west_of" and lon < v) for side, v in box.items() if side != "or_south_of")
            if not inside and "or_south_of" in box:
                inside = lat < box["or_south_of"]
            if not inside:
                return True
    return False
LIMITS = {}
for pack in (SA, EA):
    for kind, box in pack["limits"].items():
        # not South Asia's oil palm (Aceh's only there) nor East Asia's palmyra (Bengal's and Myanmar's only there):
        # here both run on through Thailand, Malaysia, Cambodia and Indonesia
        if kind in USED and kind not in LIMITS and kind not in ("oil_palm", "palmyra_palm") and cuts(box):
            LIMITS[kind] = box
LIMITS["roadside_shrine"] = {"west_of": 94.5}   # the Andamans' and the Nicobars' (India's) shrines
LIMITS["ryukyu_pine"] = {"north_of": 20.0}   # the coral limestone's pines: Kenting's and the Batanes', not Biak's or Palau's
for kind in LIMITS:
    assert kind in USED, kind

ABOUT_TEXT = open(os.path.join(HERE, 'about.txt')).read().strip()
data = {"format": 1, "about": ABOUT_TEXT}
data["layers"] = copy.deepcopy(EA["layers"])
tell = dict(EA["telling"])
tell["about"] = EA["telling"]["about"].replace(
    "(the glaciers of the eastern Himalaya, the Nyainqêntanglha, the Hengduan and Gongga, the Kunlun, the Qilian, the Bogda and the Altai)",
    "(the last glaciers of Puncak Jaya)")
assert tell["about"] != EA["telling"]["about"]
data["telling"] = tell
floors = dict(EA["floors"])
floors["about"] = EA["floors"]["about"].split(" The colours are ")[0] + " The colours are Muse's reviewed ground samples where there is one (South-east Asia's red earth under the red-earth farms, Java's volcanic ash under the volcano tops and the grey sands), the other packs' own for the stands brought from them, and the new stands' forest floors, the peat swamps' black, the kerangas' white sand, the limestone's grey and the coasts' sand picked to sit beside them."
data["floors"] = floors
scarce = {"about": EA["scarce"]["about"]}
scarce.update({kind: share for kind, share in EA["scarce"].items() if kind != "about" and kind in USED})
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
print("kinds:", " ".join(sorted(USED)))
