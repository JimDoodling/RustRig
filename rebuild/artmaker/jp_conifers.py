"""The conifers of Japan: sugi, hinoki, the red, black and Ryukyu pines, the firs of Hokkaido, the lowlands
and the subalpine zone, Yezo spruce, Japanese larch, and the creeping pine of the alpine zone.

KINDS and PAINTERS are read as in na_conifers.py (see the top of that file, and of plants.py). Nearly all
of these are grown by na_conifers' "conifer" painter: one straight stem, boughs in tiers, foliage in tufts
along them, and everything that makes one kind unlike another is in its settings. Two painters are this
module's own:
  jp_stand: a conifer with others standing round it, so a dead "shima-gare" fir can be painted bleached
  and bare among the young live ones that come up where it fell open the canopy. Settings as "conifer",
  and beside [(x metres, z metres, settings laid over the kind's own)].
  jp_creeping_pine: haimatsu, the creeping pine: a low mat of branches lying along the ground, each
  turning up at its end into a brush of needles. Settings: height, the mat's top; wide and deep, its
  spread; branches, how many; bark; leaf: colours, count (strokes), tufts (to a branch end), long and
  wide (a stroke), size (a tuft's radius).

Sizes and habits: the heights asked for (25-35 m sugi, 40+ m shrine and Yakushima sugi, 20-30 m hinoki and
so on) are the usual grown sizes given by the Forestry and Forest Products Research Institute's species
notes and Japanese field guides; form, bark and foliage from general knowledge of the trees: sugi's narrow
spire and long fibrous strips, hinoki's soft drooping fans, akamatsu's orange upper trunk over a grey
plated foot, kuromatsu's black plates and wind-bent pads, the smooth blistered grey of todomatsu,
karamatsu's open tiers, momi's flat top in age, shirabiso's banded grey-white stem and the grey waves of
dead firs on the high slopes, haimatsu's mats above the tree line and the umbrella of the Ryukyu pine."""
import numpy as np

import na_conifers
from na_conifers import SILVER_WOOD, bark, plated, scaly, tree
from paint import Plant
from wood import SUN


def stringy(colours, light, grain=1.0, share=1.0, longest=None, soft=0.0):
    """Fibrous bark that peels in long vertical strips: dark seams between paler ribbons (sugi, hinoki).
    longest caps a strip's length in metres: a strip runs straight from where it starts, so on a trunk that
    narrows fast (a giant's flared foot) a long one runs out past the trunk's edge as a loose line. soft
    (0..1) brings the seams and ribbons toward the bark's own middle colour: a giant is drawn several times
    bigger than it is painted, and hard hairlines then read as streaks in the picture, not as bark."""
    dark, mid, bright = colours
    def toward_mid(colour):
        return tuple(c + (m - c) * soft for c, m in zip(colour, mid))
    seam = [toward_mid(tuple(c * 0.6 for c in dark)), toward_mid(dark)]
    ribbon = [toward_mid(light), toward_mid(bright), mid]
    def run(least, most):
        return (min(least, longest * 0.4), min(most, longest)) if longest else (least, most)
    return bark(colours, ("line", seam, 8.0 * share / grain ** 2, run(0.9 * grain, 3.2 * grain), (0.014 * grain, 0.034 * grain)),
                ("line", ribbon, 7.0 * share / grain ** 2, run(0.8 * grain, 3.0 * grain), (0.018 * grain, 0.04 * grain)))


# ---- bark: colours dark, middle, sunlit; marks (kind, colours, how many to a square metre, long, wide) ----
SUGI_BARK = stringy([(70, 34, 24), (134, 74, 50), (184, 124, 92)], (196, 150, 120))
SUGI_GIANT_BARK = stringy([(64, 34, 26), (122, 74, 54), (170, 122, 94)], (180, 146, 120), grain=4.5, share=1.6, longest=1.8, soft=0.45)  # Jim's F2 of 2026-12-08 6:57 PM:
# drawn close, the giants' hairline strips read as "random vertical lines", some running out past the flared foot
HINOKI_BARK = stringy([(82, 42, 30), (146, 86, 60), (196, 140, 108)], (206, 162, 134), grain=0.9)
RED_PINE_UPPER = bark([(128, 60, 38), (184, 104, 68), (226, 156, 112)],
                      ("patch", [(204, 124, 82), (162, 84, 56), (226, 166, 126), (120, 96, 84)], 6.0, (0.08, 0.2), (0.03, 0.06)),
                      ("cross", [(120, 50, 30)], 6.0, (0.04, 0.1), (0.008, 0.014)))
RED_PINE_FOOT = plated([(54, 46, 42), (108, 96, 88), (156, 144, 132)], [(126, 114, 104), (146, 134, 122), (98, 88, 82)], 0.8, deep=(30, 24, 22))
BLACK_PINE_BARK = plated([(18, 16, 16), (50, 46, 44), (92, 88, 84)], [(64, 60, 58), (80, 76, 72), (48, 44, 42)], 0.9, deep=(6, 5, 5))
TODO_BARK = bark([(80, 82, 80), (140, 142, 136), (192, 194, 186)],
                 ("patch", [(112, 114, 108), (166, 168, 160), (126, 120, 104)], 4.0, (0.04, 0.08), (0.02, 0.04)),
                 ("cross", [(104, 104, 100)], 2.0, (0.05, 0.12), (0.008, 0.016)))
EZO_BARK = scaly([(52, 46, 44), (100, 90, 84), (148, 136, 126)], 1.1)
LARCH_BARK = scaly([(78, 44, 34), (138, 86, 66), (182, 130, 106)], 1.0)
MOMI_BARK = bark([(66, 64, 60), (120, 116, 108), (170, 166, 156)],
                 ("plate", [(138, 134, 124), (104, 100, 94), (156, 152, 142)], 7.0, (0.08, 0.2), (0.03, 0.06)),
                 ("cross", [(48, 46, 44)], 6.0, (0.05, 0.12), (0.008, 0.016)))
VEITCH_BARK = bark([(112, 114, 112), (178, 180, 174), (228, 228, 220)],
                   ("cross", [(96, 96, 94), (138, 138, 132)], 12.0, (0.08, 0.2), (0.008, 0.016)),
                   ("patch", [(168, 176, 156), (150, 160, 146)], 1.5, (0.05, 0.12), (0.03, 0.06)))
RYUKYU_BARK = plated([(50, 42, 38), (100, 88, 80), (146, 132, 120)], [(118, 106, 96), (132, 120, 108), (92, 82, 76)], 0.8, deep=(28, 22, 20))
HAIMATSU_BARK = {"colours": [(40, 32, 28), (82, 68, 58), (124, 108, 94)]}

# ---- foliage: dark, middle, sunlit ----
SUGI = [(8, 24, 20), (28, 54, 38), (82, 108, 66)]      # dull, dark, a little blue: sugi never looks glossy
SUGI_WINTER = [(28, 32, 18), (84, 78, 42), (156, 132, 82)]
HINOKI = [(10, 30, 14), (44, 86, 36), (126, 162, 76)]   # brighter and yellower: the glossy scale-leaf fans catch the sun
RED_PINE = [(24, 44, 24), (70, 104, 52), (150, 176, 96)]
BLACK_PINE = [(8, 22, 14), (24, 50, 30), (70, 98, 58)]
TODO = [(8, 24, 20), (26, 56, 42), (78, 112, 80)]
EZO = [(12, 28, 26), (36, 64, 56), (96, 126, 108)]
KARAMATSU = [(50, 74, 36), (112, 152, 72), (192, 216, 132)]
KARAMATSU_GOLD = [(112, 70, 22), (198, 142, 52), (242, 204, 112)]
MOMI = [(10, 30, 20), (32, 66, 40), (92, 126, 74)]
SHIRABISO = [(8, 24, 22), (24, 54, 44), (72, 106, 86)]
HAIMATSU = [(8, 24, 18), (30, 62, 40), (90, 130, 84)]  # dark blue-green: five-needle pine, white-lined needles
HAIMATSU_GLAUCOUS = (140, 166, 150)
RYUKYU = [(30, 52, 26), (84, 122, 58), (168, 196, 110)]
SILVER_UNDER = (170, 188, 182)
BROWN_NEEDLE = (150, 96, 60)


# ---- this module's painters ----

def _laid(spec, more):
    """The kind's settings with `more` laid over them, crown and leaf merged rather than replaced."""
    out = dict(spec)
    for key, value in more.items():
        out[key] = {**spec[key], **value} if isinstance(value, dict) and isinstance(spec.get(key), dict) else value
    return out


def stand(rng: np.random.Generator, spec: dict) -> Plant:
    """A conifer with others standing round it (see the top of this file)."""
    own = {key: value for key, value in spec.items() if key != "each"}  # the others grow from the kind's own settings, not this picture's
    spec = na_conifers._pictured(spec)
    plant = Plant()
    na_conifers.add_conifer(plant, rng, spec)
    for x, z, more in spec.get("beside", ()):
        na_conifers.add_conifer(plant, rng, _laid(own, more), at=(x, z))
    return plant


def creeping_pine(rng: np.random.Generator, spec: dict) -> Plant:
    """Haimatsu: branches lie along the ground for metres, rooting as they go, and only their ends turn up,
    each a brush of five-needle bundles held upright. From the side it is a low lumpy mat of upturned
    brushes, with the grey-brown branches showing through underneath and at its edges."""
    spec = na_conifers._pictured(spec)
    plant = Plant()
    wide, high, deep = spec["wide"], spec["height"], spec.get("deep", 2.0)
    leaf = spec["leaf"]
    lumps = rng.uniform(0.0, 6.28, 3)

    def top(x):  # the mat's upper face: highest a little off its middle, lumpy, falling away to its ends
        v = np.clip(2.0 * x / wide, -1.0, 1.0)
        return high * (1.0 - np.abs(v) ** 2.2) ** 0.7 * (1.0 + 0.16 * np.sin(v * 5.0 + lumps[0]) + 0.08 * np.sin(v * 13.0 + lumps[1]))

    count = spec.get("branches", 40)
    tufts = leaf.get("tufts", 26)
    per = max(3, leaf["count"] // (count * tufts))
    size = leaf["size"]
    colours = spec["bark"]["colours"]
    starts, runs, withins = [], [], []
    for _ in range(count):
        tip_x = rng.uniform(-0.47, 0.47) * wide
        z = rng.uniform(-0.5, 0.5) * deep
        roof = float(top(tip_x)) * np.sqrt(max(1.0 - (2.0 * z / deep) ** 2 * 0.6, 0.1))
        tip = np.array([tip_x, roof * rng.uniform(0.7, 0.95), z])
        # the branch comes in low from nearer the middle and turns up at its end
        foot_x = tip_x - np.sign(tip_x + rng.normal(0.0, 0.3)) * rng.uniform(0.8, 2.0)
        foot = np.array([foot_x, 0.04, z + rng.normal(0.0, 0.2)])
        s = np.linspace(0.0, 1.0, 8)
        line = foot[None, :] + (tip - foot)[None, :] * s[:, None]
        line[:, 1] = foot[1] + (tip[1] - foot[1]) * s ** 2.6
        thick = rng.uniform(0.04, 0.08)
        for n in range(7):
            plant.line(line[n + 1, 2] - 0.3, [line[n, :2], line[n + 1, :2]], thick * (1.0 - 0.5 * s[n]), na_conifers._ramp(colours, 0.25 + 0.3 * s[n]))
        # its brushes: shoot tips gathered round the upturned end and a few back along it. Each is a pine
        # brush, not a tussock: its needles radiate from one point, splayed up and out in a half round, so
        # the mat's face is a heap of rounded brushes with dark hollows between them
        along = rng.uniform(0.55, 1.0, tufts) ** 0.6
        centre = line[np.minimum((along * 7).astype(int), 6)] + (line[np.minimum((along * 7).astype(int) + 1, 7)] - line[np.minimum((along * 7).astype(int), 6)]) * ((along * 7) % 1.0)[:, None]
        centre += rng.normal(0.0, 1.0, (tufts, 3)) * np.array([0.22, 0.08, 0.22])
        centre[:, 1] = np.clip(centre[:, 1], 0.05, top(centre[:, 0]) * 1.02 - size * 0.6)
        centre[:, 1] = np.maximum(centre[:, 1], 0.05)
        heading = rng.uniform(-1.0, 1.0, (tufts, per))                     # round the half circle, from the shoot's axis
        tilt = rng.normal(0.0, 0.25, (tufts, 1))                           # each brush leans its own way
        angle = np.pi / 2 + heading * 0.95 + tilt + rng.normal(0.0, 0.12, (tufts, per))
        root = rng.uniform(0.0, 0.9, (tufts, per)) ** 1.5                        # needles leave the shoot along its last few centimetres
        start = centre[:, None, :] + np.stack([np.cos(angle) * root * size, np.sin(angle) * root * size * 0.6 - size * 0.15,
                                               rng.normal(0.0, size * 0.3, (tufts, per))], axis=-1)
        start[..., 1] = np.maximum(start[..., 1], 0.03)
        long = leaf["long"] * rng.uniform(0.75, 1.1, (tufts, per)) * (1.0 - 0.25 * np.abs(heading))
        # the dark heart of each brush, so the hollow between brushes reads, and nothing of the soil shows through
        for k in range(tufts):
            plant.disc(centre[k, 2] - 0.02, (centre[k, 0], centre[k, 1] + size * 0.2), size * 0.75, np.array(leaf["colours"][0]) * 0.9, sides=9, squash=0.8)
        dirs = np.stack([np.cos(angle), np.sin(angle)], axis=-1)
        starts.append(start.reshape(-1, 3))
        runs.append((dirs * long[..., None]).reshape(-1, 2))
        withins.append(np.clip(0.45 + 0.55 * (dirs @ SUN[:2]) * 0.6 + 0.25 * np.sin(angle), 0.0, 1.0).reshape(-1))
    strokes = {"at": np.concatenate(starts), "run": np.concatenate(runs), "within": np.concatenate(withins)}
    shade = na_conifers._Gloom(strokes["at"], spec.get("dense", 1.2))
    na_conifers._paint_strokes(plant, rng, strokes, leaf["colours"], leaf["wide"], shade, (0.0, 0.0), contrast=1.2, odd=leaf.get("odd"))
    return plant


# ---- the kinds ----

def _sugi_giant(height, girth, snap, live):
    """An old shrine or Yakushima sugi: a massive buttressed trunk, the top long gone, the crown rebuilt
    from a few great limbs in broken clumps."""
    return {"height": height, "girth": girth, "bole": 0.4, "hold": 0.6, "taper": 0.7, "flare": (0.9, 0.06), "flutes": 7, "tip": 0.35, "bark": SUGI_GIANT_BARK,
            "snap": snap, "live_top": live, "zones": [(live, 2.0, SILVER_WOOD)], "stubs": [8, 0.2, 1.6, 0.9], "wave": 0.02, "kinks": 0.012,
            "crown": {"profile": [(0.0, 0.6), (0.2, 1.0), (0.45, 0.6), (0.6, 0.95), (0.85, 0.7), (1.0, 0.4)], "wide": 0.22, "tier": 1.6, "per": 2.4, "ragged": 0.6, "gaps": 0.3,
                      "rise": (-10.0, 30.0, 20.0, 55.0), "unruly": 12.0, "limb": 0.05, "bend": 1.4, "leader": 0.0, "dead": 0.8},
            "leaf": {"inner": 0.3, "spread": 0.4, "sag": -0.1, "habit": "plume", "size": 1.3, "flat": 0.6, "long": 0.45, "wide": 0.08, "cover": 4.5, "count": 100000, "twigs": True, "most": 80}}


def _shrine_sugi(height, girth):
    """A shrine-avenue sugi: a huge fluted trunk standing straight up through a tall, ragged, narrowing column
    of clumped sprays, the leader often dead: taller than it is wide, never a ball."""
    return {"height": height, "girth": girth, "bole": 0.3, "hold": 0.62, "taper": 0.8, "flare": (0.8, 0.05), "flutes": 7, "tip": 0.2, "bark": SUGI_GIANT_BARK,
            "live_top": 0.96, "zones": [(0.96, 2.0, SILVER_WOOD)], "stubs": [16, 0.12, 2.0, 0.6], "wave": 0.012, "kinks": 0.008,
            "crown": {"profile": [(0.0, 0.75), (0.15, 1.0), (0.4, 0.7), (0.55, 0.85), (0.8, 0.45), (1.0, 0.12)], "wide": 0.13, "tier": 0.85, "per": 3.4, "ragged": 0.5, "gaps": 0.08,
                      "rise": (-4.0, 18.0, 25.0, 55.0), "unruly": 10.0, "limb": 0.04, "bend": 1.4, "leader": 0.0, "dead": 0.7},
            "leaf": {"inner": 0.3, "spread": 0.32, "sag": -0.12, "habit": "plume", "size": 0.95, "flat": 0.6, "long": 0.4, "wide": 0.075, "cover": 3.2, "count": 90000, "twigs": True, "most": 80}}


KINDS = {
    # plantation sugi: tall, dead straight, a narrow spire of clumped sprays on its upper half; and old giants
    "sugi": ("conifer", "T", 5, tree(30, 0.6, SUGI_BARK, SUGI, bole=0.5, hold=0.75, taper=0.85, flare=(0.3, 0.03), stubs=[14, 0.1, 0.8, 0.5], dense=1.5,
                                     crown={"whorled": False, "profile": [(0.0, 0.7), (0.15, 1.0), (0.55, 0.62), (0.85, 0.22), (1.0, 0.0)], "wide": 0.08, "tier": 0.45, "per": 4.0, "ragged": 0.3, "gaps": 0.03,
                                            "rise": (0.0, 20.0, 30.0, 60.0), "unruly": 8.0, "limb": 0.02, "bend": 1.3, "leader": 0.9, "closer": 0.3, "dead": 0.6},
                                     leaf={"inner": 0.15, "spread": 0.3, "sag": -0.1, "habit": "plume", "size": 0.3, "flat": 0.7, "long": 0.2, "wide": 0.04, "cover": 3.2, "count": 80000, "most": 70, "contrast": 1.4},
                                     each=[{"height": 31},
                                           {"height": 26, "bole": 0.42, "leaf": {"colours": SUGI_WINTER, "odd": [(0.3, (38, 64, 36), "any")]}},
                                           {"height": 34, "girth": 0.7, "bole": 0.56, "crown": {"wide": 0.065}},
                                           _shrine_sugi(42, 3.4),
                                           _sugi_giant(46, 4.8, 0.88, 0.88)])),
    # hinoki: a softer, broader cone of flat fans drooping at their tips
    "hinoki": ("conifer", "T", 4, tree(24, 0.55, HINOKI_BARK, HINOKI, bole=0.28, hold=0.75, taper=0.85, flare=(0.3, 0.035), stubs=[8, 0.08, 1.0], dense=1.6,
                                       crown={"whorled": False, "profile": [(0.0, 0.8), (0.2, 1.0), (0.6, 0.86), (0.85, 0.58), (0.96, 0.32), (1.0, 0.18)], "wide": 0.17, "tier": 0.62, "per": 3.2, "ragged": 0.32, "gaps": 0.05,
                                              "rise": (-8.0, -14.0, 10.0, -2.0), "unruly": 6.0, "limb": 0.02, "bend": 1.0, "leader": 0.2, "closer": 0.35, "dead": 0.5},
                                       leaf={"inner": 0.12, "spread": 0.5, "sag": 0.32, "hang": 0.25, "habit": "droop", "fall": 0.45, "flat": 0.3, "size": 0.62, "long": 0.3, "wide": 0.042,
                                             "cover": 2.4, "count": 90000, "most": 80, "contrast": 1.45, "under": 0.6},
                                       each=[{"height": 24}, {"height": 18, "bole": 0.18, "crown": {"wide": 0.19}}, {"height": 29, "girth": 0.75, "bole": 0.36, "crown": {"wide": 0.16}},
                                             {"height": 26, "girth": 0.9, "bole": 0.32, "lean": 0.02, "crown": {"ragged": 0.45, "gaps": 0.12, "profile": [(0.0, 0.8), (0.25, 1.0), (0.7, 0.82), (0.9, 0.5), (1.0, 0.24)]}}])),
    # akamatsu: a curved or leaning stem, orange-red above a grey plated foot, and an open flat-topped crown of tufts
    "japanese_red_pine": ("conifer", "T", 4, tree(20, 0.5, RED_PINE_FOOT, RED_PINE, bole=0.55, hold=0.78, taper=0.8, flare=(0.2, 0.03), stubs=[6, 0.2, 1.2],
                                                  zones=[(0.2, 2.0, RED_PINE_UPPER)], limb_colours=RED_PINE_UPPER["colours"], lean=0.03, sweep=0.1, wave=0.03, kinks=0.03,
                                                  crown={"whorled": False, "profile": [(0.0, 0.7), (0.35, 1.0), (0.8, 0.9), (1.0, 0.45)], "wide": 0.24, "tier": 0.9, "per": 2.4, "ragged": 0.5, "gaps": 0.1,
                                                         "rise": (-5.0, 25.0, 20.0, 45.0), "unruly": 14.0, "limb": 0.03, "bend": 1.5, "leader": 0.0},
                                                  leaf={"inner": 0.4, "spread": 0.36, "sag": -0.25, "habit": "out", "size": 0.5, "flat": 0.75, "long": 0.4, "wide": 0.04, "cover": 1.3, "twigs": True, "count": 40000},
                                                  each=[{"height": 21}, {"height": 17, "sweep": -0.14, "lean": -0.04}, {"height": 25, "girth": 0.65, "bole": 0.62, "sweep": 0.06, "kinks": 0.05},
                                                        {"height": 14, "girth": 0.35, "bole": 0.45, "lean": 0.08, "sweep": 0.05, "crown": {"wide": 0.28}}])),
    # kuromatsu: black plated bark, a bent and twisted stem, dense dark needles in flat layered pads
    "japanese_black_pine": ("conifer", "T", 4, tree(16, 0.6, BLACK_PINE_BARK, BLACK_PINE, bole=0.35, hold=0.75, taper=0.75, flare=(0.3, 0.04), stubs=[5, 0.15, 1.0],
                                                    lean=0.12, sweep=0.12, wave=0.04, kinks=0.06, dense=1.4,
                                                    crown={"whorled": False, "profile": [(0.0, 0.8), (0.3, 1.0), (0.7, 0.85), (1.0, 0.4)], "wide": 0.3, "tier": 1.0, "per": 2.0, "ragged": 0.5, "gaps": 0.1,
                                                           "rise": (-20.0, 5.0, 0.0, 20.0), "unruly": 14.0, "limb": 0.04, "bend": 0.7, "leader": 0.0},
                                                    leaf={"inner": 0.35, "spread": 0.42, "sag": -0.05, "habit": "plume", "size": 0.55, "flat": 0.35, "long": 0.3, "wide": 0.05, "cover": 2.4, "twigs": True, "count": 50000},
                                                    each=[{"height": 15}, {"height": 20, "girth": 0.75, "lean": 0.06, "sweep": 0.08},
                                                          {"height": 11, "girth": 0.55, "lean": 0.35, "sweep": 0.25, "crown": {"wide": 0.42, "flag": (1.0, 1.0)}},
                                                          {"height": 8, "girth": 0.5, "lean": 0.7, "sweep": 0.35, "kinks": 0.1, "bole": 0.25, "crown": {"wide": 0.55, "flag": (1.0, 1.4), "rise": (-30.0, -5.0, -10.0, 10.0)}}])),
    # todomatsu: a narrow dense spire to the ground in the open, smooth grey blistered bark
    "sakhalin_fir": ("conifer", "T", 4, tree(25, 0.5, TODO_BARK, TODO, bole=0.04, dense=1.3,
                                             crown={"profile": [(0.0, 0.9), (0.1, 1.0), (0.55, 0.6), (0.85, 0.25), (1.0, 0.02)], "wide": 0.1, "tier": 0.38, "per": 4.0, "ragged": 0.2,
                                                    "rise": (-12.0, 2.0, 10.0, 28.0), "unruly": 8.0, "leader": 0.5, "closer": 0.3},
                                             leaf={"inner": 0.1, "spread": 0.34, "sag": 0.15, "hang": 0.1, "flat": 0.45, "habit": "along", "cover": 1.8, "count": 64000},
                                             each=[{"height": 25}, {"height": 18, "crown": {"wide": 0.11}}, {"height": 29, "bole": 0.3, "girth": 0.6, "stubs": [12, 0.05, 0.8], "crown": {"wide": 0.085, "dead": 1.0}},
                                                   {"height": 12, "girth": 0.3, "crown": {"wide": 0.12}}])),
    # ezomatsu: tall and narrow, branchlets hanging from the boughs, grey-brown scales, blue-green
    "yezo_spruce": ("conifer", "T", 4, tree(34, 0.8, EZO_BARK, EZO, bole=0.22, hold=0.78, flare=(0.3, 0.035), stubs=[10, 0.08, 1.2],
                                            crown={"whorled": False, "profile": [(0.0, 0.7), (0.15, 1.0), (0.7, 0.5), (0.92, 0.18), (1.0, 0.04)], "wide": 0.1, "tier": 0.9, "per": 3.4, "ragged": 0.35,
                                                   "rise": (-26.0, -6.0, 0.0, 22.0), "limb": 0.018, "leader": 0.8, "dead": 0.6},
                                            leaf={"inner": 0.15, "spread": 0.28, "sag": 0.35, "hang": 0.9, "habit": "hang", "flat": 0.5, "cover": 1.4, "count": 60000},
                                            each=[{"height": 34}, {"height": 26, "bole": 0.12, "crown": {"wide": 0.11}}, {"height": 39, "girth": 1.0, "bole": 0.32, "crown": {"wide": 0.09, "gaps": 0.08}}, {"height": 20, "girth": 0.45, "bole": 0.08}])),
    # karamatsu: straight, an open cone of level tiers, soft light-green tufts; golden in autumn
    "japanese_larch": ("conifer", "T", 4, tree(24, 0.5, LARCH_BARK, KARAMATSU, bole=0.3, wave=0.006, flare=(0.25, 0.035), stubs=[10, 0.05, 0.9],
                                               crown={"profile": [(0.0, 0.8), (0.15, 1.0), (1.0, 0.05)], "wide": 0.15, "tier": 0.75, "per": 3.4, "ragged": 0.35, "gaps": 0.1,
                                                      "rise": (-6.0, 2.0, 10.0, 22.0), "unruly": 6.0, "limb": 0.016, "leader": 0.7, "dead": 0.6},
                                               leaf={"inner": 0.1, "spread": 0.3, "sag": 0.1, "hang": 0.15, "habit": "any", "size": 0.32, "flat": 0.6, "long": 0.2, "wide": 0.032, "cover": 2.0, "twigs": True, "count": 60000, "contrast": 1.05},
                                               each=[{"height": 24}, {"height": 18, "bole": 0.2, "crown": {"wide": 0.15}},
                                                     {"height": 28, "girth": 0.6, "bole": 0.4, "leaf": {"colours": KARAMATSU_GOLD, "odd": [(0.06, (120, 140, 60), "any")]}}, {"height": 26, "bole": 0.36, "lean": 0.02}])),
    # momi: broad cone, stiff dark sprays, flat-topped and irregular in age
    "momi_fir": ("conifer", "T", 4, tree(34, 0.9, MOMI_BARK, MOMI, bole=0.25, hold=0.78, flare=(0.3, 0.035), stubs=[8, 0.08, 1.5], dense=1.2,
                                         crown={"profile": [(0.0, 0.75), (0.15, 1.0), (0.6, 0.65), (0.9, 0.3), (1.0, 0.05)], "wide": 0.15, "tier": 1.0, "per": 4.0, "ragged": 0.35,
                                                "rise": (-10.0, 0.0, 8.0, 22.0), "unruly": 8.0, "limb": 0.02, "leader": 0.6, "dead": 0.6},
                                         leaf={"inner": 0.15, "spread": 0.32, "sag": 0.05, "flat": 0.4, "habit": "along", "size": 0.55, "long": 0.36, "wide": 0.06, "cover": 1.7, "count": 60000},
                                         each=[{"height": 30, "bole": 0.18, "crown": {"wide": 0.16}},
                                               {"height": 37, "girth": 1.2, "bole": 0.4, "crown": {"profile": [(0.0, 0.7), (0.2, 1.0), (0.75, 0.9), (0.92, 0.7), (1.0, 0.5)], "wide": 0.17, "ragged": 0.5, "gaps": 0.1, "leader": 0.0, "rise": (-10.0, 0.0, 15.0, 30.0)}},
                                               {"height": 40, "girth": 1.4, "bole": 0.45, "crown": {"profile": [(0.0, 0.6), (0.25, 1.0), (0.6, 0.8), (0.85, 0.85), (1.0, 0.6)], "wide": 0.16, "ragged": 0.6, "gaps": 0.15, "leader": 0.0, "rise": (-12.0, 0.0, 20.0, 35.0)}},
                                               {"height": 22, "girth": 0.5, "bole": 0.1, "crown": {"wide": 0.17}}])),
    # shirabiso and oshirabiso: slender dense spires, grey-white banded bark, silvery undersides; and a dead
    # one of the grey waves, bleached and bare, with the young firs that come up round it
    "veitch_fir": ("jp_stand", "T", 4, tree(18, 0.35, VEITCH_BARK, SHIRABISO, bole=0.06, dense=1.3,
                                            crown={"profile": [(0.0, 0.85), (0.1, 1.0), (0.55, 0.55), (0.85, 0.2), (1.0, 0.02)], "wide": 0.085, "tier": 0.3, "per": 4.0, "ragged": 0.25,
                                                   "rise": (-12.0, 0.0, 8.0, 24.0), "unruly": 8.0, "leader": 0.4, "closer": 0.3},
                                            leaf={"inner": 0.1, "spread": 0.36, "sag": 0.2, "hang": 0.1, "flat": 0.45, "habit": "along", "cover": 1.8, "count": 56000, "odd": [(0.08, SILVER_UNDER, "any")]},
                                            each=[{"height": 18}, {"height": 22, "bole": 0.2, "girth": 0.45, "stubs": [14, 0.04, 0.6], "crown": {"wide": 0.075, "dead": 1.0}},
                                                  {"height": 13, "crown": {"wide": 0.095}},
                                                  {"height": 16, "girth": 0.4, "bole": 0.25, "bark": SILVER_WOOD, "snap": 0.92, "stubs": [30, 0.15, 1.2, 0.9], "twiggy": 0.8,
                                                   "crown": {"bare": True, "wide": 0.07, "gaps": 0.3, "ragged": 0.5, "leader": 0.0, "rise": (-30.0, -15.0, 0.0, 10.0), "limb": 0.03},
                                                   "beside": [(-2.4, 1.0, {"height": 6.0, "girth": 0.14, "bole": 0.03, "crown": {"wide": 0.11}}), (2.2, 0.6, {"height": 4.2, "girth": 0.1, "bole": 0.02, "crown": {"wide": 0.12}}),
                                                              (0.9, 1.5, {"height": 2.6, "girth": 0.07, "bole": 0.02, "crown": {"wide": 0.13}})]}])),
    # haimatsu: the creeping pine of the alpine zone, a mat of upturned five-needle brushes
    "dwarf_siberian_pine": ("jp_creeping_pine", "W", 4, {"height": 1.0, "wide": 5.0, "deep": 2.5, "branches": 44, "bark": HAIMATSU_BARK,
                                                        "leaf": {"colours": HAIMATSU, "count": 80000, "tufts": 15, "long": 0.13, "wide": 0.013, "size": 0.11, "odd": [(0.1, HAIMATSU_GLAUCOUS, "sun"), (0.015, BROWN_NEEDLE, "any")]},
                                                        "each": [{}, {"height": 0.6, "wide": 6.5, "branches": 56}, {"height": 1.6, "wide": 4.0, "branches": 40}, {"height": 0.8, "wide": 3.2, "branches": 30}]}),
    # Ryukyu pine: a tall trunk under a wide flat umbrella
    "ryukyu_pine": ("conifer", "T", 4, tree(20, 0.55, RYUKYU_BARK, RYUKYU, bole=0.72, hold=0.75, taper=0.75, flare=(0.25, 0.03), stubs=[4, 0.3, 1.0], lean=0.02, wave=0.02, sweep=0.04,
                                            crown={"whorled": False, "profile": [(0.0, 0.55), (0.5, 0.85), (0.85, 1.0), (1.0, 0.75)], "wide": 0.38, "tier": 0.6, "per": 2.6, "ragged": 0.35,
                                                   "rise": (20.0, 0.0, 45.0, 8.0), "unruly": 8.0, "limb": 0.03, "bend": 0.8, "leader": 0.0},
                                            leaf={"inner": 0.35, "spread": 0.4, "sag": -0.1, "habit": "out", "size": 0.6, "flat": 0.5, "long": 0.45, "wide": 0.04, "cover": 1.9, "twigs": True, "count": 50000},
                                            each=[{"height": 20}, {"height": 16, "bole": 0.68, "lean": -0.04, "sweep": -0.06}, {"height": 24, "girth": 0.7, "bole": 0.7, "crown": {"wide": 0.34}}, {"height": 13, "girth": 0.4, "bole": 0.62, "crown": {"wide": 0.44}}])),
}
PAINTERS = {
    "jp_stand": {"grow": stand, "sway": 0.008, "lies": False},
    "jp_creeping_pine": {"grow": creeping_pine, "sway": 0.01, "lies": False},
}
