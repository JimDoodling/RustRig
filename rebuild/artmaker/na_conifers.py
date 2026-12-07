"""The conifers of North America: spruce, fir, pine, hemlock, cedar, redwood, juniper, cypress and larch.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). PAINTERS names any painter of this module's own that the shared ones do not cover:
name -> {"grow": function(rng, spec) giving something with paint(wide, high), "sway": how far its top leans in
a breeze as a share of its height, "lies": True for a thing that lies on the ground and takes its slope}.

A conifer is not grown the way wood.py grows a gum. It has one straight stem from the ground to its tip, and
its boughs leave that stem in tiers, each bough a fan of branchlets: so it is built here as what it is. The
stem is drawn first (its taper, its swollen or fluted foot, its bark), then every bough as a curve leaving it
(drooping, level or reaching up, by how high it sits in the crown), then the foliage as tufts of strokes set
along each bough's fan, lit by how much of the crown stands between each and the sun. What makes one conifer
unlike another is all in the settings: how wide the crown is at each height, how its boughs hang, where on
the bough the foliage sits and how it hangs from it, and the bark.

Settings of the "conifer" painter (metres and degrees):
  height; girth, the stem's width above the swelling of its foot; bole, the share of the height bare of live
  boughs; hold, the share of the girth left where the crown starts; taper, how fast it thins within the
  crown; tip, half its width at the very top; flare [how much wider at the ground, the share of the height
  the swelling dies out over]; flutes, how many buttress ribs stand round the foot; lean, wave, sweep and
  kinks, how far from straight; nod, the metres of leader that droop over (nod_side, which way); snap, the
  share of the height the stem is broken off at; live_top, the share of the height live boughs reach (a dead
  spike stands above); scar [where across the foot, how wide, how tall]: a black fire scar.
  crown: profile, the bough length at each height from the lowest bough (0) to the top (1) as a share of
  the longest; wide, the longest bough as a share of the height; tier, metres between tiers, and closer, how
  much nearer they come toward the top; per, boughs to a tier; whorled, whether boughs leave the stem in
  rings (spruce, fir, pine) or each at its own height; ragged, how unequal the boughs are; gaps, the share
  of boughs missing; least, the shortest bough kept; rise, the bough's angle [low in the crown at the stem,
  low at its tip, high at the stem, high at its tip], and unruly, how far each strays from it; bend, how
  late along the bough it turns from the one to the other; limb, a bough's thickness as a share of its
  length; dead, how many of the lowest boughs are bare, and bare, all of them (a dead tree); flag [which
  way, how strongly]: boughs only to leeward; leader, the metres of the year's shoot at the top.
  stubs [how many, from what share of the height, how long, to what share]: dead limb stubs on the stem.
  leaf: colours; long and wide, a stroke's size (a stroke stands for a spray of needles); count, about how
  many strokes in all; size, a tuft's radius, and flat, how flat it is; inner, the share of the bough next
  the stem that is bare; spread, half the fan's width as a share of the bough's length; sag, how the fan's
  sides fall away (metres down per metre out; less than 0, they lift); hang, the metres its branchlets hang
  below it; habit, which way strokes point (along the branchlet, droop, hang, up, any, or from the tuft's
  middle: out, a ball; weep, falling; plume, brushed upward); cover, how thickly tufts are set; twigs,
  whether each tuft's branchlet is drawn; odd, as in wood.py. sized_for is the height the stroke sizes were
  chosen for: a shorter picture of the kind gets them smaller in proportion.
  bark: colours, and marks [(kind, colours, how many to a square metre, [long], [wide])] where a kind is
  "line" (a furrow or ridge up the stem), "cross" (a crack across it), "plate" or "patch" (a ragged sheet).
  limb_colours, the boughs' bark where it differs; dead_wood, the colours of dead limbs.
  zones [(from, to, bark)]: stretches of the stem (shares of the height) with other bark: a charred foot, a
  silver dead top.
  moss [strands to a metre of bough, how long, colours, how wide]; knees [how many, how far out, how tall].
  each: a list of settings, one for each picture in turn, laid over the kind's own: so a kind's pictures
  are a young tree, an old one, a leaning one, as it says. (Not called `forms`: the art maker reads that
  word as pictures that repeat a form.)

The juniper is grown by wood.py (it is not a one-stemmed tree) with dead silver limbs added here; krummholz
is a mat of strokes with small flagged conifers standing in it. Sizes and habits: the heights are those the
kinds were asked at; form, bark and foliage from Natural Resources Canada's tree factsheets, the US Forest
Service's fire effects pages, the Virginia Tech dendrology cards and university and state extension pages
where one was looked up (black spruce, giant sequoia, western redcedar, western hemlock, bald cypress, Utah juniper,
pinyon), the rest from general knowledge of the trees."""
import numpy as np

import plants
import wood
from paint import Plant
from wood import SKY, SUN

SUN_FLAT = SUN[:2] / np.linalg.norm(SUN[:2])
SILVER_WOOD = {"colours": [(84, 82, 80), (150, 148, 142), (208, 206, 198)],
               "marks": [("line", [(70, 68, 66), (112, 110, 106), (128, 124, 118)], 7.0, (0.3, 1.3), (0.01, 0.024)), ("line", [(214, 212, 204)], 2.5, (0.2, 0.7), (0.01, 0.02)), ("cross", [(96, 94, 90)], 1.0, (0.04, 0.12), (0.01, 0.02))]}
CHARRED = {"colours": [(8, 8, 8), (26, 24, 24), (58, 56, 56)],
           "marks": [("cross", [(4, 4, 4), (70, 68, 68)], 9.0, (0.05, 0.16), (0.012, 0.03)), ("line", [(6, 6, 6), (84, 82, 80)], 5.0, (0.1, 0.5), (0.012, 0.03))]}


# ---- the stem ----

class _Stem:
    """The line of the stem from the ground to its tip, and how thick it is all the way up."""

    def __init__(self, rng, spec, height):
        top = spec.get("snap", 1.0)
        count = max(8, int(110 * top))
        u = np.linspace(0.0, top, count)
        y = u * height
        phase, turns = rng.uniform(0.0, 6.28), rng.uniform(0.7, 1.5)
        x = spec.get("lean", 0.0) * y + spec.get("wave", 0.0) * height * np.sin(u * 6.28 * turns + phase) * u
        x += spec.get("sweep", 0.0) * height * u ** 2
        kinks = spec.get("kinks", 0.0)  # a twisted stem: it sets off a new way a few times on its way up
        if kinks:
            for _ in range(4):
                at = rng.uniform(0.1, 0.9)
                x += np.maximum(u - at, 0.0) * height * rng.normal(0.0, kinks)
        nod = spec.get("nod", 0.0)
        if nod > 0.0:
            side = spec.get("nod_side", 1.0)
            v = np.clip((y - (height - 2.2 * nod)) / (2.2 * nod), 0.0, 1.0)
            x = x + side * nod * 0.95 * v ** 2.2
            y = y - nod * 0.7 * v ** 3
        bole = max(spec["bole"], 0.02)
        hold = spec.get("hold", 0.75)
        r = np.where(u < bole, 1.0 - (1.0 - hold) * u / bole, hold * (np.clip(1.0 - u, 0.0, 1.0) / (1.0 - bole)) ** spec.get("taper", 0.9))
        r = np.maximum(r * spec["girth"] * 0.5, spec.get("tip", 0.012 + 0.0007 * height))
        swell, over = spec.get("flare", (0.35, 0.045))
        r = r * (1.0 + swell * np.exp(-(u * height / (over * height)) ** 1.2))
        self.x, self.y, self.r, self.u = x, y, r, u
        self.height = height

    def at(self, y):
        return np.interp(y, self.y, self.x)

    def radius(self, y):
        return np.interp(y, self.y, self.r)


_BANDS = wood._bands(11)


def _tone(off):
    """How lit the round of a stem is at `off` across it: 1 at its sunny edge, -1 at its far edge."""
    return np.clip(0.5 + 0.62 * (off * 0.75 + np.sqrt(np.clip(1.0 - off ** 2, 0.0, 1.0)) * 0.66) - 0.3, 0.03, 1.0)


def _ramp(colours, lit):
    """The colour at `lit` (0..1) on a dark, middle, sunlit ramp. lit: array (n,) -> (n, 3)."""
    dark, mid, bright = (np.array(colour, np.float64) for colour in colours)
    lit = np.asarray(lit, np.float64)[..., None]
    return np.where(lit < 0.5, dark + (mid - dark) * (lit / 0.5), mid + (bright - mid) * ((lit - 0.5) / 0.5))


def _bark_at(spec, u):
    for low, high, bark in spec.get("zones", ()):
        if low <= u < high:
            return bark
    return spec["bark"]


def _paint_stem(plant, rng, stem, spec, light, shift, z=0.0):
    points = np.stack([stem.x + shift[0], stem.y], axis=1)
    way = np.gradient(points, axis=0)
    for _ in range(3):  # the sides of a fat stem run smooth
        way[1:-1] = (way[:-2] + way[1:-1] + way[2:]) / 3.0
    way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)
    across = np.stack([-way[:, 1], way[:, 0]], axis=1)  # toward the sun's side
    r = stem.r
    for n in range(len(points) - 1):
        bark = _bark_at(spec, stem.u[n])
        dark, mid, bright = (np.array(colour, np.float64) * light[n] + SKY * 0.12 * (1.0 - light[n]) for colour in bark["colours"])
        a, b = points[n], points[n + 1]
        for near, far, tone in _BANDS:
            colour = dark + (mid - dark) * (tone / 0.5) if tone < 0.5 else mid + (bright - mid) * ((tone - 0.5) / 0.5)
            plant.polygon(z, [a + across[n] * r[n] * near, b + across[n + 1] * r[n + 1] * near, b + across[n + 1] * r[n + 1] * far, a + across[n] * r[n] * far], colour)
        length = float(np.hypot(*(b - a)))
        for kind, colours, share, long, wide in bark.get("marks", ()):
            for _ in range(rng.poisson(length * (r[n] + r[n + 1]) * share)):
                t = rng.uniform(0.0, 1.0)
                off = rng.uniform(-0.92, 0.92)
                radius = r[n] + (r[n + 1] - r[n]) * t
                centre = a + (b - a) * t + across[n] * radius * off
                colour = np.array(colours[rng.integers(len(colours))], np.float64) * light[n] * (0.5 + 0.72 * _tone(off))
                thin = np.sqrt(1.0 - off ** 2)  # the stem turns away from the eye toward its edges
                run = rng.uniform(*long)
                broad = max(rng.uniform(*wide) * (0.35 + 0.65 * thin), 0.004)
                if kind == "line":
                    down = min(run * 0.5, max(centre[1] - 0.02, 0.0))
                    plant.line(z + 2e-4, [centre - way[n] * down, centre + way[n] * run * 0.5], broad, colour)
                elif kind == "cross":
                    run = min(run * thin, radius * (1.0 - abs(off)) * 1.6)
                    if centre[1] > broad and run > 0.0:
                        plant.line(z + 3e-4, [centre - across[n] * run * 0.5, centre + across[n] * run * 0.5], broad, colour)
                elif kind == "patch":  # a ragged sheet of bark still clinging, or of wood showing
                    half = min(broad * thin, radius * (1.0 - abs(off)) * 1.1)
                    run = min(run, max(centre[1], 0.0) * 1.9)
                    if half > 0.0 and run > 0.0:
                        turn = np.linspace(0.0, 6.283, 11, endpoint=False)
                        ring = np.stack([np.cos(turn) * half, np.sin(turn) * run * 0.5], axis=1) * rng.uniform(0.6, 1.1, (11, 1))
                        plant.polygon(z + 1e-4, centre + ring[:, :1] * across[n] + ring[:, 1:] * way[n], colour)
                else:  # plate
                    half = min(broad, radius * (1.0 - abs(off)))
                    run = min(run, max(centre[1], 0.0) * 1.9)
                    if half > 0.0 and run > 0.0:
                        plant.disc(z + 1e-4, centre, half, colour, sides=6, squash=run / (2.0 * half), turn=np.arctan2(way[n][0], way[n][1]) + rng.normal(0.0, 0.08))
    for low, high, bark in spec.get("zones", ()):  # where the bark changes, tongues of the one run into the other
        for edge, sign in ((low, -1.0), (high, 1.0)):
            if not 0.02 < edge < stem.u[-1] - 0.02:
                continue
            n = int(np.searchsorted(stem.u, edge))
            for k in range(spec.get("tongues", 7)):
                off = rng.uniform(-0.95, 0.95)
                half = r[n] * rng.uniform(0.1, 0.28) * np.sqrt(1.0 - off ** 2 * 0.8)
                half = min(half, r[n] * (1.0 - abs(off)))
                tall = r[n] * rng.uniform(1.0, 5.0)
                foot = points[n] + across[n] * r[n] * off
                colour = _ramp(bark["colours"], _tone(off)) * light[n]
                plant.polygon(z + 1.5e-4, [foot - across[n] * half - way[n] * sign * 0.02, foot + way[n] * sign * tall, foot + across[n] * half - way[n] * sign * 0.02], colour)
    if spec.get("snap", 1.0) < 1.0:  # a broken top: splinters
        top, wide = points[-1], r[-1]
        bark = _bark_at(spec, stem.u[-1])
        for k in range(spec.get("splinters", 6)):
            off = rng.uniform(-0.95, 0.75)
            foot = top + across[-1] * wide * off
            half = wide * rng.uniform(0.12, 0.3)
            tall = wide * rng.uniform(0.6, 3.2) * (1.0 - 0.4 * abs(off))
            colour = _ramp(bark["colours"], _tone(off) * rng.uniform(0.6, 1.0)) * light[-1]
            plant.polygon(z + 1e-4, [foot - across[-1] * half - way[-1] * wide * 0.3, foot + way[-1] * tall + across[-1] * rng.normal(0.0, half * 0.5), foot + across[-1] * half - way[-1] * wide * 0.3], colour)
    scar = spec.get("scar")  # a fire scar at the foot: [where across the stem, how wide, how tall in metres]
    if scar:
        middle = points[0][0] + r[0] * scar[0]
        half = r[0] * scar[1]
        peak = np.array([stem.at(scar[2]) + shift[0] + stem.radius(scar[2]) * scar[0] * 0.7, scar[2]])
        plant.polygon(z + 6e-4, [(middle - half, 0.0), (middle - half * 0.5, scar[2] * 0.45), peak, (middle + half * 0.45, scar[2] * 0.5), (middle + half, 0.0)], (34, 28, 26))
        plant.polygon(z + 7e-4, [(middle - half * 0.5, 0.0), (middle - half * 0.15, scar[2] * 0.4), peak * [1.0, 0.8] + [(middle - peak[0]) * 0.2, 0.0], (middle + half * 0.5, 0.0)], (10, 9, 9))
    flutes = spec.get("flutes", 0)
    if flutes:
        _flutes(plant, rng, stem, spec, flutes, light[0], shift, z + 5e-4)


def _flutes(plant, rng, stem, spec, count, light, shift, z):
    """Buttress ribs round the foot: each a wedge that widens to the ground, lit on its sunny face and dark
    on the other, with a dark groove between it and the next."""
    swell, over = spec.get("flare", (0.35, 0.045))
    tall = over * stem.height * 1.5
    foot = stem.r[0]
    bark = spec["bark"]["colours"]
    for k in range(count):
        off = -0.98 + 1.96 * (k + rng.uniform(0.25, 0.75)) / count
        reach = tall * rng.uniform(0.6, 1.25)
        half = foot * rng.uniform(0.75, 1.15) / count * 1.3
        out = foot * off * (1.06 + 0.12 * abs(off))
        rows = np.linspace(0.0, 1.0, 9)
        middle = np.array([stem.at(reach * v) + shift[0] + (out * (1.0 - v) ** 1.5 + stem.radius(reach * v) * off * 0.8 * (1.0 - (1.0 - v) ** 1.5)) for v in rows])
        wide = half * ((1.0 - rows) ** 1.7 * 0.9 + 0.1) * (0.4 + 0.6 * np.sqrt(1.0 - off ** 2 * 0.8))
        ys = reach * rows
        tone = _tone(-off)  # off runs from the sunny side (-1) to the far side (+1) here
        sunny = _ramp(bark, min(tone + 0.22, 1.0)) * light
        shaded = _ramp(bark, max(tone - 0.3, 0.0)) * light
        plant.polygon(z, np.concatenate([np.stack([middle - wide, ys], 1), np.stack([middle, ys], 1)[::-1]]), sunny)
        plant.polygon(z, np.concatenate([np.stack([middle, ys], 1), np.stack([middle + wide, ys], 1)[::-1]]), shaded)
        plant.line(z + 1e-4, np.stack([middle + wide, ys], 1)[:7], max(half * 0.1, 0.01), _ramp(bark, 0.0) * 0.7 * light)


def _knees(plant, rng, spec, shift):
    """A swamp cypress's knees: blunt woody cones standing out of the mud round its foot."""
    count, out, tall = spec["knees"]
    bark = spec["bark"]["colours"]
    for _ in range(count):
        x = rng.uniform(0.25, 1.0) * out * rng.choice([-1.0, 1.0])
        z = rng.uniform(-1.0, 1.0)
        high = tall * rng.uniform(0.3, 1.0) ** 1.5 + 0.12
        half = (0.09 + high * 0.16) * rng.uniform(0.8, 1.3)
        lean = rng.normal(0.0, 0.08) * high
        rows = np.linspace(0.0, 1.0, 7)
        wide = half * (1.0 - rows ** 3.0) ** 0.6 * (1.0 + 0.5 * (1.0 - rows) ** 3)
        middle = x + shift[0] + lean * rows
        ys = high * rows
        lit = rng.uniform(0.75, 1.0)
        plant.polygon(z, np.concatenate([np.stack([middle - wide, ys], 1), np.stack([middle + wide, ys], 1)[::-1]]), _ramp(bark, 0.3) * lit)
        plant.polygon(z + 1e-4, np.concatenate([np.stack([middle - wide * 0.92, ys], 1), np.stack([middle + wide * 0.2, ys], 1)[::-1]]), _ramp(bark, 0.66) * lit)
        plant.polygon(z + 2e-4, np.concatenate([np.stack([middle - wide * 0.7, ys], 1)[1:], np.stack([middle - wide * 0.3, ys], 1)[:0:-1]]), _ramp(bark, 0.9) * lit)


# ---- boughs ----

def _profile(crown):
    shape = crown["profile"]
    ts, ws = [p[0] for p in shape], [p[1] for p in shape]
    return lambda t: np.interp(t, ts, ws)


def _curve(length, start, tip, bend, pieces=9):
    """A bough seen from its side: how far out and how far up it is at each of `pieces` places along it. It
    leaves the stem at the angle `start` and has turned to `tip` by its end."""
    s = np.linspace(0.0, 1.0, pieces)
    angle = np.radians(start + (tip - start) * s ** bend)
    step = length / (pieces - 1)
    out = np.concatenate([[0.0], np.cumsum(np.cos(angle[:-1]) * step)])
    up = np.concatenate([[0.0], np.cumsum(np.sin(angle[:-1]) * step)])
    return out, up


def _boughs(rng, spec, stem, height):
    crown = spec.get("crown")
    boughs = []
    top = min(spec.get("live_top", 1.0), spec.get("snap", 1.0)) * height
    base = spec["bole"] * height
    twig = spec.get("twig", 0.008 + 0.0005 * height)
    if crown:
        profile = _profile(crown)
        rise = crown.get("rise", (-10.0, 10.0, 30.0, 40.0))
        ragged = crown.get("ragged", 0.2)
        flag = crown.get("flag")  # the wind's work: [which way boughs survive (+1 right), how strongly]
        y = base
        turn = rng.uniform(0.0, 6.28)
        while y < top:
            t = (y - base) / max(top - base, 1e-6)
            per = crown.get("per", 3.0)
            whorled = crown.get("whorled", True)  # boughs leave the stem in rings; if not, each at its own height
            count = int(per) + (rng.uniform() < per - int(per)) if whorled else 1
            turn += rng.uniform(0.6, 2.2) if whorled else rng.uniform(1.6, 3.2)
            for k in range(count):
                if rng.uniform() < crown.get("gaps", 0.0):
                    continue
                facing = turn + 6.283 * (k + rng.uniform(-0.3, 0.3)) / max(count, 1)
                length = crown["wide"] * height * float(profile(t)) * (1.0 - ragged * rng.uniform(0.0, 1.0) ** 1.4) * (1.0 + 0.3 * ragged * (rng.uniform() < 0.12))
                if flag:
                    length *= float(np.clip(1.0 + flag[1] * np.cos(facing) * flag[0], 0.0, 1.6))
                if length < crown.get("least", 0.05):
                    continue
                at_y = y + rng.uniform(-0.3, 0.3) * crown["tier"]
                dead = crown.get("bare", False) or rng.uniform() < crown.get("dead", 0.0) * (1.0 - t) ** 3
                if dead:
                    length *= rng.uniform(0.3, 0.75)
                start = rise[0] + (rise[2] - rise[0]) * t + rng.normal(0.0, crown.get("unruly", 6.0))
                tip = rise[1] + (rise[3] - rise[1]) * t + rng.normal(0.0, crown.get("unruly", 6.0))
                boughs.append(_bough(stem, at_y, facing, length, start, tip, crown.get("bend", 1.0), max(twig, min(length * crown.get("limb", 0.018), stem.radius(at_y) * 0.55)), twig, dead, t))
            y += crown["tier"] * rng.uniform(0.7, 1.3) / (1.0 if whorled else per) * (1.0 - crown.get("closer", 0.4) * t)
        leader = crown.get("leader", 0.0)  # the year's shoot at the very top, standing straight up
        if leader > 0.0 and spec.get("live_top", 1.0) >= 1.0 and spec.get("snap", 1.0) >= 1.0:
            boughs.append({**_bough(stem, stem.y[-1] - leader * 0.6, 0.0, leader * 1.6, 89.0, 89.0, 1.0, twig, twig, crown.get("bare", False), 1.0), "leader": True})
    stubs = spec.get("stubs")
    if stubs:
        count, low, long = stubs[:3]
        high = stubs[3] if len(stubs) > 3 else spec["bole"]
        for _ in range(count):
            at_y = rng.uniform(low, max(high, low + 0.01)) * height
            if at_y > stem.y[-1] * 0.98:
                continue
            length = long * rng.uniform(0.2, 1.0) ** 1.5
            thick = min(max(twig, length * rng.uniform(0.03, 0.07)), stem.radius(at_y) * 0.5)
            start = rng.uniform(-35.0, 30.0)
            boughs.append(_bough(stem, at_y, rng.uniform(0.0, 6.283), length, start, start + rng.normal(0.0, 14.0), 1.0, thick, twig * 0.8, True, 0.0, blunt=rng.uniform(0.3, 0.8)))
    return boughs


def _bough(stem, y, facing, length, start, tip, bend, thick, twig, dead, t, blunt=0.0):
    out, up = _curve(length, start, tip, bend)
    way = np.array([np.cos(facing), 0.0, np.sin(facing)])
    foot = np.array([stem.at(y), y, 0.0]) + way * stem.radius(y) * 0.85
    points = foot + way * out[:, None] + np.array([0.0, 1.0, 0.0]) * up[:, None]
    points[:, 1] = np.maximum(points[:, 1], 0.03)
    s = np.linspace(0.0, 1.0, len(out))
    radius = thick + (max(twig, thick * blunt) - thick) * s
    return {"points": points, "long": length, "way": way, "side": np.array([-np.sin(facing), 0.0, np.cos(facing)]), "radius": radius, "dead": dead, "t": t, "y": y}


def _along(bough, s):
    """The places on a bough at the shares `s` of its length."""
    points = bough["points"]
    at = np.clip(s, 0.0, 1.0) * (len(points) - 1)
    low = np.minimum(at.astype(int), len(points) - 2)
    part = (at - low)[:, None]
    return points[low] * (1.0 - part) + points[low + 1] * part


# ---- foliage ----

class _Gloom:
    """How much of the tree stands between a place and the sun. As wood._Shade, but with cells small enough
    that one tier of boughs shades the next: a conifer's light is in its layers."""

    def __init__(self, places, dense):
        size = places.max(axis=0) - places.min(axis=0)
        self.cell = max(size[0], size[2], size[1] * 0.4, 1e-3) / 36.0
        self.low = places.min(axis=0) - self.cell
        self.shape = np.ceil((places.max(axis=0) - self.low) / self.cell).astype(int) + 2
        self.grid = np.zeros(self.shape)
        index = ((places - self.low) / self.cell).astype(int)
        np.add.at(self.grid, (index[:, 0], index[:, 1], index[:, 2]), 1.0)
        filled = self.grid[self.grid > 0]
        self.thick = 2.4 * dense / (filled.mean() * 14.0)
        self.middle = (places.min(axis=0) + places.max(axis=0)) * 0.5
        self.half = np.maximum(size * 0.5, 1e-6)

    def light(self, places):
        return 0.72 * self._through(places, SUN) + 0.28 * self._through(places, np.array([0.0, 1.0, 0.0]))

    def facing(self, places):
        """How squarely the crown's surface near each place faces the sun, 0..1."""
        out = (places - self.middle) / self.half
        out[:, 1] *= 0.35  # a tall crown: its side is what turns to or from the sun
        out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-6)
        return np.clip(out @ SUN * 0.5 + 0.5, 0.0, 1.0)

    def _through(self, places, toward):
        depth = np.zeros(len(places))
        for n in range(1, 27):
            index = ((places + toward * (n * self.cell) - self.low) / self.cell).astype(int)
            inside = ((index >= 0) & (index < self.shape)).all(axis=1)
            index = np.clip(index, 0, self.shape - 1)
            depth += np.where(inside, self.grid[index[:, 0], index[:, 1], index[:, 2]], 0.0)
        return np.exp(-depth * self.thick)


def _tuft_size(bough, leaf):
    """A short bough's tufts are small, and the leader's smallest of all."""
    if bough.get("leader"):
        return leaf["size"] * 0.14
    return min(leaf["size"], max(bough["long"] * 0.45, leaf["size"] * 0.12))


def _tuft_count(bough, leaf):
    if bough.get("leader"):
        return 5
    long = bough["long"] * (1.0 - leaf.get("inner", 0.25))
    size = _tuft_size(bough, leaf)
    area = long * (1.3 * leaf.get("spread", 0.25) * bough["long"] + size + leaf.get("hang", 0.0) * 0.6)
    return max(1, int(round(leaf.get("cover", 1.0) * area / (2.5 * size ** 2))))


def _foliage(rng, boughs, leaf, height):
    """Every stroke of the crown: where it starts, which way and how far it runs, and how lit it is within
    its own tuft. Also the branchlets that carry the tufts."""
    live = [bough for bough in boughs if not bough["dead"]]
    counts = [_tuft_count(bough, leaf) for bough in live]
    if not live:
        return None
    per = int(np.clip(round(leaf.get("count", 30000) / max(sum(counts), 1)), 3, leaf.get("most", 60)))
    flat = leaf.get("flat", 0.6)
    inner = leaf.get("inner", 0.25)
    habit = leaf.get("habit", "along")
    starts, ends, locals_, twigs = [], [], [], []
    for bough, count in zip(live, counts):
        size = _tuft_size(bough, leaf)
        small = (size / leaf["size"]) ** 0.5
        u = rng.uniform(0.0, 1.0, count) ** leaf.get("tipward", 0.8)
        u[0] = 1.0  # every bough ends in a tuft
        if bough.get("leader"):  # the leader is clothed all the way up, and thinly
            s = np.linspace(0.0, 1.0, count)
            fan = np.zeros(count)
        else:
            s = inner + (1.0 - inner) * u
            fan = leaf.get("spread", 0.25) * bough["long"] * (1.0 - u) ** 0.6 * np.minimum(1.0, 0.35 + u * 3.0)
        out = rng.uniform(-1.0, 1.0, count) * fan
        low = rng.uniform(0.0, 1.0, count) ** 0.7
        drop = -leaf.get("sag", 0.0) * np.abs(out) - leaf.get("hang", 0.0) * small * low * (0.4 + 0.6 * np.sin(np.pi * np.clip(u, 0.0, 1.0) ** 0.7))
        on_bough = _along(bough, s)
        centre = on_bough + bough["side"] * out[:, None] + np.array([0.0, 1.0, 0.0]) * drop[:, None]
        centre[:, 1] = np.maximum(centre[:, 1], size * flat * 0.6)
        if leaf.get("twigs", False) and not bough.get("leader"):
            back = _along(bough, s - 0.12 - 0.5 * np.abs(out) / max(bough["long"], 1e-6))
            for k in range(count):
                middle = (back[k] + centre[k]) * 0.5
                middle[1] = min(back[k][1], centre[k][1]) + abs(back[k][1] - centre[k][1]) * 0.2
                twigs.append((centre[k][2] - 1e-3, [back[k][:2], middle[:2], centre[k][:2]]))
        # a small tuft is made of fewer strokes, or the top of a tree would be a dark knot of them
        off = rng.normal(0.0, 1.0, (count, min(per, 5) if bough.get("leader") else max(2, int(round(per * (size / leaf["size"]) ** 1.5))), 3))
        start = centre[:, None, :] + off * np.array([size, size * flat, size]) * (0.3 if habit in ("out", "weep", "plume") else 1.0)
        start[..., 1] = np.maximum(start[..., 1], 0.02)
        if habit == "out":      # a ball of needles round the branchlet's end
            angle = np.arctan2(off[..., 1] * flat, off[..., 0]) + rng.normal(0.0, 0.3, (count, off.shape[1]))
        elif habit == "weep":   # long needles that fall away from the branchlet's end
            angle = np.arctan2(off[..., 1] * flat - 1.1, off[..., 0] * 1.2) + rng.normal(0.0, 0.25, (count, off.shape[1]))
        elif habit == "plume":  # needles brushed up and out along the top of the branchlet
            angle = np.arctan2(np.abs(off[..., 1]) * flat + 0.45, off[..., 0] * 1.3) + rng.normal(0.0, 0.3, (count, off.shape[1]))
        elif habit == "hang":
            angle = rng.normal(-np.pi / 2, 0.3, (count, off.shape[1]))
        elif habit == "up":
            angle = rng.normal(np.pi / 2, 0.5, (count, off.shape[1]))
        elif habit == "any":
            angle = rng.uniform(0.0, 6.283, (count, off.shape[1]))
        else:  # along the branchlet, away from the stem
            tip = _along(bough, s + 0.1) - _along(bough, s - 0.1)
            run = (centre - on_bough)[:, :2] * 1.2 + tip[:, :2] / np.maximum(np.linalg.norm(tip[:, :2], axis=1, keepdims=True), 1e-6) * size
            # a bough coming at the eye shows its branchlets going out to both sides
            run[:, 0] += np.where(rng.uniform(0.0, 1.0, count) < 0.5, -1.0, 1.0) * abs(bough["way"][2]) * size * 0.8
            angle = np.arctan2(run[:, 1], run[:, 0])[:, None] + rng.normal(0.0, 0.55, (count, off.shape[1]))
            if habit == "droop":
                angle = np.where(np.cos(angle) >= 0.0, angle - leaf.get("fall", 0.6), angle + leaf.get("fall", 0.6))
        if bough.get("leader"):
            angle = np.where(rng.uniform(0.0, 1.0, (count, off.shape[1])) < 0.5, 1.0, -1.0) * rng.uniform(0.25, 0.9, (count, off.shape[1])) + np.pi / 2
            small = 0.6
        long = leaf["long"] * small * rng.uniform(0.6, 1.15, (count, off.shape[1]))
        ends.append((np.stack([np.cos(angle), np.sin(angle)], axis=-1) * long[..., None]).reshape(-1, 2))
        starts.append(start.reshape(-1, 3))
        within = np.clip(0.5 + 0.42 * (off @ SUN), 0.0, 1.0) * (1.0 - leaf.get("under", 0.4) * low[:, None] * (leaf.get("hang", 0.0) > 0.0))
        locals_.append(within.reshape(-1))
    return {"at": np.concatenate(starts), "run": np.concatenate(ends), "within": np.concatenate(locals_), "twigs": twigs}


def _moss(rng, boughs, moss):
    """Spanish moss: grey strands hanging in curtains from the boughs."""
    per_m, long = moss[0], moss[1]
    starts, ends = [], []
    for bough in boughs:
        count = rng.poisson(per_m * bough["long"])
        if count == 0:
            continue
        hanks = rng.uniform(0.2, 1.0, max(1, count // 6))  # it hangs in hanks, not evenly along the bough
        s = np.clip(rng.choice(hanks, count) + rng.normal(0.0, 0.035, count), 0.1, 1.0)
        hung = rng.uniform(0.25, 1.0, count) ** 1.3 * long * np.sin(np.pi * s ** 0.8 * 0.92 + 0.15)
        side = rng.normal(0.0, 0.12, count)
        for piece in range(3):  # a strand is three strokes, end to end, swaying
            at = _along(bough, s) + bough["side"] * side[:, None]
            at[:, 1] -= hung * piece / 3.0
            at[:, 0] += rng.normal(0.0, 0.04, count) * piece
            at[:, 1] = np.maximum(at[:, 1], 0.05)
            starts.append(at)
            ends.append(np.stack([rng.normal(0.0, 0.05, count), -np.minimum(hung / 2.6, at[:, 1] - 0.03)], axis=1))
    if not starts:
        return None
    return {"at": np.concatenate(starts), "run": np.concatenate(ends)}


def _paint_strokes(plant, rng, strokes, colours, wide, shade, shift, vary=0.07, odd=None, dim=1.0, contrast=1.0):
    places = strokes["at"]
    count = len(places)
    lit = shade.light(places) * (0.55 + 0.45 * shade.facing(places))
    if "within" in strokes:
        lit = lit * (0.3 + 0.7 * strokes["within"])
    lit = lit / max(np.percentile(lit, 96), 1e-6)
    lit = np.clip((lit * dim - 0.5) * contrast + 0.5 + rng.normal(0.0, 0.06, count), 0.0, 1.0)
    paint = _ramp(colours, lit) * rng.normal(1.0, vary, (count, 1))
    back = np.clip((shade.middle[2] - places[:, 2]) / shade.half[2], 0.0, 1.0)[:, None] * 0.24
    paint = paint * (1.0 - back) + SKY * 0.55 * back
    if odd:
        for share, colour, where in odd:
            pick = rng.uniform(0.0, 1.0, count) < share * (np.where(lit > 0.5, 1.6, 0.4) if where == "sun" else 1.0)
            paint[pick] = np.array(colour) * rng.normal(1.0, 0.08, (int(pick.sum()), 1)) * (0.6 + 0.4 * lit[pick, None])
    broad = wide * rng.uniform(0.7, 1.2, count)
    order = places[:, 2] + rng.normal(0.0, 0.01, count)
    start = places[:, :2] + np.array([shift[0], 0.0])
    end = start + strokes["run"]
    end[:, 1] = np.maximum(end[:, 1], 0.01)
    for n in range(count):
        plant.line(order[n] + shift[1], [start[n], end[n]], broad[n], paint[n])


def _paint_boughs(plant, rng, boughs, spec, shade, shift):
    limbs = spec.get("limb_colours") or [tuple(part * 0.8 for part in colour) for colour in spec["bark"]["colours"]]
    for bough in boughs:
        points = bough["points"]
        colours = (spec.get("dead_wood") or SILVER_WOOD["colours"]) if bough["dead"] else limbs
        light = 0.4 + 0.6 * shade.light(points) if shade is not None else np.ones(len(points))
        flat = points[:, :2] + np.array([shift[0], 0.0])
        for n in range(len(points) - 1):
            wide = bough["radius"][n] + bough["radius"][n + 1]
            z = points[n + 1, 2] + shift[1]
            tone = light[n] * (0.86 if points[n + 1, 2] < 0 else 1.0)
            plant.line(z, flat[n:n + 2], wide, _ramp(colours, 0.3) * tone)
            if wide > spec.get("round_from", 0.05):  # a limb thick enough to show its round: sunlit along its top
                way = flat[n + 1] - flat[n]
                over = np.array([-way[1], way[0]]) / max(np.hypot(*way), 1e-9)
                if over @ SUN_FLAT < 0:
                    over = -over
                plant.line(z + 1e-4, flat[n:n + 2] + over * wide * 0.2, wide * 0.5, _ramp(colours, 0.82) * tone)
        if bough["dead"] and bough["long"] > 0.5 and rng.uniform() < spec.get("twiggy", 0.5):  # a dead limb keeps a few bare side twigs
            for _ in range(rng.integers(1, 4)):
                s = rng.uniform(0.3, 0.95)
                at = _along(bough, np.array([s]))[0]
                reach = bough["long"] * rng.uniform(0.15, 0.4)
                angle = rng.uniform(-1.2, 1.2) + (np.pi if bough["way"][0] < 0 else 0.0)
                plant.line(at[2] + shift[1], [at[:2] + [shift[0], 0.0], at[:2] + [shift[0] + np.cos(angle) * reach, max(np.sin(angle) * reach, 0.02 - at[1])]], max(bough["radius"][-1] * 1.2, 0.01), _ramp(colours, 0.4))


# ---- the painters ----

def _pictured(spec):
    """The settings of this picture: the kind's own, with its turn of `each` laid over them."""
    each = spec.get("each")
    if not each:
        return spec
    out = dict(spec)
    for key, value in each[spec.get("number", 0) % len(each)].items():
        out[key] = {**spec[key], **value} if isinstance(value, dict) and isinstance(spec.get(key), dict) else value
    return out


def conifer(rng: np.random.Generator, spec: dict) -> Plant:
    """One conifer of the kind `spec` describes (see the top of this file for what the words mean)."""
    plant = Plant()
    add_conifer(plant, rng, _pictured(spec))
    return plant


def add_conifer(plant: Plant, rng: np.random.Generator, spec: dict, at=(0.0, 0.0)) -> None:
    """Grow one into a plant that may already hold others, standing at `at` (x, z)."""
    height = spec["height"] * rng.uniform(0.97, 1.03)
    stem = _Stem(rng, spec, height)
    boughs = _boughs(rng, spec, stem, height)
    leaf = spec.get("leaf")
    if leaf and spec.get("sized_for"):  # a kind's small trees are painted with smaller strokes than its tall ones
        size = height / spec["sized_for"]
        leaf = {**leaf, **{key: leaf[key] * size for key in ("long", "wide", "size") if key in leaf}, "hang": leaf.get("hang", 0.0) * size}
    strokes = _foliage(rng, boughs, leaf, height) if leaf else None
    moss = _moss(rng, boughs, spec["moss"]) if spec.get("moss") else None
    shade = None
    if strokes is not None:
        shade = _Gloom(strokes["at"], spec.get("dense", 1.0))
        on_stem = np.stack([stem.x, stem.y, stem.r], axis=1)
        light = 0.35 + 0.65 * shade.light(on_stem)
        under = stem.y < spec["bole"] * height * 0.8
        if under.any():
            light[under] = min(1.0, float(light[under].mean()) + 0.1)
        for _ in range(4):
            light[1:-1] = (light[:-2] + light[1:-1] + light[2:]) / 3.0
    else:
        light = np.ones(len(stem.y))
    _paint_stem(plant, rng, stem, spec, light, at, at[1])
    if spec.get("knees"):
        _knees(plant, rng, spec, at)
    _paint_boughs(plant, rng, boughs, spec, shade, at)
    if strokes is not None:
        dark = np.array(spec["bark"]["colours"][0], np.float64)
        for z, points in strokes["twigs"]:
            plant.line(z + at[1], np.array(points) + [at[0], 0.0], leaf.get("twig_wide", 0.02 + 0.0008 * height), dark * (1.25 if z > 0 else 1.0))
        _paint_strokes(plant, rng, strokes, leaf["colours"], leaf["wide"], shade, at, leaf.get("vary", 0.07), leaf.get("odd"), contrast=leaf.get("contrast", 1.3), dim=1.08)
        if moss is not None:
            _paint_strokes(plant, rng, moss, spec["moss"][2], spec["moss"][3] if len(spec["moss"]) > 3 else 0.05, shade, at, 0.05, dim=1.7)


def _dead_limb(plant, rng, foot, angle, long, thick, colours, z, forks=2):
    """A bare, twisted dead limb: it wanders, forks and ends in a point. Sunlit along its top."""
    pieces = 7
    at = np.array(foot, np.float64)
    step = long / pieces
    for n in range(pieces):
        angle += rng.normal(0.0, 0.32)
        to = at + np.array([np.cos(angle), np.sin(angle)]) * step
        to[1] = max(to[1], 0.03)
        wide = thick * (1.0 - n / pieces) + 0.012
        plant.line(z, [at, to], wide, _ramp(colours, 0.3))
        over = np.array([-np.sin(angle), np.cos(angle)])
        if over @ SUN_FLAT < 0:
            over = -over
        plant.line(z + 1e-4, [at + over * wide * 0.2, to + over * wide * 0.2], wide * 0.5, _ramp(colours, 0.85))
        if forks > 0 and n >= 2 and rng.uniform() < 0.4:
            _dead_limb(plant, rng, to, angle + rng.choice([-1.0, 1.0]) * rng.uniform(0.5, 1.1), long * (1.0 - n / pieces) * rng.uniform(0.5, 0.9), wide * 0.7, colours, z + 2e-4, forks - 1)
        at = to


def juniper(rng: np.random.Generator, spec: dict) -> Plant:
    """A juniper: a low twisted tree grown as wood.py grows one, with the bare silver limbs it keeps for
    centuries after they die standing out of its crown."""
    spec = _pictured(spec)
    plant = Plant()
    wood.add(plant, rng, spec)
    height = spec["height"]
    for _ in range(spec.get("dead_limbs", 0)):
        side = rng.choice([-1.0, 1.0])
        foot = (side * height * rng.uniform(0.02, 0.12), height * spec["bole"] * rng.uniform(0.7, 1.5))
        _dead_limb(plant, rng, foot, np.pi / 2 - side * rng.uniform(0.1, 0.7), height * rng.uniform(0.6, 0.9), spec["girth"] * rng.uniform(0.25, 0.45), SILVER_WOOD["colours"], rng.choice([-0.4, 0.5]) * height * 0.3)
    return plant


def krummholz(rng: np.random.Generator, spec: dict) -> Plant:
    """Tree-line spruce and fir: a mat as low as the winter's snow lies, shorn smooth by the wind and rising
    to leeward, and a few leaders that got above the snow and kept boughs only on their lee side."""
    spec = _pictured(spec)
    plant = Plant()
    wide, high, deep = spec["wide"], spec["height"], spec.get("deep", 1.6)
    leaf = spec["leaf"]
    lumps = rng.uniform(0.0, 6.28, 3)

    def top(x):  # the mat's upper face: low to windward (left), highest most of the way to leeward
        v = np.clip(x / wide + 0.5, 0.0, 1.0)
        shape = (v ** 0.75) * (1.0 - v) ** 0.32 / 0.557
        return high * shape * (1.0 + 0.2 * np.sin(v * 9.0 + lumps[0]) + 0.12 * np.sin(v * 23.0 + lumps[1]))

    tufts = leaf.get("tufts", 700)
    per = max(3, leaf["count"] // tufts)
    x = rng.uniform(-0.5, 0.5, tufts) * wide
    z = rng.uniform(-0.5, 0.5, tufts) * deep
    lid = top(x) * np.sqrt(np.clip(1.0 - (2.0 * z / deep) ** 2 * 0.7, 0.0, 1.0))
    y = lid * rng.uniform(0.2, 1.0, tufts) ** 0.45
    size = leaf["size"]
    off = rng.normal(0.0, 1.0, (tufts, per, 3))
    start = np.stack([x, y, z], axis=1)[:, None, :] + off * np.array([size, size * 0.5, size])
    start[..., 1] = np.clip(start[..., 1], 0.02, None)
    angle = rng.normal(0.5, 0.55, (tufts, per))  # combed to leeward
    long = leaf["long"] * rng.uniform(0.6, 1.15, (tufts, per))
    strokes = {"at": start.reshape(-1, 3), "run": (np.stack([np.cos(angle), np.sin(angle)], axis=-1) * long[..., None]).reshape(-1, 2),
               "within": np.clip(0.5 + 0.42 * (off @ SUN), 0.0, 1.0).reshape(-1)}
    shade = _Gloom(strokes["at"], spec.get("dense", 1.3))
    # the creeping stems under it, seen at the windward edge and through the gaps
    bark = spec["bark"]["colours"]
    for _ in range(spec.get("stems", 4)):
        foot = np.array([rng.uniform(-0.45, 0.0) * wide, 0.0])
        reach = rng.uniform(0.12, 0.25) * wide
        tip = foot + np.array([reach, min(float(top(foot[0] + reach)) * 0.6, reach * 0.5)])
        plant.line(rng.uniform(-0.5, -0.2) * deep, [foot, (foot + tip) * 0.5 + [0.0, 0.05], tip], rng.uniform(0.03, 0.06), _ramp(bark, 0.35))
    for _ in range(spec.get("dead_twigs", 5)):  # wind-killed silver twigs along the windward edge and the top
        x0 = rng.uniform(-0.5, 0.3) * wide
        _dead_limb(plant, rng, (x0, float(top(x0)) * rng.uniform(0.4, 0.8)), rng.uniform(0.5, 1.5), rng.uniform(0.3, 0.7) * max(high, 0.5), 0.03, SILVER_WOOD["colours"], rng.uniform(-0.2, 0.4) * deep, forks=1)
    _paint_strokes(plant, rng, strokes, leaf["colours"], leaf["wide"], shade, (0.0, 0.0), contrast=1.15, odd=leaf.get("odd"))
    for x0, flag in spec.get("flags", ()):
        add_conifer(plant, rng, flag, at=(x0 * wide, rng.uniform(-0.2, 0.2) * deep))
    return plant


# ---- bark: colours dark, middle, sunlit; marks (kind, colours, how many to a square metre, long, wide) ----

def bark(colours, *marks):
    return {"colours": colours, "marks": list(marks)}


def scaly(colours, grain=1.0, share=1.0):
    """Thin bark in small scales: spruce, lodgepole, larch."""
    dark, mid, bright = colours
    return bark(colours, ("plate", [mid, bright, tuple(c * 0.8 for c in mid)], 22.0 * share / grain ** 2, (0.07 * grain, 0.18 * grain), (0.025 * grain, 0.05 * grain)),
                ("cross", [tuple(c * 0.75 for c in dark)], 10.0 * share / grain ** 2, (0.04 * grain, 0.1 * grain), (0.008 * grain, 0.016 * grain)))


def furrowed(colours, grain=1.0, share=1.0, ridge=None, deep=None):
    """Thick bark in long ridges with dark furrows between: Douglas-fir, redwood, sequoia, old pine."""
    dark, mid, bright = colours
    deep = deep or tuple(c * 0.5 for c in dark)
    return bark(colours, ("line", [deep, tuple(c * 0.75 for c in dark)], 9.0 * share / grain ** 2, (0.5 * grain, 1.8 * grain), (0.02 * grain, 0.045 * grain)),
                ("line", [ridge or bright, mid], 5.0 * share / grain ** 2, (0.4 * grain, 1.4 * grain), (0.02 * grain, 0.04 * grain)))


def plated(colours, plates, grain=1.0, share=1.0, deep=(40, 28, 24)):
    """Bark in big flat plates with dark seams: ponderosa and the southern pines."""
    return bark(colours, ("plate", plates, 5.0 * share / grain ** 2, (0.35 * grain, 0.9 * grain), (0.07 * grain, 0.15 * grain)),
                ("line", [deep, tuple(c * 1.3 for c in deep)], 8.0 * share / grain ** 2, (0.3 * grain, 1.1 * grain), (0.014 * grain, 0.032 * grain)),
                ("cross", [deep], 5.0 * share / grain ** 2, (0.07 * grain, 0.18 * grain), (0.012 * grain, 0.024 * grain)))


SPRUCE_BARK = scaly([(50, 42, 40), (96, 84, 78), (142, 128, 118)])
BLACK_SPRUCE_BARK = scaly([(40, 34, 32), (78, 68, 64), (120, 108, 100)], 0.6)
FIR_BARK = bark([(74, 74, 70), (128, 128, 120), (178, 178, 166)], ("cross", [(96, 96, 90), (150, 150, 140)], 5.0, (0.06, 0.16), (0.012, 0.025)), ("plate", [(150, 152, 140), (110, 110, 104)], 3.0, (0.1, 0.25), (0.04, 0.07)))
LODGEPOLE_BARK = scaly([(66, 50, 40), (122, 98, 80), (170, 144, 120)], 0.7)
PONDEROSA_BARK = plated([(112, 62, 36), (186, 120, 70), (232, 176, 112)], [(206, 142, 84), (222, 160, 98), (176, 108, 62), (238, 188, 124)], 1.0)
PONDEROSA_UPPER = scaly([(40, 32, 28), (84, 66, 54), (130, 104, 84)], 1.2)
DOUGLAS_BARK = furrowed([(44, 34, 28), (92, 74, 60), (140, 120, 100)], 1.7, ridge=(150, 132, 112), deep=(30, 18, 14))
HEMLOCK_BARK = furrowed([(58, 42, 36), (108, 84, 70), (152, 126, 108)], 1.1)
REDCEDAR_BARK = bark([(84, 50, 38), (150, 100, 76), (198, 152, 124)], ("line", [(56, 32, 26), (104, 64, 48)], 7.0, (0.8, 3.0), (0.02, 0.05)), ("line", [(186, 166, 150), (176, 124, 96)], 6.0, (0.8, 3.0), (0.025, 0.05)))
SITKA_BARK = scaly([(60, 50, 54), (110, 96, 100), (156, 142, 142)], 2.2)
REDWOOD_BARK = furrowed([(80, 40, 28), (146, 82, 54), (196, 128, 90)], 3.2, ridge=(180, 130, 104), deep=(40, 18, 12))
SEQUOIA_BARK = furrowed([(112, 56, 32), (182, 102, 60), (228, 154, 102)], 3.6, ridge=(236, 170, 118), deep=(60, 26, 16))
WHITE_PINE_BARK = furrowed([(42, 38, 36), (86, 78, 72), (130, 120, 110)], 1.2)
SOUTHERN_BARK = plated([(86, 58, 44), (150, 110, 84), (198, 160, 128)], [(170, 124, 92), (186, 146, 114), (140, 100, 78), (160, 150, 140)], 0.8)
PINYON_BARK = {"colours": [(48, 38, 34), (94, 78, 68), (138, 120, 106)], "marks": ("streak", [(34, 26, 24), (116, 98, 86)], 1.2)}
PINYON_BARK2 = furrowed([(48, 38, 34), (94, 78, 68), (138, 120, 106)], 0.35, share=0.5)
JUNIPER_BARK = {"colours": [(72, 64, 58), (132, 122, 110), (186, 176, 162)], "marks": ("streak", [(52, 44, 40), (200, 192, 178), (110, 84, 66)], 1.6)}
CYPRESS_BARK = bark([(72, 60, 52), (130, 112, 98), (178, 160, 142)], ("line", [(50, 40, 36), (98, 80, 68)], 7.0, (0.6, 2.2), (0.018, 0.04)), ("line", [(190, 176, 160), (150, 110, 84)], 5.0, (0.5, 2.0), (0.02, 0.04)))
TAMARACK_BARK = scaly([(66, 50, 46), (118, 94, 86), (162, 138, 126)], 0.6)
MEXICAN_BARK = plated([(58, 38, 30), (112, 80, 62), (160, 124, 100)], [(134, 96, 74), (150, 112, 88), (100, 70, 56)], 0.8, deep=(28, 18, 16))
BARK_LEFT = bark(SILVER_WOOD["colours"], *SILVER_WOOD["marks"], ("patch", [(104, 80, 64), (84, 64, 52), (124, 98, 80), (70, 56, 48)], 1.6, (0.5, 2.2), (0.06, 0.2)))
CHAR_LEFT = bark(CHARRED["colours"], *CHARRED["marks"], ("patch", [(150, 148, 142), (120, 118, 114), (176, 172, 164)], 0.9, (0.6, 2.6), (0.05, 0.14)))

# ---- foliage: dark, middle, sunlit ----
WHITE_SPRUCE = [(14, 32, 28), (46, 80, 60), (130, 160, 108)]
BLACK_SPRUCE = [(12, 24, 22), (34, 58, 46), (88, 114, 84)]
FIR = [(10, 28, 22), (30, 66, 46), (88, 128, 88)]
LODGEPOLE = [(24, 38, 20), (66, 90, 44), (136, 154, 82)]
PONDEROSA = [(24, 38, 22), (68, 94, 50), (146, 164, 98)]
DOUGLAS = [(14, 32, 20), (42, 76, 44), (108, 140, 80)]
HEMLOCK = [(14, 34, 20), (46, 84, 46), (120, 156, 90)]
REDCEDAR = [(22, 38, 20), (56, 86, 44), (124, 148, 80)]
SITKA = [(12, 30, 26), (38, 72, 56), (104, 138, 104)]
REDWOOD = [(12, 30, 18), (36, 70, 40), (96, 130, 74)]
SEQUOIA = [(18, 36, 26), (52, 88, 58), (118, 150, 100)]
WHITE_PINE = [(22, 42, 38), (62, 100, 84), (140, 172, 144)]
SOUTHERN = [(22, 38, 20), (62, 92, 46), (136, 162, 88)]
PINYON = [(24, 36, 22), (62, 84, 48), (128, 146, 86)]
JUNIPER = [(30, 40, 24), (78, 96, 54), (150, 164, 98)]
CYPRESS_LEAF = [(34, 56, 28), (94, 136, 62), (176, 204, 112)]
TAMARACK = [(40, 62, 40), (104, 144, 86), (186, 210, 138)]
MEXICAN = [(20, 40, 22), (58, 98, 50), (128, 166, 92)]
KRUMMHOLZ = [(14, 30, 24), (40, 70, 50), (100, 130, 90)]
SPANISH_MOSS = [(92, 100, 90), (150, 158, 142), (200, 206, 190)]
DEAD_NEEDLE = (150, 96, 60)


def tree(height, girth, bark, leaves, **more):
    """A conifer's settings: the usual ones, with whatever this kind says laid over them."""
    spec = {
        "height": height, "sized_for": height, "girth": girth, "bole": 0.1, "bark": bark, "dense": 1.0,
        "crown": {"profile": [(0.0, 0.75), (0.12, 1.0), (1.0, 0.03)], "wide": 0.15, "tier": 0.45, "per": 4.0, "ragged": 0.25, "rise": (-12.0, 8.0, 25.0, 40.0), "limb": 0.016, "leader": height * 0.02},
        "leaf": {"colours": leaves, "count": 42000, "long": height * 0.012, "wide": height * 0.0017, "size": height * 0.015, "flat": 0.5},
    }
    for key, value in more.items():
        if key in ("crown", "leaf"):
            spec[key].update(value)
        else:
            spec[key] = value
    return spec


def _flag(height, lean=0.05, live=0.85):
    """A krummholz leader: boughs to leeward only, the top often dead."""
    return tree(height, 0.05 + height * 0.025, BLACK_SPRUCE_BARK, KRUMMHOLZ, bole=0.12, lean=lean, live_top=live, flare=(0.2, 0.05),
                zones=[(live, 2.0, SILVER_WOOD)], stubs=[int(4 + height * 2), 0.1, 0.25, 1.0],
                crown={"profile": [(0.0, 0.8), (0.4, 1.0), (1.0, 0.45)], "wide": 0.32, "tier": 0.16, "per": 3.0, "ragged": 0.4, "flag": (1.0, 1.3), "rise": (-10.0, 5.0, 5.0, 20.0), "leader": 0.0, "least": 0.1},
                leaf={"count": 5000, "long": 0.1, "wide": 0.016, "size": 0.09, "inner": 0.1, "spread": 0.25, "habit": "along", "cover": 1.6})


SNAG = {"height": 24, "girth": 0.6, "bole": 0.3, "hold": 0.8, "taper": 0.8, "bark": SILVER_WOOD, "twiggy": 0.6}

KINDS = {
    "white_spruce": ("conifer", "T", 4, tree(20, 0.42, SPRUCE_BARK, WHITE_SPRUCE, bole=0.06,
                                             crown={"profile": [(0.0, 0.75), (0.12, 1.0), (0.9, 0.12), (1.0, 0.03)], "ragged": 0.3},
                                             leaf={"inner": 0.2, "spread": 0.3, "sag": 0.25, "hang": 0.25, "habit": "droop", "cover": 1.6, "count": 64000},
                                             each=[{"height": 21}, {"height": 17, "crown": {"wide": 0.18}}, {"height": 24, "bole": 0.14, "crown": {"wide": 0.12}}, {"height": 14, "bole": 0.03, "crown": {"wide": 0.19}}])),
    "black_spruce": ("conifer", "T", 4, tree(9, 0.16, BLACK_SPRUCE_BARK, BLACK_SPRUCE, bole=0.1, wave=0.015, flare=(0.25, 0.04), stubs=[14, 0.05, 0.4, 0.7], twiggy=0.8,
                                             crown={"whorled": False, "profile": [(0.0, 0.9), (0.12, 1.0), (0.45, 0.6), (0.72, 0.38), (0.84, 0.85), (0.93, 0.7), (1.0, 0.1)], "wide": 0.08, "tier": 0.3, "per": 4.5, "ragged": 0.5, "gaps": 0.08, "dead": 1.2,
                                                    "rise": (-46.0, -8.0, -5.0, 25.0), "leader": 0.0, "closer": 0.5},
                                             leaf={"inner": 0.08, "spread": 0.4, "sag": 0.3, "hang": 0.12, "habit": "droop", "cover": 2.0, "count": 30000, "odd": [(0.02, (120, 124, 108), "any")]},
                                             each=[{"height": 10.5, "lean": 0.03}, {"height": 4.2, "girth": 0.08, "lean": -0.07, "crown": {"wide": 0.1, "gaps": 0.1, "per": 5.5}, "leaf": {"count": 18000}},
                                                   {"height": 7.5, "lean": 0.14, "crown": {"gaps": 0.15}}, {"height": 3.2, "girth": 0.06, "lean": 0.1, "crown": {"wide": 0.12, "gaps": 0.12, "per": 5.5}, "leaf": {"count": 15000}}])),
    "spire_fir": ("conifer", "T", 4, tree(18, 0.4, FIR_BARK, FIR, bole=0.07, dense=1.2,
                                          crown={"profile": [(0.0, 0.8), (0.1, 1.0), (0.55, 0.55), (0.85, 0.2), (1.0, 0.02)], "wide": 0.085, "tier": 0.3, "per": 4.0, "ragged": 0.22, "rise": (-14.0, -2.0, 4.0, 16.0), "unruly": 9.0, "leader": 0.45, "closer": 0.3},
                                          leaf={"inner": 0.12, "spread": 0.36, "sag": 0.25, "hang": 0.12, "flat": 0.45, "habit": "along", "cover": 1.7, "count": 64000},
                                          each=[{"height": 19}, {"height": 24, "bole": 0.12, "crown": {"wide": 0.07}},
                                                {"height": 13, "bole": 0.03, "crown": {"wide": 0.085, "profile": [(0.0, 1.7), (0.05, 1.5), (0.11, 1.0), (0.55, 0.55), (0.85, 0.2), (1.0, 0.02)]}},
                                                {"height": 16, "bole": 0.2, "crown": {"wide": 0.075, "ragged": 0.35, "dead": 1.2}, "lean": 0.025, "stubs": [12, 0.04, 0.7]}])),
    "lodgepole_pine": ("conifer", "T", 4, tree(20, 0.28, LODGEPOLE_BARK, LODGEPOLE, bole=0.58, hold=0.78, taper=0.8, flare=(0.2, 0.03), stubs=[16, 0.12, 0.9],
                                               crown={"profile": [(0.0, 0.7), (0.3, 1.0), (0.75, 0.75), (1.0, 0.3)], "wide": 0.075, "tier": 0.6, "per": 3.0, "ragged": 0.5, "rise": (-12.0, 20.0, 20.0, 50.0), "limb": 0.02, "bend": 1.4, "dead": 0.5, "leader": 0.0},
                                               leaf={"inner": 0.3, "spread": 0.3, "sag": -0.2, "habit": "out", "size": 0.26, "flat": 0.85, "long": 0.24, "wide": 0.032, "cover": 0.9, "twigs": True, "count": 20000},
                                               each=[{"height": 21}, {"height": 17, "bole": 0.45, "crown": {"wide": 0.09}}, {"height": 25, "bole": 0.68, "girth": 0.32}, {"height": 15, "bole": 0.5, "lean": 0.03, "wave": 0.012, "crown": {"wide": 0.1, "ragged": 0.6}}])),
    "ponderosa_pine": ("conifer", "T", 3, tree(32, 1.05, PONDEROSA_BARK, PONDEROSA, bole=0.42, hold=0.8, taper=0.8, stubs=[7, 0.22, 1.6], limb_colours=PONDEROSA_UPPER["colours"], zones=[(0.62, 2.0, PONDEROSA_UPPER)], zone_edge=0.03,
                                               crown={"profile": [(0.0, 0.7), (0.3, 1.0), (0.75, 0.8), (1.0, 0.35)], "wide": 0.17, "tier": 1.0, "per": 3.2, "ragged": 0.4, "rise": (-18.0, 25.0, 25.0, 55.0), "limb": 0.03, "bend": 1.6, "leader": 0.0},
                                               leaf={"inner": 0.35, "spread": 0.32, "sag": -0.3, "habit": "out", "size": 0.5, "flat": 0.85, "long": 0.5, "wide": 0.045, "cover": 1.0, "twigs": True, "count": 42000},
                                               each=[{"height": 33}, {"height": 38, "girth": 1.25, "bole": 0.5, "crown": {"profile": [(0.0, 0.6), (0.35, 1.0), (0.8, 0.9), (1.0, 0.6)], "wide": 0.15}}, {"height": 26, "girth": 0.8, "bole": 0.34, "crown": {"wide": 0.18}}])),
    "douglas_fir": ("conifer", "T", 4, tree(50, 1.8, DOUGLAS_BARK, DOUGLAS, bole=0.42, hold=0.8, taper=0.8, flare=(0.3, 0.035), stubs=[10, 0.2, 3.0],
                                            crown={"whorled": False, "profile": [(0.0, 0.6), (0.25, 1.0), (0.7, 0.7), (0.92, 0.42), (1.0, 0.2)], "wide": 0.135, "tier": 1.5, "per": 3.0, "ragged": 0.5, "gaps": 0.1, "rise": (-22.0, -4.0, 10.0, 35.0), "limb": 0.024, "leader": 0.0},
                                            leaf={"inner": 0.2, "spread": 0.3, "sag": 0.3, "hang": 1.3, "habit": "droop", "cover": 1.25, "count": 60000},
                                            each=[{"height": 52}, {"height": 44, "girth": 1.4, "bole": 0.3, "crown": {"profile": [(0.0, 0.7), (0.15, 1.0), (0.9, 0.12), (1.0, 0.03)], "wide": 0.14, "leader": 0.9}},
                                                  {"height": 58, "girth": 2.2, "bole": 0.5, "crown": {"wide": 0.115}}, {"height": 47, "girth": 2.0, "snap": 0.9, "live_top": 0.9, "bole": 0.45, "crown": {"profile": [(0.0, 0.6), (0.3, 1.0), (0.8, 0.8), (1.0, 0.5)], "rise": (-22.0, -4.0, 20.0, 50.0)}}])),
    "western_hemlock": ("conifer", "T", 3, tree(42, 1.1, HEMLOCK_BARK, HEMLOCK, bole=0.34, hold=0.8, nod=1.3, flare=(0.3, 0.035), stubs=[6, 0.18, 2.0],
                                                crown={"whorled": False, "profile": [(0.0, 0.7), (0.15, 1.0), (0.6, 0.55), (0.93, 0.14), (1.0, 0.07)], "wide": 0.12, "tier": 1.0, "per": 3.6, "ragged": 0.4, "rise": (-18.0, -36.0, 2.0, -26.0), "leader": 0.0, "least": 0.3},
                                                leaf={"inner": 0.15, "spread": 0.34, "sag": 0.4, "hang": 1.1, "habit": "droop", "fall": 0.9, "flat": 0.5, "cover": 1.0, "count": 64000, "long": 0.36, "wide": 0.055, "size": 0.5},
                                                each=[{"height": 43, "nod_side": 1.0}, {"height": 36, "girth": 0.9, "bole": 0.25, "nod_side": -1.0, "crown": {"wide": 0.13}}, {"height": 49, "girth": 1.3, "bole": 0.42, "nod_side": 1.0, "crown": {"wide": 0.1}}])),
    "western_redcedar": ("conifer", "T", 3, tree(42, 1.9, REDCEDAR_BARK, REDCEDAR, bole=0.22, hold=0.62, taper=0.75, flare=(0.95, 0.07), flutes=6, stubs=[5, 0.12, 2.0], tip=0.09,
                                                 crown={"whorled": False, "profile": [(0.0, 0.8), (0.2, 1.0), (0.7, 0.55), (1.0, 0.08)], "wide": 0.15, "tier": 1.2, "per": 3.0, "ragged": 0.5, "rise": (-50.0, 40.0, -20.0, 50.0), "bend": 2.2, "limb": 0.02, "leader": 0.8},
                                                 leaf={"inner": 0.25, "spread": 0.26, "sag": 0.3, "hang": 1.5, "habit": "hang", "flat": 0.6, "cover": 1.1, "count": 60000},
                                                 each=[{"height": 44, "live_top": 0.9, "zones": [(0.9, 2.0, SILVER_WOOD)], "stubs": [14, 0.86, 1.6, 0.99]}, {"height": 36, "girth": 1.5},
                                                       {"height": 48, "girth": 2.4, "bole": 0.3, "live_top": 0.86, "zones": [(0.86, 2.0, SILVER_WOOD)], "stubs": [16, 0.8, 2.0, 0.98]}])),
    "sitka_spruce": ("conifer", "T", 3, tree(60, 2.3, SITKA_BARK, SITKA, bole=0.4, hold=0.74, taper=0.8, flare=(0.7, 0.05), flutes=4, stubs=[10, 0.2, 3.0],
                                             crown={"whorled": False, "profile": [(0.0, 0.6), (0.2, 1.0), (0.75, 0.55), (1.0, 0.08)], "wide": 0.115, "tier": 1.6, "per": 3.4, "ragged": 0.4, "rise": (-14.0, 6.0, 12.0, 32.0), "limb": 0.02, "leader": 1.4},
                                             leaf={"inner": 0.18, "spread": 0.3, "sag": 0.25, "hang": 1.6, "habit": "droop", "cover": 1.5, "count": 54000},
                                             each=[{"height": 62}, {"height": 52, "girth": 1.9, "bole": 0.3, "crown": {"wide": 0.13}}, {"height": 69, "girth": 2.8, "bole": 0.48}])),
    "coast_redwood": ("conifer", "T", 3, tree(90, 4.2, REDWOOD_BARK, REDWOOD, bole=0.5, hold=0.7, taper=0.8, flare=(0.3, 0.03), stubs=[8, 0.3, 4.0],
                                              crown={"whorled": False, "profile": [(0.0, 0.5), (0.2, 0.9), (0.55, 1.0), (0.9, 0.6), (1.0, 0.25)], "wide": 0.085, "tier": 2.2, "per": 3.6, "ragged": 0.5, "rise": (-28.0, -6.0, 0.0, 25.0), "limb": 0.02, "leader": 1.5},
                                              leaf={"inner": 0.15, "spread": 0.3, "sag": 0.25, "hang": 1.4, "habit": "droop", "cover": 1.5, "count": 54000},
                                              each=[{"height": 92, "scar": [0.25, 0.5, 9.0]}, {"height": 76, "girth": 3.4, "bole": 0.42, "crown": {"wide": 0.1}},
                                                    {"height": 100, "girth": 5.0, "bole": 0.55, "snap": 0.985, "crown": {"profile": [(0.0, 0.5), (0.2, 0.9), (0.55, 1.0), (0.9, 0.75), (1.0, 0.5)]}}])),
    "giant_sequoia": ("conifer", "T", 3, tree(72, 6.4, SEQUOIA_BARK, SEQUOIA, bole=0.45, hold=0.72, taper=0.55, flare=(0.22, 0.04), tip=0.25, stubs=[5, 0.3, 4.0], dense=1.3,
                                              crown={"whorled": False, "profile": [(0.0, 0.5), (0.2, 0.9), (0.5, 1.0), (0.8, 0.85), (0.95, 0.55), (1.0, 0.35)], "wide": 0.15, "tier": 2.6, "per": 3.2, "ragged": 0.4, "rise": (-12.0, 25.0, 20.0, 50.0), "limb": 0.035, "bend": 1.5, "leader": 0.0},
                                              leaf={"inner": 0.3, "spread": 0.36, "sag": -0.1, "habit": "any", "size": 1.3, "flat": 0.8, "cover": 2.0, "count": 70000, "long": 0.6, "wide": 0.2, "twigs": True, "most": 80},
                                              each=[{"height": 74, "scar": [-0.3, 0.45, 11.0]}, {"height": 80, "girth": 7.4, "live_top": 0.92, "tip": 0.4, "zones": [(0.92, 2.0, SILVER_WOOD)], "stubs": [8, 0.9, 3.0, 0.99]}, {"height": 62, "girth": 5.6, "bole": 0.4}])),
    "eastern_white_pine": ("conifer", "T", 3, tree(32, 0.9, WHITE_PINE_BARK, WHITE_PINE, bole=0.36, hold=0.8, stubs=[6, 0.2, 1.5],
                                                   crown={"profile": [(0.0, 0.6), (0.2, 1.0), (0.6, 0.9), (0.85, 0.75), (1.0, 0.45)], "wide": 0.2, "tier": 1.7, "per": 4.0, "ragged": 0.55, "rise": (-6.0, 14.0, 22.0, 48.0), "unruly": 9.0, "limb": 0.024, "bend": 1.6, "leader": 0.0, "closer": 0.2},
                                                   leaf={"inner": 0.25, "spread": 0.34, "sag": 0.05, "hang": 0.15, "habit": "plume", "size": 0.5, "flat": 0.45, "long": 0.42, "wide": 0.04, "cover": 1.7, "twigs": True, "count": 60000},
                                                   each=[{"height": 33}, {"height": 39, "girth": 1.1, "bole": 0.45, "crown": {"flag": (1.0, 0.4)}}, {"height": 26, "girth": 0.7, "bole": 0.28, "crown": {"profile": [(0.0, 0.7), (0.2, 1.0), (1.0, 0.3)], "wide": 0.18, "tier": 1.4}}])),
    "southern_pine": ("conifer", "T", 3, tree(26, 0.6, SOUTHERN_BARK, SOUTHERN, bole=0.62, hold=0.8, taper=0.75, flare=(0.2, 0.03), stubs=[4, 0.3, 1.0],
                                              crown={"profile": [(0.0, 0.6), (0.4, 1.0), (0.8, 0.85), (1.0, 0.5)], "wide": 0.13, "tier": 0.9, "per": 3.0, "ragged": 0.4, "rise": (0.0, 30.0, 30.0, 60.0), "limb": 0.03, "bend": 1.5, "leader": 0.0},
                                              leaf={"inner": 0.4, "spread": 0.3, "sag": -0.3, "habit": "out", "size": 0.55, "flat": 0.9, "long": 0.6, "wide": 0.04, "cover": 0.8, "twigs": True, "count": 36000},
                                              each=[{"height": 27}, {"height": 22, "bole": 0.55, "lean": 0.03}, {"height": 30, "girth": 0.7, "bole": 0.7, "crown": {"wide": 0.11}}])),
    "mexican_pine": ("conifer", "T", 3, tree(25, 0.7, MEXICAN_BARK, MEXICAN, bole=0.4, hold=0.8, taper=0.8, stubs=[4, 0.2, 1.2],
                                             crown={"profile": [(0.0, 0.6), (0.3, 1.0), (0.75, 0.9), (1.0, 0.5)], "wide": 0.19, "tier": 1.1, "per": 3.0, "ragged": 0.4, "rise": (-5.0, 30.0, 25.0, 55.0), "limb": 0.03, "bend": 1.5, "leader": 0.0},
                                             leaf={"inner": 0.35, "spread": 0.32, "sag": -0.25, "habit": "weep", "size": 0.55, "flat": 0.9, "long": 0.7, "wide": 0.04, "cover": 0.9, "twigs": True, "count": 40000},
                                             each=[{"height": 26}, {"height": 21, "bole": 0.32}, {"height": 30, "girth": 0.85, "bole": 0.48}])),
    "bald_cypress": ("conifer", "T", 3, tree(28, 1.1, CYPRESS_BARK, CYPRESS_LEAF, bole=0.32, hold=0.62, taper=0.8, flare=(1.5, 0.075), flutes=7, knees=[8, 4.0, 1.3],
                                             crown={"whorled": False, "profile": [(0.0, 0.7), (0.3, 1.0), (0.8, 0.9), (1.0, 0.55)], "wide": 0.2, "tier": 1.2, "per": 3.4, "ragged": 0.4, "rise": (-6.0, 4.0, 14.0, 34.0), "limb": 0.026, "leader": 0.0},
                                             leaf={"inner": 0.25, "spread": 0.34, "sag": 0.15, "hang": 0.3, "habit": "droop", "flat": 0.45, "cover": 1.0, "count": 46000, "long": 0.26, "wide": 0.045, "size": 0.45, "twigs": True},
                                             moss=[3.2, 3.0, SPANISH_MOSS, 0.07],
                                             each=[{"height": 29}, {"height": 22, "girth": 0.8, "crown": {"profile": [(0.0, 0.8), (0.15, 1.0), (1.0, 0.1)], "wide": 0.17, "leader": 0.6}, "knees": [5, 3.0, 0.9]}, {"height": 34, "girth": 1.4, "bole": 0.42, "knees": [10, 5.0, 1.5]}])),
    "tamarack": ("conifer", "T", 3, tree(13, 0.24, TAMARACK_BARK, TAMARACK, bole=0.14, wave=0.008, flare=(0.25, 0.04), stubs=[6, 0.04, 0.5],
                                         crown={"profile": [(0.0, 0.8), (0.15, 1.0), (1.0, 0.04)], "wide": 0.14, "tier": 0.42, "per": 2.6, "ragged": 0.45, "gaps": 0.12, "rise": (-12.0, 4.0, 12.0, 30.0), "leader": 0.5},
                                         leaf={"inner": 0.1, "spread": 0.24, "sag": 0.25, "hang": 0.25, "habit": "any", "size": 0.14, "flat": 0.7, "long": 0.12, "wide": 0.014, "cover": 1.1, "twigs": True, "count": 46000, "contrast": 1.1},
                                         each=[{"height": 14}, {"height": 9, "girth": 0.16, "lean": 0.04}, {"height": 17, "girth": 0.3, "bole": 0.22}])),
    "pinyon_pine": ("conifer", "M", 4, tree(5.5, 0.34, PINYON_BARK2, PINYON, bole=0.12, hold=0.85, taper=0.6, kinks=0.1, lean=0.04, flare=(0.3, 0.06), dense=1.4,
                                            crown={"whorled": False, "profile": [(0.0, 0.65), (0.2, 1.0), (0.6, 1.0), (0.85, 0.85), (1.0, 0.65)], "wide": 0.5, "tier": 0.4, "per": 5.0, "ragged": 0.4, "rise": (-8.0, 34.0, 26.0, 66.0), "unruly": 13.0, "limb": 0.035, "bend": 0.8, "leader": 0.0},
                                            leaf={"inner": 0.2, "spread": 0.5, "sag": -0.25, "habit": "out", "size": 0.22, "flat": 0.9, "long": 0.13, "wide": 0.02, "cover": 2.6, "twigs": True, "twig_wide": 0.014, "count": 48000},
                                            each=[{"height": 5.5}, {"height": 3.6, "girth": 0.22, "bole": 0.06, "crown": {"wide": 0.6}}, {"height": 7.5, "girth": 0.45, "bole": 0.2, "crown": {"wide": 0.42}, "lean": -0.08}, {"height": 4.6, "bole": 0.16, "lean": 0.12, "crown": {"wide": 0.55, "ragged": 0.5}}])),
    "juniper_tree": ("juniper_conifer", "M", 4, {**plants.gum(5.0, 0.4, JUNIPER_BARK, JUNIPER, "round", 0.5, 0.26, 16, 44000, trunks=3, stems_spread=0.04, splay=0.34, lean=0.16, wave=0.1, gnarl=0.3, up=0.15, dense=1.5, dead=0.4, flare=0.35,
                                                     crown={"clump": 0.1, "points": 2000, "shell": 0.7, "from": 0.75},
                                                     leaf={"shape": "needle", "habit": "any", "long": 0.075, "wide": 0.022, "spread": 0.024, "odd": None}),
                                         "each": [{"dead_limbs": 1}, {"dead_limbs": 2, "height": 4.0}, {"dead_limbs": 0, "height": 6.5, "trunks": 1, "crown": {"shape": "tall", "wide": 0.36}}, {"dead_limbs": 3, "height": 3.4}]}),
    "conifer_snag": ("dead_conifer", "T", 6, {**SNAG, "each": [
        {"height": 28, "girth": 0.7, "snap": 0.92, "stubs": [34, 0.25, 2.6, 0.9]},
        {"height": 15, "girth": 0.9, "hold": 0.9, "snap": 0.55, "bark": BARK_LEFT, "stubs": [6, 0.2, 0.9, 0.5]},
        {"height": 19, "girth": 0.38, "bark": CHAR_LEFT, "dead_wood": CHARRED["colours"], "stubs": [20, 0.3, 1.6, 0.95], "lean": 0.02, "kinks": 0.025},
        {"height": 21, "girth": 0.45, "bole": 0.25, "crown": {"profile": [(0.0, 0.8), (0.2, 1.0), (1.0, 0.15)], "wide": 0.18, "tier": 0.8, "per": 2.6, "ragged": 0.6, "gaps": 0.2, "rise": (-34.0, -18.0, 0.0, 12.0), "limb": 0.028, "bare": True}, "stubs": [6, 0.08, 0.8], "twiggy": 1.0},
        {"height": 13, "girth": 0.42, "snap": 0.85, "lean": 0.05, "sweep": 0.16, "bark": BARK_LEFT, "stubs": [14, 0.2, 1.4, 0.8]},
        {"height": 30, "girth": 0.95, "snap": 0.8, "zones": [(0.0, 0.3, CHARRED)], "stubs": [18, 0.4, 3.4, 0.78]},
    ]}),
    "krummholz": ("krummholz_mat", "M", 4, {"height": 0.9, "wide": 4.0, "bark": BLACK_SPRUCE_BARK, "leaf": {"colours": KRUMMHOLZ, "count": 34000, "tufts": 1300, "long": 0.1, "wide": 0.016, "size": 0.12, "odd": [(0.02, DEAD_NEEDLE, "any")]},
                                        "each": [{"flags": [(0.2, _flag(2.6))]}, {"height": 0.6, "wide": 4.6, "flags": []}, {"height": 1.1, "wide": 3.6, "flags": [(-0.05, _flag(1.7, 0.1)), (0.25, _flag(3.0, 0.06, 0.7))]},
                                                 {"height": 0.8, "wide": 3.0, "flags": [(0.15, _flag(2.0, 0.12))]}]}),
}
PAINTERS = {
    "conifer": {"grow": conifer, "sway": 0.01, "lies": False},
    "dead_conifer": {"grow": conifer, "sway": 0.002, "lies": False},
    "juniper_conifer": {"grow": juniper, "sway": 0.006, "lies": False},
    "krummholz_mat": {"grow": krummholz, "sway": 0.004, "lies": False},
}
