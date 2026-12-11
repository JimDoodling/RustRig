"""Asia's own trees: the larch, Siberian pine and fir of the taiga; the Korean pine; Schrenk's spruce of the Tian
Shan; the turanga (Euphrates poplar) of the tugai, the saxaul of the sand and gravel deserts, the wild pistachio
of the Kopet Dag and the Pamir-Alai foothills and the Persian oak of the Zagros; the deodar, chir pine, Himalayan
birch and tree rhododendron of the Himalaya; the sal, teak, neem, mango, peepal and khejri of India (the khejri
is also the ghaf of Arabia); the sundari of the Sundarbans; the dipterocarp emergent and the rubber of Southeast
Asia; the Benguet pine of Luzon; the casuarina of the coasts and Javan volcanoes; Masson's pine and the Chinese
tallow of south China.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). Broadleaved kinds are made with na_broadleaf's leafy and each, so every picture of a
kind is a tree of its own (an age, a season or a look), and painted with af_trees' af_tree_broadleaf (its
weeping twigs, peeling bark, flower tufts, fanned stems); the conifers and the casuarina (which side-on reads as
an open, weeping pine) use na_conifers' conifer painter and its tree() settings, as eu_trees' and af_trees' do.

One painter is this module's own:
  "as_tree_broadleaf" grows a tree as af_tree_broadleaf does and adds what the tropical trees here need that it
  does not call: na_broadleaf's air roots ("drops", the peepal's) and lianas (the dipterocarp's) beside its
  buttresses, and a mangrove's breathing roots, pencil-thin pegs standing up out of the mud all round the tree
  ("pegs": [how many, how far out, how tall the tallest], metres: the sundari's).
And one leaf shape, "as_heart": the peepal's heart-shaped leaf with its long drip tip.

Sizes are real, in metres, from Muse's reviewed table (muse-bridge/reviewed/2026-12-10-asia-plants-side-on-v2.csv
and .md, with the critics' notes) where it gives them: Larix sibirica 20-50 m (drawn 24-30), L. gmelinii 10-30
m and thinner and shorter on permafrost (drawn 11-14, leaning: the critics ask that the two not be drawn the
same size); Pinus sibirica 30-40 m; Abies sibirica 30-35 m; Picea schrenkiana 40-50 m, 20-25 m in the dry east;
Pinus koraiensis 20-35 m wild; Haloxylon ammodendron 2-8 m; Populus euphratica about 15 m with a 12 m crown;
Quercus brantii 6-15 m; Prosopis cineraria 3-6.5 m, drawn unlopped (the owner's rule); Cedrus deodara 40-50 m;
Pinus roxburghii 30-50 m; Betula utilis to 20 m, short and bent at the treeline; Rhododendron arboreum 12-15 m
(the Himalayan draw size); Shorea robusta 18-32 m, copper new leaves, briefly leafless in the drier forests;
Tectona grandis 30-40 m, bare through the dry season; Dipterocarpus 30-60 m (D. alatus) with a crown about
20 m wide (PFAF), drawn 46-64 m clearly above a 25-35 m canopy; Hevea brasiliensis 30-40 m wild (POWO; the
plantation size is struck out by the owner's rule), drawn 25-34 m untapped, as trees grown close in rows grow
tall and narrow-crowned; Pinus kesiya 30-35 m; Pinus massoniana 25-45 m with an umbrella crown on old trees;
Casuarina junghuhniana 15-25 m (max 35); Mangifera indica 15-30 m with a crown about as wide as tall. Not in the
table, and so my own judgement from the literature I know and photographs: wild Pistacia vera 5-10 m, many-
stemmed, and P. atlantica 10-15 m; neem 15-20 m; peepal 20-30 m; Heritiera fomes 15-25 m with breathing roots
0.2-0.5 m tall standing several metres out; Casuarina equisetifolia 15-30 m on the coasts; Triadica sebifera
6-15 m. Crown widths not given, trunk girths and every colour are judged from what the trees look like in
photographs; bark marks on the big trees are kept short and soft.

Checked against what was already painted and borrowed into Asia, and so left out: Kamchatka's stone birch is
Japan's ermans_birch (Betula ermanii); the banyan is Japan's banyan; Asia's mangrove fringe is plants.py's
mangrove and North America's red_mangrove (the sundari is painted here because it is a tall buttressed tree
over peg roots, unlike either); the shelterbelt poplars are Europe's lombardy_poplar and black_poplar. Masson's
pine is close to Japan's japanese_red_pine, but is kept as a picture of its own: taller, its long soft needles
in looser, yellower tufts, the old trees flat umbrellas. The Siberian pine is near kin of Europe's arolla_pine
but drawn taller and broader, as the table's "broadest crown of the taiga" says. The dawn redwood and ginkgo
are not painted: neither has a wild stand anyone would drive past (both survive wild only in a few valleys of
Hubei and Zhejiang).
Three more painters of this module's own, for the trees of Muse's reviewed research of 2026-12-11 (muse-bridge/reviewed/
2026-12-11-banyan.md, -monkeypod.md and -plumeria.md, with the critics' "For the game" sizes, and Jim's photographs):
  "as_banyan" the Indian banyan (Ficus benghalensis): grown as jp_tree grows Japan's banyan, with its pillar roots
     (jp._pillars: a few thick, braided, fused columns, never in a ring), the foot of the fused trunk fluted by short
     props (forms.prop_roots), and bunches of thin hanging cords that stop in the air 1-5 m above the ground. An
     ordinary wild or village tree, 15-25 m tall with a crown 25-45 m wide (no record grove), dark and coarse.
  "as_tree_broadleaf" (above) paints the monkeypod (Samanea saman), open-grown: 17-25 m tall and about twice as
     wide, a short leaning trunk, limbs leaving at 3-5 m and running out level, the outer ones sagging low at the
     edge, under a soft light-green lens of feathery leaves; one picture in pink flower.
  "as_candelabra" the plumeria (Plumeria rubra), wild form: af_succulents' forked painter (grey, blunt, sausage-thick
     branches forking again and again, a tuft of big leaves at every tip only), some ends snapped off short, and a
     few heads of pale flowers, white with a yellow eye or pale pink; 3-7 m tall, as wide as tall; one picture bare
     in the dry season, flowering on the leafless tips.
"""
import numpy as np

import af_succulents
import af_trees  # noqa: F401 (its crown outlines, af_upright, and the af_tree_broadleaf painter)
import eu_trees  # noqa: F401 (its crown outlines: eu_broad, eu_tall_dome, eu_fan)
import forms
import jp_broadleaf as jp
import na_broadleaf as na
import na_conifers as con
import sa_trees as sa
import wood
from na_broadleaf import each, leafy
from na_dryland import UP
from paint import Plant


def _conifer(height, girth, bark, leaves, **more):
    return con.tree(height, girth, bark, leaves, **more)


# ---- bark ----
LARCH_BARK = con.scaly([(70, 44, 36), (128, 88, 70), (176, 134, 110)], 0.9)
DAHURIAN_BARK = con.scaly([(52, 40, 36), (100, 80, 70), (146, 124, 108)], 0.8)
CEDAR_PINE_BARK = con.scaly([(56, 50, 48), (104, 96, 90), (150, 142, 134)], 0.8)
SIB_FIR_BARK = con.bark([(70, 72, 70), (126, 128, 122), (176, 178, 170)], ("cross", [(96, 98, 94), (150, 152, 146)], 4.0, (0.05, 0.12), (0.01, 0.02)))
SCHRENK_BARK = con.scaly([(54, 46, 42), (100, 90, 82), (146, 136, 124)], 0.9)

KOREAN_BARK = con.scaly([(58, 48, 44), (110, 96, 86), (158, 142, 128)], 0.9)
DEODAR_BARK = con.plated([(44, 38, 36), (92, 82, 76), (140, 130, 120)], [(104, 94, 86), (122, 110, 100), (80, 72, 66)], 0.8, deep=(26, 22, 20))
CHIR_BARK = con.plated([(46, 30, 24), (104, 70, 52), (160, 120, 92)], [(140, 96, 70), (164, 120, 90), (112, 74, 54)], 1.0, deep=(20, 12, 10))
BENGUET_BARK = con.plated([(40, 34, 32), (88, 76, 70), (136, 124, 114)], [(110, 96, 86), (128, 112, 100), (84, 72, 66)], 1.0, deep=(18, 14, 12))
MASSON_FOOT = con.plated([(54, 40, 34), (108, 86, 74), (156, 134, 118)], [(126, 100, 84), (146, 118, 98), (98, 78, 66)], 0.8, deep=(30, 22, 18))
MASSON_UPPER = con.bark([(128, 62, 36), (184, 106, 66), (226, 158, 112)],
                        ("patch", [(210, 140, 96), (160, 86, 52), (230, 174, 126)], 5.0, (0.06, 0.16), (0.025, 0.05)),
                        ("cross", [(104, 50, 30)], 5.0, (0.03, 0.08), (0.008, 0.014)))

# broadleaved
EUPHRATICA_BARK = {"colours": [(56, 50, 44), (110, 100, 88), (160, 150, 134)], "marks": ("streak", [(34, 30, 26), (134, 124, 110), (80, 72, 62)], 2.0)}
SAXAUL_BARK = {"colours": [(70, 62, 54), (128, 118, 104), (178, 168, 150)], "marks": ("streak", [(48, 42, 36), (154, 144, 128)], 2.2)}
PISTACHIO_BARK = {"colours": [(56, 50, 46), (110, 102, 94), (162, 154, 142)], "marks": ("fleck", [(38, 34, 30), (136, 128, 118)], 2.0)}
BRANTII_BARK = {"colours": [(52, 48, 44), (102, 96, 88), (152, 146, 134)], "marks": ("fleck", [(32, 30, 26), (126, 120, 110)], 3.0)}
KHEJRI_BARK = {"colours": [(48, 42, 36), (96, 86, 74), (144, 134, 118)], "marks": ("streak", [(30, 26, 22), (120, 110, 96)], 1.8)}

# Himalayan birch: white to pinkish-cream, peeling in thin coppery sheets, the lenticels in dark bars
UTILIS_BARK = {"colours": [(120, 106, 100), (200, 186, 176), (240, 232, 222)], "marks": ("patch", [(196, 150, 130), (222, 206, 192), (150, 120, 110)], 0.5),
               "twigs": [[(56, 34, 28), (100, 62, 50), (140, 96, 80)], 0.012, 0.04], "scars": ("bars", 0.5), "foot": [0.05, (70, 56, 50)]}
UTILIS_PEEL = [(150, 96, 74), (214, 170, 146), (246, 232, 220)]
ARBOREUM_BARK = {"colours": [(56, 42, 36), (110, 88, 74), (160, 136, 118)], "marks": ("streak", [(36, 26, 22), (136, 112, 96)], 1.6)}
ARBOREUM_PEEL = [(90, 62, 48), (150, 116, 94), (196, 166, 142)]
SAL_BARK = {"colours": [(46, 40, 36), (94, 84, 76), (142, 132, 120)], "marks": ("streak", [(28, 24, 22), (118, 108, 98), (64, 56, 50)], 2.0)}
TEAK_BARK = {"colours": [(90, 80, 68), (150, 138, 120), (200, 190, 170)], "marks": ("streak", [(110, 98, 84), (176, 166, 148)], 1.6)}
NEEM_BARK = {"colours": [(44, 38, 34), (90, 80, 72), (136, 126, 114)], "marks": ("fleck", [(28, 24, 22), (112, 102, 92)], 3.0)}

MANGO_BARK = {"colours": [(30, 26, 24), (66, 58, 52), (108, 98, 88)], "marks": ("fleck", [(18, 16, 14), (88, 78, 70)], 3.0)}
PEEPAL_BARK = {"colours": [(90, 88, 82), (152, 148, 138), (204, 200, 188)], "marks": ("patch", [(122, 118, 110), (176, 172, 160), (110, 104, 96)], 0.6)}
SUNDARI_BARK = {"colours": [(50, 46, 42), (98, 92, 84), (146, 140, 128)], "marks": ("streak", [(32, 30, 26), (122, 116, 106)], 1.4)}
DIPTERO_BARK = {"colours": [(96, 92, 84), (160, 154, 142), (210, 204, 190)], "marks": ("patch", [(130, 126, 116), (186, 180, 166), (140, 150, 128)], 0.4)}
HEVEA_BARK = {"colours": [(78, 76, 70), (136, 132, 122), (186, 182, 170)], "marks": ("patch", [(108, 104, 96), (160, 156, 146)], 0.4)}

CASUARINA_BARK = {"colours": [(46, 38, 34), (94, 80, 70), (142, 128, 114)], "marks": ("streak", [(30, 24, 20), (118, 104, 92)], 2.0)}
CASUARINA_CON = con.scaly([(46, 38, 34), (94, 80, 70), (142, 128, 114)], 0.9)
TALLOW_BARK = {"colours": [(52, 48, 44), (102, 96, 88), (152, 146, 134)], "marks": ("streak", [(34, 30, 28), (128, 122, 112)], 1.6)}

# ---- foliage ----
SIB_LARCH = [(48, 74, 34), (112, 152, 66), (190, 216, 124)]
LARCH_GOLD = [(122, 76, 18), (206, 150, 46), (248, 212, 106)]
CEDAR_PINE = [(8, 24, 20), (28, 56, 42), (80, 112, 84)]
SIB_FIR = [(6, 22, 18), (22, 52, 38), (70, 106, 76)]
KOREAN_PINE = [(10, 26, 26), (34, 62, 56), (94, 124, 110)]
DEODAR = [(12, 30, 26), (40, 74, 60), (108, 140, 112)]
CHIR = [(46, 64, 30), (106, 132, 64), (182, 198, 118)]
BENGUET = [(26, 46, 24), (70, 104, 52), (148, 176, 98)]
MASSON = [(28, 48, 26), (72, 106, 54), (150, 178, 102)]
EUPHRATICA = [(52, 70, 54), (112, 134, 106), (180, 196, 162)]
EUPHRATICA_GOLD = [(130, 88, 20), (210, 160, 44), (246, 216, 104)]
SAXAUL = [(58, 66, 44), (114, 124, 84), (176, 182, 132)]
PISTACHIO = [(32, 50, 30), (84, 108, 66), (156, 176, 120)]
PISTACHIO_AUTUMN = [(120, 60, 24), (196, 116, 44), (236, 180, 96)]
BRANTII = [(28, 44, 28), (74, 98, 60), (146, 166, 112)]
BRANTII_AUTUMN = [(100, 70, 30), (168, 128, 60), (214, 180, 112)]
KHEJRI = [(42, 58, 34), (98, 118, 74), (164, 180, 126)]
UTILIS = [(34, 56, 28), (88, 128, 58), (168, 198, 104)]
UTILIS_AUTUMN = [(124, 96, 22), (206, 170, 48), (246, 224, 110)]
ARBOREUM = [(8, 28, 16), (28, 62, 34), (88, 122, 70)]
RHODO_RED = (196, 22, 34)
SAL = [(18, 42, 18), (56, 96, 40), (130, 166, 80)]
SAL_FLUSH = [(110, 50, 26), (176, 100, 50), (226, 164, 100)]
SAL_DRY = [(90, 82, 34), (154, 140, 66), (206, 192, 120)]
TEAK = [(28, 52, 24), (78, 112, 52), (156, 186, 102)]
TEAK_DRY = [(110, 80, 40), (168, 128, 72), (214, 180, 126)]
NEEM = [(14, 38, 16), (44, 88, 34), (114, 156, 70)]
MANGO = [(6, 26, 14), (22, 58, 28), (78, 112, 56)]
MANGO_FLUSH = (150, 70, 44)
PEEPAL = [(18, 44, 18), (58, 104, 42), (140, 182, 86)]
SUNDARI = [(12, 32, 18), (36, 70, 36), (100, 132, 80)]
DIPTERO = [(10, 32, 16), (34, 76, 34), (104, 146, 70)]
HEVEA = [(16, 40, 18), (52, 94, 40), (128, 166, 80)]
HEVEA_WINTER = [(110, 40, 20), (184, 94, 40), (230, 160, 80)]
CASUARINA = [(26, 42, 30), (68, 94, 68), (138, 160, 118)]
TALLOW = [(20, 46, 22), (62, 108, 46), (142, 184, 88)]
TALLOW_AUTUMN = [(110, 20, 24), (196, 60, 36), (242, 136, 60)]
LARCH_BARE = [(60, 48, 42), (104, 88, 76), (150, 134, 118)]
SCHRENK = [(8, 22, 22), (26, 54, 48), (78, 110, 96)]


FEATHER = {"shape": "sa_feather", "habit": "any", "long": 0.16, "wide": 0.06, "spread": 0.02, "odd": None}

# a peepal's leaf: heart-shaped, with the long drawn-out "drip tip" it trembles on
wood._LEAF_SHAPES.setdefault("as_heart", np.array([
    [0.0, 0.0], [0.04, 0.3], [0.16, 0.5], [0.34, 0.46], [0.52, 0.3], [0.66, 0.12], [0.8, 0.04], [1.0, 0.0], [0.8, -0.04], [0.66, -0.12], [0.52, -0.3], [0.34, -0.46], [0.16, -0.5], [0.04, -0.3]]))


# ---- the as_tree_broadleaf painter ----

def tree(rng: np.random.Generator, spec: dict) -> Plant:
    """One tree, grown as af_trees' af_tree_broadleaf grows one (wood.py's skeleton; na_broadleaf's lean, sag,
    birch bars, buttresses, air roots and lianas; sa_trees' weeping twigs and peeling bark; flower tufts),
    with a mangrove's breathing roots standing up out of the mud round it if its settings name them."""
    spec = na._picture(spec)
    plant = Plant()
    height = spec["height"] * rng.uniform(0.96, 1.04)
    trunks = spec.get("trunks", 1)
    nodes, parents = wood._skeleton(jp._Fanned(rng, trunks) if spec.get("fan") and trunks > 1 else rng, spec, height)
    nodes = na._bent(rng, nodes, spec, height)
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
        _pegs(plant, rng, spec, radii[0], height)
    if spec.get("buttress"):
        na._buttresses(plant, rng, spec, radii[0])
    if "twigs" in spec["bark"]:
        na._paint_wood(plant, rng, nodes, parents, radii, spec, height, lit)
    else:
        wood._paint_wood(plant, rng, nodes, parents, radii, spec, height, lit, np.zeros(3))
    if spec["bark"].get("scars"):
        na._scars(plant, rng, nodes, parents, radii, spec, height, shade)
    if spec.get("peel"):
        sa._peel(plant, rng, nodes, parents, radii, spec, height, lit)
    if spec.get("drops"):
        na._air_roots(plant, rng, nodes, radii, spec, height)
    if spec.get("lianas"):
        na._lianas(plant, rng, nodes, radii, spec, height)
    if len(leaves["at"]):
        wood._paint_leaves(plant, rng, leaves, spec, shade, np.zeros(3), height)
        if spec.get("tufts"):
            na._tufts(plant, rng, leaves["at"], spec, shade)
    return plant


def _pegs(plant, rng, spec, foot_radius, height) -> None:
    """A mangrove's breathing roots (pneumatophores): pencil-thin pegs standing up out of the mud all round the
    tree from its spreading cable roots, thickest near the trunk, the far ones behind it darker.
    spec["pegs"] is [how many, how far out the farthest stand, how tall the tallest, metres]."""
    count, reach, tall = spec["pegs"]
    colours = [np.array(c, np.float64) for c in spec.get("peg_colours", [(48, 42, 36), (96, 86, 74), (150, 138, 118)])]
    for _ in range(count):
        out = foot_radius + reach * rng.uniform(0.0, 1.0) ** 0.8
        side = rng.choice([-1.0, 1.0])
        deep = rng.uniform(-1.0, 1.0)
        x = side * out * np.sqrt(max(0.0, 1.0 - deep ** 2 * 0.6))
        z = deep * out
        near = 1.0 - (out - foot_radius) / max(reach, 1e-6)
        high = tall * rng.uniform(0.3, 1.0) * (0.45 + 0.55 * near)
        wide = max(0.02, high * rng.uniform(0.07, 0.12))
        lean = rng.normal(0.0, 0.08) * high
        tone = colours[1] * (0.7 if z < 0 else 1.0) * rng.uniform(0.85, 1.1)
        plant.line(z, [[x, -0.03], [x + lean * 0.5, high * 0.5], [x + lean, high]], wide, tone)
        plant.line(z + 1e-5, [[x - wide * 0.25, 0.0], [x + lean * 0.5 - wide * 0.2, high * 0.5]], wide * 0.35, colours[2] * (0.8 if z < 0 else 1.0))
        plant.disc(z + 2e-5, [x + lean, high], wide * 0.5, colours[0])


# ---- Indian banyan ----
BENGHAL_BARK = {"colours": [(92, 90, 84), (150, 146, 136), (200, 196, 184)], "marks": ("fleck", [(118, 116, 108), (176, 172, 160), (110, 116, 100)], 0.6)}
BENGHAL_ROOT = [(84, 80, 72), (140, 134, 122), (192, 186, 172)]
BENGHAL = [(4, 18, 8), (18, 48, 20), (70, 104, 48)]
BENGHAL_FIG = (170, 48, 36)


def banyan(rng, spec):
    spec = na._picture(spec)
    plant = Plant()
    height = spec["height"] * rng.uniform(0.96, 1.04)
    trunks = spec.get("trunks", 1)
    nodes, parents = wood._skeleton(jp._Fanned(rng, trunks) if spec.get("fan") and trunks > 1 else rng, spec, height)
    nodes = na._bent(rng, nodes, spec, height)
    radii, carried = wood._thickness(nodes, parents, spec, height)
    leaves = wood._leaves(rng, nodes, parents, radii, carried, spec, height)
    clear = spec.get("clear", 0.0)
    if clear > 0.0 and len(leaves["at"]):
        floor = clear * 0.75
        low = leaves["at"][:, 1] < floor
        leaves["at"][low, 1] = floor + np.abs(leaves["at"][low, 1] - floor) * 0.6
    shade = wood._Shade(leaves["at"], spec.get("dense", 1.0)) if len(leaves["at"]) else None
    lit = na._SideLit(shade, spec.get("wood_light", 0.3)) if shade is not None else None
    if spec.get("pillars"):
        jp._pillars(plant, rng, nodes, radii, spec, height, lit)
    flutes = spec.get("flutes")
    if flutes:
        forms.prop_roots(plant, rng, 0.0, height * flutes[0], spec["girth"] * flutes[1], flutes[2], spec["girth"] * 0.16, spec["root"], z=-0.05)
    wood._paint_wood(plant, rng, nodes, parents, radii, spec, height, lit, np.zeros(3))
    if spec.get("cords"):
        _cords(plant, rng, nodes, radii, spec, height, lit)
    if len(leaves["at"]):
        wood._paint_leaves(plant, rng, leaves, spec, shade, np.zeros(3), height)
    return plant


def _cords(plant, rng, nodes, radii, spec, height, lit):
    """Young air roots hanging from the limbs in loose bunches, thin and straight, every one stopping in the air
    one to five metres above the ground. spec["cords"] is how many bunches."""
    colours = spec["root"]
    trunk = spec["girth"]
    limbs = np.flatnonzero((radii > trunk * 0.02) & (radii < trunk * 0.3) & (nodes[:, 1] > 0.25 * height) & (nodes[:, 1] < 0.7 * height)
                           & (np.abs(nodes[:, 0]) > trunk))
    if len(limbs) == 0:
        return
    for n in rng.choice(limbs, spec["cords"]):
        top = nodes[n, :2]
        light = float(lit.light(nodes[n][None, :])[0]) if lit is not None else 0.6
        stop = rng.uniform(1.0, 5.0)
        if top[1] < stop + 1.0:
            continue
        for s in range(int(rng.integers(2, 7))):
            x = top[0] + rng.normal(0.0, 0.15)
            end = max(stop + rng.normal(0.0, 0.6), 0.8)
            t = np.linspace(0.0, 1.0, 5)
            strand = np.stack([x + rng.normal(0.0, 0.03, 5) * t * (top[1] - end), top[1] - (top[1] - end) * t], axis=1)
            plant.line(nodes[n, 2] + 0.02 + 1e-4 * s, strand, rng.uniform(0.025, 0.06), na._tone(colours, light * rng.uniform(0.35, 0.8)))


# ---- monkeypod ----
MONKEYPOD_BARK = {"colours": [(40, 34, 28), (88, 76, 64), (138, 124, 106)], "marks": ("streak", [(24, 20, 16), (112, 98, 82)], 1.8)}
MONKEYPOD = [(40, 72, 26), (104, 150, 50), (178, 214, 106)]
MONKEYPOD_PUFF = (226, 150, 176)

# ---- plumeria ----
PLUMERIA_BARK = {"colours": [(88, 90, 84), (146, 148, 138), (196, 198, 186)], "marks": ("fleck", [(112, 116, 104), (170, 170, 160)], 0.6)}
PLUMERIA_LEAF = [(30, 66, 26), (78, 138, 54), (168, 206, 108)]
PLUMERIA_DEAD = [(120, 96, 34), (186, 160, 66), (226, 206, 120)]
WHITE_EYE = [(232, 228, 214), (250, 248, 238), (244, 196, 64)]     # petals shaded, lit, and the yellow eye
PINK_EYE = [(222, 168, 176), (246, 212, 214), (246, 190, 80)]


def plumeria(rng, spec):
    plant = af_succulents.forked(rng, spec)
    shape = af_succulents._shape(spec)
    bloom = shape.get("bloom", 0.0)
    petals = spec["flowers"][shape.get("colour", 0)]
    for end, way, thick in plant.tips:
        if rng.uniform() < bloom:
            _cluster(plant, rng, end + way * thick * 0.5, petals, shape.get("bare", False))
    dark, mid, bright = (np.array(c, np.float64) for c in spec["bark"]["colours"])
    for end, way, thick in plant.snapped:   # a broken end: a pale scar of wood on the stump
        plant.disc(float(end[2]) + 0.01, end[:2] + way[:2] * thick * 0.2, thick * 0.8, (mid + bright) * 0.55, sides=8, squash=0.6, turn=float(np.arctan2(way[1], way[0])))
    return plant


def _cluster(plant, rng, at, colours, bare):
    """A loose head of waxy five-petalled flowers on red stalks held above the leaf tuft."""
    shade, lit, eye = (np.array(c, np.float64) for c in colours)
    stalk = np.array([128, 40, 40], np.float64)
    hub = at + UP * rng.uniform(0.12, 0.25) * (0.5 if bare else 1.0) + np.array([rng.normal(0.0, 0.05), 0.0, rng.normal(0.0, 0.05)])
    plant.line(float(at[2]) + 0.3, [at[:2], hub[:2]], 0.025, stalk)
    for k in range(int(rng.integers(4, 11))):
        c = hub + np.array([rng.normal(0.0, 0.1), rng.uniform(-0.03, 0.1), rng.normal(0.0, 0.1)])
        plant.line(float(c[2]) + 0.3, [hub[:2], c[:2]], 0.012, stalk)
        r = rng.uniform(0.03, 0.045)
        turn = rng.uniform(0.0, 1.26)
        squash = rng.uniform(0.45, 1.0)
        z = float(c[2]) + 0.31 + 1e-4 * k
        tone = lit if c[2] > -0.05 else shade
        for p in range(5):
            a = turn + p * 1.2566
            tip = np.array([np.cos(a), np.sin(a) * squash]) * r
            side = np.array([-np.sin(a), np.cos(a) * squash]) * r * 0.42
            plant.polygon(z, [c[:2], c[:2] + tip * 0.6 + side, c[:2] + tip, c[:2] + tip * 0.55 - side * 0.6], tone * rng.uniform(0.94, 1.03))
        plant.disc(z + 1e-5, c[:2], r * 0.28, eye, sides=6, squash=squash)


PLUMERIAS = [
    # an old tree in leaf and flower: a fat grey candelabra, lopsided, a couple of ends snapped
    {"trunk": 1.2, "thick": 0.12, "forks": 5, "split": (2, 3), "long": 1.25, "lift": (0.3, 0.85), "curl": 0.45, "taper": 0.88, "end": 0.95, "flare": 0.3, "shorten": 0.92,
     "flat": 0.9, "lean": 0.08, "snap": 0.12, "bloom": 0.4, "wander": 0.06},
    # a shrubby young one, forking low, pale pink flowers
    {"trunk": 0.7, "thick": 0.08, "forks": 3, "split": (2, 3), "long": 1.1, "lift": (0.35, 0.9), "curl": 0.45, "taper": 0.9, "end": 0.95, "flare": 0.25, "flat": 0.8,
     "lean": -0.05, "snap": 0.1, "bloom": 0.45, "colour": 1, "wander": 0.06},
    # bare in the dry season, a few flowers on the leafless tips
    {"trunk": 1.4, "thick": 0.12, "forks": 5, "split": (2, 3), "long": 1.25, "lift": (0.3, 0.9), "curl": 0.45, "taper": 0.88, "end": 0.95, "flare": 0.3, "shorten": 0.92,
     "flat": 0.9, "lean": -0.06, "snap": 0.15, "bloom": 0.3, "bare": True, "head": 0.0, "wander": 0.06},
    # tall and leaning, one-sided, no flowers yet
    {"trunk": 1.6, "thick": 0.13, "forks": 6, "split": (2, 2), "long": 1.3, "lift": (0.3, 0.9), "curl": 0.4, "taper": 0.88, "end": 0.95, "flare": 0.3, "shorten": 0.9,
     "flat": 0.8, "lean": 0.14, "snap": 0.15, "bloom": 0.0, "wander": 0.07},
]

PAINTERS = {"as_tree_broadleaf": {"grow": tree, "sway": 0.012, "lies": False},
            "as_banyan": {"grow": banyan, "sway": 0.01, "lies": False},
            "as_candelabra": {"grow": plumeria, "sway": 0.006, "lies": False}}

KINDS = {
    # ---- the taiga ----
    # Siberian larch (Larix sibirica in the west, L. gmelinii east of the Yenisei on permafrost): an open, light,
    # narrow cone of soft green tufts with sky through it, gold in autumn, bare and twiggy all winter; on the
    # permafrost thin, short and leaning every way ("drunken forest")
    "siberian_larch": ("conifer", "T", 5, _conifer(28, 0.6, LARCH_BARK, SIB_LARCH, bole=0.35, wave=0.012, flare=(0.25, 0.035), stubs=[14, 0.04, 0.8],
                                                   crown={"profile": [(0.0, 0.7), (0.2, 1.0), (0.7, 0.5), (1.0, 0.05)], "wide": 0.14, "tier": 0.8, "per": 4.2, "ragged": 0.55, "gaps": 0.14, "whorled": False,
                                                          "rise": (-15.0, 12.0, 10.0, 30.0), "unruly": 11.0, "limb": 0.016, "bend": 1.2, "leader": 0.5, "dead": 0.8},
                                                   leaf={"inner": 0.15, "spread": 0.36, "sag": 0.1, "hang": 0.3, "habit": "any", "size": 0.3, "flat": 0.6, "long": 0.2, "wide": 0.028, "cover": 1.3, "twigs": True, "count": 50000, "contrast": 1.05},
                                                   each=[{"height": 30},
                                                         # autumn gold
                                                         {"height": 26, "lean": 0.02, "leaf": {"colours": LARCH_GOLD, "odd": [(0.05, (130, 140, 60), "any")]}},
                                                         # Dahurian larch on permafrost: thin, short, leaning, sparse
                                                         {"height": 14, "girth": 0.24, "bark": DAHURIAN_BARK, "lean": 0.1, "sweep": 0.04, "kinks": 0.05, "bole": 0.3,
                                                          "crown": {"wide": 0.12, "gaps": 0.2, "ragged": 0.7, "tier": 0.45}, "leaf": {"cover": 1.1}},
                                                         {"height": 11, "girth": 0.2, "bark": DAHURIAN_BARK, "lean": -0.16, "sweep": -0.05, "kinks": 0.06, "bole": 0.25, "snap": 0.92,
                                                          "crown": {"wide": 0.13, "gaps": 0.2, "ragged": 0.7, "tier": 0.4}, "leaf": {"colours": LARCH_GOLD, "cover": 1.1}},
                                                         # winter: bare, twiggy, the cones on it
                                                         {"height": 24, "girth": 0.5, "bole": 0.3, "crown": {"gaps": 0.08}, "leaf": {"colours": LARCH_BARE, "cover": 0.9, "size": 0.22, "long": 0.12, "wide": 0.012, "hang": 0.15, "contrast": 0.8}}])),
    # Siberian pine ("Siberian cedar"): the broadest and darkest crown of the dark taiga, a dense ovoid of
    # long dark blue-green needles to low down, the top often split into several leaders on an old tree
    "siberian_pine": ("conifer", "T", 4, _conifer(34, 1.0, CEDAR_PINE_BARK, CEDAR_PINE, bole=0.15, hold=0.8, taper=0.7, flare=(0.3, 0.04), stubs=[10, 0.05, 1.0], dense=1.5,
                                                  crown={"whorled": False, "profile": [(0.0, 0.7), (0.25, 1.0), (0.65, 0.95), (0.88, 0.75), (1.0, 0.5)], "wide": 0.24, "tier": 0.5, "per": 4.0, "ragged": 0.55, "gaps": 0.06,
                                                         "rise": (5.0, 35.0, 35.0, 60.0), "unruly": 13.0, "limb": 0.03, "bend": 1.1, "leader": 0.0},
                                                  leaf={"inner": 0.3, "spread": 0.42, "sag": -0.15, "habit": "plume", "size": 0.8, "flat": 0.8, "long": 0.34, "wide": 0.05, "cover": 2.8, "twigs": True, "count": 60000},
                                                  each=[{"height": 34},
                                                        {"height": 38, "girth": 1.2, "bole": 0.25, "crown": {"wide": 0.17, "profile": [(0.0, 0.7), (0.3, 1.0), (0.7, 1.0), (0.92, 0.7), (1.0, 0.45)]}},
                                                        {"height": 26, "girth": 0.8, "bole": 0.1, "lean": 0.03, "crown": {"wide": 0.23}},
                                                        {"height": 16, "girth": 0.45, "bole": 0.05, "crown": {"wide": 0.25, "profile": [(0.0, 0.85), (0.25, 1.0), (1.0, 0.2)]}}])),
    # Siberian fir: a narrow dark spire branched to the ground, the tip sharp, smooth grey bark
    "siberian_fir": ("conifer", "T", 4, _conifer(30, 0.6, SIB_FIR_BARK, SIB_FIR, bole=0.05, hold=0.8, flare=(0.25, 0.035), dense=1.3,
                                                 crown={"profile": [(0.0, 0.8), (0.1, 1.0), (0.55, 0.6), (0.85, 0.24), (1.0, 0.02)], "wide": 0.1, "tier": 0.6, "per": 4.0, "ragged": 0.3, "gaps": 0.06,
                                                        "rise": (-20.0, -5.0, 10.0, 25.0), "unruly": 8.0, "limb": 0.02, "leader": 0.7, "dead": 0.5, "closer": 0.3},
                                                 leaf={"inner": 0.12, "spread": 0.34, "sag": 0.2, "hang": 0.1, "flat": 0.45, "habit": "along", "size": 0.4, "long": 0.3, "wide": 0.05, "cover": 1.8, "count": 64000},
                                                 each=[{"height": 30}, {"height": 34, "girth": 0.7, "bole": 0.12, "crown": {"wide": 0.085}},
                                                       {"height": 22, "girth": 0.4, "lean": 0.02, "crown": {"wide": 0.11, "gaps": 0.1}},
                                                       {"height": 12, "girth": 0.22, "bole": 0.02, "crown": {"wide": 0.13}}])),
    # ---- the Tian Shan ----
    # Schrenk's spruce: a very tall, very narrow, dark pencil, the short boughs hanging, from the road a dark
    # exclamation mark; 40-50 m in the moist west, 20-25 m in the dry east
    "schrenk_spruce": ("conifer", "T", 4, _conifer(44, 0.9, SCHRENK_BARK, SCHRENK, bole=0.06, hold=0.8, flare=(0.3, 0.035), stubs=[12, 0.03, 0.6], dense=1.3, wave=0.004,
                                                   crown={"whorled": False, "profile": [(0.0, 0.9), (0.1, 1.0), (0.5, 0.8), (0.85, 0.4), (1.0, 0.03)], "wide": 0.055, "tier": 0.9, "per": 3.6, "ragged": 0.45, "gaps": 0.08,
                                                          "rise": (-50.0, -10.0, -25.0, 15.0), "bend": 1.2, "limb": 0.02, "leader": 0.8, "dead": 0.5, "closer": 0.4, "unruly": 7.0},
                                                   leaf={"inner": 0.1, "spread": 0.26, "sag": 0.25, "hang": 1.0, "habit": "hang", "fall": 0.9, "flat": 0.45, "cover": 1.1, "count": 60000, "under": 0.6},
                                                   each=[{"height": 46}, {"height": 40, "crown": {"wide": 0.06}},
                                                         {"height": 24, "girth": 0.5, "crown": {"wide": 0.07, "gaps": 0.12}, "leaf": {"hang": 0.6}},
                                                         {"height": 50, "girth": 1.1, "bole": 0.1, "crown": {"wide": 0.05}}])),

    # Korean pine: in old forest a tall clean straight trunk carrying a broad, high, irregular dark crown of
    # long blue-green needles above the oak canopy; younger, a dense broad cone
    "korean_pine": ("conifer", "T", 4, _conifer(30, 0.9, KOREAN_BARK, KOREAN_PINE, bole=0.4, hold=0.8, taper=0.7, flare=(0.3, 0.035), stubs=[10, 0.1, 1.0], dense=1.4,
                                                crown={"whorled": False, "profile": [(0.0, 0.7), (0.3, 1.0), (0.7, 0.95), (0.9, 0.7), (1.0, 0.4)], "wide": 0.22, "tier": 0.8, "per": 3.4, "ragged": 0.55, "gaps": 0.1,
                                                       "rise": (0.0, 20.0, 30.0, 55.0), "unruly": 14.0, "limb": 0.03, "bend": 1.2, "leader": 0.0},
                                                leaf={"inner": 0.35, "spread": 0.42, "sag": -0.15, "habit": "plume", "size": 0.9, "flat": 0.7, "long": 0.4, "wide": 0.05, "cover": 2.4, "twigs": True, "count": 60000},
                                                each=[{"height": 32},
                                                      {"height": 36, "girth": 1.1, "bole": 0.5, "kinks": 0.03, "crown": {"wide": 0.24, "profile": [(0.0, 0.8), (0.4, 1.0), (0.8, 0.9), (1.0, 0.6)]}},
                                                      {"height": 24, "girth": 0.6, "bole": 0.28, "lean": 0.03},
                                                      {"height": 14, "girth": 0.32, "bole": 0.08, "crown": {"wide": 0.3, "profile": [(0.0, 0.85), (0.25, 1.0), (1.0, 0.25)], "rise": (-5.0, 25.0, 30.0, 55.0)}}])),

    # ---- the Himalaya ----
    # deodar: a broad dark-grey-green cone whose long boughs sweep down and lift at the tips in soft layered
    # sprays, the leader nodding over; old trees broad and flat-topped with massive level limbs
    "deodar": ("conifer", "T", 4, _conifer(42, 1.6, DEODAR_BARK, DEODAR, bole=0.12, hold=0.8, taper=0.8, flare=(0.3, 0.035), stubs=[8, 0.06, 1.4], nod=1.6, kinks=0.015,
                                           crown={"whorled": False, "profile": [(0.0, 0.85), (0.15, 1.0), (0.6, 0.55), (0.9, 0.2), (1.0, 0.04)], "wide": 0.26, "tier": 2.2, "per": 4.0, "ragged": 0.55, "gaps": 0.12,
                                                  "rise": (-25.0, 8.0, -8.0, 18.0), "unruly": 7.0, "limb": 0.035, "bend": 1.3, "leader": 0.0, "closer": 0.3},
                                           leaf={"inner": 0.15, "spread": 0.4, "sag": 0.35, "hang": 0.25, "habit": "along", "size": 1.1, "flat": 0.35, "long": 0.3, "wide": 0.07, "cover": 2.2, "twigs": True, "count": 70000, "contrast": 1.5},
                                           each=[{"height": 42},
                                                 # an old giant: flat-topped, its long limbs level
                                                 {"height": 46, "girth": 2.2, "bole": 0.25, "nod": 0.0, "crown": {"profile": [(0.0, 0.9), (0.35, 1.0), (0.75, 0.8), (0.92, 0.65), (1.0, 0.35)], "wide": 0.28, "rise": (-15.0, 5.0, 0.0, 12.0), "tier": 2.6}},
                                                 {"height": 30, "girth": 1.0, "bole": 0.08, "lean": 0.02, "crown": {"wide": 0.27}},
                                                 {"height": 15, "girth": 0.4, "bole": 0.04, "nod": 0.9, "crown": {"wide": 0.3, "tier": 1.0}}])),
    # chir pine: a tall straight or bent trunk of deep red-brown plates, a high, open, irregular crown of
    # light yellow-green, the very long needles drooping in loose tufts at the ends of the limbs
    "chir_pine": ("conifer", "T", 4, _conifer(32, 0.8, CHIR_BARK, CHIR, bole=0.5, hold=0.78, taper=0.8, flare=(0.25, 0.03), stubs=[8, 0.2, 1.3], lean=0.03, sweep=0.08, wave=0.025, kinks=0.04,
                                              crown={"whorled": False, "profile": [(0.0, 0.6), (0.35, 1.0), (0.75, 0.85), (1.0, 0.35)], "wide": 0.22, "tier": 1.1, "per": 2.6, "ragged": 0.6, "gaps": 0.18,
                                                     "rise": (0.0, 25.0, 30.0, 50.0), "unruly": 15.0, "limb": 0.03, "bend": 1.6, "leader": 0.0},
                                              leaf={"inner": 0.5, "spread": 0.3, "sag": 0.1, "habit": "weep", "size": 1.0, "flat": 0.8, "long": 0.7, "wide": 0.04, "cover": 1.6, "twigs": True, "count": 50000, "most": 90,
                                                    "odd": [(0.04, (150, 120, 70), "any")]},
                                              each=[{"height": 32},
                                                    {"height": 38, "girth": 0.95, "bole": 0.6, "crown": {"wide": 0.2}},
                                                    # on a steep slope, leaning out, crooked, its crown thrown to one side
                                                    {"height": 24, "girth": 0.7, "bole": 0.42, "lean": 0.1, "sweep": 0.14, "crown": {"wide": 0.26, "flag": (1.0, 0.4)}},
                                                    {"height": 14, "girth": 0.32, "bole": 0.3, "crown": {"wide": 0.3, "profile": [(0.0, 0.8), (0.4, 1.0), (1.0, 0.35)]}}])),

    # ---- Southeast Asia and south China ----
    # Benguet pine: a tall straight trunk, the dark plated bark charred at the foot by the grass fires, a
    # narrow open crown of bright green tufts high up; park-like stands on steep grassy slopes
    "benguet_pine": ("conifer", "T", 4, _conifer(32, 0.7, BENGUET_BARK, BENGUET, bole=0.55, hold=0.8, taper=0.8, flare=(0.25, 0.03), stubs=[10, 0.15, 1.0], lean=0.02, sweep=0.04, wave=0.015,
                                                 zones=[(0.0, 0.08, con.CHARRED)],
                                                 crown={"whorled": True, "profile": [(0.0, 0.7), (0.3, 1.0), (0.75, 0.7), (1.0, 0.2)], "wide": 0.16, "tier": 1.3, "per": 4.0, "ragged": 0.55, "gaps": 0.15,
                                                        "rise": (-5.0, 20.0, 25.0, 45.0), "unruly": 12.0, "limb": 0.025, "bend": 1.4, "leader": 0.4},
                                                 leaf={"inner": 0.4, "spread": 0.36, "sag": -0.2, "habit": "out", "size": 0.8, "flat": 0.7, "long": 0.5, "wide": 0.04, "cover": 1.8, "twigs": True, "count": 52000},
                                                 each=[{"height": 32}, {"height": 35, "girth": 0.8, "bole": 0.62, "crown": {"wide": 0.14}},
                                                       {"height": 24, "girth": 0.5, "bole": 0.45, "lean": 0.05, "sweep": 0.08, "crown": {"wide": 0.2}},
                                                       {"height": 12, "girth": 0.25, "bole": 0.2, "zones": [(0.0, 0.12, con.CHARRED)], "crown": {"wide": 0.24, "profile": [(0.0, 0.9), (0.3, 1.0), (1.0, 0.3)]}}])),
    # Masson's pine: the pine of every poor hill in south China; a tall trunk, grey-plated below and orange-red
    # above, under an open crown of long soft yellow-green needles that flattens into a broad umbrella with age
    "masson_pine": ("conifer", "T", 4, _conifer(28, 0.7, MASSON_FOOT, MASSON, bole=0.55, hold=0.78, taper=0.8, flare=(0.2, 0.03), stubs=[6, 0.2, 1.2],
                                                zones=[(0.3, 2.0, MASSON_UPPER)], limb_colours=MASSON_UPPER["colours"], lean=0.03, sweep=0.06, wave=0.03, kinks=0.04,
                                                crown={"whorled": False, "profile": [(0.0, 0.6), (0.35, 1.0), (0.8, 0.95), (1.0, 0.5)], "wide": 0.3, "tier": 0.9, "per": 2.6, "ragged": 0.5, "gaps": 0.12,
                                                       "rise": (5.0, 30.0, 25.0, 45.0), "unruly": 14.0, "limb": 0.03, "bend": 1.4, "leader": 0.0},
                                                leaf={"inner": 0.45, "spread": 0.4, "sag": -0.1, "habit": "out", "size": 0.9, "flat": 0.6, "long": 0.55, "wide": 0.035, "cover": 1.6, "twigs": True, "count": 50000},
                                                each=[# an old umbrella pine
                                                      {"height": 28, "bole": 0.62, "crown": {"wide": 0.34, "profile": [(0.0, 0.7), (0.3, 1.0), (0.8, 0.95), (1.0, 0.6)], "rise": (15.0, 20.0, 30.0, 25.0)}},
                                                      {"height": 34, "girth": 0.8, "bole": 0.6, "crown": {"wide": 0.24}},
                                                      {"height": 20, "girth": 0.45, "bole": 0.4, "lean": 0.07, "sweep": 0.1},
                                                      # a young one on a cut-over hill: a loose bushy cone
                                                      {"height": 9, "girth": 0.2, "bole": 0.15, "zones": [(0.5, 2.0, MASSON_UPPER)], "crown": {"wide": 0.34, "profile": [(0.0, 0.85), (0.3, 1.0), (1.0, 0.3)], "rise": (10.0, 35.0, 35.0, 55.0)}}])),

    # ---- the deserts and tugai of Central Asia and Iran ----
    # turanga (Euphrates poplar): a short crooked, leaning trunk, often several, heavy twisting limbs and a
    # wide, ragged, see-through crown of grey-green leaves (narrow willow-like ones low on young shoots, broad
    # toothed ones high on old wood); gold in autumn; half-dead old trees with bare limbs at the desert edge
    "turanga_poplar": ("af_tree_broadleaf", "W", 5, each(leafy, dict(bark=EUPHRATICA_BARK, leaves=EUPHRATICA, outline="na_spread", clumps=9, cover=2.3, up=0.15, dense=1.0, gnarl=0.55, wave=0.14, lean=0.14,
                                                                       pipe=2.3, flare=0.35, twig=0.006, wood_light=0.6, crown={"clump": 0.11, "shell": 0.9, "flat": 0.5, "from": 0.85, "points": 1600}, dead=0.3,
                                                                       leaf={"shape": "oval", "long": 0.16, "wide": 0.12, "spread": 0.022, "odd": [(0.25, (98, 124, 96), "any")]}),
        dict(height=15, girth=0.9, wide=0.42, bole=0.25, skew=0.15, sag=0.2, clear=2.0, lift=0.1),
        dict(height=12, girth=0.8, wide=0.48, bole=0.22, trunks=2, fan=True, stems_spread=0.02, splay=0.35, tilt=0.08),
        # autumn on the Tarim: gold
        dict(height=14, girth=1.0, wide=0.46, bole=0.24, leaves=EUPHRATICA_GOLD, skew=-0.15, leaf={"odd": [(0.12, (180, 120, 40), "any")]}),
        # an old one where the water has gone: half its limbs dead and silver, the crown in tatters
        dict(height=11, girth=1.1, wide=0.5, bole=0.2, dead=0.65, cover=1.6, tilt=0.1, gnarl=0.6, clumps=8),
        # a young one by the river: the narrow willow-like leaves
        dict(height=8, girth=0.3, wide=0.3, bole=0.3, up=0.3, leaf={"shape": "lance", "long": 0.14, "wide": 0.04}, cover=3.4))),
    # saxaul: a small leafless-looking desert tree, thick crooked, twisted trunks splitting low, and a crown of
    # thin green jointed twigs hanging in loose curtains; alone on a gravel plain or a sand ridge
    "saxaul": ("af_tree_broadleaf", "M", 5, each(leafy, dict(bark=SAXAUL_BARK, leaves=SAXAUL, outline="na_spread", clumps=8, cover=1.3, up=0.25, dense=0.8, gnarl=0.7, wave=0.2, lean=0.2,
                                                              pipe=2.1, flare=0.5, twig=0.008, step=0.02, wood_light=0.65, crown={"clump": 0.12, "shell": 0.85, "flat": 0.7, "from": 0.8}, dead=0.35, leafy=5.0, kill=2.6,
                                                              leaf={"shape": "needle", "habit": "hang", "long": 0.2, "wide": 0.02, "droop": 0.006, "spread": 0.014}),
        dict(height=4.5, girth=0.3, wide=0.5, bole=0.2, trunks=3, fan=True, stems_spread=0.03, splay=0.45, weep=[0.5, 0.15, 0.1]),
        dict(height=6, girth=0.4, wide=0.45, bole=0.25, trunks=2, fan=True, stems_spread=0.02, splay=0.35, tilt=0.12, weep=[0.55, 0.18, 0.12]),
        dict(height=3, girth=0.22, wide=0.6, bole=0.15, trunks=4, fan=True, stems_spread=0.05, splay=0.55, weep=[0.45, 0.12, 0.1]),
        dict(height=7.5, girth=0.5, wide=0.42, bole=0.3, gnarl=0.7, skew=0.2, weep=[0.6, 0.2, 0.12]),
        # a dying old one, mostly grey wood
        dict(height=4, girth=0.35, wide=0.5, bole=0.2, trunks=2, fan=True, stems_spread=0.02, splay=0.5, dead=0.7, cover=1.2))),
    # wild pistachio: P. vera of the Kopet Dag and the Pamir-Alai foothills, a low many-stemmed tree with a
    # broad, rounded, open crown of grey-green leaves standing alone in dry grass; P. atlantica (baneh) of the
    # Zagros, a bigger tree on a short thick trunk
    "pistachio_wild": ("af_tree_broadleaf", "W", 4, each(leafy, dict(bark=PISTACHIO_BARK, leaves=PISTACHIO, outline="na_spread", clumps=14, cover=3.2, up=0.1, dense=1.2, gnarl=0.45, wave=0.1, lean=0.1,
                                                                       pipe=2.3, flare=0.35, twig=0.006, wood_light=0.55, crown={"clump": 0.12, "shell": 0.8, "flat": 0.55, "from": 0.8, "points": 2000}, dead=0.12,
                                                                       leaf={"shape": "oval", "long": 0.14, "wide": 0.09, "spread": 0.02}),
        dict(height=6, girth=0.4, wide=0.6, bole=0.15, trunks=4, fan=True, stems_spread=0.03, splay=0.5, sag=0.4, clear=0.6, lift=0.1),
        dict(height=8, girth=0.5, wide=0.55, bole=0.18, trunks=3, fan=True, stems_spread=0.02, splay=0.4, skew=0.15, sag=0.3, clear=1.0, lift=0.1),
        # autumn: orange and red
        dict(height=5, girth=0.35, wide=0.62, bole=0.14, trunks=3, fan=True, stems_spread=0.03, splay=0.5, leaves=PISTACHIO_AUTUMN, leaf={"odd": [(0.2, (170, 60, 36), "any")]}),
        # baneh, P. atlantica: a broad dome on one thick short trunk
        dict(height=12, girth=0.9, wide=0.55, bole=0.25, leaves=[(26, 44, 26), (70, 98, 56), (140, 166, 104)], cover=3.8, sag=0.3, clear=1.5, lift=0.1))),
    # Persian oak: a small, rounded, lumpy oak of the Zagros limestone, often with several stems from the old
    # root, the crown dull grey-green (the leaves woolly beneath), standing apart from its neighbours
    "persian_oak": ("af_tree_broadleaf", "W", 4, each(leafy, dict(bark=BRANTII_BARK, leaves=BRANTII, outline="round", clumps=14, cover=3.8, up=0.1, dense=1.4, gnarl=0.45, wave=0.08, lean=0.08,
                                                                    pipe=2.3, flare=0.35, twig=0.006, wood_light=0.5, crown={"clump": 0.13, "shell": 0.8, "flat": 0.55, "from": 0.85, "points": 2200}, dead=0.12,
                                                                    leaf={"shape": "lance", "long": 0.13, "wide": 0.06, "spread": 0.02, "odd": [(0.15, (150, 158, 128), "any")]}),
        dict(height=10, girth=0.6, wide=0.5, bole=0.2, skew=0.12, sag=0.3, clear=1.2, lift=0.1),
        dict(height=8, girth=0.45, wide=0.52, bole=0.15, trunks=3, fan=True, stems_spread=0.02, splay=0.35),
        # late autumn: the dry leaves held on
        dict(height=12, girth=0.7, wide=0.46, bole=0.22, leaves=BRANTII_AUTUMN, skew=-0.15),
        dict(height=6, girth=0.35, wide=0.56, bole=0.14, trunks=2, fan=True, stems_spread=0.03, splay=0.4, tilt=0.06, dead=0.25))),
    # khejri (ghaf): a crooked dark trunk and a light, feathery, grey-green crown, unlopped, its outer twigs
    # drooping; the one green tree of the Thar and of the dune fields of the Emirates
    "khejri": ("af_tree_broadleaf", "W", 4, each(leafy, dict(bark=KHEJRI_BARK, leaves=KHEJRI, outline="na_spread", clumps=16, cover=2.8, up=0.05, dense=1.0, gnarl=0.4, wave=0.12, lean=0.12,
                                                              pipe=2.3, flare=0.25, twig=0.005, wood_light=0.55, crown={"clump": 0.13, "shell": 0.8, "flat": 0.5, "from": 0.9}, dead=0.15,
                                                              leaf={**FEATHER, "habit": "hang", "long": 0.18}),
        dict(height=6, girth=0.45, wide=0.6, bole=0.35, skew=0.1, sag=0.45, clear=1.4, lift=0.12, weep=[0.4, 0.12, 0.08]),
        dict(height=5, girth=0.4, wide=0.65, bole=0.3, trunks=2, fan=True, stems_spread=0.02, splay=0.35, tilt=0.08, sag=0.5, clear=1.0, lift=0.12),
        # a ghaf of the Emirates' dunes: its crown hanging down nearly to the sand
        dict(height=7, girth=0.55, wide=0.62, bole=0.22, sag=0.6, clear=0.5, lift=0.1, weep=[0.6, 0.2, 0.15], cover=3.4),
        dict(height=4, girth=0.3, wide=0.6, bole=0.38, tilt=-0.1, gnarl=0.5, sag=0.4, clear=1.0, lift=0.12))),

    # Himalayan birch: at the treeline a short, crooked, often leaning or many-stemmed tree whose white and
    # pinkish bark peels off in papery sheets; lower down a taller straight tree; gold in autumn
    "himalayan_birch": ("af_tree_broadleaf", "T", 5, each(leafy, dict(bark=UTILIS_BARK, leaves=UTILIS, outline="na_egg", clumps=12, cover=3.0, up=0.2, dense=1.0, gnarl=0.3, wave=0.08, lean=0.08,
                                                                        pipe=2.4, flare=0.2, twig=0.006, wood_light=0.6, crown={"clump": 0.12, "shell": 0.82, "flat": 0.6, "from": 0.85, "points": 2000}, dead=0.15,
                                                                        peel=[UTILIS_PEEL, 40.0], leaf={"shape": "oval", "long": 0.12, "wide": 0.08, "spread": 0.02}),
        dict(height=16, girth=0.55, wide=0.3, bole=0.3, skew=0.1),
        dict(height=12, girth=0.45, wide=0.34, bole=0.25, trunks=2, fan=True, stems_spread=0.02, splay=0.3, leaves=UTILIS_AUTUMN),
        # at the treeline: bent by snow, leaning out from the slope
        dict(height=6, girth=0.35, wide=0.45, bole=0.2, tilt=0.18, gnarl=0.5, wave=0.14, skew=0.3, trunks=2, fan=True, stems_spread=0.02, splay=0.4, dead=0.3),
        dict(height=4, girth=0.25, wide=0.5, bole=0.15, trunks=3, fan=True, stems_spread=0.04, splay=0.5, gnarl=0.55, tilt=-0.12),
        # winter: bare, the pale bark bright
        dict(height=14, girth=0.5, wide=0.32, bole=0.28, count=0, twig=0.01, kill=2.6))),
    # tree rhododendron: a gnarled, crooked trunk with peeling reddish bark, a broad uneven crown of dark
    # glossy leathery leaves in rosettes at the twig ends; crimson from March to May
    "rhododendron_tree": ("af_tree_broadleaf", "W", 4, each(leafy, dict(bark=ARBOREUM_BARK, leaves=ARBOREUM, outline="round", clumps=12, cover=3.8, up=0.3, dense=1.5, gnarl=0.5, wave=0.12, lean=0.12,
                                                                          pipe=2.3, flare=0.3, twig=0.008, wood_light=0.5, crown={"clump": 0.13, "shell": 0.8, "flat": 0.6, "from": 0.85, "points": 2000}, dead=0.12,
                                                                          peel=[ARBOREUM_PEEL, 20.0], leaf={"shape": "lance", "long": 0.2, "wide": 0.06, "spread": 0.02}),
        dict(height=13, girth=0.6, wide=0.45, bole=0.25, skew=0.15, tufts=[220, 0.28, RHODO_RED], leaf={"odd": [(0.12, RHODO_RED, "sun")]}),
        dict(height=10, girth=0.5, wide=0.5, bole=0.2, trunks=2, fan=True, stems_spread=0.02, splay=0.4, tufts=[160, 0.26, (214, 40, 50)], leaf={"odd": [(0.1, (214, 40, 50), "sun")]}),
        # out of flower
        dict(height=14, girth=0.7, wide=0.42, bole=0.28, tilt=0.06, gnarl=0.6),
        dict(height=7, girth=0.4, wide=0.52, bole=0.18, trunks=3, fan=True, stems_spread=0.03, splay=0.45, tufts=[120, 0.24, (180, 18, 36)], leaf={"odd": [(0.1, (180, 18, 36), "sun")]}))),

    # ---- the monsoon forests of India ----
    # sal: a tall straight dark trunk and a spreading, rounded, dense crown of big glossy leaves; the new
    # leaves come in copper-red in spring; in drier forest the crown thins and yellows before it
    "sal": ("af_tree_broadleaf", "T", 4, each(leafy, dict(bark=SAL_BARK, leaves=SAL, outline="eu_broad", clumps=9, cover=4.0, up=0.1, dense=1.5, gnarl=0.35, wave=0.02, lean=0.02,
                                                           pipe=2.4, flare=0.45, wood_light=0.45, crown={"clump": 0.13, "shell": 0.9, "flat": 0.5, "from": 0.95, "points": 2400}, dead=0.08,
                                                           leaf={"shape": "oval", "long": 0.34, "wide": 0.2}),
        dict(height=28, girth=1.3, wide=0.36, bole=0.45, skew=0.2, clear=13.0),
        dict(height=32, girth=1.5, wide=0.3, bole=0.52, skew=-0.15, clear=17.0, trunks=1),
        # the spring flush: copper-red new leaves over the old
        dict(height=24, girth=1.0, wide=0.36, bole=0.42, clear=10.0, skew=0.25, leaf={"odd": [(0.35, (180, 96, 46), "sun"), (0.1, (150, 70, 36), "any")]}),
        # the dry-season look of the drier forests: thin and yellowing
        dict(height=22, girth=0.9, wide=0.36, bole=0.42, clear=9.0, skew=-0.2, leaves=SAL_DRY, cover=2.4, dead=0.15))),
    # teak: a straight pale fluted trunk, a high open crown of huge leaves, whitish flower plumes on top in
    # the monsoon; bare grey through the dry season, a few dead brown leaves hanging
    "teak": ("af_tree_broadleaf", "T", 4, each(leafy, dict(bark=TEAK_BARK, leaves=TEAK, outline="eu_fan", clumps=10, cover=3.0, up=0.25, dense=1.2, gnarl=0.35, wave=0.025, lean=0.03,
                                                            pipe=2.4, flare=0.45, wood_light=0.5, crown={"clump": 0.14, "shell": 0.88, "flat": 0.6, "from": 0.95, "points": 2000}, dead=0.1,
                                                            leaf={"shape": "oval", "long": 0.6, "wide": 0.44, "spread": 0.01}),
        dict(height=32, girth=1.1, wide=0.3, bole=0.48, skew=0.2, clear=15.0),
        # in flower: cream plumes over the top
        dict(height=28, girth=1.0, wide=0.32, bole=0.45, clear=12.0, skew=-0.2, leaf={"odd": [(0.22, (226, 222, 196), "sun")]}),
        # the dry season: bare grey crown
        dict(height=30, girth=1.0, wide=0.3, bole=0.46, count=0, twig=0.012, kill=2.6),
        dict(height=26, girth=0.9, wide=0.32, bole=0.44, clear=11.0, leaves=TEAK_DRY, cover=1.6, dead=0.3))),
    # neem: a short stout trunk and a broad, dense, rounded but lumpy crown of fine bright-to-dark green
    # feathery leaves, evergreen; the village and roadside shade tree of the plains
    "neem": ("af_tree_broadleaf", "W", 4, each(leafy, dict(bark=NEEM_BARK, leaves=NEEM, outline="round", clumps=18, cover=4.8, up=0.15, dense=1.6, gnarl=0.35, wave=0.06, lean=0.05,
                                                            pipe=2.4, flare=0.35, wood_light=0.45, crown={"clump": 0.12, "shell": 0.82, "flat": 0.6, "from": 0.85, "points": 2400}, dead=0.08,
                                                            leaf={**FEATHER, "long": 0.3, "wide": 0.12}),
        dict(height=16, girth=0.9, wide=0.46, bole=0.22, skew=0.1, sag=0.3, clear=2.0, lift=0.1),
        dict(height=18, girth=1.0, wide=0.42, bole=0.26, trunks=2, fan=True, stems_spread=0.015, splay=0.3),
        dict(height=12, girth=0.6, wide=0.5, bole=0.2, tilt=0.05, sag=0.35, clear=1.6, lift=0.1),
        # in spring flower: a haze of tiny cream flowers over it
        dict(height=15, girth=0.8, wide=0.46, bole=0.24, leaf={"odd": [(0.15, (220, 222, 190), "sun")]}))),

    # a big old wild-grown village mango: a short massive dark trunk and a huge, dense, very dark green dome
    # about as wide as it is tall, lumpy, its lowest limbs sweeping down; the new leaves bronze-red at the tips
    "mango_tree": ("as_tree_broadleaf", "W", 4, each(leafy, dict(bark=MANGO_BARK, leaves=MANGO, outline="eu_broad", clumps=18, cover=5.5, up=0.1, dense=1.9, gnarl=0.35, wave=0.05, lean=0.05,
                                                                   pipe=2.4, flare=0.45, wood_light=0.4, crown={"clump": 0.12, "shell": 0.85, "flat": 0.6, "from": 0.8, "points": 2600}, dead=0.05,
                                                                   leaf={"shape": "lance", "long": 0.4, "wide": 0.12, "habit": "hang", "odd": [(0.05, MANGO_FLUSH, "sun")]}),
        dict(height=20, girth=1.4, wide=0.52, bole=0.15, skew=0.12, sag=0.45, clear=1.5, lift=0.1),
        dict(height=25, girth=1.7, wide=0.48, bole=0.18, trunks=2, fan=True, stems_spread=0.015, splay=0.3, sag=0.4, clear=2.0, lift=0.08),
        # a new flush: whole sprays of limp bronze-red young leaves over the top
        dict(height=16, girth=1.1, wide=0.55, bole=0.14, sag=0.5, clear=1.0, lift=0.1, leaf={"odd": [(0.3, MANGO_FLUSH, "sun"), (0.08, (120, 40, 40), "any")]}),
        dict(height=28, girth=1.9, wide=0.44, bole=0.2, skew=-0.15, sag=0.35, clear=2.5, lift=0.08))),
    # peepal (sacred fig): a pale grey, smooth, fluted and buttressed trunk, often several fused, long pale limbs
    # and a broad, open, irregular crown of heart-shaped leaves on long stalks, ever moving; a few air roots
    "peepal": ("as_tree_broadleaf", "W", 4, each(leafy, dict(bark=PEEPAL_BARK, leaves=PEEPAL, outline="na_spread", clumps=16, cover=3.8, up=0.15, dense=1.4, gnarl=0.35, wave=0.06, lean=0.06,
                                                              pipe=2.4, flare=0.9, wood_light=0.55, crown={"clump": 0.13, "shell": 0.82, "flat": 0.55, "from": 0.85, "points": 2400}, dead=0.06,
                                                              leaf={"shape": "as_heart", "long": 0.3, "wide": 0.2, "habit": "hang", "spread": 0.02}),
        dict(height=24, girth=2.2, wide=0.55, bole=0.2, trunks=2, fan=True, stems_spread=0.01, splay=0.35, buttress=[2.5, 2.2, 5], drops=6, sag=0.3, clear=3.0, lift=0.1),
        dict(height=20, girth=1.8, wide=0.58, bole=0.18, skew=0.2, buttress=[2.0, 1.8, 5], drops=4, sag=0.35, clear=2.5, lift=0.1),
        # the dry season's short leafless spell: a few old leaves and the pink new ones coming
        dict(height=26, girth=2.4, wide=0.5, bole=0.22, buttress=[3.0, 2.6, 6], drops=8, cover=1.6, leaves=[(90, 50, 40), (160, 100, 80), (214, 160, 130)]),
        dict(height=16, girth=1.2, wide=0.6, bole=0.16, trunks=3, fan=True, stems_spread=0.02, splay=0.45, buttress=[1.5, 1.4, 4], drops=3, tilt=0.05))),

    # ---- the Sundarbans ----
    # sundari: a straight tree of the tidal forest, buttressed at the foot, with a dense dark rounded crown of
    # leathery leaves silvery beneath, standing over a field of pencil-thin breathing roots in the mud
    "sundari": ("as_tree_broadleaf", "T", 4, each(leafy, dict(bark=SUNDARI_BARK, leaves=SUNDARI, outline="eu_tall_dome", clumps=12, cover=4.4, up=0.2, dense=1.6, gnarl=0.3, wave=0.03, lean=0.04,
                                                               pipe=2.4, flare=0.3, wood_light=0.45, crown={"clump": 0.12, "shell": 0.85, "flat": 0.55, "from": 0.9, "points": 2200}, dead=0.08,
                                                               leaf={"shape": "oval", "long": 0.24, "wide": 0.12, "odd": [(0.15, (150, 164, 140), "any")]}),
        dict(height=18, girth=0.6, wide=0.3, bole=0.38, buttress=[1.2, 1.0, 5], pegs=[260, 6.0, 0.5], clear=6.0),
        dict(height=22, girth=0.7, wide=0.26, bole=0.42, buttress=[1.5, 1.2, 6], pegs=[300, 7.0, 0.5], skew=0.15, clear=8.0),
        dict(height=14, girth=0.45, wide=0.34, bole=0.3, buttress=[0.9, 0.8, 4], pegs=[220, 5.0, 0.45], tilt=0.06, clear=4.0),
        # a stunted one of the saltier west: crooked, thin-crowned, a dead top
        dict(height=9, girth=0.35, wide=0.36, bole=0.3, gnarl=0.5, wave=0.1, dead=0.4, cover=2.6, pegs=[180, 4.0, 0.4], buttress=[0.6, 0.6, 4]))),

    # ---- the rain forests of Southeast Asia and Sri Lanka ----
    # dipterocarp emergent (Dipterocarpus, Shorea, Dryobalanops): a pale, straight, unbranched column far above
    # the canopy, plank buttresses at the foot, and a crown of a few great rounded heads of foliage like a
    # cauliflower, high above everything else
    "dipterocarp": ("as_tree_broadleaf", "T", 4, each(leafy, dict(bark=DIPTERO_BARK, leaves=DIPTERO, outline="sa_cap", clumps=8, cover=4.6, up=0.15, dense=1.7, gnarl=0.3, wave=0.008, lean=0.008,
                                                                   pipe=2.6, step=0.009, flare=0.6, wood_light=0.55, crown={"clump": 0.085, "shell": 0.95, "flat": 0.7, "points": 3200, "from": 0.98}, dead=0.04, kill=2.4,
                                                                   leaf={"shape": "oval", "long": 0.4, "wide": 0.22}),
        dict(height=55, girth=2.0, wide=0.3, bole=0.72, buttress=[5.5, 4.5, 6], lianas=1),
        dict(height=64, girth=2.4, wide=0.28, bole=0.75, buttress=[6.5, 5.5, 7], lianas=1, skew=0.2),
        dict(height=46, girth=1.6, wide=0.32, bole=0.68, buttress=[4.5, 4.0, 5], lianas=2, skew=-0.2),
        # in the brief leaf change: the crown thin and coppery
        dict(height=58, girth=2.2, wide=0.3, bole=0.72, buttress=[6.0, 5.0, 6], cover=2.4, leaves=[(80, 46, 26), (150, 100, 60), (206, 160, 110)], leaf={"odd": [(0.3, (60, 100, 40), "any")]}))),
    # rubber (Hevea): a crop, grown in rows; each tree a straight smooth grey trunk under a high, fairly narrow,
    # open crown of three-fingered leaves, untapped and at its wild height; in the dry season it "winters",
    # the leaves turning orange-red and falling
    "rubber_tree": ("as_tree_broadleaf", "T", 4, each(leafy, dict(bark=HEVEA_BARK, leaves=HEVEA, outline="af_upright", clumps=11, cover=3.4, up=0.35, dense=1.3, gnarl=0.3, wave=0.03, lean=0.03,
                                                                   pipe=2.4, flare=0.3, wood_light=0.5, crown={"clump": 0.12, "shell": 0.85, "flat": 0.6, "from": 0.95, "points": 2000}, dead=0.08,
                                                                   leaf={"shape": "jp_hand", "long": 0.4, "wide": 0.4}),
        dict(height=28, girth=0.6, wide=0.24, bole=0.4, clear=9.0),
        dict(height=34, girth=0.75, wide=0.22, bole=0.45, clear=13.0, skew=0.15),
        dict(height=25, girth=0.55, wide=0.26, bole=0.38, clear=8.0, tilt=0.04, skew=-0.2),
        # wintering
        dict(height=30, girth=0.65, wide=0.24, bole=0.42, clear=10.0, leaves=HEVEA_WINTER, cover=1.8, leaf={"odd": [(0.2, (90, 120, 50), "any")]}))),

    # casuarina (Casuarina equisetifolia of the sandy coasts, C. junghuhniana of the high Javan volcanoes): a
    # tall, open, pine-like tree that is no pine, a straight or wind-bent trunk and an irregular, see-through
    # crown of grey-green jointed twigs hanging in soft tassels, the limbs showing through
    "casuarina": ("conifer", "T", 4, _conifer(24, 0.6, CASUARINA_CON, CASUARINA, bole=0.3, hold=0.75, taper=0.8, flare=(0.25, 0.035), stubs=[8, 0.1, 1.0], lean=0.02, wave=0.02, kinks=0.04,
                                              crown={"whorled": False, "profile": [(0.0, 0.7), (0.25, 1.0), (0.7, 0.7), (1.0, 0.15)], "wide": 0.16, "tier": 0.75, "per": 3.6, "ragged": 0.6, "gaps": 0.12,
                                                     "rise": (5.0, 15.0, 30.0, 45.0), "unruly": 16.0, "limb": 0.03, "bend": 1.3, "leader": 0.3, "dead": 0.6},
                                              leaf={"inner": 0.3, "spread": 0.4, "sag": 0.1, "hang": 0.7, "habit": "weep", "fall": 0.8, "size": 0.9, "flat": 0.6, "long": 0.55, "wide": 0.025, "cover": 1.9, "twigs": True, "count": 56000, "contrast": 1.2},
                                              each=[{"height": 24},
                                                    # on the beach, pushed over by the sea wind
                                                    {"height": 16, "girth": 0.5, "lean": 0.12, "sweep": 0.12, "crown": {"wide": 0.2, "flag": (1.0, 0.6)}},
                                                    {"height": 28, "girth": 0.7, "bole": 0.4, "crown": {"wide": 0.14}},
                                                    # cemara gunung on a volcano's grassy slope: gnarled, open, the crown in ragged tiers
                                                    {"height": 18, "girth": 0.6, "bole": 0.35, "kinks": 0.08, "crown": {"wide": 0.22, "gaps": 0.3, "tier": 1.3, "profile": [(0.0, 0.8), (0.4, 1.0), (1.0, 0.4)]}}])),
    # Chinese tallow: a small spreading tree of south China's valleys and field edges, a short trunk and an
    # uneven rounded crown of fluttering diamond-shaped leaves, scarlet, orange and purple in autumn
    "chinese_tallow": ("af_tree_broadleaf", "W", 4, each(leafy, dict(bark=TALLOW_BARK, leaves=TALLOW, outline="round", clumps=14, cover=3.6, up=0.2, dense=1.3, gnarl=0.4, wave=0.08, lean=0.08,
                                                                       pipe=2.4, flare=0.3, twig=0.006, wood_light=0.5, crown={"clump": 0.13, "shell": 0.82, "flat": 0.6, "from": 0.85, "points": 2000}, dead=0.1,
                                                                       leaf={"shape": "oval", "long": 0.12, "wide": 0.11, "spread": 0.02}),
        dict(height=12, girth=0.5, wide=0.46, bole=0.25, skew=0.15),
        dict(height=10, girth=0.45, wide=0.5, bole=0.2, trunks=2, fan=True, stems_spread=0.02, splay=0.35),
        # autumn: scarlet, orange and purple together
        dict(height=11, girth=0.5, wide=0.48, bole=0.22, leaves=TALLOW_AUTUMN, leaf={"odd": [(0.2, (110, 30, 70), "any"), (0.15, (230, 170, 50), "sun")]}),
        dict(height=14, girth=0.6, wide=0.42, bole=0.28, leaves=TALLOW_AUTUMN, cover=2.4, tilt=0.05, leaf={"odd": [(0.3, (90, 24, 60), "any")]}))),
    # ---- the three trees of 2026-12-11 (Muse's reviewed research and Jim's photographs) ----
    "indian_banyan": ("as_banyan", "W", 4, each(leafy, dict(bark=BENGHAL_BARK, root=BENGHAL_ROOT, leaves=BENGHAL, outline="dome", clumps=40, cover=6.5, up=0.0, dense=2.0, gnarl=0.25, wave=0.06,
                                                           pipe=2.9, flare=0.35, wood_light=0.35, crown={"clump": 0.1, "shell": 0.85, "from": 1.0, "flat": 0.45}, dead=0.0,
                                                           leaf={"long": 0.34, "wide": 0.2, "odd": [(0.003, BENGHAL_FIG, "sun")]}),
        dict(height=20, girth=2.6, wide=1.0, bole=0.28, trunks=3, fan=True, stems_spread=0.02, splay=0.12, clear=3.5, sag=0.5, lift=0.06, pillars=6, cords=40, flutes=[0.07, 0.5, 7], skew=0.12),
        dict(height=23, girth=3.0, wide=0.85, bole=0.3, trunks=2, fan=True, stems_spread=0.015, splay=0.1, clear=4.5, sag=0.4, lift=0.08, pillars=4, cords=30, flutes=[0.07, 0.5, 6], skew=-0.2),
        dict(height=17, girth=2.0, wide=0.95, bole=0.26, trunks=3, fan=True, stems_spread=0.02, splay=0.14, clear=3.0, sag=0.55, lift=0.05, pillars=8, cords=50, flutes=[0.07, 0.5, 7], tilt=0.05),
        dict(height=15, girth=1.4, wide=0.8, bole=0.3, clear=2.8, sag=0.4, lift=0.08, pillars=1, cords=24, flutes=[0.07, 0.5, 5], skew=0.3, tilt=-0.06, outline="round", clumps=24))),
    "monkeypod": ("as_tree_broadleaf", "W", 4, each(leafy, dict(bark=MONKEYPOD_BARK, leaves=MONKEYPOD, outline="na_flat", clumps=40, cover=3.4, up=-0.05, dense=1.0, gnarl=0.3, wave=0.05, lean=0.05,
                                                               pipe=2.8, flare=0.5, wood_light=0.55, crown={"clump": 0.1, "shell": 0.9, "flat": 0.3, "from": 0.9, "points": 3200}, dead=0.06,
                                                               leaf=dict(FEATHER, long=0.45, wide=0.17)),
        dict(height=20, girth=1.5, wide=0.95, bole=0.2, sag=1.2, clear=1.4, lift=0.12, tilt=0.05, skew=0.15),
        dict(height=23, girth=1.9, wide=0.9, bole=0.18, sag=1.0, clear=1.6, lift=0.1, tilt=-0.07, skew=-0.2, trunks=2, fan=True, stems_spread=0.01, splay=0.35),
        dict(height=17, girth=1.1, wide=0.85, bole=0.22, sag=0.9, clear=1.8, lift=0.12, tilt=0.09, leaf={"odd": [(0.12, MONKEYPOD_PUFF, "sun")]}),
        dict(height=24, girth=2.0, wide=1.15, bole=0.16, sag=1.2, clear=1.3, lift=0.1, tilt=0.04, skew=0.25, dead=0.14))),
    "plumeria": ("as_candelabra", "M", 4, {"shapes": PLUMERIAS, "bark": PLUMERIA_BARK, "flowers": [WHITE_EYE, PINK_EYE],
                                           "head": {"kind": "cabbage", "across": 1.0, "leaves": 20, "colours": PLUMERIA_LEAF, "dead": PLUMERIA_DEAD, "open": 1.9, "narrow": 0.34, "collar": 0.03}}),
}
