"""Africa's palms, succulents and giant rosettes: the date palm of the oases and the forked doum palm of the
wadis; the oil palm of the forest villages and the wild date palm of the Natal coast; the traveller's palm of
Madagascar and the Natal wild banana; the candelabra euphorbia of the savanna hills; the quiver tree, tree aloes
and welwitschia of the south-west; the dragon trees of the Canaries and the Horn; the giant lobelias and
groundsels of the Ethiopian and East African mountains; the octopus trees of Madagascar's spiny forest; and
the enset and bananas of the farms.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). Every picture of a kind is a plant of its own (its shape is picked by the picture's
number), so they differ in age, build and season, not only by chance.

Reused: sa_palms' _one_palm, _bunch and _soft_leaf; na_broadleaf's palm trunk, leaf
bases and feather and fan crowns; na_dryland's Stems (lit, shading columns), _course, _agave_blade (the aloe
leaf), _head (the dragon tree's swords) and _thatch (dead leaves hanging down a stem). Six painters are this
module's own:
  "af_succ_palm" a palm or a clump of them grown by sa_palms' _one_palm, with suckers (young offshoots, a
     spray of fronds off the ground) and fruit bunches hung half in front of the fronds so they show.
  "af_succ_forked" a stem that forks again and again (or not at all) with a head at every tip: a fan crown
     (doum palm), an aloe rosette (quiver tree, tree aloe), a tuft of swords (dragon tree) or a giant soft
     rosette (groundsel, lobelia); trunks in golden plates or skirted in dead leaves; an aloe's candelabrum of
     orange racemes or a quiver tree's yellow spikes; a lobelia's furry flower spike, alive or dead.
  "af_succ_paddle" great paddle leaves on false stems or woody trunks, torn by the wind into strips, in a
     spiral (banana, enset) or in one flat fan (traveller's palm, wild banana); dead leaves hanging, offshoots,
     the banana bunch with its purple bell, the wild banana's blue-and-white flowers.
  "af_succ_welwitschia" the low cracked woody crater and the heap of shredded, curling, sun-bleached leaf
     ribbons, with cones on the female plants.
  "af_succ_wands" Didierea and Alluaudia: grey spiny wands from one foot, bare or sleeved in small leaves.
  "af_succ_euphorbia" the candelabra euphorbia: a short grey trunk and a dense round head of jointed,
     four-angled branches that fork and turn up joint by joint until they reach the dome of the head.

Sizes are real, in metres, wild-grown, from the reviewed research table (muse-bridge/reviewed/2026-12-10-africa-
plants-side-on-v2.csv and its critic notes) where it gives them: date palm 15-25 m (pictures 7-24 m: one young
tree; trunk about 0.5 m through in its leaf bases, fronds about 5 m); doum palm 10-17 m (pictures about 10-15 m,
forking once to three times; one young unforked); oil palm 20 m (pictures 9-19 m with the crown); wild date
palm (Phoenix reclinata) 3-6 m, to 12 (pictures 4.5-8 m stems); Natal wild banana 12 m by 4 m (pictures 4.5-10 m
stems under their fans); candelabra euphorbia 12 m, to 20 (pictures about 5-13 m); quiver tree about 7 m (SANBI;
pictures 2.5-7 m); welwitschia stem about 0.5 m, a large plant 1.2 m high and up to 8.7 m across (pictures
0.15-0.8 m high, 2-8 m across); giant lobelia (L. rhynchopetalum) up to 6.5 m with the spike up to 3.5 m;
enset typically to 6 m, leaf blades to 5 m (pictures 4-8 m); banana 3-7 m (pictures 3-6 m). My own judgement
from photographs of the wild plants, where the table is silent: traveller's palm trunks 2.5-10 m under a fan
about 10 m across (leaf stalks about 3 m, blades about 3 m); tree aloe (A. ferox, A. marlothii) stems 1.2-3.2 m,
rosette about 1.5 m across, racemes 0.5-0.8 m; dragon tree 8-12 m with a crown as wide or wider; giant
groundsel 3-8 m, rosettes about 1-1.5 m across; L. deckenii a tight cabbage about 0.8 m on a short stem, its
spike 2-3 m; Didierea 4-7 m, Alluaudia procera to 10 m. Trunk girths, leaf counts and lengths, and all the
colours (dark, middle, sunlit) are likewise my judgement from photographs.

Zones (from the critic notes): the quiver tree grows on rocky hills of Namaqualand, Bushmanland and southern
Namibia (Karoo edge), not on Namib or Kalahari sand; welwitschia only in the Namib fog belt from the Kuiseb to
southern Angola; the giant lobelia of Ethiopia lives above about 3,500 m in the afroalpine moorland."""
import numpy as np

import na_broadleaf as na
import sa_palms as sap
from na_dryland import Stems, UP, _agave_blade, _bark_plates, _basis, _course, _girth, _head, _level, _light, _thatch, _tone
from paint import Plant
from wood import SKY, SUN


def _shape(spec: dict) -> dict:
    """The settings of the picture being painted."""
    shapes = spec["shapes"]
    return shapes[spec.get("number", 0) % len(shapes)]


def _plain(**settings) -> dict:
    return settings


# ---- palms (sa_palms' palm painter) ----

DATE_TRUNK = [(58, 48, 38), (112, 96, 76), (164, 146, 118)]
DATE_BOOT = [(70, 56, 40), (132, 110, 80), (186, 164, 126)]
DATE = [(26, 42, 30), (70, 96, 70), (138, 160, 118)]          # stiff glaucous grey-green
DATE_FRUIT = [(110, 40, 14), (206, 110, 30), (244, 170, 60)]     # orange-red and amber dates
OIL_BOOT = [(46, 40, 30), (96, 86, 64), (146, 134, 104)]
OIL = [(12, 34, 14), (40, 84, 32), (104, 150, 60)]
OIL_FRUIT = [(30, 10, 8), (130, 34, 18), (214, 84, 34)]           # black ripening to red-orange
RECLINATA_TRUNK = [(52, 44, 36), (100, 88, 72), (150, 136, 114)]
RECLINATA = [(22, 50, 24), (66, 112, 46), (146, 182, 92)]
RECLINATA_FRUIT = [(60, 30, 12), (170, 96, 30), (230, 150, 60)]


def palm(rng: np.random.Generator, spec: dict) -> Plant:
    """A palm or a clump of them, each stem grown by sa_palms' _one_palm (na_broadleaf's trunk, boots and crown),
    with what that painter has not: clump [how many grown stems, how far apart their feet stand, the shortest
    as a share of the tallest]; suckers [how many, tallest trunk in metres]: young offshoots at the foot, a
    crown of fronds straight off the ground or on a stub; bunches [how many, how long, colours, fruit size]
    hung under each grown crown with half of them in front of the fronds, so they show (the fruit of the
    date and oil palms hangs among the lowest fronds, not hidden behind the head)."""
    spec = na._picture(spec)
    plant = Plant()
    count, apart, least = spec.get("clump", [1, 0.0, 1.0])
    stems = []
    for k in range(count):
        x = 0.0 if k == 0 else rng.normal(0.0, apart * 0.5)
        depth = 0.0 if k == 0 else rng.normal(0.0, apart * 0.5)
        share = 1.0 if k == 0 else least + (1.0 - least) * rng.uniform(0.0, 1.0) ** 0.7
        lean = (spec.get("lean", 0.0) if k == 0 else 0.0) + np.clip(x / max(apart, 1e-3), -1.5, 1.5) * spec.get("splay", 0.05) + rng.normal(0.0, spec.get("lean_by", 0.03))
        stems.append((depth, x, share, lean, spec["trunk"] * share * rng.uniform(0.95, 1.05)))
    suckers = spec.get("suckers")
    if suckers:
        for k in range(suckers[0]):
            x = rng.normal(0.0, 0.5 + apart * 0.4)
            stems.append((rng.normal(0.0, 0.6), x, 0.0, np.sign(x) * rng.uniform(0.05, 0.3), rng.uniform(0.05, 1.0) * suckers[1]))
    stems.sort(key=lambda one: one[0])
    rise = spec.get("rise", 0.0)
    for depth, x, share, lean, high in stems:
        girth = spec["girth"] * (0.75 + 0.25 * share) * rng.uniform(0.9, 1.08)
        scale = 0.45 + 0.55 * min(share * 1.5, 1.0) if share else rng.uniform(0.35, 0.55)
        own = {**spec, "wave": 0.0, "bunches": None, "crown_scale": scale}
        if not share:   # a sucker: a loose upright spray of a dozen fronds, not a ball
            own["crown"] = {**spec["crown"], "fronds": int(rng.integers(7, 14)), "spread": rng.uniform(1.3, 1.8), "skirt": None}
            own["crown_scale"] = 1.0
            own["crown"]["long"] = spec["crown"]["long"] * scale
        sap._one_palm(plant, rng, own, x, high, lean, girth, depth * 3.0)
        bunches = spec.get("bunches")
        if bunches and share > 0.5:
            t = np.linspace(0.0, 1.0, 29)
            angle = lean * (1.0 - rise * t)
            top = np.array([x, -0.03]) + np.sum(np.stack([np.sin(angle[:-1]), np.cos(angle[:-1])], axis=1), axis=0) * high / 28
            for b in range(int(rng.integers(max(bunches[0] // 2, 1), bunches[0] + 1))):
                sap._bunch(sap._Deeper(plant, depth * 3.0 + (0.45 if b % 2 == 0 else 0.0)), rng, top, bunches, girth)
    return plant


# ---- forked trees and rosettes: doum palm, quiver tree, dragon tree, giant groundsel, tree aloe, giant lobelia ----

def _tilted(way, tip_over, turn):
    """A direction `tip_over` radians from `way`, round it by `turn`."""
    first, second = _basis(way)
    return way * np.cos(tip_over) + (first * np.cos(turn) + second * np.sin(turn)) * np.sin(tip_over)


def _aloe_rosette(plant, rng, at, way, across, count, colours, dead, open_to=1.75, dying=0.8, wide=0.18, sag=0.15):
    """A rosette of fat, guttered, toothed aloe leaves (na_dryland's agave blade) at the end of a stem: the
    youngest standing up in the middle, the outer ones spread level and the lowest dying, turned down and
    brown, against the stem."""
    long = across * 0.55
    for k in range(count):
        u = (k + 0.5) / count
        turn = k * 2.39996 + rng.normal(0.0, 0.15)
        tip_over = (0.12 + u ** 0.85 * open_to) + rng.normal(0.0, 0.06)
        old = u > dying
        if old:
            tip_over += rng.uniform(0.5, 1.1)
        first = _tilted(way, min(tip_over * 0.7, 2.6), turn)
        last = _tilted(way, min(tip_over * 1.05 + (0.3 if old else 0.0), 2.9), turn)
        size = long * (0.55 + 0.45 * u ** 0.5) * rng.uniform(0.88, 1.08) * (0.85 if old else 1.0)
        foot = np.asarray(at, np.float64) - way * across * 0.08 * u
        _agave_blade(plant, rng, foot, first, last, size, size * wide * rng.uniform(0.85, 1.1), dead if old else colours, sag=sag * u + (0.4 if old else 0.0))


def _swords(plant, rng, at, way, count, long, wide, colours, dead, spread=1.9):
    """A dragon tree's tuft: stiff sword leaves bursting from the end of a branch (na_dryland's yucca head)."""
    _head(plant, rng, at, way, count, long, wide, colours, spread=spread, deep=long * 0.35, dead=dead, dry=0.03)


def _cabbage(plant, rng, at, across, count, colours, dead, open_=1.6, narrow=0.2, point=0.0, collar=0.18, centre=None):
    """A giant rosette of soft leaves (sa_palms' leaf): the young ones cupped upright in the middle, the old
    ones spread out and, at the rim, dead and folded down against the stem in a collar."""
    long = across * 0.55
    at = np.asarray(at, np.float64)
    for k in range(4):   # the shaded heart, so what shows between leaves is leaf, not sky
        plant.disc(float(at[2]) - across * 0.6 + 1e-4 * k, at[:2] + np.array([rng.normal(0.0, across * 0.03), across * (0.02 + 0.015 * k)]), across * rng.uniform(0.07, 0.1),
                   _tone(colours, rng.uniform(0.05, 0.15)), sides=11, squash=0.9)
    for k in range(count):
        u = (k + 0.5) / count
        turn = k * 2.39996 + rng.normal(0.0, 0.12)
        dying = u > 1.0 - collar
        tip_over = 0.05 + u ** 1.2 * open_ + (rng.uniform(1.2, 1.9) if dying else 0.0)
        heading = _level(turn)
        first = UP * np.cos(tip_over * 0.7) + heading * np.sin(tip_over * 0.7)
        last = UP * np.cos(tip_over * 1.1) + heading * np.sin(tip_over * 1.1)
        size = long * rng.uniform(0.8, 1.1) * (0.6 + 0.4 * u ** 0.4) * (0.8 if dying else 1.0)
        tone = dead if dying else (centre if (centre is not None and u < 0.2) else colours)
        sap._soft_leaf(plant, rng, at + heading * 0.03 * across, first, last, size, size * narrow * rng.uniform(0.85, 1.15) * (0.7 if dying else 1.0), tone,
                       z_bias=-0.3 if dying else 0.0, point=point)


def _raceme(plant, rng, foot, way, long, radius, colours, tube, z_shift=0.0, down=0.6, every=0.012, tips=None, dead=False):
    """A spike of flowers: a column `radius` thick along `way`, crowded with short tubes that point out and
    hang (`down`, 0 standing out to 1 hanging); the lowest open first, so the buds at its top can be another
    colour (`tips`). Dead, it is a dry stick with a few spent capsules."""
    foot, way = np.asarray(foot, np.float64), np.asarray(way, np.float64)
    count = int(long / every)
    first, second = _basis(way)
    for k in range(count):
        t = (k + rng.uniform(0.0, 1.0)) / count
        turn = rng.uniform(0.0, 2.0 * np.pi)
        out = first * np.cos(turn) + second * np.sin(turn)
        r = radius * (1.0 - 0.55 * t ** 2)
        place = foot + way * long * t + out * r * 0.3
        aim = out * (1.0 - down) - UP * down + way * 0.15
        aim /= np.linalg.norm(aim)
        size = tube * (1.0 - 0.45 * t) * rng.uniform(0.8, 1.15)
        lit = float(np.clip(0.45 + 0.5 * max(out @ SUN, 0.0) + 0.25 * out[2] + rng.normal(0.0, 0.08), 0.0, 1.0))
        tone = colours if tips is None or t < 0.55 + rng.normal(0.0, 0.08) else tips
        colour = _tone(tone, lit)
        z = float(place[2]) + z_shift + 1e-5 * k
        if dead and rng.uniform() < 0.7:
            continue
        plant.line(z, [place[:2], place[:2] + aim[:2] * size], tube * (0.18 if dead else 0.32), colour)
    plant.line(float(foot[2]) + z_shift - 1e-3, [foot[:2], (foot + way * long)[:2]], radius * 0.5, _tone(colours, 0.2))


def _candelabrum(plant, rng, at, way, spec, z_shift):
    """An aloe's flower head: a stout stalk out of the rosette that branches into a candelabrum of upright
    racemes. spec: [stalk length, branches, raceme length, raceme radius, tube, colours, bud colours, spread]."""
    stalk, branches, long, radius, tube, colours, tips, spread = spec
    at = np.asarray(at, np.float64)
    lean = _tilted(way, rng.uniform(0.0, 0.3), rng.uniform(0.0, 6.28))
    fork = at + lean * stalk * rng.uniform(0.8, 1.2)
    stem_colour = [(70, 60, 40), (130, 116, 84), (180, 168, 130)]
    plant.line(float(at[2]) + z_shift, [at[:2], fork[:2]], 0.03, _tone(stem_colour, 0.5))
    count = int(rng.integers(max(branches // 2, 1), branches + 1))
    for b in range(count):
        side = (b - (count - 1) / 2.0) / max(count - 1, 1) * 2.0 if count > 1 else 0.0
        heading = _level(rng.uniform(0.0, 6.28)) * 0.3 + np.array([side * spread, 0.0, 0.0])
        reach = spread * rng.uniform(0.5, 1.0) * abs(side) + 0.05
        bend = fork + heading * reach + UP * rng.uniform(0.05, 0.2)
        plant.line(float(fork[2]) + z_shift, [fork[:2], fork[:2] + (bend - fork)[:2] * 0.6 + np.array([0.0, -0.03]), bend[:2]], 0.02, _tone(stem_colour, 0.45))
        up = UP + np.array([rng.normal(0.0, 0.08), 0.0, rng.normal(0.0, 0.08)])
        _raceme(plant, rng, bend, up / np.linalg.norm(up), long * rng.uniform(0.75, 1.1), radius, colours, tube, z_shift=z_shift + 0.05, down=0.7, tips=tips)


def _spike(plant, rng, at, high, radius, colours, dead=False, lean=0.0):
    """A giant lobelia's flower spike: a tall fat column, thickest low down, clothed in hairy bracts that
    hide the flowers, so it reads as a furry pole; dead, it stands dark and bare-ribbed for years."""
    stems = Stems(plant, rng)
    points, s = _course(rng, at, _level(0.0 if lean >= 0 else np.pi), [(0.0, np.pi / 2 - abs(lean)), (high, np.pi / 2 - abs(lean) * 0.3)], step=0.06, wander=0.015)
    t = s / s[-1]
    girth = radius * (0.85 + 0.25 * np.sin(np.pi * np.clip(t * 2.0, 0.0, 1.0) * 0.5)) * (1.0 - 0.55 * t ** 1.5)
    girth = girth * np.sqrt(np.maximum(1.0 - np.clip((t - 0.9) / 0.1, 0.0, 1.0) ** 2, 0.03))
    spike = stems.add(points, s, girth, {"colours": [np.asarray(c) * 0.6 for c in colours], "vary": 0.06}, ribs=0)
    stems.paint()
    count = int(high * (140 if dead else 560))
    for k in range(count):
        n = int(rng.integers(0, len(s) - 1))
        angle = rng.uniform(-1.75, 1.75)
        place, z, out = stems.on(spike, n, angle, lift=0.95)
        edge = abs(np.sin(angle))
        aim = out[:2] * (0.6 + 0.6 * edge) + np.array([0.0, rng.uniform(-0.25, 0.45)])
        aim = aim / max(np.hypot(*aim), 1e-6)
        long = (radius * rng.uniform(0.6, 1.3) + 0.05) * (0.5 + 0.6 * edge) * (1.0 - 0.4 * t[n])
        lit = _light(out) * rng.uniform(0.8, 1.1)
        tip = place + aim * long
        plant.line(z + 0.002 + 1e-6 * k, [place, (place + tip) * 0.5 + np.array([0.0, long * 0.08]), tip], long * (0.1 if dead else 0.16), _tone(colours, lit))


def _scales(stems: Stems, stem, colours, size: float, dense: float) -> None:
    """Bark in plates: small overlapping flakes a shade lighter or darker than the skin, each lit as the skin
    under it is; soft and short, so a big trunk drawn large shows texture, not stripes."""
    plant, rng = stems.plant, stems.rng
    s = stem["s"]
    count = int(s[-1] * float(np.mean(stem["r"])) * dense / (size * size))
    for k in range(count):
        n = int(np.clip(np.searchsorted(s, rng.uniform(0.0, s[-1])), 1, len(s) - 2))
        angle = rng.uniform(-1.2, 1.2)
        place, z, out = stems.on(stem, n, angle, 0.97)
        lit = _light(out) * rng.uniform(0.85, 1.12)
        here = size * rng.uniform(0.6, 1.1) * (0.4 + 0.6 * np.cos(angle))   # toward the outline a flake is seen edge on: narrower
        plant.disc(z + 0.003 + 1e-6 * k, place, here, _tone(colours, lit) * rng.normal(1.0, 0.04), sides=6, squash=1.0 / max(np.cos(angle), 0.4) * 0.8, turn=np.pi / 2)


def forked(rng: np.random.Generator, spec: dict) -> Plant:
    """A tree that forks, or a single stem, crowned by a head at the end of every branch. The shape (by the
    picture's number) has: trunk (metres to the first fork), thick (its half-width at the foot), forks (how
    many times the branches fork again), split ([fewest, most] branches at a fork), long (a branch's run
    between forks, metres), lift ([lowest, highest] pitch a branch leaves its fork at, radians from level),
    curl (how far it has turned toward upright by its end), taper (a child's thickness as a share of its
    parent's), lean, flare (how much the foot spreads). The kind's settings: bark (Stems skin), plates
    ([colours dark, pale, over how many of the oldest levels]: checked bark), thatch ([colours, length,
    density, over how many of the youngest levels]: dead leaves turned down the limbs), and head: kind
    "fan" (na_broadleaf's fan crown), "aloe", "sword" or "cabbage", with its size settings; flowers: aloe
    candelabra, or spike (a lobelia's); dead (the spike and rosette spent)."""
    shape = _shape(spec)
    plant = Plant()
    stems = Stems(plant, rng)
    forks = shape.get("forks", 0)
    split = shape.get("split", (2, 2))
    lift = shape.get("lift", (0.9, 1.25))
    heads, limbs, snapped = [], [], []

    def limb(start, heading, pitch, thick, level, long, end_pitch):
        points, s = _course(rng, start, heading, [(0.0, pitch), (long, end_pitch)], step=max(min(thick * 0.4, 0.12), 0.03), wander=shape.get("wander", 0.03))
        ends = thick * shape.get("end", 0.85)
        radii = thick + (ends - thick) * s / s[-1]
        if level == forks:
            radii = radii * (1.0 + shape.get("flare", 0.3) * (1.0 - np.clip(s / max(thick * 3.0, 0.3), 0.0, 1.0)) ** 2)
        skin = spec["bark"]
        if spec.get("trunk_bark") and level > forks - spec.get("trunk_levels", 1):
            skin = spec["trunk_bark"]
        elif spec.get("mid_bark") and level == forks - spec.get("trunk_levels", 1):
            skin = spec["mid_bark"]
        stem = stems.add(points, s, radii, skin, ribs=0)
        limbs.append((stem, level))
        end, way = points[-1], stem["way"][-1]
        if level < forks and shape.get("snap") and rng.uniform() < shape["snap"]:   # "snap": the share of branches broken off short, a bare blunt end
            snapped.append((end, way, ends))
            return
        if level <= 0:
            heads.append((end, way, ends))
            return
        count = int(rng.integers(split[0], split[1] + 1))
        first = rng.uniform(0.0, 6.28) if not shape.get("flat") else rng.normal(0.0, shape["flat"])   # "flat": forks kept across the eye, so the fork shows
        for k in range(count):
            around = first + k * 6.28 / count + rng.normal(0.0, 0.35)
            child_pitch = rng.uniform(*lift)
            child_end = min(child_pitch + shape.get("curl", 0.3) * rng.uniform(0.6, 1.3), 1.57)
            limb(end - way * ends * 0.6, _level(around), child_pitch, ends * shape.get("taper", 0.78) * rng.uniform(0.92, 1.08), level - 1,
                 shape["long"] * rng.uniform(0.7, 1.3) * shape.get("shorten", 0.9) ** (forks - level), child_end)

    lean = shape.get("lean", 0.0) + rng.normal(0.0, 0.02)
    limb(np.array([0.0, -0.03, 0.0]), _level(0.0 if lean >= 0.0 else np.pi), np.pi / 2 - abs(lean), shape["thick"], forks, shape["trunk"] * rng.uniform(0.92, 1.08), np.pi / 2 - abs(lean) * 0.5)
    plates = spec.get("plates")
    if plates:
        for stem, level in limbs:
            if level > forks - plates[2]:
                stem["marks"].append(lambda stem=stem: _scales(stems, stem, plates[0], plates[1], plates[3] if len(plates) > 3 else 0.3))
    stems.paint()
    thatch = spec.get("thatch")
    if thatch and shape.get("thatch", 1.0):
        for stem, level in limbs:
            if level < thatch[3] or forks == 0:
                long = stem["s"][-1]
                start = 0.0 if level < forks or forks == 0 else long * 0.3
                _thatch(stems, stem, start, long, thatch[0], thatch[1], thatch[2] * shape.get("thatch", 1.0))
    head = {**spec["head"], **shape.get("over", {})}
    size = shape.get("head", 1.0)
    for n, (end, way, thick) in enumerate(heads):
        here = size * rng.uniform(0.85, 1.12)
        if head["kind"] == "fan":
            crown = {**head["crown"], "long": head["crown"]["long"] * here}
            na._crown(sap._Deeper(plant, float(end[2])), rng, end[:2], float(np.arctan2(way[0], way[1])) * 0.6, crown)
        elif head["kind"] == "aloe":
            _aloe_rosette(plant, rng, end, way, head["across"] * here, head["leaves"], head["colours"], head["dead"], head.get("open", 1.75), head.get("dying", 0.8), head.get("wide", 0.18), head.get("sag", 0.15))
        elif head["kind"] == "sword":
            _swords(plant, rng, end, way, head["leaves"], head["long"] * here, head["wide"], head["colours"], head["dead"], head.get("spread", 1.9))
        else:
            _cabbage(plant, rng, end + UP * head["across"] * here * 0.02, head["across"] * here, head["leaves"], head["colours"], head["dead"], head.get("open", 1.6) * shape.get("open", 1.0),
                     head.get("narrow", 0.2), head.get("point", 0.0), head.get("collar", 0.18), head.get("centre"))
        flowers = shape.get("flowers")
        if flowers and rng.uniform() < flowers[0]:
            _candelabrum(plant, rng, end + way * head.get("across", 0.5) * here * 0.1, way, flowers[1], float(end[2]) + head.get("across", 1.0) * 0.6)
        spike = shape.get("spike")
        if spike and n == 0:
            _spike(plant, rng, end + UP * head.get("across", 1.0) * 0.05, spike, head.get("across", 1.0) * shape.get("spike_r", 0.12), head["spike_dead" if shape.get("dead") else "spike"],
                   dead=bool(shape.get("dead")), lean=rng.normal(0.0, 0.02))
    plant.tips, plant.snapped = heads, snapped   # (end, way, thickness) of every head and broken end, for a painter that adds to them
    return plant


# ---- paddle leaves: banana, enset, wild banana (Strelitzia nicolai), traveller's palm ----

def _paddle_leaf(plant, rng, foot, way, petiole, long, wide, colours, under, rib, droop=1.0, tear=0.5, sag=0.35, plane=None, z_bias=0.0, rib_wide=0.03, stalk_wide=None):
    """A great paddle leaf on its stalk, as a banana's: the stalk leaves `foot` along `way` and the midrib
    arches over and down along its length (`droop`, radians turned by its tip); the two halves of the blade
    hang a little from the midrib (`sag`), and the wind has torn them (`tear`, 0 whole to 1 shredded) into
    strips from the edge to the midrib, each strip hanging on its own with a notch of sky between it and the
    next. The blade lies across the midrib level (or in `plane`, given by its normal: a traveller's palm's
    fan), so it shows its face when it points at the eye or across, and its edge when it points along."""
    foot, way = np.asarray(foot, np.float64), np.asarray(way, np.float64) / np.linalg.norm(way)
    flat = np.array([way[0], 0.0, way[2]])
    flat = flat / np.linalg.norm(flat) if np.linalg.norm(flat) > 1e-3 else _level(rng.uniform(0.0, 6.28))
    pitch0 = float(np.arcsin(np.clip(way[1], -1.0, 1.0)))
    total = petiole + long
    count = 18
    s = np.linspace(0.0, total, count + 1)
    pitch = pitch0 - droop * (s / total) ** 1.5
    ways = flat[None, :] * np.cos(pitch)[:, None] + UP[None, :] * np.sin(pitch)[:, None]
    line = foot + np.concatenate([[[0.0, 0.0, 0.0]], np.cumsum((ways[:-1] + ways[1:]) * 0.5 * (total / count), axis=0)])
    if plane is not None:
        across = np.cross(np.asarray(plane, np.float64), ways)
    else:
        across = np.cross(UP, ways)
    across /= np.maximum(np.linalg.norm(across, axis=1, keepdims=True), 1e-6)
    roll = rng.normal(0.0, 0.25)
    ups = np.cross(ways, across)
    across = across * np.cos(roll) + ups * np.sin(roll)
    z = float(line[count // 2, 2]) + z_bias
    first = int(np.searchsorted(s, petiole))
    stalk = (_tone(colours, 0.4) + _tone(rib, 0.4)) * 0.5
    widths = (stalk_wide or rib_wide * 1.6) * np.linspace(1.0, 0.6, first + 1)
    for n in range(first):   # the stalk, thick at its foot where it clasps the stem
        plant.line(z - 1e-4, line[n:n + 2, :2], float(widths[n]), stalk * (0.9 + 0.2 * n / max(first, 1)))
    t = np.clip((s - petiole) / long, 0.0, 1.0)
    half = wide * 0.5 * np.clip(t / 0.1, 0.0, 1.0) ** 0.6 * np.clip((1.0 - t) / 0.12, 0.0, 1.0) ** 0.5
    for side in (-1.0, 1.0):
        k = first
        while k < count:
            run = 1 if rng.uniform() < tear * 0.7 else int(rng.integers(2, 5))
            if rng.uniform() > tear:
                run = int(rng.integers(3, 8))
            end = min(k + run, count)
            hang = sag + (rng.uniform(0.1, 0.6) * tear if end - k < 4 else 0.0)
            gap = 0.18 * tear if end - k < 6 else 0.0
            inner = [line[k], line[end]]
            a, b = k + (end - k) * gap * 0.5, end - (end - k) * gap * 0.5
            outer = []
            for at in (b, a):
                n = int(np.clip(np.floor(at), 0, count - 1))
                f = at - n
                centre = line[n] * (1.0 - f) + line[n + 1] * f
                w = half[n] * (1.0 - f) + half[n + 1] * f
                side_way = across[n] * (1.0 - f) + across[n + 1] * f
                outer.append(centre + side * side_way * w - UP * w * hang)
            face = np.cross(line[end] - line[k], outer[1] - line[k]) * side
            face = face / max(np.linalg.norm(face), 1e-9)
            if face[1] < 0.0:
                face = -face
            upper = face[2] > 0.0
            lit = _light(face if upper else -face) * (1.0 if upper else 0.85)
            tone = _tone(colours if upper else under, lit) * rng.normal(1.0, 0.035)
            plant.polygon(z + 1e-5 * k * side, [p[:2] for p in [inner[0], inner[1], outer[0], outer[1]]], tone)
            k = end
    plant.line(z + 1e-3, line[first:, :2], rib_wide, _tone(rib, 0.6))
    return line


def _dead_paddle(plant, rng, foot, long, wide, colours, z):
    """A dead leaf hanging down the stem, brown and shrivelled, its blade folded into a ragged strip."""
    way = np.array([rng.normal(0.0, 0.25), -1.0, rng.normal(0.0, 0.25)])
    _paddle_leaf(plant, rng, foot, np.array([way[0] + rng.choice([-0.6, 0.6]), 0.4, way[2]]), long * 0.08, long, wide * 0.35, colours, colours, colours,
                 droop=rng.uniform(1.6, 2.4), tear=0.9, sag=0.6, z_bias=z)


def _banana_bunch(plant, rng, top, side, size, z):
    """A banana bunch: a stout stalk arching out from the crown and down, ringed with hands of green fingers
    that curve up, then a bare stalk and the dark purple bell at its end."""
    stalk = (70, 96, 44)
    t = np.linspace(0.0, 1.0, 12)
    path = np.asarray(top, np.float64)[:2] + np.stack([side * size * 0.5 * np.sin(t * np.pi * 0.5), size * (0.15 * np.sin(t * np.pi) - 1.6 * t ** 1.4)], axis=1)
    plant.line(z, path, 0.05 * size, stalk)
    for hand in range(int(rng.integers(5, 9))):
        u = 0.3 + 0.05 * hand
        at = np.array([np.interp(u, t, path[:, 0]), np.interp(u, t, path[:, 1])])
        for f in range(14):
            a = rng.uniform(-1.0, 1.0)
            face = np.sqrt(max(1.0 - a * a, 0.0))
            lit = float(np.clip(0.45 + 0.35 * face - 0.2 * a * side + rng.normal(0.0, 0.08), 0.0, 1.0))
            colour = _tone([(46, 70, 24), (104, 138, 46), (170, 196, 90)], lit)
            out = np.array([a * 0.16, -0.02]) * size
            end = at + out + np.array([a * 0.05, 0.16]) * size
            plant.line(z + 0.01 + 1e-4 * (hand * 14 + f) + face * 1e-3, [at, at + out, end], 0.045 * size, colour)
    bell = path[-1]
    plant.disc(z + 0.02, bell + np.array([0.0, -0.1]) * size, 0.09 * size, (86, 26, 50), sides=10, squash=1.8)
    plant.disc(z + 0.021, bell + np.array([-0.025, -0.07]) * size, 0.045 * size, (130, 50, 80), sides=8, squash=1.8)


def _bird(plant, rng, at, side, z):
    """A wild banana's flower: a dark blue-grey boat-shaped bract held level, out of which stand white
    sepals and a blue tongue, like a bird's crest."""
    at = np.asarray(at, np.float64)
    long = rng.uniform(0.35, 0.45)
    tip = at + np.array([side * long, 0.05])
    plant.polygon(z, [at, at + np.array([side * long * 0.5, -0.07]), tip, at + np.array([side * long * 0.5, 0.03])], (58, 62, 86))
    plant.line(z + 1e-4, [at + np.array([side * long * 0.1, 0.0]), tip], 0.012, (110, 110, 140))
    for k in range(5):
        foot = at + np.array([side * long * rng.uniform(0.3, 0.6), 0.02])
        plant.line(z + 2e-4 + 1e-5 * k, [foot, foot + np.array([side * rng.uniform(-0.1, 0.12), rng.uniform(0.12, 0.22)])], 0.025, np.array((236.0, 236.0, 228.0)) * rng.uniform(0.85, 1.0))
    foot = at + np.array([side * long * 0.45, 0.02])
    plant.line(z + 3e-4, [foot, foot + np.array([side * 0.08, 0.16])], 0.018, (70, 90, 180))


def paddle(rng: np.random.Generator, spec: dict) -> Plant:
    """Plants of great paddle leaves. The shape has: stems [how many, how far apart their feet stand, the
    shortest as a share of the tallest], high (metres to where the leaves leave the stem), girth (a stem's
    width at the foot), swell (a foot this much wider: enset's bulb), leaves (on a grown stem), petiole and
    long and wide (a leaf's stalk, blade length and width), droop, tear, sag (see _paddle_leaf), spread
    (how far from upright the oldest leaves lean), fan (the leaves in one plane, turned this far from facing
    the eye: the traveller's palm and the wild banana; none for a spiral), dead (dead leaves hanging down
    the stem), bunch (a banana bunch on the tallest stem), birds (wild banana flowers on a stem), young
    (offshoots: a fan or spiral of leaves straight off the ground). The kind's settings carry the colours:
    leaf, under, rib, dead, and the stem's skin (Stems) and rings."""
    shape = _shape(spec)
    plant = Plant()
    stems = Stems(plant, rng)
    count, apart, least = shape.get("stems", (1, 0.0, 1.0))
    grown = []
    for k in range(count):
        x = 0.0 if k == 0 else rng.normal(0.0, apart * 0.5)
        depth = 0.0 if k == 0 else rng.normal(0.0, apart * 0.4)
        share = 1.0 if k == 0 else least + (1.0 - least) * rng.uniform(0.0, 1.0) ** 0.8
        lean = shape.get("lean", 0.0) + np.clip(x / max(apart, 1e-3), -1.5, 1.5) * shape.get("splay", 0.04) + rng.normal(0.0, 0.025)
        high = shape["high"] * share * rng.uniform(0.94, 1.06)
        points, s = _course(rng, (x, -0.03, depth), _level(0.0 if lean >= 0 else np.pi), [(0.0, np.pi / 2 - abs(lean)), (high, np.pi / 2 - abs(lean) * 0.6)], step=0.08, wander=0.01)
        t = s / s[-1]
        girth = shape["girth"] * 0.5 * (0.8 + 0.2 * share) * (1.0 - shape.get("taper", 0.25) * t) * (1.0 + shape.get("swell", 0.0) * np.exp(-((t - 0.12) / 0.25) ** 2))
        stem = stems.add(points, s, girth, spec["skin"], ribs=0)
        grown.append((stem, share))
        if spec.get("rings"):
            stem["marks"].append(lambda stem=stem: _rings(stems, stem, spec["rings"]))
        if spec.get("blotch"):
            stem["marks"].append(lambda stem=stem: _blotches(stems, stem, spec["blotch"]))
    stems.paint()
    fan = shape.get("fan")
    for number, (stem, share) in enumerate(grown):
        top = stem["at"][-1]
        scale = 0.6 + 0.4 * share
        leaves = max(int(shape["leaves"] * (0.6 + 0.4 * share)), 3)
        turn = (fan if number == 0 else fan + rng.normal(0.0, 0.8)) if fan is not None else 0.0
        normal = np.array([np.sin(turn), 0.0, np.cos(turn)])
        along = np.array([np.cos(turn), 0.0, -np.sin(turn)])
        for d in range(int(shape.get("dead", 0) * (0.5 + 0.5 * share))):
            _dead_paddle(plant, rng, top - UP * rng.uniform(0.0, 0.3) + _level(rng.uniform(0.0, 6.28)) * stem["r"][-1], (shape["long"] * 0.8 + shape["petiole"]) * scale,
                         shape["wide"] * scale, spec["dead"], float(top[2]) + rng.uniform(-0.3, 0.3))
        _crown_of_paddles(plant, rng, top, leaves, shape, spec, scale, normal if fan is not None else None, along, float(top[2]))
        if shape.get("bunch") and number == 0:
            _banana_bunch(plant, rng, top - UP * 0.1, rng.choice([-1.0, 1.0]), shape["bunch"], float(top[2]) + 0.4)
        for b in range(int(shape.get("birds", 0) * share)):
            side = rng.choice([-1.0, 1.0])
            _bird(plant, rng, top[:2] + np.array([side * 0.1, -rng.uniform(0.0, 0.5)]), side, float(top[2]) + rng.uniform(-0.2, 0.6))
    for k in range(shape.get("young", 0)):   # offshoots: leaves straight off the ground
        x = rng.normal(0.0, apart * 0.6 + 0.5)
        foot = np.array([x, rng.uniform(0.0, 0.1), rng.normal(0.0, 0.5)])
        size = rng.uniform(0.35, 0.65)
        turn = (fan + rng.normal(0.0, 0.7)) if fan is not None else 0.0
        _crown_of_paddles(plant, rng, foot, int(rng.integers(3, 6)), shape, spec, size, np.array([np.sin(turn), 0.0, np.cos(turn)]) if fan is not None else None,
                          np.array([np.cos(turn), 0.0, -np.sin(turn)]), float(foot[2]))
    return plant


def _crown_of_paddles(plant, rng, top, leaves, shape, spec, scale, normal, along, z):
    """The leaves of one stem: in a spiral (banana, enset), or in one flat fan (normal given)."""
    spread = shape.get("spread", 1.6)
    for k in range(leaves):
        age = (k + rng.uniform(0.2, 0.8)) / leaves
        tip_over = 0.12 + spread * age ** 0.9
        if normal is not None:
            side = 1.0 if k % 2 else -1.0
            way = UP * np.cos(tip_over) + along * side * np.sin(tip_over)
            way = way + normal * rng.normal(0.0, 0.08)
        else:
            way = UP * np.cos(tip_over) + _level(k * 2.39996 + rng.normal(0.0, 0.2)) * np.sin(tip_over)
        long = shape["long"] * scale * rng.uniform(0.85, 1.1) * (0.75 if age < 0.15 else 1.0)
        _paddle_leaf(plant, rng, top - UP * age * shape.get("drop", 0.25) * scale, way, shape["petiole"] * scale * rng.uniform(0.85, 1.15), long, shape["wide"] * scale * rng.uniform(0.85, 1.1),
                     spec["leaf"], spec["under"], spec["rib"], droop=shape.get("droop", 1.0) * (0.4 + 0.9 * age) * rng.uniform(0.8, 1.2),
                     tear=float(np.clip(shape.get("tear", 0.5) * (0.4 + 0.9 * age) + rng.normal(0.0, 0.1), 0.0, 1.0)), sag=shape.get("sag", 0.35), plane=normal,
                     z_bias=z - float(top[2]) + (np.cos(tip_over) * 0.1 if normal is not None else 0.0), rib_wide=shape.get("rib_wide", 0.03) * scale,
                     stalk_wide=shape.get("stalk_wide", 0.05) * scale)


def _rings(stems: Stems, stem, ring) -> None:
    """Leaf-scar rings round a woody stem: [metres apart, colours]."""
    apart, colours = ring
    s = stem["s"]
    y = apart * stems.rng.uniform(0.3, 1.0)
    while y < s[-1] * 0.98:
        n = int(np.searchsorted(s, y))
        points, zs = [], []
        for angle in np.linspace(-1.5, 1.5, 9):
            place, z, out = stems.on(stem, n, angle, 1.0)
            points.append(place)
            zs.append(z)
        stems.plant.line(max(zs) + 0.003, points, apart * 0.12, _tone(colours, 0.35) * stems.rng.normal(1.0, 0.05))
        y += apart * stems.rng.uniform(0.7, 1.3)


def _blotches(stems: Stems, stem, colours) -> None:
    """The dark brown blotches and old sheath edges on a banana's false stem."""
    rng = stems.rng
    s = stem["s"]
    for k in range(int(s[-1] * 30)):
        n = int(rng.integers(0, len(s) - 1))
        place, z, out = stems.on(stem, n, rng.uniform(-1.2, 1.2), 0.98)
        stems.plant.disc(z + 0.003, place, stem["r"][n] * rng.uniform(0.1, 0.25), _tone(colours, _light(out)), sides=7, squash=rng.uniform(1.2, 2.5))


# ---- welwitschia ----

def welwitschia(rng: np.random.Generator, spec: dict) -> Plant:
    """Welwitschia mirabilis: a low woody stem like a cracked dark crater, from whose rim grow just two
    leaves, all its life, split by wind and age into dozens of ribbons that sprawl out to both sides in a
    tangled heap, curling and crossing, grey-green where they leave the stem and bleached brown to grey at
    their dead frayed ends. shape: across (the stem), high (its rim above the ground), reach (how far the
    ribbons run out each way), heap (how high they pile by the stem), ribbons (on each side), split (how
    many ways the leaf has split), cones (a female plant's cone clusters on the rim)."""
    shape = _shape(spec)
    plant = Plant()
    across = shape["across"] * rng.uniform(0.9, 1.1)
    high = shape["high"] * rng.uniform(0.9, 1.1)
    reach = shape["reach"] * rng.uniform(0.9, 1.1)
    heap = shape["heap"]
    wood_colours = spec["wood"]
    # the stem: a low woody table, its sides cracked and furrowed, its top dished between the two leaf grooves
    r = across * 0.5
    sides = 14
    outline = []
    for k in range(sides + 1):
        u = k / sides
        x = -r + 2.0 * r * u
        y = high * (0.75 + 0.25 * np.sin(np.pi * u) ** 0.3) * (1.0 - 0.18 * np.sin(np.pi * u) ** 6) + rng.normal(0.0, high * 0.04)
        outline.append((x * (1.0 + 0.06 * rng.normal()), y))
    body = [(-r * 1.08, -0.02)] + outline + [(r * 1.08, -0.02)]
    plant.polygon(-0.05, body, _tone(wood_colours, 0.3))
    for k in range(int(across * 40)):   # cracks and the lit and shaded faces of the furrowed wood
        x = rng.uniform(-r, r)
        top = np.interp(x, [p[0] for p in outline], [p[1] for p in outline])
        lit = float(np.clip(0.4 - 0.35 * x / r * np.sign(-SUN[0]) * -1.0 + rng.normal(0.0, 0.12), 0.0, 1.0))
        y0 = rng.uniform(0.0, top * 0.8)
        plant.line(-0.049 + 1e-6 * k, [(x, y0), (x + rng.normal(0.0, 0.02), min(y0 + rng.uniform(0.05, 0.2) * high / 0.5, top))], rng.uniform(0.01, 0.03), _tone(wood_colours, lit))
    plant.line(-0.048, [(p[0], p[1]) for p in outline], 0.03, _tone(wood_colours, 0.65))   # the worn rim
    # the two leaves, shredded: ribbons from each end of the rim
    live, dead = spec["leaf"], spec["dead"]
    for side in (-1.0, 1.0):
        count = shape["ribbons"]
        for k in range(count):
            # each ribbon sprawls off its leaf's side of the stem at its own angle round toward or away from
            # the eye, so seen side on they cross and overlap in a tangle rather than fanning in a tent
            turn = rng.normal(0.0, 0.75)
            long = reach * rng.uniform(0.4, 1.05)
            wide = rng.uniform(0.05, 0.15) * shape.get("wide", 1.0)
            n = 44
            d = np.linspace(0.0, long, n)
            phase, freq = rng.uniform(0.0, 6.28), rng.uniform(3.0, 7.0) / max(reach, 0.5)
            wiggle = np.cumsum(rng.normal(0.0, 0.09, n)) * (d / long)   # it wanders from side to side as it goes
            way = turn + wiggle
            steps = np.diff(d, prepend=0.0)
            x = side * (r * rng.uniform(0.3, 0.9) + np.cumsum(np.cos(way) * steps))
            z = side * np.cumsum(np.sin(way) * steps)
            # low by the ground, humped where it buckles over itself, its frayed end often curled up
            lift = high * 0.7 * np.exp(-d / (reach * 0.08)) + heap * 0.35 * rng.uniform(0.3, 1.0) * np.exp(-d / (reach * 0.35))
            hump = heap * rng.uniform(0.2, 0.75) * np.abs(np.sin(freq * d + phase)) ** 1.2 * (1.0 - 0.7 * d / long)
            tip = heap * rng.uniform(0.0, 0.35) * np.clip((d / long - 0.65) / 0.35, 0.0, 1.0) ** 2 if rng.uniform() < 0.4 else 0.0
            y = np.maximum(lift + hump + tip, 0.015 + wide * 0.25)
            for m in range(n - 1):
                f = d[m] / long
                age = np.clip(f * 1.5 - 0.2 + rng.normal(0.0, 0.05), 0.0, 1.0)
                lit = float(np.clip(0.45 + 0.4 * np.sin(freq * d[m] + phase + 1.0) - 0.15 * z[m] / max(reach, 0.5), 0.05, 1.0))
                colour = _tone(live, lit) * (1.0 - age) + _tone(dead, lit) * age
                plant.line(float(-z[m]) * 0.3 + 1e-6 * (k * n + m), [(x[m], y[m]), (x[m + 1], y[m + 1])], wide * (1.0 - 0.4 * f), colour)
    cones = shape.get("cones", 0)
    for c in range(cones):   # a cluster of cones on short forked stalks at the rim
        x = rng.uniform(-r * 0.8, r * 0.8)
        base = np.array([x, high * 0.9])
        for k in range(int(rng.integers(4, 9))):
            tip = base + np.array([rng.normal(0.0, 0.05), rng.uniform(0.05, 0.14)])
            plant.line(0.5 + 1e-4 * k, [base, tip], 0.008, (120, 110, 70))
            plant.disc(0.5 + 1e-4 * k + 5e-5, tip, rng.uniform(0.022, 0.03), _tone(spec["cone"], rng.uniform(0.3, 0.9)), sides=8, squash=1.5)
    return plant


# ---- Madagascar's spiny forest: Didierea and Alluaudia ----

def wands(rng: np.random.Generator, spec: dict) -> Plant:
    """Didierea and Alluaudia: tall grey-green wands rising from one foot, thick and almost unbranched, armed
    all over with grey spines, with small leaves in rows between them that come with the rains. shape: high,
    wands (how many), thick (a wand's half-width at its foot), splay (how far the outer wands lean out
    before they turn up: the octopus of Didierea), branch (chance a wand forks near its top), leafy (0 bare
    to 1 in full leaf)."""
    shape = _shape(spec)
    plant = Plant()
    stems = Stems(plant, rng)
    high = shape["high"] * rng.uniform(0.94, 1.06)
    count = shape["wands"]
    wand_list = []
    for k in range(count):
        heading = _level(k * 2.39996 + rng.uniform(0.0, 6.28))
        out = shape.get("splay", 0.3) * np.sqrt((k + 0.5) / count) * rng.uniform(0.6, 1.2)
        long = high * rng.uniform(0.6, 1.0) * (1.0 if k else 1.05)
        points, s = _course(rng, heading * rng.uniform(0.0, 0.15) + np.array([0.0, -0.03, 0.0]), heading,
                            [(0.0, np.pi / 2 - out * 1.6), (long * 0.3, np.pi / 2 - out), (long * 0.7, np.pi / 2 - out * 0.3)], step=0.08, wander=shape.get("wander", 0.07))
        thick = shape["thick"] * rng.uniform(0.75, 1.1) * (1.0 - 0.6 * s / s[-1])
        wand_list.append(stems.add(points, s, thick, spec["skin"], ribs=0, spines=spec["spines"]))
        if rng.uniform() < shape.get("branch", 0.0):
            n = int(len(s) * rng.uniform(0.5, 0.8))
            side = _level(rng.uniform(0.0, 6.28))
            twig, twig_s = _course(rng, points[n], side, [(0.0, rng.uniform(0.6, 1.0)), (long * rng.uniform(0.2, 0.4), np.pi / 2 - 0.1)], step=0.08, wander=0.03)
            wand_list.append(stems.add(twig, twig_s, thick[n] * 0.7 * (1.0 - 0.6 * twig_s / twig_s[-1]), spec["skin"], ribs=0, spines=spec["spines"]))
    stems.paint()
    leafy = shape.get("leafy", 0.0)
    if leafy:
        leaf = spec["leaf"]
        for stem in wand_list:
            s = stem["s"]
            for k in range(int(s[-1] * 550 * leafy)):
                n = int(rng.integers(0, len(s)))
                angle = rng.uniform(-1.7, 1.7)
                place, z, out = stems.on(stem, n, angle, 1.0)
                size = spec.get("leaf_size", 0.03) * rng.uniform(0.7, 1.2)
                aim = out[:2] + np.array([0.0, rng.uniform(-0.2, 0.6)])
                aim = aim / max(np.hypot(*aim), 1e-6)
                lit = _light(out) * rng.uniform(0.85, 1.1)
                end = place + aim * size * (0.4 + 0.8 * abs(np.sin(angle)))
                if spec.get("round"):
                    plant.disc(z + 0.006 + 1e-6 * k, (place + end) * 0.5, size * 0.45, _tone(leaf, lit), sides=6)
                else:
                    plant.line(z + 0.006 + 1e-6 * k, [place, end], size * 0.3, _tone(leaf, lit))
    return plant


# ---- the candelabra euphorbia ----

def euphorbia(rng: np.random.Generator, spec: dict) -> Plant:
    """A candelabra tree (Euphorbia candelabrum, E. ingens): a short thick grey trunk, then a dense rounded
    head, like a broccoli's, of hundreds of jointed, four-angled green branches. Each branch grows in short
    segments pinched where they join, turning up a little more at every joint and forking now and then, and
    stops where it reaches the dome of the head: so the outer branches end low and the middle ones high and
    the head is round, lumpy with the branch ends. shape: trunk (metres to the head), radius (the trunk's
    half-width), wide and deep (the head's half-width and its height above the trunk, metres), arms (how
    many leave the top of the trunk), thick (a branch's half-width), joint (a segment's length, metres),
    fork (the chance a joint forks), lean."""
    shape = _shape(spec)
    plant = Plant()
    stems = Stems(plant, rng)
    skin, spines = spec["skin"], spec["spines"]
    trunk_high = shape["trunk"] * rng.uniform(0.94, 1.06)
    radius = shape["radius"] * rng.uniform(0.93, 1.07)
    lean = shape.get("lean", 0.0) + rng.normal(0.0, 0.015)
    points, s = _course(rng, (0.0, -0.03, 0.0), _level(0.0), [(0.0, np.pi / 2 - lean), (trunk_high, np.pi / 2 - lean * 0.5)], step=0.06, wander=0.01)
    stems.add(points, s, _girth(s, radius, cap=0.0, foot=1.12, top=0.85), skin, 4, 0.2, None, (trunk_high * 1.1, spec["bark"], 0.5), groove=1.0)
    top = points[-1]
    wide, deep = shape["wide"] * rng.uniform(0.92, 1.08), shape["deep"] * rng.uniform(0.92, 1.08)
    centre = top + np.array([0.0, deep * 0.12, 0.0])
    thick, joint, fork = shape["thick"], shape["joint"], shape.get("fork", 0.3)
    budget = [shape.get("most", 420)]

    def inside(at):
        d = (at - centre) / np.array([wide, deep, wide])
        return float(np.dot(d, d)) < 1.0 and at[1] > top[1] - deep * 0.05

    def grow(start, heading, pitch, r, depth):
        at, here = np.asarray(start, np.float64), pitch
        while budget[0] > 0:
            budget[0] -= 1
            turn = min(here + rng.uniform(0.14, 0.36), np.pi / 2 - 0.02)
            long = joint * rng.uniform(0.75, 1.25)
            seg, seg_s = _course(rng, at, heading, [(0.0, here), (long, turn)], step=max(r * 0.5, 0.03), wander=0.02)
            last = not inside(seg[-1] + (seg[-1] - at) * 0.5)
            girth = _girth(seg_s, r, cap=1.0 if last else 0.0, top=0.96, neck=0.32)
            stems.add(seg, seg_s, girth, skin, 4, 0.42, spines, groove=1.15)
            at, here = seg[-1], turn
            if last:
                return
            if rng.uniform() < fork and depth < 6:
                side = _level(np.arctan2(heading[2], heading[0]) + rng.choice([-1.0, 1.0]) * rng.uniform(0.4, 1.1))
                grow(at, side, rng.uniform(0.2, 0.7), r * rng.uniform(0.9, 1.0), depth + 1)

    count = shape["arms"]
    for k in range(count):
        heading = _level(k * 2.39996 + rng.uniform(0.0, 0.5))
        start = top + heading * radius * 0.3 + np.array([0.0, -rng.uniform(0.0, 0.25), 0.0])
        grow(start, heading, rng.uniform(-0.4, 0.6) if k else 1.4, thick * rng.uniform(0.95, 1.15), 0)
    stems.paint()
    return plant


KINDS = {
    # date palm (Phoenix dactylifera) gone wild at an oasis: a rough trunk clad in the stubs of old leaf bases,
    # a great round head of stiff grey-green fronds whose leaflets stand up in a V, a skirt of dead fronds
    # nobody has cut, suckers crowding its foot, and in autumn orange bunches of dates hanging under the crown
    "date_palm": ("af_succ_palm", "T", 5, na.each(_plain, dict(girth=0.5, taper=0.88, bark=DATE_TRUNK, rings=0.0, lean_by=0.04, wave=0.03, boots=1.0, boot_colours=DATE_BOOT,
                                                            crown={"kind": "feather", "fronds": 56, "long": 5.4, "spread": 2.7, "fall": 0.8, "droop": 0.75, "colours": DATE, "pairs": 56,
                                                                   "leaflet": 0.5, "hang": 0.08, "wide": 0.03, "ruffle": 0.7, "rib": (176, 168, 116), "skirt": [8, na.FROND_DEAD]}),
        dict(trunk=17, bunches=[6, 1.3, DATE_FRUIT, 0.04], suckers=[4, 1.2]),
        dict(trunk=22, lean=0.08, rise=0.6, suckers=[2, 0.4]),
        dict(trunk=14, clump=[3, 1.6, 0.5], splay=0.2, bunches=[5, 1.3, DATE_FRUIT, 0.04], suckers=[5, 2.0]),
        dict(trunk=24, clump=[2, 2.2, 0.7], splay=0.12, suckers=[2, 0.8]),
        dict(trunk=7, suckers=[6, 1.5], bunches=[4, 0.9, DATE_FRUIT, 0.04]))),
    # oil palm (Elaeis guineensis) left to grow in a village fallow: a stout trunk studded to the crown with the
    # cut stubs of old frond bases (ferns in them), a big arching head of dark fronds whose leaflets stick out
    # every way, and fat bunches of black-red fruit wedged in among the frond bases
    "oil_palm": ("af_succ_palm", "T", 4, na.each(_plain, dict(girth=0.6, taper=0.95, bark=OIL_BOOT, rings=0.0, lean_by=0.04, wave=0.03, boots=1.0, boot_colours=OIL_BOOT,
                                                           bunches=[6, 0.7, OIL_FRUIT, 0.05],
                                                           crown={"kind": "feather", "fronds": 34, "long": 6.8, "spread": 2.6, "fall": 0.75, "droop": 1.4, "colours": OIL, "pairs": 70,
                                                                  "leaflet": 0.85, "hang": 0.3, "wide": 0.04, "ruffle": 0.9, "rib": (110, 120, 60), "skirt": [4, na.FROND_DEAD]}),
        dict(trunk=15),
        dict(trunk=19, lean=0.06, boots=0.6),
        dict(trunk=9, girth=0.7),
        dict(trunk=17, lean=-0.1, rise=0.7, boots=0.5))),
    # wild date palm (Phoenix reclinata): a clump of slim stems leaning out and curving up, each with a head of
    # arching glossy fronds; on the Natal coast and along rivers
    "wild_date_palm": ("af_succ_palm", "W", 4, na.each(_plain, dict(girth=0.22, taper=0.85, bark=RECLINATA_TRUNK, rings=0.0, lean_by=0.1, wave=0.06, rise=0.5, boots=0.6, boot_colours=DATE_BOOT,
                                                                 crown={"kind": "feather", "fronds": 20, "long": 3.2, "spread": 2.3, "fall": 0.8, "droop": 1.0, "colours": RECLINATA, "pairs": 40,
                                                                        "leaflet": 0.4, "hang": 0.35, "wide": 0.025, "ruffle": 0.45, "rib": (150, 150, 80), "skirt": [3, na.FROND_DEAD]}),
        dict(trunk=6.5, clump=[6, 1.6, 0.35], splay=0.35, suckers=[3, 0.5]),
        dict(trunk=7.5, clump=[9, 2.2, 0.2], splay=0.4, bunches=[2, 0.7, RECLINATA_FRUIT, 0.018]),
        dict(trunk=4.5, clump=[4, 1.0, 0.4], splay=0.3),
        dict(trunk=8.0, clump=[7, 2.0, 0.3], splay=0.45, lean_by=0.14))),
}

DOUM_BARK = {"colours": [(56, 52, 46), (112, 106, 96), (166, 160, 146)], "vary": 0.05}
DOUM = [(40, 60, 52), (100, 128, 108), (166, 188, 160)]
QUIVER_BARK = {"colours": [(92, 88, 76), (162, 156, 138), (210, 204, 184)], "vary": 0.012}
QUIVER_TRUNK = {"colours": [(92, 78, 56), (166, 146, 110), (214, 196, 160)], "vary": 0.02}   # the branches: chalky pale grey
QUIVER_PLATES = [(96, 74, 46), (168, 140, 98), (220, 198, 152)]
QUIVER_MID = {"colours": [(98, 90, 74), (168, 158, 134), (216, 208, 184)], "vary": 0.015}                                          # the trunk: golden-brown plates with dark edges
QUIVER_LEAF = [(62, 82, 76), (128, 150, 136), (192, 208, 190)]
DRAGON_BARK = {"colours": [(58, 58, 54), (116, 114, 106), (170, 168, 156)], "vary": 0.012}
DRAGON_LEAF = [(30, 56, 46), (76, 116, 90), (146, 176, 140)]
GROUNDSEL_BARK = {"colours": [(50, 44, 36), (96, 86, 72), (142, 130, 110)], "vary": 0.05}
GROUNDSEL_LEAF = [(40, 58, 30), (92, 120, 58), (160, 180, 104)]
GROUNDSEL_DEAD = [(62, 54, 44), (122, 110, 92), (176, 166, 146)]
ALOE_BARK = {"colours": [(52, 44, 36), (100, 88, 72), (148, 134, 112)], "vary": 0.05}
ALOE_LEAF = [(52, 66, 50), (112, 128, 96), (172, 180, 142)]     # dull grey-green, flushed red in the dry season
ALOE_RED_LEAF = [(70, 56, 44), (138, 116, 88), (190, 168, 128)]
ALOE_DEAD = [(56, 44, 34), (110, 92, 72), (160, 140, 112)]
ALOE_FLOWER = [(150, 50, 20), (226, 96, 32), (250, 156, 60)]
ALOE_BUD = [(130, 26, 18), (196, 52, 30), (232, 92, 56)]
QUIVER_FLOWER = [(160, 130, 20), (232, 200, 50), (252, 234, 110)]
LOBELIA_LEAF = [(52, 70, 60), (112, 136, 118), (176, 196, 176)]      # rhynchopetalum: grey-green, pale midribs
DECKENII_LEAF = [(30, 58, 30), (72, 118, 56), (142, 180, 96)]        # deckenii: a bright cabbage green
LOBELIA_DEAD = [(46, 40, 34), (94, 84, 70), (146, 134, 114)]
LOBELIA_SPIKE = [(48, 64, 66), (108, 128, 126), (176, 190, 184)]     # hairy grey bracts, the blue flowers peeping out
DECKENII_SPIKE = [(34, 60, 48), (82, 120, 96), (150, 180, 150)]
LOBELIA_SPIKE_DEAD = [(26, 22, 20), (64, 54, 46), (112, 100, 86)]

DOUMS = [
    {"trunk": 4.5, "thick": 0.2, "forks": 2, "long": 3.4, "lift": (0.75, 1.0), "curl": 0.4, "taper": 0.88, "end": 0.92, "flare": 0.2, "flat": 0.5},
    {"trunk": 6.0, "thick": 0.22, "forks": 1, "long": 4.2, "lift": (0.8, 1.05), "curl": 0.4, "taper": 0.88, "end": 0.92, "flare": 0.2, "flat": 0.4},
    {"trunk": 3.5, "thick": 0.2, "forks": 2, "split": (2, 3), "long": 3.2, "lift": (0.7, 1.0), "curl": 0.4, "taper": 0.86, "end": 0.92, "flare": 0.2, "lean": 0.05, "flat": 0.6},
    {"trunk": 9.0, "thick": 0.19, "forks": 0, "end": 0.9, "flare": 0.2, "lean": -0.04},
    {"trunk": 4.0, "thick": 0.21, "forks": 3, "long": 2.8, "lift": (0.75, 1.05), "curl": 0.4, "taper": 0.88, "end": 0.93, "flare": 0.2, "shorten": 0.85, "flat": 0.6},
]
QUIVERS = [
    {"trunk": 2.2, "thick": 0.38, "forks": 5, "long": 0.95, "lift": (0.6, 1.05), "curl": 0.35, "taper": 0.84, "end": 0.74, "flare": 0.35, "shorten": 0.88},
    {"trunk": 1.6, "thick": 0.3, "forks": 4, "long": 0.9, "lift": (0.65, 1.1), "curl": 0.35, "taper": 0.84, "end": 0.74, "flare": 0.3,
     "flowers": [0.8, [0.12, 4, 0.22, 0.03, 0.035, QUIVER_FLOWER, QUIVER_FLOWER, 0.14]]},
    {"trunk": 2.8, "thick": 0.42, "forks": 6, "long": 0.85, "lift": (0.55, 1.0), "curl": 0.3, "taper": 0.84, "end": 0.76, "flare": 0.4, "shorten": 0.86},
    {"trunk": 1.2, "thick": 0.18, "forks": 2, "long": 0.7, "lift": (0.8, 1.2), "curl": 0.3, "taper": 0.85, "end": 0.8, "flare": 0.25, "head": 0.85},
    {"trunk": 2.4, "thick": 0.36, "forks": 5, "long": 0.9, "lift": (0.6, 1.05), "curl": 0.35, "taper": 0.84, "end": 0.74, "flare": 0.35, "lean": 0.06,
     "flowers": [0.7, [0.12, 4, 0.22, 0.03, 0.035, QUIVER_FLOWER, QUIVER_FLOWER, 0.14]]},
]
DRAGONS = [
    {"trunk": 3.5, "thick": 0.5, "forks": 4, "split": (2, 3), "long": 1.9, "lift": (0.35, 0.8), "curl": 0.6, "taper": 0.74, "end": 0.88, "flare": 0.35, "shorten": 0.82, "flat": 0.8},
    {"trunk": 4.0, "thick": 0.65, "forks": 4, "split": (2, 4), "long": 2.0, "lift": (0.3, 0.75), "curl": 0.6, "taper": 0.72, "end": 0.88, "flare": 0.45, "shorten": 0.8},
    {"trunk": 3.0, "thick": 0.28, "forks": 2, "split": (3, 4), "long": 1.5, "lift": (0.5, 0.95), "curl": 0.55, "taper": 0.74, "end": 0.88, "flare": 0.3},
    {"trunk": 2.8, "thick": 0.55, "forks": 4, "split": (2, 4), "long": 2.0, "lift": (0.3, 0.7), "curl": 0.65, "taper": 0.72, "end": 0.88, "flare": 0.4, "lean": 0.05, "shorten": 0.82},
]
GROUNDSELS = [
    {"trunk": 1.8, "thick": 0.16, "forks": 2, "split": (2, 3), "long": 1.1, "lift": (0.9, 1.25), "curl": 0.4, "taper": 0.9, "end": 0.92, "flare": 0.2, "flat": 0.6},
    {"trunk": 2.6, "thick": 0.2, "forks": 2, "split": (2, 4), "long": 1.2, "lift": (0.85, 1.2), "curl": 0.45, "taper": 0.88, "end": 0.92, "flare": 0.25},
    {"trunk": 1.6, "thick": 0.14, "forks": 0, "flare": 0.2},
    {"trunk": 3.2, "thick": 0.22, "forks": 3, "split": (2, 3), "long": 1.1, "lift": (0.85, 1.2), "curl": 0.45, "taper": 0.88, "end": 0.92, "flare": 0.25, "lean": 0.04},
    {"trunk": 1.4, "thick": 0.17, "forks": 1, "split": (3, 5), "long": 1.6, "lift": (0.75, 1.15), "curl": 0.5, "taper": 0.9, "end": 0.92, "flare": 0.2},
]
TREE_ALOES = [
    {"trunk": 2.0, "thick": 0.12, "flare": 0.2, "flowers": [1.0, [0.35, 6, 0.8, 0.07, 0.07, ALOE_FLOWER, ALOE_BUD, 0.45]]},
    {"trunk": 2.8, "thick": 0.13, "flare": 0.2, "lean": 0.05},
    {"trunk": 1.2, "thick": 0.11, "flare": 0.2, "head": 0.9, "flowers": [1.0, [0.3, 4, 0.7, 0.07, 0.07, ALOE_FLOWER, ALOE_BUD, 0.35]], "over": {"colours": ALOE_RED_LEAF}},
    {"trunk": 3.2, "thick": 0.14, "flare": 0.25, "flowers": [1.0, [0.4, 8, 0.7, 0.065, 0.065, ALOE_FLOWER, ALOE_BUD, 0.55]]},
    {"trunk": 2.2, "thick": 0.12, "flare": 0.2, "lean": -0.06, "thatch": 0.5},
]
LOBELIAS = [
    {"trunk": 0.5, "thick": 0.12, "flare": 0.1, "spike": 3.4, "spike_r": 0.13},
    {"trunk": 0.9, "thick": 0.13, "flare": 0.1},
    {"trunk": 0.7, "thick": 0.12, "flare": 0.1, "spike": 3.0, "spike_r": 0.11, "dead": 1},
    {"trunk": 0.8, "thick": 0.11, "flare": 0.1, "spike": 2.4, "spike_r": 0.16,
     "over": {"across": 0.85, "open": 0.95, "narrow": 0.26, "point": 0.0, "colours": DECKENII_LEAF, "spike": DECKENII_SPIKE, "leaves": 70}},
    {"trunk": 1.4, "thick": 0.13, "flare": 0.1, "head": 1.1,
     "over": {"across": 0.8, "open": 1.0, "narrow": 0.26, "point": 0.0, "colours": DECKENII_LEAF, "leaves": 70}},
]

KINDS.update({
    # doum palm (Hyphaene thebaica): the palm that branches: a grey trunk forking once, twice or three times into
    # heads of stiff grey-green fans, dead fans hanging under each; the one unforked picture is a young tree
    "doum_palm": ("af_succ_forked", "T", 5, {"shapes": DOUMS, "bark": DOUM_BARK, "plates": [[(46, 42, 36), (100, 94, 84), (150, 144, 130)], 0.05, 9, 0.35],
                                              "head": {"kind": "fan", "crown": {"kind": "fan", "fronds": 18, "long": 1.8, "spread": 2.3, "fall": 0.8, "droop": 0.35, "colours": DOUM,
                                                                                "skirt": [5, na.FROND_DEAD], "heart": 3, "stalk": 0.45, "ribs": 15, "open": 2.0}}}),
    # quiver tree (Aloidendron dichotomum): a fat golden trunk in sharp-edged plates, forking again and again
    # into chalky pale branches, every tip a small rosette of grey-green leaves; canary-yellow spikes in winter
    "quiver_tree": ("af_succ_forked", "T", 5, {"shapes": QUIVERS, "bark": QUIVER_BARK, "trunk_bark": QUIVER_TRUNK, "mid_bark": QUIVER_MID, "trunk_levels": 1,
                                                "plates": [QUIVER_PLATES, 0.045, 2, 0.4],
                                                "head": {"kind": "aloe", "across": 0.8, "leaves": 26, "colours": QUIVER_LEAF, "dead": ALOE_DEAD, "open": 1.5, "dying": 0.85, "wide": 0.2, "sag": 0.1}}),
    # dragon tree (Dracaena draco, and D. ombet / D. schizantha of the Horn): a stout silver-grey trunk
    # branching into a dense umbrella of fat limbs, each ending in a tuft of stiff blue-green swords
    "dragon_tree": ("af_succ_forked", "W", 4, {"shapes": DRAGONS, "bark": DRAGON_BARK,
                                                "head": {"kind": "sword", "leaves": 110, "long": 0.6, "wide": 0.04, "colours": DRAGON_LEAF, "dead": ALOE_DEAD, "spread": 1.85}}),
    # giant groundsel (Dendrosenecio): a trunk and fat branches wrapped in a thick skirt of dead grey leaves,
    # each branch ending in a huge cabbage of yellow-green leaves
    "giant_groundsel": ("af_succ_forked", "T", 5, {"shapes": GROUNDSELS, "bark": GROUNDSEL_BARK, "thatch": [GROUNDSEL_DEAD, 0.24, 6.0, 9],
                                                    "head": {"kind": "cabbage", "across": 1.25, "leaves": 150, "colours": GROUNDSEL_LEAF, "dead": GROUNDSEL_DEAD, "open": 1.45, "narrow": 0.4, "collar": 0.24}}),
    # tree aloe (Aloe ferox, A. marlothii): one stem skirted to the ground in dead leaves under a big rosette of
    # fat spiny grey-green leaves; in winter a candelabrum of orange-red spikes
    "tree_aloe": ("af_succ_forked", "M", 5, {"shapes": TREE_ALOES, "bark": ALOE_BARK, "thatch": [ALOE_DEAD, 0.55, 4.5, 9],
                                              "head": {"kind": "aloe", "across": 1.7, "leaves": 64, "colours": ALOE_LEAF, "dead": ALOE_DEAD, "open": 1.45, "dying": 0.72, "wide": 0.2, "sag": 0.25}}),
    # giant lobelia: L. rhynchopetalum of the Ethiopian moorland, a wide rosette of long grey-green leaves on a
    # short stem shaggy with dead ones, and once in its life a furry spike as tall as a man and more, which
    # stands dead and black after; L. deckenii of Kilimanjaro and Mount Kenya, a tight green cabbage
    "giant_lobelia": ("af_succ_forked", "M", 5, {"shapes": LOBELIAS, "bark": GROUNDSEL_BARK, "thatch": [LOBELIA_DEAD, 0.35, 4.0, 9],
                                                  "head": {"kind": "cabbage", "across": 2.0, "leaves": 150, "colours": LOBELIA_LEAF, "dead": LOBELIA_DEAD, "open": 1.45, "narrow": 0.11, "point": 0.6,
                                                           "collar": 0.2, "spike": LOBELIA_SPIKE, "spike_dead": LOBELIA_SPIKE_DEAD}}),
})

BANANA_SKIN = {"colours": [(46, 48, 30), (96, 100, 62), (146, 148, 100)], "vary": 0.03}
BANANA_LEAF = [(20, 44, 22), (50, 90, 38), (108, 146, 72)]
BANANA_UNDER = [(40, 60, 38), (84, 108, 72), (138, 158, 114)]
BANANA_RIB = [(110, 116, 70), (160, 166, 112), (204, 208, 160)]
BANANA_DEAD = [(70, 52, 34), (128, 100, 66), (178, 152, 110)]
BANANA_BLOTCH = [(34, 26, 20), (70, 54, 40), (110, 90, 66)]
ENSET_SKIN = {"colours": [(52, 60, 34), (110, 120, 70), (172, 176, 120)], "vary": 0.03}
ENSET_LEAF = [(24, 50, 24), (62, 106, 44), (128, 170, 84)]
ENSET_RIB = [(84, 34, 30), (140, 60, 48), (180, 96, 76)]     # the red midrib of the Ethiopian enset
STRELITZIA_SKIN = {"colours": [(64, 62, 56), (122, 118, 108), (176, 172, 160)], "vary": 0.02}
STRELITZIA_LEAF = [(36, 58, 44), (88, 120, 94), (158, 184, 156)]   # grey-green, with a bloom
STRELITZIA_UNDER = [(60, 80, 70), (124, 146, 130), (186, 200, 186)]
STRELITZIA_RIB = [(120, 126, 92), (176, 180, 140), (214, 216, 186)]
RAVENALA_SKIN = {"colours": [(70, 70, 64), (134, 132, 122), (190, 188, 176)], "vary": 0.02}
RAVENALA_LEAF = [(26, 58, 30), (70, 118, 58), (140, 182, 106)]
RAVENALA_RIB = [(126, 136, 96), (180, 188, 140), (220, 224, 184)]
TRUNK_RING = [(40, 38, 34), (80, 76, 68), (120, 116, 106)]

BANANAS = [
    {"stems": (4, 1.0, 0.45), "high": 2.6, "girth": 0.26, "leaves": 9, "petiole": 0.5, "long": 2.2, "wide": 0.55, "droop": 1.2, "tear": 0.6, "spread": 1.5, "dead": 3, "bunch": 1.3, "young": 2},
    {"stems": (6, 1.4, 0.3), "high": 3.4, "girth": 0.3, "leaves": 10, "petiole": 0.55, "long": 2.6, "wide": 0.6, "droop": 1.3, "tear": 0.75, "spread": 1.6, "dead": 4, "young": 3},
    {"stems": (2, 0.6, 0.5), "high": 1.8, "girth": 0.22, "leaves": 8, "petiole": 0.45, "long": 1.9, "wide": 0.5, "droop": 1.1, "tear": 0.4, "spread": 1.4, "dead": 2, "young": 1},
    {"stems": (5, 1.2, 0.35), "high": 3.0, "girth": 0.28, "leaves": 9, "petiole": 0.5, "long": 2.4, "wide": 0.58, "droop": 1.25, "tear": 0.85, "spread": 1.6, "dead": 4, "bunch": 1.4, "young": 2},
]
ENSETS = [
    {"high": 2.6, "girth": 0.7, "swell": 0.5, "taper": 0.5, "leaves": 14, "petiole": 0.6, "long": 4.2, "wide": 0.9, "droop": 0.9, "tear": 0.25, "spread": 0.9, "sag": 0.25, "dead": 2, "rib_wide": 0.04, "stalk_wide": 0.12, "drop": 0.4},
    {"high": 3.4, "girth": 0.85, "swell": 0.6, "taper": 0.5, "leaves": 16, "petiole": 0.7, "long": 4.8, "wide": 1.0, "droop": 1.0, "tear": 0.35, "spread": 1.0, "sag": 0.25, "dead": 3, "rib_wide": 0.045, "stalk_wide": 0.14, "drop": 0.4},
    {"high": 1.4, "girth": 0.5, "swell": 0.5, "taper": 0.5, "leaves": 11, "petiole": 0.5, "long": 3.0, "wide": 0.7, "droop": 0.8, "tear": 0.2, "spread": 0.85, "sag": 0.25, "dead": 1, "rib_wide": 0.035, "stalk_wide": 0.1, "drop": 0.3},
    {"high": 3.0, "girth": 0.8, "swell": 0.6, "taper": 0.5, "leaves": 15, "petiole": 0.7, "long": 4.5, "wide": 0.95, "droop": 1.2, "tear": 0.5, "spread": 1.1, "sag": 0.3, "dead": 4, "rib_wide": 0.045, "stalk_wide": 0.14, "drop": 0.4, "lean": 0.05},
]
STRELITZIAS = [
    {"stems": (7, 1.6, 0.35), "high": 6.0, "girth": 0.2, "taper": 0.2, "splay": 0.06, "leaves": 14, "petiole": 1.3, "long": 2.2, "wide": 0.72, "droop": 0.9, "tear": 0.8, "stalk_wide": 0.08, "spread": 1.35, "fan": 0.5, "dead": 5, "birds": 3, "young": 6},
    {"stems": (10, 2.2, 0.25), "high": 8.0, "girth": 0.22, "taper": 0.2, "splay": 0.06, "leaves": 14, "petiole": 1.4, "long": 2.4, "wide": 0.75, "droop": 0.9, "tear": 0.85, "stalk_wide": 0.08, "spread": 1.35, "fan": 0.9, "dead": 6, "young": 7},
    {"stems": (5, 1.1, 0.4), "high": 4.5, "girth": 0.17, "taper": 0.2, "splay": 0.06, "leaves": 12, "petiole": 1.2, "long": 2.0, "wide": 0.66, "droop": 0.85, "tear": 0.75, "stalk_wide": 0.07, "spread": 1.3, "fan": 0.3, "dead": 3, "birds": 2, "young": 5},
    {"stems": (8, 2.0, 0.3), "high": 9.5, "girth": 0.24, "taper": 0.2, "splay": 0.05, "leaves": 14, "petiole": 1.5, "long": 2.5, "wide": 0.76, "droop": 0.9, "tear": 0.85, "stalk_wide": 0.08, "spread": 1.35, "fan": 1.2, "dead": 7, "young": 6},
]
RAVENALAS = [
    {"high": 7.0, "girth": 0.36, "taper": 0.15, "leaves": 22, "petiole": 3.0, "long": 2.8, "wide": 0.6, "droop": 0.4, "tear": 0.55, "spread": 1.45, "sag": 0.15, "stalk_wide": 0.13, "fan": 0.15, "dead": 2, "drop": 0.6},
    {"high": 10.0, "girth": 0.4, "taper": 0.15, "leaves": 20, "petiole": 3.2, "long": 3.0, "wide": 0.6, "droop": 0.45, "tear": 0.7, "spread": 1.5, "sag": 0.15, "stalk_wide": 0.13, "fan": 0.55, "dead": 3, "drop": 0.6, "lean": 0.03},
    {"high": 2.5, "girth": 0.34, "taper": 0.1, "leaves": 18, "petiole": 2.6, "long": 2.6, "wide": 0.55, "droop": 0.4, "tear": 0.45, "spread": 1.4, "sag": 0.15, "stalk_wide": 0.13, "fan": 0.0, "dead": 1, "drop": 0.5},
    {"high": 8.5, "girth": 0.38, "taper": 0.15, "leaves": 22, "petiole": 3.0, "long": 2.9, "wide": 0.6, "droop": 0.45, "tear": 0.8, "spread": 1.5, "sag": 0.15, "stalk_wide": 0.13, "fan": 1.1, "dead": 2, "drop": 0.6, "stems": (2, 1.5, 0.5)},
]

KINDS.update({
    # village bananas (Musa): a clump of green false stems blotched brown, great torn paddle leaves arching
    # over, dead ones hanging brown down the stems, and on one a hanging bunch with its purple bell
    "banana": ("af_succ_paddle", "M", 4, {"shapes": BANANAS, "skin": BANANA_SKIN, "blotch": BANANA_BLOTCH, "leaf": BANANA_LEAF, "under": BANANA_UNDER, "rib": BANANA_RIB, "dead": BANANA_DEAD}),
    # enset (Ensete ventricosum): one huge false stem swollen at the foot, and a vase of great upright paddle
    # leaves with red midribs, less torn than a banana's
    "enset": ("af_succ_paddle", "M", 4, {"shapes": ENSETS, "skin": ENSET_SKIN, "leaf": ENSET_LEAF, "under": BANANA_UNDER, "rib": ENSET_RIB, "dead": BANANA_DEAD}),
    # Natal wild banana (Strelitzia nicolai): a clump of grey woody stems, each topped by a flat fan of long-
    # stalked grey-green leaves torn to ribbons, dead leaves hanging, and blue-and-white flowers like birds
    "strelitzia": ("af_succ_paddle", "T", 4, {"shapes": STRELITZIAS, "skin": STRELITZIA_SKIN, "rings": [0.25, TRUNK_RING], "leaf": STRELITZIA_LEAF, "under": STRELITZIA_UNDER,
                                              "rib": STRELITZIA_RIB, "dead": BANANA_DEAD}),
    # traveller's palm (Ravenala madagascariensis): a grey ringed trunk carrying one great flat fan of
    # banana-like leaves on long stalks, torn by the wind; seen face on, at a slant, and young off the ground
    "travellers_palm": ("af_succ_paddle", "T", 4, {"shapes": RAVENALAS, "skin": RAVENALA_SKIN, "rings": [0.3, TRUNK_RING], "leaf": RAVENALA_LEAF, "under": BANANA_UNDER,
                                                   "rib": RAVENALA_RIB, "dead": BANANA_DEAD}),
})

WELWITSCHIA_WOOD = [(26, 22, 18), (62, 52, 42), (112, 98, 80)]
WELWITSCHIA_LEAF = [(34, 52, 34), (78, 104, 64), (140, 160, 108)]
WELWITSCHIA_DEAD = [(70, 54, 40), (132, 108, 80), (190, 170, 136)]   # sun-bleached ends
WELWITSCHIA_CONE = [(96, 40, 30), (168, 84, 60), (214, 140, 110)]
WELWITSCHIAS = [
    {"across": 0.7, "high": 0.35, "reach": 2.0, "heap": 0.5, "ribbons": 34},
    {"across": 1.1, "high": 0.55, "reach": 3.2, "heap": 0.75, "ribbons": 48, "cones": 3},
    {"across": 0.35, "high": 0.15, "reach": 1.1, "heap": 0.3, "ribbons": 16, "wide": 0.8},
    {"across": 1.3, "high": 0.8, "reach": 4.0, "heap": 1.0, "ribbons": 60},
    {"across": 0.9, "high": 0.45, "reach": 2.6, "heap": 0.6, "ribbons": 40, "cones": 4},
]
DIDIEREA_SKIN = {"colours": [(70, 74, 64), (134, 138, 120), (192, 194, 176)], "vary": 0.02}
ALLUAUDIA_SKIN = {"colours": [(82, 80, 72), (152, 150, 138), (210, 208, 196)], "vary": 0.02}
WAND_SPINES = {"every": 0.025, "long": 0.04, "colours": [(80, 78, 70), (206, 204, 194)], "size": 0.0, "fuzz": 2.6, "wide": 0.006, "all_over": 0.6}
WAND_LEAF = [(34, 50, 34), (78, 104, 64), (140, 160, 112)]
DIDIEREAS = [
    {"high": 6.0, "wands": 9, "thick": 0.13, "splay": 0.7, "branch": 0.3, "leafy": 0.7},
    {"high": 4.5, "wands": 7, "thick": 0.12, "splay": 0.8, "branch": 0.15, "leafy": 0.0},
    {"high": 9.0, "wands": 4, "thick": 0.2, "splay": 0.12, "branch": 0.6, "leafy": 0.8},
    {"high": 7.0, "wands": 12, "thick": 0.12, "splay": 0.75, "branch": 0.3, "leafy": 0.5},
    {"high": 10.0, "wands": 5, "thick": 0.2, "splay": 0.14, "branch": 0.7, "leafy": 0.3},
]
EUPHORBIA_SKIN = {"colours": [(24, 46, 28), (62, 98, 52), (124, 156, 90)], "tip": ((110, 150, 80), 0.3)}
EUPHORBIA_SPINES = {"every": 0.03, "long": 0.012, "colours": [(50, 40, 30), (120, 100, 80)], "size": 0.0, "fuzz": 0.8, "wide": 0.004}
EUPHORBIA_BARK = [(58, 54, 46), (110, 104, 92), (160, 154, 138)]
EUPHORBIAS = [
    {"trunk": 2.2, "radius": 0.32, "wide": 3.8, "deep": 4.6, "arms": 26, "thick": 0.12, "joint": 0.55, "fork": 0.38, "most": 520},
    {"trunk": 3.0, "radius": 0.38, "wide": 4.6, "deep": 5.6, "arms": 32, "thick": 0.13, "joint": 0.6, "fork": 0.4, "most": 700},
    {"trunk": 1.2, "radius": 0.22, "wide": 1.7, "deep": 2.1, "arms": 14, "thick": 0.075, "joint": 0.32, "fork": 0.3, "most": 220},
    {"trunk": 2.6, "radius": 0.34, "wide": 4.2, "deep": 4.4, "arms": 28, "thick": 0.12, "joint": 0.58, "fork": 0.38, "most": 600, "lean": 0.04},
]

KINDS.update({
    # welwitschia: a low dark woody crater on the gravel, and its two leaves shredded into a heap of curling
    # ribbons, grey-green at the stem and bleached at the ends; two pictures are female plants with cones
    "welwitschia": ("af_succ_welwitschia", "M", 5, {"shapes": WELWITSCHIAS, "wood": WELWITSCHIA_WOOD, "leaf": WELWITSCHIA_LEAF, "dead": WELWITSCHIA_DEAD, "cone": WELWITSCHIA_CONE}),
    # Didierea madagascariensis (the octopus tree, wands leaning out from the foot) and Alluaudia procera (a
    # few tall grey columns): grey spiny wands, bare in the dry season, sleeved in small green leaves after rain
    "didierea": ("af_succ_wands", "T", 5, {"shapes": DIDIEREAS, "skin": DIDIEREA_SKIN, "spines": WAND_SPINES, "leaf": WAND_LEAF, "leaf_size": 0.07}),
    # candelabra tree (Euphorbia candelabrum, E. ingens): a short grey trunk, then a dense round head, like a
    # broccoli's, of hundreds of jointed, four-angled green branches turning up as they go
    "candelabra_euphorbia": ("af_succ_euphorbia", "W", 4, {"shapes": EUPHORBIAS, "skin": EUPHORBIA_SKIN, "spines": EUPHORBIA_SPINES, "bark": EUPHORBIA_BARK}),
})

PAINTERS = {
    "af_succ_palm": {"grow": palm, "sway": 0.03, "lies": False},
    "af_succ_forked": {"grow": forked, "sway": 0.008, "lies": False},
    "af_succ_paddle": {"grow": paddle, "sway": 0.03, "lies": False},
    "af_succ_welwitschia": {"grow": welwitschia, "sway": 0.0, "lies": False},
    "af_succ_wands": {"grow": wands, "sway": 0.004, "lies": False},
    "af_succ_euphorbia": {"grow": euphorbia, "sway": 0.004, "lies": False},
}
