"""The broadleaved trees and conifers of South America: the algarrobo, tamarugo and chañar of the dry west and
the Chaco, the quenua of the high Andes, the southern beeches, pehuén and alerce of Patagonia and the Valdivian
rain forest, the Paraná pine, the ombú of the pampas, the quebrachos and palo santo of the Chaco, the ipês and
the twisted trees of the cerrado, the umbuzeiro and thorn scrub of the Caatinga, the emergent giants of the
Amazon and Atlantic forest, the cecropia, the samán of the Llanos, ulmo and arrayán.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). Broadleaved kinds are made with na_broadleaf's leafy and each, so every picture of a
kind is a tree of its own (an age, a season or a look); the three conifers use na_conifers' conifer painter and
its tree() settings.

Two painters are this module's own:
  "sa_tree_broadleaf" grows a tree as na_broadleaf's and jp_broadleaf's do (wood.py's skeleton, limbs, bark and
  leaves, a fanned many-stemmed foot) and adds what these trees have that those do not: an ombú's swollen,
  lobed foot with its roots running over the ground ("caudex": [half its width at the ground, how high it
  swells, how many roots]); bark that hangs in shaggy papery layers, as a quenua's does ("peel": [colours,
  how thick it hangs]); a treeline krummholz pushed flat by the wind ("flag": how far its crown is shoved to
  leeward, as a share of its height); and flower pompoms (na_broadleaf's tufts).
  "sa_tree_cecropia" paints an embaúba: a thin pale ringed trunk, a candelabra of a few arms, each ending in a
  hand of huge peltate, deeply lobed leaves on long stalks, whose silver undersides show wherever a lobe turns
  from the eye, with a dead leaf or two hanging closed like a furled umbrella.

Sizes are real, in metres, from the reviewed research table (muse-bridge/reviewed/2026-12-08-south-america-
plants-side-on.csv, with its critic notes) where it gives them: tamarugo 8 m (to 15) by a 10 m crown;
algarrobo 8 m (to 14-15) by 10 m; chañar 5 m (to 8-10), bark peeling to green; quenua 4 m (to 15); lenga 20 m
(to 30); ñire 12 m (to 25: the brief's 3-12 m is used, as the small gnarled form is what lines the steppe edge);
pehuén 30 m (to 50); coihue 30 m (to 45); alerce 40 m (to 60); ombú 12-18 m with a 12-15 m crown and a foot up
to about 4 m across, never wider than the crown is tall; espinillo 5 m by 6 m; quebracho blanco 15 m;
quebracho colorado 15 m (to 24); palo santo 12 m; ipê amarelo 10 m (to 15); ipê roxo 15 m (to 25); pequi 8 m,
pau-terra 10 m (yellow flowers), barbatimão 4-5 m, chaparro 6 m; umbuzeiro 6 m by 10 m (its swelling is
underground, so the trunk is plain); jurema-preta 5 m (to 7); Brazil nut 40 m (to 55); cecropia 10 m (to 20);
jequitibá 35 m (to 60); samán 20 m by 35 m (to 30 m); ulmo 25 m (to 40); arrayán 10 m (to 20). Crown widths
not in the table, trunk girths, and the colours (the table's hex values were eyeballed by Muse; the critics
called them estimates) are my own judgement from what the trees look like in photographs."""
import numpy as np

import jp_broadleaf as jp
import na_broadleaf as na
import na_conifers as con
import wood
from na_broadleaf import each, leafy
from paint import Plant
from wood import SKY, SUN

# ---- crown outlines of this module's own (width at each height, 0 lowest leaves to 1 top) ----
# a flat-topped table: narrow where the limbs leave the trunk, widest just under a flat top
wood.CROWNS.setdefault("sa_table", lambda t: (0.22 + 0.78 * np.clip(np.clip(t, 0.0, 1.0) / 0.42, 0.0, 1.0) ** 0.8)
                       * np.sqrt(np.clip(1.0 - np.clip((t - 0.82) / 0.18, 0.0, 1.0) ** 3, 0.0, 1.0)))
# a wide low dome on a narrow foot: an emergent's crown spread on top of the canopy
wood.CROWNS.setdefault("sa_cap", lambda t: (0.25 + 0.75 * np.clip(np.clip(t, 0.0, 1.0) / 0.45, 0.0, 1.0) ** 0.8)
                       * np.sqrt(np.clip(1.0 - np.clip((t - 0.45) / 0.55, 0.0, 1.0) ** 2, 0.0, 1.0)))

# a leaf of tiny paired leaflets (the bipinnate leaves of algarrobo, tamarugo, espinillo, samán, jurema):
# from afar one painted "leaf" is a feathery spray with a ragged edge
wood._LEAF_SHAPES.setdefault("sa_feather", np.array([
    [0.0, 0.0], [0.1, 0.18], [0.16, 0.06], [0.26, 0.34], [0.33, 0.1], [0.44, 0.44], [0.51, 0.12], [0.62, 0.44],
    [0.69, 0.1], [0.8, 0.34], [0.86, 0.06], [0.95, 0.16], [1.0, 0.0],
    [0.95, -0.16], [0.86, -0.06], [0.8, -0.34], [0.69, -0.1], [0.62, -0.44], [0.51, -0.12], [0.44, -0.44],
    [0.33, -0.1], [0.26, -0.34], [0.16, -0.06], [0.1, -0.18]]))

# ---- bark: dark, middle, sunlit; marks are what it is like close up (see wood._bark_marks) ----
ALGARROBO_BARK = {"colours": [(48, 38, 30), (96, 78, 62), (146, 124, 100)], "marks": ("streak", [(30, 24, 20), (124, 104, 84), (64, 50, 40)], 1.6)}
ALGARROBO_NEGRO_BARK = {"colours": [(26, 21, 18), (60, 48, 38), (100, 86, 72)], "marks": ("streak", [(16, 13, 11), (84, 70, 58)], 1.6)}
TAMARUGO_BARK = {"colours": [(60, 50, 42), (112, 96, 80), (162, 146, 126)], "marks": ("streak", [(40, 32, 28), (142, 126, 108), (82, 70, 58)], 1.8)}
# chañar: tan-brown bark that peels in strips and flakes from a smooth green-grey trunk beneath
CHANAR_BARK = {"colours": [(70, 76, 52), (118, 124, 88), (170, 172, 130)], "marks": ("patch", [(150, 124, 88), (178, 150, 108), (126, 100, 70), (92, 110, 66), (166, 140, 100)], 1.1)}
# quenua: red-brown papery bark in many thin layers (the layers are drawn by the painter's "peel")
POLYLEPIS_BARK = {"colours": [(70, 30, 20), (138, 66, 42), (196, 112, 76)], "marks": ("fleck", [(96, 40, 26), (176, 100, 66)], 0.6)}
POLYLEPIS_PEEL = [(214, 140, 96), (176, 92, 58), (120, 52, 34), (232, 176, 132)]
# lenga and coihue: smooth grey bark, lichen-blotched; ñire darker and rougher
LENGA_BARK = {"colours": [(40, 38, 36), (80, 76, 72), (124, 120, 112)], "marks": ("fleck", [(30, 28, 26), (110, 116, 100), (96, 92, 86)], 0.7)}
NIRE_BARK = {"colours": [(56, 54, 50), (106, 102, 94), (154, 150, 140)], "marks": ("streak", [(38, 36, 34), (136, 136, 128), (120, 132, 112)], 1.3)}
COIHUE_BARK = {"colours": [(64, 54, 46), (122, 106, 90), (172, 156, 136)], "marks": ("streak", [(44, 36, 30), (150, 134, 116), (96, 84, 72)], 1.0)}
# ombú: soft pale grey-brown, smooth, lumpy
OMBU_BARK = {"colours": [(92, 84, 74), (156, 144, 128), (206, 196, 180)], "marks": ("fleck", [(120, 110, 98), (180, 170, 156)], 0.6)}
ESPINILLO_BARK = {"colours": [(40, 32, 26), (88, 72, 58), (136, 118, 98)], "marks": ("streak", [(26, 20, 16), (110, 94, 78)], 1.4)}
QUEBRACHO_COLORADO_BARK = {"colours": [(46, 30, 22), (100, 68, 48), (150, 112, 84)], "marks": ("streak", [(28, 18, 12), (126, 90, 64), (70, 46, 32)], 1.8)}
# quebracho blanco: pale ash-grey, thick and corky, deeply cracked
QUEBRACHO_BLANCO_BARK = {"colours": [(96, 88, 76), (166, 154, 136), (214, 204, 186)], "marks": ("streak", [(70, 62, 52), (190, 180, 162), (120, 110, 96)], 2.0)}
PALO_SANTO_BARK = {"colours": [(66, 72, 58), (122, 130, 108), (176, 182, 158)], "marks": ("fleck", [(100, 92, 72), (164, 152, 126)], 0.7)}
IPE_BARK = {"colours": [(40, 34, 28), (88, 76, 62), (136, 122, 102)], "marks": ("streak", [(26, 22, 18), (112, 100, 84)], 1.6)}
# the cerrado's fire-proof trees: thick grey corky bark in deep blocky ridges
CORK_BARK = {"colours": [(50, 44, 38), (106, 96, 84), (164, 152, 134)], "marks": ("fleck", [(24, 20, 18), (60, 52, 46), (150, 140, 124)], 9.0)}
BARBATIMAO_BARK = {"colours": [(54, 32, 24), (110, 72, 52), (158, 116, 90)], "marks": ("streak", [(34, 20, 14), (132, 96, 74)], 1.8)}
UMBU_BARK = {"colours": [(82, 76, 70), (148, 140, 128), (198, 190, 176)], "marks": ("fleck", [(110, 104, 96), (172, 166, 154)], 0.9)}
JUREMA_BARK = {"colours": [(36, 28, 24), (80, 64, 54), (124, 106, 92)], "marks": ("streak", [(22, 18, 14), (104, 88, 76)], 1.5)}
CATINGUEIRA_BARK = {"colours": [(74, 72, 66), (134, 130, 120), (184, 180, 168)], "marks": ("patch", [(160, 152, 136), (104, 100, 92), (176, 170, 156)], 0.6)}
BRAZIL_NUT_BARK = {"colours": [(56, 50, 44), (104, 96, 86), (150, 142, 128)], "marks": ("fleck", [(40, 34, 28), (146, 132, 114)], 1.2)}
JEQUITIBA_BARK = {"colours": [(78, 70, 62), (148, 138, 124), (198, 188, 172)], "marks": ("fleck", [(56, 50, 44), (172, 162, 148), (110, 102, 92)], 1.4)}
SAMAN_BARK = {"colours": [(48, 40, 32), (106, 90, 74), (156, 140, 120)], "marks": ("streak", [(30, 24, 20), (132, 116, 98)], 1.5)}
ULMO_BARK = {"colours": [(66, 56, 48), (124, 110, 96), (172, 160, 144)], "marks": ("fleck", [(96, 84, 74), (150, 140, 126)], 0.6)}
# arrayán: smooth cinnamon-orange, shedding in patches that leave cream and white
ARRAYAN_BARK = {"colours": [(120, 52, 22), (196, 108, 54), (238, 164, 100)], "marks": ("patch", [(222, 176, 120), (236, 206, 160), (214, 136, 80), (176, 90, 44)], 0.8)}
CECROPIA_TRUNK = [(118, 116, 106), (184, 182, 170), (226, 224, 212)]
# conifers (na_conifers bark: colours, then marks as (kind, colours, per square metre, long, wide)); on these
# giants every mark is short and soft, or a picture drawn big shows them as long hard stripes
ARAUCARIA_BARK = con.plated([(60, 46, 36), (116, 90, 70), (166, 140, 114)], [(132, 104, 82), (150, 124, 100), (104, 80, 62)], 1.0, deep=(36, 26, 20))
PARANA_BARK = con.plated([(58, 42, 32), (114, 86, 66), (164, 134, 108)], [(130, 100, 78), (146, 118, 94), (98, 74, 58)], 0.8, deep=(34, 24, 18))
ALERCE_BARK = con.bark([(78, 38, 24), (142, 78, 50), (192, 124, 88)],
                       ("line", [(52, 24, 16), (100, 52, 34)], 7.0, (0.25, 0.7), (0.02, 0.04)), ("line", [(176, 112, 80), (204, 150, 112)], 5.0, (0.2, 0.6), (0.02, 0.035)))

# alerce as the broadleaf painter draws it: red-brown fibrous bark, its marks short and soft
ALERCE_WOOD = {"colours": [(70, 34, 22), (136, 74, 48), (188, 122, 86)], "marks": ("fleck", [(48, 22, 14), (176, 112, 80), (110, 58, 38)], 1.6)}

# ---- leaves: dark, middle, sunlit ----
ALGARROBO = [(32, 48, 26), (90, 120, 66), (164, 186, 112)]
HUARANGO = [(30, 50, 26), (84, 118, 58), (156, 182, 100)]
TAMARUGO = [(48, 56, 38), (112, 126, 82), (182, 190, 140)]
CHANAR = [(44, 58, 34), (98, 120, 68), (170, 184, 120)]
POLYLEPIS = [(22, 34, 24), (66, 88, 62), (136, 152, 112)]
LENGA = [(16, 38, 18), (58, 100, 42), (134, 170, 84)]
LENGA_RED = [(80, 16, 12), (170, 44, 24), (226, 108, 50)]
LENGA_GOLD = [(110, 52, 14), (196, 110, 30), (244, 180, 70)]
NIRE = [(24, 46, 22), (78, 118, 54), (154, 184, 96)]
NIRE_AUTUMN = [(96, 30, 14), (186, 76, 30), (236, 148, 66)]
COIHUE = [(8, 24, 12), (30, 62, 30), (96, 130, 70)]
OMBU = [(14, 38, 16), (52, 96, 40), (132, 172, 82)]
ESPINILLO = [(34, 52, 28), (92, 124, 66), (166, 190, 112)]
QUEBRACHO_COLORADO = [(22, 36, 22), (72, 98, 62), (144, 164, 112)]
QUEBRACHO_BLANCO = [(28, 42, 26), (80, 102, 62), (156, 172, 114)]
PALO_SANTO = [(16, 40, 16), (60, 112, 44), (146, 190, 92)]
IPE_GREEN = [(18, 42, 18), (66, 110, 48), (146, 182, 90)]
IPE_YELLOW = [(150, 100, 0), (232, 186, 22), (255, 236, 96)]
IPE_PINK = [(104, 30, 74), (190, 82, 150), (240, 158, 206)]
CERRADO = [(34, 50, 24), (96, 120, 62), (172, 186, 112)]
PEQUI = [(22, 44, 20), (76, 110, 50), (154, 180, 96)]
UMBU = [(30, 50, 24), (92, 128, 64), (168, 192, 112)]
CAATINGA = [(36, 54, 28), (100, 132, 68), (174, 196, 118)]
BRAZIL_NUT = [(8, 26, 14), (38, 74, 36), (104, 140, 72)]
CECROPIA = [(32, 58, 30), (94, 134, 72), (170, 200, 130)]
CECROPIA_UNDER = [(126, 136, 126), (196, 204, 192), (236, 240, 230)]
JEQUITIBA = [(30, 50, 20), (88, 120, 50), (170, 190, 100)]
SAMAN = [(16, 42, 18), (60, 112, 46), (140, 186, 92)]
ULMO = [(8, 28, 14), (30, 70, 34), (104, 142, 76)]
ARRAYAN = [(10, 28, 16), (36, 70, 36), (106, 140, 76)]
# conifer foliage
ARAUCARIA = [(10, 28, 14), (34, 70, 36), (96, 132, 74)]
PARANA = [(8, 24, 14), (28, 62, 34), (90, 124, 72)]
ALERCE = [(12, 28, 20), (40, 72, 50), (108, 138, 96)]

DRY_LEAF = (150, 116, 70)
YELLOW_LEAF = (206, 186, 72)
PUFF_YELLOW = (250, 206, 40)
WHITE_FLOWER = (246, 244, 232)
CREAM_FLOWER = (232, 222, 176)
PINK_PUFF = (232, 110, 150)
GLOSS = (176, 200, 136)
SILVER_UNDER = (182, 190, 176)


# ---- the sa_tree_broadleaf painter ----

def tree(rng: np.random.Generator, spec: dict) -> Plant:
    """One tree: grown as na_broadleaf.tree grows one, with an ombú's foot, peeling layers, a wind-flagged
    crown or flower tufts if its settings name them."""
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
        nodes, parents = _weep(rng, nodes, parents, spec, height)
    radii, carried = wood._thickness(nodes, parents, spec, height)
    leaves = wood._leaves(rng, nodes, parents, radii, carried, spec, height)
    clear = spec.get("clear", 0.0)
    if clear > 0.0 and len(leaves["at"]):
        floor = clear * 0.75
        low = leaves["at"][:, 1] < floor
        leaves["at"][low, 1] = floor + np.abs(leaves["at"][low, 1] - floor) * 0.6
    shade = wood._Shade(leaves["at"], spec.get("dense", 1.0)) if len(leaves["at"]) else None
    lit = na._SideLit(shade, spec.get("wood_light", 0.3)) if shade is not None else None
    if spec.get("buttress"):  # na_broadleaf's plank buttresses
        na._buttresses(plant, rng, spec, radii[0])
    if "twigs" in spec["bark"]:
        na._paint_wood(plant, rng, nodes, parents, radii, spec, height, lit)
    else:
        wood._paint_wood(plant, rng, nodes, parents, radii, spec, height, lit, np.zeros(3))
    if spec.get("caudex"):
        _caudex(plant, rng, spec, radii[0])
    if spec.get("peel"):
        _peel(plant, rng, nodes, parents, radii, spec, height, lit)
    if spec.get("lianas"):  # na_broadleaf's woody climbers
        na._lianas(plant, rng, nodes, radii, spec, height)
    if len(leaves["at"]):
        wood._paint_leaves(plant, rng, leaves, spec, shade, np.zeros(3), height)
        if spec.get("tufts"):
            na._tufts(plant, rng, leaves["at"], spec, shade)
    return plant


def _weep(rng, nodes, parents, spec, height):
    """Weeping twigs ("weep": [share of the twig ends that weep, how far they hang as a share of the height,
    the lowest they may come as a share of the height]): from a twig's end a thin shoot runs on a little the
    way it was going and then falls, curving, until it hangs straight down, so leaves set on it hang in
    curtains, as a quebracho blanco's or a willow's do."""
    share, long, floor = spec["weep"]
    children = np.bincount(parents[parents >= 0], minlength=len(nodes))
    tips = np.flatnonzero((children == 0) & (parents >= 0) & (nodes[:, 1] > spec["bole"] * height * 0.9))
    step = height * spec.get("step", 0.014)
    new_nodes, new_parents = [nodes], [parents]
    count = len(nodes)
    for tip in tips:
        if rng.uniform() > share:
            continue
        way = nodes[tip] - nodes[parents[tip]]
        way /= max(np.linalg.norm(way), 1e-9)
        hang = long * height * rng.uniform(0.4, 1.2)
        low = max(floor * height * rng.uniform(0.8, 1.3), 0.3)
        at, before, run = nodes[tip].copy(), tip, 0.0
        chain = []
        while run < hang and at[1] > low:
            way = way * 0.6 + np.array([0.0, -1.0, 0.0]) * 0.4 + rng.normal(0.0, 0.04, 3)
            way /= np.linalg.norm(way)
            at = at + way * step
            chain.append(at.copy())
            new_parents.append(np.array([before]))
            before = count
            count += 1
            run += step
        if chain:
            new_nodes.append(np.array(chain))
    return np.concatenate(new_nodes), np.concatenate(new_parents)


def _shaded(colours, f):
    """A colour across a round thing at `f` (1 its sunny edge, -1 its far edge)."""
    tone = float(np.clip(0.5 + 0.62 * (f * 0.75 + np.sqrt(max(1.0 - f * f, 0.0)) * 0.66) - 0.3, 0.03, 1.0))
    return na._tone(colours, tone)


def _caudex(plant, rng, spec, foot_radius) -> None:
    """An ombú's foot: the trunk swells as it nears the ground into a great soft mass of lobes and folds,
    up to several metres across, and thick roots run out from it over the ground."""
    wide, high, roots = spec["caudex"]
    colours = spec["bark"]["colours"]
    ys = np.linspace(0.0, high, 18)
    phase = rng.uniform(0.0, 6.28, 4)
    swell = (1.0 - ys / high) ** 1.6

    def side(sign, k):
        lumps = 1.0 + 0.12 * np.sin(ys / high * 7.0 + phase[k]) + 0.07 * np.sin(ys / high * 15.0 + phase[k + 1])
        return sign * (foot_radius * 0.9 + (wide - foot_radius * 0.9) * swell * lumps * rng.uniform(0.85, 1.05))

    left, right = side(-1.0, 0), side(1.0, 2)
    ys = ys.copy()
    ys[0] = -0.04
    # the round of it in bands, sunlit to the left
    edges = np.linspace(1.0, -1.0, 12)
    for n in range(11):
        a, b = edges[n], edges[n + 1]
        xa = right + (left - right) * (a + 1.0) * 0.5
        xb = right + (left - right) * (b + 1.0) * 0.5
        plant.polygon(0.3, np.concatenate([np.stack([xa, ys], 1), np.stack([xb, ys], 1)[::-1]]), _shaded(colours, (a + b) * 0.5))
    # folds between the lobes: dark creases that open out toward the ground
    for k in range(int(rng.integers(4, 7))):
        f = rng.uniform(-0.8, 0.8)
        top = high * rng.uniform(0.55, 1.0)
        t = np.linspace(0.0, 1.0, 8)
        y = top * (1.0 - t)
        at = np.interp(y, ys, right + (left - right) * (f + 1.0) * 0.5)
        at = at + f * wide * 0.15 * t ** 2
        for n in range(7):
            plant.line(0.3 + 1e-3, [(at[n], y[n]), (at[n + 1], y[n + 1])], max(0.04, wide * 0.035) * (0.5 + t[n + 1]), na._tone(colours, 0.08))
            plant.line(0.3 + 2e-3, [(at[n] - wide * 0.03, y[n]), (at[n + 1] - wide * 0.03, y[n + 1])], max(0.03, wide * 0.02) * (0.5 + t[n + 1]), _shaded(colours, min(f + 0.5, 1.0)))
    # lumps standing out of it, lit from the upper left
    for k in range(int(rng.integers(5, 9))):
        y = high * rng.uniform(0.08, 0.6)
        half = (np.interp(y, ys, right) - np.interp(y, ys, left)) * 0.5
        centre = (np.interp(y, ys, right) + np.interp(y, ys, left)) * 0.5
        size = half * rng.uniform(0.22, 0.4)
        x = centre + rng.uniform(-1.0, 1.0) * (half - size)
        f = -(x - centre) / max(half, 1e-6)
        z = 0.31 + 1e-3 * k
        plant.disc(z, (x + size * 0.1, y - size * 0.12), size, _shaded(colours, f - 0.25), sides=12, squash=rng.uniform(1.2, 1.8), turn=np.pi / 2)
        plant.disc(z + 1e-4, (x - size * 0.05, y), size * 0.88, _shaded(colours, f + 0.1), sides=12, squash=rng.uniform(1.2, 1.8), turn=np.pi / 2)
    # the roots over the ground
    for k in range(roots):
        sign = -1.0 if k % 2 else 1.0
        reach = wide * rng.uniform(0.6, 1.6)
        start = sign * wide * rng.uniform(0.5, 0.9)
        t = np.linspace(0.0, 1.0, 10)
        x = start + sign * reach * t
        y = np.maximum(0.25 * high * (1.0 - t) ** 2 * rng.uniform(0.4, 1.0) + 0.04 * np.sin(t * rng.uniform(5, 9)), 0.0) - 0.02
        thick = wide * rng.uniform(0.12, 0.2) * (1.0 - 0.8 * t)
        z = 0.32 + rng.choice([-0.8, 0.02]) + 1e-3 * k
        for n in range(9):
            plant.line(z, [(x[n], y[n]), (x[n + 1], y[n + 1])], thick[n], na._tone(colours, 0.32))
            plant.line(z + 1e-4, [(x[n], y[n] + thick[n] * 0.22), (x[n + 1], y[n + 1] + thick[n + 1] * 0.22)], thick[n] * 0.45, na._tone(colours, 0.7))


def _peel(plant, rng, nodes, parents, radii, spec, height, lit) -> None:
    """Bark that comes away in thin papery layers, as a quenua's does: on the trunk and big limbs, ragged
    flakes curling off from above and hanging, each with its shadow under it, and those at a limb's edge
    standing out past it so the limb's outline is shaggy."""
    colours, thick = spec["peel"]
    light = 0.4 + 0.6 * (lit.light(nodes) if lit is not None else np.ones(len(nodes)))
    across_at = wood._across(nodes, parents, radii)
    least = spec["girth"] * 0.12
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
        down = -along if along[1] > 0 else along
        across = across_at[n]
        r = radii[n]
        for _ in range(rng.poisson(length * thick * (0.4 + r * 6.0))):
            off = rng.uniform(-1.05, 1.05)
            at = a + along * length * rng.uniform(0.0, 1.0) + across * r * off * (1.15 if abs(off) > 0.85 else 1.0)
            long = r * rng.uniform(0.5, 1.4)
            wide = r * rng.uniform(0.25, 0.55)
            curl = across * np.sign(off or 1.0) * long * rng.uniform(0.05, 0.35)
            if at[1] - long < 0.02:
                continue
            tone = light[n] * (1.0 + 0.25 * off)
            colour = np.array(colours[rng.integers(len(colours))], np.float64) * tone
            z = nodes[n, 2] + 4e-4
            flake = [at - across * wide * 0.5, at + across * wide * 0.5, at + down * long + curl + across * wide * 0.2, at + down * long * 1.08 + curl, at + down * long + curl - across * wide * 0.3]
            plant.polygon(z, [point + np.array([0.3, -0.5]) * wide * 0.35 for point in flake], np.array(colours[2], np.float64) * tone * 0.55)
            plant.polygon(z + 1e-5, flake, colour)
            plant.line(z + 2e-5, [at - across * wide * 0.45, at + across * wide * 0.45], wide * 0.25, colour * 1.2)


# ---- the sa_tree_cecropia painter ----

EYE = np.array([0.0, -0.22, 1.0]) / np.linalg.norm([0.0, -0.22, 1.0])  # a cecropia's hands are seen from a little below


def cecropia(rng: np.random.Generator, spec: dict) -> Plant:
    """An embaúba. height; girth; lean; arms [how many, the lowest and highest they leave the trunk, shares of
    the height]; hand, leaves to a hand; blade, a leaf's radius in metres; dead, dead leaves hanging closed."""
    spec = na._picture(spec)
    plant = Plant()
    height = spec["height"] * rng.uniform(0.95, 1.05)
    girth = spec["girth"]
    leaf = spec["blade"]
    top = height - leaf * 0.6
    t = np.linspace(0.0, 1.0, 30)
    lean = spec.get("lean", 0.0) + rng.normal(0.0, 0.02)
    x = lean * top * t + 0.012 * height * np.sin(t * rng.uniform(3.0, 6.0) + rng.uniform(0.0, 6.0)) * t
    trunk = np.stack([x, t * top], 1)
    trunk[0, 1] = -0.03
    half = girth * 0.5 * (1.0 - 0.6 * t) * (1.0 + 0.25 * np.exp(-t / 0.03))
    na._stem(plant, rng, trunk, half, CECROPIA_TRUNK, 0.0, spec.get("rings", 0.14))
    hands = [(trunk[-1], 0.0)]
    count, low, high = spec["arms"]
    flip = int(rng.integers(0, 2))
    for k in range(count):
        share = low + (high - low) * (k + rng.uniform(0.0, 1.0)) / max(count, 1)
        foot = np.array([np.interp(share, t, x), share * top])
        way = (-1.0 if (k + flip) % 2 else 1.0)   # the arms alternate side to side, so the candelabra stands balanced
        depth = rng.normal(0.0, 0.6)
        reach = height * rng.uniform(0.22, 0.34) * (1.25 - share)
        rise = (top - foot[1]) * rng.uniform(0.25, 0.6)
        s = np.linspace(0.0, 1.0, 12)
        # out at a low angle, then turning up like a candelabra's arm
        path = foot + np.stack([way * reach * (1.0 - (1.0 - s) ** 1.6), rise * s ** 1.25], 1)
        widths = np.interp(share, t, half) * 0.72 * (1.0 - 0.45 * s)
        na._stem(plant, rng, path, widths, CECROPIA_TRUNK, -0.02 + 0.03 * np.sign(depth), spec.get("rings", 0.14) * 0.8, stands=False)
        hands.append((path[-1], depth * leaf))
        if rng.uniform() < 0.5 and share < 0.85:  # a side arm off the arm
            at = path[6]
            sub = at + np.stack([way * reach * 0.4 * s, rise * 0.45 * s ** 1.4], 1)
            na._stem(plant, rng, sub, widths[6] * 0.7 * (1.0 - 0.4 * s), CECROPIA_TRUNK, -0.025, 0.0, stands=False)
            hands.append((sub[-1], depth * leaf - 0.5))
    for at, z in hands:
        _hand(plant, rng, np.array([at[0], at[1], z]), spec)
    for _ in range(spec.get("dead", 0)):
        at, z = hands[rng.integers(len(hands))]
        _dead_leaf(plant, rng, np.array([at[0], at[1], z]), leaf)
    return plant


def _hand(plant, rng, tip, spec) -> None:
    """A twig's end with its leaves: each on a long stalk, held out level or drooping, the newest upright."""
    size = spec["blade"]
    count = spec.get("hand", 7)
    start = rng.uniform(0.0, 6.28)
    plant.line(tip[2] + 0.5, [tip[:2], tip[:2] + np.array([0.0, size * 0.35])], size * 0.06, (190, 150, 140))  # the pink-white stipule at the bud
    for k in range(count):
        around = start + k * 2.399963
        age = (k + rng.uniform(0.0, 1.0)) / count
        out = np.array([np.cos(around), 0.0, np.sin(around)])
        stalk = size * rng.uniform(1.0, 1.6) * (0.5 + age)
        drop = np.array([0.0, (0.5 - age * 1.1) * stalk, 0.0])
        centre = tip + out * stalk * (0.4 + 0.6 * age) + drop
        tilt = rng.normal(0.0, 0.25, 3) + out * (0.6 * age + 0.2) * rng.uniform(0.4, 1.3)
        normal = np.array([0.0, 1.0, 0.0]) + tilt
        if age < 0.2:  # a young leaf still half folded, held up
            normal = out * 1.2 + np.array([0.0, 0.4, 0.0])
        normal /= np.linalg.norm(normal)
        bend = np.array([tip[0], tip[1]]), np.array([(tip[0] + centre[0]) * 0.5, max(tip[1], centre[1]) + stalk * 0.08]), centre[:2]
        z = tip[2] + centre[2] * 0.3 + 1e-3 * k
        plant.line(z - 1e-4, list(bend), size * 0.04, (126, 116, 86))
        _peltate(plant, rng, centre, normal, size * rng.uniform(0.8, 1.1) * (0.6 + 0.4 * min(age * 2.0, 1.0)), z, spec.get("droop", 0.45))


def _peltate(plant, rng, centre, normal, radius, z, droop) -> None:
    """A round leaf cut deep into finger lobes, its stalk at the middle. Each lobe sags toward its tip; it shows
    its green top where it faces the eye and its silver underside where it turns away."""
    lobes = int(rng.integers(8, 11))
    u = np.cross(normal, [0.0, 0.0, 1.0])
    if np.linalg.norm(u) < 1e-3:
        u = np.array([1.0, 0.0, 0.0])
    u /= np.linalg.norm(u)
    v = np.cross(normal, u)
    start = rng.uniform(0.0, 6.28)
    web = []
    pieces = []
    for k in range(lobes):
        a = start + 2.0 * np.pi * (k + rng.uniform(-0.15, 0.15)) / lobes
        out = np.cos(a) * u + np.sin(a) * v
        side = np.cross(normal, out)
        long = radius * rng.uniform(0.8, 1.05)
        sag = droop * rng.uniform(0.6, 1.3)
        s = np.array([0.0, 0.3, 0.55, 0.8, 1.0]) * long
        width = np.array([0.0, 0.11, 0.15, 0.1, 0.0]) * long * 1.6
        centre_line = centre + out * s[:, None] - normal * (sag * s ** 2 / long)[:, None]
        face = normal + out * 2.0 * sag * 0.7
        face /= np.linalg.norm(face)
        top_seen = face @ EYE >= 0.0
        sun = float(face @ SUN) if top_seen else float(-face @ SUN)
        colours = CECROPIA if top_seen else CECROPIA_UNDER
        lit = np.clip(0.45 + 0.45 * sun + rng.normal(0.0, 0.06), 0.05, 1.0) * (1.0 if top_seen else 0.8)
        outline = np.concatenate([centre_line + side * width[:, None], (centre_line - side * width[:, None])[::-1]])
        depth = float(np.mean(outline[:, 2]))
        pieces.append((depth, outline[:, :2], na._tone(colours, lit)))
        web.append(centre + out * long * 0.32 - normal * (sag * 0.1 * long))
    face_web = normal if normal @ EYE >= 0.0 else -normal
    web_colour = na._tone(CECROPIA if normal @ EYE >= 0.0 else CECROPIA_UNDER, np.clip(0.45 + 0.45 * float(face_web @ SUN), 0.05, 1.0))
    plant.polygon(z, np.array(web)[:, :2], web_colour)
    for n, (depth, points, colour) in enumerate(sorted(pieces, key=lambda piece: piece[0])):
        plant.polygon(z + 1e-5 * (n + 1), points, colour)
        tip = points[2]
        plant.line(z + 1e-5 * (n + 1) + 5e-6, [points[0] * 0.5 + points[-1] * 0.5, tip], radius * 0.012, colour * 1.15)


def _dead_leaf(plant, rng, tip, size) -> None:
    """A dead leaf hanging straight down from its stalk, its lobes folded together like a furled umbrella."""
    long = size * rng.uniform(1.0, 1.4)
    foot = tip[:2] + np.array([rng.normal(0.0, size * 0.5), -size * rng.uniform(0.2, 0.6)])
    plant.line(tip[2] - 0.1, [tip[:2], foot], size * 0.035, (120, 96, 66))
    tone = np.array(rng.choice([(150, 112, 70), (124, 92, 62), (176, 150, 112)]), np.float64)
    for k in range(6):
        sway = rng.normal(0.0, 0.12)
        end = foot + np.array([np.sin(sway) * long + (k - 2.5) * size * 0.08, -np.cos(sway) * long])
        plant.polygon(tip[2] - 0.1 + 1e-4 * k, [foot, foot + (end - foot) * 0.5 + np.array([(k - 2.5) * size * 0.06 - size * 0.06, 0.0]), end, foot + (end - foot) * 0.5 + np.array([(k - 2.5) * size * 0.06 + size * 0.06, 0.0])],
                      tone * rng.uniform(0.7, 1.1) * (1.1 if k < 3 else 0.85))


# ---- the sa_tree_whorled painter ----

def whorled(rng: np.random.Generator, spec: dict) -> Plant:
    """An araucaria: one straight stem bare far up, and whorls of long branches round it near the top.
    height; girth; bole, the share of the height bare of live branches; bark, colours dark, middle, sunlit;
    crown: profile [(share up the crown, branch length as a share of the longest)], wide (the longest as a
    share of the height), tier (metres between whorls), per (branches to a whorl), rise (the branch's angle in
    degrees [low in the crown at the stem, at its tip, high in the crown at the stem, at its tip]), bend;
    rope: [half the width of the clothed branch, the share of it next the stem that is bare]; twigs: [side
    branchlets to a metre, their length, metres]; tuft: [radius, flatness] of a tuft of upturned foliage at each
    branch end (Paraná pine) instead of foliage all along it; leaves: colours; stubs: dead stubs on the stem."""
    spec = na._picture(spec)
    plant = Plant()
    height = spec["height"] * rng.uniform(0.96, 1.04)
    t = np.linspace(0.0, 1.0, 40) * spec.get("top", 1.0)   # "top": the stem stops this share of the way up, hidden in the crown
    lean = spec.get("lean", 0.0) + rng.normal(0.0, 0.01)
    x = lean * height * t + spec.get("wave", 0.006) * height * np.sin(t * rng.uniform(3.0, 7.0) + rng.uniform(0.0, 6.0)) * t
    stem = np.stack([x, t * height], 1)
    stem[0, 1] = -0.03
    half = spec["girth"] * 0.5 * (1.0 - 0.75 * t ** 1.2) * (1.0 + spec.get("flare", 0.3) * np.exp(-t / 0.03))
    na._stem(plant, rng, stem, half, spec["bark"], 0.0, 0.0)
    _soft_marks(plant, rng, stem, half, spec["bark"], spec.get("plates", 1.0))
    crown = spec["crown"]
    base = spec["bole"] * height
    profile = np.array(crown["profile"])
    rise = crown["rise"]
    rope, inner = spec["rope"]
    strokes = []   # (start xyz, end xy offset, width, colour index 0 leaf)
    limbs = []
    y = base
    turn = rng.uniform(0.0, 6.28)
    while y < height * 0.985:
        c = (y - base) / max(height - base, 1e-6)
        length_share = float(np.interp(c, profile[:, 0], profile[:, 1]))
        count = int(crown["per"])
        turn += rng.uniform(0.4, 0.9)
        for k in range(count):
            if rng.uniform() < crown.get("gaps", 0.0) * (1.0 - c):
                continue
            facing = turn + 2.0 * np.pi * (k + rng.uniform(-0.15, 0.15)) / count
            way = np.array([np.cos(facing), 0.0, np.sin(facing)])
            side = np.array([-np.sin(facing), 0.0, np.cos(facing)])
            length = crown["wide"] * height * length_share * rng.uniform(0.85, 1.1)
            if length < 0.3:
                continue
            start = rise[0] + (rise[2] - rise[0]) * c + rng.normal(0.0, 4.0)
            tip = rise[1] + (rise[3] - rise[1]) * c + rng.normal(0.0, 6.0)
            plate = crown.get("plate")  # the branch ends all reach near one level: a flat-topped candelabra
            if plate:
                _, unit = con._curve(1.0, start, tip, crown.get("bend", 1.6), pieces=14)
                length = min(length * 1.6, max(plate * height * rng.uniform(0.95, 1.02) - y, 0.0) / max(unit[-1], 0.2))
                if length < 0.3:
                    continue
            out, up = con._curve(length, start, tip, crown.get("bend", 1.6), pieces=14)
            foot = np.array([np.interp(y, stem[:, 1], stem[:, 0]), y, 0.0])
            points = foot + way * out[:, None] + np.array([0.0, 1.0, 0.0]) * up[:, None]
            limbs.append((points, rope * 0.45 + length * 0.006, way, side))
            s = np.linspace(0.0, 1.0, len(points))
            clothed = s >= inner
            if spec.get("tuft"):
                size, flat = spec["tuft"]
                size *= 0.6 + 0.4 * length_share
                end = points[-1]
                n = int(260 * size)
                at = end + rng.normal(0.0, 1.0, (n, 3)) * np.array([size, size * flat, size]) * 0.55 + np.array([0.0, size * flat * 0.3, 0.0])
                spread = (at[:, 0] - end[0]) / max(size, 1e-6)
                angle = np.pi / 2 - 0.7 * np.clip(spread, -1.5, 1.5) + rng.normal(0.0, 0.3, n)  # fanned up and out, a shallow bowl
                long = rope * rng.uniform(1.4, 2.6, n)
                for m in range(n):
                    strokes.append((at[m], np.array([np.cos(angle[m]), np.sin(angle[m])]) * long[m]))
                for m in range(int(len(points) * 0.35), len(points) - 1):  # a little foliage on the branch next to its tuft
                    p = points[m]
                    for _ in range(4):
                        a = rng.normal(np.pi / 2, 0.8)
                        strokes.append((p + rng.normal(0.0, rope * 0.4, 3), np.array([np.cos(a), np.sin(a)]) * rope * rng.uniform(1.2, 2.2)))
                continue
            _rope(strokes, rng, points[clothed], rope)
            twigs = spec.get("twigs")
            if twigs:
                along = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(points[clothed], axis=0), axis=1))])
                total = along[-1]
                for _ in range(rng.poisson(twigs[0] * total)):
                    d = rng.uniform(0.05, 0.85) * total
                    p = np.array([np.interp(d, along, points[clothed][:, i]) for i in range(3)])
                    sideways = side * rng.choice([-1.0, 1.0])
                    long = twigs[1] * rng.uniform(0.5, 1.0) * (1.0 - d / total * 0.5)
                    sub_out, sub_up = con._curve(long, rng.uniform(-30.0, -5.0), rng.uniform(10.0, 50.0), 1.5, pieces=6)
                    heading = sideways * 0.85 + way * 0.5
                    heading /= np.linalg.norm(heading)
                    sub = p + heading * sub_out[:, None] + np.array([0.0, 1.0, 0.0]) * sub_up[:, None]
                    _rope(strokes, rng, sub, rope * 0.7)
        y += crown["tier"] * rng.uniform(0.8, 1.2) * (1.0 - crown.get("closer", 0.3) * c)
    if not strokes:
        return plant
    at = np.array([p for p, _ in strokes])
    run = np.array([r for _, r in strokes])
    shade = wood._Shade(at, spec.get("dense", 1.2))
    lit = shade.light(at) * (0.45 + 0.55 * shade.facing(at))
    lit = np.clip(lit / max(np.percentile(lit, 96), 1e-6) + rng.normal(0.0, 0.07, len(at)), 0.0, 1.0)
    colours = con._ramp(spec["leaves"], lit)
    back = np.clip((shade.centre[2] - at[:, 2]) / shade.half[2], 0.0, 1.0)[:, None] * 0.22
    colours = colours * (1.0 - back) + SKY * 0.55 * back
    bark = spec.get("limb_colours", spec["bark"])
    for points, thick, way, side in limbs:  # the limbs, where they show between their foliage
        light = 0.4 + 0.6 * shade.light(points)
        for n in range(len(points) - 1):
            w = thick * (1.0 - 0.6 * n / len(points))
            plant.line(points[n + 1, 2] - 0.02, [points[n, :2], points[n + 1, :2]], w, na._tone(bark, 0.3) * light[n])
            plant.line(points[n + 1, 2] - 0.019, [points[n, :2] + np.array([-0.15, 0.2]) * w, points[n + 1, :2] + np.array([-0.15, 0.2]) * w], w * 0.45, na._tone(bark, 0.75) * light[n])
    width = spec.get("needle", rope * 0.5)
    order = at[:, 2] + rng.normal(0.0, 0.01, len(at))
    for n in range(len(at)):
        plant.line(order[n], [at[n, :2], at[n, :2] + run[n]], width * rng.uniform(0.7, 1.2), colours[n])
    for count, low, long in [spec["stubs"]] if spec.get("stubs") else []:
        for _ in range(count):
            y = rng.uniform(low, spec["bole"]) * height
            sign = rng.choice([-1.0, 1.0])
            foot = np.array([np.interp(y, stem[:, 1], stem[:, 0]) + sign * np.interp(y, stem[:, 1], half) * 0.8, y])
            reach = long * rng.uniform(0.3, 1.0)
            plant.line(rng.choice([-0.2, 0.2]), [foot, foot + np.array([sign * reach, -reach * rng.uniform(0.1, 0.5)])], max(0.04, reach * 0.06), (120, 112, 100))
    return plant


def _rope(strokes, rng, points, radius) -> None:
    """Foliage all round a branch, as a pehuén's stiff overlapping scale leaves clothe it: short strokes
    standing out from it on every side and forward along it, so the branch is a thick green rope."""
    for n in range(len(points) - 1):
        a, b = points[n], points[n + 1]
        d = b - a
        length = np.linalg.norm(d)
        if length < 1e-6:
            continue
        d /= length
        for _ in range(max(2, int(length / radius * 3.0))):
            p = a + d * length * rng.uniform(0.0, 1.0)
            perp = rng.normal(0.0, 1.0, 3)
            perp -= d * (perp @ d)
            perp /= max(np.linalg.norm(perp), 1e-6)
            start = p + perp * radius * 0.25
            end = perp * radius * 0.9 + d * radius * 0.9
            strokes.append((start, end[:2]))


def _soft_marks(plant, rng, stem, half, colours, share) -> None:
    """Bark seen on a giant: short, soft, low-contrast plates and cracks (long hard lines would show as stripes
    when the picture is drawn big)."""
    dark, mid, _ = (np.array(c, np.float64) for c in colours)
    lengths = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(stem, axis=0), axis=1))])
    for _ in range(int(lengths[-1] * 30 * share)):
        s = rng.uniform(0.0, lengths[-1])
        y = np.interp(s, lengths, stem[:, 1])
        x = np.interp(s, lengths, stem[:, 0])
        r = np.interp(s, lengths, half)
        off = rng.uniform(-0.85, 0.85)
        size = min(r * rng.uniform(0.15, 0.35), 0.18)
        if y - size < 0.0:
            continue
        tone = (dark * 0.5 + mid * 0.5) * (1.0 + 0.3 * -off) * rng.uniform(0.85, 1.05)
        plant.disc(0.001, (x + off * r, y), size, tone, sides=6, squash=rng.uniform(1.2, 2.0), turn=np.pi / 2 + rng.normal(0.0, 0.2))


PAINTERS = {
    "sa_tree_broadleaf": {"grow": tree, "sway": 0.012, "lies": False},
    "sa_tree_cecropia": {"grow": cecropia, "sway": 0.02, "lies": False},
    "sa_tree_whorled": {"grow": whorled, "sway": 0.008, "lies": False},
}


def _plain(**settings) -> dict:
    return settings


# common settings of the feathery-leaved legumes (algarrobo, tamarugo, espinillo, samán, jurema): small leaves
# drawn as feathery sprays, open crowns the sky shows through, crooked limbs
FEATHER = {"shape": "sa_feather", "habit": "any", "long": 0.2, "wide": 0.07, "spread": 0.02, "odd": None}

KINDS = {
    # ---- the dry west, the Monte and the Chaco ----
    # Neltuma/Prosopis: algarrobo blanco and negro of the Chaco and Monte, P. chilensis in Chile, the huarango of
    # coastal Peru: a short crooked trunk, often forked low, under a wide flat-topped crown of feathery leaves
    "algarrobo": ("sa_tree_broadleaf", "W", 4, each(leafy, dict(bark=ALGARROBO_BARK, leaves=ALGARROBO, outline="sa_table", clumps=20, cover=3.2, up=0.15, dense=1.0, gnarl=0.3, wave=0.1, lean=0.12,
                                                               flare=0.3, pipe=2.4, twig=0.006, wood_light=0.5, crown={"clump": 0.12, "shell": 0.8, "from": 1.0, "flat": 0.45}, dead=0.15,
                                                               leaf=dict(FEATHER, odd=[(0.02, YELLOW_LEAF, "any")])),
        dict(height=8, girth=0.6, wide=0.72, bole=0.46, trunks=2, fan=True, stems_spread=0.03, splay=0.45),
        dict(height=10, girth=0.8, wide=0.66, bole=0.48, bark=ALGARROBO_NEGRO_BARK, tilt=0.06, skew=0.15),
        # the huarango of the Peruvian coast: lower, wider and more sprawling, limbs near the sand
        dict(height=6, girth=0.7, wide=0.85, bole=0.22, trunks=3, fan=True, stems_spread=0.05, splay=0.5, leaves=HUARANGO, sag=0.4, clear=0.8, lift=0.12, outline="na_spread"),
        dict(height=12, girth=1.0, wide=0.62, bole=0.5, bark=ALGARROBO_NEGRO_BARK, skew=-0.15, leaf={"odd": [(0.25, (226, 204, 90), "sun")]}))),
    # tamarugo: Pampa del Tamarugal only; a short gnarled trunk under a flat, spreading grey-green crown
    "tamarugo": ("sa_tree_broadleaf", "W", 3, each(leafy, dict(bark=TAMARUGO_BARK, leaves=TAMARUGO, outline="sa_table", clumps=22, cover=3.8, up=0.05, dense=1.1, gnarl=0.34, wave=0.12, lean=0.1,
                                                              flare=0.4, pipe=2.6, twig=0.006, wood_light=0.5, crown={"clump": 0.12, "shell": 0.85, "flat": 0.4}, dead=0.12,
                                                              leaf=dict(FEATHER, long=0.16, wide=0.06, habit="hang", droop=0.01)),
        dict(height=8, girth=0.8, wide=0.75, bole=0.42, sag=0.45, clear=2.0, lift=0.1),
        dict(height=11, girth=1.1, wide=0.68, bole=0.45, trunks=2, fan=True, stems_spread=0.03, splay=0.4, skew=0.12, sag=0.3, clear=2.6, lift=0.1),
        dict(height=14, girth=1.3, wide=0.62, bole=0.46, tilt=-0.06, sag=0.35, clear=3.0, lift=0.1))),
    # chañar: a small crooked tree, often in thickets from root suckers; bark peeling tan to green; loose crown
    "chanar": ("sa_tree_broadleaf", "M", 4, each(leafy, dict(bark=CHANAR_BARK, leaves=CHANAR, outline="round", clumps=12, cover=3.0, up=0.25, dense=0.9, gnarl=0.32, wave=0.12, lean=0.14,
                                                            flare=0.2, twig=0.004, wood_light=0.6, crown={"clump": 0.11, "shell": 0.8, "from": 0.9}, dead=0.25,
                                                            leaf={"long": 0.09, "wide": 0.05, "spread": 0.02}),
        dict(height=5, girth=0.28, wide=0.4, bole=0.4, tilt=0.08),
        dict(height=7, girth=0.36, wide=0.36, bole=0.42, trunks=2, fan=True, stems_spread=0.02, splay=0.2),
        # in flower (late winter, before the leaves fill): sprinkled yellow
        dict(height=4, girth=0.2, wide=0.45, bole=0.36, trunks=3, fan=True, stems_spread=0.06, splay=0.3, cover=1.8, leaf={"odd": [(0.45, PUFF_YELLOW, "any")]}),
        dict(height=8, girth=0.42, wide=0.32, bole=0.48, skew=0.2, tilt=-0.06))),
    # ---- the high Andes ----
    # quenua (Polylepis): twisted, wind-bent, often several-stemmed; red-brown bark in shaggy papery layers;
    # small dark leaves in tufts at the ends of the twigs, so the crown is clumpy with bare wood between
    "polylepis": ("sa_tree_broadleaf", "M", 5, each(leafy, dict(bark=POLYLEPIS_BARK, leaves=POLYLEPIS, outline="round", clumps=10, cover=3.4, up=0.1, dense=1.2, gnarl=0.36, wave=0.16, lean=0.16,
                                                               flare=0.3, pipe=2.5, twig=0.008, wood_light=0.6, crown={"clump": 0.09, "shell": 0.85, "from": 0.85, "flat": 0.55}, dead=0.2, leafy=3.0,
                                                               peel=[POLYLEPIS_PEEL, 60.0], leaf={"long": 0.07, "wide": 0.04, "spread": 0.014, "habit": "up"}),
        dict(height=4, girth=0.3, wide=0.5, bole=0.3, trunks=2, fan=True, stems_spread=0.04, splay=0.35, tilt=0.12, skew=0.25),
        dict(height=3, girth=0.22, wide=0.6, bole=0.25, trunks=3, fan=True, stems_spread=0.06, splay=0.5, tilt=0.18, skew=0.3),
        dict(height=6, girth=0.4, wide=0.42, bole=0.34, tilt=-0.1, skew=-0.2),
        dict(height=2.5, girth=0.2, wide=0.62, bole=0.22, trunks=4, fan=True, stems_spread=0.08, splay=0.55, flag=0.25),
        # a tall tree of a sheltered quenua wood
        dict(height=9, girth=0.5, wide=0.34, bole=0.38, trunks=2, fan=True, stems_spread=0.02, splay=0.15, clumps=14))),
    # ---- Patagonia and the southern Andes ----
    # lenga: a tall straight beech of the forest; red in autumn; at the treeline a low wind-flagged krummholz
    "lenga": ("sa_tree_broadleaf", "W", 5, each(leafy, dict(bark=LENGA_BARK, leaves=LENGA, outline="round", clumps=20, cover=4.2, up=-0.02, dense=1.4, gnarl=0.22, wave=0.04, lean=0.04,
                                                           pipe=2.5, wood_light=0.45, crown={"clump": 0.085, "shell": 0.85, "flat": 0.28, "from": 0.75, "points": 2600}, dead=0.2, kill=2.4,
                                                           leaf={"long": 0.12, "wide": 0.07, "habit": "out", "odd": [(0.02, DRY_LEAF, "any")]}),
        # a forest lenga: a tall dark trunk, a deep ragged crown of level sprays in layers, a dead limb or two
        dict(height=24, girth=1.0, wide=0.34, bole=0.34, skew=0.2),
        dict(height=28, girth=1.2, wide=0.3, bole=0.4, skew=-0.15, tilt=0.03),
        dict(height=20, girth=0.8, wide=0.36, bole=0.3, leaves=LENGA_RED, tilt=0.04, leaf={"odd": [(0.25, (236, 120, 40), "sun"), (0.06, DRY_LEAF, "any")]}),
        dict(height=17, girth=0.55, wide=0.38, bole=0.28, leaves=LENGA_GOLD, leaf={"odd": [(0.3, (200, 50, 26), "any")]}, trunks=2, fan=True, stems_spread=0.02, splay=0.2),
        # krummholz at the tree line: knee-high to head-high, stems crawling to leeward, crown shorn flat
        dict(height=2.2, girth=0.22, wide=1.1, bole=0.15, trunks=5, fan=True, stems_spread=0.15, splay=0.7, flag=0.6, gnarl=0.4, wave=0.2, up=-0.1, outline="dome",
             crown={"from": 0.4, "clump": 0.14, "flat": 0.35}, cover=5.0, leaf={"long": 0.08, "wide": 0.05}))),
    # ñire: a small gnarled beech of the steppe edge and wet hollows, often many-stemmed and leaning
    "nire": ("sa_tree_broadleaf", "W", 4, each(leafy, dict(bark=NIRE_BARK, leaves=NIRE, outline="round", clumps=14, cover=3.6, up=0.1, dense=1.1, gnarl=0.34, wave=0.12, lean=0.14,
                                                          pipe=2.5, wood_light=0.55, crown={"clump": 0.1, "shell": 0.85, "flat": 0.55}, dead=0.25,
                                                          leaf={"long": 0.09, "wide": 0.06, "odd": [(0.02, DRY_LEAF, "any")]}),
        dict(height=7, girth=0.3, wide=0.45, bole=0.3, trunks=3, fan=True, stems_spread=0.04, splay=0.35, tilt=0.1),
        dict(height=10, girth=0.45, wide=0.38, bole=0.32, trunks=2, fan=True, stems_spread=0.02, splay=0.2, skew=0.2),
        dict(height=4, girth=0.18, wide=0.6, bole=0.25, trunks=4, fan=True, stems_spread=0.08, splay=0.5, tilt=0.15, leaves=NIRE_AUTUMN, leaf={"odd": [(0.2, (210, 60, 30), "any")]}),
        dict(height=12, girth=0.5, wide=0.34, bole=0.38, tilt=-0.08, dead=0.35, leaves=NIRE_AUTUMN))),
    # coihue: a tall evergreen beech, its tiny dark leaves in flat fern-like sprays held level in layers
    "coihue": ("sa_tree_broadleaf", "T", 4, each(leafy, dict(bark=COIHUE_BARK, leaves=COIHUE, outline="na_flat", clumps=44, cover=6.0, up=-0.04, dense=1.7, gnarl=0.16, wave=0.02, lean=0.02,
                                                            pipe=2.9, step=0.011, wood_light=0.4, crown={"clump": 0.055, "shell": 0.92, "flat": 0.16, "points": 3400}, dead=0.08,
                                                            leaf={"shape": "sa_feather", "long": 0.45, "wide": 0.13, "habit": "out", "spread": 0.008}),
        dict(height=35, girth=2.0, wide=0.36, bole=0.4),
        dict(height=40, girth=2.4, wide=0.33, bole=0.45, skew=0.2),
        dict(height=28, girth=1.5, wide=0.38, bole=0.34, outline="round", tilt=0.03),
        dict(height=32, girth=1.8, wide=0.34, bole=0.42, skew=-0.2, clumps=34))),
    # pehuén: a tall straight trunk bare below, a stiff umbrella of whorled branches clothed all round in
    # scale leaves like ropes, curving up at their ends; young trees a cone to the ground
    "araucaria": ("sa_tree_whorled", "T", 4, each(_plain, dict(girth=1.2, bark=ARAUCARIA_BARK["colours"], leaves=ARAUCARIA, bole=0.74, rope=[0.3, 0.06], twigs=[0.25, 1.1], stubs=[10, 0.3, 1.2], top=0.95,
                                                                crown={"profile": [(0.0, 0.8), (0.4, 1.0), (1.0, 0.95)], "wide": 0.3, "tier": 0.6, "per": 6, "rise": (-28.0, 8.0, 2.0, 30.0), "bend": 2.4, "gaps": 0.2, "closer": 0.3}),
        # an old tree: the bare column and the umbrella, flat-topped, the stem hidden in it
        dict(height=30),
        dict(height=38, girth=1.5, bole=0.8, crown={"profile": [(0.0, 0.85), (0.4, 1.0), (1.0, 0.9)], "wide": 0.26, "tier": 0.65, "per": 6, "rise": (-25.0, 10.0, 5.0, 32.0), "bend": 2.4, "gaps": 0.3, "closer": 0.3}),
        # middle-aged: a taller dome of whorls, lower limbs already shed
        dict(height=22, girth=0.8, bole=0.55, crown={"profile": [(0.0, 0.9), (0.45, 1.0), (0.85, 0.8), (1.0, 0.5)], "wide": 0.27, "tier": 0.65, "per": 5, "rise": (-25.0, 22.0, 10.0, 50.0), "bend": 2.2, "gaps": 0.15}),
        # a young tree: a cone of whorls to the ground, the branches thick green ropes curving up
        dict(height=8, girth=0.25, bole=0.04, rope=[0.11, 0.04], twigs=[0.5, 0.6], stubs=None, top=1.0,
             crown={"profile": [(0.0, 1.0), (0.4, 0.75), (0.85, 0.3), (1.0, 0.12)], "wide": 0.36, "tier": 0.5, "per": 5, "rise": (-15.0, 30.0, 25.0, 55.0), "bend": 1.6, "gaps": 0.0}))),
    # alerce: huge, straight and narrow, reddish fibrous bark, the crown high up, irregular, with dead spires
    "alerce": ("sa_tree_broadleaf", "T", 3, each(leafy, dict(bark=ALERCE_WOOD, leaves=ALERCE, outline="column", clumps=26, cover=6.5, up=0.1, dense=2.0, gnarl=0.2, wave=0.008, lean=0.008,
                                                            pipe=2.05, step=0.009, flare=0.45, wood_light=0.5, crown={"clump": 0.03, "shell": 0.8, "flat": 0.6, "from": 0.95, "points": 3000}, dead=0.25, kill=2.4,
                                                            leaf={"shape": "sa_feather", "long": 0.4, "wide": 0.14, "habit": "hang", "spread": 0.004, "odd": [(0.03, (120, 96, 60), "any")]}),
        # an old giant: a vast straight red-brown column, the crown only near the top, narrow and ragged, a
        # few dense dark clumps on short crooked limbs, and bare dead spars where the top has died back
        dict(height=45, girth=2.4, wide=0.1, bole=0.6),
        dict(height=55, girth=3.0, wide=0.09, bole=0.68, skew=0.25, dead=0.45),
        # a younger tree: the crown deeper and still a narrow spire
        dict(height=38, girth=1.6, wide=0.11, bole=0.42, outline="tall", clumps=20))),
    # Paraná pine: a tall bare trunk with a flat candelabra of upturned branches, each holding a plate of
    # foliage at its end; younger trees taller-crowned
    "parana_pine": ("sa_tree_whorled", "T", 4, each(_plain, dict(girth=1.0, bark=PARANA_BARK["colours"], leaves=PARANA, bole=0.64, rope=[0.1, 0.5], tuft=[1.4, 0.28], stubs=[8, 0.3, 1.5],
                                                                  crown={"profile": [(0.0, 1.0), (0.5, 0.8), (1.0, 0.35)], "wide": 0.24, "tier": 1.3, "per": 4, "rise": (40.0, 72.0, 55.0, 80.0), "bend": 1.4, "gaps": 0.3, "plate": 0.97}),
        dict(height=30),
        dict(height=35, girth=1.2, bole=0.7, crown={"profile": [(0.0, 1.0), (0.6, 0.7), (1.0, 0.3)], "wide": 0.22, "tier": 1.4, "per": 4, "rise": (38.0, 72.0, 55.0, 80.0), "bend": 1.4, "gaps": 0.35, "plate": 0.97}),
        # a younger tree: the crown still deep and rounder, not yet flattened into a plate
        dict(height=20, girth=0.6, bole=0.4, tuft=[1.2, 0.5], crown={"profile": [(0.0, 1.0), (0.5, 0.75), (1.0, 0.2)], "wide": 0.26, "tier": 0.8, "per": 4, "rise": (25.0, 55.0, 50.0, 75.0), "bend": 1.4, "gaps": 0.15}),
        dict(height=26, girth=0.85, bole=0.6, lean=0.02))),
    # ---- the pampas ----
    # ombú: a massive swollen, lobed foot with its roots over the ground, a short thick trunk, a wide dense crown
    "ombu": ("sa_tree_broadleaf", "W", 3, each(leafy, dict(bark=OMBU_BARK, leaves=OMBU, outline="na_spread", clumps=18, cover=5.0, up=0.0, dense=1.7, gnarl=0.3, wave=0.05, lean=0.05,
                                                          pipe=2.8, flare=0.6, wood_light=0.45, crown={"clump": 0.13, "shell": 0.9, "flat": 0.5, "from": 0.85, "points": 2600}, dead=0.06, kill=2.4,
                                                          leaf={"long": 0.24, "wide": 0.14, "odd": [(0.04, GLOSS, "sun")]}),
        dict(height=14, girth=1.6, wide=0.62, bole=0.25, caudex=[2.0, 2.2, 6], trunks=2, fan=True, stems_spread=0.04, splay=0.3, skew=0.15, sag=0.4, clear=2.6, lift=0.08),
        dict(height=12, girth=1.4, wide=0.66, bole=0.22, caudex=[1.6, 1.6, 5], skew=-0.2, tilt=0.04, sag=0.5, clear=2.0, lift=0.1),
        dict(height=17, girth=2.0, wide=0.58, bole=0.25, caudex=[2.4, 2.8, 8], trunks=3, fan=True, stems_spread=0.04, splay=0.3, sag=0.35, clear=3.0, lift=0.08))),
    # ---- the Chaco ----
    # espinillo: a low flat-topped thorn tree, zigzag twigs, a cloud of golden puffballs in late winter
    "espinillo": ("sa_tree_broadleaf", "W", 4, each(leafy, dict(bark=ESPINILLO_BARK, leaves=ESPINILLO, outline="sa_table", clumps=16, cover=2.6, up=0.05, dense=0.9, gnarl=0.4, wave=0.12, lean=0.12,
                                                               flare=0.2, twig=0.004, step=0.016, wood_light=0.55, crown={"clump": 0.12, "shell": 0.8, "flat": 0.45}, dead=0.2,
                                                               leaf=dict(FEATHER, long=0.11, wide=0.045)),
        dict(height=5, girth=0.3, wide=0.6, bole=0.3, trunks=2, fan=True, stems_spread=0.03, splay=0.35),
        dict(height=4, girth=0.24, wide=0.7, bole=0.25, trunks=3, fan=True, stems_spread=0.05, splay=0.45, sag=0.3, clear=0.7, lift=0.1),
        # in flower: almost leafless, every twig hung with yellow balls
        dict(height=5.5, girth=0.32, wide=0.6, bole=0.3, cover=2.0, leaves=[(150, 110, 10), (226, 184, 30), (252, 224, 90)], leaf={"shape": "oval", "long": 0.05, "wide": 0.045, "odd": [(0.15, (100, 120, 64), "any")]}),
        dict(height=6, girth=0.36, wide=0.55, bole=0.34, tilt=0.08, skew=0.15))),
    # quebracho colorado: a heavy spreading crown on a short massive trunk; dark fissured bark
    "quebracho_colorado": ("sa_tree_broadleaf", "W", 4, each(leafy, dict(bark=QUEBRACHO_COLORADO_BARK, leaves=QUEBRACHO_COLORADO, outline="round", clumps=13, cover=4.0, up=0.05, dense=1.4, gnarl=0.32, wave=0.08,
                                                                        lean=0.08, pipe=2.7, flare=0.4, wood_light=0.45, crown={"clump": 0.13, "shell": 0.92, "flat": 0.5, "from": 0.95}, dead=0.18, kill=2.4,
                                                                        leaf={"shape": "lance", "long": 0.16, "wide": 0.05}),
        dict(height=18, girth=1.0, wide=0.5, bole=0.25),
        dict(height=22, girth=1.3, wide=0.46, bole=0.28, skew=0.15),
        dict(height=15, girth=0.9, wide=0.55, bole=0.22, trunks=2, fan=True, stems_spread=0.02, splay=0.22, tilt=0.05),
        dict(height=20, girth=1.2, wide=0.5, bole=0.24, outline="na_spread", sag=0.25, clear=4.0, lift=0.1))),
    # quebracho blanco: a tall straight pale trunk, an open crown whose long thin twigs hang in curtains, a
    # tree that weeps like a willow; small stiff grey-green leaves
    "quebracho_blanco": ("sa_tree_broadleaf", "T", 4, each(leafy, dict(bark=QUEBRACHO_BLANCO_BARK, leaves=QUEBRACHO_BLANCO, outline="round", clumps=14, cover=2.6, up=0.05, dense=0.9, gnarl=0.22, wave=0.04,
                                                                      lean=0.04, pipe=2.5, wood_light=0.55, crown={"clump": 0.1, "shell": 0.85, "from": 0.95, "flat": 0.6}, dead=0.1, leafy=14.0, kill=2.6,
                                                                      leaf={"shape": "lance", "habit": "hang", "long": 0.14, "wide": 0.03, "droop": 0.004, "spread": 0.006}),
        dict(height=15, girth=0.6, wide=0.36, bole=0.42, weep=[0.75, 0.22, 0.2]),
        dict(height=18, girth=0.75, wide=0.32, bole=0.48, skew=0.15, weep=[0.8, 0.26, 0.22]),
        dict(height=12, girth=0.45, wide=0.4, bole=0.4, tilt=0.05, weep=[0.7, 0.2, 0.18]),
        dict(height=20, girth=0.85, wide=0.3, bole=0.52, skew=-0.15, weep=[0.85, 0.28, 0.25]))),
    # palo santo (Bulnesia sarmientoi): a straight smooth greenish-grey trunk forking into a few steep limbs, a
    # vase of crooked ascending branches whose small bright leaves sit in tight tufts on short spur shoots, so
    # the crown is a loose spray of pompoms with the sky and the limbs between them; pale yellow-white in spring
    "palo_santo": ("sa_tree_broadleaf", "T", 4, each(leafy, dict(bark=PALO_SANTO_BARK, leaves=PALO_SANTO, outline="vee", clumps=24, cover=3.6, up=0.3, dense=1.1, gnarl=0.3, wave=0.05, lean=0.04,
                                                                pipe=2.15, twig=0.012, wood_light=0.6, crown={"clump": 0.055, "shell": 0.85, "from": 0.9, "flat": 0.7, "points": 2600}, dead=0.12, leafy=4.0, kill=2.4,
                                                                leaf={"long": 0.08, "wide": 0.06, "spread": 0.004, "habit": "up", "odd": [(0.06, GLOSS, "sun")]}),
        dict(height=12, girth=0.45, wide=0.42, bole=0.3, trunks=2, fan=True, stems_spread=0.01, splay=0.12),
        dict(height=14, girth=0.55, wide=0.4, bole=0.36, skew=0.15),
        dict(height=9, girth=0.35, wide=0.44, bole=0.28, trunks=3, fan=True, stems_spread=0.015, splay=0.16, leaf={"odd": [(0.35, (238, 232, 176), "sun"), (0.04, GLOSS, "sun")]}),
        dict(height=16, girth=0.6, wide=0.38, bole=0.4, tilt=0.04, trunks=2, fan=True, stems_spread=0.01, splay=0.1))),
    # ---- the cerrado and the Atlantic forest ----
    # ipê amarelo: in the late dry season a leafless crown of solid yellow; green the rest of the year
    "ipe_amarelo": ("sa_tree_broadleaf", "W", 4, each(leafy, dict(bark=IPE_BARK, leaves=IPE_YELLOW, outline="round", clumps=18, cover=5.5, up=0.3, dense=1.2, gnarl=0.2, wave=0.04, lean=0.05,
                                                                 pipe=2.6, wood_light=0.6, crown={"clump": 0.11, "shell": 0.85, "from": 0.9}, dead=0.05,
                                                                 leaf={"long": 0.1, "wide": 0.08, "spread": 0.018, "odd": [(0.04, (180, 120, 10), "any")]}),
        dict(height=12, girth=0.5, wide=0.4, bole=0.35),
        dict(height=14, girth=0.6, wide=0.38, bole=0.4, trunks=2, fan=True, stems_spread=0.02, splay=0.18),
        dict(height=10, girth=0.4, wide=0.42, bole=0.32, leaves=IPE_GREEN, cover=4.0, leaf={"shape": "jp_hand", "long": 0.2, "wide": 0.2, "odd": None}),
        dict(height=13, girth=0.55, wide=0.4, bole=0.36, skew=0.15, cover=4.0, leaf={"odd": [(0.06, (120, 130, 60), "any")]}))),
    # ipê roxo (pink lapacho): a round crown that turns solid pink-purple in winter; green the rest of the year
    "ipe_roxo": ("sa_tree_broadleaf", "W", 4, each(leafy, dict(bark=IPE_BARK, leaves=IPE_PINK, outline="round", clumps=22, cover=5.5, up=0.2, dense=1.3, gnarl=0.2, wave=0.04, lean=0.04,
                                                              pipe=2.7, wood_light=0.6, crown={"clump": 0.11, "shell": 0.85, "from": 0.9}, dead=0.05,
                                                              leaf={"long": 0.13, "wide": 0.1, "spread": 0.018, "odd": [(0.04, (130, 40, 100), "any")]}),
        dict(height=18, girth=0.8, wide=0.42, bole=0.32),
        dict(height=22, girth=1.0, wide=0.38, bole=0.36, skew=0.15),
        dict(height=16, girth=0.7, wide=0.45, bole=0.3, leaves=IPE_GREEN, cover=5.0, leaf={"shape": "jp_hand", "long": 0.24, "wide": 0.24, "odd": None}),
        dict(height=20, girth=0.9, wide=0.4, bole=0.34, leaves=IPE_GREEN, cover=5.0, tilt=0.04, leaf={"shape": "jp_hand", "long": 0.24, "wide": 0.24, "odd": None}))),
    # the cerrado's twisted trees (pequi, pau-terra, barbatimão, chaparro): a short twisted trunk of thick
    # corky bark, crooked limbs, an open crown of large stiff leathery leaves
    "cerrado_tree": ("sa_tree_broadleaf", "M", 5, each(leafy, dict(bark=CORK_BARK, leaves=CERRADO, outline="sa_table", clumps=9, cover=2.2, up=0.15, dense=0.9, gnarl=0.55, wave=0.3, lean=0.22,
                                                                  pipe=2.2, flare=0.3, twig=0.03, wood_light=0.65, crown={"clump": 0.09, "shell": 0.9, "from": 0.95, "flat": 0.6}, dead=0.25, kill=2.6, leafy=2.0,
                                                                  leaf={"long": 0.3, "wide": 0.17, "spread": 0.008, "habit": "up", "odd": [(0.05, DRY_LEAF, "any")]}),
        # pequi: the tallest, a stout crooked trunk under a broad flat crown of big dark trifoliate leaves
        dict(height=9, girth=0.55, wide=0.6, bole=0.38, leaves=PEQUI, cover=2.8, tilt=0.08, clumps=12),
        # pau-terra: twisted stems, sparse leathery leaves in rosettes at the twig ends, golden flowers
        dict(height=8, girth=0.4, wide=0.42, bole=0.42, trunks=2, fan=True, stems_spread=0.02, splay=0.3, outline="round", leaf={"long": 0.34, "odd": [(0.14, (236, 186, 40), "sun")]}),
        # barbatimão: small and crooked, feathery leaves, red-brown bark
        dict(height=5, girth=0.28, wide=0.5, bole=0.32, bark=BARBATIMAO_BARK, cover=2.6, leafy=4.0, leaf=dict(FEATHER, long=0.22, wide=0.08, spread=0.012)),
        # chaparro (Curatella): low, leaning, many-stemmed from the fire scars, huge rough grey-green leaves
        dict(height=5.5, girth=0.34, wide=0.6, bole=0.22, trunks=3, fan=True, stems_spread=0.04, splay=0.45, tilt=0.14, leaves=[(46, 58, 34), (112, 126, 82), (182, 190, 136)], leaf={"long": 0.38, "wide": 0.24}),
        # a burnt-over one: blackened low on the trunk, half its crown dead
        dict(height=7, girth=0.42, wide=0.5, bole=0.3, skew=-0.25, dead=0.5, cover=1.8, bark=dict(CORK_BARK, colours=[(30, 26, 22), (74, 66, 58), (140, 128, 110)])))),
    # ---- the Caatinga ----
    # umbuzeiro: a short trunk branching low under a wide umbrella crown, far wider than tall; leafless and grey
    # through the long dry season (its water is in tubers underground)
    "umbuzeiro": ("sa_tree_broadleaf", "W", 4, each(leafy, dict(bark=UMBU_BARK, leaves=UMBU, outline="na_spread", clumps=22, cover=4.6, up=0.05, dense=1.3, gnarl=0.3, wave=0.08, lean=0.06,
                                                               pipe=2.6, flare=0.3, wood_light=0.55, crown={"clump": 0.11, "shell": 0.85, "flat": 0.5, "from": 1.0}, dead=0.08,
                                                               leaf={"long": 0.12, "wide": 0.07}),
        dict(height=6, girth=0.6, wide=0.85, bole=0.2, trunks=2, fan=True, stems_spread=0.02, splay=0.35, sag=0.6, clear=0.9, lift=0.12),
        dict(height=5, girth=0.5, wide=0.9, bole=0.18, sag=0.6, clear=0.7, lift=0.1, count=0),
        dict(height=7, girth=0.7, wide=0.8, bole=0.2, trunks=3, fan=True, stems_spread=0.03, splay=0.4, sag=0.5, clear=1.0, lift=0.12, skew=0.15),
        dict(height=6, girth=0.6, wide=0.85, bole=0.2, trunks=2, fan=True, stems_spread=0.02, splay=0.35, sag=0.5, clear=0.9, lift=0.12, count=0))),
    # jurema-preta and catingueira: thorny small trees branching low, open feathery foliage, leafless grey in
    # the dry season
    "caatinga_thorn": ("sa_tree_broadleaf", "W", 4, each(leafy, dict(bark=JUREMA_BARK, leaves=CAATINGA, outline="round", clumps=12, cover=2.4, up=0.25, dense=0.8, gnarl=0.4, wave=0.14, lean=0.12,
                                                                    twig=0.004, step=0.016, wood_light=0.6, crown={"clump": 0.12, "shell": 0.85, "flat": 0.6, "from": 0.6}, dead=0.2,
                                                                    leaf=dict(FEATHER, long=0.14, wide=0.05, odd=[(0.03, CREAM_FLOWER, "sun")])),
        dict(height=5, girth=0.22, wide=0.48, bole=0.18, trunks=3, fan=True, stems_spread=0.04, splay=0.4),
        dict(height=5, girth=0.2, wide=0.5, bole=0.2, trunks=4, fan=True, stems_spread=0.05, splay=0.45, count=0, bark=dict(JUREMA_BARK, colours=[(70, 66, 62), (130, 126, 118), (182, 178, 168)])),
        dict(height=7, girth=0.3, wide=0.45, bole=0.25, bark=CATINGUEIRA_BARK, trunks=2, fan=True, stems_spread=0.02, splay=0.3, cover=3.0, leaf={"shape": "oval", "long": 0.1, "wide": 0.06}),
        dict(height=6, girth=0.26, wide=0.45, bole=0.22, bark=CATINGUEIRA_BARK, tilt=0.06, count=0))),
    # ---- the Amazon and the Atlantic forest ----
    # Brazil nut: a towering emergent; a dead-straight clean grey column far above the canopy, then a few
    # great limbs climbing steeply out of its top, each carrying its own dark billow of leaves, so the crown is
    # a loose bunch of separate heads with sky and limbs between them, deeper than it is a cap
    "brazil_nut": ("sa_tree_broadleaf", "T", 3, each(leafy, dict(bark=BRAZIL_NUT_BARK, leaves=BRAZIL_NUT, outline="round", clumps=11, cover=4.0, up=0.45, dense=1.6, gnarl=0.2, wave=0.008, lean=0.008,
                                                                pipe=2.6, step=0.01, flare=0.5, wood_light=0.6, crown={"clump": 0.055, "shell": 0.95, "flat": 0.55, "from": 1.1, "points": 2400}, dead=0.12, kill=2.4,
                                                                leaf={"long": 0.4, "wide": 0.18}),
        dict(height=45, girth=1.8, wide=0.24, bole=0.62, clumps=14),
        dict(height=52, girth=2.2, wide=0.21, bole=0.66, skew=0.2, lianas=3),
        dict(height=40, girth=1.5, wide=0.25, bole=0.58, tilt=0.02, skew=-0.15, clumps=14))),
    # embaúba: a thin pale ringed trunk, a few arms turning up like a candelabra's, each ending in a big
    # umbrella of huge hand-shaped leaves, silver beneath
    "cecropia": ("sa_tree_cecropia", "T", 4, each(_plain, dict(girth=0.28, blade=0.7, hand=15, dead=2, rings=0.14),
        dict(height=12, arms=[4, 0.6, 0.8]),
        dict(height=16, girth=0.36, arms=[5, 0.58, 0.84], lean=0.02, dead=3, blade=0.76),
        dict(height=8, girth=0.2, arms=[3, 0.62, 0.82], hand=12, blade=0.6),
        dict(height=20, girth=0.42, arms=[6, 0.6, 0.86], lean=-0.02, dead=3, blade=0.8))),
    # jequitibá: an Atlantic forest giant; a vast pale trunk flaring into buttresses, then a few massive
    # crooked limbs spreading wide and level into a broad flat-topped, uneven crown, pale and yellowish green,
    # far wider than a Brazil nut's and hung with lianas
    "jequitiba": ("sa_tree_broadleaf", "T", 3, each(leafy, dict(bark=JEQUITIBA_BARK, leaves=JEQUITIBA, outline="sa_table", clumps=22, cover=4.6, up=-0.08, dense=1.5, gnarl=0.3, wave=0.015, lean=0.012,
                                                               pipe=2.7, step=0.01, flare=0.9, wood_light=0.6, crown={"clump": 0.06, "shell": 0.9, "flat": 0.3, "points": 3000, "from": 1.02}, dead=0.08, kill=2.4,
                                                               leaf={"long": 0.4, "wide": 0.2, "odd": [(0.03, (176, 120, 60), "sun")]}),
        dict(height=42, girth=3.0, wide=0.31, bole=0.55, lianas=5, buttress=[4.0, 3.0, 6], skew=0.1),
        dict(height=50, girth=3.4, wide=0.29, bole=0.58, skew=0.2, lianas=6, buttress=[5.0, 3.6, 7]),
        dict(height=36, girth=2.5, wide=0.32, bole=0.52, skew=-0.2, lianas=4, buttress=[3.0, 2.4, 5]))),
    # ---- the Llanos ----
    # samán (rain tree): a vast umbrella crown far wider than tall on a short massive trunk; pink puffs Jan-Apr
    "saman": ("sa_tree_broadleaf", "W", 4, each(leafy, dict(bark=SAMAN_BARK, leaves=SAMAN, outline="na_spread", clumps=34, cover=5.0, up=0.15, dense=1.5, gnarl=0.22, wave=0.04, lean=0.04,
                                                           pipe=3.0, flare=0.5, wood_light=0.45, crown={"clump": 0.1, "shell": 0.88, "flat": 0.4, "from": 1.0, "points": 3000}, dead=0.04,
                                                           leaf=dict(FEATHER, long=0.4, wide=0.16)),
        dict(height=20, girth=1.6, wide=0.85, bole=0.25, sag=0.5, clear=3.5, lift=0.1),
        dict(height=22, girth=1.9, wide=0.8, bole=0.27, sag=0.4, clear=4.0, lift=0.12, skew=0.12),
        dict(height=18, girth=1.4, wide=0.9, bole=0.22, sag=0.55, clear=3.0, lift=0.1, leaf={"odd": [(0.2, PINK_PUFF, "sun")]}),
        dict(height=24, girth=2.0, wide=0.75, bole=0.28, trunks=2, fan=True, stems_spread=0.02, splay=0.3, sag=0.4, clear=4.0, lift=0.1))),
    # ---- the Valdivian rain forest ----
    # ulmo: a tall dense evergreen; in high summer smothered in white flowers (stands for olivillo too)
    "ulmo": ("sa_tree_broadleaf", "T", 4, each(leafy, dict(bark=ULMO_BARK, leaves=ULMO, outline="column", clumps=9, cover=5.0, up=0.3, dense=1.8, gnarl=0.26, wave=0.05, lean=0.03,
                                                          pipe=2.6, step=0.011, wood_light=0.4, crown={"clump": 0.15, "shell": 0.95, "flat": 0.6, "from": 0.8, "points": 2400}, dead=0.08, kill=2.4,
                                                          leaf={"long": 0.2, "wide": 0.1, "odd": [(0.04, GLOSS, "sun")]}),
        # a tall evergreen of the rain forest: a straight trunk, a deep crown of a few great billows, each a
        # limb's load of leaves, with dark gaps between them and one leader often standing higher than the rest
        dict(height=30, girth=1.3, wide=0.24, bole=0.32, skew=0.2, leaf={"odd": [(0.2, WHITE_FLOWER, "sun"), (0.06, WHITE_FLOWER, "any")]}),
        dict(height=35, girth=1.6, wide=0.22, bole=0.38, skew=-0.25, tilt=0.03),
        dict(height=26, girth=1.1, wide=0.27, bole=0.3, skew=0.15, leaf={"odd": [(0.6, WHITE_FLOWER, "sun"), (0.3, WHITE_FLOWER, "any")]}),
        dict(height=38, girth=1.8, wide=0.22, bole=0.4, skew=0.25, clumps=8, leaf={"odd": [(0.5, WHITE_FLOWER, "sun"), (0.22, WHITE_FLOWER, "any")]}))),
    # arrayán: several twisted smooth cinnamon-orange stems with cream patches, a small dark crown
    "arrayan": ("sa_tree_broadleaf", "T", 4, each(leafy, dict(bark=ARRAYAN_BARK, leaves=ARRAYAN, outline="round", clumps=16, cover=5.0, up=0.25, dense=1.5, gnarl=0.3, wave=0.14, lean=0.08,
                                                             pipe=2.4, flare=0.25, wood_light=0.65, crown={"clump": 0.09, "shell": 0.82, "from": 0.85}, dead=0.08,
                                                             leaf={"long": 0.07, "wide": 0.045, "spread": 0.015}),
        dict(height=12, girth=0.35, wide=0.3, bole=0.45, trunks=3, fan=True, stems_spread=0.03, splay=0.22),
        dict(height=15, girth=0.45, wide=0.28, bole=0.5, trunks=2, fan=True, stems_spread=0.02, splay=0.18),
        dict(height=10, girth=0.3, wide=0.32, bole=0.42, trunks=4, fan=True, stems_spread=0.04, splay=0.28, leaf={"odd": [(0.3, WHITE_FLOWER, "sun")]}),
        dict(height=17, girth=0.5, wide=0.3, bole=0.45, trunks=3, fan=True, stems_spread=0.025, splay=0.2, tilt=0.05))),
}
