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
  crown; flare [how much wider at the ground, the share of the height the swelling dies out over]; flutes,
  how many buttress ribs stand round the foot; lean, wave, sweep, how far from straight; nod, the metres of
  leader that droop over; snap, the share of the height the stem is broken off at; live_top, the share of
  the height live boughs reach (a dead spike stands above).
  crown: profile, the bough length at each height from the lowest bough (0) to the top (1) as a share of
  the longest; wide, the longest bough as a share of the height; tier, metres between tiers; per, boughs to
  a tier; ragged, how unequal the boughs are; gaps, the share of boughs missing; rise, the bough's angle
  [low in the crown at the stem, low at its tip, high at the stem, high at its tip]; bend, how late along
  the bough it turns from the one to the other; limb, a bough's thickness as a share of its length; dead,
  the share of the lowest boughs that are bare.
  stubs [how many, from what share of the height, how long]: dead limb stubs on the bole.
  leaf: colours; long and wide, a stroke's size (a stroke stands for a spray of needles); count, about how
  many strokes in all; size, a tuft's radius, and flat, how flat it is; inner, the share of the bough next
  the stem that is bare; spread, half the fan's width as a share of the bough's length; sag, how the fan's
  sides fall away (metres down per metre out; less than 0, they lift); hang, the metres its branchlets hang
  below it; habit, which way strokes point (out from the tuft's middle, along the branchlet, droop, hang, up,
  any); cover, how thickly tufts are set; twigs, whether each tuft's branchlet is drawn.
  bark: colours, and marks [(kind, colours, how many to a square metre, [long], [wide])] where a kind is
  "line" (a furrow or ridge up the stem), "cross" (a crack across it) or "plate".
  zones [(from, to, bark)]: stretches of the stem (shares of the height) with other bark: a charred foot, a
  silver dead top.
  moss [strands to a metre of bough, how long, colours]; knees [how many, how far out, how tall].
  each: a list of settings, one for each picture in turn, laid over the kind's own: so a kind's pictures
  are a young tree, an old one, a leaning one, as it says."""
import numpy as np

import plants
import wood
from paint import Plant
from wood import SKY, SUN

SUN_FLAT = SUN[:2] / np.linalg.norm(SUN[:2])
SILVER_WOOD = {"colours": [(84, 82, 80), (150, 148, 142), (208, 206, 198)],
               "marks": [("line", [(60, 58, 56), (110, 108, 104)], 5.0, (0.4, 1.6), (0.012, 0.03)), ("line", [(226, 224, 216)], 2.0, (0.3, 1.0), (0.012, 0.025))]}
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
    edge = spec.get("zone_edge", 0.0)
    for n in range(len(points) - 1):
        bark = _bark_at(spec, stem.u[n] + edge * np.sin(n * 1.7))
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
                else:  # plate
                    half = min(broad, radius * (1.0 - abs(off)))
                    run = min(run, max(centre[1], 0.0) * 1.9)
                    if half > 0.0 and run > 0.0:
                        plant.disc(z + 1e-4, centre, half, colour, sides=6, squash=run / (2.0 * half), turn=np.arctan2(way[n][0], way[n][1]) + rng.normal(0.0, 0.08))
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
        wide = half * (1.0 - rows ** 2.2) ** 0.8 * (1.0 + 0.4 * (1.0 - rows) ** 3)
        middle = x + shift[0] + lean * rows
        ys = high * rows
        lit = rng.uniform(0.75, 1.0)
        plant.polygon(z, np.concatenate([np.stack([middle - wide, ys], 1), np.stack([middle + wide, ys], 1)[::-1]]), _ramp(bark, 0.2) * lit)
        plant.polygon(z + 1e-4, np.concatenate([np.stack([middle - wide * 0.92, ys], 1), np.stack([middle + wide * 0.1, ys], 1)[::-1]]), _ramp(bark, 0.62) * lit)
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
            count = int(per) + (rng.uniform() < per - int(per))
            turn += rng.uniform(0.6, 2.2)
            for k in range(count):
                if rng.uniform() < crown.get("gaps", 0.0):
                    continue
                facing = turn + 6.283 * (k + rng.uniform(-0.3, 0.3)) / max(count, 1)
                length = crown["wide"] * height * float(profile(t)) * (1.0 - ragged * rng.uniform(0.0, 1.0) ** 1.4) * (1.0 + 0.3 * ragged * (rng.uniform() < 0.12))
                if flag:
                    length *= float(np.clip(1.0 + flag[1] * np.cos(facing) * flag[0], 0.0, 1.6))
                if length < crown.get("least", 0.12):
                    continue
                at_y = y + rng.uniform(-0.3, 0.3) * crown["tier"]
                dead = rng.uniform() < crown.get("dead", 0.0) * (1.0 - t) ** 3
                if dead:
                    length *= rng.uniform(0.3, 0.75)
                start = rise[0] + (rise[2] - rise[0]) * t + rng.normal(0.0, crown.get("unruly", 6.0))
                tip = rise[1] + (rise[3] - rise[1]) * t + rng.normal(0.0, crown.get("unruly", 6.0))
                boughs.append(_bough(stem, at_y, facing, length, start, tip, crown.get("bend", 1.0), max(twig, min(length * crown.get("limb", 0.018), stem.radius(at_y) * 0.55)), twig, dead, t))
            y += crown["tier"] * rng.uniform(0.7, 1.3)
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
            boughs.append(_bough(stem, at_y, rng.uniform(0.0, 6.283), length, rng.uniform(-35.0, 30.0), rng.uniform(-50.0, 45.0), 1.0, thick, twig * 0.8, True, 0.0, blunt=rng.uniform(0.3, 0.8)))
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
        self.middle_z = float(np.median(places[:, 2]))
        self.half_z = max(float(size[2]) * 0.5, 1e-6)

    def light(self, places):
        return 0.72 * self._through(places, SUN) + 0.28 * self._through(places, np.array([0.0, 1.0, 0.0]))

    def _through(self, places, toward):
        depth = np.zeros(len(places))
        for n in range(1, 27):
            index = ((places + toward * (n * self.cell) - self.low) / self.cell).astype(int)
            inside = ((index >= 0) & (index < self.shape)).all(axis=1)
            index = np.clip(index, 0, self.shape - 1)
            depth += np.where(inside, self.grid[index[:, 0], index[:, 1], index[:, 2]], 0.0)
        return np.exp(-depth * self.thick)


def _tuft_count(bough, leaf):
    long = bough["long"] * (1.0 - leaf.get("inner", 0.25))
    area = long * (1.3 * leaf.get("spread", 0.25) * bough["long"] + leaf["size"] + leaf.get("hang", 0.0) * 0.6)
    return max(1, int(round(leaf.get("cover", 1.0) * area / (2.5 * leaf["size"] ** 2))))


def _foliage(rng, boughs, leaf, height):
    """Every stroke of the crown: where it starts, which way and how far it runs, and how lit it is within
    its own tuft. Also the branchlets that carry the tufts."""
    live = [bough for bough in boughs if not bough["dead"]]
    counts = [_tuft_count(bough, leaf) for bough in live]
    if not live:
        return None
    per = int(np.clip(round(leaf.get("count", 30000) / max(sum(counts), 1)), 3, leaf.get("most", 60)))
    size, flat = leaf["size"], leaf.get("flat", 0.6)
    inner = leaf.get("inner", 0.25)
    habit = leaf.get("habit", "along")
    starts, ends, locals_, twigs = [], [], [], []
    for bough, count in zip(live, counts):
        u = rng.uniform(0.0, 1.0, count) ** leaf.get("tipward", 0.8)
        u[0] = 1.0  # every bough ends in a tuft
        s = inner + (1.0 - inner) * u
        fan = leaf.get("spread", 0.25) * bough["long"] * (1.0 - u) ** 0.6 * np.minimum(1.0, 0.35 + u * 3.0)
        out = rng.uniform(-1.0, 1.0, count) * fan
        low = rng.uniform(0.0, 1.0, count) ** 0.7
        drop = -leaf.get("sag", 0.0) * np.abs(out) - leaf.get("hang", 0.0) * low * (0.4 + 0.6 * np.sin(np.pi * np.clip(u, 0.0, 1.0) ** 0.7))
        on_bough = _along(bough, s)
        centre = on_bough + bough["side"] * out[:, None] + np.array([0.0, 1.0, 0.0]) * drop[:, None]
        centre[:, 1] = np.maximum(centre[:, 1], size * flat * 0.6)
        if leaf.get("twigs", False):
            back = _along(bough, s - 0.12 - 0.5 * np.abs(out) / max(bough["long"], 1e-6))
            for k in range(count):
                middle = (back[k] + centre[k]) * 0.5
                middle[1] = min(back[k][1], centre[k][1]) + abs(back[k][1] - centre[k][1]) * 0.2
                twigs.append((centre[k][2] - 1e-3, [back[k][:2], middle[:2], centre[k][:2]]))
        off = rng.normal(0.0, 1.0, (count, per, 3))
        start = centre[:, None, :] + off * np.array([size, size * flat, size]) * (0.35 if habit == "out" else 1.0)
        start[..., 1] = np.maximum(start[..., 1], 0.02)
        if habit == "out":
            angle = np.arctan2(off[..., 1] * flat, off[..., 0]) + rng.normal(0.0, 0.3, (count, per))
        elif habit == "hang":
            angle = rng.normal(-np.pi / 2, 0.3, (count, per))
        elif habit == "up":
            angle = rng.normal(np.pi / 2, 0.5, (count, per))
        elif habit == "any":
            angle = rng.uniform(0.0, 6.283, (count, per))
        else:  # along the branchlet, away from the stem
            tip = _along(bough, s + 0.1) - _along(bough, s - 0.1)
            run = (centre - on_bough)[:, :2] * 1.2 + tip[:, :2] / np.maximum(np.linalg.norm(tip[:, :2], axis=1, keepdims=True), 1e-6) * size
            # a bough coming at the eye shows its branchlets going out to both sides
            run[:, 0] += np.where(rng.uniform(0.0, 1.0, count) < 0.5, -1.0, 1.0) * abs(bough["way"][2]) * size * 0.8
            angle = np.arctan2(run[:, 1], run[:, 0])[:, None] + rng.normal(0.0, 0.55, (count, per))
            if habit == "droop":
                angle = np.where(np.cos(angle) >= 0.0, angle - 0.6, angle + 0.6)
        long = leaf["long"] * rng.uniform(0.6, 1.15, (count, per))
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
        s = rng.uniform(0.15, 1.0, count)
        hung = rng.uniform(0.25, 1.0, count) ** 1.3 * long * np.sin(np.pi * s ** 0.8 * 0.92 + 0.15)
        for piece in range(3):  # a strand is three strokes, end to end, swaying
            at = _along(bough, s) + bough["side"] * rng.normal(0.0, 0.12, count)[:, None]
            at[:, 1] -= hung * piece / 3.0
            at[:, 0] += rng.normal(0.0, 0.04, count) * piece
            at[:, 1] = np.maximum(at[:, 1], 0.05)
            starts.append(at)
            ends.append(np.stack([rng.normal(0.0, 0.05, count), -np.minimum(hung / 2.6, at[:, 1] - 0.03)], axis=1))
    if not starts:
        return None
    return {"at": np.concatenate(starts), "run": np.concatenate(ends)}


def _paint_strokes(plant, rng, strokes, colours, wide, shade, shift, vary=0.07, odd=None, dim=1.0):
    places = strokes["at"]
    count = len(places)
    lit = shade.light(places)
    if "within" in strokes:
        lit = lit * (0.3 + 0.7 * strokes["within"])
    lit = lit / max(np.percentile(lit, 96), 1e-6)
    lit = np.clip(lit * dim + rng.normal(0.0, 0.06, count), 0.0, 1.0)
    paint = _ramp(colours, lit) * rng.normal(1.0, vary, (count, 1))
    back = np.clip((shade.middle_z - places[:, 2]) / shade.half_z, 0.0, 1.0)[:, None] * 0.24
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
    for bough in boughs:
        points = bough["points"]
        colours = (spec.get("dead_wood") or SILVER_WOOD["colours"]) if bough["dead"] else spec["bark"]["colours"]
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
    _paint_stem(plant, rng, stem, spec, light, at)
    if spec.get("knees"):
        _knees(plant, rng, spec, at)
    _paint_boughs(plant, rng, boughs, spec, shade, at)
    if strokes is not None:
        dark = np.array(spec["bark"]["colours"][0], np.float64)
        for z, points in strokes["twigs"]:
            plant.line(z + at[1], np.array(points) + [at[0], 0.0], leaf.get("twig_wide", 0.02 + 0.0008 * height), dark * (1.25 if z > 0 else 1.0))
        _paint_strokes(plant, rng, strokes, leaf["colours"], leaf["wide"], shade, at, leaf.get("vary", 0.07), leaf.get("odd"))
        if moss is not None:
            _paint_strokes(plant, rng, moss, spec["moss"][2], spec["moss"][3] if len(spec["moss"]) > 3 else 0.05, shade, at, 0.05, dim=1.15)


# ---- bark ----

def bark(colours, *marks):
    return {"colours": colours, "marks": list(marks)}


SPRUCE_BARK = bark([(50, 42, 40), (96, 84, 78), (142, 128, 118)], ("plate", [(120, 106, 98), (76, 66, 62), (150, 136, 124)], 16.0, (0.06, 0.16), (0.03, 0.06)), ("cross", [(40, 34, 32)], 8.0, (0.04, 0.1), (0.008, 0.016)))
PONDEROSA_BARK = bark([(112, 60, 34), (192, 122, 68), (236, 178, 112)], ("plate", [(214, 150, 88), (226, 164, 100), (180, 110, 62), (240, 190, 124)], 4.5, (0.35, 0.9), (0.08, 0.17)),
                      ("line", [(38, 26, 22), (56, 36, 28)], 7.0, (0.4, 1.3), (0.02, 0.045)), ("cross", [(44, 30, 24)], 4.0, (0.08, 0.2), (0.015, 0.03)))

# ---- foliage: dark, middle, sunlit ----
WHITE_SPRUCE = [(14, 32, 30), (42, 76, 62), (106, 140, 108)]
PONDEROSA = [(24, 38, 22), (68, 94, 50), (142, 162, 96)]


def tree(height, girth, bark, leaves, **more):
    """A conifer's settings: the usual ones, with whatever this kind says laid over them."""
    spec = {
        "height": height, "girth": girth, "bole": 0.1, "bark": bark, "dense": 1.0,
        "crown": {"profile": [(0.0, 0.75), (0.12, 1.0), (1.0, 0.04)], "wide": 0.15, "tier": 0.45, "per": 4.0, "ragged": 0.25, "rise": (-12.0, 8.0, 25.0, 40.0), "limb": 0.016},
        "leaf": {"colours": leaves, "count": 34000, "long": min(max(0.2, height * 0.014), 0.8), "wide": min(max(0.04, height * 0.003), 0.16), "size": min(max(0.22, height * 0.016), 1.0), "flat": 0.5},
    }
    for key, value in more.items():
        if key in ("crown", "leaf"):
            spec[key].update(value)
        else:
            spec[key] = value
    return spec


KINDS = {
    "white_spruce": ("conifer", "T", 4, tree(20, 0.42, SPRUCE_BARK, WHITE_SPRUCE, bole=0.06,
                                             leaf={"inner": 0.2, "spread": 0.3, "sag": 0.25, "hang": 0.25, "habit": "droop", "cover": 1.6},
                                             each=[{"height": 21}, {"height": 17, "crown": {"wide": 0.18}}, {"height": 24, "bole": 0.14, "crown": {"wide": 0.12}}, {"height": 14, "bole": 0.03, "crown": {"wide": 0.19}}])),
    "ponderosa_pine": ("conifer", "T", 3, tree(32, 1.0, PONDEROSA_BARK, PONDEROSA, bole=0.45, hold=0.8, taper=0.8, stubs=[8, 0.25, 2.5],
                                               crown={"profile": [(0.0, 0.7), (0.3, 1.0), (0.75, 0.75), (1.0, 0.3)], "wide": 0.16, "tier": 1.3, "per": 2.6, "ragged": 0.4, "rise": (-15.0, 25.0, 25.0, 55.0), "limb": 0.03, "bend": 1.6},
                                               leaf={"inner": 0.35, "spread": 0.3, "sag": -0.3, "habit": "out", "size": 0.55, "flat": 0.85, "long": 0.55, "wide": 0.05, "cover": 0.55, "twigs": True, "count": 30000})),
}
PAINTERS = {
    "conifer": {"grow": conifer, "sway": 0.01, "lies": False},
}
