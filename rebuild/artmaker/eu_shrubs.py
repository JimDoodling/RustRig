"""Europe's shrubs, heaths and dwarf shrubs (eu_shrubs).

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). As in na_ground.py, a kind's `looks` are one set of changes to its settings for each
picture, taken in turn by the picture's number, so its pictures differ in size, age and season (heather purple
in August and rust-brown the rest of the year, hawthorn white in May and red with haws in autumn); tree-like
kinds made with na_broadleaf's leafy and each have one tree of their own for each picture instead.

Painters reused: na_ground's "mat" (heather, lingonberry, crowberry, thyme: lumpy cushions of tiny leaves or
needle sprays with berries and flowers dotted on them) and "shrub" (wood.py's shrubs alone or as a thicket,
with na_ground's blooms: trusses, bells, berries, catkins), sa_ground's "sa_ground_hummock" (gorse: the neneo's
lumpy spiny dome, several heaps of unequal size run together), jp_conifers' "jp_creeping_pine" (mountain pine:
the haimatsu's mat of upturned needle brushes, taller here), na_conifers' "juniper_conifer" (dwarf juniper),
sa_trees' "sa_tree_broadleaf" (hawthorn, strawberry tree, elder: wood.py's tree with na_broadleaf's lean,
tilt and skew, sa_trees' wind flag and peeling bark).
One painter is this module's own:
  eu_shrub_wands  broom and retama: a few short woody stems at the foot that break at once into hundreds of
                  long thin green switches, nearly leafless, held up in a sheaf (broom) or arching out and
                  hanging at their tips in a fountain (retama), with pea flowers strung along their upper
                  parts and pods. wood.py's leafy crown cannot make this: the switches themselves are the
                  plant.

Sizes are real, in metres, from the reviewed research (muse-bridge/reviewed/2026-12-10-europe-plants-side-on-
v2.csv and .md with the critics' notes): heather 0.35 m (0.2-0.5), bell heather 0.4 m (0.15-0.6), cross-leaved
heath 0.3 m, gorse about 2 m (BSBI; to 4), bilberry 0.3 m (0.1-0.5), lingonberry 0.2 m, crowberry 0.15 m,
mountain pine 2 m (the eastern krummholz subspecies, 1-4 m; not the 25 m tree of the Pyrenees), dwarf juniper
0.5 m high and to 3 m across (InfoFlora), alpenrose 1 m (to 1.5), hazel 5 m (3-8 m stools), hawthorn 10 m
free-grown (the hedge's 2-5 m is a managed size and is not drawn; the free hedgerow tree is drawn 5-7 m),
blackthorn 5 m free-grown, sea buckthorn 3 m (2-5), creeping willow 0.5 m (an estimate: dune forms are low),
kermes oak 1.5 m (1-6), strawberry tree 5 m (4-7), mastic 3 m (1-5), rosemary 1.5 m (upright 1.2-1.8), French
lavender 0.5 m (0.3-1), Montpellier cistus 1 m by 1.5 m and grey-leaved cistus 1 m, thyme 0.25 m by 0.4 m,
retama 2 m (1.5-2), oleander 3 m (2-6, Kew), wormwood 1 m (0.4-1.2). Not in the table, and so my own judgement
from floras and photographs: broom 2 m (1-3), dog rose 2.5 m (canes 1-3 m, to 5 m scrambling through hedges),
elder 6 m (to 10), the upright lowland juniper 4 m (to 6; the "column" of southern English and north German
heaths), and the hawthorn's wind-bent coast and moor form 3-5 m. Crown widths not given, stem counts, leaf
and flower sizes, and every colour (dark, middle, sunlit) are judged from photographs of the wild plants.

Merged and dropped: Erica cinerea and E. tetralix are one kind, bell_heather (two of its pictures are the
grey-green, pale-pink cross-leaved heath of wet heath); side-on at road distance they differ only in colour.
Every other kind asked for is here."""
import numpy as np

import na_ground as ng
import plants
from paint import Plant
from na_broadleaf import each, leafy
from wood import SKY, SUN
import wood

# an upright juniper's ragged flame: widest a little above the foot, tapering unevenly to a point (the critic's)
wood.CROWNS.setdefault("eu_shrub_flame", lambda t: np.interp(t, [0.0, 0.15, 0.35, 0.6, 0.85, 1.0], [0.6, 0.95, 1.0, 0.78, 0.45, 0.08]))

_tones, _far, _look = ng._tones, ng._far, ng._look


# ---- the eu_shrub_wands painter ----

def wands(rng: np.random.Generator, spec: dict) -> Plant:
    """Broom and retama. `stems` [fewest, most] short woody stems (`bark` colours) rise to `base` share of the
    height and break into `wands` long green switches (`colours`), each leaning out by up to `spread` radians
    from upright (the outer ones most), curving further out by `arch` radians toward its tip (a retama's hang
    over), forking `fork` times on average. Lit as a sheaf: brightest on its sunny upper side, dark in its
    heart. `flowers` [share of a switch's upper part in flower, colour, size, how many to a metre] strings pea
    flowers along the switches; `pods` [how many to a metre, colour, length] hangs pods from them; `leaves`
    [how many to a metre, colours, size] dots small leaves along them."""
    s = _look(spec)
    plant = Plant()
    high = s["height"] * rng.uniform(0.9, 1.08)
    half = s["wide"] * 0.5 * rng.uniform(0.88, 1.12)
    deep = half * 0.8
    bark = s["bark"]
    feet = []
    fewest, most = s.get("stems", (3, 6))
    for k in range(int(rng.integers(fewest, most + 1))):
        foot = np.array([rng.normal(0.0, half * s.get("foot", 0.08)), 0.0, rng.normal(0.0, half * s.get("foot", 0.08))])
        lean = rng.normal(0.0, s.get("splay", 0.3))
        top_y = high * s.get("base", 0.2) * rng.uniform(0.5, 1.2)
        top = foot + np.array([np.sin(lean) * top_y, top_y, rng.normal(0.0, 0.05) * top_y])
        thick = s.get("girth", 0.04) * rng.uniform(0.6, 1.1)
        mid = (foot + top) * 0.5 + np.array([rng.normal(0.0, 0.05) * top_y, 0.0, 0.0])
        plant.line(top[2] - 0.5, [foot[:2], mid[:2], top[:2]], thick, _tones(bark, 0.35 + 0.2 * rng.uniform()))
        plant.line(top[2] - 0.5 + 1e-4, [foot[:2] + np.array([-thick * 0.25, 0.0]), mid[:2] + np.array([-thick * 0.25, 0.0]), top[:2] + np.array([-thick * 0.2, 0.0])], thick * 0.35, _tones(bark, 0.8))
        feet.append((foot, top))
    spread, arch = s.get("spread", 0.5), s.get("arch", 0.2)
    colours = s["colours"]
    flowers, pods, leaves = s.get("flowers"), s.get("pods"), s.get("leaves")
    jobs = []
    for k in range(s["wands"]):
        foot, top = feet[k % len(feet)]
        start = foot + (top - foot) * rng.uniform(s.get("rise", 0.45), 1.0) + rng.normal(0.0, 0.03, 3) * high
        start[1] = max(start[1], 0.02)
        u = rng.uniform(0.0, 1.0)
        theta = spread * np.sqrt(u) * rng.uniform(0.8, 1.1)
        phi = rng.uniform(0.0, 2.0 * np.pi)
        long = (high - start[1]) * rng.uniform(0.7, 1.08) * (1.0 + 0.25 * u) / max(np.cos(theta * 0.8), 0.4)
        jobs.append((start, theta, phi, long, 0))
    while jobs:
        start, theta, phi, long, depth = jobs.pop()
        pieces = 9
        t = np.linspace(0.0, 1.0, pieces + 1)
        bend = theta + arch * t ** 2 * (0.6 + 0.8 * theta / max(spread, 1e-6)) + rng.normal(0.0, 0.04, pieces + 1).cumsum() * 0.5
        steps = np.stack([np.sin(bend) * np.cos(phi), np.cos(bend), np.sin(bend) * np.sin(phi)], axis=1) * (long / pieces)
        path = start + np.concatenate([[[0.0, 0.0, 0.0]], np.cumsum(steps[:-1], axis=0)])
        path[:, 1] = np.maximum(path[:, 1], 0.01)
        if depth < 2:
            for _ in range(rng.poisson(s.get("fork", 1.0) / (1 + depth))):
                n = int(rng.integers(2, pieces - 2))
                jobs.append((path[n], bend[n] + rng.uniform(0.1, 0.4), phi + rng.normal(0.0, 0.5), long * (1.0 - t[n]) * rng.uniform(0.6, 1.0), depth + 1))
        centre = np.array([0.0, high * 0.55, 0.0])
        out = path[-1] - centre
        out /= max(np.linalg.norm(out), 1e-6)
        heart = np.clip(np.linalg.norm((path[-1] - centre) / np.array([half, high * 0.5, deep])), 0.0, 1.2)
        lit = float(np.clip(0.2 + 0.45 * heart + 0.35 * (out @ SUN) + rng.normal(0.0, 0.1), 0.0, 1.0))
        z = float(path[-1, 2])
        back = np.clip(-z / deep, 0.0, 1.0)
        wide = s.get("wand", 0.006) * rng.uniform(0.8, 1.2) * (0.7 ** depth)
        for n in range(pieces):
            tone = _far(_tones(colours, lit * (0.6 + 0.4 * t[n + 1])) * rng.normal(1.0, 0.03), back)
            plant.line(z + 1e-5 * n, [path[n, :2], path[n + 1, :2]], wide * (1.0 - 0.65 * t[n]), tone)
        if leaves:
            for _ in range(rng.poisson(leaves[0] * long)):
                a = rng.uniform(0.15, 1.0) * pieces
                at = path[int(a), :2] + (path[min(int(a) + 1, pieces), :2] - path[int(a), :2]) * (a % 1.0)
                plant.disc(z + 2e-4, at + rng.normal(0.0, leaves[2] * 0.6, 2), leaves[2] * rng.uniform(0.6, 1.1), _far(_tones(leaves[1], lit + rng.normal(0.0, 0.1)), back), sides=5, squash=rng.uniform(0.5, 0.9), turn=rng.uniform(0.0, 3.1))
        if flowers and rng.uniform() < flowers[0] * (0.5 + lit):
            colour = np.array(flowers[1], np.float64)
            for _ in range(rng.poisson(flowers[3] * long)):
                a = rng.uniform(s.get("bloom_from", 0.35), 1.0) ** 0.7 * pieces
                at = path[min(int(a), pieces), :2] + (path[min(int(a) + 1, pieces), :2] - path[min(int(a), pieces), :2]) * (a % 1.0)
                tone = _far(colour * (0.6 + 0.45 * lit) * rng.normal(1.0, 0.05), back)
                size = flowers[2] * rng.uniform(0.7, 1.2)
                place = at + rng.normal(0.0, size * 0.5, 2)
                plant.disc(z + 3e-4, place, size, tone, sides=6, squash=rng.uniform(0.7, 1.0), turn=rng.uniform(0.0, 3.1))
                if lit > 0.45:
                    plant.disc(z + 4e-4, place + np.array([-0.3, 0.3]) * size, size * 0.45, np.minimum(tone * 1.15 + 18.0, 255.0), sides=5)
        if pods:
            for _ in range(rng.poisson(pods[0] * long)):
                a = rng.uniform(0.3, 1.0) * pieces
                at = path[min(int(a), pieces), :2]
                way = rng.uniform(-2.6, -0.5) if rng.uniform() < 0.5 else rng.uniform(-2.6, -0.5) + np.pi * 0.0
                end = at + np.array([np.cos(way), np.sin(way)]) * pods[2] * rng.uniform(0.7, 1.1)
                plant.line(z + 3e-4, [at, end], pods[2] * 0.16, _far(np.array(pods[1], np.float64) * (0.7 + 0.4 * lit), back))
    return plant


PAINTERS = {
    "eu_shrub_wands": {"grow": wands, "sway": 0.03, "lies": False},
}


# ---- colours: dark, middle, sunlit ----
# heath
CALLUNA_GREEN = [(32, 40, 24), (70, 82, 46), (126, 136, 82)]
CALLUNA_BROWN = [(46, 30, 22), (98, 66, 44), (150, 112, 78)]       # the rust-brown of a moor most of the year
CALLUNA_FLOWER = [(96, 36, 86), (166, 76, 150), (216, 136, 200)]    # the August purple
CALLUNA_WHITE = [(110, 104, 106), (196, 186, 192), (240, 234, 238)]
ERICA_DARK = [(18, 30, 18), (44, 62, 36), (98, 116, 70)]
ERICA_GREY = [(52, 62, 56), (104, 118, 104), (166, 178, 158)]       # cross-leaved heath: grey-green, downy
HEATH_TWIG = {"colours": [(52, 38, 30), (94, 72, 56), (140, 114, 92)]}
GORSE = [(10, 24, 12), (30, 58, 26), (88, 118, 54)]
GORSE_DRY = (120, 108, 70)
GORSE_WOOD = {"colours": [(50, 42, 34), (92, 80, 66), (136, 122, 104)]}
BROOM_STEM = [(10, 28, 12), (30, 66, 28), (84, 126, 54)]
BROOM_BARK = [(40, 46, 28), (84, 92, 56), (130, 138, 96)]
RETAMA_STEM = [(50, 64, 50), (110, 128, 100), (184, 198, 166)]       # grey-green, silky
RETAMA_BARK = [(60, 54, 44), (110, 100, 84), (160, 150, 130)]
BILBERRY = [(24, 56, 24), (64, 120, 44), (138, 186, 86)]
BILBERRY_TWIG = {"colours": [(30, 70, 30), (66, 120, 50), (120, 170, 86)]}   # the green angular twigs
BILBERRY_RED = [(66, 22, 22), (124, 48, 38), (168, 92, 60)]   # autumn: a dull wine-red and russet, not a scarlet: it reads as a blaze of colour from far off, not as red paint
LINGON = {"colours": [(10, 30, 16), (30, 70, 34), (96, 140, 76)], "size": 0.011, "count": 900, "dots": [0.03, (196, 28, 34), 0.006], "twigs": [8, 0.06, (80, 60, 44), 6]}
LINGON_FLOWER = {**LINGON, "dots": [0.04, (246, 220, 226), 0.006]}
LINGON_RED = {**LINGON, "colours": [(50, 22, 20), (104, 50, 36), (160, 100, 66)], "patch": [0.6, LINGON["colours"]]}
MOSS = {"colours": [(40, 56, 26), (96, 120, 50), (160, 176, 90)], "size": 0.008, "count": 700, "tall": 0.35, "share": 0.5}
CROWBERRY = {"kind": "needle", "colours": [(8, 20, 12), (26, 50, 28), (70, 98, 52)], "size": 0.008, "count": 1300, "dots": [0.02, (14, 12, 20), 0.006]}
CROWBERRY_BROWN = {**CROWBERRY, "colours": [(30, 24, 16), (66, 54, 34), (116, 100, 66)], "patch": [0.5, CROWBERRY["colours"]]}
# mountains
MUGO = [(6, 20, 12), (22, 50, 28), (72, 106, 58)]
MUGO_BARK = {"colours": [(34, 28, 26), (70, 60, 54), (114, 102, 92)]}
JUNIPER_BLUE = [(26, 42, 34), (70, 98, 80), (146, 168, 142)]
JUNIPER_UPRIGHT = [(16, 30, 24), (46, 70, 56), (112, 136, 114)]  # the lowland columns read darker, grey-green, at road distance       # Juniperus communis: blue-grey-green, white-banded needles
JUNIPER_WOOD = {"colours": [(60, 44, 36), (112, 88, 70), (164, 140, 116)], "marks": ("streak", [(46, 34, 28), (150, 124, 100)], 1.0)}
ALPENROSE = [(10, 30, 16), (32, 66, 34), (92, 124, 66)]
ALPENROSE_WOOD = {"colours": [(50, 40, 34), (98, 80, 66), (146, 126, 106)]}
# hedgerow and wood edge
HAZEL = [(24, 50, 22), (66, 112, 46), (146, 182, 90)]
HAZEL_GOLD = [(94, 78, 26), (168, 148, 56), (222, 204, 108)]
HAZEL_BARK = {"colours": [(70, 54, 42), (126, 104, 84), (178, 156, 130)], "marks": ("fleck", [(176, 160, 130), (96, 78, 62)], 0.6)}
HAWTHORN = [(16, 40, 18), (46, 88, 36), (116, 156, 72)]
HAWTHORN_BARK = {"colours": [(48, 42, 38), (96, 88, 80), (146, 136, 124)], "marks": ("streak", [(40, 34, 30), (124, 114, 104)], 0.7)}
BLACKTHORN = [(18, 36, 18), (48, 80, 38), (114, 146, 74)]
BLACKTHORN_WOOD = {"colours": [(18, 16, 16), (40, 36, 34), (74, 68, 64)]}
ROSE = [(20, 44, 22), (54, 96, 44), (126, 164, 88)]
ROSE_CANE = [(40, 60, 30), (92, 112, 56), (150, 160, 96)]
ELDER = [(18, 44, 20), (52, 96, 40), (124, 164, 80)]
ELDER_BARK = {"colours": [(66, 58, 46), (122, 110, 90), (176, 164, 140)], "marks": ("fleck", [(150, 134, 108), (80, 70, 56)], 1.0)}
SEA_BUCKTHORN = [(64, 76, 70), (130, 146, 134), (204, 214, 200)]   # narrow leaves silvery with scales
SEA_BUCKTHORN_WOOD = {"colours": [(40, 34, 30), (82, 72, 62), (130, 118, 104)]}
CREEPING_WILLOW = [(60, 76, 62), (122, 140, 116), (196, 206, 184)]
CREEPING_WILLOW_WOOD = {"colours": [(70, 48, 36), (124, 90, 66), (170, 136, 104)]}
# the Mediterranean
KERMES = [(16, 34, 18), (44, 74, 36), (106, 134, 70)]
KERMES_WOOD = {"colours": [(50, 44, 38), (94, 86, 76), (140, 130, 116)]}
ARBUTUS = [(12, 34, 16), (36, 76, 34), (100, 140, 70)]
ARBUTUS_BARK = {"colours": [(76, 34, 24), (136, 68, 46), (186, 112, 80)], "marks": ("streak", [(60, 26, 20), (160, 90, 62)], 0.6)}
ARBUTUS_PEEL = [(116, 76, 56), (150, 104, 76), (90, 54, 40)]
MASTIC = [(16, 34, 18), (42, 70, 34), (100, 128, 66)]
MASTIC_WOOD = {"colours": [(56, 48, 42), (104, 94, 82), (150, 140, 124)]}
ROSEMARY = [(40, 54, 42), (86, 106, 82), (156, 172, 140)]
ROSEMARY_WOOD = {"colours": [(66, 56, 46), (120, 106, 88), (172, 158, 136)]}
LAVENDER = [(58, 70, 58), (116, 132, 112), (184, 196, 172)]
LAVENDER_WOOD = {"colours": [(72, 62, 50), (126, 112, 94), (176, 164, 144)]}
CISTUS_DARK = [(14, 30, 16), (40, 64, 34), (98, 120, 66)]          # C. monspeliensis / ladanifer: dark, sticky, glossy
CISTUS_GREY = [(70, 80, 70), (138, 150, 132), (204, 212, 196)]     # C. albidus: whitish felt
CISTUS_WOOD = {"colours": [(56, 42, 34), (104, 82, 66), (150, 126, 104)]}
THYME = {"colours": [(40, 48, 38), (90, 102, 80), (156, 164, 136)], "size": 0.006, "count": 1000, "dots": [0.03, (196, 160, 196), 0.0045], "twigs": [10, 0.05, (110, 92, 74), 5]}
THYME_FLOWER = {**THYME, "dots": [0.22, (214, 176, 210), 0.005]}
THYME_DRY = {**THYME, "colours": [(64, 58, 44), (122, 112, 86), (180, 170, 136)]}
OLEANDER = [(16, 38, 22), (46, 86, 48), (112, 148, 98)]
OLEANDER_WOOD = {"colours": [(72, 70, 58), (128, 126, 108), (178, 176, 158)]}
WORMWOOD = [(84, 92, 86), (150, 160, 150), (214, 220, 210)]
WORMWOOD_WOOD = {"colours": [(90, 90, 80), (150, 148, 132), (200, 198, 182)]}
WORMWOOD_DEAD = [(84, 72, 54), (140, 124, 96), (190, 176, 146)]


HAWTHORN_FLOWER = (246, 244, 236)
HAWS = (170, 26, 26)
DRY = (150, 110, 70)


# ---- shared settings ----
def _heath_mat(covers, **more):
    return {"wide": 1.3, "height": 0.35, "deep": 0.25, "lumps": (5, 7), "dense": 1.5, "mixed": 0.2, "runners": 30, "covers": covers, **more}


CALLUNA = {"kind": "needle", "colours": CALLUNA_GREEN, "size": 0.009, "count": 1400, "tall": 1.0}
CALLUNA_PURPLE = {**CALLUNA, "colours": CALLUNA_FLOWER, "patch": [0.3, CALLUNA_GREEN], "twigs": [10, 0.07, (80, 56, 44), 7]}
CALLUNA_RUST = {**CALLUNA, "colours": CALLUNA_BROWN, "patch": [0.25, CALLUNA_GREEN]}
CALLUNA_OLD = {**CALLUNA, "colours": [(30, 24, 20), (70, 58, 46), (120, 104, 84)], "patch": [0.3, CALLUNA_GREEN], "tall": 1.15}   # leggy old heather, grey-brown wood showing


KINDS = {
    # ---- heath and moor ----
    # Calluna vulgaris: a knee-high carpet of lumpy clumps of tiny scale-leaved shoots; purple in August, dark
    # green in early summer, rust-brown most of the year, leggy grey-brown when old
    "heather": ("mat", "S", 6, {
        **_heath_mat([CALLUNA_PURPLE, CALLUNA_PURPLE, CALLUNA]),
        "looks": [
            {},
            {"covers": [CALLUNA_RUST, CALLUNA_RUST, CALLUNA_OLD]},
            {"wide": 1.7, "height": 0.45, "lumps": (6, 8), "covers": [CALLUNA_PURPLE, CALLUNA_PURPLE, CALLUNA_PURPLE, CALLUNA]},
            {"wide": 1.0, "height": 0.25, "covers": [CALLUNA, CALLUNA_RUST]},
            {"wide": 1.5, "height": 0.5, "lumps": (4, 6), "covers": [CALLUNA_OLD, CALLUNA_RUST, CALLUNA_OLD]},
            {"covers": [CALLUNA_PURPLE, {**CALLUNA, "colours": CALLUNA_WHITE, "patch": [0.4, CALLUNA_GREEN]}, CALLUNA_RUST]},   # a white sport among the purple
        ]}),
    # Erica cinerea (dry heath and rocky banks): upright wiry shoots of dark needle leaves, the tops crowded with
    # crimson-purple bells; and E. tetralix of the wet heath: grey-green and downy, pale pink bells in a cluster
    "bell_heather": ("shrub", "S", 5, {
        "bushes": (3, 5), "across": 0.3, "deep": 0.12, "ends": 0.35, "vary": 0.35,
        "bush": {"height": 0.4, "wide": 0.55, "leaves": ERICA_DARK, "wood": HEATH_TWIG, "stems": 10, "count": 5000, "leaf_long": 0.012, "shape": "lance", "habit": "up", "outline": "round",
                 "leaf": {"wide": 0.004, "spread": 0.025}, "girth": 0.012, "pipe": 2.1, "splay": 0.6, "gnarl": 0.35, "wave": 0.12, "dense": 1.2, "dead": 0.3, "twig": 0.0025, "leafy": 16.0, "up": 0.4,
                 "crown": {"from": 1.2, "clumps": 14, "clump": 0.1, "shell": 0.7, "points": 900}},
        "blooms": [{"kind": "bells", "share": 0.35, "size": 0.012, "where": "twigs", "leafy": 8.0, "above": 0.4, "colours": [(160, 30, 96), (196, 60, 130)]}],
        "looks": [
            {},
            {"bush": {"height": 0.3, "wide": 0.7}, "bushes": (4, 6), "across": 0.4},
            {"bush": {"height": 0.5, "count": 6000}, "blooms": [{"kind": "bells", "share": 0.7, "size": 0.013, "where": "twigs", "leafy": 8.0, "above": 0.4, "colours": [(140, 24, 88), (186, 50, 120)]}]},
            {"bush": {"height": 0.3, "leaves": ERICA_GREY, "count": 3400, "habit": "any"},
             "blooms": [{"kind": "truss", "share": 0.4, "size": 0.02, "florets": 6, "colours": [(222, 160, 176), (196, 120, 140), (246, 210, 220)]}]},     # cross-leaved heath, wet heath
            {"bush": {"height": 0.25, "leaves": ERICA_GREY, "count": 2800, "habit": "any"}, "bushes": (3, 4), "blooms": []},
        ]}),
    # Ulex europaeus: a dense, impenetrable mass of rigid spiny green shoots, never one neat dome: lumps of
    # different heights run together, dead grey-brown patches, blazing yellow in spring
    "gorse": ("shrub", "M", 5, {
        "bushes": (7, 10), "across": 1.0, "deep": 0.6, "ends": 0.65, "vary": 0.6,
        "bush": {"height": 1.9, "wide": 0.3, "leaves": GORSE, "wood": GORSE_WOOD, "stems": 8, "count": 16000, "leaf_long": 0.04, "shape": "needle", "habit": "any", "outline": "round",
                 "leaf": {"wide": 0.007, "spread": 0.06, "odd": [(0.08, GORSE_DRY, "any")]}, "girth": 0.05, "splay": 0.7, "gnarl": 0.55, "wave": 0.15, "dense": 1.8, "dead": 0.45, "twig": 0.005,
                 "leafy": 10.0, "up": 0.3, "lean": 0.3, "crown": {"from": 0.5, "clumps": 9, "clump": 0.12, "shell": 0.95, "points": 1000, "flat": 0.55}},
        "blooms": [{"kind": "berry", "share": 0.9, "size": 0.035, "where": "twigs", "leafy": 10.0, "most": 7, "above": 0.2, "colours": [(250, 206, 24), (255, 236, 120)]}],
        "looks": [
            {},
            {"bushes": (3, 4), "across": 0.45, "bush": {"height": 1.5, "count": 20000}},
            {"bushes": (4, 5), "across": 1.3, "bush": {"height": 2.3, "count": 30000}, "blooms": [{"kind": "berry", "share": 0.15, "size": 0.022, "where": "twigs", "leafy": 10.0, "most": 3, "above": 0.25, "colours": [(240, 200, 40), (255, 230, 120)]}]},
            {"bushes": (3, 4), "across": 0.45, "bush": {"height": 1.2, "count": 14000, "dead": 0.8, "leaf": {"odd": [(0.25, GORSE_DRY, "any")]}}, "blooms": []},   # old and half dead, burnt-back
            {"bush": {"height": 1.7, "count": 24000}, "blooms": [{"kind": "berry", "share": 0.8, "size": 0.026, "where": "twigs", "leafy": 10.0, "most": 5, "above": 0.2, "colours": [(250, 210, 30), (255, 240, 130)]}]},
        ]}),
    # Cytisus scoparius: a sheaf of upright green switches from a short woody foot, almost leafless; in May a
    # blaze of yellow pea flowers all along them, black pods in late summer
    "broom": ("eu_shrub_wands", "M", 5, {
        "height": 2.0, "wide": 1.7, "wands": 520, "stems": (7, 10), "foot": 0.35, "base": 0.4, "rise": 0.45, "splay": 0.5, "girth": 0.05, "spread": 0.5, "arch": 0.15, "fork": 4.0, "wand": 0.008, "bloom_from": 0.05,
        "colours": BROOM_STEM, "bark": BROOM_BARK, "leaves": [18, BROOM_STEM, 0.006],
        "flowers": [0.75, (242, 206, 36), 0.013, 40],
        "looks": [
            {},
            {"height": 1.5, "wide": 1.5, "wands": 120, "flowers": [0.8, (246, 206, 24), 0.014, 45]},
            {"flowers": None, "pods": [7, (30, 26, 22), 0.045], "leaves": [50, BROOM_STEM, 0.008], "fork": 5.0},
            {"height": 2.4, "wide": 2.0, "wands": 600, "fork": 5.0, "arch": 0.3, "flowers": None, "leaves": [60, BROOM_STEM, 0.008], "pods": [4, (30, 26, 22), 0.045]},
            {"height": 1.1, "wide": 1.2, "wands": 90, "flowers": [0.7, (250, 220, 40), 0.013, 50]},
        ]}),
    # ---- the forest floor ----
    # Vaccinium myrtillus: a knee-high carpet of bright green angular twigs and small pale oval leaves; blue-black
    # berries in late summer, crimson in autumn, bare green twigs in winter
    "bilberry": ("shrub", "S", 5, {
        "bushes": (4, 6), "across": 0.45, "deep": 0.15, "ends": 0.3, "vary": 0.35,
        "bush": {"height": 0.3, "wide": 0.6, "leaves": BILBERRY, "wood": BILBERRY_TWIG, "stems": 9, "count": 1500, "leaf_long": 0.022, "shape": "oval", "habit": "any", "outline": "round",
                 "leaf": {"wide": 0.013, "spread": 0.02}, "girth": 0.008, "splay": 0.6, "dense": 0.8, "dead": 0.15, "twig": 0.003, "leafy": 12.0, "up": 0.45, "gnarl": 0.3,
                 "crown": {"from": 1.0, "clumps": 20, "clump": 0.08}},
        "looks": [
            {"blooms": [{"kind": "berry", "share": 0.12, "size": 0.012, "most": 2, "colours": [(30, 34, 70), (100, 110, 160)]}]},
            {},
            {"bush": {"leaves": BILBERRY_RED}},
            {"bush": {"count": 120, "height": 0.35}},                               # winter: the bare green twigs
            {"bush": {"height": 0.45, "wide": 0.5, "count": 2200}, "bushes": (3, 5)},
        ]}),
    # Vaccinium vitis-idaea: a low mat of small glossy dark leathery leaves, bunches of red berries in autumn
    "lingonberry": ("mat", "S", 5, {
        "wide": 1.0, "height": 0.2, "deep": 0.2, "lumps": (5, 7), "dense": 1.5, "mixed": 0.25, "runners": 30, "covers": [LINGON, LINGON, MOSS],
        "looks": [
            {},
            {"covers": [LINGON_FLOWER, LINGON_FLOWER, LINGON]},
            {"wide": 1.3, "height": 0.25, "lumps": (6, 8), "covers": [{**LINGON, "dots": [0.09, (200, 24, 30), 0.007]}, LINGON, MOSS]},
            {"wide": 0.8, "height": 0.13, "covers": [LINGON_RED, LINGON]},
            {"wide": 1.2, "covers": [LINGON, MOSS, {**LINGON, "dots": [0.06, (190, 30, 34), 0.007]}]},
        ]}),
    # Empetrum nigrum: a dark, almost black-green mat of tiny needle leaves on trailing stems, over moss and
    # rock, a few shiny black berries; browner where it is exposed
    "crowberry": ("mat", "S", 5, {
        "wide": 1.0, "height": 0.15, "deep": 0.2, "lumps": (6, 8), "dense": 1.6, "mixed": 0.2, "runners": 50, "covers": [CROWBERRY, CROWBERRY, MOSS],
        "looks": [
            {},
            {"wide": 1.3, "height": 0.18, "covers": [{**CROWBERRY, "dots": [0.06, (12, 10, 18), 0.007]}, CROWBERRY]},
            {"wide": 0.8, "height": 0.09, "covers": [CROWBERRY_BROWN, CROWBERRY]},
            {"wide": 1.2, "height": 0.12, "lumps": (7, 9), "covers": [CROWBERRY, MOSS, CROWBERRY_BROWN]},
            {"height": 0.2, "covers": [CROWBERRY]},
        ]}),
    # ---- the mountains ----
    # Pinus mugo subsp. mugo (Latschen, kosodrevina): a dense thicket of stems lying along the slope and turning
    # up, chest- to head-high, dark green brushes of paired needles; rarely the odd taller leader
    "mountain_pine": ("juniper_conifer", "W", 4, {**plants.gum(2.0, 0.14, MUGO_BARK, MUGO, "dome", 1.25, 0.03, 22, 60000, trunks=10, stems_spread=0.25, splay=1.05, lean=0.3, wave=0.14,
                                                          gnarl=0.45, up=0.35, dense=1.7, dead=0.12, flare=0.0, step=0.02,
                                                          crown={"clump": 0.16, "points": 2200, "shell": 0.85, "from": 2.0, "flat": 0.55},
                                                          leaf={"shape": "needle", "habit": "up", "long": 0.09, "wide": 0.012, "spread": 0.03, "odd": [(0.015, (150, 100, 60), "any")]}),
                                                  "each": [{}, {"height": 1.4, "crown": {"wide": 2.0, "clump": 0.2}, "trunks": 12},
                                                           {"height": 2.6, "crown": {"wide": 0.85}, "trunks": 8, "splay": 0.8, "up": 0.45},
                                                           {"height": 1.0, "crown": {"wide": 1.6, "clump": 0.22}, "trunks": 7}]}),
    # Juniperus communis: above the tree line (subsp. alpina) a prostrate blue-green mat a few metres across;
    # on lowland heath the upright form, a ragged grey-green column or flame, often several stems
    "dwarf_juniper": ("juniper_conifer", "M", 5, {**plants.gum(0.5, 0.06, JUNIPER_WOOD, JUNIPER_BLUE, "dome", 2.8, 0.04, 14, 26000, trunks=7, stems_spread=0.4, splay=1.3, lean=0.3, wave=0.1,
                                                          gnarl=0.35, up=-0.1, dense=1.6, dead=0.3, flare=0.0, step=0.02,
                                                          crown={"clump": 0.25, "points": 1800, "shell": 0.6, "from": 1.5, "flat": 0.4},
                                                          leaf={"shape": "needle", "habit": "any", "long": 0.03, "wide": 0.008, "spread": 0.05, "odd": [(0.03, (130, 110, 70), "any")]}),
                                                  "each": [{}, {"height": 0.35, "crown": {"wide": 3.6}},
                                                           {"height": 4.0, "girth": 0.14, "trunks": 4, "stems_spread": 0.04, "splay": 0.16, "lean": 0.06, "up": 0.5, "bole": 0.05, "step": 0.03, "gnarl": 0.5,
                                                            "dead": 0.45, "crown": {"shape": "eu_shrub_flame", "wide": 0.17, "from": 1.0, "clump": 0.08, "flat": 0.9, "clumps": 16, "shell": 0.95}, "leaf": {"count": 26000, "long": 0.08, "wide": 0.02, "spread": 0.012, "colours": JUNIPER_UPRIGHT}},
                                                           {"height": 2.6, "girth": 0.1, "trunks": 5, "stems_spread": 0.06, "splay": 0.26, "lean": 0.1, "up": 0.4, "bole": 0.05, "step": 0.025, "gnarl": 0.5,
                                                            "dead": 0.45, "crown": {"shape": "eu_shrub_flame", "wide": 0.26, "from": 1.0, "clump": 0.09, "flat": 0.9, "clumps": 14, "shell": 0.95}, "leaf": {"count": 20000, "long": 0.07, "wide": 0.018, "spread": 0.012, "colours": JUNIPER_UPRIGHT}},
                                                           {"height": 0.6, "crown": {"wide": 2.2}, "trunks": 5}]}),
    # Rhododendron ferrugineum: knee-to-waist-high dense evergreen masses of small dark leathery leaves (rusty
    # beneath) on crooked stems, covered in small crimson-pink trusses in June-July
    "alpenrose": ("shrub", "M", 5, {
        "bushes": (2, 4), "across": 0.6, "deep": 0.3, "ends": 0.3, "vary": 0.35,
        "bush": {"height": 1.0, "wide": 0.6, "leaves": ALPENROSE, "wood": ALPENROSE_WOOD, "stems": 8, "count": 5000, "leaf_long": 0.035, "shape": "lance", "habit": "any", "outline": "round",
                 "leaf": {"wide": 0.013, "spread": 0.02, "odd": [(0.05, (120, 70, 40), "any")]}, "girth": 0.03, "gnarl": 0.4, "wave": 0.12, "lean": 0.2, "splay": 0.7, "dense": 1.4, "dead": 0.2, "leafy": 6.0,
                 "crown": {"from": 1.2, "clumps": 12, "clump": 0.12}},
        "blooms": [{"kind": "truss", "share": 0.5, "size": 0.035, "florets": 9, "forward": 0.03, "colours": [(200, 40, 80), (160, 24, 60), (236, 110, 140)]}],
        "looks": [
            {},
            {"blooms": []},
            {"bush": {"height": 0.7, "wide": 0.75, "count": 3800}, "bushes": (3, 5), "across": 0.8},
            {"bush": {"height": 1.3, "count": 6200}, "blooms": [{"kind": "truss", "share": 0.7, "size": 0.035, "florets": 9, "forward": 0.03, "colours": [(210, 50, 96), (170, 30, 70), (240, 130, 160)]}]},
            {"bush": {"height": 0.8}, "blooms": [{"kind": "truss", "share": 0.15, "size": 0.03, "florets": 8, "forward": 0.03, "colours": [(190, 50, 80), (150, 30, 60), (226, 110, 140)]}]},
        ]}),
    # ---- hedgerow, scrub and wood edge ----
    # Corylus avellana: a stool of many straight grey-brown stems fanning up and out into a broad, open,
    # rounded crown of big soft round leaves; lambs'-tail catkins on bare twigs in late winter
    "hazel": ("sa_tree_broadleaf", "M", 5, each(leafy, dict(bark=HAZEL_BARK, leaves=HAZEL, outline="round", clumps=16, cover=4.0, up=0.2, dense=1.4, gnarl=0.2, wave=0.05, lean=0.05,
                                                              twig=0.005, step=0.018, wood_light=0.5, dead=0.08, crown={"clump": 0.1, "shell": 0.8, "flat": 0.8, "from": 1.0},
                                                              leaf={"long": 0.1, "wide": 0.08, "spread": 0.02}),
        dict(height=5.0, girth=0.11, wide=0.5, bole=0.15, trunks=11, fan=True, stems_spread=0.03, splay=0.32),
        dict(height=6.0, girth=0.11, wide=0.45, bole=0.18, trunks=14, fan=True, stems_spread=0.03, splay=0.28, skew=0.1),
        dict(height=4.5, girth=0.11, wide=0.55, bole=0.15, trunks=9, fan=True, stems_spread=0.04, splay=0.36, leaves=HAZEL_GOLD, cover=3.0),         # autumn
        dict(height=5.0, girth=0.11, wide=0.5, bole=0.15, trunks=12, fan=True, stems_spread=0.03, splay=0.32, leaves=[(120, 100, 40), (186, 166, 70), (230, 214, 130)],
             count=9000, leaf={"long": 0.08, "wide": 0.02, "habit": "hang", "shape": "strap"}),                                                         # late winter: bare, lambs'-tail catkins
        dict(height=3.5, girth=0.11, wide=0.55, bole=0.2, trunks=8, fan=True, stems_spread=0.04, splay=0.4, tilt=0.05))),
    # Crataegus monogyna, free-grown: a small tree of dense, twiggy, thorny limbs, the crown often lopsided; white
    # with May blossom, dark green in summer, red with haws in autumn; on moor and coast bent flat by the wind
    "hawthorn": ("sa_tree_broadleaf", "W", 5, each(leafy, dict(bark=HAWTHORN_BARK, leaves=HAWTHORN, outline="round", clumps=16, cover=4.5, up=0.1, dense=1.5, gnarl=0.45, wave=0.1, lean=0.08,
                                                                  twig=0.005, step=0.016, wood_light=0.45, dead=0.12, crown={"clump": 0.11, "shell": 0.8, "flat": 0.7},
                                                                  leaf={"long": 0.09, "wide": 0.07, "spread": 0.02}),
        dict(height=8.5, girth=0.4, wide=0.5, bole=0.18, trunks=2, fan=True, stems_spread=0.02, splay=0.25, skew=0.15, leaf={"odd": [(0.5, HAWTHORN_FLOWER, "sun")]}),   # in May
        dict(height=6.0, girth=0.3, wide=0.55, bole=0.1, trunks=4, fan=True, stems_spread=0.05, splay=0.35, leaf={"odd": [(0.12, HAWS, "sun"), (0.08, DRY, "any")]}),   # a hedgerow tree grown out, haws
        dict(height=4.0, girth=0.3, wide=0.6, bole=0.2, flag=0.5, tilt=0.2, gnarl=0.55, leaf={"odd": [(0.05, DRY, "any")]}),                                        # wind-bent on the moor
        dict(height=10.0, girth=0.55, wide=0.46, bole=0.2, skew=-0.2, tilt=0.04, clumps=24, outline="dome", crown={"clump": 0.08, "flat": 0.55}, gnarl=0.55),                                                                                             # summer
        dict(height=7.0, girth=0.35, wide=0.5, bole=0.15, trunks=3, fan=True, stems_spread=0.03, splay=0.3, cover=1.2, dead=0.3, leaf={"odd": [(0.4, HAWS, "any")]}))),   # winter: bare, haws left
    # Prunus spinosa: a suckering thicket of stiff, black, spiny stems; snow-white blossom on bare black wood in
    # March, small dark leaves in summer, blue-black sloes in autumn
    "blackthorn": ("shrub", "M", 5, {
        "bushes": (3, 5), "across": 1.4, "deep": 0.6, "ends": 0.35, "vary": 0.4,
        "bush": {"height": 3.5, "wide": 0.45, "leaves": BLACKTHORN, "wood": BLACKTHORN_WOOD, "stems": 6, "count": 12000, "leaf_long": 0.04, "shape": "oval", "habit": "any", "outline": "round",
                 "leaf": {"wide": 0.022, "spread": 0.03}, "girth": 0.06, "gnarl": 0.5, "wave": 0.1, "lean": 0.12, "splay": 0.4, "up": 0.2, "dense": 1.3, "dead": 0.3, "twig": 0.005, "leafy": 10.0,
                 "crown": {"from": 0.7, "clumps": 12, "clump": 0.13, "shell": 0.8}},
        "looks": [
            {"bush": {"count": 0}, "blooms": [{"kind": "berry", "share": 0.9, "size": 0.03, "where": "twigs", "leafy": 10.0, "most": 4, "sun": False, "colours": [(250, 250, 246), (255, 255, 255)]}]},   # March blossom on black wood
            {},
            {"blooms": [{"kind": "berry", "share": 0.25, "size": 0.022, "where": "twigs", "leafy": 8.0, "most": 3, "colours": [(40, 44, 80), (130, 140, 180)]}]},   # sloes
            {"bush": {"height": 5.0, "count": 9000}, "bushes": (2, 3), "across": 1.0},
            {"bush": {"count": 0, "height": 2.5}, "bushes": (4, 6), "across": 1.6, "blooms": [{"kind": "berry", "share": 0.7, "size": 0.03, "where": "twigs", "leafy": 10.0, "most": 3, "sun": False, "colours": [(248, 246, 240), (255, 255, 255)]}]},
        ]}),
    # Rosa canina: long arching green canes thrown up and over, scrambling, pale pink or white flowers in June,
    # scarlet hips in autumn
    "dog_rose": ("shrub", "M", 5, {
        "bushes": (1, 2), "across": 0.5, "deep": 0.3, "ends": 0.2, "vary": 0.3,
        "bush": {"height": 2.4, "wide": 0.7, "leaves": ROSE, "wood": {"colours": ROSE_CANE}, "stems": 10, "count": 6000, "leaf_long": 0.04, "shape": "oval", "habit": "hang", "outline": "umbrella",
                 "leaf": {"wide": 0.025, "spread": 0.035, "droop": 0.02}, "girth": 0.03, "splay": 0.95, "gnarl": 0.25, "wave": 0.14, "lean": 0.2, "up": -0.15, "dense": 1.1, "dead": 0.2, "twig": 0.006, "leafy": 9.0,
                 "crown": {"from": 1.0, "clumps": 18, "clump": 0.1, "shell": 0.65, "points": 1200}},
        "blooms": [{"kind": "berry", "share": 0.4, "size": 0.05, "most": 2, "where": "twigs", "leafy": 9.0, "forward": 0.03, "colours": [(246, 196, 206), (236, 206, 90)]}],
        "looks": [
            {},
            {"bush": {"height": 2.0, "wide": 0.8}, "blooms": [{"kind": "berry", "share": 0.4, "size": 0.05, "most": 2, "where": "twigs", "leafy": 9.0, "forward": 0.03, "colours": [(250, 240, 240), (236, 206, 90)]}]},
            {"blooms": [{"kind": "berry", "share": 0.35, "size": 0.022, "most": 3, "where": "twigs", "leafy": 9.0, "forward": 0.03, "colours": [(196, 30, 20), (240, 110, 80)]}]},   # hips
            {"bush": {"height": 3.2, "wide": 0.6, "count": 8000}, "bushes": (2, 2), "blooms": []},
            {"bush": {"height": 1.7, "wide": 0.8, "count": 3000, "leaves": [(70, 60, 30), (140, 110, 50), (200, 170, 90)]},
             "blooms": [{"kind": "berry", "share": 0.45, "size": 0.022, "most": 3, "where": "twigs", "leafy": 9.0, "forward": 0.03, "colours": [(200, 34, 24), (240, 110, 80)]}]},   # autumn, leaves going
        ]}),
    # Sambucus nigra: a coarse, open, many-stemmed bush or small tree with corky pale bark and arching branches;
    # flat cream plates of flowers in June, heavy hanging black-purple berry heads in September
    "elder": ("shrub", "M", 5, {
        "bush": {"height": 6.0, "wide": 0.55, "leaves": ELDER, "wood": ELDER_BARK, "stems": 6, "count": 9000, "leaf_long": 0.1, "shape": "lance", "habit": "hang", "outline": "umbrella",
                 "leaf": {"wide": 0.045, "spread": 0.04}, "girth": 0.18, "splay": 0.5, "stems_spread": 0.04, "gnarl": 0.3, "wave": 0.1, "lean": 0.12, "up": 0.0, "dense": 1.2, "dead": 0.15, "leafy": 6.0,
                 "crown": {"from": 2.0, "clumps": 16, "clump": 0.1, "shell": 0.75, "points": 1500}},
        "looks": [
            {"blooms": [{"kind": "truss", "share": 0.4, "size": 0.17, "florets": 22, "forward": 0.06, "colours": [(240, 236, 210), (220, 214, 180), (252, 250, 236)]}]},
            {},
            {"blooms": [{"kind": "truss", "share": 0.35, "size": 0.14, "florets": 22, "forward": 0.06, "colours": [(40, 20, 40), (70, 30, 60), (110, 70, 100)]}]},
            {"bush": {"height": 4.0, "wide": 0.6, "stems": 5, "count": 6000}, "blooms": [{"kind": "truss", "share": 0.5, "size": 0.16, "florets": 22, "forward": 0.06, "colours": [(240, 236, 210), (220, 214, 180), (252, 250, 236)]}]},
            {"bush": {"height": 7.0, "wide": 0.5, "stems": 4, "count": 11000}},
        ]}),
    # Hippophae rhamnoides: a dense thorny grey-silver thicket on fixed dunes, narrow silvery leaves; bright
    # orange berries packed along the twigs, staying on into winter after the leaves fall
    "sea_buckthorn": ("shrub", "M", 5, {
        "bushes": (2, 4), "across": 1.0, "deep": 0.5, "ends": 0.35, "vary": 0.4,
        "bush": {"height": 3.0, "wide": 0.42, "leaves": SEA_BUCKTHORN, "wood": SEA_BUCKTHORN_WOOD, "stems": 6, "count": 16000, "leaf_long": 0.05, "shape": "lance", "habit": "up", "outline": "round",
                 "leaf": {"wide": 0.01, "spread": 0.03}, "girth": 0.07, "gnarl": 0.45, "wave": 0.1, "lean": 0.14, "splay": 0.45, "up": 0.25, "dense": 1.2, "dead": 0.3, "twig": 0.005, "leafy": 8.0,
                 "crown": {"from": 1.4, "clumps": 12, "clump": 0.12, "shell": 0.8}},
        "blooms": [{"kind": "berry", "share": 0.5, "size": 0.014, "where": "twigs", "leafy": 8.0, "most": 6, "colours": [(240, 120, 20), (255, 190, 90)]}],
        "looks": [
            {},
            {"blooms": []},
            {"bush": {"count": 0}, "blooms": [{"kind": "berry", "share": 0.75, "size": 0.015, "where": "twigs", "leafy": 8.0, "most": 7, "sun": False, "colours": [(236, 110, 16), (255, 180, 80)]}]},   # winter
            {"bush": {"height": 2.0, "wide": 0.5, "count": 6000}, "bushes": (3, 5), "across": 1.2},
            {"bush": {"height": 4.2, "count": 11000}, "bushes": (2, 3), "across": 0.9},
        ]}),
    # Salix repens of the dune slacks: a low spreading mound of thin reddish stems and small silky silver-grey
    # leaves; silver catkins before the leaves in spring
    "creeping_willow": ("shrub", "S", 5, {
        "bushes": (3, 5), "across": 0.5, "deep": 0.2, "ends": 0.35, "vary": 0.35,
        "bush": {"height": 0.5, "wide": 0.8, "leaves": CREEPING_WILLOW, "wood": CREEPING_WILLOW_WOOD, "stems": 8, "count": 2600, "leaf_long": 0.025, "shape": "oval", "habit": "any", "outline": "dome",
                 "leaf": {"wide": 0.012, "spread": 0.025}, "girth": 0.012, "splay": 0.9, "gnarl": 0.3, "dense": 1.0, "dead": 0.2, "twig": 0.003, "leafy": 12.0, "up": 0.15,
                 "crown": {"from": 1.0, "clumps": 18, "clump": 0.08}},
        "looks": [
            {},
            {"bush": {"height": 0.3, "wide": 1.1, "count": 2000}, "bushes": (4, 6), "across": 0.7},
            {"bush": {"count": 200}, "blooms": [{"kind": "catkin", "share": 0.4, "size": 0.025, "thick": 0.45, "most": 2, "where": "twigs", "leafy": 10.0, "colours": [(230, 230, 220), (190, 186, 150)]}]},
            {"bush": {"height": 0.7, "wide": 0.65, "count": 3200}},
            {"bush": {"leaves": [(80, 70, 40), (140, 126, 70), (196, 184, 120)]}},
        ]}),
    # ---- maquis and garrigue ----
    # Quercus coccifera: a dense, prickly, waist-to-chest-high thicket of small stiff holly-like leaves, dull dark
    # green, lumpy and grazed, never a smooth dome
    "kermes_oak": ("shrub", "M", 5, {
        "bushes": (3, 5), "across": 0.6, "deep": 0.4, "ends": 0.4, "vary": 0.5,
        "bush": {"height": 1.5, "wide": 0.5, "leaves": KERMES, "wood": KERMES_WOOD, "stems": 8, "count": 9000, "leaf_long": 0.028, "shape": "oval", "habit": "any", "outline": "round",
                 "leaf": {"wide": 0.018, "spread": 0.03, "odd": [(0.04, (130, 120, 80), "any")]}, "girth": 0.04, "gnarl": 0.5, "wave": 0.12, "lean": 0.14, "splay": 0.6, "up": 0.2, "dense": 1.5, "dead": 0.4, "twig": 0.004, "leafy": 8.0,
                 "crown": {"from": 0.8, "clumps": 8, "clump": 0.15, "shell": 0.85}},
        "looks": [
            {},
            {"bush": {"height": 0.9, "count": 6000}, "bushes": (4, 6), "across": 0.6},
            {"bush": {"height": 2.2, "count": 12000}, "bushes": (2, 3), "across": 0.6},
            {"bush": {"leaves": [(30, 40, 22), (70, 86, 46), (130, 140, 84)], "dead": 0.7}},   # summer drought, grazed
            {"bush": {"height": 1.2}, "bushes": (5, 6), "across": 0.9},
        ]}),
    # Arbutus unedo: a small evergreen tree, often several crooked stems with red-brown bark peeling in strips,
    # a dense dark glossy crown; red and orange strawberries and white bells together in autumn
    "strawberry_tree": ("sa_tree_broadleaf", "M", 5, each(leafy, dict(bark=ARBUTUS_BARK, leaves=ARBUTUS, outline="round", clumps=12, cover=4.5, up=0.25, dense=1.5, gnarl=0.45, wave=0.12, lean=0.12,
                                                                        twig=0.006, step=0.02, wood_light=0.5, dead=0.1, peel=[ARBUTUS_PEEL, 1.2], crown={"clump": 0.12, "shell": 0.8, "flat": 0.8},
                                                                        leaf={"long": 0.09, "wide": 0.035, "spread": 0.02, "shape": "lance", "odd": [(0.07, (210, 40, 24), "sun"), (0.04, (240, 140, 30), "sun"), (0.03, (246, 240, 220), "any")]}),
        dict(height=5.0, girth=0.25, wide=0.42, bole=0.25, trunks=3, fan=True, stems_spread=0.02, splay=0.3),
        dict(height=4.0, girth=0.2, wide=0.5, bole=0.15, trunks=4, fan=True, stems_spread=0.04, splay=0.4, leaf={"odd": [(0.03, (200, 40, 24), "sun")]}),
        dict(height=7.0, girth=0.35, wide=0.38, bole=0.35, skew=0.15),
        dict(height=3.0, girth=0.15, wide=0.5, bole=0.1, trunks=5, fan=True, stems_spread=0.06, splay=0.45),
        dict(height=6.0, girth=0.3, wide=0.45, bole=0.3, trunks=2, fan=True, stems_spread=0.02, splay=0.2, tilt=0.1))),
    # Pistacia lentiscus: a dense, dark, resinous evergreen bush, many-stemmed, its crown broken into lumps and
    # wind-shorn on the coast; red then black berries
    "mastic": ("shrub", "M", 5, {
        "bushes": (2, 4), "across": 1.0, "deep": 0.5, "ends": 0.35, "vary": 0.45,
        "bush": {"height": 3.0, "wide": 0.5, "leaves": MASTIC, "wood": MASTIC_WOOD, "stems": 7, "count": 12000, "leaf_long": 0.035, "shape": "oval", "habit": "any", "outline": "round",
                 "leaf": {"wide": 0.016, "spread": 0.03, "odd": [(0.03, (120, 60, 40), "any")]}, "girth": 0.08, "gnarl": 0.45, "wave": 0.12, "lean": 0.14, "splay": 0.5, "up": 0.15, "dense": 1.6, "dead": 0.25, "leafy": 8.0,
                 "crown": {"from": 1.0, "clumps": 10, "clump": 0.14, "shell": 0.8}},
        "looks": [
            {},
            {"bush": {"height": 1.5, "wide": 0.65, "count": 8000}, "bushes": (3, 5), "across": 1.2},
            {"blooms": [{"kind": "berry", "share": 0.2, "size": 0.01, "most": 5, "colours": [(170, 40, 40), (220, 110, 90)]}]},
            {"bush": {"height": 4.5, "wide": 0.45, "count": 15000}, "bushes": (2, 3), "across": 0.9},
            {"bush": {"height": 2.2}, "bushes": (3, 4), "across": 0.9},
        ]}),
    # Salvia rosmarinus: an upright, stiff, grey-green bush of dense needle leaves on woody stems, pale blue
    # flowers in late winter and spring; old ones gaunt and open-based
    "rosemary": ("shrub", "S", 5, {
        "bushes": (2, 3), "across": 0.4, "deep": 0.2, "ends": 0.3, "vary": 0.35,
        "bush": {"height": 1.5, "wide": 0.4, "leaves": ROSEMARY, "wood": ROSEMARY_WOOD, "stems": 9, "count": 9000, "leaf_long": 0.028, "shape": "lance", "habit": "up", "outline": "tall",
                 "leaf": {"wide": 0.005, "spread": 0.03}, "girth": 0.04, "gnarl": 0.4, "wave": 0.12, "lean": 0.1, "splay": 0.45, "up": 0.45, "dense": 1.2, "dead": 0.35, "twig": 0.004, "leafy": 12.0,
                 "crown": {"from": 1.4, "clumps": 9, "clump": 0.14, "shell": 0.8}},
        "looks": [
            {},
            {"blooms": [{"kind": "berry", "share": 0.4, "size": 0.012, "where": "twigs", "leafy": 10.0, "most": 4, "colours": [(160, 176, 220), (210, 220, 245)]}]},
            {"bush": {"height": 1.0, "wide": 0.55, "count": 7000}, "bushes": (3, 4), "across": 0.5},
            {"bush": {"height": 1.8, "dead": 0.7, "count": 8000}},
            {"bush": {"height": 0.8, "wide": 0.6, "outline": "round"}, "blooms": [{"kind": "berry", "share": 0.3, "size": 0.012, "where": "twigs", "leafy": 10.0, "most": 3, "colours": [(150, 166, 216), (206, 216, 244)]}]},
        ]}),
    # Lavandula stoechas: a small grey-green mound of narrow leaves, in spring topped all over by short stalks
    # each ending in a dark purple head with two or three pale violet "rabbit-ear" bracts
    "french_lavender": ("shrub", "S", 5, {
        "bushes": (2, 4), "across": 0.25, "deep": 0.12, "ends": 0.3, "vary": 0.35,
        "bush": {"height": 0.5, "wide": 0.55, "leaves": LAVENDER, "wood": LAVENDER_WOOD, "stems": 9, "count": 3600, "leaf_long": 0.025, "shape": "lance", "habit": "up", "outline": "round",
                 "leaf": {"wide": 0.005, "spread": 0.02}, "girth": 0.015, "gnarl": 0.35, "splay": 0.7, "up": 0.35, "dense": 1.1, "dead": 0.3, "twig": 0.003, "leafy": 12.0,
                 "crown": {"from": 1.2, "clumps": 14, "clump": 0.1}},
        "blooms": [{"kind": "catkin", "share": 0.45, "size": 0.035, "thick": 0.45, "most": 1, "above": 0.5, "forward": 0.02, "colours": [(150, 110, 190), (70, 30, 90)]}],
        "looks": [
            {},
            {"blooms": []},
            {"bush": {"height": 0.7, "count": 4600}, "blooms": [{"kind": "catkin", "share": 0.6, "size": 0.04, "thick": 0.45, "most": 1, "above": 0.5, "forward": 0.02, "colours": [(170, 130, 210), (80, 36, 100)]}]},
            {"bush": {"height": 0.35, "wide": 0.7}, "bushes": (3, 5), "across": 0.35},
            {"bush": {"leaves": [(70, 70, 54), (128, 126, 100), (186, 182, 150)], "dead": 0.6}, "blooms": []},   # summer-dry
        ]}),
    # Cistus: rock-roses, the fire pioneers. C. monspeliensis and ladanifer dark, sticky and glossy with white
    # flowers; C. albidus whitish-grey and felted with crumpled pink ones
    "cistus": ("shrub", "S", 6, {
        "bushes": (2, 3), "across": 0.4, "deep": 0.2, "ends": 0.3, "vary": 0.35,
        "bush": {"height": 1.0, "wide": 0.65, "leaves": CISTUS_DARK, "wood": CISTUS_WOOD, "stems": 8, "count": 6000, "leaf_long": 0.035, "shape": "lance", "habit": "up", "outline": "round",
                 "leaf": {"wide": 0.008, "spread": 0.025}, "girth": 0.025, "gnarl": 0.35, "splay": 0.6, "up": 0.3, "dense": 1.3, "dead": 0.25, "twig": 0.004, "leafy": 10.0,
                 "crown": {"from": 1.2, "clumps": 14, "clump": 0.1}},
        "blooms": [{"kind": "berry", "share": 0.4, "size": 0.04, "most": 1, "forward": 0.03, "colours": [(248, 246, 238), (236, 200, 60)]}],
        "looks": [
            {},
            {"bush": {"leaves": CISTUS_GREY, "leaf_long": 0.04, "leaf": {"wide": 0.018}, "shape": "oval"}, "blooms": [{"kind": "berry", "share": 0.4, "size": 0.05, "most": 1, "forward": 0.03, "colours": [(226, 130, 180), (240, 210, 70)]}]},
            {"blooms": []},
            {"bush": {"height": 0.7, "wide": 0.8, "leaves": CISTUS_GREY, "leaf_long": 0.04, "leaf": {"wide": 0.018}, "shape": "oval"}, "blooms": []},
            {"bush": {"height": 1.5, "wide": 0.55, "count": 8000}, "blooms": [{"kind": "berry", "share": 0.3, "size": 0.06, "most": 1, "forward": 0.03, "colours": [(250, 248, 240), (236, 200, 60)]}]},   # gum cistus, big white flowers
            {"bush": {"leaves": [(50, 44, 30), (100, 90, 60), (156, 146, 104)], "dead": 0.7}, "blooms": []},   # summer-dry, the leaves curled brown
        ]}),
    # Thymus vulgaris: knee-low, lumpy grey-green cushions of wiry stems and tiny leaves dotted between the
    # limestone, misted pale lilac-pink in flower
    "thyme": ("mat", "S", 5, {
        "wide": 0.45, "height": 0.25, "deep": 0.15, "lumps": (3, 5), "dense": 1.4, "mixed": 0.2, "runners": 18, "covers": [THYME, THYME_FLOWER],
        "looks": [
            {},
            {"covers": [THYME_FLOWER, THYME_FLOWER]},
            {"wide": 0.6, "height": 0.2, "lumps": (4, 6), "covers": [THYME, THYME_DRY]},
            {"wide": 0.35, "height": 0.3, "lumps": (2, 4), "covers": [THYME]},
            {"wide": 0.8, "height": 0.22, "lumps": (5, 7), "covers": [THYME_FLOWER, THYME, THYME_DRY]},
        ]}),
    # Retama sphaerocarpa: a big open fountain of thin grey-green leafless switches, arching over and hanging
    # at their tips; a haze of tiny yellow flowers in May-June, little round pods after
    "retama": ("eu_shrub_wands", "M", 5, {
        "height": 2.0, "wide": 2.6, "wands": 900, "stems": (6, 9), "foot": 0.25, "base": 0.55, "rise": 0.6, "splay": 0.75, "girth": 0.09, "spread": 0.9, "arch": 1.5, "fork": 5.0, "wand": 0.008,
        "colours": RETAMA_STEM, "bark": RETAMA_BARK,
        "looks": [
            {},
            {"flowers": [0.7, (226, 200, 70), 0.008, 18]},
            {"height": 1.5, "wide": 2.0, "wands": 500, "arch": 0.9},
            {"height": 2.6, "wide": 3.0, "wands": 800, "flowers": [0.6, (224, 198, 76), 0.008, 14]},
            {"pods": [10, (150, 130, 90), 0.012], "arch": 0.7},
        ]}),
    # Nerium oleander: a clump of many upright grey stems with long narrow dark leathery leaves, in the dry
    # river beds; pink (sometimes white) flower clusters through the summer
    "oleander": ("shrub", "M", 5, {
        "bushes": (2, 3), "across": 0.6, "deep": 0.4, "ends": 0.35, "vary": 0.4,
        "bush": {"height": 3.0, "wide": 0.45, "leaves": OLEANDER, "wood": OLEANDER_WOOD, "stems": 12, "count": 7000, "leaf_long": 0.14, "shape": "lance", "habit": "any", "outline": "tall",
                 "leaf": {"wide": 0.022, "spread": 0.03}, "girth": 0.05, "splay": 0.45, "stems_spread": 0.06, "gnarl": 0.2, "wave": 0.06, "lean": 0.08, "up": 0.35, "dense": 1.3, "dead": 0.15, "leafy": 5.0,
                 "crown": {"from": 2.0, "clumps": 9, "clump": 0.15, "shell": 0.8}},
        "blooms": [{"kind": "truss", "share": 0.45, "size": 0.07, "florets": 10, "forward": 0.04, "colours": [(230, 110, 160), (200, 70, 130), (250, 190, 214)]}],
        "looks": [
            {},
            {"blooms": []},
            {"bush": {"height": 4.0, "count": 9000}, "bushes": (2, 3), "across": 0.9},
            {"blooms": [{"kind": "truss", "share": 0.4, "size": 0.07, "florets": 10, "forward": 0.04, "colours": [(244, 236, 236), (220, 206, 210), (255, 252, 250)]}]},
            {"bush": {"height": 2.2, "wide": 0.5, "count": 5000}, "bushes": (2, 3), "blooms": [{"kind": "truss", "share": 0.6, "size": 0.065, "florets": 10, "forward": 0.04, "colours": [(220, 80, 140), (180, 50, 110), (246, 160, 196)]}]},
        ]}),
    # Artemisia absinthium and the steppe wormwoods: a bushy, silvery-grey sub-shrub of finely cut leaves on
    # many upright stems; in winter the grey woody base with dead stems standing
    "wormwood": ("shrub", "S", 5, {
        "bushes": (2, 4), "across": 0.35, "deep": 0.15, "ends": 0.3, "vary": 0.4,
        "bush": {"height": 1.0, "wide": 0.45, "leaves": WORMWOOD, "wood": WORMWOOD_WOOD, "stems": 14, "count": 5000, "leaf_long": 0.03, "shape": "lance", "habit": "any", "outline": "tall",
                 "leaf": {"wide": 0.008, "spread": 0.035}, "girth": 0.012, "splay": 0.5, "gnarl": 0.25, "wave": 0.06, "up": 0.5, "dense": 1.0, "dead": 0.2, "twig": 0.003, "leafy": 14.0,
                 "crown": {"from": 1.5, "clumps": 16, "clump": 0.09}},
        "looks": [
            {},
            {"bush": {"height": 0.6, "wide": 0.6, "count": 3600, "outline": "round"}, "bushes": (3, 5), "across": 0.5},
            {"bush": {"count": 600, "leaves": WORMWOOD_DEAD, "wood": {"colours": WORMWOOD_DEAD}}},     # winter: dead stems standing
            {"bush": {"height": 1.2, "count": 6000}, "blooms": [{"kind": "berry", "share": 0.4, "size": 0.008, "where": "twigs", "leafy": 10.0, "most": 5, "colours": [(196, 186, 110), (226, 218, 150)]}]},
            {"bush": {"leaves": [(80, 86, 70), (138, 146, 124), (196, 202, 180)]}},
        ]}),
}
