"""Writes Africa's what-grows-where table (game/data/maps/africa/country.json): run python3 make.py, then
check_country.py on the pack folder. Written by a helper on South America's pattern, 2026-12-10; the reasoning
is in about.txt and in each stand's about."""
import json
import os
HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, '..', '..', '..', 'game', 'data', 'maps')
OUT = os.path.join(GAME, 'africa', 'country.json')
NA = json.load(open(os.path.join(GAME, 'north_america', 'country.json')))
S = {}
def st(name, creeks, about, tree, shrub, ground, thing, floor, stones=None):
    d = {"creeks": creeks, "about": about, "tree": tree, "shrub": shrub, "ground": ground, "thing": thing}
    if stones: d["stones"] = stones
    d["floor"] = floor
    assert name not in S, name
    S[name] = d
E = [0, {}]
REG = "5e4a3a"        # the Sahara's varnished gravel
ERG = "d8a46a"        # its sand
LATERITE = "9a4a2a"
KALAHARI = "c0663a"
BASALT = "3a3634"
GREY = "8e8a82"

# ---------------- the Sahara ----------------
st("sahara_reg", "dry", "Reg and hamada, the Sahara's gravel and stone plains: dead flat ground of dark, sun-varnished pebbles and flat stones, pale chert and quartz between, hour after hour with no plant taller than a tuft; a tussock of desert panicum or a cushion of Cornulaca in a shallow hollow now and then, a lone wadi acacia a landmark for a day, cairns and oil-drum markers along the piste.",
   [20, {"umbrella_thorn": 1}, 0.0005],
   E,
   [50, {"desert_panicum": 1, "cornulaca": 1}, 0.0],
   [6, {"varnished_boulders": 3, "quartz_blow": 0.6, "sandstone_buff_rock": 1, "road_marker": 1}], ["grit", 0.9, "4e3e30"], [0.6, REG])
st("libyan_reg", "dry", "The hyperarid heart of the eastern Sahara (the Libyan Desert, the Selima sand sheet, the Gilf Kebir plain, the Ténéré's regs, the Tanezrouft): gravel and sand sheet flat to the horizon, where years pass between rains and nothing grows at all but in the odd hollow a dead tuft; the piste is marked by cairns and drums.",
   E, E,
   [12, {"desert_panicum": 1, "cornulaca": 1}, 0.0],
   [4, {"varnished_boulders": 3, "quartz_blow": 1, "sandstone_buff_rock": 0.6, "road_marker": 1}], ["grit", 0.9, "6a5240"], [0.5, "6e5642"])
st("north_saharan_reg", "dry", "The northern Sahara's hamadas and regs (the Tademaït, the Tinrhert, the Hamada du Draa, the Libyan hamadas): pale limestone and chert pavements and gravel, a scatter of low grey chenopod bushes (Anabasis, Haloxylon: shown by Cornulaca) and tufts of desert panicum and drinn in every shallow fold, a wadi acacia in the bigger ones.",
   [20, {"umbrella_thorn": 1}, 0.001],
   E,
   [300, {"cornulaca": 3, "desert_panicum": 2, "dry_grass": 1}, 0.0],
   [8, {"limestone_pavement": 1.5, "varnished_boulders": 2, "quartz_blow": 0.5, "sandstone_buff_rock": 1, "road_marker": 1}], ["grit", 0.9, "8a7058"], [0.55, "7a6450"])
st("sahara_erg", "dry", "An erg, a sand sea of the Sahara (the Grand Ergs, Erg Chech, Murzuq and Ubari, the Great Sand Sea, the Ténéré, the Majâbat): dune after dune of clean orange and gold sand, and nothing on it; a tuft of drinn (Stipagrostis pungens, shown by the dune grass) or a Cornulaca cushion at a dune's foot, the odd drum marking the piste round it.",
   E, E,
   [50, {"dune_grass": 2, "cornulaca": 1}, 0.0],
   [0.05, {"road_marker": 1}], ["sand", 1.0, ERG])
st("sahara_sand_sheet", "dry", "Sand sheets and low dunes of the Sahara's edge (the northern ergs' skirts, the Sahelo-Saharan sands of Mauritania, Mali and Chad): rippled sand with tufts of drinn and desert panicum and grey Cornulaca hummocks spaced far apart, more of them after a wet year.",
   [20, {"umbrella_thorn": 2, "balanites": 1}, 0.002],
   [20, {"cornulaca": 1}, 0.0],
   [500, {"dune_grass": 2, "desert_panicum": 2, "cornulaca": 1.5}, 0.0],
   [0.2, {"road_marker": 1}], ["sand", 1.0, "d0a070"])
st("hyperarid_wadi", "dry", "A wadi of the hyperarid Sahara: a shallow sandy bed winding between gravel banks, dry for years at a time; a few wadi acacias (Vachellia tortilis raddiana) and athel tamarisks strung along it far apart, many of them dead, tussocks of desert panicum in the bed.",
   [40, {"umbrella_thorn": 3, "tamarisk": 1, "dead_tree": 0.4}, 0.008],
   [40, {"cornulaca": 1}, 0.01],
   [500, {"desert_panicum": 3, "dry_grass": 1}, 0.0],
   [4, {"log_arid": 1, "varnished_boulders": 2}], ["sand", 0.8, "c49a6a"], [0.3, REG])
st("sahara_wadi", "dry", "A wadi of the northern and southern Sahara and its mountains: the only place the desert has trees, a single line of flat-topped wadi acacias and desert dates down the sandy bed, athel tamarisks where the water is salty, doum palms in the south (the Aïr, the Tibesti, the Ennedi, Upper Egypt), Panicum tussocks and Cornulaca in the sand, flood debris caught round the trunks.",
   [80, {"doum_palm": 0.6, "umbrella_thorn": 4, "tamarisk": 2, "balanites": 1, "dead_tree": 0.3}, 0.02],
   [120, {"cornulaca": 1.5, "boscia_shrub": 1}, 0.03],
   [5000, {"desert_panicum": 4, "dry_grass": 1.5, "cornulaca": 0.5}, 0.0],
   [8, {"log_arid": 2, "varnished_boulders": 2, "sandstone_buff_rock": 0.6}], ["sand", 0.8, "c09468"], [0.3, REG])
st("guelta_wadi", "some", "A mountain wadi of the Saharan massifs with water near the surface (the gueltas of the Tassili, the Hoggar, the Aïr, the Ennedi and the Tibesti): wadi acacias, desert dates and tamarisks in a ribbon, doum palms and a few feral date palms at the pools, reeds and bulrush at the water, Panicum on the sand banks.",
   [200, {"doum_palm": 1.5, "date_palm": 0.6, "umbrella_thorn": 3, "tamarisk": 2, "balanites": 1}, 0.04],
   [200, {"boscia_shrub": 1, "cornulaca": 1}, 0.04],
   [6000, {"desert_panicum": 3, "reeds": 1.5, "cattail": 0.6, "dry_grass": 1}, 0.05],
   [30, {"sandstone_rock": 2, "granite_boulder": 1, "log_arid": 1.5, "basalt_rock": 0.6}], ["sand", 0.7, "b89468"], [0.35, "6e5644"])
st("sahara_oasis", "dry", "An oasis palm grove of the Sahara and its edges (the Tafilalt and the Draa, the Saoura, the Mzab and the Souf, Djanet, Kufra, Siwa, the Kharga and Dakhla, Bilma and Fachi, Atar and Chinguetti): a dense wood of tall date palms over little walled plots of alfalfa, barley and vegetables, athel tamarisk windbreaks against the sand, reeds in the drains; the desert begins at the last wall.",
   [450, {"date_palm": 10, "tamarisk": 0.6}],
   [200, {"date_palm": 1, "tamarisk": 0.5}, 0.05],
   [24000, {"hay_meadow": 3, "wheat": 2, "reeds": 1, "green_tussock": 1}, 0.3],
   [2, {"log_arid": 1}], ["sand", 0.6, "b08a5a"])
st("oasis_farm", "dry", "Irrigated farmland in the desert: oasis gardens and the new centre-pivot fields of Kufra, the New Valley, the Souf and the Saoura, wheat and barley and alfalfa under date palms and tamarisk windbreaks, sand blowing in at the edges.",
   [60, {"date_palm": 6, "tamarisk": 0.6}, 0.12],
   [40, {"tamarisk": 1}, 0.03],
   [36000, {"wheat": 3, "hay_meadow": 3, "green_tussock": 0.3}, 0.5],
   [1, {"road_marker": 1}], ["crop", 0.8, "b09060"])
st("sahara_salt", "dry", "A chott, sebkha or salt plain (the Chott el Djerid and Melrhir, the Qattara and Siwa depressions, the sebkhas of Mauritania and the Fezzan, the Danakil's salt plain and Lake Assal): a white or grey salt crust over mud, dead flat, crossed on a causeway; round its edges samphire, salt bushes (Atriplex halimus, shown by the saltbush) and tamarisks on hummocks of blown sand.",
   [8, {"tamarisk": 1}, 0.0],
   [150, {"saltbush": 2, "tamarisk": 0.4}, 0.02],
   [1500, {"samphire": 3, "dry_grass": 0.5}, 0.02],
   [1, {"road_marker": 1}], ["salt", 0.9, "e6ddcc"])
st("saharan_sandstone_massif", "dry", "The sandstone plateaus and canyons of the Saharan massifs (the Tassili n'Ajjer, the Acacus, the Ennedi, the Adrar and Tagant of Mauritania, the Gilf Kebir, the Tibesti's skirts): pink, ochre and black-varnished sandstone in towers, arches and ledges, sand banked against the cliffs, the plateau tops bare stone; an acacia in a crack.",
   [10, {"umbrella_thorn": 2, "balanites": 0.5}, 0.002],
   [10, {"cornulaca": 1}, 0.0],
   [100, {"desert_panicum": 1, "dry_grass": 1}, 0.0],
   [90, {"sandstone_red_rock": 3, "sandstone_buff_rock": 2, "sandstone_red_ledge": 1.5, "sandstone_buff_ledge": 1, "varnished_boulders": 2, "talus": 1}], ["rock", 0.8, "7a4a34"], [0.55, "6a4636"])
st("saharan_crystalline_massif", "dry", "The granite and volcanic massifs of the central Sahara (the Hoggar and its Atakor, the Aïr, the Adrar des Ifoghas, the Tibesti's volcanoes, the Jebel Uweinat, the Haruj): dark basalt plateaus and organ-pipe plugs, pink and grey granite domes and boulder heaps, black gravel, and the black sandstone of the tassilis that ring them; no plant on the open ground.",
   [10, {"umbrella_thorn": 2}, 0.001],
   [10, {"cornulaca": 1}, 0.0],
   [80, {"desert_panicum": 1, "dry_grass": 1}, 0.0],
   [100, {"basalt_rock": 2.5, "basalt_heap": 1, "granite_red_boulder": 1.5, "granite_boulder": 1.5, "granite_red_tor": 0.6, "sandstone_rock": 1, "sandstone_red_ledge": 0.6, "varnished_boulders": 2, "talus": 1.5}], ["grit", 0.9, "3e3430"], [0.6, "4a3e36"])
st("saharan_high_massif", "dry", "The tops of the Saharan massifs above about 1800 m (the Hoggar's Atakor, the Tibesti's Emi Koussi and Toussidé, the Aïr's Bagzane, Jebel Marra's crater): frost-shattered basalt and phonolite, cinder cones and lava, a few grey cushions and tufts and the relict Saharan olive (Olea laperrinei, the olive) and Saharan cypress (no picture) in the gullies; snow some winters.",
   [6, {"olive": 1, "umbrella_thorn": 0.6}, 0.0],
   [40, {"cornulaca": 2}, 0.0],
   [250, {"dry_grass": 2, "desert_panicum": 1}, 0.0],
   [140, {"basalt_rock": 3, "lava_aa": 1.5, "basalt_heap": 1.5, "talus": 2, "varnished_boulders": 1}], ["clinker", 0.6, "3a3230"], [0.65, "3e3632"])
st("saharan_atlantic_desert", "dry", "The Atlantic desert of Western Sahara and Mauritania: flat gravel and sand plains a few km from a fog-cooled sea, with a little more life than the inland desert: low salt bushes, Cornulaca and grey Euphorbia cushions (shown by Cornulaca), tufts of drinn, and nothing taller.",
   E,
   [40, {"cornulaca": 2, "saltbush": 1}, 0.0],
   [500, {"cornulaca": 2, "dune_grass": 1, "dry_grass": 1}, 0.0],
   [4, {"varnished_boulders": 1, "limestone_pavement": 1, "road_marker": 1}], ["grit", 0.8, "a08868"], [0.4, "8a7660"])
st("saharan_coast", "dry", "The Saharan shore of the Atlantic (the Banc d'Arguin, the coast road from Dakhla to Nouakchott): pale beach and low dunes, salt flats behind, cordgrass (Spartina) and samphire on the mud at the lagoons, driftwood and whale bones along the tide line, nothing else.",
   E,
   [30, {"saltbush": 1, "cornulaca": 1}, 0.0],
   [2500, {"samphire": 2, "cordgrass": 1, "dune_grass": 1}, 0.0],
   [3, {"driftwood": 2, "varnished_boulders": 0.3}], ["sand", 1.0, "d8c4a0"])

# ---------------- the deserts of the Red Sea, the Horn and Arabia ----------------
st("red_sea_desert", "dry", "The deserts of the Red Sea and of Arabia (Egypt's Eastern Desert, the Nubian Desert, the Hijaz and Nejd, the Empty Quarter's edges, the Hadramawt, the Afar coast): dark granite and schist mountains and gravel fans, bare sand plains and black lava fields; a tuft or a dwarf shrub in the hollows, an acacia in the larger wadis, and the rest bare.",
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
st("middle_east_steppe", "dry", "The steppe and semi-desert of the Middle East, Iraq, western Iran and inner Arabia (the Syrian steppe, the Jazira, the Zagros foothills, the Nejd): grey, close-grazed bunchgrass and wormwood with thorny cushions (shown by dry grass, the Karoo bush and Cornulaca), bare stony ground between, black basalt in the Harrat; a lone acacia or ghaf in the Arabian wadis and a wild pistachio (shown by the cork oak) on the Syrian ridges; snow some winters in the north.",
   [10, {"umbrella_thorn": 2, "cork_oak": 0.5, "tamarisk": 0.5}, 0.0],
   [200, {"karoo_bush": 2, "cornulaca": 1}, 0.03],
   [12000, {"dry_grass": 4, "karoo_bush": 1, "green_tussock": 0.5}, 0.05],
   [12, {"basalt_rock": 1, "limestone_pavement": 1, "varnished_boulders": 1, "ant_mound": 0.3}], ["grit", 0.8, "9a8a6a"], [0.35, "7a6e5c"])
st("middle_east_woodland", "some", "Oak and pine woodland of the Levant's and the Zagros' mountains and of the Taurus: evergreen and Persian oaks (shown by the cork oak), Aleppo and Turkish pine (the Aleppo pine) and Grecian juniper (the African juniper), wild olive and carob, open and grazed, terraces and olive groves below.",
   [320, {"cork_oak": 5, "aleppo_pine": 2, "olive": 1.5, "african_juniper": 1}, 0.05],
   [500, {"cork_oak": 1, "karoo_bush": 0.6}, 0.06],
   [12000, {"dry_grass": 3, "green_tussock": 1.5}, 0.15],
   [24, {"limestone_pavement": 1.5, "limestone_karren": 1, "log_dry": 1}], ["leaves", 0.6, "7a6248"], [0.25, "8a8070"])
st("middle_east_farm", "some", "Farmland of the Fertile Crescent, Mesopotamia and the Zagros valleys: winter wheat and barley to the horizon, cotton and maize under irrigation on the Euphrates and the Tigris, date-palm groves along the rivers of southern Iraq and the Gulf, olive groves in the Levant, the Syrian west and the Jazira's edge, poplar windbreaks (shown by the willow).",
   [40, {"date_palm": 3, "olive": 2, "river_willow": 1.5, "eucalyptus": 0.5}, 0.03],
   [20, {"tamarisk": 1}, 0.02],
   [42000, {"wheat": 6, "cotton": 0.8, "corn": 0.8, "hay_meadow": 0.8}, 0.7],
   [1, {"log_dry": 0.5}], ["crop", 1.0, "a8905c"])
st("mesopotamian_marsh", "wet", "The marshes of the desert: the reed beds of Mesopotamia and the lower Nile, the lakes of the Saharan oases (Ounianga, the Ubari lakes, Siwa's and the Fayum's shores): giant reed and Phragmites walls, cattail, date palms and tamarisk on the levees, mud.",
   [40, {"date_palm": 3, "tamarisk": 2, "river_willow": 1}, 0.03],
   [100, {"tamarisk": 1}, 0.05],
   [30000, {"reeds": 5, "cattail": 2, "green_tussock": 1}, 0.5],
   [2, {"log_river": 1}], ["mud", 0.9, "4a4034"])
st("red_sea_mangrove", "wet", "Mangrove of the dry coasts (the Red Sea, the Gulf of Aden, the Gulf, and the relict stand at the Banc d'Arguin): low grey mangroves (Avicennia marina) in a thin fringe on the coral-sand mud of the bays and creek mouths, a few stilt-rooted Rhizophora, bare salt flats behind.",
   [500, {"mangrove": 6, "red_mangrove": 0.5}, 0.2],
   [100, {"mangrove": 1}, 0.05],
   [800, {"samphire": 2}, 0.05],
   [4, {"driftwood": 1}], ["mud", 1.0, "6a6052"])
st("red_sea_coast", "dry", "The shores of the Red Sea, the Gulf of Aden and Arabia: coral-sand beaches and raised reef limestone, salt flats and low dunes, a few doum palms and Salvadora bushes, samphire and salt bushes on the flats, driftwood and fishing boats drawn up.",
   [10, {"doum_palm": 2, "umbrella_thorn": 1}, 0.002],
   [80, {"saltbush": 2, "boscia_shrub": 1}, 0.02],
   [600, {"samphire": 2, "dune_grass": 1, "cordgrass": 0.5}, 0.02],
   [6, {"driftwood": 2, "limestone_karren": 1}], ["sand", 1.0, "dccaa8"])
st("danakil_lava", "dry", "The Afar and the Danakil: black basalt flows and cinder cones of the rift, shattered lava pavements and fissures, ash, salt plains and sulphur; it is among the hottest places on earth and nothing grows on the lava.",
   E, E,
   [30, {"dry_grass": 1}, 0.0],
   [160, {"lava_aa": 4, "basalt_rock": 3, "basalt_heap": 2, "talus": 0.6}], ["clinker", 0.9, "2e2826"], [0.7, "2e2a28"])
st("afar_scrub", "dry", "The Afar lowlands and the Awash valley and the dry coast of Djibouti and Eritrea: thin thorn scrub of wadi acacia and Prosopis (shown by the umbrella thorn), doum palms and Salvadora along the river courses, grey Commiphora on the stony slopes, short dry grass grazed to the ground, black lava and red rift scarps.",
   [80, {"umbrella_thorn": 4, "doum_palm": 1, "balanites": 1}, 0.02],
   [300, {"commiphora": 2, "boscia_shrub": 1.5, "gum_arabic": 1}, 0.05],
   [6000, {"dry_grass": 3, "sahel_grass": 1, "desert_panicum": 1}, 0.05],
   [24, {"basalt_rock": 2, "lava_aa": 1, "varnished_boulders": 1, "termite_cathedral_red": 0.2}], ["grit", 0.8, "6a5a4a"], [0.4, "4a403a"])

# ---------------- the Sahel ----------------
st("sahel_north", "dry", "The northern Sahel, the Sahara's edge (Mauritania's Hodh, the Azawad, the Tamesna, northern Chad and Kordofan): red-brown and pale sand under a thin cram-cram sward, straw-gold most of the year, with wadi acacias, desert dates and gum arabic trees spaced 50 m and more apart, Boscia bushes, Panicum tussocks on the dunes.",
   [200, {"balanites": 4, "umbrella_thorn": 4, "gum_arabic": 2}, 0.004],
   [300, {"boscia_shrub": 5, "gum_arabic": 1}, 0.03],
   [16000, {"sahel_grass": 6, "desert_panicum": 2, "dry_grass": 1}, 0.05],
   [3, {"termite_small": 0.6, "log_arid": 1, "road_marker": 0.5}], ["sand", 0.8, "c49060"])
st("sahel_south", "dry", "The Sahel proper (the Ferlo, central Mali and Niger, Kanem and Ouaddaï, Darfur and Kordofan, the Butana): open thorn savanna on red sand, about a dozen small trees to the hectare (desert dates, gum arabic, wadi acacias, a Faidherbia standing green in the dry season, a baobab now and then near a village), scruffy evergreen Boscia bushes the commonest woody plant, Commiphora; a knee-high green carpet in the rains, straw and bare red ground the rest of the year.",
   [320, {"balanites": 3, "gum_arabic": 3, "umbrella_thorn": 2.5, "faidherbia": 0.5, "baobab": 0.25}, 0.035],
   [500, {"boscia_shrub": 5, "commiphora": 1, "gum_arabic": 1}, 0.04],
   [24000, {"sahel_grass": 7, "dry_grass": 2, "desert_panicum": 0.6}, 0.05],
   [4, {"termite_small": 1, "log_arid": 1, "granary": 0.1}], ["sand", 0.7, "b8784a"])
st("sahel_dunes", "dry", "The old fixed dunes of the Sahel (the qoz of Kordofan and Darfur, the dune ridges of Senegal, Mauritania and Niger): rolling pale sand under cram-cram and drinn, scattered gum arabic and desert dates, Boscia and Leptadenia bushes, the dune crests blowing.",
   [150, {"gum_arabic": 3, "balanites": 3, "umbrella_thorn": 1}, 0.015],
   [250, {"boscia_shrub": 4, "cornulaca": 1}, 0.03],
   [14000, {"sahel_grass": 5, "dune_grass": 1.5, "desert_panicum": 2}, 0.05],
   [1, {"log_arid": 1, "road_marker": 0.3}], ["sand", 1.0, "d0a070"])
st("sahel_farm", "dry", "Farms of the Sahel: fields of pearl millet (and sorghum on the heavier soils) taller than a man in the rains, stubble and bare sand the rest of the year, cowpea and groundnut between (no pictures); the desert dates, gum arabic trees, baobabs and Faidherbias of the old bush left standing in the fields; mud granaries under straw hats at every village.",
   [200, {"faidherbia": 2.5, "balanites": 2, "gum_arabic": 1.5, "baobab": 0.6}, 0.03],
   [200, {"boscia_shrub": 3, "gum_arabic": 1}, 0.03],
   [40000, {"pearl_millet": 6, "sorghum": 2, "sahel_grass": 1}, 0.6],
   [2, {"granary": 1, "termite_small": 1, "log_arid": 0.5}], ["crop", 0.8, "b8845a"])
st("sahel_river", "some", "A river course, pond (mare) or flood flat of the Sahel: Acacia nilotica and Acacia seyal (shown by the gum arabic and umbrella thorn), doum palms, desert dates, Faidherbia and a big tamarind or two, reed and cattail (Typha, which has choked the Senegal) in the water, rice and sorghum on the falling flood.",
   [260, {"doum_palm": 2.5, "gum_arabic": 2, "umbrella_thorn": 1.5, "faidherbia": 1.5, "balanites": 1, "tropical_dry_tree": 0.6}, 0.08],
   [300, {"boscia_shrub": 2, "gum_arabic": 1}, 0.05],
   [20000, {"sahel_grass": 3, "reeds": 1.5, "cattail": 1, "green_tussock": 1.5}, 0.2],
   [4, {"log_arid": 1.5, "termite_small": 0.5}], ["mud", 0.6, "6a5040"])
st("sahel_rock", "dry", "The rocky hills and escarpments of the Sahel (the Bandiagara cliffs and the Hombori towers, the Gourma, the Adrar and Tagant edges, the laterite-capped buttes of Burkina and Niger): red sandstone towers and ledges, black laterite caps, granite domes, with Commiphora, gum arabic and candelabra-less thorn scrub in the cracks.",
   [40, {"gum_arabic": 2, "balanites": 1, "baobab": 0.4}, 0.01],
   [200, {"commiphora": 2, "boscia_shrub": 2}, 0.03],
   [4000, {"sahel_grass": 3, "dry_grass": 2}, 0.05],
   [120, {"sandstone_red_rock": 3, "sandstone_red_ledge": 1.5, "laterite_block": 2, "granite_boulder": 1, "talus": 1}], ["rock", 0.8, "7a4430"], [0.5, "6a4434"])

# ---------------- the Sudan and Guinea savannas ----------------
st("sudan_woodland", "some", "Sudanian woodland (southern Mali and Burkina, northern Ghana, Togo, Benin and Nigeria, the Chari and the Central African north): an open woodland of broad-leaved trees 10-20 m high, shea and néré, Isoberlinia doka, Daniellia and Anogeissus (the Guinea woodland tree), Combretum, Terminalia, Pterocarpus and kapok-like Bombax (the dry tropical tree), a baobab and a sausage tree here and there, over tall Andropogon grass that burns black every dry season; tall termite cathedrals in the grass.",
   [380, {"guinea_woodland": 3, "shea": 3, "nere": 1, "tropical_dry_tree": 2.5, "baobab": 0.15, "balanites": 0.4, "kigelia": 0.1}],
   [700, {"tropical_dry_tree": 2, "boscia_shrub": 1, "gum_arabic": 0.6}, 0.05],
   [24000, {"gamba_grass": 3, "dry_grass": 2, "sahel_grass": 1.5, "green_tussock": 1}],
   [8, {"termite_cathedral": 1.5, "termite_cathedral_red": 0.6, "termite_small": 1, "log_savanna": 1, "laterite_block": 1}], ["grass", 0.8, "a88a58"])
st("sudan_parkland", "some", "The farmed parkland of the Sudan savanna: shea trees and néré kept standing over fallows and old fields, about thirty to fifty to the hectare, with Faidherbia, baobabs and tamarinds (the dry tropical tree) round the villages, Andropogon and cram-cram grass and stubble between; termite mounds, laterite gravel and mud granaries.",
   [300, {"shea": 5, "nere": 2, "faidherbia": 1.2, "baobab": 0.5, "balanites": 0.6, "tropical_dry_tree": 1}, 0.06],
   [300, {"boscia_shrub": 1.5, "tropical_dry_tree": 1, "gum_arabic": 0.5}, 0.04],
   [30000, {"gamba_grass": 2, "sahel_grass": 2, "dry_grass": 2, "sorghum": 0.4}, 0.2],
   [5, {"termite_cathedral": 1, "termite_small": 1, "laterite_block": 0.6, "log_savanna": 0.4, "granary": 0.2}], ["grass", 0.7, "a8784a"])
st("sudan_farm", "some", "Farms of the Sudan and northern Guinea savannas: sorghum and pearl millet higher than a man, maize, cotton and groundnuts, yam mounds and cassava on the wetter side, the shea and néré trees of the old woodland left in the fields with Faidherbia and baobabs; granaries and round thatched huts by every compound.",
   [250, {"shea": 4, "nere": 2, "faidherbia": 1.5, "baobab": 0.6, "balanites": 0.4}, 0.06],
   [100, {"boscia_shrub": 1, "tropical_dry_tree": 1}, 0.03],
   [42000, {"sorghum": 4, "pearl_millet": 3, "corn": 1.5, "cotton": 1.2, "cassava": 0.5}, 0.6],
   [2, {"granary": 1, "termite_small": 0.6, "termite_cathedral": 0.3}], ["crop", 0.8, "a8744a"])
st("east_sudan_woodland", "some", "The East Sudanian savanna (the Central African Republic's north, southern Chad, South Sudan, the lowlands of western Ethiopia and northern Uganda): Combretum, Terminalia and Anogeissus woodland (the dry tropical tree and the Guinea woodland tree) with Acacia seyal and A. polyacantha (the gum arabic tree), Borassus palms in the low ground (shown by the doum palm), shea in the south, tall grass burnt every year, red-earth termite cathedrals.",
   [340, {"tropical_dry_tree": 3, "guinea_woodland": 2, "gum_arabic": 1.5, "shea": 1, "balanites": 0.6, "doum_palm": 0.4, "baobab": 0.1, "kigelia": 0.1}],
   [700, {"tropical_dry_tree": 2, "gum_arabic": 1, "boscia_shrub": 0.6}, 0.05],
   [24000, {"gamba_grass": 3, "dry_grass": 2, "elephant_grass": 0.4, "green_tussock": 1}],
   [8, {"termite_cathedral_red": 1.5, "termite_small": 1, "log_savanna": 1.2, "laterite_block": 0.4}], ["grass", 0.8, "9a7448"])
st("east_sudan_farm", "some", "Farms of the East Sudanian belt (southern Chad, the Nuba Mountains, South Sudan's Equatoria, western Ethiopia, northern Uganda): sorghum before all else, groundnuts, sesame and maize, cassava further south, cotton in places; the shea, gum and Borassus trees of the bush left in the fields; round thatched huts and granaries.",
   [150, {"shea": 2, "gum_arabic": 2, "doum_palm": 1, "balanites": 1, "tropical_dry_tree": 1}, 0.05],
   [100, {"tropical_dry_tree": 1, "boscia_shrub": 0.6}, 0.03],
   [42000, {"sorghum": 6, "corn": 1.5, "cassava": 1, "cotton": 0.6, "pearl_millet": 0.6}, 0.6],
   [2, {"granary": 1, "termite_cathedral_red": 0.4}], ["crop", 0.8, "9a6e48"])
st("savanna_gallery", "some", "A gallery forest of the West African and Sudanian savannas: a ribbon of tall evergreen trees down every stream (African mahogany, Cola, Diospyros and figs, shown by the rain forest canopy and the dry tropical tree), kapok, sausage trees and Borassus palms (shown by the doum palm), oil palms in the south, elephant grass and reeds at the water.",
   [360, {"rainforest_canopy": 2.5, "tropical_dry_tree": 3, "kigelia": 0.6, "doum_palm": 0.6, "ceiba": 0.2, "oil_palm": 0.4}, 0.15],
   [500, {"tropical_dry_tree": 1.5, "bamboo": 0.3}, 0.1],
   [16000, {"elephant_grass": 2, "gamba_grass": 1.5, "reeds": 1, "green_tussock": 1}, 0.2],
   [16, {"log_river": 2, "log_savanna": 1, "termite_cathedral": 0.3}], ["mud", 0.5, "5a4a38"])
st("guinea_woodland_savanna", "some", "Guinea savanna woodland (central Ghana and Côte d'Ivoire, the Nigerian middle belt, central Togo and Benin, the Guinean and Sierra Leonean interior): broad-leaved Isoberlinia, Daniellia, Afzelia and Burkea woodland with shea and néré, the tree cover a quarter to a half, gamba grass two to four metres high in the rains and burnt black in the dry season; termite cathedrals as tall as the grass, laterite crusts.",
   [380, {"guinea_woodland": 6, "shea": 1.5, "nere": 1, "tropical_dry_tree": 1.5, "oil_palm": 0.2, "kigelia": 0.15}],
   [500, {"tropical_dry_tree": 2, "guinea_woodland": 0.5}, 0.06],
   [26000, {"gamba_grass": 5, "elephant_grass": 1, "dry_grass": 1.5, "green_tussock": 1}],
   [10, {"termite_cathedral": 2, "termite_cathedral_red": 1.5, "termite_dome": 0.6, "laterite_block": 1, "log_savanna": 1}], ["grass", 0.8, "9a6a40"])
st("guinea_grass_savanna", "some", "Open Guinea savanna and derived savanna: a sea of gamba and elephant grass over head height in the rains with scattered fire-scarred shea, néré and Borassus palms, oil palms near the forest, Lophira and Terminalia, burnt patches and green flush after the fires; tall red termite mounds.",
   [100, {"shea": 2, "tropical_dry_tree": 1.5, "doum_palm": 1, "oil_palm": 1, "guinea_woodland": 1, "nere": 0.6}, 0.06],
   [300, {"tropical_dry_tree": 1.5}, 0.05],
   [32000, {"gamba_grass": 5, "elephant_grass": 2.5, "dry_grass": 1, "green_tussock": 1}, 0.3],
   [8, {"termite_cathedral_red": 1.5, "termite_cathedral": 1, "laterite_block": 0.6}], ["grass", 0.8, "9a7244"])
st("guinea_savanna_farm", "some", "Farms of the Guinea savanna: yam mounds and cassava, maize and sorghum, groundnuts and rice in the valley bottoms, cashew and mango orchards (no pictures), oil palms, shea and néré left standing; round thatched huts. Near the towns only: planted shade trees of the tropics, an Indian banyan by the market or the mission, rain trees (monkeypod) along the roads and frangipani (plumeria) in the yards and graveyards.",
   [120, {"shea": 2, "oil_palm": 2, "nere": 1, "tropical_dry_tree": 1, "monkeypod": 0.2, "plumeria": 0.2}, 0.05],
   [100, {"tropical_dry_tree": 1}, 0.03],
   [42000, {"cassava": 3, "corn": 3, "sorghum": 1.5, "rice_paddy": 0.8, "elephant_grass": 0.5}, 0.6],
   [2, {"granary": 0.5, "termite_cathedral_red": 0.4}], ["crop", 0.8, "9a6440"])
st("fouta_bowal", "some", "The bowé of the Fouta Djallon and the Guinea highlands: bare iron-crust plateaus of black and red laterite with a thin grass that turns gold and burns, a few twisted savanna trees in the cracks, the forest kept to the ravines; cattle and the Fula's rice and fonio fields.",
   [30, {"tropical_dry_tree": 2, "guinea_woodland": 1, "shea": 0.5}, 0.01],
   [100, {"tropical_dry_tree": 1}, 0.02],
   [16000, {"dry_grass": 3, "gamba_grass": 1.5, "green_tussock": 1}, 0.1],
   [80, {"laterite_block": 5, "sandstone_red_rock": 1, "sandstone_rock": 1}], ["grit", 0.8, LATERITE], [0.55, "5a2a1e"])
st("fouta_forest", "wet", "Forest of the Guinea highlands (the Fouta Djallon's ravines, the Loma and Nimba mountains, the Tingi hills): moist semi-deciduous and montane forest, tall and closed in the valleys, tree ferns and mossy granite above 1000 m, oil palms at the edges; Nimba's iron-ore ridges of banded ironstone.",
   [520, {"rainforest_canopy": 6, "tropical_dry_tree": 2, "oil_palm": 0.4, "congo_giant": 0.1}],
   [500, {"tropical_dry_tree": 1, "tree_fern": 0.5, "oil_palm": 0.3}, 0.15],
   [6000, {"green_tussock": 2, "bracken": 0.6}],
   [40, {"log_wet": 3, "granite_mossy": 1.5, "banded_iron": 0.6, "laterite_block": 0.6}], ["jungle", 0.9, "5a4030"])

# ---------------- the West African and Congo rain forests ----------------
st("guinea_rainforest", "wet", "The Upper Guinea and Nigerian rain forests (Liberia, Sierra Leone's east, Côte d'Ivoire's Taï, Ghana's Ashanti, southern Nigeria): closed evergreen and semi-deciduous forest 30-45 m high, its emergents sapele, iroko and African mahogany (shown by the Congo giant) one or two to the hectare, a kapok above them now and then, umbrella trees (Musanga) in every gap, oil palms, a shaded, open floor of saplings and litter.",
   [560, {"rainforest_canopy": 8, "congo_giant": 0.028, "ceiba": 0.006, "musanga": 0.1, "oil_palm": 0.06}],
   [450, {"tropical_dry_tree": 1, "oil_palm": 0.3, "musanga": 0.15}, 0.2],
   [2500, {"green_tussock": 2, "bracken": 0.4}],
   [30, {"log_wet": 5, "granite_mossy": 0.3}], ["jungle", 1.0, "5a4630"])
st("forest_farmbush", "wet", "Farm bush of the West and Central African forest zone, the country a driver actually sees there: a patchwork of cassava, plantain and maize plots, fallows thick with Chromolaena and elephant grass, groves of semi-wild oil palms, umbrella trees springing up in every clearing, a few great forest trees left standing; cocoa under shade (no picture).",
   [120, {"oil_palm": 3, "musanga": 2.5, "rainforest_canopy": 1.5, "ceiba": 0.2, "tropical_dry_tree": 1}, 0.06],
   [400, {"musanga": 1, "banana": 1, "tropical_dry_tree": 1}, 0.08],
   [24000, {"elephant_grass": 3, "cassava": 1.5, "green_tussock": 2, "bracken": 0.5}, 0.3],
   [8, {"log_wet": 2, "termite_dome": 0.4}], ["jungle", 0.6, "6a4a32"])
st("forest_farm", "wet", "Farmland of the forest zone: cassava, plantain and banana, maize and cocoyam (no picture), oil palm and rubber (no picture) plantations, umbrella trees and forest relics at the edges. Near the towns only: planted shade trees of the tropics, an Indian banyan by the market or the mission, rain trees (monkeypod) along the roads and frangipani (plumeria) in the yards and graveyards.",
   [60, {"oil_palm": 4, "musanga": 1, "rainforest_canopy": 0.5, "ceiba": 0.2, "monkeypod": 0.3, "plumeria": 0.2}, 0.06],
   [80, {"banana": 1, "musanga": 0.5}, 0.05],
   [42000, {"cassava": 3, "banana": 0.13, "corn": 2, "elephant_grass": 0.5}, 0.6],
   [2, {"log_wet": 1}], ["crop", 0.8, "7a5a3a"])
st("forest_river", "wet", "The bank of a forest river of West and Central Africa: a wall of umbrella trees, oil and raffia palms (raffia shown by the oil palm), Uapaca on stilt roots and big flood trees leaning over brown water, Vossia grass and reeds in the shallows, snags and stranded trunks on the sand bars.",
   [420, {"rainforest_canopy": 4, "musanga": 2, "oil_palm": 2, "ceiba": 0.1}, 0.3],
   [500, {"tropical_dry_tree": 1, "oil_palm": 0.5, "musanga": 0.5}, 0.2],
   [10000, {"reeds": 2.5, "green_tussock": 2, "elephant_grass": 0.6}, 0.3],
   [30, {"log_river": 4, "driftwood": 1}], ["mud", 0.8, "4a3a2c"])
st("congo_rainforest", "wet", "The rain forest of the Congo basin and the Gulf of Guinea's coast (Gabon, Congo, southern Cameroon, the Central African Republic's south-west, the DRC): an unbroken canopy 30-45 m high, okoumé, sapele, iroko and moabi emergents to 50-60 m (the Congo giant, one or two to the hectare), a kapok now and then, dark single-species stands of limbali (Gilbertiodendron) over bare litter, umbrella trees in the gaps, Marantaceae and saplings beneath; the track is a tunnel.",
   [580, {"rainforest_canopy": 8, "limbali": 1.0, "congo_giant": 0.03, "ceiba": 0.006, "musanga": 0.08, "oil_palm": 0.03}],
   [420, {"tropical_dry_tree": 1, "oil_palm": 0.3, "musanga": 0.15}, 0.2],
   [2200, {"green_tussock": 2, "bracken": 0.3}],
   [30, {"log_wet": 5}], ["jungle", 1.0, "5a4630"])
st("ituri_limbali", "wet", "The Ituri and the north-east of the Congo forest: vast near-pure stands of limbali (Gilbertiodendron dewevrei), dark and quiet, a closed canopy at about 35 m with emergents to 45 m and almost nothing beneath but litter, broken by mixed forest along the streams and by Mbuti camps and road clearings full of umbrella trees.",
   [600, {"limbali": 5, "rainforest_canopy": 4, "congo_giant": 0.03, "ceiba": 0.005, "musanga": 0.06}],
   [250, {"tropical_dry_tree": 1, "oil_palm": 0.2}, 0.1],
   [1200, {"green_tussock": 2}],
   [30, {"log_wet": 5}], ["jungle", 1.0, "4a3a28"])
st("congo_swamp_forest", "wet", "The swamp forest of the Cuvette Centrale and the Congo's flooded banks: trees on stilt and knee roots standing in black water for months, raffia palms crowding the wettest ground (shown by the oil palm), Uapaca and Mitragyna (the rain forest canopy), a lower, more broken canopy than the terra firme, Vossia grass and reeds in the openings, mud and floating litter.",
   [480, {"rainforest_canopy": 5, "oil_palm": 2.5, "musanga": 0.3, "congo_giant": 0.02}],
   [400, {"oil_palm": 1, "tropical_dry_tree": 1}, 0.15],
   [8000, {"reeds": 2, "green_tussock": 2}, 0.3],
   [30, {"log_wet": 3, "log_river": 2}], ["mud", 1.0, "2e2820"])
st("congo_savanna", "some", "The savannas of the Congo's forest edge (the Batéké plateaux, the Kasai and the Kwango, the Ubangi and Uele, the Niari): tall Hyparrhenia and Loudetia grass burnt every dry season, a scatter of fire-twisted Hymenocardia, Annona and Bridelia trees (the dry tropical tree), gallery forest down every valley, termite mounds; white sand on the Batéké.",
   [60, {"tropical_dry_tree": 3, "guinea_woodland": 1, "oil_palm": 0.4, "musanga": 0.3}, 0.03],
   [300, {"tropical_dry_tree": 1.5}, 0.05],
   [30000, {"gamba_grass": 4, "dry_grass": 2, "elephant_grass": 1, "green_tussock": 1.5}, 0.4],
   [6, {"termite_cone": 1.5, "termite_dome": 1, "termite_cathedral": 0.4, "log_savanna": 0.4}], ["grass", 0.8, "a08c5a"])
st("congo_farm", "wet", "Farms of the Congo: cassava before all else, plantain and bananas, maize, groundnuts on the savanna edge, oil palms and the umbrella trees of the regrowth all round, cut forest burning. Near the towns only: planted shade trees of the tropics, an Indian banyan by the market or the mission, rain trees (monkeypod) along the roads and frangipani (plumeria) in the yards and graveyards.",
   [60, {"oil_palm": 3, "musanga": 2, "rainforest_canopy": 1, "monkeypod": 0.3, "plumeria": 0.2}, 0.06],
   [100, {"banana": 1.5, "musanga": 0.6}, 0.05],
   [40000, {"cassava": 5, "banana": 0.14, "corn": 1.5, "elephant_grass": 0.5}, 0.6],
   [3, {"log_wet": 1.5, "termite_dome": 0.3}], ["crop", 0.8, "8a4a2e"])
st("niger_delta_swamp", "wet", "The freshwater swamp forest of the Niger Delta and the Cross: raffia palms by the million (shown by the oil palm), stilt-rooted Uapaca and Mitragyna, a broken canopy over black-water creeks, oil palms on the levees, villages on stilts; the mangrove begins only where the tide brings salt (the map's tidal swamp).",
   [480, {"oil_palm": 4, "rainforest_canopy": 4, "musanga": 0.5}],
   [400, {"oil_palm": 1, "tropical_dry_tree": 1}, 0.15],
   [8000, {"reeds": 2, "green_tussock": 2, "cattail": 0.3}, 0.3],
   [20, {"log_river": 3, "log_wet": 2}], ["mud", 1.0, "2e2820"])

# ---------------- mangroves and tropical coasts ----------------
st("west_african_mangrove", "wet", "The mangroves of West and Central Africa (the Rivières du Sud, the Sierra Leone and Niger deltas, the Gabon estuaries): red mangroves (Rhizophora racemosa) on arching stilt roots, tall in the estuaries, white mangroves (Avicennia) behind on the firmer mud, salt flats (tannes) where the rice polders were abandoned.",
   [600, {"red_mangrove": 6, "mangrove": 2}],
   [200, {"red_mangrove": 1}, 0.05],
   [1500, {"samphire": 1, "cordgrass": 1}, 0.05],
   [10, {"log_river": 1, "driftwood": 1}], ["mud", 1.0, "3a3028"])
st("east_african_mangrove", "wet", "The mangroves of the Indian Ocean coast (the Rufiji, Lamu, the Zambezi delta, Maputo Bay, Madagascar's west coast, the Red Sea's southern bays): stilt-rooted Rhizophora mucronata and Bruguiera at the water, grey Avicennia (the mangrove) and Ceriops on the landward mud, bare salt pans behind.",
   [600, {"red_mangrove": 4, "mangrove": 4}],
   [200, {"mangrove": 1}, 0.05],
   [1500, {"samphire": 1.5, "cordgrass": 0.6}, 0.05],
   [10, {"log_river": 1, "driftwood": 1}], ["mud", 1.0, "3e342a"])
st("tropical_coast", "some", "A sandy tropical shore of Africa (the Gulf of Guinea's surf beaches, the Swahili coast, Mozambique, Madagascar's east coast, the islands): coconut palms leaning over the sand, sea-almond and casuarina (shown by the dry tropical tree), Pandanus and scrub behind, creeping beach grass and morning glory on the dunes, fishing canoes and driftwood.",
   [120, {"coconut_palm": 6, "tropical_dry_tree": 1.5}, 0.05],
   [200, {"tropical_dry_tree": 1, "boscia_shrub": 0.4}, 0.05],
   [8000, {"cordgrass": 2, "green_tussock": 2, "dune_grass": 0.6}, 0.1],
   [8, {"driftwood": 2, "log_river": 0.4}], ["sand", 1.0, "e0d0b0"])
st("dry_tropical_coast", "dry", "A dry tropical shore (Somalia, northern Kenya, the Angolan and Namibian coast north of the Kunene, Madagascar's south-west): pale sand and coral rag, low dunes held by beach grass and salt bushes, a few doum or coconut palms at the villages, driftwood.",
   [10, {"doum_palm": 1, "coconut_palm": 1}, 0.003],
   [100, {"saltbush": 1.5, "boscia_shrub": 1}, 0.03],
   [3000, {"dune_grass": 2, "cordgrass": 1, "samphire": 0.6}, 0.05],
   [6, {"driftwood": 2, "limestone_karren": 0.6}], ["sand", 1.0, "e2d2b2"])
st("swahili_coastal_forest", "some", "Coastal forest and woodland of the Swahili coast (Kenya, Tanzania and northern Mozambique, Zanzibar): dry evergreen forest patches in a mosaic of thicket, baobabs and Borassus and doum palms, mango and cashew around the villages (no pictures), coconut groves near the sea, coral rag and red sand.",
   [300, {"tropical_dry_tree": 5, "rainforest_canopy": 1, "baobab": 0.4, "doum_palm": 0.6, "coconut_palm": 0.4, "candelabra_euphorbia": 0.2}],
   [700, {"tropical_dry_tree": 2.5, "commiphora": 0.5}, 0.08],
   [16000, {"green_tussock": 2, "dry_grass": 1.5, "gamba_grass": 1}],
   [14, {"log_dry": 2, "limestone_karren": 0.6, "termite_dome": 0.4}], ["leaves", 0.7, "8a5a3a"])
st("swahili_thicket", "some", "Coastal bushland and thicket of the Swahili hinterland: a dense grey-green scrub of Commiphora, acacias and evergreen shrubs with baobabs standing out of it, doum palms in the hollows, red sand tracks.",
   [60, {"baobab": 1, "tropical_dry_tree": 2, "umbrella_thorn": 1, "doum_palm": 0.6}, 0.03],
   [900, {"commiphora": 2.5, "tropical_dry_tree": 2, "gum_arabic": 1}, 0.15],
   [12000, {"dry_grass": 2, "green_tussock": 1.5, "red_oat_grass": 1}, 0.2],
   [8, {"log_dry": 1.5, "termite_cathedral_red": 0.4, "termite_dome": 0.4}], ["sand", 0.6, "b0603a"])
st("swahili_farm", "some", "Farms of the East African coast: cassava, maize, rice in the river valleys, coconut groves and cashew, mango and citrus (no pictures), sisal estates on the red plains of Tanga and Kilifi, sugar cane at Kilombero and Ramisi. Near the towns only: planted shade trees of the tropics, an Indian banyan by the market or the mission, rain trees (monkeypod) along the roads and frangipani (plumeria) in the yards and graveyards.",
   [60, {"coconut_palm": 3, "baobab": 0.4, "tropical_dry_tree": 1.5, "indian_banyan": 0.2, "monkeypod": 0.5, "plumeria": 0.4}, 0.04],
   [100, {"tropical_dry_tree": 1, "agave": 1}, 0.04],
   [40000, {"cassava": 3, "corn": 3, "rice_paddy": 0.8, "agave": 1, "sugar_cane": 0.6}, 0.6],
   [2, {"log_dry": 0.6, "termite_dome": 0.3}], ["crop", 0.8, "9a5a38"])

# ---------------- East Africa and the Horn: the dry bushlands and the savannas ----------------
st("acacia_commiphora_bush", "dry", "Acacia-Commiphora bushland of northern and eastern Kenya, Tsavo, north-eastern Uganda and southern Ethiopia: a grey thicket of leafless myrrh bushes (Commiphora) and small thorn trees (Acacia mellifera and A. senegal shown by the gum arabic tree, A. tortilis), baobabs in the Tsavo country, desert roses and Delonix, candelabra euphorbias on the rocky hills; red earth, tall red termite chimneys, grey granite inselbergs, short grass grazed out between.",
   [120, {"umbrella_thorn": 3, "gum_arabic": 2, "balanites": 1, "baobab": 0.4, "candelabra_euphorbia": 0.4}, 0.03],
   [900, {"commiphora": 5, "gum_arabic": 2, "boscia_shrub": 1}, 0.1],
   [12000, {"dry_grass": 3, "red_oat_grass": 2, "sahel_grass": 1}, 0.1],
   [12, {"termite_cathedral_red": 2.5, "termite_small": 1, "log_arid": 1, "granite_boulder": 1, "granite_tor": 0.4}], ["grit", 0.7, "a0583a"], [0.2, "7a4a34"])
st("somali_bush", "dry", "Somali and Ogaden bushland: a dense grey-green scrub of Commiphora, frankincense (Boswellia, shown by Commiphora) and small acacias over red sand and limestone, umbrella thorns and Delonix standing over it, doum palms in the dry river beds (the tugs), red termite chimneys taller than a man everywhere.",
   [100, {"umbrella_thorn": 3, "gum_arabic": 2, "balanites": 1, "candelabra_euphorbia": 0.3}, 0.03],
   [1000, {"commiphora": 6, "gum_arabic": 2, "boscia_shrub": 1}, 0.1],
   [8000, {"dry_grass": 3, "sahel_grass": 1.5, "red_oat_grass": 1}, 0.1],
   [14, {"termite_cathedral_red": 3, "limestone_pavement": 1, "log_arid": 1}], ["sand", 0.7, "b0603a"], [0.15, "8a5a40"])
st("horn_semi_desert", "dry", "The semi-desert of the Horn (Somaliland's Guban and Haud, the Ogaden's north, Hobyo and the Nugaal): stony limestone and gypsum plains and red sand with low Commiphora and acacia bush spaced well apart, grass tufts, the odd umbrella thorn, red termite chimneys; dragon trees and junipers only up on the escarpments.",
   [40, {"umbrella_thorn": 3, "gum_arabic": 1, "balanites": 0.5}, 0.01],
   [500, {"commiphora": 4, "gum_arabic": 1.5, "boscia_shrub": 1, "cornulaca": 0.5}, 0.04],
   [6000, {"dry_grass": 3, "desert_panicum": 1, "sahel_grass": 1}, 0.05],
   [14, {"termite_cathedral_red": 1.5, "limestone_pavement": 2, "varnished_boulders": 1, "road_marker": 0.2}], ["grit", 0.8, "a87a56"], [0.35, "9a7a5a"])
st("somali_coast_dunes", "dry", "The coastal dunes and grass plains of Somalia (Hobyo, the Mudug and Benadir coast): high white and red dunes, coastal grassland of tufted grass and low bush, a few umbrella thorns and doum palms inland.",
   [20, {"umbrella_thorn": 2, "doum_palm": 1}, 0.005],
   [200, {"commiphora": 1, "boscia_shrub": 1, "saltbush": 1}, 0.03],
   [10000, {"dry_grass": 3, "dune_grass": 2, "sahel_grass": 1}, 0.1],
   [2, {"log_arid": 1, "termite_cathedral_red": 0.3}], ["sand", 1.0, "e0c8a0"])
st("east_african_savanna", "some", "The East African savanna (the Serengeti's woodlands and the Mara, Tarangire, Amboseli, the Maasai Steppe, the Rift floor): umbrella thorns standing alone or in loose groves over red oat grass, whistling thorn on the black-cotton clays, desert dates and Commiphora, baobabs in the lower, drier country, candelabra euphorbias and figs on the granite kopjes, sausage trees by the rivers; termite mounds, and the grass green or gold by the season.",
   [140, {"umbrella_thorn": 5, "whistling_thorn": 2, "balanites": 1, "gum_arabic": 1, "baobab": 0.3, "kigelia": 0.1, "candelabra_euphorbia": 0.3}, 0.05],
   [500, {"commiphora": 2, "whistling_thorn": 2, "gum_arabic": 1}, 0.06],
   [30000, {"red_oat_grass": 6, "dry_grass": 2, "green_tussock": 1}, 0.4],
   [10, {"termite_cathedral_red": 1, "termite_cone": 1, "termite_small": 1, "granite_tor": 0.6, "granite_boulder": 1, "log_savanna": 0.6}], ["grass", 0.8, "a0784a"], [0.1, "7a5a40"])
st("short_grass_plains", "some", "The short-grass plains of the Serengeti, Salei and Ngorongoro's floor and the Athi-Kapiti: open rolling grassland on volcanic ash, not a tree to the horizon but a lone umbrella thorn, granite kopjes standing out like islands, the grass cropped short by the wildebeest.",
   [20, {"umbrella_thorn": 3, "balanites": 1}, 0.005],
   [100, {"whistling_thorn": 1, "commiphora": 0.5}, 0.02],
   [40000, {"red_oat_grass": 5, "green_tussock": 2, "dry_grass": 1}, 0.6],
   [6, {"granite_tor": 1.5, "granite_boulder": 2, "granite_stack": 0.3, "termite_small": 1}], ["grass", 0.9, "a8925a"])
st("laikipia_savanna", "some", "The high savanna of the Kenya and Tanzania highlands' edges (Laikipia, the Loita and Mau's dry side, the Ngorongoro highlands' foot), about 1500-2000 m: whistling thorn on the black cotton and umbrella thorn and Acacia gerrardii on the red soils, candelabra euphorbias and wild olive on the ridges, croton thickets, open grassland between.",
   [160, {"whistling_thorn": 3, "umbrella_thorn": 3, "candelabra_euphorbia": 0.8, "olive": 0.6, "tropical_dry_tree": 0.5, "african_juniper": 0.3}, 0.05],
   [600, {"whistling_thorn": 3, "tropical_dry_tree": 1}, 0.08],
   [30000, {"red_oat_grass": 6, "green_tussock": 2, "dry_grass": 1}, 0.4],
   [10, {"termite_cone": 1, "termite_small": 1, "basalt_rock": 1, "granite_boulder": 0.6, "log_savanna": 0.6}], ["grass", 0.8, "7a6a48"])
st("east_african_savanna_farm", "some", "Farmland of the East African plains and plateaus (the Mbulu and Mara farms, Machakos and Kitui, the Usukuma, the Dodoma plateau): maize before all else, sorghum and bulrush millet in the dry country, beans and sunflower (no pictures), cotton round Lake Victoria's south, the old acacias and baobabs left in the fields, euphorbia hedges and round thatched huts.",
   [40, {"umbrella_thorn": 3, "baobab": 0.5, "eucalyptus": 1, "candelabra_euphorbia": 0.5}, 0.03],
   [100, {"whistling_thorn": 1, "agave": 0.4}, 0.03],
   [40000, {"corn": 5, "sorghum": 1.5, "pearl_millet": 0.8, "cotton": 0.6}, 0.6],
   [2, {"granary": 0.6, "termite_small": 1, "granite_boulder": 0.4}], ["crop", 0.8, "9a5a3a"])
st("riverine_fever_tree", "some", "A river, lake shore or wet hollow of the East and southern African savanna: yellow-barked fever trees in groves, sausage trees, figs and tamarinds, doum and wild date palms in the hot lowlands, reeds and papyrus at the water's edge.",
   [300, {"fever_tree": 4, "kigelia": 1, "tropical_dry_tree": 2, "doum_palm": 0.6, "wild_date_palm": 0.4}, 0.12],
   [400, {"tropical_dry_tree": 1, "whistling_thorn": 0.5}, 0.1],
   [16000, {"reeds": 2, "green_tussock": 2, "red_oat_grass": 1, "papyrus": 0.4}, 0.2],
   [14, {"log_river": 2, "log_savanna": 1}], ["mud", 0.5, "5a4a38"])
st("lugga", "dry", "A lugga, the dry sand river of northern Kenya and the Horn: doum palms in a line down a white sand bed, big Acacia tortilis and elegans, Salvadora and tamarinds, wells dug in the sand; bare stony bush on either side.",
   [200, {"doum_palm": 4, "umbrella_thorn": 3, "balanites": 1, "tropical_dry_tree": 0.6}, 0.06],
   [300, {"boscia_shrub": 1, "commiphora": 1}, 0.05],
   [6000, {"dry_grass": 2, "desert_panicum": 1, "green_tussock": 0.5}, 0.05],
   [10, {"log_arid": 2, "granite_boulder": 0.6}], ["sand", 0.8, "c8b090"])
st("north_kenya_desert", "dry", "The deserts of northern Kenya and the Lake Turkana basin (the Chalbi, Dida Galgalu, the Kaisut, Turkana and Sibiloi): black lava plains and stony desert with a scatter of low acacia and Indigofera bush, dwarf shrubs and tufts, a lone umbrella thorn; the wind never stops.",
   [40, {"umbrella_thorn": 3, "balanites": 1}, 0.01],
   [400, {"commiphora": 2, "boscia_shrub": 2, "gum_arabic": 1, "cornulaca": 1}, 0.04],
   [6000, {"dry_grass": 3, "desert_panicum": 1, "sahel_grass": 1}, 0.05],
   [30, {"basalt_rock": 2, "lava_aa": 1, "varnished_boulders": 1, "termite_cathedral_red": 0.4}], ["grit", 0.9, "4a3e36"], [0.5, "3e3632"])
st("rift_lava", "dry", "The black lava fields of the Rift and its volcanoes (Dida Galgalu, Marsabit's flows, the Turkana cones, the Chyulu and Shaitani flows, the Virunga flows of 2002 and 2021): jagged aa and slabby pahoehoe, cinder, tyre-killing; young flows bare, old ones with grass and a few shrubs in the cracks.",
   [10, {"umbrella_thorn": 1}, 0.0],
   [80, {"commiphora": 1, "boscia_shrub": 1}, 0.0],
   [2000, {"dry_grass": 2, "green_tussock": 0.5}, 0.0],
   [160, {"lava_aa": 4, "basalt_rock": 2, "basalt_heap": 1.5}], ["lava", 0.9, "2a2624"], [0.5, "2a2624"])
st("soda_lake_shore", "dry", "A soda lake and its flats in the Rift (Natron, Magadi, Eyasi, Elmenteita, Bogoria, Abhe and the Chalbi): white and pink trona crust, grey ash, Sporobolus grass and salt bushes round the edge, a few fever trees and doum palms at the springs; flamingos on the water.",
   [10, {"fever_tree": 1, "doum_palm": 1}, 0.0],
   [100, {"saltbush": 2, "boscia_shrub": 0.5}, 0.02],
   [3000, {"samphire": 2, "dry_grass": 2}, 0.03],
   [4, {"basalt_rock": 1, "lava_aa": 0.4}], ["salt", 0.9, "e0d8cc"])

# ---------------- the mountains of East Africa, the Albertine Rift and Ethiopia ----------------
st("afromontane_forest", "wet", "Afromontane forest of East Africa and the Albertine Rift (about 1600-2600 m: the Aberdares, Mount Kenya's and Kilimanjaro's forest belts, Mau, Elgon, the Kivu ridges, Nyungwe, Bwindi, the Eastern Arc): tall evergreen forest of Ocotea, Podocarpus and wild olive, East African pencil cedar on the drier slopes (Podocarpus and the cedar both shown by the African juniper), Hagenia and Macaranga in the gaps, tree ferns in the ravines, lichen-hung and dripping.",
   [520, {"rainforest_canopy": 5, "african_juniper": 2, "tree_fern": 0.4, "tropical_dry_tree": 1}],
   [600, {"tree_fern": 1, "tropical_dry_tree": 1.5, "bamboo": 0.2}, 0.2],
   [6000, {"green_tussock": 2.5, "bracken": 1}],
   [40, {"log_wet": 4, "granite_mossy": 0.6, "basalt_rock": 0.6}], ["jungle", 1.0, "4a3a28"])
st("afromontane_lower_forest", "wet", "The lower montane and submontane forest of the Albertine Rift, the Eastern Arc and Cameroon (about 900-1600 m): tall closed forest between the lowland rain forest and the montane belt, a mixed canopy with emergents, tree ferns in the wet ravines, umbrella trees in the gaps.",
   [540, {"rainforest_canopy": 7, "congo_giant": 0.02, "musanga": 0.1, "african_juniper": 0.4, "tree_fern": 0.2}],
   [500, {"tropical_dry_tree": 1, "tree_fern": 0.5}, 0.2],
   [4000, {"green_tussock": 2, "bracken": 0.6}],
   [35, {"log_wet": 5, "granite_mossy": 0.4}], ["jungle", 1.0, "4a3a28"])
st("bamboo_belt", "wet", "The bamboo belt of the East African and Ethiopian mountains (about 2400-3000 m: the Aberdares, Mount Kenya, Elgon, the Virungas, Mau, Bale's Harenna): dense thickets of mountain bamboo (Yushania alpina) 10-15 m high, a Podocarpus or Hagenia standing out of them, mud and elephant trails.",
   [140, {"african_juniper": 2, "rainforest_canopy": 1.5, "tree_heath": 0.4}, 0.06],
   [2500, {"bamboo": 8, "tree_fern": 0.2}, 0.4],
   [3000, {"green_tussock": 2, "bracken": 0.6}, 0.1],
   [30, {"log_wet": 3}], ["leaves", 1.0, "4a4230"])
st("heath_forest", "wet", "The Ericaceous belt of the East African mountains (about 3000-3600 m: Kilimanjaro, Mount Kenya, Elgon, the Aberdares, the Rwenzori, the Virungas): tree heaths 5-10 m high, gnarled and draped in grey beard lichen and moss, Hagenia and Hypericum in the valleys, giant groundsels in the wet hollows, tussock and moss on the ground.",
   [400, {"tree_heath": 8, "african_juniper": 0.4}],
   [700, {"tree_heath": 3, "giant_groundsel": 0.3}, 0.15],
   [16000, {"green_tussock": 4, "bracken": 0.5}, 0.2],
   [40, {"basalt_rock": 1.5, "granite_mossy": 1, "log_wet": 2}], ["moss", 0.8, "4a5a34"])
st("afroalpine_moorland", "wet", "Afroalpine moorland of the East African volcanoes and the Rwenzori (about 3600-4400 m): tussock grass, everlastings and Alchemilla, forests of giant groundsels in the valley bogs and on the moraines, giant lobelias in their rosettes and spikes, heather scrub head-high, frost every night.",
   [0, {}],
   [700, {"giant_groundsel": 3, "giant_lobelia": 3, "tree_heath": 2}, 0.12],
   [20000, {"green_tussock": 5, "dry_grass": 1}, 0.3],
   [80, {"basalt_rock": 2, "talus": 1.5, "moraine_rubble": 1, "granite_mossy": 0.5}], ["moss", 0.8, "5a5a3c"], [0.3, "4a4640"])
st("alpine_desert", "dry", "The alpine desert at the top of Kilimanjaro, Mount Kenya and the Rwenzori (about 4400 m and up): scree, cinder and frost-shattered lava, moraine ridges, a last groundsel in a sheltered gully, lichen, and snow and ice on the summits.",
   [0, {}],
   [40, {"giant_groundsel": 1, "giant_lobelia": 1}, 0.0],
   [600, {"green_tussock": 1, "dry_grass": 1}, 0.0],
   [220, {"talus": 4, "moraine_rubble": 3, "basalt_rock": 2, "lava_aa": 1, "snow_patch": 1.5}], ["rock", 0.9, "4a4642"], [0.7, "5a5652"])
st("african_glacier", "some", "A glacier or snowfield of Kilimanjaro, Mount Kenya or the Rwenzori: the last ice walls and snow, crevassed and shrinking, moraine rubble along its sides; nothing grows.",
   E, E, E, [40, {"snow_patch": 4, "moraine_rubble": 1.5, "talus": 0.6}], ["snow", 1.0, "c8d6e6"], [0.06, "55524e"])
st("kenya_highland_farm", "some", "Farmland of the Kenya, Tanzania and Uganda highlands (Kiambu, Kericho, Nyeri, Meru, the Kilimanjaro and Meru slopes, Kisii, Elgon's foot): maize and beans on every slope, tea in dark green rows and coffee (no pictures), bananas round every house on the wetter mountains, wheat and barley on the high plateaus, grevillea, eucalyptus and pine woodlots, kikuyu grass pasture.",
   [60, {"eucalyptus": 3, "tropical_dry_tree": 1.5, "african_juniper": 0.5, "aleppo_pine": 0.5}, 0.04],
   [200, {"banana": 2, "tropical_dry_tree": 0.6}, 0.05],
   [42000, {"corn": 4, "banana": 0.12, "pasture": 2, "wheat": 1}, 0.6],
   [2, {"granary": 0.3, "basalt_rock": 0.6}], ["crop", 0.8, "7a3a24"])
st("albertine_farm", "some", "The farmed hills of Rwanda, Burundi, Kivu and south-western Uganda: every slope terraced and cultivated, bananas round every house and in groves, beans, maize, sorghum and cassava, tea on the ridges (no picture), eucalyptus woodlots on the hilltops, papyrus in the valley bottoms, a few remnant forest trees.",
   [60, {"eucalyptus": 4, "tropical_dry_tree": 1, "rainforest_canopy": 0.4}, 0.05],
   [300, {"banana": 3, "tropical_dry_tree": 0.5}, 0.08],
   [42000, {"banana": 0.16, "corn": 2, "cassava": 1.5, "sorghum": 1, "pasture": 1}, 0.6],
   [2, {"granary": 0.2}], ["crop", 0.8, "6a3a24"])
st("lake_victoria_mosaic", "some", "The Lake Victoria basin (Buganda and Busoga, Kagera, the Kenyan Nyanza, Rwanda's east and Akagera): a green mosaic of moist savanna with Combretum and acacia, candelabra euphorbias and Borassus palms, forest patches with umbrella trees and kapok, huge termite mounds with trees growing on them, papyrus in every valley bottom; much of it now banana gardens and farms.",
   [200, {"tropical_dry_tree": 3, "umbrella_thorn": 1.5, "candelabra_euphorbia": 0.8, "rainforest_canopy": 1, "doum_palm": 0.3, "musanga": 0.3, "ceiba": 0.05}, 0.05],
   [600, {"tropical_dry_tree": 2, "whistling_thorn": 0.5, "banana": 0.5}, 0.08],
   [30000, {"elephant_grass": 2, "red_oat_grass": 2, "green_tussock": 2, "gamba_grass": 1}, 0.4],
   [10, {"termite_cathedral": 1.5, "termite_dome": 1, "granite_boulder": 1, "granite_sheet": 0.4, "log_savanna": 0.5}], ["grass", 0.8, "7a5a3a"])
st("lake_victoria_farm", "some", "Farmland of the Lake Victoria basin: matooke banana gardens before all else, maize, cassava, sweet potatoes and beans, sugar cane estates at Jinja, Lugazi and Kagera, coffee under the bananas (no picture), eucalyptus woodlots. Near the towns only: planted shade trees of the tropics, an Indian banyan by the market or the mission, rain trees (monkeypod) along the roads and frangipani (plumeria) in the yards and graveyards.",
   [50, {"eucalyptus": 2, "tropical_dry_tree": 1.5, "doum_palm": 0.3, "indian_banyan": 0.1, "monkeypod": 0.3, "plumeria": 0.2}, 0.04],
   [200, {"banana": 2}, 0.05],
   [42000, {"banana": 0.25, "corn": 2, "cassava": 1.5, "sugar_cane": 1}, 0.6],
   [2, {"termite_dome": 0.6, "termite_cathedral": 0.3}], ["crop", 0.8, "6a3a24"])
st("papyrus_swamp", "wet", "A papyrus swamp of the African lakes and rivers (the Sudd, Lake Victoria's bays, the Okavango's channels, Lake Chad, the Bangweulu, Lake Tana): solid walls of papyrus taller than a vehicle over floating mats, with Phragmites, Typha and Vossia grass, a wild date palm or fig on a termite island.",
   [10, {"wild_date_palm": 2, "fever_tree": 1, "tropical_dry_tree": 1}, 0.01],
   [100, {"tropical_dry_tree": 1}, 0.02],
   [36000, {"papyrus": 6, "reeds": 2, "cattail": 1, "green_tussock": 1}, 0.6],
   [1, {"log_river": 1}], ["mud", 1.0, "2e2a20"])
st("ethiopian_highland_farm", "some", "The farmed Ethiopian highlands (about 1800-3000 m: Shewa, Gojjam, Wollo, Tigray, Arsi): fields to every horizon of teff, barley, wheat and chickpeas (the grains shown by the wheat), maize and sorghum lower down, enset groves round the homesteads in the south, blue gum woodlots round every village and church, juniper and wild olive in the church forests, flat-topped Acacia abyssinica (shown by the umbrella thorn) left in the fields, candelabra euphorbia hedges, prickly pear in the north; round thatched tukuls, basalt everywhere.",
   [60, {"eucalyptus": 4, "umbrella_thorn": 1.5, "african_juniper": 0.8, "candelabra_euphorbia": 0.5}, 0.04],
   [200, {"enset": 1.5, "tropical_dry_tree": 1, "prickly_pear": 0.2, "agave": 0.2, "candelabra_euphorbia": 0.3}, 0.05],
   [40000, {"wheat": 6, "corn": 1.5, "sorghum": 1, "enset": 0.12, "pasture": 1}, 0.6],
   [6, {"basalt_rock": 2, "granary": 0.6, "basalt_heap": 0.6}], ["crop", 0.8, "5a3a2a"], [0.15, BASALT])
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
st("ethiopian_moist_forest", "wet", "The moist montane forest of south-western Ethiopia (Kaffa, Jimma, Illubabor, Sheka, Bale's Harenna): tall Pouteria, Ocotea, Podocarpus and Cordia over a shrub layer of wild coffee (no picture), Croton and Albizia, tree ferns in the ravines, enset gardens and bamboo at the edges.",
   [520, {"rainforest_canopy": 6, "african_juniper": 1.5, "tropical_dry_tree": 1, "ceiba": 0.02}],
   [600, {"tropical_dry_tree": 2, "tree_fern": 0.3, "enset": 0.3}, 0.15],
   [6000, {"green_tussock": 2, "bracken": 0.8}],
   [30, {"log_wet": 4, "basalt_rock": 0.6}], ["jungle", 1.0, "4a3a28"])
st("ethiopian_south_farm", "some", "Farms of south-western and southern Ethiopia (Kaffa, Jimma, Sidama, Gurage, Wolaita): enset groves around every homestead, maize and sorghum, coffee under shade trees (no picture), teff on the drier ridges (shown by the wheat), bananas lower down, eucalyptus.",
   [60, {"eucalyptus": 3, "rainforest_canopy": 1, "african_juniper": 0.5}, 0.05],
   [400, {"enset": 4, "banana": 1}, 0.08],
   [42000, {"enset": 0.51, "corn": 3, "sorghum": 1, "wheat": 1, "banana": 0.05}, 0.6],
   [3, {"granary": 0.6}], ["crop", 0.8, "6a3a24"])
st("ethiopian_heath", "some", "The Erica belt of the Ethiopian highlands (about 3200-3800 m: the Simien, Bale, Guna, Choke and Abune Yosef): tree heaths (Erica arborea and E. trimera) in a moss-hung forest up to 8 m, shrinking to head-high scrub above, Hypericum, tussock grass and everlastings between, barley fields cut into it.",
   [300, {"tree_heath": 8, "african_juniper": 0.5}],
   [900, {"tree_heath": 4}, 0.2],
   [20000, {"green_tussock": 4, "dry_grass": 1}, 0.2],
   [40, {"basalt_rock": 2, "basalt_heap": 1, "talus": 0.6}], ["moss", 0.7, "5a5a3a"], [0.2, BASALT])
st("ethiopian_afroalpine", "some", "The afroalpine moorland of Ethiopia (above about 3800 m: the Sanetti plateau, Ras Dashen and the Simien heights, Guna, Choke): short tussock grass and silver everlastings, giant lobelias (Lobelia rhynchopetalum) standing alone or in groves with their dead black spikes, heather cushions, basalt crags and scree; the gelada and the Ethiopian wolf.",
   [0, {}],
   [500, {"giant_lobelia": 3, "tree_heath": 1.5, "fynbos_heath": 1}, 0.1],
   [24000, {"green_tussock": 5, "dry_grass": 2}, 0.3],
   [80, {"basalt_rock": 3, "talus": 1.5, "basalt_heap": 1}], ["grass", 0.8, "6a6448"], [0.35, BASALT])
st("ethiopian_barley_farm", "some", "The highest farms in Africa (about 3000-3800 m on the Ethiopian plateaus): barley and wheat fields, potatoes, sheep pasture and stone-walled tukuls, tree heath and lobelia left on the field edges, eucalyptus round the villages.",
   [30, {"eucalyptus": 3, "tree_heath": 1}, 0.03],
   [200, {"tree_heath": 1, "giant_lobelia": 0.3}, 0.05],
   [38000, {"wheat": 6, "pasture": 2, "green_tussock": 1}, 0.6],
   [6, {"basalt_rock": 2, "granary": 0.4}], ["crop", 0.8, "5a4a38"], [0.2, BASALT])

# ---------------- the flooded savannas ----------------
st("sudd_grassland", "wet", "The Sudd and the flooded grasslands of the White Nile, the Sobat and the Bahr el Ghazal: seasonally flooded plains of tall wild rice, Echinochloa and Vossia grass (shown by green tussock and reeds), papyrus and Typha in the permanent swamp, Borassus and doum palms and Acacia seyal on the ridges, cattle camps.",
   [40, {"doum_palm": 3, "gum_arabic": 2, "balanites": 1, "tropical_dry_tree": 1}, 0.02],
   [200, {"gum_arabic": 1, "tropical_dry_tree": 1}, 0.03],
   [36000, {"green_tussock": 4, "reeds": 2, "elephant_grass": 1, "cattail": 0.6}, 0.6],
   [3, {"termite_cathedral_red": 0.5, "log_river": 0.5}], ["mud", 0.8, "4a4034"])
st("inner_delta_floodplain", "wet", "The Inner Niger Delta and the flood plains of Lake Chad and the Logone: a flat drowned half the year under bourgou grass (Echinochloa stagnina) and floating rice, the rest of the year a straw plain grazed by Fulani herds, doum palms and Acacia nilotica on the toguérés (mounds), rice and sorghum on the falling flood, reed and papyrus in the lake.",
   [30, {"doum_palm": 3, "gum_arabic": 2, "balanites": 1, "faidherbia": 0.6}, 0.01],
   [200, {"gum_arabic": 1, "boscia_shrub": 1}, 0.02],
   [34000, {"green_tussock": 4, "reeds": 2, "sahel_grass": 1.5, "rice_paddy": 1}, 0.5],
   [2, {"log_arid": 0.5, "granary": 0.3}], ["mud", 0.8, "6a5a44"])
st("zambezian_floodplain", "wet", "The flood plains and dambos of the Zambezian plateau (the Barotse, the Kafue Flats, the Bangweulu, the Okavango's grasslands, the Kilombero, the Liuwa and the Busanga): wide flat grassland flooded each wet season, red lechwe and wattled cranes, termite-mound islands with fig, wild date palms and fan palms (shown by the doum palm), sausage trees and ebony, papyrus and reed in the channels.",
   [30, {"doum_palm": 2, "wild_date_palm": 1.5, "kigelia": 0.6, "tropical_dry_tree": 1.5}, 0.02],
   [150, {"tropical_dry_tree": 1}, 0.02],
   [36000, {"green_tussock": 4, "red_oat_grass": 1.5, "reeds": 1, "papyrus": 0.15}, 0.6],
   [4, {"termite_dome": 1.5, "termite_cone": 0.6, "log_river": 0.4}], ["grass", 0.8, "6a7a48"])
st("okavango_island", "some", "A wooded island of the Okavango and the Zambezian flood plains: a ring of tall trees on a termite mound or a sand ridge (jackalberry and sycamore fig, sausage trees, shown by the dry tropical tree and the sausage tree), real fan palms (Hyphaene, shown by the doum palm) and wild date palms crowding its edge, white sand and bare ground in the middle where the salt comes up.",
   [380, {"tropical_dry_tree": 4, "kigelia": 1, "doum_palm": 2, "wild_date_palm": 1.5, "fever_tree": 0.5}, 0.15],
   [400, {"tropical_dry_tree": 1.5}, 0.1],
   [12000, {"green_tussock": 2, "dry_grass": 1}, 0.2],
   [14, {"termite_dome": 1.5, "termite_cathedral": 0.6, "log_savanna": 1}], ["sand", 0.6, "c8b898"])
st("zambezi_delta_palms", "wet", "The coastal flood plain of the Zambezi and the Pungwe (Marromeu, the Cheringoma coast): wet grassland under Borassus and Hyphaene palms in their thousands (both shown by the doum palm), wild date palms, fig and fever-tree groves, papyrus and reeds in the swamps, sugar cane estates at Marromeu.",
   [80, {"doum_palm": 5, "wild_date_palm": 1, "fever_tree": 1, "tropical_dry_tree": 1}, 0.03],
   [150, {"tropical_dry_tree": 1}, 0.03],
   [34000, {"green_tussock": 4, "reeds": 2, "papyrus": 0.3, "elephant_grass": 0.6}, 0.6],
   [3, {"termite_dome": 1, "log_river": 0.5}], ["mud", 0.7, "4a4434"])

# ---------------- miombo, mopane and the woodlands of the south ----------------
st("wet_miombo", "some", "Wet miombo woodland (northern Zambia, Katanga, the Angolan plateau, western Tanzania, northern Malawi): a light woodland 15-20 m high of Brachystegia and Julbernardia (the miombo tree), with Uapaca, Isoberlinia and Pterocarpus (the dry tropical tree), copper and wine-red with new leaves before the rains, gold as it dries; a sparse grass layer that burns, big Macrotermes mounds carrying thickets, dambos of grass down every valley.",
   [450, {"miombo": 8, "tropical_dry_tree": 2, "guinea_woodland": 0.6, "kigelia": 0.05}],
   [700, {"miombo": 1.5, "tropical_dry_tree": 1.5}, 0.08],
   [14000, {"dry_grass": 2, "gamba_grass": 2, "green_tussock": 1.5, "red_oat_grass": 1}],
   [14, {"termite_dome": 1.5, "termite_cathedral": 1, "termite_cone": 1, "log_savanna": 1.5, "laterite_block": 0.4, "granite_sheet": 0.2}], ["leaves", 0.8, "8a6a44"])
st("dry_miombo", "some", "Dry miombo woodland (southern and central Tanzania, Mozambique, Zimbabwe, Malawi's south, Zambia's Luangwa escarpments): lower and more open than the wet miombo, Brachystegia and Julbernardia 10-15 m with Pterocarpus, Combretum and Terminalia (the dry tropical tree), a baobab and a candelabra euphorbia on the rocky ground below about 1000 m, grey-pink granite kopjes and whalebacks, termite mounds, the grass burnt in the dry season.",
   [380, {"miombo": 6, "tropical_dry_tree": 2.5, "baobab": 0.08, "candelabra_euphorbia": 0.1, "kigelia": 0.03}],
   [700, {"miombo": 1, "tropical_dry_tree": 2, "commiphora": 0.3}, 0.08],
   [16000, {"dry_grass": 3, "red_oat_grass": 2, "gamba_grass": 1}],
   [14, {"termite_cathedral": 1, "termite_dome": 1, "termite_cone": 1, "log_savanna": 1.5, "granite_tor": 0.6, "granite_sheet": 0.6, "granite_boulder": 0.6}], ["leaves", 0.8, "8a6a44"])
st("miombo_farm", "some", "Farms of the miombo country: maize before all else, cassava in the north and in Malawi, sorghum and finger millet (shown by the pearl millet), groundnuts and tobacco (no picture), cotton in the dry valleys, the old miombo cut to stumps and regrowth round the fields, a mango tree (no picture) at every homestead; termite mounds in the fields. Near the towns only: planted shade trees of the tropics, an Indian banyan by the market or the mission, rain trees (monkeypod) along the roads and frangipani (plumeria) in the yards and graveyards.",
   [40, {"miombo": 2, "tropical_dry_tree": 2, "baobab": 0.1, "eucalyptus": 0.5, "monkeypod": 0.2, "plumeria": 0.2}, 0.03],
   [200, {"miombo": 1, "tropical_dry_tree": 1}, 0.04],
   [40000, {"corn": 5, "cassava": 1.5, "sorghum": 1, "pearl_millet": 0.6, "cotton": 0.4}, 0.6],
   [4, {"termite_dome": 1, "termite_cathedral": 0.6, "granary": 0.4, "log_savanna": 0.4}], ["crop", 0.8, "8a4a2e"])
st("dambo", "wet", "A dambo, the grassy wetland of the miombo plateau: a shallow treeless valley of wet grass and sedge on black peaty soil, a stream or a string of pools in the middle, miombo standing back at the edge like a wall, termite mounds on the rim.",
   [10, {"tropical_dry_tree": 1, "wild_date_palm": 0.5}, 0.01],
   [100, {"tropical_dry_tree": 1}, 0.02],
   [36000, {"green_tussock": 5, "reeds": 1, "red_oat_grass": 1}, 0.6],
   [3, {"termite_dome": 1, "termite_cone": 1}], ["grass", 0.8, "5a6a40"])
st("zambezian_river", "some", "A river of the southern African woodlands (the Zambezi, the Luangwa, the Limpopo, the Kafue, the Rovuma, the Save): a riverine forest of sausage trees, ana trees (Faidherbia), mahogany, ebony and sycamore figs (the dry tropical tree), fever trees and wild date palms at the water, broad sand bars, reeds, hippo pools.",
   [380, {"tropical_dry_tree": 4, "kigelia": 1, "faidherbia": 1.2, "fever_tree": 0.6, "wild_date_palm": 0.6, "baobab": 0.1}, 0.15],
   [400, {"tropical_dry_tree": 1.5}, 0.1],
   [14000, {"reeds": 2, "green_tussock": 2, "red_oat_grass": 1}, 0.2],
   [16, {"log_river": 3, "driftwood": 0.4}], ["sand", 0.6, "c0b090"])
st("evergreen_dry_forest", "some", "The Zambezian evergreen dry forest of the upper Zambezi and Kabompo (the mavunda and mushitu): a dense evergreen thicket-forest of Cryptosepalum on Kalahari sand with Marquesia and Brachystegia (the miombo tree), closed and dark, a thin litter floor.",
   [600, {"rainforest_canopy": 4, "miombo": 3, "tropical_dry_tree": 2}],
   [900, {"tropical_dry_tree": 2}, 0.15],
   [3000, {"green_tussock": 2, "dry_grass": 1}],
   [20, {"log_dry": 3, "termite_dome": 0.6}], ["leaves", 0.9, "6a4a30"])
st("itigi_thicket", "dry", "The Itigi and Sumbu thicket: an impenetrable deciduous thicket 3-5 m high of many-stemmed shrubs on sandy soils, grey and leafless in the dry season, a few emergent miombo and Combretum trees, almost no grass.",
   [80, {"miombo": 2, "tropical_dry_tree": 2, "baobab": 0.1}, 0.03],
   [2500, {"tropical_dry_tree": 3, "commiphora": 2, "boscia_shrub": 1}, 0.3],
   [3000, {"dry_grass": 2}, 0.05],
   [10, {"log_dry": 2, "termite_dome": 0.6}], ["leaves", 0.7, "8a6a44"])
st("baikiaea_woodland", "some", "Zambezi teak woodland on the Kalahari sand of western Zambia, the Caprivi and north-eastern Namibia and the Hwange country: a tall dry forest of Zambezi teak (Baikiaea, shown by the dry tropical tree) with Pterocarpus and Burkea (the miombo tree), silver cluster-leaf on the open sand, a dense thicket of deciduous shrubs (the mutemwa) beneath, deep white and grey sand.",
   [360, {"tropical_dry_tree": 5, "miombo": 2, "silver_terminalia": 1.5, "kigelia": 0.05}],
   [1200, {"tropical_dry_tree": 2, "silver_terminalia": 1, "rhigozum": 0.4}, 0.12],
   [12000, {"dry_grass": 4, "red_oat_grass": 1}],
   [8, {"log_dry": 2, "termite_dome": 0.6}], ["sand", 0.7, "c8b898"])
st("kalahari_sand_woodland", "some", "Open woodland and scrub on the northern Kalahari sand (the Caprivi, northern Botswana, the Hwange and Kafue sands): silver cluster-leaf, camelthorn and Burkea in open stands, Zambezi teak in the thicker places, low deciduous thicket and Kalahari grass between, deep loose sand.",
   [120, {"silver_terminalia": 4, "camel_thorn": 1.5, "tropical_dry_tree": 2, "miombo": 0.6}, 0.04],
   [1000, {"silver_terminalia": 2, "tropical_dry_tree": 1.5, "rhigozum": 1}, 0.12],
   [12000, {"dry_grass": 4, "red_oat_grass": 1}, 0.1],
   [4, {"log_dry": 1.5, "termite_dome": 0.5}], ["sand", 0.8, "c8b898"])
st("mopane_woodland", "some", "Mopane woodland (the Zambezi and Luangwa valleys, the Limpopo and Save lowlands, northern Botswana, Etosha and Kaokoland): mopane as far as the eye can see, tall cathedral mopane on the deep soils and a head-high grey thicket of shrub mopane on the clays, butterfly leaves turning gold and red before they fall; baobabs standing over it, leadwood and camelthorn along the drainage lines, thin grass, termite mounds.",
   [260, {"mopane": 8, "baobab": 0.12, "tropical_dry_tree": 0.8, "camel_thorn": 0.2}, 0.05],
   [1800, {"mopane": 6, "commiphora": 0.6, "tropical_dry_tree": 0.6}, 0.12],
   [8000, {"dry_grass": 4, "red_oat_grass": 1}, 0.1],
   [10, {"termite_cathedral": 1, "termite_cone": 1, "log_dry": 1.5, "granite_boulder": 0.3}], ["grit", 0.7, "9a7a5a"])
st("angolan_mopane", "dry", "The mopane and acacia country of south-western Angola and northern Namibia (Cunene, Namibe's hinterland, Ovamboland's edge, Etosha's west): shrub mopane in endless grey thickets, scattered tall mopane, camelthorn and umbrella thorn on the sand, baobabs on the rocky rises, Commiphora on the hills; sand and calcrete.",
   [120, {"mopane": 5, "camel_thorn": 1, "umbrella_thorn": 1, "baobab": 0.1}, 0.04],
   [1600, {"mopane": 5, "commiphora": 1, "rhigozum": 0.6}, 0.12],
   [8000, {"dry_grass": 4, "red_oat_grass": 0.6}, 0.08],
   [8, {"termite_cathedral_red": 0.8, "log_dry": 1, "limestone_pavement": 0.6, "granite_boulder": 0.4}], ["grit", 0.8, "a88a66"])
st("bushveld", "some", "Bushveld (the Waterberg, the Springbok Flats, the Magaliesberg, the Pilanesberg, the Bushveld basin, eastern Botswana): a dense, scrubby savanna of knob thorn, umbrella thorn and sweet thorn, marula and Combretum (the dry tropical tree), silver cluster-leaf on the sandy ground, shepherd's trees and a red bushwillow on every rocky ridge, granite and norite boulder hills, termite mounds; cattle and game farms behind wire.",
   [140, {"umbrella_thorn": 2.5, "tropical_dry_tree": 2.5, "sweet_thorn": 1.5, "silver_terminalia": 1, "shepherds_tree": 0.6, "camel_thorn": 0.4}, 0.05],
   [1000, {"tropical_dry_tree": 2, "sweet_thorn": 1.5, "umbrella_thorn": 1, "silver_terminalia": 1}, 0.1],
   [20000, {"red_oat_grass": 4, "dry_grass": 2}, 0.3],
   [10, {"termite_cathedral_red": 0.8, "termite_cone": 1, "granite_boulder": 1, "granite_red_boulder": 0.6, "log_dry": 1}], ["grass", 0.7, "9a6a44"])
st("lowveld", "some", "The Lowveld (Kruger, the Limpopo valley, Gonarezhou, Eswatini's lowveld): a savanna of marula, knob thorn and leadwood (the dry tropical tree), umbrella thorns and red bushwillow over red oat grass, mopane north of the Olifants, baobabs in the far north, fever trees and sycamore figs along the rivers, granite koppies, termite mounds.",
   [180, {"tropical_dry_tree": 4, "umbrella_thorn": 2, "mopane": 1.2, "baobab": 0.1, "sweet_thorn": 0.6, "candelabra_euphorbia": 0.1}, 0.05],
   [900, {"tropical_dry_tree": 2, "mopane": 1, "umbrella_thorn": 1}, 0.1],
   [24000, {"red_oat_grass": 5, "dry_grass": 2}, 0.3],
   [10, {"termite_cathedral_red": 0.6, "termite_cone": 1, "granite_boulder": 1, "granite_tor": 0.5, "log_savanna": 1}], ["grass", 0.7, "9a6a44"])
st("mixed_woodland_zim", "some", "The mixed woodlands of the Zimbabwe and Limpopo plateaus and the middle Zambezi's escarpments: Combretum, Terminalia, mopane and miombo trees together, umbrella thorns on the heavier soils, baobabs and candelabra euphorbias in the lower country, the grey and pink granite domes, castle kopjes and balancing rocks of the Matobo and the Great Zimbabwe country.",
   [260, {"tropical_dry_tree": 4, "miombo": 2, "mopane": 1.2, "umbrella_thorn": 1, "baobab": 0.1, "candelabra_euphorbia": 0.15}, 0.05],
   [900, {"tropical_dry_tree": 2, "mopane": 1, "commiphora": 0.4}, 0.1],
   [20000, {"red_oat_grass": 3, "dry_grass": 3}, 0.2],
   [16, {"granite_stack": 0.8, "granite_tor": 1.2, "granite_sheet": 1, "granite_boulder": 1, "termite_cathedral": 0.6, "termite_cone": 0.6, "log_savanna": 1}], ["grit", 0.7, "9a7a5a"])
st("southern_savanna_farm", "some", "Farmland of the southern African savannas (Zimbabwe's highveld, the Limpopo, the Bushveld, Botswana's east): maize before all else, sorghum and cotton in the dry country, tobacco (no picture), irrigated citrus and sugar cane in the lowveld, cattle paddocks, the old thorn trees left in the fields, eucalyptus windbreaks.",
   [30, {"umbrella_thorn": 2, "tropical_dry_tree": 2, "eucalyptus": 1}, 0.03],
   [100, {"sweet_thorn": 1, "tropical_dry_tree": 1}, 0.03],
   [42000, {"corn": 5, "sorghum": 1, "cotton": 0.5, "sugar_cane": 0.5, "pasture": 1}, 0.6],
   [2, {"termite_cone": 0.6, "granite_boulder": 0.4}], ["crop", 0.8, "8a5030"])

# ---------------- the Kalahari, the Namib and the Karoo ----------------
st("kalahari_savanna", "dry", "The Kalahari (the Central Kalahari, the Kgalagadi, the Ghanzi and Gordonia sandveld): long parallel red dunes and grey interdune streets under Kalahari grass, camelthorn standing alone or in twos and threes, shepherd's trees with white trunks, silver cluster-leaf, umbrella thorn and grey camel-thorn bush, driedoring and black thorn in the low scrub; big camelthorns and sociable weaver nests along the fossil river beds, tall red termite chimneys.",
   [100, {"camel_thorn": 4, "shepherds_tree": 1.5, "silver_terminalia": 1.5, "umbrella_thorn": 1}, 0.04],
   [900, {"rhigozum": 3, "camel_thorn": 1, "gum_arabic": 1, "shepherds_tree": 0.6, "silver_terminalia": 0.6}, 0.08],
   [16000, {"dry_grass": 4, "dune_grass": 1.5, "red_oat_grass": 0.6}, 0.2],
   [4, {"termite_cathedral_red": 1, "termite_small": 0.6, "log_arid": 1}], ["sand", 0.9, KALAHARI])
st("kalahari_woodland", "some", "The northern Kalahari's acacia woodland (Ngamiland, Khaudum, the Kalahari's wetter north and the Ghanzi ridge): camelthorn, umbrella thorn and silver cluster-leaf in an open woodland over red and grey sand, shepherd's trees, a dense shrub layer of grey thorn bush and driedoring, Kalahari grasses.",
   [160, {"camel_thorn": 3, "silver_terminalia": 2, "umbrella_thorn": 1.5, "shepherds_tree": 1}, 0.06],
   [1300, {"rhigozum": 2, "silver_terminalia": 1.5, "gum_arabic": 1.5, "camel_thorn": 1}, 0.12],
   [12000, {"dry_grass": 4, "red_oat_grass": 1}, 0.15],
   [5, {"termite_cathedral_red": 1, "termite_dome": 0.4, "log_dry": 1}], ["sand", 0.9, "b8784a"])
st("kalahari_riverbed", "dry", "A fossil river of the Kalahari (the Nossob and the Auob, the Molopo, the Okwa, Deception Valley): a broad grey-white calcrete and sand bed with the big camelthorns of the Kalahari in a line along it, their sociable weaver nests, shepherd's trees, grass on the flats, calcrete banks.",
   [120, {"camel_thorn": 6, "shepherds_tree": 1, "umbrella_thorn": 0.6}, 0.06],
   [400, {"rhigozum": 2, "camel_thorn": 0.6}, 0.05],
   [14000, {"dry_grass": 4, "red_oat_grass": 0.6}, 0.2],
   [6, {"limestone_pavement": 1.5, "log_arid": 1.5, "termite_cathedral_red": 0.4}], ["grit", 0.7, "c8bca8"])
st("kalahari_pan", "dry", "A pan of the Kalahari and the Makgadikgadi and Etosha basins: a white or grey clay and salt floor, dead flat, holding a sheet of water a few weeks a year; samphire, salt bushes and Sporobolus round the edge, and nothing on the pan itself.",
   E,
   [40, {"saltbush": 2}, 0.01],
   [600, {"samphire": 2, "dry_grass": 1}, 0.02],
   [0.2, {"log_arid": 1}], ["salt", 1.0, "e6e0d4"])
st("pan_edge_grassland", "some", "The grass and palm country round the Makgadikgadi pans: open grassland on salty soil with lone real fan palms (Hyphaene petersiana, shown by the doum palm) at the Makgadikgadi, baobabs on the old islands and on Kubu, umbrella thorns and mopane on the rises; the grass green for a few months, then grey.",
   [60, {"doum_palm": 2, "umbrella_thorn": 2, "baobab": 0.4, "mopane": 1}, 0.02],
   [300, {"rhigozum": 1, "mopane": 1, "saltbush": 1}, 0.04],
   [24000, {"dry_grass": 4, "red_oat_grass": 1, "green_tussock": 1}, 0.3],
   [3, {"granite_boulder": 0.6, "limestone_pavement": 0.6, "termite_small": 0.6}], ["grass", 0.7, "b0a080"])
st("etosha_edge", "dry", "The grass and scrub round Etosha Pan: short grass and salt-tolerant Sporobolus on white calcrete, shrub mopane and Acacia nebrownii thickets, tall mopane and umbrella and camel thorn on the rises, the ghostly moringas of the Sprokieswoud, a waterhole with a sentinel tree; no palms and no baobabs at the pan.",
   [50, {"mopane": 3, "umbrella_thorn": 2, "camel_thorn": 0.6}, 0.02],
   [400, {"mopane": 2, "rhigozum": 1, "saltbush": 1}, 0.04],
   [20000, {"dry_grass": 4, "red_oat_grass": 1, "green_tussock": 0.5}, 0.25],
   [4, {"limestone_pavement": 1.5, "termite_cathedral_red": 0.2, "log_dry": 0.5}], ["grit", 0.7, "d0c8b4"], [0.2, "e0d8c8"])
st("namib_dunes", "dry", "The Namib sand sea (Sossusvlei, the dunes south of the Kuiseb, the Skeleton Coast's ergs, the Moçâmedes dunes): tall apricot and red star dunes with nothing on them; the dune grass (Stipagrostis sabulicola) holding a few crests, nara hummocks with their spiny melons in the dune valleys near the Kuiseb and the Tsauchab.",
   E, E,
   [100, {"dune_grass": 3, "nara": 1}, 0.0],
   E, ["sand", 1.0, "d0703c"])
st("namib_gravel", "dry", "The Namib's gravel plains (the Welwitschia flats behind Swakopmund, the Skeleton Coast's plains, the Namib-Naukluft's inner plains): pale gravel and quartz under a crust of orange and grey lichen, ephemeral grass that greens after the rare rain, welwitschias in the fog belt north of the Kuiseb lying in their shredded leaves, granite and dolerite inselbergs (Spitzkoppe, Vogelfederberg).",
   E,
   [12, {"welwitschia": 2, "saltbush": 0.5}, 0.0],
   [1200, {"dry_grass": 3, "dune_grass": 1}, 0.0],
   [8, {"quartz_blow": 1.5, "granite_red_boulder": 1, "granite_red_tor": 0.3, "basalt_rock": 1, "road_marker": 0.2}], ["grit", 0.9, "b8a890"], [0.5, "8a7a68"])
st("namib_river", "dry", "A river of the Namib (the Kuiseb, the Swakop, the Tsauchab, the Hoanib, the Hoarusib and the Ugab): a ribbon of green across the desert, big camelthorns and ana trees (Faidherbia albida), wild tamarisk and Salvadora, reeds at the springs, where desert elephants walk; the dead camelthorns of the vleis where the river no longer reaches.",
   [160, {"camel_thorn": 4, "faidherbia": 2, "tamarisk": 1.5, "dead_tree": 0.4}, 0.04],
   [300, {"tamarisk": 1, "saltbush": 1}, 0.05],
   [3000, {"dry_grass": 2, "reeds": 1, "dune_grass": 0.6}, 0.05],
   [6, {"log_arid": 2, "driftwood": 0.3}], ["sand", 0.8, "c8b090"])
st("skeleton_coast", "dry", "The Skeleton Coast and the Namib's shore: grey-green surf on a beach of sand and pebbles, fog most mornings, gravel plains and salt pans behind, seals and wrecks, whale bones and driftwood, saltbush and dollar bush and nothing else.",
   E,
   [40, {"saltbush": 2}, 0.0],
   [1500, {"samphire": 1, "dune_grass": 1, "dry_grass": 0.5}, 0.0],
   [6, {"driftwood": 3, "varnished_boulders": 0.6}], ["sand", 1.0, "c8bca0"])
st("kaokoveld", "dry", "The Kaokoveld and Damaraland's desert edge (the Etendeka, the Huab, the Hartmann and Marienfluss valleys, Angola's Iona): red and black basalt mesas and granite mountains, gravel plains with grass after rain, Euphorbia and Commiphora on the slopes, a lone moringa or mopane, welwitschias on the plains of the north.",
   [20, {"mopane": 2, "umbrella_thorn": 1}, 0.002],
   [100, {"commiphora": 2, "welwitschia": 0.5, "rhigozum": 1}, 0.0],
   [4000, {"dry_grass": 3}, 0.0],
   [60, {"basalt_rock": 2, "basalt_heap": 1, "granite_red_boulder": 1, "varnished_boulders": 1, "talus": 1}], ["grit", 0.9, "7a5444"], [0.55, "6a4a3c"])
st("namibian_escarpment", "dry", "The Namibian escarpment and highland savanna (Damaraland, the Erongo and Brandberg, the Khomas Hochland, the Naukluft): rocky hills and plateaus with a thin cover of Commiphora, mopane in the north, umbrella and camel thorn, Euphorbia, tufts of grass; granite inselbergs and quartzite, dolomite and schist ridges.",
   [60, {"mopane": 2, "umbrella_thorn": 2, "camel_thorn": 1, "shepherds_tree": 0.5}, 0.015],
   [700, {"commiphora": 3, "rhigozum": 2, "mopane": 1, "boscia_shrub": 0.5}, 0.06],
   [8000, {"dry_grass": 4, "red_oat_grass": 0.6}, 0.08],
   [40, {"granite_red_boulder": 1.5, "granite_red_tor": 0.6, "sandstone_rock": 1, "talus": 1.5, "basalt_rock": 0.6, "termite_cathedral_red": 0.3}], ["grit", 0.8, "8a6448"], [0.4, "7a5a44"])
st("nama_karoo", "dry", "The Nama Karoo (the Great Karoo, Bushmanland, the Upper Karoo, southern Namibia's plains): a grey-green dwarf shrubland of Pentzia, Eriocephalus and Pteronia (the Karoo bush) and grass tufts, knee-high to the horizon, driedoring on the sandier ground, flat-topped dolerite koppies, a windmill and a stone kraal; sweet thorn and karee only along the dry river beds.",
   [10, {"sweet_thorn": 1, "karee": 1}, 0.002],
   [3000, {"karoo_bush": 6, "rhigozum": 1.5}, 0.15],
   [18000, {"dry_grass": 3, "karoo_bush": 2}, 0.15],
   [24, {"basalt_rock": 2, "basalt_heap": 1, "sandstone_rock": 0.6, "talus": 0.6, "prickly_pear": 0.3, "agave": 0.2}], ["grit", 0.8, "a88a6a"], [0.35, "6a5a4e"])
st("karoo_river", "dry", "A river of the Karoo and the Kalahari's southern edge (the Orange's tributaries, the Sak, the Fish, the Molopo's lower course): a line of sweet thorn and karee, wild tamarisk and camelthorn in the north, dry sand and reed beds, sheep at the water, planted willows and poplars at the farmsteads and up the Highveld and Lesotho streams; the only trees for fifty kilometres.",
   [220, {"sweet_thorn": 4, "karee": 2, "tamarisk": 1, "camel_thorn": 1, "river_willow": 0.6}, 0.06],
   [400, {"rhigozum": 1, "karoo_bush": 1}, 0.05],
   [10000, {"dry_grass": 3, "reeds": 1}, 0.1],
   [6, {"log_arid": 2, "basalt_rock": 0.6}], ["sand", 0.7, "b8a080"])
st("gariep_desert", "dry", "The Gariep (southern Namibia's Nama country, the Orange River's gorge country, the Richtersveld's north and Bushmanland's edge): stony plains and black hills with a sparse cover of driedoring, Karoo bushes and grass tufts, quiver trees standing on the rocky slopes and ridges, Euphorbia; camelthorn and wild tamarisk in the rivers.",
   [30, {"quiver_tree": 3, "shepherds_tree": 0.5, "camel_thorn": 1}, 0.01],
   [700, {"rhigozum": 3, "karoo_bush": 3, "quiver_tree": 0.3}, 0.06],
   [4000, {"dry_grass": 3, "dune_grass": 1, "karoo_bush": 1}, 0.05],
   [40, {"basalt_rock": 1.5, "granite_red_boulder": 1, "varnished_boulders": 1.5, "talus": 1, "sandstone_rock": 0.6}], ["grit", 0.9, "8a6a54"], [0.5, "5e4a40"])
st("quiver_tree_hills", "dry", "The rocky hills of the Gariep and Namaqualand where the quiver trees grow (the Keetmanshoop dolerite, the Gannabos and Kenhardt hills, Namaqualand's granite domes): golden-trunked quiver trees in dozens, Euphorbia and dwarf succulents among black or pink boulders.",
   [140, {"quiver_tree": 6, "tree_aloe": 0.3, "shepherds_tree": 0.3}, 0.04],
   [600, {"karoo_bush": 3, "rhigozum": 1, "tree_aloe": 0.5}, 0.06],
   [3000, {"dry_grass": 2, "karoo_bush": 1}, 0.05],
   [140, {"basalt_heap": 2, "basalt_rock": 2, "granite_boulder": 1.5, "granite_sheet": 0.6, "talus": 1}], ["rock", 0.8, "4a4038"], [0.55, "3e3632"])
st("succulent_karoo", "dry", "The Succulent Karoo (Namaqualand, the Knersvlakte, the Tanqua, the Little Karoo, the Richtersveld): a low, open shrubland of vygies, crassulas and dwarf succulent shrubs (shown by the Karoo bush), knee-high and sparse, white quartz-pebble fields with stone plants, granite domes; an orange and white carpet of daisies after a good winter rain (no picture), quiver trees on the rocky hills of the north.",
   [10, {"quiver_tree": 2, "tree_aloe": 0.4, "karee": 1}, 0.002],
   [2400, {"karoo_bush": 6, "rhigozum": 0.6, "quiver_tree": 0.15, "tree_aloe": 0.2}, 0.12],
   [8000, {"karoo_bush": 2, "dry_grass": 2, "restio": 0.3}, 0.1],
   [30, {"quartz_blow": 2, "granite_boulder": 1.5, "granite_sheet": 0.6, "sandstone_rock": 0.6, "talus": 0.6}], ["grit", 0.8, "b0a088"], [0.4, "d8d0c0"])
st("karoo_farm", "dry", "Irrigated farms in the Karoo and along the Orange (Upington, Kakamas, Augrabies, Aussenkehr, the Olifants at Vredendal): lucerne and wheat, vineyards and date palms (vines no picture), poplar and karee windbreaks, then the bare veld again at the canal's edge.",
   [40, {"date_palm": 1.5, "karee": 1.5, "river_willow": 1.5, "eucalyptus": 0.5}, 0.05],
   [60, {"karoo_bush": 1}, 0.03],
   [40000, {"hay_meadow": 4, "wheat": 2, "pasture": 0.5}, 0.6],
   [1, {"basalt_rock": 0.5}], ["crop", 0.8, "9a7a58"])

# ---------------- the Cape, the Drakensberg and the eastern coast ----------------
st("fynbos", "dry", "Fynbos (the Cape Peninsula, the Cederberg, the Hottentots Holland, the Langeberg and the Outeniqua, the Agulhas plain): a dense, fine-leaved evergreen shrubland of proteas (the king protea and its tall cream-flowered kin), ericas in pink and white and red, and Cape reeds doing the grass's work, chest-high and pushing in on the track; grey Table Mountain sandstone in ledges and buttresses, granite at the coast; burnt and black for a year after a fire.",
   [10, {"tropical_dry_tree": 1}, 0.002],
   [3500, {"fynbos_heath": 5, "king_protea": 3, "restio": 2}, 0.2],
   [16000, {"restio": 4, "dry_grass": 1, "green_tussock": 1}, 0.15],
   [30, {"sandstone_rock": 2, "sandstone_ledge": 1, "granite_boulder": 1, "talus": 0.6}], ["grit", 0.7, "8a8068"], [0.3, "8a8478"])
st("renosterveld", "some", "Renosterveld (the Swartland, the Overberg, the Breede valley, the Roggeveld's edge): a grey, small-leaved shrubland of renosterbos (shown by the Karoo bush) with grasses, bulbs and a few proteas, on the shale lowlands that are now almost all wheat; a few Cape reeds.",
   [10, {"karee": 1, "sweet_thorn": 0.5}, 0.002],
   [2500, {"karoo_bush": 5, "fynbos_heath": 1, "king_protea": 0.3}, 0.15],
   [20000, {"dry_grass": 3, "restio": 1, "green_tussock": 1}, 0.2],
   [10, {"sandstone_rock": 1, "basalt_rock": 0.4, "talus": 0.4}], ["grit", 0.6, "8a7a60"])
st("cape_wheat_farm", "some", "The wheatlands of the Western Cape (the Swartland and the Overberg): rolling hills of wheat, barley and canola green in winter and gold in summer, sheep on the stubble, vineyards and orchards in the valleys (no pictures), blue gum and stone pine windbreaks, renosterveld kept on the steep ground.",
   [20, {"eucalyptus": 3, "aleppo_pine": 1, "karee": 0.5}, 0.02],
   [60, {"karoo_bush": 1}, 0.02],
   [42000, {"wheat": 6, "pasture": 1.5, "hay_meadow": 0.5}, 0.7],
   [1, {"sandstone_rock": 0.5}], ["crop", 1.0, "b09a60"])
st("cape_coast", "some", "The Cape's sandy coast (the West Coast's strandveld, the Agulhas and Overberg dunes, Alexandria's dunefield): low wind-clipped strandveld scrub and milkwood thicket on white dunes, Cape reeds and dune grass, granite and sandstone at the points, kelp and driftwood on the beaches.",
   [10, {"tropical_dry_tree": 1}, 0.002],
   [1200, {"fynbos_heath": 3, "karoo_bush": 2, "boscia_shrub": 0.6, "restio": 0.6}, 0.08],
   [6000, {"restio": 2, "dune_grass": 2, "cordgrass": 0.6}, 0.08],
   [6, {"driftwood": 1.5, "granite_boulder": 1, "sandstone_rock": 0.6}], ["sand", 1.0, "e6e0d2"])
st("albany_thicket", "dry", "The Albany thicket (the Sundays and Fish river valleys, the Baviaanskloof, Addo): a dense evergreen succulent thicket 2-4 m high of spekboom and Euphorbia, Portulacaria and Pappea (shown by the Karoo bush and the dry tropical tree), tall tree euphorbias (Euphorbia triangularis and tetragona, shown by the candelabra euphorbia) standing out of it, bitter aloes in their orange winter flower, sweet thorn on the flats; prickly pear and agave run wild.",
   [80, {"candelabra_euphorbia": 3, "sweet_thorn": 2, "tropical_dry_tree": 1}, 0.04],
   [3000, {"karoo_bush": 3, "tropical_dry_tree": 2, "tree_aloe": 1.5, "boscia_shrub": 1, "prickly_pear": 0.3}, 0.2],
   [8000, {"dry_grass": 2, "red_oat_grass": 1, "karoo_bush": 1}, 0.1],
   [16, {"sandstone_rock": 1, "talus": 1, "agave": 0.4, "log_dry": 0.6}], ["grit", 0.6, "8a6a50"])
st("eastern_cape_savanna", "some", "The thornveld of the Eastern Cape and the Natal valleys (the Kei, the Tugela and Mzimkulu valley bushveld, the Albany grassland's edge): sweet thorn savanna on red grass, valley thicket with tree euphorbias and aloes on the steep sides, wild olive and karee, round huts and cattle.",
   [180, {"sweet_thorn": 4, "candelabra_euphorbia": 1, "tropical_dry_tree": 1, "olive": 0.5, "umbrella_thorn": 0.6, "karee": 0.5}, 0.04],
   [900, {"sweet_thorn": 1.5, "tree_aloe": 1, "tropical_dry_tree": 1, "karoo_bush": 0.6}, 0.08],
   [26000, {"red_oat_grass": 5, "dry_grass": 2}, 0.3],
   [8, {"sandstone_rock": 1, "basalt_rock": 0.6, "granary": 0.2, "termite_small": 0.4}], ["grass", 0.7, "8a5a3a"])
st("highveld_grassland", "some", "The Highveld grassland (the Free State, Mpumalanga's highveld, the Witwatersrand, Lesotho's lowlands): rolling treeless grassland of red grass (Themeda) green in summer and straw and frost-white in winter, quartzite and sandstone ridges, blue gum and willow windbreaks round the farmhouses and karee by the dams.",
   [10, {"eucalyptus": 2, "karee": 1, "river_willow": 0.5}, 0.003],
   [200, {"karoo_bush": 1, "sweet_thorn": 0.5}, 0.03],
   [40000, {"red_oat_grass": 6, "green_tussock": 2, "dry_grass": 1}, 0.6],
   [6, {"sandstone_rock": 1, "sandstone_buff_ledge": 0.6, "quartz_blow": 0.3, "termite_small": 1, "ant_mound": 0.3}], ["grass", 0.9, "8a7a50"])
st("highveld_farm", "some", "The maize triangle of the Highveld (the Free State and Mpumalanga): maize, sunflower and soy (shown by maize and wheat) in great fields, wheat in the eastern Free State, cattle on the veld, blue gum and willow windbreaks, a windmill.",
   [10, {"eucalyptus": 3, "river_willow": 1}, 0.01],
   [30, {"sweet_thorn": 1}, 0.01],
   [44000, {"corn": 6, "wheat": 2, "pasture": 1}, 0.7],
   [1, {"sandstone_rock": 0.3}], ["crop", 1.0, "9a7a4a"])
st("drakensberg_grassland", "some", "The montane grassland of the Drakensberg and Lesotho's foothills (about 1800-2900 m): steep grassy slopes of Themeda and Festuca, golden in winter, under cream and red Clarens sandstone cliffs and black basalt, Leucosidea scrub and tree ferns in the kloofs, ouhout and heath on the screes; Basotho villages and stone kraals.",
   [10, {"tropical_dry_tree": 1, "tree_fern": 0.5}, 0.003],
   [400, {"fynbos_heath": 1.5, "karoo_bush": 1, "tree_heath": 0.5}, 0.05],
   [36000, {"red_oat_grass": 4, "green_tussock": 3, "dry_grass": 1}, 0.5],
   [30, {"sandstone_buff_rock": 1.5, "sandstone_red_rock": 1, "basalt_rock": 1.5, "talus": 1}], ["grass", 0.8, "7a6a48"], [0.2, BASALT])
st("drakensberg_alpine", "some", "The high Drakensberg and the roof of Lesotho (about 2900 m and up): a cold basalt plateau of tussock grass, Helichrysum and Erica heath (shown by the fynbos heath), cushion bogs in the valleys, frost-heaved ground, snow in winter.",
   [0, {}],
   [800, {"fynbos_heath": 3, "karoo_bush": 1}, 0.06],
   [30000, {"green_tussock": 5, "dry_grass": 2}, 0.4],
   [80, {"basalt_rock": 3, "basalt_heap": 1, "talus": 2}], ["grass", 0.7, "6a6448"], [0.4, BASALT])
st("eastern_highland_farm", "some", "Farms of the eastern highlands of southern Africa (Lesotho's and the Drakensberg's foothills, Zimbabwe's eastern highlands, the Malawi and Zambian highlands, the Angolan plateau): maize, potatoes and wheat, kraals and pasture, pine and blue-gum plantations on the slopes, round huts.",
   [30, {"eucalyptus": 3, "aleppo_pine": 1.2, "tropical_dry_tree": 0.5}, 0.03],
   [100, {"tree_fern": 0.2, "karoo_bush": 0.5}, 0.02],
   [40000, {"corn": 5, "wheat": 1.5, "pasture": 2}, 0.6],
   [3, {"granary": 0.5, "sandstone_rock": 0.6, "basalt_rock": 0.6}], ["crop", 0.8, "7a5a3a"])
st("knysna_forest", "wet", "The southern Cape and Amatole forests (Knysna, Tsitsikamma, the Amatole and Hogsback): tall evergreen forest of Outeniqua and real yellowwoods (shown by the African juniper, the nearest needled conifer), stinkwood, ironwood and white pear, tree ferns in the gorges, Old Man's Beard; pine plantations and fynbos round it.",
   [520, {"rainforest_canopy": 5, "african_juniper": 2, "tree_fern": 0.4}],
   [600, {"tree_fern": 1, "tropical_dry_tree": 1.5}, 0.2],
   [6000, {"green_tussock": 2, "bracken": 1, "restio": 0.3}],
   [36, {"log_wet": 4, "sandstone_rock": 1}], ["leaves", 1.0, "4a3a28"])
st("natal_coastal_forest", "some", "The coastal forest and grassland of KwaZulu-Natal and the Pondoland and Transkei coast: dune forest of milkwood and coast silver oak 12-16 m high (the dry tropical tree and the rain forest canopy), Natal wild bananas (Strelitzia nicolai) in clumps, wild date palms, coastal grassland on the hills, sandstone gorges in Pondoland.",
   [380, {"tropical_dry_tree": 4, "rainforest_canopy": 2, "strelitzia": 1, "wild_date_palm": 0.6}, 0.05],
   [800, {"strelitzia": 1, "tropical_dry_tree": 2}, 0.1],
   [16000, {"green_tussock": 3, "red_oat_grass": 1.5}, 0.2],
   [12, {"log_dry": 1.5, "sandstone_rock": 1}], ["jungle", 0.7, "6a4a30"])
st("natal_coastal_grassland", "some", "The open hills of the Natal and Pondoland coast: coastal grassland with clumps of Strelitzia and wild date palm, forest in the valleys, round huts and cattle, eucalyptus woodlots.",
   [40, {"tropical_dry_tree": 2, "strelitzia": 1.5, "wild_date_palm": 1, "eucalyptus": 1}, 0.02],
   [300, {"tropical_dry_tree": 1, "strelitzia": 0.5}, 0.04],
   [36000, {"red_oat_grass": 3, "green_tussock": 3}, 0.5],
   [3, {"granary": 0.4, "sandstone_rock": 0.6}], ["grass", 0.8, "7a6a40"])
st("natal_cane_farm", "some", "The sugar country of the south-east (the KwaZulu-Natal coast, Maputaland and the Pongola, Mozambique's Xinavane and Marromeu): sugar cane on every hill to the horizon, eucalyptus and pine plantations inland, bananas and pineapples (no picture), strelitzia and wild date palms in the gullies.",
   [30, {"eucalyptus": 3, "strelitzia": 1, "wild_date_palm": 0.5}, 0.03],
   [60, {"strelitzia": 1, "banana": 0.5}, 0.02],
   [44000, {"sugar_cane": 7, "banana": 0.1, "pasture": 0.5}, 0.7],
   [1, {"log_dry": 0.3}], ["crop", 1.0, "7a5a3a"])
st("maputaland_woodland", "some", "Maputaland and the southern Mozambique coastal plain: sand forest and dry woodland on old dunes, lala palm (Hyphaene coriacea, shown by the doum palm) savanna and grassland on the flats, wild date palms and fever trees by the pans and lakes, strelitzia at the coast, Kosi Bay's raffia palms; red and white sand.",
   [200, {"tropical_dry_tree": 4, "doum_palm": 1.5, "wild_date_palm": 0.6, "fever_tree": 0.4, "strelitzia": 0.3, "umbrella_thorn": 0.6}, 0.04],
   [700, {"doum_palm": 1, "tropical_dry_tree": 2}, 0.08],
   [26000, {"red_oat_grass": 3, "green_tussock": 2, "dry_grass": 1}, 0.4],
   [6, {"log_dry": 1, "termite_cone": 0.6}], ["sand", 0.8, "c0a888"])
st("southern_mangrove_forest", "some", "The forest behind the mangroves of the Natal and Transkei estuaries: dune forest with Strelitzia, wild date palm and coast silver oak on the dry ground; the mangroves (Avicennia and Bruguiera) are the estuary's tidal swamp.",
   [400, {"tropical_dry_tree": 3, "strelitzia": 1, "wild_date_palm": 1}, 0.05],
   [600, {"strelitzia": 1, "tropical_dry_tree": 1}, 0.1],
   [12000, {"green_tussock": 3, "cordgrass": 1}, 0.2],
   [8, {"log_river": 1, "driftwood": 1}], ["sand", 0.7, "c0b090"])

# ---------------- the southern and Angolan highlands ----------------
st("montane_grassland", "some", "The montane grassland of the southern African highlands (the Nyika and Kitulo plateaus, the Mafinga and the Viphya, Nyanga, Chimanimani and Mulanje's tops, the Angolan highlands' Mount Moco): rolling grass and bracken with flowers and orchids in the rains, patches of forest in the hollows, tree heath and protea-like shrubs (the fynbos heath) on the ridges, quartzite and granite outcrops.",
   [20, {"rainforest_canopy": 1, "african_juniper": 0.5, "tree_heath": 0.5}, 0.005],
   [600, {"fynbos_heath": 1.5, "tree_heath": 1, "bracken": 0.5}, 0.05],
   [36000, {"red_oat_grass": 3, "green_tussock": 3, "bracken": 0.6}, 0.5],
   [30, {"granite_boulder": 1, "granite_sheet": 0.6, "quartz_blow": 0.6, "sandstone_buff_rock": 1}], ["grass", 0.8, "6a6a44"])
st("mulanje_cedar_forest", "wet", "The montane forest of Mulanje and the southern highlands: Mulanje cedar (Widdringtonia, shown by the African juniper) and Podocarpus over evergreen forest in the ravines, tree ferns, bare granite domes and slabs streaked black above.",
   [420, {"african_juniper": 4, "rainforest_canopy": 3, "tree_fern": 0.5}],
   [500, {"tree_fern": 1, "tree_heath": 0.5, "tropical_dry_tree": 1}, 0.15],
   [8000, {"green_tussock": 2, "bracken": 1}],
   [40, {"granite_sheet": 1.5, "granite_mossy": 1, "log_wet": 2}], ["needles", 0.9, "4a3a28"])
st("plantation_hills", "some", "The plantation country of the eastern highlands (Nyanga, Chimanimani, the Viphya, Mpumalanga's escarpment, the KwaZulu-Natal midlands): blocks of pine (Pinus patula and elliottii, shown by the Aleppo pine) and blue gum and wattle (the eucalyptus) on the hills, firebreaks of grass, remnant forest in the gorges, quartzite crags.",
   [400, {"aleppo_pine": 3.5, "eucalyptus": 3, "rainforest_canopy": 0.5}, 0.05],
   [300, {"bracken": 1, "tree_fern": 0.2}, 0.05],
   [16000, {"green_tussock": 2, "red_oat_grass": 2, "bracken": 1}, 0.2],
   [16, {"log_dry": 2, "quartz_blow": 0.6, "sandstone_buff_rock": 1}], ["litter", 0.8, "6a5038"])
st("angolan_scarp", "some", "The Angolan escarpment and coastal plain (Cuanza Sul, Benguela, Namibe's north, the Gabela and Seles): baobabs in their thousands on the dry coastal plain, candelabra euphorbias (Euphorbia conspicua) standing among them, dry thicket and Commiphora; up the scarp a semi-deciduous forest of the coffee country, oil palms, then miombo and grass on the plateau's edge.",
   [180, {"baobab": 0.6, "tropical_dry_tree": 4, "candelabra_euphorbia": 1.2, "rainforest_canopy": 1, "oil_palm": 0.4}, 0.04],
   [900, {"tropical_dry_tree": 2, "commiphora": 2}, 0.1],
   [16000, {"dry_grass": 3, "gamba_grass": 1, "red_oat_grass": 1}, 0.2],
   [12, {"limestone_pavement": 0.6, "granite_boulder": 1, "termite_cathedral_red": 0.6, "log_dry": 1}], ["grit", 0.7, "9a6a48"])
st("angolan_highland_forest", "wet", "The Afromontane forest patches of the Angolan highlands (Mount Moco, the Bailundo and Huambo highlands, Kumbira): small evergreen forests in sheltered ravines with Podocarpus and tree ferns, in a sea of grass.",
   [480, {"rainforest_canopy": 5, "african_juniper": 1.5, "tree_fern": 0.5}],
   [500, {"tree_fern": 0.6, "tropical_dry_tree": 1.5}, 0.15],
   [8000, {"green_tussock": 2, "bracken": 1}],
   [30, {"log_wet": 3, "granite_mossy": 1}], ["jungle", 1.0, "4a3a28"])

# ---------------- the highlands of Cameroon and Nigeria ----------------
st("grassfields", "some", "The Bamenda and Adamawa grassfields and the Mambilla and Obudu plateaus: rolling grass of Sporobolus and Hyparrhenia grazed by Fulani cattle, raffia palms in every valley (shown by the oil palm), eucalyptus woodlots and hedges of planted trees round compounds, forest only in the ravines, basalt and granite outcrops.",
   [40, {"eucalyptus": 2, "oil_palm": 1.5, "rainforest_canopy": 1, "tropical_dry_tree": 1}, 0.02],
   [300, {"tropical_dry_tree": 1, "bracken": 0.5}, 0.04],
   [36000, {"green_tussock": 3, "gamba_grass": 2, "pasture": 2, "bracken": 0.4}, 0.5],
   [8, {"basalt_rock": 1, "granite_boulder": 1, "termite_small": 0.4}], ["grass", 0.8, "6a5a3a"])
st("grassfields_farm", "some", "Farms of the Cameroon highlands and the Nigerian plateaus: maize, beans, potatoes and cocoyam (shown by maize), plantains and bananas, coffee on the slopes (no picture), raffia palms in the valleys, eucalyptus.",
   [40, {"eucalyptus": 2, "oil_palm": 1.5, "tropical_dry_tree": 1}, 0.03],
   [100, {"banana": 1.5}, 0.03],
   [42000, {"corn": 4, "banana": 0.11, "cassava": 1}, 0.6],
   [2, {"granary": 0.3}], ["crop", 0.8, "6a3a28"])
st("cameroon_montane_forest", "wet", "The montane forest of the Cameroon line (Mount Cameroon, Bioko's peaks, Mount Oku, the Bamboutos, the Rumpi hills; about 1500-2400 m): a lower, mossier forest of Podocarpus (shown by the African juniper), Prunus, Schefflera and Syzygium, tree ferns and Lobelia columnaris in the clearings, bamboo on Oku.",
   [480, {"rainforest_canopy": 4, "african_juniper": 2, "tree_fern": 0.6, "tree_heath": 0.3}],
   [700, {"tree_fern": 1.5, "tropical_dry_tree": 1, "bamboo": 0.3}, 0.2],
   [8000, {"green_tussock": 2, "bracken": 1}],
   [40, {"log_wet": 3, "basalt_rock": 1, "granite_mossy": 0.6}], ["moss", 0.8, "3f5a2c"])
st("cameroon_summit", "some", "The top of Mount Cameroon (about 2400 m to 4040 m): montane grassland of tussocks and everlastings under the summit, then bare black and red scoria, cinder cones and the lava flows of 1999 and 2000, steaming fissures; the tree heath at the forest's edge.",
   [6, {"tree_heath": 1}, 0.0],
   [300, {"tree_heath": 2, "fynbos_heath": 1}, 0.02],
   [12000, {"green_tussock": 4, "dry_grass": 2}, 0.1],
   [120, {"lava_aa": 3, "basalt_rock": 2, "basalt_heap": 1, "talus": 1}], ["clinker", 0.8, "3a2a26"], [0.5, "4a2e28"])
st("jos_plateau", "some", "The Jos Plateau: open grassland and farmland on a high granite plateau, tors and boulder hills of grey granite, old tin mine ponds and spoil, eucalyptus woodlots, a little montane forest in the ravines.",
   [30, {"eucalyptus": 2, "tropical_dry_tree": 1.5, "shea": 0.5}, 0.02],
   [300, {"tropical_dry_tree": 1, "boscia_shrub": 0.5}, 0.04],
   [30000, {"gamba_grass": 2, "dry_grass": 2, "green_tussock": 2}, 0.4],
   [40, {"granite_tor": 2, "granite_stack": 1, "granite_boulder": 2, "granite_sheet": 0.6}], ["grass", 0.7, "8a6a4a"])
st("mandara_hills", "some", "The Mandara mountains and the Kapsiki: terraced fields of sorghum and millet up every slope between granite boulders, volcanic plugs standing like towers (Rhumsiki), Mafa and Kapsiki compounds of round huts and granaries, a few Faidherbia, baobabs and Khaya in the fields.",
   [60, {"faidherbia": 2, "baobab": 0.6, "tropical_dry_tree": 1.5, "balanites": 0.5}, 0.03],
   [300, {"boscia_shrub": 1, "tropical_dry_tree": 1}, 0.04],
   [36000, {"sorghum": 3, "pearl_millet": 2, "sahel_grass": 2, "dry_grass": 1}, 0.5],
   [40, {"granite_boulder": 2.5, "granite_tor": 1.5, "basalt_rock": 1, "granary": 1}], ["grit", 0.7, "8a6a4a"], [0.2, "7a6a5a"])

# ---------------- Madagascar ----------------
st("madagascar_rainforest", "wet", "The eastern rain forest of Madagascar (Masoala, Ranomafana, Andasibe, Marojejy): dense evergreen forest 25-30 m high, a mixed canopy of hundreds of species (the rain forest canopy), Pandanus and palms, tree ferns and bamboo in the hills, traveller's palms in every gap; lemurs.",
   [560, {"rainforest_canopy": 8, "travellers_palm": 0.4, "tree_fern": 0.3, "tropical_dry_tree": 0.6}],
   [600, {"tree_fern": 1, "tropical_dry_tree": 1, "bamboo": 0.4, "travellers_palm": 0.3}, 0.2],
   [4000, {"green_tussock": 2, "bracken": 0.6}],
   [30, {"log_wet": 4, "granite_mossy": 1}], ["jungle", 1.0, "4a3a28"])
st("savoka", "wet", "The savoka of eastern Madagascar: the regrowth after tavy slash-and-burn, a scrub of traveller's palms, Harungana and guava, bracken and Aframomum, rice paddies in every valley and steep hill rice; the forest gone to the ridges.",
   [120, {"travellers_palm": 5, "tropical_dry_tree": 2, "rainforest_canopy": 0.6}, 0.06],
   [800, {"travellers_palm": 2, "tropical_dry_tree": 2, "bamboo": 0.4}, 0.12],
   [30000, {"green_tussock": 3, "bracken": 2, "elephant_grass": 1}, 0.4],
   [6, {"log_wet": 1.5, "granite_boulder": 0.6}], ["grass", 0.7, "8a4a30"])
st("madagascar_paddy", "wet", "Rice country of Madagascar (the Alaotra, the plateau valleys, the east coast's plains, the Betsiboka): terraced and flat paddies in every valley, green or flooded or stubble by the season, red earth dykes, eucalyptus and pine on the bare hills above, traveller's palms and bananas round the villages.",
   [30, {"eucalyptus": 2, "aleppo_pine": 0.5, "travellers_palm": 1, "tropical_dry_tree": 1}, 0.02],
   [60, {"banana": 1, "travellers_palm": 0.5}, 0.02],
   [44000, {"rice_paddy": 6, "cassava": 1, "corn": 1}, 0.7],
   [1, {"granite_boulder": 0.4}], ["crop", 0.8, "8a4a30"])
st("highland_grassland_mg", "some", "The grass country of Madagascar's high plateau (Imerina, Betsileo, Ankaratra's foot, the Horombe): rolling red-earth hills under a thin, burnt grass, lavaka gullies tearing the hillsides, eucalyptus and pine woodlots, tapia woodland (Uapaca bojeri, shown by the miombo tree) on the western slopes, granite domes and whalebacks standing out of it, paddies in every valley.",
   [40, {"eucalyptus": 3, "aleppo_pine": 1, "miombo": 1, "tropical_dry_tree": 0.5}, 0.01],
   [200, {"tropical_dry_tree": 1}, 0.02],
   [36000, {"dry_grass": 3, "red_oat_grass": 2, "green_tussock": 1}, 0.5],
   [20, {"granite_sheet": 2, "granite_boulder": 1.5, "granite_tor": 0.6}], ["grass", 0.7, "a0583a"], [0.1, "a0583a"])
st("tapia_woodland", "some", "The tapia woodland and forest remnants of the plateau's western slopes and the Isalo: low evergreen tapia trees (Uapaca bojeri, shown by the miombo tree) over grass, with forest in the valleys and the ruiniform sandstone of the Isalo.",
   [260, {"miombo": 4, "rainforest_canopy": 1, "tropical_dry_tree": 1}],
   [500, {"tropical_dry_tree": 1, "fynbos_heath": 0.4}, 0.08],
   [20000, {"dry_grass": 2, "red_oat_grass": 2}],
   [20, {"sandstone_red_rock": 1.5, "granite_boulder": 1, "log_dry": 1}], ["leaves", 0.6, "8a5a3a"])
st("ericoid_thicket", "some", "The ericoid thickets of Madagascar's high mountains (Ankaratra, Andringitra, Tsaratanana, about 2000 m and up): a dense heath of Philippia and Erica (the tree heath and the fynbos heath), Helichrysum and Vaccinium on granite, grass on the plateaus, bare domes of grey rock.",
   [60, {"tree_heath": 3}, 0.03],
   [2500, {"tree_heath": 3, "fynbos_heath": 3}, 0.2],
   [16000, {"green_tussock": 3, "dry_grass": 1}, 0.2],
   [40, {"granite_sheet": 2, "granite_boulder": 1.5, "talus": 0.6}], ["grit", 0.6, "6a6050"], [0.3, "7a7268"])
st("madagascar_dry_forest", "some", "The dry deciduous forest of western Madagascar (Kirindy, Ankarafantsika, the Menabe, Bemaraha's foot): a forest of trees 10-15 m, bare and grey for half the year, with the fat-trunked baobabs (Adansonia za and madagascariensis, shown by the baobab) and in the Menabe the tall column of Grandidier's baobab standing over it, dry thicket and lianas beneath, red and white sand.",
   [340, {"tropical_dry_tree": 6, "grandidier_baobab": 0.12, "baobab": 0.15, "rainforest_canopy": 0.6}],
   [900, {"tropical_dry_tree": 2, "commiphora": 1}, 0.1],
   [6000, {"dry_grass": 2, "green_tussock": 1}],
   [20, {"log_dry": 3, "limestone_karren": 0.4}], ["leaves", 0.7, "8a6a48"])
st("menabe_savanna", "some", "The burnt grass country of western Madagascar (the Menabe's paddies and meadows, the Betsiboka and Mahavavy plains, the Sambirano's edge): Heteropogon grass burnt every year, satrana fan palms (Bismarckia and Hyphaene, shown by the doum palm), Ziziphus and Tamarind (the dry tropical tree), and Grandidier's baobabs standing alone, the survivors of the cleared forest round Morondava.",
   [40, {"doum_palm": 3, "tropical_dry_tree": 2, "grandidier_baobab": 0.4, "baobab": 0.3}, 0.015],
   [200, {"tropical_dry_tree": 1}, 0.02],
   [36000, {"red_oat_grass": 3, "dry_grass": 3}, 0.5],
   [4, {"termite_small": 0.4, "log_dry": 0.4}], ["grass", 0.8, "a87048"])
st("tsingy", "dry", "The tsingy of Bemaraha, Ankarana and Namoroka: a forest of grey limestone blades and needles, razor-sharp, with dry forest and baobabs down in the fissures and canyons and nothing on the stone itself.",
   [80, {"tropical_dry_tree": 3, "baobab": 0.6}, 0.02],
   [300, {"tropical_dry_tree": 1, "commiphora": 1}, 0.03],
   [1000, {"dry_grass": 1}, 0.0],
   [260, {"limestone_karren": 6, "limestone_pavement": 1, "talus": 0.5}], ["rock", 0.9, "7a7670"], [0.4, "8a8680"])
st("spiny_forest", "dry", "The spiny forest of southern Madagascar (Ifaty, Berenty's edge, the Mahafaly and Androy plateaus): a strange grey thicket of octopus trees (Didierea) and the tall wands of Alluaudia, fat-trunked baobabs (Adansonia za and rubrostipa), Euphorbia and Commiphora, tree aloes, all spines and swollen stems; prickly pear gone wild round the villages.",
   [200, {"didierea": 4, "baobab": 0.3, "tropical_dry_tree": 1, "candelabra_euphorbia": 0.6}, 0.06],
   [1800, {"didierea": 2, "commiphora": 2, "tree_aloe": 1, "tropical_dry_tree": 1, "prickly_pear": 0.6}, 0.15],
   [3000, {"dry_grass": 2}, 0.05],
   [12, {"limestone_pavement": 1, "limestone_karren": 0.6, "log_arid": 1}], ["sand", 0.7, "c8a070"])
st("succulent_woodland_mg", "dry", "The succulent woodland of south-western Madagascar (the Onilahy and Fiherenana, Zombitse's edge, Isalo's foot): dry woodland with fat baobabs, Commiphora and Euphorbia, a few Didierea, grass burnt between; much of it cleared to grass with satrana palms.",
   [140, {"tropical_dry_tree": 3, "baobab": 0.8, "didierea": 0.6, "doum_palm": 0.6}, 0.04],
   [900, {"commiphora": 2, "tropical_dry_tree": 2, "tree_aloe": 0.4}, 0.1],
   [20000, {"dry_grass": 3, "red_oat_grass": 2}, 0.3],
   [10, {"sandstone_red_rock": 0.6, "limestone_pavement": 0.6, "log_dry": 1}], ["grit", 0.7, "a87048"])
st("madagascar_dry_farm", "some", "Farms of western and southern Madagascar: rice in the valleys, maize and cassava on the burnt hills, sweet potatoes, cotton round Toliara, zebu pasture, mango trees and satrana palms left in the fields. Near the towns only: planted shade trees of the tropics, an Indian banyan by the market or the mission, rain trees (monkeypod) along the roads and frangipani (plumeria) in the yards and graveyards.",
   [30, {"tropical_dry_tree": 2, "doum_palm": 1, "baobab": 0.2, "indian_banyan": 0.1, "monkeypod": 0.3, "plumeria": 0.3}, 0.02],
   [100, {"prickly_pear": 1, "tropical_dry_tree": 1}, 0.03],
   [40000, {"cassava": 3, "corn": 3, "rice_paddy": 2, "cotton": 0.5}, 0.6],
   [1, {"log_dry": 0.3}], ["crop", 0.8, "9a5a38"])

# ---------------- the islands ----------------
st("canary_laurisilva", "wet", "The laurel forest and the heath of the Canaries' and Madeira's cloud belt (Anaga, Garajonay, the Madeiran laurisilva): evergreen laurels 15-25 m (the rain forest canopy) dripping with moss in the trade-wind cloud, tree heath and wax myrtle (the fayal-brezal) on the ridges, tree ferns and ferns beneath.",
   [520, {"rainforest_canopy": 5, "tree_heath": 3}],
   [700, {"tree_heath": 3, "tree_fern": 0.4}, 0.2],
   [6000, {"green_tussock": 2, "bracken": 1.5}],
   [30, {"basalt_rock": 2, "log_wet": 2}], ["leaves", 1.0, "3e3a28"])
st("canary_pine", "dry", "The pine forest of the Canaries (Tenerife's and La Palma's crowns, Gran Canaria's Tamadaba): open forest of Canary pine (shown by the Aleppo pine) over a bed of long needles, on black lava and ash, a few junipers (Juniperus cedrus, the African juniper) and tree heaths.",
   [260, {"aleppo_pine": 6, "african_juniper": 0.3, "tree_heath": 0.5}],
   [300, {"tree_heath": 1, "fynbos_heath": 1}, 0.05],
   [4000, {"dry_grass": 2, "green_tussock": 1}],
   [60, {"basalt_rock": 2, "lava_aa": 1.5, "talus": 1, "log_dry": 1}], ["needles", 0.8, "6a5040"], [0.3, BASALT])
st("canary_scrub", "dry", "The dry lowlands of the Canaries (the south of Tenerife and Gran Canaria, Fuerteventura and Lanzarote): the cardonal and tabaibal, tall candelabra spurges (Euphorbia canariensis, shown by the candelabra euphorbia) and grey balsam spurge bushes on black and red lava, dragon trees on the cliffs, prickly pear and agave run wild, palm groves (Phoenix canariensis, shown by the date palm) in the barrancos.",
   [40, {"date_palm": 2, "dragon_tree": 1, "african_juniper": 0.5}, 0.01],
   [900, {"candelabra_euphorbia": 2, "boscia_shrub": 2, "prickly_pear": 1, "agave": 0.5}, 0.08],
   [4000, {"dry_grass": 3}, 0.05],
   [60, {"lava_aa": 2, "basalt_rock": 2, "basalt_heap": 1, "talus": 1}], ["clinker", 0.6, "4a3a32"], [0.4, "4a3a32"])
st("canary_farm", "dry", "Farms of the Canaries and Madeira: banana plantations behind walls on the terraces of the north coasts, tomatoes under plastic in the south (no picture), vines on the lava, palms and dragon trees round the villages.",
   [30, {"date_palm": 2, "dragon_tree": 0.5}, 0.02],
   [100, {"banana": 2, "prickly_pear": 0.5}, 0.03],
   [40000, {"banana": 0.08, "corn": 0.5, "dry_grass": 1}, 0.6],
   [3, {"basalt_rock": 1}], ["crop", 0.8, "5a4a3a"])
st("canary_summit", "dry", "The high Canaries above the cloud (the Teide's Cañadas and the Roque de los Muchachos, about 2000 m and up): pumice and lava fields, broom and Teide bugloss in round cushions (shown by the fynbos heath and Cornulaca), snow some winters; nothing on the young flows.",
   [0, {}],
   [500, {"fynbos_heath": 2, "cornulaca": 2}, 0.03],
   [1000, {"dry_grass": 1}, 0.0],
   [140, {"lava_aa": 3, "basalt_rock": 2, "talus": 2}], ["clinker", 0.8, "5a4a40"], [0.5, "6a5a50"])
st("island_rainforest", "wet", "The rain forest of the tropical islands (São Tomé, Príncipe and Annobón, Bioko's lowlands, the Comoros, Mayotte, the granitic Seychelles): tall moist forest of the islands' own trees (the rain forest canopy), tree ferns and giant begonias, oil palms, coconut and breadfruit at the edges, shade cacao and vanilla gardens.",
   [520, {"rainforest_canopy": 7, "tree_fern": 0.4, "oil_palm": 0.4, "coconut_palm": 0.2}],
   [600, {"tree_fern": 1, "tropical_dry_tree": 1, "banana": 0.3}, 0.2],
   [5000, {"green_tussock": 2, "bracken": 0.8}],
   [30, {"log_wet": 3, "basalt_rock": 1, "granite_mossy": 0.6}], ["jungle", 1.0, "4a3a28"])
st("island_farm", "wet", "Farms of the tropical islands: coconut groves, bananas and cassava, cacao and vanilla under shade (no pictures), oil palms. Near the towns only: planted shade trees of the tropics, an Indian banyan by the market or the mission, rain trees (monkeypod) along the roads and frangipani (plumeria) in the yards and graveyards.",
   [80, {"coconut_palm": 4, "oil_palm": 1.5, "tropical_dry_tree": 1, "indian_banyan": 0.2, "monkeypod": 0.4, "plumeria": 0.4}, 0.05],
   [100, {"banana": 2}, 0.04],
   [40000, {"banana": 0.14, "cassava": 2, "corn": 1}, 0.6],
   [2, {"basalt_rock": 0.6}], ["crop", 0.8, "5a3a28"])
st("seychelles_granite", "some", "The granitic Seychelles: grey and pink granite domes and boulders streaked black, coconut palms and casuarina on the shore, rain forest and tree ferns on the heights.",
   [200, {"coconut_palm": 3, "rainforest_canopy": 2, "tropical_dry_tree": 1}, 0.05],
   [300, {"tropical_dry_tree": 1, "tree_fern": 0.3}, 0.05],
   [6000, {"green_tussock": 2, "cordgrass": 0.6}, 0.1],
   [80, {"granite_sheet": 2, "granite_red_boulder": 2, "granite_boulder": 1, "granite_red_tor": 0.6}], ["sand", 0.6, "dcd0b8"])
st("coral_island_scrub", "dry", "The coral islands of the Indian Ocean (Aldabra, Europa, Bassas da India's neighbours, the Glorieuses): sharp grey champignon limestone, a dense low scrub of Pemphis and island shrubs, mangroves in the lagoons, coconut palms at the settlement, giant tortoises and frigate birds.",
   [100, {"tropical_dry_tree": 3, "coconut_palm": 0.4}, 0.03],
   [1200, {"tropical_dry_tree": 2, "boscia_shrub": 2, "saltbush": 1}, 0.15],
   [3000, {"dry_grass": 2, "cordgrass": 1, "samphire": 0.5}, 0.05],
   [80, {"limestone_karren": 4, "limestone_pavement": 1, "driftwood": 0.5}], ["rock", 0.8, "a8a49a"], [0.4, "b0aca0"])
st("ascension", "dry", "Ascension: a young volcanic island of red and black cinder cones and clinker, bare as the moon over most of it, a scatter of grass and Mexican thorn (Prosopis, shown by the umbrella thorn) on the lower plains; only Green Mountain at the top carries a planted cloud forest of bamboo, eucalyptus and ferns.",
   [10, {"umbrella_thorn": 1}, 0.003],
   [100, {"boscia_shrub": 1}, 0.0],
   [600, {"dry_grass": 2}, 0.0],
   [120, {"lava_aa": 4, "basalt_rock": 2, "basalt_heap": 1, "talus": 1}], ["clinker", 0.9, "5a2e28"], [0.6, "5a2e28"])
st("green_mountain", "wet", "Green Mountain on Ascension and the peaks of St Helena (Diana's Peak): a cloud forest that people planted or that survived, of bamboo, eucalyptus and Norfolk pines (shown by the African juniper) on Ascension, and tree ferns, cabbage trees and flax on St Helena's ridge, all in mist.",
   [300, {"eucalyptus": 2, "african_juniper": 1.5, "tropical_dry_tree": 1}, 0.05],
   [900, {"bamboo": 2, "tree_fern": 2, "agave": 0.4}, 0.15],
   [12000, {"green_tussock": 3, "bracken": 1}, 0.2],
   [30, {"basalt_rock": 2, "log_wet": 1}], ["moss", 0.7, "3f5a2c"])
st("st_helena", "dry", "St Helena's lower slopes: grey-brown basalt cliffs and gorges, a dry scrub of grass, prickly pear, agave and wild olive, Mexican thorn and gumwoods (the dry tropical tree) on the plateaus, the cloud forest only on the central ridge.",
   [30, {"tropical_dry_tree": 2, "umbrella_thorn": 1}, 0.01],
   [700, {"prickly_pear": 1, "agave": 1, "boscia_shrub": 1}, 0.05],
   [6000, {"dry_grass": 3, "green_tussock": 1}, 0.05],
   [80, {"basalt_rock": 3, "basalt_heap": 1, "talus": 1.5}], ["grit", 0.8, "5a4a40"], [0.5, "4a3e36"])

# ---------------- the Maghreb ----------------
st("maquis", "dry", "Mediterranean woodland and maquis of the Maghreb's coast and Tell (the Rif's lower slopes, Kabylie, the Kroumirie, the Gharb and the Sahel of Sousse, Cap Bon, Cyrenaica's Jebel Akhdar, and the south of Spain and Sicily): open woods of cork oak and holm oak (both shown by the cork oak), wild olive and old olive groves, Aleppo pine (the commonest forest tree of Algeria and Tunisia), carob (the dry tropical tree) and thuya (shown by the African juniper), a maquis of lentisk, kermes oak, wild olive, heath and dwarf palm beneath; prickly pear and agave hedges round every douar.",
   [300, {"cork_oak": 5, "olive": 2, "aleppo_pine": 2, "african_juniper": 1, "tropical_dry_tree": 0.5}],
   [1200, {"boscia_shrub": 1.5, "cork_oak": 1, "olive": 0.5, "fynbos_heath": 1, "karoo_bush": 0.5}, 0.08],
   [12000, {"dry_grass": 3, "green_tussock": 2}],
   [20, {"limestone_pavement": 1, "sandstone_rock": 1, "log_dry": 1, "prickly_pear": 0.5}], ["leaves", 0.7, "7a5a40"], [0.2, "8a7a68"])
st("maghreb_open_hills", "dry", "The cleared hills of the Maghreb: grazed grass and thyme garrigue, dwarf palm, old olives and the odd holm oak or Aleppo pine in the fields, prickly pear and agave hedges by the villages, eucalyptus planted along the roads, limestone and marl showing through.",
   [40, {"olive": 4, "cork_oak": 1, "eucalyptus": 1, "aleppo_pine": 0.6, "african_juniper": 0.3}, 0.02],
   [300, {"karoo_bush": 2, "boscia_shrub": 1, "olive": 0.5, "prickly_pear": 0.4, "agave": 0.2}, 0.05],
   [24000, {"dry_grass": 4, "green_tussock": 1.5, "wheat": 0.5}, 0.3],
   [10, {"limestone_pavement": 1.5, "sandstone_rock": 0.6, "ant_mound": 0.3}], ["grit", 0.7, "a08a68"], [0.2, "9a8a70"])
st("maghreb_farm", "dry", "The wheatlands of the Maghreb and the south of Spain and Sicily (the Saïs, the Chaouia, the Sersou, the Tell of Constantine, the Tunisian Haut Tell, Sicily's interior): winter wheat and barley to the horizon, green in spring and gold in May, olive groves on the slopes and olive trees standing in the wheat (the Sahel of Sousse and Sfax, the Saïs, Andalusia's Jaén are olive country), vineyards (no picture), eucalyptus windbreaks, prickly pear hedges.",
   [120, {"olive": 6, "eucalyptus": 1, "cork_oak": 0.4, "date_palm": 0.1}, 0.03],
   [100, {"prickly_pear": 1, "agave": 0.3, "olive": 0.5}, 0.02],
   [42000, {"wheat": 7, "hay_meadow": 0.6, "dry_grass": 0.6}, 0.7],
   [2, {"limestone_pavement": 0.6}], ["crop", 1.0, "b09a60"])
st("atlas_oak_woodland", "dry", "The holm oak and thuya woodland of the Atlas' middle slopes (about 1300-1800 m): holm oak (shown by the cork oak) and Phoenician juniper and thuya (the African juniper), Aleppo pine and wild olive lower down, grazed open and cut for charcoal, Berber villages of pisé, terraced barley and walnut in the valleys.",
   [260, {"cork_oak": 4, "african_juniper": 2, "aleppo_pine": 0.8, "olive": 0.5}, 0.04],
   [600, {"cork_oak": 1, "karoo_bush": 1, "cornulaca": 0.5}, 0.06],
   [10000, {"dry_grass": 3, "green_tussock": 1}, 0.1],
   [30, {"limestone_pavement": 1, "limestone_karren": 0.6, "sandstone_red_rock": 0.6, "talus": 1}], ["grit", 0.7, "8a6a50"], [0.35, "8a7a68"])
st("atlas_cedar_forest", "some", "The Atlas cedar forest of the Middle Atlas, the Rif and the Algerian mountains (Azrou, Ifrane, Ketama, Chréa, the Djurdjura and the Aurès; about 1500-2600 m): tall blue-green cedars with flat tops of layered boughs, holm oak beneath and below, snow in winter, Barbary macaques; grazed clearings.",
   [320, {"atlas_cedar": 7, "african_juniper": 1, "cork_oak": 1.5}],
   [400, {"cork_oak": 1, "karoo_bush": 0.5}, 0.05],
   [8000, {"green_tussock": 2, "dry_grass": 2}],
   [30, {"limestone_pavement": 1.5, "limestone_karren": 1, "log_dry": 1.5, "talus": 0.6}], ["needles", 0.8, "5a4a38"], [0.2, "8a8478"])
st("atlas_juniper_steppe", "dry", "The High Atlas' juniper steppe (about 2400-3200 m, Toubkal, M'Goun, the Ayachi): old, wide-spaced thuriferous junipers (shown by the African juniper), broken and hollow, on stony slopes of thorny cushion plants (shown by Cornulaca), grass in the folds, snow half the year.",
   [80, {"african_juniper": 5}, 0.03],
   [900, {"cornulaca": 4, "karoo_bush": 1}, 0.08],
   [8000, {"dry_grass": 3, "green_tussock": 1}, 0.05],
   [80, {"limestone_pavement": 1, "sandstone_red_rock": 1, "basalt_rock": 0.6, "talus": 2.5}], ["grit", 0.8, "8a7060"], [0.55, "8a7a6a"])
st("atlas_summit", "dry", "The High Atlas' summits (above about 3200 m: Toubkal, M'Goun, Ouanoukrim): frost-shattered scree and bare rock, thorny cushions in the lee of boulders, snow from November to May and patches lying into summer.",
   [0, {}],
   [200, {"cornulaca": 2}, 0.0],
   [1000, {"dry_grass": 1}, 0.0],
   [200, {"talus": 4, "basalt_rock": 1, "sandstone_red_rock": 1, "moraine_rubble": 1, "snow_patch": 0.8}], ["rock", 0.9, "6a5a50"], [0.7, "7a6e64"])
st("argan_woodland", "dry", "The argan woodland of south-western Morocco (the Souss, Haha and the Anti-Atlas' foot): gnarled, thorny argan trees 5-10 m high and wider than tall, spaced over stony ground, goats in their branches; Acacia gummifera (shown by the umbrella thorn) and the cactus-like Euphorbia (shown by Cornulaca and prickly pear) on the drier ground.",
   [300, {"argan": 8, "umbrella_thorn": 1}, 0.05],
   [500, {"cornulaca": 1.5, "boscia_shrub": 1, "prickly_pear": 0.6}, 0.04],
   [8000, {"dry_grass": 3, "desert_panicum": 0.5}, 0.05],
   [14, {"limestone_pavement": 1, "sandstone_red_rock": 1, "talus": 0.6}], ["grit", 0.8, "a07050"], [0.35, "9a7060"])
st("souss_farm", "dry", "Farms of the Souss and Morocco's Atlantic south: irrigated plain of citrus and tomatoes under plastic (no pictures), wheat and barley on the bour, argan and acacia left in the fields, date palms and alfalfa in the oases of the Draa and the Bani.",
   [40, {"argan": 2, "date_palm": 2, "eucalyptus": 0.5}, 0.03],
   [100, {"prickly_pear": 1, "agave": 0.5}, 0.03],
   [40000, {"wheat": 4, "hay_meadow": 2, "dry_grass": 0.5}, 0.6],
   [2, {"limestone_pavement": 0.5}], ["crop", 0.8, "a87a58"])
st("alfa_steppe", "dry", "The alfa steppe of the High Plateaux and the Tunisian and Libyan steppes (the Hauts Plateaux, the Dahra, the Jeffara, the Cyrenaican steppe): tussocks of alfa grass (Stipa tenacissima, shown by the dry grass) and grey white wormwood (shown by the Karoo bush) over stony ground and calcrete, jujube bushes, a Phoenician juniper on the ridges; sheep and the nomads' tents.",
   [10, {"african_juniper": 1, "aleppo_pine": 0.5, "cork_oak": 0.3}, 0.001],
   [400, {"karoo_bush": 3, "cornulaca": 1, "boscia_shrub": 0.4}, 0.03],
   [12000, {"dry_grass": 5, "karoo_bush": 1.5, "desert_panicum": 0.5}, 0.05],
   [8, {"limestone_pavement": 2, "varnished_boulders": 0.6, "ant_mound": 0.4, "road_marker": 0.1}], ["grit", 0.8, "a89070"], [0.4, "9a8a70"])
st("aleppo_pine_forest", "dry", "Aleppo pine forest of the Maghreb's dry side (the Tunisian Dorsale and the Tell's southern slopes, the Ouled Naïl and the Senalba, the Aurès' north face, the Moulouya's hills, the Jebel Akhdar's juniper woods): open pine forest over alfa tussocks, rosemary and globularia, holm oak and Phoenician juniper mixed in, resin-tapped trunks and terraced firebreaks.",
   [260, {"aleppo_pine": 6, "african_juniper": 1.5, "cork_oak": 1.5, "olive": 0.3}],
   [600, {"karoo_bush": 2, "cork_oak": 0.6, "boscia_shrub": 0.6, "fynbos_heath": 0.4}, 0.06],
   [9000, {"dry_grass": 4, "green_tussock": 1}],
   [30, {"limestone_pavement": 1.5, "limestone_karren": 0.6, "log_dry": 1.2, "talus": 0.6}], ["needles", 0.7, "8a6a4c"], [0.3, "9a8670"])
st("saharan_atlas", "dry", "The Saharan Atlas and the Aurès, the Dahra and the Jebel Nafusa (about 1200-2000 m): bare red and grey limestone ridges with Aleppo pine (the Senalba and the Aurès are Aleppo pine forest) and Phoenician juniper (the African juniper) scattered on the north faces, holm oak higher up, alfa tussocks and wormwood on the slopes.",
   [100, {"aleppo_pine": 4, "african_juniper": 2, "cork_oak": 1}, 0.01],
   [400, {"karoo_bush": 2, "cornulaca": 1}, 0.03],
   [6000, {"dry_grass": 4, "karoo_bush": 1}, 0.05],
   [60, {"limestone_pavement": 2, "limestone_karren": 1, "sandstone_red_rock": 1, "talus": 1.5}], ["grit", 0.8, "9a7a60"], [0.5, "9a8670"])
st("mediterranean_coast", "dry", "The Mediterranean coast of North Africa and its northern neighbours: sand beaches and dunes held by marram and dune grass, tamarisk and retama, Aleppo pine planted on the dunes and the dune juniper (Juniperus turbinata, the African juniper), limestone headlands with maquis and wild olive, salt marsh with samphire at the lagoons.",
   [40, {"aleppo_pine": 2, "tamarisk": 1.5, "african_juniper": 0.5, "olive": 0.4, "date_palm": 0.4}, 0.01],
   [300, {"boscia_shrub": 1, "saltbush": 1, "karoo_bush": 1}, 0.04],
   [8000, {"dune_grass": 3, "dry_grass": 1, "samphire": 0.6}, 0.08],
   [6, {"limestone_karren": 1, "driftwood": 1}], ["sand", 1.0, "e0d2b0"])
st("maghreb_river", "some", "A river or wadi of the Maghreb (the Sebou, the Moulouya, the Chelif, the Medjerda, the oueds of the Tell): oleander and tamarisk in the gravel, white poplars and willows (the willow), giant reed in the wet places, eucalyptus planted on the banks, orchards behind.",
   [200, {"river_willow": 3, "tamarisk": 2, "eucalyptus": 1}, 0.06],
   [500, {"tamarisk": 1, "boscia_shrub": 1}, 0.06],
   [16000, {"reeds": 3, "green_tussock": 2, "dry_grass": 1}, 0.2],
   [8, {"log_river": 1.5, "limestone_pavement": 0.5}], ["mud", 0.5, "6a5a48"])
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
st("miombo_fallow", "some", "Cleared and fallow miombo country: old fields and chitemene clearings growing back, coppicing miombo stumps and young Brachystegia, Uapaca and Combretum (the dry tropical tree) in thickets, tall grass, a big tree left here and there, termite mounds standing up out of it.",
   [120, {"miombo": 4, "tropical_dry_tree": 3, "kigelia": 0.05}, 0.03],
   [900, {"miombo": 2, "tropical_dry_tree": 2}, 0.1],
   [26000, {"gamba_grass": 2, "dry_grass": 2, "red_oat_grass": 2, "green_tussock": 1}, 0.4],
   [8, {"termite_dome": 1.5, "termite_cathedral": 1, "termite_cone": 1, "log_savanna": 1}], ["grass", 0.8, "8a6a44"])
st("tidal_flat", "dry", "A tidal salt flat behind the mangroves (the tannes of Senegal and Guinea, the salt pans of the East African and Malagasy coasts): bare grey and white mud crusted with salt, samphire and cordgrass round the edge, a few stunted grey mangroves.",
   [20, {"mangrove": 1}, 0.0],
   [100, {"mangrove": 1, "saltbush": 1}, 0.02],
   [3000, {"samphire": 3, "cordgrass": 1}, 0.05],
   [1, {"driftwood": 1}], ["salt", 0.8, "c8c0b0"])

st("cocoa_forest", "wet", "The forest zone as it is farmed (Ghana's Ashanti and Western Region, Côte d'Ivoire's cocoa belt, southern Nigeria, Igboland): cocoa and coffee grown under the thinned forest, so the land reads as trees from above, with the big forest trees left standing for shade, groves of oil palm, umbrella trees and plantain round every clearing, teak and rubber in places (no pictures); the closed forest itself only in the reserves.",
   [420, {"rainforest_canopy": 4, "oil_palm": 2, "musanga": 1, "tropical_dry_tree": 1, "congo_giant": 0.03, "ceiba": 0.03}, 0.1],
   [600, {"tropical_dry_tree": 2, "banana": 1.5, "oil_palm": 0.5, "musanga": 0.5}, 0.1],
   [12000, {"green_tussock": 2, "elephant_grass": 1.5, "cassava": 1, "bracken": 0.3}, 0.2],
   [12, {"log_wet": 2, "termite_dome": 0.3}], ["jungle", 0.8, "5a4430"])
st("ethiopian_high_pasture", "some", "The grazing land of the Ethiopian plateaus above about 3000 m (the Simien's and Guna's shoulders, the Bale and Arsi uplands, the Choke and Abune Yosef): short tussock grass and everlastings grazed by sheep and horses, patches of Erica and Hypericum scrub, a giant lobelia standing alone, eucalyptus round the villages, barley fields and stone walls, basalt everywhere.",
   [20, {"eucalyptus": 2, "tree_heath": 2}, 0.01],
   [400, {"tree_heath": 3, "giant_lobelia": 0.4, "fynbos_heath": 0.6}, 0.04],
   [30000, {"green_tussock": 4, "pasture": 2, "dry_grass": 1}, 0.4],
   [30, {"basalt_rock": 3, "basalt_heap": 1, "talus": 0.6}], ["grass", 0.8, "6a6448"], [0.3, BASALT])
st("afar_farm", "dry", "Farms of the Afar and the Eritrean and Djiboutian lowlands, few and far between: irrigated cotton and sugar cane on the Awash (Amibara, Tendaho, Asaita), flood-fed sorghum where the spate is spread over the fields (the Eritrean lowlands' spate irrigation), Prosopis thickets choking every canal and field edge, doum palms; bare lava and sand at the field's edge.",
   [40, {"umbrella_thorn": 3, "doum_palm": 1}, 0.03],
   [200, {"umbrella_thorn": 1, "boscia_shrub": 1}, 0.05],
   [30000, {"cotton": 3, "sorghum": 3, "sugar_cane": 1, "dry_grass": 2}, 0.3],
   [4, {"basalt_rock": 1, "log_arid": 0.5}], ["crop", 0.7, "7a6450"])
st("sinai_massif", "dry", "The granite mountains of southern Sinai (Gebel Musa, Gebel Katherina, Umm Shomer, above about 1000 m) and of Edom's edge: red and grey granite domes, dykes and boulder fields, white wormwood and Anabasis cushions (shown by the Karoo bush and Cornulaca) between the stones, a hawthorn or a wild fig in a gully, the Bedouin's walled gardens of olive, almond and apricot in the wadis, snow some winters.",
   [10, {"olive": 2, "umbrella_thorn": 0.5}, 0.003],
   [200, {"karoo_bush": 2, "cornulaca": 1.5}, 0.02],
   [1500, {"dry_grass": 1, "desert_panicum": 1}, 0.0],
   [120, {"granite_red_boulder": 3, "granite_red_tor": 1, "granite_boulder": 1.5, "talus": 2, "varnished_boulders": 1}], ["grit", 0.8, "6a4a3c"], [0.55, "7a5444"])
st("spiny_farm", "dry", "Farms of the dry south of Madagascar (the Androy, the Mahafaly, the Mandrare and the Onilahy): cassava, maize and sorghum on the red sand, sweet potatoes (no picture), rice only in the river valleys, the sisal estates of the Mandrare, prickly pear hedges and fodder round every village, zebu pens, the odd baobab or tamarind left in a field.",
   [20, {"tropical_dry_tree": 2, "baobab": 0.3, "didierea": 0.4}, 0.02],
   [200, {"prickly_pear": 2, "agave": 1, "tropical_dry_tree": 1}, 0.04],
   [36000, {"cassava": 3, "corn": 3, "sorghum": 1.5, "agave": 0.4, "rice_paddy": 0.4}, 0.6],
   [2, {"log_arid": 0.5, "limestone_pavement": 0.3}], ["crop", 0.8, "b0784a"])
st("northern_namib_sand", "dry", "The sand of the northern Namib (the Skeleton Coast's dune belt and the sand plains behind it, the Kunene's dunes, Angola's Iona and the Curoca): the high dunes by the sea are bare, inland the sand lies in sheets and low hummocks with tufts of Stipagrostis grass after a rain, dollar bush and Salsola (shown by the saltbush) on hummocks, a nara in a dune valley, and gravel showing through.",
   E,
   [30, {"saltbush": 3, "nara": 0.6}, 0.0],
   [800, {"dune_grass": 2, "dry_grass": 2, "nara": 0.2}, 0.0],
   [1, {"varnished_boulders": 0.5, "log_arid": 0.3}], ["sand", 1.0, "c8946a"])

# ---------------- the ecoregions ----------------
R = {}
sahara = {"sand": "sahara_erg", "creek": "sahara_wadi", "salt": "sahara_salt", "farm": "oasis_farm", "swamp": "mesopotamian_marsh", "dense": [0.12, "sahara_oasis"]}
def region(plain, base=None, **more):
    return dict(dict(base or {}, plain=plain), **more)

# the Sahara
R["East Sahara Desert"] = region("libyan_reg", sahara, creek="hyperarid_wadi", rock="saharan_sandstone_massif")
R["South Sahara desert"] = {"split": {"lat": 20.0, "north": "South Sahara desert, the Ténéré, the Djourab and the Tanezrouft", "south": "South Sahara desert, the Sahelian edge"}}
R["South Sahara desert, the Ténéré, the Djourab and the Tanezrouft"] = region("libyan_reg", sahara, creek="hyperarid_wadi", rock="saharan_sandstone_massif")
R["South Sahara desert, the Sahelian edge"] = region("sahara_reg", sahara, sand="sahara_sand_sheet", rock="sahel_rock")
R["West Sahara desert"] = region("north_saharan_reg", sahara, rock="saharan_sandstone_massif")
R["North Saharan Xeric Steppe and Woodland"] = region("north_saharan_reg", sahara, rock="saharan_sandstone_massif", coast="mediterranean_coast", high=[[1100, "saharan_atlas"]])
# cut at 24.4 N, not by longitude: the sandstone tassilis (the Tassili n'Ajjer, the Mouydir and the Immidir) ring the
# crystalline Hoggar on the north, and the Aïr and the Adrar des Ifoghas to the south are granite too; the
# Mauritanian Adrar and Tagant (sandstone, but little bare rock on the map) fall in the southern half
R["West Saharan montane xeric woodlands"] = {"split": {"lat": 24.4, "north": "West Saharan montane xeric woodlands, the Tassili n'Ajjer, the Mouydir and the Immidir", "south": "West Saharan montane xeric woodlands, the Hoggar, the Aïr, the Ifoghas and the Adrar"}}
R["West Saharan montane xeric woodlands, the Tassili n'Ajjer, the Mouydir and the Immidir"] = region("sahara_reg", sahara, creek="guelta_wadi", rock="saharan_sandstone_massif", high=[[1800, "saharan_high_massif"]])
R["West Saharan montane xeric woodlands, the Hoggar, the Aïr, the Ifoghas and the Adrar"] = region("sahara_reg", sahara, creek="guelta_wadi", rock="saharan_crystalline_massif", high=[[1800, "saharan_high_massif"]])
R["Tibesti-Jebel Uweinat montane xeric woodlands"] = region("libyan_reg", sahara, creek="guelta_wadi", rock="saharan_crystalline_massif", high=[[1800, "saharan_high_massif"]])
R["East Saharan montane xeric woodlands"] = {"split": {"lat": 15.0, "north": "East Saharan montane xeric woodlands, the Ennedi", "south": "East Saharan montane xeric woodlands, Jebel Marra"}}
R["East Saharan montane xeric woodlands, the Ennedi"] = region("sahara_reg", sahara, creek="guelta_wadi", rock="saharan_sandstone_massif")
R["East Saharan montane xeric woodlands, Jebel Marra"] = {"plain": "sahel_south", "creek": "sahel_river", "farm": "sahel_farm", "rock": "saharan_crystalline_massif", "sand": "sahel_dunes", "high": [[2200, "saharan_high_massif"]]}
R["Saharan halophytics"] = region("north_saharan_reg", sahara)
R["Saharan Atlantic coastal desert"] = region("saharan_atlantic_desert", sahara, sand="sahara_sand_sheet", creek="hyperarid_wadi", coast="saharan_coast", mangrove="red_sea_mangrove")
# the Red Sea, the Horn and Arabia
reds = {"creek": "red_sea_wadi", "salt": "sahara_salt", "coast": "red_sea_coast", "mangrove": "red_sea_mangrove", "sand": "sahara_erg", "swamp": "mesopotamian_marsh"}
# cut at 26 N: its high ground in the north is Sinai's granite (no dragon trees or myrrh there), in the south the
# fog-wetted Red Sea hills (Gebel Elba, Erkowit, the Eritrean coast's escarpment)
R["Red Sea coastal desert"] = {"split": {"lat": 26.0, "north": "Red Sea coastal desert, Sinai and the Gulf of Suez", "south": "Red Sea coastal desert, the Red Sea hills"}}
R["Red Sea coastal desert, Sinai and the Gulf of Suez"] = region("red_sea_desert", reds, farm="oasis_farm", high=[[1000, "sinai_massif"]])
R["Red Sea coastal desert, the Red Sea hills"] = region("red_sea_desert", reds, farm="oasis_farm", high=[[1000, "red_sea_hills_scrub"]])
R["Red Sea mangroves"] = {"split": {"lon": 44.0, "west": "Red Sea mangroves, the Red Sea's shores, the Hijaz, the Asir and western Yemen", "east": "Red Sea mangroves, Mesopotamia, the Zagros and eastern Arabia"}}
R["Red Sea mangroves, the Red Sea's shores, the Hijaz, the Asir and western Yemen"] = region("red_sea_desert", reds, farm="arabian_terrace_farm", dense=[0.12, "sahara_oasis"], high=[[1200, "red_sea_hills_scrub"], [1900, "arabian_juniper", 0.02]])
R["Red Sea mangroves, Mesopotamia, the Zagros and eastern Arabia"] = region("middle_east_steppe", reds, farm="middle_east_farm", dense=[0.1, "middle_east_woodland"])
R["Nile Delta flooded savanna"] = {"split": {"lat": 31.6, "north": "Nile Delta flooded savanna, the Levant, Syria and the Jazira", "south": "Nile Delta flooded savanna, the Nile valley, the delta and Sinai"}}
R["Nile Delta flooded savanna, the Nile valley, the delta and Sinai"] = region("red_sea_desert", reds, farm="nile_farm", creek="nile_bank", coast="mediterranean_coast", dense=[0.1, "sahara_oasis"], high=[[1500, "sinai_massif"]])
R["Nile Delta flooded savanna, the Levant, Syria and the Jazira"] = region("middle_east_steppe", reds, farm="middle_east_farm", creek="maghreb_river", coast="mediterranean_coast", dense=[0.12, "middle_east_woodland"])
R["Somali montane xeric woodlands"] = {"split": {"lat": 12.0, "north": "Somali montane xeric woodlands, Yemen and the Hadramawt", "south": "Somali montane xeric woodlands, the Somaliland escarpment"}}
R["Somali montane xeric woodlands, Yemen and the Hadramawt"] = region("red_sea_desert", reds, farm="arabian_terrace_farm", dense=[0.12, "sahara_oasis"], high=[[1500, "red_sea_hills_scrub", 0.02]])
R["Somali montane xeric woodlands, the Somaliland escarpment"] = region("horn_semi_desert", reds, creek="lugga", coast="dry_tropical_coast", farm="east_african_savanna_farm", high=[[1300, "red_sea_hills_scrub"], [1800, "arabian_juniper", 0.02]])
R["Horn of Africa xeric bushlands"] = {"plain": "horn_semi_desert", "creek": "lugga", "farm": "east_african_savanna_farm", "coast": "dry_tropical_coast", "salt": "sahara_salt", "high": [[1400, "red_sea_hills_scrub"]]}
R["Hobyo grasslands and shrublands"] = {"plain": "somali_coast_dunes", "creek": "lugga", "coast": "dry_tropical_coast", "farm": "east_african_savanna_farm"}
# cut at 8.7 N: south of it the ecoregion takes in the Rift lakes and the Adama plain, farmed for maize and teff; north
# of it the Afar, where the few farms are the irrigated cotton and sugar of the Awash and spate-fed sorghum
R["Djibouti xeric shrublands"] = {"split": {"lat": 8.7, "north": "Djibouti xeric shrublands, the Afar, Djibouti and the Eritrean lowlands", "south": "Djibouti xeric shrublands, the Rift lakes and the Adama plain"}}
afar = {"plain": "afar_scrub", "rock": "danakil_lava", "salt": "sahara_salt", "creek": "lugga", "sand": "sahara_sand_sheet", "swamp": "riverine_fever_tree", "coast": "red_sea_coast",
        "mangrove": "red_sea_mangrove", "high": [[1500, "ethiopian_highland_grassland"]]}
R["Djibouti xeric shrublands, the Afar, Djibouti and the Eritrean lowlands"] = dict(afar, farm="afar_farm")
R["Djibouti xeric shrublands, the Rift lakes and the Adama plain"] = dict(afar, farm="east_african_savanna_farm")
R["Eritrean coastal desert"] = {"plain": "afar_scrub", "rock": "danakil_lava", "salt": "sahara_salt", "creek": "lugga", "sand": "sahara_sand_sheet", "coast": "red_sea_coast",
    "mangrove": "red_sea_mangrove", "farm": "arabian_terrace_farm", "high": [[1500, "red_sea_hills_scrub"]]}
# the Sahel and the Sudan and Guinea savannas
R["Sahelian Acacia savanna"] = {"split": {"lat": 16.0, "north": "Sahelian Acacia savanna, the Saharan edge", "south": "Sahelian Acacia savanna, the Sahel"}}
R["Sahelian Acacia savanna, the Saharan edge"] = {"plain": "sahel_north", "sand": "sahel_dunes", "creek": "sahara_wadi", "swamp": "sahel_river", "farm": "sahel_farm", "rock": "sahel_rock", "salt": "sahara_salt", "dense": [0.12, "sahara_oasis"]}
R["Sahelian Acacia savanna, the Sahel"] = {"plain": "sahel_south", "sand": "sahel_dunes", "creek": "sahel_river", "swamp": "sahel_river", "farm": "sahel_farm", "rock": "sahel_rock", "salt": "sahara_salt", "dense": [0.25, "sudan_woodland"]}
R["West Sudanian savanna"] = {"plain": "sudan_woodland", "open": [0.12, "sudan_parkland"], "farm": "sudan_farm", "creek": "savanna_gallery", "swamp": "sahel_river", "rock": "sahel_rock"}
R["East Sudanian savanna"] = {"plain": "east_sudan_woodland", "open": [0.12, "sudan_parkland"], "farm": "east_sudan_farm", "creek": "savanna_gallery", "swamp": "sudd_grassland", "rock": "sahel_rock",
    "high": [[1600, "ethiopian_highland_grassland"]]}
R["Guinean forest-savanna"] = {"plain": "guinea_woodland_savanna", "open": [0.25, "guinea_grass_savanna"], "dense": [0.65, "guinea_rainforest"], "farm": "guinea_savanna_farm", "creek": "savanna_gallery",
    "swamp": "savanna_gallery", "coast": "tropical_coast", "mangrove": "west_african_mangrove", "rock": "sahel_rock"}
R["Guinean montane forests"] = {"plain": "fouta_forest", "open": [0.35, "fouta_bowal"], "farm": "guinea_savanna_farm", "creek": "savanna_gallery", "rock": "fouta_bowal"}
R["Jos Plateau forest-grassland"] = {"plain": "jos_plateau", "farm": "sudan_farm", "creek": "savanna_gallery", "rock": "jos_plateau"}
R["Mandara Plateau woodlands"] = {"plain": "mandara_hills", "farm": "sudan_farm", "creek": "sahel_river", "rock": "mandara_hills"}
R["Inner Niger Delta flooded savanna"] = {"plain": "inner_delta_floodplain", "swamp": "inner_delta_floodplain", "farm": "inner_delta_floodplain", "creek": "sahel_river", "sand": "sahel_dunes"}
R["Lake Chad flooded savanna"] = {"plain": "inner_delta_floodplain", "swamp": "papyrus_swamp", "farm": "sahel_farm", "creek": "sahel_river", "sand": "sahel_dunes"}
R["Sudd flooded grasslands"] = {"plain": "sudd_grassland", "swamp": "papyrus_swamp", "creek": "papyrus_swamp", "farm": "east_sudan_farm", "dense": [0.3, "east_sudan_woodland"]}
# the West African and Congo forests
wfor = {"open": [0.45, "forest_farmbush"], "farm": "forest_farm", "creek": "forest_river", "swamp": "niger_delta_swamp", "coast": "tropical_coast", "mangrove": "west_african_mangrove", "salt": "tidal_flat"}
# the land cover counts cocoa, coffee and rubber under shade trees as tree cover, so most of what it calls forest in
# the West African forest zone is farmed forest: the closed forest is kept to the fullest cover (the reserves, Taï,
# Sapo, the Gola), the farm bush to the thinnest
R["Western Guinean lowland forests"] = region("cocoa_forest", wfor, open=[0.6, "forest_farmbush"], dense=[0.97, "guinea_rainforest"], high=[[900, "fouta_forest", 0.4]])
R["Eastern Guinean forests"] = region("cocoa_forest", wfor, open=[0.6, "forest_farmbush"], dense=[0.98, "guinea_rainforest"])
R["Nigerian lowland forests"] = region("cocoa_forest", wfor, open=[0.6, "forest_farmbush"], dense=[0.99, "guinea_rainforest"])
R["Cross-Niger transition forests"] = region("cocoa_forest", wfor, open=[0.7, "forest_farmbush"], dense=[0.995, "guinea_rainforest"])
R["Cross-Sanaga-Bioko coastal forests"] = region("congo_rainforest", wfor, high=[[900, "afromontane_lower_forest", 0.4]])
R["Niger Delta swamp forests"] = region("niger_delta_swamp", wfor, open=[0.4, "forest_farmbush"])
R["Guinean mangroves"] = region("forest_farmbush", wfor, swamp="west_african_mangrove", farm="guinea_savanna_farm", dense=[0.6, "guinea_rainforest"])
R["Central African mangroves"] = region("forest_farmbush", wfor, swamp="west_african_mangrove", dense=[0.6, "congo_rainforest"])
cfor = dict(wfor, farm="congo_farm", swamp="congo_swamp_forest")
R["Central Congolian lowland forests"] = region("congo_rainforest", cfor)
R["Northwest Congolian lowland forests"] = region("congo_rainforest", cfor)
R["Congolian coastal forests"] = region("congo_rainforest", cfor)
R["Northeast Congolian lowland forests"] = {"split": {"lon": 26.5, "west": "Northeast Congolian lowland forests, the Uele and the middle Congo", "east": "Northeast Congolian lowland forests, the Ituri"}}
R["Northeast Congolian lowland forests, the Uele and the middle Congo"] = region("congo_rainforest", cfor)
R["Northeast Congolian lowland forests, the Ituri"] = region("ituri_limbali", cfor, high=[[1000, "afromontane_lower_forest", 0.4]])
R["Eastern Congolian swamp forests"] = region("congo_swamp_forest", cfor, open=[0.4, "forest_farmbush"])
R["Western Congolian swamp forests"] = region("congo_swamp_forest", cfor, open=[0.4, "forest_farmbush"])
R["Northern Congolian Forest-Savanna"] = region("congo_rainforest", cfor, open=[0.4, "congo_savanna"], creek="savanna_gallery")
R["Southern Congolian forest-savanna"] = region("congo_rainforest", cfor, open=[0.4, "congo_savanna"], creek="savanna_gallery")
R["Western Congolian forest-savanna"] = region("congo_rainforest", cfor, open=[0.4, "congo_savanna"], creek="savanna_gallery")
R["Cameroon Highlands forests"] = region("congo_rainforest", cfor, high=[[900, "grassfields"], [900, "afromontane_lower_forest", 0.4], [1500, "cameroon_montane_forest", 0.4]], farm="grassfields_farm")
R["Mount Cameroon and Bioko montane forests"] = region("congo_rainforest", cfor, high=[[800, "afromontane_lower_forest"], [1600, "cameroon_montane_forest"], [2400, "cameroon_summit"]])
R["São Tomé, Príncipe, and Annobón forests"] = {"plain": "island_rainforest", "open": [0.5, "island_farm"], "farm": "island_farm", "coast": "tropical_coast", "creek": "forest_river",
    "high": [[1400, "cameroon_montane_forest"]]}
# East Africa
R["Northern Acacia-Commiphora bushlands and thickets"] = {"plain": "acacia_commiphora_bush", "creek": "lugga", "farm": "east_african_savanna_farm", "swamp": "riverine_fever_tree",
    "salt": "soda_lake_shore", "high": [[1500, "laikipia_savanna"], [2300, "afromontane_forest", 0.35]]}
R["Southern Acacia-Commiphora bushlands and thickets"] = {"plain": "east_african_savanna", "creek": "riverine_fever_tree", "farm": "east_african_savanna_farm", "swamp": "riverine_fever_tree",
    "salt": "soda_lake_shore", "high": [[1900, "laikipia_savanna"], [2300, "afromontane_forest", 0.35]]}
R["Serengeti volcanic grasslands"] = {"plain": "short_grass_plains", "creek": "riverine_fever_tree"}
R["Masai xeric grasslands and shrublands"] = {"plain": "north_kenya_desert", "creek": "lugga", "rock": "rift_lava", "salt": "soda_lake_shore", "swamp": "riverine_fever_tree", "high": [[1200, "acacia_commiphora_bush"]]}
R["East African halophytics"] = {"plain": "acacia_commiphora_bush", "salt": "soda_lake_shore", "creek": "riverine_fever_tree", "swamp": "riverine_fever_tree", "farm": "east_african_savanna_farm"}
R["Somali Acacia-Commiphora bushlands and thickets"] = {"plain": "somali_bush", "creek": "lugga", "farm": "east_african_savanna_farm", "swamp": "riverine_fever_tree", "high": [[1500, "laikipia_savanna"]]}
R["Northern Swahili coastal forests"] = {"plain": "swahili_thicket", "dense": [0.4, "swahili_coastal_forest"], "farm": "swahili_farm", "creek": "riverine_fever_tree", "coast": "tropical_coast",
    "mangrove": "east_african_mangrove", "salt": "tidal_flat", "swamp": "papyrus_swamp"}
R["Southern Swahili coastal forests and woodlands"] = {"plain": "swahili_coastal_forest", "open": [0.3, "swahili_thicket"], "farm": "swahili_farm", "creek": "zambezian_river", "coast": "tropical_coast",
    "mangrove": "east_african_mangrove", "salt": "tidal_flat", "swamp": "papyrus_swamp"}
R["East African mangroves"] = {"plain": "swahili_coastal_forest", "swamp": "east_african_mangrove", "mangrove": "east_african_mangrove", "coast": "tropical_coast", "salt": "tidal_flat", "farm": "swahili_farm"}
R["Victoria Basin forest-savanna"] = {"plain": "lake_victoria_mosaic", "dense": [0.5, "congo_rainforest"], "farm": "lake_victoria_farm", "swamp": "papyrus_swamp", "creek": "riverine_fever_tree",
    "high": [[1900, "kenya_highland_farm"], [1900, "afromontane_forest", 0.35]]}
R["Albertine Rift montane forests"] = {"plain": "afromontane_forest", "open": [0.35, "albertine_farm"], "farm": "albertine_farm", "swamp": "papyrus_swamp", "creek": "forest_river",
    "high": [[2400, "bamboo_belt", 0.4], [2900, "heath_forest", 0.3]]}
R["East African montane forests"] = {"plain": "afromontane_forest", "open": [0.35, "kenya_highland_farm"], "farm": "kenya_highland_farm", "swamp": "papyrus_swamp", "creek": "riverine_fever_tree",
    "high": [[2400, "bamboo_belt", 0.35], [2900, "heath_forest"]]}
R["Eastern Arc forests"] = {"plain": "afromontane_lower_forest", "open": [0.4, "kenya_highland_farm"], "farm": "kenya_highland_farm", "creek": "forest_river", "high": [[1500, "afromontane_forest", 0.35]]}
R["East African montane moorlands"] = {"plain": "heath_forest", "farm": "kenya_highland_farm", "ice": "african_glacier", "high": [[3500, "afroalpine_moorland"], [4400, "alpine_desert"]]}
R["Rwenzori-Virunga montane moorlands"] = {"plain": "heath_forest", "ice": "african_glacier", "high": [[3500, "afroalpine_moorland"], [4300, "alpine_desert"]]}
R["Rock and Ice"] = {"plain": "african_glacier"}   # the map has no land for it (Kibo's ice is under a pixel): listed so the check finds it
# Ethiopia
R["Ethiopian montane grasslands and woodlands"] = {"plain": "ethiopian_highland_grassland", "dense": [0.3, "ethiopian_juniper_forest"], "farm": "ethiopian_highland_farm", "swamp": "papyrus_swamp",
    "creek": "riverine_fever_tree", "high": [[3200, "ethiopian_heath"], [3800, "ethiopian_afroalpine"]]}
R["Ethiopian montane forests"] = {"plain": "ethiopian_moist_forest", "open": [0.35, "ethiopian_highland_grassland"], "farm": "ethiopian_south_farm", "creek": "riverine_fever_tree", "swamp": "papyrus_swamp",
    "high": [[2400, "bamboo_belt", 0.4], [3000, "ethiopian_heath"]]}
R["Ethiopian montane moorlands"] = {"plain": "ethiopian_heath", "open": [0.06, "ethiopian_high_pasture"], "farm": "ethiopian_barley_farm", "high": [[3700, "ethiopian_afroalpine"]]}
# the southern woodlands
R["Central Zambezian wet miombo woodlands"] = {"plain": "wet_miombo", "open": [0.15, "miombo_fallow"], "farm": "miombo_farm", "creek": "zambezian_river", "swamp": "dambo"}
R["Angolan wet miombo woodlands"] = {"plain": "wet_miombo", "open": [0.15, "miombo_fallow"], "farm": "miombo_farm", "creek": "zambezian_river", "swamp": "dambo"}
R["Dry miombo woodlands"] = {"plain": "dry_miombo", "open": [0.12, "miombo_fallow"], "farm": "miombo_farm", "creek": "zambezian_river", "swamp": "dambo", "high": [[1150, "wet_miombo", 0.12]]}
R["Zambezian evergreen dry forests"] = {"plain": "evergreen_dry_forest", "open": [0.4, "kalahari_sand_woodland"], "farm": "miombo_farm", "creek": "zambezian_river", "swamp": "dambo"}
R["Itigi-Sumbu thicket"] = {"plain": "itigi_thicket", "farm": "miombo_farm", "creek": "zambezian_river"}
R["Zambezian Baikiaea woodlands"] = {"plain": "baikiaea_woodland", "open": [0.12, "kalahari_sand_woodland"], "farm": "miombo_farm", "creek": "zambezian_river", "swamp": "zambezian_floodplain"}
R["Zambezian mopane woodlands"] = {"plain": "mopane_woodland", "farm": "southern_savanna_farm", "creek": "zambezian_river", "swamp": "zambezian_floodplain", "salt": "kalahari_pan"}
R["Angolan mopane woodlands"] = {"plain": "angolan_mopane", "farm": "southern_savanna_farm", "creek": "zambezian_river", "swamp": "zambezian_floodplain", "salt": "kalahari_pan"}
R["Zambezian-Limpopo mixed woodlands"] = {"plain": "mixed_woodland_zim", "farm": "southern_savanna_farm", "creek": "zambezian_river", "swamp": "dambo"}
R["Limpopo lowveld"] = {"plain": "lowveld", "farm": "southern_savanna_farm", "creek": "zambezian_river", "swamp": "riverine_fever_tree"}
R["Central bushveld"] = {"plain": "bushveld", "farm": "southern_savanna_farm", "creek": "karoo_river", "swamp": "dambo", "salt": "kalahari_pan"}
R["Zambezian flooded grasslands"] = {"plain": "zambezian_floodplain", "dense": [0.3, "okavango_island"], "swamp": "papyrus_swamp", "creek": "zambezian_river", "farm": "miombo_farm"}
R["Zambezian coastal flooded savanna"] = {"plain": "zambezi_delta_palms", "swamp": "papyrus_swamp", "mangrove": "east_african_mangrove", "farm": "natal_cane_farm", "creek": "zambezian_river",
    "coast": "tropical_coast", "salt": "tidal_flat"}
# the Kalahari, the Namib and the Karoo
R["Kalahari xeric savanna"] = {"plain": "kalahari_savanna", "creek": "kalahari_riverbed", "salt": "kalahari_pan", "farm": "southern_savanna_farm"}
R["Kalahari Acacia woodlands"] = {"plain": "kalahari_woodland", "creek": "kalahari_riverbed", "salt": "kalahari_pan", "swamp": "zambezian_floodplain"}
R["Etosha Pan halophytics"] = {"plain": "etosha_edge", "salt": "kalahari_pan"}
R["Makgadikgadi halophytics"] = {"plain": "pan_edge_grassland", "salt": "kalahari_pan", "swamp": "zambezian_floodplain"}
R["Namibian savanna woodlands"] = {"split": {"lat": -22.5, "north": "Namibian savanna woodlands, Damaraland and the Kaokoveld's edge", "south": "Namibian savanna woodlands, the Khomas, the Naukluft and the Nama"}}
R["Namibian savanna woodlands, Damaraland and the Kaokoveld's edge"] = {"plain": "namibian_escarpment", "creek": "namib_river", "sand": "kalahari_savanna", "salt": "kalahari_pan"}
R["Namibian savanna woodlands, the Khomas, the Naukluft and the Nama"] = {"plain": "namibian_escarpment", "creek": "namib_river", "sand": "kalahari_savanna", "rock": "quiver_tree_hills", "salt": "kalahari_pan"}
R["Namib Desert"] = {"plain": "namib_gravel", "sand": "namib_dunes", "creek": "namib_river", "coast": "skeleton_coast", "salt": "kalahari_pan"}
R["Kaokoveld desert"] = {"plain": "kaokoveld", "sand": "northern_namib_sand", "creek": "namib_river", "coast": "skeleton_coast"}
R["Nama Karoo shrublands"] = {"plain": "nama_karoo", "creek": "karoo_river", "farm": "karoo_farm", "salt": "kalahari_pan"}
R["Gariep Karoo"] = {"plain": "gariep_desert", "rock": "quiver_tree_hills", "creek": "karoo_river", "farm": "karoo_farm", "salt": "kalahari_pan"}
R["Succulent Karoo xeric shrublands"] = {"plain": "succulent_karoo", "rock": "quiver_tree_hills", "creek": "karoo_river", "farm": "karoo_farm", "coast": "cape_coast"}
R["Namaqualand-Richtersveld steppe"] = {"plain": "succulent_karoo", "rock": "quiver_tree_hills", "creek": "karoo_river", "farm": "karoo_farm", "coast": "cape_coast", "sand": "cape_coast"}
# the Cape, the Drakensberg and the east coast
R["Fynbos shrubland"] = {"plain": "fynbos", "farm": "cape_wheat_farm", "coast": "cape_coast", "sand": "cape_coast", "dense": [0.4, "knysna_forest"]}
R["Renosterveld shrubland"] = {"plain": "renosterveld", "farm": "cape_wheat_farm", "coast": "cape_coast", "high": [[1100, "fynbos"]]}
R["Albany thickets"] = {"plain": "albany_thicket", "farm": "southern_savanna_farm", "coast": "cape_coast", "creek": "karoo_river", "sand": "cape_coast", "high": [[1200, "renosterveld"]]}
R["Knysna-Amatole montane forests"] = {"plain": "knysna_forest", "open": [0.3, "fynbos"], "farm": "cape_wheat_farm", "coast": "cape_coast"}
R["Drakensberg Escarpment savanna and thicket"] = {"plain": "eastern_cape_savanna", "dense": [0.45, "albany_thicket"], "farm": "eastern_highland_farm", "creek": "karoo_river"}
R["Drakensberg grasslands"] = {"plain": "highveld_grassland", "dense": [0.3, "plantation_hills"], "farm": "eastern_highland_farm", "creek": "karoo_river",
    "high": [[1900, "drakensberg_grassland"], [2900, "drakensberg_alpine"]]}
R["Highveld grasslands"] = {"plain": "highveld_grassland", "dense": [0.25, "plantation_hills"], "farm": "highveld_farm", "creek": "karoo_river", "swamp": "dambo", "salt": "kalahari_pan"}
R["Kwazulu Natal-Cape coastal forests"] = {"plain": "natal_coastal_forest", "open": [0.25, "natal_coastal_grassland"], "farm": "natal_cane_farm", "coast": "tropical_coast",
    "mangrove": "east_african_mangrove", "creek": "riverine_fever_tree"}
R["Maputaland coastal forests and woodlands"] = {"plain": "maputaland_woodland", "dense": [0.6, "natal_coastal_forest"], "farm": "natal_cane_farm", "coast": "tropical_coast",
    "mangrove": "east_african_mangrove", "swamp": "papyrus_swamp", "creek": "riverine_fever_tree"}
R["Southern Africa mangroves"] = {"plain": "southern_mangrove_forest", "mangrove": "east_african_mangrove", "swamp": "east_african_mangrove", "coast": "tropical_coast", "farm": "natal_cane_farm"}
# the highlands of the south and Angola
R["Southern Rift Montane forest-grassland"] = {"plain": "montane_grassland", "dense": [0.35, "afromontane_forest"], "farm": "eastern_highland_farm", "creek": "riverine_fever_tree"}
R["Mulanje Montane forest-grassland"] = {"plain": "montane_grassland", "dense": [0.3, "mulanje_cedar_forest"], "farm": "eastern_highland_farm"}
R["Nyanga-Chimanimani Montane forest-grassland"] = {"plain": "montane_grassland", "dense": [0.3, "plantation_hills"], "farm": "eastern_highland_farm"}
R["Angolan montane forest-grassland"] = {"plain": "montane_grassland", "dense": [0.4, "angolan_highland_forest"], "farm": "eastern_highland_farm"}
R["Angolan scarp savanna and woodlands"] = {"plain": "angolan_scarp", "dense": [0.6, "afromontane_lower_forest"], "farm": "congo_farm", "coast": "dry_tropical_coast", "creek": "zambezian_river",
    "mangrove": "west_african_mangrove"}
# Madagascar
R["Madagascar humid forests"] = {"plain": "madagascar_rainforest", "open": [0.35, "savoka"], "farm": "madagascar_paddy", "coast": "tropical_coast", "creek": "forest_river", "swamp": "papyrus_swamp",
    "mangrove": "east_african_mangrove"}
R["Madagascar subhumid forests"] = {"plain": "highland_grassland_mg", "dense": [0.25, "tapia_woodland"], "farm": "madagascar_paddy", "swamp": "papyrus_swamp"}
R["Madagascar ericoid thickets"] = {"plain": "ericoid_thicket", "farm": "madagascar_paddy"}
R["Madagascar dry deciduous forests"] = {"plain": "menabe_savanna", "dense": [0.3, "madagascar_dry_forest"], "farm": "madagascar_dry_farm", "rock": "tsingy", "coast": "dry_tropical_coast",
    "mangrove": "east_african_mangrove", "swamp": "papyrus_swamp", "creek": "madagascar_dry_forest", "salt": "tidal_flat"}
R["Madagascar spiny thickets"] = {"plain": "spiny_forest", "farm": "spiny_farm", "coast": "dry_tropical_coast", "mangrove": "east_african_mangrove"}
R["Madagascar succulent woodlands"] = {"plain": "succulent_woodland_mg", "dense": [0.35, "madagascar_dry_forest"], "farm": "madagascar_dry_farm", "coast": "dry_tropical_coast"}
R["Madagascar mangroves"] = {"plain": "menabe_savanna", "mangrove": "east_african_mangrove", "swamp": "east_african_mangrove", "coast": "dry_tropical_coast", "salt": "tidal_flat",
    "farm": "madagascar_dry_farm", "dense": [0.3, "madagascar_dry_forest"]}
# the islands
R["Comoros forests"] = {"plain": "island_rainforest", "open": [0.5, "island_farm"], "farm": "island_farm", "coast": "tropical_coast", "high": [[1800, "ericoid_thicket"]]}
R["Granitic Seychelles forests"] = {"plain": "seychelles_granite", "coast": "tropical_coast"}
R["Aldabra Island xeric scrub"] = {"plain": "coral_island_scrub", "mangrove": "east_african_mangrove", "swamp": "east_african_mangrove"}
R["Ile Europa and Bassas da India xeric scrub"] = {"plain": "coral_island_scrub", "mangrove": "east_african_mangrove", "swamp": "east_african_mangrove"}
R["Ascension scrub and grasslands"] = {"plain": "ascension", "high": [[600, "green_mountain"]]}
R["St. Helena scrub and woodlands"] = {"plain": "st_helena", "high": [[650, "green_mountain"]]}
R["Canary Islands dry woodlands and forests"] = {"plain": "canary_scrub", "farm": "canary_farm", "high": [[500, "canary_laurisilva", 0.3], [1200, "canary_pine", 0.1], [2000, "canary_summit"]]}
# the Maghreb
atlas = [[1300, "atlas_oak_woodland", 0.05], [1600, "atlas_cedar_forest", 0.15], [2400, "atlas_juniper_steppe"], [3200, "atlas_summit"]]
R["Mediterranean woodlands and forests"] = {"plain": "maquis", "open": [0.12, "maghreb_open_hills"], "farm": "maghreb_farm", "creek": "maghreb_river", "coast": "mediterranean_coast",
    "sand": "mediterranean_coast", "salt": "sahara_salt", "high": atlas}
R["Mediterranean conifer and mixed forests"] = {"plain": "maquis", "open": [0.12, "maghreb_open_hills"], "farm": "maghreb_farm", "creek": "maghreb_river", "coast": "mediterranean_coast",
    "high": [[1200, "atlas_oak_woodland", 0.06], [1500, "atlas_cedar_forest", 0.15], [2500, "atlas_juniper_steppe"], [3200, "atlas_summit"]]}
R["Mediterranean High Atlas juniper steppe"] = {"plain": "atlas_juniper_steppe", "farm": "maghreb_farm", "high": [[3200, "atlas_summit"]]}
R["Mediterranean dry woodlands and steppe"] = {"plain": "alfa_steppe", "dense": [0.2, "aleppo_pine_forest"], "farm": "maghreb_farm", "creek": "maghreb_river", "coast": "mediterranean_coast",
    "salt": "sahara_salt", "sand": "sahara_sand_sheet", "high": [[1200, "saharan_atlas"]]}
R["Mediterranean Acacia-Argania dry woodlands and succulent thickets"] = {"plain": "argan_woodland", "farm": "souss_farm", "creek": "sahara_wadi", "coast": "saharan_coast", "salt": "sahara_salt",
    "sand": "sahara_sand_sheet", "dense": [0.25, "sahara_oasis"], "high": [[1300, "atlas_oak_woodland", 0.05], [2000, "atlas_juniper_steppe"], [3200, "atlas_summit"]]}

LIMITS = {
    "grandidier_baobab": {"north_of": -22.2, "south_of": -19.0, "east_of": 43.3, "west_of": 45.5},   # the Menabe and the Mangoky
    "travellers_palm": {"north_of": -25.8, "south_of": -11.9, "east_of": 43.0},   # Madagascar
    "didierea": {"north_of": -25.8, "south_of": -21.0, "east_of": 43.0, "west_of": 47.2},   # Madagascar's south and south-west
    "welwitschia": {"north_of": -23.8, "south_of": -14.5, "west_of": 15.9},   # the Namib's fog belt from the Kuiseb to southern Angola
    "nara": {"north_of": -28.0, "south_of": -16.0, "west_of": 15.8},
    "quiver_tree": {"north_of": -32.0, "south_of": -24.5, "east_of": 15.5, "west_of": 21.6},   # southern Namibia, Namaqualand, Bushmanland and the Northern Cape
    "argan": {"north_of": 28.8, "south_of": 31.8, "east_of": -10.2, "west_of": -7.5},   # south-western Morocco
    "atlas_cedar": {"north_of": 31.0, "south_of": 36.7, "east_of": -8.5, "west_of": 7.2},   # the Atlas, the Rif and the Algerian mountains (not Spain)
    "king_protea": {"north_of": -34.9, "south_of": -31.0, "east_of": 17.8, "west_of": 27.0},   # the Cape
    "restio": {"north_of": -34.9, "south_of": -29.0, "east_of": 17.0, "west_of": 27.5},
    "fynbos_heath": {"north_of": 30.0, "south_of": 37.7, "west_of": 12.0, "or_south_of": -15.0},   # the Cape's and Drakensberg's ericas and the Maghreb's heath
    "strelitzia": {"north_of": -34.5, "south_of": -24.5, "east_of": 24.0},
    "tree_aloe": {"south_of": -15.0},
    "enset": {"north_of": 3.5, "south_of": 9.8, "east_of": 33.0},   # the enset gardens of southern and south-western Ethiopia
    "dragon_tree": {"north_of": 27.5, "south_of": 33.2, "west_of": -13.0, "or_south_of": 22.5},   # the Canaries and Madeira, and the Horn and southern Arabia
    "candelabra_euphorbia": {"north_of": 27.5, "south_of": 33.2, "west_of": -13.0, "or_south_of": 23.0},
    "doum_palm": {"south_of": 27.6},
    "coconut_palm": {"north_of": -26.5, "south_of": 17.0},
    "oil_palm": {"north_of": -12.5, "south_of": 13.5, "west_of": 41.0},
    "shea": {"north_of": 4.0, "south_of": 14.5, "west_of": 35.0},
    "nere": {"north_of": 4.0, "south_of": 14.5, "west_of": 34.0},
    "limbali": {"north_of": -6.0, "south_of": 6.5, "east_of": 8.0, "west_of": 31.0},
    "congo_giant": {"north_of": -12.0, "south_of": 11.0},
    "musanga": {"north_of": -12.0, "south_of": 10.0, "west_of": 35.0},
    "mopane": {"north_of": -25.0, "south_of": -9.5},
    "camel_thorn": {"south_of": -14.0},
    "silver_terminalia": {"south_of": -3.0},
    "shepherds_tree": {"south_of": -12.0},
    "karee": {"south_of": -17.0},
    "sweet_thorn": {"south_of": -10.0},
    "whistling_thorn": {"north_of": -10.0, "south_of": 10.0, "east_of": 28.0},
    "fever_tree": {"north_of": -30.0, "south_of": 3.0, "east_of": 20.0},
    "kigelia": {"north_of": -30.0, "south_of": 16.0},
    "baobab": {"north_of": -26.0, "south_of": 16.5},
    "giant_groundsel": {"north_of": -5.0, "south_of": 4.5, "east_of": 28.0},   # the East African volcanoes and the Rwenzori, not Ethiopia
}

ONE_IN_HA = {"road_marker": 25.0}   # a piste marker to so many hectares of the desert, wherever a stand names one
for stand in S.values():
    count, kinds = stand["thing"][0], stand["thing"][1]
    for kind, ha in ONE_IN_HA.items():
        if kind in kinds:
            others = sum(v for k, v in kinds.items() if k != kind)
            if others == 0:
                stand["thing"][0] = round(1.0 / ha, 4)
            else:
                kinds[kind] = round(others / (count * ha - 1.0), 4)

ABOUT = open(os.path.join(HERE, 'about.txt')).read().strip()
data = {"format": 1, "about": ABOUT}
layers = json.loads(json.dumps(NA["layers"]))
layers["ground"]["follows"]["bare"] = 0.02   # bare ground stays bare (Jim's rule): the Sahara's and the Namib's few tufts come from the stands' own numbers
data["layers"] = layers
tell = dict(NA["telling"])
tell["about"] = NA["telling"]["about"].replace(
    "ice: the surface is ice, or at least this share of the ground is under snow and ice the year round.",
    "ice: the surface is ice, or at least this share of the ground is under snow and ice the year round (the last ice of Kilimanjaro, Mount Kenya and the Rwenzori).") + \
    " high_not: kinds of ground that the high steps under high_not_under_m do not change: here a swamp keeps its own stand at every height (a papyrus swamp or a dambo on a high plateau is still a swamp)."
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
