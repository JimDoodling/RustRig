"""The grasses, shrubs, low plants, crops and roadside things of Africa: the Sahara's desert panicum and
Cornulaca scrub; the Sahel's cram-cram grass and Boscia bushes; the Guinea savanna's gamba grass and the
elephant grass of damp fallows; East Africa's red oat grass and the myrrh bush of the dry Horn; the Namib's
dune grass and nara; the Karoo's dwarf shrubs and driedoring; the fynbos's king protea, heaths and Cape reeds;
papyrus swamp; the village crops cassava, sorghum and pearl millet; the Sahel's mud granaries and the
oil-drum and cairn markers of the desert pistes.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). As in na_ground.py, a kind's `looks` are one set of changes to its settings for each
picture, taken in turn by the picture's number, so its pictures differ in size, age and season.

Painters reused: na_ground's "grass" (desert_panicum, sahel_grass, gamba_grass, elephant_grass,
red_oat_grass, dune_grass, restio: the restio's papery brown sheaths are its culm "leaves" in the dead
colour) and "shrub" (cornulaca, karoo_bush, rhigozum, boscia_shrub, fynbos_heath, with its "bells" for the Erica's tube
flowers); sa_trees' "sa_tree_broadleaf" with its
papery "peel" (commiphora); sa_ground's cairn inside road_marker. This module's own painters, all named
"af_ground_...":
  af_ground_nara     the nara: a sand hummock the plant has built, covered in a tangle of leafless, zigzag,
                     grooved green stems with paired thorns, and round spiny melons lying in it
  af_ground_protea   a protea bush (na_ground's woody shrub) with its flower heads: the king protea's great
                     bowl of pointed pink bracts round a silvery dome, or a waboom's smaller cream cups
  af_ground_papyrus  a papyrus stand: smooth three-sided stems, each topped by a mop of fine drooping rays
  af_ground_cassava  cassava plants: thin knobbly grey stems forking near the top, hand-shaped leaves of
                     five to seven narrow lobes on long red stalks, bare below
  af_ground_cereal   a few plants of a sorghum or pearl millet field: jointed stalks, long arching leaves,
                     and on top a compact or loose sorghum panicle, or millet's long candle spike
  af_ground_granary  a Sahel granary or round hut as a lit solid (solid.py, jp_ground's _Build): mud walls
                     on stones, a conical straw roof
  af_ground_marker   a piste marker: an oil drum painted in faded bands, or sa_ground's cairn with a stick

Sizes are real, in metres. From the reviewed research table (muse-bridge/reviewed/2026-12-10-africa-plants-
side-on-v2.csv with the 2026-12-10 critic notes): gamba grass 3 m (to 4), elephant grass 4 m (3-4, to 7),
cassava 3 m, sorghum 3.5 m (Guinea-race landraces 2.9-4.1 m, ICRISAT), pearl millet 3 m (Sahel landraces;
the table's own judgement), Boscia senegalensis 2 m (usually 1-2 m, to 4), king protea up to 2 m (most about
1 m, SANBI). From the brief and my own knowledge (the table gives no height): Panicum turgidum 0.6-1 m,
Cornulaca 0.3-0.8 m, Cenchrus biflorus 0.3-0.6 m, Themeda 0.6-1 m, Stipagrostis sabulicola 0.5-1.5 m, nara
hummocks 1-1.5 m high and 3-8 m across with melons 12-15 cm, Pentzia 0.3-0.6 m, Rhigozum trichotomum 1-1.5 m,
Commiphora 2-5 m (C. africana usually 3-4 m), Erica 0.5-1.5 m, Elegia 1-2 m, papyrus 3-5 m with umbels
0.3-0.6 m across, granaries 1.5-3 m and a round hut 3.5-4.5 m to its roof's point, a 200-litre drum 0.88 m by
0.58 m. My own judgement: leaf sizes, stem counts and thicknesses, the head sizes (king protea heads 0.2-0.3
m, sorghum panicles 0.2-0.35 m, millet spikes 0.3-0.6 m), and all colours (matched by eye to what the
plants look like in photographs: dark, middle, sunlit). Rhigozum trichotomum's flowers are drawn white, as
the research table (SANBI) says, not yellow."""
import numpy as np

import jp_ground as jg
import mounds
import na_ground as ng
import plants
import sa_ground
import stone
from na_broadleaf import each, leafy
from paint import Plant
from solid import Solid, cloud, dabs, material, mix, noise, ramp, turned
from stone import _rgb
from wood import SKY, SUN

_ribbon, _along, _way, _tones, _far, _look = ng._ribbon, ng._along, ng._way, ng._tones, ng._far, ng._look


# ---- colours: dark, middle, sunlit ----
PANICUM = [(52, 72, 66), (108, 136, 124), (172, 194, 176)]
PANICUM_DRY = [(110, 104, 80), (170, 162, 128), (216, 210, 176)]
CRAM_GREEN = [(40, 70, 32), (92, 128, 56), (162, 188, 98)]
CRAM_STRAW = [(128, 106, 60), (190, 166, 104), (234, 214, 156)]
GAMBA_GREEN = [(36, 64, 32), (86, 124, 58), (156, 182, 100)]
GAMBA_GOLD = [(124, 94, 46), (190, 154, 82), (236, 206, 136)]
NAPIER = [(22, 52, 22), (60, 106, 44), (136, 172, 86)]
NAPIER_DRY = [(116, 104, 72), (176, 164, 120), (220, 210, 172)]
THEMEDA_RED = [(98, 72, 46), (158, 124, 84), (206, 176, 128)]  # tawny straw with a rust cast, not red: the plains read gold-brown from a distance
THEMEDA_GOLD = [(122, 92, 48), (186, 150, 86), (232, 202, 136)]
THEMEDA_GREEN = [(40, 66, 34), (92, 126, 62), (164, 186, 110)]
DUNE_GRASS = [(112, 108, 88), (178, 172, 146), (230, 226, 204)]
CORNULACA = [(70, 84, 72), (128, 144, 124), (188, 200, 178)]
CORNULACA_DRY = [(110, 104, 82), (166, 158, 124), (212, 206, 172)]
KAROO = [(64, 70, 58), (122, 130, 110), (182, 186, 160)]
KAROO_WOOD = {"colours": [(50, 44, 38), (96, 88, 78), (142, 134, 120)]}
RHIGOZUM_LEAF = [(52, 66, 44), (104, 122, 84), (164, 178, 132)]
RHIGOZUM_WOOD = {"colours": [(84, 82, 78), (150, 148, 142), (212, 210, 202)], "marks": ("streak", [(120, 118, 112), (196, 194, 186)], 0.8)}
BOSCIA = [(36, 50, 40), (92, 112, 90), (158, 172, 144)]
BOSCIA_WOOD = {"colours": [(70, 66, 60), (124, 120, 110), (176, 172, 160)]}
HEATH = [(22, 40, 22), (58, 86, 46), (122, 150, 84)]
HEATH_WOOD = {"colours": [(56, 40, 32), (100, 78, 62), (146, 122, 100)]}
PROTEA_LEAF = [(24, 42, 32), (62, 90, 66), (124, 150, 116)]
WABOOM_LEAF = [(52, 66, 70), (112, 132, 132), (178, 194, 188)]
PROTEA_WOOD = {"colours": [(70, 34, 30), (130, 66, 54), (178, 108, 90)]}
WABOOM_WOOD = {"colours": [(50, 44, 40), (98, 88, 80), (146, 136, 124)], "marks": ("fleck", [(36, 32, 30), (120, 110, 100)], 0.8)}
RESTIO = [(46, 62, 34), (100, 118, 66), (164, 172, 110)]
RESTIO_BRONZE = [(88, 76, 42), (146, 128, 74), (198, 180, 120)]
# Commiphora: grey-green to bronze bark that peels in thin papery flakes from a green under-bark
COMMIPHORA_BARK = {"colours": [(78, 84, 70), (138, 142, 120), (190, 192, 170)], "marks": ("patch", [(160, 150, 120), (110, 124, 90), (186, 170, 140), (128, 118, 96)], 1.0)}
COMMIPHORA_PEEL = [(198, 182, 150), (168, 150, 120), (214, 204, 178), (140, 126, 100)]
COMMIPHORA_LEAF = [(36, 54, 28), (92, 120, 62), (162, 182, 108)]

# ---- grasses (na_ground's "grass") ----

PANICUM_CULMS = {"count": 120, "height": 0.85, "least": 0.45, "splay": 0.8, "lean": 0.1, "bend": 0.1, "wide": 0.008, "colours": [(78, 102, 88), (164, 186, 164)],
                 "leaves": [9, 0.12, 0.007, 0.8, 0.3, 0.95], "power": 1.3,
                 "head": {"kind": "panicle", "colour": (176, 170, 136), "long": 0.1, "wide": 0.006, "branches": 6, "open": 0.4, "spikelets": 2, "share": 0.5}}

CRAM_CULMS = {"count": 14, "height": 0.42, "least": 0.6, "splay": 0.7, "lean": 0.15, "bend": 0.2, "wide": 0.003, "colours": [(150, 128, 80), (214, 194, 140)],
              "leaves": [2, 0.08, 0.004, 0.6, 0.6, 0.6],
              "head": {"kind": "spike", "colour": (176, 140, 92), "long": 0.07, "wide": 0.011, "awns": 22, "share": 0.95}}

GAMBA_CULMS = {"count": 26, "height": 2.9, "least": 0.7, "splay": 0.35, "lean": 0.08, "bend": 0.15, "nod": 0.2, "wide": 0.009, "colours": [(120, 104, 64), (196, 174, 116)],
               "leaves": [5, 0.45, 0.012, 0.55, 1.0, 0.8],
               "head": {"kind": "panicle", "colour": (190, 160, 112), "long": 0.5, "wide": 0.012, "branches": 16, "open": 0.35, "spikelets": 4, "share": 0.95}}

NAPIER_CULMS = {"count": 26, "height": 3.8, "least": 0.6, "splay": 0.35, "lean": 0.06, "bend": 0.12, "nod": 0.12, "wide": 0.024, "colours": [(70, 96, 50), (150, 170, 100)],
                "leaves": [11, 0.95, 0.035, 0.6, 1.5, 0.95], "leaf_outline": "lance", "power": 1.4,
                "head": {"kind": "club", "colour": (176, 150, 86), "long": 0.22, "wide": 0.03, "share": 0.4}}

THEMEDA_CULMS = {"count": 40, "height": 0.85, "least": 0.6, "splay": 0.6, "lean": 0.12, "bend": 0.3, "nod": 0.5, "wide": 0.0045, "colours": [(132, 96, 60), (190, 150, 100)],
                 "leaves": [3, 0.1, 0.006, 0.7, 0.8, 0.9],
                 "head": {"kind": "saw", "colour": (156, 112, 70), "long": 0.045, "wide": 0.006, "tiers": 4, "share": 0.75}}

DUNE_CULMS = {"count": 30, "height": 1.2, "least": 0.6, "splay": 0.6, "lean": 0.1, "bend": 0.15, "nod": 0.4, "wide": 0.004, "colours": [(170, 164, 136), (226, 222, 200)],
              "head": {"kind": "fluff", "colour": (210, 204, 180), "fluff": (246, 244, 236), "long": 0.07, "wide": 0.007, "count": 7, "share": 0.9}}

RESTIO_CULMS = {"count": 190, "height": 1.6, "least": 0.5, "splay": 0.4, "lean": 0.08, "bend": 0.12, "nod": 0.15, "wide": 0.0055, "colours": [(56, 74, 40), (124, 140, 80)],
                "leaves": [6, 0.05, 0.012, 0.12, 0.05, 0.95], "leaf_outline": "lance",
                "head": {"kind": "cord", "colour": (116, 80, 48), "long": 0.09, "wide": 0.012, "branches": 4, "share": 0.6}}


# ---- nara ----

def nara(rng: np.random.Generator, spec: dict) -> Plant:
    """The nara (Acanthosicyos horridus): a hummock of sand `wide` metres across that the plant has caught
    and grown up through, `height` high to the top of its tangle. The top and shoulders are a dense mat of
    leafless, grooved green stems running every way in short zigzags, a pair of straight pale thorns at
    every joint; sand shows on the lower flanks and between the outlying runners. `melons` [fewest, most]
    round spiny melons lie in the tangle, green or ripening yellow-orange."""
    s = _look(spec)
    plant = Plant()
    high = s["height"] * rng.uniform(0.9, 1.1)
    half = s["wide"] * 0.5 * rng.uniform(0.9, 1.1)
    deep = half * 0.5
    # the tangle's lumpy skyline: a few overlapping heaps, none the same height
    bumps = []
    lumps = int(rng.integers(*s.get("lumps", (5, 9))))
    for k in range(lumps):
        t = (k + rng.uniform(0.1, 0.9)) / lumps * 2.0 - 1.0
        bumps.append((t * half * 0.85 + rng.normal(0.0, 0.06) * half, half * rng.uniform(0.2, 0.45), high * rng.uniform(0.45, 1.0) * (1.0 - 0.35 * t * t), rng.uniform(0.8, 1.6)))
    # Jim, 2026-12-10, on a close look: "why does this look like it was cut out with a circle template?" and "this shape
    # can't be right". The skyline is no longer held under a half circle: heaps of every width and shape, lopsided (the
    # wind side long and low, the lee shorter), and a wobble along it, so no two naras share an outline
    lee = rng.choice([-1.0, 1.0])
    wobble = [(rng.uniform(1.5, 6.0), rng.uniform(0.0, 2.0 * np.pi), rng.uniform(0.04, 0.12)) for _ in range(3)]

    def top(x):
        x = np.asarray(x, np.float64)
        h = np.zeros_like(x)
        for c, r, b, sharp in bumps:
            h = np.maximum(h, b * np.clip(1.0 - ((x - c) / r) ** 2, 0.0, 1.0) ** sharp)
        u = x / half
        reach = np.where(u * lee > 0.0, 0.8, 0.96)   # shorter on the lee side; down to the sand inside the runners
        edge = np.clip(1.0 - np.abs(u / reach) ** 2.2, 0.0, 1.0) ** 0.6
        wob = 1.0 + sum(a * np.sin(f * u * np.pi + ph) for f, ph, a in wobble)
        return np.minimum(h, high * edge) * wob

    def sand(x):   # the sand under it: a broad low hummock, a little lower than the tangle
        x = np.asarray(x, np.float64)
        return high * s.get("sand", 0.55) * np.clip(1.0 - (x / (half * 1.12)) ** 2, 0.0, 1.0) ** 0.8

    sand_c = [np.array(c, np.float64) for c in s.get("sand_colours", [(170, 132, 96), (214, 176, 128), (240, 214, 170)])]
    # The mound is the same sand the land is made of, so it is painted see-through: thin at its foot and
    # edges, where the ground's own sand and ripples show through it, and only its upper middle (mostly
    # behind the tangle) nearly solid. A solid mound of one fixed colour sat on the dunes like a cut-out.
    xs = np.linspace(-half * 1.12, half * 1.12, 60)
    ys = sand(xs) + rng.normal(0.0, 0.01, len(xs))
    ys[0] = ys[-1] = -0.02
    for band in range(6):   # nested hummocks, each narrower and starting higher than the last, more solid toward the middle and top,
        # so its foot is almost clear and it fades into the dune with no line where it meets the ground (Jim, 2026-12-10: "blend this transition")
        f = band / 6.0
        shrink = 1.0 - 0.55 * f
        bx = xs * shrink
        by = ys - high * 0.06 * f
        base = -0.02 + high * 0.09 * band
        tone = sand_c[1] + (sand_c[2] - sand_c[1]) * 0.5 * f
        _veil_above(plant, -deep - 1.0 + 1e-4 * band, bx, by, base, tone, 0.025 + 0.02 * band)
        # the sun on its left shoulder, shade on its right, as soft as the mound
        lit = bx < -half * 0.2 * shrink
        if lit.sum() > 2:
            _veil_above(plant, -deep - 1.0 + 1e-4 * band + 5e-5, bx[lit], by[lit], base, sand_c[2], 0.02 + 0.01 * band)
        dim = bx > half * 0.3 * shrink
        if dim.sum() > 2:
            _veil_above(plant, -deep - 1.0 + 1e-4 * band + 6e-5, bx[dim], by[dim], base, sand_c[0], 0.02 + 0.01 * band)
    # the tangle: dark depths first, then stems, the nearer and higher ones lighter
    dark, mid, bright = (np.array(c, np.float64) for c in s["colours"])
    xs = np.linspace(-half, half, 48)
    low = np.maximum(sand(xs) * 0.75, 0.0)
    body = np.maximum(top(xs) * 0.93, low)
    plant.polygon(-deep - 0.5, np.concatenate([np.stack([xs, body], axis=1), np.stack([xs, low], axis=1)[::-1]]), dark * 0.9)
    thorn = np.array(s.get("thorn", (214, 206, 170)), np.float64)
    count = int(s.get("stems", 1400) * half / 2.5)
    for n in range(count):
        x = rng.uniform(-1.0, 1.0) * half * 1.02
        ceiling = float(top(x))
        floor = float(sand(x)) * 0.7
        runner = ceiling <= floor + 0.05
        if runner:
            if rng.uniform() < 0.7:
                continue
            ceiling = floor + 0.06   # a runner out over the sand
        z = rng.uniform(-1.0, 1.0) * deep
        y = rng.uniform(floor, ceiling)
        out = np.sign(x) if abs(x) > 1e-3 else 1.0
        heading = out * np.pi * 0.5 + rng.normal(0.0, 0.25) if runner else rng.uniform(-1.6, 1.6) + 0.35 * out
        sprig = not runner and rng.uniform() < 0.12   # a few stems stand up out of the mat, so its skyline is ragged
        if sprig:
            y = ceiling * rng.uniform(0.85, 1.0)
            heading = rng.uniform(-0.6, 0.6)   # upward
        here = np.array([x, y - 0.3 * z * 0.2])
        near = (z + deep) / (2.0 * deep)
        height_share = np.clip(y / high, 0.0, 1.0)
        lit = np.clip(0.2 + 0.5 * height_share + 0.35 * near - 0.15 * x / half + rng.normal(0.0, 0.12), 0.0, 1.0)
        colour = _far(_tones(s["colours"], lit), 1.0 - near)
        if rng.uniform() < s.get("dead", 0.12):
            colour = np.array(s.get("dead_colour", (150, 134, 104)), np.float64) * (0.7 + 0.4 * lit)
        points = [here.copy()]
        for k in range(int(rng.integers(2, 4)) if not runner else int(rng.integers(3, 7))):   # short zigzag runs: a dense spiny mat, not long strands
            heading += rng.choice([-1.0, 1.0]) * rng.uniform(0.5, 1.0) * (0.5 if runner else 1.0)
            step = s.get("joint", 0.09) * rng.uniform(0.6, 1.3)
            nxt = points[-1] + _way(heading) * step
            cap = (ceiling if runner else float(top(nxt[0])) * (1.12 if not sprig else 1.4) + (0.06 if not sprig else 0.2))
            if nxt[1] > cap:
                nxt[1] = cap - rng.uniform(0.0, 0.04)
            nxt[1] = max(nxt[1], 0.01)
            points.append(nxt)
            for side in (-1.0, 1.0):   # the paired thorns at the joint, straight and pale
                way = heading + side * rng.uniform(0.6, 1.1)
                plant.line(z + 1e-5, [nxt, nxt + _way(way) * s.get("thorn_long", 0.022) * rng.uniform(0.7, 1.2)], 0.0035, _far(thorn * (0.7 + 0.35 * lit), 1.0 - near))
        plant.line(z, points, s.get("thick", 0.011) * rng.uniform(0.8, 1.2), colour)
        if rng.uniform() < 0.3:   # the groove's light edge
            plant.line(z + 2e-6, points, s.get("thick", 0.011) * 0.35, np.minimum(colour * 1.2 + 12.0, 255.0))
    # sand drifted back over the stems' feet along the front
    xs = np.linspace(-half * 1.12, half * 1.12, 50)
    front = sand(xs) * s.get("drift", 0.35) + rng.normal(0.0, 0.008, len(xs))
    front[0] = front[-1] = -0.02
    for band in range(3):   # see-through too, thickest in the middle and clear at its foot
        f = 1.0 - 0.3 * band
        _veil_above(plant, deep + 0.2 + 1e-4 * band, xs * f, front * (1.0 - 0.2 * band), -0.02 + float(front.max()) * 0.3 * band, sand_c[1] * 1.02, 0.08)
    # melons, mostly on the sunny upper side
    melons = s.get("melons")
    if melons:
        for k in range(int(rng.integers(melons[0], melons[1] + 1))):
            x = rng.uniform(-0.8, 0.8) * half
            y = float(top(x)) * rng.uniform(0.55, 0.95)
            r = s.get("melon", 0.07) * rng.uniform(0.8, 1.15)
            ripe = rng.uniform() < s.get("ripe", 0.4)
            base = np.array((206, 160, 60) if ripe else (118, 140, 66), np.float64)
            z = deep * rng.uniform(0.3, 0.9)
            plant.disc(z, (x, y), r, base * 0.7, sides=12)
            plant.disc(z + 1e-5, (x - r * 0.18, y + r * 0.18), r * 0.7, base, sides=12)
            plant.disc(z + 2e-5, (x - r * 0.32, y + r * 0.32), r * 0.3, np.minimum(base * 1.25 + 20, 255), sides=8)
            for j in range(14):   # its warty spines
                a = rng.uniform(0.0, 2.0 * np.pi)
                p = np.array([x, y]) + np.array([np.cos(a), np.sin(a)]) * r * rng.uniform(0.3, 0.95)
                plant.disc(z + 3e-5, p, r * 0.08, base * 0.6, sides=5)
    return plant


def _veil_above(plant: Plant, z: float, xs, ys, base: float, colour, solid: float) -> None:
    """A see-through veil over the part of the outline (xs, ys) that stands above `base` metres: stacked
    from ever higher bases, veils fade a mound out toward its foot."""
    xs = np.asarray(xs, np.float64)
    ys = np.asarray(ys, np.float64)
    above = ys > base
    if above.sum() < 3:
        return
    idx = np.flatnonzero(above)
    lo, hi = idx[0], idx[-1]
    top = np.stack([xs[lo:hi + 1], np.maximum(ys[lo:hi + 1], base)], axis=1)
    plant.veil(z, np.concatenate([[[xs[lo], base]], top, [[xs[hi], base]]]), colour, solid)


# ---- proteas ----

def _protea_head(plant, rng, z, at, size, s, lit):
    """A protea's flower head side on, `size` metres across. "king": a great open bowl of pointed pink bracts
    standing round a silvery-pink dome of florets; "cup": a waboom's or sugarbush's smaller cup of cream or
    pink bracts closed round a tuft of florets."""
    kind = s.get("head", "king")
    bract = [np.array(c, np.float64) for c in s["bracts"]]   # dark, middle, light
    at = np.asarray(at, np.float64)
    if kind == "king":
        open_ = s.get("open", 1.0) * rng.uniform(0.85, 1.1)
        # the back bracts: long, fanned wide, seen on their pale inner faces
        for k in range(14):
            way = (k / 13.0 - 0.5) * 2.0 * 1.15 * open_ + rng.normal(0.0, 0.06)
            long = size * rng.uniform(0.48, 0.6) * (1.0 - 0.15 * abs(way))
            tone = bract[1] + (bract[2] - bract[1]) * np.clip(lit * 0.8 + 0.2 - 0.2 * way, 0.0, 1.0)
            _ribbon(plant, z, at, way, long, -way * 0.25, size * 0.16, bract[0] * 0.9, tone * rng.normal(1.0, 0.04), pieces=4, outline="lance")
        # the dome of florets: silvery pink, furred, lit on the left
        dome = [np.array(c, np.float64) for c in s.get("dome", [(176, 140, 140), (226, 200, 196), (250, 238, 232)])]
        centre = at + np.array([0.0, size * 0.2])
        plant.disc(z + 1e-4, centre, size * 0.27, dome[0], sides=14, squash=0.85)
        plant.disc(z + 1.1e-4, centre + np.array([-size * 0.04, size * 0.04]), size * 0.21, dome[1], sides=12, squash=0.85)
        for j in range(30):
            a = rng.uniform(0.0, np.pi)
            p = centre + np.array([np.cos(a), np.sin(a) * 0.85]) * size * 0.25 * rng.uniform(0.2, 1.0)
            plant.disc(z + 1.2e-4, p, size * 0.025, dome[2] if p[0] < centre[0] else dome[1], sides=5)
        # the front bracts: shorter, more upright, their darker backs to the eye, cupping the dome's foot
        for k in range(8):
            way = (k / 7.0 - 0.5) * 2.0 * 0.75 * open_ + rng.normal(0.0, 0.06)
            long = size * rng.uniform(0.32, 0.42)
            tone = bract[0] + (bract[1] - bract[0]) * np.clip(lit * 0.9 + 0.1 - 0.3 * way, 0.0, 1.0)
            _ribbon(plant, z + 2e-4 + 1e-6 * k, at + np.array([0.0, -size * 0.03]), way, long, -way * 0.3, size * 0.13, bract[0] * 0.8, tone * rng.normal(1.0, 0.05), pieces=4, outline="lance")
    else:
        for k in range(11):
            way = (k / 10.0 - 0.5) * 2.0 * 0.45 + rng.normal(0.0, 0.05)
            long = size * rng.uniform(0.85, 1.05)
            tone = bract[1] + (bract[2] - bract[1]) * np.clip(lit - 0.3 * way, 0.0, 1.0)
            _ribbon(plant, z + 1e-6 * k, at, way, long, -way * 0.4, size * 0.3, bract[0], tone * rng.normal(1.0, 0.04), pieces=3, outline="oval")
        tuft = np.array(s.get("tuft", (240, 232, 200)), np.float64)
        for j in range(10):
            plant.line(z + 1e-4, [at + np.array([0.0, size * 0.6]), at + np.array([rng.normal(0.0, size * 0.15), size * rng.uniform(0.95, 1.2)])], size * 0.06, tuft * rng.uniform(0.85, 1.05))


def protea(rng: np.random.Generator, spec: dict) -> Plant:
    """A protea: na_ground's woody shrub (`bush`, as plants.bush is told; `bushes` of them along `across`)
    with `heads` [fewest, most] flower heads `size` metres across set on stout twig ends, most on the
    sunny outside of the bush and none deep in it, each on a short leafy stalk standing out of the leaves."""
    s = _look(spec)
    plant = Plant()
    fewest, most = s.get("bushes", (1, 1))
    count = int(rng.integers(fewest, most + 1))
    across = s.get("across", 0.0)
    xs = (np.arange(count) + rng.uniform(0.2, 0.8, count)) / count * 2.0 - 1.0 if count > 1 else np.zeros(1)
    for x in xs:
        told = dict(s["bush"])
        told["height"] = told["height"] * rng.uniform(0.8, 1.0)
        grown = ng._woody(plant, rng, plants.bush(**told), (x * across, rng.uniform(-0.1, 0.1)))
        nodes, ends, shade, shift = grown["nodes"], grown["ends"], grown["shade"], grown["shift"]
        pool = nodes[ends & (nodes[:, 1] > s.get("above", 0.35) * grown["height"])]
        if len(pool) == 0 or shade is None:
            continue
        light = shade.light(pool) * (0.4 + 0.6 * shade.facing(pool))
        light = np.clip(light / max(np.percentile(light, 95), 1e-6), 0.0, 1.0)
        out = (pool[:, 2] - shade.centre[2]) / shade.half[2]
        weight = (0.2 + light) * np.clip(out + 0.6, 0.05, 2.0)
        heads = int(rng.integers(s["heads"][0], s["heads"][1] + 1))
        picks = rng.choice(len(pool), size=min(heads, len(pool)), replace=False, p=weight / weight.sum())
        stalk = np.array(s.get("stalk", (110, 70, 54)), np.float64)
        for n in picks:
            base = pool[n, :2] + shift[:2]
            lift = s["size"] * rng.uniform(0.2, 0.6)
            top = base + np.array([rng.normal(0.0, 0.03), lift])
            z = pool[n, 2] + shift[2] + s["size"] * 1.5 + 1.0
            plant.line(z - 1e-4, [base, top], s["size"] * 0.08, stalk * (0.7 + 0.4 * light[n]))
            for side in (-1.0, 1.0):   # a leaf or two clasping the stalk under the head
                _ribbon(plant, z - 5e-5, base + (top - base) * 0.4, side * rng.uniform(0.5, 0.9), s.get("collar", 0.09) * rng.uniform(0.8, 1.2), side * 0.3, s.get("collar", 0.09) * 0.4,
                        _tones(s["bush"]["leaves"], 0.3), _tones(s["bush"]["leaves"], 0.5 + 0.4 * light[n]), pieces=3, outline="oval")
            _protea_head(plant, rng, z, top, s["size"] * rng.uniform(0.8, 1.15), s, float(light[n]))
    return plant


# ---- papyrus ----

def papyrus(rng: np.random.Generator, spec: dict) -> Plant:
    """A papyrus stand: `stems` [fewest, most] smooth, leafless, three-sided stems from the swamp, `height`
    metres, over `across` metres either side of the middle, fanning out a little; brown sheaths at their feet;
    on each a mop-head umbel `umbel` metres across of a hundred and more fine green rays, springing up and
    out from the stem's tip and arching over so the head is a loose ball, the outer rays drooping; in
    flower the ray tips carry small brown spikelets. Old stems lean and break, their heads gone brown."""
    s = _look(spec)
    plant = Plant()
    count = int(rng.integers(s["stems"][0], s["stems"][1] + 1))
    across, deep = s["across"], s.get("deep", 0.6)
    stem_c = [np.array(c, np.float64) for c in s["stem"]]
    dark, mid, bright = (np.array(c, np.float64) for c in s["colours"])
    for k in range(count):
        x = rng.uniform(-1.0, 1.0) * across
        z = rng.uniform(-1.0, 1.0) * deep
        tall = s["height"] * rng.uniform(0.55, 1.05) * (1.0 - 0.3 * (x / across) ** 2)
        lean = 0.12 * x / across + rng.normal(0.0, 0.05)
        old = rng.uniform() < s.get("old", 0.1)
        if old:
            lean += np.sign(lean) * rng.uniform(0.1, 0.3)
        near = (z + deep) / (2.0 * deep)
        lit = np.clip(0.45 + 0.35 * near + rng.normal(0.0, 0.1), 0.1, 1.0)
        thick = s.get("thick", 0.04) * rng.uniform(0.8, 1.15)
        colours = [np.array(s.get("old_stem", (150, 136, 90)), np.float64)] * 2 if old else stem_c
        spine, angle = _ribbon(plant, z, (x, -0.3 * z), lean, tall, rng.normal(0.0, 0.06) + 0.08 * np.sign(lean), thick, _far(colours[0] * (0.7 + 0.35 * lit), 1.0 - near),
                               _far(colours[1] * (0.75 + 0.3 * lit), 1.0 - near), pieces=8, outline="stem", power=1.4)
        # the lit edge of the three-sided stem, a pale line down its sunny side
        plant.line(z + 1e-5, spine[:-1] + np.array([-thick * 0.22, 0.0]), thick * 0.2, _far(np.minimum(colours[1] * (0.95 + 0.3 * lit) + 10, 255), 1.0 - near))
        plant.polygon(z + 2e-5, [(x - thick * 0.9, -0.3 * z - 0.02), (x + thick * 0.9, -0.3 * z - 0.02), (x + thick * 0.55, -0.3 * z + tall * 0.06), (x - thick * 0.45, -0.3 * z + tall * 0.08)],
                      _far(np.array((110, 74, 46)) * (0.7 + 0.3 * lit), 1.0 - near))
        tip, heading = spine[-1], float(angle[-1])
        size = s["umbel"] * rng.uniform(0.75, 1.15)
        rays = int(s.get("rays", 140) * rng.uniform(0.8, 1.1))
        head_c = [np.array(c, np.float64) for c in (s.get("old_colours", [(90, 76, 50), (140, 120, 84), (184, 166, 120)]) if old else s["colours"])]
        # the mop's soft body: the hundreds of rays seen together, a dark rounded heart that the rays drawn over it fringe
        for j in range(3):
            off = np.array([rng.normal(0.0, size * 0.06), size * rng.uniform(0.02, 0.1)])
            plant.disc(z - 1e-4 + 1e-6 * j, tip + off, size * rng.uniform(0.14, 0.2), _far(_tones(head_c, 0.08 + 0.08 * j + 0.15 * (lit - 0.5)), 1.0 - near), sides=10, squash=rng.uniform(0.85, 1.0))
        for j in range(rays):
            # a ray's way in 3D: up and out, more out than up, a few nearly level
            a = rng.uniform(0.0, 2.0 * np.pi)
            up = rng.uniform(0.0, 1.0) ** 0.8 * 1.4 - 0.25
            out3 = np.array([np.cos(a), up, np.sin(a)])
            out3 /= np.linalg.norm(out3)
            long = size * 0.5 * rng.uniform(0.7, 1.05)
            seen = np.hypot(out3[0], out3[1])
            start = np.arctan2(out3[0], out3[1]) + heading * 0.6
            droop = np.sign(out3[0] if abs(out3[0]) > 1e-3 else 1.0) * rng.uniform(0.9, 2.0) * (1.0 - 0.5 * max(out3[1], 0.0))
            ray_lit = np.clip(0.3 + 0.35 * out3[1] - 0.25 * out3[0] + 0.25 * out3[2] + 0.3 * (lit - 0.5) + rng.normal(0.0, 0.1), 0.0, 1.0)
            tone = _far(_tones(head_c, ray_lit), 1.0 - near + max(-out3[2], 0.0) * 0.4)
            pts, ang = _ribbon(plant, z + out3[2] * size * 0.01, tip, start, long * max(seen, 0.35), droop, s.get("ray", 0.004), tone * 0.85, tone, pieces=5, outline="stem", power=1.8)
            if rng.uniform() < s.get("flowers", 0.0):
                plant.line(z + out3[2] * size * 0.01 + 1e-6, [pts[-1], pts[-1] + _way(float(ang[-1])) * size * 0.05], 0.007, np.array((128, 96, 52)) * (0.7 + 0.4 * ray_lit))
    return plant


# ---- cassava ----

def _hand(plant, rng, z, at, way, size, colours, lit, lobes):
    """A cassava leaf at the end of its stalk: `lobes` narrow lobes spread from one point like a hand,
    fanned round the way the stalk points and drooping, seen at a slant."""
    tilt = rng.uniform(0.3, 0.9)
    for k in range(lobes):
        spread = (k / max(lobes - 1, 1) - 0.5) * 2.0 * rng.uniform(1.6, 2.2)
        around = way + spread
        out = np.array([np.sin(around), np.cos(around) * tilt])
        long = size * (1.0 - 0.45 * abs(spread) / 2.2) * rng.uniform(0.85, 1.1)
        tone = _tones(colours, np.clip(lit + 0.2 * out[1] - 0.15 * out[0] + rng.normal(0.0, 0.08), 0.0, 1.0))
        _ribbon(plant, z + 1e-6 * k, at, np.arctan2(out[0], out[1]), long * np.hypot(*out), np.sign(out[0]) * rng.uniform(0.1, 0.5), long * 0.22, tone * 0.85, tone, pieces=3, outline="lance",
                rib=np.minimum(tone * 1.3 + 14, 255) if rng.uniform() < 0.5 else None)


def cassava(rng: np.random.Generator, spec: dict) -> Plant:
    """A few cassava plants: from each cutting `stems` [fewest, most] thin, knobbly, silver-grey to brown
    stems rise `height` metres, crooked, scarred all up their length where leaves have fallen, and fork
    two or three ways near the top; only the top `leafy` share carries leaves, palmate, on long red stalks
    spreading every way, so the plant is a loose open crown on bare sticks."""
    s = _look(spec)
    plant = Plant()
    count = int(rng.integers(s["plants"][0], s["plants"][1] + 1))
    across, deep = s["across"], s.get("deep", 0.3)
    stem_c = [np.array(c, np.float64) for c in s["stem"]]
    stalk_c = np.array(s.get("stalk", (170, 70, 60)), np.float64)
    for p in range(count):
        px = ((p + rng.uniform(0.3, 0.7)) / count * 2.0 - 1.0) * across
        pz = rng.uniform(-1.0, 1.0) * deep
        for k in range(int(rng.integers(s["stems"][0], s["stems"][1] + 1))):
            z = pz + rng.normal(0.0, 0.05)
            tall = s["height"] * rng.uniform(0.75, 1.05)
            lit = np.clip(0.55 + 0.3 * z / max(deep, 1e-6) + rng.normal(0.0, 0.08), 0.1, 1.0)
            lean = rng.normal(0.0, 0.12)
            fork = tall * rng.uniform(0.5, 0.75)
            spine, angle = _ribbon(plant, z, (px + rng.normal(0.0, 0.03), -0.3 * z), lean, fork, rng.normal(0.0, 0.15), s.get("thick", 0.03), stem_c[0] * (0.75 + 0.35 * lit), stem_c[1] * (0.75 + 0.35 * lit),
                                   pieces=6, outline="stem")
            branches = [(spine, angle, fork)]
            for b in range(int(rng.choice([2, 3, 3]))):   # the fork
                way = float(angle[-1]) + (b - 0.8) * rng.uniform(0.35, 0.6)
                bs, ba = _ribbon(plant, z + 1e-5, spine[-1], way, (tall - fork) * rng.uniform(0.8, 1.15), rng.normal(0.0, 0.2), s.get("thick", 0.03) * 0.5, stem_c[0] * (0.8 + 0.3 * lit),
                                 stem_c[1] * (0.85 + 0.3 * lit), pieces=4, outline="stem")
                branches.append((bs, ba, tall - fork))
            for bs, ba, long in branches:   # the knobbly leaf scars
                for j in range(int(long / 0.05)):
                    place, heading = _along(bs, ba, rng.uniform(0.0, 0.97))
                    side = rng.choice([-1.0, 1.0])
                    plant.line(z + 2e-5, [place, place + _way(heading + side * 1.3) * s.get("thick", 0.03) * 0.55], 0.007, stem_c[1] * (0.9 + 0.3 * lit))
            for bs, ba, long in branches[1:]:   # the leaves, crowded on the upper shoots
                for j in range(int(s.get("leaves", 8) * rng.uniform(0.7, 1.2))):
                    t = rng.uniform(0.25, 1.0)
                    place, heading = _along(bs, ba, t)
                    side = rng.choice([-1.0, 1.0])
                    out = heading + side * rng.uniform(0.6, 1.6)
                    reach = s.get("petiole", 0.25) * rng.uniform(0.6, 1.1)
                    lz = z + rng.normal(0.0, 0.08)
                    pet, pang = _ribbon(plant, lz, place, out, reach, side * rng.uniform(0.3, 1.0), 0.006, stalk_c * 0.75, stalk_c * (0.8 + 0.3 * lit), pieces=3, outline="stem")
                    here = np.clip(lit + 0.2 * t + rng.normal(0.0, 0.1), 0.0, 1.0)
                    colours = s["colours"] if rng.uniform() > s.get("yellow", 0.06) else s.get("old", [(120, 110, 40), (180, 166, 70), (220, 206, 110)])
                    _hand(plant, rng, lz + 1e-4, pet[-1], float(pang[-1]) + side * 0.6, s.get("lobe", 0.15), colours, here, int(rng.choice([5, 7, 7])))
                top, heading = bs[-1], float(ba[-1])   # the young tip: a small upright tuft of folded leaves
                for j in range(3):
                    _ribbon(plant, z + 2e-4, top, heading + rng.normal(0.0, 0.4), s.get("lobe", 0.15) * 0.5, rng.normal(0.0, 0.3), 0.02, _tones(s["colours"], 0.4), _tones(s.get("young", s["colours"]), 0.8), pieces=3, outline="lance")
    return plant


# ---- sorghum and pearl millet ----

def _grain_head(plant, rng, z, base, heading, s, lit):
    """The head on a cereal stalk. "sorghum": a compact egg-shaped panicle packed with round grains, or
    (`loose` > 0) a Guinea sorghum's open, drooping one of grain-laden branches; "millet": pearl millet's
    long, slim, stiff candle, bristly and grey-brown."""
    kind = s["head"]
    colours = [np.array(c, np.float64) for c in s["grain"]]
    long = s.get("head_long", 0.25) * rng.uniform(0.8, 1.15)
    wide = s.get("head_wide", 0.09) * rng.uniform(0.85, 1.1)
    base = np.asarray(base, np.float64)
    if kind == "millet":
        curve = rng.normal(0.0, 0.12)
        axis, axis_angle = _ribbon(plant, z, base, heading, long, curve, wide, colours[0], colours[1], pieces=6, outline="strap")
        for j in range(int(long * 260)):   # bristles and pale anthers dusting it
            t = rng.uniform(0.0, 1.0)
            place, here = _along(axis, axis_angle, t)
            off = rng.uniform(-0.5, 0.5) * wide
            p = place + np.array([np.cos(here), -np.sin(here)]) * off
            light = np.clip(0.55 - off / wide + rng.normal(0.0, 0.2), 0.0, 1.0)
            plant.disc(z + 1e-5, p, wide * 0.1, _tones(colours, light), sides=5)
        return
    loose = s.get("loose", 0.0) * rng.uniform(0.7, 1.2)
    if loose > 0.3:   # an open drooping panicle: branches off a nodding axis, each hung with grain
        axis, axis_angle = _ribbon(plant, z, base, heading, long, np.sign(rng.normal()) * loose * 1.6, wide * 0.1, colours[0], colours[1], pieces=5, outline="stem")
        for j in range(18):
            t = rng.uniform(0.0, 1.0)
            place, here = _along(axis, axis_angle, t)
            side = rng.choice([-1.0, 1.0])
            b, ba = _ribbon(plant, z + 1e-5, place, here + side * rng.uniform(0.3, 0.8), long * 0.4 * (1.1 - 0.6 * t), side * loose * 0.8, 0.005, colours[0], colours[1], pieces=3, outline="stem")
            for g in range(9):
                q, _ = _along(b, ba, rng.uniform(0.3, 1.0))
                plant.disc(z + 2e-5, q + rng.normal(0.0, 0.006, 2), wide * 0.09, _tones(colours, np.clip(lit + rng.normal(0.0, 0.2), 0.0, 1.0)), sides=6)
        return
    # a compact head: grains crowded in an egg on its axis
    across = np.array([np.cos(heading), -np.sin(heading)])
    along = _way(heading)
    for j in range(int(240 * long / 0.25)):
        t = rng.uniform(0.0, 1.0)
        w = wide * 0.5 * np.sin(np.pi * np.clip(t * 0.85 + 0.12, 0.0, 1.0) ** 1.3) ** 0.6 * rng.uniform(0.75, 1.1)
        off = rng.uniform(-1.0, 1.0)
        p = base + along * long * t + across * off * w
        light = np.clip(0.5 - 0.45 * off * np.sign(across[0] + 1e-9) + 0.2 * t + rng.normal(0.0, 0.15), 0.0, 1.0) * (0.6 + 0.5 * lit)
        plant.disc(z + 1e-6 * j, p, wide * 0.1 * rng.uniform(0.8, 1.2), _tones(colours, light), sides=6)


def cereal(rng: np.random.Generator, spec: dict) -> Plant:
    """A few plants of a sorghum or pearl millet field, seen from the side of the row: from each plant's
    foot `tillers` [fewest, most] jointed stalks `height` metres tall, a long arching leaf from every joint
    turn about (`leaf` long, `leaf_wide` wide, with a pale midrib), and at the top the grain head (see
    _grain_head). `dry` is the crop standing after harvest or late in the dry season: straw coloured,
    its leaves hanging and torn; `cut` takes the heads off."""
    s = _look(spec)
    plant = Plant()
    dry = s.get("dry", False)
    count = int(rng.integers(s["plants"][0], s["plants"][1] + 1))
    colours = s["colours"]
    for n in range(count):
        px = ((n + rng.uniform(0.3, 0.7)) / count * 2.0 - 1.0) * s["across"]
        pz = rng.uniform(-1.0, 1.0) * s.get("deep", 0.1)
        for t_ in range(int(rng.integers(s.get("tillers", (1, 1))[0], s.get("tillers", (1, 1))[1] + 1))):
            z = pz + rng.normal(0.0, 0.03)
            main = t_ == 0
            long = s["height"] * rng.uniform(0.86, 1.05) * (1.0 if main else rng.uniform(0.75, 0.95))
            lit = np.clip(0.6 + 0.3 * z / max(s.get("deep", 0.1), 1e-6) + rng.normal(0.0, 0.08), 0.0, 1.0)
            stalk = [np.array(colour, np.float64) * (0.8 + 0.25 * lit) for colour in s["stalk"]]
            lean = rng.normal(0.0, 0.035) + (0.0 if main else rng.choice([-1.0, 1.0]) * rng.uniform(0.05, 0.16))
            spine, angle = _ribbon(plant, z, (px + rng.normal(0.0, 0.02), -0.3 * z), lean, long, rng.normal(0.0, 0.06), s.get("thick", 0.025), stalk[0], stalk[1], pieces=8, outline="stem", power=1.5)
            joints = int(long / s.get("joint", 0.22))
            side = rng.choice([-1.0, 1.0])
            for k in range(1, joints):
                share = k / joints * 0.85
                at, heading = _along(spine, angle, share)
                across = np.array([np.cos(heading), -np.sin(heading)]) * s.get("thick", 0.025) * 0.5 * (1.0 - 0.5 * share)
                plant.line(z + 1e-5, [at - across, at + across], 0.006, stalk[0] * 0.8)
                side = -side
                if dry and k <= 2:
                    continue   # the lowest leaves long gone
                seen = rng.uniform(0.4, 1.0)
                reach = s.get("leaf", 0.8) * (0.55 + 0.45 * np.sin(np.pi * min(share * 1.1 + 0.1, 1.0))) * rng.uniform(0.85, 1.1)
                here = np.clip(lit + 0.2 * share - 0.15 * side + rng.normal(0.0, 0.1), 0.0, 1.0)
                wide = s.get("leaf_wide", 0.07) * rng.uniform(0.8, 1.1)
                if dry:
                    reach *= rng.uniform(0.45, 0.85)
                    wide *= rng.uniform(0.35, 0.6)
                    first = rng.uniform(0.4, 0.9)
                    bend, power = side * (rng.uniform(2.6, 3.1) - first), 0.3
                else:
                    bend, power, first = side * rng.uniform(1.0, 2.0) * s.get("droop", 1.0) * (0.6 + 0.4 * seen), 1.7, rng.uniform(0.3, 0.6)
                here_colours = s.get("fired", colours) if k <= 2 and not dry else colours
                _ribbon(plant, z + (2e-5 if side * SUN[0] > 0 else -2e-5) + 1e-6 * k, at, heading + side * first, reach * (0.55 + 0.45 * seen), bend, wide,
                        _tones(here_colours, here * 0.45), _tones(here_colours, 0.35 + here * 0.65) * rng.normal(1.0, 0.05), pieces=7, outline="lance", power=power, rib=_tones(s["rib"], 0.4 + 0.5 * here))
            if not s.get("cut") and rng.uniform() < s.get("headed", 1.0):
                top, heading = spine[-1], float(angle[-1])
                neck = s.get("neck", 0.12) * rng.uniform(0.7, 1.3)   # the bare peduncle above the flag leaf
                bend = s.get("goose", 0.0) * rng.uniform(0.5, 1.2) * rng.choice([-1.0, 1.0])
                ns, na_ = _ribbon(plant, z + 1e-4, top, heading, neck, bend, s.get("thick", 0.025) * 0.45, stalk[0], stalk[1], pieces=4, outline="stem")
                _grain_head(plant, rng, z + 2e-4, ns[-1], float(na_[-1]), s, lit)
    return plant


# ---- granary and hut ----

@material(tone=1.0, red=0.3, pale=0.0, wear=0.4)
def af_ground_mud(p, own, n, s):
    """Banco: sun-dried mud render smoothed on by hand, ochre to red-brown (`red`) or a pale grey-buff
    (`pale`), in broad hand-smeared patches; rain has washed paler runs down it and pitted it low down."""
    colour = mix(mix(_rgb(178, 136, 96), _rgb(166, 96, 66), s["red"]), _rgb(196, 180, 156), s["pale"])
    colour = colour * (0.95 + 0.07 * dabs(p, 0.09, 1.0))[:, None] * (0.95 + 0.1 * cloud(p, 0.4, 2.0))[:, None]
    run = ramp(cloud(p * np.array([1.0, 0.1, 1.0]), 0.05, 3.0, 2), 0.6, 0.72) * s["wear"]
    colour = mix(colour, np.minimum(colour * 1.12 + 14, 255), run * 0.5)
    pit = ramp(noise(p, 0.03, 4.0), 0.75, 0.82) * ramp(-p[:, 1], -0.6, -0.1) * s["wear"]
    colour = mix(colour, colour * 0.75, pit)
    return colour * s["tone"][:, None], dabs(p, 0.09, 1.0) * 0.008 - pit * 0.006


@material(tone=1.0, old=0.4)
def af_ground_thatch(p, own, n, s):
    """Straw thatch tied down in layers: golden to grey stalks in strokes running down the roof, a step
    at each course, grey with age (`old`) and darker in the rain's runs."""
    straw = mix(_rgb(206, 172, 104), _rgb(150, 140, 120), s["old"])
    strokes = dabs(own * np.array([1.0, 0.2, 1.0]), (0.012, 0.012, 0.012), 1.0)
    colour = straw * (0.72 + 0.4 * strokes)[:, None]
    course = ramp(np.sin(own[:, 1] * 2.0 * np.pi / 0.35) , 0.7, 0.95)
    colour = colour * (1.0 - 0.18 * course)[:, None]
    colour = colour * (0.9 + 0.15 * cloud(p, 0.3, 2.0))[:, None]
    return colour * s["tone"][:, None], strokes * 0.012 - course * 0.01


def granary(rng: np.random.Generator, spec: dict) -> Solid:
    """A Sahel granary or a round hut: a `form` of "round" (a round mud store `wide` metres across with
    walls `wall` high, a little narrower at the top, on a ring of flat stones `legs` metres high, a small
    square hatch high in its wall), "square" (a Dogon store, square mud walls and a straw hat), or "hut"
    (a round house with a doorway); each under a conical straw roof `roof` high that overhangs the wall
    and ends in a topknot."""
    s = _look(spec)
    number = spec.get("number", 0)
    solid = Solid(seed=int(rng.integers(1, 10000)), foot=0.02, shadow=0.45)
    side = -1.0 if number % 2 else 1.0
    build = jg._Build(solid, turned(about_y=side * rng.uniform(0.2, 0.5)))
    form = s.get("form", "round")
    wide = s["wide"] * rng.uniform(0.92, 1.08)
    r = wide * 0.5
    wall = s["wall"] * rng.uniform(0.92, 1.08)
    mud = {"red": s.get("red", 0.3), "pale": s.get("pale", 0.0), "wear": s.get("wear", 0.4)}
    legs = s.get("legs", 0.0)
    if legs > 0.0:   # flat stones it stands on, to keep the termites and the wet out
        stuff = getattr(stone, s.get("stone", "sandstone"))
        for k in range(int(s.get("stones", 7))):
            a = (k + rng.uniform(0.2, 0.8)) / s.get("stones", 7) * 2.0 * np.pi
            if np.sin(a) < -0.4:
                continue
            at = (np.cos(a) * r * 0.75, legs * 0.5, np.sin(a) * r * 0.75)
            stone.block(solid, rng, build._place(at), (legs * rng.uniform(0.7, 1.0), legs * 0.55, legs * rng.uniform(0.6, 0.9)), stuff, 1.3, turned(rng.uniform(0, 3), rng.normal(0.0, 0.1)), 1,
                        s.get("stone_look", {}))
        build.prism(legs - 0.02, legs + 0.06, r * 1.02, r * 1.02, af_ground_mud, {**mud, "tone": 0.85}, sides=20)
    if form == "square":
        build.box((0.0, legs, 0.0), (0.0, legs + wall, 0.0), wide, wide, af_ground_mud, mud, grounded=legs == 0.0, round_=0.62)
    elif form == "round":   # hand-built: a bellied mud jar, never quite round, and a little out of true
        belly = rng.uniform(1.06, 1.16)
        jar = jg._Build(solid, build.frame @ turned(tilt=rng.normal(0.0, 0.035), roll=rng.normal(0.0, 0.02)))
        jar.egg((rng.normal(0.0, 0.02), legs + wall * 0.5, 0.0), (r * belly * rng.uniform(0.96, 1.04), wall * 0.62, r * belly), af_ground_mud, mud,
                cuts=[((0.0, -1.0, 0.0), wall * 0.5), ((0.0, 1.0, 0.0), wall * 0.5)], grounded=legs == 0.0)
        for k in range(int(rng.integers(2, 5))):   # lumps and patches of newer mud smeared on
            a = rng.uniform(-0.9, 0.9) + np.pi / 2
            build.egg((np.cos(a) * r * belly * 0.86, legs + wall * rng.uniform(0.2, 0.8), np.sin(a) * r * belly * 0.86), (r * rng.uniform(0.25, 0.4), wall * rng.uniform(0.12, 0.22), r * 0.18),
                      af_ground_mud, {**mud, "tone": rng.uniform(0.92, 1.08)})
    else:   # a hut's wall: mud, its line not quite plumb
        build.prism(legs, legs + wall, r * rng.uniform(1.0, 1.05), r * s.get("taper", 0.9) * rng.uniform(0.95, 1.02), af_ground_mud, mud, sides=22, grounded=legs == 0.0)
    if form == "hut":   # the doorway, dark inside, with a mud sill
        door = min(wall * 0.75, 1.3)
        build.box((-0.3, legs + door * 0.5 + 0.08, r * 0.97), (0.3, legs + door * 0.5 + 0.08, r * 0.97), door, 0.14, jg.jp_paint, {"r": 34.0, "g": 28.0, "b": 26.0, "wear": 0.0})
    else:   # a small square hatch high up, closed with a board
        hatch = wide * 0.22
        build.box((-hatch * 0.5, legs + wall * 0.68, r * 0.93), (hatch * 0.5, legs + wall * 0.68, r * 0.93), hatch, 0.1, jg.jp_paint, {"r": 96.0, "g": 74.0, "b": 54.0, "wear": 0.6})
    roof = s["roof"] * rng.uniform(0.9, 1.1)
    eave = r * s.get("eave", 1.3) * (1.12 if form == "square" else 1.0)
    base = legs + wall - roof * 0.12
    thatch = {"old": s.get("old", 0.4)}
    # the straw hat: set on by hand, so a little askew and slumped, its eave shaggy and uneven
    hat = jg._Build(solid, build.frame @ turned(tilt=rng.normal(0.0, 0.06), roll=rng.normal(0.0, 0.04)))
    hat.prism(base, base + roof, eave, eave * 0.06, af_ground_thatch, thatch, sides=24, turn=rng.uniform(0.0, 0.3))
    hat.prism(base + roof * 0.25, base + roof * 0.55, eave * 0.8, eave * 0.52, af_ground_thatch, {**thatch, "tone": 0.94}, sides=18, turn=rng.uniform(0.0, 0.3))   # a second course of straw
    for k in range(int(rng.integers(14, 22))):   # loose ends hanging at the eave, longer here than there
        a = rng.uniform(-0.2, np.pi + 0.2)
        drop = rng.uniform(0.06, 0.16) * (1.0 + roof * 0.1)
        hat.egg((np.cos(a) * eave * 0.96, base - drop * 0.2, np.sin(a) * eave * 0.96), (eave * rng.uniform(0.07, 0.13), drop, eave * 0.05), af_ground_thatch, {**thatch, "tone": rng.uniform(0.72, 0.88)})
    knot = s.get("knot", 0.25)   # the topknot of bound straw, or a pot
    hat.egg((rng.normal(0.0, 0.03), base + roof + knot * 0.2, 0.0), (knot * 0.35, knot * 0.6 * rng.uniform(0.8, 1.2), knot * 0.35), af_ground_thatch, {**thatch, "tone": 0.9})
    return solid


# ---- piste markers ----

@material(r1=200.0, g1=40.0, b1=34.0, r2=236.0, g2=230.0, b2=220.0, bands=4.0, high=0.88, wear=0.5)
def af_ground_drum(p, own, n, s):
    """An oil drum painted in bands of two colours (`bands` of them up its `high` metres), sun-faded,
    sand-scoured and rusting through in patches, most at its foot and on its rims."""
    one = np.stack([s["r1"], s["g1"], s["b1"]], axis=1)
    two = np.stack([s["r2"], s["g2"], s["b2"]], axis=1)
    band = np.floor(np.clip(own[:, 1] / np.maximum(s["high"], 0.1) + 0.5, 0.0, 0.999) * s["bands"]) % 2
    colour = mix(one, two, band)
    colour = mix(colour, np.minimum(colour * 0.8 + 50.0, 255.0), s["wear"] * 0.6)   # chalky, faded
    rust = ramp(cloud(p, 0.06, 1.0, 3) + 0.3 * ramp(-own[:, 1] / np.maximum(s["high"], 0.1), 0.2, 0.5), 0.8 - 0.2 * s["wear"], 0.85 - 0.2 * s["wear"])
    rusty = mix(_rgb(150, 74, 38), _rgb(96, 50, 30), dabs(p, 0.02, 2.0))
    colour = mix(colour, rusty, rust)
    colour = colour * (0.95 + 0.08 * dabs(p, 0.05, 3.0))[:, None]
    return colour, rust * cloud(p, 0.02, 4.0) * 0.004


def marker(rng: np.random.Generator, spec: dict) -> Solid:
    """A marker of the desert pistes: `form` "drum" (a 200-litre drum, often filled with sand, painted in
    faded `colours` bands, a few stones heaped at its foot or a smaller cairn on its lid, sometimes two
    drums one on the other) or "cairn" (sa_ground's cairn of the stones of the place, with a weathered
    stick standing out of its top)."""
    s = _look(spec)
    if s.get("form") == "cairn":
        solid = sa_ground.cairn(rng, {**s, "looks": None, "flag": None})
        build = jg._Build(solid)
        high = s["height"]
        lean = rng.normal(0.0, 0.08)
        build.rod([(0.0, high * 0.4, 0.0), (np.sin(lean) * high * 1.1, high * 0.4 + np.cos(lean) * high * 1.1, 0.0)], 0.028, sa_ground.sa_ground_paint,
                  sa_ground._paint_look(s.get("stick", (120, 100, 76)), 0.5), grounded=False)
        if s.get("rag"):
            top = np.array([np.sin(lean) * high * 1.05, high * 0.4 + np.cos(lean) * high * 1.05, 0.03])
            build.box(top, top + np.array([0.14, -0.06, 0.0]), 0.09, 0.01, sa_ground.sa_ground_paint, sa_ground._paint_look(s["rag"], 0.5))
        return solid
    number = spec.get("number", 0)
    solid = Solid(seed=int(rng.integers(1, 10000)), foot=0.015, shadow=0.45)
    build = jg._Build(solid, turned(about_y=rng.uniform(0.0, 3.0), tilt=rng.normal(0.0, 0.03)))
    one, two = s["colours"]
    high, r = 0.88, 0.29
    y = 0.0
    for k in range(s.get("drums", 1)):
        look = {"r1": float(one[0]), "g1": float(one[1]), "b1": float(one[2]), "r2": float(two[0]), "g2": float(two[1]), "b2": float(two[2]), "bands": float(s.get("bands", 4)), "high": high,
                "wear": s.get("wear", 0.5) * rng.uniform(0.8, 1.2)}
        build.prism(y, y + high, r, r, af_ground_drum, look, sides=26, grounded=k == 0)
        for hoop in (high / 3.0, high * 2.0 / 3.0):   # the rolling hoops
            build.prism(y + hoop - 0.015, y + hoop + 0.015, r * 1.035, r * 1.035, af_ground_drum, {**look, "wear": 0.9}, sides=26)
        build.prism(y + high - 0.01, y + high + 0.015, r * 1.02, r * 1.02, af_ground_drum, {**look, "wear": 0.9}, sides=26)   # the chime
        y += high + 0.01
    stuff = getattr(stone, s.get("stuff", "sandstone"))
    stones = s.get("stones", 0)
    for k in range(stones):   # stones heaped round its foot
        a = rng.uniform(-0.3, np.pi + 0.3)
        sz = rng.uniform(0.08, 0.16)
        at = (np.cos(a) * (r + sz * 0.6), sz * 0.45, np.sin(a) * (r + sz * 0.4))
        stone.block(solid, rng, at, (sz * rng.uniform(1.0, 1.4), sz * 0.6, sz), stuff, 1.3, turned(rng.uniform(0, 3)), 1, s.get("look", {}))
    for k in range(s.get("on_top", 0)):   # a little cairn on its lid
        sz = 0.11 * (1.0 - 0.18 * k) * rng.uniform(0.85, 1.1)
        stone.block(solid, rng, (rng.normal(0.0, 0.04), y + sz * 0.5 + k * 0.13, rng.normal(0.0, 0.03)), (sz * 1.3, sz * 0.6, sz), stuff, 1.3, turned(rng.uniform(0, 3), rng.normal(0.0, 0.15)), 1, s.get("look", {}), grounded=False)
    return solid


KINDS = {
    # ---- grasses ----
    # Panicum turgidum: a woody-based clump of stiff, jointed, much-branched blue-green culms like little bamboos, short leaves up them, in wadis and at dune feet
    "desert_panicum": ("grass", "S", 6, {
        "height": 0.35, "blades": 160, "foot": 0.22, "splay": 0.8, "droop": 0.4, "power": 1.8, "wide": 0.006, "colours": PANICUM, "dry": (196, 190, 160), "dry_share": 0.25, "flat": 0.1, "least": 0.5,
        "thatch": [60, (150, 140, 116)], "culms": PANICUM_CULMS,
        "looks": [
            {},
            {"foot": 0.3, "culms": {"count": 95, "height": 1.0}},
            {"colours": PANICUM_DRY, "dry_share": 0.5, "culms": {"colours": [(140, 132, 104), (206, 198, 164)], "count": 60, "head": {"share": 0.2}}},   # the long dry: bleached grey-straw
            {"height": 0.25, "foot": 0.16, "culms": {"count": 40, "height": 0.6}},                                                                          # browsed by camels
            {"tufts": (2, 2), "across": 0.4, "deep": 0.1, "ends": 0.2, "culms": {"count": 55, "height": 0.85}},
            {"foot": 0.26, "colours": PANICUM_DRY, "dry_share": 0.4, "culms": {"colours": [(120, 128, 108), (196, 200, 172)], "count": 80, "height": 0.95}},
        ]}),
    # Cenchrus biflorus (cram-cram) and the Sahel's annual grasses: a low thin sward, green in the rains, straw gold most of the year, bristly burrs on every stem
    "sahel_grass": ("grass", "S", 6, {
        "tufts": (4, 6), "across": 0.55, "deep": 0.15, "ends": 0.4, "vary": 0.35,
        "height": 0.25, "blades": 70, "foot": 0.06, "splay": 0.9, "droop": 0.9, "wide": 0.005, "colours": CRAM_STRAW, "dry": (238, 220, 166), "dry_share": 0.5, "flat": 0.3, "least": 0.4,
        "culms": CRAM_CULMS,
        "looks": [
            {},
            {"colours": CRAM_GREEN, "dry_share": 0.08, "culms": {"colours": [(90, 120, 60), (160, 180, 100)], "head": {"colour": (120, 130, 80)}}},       # the rains
            {"tufts": (5, 7), "across": 0.7, "height": 0.3, "culms": {"height": 0.55, "count": 16}},
            {"height": 0.15, "blades": 40, "culms": {"count": 6, "height": 0.3}, "tilt": 0.2},                                                         # trampled by the herds
            {"colours": [(96, 100, 52), (156, 156, 90), (212, 206, 140)], "dry_share": 0.35, "culms": {"count": 18}},                                   # drying off
            {"tufts": (3, 4), "across": 0.4, "height": 0.32, "culms": {"height": 0.6, "count": 20, "head": {"colour": (190, 150, 110)}}},
        ]}),
    # Andropogon gayanus: a tall coarse tussock, leaves to a metre, culms 2-3 m (to 4) with loose feathery heads; gold through the dry season, then burnt
    "gamba_grass": ("grass", "M", 5, {
        "height": 1.2, "blades": 520, "foot": 0.26, "splay": 0.7, "droop": 1.1, "power": 1.6, "wide": 0.012, "colours": GAMBA_GOLD, "dry": (232, 210, 150), "dry_share": 0.35, "flat": 0.15, "least": 0.5, "ruffle": 0.2,
        "culms": GAMBA_CULMS,
        "looks": [
            {},
            {"colours": GAMBA_GREEN, "dry": (190, 176, 110), "dry_share": 0.1, "culms": {"colours": [(90, 110, 60), (160, 170, 100)], "count": 18, "head": {"colour": (160, 120, 110)}}},   # late rains, heading
            {"height": 1.4, "foot": 0.32, "blades": 640, "culms": {"count": 34, "height": 3.4}},
            {"height": 0.9, "foot": 0.22, "blades": 400, "culms": {"count": 16, "height": 2.2}, "tilt": 0.15},
            {"colours": [(110, 92, 60), (170, 150, 104), (214, 198, 150)], "dry_share": 0.6, "culms": {"colours": [(140, 120, 84), (200, 184, 140)], "count": 22, "nod": 0.5}},     # late dry season, bleached and lodging
        ]}),
    # Cenchrus purpureus (napier): very tall clumps of cane-like stalks with broad arching leaves all up them, a bottlebrush spike on some
    "elephant_grass": ("grass", "M", 5, {
        "height": 1.4, "blades": 90, "foot": 0.3, "splay": 0.6, "droop": 1.5, "power": 1.5, "wide": 0.03, "colours": NAPIER, "dry": (170, 160, 110), "dry_share": 0.15, "flat": 0.1, "least": 0.5,
        "outline": "lance", "rib": (170, 196, 140), "culms": NAPIER_CULMS,
        "looks": [
            {},
            {"culms": {"count": 34, "height": 4.2}, "foot": 0.36},
            {"culms": {"count": 18, "height": 3.1}, "foot": 0.24},
            {"colours": NAPIER_DRY, "dry": (200, 190, 150), "dry_share": 0.5, "culms": {"colours": [(120, 112, 80), (190, 180, 140)], "head": {"share": 0.7, "colour": (190, 170, 120)}}},   # bleached where unburnt
            {"tufts": (2, 2), "across": 0.5, "deep": 0.15, "ends": 0.2, "culms": {"count": 22, "height": 3.6}},
        ]}),
    # Themeda triandra: East Africa's plains grass, an open tuft of leafy culms with nodding clusters of big awned spikelets; red-brown to gold when dry, green after rain
    "red_oat_grass": ("grass", "S", 6, {
        "height": 0.5, "blades": 360, "foot": 0.1, "splay": 0.8, "droop": 1.0, "wide": 0.005, "colours": THEMEDA_RED, "dry": (214, 170, 110), "dry_share": 0.3, "flat": 0.2, "least": 0.45,
        "culms": THEMEDA_CULMS,
        "looks": [
            {},
            {"colours": THEMEDA_GOLD, "culms": {"colours": [(150, 116, 64), (214, 182, 120)], "head": {"colour": (170, 128, 76)}}},
            {"colours": THEMEDA_GREEN, "dry": (180, 150, 90), "dry_share": 0.1, "culms": {"colours": [(90, 100, 56), (150, 150, 90)], "count": 20}},          # after the rains, red heads over green
            {"tufts": (3, 4), "across": 0.3, "deep": 0.08, "ends": 0.3, "vary": 0.35, "culms": {"count": 22}},
            {"height": 0.18, "blades": 140, "dry_share": 0.6, "culms": {"count": 3, "height": 0.4}, "colours": [(110, 96, 70), (160, 146, 110), (200, 188, 150)]},   # grazed to grey stubble
            {"height": 0.5, "foot": 0.11, "culms": {"count": 46, "height": 1.0}, "tilt": 0.18},
        ]}),
    # Stipagrostis sabulicola and the Namib's bushman grasses: sparse, stiff, silvery-straw tussocks with feathery awned heads, holding the dune crests
    "dune_grass": ("grass", "S", 6, {
        "height": 0.7, "blades": 110, "foot": 0.14, "splay": 0.75, "droop": 0.5, "power": 2.0, "wide": 0.0045, "colours": DUNE_GRASS, "dry": (236, 230, 206), "dry_share": 0.5, "flat": 0.15, "least": 0.45,
        "thatch": [40, (170, 160, 136)], "culms": DUNE_CULMS,
        "looks": [
            {},
            {"height": 1.0, "foot": 0.2, "blades": 160, "culms": {"count": 40, "height": 1.5}},
            {"height": 0.45, "foot": 0.1, "blades": 80, "culms": {"count": 14, "height": 0.75}},
            {"tilt": 0.3, "culms": {"count": 30}},                                                                    # combed by the south wind
            {"tufts": (2, 3), "across": 0.4, "deep": 0.1, "ends": 0.3, "vary": 0.4, "blades": 90, "culms": {"count": 18}},
            {"colours": [(96, 100, 72), (156, 160, 120), (206, 208, 176)], "dry_share": 0.3, "culms": {"count": 24}},   # after fog and a rare rain, a grey-green heart
        ]}),
    # Elegia and the Cape reeds (Restionaceae): a clump of fine, jointed, leafless green stems, brown papery sheaths at every joint, brown heads
    "restio": ("grass", "M", 5, {
        "height": 0.2, "blades": 0, "foot": 0.12, "splay": 0.4, "colours": RESTIO, "dry": (150, 110, 70), "dry_share": 1.0,
        "thatch": [18, (108, 88, 58)], "culms": RESTIO_CULMS,
        "looks": [
            {},
            {"foot": 0.28, "culms": {"count": 200, "height": 2.0}},
            {"culms": {"count": 110, "height": 1.2, "colours": [(80, 76, 42), (156, 140, 84)]}, "dry": (170, 124, 76)},     # summer-dry, bronzed
            {"foot": 0.24, "culms": {"count": 170, "height": 1.8, "nod": 0.35, "head": {"kind": "panicle", "colour": (120, 82, 50), "long": 0.16, "branches": 8, "open": 0.3, "spikelets": 3, "share": 0.8}}},
            {"tufts": (2, 3), "across": 0.5, "deep": 0.12, "ends": 0.25, "culms": {"count": 90, "height": 1.4}},
        ]}),
    # ---- dune and desert plants ----
    # Acanthosicyos horridus: a hummock of sand several metres across under a dense tangle of leafless, thorny green stems; round spiny melons in summer
    "nara": ("af_ground_nara", "W", 5, {
        "height": 1.3, "wide": 5.0, "colours": [(34, 52, 34), (84, 110, 70), (156, 174, 124)], "stems": 4200, "thick": 0.013, "joint": 0.07, "dead": 0.14,
        "looks": [
            {"melons": (6, 10)},
            {"height": 1.5, "wide": 7.0, "lumps": (7, 11), "melons": (8, 14), "ripe": 0.6},
            {"height": 1.0, "wide": 3.5, "lumps": (3, 6)},
            {"height": 1.2, "wide": 5.5, "dead": 0.3, "colours": [(50, 64, 40), (104, 124, 78), (164, 180, 124)]},   # drought-stressed, greyer
            {"height": 1.4, "wide": 6.0, "melons": (4, 7), "sand": 0.65, "drift": 0.5},
        ]}),
    # Cornulaca monacantha and the Sahara's spiny chenopod scrub: a low, lumpy, irregular grey-green cushion of spine-tipped twigs on the sand
    "cornulaca": ("shrub", "S", 5, {
        "bushes": (2, 3), "across": 0.35, "deep": 0.15, "ends": 0.35, "vary": 0.4,
        "bush": {"height": 0.55, "wide": 0.95, "leaves": CORNULACA, "wood": KAROO_WOOD, "stems": 14, "count": 9000, "leaf_long": 0.02, "shape": "lance", "habit": "any", "outline": "round",
                 "leaf": {"wide": 0.005, "spread": 0.035}, "girth": 0.02, "pipe": 2.1, "splay": 0.9, "gnarl": 0.5, "wave": 0.15, "dense": 1.2, "dead": 0.5, "twig": 0.003, "leafy": 16.0, "up": 0.15,
                 "crown": {"from": 1.4, "clumps": 14, "clump": 0.12, "shell": 0.8, "points": 1000}},
        "looks": [
            {},
            {"bushes": (1, 2), "bush": {"height": 0.75, "wide": 0.8, "count": 11000}},
            {"bushes": (3, 4), "across": 0.5, "bush": {"height": 0.35, "count": 6000}},
            {"bush": {"leaves": CORNULACA_DRY, "dead": 0.8, "count": 7000}},                         # the long dry: straw-grey, half its twigs dead
            {"bushes": (2, 2), "across": 0.25, "bush": {"height": 0.6, "wide": 1.1, "leaves": CORNULACA_DRY}},
        ]}),
    # ---- shrubs ----
    # Pentzia incana and the Karoo's dwarf shrubs: many small, twiggy, grey-green bushes, never tidy; yellow button flowers after rain
    "karoo_bush": ("shrub", "M", 5, {
        "bushes": (4, 6), "across": 1.0, "deep": 0.3, "ends": 0.35, "vary": 0.45,
        "bush": {"height": 0.45, "wide": 0.75, "leaves": KAROO, "wood": KAROO_WOOD, "stems": 9, "count": 3200, "leaf_long": 0.012, "shape": "lance", "habit": "up", "outline": "round",
                 "leaf": {"wide": 0.006, "spread": 0.03}, "girth": 0.02, "splay": 0.8, "gnarl": 0.45, "wave": 0.15, "dense": 1.1, "dead": 0.6, "twig": 0.003, "leafy": 14.0, "up": 0.25,
                 "crown": {"from": 1.2, "clumps": 12, "clump": 0.12, "shell": 0.75, "points": 900}},
        "looks": [
            {},
            {"blooms": [{"kind": "berry", "share": 0.35, "size": 0.012, "most": 3, "colours": [(226, 190, 40), (246, 220, 100)]}]},
            {"bushes": (5, 7), "across": 1.3, "bush": {"height": 0.35, "count": 2400}},
            {"bushes": (3, 4), "across": 0.7, "bush": {"height": 0.6, "count": 4000, "leaves": [(70, 72, 56), (126, 126, 100), (180, 178, 146)]}},   # the long dry
            {"bush": {"dead": 1.1, "count": 2200}, "bushes": (3, 5)},
        ]}),
    # Rhigozum trichotomum (driedoring): a stiff, grey, spiny shrub of twigs forking in threes, sparse tiny leaves, white flowers after rain
    "rhigozum": ("shrub", "M", 5, {
        "bushes": (1, 2), "across": 0.4, "deep": 0.15, "ends": 0.2, "vary": 0.25,
        "bush": {"height": 1.3, "wide": 0.6, "leaves": RHIGOZUM_LEAF, "wood": RHIGOZUM_WOOD, "stems": 9, "count": 2400, "leaf_long": 0.013, "shape": "oval", "habit": "any", "outline": "round",
                 "leaf": {"wide": 0.008, "spread": 0.025}, "girth": 0.026, "pipe": 2.0, "splay": 0.75, "gnarl": 0.5, "wave": 0.02, "dense": 0.7, "dead": 0.4, "twig": 0.0025, "leafy": 8.0, "up": 0.15, "step": 0.018,
                 "crown": {"from": 0.8, "clumps": 10, "clump": 0.13, "shell": 0.9, "points": 900}},
        "looks": [
            {},
            {"blooms": [{"kind": "berry", "share": 0.4, "size": 0.025, "where": "twigs", "leafy": 6.0, "most": 2, "colours": [(240, 238, 226), (252, 250, 244)]}], "bush": {"count": 2600}},   # after rain
            {"bush": {"count": 500, "height": 1.1, "wide": 0.7}},                                                                     # bare in drought
            {"bush": {"height": 1.6, "wide": 0.55, "count": 1800}, "bushes": (2, 3), "across": 0.6},
            {"bush": {"count": 1200, "height": 0.9}, "bushes": (2, 2), "across": 0.35},
        ]}),
    # Boscia senegalensis and the Sahel's small evergreen shrubs: a dense, scruffy, leathery grey-green bush, several stems, often browsed ragged below
    "boscia_shrub": ("shrub", "M", 5, {
        "bushes": (1, 2), "across": 0.4, "deep": 0.2, "ends": 0.2, "vary": 0.3,
        "bush": {"height": 1.7, "wide": 0.6, "leaves": BOSCIA, "wood": BOSCIA_WOOD, "stems": 7, "count": 16000, "leaf_long": 0.035, "shape": "oval", "habit": "any", "outline": "round",
                 "leaf": {"wide": 0.016, "spread": 0.035}, "girth": 0.05, "splay": 0.7, "gnarl": 0.35, "wave": 0.12, "dense": 1.3, "dead": 0.3, "twig": 0.004, "leafy": 10.0, "up": 0.2,
                 "crown": {"from": 1.6, "clumps": 12, "clump": 0.14, "shell": 0.8, "points": 1200}},
        "looks": [
            {},
            {"bush": {"height": 1.2, "wide": 0.7, "count": 11000}},
            {"bush": {"height": 2.2, "wide": 0.55, "count": 20000}, "bushes": (2, 2), "across": 0.5},
            {"bush": {"height": 1.5, "outline": "umbrella", "count": 13000}, "blooms": [{"kind": "berry", "share": 0.2, "size": 0.014, "most": 4, "colours": [(214, 196, 90), (236, 220, 130)]}]},   # fruiting
            {"bush": {"height": 1.4, "count": 9000, "dead": 0.6}, "bushes": (1, 1)},
        ]}),
    # Commiphora (myrrh): a short swollen trunk with papery peeling bark, stiff, spiny, tangled branches, leafless most of the year
    "commiphora": ("sa_tree_broadleaf", "M", 5, each(leafy, dict(bark=COMMIPHORA_BARK, leaves=COMMIPHORA_LEAF, outline="sa_table", clumps=10, cover=0.8, up=-0.02, dense=0.6, gnarl=0.5, wave=0.02,
                                                                  lean=0.06, flare=0.7, pipe=2.3, twig=0.006, step=0.022, kill=2.4, wood_light=0.6, dead=0.35, peel=[COMMIPHORA_PEEL, 3.0],
                                                                  crown={"clump": 0.12, "shell": 0.9, "flat": 0.45, "from": 0.6, "points": 900}, leaf={"long": 0.05, "wide": 0.03, "spread": 0.015}),
        dict(height=3.5, girth=0.45, wide=0.62, bole=0.25, count=0),
        dict(height=4.5, girth=0.55, wide=0.45, bole=0.3, count=500, skew=0.15),                                              # a flush of leaves after the short rains
        dict(height=2.5, girth=0.4, wide=0.55, bole=0.18, trunks=2, fan=True, stems_spread=0.03, splay=0.4, count=0),
        dict(height=3.0, girth=0.42, wide=0.5, bole=0.22, cover=2.2, tilt=0.06),                                               # in full leaf, the rains
        dict(height=5.0, girth=0.65, wide=0.42, bole=0.32, count=0, skew=-0.2))),
    # ---- fynbos ----
    # Protea cynaroides: a stiff, sparse, leathery shrub with huge pink crowned flower heads; and the tall waboom-like proteas with cream cups
    "king_protea": ("af_ground_protea", "M", 5, {
        "bush": {"height": 0.95, "wide": 0.6, "leaves": PROTEA_LEAF, "wood": PROTEA_WOOD, "stems": 6, "count": 1300, "leaf_long": 0.08, "shape": "oval", "habit": "up", "outline": "round",
                 "leaf": {"wide": 0.036, "spread": 0.02, "odd": [(0.12, (150, 70, 60), "any")]}, "girth": 0.04, "splay": 0.6, "gnarl": 0.25, "wave": 0.1, "dense": 1.0, "dead": 0.3, "twig": 0.008, "leafy": 6.0, "up": 0.5,
                 "crown": {"from": 1.2, "clumps": 9, "clump": 0.14, "shell": 0.85, "points": 700}},
        "heads": (3, 5), "size": 0.3, "bracts": [(150, 50, 70), (214, 110, 130), (246, 190, 196)],
        "looks": [
            {},
            {"bush": {"height": 1.4, "count": 900}, "heads": (4, 6), "size": 0.32},
            {"bush": {"height": 0.8, "count": 400}, "heads": (2, 3), "size": 0.26, "bracts": [(170, 110, 100), (226, 186, 170), (250, 230, 216)], "dome": [(170, 150, 140), (224, 212, 200), (248, 242, 234)]},   # a pale form
            {"bush": {"height": 1.0, "count": 600}, "heads": (2, 4), "bracts": [(140, 30, 50), (200, 70, 96), (236, 150, 164)]},          # deep red
            # the waboom (Protea nitida) and its kin: a gnarled small tree of grey-blue leaves, cream cups
            {"bush": {"height": 3.2, "wide": 0.5, "leaves": WABOOM_LEAF, "wood": WABOOM_WOOD, "stems": 2, "count": 4000, "leaf_long": 0.1, "leaf": {"wide": 0.035}, "outline": "round",
                      "girth": 0.2, "gnarl": 0.4, "crown": {"from": 0.8, "clumps": 14, "shell": 0.85}, "dense": 1.3}, "above": 0.5,
             "head": "cup", "heads": (5, 8), "size": 0.08, "bracts": [(170, 160, 110), (220, 214, 170), (246, 242, 214)]},
        ]}),
    # Erica and the fine-leaved fynbos shrubs: bushy heath, needle leaves, small tube flowers in pink, white or red
    "fynbos_heath": ("shrub", "M", 5, {
        "bushes": (2, 3), "across": 0.5, "deep": 0.2, "ends": 0.3, "vary": 0.4,
        "bush": {"height": 1.0, "wide": 0.55, "leaves": HEATH, "wood": HEATH_WOOD, "stems": 10, "count": 17000, "leaf_long": 0.014, "shape": "lance", "habit": "up", "outline": "round",
                 "leaf": {"wide": 0.005, "spread": 0.03}, "girth": 0.02, "pipe": 2.1, "splay": 0.75, "gnarl": 0.4, "wave": 0.14, "dense": 1.3, "dead": 0.4, "twig": 0.003, "leafy": 16.0, "up": 0.35,
                 "crown": {"from": 1.2, "clumps": 18, "clump": 0.09, "shell": 0.7, "points": 1100}},
        "blooms": [{"kind": "bells", "share": 0.35, "size": 0.014, "where": "twigs", "leafy": 16.0, "colours": [(220, 90, 140), (240, 150, 186)]}],
        "looks": [
            {},
            {"blooms": [{"kind": "berry", "share": 0.6, "size": 0.012, "where": "twigs", "leafy": 16.0, "most": 4, "colours": [(240, 232, 236), (252, 250, 250)]}]},   # white
            {"blooms": [{"kind": "bells", "share": 0.4, "size": 0.02, "where": "twigs", "leafy": 16.0, "colours": [(200, 40, 40), (236, 90, 70)]}], "bush": {"height": 1.4, "wide": 0.45}},   # red tubes
            {"bush": {"height": 0.6, "wide": 0.7, "count": 11000}, "bushes": (3, 4), "across": 0.6, "blooms": [{"kind": "berry", "share": 0.7, "size": 0.01, "where": "twigs", "leafy": 16.0, "most": 5, "colours": [(196, 80, 150), (236, 140, 196)]}]},
            {"blooms": [], "bush": {"height": 1.2, "leaves": [(40, 46, 26), (90, 98, 56), (150, 154, 100)]}},   # out of flower, summer-dry
        ]}),
    # ---- swamp ----
    # Cyperus papyrus: tall smooth three-sided stems, each topped by a big green mop of fine rays; stands in the Sudd, the Okavango, Lake Victoria
    "papyrus": ("af_ground_papyrus", "M", 5, {
        "height": 4.0, "stems": (40, 52), "across": 1.4, "deep": 0.7, "thick": 0.04, "umbel": 0.7, "rays": 340, "ray": 0.0034,
        "stem": [(56, 96, 40), (136, 172, 90)], "colours": [(36, 70, 28), (86, 132, 50), (164, 200, 96)], "old": 0.1,
        "looks": [
            {},
            {"stems": (55, 70), "across": 2.0, "height": 4.6, "flowers": 0.3},
            {"stems": (22, 28), "across": 0.9, "height": 3.2},
            {"stems": (36, 46), "height": 4.2, "old": 0.25, "flowers": 0.25},
            {"stems": (30, 40), "across": 1.2, "height": 5.0, "umbel": 0.8},
        ]}),
    # ---- crops ----
    # Manihot esculenta: thin, knobbly grey stems forked near the top, palmate leaves on long red stalks in a loose crown; village plots
    "cassava": ("af_ground_cassava", "M", 5, {
        "plants": (2, 3), "across": 0.6, "deep": 0.3, "height": 2.2, "stems": (1, 3), "thick": 0.028, "leaves": 9, "petiole": 0.25, "lobe": 0.15,
        "stem": [(92, 84, 72), (176, 168, 150)], "stalk": (176, 70, 56), "colours": [(18, 48, 22), (52, 100, 44), (128, 168, 84)], "young": [(80, 60, 40), (140, 110, 60), (190, 160, 90)],
        "looks": [
            {},
            {"height": 2.8, "plants": (2, 2), "leaves": 11},
            {"height": 1.5, "plants": (3, 4), "stems": (1, 2), "leaves": 7},                                                         # a young plot
            {"height": 2.4, "leaves": 5, "yellow": 0.25, "colours": [(40, 56, 26), (92, 116, 54), (160, 176, 96)]},                 # the dry season, leaves thinning
            {"height": 3.0, "plants": (1, 2), "stems": (2, 3), "leaves": 12, "stalk": (200, 110, 70)},
        ]}),
    # Sorghum bicolor: Guinea-race landraces 3-4 m, broad maize-like leaves, a compact red-brown or a loose nodding grain head on top
    "sorghum": ("af_ground_cereal", "M", 5, {
        "plants": (6, 8), "across": 1.0, "deep": 0.3, "height": 3.5, "tillers": (1, 2), "thick": 0.03, "joint": 0.24, "leaf": 0.9, "leaf_wide": 0.085, "neck": 0.18,
        "colours": [(26, 66, 30), (62, 120, 50), (136, 180, 86)], "fired": [(110, 100, 46), (170, 156, 80), (214, 200, 120)], "rib": [(70, 110, 56), (120, 160, 92), (176, 204, 136)],
        "stalk": [(70, 104, 50), (140, 160, 90)], "head": "sorghum", "head_long": 0.24, "head_wide": 0.14, "grain": [(80, 30, 20), (150, 64, 36), (200, 110, 64)],
        "looks": [
            {},
            {"loose": 0.8, "head_long": 0.5, "head_wide": 0.16, "grain": [(90, 60, 30), (170, 130, 70), (220, 190, 120)], "height": 3.8, "goose": 0.4},   # Guinea sorghum: loose, nodding, pale grain
            {"height": 2.8, "plants": (7, 9), "grain": [(110, 40, 26), (176, 80, 44), (220, 140, 90)]},
            {"dry": True, "height": 3.3, "colours": [(120, 96, 58), (186, 160, 106), (228, 210, 160)], "rib": [(150, 124, 80), (206, 180, 130), (236, 220, 180)], "stalk": [(130, 100, 64), (196, 170, 120)],
             "grain": [(70, 30, 20), (130, 56, 34), (176, 96, 60)]},
            {"dry": True, "cut": True, "height": 3.0, "colours": [(120, 96, 58), (186, 160, 106), (228, 210, 160)], "rib": [(150, 124, 80), (206, 180, 130), (236, 220, 180)], "stalk": [(130, 100, 64), (196, 170, 120)]},   # stalks left after the harvest
        ]}),
    # Cenchrus americanus (pearl millet): Sahel landraces about 3 m, tillering, narrow leaves, a long slim candle of grain on every stalk
    "pearl_millet": ("af_ground_cereal", "M", 5, {
        "plants": (5, 7), "across": 0.95, "deep": 0.3, "height": 3.0, "tillers": (3, 5), "thick": 0.022, "joint": 0.22, "leaf": 0.85, "leaf_wide": 0.048, "neck": 0.25, "droop": 1.2,
        "colours": [(36, 70, 34), (80, 126, 60), (150, 182, 100)], "fired": [(110, 100, 46), (170, 156, 80), (214, 200, 120)], "rib": [(80, 116, 64), (130, 166, 100), (186, 210, 146)],
        "stalk": [(80, 104, 56), (150, 160, 100)], "head": "millet", "head_long": 0.45, "head_wide": 0.035, "grain": [(90, 84, 70), (150, 142, 116), (200, 194, 168)],
        "looks": [
            {},
            {"head_long": 0.6, "height": 3.3, "grain": [(110, 90, 60), (166, 144, 100), (214, 196, 150)]},
            {"height": 2.2, "tillers": (2, 3), "head_long": 0.35, "colours": [(30, 76, 30), (70, 136, 54), (140, 190, 96)]},
            {"dry": True, "height": 2.8, "colours": [(120, 100, 64), (184, 164, 114), (226, 212, 168)], "rib": [(150, 124, 80), (206, 180, 130), (236, 220, 180)], "stalk": [(130, 108, 70), (200, 180, 130)],
             "grain": [(100, 90, 70), (156, 146, 116), (200, 194, 164)]},
            {"plants": (6, 8), "tillers": (2, 4), "headed": 0.85, "head_long": 0.5},
        ]}),
    # ---- things ----
    # a Sahel or Dogon granary: a small mud store on stones under a conical straw hat; and the round thatched hut
    "granary": ("af_ground_granary", "M", 6, {
        "form": "round", "wide": 1.5, "wall": 1.3, "roof": 1.3, "legs": 0.3, "red": 0.3,
        "looks": [
            {},
            {"form": "square", "wide": 1.3, "wall": 1.4, "roof": 1.2, "legs": 0.35, "red": 0.1, "stone": "sandstone", "stone_look": {"pale": 0.6}},   # Dogon
            {"form": "hut", "wide": 3.2, "wall": 1.7, "roof": 2.0, "legs": 0.0, "red": 0.5, "eave": 1.22, "knot": 0.35},
            {"wide": 1.1, "wall": 1.0, "roof": 0.9, "legs": 0.25, "pale": 0.5, "red": 0.0, "old": 0.8, "taper": 0.85},
            {"form": "hut", "wide": 3.8, "wall": 1.9, "roof": 2.3, "legs": 0.0, "red": 0.2, "eave": 1.2, "old": 0.7, "knot": 0.4},
            {"wide": 1.8, "wall": 1.6, "roof": 1.2, "legs": 0.4, "red": 0.6, "stone": "granite"},
        ]}),
    # a weathered piste marker: an oil drum painted in faded bands, or a cairn of the place's stones with a stick
    "road_marker": ("af_ground_marker", "S", 6, {
        "form": "drum", "colours": [(196, 44, 36), (236, 230, 220)], "bands": 4, "wear": 0.5,
        "looks": [
            {"stones": 5},
            {"form": "cairn", "height": 1.0, "base": 0.5, "stone": 0.14, "stuff": "sandstone", "look": {"red": 0.6}, "stick": (130, 110, 84)},
            {"colours": [(30, 30, 30), (236, 232, 222)], "bands": 2, "wear": 0.7, "on_top": 3},
            {"colours": [(220, 180, 40), (40, 36, 34)], "bands": 4, "wear": 0.8, "drums": 2, "stones": 4},
            {"form": "cairn", "height": 1.2, "base": 0.55, "stone": 0.15, "stuff": "basalt", "look": {"lichen": 0.1}, "stick": (236, 232, 222), "rag": (200, 40, 40)},
            {"colours": [(196, 44, 36), (236, 230, 220)], "bands": 6, "wear": 0.9, "stones": 8, "stuff": "granite"},
        ]}),
}

PAINTERS = {
    "af_ground_nara": {"grow": nara, "sway": 0.004, "lies": False},
    "af_ground_protea": {"grow": protea, "sway": 0.012, "lies": False},
    "af_ground_papyrus": {"grow": papyrus, "sway": 0.03, "lies": False},
    "af_ground_cassava": {"grow": cassava, "sway": 0.02, "lies": False},
    "af_ground_cereal": {"grow": cereal, "sway": 0.03, "lies": False},
    "af_ground_granary": {"grow": granary, "sway": 0.0, "lies": False},   # a house stands upright whatever the slope
    "af_ground_marker": {"grow": marker, "sway": 0.0, "lies": False},
}
