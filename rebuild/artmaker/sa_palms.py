"""South America's palms, cacti and giant rosettes: the cardón of the Andean prepuna, the copiapoa of the Chilean
fog coast, the Chaco cardón, the mandacaru, xique-xique and facheiro of the Caatinga; the carandá and palma
llanera, acurí, moriche (buriti), açaí and wax palm; the Puya raimondii of the puna and the frailejón of the
páramo.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). Every picture of a kind is a plant of its own (its shape is picked by the picture's
number), so they differ in age, build and season and not only by chance.

The cacti are na_dryland's: its Stems (fluted columns lit rib by rib and shading one another), _course,
_girth and _blooms. The single-stemmed palms (carandá, acurí, wax palm) are na_broadleaf's palm painter as it
stands. Four painters are this module's own:
  "sa_palm_candelabra" a column cactus that branches: a trunk and arms that leave it level and turn up in an
     elbow (mandacaru), or rise steeply from low down (the Andean cardón, Stetsonia, facheiro), and may fork
     again (Stetsonia); woody old skin at the foot, a golden or white halo of spines, white wool at the tips
     (Pilosocereus), flowers or fruit.
  "sa_palm_sprawl" a clump whose stems run out along the ground and then turn up (xique-xique), or a mound of
     short chalky barrels with wool on their crowns (copiapoa).
  "sa_palm_palm" a palm grown as na_broadleaf's (its trunk, old leaf bases, crownshaft and crown of fronds)
     with what that painter has not: several stems from one clump, each with its own crown (açaí), and great
     hanging bunches of scaly fruit (moriche).
  "sa_palm_rosette" the giant rosettes of the high Andes: Puya raimondii's sphere of hundreds of stiff narrow
     saw-edged leaves on a stem skirted in dead ones, its six-metre flower spike, and the dead brown plant;
     the frailejón's (Espeletia) velvet silver rosette atop a column shaggy with dead leaves, with its yellow
     daisies on long stalks.

Sizes are real, in metres, from the reviewed research table (muse-bridge/reviewed/2026-12-08-south-america-
plants-side-on.csv) and its critic notes (inbox/2026-12-10-south-america-critic-notes.md): Andean cardón 6 m (to
10), only on Andean slopes at 1,700-3,900 m; copiapoa 0.6 m (stems to 1.2-1.3 m), chalky white-grey in the wild;
Stetsonia 6 m by 3 m crown (to 10 m); mandacaru 5 m (to 10); xique-xique 2 m by 2.5 m sprawl; facheiro 5 m by
3 m (to 10); carandá 10 m (to 25), crown 5 m; palma llanera 8 m (to 12); acurí 10 m with a 6 m spread (to
18); moriche/buriti 20-25 m (to 35); açaí stems 15 m (to 25), fronds to 3 m; wax palm 40-45 m (to 60);
Puya raimondii rosette about 3 m on a stem to 2 m, the flower spike about 6 m more (8-10 m in all);
frailejón 2 m (most 1-2 m; E. uribei to 10 m: the tallest look here is 4.5 m). Trunk girths, frond lengths and
counts, arm counts and the colours are my own judgement from photographs of the wild plants (the table's hex
colours were eyeballed and the critics called them estimates): Leucostele about 0.5 m through with spines to
10 cm and more, a few arms from low down; Stetsonia a trunk 0.5-0.8 m through and a metre or two high, then
dozens of arms 10-12 cm thick; Cereus jamacaru a woody trunk 40-60 cm through to 1-2 m, arms 12-16 cm, four to six
deep ribs; Pilosocereus pachycladus arms 8-11 cm, glaucous blue, long woolly hairs near the tips; Xiquexique
gounellei stems 8-10 cm; Copiapoa cinerea heads 10-15 cm through; Copernicia alba trunk 20-30 cm, fans about
1 m on metre-long stalks; Attalea phalerata trunk 30-40 cm clad in old leaf bases, fronds 6-8 m; Mauritia
fans 2.5-3 m across on stalks of 2-4 m, trunk 40-50 cm, fruit bunches about 2 m long; Euterpe stems 10-18 cm;
Ceroxylon trunk 40-50 cm, white with dark leaf-scar rings, fronds about 5 m, grey beneath; Puya leaves 1-2 m
long and 5-6 cm wide; Espeletia leaves 30-50 cm."""
import numpy as np

import na_broadleaf as na
import tufts
from na_dryland import Stems, UP, _agave_blade, _blooms, _course, _girth, _level, _light, _tone
from paint import Plant
from wood import SUN


def _shape(spec: dict) -> dict:
    """The settings of the picture being painted."""
    shapes = spec["shapes"]
    return shapes[spec.get("number", 0) % len(shapes)]


# ---- the cacti ----

# Leucostele atacamensis: dull grey-green under a dense golden thatch of long spines; old trunks go woody grey-brown
CARDON_SKIN = {"colours": [(40, 52, 40), (96, 112, 82), (160, 170, 128)], "tip": ((176, 160, 96), 0.7)}
CARDON_SPINES = {"every": 0.035, "long": 0.11, "colours": [(120, 90, 44), (240, 206, 120)], "size": 0.022, "fuzz": 5.0, "wide": 0.006, "all_over": 0.65, "fan": 0.9}
CARDON_BARK = [(58, 50, 40), (112, 98, 78), (164, 150, 124)]
# Stetsonia coryne: blue-green, with long pale spines, dark at the tip
STETSONIA_SKIN = {"colours": [(34, 56, 52), (84, 118, 108), (150, 182, 164)], "tip": ((140, 176, 150), 0.4)}
STETSONIA_SPINES = {"every": 0.05, "long": 0.06, "colours": [(80, 76, 68), (226, 220, 200)], "size": 0.016, "fuzz": 2.2, "wide": 0.005}
STETSONIA_BARK = [(62, 58, 50), (118, 110, 96), (168, 160, 142)]
# Cereus jamacaru: blue-green, deep ribs; a woody, pale grey-brown trunk
MANDACARU_SKIN = {"colours": [(32, 54, 50), (78, 116, 102), (146, 180, 160)], "tip": ((128, 168, 120), 0.5)}
MANDACARU_SPINES = {"every": 0.035, "long": 0.035, "colours": [(80, 72, 56), (210, 196, 150)], "size": 0.014, "fuzz": 1.0, "wide": 0.004}
MANDACARU_BARK = [(66, 60, 50), (124, 116, 100), (176, 168, 150)]
# Pilosocereus pachycladus: the bluest of them, frosted; golden spines and long white hairs at the tips
FACHEIRO_SKIN = {"colours": [(40, 64, 80), (96, 138, 152), (168, 202, 206)], "vary": 0.02}
FACHEIRO_SPINES = {"every": 0.025, "long": 0.035, "colours": [(130, 100, 50), (236, 210, 130)], "size": 0.012, "fuzz": 1.6, "wide": 0.004}
FACHEIRO_BARK = [(70, 66, 58), (128, 122, 108), (178, 172, 156)]
WOOL = [(150, 150, 146), (226, 226, 220), (252, 252, 248)]
# Xiquexique gounellei: grey-green with long yellow-brown spines and white woolly areoles
XIQUE_SKIN = {"colours": [(40, 58, 46), (92, 120, 96), (156, 180, 148)]}
XIQUE_SPINES = {"every": 0.025, "long": 0.08, "colours": [(110, 86, 50), (226, 200, 140)], "size": 0.018, "fuzz": 3.0, "wide": 0.005, "all_over": 0.7}
# Copiapoa cinerea: chalky white-grey wax, black spines, a crown of grey-tan wool
COPIAPOA_SKIN = {"colours": [(110, 114, 108), (180, 184, 176), (230, 232, 224)], "vary": 0.015}
COPIAPOA_SPINES = {"every": 0.035, "long": 0.025, "colours": [(22, 20, 18), (70, 62, 54)], "size": 0.0, "fuzz": 1.3, "wide": 0.0035, "all_over": 0.4}
COPIAPOA_WOOL = [(120, 104, 84), (178, 160, 132), (214, 200, 176)]


def _wool(stems: Stems, stem, reach: float, colours, long: float, count: int) -> None:
    """Long woolly hairs at the areoles over the last `reach` metres of a stem (Pilosocereus' pseudocephalium,
    or the wool on a copiapoa's crown): soft pale strokes standing off the skin, thickest at the very tip."""
    plant, rng = stems.plant, stems.rng
    s = stem["s"]
    for k in range(count):
        back = reach * rng.uniform(0.0, 1.0) ** 1.6
        n = int(np.clip(np.searchsorted(s, s[-1] - back), 0, len(s) - 1))
        angle = rng.uniform(-2.0, 2.0)
        place, z, out = stems.on(stem, n, angle, lift=0.98)
        if out[2] < -0.4:
            continue
        flat = out[:2] + stem["way"][n][:2] * 0.6
        flat = flat / max(np.hypot(*flat), 1e-6)
        aim = np.arctan2(flat[1], flat[0]) + rng.normal(0.0, 0.5)
        size = long * rng.uniform(0.5, 1.1) * (0.5 + 0.5 * np.hypot(*out[:2]))
        lit = _light(out)
        colour = _tone(colours, 0.3 + 0.7 * lit) * rng.normal(1.0, 0.03)
        end = place + np.array([np.cos(aim), np.sin(aim)]) * size
        middle = (place + end) * 0.5 + np.array([0.0, -size * 0.12])
        plant.line(z + 0.005, [place, middle, end], long * 0.28, colour)


def _arm_pitches(rng, style: str, reach: float, rise: float):
    """How an arm runs: `elbow` leaves its trunk near level and turns straight up a short way out (a
    candelabra); `steep` leaves already climbing and soon stands upright beside its trunk; `splay` climbs at
    a slant all the way and only straightens near its tip (the arms of a Stetsonia's crown)."""
    if style == "elbow":
        return [(0.0, rng.uniform(-0.05, 0.35)), (reach * 0.75, rng.uniform(0.25, 0.55)), (rng.uniform(0.5, 0.9), np.pi / 2 + rng.normal(0.0, 0.05)),
                (rise, np.pi / 2 + rng.normal(0.0, 0.05))]
    if style == "steep":
        return [(0.0, rng.uniform(0.25, 0.6)), (reach, rng.uniform(0.8, 1.2)), (rng.uniform(0.6, 1.0), np.pi / 2 + rng.normal(0.0, 0.04)), (rise, np.pi / 2 + rng.normal(0.0, 0.04))]
    return [(0.0, rng.uniform(0.3, 0.6)), (reach, rng.uniform(0.6, 0.95)), (rise * 0.45, rng.uniform(1.1, 1.35)), (rise * 0.55, np.pi / 2 + rng.normal(-0.05, 0.06))]


def candelabra(rng: np.random.Generator, spec: dict) -> Plant:
    """A branching column cactus. shape: high (the trunk, metres), radius (the trunk's half-width), ribs
    (trunk, arms), deep (the grooves), lean; arms [how many, lowest and highest they leave the trunk as shares
    of its height], style (see _arm_pitches), reach (how far out an arm runs before it climbs, metres), tops
    (lowest and highest an arm's tip stands, shares of the trunk's height), thin (an arm's half-width as a
    share of the trunk's), forks (arms that branch again: how many, how thick); stump (the trunk ends where
    its arms leave it, as a Stetsonia's does); bark (woody skin to this height); wool, bloom, fruit, buds."""
    shape = _shape(spec)
    plant = Plant()
    stems = Stems(plant, rng)
    high = shape["high"] * rng.uniform(0.95, 1.05)
    radius = shape["radius"] * rng.uniform(0.93, 1.07)
    lean = shape.get("lean", 0.0) + rng.normal(0.0, 0.015)
    skin, spines = spec["skin"], spec["spines"]
    ribs = shape.get("ribs", (14, 10))
    deep = shape.get("deep", 0.12)
    step = shape.get("step", 0.05)
    points, s = _course(rng, (0.0, -0.03, 0.0), _level(0.0), [(0.0, np.pi / 2 - lean), (high, np.pi / 2 - lean * 0.4)], step=step, wander=shape.get("wander", 0.012))
    bark_to = shape.get("bark", 0.0)
    bark = (bark_to, spec["bark"], 0.5) if bark_to else None
    waists = [(high * rng.uniform(0.3, 0.9), rng.uniform(0.03, 0.08), rng.uniform(0.15, 0.35)) for _ in range(int(rng.integers(0, 3)))]
    girth = _girth(s, radius, cap=1.0 if not shape.get("stump") else 0.6, foot=shape.get("foot", 1.05), top=shape.get("top", 0.85), waists=waists)
    trunk = stems.add(points, s, girth, skin, ribs[0], deep, None if shape.get("stump") else spines, bark, groove=1.1)
    tips = [] if shape.get("stump") else [trunk]
    count, low, top_share = shape["arms"]
    turns = (np.arange(count) + rng.uniform(0.0, 1.0)) * 2.39996 + rng.normal(0.0, 0.2, count)
    order = np.sort(rng.uniform(low, top_share, count))[::-1]   # the highest arms first: the lowest are the oldest and longest
    arms = []
    for k in range(count):
        up = high * order[k]
        n = int(np.clip(np.searchsorted(s, up), 0, len(s) - 1))
        heading = _level(turns[k])
        thick = radius * shape.get("thin", 0.6) * rng.uniform(0.85, 1.1)
        reach = shape.get("reach", 0.6) * rng.uniform(0.6, 1.3) + trunk["r"][n] * 0.5
        tall = high * rng.uniform(*shape.get("tops", (0.8, 1.05)))
        rise = max(tall - up - reach * 0.8, 0.3)
        pitches = _arm_pitches(rng, shape.get("style", "elbow"), reach, rise)
        start = points[n] + heading * trunk["r"][n] * 0.3
        arm, arm_s = _course(rng, start, heading, pitches, step=step, wander=0.015)
        waist = [(arm_s[-1] * rng.uniform(0.3, 0.9), rng.uniform(0.03, 0.09), rng.uniform(0.1, 0.25))]
        arm_bark = (bark_to * 0.8, spec["bark"], 0.7) if bark_to and up < bark_to else None
        made = stems.add(arm, arm_s, _girth(arm_s, thick, cap=1.0, top=0.92, neck=shape.get("neck", 0.25), waists=waist), skin, ribs[1], deep, spines, arm_bark, groove=1.1)
        arms.append((arm, arm_s, made, heading, thick))
        tips.append(made)
    forks = shape.get("forks")
    if forks:   # arms of the arms, turning up beside them; and sometimes their own arms again
        pool = list(arms)
        for k in range(forks[0]):
            arm, arm_s, parent, heading, thick = pool[int(rng.integers(len(pool)))]
            if arm_s[-1] < 0.8:
                continue
            n = int(np.searchsorted(arm_s, arm_s[-1] * rng.uniform(0.2, 0.6)))
            side = _level(np.arctan2(heading[2], heading[0]) + rng.choice([-1.0, 1.0]) * rng.uniform(0.3, 1.4))
            rise = (arm_s[-1] - arm_s[n]) * rng.uniform(0.6, 1.05)
            twig_thick = thick * forks[1] * rng.uniform(0.9, 1.1)
            twig, twig_s = _course(rng, arm[n] + side * parent["r"][n] * 0.3, side, _arm_pitches(rng, "splay", twig_thick * 2.0 + rng.uniform(0.1, 0.5), rise), step=step, wander=0.012)
            made = stems.add(twig, twig_s, _girth(twig_s, twig_thick, cap=1.0, top=0.92, neck=0.25), skin, max(ribs[1] - 1, 4), deep, spines, groove=1.1)
            tips.append(made)
            pool.append((twig, twig_s, made, side, twig_thick))
    wool = shape.get("wool")
    if wool:   # [over how many metres from the tip, how long the hairs, how many on a stem]
        for tip in tips:
            if rng.uniform() < wool[3] if len(wool) > 3 else True:
                tip["marks"].append(lambda tip=tip: _wool(stems, tip, wool[0] * rng.uniform(0.6, 1.2), WOOL, wool[1], wool[2]))
    stems.paint()
    for tip in tips:
        if shape.get("bloom") and rng.uniform() < shape["bloom"][0]:
            _blooms(stems, tip, int(rng.integers(1, shape["bloom"][1] + 1)), shape["bloom"][2], shape["bloom"][3], size=shape["bloom"][4], back=(0.4, 3.0), buds=int(rng.integers(0, 3)))
        if shape.get("fruit") and rng.uniform() < shape["fruit"][0]:
            _blooms(stems, tip, int(rng.integers(1, shape["fruit"][1] + 1)), shape["fruit"][2], shape["fruit"][2], size=shape["fruit"][3], back=(0.5, 5.0), fruit=(shape["fruit"][2], 1.0))
    return plant


# the Andean cardón: few arms, from low, steep; old ones lean and go woody below
CARDONES = [
    {"high": 6.2, "radius": 0.26, "ribs": (20, 17), "arms": [3, 0.14, 0.32], "style": "steep", "reach": 0.7, "tops": (0.62, 0.92), "thin": 0.78, "bark": 1.2,
     "bloom": [0.6, 3, (248, 240, 236), (220, 160, 170), 0.06]},
    {"high": 8.8, "radius": 0.3, "ribs": (22, 18), "arms": [5, 0.1, 0.38], "style": "steep", "reach": 0.8, "tops": (0.55, 0.95), "thin": 0.74, "bark": 2.0, "lean": 0.07},
    {"high": 4.0, "radius": 0.24, "ribs": (19, 16), "arms": [1, 0.25, 0.4], "style": "steep", "reach": 0.6, "tops": (0.6, 0.8), "thin": 0.8, "bark": 0.6},
    {"high": 7.2, "radius": 0.3, "ribs": (21, 17), "arms": [3, 0.12, 0.3], "style": "steep", "reach": 0.55, "tops": (0.5, 0.85), "thin": 0.82, "bark": 1.6, "lean": -0.12,
     "fruit": [0.5, 3, (120, 140, 70), 0.05]},
    {"high": 5.4, "radius": 0.27, "ribs": (20, 17), "arms": [0, 0.0, 0.0], "bark": 0.8, "lean": 0.05},
]

# the Chaco cardón: a short fat trunk and a broad crown of dozens of slanting, forking arms
STETSONIAS = [
    {"high": 1.5, "radius": 0.34, "stump": 1, "ribs": (11, 9), "deep": 0.16, "arms": [18, 0.8, 1.0], "style": "splay", "reach": 0.9, "tops": (2.4, 3.6), "thin": 0.42,
     "forks": [26, 0.9], "bark": 1.6, "neck": 0.15, "step": 0.06},
    {"high": 1.2, "radius": 0.38, "stump": 1, "ribs": (11, 9), "deep": 0.16, "arms": [22, 0.75, 1.0], "style": "splay", "reach": 1.1, "tops": (3.2, 4.8), "thin": 0.38,
     "forks": [34, 0.9], "bark": 1.3, "neck": 0.15, "step": 0.07},
    {"high": 1.1, "radius": 0.28, "stump": 1, "ribs": (10, 9), "deep": 0.16, "arms": [11, 0.75, 1.0], "style": "splay", "reach": 0.6, "tops": (2.0, 2.8), "thin": 0.45,
     "forks": [12, 0.9], "bark": 0.8, "neck": 0.15, "step": 0.05},
    {"high": 1.7, "radius": 0.4, "stump": 1, "ribs": (12, 9), "deep": 0.16, "arms": [20, 0.7, 1.0], "style": "splay", "reach": 1.0, "tops": (2.6, 3.8), "thin": 0.34,
     "forks": [30, 0.9], "bark": 1.9, "neck": 0.15, "step": 0.07, "bloom": [0.3, 2, (250, 248, 240), (230, 220, 160), 0.07], "lean": 0.05},
]

# mandacaru: one woody trunk branching high into a candelabra of deep-ribbed blue-green arms
MANDACARUS = [
    {"high": 6.0, "radius": 0.26, "ribs": (8, 6), "deep": 0.24, "arms": [8, 0.2, 0.55], "style": "elbow", "reach": 0.5, "tops": (0.75, 1.05), "thin": 0.5, "bark": 1.6,
     "forks": [3, 0.85], "foot": 1.2},
    {"high": 8.8, "radius": 0.3, "ribs": (8, 6), "deep": 0.24, "arms": [12, 0.18, 0.6], "style": "elbow", "reach": 0.7, "tops": (0.7, 1.02), "thin": 0.45, "bark": 2.2,
     "forks": [6, 0.85], "fruit": [0.4, 2, (200, 40, 90), 0.06], "foot": 1.25},
    {"high": 4.2, "radius": 0.2, "ribs": (7, 6), "deep": 0.24, "arms": [4, 0.3, 0.6], "style": "elbow", "reach": 0.4, "tops": (0.8, 1.0), "thin": 0.6, "bark": 0.9,
     "bloom": [0.7, 2, (250, 248, 238), (232, 226, 180), 0.1]},
    {"high": 6.8, "radius": 0.28, "ribs": (8, 6), "deep": 0.24, "arms": [9, 0.2, 0.5], "style": "elbow", "reach": 0.8, "tops": (0.65, 1.0), "thin": 0.46, "bark": 1.5,
     "forks": [4, 0.85], "lean": 0.06, "foot": 1.2},
]

# facheiro: a short trunk, then many blue arms rising close together, white-haired toward their tips
FACHEIROS = [
    {"high": 5.2, "radius": 0.18, "ribs": (12, 10), "deep": 0.13, "arms": [8, 0.14, 0.45], "style": "steep", "reach": 0.3, "tops": (0.62, 1.0), "thin": 0.55, "bark": 0.9,
     "wool": [0.7, 0.05, 60], "forks": [3, 0.9]},
    {"high": 3.6, "radius": 0.15, "ribs": (12, 10), "deep": 0.13, "arms": [4, 0.2, 0.5], "style": "steep", "reach": 0.25, "tops": (0.7, 1.0), "thin": 0.6, "bark": 0.6,
     "wool": [0.5, 0.04, 40]},
    {"high": 6.4, "radius": 0.2, "ribs": (13, 10), "deep": 0.13, "arms": [12, 0.12, 0.5], "style": "steep", "reach": 0.4, "tops": (0.55, 0.98), "thin": 0.5, "bark": 1.2,
     "wool": [0.8, 0.05, 70], "forks": [5, 0.9], "fruit": [0.3, 2, (170, 50, 110), 0.05]},
    {"high": 4.6, "radius": 0.17, "ribs": (12, 10), "deep": 0.13, "arms": [6, 0.18, 0.4], "style": "elbow", "reach": 0.35, "tops": (0.7, 1.0), "thin": 0.55, "bark": 0.8,
     "wool": [0.6, 0.05, 50], "bloom": [0.5, 2, (248, 236, 236), (240, 220, 200), 0.06]},
]


def sprawl(rng: np.random.Generator, spec: dict) -> Plant:
    """A low cactus clump. kind "runners" (xique-xique): stems that leave a crown at the ground, run out along
    it a metre or more and then turn up, some putting up uprights of their own along the way: a candelabra
    laid flat. kind "heads" (copiapoa): a mound of short chalky barrels, the old ones in the middle tallest,
    each with a cap of wool, and young heads crowding round them."""
    shape = _shape(spec)
    plant = Plant()
    stems = Stems(plant, rng)
    skin, spines = spec["skin"], spec["spines"]
    tips = []
    if spec["kind"] == "runners":
        count = shape["runners"]
        turns = (np.arange(count) + rng.uniform(0.0, 1.0)) * 2.39996
        for k in range(count):
            heading = _level(turns[k] + rng.normal(0.0, 0.2))
            thick = shape["radius"] * rng.uniform(0.85, 1.1)
            run = shape["run"] * rng.uniform(0.5, 1.2)
            rise = shape["rise"] * rng.uniform(0.35, 1.0)
            pitches = [(0.0, rng.uniform(0.3, 0.7)), (0.25, rng.uniform(-0.05, 0.2)), (run, rng.uniform(-0.1, 0.3)), (rng.uniform(0.25, 0.6), np.pi / 2 - rng.uniform(0.25, 0.75)), (rise, np.pi / 2 - rng.uniform(0.0, 0.45))]
            start = heading * rng.uniform(0.0, 0.12) + np.array([0.0, thick * 0.6, 0.0])
            line, line_s = _course(rng, start, heading, pitches, step=0.03, wander=0.08)
            line[:, 1] = np.maximum(line[:, 1], thick * 0.75)   # it lies on the ground, it does not sink into it
            stem = stems.add(line, line_s, _girth(line_s, thick, cap=1.1, foot=0.8, top=0.9), skin, int(rng.integers(9, 12)), 0.14, spines, groove=1.0)
            tips.append(stem)
            for b in range(int(rng.integers(0, shape.get("ups", 2) + 1))):   # an upright from the runner
                n = int(np.searchsorted(line_s, line_s[-1] * rng.uniform(0.2, 0.55)))
                if line[n, 1] > thick * 2.0:
                    continue
                side = _level(np.arctan2(heading[2], heading[0]) + rng.choice([-1.0, 1.0]) * rng.uniform(0.3, 1.2))
                up = shape["rise"] * rng.uniform(0.3, 0.8)
                twig, twig_s = _course(rng, line[n] + UP * thick * 0.4, side, [(0.0, rng.uniform(0.2, 0.6)), (rng.uniform(0.08, 0.3), np.pi / 2 - rng.uniform(0.1, 0.5)), (up, np.pi / 2 - rng.uniform(0.0, 0.35))], step=0.03, wander=0.04)
                tips.append(stems.add(twig, twig_s, _girth(twig_s, thick * 0.9, cap=1.1, neck=0.2), skin, int(rng.integers(9, 12)), 0.14, spines, groove=1.0))
        for k in range(shape.get("middle", 0)):   # stems climbing straight out of the old crown at the clump's heart
            heading = _level(rng.uniform(0.0, 2.0 * np.pi))
            thick = shape["radius"] * rng.uniform(0.9, 1.15)
            up = shape["rise"] * rng.uniform(0.4, 0.95)
            line, line_s = _course(rng, np.array([0.0, thick * 0.5, 0.0]) + heading * rng.uniform(0.0, 0.1), heading,
                                   [(0.0, rng.uniform(0.7, 1.2)), (rng.uniform(0.1, 0.4), np.pi / 2 - rng.uniform(0.1, 0.5)), (up, np.pi / 2 - rng.uniform(0.0, 0.3))], step=0.03, wander=0.04)
            tips.append(stems.add(line, line_s, _girth(line_s, thick, cap=1.1, foot=0.9, top=0.9), skin, int(rng.integers(9, 12)), 0.14, spines, groove=1.0))
        for tip in tips:
            tip["marks"].append(lambda tip=tip: _wool(stems, tip, tip["s"][-1] * 0.7, WOOL, 0.022, int(tip["s"][-1] * 30)))
    else:
        count = shape["heads"]
        for k in range(count):
            out = np.sqrt((k + rng.uniform(0.2, 0.8)) / count)   # the middle heads are the old, tall ones
            heading = _level(k * 2.39996 + rng.normal(0.0, 0.3))
            place = heading * out * shape["across"] * 0.42 * np.array([1.0, 0.0, 0.7])
            tall = shape["high"] * (1.0 - 0.6 * out ** 1.3) * rng.uniform(0.65, 1.05)
            thick = shape["radius"] * rng.uniform(0.8, 1.15) * (1.0 - 0.25 * out)
            tall = max(tall, thick * 1.1)
            lean = out * rng.uniform(0.08, 0.35)
            pitches = [(0.0, np.pi / 2 - lean), (tall, np.pi / 2 - lean * 0.6)]
            line, line_s = _course(rng, place + np.array([0.0, -0.04, 0.0]), heading, pitches, step=0.012)
            stem = stems.add(line, line_s, _girth(line_s, thick, cap=1.5, foot=0.92, top=0.9), skin, int(rng.integers(13, 20)), 0.11, spines,
                             (rng.uniform(0.0, 0.35) * tall, [(70, 66, 60), (120, 114, 104), (164, 158, 146)], 0.7), groove=1.2)
            stem["marks"].append(lambda stem=stem, thick=thick: _wool(stems, stem, thick * 0.6, COPIAPOA_WOOL, thick * 0.35, 70))
            tips.append(stem)
    stems.paint()
    bloom = shape.get("bloom")
    if bloom:
        for tip in tips:
            if rng.uniform() < bloom[0]:
                _blooms(stems, tip, int(rng.integers(1, bloom[1] + 1)), bloom[2], bloom[3], size=bloom[4], back=(0.0, 0.5))
    return plant


XIQUES = [
    {"runners": 9, "radius": 0.055, "run": 0.8, "rise": 1.0, "ups": 2, "middle": 4},
    {"runners": 12, "radius": 0.058, "run": 1.0, "rise": 1.5, "ups": 2, "middle": 6, "bloom": [0.3, 1, (250, 248, 240), (236, 230, 190), 0.045]},
    {"runners": 6, "radius": 0.05, "run": 0.55, "rise": 0.7, "ups": 2, "middle": 2},
    {"runners": 11, "radius": 0.056, "run": 1.1, "rise": 1.3, "ups": 2, "middle": 5},
]

COPIAPOAS = [
    {"heads": 7, "high": 0.42, "radius": 0.13, "across": 0.95},
    {"heads": 12, "high": 0.55, "radius": 0.12, "across": 1.35, "bloom": [0.6, 2, (240, 210, 40), (210, 150, 30), 0.03]},
    {"heads": 3, "high": 0.28, "radius": 0.13, "across": 0.45},
    {"heads": 6, "high": 0.7, "radius": 0.12, "across": 0.85},
    {"heads": 15, "high": 0.42, "radius": 0.11, "across": 1.6},
]



# ---- the palms ----

class _Deeper:
    """A plant seen through a shift of depth: what is drawn on it lies `dz` nearer the eye, so one stem of a
    clump, crown and all, stands in front of or behind another as it should."""

    def __init__(self, plant: Plant, dz: float):
        self.plant, self.dz = plant, dz

    def polygon(self, z, points, colour):
        self.plant.polygon(z + self.dz, points, colour)

    def line(self, z, points, width, colour):
        self.plant.line(z + self.dz, points, width, colour)

    def disc(self, z, centre, radius, colour, **more):
        self.plant.disc(z + self.dz, centre, radius, colour, **more)


def _one_palm(plant, rng, spec, x: float, high: float, lean: float, girth: float, dz: float) -> None:
    """One stem and its crown, as na_broadleaf.palm grows them, standing at x and `dz` toward the eye."""
    deep = _Deeper(plant, dz)
    rise = spec.get("rise", 0.0)
    pieces = 28
    t = np.linspace(0.0, 1.0, pieces + 1)
    angle = lean * (1.0 - rise * t) + spec.get("wave", 0.0) * np.sin(t * rng.uniform(3.0, 6.0) + rng.uniform(0.0, 6.0)) * t
    steps = np.stack([np.sin(angle), np.cos(angle)], axis=1) * (high / pieces)
    path = np.concatenate([[[x, -0.03]], np.array([x, -0.03]) + np.cumsum(steps[:-1], axis=0)])
    half = girth * 0.5 * (1.0 - (1.0 - spec.get("taper", 0.85)) * t) * (1.0 + spec.get("swell", 0.0) * np.exp(-t / 0.035))
    na._stem(deep, rng, path, half, spec["bark"], 0.0, spec.get("rings", 0.0))
    if spec.get("boots", 0.0) > 0.0:
        na._boots(deep, rng, path, half, spec["boots"], spec.get("boot_colours", na.BOOT))
    scars = spec.get("scars")   # [metres apart, how wide, colour]: bold leaf-scar rings that read from afar (the wax palm's)
    if scars:
        apart, wide, colour = scars
        y = apart * rng.uniform(0.3, 1.0)
        while y < high * 0.97:
            n = min(int(y / high * pieces), pieces - 1)
            f = y / high * pieces - n
            centre = path[n] * (1.0 - f) + path[n + 1] * f
            r = half[n] * (1.0 - f) + half[n + 1] * f
            band = wide * rng.uniform(0.7, 1.2)
            dark = np.array(colour, np.float64) * rng.uniform(0.85, 1.1)
            # a ring round a column: darkest on the shaded right, paler where the sun is on it at the left
            for k, (a, b) in enumerate([(-1.0, -0.5), (-0.5, 0.2), (0.2, 1.0)]):
                tone = dark * (1.25, 1.0, 0.8)[k]
                plant.line(dz + 0.002, [centre + np.array([a * r * 0.98, band * 0.15 * (1 - a * a)]), centre + np.array([b * r * 0.98, band * 0.15 * (1 - b * b)])], band, np.minimum(tone, 255.0))
            y += apart * rng.uniform(0.8, 1.2)
    top, heading = path[-1], float(angle[-1])
    way = np.array([np.sin(heading), np.cos(heading)])
    hub = top
    shaft = spec.get("shaft")   # [length, width, colours]: the smooth green sheath of the newest leaf bases
    if shaft:
        s = np.linspace(0.0, 1.0, 9)
        widths = shaft[1] * 0.5 * (1.0 - 0.5 * s ** 2.2) * (1.0 + 0.16 * np.exp(-((s - 0.12) / 0.2) ** 2))
        na._stem(deep, rng, top + way * (s[:, None] * shaft[0]), widths, shaft[2], 0.01, 0.0, stands=False)
        hub = top + way * shaft[0] * 0.92
    crown = spec["crown"]
    scale = spec.get("crown_scale", 1.0)
    if scale != 1.0:
        crown = {**crown, "long": crown["long"] * scale, "fronds": max(int(crown["fronds"] * (0.6 + 0.4 * scale)), 5)}
    bunches = spec.get("bunches")   # [how many, how long, colours of the fruit, fruit size]
    if bunches and scale > 0.8:
        for k in range(int(rng.integers(max(bunches[0] // 2, 1), bunches[0] + 1))):
            _bunch(deep, rng, (shaft and top + way * shaft[0] * 0.1) if shaft else top, bunches, girth)
    na._crown(deep, rng, hub, heading, crown)


def _bunch(plant, rng, top, bunches, girth) -> None:
    """A hanging bunch of scaly fruit: a stout stalk curving out from under the crown and down, and the
    strings of fruit packed along its lower end into a long dangling mass."""
    count, long, colours, size = bunches
    side = rng.choice([-1.0, 1.0])
    depth = rng.uniform(-1.0, 1.0)
    out = side * rng.uniform(0.25, 0.9)
    foot = np.asarray(top, np.float64) + np.array([side * girth * 0.4, -rng.uniform(0.0, 0.4)])
    length = long * rng.uniform(0.7, 1.1)
    t = np.linspace(0.0, 1.0, 9)
    path = foot + np.stack([out * length * 0.5 * np.sin(t * np.pi * 0.6), -length * t ** 1.3], axis=1)
    z = 0.1 + depth * 0.3
    lit0 = 0.45 + 0.25 * depth - 0.15 * side
    plant.line(z, path, length * 0.03, _tone(colours, 0.2))
    for f in range(int(length * 90)):
        u = rng.uniform(0.25, 1.0) ** 0.7
        at = np.array([np.interp(u, t, path[:, 0]), np.interp(u, t, path[:, 1])])
        spread = length * 0.16 * np.sin(np.pi * min(u * 1.1, 1.0)) ** 0.6
        a = rng.uniform(0.0, 2.0 * np.pi)
        place = at + np.array([np.cos(a) * spread * rng.uniform(0.0, 1.0), rng.normal(0.0, length * 0.03)])
        facing = np.sin(a)
        lit = float(np.clip(lit0 + 0.3 * facing - 0.25 * np.cos(a) * np.sign(-SUN[0]) * -1.0 + rng.normal(0.0, 0.1), 0.0, 1.0))
        plant.disc(z + 1e-4 * (1.0 + facing) + 1e-6 * f, place, size * rng.uniform(0.85, 1.15), _tone(colours, lit), sides=7, squash=1.2)
        if lit > 0.55:   # the glint of its scales
            plant.disc(z + 1e-4 * (1.0 + facing) + 1e-6 * f + 5e-7, place + np.array([-0.25, 0.3]) * size, size * 0.35, _tone(colours, min(lit + 0.35, 1.0)), sides=5)


def palm(rng: np.random.Generator, spec: dict) -> Plant:
    """A palm: one stem, or a clump of them. Its settings are na_broadleaf.palm's (trunk, girth, taper, lean,
    rise, wave, rings, boots, shaft, crown) with: clump [how many stems, how far apart they stand at their
    feet (metres), the shortest as a share of the tallest]: the stems lean outward a little, the short young
    ones carry smaller crowns low down; bunches [how many, how long, colours, fruit size]: fruit hanging
    from under each grown crown."""
    spec = na._picture(spec)
    plant = Plant()
    clump = spec.get("clump")
    if not clump:
        high = spec["trunk"] * rng.uniform(0.95, 1.05)
        lean = spec.get("lean", 0.0) + rng.normal(0.0, spec.get("lean_by", 0.02))
        _one_palm(plant, rng, spec, 0.0, high, lean, spec["girth"], 0.0)
        return plant
    count, apart, least = clump
    stems = []
    for k in range(count):
        x = rng.normal(0.0, apart * 0.5)
        depth = rng.normal(0.0, apart * 0.5)
        share = 1.0 if k == 0 else least + (1.0 - least) * rng.uniform(0.0, 1.0) ** 0.7
        stems.append((depth, x, share))
    stems.sort()
    for depth, x, share in stems:
        high = spec["trunk"] * share * rng.uniform(0.95, 1.05)
        lean = np.clip(x / max(apart, 1e-3), -1.5, 1.5) * spec.get("splay", 0.05) + rng.normal(0.0, spec.get("lean_by", 0.03))
        girth = spec["girth"] * (0.75 + 0.25 * share) * rng.uniform(0.9, 1.08)
        _one_palm(plant, rng, {**spec, "crown_scale": 0.65 + 0.35 * min(share * 1.6, 1.0)}, x, high, lean, girth, depth * 3.0)
    return plant


PALM_GREY = [(62, 58, 52), (124, 118, 108), (178, 172, 160)]
# carandá: a grey-green, stiff, rather glaucous fan; palma llanera brighter and yellower
CARANDA = [(40, 58, 50), (96, 124, 108), (164, 184, 162)]
LLANERA = [(42, 60, 36), (102, 132, 74), (170, 192, 120)]
COPERNICIA_BOOT = [(66, 58, 48), (122, 110, 92), (170, 158, 136)]
ACURI = [(22, 46, 22), (60, 104, 44), (136, 176, 84)]
ACURI_BOOT = [(60, 52, 40), (112, 98, 78), (160, 146, 120)]
MORICHE = [(26, 50, 28), (68, 108, 54), (142, 176, 96)]
MORICHE_FRUIT = [(46, 20, 14), (110, 52, 32), (176, 98, 62)]
ACAI = [(18, 46, 22), (54, 104, 44), (128, 172, 80)]
ACAI_SHAFT = [(54, 52, 34), (110, 112, 66), (164, 160, 110)]
ACAI_FRUIT = [(20, 14, 22), (52, 32, 54), (100, 76, 104)]
ACAI_STEM = [(70, 66, 58), (128, 122, 110), (180, 174, 160)]
# the wax palm: a trunk white with wax, ringed in dark leaf scars; fronds dark above, grey-silver below
WAX_TRUNK = [(150, 150, 144), (212, 212, 206), (244, 244, 240)]
WAX = [(30, 46, 36), (104, 124, 106), (206, 214, 204)]   # dark green above; what the sun catches is the silver underside
WAX_DEAD = [(90, 78, 60), (146, 130, 102), (192, 178, 150)]


def _plain(**settings) -> dict:
    return settings


# ---- the giant rosettes ----

def _soft_leaf(plant, rng, foot, first, last, long, wide, colours, z_bias=0.0, point=0.0):
    """A flat leaf seen in space: it leaves `foot` along `first` and has turned to `last` by its tip, widest
    a little past its middle (`point` toward 1 makes it a narrow strap ending in a point), lit by the way its
    face looks; no teeth."""
    pieces = 6
    t = np.linspace(0.0, 1.0, pieces + 1)
    ways = first[None, :] * (1.0 - t)[:, None] + last[None, :] * t[:, None]
    ways /= np.linalg.norm(ways, axis=1, keepdims=True)
    spine = np.asarray(foot, np.float64) + np.concatenate([[[0.0, 0.0, 0.0]], np.cumsum(ways[:-1] * (long / pieces), axis=0)])
    if point:
        half = wide * 0.5 * (1.0 - t ** 1.6) + 0.002
    else:
        half = wide * 0.5 * np.sin(np.pi * np.clip(t * 0.92 + 0.04, 0.0, 1.0) ** 0.8) + 0.002
    mid = ways[pieces // 2]
    level = np.cross(mid, UP)
    level = level / np.linalg.norm(level) if np.linalg.norm(level) > 1e-3 else np.array([1.0, 0.0, 0.0])
    upper = np.cross(level, mid)
    if upper[1] < 0.0:
        upper = -upper
    faces = upper if upper[2] > 0.0 else -upper
    lit = _light(faces) * (1.0 if upper[2] > 0.0 else 0.85)
    flat = ways[:, :2] / np.maximum(np.linalg.norm(ways[:, :2], axis=1, keepdims=True), 1e-6)
    side = np.stack([-flat[:, 1], flat[:, 0]], axis=1)
    shows = np.hypot(abs(level[:2] @ side[pieces // 2]), 0.35)
    left = spine[:, :2] + side * (half * shows)[:, None]
    right = spine[:, :2] - side * (half * shows)[:, None]
    z = float(spine[pieces // 2, 2]) + z_bias
    fade = rng.normal(1.0, 0.04)
    for n in range(pieces):
        tone = lit * (0.7 + 0.3 * t[n])
        a, b = _tone(colours, min(tone + 0.06, 1.0)) * fade, _tone(colours, max(tone - 0.08, 0.0)) * fade
        if side[n, 0] > 0.0:
            a, b = b, a
        plant.polygon(z, [left[n], left[n + 1], spine[n + 1, :2], spine[n, :2]], a)
        plant.polygon(z, [right[n], right[n + 1], spine[n + 1, :2], spine[n, :2]], b)
    return spine


def _sphere_way(u: float, turn: float, down: float):
    """A way out from the middle of a ball of leaves: u from 0 straight up to 1 `down` radians below level."""
    tip_over = u * (np.pi / 2 + down)
    return UP * np.cos(tip_over) + _level(turn) * np.sin(tip_over)


def _skirt(plant, rng, base: float, top: float, half: float, colours, long: float, z0: float = 0.0, rows: float = 0.06, ragged: float = 0.25):
    """A column clothed in dead leaves that hang down against it, from `base` to `top`: row on row of
    drooping straw blades all round, the ones at its sides standing out past its edge so its outline is shaggy."""
    y = top
    row = 0
    while y > base:
        count = int(10 + half * 60)
        for k in range(count):
            a = (k + rng.uniform(0.0, 1.0)) / count * 2.0 * np.pi + row * 0.4
            x, z = np.sin(a) * half, np.cos(a) * half
            if z < -half * 0.3:
                continue
            here = half * rng.uniform(0.9, 1.15)
            out = np.sin(a) * rng.uniform(0.1, 0.4)
            lean = np.pi - out   # pointing down and a little out
            lit = float(np.clip(0.5 + 0.3 * (-np.sin(a)) * (1.0 if SUN[0] < 0 else -1.0) + 0.15 * np.cos(a) + rng.normal(0.0, 0.12), 0.0, 1.0))
            size = long * rng.uniform(0.7, 1.2) * (1.0 - ragged * rng.uniform(0.0, 1.0))
            tufts.blade(plant, z0 + z * 0.1 + 1e-5 * k - row * 1e-4, (x * here / half, y), lean, size, rng.uniform(-0.2, 0.3), long * 0.16,
                        _tone(colours, lit * 0.55), _tone(colours, 0.2 + lit * 0.8), pieces=3)
        y -= rows * rng.uniform(0.8, 1.2)
        row += 1


PUYA_LEAF = [(56, 72, 62), (128, 146, 124), (192, 204, 182)]
PUYA_DEAD = [(70, 58, 44), (130, 112, 86), (182, 166, 136)]
PUYA_GREY = [(80, 74, 66), (140, 132, 118), (188, 182, 168)]   # long-dead leaves, weathered grey
PUYA_SPIKE = [(110, 116, 70), (192, 194, 140), (238, 236, 196)]
PUYA_SPIKE_DEAD = [(44, 34, 26), (96, 78, 58), (148, 128, 100)]
FRAILEJON_LEAF = [(92, 104, 86), (172, 182, 160), (232, 236, 222)]   # felted: silver-green, the sunlit side near white
FRAILEJON_DEAD = [(72, 66, 56), (134, 124, 106), (190, 182, 164)]


def rosette(rng: np.random.Generator, spec: dict) -> Plant:
    """A giant rosette of the high Andes. kind "puya": Puya raimondii, see _puya; kind "frailejon": see _frailejon."""
    shape = _shape(spec)
    plant = Plant()
    if spec["kind"] == "puya":
        _puya(plant, rng, shape)
    else:
        _frailejon(plant, rng, shape)
    return plant


def _puya(plant, rng, shape) -> None:
    """Puya raimondii: a sphere of hundreds of stiff, narrow, saw-edged grey-green leaves, the lowest dead
    and turned down, on a stout stem clothed in the dead leaves of past decades. Once, after 60-100 years, it
    sends up a spike as tall again as itself and more, packed with thousands of cream flowers; then the whole
    plant dies and stands brown for years."""
    stem = shape["stem"] * rng.uniform(0.9, 1.1)
    radius = shape["across"] * 0.5 * rng.uniform(0.93, 1.07)
    dead = shape.get("dead")
    centre = np.array([0.0, stem + radius * 0.82, 0.0])
    live = PUYA_DEAD if dead else PUYA_LEAF
    # the stem's skirt: a column of hanging grey dead leaves, a little wider at the top where the newest hang
    if stem > 0.2:
        for k in range(14):   # a dark core so no sky shows between the hanging leaves
            y = (stem + radius * 0.5) * k / 13
            plant.disc(-radius * 2.0 + 1e-4 * k, (0.0, y), radius * 0.3, _tone(PUYA_GREY, 0.1), sides=10, squash=1.4)
        _skirt(plant, rng, 0.05, stem + radius * 0.25, radius * 0.32, PUYA_GREY if not dead else PUYA_DEAD, radius * 0.5, z0=-radius * 0.5, rows=radius * 0.08)
    plant.disc(-radius * 0.9, centre[:2], radius * 0.55, _tone(PUYA_GREY if dead else PUYA_LEAF, 0.08), sides=14)   # the shaded heart of the ball
    count = shape["leaves"]
    for k in range(count):
        u = (k + 0.5) / count
        turn = k * 2.39996 + rng.normal(0.0, 0.1)
        way = _sphere_way(u ** 0.9, turn, 1.0 if not dead else 1.2)
        lowest = u > shape.get("dying", 0.8)
        colours = PUYA_DEAD if (lowest or dead) else live
        sag = rng.uniform(0.0, 0.2) + (0.35 if lowest or dead else 0.0)
        last = way - UP * sag
        last = last / np.linalg.norm(last)
        long = radius * rng.uniform(0.95, 1.12) * (0.75 + 0.25 * np.sin(np.pi * min(u + 0.2, 1.0)))
        foot = centre + way * radius * 0.08
        if dead and rng.uniform() < 0.25:
            continue   # dead plants lose leaves
        _agave_blade(plant, rng, foot, way, last, long, rng.uniform(0.045, 0.06), colours)   # na_dryland's: toothed edges, as a Puya's hooked leaves are
    spike = shape.get("spike")
    if spike:
        _puya_spike(plant, rng, centre, radius, spike, dead)


def _puya_spike(plant, rng, centre, radius, high, dead) -> None:
    """The flower spike: a fat column rising from the heart of the rosette, thickest low down and
    tapering to a blunt tip, clothed all over in short branches crowded with cream flowers, so its outline is
    knobbly; when the plant has died it stands dark brown and dry."""
    stems = Stems(plant, rng)
    foot = centre + UP * radius * 0.2
    points, s = _course(rng, foot, _level(0.0), [(0.0, np.pi / 2 + rng.normal(0.0, 0.02)), (high, np.pi / 2 + rng.normal(0.0, 0.04))], step=0.08, wander=0.01)
    t = s / s[-1]
    girth = radius * 0.24 * (0.8 + 0.3 * np.sin(np.pi * np.clip(t * 2.5, 0.0, 1.0) * 0.5)) * (1.0 - 0.6 * t ** 1.3)
    girth = girth * np.sqrt(np.maximum(1.0 - np.clip((t - 0.93) / 0.07, 0.0, 1.0) ** 2, 0.02))
    colours = PUYA_SPIKE_DEAD if dead else PUYA_SPIKE
    stem = stems.add(points, s, girth, {"colours": [np.asarray(c) * 0.5 for c in colours], "vary": 0.05}, ribs=0)
    stems.paint()
    # the flowering branches: thousands of short side shoots crowded all over it, each a knob of flowers held
    # out and up, so its outline bristles like a bottlebrush; dead, they are dry dark sticks
    count = int(high * 80)
    for k in range(count):
        n = int(rng.integers(len(s) // 30, len(s)))
        angle = rng.uniform(-1.7, 1.7)
        place, z, out = stems.on(stem, n, angle, lift=1.0)
        lit = _light(out)
        edge = abs(np.sin(angle))   # at the outline the branches stand out against the sky
        long = (0.18 + girth[n] * rng.uniform(0.4, 0.9)) * (0.45 + 0.75 * edge) * (1.0 - 0.4 * t[n])
        aim = out[:2] * rng.uniform(0.8, 1.2) + np.array([0.0, rng.uniform(0.15, 0.6)])
        aim = aim / max(np.hypot(*aim), 1e-6)
        end = place + aim * long
        z = z + 0.002 + 1e-5 * k
        base = _tone(colours, lit * rng.uniform(0.85, 1.1)) * rng.normal(1.0, 0.04)
        plant.line(z, [place, end], long * (0.12 if dead else 0.18), base * 0.7)
        if dead:   # the dry branch and its few dead capsules
            for j in range(int(rng.integers(1, 4))):
                at = place + aim * long * rng.uniform(0.4, 1.0)
                plant.line(z + 1e-6 * (j + 1), [at, at + (aim + rng.normal(0.0, 0.5, 2)) * long * 0.3], long * 0.07, base * 0.9)
            continue
        for j in range(3):   # flowers packed on the face of the spike between the branches
            at, z2, out2 = stems.on(stem, int(np.clip(n + rng.integers(-3, 4), 0, len(s) - 1)), rng.uniform(-1.5, 1.5), lift=1.0)
            plant.disc(z2 + 0.0015 + 1e-6 * (k * 3 + j), at, girth[n] * rng.uniform(0.18, 0.3) + 0.03, _tone(colours, _light(out2) * rng.uniform(0.75, 1.05)), sides=7)
        for j in range(5):   # the flowers crowded along the outer part of the branch
            at = place + aim * long * (0.35 + 0.15 * j) + rng.normal(0.0, long * 0.06, 2)
            colour = base * (0.85 + 0.06 * j)
            if rng.uniform() < 0.15:
                colour = _tone([(70, 90, 50), (130, 150, 80), (180, 196, 120)], lit)   # a green bract
            plant.disc(z + 1e-6 * (j + 1), at, long * rng.uniform(0.13, 0.2), np.minimum(colour, 255.0), sides=7, squash=1.2)


def _frailejon(plant, rng, shape) -> None:
    """A frailejón (Espeletia): a fat rosette of long felted leaves, silver-green, the young ones upright in
    the middle; under it the trunk wears every dead leaf it ever grew, hanging in a thick grey-brown shag, so
    it looks like a fat column as wide as the rosette's heart. In flower, long woolly stalks rise from among the
    leaves and branch into a few yellow daisies each."""
    trunk = shape["trunk"] * rng.uniform(0.9, 1.1)
    across = shape["across"] * rng.uniform(0.92, 1.08)
    half = shape.get("girth", 0.16) * rng.uniform(0.9, 1.1)
    lean = rng.normal(0.0, 0.04) + shape.get("lean", 0.0)
    top = np.array([np.sin(lean) * trunk, trunk, 0.0])
    if trunk > 0.15:
        # the bare trunk barely shows: the shag of dead leaves wraps it to the ground, ragged at the foot
        steps = 12
        for k in range(steps):   # a dark core so no sky shows between the hanging leaves
            y = trunk * k / steps
            plant.disc(-half * 2.0 + 1e-4 * k, (np.sin(lean) * y, y + trunk / steps * 0.5), half * 0.85, _tone(FRAILEJON_DEAD, 0.15), sides=10, squash=1.4)
        _skirt(_Leaning(plant, lean), rng, 0.03, trunk + 0.02, half, FRAILEJON_DEAD, max(0.2, across * 0.25), z0=-half, rows=0.04, ragged=0.35)
    count = shape.get("leaves", 70)
    long = across * 0.55
    for k in range(7):   # the shaded heart of the rosette, so what shows between the leaves is leaf, not sky
        plant.disc(-across * 0.6 + 1e-4 * k, top[:2] + np.array([rng.normal(0.0, across * 0.05), across * (0.04 + 0.02 * k)]), across * rng.uniform(0.13, 0.18), _tone(FRAILEJON_LEAF, rng.uniform(0.05, 0.2)), sides=11, squash=1.2)
    for k in range(count):
        u = (k + 0.5) / count
        turn = k * 2.39996 + rng.normal(0.0, 0.1)
        dying = u > 0.84
        tip_over = 0.05 + u ** 1.25 * shape.get("open", 1.7) + (rng.uniform(1.4, 2.0) if dying else 0.0)
        heading = _level(turn)
        first = UP * np.cos(tip_over * 0.75) + heading * np.sin(tip_over * 0.75)
        last = UP * np.cos(tip_over * 1.05) + heading * np.sin(tip_over * 1.05)
        colours = FRAILEJON_DEAD if dying else FRAILEJON_LEAF
        size = long * rng.uniform(0.8, 1.1) * (0.7 + 0.3 * u ** 0.4) * (0.75 if dying else 1.0)
        _soft_leaf(plant, rng, top + heading * 0.02 * across, first, last, size, size * rng.uniform(0.12, 0.17) * (0.6 if dying else 1.0), colours, z_bias=-0.3 if dying else 0.0)
    flowers = shape.get("flowers", 0)
    for f in range(flowers):
        turn = rng.uniform(0.0, 2.0 * np.pi)
        heading = _level(turn)
        tall = shape.get("stalk", 0.6) * rng.uniform(0.7, 1.15)
        tip_over = rng.uniform(0.25, 0.7)
        way = UP * np.cos(tip_over) + heading * np.sin(tip_over)
        foot = top + heading * across * 0.12 + UP * 0.05
        bend = way * tall * 0.55 + UP * tall * 0.1
        end = foot + way * tall * 0.4 + UP * tall * 0.6
        z = float(end[2]) + 0.05
        stalk_colour = _tone(FRAILEJON_LEAF, 0.45 + 0.3 * heading[2])
        plant.line(z, [foot[:2], (foot + bend)[:2], end[:2]], 0.012, stalk_colour)
        for h in range(int(rng.integers(2, 6))):   # a loose head of daisies on short branches
            side = end[:2] + np.array([rng.normal(0.0, 0.07), rng.uniform(-0.1, 0.04)])
            plant.line(z + 1e-4, [end[:2] - np.array([0.0, 0.05]), side], 0.007, stalk_colour)
            face = rng.uniform(0.35, 1.0)
            plant.disc(z + 2e-4 + 1e-5 * h, side, 0.035 * rng.uniform(0.85, 1.15), np.array((236, 196, 40)) * rng.uniform(0.9, 1.05), sides=10, squash=face)
            plant.disc(z + 3e-4 + 1e-5 * h, side, 0.012, (170, 110, 30), sides=7, squash=face)


class _Leaning:
    """A plant seen through a lean: a point's x is pushed over by how high it is, so a column drawn upright
    leans with its trunk."""

    def __init__(self, plant: Plant, lean: float):
        self.plant, self.slope = plant, np.tan(lean)

    def _bend(self, points):
        points = np.array(points, np.float64)
        points[:, 0] += points[:, 1] * self.slope
        return points

    def polygon(self, z, points, colour):
        self.plant.polygon(z, self._bend(points), colour)

    def line(self, z, points, width, colour):
        self.plant.line(z, self._bend(points), width, colour)


PUYAS = [
    {"stem": 1.0, "across": 2.6, "leaves": 420},
    {"stem": 0.25, "across": 2.0, "leaves": 340, "dying": 0.78},
    {"stem": 1.5, "across": 2.7, "leaves": 400, "spike": 6.0, "dying": 0.62},
    {"stem": 1.3, "across": 2.5, "leaves": 320, "spike": 5.6, "dead": 1},
    {"stem": 1.9, "across": 3.0, "leaves": 460},
]

FRAILEJONES = [
    {"trunk": 1.2, "across": 1.1, "girth": 0.17, "leaves": 380},
    {"trunk": 0.4, "across": 1.0, "girth": 0.15, "leaves": 340, "flowers": 8, "stalk": 0.6},
    {"trunk": 2.2, "across": 1.15, "girth": 0.18, "leaves": 380, "flowers": 5, "stalk": 0.65, "lean": 0.06},
    {"trunk": 4.5, "across": 1.0, "girth": 0.17, "leaves": 320, "lean": -0.05},
    {"trunk": 1.6, "across": 1.2, "girth": 0.19, "leaves": 400, "flowers": 12, "stalk": 0.75},
]


PAINTERS = {
    "sa_palm_candelabra": {"grow": candelabra, "sway": 0.0, "lies": False},
    "sa_palm_sprawl": {"grow": sprawl, "sway": 0.0, "lies": False},
    "sa_palm_palm": {"grow": palm, "sway": 0.03, "lies": False},
    "sa_palm_rosette": {"grow": rosette, "sway": 0.004, "lies": False},
}

KINDS = {
    # ---- cacti ----
    "leucostele_cardon": ("sa_palm_candelabra", "T", 5, {"shapes": CARDONES, "skin": CARDON_SKIN, "spines": CARDON_SPINES, "bark": CARDON_BARK}),
    "copiapoa": ("sa_palm_sprawl", "S", 5, {"kind": "heads", "shapes": COPIAPOAS, "skin": COPIAPOA_SKIN, "spines": COPIAPOA_SPINES}),
    "stetsonia": ("sa_palm_candelabra", "W", 4, {"shapes": STETSONIAS, "skin": STETSONIA_SKIN, "spines": STETSONIA_SPINES, "bark": STETSONIA_BARK}),
    "mandacaru": ("sa_palm_candelabra", "W", 4, {"shapes": MANDACARUS, "skin": MANDACARU_SKIN, "spines": MANDACARU_SPINES, "bark": MANDACARU_BARK}),
    "xique_xique": ("sa_palm_sprawl", "M", 4, {"kind": "runners", "shapes": XIQUES, "skin": XIQUE_SKIN, "spines": XIQUE_SPINES}),
    "facheiro": ("sa_palm_candelabra", "M", 4, {"shapes": FACHEIROS, "skin": FACHEIRO_SKIN, "spines": FACHEIRO_SPINES, "bark": FACHEIRO_BARK}),
    # ---- palms ----
    # carandá (Copernicia alba) of the Pantanal and humid Chaco, and the palma llanera (C. tectorum) of the Llanos:
    # a slim grey trunk, the young ones clad in old leaf bases, under a small round head of stiff fans
    "caranda_palm": ("broadleaf_palm", "T", 5, na.each(_plain, dict(girth=0.26, taper=0.85, bark=PALM_GREY, rings=0.1, lean_by=0.03, wave=0.02, boot_colours=COPERNICIA_BOOT,
                                                               crown={"kind": "fan", "fronds": 26, "long": 2.1, "spread": 2.45, "fall": 0.9, "droop": 0.45, "colours": CARANDA, "skirt": [4, na.FROND_DEAD],
                                                                      "heart": 5, "stalk": 0.5, "ribs": 15, "open": 2.2}),
        dict(trunk=10, boots=0.25),
        dict(trunk=14, boots=0.0, girth=0.24),
        dict(trunk=5.5, boots=0.9, girth=0.3),
        dict(trunk=18, boots=0.0, girth=0.25, lean=0.05, rise=1.0),
        # palma llanera: shorter, its leaf bases kept higher up the trunk, its fans brighter
        dict(trunk=7.5, boots=0.6, girth=0.3, crown={"kind": "fan", "fronds": 30, "long": 2.4, "spread": 2.5, "fall": 0.9, "droop": 0.5, "colours": LLANERA, "skirt": [6, na.FROND_DEAD],
                                                      "heart": 6, "stalk": 0.5, "ribs": 17, "open": 2.4}))),
    # acurí (Attalea phalerata): a stout trunk clad in old leaf bases; huge stiff fronds rising and arching
    "acuri_palm": ("broadleaf_palm", "W", 4, na.each(_plain, dict(girth=0.5, taper=0.9, bark=ACURI_BOOT, rings=0.0, lean_by=0.03, wave=0.02, boots=1.0, boot_colours=ACURI_BOOT,
                                                             crown={"kind": "feather", "fronds": 22, "long": 7.0, "spread": 1.05, "fall": 0.65, "droop": 0.5, "colours": ACURI, "pairs": 70, "leaflet": 0.95,
                                                                    "hang": 0.18, "wide": 0.055, "ruffle": 0.85, "rib": (126, 136, 80)}),
        # a stout trunk shaggy with old leaf bases, and a shuttlecock of huge stiff fronds climbing steeply out
        # of its top and only arching over at their ends, their leaflets bristling every way along them
        dict(trunk=8),
        dict(trunk=1.0, crown={"long": 6.2, "fronds": 16, "spread": 1.0}),
        dict(trunk=11, girth=0.45, lean=0.06),
        dict(trunk=4.5, crown={"long": 7.4}))),
    # moriche/buriti (Mauritia flexuosa): a towering smooth grey column and a vast loose head of huge fans on
    # long stalks, the low ones hanging, dead ones dangling beneath, and great bunches of scaly red-brown fruit
    "moriche_palm": ("sa_palm_palm", "T", 4, na.each(_plain, dict(girth=0.5, taper=0.85, swell=0.25, bark=PALM_GREY, rings=0.3, lean_by=0.02, wave=0.015,
                                                             crown={"kind": "fan", "fronds": 15, "long": 6.4, "spread": 2.25, "fall": 0.7, "droop": 1.3, "colours": MORICHE, "skirt": [6, na.FROND_DEAD],
                                                                    "heart": 2, "stalk": 0.5, "ribs": 25, "open": 2.9, "fold": 0.9}),
        dict(trunk=26, bunches=[3, 2.2, MORICHE_FRUIT, 0.045]),
        dict(trunk=31, bunches=[5, 2.4, MORICHE_FRUIT, 0.045]),
        dict(trunk=20, girth=0.46, bunches=[4, 2.2, MORICHE_FRUIT, 0.045]),
        dict(trunk=34, lean=0.04))),
    # açaí (Euterpe oleracea): a clump of pencil-thin stems, each with a small crownshaft and a crown of
    # drooping feathery fronds; juçara (E. edulis), the same on a single stem
    "acai_palm": ("sa_palm_palm", "T", 4, na.each(_plain, dict(girth=0.15, taper=0.85, bark=ACAI_STEM, rings=0.12, lean_by=0.04, wave=0.03, splay=0.06, shaft=[1.3, 0.2, ACAI_SHAFT],
                                                          crown={"kind": "feather", "fronds": 11, "long": 3.0, "spread": 2.2, "fall": 0.8, "droop": 1.4, "colours": ACAI, "pairs": 40, "leaflet": 0.75,
                                                                 "hang": 0.95, "wide": 0.028, "ruffle": 0.2, "rib": (110, 130, 60), "stalk": 0.1}),
        dict(trunk=15, clump=[7, 1.0, 0.25]),
        dict(trunk=20, clump=[10, 1.4, 0.2], bunches=[2, 0.9, ACAI_FRUIT, 0.018]),
        dict(trunk=12, clump=[4, 0.7, 0.35]),
        dict(trunk=17, girth=0.17, lean=0.03, bunches=[2, 0.9, ACAI_FRUIT, 0.018]))),
    # wax palm (Ceroxylon quindiuense): the tallest palm there is, a pale waxy column banded with dark leaf-scar
    # rings, and a small round head of fronds dark above and silver-grey beneath, their leaflets hanging so the
    # silver shows
    "wax_palm": ("sa_palm_palm", "T", 4, na.each(_plain, dict(girth=0.46, taper=0.82, swell=0.2, bark=WAX_TRUNK, rings=0.0, lean_by=0.012, wave=0.01, scars=[0.7, 0.12, (128, 128, 120)],
                                                           crown={"kind": "feather", "fronds": 22, "long": 5.6, "spread": 1.9, "fall": 0.8, "droop": 1.0, "colours": WAX, "pairs": 50, "leaflet": 0.8,
                                                                  "hang": 0.85, "wide": 0.05, "ruffle": 0.5, "skirt": [2, WAX_DEAD], "rib": (176, 180, 164)}),
        dict(trunk=45),
        dict(trunk=52, girth=0.5),
        dict(trunk=36, girth=0.42, lean=0.03, rise=1.0),
        dict(trunk=58, girth=0.52))),
    # ---- the giant rosettes ----
    "puya_raimondii": ("sa_palm_rosette", "T", 5, {"kind": "puya", "shapes": PUYAS}),
    "frailejon": ("sa_palm_rosette", "M", 5, {"kind": "frailejon", "shapes": FRAILEJONES}),
}
