"""Writes New Zealand's what-grows-where table (game/data/maps/new_zealand/country.json): run python3 make.py, then
check_country.py on the pack folder. Written by a helper on Southeast Asia's and Europe's pattern, 2026-12-11, from
Muse's reviewed Oceania research of 2026-12-08 and 2026-12-10 (plants side-on, terrain, ground and beaches, iconic wild
places; the critic notes win). No other pack's box reaches New Zealand, so every stand and entry is new. The map's ten
ecoregions are coarse: the belts are told by height (lowland podocarp-broadleaf, beech above, subalpine scrub, tussock,
fellfield and scree, lasting snow and ice), three ecoregions are cut in two, and the kinds that keep to one part of the
country (kauri, pohutukawa, nikau, the beeches and their gaps, the mangrove, the vegetable sheep) are held there by
limits. The reasoning is in about.txt and in each stand's about."""
import json
import os
HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, '..', '..', '..', 'game', 'data', 'maps')
OUT = os.path.join(GAME, 'new_zealand', 'country.json')
EU = json.load(open(os.path.join(GAME, 'europe', 'country.json')))
JP = json.load(open(os.path.join(GAME, 'japan', 'country.json')))
AU = json.load(open(os.path.join(GAME, 'australia', 'country.json')))
MAPPED = [name for name in json.load(open(os.path.join(GAME, 'new_zealand', 'map.json')))["country"]["ecoregions"] if name != "none"]
S = {}
def st(name, creeks, about, tree, shrub, ground, thing, floor, stones=None):
    d = {"creeks": creeks, "about": about, "tree": tree, "shrub": shrub, "ground": ground, "thing": thing}
    if stones: d["stones"] = stones
    d["floor"] = floor
    assert name not in S, name
    S[name] = d
E = [0, {}]
# ground colours: Muse's reviewed samples where there is one (2026-12-10-oceania-ground-beaches-and-names.md and the
# terrain research of 2026-12-08)
GREYWACKE = "b2b1b2"     # Otago schist road gravel, the same pale grey family as greywacke scree
WEST_GRAVEL = "c2c5c9"   # the Taramakau's dry shingle bar
BRAIDED = "b8b4ac"       # Canterbury's braided riverbeds, dry
PUMICE = "a59f8e"        # the Rangipo's pumice lapilli
VOLCANIC = "6c6559"      # the Rangipo's open scoria-rich desert floor
IRONSAND = "3a3a3c"      # dry black ironsand (an eyeball figure, as the critic notes)
TE_PAKI = "d9b36a"       # Te Paki's gold sand
MASON = "c9b18c"         # Mason Bay's grey-gold sand
TUSSOCK = "b49b5e"       # snow tussock over grey-brown soil (the Mackenzie, Molesworth)
KAURI_LITTER = "4a3b2a"  # kauri leaf litter over pale clay (Waipoua)
LIMESTONE = "b0a696"
# not reviewed samples, picked to sit beside them
BEECH = "6a4c32"         # small brown beech leaves
PODOCARP = "3e3424"
PASTURE = "6f9440"
MUD = "3a3128"
PEAT = "3a2a20"
SNOW = "e8eef4"
GREY_SAND = "b4a688"

# ---------------- the north: kauri, podocarp-broadleaf and pohutukawa ----------------
st("kauri_forest", "wet", "Kauri forest on the ridges and hills of the north (Waipoua and Trounson, the Waipoua tableland's edge, the Waitākere and Hunua ranges, the Coromandel's spine, Puketi and Omahuta, Great Barrier): kauri standing clear of the canopy on huge branchless grey trunks, young rickers in narrow cones, rimu, tōtara and miro with them, taraire and tawa (the tawa) and pūriri in the gullies, northern rātā, nīkau and tree ferns beneath, the floor a spongy brown mat of kauri litter over pale clay. Kauri grows only north of about 38 S (Kawhia to the Bay of Plenty's Katikati): south of it rimu takes its place.",
   [600, {"kauri": 3, "rimu": 1, "puriri": 0.6, "kamahi": 0.6, "tawa": 1.2, "northern_rata": 0.5, "nikau": 0.4, "miro": 0.5, "totara": 0.5}], [900, {"ponga": 2, "wheki": 1, "mamaku": 0.6, "tea_tree": 0.3}, 0.2],
   [3000, {"moss_carpet": 2, "bracken": 0.3}], [50, {"log_wet": 4, "basalt_rock": 0.3}], ["litter", 1.0, KAURI_LITTER])
st("northern_broadleaf_forest", "wet", "The warm broadleaf and podocarp forest of the north's lowlands and gullies (Northland's Puketi, Warawara and Russell forests, the Hunua and Waitākere valleys, the Coromandel's lower slopes, the Bay of Plenty's foothills): taraire and tawa (the tawa), pūriri and kohekohe, rimu, kahikatea, tōtara and mataī standing above them, northern rātā starting life on their branches, nīkau palms thick in the damp, mamaku, ponga and whekī beneath, a few kauri on the spurs.",
   [560, {"tawa": 3, "kamahi": 1, "puriri": 1.5, "totara": 0.6, "rimu": 1, "northern_rata": 0.6, "kahikatea": 0.4, "miro": 0.4, "matai": 0.3, "nikau": 1.2, "mamaku": 0.5, "kauri": 0.3, "cabbage_tree": 0.1}], [1000, {"ponga": 2.5, "wheki": 1.5, "mamaku": 0.6, "tea_tree": 0.2}, 0.2],
   [5000, {"moss_carpet": 1.5, "bracken": 0.4}], [60, {"log_wet": 4}], ["jungle", 1.0, "45362a"])
st("north_island_podocarp_forest", "wet", "The lowland podocarp-broadleaf forest of the North Island south of the kauri (Pureora, Whirinaki, the Urewera's valleys, the Kaimai and Mamaku foothills, the Whanganui's hills, Taranaki's lower slopes, the Tararua and Rimutaka foothills): rimu, kahikatea, mataī, miro and tōtara rising over a canopy of tawa and kāmahi, northern rātā on the big trees, nīkau in the damp gullies north of Wellington, mamaku, ponga and whekī beneath; moss and logs on the floor.",
   [560, {"tawa": 3, "rimu": 1.5, "kamahi": 1.5, "kahikatea": 0.6, "matai": 0.6, "miro": 0.6, "totara": 0.8, "northern_rata": 0.6, "nikau": 0.5, "mamaku": 0.4, "cabbage_tree": 0.1}], [1000, {"ponga": 2, "wheki": 2, "mamaku": 0.6}, 0.2],
   [5000, {"moss_carpet": 1.5, "bracken": 0.3}], [60, {"log_wet": 4, "limestone_karren": 0.2}], ["jungle", 1.0, "45382a"])
st("north_island_beech_forest", "wet", "The beech forest of the North Island's ranges (about 600-1250 m: the Kaimanawa and Kaweka ranges, the Urewera's Huiarau, the Ruahine and Tararua, the Kaimai, Pureora's upper slopes, Tongariro's lower flanks): red and silver beech in dark, even stands, hard beech on the lower ridges, kāmahi, rimu and miro among them, whekī in the gullies, the floor open, mossy and brown with small beech leaves.",
   [620, {"red_beech": 3, "kamahi": 1.5, "silver_beech": 2.5, "rimu": 0.8, "hard_beech": 1, "miro": 0.5}], [700, {"wheki": 1.5, "ponga": 0.6, "tea_tree": 0.2}, 0.15],
   [4000, {"moss_carpet": 2}], [70, {"log_wet": 4, "granite_mossy": 0.6}], ["leaves", 1.0, BEECH])
st("manuka_kanuka_scrub", "some", "Mānuka and kānuka scrub on cut-over and reverting hill country (all through the North Island's hills from Northland to the Wairarapa, the Marlborough Sounds and Nelson's hills, Banks Peninsula, Otago's coast hills): close stands of kānuka ten to eighteen metres high with mānuka (the tea tree, Leptospermum, the same genus) beneath and at the edges, gorse thickets where the stock were, ponga in the gullies, cabbage trees and a tōtara or two left standing, bracken and pasture grass in the gaps.",
   [300, {"kanuka": 6, "tea_tree": 2, "cabbage_tree": 0.3, "totara": 0.2}, 0.05], [1500, {"tea_tree": 3, "gorse_scrub": 1.5, "ponga": 0.8, "wheki": 0.4, "blackberry": 0.3}, 0.15],
   [14000, {"bracken": 3, "pasture": 2}], [15, {"log_wet": 1, "dead_tree": 0.5}], ["litter", 0.8, "6a5438"])
st("north_hill_pasture", "some", "Sheep, beef and dairy country of the North Island and the northern South Island (Northland's rolling hills, the Waikato and the King Country, Taranaki's ring plain, Hawke's Bay, the Manawatū and Rangitīkei, the Wairarapa, the Gisborne hill country, Golden Bay's flats): ryegrass and clover pasture over the hills, gorse and blackberry along the fences and gullies, mānuka and kānuka coming back on the steep faces, cabbage trees, tōtara and pūriri left standing in the paddocks, ponga in the damp hollows, slips on the soft hills.",
   [20, {"totara": 2, "cabbage_tree": 2, "kanuka": 2, "puriri": 0.6, "ponga": 0.5, "dead_tree": 0.3}, 0.02], [60, {"gorse_scrub": 3, "tea_tree": 1.5, "blackberry": 1}, 0.03],
   [45000, {"pasture": 8, "bracken": 0.6}, 0.8], [3, {"log_wet": 1, "limestone_karren": 0.3}], ["grass", 1.0, PASTURE])
st("north_coast_bush", "some", "The coasts of the North Island and the Marlborough Sounds (Northland's east coast bays, the Hauraki Gulf islands, the Coromandel, the Bay of Plenty and the East Cape, the Kāpiti and Wellington coasts, the Sounds' headlands): north of about 39 S gnarled, many-trunked pōhutukawa leaning over the cliffs and beaches, crimson at Christmas; south of it kānuka in their place; pūriri, cabbage trees, nīkau and ponga in the gullies, harakeke (flax) and mānuka on the faces, toetoe and gorse, rocky platforms and drift at the foot.",
   [120, {"pohutukawa": 4, "kanuka": 2, "puriri": 0.6, "cabbage_tree": 1, "nikau": 0.4, "ponga": 0.3}, 0.05], [600, {"harakeke": 3, "tea_tree": 1.5, "toetoe": 1, "gorse_scrub": 0.6}, 0.1],
   [8000, {"pasture": 1.5, "bracken": 1, "marram": 0.6}], [20, {"basalt_rock": 1.5, "driftwood": 1}], ["sand", 0.5, "b8a27c"], [0.1, "5a554e"])
st("north_farm", "some", "Farms near the towns of the North Island and the northern South Island (round Whangārei, Auckland's Franklin, Hamilton and the Waikato, Tauranga and Te Puke, Hastings and Napier, Palmerston North, Masterton, Nelson and Blenheim): dairy and drystock pasture in paddocks, radiata pine shelterbelts and woodlots (a planted tree, drawn only here, by the towns, at its full wild height), cabbage trees, tōtara and pūriri in the paddocks, gorse and blackberry hedges. Orchards, kiwifruit and vineyards are not drawn.",
   [30, {"radiata_pine": 3, "totara": 1, "cabbage_tree": 1.5, "puriri": 0.5, "kanuka": 0.5}, 0.03], [40, {"gorse_scrub": 2, "blackberry": 0.5}, 0.02],
   [45000, {"pasture": 9}, 0.85], [1, {"log_wet": 1}], ["grass", 1.0, PASTURE])
st("gold_sand_dunes", "dry", "The gold sand beaches and dunes of the north and of Golden Bay (Te Oneroa-a-Tōhē / Ninety Mile Beach and the Te Paki dunes, the Hokianga's north head, Pouto and the Kaipara's mouth, the east coast's bays from Matai Bay to Pākiri, Abel Tasman's granite sand, Farewell Spit): pale gold sand rippled by the wind, marram (planted to hold it) and pīngao and spinifex (not drawn) on the foredunes, harakeke, toetoe and mānuka behind, a few kānuka in the hollows, driftwood on the tide line.",
   [5, {"kanuka": 1, "cabbage_tree": 0.3}, 0.0], [150, {"harakeke": 1, "toetoe": 1.5, "tea_tree": 1}, 0.02],
   [6000, {"marram": 4, "pasture": 0.5, "bracken": 0.3}, 0.05], [6, {"driftwood": 2}], ["sand", 1.0, TE_PAKI])
st("grey_sand_dunes", "dry", "The grey and grey-gold sand beaches and dunes of the North Island's south and the eastern South Island (the Bay of Plenty's pumice sand from Waihī to Ōhope, the Manawatū's dunes from the Rangitīkei to Waikanae, the Wairarapa's and Hawke's Bay's shores, Pegasus Bay, Kaitorete Spit, Otago's beaches): marram on the foredunes, toetoe, harakeke and a little mānuka behind, the grass grazed or held by pine further back, driftwood on the tide line.",
   [3, {"kanuka": 1}, 0.0], [100, {"toetoe": 1.5, "harakeke": 1, "tea_tree": 0.4}, 0.02],
   [6000, {"marram": 5, "pasture": 0.6}, 0.05], [8, {"driftwood": 2}], ["sand", 1.0, GREY_SAND])
st("ironsand_dunes", "dry", "The black ironsand beaches and dunes of Taranaki's coast (from the Mōhakatino past New Plymouth and Ōakura round to Pātea): near-black titanomagnetite sand, hot underfoot at noon, marram on the foredunes, harakeke and toetoe behind, papa cliffs and boulder banks at the river mouths, driftwood piled on the tide line.",
   [2, {"kanuka": 1}, 0.0], [100, {"harakeke": 1.5, "toetoe": 1}, 0.02],
   [5000, {"marram": 5, "pasture": 0.5}, 0.04], [10, {"driftwood": 3, "basalt_rock": 0.6}], ["sand", 1.0, IRONSAND])
st("lowland_wetland", "wet", "The lowland swamps and lake margins (the Kaipara's and the Hauraki's last swamps, the Waikato's peat lakes and Whangamarino, the Manawatū's Moutoa and Lake Horowhenua, the Wairarapa's Lake Wairarapa margins, Te Waihora's edge, Otago's Waihola and the Taieri's scroll plain): raupō (the cattail, Typha orientalis) in reed beds, harakeke and toetoe on the banks, mānuka on the peat, kahikatea and cabbage trees standing in the wet, a little sphagnum and red tussock.",
   [80, {"kahikatea": 4, "cabbage_tree": 3, "tea_tree": 1, "dead_tree": 0.3}, 0.05], [800, {"harakeke": 3, "tea_tree": 2, "toetoe": 1.5}, 0.15],
   [20000, {"cattail": 5, "sphagnum_bog": 0.6, "red_tussock": 0.3}, 0.5], [5, {"log_river": 1}], ["mud", 0.9, MUD])
st("kahikatea_swamp_forest", "wet", "Kahikatea swamp forest of the wet flats (Westland's Ōkārito, Whataroa and Saltwater forests, the Buller's and the Grey's lowlands, Golden Bay's and South Westland's river flats): tall, narrow kahikatea standing close in standing water and black mud, their buttressed feet in the wet, cabbage trees, a few mataī and tōtara on the rises, harakeke, whekī and mānuka at the edges, raupō in the open water.",
   [500, {"kahikatea": 6, "cabbage_tree": 1, "matai": 0.4, "totara": 0.3}, 0.2], [600, {"harakeke": 2, "wheki": 1, "tea_tree": 1, "ponga": 0.4}, 0.1],
   [9000, {"cattail": 2, "moss_carpet": 1, "sphagnum_bog": 0.5}, 0.3], [30, {"log_wet": 3}], ["mud", 0.8, "3a3026"])
st("mangrove", "wet", "The mangroves of the northern harbours (the Kaipara, Hokianga, Whangārei and Bay of Islands, the Waitematā and Manukau, the Firth of Thames, Tauranga Harbour, Ōhiwa, Kawhia): grey mangrove (Avicennia marina) a few metres high, low and dense, with pencil roots in the grey mud, raupō and flax where the water freshens. Avicennia grows only north of about 38 S; south of it the same ground is bare tidal mud.",
   [600, {"avicennia": 1}, 0.3], E, [2000, {"harakeke": 1, "cattail": 1}, 0.2], E, ["mud", 1.0, "4a4036"])
st("estuary_flats", "wet", "Estuaries and tidal flats (the northern harbours' mud flats, the Avon-Heathcote and Te Waihora's edge, the Waimea and Havelock flats, Westland's lagoon mouths, Awarua Bay and the New River estuary): grey mud and shell at low tide, a few low mangroves in the north, sea rush and saltmarsh (not drawn) with raupō and harakeke at the landward edge, driftwood on the tide line.",
   [20, {"avicennia": 1}, 0.0], [100, {"harakeke": 1, "tea_tree": 0.4}, 0.02],
   [3000, {"cattail": 1}, 0.05], [6, {"driftwood": 1, "log_river": 1}], ["mud", 1.0, "5a5248"])
st("lowland_stream", "wet", "Streams and rivers of the North Island and the northern South Island's lowlands (the Waikato's, the Whanganui's and the Mōkau's tributaries, the Wairoa, the Ōtaki and the Hutt, Nelson's and Marlborough's rivers): kahikatea, tōtara and cabbage trees along the banks, ponga, mamaku and nīkau leaning over in the north, tawa and kāmahi on the slopes, harakeke and toetoe on the gravel, blackberry in the gaps, logs jammed on the bars, grey greywacke cobbles.",
   [220, {"kahikatea": 2, "cabbage_tree": 2, "totara": 1, "kanuka": 1, "ponga": 1, "mamaku": 0.6, "nikau": 0.4, "kamahi": 0.6, "tawa": 0.6}, 0.1], [700, {"harakeke": 2, "toetoe": 2, "wheki": 1, "blackberry": 0.6}, 0.15],
   [10000, {"pasture": 1, "bracken": 1, "cattail": 0.6, "moss_carpet": 0.6}, 0.3], [30, {"log_river": 3, "log_wet": 1, "granite_boulder": 0.6}], ["grit", 0.6, "9a9690"], [0.25, "8e8c88"])
st("north_island_bluffs", "some", "Bluffs, gorges and outcrops of the North Island's and the Sounds' lower country (the soft papa cliffs of the Whanganui and the Rangitīkei, the ignimbrite gorges round Taupō and the Waikato, Waitomo's limestone, the Auckland and Northland volcanic cones' scoria and basalt, the Wairarapa's greywacke): rock faces with kānuka, kāmahi and (north of 39 S) pōhutukawa holding on, mānuka, harakeke and toetoe on the ledges, ponga in the shade, limestone, basalt and broken rock at the foot.",
   [60, {"pohutukawa": 0.6, "kanuka": 3, "kamahi": 1}, 0.02], [400, {"tea_tree": 2, "harakeke": 1.5, "toetoe": 1, "ponga": 0.6}, 0.05],
   [5000, {"bracken": 1, "pasture": 1, "moss_carpet": 0.6}, 0.05], [200, {"limestone_karren": 2, "basalt_rock": 1.5, "basalt_heap": 0.6, "talus": 1}], ["rock", 0.8, "a09a8e"], [0.4, "8a857c"])
st("volcanic_plateau_tussock", "some", "The red tussock and scrub of the North Island's high plateau (about 900 m and up where the forest is gone: the Desert Road and the Rangipo Desert's edge, the Waiouru plateau, Tongariro's and Ruapehu's ring plain, the Kaimanawa's tops, the Moawhango and the Ruahine's open tops): copper red tussock over pale pumice and ash, inaka (Dracophyllum) and mānuka in the gullies, heather and broom spreading, a stunted mountain beech or a kānuka alone, grazed pasture where the farms reach up, dark scoria showing through.",
   [10, {"mountain_beech": 1, "kanuka": 1}, 0.0], [500, {"inaka": 2, "tea_tree": 2, "broom": 0.4, "gorse_scrub": 0.2}, 0.05],
   [25000, {"red_tussock": 5, "pasture": 1.5, "snow_tussock": 0.6, "bracken": 0.3}, 0.5], [20, {"basalt_rock": 1, "lava_aa": 0.3}], ["grit", 0.7, PUMICE])
st("volcanic_alpine", "dry", "The bare tops of the North Island's volcanoes (Ruapehu, Ngāuruhoe and Tongariro above about 1800 m, Taranaki's upper cone, the Rangipo Desert's scoria): black and red scoria, ash and lava flows, the Red Crater's earth, a few tussocks, snow tōtara mats and inaka in the sheltered hollows, snow banks into summer.",
   E, [40, {"snow_totara": 1, "inaka": 0.5}, 0.01],
   [3000, {"red_tussock": 1, "snow_tussock": 1, "moss_carpet": 1}, 0.03], [250, {"lava_aa": 3, "basalt_heap": 2, "basalt_rock": 2, "snow_patch": 0.4}], ["grit", 0.9, VOLCANIC], [0.6, "5a544c"])

# ---------------- the South Island's lowland forests ----------------
st("lowland_beech_podocarp", "wet", "The mixed beech-podocarp forest of the South Island's valleys and lowlands (the Buller and Grey valleys, Kahurangi's and the Paparoa's foothills, the Maruia and Lewis Pass, South Westland's Haast and Paringa, Fiordland's eastern lakes and the valley floors of the glacier country): red beech on the fertile flats, silver beech up the slopes, hard beech on the northern ridges, rimu and kahikatea standing tall, kāmahi, rātā (the northern rātā; southern rātā is its near twin), miro and mataī among them, whekī, ponga and mamaku beneath. In the beech gap of central Westland (between the Taramakau and the Paringa) there is no beech: rimu, kāmahi and kahikatea take its place.",
   [580, {"red_beech": 3, "rimu": 2, "silver_beech": 2.5, "kamahi": 2, "hard_beech": 1, "kahikatea": 0.6, "miro": 0.6, "northern_rata": 0.6, "matai": 0.3}], [900, {"wheki": 2, "ponga": 1, "mamaku": 0.6, "tea_tree": 0.2}, 0.15],
   [5000, {"moss_carpet": 2.5, "bracken": 0.2}], [70, {"log_wet": 4, "granite_mossy": 0.6}], ["leaves", 1.0, "58432e"])
st("westland_podocarp_forest", "wet", "The podocarp rain forest of central Westland's beech gap (the coast and river flats from the Taramakau and Hokitika to Ōkārito, Whataroa, Franz Josef and Fox, Lake Ianthe and Lake Mapourika): tall rimu over a canopy of kāmahi and southern rātā (shown by the northern rātā), kahikatea on the wet flats, miro and tōtara, nīkau north of Ōkārito, mamaku, whekī and ponga crowding the understorey, every log and trunk under moss; no beech at all.",
   [600, {"rimu": 4, "kamahi": 2.5, "kahikatea": 1.5, "northern_rata": 1, "miro": 0.8, "totara": 0.5, "nikau": 0.4, "mamaku": 0.6}], [1100, {"wheki": 2, "ponga": 1, "mamaku": 0.8, "tea_tree": 0.2}, 0.2],
   [6000, {"moss_carpet": 3}], [70, {"log_wet": 5}], ["jungle", 1.0, PODOCARP])
st("kamahi_rata_montane", "wet", "The beech-free mountain forest (central Westland's slopes from about 400 m to the treeline, Taranaki's mountain forest): kāmahi in a dense, dripping canopy, southern rātā (the northern rātā) crimson in a good summer, mountain tōtara (the tōtara) and a few rimu and miro, whekī and inaka beneath, everything wrapped in moss: the 'goblin forest'.",
   [650, {"kamahi": 5, "northern_rata": 2, "totara": 1, "rimu": 0.6, "miro": 0.6}], [900, {"wheki": 1.5, "inaka": 0.6, "ponga": 0.3}, 0.15],
   [6000, {"moss_carpet": 4}], [60, {"log_wet": 3, "granite_mossy": 1}], ["moss", 0.9, "4e4a30"])
st("southern_podocarp_forest", "wet", "The podocarp forest of Southland and the Catlins (the Catlins' coast forests, the Longwood and Takitimu foothills, Waituna's and Seaward Forest's remnants, the Waiau's lower valley): rimu, kahikatea, mataī, miro and tōtara over kāmahi and southern rātā (the northern rātā), silver beech coming in on the hills, whekī thick beneath, moss on every log.",
   [580, {"rimu": 3, "kamahi": 2.5, "silver_beech": 1.5, "kahikatea": 1, "totara": 0.8, "miro": 0.8, "matai": 0.6, "northern_rata": 0.5}], [1000, {"wheki": 2.5, "tea_tree": 0.3}, 0.15],
   [5000, {"moss_carpet": 3}], [60, {"log_wet": 4}], ["leaves", 1.0, "4e3c2a"])
st("eastern_podocarp_remnant", "some", "The dry podocarp and broadleaf forest of the east (Banks Peninsula's Hinewai and Montgomery Park, Peel Forest, Riccarton Bush, Oxford Forest, the Kaikōura coast's remnants, Otago's coast hills): tōtara and mataī with heavy flaking bark, kahikatea on the wet ground, kānuka thick where it came back, black beech on the foothills, cabbage trees at the edges.",
   [450, {"totara": 3, "matai": 2, "kahikatea": 1.5, "kanuka": 2, "black_beech": 1, "cabbage_tree": 0.5, "kamahi": 0.5}], [600, {"wheki": 1, "tea_tree": 1, "ponga": 0.3}, 0.1],
   [5000, {"moss_carpet": 1, "bracken": 0.6}], [40, {"log_wet": 2, "basalt_rock": 0.6}], ["litter", 0.9, "5e4a34"])
st("black_beech_kanuka_forest", "some", "The dry lowland beech forest of the northern South Island and the North Island's east (the Marlborough Sounds' and Nelson's hills, the Richmond Range's foothills, the Wairau's and the Waimea's sides, the Rimutaka's and the Wairarapa's dry faces): black beech with its trunks black with sooty mould, hard and red beech on better soils, kānuka where it was burnt, tōtara and kāmahi between, the floor dry, open and brown.",
   [600, {"black_beech": 4, "kanuka": 2, "hard_beech": 1.5, "totara": 0.6, "red_beech": 1, "kamahi": 0.6}], [400, {"tea_tree": 1, "wheki": 0.6, "ponga": 0.3}, 0.05],
   [4000, {"moss_carpet": 1.5, "bracken": 0.3}], [50, {"log_wet": 2, "granite_mossy": 0.4}], ["leaves", 1.0, BEECH])

# ---------------- beech in the mountains ----------------
st("montane_beech_forest", "wet", "The mountain beech forest of the South Island (from about 500 m to the treeline: Nelson Lakes, Lewis Pass and the Spenser Mountains, Kahurangi's and the Richmond Range's slopes, Arthur's Pass, the Haast and Makarora valleys, Mount Aspiring's valleys, the Eglinton and Hollyford, Fiordland's slopes, the Catlins' and Southland's ranges): silver beech in the wet west and south, mountain beech in the drier east, red beech lower down, kāmahi, mountain tōtara (the tōtara), a few rimu and miro, the understorey open, the floor a soft carpet of moss and small beech leaves.",
   [650, {"silver_beech": 4, "kamahi": 2, "mountain_beech": 3, "totara": 0.6, "red_beech": 1.5, "rimu": 0.6, "miro": 0.4}], [600, {"wheki": 1, "inaka": 0.3, "tea_tree": 0.2}, 0.1],
   [4000, {"moss_carpet": 3}], [70, {"log_wet": 4, "granite_mossy": 1}], ["leaves", 1.0, BEECH])
st("dry_mountain_beech_forest", "some", "The mountain beech forest of the dry east (Craigieburn, Arthur's Pass' eastern side, the Puketeraki, the Hurunui and the Waimakariri's gorge, Lake Ōhau, the Lindis and the Dunstan's edges, the Molesworth's few stands): an even, dense stand of small-leaved mountain beech ten to fifteen metres high, black beech lower down, the understorey almost bare, a little mānuka and inaka at the edges, moss and brown leaves underfoot, tussock right up to the forest edge.",
   [1000, {"mountain_beech": 8, "kanuka": 0.5, "black_beech": 1, "totara": 0.2}], [150, {"tea_tree": 1, "inaka": 0.5}, 0.03],
   [2000, {"moss_carpet": 2, "snow_tussock": 0.4}], [50, {"log_wet": 2, "talus": 1}], ["leaves", 1.0, "7a5a3a"])
st("beech_treeline", "some", "The beech at the treeline (about 1400 m at 38 S falling to 900 m at 46 S on the coastal ranges, 200-300 m higher inland): mountain beech, and silver beech in the wet west, stunted and close-packed, wind-shorn to a few metres, kāmahi and mountain tōtara in the beech gaps, inaka and snow tōtara at the edge, tussock beyond.",
   [900, {"mountain_beech": 5, "kamahi": 1.5, "silver_beech": 2, "totara": 0.6}], [800, {"inaka": 2, "snow_totara": 0.6, "wheki": 0.3}, 0.1],
   [5000, {"moss_carpet": 3, "snow_tussock": 0.5}], [60, {"log_wet": 2, "talus": 1}], ["leaves", 0.9, BEECH])
st("subalpine_scrub", "some", "Subalpine scrub and tussock above and beside the treeline (the Tararua and Ruahine tops, Taranaki's and Ruapehu's scrub belts, the Southern Alps' and Fiordland's subalpine slopes, Kahurangi's Gouland Downs, Rakiura's and the Catlins' tops): inaka (Dracophyllum) like small grass-trees, snow tōtara in dark mats, mānuka and the daisies and hebes (not drawn), mountain tōtara (the tōtara) and kāmahi crouched in the hollows, red and snow tussock in the open.",
   [30, {"totara": 2, "kamahi": 1}, 0.02], [1800, {"inaka": 4, "snow_totara": 1, "tea_tree": 1}, 0.2],
   [20000, {"red_tussock": 3, "snow_tussock": 2, "moss_carpet": 1}, 0.4], [60, {"talus": 1, "granite_mossy": 0.6, "basalt_rock": 0.3}], ["grass", 0.7, "a08a58"])

# ---------------- the West Coast's open country, coasts and rivers ----------------
st("west_coast_flats", "wet", "The cleared flats and terraces of the West Coast (the Buller's, the Grey's and the Hokitika's dairy flats, Karamea's, Harihari's and Whataroa's paddocks, the old gold-dredged and pakihi terraces): wet pasture with rushes, sphagnum and mānuka on the pakihi, gorse and blackberry on the cut-over, cabbage trees and the odd kahikatea standing alone, flax and toetoe along the drains, the forest's dark wall behind.",
   [25, {"kahikatea": 1, "cabbage_tree": 1, "tea_tree": 1, "dead_tree": 0.3}, 0.02], [300, {"tea_tree": 3, "gorse_scrub": 1.5, "harakeke": 1, "toetoe": 1, "blackberry": 0.3}, 0.05],
   [35000, {"pasture": 6, "sphagnum_bog": 1, "bracken": 0.6}, 0.7], [5, {"log_wet": 1, "glacial_erratic": 0.3}], ["grass", 0.9, "5e8a3e"])
st("pakihi_bog", "wet", "The bogs and pakihi of the wet west and south (the West Coast's pakihi terraces, Westland's and Fiordland's raised bogs, the Awarua and Waituna wetlands of Southland, Rakiura's Freshwater flats): sphagnum moss in red and green hummocks, wire rush and red tussock, mānuka low and scattered, flax and inaka, a few stunted kahikatea, black peat water.",
   [40, {"tea_tree": 3, "kahikatea": 1, "dead_tree": 0.5}, 0.02], [1500, {"tea_tree": 4, "harakeke": 1, "inaka": 0.5}, 0.2],
   [22000, {"sphagnum_bog": 4, "red_tussock": 1, "cattail": 0.6, "moss_carpet": 0.4}, 0.5], [5, {"log_wet": 1}], ["mud", 0.8, PEAT])
st("west_coast_coast", "wet", "The West Coast's and Kahurangi's coastal forest (the Heaphy coast, Karamea, the Paparoa coast at Punakaiki and the Pancake Rocks, the Grey's and the Hokitika's coast, Ōkārito; Golden Bay's and Wharariki's headlands): nīkau palms in groves under southern rātā (the northern rātā), kāmahi and rimu, mamaku, whekī and ponga, flax on every bluff; nīkau south to about Ōkārito (43.3 S); limestone and granite at the shore, drift logs piled on the beaches.",
   [300, {"nikau": 3, "northern_rata": 2, "kamahi": 2, "mamaku": 1, "rimu": 0.6, "cabbage_tree": 0.4}, 0.1], [900, {"harakeke": 3, "wheki": 1, "ponga": 1, "toetoe": 0.6}, 0.1],
   [6000, {"moss_carpet": 1, "bracken": 0.5, "marram": 0.3}], [40, {"limestone_karren": 1, "driftwood": 1.5, "log_wet": 1, "granite_mossy": 0.5}], ["jungle", 0.8, "45382a"])
st("west_coast_beach", "dry", "The West Coast's beaches (from Karamea and Westport past Greymouth, Hokitika and Ōkārito to Haast and Jackson Bay; the glacier rivers' mouths): grey sand mixed with pale shingle of schist, granite and greywacke, huge drifts of whitened logs from the rivers, flax, toetoe and mānuka on the low dune, a cabbage tree or a nīkau behind.",
   [6, {"cabbage_tree": 1, "nikau": 0.5, "kamahi": 0.5}, 0.0], [300, {"harakeke": 3, "toetoe": 1, "tea_tree": 1}, 0.04],
   [3000, {"marram": 2, "pasture": 0.5}, 0.03], [40, {"driftwood": 5, "log_river": 1, "granite_boulder": 0.6}], ["sand", 1.0, "8e8a84"], [0.35, WEST_GRAVEL])
st("west_coast_river", "wet", "The rivers of the wet west and south (the Buller, the Grey, the Taramakau, the Waiho out of the Franz Josef, the Fox, the Haast, the Arawhata, Fiordland's and Southland's rivers): wide grey shingle beds, milky glacial water in braided channels, flood-thrown logs and driftwood, toetoe, flax and mānuka on the bars, kahikatea, kāmahi, silver beech and rātā (the northern rātā) on the banks, mamaku in the north.",
   [180, {"kahikatea": 2, "kamahi": 1, "cabbage_tree": 1, "silver_beech": 1.5, "rimu": 0.6, "northern_rata": 0.5, "mamaku": 0.5}, 0.05], [600, {"toetoe": 2, "harakeke": 2, "tea_tree": 1, "wheki": 1, "gorse_scrub": 0.5}, 0.1],
   [6000, {"moss_carpet": 1, "pasture": 0.8, "bracken": 0.5}, 0.2], [60, {"log_river": 3, "driftwood": 1.5, "granite_boulder": 1, "glacial_erratic": 0.4}], ["grit", 0.9, WEST_GRAVEL], [0.6, WEST_GRAVEL])
st("west_rock", "wet", "Crags and karst of the wet north-west (Kahurangi's marble of Mount Owen and Mount Arthur, the Paparoa's limestone gorges and the Pancake Rocks, the Oparara arches, the granite of the Paparoa's tops, the gorges of the Buller and the Karamea, Westland's schist bluffs): grey limestone fluted and pitted, granite and schist faces, silver beech, kāmahi and rātā (the northern rātā) clinging in the cracks, inaka and mountain flax (the harakeke) on the ledges, moss everywhere.",
   [150, {"silver_beech": 2, "kamahi": 3, "northern_rata": 1, "mountain_beech": 1, "totara": 0.5}, 0.02], [600, {"inaka": 2, "wheki": 0.6, "harakeke": 0.6, "snow_totara": 0.3}, 0.05],
   [5000, {"moss_carpet": 3, "snow_tussock": 1}, 0.1], [250, {"granite_mossy": 3, "talus": 2, "limestone_karren": 1, "limestone_pavement": 0.6, "granite_boulder": 1}], ["rock", 0.8, "6e6c66"], [0.4, "7a7872"])
st("west_farm", "wet", "Farms near the towns of the West Coast, Southland and the far south (round Westport, Greymouth and Hokitika, Invercargill, Gore and the Southland plains, Te Anau, Golden Bay's Tākaka): dairy pasture in wet green paddocks, radiata pine shelterbelts and woodlots (a planted tree, drawn only here, by the towns, at its full wild height), gorse hedges, cabbage trees and flax along the drains.",
   [30, {"radiata_pine": 3, "cabbage_tree": 1.5, "kahikatea": 0.3}, 0.03], [50, {"gorse_scrub": 3, "harakeke": 0.6}, 0.02],
   [45000, {"pasture": 9}, 0.85], [1, {"log_wet": 1}], ["grass", 1.0, "5e8a3e"])

# ---------------- Fiordland, Southland, Rakiura ----------------
st("fiord_walls", "wet", "The fiord walls and granite faces of Fiordland (Milford Sound / Piopiotahi under Mitre Peak, Doubtful and Dusky Sounds, the Hollyford, Cleddau and Arthur valleys' walls, the Darran Mountains): gneiss and granite rising sheer from the water, silver beech, kāmahi and southern rātā (the northern rātā) rooted in a mat of moss on near-vertical rock, the scars of tree avalanches, waterfalls after every storm, inaka and mountain flax on the ledges.",
   [250, {"silver_beech": 3, "kamahi": 2, "northern_rata": 1.5, "mountain_beech": 1, "miro": 0.3}, 0.02], [500, {"inaka": 2, "harakeke": 0.6, "wheki": 0.6}, 0.05],
   [6000, {"moss_carpet": 4, "snow_tussock": 0.6}, 0.1], [200, {"granite_mossy": 4, "granite_boulder": 1, "talus": 1.5}], ["moss", 0.7, "4a4a36"], [0.3, "6a6862"])
st("southern_coast", "wet", "The wild southern coasts (Fiordland's outer coast, Te Waewae Bay and the Catlins' headlands, Bluff, Rakiura's shores, the Otago coast's southern bays): wind-shorn southern rātā (the northern rātā), kāmahi and tōtara leaning inland, inaka and flax thick on the faces, whekī in the hollows, the forest floor of moss, rocks and kelp-strewn shingle at the foot.",
   [250, {"northern_rata": 2, "kamahi": 3, "totara": 1, "rimu": 0.5}, 0.1], [1200, {"harakeke": 3, "inaka": 1, "wheki": 1, "tea_tree": 1, "toetoe": 0.4}, 0.2],
   [6000, {"moss_carpet": 2, "red_tussock": 0.4, "marram": 0.3}], [40, {"granite_mossy": 2, "driftwood": 1, "log_wet": 1}], ["moss", 0.7, "4a4a30"])
st("southern_dunes", "dry", "The grey-gold sands of the far south (Mason Bay and Doughboy Bay on Rakiura, Ōreti Beach, Te Waewae Bay, the Catlins' bays, Fiordland's few beaches): wide grey-gold beaches, marram on the foredunes and the old parabolic dunes behind, flax, mānuka and tussock in the hollows, driftwood.",
   [3, {"tea_tree": 1}, 0.0], [200, {"harakeke": 1.5, "tea_tree": 1, "toetoe": 0.5}, 0.03],
   [5000, {"marram": 4, "red_tussock": 0.4, "pasture": 0.4}, 0.05], [8, {"driftwood": 3}], ["sand", 1.0, MASON])
st("lowland_pasture", "some", "The lowland pasture of the wet plains (the Southland plains round Invercargill, Gore and Winton, the Waiau's and the Mataura's flats, Taranaki's ring plain, Golden Bay's and Karamea's dairy flats, Te Anau's basin): green ryegrass and clover paddocks, gorse hedges and broom, cabbage trees and flax along the drains, a tōtara or a kānuka left standing.",
   [15, {"cabbage_tree": 2, "kanuka": 0.5, "totara": 0.5, "dead_tree": 0.2}, 0.02], [80, {"gorse_scrub": 4, "broom": 1, "harakeke": 0.6, "blackberry": 0.3}, 0.03],
   [45000, {"pasture": 9, "bracken": 0.2}, 0.8], [2, {"log_wet": 1}], ["grass", 1.0, "5e8a3e"])
st("rakiura_forest", "wet", "The beech-free forest of Rakiura / Stewart Island (from Oban's Halfmoon Bay and Paterson Inlet to the Freshwater valley and the Tin Range's foot): rimu standing over kāmahi and southern rātā (the northern rātā), miro, tōtara and kahikatea, whekī and inaka beneath, the floor a deep moss carpet; no beech on the whole island.",
   [600, {"rimu": 4, "kamahi": 3, "northern_rata": 2, "miro": 1, "totara": 0.6, "kahikatea": 0.6}], [1200, {"wheki": 2, "inaka": 0.6, "tea_tree": 0.4}, 0.2],
   [6000, {"moss_carpet": 4}], [60, {"log_wet": 4, "granite_mossy": 1}], ["moss", 0.8, "3e3a28"])
st("rakiura_scrub", "wet", "The scrub, bog and granite domes of Rakiura's tops and open country (Mount Anglem / Hananui, the Tin Range, Gog and Magog, the southern granite country, the Freshwater flats' edges): mānuka and inaka in a dense, waist-to-head-high scrub, stunted rātā and kāmahi, snow tōtara and red tussock on the tops, sphagnum in the wet, grey granite domes and boulders.",
   [40, {"tea_tree": 2, "northern_rata": 1, "kamahi": 1}, 0.02], [3000, {"tea_tree": 3, "inaka": 3, "snow_totara": 0.5, "harakeke": 1}, 0.3],
   [15000, {"red_tussock": 2, "sphagnum_bog": 2, "moss_carpet": 2}, 0.3], [40, {"granite_boulder": 2, "granite_mossy": 1}], ["moss", 0.7, "4a4630"], [0.2, "8a8680"])

# ---------------- the east: plains, basins, tussock and scree ----------------
st("canterbury_plains_pasture", "some", "The Canterbury Plains and the eastern downs (from the Waipara to the Waitaki, the Amuri and the Hurunui's downs, the coastal plains of North Otago): flat green pasture, irrigated dairy and sheep paddocks to the horizon, gorse and broom hedges, cabbage trees and the odd kānuka, the shingle of the old riverbeds showing through the thin soil. (The pine and macrocarpa shelterbelts are drawn by the towns only.)",
   [10, {"cabbage_tree": 2, "kanuka": 1, "totara": 0.5, "matai": 0.2, "dead_tree": 0.2}, 0.01], [50, {"gorse_scrub": 3, "broom": 1.5, "blackberry": 0.4}, 0.02],
   [45000, {"pasture": 9, "bracken": 0.2, "lupine": 0.1}, 0.8], [1, {"log_river": 1}], ["grass", 1.0, "7a9448"], [0.1, BRAIDED])
st("south_farm", "some", "Farms near the towns of the east and the high country (round Christchurch, Rangiora, Ashburton and Timaru, Oamaru and Dunedin, Alexandra and Cromwell, Wānaka, Queenstown and Twizel): pasture paddocks, radiata pine shelterbelts and woodlots (a planted tree, drawn only here, by the towns, at its full wild height), gorse and broom along the fences, cabbage trees. Vineyards and orchards are not drawn.",
   [35, {"radiata_pine": 5, "cabbage_tree": 1, "kanuka": 0.3}, 0.03], [60, {"gorse_scrub": 3, "broom": 1}, 0.02],
   [45000, {"pasture": 10}, 0.85], [1, {"log_river": 1}], ["grass", 1.0, "7a9448"])
st("dry_hill_pasture", "some", "The dry hill and basin country of the east (Marlborough's Awatere and the Wairau's dry hills, North Canterbury's hills, Central Otago's Maniototo, Ida Valley, Manuherikia and the Cromwell and Alexandra basins, the Strath Taieri): brown summer pasture, short tussock and wild thyme (not drawn), gorse, broom and briar on the faces, kānuka in the gullies, schist and greywacke showing through, matagouri (not drawn) on the flats.",
   [10, {"kanuka": 3, "cabbage_tree": 0.5, "dead_tree": 0.3}, 0.01], [80, {"gorse_scrub": 2, "broom": 2, "tea_tree": 0.5, "blackberry": 0.3}, 0.02],
   [40000, {"pasture": 7, "snow_tussock": 0.5, "bracken": 0.3}, 0.7], [6, {"talus": 1, "granite_boulder": 0.6}], ["grass", 0.9, "8a9050"])
st("short_tussock_basin", "dry", "The tussock basins of the high country (the Mackenzie Basin round Tekapo / Takapō and Pūkaki, the upper Waitaki and Ōmārama, the Lindis, the Waimakariri's and the Rakaia's basins round Castle Hill and Lake Coleridge, the Molesworth): short tussock and grazed pasture (the pasture; silver tussock shown by the snow tussock), wild Russell lupins blue and pink along the roads and riverbeds, broom and gorse on the terraces, moraine and erratic boulders, the ground dry, stony and wide.",
   [3, {"kanuka": 1, "dead_tree": 0.5}, 0.0], [80, {"broom": 2, "gorse_scrub": 1}, 0.01],
   [30000, {"pasture": 4, "snow_tussock": 1.5, "lupine": 0.6, "red_tussock": 0.2}, 0.4], [15, {"glacial_erratic": 1, "moraine_rubble": 0.6, "talus": 0.4, "limestone_karren": 0.1}], ["grit", 0.6, "a8946a"], [0.2, "a6a29a"])
st("snow_tussock_grassland", "some", "Snow tussock grassland of the high country and the Otago block mountains (about 800-1400 m: the Rock and Pillar, the Old Man and Lammermoor ranges, the Pisa and Dunstan, the Two Thumb and Ben Ohau ranges, the Craigieburn's and the Torlesse's slopes, the Kaikōura's): golden-brown fountains of snow tussock a metre high from horizon to horizon, red tussock in the wet hollows, inaka, snow tōtara and broom, schist tors and greywacke scree poking through.",
   [2, {"mountain_beech": 1, "totara": 0.3}, 0.0], [300, {"inaka": 1.5, "snow_totara": 1, "broom": 0.4, "tea_tree": 0.3}, 0.03],
   [30000, {"snow_tussock": 7, "red_tussock": 1, "pasture": 0.8, "moss_carpet": 0.3}, 0.6], [40, {"talus": 1, "granite_boulder": 1, "glacial_erratic": 0.4}], ["grass", 0.8, TUSSOCK])
st("alpine_snow_tussock", "some", "Alpine tussock and herbfield above the treeline (about 1300-1800 m: the Southern Alps' and Fiordland's tops, Kahurangi's and Nelson Lakes' tops, the Tararua's and Ruahine's crests, the Kaikōura ranges): snow tussock with mountain daisies, buttercups and celmisias (not drawn), snow tōtara and inaka in low mats, greywacke and schist scree, snow banks into summer.",
   E, [500, {"snow_totara": 2, "inaka": 1}, 0.05],
   [30000, {"snow_tussock": 6, "moss_carpet": 1, "red_tussock": 0.3}, 0.5], [120, {"talus": 2, "moraine_rubble": 0.5, "snow_patch": 0.4}], ["grass", 0.7, "a8925a"], [0.3, GREYWACKE])
st("eastern_fellfield", "dry", "Fellfield and scree of the dry eastern ranges (about 1500-2000 m: the Inland and Seaward Kaikōura, the Torlesse and Craigieburn screes, Arthur's Pass' eastern tops, the Two Thumb, Ben Ohau and Dunstan ranges, the Old Man Range's crest): grey greywacke and schist scree slopes, vegetable sheep (Raoulia eximia) lying like resting sheep on the stony ground, cushions and mats, a few snow tussocks, snow banks. Vegetable sheep keep to the east of the Main Divide (from Marlborough to northern Southland); west of it moss takes their place.",
   E, [60, {"snow_totara": 1}, 0.01],
   [6000, {"vegetable_sheep": 2, "moss_carpet": 1.5, "snow_tussock": 1}, 0.05], [300, {"talus": 4, "moraine_rubble": 0.6, "snow_patch": 0.5}], ["grit", 0.9, GREYWACKE], [0.7, "9c9a98"])
st("alpine_fellfield_west", "wet", "Fellfield of the wet western ranges (about 1400-2000 m: Fiordland's tops, the Main Divide's western side above Westland, Kahurangi's and the Paparoa's high tops): bare granite, gneiss and schist with moss cushions and a few tussocks, snow tōtara mats, tarns and snow banks, cloud and rain most days.",
   E, [80, {"snow_totara": 1}, 0.01],
   [6000, {"moss_carpet": 3, "snow_tussock": 1.5}, 0.05], [300, {"talus": 3, "granite_mossy": 1, "moraine_rubble": 0.5, "snow_patch": 1}], ["rock", 0.8, "8a8880"], [0.6, "7e7c78"])
st("alpine_rock_snow", "dry", "The high peaks' rock and lasting snow (above about 2000 m: Aoraki / Mount Cook and the Main Divide round it, Mount Aspiring / Tititea, the Arrowsmiths and the Two Thumbs' tops, Tapuae-o-Uenuku, the Darrans): shattered greywacke and schist, ridges and screes, snow banks that never go, a little moss in the cracks.",
   E, E, [400, {"moss_carpet": 1}, 0.02], [300, {"talus": 3, "snow_patch": 2, "moraine_rubble": 1, "ice_block": 0.2}], ["snow", 0.6, SNOW], [0.6, "8c8a88"])
st("glacier", "dry", "The glaciers and snowfields of the Southern Alps (the Tasman, Hooker and Mueller under Aoraki, the Franz Josef and Fox falling into Westland's forest, the Murchison and Godley, the Bonar on Aspiring, Fiordland's small ice) and Ruapehu's summit snow: snow and blue ice, seracs and crevasses, grey moraine where the ice ends, dirt cones and erratics.",
   E, E, E, [30, {"ice_block": 3, "snow_patch": 3, "moraine_rubble": 1.5, "glacial_erratic": 0.5}], ["snow", 1.0, SNOW], [0.05, "55524e"])
st("greywacke_scree", "dry", "Greywacke scree and crags of the eastern ranges and the Alps below about 1600 m (the Torlesse and Craigieburn's great screes, the Seaward Kaikōura's faces, the Richmond Range's and the Ruahine's crags, Castle Hill's limestone tors, the gorges of the Waimakariri and Rakaia, the moraine walls of the Tasman and the Godley): grey shattered rock in long fans, snow tussock and vegetable sheep where it lies still, broom and inaka on the ledges, a stunted mountain beech or kānuka in a gully.",
   [20, {"mountain_beech": 1, "kanuka": 0.5}, 0.0], [200, {"broom": 1, "inaka": 1, "snow_totara": 0.6, "gorse_scrub": 0.3}, 0.02],
   [5000, {"snow_tussock": 3, "vegetable_sheep": 0.4, "moss_carpet": 0.6, "pasture": 0.3}, 0.05], [350, {"talus": 5, "moraine_rubble": 0.6, "limestone_karren": 0.15, "glacial_erratic": 0.4}], ["grit", 0.9, GREYWACKE], [0.7, "a8a7a8"])
st("schist_tors", "dry", "The schist tors and rock of Central Otago (the Old Man, Raggedy and Rough Ridge tors, the Dunstan's and the Kawarau Gorge's rock, the Earnscleugh and Flat Top Hill, the Poolburn): grey and rust-lichened schist standing up in stacked tors and slabs (the granite boulders' pictures), the ground between of snow tussock and dry grass, broom and gorse in the cracks.",
   [5, {"kanuka": 1}, 0.0], [100, {"broom": 1, "gorse_scrub": 0.5, "snow_totara": 0.3}, 0.01],
   [12000, {"snow_tussock": 2, "pasture": 2, "moss_carpet": 0.6}, 0.15], [300, {"granite_boulder": 3, "talus": 2}], ["rock", 0.8, "8e8a80"], [0.5, "a29e94"])
st("braided_river", "some", "The braided rivers of the east and the high country (the Waimakariri, Rakaia, Rangitata and Waitaki across the Canterbury Plains, the Tasman, Godley and Ahuriri in the Mackenzie, the Clarence and Awatere, the Clutha and Taieri in Otago): kilometres-wide beds of pale grey greywacke shingle, milky turquoise channels shifting every flood, wild Russell lupins, broom and gorse on the bars, toetoe, cabbage trees and kānuka on the banks, driftwood and flood logs. (The willows and poplars are not drawn.)",
   [15, {"cabbage_tree": 1, "kanuka": 1, "dead_tree": 0.4}, 0.01], [300, {"broom": 3, "gorse_scrub": 2, "toetoe": 1, "tea_tree": 0.3}, 0.05],
   [8000, {"lupine": 2, "pasture": 1.5, "snow_tussock": 0.3}, 0.15], [40, {"log_river": 2, "driftwood": 1, "glacial_erratic": 0.3}], ["grit", 1.0, BRAIDED], [0.8, BRAIDED])
st("eastern_coast", "some", "The eastern South Island's coasts (Kaikōura's and the Clarence's shingle shores, Pegasus Bay's, Banks Peninsula's basalt bays, the Canterbury Bight's long gravel beach, the Otago coast from Moeraki to the Otago Peninsula): grey shingle and sand beaches, flax and toetoe on the banks, gorse and broom on the faces, cabbage trees and kānuka in the gullies, pasture to the cliff edge, basalt on the peninsulas.",
   [30, {"cabbage_tree": 2, "kanuka": 2}, 0.02], [300, {"harakeke": 3, "toetoe": 1, "gorse_scrub": 1.5, "broom": 0.6}, 0.05],
   [12000, {"pasture": 3, "marram": 1, "bracken": 0.3}, 0.3], [30, {"basalt_rock": 1, "driftwood": 1, "talus": 0.5}], ["grit", 0.6, "9a958c"], [0.4, "a8a6a2"])
st("upland_tarn_bog", "wet", "The bogs, tarns and wet basins of the high country (the Mackenzie's tarns, the upper Rangitata's and the Ashburton Lakes' wetlands, Otago's Lammermoor and Teviot bogs, the Southern Alps' tarns): red tussock and sphagnum around still water, mānuka, inaka and snow tōtara on the drier hummocks, erratics in the mire.",
   [5, {"tea_tree": 1}, 0.0], [300, {"tea_tree": 1, "inaka": 1, "snow_totara": 0.5}, 0.05],
   [20000, {"red_tussock": 4, "sphagnum_bog": 3, "moss_carpet": 1, "cattail": 0.2}, 0.4], [5, {"glacial_erratic": 1}], ["mud", 0.7, PEAT])

# ---------------- the ecoregions ----------------
R = {}
def region(plain, base=None, **more):
    return dict(dict(base or {}, plain=plain), **more)
def split(name, how, at, first, second):
    R[name] = {"split": {"lat": at, "north": first, "south": second}} if how == "lat" else {"split": {"lon": at, "west": first, "east": second}}

north = {"creek": "lowland_stream", "swamp": "lowland_wetland", "coast": "north_coast_bush", "sand": "gold_sand_dunes", "mangrove": "mangrove",
         "salt": "estuary_flats", "farm": "north_farm", "rock": "north_island_bluffs"}
# the warm broadleaf forest in the gullies and on the low ground, the kauri on the ridges and hills above about 150 m
R["Northland temperate kauri forests"] = region("manuka_kanuka_scrub", north, open=[0.3, "north_hill_pasture"], dense=[0.6, "northern_broadleaf_forest"],
                                                high=[[150, "kauri_forest", 0.6]])
# cut at 174.45 E: Taranaki's ring plain and mountain (a beech gap) west of it, the rest of the North Island east
split("New Zealand North Island temperate forests", "lon", 174.45, "New Zealand North Island temperate forests, Taranaki",
      "New Zealand North Island temperate forests, the central and southern North Island")
ni = dict(north, sand="grey_sand_dunes", ice="glacier")
R["New Zealand North Island temperate forests, Taranaki"] = region("manuka_kanuka_scrub", ni, open=[0.3, "lowland_pasture"], dense=[0.6, "north_island_podocarp_forest"],
    sand="ironsand_dunes", high=[[500, "kamahi_rata_montane", 0.4], [1000, "subalpine_scrub"], [1000, "kamahi_rata_montane", 0.5], [1400, "alpine_snow_tussock"], [1700, "volcanic_alpine"]])
R["New Zealand North Island temperate forests, the central and southern North Island"] = region("manuka_kanuka_scrub", ni, open=[0.3, "north_hill_pasture"],
    dense=[0.6, "north_island_podocarp_forest"],
    high=[[600, "north_island_beech_forest", 0.5], [900, "volcanic_plateau_tussock"], [900, "north_island_beech_forest", 0.5], [1250, "subalpine_scrub"],
          [1250, "beech_treeline", 0.4], [1500, "alpine_snow_tussock"], [1800, "volcanic_alpine"]])
# the South Island's north-west: cut at 172.45 E, the Kahurangi coast, the Buller and the Paparoa west of it (grey sand),
# Golden Bay and Abel Tasman east of it (gold sand)
west = {"creek": "west_coast_river", "swamp": "kahikatea_swamp_forest", "coast": "west_coast_coast", "sand": "west_coast_beach", "mangrove": "estuary_flats",
        "salt": "estuary_flats", "farm": "west_farm", "rock": "west_rock", "ice": "glacier"}
nelson_high = [[600, "subalpine_scrub"], [600, "montane_beech_forest", 0.4], [1050, "subalpine_scrub"], [1050, "beech_treeline", 0.4], [1350, "alpine_snow_tussock"],
               [1700, "alpine_fellfield_west"], [2100, "alpine_rock_snow"]]
split("Nelson Coast temperate forests", "lon", 172.45, "Nelson Coast temperate forests, Kahurangi, the Buller and the Paparoa", "Nelson Coast temperate forests, Golden Bay and Abel Tasman")
R["Nelson Coast temperate forests, Kahurangi, the Buller and the Paparoa"] = region("lowland_beech_podocarp", west, open=[0.3, "west_coast_flats"], high=nelson_high)
R["Nelson Coast temperate forests, Golden Bay and Abel Tasman"] = region("lowland_beech_podocarp", west, open=[0.3, "lowland_pasture"], sand="gold_sand_dunes", high=nelson_high)
R["Richmond temperate forests"] = region("manuka_kanuka_scrub", dict(north, rock="greywacke_scree", sand="grey_sand_dunes", mangrove="estuary_flats", ice="glacier"),
    open=[0.25, "dry_hill_pasture"], dense=[0.55, "black_beech_kanuka_forest"],
    high=[[700, "montane_beech_forest", 0.4], [1150, "subalpine_scrub"], [1150, "beech_treeline", 0.4], [1400, "alpine_snow_tussock"], [1650, "eastern_fellfield"],
          [2100, "alpine_rock_snow"]])
# Westland: cut at 43.85 S, the Paringa: central Westland's beech gap north of it, South Westland's beech-podocarp south
split("Westland temperate forests", "lat", -43.85, "Westland temperate forests, central Westland", "Westland temperate forests, South Westland")
R["Westland temperate forests, central Westland"] = region("westland_podocarp_forest", west, open=[0.3, "west_coast_flats"],
    high=[[400, "kamahi_rata_montane", 0.4], [950, "subalpine_scrub"], [950, "kamahi_rata_montane", 0.5], [1250, "alpine_snow_tussock"], [1650, "alpine_fellfield_west"],
          [2000, "alpine_rock_snow"]])
R["Westland temperate forests, South Westland"] = region("lowland_beech_podocarp", west, open=[0.3, "west_coast_flats"],
    high=[[500, "montane_beech_forest", 0.4], [950, "subalpine_scrub"], [950, "beech_treeline", 0.4], [1200, "alpine_snow_tussock"], [1600, "alpine_fellfield_west"],
          [2000, "alpine_rock_snow"]])
south = {"creek": "west_coast_river", "swamp": "pakihi_bog", "coast": "southern_coast", "sand": "southern_dunes", "mangrove": "estuary_flats", "salt": "estuary_flats",
         "farm": "west_farm", "ice": "glacier"}
R["Fiordland temperate forests"] = region("lowland_beech_podocarp", south, open=[0.3, "lowland_pasture"], rock="fiord_walls",
    high=[[300, "montane_beech_forest", 0.4], [800, "subalpine_scrub"], [800, "beech_treeline", 0.4], [1050, "alpine_snow_tussock"], [1400, "alpine_fellfield_west"],
          [1800, "alpine_rock_snow"]])
R["New Zealand South Island temperate forests"] = region("southern_podocarp_forest", south, open=[0.35, "lowland_pasture"], rock="greywacke_scree",
    high=[[350, "montane_beech_forest", 0.45], [800, "subalpine_scrub"], [800, "beech_treeline", 0.4], [1000, "alpine_snow_tussock"], [1300, "eastern_fellfield"]])
# Rakiura has no beech, no farms and no towns' pine
R["Rakiura Island temperate forests"] = region("rakiura_forest", {k: v for k, v in south.items() if k not in ("farm", "ice")}, open=[0.35, "rakiura_scrub"],
    creek="rakiura_forest", rock="rakiura_scrub", high=[[450, "rakiura_scrub"], [450, "rakiura_forest", 0.6]])
# the tussock grasslands: cut at 44.6 S, the Waitaki's line: Canterbury, North Otago's plains and the Mackenzie north of
# it, Central Otago and the Otago hills south
split("Canterbury-Otago tussock grasslands", "lat", -44.6, "Canterbury-Otago tussock grasslands, Canterbury and the Mackenzie",
      "Canterbury-Otago tussock grasslands, Central Otago and the Otago hills")
east = {"creek": "braided_river", "swamp": "lowland_wetland", "coast": "eastern_coast", "sand": "grey_sand_dunes", "mangrove": "estuary_flats", "salt": "estuary_flats",
        "farm": "south_farm", "rock": "greywacke_scree", "ice": "glacier"}
R["Canterbury-Otago tussock grasslands, Canterbury and the Mackenzie"] = region("manuka_kanuka_scrub", east, open=[0.25, "canterbury_plains_pasture"],
    dense=[0.5, "eastern_podocarp_remnant"],
    high=[[450, "short_tussock_basin"], [450, "dry_mountain_beech_forest", 0.4], [900, "snow_tussock_grassland"], [900, "dry_mountain_beech_forest", 0.4],
          [1500, "eastern_fellfield"], [2000, "alpine_rock_snow"]])
R["Canterbury-Otago tussock grasslands, Central Otago and the Otago hills"] = region("dry_hill_pasture", east, dense=[0.35, "manuka_kanuka_scrub"], rock="schist_tors",
    high=[[750, "snow_tussock_grassland"], [750, "montane_beech_forest", 0.45], [1300, "eastern_fellfield"], [1900, "alpine_rock_snow"]])
R["New Zealand South Island montane grasslands"] = region("short_tussock_basin", dict(east, swamp="upland_tarn_bog", coast="west_coast_coast", sand="west_coast_beach"),
    dense=[0.45, "lowland_beech_podocarp"],
    high=[[500, "montane_beech_forest", 0.45], [900, "snow_tussock_grassland"], [900, "montane_beech_forest", 0.45], [1150, "subalpine_scrub"], [1150, "beech_treeline", 0.4],
          [1400, "alpine_snow_tussock"], [1700, "eastern_fellfield"], [2100, "alpine_rock_snow"]])

halves = {h for r in R.values() if "split" in r for h in list(r["split"].values())[1:]}
assert set(MAPPED) == set(R) - halves, (set(MAPPED) - set(R), set(R) - halves - set(MAPPED))

def named_in(r):
    out = {}
    for ground, value in r.items():
        if ground == "split":
            continue
        if isinstance(value, str):
            out.setdefault(value, set()).add(ground)
        elif ground in ("open", "dense"):
            out.setdefault(value[1], set()).add(ground)
        elif ground == "high":
            for step in value:
                out.setdefault(step[1], set()).add(ground)
    return out
grounds_of = {}
for r in R.values():
    for stand, gs in named_in(r).items():
        grounds_of.setdefault(stand, set()).update(gs)
for name in S:
    assert name in grounds_of, name + " is used nowhere"
# radiata pine is a planted tree (Jim: only wild-grown things away from the towns): it stands only in the farm stands,
# and a farm stand only as a region's farm ground, which the game draws only within reach of a town (Flora._ground_at)
for name, stand in S.items():
    if "radiata_pine" in stand["tree"][1]:
        assert grounds_of[name] == {"farm"}, (name, grounds_of[name])

USED = {kind for s in S.values() for layer in ("tree", "shrub", "ground", "thing") for kind in s[layer][1]}
# where a kind grows: outside its box the stand's next kind takes its place (flora.gd), so each limited kind is followed
# in its stands by one that grows everywhere
LIMITS = {
    "kauri": {"north_of": -38.1},            # kauri's natural southern limit, Kawhia to Katikati
    "avicennia": {"north_of": -38.1},        # the mangrove's, Kawhia and Ōhiwa
    "pohutukawa": {"north_of": -39.0},       # natural to Urenui in Taranaki and to Gisborne
    "puriri": {"north_of": -39.6},           # to southern Taranaki and Hawke's Bay
    "tawa": {"north_of": -42.2},             # the North Island and the northern South Island
    "nikau": {"north_of": -43.3},            # south to Ōkārito on the West Coast (Banks Peninsula's outliers are left out)
    "hard_beech": {"north_of": -42.6},       # the North Island and the South Island's north-west to about Greymouth
    # central Westland's beech gap, from the Taramakau (42.65 S) to the Paringa (43.85 S): red and silver beech, the wet
    # west's beeches, are gone there on both sides of the Main Divide; mountain beech grows east of 171.4 E (Arthur's
    # Pass east, Craigieburn) and south of the gap, and black beech is the dry north and east's
    "red_beech": {"north_of": -42.65, "or_south_of": -43.85},
    "silver_beech": {"north_of": -42.65, "or_south_of": -43.85},
    "mountain_beech": {"east_of": 171.4, "or_south_of": -43.85},
    "black_beech": {"north_of": -43.6, "east_of": 171.6},
    "vegetable_sheep": {"east_of": 170.6, "or_south_of": -44.3},   # east of the Main Divide, Marlborough to northern Southland
}
for kind in LIMITS:
    assert kind in USED, kind
    for name, stand in S.items():   # a limited kind is never last nor followed by another limited kind
        for layer in ("tree", "shrub", "ground", "thing"):
            kinds = list(stand[layer][1])
            if kind in kinds:
                after = kinds[(kinds.index(kind) + 1) % len(kinds)]
                assert after not in LIMITS or len(kinds) == 1, (name, kind, after)

ABOUT_TEXT = open(os.path.join(HERE, 'about.txt')).read().strip()
data = {"format": 1, "about": ABOUT_TEXT}
data["layers"] = JP["layers"]
tell = dict(EU["telling"])
tell["about"] = EU["telling"]["about"].split(" ice: ")[0] + \
    " ice: the surface is ice, or at least this share of the ground is under snow and ice the year round (the Southern Alps' glaciers and snowfields, Ruapehu's summit)." + \
    " creek: " + EU["telling"]["about"].split(" creek: ")[1].split(" high_not: ")[0] + \
    " high_not: kinds of ground that the high steps under high_not_under_m do not change: bare rock keeps its own stand (fiord walls, scree, karst, schist tors, bluffs) short of the high alpine steps, and a bog or a tarn is a bog at any height short of them." + \
    " coast_not_on: the surfaces that keep their own ground by the sea: the sand and the dunes, so that a beach or a dune by the sea is told by the region's sand stand (gold, grey, black ironsand or the West Coast's shingle), not by its coast stand."
assert "ice: the surface" in tell["about"] and "border_km" in tell["about"]
tell["high_not"] = ["rock", "swamp"]
tell["high_not_under_m"] = 1600
tell["coast_not_on"] = ["sand", "dunes"]
data["telling"] = tell
floors = dict(EU["floors"])
floors["about"] = EU["floors"]["about"].split(" The colours are ")[0] + " The colours are Muse's reviewed ground samples where there is one (Te Paki's gold sand, Mason Bay's grey-gold, Taranaki's black ironsand, the Rangipo's pumice and scoria, the West Coast's and Canterbury's river shingle, greywacke and schist scree, the snow tussock country's grey-brown, kauri litter over pale clay); the beech, podocarp, pasture, bog and snow colours were picked to sit beside them."
data["floors"] = floors
data["scarce"] = {"about": AU["scarce"]["about"]}   # none of Australia's scarce kinds is here
data["patchiness"] = AU["patchiness"]
data["limits"] = LIMITS
data["creeks"] = AU["creeks"]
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
open(OUT, "w").write(text)
print("written", len(S), "stands", len(R), "regions", len(LIMITS), "limits")
print("kinds:", " ".join(sorted(USED)))
