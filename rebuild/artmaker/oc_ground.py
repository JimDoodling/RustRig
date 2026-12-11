"""Oceania's own grasses, ground plants and garden crops (oc_ground): New Zealand's snow tussock and red tussock,
the vegetable sheep (Raoulia) of the eastern screes, and toetoe; the kunai (Imperata) of the New Guinea
highlands, the mission grass and native reed (pitpit, Miscanthus) of Fiji's talasiga; and the garden crops of
the islands, taro and sweet potato (kūmara).

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings); a kind's `looks` are one set of changes to its settings for each picture, taken in turn
by the picture's number (as in na_ground.py).

Painters reused: na_ground's "grass" (bunches and swards of blades with flowering culms) for the tussocks, kunai
and mission grass; jp_ground's "jp_susuki" (a fountain of arching leaves and plumed flowering stems) for pitpit
and toetoe; as_ground's "as_ground_cushion" (a tight cushion among loose stones) for the vegetable sheep;
na_ground's "mat" for the sweet potato's vine carpet over its garden mounds. One painter is this module's own:
  "oc_taro" taro: a clump of long upright leaf stalks from the wet ground, each carrying a huge heart-shaped
     (peltate) leaf blade, its point hanging down and out, pale veins fanning from where the stalk meets it;
     plants together in a swamp plot or on a mound.

Sizes are real, in metres, from Muse's reviewed table (muse-bridge/reviewed/2026-12-10-oceania-plants-side-on-v2):
Chionochloa rigida 1 m, flowering stems about 1.5 m; C. rubra 1.2 m tall and 0.5 m across; Raoulia eximia
cushions drawn 0.5 m tall, up to 1 m across; kunai (Imperata cylindrica) drawn 2 m typical, flowering culms
0.6-1.6 m (the v2 correction: the whole plant 0.2-3 m, the leaves only 12-80 cm); mission grass (Cenchrus
polystachios) to 3 m; Miscanthus floridulus 2.5 m (2-3 m); taro 1 m; sweet potato 0.3 m (flagged a guess). Not
in the table, so my own judgement: toetoe (Austroderia) leaves 1.5-2 m and plumes to 3 m. Colours are judged
from photographs.

Taro and sweet potato are garden crops (drawn only near towns: the game's Flora.CROPS); kunai, mission grass and
pitpit are wild."""
import numpy as np

import as_ground as ag
import jp_ground as jg
import na_ground as ng
from paint import Plant
from wood import SKY

_tones, _look = ng._tones, ng._look


# ---- the oc_taro painter ----

def taro(rng: np.random.Generator, spec: dict) -> Plant:
    """Taro (see the top of this file). `plants` [fewest, most] plants along `across` metres, each `leaves`
    [fewest, most] leaves on stalks `height` metres tall, blades `blade` metres long, in `colours`, the stalks
    in `stalk` colours."""
    s = _look(spec)
    plant = Plant()
    fewest, most = s["plants"]
    count = int(rng.integers(fewest, most + 1))
    across, deep = s.get("across", 0.6), s.get("deep", 0.3)
    for p in range(count):
        px = ((p + rng.uniform(0.2, 0.8)) / count * 2.0 - 1.0) * across if count > 1 else 0.0
        pz = rng.uniform(-deep, deep)
        size = rng.uniform(0.7, 1.0) * (1.0 - 0.3 * abs(px) / max(across, 1e-3))
        for k in range(int(rng.integers(s["leaves"][0], s["leaves"][1] + 1))):
            lean = rng.normal(0.0, 0.45)
            depth = rng.uniform(-1.0, 1.0)
            tall = s["height"] * size * rng.uniform(0.65, 1.0)
            lit = float(np.clip(0.55 - 0.25 * lean + 0.25 * depth + rng.normal(0.0, 0.08), 0.0, 1.0))
            z = pz + depth * 0.2 + 1e-3 * k + 1e-2 * p
            dark, light = (np.array(c, np.float64) for c in s["stalk"])
            spine, angle = ng._ribbon(plant, z, (px, -0.3 * pz), lean, tall, np.sign(lean) * rng.uniform(0.1, 0.4), 0.03, dark, light, pieces=4, outline="stem")
            _blade(plant, rng, z + 1e-4, spine[-1], float(angle[-1]), s["blade"] * size * rng.uniform(0.8, 1.1), s["colours"], lit, depth)
    return plant


def _blade(plant, rng, z, at, heading, long, colours, lit, depth) -> None:
    """A taro leaf joined to its stalk near its middle: one lobe pointing down and out, the two basal lobes up
    behind the stalk; seen from the side and a little above, so it is a broad heart, a vein fanning from the
    join."""
    side = np.sign(np.sin(heading)) if np.sin(heading) != 0 else rng.choice([-1.0, 1.0])
    tilt = side * rng.uniform(0.6, 1.4)                # the point swings down and outward
    seen = rng.uniform(0.45, 1.0)                     # how much of its face shows
    t = np.linspace(0.0, 2.0 * np.pi, 25)
    # a heart: wide round shoulders at the stalk end, drawn out to a point
    x = np.sin(t) * (0.5 + 0.12 * np.cos(t)) * seen
    y = -(0.62 * np.cos(t) - 0.2 * np.cos(2 * t)) - 0.1
    y = np.where(np.abs(np.sin(t / 2.0)) < 0.12, y + 0.08, y)   # the notch between the basal lobes
    shape = np.stack([x, y], axis=1) * long
    c, s_ = np.cos(tilt), np.sin(tilt)
    shape = shape @ np.array([[c, -s_], [s_, c]]).T * np.array([1.0, 1.0])
    shape = shape + np.asarray(at) - np.array([0.0, -0.15 * long])
    tone = _tones(colours, lit)
    face = tone * (1.0 - max(-depth, 0.0) * 0.2) + SKY * 0.1 * max(-depth, 0.0)
    plant.polygon(z, shape, face)
    half = shape[: len(shape) // 2 + 1]
    plant.polygon(z + 1e-5, np.concatenate([half, [np.asarray(at)]]), face * 0.86)   # its shaded half
    join = np.asarray(at) + np.array([0.0, 0.15 * long]) * 0.0
    tip = shape[12]
    vein = np.array(colours[2], np.float64) * 0.95
    for f in (0.0, -0.35, 0.35, -0.7, 0.7):
        end = join + (tip - join) * (1.0 - abs(f) * 0.3) + np.array([-(tip - join)[1], (tip - join)[0]]) * f * 0.45
        plant.line(z + 2e-5, [join, end], max(0.008, long * 0.018), vein * (1.0 - abs(f) * 0.1))


PAINTERS = {"oc_taro": {"grow": taro, "sway": 0.03, "lies": False}}

# ---- colours ----
SNOW_TUSSOCK = [(108, 82, 44), (174, 140, 80), (224, 196, 132)]
SNOW_TUSSOCK_GREEN = [(70, 76, 44), (132, 132, 76), (192, 186, 124)]
RED_TUSSOCK = [(92, 46, 30), (150, 86, 52), (204, 140, 92)]
RED_TUSSOCK_GOLD = [(110, 70, 38), (170, 118, 66), (218, 172, 112)]
RAOULIA = {"colours": [(116, 116, 108), (176, 176, 166), (226, 226, 216)], "size": 0.014, "count": 3200, "vary": 0.04}
RAOULIA_DIRTY = {"colours": [(100, 96, 84), (156, 150, 134), (206, 200, 184)], "size": 0.014, "count": 3200, "vary": 0.05}
KUNAI = [(50, 84, 30), (110, 150, 56), (190, 212, 108)]
KUNAI_DRY = [(130, 112, 66), (190, 168, 112), (230, 214, 164)]
MISSION = [(40, 74, 30), (96, 134, 60), (172, 196, 112)]
MISSION_DRY = [(120, 100, 62), (180, 158, 108), (222, 206, 160)]
TOETOE = [(56, 72, 40), (110, 128, 74), (180, 190, 130)]
PITPIT = [(30, 62, 30), (78, 118, 56), (152, 182, 104)]
TARO = [(20, 54, 26), (56, 112, 50), (130, 176, 96)]
TARO_STALK = [(70, 90, 50), (140, 160, 100)]
TARO_PURPLE = [(60, 40, 50), (110, 80, 90)]
KUMARA = {"colours": [(24, 56, 24), (60, 110, 46), (136, 176, 90)], "size": 0.05, "count": 260, "dots": [0.01, (190, 140, 190), 0.02]}
KUMARA_PURPLE = {**KUMARA, "colours": [(50, 40, 40), (96, 84, 70), (150, 140, 110)], "share": 0.4}
GARDEN_SOIL = {"colours": [(70, 48, 32), (110, 80, 56), (150, 116, 84)], "size": 0.03, "count": 120, "tall": 0.6, "share": 0.25}

MISSION_CULMS = {"count": 30, "height": 3.0, "least": 0.6, "splay": 0.35, "lean": 0.08, "bend": 0.14, "nod": 0.25, "wide": 0.012, "colours": [(90, 100, 60), (170, 170, 110)],
                 "leaves": [7, 0.6, 0.02, 0.55, 1.2, 0.9], "head": {"kind": "club", "colour": (196, 160, 110), "long": 0.22, "wide": 0.03, "share": 0.9}}
SNOW_CULMS = {"count": 24, "height": 1.5, "least": 0.7, "splay": 0.4, "lean": 0.1, "bend": 0.2, "nod": 0.4, "wide": 0.005, "colours": [(130, 110, 70), (200, 180, 130)],
              "head": {"kind": "panicle", "colour": (196, 172, 124), "long": 0.3, "wide": 0.012, "branches": 10, "open": 0.3, "spikelets": 2, "share": 0.95}}
TOETOE_STEM = {"count": (10, 16), "height": 3.0, "splay": 0.3, "lean": 0.08, "nod": 0.45, "wide": 0.012, "colours": [(120, 112, 70), (190, 176, 130)], "leaves": 3}
TOETOE_PLUME = {"long": 0.6, "axis": 0.7, "racemes": (16, 24), "colour": (210, 198, 160), "sheen": (246, 240, 214), "open": 0.25, "droop": 1.1, "hairs": 18, "fluff": 0.5, "hair": 0.03, "hair_wide": 0.006, "body": 0.014}
PITPIT_STEM = {"count": (16, 24), "height": 2.5, "splay": 0.35, "lean": 0.08, "nod": 0.25, "wide": 0.011, "colours": [(110, 114, 70), (176, 166, 116)], "leaves": 4}

KINDS = {
    # snow tussock (Chionochloa rigida): great golden-brown fountains of fine leaves covering the dry eastern high
    # country, the pale flowering stems standing out of them in a good summer
    "snow_tussock": ("grass", "S", 6, {
        "height": 1.0, "blades": 1100, "foot": 0.24, "splay": 0.95, "droop": 1.2, "power": 1.5, "wide": 0.006, "colours": SNOW_TUSSOCK, "dry": (226, 208, 160), "dry_share": 0.35,
        "flat": 0.25, "ruffle": 0.22, "least": 0.45, "culms": {**SNOW_CULMS, "count": 0},
        "looks": [
            {},
            {"culms": SNOW_CULMS},                                                              # a flowering year
            {"colours": SNOW_TUSSOCK_GREEN, "dry_share": 0.25, "height": 0.9},                  # greener at the bases in spring
            {"height": 1.15, "foot": 0.3, "blades": 1300, "tilt": 0.3},                         # combed over by the nor'wester
            {"height": 0.7, "foot": 0.18, "blades": 800},
            {"tufts": (2, 3), "across": 0.6, "deep": 0.2, "ends": 0.25, "blades": 900, "culms": {**SNOW_CULMS, "count": 10}},
        ]}),
    # red tussock (Chionochloa rubra): taller, slimmer fountains of fine copper-red leaves, the Volcanic Plateau's
    # and the wet tussock country's
    "red_tussock": ("grass", "S", 6, {
        "height": 1.2, "blades": 1000, "foot": 0.18, "splay": 0.8, "droop": 1.1, "power": 1.5, "wide": 0.006, "colours": RED_TUSSOCK, "dry": (200, 150, 100), "dry_share": 0.25,
        "flat": 0.2, "ruffle": 0.2, "least": 0.45,
        "looks": [
            {},
            {"colours": RED_TUSSOCK_GOLD, "height": 1.1},
            {"tilt": 0.35, "height": 1.3},
            {"height": 0.9, "foot": 0.15, "blades": 800},
            {"tufts": (2, 3), "across": 0.5, "deep": 0.2, "ends": 0.25, "blades": 800},
            {"culms": {**SNOW_CULMS, "count": 14, "height": 1.5, "colours": [(120, 80, 50), (190, 140, 100)], "head": {**SNOW_CULMS["head"], "colour": (170, 120, 90)}}},
        ]}),
    # vegetable sheep (Raoulia eximia): hard grey woolly cushions on the dry eastern screes, from the road they
    # read as resting sheep
    "vegetable_sheep": ("as_ground_cushion", "S", 6, {
        "wide": 1.0, "height": 0.5, "deep": 0.5, "lumps": (2, 3), "dense": 2.0, "mixed": 0.05, "runners": 0, "covers": [RAOULIA], "stones": (4, 8),
        "looks": [
            {},
            {"wide": 1.2, "height": 0.55, "lumps": (2, 4), "covers": [RAOULIA, RAOULIA_DIRTY]},
            {"wide": 0.6, "height": 0.3, "lumps": (1, 2)},
            {"wide": 0.9, "height": 0.45, "covers": [RAOULIA_DIRTY]},
            {"wide": 1.4, "height": 0.6, "lumps": (3, 4), "stones": (6, 10)},
            {"wide": 0.8, "height": 0.4, "lumps": (1, 2), "stones": (8, 12)},
        ]}),
    # toetoe (Austroderia): a big fountain of long arching leaves and tall stems carrying creamy plumes that droop
    # to one side, on stream banks, swamp edges and road cuttings
    "toetoe": ("jp_susuki", "M", 5, {
        "leaves": {**jg.SUSUKI_LEAVES, "height": 1.7, "blades": 320, "foot": 0.24, "colours": TOETOE, "rib": (200, 204, 170), "wide": 0.014}, "stem": TOETOE_STEM, "plume": TOETOE_PLUME,
        "looks": [
            {},
            {"stem": {"count": (16, 22), "height": 3.3}},
            {"stem": {"count": (0, 0)}, "leaves": {"height": 1.9}},
            {"leaves": {"height": 1.3, "blades": 220}, "stem": {"count": (6, 10), "height": 2.4}},
            {"plume": {"colour": (196, 180, 140), "sheen": (226, 214, 180), "open": 0.6, "droop": 1.4, "fluff": 0.9}},   # old, ragged plumes
        ]}),
    # kunai (Imperata cylindrica): the fire-kept grassland of the New Guinea highland valleys and old garden land, a
    # dense sward of stiff upright blades, pale and cured in the dry season, white spikes after a burn
    "kunai": ("grass", "M", 6, {
        **ag.KINDS["lalang"][3], "height": 1.6, "blades": 110, "wide": 0.014, "colours": KUNAI, "dry": (214, 196, 140),
        "culms": {**ag.KINDS["lalang"][3]["culms"], "height": 1.3, "count": 2},
        "looks": [
            {},
            {"culms": {"count": 8, "height": 1.4}},                                                     # flowering after a burn
            {"height": 2.0, "blades": 130},                                                            # rank and green
            {"colours": KUNAI_DRY, "dry_share": 0.5, "culms": {"count": 3, "head": {"colour": (214, 208, 196)}}},   # cured pale in the dry season
            {"tufts": (4, 6), "across": 0.4, "height": 1.0, "culms": {"count": 4, "height": 0.9}},     # regrowth after a fire
            {"tilt": 0.25, "colours": KUNAI_DRY, "dry_share": 0.3, "culms": {"count": 5}},
        ]}),
    # mission grass (Cenchrus polystachios): an introduced invader of Fiji's burnt leeward talasiga, coarse upright
    # tussocks to 3 m, their bristly spikes nodding, staying green late into the dry season
    "mission_grass": ("grass", "M", 5, {
        "height": 1.3, "blades": 360, "foot": 0.22, "splay": 0.6, "droop": 1.0, "power": 1.6, "wide": 0.014, "colours": MISSION, "dry": (200, 184, 130), "dry_share": 0.2, "flat": 0.15,
        "least": 0.5, "ruffle": 0.2, "culms": MISSION_CULMS,
        "looks": [
            {},
            {"culms": {"count": 40, "height": 3.2}, "foot": 0.28},
            {"colours": MISSION_DRY, "dry_share": 0.5, "culms": {"colours": [(140, 120, 84), (200, 184, 140)], "nod": 0.5}},
            {"height": 1.0, "culms": {"count": 18, "height": 2.2}},
            {"tufts": (2, 2), "across": 0.5, "deep": 0.15, "ends": 0.2, "culms": {"count": 24, "height": 2.8}},
        ]}),
    # native reed (Miscanthus floridulus; the pitpit of the New Guinea highlands, Fiji's talasiga reed): a tall
    # clump of leafy canes with silvery plumes
    "pitpit": ("jp_susuki", "M", 5, {
        "tufts": 2, "across": 0.4, "leaves": {**jg.SUSUKI_LEAVES, "height": 1.9, "blades": 300, "foot": 0.2, "colours": PITPIT, "wide": 0.02}, "stem": PITPIT_STEM, "plume": jg.SILVER_PLUME,
        "looks": [
            {},
            {"tufts": 3, "across": 0.6, "stem": {"height": 2.8, "count": (20, 28)}},
            {"stem": {"count": (0, 0)}, "leaves": {"height": 2.2}},
            {"tufts": 1, "stem": {"height": 2.3, "count": (12, 18)}},
            {"plume": {"open": 0.7, "droop": 1.2}, "leaves": {"dry_share": 0.35}},
        ]}),
    # ---- garden crops ----
    # taro (Colocasia esculenta): in swamp plots, on mounds and irrigated terraces
    "taro": ("oc_taro", "S", 5, {
        "plants": (2, 4), "across": 0.7, "deep": 0.3, "leaves": (3, 6), "height": 0.85, "blade": 0.55, "colours": TARO, "stalk": TARO_STALK,
        "looks": [
            {},
            {"plants": (3, 5), "across": 0.9},
            {"plants": (1, 2), "across": 0.3, "height": 1.0, "blade": 0.65, "leaves": (5, 7)},
            {"stalk": TARO_PURPLE},
            {"plants": (2, 3), "height": 0.6, "blade": 0.4},
        ]}),
    # sweet potato / kūmara (Ipomoea batatas): a carpet of trailing vines over the garden mounds, the staple of
    # the highland gardens
    "sweet_potato": ("mat", "S", 5, {
        "wide": 1.6, "height": 0.4, "deep": 0.4, "lumps": (2, 3), "dense": 1.4, "mixed": 0.15, "runners": 30, "covers": [KUMARA, KUMARA, GARDEN_SOIL],
        "looks": [
            {},
            {"lumps": (1, 1), "wide": 1.2, "height": 0.5},
            {"covers": [KUMARA, KUMARA_PURPLE]},
            {"wide": 2.2, "lumps": (3, 4), "height": 0.35},
            {"height": 0.25, "covers": [KUMARA, GARDEN_SOIL, GARDEN_SOIL]},
        ]}),
}
