"""Oceania's own shrubs (oc_shrubs): the wild gorse of New Zealand's rough pasture, the subalpine inaka
(Dracophyllum) and snow tōtara, harakeke (New Zealand flax), the beach naupaka (Scaevola) of every Pacific
foreshore, New Caledonia's maquis on the ultramafic soils, and the qato fern (Dicranopteris) thickets of Fiji's
talasiga.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings); a kind's `looks` are one set of changes to its settings for each picture, taken in turn
by the picture's number (as in na_ground.py).

Painters reused: na_ground's "shrub" (wood.py's shrubs alone or in a thicket, with na_ground's blooms) for
gorse, naupaka and maquis; na_ground's "mat" for the snow tōtara's low mat; plants.py's "rosette" (a stem that
branches into arms, a crown of strap leaves at each end) for the inaka; forms.py's "thicket" (arching canes with
leaves along them) for the qato fern. One painter is this module's own:
  "oc_flax" harakeke: fans of stiff, keeled sword leaves rising from the ground, two to three metres long, the
     old ones flopping over at the tip and splitting, each fan's leaves overlapping at the foot; and in summer
     tall dark flower stalks standing well above them, branched near the top, with dull red flowers or the
     black twisted seed pods after.

Sizes are real, in metres, from Muse's reviewed table (muse-bridge/reviewed/2026-12-10-oceania-plants-side-on-v2):
gorse 3 m (measured wild New Zealand stands 3-4 m; Europe's gorse is drawn at its own 2 m, so New Zealand's is a
kind of its own, gorse_scrub); Dracophyllum longifolium 1.5 m in its wild subalpine form; snow tōtara 0.5 m tall
and up to 3 m across (the second critic's correction from 1 m); Scaevola taccada 2 m; qato fern 1.5 m (the
critic's estimate for an open-ground thicket). Not in the table, so my own judgement: harakeke leaves 1-3 m,
flower stalks to 4 m (common knowledge of the plant; the research has no row for it); New Caledonia's maquis 1-2 m
(the research describes it but gives no species heights: "a continuous low, hard-leaved shrub canopy, mostly
below tree height"). Colours are judged from photographs."""
import numpy as np

import eu_shrubs
import na_ground as ng
from paint import Plant

_tones, _look, _ribbon = ng._tones, ng._look, ng._ribbon


# ---- the oc_flax painter ----

def flax(rng: np.random.Generator, spec: dict) -> Plant:
    """Harakeke (see the top of this file). `fans` [fewest, most] fans of `leaves` [fewest, most] sword leaves,
    `long` metres at most, `wide` metres across, in `colours`, with a `margin` colour along their edges; `split`
    the share of old leaves with ragged split tips; `stalks` [fewest, most] flower stalks `tall` metres high in
    `stalk` colours, carrying `flowers` [colour, how many to a stalk] or black seed `pods`."""
    s = _look(spec)
    plant = Plant()
    across = s.get("across", 0.6)
    fewest, most = s["fans"]
    for f in range(int(rng.integers(fewest, most + 1))):
        fx = rng.normal(0.0, across * 0.35)
        fz = rng.uniform(-1.0, 1.0) * across * 0.4
        face = rng.uniform(0.0, np.pi)   # the fan's flat face turned this way: side on it spreads, end on it is narrow
        spread = 0.15 + 0.85 * abs(np.cos(face))
        count = int(rng.integers(s["leaves"][0], s["leaves"][1] + 1))
        for k in range(count):
            u = (k + 0.5) / count - 0.5
            lean = u * 1.3 * spread + rng.normal(0.0, 0.08) + s.get("tilt", 0.0)
            age = abs(u) * 2.0
            long = s["long"] * rng.uniform(0.6, 1.0) * (1.0 - 0.35 * age)
            flop = np.sign(lean if lean != 0 else 1.0) * (0.15 + 1.4 * age ** 1.5 * rng.uniform(0.5, 1.2)) * s.get("flop", 1.0)
            lit = float(np.clip(0.55 - 0.3 * lean + 0.2 * fz / max(across, 1e-3) + rng.normal(0.0, 0.1), 0.0, 1.0))
            z = fz + 1e-3 * k + 1e-2 * f
            colours = s["colours"] if rng.uniform() > s.get("yellow", 0.0) else s.get("old", s["colours"])
            low, high = _tones(colours, lit * 0.45), _tones(colours, 0.35 + lit * 0.65)
            spine, angle = _ribbon(plant, z, (fx + u * 0.05, -0.3 * fz), lean, long, flop, s["wide"], low, high, pieces=8, outline="strap", power=2.2, rib=np.array(s["margin"]) * (0.7 + 0.4 * lit))
            if age > 0.5 and rng.uniform() < s.get("split", 0.3):   # an old leaf's tip split into ragged threads
                tip, way = spine[-1], float(angle[-1])
                for j in range(3):
                    _ribbon(plant, z + 1e-5, tip, way + rng.normal(0.0, 0.25), long * rng.uniform(0.06, 0.14), np.sign(way) * 0.4, s["wide"] * 0.2, low, high * 0.9, pieces=2)
    fewest, most = s.get("stalks", (0, 0))
    for _ in range(int(rng.integers(fewest, most + 1))):
        x = rng.normal(0.0, across * 0.25)
        z = rng.uniform(-0.5, 0.6) * across
        tall = s["tall"] * rng.uniform(0.75, 1.05)
        lean = rng.normal(0.0, 0.06)
        dark, light = (np.array(c, np.float64) for c in s["stalk"])
        spine, angle = _ribbon(plant, z + 0.3, (x, -0.3 * z), lean, tall, rng.normal(0.0, 0.1), max(0.02, tall * 0.008), dark, light, pieces=8, outline="stem")
        for b in range(int(rng.integers(6, 11))):   # short side branches up the top half, each holding flowers or pods
            t = 0.5 + 0.5 * (b + rng.uniform(0.0, 1.0)) / 10.0
            at, way = ng._along(spine, angle, t)
            side = 1.0 if b % 2 else -1.0
            twig, twig_way = _ribbon(plant, z + 0.3 + 1e-4 * b, at, way + side * rng.uniform(0.5, 0.9), tall * 0.07 * rng.uniform(0.7, 1.2), -side * 0.3, 0.012, dark, light, pieces=2, outline="stem")
            if s.get("pods"):
                for p in range(3):
                    q = twig[-1] + np.array([rng.normal(0.0, 0.03), rng.uniform(-0.02, 0.08)])
                    _ribbon(plant, z + 0.31 + 1e-5 * p, q, side * rng.uniform(0.1, 0.5), rng.uniform(0.07, 0.11), rng.normal(0.0, 0.3), 0.018, (20, 18, 16), (60, 52, 44), pieces=2, outline="lance")
            else:
                colour = np.array(s["flowers"], np.float64)
                for p in range(4):
                    q = twig[-1] + rng.normal(0.0, 0.025, 2)
                    _ribbon(plant, z + 0.31 + 1e-5 * p, q, side * rng.uniform(0.2, 0.9) - 0.4 * side, rng.uniform(0.04, 0.06), side * 0.4, 0.014, colour * 0.7, colour * rng.uniform(0.95, 1.15), pieces=2, outline="lance")
    return plant


PAINTERS = {"oc_flax": {"grow": flax, "sway": 0.03, "lies": False}}

# ---- colours ----
FLAX = [(22, 42, 26), (58, 90, 52), (120, 148, 96)]
FLAX_OLD = [(70, 64, 38), (126, 116, 70), (178, 168, 112)]
FLAX_MARGIN = (156, 84, 48)
NAUPAKA = [(30, 70, 28), (82, 136, 56), (162, 206, 110)]
MAQUIS_GREY = [(48, 58, 44), (104, 116, 90), (168, 176, 146)]
MAQUIS_DARK = [(20, 36, 22), (52, 76, 44), (112, 134, 86)]
MAQUIS_BRONZE = [(60, 52, 32), (118, 104, 66), (176, 164, 116)]
MAQUIS_WOOD = {"colours": [(60, 46, 38), (106, 88, 72), (150, 132, 112)]}
INAKA = [(48, 50, 28), (102, 104, 60), (170, 168, 110)]
INAKA_BARK = [(36, 30, 26), (76, 64, 54), (118, 104, 90)]
SNOW_TOTARA = {"kind": "needle", "colours": [(24, 36, 20), (62, 82, 44), (126, 144, 86)], "size": 0.012, "count": 1300, "dots": [0.012, (200, 40, 40), 0.008]}
SNOW_TOTARA_BRONZE = {**SNOW_TOTARA, "colours": [(50, 44, 24), (104, 96, 54), (164, 156, 100)]}
QATO = [(40, 74, 22), (104, 146, 46), (184, 214, 104)]
QATO_CANE = [(70, 54, 40), (120, 98, 72), (164, 142, 110)]

# Europe's gorse, as it grows wild on New Zealand's rough pasture: taller, 3 m (the measured stands)
_GORSE = eu_shrubs.KINDS["gorse"][3]
GORSE_NZ = {**_GORSE, "bush": {**_GORSE["bush"], "height": 3.0, "count": 22000},
            "looks": [{**look, "bush": {**look["bush"], "height": look["bush"]["height"] * 3.0 / 1.9}} if "bush" in look and "height" in look["bush"] else look for look in _GORSE["looks"]]}

KINDS = {
    # gorse: dense spiny dark thickets on cleared and rough pasture, a blaze of yellow in spring
    "gorse_scrub": ("shrub", "M", 5, GORSE_NZ),
    # beach naupaka (Scaevola taccada): a low sprawling mound on the dune and foreshore, its fleshy bright leaves
    # in rosettes at the shoot tips, white half-flowers among them
    "naupaka": ("shrub", "M", 5, {
        "bushes": (3, 5), "across": 1.4, "deep": 0.6, "ends": 0.5, "vary": 0.35,
        "bush": {"height": 2.0, "wide": 0.75, "leaves": NAUPAKA, "stems": 7, "count": 6000, "leaf_long": 0.17, "shape": "oval", "habit": "up", "outline": "dome",
                 "flowers": (0.04, (246, 244, 236)), "leaf": {"wide": 0.07}, "gnarl": 0.35, "dense": 1.6, "up": 0.0, "lean": 0.2},
        "looks": [
            {},
            {"bushes": (2, 3), "across": 1.0, "bush": {"height": 1.6}},
            {"bushes": (4, 6), "across": 2.0, "bush": {"height": 1.4, "wide": 0.9}},
            {"bush": {"height": 2.2, "flowers": (0.08, (246, 244, 236))}},
            {"bushes": (1, 2), "across": 0.6, "bush": {"height": 1.2, "wide": 0.9}},
        ]}),
    # New Caledonia's maquis: a dense, continuous scrub of stiff hard-leaved shrubs on red ultramafic soil, grey-
    # green, dark and bronze bushes together, flecked with red and yellow flowers
    "maquis": ("shrub", "M", 5, {
        "bushes": (6, 9), "across": 1.6, "deep": 0.7, "ends": 0.4, "vary": 0.45,
        "bush": {"height": 1.6, "wide": 0.45, "leaves": MAQUIS_GREY, "wood": MAQUIS_WOOD, "stems": 5, "count": 5000, "leaf_long": 0.07, "shape": "lance", "habit": "up", "outline": "round",
                 "flowers": (0.03, (214, 60, 50)), "gnarl": 0.4, "dense": 1.4},
        "looks": [
            {},
            {"bush": {"leaves": MAQUIS_DARK, "height": 1.9, "flowers": (0.03, (240, 210, 60))}},
            {"bush": {"leaves": MAQUIS_BRONZE, "height": 1.2}, "bushes": (7, 10)},
            {"bush": {"height": 2.2, "wide": 0.4, "flowers": (0.05, (236, 230, 214))}, "bushes": (4, 6)},
            {"bush": {"leaves": MAQUIS_DARK, "height": 1.0, "wide": 0.6}, "bushes": (5, 8), "across": 1.2},
        ]}),
    # inaka (Dracophyllum longifolium), at and above the treeline: a little grass-tree of a shrub, a few crooked
    # branches each ending in a tuft of long narrow bronze-green leaves
    "inaka": ("rosette", "S", 4, {"trunk": 0.9, "girth": 0.07, "bark": INAKA_BARK, "lean": 0.12, "bend": 0.1, "arms": 6,
                                  "crown": {"fronds": 150, "long": 0.42, "kind": "strap", "colours": INAKA, "spread": 2.1, "droop": 0.7, "wide": 0.012}}),
    # snow tōtara (Podocarpus nivalis): a low mat of stiff dark needles hugging the ground at the treeline edge,
    # bronze in the cold, red fruit in autumn
    "snow_totara": ("mat", "S", 5, {
        "wide": 2.4, "height": 0.4, "deep": 0.5, "lumps": (4, 6), "dense": 1.6, "mixed": 0.1, "runners": 20, "covers": [SNOW_TOTARA, SNOW_TOTARA],
        "looks": [
            {},
            {"wide": 3.0, "height": 0.5, "lumps": (5, 7), "covers": [SNOW_TOTARA, SNOW_TOTARA_BRONZE]},
            {"wide": 1.4, "height": 0.3, "covers": [SNOW_TOTARA_BRONZE]},
            {"wide": 2.8, "height": 0.45, "covers": [SNOW_TOTARA, {**SNOW_TOTARA, "dots": [0.04, (210, 40, 40), 0.008]}]},
            {"wide": 2.0, "height": 0.35, "lumps": (3, 4)},
        ]}),
    # harakeke (New Zealand flax): see flax above; swamps, stream banks, coast and farm boundaries
    "harakeke": ("oc_flax", "M", 5, {
        "fans": (5, 8), "leaves": (5, 8), "long": 2.4, "wide": 0.09, "across": 0.9, "colours": FLAX, "old": FLAX_OLD, "yellow": 0.12, "margin": FLAX_MARGIN, "split": 0.4,
        "stalks": (2, 5), "tall": 3.8, "stalk": [(36, 26, 22), (92, 66, 50)], "flowers": (150, 40, 34),
        "looks": [
            {},
            {"stalks": (3, 6), "pods": True, "flowers": None},
            {"stalks": (0, 0), "fans": (6, 9)},
            {"long": 1.8, "fans": (3, 5), "stalks": (1, 3), "tall": 3.0},
            {"long": 2.8, "fans": (7, 10), "across": 1.2, "stalks": (3, 5), "tall": 4.2, "pods": True},
        ]}),
    # qato (Dicranopteris linearis): tangled light-green fern thickets on burnt talasiga slopes, the wiry fronds
    # forking again and again and sprawling over one another
    "qato_fern": ("thicket", "M", 4, {"height": 2.2, "wide": 0.85, "canes": 110, "cane": QATO_CANE, "cane_wide": 0.012,
                                      "leaves": {"count": 60, "size": 0.08, "spread": 0.14, "colours": QATO, "odd": (0.06, (150, 120, 70))}}),
}
