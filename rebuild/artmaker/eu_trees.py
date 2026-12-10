"""The trees of Europe: the oaks, beech, hornbeam, lime, ash, maples and sweet chestnut of the broadleaved
lowlands; the birches, aspen and rowan of the north; the poplars, alder, robinia and Russian olive of the river
plains and the Pannonian steppe; the spruce, pine, fir, larch and arolla of the taiga and the Alps; the
maritime and stone pines, holm oak, carob, cypress and junipers of the Mediterranean and the Iberian meseta;
and the old meadow apple, the almond and the wild cherry.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). Broadleaved kinds are made with na_broadleaf's leafy and each, so every picture of a
kind is a tree of its own (an age, a season or a look); the conifers use na_conifers' conifer painter and its
tree() settings, as af_trees' Aleppo pine and jp_conifers' trees do.

One painter is this module's own:
  "eu_tree_broadleaf" grows a tree as af_trees' af_tree_broadleaf does (wood.py's skeleton, limbs, bark and
  leaves; na_broadleaf's lean, sag and the black bars of birch bark; jp_broadleaf's fanned stems; sa_trees'
  weeping twigs and swollen foot; sa_trees' wind-flagged crown) and adds two things European trees need: a
  sweet chestnut's bark, whose furrows twist round the trunk and so run slantwise across it seen from the side
  ("spiral": [how steep, 1 straight up, 0 square across; furrows to a metre]), short and soft as giant bark
  must be; and fruit set in front of the sunlit leaves ("fruit": [how many, radius, colours, how many to a
  bunch]): the old meadow apple's apples and the rowan's scarlet berry bunches. Blossom (almond, apple, cherry,
  robinia) is the leaves' own colour or their "odd" share, as the Japanese cherry does it.

Sizes are real, in metres, from Muse's reviewed table (muse-bridge/reviewed/2026-12-10-europe-plants-side-on-
v2.csv and .md, with the critics' notes) where it gives them: pedunculate and sessile oak 30 m; beech 35 m;
hornbeam 20 m; small-leaved lime 30 m with a crown of about 12 m (inferred by Muse, accepted by the critic);
ash 28 m; sycamore 30 m; field maple 15 m; sweet chestnut 25 m (20-35); silver birch 20 m; downy birch 15 m in
the taiga, 6 m as the Lapland treeline mountain birch and 3 m in Iceland (about 2 m at altitude in the west,
over 10 m in sheltered lowlands: Suo 74, 2023); aspen 20 m; rowan 10 m; hybrid black poplar 40 m (40-45);
Lombardy poplar 20-30 m by 3-5 m wide; Norway spruce 35-40 m; Siberian spruce 25 m; Scots pine 25 m; silver
fir 45 m; European larch 35 m; arolla pine 20 m, 8-12 m at the treeline (the critic's note); holm oak 20 m,
10 m on the cold meseta; maritime pine 25 m (20-35); stone pine 15-16 m with a crown over 8 m; carob 10 m (to
15); Italian cypress 22 m and under a tenth as wide; robinia 20 m; Russian olive 7 m (to about 11); Spanish
juniper 8 m (5-12). Not in the table, so my own judgement from the literature I know and photographs: black
alder 20-25 m; Phoenician juniper 2-8 m; wild (old meadow) apple 8-10 m and as wide, unpruned; almond 6-8 m;
wild cherry 20-25 m. The height drawn for each picture is chosen inside these ranges; crown widths not in the
table, trunk girths and every colour are judged from what the trees look like in photographs.

Merged or left out: sessile and pedunculate oak are kept apart (the sessile one is drawn straighter, taller-
boled and more regular, as the table's winter note says, and as the stunted Atlantic oakwood form), but they
are close side-on. Siberian spruce is one picture of norway_spruce, as the table says it looks the same at
road distance."""
import numpy as np

import jp_broadleaf as jp
import na_broadleaf as na
import na_conifers as con
import sa_trees as sa
import wood
from na_broadleaf import each, leafy
from paint import Plant


def _outline(*points):
    """A crown outline through these (height share, width share) points."""
    ts, ws = np.array(points, np.float64).T
    return lambda t: np.interp(t, ts, ws)


# ---- crown outlines of this module's own (width at each height, 0 lowest leaves to 1 top) ----
# a lime's or a hornbeam's tall dome: full low down, rounded and high at the top
wood.CROWNS.setdefault("eu_tall_dome", _outline((0.0, 0.55), (0.2, 0.9), (0.45, 1.0), (0.7, 0.88), (0.88, 0.6), (1.0, 0.15)))
# a broad oak: wide from low down, the top broad and uneven
wood.CROWNS.setdefault("eu_broad", _outline((0.0, 0.6), (0.25, 0.95), (0.5, 1.0), (0.75, 0.85), (0.92, 0.5), (1.0, 0.15)))
# a narrow flame: a wild Lombardy poplar's column, widest low and tapering to a soft point
wood.CROWNS.setdefault("eu_flame", _outline((0.0, 0.5), (0.12, 0.9), (0.3, 1.0), (0.6, 0.82), (0.85, 0.5), (1.0, 0.1)))
# a fan: an ash's or an elm's crown, narrow at its foot and opening upward to a broad rounded top
wood.CROWNS.setdefault("eu_fan", _outline((0.0, 0.3), (0.3, 0.7), (0.6, 0.95), (0.8, 1.0), (0.93, 0.75), (1.0, 0.3)))

# ---- bark: dark, middle, sunlit; marks are what it is like close up (see wood._bark_marks) ----
OAK_BARK = {"colours": [(50, 46, 40), (100, 94, 84), (152, 146, 132)], "marks": ("streak", [(28, 26, 22), (128, 122, 110), (66, 62, 54)], 1.6)}
SESSILE_BARK = {"colours": [(58, 56, 52), (110, 106, 98), (162, 158, 146)], "marks": ("streak", [(34, 32, 30), (138, 134, 124)], 1.4)}
BEECH_BARK = {"colours": [(86, 88, 86), (146, 148, 144), (200, 202, 196)], "marks": ("patch", [(168, 172, 164), (122, 124, 120), (150, 164, 140)], 0.3)}
HORNBEAM_BARK = {"colours": [(76, 78, 76), (132, 134, 128), (186, 188, 180)], "marks": ("streak", [(100, 102, 98), (166, 168, 160)], 0.9)}
LIME_BARK = {"colours": [(48, 44, 40), (96, 90, 82), (146, 140, 128)], "marks": ("streak", [(32, 30, 26), (122, 116, 106)], 1.3)}
ASH_BARK = {"colours": [(76, 78, 72), (134, 136, 126), (184, 186, 174)], "marks": ("streak", [(54, 56, 52), (158, 160, 150)], 1.2)}
SYCAMORE_BARK = {"colours": [(72, 66, 58), (130, 122, 110), (180, 172, 158)], "marks": ("patch", [(160, 138, 110), (104, 96, 86), (176, 166, 150)], 0.7)}
FIELD_MAPLE_BARK = {"colours": [(56, 50, 44), (108, 98, 86), (156, 146, 130)], "marks": ("streak", [(36, 32, 28), (134, 124, 110)], 1.4)}
CHESTNUT_BARK = {"colours": [(52, 44, 38), (102, 90, 78), (152, 140, 124)], "marks": ("fleck", [(36, 30, 26), (128, 116, 102)], 0.8)}
SILVER_BIRCH_BARK = {**na.BIRCH_BARK, "foot": [0.12, (40, 36, 34)]}
DOWNY_BIRCH_BARK = {"colours": [(110, 106, 102), (190, 186, 178), (232, 228, 220)], "marks": ("patch", [(170, 160, 150), (214, 208, 198), (130, 120, 112)], 0.4),
                    "twigs": [[(48, 32, 28), (92, 64, 54), (132, 98, 84)], 0.012, 0.04], "scars": ("bars", 0.6), "foot": [0.06, (56, 50, 46)]}
ASPEN_BARK = {**na.ASPEN_BARK, "colours": [(110, 118, 104), (176, 184, 166), (222, 228, 210)], "foot": [0.1, (50, 48, 44)]}
ROWAN_BARK = {"colours": [(70, 68, 64), (128, 124, 116), (180, 176, 166)], "marks": ("fleck", [(96, 92, 86), (156, 152, 144)], 0.6)}
POPLAR_BARK = {"colours": [(46, 44, 40), (94, 90, 82), (144, 140, 128)], "marks": ("streak", [(26, 24, 22), (120, 116, 106), (60, 58, 52)], 2.0)}
LOMBARDY_BARK = {"colours": [(56, 54, 48), (108, 104, 94), (160, 156, 142)], "marks": ("streak", [(34, 32, 30), (134, 130, 118)], 1.6)}
ALDER_BARK = {"colours": [(32, 30, 28), (68, 64, 60), (110, 106, 98)], "marks": ("fleck", [(20, 18, 18), (90, 86, 80)], 1.6)}
ROBINIA_BARK = {"colours": [(46, 38, 32), (96, 82, 68), (146, 130, 110)], "marks": ("streak", [(26, 22, 18), (124, 110, 92), (64, 54, 44)], 2.2)}
OLEASTER_BARK = {"colours": [(50, 40, 34), (100, 84, 70), (150, 132, 114)], "marks": ("streak", [(30, 24, 20), (126, 108, 92)], 1.6)}
APPLE_BARK = {"colours": [(56, 50, 44), (110, 100, 88), (160, 150, 134)], "marks": ("patch", [(84, 76, 66), (138, 128, 112), (120, 128, 96)], 0.6)}
ALMOND_BARK = {"colours": [(38, 32, 30), (82, 70, 64), (128, 114, 104)], "marks": ("streak", [(24, 20, 18), (104, 92, 84)], 1.6)}
CHERRY_BARK = {"colours": [(66, 34, 30), (124, 70, 60), (176, 120, 104)], "marks": ("fleck", [(96, 54, 46), (160, 110, 96)], 0.6)}
CAROB_BARK = {"colours": [(58, 52, 48), (112, 104, 96), (162, 154, 142)], "marks": ("fleck", [(40, 36, 32), (136, 128, 118)], 1.4)}
HOLM_BARK = {"colours": [(34, 30, 28), (70, 64, 58), (112, 104, 96)], "marks": ("fleck", [(20, 18, 16), (92, 86, 78), (50, 46, 42)], 4.0)}
THURIFERA_BARK = {"colours": [(70, 56, 48), (130, 112, 98), (180, 164, 148)], "marks": ("streak", [(48, 38, 32), (164, 150, 134)], 1.6)}
PHOENICEA_BARK = {"colours": [(66, 52, 44), (124, 104, 90), (174, 156, 138)], "marks": ("streak", [(46, 36, 30), (158, 142, 124)], 1.6)}
# conifers (na_conifers bark): short, soft marks, these are drawn big
SPRUCE_BARK = con.scaly([(58, 44, 38), (108, 88, 76), (154, 134, 118)], 1.0)
PINE_FOOT = con.plated([(52, 44, 40), (106, 94, 86), (154, 142, 130)], [(124, 110, 100), (142, 128, 116), (96, 86, 80)], 0.8, deep=(30, 24, 22))
PINE_UPPER = con.bark([(140, 66, 36), (196, 112, 66), (236, 164, 110)],
                      ("patch", [(222, 150, 100), (170, 90, 54), (236, 180, 130)], 5.0, (0.06, 0.16), (0.025, 0.05)),
                      ("cross", [(110, 52, 30)], 5.0, (0.03, 0.08), (0.008, 0.014)))
FIR_BARK = con.bark([(86, 88, 86), (146, 148, 144), (196, 198, 190)], ("cross", [(108, 110, 106), (160, 162, 156)], 4.0, (0.06, 0.16), (0.012, 0.025)),
                    ("plate", [(160, 162, 154), (122, 124, 120)], 2.5, (0.1, 0.22), (0.04, 0.07)))
LARCH_BARK = con.scaly([(78, 46, 36), (140, 90, 70), (186, 136, 110)], 1.0)
AROLLA_BARK = con.scaly([(62, 56, 52), (114, 104, 96), (160, 150, 138)], 0.9)
MARITIME_BARK = con.plated([(54, 30, 22), (118, 70, 48), (172, 118, 86)], [(150, 92, 62), (170, 112, 78), (126, 74, 50)], 1.0, deep=(22, 12, 10))
STONE_PINE_BARK = con.plated([(70, 46, 36), (136, 98, 74), (186, 148, 116)], [(176, 120, 84), (198, 146, 108), (150, 100, 72), (160, 150, 136)], 1.0, deep=(40, 26, 20))
CYPRESS_BARK = con.bark([(70, 58, 50), (128, 110, 96), (176, 158, 140)], ("line", [(50, 40, 34), (98, 82, 70)], 6.0, (0.2, 0.5), (0.015, 0.03)))

# ---- leaves: dark, middle, sunlit ----
OAK = [(14, 34, 18), (44, 82, 36), (114, 148, 68)]
OAK_AUTUMN = [(80, 54, 20), (150, 108, 40), (204, 164, 80)]
SESSILE = [(16, 38, 20), (50, 90, 40), (124, 160, 76)]
BEECH = [(18, 46, 20), (62, 114, 44), (150, 190, 84)]
BEECH_SPRING = [(40, 82, 26), (112, 166, 58), (196, 226, 120)]
BEECH_AUTUMN = [(96, 40, 14), (176, 90, 30), (228, 150, 64)]
HORNBEAM = [(18, 42, 20), (58, 102, 44), (136, 176, 82)]
HORNBEAM_AUTUMN = [(110, 84, 20), (186, 150, 44), (236, 204, 96)]
LIME = [(12, 32, 16), (44, 84, 36), (116, 152, 70)]
ASH = [(26, 50, 26), (76, 116, 54), (156, 188, 100)]
SYCAMORE = [(12, 34, 16), (42, 80, 34), (108, 146, 66)]
FIELD_MAPLE = [(22, 46, 22), (66, 110, 46), (146, 182, 88)]
FIELD_MAPLE_AUTUMN = [(120, 92, 16), (200, 166, 40), (244, 218, 100)]
CHESTNUT = [(16, 40, 18), (52, 94, 38), (130, 166, 74)]
BIRCH = [(30, 58, 28), (84, 134, 56), (166, 200, 98)]
BIRCH_AUTUMN = [(120, 96, 24), (204, 172, 50), (246, 226, 112)]
MOUNTAIN_BIRCH = [(32, 54, 30), (86, 124, 60), (164, 190, 106)]
ASPEN = [(36, 62, 30), (98, 140, 60), (178, 204, 104)]
ASPEN_AUTUMN = [(130, 82, 14), (214, 160, 36), (250, 220, 96)]
ROWAN = [(22, 46, 22), (66, 112, 48), (146, 184, 92)]
ROWAN_AUTUMN = [(110, 30, 14), (186, 72, 28), (236, 140, 64)]
POPLAR = [(20, 44, 20), (62, 106, 44), (144, 184, 86)]
LOMBARDY = [(18, 42, 20), (58, 102, 42), (138, 178, 82)]
ALDER = [(10, 30, 16), (36, 72, 34), (96, 136, 66)]
ROBINIA = [(32, 56, 26), (90, 130, 56), (170, 200, 104)]
OLEASTER = [(70, 80, 70), (140, 150, 136), (206, 214, 200)]
APPLE = [(20, 44, 20), (62, 104, 44), (140, 176, 86)]
APPLE_BLOSSOM = [(186, 150, 150), (232, 206, 206), (252, 242, 240)]
ALMOND = [(36, 58, 34), (96, 126, 72), (172, 194, 128)]
ALMOND_BLOSSOM = [(196, 150, 160), (238, 206, 212), (254, 244, 244)]
CHERRY = [(16, 40, 18), (52, 96, 38), (132, 170, 78)]
CHERRY_BLOSSOM = [(190, 186, 176), (236, 234, 226), (254, 254, 250)]
CHERRY_AUTUMN = [(120, 26, 20), (196, 78, 36), (240, 150, 70)]
CAROB = [(6, 20, 10), (22, 50, 22), (66, 100, 44)]
HOLM = [(14, 26, 18), (42, 62, 40), (100, 118, 82)]
THURIFERA = [(22, 36, 30), (58, 82, 64), (122, 144, 112)]
PHOENICEA = [(30, 44, 24), (80, 104, 54), (156, 172, 104)]
# conifer foliage
SPRUCE = [(10, 26, 20), (30, 60, 42), (86, 120, 80)]
SCOTS_PINE = [(24, 42, 34), (64, 98, 76), (140, 168, 136)]
SILVER_FIR = [(8, 26, 20), (28, 62, 44), (84, 124, 90)]
LARCH = [(52, 78, 36), (116, 158, 70), (196, 222, 130)]
LARCH_GOLD = [(118, 72, 20), (204, 146, 50), (246, 210, 110)]
AROLLA = [(14, 30, 26), (40, 72, 56), (104, 138, 110)]
MARITIME = [(34, 48, 22), (90, 110, 50), (170, 180, 98)]
STONE_PINE = [(22, 44, 24), (60, 100, 52), (136, 172, 100)]
CYPRESS = [(8, 22, 14), (26, 52, 32), (76, 104, 64)]

DRY_LEAF = (150, 112, 64)
YELLOW_LEAF = (206, 186, 72)
WHITE_FLOWER = (244, 242, 232)
APPLES = [(110, 40, 16), (190, 96, 34), (232, 176, 70)]
ROWAN_BERRIES = [(130, 14, 10), (214, 50, 22), (250, 118, 60)]


# ---- the eu_tree_broadleaf painter ----

def tree(rng: np.random.Generator, spec: dict) -> Plant:
    """One tree, grown as af_trees' af_tree_broadleaf grows one, with spiral bark, birch bars and fruit if its
    settings name them."""
    spec = na._picture(spec)
    plant = Plant()
    height = spec["height"] * rng.uniform(0.96, 1.04)
    trunks = spec.get("trunks", 1)
    nodes, parents = wood._skeleton(jp._Fanned(rng, trunks) if spec.get("fan") and trunks > 1 else rng, spec, height)
    nodes = na._bent(rng, nodes, spec, height)
    flag = spec.get("flag", 0.0)
    if flag:  # the wind has pushed every limb to leeward, the high ones most, and pressed the top down
        y = np.clip(nodes[:, 1] / height, 0.0, 1.5)
        nodes[:, 0] += flag * height * y ** 1.4 * (1.0 + 0.4 * np.clip(nodes[:, 0] / height, -1.0, 1.0))
        nodes[:, 1] *= 1.0 - 0.25 * y ** 2
    if spec.get("weep"):
        nodes, parents = sa._weep(rng, nodes, parents, spec, height)
    radii, carried = wood._thickness(nodes, parents, spec, height)
    leaves = wood._leaves(rng, nodes, parents, radii, carried, spec, height)
    clear = spec.get("clear", 0.0)
    if clear > 0.0 and len(leaves["at"]):
        floor = clear * 0.75
        low = leaves["at"][:, 1] < floor
        leaves["at"][low, 1] = floor + np.abs(leaves["at"][low, 1] - floor) * 0.6
    shade = wood._Shade(leaves["at"], spec.get("dense", 1.0)) if len(leaves["at"]) else None
    lit = na._SideLit(shade, spec.get("wood_light", 0.3)) if shade is not None else None
    if "twigs" in spec["bark"]:
        na._paint_wood(plant, rng, nodes, parents, radii, spec, height, lit)
    else:
        wood._paint_wood(plant, rng, nodes, parents, radii, spec, height, lit, np.zeros(3))
    if spec["bark"].get("scars"):
        na._scars(plant, rng, nodes, parents, radii, spec, height, shade)
    if spec.get("spiral"):
        _spiral(plant, rng, nodes, parents, radii, spec, lit)
    if spec.get("caudex"):
        sa._caudex(plant, rng, spec, radii[0])
    if len(leaves["at"]):
        wood._paint_leaves(plant, rng, leaves, spec, shade, np.zeros(3), height)
        if spec.get("tufts"):
            na._tufts(plant, rng, leaves["at"], spec, shade)
        if spec.get("fruit"):
            _fruit(plant, rng, leaves["at"], spec, height, shade)
    return plant


def _spiral(plant, rng, nodes, parents, radii, spec, lit) -> None:
    """A sweet chestnut's bark: deep furrows that twist round the trunk, so from the side they run slantwise
    across it. Each furrow is short and soft: a dark stroke with a pale ridge beside it."""
    slant, per = spec["spiral"]
    least = spec["girth"] * 0.2
    across_at = wood._across(nodes, parents, radii)
    light = 0.4 + 0.6 * (lit.light(nodes) if lit is not None else np.ones(len(nodes)))
    dark = np.array(spec["bark"]["colours"][0], np.float64)
    pale = np.array(spec["bark"]["colours"][2], np.float64)
    for n in range(1, len(nodes)):
        p = parents[n]
        if p < 0 or radii[n] < least:
            continue
        a, b = nodes[p, :2], nodes[n, :2]
        along = b - a
        length = np.hypot(*along)
        if length < 1e-9:
            continue
        along /= length
        across = across_at[n]
        r = radii[n]
        way = along * slant + across * (1.0 - slant)
        way /= np.hypot(*way)
        for _ in range(rng.poisson(length * per * r * 2.0)):
            off = rng.uniform(-0.8, 0.8)
            centre = a + along * length * rng.uniform(0.0, 1.0) + across * r * off
            run = r * rng.uniform(0.3, 0.6) * (1.0 - abs(off) * 0.5)
            if centre[1] - run < 0.02:
                continue
            tone = light[n] * (1.0 + 0.25 * off)
            plant.line(nodes[n, 2] + 3e-4, [centre - way * run, centre + way * run], r * 0.07, dark * tone * 0.85)
            plant.line(nodes[n, 2] + 2.9e-4, [centre - way * run + along * r * 0.08, centre + way * run + along * r * 0.08], r * 0.06, pale * tone * 0.92)


def _fruit(plant, rng, places, spec, height, shade) -> None:
    """Fruit on the outer twigs, in front of the leaves, most where the sun is: an apple tree's apples, a
    rowan's berry bunches ("fruit": [how many, radius in metres, colours, how many to a bunch])."""
    count, size, colours, bunch = spec["fruit"]
    light = shade.light(places)
    order = np.argsort(-(light + rng.uniform(0.0, 0.6, len(places))))[: max(count * 4, 1)]
    for n in rng.choice(order, min(count, len(order)), replace=False):
        at = places[n]
        tone = float(np.clip(0.35 + 0.65 * light[n], 0.0, 1.0))
        for j in range(bunch):
            spot = at[:2] + (rng.normal(0.0, size * 1.2, 2) if bunch > 1 else 0.0) - np.array([0.0, size * 0.6])
            colour = na._tone(colours, tone * rng.uniform(0.75, 1.1))
            z = at[2] + 0.02 * height + 1e-5 * j
            plant.disc(z, spot, size, colour, sides=9)
            plant.disc(z + 1e-6, spot + np.array([-0.3, 0.3]) * size, size * 0.38, np.minimum(colour * 1.25 + 20.0, 255.0), sides=6)


PAINTERS = {
    "eu_tree_broadleaf": {"grow": tree, "sway": 0.012, "lies": False},
}


def _conifer(height, girth, bark, leaves, **more):
    return con.tree(height, girth, bark, leaves, **more)


KINDS = {
    # ---- the broadleaved lowlands ----
    # pedunculate oak: a short massive trunk soon splitting into huge crooked, elbowed limbs that spread out
    # level, under a broad, lumpy, uneven crown with gaps of sky; the most recognisable winter silhouette
    "pedunculate_oak": ("eu_tree_broadleaf", "W", 5, each(leafy, dict(bark=OAK_BARK, leaves=OAK, outline="eu_broad", clumps=16, cover=4.6, up=-0.03, dense=1.5, gnarl=0.45, wave=0.08, lean=0.08,
                                                                      pipe=2.3, flare=0.35, wood_light=0.45, crown={"clump": 0.12, "shell": 0.85, "flat": 0.55, "from": 0.9, "points": 2400}, dead=0.1,
                                                                      leaf={"shape": "oval", "odd": [(0.03, DRY_LEAF, "any")]}),
        # an old open-grown field oak in summer, broader than it is tall
        dict(height=24, girth=2.7, wide=0.62, bole=0.14, skew=0.12, sag=0.3, clear=3.0, lift=0.1, flare=0.5),
        # the same in winter: bare, the massive elbowed limbs all showing
        dict(height=22, girth=2.2, wide=0.62, bole=0.13, count=0, skew=-0.15, twig=0.012, kill=2.6),
        # autumn, russet and gold, a limb lost on one side
        dict(height=26, girth=2.3, wide=0.5, bole=0.18, leaves=OAK_AUTUMN, skew=0.3, tilt=0.03, cover=4.0, clumps=13),
        # a forest oak: taller, the crown higher and narrower
        dict(height=30, girth=1.6, wide=0.36, bole=0.36, up=0.06, clumps=12, gnarl=0.5),
        # a young tree, 40 years old
        dict(height=12, girth=0.5, wide=0.44, bole=0.22, clumps=10, gnarl=0.35))),
    # sessile oak: straighter, the trunk running further up into the crown, the crown more regular and domed;
    # on the Atlantic hills (Dartmoor, Wales, the west of Ireland) a stunted, twisted, moss-dark wind-shaped oak
    "sessile_oak": ("eu_tree_broadleaf", "W", 4, each(leafy, dict(bark=SESSILE_BARK, leaves=SESSILE, outline="round", clumps=18, cover=5.0, up=0.08, dense=1.5, gnarl=0.3, wave=0.04, lean=0.04,
                                                                  pipe=2.4, flare=0.3, wood_light=0.45, crown={"clump": 0.11, "shell": 0.82, "flat": 0.6, "from": 0.9, "points": 2400}, dead=0.08,
                                                                  leaf={"shape": "oval", "odd": [(0.02, DRY_LEAF, "any")]}),
        dict(height=28, girth=1.5, wide=0.4, bole=0.32, skew=0.1),
        dict(height=24, girth=1.4, wide=0.46, bole=0.26, skew=-0.15, sag=0.2, clear=4.0, lift=0.1),
        # winter: bare, the trunk going straight up through the crown
        dict(height=27, girth=1.4, wide=0.42, bole=0.3, count=0, twig=0.012, kill=2.6),
        # an Atlantic oakwood oak on a windy hillside: knee-to-house high, twisted, pushed to leeward
        dict(height=7, girth=0.45, wide=0.48, bole=0.14, gnarl=0.6, wave=0.14, lean=0.14, trunks=2, fan=True, stems_spread=0.02, splay=0.4, flag=0.06, clumps=14, skew=0.3, up=0.2,
             crown={"flat": 0.9, "shell": 0.7, "clump": 0.14}, dead=0.25,
             bark={"colours": [(54, 60, 44), (100, 110, 80), (150, 158, 120)], "marks": ("fleck", [(80, 110, 50), (140, 160, 100), (60, 70, 50)], 2.0)}))),
    # beech: smooth silver-grey trunk; a dense, high, domed but lumpy crown; in the forest a tall clean
    # column of a trunk; open-grown, low limbs sweeping out and down; copper in autumn
    "beech": ("eu_tree_broadleaf", "W", 5, each(leafy, dict(bark=BEECH_BARK, leaves=BEECH, outline="round", clumps=22, cover=6.5, up=0.15, dense=1.8, gnarl=0.14, wave=0.03, lean=0.03,
                                                            pipe=2.6, flare=0.4, wood_light=0.5, crown={"clump": 0.1, "shell": 0.8, "flat": 0.55, "from": 0.9, "points": 2400}, dead=0.05,
                                                            leaf={"shape": "oval"}),
        # open-grown, its low limbs sweeping out and down
        dict(height=26, girth=1.4, wide=0.5, bole=0.14, sag=0.5, clear=1.5, lift=0.06, skew=0.1),
        # the forest beech: a tall smooth column and a high crown
        dict(height=35, girth=1.2, wide=0.3, bole=0.42, up=0.35, clumps=16, outline="eu_tall_dome", crown={"clump": 0.12, "shell": 0.9}),
        # copper in autumn
        dict(height=28, girth=1.3, wide=0.44, bole=0.2, leaves=BEECH_AUTUMN, skew=-0.15, sag=0.3, clear=2.0, lift=0.1),
        # bare in winter, with the young beech's dead leaves left on the lowest twigs
        dict(height=30, girth=1.3, wide=0.4, bole=0.25, count=0, twig=0.01, kill=2.4, up=0.25),
        # fresh green in spring, a younger tree
        dict(height=16, girth=0.5, wide=0.36, bole=0.16, leaves=BEECH_SPRING, clumps=14, sag=0.3, clear=1.0, lift=0.08))),
    # hornbeam: a fluted, sinewy grey trunk, often forking low, under a dense ovoid crown of small leaves
    "hornbeam": ("eu_tree_broadleaf", "W", 4, each(leafy, dict(bark=HORNBEAM_BARK, leaves=HORNBEAM, outline="eu_tall_dome", clumps=11, cover=4.4, up=0.4, dense=1.6, gnarl=0.3, wave=0.07, lean=0.06,
                                                               pipe=2.4, flare=0.35, wood_light=0.55, crown={"clump": 0.15, "shell": 0.92, "flat": 0.5, "from": 0.9, "points": 2200}, dead=0.14,
                                                               leaf={"shape": "oval"}),
        dict(height=18, girth=0.8, wide=0.36, bole=0.16, trunks=2, fan=True, stems_spread=0.01, splay=0.2),
        dict(height=20, girth=0.85, wide=0.32, bole=0.2, skew=0.15),
        dict(height=16, girth=0.7, wide=0.4, bole=0.14, leaves=HORNBEAM_AUTUMN, trunks=3, fan=True, stems_spread=0.015, splay=0.25),
        dict(height=10, girth=0.3, wide=0.34, bole=0.12, clumps=12, tilt=0.04))),
    # small-leaved lime: a tall, dense, high-domed crown of small heart-shaped leaves, the lowest limbs
    # arching down; a thicket of sprouts round the foot of an old one
    "small_leaved_lime": ("eu_tree_broadleaf", "T", 4, each(leafy, dict(bark=LIME_BARK, leaves=LIME, outline="eu_tall_dome", clumps=13, cover=5.0, up=0.25, dense=1.8, gnarl=0.24, wave=0.05, lean=0.04,
                                                                        pipe=2.4, flare=0.45, wood_light=0.45, crown={"clump": 0.13, "shell": 0.92, "flat": 0.5, "from": 0.85, "points": 2400}, dead=0.12,
                                                                        leaf={"shape": "oval"}),
        dict(height=28, girth=1.3, wide=0.27, bole=0.16, sag=0.5, clear=2.0, lift=0.05),
        dict(height=24, girth=1.1, wide=0.3, bole=0.12, sag=0.6, clear=1.2, lift=0.06, skew=0.15),
        # several stems from an old stool (it suckers and re-sprouts), in flower: a pale yellow haze
        dict(height=22, girth=0.9, wide=0.26, bole=0.1, trunks=3, fan=True, stems_spread=0.01, splay=0.15, leaf={"odd": [(0.1, (214, 210, 120), "sun")]}),
        dict(height=30, girth=1.3, wide=0.26, bole=0.18, count=0, twig=0.008, gnarl=0.16, clumps=20, crown={"clump": 0.09}))),
    # ash: a tall straight pale grey trunk and an open, airy, upswept crown of feathery leaves, the sky
    # showing through; late to leaf; ash dieback leaves dead twigs at the top
    "ash": ("eu_tree_broadleaf", "T", 4, each(leafy, dict(bark=ASH_BARK, leaves=ASH, outline="eu_fan", clumps=10, cover=2.2, up=0.35, dense=0.8, gnarl=0.2, wave=0.04, lean=0.04,
                                                          pipe=2.4, flare=0.3, wood_light=0.55, crown={"clump": 0.1, "shell": 0.85, "flat": 0.6, "from": 0.9, "points": 2000}, dead=0.12, twig=0.012,
                                                          leaf={"shape": "sa_feather"}),
        dict(height=28, girth=0.9, wide=0.26, bole=0.32),
        dict(height=24, girth=0.85, wide=0.3, bole=0.26, skew=0.2, tilt=0.03),
        # ash dieback: thin, with dead twigs at the top
        dict(height=22, girth=0.75, wide=0.26, bole=0.3, dead=0.6, cover=2.0),
        dict(height=26, girth=0.9, wide=0.28, bole=0.3, count=0, kill=2.6))),
    # sycamore: a broad, heavy, dense dome of big dark leaves on a stout trunk with flaking bark
    "sycamore": ("eu_tree_broadleaf", "W", 4, each(leafy, dict(bark=SYCAMORE_BARK, leaves=SYCAMORE, outline="round", clumps=14, cover=5.5, up=0.15, dense=1.8, gnarl=0.26, wave=0.05, lean=0.04,
                                                               pipe=2.5, flare=0.35, wood_light=0.45, crown={"clump": 0.14, "shell": 0.9, "flat": 0.55, "from": 0.9, "points": 2400}, dead=0.1,
                                                               leaf={"shape": "jp_hand"}),
        dict(height=26, girth=1.2, wide=0.44, bole=0.18, skew=0.1, sag=0.2, clear=2.5, lift=0.06),
        dict(height=30, girth=1.3, wide=0.36, bole=0.26),
        # a windswept upland sycamore by a farm, leaning, pushed into a one-sided crown
        dict(height=14, girth=0.8, wide=0.42, bole=0.18, tilt=0.1, skew=0.4, gnarl=0.32, clumps=12),
        dict(height=20, girth=0.8, wide=0.42, bole=0.18, leaves=[(84, 74, 20), (160, 146, 44), (216, 200, 98)], cover=5.0))),
    # field maple: a small, compact, bushy tree of the hedgerows and woodland edges, rounded but uneven,
    # butter-yellow in autumn
    "field_maple": ("eu_tree_broadleaf", "M", 4, each(leafy, dict(bark=FIELD_MAPLE_BARK, leaves=FIELD_MAPLE, outline="round", clumps=14, cover=5.0, up=0.15, dense=1.5, gnarl=0.32, wave=0.08, lean=0.08,
                                                                  pipe=2.5, flare=0.3, wood_light=0.5, crown={"clump": 0.12, "shell": 0.8, "flat": 0.6, "from": 0.85, "points": 2000}, dead=0.08,
                                                                  leaf={"shape": "jp_hand"}),
        dict(height=12, girth=0.5, wide=0.44, bole=0.16, skew=0.1),
        dict(height=10, girth=0.4, wide=0.46, bole=0.12, trunks=2, fan=True, stems_spread=0.02, splay=0.3),
        dict(height=13, girth=0.55, wide=0.4, bole=0.18, leaves=FIELD_MAPLE_AUTUMN),
        dict(height=8, girth=0.3, wide=0.5, bole=0.1, trunks=3, fan=True, stems_spread=0.03, splay=0.35, tilt=0.05))),
    # sweet chestnut: a massive trunk whose deep furrows twist round it, heavy limbs, a broad crown of long
    # glossy toothed leaves; cream catkin plumes in July
    "sweet_chestnut": ("eu_tree_broadleaf", "W", 4, each(leafy, dict(bark=CHESTNUT_BARK, leaves=CHESTNUT, outline="eu_broad", clumps=18, cover=5.5, up=0.12, dense=1.6, gnarl=0.3, wave=0.06, lean=0.05,
                                                                     pipe=2.3, flare=0.45, wood_light=0.5, crown={"clump": 0.11, "shell": 0.82, "flat": 0.6, "from": 0.85, "points": 2400}, dead=0.08,
                                                                     leaf={"shape": "lance"}, spiral=[0.45, 2.2]),
        dict(height=24, girth=2.2, wide=0.48, bole=0.18, skew=0.12),
        # in flower: the crown hazed with cream catkins
        dict(height=22, girth=1.8, wide=0.5, bole=0.16, leaf={"odd": [(0.16, (226, 216, 150), "sun")]}, skew=-0.15),
        # an ancient: a huge squat hollowing trunk with stag-headed dead limbs
        dict(height=16, girth=3.2, wide=0.62, bole=0.15, dead=0.4, gnarl=0.45, flare=1.0, clumps=12),
        dict(height=22, girth=1.6, wide=0.46, bole=0.2, count=0, twig=0.012, kill=2.6))),

    # ---- the north ----
    # silver birch: a slender white trunk with black diamonds and bars, black and fissured at the foot; a
    # light open crown whose twig tips weep in curtains; gold in autumn
    "silver_birch": ("eu_tree_broadleaf", "T", 5, each(leafy, dict(bark=SILVER_BIRCH_BARK, leaves=BIRCH, outline="na_egg", clumps=14, cover=3.0, up=0.3, dense=1.0, gnarl=0.14, wave=0.03, lean=0.03,
                                                                   flare=0.3, wood_light=0.6, crown={"clump": 0.08, "shell": 0.75}, dead=0.08,
                                                                   leaf={"shape": "oval", "habit": "hang", "droop": 0.01, "odd": [(0.02, YELLOW_LEAF, "any")]}),
        dict(height=20, girth=0.45, wide=0.17, bole=0.32, weep=[0.6, 0.14, 0.2]),
        dict(height=17, girth=0.4, wide=0.18, bole=0.3, weep=[0.6, 0.16, 0.2], tilt=0.05, skew=0.2),
        dict(height=22, girth=0.5, wide=0.16, bole=0.4, weep=[0.55, 0.14, 0.25], leaves=BIRCH_AUTUMN),
        # winter: the white trunk and the purple-brown haze of fine weeping twigs
        dict(height=19, girth=0.45, wide=0.18, bole=0.32, weep=[0.7, 0.18, 0.15], count=0),
        dict(height=9, girth=0.2, wide=0.2, bole=0.2, weep=[0.5, 0.14, 0.1], trunks=2, fan=True, stems_spread=0.01, splay=0.2, clumps=9))),
    # mountain birch (Betula pubescens subsp. czerepanovii and Iceland's birch): short, crooked, many-stemmed,
    # grey-white stems bent by snow, a small irregular crown; the Lapland treeline and the Iceland scrub
    "mountain_birch": ("eu_tree_broadleaf", "M", 5, each(leafy, dict(bark=DOWNY_BIRCH_BARK, leaves=MOUNTAIN_BIRCH, outline="round", clumps=10, cover=3.4, up=0.2, dense=1.1, gnarl=0.5, wave=0.14, lean=0.14,
                                                                     flare=0.4, twig=0.008, wood_light=0.6, crown={"clump": 0.11, "shell": 0.8, "flat": 0.7, "from": 0.8}, dead=0.15,
                                                                     leaf={"shape": "oval"}),
        # Lapland: several crooked stems from one foot, bowed out by the snow
        dict(height=6, girth=0.2, wide=0.4, bole=0.3, trunks=4, fan=True, stems_spread=0.03, splay=0.4),
        dict(height=5, girth=0.18, wide=0.42, bole=0.26, trunks=3, fan=True, stems_spread=0.02, splay=0.5, tilt=0.08, leaves=BIRCH_AUTUMN),
        # bare against the snow, dark crooked twigs
        dict(height=6.5, girth=0.22, wide=0.38, bole=0.3, trunks=3, fan=True, stems_spread=0.02, splay=0.35, count=0, kill=2.6),
        # Iceland: a low gnarled scrub birch, as wide as it is tall
        dict(height=3, girth=0.12, wide=0.6, bole=0.16, trunks=5, fan=True, stems_spread=0.06, splay=0.6, gnarl=0.6, flag=0.1),
        dict(height=2.2, girth=0.09, wide=0.7, bole=0.12, trunks=4, fan=True, stems_spread=0.08, splay=0.6, gnarl=0.6, leaves=BIRCH_AUTUMN))),
    # aspen: a tall slim pale grey-green trunk with dark diamond scars, a narrow, thin, rounded crown of
    # trembling round leaves; blazing gold and orange in autumn
    "aspen": ("eu_tree_broadleaf", "T", 4, each(leafy, dict(bark=ASPEN_BARK, leaves=ASPEN, outline="na_egg", clumps=12, cover=4.0, up=0.3, dense=1.1, gnarl=0.12, wave=0.02, lean=0.02,
                                                            flare=0.25, wood_light=0.6, crown={"clump": 0.08, "shell": 0.72}, dead=0.08,
                                                            leaf={"shape": "oval", "odd": [(0.02, YELLOW_LEAF, "any")]}),
        dict(height=20, girth=0.4, wide=0.13, bole=0.34, clumps=16),
        dict(height=17, girth=0.35, wide=0.15, bole=0.3, tilt=0.04, skew=0.25, clumps=14),
        dict(height=19, girth=0.4, wide=0.14, bole=0.34, leaves=ASPEN_AUTUMN, clumps=16),
        dict(height=12, girth=0.22, wide=0.16, bole=0.26, clumps=11, leaves=[(140, 60, 14), (214, 116, 34), (250, 180, 80)]))),
    # rowan: a small slender tree, smooth grey bark, a light open crown of feathery leaves, scarlet berry
    # bunches from August
    "rowan": ("eu_tree_broadleaf", "M", 4, each(leafy, dict(bark=ROWAN_BARK, leaves=ROWAN, outline="na_egg", clumps=10, cover=3.4, up=0.35, dense=1.1, gnarl=0.25, wave=0.06, lean=0.06,
                                                            flare=0.25, twig=0.006, wood_light=0.55, crown={"clump": 0.1, "shell": 0.8, "flat": 0.7, "from": 0.85}, dead=0.06,
                                                            leaf={"shape": "sa_feather"}),
        dict(height=9, girth=0.3, wide=0.3, bole=0.3, fruit=[60, 0.035, ROWAN_BERRIES, 12]),
        dict(height=7, girth=0.22, wide=0.34, bole=0.24, trunks=2, fan=True, stems_spread=0.01, splay=0.25, fruit=[40, 0.03, ROWAN_BERRIES, 12]),
        dict(height=8, girth=0.26, wide=0.32, bole=0.28, leaves=ROWAN_AUTUMN, fruit=[40, 0.035, ROWAN_BERRIES, 12]),
        dict(height=10, girth=0.32, wide=0.28, bole=0.32, tilt=0.05))),

    # ---- rivers and plains ----
    # hybrid black poplar: a huge broad tree, the grey trunk deeply furrowed, burred, the heavy limbs leaning
    # out and up in a wide, open, irregular crown
    "black_poplar": ("eu_tree_broadleaf", "W", 4, each(leafy, dict(bark=POPLAR_BARK, leaves=POPLAR, outline="eu_fan", clumps=16, cover=4.0, up=0.3, dense=1.3, gnarl=0.26, wave=0.06, lean=0.06,
                                                                   pipe=2.4, flare=0.4, wood_light=0.5, crown={"clump": 0.11, "shell": 0.82, "flat": 0.6, "from": 0.9, "points": 2400}, dead=0.1,
                                                                   leaf={"shape": "oval", "odd": [(0.02, YELLOW_LEAF, "any")]}),
        dict(height=34, girth=1.8, wide=0.4, bole=0.22, skew=0.15),
        dict(height=30, girth=1.6, wide=0.44, bole=0.2, tilt=0.05, skew=-0.2),
        dict(height=38, girth=1.9, wide=0.36, bole=0.3, count=0, twig=0.014, kill=2.6),
        dict(height=26, girth=1.3, wide=0.42, bole=0.18, leaves=[(100, 86, 20), (176, 160, 46), (230, 214, 104)]))),
    # Lombardy poplar: a narrow, dense column of upswept limbs hugging the trunk, unclipped: wild-grown ones
    # are ragged, a little bellied, with odd limbs standing out
    "lombardy_poplar": ("eu_tree_broadleaf", "T", 4, each(leafy, dict(bark=LOMBARDY_BARK, leaves=LOMBARDY, outline="eu_flame", clumps=18, cover=5.5, up=0.9, dense=1.6, gnarl=0.12, wave=0.02, lean=0.02,
                                                                      pipe=2.6, flare=0.4, wood_light=0.45, crown={"clump": 0.06, "shell": 0.75, "flat": 1.2, "from": 0.6, "points": 2400}, dead=0.06,
                                                                      step=0.012, leaf={"shape": "oval", "habit": "up"}),
        dict(height=26, girth=0.9, wide=0.075, bole=0.05),
        dict(height=22, girth=0.8, wide=0.09, bole=0.04, skew=0.25),
        dict(height=30, girth=1.0, wide=0.07, bole=0.06, leaves=[(100, 90, 20), (180, 168, 46), (236, 222, 104)]),
        dict(height=24, girth=0.85, wide=0.08, bole=0.05, count=0, twig=0.008))),
    # black alder: dark, rough bark; a narrow-domed or conical crown of dark green, by the water, often
    # several stems; dark cones and catkins in winter
    "black_alder": ("eu_tree_broadleaf", "T", 4, each(leafy, dict(bark=ALDER_BARK, leaves=ALDER, outline="eu_flame", clumps=12, cover=3.8, up=0.2, dense=1.5, gnarl=0.25, wave=0.05, lean=0.05,
                                                                  flare=0.4, wood_light=0.45, crown={"clump": 0.11, "shell": 0.92, "flat": 0.45, "from": 0.8}, dead=0.16,
                                                                  leaf={"shape": "oval"}),
        dict(height=20, girth=0.6, wide=0.2, bole=0.18),
        dict(height=16, girth=0.5, wide=0.22, bole=0.14, trunks=3, fan=True, stems_spread=0.01, splay=0.15, tilt=0.06),
        dict(height=22, girth=0.7, wide=0.18, bole=0.22, count=0, kill=2.4),
        dict(height=13, girth=0.4, wide=0.24, bole=0.12, trunks=2, fan=True, stems_spread=0.01, splay=0.2))),
    # robinia (false acacia): deep furrowed dark bark, crooked brittle limbs, an open, irregular, gappy crown
    # of light feathery leaves; hung with white flower clusters in May; brown pods in winter
    "robinia": ("eu_tree_broadleaf", "W", 4, each(leafy, dict(bark=ROBINIA_BARK, leaves=ROBINIA, outline="eu_fan", clumps=12, cover=3.0, up=0.25, dense=1.0, gnarl=0.4, wave=0.1, lean=0.08,
                                                              pipe=2.4, flare=0.3, twig=0.01, wood_light=0.55, crown={"clump": 0.12, "shell": 0.85, "flat": 0.6, "from": 0.85}, dead=0.15,
                                                              leaf={"shape": "sa_feather"}),
        dict(height=18, girth=0.7, wide=0.34, bole=0.3, skew=0.2),
        # in flower
        dict(height=16, girth=0.6, wide=0.36, bole=0.26, tilt=0.06, leaf={"odd": [(0.26, WHITE_FLOWER, "any")]}),
        dict(height=20, girth=0.8, wide=0.32, bole=0.34, count=0, kill=2.6),
        dict(height=12, girth=0.4, wide=0.38, bole=0.2, trunks=3, fan=True, stems_spread=0.02, splay=0.35))),
    # Russian olive: a small, leaning, often many-stemmed tree, its narrow leaves silver-grey
    "russian_olive": ("eu_tree_broadleaf", "M", 4, each(leafy, dict(bark=OLEASTER_BARK, leaves=OLEASTER, outline="round", clumps=12, cover=3.6, up=0.15, dense=1.2, gnarl=0.45, wave=0.12, lean=0.12,
                                                                    flare=0.35, twig=0.006, wood_light=0.55, crown={"clump": 0.12, "shell": 0.8, "flat": 0.6, "from": 0.8}, dead=0.12,
                                                                    leaf={"shape": "lance", "odd": [(0.05, (220, 214, 160), "any")]}),
        dict(height=7, girth=0.35, wide=0.46, bole=0.22, trunks=2, fan=True, stems_spread=0.02, splay=0.35, tilt=0.08),
        dict(height=6, girth=0.3, wide=0.5, bole=0.18, trunks=3, fan=True, stems_spread=0.03, splay=0.4),
        dict(height=9, girth=0.45, wide=0.42, bole=0.26, tilt=0.12, skew=0.2),
        dict(height=5, girth=0.22, wide=0.55, bole=0.15, trunks=4, fan=True, stems_spread=0.05, splay=0.5))),

    # ---- the orchard trees gone wild, and the cherry ----
    # an old meadow apple tree, never pruned: a short leaning trunk, a broad, low, tangled crown of crossing
    # limbs; white-pink blossom in May; apples in autumn
    "wild_apple": ("eu_tree_broadleaf", "W", 4, each(leafy, dict(bark=APPLE_BARK, leaves=APPLE, outline="eu_broad", clumps=14, cover=4.4, up=0.1, dense=1.4, gnarl=0.5, wave=0.12, lean=0.12,
                                                                 pipe=2.3, flare=0.4, twig=0.008, wood_light=0.5, crown={"clump": 0.13, "shell": 0.82, "flat": 0.55, "from": 0.8}, dead=0.12,
                                                                 leaf={"shape": "oval"}),
        dict(height=8, girth=0.5, wide=0.6, bole=0.2, tilt=0.06, sag=0.3, clear=1.2, lift=0.08, fruit=[180, 0.06, APPLES, 1]),
        # in blossom
        dict(height=9, girth=0.55, wide=0.56, bole=0.2, leaves=APPLE_BLOSSOM, leaf={"odd": [(0.25, (96, 136, 60), "any")]}, skew=0.15),
        dict(height=7, girth=0.6, wide=0.66, bole=0.16, trunks=2, fan=True, stems_spread=0.02, splay=0.35, sag=0.35, clear=1.0, lift=0.1, dead=0.2),
        dict(height=10, girth=0.6, wide=0.52, bole=0.22, fruit=[150, 0.06, [(140, 120, 20), (196, 176, 50), (236, 220, 110)], 1], skew=-0.15))),
    # almond: a small open tree with a dark trunk; in February-March, before its leaves, a cloud of
    # pale pink-white blossom
    "almond": ("eu_tree_broadleaf", "M", 4, each(leafy, dict(bark=ALMOND_BARK, leaves=ALMOND, outline="round", clumps=12, cover=3.2, up=0.25, dense=1.0, gnarl=0.4, wave=0.1, lean=0.08,
                                                             pipe=2.4, flare=0.3, twig=0.006, wood_light=0.55, crown={"clump": 0.12, "shell": 0.82, "flat": 0.6, "from": 0.8}, dead=0.1,
                                                             leaf={"shape": "lance"}),
        # in blossom, leafless
        dict(height=6, girth=0.3, wide=0.46, bole=0.2, leaves=ALMOND_BLOSSOM, cover=3.6, leaf={"shape": "oval"}),
        dict(height=7, girth=0.35, wide=0.44, bole=0.22, trunks=2, fan=True, stems_spread=0.01, splay=0.3),
        dict(height=5, girth=0.28, wide=0.5, bole=0.18, tilt=0.08, dead=0.25),
        dict(height=8, girth=0.4, wide=0.42, bole=0.24, leaves=[(110, 82, 30), (180, 146, 60), (226, 200, 120)], cover=2.6))),
    # wild cherry: a tall tree with shining red-brown banded bark, tiered limbs and a crown white with
    # blossom in April; red in autumn
    "wild_cherry": ("eu_tree_broadleaf", "T", 3, each(leafy, dict(bark=CHERRY_BARK, leaves=CHERRY, outline="na_egg", clumps=11, cover=3.4, up=0.45, dense=1.3, gnarl=0.22, wave=0.05, lean=0.04,
                                                                  pipe=2.5, flare=0.3, wood_light=0.5, crown={"clump": 0.13, "shell": 0.92, "flat": 0.5, "from": 0.8}, dead=0.14,
                                                                  leaf={"shape": "oval", "habit": "hang"}),
        dict(height=20, girth=0.7, wide=0.27, bole=0.26, leaves=CHERRY_BLOSSOM, leaf={"odd": [(0.15, (100, 140, 60), "any")]}),
        dict(height=22, girth=0.75, wide=0.26, bole=0.3, skew=-0.12),
        dict(height=18, girth=0.6, wide=0.28, bole=0.26, leaves=CHERRY_AUTUMN, skew=0.15))),

    # ---- the Mediterranean ----
    # holm oak: a dark, dense, dull evergreen crown on a short black trunk; in the woods a taller tree; in
    # the dehesa a broad rounded crown lifted to a browse line by the grazing (left to grow, never clipped)
    "holm_oak": ("eu_tree_broadleaf", "W", 5, each(leafy, dict(bark=HOLM_BARK, leaves=HOLM, outline="round", clumps=16, cover=6.0, up=0.05, dense=1.8, gnarl=0.35, wave=0.08, lean=0.08,
                                                               pipe=2.3, flare=0.35, wood_light=0.45, crown={"clump": 0.12, "shell": 0.82, "flat": 0.6, "from": 0.9, "points": 2400}, dead=0.08,
                                                               leaf={"shape": "oval", "odd": [(0.05, (130, 136, 110), "any")]}),
        dict(height=16, girth=1.0, wide=0.46, bole=0.2, skew=0.15, clumps=24, outline="eu_broad", crown={"clump": 0.09, "flat": 0.5}),
        dict(height=20, girth=1.1, wide=0.32, bole=0.28, trunks=2, fan=True, stems_spread=0.01, splay=0.2),
        # the dehesa holm oak: broad and rounded, the underside level where the stock reach
        dict(height=10, girth=0.9, wide=0.62, bole=0.22, clear=2.2, outline="eu_broad", clumps=18, skew=0.1),
        dict(height=9, girth=0.8, wide=0.66, bole=0.24, clear=2.0, outline="eu_broad", clumps=15, tilt=0.04, skew=-0.2),
        # a bushy one of the maquis, many stems
        dict(height=5, girth=0.25, wide=0.62, bole=0.03, trunks=5, fan=True, stems_spread=0.05, splay=0.5, clumps=18, outline="eu_broad", crown={"from": 0.3, "clump": 0.1, "flat": 0.5}, gnarl=0.45))),
    # carob: a short thick trunk under a broad, dense, glossy, the darkest green dome in the dry fields,
    # down nearly to the ground
    "carob": ("eu_tree_broadleaf", "W", 4, each(leafy, dict(bark=CAROB_BARK, leaves=CAROB, outline="round", clumps=16, cover=6.5, up=0.05, dense=1.9, gnarl=0.36, wave=0.08, lean=0.08,
                                                            pipe=2.3, flare=0.4, wood_light=0.45, crown={"clump": 0.13, "shell": 0.82, "flat": 0.6, "from": 0.85}, dead=0.06,
                                                            leaf={"shape": "oval"}),
        dict(height=9, girth=0.8, wide=0.62, bole=0.16, sag=0.4, clear=0.8, lift=0.08),
        dict(height=11, girth=0.9, wide=0.56, bole=0.2, trunks=2, fan=True, stems_spread=0.01, splay=0.3, skew=0.15),
        dict(height=7, girth=0.7, wide=0.68, bole=0.14, tilt=0.06, sag=0.45, clear=0.6, lift=0.1),
        dict(height=12, girth=1.0, wide=0.52, bole=0.22, fruit=[60, 0.06, [(50, 32, 20), (96, 64, 40), (140, 104, 70)], 1]))),
    # Spanish juniper: a dark blue-green conifer of the cold limestone uplands, conical when young, gnarled
    # and broad and lumpy when old, with fibrous grey-brown bark
    "spanish_juniper": ("eu_tree_broadleaf", "M", 4, each(leafy, dict(bark=THURIFERA_BARK, leaves=THURIFERA, outline="na_egg", clumps=16, cover=5.0, up=0.15, dense=1.7, gnarl=0.4, wave=0.08, lean=0.08,
                                                                      pipe=2.4, flare=0.4, twig=0.008, wood_light=0.5, crown={"clump": 0.1, "shell": 0.8, "flat": 0.7, "from": 0.8, "points": 2200}, dead=0.15,
                                                                      leaf={"shape": "needle", "habit": "any", "long": 0.12, "wide": 0.05, "spread": 0.02}),
        dict(height=8, girth=0.6, wide=0.3, bole=0.12, skew=0.15),
        # an old one: broad and gnarled, the trunk split
        dict(height=9, girth=0.9, wide=0.46, bole=0.18, trunks=2, fan=True, stems_spread=0.02, splay=0.3, outline="round", dead=0.3, gnarl=0.55),
        dict(height=6, girth=0.4, wide=0.28, bole=0.08, outline="na_spire"),
        dict(height=10, girth=0.8, wide=0.36, bole=0.2, tilt=0.05, outline="round", clumps=11, dead=0.25))),
    # Phoenician juniper: a dense, bushy, yellowish-green small tree of coast and cliff, twisted and
    # wind-shaped
    "phoenician_juniper": ("eu_tree_broadleaf", "M", 4, each(leafy, dict(bark=PHOENICEA_BARK, leaves=PHOENICEA, outline="round", clumps=12, cover=5.0, up=0.15, dense=1.6, gnarl=0.5, wave=0.12, lean=0.12,
                                                                         pipe=2.4, flare=0.4, twig=0.006, wood_light=0.5, crown={"clump": 0.11, "shell": 0.8, "flat": 0.7, "from": 0.7}, dead=0.2,
                                                                         leaf={"shape": "needle", "habit": "any", "long": 0.08, "wide": 0.035, "spread": 0.02}),
        dict(height=4, girth=0.3, wide=0.44, bole=0.1, trunks=2, fan=True, stems_spread=0.02, splay=0.4),
        dict(height=6, girth=0.4, wide=0.32, bole=0.14, outline="na_egg"),
        # on a sea cliff, flagged by the wind
        dict(height=2.5, girth=0.22, wide=0.6, bole=0.08, trunks=3, fan=True, stems_spread=0.04, splay=0.5, flag=0.2),
        dict(height=3, girth=0.2, wide=0.5, bole=0.06, trunks=4, fan=True, stems_spread=0.05, splay=0.5))),

    # ---- conifers ----
    # Norway spruce: a tall, dark, narrow spire to the ground, the branchlets hanging in curtains from
    # boughs that sweep down and then up at their tips; the boreal (Siberian) spruce even narrower
    "norway_spruce": ("conifer", "T", 4, _conifer(35, 0.8, SPRUCE_BARK, SPRUCE, bole=0.1, hold=0.78, flare=(0.3, 0.035), stubs=[12, 0.04, 1.0], dense=1.2, wave=0.006,
                                                  crown={"whorled": False, "profile": [(0.0, 1.0), (0.06, 1.0), (0.35, 0.64), (0.65, 0.36), (0.9, 0.12), (1.0, 0.02)], "wide": 0.21, "tier": 1.4, "per": 3.4, "ragged": 0.5, "gaps": 0.1,
                                                         "rise": (-38.0, 22.0, -12.0, 35.0), "bend": 1.6, "limb": 0.02, "leader": 0.8, "dead": 0.6, "closer": 0.55, "unruly": 7.0},
                                                  leaf={"inner": 0.1, "spread": 0.22, "sag": 0.2, "hang": 2.2, "habit": "hang", "fall": 0.9, "flat": 0.45, "cover": 0.95, "count": 60000, "under": 0.6},
                                                  each=[{"height": 35}, {"height": 29, "bole": 0.05, "crown": {"wide": 0.16}},
                                                        # the boreal (Siberian) spruce of the taiga: a very narrow spire, the boughs short and drooping
                                                        {"height": 24, "girth": 0.45, "bole": 0.1, "crown": {"wide": 0.075, "tier": 0.8, "rise": (-48.0, -5.0, -20.0, 20.0), "gaps": 0.14, "bend": 1.2}, "leaf": {"hang": 1.2}},
                                                        {"height": 15, "girth": 0.3, "bole": 0.02, "crown": {"wide": 0.18, "tier": 0.9}}])),
    # Scots pine: a tall bare trunk, grey-plated below and bright orange-red above, under a flat, irregular,
    # open crown of blue-green tufts; young, a bushy rounded cone
    "scots_pine": ("conifer", "T", 5, _conifer(24, 0.6, PINE_FOOT, SCOTS_PINE, bole=0.6, hold=0.78, taper=0.8, flare=(0.2, 0.03), stubs=[6, 0.2, 1.2],
                                               zones=[(0.35, 2.0, PINE_UPPER)], limb_colours=PINE_UPPER["colours"], lean=0.03, sweep=0.08, wave=0.03, kinks=0.04,
                                               crown={"whorled": False, "profile": [(0.0, 0.7), (0.35, 1.0), (0.8, 0.9), (1.0, 0.45)], "wide": 0.2, "tier": 0.6, "per": 3.2, "ragged": 0.5, "gaps": 0.1,
                                                      "rise": (-5.0, 25.0, 20.0, 40.0), "unruly": 14.0, "limb": 0.03, "bend": 1.5, "leader": 0.0},
                                               leaf={"inner": 0.3, "spread": 0.45, "sag": -0.2, "habit": "out", "size": 0.75, "flat": 0.6, "long": 0.36, "wide": 0.045, "cover": 2.6, "twigs": True, "count": 70000, "most": 80},
                                               each=[{"height": 25},
                                                     # an old Caledonian pine: a broad, flat, ragged crown of heavy limbs
                                                     {"height": 20, "girth": 0.8, "bole": 0.45, "crown": {"wide": 0.32, "profile": [(0.0, 0.8), (0.3, 1.0), (0.75, 0.95), (1.0, 0.5)], "per": 2.2, "rise": (-15.0, 15.0, 10.0, 30.0)}, "sweep": 0.14},
                                                     # the tall slim pine of the Scandinavian taiga
                                                     {"height": 28, "girth": 0.55, "bole": 0.68, "crown": {"wide": 0.14}},
                                                     # a young pine, bushy and branched to the ground
                                                     {"height": 7, "girth": 0.2, "bole": 0.12, "zones": [(0.4, 2.0, PINE_UPPER)], "crown": {"wide": 0.34, "profile": [(0.0, 0.8), (0.3, 1.0), (0.7, 0.8), (1.0, 0.35)], "tier": 0.55, "per": 3.0, "gaps": 0.08, "ragged": 0.65, "unruly": 18.0, "rise": (5.0, 35.0, 30.0, 55.0)}, "leaf": {"size": 0.5, "long": 0.24, "cover": 2.6}},
                                                     {"height": 16, "girth": 0.45, "bole": 0.5, "lean": 0.08, "sweep": 0.15}])),
    # silver fir: a tall straight pale grey trunk, level boughs of flat dark sprays; old, its top stops
    # growing and the crown flattens into a "stork's nest"
    "silver_fir": ("conifer", "T", 4, _conifer(40, 1.0, FIR_BARK, SILVER_FIR, bole=0.25, hold=0.8, flare=(0.3, 0.035), stubs=[8, 0.08, 1.5], dense=1.2,
                                               crown={"profile": [(0.0, 0.75), (0.15, 1.0), (0.6, 0.65), (0.9, 0.3), (1.0, 0.05)], "wide": 0.13, "tier": 1.0, "per": 4.0, "ragged": 0.35,
                                                      "rise": (-10.0, 0.0, 8.0, 18.0), "unruly": 8.0, "limb": 0.02, "leader": 0.6, "dead": 0.6},
                                               leaf={"inner": 0.15, "spread": 0.32, "sag": 0.05, "flat": 0.35, "habit": "along", "size": 0.55, "long": 0.36, "wide": 0.06, "cover": 1.7, "count": 60000},
                                               each=[{"height": 38},
                                                     {"height": 44, "girth": 1.3, "bole": 0.4, "crown": {"profile": [(0.0, 0.7), (0.2, 1.0), (0.75, 0.9), (0.92, 0.75), (1.0, 0.6)], "wide": 0.14, "ragged": 0.5, "gaps": 0.1, "leader": 0.0, "rise": (-10.0, 0.0, 12.0, 25.0)}},
                                                     {"height": 26, "girth": 0.6, "bole": 0.1, "crown": {"wide": 0.15}},
                                                     {"height": 45, "girth": 1.4, "bole": 0.45, "snap": 0.95, "crown": {"profile": [(0.0, 0.6), (0.25, 1.0), (0.6, 0.8), (0.85, 0.85), (1.0, 0.7)], "wide": 0.13, "ragged": 0.6, "gaps": 0.15, "leader": 0.0}}])),
    # European larch: an open, airy cone of soft light green, the boughs sweeping down and up, the
    # branchlets hanging; gold in autumn; bare and twiggy in winter
    "european_larch": ("conifer", "T", 4, _conifer(30, 0.7, LARCH_BARK, LARCH, bole=0.3, wave=0.01, flare=(0.25, 0.035), stubs=[10, 0.05, 0.9],
                                                   crown={"profile": [(0.0, 0.8), (0.2, 1.0), (1.0, 0.06)], "wide": 0.17, "tier": 1.1, "per": 3.4, "ragged": 0.55, "gaps": 0.15, "whorled": False,
                                                          "rise": (-20.0, 12.0, 5.0, 25.0), "unruly": 9.0, "limb": 0.016, "bend": 1.2, "leader": 0.7, "dead": 0.6},
                                                   leaf={"inner": 0.1, "spread": 0.42, "sag": 0.25, "hang": 0.9, "habit": "hang", "size": 0.22, "flat": 0.5, "long": 0.18, "wide": 0.028, "cover": 1.15, "twigs": True, "count": 50000, "contrast": 1.05},
                                                   each=[{"height": 30}, {"height": 22, "bole": 0.2, "lean": 0.03},
                                                         {"height": 32, "girth": 0.8, "bole": 0.36, "leaf": {"colours": LARCH_GOLD, "odd": [(0.06, (120, 140, 60), "any")]}},
                                                         # an old larch at the treeline: crooked, its top broken, ragged
                                                         {"height": 18, "girth": 0.9, "bole": 0.25, "lean": 0.04, "kinks": 0.08, "snap": 0.9, "crown": {"ragged": 0.7, "gaps": 0.25, "wide": 0.2}, "leaf": {"colours": LARCH_GOLD}}])),
    # arolla pine: dense, dark, columnar-ovoid, branched low; at the treeline short, gnarled and many-
    # topped, with a dead silver top and stubs
    "arolla_pine": ("conifer", "T", 4, _conifer(18, 0.7, AROLLA_BARK, AROLLA, bole=0.08, hold=0.8, taper=0.7, flare=(0.35, 0.05), stubs=[8, 0.05, 0.8], dense=1.5,
                                                crown={"whorled": False, "profile": [(0.0, 0.8), (0.2, 1.0), (0.7, 0.85), (0.92, 0.55), (1.0, 0.25)], "wide": 0.17, "tier": 0.5, "per": 4.0, "ragged": 0.45, "gaps": 0.08,
                                                       "rise": (-5.0, 30.0, 25.0, 55.0), "unruly": 14.0, "limb": 0.03, "bend": 1.0, "leader": 0.0},
                                                leaf={"inner": 0.3, "spread": 0.42, "sag": -0.2, "habit": "plume", "size": 0.4, "flat": 0.6, "long": 0.25, "wide": 0.04, "cover": 2.4, "twigs": True, "count": 56000},
                                                each=[{"height": 20},
                                                      {"height": 10, "girth": 0.8, "lean": 0.06, "kinks": 0.1, "live_top": 0.8, "zones": [(0.8, 2.0, con.SILVER_WOOD)], "stubs": [10, 0.5, 0.8, 0.98], "crown": {"wide": 0.26, "ragged": 0.6, "gaps": 0.18}},
                                                      {"height": 8, "girth": 0.7, "lean": 0.1, "kinks": 0.12, "snap": 0.85, "crown": {"wide": 0.3, "ragged": 0.6, "gaps": 0.2, "flag": (1.0, 0.6)}},
                                                      {"height": 14, "girth": 0.5, "bole": 0.05, "crown": {"wide": 0.18}}])),
    # maritime pine: tall and often curved, a long bare trunk of deeply fissured red-brown plated bark, a
    # high, open, irregular crown of long stiff needles in big tufts
    "maritime_pine": ("conifer", "T", 4, _conifer(25, 0.7, MARITIME_BARK, MARITIME, bole=0.6, hold=0.8, taper=0.75, flare=(0.25, 0.03), stubs=[6, 0.25, 1.2], lean=0.05, sweep=0.14, wave=0.025, kinks=0.05,
                                                  crown={"whorled": False, "profile": [(0.0, 0.45), (0.3, 0.9), (0.6, 1.0), (0.85, 0.85), (1.0, 0.4)], "wide": 0.27, "tier": 0.9, "per": 2.6, "ragged": 0.6, "gaps": 0.16,
                                                         "rise": (10.0, 35.0, 35.0, 60.0), "unruly": 14.0, "limb": 0.035, "bend": 1.8, "leader": 0.0},
                                                  leaf={"inner": 0.45, "spread": 0.34, "sag": -0.35, "habit": "out", "size": 1.0, "flat": 0.85, "long": 0.8, "wide": 0.055, "cover": 1.8, "twigs": True, "count": 52000, "most": 90,
                                                        "odd": [(0.03, (140, 96, 56), "any")]},
                                                  each=[{"height": 26}, {"height": 30, "girth": 0.8, "bole": 0.68, "sweep": 0.2, "crown": {"wide": 0.24}}, {"height": 22, "bole": 0.55, "lean": 0.09, "crown": {"wide": 0.3}},
                                                        {"height": 12, "girth": 0.32, "bole": 0.3, "crown": {"wide": 0.3, "profile": [(0.0, 0.8), (0.4, 1.0), (1.0, 0.45)]}}])),
    # stone pine: a broad flat umbrella of bright green on long forking limbs, high on a bare plated trunk
    "stone_pine": ("conifer", "W", 4, _conifer(15, 0.7, STONE_PINE_BARK, STONE_PINE, bole=0.68, hold=0.85, taper=0.7, flare=(0.25, 0.035), stubs=[4, 0.25, 1.0], lean=0.03, sweep=0.06, kinks=0.03,
                                               crown={"whorled": False, "profile": [(0.0, 0.9), (0.35, 1.0), (0.7, 0.85), (1.0, 0.45)], "wide": 0.6, "tier": 0.4, "per": 3.0, "ragged": 0.3, "gaps": 0.06,
                                                      "rise": (25.0, 20.0, 45.0, 10.0), "unruly": 8.0, "limb": 0.035, "bend": 0.8, "leader": 0.0},
                                               leaf={"inner": 0.5, "spread": 0.45, "sag": -0.1, "habit": "plume", "size": 0.7, "flat": 0.4, "long": 0.35, "wide": 0.045, "cover": 2.8, "twigs": True, "count": 60000},
                                               each=[{"height": 15}, {"height": 17, "bole": 0.72, "crown": {"wide": 0.64}}, {"height": 13, "bole": 0.64, "lean": 0.08, "crown": {"wide": 0.56}},
                                                     {"height": 9, "girth": 0.35, "bole": 0.4, "crown": {"wide": 0.42, "profile": [(0.0, 0.9), (0.4, 1.0), (1.0, 0.5)]}}])),
    # Italian cypress: a tall, dark, near-black flame; the wild-grown ones are ragged at the edges, with odd
    # limbs standing out, and some with open spreading limbs (the wild "horizontalis" form)
    "italian_cypress": ("conifer", "T", 4, _conifer(20, 0.5, CYPRESS_BARK, CYPRESS, bole=0.02, hold=0.8, taper=0.8, flare=(0.3, 0.04), dense=1.5,
                                                    crown={"whorled": False, "profile": [(0.0, 0.7), (0.1, 1.0), (0.5, 0.9), (0.8, 0.55), (1.0, 0.06)], "wide": 0.05, "tier": 0.3, "per": 4.0, "ragged": 0.35, "gaps": 0.03,
                                                           "rise": (55.0, 70.0, 70.0, 85.0), "unruly": 8.0, "limb": 0.02, "bend": 1.0, "leader": 0.4},
                                                    leaf={"inner": 0.1, "spread": 0.5, "sag": -0.2, "habit": "plume", "size": 0.35, "flat": 0.6, "long": 0.25, "wide": 0.05, "cover": 2.6, "twigs": False, "count": 60000, "contrast": 1.4},
                                                    each=[{"height": 20}, {"height": 24, "girth": 0.6, "crown": {"wide": 0.045, "ragged": 0.45}},
                                                          {"height": 16, "lean": 0.03, "crown": {"wide": 0.065, "ragged": 0.5, "gaps": 0.06}},
                                                          # the wild form: open, spreading limbs, a broad irregular cone
                                                          {"height": 18, "girth": 0.55, "bole": 0.08, "crown": {"wide": 0.2, "profile": [(0.0, 0.8), (0.2, 1.0), (0.7, 0.6), (1.0, 0.1)], "rise": (10.0, 30.0, 35.0, 60.0), "tier": 0.6, "ragged": 0.5, "gaps": 0.1}}])),
}
