"""Writes the Antarctic Peninsula's what-goes-where table (game/data/maps/antarctic_peninsula/country.json): run python3
make.py, then check_country.py on the pack folder. Written by a helper on New Zealand's pattern, 2026-12-11, from Muse's
reviewed Antarctic research of 2026-12-10 (ground, ice and names v2; the surfaces v2; the polar iconic wild places v2;
the critic notes win). Nothing grows taller than a tuft of grass here and nothing is planted: the stands are of snow and
ice, stone, moss and lichen, and on the maritime coasts the two flowering plants. The reasoning is in about.txt and in
each stand's about.

How the map tells the ground (packs/antarctica.py, flora.gd): everything that is not ice-free ground is the surface ice
(snow and ice) in the one ecoregion Rock and Ice; the ice-free ground is the tundra ecoregions' own outlines, rock where
it is steep and gravel (dirt) where it is gentle, black sand in Deception Island's oval. Rock and Ice names no ice
ground, so its snow is its plain and is told by height: the ice shelves (Larsen C stands 30-50 m, the George VI shelf and
the low piedmonts of the coast under 100 m) are flat snow carved into sastrugi, the ice above them the glaciers' and the
ice sheet's. Its gentle bare ground by the sea is the stations' (coast, which the snow, the rock and the sand never are:
coast_not_on)."""
import json
import os
HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, '..', '..', '..', 'game', 'data', 'maps')
OUT = os.path.join(GAME, 'antarctic_peninsula', 'country.json')
NZ = json.load(open(os.path.join(GAME, 'new_zealand', 'country.json')))
AU = json.load(open(os.path.join(GAME, 'australia', 'country.json')))
MAPPED = [name for name in json.load(open(os.path.join(GAME, 'antarctic_peninsula', 'map.json')))["country"]["ecoregions"] if name != "none"]
S = {}
def st(name, creeks, about, ground, thing, floor, stones=None):
    d = {"creeks": creeks, "about": about, "tree": E, "shrub": E, "ground": ground, "thing": thing}
    if stones: d["stones"] = stones
    d["floor"] = floor
    assert name not in S, name
    S[name] = d
E = [0, {}]
# ground colours: Muse's reviewed Antarctic surfaces (v2, as the critics left them) where there is one
FIRN = "e8ebef"          # firn (eyeballed)
SHELF = "e9edf2"         # the ice shelves' top (eyeballed)
ROCK = "5a4c40"          # bare rock: the photo-sampled #382D23 is overcast, lifted for sunlit faces
GRAVEL = "6e675c"        # the Fildes Peninsula's gravel (eyeballed)
COBBLE = "7a7268"        # Half Moon Island's gravel and cobbles (eyeballed)
BLACK_SAND = "2e2a26"    # Whalers Bay, Deception Island (eyeballed)
ASH = "3e3a36"           # Baily Head's black sand (eyeballed)
MORAINE = "6b5d54"       # moraine (eyeballed)

# ---------------- the ice ----------------
st("ice_shelf", "dry", "The ice shelves and the low ice of the coast (Larsen C on the Weddell side, the George VI Ice Shelf between Alexander Island and Palmer Land, the Wilkins' remnant, and the low piedmont ice of the west coast and the islands below about 100 m): a dead-flat plain of wind-packed snow carved by the wind into sastrugi a shin to a knee high, all lying one way, a pressure ridge of tipped slabs where the shelf grinds against an ice rise or the land; nothing grows, no stone lies on it.",
   [60, {"sastrugi": 1}], [1.5, {"pressure_ridge": 1, "ice_block": 0.2}], ["snow", 1.0, SHELF])
st("ice_sheet", "dry", "The glaciers and the ice of the Peninsula's spine (the Graham Land plateau and its outlet glaciers, Palmer Land's ice, the ice caps of Anvers, Brabant, Adelaide and Alexander Islands and of the South Shetlands): snow over ice, scoured into sastrugi on the plateau and the passes, broken into seracs and ice blocks where the glaciers fall to the sea, a boulder carried down on the ice here and there; nothing grows.",
   [25, {"sastrugi": 1}], [2, {"ice_block": 2, "glacial_erratic": 0.3}], ["snow", 1.0, FIRN])
st("coastal_ice", "dry", "The snow and ice inside the ice-free ground's ecoregions: the snowfields and glacier ends between the outcrops and, where the map's tundra outlines reach out over the ice, parts of Larsen C's and the George VI Ice Shelf's edges (the map gives no height steps to ice ground, so one stand serves both): wind-packed snow carved into sastrugi, a few ice blocks fallen from the glacier fronts and a pressure ridge where the ice is pushed against the land; nothing grows.",
   [45, {"sastrugi": 1}], [1.5, {"ice_block": 1, "pressure_ridge": 0.5}], ["snow", 1.0, FIRN])

# ---------------- bare rock ----------------
st("nunatak_rock", "dry", "Bare rock too steep to hold snow (the fjord walls and ridges of the west coast, the nunataks standing out of the ice, the sea cliffs of the islands, the black crags of Deception's caldera rim): dark andesite, granodiorite and basalt, frost-shattered into scree at its foot, lichen-crusted (black and grey crusts on the faces, orange Xanthoria on the tops where the birds sit), a snowbank lasting in the shade.",
   E, [80, {"talus": 3, "lichen_boulder": 2, "granite_boulder": 1, "basalt_rock": 1, "snow_patch": 0.6}], ["rock", 0.9, ROCK], [0.4, "4a4038"])

# ---------------- the ice-free ground ----------------
st("maritime_coast", "wet", "The ice-free coasts of the maritime Antarctic below about 150 m (the South Shetlands' raised beaches and the Fildes Peninsula, Half Moon Island, Cuverville and the Danco Coast's islands, the Argentine Islands, the Palmer Archipelago's shores, Marguerite Bay's islands north of 68.4 S): dark gravel and cobbles, wet with meltwater in summer, the moss banks of Chorisodontium and Polytrichum built up on their own peat on the sheltered slopes, wet moss carpets in the hollows, tufts of Antarctic hair grass and bright cushions of pearlwort among the stones (the only two flowering plants on the continent; hair grass grows south only to 68 deg 21' S), lichen-crusted boulders, a snowbank lasting into summer.",
   [3000, {"hair_grass": 3, "moss_carpet": 2, "pearlwort": 1.5}], [25, {"moss_bank": 3, "lichen_boulder": 2, "basalt_rock": 0.8, "granite_boulder": 0.5, "snow_patch": 0.4}], ["grit", 0.9, GRAVEL], [0.4, COBBLE])
st("southern_coast", "some", "The ice-free coasts of the southern Peninsula, south of about 68.4 S (Fossil Bluff, the George VI Sound's shores, the south of Marguerite Bay, Alexander Island's nunatak coasts): colder and drier, past the southern limit of the hair grass and the pearlwort; gravel and frost-shattered stone, thin moss carpets in the wettest hollows, lichen on the stones.",
   [800, {"moss_carpet": 1}], [25, {"lichen_boulder": 2, "moraine_rubble": 1, "basalt_rock": 0.8, "snow_patch": 0.5}], ["grit", 0.9, GRAVEL], [0.45, COBBLE])
st("northeast_coast", "dry", "The ice-free ground of the north-east, the Weddell side (Hope Bay and the Trinity Peninsula's tip, James Ross Island's volcanic mesas and the Ulu Peninsula, Seymour Island's fossil-bearing slopes, Vega Island): colder and drier than the west, a polar desert of brown and grey gravel and basalt rubble, small moss cushions only in the meltwater runnels, a rare tuft of hair grass, lichen on the stones.",
   [400, {"moss_carpet": 3, "hair_grass": 0.5}], [30, {"basalt_rock": 2, "lichen_boulder": 1.5, "moraine_rubble": 1, "basalt_heap": 0.5, "snow_patch": 0.4}], ["grit", 0.9, "6a6056"], [0.5, "5a524a"])
st("fellfield", "some", "Ice-free ground above about 150 m (the slopes, cols and ridge-tops above the coastal shelves, the moraines below the glaciers' snouts): frost-sorted gravel and stone, moraine ridges and erratics the ice left, lichen-crusted rock, a little moss in the wettest hollows; no flowering plants.",
   [200, {"moss_carpet": 1}], [40, {"moraine_rubble": 2, "lichen_boulder": 1.5, "glacial_erratic": 1, "talus": 1, "snow_patch": 0.6}], ["grit", 0.8, MORAINE], [0.5, "5c5048"])
st("volcanic_ash", "dry", "Deception Island's black ground (Whalers Bay, Pendulum Cove, Telefon Bay, Baily Head's beaches, the ash slopes inside the caldera): black volcanic sand and ash over buried ice, scoria cones and lava, steam at the waterline where the ground is warm, a few mosses round the fumaroles.",
   [150, {"moss_carpet": 1}], [40, {"lava_aa": 2, "basalt_heap": 1.5, "basalt_rock": 1.5}], ["sand", 1.0, BLACK_SAND], [0.3, ASH])
st("station_ground", "dry", "The ground round a station where the gravel lies bare (Rothera's runway and pads, Esperanza's and Marambio's huts, Palmer's and Vernadsky's islands): levelled grit and cobbles, a snowbank pushed up by the ploughs, rubble at the edges; nothing planted.",
   [100, {"moss_carpet": 1}], [6, {"snow_patch": 1, "moraine_rubble": 1, "basalt_rock": 0.5}], ["grit", 1.0, COBBLE], [0.3, GRAVEL])

R = {}
def region(plain, base=None, **more):
    return dict(dict(base or {}, plain=plain), **more)
def split(name, how, at, first, second):
    R[name] = {"split": {"lat": at, "north": first, "south": second}} if how == "lat" else {"split": {"lon": at, "west": first, "east": second}}

free = {"ice": "coastal_ice", "rock": "nunatak_rock", "sand": "volcanic_ash"}
up = [[150, "fellfield"], [500, "nunatak_rock"]]
# the ice sheet and its shelves: the snow is the plain, told by height; the gentle bare ground by the sea is a station's
R["Rock and Ice"] = region("ice_shelf", {"rock": "nunatak_rock", "sand": "volcanic_ash", "coast": "station_ground"}, high=[[100, "ice_sheet"]])
R["Northwest Antarctic Peninsula tundra"] = region("maritime_coast", free, high=up)
R["Scotia Sea Islands tundra"] = region("maritime_coast", free, high=up)   # the South Shetlands and Elephant Island, ice caps and all
R["Northeast Antarctic Peninsula tundra"] = region("northeast_coast", free, high=up)
# cut at 68.4 S, the hair grass's and the pearlwort's southern limit (Refuge Islands 68 deg 21', Terra Firma Islands 68 deg 42')
split("Central South Antarctic Peninsula tundra", "lat", -68.4, "Central South Antarctic Peninsula tundra, north of 68.4 S", "Central South Antarctic Peninsula tundra, south of 68.4 S")
R["Central South Antarctic Peninsula tundra, north of 68.4 S"] = region("maritime_coast", free, high=up)
R["Central South Antarctic Peninsula tundra, south of 68.4 S"] = region("southern_coast", free, high=up)

halves = {h for r in R.values() if "split" in r for h in list(r["split"].values())[1:]}
assert set(MAPPED) == set(R) - halves, (set(MAPPED) - set(R), set(R) - halves - set(MAPPED))

USED = {kind for s in S.values() for layer in ("tree", "shrub", "ground", "thing") for kind in s[layer][1]}
# where a kind grows: outside its box the stand's next kind takes its place (flora.gd), so each limited kind is followed
# in its stands by one that grows everywhere
LIMITS = {
    "hair_grass": {"north_of": -68.35},   # Deschampsia antarctica's southern limit, the Refuge Islands (68 deg 21' S)
    "moss_bank": {"north_of": -68.7},     # the deep peat-forming moss banks: the maritime Antarctic (to Marguerite Bay's islands)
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
# there are no trees and no shrubs; the ground layer follows the bare ground and the snow alike (the map measures nothing
# else here: packs/antarctica.py), a little thinner on a station's built pad
data["layers"] = {"tree": {"follows": {"tree": 1.0}, "least": 0.03}, "shrub": {"follows": {"shrub": 1.0}, "least": 0.05},
                  "ground": {"follows": {"bare": 1.0, "snow": 1.0, "built": 0.3}, "least": 0.1}, "thing": {"follows": {}, "least": 1.0}}
tell = {k: v for k, v in NZ["telling"].items() if k not in ("about", "high_not", "high_not_under_m", "coast_not_on")}
tell["about"] = NZ["telling"]["about"].split(" ice: ")[0] + \
    " ice: the surface is ice, or at least this share of the ground is under snow and ice the year round: here all the ice sheet, its glaciers and its shelves. A region that names no ice ground (Rock and Ice) has its snow as its plain, told by height (the shelves low, the glaciers and the ice sheet above)." + \
    " creek: " + NZ["telling"]["about"].split(" creek: ")[1].split(" high_not: ")[0] + \
    " high_not: kinds of ground that the high steps under high_not_under_m do not change: bare rock and the black sand keep their own stands at every height." + \
    " coast_not_on: the surfaces that keep their own ground by the sea: the snow and ice, the rock and the sand, so that only gentle gravel by the sea (a station's, in a region that names a coast) is told as coast."
assert "ice: the surface" in tell["about"] and "border_km" in tell["about"]
tell["high_not"] = ["rock", "sand"]
tell["high_not_under_m"] = 9000
tell["coast_not_on"] = ["ice", "rock", "sand", "dunes"]
data["telling"] = tell
floors = dict(NZ["floors"])
floors["about"] = NZ["floors"]["about"].split(" The colours are ")[0] + " The colours are Muse's reviewed Antarctic surfaces where there is one (firn, the ice shelves' top, sunlit bare rock lifted from the overcast sample, the Fildes Peninsula's gravel and Half Moon Island's cobbles, Deception Island's black sand, moraine); the north-east's brown gravel was picked to sit beside them."
data["floors"] = floors
data["scarce"] = {"about": AU["scarce"]["about"]}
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
lines.append('\t"creeks": { "about": ' + j(data["creeks"]["about"]) + ' },')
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
