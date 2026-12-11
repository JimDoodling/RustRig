"""Writes the Ross Sea's what-goes-where table (game/data/maps/ross_sea/country.json): run python3 make.py, then
check_country.py on the pack folder. Written by a helper on New Zealand's and the Antarctic Peninsula's pattern,
2026-12-11, from Muse's reviewed Antarctic research of 2026-12-10 (ground, ice and names v2; the surfaces v2; the polar
iconic wild places v2; the critic notes win). Nothing grows here a driver would see: no flowering plant, no moss bank;
the stands are of snow and ice, stone and lichen, and the Dry Valleys' wind-cut stones. The reasoning is in about.txt and
in each stand's about.

How the map tells the ground (packs/antarctica.py, flora.gd): as on the Peninsula, the snow and ice is the one ecoregion
Rock and Ice, which names no ice ground, so its snow is its plain and is told by height: the Ross and McMurdo Ice
Shelves (45-60 m on the map) under 100 m, the glaciers and the ice sheet above, the polar plateau from 2000 m. Its gentle
bare ground by the sea is a station's (McMurdo, Scott Base, Zucchelli, Jang Bogo, Qinling). The ice-free ground is the
tundra ecoregions' outlines: the Dry Valleys' gravel is South Victoria Land's plain, Ross Island's scoria the sand."""
import json
import os
HERE = os.path.dirname(os.path.abspath(__file__))
GAME = os.path.join(HERE, '..', '..', '..', 'game', 'data', 'maps')
OUT = os.path.join(GAME, 'ross_sea', 'country.json')
NZ = json.load(open(os.path.join(GAME, 'new_zealand', 'country.json')))
AU = json.load(open(os.path.join(GAME, 'australia', 'country.json')))
MAPPED = [name for name in json.load(open(os.path.join(GAME, 'ross_sea', 'map.json')))["country"]["ecoregions"] if name != "none"]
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
SOFT = "cdced1"          # soft snow, photo-sampled (Union Glacier)
ROCK = "564a40"          # bare rock: dark dolerite and basalt (#3A352F, #382D23 overcast), lifted for sunlit faces
DRY_VALLEY = "4d4f5c"    # the Dry Valleys' gravel at ground level, photo-sampled
DV_STONES = "45494e"     # Taylor Valley's foreground gravel, photo-sampled
MORAINE = "6b5d54"       # moraine (eyeballed)
SCORIA = "3d3d3b"        # volcanic debris (Muse's dark-basalt moraine sample, not adopted generally)
GRAVEL = "6e675c"        # coast gravel (eyeballed, the Peninsula's figure)

# ---------------- the ice ----------------
st("ice_shelf", "dry", "The Ross Ice Shelf and the McMurdo Ice Shelf (the Barrier's western half from Ross Island and Minna Bluff south past the Byrd and the Nimrod Glaciers' mouths to the Beardmore's, the McMurdo Ice Shelf's dirty ice round Black and White Islands, the Drygalski Ice Tongue and the glacier tongues of the Victoria Land coast) and the low ice of the coast under about 100 m: a dead-flat plain of firn carved into sastrugi a shin to a knee high, all one way; pressure ridges of tipped slabs where the shelf grinds against Ross Island and the land (the ridges off Scott Base); nothing grows and no stone lies on it.",
   [70, {"sastrugi": 1}], [1.5, {"pressure_ridge": 1, "ice_block": 0.2}], ["snow", 1.0, SHELF])
st("ice_sheet", "dry", "The glaciers and the ice of the mountains (the Byrd, Nimrod, Beardmore, Skelton, Ferrar, Taylor, Mackay and David Glaciers, the ice of the Victoria Land coast's ranges, Erebus's and Terror's snowfields): snow over ice, sastrugi on the passes and the névés, seracs and ice blocks where the glaciers break over steps, an erratic carried down on the ice; nothing grows.",
   [30, {"sastrugi": 1}], [2, {"ice_block": 2, "glacial_erratic": 0.3}], ["snow", 1.0, FIRN])
st("polar_plateau", "dry", "The polar plateau above about 2000 m (the ice sheet west of the Transantarctic Mountains, the heads of the great glaciers, Taylor Dome): an endless plain of hard wind-packed snow, sastrugi everywhere, aligned to the katabatic wind, the softer snow lying in the troughs; nothing else at all.",
   [90, {"sastrugi": 1}], E, ["snow", 1.0, SOFT])
st("coastal_ice", "dry", "The snow and ice inside the ice-free ground's ecoregions: the snowfields and glacier ends between the outcrops and, where the map's tundra outlines reach out over the ice, parts of the Ross Ice Shelf's and the McMurdo Ice Shelf's edges (the map gives no height steps to ice ground, so one stand serves both): wind-packed snow carved into sastrugi, a few ice blocks fallen from the glacier fronts and a pressure ridge where the ice is pushed against the land; nothing grows.",
   [45, {"sastrugi": 1}], [1.5, {"ice_block": 1, "pressure_ridge": 0.5}], ["snow", 1.0, FIRN])

# ---------------- bare rock ----------------
st("nunatak_rock", "dry", "Bare rock too steep to hold snow (the walls of the Dry Valleys and the Transantarctic Mountains, the dolerite sills and granite of the Royal Society Range, the Admiralty Mountains' and the Victoria Land coast's crags, the nunataks standing out of the ice): dark Ferrar dolerite over pale granite and sandstone, frost-shattered into scree at its foot, lichen only in the sheltered cracks of the coast, a snowbank lasting in the shade.",
   E, [80, {"talus": 3, "basalt_rock": 1.5, "granite_boulder": 1, "lichen_boulder": 0.5, "snow_patch": 0.5}], ["rock", 0.9, ROCK], [0.4, "4a4038"])

# ---------------- the ice-free ground ----------------
st("dry_valley_floor", "dry", "The McMurdo Dry Valleys' floors and the ice-free ground of South Victoria Land below about 1200 m (the Taylor, Wright and Victoria Valleys, Beacon Valley's lower end, the Miers and Garwood Valleys, Marble Point, the ice-free coast of the Scott Coast): a polar desert of grey gravel and desert pavement, wind-polished and wind-cut stones lying on it, ice-wedge polygons, moraine ridges and erratics the ice left, blue ice at the frozen lakes' and the glaciers' edges; no plant a driver would ever see (the only life is microbial mats and lichens inside the rock).",
   [80, {"desert_pavement": 1}], [30, {"ventifact": 3, "moraine_rubble": 1.5, "glacial_erratic": 1, "granite_boulder": 0.6, "ice_block": 0.15}], ["grit", 1.0, DRY_VALLEY], [0.5, DV_STONES])
st("dry_valley_upland", "dry", "The Dry Valleys' upper slopes and benches above about 1200 m (the Olympus and Asgard Ranges' shoulders, the Labyrinth, the high benches of Beacon Valley): frost-shattered dolerite and sandstone over the gravel, wind-carved boulders and cavernous granite, scree under the cliffs, lingering snow.",
   [40, {"desert_pavement": 1}], [50, {"talus": 2, "ventifact": 2, "basalt_rock": 1, "snow_patch": 0.4}], ["grit", 0.9, "55565e"], [0.6, ROCK])
st("victoria_coast", "dry", "The ice-free ground of North Victoria Land's coast and its capes (Cape Adare's Ridley Beach and Cape Hallett's Seabee Hook, the Terra Nova Bay coast round Mario Zucchelli, Jang Bogo and Inexpressible Island, Edmonson Point, the Northern Foothills): grey gravel beaches and moraine, granite and basalt boulders, lichen (orange Xanthoria round the old penguin colonies), a snowbank in the lee.",
   [60, {"desert_pavement": 1}], [40, {"lichen_boulder": 2, "moraine_rubble": 1.5, "granite_boulder": 1.5, "glacial_erratic": 1, "basalt_rock": 0.8, "snow_patch": 0.5}], ["grit", 0.9, GRAVEL], [0.45, MORAINE])
st("mountain_moraine", "dry", "The ice-free ground of the Transantarctic Mountains (the benches and moraines along the Beardmore, Shackleton and Byrd Glaciers, the nunatak plateaus, the Dominion and Queen Alexandra Ranges' lower slopes): moraine and frost-shattered dolerite and sandstone, erratics, wind-cut stones on the high benches, no life to see.",
   E, [45, {"moraine_rubble": 2, "talus": 1.5, "glacial_erratic": 1, "ventifact": 1, "basalt_rock": 1}], ["grit", 0.8, MORAINE], [0.55, "5c5048"])
st("ross_island_scoria", "dry", "Ross Island's volcanic ground (Hut Point Peninsula's cones and Observation Hill, Cape Royds, Cape Evans, Cape Bird and Cape Crozier): black and red-brown scoria and ash, basalt flows and cinder cones, lichen on the old boulders round the penguin colonies at the capes.",
   E, [40, {"lava_aa": 2, "basalt_heap": 1.5, "basalt_rock": 1.5, "lichen_boulder": 0.4}], ["sand", 1.0, SCORIA], [0.4, "2e2c2a"])
st("station_ground", "dry", "The ground round a station where the gravel lies bare (McMurdo's roads and pads on Hut Point's scoria, Scott Base, Mario Zucchelli, Jang Bogo, Qinling): levelled grit, a snowbank pushed up by the ploughs, rubble at the edges; nothing planted.",
   E, [6, {"snow_patch": 1, "moraine_rubble": 1, "basalt_rock": 0.5}], ["grit", 1.0, "5e5c5a"], [0.3, SCORIA])

R = {}
def region(plain, base=None, **more):
    return dict(dict(base or {}, plain=plain), **more)

free = {"ice": "coastal_ice", "rock": "nunatak_rock", "sand": "ross_island_scoria"}
# the ice sheet and its shelves: the snow is the plain, told by height; the gentle bare ground by the sea is a station's
R["Rock and Ice"] = region("ice_shelf", {"rock": "nunatak_rock", "sand": "ross_island_scoria", "coast": "station_ground"}, high=[[100, "ice_sheet"], [2000, "polar_plateau"]])
R["South Victoria Land tundra"] = region("dry_valley_floor", free, high=[[1200, "dry_valley_upland"]])
R["North Victoria Land tundra"] = region("victoria_coast", free, high=[[300, "mountain_moraine"]])
R["Transantarctic Mountains tundra"] = region("mountain_moraine", free)

halves = {h for r in R.values() if "split" in r for h in list(r["split"].values())[1:]}
assert set(MAPPED) == set(R) - halves, (set(MAPPED) - set(R), set(R) - halves - set(MAPPED))

USED = {kind for s in S.values() for layer in ("tree", "shrub", "ground", "thing") for kind in s[layer][1]}
# where a kind grows: outside its box the stand's next kind takes its place (flora.gd), so each limited kind is followed
# in its stands by one that grows everywhere
LIMITS = {}   # nothing here keeps to one part of the box: the regions and the heights do it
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
    " ice: the surface is ice, or at least this share of the ground is under snow and ice the year round: here all the ice sheet, its glaciers and its shelves. A region that names no ice ground (Rock and Ice) has its snow as its plain, told by height (the shelves low, the glaciers and the ice sheet above, the polar plateau highest)." + \
    " creek: " + NZ["telling"]["about"].split(" creek: ")[1].split(" high_not: ")[0] + \
    " high_not: kinds of ground that the high steps under high_not_under_m do not change: bare rock and Ross Island's scoria keep their own stands at every height." + \
    " coast_not_on: the surfaces that keep their own ground by the sea: the snow and ice, the rock and the sand, so that only gentle gravel by the sea (a station's, in a region that names a coast) is told as coast."
assert "ice: the surface" in tell["about"] and "border_km" in tell["about"]
tell["high_not"] = ["rock", "sand"]
tell["high_not_under_m"] = 9000
tell["coast_not_on"] = ["ice", "rock", "sand", "dunes"]
data["telling"] = tell
floors = dict(NZ["floors"])
floors["about"] = NZ["floors"]["about"].split(" The colours are ")[0] + " The colours are Muse's reviewed Antarctic surfaces where there is one (firn, the ice shelves' top, the plateau's soft snow, sunlit bare rock lifted from the overcast sample, the Dry Valleys' grey gravel at ground level, moraine, dark volcanic debris for Ross Island's scoria)."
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
lines.append(f'\t"limits": {j(LIMITS)},')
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
