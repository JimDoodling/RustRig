"""The broadleaved trees and palms of North America: maple, oak, aspen, birch, cottonwood, the trees of the tropics, palms and mangrove.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). PAINTERS names any painter of this module's own that the shared ones do not cover:
name -> {"grow": function(rng, spec) giving something with paint(wide, high), "sway": how far its top leans in
a breeze as a share of its height, "lies": True for a thing that lies on the ground and takes its slope}.

Two painters are this module's own. "broadleaf_tree" grows a tree as wood.py does (the same skeleton, limbs, bark and
leaves) and then adds what these trees have that a gum does not: a different tree for each picture of a kind
(its settings hold one whole tree under "each" for every picture, so the pictures differ in age and shape, not
only by chance); a lean, a one-sided crown or limbs that sag to the ground; twigs of another colour than the
trunk (a birch is white only where it is thick); the black scars of aspen and birch; plank buttresses;
stilt roots that fork; hanging moss, lianas and air roots; tufts of flowers. "broadleaf_palm" paints a palm on a trunk
that may curve, with feather fronds whose leaflets hang, or fans, a crownshaft, old leaf bases and nuts.
Sizes are real, in metres."""
import numpy as np

import wood
from paint import Plant
from tufts import blade
from wood import SKY, SUN

# ---- crown outlines of this module's own, beside wood.CROWNS (width at each height, 0 lowest leaves to 1 top) ----
wood.CROWNS.setdefault("na_flat", lambda t: np.where(t < 0.5, 0.08 + 0.92 * (np.clip(t, 0.0, 1.0) / 0.5) ** 2.4, np.sqrt(np.clip(1.0 - ((t - 0.5) / 0.5) ** 3, 0.0, 1.0))))
wood.CROWNS.setdefault("na_spread", lambda t: np.clip(1.0 - np.clip(t, 0.0, 1.0) ** 2.6, 0.0, 1.0) ** 0.5 * (0.82 + 0.18 * np.clip(t * 6.0, 0.0, 1.0)))
wood.CROWNS.setdefault("na_egg", lambda t: np.clip(np.sin(np.pi * np.clip(t, 0.0, 1.0) ** 0.72), 0.0, 1.0) ** 0.6)
wood.CROWNS.setdefault("na_spire", lambda t: np.clip(np.sin(np.pi * np.clip(t, 0.0, 1.0) ** 0.6), 0.0, 1.0) ** 0.85)

# ---- bark: dark, middle, sunlit; marks are what it is like close up (see wood._bark_marks) ----
MAPLE_BARK = {"colours": [(56, 51, 46), (104, 97, 88), (152, 145, 133)], "marks": ("streak", [(40, 36, 32), (128, 121, 110), (70, 64, 58)], 1.2)}
OAK_BARK = {"colours": [(64, 61, 56), (116, 111, 102), (168, 163, 152)], "marks": ("streak", [(44, 41, 38), (140, 135, 124), (84, 80, 74)], 1.3)}
RED_OAK_BARK = {"colours": [(44, 40, 38), (86, 80, 74), (132, 126, 116)], "marks": ("streak", [(28, 26, 24), (116, 110, 100)], 1.2)}
TULIP_BARK = {"colours": [(60, 56, 50), (110, 104, 94), (160, 154, 141)], "marks": ("streak", [(42, 38, 34), (150, 146, 134), (80, 74, 66)], 1.1)}
BEECH_BARK = {"colours": [(92, 92, 90), (150, 150, 146), (200, 200, 194)], "marks": ("patch", [(170, 172, 166), (128, 128, 124), (182, 186, 172)], 0.35)}
HICKORY_BARK = {"colours": [(60, 56, 52), (108, 102, 96), (156, 150, 142)], "marks": ("streak", [(34, 32, 30), (136, 130, 122), (50, 46, 44)], 1.6)}
LIVE_OAK_BARK = {"colours": [(34, 30, 27), (70, 63, 56), (112, 103, 92)], "marks": ("streak", [(22, 20, 18), (92, 84, 74), (60, 70, 52)], 1.4)}
ASPEN_TWIG = [(52, 48, 40), (98, 92, 76), (144, 136, 116)]
ASPEN_BARK = {"colours": [(146, 152, 132), (210, 215, 196), (243, 245, 233)], "marks": ("patch", [(190, 198, 172), (226, 230, 212)], 0.25),
              "twigs": [ASPEN_TWIG, 0.012, 0.05], "scars": ("eyes", 1.0)}
BIRCH_TWIG = [(40, 27, 24), (80, 56, 48), (120, 90, 76)]
BIRCH_BARK = {"colours": [(152, 148, 144), (234, 230, 222), (255, 253, 247)], "marks": ("patch", [(226, 204, 178), (244, 240, 232), (206, 198, 190)], 0.3),
              "twigs": [BIRCH_TWIG, 0.014, 0.05], "scars": ("bars", 1.0)}
COTTONWOOD_BARK = {"colours": [(60, 55, 48), (112, 105, 92), (164, 157, 140)], "marks": ("streak", [(36, 32, 28), (140, 133, 118), (52, 47, 42)], 1.7)}
WILLOW_BARK = {"colours": [(30, 26, 22), (64, 56, 48), (104, 94, 82)], "marks": ("streak", [(18, 16, 14), (86, 76, 66)], 1.4)}
SANDBAR_BARK = {"colours": [(60, 46, 38), (112, 92, 76), (160, 140, 120)], "marks": None}
ALDER_BARK = {"colours": [(92, 94, 90), (158, 160, 154), (206, 208, 200)], "marks": ("patch", [(230, 231, 224), (214, 216, 208), (240, 240, 234), (118, 134, 98), (176, 178, 170), (132, 134, 128)], 1.0),
              "twigs": [[(46, 38, 34), (90, 76, 66), (134, 118, 104)], 0.014, 0.05]}
VALLEY_OAK_BARK = {"colours": [(56, 52, 48), (104, 98, 90), (152, 146, 134)], "marks": ("fleck", [(26, 24, 22), (150, 144, 132), (30, 28, 26)], 2.6)}
BLUE_OAK_BARK = {"colours": [(78, 76, 72), (134, 130, 122), (184, 180, 170)], "marks": ("fleck", [(44, 42, 40), (170, 166, 156), (50, 48, 46)], 2.4)}
MESQUITE_BARK = {"colours": [(28, 23, 20), (60, 49, 42), (98, 83, 70)], "marks": ("streak", [(16, 13, 12), (84, 70, 58)], 1.5)}
PALO_VERDE_BARK = {"colours": [(66, 92, 42), (122, 152, 66), (180, 200, 108)], "marks": ("fleck", [(96, 120, 56), (150, 176, 90)], 0.4)}
BLUE_PALO_VERDE_BARK = {"colours": [(62, 92, 66), (112, 148, 108), (170, 198, 156)], "marks": ("fleck", [(90, 122, 90), (144, 176, 134)], 0.4)}
ENCINO_BARK = {"colours": [(32, 29, 27), (66, 60, 55), (106, 99, 90)], "marks": ("streak", [(20, 18, 17), (88, 82, 74)], 1.4)}
BURSERA_BARK = {"colours": [(88, 42, 30), (150, 78, 50), (200, 120, 80)], "marks": ("patch", [(186, 122, 82), (128, 118, 66), (170, 92, 58), (132, 64, 40), (206, 150, 104)], 0.22)}
CUACHALALATE_BARK = {"colours": [(96, 74, 56), (158, 128, 100), (206, 180, 150)], "marks": ("patch", [(196, 168, 136), (132, 132, 96), (226, 204, 176)], 0.9)}
PALE_TRUNK = {"colours": [(108, 102, 90), (168, 160, 144), (214, 208, 192)], "marks": ("patch", [(190, 190, 172), (146, 152, 126), (196, 182, 168), (140, 134, 120)], 0.4)}
CEIBA_BARK = {"colours": [(90, 92, 86), (150, 152, 142), (200, 202, 190)], "marks": ("fleck", [(120, 132, 108), (176, 178, 166), (104, 106, 98)], 1.6)}
MANGROVE_BARK = {"colours": [(52, 40, 34), (104, 84, 70), (152, 130, 110)], "marks": ("fleck", [(70, 56, 48), (128, 110, 94)], 0.7)}
MANGROVE_ROOT = [(66, 40, 30), (132, 90, 68), (190, 150, 120)]
OHIA_BARK = {"colours": [(32, 30, 28), (68, 64, 60), (110, 105, 98)], "marks": ("streak", [(20, 19, 18), (92, 88, 82), (120, 112, 100)], 1.5)}
SABAL_TRUNK = [(62, 56, 50), (112, 104, 94), (158, 150, 138)]
COCONUT_TRUNK = [(84, 78, 70), (140, 132, 120), (188, 180, 166)]
ROYAL_TRUNK = [(128, 126, 120), (192, 190, 181), (232, 230, 222)]
ROYAL_SHAFT = [(34, 84, 40), (82, 146, 66), (146, 196, 104)]
BOOT = [(70, 60, 50), (128, 114, 96), (176, 162, 140)]

# ---- leaves: dark, middle, sunlit ----
MAPLE = [(18, 42, 22), (54, 102, 44), (128, 170, 72)]
EAST_OAK = [(14, 34, 20), (44, 84, 40), (112, 150, 70)]
TULIP = [(22, 50, 24), (66, 120, 48), (148, 188, 82)]
BEECH_LEAF = [(18, 44, 22), (58, 108, 46), (138, 178, 78)]
LIVE_OAK = [(12, 26, 18), (40, 66, 40), (100, 124, 74)]
ASPEN = [(38, 64, 30), (102, 146, 62), (184, 208, 106)]
BIRCH = [(28, 56, 28), (80, 130, 56), (162, 198, 96)]
COTTONWOOD = [(28, 54, 26), (82, 130, 52), (172, 202, 96)]
WILLOW = [(50, 72, 46), (114, 146, 88), (192, 210, 148)]
SANDBAR = [(64, 82, 62), (132, 156, 116), (204, 218, 176)]
ALDER = [(14, 38, 22), (46, 92, 44), (114, 158, 74)]
VALLEY_OAK = [(20, 40, 22), (60, 96, 46), (136, 160, 84)]
BLUE_OAK = [(38, 56, 52), (90, 118, 104), (162, 184, 158)]
MESQUITE = [(40, 54, 30), (94, 120, 60), (166, 184, 108)]
PALO_VERDE = [(64, 90, 40), (118, 148, 62), (176, 198, 100)]
BLUE_PALO_VERDE = [(60, 90, 66), (108, 144, 104), (168, 196, 152)]
ENCINO = [(10, 24, 16), (36, 60, 36), (94, 116, 66)]
BURSERA = [(28, 58, 24), (82, 132, 50), (160, 196, 92)]
CANOPY = [(8, 30, 16), (28, 78, 34), (100, 154, 64)]
CEIBA = [(20, 50, 24), (62, 114, 50), (140, 180, 86)]
RED_MANGROVE = [(8, 32, 18), (30, 82, 40), (112, 160, 72)]
OHIA = [(22, 36, 28), (60, 86, 60), (130, 150, 108)]
OHIA_GREY = [(40, 50, 44), (92, 110, 94), (164, 178, 156)]
SABAL = [(24, 46, 34), (66, 104, 72), (140, 172, 120)]
COCONUT = [(22, 50, 22), (66, 116, 44), (154, 190, 80)]
ROYAL = [(16, 46, 22), (52, 108, 46), (132, 180, 84)]
FROND_DEAD = [(84, 68, 48), (140, 118, 86), (186, 164, 126)]
SPANISH_MOSS = [(84, 92, 82), (128, 136, 122), (176, 182, 166)]

DRY_LEAF = (150, 110, 70)
YELLOW_LEAF = (206, 190, 70)


# ---- the settings of one tree ----

def leafy(height, girth, bark, leaves, outline="round", wide=0.4, bole=0.3, clumps=22, cover=6.0, **more):
    """A broadleaved tree: a closed crown of leaves facing every way. On a tall tree a painted leaf stands for
    a spray of leaves. `cover` is how many times over its leaves would cover the crown as the eye sees it (2 is
    airy, 7 shuts out the sky); the number of leaves is worked out from it unless `count` is given. Anything
    in `more` is set over this; `crown`, `leaf` and `bark` are added to what is here, not put in its place."""
    spec = {
        "height": height, "bole": bole, "girth": girth, "lean": 0.03, "wave": 0.02, "gnarl": 0.14, "up": 0.1,
        "crown": {"shape": outline, "wide": wide, "clumps": clumps, "clump": 0.09, "points": 2200, "shell": 0.75, "from": 1.0},
        "bark": bark, "dense": 1.5, "dead": 0.04,
        "leaf": {"long": min(max(0.07, height * 0.013), 0.34), "habit": "any", "shape": "oval", "spread": min(0.03, 0.5 / height), "colours": leaves, "odd": None},
    }
    for key, value in more.items():
        spec[key] = {**spec[key], **value} if key in ("crown", "leaf", "bark") else value
    leaf = spec["leaf"]
    leaf.setdefault("wide", leaf["long"] * 0.6)
    if "count" in spec:
        leaf["count"] = spec.pop("count")
    else:
        seen = 2.0 * wide * height * height * (1.0 - bole * spec["crown"]["from"]) * 0.7  # the crown's area as the eye sees it
        count = cover * seen / (leaf["long"] * leaf["wide"] * 0.7)
        if count > 70000:  # no more leaves than that: bigger sprays instead
            grow = np.sqrt(count / 70000)
            leaf["long"], leaf["wide"], count = leaf["long"] * grow, leaf["wide"] * grow, 70000
        leaf["count"] = int(count)
    return spec


def each(maker, common: dict, *pictures: dict) -> dict:
    """The settings of a kind whose every picture is a tree of its own: `common` with each of `pictures` set
    over it in turn, made by `maker` (leafy, or a palm's plain settings)."""
    made = []
    for picture in pictures:
        both = dict(common)
        for key, value in picture.items():
            both[key] = {**both[key], **value} if key in ("crown", "leaf", "bark") and key in both else value
        made.append(maker(**both))
    return {"each": made, "height": max(one.get("height", one.get("trunk", 0.0)) for one in made)}


def _picture(spec: dict) -> dict:
    """The settings of the picture being painted."""
    several = spec.get("each")
    return several[spec.get("number", 0) % len(several)] if several else spec


def _tone(colours, lit) -> np.ndarray:
    dark, mid, bright = (np.array(colour, np.float64) for colour in colours)
    lit = float(np.clip(lit, 0.0, 1.0))
    return dark + (mid - dark) * (lit / 0.5) if lit < 0.5 else mid + (bright - mid) * ((lit - 0.5) / 0.5)


# ---- the broadleaf painter ----

def tree(rng: np.random.Generator, spec: dict) -> Plant:
    """One broadleaved tree: grown as wood.grow grows one, then given whatever else its settings name."""
    spec = _picture(spec)
    plant = Plant()
    height = spec["height"] * rng.uniform(0.96, 1.04)
    nodes, parents = wood._skeleton(rng, spec, height)
    nodes = _bent(rng, nodes, spec, height)
    radii, carried = wood._thickness(nodes, parents, spec, height)
    leaves = wood._leaves(rng, nodes, parents, radii, carried, spec, height)
    clear = spec.get("clear", 0.0)  # nothing of the crown comes nearer the ground than this, metres
    if clear > 0.0 and len(leaves["at"]):
        floor = clear * 0.75
        low = leaves["at"][:, 1] < floor
        leaves["at"][low, 1] = floor + np.abs(leaves["at"][low, 1] - floor) * 0.6
    shade = wood._Shade(leaves["at"], spec.get("dense", 1.0)) if len(leaves["at"]) else None
    shift = np.zeros(3)
    if spec.get("buttress"):
        _buttresses(plant, rng, spec, radii[0])
    lit = _SideLit(shade, spec.get("wood_light", 0.3)) if shade is not None else None
    if "twigs" in spec["bark"]:
        _paint_wood(plant, rng, nodes, parents, radii, spec, height, lit)
    else:
        wood._paint_wood(plant, rng, nodes, parents, radii, spec, height, lit, shift)
    if spec["bark"].get("scars"):
        _scars(plant, rng, nodes, parents, radii, spec, height, shade)
    if spec.get("props"):
        _stilt_roots(plant, rng, nodes, radii, spec, height)
    if spec.get("drops"):
        _air_roots(plant, rng, nodes, radii, spec, height)
    if spec.get("lianas"):
        _lianas(plant, rng, nodes, radii, spec, height)
    if spec.get("moss"):
        _moss(plant, rng, nodes, radii, spec, height, shade)
    if len(leaves["at"]):
        wood._paint_leaves(plant, rng, leaves, spec, shade, shift, height)
        if spec.get("tufts"):
            _tufts(plant, rng, leaves["at"], spec, shade)
    return plant


class _SideLit:
    """The crown's shade as its wood feels it. Under a closed crown no sun comes down the trunk, but light
    comes in under it from the side, off the sky and the ground: `floor` is the least light any wood gets."""

    def __init__(self, shade, floor: float):
        self.shade, self.floor = shade, floor

    def light(self, places: np.ndarray) -> np.ndarray:
        return self.floor + (1.0 - self.floor) * self.shade.light(places)


def _bent(rng, nodes: np.ndarray, spec: dict, height: float) -> np.ndarray:
    """The whole tree leant, pushed to one side or weighed down, as wind, water and its own weight do.
    tilt: how far the top stands off to the right (left if less than 0), as a share of the height, most of it
    low down so the crown rises again; skew: the crown grows that much further to the right than the left;
    sag: how far the limbs come down by the crown's edge (1: all the way to `clear`, the lowest a limb may
    come, metres); lift: some limbs stay this share of the height above that, so the crown's skirt is ragged."""
    nodes = nodes.copy()
    y = np.clip(nodes[:, 1] / height, 0.0, 1.5)
    tilt = spec.get("tilt", 0.0)
    if tilt:
        nodes[:, 0] += tilt * height * y ** 0.75
        nodes[:, 1] *= np.sqrt(max(1.0 - min(tilt * tilt, 0.5), 0.3))
    skew = spec.get("skew", 0.0)
    if skew:
        off = nodes[:, 0] - tilt * height * y ** 0.75
        nodes[:, 0] += off * np.where(off > 0.0, skew, -skew) * np.clip(y * 3.0, 0.0, 1.0)
    sag = spec.get("sag", 0.0)
    if sag:
        wide = spec["crown"]["wide"] * height
        far = np.hypot(nodes[:, 0], nodes[:, 2]) / wide
        around = np.arctan2(nodes[:, 2], nodes[:, 0])
        waves = rng.uniform(0.0, 6.28, 3)
        ragged = np.clip(0.5 + 0.45 * np.sin(2.0 * around + waves[0]) + 0.35 * np.sin(5.0 * around + waves[1]) + 0.2 * np.sin(9.0 * around + waves[2]), 0.0, 1.0)
        floor = spec.get("clear", 0.0) + spec.get("lift", 0.0) * height * ragged
        pull = np.clip(sag * np.clip(far, 0.0, 1.4) ** 2.2, 0.0, 0.94) * np.clip((0.8 - y) / 0.45, 0.0, 1.0)  # the top of the crown stays up
        nodes[:, 1] -= np.clip(nodes[:, 1] - floor, 0.0, None) * pull
    return nodes


def _paint_wood(plant, rng, nodes, parents, radii, spec, height, shade) -> None:
    """wood._paint_wood for a tree whose thin limbs are not the colour of its trunk. bark["twigs"] is [the
    twigs' colours, the limb radius at and below which they are all twig, the radius from which all trunk]."""
    bark = spec["bark"]
    twig, thin, thick = bark["twigs"]
    twig = np.array(twig, np.float64)
    trunk = np.array(bark["colours"], np.float64)
    fine = height * 0.004
    stocking = bark.get("stocking")
    light = shade.light(nodes) if shade is not None else np.ones(len(nodes))
    light = 0.35 + 0.65 * light
    under = nodes[:, 1] < height * spec["bole"] * 0.8
    if under.any():
        light[under] = float(np.mean(light[under]))
    for n in range(1, len(nodes)):
        if parents[n] >= 0:
            light[n] = 0.82 * light[parents[n]] + 0.18 * light[n]
    across_at = wood._across(nodes, parents, radii)
    main = wood._main_child(parents, radii)
    for n in range(1, len(nodes)):
        p = parents[n]
        if p < 0:
            continue
        a, b = nodes[p], nodes[n]
        ra, rb = radii[p], radii[n]
        share = float(np.clip((rb - thin) / (thick - thin), 0.0, 1.0))
        colours = twig + (trunk - twig) * share
        if stocking and nodes[n, 1] < stocking[0] * height * (1.0 + 0.15 * np.sin(n * 0.7)):
            colours = np.array(stocking[1], np.float64)
            share = 0.0
        dark, mid, bright = (colour * light[n] + SKY * 0.12 * (1.0 - light[n]) for colour in colours)
        along = b[:2] - a[:2]
        length = np.hypot(*along)
        if length < 1e-9:
            continue
        along /= length
        z = b[2]
        if max(ra, rb) < fine:
            plant.line(z, [a[:2], b[:2]], ra + rb, mid * rng.uniform(0.9, 1.08))
            continue
        across_b = across_at[n]
        if main[p] == n:
            across_a = across_at[p]
        else:
            across_a, ra = across_b, min(ra, rb * 1.15)
            plant.disc(z - 1e-4, a[:2], ra, mid, sides=8)
        for near, far, tone in (wood._ROUND_FINE if max(ra, rb) > height * 0.025 else wood._ROUND):
            colour = dark + (mid - dark) * (tone / 0.5) if tone < 0.5 else mid + (bright - mid) * ((tone - 0.5) / 0.5)
            plant.polygon(z, [a[:2] + across_a * ra * near, b[:2] + across_b * rb * near, b[:2] + across_b * rb * far, a[:2] + across_a * ra * far], colour)
        marks = bark.get("marks")
        if marks and share > 0.6 and max(ra, rb) > fine * 2.5:
            wood._bark_marks(plant, rng, a[:2], along, across_b, length, ra, rb, z + 2e-4, marks, light[n], mid, height)


def _scars(plant, rng, nodes, parents, radii, spec, height, shade) -> None:
    """The black marks of smooth white bark. "eyes" (aspen): a dark lens with a brow over it wherever a limb
    was shed, and one under every living limb. "bars" (birch): thin dark lines across the stem, and a dark
    chevron under every limb."""
    kind, share = spec["bark"]["scars"]
    thin = spec["bark"]["twigs"][2] * 0.7 if "twigs" in spec["bark"] else spec["girth"] * 0.1
    rough = spec["bark"].get("foot")  # [share of the height, colour]: old bark at the ground has gone dark and furrowed
    foot = rough[0] * height if rough else 0.0
    across_at = wood._across(nodes, parents, radii)
    main = wood._main_child(parents, radii)
    light = 0.45 + 0.55 * (shade.light(nodes) if shade is not None else np.ones(len(nodes)))
    black = np.array([34.0, 31.0, 28.0])

    def eye(z, centre, along, across, size, tone):
        plant.disc(z, centre, size * 0.55, black * tone, sides=8, squash=0.5, turn=np.arctan2(across[1], across[0]))
        brow = [centre - across * size - along * size * 0.55, centre - across * size * 0.55 + along * size * 0.3, centre + along * size * 0.5,
                centre + across * size * 0.55 + along * size * 0.3, centre + across * size - along * size * 0.55]
        plant.line(z, brow, size * 0.22, black * tone * 1.25)

    def chevron(z, centre, along, across, size, tone):
        plant.line(z, [centre - across * size - along * size * 0.9, centre, centre + across * size - along * size * 0.9], size * 0.3, black * tone)
        plant.disc(z, centre - along * size * 0.1, size * 0.4, black * tone, sides=6, squash=0.7)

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
        z = nodes[n, 2] + 3e-4
        if nodes[n, 1] < foot:  # furrows, close set at the ground and fewer up the stem
            old = (1.0 - nodes[n, 1] / foot) ** 1.3
            for _ in range(rng.poisson(length * r * old * 900.0)):
                off = rng.uniform(-0.95, 0.95)
                centre = a + along * length * rng.uniform(0.0, 1.0) + across * r * off
                run = rng.uniform(0.04, 0.14) * (0.5 + old)
                plant.line(z, [centre - along * min(run, max(centre[1], 0.0)), centre + along * run], r * rng.uniform(0.08, 0.2) * (1.0 - abs(off) * 0.6),
                           np.array(rough[1], np.float64) * light[n] * rng.uniform(0.6, 1.3) * (1.0 + 0.25 * off))
            if old > 0.45:
                continue
        if main[p] != n and radii[p] > thin * 1.3:  # a limb leaves the stem here: its collar scar, on the stem under it
            stem = across_at[p]
            way = np.sign(along @ stem) or 1.0
            centre = a + stem * way * radii[p] * rng.uniform(0.25, 0.6)
            up = np.array([-stem[1], stem[0]])
            up = up if up[1] > 0 else -up
            size = min(r * 1.6, radii[p] * 0.5)
            (eye if kind == "eyes" else chevron)(nodes[p, 2] + 3e-4, centre - up * size * 0.4, up, stem, size, light[p])
            continue
        if kind == "eyes":
            for _ in range(rng.poisson(length * share * 0.8)):
                off = rng.uniform(-0.6, 0.6)
                size = r * rng.uniform(0.3, 0.62) * (1.0 - abs(off) * 0.6)
                eye(z, a + along * length * rng.uniform(0.0, 1.0) + across * r * off, along, across, size, light[n] * (1.0 + 0.2 * off))
            for _ in range(rng.poisson(length * share * 5.0)):  # and the fine lines across it
                off = rng.uniform(-0.8, 0.8)
                half = r * rng.uniform(0.08, 0.3) * (1.0 - abs(off))
                centre = a + along * length * rng.uniform(0.0, 1.0) + across * r * off
                plant.line(z, [centre - across * half, centre + across * half], max(0.006, r * 0.035), (black * 2.2) * light[n])
        else:
            for _ in range(rng.poisson(length * share * 14.0)):
                off = rng.uniform(-0.85, 0.85)
                half = r * rng.uniform(0.1, 0.45) * (1.0 - abs(off)) ** 0.7
                centre = a + along * length * rng.uniform(0.0, 1.0) + across * r * off
                plant.line(z, [centre - across * half, centre + across * half], max(0.007, r * rng.uniform(0.03, 0.07)), black * light[n] * rng.uniform(0.9, 1.6))
            if rng.uniform() < length * share * 0.5:  # a strip of bark curling off at the stem's edge
                side = rng.choice([-1.0, 1.0])
                root = a + along * length * rng.uniform(0.0, 1.0) + across * side * r * 0.96
                curl = np.array(rng.choice([(238, 220, 190), (250, 246, 236), (214, 180, 150)]), np.float64)
                plant.line(z, [root, root + across * side * r * 0.3 - along * r * 0.25, root + across * side * r * 0.42 - along * r * 0.6], max(0.012, r * 0.1), curl * light[n])


def _buttresses(plant, rng, spec, foot_radius: float) -> None:
    """Plank buttresses: thin fins of wood, each running from a way up the trunk out along the ground, no two
    the same size. spec["buttress"] is [how high up the trunk the tallest start, how far out the longest
    reach, how many], metres."""
    high, reach, count = spec["buttress"]
    colours = spec["bark"]["colours"]
    start = rng.uniform(0.0, 2.0 * np.pi)
    for k in range(count):
        around = start + (k + rng.uniform(-0.35, 0.35)) * 2.0 * np.pi / count
        out, deep = np.cos(around), np.sin(around)
        size = rng.uniform(0.4, 1.0)
        top, far = high * size * rng.uniform(0.8, 1.1), reach * size * rng.uniform(0.75, 1.15)
        s = np.linspace(0.0, 1.0, 14)
        run = foot_radius * 0.5 + (far - foot_radius * 0.5) * s
        rise = top * (1.0 - s) ** rng.uniform(1.5, 2.1) * (1.0 + 0.05 * np.sin(s * rng.uniform(5.0, 9.0)))
        edge = np.stack([run * out, rise], axis=1)
        z = deep * foot_radius * 1.3 + (0.03 if deep > 0 else -0.03) + 1e-3 * k
        # a fin's face is lit by how it stands to the sun: square to it, bright; edge on to it, dull
        facing = abs(-deep * SUN[0] + out * SUN[2])
        lit = float(np.clip(0.16 + 0.75 * facing + (0.1 if deep > 0 else -0.1) + rng.normal(0.0, 0.05), 0.04, 0.95))
        face = _tone(colours, lit)
        back = np.array([[0.0, -0.03], [0.0, top]])
        plant.polygon(z, np.concatenate([back[1:], edge, [[edge[-1, 0], -0.03]], back[:1]]), face)
        # it stands in its own shade where it joins the trunk, and its thin top edge catches the light
        for share, dim in ((0.55, 0.9), (0.28, 0.8)):
            inner = np.stack([run * out * share, np.minimum(rise, top * 0.97)], axis=1)
            plant.polygon(z + 1e-5 / share, np.concatenate([back[1:], inner, [[inner[-1, 0], -0.03]], back[:1]]), face * dim)
        plant.line(z + 2e-4, edge + np.array([0.0, -0.01]), max(0.05, far * 0.022), _tone(colours, min(lit + 0.4, 1.0)))
        plant.line(z + 1e-4, edge - np.array([0.0, max(0.09, far * 0.04)]), max(0.04, far * 0.016), face * 0.72)
        for _ in range(int(5 + far * 1.5)):  # the grain of it runs down and out
            t = rng.uniform(0.05, 0.85)
            u = rng.uniform(0.1, 0.8)
            at = np.array([np.interp(t, s, run) * out, np.interp(t, s, rise) * u])
            plant.line(z + 15e-5, [at, at + np.array([out * far * 0.07, -np.interp(t, s, rise) * 0.12])], max(0.025, far * 0.007), face * rng.uniform(0.76, 1.1))


def _stilt_roots(plant, rng, nodes, radii, spec, height) -> None:
    """A red mangrove's stilt roots: arches from the trunk to the mud, with smaller arches springing from them
    and from those. spec["props"] is [how many leave the trunk, the share of the height up to which they leave
    it, how far out they reach as a share of the height]."""
    count, upto, reach = spec["props"]
    reach *= height
    colours = spec.get("root", spec["bark"]["colours"])
    wide = spec["girth"] * 0.42
    stem = np.flatnonzero((radii > radii.max() * 0.4) & (nodes[:, 1] > 0.05 * height) & (nodes[:, 1] < upto * height))
    if len(stem) == 0:
        stem = np.array([0])

    def arch(start, side, far, thick, depth, turn):
        end = np.array([start[0] + side * far, -0.03])
        knee = np.array([start[0] + side * far * rng.uniform(0.65, 1.0), start[1] * rng.uniform(0.8, 1.1) + far * 0.12])
        t = np.linspace(0.0, 1.0, 10)[:, None]
        curve = (1 - t) ** 2 * start + 2 * (1 - t) * t * knee + t ** 2 * end
        near = depth > 0
        plant.line(depth, curve, thick, _tone(colours, 0.42 if near else 0.14) * rng.normal(1.0, 0.07))
        if near:
            plant.line(depth + 1e-4, curve[:8] + np.array([-0.22, 0.22]) * thick, thick * 0.42, _tone(colours, 0.85) * rng.normal(1.0, 0.05))
        if turn < 3:
            for _ in range(rng.integers(0, 3 if turn < 2 else 2)):
                at = curve[rng.integers(2, 7)]
                way = side if rng.uniform() < 0.75 else -side
                arch(at, way, far * rng.uniform(0.3, 0.7), thick * 0.72, depth + rng.normal(0.0, reach * 0.12), turn + 1)

    for _ in range(count):
        n = stem[rng.integers(len(stem))]
        arch(nodes[n, :2].copy(), rng.choice([-1.0, 1.0]), reach * rng.uniform(0.3, 1.0) * (0.45 + 0.55 * nodes[n, 1] / (upto * height)), wide * rng.uniform(0.75, 1.2),
             nodes[n, 2] + rng.normal(0.0, reach * 0.3), 1)


def _air_roots(plant, rng, nodes, radii, spec, height) -> None:
    """Roots let down from the limbs toward the water: thin, straight, some forking near their end, some not
    yet there. spec["drops"] is how many."""
    colours = spec.get("root", spec["bark"]["colours"])
    limbs = np.flatnonzero((radii > spec["girth"] * 0.04) & (radii < spec["girth"] * 0.3) & (nodes[:, 1] > 0.3 * height) & (nodes[:, 1] < 0.75 * height))
    if len(limbs) == 0:
        return
    for n in rng.choice(limbs, spec["drops"]):
        start = nodes[n, :2]
        long = (start[1] + 0.03) * (1.0 if rng.uniform() < 0.6 else rng.uniform(0.3, 0.8))
        drift = rng.normal(0.0, 0.05) * long
        end = start + np.array([drift, -long])
        thick = spec["girth"] * rng.uniform(0.06, 0.12)
        tone = _tone(colours, rng.uniform(0.2, 0.6))
        middle = (start + end) * 0.5 + np.array([drift * 0.6, 0.0])
        if rng.uniform() < 0.5 and long > 0.8:
            fork = start + (end - start) * rng.uniform(0.5, 0.75)
            plant.line(nodes[n, 2], [start, fork], thick, tone)
            for _ in range(rng.integers(2, 4)):
                plant.line(nodes[n, 2], [fork, np.array([fork[0] + rng.normal(0.0, 0.14) * long, end[1]])], thick * 0.75, tone * rng.uniform(0.9, 1.1))
        else:
            plant.line(nodes[n, 2], [start, middle, end], thick, tone)


def _lianas(plant, rng, nodes, radii, spec, height) -> None:
    """Woody climbers: some hang from a limb to the ground by the trunk, some loop from limb to limb.
    spec["lianas"] is how many."""
    bole = spec["bole"] * height
    limbs = np.flatnonzero((radii > spec["girth"] * 0.03) & (radii < spec["girth"] * 0.3) & (nodes[:, 1] > bole * 0.95) & (nodes[:, 1] < bole + (height - bole) * 0.5))
    if len(limbs) < 2:
        return
    colours = [(34, 28, 22), (74, 62, 48), (120, 106, 86)]
    for k in range(spec["lianas"]):
        a = nodes[limbs[rng.integers(len(limbs))]]
        thick = height * rng.uniform(0.0022, 0.004)
        tone = _tone(colours, rng.uniform(0.15, 0.6))
        t = np.linspace(0.0, 1.0, 14)[:, None]
        if k % 3 == 2:  # a loop between two limbs
            b = nodes[limbs[rng.integers(len(limbs))]]
            if abs(a[0] - b[0]) < 0.06 * height:
                continue
            low = np.array([(a[0] + b[0]) * 0.5, min(a[1], b[1]) - abs(a[0] - b[0]) * rng.uniform(0.5, 1.1)])
            low[1] = max(low[1], bole * 0.5)
            curve = (1 - t) ** 2 * a[:2] + 2 * (1 - t) * t * (2.0 * low - 0.5 * (a[:2] + b[:2])) + t ** 2 * b[:2]
            plant.line(min(a[2], b[2]), curve, thick, tone)
            continue
        foot = np.array([rng.normal(0.0, 0.035) * height + np.sign(a[0]) * spec["girth"] * 0.8, -0.02])
        belly = np.array([a[0] + (foot[0] - a[0]) * rng.uniform(-0.3, 0.6), a[1] * rng.uniform(0.15, 0.5)])
        curve = (1 - t) ** 2 * a[:2] + 2 * (1 - t) * t * belly + t ** 2 * foot
        curve[:, 0] += np.sin(t[:, 0] * rng.uniform(5.0, 11.0) + rng.uniform(0.0, 6.0)) * height * 0.004 * np.sin(np.pi * t[:, 0])
        plant.line(a[2] + 0.05, curve, thick, tone)
        if rng.uniform() < 0.6:  # a strand of it hangs free part of the way
            hang = a[:2] + np.array([rng.normal(0.0, 0.01) * height, 0.0])
            plant.line(a[2], [hang, hang + np.array([rng.normal(0.0, 0.01) * height, -a[1] * rng.uniform(0.15, 0.45)])], thick * 0.6, tone * 1.1)


def _moss(plant, rng, nodes, radii, spec, height, shade) -> None:
    """Spanish moss: grey beards hanging from the limbs, each a bunch of fine strands of different lengths, so
    it thins to a wisp. spec["moss"] is [how many beards, how long the longest hang, metres]."""
    count, longest = spec["moss"]
    limbs = np.flatnonzero((radii > spec["girth"] * 0.008) & (radii < spec["girth"] * 0.2) & (nodes[:, 1] > 0.1 * height))
    if len(limbs) == 0:
        return
    colours = spec.get("moss_colours", SPANISH_MOSS)
    floor = spec.get("clear", 0.0) * 0.7 + 0.1
    for n in rng.choice(limbs, count):
        top = nodes[n]
        long = min(longest * rng.uniform(0.2, 1.0) ** 1.5, top[1] - floor)
        if long < 0.3:
            continue
        lit = float(shade.light(top[None, :])[0]) if shade is not None else 0.8
        lit = np.clip(0.2 + 0.65 * lit + rng.normal(0.0, 0.1), 0.0, 1.0)
        z = top[2] + rng.normal(0.03, 0.06)
        wide = 0.12 + long * rng.uniform(0.08, 0.16)
        drift = rng.normal(0.0, 0.05) * long
        for s in range(rng.integers(7, 14)):
            x = top[0] + rng.normal(0.0, 0.3) * wide
            run = long * rng.uniform(0.3, 1.0)
            t = np.linspace(0.0, 1.0, 6)
            strand = np.stack([x + (top[0] - x) * 0.6 * t + drift * t ** 2 + rng.normal(0.0, 0.03 * long, 6) * t, top[1] + radii[n] - (run + radii[n]) * t], axis=1)
            tone = _tone(colours, lit * rng.uniform(0.5, 1.2))
            plant.line(z + 1e-4 * s, strand[:4], rng.uniform(0.05, 0.085), tone)
            plant.line(z + 1e-4 * s, strand[3:], rng.uniform(0.028, 0.045), tone * 1.05)


def _tufts(plant, rng, places, spec, shade) -> None:
    """Flowers in tufts at the ends of twigs, as ohia carries its red lehua: each a pompom of threads.
    spec["tufts"] is [how many tufts, how wide one flower is in metres, its colour]."""
    count, size, colour = spec["tufts"]
    colour = np.array(colour, np.float64)
    lit = shade.light(places)
    order = np.argsort(-(lit + rng.uniform(0.0, 0.35, len(places))))[: max(count * 6, 1)]
    for n in rng.choice(order, min(count, len(order)), replace=False):
        middle = places[n]
        for _ in range(rng.integers(2, 6)):
            at = middle[:2] + rng.normal(0.0, size * 0.9, 2)
            tone = colour * (0.72 + 0.4 * lit[n]) * rng.normal(1.0, 0.07)
            z = middle[2] + 0.02 * spec["height"] + rng.uniform(0.0, 1e-3)
            plant.disc(z, at, size * 0.36, tone * 0.72, sides=8)
            for k in range(11):
                way = k * 2.0 * np.pi / 11 + rng.uniform(0.0, 0.5)
                plant.line(z + 1e-5, [at, at + np.array([np.cos(way), np.sin(way)]) * size * 0.5 * rng.uniform(0.7, 1.1)], size * 0.11, tone * rng.uniform(0.9, 1.2))
            plant.disc(z + 2e-5, at + np.array([-0.08, 0.08]) * size, size * 0.14, np.minimum(tone * 1.25 + 20.0, 255.0), sides=6)


# ---- the palm painter ----

def palm(rng: np.random.Generator, spec: dict) -> Plant:
    """One palm. trunk: its height to the crown; girth, and taper (the top's width as a share of the foot's);
    lean: how far from upright it leaves the ground (radians, to the right if more than 0); rise: how much of
    that lean it has lost by the top (1 stands upright again, more than 1 curves back over); swell: a foot this
    much wider; bulge: [how much wider, at what share of the height] for a trunk fattest part way up; rings: metres
    between leaf scars; boots: the share of the trunk, from the top down, still clothed in old leaf bases;
    shaft: [length, width, colours] of a crownshaft; crown: its fronds (see _crown); nuts and skirt: what hangs
    under the crown."""
    spec = _picture(spec)
    plant = Plant()
    high = spec["trunk"] * rng.uniform(0.95, 1.05)
    lean = spec.get("lean", 0.0) + rng.normal(0.0, spec.get("lean_by", 0.02))
    rise = spec.get("rise", 0.0)
    pieces = 28
    t = np.linspace(0.0, 1.0, pieces + 1)
    angle = lean * (1.0 - rise * t ** spec.get("rise_power", 1.0)) + spec.get("wave", 0.0) * np.sin(t * rng.uniform(3.0, 6.0) + rng.uniform(0.0, 6.0)) * t
    steps = np.stack([np.sin(angle), np.cos(angle)], axis=1) * (high / pieces)
    path = np.concatenate([[[0.0, -0.03]], np.array([0.0, -0.03]) + np.cumsum(steps[:-1], axis=0)])
    half = spec["girth"] * 0.5 * (1.0 - (1.0 - spec.get("taper", 0.8)) * t) * (1.0 + spec.get("swell", 0.0) * np.exp(-t / 0.035))
    bulge = spec.get("bulge")
    if bulge:
        half = half * (1.0 + bulge[0] * np.exp(-((t - bulge[1]) / 0.28) ** 2))
    _stem(plant, rng, path, half, spec["bark"], 0.0, spec.get("rings", 0.0))
    top, heading = path[-1], float(angle[-1])
    boots = spec.get("boots", 0.0)
    if boots > 0.0:
        _boots(plant, rng, path, half, boots, spec.get("boot_colours", BOOT))
    shaft = spec.get("shaft")
    if shaft:
        way = np.array([np.sin(heading), np.cos(heading)])
        s = np.linspace(0.0, 1.0, 9)
        widths = shaft[1] * 0.5 * (1.0 - 0.5 * s ** 2.2) * (1.0 + 0.16 * np.exp(-((s - 0.12) / 0.2) ** 2))
        _stem(plant, rng, top + way * (s[:, None] * shaft[0]), widths, shaft[2], 0.01, 0.0, stands=False)
        plant.line(0.02, [top - np.array([np.cos(heading), -np.sin(heading)]) * half[-1] * 1.05, top + np.array([np.cos(heading), -np.sin(heading)]) * half[-1] * 1.05], 0.05, _tone(spec["bark"], 0.2))
        hub = top + way * shaft[0] * 0.92
    else:
        hub = top
    hang = spec.get("hang")  # [how many, length, colour]: a flower or fruit spray under the crown
    if hang:
        for _ in range(hang[0]):
            side = rng.choice([-1.0, 1.0])
            foot = top + np.array([side * half[-1] * 0.6, rng.uniform(-0.1, 0.15)])
            for k in range(9):
                way = side * rng.uniform(0.9, 2.4)
                end = foot + np.array([np.sin(way), np.cos(way) - 0.35]) * hang[1] * rng.uniform(0.5, 1.0)
                plant.line(-0.05 + 1e-4 * k, [foot, (foot + end) * 0.5 + np.array([side * 0.1, 0.12]) * hang[1], end], 0.035, np.array(hang[2]) * rng.uniform(0.8, 1.1))
    nuts = spec.get("nuts")  # [how many, how big, colours]
    if nuts:
        for k in range(rng.integers(nuts[0] // 2 + 1, nuts[0] + 1)):
            at = hub + np.array([rng.normal(0.0, 0.28), -abs(rng.normal(0.25, 0.14)) - 0.05])
            tone = _tone(nuts[2], rng.uniform(0.3, 0.9))
            plant.disc(0.3 + 1e-3 * k, at, nuts[1] * 0.5, tone * 0.8, sides=10, squash=1.15)
            plant.disc(0.3 + 1e-3 * k + 1e-4, at + np.array([-0.05, 0.05]) * nuts[1] * 2.0, nuts[1] * 0.28, np.minimum(tone * 1.15 + 12.0, 255.0), sides=8)
    _crown(plant, rng, hub, heading, spec["crown"])
    return plant


def _stem(plant, rng, path, half, colours, z: float, rings: float, stands: bool = True) -> None:
    """A round stem along `path` (points from foot to top), `half` its half width at each. Lit from the sun's
    side as wood.py's limbs are; ringed with leaf scars `rings` metres apart if that is more than 0."""
    path = np.asarray(path, np.float64)
    ahead = np.gradient(path, axis=0)
    ahead /= np.maximum(np.linalg.norm(ahead, axis=1, keepdims=True), 1e-9)
    across = np.stack([-ahead[:, 1], ahead[:, 0]], axis=1)
    across[across[:, 0] > 0] *= -1.0
    if stands:
        across[0] = [-1.0, 0.0]
    dark, mid, bright = (np.array(colour, np.float64) for colour in colours)
    for n in range(len(path) - 1):
        for near, far, tone in wood._ROUND_FINE:
            colour = dark + (mid - dark) * (tone / 0.5) if tone < 0.5 else mid + (bright - mid) * ((tone - 0.5) / 0.5)
            plant.polygon(z, [path[n] + across[n] * half[n] * near, path[n + 1] + across[n + 1] * half[n + 1] * near,
                              path[n + 1] + across[n + 1] * half[n + 1] * far, path[n] + across[n] * half[n] * far], colour)
    if rings > 0.0:
        lengths = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
        for k in range(int(lengths[-1] / rings)):
            s = (k + rng.uniform(0.25, 0.75)) * rings
            at = np.array([np.interp(s, lengths, path[:, 0]), np.interp(s, lengths, path[:, 1])])
            side = np.array([np.interp(s, lengths, across[:, 0]), np.interp(s, lengths, across[:, 1])])
            r = np.interp(s, lengths, half)
            sag = np.array([side[1], -side[0]])
            sag = sag if sag[1] < 0 else -sag
            plant.line(z + 2e-4, [at + side * r * 0.94, at + side * r * 0.5 + sag * r * 0.13, at + sag * r * 0.17, at - side * r * 0.5 + sag * r * 0.13, at - side * r * 0.94],
                       min(rings * 0.12, 0.03), (dark * 0.75 + mid * 0.25) * rng.uniform(0.85, 1.05))


def _boots(plant, rng, path, half, share: float, colours) -> None:
    """A cabbage palm's "boots": the split bases of old leaves, left on the trunk in a criss-cross from the
    crown down over `share` of it."""
    lengths = np.concatenate([[0.0], np.cumsum(np.linalg.norm(np.diff(path, axis=0), axis=1))])
    total = lengths[-1]
    s = total * (1.0 - share)
    row = 0
    while s < total:
        at = np.array([np.interp(s, lengths, path[:, 0]), np.interp(s, lengths, path[:, 1])])
        r = np.interp(s, lengths, half)
        ragged = 1.0 if s > total * (1.0 - share) + 0.6 else 0.6  # the lowest are worn short
        for k, off in enumerate((-0.75, -0.25, 0.25, 0.75) if row % 2 else (-0.5, 0.0, 0.5)):
            foot = at + np.array([off * r * 1.1, 0.0])
            for side in (-1.0, 1.0):
                long = r * rng.uniform(1.3, 1.9) * ragged
                tip = foot + np.array([side * 0.62, 0.78]) * long
                lit = 0.5 - 0.4 * off * (1.0 if SUN[0] < 0 else -1.0) + rng.normal(0.0, 0.12) - (0.15 if side > 0 else 0.0)
                plant.line(0.05 + 1e-4 * (row * 8 + k) + (1e-5 if side > 0 else 0.0), [foot, tip], r * 0.34, _tone(colours, lit))
        s += r * 0.85
        row += 1


def _crown(plant, rng, hub, heading: float, crown: dict) -> None:
    """A palm's head. fronds: how many; kind: "feather" or "fan"; long: a frond's length; spread: how far the
    lowest tip over from upright (radians: more than 1.6 hangs below level); droop: how much a frond arches
    over along its length; the rest are told to _feather or _fan. skirt: [how many, colours] dead fronds hanging
    under it."""
    count = crown["fronds"]
    start = rng.uniform(0.0, 2.0 * np.pi)
    for n in range(count):
        around = start + n * 2.399963 + rng.normal(0.0, 0.25)  # the golden angle: fronds leave a palm in a spiral
        age = (n + rng.uniform(0.0, 1.0)) / count              # 0 the newest, upright in the middle; 1 the oldest, lowest
        tip_over = crown.get("spread", 1.8) * age ** crown.get("fall", 0.8) + 0.04
        lean = np.arctan2(np.sin(tip_over) * np.cos(around), np.cos(tip_over)) + heading * 0.6
        face = np.hypot(np.sin(tip_over) * np.cos(around), np.cos(tip_over))  # 1 seen from the side, 0 pointing at the eye or away
        seen = max(face, 0.4)
        depth = np.sin(tip_over) * np.sin(around)
        toward_sun = -np.sin(lean) * np.sign(SUN[0]) * -1.0
        lit = float(np.clip(0.5 + 0.3 * np.cos(tip_over) - 0.22 * toward_sun + 0.22 * depth + rng.normal(0.0, 0.07), 0.0, 1.0))
        long = crown["long"] * rng.uniform(0.82, 1.08) * (0.7 + 0.3 * np.sin(np.pi * min(age + 0.25, 1.0)))
        droop = crown.get("droop", 0.8) * rng.uniform(0.7, 1.25) * (0.5 + 0.8 * age)
        z = 0.2 + depth * 0.4 + 1e-3 * n
        if crown["kind"] == "fan":
            _fan(plant, rng, z, hub, lean, long, face, crown, lit, droop)
        else:
            _feather(plant, rng, z, hub, lean, long, seen, crown, lit, droop, crown["colours"])
    for n in range(crown.get("heart", 0)):  # fans that point at the eye, over the middle of the head
        _fan(plant, rng, 0.62 + 1e-3 * n, np.asarray(hub) + (np.array([0.0, 0.3]) + rng.normal(0.0, 0.2, 2)) * crown["long"], rng.normal(0.0, 1.2), crown["long"] * rng.uniform(0.75, 0.95), rng.uniform(0.05, 0.3), crown,
             float(np.clip(rng.normal(0.62, 0.1), 0.0, 1.0)), crown.get("droop", 0.8))
    if crown.get("heart", 0):  # the far side of the head, in its own shade: what shows between the near leaves is leaf, not sky
        for k in range(9):
            plant.disc(-0.7 + 1e-3 * k, np.asarray(hub) + (np.array([0.0, -0.16 + 0.065 * k]) + rng.normal(0.0, 0.07, 2)) * crown["long"], crown["long"] * rng.uniform(0.24, 0.34),
                       _tone(crown["colours"], rng.uniform(0.02, 0.2)), sides=11, squash=rng.uniform(0.8, 1.1), turn=rng.uniform(0.0, 3.0))
    for n in range(crown.get("heart", 0)):  # and as many behind it, in its shade, so no sky shows through the middle
        around = (n + rng.uniform(0.0, 1.0)) * 2.0 * np.pi / crown["heart"]
        _fan(plant, rng, -0.5 + 1e-3 * n, np.asarray(hub) + (np.array([0.0, 0.3]) + np.array([np.cos(around), np.sin(around)]) * rng.uniform(0.05, 0.26)) * crown["long"], rng.normal(0.0, 1.5),
             crown["long"] * rng.uniform(0.75, 0.92), rng.uniform(0.02, 0.12), {**crown, "open": 6.2}, float(np.clip(rng.normal(0.12, 0.05), 0.0, 1.0)), crown.get("droop", 0.8))
    skirt = crown.get("skirt")
    if skirt:
        for n in range(skirt[0]):
            lean = rng.choice([-1.0, 1.0]) * rng.uniform(2.3, 3.0)
            foot = np.asarray(hub) - np.array([0.0, crown["long"] * 0.04])
            if crown["kind"] == "fan":
                _fan(plant, rng, 0.1 + 1e-3 * n, foot, lean, crown["long"] * rng.uniform(0.55, 0.85), 1.0, {**crown, "colours": skirt[1], "ribs": 9, "open": 1.1}, rng.uniform(0.2, 0.7), 0.25)
            else:
                _feather(plant, rng, 0.1 + 1e-3 * n, foot, lean, crown["long"] * rng.uniform(0.6, 0.9), 1.0, {**crown, "pairs": max(crown.get("pairs", 30) // 2, 8), "hang": 0.9}, rng.uniform(0.2, 0.7), 0.2, skirt[1])


def _feather(plant, rng, z, foot, lean, long, seen, crown, lit, droop, colours) -> None:
    """A feather frond: a midrib that arches over, and leaflets down both sides of it that hang under their
    own weight (hang, 0 stiff to 1 limp). One that points at the eye is seen short, its leaflets to both sides."""
    pieces = 10
    t = np.linspace(0.0, 1.0, pieces + 1)
    sign = np.sign(lean) if lean != 0.0 else 1.0
    angle = lean + droop * t ** 1.5 * sign
    steps = np.stack([np.sin(angle), np.cos(angle)], axis=1) * (long * seen / pieces)
    spine = np.asarray(foot, np.float64) + np.concatenate([[[0.0, 0.0]], np.cumsum(steps[:-1], axis=0)])
    low, high = _tone(colours, lit * 0.45), _tone(colours, 0.35 + lit * 0.65)
    rib = np.array(crown.get("rib", (150, 160, 90)), np.float64) * (0.55 + 0.5 * lit) if colours is crown["colours"] else low
    plant.line(z, spine[:5], crown.get("rib_wide", 0.07), rib)
    plant.line(z, spine[4:], crown.get("rib_wide", 0.07) * 0.55, rib)
    hang = crown.get("hang", 0.5) * (0.35 + 0.65 * seen)
    stalk = crown.get("stalk", 0.14)
    pairs = crown.get("pairs", 30)
    leaflet = crown.get("leaflet", 0.9)
    wide = crown.get("wide", 0.06)
    ruffle = crown.get("ruffle", 0.1)
    for k in range(pairs):
        s = stalk + (1.0 - stalk) * (k + rng.uniform(0.0, 1.0)) / pairs
        at = np.array([np.interp(s, t, spine[:, 0]), np.interp(s, t, spine[:, 1])])
        a = np.interp(s, t, angle)
        size = leaflet * (0.5 + 0.5 * np.sin(np.pi * min(s * 1.1, 1.0) ** 0.7)) * (1.0 - 0.55 * max(s - 0.75, 0.0) / 0.25)
        for side in (-1.0, 1.0):
            b = a + side * (1.3 - 0.5 * s) + rng.normal(0.0, ruffle)
            way = np.array([np.sin(b), np.cos(b)]) * (1.0 - hang) + np.array([0.0, -1.0]) * hang
            upper = np.cos(b) > np.cos(a)  # the leaflets on the upper side of the midrib catch more light
            tone = rng.normal(1.0, 0.05) * (1.0 if upper else 0.86)
            blade(plant, z + (2e-4 if upper else -2e-4) + 1e-6 * k, at, float(np.arctan2(way[0], way[1])), size * rng.uniform(0.8, 1.1) * (0.75 + 0.25 * np.hypot(*way)),
                  0.3 * rng.uniform(0.3, 1.2), wide, low * tone, high * tone, pieces=2)


def _fan(plant, rng, z, foot, lean, long, seen, crown, lit, droop) -> None:
    """A fan leaf on its stalk: a pleated web of ribs joined for the inner part of their length, split into
    hanging tips beyond. A cabbage palm's is folded along a midrib that curves down hard, so the ribs in the
    middle of the fan are the longest and their tips hang the most. `seen` is 1 for a leaf seen from the side
    and 0 for one that points at the eye, which shows as a whole round fan on no stalk."""
    colours = crown["colours"]
    low, high = _tone(colours, lit * 0.4), _tone(colours, 0.3 + lit * 0.7)
    stalk = crown.get("stalk", 0.42) * long * max(seen, 0.12)
    sign = np.sign(lean) if lean != 0.0 else 1.0
    t = np.linspace(0.0, 1.0, 5)
    angle = lean + droop * 0.45 * t ** 1.5 * sign
    steps = np.stack([np.sin(angle), np.cos(angle)], axis=1) * (stalk / 4)
    spine = np.asarray(foot, np.float64) + np.concatenate([[[0.0, 0.0]], np.cumsum(steps, axis=0)])
    plant.line(z, spine, crown.get("rib_wide", 0.05), low * 0.9 + np.array([30.0, 30.0, 10.0]) * lit)
    hub = spine[-1]
    heading = angle[-1] + droop * 0.35 * sign * seen
    ribs = crown.get("ribs", 17)
    open_ = crown.get("open", 2.5) + (max(5.6, crown.get("open", 2.5)) - crown.get("open", 2.5)) * (1.0 - seen) ** 1.5
    blade_long = long * (1.0 - crown.get("stalk", 0.42))
    web = crown.get("web", 0.46)
    ways, sizes, ends = [], [], []
    for n in range(ribs):
        u = n / (ribs - 1) - 0.5
        ahead = np.cos(u * open_)  # 1 for the rib that carries the stalk's line on
        short = np.sqrt((ahead * max(seen, 0.25)) ** 2 + 1.0 - ahead ** 2)
        # the fan is folded down along its middle: seen from the side its middle ribs swing toward the ground
        way = heading + u * open_ + rng.normal(0.0, 0.03) + crown.get("fold", 0.5) * sign * seen * (1.0 - 4.0 * u * u) * 0.5
        size = blade_long * (1.0 - 0.5 * u * u * seen) * rng.uniform(0.92, 1.06) * short
        ways.append(way)
        sizes.append(size)
        ends.append(hub + np.array([np.sin(way), np.cos(way)]) * size * web)
    for n in range(ribs - 1):  # the web, pleat by pleat: one face of each pleat lit, the next in its shade
        tone = (1.0 if n % 2 else 0.92) * rng.normal(1.0, 0.025)
        shade = 0.5 + 0.5 * (n / (ribs - 2) if sign < 0 else 1.0 - n / (ribs - 2)) if SUN[0] < 0 else 1.0
        plant.polygon(z + 1e-5 * n, [hub, ends[n], ends[n + 1]], (low + (high - low) * (0.35 + 0.65 * shade)) * tone)
    for n in range(ribs):  # the split tips
        u = n / (ribs - 1) - 0.5
        hang = (0.5 + (1.0 - 4.0 * u * u) * 0.9) * seen * droop + 0.25
        tone = rng.normal(1.0, 0.05)
        way = ways[n]
        # a tip falls toward the ground whichever way its rib points
        turn = hang * (1.0 if np.sin(way) >= 0.0 else -1.0)
        tip_angles = way + turn * np.linspace(0.0, 1.0, 4) ** 1.3
        at = ends[n]
        half = blade_long * web * open_ / (ribs - 1) * 0.5
        for k in range(3):
            step = np.array([np.sin(tip_angles[k + 1]), np.cos(tip_angles[k + 1])]) * sizes[n] * (1.0 - web) / 3.0
            across = np.array([step[1], -step[0]]) / max(np.hypot(*step), 1e-9)
            w0, w1 = half * (1.0 - k / 3.0), half * (1.0 - (k + 1) / 3.0) + 0.004
            plant.polygon(z + 1e-5 * n + 2e-6, [at - across * w0, at + step - across * w1, at + step + across * w1, at + across * w0], (low + (high - low) * (0.45 + 0.18 * k)) * tone)
            at = at + step


PAINTERS = {
    "broadleaf_tree": {"grow": tree, "sway": 0.012, "lies": False},
    "broadleaf_palm": {"grow": palm, "sway": 0.03, "lies": False},
}


def _palm(**settings) -> dict:
    return settings


KINDS = {
    # ---- the eastern forest ----
    "sugar_maple": ("broadleaf_tree", "T", 4, each(leafy, dict(girth=0.8, bark=MAPLE_BARK, leaves=MAPLE, outline="na_egg", clumps=30, cover=7.5, up=0.35, dense=1.8, gnarl=0.1, wood_light=0.42,
                                                              crown={"clump": 0.09, "shell": 0.78}),
        dict(height=24, wide=0.27, bole=0.2),
        dict(height=29, wide=0.21, bole=0.34, girth=0.9, skew=0.12),
        dict(height=26, wide=0.31, bole=0.16, girth=1.05, outline="round", clumps=26, crown={"clump": 0.1}),
        dict(height=19, wide=0.26, bole=0.22, girth=0.55, clumps=24, skew=-0.15, outline="tall"))),
    "eastern_oak": ("broadleaf_tree", "W", 4, each(leafy, dict(girth=1.3, bark=OAK_BARK, leaves=EAST_OAK, outline="round", clumps=26, cover=7.0, up=0.0, dense=1.6, gnarl=0.2, wave=0.03, pipe=2.8, wood_light=0.4,
                                                              crown={"clump": 0.1, "shell": 0.8, "from": 0.9}, dead=0.08),
        dict(height=24, wide=0.55, bole=0.16, girth=1.5),
        dict(height=28, wide=0.42, bole=0.26, bark=RED_OAK_BARK, girth=1.2, up=0.12),
        dict(height=21, wide=0.62, bole=0.14, girth=1.6, sag=0.25, clear=3.0, lift=0.1, skew=0.15),
        dict(height=26, wide=0.48, bole=0.2, bark=RED_OAK_BARK, girth=1.3, tilt=-0.06, skew=-0.12))),
    "tulip_poplar": ("broadleaf_tree", "T", 4, each(leafy, dict(girth=1.1, bark=TULIP_BARK, leaves=TULIP, outline="na_egg", clumps=18, cover=7.0, up=0.3, dense=1.6, gnarl=0.1, lean=0.012, wave=0.008, step=0.011,
                                                               wood_light=0.45, crown={"clump": 0.07, "shell": 0.75}),
        dict(height=40, wide=0.15, bole=0.44),
        dict(height=44, wide=0.13, bole=0.5, girth=1.3, outline="na_spire", skew=0.2),
        dict(height=34, wide=0.18, bole=0.4, girth=0.85, bark=BEECH_BARK, leaves=BEECH_LEAF, outline="round", up=0.1, clumps=22),
        dict(height=37, wide=0.15, bole=0.46, girth=0.9, bark=HICKORY_BARK, leaves=EAST_OAK, outline="tall", skew=-0.2, clumps=16))),
    "live_oak": ("broadleaf_tree", "W", 4, each(leafy, dict(girth=2.0, bark=LIVE_OAK_BARK, leaves=LIVE_OAK, outline="na_spread", clumps=34, cover=6.0, up=0.0, dense=1.6, gnarl=0.24, wave=0.06, pipe=3.1, lean=0.08,
                                                           crown={"clump": 0.12, "shell": 0.85, "from": 1.0, "flat": 0.5, "points": 2600}, clear=2.0, leafy=6.0, dead=0.06, wood_light=0.4,
                                                           leaf={"long": 0.2, "wide": 0.11}),
        dict(height=15, wide=1.0, bole=0.16, sag=1.0, lift=0.14, moss=[420, 3.0]),
        dict(height=16, wide=0.9, bole=0.18, sag=0.8, lift=0.2, moss=[520, 3.8], girth=2.3),
        dict(height=13, wide=1.1, bole=0.15, sag=1.1, lift=0.12, moss=[320, 2.6], skew=0.2),
        dict(height=14, wide=0.95, bole=0.17, sag=0.9, lift=0.18, moss=[600, 3.4], skew=-0.18, tilt=-0.05))),
    # ---- the north and the mountains ----
    "quaking_aspen": ("broadleaf_tree", "T", 5, each(leafy, dict(girth=0.3, bark=ASPEN_BARK, leaves=ASPEN, outline="na_egg", clumps=12, cover=4.6, up=0.3, dense=1.1, gnarl=0.1, lean=0.02, wave=0.015, flare=0.25,
                                                                wood_light=0.6, crown={"clump": 0.07, "shell": 0.7}, dead=0.1, leaf={"long": 0.115, "wide": 0.095, "odd": [(0.02, YELLOW_LEAF, "any")]}),
        dict(height=16, wide=0.12, bole=0.5),
        dict(height=19, wide=0.1, bole=0.56, girth=0.4, bark={"foot": [0.12, (58, 54, 48)]}),
        dict(height=12, wide=0.13, bole=0.42, girth=0.2, tilt=0.04, clumps=9),
        dict(height=18, wide=0.11, bole=0.6, girth=0.32, tilt=-0.05, bark={"foot": [0.07, (58, 54, 48)]}, skew=0.25),
        dict(height=14, wide=0.14, bole=0.46, girth=0.26, outline="round", clumps=10))),
    "paper_birch": ("broadleaf_tree", "T", 4, each(leafy, dict(girth=0.4, bark={**BIRCH_BARK, "foot": [0.06, (50, 44, 40)]}, leaves=BIRCH, outline="na_egg", clumps=14, cover=3.2, up=0.22, dense=1.0, gnarl=0.14,
                                                              lean=0.03, wave=0.03, flare=0.3, wood_light=0.6, crown={"clump": 0.075, "shell": 0.75}, dead=0.1,
                                                              leaf={"long": 0.17, "wide": 0.11, "droop": 0.014, "habit": "hang", "odd": [(0.02, YELLOW_LEAF, "any")]}),
        dict(height=17, wide=0.2, bole=0.36, trunks=3, stems_spread=0.012, splay=0.13, girth=0.34),
        dict(height=19, wide=0.15, bole=0.45, girth=0.45),
        dict(height=14, wide=0.22, bole=0.32, trunks=2, stems_spread=0.012, splay=0.11, girth=0.3, tilt=0.05),
        dict(height=16, wide=0.2, bole=0.36, trunks=4, stems_spread=0.02, splay=0.16, girth=0.28))),
    "red_alder": ("broadleaf_tree", "T", 4, each(leafy, dict(girth=0.5, bark=ALDER_BARK, leaves=ALDER, outline="na_spire", clumps=18, cover=6.0, up=0.25, dense=1.5, gnarl=0.1, lean=0.03, wave=0.025,
                                                            wood_light=0.55, crown={"clump": 0.07}, dead=0.08),
        dict(height=22, wide=0.16, bole=0.44),
        dict(height=24, wide=0.14, bole=0.54, girth=0.52, outline="na_egg"),
        dict(height=17, wide=0.2, bole=0.34, girth=0.4, tilt=0.09),
        dict(height=20, wide=0.17, bole=0.42, trunks=2, stems_spread=0.01, splay=0.07, girth=0.42, tilt=-0.05, outline="na_egg"))),
    # ---- rivers of the plains and the West ----
    "cottonwood": ("broadleaf_tree", "W", 4, each(leafy, dict(girth=1.8, bark=COTTONWOOD_BARK, leaves=COTTONWOOD, outline="round", clumps=20, cover=4.5, up=0.22, dense=1.2, gnarl=0.2, wave=0.04, pipe=2.8, lean=0.05,
                                                             wood_light=0.45, crown={"clump": 0.1, "shell": 0.8, "from": 0.95}, dead=0.35, leaf={"odd": [(0.015, YELLOW_LEAF, "any")]}),
        dict(height=25, wide=0.46, bole=0.2),
        dict(height=29, wide=0.38, bole=0.26, girth=2.0, outline="umbrella"),
        dict(height=22, wide=0.52, bole=0.16, girth=2.2, trunks=2, stems_spread=0.012, splay=0.14, skew=0.15),
        dict(height=26, wide=0.42, bole=0.22, tilt=-0.08, dead=0.6, clumps=15))),
    "river_willow": ("broadleaf_tree", "W", 4, each(leafy, dict(bark=WILLOW_BARK, leaves=WILLOW, outline="umbrella", clumps=18, cover=4.0, up=0.12, dense=1.0, gnarl=0.14, wave=0.07, flare=0.2, pipe=2.25,
                                                               wood_light=0.5, crown={"clump": 0.11, "shell": 0.8, "from": 0.8}, dead=0.12,
                                                               leaf={"shape": "lance", "habit": "hang", "long": 0.24, "wide": 0.05, "droop": 0.03, "odd": [(0.02, YELLOW_LEAF, "any")]}),
        dict(height=11, girth=0.55, wide=0.5, bole=0.2, trunks=3, stems_spread=0.02, splay=0.3, tilt=0.16),
        dict(height=9, girth=0.5, wide=0.55, bole=0.18, trunks=2, stems_spread=0.02, splay=0.25, tilt=-0.24, skew=-0.2),
        dict(height=4.6, girth=0.06, wide=0.6, bole=0.22, trunks=14, stems_spread=0.34, splay=0.2, bark=SANDBAR_BARK, leaves=SANDBAR, outline="dome", up=0.5, gnarl=0.08, flare=0.0, cover=3.6,
             crown={"from": 0.2, "clump": 0.13, "clumps": 30, "shell": 0.5}, leaf={"habit": "up", "long": 0.13, "wide": 0.022, "droop": 0.0}, twig=0.004),
        dict(height=7, girth=0.34, wide=0.6, bole=0.16, trunks=5, stems_spread=0.06, splay=0.36, tilt=0.1))),
    "california_oak": ("broadleaf_tree", "W", 4, each(leafy, dict(girth=1.2, bark=VALLEY_OAK_BARK, leaves=VALLEY_OAK, outline="round", clumps=20, cover=5.5, up=0.0, dense=1.4, gnarl=0.32, wave=0.08, pipe=2.9, lean=0.07,
                                                                 wood_light=0.45, crown={"clump": 0.12, "shell": 0.82, "from": 0.85}, dead=0.12, leaf={"long": 0.2, "wide": 0.12}),
        dict(height=18, wide=0.56, bole=0.18, girth=1.5, sag=0.3, clear=2.0, lift=0.12, clumps=28, leaf={"droop": 0.03}),
        dict(height=11, wide=0.6, bole=0.2, girth=0.8, bark=BLUE_OAK_BARK, leaves=BLUE_OAK, dense=1.1, clumps=15, dead=0.3, cover=3.2),
        dict(height=19, wide=0.52, bole=0.2, girth=1.7, sag=0.4, clear=2.0, lift=0.14, skew=0.2, leaf={"droop": 0.04}),
        dict(height=13, wide=0.55, bole=0.22, girth=0.9, bark=BLUE_OAK_BARK, leaves=BLUE_OAK, dense=1.1, clumps=14, dead=0.3, cover=3.4, tilt=0.1, skew=0.15))),
    # ---- the deserts and Mexico ----
    "mesquite": ("broadleaf_tree", "W", 4, each(leafy, dict(bark=MESQUITE_BARK, leaves=MESQUITE, outline="na_spread", clumps=16, cover=2.6, up=0.0, dense=0.85, gnarl=0.26, wave=0.12, lean=0.12, flare=0.1,
                                                           twig=0.004, wood_light=0.5, crown={"clump": 0.14, "shell": 0.8, "from": 1.0, "flat": 0.5}, dead=0.2, pipe=2.3,
                                                           leaf={"shape": "lance", "habit": "hang", "long": 0.17, "wide": 0.045, "droop": 0.012, "odd": None}),
        dict(height=5.5, girth=0.35, wide=0.85, bole=0.34, trunks=3, stems_spread=0.05, splay=0.45, sag=0.5, clear=1.1, lift=0.14),
        dict(height=7.5, girth=0.5, wide=0.72, bole=0.36, trunks=2, stems_spread=0.04, splay=0.35, sag=0.4, clear=1.6, lift=0.16, tilt=0.1),
        dict(height=3.6, girth=0.2, wide=1.05, bole=0.3, trunks=5, stems_spread=0.1, splay=0.6, sag=0.5, clear=0.6, lift=0.12),
        dict(height=6.5, girth=0.45, wide=0.8, bole=0.38, trunks=1, sag=0.5, clear=1.4, lift=0.14, tilt=-0.18, skew=-0.2))),
    "palo_verde": ("broadleaf_tree", "W", 4, each(leafy, dict(bark=PALO_VERDE_BARK, leaves=PALO_VERDE, outline="round", clumps=30, count=26000, up=0.2, dense=0.5, gnarl=0.22,
                                                             wave=0.06, lean=0.08, flare=0.1, step=0.012, crown={"clump": 0.08, "shell": 0.7, "from": 0.8, "points": 3000}, dead=0.1, leafy=7.0, wood_light=0.6,
                                                             leaf={"shape": "needle", "habit": "any", "long": 0.16, "wide": 0.012, "spread": 0.02, "odd": None}),
        dict(height=6, girth=0.32, wide=0.6, bole=0.18, trunks=2, stems_spread=0.03, splay=0.4),
        dict(height=7.5, girth=0.4, wide=0.55, bole=0.2, trunks=3, stems_spread=0.04, splay=0.4, bark=BLUE_PALO_VERDE_BARK,
             leaf={"colours": BLUE_PALO_VERDE, "odd": [(0.75, (242, 208, 44), "sun")], "long": 0.11, "wide": 0.05, "shape": "oval"}),
        dict(height=4.5, girth=0.22, wide=0.65, bole=0.16, trunks=4, stems_spread=0.05, splay=0.5),
        dict(height=6.5, girth=0.34, wide=0.6, bole=0.2, trunks=2, stems_spread=0.03, splay=0.35, tilt=0.1,
             leaf={"odd": [(0.6, (240, 214, 60), "sun")], "long": 0.1, "wide": 0.05, "shape": "oval"}))),
    "mexican_oak": ("broadleaf_tree", "W", 4, each(leafy, dict(bark=ENCINO_BARK, leaves=ENCINO, outline="round", clumps=20, cover=7.0, up=0.05, dense=1.9, gnarl=0.26, wave=0.06, pipe=2.7, lean=0.06,
                                                              wood_light=0.45, crown={"clump": 0.11, "shell": 0.75, "from": 0.85}, dead=0.05, leaf={"long": 0.16, "wide": 0.1, "odd": [(0.03, (150, 128, 70), "sun")]}),
        dict(height=11, girth=0.7, wide=0.52, bole=0.2),
        dict(height=14, girth=0.9, wide=0.46, bole=0.24, trunks=2, stems_spread=0.015, splay=0.16),
        dict(height=8.5, girth=0.55, wide=0.6, bole=0.18, tilt=0.08, skew=0.15),
        dict(height=12.5, girth=1.0, wide=0.58, bole=0.16, sag=0.3, clear=2.0, lift=0.14, skew=-0.2, clumps=26))),
    "tropical_dry_tree": ("broadleaf_tree", "W", 4, each(leafy, dict(bark=BURSERA_BARK, leaves=BURSERA, outline="round", clumps=10, cover=2.2, up=0.05, dense=0.8, gnarl=0.09, wave=0.07, pipe=2.6, lean=0.08, flare=0.2,
                                                                    wood_light=0.6, crown={"clump": 0.13, "shell": 0.85, "from": 0.8, "points": 800}, dead=0.1, twig=0.006, kill=2.6,
                                                                    leaf={"long": 0.2, "wide": 0.1, "spread": 0.022, "odd": [(0.03, YELLOW_LEAF, "any")]}),
        dict(height=9, girth=0.85, wide=0.62, bole=0.22),
        dict(height=11, girth=1.1, wide=0.55, bole=0.2, trunks=2, stems_spread=0.02, splay=0.25, cover=0.25, leaf={"spread": 0.012, "odd": [(0.3, YELLOW_LEAF, "any")]}),
        dict(height=7, girth=0.6, wide=0.72, bole=0.2, bark=CUACHALALATE_BARK, tilt=0.1, cover=2.6),
        dict(height=10, girth=1.0, wide=0.6, bole=0.22, cover=0.08, tilt=-0.08, leaf={"spread": 0.012, "odd": [(0.4, YELLOW_LEAF, "any")]}))),
    # ---- the wet tropics ----
    "rainforest_canopy": ("broadleaf_tree", "T", 4, each(leafy, dict(bark=PALE_TRUNK, leaves=CANOPY, outline="na_flat", clumps=24, cover=7.0, up=0.15, dense=1.9, gnarl=0.14, lean=0.012, wave=0.012, step=0.011, flare=0.0,
                                                                    wood_light=0.55, crown={"clump": 0.06, "shell": 0.85, "flat": 0.5}, dead=0.0, leaf={"odd": [(0.015, (160, 70, 44), "sun")]}),
        dict(height=35, girth=1.1, wide=0.36, bole=0.54, buttress=[2.4, 2.0, 6], lianas=6),
        dict(height=37.5, girth=1.3, wide=0.34, bole=0.58, buttress=[3.0, 2.4, 7], lianas=5, skew=0.15),
        dict(height=31, girth=0.9, wide=0.39, bole=0.5, buttress=[1.8, 1.6, 5], lianas=7, tilt=0.03, skew=-0.15),
        dict(height=34, girth=1.0, wide=0.32, bole=0.6, buttress=[2.0, 1.7, 6], lianas=4, clumps=32, skew=0.25, crown={"flat": 0.4}))),
    "ceiba": ("broadleaf_tree", "W", 3, each(leafy, dict(bark=CEIBA_BARK, leaves=CEIBA, outline="na_flat", clumps=22, cover=6.0, up=-0.03, dense=1.4, gnarl=0.16, lean=0.01, wave=0.01, step=0.011, flare=0.0, pipe=3.0,
                                                        wood_light=0.6, crown={"clump": 0.085, "shell": 0.88, "flat": 0.38, "points": 2600}, dead=0.05),
        dict(height=50, girth=2.7, wide=0.46, bole=0.6, buttress=[8.5, 7.5, 8], lianas=3),
        dict(height=55, girth=3.1, wide=0.42, bole=0.62, buttress=[10.0, 8.5, 9], lianas=4, skew=0.12),
        dict(height=43, girth=2.3, wide=0.5, bole=0.57, buttress=[6.5, 6.0, 7], lianas=2, cover=1.6, dense=1.0, skew=-0.15))),
    "red_mangrove": ("broadleaf_tree", "M", 4, each(leafy, dict(bark=MANGROVE_BARK, leaves=RED_MANGROVE, root=MANGROVE_ROOT, outline="dome", clumps=16, cover=7.0, up=0.1, dense=1.8, gnarl=0.2, wave=0.05, lean=0.08, flare=0.0,
                                                               wood_light=0.5, crown={"clump": 0.12, "shell": 0.75, "from": 1.0}, dead=0.0, leaf={"long": 0.13, "wide": 0.07, "odd": [(0.02, (214, 196, 60), "any")]}),
        dict(height=6, girth=0.22, wide=0.75, bole=0.33, trunks=2, stems_spread=0.04, splay=0.2, props=[13, 0.36, 0.5], drops=7),
        dict(height=9, girth=0.3, wide=0.6, bole=0.33, props=[15, 0.33, 0.42], drops=9),
        dict(height=4.2, girth=0.16, wide=0.9, bole=0.36, trunks=3, stems_spread=0.08, splay=0.3, props=[15, 0.4, 0.6], drops=6),
        dict(height=7.5, girth=0.26, wide=0.7, bole=0.32, tilt=0.12, props=[14, 0.36, 0.5], drops=10))),
    # ---- Hawaii ----
    "ohia": ("broadleaf_tree", "M", 5, each(leafy, dict(bark=OHIA_BARK, leaves=OHIA, outline="round", clumps=9, cover=3.6, up=0.2, dense=1.4, gnarl=0.3, wave=0.1, lean=0.1, flare=0.25, pipe=2.7,
                                                       wood_light=0.5, crown={"clump": 0.12, "shell": 0.9, "from": 0.9, "points": 1500}, dead=0.3, leaf={"odd": [(0.03, (150, 70, 60), "sun")]}),
        dict(height=2.0, girth=0.1, wide=0.6, bole=0.12, trunks=4, stems_spread=0.08, splay=0.4, cover=6.0, clumps=16, tufts=[18, 0.085, (212, 30, 34)], leaves=OHIA_GREY, leaf={"long": 0.055}),
        dict(height=5.0, girth=0.25, wide=0.42, bole=0.3, trunks=2, stems_spread=0.03, splay=0.2, tufts=[26, 0.09, (212, 30, 34)], tilt=0.1),
        dict(height=9.0, girth=0.4, wide=0.4, bole=0.3, trunks=2, stems_spread=0.02, splay=0.22, tufts=[34, 0.11, (206, 28, 32)], leaves=OHIA_GREY, cover=3.0),
        dict(height=14.5, girth=0.8, wide=0.27, bole=0.36, tufts=[40, 0.15, (212, 30, 34)], outline="tall", clumps=12, skew=0.25, cover=3.0),
        dict(height=12.0, girth=0.6, wide=0.34, bole=0.36, tufts=[30, 0.13, (222, 60, 34)], tilt=-0.08, skew=-0.15))),
    # ---- palms ----
    "cabbage_palm": ("broadleaf_palm", "T", 4, each(_palm, dict(girth=0.4, taper=0.9, bark=SABAL_TRUNK, rings=0.08, lean_by=0.03, wave=0.02,
                                                               crown={"kind": "fan", "fronds": 34, "long": 2.7, "spread": 2.75, "fall": 0.95, "droop": 0.8, "colours": SABAL, "skirt": [8, FROND_DEAD], "heart": 6}),
        dict(trunk=12, boots=0.3),
        dict(trunk=15, boots=0.0, girth=0.36),
        dict(trunk=8, boots=1.0, girth=0.42),
        dict(trunk=14, boots=0.12, lean=0.08, rise=1.0))),
    "coconut_palm": ("broadleaf_palm", "T", 4, each(_palm, dict(girth=0.34, taper=0.72, swell=0.9, bark=COCONUT_TRUNK, rings=0.22, lean_by=0.03, rise=1.1, rise_power=0.8, nuts=[9, 0.26, [(70, 84, 30), (128, 140, 48), (176, 170, 70)]],
                                                               crown={"kind": "feather", "fronds": 30, "long": 5.6, "spread": 2.55, "fall": 0.68, "droop": 1.25, "colours": COCONUT, "pairs": 46, "leaflet": 1.05, "hang": 0.75, "wide": 0.07,
                                                                      "skirt": [2, FROND_DEAD], "rib": (160, 166, 84)}),
        dict(trunk=16, lean=0.36),
        dict(trunk=19.5, lean=-0.26, girth=0.36),
        dict(trunk=12.5, lean=0.5, rise=1.25),
        dict(trunk=18, lean=-0.42, rise=1.0, rise_power=1.6))),
    "royal_palm": ("broadleaf_palm", "T", 4, each(_palm, dict(girth=0.56, taper=0.82, swell=0.25, bark=ROYAL_TRUNK, rings=0.5, lean_by=0.012, hang=[2, 1.0, (206, 196, 150)],
                                                             crown={"kind": "feather", "fronds": 18, "long": 4.8, "spread": 2.3, "fall": 1.0, "droop": 1.1, "colours": ROYAL, "pairs": 54, "leaflet": 0.9, "hang": 0.5, "wide": 0.06,
                                                                    "ruffle": 0.5, "rib": (120, 150, 80)}),
        dict(trunk=19, bulge=[0.16, 0.5], shaft=[1.6, 0.5, ROYAL_SHAFT]),
        dict(trunk=22, bulge=[0.1, 0.35], shaft=[1.8, 0.52, ROYAL_SHAFT], girth=0.6),
        dict(trunk=15.5, bulge=[0.2, 0.55], shaft=[1.5, 0.46, ROYAL_SHAFT], girth=0.5),
        dict(trunk=20.5, bulge=[0.22, 0.42], shaft=[1.7, 0.5, ROYAL_SHAFT], girth=0.54, lean=0.03, rise=1.0))),
}
