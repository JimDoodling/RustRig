"""The trees of Africa: the baobabs, the thorn trees of the Sahel, the plains and the Kalahari, the parkland
trees kept over the fields of the Sudan savanna, the woodland trees of the Guinea savanna, miombo and mopane,
the giants, the limbali and the umbrella tree of the Congo forest, the sausage tree, the small trees of the
Kalahari and the Karoo, the cedar, argan, cork oak and tamarisk of the north, the tree heath and juniper of
the Ethiopian and East African mountains, and the blue gums of the highland woodlots.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). Broadleaved kinds are made with na_broadleaf's leafy and each, so every picture of a
kind is a tree of its own (an age, a season or a look); the cedar and the Aleppo pine use na_conifers' conifer
painter and its tree() settings; the blue gum is plants.py's gum at its wild height.

Two painters are this module's own:
  "af_tree_broadleaf" grows a tree as sa_trees' sa_tree_broadleaf does (wood.py's skeleton, limbs, bark and
  leaves, with na_broadleaf's lean and sag and sa_trees' ombú foot, peeling bark and weeping twigs) and adds
  what these trees have: a baobab's barrel ("barrel": [half its width at the ground, at the top of the bole,
  how far it bellies out between], metres), hanging fruit ("pods": [how many, "sausage" | "ball" | "gourd" |
  "pod", their length, the cord they hang on, colours]: the sausage tree's sausages, the néré's red balls,
  the baobab's velvet gourds, the camelthorn's grey ears), a whistling thorn's ant galls ("galls": [how many,
  their radius, colours]), white thorns in pairs ("thorns": [pairs to a metre of twig, their length, colour]),
  beard lichen hanging from the limbs in fine tassels ("lichen") and flower pompoms (na_broadleaf's tufts).
  "af_tree_musanga" grows Africa's umbrella tree as af_tree_broadleaf does (a straight pale trunk, level tiers
  of limbs and a shallow, dense, flat-domed parasol of huge hand-shaped leaves, the "af_parasol" outline) and
  stands it on stilt roots (forms.prop_roots).

Sizes are real, in metres, from Muse's reviewed table (muse-bridge/reviewed/2026-12-10-africa-plants-side-on-
v2.csv and .md, with the critics' notes) where it gives them: baobab 18 m, to 25 (SANBI: "seldom exceed 25 m";
its crown width is unverified, so mine are judged from photographs, about as wide as the tree is tall on an
old one); the wadi acacia (V. tortilis raddiana) 10 m, 4-20 m (FAO EcoCrop), the plains umbrella thorn 12 m
(6-12, Kew 4-21); whistling thorn 3 m, to 6; fever tree 20 m (15-25, SANBI); camelthorn 12 m with a crown
to 18 m (African Plant Database; IUCN 8-12 m), the big ones on old river beds; Senegalia senegal 7 m;
Faidherbia 15-20 m, to 30 (ICRAF); Balanites 10 m; shea 12 m; néré 20 m (PROTA: crown wide-spreading and
umbrella-shaped); Isoberlinia doka 15 m (10-20) and Daniellia oliveri 20 m (9-25); sapele 45 m, 60 reported
in Ghana; limbali 35 m as a stand's canopy, to 45; Musanga 20 m (18-45); Kigelia 18 m with a 20 m crown
(SANBI); miombo (Brachystegia, Julbernardia) 15 m in a 10-20 m canopy; mopane 12 m (5-12, to 20; and the 1-3
m scrub of the clays); shepherd's tree 7 m (SANBI); silver cluster-leaf 9 m (SANBI, to 23); karee 7 m by 7 m
(SANBI); Tamarix aphylla 10 m, to 18; tree heath 8 m at about 3,200 m with 1-3 m scrub above it (KBA Bale);
Juniperus procera 30 m (ICRAF: 30-35, to 50); Eucalyptus globulus 45 m wild (the woodlots are cut far
younger, but the rule is the wild height). Not in the table, and so my own judgement from the literature I
know and photographs: Adansonia grandidieri 25-30 m with a trunk about 3 m thick; sweet thorn 6-12 m; Atlas
cedar 30-40 m; argan 8-10 m; cork oak 15-20 m; a wild-grown old olive 8-12 m with a crown about as wide (the
grove trees are pruned far lower; these are drawn at the height the tree reaches unpruned); Aleppo pine
15-25 m (20 m drawn as typical of the Tell hills). The baobab's trunk is drawn as a near-straight column 5-6
m through on an old tree (photographs of Adansonia digitata: the trunk hardly bellies, and the limbs leave
it abruptly, short and thick). Crown widths not given, trunk girths and every colour are my
judgement from what the trees look like in photographs."""
import numpy as np

import forms
import jp_broadleaf as jp
import na_broadleaf as na
import na_conifers as con
import plants
import sa_trees as sa
import wood
from na_broadleaf import each, leafy
from paint import Plant

# ---- crown outlines of this module's own (width at each height, 0 lowest leaves to 1 top) ----

def _outline(*points):
    """A crown outline through these (height share, width share) points."""
    ts, ws = np.array(points, np.float64).T
    return lambda t: np.interp(t, ts, ws)


# a thorn tree's flat top: almost nothing low down, a thin plate of foliage wide and level at the top
wood.CROWNS.setdefault("af_plate", _outline((0.0, 0.0), (0.45, 0.0), (0.55, 0.55), (0.7, 0.92), (0.86, 1.0), (0.95, 0.8), (1.0, 0.3)))
# the same in two layers, a narrower one under the wide top, with a gap between them
wood.CROWNS.setdefault("af_tiers", _outline((0.0, 0.0), (0.2, 0.0), (0.26, 0.5), (0.36, 0.66), (0.44, 0.4), (0.48, 0.0), (0.62, 0.0),
                                            (0.68, 0.7), (0.82, 1.0), (0.94, 0.85), (1.0, 0.3)))
# a broad flat-topped crown, wider than deep: the miombo's and the néré's
wood.CROWNS.setdefault("af_flat", _outline((0.0, 0.35), (0.3, 0.85), (0.55, 1.0), (0.8, 0.9), (0.95, 0.55), (1.0, 0.2)))
# a narrow upright crown, widest a third of the way up: mopane and the fever tree's
wood.CROWNS.setdefault("af_upright", _outline((0.0, 0.3), (0.3, 0.85), (0.55, 1.0), (0.8, 0.8), (1.0, 0.25)))

# Musanga's umbrella: a shallow, dense, flat-domed parasol, widest a little above its foot, its rim drooping
wood.CROWNS.setdefault("af_parasol", _outline((0.0, 0.55), (0.18, 0.92), (0.38, 1.0), (0.62, 0.88), (0.82, 0.6), (0.95, 0.3), (1.0, 0.1)))

# a mopane leaf: two kidney-shaped leaflets joined at their foot, spread like a butterfly's wings
wood._LEAF_SHAPES.setdefault("af_butterfly", np.array([
    [0.0, 0.0], [0.25, 0.38], [0.6, 0.55], [0.92, 0.46], [1.0, 0.25], [0.78, 0.04], [1.0, -0.25], [0.92, -0.46], [0.6, -0.55], [0.25, -0.38]]))

# ---- bark: dark, middle, sunlit; marks are what it is like close up (see wood._bark_marks) ----
# baobab: smooth grey to coppery-grey, soft and folded; marks short and soft (it is drawn big)
BAOBAB_BARK = {"colours": [(92, 84, 78), (150, 138, 128), (200, 190, 178)], "marks": ("fleck", [(118, 108, 100), (172, 160, 148), (136, 118, 104)], 0.8)}
GRANDIDIER_BARK = {"colours": [(104, 72, 60), (166, 124, 104), (212, 176, 156)], "marks": ("fleck", [(140, 100, 84), (190, 152, 132)], 0.6)}
TORTILIS_BARK = {"colours": [(38, 34, 30), (80, 72, 62), (124, 114, 100)], "marks": ("streak", [(24, 22, 20), (100, 92, 80)], 1.5)}
DREPANOLOBIUM_BARK = {"colours": [(34, 30, 28), (72, 64, 58), (114, 104, 94)], "marks": ("streak", [(22, 20, 18), (96, 88, 80)], 1.2)}
# fever tree: smooth and powdery, sulphur yellow-green from top to foot
FEVER_BARK = {"colours": [(112, 120, 44), (182, 188, 82), (226, 230, 136)], "marks": ("fleck", [(150, 158, 64), (210, 214, 120), (166, 160, 76)], 0.5)}
CAMEL_BARK = {"colours": [(28, 24, 20), (64, 54, 46), (104, 92, 80)], "marks": ("streak", [(14, 12, 10), (88, 76, 66), (46, 38, 32)], 2.2)}
# the dead camelthorns of Deadvlei: scorched almost black, the limbs bleached grey at their tips
DEADVLEI_BARK = {"colours": [(24, 20, 18), (52, 44, 38), (92, 82, 74)], "marks": ("streak", [(12, 10, 10), (110, 100, 90)], 1.6)}
SENEGAL_BARK = {"colours": [(70, 64, 56), (128, 120, 106), (176, 168, 152)], "marks": ("streak", [(48, 44, 38), (152, 144, 128)], 1.2)}
FAIDHERBIA_BARK = {"colours": [(104, 98, 88), (168, 162, 148), (218, 212, 198)], "marks": ("streak", [(126, 120, 108), (196, 190, 176)], 1.0)}
BALANITES_BARK = {"colours": [(56, 54, 50), (108, 104, 96), (158, 154, 144)], "marks": ("streak", [(34, 32, 30), (134, 130, 120)], 1.8)}
# shea: thick dark corky bark in deep square blocks, fire-proof
SHEA_BARK = {"colours": [(28, 24, 22), (62, 54, 48), (104, 94, 84)], "marks": ("fleck", [(14, 12, 10), (40, 34, 30), (92, 84, 76)], 8.0)}
NERE_BARK = {"colours": [(44, 36, 30), (94, 80, 68), (140, 126, 110)], "marks": ("streak", [(28, 22, 18), (118, 104, 90)], 1.4)}
ISOBERLINIA_BARK = {"colours": [(70, 66, 60), (128, 122, 112), (180, 174, 162)], "marks": ("fleck", [(44, 40, 36), (150, 144, 132)], 3.0)}
DANIELLIA_BARK = {"colours": [(108, 104, 96), (176, 172, 162), (226, 222, 212)], "marks": ("patch", [(196, 190, 176), (150, 144, 134), (214, 200, 180)], 0.4)}
SAPELE_BARK = {"colours": [(66, 56, 48), (122, 108, 94), (170, 156, 138)], "marks": ("fleck", [(48, 40, 34), (150, 134, 116), (100, 86, 74)], 1.2)}
LIMBALI_BARK = {"colours": [(70, 60, 52), (128, 116, 102), (176, 164, 148)], "marks": ("fleck", [(52, 44, 38), (150, 140, 126)], 0.8)}
MUSANGA_TRUNK = [(116, 112, 100), (180, 176, 162), (222, 218, 204)]
MUSANGA = [(14, 38, 18), (46, 88, 38), (116, 156, 76)]
MUSANGA_UNDER = [(70, 84, 66), (128, 144, 120), (186, 198, 176)]
KIGELIA_BARK = {"colours": [(76, 72, 66), (136, 130, 120), (186, 180, 168)], "marks": ("patch", [(112, 106, 98), (160, 154, 144), (100, 96, 88)], 0.5)}
MIOMBO_BARK = {"colours": [(48, 44, 40), (98, 92, 84), (146, 140, 130)], "marks": ("streak", [(30, 28, 26), (122, 116, 106)], 1.6)}
MOPANE_BARK = {"colours": [(46, 44, 42), (96, 92, 86), (146, 142, 134)], "marks": ("streak", [(26, 24, 22), (122, 118, 110), (64, 60, 56)], 2.2)}
# shepherd's tree: a pale, nearly white trunk, smooth, with dark mottling
BOSCIA_BARK = {"colours": [(140, 136, 126), (208, 204, 192), (244, 242, 232)], "marks": ("patch", [(176, 170, 156), (120, 116, 108), (226, 222, 210)], 0.5)}
TERMINALIA_BARK = {"colours": [(48, 40, 34), (96, 84, 72), (144, 130, 114)], "marks": ("streak", [(30, 24, 20), (122, 108, 94)], 1.8)}
KARROO_BARK = {"colours": [(40, 28, 24), (84, 62, 50), (130, 104, 88)], "marks": ("streak", [(24, 16, 14), (110, 86, 70)], 1.6)}
KAREE_BARK = {"colours": [(30, 26, 24), (64, 56, 50), (104, 94, 86)], "marks": ("streak", [(18, 16, 14), (86, 76, 68)], 1.6)}
ARGAN_BARK = {"colours": [(50, 44, 40), (100, 90, 80), (150, 140, 126)], "marks": ("streak", [(30, 26, 24), (126, 116, 102), (72, 64, 58)], 1.4)}
# cork oak: a thick pale grey corky coat in deep fissures; where it has been stripped the trunk is bare and
# brick red-brown, darkening over the years
CORK_OAK_BARK = {"colours": [(72, 66, 58), (138, 128, 114), (190, 180, 164)], "marks": ("fleck", [(40, 36, 32), (96, 88, 78), (176, 166, 150)], 7.0)}
STRIPPED_CORK = [(110, 40, 22), (176, 76, 42), (214, 120, 76)]
TAMARISK_BARK = {"colours": [(46, 40, 36), (94, 84, 76), (140, 130, 118)], "marks": ("streak", [(28, 24, 22), (118, 108, 96)], 1.8)}
# olive: smooth grey when young; an old trunk is grey, deeply fluted, twisted and split, often hollow
OLIVE_BARK = {"colours": [(54, 52, 48), (118, 114, 106), (172, 168, 158)], "marks": ("streak", [(38, 36, 34), (146, 142, 132), (90, 86, 80)], 1.8)}
# Aleppo pine: smooth silver-grey on the young limbs, grey-brown and fissured on the old trunk, the upper
# trunk and limbs of an old tree reddish-brown
ALEPPO_BARK = con.plated([(52, 46, 44), (110, 102, 96), (160, 152, 144)], [(130, 120, 112), (148, 138, 128), (96, 88, 82)], 0.7, deep=(34, 28, 26))
ALEPPO_UPPER = con.bark([(96, 66, 54), (146, 110, 90), (192, 160, 136)],
                        ("patch", [(184, 126, 92), (140, 90, 66), (200, 150, 116)], 5.0, (0.06, 0.16), (0.025, 0.05)),
                        ("cross", [(100, 54, 38)], 5.0, (0.03, 0.08), (0.008, 0.014)))
HEATH_BARK = {"colours": [(54, 40, 32), (102, 80, 64), (150, 124, 102)], "marks": ("streak", [(34, 24, 20), (128, 104, 84)], 1.4)}
# conifers (na_conifers bark): short, soft marks only, these are drawn big
BLUE_GUM_BARK = {"colours": [(130, 126, 114), (196, 192, 178), (236, 232, 218)], "marks": ("streak", [(150, 140, 120), (110, 104, 96), (214, 196, 170), (176, 150, 120)], 1.3)}
CEDAR_BARK = con.plated([(46, 42, 40), (96, 90, 84), (146, 140, 130)], [(112, 106, 98), (128, 122, 114), (86, 80, 74)], 0.8, deep=(28, 26, 24))
JUNIPER_WOOD = {"colours": [(70, 46, 34), (128, 92, 70), (176, 140, 112)], "marks": ("streak", [(48, 30, 22), (170, 132, 104)], 1.4)}
JUNIPER_BARK = con.bark([(70, 46, 34), (128, 92, 70), (176, 140, 112)],
                        ("line", [(48, 30, 22), (96, 66, 50)], 7.0, (0.25, 0.7), (0.02, 0.04)), ("line", [(170, 132, 104), (196, 162, 132)], 5.0, (0.2, 0.6), (0.02, 0.035)))

# ---- leaves: dark, middle, sunlit ----
BAOBAB = [(24, 46, 20), (74, 112, 48), (150, 182, 90)]
GRANDIDIER = [(22, 44, 22), (68, 104, 50), (144, 172, 96)]
TORTILIS = [(38, 50, 28), (96, 116, 62), (164, 180, 110)]
RADDIANA = [(48, 56, 36), (112, 124, 80), (176, 184, 132)]
DREPANOLOBIUM = [(30, 46, 26), (82, 108, 58), (150, 172, 104)]
FEVER = [(40, 58, 28), (96, 122, 58), (164, 186, 104)]
CAMEL = [(46, 56, 42), (106, 120, 92), (172, 182, 150)]
SENEGAL = [(40, 52, 30), (98, 118, 66), (166, 180, 114)]
FAIDHERBIA = [(40, 56, 44), (98, 120, 96), (166, 184, 156)]
BALANITES = [(34, 46, 30), (88, 106, 66), (156, 170, 118)]
SHEA = [(16, 38, 18), (54, 94, 42), (128, 166, 82)]
NERE = [(18, 42, 18), (60, 104, 44), (136, 176, 84)]
ISOBERLINIA = [(18, 38, 20), (58, 92, 44), (128, 158, 84)]
DANIELLIA_FLUSH = [(90, 46, 34), (170, 108, 72), (224, 170, 122)]
CONGO = [(8, 28, 14), (32, 72, 32), (98, 140, 66)]
CONGO_PALE = [(26, 44, 20), (80, 110, 50), (156, 180, 96)]
LIMBALI = [(4, 20, 10), (20, 52, 24), (70, 104, 52)]
LIMBALI_FLUSH = [(110, 34, 40), (196, 92, 96), (240, 166, 160)]
KIGELIA = [(14, 36, 16), (48, 90, 38), (120, 162, 76)]
MIOMBO = [(14, 38, 18), (50, 96, 40), (124, 168, 80)]
MIOMBO_FLUSH = [(90, 20, 22), (168, 56, 40), (226, 124, 72)]
MIOMBO_WINE = [(70, 16, 30), (138, 40, 54), (200, 96, 92)]
MIOMBO_DRY = [(116, 80, 24), (186, 140, 50), (232, 200, 110)]
MOPANE = [(30, 52, 22), (86, 122, 50), (164, 192, 96)]
MOPANE_AUTUMN = [(110, 70, 22), (184, 132, 44), (232, 190, 96)]
BOSCIA = [(26, 38, 28), (70, 88, 66), (140, 156, 126)]
TERMINALIA = [(60, 74, 64), (122, 138, 120), (184, 196, 176)]
KARROO = [(26, 46, 22), (74, 108, 50), (146, 178, 94)]
KAREE = [(20, 36, 22), (58, 86, 52), (128, 152, 104)]
ARGAN = [(16, 36, 18), (50, 86, 40), (118, 152, 76)]
CORK_OAK = [(14, 30, 18), (44, 72, 40), (110, 136, 84)]
TAMARISK = [(52, 64, 56), (108, 126, 110), (176, 190, 170)]
HEATH = [(26, 40, 26), (70, 92, 56), (140, 158, 104)]
USNEA = [(104, 118, 96), (152, 166, 136), (196, 206, 178)]
CEDAR = [(16, 34, 34), (50, 86, 82), (124, 156, 146)]
OLIVE = [(46, 58, 46), (110, 124, 104), (180, 190, 168)]
ALEPPO = [(36, 58, 30), (88, 120, 62), (162, 186, 112)]
AF_JUNIPER = [(8, 22, 14), (28, 54, 32), (80, 108, 66)]

DRY_LEAF = (156, 120, 70)
YELLOW_PUFF = (250, 210, 40)
CREAM_PUFF = (240, 232, 196)
WHITE_THORN = (236, 232, 222)
GALL = [(30, 20, 26), (72, 52, 58), (130, 112, 112)]
SAUSAGE = [(56, 52, 44), (106, 98, 84), (160, 150, 130)]
NERE_BALL = [(120, 14, 14), (204, 40, 28), (246, 108, 60)]
GOURD = [(94, 96, 74), (152, 154, 126), (204, 204, 178)]
EAR = [(84, 80, 72), (146, 140, 128), (196, 190, 176)]
KIGELIA_FLOWER = (120, 20, 30)


# ---- the af_tree_broadleaf painter ----

def tree(rng: np.random.Generator, spec: dict) -> Plant:
    """One tree: grown as sa_trees.tree grows one, with a baobab's barrel, hanging fruit, ant galls, thorns,
    beard lichen or flower tufts if its settings name them."""
    spec = na._picture(spec)
    plant = Plant()
    height = spec["height"] * rng.uniform(0.96, 1.04)
    trunks = spec.get("trunks", 1)
    nodes, parents = wood._skeleton(jp._Fanned(rng, trunks) if spec.get("fan") and trunks > 1 else rng, spec, height)
    nodes = na._bent(rng, nodes, spec, height)
    if spec.get("weep"):
        nodes, parents = sa._weep(rng, nodes, parents, spec, height)
    radii, carried = wood._thickness(nodes, parents, spec, height)
    if spec.get("barrel"):
        _barrel(nodes, parents, radii, spec, height)
    leaves = wood._leaves(rng, nodes, parents, radii, carried, spec, height)
    clear = spec.get("clear", 0.0)
    if clear > 0.0 and len(leaves["at"]):
        floor = clear * 0.75
        low = leaves["at"][:, 1] < floor
        leaves["at"][low, 1] = floor + np.abs(leaves["at"][low, 1] - floor) * 0.6
    shade = wood._Shade(leaves["at"], spec.get("dense", 1.0)) if len(leaves["at"]) else None
    lit = na._SideLit(shade, spec.get("wood_light", 0.3)) if shade is not None else None
    if spec.get("buttress"):
        na._buttresses(plant, rng, spec, radii[0])
    if "twigs" in spec["bark"]:
        na._paint_wood(plant, rng, nodes, parents, radii, spec, height, lit)
    else:
        wood._paint_wood(plant, rng, nodes, parents, radii, spec, height, lit, np.zeros(3))
    if spec.get("caudex"):
        sa._caudex(plant, rng, spec, radii[0])
    if spec.get("peel"):
        sa._peel(plant, rng, nodes, parents, radii, spec, height, lit)
    if spec.get("thorns"):
        _thorns(plant, rng, nodes, parents, radii, spec)
    if len(leaves["at"]):
        wood._paint_leaves(plant, rng, leaves, spec, shade, np.zeros(3), height)
        if spec.get("tufts"):
            na._tufts(plant, rng, leaves["at"], spec, shade)
    if spec.get("galls"):
        _galls(plant, rng, nodes, parents, radii, spec, lit)
    if spec.get("lichen"):
        _lichen(plant, rng, nodes, radii, spec, height, lit)
    if spec.get("pods"):
        _pods(plant, rng, nodes, parents, radii, spec, height, lit)
    return plant


def _trunk_chain(nodes, parents, radii):
    """The nodes of the trunk from the ground up, following the thickest child each time."""
    main = wood._main_child(parents, radii)
    chain = [int(np.flatnonzero(parents < 0)[np.argmax(radii[parents < 0])])]
    while main[chain[-1]] >= 0:
        chain.append(int(main[chain[-1]]))
    return np.array(chain)


def _barrel(nodes, parents, radii, spec, height) -> None:
    """A baobab's trunk: a vast barrel, as wide at its foot as `barrel` says, bellying a little and then
    drawing in at the top of the bole, where the limbs leave it abruptly; the limbs keep the width the pipe
    rule gives them, so they come out of the barrel's shoulder thick and stubby."""
    foot, top, belly = spec["barrel"]
    bole = spec["bole"] * height
    chain = _trunk_chain(nodes, parents, radii)
    y = nodes[chain, 1]
    inside = y <= bole
    t = np.clip(y[inside] / bole, 0.0, 1.0)
    shape = foot + (top - foot) * t ** 2.2 + belly * np.sin(np.pi * t) * (1.0 - t * 0.5)
    radii[chain[inside]] = np.maximum(radii[chain[inside]], shape)


def _thorns(plant, rng, nodes, parents, radii, spec) -> None:
    """White thorns in pairs on the twigs and thin limbs, each pair splayed in a V from a node."""
    per, long, colour = spec["thorns"]
    colour = np.array(colour, np.float64)
    least = spec["girth"] * 0.14
    for n in range(1, len(nodes)):
        p = parents[n]
        if p < 0 or radii[n] > least or nodes[n, 1] < 0.3:
            continue
        a, b = nodes[p, :2], nodes[n, :2]
        along = b - a
        length = np.hypot(*along)
        if length < 1e-6:
            continue
        along /= length
        side = np.array([-along[1], along[0]])
        for _ in range(rng.poisson(per * length)):
            at = a + along * length * rng.uniform(0.0, 1.0)
            size = long * rng.uniform(0.6, 1.2)
            tone = colour * rng.uniform(0.78, 1.0)
            for sign in (-1.0, 1.0):
                tip = at + (side * sign * 0.85 + along * 0.5) * size
                plant.line(nodes[n, 2] + 3e-4, [at, tip], max(size * 0.12, 0.008), tone)


def _galls(plant, rng, nodes, parents, radii, spec, lit) -> None:
    """A whistling thorn's ant galls: hollow swollen thorn bases the size of a walnut or a hen's egg, dark
    purple-black when young and grey when old, each with its two long white thorns, on the outer twigs."""
    count, size, colours = spec["galls"]
    small = np.flatnonzero((radii < spec["girth"] * 0.12) & (nodes[:, 1] > 0.35) & (parents >= 0))
    if len(small) == 0:
        return
    light = lit.light(nodes) if lit is not None else np.ones(len(nodes))
    for n in rng.choice(small, min(count, len(small)), replace=False):
        r = size * rng.uniform(0.7, 1.2)
        tone = float(np.clip(0.3 + 0.6 * light[n], 0.0, 1.0))
        old = rng.uniform() < 0.35
        base = na._tone(colours, tone) * (1.6 if old else 1.0)
        at = nodes[n, :2]
        z = nodes[n, 2] + 5e-4
        plant.disc(z, at, r, base, sides=9, squash=rng.uniform(0.8, 1.1))
        plant.disc(z + 1e-5, at + np.array([-0.35, 0.35]) * r, r * 0.3, base * 1.25 + 8.0, sides=7)
        way = rng.uniform(0.0, 6.28)
        for sign in (-1.0, 1.0):
            d = np.array([np.cos(way + sign * 0.9), np.sin(way + sign * 0.9)])
            plant.line(z + 2e-5, [at + d * r * 0.8, at + d * r * rng.uniform(2.2, 3.4)], r * 0.18, WHITE_THORN)


def _lichen(plant, rng, nodes, radii, spec, height, lit) -> None:
    """Beard lichen (Usnea) on the limbs of the mountain heath: pale grey-green tassels, each a loose bunch
    of fine hair-thin strands of different lengths, hanging from the limbs and twigs. "lichen" is [how many
    tassels, how long the longest hang, metres, colours]."""
    count, longest, colours = spec["lichen"]
    limbs = np.flatnonzero((radii < spec["girth"] * 0.3) & (nodes[:, 1] > 0.25 * height))
    if len(limbs) == 0 or count <= 0:
        return
    light = lit.light(nodes) if lit is not None else np.ones(len(nodes))
    for n in rng.choice(limbs, count):
        top = nodes[n, :2]
        long = min(longest * rng.uniform(0.25, 1.0) ** 1.4, top[1] - 0.1)
        if long < 0.05:
            continue
        z = nodes[n, 2] + 0.25 * height  # beards hang in the open below the brushes, so they show over the foliage behind
        tone = float(np.clip(0.3 + 0.6 * light[n] + rng.normal(0.0, 0.08), 0.05, 1.0))
        spread = long * rng.uniform(0.15, 0.3)
        for k in range(rng.integers(6, 12)):
            run = long * rng.uniform(0.35, 1.0)
            t = np.linspace(0.0, 1.0, 5)
            x = top[0] + rng.normal(0.0, 0.4) * spread * t ** 0.7 + rng.normal(0.0, 0.03 * long, 5) * t
            strand = np.stack([x, top[1] - run * t], 1)
            plant.line(z + 1e-5 * k, strand, max(long * rng.uniform(0.018, 0.03), 0.01), na._tone(colours, tone * rng.uniform(0.7, 1.15)))


def _pods(plant, rng, nodes, parents, radii, spec, height, lit) -> None:
    """Fruit hanging from the outer limbs, each on its own stalk or cord: the sausage tree's long grey
    sausages on cords a metre or more long, the néré's red pompom balls, the baobab's velvety gourds and the
    camelthorn's thick grey ear-shaped pods."""
    count, kind, long, cord, colours = spec["pods"]
    children = np.bincount(parents[parents >= 0], minlength=len(nodes))
    bole = spec["bole"] * height
    ends = np.flatnonzero((children == 0) & (parents >= 0) & (nodes[:, 1] > bole * 0.9) & (nodes[:, 1] > cord + long + 0.5))
    if len(ends) == 0:
        return
    if kind in ("sausage", "gourd"):  # these hang from the lower, outer limbs under the crown
        low = nodes[ends, 1]
        weight = np.exp(-(low - low.min()) / max(np.ptp(low) * 0.2, 1e-6)) + 0.03
    else:
        weight = np.ones(len(ends))
    light = lit.light(nodes) if lit is not None else np.ones(len(nodes))
    for n in rng.choice(ends, count, p=weight / weight.sum()):
        top = nodes[n, :2]
        hang = cord * rng.uniform(0.5, 1.3)
        sway = rng.normal(0.0, 0.08) * hang
        end = top + np.array([sway, -hang])
        z = nodes[n, 2] + height  # they hang below and at the edge of the crown, in front of the leaves there
        tone = float(np.clip(0.35 + 0.6 * light[n] + rng.normal(0.0, 0.06), 0.1, 1.0))
        if hang > 0.02:
            plant.line(z, [top, top + np.array([sway * 0.3, -hang * 0.5]), end], max(long * 0.04, 0.01), na._tone(SAUSAGE, 0.25))
        size = long * rng.uniform(0.7, 1.15)
        if kind == "sausage":
            t = np.linspace(0.0, 1.0, 9)
            spine = end + np.stack([np.sin(t * 2.0) * size * 0.06 * rng.choice([-1.0, 1.0]), -t * size], 1)
            half = size * 0.12 * np.sqrt(np.clip(np.sin(np.pi * (0.04 + 0.92 * t)), 0.0, 1.0)) + size * 0.02
            plant.polygon(z + 1e-4, np.concatenate([spine - np.array([1.0, 0.0]) * half[:, None], (spine + np.array([1.0, 0.0]) * half[:, None])[::-1]]), na._tone(colours, tone * 0.7))
            plant.polygon(z + 2e-4, np.concatenate([spine - np.array([0.8, 0.0]) * half[:, None], (spine - np.array([0.05, 0.0]) * half[:, None])[::-1]]), na._tone(colours, min(tone + 0.25, 1.0)))
        elif kind == "gourd":
            centre = end - np.array([0.0, size * 0.5])
            plant.disc(z + 1e-4, centre, size * 0.32, na._tone(colours, tone * 0.7), sides=12, squash=1.6)
            plant.disc(z + 2e-4, centre + np.array([-0.08, 0.06]) * size, size * 0.2, na._tone(colours, min(tone + 0.25, 1.0)), sides=10, squash=1.6)
        elif kind == "ball":  # a néré's head: a dense red ball of flowers on its long stalk, a pompom from afar
            centre = end
            plant.disc(z + 1e-4, centre, size * 0.5, na._tone(colours, tone * 0.75), sides=12)
            for k in range(9):
                way = k * 2.0 * np.pi / 9 + rng.uniform(0.0, 0.6)
                plant.line(z + 2e-4, [centre, centre + np.array([np.cos(way), np.sin(way)]) * size * 0.62], size * 0.16, na._tone(colours, min(tone + 0.1, 1.0)))
            plant.disc(z + 3e-4, centre + np.array([-0.15, 0.15]) * size, size * 0.2, na._tone(colours, min(tone + 0.35, 1.0)), sides=8)
        else:  # "pod": a thick, curled, grey velvet pod hanging in a half-moon
            a = rng.uniform(0.0, 6.28)
            t = np.linspace(0.0, 1.0, 8)
            bend = rng.choice([-1.0, 1.0])
            spine = end + np.stack([bend * size * 0.5 * np.sin(t * 2.6), -size * 0.5 * (1.0 - np.cos(t * 2.6))], 1)
            plant.line(z + 1e-4, spine, size * 0.28, na._tone(colours, tone * 0.85))
            plant.line(z + 2e-4, spine + np.array([-0.05, 0.05]) * size, size * 0.12, na._tone(colours, min(tone + 0.2, 1.0)))


# ---- the af_tree_musanga painter ----

def musanga(rng: np.random.Generator, spec: dict) -> Plant:
    """An umbrella tree: grown as af_tree_broadleaf grows a tree (a straight pale trunk, level tiers of limbs
    and a shallow, dense, flat-domed parasol of huge hand-shaped leaves), stood on the stilt roots that arch
    down from the foot of its trunk ("stilts": [how many, how high up the trunk they leave it, how far out
    they reach], metres)."""
    plant = tree(rng, spec)
    picture = na._picture(spec)
    roots = picture.get("stilts")
    if roots:
        count, up, reach = roots
        _stilts(plant, rng, count, up, reach, picture["girth"], MUSANGA_TRUNK)
    _scar_rings(plant, rng, picture["girth"], up if roots else 0.0, picture["height"] * picture.get("bole", 0.5), MUSANGA_TRUNK)
    return plant


def _stilts(plant: Plant, rng, count: int, up: float, reach: float, girth: float, colours) -> None:
    """Musanga's stilt roots, as they stand: stout grey props, each leaving the trunk at its own height (the
    highest near `up`), running nearly straight and a little bowed down and out to the ground `reach` out,
    thick where they leave the trunk and thinner below, a small swelling where each enters the soil, some
    forked near the ground. Roots behind the trunk are darker and those in front lighter and over it; each
    is lit along its left edge and shaded along its right. (The bent wire hoops that were here before read
    as a cage, not as roots.)"""
    dark, mid, bright = (np.array(c, np.float64) for c in colours)
    trunk = girth * 0.5
    order = sorted(rng.uniform(-1.0, 1.0, count))   # depth: behind the trunk first
    for depth in order:
        side = rng.choice([-1.0, 1.0])
        high = up * rng.uniform(0.3, 1.0)
        out = reach * rng.uniform(0.45, 1.0) * (0.6 + 0.4 * high / up)
        start = np.array([side * trunk * rng.uniform(0.2, 0.8), high])
        end = np.array([side * (trunk + out), -0.03])
        bow = rng.uniform(0.04, 0.12) * out
        t = np.linspace(0.0, 1.0, 12)
        line = start + np.outer(t, end - start)
        # nearly straight props, not hoops: a slight sag one way or the other, and a few small kinks
        line[:, 1] += rng.uniform(-0.6, 0.35) * bow * np.sin(np.pi * t)
        kinks = np.cumsum(rng.normal(0.0, 0.012 * out, len(t)))
        line[:, 0] += kinks - kinks[-1] * t
        line[:, 1] += np.cumsum(rng.normal(0.0, 0.008 * out, len(t))) * (1.0 - t)
        width = trunk * rng.uniform(0.6, 0.85) * (1.0 - 0.45 * t) + trunk * 0.25 * np.clip((t - 0.85) / 0.15, 0.0, 1.0)
        way = np.gradient(line, axis=0)
        normal = np.stack([-way[:, 1], way[:, 0]], 1)
        normal /= np.linalg.norm(normal, axis=1, keepdims=True) + 1e-9
        left_edge = line + normal * (width * 0.5)[:, None]
        right_edge = line - normal * (width * 0.5)[:, None]
        z = depth * trunk * 3.0 + (0.02 if depth > 0 else -0.02)
        near = 0.5 + 0.5 * depth
        body = (dark * (1.0 - near) + mid * near) * rng.normal(1.0, 0.05)
        plant.polygon(z, np.concatenate([left_edge, right_edge[::-1]]), body)
        # the lit and the shaded side: which edge faces the sun (up and left) depends on the way it runs
        lit_side = left_edge if normal[3][1] - normal[3][0] > 0 else right_edge
        lit_line = line + (lit_side - line) * 0.55
        plant.line(z + 1e-4, lit_line, float(width.mean()) * 0.28, (mid * 0.4 + bright * 0.6) * (0.85 + 0.2 * near))
        dim_side = right_edge if lit_side is left_edge else left_edge
        plant.line(z + 1e-4, line + (dim_side - line) * 0.7, float(width.mean()) * 0.22, dark * 0.85)
        # pale rings of old leaf scars and lenticels along it
        for k in range(int(rng.integers(2, 5))):
            j = int(rng.integers(2, 10))
            a, b = left_edge[j], right_edge[j]
            plant.line(z + 2e-4, [a, b], float(width[j]) * 0.08, bright * 0.95)
        if rng.uniform() < 0.35:   # a fork near the ground
            j = int(rng.integers(7, 10))
            fork_end = np.array([line[j][0] + side * out * rng.uniform(0.1, 0.25) * rng.choice([-1.0, 1.0]), -0.03])
            fork = np.stack([np.linspace(line[j][0], fork_end[0], 5), np.linspace(line[j][1], fork_end[1], 5)], 1)
            plant.line(z - 1e-4, fork, float(width[j]) * 0.6, body * 0.92)
        # the swelling where it goes into the soil
        plant.disc(z + 3e-4, (end[0], 0.0), float(width[-1]) * 0.55, body * 0.95, sides=10, squash=0.45)


def _scar_rings(plant: Plant, rng, girth: float, low: float, high: float, colours) -> None:
    """The faint rings of old stipule scars round a musanga's smooth grey trunk, closer together low down,
    and a few dark lichen blotches."""
    dark, mid, bright = (np.array(c, np.float64) for c in colours)
    half = girth * 0.5 * 0.9
    y = max(low, 0.3)
    while y < high:
        y += rng.uniform(0.25, 0.6) * (1.0 + y / max(high, 1.0))
        tone = dark * 1.05 if rng.uniform() < 0.6 else bright
        plant.line(0.05, [(-half, y), (-half * 0.3, y + 0.02), (half * 0.4, y + 0.015), (half, y - 0.01)], 0.025, tone)
    for k in range(int(rng.integers(3, 8))):
        y = rng.uniform(low, high)
        plant.disc(0.051, (rng.uniform(-0.5, 0.5) * half, y), girth * rng.uniform(0.06, 0.14), dark * rng.uniform(0.9, 1.1), sides=7, squash=1.6)


PAINTERS = {
    "af_tree_broadleaf": {"grow": tree, "sway": 0.012, "lies": False},
    "af_tree_musanga": {"grow": musanga, "sway": 0.02, "lies": False},
}


def _plain(**settings) -> dict:
    return settings


# the bipinnate leaves of the acacias: tiny leaflets, so from afar a painted "leaf" is a feathery spray
FEATHER = {"shape": "sa_feather", "habit": "any", "long": 0.16, "wide": 0.06, "spread": 0.02, "odd": None}

KINDS = {
    # ---- baobabs ----
    # baobab: a vast swollen grey barrel of a trunk, and short, thick, crooked limbs spreading from its
    # shoulder like roots; bare for about eight months of the year, then in leaf with velvet gourds hanging
    "baobab": ("af_tree_broadleaf", "W", 5, each(leafy, dict(bark=BAOBAB_BARK, leaves=BAOBAB, outline="sa_table", clumps=10, cover=2.6, up=-0.06, dense=1.0, gnarl=0.24, wave=0.01, lean=0.01,
                                                              pipe=2.15, flare=0.12, step=0.024, twig=0.035, kill=2.6, wood_light=0.65, crown={"clump": 0.11, "shell": 0.88, "flat": 0.45, "from": 1.0, "points": 700}, dead=0.0,
                                                              leaf={"shape": "jp_hand", "long": 0.3, "wide": 0.3, "spread": 0.015}),
        # an old giant, leafless in the long dry season: a vast near-straight grey column, and short, thick,
        # crooked limbs spreading from its top like roots turned to the sky
        dict(height=20, girth=5.4, wide=0.68, bole=0.5, barrel=[3.1, 2.7, 0.08], count=0),
        dict(height=16, girth=4.8, wide=0.7, bole=0.46, barrel=[2.8, 2.4, 0.1], count=0, skew=0.15, clumps=9),
        # in leaf in the rains, the gourds hanging on long stalks
        dict(height=22, girth=5.6, wide=0.68, bole=0.5, barrel=[3.3, 2.8, 0.06], pods=[40, "gourd", 0.3, 0.5, GOURD], crown={"points": 900}, clumps=14, cover=4.0, skew=-0.1),
        # a younger tree: slimmer, its limbs reaching up
        dict(height=13, girth=2.8, wide=0.5, barrel=[1.6, 1.35, 0.05], count=0, up=0.0, bole=0.58),
        # bare, but still hung with last season's fruit
        dict(height=18, girth=5.0, wide=0.7, bole=0.44, barrel=[3.0, 2.6, 0.1], count=0, tilt=0.03, pods=[26, "gourd", 0.28, 0.4, GOURD]))),
    # Grandidier's baobab: a tall smooth reddish-grey column, hardly tapering, with a small flat crown of
    # short limbs at the very top
    "grandidier_baobab": ("af_tree_broadleaf", "T", 4, each(leafy, dict(bark=GRANDIDIER_BARK, leaves=GRANDIDIER, outline="af_flat", clumps=9, cover=3.0, up=0.45, dense=1.2, gnarl=0.2, wave=0.006, lean=0.006,
                                                                         pipe=2.0, flare=0.05, step=0.014, twig=0.015, wood_light=0.65, crown={"clump": 0.05, "shell": 0.9, "flat": 0.4, "from": 1.0, "points": 1400}, dead=0.0,
                                                                         leaf={"shape": "jp_hand", "long": 0.28, "wide": 0.28, "spread": 0.008, "habit": "up"}),
        dict(height=27, girth=2.2, wide=0.2, bole=0.8, barrel=[1.6, 1.3, 0.12], count=0),
        dict(height=30, girth=2.4, wide=0.17, bole=0.84, barrel=[1.7, 1.4, 0.08]),
        dict(height=24, girth=2.0, wide=0.2, bole=0.78, barrel=[1.5, 1.15, 0.15], count=0, tilt=0.02),
        dict(height=29, girth=2.6, wide=0.18, bole=0.82, barrel=[1.9, 1.5, 0.1], clumps=8))),

    # ---- thorn trees ----
    # umbrella thorn: a short trunk forking low into zigzag limbs that climb in a vase to a wide flat top,
    # often in two layers; on the plains 10-12 m, and in a Saharan wadi (raddiana) a stunted 4-6 m one
    "umbrella_thorn": ("af_tree_broadleaf", "W", 5, each(leafy, dict(bark=TORTILIS_BARK, leaves=TORTILIS, outline="af_plate", clumps=26, cover=2.6, up=0.25, dense=1.0, gnarl=0.45, wave=0.08, lean=0.08,
                                                                      flare=0.2, twig=0.006, step=0.016, wood_light=0.55, crown={"clump": 0.08, "shell": 0.75, "flat": 0.22, "from": 1.6, "points": 2400}, dead=0.12,
                                                                      leaf=dict(FEATHER, habit="up")),
        dict(height=11, girth=0.6, wide=0.68, bole=0.3, trunks=2, fan=True, stems_spread=0.01, splay=0.3),
        dict(height=12, girth=0.7, wide=0.62, bole=0.28, outline="af_tiers", crown={"from": 1.0, "flat": 0.2}, skew=0.1),
        dict(height=9, girth=0.5, wide=0.75, bole=0.25, trunks=3, fan=True, stems_spread=0.015, splay=0.45, tilt=0.05),
        # the stunted tree of a Saharan wadi: thin grey-green foliage, mostly bare, crooked
        dict(height=4.5, girth=0.3, wide=0.7, bole=0.22, trunks=2, fan=True, stems_spread=0.02, splay=0.4, leaves=RADDIANA, cover=1.4, dead=0.35, gnarl=0.55, tilt=0.1),
        dict(height=6, girth=0.36, wide=0.65, bole=0.28, leaves=RADDIANA, cover=1.6, dead=0.3, outline="af_tiers", crown={"from": 1.0}, skew=-0.15))),
    # whistling thorn: a shrubby small tree of the black-cotton plains, many stems, thin foliage, studded with
    # round black ant galls, each with its pair of long white thorns
    "whistling_thorn": ("af_tree_broadleaf", "M", 4, each(leafy, dict(bark=DREPANOLOBIUM_BARK, leaves=DREPANOLOBIUM, outline="round", clumps=10, cover=1.1, up=0.25, dense=0.7, gnarl=0.4, wave=0.1, lean=0.1,
                                                                       twig=0.004, step=0.02, wood_light=0.7, crown={"clump": 0.1, "shell": 0.8, "flat": 0.6, "from": 1.5}, dead=0.25,
                                                                       leaf=dict(FEATHER, long=0.07, wide=0.03, spread=0.025), galls=[110, 0.04, GALL], thorns=[6.0, 0.05, WHITE_THORN]),
        dict(height=3, girth=0.12, wide=0.4, bole=0.18, trunks=3, fan=True, stems_spread=0.04, splay=0.35),
        dict(height=2.2, girth=0.09, wide=0.45, bole=0.15, trunks=4, fan=True, stems_spread=0.06, splay=0.45, galls=[55, 0.028, GALL]),
        dict(height=4, girth=0.16, wide=0.38, bole=0.25, trunks=2, fan=True, stems_spread=0.02, splay=0.25, galls=[90, 0.032, GALL], outline="af_plate", crown={"from": 1.0}),
        # scorched by a grass fire: bare, galls and thorns showing
        dict(height=2.6, girth=0.1, wide=0.42, bole=0.16, trunks=3, fan=True, stems_spread=0.05, splay=0.4, count=0, galls=[70, 0.03, GALL]))),
    # fever tree: tall, smooth sulphur-yellow-green powdery trunk and limbs, an open airy flattish crown
    "fever_tree": ("af_tree_broadleaf", "T", 4, each(leafy, dict(bark=FEVER_BARK, leaves=FEVER, outline="af_tiers", clumps=16, cover=1.3, up=0.15, dense=0.6, gnarl=0.36, wave=0.04, lean=0.04,
                                                                  pipe=2.4, twig=0.008, wood_light=0.8, crown={"clump": 0.08, "shell": 0.8, "flat": 0.25, "from": 1.0}, dead=0.15,
                                                                  leaf=dict(FEATHER, long=0.2, wide=0.07, spread=0.012), thorns=[2.0, 0.07, WHITE_THORN]),
        dict(height=20, girth=0.9, wide=0.44, bole=0.28),
        dict(height=24, girth=1.05, wide=0.4, bole=0.32, skew=0.2),
        dict(height=16, girth=0.7, wide=0.46, bole=0.26, trunks=2, fan=True, stems_spread=0.01, splay=0.15, tilt=0.04),
        dict(height=22, girth=0.95, wide=0.42, bole=0.3, outline="af_flat", tilt=-0.03))),
    # camelthorn: a big spreading Kalahari tree on a dark, deeply furrowed trunk, grey-green crown, big grey
    # ear-shaped pods; and the dead ones of Deadvlei, scorched black, centuries old
    "camel_thorn": ("af_tree_broadleaf", "W", 5, each(leafy, dict(bark=CAMEL_BARK, leaves=CAMEL, outline="sa_table", clumps=24, cover=3.4, up=0.12, dense=1.2, gnarl=0.4, wave=0.08, lean=0.08,
                                                                   pipe=2.5, flare=0.3, twig=0.006, step=0.014, wood_light=0.5, crown={"clump": 0.1, "shell": 0.85, "flat": 0.4, "from": 1.0, "points": 2400}, dead=0.2,
                                                                   leaf=dict(FEATHER, long=0.18, wide=0.07)),
        dict(height=13, girth=1.0, wide=0.68, bole=0.3, pods=[40, "pod", 0.12, 0.05, EAR], sag=0.3, clear=2.5, lift=0.1),
        dict(height=16, girth=1.3, wide=0.6, bole=0.32, trunks=2, fan=True, stems_spread=0.01, splay=0.3, skew=0.15, sag=0.25, clear=3.0, lift=0.1),
        # a small tree of the dunes
        dict(height=6, girth=0.4, wide=0.6, bole=0.25, trunks=2, fan=True, stems_spread=0.03, splay=0.4, cover=2.4, dead=0.3),
        # Deadvlei: dead for centuries, no leaves, a black scorched trunk and twisted bare limbs
        dict(height=8, girth=0.7, wide=0.55, bole=0.3, bark=DEADVLEI_BARK, count=0, gnarl=0.3, wave=0.12, tilt=0.06, clumps=8, twig=0.035, step=0.025, crown={"points": 700}),
        dict(height=6.5, girth=0.6, wide=0.6, bole=0.25, bark=DEADVLEI_BARK, count=0, gnarl=0.32, wave=0.14, trunks=2, fan=True, stems_spread=0.02, splay=0.4, clumps=7, twig=0.03, step=0.025, crown={"points": 600}))),
    # gum arabic (and the other small Sahel acacias): many thin stems from low down, a flat open crown,
    # mostly bare and thorny through the long dry season
    "gum_arabic": ("af_tree_broadleaf", "M", 4, each(leafy, dict(bark=SENEGAL_BARK, leaves=SENEGAL, outline="af_plate", clumps=14, cover=1.8, up=0.25, dense=0.8, gnarl=0.45, wave=0.1, lean=0.1,
                                                                  twig=0.005, step=0.018, wood_light=0.65, crown={"clump": 0.09, "shell": 0.75, "flat": 0.3, "from": 1.3}, dead=0.3,
                                                                  leaf=dict(FEATHER, long=0.1, wide=0.04, habit="up")),
        dict(height=6, girth=0.24, wide=0.5, bole=0.2, trunks=3, fan=True, stems_spread=0.03, splay=0.35),
        dict(height=5, girth=0.2, wide=0.55, bole=0.18, trunks=4, fan=True, stems_spread=0.05, splay=0.45, count=0),
        # in flower in the rains: creamy spikes all over
        dict(height=7, girth=0.3, wide=0.48, bole=0.24, trunks=2, fan=True, stems_spread=0.02, splay=0.3, cover=2.4, leaf={"odd": [(0.3, CREAM_PUFF, "sun")]}),
        dict(height=4.5, girth=0.18, wide=0.6, bole=0.2, trunks=3, fan=True, stems_spread=0.04, splay=0.5, cover=1.2, dead=0.5, tilt=0.08))),
    # Faidherbia (winter thorn): a big pale-barked tree standing over the crops, green through the dry season
    # and leafless in the rains, the reverse of everything round it
    "faidherbia": ("af_tree_broadleaf", "W", 4, each(leafy, dict(bark=FAIDHERBIA_BARK, leaves=FAIDHERBIA, outline="af_flat", clumps=16, cover=2.6, up=0.3, dense=1.0, gnarl=0.36, wave=0.06, lean=0.06,
                                                                  pipe=2.5, flare=0.25, twig=0.006, wood_light=0.75, crown={"clump": 0.1, "shell": 0.82, "flat": 0.35, "from": 1.0, "points": 2400}, dead=0.12,
                                                                  leaf=dict(FEATHER, long=0.22, wide=0.08)),
        # pale ash-grey limbs climbing in a wide vase from a short trunk to a broad, open, flattish crown of
        # blue-grey feathery leaves
        dict(height=18, girth=1.0, wide=0.56, bole=0.26, skew=0.12),
        dict(height=22, girth=1.2, wide=0.52, bole=0.3, trunks=2, fan=True, stems_spread=0.01, splay=0.25, skew=-0.15),
        # leafless in the rains: pale bare limbs over the green crops
        dict(height=16, girth=0.9, wide=0.54, bole=0.24, count=0, trunks=2, fan=True, stems_spread=0.01, splay=0.3),
        dict(height=25, girth=1.3, wide=0.5, bole=0.32, tilt=0.03, leaf={"odd": [(0.12, (196, 150, 70), "any")]}))),
    # Balanites (desert date): a grey fissured trunk and a dense, irregular, rounded crown of tangled green
    # spiny twigs, still green when everything else is bare
    "balanites": ("af_tree_broadleaf", "W", 4, each(leafy, dict(bark=BALANITES_BARK, leaves=BALANITES, outline="round", clumps=8, cover=2.0, up=0.02, dense=1.2, gnarl=0.62, wave=0.1, lean=0.1,
                                                                 twig=0.006, step=0.016, kill=2.4, wood_light=0.5, crown={"clump": 0.16, "shell": 0.7, "flat": 0.7, "from": 0.75, "points": 1500}, dead=0.25,
                                                                 leaf={"shape": "oval", "long": 0.07, "wide": 0.045, "spread": 0.026, "odd": [(0.06, (170, 168, 110), "any")]},
                                                                 thorns=[5.0, 0.06, (150, 164, 104)], weep=[0.55, 0.14, 0.12], sag=0.3, clear=0.8, lift=0.12),
        # a scruffy, many-lobed crown of tangled green spiny twigs, the outer ones drooping in loose tails
        dict(height=10, girth=0.5, wide=0.4, bole=0.3, skew=0.2),
        dict(height=8, girth=0.42, wide=0.44, bole=0.26, trunks=2, fan=True, stems_spread=0.01, splay=0.3),
        dict(height=11, girth=0.55, wide=0.36, bole=0.34, tilt=0.05, skew=-0.25, clumps=6),
        # a low, wide, ragged bush-tree of the dry Sahel, half its twigs bare
        dict(height=6, girth=0.32, wide=0.5, bole=0.2, trunks=3, fan=True, stems_spread=0.02, splay=0.4, sag=0.5, clear=0.4, cover=1.7, dead=0.4))),

    # ---- the parkland trees of the Sudan savanna ----
    # shea: a short thick trunk of dark corky blocks, a rounded crown of stiff leaves in rosettes at the twig
    # ends, so it is clumpy with dark gaps
    "shea": ("af_tree_broadleaf", "W", 4, each(leafy, dict(bark=SHEA_BARK, leaves=SHEA, outline="round", clumps=16, cover=3.6, up=0.25, dense=1.3, gnarl=0.36, wave=0.06, lean=0.06,
                                                            pipe=2.4, flare=0.3, twig=0.01, wood_light=0.5, crown={"clump": 0.08, "shell": 0.85, "flat": 0.6, "from": 0.95}, dead=0.12, leafy=3.0,
                                                            leaf={"shape": "lance", "long": 0.3, "wide": 0.09, "spread": 0.006, "habit": "up", "odd": [(0.03, DRY_LEAF, "any")]}),
        dict(height=12, girth=0.7, wide=0.4, bole=0.3),
        dict(height=14, girth=0.85, wide=0.36, bole=0.34, skew=0.15),
        dict(height=10, girth=0.6, wide=0.42, bole=0.28, trunks=2, fan=True, stems_spread=0.01, splay=0.2, tilt=0.04),
        # in flower before the leaves, late in the dry season: cream heads at the twig ends
        dict(height=13, girth=0.75, wide=0.38, bole=0.32, cover=2.2, leaf={"odd": [(0.35, CREAM_PUFF, "sun"), (0.1, DRY_LEAF, "any")]}))),
    # néré: a wide spreading umbrella crown of fine feathery leaves; red pompom heads hanging on long stalks
    "nere": ("af_tree_broadleaf", "W", 4, each(leafy, dict(bark=NERE_BARK, leaves=NERE, outline="af_flat", clumps=26, cover=3.6, up=0.12, dense=1.3, gnarl=0.3, wave=0.04, lean=0.04,
                                                            pipe=2.6, flare=0.3, twig=0.006, wood_light=0.5, crown={"clump": 0.09, "shell": 0.85, "flat": 0.45, "from": 1.0, "points": 2600}, dead=0.08,
                                                            leaf=dict(FEATHER, long=0.3, wide=0.11)),
        dict(height=18, girth=1.0, wide=0.6, bole=0.3, sag=0.3, clear=3.0, lift=0.1),
        # in flower in the dry season: red balls on long stalks all over the crown
        dict(height=20, girth=1.1, wide=0.56, bole=0.32, cover=2.6, pods=[260, "ball", 0.2, 0.35, NERE_BALL], skew=0.12),
        dict(height=15, girth=0.8, wide=0.62, bole=0.28, pods=[170, "ball", 0.18, 0.3, NERE_BALL], sag=0.35, clear=2.5, lift=0.1),
        dict(height=22, girth=1.2, wide=0.52, bole=0.34, trunks=2, fan=True, stems_spread=0.01, splay=0.22))),

    # ---- the Guinea savanna woodland ----
    # Isoberlinia doka and Daniellia oliveri: open rounded crowns on pale trunks; Daniellia bare and pinkish
    # with new leaves in the burning season
    "guinea_woodland": ("af_tree_broadleaf", "W", 4, each(leafy, dict(bark=ISOBERLINIA_BARK, leaves=ISOBERLINIA, outline="af_flat", clumps=11, cover=3.2, up=0.12, dense=1.3, gnarl=0.42, wave=0.08, lean=0.08,
                                                                       pipe=2.4, flare=0.25, wood_light=0.55, crown={"clump": 0.13, "shell": 0.8, "flat": 0.45, "from": 0.95, "points": 2000}, dead=0.12,
                                                                       leaf={"long": 0.24, "wide": 0.1, "habit": "hang", "spread": 0.018, "odd": [(0.04, DRY_LEAF, "any")]}),
        # Isoberlinia: a short crooked trunk forking into a few heavy limbs under a broad, lumpy, flattish
        # crown of hanging dark leaves, wider than it is deep, ragged at the edge
        dict(height=14, girth=0.6, wide=0.5, bole=0.28, skew=0.2, sag=0.25, clear=3.0, lift=0.12),
        dict(height=12, girth=0.55, wide=0.54, bole=0.24, trunks=2, fan=True, stems_spread=0.01, splay=0.3, tilt=0.04, clumps=9),
        # Daniellia: taller, pale smooth patchy bark, an open irregular crown of leaf-clusters at the limb ends
        dict(height=20, girth=0.8, wide=0.44, bole=0.42, bark=DANIELLIA_BARK, cover=2.2, clumps=9, crown={"clump": 0.11, "shell": 0.85}, skew=-0.2, leaves=CONGO_PALE),
        # Daniellia in the burning season: bare, with pink-bronze new leaves coming
        dict(height=18, girth=0.75, wide=0.46, bole=0.4, bark=DANIELLIA_BARK, leaves=DANIELLIA_FLUSH, cover=1.2, dead=0.3, clumps=8))),

    # ---- the Congo forest ----
    # sapele and the other emergents (okoumé, iroko): a straight buttressed column far up, then a broad flat
    # crown of great limbs spread on top of the canopy
    "congo_giant": ("af_tree_broadleaf", "T", 4, each(leafy, dict(bark=SAPELE_BARK, leaves=CONGO, outline="sa_cap", clumps=24, cover=4.4, up=-0.08, dense=1.5, gnarl=0.28, wave=0.01, lean=0.01,
                                                                   pipe=2.7, step=0.01, flare=0.8, wood_light=0.6, crown={"clump": 0.06, "shell": 0.9, "flat": 0.25, "points": 3200, "from": 1.02}, dead=0.06, kill=2.4,
                                                                   leaf={"long": 0.4, "wide": 0.2, "odd": [(0.03, (150, 110, 60), "sun")]}),
        dict(height=48, girth=2.2, wide=0.44, bole=0.62, buttress=[4.0, 3.0, 6], lianas=4),
        dict(height=56, girth=2.6, wide=0.42, bole=0.66, buttress=[5.0, 3.5, 7], skew=0.2, lianas=3),
        # okoumé: paler, a more upright and open crown
        dict(height=45, girth=1.9, wide=0.34, bole=0.58, buttress=[3.0, 2.2, 5], leaves=CONGO_PALE, outline="round", up=0.2, cover=3.6),
        # iroko: a heavy dome on a clean column
        dict(height=42, girth=2.0, wide=0.4, bole=0.55, buttress=[2.5, 2.0, 5], outline="round", skew=-0.15, lianas=2))),
    # limbali: the dark, dense, closed crown of the single-species stands; in one look the limp new leaves
    # flushing pink and red
    "limbali": ("af_tree_broadleaf", "T", 4, each(leafy, dict(bark=LIMBALI_BARK, leaves=LIMBALI, outline="af_flat", clumps=9, cover=5.0, up=0.2, dense=1.9, gnarl=0.34, wave=0.02, lean=0.02,
                                                               pipe=2.6, step=0.011, flare=0.6, wood_light=0.4, crown={"clump": 0.14, "shell": 0.85, "flat": 0.55, "from": 0.9, "points": 2600}, dead=0.04, kill=2.4,
                                                               leaf={"long": 0.34, "wide": 0.14, "habit": "hang"}),
        dict(height=35, girth=1.4, wide=0.36, bole=0.34, buttress=[1.8, 1.4, 5], skew=0.15),
        dict(height=38, girth=1.6, wide=0.29, bole=0.38, skew=0.2, buttress=[2.0, 1.6, 5]),
        # the new flush: limp tassels of pink and red young leaves hanging over the dark old ones
        dict(height=33, girth=1.3, wide=0.3, bole=0.34, leaf={"odd": [(0.35, (214, 104, 110), "sun"), (0.15, (180, 60, 66), "any")]}),
        dict(height=30, girth=1.2, wide=0.31, bole=0.32, tilt=0.03, leaves=LIMBALI_FLUSH, cover=4.0, leaf={"odd": [(0.4, (30, 60, 30), "any")]}))),
    # Musanga, the umbrella tree: a pioneer on every clearing; stilt roots, a straight pale trunk, a flat
    # umbrella of huge hand-shaped leaves at the top
    "musanga": ("af_tree_musanga", "T", 4, each(leafy, dict(bark={"colours": MUSANGA_TRUNK, "marks": ("fleck", [(150, 146, 134), (200, 196, 182)], 0.4)}, leaves=MUSANGA,
                                                              outline="af_parasol", clumps=22, cover=6.5, up=-0.06, dense=1.8, gnarl=0.16, wave=0.006, lean=0.01,
                                                              pipe=2.6, flare=0.05, step=0.014, wood_light=0.6, crown={"clump": 0.07, "shell": 0.92, "flat": 0.45, "from": 1.0, "points": 3000}, dead=0.04,
                                                              leaf={"shape": "jp_hand", "long": 0.7, "wide": 0.7, "spread": 0.006, "habit": "any", "odd": [(0.05, MUSANGA_UNDER[1], "any")]}),
        dict(height=17, girth=0.5, wide=0.46, bole=0.6, stilts=[9, 2.8, 2.4]),
        dict(height=20, girth=0.55, wide=0.48, bole=0.62, stilts=[11, 3.2, 2.8], skew=0.12),
        dict(height=13, girth=0.36, wide=0.44, bole=0.56, stilts=[7, 2.2, 1.9], leaf={"long": 0.6, "wide": 0.6}),
        dict(height=22, girth=0.6, wide=0.5, bole=0.64, stilts=[12, 3.4, 3.0], tilt=-0.02))),

    # ---- rivers and open woodland ----
    # sausage tree: a dense, wide, rounded crown with sausages a half-metre long hanging below it on cords;
    # in one look the dark wine-red flowers hanging on long stalks too
    "kigelia": ("af_tree_broadleaf", "W", 4, each(leafy, dict(bark=KIGELIA_BARK, leaves=KIGELIA, outline="na_spread", clumps=11, cover=4.0, up=0.1, dense=1.6, gnarl=0.28, wave=0.04, lean=0.04,
                                                               pipe=2.7, flare=0.3, wood_light=0.45, crown={"clump": 0.15, "shell": 0.82, "flat": 0.5, "from": 1.0, "points": 2600}, dead=0.05,
                                                               leaf={"long": 0.3, "wide": 0.16}, pods=[40, "sausage", 0.6, 1.8, SAUSAGE]),
        dict(height=17, girth=0.9, wide=0.55, bole=0.28, sag=0.4, clear=3.5, lift=0.1),
        dict(height=19, girth=1.0, wide=0.52, bole=0.3, skew=0.15, sag=0.35, clear=4.0, lift=0.08, pods=[50, "sausage", 0.65, 2.0, SAUSAGE]),
        # in flower: dark red bells hanging all over the crown, a few young fruits
        dict(height=15, girth=0.8, wide=0.56, bole=0.26, tufts=[90, 0.12, KIGELIA_FLOWER], pods=[16, "sausage", 0.35, 1.4, SAUSAGE], sag=0.4, clear=3.0, lift=0.1),
        dict(height=18, girth=0.95, wide=0.5, bole=0.3, trunks=2, fan=True, stems_spread=0.01, splay=0.2, sag=0.3, clear=3.5, lift=0.1))),

    # ---- miombo and mopane ----
    # miombo (Brachystegia, Julbernardia): a fairly short trunk, a flat to rounded spreading crown of shiny
    # pinnate leaves; green in the rains, a flush of red, copper and wine before them, gold as it dries
    "miombo": ("af_tree_broadleaf", "W", 5, each(leafy, dict(bark=MIOMBO_BARK, leaves=MIOMBO, outline="umbrella", clumps=16, cover=3.4, up=0.35, dense=1.4, gnarl=0.34, wave=0.06, lean=0.06,
                                                              pipe=2.5, flare=0.25, wood_light=0.55, crown={"clump": 0.1, "shell": 0.88, "flat": 0.3, "from": 1.0, "points": 2400}, dead=0.1,
                                                              leaf={"shape": "sa_feather", "long": 0.3, "wide": 0.12, "habit": "hang", "spread": 0.014, "odd": [(0.04, (150, 190, 110), "sun")]}),
        # Brachystegia: a short trunk forking into ascending limbs that open in a vase to a wide, flat-topped
        # umbrella of layered hanging leaves, its underside lumpy and see-through
        dict(height=15, girth=0.6, wide=0.56, bole=0.34, skew=0.1),
        # the spring flush: the whole woodland red and copper
        dict(height=16, girth=0.65, wide=0.54, bole=0.36, leaves=MIOMBO_FLUSH, leaf={"odd": [(0.25, (214, 150, 70), "sun")]}, skew=0.15),
        dict(height=13, girth=0.5, wide=0.6, bole=0.3, leaves=MIOMBO_WINE, leaf={"odd": [(0.3, (176, 84, 56), "any")]}, trunks=2, fan=True, stems_spread=0.01, splay=0.28),
        # drying gold before the leaves fall
        dict(height=17, girth=0.7, wide=0.52, bole=0.38, leaves=MIOMBO_DRY, cover=2.6, dead=0.2, leaf={"odd": [(0.15, (150, 90, 40), "any")]}),
        # Julbernardia: a rounder, denser crown on a taller trunk
        dict(height=18, girth=0.75, wide=0.48, bole=0.4, tilt=0.03, outline="af_flat", cover=4.0, skew=-0.15))),
    # mopane: a grey, deeply fissured trunk, an upright narrow crown of butterfly leaves; the cathedral mopane
    # tall, and the shrub mopane of the clays a thicket of stems head-high
    "mopane": ("af_tree_broadleaf", "T", 5, each(leafy, dict(bark=MOPANE_BARK, leaves=MOPANE, outline="af_upright", clumps=14, cover=3.6, up=0.35, dense=1.3, gnarl=0.28, wave=0.05, lean=0.05,
                                                              pipe=2.4, flare=0.25, wood_light=0.55, crown={"clump": 0.1, "shell": 0.85, "flat": 0.6, "from": 0.9}, dead=0.12,
                                                              leaf={"shape": "af_butterfly", "long": 0.16, "wide": 0.16, "habit": "hang", "spread": 0.016, "odd": [(0.03, DRY_LEAF, "any")]}),
        dict(height=12, girth=0.5, wide=0.24, bole=0.3),
        # a cathedral mopane: tall and narrow
        dict(height=20, girth=0.8, wide=0.2, bole=0.38, skew=0.15),
        # yellow and copper in the dry season
        dict(height=10, girth=0.45, wide=0.26, bole=0.28, leaves=MOPANE_AUTUMN, leaf={"odd": [(0.2, (170, 70, 40), "any")]}, trunks=2, fan=True, stems_spread=0.01, splay=0.15),
        # shrub mopane on the clays: several stems from the ground, head-high
        dict(height=2.6, girth=0.09, wide=0.42, bole=0.08, trunks=5, fan=True, stems_spread=0.08, splay=0.35, outline="round", crown={"from": 2.5}, cover=3.0, step=0.025, leaf={"long": 0.09, "wide": 0.09}),
        dict(height=2.0, girth=0.07, wide=0.5, bole=0.06, trunks=4, fan=True, stems_spread=0.1, splay=0.45, outline="round", crown={"from": 3.0}, leaves=MOPANE_AUTUMN, cover=2.4, step=0.025, leaf={"long": 0.09, "wide": 0.09}))),

    # ---- the Kalahari and the Karoo ----
    # shepherd's tree: a pale, almost white trunk under a dense, rounded, dark grey-green crown, often cut
    # flat underneath where browsers reach
    "shepherds_tree": ("af_tree_broadleaf", "M", 4, each(leafy, dict(bark=BOSCIA_BARK, leaves=BOSCIA, outline="round", clumps=14, cover=5.0, up=0.1, dense=1.6, gnarl=0.36, wave=0.08, lean=0.06,
                                                                      pipe=2.4, flare=0.3, wood_light=0.55, crown={"clump": 0.11, "shell": 0.88, "flat": 0.6, "from": 0.85}, dead=0.08,
                                                                      leaf={"shape": "oval", "long": 0.07, "wide": 0.035, "spread": 0.02}),
        # browse-lined: the crown's underside shorn flat at the height a giraffe or kudu reaches
        dict(height=7, girth=0.45, wide=0.42, bole=0.3, sag=0.4, clear=2.2, lift=0.02),
        dict(height=6, girth=0.4, wide=0.45, bole=0.28, trunks=2, fan=True, stems_spread=0.01, splay=0.25, sag=0.4, clear=1.8, lift=0.03),
        dict(height=8, girth=0.5, wide=0.38, bole=0.32, skew=0.15),
        dict(height=5, girth=0.34, wide=0.46, bole=0.25, tilt=0.06, sag=0.4, clear=1.6, lift=0.02))),
    # silver cluster-leaf: a small tree of the deep sand, silvery hairy leaves in clusters at the twig ends,
    # its crown in level layers
    "silver_terminalia": ("af_tree_broadleaf", "W", 4, each(leafy, dict(bark=TERMINALIA_BARK, leaves=TERMINALIA, outline="af_tiers", clumps=18, cover=2.8, up=0.15, dense=1.1, gnarl=0.36, wave=0.08, lean=0.08,
                                                                         twig=0.006, step=0.016, wood_light=0.6, crown={"clump": 0.08, "shell": 0.8, "flat": 0.3, "from": 1.0}, dead=0.15, leafy=3.0,
                                                                         leaf={"shape": "lance", "long": 0.12, "wide": 0.05, "spread": 0.01, "habit": "out"}),
        dict(height=8, girth=0.3, wide=0.4, bole=0.3),
        dict(height=9, girth=0.34, wide=0.38, bole=0.32, skew=0.2, trunks=2, fan=True, stems_spread=0.01, splay=0.2),
        dict(height=6, girth=0.24, wide=0.42, bole=0.26, outline="af_flat", tilt=0.05),
        # bare late in the dry season, a few dry leaves left
        dict(height=7, girth=0.28, wide=0.4, bole=0.3, cover=0.9, dead=0.4, leaf={"odd": [(0.5, DRY_LEAF, "any")]}))),
    # sweet thorn: a rounded crown on a dark trunk, long white thorns in pairs showing all over the limbs, and
    # in summer yellow puff-balls; the tree of the Karoo's watercourses
    "sweet_thorn": ("af_tree_broadleaf", "W", 4, each(leafy, dict(bark=KARROO_BARK, leaves=KARROO, outline="round", clumps=16, cover=2.8, up=0.2, dense=1.0, gnarl=0.36, wave=0.06, lean=0.06,
                                                                   twig=0.006, step=0.016, wood_light=0.65, crown={"clump": 0.1, "shell": 0.85, "flat": 0.6, "from": 0.9}, dead=0.15,
                                                                   leaf=dict(FEATHER, long=0.14, wide=0.055), thorns=[5.0, 0.08, WHITE_THORN]),
        dict(height=8, girth=0.4, wide=0.44, bole=0.3, tufts=[70, 0.14, YELLOW_PUFF]),
        dict(height=10, girth=0.5, wide=0.42, bole=0.32, trunks=2, fan=True, stems_spread=0.01, splay=0.22),
        dict(height=6, girth=0.3, wide=0.5, bole=0.25, trunks=3, fan=True, stems_spread=0.02, splay=0.35, tufts=[90, 0.12, YELLOW_PUFF], leaf={"odd": [(0.1, YELLOW_PUFF, "sun")]}),
        dict(height=12, girth=0.6, wide=0.4, bole=0.36, skew=0.15, outline="af_flat"))),
    # karee: a small weeping evergreen, its thin twigs and narrow leaves hanging like a willow's, on a dark
    # rough trunk
    "karee": ("af_tree_broadleaf", "M", 4, each(leafy, dict(bark=KAREE_BARK, leaves=KAREE, outline="round", clumps=14, cover=3.6, up=0.15, dense=1.3, gnarl=0.32, wave=0.08, lean=0.08,
                                                             twig=0.005, wood_light=0.5, crown={"clump": 0.1, "shell": 0.85, "from": 0.95, "flat": 0.6}, dead=0.08, leafy=10.0, kill=2.6,
                                                             leaf={"shape": "lance", "habit": "hang", "long": 0.12, "wide": 0.025, "droop": 0.004, "spread": 0.008}),
        dict(height=7, girth=0.4, wide=0.48, bole=0.3, weep=[0.8, 0.3, 0.12]),
        dict(height=6, girth=0.34, wide=0.5, bole=0.26, trunks=2, fan=True, stems_spread=0.01, splay=0.25, weep=[0.75, 0.28, 0.1]),
        dict(height=8, girth=0.46, wide=0.44, bole=0.32, skew=0.15, weep=[0.85, 0.32, 0.14]),
        dict(height=5, girth=0.28, wide=0.52, bole=0.24, tilt=0.06, weep=[0.7, 0.26, 0.08]))),

    # ---- the north ----
    # Atlas cedar: a blue-green conifer, conical when young; an old tree has a broad flat top of level layered
    # boughs, like a cedar of Lebanon's
    "atlas_cedar": ("conifer", "T", 4, con.tree(34, 2.0, CEDAR_BARK, CEDAR, bole=0.3, hold=0.8, taper=0.8, flare=(0.3, 0.035), stubs=[8, 0.15, 1.6], lean=0.02, kinks=0.02,
                                               crown={"whorled": False, "profile": [(0.0, 0.85), (0.3, 1.0), (0.6, 0.92), (0.85, 0.8), (1.0, 0.6)], "wide": 0.46, "tier": 2.6, "per": 3.6, "ragged": 0.6, "gaps": 0.1,
                                                      "rise": (-2.0, 3.0, 8.0, 10.0), "unruly": 6.0, "limb": 0.045, "bend": 1.2, "leader": 0.0, "closer": 0.15},
                                               leaf={"inner": 0.2, "spread": 0.55, "sag": -0.02, "hang": 0.1, "habit": "plume", "size": 3.4, "flat": 0.5, "long": 0.7, "wide": 0.09, "cover": 6.0, "twigs": True, "count": 70000},
                                               each=[# an old tree: a massive trunk under broad, flat, level tables of blue-green foliage, the top flat
                                                     {"height": 34},
                                                     {"height": 38, "girth": 2.3, "bole": 0.3, "crown": {"profile": [(0.0, 0.9), (0.4, 1.0), (0.8, 0.95), (1.0, 0.75)], "wide": 0.46}},
                                                     # a middle-aged tree, still a broad cone, its tiers already wide and level
                                                     {"height": 26, "girth": 1.0, "bole": 0.1, "crown": {"profile": [(0.0, 0.9), (0.2, 1.0), (0.8, 0.35), (1.0, 0.08)], "wide": 0.3, "tier": 2.0, "rise": (-6.0, 4.0, 15.0, 30.0), "leader": 0.8}},
                                                     {"height": 31, "girth": 1.4, "bole": 0.26, "lean": 0.04, "crown": {"flag": (1.0, 0.3), "wide": 0.42}}])),
    # argan: a low, gnarled, thorny tree, short twisted trunks often several, a dense spreading crown of small
    # leaves reaching down nearly to the ground
    "argan": ("af_tree_broadleaf", "W", 4, each(leafy, dict(bark=ARGAN_BARK, leaves=ARGAN, outline="na_spread", clumps=18, cover=4.4, up=0.05, dense=1.5, gnarl=0.55, wave=0.16, lean=0.14,
                                                             pipe=2.3, flare=0.35, twig=0.006, wood_light=0.5, crown={"clump": 0.1, "shell": 0.85, "flat": 0.55, "from": 0.7}, dead=0.15,
                                                             leaf={"shape": "lance", "long": 0.08, "wide": 0.03, "spread": 0.02}),
        dict(height=8, girth=0.7, wide=0.62, bole=0.18, trunks=3, fan=True, stems_spread=0.02, splay=0.45, sag=0.5, clear=0.6, lift=0.1),
        dict(height=10, girth=0.8, wide=0.55, bole=0.22, trunks=2, fan=True, stems_spread=0.015, splay=0.35, skew=0.15, sag=0.45, clear=0.9, lift=0.1),
        dict(height=6, girth=0.6, wide=0.68, bole=0.15, tilt=0.12, sag=0.55, clear=0.4, lift=0.08),
        dict(height=9, girth=0.75, wide=0.58, bole=0.2, trunks=4, fan=True, stems_spread=0.025, splay=0.5, sag=0.4, clear=0.8, lift=0.12, dead=0.3))),
    # cork oak: thick, deeply fissured pale grey cork; a stripped tree shows a bare brick-red trunk up to its
    # first limbs; a rounded, dark, evergreen crown
    "cork_oak": ("af_tree_broadleaf", "W", 4, each(leafy, dict(bark=CORK_OAK_BARK, leaves=CORK_OAK, outline="na_spread", clumps=11, cover=3.8, up=0.0, dense=1.5, gnarl=0.5, wave=0.1, lean=0.1,
                                                                pipe=2.3, flare=0.35, wood_light=0.5, crown={"clump": 0.14, "shell": 0.8, "flat": 0.5, "from": 0.85, "points": 2200}, dead=0.12,
                                                                leaf={"shape": "oval", "long": 0.13, "wide": 0.08, "spread": 0.022, "odd": [(0.06, (120, 128, 104), "any")]}),
        # a short thick trunk of pale fissured cork, twisting heavy limbs spreading wide, and a broad lumpy
        # irregular crown of dark dull grey-green, wider than it is tall
        dict(height=15, girth=1.0, wide=0.6, bole=0.22, skew=0.15, sag=0.3, clear=2.0, lift=0.12),
        # freshly stripped: the trunk and the foot of the big limbs bare and brick-red
        dict(height=13, girth=0.9, wide=0.62, bole=0.24, bark={"stocking": [0.3, STRIPPED_CORK]}, skew=-0.2, sag=0.25, clear=2.2, lift=0.1),
        dict(height=18, girth=1.2, wide=0.56, bole=0.26, trunks=2, fan=True, stems_spread=0.01, splay=0.3, sag=0.3, clear=2.5, lift=0.1),
        dict(height=11, girth=0.85, wide=0.64, bole=0.2, tilt=0.06, gnarl=0.6, bark={"stocking": [0.24, [(78, 34, 24), (130, 66, 44), (176, 106, 74)]]}))),
    # olive: a wild-grown old tree, never pruned: a short, thick, twisted and fluted grey trunk, often split
    # into two or three and hollow between, swollen at the foot, under a broad, irregular, lumpy crown of
    # small silvery grey-green leaves that lets light through
    "olive": ("af_tree_broadleaf", "W", 4, each(leafy, dict(bark=OLIVE_BARK, leaves=OLIVE, outline="na_spread", clumps=12, cover=3.0, up=0.15, dense=1.2, gnarl=0.55, wave=0.16, lean=0.14,
                                                             pipe=2.3, flare=0.5, twig=0.006, step=0.016, wood_light=0.55, crown={"clump": 0.13, "shell": 0.78, "flat": 0.6, "from": 0.8, "points": 2000}, dead=0.12,
                                                             leaf={"shape": "lance", "long": 0.1, "wide": 0.025, "spread": 0.022, "odd": [(0.12, (196, 204, 186), "any"), (0.02, (40, 40, 44), "any")]}),
        # an old tree on a hillside: the trunk split in two, twisted, the foot swollen and hollow between
        dict(height=10, girth=1.1, wide=0.52, bole=0.24, trunks=2, fan=True, stems_spread=0.04, splay=0.3, caudex=[1.2, 1.4, 4], skew=0.15, sag=0.3, clear=1.5, lift=0.12),
        # a big one of the old Maghreb groves gone wild, three-stemmed, broad and lumpy
        dict(height=12, girth=1.3, wide=0.5, bole=0.22, trunks=3, fan=True, stems_spread=0.05, splay=0.35, caudex=[1.5, 1.6, 5], sag=0.25, clear=1.8, lift=0.1),
        # a leaning single trunk, wide crown
        dict(height=8, girth=0.8, wide=0.56, bole=0.25, tilt=0.08, gnarl=0.6, caudex=[0.8, 0.9, 3], skew=-0.2, sag=0.35, clear=1.0, lift=0.12),
        # a wild olive (Olea europaea, the wild form) of the scrub: smaller, darker, many-stemmed
        dict(height=8, girth=0.6, wide=0.5, bole=0.18, trunks=4, fan=True, stems_spread=0.04, splay=0.45, cover=3.6, leaves=[(38, 50, 38), (96, 110, 88), (164, 176, 150)], sag=0.4, clear=0.6, lift=0.1))),
    # the everyday mid-sized tree of African bush and forest edge, standing in for the many kinds no picture is
    # painted for (Combretum, Terminalia, Pterocarpus, Albizia, Vitex, forest understorey and farm-bush trees):
    # a grey-brown, flecked trunk, crooked limbs, an irregular, lumpy, mid to dark green crown. Africa's own
    # picture under the North American name, so the stands keep the name; the borrowed one had the red peeling
    # bark of the Caribbean gumbo-limbo and read as a bare orange tree in the Congo's green
    "tropical_dry_tree": ("af_tree_broadleaf", "W", 4, each(leafy, dict(bark=KIGELIA_BARK, leaves=[(16, 38, 18), (52, 92, 40), (122, 160, 78)], outline="na_spread", clumps=12, cover=3.4,
                                                                         up=0.15, dense=1.3, gnarl=0.35, wave=0.07, lean=0.06, pipe=2.5, flare=0.25, twig=0.008, wood_light=0.5,
                                                                         crown={"clump": 0.14, "shell": 0.8, "flat": 0.5, "from": 0.9, "points": 2200}, dead=0.08,
                                                                         leaf={"long": 0.18, "wide": 0.08, "odd": [(0.04, DRY_LEAF, "any")]}),
        dict(height=9, girth=0.45, wide=0.5, bole=0.3, skew=0.1, sag=0.3, clear=2.0, lift=0.1),
        dict(height=12, girth=0.55, wide=0.46, bole=0.32, sag=0.3, clear=2.5, lift=0.08),
        dict(height=7, girth=0.35, wide=0.56, bole=0.22, trunks=2, fan=True, stems_spread=0.03, splay=0.3, sag=0.35, clear=1.2, lift=0.1),
        # a darker one of the wetter country, more upright
        dict(height=14, girth=0.6, wide=0.4, bole=0.36, leaves=[(12, 32, 16), (40, 80, 36), (104, 146, 70)], cover=3.8, sag=0.25, clear=3.0, lift=0.06))),
    # Aleppo pine: a crooked, often leaning trunk, grey below and reddish-brown on the upper trunk and limbs,
    # a few long crooked limbs carrying an open, irregular, umbrella-ish crown of light green needles in tufts
    # at their ends, with sky showing through; brown cones on the limbs
    "aleppo_pine": ("conifer", "T", 4, con.tree(20, 0.75, ALEPPO_BARK, ALEPPO, bole=0.5, hold=0.75, taper=0.75, flare=(0.25, 0.035), stubs=[6, 0.2, 1.2],
                                               zones=[(0.35, 2.0, ALEPPO_UPPER)], limb_colours=ALEPPO_UPPER["colours"], lean=0.06, sweep=0.12, wave=0.04, kinks=0.05,
                                               crown={"whorled": False, "profile": [(0.0, 0.6), (0.4, 1.0), (0.8, 0.95), (1.0, 0.55)], "wide": 0.34, "tier": 0.8, "per": 3.0, "ragged": 0.6, "gaps": 0.15,
                                                      "rise": (0.0, 25.0, 25.0, 45.0), "unruly": 16.0, "limb": 0.035, "bend": 1.4, "leader": 0.0},
                                               leaf={"inner": 0.4, "spread": 0.4, "sag": -0.2, "habit": "out", "size": 1.0, "flat": 0.6, "long": 0.4, "wide": 0.04, "cover": 1.9, "twigs": True, "count": 52000,
                                                     "odd": [(0.03, (126, 80, 50), "any")]},
                                               each=[{"height": 20},
                                                     # an old tree of the Tell hills, leaning hard from the slope, its crown flung to one side
                                                     {"height": 17, "lean": 0.16, "sweep": 0.2, "bole": 0.42, "crown": {"wide": 0.34, "flag": (1.0, 0.5)}},
                                                     {"height": 24, "girth": 0.75, "bole": 0.58, "sweep": -0.1, "kinks": 0.07},
                                                     # a younger tree: a loose, open cone, still with low limbs
                                                     {"height": 13, "girth": 0.36, "bole": 0.22, "lean": 0.04, "crown": {"wide": 0.26, "profile": [(0.0, 0.9), (0.3, 1.0), (1.0, 0.25)]}}])),
    # tamarisk (athel): a rugged leaning trunk, grey-green feathery jointed twigs weeping in curtains
    "tamarisk": ("af_tree_broadleaf", "W", 4, each(leafy, dict(bark=TAMARISK_BARK, leaves=TAMARISK, outline="round", clumps=16, cover=3.4, up=0.2, dense=1.2, gnarl=0.45, wave=0.12, lean=0.12,
                                                                pipe=2.4, flare=0.3, twig=0.005, wood_light=0.55, crown={"clump": 0.11, "shell": 0.85, "flat": 0.6, "from": 0.8}, dead=0.15, leafy=10.0, kill=2.6,
                                                                leaf={"shape": "needle", "habit": "hang", "long": 0.3, "wide": 0.03, "droop": 0.006, "spread": 0.012}),
        dict(height=10, girth=0.7, wide=0.45, bole=0.22, weep=[0.7, 0.2, 0.15], trunks=2, fan=True, stems_spread=0.01, splay=0.3),
        dict(height=8, girth=0.6, wide=0.5, bole=0.2, weep=[0.65, 0.18, 0.12], tilt=0.1, trunks=3, fan=True, stems_spread=0.02, splay=0.4),
        dict(height=12, girth=0.9, wide=0.42, bole=0.26, weep=[0.75, 0.22, 0.18], skew=0.15),
        # half buried in a sand hummock of its own making, many stems, rugged
        dict(height=6, girth=0.5, wide=0.55, bole=0.15, weep=[0.6, 0.2, 0.1], trunks=4, fan=True, stems_spread=0.04, splay=0.5, dead=0.3))),

    # ---- the mountains of Ethiopia and East Africa ----
    # tree heath: a gnarled small tree of fine needle-like foliage in upright brushes, draped with grey-green
    # beards of Usnea; above the heath forest, a scrub of it head-high
    "tree_heath": ("af_tree_broadleaf", "M", 5, each(leafy, dict(bark=HEATH_BARK, leaves=HEATH, outline="round", clumps=10, cover=3.0, up=0.4, dense=1.2, gnarl=0.5, wave=0.12, lean=0.12,
                                                                  twig=0.006, step=0.018, wood_light=0.55, crown={"clump": 0.11, "shell": 0.8, "flat": 0.9, "from": 0.8}, dead=0.25, leafy=4.0,
                                                                  leaf={"shape": "needle", "habit": "up", "long": 0.2, "wide": 0.012, "spread": 0.014, "odd": [(0.05, (150, 150, 110), "any")]},
                                                                  lichen=[170, 0.8, USNEA]),
        # a gnarled small tree of fine needle foliage in upright bristly brushes, grey-green beards of Usnea
        # hanging from every limb
        dict(height=7, girth=0.35, wide=0.3, bole=0.25, trunks=2, fan=True, stems_spread=0.01, splay=0.2),
        dict(height=5, girth=0.3, wide=0.34, bole=0.22, trunks=3, fan=True, stems_spread=0.02, splay=0.3, tilt=0.08, lichen=[190, 0.8, USNEA]),
        dict(height=8, girth=0.42, wide=0.28, bole=0.3, skew=0.2, lichen=[220, 0.9, USNEA]),
        # the scrub above the heath forest
        dict(height=2.0, girth=0.1, wide=0.5, bole=0.08, trunks=5, fan=True, stems_spread=0.08, splay=0.4, lichen=[70, 0.35, USNEA], crown={"from": 2.0}, leaf={"long": 0.1, "wide": 0.008}),
        dict(height=1.4, girth=0.07, wide=0.55, bole=0.06, trunks=6, fan=True, stems_spread=0.1, splay=0.45, lichen=[20, 0.25, USNEA], crown={"from": 2.5}, leaf={"long": 0.08, "wide": 0.007}))),
    # African pencil cedar (Juniperus procera): a tall dark conifer, conical when young, an old tree's crown
    # ragged and flat-topped; shaggy bark in long strips
    "african_juniper": ("af_tree_broadleaf", "T", 4, each(leafy, dict(bark=JUNIPER_WOOD, leaves=AF_JUNIPER, outline="na_egg", clumps=24, cover=4.6, up=0.08, dense=1.6, gnarl=0.3, wave=0.02, lean=0.02,
                                                                       pipe=2.5, flare=0.3, step=0.012, wood_light=0.45, crown={"clump": 0.07, "shell": 0.8, "flat": 0.6, "from": 1.0, "points": 2600}, dead=0.1, kill=2.4,
                                                                       leaf={"shape": "needle", "habit": "hang", "long": 0.3, "wide": 0.05, "droop": 0.012, "spread": 0.012}),
        # an old tree: a straight shaggy trunk under a tall, dark, irregular crown of hanging sprays, lumpy
        # and gappy, its top blunt and ragged
        dict(height=30, girth=1.0, wide=0.17, bole=0.3, sag=0.3, clear=8.0, lift=0.08),
        dict(height=34, girth=1.3, wide=0.2, bole=0.38, outline="af_flat", skew=0.15, clumps=12),
        # a young tree, a dark loose cone
        dict(height=18, girth=0.5, wide=0.15, bole=0.1, outline="na_spire", up=0.15),
        dict(height=26, girth=0.9, wide=0.19, bole=0.3, tilt=0.03, skew=-0.2, clumps=11))),
    # blue gum: Australia's own E. globulus as plants.py paints it, at its wild height: tall slender pale
    # trunks shedding grey bark in strips, a narrow, open crown of hanging grey-green leaves high up
    "eucalyptus": ("tree", "T", 3, plants.gum(45, 1.4, plants.half_bark(plants.ROUGH_GREY, BLUE_GUM_BARK, 0.08), plants.GUM_BLUE, "tall", 0.2, 0.5, 18, 24000,
                                              lean=0.02, wave=0.015, dense=0.8, crown={"clump": 0.04}, step=0.011)),
}
