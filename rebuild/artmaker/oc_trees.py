"""Oceania's own trees (New Zealand, and Melanesia: New Guinea, the Solomons, Vanuatu, New Caledonia and Fiji):
the kauri, the podocarps (rimu, kahikatea, tōtara, mataī, miro), rātā and pōhutukawa, tawa, kāmahi and pūriri, the
southern beeches (red, silver, black, hard and mountain), kānuka and the wild radiata pine of the New Zealand
forest and farmland; the cabbage tree, nīkau and the tree ferns (mamaku, ponga, whekī); the emergents of the New
Guinea lowland forest (binuang, taun, kwila), the klinki pine and Castanopsis of the highlands; the mangroves
(Rhizophora, Bruguiera, Sonneratia, Avicennia) and the sago palm of the swamps; the strand trees (Barringtonia,
tamanu, beach almond, beach hibiscus); New Caledonia's columnar Cook pine; the Pacific kauri of Fiji, Vanuatu
and New Caledonia; and the breadfruit of every village.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). Broadleaved kinds are made with na_broadleaf's leafy and each, so every picture of a
kind is a tree of its own (an age, a season or a look); the podocarps and the radiata pine use na_conifers'
conifer painter and its tree() settings; the araucarias sa_trees' whorled painter; the palms sa_palms' palm
painter; the cabbage tree af_succulents' forked painter (a trunk that forks, a head of leaves at every tip).

Two painters are this module's own:
  "oc_tree_broadleaf" grows a tree as as_trees' as_tree_broadleaf does (wood.py's skeleton; na_broadleaf's lean,
     sag, buttresses, air roots, lianas and flower tufts; jp_broadleaf's fanned stems; sa_trees' weeping twigs,
     peeling bark and wind-flagged crown; as_trees' mangrove pegs) and adds what these trees need that none of
     those calls together: a red mangrove's arching stilt roots (na_broadleaf's "props") beside its air roots,
     and a Bruguiera's knee roots, loops of root standing up out of the mud round the tree ("knees": [how many,
     how far out, how tall], metres).
  "oc_tree_fern" a tree fern: a fibrous trunk (black and scarred with old frond bases on a mamaku, slender
     and brown on a ponga, studded with stubs on a whekī), sometimes a skirt of dead brown fronds hanging
     under the crown, and a crown of great twice-divided fronds arching out from the top, each a midrib with
     a ladder of pinnae down both sides and every pinna a ladder of pinnules, so the fronds read as lace and
     not as palm leaves; the undersides of a ponga's pinnae silver-white where they turn up to the eye; a
     koru or two (the curled crozier of a new frond) standing in the middle; a colony of trunks (whekī).

Sizes are real, in metres, from Muse's reviewed table (muse-bridge/reviewed/2026-12-10-oceania-plants-side-on-
v2.csv and .md, with both critics' notes; the -v2 rows win): kauri 50 m (NZPCN 30-60), young trees narrow
cones; rimu 35 m (to 60); kahikatea 60 m (50-65), a narrow conical crown; tōtara 30 m; mataī 25 m, flaky
hammer-marked bark (not fluted); miro 25 m, clear of branches for two thirds of its height; northern rātā 25 m;
pōhutukawa 20 m, multi-trunked, a canopy 10-50 m wide (drawn about 20-30 m); tawa 30 m; kāmahi 25 m, narrowly
domed; pūriri 20 m; cabbage tree 12 m (the critic's typical size; 20 m is the maximum); nīkau 15 m, fronds to
3 m; mamaku 20 m with fronds to 6 m; ponga 10 m; whekī 7 m; red beech 30 m, silver beech 25 m, black beech
25 m (trunks blackened by sooty mould), hard beech 30 m, mountain beech 15 m and krummholz at the treeline;
radiata pine 50 m at its wild height (not the 30 m clearfell size); kānuka (Kunzea robusta, the critic's
correction) 18 m by 6 m; binuang (Octomeles) 60 m over a 45 m canopy; taun (Pometia) 40 m with a 15 m crown,
red young leaves; kwila (Intsia) 35 m, buttresses to 4 m; klinki 60 m; Castanopsis acuminatissima 40 m;
Rhizophora stylosa 15 m; Bruguiera 15 m (the critic's correction from 25); Sonneratia 20 m with conical
pneumatophores; Avicennia 10 m with pencil ones; sago 15 m (7-25), clumping; Barringtonia 20 m; tamanu 25 m;
beach almond 25 m, its crown not drawn to a figure; Hibiscus tiliaceus 8 m (3-8); Cook pine 50 m (to 60),
leaning toward the equator; Agathis macrophylla 40 m with a 35 m crown, and A. lanceolata 40 m (one kind,
pacific_kauri); breadfruit 20 m by 18 m. Trunk girths, crown widths not in the table, and every colour are my
own judgement from photographs of the wild trees (the critics: colours not checked against photographs).

Left out, as the research has no sourced height for it: the hoop pine of the New Guinea highlands. Reused from
the other packs, not painted here (packs.py): the coconut and royal palms' painter, nipa palm, casuarina,
paperbark (Melaleuca quinquenervia, New Caledonia's niaouli), pandanus, the rattan and wild ginger of the New
Guinea understorey."""
import numpy as np

import af_succulents  # noqa: F401 (its forked painter, for the cabbage tree)
import af_trees  # noqa: F401 (its crown outlines)
import as_trees
import eu_trees  # noqa: F401 (its crown outlines: eu_broad, eu_tall_dome, eu_fan)
import jp_broadleaf as jp
import na_broadleaf as na
import na_conifers as con
import sa_palms
import sa_trees as sa
import wood
from na_broadleaf import each, leafy
from paint import Plant
from tufts import blade
from wood import SKY, SUN


def _outline(*points):
    ts, ws = np.array(points, np.float64).T
    return lambda t: np.interp(t, ts, ws)


# the beach almond's pagoda: level tiers of foliage with sky between them, each narrower than the one under it
wood.CROWNS.setdefault("oc_pagoda", _outline((0.0, 0.0), (0.04, 0.85), (0.14, 1.0), (0.22, 0.25), (0.3, 0.2), (0.36, 0.82), (0.46, 0.85), (0.53, 0.2),
                                             (0.6, 0.18), (0.66, 0.62), (0.76, 0.6), (0.82, 0.15), (0.87, 0.15), (0.9, 0.4), (1.0, 0.1)))
# an old kauri's crown: a few huge limbs and a broad, uneven, flat-topped head far above a clean trunk
wood.CROWNS.setdefault("oc_kauri", _outline((0.0, 0.5), (0.2, 0.9), (0.45, 1.0), (0.75, 0.9), (0.92, 0.6), (1.0, 0.2)))

# ---- bark ----
KAURI_BARK = {"colours": [(104, 106, 104), (168, 170, 164), (214, 216, 210)], "marks": ("patch", [(146, 144, 136), (190, 190, 182), (128, 134, 120), (176, 166, 150)], 0.55)}
RIMU_BARK = con.bark([(60, 40, 34), (112, 80, 66), (160, 124, 104)], ("plate", [(130, 92, 74), (96, 66, 54)], 6.0, (0.15, 0.4), (0.04, 0.08)),
                     ("cross", [(48, 32, 26)], 4.0, (0.05, 0.12), (0.01, 0.02)))
KAHIKATEA_BARK = con.bark([(60, 54, 48), (116, 106, 94), (164, 154, 138)], ("plate", [(134, 122, 108), (96, 88, 78)], 7.0, (0.1, 0.3), (0.04, 0.08)),
                          ("cross", [(44, 40, 36)], 4.0, (0.04, 0.1), (0.01, 0.02)))
TOTARA_BARK = con.furrowed([(70, 44, 34), (132, 90, 70), (184, 140, 112)], 1.2, ridge=(176, 132, 104), deep=(40, 24, 18))
RADIATA_BARK = con.furrowed([(36, 32, 30), (76, 68, 62), (118, 108, 98)], 1.6, ridge=(110, 100, 90), deep=(20, 16, 14))
MATAI_BARK = {"colours": [(34, 30, 30), (72, 64, 62), (116, 106, 100)], "marks": ("patch", [(120, 56, 42), (150, 74, 56), (96, 46, 36)], 0.8)}
MIRO_BARK = {"colours": [(50, 44, 40), (100, 90, 82), (148, 138, 126)], "marks": ("patch", [(126, 100, 84), (84, 74, 66)], 0.7)}
RATA_BARK = {"colours": [(60, 50, 42), (112, 98, 84), (160, 146, 128)], "marks": ("streak", [(44, 36, 30), (136, 120, 104), (80, 70, 60)], 1.6)}
POHUTUKAWA_BARK = {"colours": [(62, 54, 48), (118, 106, 94), (168, 156, 140)], "marks": ("streak", [(44, 38, 34), (144, 132, 116), (92, 70, 56)], 1.6)}
POHUTUKAWA_ROOT = [(90, 62, 46), (150, 112, 86), (196, 160, 130)]
TAWA_BARK = {"colours": [(32, 30, 28), (66, 62, 58), (108, 104, 96)], "marks": ("fleck", [(22, 20, 18), (90, 88, 80)], 2.0)}
KAMAHI_BARK = {"colours": [(70, 70, 66), (128, 126, 118), (180, 178, 168)], "marks": ("patch", [(150, 150, 140), (104, 112, 92), (176, 174, 164)], 0.6)}
PURIRI_BARK = {"colours": [(70, 66, 58), (124, 118, 106), (172, 166, 152)], "marks": ("fleck", [(96, 92, 82), (150, 146, 134)], 1.4)}
KANUKA_BARK = {"colours": [(70, 56, 46), (126, 106, 88), (176, 158, 136)], "marks": ("streak", [(50, 40, 32), (160, 140, 118)], 2.2)}
KANUKA_PEEL = [(110, 86, 66), (170, 144, 116), (214, 194, 164)]
# southern beeches: red beech dark and deeply furrowed; silver beech white-grey and smooth with moss; black beech
# sooty black, trunk and limbs; hard beech grey and smooth; mountain beech grey-brown
RED_BEECH_BARK = {"colours": [(42, 36, 32), (86, 76, 68), (132, 120, 108)], "marks": ("streak", [(26, 22, 20), (110, 100, 90)], 1.8)}
SILVER_BEECH_BARK = {"colours": [(110, 112, 106), (178, 180, 172), (226, 228, 220)], "marks": ("patch", [(150, 156, 140), (196, 198, 190), (110, 128, 90), (140, 144, 136)], 0.8)}
BLACK_BEECH_BARK = {"colours": [(10, 10, 10), (30, 28, 28), (62, 60, 58)], "marks": ("patch", [(18, 18, 18), (44, 42, 40), (70, 74, 60)], 0.8)}
HARD_BEECH_BARK = {"colours": [(76, 76, 72), (134, 134, 126), (184, 184, 174)], "marks": ("patch", [(110, 110, 104), (160, 160, 150)], 0.6)}
MOUNTAIN_BEECH_BARK = {"colours": [(48, 44, 40), (94, 86, 78), (140, 132, 120)], "marks": ("fleck", [(30, 28, 26), (116, 108, 98), (60, 70, 50)], 1.6)}
# the tropics
OCTOMELES_BARK = {"colours": [(110, 108, 100), (176, 172, 160), (222, 218, 204)], "marks": ("patch", [(150, 146, 134), (196, 192, 180), (140, 150, 120)], 0.5)}
POMETIA_BARK = {"colours": [(82, 70, 60), (140, 124, 108), (190, 176, 156)], "marks": ("patch", [(120, 104, 90), (166, 150, 132), (120, 132, 100)], 0.6)}
INTSIA_BARK = {"colours": [(80, 72, 64), (138, 128, 116), (190, 180, 166)], "marks": ("fleck", [(110, 100, 90), (164, 154, 140)], 1.2)}
CASTANOPSIS_BARK = {"colours": [(50, 46, 42), (98, 92, 84), (146, 140, 128)], "marks": ("streak", [(34, 30, 28), (122, 116, 106)], 1.6)}
RHIZO_BARK = {"colours": [(48, 40, 36), (96, 84, 74), (146, 132, 116)], "marks": ("fleck", [(70, 60, 52), (124, 110, 96)], 0.8)}
RHIZO_ROOT = [(60, 40, 32), (124, 92, 72), (180, 148, 120)]
BRUGUIERA_BARK = {"colours": [(40, 34, 30), (82, 72, 64), (128, 116, 104)], "marks": ("fleck", [(26, 22, 20), (108, 96, 86)], 1.4)}
SONNERATIA_BARK = {"colours": [(70, 64, 56), (128, 120, 108), (180, 172, 156)], "marks": ("streak", [(48, 44, 38), (152, 144, 130)], 1.4)}
AVICENNIA_BARK = {"colours": [(96, 96, 84), (158, 158, 142), (206, 206, 190)], "marks": ("patch", [(130, 132, 116), (180, 180, 164)], 0.6)}
BARRINGTONIA_BARK = {"colours": [(60, 54, 48), (112, 104, 94), (162, 154, 140)], "marks": ("fleck", [(40, 36, 32), (136, 128, 116)], 1.0)}
TAMANU_BARK = {"colours": [(46, 40, 36), (92, 84, 76), (140, 130, 118)], "marks": ("streak", [(30, 26, 24), (120, 110, 100), (150, 120, 60)], 2.0)}
ALMOND_BARK = {"colours": [(62, 58, 52), (116, 110, 100), (166, 160, 148)], "marks": ("streak", [(42, 40, 36), (140, 134, 122)], 1.4)}
HIBISCUS_BARK = {"colours": [(64, 58, 50), (118, 110, 98), (166, 158, 144)], "marks": ("fleck", [(46, 42, 36), (140, 132, 118)], 1.2)}
BREADFRUIT_BARK = {"colours": [(80, 78, 70), (140, 136, 124), (192, 188, 174)], "marks": ("patch", [(112, 110, 100), (164, 160, 148), (120, 130, 100)], 0.6)}
AGATHIS_BARK = {"colours": [(96, 90, 84), (160, 152, 142), (206, 200, 188)], "marks": ("patch", [(176, 150, 126), (136, 128, 118), (196, 190, 178)], 0.55)}

# ---- foliage: dark, middle, sunlit ----
KAURI = [(22, 40, 26), (66, 90, 54), (138, 152, 96)]
RIMU = [(22, 40, 22), (62, 88, 44), (132, 150, 84)]
RIMU_BRONZE = [(44, 40, 22), (96, 90, 50), (160, 150, 92)]
KAHIKATEA = [(20, 38, 26), (56, 84, 54), (122, 146, 98)]
TOTARA = [(26, 36, 24), (70, 84, 52), (136, 146, 96)]
MATAI = [(20, 34, 24), (54, 78, 50), (118, 140, 90)]
MIRO = [(18, 38, 22), (52, 88, 44), (120, 156, 84)]
RATA = [(12, 34, 18), (40, 76, 38), (104, 136, 72)]
CRIMSON = (198, 20, 30)
POHUTUKAWA = [(24, 42, 28), (66, 94, 62), (146, 166, 126)]
TAWA = [(32, 56, 28), (88, 126, 58), (168, 196, 108)]
KAMAHI = [(12, 30, 18), (38, 70, 38), (104, 134, 74)]
PURIRI = [(10, 34, 16), (34, 82, 36), (104, 154, 72)]
KANUKA = [(30, 46, 30), (78, 102, 66), (156, 172, 128)]
RED_BEECH = [(16, 34, 18), (50, 86, 40), (126, 160, 76)]
SILVER_BEECH = [(6, 22, 12), (22, 54, 28), (76, 112, 58)]
BLACK_BEECH = [(24, 36, 26), (66, 86, 62), (136, 150, 116)]
HARD_BEECH = [(20, 38, 22), (58, 88, 48), (132, 158, 92)]
MOUNTAIN_BEECH = [(16, 32, 20), (46, 74, 42), (110, 136, 82)]
RADIATA = [(10, 28, 18), (32, 64, 36), (90, 124, 72)]
OCTOMELES = [(20, 46, 22), (62, 108, 48), (144, 182, 92)]
POMETIA = [(10, 34, 16), (34, 80, 34), (104, 150, 68)]
POMETIA_FLUSH = (180, 60, 40)
INTSIA = [(8, 30, 14), (28, 72, 30), (96, 140, 62)]
CASTANOPSIS = [(10, 28, 16), (34, 66, 34), (100, 132, 70)]
CASTANOPSIS_FLOWER = (226, 214, 150)
RHIZO = [(8, 32, 16), (28, 78, 36), (104, 156, 70)]
BRUGUIERA = [(10, 34, 16), (34, 82, 36), (112, 160, 76)]
SONNERATIA = [(30, 56, 34), (82, 118, 74), (160, 188, 136)]
AVICENNIA = [(42, 60, 44), (104, 124, 98), (180, 192, 168)]
BARRINGTONIA = [(6, 34, 14), (24, 86, 32), (98, 162, 64)]
TAMANU = [(6, 30, 12), (22, 76, 28), (90, 150, 62)]
ALMOND = [(14, 44, 18), (46, 104, 42), (128, 178, 84)]
ALMOND_RED = [(100, 24, 16), (176, 60, 30), (232, 130, 60)]
HIBISCUS = [(18, 46, 20), (60, 108, 46), (146, 184, 90)]
BREADFRUIT = [(6, 32, 12), (24, 82, 30), (100, 158, 64)]
BREADFRUIT_FRUIT = (156, 186, 70)
AGATHIS = [(18, 38, 22), (56, 86, 50), (128, 152, 92)]

FEATHER = {"shape": "sa_feather", "habit": "any", "long": 0.18, "wide": 0.07, "spread": 0.02, "odd": None}
DRY_LEAF = (150, 110, 70)


# ---- the oc_tree_broadleaf painter ----

def tree(rng: np.random.Generator, spec: dict) -> Plant:
    """One tree: grown as as_trees' as_tree_broadleaf grows one, with stilt roots, knee roots and a wind-flagged
    crown if its settings name them."""
    spec = na._picture(spec)
    plant = Plant()
    height = spec["height"] * rng.uniform(0.96, 1.04)
    trunks = spec.get("trunks", 1)
    nodes, parents = wood._skeleton(jp._Fanned(rng, trunks) if spec.get("fan") and trunks > 1 else rng, spec, height)
    nodes = na._bent(rng, nodes, spec, height)
    flag = spec.get("flag", 0.0)
    if flag:  # sa_trees': the wind has pushed every limb to leeward, the high ones most, and pressed the top down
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
    if spec.get("pegs"):
        as_trees._pegs(plant, rng, spec, radii[0], height)
    if spec.get("knees"):
        _knees(plant, rng, spec, radii[0])
    if spec.get("buttress"):
        na._buttresses(plant, rng, spec, radii[0])
    if "twigs" in spec["bark"]:
        na._paint_wood(plant, rng, nodes, parents, radii, spec, height, lit)
    else:
        wood._paint_wood(plant, rng, nodes, parents, radii, spec, height, lit, np.zeros(3))
    if spec.get("peel"):
        sa._peel(plant, rng, nodes, parents, radii, spec, height, lit)
    if spec.get("props"):
        na._stilt_roots(plant, rng, nodes, radii, spec, height)
    if spec.get("drops"):
        na._air_roots(plant, rng, nodes, radii, spec, height)
    if spec.get("lianas"):
        na._lianas(plant, rng, nodes, radii, spec, height)
    if len(leaves["at"]):
        wood._paint_leaves(plant, rng, leaves, spec, shade, np.zeros(3), height)
        if spec.get("tufts"):
            na._tufts(plant, rng, leaves["at"], spec, shade)
    return plant


def _knees(plant, rng, spec, foot_radius) -> None:
    """A Bruguiera's knee roots: its cable roots, running just under the mud, loop up out of it again and again,
    so the ground round the tree is set with bent knees of root. spec["knees"] is [how many, how far out the
    farthest stand, how tall the tallest], metres."""
    count, reach, tall = spec["knees"]
    dark, mid, light = (np.array(c, np.float64) for c in spec.get("knee_colours", [(50, 40, 34), (104, 88, 74), (156, 138, 118)]))
    for _ in range(count):
        out = foot_radius + reach * rng.uniform(0.05, 1.0) ** 0.8
        side = rng.choice([-1.0, 1.0])
        deep = rng.uniform(-1.0, 1.0)
        x = side * out * np.sqrt(max(0.0, 1.0 - deep ** 2 * 0.6))
        z = deep * out
        near = 1.0 - (out - foot_radius) / max(reach, 1e-6)
        high = tall * rng.uniform(0.4, 1.0) * (0.5 + 0.5 * near)
        span = high * rng.uniform(0.5, 1.1)
        thick = max(0.03, high * rng.uniform(0.18, 0.28))
        t = np.linspace(0.0, 1.0, 9)
        knee = np.stack([x - span * 0.5 + span * t, -0.03 + high * np.sin(np.pi * t) ** 0.6 * (1.0 + 0.25 * np.sin(np.pi * t * 2.0) * rng.uniform(-1.0, 1.0))], axis=1)
        tone = (mid if z >= 0 else (dark + mid) * 0.5) * rng.uniform(0.85, 1.1)
        plant.line(z, knee, thick, tone)
        plant.line(z + 1e-5, knee[2:7] + np.array([-0.15, 0.25]) * thick, thick * 0.35, light * (0.8 if z < 0 else 1.0))


# ---- the oc_tree_fern painter ----

FERN_BLACK = [(14, 12, 12), (40, 34, 30), (74, 64, 56)]
FERN_BROWN = [(46, 32, 24), (92, 68, 48), (136, 108, 80)]
FERN_STUB = [(30, 24, 20), (70, 56, 42), (112, 94, 72)]
FERN_DEAD = [(78, 58, 38), (132, 100, 66), (180, 150, 108)]
MAMAKU = [(10, 36, 16), (36, 86, 36), (110, 156, 70)]
PONGA = [(14, 38, 20), (42, 84, 40), (110, 148, 78)]
PONGA_SILVER = [(150, 156, 146), (206, 212, 202), (240, 244, 236)]
WHEKI = [(12, 34, 16), (38, 80, 34), (106, 146, 66)]
PNG_FERN = [(16, 42, 20), (48, 96, 44), (124, 168, 82)]


def tree_fern(rng: np.random.Generator, spec: dict) -> Plant:
    """A tree fern, or a colony of them (see the top of this file). The picture's settings (each): trunk, the
    metres to the crown; girth; lean; clump [how many trunks, how far apart, the shortest as a share of the
    tallest]; skirt, how many dead fronds hang under the crown; stubs, old frond bases to a metre of trunk;
    crown: fronds, long (a frond's length), spread (how far the outer ones tip over from upright, radians),
    droop (how far a frond arches down along its length), pinnae (to a side), colours, silver (the colours of
    the pinnae's undersides, and the share of them that show it), korus (curled new fronds in the middle)."""
    spec = na._picture(spec)
    plant = Plant()
    clump = spec.get("clump")
    stems = [(0.0, 0.0, 1.0)]
    if clump:
        count, apart, least = clump
        stems = [(0.0, 0.0, 1.0)] + [(rng.normal(0.0, apart * 0.5), rng.normal(0.0, apart * 0.5), least + (1.0 - least) * rng.uniform(0.0, 1.0) ** 0.7) for _ in range(count - 1)]
        stems.sort(key=lambda s: s[1])
    for x, depth, share in stems:
        _one_fern(plant, rng, spec, x, depth * 2.0, share)
    return plant


def _one_fern(plant, rng, spec, x0, z0, share) -> None:
    high = spec["trunk"] * share * rng.uniform(0.9, 1.08)
    lean = spec.get("lean", 0.0) * rng.choice([-1.0, 1.0]) + rng.normal(0.0, spec.get("lean_by", 0.04))
    pieces = 24
    t = np.linspace(0.0, 1.0, pieces + 1)
    bend = rng.normal(0.0, spec.get("bend", 0.04))
    angle = lean * (1.0 - 0.6 * t) + bend * np.sin(np.pi * t)
    steps = np.stack([np.sin(angle), np.cos(angle)], axis=1) * (high / pieces)
    path = np.concatenate([[[x0, -0.03]], np.array([x0, -0.03]) + np.cumsum(steps[:-1], axis=0)])
    girth = spec["girth"] * (0.75 + 0.25 * share)
    half = girth * 0.5 * (1.0 + spec.get("swell", 0.6) * np.exp(-t / 0.08)) * (1.0 - 0.15 * t) * (1.0 + 0.12 * np.exp(-((1.0 - t) / 0.06)))
    na._stem(plant, rng, path, half, spec["bark"], z0, 0.0)
    dark, mid, light = (np.array(c, np.float64) for c in spec["bark"])
    lengths = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    # the trunk's skin: old frond bases, as scars (mamaku's hexagons), stubs standing out (whekī), and the
    # mat of brown root fibre thickening its foot
    stubs = spec.get("stubs", 0.0)
    scars = spec.get("scars", 0.0)
    for _ in range(int(lengths[-1] * (stubs + scars))):
        s = rng.uniform(0.0, lengths[-1])
        at = np.array([np.interp(s, lengths, path[:, 0]), np.interp(s, lengths, path[:, 1])])
        r = np.interp(s, lengths, half)
        off = rng.uniform(-0.85, 0.85)
        place = at + np.array([off * r, 0.0])
        tone = (dark * 0.6 + mid * 0.4) * (1.0 - 0.25 * off) * rng.uniform(0.8, 1.1)
        if rng.uniform() < stubs / max(stubs + scars, 1e-6):
            way = np.array([np.sign(off) * rng.uniform(0.3, 0.9), rng.uniform(0.4, 1.0)])
            long = r * rng.uniform(0.5, 1.1)
            plant.line(z0 + 0.01 + 1e-5 * s, [place, place + way * long], r * rng.uniform(0.18, 0.3), np.array(FERN_STUB[1]) * (1.0 - 0.3 * off) * rng.uniform(0.8, 1.1))
        else:
            plant.disc(z0 + 0.005, place, r * rng.uniform(0.12, 0.22) * (1.0 - abs(off) * 0.4), tone * 0.7, sides=6, squash=1.3)
    top = path[-1]
    heading = float(angle[-1])
    crown = spec["crown"]
    scale = 0.7 + 0.3 * share
    skirt = spec.get("skirt", 0)
    for n in range(int(skirt * (0.6 + 0.4 * share))):   # dead fronds hanging down round the trunk under the crown
        side = rng.choice([-1.0, 1.0])
        long = crown["long"] * rng.uniform(0.35, 0.6) * scale
        foot = top + np.array([side * half[-1] * 0.6, -rng.uniform(0.0, 0.3)])
        _frond(plant, rng, z0 + rng.uniform(-0.3, 0.3), foot, side * rng.uniform(2.75, 3.0), long, -side * rng.uniform(0.0, 0.15), FERN_DEAD, rng.uniform(0.2, 0.6),
               crown.get("pinnae", 22), shrivel=0.3)
    count = crown["fronds"]
    start = rng.uniform(0.0, 2.0 * np.pi)
    for n in range(count):
        around = start + n * 2.399963 + rng.normal(0.0, 0.3)
        age = (n + rng.uniform(0.0, 1.0)) / count
        tip_over = crown.get("spread", 1.5) * (0.45 + 0.55 * age ** 0.5) + rng.normal(0.0, 0.08)
        lean = np.arctan2(np.sin(tip_over) * np.cos(around), np.cos(tip_over)) + heading * 0.5
        seen = max(np.hypot(np.sin(tip_over) * np.cos(around), np.cos(tip_over)), 0.3)
        depth = np.sin(tip_over) * np.sin(around)
        lit = float(np.clip(0.5 + 0.25 * np.cos(tip_over) + 0.25 * depth + 0.15 * np.sin(lean) * np.sign(-SUN[0]) + rng.normal(0.0, 0.08), 0.05, 1.0))
        long = crown["long"] * scale * rng.uniform(0.8, 1.08) * seen
        droop = crown.get("droop", 1.0) * rng.uniform(0.7, 1.3) * (0.4 + 0.8 * age) * np.sign(lean if lean != 0 else 1.0)
        _frond(plant, rng, z0 + 0.2 + depth * crown["long"] * 0.4 + 1e-3 * n, top, lean, long, droop, crown["colours"], lit, crown.get("pinnae", 22),
               silver=crown.get("silver"), back=max(-depth, 0.0))
    for k in range(int(crown.get("korus", 0))):   # the curled crozier of a new frond, standing up in the middle
        _koru(plant, rng, z0 + 0.5 + 1e-3 * k, top + np.array([rng.normal(0.0, half[-1] * 0.6), 0.0]), crown["long"] * scale * rng.uniform(0.08, 0.16), crown.get("koru", crown["colours"]))


def _frond(plant, rng, z, foot, lean, long, droop, colours, lit, pinnae, silver=None, back=0.0, shrivel=0.0) -> None:
    """One twice-divided frond: a midrib that leaves `foot` at `lean` radians from upright and arches over by
    `droop` along its length; pinnae down both sides, longest a third of the way out and running down to the
    tip, each a little ladder of pinnules. A dead one (`shrivel`) hangs limp, its pinnae curled short."""
    pieces = 10
    t = np.linspace(0.0, 1.0, pieces + 1)
    angle = lean + droop * t ** 1.4
    steps = np.stack([np.sin(angle), np.cos(angle)], axis=1) * (long / pieces)
    spine = np.asarray(foot, np.float64) + np.concatenate([[[0.0, 0.0]], np.cumsum(steps[:-1], axis=0)])
    dark, mid, bright = (np.array(c, np.float64) for c in colours)
    fade = back * 0.22

    def tone(level):
        level = float(np.clip(level, 0.0, 1.0))
        c = dark + (mid - dark) * (level / 0.5) if level < 0.5 else mid + (bright - mid) * ((level - 0.5) / 0.5)
        return c * (1.0 - fade) + SKY * 0.5 * fade

    rib = np.array(FERN_STUB[1], np.float64) * (0.7 + 0.5 * lit)
    wide = max(0.012, long * 0.008)
    plant.line(z, spine[:4], wide * 1.5, rib)
    plant.line(z, spine[3:], wide, rib * 1.05)
    stalk = 0.12
    longest = long * (0.17 if not shrivel else 0.17 * (1.0 - shrivel))
    for k in range(pinnae):
        s = stalk + (1.0 - stalk) * (k + rng.uniform(0.0, 1.0)) / pinnae
        at = np.array([np.interp(s, t, spine[:, 0]), np.interp(s, t, spine[:, 1])])
        a = float(np.interp(s, t, angle))
        size = longest * (0.55 + 0.45 * np.sin(np.pi * min(s / 0.4, 1.0) * 0.5)) * (1.0 - 0.85 * max(s - 0.35, 0.0) / 0.65)
        for side in (-1.0, 1.0):
            b = a + side * rng.uniform(1.0, 1.35) * (1.0 - 0.3 * s)
            sag = 0.25 + 0.5 * shrivel   # pinnae bow down under their own weight
            way = np.array([np.sin(b), np.cos(b)]) * (1.0 - sag) + np.array([0.0, -1.0]) * sag
            way /= max(np.linalg.norm(way), 1e-9)
            upper = way[1] > np.cos(a) * 0.0 + np.sin(a) * 0.0 - 0.1
            show_silver = silver is not None and not upper and rng.uniform() < silver[1]
            level = lit * (1.0 if upper else 0.72) * rng.normal(1.0, 0.08) + (0.15 if upper else 0.0)
            colour = (np.array(_tone3(silver[0], level), np.float64) if show_silver else tone(level))
            end = at + way * size * rng.uniform(0.85, 1.1)
            zz = z + (2e-4 if upper else -2e-4) + 1e-6 * k
            plant.line(zz, [at, end], max(0.006, size * 0.04), colour * 0.8)
            # pinnules: short blades off both sides of the pinna, so it reads as lace
            count = max(3, int(size / 0.07))
            for j in range(count):
                u = (j + 0.5) / count
                p = at + (end - at) * u
                little = size * 0.28 * (1.0 - 0.7 * u)
                for side2 in (-1.0, 1.0):
                    c = float(np.arctan2(way[0], way[1])) + side2 * 1.1
                    blade(plant, zz + 1e-7 * j, p, c, little, 0.2, max(0.012, little * 0.4), colour * 0.85, colour * rng.uniform(0.98, 1.1), pieces=2)


def _tone3(colours, level):
    dark, mid, bright = (np.array(c, np.float64) for c in colours)
    level = float(np.clip(level, 0.0, 1.0))
    return dark + (mid - dark) * (level / 0.5) if level < 0.5 else mid + (bright - mid) * ((level - 0.5) / 0.5)


def _koru(plant, rng, z, foot, size, colours) -> None:
    """A koru: a new frond still tightly coiled, a stalk standing up and curling over into a spiral."""
    turns = np.linspace(0.0, 1.0, 22)
    stalk = np.array([[0.0, 0.0], [0.0, size * 1.6]])
    side = rng.choice([-1.0, 1.0])
    r = size * 0.55 * (1.0 - turns * 0.85)
    a = np.pi + turns * 2.0 * np.pi * 1.4
    coil = np.stack([side * (r * np.cos(a) + size * 0.55), size * 1.6 + r * np.sin(a)], axis=1)
    points = np.concatenate([stalk, coil]) + np.asarray(foot)
    tone = np.array(colours[1], np.float64)
    plant.line(z, points, max(0.02, size * 0.16), tone * 0.8)
    plant.line(z + 1e-5, points[: len(points) // 2] + np.array([-0.2, 0.2]) * size * 0.1, max(0.01, size * 0.06), np.array(colours[2], np.float64))


PAINTERS = {"oc_tree_broadleaf": {"grow": tree, "sway": 0.012, "lies": False},
            "oc_tree_fern": {"grow": tree_fern, "sway": 0.02, "lies": False}}


def _conifer(height, girth, bark, leaves, **more):
    return con.tree(height, girth, bark, leaves, **more)


def _plain(**settings) -> dict:
    return settings


# the cabbage tree: one stem to its first flowering, then forking again and again, each branch ending in a
# dense head of long narrow leaves, the dead ones hanging in a brown skirt under it
CABBAGE_BARK = {"colours": [(48, 44, 40), (96, 90, 82), (146, 140, 128)], "vary": 0.06}
CABBAGE_LEAF = [(40, 62, 34), (96, 128, 70), (172, 192, 120)]
CABBAGE_DEAD = [(96, 80, 54), (156, 136, 96), (204, 188, 146)]
CABBAGES = [
    {"trunk": 5.0, "thick": 0.24, "forks": 3, "split": (2, 3), "long": 2.0, "lift": (0.95, 1.3), "curl": 0.5, "taper": 0.78, "end": 0.85, "flare": 0.45, "shorten": 0.85, "flat": 0.7},
    {"trunk": 6.0, "thick": 0.3, "forks": 4, "split": (2, 3), "long": 1.6, "lift": (0.9, 1.25), "curl": 0.5, "taper": 0.78, "end": 0.86, "flare": 0.5, "shorten": 0.84, "flat": 0.8},
    # young, before its first flowering: one stem and one head
    {"trunk": 5.5, "thick": 0.15, "forks": 1, "split": (2, 2), "long": 1.6, "lift": (1.1, 1.35), "curl": 0.4, "taper": 0.8, "end": 0.88, "flare": 0.3, "lean": 0.05},
    {"trunk": 3.5, "thick": 0.26, "forks": 3, "split": (2, 4), "long": 2.2, "lift": (0.8, 1.2), "curl": 0.55, "taper": 0.76, "end": 0.86, "flare": 0.45, "shorten": 0.86, "lean": -0.04},
]

KINDS = {
    # ---- the northern podocarp-broadleaf forest ----
    # kauri: a vast clean grey column, scarcely tapering, under a broad, flat-topped, uneven crown of a few huge
    # limbs, high above the forest; the young trees ("rickers") narrow cones on a straight pole
    "kauri": ("oc_tree_broadleaf", "T", 4, each(leafy, dict(bark=KAURI_BARK, leaves=KAURI, outline="oc_kauri", clumps=7, cover=3.4, up=0.15, dense=1.4, gnarl=0.25, wave=0.004, lean=0.006,
                                                          pipe=2.2, step=0.009, flare=0.35, wood_light=0.6, crown={"clump": 0.12, "shell": 0.92, "flat": 0.4, "from": 1.0, "points": 2600}, dead=0.12, kill=2.4,
                                                          leaf={"shape": "lance", "long": 0.3, "wide": 0.1, "spread": 0.012}),
        dict(height=50, girth=3.0, wide=0.42, bole=0.62),
        dict(height=45, girth=2.6, wide=0.46, bole=0.58, skew=0.2, clumps=6),
        # a ricker: a straight pole with a narrow cone of foliage
        dict(height=18, girth=0.4, wide=0.15, bole=0.15, outline="cone", clumps=18, up=0.4, pipe=2.4, flare=0.2, dead=0.3, wood_light=0.45, crown={"clump": 0.07, "flat": 0.6}),
        dict(height=52, girth=3.4, wide=0.38, bole=0.66, skew=-0.2, dead=0.2))),
    # rimu: an emergent with a long clean trunk and an open, irregular crown of weeping branchlets in drooping
    # bronze-green tassels; young trees narrow, weeping from top to foot
    "rimu": ("conifer", "T", 4, _conifer(35, 1.2, RIMU_BARK, RIMU, bole=0.5, hold=0.8, taper=0.75, flare=(0.3, 0.03), lean=0.01, wave=0.008, stubs=[8, 0.2, 1.2],
                                         crown={"whorled": False, "profile": [(0.0, 0.7), (0.3, 1.0), (0.7, 0.85), (1.0, 0.25)], "wide": 0.16, "tier": 1.0, "per": 3.4, "ragged": 0.6, "gaps": 0.2,
                                                "rise": (0.0, -10.0, 20.0, 10.0), "unruly": 14.0, "limb": 0.028, "bend": 1.2, "leader": 0.0, "dead": 0.3},
                                         leaf={"inner": 0.25, "spread": 0.4, "sag": 0.3, "hang": 2.4, "habit": "weep", "fall": 1.0, "size": 0.8, "flat": 0.6, "long": 0.9, "wide": 0.035, "cover": 2.0, "twigs": True, "count": 56000, "contrast": 1.2},
                                         each=[{"height": 35},
                                               {"height": 40, "girth": 1.4, "bole": 0.55, "crown": {"wide": 0.14, "gaps": 0.3}, "leaf": {"colours": RIMU_BRONZE}},
                                               # a young rimu: narrow, weeping to the ground
                                               {"height": 14, "girth": 0.3, "bole": 0.05, "stubs": None, "crown": {"profile": [(0.0, 1.0), (0.3, 0.9), (1.0, 0.15)], "wide": 0.17, "gaps": 0.05, "tier": 0.5, "rise": (-10.0, -30.0, 25.0, 0.0), "leader": 0.6},
                                                "twigs": None, "leaf": {"hang": 1.0, "size": 0.45, "long": 0.5, "twigs": False}},
                                               {"height": 30, "girth": 1.0, "bole": 0.45, "lean": 0.03, "crown": {"wide": 0.18}}])),
    # kahikatea: the tallest tree in New Zealand, a long straight fluted trunk buttressed at the foot in the
    # swamp, and a narrow, dense, dark conical crown high up; often in close stands
    "kahikatea": ("conifer", "T", 4, _conifer(60, 1.3, KAHIKATEA_BARK, KAHIKATEA, bole=0.5, hold=0.75, taper=0.8, flare=(0.6, 0.03), flutes=7, lean=0.005, wave=0.005, stubs=[10, 0.2, 1.0],
                                              crown={"whorled": False, "profile": [(0.0, 0.8), (0.2, 1.0), (0.6, 0.7), (1.0, 0.08)], "wide": 0.085, "tier": 0.9, "per": 3.6, "ragged": 0.5, "gaps": 0.12,
                                                     "rise": (5.0, 15.0, 35.0, 45.0), "unruly": 12.0, "limb": 0.022, "bend": 1.2, "leader": 0.4, "dead": 0.4},
                                              leaf={"inner": 0.25, "spread": 0.4, "sag": 0.1, "hang": 0.4, "habit": "any", "size": 0.9, "flat": 0.7, "long": 0.4, "wide": 0.05, "cover": 2.2, "twigs": True, "count": 60000, "contrast": 1.15},
                                              each=[{"height": 60}, {"height": 52, "girth": 1.1, "crown": {"wide": 0.09}},
                                                    {"height": 45, "girth": 0.9, "bole": 0.4, "crown": {"wide": 0.1, "gaps": 0.08}},
                                                    {"height": 58, "girth": 1.4, "bole": 0.55, "lean": 0.015, "crown": {"wide": 0.08, "gaps": 0.18}}])),
    # tōtara: a massive trunk in stringy, furrowed red-brown bark and a rounded, dense, spreading crown of
    # short stiff brownish-green needles
    "totara": ("conifer", "T", 4, _conifer(30, 1.6, TOTARA_BARK, TOTARA, bole=0.35, hold=0.7, taper=0.7, flare=(0.4, 0.04), lean=0.02, wave=0.012, kinks=0.02, stubs=[6, 0.15, 1.2],
                                           crown={"whorled": False, "profile": [(0.0, 0.7), (0.3, 1.0), (0.7, 0.9), (1.0, 0.35)], "wide": 0.3, "tier": 0.8, "per": 3.8, "ragged": 0.6, "gaps": 0.12,
                                                  "rise": (10.0, 25.0, 40.0, 55.0), "unruly": 15.0, "limb": 0.035, "bend": 1.1, "leader": 0.0, "dead": 0.4},
                                           leaf={"inner": 0.3, "spread": 0.45, "sag": -0.05, "habit": "plume", "size": 1.0, "flat": 0.7, "long": 0.32, "wide": 0.05, "cover": 3.2, "twigs": True, "count": 64000, "contrast": 1.2},
                                           each=[{"height": 30}, {"height": 26, "girth": 1.4, "crown": {"wide": 0.3}, "lean": -0.03},
                                                 {"height": 34, "girth": 2.0, "bole": 0.42, "crown": {"wide": 0.24, "gaps": 0.2}},
                                                 {"height": 18, "girth": 0.7, "bole": 0.2, "crown": {"wide": 0.24, "profile": [(0.0, 0.9), (0.4, 1.0), (1.0, 0.25)]}}])),
    # mataī: a straight dark trunk whose bark flakes off in thick pieces, leaving reddish hammer-mark scars, and
    # a wide crown of small dark needles on stout spreading branches
    "matai": ("oc_tree_broadleaf", "T", 4, each(leafy, dict(bark=MATAI_BARK, leaves=MATAI, outline="eu_broad", clumps=9, cover=3.8, up=0.1, dense=1.6, gnarl=0.3, wave=0.02, lean=0.02,
                                                          pipe=2.4, flare=0.35, wood_light=0.45, crown={"clump": 0.13, "shell": 0.95, "flat": 0.5, "from": 0.95, "points": 2400}, dead=0.1,
                                                          leaf={"shape": "lance", "long": 0.22, "wide": 0.05, "spread": 0.012}),
        dict(height=25, girth=1.1, wide=0.34, bole=0.45),
        dict(height=22, girth=1.0, wide=0.38, bole=0.4, skew=0.2),
        dict(height=28, girth=1.3, wide=0.3, bole=0.5, skew=-0.15),
        dict(height=18, girth=0.7, wide=0.36, bole=0.35, tilt=0.03))),
    # miro: a straight trunk clear of branches for two thirds of its height and a small rounded crown of
    # feathery bright-green foliage
    "miro": ("oc_tree_broadleaf", "T", 3, each(leafy, dict(bark=MIRO_BARK, leaves=MIRO, outline="round", clumps=8, cover=3.4, up=0.15, dense=1.5, gnarl=0.3, wave=0.015, lean=0.015,
                                                         pipe=2.4, flare=0.3, wood_light=0.45, crown={"clump": 0.13, "shell": 0.95, "flat": 0.5, "from": 0.95, "points": 2200}, dead=0.1,
                                                         leaf=dict(FEATHER, long=0.3, wide=0.09)),
        dict(height=25, girth=0.9, wide=0.26, bole=0.45, outline="tall", clumps=11),
        dict(height=22, girth=0.8, wide=0.3, bole=0.42, skew=0.25, clumps=10),
        dict(height=27, girth=1.0, wide=0.24, bole=0.5, skew=-0.2, outline="tall", clumps=12))),
    # northern rātā: an emergent whose trunk is a fused, fluted lattice of the roots it once let down from a host
    # tree, a dense dark crown, and in early summer a cloud of crimson
    "northern_rata": ("oc_tree_broadleaf", "T", 4, each(leafy, dict(bark=RATA_BARK, leaves=RATA, outline="round", clumps=16, cover=4.6, up=0.15, dense=1.6, gnarl=0.35, wave=0.03, lean=0.03,
                                                                  pipe=2.5, flare=0.6, wood_light=0.45, crown={"clump": 0.1, "shell": 0.88, "flat": 0.55, "from": 0.9, "points": 2400}, dead=0.1,
                                                                  leaf={"shape": "oval", "long": 0.2, "wide": 0.1}),
        dict(height=25, girth=1.6, wide=0.36, bole=0.45, trunks=3, fan=True, stems_spread=0.008, splay=0.08),
        dict(height=28, girth=1.8, wide=0.34, bole=0.5, trunks=4, fan=True, stems_spread=0.01, splay=0.1, tufts=[120, 0.3, CRIMSON], leaf={"odd": [(0.12, CRIMSON, "sun")]}),
        dict(height=22, girth=1.4, wide=0.4, bole=0.42, trunks=2, fan=True, stems_spread=0.01, splay=0.1, skew=0.2, tufts=[60, 0.28, CRIMSON]),
        dict(height=26, girth=1.7, wide=0.35, bole=0.48, trunks=3, fan=True, stems_spread=0.008, splay=0.08, skew=-0.2, lianas=2))),
    # pōhutukawa: a gnarled, many-trunked, sprawling tree, leaning out over the cliff and the beach, wider than it
    # is tall, with tangles of rusty air roots hanging from its limbs; grey-green leaves felted white beneath,
    # and at Christmas a blaze of crimson
    "pohutukawa": ("oc_tree_broadleaf", "W", 4, each(leafy, dict(bark=POHUTUKAWA_BARK, root=POHUTUKAWA_ROOT, leaves=POHUTUKAWA, outline="na_spread", clumps=22, cover=5.0, up=0.05, dense=1.7, gnarl=0.4,
                                                               wave=0.08, lean=0.1, pipe=2.6, flare=0.4, wood_light=0.45, crown={"clump": 0.11, "shell": 0.85, "flat": 0.5, "from": 0.8, "points": 2600}, dead=0.08,
                                                               leaf={"shape": "oval", "long": 0.22, "wide": 0.12, "odd": [(0.06, (190, 196, 180), "any")]}),
        dict(height=18, girth=1.4, wide=0.75, bole=0.12, trunks=4, fan=True, stems_spread=0.03, splay=0.6, sag=0.4, clear=1.5, lift=0.1, drops=10, tilt=0.12),
        # in flower at Christmas
        dict(height=20, girth=1.6, wide=0.7, bole=0.14, trunks=3, fan=True, stems_spread=0.025, splay=0.5, sag=0.35, clear=2.0, lift=0.08, drops=8, tufts=[260, 0.3, CRIMSON],
             leaf={"odd": [(0.3, CRIMSON, "sun"), (0.08, (150, 20, 30), "any")]}),
        dict(height=14, girth=1.0, wide=0.85, bole=0.1, trunks=5, fan=True, stems_spread=0.04, splay=0.7, sag=0.5, clear=1.0, lift=0.12, drops=6, tilt=-0.18, skew=-0.3),
        dict(height=17, girth=1.3, wide=0.78, bole=0.12, trunks=3, fan=True, stems_spread=0.03, splay=0.55, sag=0.4, clear=1.6, lift=0.1, drops=12, tilt=0.2, skew=0.35, tufts=[140, 0.28, CRIMSON]))),
    # tawa: the dominant canopy tree of the central lowland forest: a straight dark trunk and a high, rather open
    # crown of narrow, hanging, willow-like leaves, pale yellow-green
    "tawa": ("oc_tree_broadleaf", "T", 4, each(leafy, dict(bark=TAWA_BARK, leaves=TAWA, outline="eu_tall_dome", clumps=14, cover=3.6, up=0.25, dense=1.3, gnarl=0.3, wave=0.02, lean=0.02,
                                                         pipe=2.4, flare=0.3, wood_light=0.5, crown={"clump": 0.11, "shell": 0.85, "flat": 0.6, "from": 0.95, "points": 2200}, dead=0.1,
                                                         leaf={"shape": "lance", "long": 0.3, "wide": 0.06, "habit": "hang", "spread": 0.015}),
        dict(height=30, girth=1.1, wide=0.3, bole=0.45),
        dict(height=26, girth=0.9, wide=0.32, bole=0.4, skew=0.2, trunks=2, fan=True, stems_spread=0.01, splay=0.15),
        dict(height=32, girth=1.2, wide=0.27, bole=0.5, skew=-0.2),
        dict(height=22, girth=0.7, wide=0.33, bole=0.38, tilt=0.04))),
    # kāmahi: a narrowly domed crown of dark glossy leaves on a pale grey trunk, often several; in spring the crown
    # frosted with creamy-pink flower spikes
    "kamahi": ("oc_tree_broadleaf", "T", 4, each(leafy, dict(bark=KAMAHI_BARK, leaves=KAMAHI, outline="eu_tall_dome", clumps=14, cover=4.6, up=0.25, dense=1.6, gnarl=0.3, wave=0.03, lean=0.03,
                                                           pipe=2.4, flare=0.35, wood_light=0.45, crown={"clump": 0.1, "shell": 0.85, "flat": 0.6, "from": 0.95, "points": 2200}, dead=0.08,
                                                           leaf={"shape": "oval", "long": 0.2, "wide": 0.1}),
        dict(height=25, girth=1.0, wide=0.26, bole=0.35),
        dict(height=22, girth=0.9, wide=0.28, bole=0.3, trunks=2, fan=True, stems_spread=0.015, splay=0.2, leaf={"odd": [(0.25, (236, 220, 200), "sun"), (0.06, (200, 130, 130), "any")]}),
        dict(height=18, girth=0.7, wide=0.3, bole=0.3, trunks=3, fan=True, stems_spread=0.02, splay=0.25, skew=0.2),
        dict(height=26, girth=1.1, wide=0.24, bole=0.4, skew=-0.2, leaf={"odd": [(0.15, (120, 40, 36), "any")]}))),
    # pūriri: a short stout trunk and a broad, dense, glossy crown, pink flowers and red berries all year
    "puriri": ("oc_tree_broadleaf", "W", 3, each(leafy, dict(bark=PURIRI_BARK, leaves=PURIRI, outline="round", clumps=18, cover=5.2, up=0.1, dense=1.8, gnarl=0.35, wave=0.05, lean=0.05,
                                                           pipe=2.5, flare=0.4, wood_light=0.45, crown={"clump": 0.12, "shell": 0.85, "flat": 0.6, "from": 0.85, "points": 2400}, dead=0.06,
                                                           leaf={"shape": "jp_hand", "long": 0.3, "wide": 0.3, "odd": [(0.03, (214, 90, 130), "sun"), (0.015, (190, 30, 40), "any")]}),
        dict(height=20, girth=1.3, wide=0.5, bole=0.2, trunks=2, fan=True, stems_spread=0.015, splay=0.3),
        dict(height=17, girth=1.1, wide=0.55, bole=0.18, skew=0.2, sag=0.3, clear=2.0, lift=0.1),
        dict(height=22, girth=1.5, wide=0.46, bole=0.24, skew=-0.15))),
    # cabbage tree (tī kōuka): see CABBAGES; the classic New Zealand silhouette of the farm, swamp and roadside
    "cabbage_tree": ("af_succ_forked", "M", 4, {"shapes": CABBAGES, "bark": CABBAGE_BARK, "thatch": [CABBAGE_DEAD, 0.5, 3.0, 1],
                                                "head": {"kind": "sword", "leaves": 160, "long": 1.0, "wide": 0.04, "colours": CABBAGE_LEAF, "dead": CABBAGE_DEAD, "spread": 2.0}}),
    # nīkau: a slim ringed green-grey trunk, a bulging glossy crownshaft, and a stiff shuttlecock of short fronds
    # held up and out, never drooping far
    "nikau": ("sa_palm_palm", "T", 4, na.each(_plain, dict(girth=0.26, taper=0.9, bark=[(70, 84, 70), (128, 142, 124), (178, 190, 172)], rings=0.12, lean_by=0.02, wave=0.015,
                                                           shaft=[1.1, 0.42, [(40, 74, 38), (92, 140, 70), (162, 196, 120)]],
                                                           crown={"kind": "feather", "fronds": 12, "long": 3.0, "spread": 1.05, "fall": 0.9, "droop": 0.45, "colours": [(18, 50, 22), (54, 106, 44), (132, 178, 86)],
                                                                  "pairs": 44, "leaflet": 0.7, "hang": 0.12, "wide": 0.05, "ruffle": 0.25, "rib": (150, 166, 100), "stalk": 0.05}),
        dict(trunk=10),
        dict(trunk=12, lean=0.04),
        dict(trunk=6, girth=0.28),
        dict(trunk=8.5, lean=-0.03, bunches=[2, 0.8, [(120, 30, 40), (190, 60, 70), (230, 120, 130)], 0.025]))),
    # ---- the tree ferns ----
    # mamaku: the tallest tree fern, a black trunk patterned with the hexagonal scars of old fronds, a huge
    # umbrella of arching fronds 5-6 m long, korus like black-scaled shepherd's crooks; no skirt of dead fronds
    "mamaku": ("oc_tree_fern", "T", 4, na.each(_plain, dict(girth=0.32, bark=FERN_BLACK, scars=12.0, stubs=0.0, skirt=0, lean_by=0.04,
                                                            crown={"fronds": 16, "long": 5.6, "spread": 1.65, "droop": 1.5, "pinnae": 26, "colours": MAMAKU, "korus": 2, "koru": FERN_BLACK}),
        dict(trunk=14),
        dict(trunk=11, lean=0.06),
        dict(trunk=16, girth=0.36),
        dict(trunk=7, crown={"fronds": 14}))),
    # ponga (silver fern): a slender brown trunk, often skirted with a few hanging dead fronds, and a flat
    # spreading crown of fronds dark green above and silver-white beneath
    "ponga": ("oc_tree_fern", "T", 4, na.each(_plain, dict(girth=0.22, bark=FERN_BROWN, scars=6.0, stubs=2.0, skirt=4, lean_by=0.05, bend=0.06,
                                                           crown={"fronds": 18, "long": 3.2, "spread": 1.55, "droop": 0.9, "pinnae": 22, "colours": PONGA, "silver": [PONGA_SILVER, 0.6], "korus": 1}),
        dict(trunk=7.5),
        dict(trunk=5.5, lean=0.07, skirt=7),
        dict(trunk=8.5, skirt=2),
        dict(trunk=3.5, girth=0.2, skirt=5, crown={"fronds": 14}))),
    # whekī: a slender trunk bristling with the stubs of old frond bases, a thick skirt of dead fronds hanging
    # under a spreading crown of harsh dark fronds; colonies of several trunks from one spreading rootstock
    "wheki": ("oc_tree_fern", "M", 4, na.each(_plain, dict(girth=0.18, bark=FERN_BROWN, scars=2.0, stubs=14.0, skirt=10, lean_by=0.06, bend=0.06,
                                                           crown={"fronds": 14, "long": 2.6, "spread": 1.6, "droop": 0.8, "pinnae": 20, "colours": WHEKI, "korus": 1}),
        dict(trunk=4.5, clump=[3, 1.6, 0.4]),
        dict(trunk=5.5),
        dict(trunk=4.0, clump=[5, 2.4, 0.3]),
        dict(trunk=3.0, clump=[2, 1.0, 0.5], skirt=14))),
    # ---- the beech forests ----
    # red beech: the largest beech, a tall dark furrowed trunk, buttressed a little, and a big, dense, layered
    # crown of small bright leaves, some turning red
    "red_beech": ("oc_tree_broadleaf", "T", 4, each(leafy, dict(bark=RED_BEECH_BARK, leaves=RED_BEECH, outline="na_flat", clumps=36, cover=5.5, up=0.0, dense=1.6, gnarl=0.2, wave=0.02, lean=0.02,
                                                              pipe=2.8, step=0.011, flare=0.45, wood_light=0.42, crown={"clump": 0.06, "shell": 0.9, "flat": 0.2, "points": 3200}, dead=0.12,
                                                              leaf={"shape": "sa_feather", "long": 0.4, "wide": 0.12, "habit": "out", "spread": 0.008, "odd": [(0.04, (170, 60, 36), "any")]}),
        dict(height=30, girth=1.6, wide=0.34, bole=0.38),
        dict(height=33, girth=1.9, wide=0.32, bole=0.42, skew=0.2),
        dict(height=26, girth=1.3, wide=0.36, bole=0.34, outline="round", tilt=0.03, leaf={"odd": [(0.18, (176, 56, 34), "any")]}),
        dict(height=28, girth=1.5, wide=0.33, bole=0.4, skew=-0.2, clumps=28))),
    # silver beech: a pale grey-white trunk, mossy, under a dense, dark, rounded crown of tiny round leaves
    "silver_beech": ("oc_tree_broadleaf", "T", 4, each(leafy, dict(bark=SILVER_BEECH_BARK, leaves=SILVER_BEECH, outline="round", clumps=30, cover=6.0, up=0.05, dense=1.8, gnarl=0.22, wave=0.03, lean=0.03,
                                                                 pipe=2.7, step=0.011, flare=0.4, wood_light=0.45, crown={"clump": 0.07, "shell": 0.9, "flat": 0.35, "points": 3000}, dead=0.1,
                                                                 leaf={"shape": "sa_feather", "long": 0.32, "wide": 0.11, "habit": "out", "spread": 0.008}),
        dict(height=25, girth=1.2, wide=0.36, bole=0.35),
        dict(height=22, girth=1.1, wide=0.4, bole=0.3, skew=0.2, tilt=0.03),
        dict(height=27, girth=1.4, wide=0.33, bole=0.4, skew=-0.2),
        dict(height=16, girth=0.6, wide=0.38, bole=0.28, trunks=2, fan=True, stems_spread=0.015, splay=0.25))),
    # black beech: dry eastern forest; trunk and limbs black with sooty mould, a lighter, greyer, airier crown
    "black_beech": ("oc_tree_broadleaf", "T", 4, each(leafy, dict(bark=BLACK_BEECH_BARK, leaves=BLACK_BEECH, outline="round", clumps=24, cover=4.2, up=0.05, dense=1.4, gnarl=0.3, wave=0.04, lean=0.04,
                                                                pipe=2.6, step=0.012, flare=0.35, wood_light=0.4, crown={"clump": 0.08, "shell": 0.88, "flat": 0.35, "points": 2600}, dead=0.15,
                                                                leaf={"shape": "sa_feather", "long": 0.3, "wide": 0.09, "habit": "out", "spread": 0.01}),
        dict(height=25, girth=1.0, wide=0.36, bole=0.35),
        dict(height=20, girth=0.9, wide=0.4, bole=0.3, trunks=2, fan=True, stems_spread=0.015, splay=0.25, skew=0.2),
        dict(height=22, girth=1.0, wide=0.38, bole=0.32, tilt=0.05, skew=-0.2, dead=0.25),
        dict(height=14, girth=0.5, wide=0.42, bole=0.25, trunks=3, fan=True, stems_spread=0.02, splay=0.35))),
    # hard beech: a tall straight grey trunk and a dense, rather dull, layered crown
    "hard_beech": ("oc_tree_broadleaf", "T", 3, each(leafy, dict(bark=HARD_BEECH_BARK, leaves=HARD_BEECH, outline="na_flat", clumps=32, cover=5.4, up=0.05, dense=1.6, gnarl=0.2, wave=0.02, lean=0.02,
                                                               pipe=2.8, step=0.011, flare=0.45, wood_light=0.45, crown={"clump": 0.065, "shell": 0.9, "flat": 0.25, "points": 3000}, dead=0.1,
                                                               leaf={"shape": "sa_feather", "long": 0.4, "wide": 0.13, "habit": "out", "spread": 0.008}),
        dict(height=30, girth=1.5, wide=0.32, bole=0.42),
        dict(height=26, girth=1.3, wide=0.35, bole=0.38, skew=0.2, outline="round"),
        dict(height=32, girth=1.7, wide=0.3, bole=0.45, skew=-0.2))),
    # mountain beech: the smallest beech, dense and dark, forming the treeline in the eastern ranges; at the
    # limit a low wind-shorn krummholz
    "mountain_beech": ("oc_tree_broadleaf", "M", 5, each(leafy, dict(bark=MOUNTAIN_BEECH_BARK, leaves=MOUNTAIN_BEECH, outline="round", clumps=20, cover=5.0, up=0.05, dense=1.6, gnarl=0.3, wave=0.05, lean=0.05,
                                                                   pipe=2.6, flare=0.35, wood_light=0.45, crown={"clump": 0.09, "shell": 0.88, "flat": 0.4, "points": 2400}, dead=0.18,
                                                                   leaf={"shape": "sa_feather", "long": 0.18, "wide": 0.07, "habit": "out", "spread": 0.01}),
        dict(height=15, girth=0.6, wide=0.36, bole=0.3),
        dict(height=12, girth=0.5, wide=0.4, bole=0.28, trunks=2, fan=True, stems_spread=0.015, splay=0.25, tilt=0.05),
        dict(height=8, girth=0.35, wide=0.42, bole=0.25, trunks=3, fan=True, stems_spread=0.03, splay=0.4, gnarl=0.4, skew=0.2),
        # krummholz at the treeline: stems crawling to leeward, the crown shorn flat
        dict(height=2.5, girth=0.2, wide=1.1, bole=0.15, trunks=5, fan=True, stems_spread=0.15, splay=0.7, flag=0.5, gnarl=0.4, wave=0.2, up=-0.1, outline="dome",
             crown={"from": 0.4, "clump": 0.14, "flat": 0.35}, cover=5.0, leaf={"long": 0.08, "wide": 0.05}),
        dict(height=4.5, girth=0.25, wide=0.6, bole=0.2, trunks=4, fan=True, stems_spread=0.08, splay=0.55, flag=0.3, gnarl=0.45, wave=0.15, dead=0.3))),
    # ---- farmland ----
    # kānuka: the seral tree of retired pasture, in close stands: several slender, crooked, leaning trunks in
    # shaggy peeling bark, a light, airy, grey-green crown of tiny leaves, snowy with small white flowers in summer
    "kanuka": ("oc_tree_broadleaf", "T", 4, each(leafy, dict(bark=KANUKA_BARK, leaves=KANUKA, outline="round", clumps=14, cover=3.0, up=0.2, dense=1.1, gnarl=0.4, wave=0.08, lean=0.08,
                                                           pipe=2.3, flare=0.2, twig=0.005, wood_light=0.55, crown={"clump": 0.1, "shell": 0.85, "flat": 0.55, "from": 0.9, "points": 2000}, dead=0.25,
                                                           peel=[KANUKA_PEEL, 40.0], leaf={"shape": "lance", "long": 0.12, "wide": 0.035, "spread": 0.015}),
        dict(height=16, girth=0.4, wide=0.2, bole=0.45, trunks=3, fan=True, stems_spread=0.015, splay=0.25),
        dict(height=18, girth=0.5, wide=0.17, bole=0.5, trunks=2, fan=True, stems_spread=0.01, splay=0.18, leaf={"odd": [(0.25, (244, 242, 232), "sun")]}),
        dict(height=12, girth=0.3, wide=0.24, bole=0.4, trunks=4, fan=True, stems_spread=0.02, splay=0.3, tilt=0.08),
        dict(height=20, girth=0.55, wide=0.16, bole=0.55, skew=0.2, tilt=-0.05, leaf={"odd": [(0.15, (244, 242, 232), "sun")]}))),
    # radiata pine, wild: shelterbelt, wilding and forgotten-corner trees at their full 40-60 m, heavy limbs, a
    # dark, dense, uneven crown, flat-topped and broken when old (never the plantation's even poles)
    "radiata_pine": ("conifer", "T", 4, _conifer(50, 1.5, RADIATA_BARK, RADIATA, bole=0.3, hold=0.75, taper=0.8, flare=(0.3, 0.03), lean=0.015, wave=0.012, kinks=0.02, stubs=[10, 0.1, 1.4],
                                                 crown={"whorled": True, "profile": [(0.0, 0.8), (0.3, 1.0), (0.7, 1.0), (0.9, 0.8), (1.0, 0.5)], "wide": 0.26, "tier": 1.6, "per": 4.0, "ragged": 0.75, "gaps": 0.3,
                                                        "rise": (15.0, 35.0, 45.0, 65.0), "unruly": 14.0, "limb": 0.03, "bend": 1.2, "leader": 0.0, "dead": 1.2},
                                                 leaf={"inner": 0.3, "spread": 0.42, "sag": -0.1, "habit": "plume", "size": 1.1, "flat": 0.75, "long": 0.5, "wide": 0.06, "cover": 2.6, "twigs": True, "count": 64000, "contrast": 1.2},
                                                 each=[{"height": 50}, {"height": 44, "girth": 1.3, "crown": {"wide": 0.3}, "lean": 0.04},
                                                       {"height": 56, "girth": 1.8, "bole": 0.4, "crown": {"wide": 0.22, "profile": [(0.0, 0.8), (0.3, 1.0), (0.8, 1.0), (1.0, 0.7)]}},
                                                       # a shelterbelt tree, branched to low down on its open side
                                                       {"height": 36, "girth": 1.4, "bole": 0.1, "crown": {"wide": 0.34, "dead": 0.3, "gaps": 0.35, "profile": [(0.0, 1.0), (0.4, 1.0), (0.8, 0.85), (1.0, 0.5)]}}])),
    # ---- New Guinea's lowland forest ----
    # binuang (Octomeles): the emergent of the alluvial plains, a pale grey buttressed column far above the
    # 45 m canopy and a spreading, rather open crown of big heart-shaped leaves
    "binuang": ("oc_tree_broadleaf", "T", 4, each(leafy, dict(bark=OCTOMELES_BARK, leaves=OCTOMELES, outline="sa_cap", clumps=9, cover=4.0, up=0.15, dense=1.5, gnarl=0.3, wave=0.008, lean=0.008,
                                                            pipe=2.6, step=0.009, flare=0.6, wood_light=0.55, crown={"clump": 0.085, "shell": 0.95, "flat": 0.6, "points": 3000, "from": 0.98}, dead=0.06, kill=2.4,
                                                            leaf={"shape": "as_heart", "long": 0.5, "wide": 0.36}),
        dict(height=60, girth=2.4, wide=0.3, bole=0.7, buttress=[5.0, 4.5, 6], lianas=1),
        dict(height=55, girth=2.0, wide=0.32, bole=0.68, buttress=[4.5, 4.0, 5], lianas=2, skew=0.2),
        dict(height=50, girth=1.8, wide=0.3, bole=0.64, buttress=[4.0, 3.5, 6], skew=-0.2),
        dict(height=62, girth=2.6, wide=0.28, bole=0.72, buttress=[5.5, 5.0, 7], lianas=1, dead=0.15))),
    # taun (Pometia): often the commonest tree of the lowland forest: a buttressed trunk and a dense crown of big
    # pinnate leaves, the young flushes hanging red
    "taun": ("oc_tree_broadleaf", "T", 4, each(leafy, dict(bark=POMETIA_BARK, leaves=POMETIA, outline="eu_broad", clumps=10, cover=4.2, up=0.15, dense=1.7, gnarl=0.3, wave=0.015, lean=0.015,
                                                         pipe=2.5, step=0.01, flare=0.5, wood_light=0.5, crown={"clump": 0.1, "shell": 0.9, "flat": 0.55, "points": 2600, "from": 0.95}, dead=0.06,
                                                         leaf={"shape": "lance", "long": 0.45, "wide": 0.14, "habit": "hang", "odd": [(0.05, POMETIA_FLUSH, "sun")]}),
        dict(height=40, girth=1.4, wide=0.24, bole=0.5, buttress=[3.0, 2.5, 5]),
        dict(height=36, girth=1.2, wide=0.26, bole=0.48, buttress=[2.6, 2.2, 5], skew=0.2, leaf={"odd": [(0.25, POMETIA_FLUSH, "sun"), (0.08, (140, 50, 40), "any")]}),
        dict(height=44, girth=1.6, wide=0.22, bole=0.55, buttress=[3.4, 2.8, 6], lianas=2, skew=-0.2),
        dict(height=30, girth=1.0, wide=0.27, bole=0.45, buttress=[2.2, 1.8, 4]))),
    # kwila (Intsia, Fiji's vesi): coastal and lowland forest and behind the mangroves; a short, steeply and roundly
    # buttressed trunk and a dense, spreading, dark glossy crown
    "kwila": ("oc_tree_broadleaf", "T", 4, each(leafy, dict(bark=INTSIA_BARK, leaves=INTSIA, outline="eu_broad", clumps=14, cover=5.0, up=0.1, dense=1.7, gnarl=0.3, wave=0.02, lean=0.02,
                                                          pipe=2.5, step=0.01, flare=0.5, wood_light=0.5, crown={"clump": 0.1, "shell": 0.9, "flat": 0.55, "points": 2600, "from": 0.95}, dead=0.08,
                                                          leaf={"shape": "oval", "long": 0.36, "wide": 0.2}),
        dict(height=35, girth=1.5, wide=0.3, bole=0.4, buttress=[4.0, 2.4, 6]),
        dict(height=30, girth=1.3, wide=0.33, bole=0.36, buttress=[3.5, 2.0, 5], skew=0.2),
        dict(height=38, girth=1.7, wide=0.28, bole=0.45, buttress=[4.0, 2.6, 7], lianas=2),
        dict(height=26, girth=1.1, wide=0.36, bole=0.34, buttress=[3.0, 1.8, 5], tilt=0.04))),
    # ---- the New Guinea highlands ----
    # klinki pine: the world's tallest araucaria, a tall straight column, a crown of symmetrical whorls of
    # upturned branches each ending in a tuft, flat-topped when old, high over the montane forest
    "klinki": ("sa_tree_whorled", "T", 4, each(_plain, dict(girth=1.6, bark=[(70, 54, 46), (130, 106, 92), (182, 160, 142)], leaves=[(14, 40, 24), (44, 86, 48), (110, 150, 92)], bole=0.62,
                                                            rope=[0.14, 0.45], tuft=[1.6, 0.32], stubs=[10, 0.3, 1.4],
                                                            crown={"profile": [(0.0, 1.0), (0.5, 0.85), (1.0, 0.45)], "wide": 0.14, "tier": 2.0, "per": 5, "rise": (20.0, 60.0, 45.0, 75.0), "bend": 1.4, "gaps": 0.25, "plate": 0.98}),
        dict(height=60),
        dict(height=66, girth=1.8, bole=0.66),
        # a younger tree: the whorls still a tall narrow spire
        dict(height=35, girth=0.9, bole=0.3, tuft=[1.2, 0.5], crown={"profile": [(0.0, 1.0), (0.5, 0.7), (1.0, 0.15)], "wide": 0.14, "tier": 1.3, "per": 5, "rise": (5.0, 40.0, 40.0, 70.0), "bend": 1.4, "gaps": 0.1}),
        dict(height=55, girth=1.5, bole=0.58, lean=0.01))),
    # Castanopsis acuminatissima: the oak-family tree of the lower montane forest, often in almost pure stands: a
    # straight grey trunk and a big, dense, dark rounded crown, cream with catkins in flower
    "castanopsis": ("oc_tree_broadleaf", "T", 4, each(leafy, dict(bark=CASTANOPSIS_BARK, leaves=CASTANOPSIS, outline="eu_broad", clumps=18, cover=5.4, up=0.15, dense=1.8, gnarl=0.3, wave=0.02, lean=0.02,
                                                                pipe=2.5, step=0.011, flare=0.45, wood_light=0.45, crown={"clump": 0.09, "shell": 0.88, "flat": 0.55, "points": 2600, "from": 0.95}, dead=0.08,
                                                                leaf={"shape": "lance", "long": 0.3, "wide": 0.1}),
        dict(height=40, girth=1.5, wide=0.26, bole=0.45),
        dict(height=34, girth=1.3, wide=0.3, bole=0.4, skew=0.2, leaf={"odd": [(0.25, CASTANOPSIS_FLOWER, "sun")]}),
        dict(height=38, girth=1.5, wide=0.27, bole=0.48, skew=-0.2, lianas=1),
        dict(height=28, girth=1.0, wide=0.3, bole=0.38, tilt=0.03))),
    # ---- mangroves ----
    # Rhizophora: the seaward fringe, a tangle of arching stilt roots under a dense, glossy, rounded crown, roots
    # let down from the limbs too
    "rhizophora": ("oc_tree_broadleaf", "W", 4, each(leafy, dict(bark=RHIZO_BARK, leaves=RHIZO, root=RHIZO_ROOT, outline="dome", clumps=18, cover=6.0, up=0.1, dense=1.8, gnarl=0.25, wave=0.04, lean=0.05,
                                                               flare=0.0, wood_light=0.5, crown={"clump": 0.11, "shell": 0.8, "from": 1.0}, dead=0.04,
                                                               leaf={"shape": "oval", "long": 0.2, "wide": 0.1, "odd": [(0.02, (214, 196, 60), "any")]}),
        dict(height=15, girth=0.5, wide=0.5, bole=0.35, props=[18, 0.3, 0.3], drops=8),
        dict(height=12, girth=0.4, wide=0.55, bole=0.33, trunks=2, stems_spread=0.04, splay=0.2, props=[18, 0.35, 0.34], drops=10),
        dict(height=10, girth=0.3, wide=0.62, bole=0.36, props=[16, 0.4, 0.4], drops=6, tilt=0.06),
        dict(height=17, girth=0.6, wide=0.45, bole=0.38, props=[20, 0.28, 0.26], drops=10, skew=0.2))),
    # Bruguiera: the mid zone, a straight buttressed trunk over a field of knee roots, a narrow dark crown, the
    # red flowers and long cigar-shaped seedlings hanging under it
    "bruguiera": ("oc_tree_broadleaf", "T", 4, each(leafy, dict(bark=BRUGUIERA_BARK, leaves=BRUGUIERA, outline="eu_tall_dome", clumps=9, cover=5.0, up=0.2, dense=1.7, gnarl=0.3, wave=0.03, lean=0.03,
                                                              flare=0.3, wood_light=0.45, crown={"clump": 0.11, "shell": 0.85, "flat": 0.6, "from": 0.95, "points": 2200}, dead=0.06,
                                                              leaf={"shape": "oval", "long": 0.22, "wide": 0.1, "odd": [(0.03, (190, 50, 40), "any")]}),
        dict(height=15, girth=0.55, wide=0.28, bole=0.4, buttress=[1.2, 1.0, 5], knees=[70, 4.0, 0.7]),
        dict(height=13, girth=0.5, wide=0.3, bole=0.38, buttress=[1.0, 0.9, 4], knees=[60, 3.5, 0.6], skew=0.2),
        dict(height=17, girth=0.6, wide=0.26, bole=0.42, buttress=[1.4, 1.1, 5], knees=[80, 4.5, 0.75], skew=-0.2),
        dict(height=9, girth=0.35, wide=0.32, bole=0.35, buttress=[0.8, 0.7, 4], knees=[50, 3.0, 0.5], tilt=0.05))),
    # Sonneratia: the pioneer on new mud, a spreading, rather open, weeping grey-green crown over a field of
    # stout conical breathing roots
    "sonneratia": ("oc_tree_broadleaf", "W", 4, each(leafy, dict(bark=SONNERATIA_BARK, leaves=SONNERATIA, outline="na_spread", clumps=18, cover=4.0, up=0.05, dense=1.4, gnarl=0.35, wave=0.06, lean=0.06,
                                                               flare=0.3, wood_light=0.5, crown={"clump": 0.11, "shell": 0.85, "flat": 0.55, "from": 0.85, "points": 2400}, dead=0.1,
                                                               peg_colours=[(70, 62, 52), (128, 116, 100), (176, 166, 148)], weep=[0.4, 0.06, 0.3],
                                                               leaf={"shape": "oval", "long": 0.2, "wide": 0.14}),
        dict(height=20, girth=0.9, wide=0.5, bole=0.28, pegs=[160, 6.0, 0.9]),
        dict(height=16, girth=0.75, wide=0.55, bole=0.25, trunks=2, fan=True, stems_spread=0.02, splay=0.3, pegs=[140, 5.0, 0.8], skew=0.2),
        dict(height=12, girth=0.55, wide=0.6, bole=0.22, pegs=[120, 4.5, 0.7], tilt=0.08),
        dict(height=22, girth=1.0, wide=0.46, bole=0.3, pegs=[180, 6.5, 1.0], skew=-0.2))),
    # Avicennia: the landward edge and the salt flats, often many-stemmed and irregular, pale grey bark, a grey-
    # green crown, a carpet of thin pencil roots in the mud round it
    "avicennia": ("oc_tree_broadleaf", "W", 4, each(leafy, dict(bark=AVICENNIA_BARK, leaves=AVICENNIA, outline="round", clumps=14, cover=4.0, up=0.1, dense=1.4, gnarl=0.4, wave=0.08, lean=0.08,
                                                              flare=0.2, wood_light=0.5, crown={"clump": 0.12, "shell": 0.85, "flat": 0.55, "from": 0.85, "points": 2000}, dead=0.15,
                                                              leaf={"shape": "lance", "long": 0.14, "wide": 0.05}),
        dict(height=10, girth=0.4, wide=0.45, bole=0.25, trunks=3, fan=True, stems_spread=0.03, splay=0.4, pegs=[320, 5.0, 0.3]),
        dict(height=7, girth=0.3, wide=0.55, bole=0.2, trunks=4, fan=True, stems_spread=0.05, splay=0.5, pegs=[260, 4.0, 0.25], skew=0.2),
        dict(height=4, girth=0.18, wide=0.65, bole=0.18, trunks=5, fan=True, stems_spread=0.08, splay=0.55, pegs=[200, 3.0, 0.2]),
        dict(height=12, girth=0.5, wide=0.4, bole=0.3, trunks=2, fan=True, stems_spread=0.02, splay=0.3, pegs=[340, 5.5, 0.3], tilt=0.06))),
    # sago palm: whole freshwater swamp forests of it: a clump of stout trunks, the young ones low, each with a
    # great crown of long, rather upright, arching fronds; an old trunk crowned once by a huge branched flower
    # head before it dies
    "sago_palm": ("sa_palm_palm", "T", 4, na.each(_plain, dict(girth=0.55, taper=0.9, bark=[(58, 50, 42), (110, 98, 84), (160, 148, 130)], rings=0.0, lean_by=0.04, wave=0.02, splay=0.08,
                                                               boots=0.35, boot_colours=[(70, 60, 44), (124, 110, 84), (172, 160, 130)],
                                                               crown={"kind": "feather", "fronds": 20, "long": 7.5, "spread": 1.6, "fall": 0.8, "droop": 0.9, "colours": [(20, 48, 22), (58, 102, 44), (136, 172, 86)],
                                                                      "pairs": 70, "leaflet": 1.2, "hang": 0.4, "wide": 0.07, "ruffle": 0.5, "rib": (120, 128, 76), "skirt": [3, na.FROND_DEAD]}),
        dict(trunk=9, clump=[4, 3.0, 0.15]),
        dict(trunk=11, clump=[6, 4.0, 0.12]),
        dict(trunk=7, clump=[3, 2.2, 0.2], crown={"long": 6.0}),
        dict(trunk=12, clump=[5, 3.5, 0.1]))),
    # ---- the strand ----
    # Barringtonia asiatica (fish-poison tree): a short trunk and a broad crown of huge glossy leaves clustered
    # at the branch ends, white-and-pink shaving-brush flowers and big four-sided fruits
    "barringtonia": ("oc_tree_broadleaf", "W", 4, each(leafy, dict(bark=BARRINGTONIA_BARK, leaves=BARRINGTONIA, outline="round", clumps=16, cover=4.4, up=0.1, dense=1.7, gnarl=0.35, wave=0.05, lean=0.06,
                                                                 pipe=2.5, flare=0.35, wood_light=0.45, crown={"clump": 0.12, "shell": 0.92, "flat": 0.6, "from": 0.85, "points": 2200}, dead=0.05,
                                                                 leaf={"shape": "oval", "long": 0.6, "wide": 0.28, "odd": [(0.01, (240, 230, 236), "sun")]}),
        dict(height=20, girth=1.1, wide=0.45, bole=0.25),
        dict(height=16, girth=0.9, wide=0.5, bole=0.2, trunks=2, fan=True, stems_spread=0.015, splay=0.35, tilt=0.06, tufts=[30, 0.25, (240, 220, 230)]),
        dict(height=14, girth=0.8, wide=0.55, bole=0.18, skew=0.2, sag=0.3, clear=2.0, lift=0.1),
        dict(height=24, girth=1.3, wide=0.42, bole=0.28, skew=-0.2))),
    # tamanu (Calophyllum inophyllum): a dark fissured trunk, often leaning hard, and a broad, irregular, spreading
    # crown of thick glossy leaves, its limbs leaning out over the sand
    "tamanu": ("oc_tree_broadleaf", "W", 4, each(leafy, dict(bark=TAMANU_BARK, leaves=TAMANU, outline="na_spread", clumps=18, cover=4.8, up=0.05, dense=1.8, gnarl=0.4, wave=0.07, lean=0.1,
                                                           pipe=2.6, flare=0.35, wood_light=0.45, crown={"clump": 0.11, "shell": 0.88, "flat": 0.5, "from": 0.85, "points": 2400}, dead=0.06,
                                                           leaf={"shape": "oval", "long": 0.36, "wide": 0.2, "odd": [(0.015, (242, 240, 226), "sun")]}),
        dict(height=22, girth=1.3, wide=0.55, bole=0.25, tilt=0.12),
        dict(height=25, girth=1.5, wide=0.5, bole=0.3, skew=0.2, trunks=2, fan=True, stems_spread=0.015, splay=0.3),
        dict(height=16, girth=1.0, wide=0.65, bole=0.2, tilt=-0.18, skew=-0.3, sag=0.4, clear=1.5, lift=0.1),
        dict(height=20, girth=1.2, wide=0.58, bole=0.22, tilt=0.2, skew=0.3))),
    # beach almond (Terminalia catappa): a straight trunk with branches in level whorls, so the crown stands in
    # flat tiers like a pagoda; the big leaves turn red before they fall
    "beach_almond": ("oc_tree_broadleaf", "W", 4, each(leafy, dict(bark=ALMOND_BARK, leaves=ALMOND, outline="oc_pagoda", clumps=26, cover=3.4, up=-0.15, dense=1.4, gnarl=0.25, wave=0.02, lean=0.02,
                                                                 pipe=2.6, flare=0.3, wood_light=0.5, crown={"clump": 0.06, "shell": 0.95, "flat": 0.25, "from": 1.0, "points": 2600}, dead=0.06,
                                                                 leaf={"shape": "oval", "long": 0.4, "wide": 0.22, "odd": [(0.04, (196, 60, 30), "any")]}),
        dict(height=25, girth=1.0, wide=0.5, bole=0.2),
        dict(height=20, girth=0.8, wide=0.55, bole=0.2, skew=0.15, leaf={"odd": [(0.25, (196, 60, 30), "any"), (0.1, (226, 160, 50), "sun")]}),
        dict(height=15, girth=0.6, wide=0.6, bole=0.22, leaves=ALMOND_RED, cover=2.2, leaf={"odd": [(0.25, (60, 110, 40), "any")]}),
        dict(height=22, girth=0.9, wide=0.52, bole=0.2, tilt=0.04, skew=-0.15))),
    # beach hibiscus (Hibiscus tiliaceus): a scrambling low tree at the back of the beach, its crooked limbs lying
    # along the sand and rooting, a dense mound of round heart-shaped leaves, yellow flowers
    "beach_hibiscus": ("oc_tree_broadleaf", "W", 4, each(leafy, dict(bark=HIBISCUS_BARK, leaves=HIBISCUS, outline="na_spread", clumps=16, cover=5.0, up=-0.05, dense=1.7, gnarl=0.45, wave=0.12, lean=0.15,
                                                                   pipe=2.4, flare=0.2, wood_light=0.45, crown={"clump": 0.13, "shell": 0.85, "flat": 0.6, "from": 0.6, "points": 2000}, dead=0.08,
                                                                   leaf={"shape": "as_heart", "long": 0.2, "wide": 0.18, "odd": [(0.04, (240, 210, 40), "sun"), (0.01, (180, 70, 40), "any")]}),
        dict(height=8, girth=0.4, wide=0.8, bole=0.1, trunks=4, fan=True, stems_spread=0.05, splay=0.75, sag=0.6, lift=0.05),
        dict(height=6, girth=0.3, wide=0.9, bole=0.08, trunks=5, fan=True, stems_spread=0.08, splay=0.85, sag=0.7, tilt=0.15),
        dict(height=5, girth=0.25, wide=0.85, bole=0.1, trunks=3, fan=True, stems_spread=0.05, splay=0.7, sag=0.5, skew=0.3),
        dict(height=7, girth=0.35, wide=0.75, bole=0.12, trunks=4, fan=True, stems_spread=0.05, splay=0.6, sag=0.5, tilt=-0.12))),
    # ---- New Caledonia ----
    # Cook pine (Araucaria columnaris): the New Caledonian skyline, a narrow green spire 50 m tall with very short
    # branches all the way up, leaning toward the equator (north), every tree of a stand the same way
    "cook_pine": ("sa_tree_whorled", "T", 4, each(_plain, dict(girth=1.0, bark=[(70, 60, 52), (130, 116, 104), (184, 170, 156)], leaves=[(14, 42, 26), (44, 92, 52), (112, 156, 96)], bole=0.08, lean=0.05,
                                                               rope=[0.16, 0.08], twigs=[1.2, 0.5], stubs=[8, 0.02, 0.5], wave=0.01,
                                                               crown={"profile": [(0.0, 0.7), (0.1, 1.0), (0.8, 0.85), (1.0, 0.3)], "wide": 0.035, "tier": 0.55, "per": 6, "rise": (-20.0, 10.0, 0.0, 30.0), "bend": 2.0, "gaps": 0.25, "closer": 0.2}),
        dict(height=50),
        dict(height=42, girth=0.9, lean=0.07, crown={"profile": [(0.0, 0.6), (0.15, 1.0), (0.7, 0.75), (0.85, 1.1), (1.0, 0.4)], "wide": 0.04, "tier": 0.55, "per": 6, "rise": (-20.0, 10.0, 0.0, 30.0), "bend": 2.0, "gaps": 0.35, "closer": 0.2}),
        dict(height=56, girth=1.1, lean=0.04, bole=0.12),
        # a young tree: a slim green cone to the ground
        dict(height=18, girth=0.4, bole=0.02, lean=0.03, rope=[0.12, 0.06], stubs=None, crown={"profile": [(0.0, 1.0), (0.4, 0.8), (1.0, 0.2)], "wide": 0.08, "tier": 0.45, "per": 6, "rise": (-15.0, 15.0, 10.0, 40.0), "bend": 1.8, "gaps": 0.05}))),
    # Pacific kauri (Agathis macrophylla of Fiji, Vanuatu and the Santa Cruz Islands; A. lanceolata of New
    # Caledonia's upland forest): an emergent with a great clean trunk clear for 15-20 m, then a vast spreading
    # canopy of a few heavy limbs, up to 35 m across
    "pacific_kauri": ("oc_tree_broadleaf", "W", 4, each(leafy, dict(bark=AGATHIS_BARK, leaves=AGATHIS, outline="oc_kauri", clumps=12, cover=4.0, up=0.15, dense=1.5, gnarl=0.3, wave=0.006, lean=0.01,
                                                                  pipe=2.3, step=0.01, flare=0.4, wood_light=0.55, crown={"clump": 0.1, "shell": 0.9, "flat": 0.45, "from": 1.0, "points": 2600}, dead=0.12, kill=2.4,
                                                                  leaf={"shape": "lance", "long": 0.34, "wide": 0.11, "spread": 0.012}),
        dict(height=40, girth=2.4, wide=0.42, bole=0.45),
        dict(height=36, girth=2.0, wide=0.45, bole=0.42, skew=0.2),
        dict(height=42, girth=2.6, wide=0.38, bole=0.5, skew=-0.2, dead=0.2),
        dict(height=30, girth=1.6, wide=0.4, bole=0.4, outline="eu_broad"))),
    # ---- the villages ----
    # breadfruit: a wild-grown village tree, a straight pale trunk and a broad, dense crown of huge deeply lobed
    # glossy leaves, green fruit like footballs among them
    "breadfruit": ("oc_tree_broadleaf", "W", 4, each(leafy, dict(bark=BREADFRUIT_BARK, leaves=BREADFRUIT, outline="eu_broad", clumps=16, cover=4.4, up=0.15, dense=1.7, gnarl=0.3, wave=0.04, lean=0.04,
                                                               pipe=2.5, flare=0.35, wood_light=0.5, crown={"clump": 0.12, "shell": 0.9, "flat": 0.6, "from": 0.9, "points": 2400}, dead=0.05,
                                                               leaf={"shape": "jp_hand", "long": 0.6, "wide": 0.5, "odd": [(0.015, BREADFRUIT_FRUIT, "any")]}),
        dict(height=20, girth=1.0, wide=0.45, bole=0.3),
        dict(height=17, girth=0.9, wide=0.5, bole=0.25, skew=0.2, trunks=2, fan=True, stems_spread=0.015, splay=0.3),
        dict(height=22, girth=1.2, wide=0.42, bole=0.32, skew=-0.2),
        dict(height=14, girth=0.7, wide=0.5, bole=0.28, tilt=0.04))),
}

# the mangroves stand in tidal mud: the tide takes their fallen leaves, so no heap lies at their feet
for _kind in ("rhizophora", "bruguiera", "sonneratia", "avicennia"):
    _painter, _cell, _count, _spec = KINDS[_kind]
    KINDS[_kind] = (_painter, _cell, _count, {**_spec, "no_pile": True})
