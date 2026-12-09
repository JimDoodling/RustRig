"""The broadleaved trees of Japan: the beech and oaks of the cool mountains, the coppice oak of the farm woods,
the dark evergreen oaks and camphor of the warm south-west, zelkova, maple, mountain cherry, the subalpine
birch, the alder of the rice paddies, and the banyan and fukugi of Okinawa.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings), and each kind's settings are made with na_broadleaf's leafy and each, so every picture
of a kind is a tree of its own. Sizes are real, in metres: the usual grown height and trunk width of each tree as
Japanese forestry and botanical guides give them (buna 25-30 m, mizunara to 35 m, kusunoki and keyaki 20-30 m,
yamazakura 15-20 m, dakekanba 10-20 m, hannoki 15-20 m, gajumaru and fukugi 10-20 m, irohamomiji 8-15 m).

One painter is this module's own. "jp_tree" is na_broadleaf's broadleaf tree with three things more that
Japan's trees have: the stool an old coppiced oak's stems rise from; the bands of pale breathing pores
(lenticels) across a cherry's dark bark; and a banyan's air roots that have reached the ground and thickened
into pillars, standing round the trunk like more trunks."""
import numpy as np

import na_broadleaf as na
import wood
from na_broadleaf import each, leafy
from paint import Plant

# ---- a leaf shape of this module's own, beside wood's (along the leaf 0..1, across it -0.5..0.5) ----
# A maple's hand: five pointed lobes from the stalk, the middle one longest.
wood._LEAF_SHAPES.setdefault("jp_hand", np.array([
    [0.0, 0.0], [0.28, 0.12], [0.42, 0.5], [0.5, 0.2], [0.82, 0.3], [0.68, 0.08], [1.0, 0.0],
    [0.68, -0.08], [0.82, -0.3], [0.5, -0.2], [0.42, -0.5], [0.28, -0.12]]))

# ---- bark: dark, middle, sunlit; marks are what it is like close up (see wood._bark_marks) ----
# buna: smooth pale grey, blotched all over with white, grey and grey-green lichen
BUNA_BARK = {"colours": [(94, 96, 92), (150, 152, 146), (196, 198, 190)],
             "marks": ("patch", [(214, 216, 208), (190, 194, 184), (150, 158, 136), (170, 174, 164), (104, 106, 100)], 0.9)}
# mizunara: rough grey-brown, in shaggy flakes that run up the trunk
MIZUNARA_BARK = {"colours": [(54, 48, 42), (106, 96, 84), (158, 148, 132)], "marks": ("streak", [(30, 26, 22), (150, 140, 122), (66, 58, 50), (120, 112, 98)], 2.0)}
KONARA_BARK = {"colours": [(56, 52, 46), (108, 100, 90), (156, 148, 134)], "marks": ("streak", [(34, 31, 28), (140, 132, 118), (74, 68, 60)], 1.4)}
# shii and kashi: dark grey, smooth on young trees, cracked in long plates on old
SHII_BARK = {"colours": [(36, 36, 34), (74, 74, 70), (120, 118, 112)], "marks": ("streak", [(22, 22, 20), (100, 100, 94), (90, 100, 84)], 0.9)}
# kusunoki: deeply furrowed grey-brown, in long narrow ridges
KUSU_BARK = {"colours": [(48, 40, 34), (98, 86, 72), (148, 134, 114)], "marks": ("streak", [(24, 20, 17), (130, 116, 98), (56, 48, 40)], 2.4)}
# keyaki: smooth grey that sheds in round scales, leaving orange-brown patches
KEYAKI_BARK = {"colours": [(86, 84, 78), (142, 138, 128), (190, 186, 174)], "marks": ("patch", [(170, 124, 92), (164, 158, 146), (120, 116, 108), (176, 170, 158)], 0.3)}
MOMIJI_BARK = {"colours": [(60, 62, 54), (108, 112, 98), (156, 158, 142)], "marks": ("fleck", [(84, 90, 76), (132, 136, 120)], 0.5)}
# yamazakura: glossy dark purple-brown, ringed with pale lenticel bands (drawn by jp_tree's "bands")
SAKURA_BARK = {"colours": [(42, 22, 24), (88, 50, 50), (150, 104, 98)], "marks": None}
# dakekanba: peeling pinkish cream to grey-white, brown twigs, dark lines across it
DAKEKANBA_TWIG = [(52, 36, 30), (96, 72, 58), (140, 112, 92)]
DAKEKANBA_BARK = {"colours": [(140, 112, 98), (206, 176, 156), (236, 214, 194)], "marks": ("patch", [(220, 170, 140), (244, 232, 216), (176, 150, 134), (170, 166, 160), (204, 132, 104)], 0.8),
                  "twigs": [DAKEKANBA_TWIG, 0.02, 0.07], "scars": ("bars", 0.55)}
HANNOKI_BARK = {"colours": [(50, 44, 38), (98, 90, 80), (146, 136, 122)], "marks": ("fleck", [(36, 32, 28), (126, 118, 104)], 1.0)}
GAJUMARU_BARK = {"colours": [(78, 78, 72), (140, 138, 128), (194, 192, 180)], "marks": ("fleck", [(104, 106, 96), (170, 168, 156), (120, 128, 108)], 0.6)}
GAJUMARU_ROOT = [(70, 64, 56), (128, 120, 108), (178, 170, 154)]
FUKUGI_BARK = {"colours": [(62, 60, 54), (114, 110, 100), (164, 158, 144)], "marks": ("fleck", [(44, 42, 38), (140, 136, 124)], 0.8)}

# ---- leaves: dark, middle, sunlit ----
BUNA = [(16, 40, 18), (58, 112, 40), (156, 196, 84)]
MIZUNARA = [(14, 34, 18), (46, 86, 38), (120, 154, 70)]
KONARA = [(24, 46, 24), (74, 110, 52), (156, 176, 96)]
SHII = [(6, 20, 12), (24, 54, 28), (108, 134, 64)]
KASHI = [(8, 24, 16), (30, 62, 36), (112, 142, 78)]
KUSU = [(14, 40, 16), (54, 108, 36), (160, 200, 86)]
KEYAKI = [(20, 44, 22), (64, 108, 46), (148, 182, 84)]
MOMIJI = [(24, 54, 20), (74, 132, 44), (170, 206, 88)]
MOMIJI_RED = [(92, 14, 12), (186, 42, 26), (240, 112, 54)]
MOMIJI_ORANGE = [(118, 46, 12), (212, 104, 30), (248, 176, 70)]
SAKURA = [(18, 42, 20), (56, 100, 40), (134, 170, 76)]
SAKURA_NEW = [(70, 30, 26), (136, 70, 54), (196, 126, 96)]  # the reddish young leaves that come with the flowers
DAKEKANBA = [(26, 52, 26), (74, 118, 50), (156, 190, 90)]
HANNOKI = [(10, 30, 16), (36, 74, 34), (100, 140, 64)]
GAJUMARU = [(8, 30, 14), (30, 76, 30), (112, 152, 64)]
FUKUGI = [(6, 28, 12), (24, 66, 26), (104, 146, 60)]

GLOSS = (176, 196, 138)        # sun caught on a glossy leaf
SHII_FLOWER = (222, 200, 116)  # shii's cream-gold catkins, late May
BLOSSOM = (250, 226, 232)      # yamazakura's pale pink
AUTUMN_RED = (200, 40, 28)
DRY_LEAF = (150, 110, 70)


# ---- the jp_tree painter ----

def tree(rng: np.random.Generator, spec: dict) -> Plant:
    """One tree: grown as na_broadleaf.tree grows one, with a coppice stool, lenticel bands or pillar roots if
    its settings name them."""
    spec = na._picture(spec)
    plant = Plant()
    height = spec["height"] * rng.uniform(0.96, 1.04)
    nodes, parents = wood._skeleton(rng, spec, height)
    nodes = na._bent(rng, nodes, spec, height)
    radii, carried = wood._thickness(nodes, parents, spec, height)
    leaves = wood._leaves(rng, nodes, parents, radii, carried, spec, height)
    clear = spec.get("clear", 0.0)  # nothing of the crown comes nearer the ground than this, metres
    if clear > 0.0 and len(leaves["at"]):
        floor = clear * 0.75
        low = leaves["at"][:, 1] < floor
        leaves["at"][low, 1] = floor + np.abs(leaves["at"][low, 1] - floor) * 0.6
    shade = wood._Shade(leaves["at"], spec.get("dense", 1.0)) if len(leaves["at"]) else None
    shift = np.zeros(3)
    lit = na._SideLit(shade, spec.get("wood_light", 0.3)) if shade is not None else None
    if spec.get("pillars"):
        _pillars(plant, rng, nodes, radii, spec, height, lit)
    if "twigs" in spec["bark"]:
        na._paint_wood(plant, rng, nodes, parents, radii, spec, height, lit)
    else:
        wood._paint_wood(plant, rng, nodes, parents, radii, spec, height, lit, shift)
    if spec.get("stool"):
        _stool(plant, rng, spec)
    if spec["bark"].get("scars"):
        na._scars(plant, rng, nodes, parents, radii, spec, height, shade)
    if spec.get("bands"):
        _bands(plant, rng, nodes, parents, radii, spec, height, lit)
    if spec.get("curtains"):
        _curtains(plant, rng, nodes, radii, spec, height, lit)
    if len(leaves["at"]):
        wood._paint_leaves(plant, rng, leaves, spec, shade, shift, height)
    return plant


def _stool(plant, rng, spec) -> None:
    """The stool of a coppiced tree: the old stump, cut again and again, that its stems now rise from: a low
    knobbly swelling as wide as the stems stand apart. spec["stool"] is its half width, metres."""
    size = spec["stool"]
    dark, mid, bright = (np.array(colour, np.float64) for colour in spec["bark"]["colours"])
    # a low hump, lit from the left, with the knobs of old cut stems on it; it stands among the stems' feet
    plant.disc(0.0, (0.0, size * 0.05), size, dark * 0.9 + mid * 0.1, sides=16, squash=0.42)
    plant.disc(1e-5, (-size * 0.18, size * 0.14), size * 0.7, (dark + mid) * 0.5, sides=14, squash=0.42)
    for k in range(6):
        at = (rng.uniform(-0.75, 0.75) * size, size * rng.uniform(0.12, 0.3))
        tone = dark + (mid - dark) * rng.uniform(0.4, 1.0) + (bright - mid) * (0.35 if at[0] < 0 else 0.0)
        plant.disc(2e-5 * (k + 1), at, size * rng.uniform(0.12, 0.2), tone, sides=8, squash=rng.uniform(0.7, 1.0))


def _bands(plant, rng, nodes, parents, radii, spec, height, lit) -> None:
    """Lenticels: short pale bands right across the stem and limbs, a hand or so apart, as a cherry's bark
    has. spec["bands"] is [their colour, how many to a metre of stem]."""
    colour, per_m = spec["bands"]
    colour = np.array(colour, np.float64)
    across_at = wood._across(nodes, parents, radii)
    light = lit.light(nodes) if lit is not None else np.ones(len(nodes))
    light = 0.45 + 0.55 * light
    thin = spec["girth"] * 0.08
    for n in range(1, len(nodes)):
        p = parents[n]
        if p < 0 or radii[n] < thin:
            continue
        a, b = nodes[p, :2], nodes[n, :2]
        along = b - a
        length = np.hypot(*along)
        if length < 1e-9:
            continue
        along /= length
        across = across_at[n]
        r = radii[n]
        for _ in range(rng.poisson(length * per_m)):
            centre = a + along * length * rng.uniform(0.0, 1.0)
            if centre[1] < r * 0.3:
                continue
            start, end = sorted((rng.uniform(-0.95, 0.2), rng.uniform(-0.2, 0.95)))
            # a band runs round the stem: drawn across it with a slight sag, as a ring seen a little from above
            middle = (start + end) * 0.5
            points = [centre + across * r * start, centre + across * r * middle - along * r * 0.08, centre + across * r * end]
            tone = colour * light[n] * (1.0 + 0.2 * middle) * rng.uniform(0.85, 1.1)
            plant.line(nodes[n, 2] + 3e-4, points, max(0.008, r * rng.uniform(0.035, 0.08)), tone)


def _pillars(plant, rng, nodes, radii, spec, height, lit) -> None:
    """A banyan's pillar roots: air roots let down from its limbs that have reached the ground, rooted and
    thickened into trunks of their own, so the old tree stands on many legs. Often two or three come down
    together and grow into one another. spec["pillars"] is how many; the thickest is about a third of the
    trunk's width. Drawn behind the limbs they hang from."""
    count = spec["pillars"]
    colours = spec.get("root", spec["bark"]["colours"])
    trunk = spec["girth"]
    reach = spec["crown"]["wide"] * height
    limbs = np.flatnonzero((radii > trunk * 0.05) & (radii < trunk * 0.3) & (nodes[:, 1] > 0.22 * height) & (nodes[:, 1] < 0.6 * height)
                           & (np.abs(nodes[:, 0]) > trunk * 1.5) & (np.abs(nodes[:, 0]) < reach * 0.85))
    if len(limbs) == 0:
        return
    # spread them out: no two from the same place
    order = rng.permutation(limbs)
    chosen = []
    for n in order:
        if all(np.hypot(*(nodes[n, [0, 2]] - nodes[m, [0, 2]])) > reach * 0.18 for m in chosen):
            chosen.append(n)
        if len(chosen) >= count:
            break
    for k, n in enumerate(chosen):
        top = nodes[n, :2].copy()
        light = float(lit.light(nodes[n][None, :])[0]) if lit is not None else 0.6
        tone = [np.array(colour, np.float64) * (0.55 + 0.45 * light) for colour in colours]
        strands = rng.integers(1, 4)
        thick = trunk * rng.uniform(0.12, 0.32)
        for s in range(strands):
            foot = top[0] + rng.normal(0.0, 0.08) * top[1] + (s - (strands - 1) * 0.5) * thick * 0.9
            t = np.linspace(0.0, 1.0, 14)
            # it hangs straight down, then flares where it has rooted
            path = np.stack([foot + (top[0] - foot) * t ** 1.5 + np.sin(t * rng.uniform(4.0, 8.0)) * thick * 0.25 * np.sin(np.pi * t), -0.03 + (top[1] + 0.03) * t], axis=1)
            half = (thick * 0.5 / strands ** 0.4) * (1.0 - 0.35 * t) * (1.0 + 0.9 * np.exp(-t / 0.05))
            na._stem(plant, rng, path, half, tone, nodes[n, 2] - 0.05 - 1e-3 * (k * 4 + s), 0.0)
            for _ in range(int(top[1] * 3)):  # the grain of it: fine dark lines down the root
                at = rng.uniform(0.05, 0.95)
                off = rng.uniform(-0.6, 0.6)
                where = np.array([np.interp(at, t, path[:, 0]), np.interp(at, t, path[:, 1])])
                w = np.interp(at, t, half)
                plant.line(nodes[n, 2] - 0.05 - 1e-3 * (k * 4 + s) + 1e-4, [where + [off * w, 0.0], where + [off * w, -top[1] * rng.uniform(0.05, 0.15)]],
                           max(0.01, w * 0.08), tone[0] * rng.uniform(0.8, 1.0))


def _curtains(plant, rng, nodes, radii, spec, height, lit) -> None:
    """A banyan's young air roots: bunches of fine strands hanging straight down from its limbs like a fringe,
    most of them stopping in the air, a few long enough to touch the ground. spec["curtains"] is how many
    bunches."""
    colours = spec.get("root", spec["bark"]["colours"])
    trunk = spec["girth"]
    limbs = np.flatnonzero((radii > trunk * 0.02) & (radii < trunk * 0.25) & (nodes[:, 1] > 0.3 * height) & (nodes[:, 1] < 0.7 * height))
    if len(limbs) == 0:
        return
    for k, n in enumerate(rng.choice(limbs, spec["curtains"])):
        top = nodes[n, :2]
        light = float(lit.light(nodes[n][None, :])[0]) if lit is not None else 0.6
        for s in range(rng.integers(3, 9)):
            x = top[0] + rng.normal(0.0, 0.12)
            reach = top[1] + 0.03 if rng.uniform() < 0.12 else top[1] * rng.uniform(0.12, 0.6) ** 1.3
            t = np.linspace(0.0, 1.0, 5)
            strand = np.stack([x + rng.normal(0.0, 0.02, 5) * t * reach, top[1] - reach * t], axis=1)
            tone = na._tone(colours, light * rng.uniform(0.4, 0.9))
            plant.line(nodes[n, 2] + 0.02 + 1e-4 * s, strand, rng.uniform(0.014, 0.03), tone)


PAINTERS = {
    "jp_tree": {"grow": tree, "sway": 0.012, "lies": False},
}


KINDS = {
    # ---- the cool mountains and the north ----
    "japanese_beech": ("broadleaf_tree", "T", 4, each(leafy, dict(girth=1.6, pipe=2.7, bark=BUNA_BARK, leaves=BUNA, outline="round", clumps=26, cover=7.0, up=0.2, dense=1.7, gnarl=0.12, wave=0.03,
                                                                 wood_light=0.4, crown={"clump": 0.1, "shell": 0.78, "flat": 0.45}, dead=0.05, bare_below=0.18),
        dict(height=27, wide=0.3, bole=0.3),
        dict(height=29, wide=0.29, bole=0.32, trunks=3, stems_spread=0.03, splay=0.2, girth=1.0),
        dict(height=24, wide=0.33, bole=0.25, tilt=0.08, skew=0.12),
        dict(height=18, wide=0.24, bole=0.22, girth=0.8, outline="na_egg"))),
    "mongolian_oak": ("broadleaf_tree", "W", 4, each(leafy, dict(girth=1.6, bark=MIZUNARA_BARK, leaves=MIZUNARA, outline="round", clumps=24, cover=6.5, up=0.02, dense=1.6, gnarl=0.26, wave=0.05, pipe=2.9,
                                                                wood_light=0.4, crown={"clump": 0.12, "shell": 0.82, "from": 0.85}, dead=0.1),
        dict(height=28, wide=0.45, bole=0.22, skew=0.15),
        dict(height=32, wide=0.4, bole=0.28, girth=1.9),
        dict(height=24, wide=0.52, bole=0.16, girth=2.0, sag=0.2, clear=3.0, lift=0.1, tilt=-0.05),
        dict(height=20, wide=0.4, bole=0.2, girth=1.0, trunks=2, stems_spread=0.01, splay=0.15))),
    # ---- the farm woods (satoyama) ----
    "konara_oak": ("jp_tree", "W", 4, each(leafy, dict(bark=KONARA_BARK, leaves=KONARA, outline="round", clumps=16, cover=4.2, up=0.2, dense=1.2, gnarl=0.2, wave=0.05, lean=0.06,
                                                      wood_light=0.5, crown={"clump": 0.1, "shell": 0.8, "from": 0.85}, dead=0.15, leaf={"odd": [(0.02, DRY_LEAF, "any")]}),
        dict(height=17, girth=0.5, wide=0.4, bole=0.35, trunks=3, stems_spread=0.015, splay=0.2, stool=0.5),
        dict(height=19, girth=0.6, wide=0.38, bole=0.32, tilt=0.05),
        dict(height=14, girth=0.38, wide=0.45, bole=0.3, trunks=5, stems_spread=0.02, splay=0.28, stool=0.6),
        dict(height=18, girth=0.45, wide=0.4, bole=0.34, trunks=2, stems_spread=0.01, splay=0.15, skew=-0.2, stool=0.45))),
    # ---- the warm laurel forest of the south-west ----
    "evergreen_oak": ("broadleaf_tree", "W", 4, each(leafy, dict(girth=1.2, bark=SHII_BARK, leaves=SHII, outline="dome", clumps=40, cover=8.0, up=0.25, dense=2.2, gnarl=0.18, pipe=2.8,
                                                                wood_light=0.35, crown={"clump": 0.13, "shell": 0.9, "flat": 0.7}, dead=0.0,
                                                                leaf={"long": 0.2, "wide": 0.11, "odd": [(0.05, GLOSS, "sun")]}),
        dict(height=20, wide=0.5, bole=0.2, trunks=2, stems_spread=0.012, splay=0.18),
        dict(height=23, wide=0.45, bole=0.22, girth=1.5, leaf={"odd": [(0.5, SHII_FLOWER, "sun"), (0.04, GLOSS, "sun")]}),
        dict(height=16, wide=0.55, bole=0.16, trunks=3, stems_spread=0.015, splay=0.22, skew=0.15, leaves=KASHI),
        dict(height=13, wide=0.42, bole=0.2, girth=0.6, leaves=KASHI))),
    "camphor_tree": ("broadleaf_tree", "W", 4, each(leafy, dict(girth=2.6, bark=KUSU_BARK, leaves=KUSU, outline="round", clumps=34, cover=7.0, up=0.12, dense=1.9, gnarl=0.2, wave=0.04, pipe=3.0, flare=0.6,
                                                               wood_light=0.45, crown={"clump": 0.12, "shell": 0.88, "from": 1.0, "flat": 0.6}, dead=0.03,
                                                               leaf={"long": 0.26, "wide": 0.15, "odd": [(0.04, GLOSS, "sun")]}),
        dict(height=26, wide=0.55, bole=0.17),
        dict(height=30, wide=0.5, bole=0.19, girth=3.4),
        dict(height=22, wide=0.6, bole=0.12, girth=2.2, skew=0.15, trunks=2, stems_spread=0.01, splay=0.25),
        dict(height=18, wide=0.5, bole=0.16, girth=1.3))),
    "zelkova": ("broadleaf_tree", "W", 4, each(leafy, dict(girth=1.3, bark=KEYAKI_BARK, leaves=KEYAKI, outline="vee", clumps=26, cover=4.5, up=0.6, dense=1.3, gnarl=0.08, wave=0.02,
                                                          wood_light=0.5, crown={"clump": 0.09, "shell": 0.85, "from": 2.6}, bare_below=0.3, dead=0.05, leaf={"long": 0.18, "wide": 0.09}),
        dict(height=25, wide=0.45, bole=0.11),
        dict(height=28, wide=0.42, bole=0.11, girth=1.6),
        dict(height=20, wide=0.45, bole=0.1, skew=0.1, tilt=0.03),
        dict(height=14, wide=0.32, bole=0.14, girth=0.6))),
    "japanese_maple": ("broadleaf_tree", "M", 4, each(leafy, dict(girth=0.35, bark=MOMIJI_BARK, leaves=MOMIJI, outline="round", clumps=20, cover=3.8, up=0.05, dense=1.0, gnarl=0.22, wave=0.08, lean=0.08, pipe=2.5,
                                                                 wood_light=0.55, crown={"clump": 0.1, "shell": 0.85, "flat": 0.35}, dead=0.05,
                                                                 leaf={"shape": "jp_hand", "long": 0.11, "wide": 0.11}),
        dict(height=9, wide=0.55, bole=0.18, trunks=2, stems_spread=0.02, splay=0.3),
        dict(height=11, wide=0.5, bole=0.2, tilt=0.22, skew=0.3),
        dict(height=8, wide=0.6, bole=0.16, trunks=3, stems_spread=0.02, splay=0.3, leaves=MOMIJI_RED),
        dict(height=12, wide=0.5, bole=0.22, leaves=MOMIJI_ORANGE, leaf={"odd": [(0.35, AUTUMN_RED, "any")]}))),
    "mountain_cherry": ("jp_tree", "W", 4, each(leafy, dict(girth=0.8, bark=SAKURA_BARK, leaves=SAKURA, outline="round", clumps=18, cover=4.5, up=0.15, dense=1.2, gnarl=0.22, pipe=2.7,
                                                           wood_light=0.5, crown={"clump": 0.1, "shell": 0.82, "from": 0.9}, dead=0.08, bands=[(170, 140, 120), 7.0]),
        dict(height=17, wide=0.48, bole=0.22),
        dict(height=19, wide=0.42, bole=0.25, leaves=SAKURA_NEW, cover=5.0, leaf={"odd": [(0.85, BLOSSOM, "any"), (0.5, BLOSSOM, "sun")]}),
        dict(height=15, wide=0.55, bole=0.18, skew=0.2, tilt=0.06),
        dict(height=12, wide=0.4, bole=0.22, girth=0.45))),
    # ---- the tree line ----
    "ermans_birch": ("broadleaf_tree", "T", 4, each(leafy, dict(girth=0.4, bark=DAKEKANBA_BARK, leaves=DAKEKANBA, outline="round", clumps=12, cover=3.2, up=0.15, dense=1.0, gnarl=0.3, wave=0.12, lean=0.1, flare=0.3,
                                                               wood_light=0.6, crown={"clump": 0.09, "shell": 0.75}, dead=0.15,
                                                               leaf={"long": 0.15, "wide": 0.1, "habit": "hang", "droop": 0.01}),
        dict(height=15, wide=0.3, bole=0.3, trunks=3, stems_spread=0.02, splay=0.3, tilt=0.08),
        dict(height=18, wide=0.25, bole=0.35, girth=0.6, tilt=-0.06),
        dict(height=11, wide=0.35, bole=0.25, trunks=2, stems_spread=0.02, splay=0.25, tilt=0.15, skew=0.3),
        dict(height=4, wide=0.7, bole=0.15, trunks=4, stems_spread=0.05, splay=0.6, tilt=0.3, skew=0.4, girth=0.15, gnarl=0.4))),
    # ---- wet ground ----
    "japanese_alder": ("broadleaf_tree", "T", 4, each(leafy, dict(bark=HANNOKI_BARK, leaves=HANNOKI, outline="na_egg", wide=0.17, cover=4.2, clumps=14, up=0.25, dense=1.3, gnarl=0.12, lean=0.03, wave=0.03,
                                                                 wood_light=0.5, crown={"clump": 0.08, "shell": 0.75}, dead=0.1),
        dict(height=17, bole=0.34, girth=0.45),
        dict(height=20, bole=0.45, girth=0.55, wide=0.15, outline="na_spire"),
        dict(height=13, bole=0.35, girth=0.3, tilt=0.06, trunks=2, stems_spread=0.01, splay=0.1),
        dict(height=16, bole=0.42, girth=0.4, skew=0.2, wide=0.19))),
    # ---- Okinawa and Amami ----
    "banyan": ("jp_tree", "W", 4, each(leafy, dict(girth=1.0, bark=GAJUMARU_BARK, root=GAJUMARU_ROOT, leaves=GAJUMARU, outline="round", clumps=30, cover=6.5, up=0.0, dense=1.7, gnarl=0.22, wave=0.06, pipe=2.9,
                                                  trunks=3, stems_spread=0.015, splay=0.12, flare=0.7, wood_light=0.4, crown={"clump": 0.11, "shell": 0.85, "from": 1.0, "flat": 0.55}, dead=0.0,
                                                  leaf={"long": 0.16, "wide": 0.09, "odd": [(0.03, GLOSS, "sun")]}),
        dict(height=12, wide=0.7, bole=0.34, clear=3.6, pillars=5, curtains=40),
        dict(height=16, wide=0.62, bole=0.36, clear=4.6, pillars=8, curtains=55),
        dict(height=9, wide=0.6, bole=0.34, clear=2.8, pillars=2, curtains=30),
        dict(height=14, wide=0.8, bole=0.3, clear=3.6, pillars=12, curtains=60, skew=0.15))),
    "fukugi": ("broadleaf_tree", "T", 4, each(leafy, dict(girth=0.4, bark=FUKUGI_BARK, leaves=FUKUGI, outline="column", wide=0.14, bole=0.12, clumps=30, cover=9.0, dense=2.4, up=0.5, gnarl=0.08, lean=0.01, wave=0.01,
                                                         wood_light=0.4, crown={"clump": 0.08, "shell": 0.8, "from": 0.7}, dead=0.0,
                                                         leaf={"long": 0.18, "wide": 0.12, "odd": [(0.05, GLOSS, "sun")]}),
        dict(height=13),
        dict(height=16, wide=0.12, girth=0.5),
        dict(height=10, wide=0.16),
        dict(height=18, wide=0.13, bole=0.2, girth=0.6))),
}
