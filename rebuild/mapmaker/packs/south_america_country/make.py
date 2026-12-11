"""Writes South America's what-grows-where table (game/data/maps/south_america/country.json): run python3 make.py,
then check_country.py on the pack folder. Written by a helper on Japan's pattern, 2026-12-10; the reasoning is in
about.txt and in each stand's about."""
import json
import os
HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, '..', '..', '..', 'game', 'data', 'maps')
OUT = os.path.join(GAME, 'south_america', 'country.json')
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
BASALT = "3a3634"
PUNA = "8a7a68"

# ---------------- the Amazon and the Guianas ----------------
st("amazon_terra_firme", "wet", "Terra firme rain forest of the Amazon, the forest that never floods: a closed canopy 30-45 m high of a hundred kinds of tree to the hectare (the rainforest canopy's pictures stand for them all), a kapok or a Brazil nut tree standing over it here and there (Brazil nut keeps to the centre, east and south of the basin), embaúba (cecropia) in the gaps and along the road, açaí and other palms in the wet hollows (the emergents about one Brazil nut and half a kapok to the hectare); saplings and palms beneath, little grass, deep leaf litter and fallen trunks.",
   [580, {"rainforest_canopy": 8, "brazil_nut": 0.016, "ceiba": 0.008, "cecropia": 0.4, "acai_palm": 0.5, "tropical_dry_tree": 0.3}],
   [400, {"tropical_dry_tree": 1, "acai_palm": 0.6, "cecropia": 0.4}, 0.2],
   [2000, {"green_tussock": 2, "bracken": 0.4}],
   [30, {"log_wet": 5}], ["jungle", 1.0, "5a4630"])
st("amazon_bamboo_forest", "wet", "The bamboo forest of the south-western Amazon (Acre, Madre de Dios, Pando and the upper Purus and Juruá): the terra firme broken and smothered by thickets of Guadua bamboo (the paca, shown by the bamboo's pictures) that climb into the canopy and die back together every thirty years, Brazil nut trees and kapoks standing over it, embaúba everywhere in the gaps.",
   [420, {"rainforest_canopy": 6, "brazil_nut": 0.03, "ceiba": 0.01, "cecropia": 1.2, "acai_palm": 0.3}],
   [900, {"bamboo": 5, "tropical_dry_tree": 0.8, "cecropia": 0.4}, 0.2],
   [2000, {"green_tussock": 2, "bracken": 0.4}],
   [35, {"log_wet": 5}], ["jungle", 1.0, "5a4630"])
st("guiana_shield_forest", "wet", "Rain forest of the Guiana Shield and the Precambrian uplands north and south of the Amazon (Guyana, Suriname, French Guiana, Amapá, the Venezuelan and Colombian piedmont): tall closed forest of greenheart, wallaba and the like (the rainforest canopy), kapoks and a few Brazil nut trees, embaúba in the gaps, palms in the swales, and the shield showing through as mossy granite boulders and the odd bare granite dome.",
   [560, {"rainforest_canopy": 8, "ceiba": 0.008, "brazil_nut": 0.008, "cecropia": 0.6, "acai_palm": 0.5}],
   [380, {"tropical_dry_tree": 1, "acai_palm": 0.5, "tree_fern": 0.2}, 0.2],
   [2000, {"green_tussock": 2, "bracken": 0.3}],
   [40, {"log_wet": 4, "granite_mossy": 2, "granite_boulder": 0.6, "granite_tor": 0.3}], ["jungle", 1.0, "5a4630"])
st("tepui_slope_forest", "wet", "Forest of the tepui slopes and the higher Guiana uplands (about 900-1500 m): lower and mossier than the lowland forest, tree ferns and climbing bamboo beneath, waterfalls off sandstone ledges, boulders of buff sandstone and granite.",
   [520, {"rainforest_canopy": 8, "cecropia": 0.4}],
   [1000, {"tree_fern": 3, "chusquea": 2, "tropical_dry_tree": 0.5}, 0.25],
   [5000, {"green_tussock": 2.5, "bracken": 1}],
   [70, {"log_wet": 3, "granite_mossy": 2, "sandstone_buff_rock": 1.5, "sandstone_rock": 1}], ["moss", 0.7, "3f5a2c"])
st("tepui_summit", "wet", "The tops of the tepuis (Roraima, Auyán-tepui, the Chimantá massif): black, water-sculpted sandstone pavements and ledges with pools, low dense scrub of tepui shrubs in the cracks (shown by tree ferns and tepui bamboo, the closest pictures there are), sedges and bog grasses in the hollows; the cloud lies on it most days.",
   [40, {"rainforest_canopy": 1}, 0.0],
   [700, {"chusquea": 2, "tree_fern": 1.5}, 0.15],
   [9000, {"green_tussock": 4, "paramo_grass": 1}, 0.3],
   [220, {"sandstone_buff_ledge": 3, "sandstone_buff_rock": 4, "sandstone_rock": 3, "talus": 1}], ["rock", 0.9, "2e2a28"], [0.5, "2e2a28"])
st("amazon_campinarana", "wet", "Campinarana and caatinga amazônica of the Rio Negro: low, thin, pale forest on bleached white sand by black-water rivers, the trees slender and crooked, often under 15 m, open enough to see through, with sedges and lichen on the sand between and palms in the wet hollows.",
   [380, {"rainforest_canopy": 4, "tropical_dry_tree": 4, "moriche_palm": 0.4, "acai_palm": 0.4}],
   [700, {"tropical_dry_tree": 2, "acai_palm": 0.4}, 0.2],
   [6000, {"green_tussock": 4, "dry_grass": 1}],
   [20, {"log_wet": 3}], ["sand", 0.8, "c8bfa8"])
st("amazon_varzea", "wet", "Várzea, the white-water flooded forest of the Amazon and its muddy tributaries, under water for months each year: kapoks and tall flood trees (the rainforest canopy) with buttresses and water stains high on the trunks, açaí palms in clumps, embaúba and Salix humboldtiana willows on the young bars, aninga along the channel banks and floating meadows of canarana grass (shown by reeds) in the backwaters.",
   [450, {"rainforest_canopy": 5, "ceiba": 0.04, "acai_palm": 1.5, "cecropia": 1.2, "river_willow": 0.4, "moriche_palm": 0.3}],
   [500, {"aninga": 2, "tropical_dry_tree": 1, "acai_palm": 0.5}, 0.2],
   [8000, {"reeds": 2.5, "green_tussock": 2}, 0.3],
   [40, {"log_river": 4, "log_wet": 2, "driftwood": 0.6}], ["mud", 0.8, "4a3a2c"])
st("amazon_river_edge", "wet", "The bank of an Amazonian river: a wall of embaúba, Salix humboldtiana willows and açaí on the fresh mud, kapoks and flood trees behind, aninga thickets in the shallows, rafts of floating grass (canarana) and stranded trunks on the beaches.",
   [380, {"cecropia": 3, "river_willow": 1.5, "acai_palm": 1.5, "ceiba": 0.1, "rainforest_canopy": 2}, 0.4],
   [700, {"aninga": 3, "tropical_dry_tree": 1}, 0.3],
   [12000, {"reeds": 3, "green_tussock": 2}, 0.4],
   [30, {"log_river": 4, "driftwood": 1.5}], ["mud", 0.8, "4a3a2c"], [0.15, "6a5a48"])
st("amazon_aguajal", "wet", "Aguajal (buritizal): a palm swamp of the Amazon lowlands, a near-pure stand of moriche (aguaje, buriti) palms over standing water and peat, with açaí, aninga and sedges between.",
   [420, {"moriche_palm": 7, "acai_palm": 1.5, "rainforest_canopy": 1}, 0.3],
   [300, {"aninga": 2, "acai_palm": 0.5}, 0.1],
   [14000, {"green_tussock": 3, "reeds": 2, "cattail": 0.4}, 0.5],
   [10, {"log_wet": 2}], ["mud", 0.9, "3a2f28"])
st("amazon_pasture", "some", "Cleared land in the Amazon (Rondônia, Acre, Pará, Caquetá): rank Brachiaria cattle pasture to the horizon, the Brazil nut trees that the law forbids cutting left standing alone, a dead giant here and there, babaçu palms (shown by the acurí, of the same genus) and embaúba coming back, charred logs, leafcutter ant nests and the low termite mounds of the pastures.",
   [35, {"brazil_nut": 2, "acuri_palm": 2, "cecropia": 1.5, "rainforest_canopy": 0.8, "dead_tree": 0.6, "ceiba": 0.3}, 0.03],
   [60, {"cecropia": 1, "tropical_dry_tree": 1}, 0.05],
   [40000, {"pasture": 8, "green_tussock": 1.5, "corn": 0.2}, 0.8],
   [5, {"log_wet": 1.5, "termite_cone": 1.5, "ant_mound": 1}], ["grass", 1.0, "6f9440"])
st("amazon_farm", "some", "Farm plots of the Amazon lowlands: cattle pasture before all else, upland rice, maize and cassava on new clearings (shown by maize: upland rice is not a flooded paddy), bananas round the houses (no picture), with embaúba, babaçu palms and charred stumps at the edges.",
   [20, {"cecropia": 2, "acuri_palm": 1.5, "brazil_nut": 0.6, "dead_tree": 0.4}, 0.03],
   [30, {"cecropia": 1}, 0.05],
   [40000, {"pasture": 6, "corn": 2.5, "green_tussock": 0.5}, 0.8],
   [3, {"log_wet": 1.5, "termite_cone": 1}], ["crop", 0.9, "7a8a44"])
st("varzea_meadow", "wet", "Open floodplain of the lower Amazon and the estuary (Marajó, Gurupá, Monte Alegre): wet grassland and floating meadow grazed by water buffalo, lines of açaí and moriche palms along the channels, aninga in the creeks, a flood tree or a kapok standing alone.",
   [30, {"acai_palm": 3, "moriche_palm": 2, "ceiba": 0.5, "cecropia": 1, "rainforest_canopy": 0.6}, 0.03],
   [120, {"aninga": 2, "tropical_dry_tree": 0.5}, 0.1],
   [36000, {"green_tussock": 4, "reeds": 2.5, "pasture": 1.5, "cattail": 0.5}, 0.7],
   [2, {"log_river": 1}], ["mud", 0.7, "4a3a2c"])
st("estuary_palm_swamp", "wet", "Freshwater tidal forest of the Amazon and Orinoco estuaries and the Guiana coast: açaí (manicole) and moriche palms in a dense stand over tidal mud, flood trees and a few kapoks, aninga walls along every channel, mangrove where the salt reaches.",
   [500, {"acai_palm": 4, "moriche_palm": 3, "rainforest_canopy": 2, "ceiba": 0.3, "red_mangrove": 0.3}, 0.3],
   [600, {"aninga": 3, "acai_palm": 1}, 0.2],
   [8000, {"reeds": 2, "green_tussock": 2}, 0.3],
   [20, {"log_river": 3, "driftwood": 0.5}], ["mud", 1.0, "3a2f28"])
st("tropical_marsh", "wet", "A tropical freshwater marsh (the ciénagas of the Magdalena and Sinú, the herbaceous swamps of the Orinoco and the Guiana coast): sheets of reed, cattail and sawgrass in standing water, floating meadows, moriche palms and a few flood trees on the hummocks.",
   [40, {"moriche_palm": 3, "rainforest_canopy": 1, "tropical_dry_tree": 1}, 0.03],
   [100, {"aninga": 1.5, "tropical_dry_tree": 0.5}, 0.05],
   [30000, {"reeds": 4, "cattail": 3, "sawgrass": 2, "green_tussock": 2}, 0.7],
   [2, {"log_wet": 1}], ["mud", 0.9, "3a2f28"])
st("babacu_forest", "some", "The babaçu country of Maranhão, Piauí and Tocantins: where the forest has been cut the babaçu palm (shown by the acurí, of the same genus) comes back by the million, groves of tall feather palms standing over pasture and over secondary forest, the women's nut-cracking paths between; embaúba and dry-forest trees among them.",
   [300, {"acuri_palm": 6, "tropical_dry_tree": 2, "rainforest_canopy": 1.5, "cecropia": 0.6, "ipe_amarelo": 0.2}, 0.1],
   [300, {"acuri_palm": 1.5, "tropical_dry_tree": 1, "caatinga_thorn": 0.3}, 0.1],
   [20000, {"pasture": 3, "green_tussock": 2, "llanos_grass": 1}, 0.4],
   [10, {"log_dry": 2, "termite_cone": 1}], ["jungle", 0.7, "8a6a44"])

# ---------------- the Llanos, the Beni, the Pantanal and the northern savannas ----------------
st("llanos_savanna", "some", "The Llanos of the Orinoco: level grassland of Trachypogon bunchgrass, green and half flooded in the rains and burnt gold in the dry months, chaparro and other fire-proof twisted trees (the cerrado tree's pictures) standing alone, palma llanera in the low wet ground (shown by the carandá, of the same genus), the odd samán, termite mounds and leafcutter nests on the higher ground. The monkeypod (Samanea saman) in its open-grown form, a short leaning trunk under a light-green umbrella twice as wide as tall, stands alone in the grass (never inside closed forest).",
   [30, {"cerrado_tree": 3, "caranda_palm": 2, "saman": 0.4, "moriche_palm": 0.6, "tropical_dry_tree": 0.6, "monkeypod": 0.5}, 0.03],
   [60, {"cerrado_tree": 1}, 0.05],
   [36000, {"llanos_grass": 6, "green_tussock": 2, "dry_grass": 1.5, "pasture": 0.6}, 0.6],
   [6, {"termite_cone": 2.5, "ant_mound": 1, "log_savanna": 0.6}], ["grass", 0.9, "a89a5e"])
st("llanos_gallery", "some", "A morichal and gallery forest of the Llanos: lines of tall moriche palms along the slow creeks and in the wet hollows, a ribbon of gallery forest with samán, kapok, apamate (shown by the ipê roxo) and the royal palm of the Orinoco, reed and grass at the water.",
   [320, {"moriche_palm": 5, "rainforest_canopy": 2, "saman": 0.8, "ceiba": 0.4, "ipe_roxo": 0.4, "royal_palm": 0.4, "tropical_dry_tree": 1}, 0.3],
   [300, {"tropical_dry_tree": 1, "aninga": 0.5}, 0.15],
   [14000, {"green_tussock": 3, "reeds": 2, "llanos_grass": 1}, 0.4],
   [12, {"log_river": 2, "log_savanna": 1}], ["mud", 0.6, "5a4a38"])
st("llanos_estero", "wet", "Esteros of the Apure and the Casanare: flooded savanna under a hand's depth of water half the year, tall sedges and grasses, reed, cattail and sawgrass, clumps of palma llanera and moriche on the islands, cracked mud in the dry season.",
   [25, {"caranda_palm": 3, "moriche_palm": 2, "tropical_dry_tree": 0.5}, 0.02],
   [40, {"aninga": 0.6, "tropical_dry_tree": 0.4}, 0.03],
   [32000, {"green_tussock": 4, "reeds": 2.5, "cattail": 1.5, "sawgrass": 1, "llanos_grass": 1}, 0.7],
   [2, {"termite_cone": 0.5, "log_river": 0.5}], ["mud", 0.9, "3a2f28"])
st("llanos_dry_forest", "some", "Dry forest of the Llanos piedmont and the edges of the plain (Apure-Villavicencio, the western Llanos): deciduous forest of samán, kapok, apamate and araguaney in flower (the ipês), dry-forest trees and royal palms, much of it now cut to pasture and rice with the big trees left.",
   [320, {"tropical_dry_tree": 5, "saman": 1, "ceiba": 0.6, "ipe_roxo": 0.5, "ipe_amarelo": 0.5, "royal_palm": 0.5, "rainforest_canopy": 1, "acuri_palm": 0.3}, 0.1],
   [450, {"tropical_dry_tree": 1.5, "cerrado_tree": 0.5}, 0.15],
   [12000, {"llanos_grass": 2, "green_tussock": 2, "pasture": 1}, 0.4],
   [12, {"log_dry": 2, "termite_cone": 0.6}], ["leaves", 0.8, "8a6a44"])
st("llanos_farm", "some", "Farmland of the Llanos and the Orinoco plains (Casanare, Meta, Portuguesa, Guárico): irrigated rice before all else, maize and sorghum, oil palm plantations (no picture: not shown), and improved cattle pasture, with samán and kapok left for shade and moriche palms in the drains. The monkeypod (Samanea saman) in its open-grown form, a short leaning trunk under a light-green umbrella twice as wide as tall, stands alone in the grass (never inside closed forest).",
   [25, {"saman": 1.5, "ceiba": 0.6, "moriche_palm": 1, "royal_palm": 0.6, "tropical_dry_tree": 1, "monkeypod": 1.0}, 0.03],
   [30, {"tropical_dry_tree": 1}, 0.05],
   [42000, {"rice_paddy": 4, "pasture": 3, "corn": 2}, 0.8],
   [2, {"termite_cone": 1, "log_dry": 0.5}], ["crop", 0.9, "7a8a44"])
st("guiana_savanna", "some", "The savannas of the Guiana Shield (the Gran Sabana, the Rupununi, the lavrado of Roraima and the Amapá savannas): open bunchgrass on white sand and red laterite, chaparro and twisted savanna trees, moriche palms in long lines down the creeks, termite mounds, and outcrops of granite and of the Roraima sandstone and red jasper.",
   [25, {"cerrado_tree": 3, "moriche_palm": 1.5, "tropical_dry_tree": 0.6}, 0.02],
   [60, {"cerrado_tree": 1}, 0.05],
   [30000, {"llanos_grass": 6, "green_tussock": 2, "dry_grass": 1}, 0.6],
   [14, {"termite_cone": 2, "granite_boulder": 1, "granite_sheet": 0.4, "sandstone_buff_rock": 0.8, "sandstone_red_rock": 0.4}], ["sand", 0.6, "b8a888"])
st("moxos_savanna", "some", "The Llanos de Moxos in the Beni: flooded grassland the size of England, under water for months, broken by forest islands of motacú palm (the acurí) and palma blanca (the carandá), moriche palms in the wet hollows, termite mounds on the higher ground and the raised fields and causeways of the old Moxos people.",
   [35, {"acuri_palm": 3, "caranda_palm": 2, "moriche_palm": 1, "tropical_dry_tree": 1.5, "rainforest_canopy": 0.6}, 0.03],
   [80, {"tropical_dry_tree": 1, "cerrado_tree": 0.5}, 0.05],
   [34000, {"green_tussock": 4, "llanos_grass": 3, "reeds": 1, "pasture": 0.6}, 0.6],
   [5, {"termite_cone": 2, "termite_dome": 1, "log_savanna": 0.5}], ["grass", 0.9, "8a9a52"])
st("palm_forest_island", "some", "A forest island of the flooded savannas (the Beni, the Pantanal's cordilheiras and capões): dense evergreen and semi-deciduous trees on ground a metre above the flood, motacú and acurí palms crowding the edge, ipês and figs, carandá palms out in the grass around it.",
   [480, {"tropical_dry_tree": 4, "rainforest_canopy": 2, "acuri_palm": 2.5, "ipe_roxo": 0.5, "ipe_amarelo": 0.5, "caranda_palm": 0.5}],
   [500, {"tropical_dry_tree": 1.5, "acuri_palm": 0.6}, 0.15],
   [6000, {"green_tussock": 2, "pasture": 0.5}],
   [25, {"log_dry": 2, "termite_dome": 0.6}], ["jungle", 0.9, "6a4a30"])
st("pantanal_mosaic", "some", "The Pantanal in the dry season: level grassland between lagoons, groves of carandá palms and stands of acurí, cambará trees in flower (shown by the dry-forest tree), piúva and ipê in flower, forest islands on every rise, termite mounds standing out of the grass, cattle trails.",
   [40, {"caranda_palm": 3, "acuri_palm": 2, "tropical_dry_tree": 2, "ipe_roxo": 0.6, "ipe_amarelo": 0.5}, 0.03],
   [80, {"tropical_dry_tree": 1, "cerrado_tree": 0.6}, 0.05],
   [34000, {"green_tussock": 4, "llanos_grass": 2, "pasture": 1.5, "reeds": 0.5}, 0.6],
   [8, {"termite_cone": 2, "termite_dome": 1, "log_savanna": 0.6}], ["grass", 0.9, "8a9a52"])
st("pantanal_baia", "wet", "A baía and its flooded fringes in the Pantanal: open water edged with taboa cattail, reed and water hyacinth meadows, wading grassland flooded for months, carandá palms standing in the water.",
   [15, {"caranda_palm": 3, "tropical_dry_tree": 1}, 0.02],
   [30, {"tropical_dry_tree": 0.5}, 0.02],
   [34000, {"green_tussock": 4, "cattail": 2.5, "reeds": 2.5, "sawgrass": 0.6}, 0.7],
   [1, {"log_river": 1}], ["mud", 0.9, "3a2f28"])
st("tropical_gallery_south", "some", "A gallery forest of the southern savannas (the Pantanal, the Chiquitanía and the Paraguay river): tall semi-deciduous trees, figs, ipês and kapok-like bottle trees, acurí palms and bamboo at the water, Salix humboldtiana willows on the sand bars.",
   [380, {"rainforest_canopy": 3, "tropical_dry_tree": 3, "acuri_palm": 1.2, "ipe_roxo": 0.6, "ceiba": 0.4, "river_willow": 0.5}, 0.3],
   [500, {"tropical_dry_tree": 1.5, "bamboo": 0.6}, 0.2],
   [10000, {"green_tussock": 3, "reeds": 1.5}, 0.4],
   [25, {"log_river": 3, "driftwood": 0.4}], ["mud", 0.6, "5a4a38"])
st("chiquitano_dry_forest", "some", "Chiquitano dry forest of eastern Bolivia and western Mato Grosso: tall deciduous forest grey and leafless through the winter, with tajibo (the ipês) flaming yellow and pink, swollen-trunked bottle trees (shown by the kapok), quebracho, motacú palms (the acurí), dry-forest trees and, on the shallow soils, cerrado trees; granite domes of the shield stand out of it.",
   [420, {"tropical_dry_tree": 6, "ipe_amarelo": 0.8, "ipe_roxo": 0.8, "ceiba": 0.25, "quebracho_colorado": 0.6, "acuri_palm": 0.8, "cerrado_tree": 0.6}],
   [500, {"tropical_dry_tree": 1.5, "caatinga_thorn": 0.6, "mandacaru": 0.2}, 0.15],
   [9000, {"dry_grass": 2, "green_tussock": 2, "llanos_grass": 1}],
   [30, {"log_dry": 3, "granite_boulder": 1, "granite_tor": 0.6, "granite_sheet": 0.4}], ["leaves", 0.8, "8a6a44"])
st("transition_forest", "some", "The forest between the Amazon and the cerrado in Mato Grosso, Rondônia and Pará: lower and more open than the rain forest, semi-deciduous, with Brazil nut trees and kapok over it, ipês, babaçu (shown by the acurí) and embaúba, cerrado trees on the poorer ground.",
   [450, {"rainforest_canopy": 5, "tropical_dry_tree": 2.5, "brazil_nut": 0.02, "ceiba": 0.006, "ipe_amarelo": 0.4, "acuri_palm": 0.6, "cecropia": 0.5, "cerrado_tree": 0.4}],
   [450, {"tropical_dry_tree": 1.5, "bamboo": 0.4}, 0.15],
   [6000, {"green_tussock": 2, "llanos_grass": 1, "bracken": 0.3}],
   [30, {"log_dry": 2, "log_wet": 2}], ["jungle", 0.9, "6a4a30"])
st("soy_frontier_farm", "some", "The farm frontier of Mato Grosso, western Bahia, the Matopiba and eastern Bolivia: fields of soy to the horizon followed by a second crop of maize or cotton the same year (soy and the beans have no pictures: shown by the wheat), Brachiaria pasture, the legal reserve of forest left in blocks, and nothing else; termite mounds in the pastures.",
   [12, {"cerrado_tree": 2, "tropical_dry_tree": 1.5, "acuri_palm": 0.6, "brazil_nut": 0.3}, 0.02],
   [20, {"cerrado_tree": 1}, 0.03],
   [45000, {"wheat": 5, "corn": 2.5, "cotton": 1.5, "pasture": 1.5}, 0.85],
   [1, {"termite_cone": 1, "log_dry": 0.3}], ["crop", 1.0, "a08a50"])

# ---------------- the cerrado ----------------
st("cerrado", "some", "Cerrado sensu stricto, the savanna of central Brazil: twisted, thick-barked trees 3-8 m high (pequi, pau-terra, barbatimão, lixeira: the cerrado tree's pictures), standing apart over tall bunchgrass, an ipê amarelo flaming in the dry season, buriti in the wet lines, cupinzeiros (termite mounds) and leafcutter nests everywhere, burnt and black after the dry-season fires and green again in days; red latosol, sandstone ledges on the chapadas.",
   [180, {"cerrado_tree": 8, "ipe_amarelo": 0.6, "tropical_dry_tree": 0.5}, 0.1],
   [400, {"cerrado_tree": 2}, 0.2],
   [24000, {"llanos_grass": 5, "dry_grass": 2, "green_tussock": 1.5, "bracken": 0.2}, 0.5],
   [22, {"termite_cone": 4, "termite_dome": 1.5, "ant_mound": 1, "log_savanna": 1, "sandstone_red_rock": 0.4, "sandstone_rock": 0.3}], ["grit", 0.6, "9a5a3a"])
st("cerradao", "some", "Cerradão and dry forest of the cerrado: where the soil is deeper the savanna trees close into a low forest 8-15 m high, cerrado trees with dry-forest trees and ipês, a few babaçu and acurí palms.",
   [420, {"cerrado_tree": 4, "tropical_dry_tree": 4, "ipe_amarelo": 0.5, "ipe_roxo": 0.3, "acuri_palm": 0.3}],
   [500, {"cerrado_tree": 1.5, "tropical_dry_tree": 1}, 0.15],
   [9000, {"llanos_grass": 2, "dry_grass": 1.5, "green_tussock": 1}],
   [24, {"log_dry": 3, "termite_cone": 1.5, "termite_dome": 0.5}], ["leaves", 0.8, "8a5a3a"])
st("campo_limpo", "some", "Open land of the northern cerrado: campo limpo and campo sujo on the chapadões (Jalapão, the Mangabeiras, the Piauí tablelands), grass to every horizon with a few shrubby cerrado trees, and as much again cleared to Brachiaria cattle pasture in Tocantins, Maranhão and Piauí (the two lie in patches side by side); thousands of termite mounds standing out of it, the rheas and the maned wolf.",
   [6, {"cerrado_tree": 3}, 0.0],
   [120, {"cerrado_tree": 1}, 0.05],
   [32000, {"llanos_grass": 4, "pasture": 4, "dry_grass": 1.5, "green_tussock": 1.5}, 0.6],
   [24, {"termite_cone": 5, "termite_dome": 2, "ant_mound": 0.6}], ["grass", 0.8, "b09a5a"])
st("cerrado_vereda", "wet", "A vereda and gallery forest of the cerrado: a line of buriti palms down a wet, grassy valley floor, with a narrow band of evergreen gallery forest along the stream itself, sedges and wet grass and black peat.",
   [300, {"moriche_palm": 5, "rainforest_canopy": 2.5, "tropical_dry_tree": 1, "acai_palm": 0.3}, 0.3],
   [300, {"tropical_dry_tree": 1, "tree_fern": 0.2}, 0.1],
   [26000, {"green_tussock": 5, "reeds": 1, "llanos_grass": 1}, 0.6],
   [8, {"log_wet": 2}], ["mud", 0.6, "3a3028"])
st("cerrado_pasture", "some", "Cerrado cleared to pasture: Brachiaria in every direction, pequi and other cerrado trees left alone in the grass, buriti in the wet lines, termite mounds by the thousand.",
   [12, {"cerrado_tree": 3, "moriche_palm": 0.5, "ipe_amarelo": 0.3}, 0.02],
   [30, {"cerrado_tree": 1}, 0.03],
   [40000, {"pasture": 7, "llanos_grass": 1, "dry_grass": 1}, 0.8],
   [20, {"termite_cone": 4, "ant_mound": 0.6}], ["grass", 1.0, "8a9a4c"])
st("cane_country", "some", "Sugar cane country: the São Paulo plateau and the Triângulo Mineiro, the Zona da Mata of Pernambuco and Alagoas, Tucumán and Jujuy, the Santa Cruz plain: cane in great blocks to the horizon, burnt and cut in the dry season, with soy and maize in the rotation, pasture between, a line of old forest trees or palms along a creek.",
   [12, {"tropical_dry_tree": 2, "rainforest_canopy": 0.6, "ipe_roxo": 0.4, "royal_palm": 0.3}, 0.02],
   [15, {"tropical_dry_tree": 1}, 0.03],
   [42000, {"sugar_cane": 7, "wheat": 1, "corn": 0.8, "pasture": 1.2}, 0.85],
   [1, {"log_dry": 0.5}], ["crop", 1.0, "7a7a44"])
st("cerrado_south_farm", "some", "Farmland of the southern cerrado (Goiás, Mato Grosso do Sul, southern Mato Grosso and the Triângulo): soy followed by second-crop maize to the horizon (soy shown by the wheat), sugar cane round the mills of southern Goiás and the Triângulo, cotton in places, Brachiaria pasture, the legal reserve of cerrado left in blocks; termite mounds in the pastures.",
   [12, {"cerrado_tree": 2, "tropical_dry_tree": 1.5, "ipe_amarelo": 0.3}, 0.02],
   [20, {"cerrado_tree": 1}, 0.03],
   [45000, {"wheat": 4, "corn": 2.5, "sugar_cane": 1.8, "pasture": 1.5, "cotton": 0.4}, 0.85],
   [1, {"termite_cone": 1, "log_dry": 0.3}], ["crop", 1.0, "9a6a44"])
st("campo_rupestre", "dry", "Campos rupestres of the Espinhaço and the Chapada Diamantina (Serra do Cipó, Diamantina, Itacolomi): white quartzite pavements and blocks, golden grass and everlasting-flower meadows on the sand between, canela-de-ema and bromeliads on the rocks (no pictures: shown by grass), dwarfed cerrado trees in the cracks.",
   [20, {"cerrado_tree": 3}, 0.0],
   [200, {"cerrado_tree": 1}, 0.1],
   [16000, {"llanos_grass": 3, "dry_grass": 3, "green_tussock": 2}, 0.4],
   [160, {"quartz_blow": 4, "sandstone_buff_rock": 3, "sandstone_buff_ledge": 1.5, "sandstone_rock": 1.5, "talus": 0.5}], ["grit", 0.9, "d8d0c0"], [0.4, "cfc8b8"])
st("chapada_rocks", "dry", "Sandstone and quartzite bluffs and ledges of the Brazilian plateaus (the chapadas of Guimarães, the Veadeiros, the Diamantina and the Mesas): red and buff cliffs, slabs and boulders with cerrado trees and cacti on the ledges.",
   [40, {"cerrado_tree": 3, "tropical_dry_tree": 1}, 0.02],
   [250, {"cerrado_tree": 1.5, "facheiro": 0.3}, 0.1],
   [8000, {"llanos_grass": 2, "dry_grass": 2}, 0.3],
   [200, {"sandstone_red_rock": 3, "sandstone_red_ledge": 1.5, "sandstone_buff_rock": 2, "sandstone_rock": 2, "quartz_blow": 1, "sandstone_ledge": 0.6, "talus": 1}], ["rock", 0.8, "8a4a30"], [0.4, "9a6a4a"])

# ---------------- the Caatinga and the dry north-east ----------------
st("caatinga_scrub", "dry", "Caatinga, the 'white forest' of Brazil's north-east: a grey, leafless tangle of thorny jurema-preta and catingueira 3-6 m high (the caatinga thorn), umbuzeiros with wide umbrella crowns, the mandacaru and facheiro candelabras standing over it, xique-xique sprawling on the stony ground, juazeiro staying green through the drought (shown by the dry-forest tree); everything turns green within days of rain. Granite lajedos and inselbergs, sandstone in the Serra da Capivara.",
   [120, {"caatinga_thorn": 4, "umbuzeiro": 1.5, "tropical_dry_tree": 1.2, "mandacaru": 1, "facheiro": 0.6}, 0.1],
   [1400, {"caatinga_thorn": 5, "xique_xique": 1.5, "mandacaru": 0.6, "facheiro": 0.6, "prickly_pear": 0.3}, 0.4],
   [7000, {"dry_grass": 4, "green_tussock": 1}, 0.3],
   [70, {"log_arid": 3, "granite_sheet": 1, "granite_boulder": 1.5, "granite_tor": 0.5, "sandstone_red_rock": 0.4}], ["grit", 0.8, "a09080"], [0.2, "a09888"])
st("caatinga_arborea", "dry", "Tall caatinga (caatinga arbórea) and the dry forest of the river valleys: braúna, aroeira, umburana and barriguda bottle trees 8-15 m (dry-forest trees and the kapok's pictures), umbuzeiros, ipês, mandacaru, the thorn thicket beneath.",
   [320, {"tropical_dry_tree": 4, "caatinga_thorn": 2, "umbuzeiro": 1.2, "ceiba": 0.4, "ipe_amarelo": 0.4, "mandacaru": 0.8, "facheiro": 0.4}],
   [1000, {"caatinga_thorn": 4, "xique_xique": 0.5, "mandacaru": 0.4}, 0.3],
   [5000, {"dry_grass": 3, "green_tussock": 1}],
   [50, {"log_arid": 3, "granite_boulder": 1, "limestone_karren": 0.3}], ["leaves", 0.7, "9a8060"])
st("caatinga_serra", "dry", "The higher ground of the Caatinga (the Borborema, the Araripe and Ibiapaba edges, the serras of Bahia): denser scrub with cerrado trees mixed in, thorn, bromeliads and cacti on sandstone and granite, cooler and greener.",
   [200, {"caatinga_thorn": 3, "cerrado_tree": 2, "tropical_dry_tree": 2, "mandacaru": 0.5, "facheiro": 0.5}, 0.1],
   [900, {"caatinga_thorn": 3, "cerrado_tree": 1, "xique_xique": 0.4}, 0.3],
   [9000, {"dry_grass": 3, "llanos_grass": 1.5, "green_tussock": 1}, 0.3],
   [90, {"granite_boulder": 2, "sandstone_rock": 1.5, "sandstone_red_rock": 0.6, "log_arid": 1.5, "granite_tor": 0.5}], ["grit", 0.8, "9a7a60"], [0.25, "9a8a78"])
st("lajedo", "dry", "A lajedo or inselberg of the north-eastern backlands (Quixadá, Patos, the Pai Mateus): a bare grey granite dome or pavement with cacti (xique-xique, facheiro, coroa-de-frade) and bromeliads in its cracks and a thorn thicket round its foot.",
   [10, {"caatinga_thorn": 2, "umbuzeiro": 1}, 0.0],
   [300, {"xique_xique": 3, "facheiro": 1.5, "caatinga_thorn": 1.5, "mandacaru": 0.6}, 0.15],
   [1500, {"dry_grass": 2}, 0.2],
   [220, {"granite_sheet": 4, "granite_tor": 2, "granite_boulder": 3, "talus": 0.5}], ["rock", 0.9, "6a6460"], [0.3, "8a8680"])
st("caatinga_river", "dry", "A river of the sertão, dry for most of the year: a sandy bed with carnaúba palms in groves along it (shown by the carandá, of the same genus), juazeiro and oiticica evergreen over the sand, a ribbon of taller trees, the water in pools.",
   [220, {"caranda_palm": 3, "tropical_dry_tree": 3, "caatinga_thorn": 1, "umbuzeiro": 0.4, "ceiba": 0.2}, 0.2],
   [500, {"caatinga_thorn": 2, "tropical_dry_tree": 1}, 0.2],
   [8000, {"green_tussock": 2, "dry_grass": 2, "reeds": 0.5}, 0.3],
   [20, {"log_arid": 2, "granite_boulder": 1}], ["sand", 0.7, "b8a888"], [0.2, "a09888"])
st("caatinga_farm", "dry", "Small farms of the sertão and the agreste: maize and beans (shown by maize) planted with the first rains, cotton here and there, buffel grass pasture, forage palma (Opuntia, shown by the prickly pear) in rows for the goats and cattle, carnaúba and umbuzeiros left in the fields, stone and thorn fences.",
   [12, {"umbuzeiro": 2, "caranda_palm": 1, "tropical_dry_tree": 1, "caatinga_thorn": 1}, 0.02],
   [40, {"caatinga_thorn": 2, "prickly_pear": 1}, 0.05],
   [36000, {"corn": 4, "pasture": 3, "prickly_pear": 1.2, "cotton": 0.6, "dry_grass": 1}, 0.8],
   [3, {"granite_boulder": 1, "log_arid": 0.5}], ["crop", 0.8, "9a8058"])
st("atlantic_dry_forest", "dry", "Mata seca of northern Minas and south-western Bahia: tall deciduous forest on limestone and the São Francisco terraces, barrigudas with bottle trunks (the kapok), aroeira, ipês in flower, umbuzeiro, mandacaru and facheiro, a thorn layer beneath; grey limestone cliffs and caves (Peruaçu).",
   [380, {"tropical_dry_tree": 5, "ceiba": 0.8, "ipe_roxo": 0.6, "ipe_amarelo": 0.6, "umbuzeiro": 0.6, "mandacaru": 0.4}],
   [700, {"caatinga_thorn": 3, "tropical_dry_tree": 1, "facheiro": 0.4}, 0.2],
   [6000, {"dry_grass": 3, "green_tussock": 1}],
   [45, {"log_arid": 3, "limestone_karren": 1, "limestone_pavement": 0.4}], ["leaves", 0.7, "9a8060"])
st("limestone_outcrop", "dry", "Limestone outcrops of the São Francisco basin and the Bahia karst: fluted grey pavements, pinnacles and cliffs with mandacaru, facheiro and bottle trees in the cracks.",
   [40, {"tropical_dry_tree": 2, "ceiba": 0.5, "mandacaru": 0.6}, 0.02],
   [300, {"caatinga_thorn": 2, "facheiro": 0.8, "xique_xique": 0.4}, 0.15],
   [2000, {"dry_grass": 2}, 0.2],
   [200, {"limestone_karren": 4, "limestone_pavement": 2, "talus": 1}], ["rock", 0.8, "8a8478"], [0.3, "b0a898"])

# ---------------- the Atlantic forest ----------------
st("atlantic_rainforest", "wet", "Mata Atlântica, the Atlantic rain forest of the Serra do Mar, the Bahia and Pernambuco coasts and the escarpments: tall dense evergreen forest with jequitibá giants standing over it, juçara palms (shown by the açaí) and tree ferns in the understory, embaúba in every landslip and road cut, ipê roxo and manacá in flower, bamboo thickets, bromeliads on everything; granite domes and boulders.",
   [560, {"rainforest_canopy": 7, "jequitiba": 0.008, "cecropia": 0.8, "acai_palm": 0.8, "ipe_roxo": 0.3}],
   [700, {"tree_fern": 2, "acai_palm": 0.8, "bamboo": 0.6, "tropical_dry_tree": 0.6}, 0.2],
   [4000, {"bracken": 1.5, "green_tussock": 1.5}],
   [45, {"log_wet": 4, "granite_mossy": 2, "granite_boulder": 1}], ["jungle", 1.0, "5a4630"])
st("atlantic_montane_forest", "wet", "Upper montane Atlantic forest of the Serra do Mar, the Mantiqueira and the Bahia highlands (above about 900 m): lower cloud forest dripping with moss and bromeliads, tree ferns (xaxim), bamboo, a few Paraná pines in the south and the Mantiqueira, rocky granite tops with grass.",
   [520, {"rainforest_canopy": 6, "parana_pine": 0.6, "cecropia": 0.4, "jequitiba": 0.004}],
   [1100, {"tree_fern": 3, "bamboo": 1.5, "chusquea": 1}, 0.25],
   [6000, {"bracken": 2, "green_tussock": 2}],
   [70, {"log_wet": 4, "granite_mossy": 3, "granite_tor": 0.5}], ["moss", 0.7, "3f5a2c"])
st("atlantic_semideciduous", "some", "Semi-deciduous Atlantic forest of the interior (inland Bahia and Minas, the Paraná and São Paulo plateaus, Misiones and eastern Paraguay): tall forest that drops part of its leaves in winter, peroba and cedro (the rainforest canopy), jequitibá, ipê roxo (lapacho) flowering pink in the leafless crowns, palmito (the açaí's pictures), bamboo thickets of taquaruçu at the edges.",
   [480, {"rainforest_canopy": 5, "tropical_dry_tree": 2, "jequitiba": 0.009, "ipe_roxo": 0.7, "ipe_amarelo": 0.3, "acai_palm": 0.5, "cecropia": 0.5}],
   [600, {"tropical_dry_tree": 1, "bamboo": 1, "tree_fern": 0.3}, 0.2],
   [5000, {"green_tussock": 2, "bracken": 1}],
   [35, {"log_wet": 3, "log_dry": 1, "basalt_rock": 0.6}], ["jungle", 1.0, "6a4a30"])
st("atlantic_pasture", "some", "Old cleared land of the Atlantic forest: hilly cattle pasture (the 'mar de morros'), eroded red slopes, embaúba and a few forest trees left, eucalyptus woodlots and coffee rows on the hills (no pictures of their own: not shown), bracken and grass on the poor ground, granite boulders.",
   [35, {"cecropia": 2, "rainforest_canopy": 1, "tropical_dry_tree": 1.5, "ipe_roxo": 0.3, "dead_tree": 0.2}, 0.03],
   [80, {"tropical_dry_tree": 1, "bamboo": 0.4}, 0.05],
   [38000, {"pasture": 6, "green_tussock": 1.5, "bracken": 1, "corn": 0.3}, 0.8],
   [6, {"granite_boulder": 2, "termite_cone": 0.6, "ant_mound": 0.6}], ["grass", 1.0, "6f9440"])
st("atlantic_mixed_farm", "some", "Farms of the Atlantic coast and the north-eastern hills: pasture, maize, sugar cane for the mills and the stills, cacao under shade trees in southern Bahia, bananas and coffee (cacao, bananas and coffee have no pictures: not shown); coconut and old forest trees left standing.",
   [20, {"rainforest_canopy": 1, "tropical_dry_tree": 1.5, "coconut_palm": 0.6, "cecropia": 0.6}, 0.02],
   [30, {"tropical_dry_tree": 1}, 0.03],
   [40000, {"pasture": 4, "sugar_cane": 2, "corn": 2}, 0.8],
   [2, {"granite_boulder": 1}], ["crop", 0.9, "7a8a44"])
st("granite_dome", "some", "The granite domes and sugarloaves of the Brazilian coast and its hinterland (Rio's Pão de Açúcar, the pontões of Espírito Santo and eastern Minas, the Bahia inselbergs): bare grey rock, streaked black, with bromeliads, small trees and grass on the ledges.",
   [30, {"rainforest_canopy": 1, "tropical_dry_tree": 1}, 0.0],
   [200, {"tropical_dry_tree": 0.6, "tree_fern": 0.3}, 0.1],
   [2500, {"green_tussock": 2, "dry_grass": 1}, 0.2],
   [220, {"granite_sheet": 4, "granite_tor": 2, "granite_boulder": 2.5, "talus": 0.6}], ["rock", 0.9, "5a5450"], [0.3, GREY])
st("atlantic_stream", "wet", "A stream of the Atlantic forest: boulders of granite or basalt in clear water under a tunnel of forest, tree ferns and bamboo at the banks, juçara palms, embaúba.",
   [400, {"rainforest_canopy": 4, "cecropia": 1.2, "acai_palm": 1, "river_willow": 0.3}, 0.4],
   [800, {"tree_fern": 2, "bamboo": 1.5}, 0.3],
   [8000, {"green_tussock": 2, "bracken": 1, "reeds": 0.6}, 0.4],
   [60, {"granite_mossy": 3, "basalt_rock": 1, "log_wet": 2, "log_river": 1}], ["grit", 0.7, "5a5a52"], [0.4, GREY])
st("brejo_forest", "wet", "Brejos de altitude: islands of humid forest on the ridges and plateaus of the Caatinga (Baturité, Ibiapaba, Araripe, the Borborema's edge), where the trade-wind cloud gives them rain; Atlantic-forest trees, tree ferns and palms, coffee and bananas in the clearings.",
   [500, {"rainforest_canopy": 5, "tropical_dry_tree": 2, "cecropia": 0.6, "acai_palm": 0.3}],
   [600, {"tree_fern": 0.8, "tropical_dry_tree": 1, "bamboo": 0.4}, 0.2],
   [5000, {"green_tussock": 2, "bracken": 1}],
   [40, {"log_wet": 3, "granite_mossy": 1.5, "sandstone_rock": 1}], ["jungle", 0.9, "6a4a30"])
st("araucaria_forest", "wet", "Mata de araucária of the southern Brazilian plateau (Paraná, Santa Catarina, Rio Grande do Sul) and the high ground of Misiones: Paraná pines standing over the forest in their candelabra crowns, imbuia, canela and erva-mate beneath (the rainforest canopy), tree ferns (xaxim) and taquara bamboo, the trunks of fallen pines; dark basalt boulders. Little of the old pine forest is left: most of what the map calls forest here is secondary forest with scattered Paraná pines, and Pinus taeda and eucalyptus plantations (no pictures: drawn as this forest), so the pines are about a third of the trees, not half.",
   [500, {"parana_pine": 2.5, "rainforest_canopy": 5, "tropical_dry_tree": 0.6, "ipe_roxo": 0.2}],
   [900, {"tree_fern": 2.5, "bamboo": 2, "chusquea": 0.6}, 0.2],
   [6000, {"bracken": 2, "green_tussock": 2}],
   [50, {"log_conifer": 3, "log_wet": 2, "basalt_rock": 1.5}], ["jungle", 0.9, "5a4630"])
st("campos_de_cima", "some", "The campos of the southern plateau (Campos de Cima da Serra, the Campos Gerais, São Joaquim): rolling grassland with groves of Paraná pine in the hollows (capões), tussocks and pampas grass, cattle, black basalt boulders, frost in winter.",
   [25, {"parana_pine": 4, "rainforest_canopy": 1}, 0.03],
   [80, {"tree_fern": 0.6, "bamboo": 0.6}, 0.05],
   [34000, {"green_tussock": 4, "flechilla": 2, "pampas_grass": 0.6, "pasture": 1.5, "bracken": 0.6}, 0.6],
   [10, {"basalt_rock": 2, "basalt_heap": 0.6, "log_conifer": 0.3}], ["grass", 0.9, "7f9048"])
st("southern_brazil_farm", "some", "Farmland of the southern plateau and the Paraná valley (western Paraná, Santa Catarina, the Rio Grande do Sul highlands, Misiones and eastern Paraguay): soy in summer and wheat in winter (soy shown by the wheat), maize, pasture, tobacco and yerba mate on the small farms (no pictures), eucalyptus and pine woodlots (no pictures), a Paraná pine left standing by the house; dark red basalt soil.",
   [15, {"parana_pine": 2, "rainforest_canopy": 1, "tropical_dry_tree": 1}, 0.02],
   [20, {"bamboo": 0.5, "tropical_dry_tree": 0.5}, 0.03],
   [45000, {"wheat": 6, "corn": 2.5, "pasture": 1.5}, 0.85],
   [1, {"basalt_rock": 1}], ["crop", 1.0, "8a5a3a"])
st("basalt_rimrock", "some", "The edges of the Paraná basalt plateau: dark basalt cliffs, ledges and falls (Iguazú, the canyons of the Aparados da Serra), forest and tree ferns on the ledges.",
   [120, {"rainforest_canopy": 2, "parana_pine": 1, "tropical_dry_tree": 1}, 0.05],
   [300, {"tree_fern": 1, "bamboo": 0.6}, 0.1],
   [3000, {"green_tussock": 2, "bracken": 1}, 0.2],
   [220, {"basalt_rock": 4, "basalt_heap": 2, "talus": 1}], ["rock", 0.9, "2e2a28"], [0.5, BASALT])
st("restinga", "some", "Restinga, the sand-plain scrub of the Brazilian coast: low dense thicket of clusia, myrtles and cashew (dry-forest pictures), bromeliads and cacti on the white sand, a coconut grove at a fishing village in the north, the dune grasses on the beach ridges, carnaúba in the north-east and butiá palms in the south.",
   [90, {"tropical_dry_tree": 4, "coconut_palm": 1.5, "acuri_palm": 0.4}, 0.05],
   [1200, {"tropical_dry_tree": 3, "prickly_pear": 0.3, "xique_xique": 0.2}, 0.3],
   [9000, {"green_tussock": 3, "cordgrass": 1.5, "dry_grass": 1}, 0.3],
   [6, {"driftwood": 1.5, "log_dry": 0.5}], ["sand", 0.9, "d8d0b8"])
st("coastal_dunes", "dry", "Free dunes of the coast (the Lençóis Maranhenses, Jericoacoara, the Rio Grande do Sul and Buenos Aires coasts, Coquimbo and the Peruvian shore): bare white or tan sand, rippled and blowing, with a tuft of dune grass on the stable foot and nothing on the crests; lagoons in the hollows after rain.",
   [0, {}], [6, {"tropical_dry_tree": 1}, 0.0],
   [500, {"cordgrass": 2, "green_tussock": 1}, 0.0],
   [1, {"driftwood": 1}], ["sand", 1.0, "c8b898"])
st("coastal_lagoon_marsh", "wet", "Coastal lagoon marshes of southern Brazil, Uruguay and the Pampas shore: rushes, cattail (totora) and cordgrass on the brackish flats, reed beds, a few willows and palms on the higher ground.",
   [10, {"river_willow": 2, "acuri_palm": 0.5}, 0.0],
   [40, {"tropical_dry_tree": 0.5}, 0.0],
   [32000, {"reeds": 3, "cattail": 3, "cordgrass": 2, "green_tussock": 2}, 0.7],
   [2, {"driftwood": 1}], ["mud", 0.9, "3a2f28"])

# ---------------- the mangroves and the tropical coasts ----------------
st("atlantic_mangrove", "wet", "Mangrove of the Atlantic and Caribbean shores of South America (the Amazon and Orinoco mouths, the Guiana coast, the Brazilian estuaries south to Laguna): red mangrove arching on its prop roots at the water (the tallest along the Amazon coast reach 25 m, above their pictures), black and white mangrove behind (the other mangrove), aninga and açaí where the water freshens, cordgrass on the open mud.",
   [900, {"red_mangrove": 5, "mangrove": 3, "acai_palm": 0.3}, 0.6],
   [200, {"aninga": 1}, 0.05],
   [3000, {"cordgrass": 2, "green_tussock": 0.5}, 0.1],
   [6, {"driftwood": 1, "log_river": 1}], ["mud", 1.0, "3a2f28"])
st("pacific_mangrove", "wet", "Mangrove of the Pacific coast from the Gulf of Panama to Tumbes and Piura: tall red mangrove on stilt roots along the estuaries of the Chocó and Esmeraldas (the world's tallest, well above their pictures), black and white mangrove behind, nato and fern on the landward edge, shrimp ponds cut into it in Ecuador.",
   [900, {"red_mangrove": 6, "mangrove": 2}, 0.6],
   [150, {"aninga": 0.6}, 0.05],
   [2500, {"green_tussock": 1, "cordgrass": 1}, 0.1],
   [6, {"driftwood": 1, "log_river": 1}], ["mud", 1.0, "3a2f28"])
st("tropical_coast", "some", "A tropical shore of South America (the Caribbean coasts of Colombia and Venezuela, the Guianas, northern and north-eastern Brazil, the Pacific shore of Colombia and Ecuador): coconut palms leaning over the sand, sea grape and beach almond behind (the dry-forest tree), creeping beach grasses, driftwood, dark rocks at the headlands.",
   [140, {"coconut_palm": 6, "tropical_dry_tree": 3, "acai_palm": 0.3}, 0.3],
   [400, {"tropical_dry_tree": 2, "prickly_pear": 0.2}, 0.2],
   [8000, {"green_tussock": 3, "cordgrass": 1, "dry_grass": 1}, 0.3],
   [12, {"driftwood": 3, "basalt_rock": 0.6, "granite_boulder": 0.6, "sandstone_rock": 0.4}], ["sand", 0.9, "c8b898"])
st("caribbean_dry_coast", "dry", "The arid Caribbean shore of South America (La Guajira, Paraguaná, the Araya peninsula, Margarita and the ABC islands): wind-bent divi-divi and cují (the algarrobo), cardón columns (shown by the mandacaru, of the same genus as Cereus repandus), prickly pear, coral and limestone rubble, salt pans behind the beach, a few coconuts at the villages. Wild frangipani (plumeria), a grey candelabra of blunt branches with a tuft of leaves and a few pale flowers at the tips, on the stony ground.",
   [25, {"algarrobo": 3, "tropical_dry_tree": 2, "coconut_palm": 1, "plumeria": 1.0}, 0.05],
   [500, {"mandacaru": 2, "prickly_pear": 1.5, "tropical_dry_tree": 1}, 0.3],
   [2500, {"dry_grass": 3, "cordgrass": 0.5}, 0.2],
   [30, {"driftwood": 1.5, "limestone_karren": 1.5, "sandstone_buff_rock": 1}], ["sand", 0.9, "d0c4a8"])
st("caribbean_thornscrub", "dry", "Thorn scrub of the dry Caribbean coast (La Guajira, Falcón, Paraguaná, Lara, the Araya and Margarita coasts, Curaçao and Aruba): cují and divi-divi bent by the trade wind (the algarrobo), cardón and dildo columns (shown by the mandacaru, the same genus as Cereus repandus), prickly pear, thorny shrubs, bare red and grey soil between. Wild frangipani (plumeria), a grey candelabra of blunt branches with a tuft of leaves and a few pale flowers at the tips, on the stony ground.",
   [40, {"algarrobo": 3, "tropical_dry_tree": 2, "mandacaru": 1, "plumeria": 1.0}, 0.15],
   [900, {"mandacaru": 2, "prickly_pear": 1.5, "tropical_dry_tree": 2}, 0.4],
   [3500, {"dry_grass": 3, "green_tussock": 0.5}, 0.2],
   [50, {"log_arid": 2, "sandstone_buff_rock": 1, "limestone_karren": 1, "basalt_rock": 0.4}], ["grit", 0.9, "a08868"], [0.2, "a09078"])
st("caribbean_dry_forest", "some", "Dry forest of northern Colombia and Venezuela and Trinidad: deciduous trees bare in the dry season (the dry-forest tree), samán and kapok in the pastures, araguaney and apamate flowering yellow and pink (the ipês), royal palms, cardón and prickly pear on the stony ground. Wild frangipani (plumeria), a grey candelabra of blunt branches with a tuft of leaves and a few pale flowers at the tips, on the stony ground.",
   [320, {"tropical_dry_tree": 6, "saman": 0.5, "ceiba": 0.15, "ipe_amarelo": 0.5, "ipe_roxo": 0.4, "royal_palm": 0.4, "algarrobo": 0.4, "plumeria": 0.6}],
   [700, {"tropical_dry_tree": 2, "mandacaru": 0.4, "prickly_pear": 0.4}, 0.2],
   [9000, {"dry_grass": 3, "green_tussock": 2}],
   [30, {"log_dry": 3, "limestone_karren": 0.5, "sandstone_rock": 0.5}], ["leaves", 0.7, "9a7a50"])
st("northern_lowland_rainforest", "wet", "Lowland rain forest of the far north (Catatumbo, the middle Magdalena and Urabá, Trinidad, the Darién): tall closed forest with kapoks and the royal palm, embaúba in the gaps, tree ferns and palms beneath.",
   [560, {"rainforest_canopy": 8, "ceiba": 0.01, "royal_palm": 0.4, "cecropia": 0.6, "acai_palm": 0.3}],
   [450, {"tree_fern": 1, "tropical_dry_tree": 1}, 0.2],
   [2500, {"green_tussock": 2, "bracken": 0.6}],
   [30, {"log_wet": 5, "granite_mossy": 0.6}], ["jungle", 1.0, "5a4630"])
st("tropical_pasture_north", "some", "Cattle country of the northern lowlands (the Caribbean plains of Colombia, the Magdalena and Sinú valleys, the Maracaibo basin, Urabá): rank green pasture with samán and kapok left for shade, royal and other palms, living fences of dry-forest trees, a few maize and plantain plots. The monkeypod (Samanea saman) in its open-grown form, a short leaning trunk under a light-green umbrella twice as wide as tall, stands alone in the grass (never inside closed forest).",
   [35, {"saman": 1.5, "ceiba": 0.8, "tropical_dry_tree": 2, "royal_palm": 0.6, "cecropia": 0.4, "monkeypod": 1.0}, 0.03],
   [30, {"tropical_dry_tree": 1}, 0.05],
   [40000, {"pasture": 7, "green_tussock": 2, "corn": 0.5}, 0.8],
   [3, {"termite_cone": 0.6, "ant_mound": 0.6, "log_dry": 0.4}], ["grass", 1.0, "6f9440"])
st("northern_valley_farm", "some", "Farms of the warm valleys and plains of Colombia and Venezuela (Tolima, Huila, Córdoba, Cesar, the Maracaibo plain): irrigated rice, cotton, maize and sorghum, pasture, with samán and kapok along the ditches; oil palm and bananas in places (no pictures: not shown). The monkeypod (Samanea saman) in its open-grown form, a short leaning trunk under a light-green umbrella twice as wide as tall, stands alone in the grass (never inside closed forest).",
   [20, {"saman": 1.5, "ceiba": 0.6, "tropical_dry_tree": 1.5, "royal_palm": 0.4, "monkeypod": 0.8}, 0.02],
   [20, {"tropical_dry_tree": 1}, 0.03],
   [42000, {"rice_paddy": 3, "cotton": 1.2, "corn": 2, "pasture": 2.5, "sugar_cane": 0.4}, 0.85],
   [1, {"log_dry": 0.5}], ["crop", 0.9, "8a8a48"])
st("cauca_cane", "some", "The Valle del Cauca: the flat valley floor between the cordilleras given over wall to wall to sugar cane for the mills of Cali and Palmira, with samán and guadua bamboo along the zanjones.",
   [15, {"saman": 1.5, "bamboo": 1, "tropical_dry_tree": 1, "ceiba": 0.4}, 0.02],
   [15, {"bamboo": 0.5}, 0.03],
   [44000, {"sugar_cane": 8, "pasture": 0.8, "corn": 0.4}, 0.85],
   [1, {"log_dry": 0.3}], ["crop", 1.0, "7a7a44"])
st("tropical_dry_river", "some", "A river of the warm dry valleys of the north (the Magdalena, Cauca, Patía, Sinú and Marañón): a band of taller trees on the bars and banks, samán, kapok, guadua bamboo groves, Salix humboldtiana willows and cecropia, caña brava (shown by reeds) on the sand.",
   [300, {"saman": 1.5, "ceiba": 1, "tropical_dry_tree": 3, "river_willow": 1, "cecropia": 1}, 0.3],
   [500, {"bamboo": 2, "tropical_dry_tree": 1}, 0.2],
   [10000, {"reeds": 3, "green_tussock": 2}, 0.4],
   [25, {"log_river": 3, "driftwood": 0.5, "granite_boulder": 0.6}], ["grit", 0.6, "6a6050"], [0.3, GREY])
st("ecuador_coast_farm", "some", "Farmland of the Guayas basin and the Ecuadorian coast: rice paddies across the flooded plain round Guayaquil and Daule, sugar cane at the mills of La Troncal and Milagro, maize on the hills, pasture; bananas, cacao and oil palm everywhere else (no pictures: not shown), with kapok and dry-forest trees on the dykes.",
   [20, {"ceiba": 1, "tropical_dry_tree": 2, "saman": 0.6, "coconut_palm": 0.4}, 0.02],
   [20, {"tropical_dry_tree": 1, "bamboo": 0.4}, 0.03],
   [44000, {"rice_paddy": 4, "sugar_cane": 2, "corn": 2, "pasture": 1.5}, 0.85],
   [1, {"log_dry": 0.3}], ["crop", 1.0, "7a8a44"])
st("guayas_wetland", "wet", "The flooded grasslands of the lower Guayas and the Daule: seasonally drowned grass and sedge plains, most now banked into rice paddies, with kapok and saman on the dykes and water hyacinth in the channels.",
   [15, {"ceiba": 1, "tropical_dry_tree": 1, "saman": 0.5}, 0.02],
   [20, {"tropical_dry_tree": 1}, 0.02],
   [38000, {"rice_paddy": 3, "green_tussock": 3, "reeds": 1.5, "cattail": 1}, 0.7],
   [1, {"log_river": 0.5}], ["mud", 0.9, "3a2f28"])
st("ecuador_dry_forest", "dry", "Dry forest of Manabí, Guayas and Loja and the Tumbes hills: the green-trunked ceibo (Ceiba trichistandra, the kapok's pictures) swollen and leafless for half the year, guayacán in yellow flower (the ipê amarelo), algarrobo and palo santo (Bursera, the dry-forest tree), column cacti (shown by the mandacaru) and prickly pear on the stony slopes.",
   [240, {"tropical_dry_tree": 4, "ceiba": 1.5, "ipe_amarelo": 0.8, "algarrobo": 1}, 0.1],
   [600, {"tropical_dry_tree": 2, "mandacaru": 0.6, "prickly_pear": 0.4}, 0.2],
   [8000, {"dry_grass": 3, "green_tussock": 1}],
   [30, {"log_arid": 2, "sandstone_rock": 0.6}], ["grit", 0.7, "9a8060"])
st("tumbes_algarrobal", "dry", "The algarrobal of Tumbes, Piura and Lambayeque: open woods of huarango algarrobo (Neltuma pallida) on sand and silt, a ceibo and a hualtaco here and there, sapote and vichayo shrubs, column cacti (shown by the mandacaru) and bare sand between; goats.",
   [60, {"algarrobo": 6, "ceiba": 0.6, "tropical_dry_tree": 1}, 0.1],
   [500, {"tropical_dry_tree": 1.5, "mandacaru": 0.6, "prickly_pear": 0.4, "saltbush": 0.5}, 0.25],
   [2500, {"dry_grass": 3}, 0.2],
   [15, {"log_arid": 3, "sandstone_buff_rock": 0.5}], ["sand", 0.8, "c0a880"])

# ---------------- the northern Andes ----------------
st("andean_foothill_forest", "wet", "Rain forest of the Andean foothills (about 300-1000 m) from Venezuela to Bolivia and of the Chocó: tall wet forest with kapoks, embaúba crowding the landslips and the road, palms and tree ferns, guadua bamboo along the streams, everything hung with epiphytes.",
   [560, {"rainforest_canopy": 8, "ceiba": 0.01, "cecropia": 1, "acai_palm": 0.4}],
   [600, {"tree_fern": 1.5, "tropical_dry_tree": 0.8, "bamboo": 0.6}, 0.2],
   [3000, {"green_tussock": 2, "bracken": 1}],
   [40, {"log_wet": 5, "granite_mossy": 1, "sandstone_rock": 0.6}], ["jungle", 1.0, "5a4630"])
st("choco_rainforest", "wet", "The Chocó of Colombia and north-western Ecuador, one of the wettest places on earth: tall dense rain forest, naidí palms (Euterpe oleracea, the açaí) in the swamps, kapoks, embaúba, tree ferns and palms beneath, everything dripping.",
   [600, {"rainforest_canopy": 8, "acai_palm": 1, "cecropia": 0.8, "ceiba": 0.01}],
   [600, {"tree_fern": 2, "tropical_dry_tree": 0.6, "acai_palm": 0.4}, 0.2],
   [3000, {"green_tussock": 2, "bracken": 0.6}],
   [35, {"log_wet": 5, "basalt_rock": 0.6}], ["jungle", 1.0, "4a3a28"])
st("andean_montane_forest", "wet", "Lower montane forest of the tropical Andes (about 1000-2000 m, the selva subandina and the yungas): tall evergreen forest on steep slopes, laurels, cedro and nogal (the rainforest canopy), embaúba on every landslip, tree ferns, guadua and chusquea bamboo, bromeliads and moss, the cloud starting to come down to it.",
   [540, {"rainforest_canopy": 8, "cecropia": 1, "tropical_dry_tree": 0.4}],
   [900, {"tree_fern": 3, "bamboo": 1, "chusquea": 1, "fuchsia": 0.3}, 0.25],
   [5000, {"bracken": 2, "green_tussock": 2}],
   [60, {"log_wet": 5, "granite_mossy": 2, "talus": 0.5}], ["jungle", 1.0, "4a3a28"])
st("coffee_country", "some", "The cleared middle slopes of the tropical Andes (about 1000-2000 m): the coffee belt of Colombia and Venezuela under its shade trees, the coca and citrus terraces of the Yungas, sugar cane for panela, maize and pasture on slopes too steep to stand on, guadua bamboo groves in the ravines, embaúba and forest trees left standing (coffee has no picture: not shown).",
   [40, {"tropical_dry_tree": 2, "cecropia": 1.5, "bamboo": 1.5, "rainforest_canopy": 1}, 0.04],
   [80, {"tree_fern": 0.5, "fuchsia": 0.3, "tropical_dry_tree": 0.5}, 0.05],
   [36000, {"pasture": 5, "sugar_cane": 1.5, "corn": 1.5, "bracken": 0.6, "green_tussock": 1}, 0.8],
   [3, {"granite_boulder": 1, "log_wet": 0.5}], ["grass", 1.0, "6f9440"])
st("andean_cloud_forest", "wet", "Cloud forest of the tropical Andes (about 2000-3200 m): a low, gnarled, moss-hung forest of encenillo, Andean oak in Colombia, podocarps and Clusia (the rainforest canopy), wax palms towering over it in Colombia, Ecuador and northern Peru, tree ferns, walls of chusquea bamboo, fuchsias and giant-leaved Gunnera (the nalca's pictures) at the edges, bromeliads and moss on every branch; in the cloud most days.",
   [520, {"wax_palm": 0.03, "rainforest_canopy": 7, "polylepis": 0.3, "cecropia": 0.3}],
   [1400, {"tree_fern": 3, "chusquea": 3, "fuchsia": 0.8, "nalca": 0.3}, 0.3],
   [7000, {"bracken": 2, "green_tussock": 2, "paramo_grass": 0.4}],
   [70, {"log_wet": 5, "granite_mossy": 3, "talus": 0.6}], ["moss", 0.8, "3f5a2c"])
st("andean_highland_pasture", "some", "Cleared high ground of the tropical Andes (about 2000-3300 m): kikuyu pasture and dairy cows, potato and oat fields (no picture for potato: not shown), lines of Andean blackberry (mora) and fuchsia hedges, a patch of cloud forest in every ravine, and in the Quindío and Tolima the wax palms of the old forest left standing alone in the pasture.",
   [25, {"wax_palm": 0.3, "rainforest_canopy": 1.5, "polylepis": 0.6, "cecropia": 0.4}, 0.03],
   [120, {"blackberry": 1.5, "fuchsia": 0.6, "chusquea": 0.6, "tree_fern": 0.3}, 0.05],
   [38000, {"pasture": 5, "hay_meadow": 1.5, "green_tussock": 1.5, "bracken": 1, "lupine": 0.3}, 0.7],
   [5, {"granite_boulder": 1.5, "basalt_rock": 0.6, "apacheta": 0.05}], ["grass", 1.0, "6f9440"])
st("andean_farm_north", "some", "Farm plots of the Andes of Colombia, Venezuela and Ecuador: maize and beans, potatoes and onions on the cold slopes, wheat and barley in the old haciendas, sugar cane for panela in the warm valleys, dairy pasture; blackberry hedges and a few planted trees (eucalyptus, no picture: not shown).",
   [15, {"tropical_dry_tree": 1, "rainforest_canopy": 0.6, "cecropia": 0.6}, 0.02],
   [40, {"blackberry": 1, "fuchsia": 0.3}, 0.03],
   [40000, {"corn": 3, "pasture": 3, "hay_meadow": 1, "wheat": 1, "sugar_cane": 0.8}, 0.8],
   [2, {"granite_boulder": 1}], ["crop", 0.9, "7a7a48"])
st("ceja_de_montana", "wet", "The top of the forest in the tropical Andes, the ceja de montaña and the jalca's edge (about 3000-3600 m): crooked, wind-pruned elfin trees and Polylepis with their peeling red bark, chusquea bamboo, tussock grass in the gaps, the páramo or puna opening above.",
   [260, {"polylepis": 4, "rainforest_canopy": 3}, 0.1],
   [1600, {"chusquea": 3, "fuchsia": 0.6, "chuquiraga": 0.4, "tree_fern": 0.3}, 0.3],
   [14000, {"paramo_grass": 3, "green_tussock": 2, "bracken": 1, "ichu": 0.6}, 0.4],
   [60, {"granite_mossy": 2, "talus": 1.5, "log_wet": 1}], ["moss", 0.7, "4a5c30"])
st("paramo", "wet", "Páramo of the northern Andes (about 3200-4200 m): wet, cold tussock grassland in the fog, frailejones (Espeletia) standing in their thousands in Colombia, Venezuela and the far north of Ecuador, chuquiraga with its orange heads, lupins, cushion bogs, stunted Polylepis in the gullies, glacial lakes and black peat; rock and moraine above. South of the frailejón's range the páramo of central Ecuador and the jalca of northern Peru are tussock and chuquiraga alone.",
   [12, {"polylepis": 3}, 0.0],
   [900, {"frailejon": 5, "chuquiraga": 2, "chusquea": 0.6, "lupine": 0.4}, 0.25],
   [28000, {"paramo_grass": 7, "green_tussock": 2, "lupine": 0.4, "ichu": 0.4}, 0.6],
   [60, {"basalt_rock": 2, "granite_boulder": 1.5, "glacial_erratic": 1, "talus": 1, "apacheta": 0.06}], ["grass", 0.8, "7a8048"])
st("superparamo", "some", "The superpáramo of the northern volcanoes and sierras (about 4200-4800 m): sand, ash and scree with scattered tussocks, cushion plants and a few dwarfed frailejones and chuquiraga, moraine ridges, snow in the hollows.",
   [0, {}], [200, {"frailejon": 1, "chuquiraga": 1.5}, 0.1],
   [6000, {"paramo_grass": 3, "green_tussock": 1.5}, 0.3],
   [200, {"talus": 4, "basalt_rock": 2, "moraine_rubble": 2, "lava_aa": 1, "glacial_erratic": 0.8, "snow_patch": 1}], ["grit", 0.8, "3a3434"], [0.6, "4a4440"])
st("andean_nival", "dry", "The bare top of the Andes below the glaciers: frost-shattered scree and volcanic sand, moraine ridges, snow fields lying the year round, a few cushions and lichens and nothing else.",
   [0, {}], [0, {}],
   [800, {"green_tussock": 1}, 0.0],
   [220, {"talus": 5, "moraine_rubble": 3, "snow_patch": 3, "glacial_erratic": 1, "lava_aa": 0.6}], ["rock", 0.9, "3a3632"], [0.8, GREY])
st("andean_glacier", "some", "A glacier or ice field of the Andes and the Patagonian ice caps: wind-packed snow over blue ice, crevassed at its edges, moraine rubble along its sides; nothing grows.",
   E, E, E, [40, {"snow_patch": 4, "moraine_rubble": 1.5, "talus": 0.6}], ["snow", 1.0, "c8d6e6"], [0.06, "55524e"])
st("andean_stream", "wet", "A mountain stream of the tropical Andes: boulders in white water under alder and cloud-forest trees, tree ferns, giant-leaved Gunnera (the nalca), fuchsias, chusquea and moss.",
   [350, {"rainforest_canopy": 3, "cecropia": 1, "polylepis": 0.4, "river_willow": 0.4}, 0.3],
   [1000, {"tree_fern": 2, "chusquea": 2, "nalca": 1, "fuchsia": 0.8}, 0.3],
   [8000, {"green_tussock": 2, "bracken": 1, "reeds": 0.4}, 0.4],
   [90, {"granite_mossy": 4, "granite_boulder": 2, "talus": 1, "log_wet": 1.5}], ["grit", 0.7, "5a5a52"], [0.6, GREY])
st("andean_bog", "wet", "A cushion bog and wet meadow of the high Andes (the páramo's bogs, the bofedales of the puna, the vegas of the dry Andes): a level, spongy, bright green mat of cushion plants and rushes cut by pools and streams, grazed by llamas and alpacas, tussocks round the edge, totora reed (shown by reeds) at the lakes.",
   [0, {}], [40, {"chuquiraga": 1}, 0.0],
   [30000, {"green_tussock": 5, "paramo_grass": 1.5, "reeds": 1, "ichu": 0.6}, 0.7],
   [8, {"basalt_rock": 1, "granite_boulder": 1}], ["moss", 0.9, "4a6a34"])
st("andean_valley_scrub", "dry", "The dry inter-Andean valleys and the prepuna (about 1500-3300 m in Peru, Bolivia and north-west Argentina): molle pepper trees and thorny acacias (the dry-forest tree and the espinillo), prickly pear (tuna) and column cacti on the stony slopes (the Andean cardón, Leucostele, in Bolivia and Argentina; elsewhere Browningia, Neoraimondia and their kin, shown by the mandacaru), agaves, bare eroded slopes between, eucalyptus round the villages (no picture).",
   [40, {"tropical_dry_tree": 3, "espinillo": 1.5, "algarrobo": 0.6}, 0.03],
   [500, {"leucostele_cardon": 2, "mandacaru": 1, "prickly_pear": 2, "espinillo": 1, "tola": 1, "chuquiraga": 0.4}, 0.2],
   [6000, {"dry_grass": 3, "ichu": 2, "green_tussock": 0.5}, 0.3],
   [90, {"talus": 3, "sandstone_red_rock": 1, "granite_boulder": 1, "log_arid": 0.6, "apacheta": 0.05, "animita": 0.04}], ["grit", 0.9, "8a6a50"], [0.4, "8a7262"])
st("yungas_piedmont_forest", "some", "The selva pedemontana, the foot of the southern Yungas in Jujuy, Salta, Tucumán and Tarija (about 400-700 m): tall semi-deciduous forest of palo blanco and palo amarillo (the dry-forest tree), cedro and nogal (the rainforest canopy), cebil and tipa, lapacho flowering pink (the ipê roxo), palo borracho (the kapok); grey and leafless in the dry winter, much of it cleared for cane, soy and citrus.",
   [440, {"tropical_dry_tree": 4, "rainforest_canopy": 3, "ipe_roxo": 0.6, "ipe_amarelo": 0.2, "ceiba": 0.2, "quebracho_colorado": 0.4}],
   [600, {"tropical_dry_tree": 1.5, "espinillo": 0.6, "bamboo": 0.3}, 0.2],
   [6000, {"green_tussock": 2, "dry_grass": 1.5}],
   [35, {"log_dry": 3, "log_wet": 1}], ["leaves", 0.9, "6a4a30"])
st("andean_dry_forest", "dry", "Dry forest of the Bolivian and Argentine inter-Andean valleys (Cochabamba, Chuquisaca, Tarija): soto and other quebrachos (the quebracho colorado), molle, algarrobo and acacias, bottle trees, Cleistocactus and Neoraimondia columns (shown by the cardón and the mandacaru), prickly pear, bromeliads, red soil.",
   [220, {"quebracho_colorado": 2, "tropical_dry_tree": 3, "algarrobo": 1, "espinillo": 1, "ceiba": 0.3}, 0.05],
   [600, {"leucostele_cardon": 0.6, "mandacaru": 0.8, "prickly_pear": 1, "espinillo": 1.5, "caatinga_thorn": 0.6}, 0.2],
   [6000, {"dry_grass": 3, "green_tussock": 1}, 0.3],
   [70, {"log_arid": 2, "sandstone_red_rock": 1.5, "talus": 1, "animita": 0.03}], ["grit", 0.8, "8a5a40"], [0.3, "8a6a52"])
st("maranon_thornscrub", "dry", "The deep dry valley of the Marañón and its kin (Huancabamba, the Mantaro): thorn scrub and column cacti on hot bare slopes (shown by the mandacaru), the bottle-trunked Ceiba insignis (the kapok), algarrobo and dry-forest trees on the terraces, prickly pear.",
   [50, {"tropical_dry_tree": 2, "ceiba": 1, "algarrobo": 1}, 0.02],
   [600, {"mandacaru": 2.5, "prickly_pear": 1.5, "tropical_dry_tree": 2}, 0.25],
   [4000, {"dry_grass": 3}, 0.2],
   [80, {"talus": 3, "sandstone_red_rock": 1, "log_arid": 1}], ["grit", 0.9, "8a6a50"], [0.4, "8a7262"])
st("andean_valley_farm", "some", "Farms of the inter-Andean valleys (the Mantaro, Cuzco's Sacred Valley, Cochabamba, Tarija, Humahuaca): terraces of maize, wheat and barley, alfalfa, potatoes higher up (no picture: not shown), prickly pear hedges for the tuna, willows along the ditches, eucalyptus round the villages (no picture).",
   [15, {"river_willow": 2, "tropical_dry_tree": 1.5, "algarrobo": 0.4}, 0.02],
   [60, {"prickly_pear": 2, "espinillo": 0.5}, 0.05],
   [38000, {"corn": 3, "wheat": 2.5, "hay_meadow": 2, "pasture": 1}, 0.8],
   [4, {"granite_boulder": 1, "talus": 0.5, "apacheta": 0.05, "animita": 0.04}], ["crop", 0.9, "8a7050"])
st("andean_quebrada", "dry", "A river or quebrada of the dry Andes and their foothills: a wide gravel bed, Salix humboldtiana willows and planted poplars along the water, molle, algarrobo and chañar on the terraces, cortadera (pampas grass) and cola de zorro in the wet ground, cobbles and boulders.",
   [120, {"river_willow": 3, "tropical_dry_tree": 1, "algarrobo": 1, "chanar": 0.8}, 0.15],
   [400, {"espinillo": 1, "tola": 0.6, "prickly_pear": 0.3}, 0.15],
   [10000, {"pampas_grass": 1.5, "reeds": 2, "green_tussock": 2, "dry_grass": 1}, 0.4],
   [60, {"talus": 2, "granite_boulder": 2, "log_river": 1}], ["grit", 0.9, "7a6a58"], [0.6, "8a8070"])
st("polylepis_wood", "some", "A quenua wood (Polylepis) of the puna and the high valleys: twisted small trees with peeling red-brown bark, 3-8 m, clinging to boulder slopes and ravines above the tree line of other trees, tussocks and mosses beneath.",
   [500, {"polylepis": 8}],
   [500, {"tola": 1, "chuquiraga": 0.6, "chusquea": 0.3}, 0.1],
   [16000, {"ichu": 3, "paramo_grass": 1.5, "green_tussock": 1}, 0.4],
   [120, {"talus": 3, "granite_mossy": 2, "basalt_rock": 1, "log_dry": 0.5}], ["grit", 0.7, "6a5a48"], [0.3, PUNA])
st("wet_puna", "some", "The wet puna of Peru and Bolivia (Junín, Cuzco, Puno, the Titicaca basin; about 3600-4600 m): rolling golden ichu and fescue grassland grazed by llamas, alpacas and sheep, tola and chuquiraga shrubs, Puya raimondii (only in its few dozen colonies on rocky slopes, so one is a rare sight: about one plant to several hectares of full shrub cover), Polylepis in the ravines, stone corrals and an apacheta on the pass.",
   [6, {"polylepis": 3}, 0.0],
   [200, {"puya_raimondii": 0.004, "tola": 3, "chuquiraga": 1.5, "lupine": 0.3}, 0.1],
   [30000, {"ichu": 6, "paramo_grass": 2, "green_tussock": 1.5, "lupine": 0.2}, 0.6],
   [40, {"granite_boulder": 2, "basalt_rock": 1.5, "talus": 1.5, "glacial_erratic": 0.6, "apacheta": 0.1}], ["grass", 0.8, "b09a5a"], [0.2, PUNA])
st("puna_grassland", "dry", "Puna of the central Andes between the wet and the dry (southern Peru, western Bolivia, Jujuy and Salta, about 3300-4500 m): bunches of ichu and coarse fescue on stony ground, tola shrubs in sheets, chuquiraga, yareta cushions on the rocky slopes, quenua in the ravines, llamas and vicuñas, an apacheta and an animita where the track tops a pass.",
   [4, {"polylepis": 3}, 0.0],
   [500, {"tola": 4, "chuquiraga": 1, "yareta": 0.6, "lupine": 0.2}, 0.15],
   [20000, {"ichu": 7, "dry_grass": 1.5, "green_tussock": 0.6}, 0.4],
   [70, {"basalt_rock": 2, "talus": 2, "granite_boulder": 1, "apacheta": 0.1, "animita": 0.03}], ["grit", 0.8, "8a7a60"], [0.45, PUNA])
st("dry_puna", "dry", "The dry puna of the Altiplano's south-west, the Atacama's high plateau and the Argentine Puna (about 3500-4500 m): open tola heath over pale volcanic gravel, sparse ichu, yareta cushions like green boulders on the rocky slopes, queñoa de altura (Polylepis tarapacana) on the volcano flanks, salt flats and coloured lagoons, vicuñas; apachetas on the passes.",
   [3, {"polylepis": 3}, 0.0],
   [600, {"tola": 6, "yareta": 1.2, "chuquiraga": 0.4}, 0.2],
   [8000, {"ichu": 5, "dry_grass": 2}, 0.3],
   [90, {"basalt_rock": 2.5, "lava_aa": 1, "talus": 2, "varnished_boulders": 0.6, "apacheta": 0.1}], ["grit", 0.9, "9a8a70"], [0.6, PUNA])
st("high_puna", "dry", "The high puna and the Andean desert above it (about 4500-5100 m): a few cushions of yareta, scattered tussocks of ichu and fescue, a last tola, otherwise gravel, scree and volcanic rubble; snow patches in the hollows, an apacheta on the pass.",
   [0, {}], [120, {"yareta": 2, "tola": 1}, 0.1],
   [3500, {"ichu": 4, "dry_grass": 1}, 0.2],
   [160, {"talus": 4, "basalt_rock": 2, "lava_aa": 1, "moraine_rubble": 1.5, "snow_patch": 0.6, "apacheta": 0.06}], ["grit", 0.9, "6a5e52"], [0.7, "7a6e62"])
st("prepuna_cardonal", "dry", "The prepuna of the Andean slopes (about 1700-3900 m in north Chile, south-west Bolivia and north-west Argentina): cardones (Leucostele atacamensis and its kin) standing like candelabra on rocky slopes, rica-rica, tola and lampaya shrubs, chañar and algarrobo in the washes, sparse grass, bare stony ground between.",
   [6, {"chanar": 2, "algarrobo": 1}, 0.0],
   [350, {"leucostele_cardon": 3, "tola": 3, "chuquiraga": 0.6, "prickly_pear": 0.6}, 0.04],
   [2500, {"dry_grass": 2, "ichu": 2}, 0.2],
   [120, {"talus": 3, "varnished_boulders": 1.5, "basalt_rock": 1, "sandstone_red_rock": 0.6, "apacheta": 0.05, "animita": 0.04}], ["grit", 0.9, "8a6a50"], [0.6, "8a7262"])
st("salar", "dry", "A salar of the Andes (Uyuni, Coipasa, the Salar de Atacama, Arizaro, the Salinas Grandes): a blinding level crust of salt in polygons, bare to the horizon, with a few tufts of grass and tola only round the muddy edge.",
   [0, {}], [10, {"tola": 1}, 0.0],
   [80, {"dry_grass": 1}, 0.0],
   E, ["salt", 1.0, "f4f0e8"])
st("salitral", "dry", "A salt pan and saline flat of the lowlands (the salitrales and salinas of the Monte, the Pampas and Patagonia, the Chaco's salinas, the Atacama coast): a white crust with samphire and saltbush (zampa) round its edges.",
   [0, {}], [300, {"saltbush": 3, "creosote": 0.3}, 0.05],
   [3000, {"samphire": 4, "dry_grass": 1}, 0.1],
   [1, {"log_arid": 1}], ["salt", 0.9, "e8e0d0"])
st("puna_sand", "dry", "Sandy plains and dunes of the puna and the Atacama's high basins: grey and pink volcanic sand with a few tola and ichu tussocks, pumice blocks.",
   [0, {}], [150, {"tola": 3}, 0.05],
   [1500, {"ichu": 3, "dry_grass": 1}, 0.1],
   [10, {"basalt_rock": 1, "quartz_blow": 0.6}], ["sand", 1.0, "8a7a68"])
st("atacama_desert", "dry", "The Atacama, the driest desert on earth: pale gravel plains, salt-crusted pampas, brown and black hills of bare rock, dark desert pavement and nothing alive for a hundred kilometres; tamarugo woods only in the Pampa del Tamarugal, algarrobo and chañar only where a river or a well reaches the surface.",
   [20, {"tamarugo": 5, "algarrobo": 1, "chanar": 0.6}, 0.0],
   [10, {"chanar": 1}, 0.0],
   E,
   [25, {"varnished_boulders": 3, "talus": 1, "sandstone_buff_rock": 0.6, "basalt_rock": 0.6}], ["grit", 0.8, "a08a70"], [0.35, "8e7a64"])
st("desert_rock", "dry", "Bare rocky hills and slopes of the Atacama and the Peruvian coastal desert: dark, sun-varnished rock and scree, salt-crusted gullies, no plant at all.",
   E, E, E, [140, {"varnished_boulders": 4, "talus": 3, "basalt_rock": 1, "sandstone_red_rock": 0.6}], ["rock", 0.8, "4a3a30"], [0.6, "6a5a4c"])
st("desert_dunes", "dry", "The free dunes of the coastal deserts and the Monte (Huacachina and the Sechura, the Copiapó Mar de Dunas, the Médanos Grandes, the Coro isthmus): sand and nothing on it.",
   E, E, [100, {"dry_grass": 1}, 0.0], E, ["sand", 1.0, "c8b090"])
st("atacama_oasis", "dry", "A river or oasis of the Atacama (the Loa, San Pedro, Pica, the Copiapó and Huasco valleys): chañar, algarrobo and pepper trees, cola de zorro grass (Cortaderia atacamensis, shown by the pampas grass) and reeds in the wet ground, willows along the channels, alfalfa patches; bare desert on either side.",
   [120, {"algarrobo": 3, "chanar": 2, "river_willow": 1.5, "tropical_dry_tree": 0.6}, 0.05],
   [300, {"tola": 1, "saltbush": 0.6}, 0.05],
   [6000, {"pampas_grass": 1.5, "reeds": 2, "green_tussock": 1, "hay_meadow": 0.5}, 0.2],
   [20, {"talus": 1.5, "varnished_boulders": 1}], ["grit", 0.8, "a08a70"], [0.3, "8e7a64"])
st("atacama_fog_coast", "dry", "The fog coast of northern Chile (Pan de Azúcar, Paposo, Taltal, the Coquimbo headlands): the camanchaca fog feeds a thin cover on the coastal escarpment, grey Copiapoa cacti in mounds, copao columns (Eulychnia, shown by the mandacaru) and lichen-hung shrubs, bare rock and sand below; north of the copiapoa's range the coast is bare.",
   [0, {}], [180, {"copiapoa": 4, "saltbush": 1, "mandacaru": 0.5}, 0.03],
   [600, {"dry_grass": 1}, 0.1],
   [80, {"varnished_boulders": 2, "granite_boulder": 2, "talus": 2, "driftwood": 0.4, "animita": 0.04}], ["grit", 0.8, "8e7a64"], [0.4, "8e7a64"])
st("peru_coastal_desert", "dry", "The coastal desert of Peru and the Sechura: sand plains, barchan dunes and brown hills with almost nothing growing, huarango algarrobo in the dry washes of Ica, Nazca and the north, lomas meadows on the fog-wetted hills in winter, tillandsia on the sand.",
   [10, {"algarrobo": 5}, 0.0],
   [40, {"saltbush": 2, "mandacaru": 0.4}, 0.0],
   [400, {"dry_grass": 2, "green_tussock": 0.5}, 0.05],
   [20, {"varnished_boulders": 2, "talus": 1, "sandstone_buff_rock": 1, "animita": 0.02}], ["sand", 0.8, "b8a080"], [0.25, "9a8a70"])
st("peru_western_slope", "dry", "The western slope of the Peruvian Andes (about 1500-3000 m): candelabra cacti (Browningia, Neoraimondia, Armatocereus, shown by the mandacaru) and prickly pear on bare stony mountainsides, a few molle and tara trees (the dry-forest tree) and shrubs in the ravines, terraced fields round the villages, grass after the rains.",
   [15, {"tropical_dry_tree": 3}, 0.0],
   [400, {"mandacaru": 3, "prickly_pear": 2, "tola": 1}, 0.2],
   [4000, {"dry_grass": 3, "ichu": 1}, 0.2],
   [120, {"talus": 3, "granite_boulder": 1.5, "varnished_boulders": 1, "apacheta": 0.03}], ["grit", 0.9, "8a6a50"], [0.5, "8a7262"])
st("pacific_desert_coast", "dry", "The desert shore of Peru and northern Chile: cliffs and pocket beaches, grey sand, guano-whitened rocks, sea lions, driftwood and kelp on the tide line; nothing grows.",
   E, [20, {"saltbush": 1}, 0.0], [60, {"dry_grass": 1}, 0.0],
   [40, {"granite_boulder": 2, "basalt_rock": 1.5, "talus": 1, "driftwood": 1}], ["sand", 0.8, "a89880"], [0.3, "8a8070"])
st("coast_oasis_farm", "dry", "The irrigated valleys of the Peruvian and northern Chilean coast (Chicama, Lambayeque, Piura, Ica, Azapa): sugar cane on the big estates of the north, rice in Piura and Lambayeque, cotton, maize and alfalfa, asparagus and vines in Ica (no pictures: not shown), huarango and willows along the ditches; bare desert hard against the last field.",
   [15, {"algarrobo": 2, "river_willow": 1.5, "tropical_dry_tree": 0.6}, 0.02],
   [20, {"saltbush": 0.5}, 0.03],
   [42000, {"sugar_cane": 3, "rice_paddy": 1.5, "cotton": 1.5, "corn": 1.5, "hay_meadow": 1}, 0.85],
   [1, {"animita": 0.05, "varnished_boulders": 0.3}], ["crop", 0.9, "8a8048"])
st("altiplano_farm", "some", "Farms of the Altiplano and the high valleys (round Titicaca, Junín, Oruro, Potosí): small strips of barley, quinoa and oats, potato fields (no pictures for quinoa and potato: shown by the wheat), fallow under ichu, stone walls and corrals, eucalyptus round the villages (no picture).",
   [3, {"polylepis": 1}, 0.0],
   [40, {"tola": 1}, 0.03],
   [36000, {"wheat": 4, "hay_meadow": 1.5, "pasture": 1.5, "ichu": 1.5}, 0.8],
   [8, {"granite_boulder": 2, "basalt_rock": 1, "apacheta": 0.08}], ["crop", 0.8, "8a7a58"])

# ---------------- the Gran Chaco, the Monte and north-west Argentina ----------------
st("chaco_thorn_forest", "dry", "Dry Chaco forest: quebracho blanco and quebracho colorado over a thorny low forest of algarrobo, mistol and brea (the dry-forest tree), chañar, palo santo in the north (Paraguay's Boquerón and Bolivia's Chaco), swollen palo borracho (the kapok), the Chaco cardón (Stetsonia) and Cereus columns, quimil (prickly pear) and a solid floor of chaguar bromeliads (no picture: shown by dry grass); hot, flat, and walled by thorn.",
   [380, {"quebracho_blanco": 3, "quebracho_colorado": 2.5, "algarrobo": 2, "palo_santo": 1, "tropical_dry_tree": 2, "chanar": 0.6, "ceiba": 0.4}],
   [1200, {"caatinga_thorn": 0.6, "espinillo": 2, "stetsonia": 0.3, "mandacaru": 0.2, "prickly_pear": 1, "tropical_dry_tree": 1.5}, 0.3],
   [6000, {"dry_grass": 4, "green_tussock": 0.6}],
   [45, {"log_arid": 3, "log_dry": 1, "ant_mound": 1, "termite_cone": 0.3}], ["leaves", 0.7, "9a8060"])
st("chaco_open", "dry", "Opened Chaco: the forest thinned by fire, cattle and the axe to a park of scattered quebracho and algarrobo, Stetsonia cardones and chañar over grass or bare dust, buffel and gatton grass sown in the Paraguayan and Argentine ranches.",
   [40, {"quebracho_blanco": 2, "algarrobo": 2, "quebracho_colorado": 1, "chanar": 1, "dead_tree": 0.3}, 0.03],
   [300, {"stetsonia": 1, "espinillo": 2, "prickly_pear": 1, "tropical_dry_tree": 1}, 0.1],
   [24000, {"dry_grass": 4, "pasture": 2, "green_tussock": 1}, 0.5],
   [10, {"log_arid": 2, "ant_mound": 1, "animita": 0.03}], ["grit", 0.7, "a08a68"])
st("chaco_farm", "dry", "Farmland of the Chaco (Santiago del Estero, the Chaco and Formosa provinces, the Paraguayan and Bolivian Chaco): soy and maize on the newly cleared ground (soy shown by the wheat), cotton round Sáenz Peña and the Paraguayan colonies, sown pasture; windbreaks of quebracho left along the fence lines; the red Gauchito Gil shrines at the roadside.",
   [8, {"quebracho_blanco": 1.5, "algarrobo": 1.5, "quebracho_colorado": 0.6}, 0.02],
   [15, {"espinillo": 1}, 0.03],
   [44000, {"wheat": 4, "corn": 2, "cotton": 2, "pasture": 2}, 0.85],
   [1, {"animita": 0.06, "log_arid": 0.3}], ["crop", 1.0, "9a8060"])
st("chaco_serrano", "dry", "The Chaco serrano of the Córdoba, San Luis and Tucumán sierras (about 700-1500 m): horco-quebracho and molle (the quebracho colorado and the dry-forest tree), coco and espinillo, caranday palms (Trithrinax, shown by the carandá) on the warm slopes, Leucostele cardones on the rocks, grass and granite.",
   [180, {"quebracho_colorado": 2, "tropical_dry_tree": 3, "espinillo": 2, "caranda_palm": 0.5}, 0.05],
   [600, {"espinillo": 2, "leucostele_cardon": 0.4, "prickly_pear": 0.6, "tropical_dry_tree": 1}, 0.2],
   [16000, {"flechilla": 3, "dry_grass": 2, "green_tussock": 1}, 0.4],
   [80, {"granite_boulder": 3, "granite_tor": 1, "granite_sheet": 0.6, "log_arid": 1, "animita": 0.03}], ["grit", 0.8, "8a7a68"], [0.3, GREY])
st("sierra_grassland", "some", "The high grasslands of the Córdoba and San Luis sierras and the Aconquija (Pampa de Achala, above about 1500 m): tussock grass on granite, tabaquillo woods (Polylepis australis) in the ravines, cold, windy and bare of anything else.",
   [12, {"polylepis": 4}, 0.0],
   [200, {"chuquiraga": 0.6, "tola": 0.6}, 0.05],
   [24000, {"flechilla": 3, "paramo_grass": 2, "green_tussock": 2}, 0.5],
   [120, {"granite_sheet": 2, "granite_tor": 2, "granite_boulder": 3, "animita": 0.02}], ["grass", 0.8, "8a8a5a"], [0.3, GREY])
st("chaco_river", "some", "A river of the Chaco and the Monte (the Pilcomayo, the Bermejo, the Salado, the Dulce): a meandering silty bed with Salix humboldtiana willows (sauce criollo) and algarrobo, palo borracho and quebracho behind, reed and cortadera on the banks, fallen trunks and dead trees where the river has moved.",
   [200, {"river_willow": 3, "algarrobo": 2, "tropical_dry_tree": 1.5, "ceiba": 0.4, "dead_tree": 0.3}, 0.2],
   [400, {"espinillo": 1.5, "tropical_dry_tree": 1}, 0.15],
   [12000, {"reeds": 2.5, "pampas_grass": 1, "green_tussock": 2}, 0.4],
   [25, {"log_river": 3, "log_arid": 1}], ["mud", 0.6, "6a5848"])
st("chaco_estero", "wet", "Esteros and bañados of the humid Chaco, Corrientes and the Paraná floodplain (the Iberá, the Bañado La Estrella): shallow lakes and floating mats of reed, cattail (totora), paja brava and sawgrass-like sedges, carandá palms and dead trees standing in the water, tacurú mounds on the edges.",
   [20, {"caranda_palm": 3, "dead_tree": 1, "river_willow": 0.5}, 0.02],
   [60, {"espinillo": 0.6, "tropical_dry_tree": 0.4}, 0.03],
   [34000, {"reeds": 3, "cattail": 3, "sawgrass": 1, "green_tussock": 2, "pampas_grass": 0.6}, 0.7],
   [3, {"termite_dome": 1, "log_river": 0.5}], ["mud", 0.9, "3a2f28"])
st("humid_chaco_parkland", "some", "The humid Chaco of eastern Formosa, Chaco and Paraguay: a mosaic of quebracho colorado chaqueño woods on the rises and carandá palm savannas in the lows, algarrobo, espinillo and timbó (the samán), lapacho (the ipê roxo), grass between, and tacurúes (termite mounds) by the thousand.",
   [160, {"quebracho_colorado": 3, "caranda_palm": 3, "algarrobo": 1.5, "espinillo": 1, "saman": 0.4, "ipe_roxo": 0.4, "tropical_dry_tree": 1.5}, 0.05],
   [300, {"espinillo": 1.5, "tropical_dry_tree": 1, "prickly_pear": 0.3}, 0.1],
   [24000, {"green_tussock": 3, "pampas_grass": 0.6, "dry_grass": 1.5, "llanos_grass": 1}, 0.5],
   [20, {"termite_dome": 4, "termite_cone": 1, "log_dry": 1}], ["grass", 0.8, "8a8a50"])
st("humid_chaco_forest", "some", "Forest of the humid Chaco and the Paraguay river: quebracho colorado chaqueño (Schinopsis balansae) and quebracho blanco on the higher ground, with guayacán, lapacho (the ipê roxo), timbó (the samán) and palo borracho, carandá palms at the edges, a thorny understory of espinillo and bromeliads, tacurúes in the clearings.",
   [420, {"quebracho_colorado": 4, "quebracho_blanco": 1.5, "tropical_dry_tree": 2, "ipe_roxo": 0.6, "saman": 0.4, "ceiba": 0.3, "caranda_palm": 0.6, "algarrobo": 0.6}],
   [700, {"espinillo": 2, "tropical_dry_tree": 1.5, "prickly_pear": 0.3}, 0.2],
   [8000, {"dry_grass": 2, "green_tussock": 2}],
   [30, {"log_dry": 3, "termite_dome": 1}], ["leaves", 0.8, "7a5a3a"])
st("caranda_savanna", "some", "A carandá palmar: a flat grass savanna of the humid Chaco, the Pantanal's south and Corrientes with grey-green fan palms standing in their thousands, waterlogged in summer, tacurú mounds between.",
   [70, {"caranda_palm": 8, "algarrobo": 0.5, "espinillo": 0.5}, 0.05],
   [80, {"espinillo": 1}, 0.03],
   [30000, {"green_tussock": 4, "dry_grass": 1, "pampas_grass": 0.5, "reeds": 0.5}, 0.6],
   [12, {"termite_dome": 4}], ["grass", 0.8, "8a8a50"])
st("monte_scrub", "dry", "The Monte of Mendoza, San Juan, La Rioja and San Luis: a sea of jarilla (Larrea, the creosote's pictures, the same genus) 1-2 m high over sand and gravel, algarrobo woods (Prosopis flexuosa) on the plains and dunes, chañar, retamo and zampa (the saltbush), prickly pear and small cacti, sparse grass; dust devils.",
   [30, {"algarrobo": 5, "chanar": 1.5}, 0.05],
   [1200, {"creosote": 6, "saltbush": 1.5, "chanar": 0.6, "prickly_pear": 0.5, "chuquiraga": 0.3}, 0.5],
   [3000, {"flechilla": 2, "dry_grass": 2}, 0.2],
   [25, {"log_arid": 2, "varnished_boulders": 0.6, "basalt_rock": 0.5, "animita": 0.04}], ["sand", 0.8, "a89878"], [0.2, "9a8a70"])
st("monte_south", "dry", "The southern Monte of La Pampa, Río Negro and northern Chubut: low jarilla scrub (the creosote) and zampa (saltbush) on gravel, quilembay (the chuquiraga) and neneo, flechilla and coirón grass between, no trees; the wind starts here.",
   [0, {}],
   [1000, {"creosote": 5, "saltbush": 2, "chuquiraga": 1, "neneo": 0.6}, 0.5],
   [4000, {"flechilla": 2, "coiron": 2, "dry_grass": 1}, 0.25],
   [25, {"basalt_rock": 1, "log_arid": 0.6, "animita": 0.04}], ["grit", 0.8, "a09078"], [0.3, GREY])
st("high_monte", "dry", "The High Monte of the Calchaquí valleys, the Quebrada de Humahuaca, La Rioja and Catamarca: jarilla scrub (the creosote) on the alluvial fans, algarrobo and chañar along the washes, brea and retamo, cardones standing on the slopes, the Chaco cardón (Stetsonia) in the low valleys, prickly pear; red and purple badlands between.",
   [20, {"algarrobo": 4, "chanar": 2}, 0.03],
   [800, {"creosote": 5, "leucostele_cardon": 1, "stetsonia": 0.5, "prickly_pear": 0.8, "chuquiraga": 0.3, "tola": 0.3}, 0.4],
   [3000, {"dry_grass": 3, "flechilla": 1}, 0.2],
   [80, {"sandstone_red_rock": 2, "talus": 2, "varnished_boulders": 1, "log_arid": 0.6, "animita": 0.05}], ["grit", 0.9, "8a5a40"], [0.4, "8a6a52"])
st("monte_red_rock", "dry", "Red sandstone country of the Monte (Talampaya, Ischigualasto, the Quebrada de las Conchas, the Calchaquí gorges): cliffs, hoodoos and ledges of red and buff rock with only a jarilla, a cardón or a chañar in the gullies.",
   [4, {"chanar": 1, "algarrobo": 1}, 0.0],
   [120, {"creosote": 2, "leucostele_cardon": 0.6}, 0.1],
   [600, {"dry_grass": 1}, 0.1],
   [200, {"sandstone_red_rock": 4, "sandstone_red_ledge": 2, "sandstone_buff_rock": 1.5, "talus": 1.5}], ["rock", 0.9, "8a4030"], [0.5, "9a5a40"])
st("monte_dunes", "dry", "Dune fields of the Monte (the Médanos Grandes, the Ñacuñán sands): pale sand with algarrobo and jarilla holding the low dunes, the crests bare.",
   [6, {"algarrobo": 1}, 0.0], [150, {"creosote": 2, "saltbush": 1}, 0.05],
   [800, {"flechilla": 1, "dry_grass": 1}, 0.05],
   [1, {"log_arid": 1}], ["sand", 1.0, "c0a880"])
st("irrigated_oasis_farm", "dry", "The irrigated oases at the foot of the Andes and along the Patagonian rivers (Mendoza, San Juan, the Uco valley, Cafayate, the Alto Valle of the Río Negro, the Chubut valley): vineyards and fruit orchards (no pictures: not shown), alfalfa, maize and vegetables, everything boxed in by tall poplar and willow windbreaks (the willow's pictures); bare desert outside the last ditch.",
   [40, {"river_willow": 6, "algarrobo": 0.4}, 0.04],
   [30, {"creosote": 0.5}, 0.03],
   [40000, {"hay_meadow": 4, "corn": 1.5, "wheat": 1, "pasture": 1}, 0.8],
   [1, {"animita": 0.05}], ["crop", 0.9, "8a8050"])

# ---------------- the pampas, the Espinal and the Mesopotamia ----------------
st("pampas_farm", "some", "The Humid Pampas: the flattest, richest farmland in the southern hemisphere, soy, maize, wheat and sunflower to every horizon (soy and sunflower shown by the wheat), alfalfa and pasture for the cattle, an estancia's eucalyptus grove on the skyline (no picture) and an ombú by the old house, the Gauchito Gil's red flags at a crossroads.",
   [6, {"ombu": 2, "espinillo": 1, "river_willow": 0.6}, 0.02],
   [10, {"espinillo": 0.5}, 0.02],
   [46000, {"wheat": 5, "corn": 2.5, "hay_meadow": 1.2, "pasture": 1.5}, 0.85],
   [1, {"animita": 0.06}], ["crop", 1.0, "4a3a2c"])
st("pampas_grassland", "some", "Unploughed pampa: flechilla and other tussock grass to the horizon (the old pampa had no trees at all), clumps of cortadera (pampas grass) in the hollows, cattle, an ombú alone by a puesto, windmills and fence lines.",
   [3, {"ombu": 3, "espinillo": 1}, 0.0],
   [30, {"espinillo": 1}, 0.02],
   [36000, {"flechilla": 5, "green_tussock": 2, "pasture": 2, "pampas_grass": 0.8}, 0.6],
   [2, {"animita": 0.04, "ant_mound": 0.6}], ["grass", 0.9, "7f9048"])
st("pampas_banado", "wet", "A bañado and laguna of the pampas (the Salado basin, the Samborombón shore): shallow water with totora (cattail) and rush beds, cortadera and cordgrass on the wet flats, a few willows.",
   [6, {"river_willow": 3, "espinillo": 1}, 0.0],
   [20, {"espinillo": 1}, 0.0],
   [34000, {"cattail": 3, "reeds": 3, "pampas_grass": 1.5, "cordgrass": 1, "green_tussock": 2}, 0.7],
   [1, {"log_river": 1}], ["mud", 0.9, "2e2620"])
st("pampas_creek", "some", "A creek or river of the pampas and the Espinal: a willow-lined channel (Salix humboldtiana, the sauce criollo, and planted willows), tala and espinillo on the banks, cortadera, reed and cattail in the water.",
   [150, {"river_willow": 4, "espinillo": 1.5, "tropical_dry_tree": 0.6}, 0.2],
   [200, {"espinillo": 1, "blackberry": 0.3}, 0.1],
   [16000, {"pampas_grass": 2, "reeds": 2, "cattail": 1, "green_tussock": 2}, 0.5],
   [8, {"log_river": 2}], ["mud", 0.6, "3a3028"])
st("pampas_coast", "some", "The Atlantic coast of the pampas and Uruguay: dune belts with marram-like grass and cortadera, planted pines and tamarisks behind the beach towns (no pictures), granite headlands in Uruguay, shells and driftwood on the tide line.",
   [10, {"ombu": 0.5, "espinillo": 1}, 0.0],
   [100, {"espinillo": 1}, 0.02],
   [12000, {"cordgrass": 2, "green_tussock": 2, "pampas_grass": 1, "flechilla": 1}, 0.3],
   [10, {"driftwood": 2, "granite_boulder": 1, "granite_sheet": 0.5}], ["sand", 0.9, "c8b898"])
st("pampas_sierra", "some", "The sierras of the pampas (Tandil, Ventania): granite tors and quartzite ridges rising out of the farmland, tussock grass, pampas grass and a few planted trees, stone walls.",
   [6, {"espinillo": 1, "ombu": 0.3}, 0.0],
   [80, {"espinillo": 1, "chuquiraga": 0.3}, 0.02],
   [20000, {"flechilla": 3, "green_tussock": 2, "pampas_grass": 0.6}, 0.4],
   [150, {"granite_tor": 2, "granite_boulder": 3, "sandstone_buff_rock": 2, "sandstone_buff_ledge": 1}], ["grit", 0.8, "6a6460"], [0.3, GREY])
st("espinal_woodland", "some", "The Espinal of Entre Ríos, Corrientes and northern Santa Fe: open woods of ñandubay (the algarrobo) and espinillo over grass, butiá yatay palms in the Palmar country (shown by the acurí), lapacho and timbó (the ipê roxo and the samán) on the creeks, tacurú mounds.",
   [140, {"algarrobo": 3, "espinillo": 3, "acuri_palm": 0.6, "tropical_dry_tree": 1, "ipe_roxo": 0.2}, 0.05],
   [300, {"espinillo": 2, "prickly_pear": 0.3}, 0.1],
   [26000, {"flechilla": 3, "green_tussock": 2, "pasture": 1}, 0.5],
   [8, {"termite_dome": 1.5, "log_dry": 1, "animita": 0.03}], ["grass", 0.8, "7f9048"])
st("caldenal", "dry", "The caldenal of La Pampa, San Luis and the south-west of Buenos Aires: open parkland of caldén (Prosopis caldenia, shown by the algarrobo) and algarrobo over flechilla grass on sandy plains, chañar thickets, piquillín, sand blowouts.",
   [70, {"algarrobo": 6, "chanar": 1.5}, 0.03],
   [300, {"chanar": 1, "creosote": 1, "espinillo": 0.6}, 0.1],
   [26000, {"flechilla": 5, "dry_grass": 2}, 0.5],
   [5, {"log_dry": 1.5, "animita": 0.03}], ["sand", 0.7, "a89878"])
st("uruguay_campos", "some", "The campos of Uruguay and Rio Grande do Sul: rolling short-grass pasture grazed by cattle and sheep, cortadera (pampas grass) clumps, granite boulders and outcrops, espinillo and coronilla thickets, butiá palm groves near the coast in Rocha (shown by the acurí), lines of monte criollo along the creeks.",
   [10, {"espinillo": 2, "ombu": 0.6, "tropical_dry_tree": 1, "acuri_palm": 0.4}, 0.02],
   [60, {"espinillo": 1}, 0.03],
   [36000, {"green_tussock": 4, "flechilla": 2, "pasture": 2, "pampas_grass": 0.6}, 0.6],
   [12, {"granite_boulder": 3, "granite_sheet": 1, "granite_tor": 0.6}], ["grass", 0.9, "7f9048"])
st("monte_criollo", "some", "The monte criollo: the gallery woods along the rivers and creeks of Uruguay, Entre Ríos and southern Brazil: sauce criollo willows, tala, coronilla and espinillo, lapacho, timbó and pindó palms, reed and cortadera at the water.",
   [280, {"river_willow": 3, "tropical_dry_tree": 3, "espinillo": 1.5, "ipe_roxo": 0.3, "saman": 0.3, "acuri_palm": 0.3}, 0.25],
   [400, {"espinillo": 1, "blackberry": 0.3}, 0.15],
   [12000, {"reeds": 2, "pampas_grass": 1.5, "green_tussock": 2}, 0.4],
   [12, {"log_river": 2, "granite_boulder": 1}], ["mud", 0.6, "3a3028"])
st("southern_rice_farm", "some", "Rice country of Rio Grande do Sul, eastern Uruguay and Corrientes: flooded paddies on the lowlands by the lagoons and rivers, soy on the rises, cattle pasture, irrigation dams and channels lined with willows.",
   [6, {"river_willow": 2, "espinillo": 1}, 0.02],
   [10, {"espinillo": 0.5}, 0.02],
   [44000, {"rice_paddy": 5, "wheat": 1.5, "pasture": 2}, 0.85],
   [1, {"granite_boulder": 0.5}], ["mud", 0.6, "4a3a2c"])
st("campos_farm", "some", "Farmland of Uruguay and the Campanha of Rio Grande do Sul: soy and wheat on the west's rolling ground (soy shown by the wheat), rice paddies on the lowlands of the east and along the rivers, improved pasture for the cattle; eucalyptus and pine plantations on the poorer ground (no pictures: not shown).",
   [6, {"espinillo": 2, "river_willow": 1, "ombu": 0.3}, 0.02],
   [10, {"espinillo": 0.5}, 0.02],
   [44000, {"wheat": 3, "rice_paddy": 3, "pasture": 2.5, "corn": 0.6}, 0.85],
   [1, {"granite_boulder": 0.6}], ["crop", 0.9, "5a4a38"])
st("delta_islands", "wet", "The islands of the Paraná delta and the middle Paraná floodplain: willow and poplar plantations and the wild sauce criollo and aliso de río on the levees, reed, cattail and cortadera in the flooded centres of the islands, ceibo and lapacho on the higher banks.",
   [180, {"river_willow": 6, "tropical_dry_tree": 1, "espinillo": 0.6, "ipe_roxo": 0.2}, 0.1],
   [200, {"espinillo": 0.6, "blackberry": 0.4}, 0.05],
   [34000, {"reeds": 4, "cattail": 2, "pampas_grass": 1.5, "green_tussock": 2}, 0.7],
   [8, {"log_river": 2, "driftwood": 1}], ["mud", 0.9, "3a2f28"])
st("mesopotamian_savanna", "some", "The savannas of Corrientes and Misiones' south: grassland with clumps of espinillo and ñandubay, yatay and caranday palms, forest along the streams, tacurú mounds, and the esteros of the Iberá never far.",
   [30, {"caranda_palm": 2, "acuri_palm": 1, "espinillo": 2, "algarrobo": 1}, 0.03],
   [80, {"espinillo": 1}, 0.03],
   [32000, {"green_tussock": 4, "pasture": 1.5, "pampas_grass": 0.6, "flechilla": 1.5}, 0.6],
   [10, {"termite_dome": 3, "termite_cone": 1}], ["grass", 0.9, "7f9048"])

# ---------------- Chile ----------------
st("chile_matorral", "some", "Matorral and espinal of central Chile: thorny espino (Vachellia caven, the espinillo) parkland on the valley floors and foothills, sclerophyll woods of quillay, peumo, litre and boldo in the ravines (the dry-forest tree), quisco columns (Leucostele chiloensis, shown by the cardón) on the sunny hillsides, the palma chilena in a few valleys (no picture), grass gold all summer.",
   [90, {"espinillo": 4, "tropical_dry_tree": 3, "algarrobo": 0.3}, 0.03],
   [500, {"espinillo": 2, "tropical_dry_tree": 1, "leucostele_cardon": 0.6, "chuquiraga": 0.3, "blackberry": 0.2}, 0.15],
   [16000, {"dry_grass": 4, "flechilla": 1, "green_tussock": 1}, 0.4],
   [40, {"granite_boulder": 2, "talus": 1, "log_dry": 0.6, "animita": 0.06}], ["grit", 0.7, "8a7058"], [0.2, "8a7a68"])
st("norte_chico_scrub", "dry", "The semi-desert of the Norte Chico (Atacama's southern edge, Coquimbo): open scrub of thorny shrubs and cacti, quisco columns (shown by the cardón), algarrobo and espino in the valleys, the desert in flower after a rain year.",
   [15, {"algarrobo": 2, "espinillo": 2, "chanar": 0.6}, 0.02],
   [500, {"leucostele_cardon": 1, "espinillo": 1.5, "saltbush": 1.5, "tropical_dry_tree": 1, "prickly_pear": 0.3}, 0.06],
   [5000, {"dry_grass": 4}, 0.08],
   [80, {"granite_boulder": 2, "talus": 2, "varnished_boulders": 0.6, "animita": 0.05}], ["grit", 0.8, "8e7a64"], [0.4, "8e7a64"])
st("maule_forest", "some", "Forest of south-central Chile between the matorral and the Valdivian rain forest (Maule, Ñuble, Biobío, the coast range of Nahuelbuta's foot): deciduous roble, hualo and raulí (shown by the coihue's pictures) with peumo, boldo and litre (the dry-forest tree), quila beneath; much of it now radiata pine and eucalyptus (no pictures: not shown).",
   [450, {"coihue": 4, "tropical_dry_tree": 3, "arrayan": 0.4, "espinillo": 0.5}],
   [800, {"chusquea": 2, "blackberry": 0.8, "fuchsia": 0.4}, 0.2],
   [8000, {"dry_grass": 2, "green_tussock": 2, "bracken": 1}],
   [40, {"log_wet": 2, "log_dry": 1, "granite_boulder": 1}], ["leaves", 0.8, "6a4a30"])
st("chile_central_farm", "some", "The Central Valley of Chile (Santiago to the Biobío): vineyards and fruit orchards (no pictures: not shown), wheat and maize, rice in Maule and Ñuble, alfalfa, poplar rows (shown by the willows) along the canals, espinos left in the fields, blackberry hedges; eucalyptus and radiata pine plantations on the coast range (no pictures); animitas at the road's edge.",
   [20, {"river_willow": 3, "espinillo": 2, "tropical_dry_tree": 0.6}, 0.02],
   [40, {"blackberry": 2, "espinillo": 1}, 0.04],
   [44000, {"wheat": 3, "corn": 2, "hay_meadow": 2, "rice_paddy": 0.6, "pasture": 1}, 0.85],
   [1, {"animita": 0.06}], ["crop", 0.9, "8a7a50"])
st("chile_coast", "some", "The coast of central Chile: rocky granite points with sea lions, coastal matorral of sclerophyll shrubs and cacti, sand dunes at the river mouths, eucalyptus and pine planted behind (no pictures), driftwood and kelp.",
   [20, {"tropical_dry_tree": 2, "espinillo": 1}, 0.02],
   [400, {"tropical_dry_tree": 1.5, "leucostele_cardon": 0.4, "saltbush": 1}, 0.15],
   [8000, {"dry_grass": 3, "green_tussock": 1, "cordgrass": 0.5}, 0.3],
   [30, {"granite_boulder": 3, "driftwood": 1.5, "talus": 1, "animita": 0.04}], ["sand", 0.8, "a89880"], [0.3, GREY])
st("andean_sclerophyll", "some", "The Andean foothills of central Chile and the Mendoza front range (about 1400-2200 m): olivillo and frangel (Kageneckia, the dry-forest tree) woods and thorny scrub on steep stony slopes, quisco columns low down, tussock and neneo higher.",
   [40, {"tropical_dry_tree": 4, "espinillo": 1}, 0.02],
   [600, {"espinillo": 1, "neneo": 1.5, "chuquiraga": 1, "leucostele_cardon": 0.3, "tola": 0.6}, 0.2],
   [8000, {"coiron": 3, "dry_grass": 2, "flechilla": 1}, 0.3],
   [140, {"talus": 3, "granite_boulder": 2, "basalt_rock": 1, "animita": 0.03}], ["grit", 0.8, "7a6a5a"], [0.5, GREY])
st("andean_cushion_steppe", "dry", "High Andean steppe of central Chile, Mendoza and the northern Patagonian Andes (about 2000-3300 m at 33 S, lower to the south) and of the high basalt mesetas of Santa Cruz: llareta cushions (the yareta's pictures) like green boulders, neneo domes, coirón tussocks, Adesmia and chuquiraga shrubs, scree and volcanic gravel between, snow until December; arrieros' corrals.",
   [0, {}],
   [500, {"neneo": 3, "yareta": 1.5, "chuquiraga": 1, "tola": 1}, 0.2],
   [8000, {"coiron": 5, "dry_grass": 1, "green_tussock": 0.6}, 0.3],
   [160, {"talus": 4, "basalt_rock": 2, "granite_boulder": 1.5, "lava_aa": 0.6, "snow_patch": 0.4, "apacheta": 0.03}], ["grit", 0.8, "6a5e52"], [0.6, GREY])
st("high_andean_desert", "dry", "The high desert of the central and southern Andes (Aconcagua, the Andes of San Juan and Mendoza, the volcanoes of the dry diagonal; above about 3300 m at 33 S): gravel, scree and volcanic rubble with a few cushions and tussocks, penitentes of snow in the hollows.",
   [0, {}], [80, {"yareta": 1, "neneo": 0.6}, 0.05],
   [1500, {"coiron": 2, "ichu": 1}, 0.1],
   [220, {"talus": 5, "moraine_rubble": 2, "basalt_rock": 1.5, "lava_aa": 1, "snow_patch": 1.2}], ["grit", 0.9, "5a524a"], [0.8, GREY])
st("volcanic_lava", "dry", "Young lava and cinders of the Andean volcanoes and the Payunia (Villarrica, Llaima, Osorno, Lonquimay, the Payún Matrú): black blocky flows and red scoria cones, the first coirón and neneo in the older cinders, lenga or araucaria at the edge of the older flows in the south.",
   [8, {"araucaria": 1, "lenga": 1, "nire": 0.5}, 0.0],
   [100, {"neneo": 1, "tola": 0.5}, 0.05],
   [1500, {"coiron": 2, "dry_grass": 1}, 0.1],
   [260, {"lava_aa": 6, "basalt_heap": 2, "basalt_rock": 1.5, "talus": 1}], ["clinker", 0.9, "2e2a28"], [0.6, BASALT])
st("valdivian_rainforest", "wet", "The Valdivian rain forest of southern Chile: tall evergreen forest of coihue, ulmo smothered in white flowers in summer, olivillo, laurel and tepa (shown by the coihue and the ulmo), cinnamon-barked arrayán along the water, walls of quila bamboo (chusquea) where it has been cut, chilco fuchsia, nalca with leaves a metre across at the edges, ferns and moss everywhere, fallen giants.",
   [520, {"coihue": 4, "ulmo": 3, "arrayan": 1, "rainforest_canopy": 0.8}],
   [1500, {"chusquea": 4, "fuchsia": 1.2, "nalca": 0.8, "tree_fern": 0.4}, 0.3],
   [8000, {"bracken": 2, "green_tussock": 1.5}],
   [70, {"log_wet": 5, "granite_mossy": 2, "basalt_rock": 0.6}], ["moss", 0.8, "3f5a2c"])
st("north_patagonian_rainforest", "wet", "The north Patagonian rain forest of Chiloé, the Andes of Los Lagos and the Aysén fjords: coihue de Chiloé, tepa and mañío (shown by coihue and ulmo where the ulmo grows), great alerce on the wet slopes of the Andes and the coast range, quila and chilco, nalca along every road cut; in Aysén whole hillsides of standing grey trunks from the burnings of the 1940s.",
   [520, {"coihue": 5, "alerce": 1, "ulmo": 1, "arrayan": 0.6, "conifer_snag": 0.3, "dead_tree": 0.4}],
   [1500, {"chusquea": 4, "fuchsia": 1.5, "nalca": 1, "tree_fern": 0.3}, 0.3],
   [9000, {"bracken": 2, "green_tussock": 2}],
   [90, {"log_wet": 5, "log_conifer": 1, "granite_mossy": 2, "basalt_rock": 0.6}], ["moss", 0.9, "3f5a2c"])
st("araucaria_lenga_forest", "some", "Mid-mountain forest of the Andes and the Nahuelbuta range from Chillán to the Lanín (about 900-1500 m): coihue and roble lower down, the pehuén (Araucaria araucana) standing in its umbrella crowns on the volcanic slopes and ridges with lenga and ñire, quila beneath; south of the pehuén's range, coihue and lenga alone.",
   [480, {"araucaria": 3, "coihue": 3, "lenga": 2, "nire": 0.6}],
   [800, {"chusquea": 3, "calafate": 0.6, "fuchsia": 0.4}, 0.2],
   [8000, {"coiron": 1.5, "green_tussock": 2, "bracken": 1}],
   [90, {"log_conifer": 2, "log_wet": 2, "basalt_rock": 2, "lava_aa": 0.4}], ["leaves", 0.8, "5a4630"])
st("lenga_forest", "some", "Lenga forest of the Patagonian Andes and Tierra del Fuego: tall straight southern beeches in pure stands, gold and red in autumn, fallen trunks bleaching on a clean floor, ñire on the drier edges, calafate and a few chilco; snow lies here half the year.",
   [600, {"lenga": 8, "nire": 1, "coihue": 0.6, "dead_tree": 0.2}],
   [600, {"calafate": 2, "fuchsia": 0.4, "chusquea": 0.6}, 0.15],
   [6000, {"green_tussock": 2, "coiron": 1}],
   [100, {"log_wet": 4, "log_dry": 1, "granite_mossy": 1, "glacial_erratic": 0.5}], ["leaves", 0.8, "6a4a30"])
st("lenga_krummholz", "some", "The tree line of the southern Andes: lenga bent and flattened into a dense knee-high thicket by snow and wind, a last ñire, cushions and tussocks above, moraine and scree.",
   [120, {"lenga": 6, "nire": 1}, 0.05],
   [1500, {"lenga": 3, "calafate": 1, "chuquiraga": 0.3}, 0.3],
   [9000, {"coiron": 2, "green_tussock": 3}, 0.4],
   [160, {"talus": 3, "moraine_rubble": 2, "glacial_erratic": 1, "snow_patch": 1.2, "granite_boulder": 1}], ["moss", 0.6, "5a6040"], [0.4, GREY])
st("south_chile_farm", "some", "The dairy and wheat country of southern Chile (La Araucanía, Los Ríos, Los Lagos, Chiloé) and the Argentine lakes: green pasture and hay with the old forest's coihue and ulmo left standing, hedges and whole fields of blackberry (zarzamora), poplar and willow lines, wheat, oats and lupins on the drier plains, radiata pine and eucalyptus on the hills (no pictures); shingled houses, animitas.",
   [30, {"coihue": 2, "ulmo": 1, "river_willow": 1.5, "arrayan": 0.4}, 0.03],
   [150, {"blackberry": 3, "chusquea": 0.6, "fuchsia": 0.4, "calafate": 0.3}, 0.1],
   [42000, {"pasture": 5, "hay_meadow": 2.5, "wheat": 1.5, "lupine": 0.3, "pampas_grass": 0.3}, 0.8],
   [3, {"log_wet": 1, "animita": 0.06}], ["grass", 1.0, "6f9440"])
st("valdivian_stream", "wet", "A river or stream of the southern Chilean forest: dark water under coihue and arrayán, nalca leaves the size of umbrellas on the banks, quila and chilco, willows planted at the fords, mossy boulders and log jams.",
   [400, {"arrayan": 2, "coihue": 3, "river_willow": 1, "ulmo": 0.5}, 0.4],
   [1500, {"nalca": 3, "chusquea": 2, "fuchsia": 1.5, "blackberry": 0.4}, 0.4],
   [10000, {"green_tussock": 2, "bracken": 1, "reeds": 0.6}, 0.4],
   [80, {"granite_mossy": 3, "log_wet": 2, "log_river": 2, "basalt_rock": 1}], ["grit", 0.7, "5a5a52"], [0.5, GREY])
st("nadi_bog", "wet", "Ñadis and bogs of southern Chile: waterlogged flats on old volcanic ash with stunted coihue, tepú thickets and sphagnum, tussock and rushes; the ñadis' forest is low and open, the bogs bare.",
   [120, {"coihue": 3, "nire": 1}, 0.05],
   [700, {"chusquea": 1, "calafate": 1, "fuchsia": 0.3}, 0.1],
   [26000, {"green_tussock": 5, "reeds": 1, "cattail": 0.3}, 0.6],
   [10, {"log_wet": 2}], ["moss", 0.9, "5a6a34"])
st("valdivian_coast", "wet", "The coast of southern Chile: forest down to the rocks, nalca and fuchsia hanging over the cliffs, black volcanic sand beaches, piles of driftwood, sea lions.",
   [200, {"coihue": 2, "arrayan": 1, "ulmo": 0.6}, 0.1],
   [800, {"nalca": 2, "fuchsia": 1, "chusquea": 1, "blackberry": 0.4}, 0.2],
   [9000, {"green_tussock": 3, "pampas_grass": 0.5}, 0.3],
   [25, {"driftwood": 3, "basalt_rock": 1.5, "granite_boulder": 1}], ["sand", 0.8, "4a4440"])
st("juan_fernandez", "some", "Robinson Crusoe island: steep volcanic ridges with the remnant endemic forest of luma and myrtles (shown by the arrayán) and giant tree ferns in the cloud, the lower slopes eaten by goats to grass and overrun by blackberry (zarzamora) and maqui.",
   [120, {"arrayan": 3, "tree_fern": 1}, 0.05],
   [700, {"tree_fern": 2, "blackberry": 3}, 0.2],
   [20000, {"green_tussock": 3, "dry_grass": 2}, 0.5],
   [120, {"basalt_rock": 3, "talus": 2, "basalt_heap": 1}], ["grit", 0.8, "4a3a30"], [0.4, BASALT])
st("oceanic_islet", "dry", "San Félix and San Ambrosio: bare volcanic islets of the Pacific, guano-stained rock with a few endemic shrubs and grass on the summit plateau.",
   E, [40, {"saltbush": 1}, 0.0], [600, {"dry_grass": 1}, 0.0],
   [120, {"basalt_rock": 3, "lava_aa": 2, "talus": 1}], ["grit", 0.8, "4a3a30"], [0.5, BASALT])

# ---------------- Patagonia and the far south ----------------
st("patagonian_steppe_north", "dry", "The northern Patagonian steppe (southern Mendoza, Neuquén, Río Negro and Chubut): grey-gold coirón tussocks and neneo domes on gravel, quilembay (the chuquiraga), mata negra and calafate, zampa (saltbush) in the lows, bare ground between, basalt mesetas and canyon walls; guanacos, rheas, sheep, and an animita every few kilometres of the Ruta 40.",
   [0, {}],
   [700, {"neneo": 3, "chuquiraga": 1.5, "mata_negra": 1, "calafate": 0.8, "saltbush": 0.6, "creosote": 0.3}, 0.3],
   [14000, {"coiron": 6, "flechilla": 1.5, "dry_grass": 1}, 0.4],
   [50, {"basalt_rock": 2, "basalt_heap": 0.6, "quartz_blow": 0.3, "animita": 0.05}], ["grit", 0.8, "9a8a70"], [0.5, GREY])
st("patagonian_steppe_south", "dry", "The southern Patagonian steppe (Santa Cruz, southern Chubut, Magallanes and the north of Tierra del Fuego): coirón tussock to every horizon, flattened by the wind, dark mounds of mata negra, calafate bushes in the hollows, neneo and quilembay on the gravel, glacial erratics on the old moraines, basalt plateaus; sheep, guanacos, the wind.",
   [0, {}],
   [800, {"calafate": 1.5, "mata_negra": 4, "neneo": 1, "chuquiraga": 0.6}, 0.3],
   [18000, {"coiron": 7, "green_tussock": 1, "dry_grass": 0.6}, 0.5],
   [50, {"basalt_rock": 1.5, "glacial_erratic": 1, "moraine_rubble": 0.6, "animita": 0.04}], ["grit", 0.7, "8a8268"], [0.45, GREY])
st("nire_steppe_edge", "some", "The forest-steppe edge along the Patagonian Andes: low gnarled ñire woods and parkland on the slopes, lenga above, calafate and chilco, coirón grassland and mallines between; cattle, estancia poplars.",
   [260, {"nire": 6, "lenga": 1.5, "coihue": 0.4, "dead_tree": 0.3}, 0.05],
   [600, {"calafate": 2, "neneo": 0.6, "fuchsia": 0.3}, 0.15],
   [20000, {"coiron": 4, "green_tussock": 2, "lupine": 0.3}, 0.5],
   [40, {"log_dry": 2, "glacial_erratic": 1, "basalt_rock": 1, "animita": 0.03}], ["grass", 0.7, "8a8a5a"])
st("patagonian_mallin", "wet", "A mallín: a wet meadow of the Patagonian valleys and the foot of the Andes, bright green against the grey steppe, sedges, rushes and grass grazed close, a few willows and calafate on its edges.",
   [6, {"river_willow": 2, "nire": 1}, 0.0],
   [60, {"calafate": 1}, 0.02],
   [36000, {"green_tussock": 5, "reeds": 1, "pasture": 1}, 0.7],
   [2, {"glacial_erratic": 0.4}], ["grass", 0.9, "5a8040"])
st("patagonian_river", "some", "A river of Patagonia (the Negro, the Chubut, the Santa Cruz, the Limay): a wide cobble bed, Salix humboldtiana willows and planted poplars in lines, calafate and chilco, reed and grass on the banks; the steppe cliffs either side.",
   [120, {"river_willow": 5, "nire": 0.5}, 0.15],
   [400, {"calafate": 2, "blackberry": 0.4, "fuchsia": 0.3}, 0.15],
   [16000, {"green_tussock": 3, "reeds": 1.5, "pampas_grass": 0.4, "coiron": 1}, 0.5],
   [40, {"log_river": 1.5, "basalt_rock": 1, "granite_boulder": 1}], ["grit", 0.8, "7a7064"], [0.6, GREY])
st("basalt_meseta", "dry", "The steep ground of Patagonia and the Monte: black basalt rims and columnar walls of the mesetas, scree slopes, lava fields, the buff sandstone and tuff badlands of the Chubut and the Deseado canyons, with a few cushions, neneo and coirón tussocks.",
   [0, {}], [500, {"neneo": 1, "mata_negra": 1, "chuquiraga": 0.5}, 0.15],
   [9000, {"coiron": 3, "dry_grass": 1}, 0.25],
   [160, {"basalt_rock": 3, "basalt_heap": 1.5, "lava_aa": 0.6, "talus": 1.5, "sandstone_buff_rock": 1, "sandstone_buff_ledge": 0.4}], ["rock", 0.7, "3a3430"], [0.4, BASALT])
st("patagonian_coast", "dry", "The Atlantic coast of Patagonia (Península Valdés, the Golfo San Jorge, Río Gallegos): low cliffs and shingle beaches, tidal salt marsh with cordgrass and samphire in the estuaries, steppe shrubs right to the edge, driftwood and whale bones, penguins and elephant seals.",
   [0, {}], [400, {"saltbush": 1.5, "mata_negra": 1, "chuquiraga": 0.6}, 0.15],
   [9000, {"coiron": 2, "cordgrass": 1.5, "samphire": 1.5}, 0.3],
   [25, {"driftwood": 1.5, "basalt_rock": 1, "sandstone_buff_rock": 1}], ["grit", 0.8, "a89880"], [0.4, GREY])
st("magellanic_forest", "wet", "Magellanic forest of the channels and Tierra del Fuego's south: evergreen coihue de Magallanes (the coihue) wind-pruned and moss-hung, lenga and canelo (shown by coihue and lenga), calafate and chilco, peat bogs between; in Tierra del Fuego the dead grey trees of the beaver ponds.",
   [520, {"coihue": 5, "lenga": 3, "nire": 0.5, "dead_tree": 0.4}],
   [900, {"calafate": 1.5, "fuchsia": 1, "chusquea": 0.4}, 0.2],
   [12000, {"green_tussock": 3, "coiron": 0.5}],
   [90, {"log_wet": 5, "granite_mossy": 2, "glacial_erratic": 0.6}], ["moss", 0.9, "3f5a2c"])
st("magellanic_moorland", "wet", "Magellanic moorland of the outer channels and the cushion bogs: cushion plants and sphagnum, sedges and rushes in a soaking mat, dwarf ñire and coihue in the lee of the rocks, bare granite polished by the ice.",
   [20, {"nire": 2, "coihue": 1}, 0.0],
   [400, {"calafate": 0.6, "fuchsia": 0.3}, 0.05],
   [30000, {"green_tussock": 5, "coiron": 1}, 0.6],
   [70, {"granite_mossy": 2, "granite_sheet": 1, "glacial_erratic": 1, "talus": 1}], ["moss", 0.9, "6a6a34"])
st("magellanic_coast", "wet", "The shores of the Magellan Strait, the Beagle Channel and the fjords: wind-shorn ñire and coihue down to the water, banks of driftwood and kelp, glacial erratics and polished granite, cushion bog behind.",
   [100, {"nire": 3, "coihue": 2, "lenga": 1}, 0.05],
   [400, {"calafate": 1.5, "mata_negra": 0.5}, 0.1],
   [16000, {"green_tussock": 3, "coiron": 2}, 0.4],
   [40, {"driftwood": 3, "glacial_erratic": 1.5, "granite_boulder": 1}], ["grit", 0.8, "6a6460"], [0.5, GREY])
st("beaver_creek", "wet", "A creek of Tierra del Fuego and the Magellanic forest: dammed by the beavers brought in 1946, ponds of dead grey lenga and ñire, gnawed stumps, fallen trunks and lodges, sedge meadow where the pond has drained, calafate at the edges.",
   [140, {"dead_tree": 4, "lenga": 2, "nire": 2}, 0.1],
   [400, {"calafate": 2}, 0.1],
   [24000, {"green_tussock": 4, "reeds": 1}, 0.6],
   [60, {"log_wet": 3, "log_river": 2, "beaver_lodge": 0.4, "glacial_erratic": 0.5}], ["mud", 0.8, "3a3028"])
st("subantarctic_fellfield", "dry", "Above the trees in the far south (the Fuegian Andes, the Paine and Fitz Roy massifs, the edges of the ice fields): bare granite and schist, moraine, scree and outwash gravel, cushion plants and mosses in the shelter, snow lying the year round.",
   [0, {}], [80, {"lenga": 1}, 0.05],
   [2000, {"green_tussock": 1, "coiron": 1}, 0.2],
   [240, {"talus": 4, "moraine_rubble": 3, "glacial_erratic": 2, "granite_boulder": 1.5, "snow_patch": 2}], ["rock", 0.9, "3a3632"], [0.8, GREY])
st("south_georgia_tussock", "wet", "South Georgia: tussac grass in head-high pedestals along the shore, burnet and moss on the slopes above, scree and glacier behind; elephant seals and king penguins on the beaches, no tree for a thousand kilometres.",
   E, E,
   [12000, {"paramo_grass": 4, "green_tussock": 3}, 0.3],
   [200, {"talus": 4, "moraine_rubble": 2, "glacial_erratic": 1.5, "snow_patch": 2}], ["moss", 0.7, "5a6a3a"], [0.6, GREY])
st("patagonian_valley_farm", "some", "Farms of the Patagonian valleys and the Chilean south's drier side (the Chubut valley, Trevelin, Coyhaique, the Gallegos): alfalfa and hay meadow under irrigation, sheep and cattle pasture, rows of poplars and willows against the wind (the willow's pictures), a few lupin-covered roadsides.",
   [25, {"river_willow": 5, "nire": 0.6}, 0.03],
   [60, {"calafate": 1, "blackberry": 0.4}, 0.04],
   [40000, {"hay_meadow": 4, "pasture": 3, "lupine": 0.3, "wheat": 0.4}, 0.8],
   [1, {"animita": 0.05}], ["grass", 1.0, "6f9440"])

# ---------------- the ecoregions ----------------
R = {}
# shared kinds of ground
amz = {"creek": "amazon_river_edge", "swamp": "amazon_aguajal", "farm": "amazon_farm", "open": [0.35, "amazon_pasture"], "mangrove": "atlantic_mangrove"}
# the tropical Andes, from the foothills to the snow: the open (cleared) stand first, then the forest where the trees still stand
north_andes = [[1000, "coffee_country"], [1000, "andean_montane_forest", 0.35], [2000, "andean_highland_pasture"], [2000, "andean_cloud_forest", 0.35],
               [3250, "paramo"], [4200, "superparamo"], [4800, "andean_nival"]]
yungas = [[900, "coffee_country"], [900, "andean_montane_forest", 0.35], [2000, "andean_highland_pasture"], [2000, "andean_cloud_forest", 0.35],
          [3100, "ceja_de_montana"], [3600, "wet_puna"], [4700, "high_puna"], [5100, "andean_nival"]]
nandes = {"creek": "andean_stream", "swamp": "andean_bog", "farm": "andean_farm_north", "ice": "andean_glacier"}   # no rock: on this map rock is mostly steep slope, which keeps its belt's stand

def tropical_andes(plain, steps, **more):
    return dict(dict(nandes, plain=plain, high=steps), **more)

# Amazon lowland forests
for name in ("Japurá-Solimões-Negro moist forests", "Juruá-Purus moist forests", "Purus-Madeira moist forests", "Solimões-Japurá moist forests",
             "Napo moist forests", "Caqueta moist forests", "Uatumã-Trombetas moist forests", "Tapajós-Xingu moist forests",
             "Xingu-Tocantins-Araguaia moist forests", "Madeira-Tapajós moist forests"):
    R[name] = dict(amz, plain="amazon_terra_firme")
R["Napo moist forests"]["high"] = [[500, "andean_foothill_forest"]]
R["Caqueta moist forests"]["rock"] = "chapada_rocks"   # the sandstone tepuis of Chiribiquete
R["Madeira-Tapajós moist forests"].update(farm="soy_frontier_farm", rock="granite_dome")
R["Tocantins/Pindare moist forests"] = dict(amz, plain="amazon_terra_firme", open=[0.4, "babacu_forest"], coast="tropical_coast")
R["Negro-Branco moist forests"] = dict(amz, plain="amazon_terra_firme", dense=[0.97, "amazon_terra_firme"], open=[0.5, "amazon_campinarana"], rock="granite_dome")
R["Rio Negro campinarana"] = dict(amz, plain="amazon_campinarana", dense=[0.97, "amazon_terra_firme"])
R["Southwest Amazon moist forests"] = {"split": {"lat": -8.0, "north": "Southwest Amazon moist forests, Loreto and the upper Juruá", "south": "Southwest Amazon moist forests, Acre, Madre de Dios and the Beni"}}
R["Southwest Amazon moist forests, Loreto and the upper Juruá"] = dict(amz, plain="amazon_terra_firme", high=[[600, "andean_foothill_forest"], [1000, "andean_montane_forest"]])
R["Southwest Amazon moist forests, Acre, Madre de Dios and the Beni"] = dict(amz, plain="amazon_bamboo_forest", high=[[600, "andean_foothill_forest"], [1000, "andean_montane_forest"]])
R["Ucayali moist forests"] = dict(amz, plain="amazon_terra_firme", high=[[600, "andean_foothill_forest"], [1200, "andean_montane_forest"], [2000, "andean_cloud_forest"]])
for name in ("Guianan lowland moist forests", "Guianan piedmont moist forests"):
    R[name] = dict(amz, plain="guiana_shield_forest", rock="granite_dome", coast="tropical_coast", open=[0.35, "guiana_savanna"], high=[[900, "tepui_slope_forest"]])
R["Guianan Highlands moist forests"] = dict(amz, plain="guiana_shield_forest", rock="granite_dome", open=[0.35, "guiana_savanna"], high=[[800, "tepui_slope_forest"], [1600, "tepui_summit"], [1600, "tepui_slope_forest", 0.5]])
R["Pantepui forests & shrublands"] = dict(amz, plain="tepui_slope_forest", rock="tepui_summit", open=[0.4, "guiana_savanna"], high=[[1500, "tepui_summit"], [1500, "tepui_slope_forest", 0.5]])
R["Guianan savanna"] = {"plain": "guiana_savanna", "creek": "llanos_gallery", "swamp": "llanos_estero", "rock": "granite_dome", "farm": "llanos_farm",
                        "dense": [0.55, "guiana_shield_forest"], "high": [[900, "guiana_savanna"], [900, "tepui_slope_forest", 0.55]]}
# várzea and the estuary
varzea = {"plain": "amazon_varzea", "creek": "amazon_river_edge", "swamp": "amazon_aguajal", "farm": "amazon_farm", "mangrove": "atlantic_mangrove", "open": [0.3, "varzea_meadow"]}
for name in ("Iquitos várzea", "Purus várzea", "Monte Alegre várzea", "Gurupa várzea"):
    R[name] = dict(varzea)
R["Gurupa várzea"]["swamp"] = "varzea_meadow"
R["Marajó várzea"] = dict(varzea, plain="estuary_palm_swamp", swamp="varzea_meadow", open=[0.35, "varzea_meadow"], coast="tropical_coast")
R["Orinoco Delta swamp forests"] = {"plain": "estuary_palm_swamp", "creek": "amazon_river_edge", "swamp": "tropical_marsh", "mangrove": "atlantic_mangrove", "coast": "tropical_coast",
                                    "farm": "amazon_farm", "open": [0.3, "tropical_marsh"]}
R["Orinoco wetlands"] = {"plain": "tropical_marsh", "creek": "amazon_river_edge", "swamp": "tropical_marsh", "mangrove": "atlantic_mangrove", "farm": "llanos_farm",
                         "dense": [0.5, "estuary_palm_swamp"]}
R["Guianan freshwater swamp forests"] = {"plain": "estuary_palm_swamp", "creek": "amazon_river_edge", "swamp": "tropical_marsh", "mangrove": "atlantic_mangrove", "coast": "tropical_coast",
                                         "farm": "llanos_farm", "open": [0.35, "tropical_marsh"]}
# the mangroves
R["Amazon-Orinoco-Southern Caribbean mangroves"] = {"plain": "atlantic_mangrove", "swamp": "estuary_palm_swamp", "creek": "amazon_river_edge", "coast": "tropical_coast",
                                                    "farm": "northern_valley_farm", "open": [0.2, "tropical_marsh"]}
R["Southern Atlantic Brazilian mangroves"] = {"plain": "atlantic_mangrove", "swamp": "coastal_lagoon_marsh", "creek": "atlantic_stream", "coast": "restinga",
                                              "farm": "atlantic_mixed_farm", "open": [0.2, "restinga"]}
R["South American Pacific mangroves"] = {"split": {"lat": -1.0, "north": "South American Pacific mangroves, Colombia and Esmeraldas", "south": "South American Pacific mangroves, the Guayas, Tumbes and Piura"}}
# the mangrove is the tidal swamp the land cover shows (swamp and mangrove ground); the dry land between is the region's forest or farmland
pmang = {"swamp": "pacific_mangrove", "mangrove": "pacific_mangrove", "creek": "amazon_river_edge", "coast": "tropical_coast", "farm": "ecuador_coast_farm", "open": [0.3, "tropical_pasture_north"]}
R["South American Pacific mangroves, Colombia and Esmeraldas"] = dict(pmang, plain="choco_rainforest")
R["South American Pacific mangroves, the Guayas, Tumbes and Piura"] = dict(pmang, plain="ecuador_dry_forest", salt="salitral")
R["Bahamian-Antillean mangroves"] = {"plain": "atlantic_mangrove", "coast": "tropical_coast", "open": [0.4, "caribbean_dry_forest"]}
# the Llanos and the northern savannas
R["Llanos"] = {"plain": "llanos_savanna", "creek": "llanos_gallery", "swamp": "llanos_estero", "farm": "llanos_farm", "dense": [0.55, "llanos_dry_forest"]}
R["Apure-Villavicencio dry forests"] = {"plain": "llanos_dry_forest", "creek": "llanos_gallery", "swamp": "llanos_estero", "farm": "llanos_farm", "open": [0.3, "llanos_savanna"],
                                        "high": [[450, "andean_foothill_forest", 0.5]]}
R["Beni savanna"] = {"plain": "moxos_savanna", "creek": "amazon_river_edge", "swamp": "llanos_estero", "farm": "amazon_farm", "dense": [0.55, "palm_forest_island"]}
R["Pantanal"] = {"plain": "pantanal_mosaic", "creek": "tropical_gallery_south", "swamp": "pantanal_baia", "farm": "cerrado_pasture", "dense": [0.55, "palm_forest_island"],
                 "rock": "chapada_rocks"}
# the cerrado and the dry north-east
cer = {"creek": "cerrado_vereda", "swamp": "cerrado_vereda", "rock": "chapada_rocks", "open": [0.1, "campo_limpo"], "dense": [0.6, "cerradao"]}
R["Cerrado"] = {"split": {"lat": -15.5, "north": "Cerrado, Tocantins, Maranhão, Piauí and the Matopiba", "south": "Cerrado, Goiás, Minas, Mato Grosso do Sul and São Paulo"}}
R["Cerrado, Tocantins, Maranhão, Piauí and the Matopiba"] = dict(cer, plain="cerrado", farm="soy_frontier_farm", high=[[1150, "campo_rupestre"]])
R["Cerrado, Goiás, Minas, Mato Grosso do Sul and São Paulo"] = dict(cer, plain="cerrado", farm="cerrado_south_farm", open=[0.1, "cerrado_pasture"], high=[[1150, "campo_rupestre"]])
R["Campos Rupestres montane savanna"] = {"plain": "campo_rupestre", "rock": "campo_rupestre", "creek": "cerrado_vereda", "swamp": "cerrado_vereda", "farm": "cerrado_pasture",
                                         "dense": [0.45, "cerradao"]}
R["Mato Grosso tropical dry forests"] = {"plain": "transition_forest", "creek": "tropical_gallery_south", "swamp": "cerrado_vereda", "farm": "soy_frontier_farm",
                                         "open": [0.3, "cerrado_pasture"], "rock": "chapada_rocks"}
R["Chiquitano dry forests"] = {"plain": "chiquitano_dry_forest", "creek": "tropical_gallery_south", "swamp": "pantanal_baia", "farm": "soy_frontier_farm",
                               "open": [0.3, "cerrado"], "rock": "granite_dome"}
R["Maranhão Babaçu forests"] = {"plain": "babacu_forest", "creek": "cerrado_vereda", "swamp": "tropical_marsh", "farm": "caatinga_farm", "coast": "tropical_coast",
                                "dense": [0.75, "transition_forest"], "mangrove": "atlantic_mangrove"}
R["Caatinga"] = {"plain": "caatinga_scrub", "creek": "caatinga_river", "swamp": "tropical_marsh", "rock": "lajedo", "farm": "caatinga_farm", "coast": "tropical_coast",
                 "sand": "restinga", "dense": [0.45, "caatinga_arborea"], "high": [[800, "caatinga_serra"]]}
R["Caatinga Enclaves moist forests"] = {"plain": "brejo_forest", "creek": "atlantic_stream", "rock": "lajedo", "farm": "atlantic_mixed_farm", "open": [0.35, "caatinga_serra"]}
R["Brazilian Atlantic dry forests"] = {"plain": "atlantic_dry_forest", "creek": "caatinga_river", "rock": "limestone_outcrop", "farm": "caatinga_farm",
                                       "open": [0.25, "caatinga_scrub"]}
# the Atlantic forest
atl = {"creek": "atlantic_stream", "swamp": "coastal_lagoon_marsh", "rock": "granite_dome", "coast": "restinga", "mangrove": "atlantic_mangrove", "sand": "coastal_dunes"}
R["Serra do Mar coastal forests"] = dict(atl, plain="atlantic_rainforest", farm="atlantic_mixed_farm", open=[0.35, "atlantic_pasture"], high=[[950, "atlantic_montane_forest"]])
R["Bahia coastal forests"] = dict(atl, plain="atlantic_rainforest", farm="atlantic_mixed_farm", open=[0.35, "atlantic_pasture"], high=[[900, "atlantic_montane_forest"]])
R["Bahia interior forests"] = dict(atl, plain="atlantic_semideciduous", farm="atlantic_mixed_farm", open=[0.3, "atlantic_pasture"], high=[[1000, "atlantic_montane_forest", 0.5]])
R["Pernambuco coastal forests"] = dict(atl, plain="atlantic_rainforest", farm="cane_country", open=[0.35, "cane_country"])   # WorldCover reads much of the cane as grass
R["Pernambuco interior forests"] = dict(atl, plain="atlantic_semideciduous", farm="cane_country", open=[0.3, "atlantic_pasture"])
R["Alto Paraná Atlantic forests"] = {"split": {"lat": -24.0, "north": "Alto Paraná Atlantic forests, São Paulo and Minas", "south": "Alto Paraná Atlantic forests, Paraná, Misiones and Paraguay"}}
R["Alto Paraná Atlantic forests, São Paulo and Minas"] = dict(atl, plain="atlantic_semideciduous", rock="basalt_rimrock", farm="cane_country", open=[0.3, "atlantic_pasture"],
                                                             high=[[950, "atlantic_montane_forest", 0.4]])
R["Alto Paraná Atlantic forests, Paraná, Misiones and Paraguay"] = dict(atl, plain="atlantic_semideciduous", rock="basalt_rimrock", swamp="chaco_estero", farm="southern_brazil_farm",
                                                                       open=[0.3, "atlantic_pasture"], high=[[600, "araucaria_forest", 0.4]])
R["Araucaria moist forests"] = dict(atl, plain="araucaria_forest", rock="basalt_rimrock", farm="southern_brazil_farm", open=[0.3, "campos_de_cima"])
R["Atlantic Coast restingas"] = {"plain": "restinga", "sand": "coastal_dunes", "swamp": "coastal_lagoon_marsh", "mangrove": "atlantic_mangrove", "coast": "restinga",
                                 "creek": "atlantic_stream", "farm": "atlantic_mixed_farm", "dense": [0.6, "atlantic_rainforest"]}
R["Northeast Brazil restingas"] = {"plain": "restinga", "sand": "coastal_dunes", "swamp": "coastal_lagoon_marsh", "mangrove": "atlantic_mangrove", "coast": "tropical_coast",
                                   "creek": "caatinga_river", "farm": "caatinga_farm"}
# the far north: Caribbean dry belt, valleys, Chocó
cdry = {"creek": "tropical_dry_river", "swamp": "tropical_marsh", "mangrove": "atlantic_mangrove", "coast": "caribbean_dry_coast", "sand": "desert_dunes", "farm": "northern_valley_farm"}
R["Guajira-Barranquilla xeric scrub"] = dict(cdry, plain="caribbean_thornscrub", salt="salitral", dense=[0.5, "caribbean_dry_forest"])
R["Paraguaná xeric scrub"] = dict(cdry, plain="caribbean_thornscrub", salt="salitral", rock="caribbean_thornscrub", dense=[0.5, "caribbean_dry_forest"])
R["Caribbean shrublands"] = dict(cdry, plain="caribbean_thornscrub", salt="salitral", dense=[0.6, "caribbean_dry_forest"])
R["Araya and Paria xeric scrub"] = dict(cdry, plain="caribbean_thornscrub", salt="salitral", dense=[0.45, "caribbean_dry_forest"], high=[[450, "andean_montane_forest", 0.5]])
R["La Costa xeric shrublands"] = dict(cdry, plain="caribbean_thornscrub", dense=[0.45, "caribbean_dry_forest"])
R["Lara-Falcón dry forests"] = dict(cdry, plain="caribbean_dry_forest", open=[0.35, "caribbean_thornscrub"])
R["Maracaibo dry forests"] = dict(cdry, plain="caribbean_dry_forest", open=[0.3, "tropical_pasture_north"])
R["Sinú Valley dry forests"] = dict(cdry, plain="caribbean_dry_forest", coast="tropical_coast", open=[0.35, "tropical_pasture_north"])
R["Magdalena Valley dry forests"] = dict(cdry, plain="caribbean_dry_forest", open=[0.3, "tropical_pasture_north"])
R["Cauca Valley dry forests"] = dict(cdry, plain="caribbean_dry_forest", farm="cauca_cane", open=[0.3, "tropical_pasture_north"])
R["Patía valley dry forests"] = dict(cdry, plain="caribbean_dry_forest", open=[0.3, "tropical_pasture_north"])
R["Trinidad and Tobago dry forest"] = dict(cdry, plain="caribbean_dry_forest", coast="tropical_coast", farm="cane_country", open=[0.25, "tropical_pasture_north"])
R["Trinidad and Tobago moist forest"] = dict(cdry, plain="northern_lowland_rainforest", coast="tropical_coast", farm="cane_country", open=[0.3, "tropical_pasture_north"],
                                             high=[[500, "andean_montane_forest", 0.4]])
R["Cayos Miskitos-San Andrés and Providencia moist forests"] = {"plain": "caribbean_dry_forest", "coast": "tropical_coast", "mangrove": "atlantic_mangrove", "swamp": "tropical_marsh"}
lowl = {"creek": "tropical_dry_river", "swamp": "tropical_marsh", "mangrove": "atlantic_mangrove", "coast": "tropical_coast", "farm": "northern_valley_farm",
        "open": [0.35, "tropical_pasture_north"]}
R["Catatumbo moist forests"] = dict(lowl, plain="northern_lowland_rainforest", high=[[800, "andean_montane_forest", 0.4]])
R["Magdalena-Urabá moist forests"] = dict(lowl, plain="northern_lowland_rainforest")
R["Chocó-Darién moist forests"] = dict(lowl, plain="choco_rainforest", creek="amazon_river_edge", mangrove="pacific_mangrove", open=[0.3, "tropical_pasture_north"],
                                       farm="ecuador_coast_farm", high=[[900, "andean_montane_forest"], [2000, "andean_cloud_forest"], [3300, "paramo"]])
R["Eastern Panamanian montane forests"] = dict(lowl, plain="choco_rainforest", creek="andean_stream", high=[[700, "andean_montane_forest"]])
R["Western Ecuador moist forests"] = dict(lowl, plain="choco_rainforest", creek="amazon_river_edge", mangrove="pacific_mangrove", farm="ecuador_coast_farm",
                                          open=[0.35, "tropical_pasture_north"])
R["Guayaquil flooded grasslands"] = {"plain": "guayas_wetland", "swamp": "guayas_wetland", "creek": "tropical_dry_river", "mangrove": "pacific_mangrove", "farm": "ecuador_coast_farm",
                                     "dense": [0.5, "ecuador_dry_forest"]}
R["Ecuadorian dry forests"] = {"plain": "ecuador_dry_forest", "creek": "tropical_dry_river", "swamp": "guayas_wetland", "mangrove": "pacific_mangrove", "coast": "tropical_coast",
                               "farm": "ecuador_coast_farm", "open": [0.3, "tropical_pasture_north"]}
R["Tumbes-Piura dry forests"] = {"plain": "tumbes_algarrobal", "creek": "tropical_dry_river", "sand": "desert_dunes", "mangrove": "pacific_mangrove", "coast": "pacific_desert_coast",
                                 "farm": "coast_oasis_farm", "dense": [0.5, "ecuador_dry_forest"],
                                 "high": [[1200, "peru_western_slope"], [2400, "andean_valley_scrub"], [3300, "paramo"]]}
# the northern Andes
R["Cordillera Oriental montane forests"] = tropical_andes("andean_foothill_forest", north_andes, open=[0.35, "tropical_pasture_north"])
R["Magdalena Valley montane forests"] = tropical_andes("andean_foothill_forest", north_andes, open=[0.35, "tropical_pasture_north"])
R["Cauca Valley montane forests"] = tropical_andes("andean_foothill_forest", north_andes, open=[0.35, "tropical_pasture_north"])
R["Northwest Andean montane forests"] = tropical_andes("andean_foothill_forest", north_andes, open=[0.35, "tropical_pasture_north"])
R["Eastern Cordillera Real montane forests"] = tropical_andes("andean_foothill_forest", north_andes, open=[0.35, "amazon_pasture"])
R["Venezuelan Andes montane forests"] = tropical_andes("andean_foothill_forest", [[1000, "coffee_country"], [1000, "andean_montane_forest", 0.35], [2000, "andean_highland_pasture"],
                                                      [2000, "andean_cloud_forest", 0.35], [3000, "paramo"]], open=[0.35, "tropical_pasture_north"])
R["Cordillera La Costa montane forests"] = tropical_andes("caribbean_dry_forest", [[700, "coffee_country"], [700, "andean_montane_forest", 0.4], [1500, "andean_cloud_forest", 0.4]],
                                                          coast="tropical_coast", open=[0.35, "tropical_pasture_north"])
R["Santa Marta montane forests"] = tropical_andes("caribbean_dry_forest", [[900, "coffee_country"], [900, "andean_montane_forest", 0.35], [2000, "andean_cloud_forest"], [3100, "paramo"]])
R["Santa Marta páramo"] = tropical_andes("paramo", [[4300, "superparamo"], [4800, "andean_nival"]], dense=[0.5, "ceja_de_montana"])
R["Northern Andean páramo"] = tropical_andes("paramo", [[4250, "superparamo"], [4800, "andean_nival"]], dense=[0.45, "ceja_de_montana"], farm="andean_farm_north")
R["Cordillera de Merida páramo"] = tropical_andes("paramo", [[4200, "superparamo"], [4700, "andean_nival"]], dense=[0.45, "andean_cloud_forest"])
R["Cordillera Central páramo"] = tropical_andes("paramo", [[4300, "superparamo"]], dense=[0.45, "ceja_de_montana"], farm="altiplano_farm")
# the central Andes
cand = {"creek": "andean_quebrada", "swamp": "andean_bog", "ice": "andean_glacier", "farm": "andean_valley_farm"}
R["Peruvian Yungas"] = dict(cand, plain="andean_foothill_forest", creek="andean_stream", open=[0.3, "coffee_country"], high=yungas)
R["Bolivian Yungas"] = dict(cand, plain="andean_foothill_forest", creek="andean_stream", open=[0.3, "coffee_country"], high=yungas)
R["Southern Andean Yungas"] = dict(cand, plain="yungas_piedmont_forest", farm="cane_country", open=[0.3, "chaco_open"],
                                   high=[[700, "andean_montane_forest"], [1700, "sierra_grassland"], [1700, "andean_cloud_forest", 0.4],
                                         [2600, "polylepis_wood", 0.3], [3300, "puna_grassland"], [4500, "high_puna"]])
R["Marañón dry forests"] = dict(cand, plain="maranon_thornscrub", creek="tropical_dry_river", high=[[2200, "andean_valley_scrub"], [3300, "wet_puna"]])
R["Bolivian montane dry forests"] = dict(cand, plain="andean_dry_forest", high=[[2800, "andean_valley_scrub"], [3500, "puna_grassland"], [4500, "high_puna"]])
R["Central Andean wet puna"] = dict(cand, plain="wet_puna", farm="altiplano_farm", dense=[0.3, "polylepis_wood"], high=[[4700, "high_puna"], [5100, "andean_nival"]])
R["Central Andean puna"] = dict(cand, plain="andean_valley_scrub", farm="altiplano_farm", salt="salar", dense=[0.3, "polylepis_wood"],
                                high=[[3300, "puna_grassland"], [3300, "polylepis_wood", 0.3], [4600, "high_puna"], [5100, "andean_nival"]])
R["Central Andean dry puna"] = dict(cand, plain="prepuna_cardonal", farm="altiplano_farm", salt="salar", sand="puna_sand", high=[[3500, "dry_puna"], [4500, "high_puna"], [5200, "andean_nival"]])
R["Atacama desert"] = {"plain": "atacama_desert", "rock": "desert_rock", "salt": "salar", "sand": "desert_dunes", "creek": "atacama_oasis", "coast": "atacama_fog_coast",
                       "swamp": "andean_bog", "farm": "coast_oasis_farm", "high": [[2800, "prepuna_cardonal"], [3500, "dry_puna"], [4500, "high_puna"]]}
R["Sechura desert"] = {"plain": "peru_coastal_desert", "rock": "desert_rock", "salt": "salitral", "sand": "desert_dunes", "creek": "andean_quebrada", "coast": "pacific_desert_coast",
                       "swamp": "coastal_lagoon_marsh", "farm": "coast_oasis_farm", "high": [[1500, "peru_western_slope"], [3000, "andean_valley_scrub"], [3600, "puna_grassland"], [4600, "high_puna"]]}
R["Southern Andean steppe"] = {"plain": "andean_cushion_steppe", "creek": "andean_quebrada", "swamp": "andean_bog", "salt": "salar", "ice": "andean_glacier",
                               "farm": "irrigated_oasis_farm", "high": [[3600, "high_andean_desert"], [4900, "andean_nival"]]}
R["High Monte"] = {"split": {"lat": -30.3, "north": "High Monte, Jujuy to La Rioja", "south": "High Monte, San Juan and Mendoza"}}
hmonte = {"rock": "monte_red_rock", "sand": "monte_dunes", "creek": "andean_quebrada", "salt": "salitral", "swamp": "andean_bog", "farm": "irrigated_oasis_farm"}
R["High Monte, Jujuy to La Rioja"] = dict(hmonte, plain="high_monte", high=[[2000, "prepuna_cardonal"], [3300, "puna_grassland"], [4300, "high_puna"]])
R["High Monte, San Juan and Mendoza"] = dict(hmonte, plain="monte_scrub", rock="monte_scrub", high=[[2200, "andean_cushion_steppe"], [3300, "high_andean_desert"], [4500, "andean_nival"]])
# the Chaco, the Monte and the Espinal
chac = {"creek": "chaco_river", "swamp": "chaco_estero", "salt": "salitral", "farm": "chaco_farm", "sand": "monte_dunes", "open": [0.25, "chaco_open"]}
R["Dry Chaco"] = dict(chac, plain="chaco_thorn_forest", rock="chaco_serrano", high=[[750, "chaco_serrano"], [1450, "sierra_grassland"]])
R["Humid Chaco"] = dict(chac, plain="humid_chaco_parkland", open=[0.15, "caranda_savanna"], dense=[0.6, "humid_chaco_forest"])
R["Low Monte"] = {"split": {"lat": -35.0, "north": "Low Monte, Mendoza, San Juan and San Luis", "south": "Low Monte, the Payunia, La Pampa, Río Negro and Chubut"}}
monte = {"creek": "chaco_river", "salt": "salitral", "sand": "monte_dunes", "swamp": "pampas_banado", "farm": "irrigated_oasis_farm", "rock": "basalt_meseta"}
# north of 35 S the steep ground is the dry ranges of the Precordillera, San Rafael and San Luis (not lava); south of it the Payunia's lava and cinder
# cones, then the basalt rims of Río Negro and Chubut
R["Low Monte, Mendoza, San Juan and San Luis"] = dict(monte, plain="monte_scrub", rock="monte_scrub", high=[[1500, "andean_sclerophyll"], [2200, "andean_cushion_steppe"]])
R["Low Monte, the Payunia, La Pampa, Río Negro and Chubut"] = dict(monte, plain="monte_south", rock="volcanic_lava", creek="patagonian_river", coast="patagonian_coast",
                                                                     dense=[0.15, "caldenal"], high=[[1600, "patagonian_steppe_north"], [2300, "andean_cushion_steppe"]])
R["Espinal"] = {"split": {"lat": -33.0, "north": "Espinal, Entre Ríos, Corrientes and Santa Fe", "south": "Espinal, the caldenal of La Pampa and San Luis"}}
R["Espinal, Entre Ríos, Corrientes and Santa Fe"] = {"plain": "espinal_woodland", "creek": "monte_criollo", "swamp": "chaco_estero", "farm": "pampas_farm", "salt": "salitral",
                                                     "open": [0.08, "pampas_grassland"]}
R["Espinal, the caldenal of La Pampa and San Luis"] = {"plain": "caldenal", "creek": "pampas_creek", "swamp": "pampas_banado", "farm": "pampas_farm", "salt": "salitral",
                                                       "sand": "monte_dunes", "open": [0.05, "pampas_grassland"], "rock": "chaco_serrano", "high": [[800, "chaco_serrano"], [1500, "sierra_grassland"]]}
R["Humid Pampas"] = {"plain": "pampas_grassland", "creek": "pampas_creek", "swamp": "pampas_banado", "farm": "pampas_farm", "salt": "salitral", "coast": "pampas_coast",
                     "sand": "coastal_dunes", "rock": "pampas_sierra", "high": [[400, "pampas_sierra"]]}
R["Paraná flooded savanna"] = {"plain": "delta_islands", "creek": "delta_islands", "swamp": "chaco_estero", "farm": "southern_rice_farm", "open": [0.1, "chaco_estero"]}
R["Southern Cone Mesopotamian savanna"] = {"plain": "mesopotamian_savanna", "creek": "monte_criollo", "swamp": "chaco_estero", "farm": "southern_rice_farm",
                                           "dense": [0.5, "espinal_woodland"]}
R["Uruguayan savanna"] = {"plain": "uruguay_campos", "creek": "monte_criollo", "swamp": "coastal_lagoon_marsh", "farm": "campos_farm", "coast": "pampas_coast",
                          "sand": "coastal_dunes", "rock": "pampas_sierra", "dense": [0.45, "monte_criollo"]}
# Chile and the southern Andes
R["Chilean Matorral"] = {"split": {"lat": -31.5, "north": "Chilean Matorral, the Norte Chico", "south": "Chilean Matorral, central Chile"}}
R["Chilean Matorral, the Norte Chico"] = {"plain": "norte_chico_scrub", "sand": "coastal_dunes", "creek": "andean_quebrada", "coast": "atacama_fog_coast",
                                          "salt": "salitral", "swamp": "andean_bog", "farm": "chile_central_farm", "ice": "andean_glacier",
                                          "high": [[2200, "andean_cushion_steppe"], [3300, "high_andean_desert"], [4500, "andean_nival"]]}
R["Chilean Matorral, central Chile"] = {"plain": "chile_matorral", "dense": [0.5, "maule_forest"], "sand": "coastal_dunes", "creek": "andean_quebrada", "coast": "chile_coast",
                                        "salt": "salitral", "swamp": "coastal_lagoon_marsh", "farm": "chile_central_farm", "ice": "andean_glacier",
                                        "high": [[1400, "andean_sclerophyll"], [2200, "andean_cushion_steppe"], [3300, "high_andean_desert"], [4200, "andean_nival"]]}
R["Valdivian temperate forests"] = {"split": {"lat": -41.5, "north": "Valdivian temperate forests, Maule to Los Lagos", "south": "Valdivian temperate forests, Chiloé, Aysén and the Argentine lakes"}}
vald = {"creek": "valdivian_stream", "swamp": "nadi_bog", "coast": "valdivian_coast", "farm": "south_chile_farm", "ice": "andean_glacier",
        "open": [0.3, "south_chile_farm"], "sand": "coastal_dunes"}
R["Valdivian temperate forests, Maule to Los Lagos"] = dict(vald, plain="valdivian_rainforest",
                                                            high=[[800, "nire_steppe_edge"], [800, "araucaria_lenga_forest", 0.3], [1300, "nire_steppe_edge"], [1300, "lenga_forest", 0.3],
                                                                  [1650, "lenga_krummholz"], [1900, "andean_cushion_steppe"], [2900, "andean_nival"]])
R["Valdivian temperate forests, Chiloé, Aysén and the Argentine lakes"] = dict(vald, plain="north_patagonian_rainforest",
                                                                               high=[[500, "lenga_forest"], [1000, "lenga_krummholz"], [1300, "subantarctic_fellfield"]])
R["Magellanic subpolar forests"] = {"split": {"lon": -73.3, "west": "Magellanic subpolar forests, the channels", "east": "Magellanic subpolar forests, Paine, Magallanes and Tierra del Fuego"}}
R["Magellanic subpolar forests, the channels"] = {"plain": "magellanic_forest", "creek": "valdivian_stream", "swamp": "magellanic_moorland", "coast": "magellanic_coast",
                                                  "ice": "andean_glacier", "open": [0.3, "magellanic_moorland"],
                                                  "high": [[350, "lenga_krummholz"], [650, "subantarctic_fellfield"]]}
R["Magellanic subpolar forests, Paine, Magallanes and Tierra del Fuego"] = {"plain": "lenga_forest", "creek": "beaver_creek", "swamp": "magellanic_moorland", "coast": "magellanic_coast",
                                                                            "ice": "andean_glacier", "farm": "patagonian_valley_farm",
                                                                            "open": [0.3, "nire_steppe_edge"], "dense": [0.85, "magellanic_forest"],
                                                                            "high": [[550, "lenga_krummholz"], [800, "subantarctic_fellfield"]]}
R["Rock and Ice"] = {"plain": "subantarctic_fellfield", "ice": "andean_glacier", "dense": [0.4, "lenga_krummholz"]}
R["Scotia Sea Islands tundra"] = {"plain": "south_georgia_tussock", "ice": "andean_glacier", "high": [[300, "subantarctic_fellfield"]]}
R["Patagonian steppe"] = {"split": {"lat": -46.0, "north": "Patagonian steppe, Neuquén, Río Negro and Chubut", "south": "Patagonian steppe, Santa Cruz, Magallanes and Tierra del Fuego"}}
pat = {"creek": "patagonian_river", "swamp": "patagonian_mallin", "salt": "salitral", "rock": "basalt_meseta", "coast": "patagonian_coast", "farm": "patagonian_valley_farm",
       "sand": "monte_dunes", "dense": [0.2, "nire_steppe_edge"], "ice": "andean_glacier"}
R["Patagonian steppe, Neuquén, Río Negro and Chubut"] = dict(pat, plain="patagonian_steppe_north", high=[[1700, "andean_cushion_steppe"], [2500, "high_andean_desert"]])
R["Patagonian steppe, Santa Cruz, Magallanes and Tierra del Fuego"] = dict(pat, plain="patagonian_steppe_south", high=[[1000, "andean_cushion_steppe"], [1000, "lenga_krummholz", 0.2], [1500, "subantarctic_fellfield"]])
R["Juan Fernández Islands temperate forests"] = {"plain": "juan_fernandez", "rock": "juan_fernandez", "coast": "juan_fernandez"}
R["San Félix-San Ambrosio Islands temperate forests"] = {"plain": "oceanic_islet"}   # the map has no land for it (the islets are under a pixel): listed so the check finds it

LIMITS = {
    "tamarugo": {"north_of": -21.7, "south_of": -19.2, "east_of": -70.1, "west_of": -68.9},
    "copiapoa": {"north_of": -30.6, "south_of": -21.5, "west_of": -69.6},
    "leucostele_cardon": {"north_of": -35.5, "south_of": -17.5, "east_of": -72.0, "west_of": -63.8},
    "stetsonia": {"north_of": -31.5, "south_of": -17.5, "east_of": -67.8, "west_of": -59.0},
    "palo_santo": {"north_of": -25.8, "south_of": -18.0, "east_of": -63.8, "west_of": -58.0},
    "xique_xique": {"north_of": -16.5, "south_of": -2.5, "east_of": -46.0},
    "facheiro": {"north_of": -19.0, "south_of": -2.5, "east_of": -47.0},
    "umbuzeiro": {"north_of": -17.5, "south_of": -2.5, "east_of": -46.5},
    "caatinga_thorn": {"north_of": -20.0, "south_of": -2.5, "east_of": -66.0},   # the Caatinga, and the thorn scrub of the Chiquitanía and the Bolivian valleys
    "frailejon": {"north_of": 0.3},
    "puya_raimondii": {"north_of": -17.6, "south_of": -8.6, "east_of": -78.2, "west_of": -66.8},
    "wax_palm": {"north_of": -8.5, "south_of": 11.0},
    "yareta": {"north_of": -35.5, "south_of": -13.0},
    "polylepis": {"north_of": -33.5, "south_of": 11.0},
    "araucaria": {"north_of": -40.6, "south_of": -37.3, "east_of": -73.6, "west_of": -70.2},
    "alerce": {"north_of": -43.6, "south_of": -39.8, "west_of": -71.4},
    "ulmo": {"north_of": -43.5, "south_of": -37.5},
    "arrayan": {"south_of": -32.5},
    "lenga": {"south_of": -35.5},
    "nire": {"south_of": -36.3},
    "coihue": {"south_of": -34.5},
    "parana_pine": {"north_of": -30.5, "south_of": -19.5, "east_of": -56.0, "west_of": -43.5},
    "jequitiba": {"north_of": -30.0, "south_of": -6.5, "east_of": -56.0},
    "brazil_nut": {"north_of": -14.0, "south_of": 8.5, "east_of": -73.5},
    "red_mangrove": {"north_of": -27.6},
    "mangrove": {"north_of": -28.6},
    "coconut_palm": {"north_of": -24.0},
    "royal_palm": {"north_of": 0.0},
    "moriche_palm": {"north_of": -21.5},
    "ombu": {"north_of": -39.0, "south_of": -24.0, "east_of": -66.0},
    "animita": {"south_of": -17.5, "west_of": -53.6},
    "apacheta": {"north_of": -35.0, "south_of": 1.0},
    "calafate": {"west_of": -62.5},   # none of the steppe's calafate, neneo or quilembay in the Falklands: there the diddle-dee and fachine heath is the mata negra's
    "neneo": {"west_of": -62.5},
    "chuquiraga": {"west_of": -62.5},
}

ONE_IN_HA = {"animita": 30.0, "apacheta": 30.0}
for stand in S.values():
    count, kinds = stand["thing"][0], stand["thing"][1]
    for kind, ha in ONE_IN_HA.items():
        if kind in kinds:
            others = sum(v for k, v in kinds.items() if k != kind)
            if others == 0:   # the shrine is all there is: one to so many hectares
                stand["thing"][0] = round(1.0 / ha, 4)
            else:
                kinds[kind] = round(others / (count * ha - 1.0), 4)   # count * share / (others + share) = 1 / ha

ABOUT = open(os.path.join(HERE, 'about.txt')).read().strip()
data = {"format": 1, "about": ABOUT}
data["layers"] = NA["layers"]
tell = dict(NA["telling"])
tell["about"] = NA["telling"]["about"].replace(
    "ice: the surface is ice, or at least this share of the ground is under snow and ice the year round.",
    "ice: the surface is ice, or at least this share of the ground is under snow and ice the year round (the Andes' glaciers, the Patagonian ice fields, South Georgia).") + \
    " high_not: kinds of ground that the high steps under high_not_under_m do not change: here a bog or a marsh keeps its own stand at every height (the páramo's and the puna's bogs are told by their own region's swamp stand, so a step never turns a bofedal into dry puna)."
tell["high_not"] = ["swamp"]
tell["high_not_under_m"] = 7000
data["telling"] = tell
data["floors"] = {"about": "A stand's `floor` is the fine detail painted into its ground near the eye (backdrop.gdshader): [kind, how strongly 0 to 1, the colour of its things]. Kinds: sand (wind ripples and a few dark bits), clay (cracked into plates), salt (a crust in wide polygons with pale rims), litter (leaves, bark and sticks), grit (small stones), grass (short tufts), crop (stubble in drill rows), mud (standing water and peg roots), rock (jointed sheets), snow (wind-packed snow in low ridges, with blue shadows), moss (a soft mat of moss and lichen in cushions), lava (smooth lava: billows with a silver sheen, ropes and dark cracks), clinker (rubble lava: sharp blocks and cinders of the colour, close packed), needles (conifer forest: a rusty mat of fallen needles, twigs, a few cones), leaves (broadleaf forest: fallen leaves of many colours, brown, tan, rust and yellow, with sticks), jungle (tropical forest: big fallen leaves, brown and dark with a few fresh ones, and sticks). A forest floor (litter, needles, leaves, jungle) also gives far ground its leaves' colour. Jim, 2026-12-10: \"need dropped leaves as ground texture, like you did with the pebbles. use the right version of this everywhere in the world it applies\".  Jim, 2026-12-06: 'paint more fine texture detail into the terrain, region appropriate and critic checked'."}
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
