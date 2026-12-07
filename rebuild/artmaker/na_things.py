"""The rocks, fallen timber and animal works of North America that Australia's do not cover: ice-carried boulders, scree, lava, canyon stone, conifer logs, driftwood and mounds.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). PAINTERS names any painter of this module's own that the shared ones do not cover:
name -> {"grow": function(rng, spec) giving something with paint(wide, high), "sway": how far its top leans in
a breeze as a share of its height, "lies": True for a thing that lies on the ground and takes its slope}.

Everything here is a lit solid (solid.py), built the way the real thing is made. The ice left boulders
standing on the ground it scraped bare, each of whatever rock it had picked up, their corners knocked off
but not rounded away; it ground the Shield's bedrock into low whalebacks, smooth where it rode up and
torn into steps where it pulled away; and it dumped hummocks of everything from flour to boulders. Frost
breaks cliffs into scree that lies at the angle it slid to rest at, the big blocks furthest down. Lava is
of two kinds: aa, a heap of spiny clinker with plates of its own crust tipped up in it, and pahoehoe,
a skin that swelled out in toes and wrinkled into ropes. The Colorado Plateau's soft banded beds stand
as hoodoos where a hard bed caps them, and its dune sandstone as bare domes, every dune's sloping
layers showing. Desert granite weathers to rounded piles, varnished brown on the outside and pale where
a flake has come off. Tropical limestone is eaten by the rain into dark teeth full of holes. A Pacific
conifer lies for centuries, and the next forest starts on its back. Northern spruce and pine are poles
and fall across each other. The sea strips logs to silver and throws them up the beach. Beavers heap
peeled sticks and mud; prairie dogs ring their holes with tamped earth; harvester ants roof theirs
with gravel in a disc they keep bare, and thatch ants with twigs. (What each was checked against is in
the helper's report; sizes are the real things' sizes.)

Which form a picture takes goes by its number, as in stone.py, and forms that lean do so both ways."""
import numpy as np

import solid as lit
import timber
from solid import Solid, cloud, dabs, frame_along, material, mix, noise, ramp, turned
from stone import _rgb, _speckle, basalt, block, carpet, cobble, granite, quartz

UP = np.array([0.0, 1.0, 0.0])


def _level(p, up, size, seed):
    """Noise that changes only with `up` (n,): the same all along a bed."""
    flat = np.zeros((len(up), 3))
    flat[:, 1] = up
    return noise(flat, size, seed)


def _crusts(colour, p, n, amount, seed, crusts, size=0.2, sides=0.5):
    """Lichen as it grows on rock that has stood in the open since the ice left: round crusts from a
    finger to two hands across, each colony one colour, thick on the tops and thinner down the faces."""
    amount = np.asarray(amount, np.float64)
    blotch = cloud(p, size, seed, 2) * 0.7 + noise(p, size * 0.35, seed + 1.0) * 0.3
    where = ramp(n[:, 1], -0.5, 0.5) * (1.0 - sides) + sides
    grows = ramp(blotch, 0.72 - 0.26 * amount, 0.745 - 0.26 * amount) * (amount > 0.0) * where * ramp(cloud(p, size * 5.0, seed + 4.0), 0.3, 0.5)
    pick = (dabs(p, size * 2.2, seed + 2.0) * len(crusts)).astype(int) % len(crusts)
    return mix(colour, np.array(crusts, np.float64)[pick] * (0.9 + 0.2 * dabs(p, 0.04, seed + 3.0))[:, None], grows * 0.85)


def _plane(radii, way, far):
    """A cut given in metres in the lump's own frame (off beyond `far` along `way`), as Solid.stone wants it."""
    way = np.asarray(way, np.float64)
    scaled = way / np.linalg.norm(way) * np.asarray(radii, np.float64)
    return (scaled / np.linalg.norm(scaled), far / np.linalg.norm(scaled), None)


def _toned(look, rng, spread=0.05):
    return {**look, "tone": look.get("tone", 1.0) * rng.normal(1.0, spread)}


# ---- stone the ice moved ----

@material(tone=1.0, band=0.0, pink=0.0, dark=0.0, lichen=0.5, stain=0.3)
def carried(p, own, n, s):
    """An erratic's rock: grey granite, coarse and speckled, or with `band` gneiss, striped light and dark
    across the block's own upright in folds; `pink` and `dark` are other rocks the ice picked up. All of
    it blotched with lichen: grey and black crusts, yellow-green map lichen, a little orange on top."""
    colour = mix(mix(_rgb(172, 170, 166), _rgb(196, 164, 148), s["pink"]), _rgb(116, 116, 122), s["dark"])
    colour = colour * (0.92 + 0.16 * cloud(p, 0.9, 1.0))[:, None]
    colour = mix(colour, _rgb(84, 82, 86), ramp(noise(p, 0.028, 2.0), 0.66, 0.72) * 0.4)      # black mica
    colour = mix(colour, _rgb(230, 226, 218), ramp(noise(p, 0.045, 3.0), 0.7, 0.78) * 0.35)   # feldspar
    fold = own[:, 1] + 0.1 * np.sin(own[:, 0] / 0.3 + 4.0 * noise(own, 0.7, 4.0)) + 0.05 * noise(own, 0.2, 5.0)
    stripe = _level(p, fold, 0.085, 6.0) * 0.6 + _level(p, fold, 0.022, 7.0) * 0.4
    banded = mix(_rgb(86, 88, 96), mix(_rgb(216, 212, 204), _rgb(214, 176, 160), s["pink"]), ramp(stripe, 0.42, 0.56))
    colour = mix(colour, banded * (0.94 + 0.12 * dabs(p, 0.05, 8.0))[:, None], s["band"] * 0.72)
    # rain-darkened top, and rust weeping from a seam
    colour = mix(colour, colour * _rgb(0.8, 0.8, 0.82), ramp(n[:, 1], 0.45, 0.9) * ramp(cloud(p, 0.5, 9.0), 0.4, 0.6) * 0.6)
    run = ramp(cloud(p * np.array([1.0, 0.1, 1.0]), 0.12, 10.0, 2), 0.6, 0.72) * ramp(cloud(p, 0.8, 11.0), 0.5, 0.65) * ramp(-n[:, 1], -0.6, -0.1)
    colour = mix(colour, _rgb(150, 110, 84), run * s["stain"])
    colour = _crusts(colour, p, n, s["lichen"], 12.0, [(204, 204, 192), (176, 180, 126), (190, 194, 180), (92, 90, 88), (160, 170, 150), (198, 200, 188), (196, 152, 92)], 0.17, 0.4)
    colour = _crusts(colour, p, n, s["lichen"] * 0.8, 17.0, [(178, 182, 128), (206, 206, 196), (96, 92, 88), (200, 202, 190)], 0.07, 0.5)
    return colour * (s["tone"] * _speckle(p, 13.0, 0.05))[:, None], cloud(p, 0.14, 14.0, 2) * 0.016 + cloud(p, 0.55, 15.0, 2) * 0.05


def _erratic(solid, rng, x, r, look, shape, z=0.0, sink=0.06, tilt=None, flat=None):
    """One boulder the ice dropped, half-width r, sitting on the ground and hardly in it. `shape`: round
    (rolled far in the ice), angular (plucked near by) or between. Gives back (x, top, r)."""
    high = flat or {"round": rng.uniform(0.66, 0.84), "between": rng.uniform(0.68, 0.9), "angular": rng.uniform(0.6, 0.88)}[shape]
    half = np.array([r * rng.uniform(1.0, 1.25), r * high, r * rng.uniform(0.82, 1.0)])
    tilt = rng.normal(0.0, 0.14) if tilt is None else tilt
    y = half[1] * (1.0 - 2.0 * sink) + abs(np.sin(tilt)) * half[0] * 0.45
    frame = turned(rng.uniform(0.0, 3.14), tilt, rng.normal(0.0, 0.08))
    mine = _toned(look, rng, 0.04)
    if shape == "round":   # an egg, a little lopsided, with one or two worn flats that do not face the eye
        cuts = []
        for n in range(int(rng.integers(1, 4))):
            way = rng.normal(0.0, 1.0, 3)
            way /= np.linalg.norm(way)
            if (frame @ (way / half))[2] > 0.0:
                way = -way
            cuts.append((way, rng.uniform(0.86, 0.97), None))
        solid.stone((x, y, z), half, carried, frame, cuts, mine)
        for n in range(int(rng.integers(2, 5))):   # the swells that make it lopsided
            way = rng.normal(0.0, 1.0, 3)
            way /= np.linalg.norm(way)
            solid.stone(np.array([x, y, z]) + frame @ (way * half * rng.uniform(0.3, 0.42)), half * rng.uniform(0.6, 0.7), carried, frame, [], mine)
    else:
        square = rng.uniform(1.34, 1.46) if shape == "between" else rng.uniform(1.6, 1.74)
        block(solid, rng, (x, y, z), half, carried, square, frame, 3, mine)
    return x, y + half[1], half[0]


def _chocks(solid, rng, x, wide, look, count):
    """The small stones a perched boulder was let down on."""
    for n in range(count):
        r = rng.uniform(0.07, 0.16) * max(wide, 0.6)
        block(solid, rng, (x + rng.uniform(-1.0, 1.0) * wide, r * 0.4, 0.35 + rng.uniform(0.0, 0.3)), (r * 1.3, r * 0.75, r), carried, rng.uniform(1.1, 1.4), turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.2)), 1,
              {**_toned(look, rng, 0.08), "band": float(rng.choice([0.0, 1.0])), "pink": float(rng.choice([0.0, 0.7]))})


def _rock_of(rng, look):
    """Each erratic came from somewhere else: its own rock."""
    kind = rng.choice(["granite", "granite", "gneiss", "gneiss", "pink", "dark"])
    return {**look, "band": 1.0 if kind == "gneiss" else 0.0, "pink": {"pink": 0.8, "gneiss": float(rng.choice([0.0, 0.5]))}.get(kind, 0.0), "dark": 0.8 if kind == "dark" else 0.0}


def _perched(solid, rng, spec, side):
    """A great angular block, as big as a shed, let down gently on the bare ground."""
    look = {**spec["look"], "band": 0.0}
    r = rng.uniform(1.25, 1.9)
    _erratic(solid, rng, 0.0, r, look, "angular", sink=0.02, tilt=side * rng.uniform(0.03, 0.16), flat=rng.uniform(0.72, 0.95))
    _chocks(solid, rng, 0.0, r * 1.15, look, int(rng.integers(3, 7)))


def _rolled(solid, rng, spec, side):
    """One well-rounded boulder, carried far."""
    look = {**spec["look"], "band": 0.0, "pink": float(rng.choice([0.0, 0.6]))}
    r = rng.uniform(0.6, 1.1)
    _erratic(solid, rng, 0.0, r, look, "round", sink=0.1)
    if rng.random() < 0.6:
        _erratic(solid, rng, side * r * rng.uniform(1.5, 2.1), r * rng.uniform(0.2, 0.34), _rock_of(rng, spec["look"]), "between", z=0.2)


def _banded(solid, rng, spec, side):
    """A block of gneiss tipped on its edge, its folded stripes standing at a slant."""
    look = {**spec["look"], "band": 1.0, "pink": float(rng.choice([0.0, 0.5]))}
    r = rng.uniform(0.8, 1.4)
    _erratic(solid, rng, 0.0, r, look, "between", sink=0.04, tilt=side * rng.uniform(0.3, 0.6), flat=rng.uniform(0.55, 0.7))
    _chocks(solid, rng, side * r * 0.5, r, look, int(rng.integers(1, 4)))


def _frost_split(solid, rng, spec, side):
    """An erratic the frost has split where it stands: three slices, leaning apart at the top."""
    look = _rock_of(rng, spec["look"])
    r = rng.uniform(1.0, 1.5)
    half = np.array([r * rng.uniform(1.0, 1.2), r * rng.uniform(0.75, 0.92), r * 0.9])
    square = rng.uniform(1.28, 1.42)
    frame = turned(rng.normal(0.0, 0.15), side * rng.normal(0.0, 0.05))
    marks = sorted([rng.uniform(-0.45, -0.1), rng.uniform(0.15, 0.5)])[:int(rng.integers(1, 3))]
    edges = [-9.0] + list(marks) + [9.0]
    for n in range(len(edges) - 1):
        lean = (n - (len(edges) - 2) * 0.5) * rng.uniform(0.05, 0.11)
        cuts = []
        if n > 0:
            cuts.append((np.array([-1.0, 0.0, 0.0]), -edges[n] / square - 0.012 / half[0], None))
        if n < len(edges) - 2:
            cuts.append((np.array([1.0, 0.0, 0.0]), edges[n + 1] / square - 0.012 / half[0], None))
        block(solid, rng, (lean * half[1] * 1.3, half[1] * 0.9 - abs(lean) * 0.2, 0.0), half, carried, square, frame @ turned(0.0, lean, rng.normal(0.0, 0.02)), 1, _toned(look, rng, 0.025), cuts=cuts)
    _chocks(solid, rng, 0.0, half[0] * 1.3, look, int(rng.integers(2, 5)))


def _trio(solid, rng, spec, side):
    """Two or three dropped together, no two the same rock or the same size."""
    r = rng.uniform(0.7, 1.1)
    x = -side * r * 1.2
    shapes = ["angular", "round", "between"]
    for n in range(int(rng.integers(2, 4))):
        mine = r * (1.0, 0.62, 0.4)[n] * rng.uniform(0.85, 1.1)
        x += side * mine * 1.1
        _erratic(solid, rng, x, mine, _rock_of(rng, spec["look"]), shapes[(n + int(rng.integers(0, 3))) % 3], z=0.12 * n, sink=rng.uniform(0.03, 0.12))
        x += side * mine * rng.uniform(1.15, 1.6)
    _chocks(solid, rng, 0.0, r * 2.0, spec["look"], int(rng.integers(1, 4)))


def _standing(solid, rng, spec, side):
    """A slab dropped on its end and still standing, a little off upright."""
    look = _rock_of(rng, spec["look"])
    r = rng.uniform(0.6, 0.85)
    half = np.array([r * rng.uniform(1.8, 2.3), r * rng.uniform(0.75, 0.95), r * 0.8])
    lean = side * rng.uniform(1.15, 1.42)   # its long axis stands up
    block(solid, rng, (0.0, half[0] * np.sin(abs(lean)) * 0.9, 0.0), half, carried, rng.uniform(1.34, 1.5), turned(rng.normal(0.0, 0.3), lean), 3, look)
    _erratic(solid, rng, -side * r * rng.uniform(1.6, 2.1), r * rng.uniform(0.35, 0.5), _rock_of(rng, spec["look"]), "between", z=0.2)
    _chocks(solid, rng, 0.0, r * 1.4, look, int(rng.integers(1, 4)))


def _table(solid, rng, spec, side):
    """A flat slab, and a smaller boulder the ice left sitting on it."""
    look = _rock_of(rng, spec["look"])
    r = rng.uniform(1.0, 1.5)
    x, top, wide = _erratic(solid, rng, 0.0, r, look, "angular", sink=0.05, tilt=side * rng.uniform(0.0, 0.07), flat=rng.uniform(0.34, 0.46))
    small = r * rng.uniform(0.28, 0.4)
    block(solid, rng, (-side * wide * rng.uniform(0.1, 0.45), top + small * 0.6, 0.1), (small * 1.3, small * 0.8, small), carried, rng.uniform(1.24, 1.45), turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.12)), 2, _rock_of(rng, spec["look"]))
    _chocks(solid, rng, 0.0, r * 1.3, look, int(rng.integers(1, 4)))


def _strewn(solid, rng, spec, side):
    """Small ones: knee-high stones of several rocks, strewn as the ice melted from under them."""
    x = -1.3
    for n in range(int(rng.integers(3, 6))):
        r = rng.uniform(0.2, 0.42)
        x += r
        _erratic(solid, rng, x, r, _rock_of(rng, spec["look"]), str(rng.choice(["round", "between", "angular"])), z=rng.normal(0.0, 0.15), sink=rng.uniform(0.05, 0.2))
        x += r * rng.uniform(1.2, 2.6)


# ---- the Shield ----

@material(tone=1.0, pink=0.5, lichen=0.5, polish=0.6, vein=0.0)
def shield(p, own, n, s):
    """The Canadian Shield's bedrock: pink granite and grey gneiss streaked through each other on a slant,
    with a white or pink vein crossing; ice-polished pale on its backs, and crusted with grey, black and
    green lichen wherever it has had ten thousand years to grow."""
    slant = p[:, 1] - 0.32 * p[:, 0] + 0.5 * noise(p, 1.6, 1.0) + 0.14 * noise(p, 0.45, 2.0)
    streak = _level(p, slant, 0.24, 3.0) * 0.55 + _level(p, slant, 0.06, 4.0) * 0.45 + (s["pink"] - 0.5) * 0.5
    colour = mix(_rgb(158, 158, 158), _rgb(206, 154, 136), ramp(streak, 0.4, 0.6))
    colour = mix(colour, _rgb(92, 92, 98), ramp(_level(p, slant, 0.03, 5.0), 0.7, 0.78) * 0.45 * (1.0 - 0.6 * s["pink"]))
    colour = colour * (0.93 + 0.14 * cloud(p, 0.8, 6.0))[:, None]
    colour = mix(colour, _rgb(84, 82, 86), ramp(noise(p, 0.028, 7.0), 0.68, 0.74) * 0.3)
    sheet = np.abs(noise(p, 3.2, 8.0 + 3.0 * float(s["vein"][0])) - 0.5)
    colour = mix(colour, mix(_rgb(234, 228, 220), _rgb(226, 170, 150), ramp(s["vein"], 0.5, 0.6)), ramp(sheet, 0.011, 0.006) * (s["vein"] > 0.0) * 0.9)
    # glacial polish on the backs: paler and smoother, in the patches the weather has not yet roughened
    shine = ramp(n[:, 1], 0.35, 0.85) * ramp(cloud(p, 0.9, 9.0), 0.38, 0.55) * s["polish"]
    colour = mix(colour, colour * 1.1 + 12.0, shine * 0.6)
    # scratches the ice left, running the way it went
    scratch = ramp(noise(p * np.array([0.03, 1.0, 1.0]), 0.02, 10.0), 0.7, 0.8) * ramp(cloud(p, 0.7, 11.0), 0.5, 0.62)
    colour = colour * (1.0 - 0.1 * scratch)[:, None]
    # black where water seeps down the steep sides
    run = ramp(cloud(p * np.array([1.0, 0.1, 1.0]), 0.13, 12.0, 2), 0.56, 0.7) * ramp(cloud(p, 0.9, 13.0), 0.45, 0.62) * ramp(-n[:, 1], -0.55, -0.1)
    colour = mix(colour, _rgb(62, 60, 60), run * 0.6)
    colour = _crusts(colour, p, n, s["lichen"], 14.0, [(196, 198, 186), (150, 162, 138), (86, 84, 80), (188, 190, 178), (172, 178, 128), (200, 200, 190)], 0.13, 0.3)
    colour = _crusts(colour, p, n, s["lichen"] * 0.8, 19.0, [(84, 82, 78), (200, 200, 190), (160, 170, 140), (192, 194, 182)], 0.06, 0.4)
    return colour * (s["tone"] * _speckle(p, 15.0, 0.04))[:, None], cloud(p, 0.2, 16.0, 2) * 0.012 * (1.0 - 0.5 * shine) + cloud(p, 0.8, 17.0, 2) * 0.05 - 0.004 * scratch


def _cushion(solid, rng, at, wide, tone=0.9):
    """Moss, and the first soil, in a crack or a hollow of bare rock: `at` is on the rock's face."""
    solid.stone(at, (wide, wide * rng.uniform(0.3, 0.5), wide * 0.3), timber.moss, turned(rng.uniform(-0.3, 0.3), rng.normal(0.0, 0.15)), [], {"tone": tone * rng.uniform(0.95, 1.25)})


class _Back:
    """Where a whaleback's surface is: top(x) its height there, face(x, share) the point on the side
    toward the eye at that share of its height."""

    def __init__(self, centre, radii):
        self.centre, self.radii = centre, radii

    def top(self, x):
        return self.centre[1] + self.radii[1] * np.sqrt(max(1.0 - ((x - self.centre[0]) / self.radii[0]) ** 2, 0.0))

    def face(self, x, share):
        y = max(self.top(x) * share, 0.02)
        inside = 1.0 - ((x - self.centre[0]) / self.radii[0]) ** 2 - ((y - self.centre[1]) / self.radii[1]) ** 2
        return np.array([x, y, self.centre[2] + self.radii[2] * np.sqrt(max(inside, 0.0))])


def _whaleback(solid, rng, x, wide, high, deep, look, side, joints, plucked=0, z=0.0, steep=1.0, shell=True):
    """One ice-smoothed back of bedrock: a long low swell, cut through by a few joints that stand nearly
    upright, with moss in them, and with part of a thin outer sheet still lying on it, ending in a low
    step. With `plucked`, that many joint blocks at its lee end (the end `side` points to) have been
    pulled out by the ice, leaving steps."""
    under = high * rng.uniform(1.6, 2.6) / steep
    centre = np.array([x, -under, z])
    radii = np.array([wide / np.sqrt(1.0 - (under / (under + high)) ** 2), under + high, deep])
    frame = turned(0.0, side * rng.uniform(0.0, 0.03))
    marks = np.sort(rng.uniform(-0.75, 0.75, joints)) if joints else np.array([])
    if plucked:   # the lee end is all joints
        marks = np.sort(np.concatenate([marks[marks * side < 0.25], side * np.linspace(0.36, 0.66, plucked) + rng.normal(0.0, 0.03, plucked)]))
    planes = []   # each joint: the way it faces and how far along that it lies from the middle, metres
    lean = rng.normal(0.0, 0.16)   # one set of joints: they lean together
    for mark in marks:
        way = np.array([1.0, lean + rng.normal(0.0, 0.05), rng.normal(0.0, 0.22)])
        way /= np.linalg.norm(way)
        planes.append((way, float(way @ np.array([mark * wide, under + high * 0.5, 0.0]))))
    gap = rng.uniform(0.025, 0.05)
    inside = []
    if plucked:   # nothing shows behind the steps but the steps
        way, far = planes[len(planes) - plucked if side > 0 else plucked - 1]
        inside = [_plane(radii, side * way, side * far - 0.06)]
    solid.stone(centre - np.array([0.0, 0.03, 0.1]), radii * 0.975, shield, frame, inside, {**look, "tone": look.get("tone", 1.0) * 0.42, "lichen": 0.0})   # what shows down the joints
    for n in range(len(planes) + 1):
        cuts = []
        if n > 0:
            cuts.append(_plane(radii, -planes[n - 1][0], -planes[n - 1][1] - gap * 0.5))
        if n < len(planes):
            cuts.append(_plane(radii, planes[n][0], planes[n][1] - gap * 0.5))
        order = (len(planes) - n if side < 0 else n) - (len(planes) - plucked)   # which step down from the body this piece is
        if plucked and order > 0:
            step = 1.0 - 0.2 * order - rng.uniform(0.02, 0.1) if order < plucked else rng.uniform(0.12, 0.3)
            cuts.append(_plane(radii, UP + rng.normal(0.0, 0.05, 3), under + high * step))
            cuts.append(_plane(radii, np.array([0.0, 0.2, 1.0]), deep * rng.uniform(0.7, 0.92)))
        solid.stone(centre + np.array([0.0, rng.normal(0.0, 0.012), 0.0]), radii, shield, frame, cuts, _toned(look, rng, 0.03))
    back = _Back(centre, radii)
    if shell and not plucked:   # what is left of the sheet that lay on it: it ends in a step a hand high
        way = np.array([rng.choice([-1.0, 1.0]) * rng.uniform(0.5, 1.0), rng.uniform(-0.1, 0.5), rng.uniform(-0.5, 0.3)])
        thick = rng.uniform(0.05, 0.1)
        solid.stone(centre, radii + thick, shield, frame, [_plane(radii, way, rng.uniform(-0.1, 0.35) * wide)], _toned(look, rng, 0.03))
    for mark in marks:   # moss along the joints
        at = x + mark * wide
        for n in range(int(rng.integers(0, 3))):
            _cushion(solid, rng, back.face(at + rng.normal(0.0, 0.02), rng.uniform(0.1, 0.8)), rng.uniform(0.06, 0.14))
    return back


def _on_the_back(solid, rng, back, x, wide, look, erratics=1, moss=2):
    for n in range(moss):
        _cushion(solid, rng, back.face(x + rng.uniform(-0.75, 0.75) * wide, rng.uniform(0.25, 0.8)), rng.uniform(0.1, 0.24))
    for n in range(erratics):
        at = x + rng.uniform(-0.55, 0.55) * wide
        r = rng.uniform(0.16, 0.34)
        _erratic(solid, rng, at, r, _rock_of(rng, {"lichen": 0.5}), str(rng.choice(["round", "between"])), z=back.centre[2] + 0.1, sink=-back.top(at) / (2.0 * r * 0.85) + 0.08)


def _back(solid, rng, spec, side):
    """A whaleback, six to ten metres long and knee to chest high: a long low swell with a higher one risen
    out of its lee end, so it climbs gently from where the ice came and drops off quicker."""
    look = {**spec["look"], "pink": rng.uniform(0.25, 0.8), "vein": float(rng.choice([0.0, rng.uniform(0.1, 0.45), rng.uniform(0.6, 1.0)]))}
    wide, high = rng.uniform(3.2, 4.6), rng.uniform(0.5, 0.9)
    back = _whaleback(solid, rng, 0.0, wide, high, wide * 0.36, look, side, int(rng.integers(2, 5)), steep=0.8)
    _on_the_back(solid, rng, back, 0.0, wide, look, erratics=int(rng.integers(0, 2)), moss=int(rng.integers(1, 4)))
    crest = wide * rng.uniform(0.42, 0.6)
    back = _whaleback(solid, rng, side * (wide - crest) * rng.uniform(0.55, 0.85), crest, high * rng.uniform(1.5, 2.2), crest * 0.5, look, side, int(rng.integers(1, 4)), z=-0.3, steep=1.1)
    _on_the_back(solid, rng, back, back.centre[0], crest, look, erratics=int(rng.integers(0, 2)), moss=int(rng.integers(0, 3)))


def _moutonnee(solid, rng, spec, side):
    """A roche moutonnee: smooth and gentle on the side the ice came from, torn into steps on the other."""
    look = {**spec["look"], "pink": rng.uniform(0.2, 0.7), "vein": float(rng.choice([0.0, rng.uniform(0.1, 0.45), rng.uniform(0.6, 1.0)]))}
    wide, high = rng.uniform(3.0, 4.4), rng.uniform(1.1, 1.8)
    back = _whaleback(solid, rng, 0.0, wide, high, wide * 0.4, look, side, int(rng.integers(1, 3)), plucked=int(rng.integers(2, 4)), steep=1.0)
    tail = wide * rng.uniform(0.7, 1.0)   # the long ramp the ice rode up
    _whaleback(solid, rng, -side * wide * rng.uniform(0.6, 0.8), tail, high * rng.uniform(0.3, 0.5), tail * 0.4, look, side, int(rng.integers(1, 4)), z=0.25, steep=0.7)
    for n in range(int(rng.integers(2, 6))):   # the blocks it lost, a little way down-ice
        r = rng.uniform(0.14, 0.36)
        block(solid, rng, (side * wide * rng.uniform(0.75, 1.25), r * 0.45, 0.5 + rng.uniform(0.0, 0.4)), (r * rng.uniform(1.0, 1.5), r * 0.7, r), shield, rng.uniform(1.4, 1.6), turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.25)), 2, _toned(look, rng))
    _on_the_back(solid, rng, back, -side * wide * 0.25, wide * 0.5, look, erratics=int(rng.integers(0, 2)), moss=int(rng.integers(1, 3)))


def _pavement(solid, rng, spec, side):
    """Bedrock barely out of the ground: a long low sheet, shin to knee high, crossed by joints full of moss."""
    look = {**spec["look"], "pink": rng.uniform(0.3, 0.9), "vein": rng.uniform(0.1, 1.0), "polish": 0.9}
    wide, high = rng.uniform(3.8, 5.0), rng.uniform(0.34, 0.5)
    back = _whaleback(solid, rng, 0.0, wide, high, wide * 0.3, look, side, int(rng.integers(4, 8)), steep=0.6)
    _on_the_back(solid, rng, back, 0.0, wide, look, erratics=int(rng.integers(1, 3)), moss=int(rng.integers(2, 5)))
    small = wide * rng.uniform(0.3, 0.45)
    back = _whaleback(solid, rng, -side * wide * rng.uniform(0.3, 0.6), small, high * rng.uniform(1.3, 1.7), small * 0.5, look, -side, int(rng.integers(1, 3)), z=-0.2)
    _on_the_back(solid, rng, back, back.centre[0], small, look, erratics=0, moss=1)


def _swells(solid, rng, spec, side):
    """Two or three backs in a row, each lower than the last, with soil and moss in the troughs."""
    look = {**spec["look"], "pink": rng.uniform(0.2, 0.8), "vein": float(rng.choice([0.0, rng.uniform(0.1, 0.45), rng.uniform(0.6, 1.0)]))}
    wide = rng.uniform(1.9, 2.6)
    x = -side * wide * 0.9
    for n in range(int(rng.integers(2, 4))):
        mine = wide * rng.uniform(0.75, 1.2) * (1.0 - 0.18 * n)
        high = rng.uniform(0.7, 1.4) * (1.0 - 0.25 * n)
        back = _whaleback(solid, rng, x, mine, high, mine * 0.5, look, side if n % 2 == 0 else -side, int(rng.integers(1, 3)), z=0.4 * n, steep=rng.uniform(0.8, 1.2))
        _on_the_back(solid, rng, back, x, mine, look, erratics=int(rng.integers(0, 2)), moss=1)
        solid.stone((x + side * mine * 0.95, -0.02, 0.4 * n + mine * 0.3), (rng.uniform(0.3, 0.6), 0.1, 0.4), timber.moss, None, [], {"tone": 0.75})
        x += side * mine * rng.uniform(1.15, 1.5)


# ---- scree ----

@material(tone=1.0, warm=0.0, lichen=0.2, fresh=0.0, bed=0.0)
def scree(p, own, n, s):
    """Broken cliff rock: grey, each block its own shade, bedded faintly across its own upright; the
    faces that broke lately are pale and clean, the old ones darker and flecked with lichen."""
    colour = mix(_rgb(190, 190, 188), _rgb(194, 178, 158), s["warm"]) * (0.92 + 0.16 * cloud(p, 0.5, 1.0))[:, None]
    bed = _level(p, own[:, 1] + 0.03 * noise(own, 0.3, 2.0), 0.05, 3.0)
    colour = colour * (1.0 + (0.1 * (bed - 0.5) - 0.16 * ramp(np.abs(bed - 0.5), 0.03, 0.0)) * s["bed"])[:, None]
    old = ramp(cloud(p, 0.35, 4.0) + 0.3 * n[:, 1], 0.45, 0.7) * (1.0 - s["fresh"])
    colour = mix(colour, colour * _rgb(0.8, 0.8, 0.83), old * 0.7)
    colour = mix(colour, _rgb(226, 222, 212), s["fresh"] * 0.6)
    colour = mix(colour, _rgb(168, 124, 92), ramp(cloud(p, 0.25, 5.0), 0.68, 0.76) * 0.4)   # a rusty seam
    colour = _crusts(colour, p, n, s["lichen"] * (1.0 - s["fresh"]), 6.0, [(198, 198, 186), (70, 68, 66), (176, 180, 110), (188, 150, 80)], 0.1, 0.5)
    return colour * (s["tone"] * _speckle(p, 7.0, 0.04))[:, None], cloud(p, 0.09, 8.0, 2) * 0.012 - 0.008 * ramp(np.abs(bed - 0.5), 0.03, 0.0) * s["bed"]


def _heaped(solid, rng, stuff, look_of, profile, wide, deep, count, size, square=(1.48, 1.7), flat=(0.4, 0.8), sorted_down=1.0, slabby=0.5, behind=None):
    """Loose blocks heaped to the height `profile(x)` gives at the back, falling toward the eye over `deep`
    metres: each block lies on the slope, tipped the way the slope runs, and with `sorted_down` the big
    ones lie low and far out, as they do where they rolled. `size` is (smallest, largest) half-width.
    What is seen between the blocks is more of the heap (`behind`: the look of its dark inside)."""
    xs = np.linspace(-wide, wide, 9)
    for at in xs[1:-1]:   # the inside of the heap
        up = profile(at)
        if up > 0.12:
            solid.stone((at, up * 0.1, -0.25), (wide * 0.2, up * 0.78, deep * 0.5), stuff, None, [], {**(behind or look_of()), "tone": 0.5})
    crest = max(profile(at) for at in xs)
    for n in range(count // 2):   # small stuff packed between the blocks
        x = rng.uniform(-0.95, 0.95) * wide
        r = rng.uniform(0.05, 0.13)
        block(solid, rng, (x, profile(x) * rng.uniform(0.1, 0.8), rng.uniform(0.0, 0.25)), (r * 1.4, r * 0.8, r), stuff, 1.6, turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.4)), 1, {**look_of(), "tone": rng.uniform(0.62, 0.8)})
    for n in range(count):
        x = rng.uniform(-1.0, 1.0) * wide
        back = rng.random() ** 0.8   # 1 at the back, where the heap is highest
        up = profile(x) * (back ** 0.7)
        low = 1.0 - np.clip(up / crest, 0.0, 1.0) * sorted_down   # how far down the heap it lies
        r = size[0] + (size[1] - size[0]) * rng.random() ** 2.0 * (0.25 + 0.75 * low)
        slope = (profile(x + 0.2) - profile(x - 0.2)) / 0.4 * back
        tilt = np.arctan(slope) * rng.uniform(0.5, 1.0) + rng.normal(0.0, 0.3 * (1.0 - slabby) + 0.08)
        half = (r * rng.uniform(1.0, 1.7), r * rng.uniform(*flat), r * rng.uniform(0.8, 1.1))
        block(solid, rng, (x, max(up - r * 0.45, r * 0.25), (1.0 - back) * deep + rng.normal(0.0, 0.05)), half, stuff, rng.uniform(*square), turned(rng.uniform(0.0, 3.14), tilt, rng.normal(0.25, 0.2)), 2, look_of())


def _scree_look(rng, spec):
    look = spec["look"]
    shade = rng.normal(1.0, 0.07)
    return lambda: {**look, "tone": look.get("tone", 1.0) * shade * rng.normal(1.0, 0.07), "fresh": float(rng.random() < 0.14) * rng.uniform(0.5, 1.0), "bed": float(rng.choice([0.0, 0.6, 1.0])), "warm": look.get("warm", 0.0) + rng.uniform(0.0, 0.25)}


def _fan(solid, rng, spec, side):
    """A cone of scree under a gully: highest a little off its middle, its sides at the angle the blocks
    slid to rest at, the biggest blocks run out furthest."""
    wide, high = rng.uniform(2.0, 3.6), rng.uniform(1.1, 1.9)
    peak = side * rng.uniform(0.1, 0.4) * wide
    profile = _steady(lambda x: high * max(1.0 - abs(x - peak) / (wide - np.sign(x - peak) * peak), 0.0), wide)
    look_of = _scree_look(rng, spec)
    _heaped(solid, rng, scree, look_of, profile, wide, rng.uniform(1.0, 1.5), int(wide * high * rng.uniform(18, 24)), (0.07, 0.42))
    _outrunners(solid, rng, look_of, wide, int(rng.integers(3, 8)))


def _steady(profile, wide):
    """A profile sampled once (its random parts frozen), smooth between."""
    xs = np.linspace(-wide * 1.2, wide * 1.2, 41)
    ys = np.array([profile(x) for x in xs])
    return lambda x: float(np.interp(x, xs, ys))


def _outrunners(solid, rng, look_of, wide, count, size=(0.12, 0.5), stuff=None):
    """The blocks that bounced and rolled clear of the heap."""
    for n in range(count):
        r = size[0] + (size[1] - size[0]) * rng.random() ** 2.0
        x = rng.uniform(-1.25, 1.25) * wide
        block(solid, rng, (x, r * rng.uniform(0.2, 0.45), 1.6 + rng.uniform(0.0, 0.5)), (r * rng.uniform(1.0, 1.6), r * rng.uniform(0.5, 0.8), r), stuff or scree, rng.uniform(1.45, 1.7),
              turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.3), rng.normal(0.0, 0.2)), 2, look_of())


def _apron(solid, rng, spec, side):
    """A length of the apron along a cliff foot: banked high at one end and running out low at the other."""
    wide, high = rng.uniform(2.6, 4.0), rng.uniform(1.3, 2.1)
    bumps = rng.uniform(0.85, 1.1, 5)
    profile = _steady(lambda x: high * float(np.interp(-side * x / wide, [-1.0, -0.78, -0.4, 0.2, 0.75, 1.0], [0.0, 0.62, 1.0, 0.6, 0.2, 0.0])) * float(np.interp(x / wide, np.linspace(-1, 1, 5), bumps)), wide)
    look_of = _scree_look(rng, spec)
    _heaped(solid, rng, scree, look_of, profile, wide, rng.uniform(1.1, 1.6), int(wide * high * rng.uniform(17, 22)), (0.07, 0.45))
    _outrunners(solid, rng, look_of, wide, int(rng.integers(3, 8)))


def _block_field(solid, rng, spec, side):
    """Coarse scree: few blocks, all big, some as big as a table, with holes between them."""
    wide, high = rng.uniform(2.2, 3.4), rng.uniform(0.9, 1.4)
    peak = side * rng.uniform(0.0, 0.3) * wide
    profile = _steady(lambda x: high * max(1.0 - ((x - peak) / (wide * 1.02 - abs(peak))) ** 2, 0.0) ** 0.8, wide)
    look_of = _scree_look(rng, spec)
    _heaped(solid, rng, scree, look_of, profile, wide, rng.uniform(1.2, 1.6), int(wide * high * rng.uniform(7, 10)), (0.2, 0.75), sorted_down=0.5, flat=(0.45, 0.85))
    _outrunners(solid, rng, look_of, wide, int(rng.integers(2, 5)), (0.2, 0.6))


def _slabs(solid, rng, spec, side):
    """Scree of flat plates (slate, bedded limestone): shingled down the slope like a slipped roof."""
    wide, high = rng.uniform(2.4, 3.8), rng.uniform(1.0, 1.6)
    peak = -side * rng.uniform(0.2, 0.5) * wide
    profile = _steady(lambda x: high * max(1.0 - abs(x - peak) / (wide + np.sign(x - peak) * -peak), 0.0), wide)
    base = _scree_look(rng, spec)
    look_of = lambda: {**base(), "bed": 1.0}
    _heaped(solid, rng, scree, look_of, profile, wide, rng.uniform(1.0, 1.4), int(wide * high * rng.uniform(20, 26)), (0.1, 0.5), flat=(0.14, 0.32), slabby=1.0, square=(1.55, 1.7))
    _outrunners(solid, rng, look_of, wide, int(rng.integers(2, 6)))


# ---- what the glacier dumped ----

@material(tone=1.0, wet=0.0)
def till(p, own, n, s):
    """Glacial till: grey-brown rock flour and sand with every size of stone in it, none of them sorted.
    The pebbles are of every rock the ice crossed."""
    colour = mix(_rgb(158, 150, 136), _rgb(134, 126, 116), ramp(cloud(p, 0.5, 1.0), 0.35, 0.65))
    stones = np.array([(176, 174, 170), (120, 120, 126), (200, 170, 150), (214, 210, 200), (150, 132, 110), (96, 96, 100), (184, 160, 124)], np.float64)
    pebble = dabs(p, 0.03, 2.0)
    shows = ramp(noise(p, 0.032, 3.0), 0.6, 0.66)
    colour = mix(colour, stones[(dabs(p, 0.03, 4.0) * 6.999).astype(int)], shows * 0.6)
    fine = ramp(noise(p, 0.014, 5.0), 0.62, 0.7)
    colour = mix(colour, stones[(dabs(p, 0.016, 6.0) * 6.999).astype(int)] * 0.95, fine * 0.35 * (1.0 - shows))
    # rills the rain has cut down it
    rill = ramp(noise(p * np.array([1.0, 0.07, 1.0]), 0.09, 7.0), 0.6, 0.74) * ramp(-n[:, 1], -0.85, -0.3)
    colour = colour * (1.0 - 0.14 * rill)[:, None]
    colour = mix(colour, colour * _rgb(0.72, 0.7, 0.68), s["wet"] * ramp(-p[:, 1], -0.5, 0.0))
    return colour * (s["tone"] * _speckle(p, 8.0, 0.05))[:, None], shows * (0.004 + 0.004 * pebble) - 0.012 * rill + cloud(p, 0.3, 9.0, 2) * 0.016


def _stone_of(rng):
    """One of the rocks a glacier carries: (material, look, squareness)."""
    pick = rng.integers(0, 7)
    if pick < 2:
        return granite, {"lichen": 0.0, "streaks": 0.0, "pink": float(rng.choice([0.0, 0.8])), "tone": rng.uniform(0.9, 1.05)}, rng.uniform(1.08, 1.3)
    if pick < 4:
        return carried, {"lichen": 0.0, "stain": 0.0, "band": float(rng.choice([0.0, 1.0])), "dark": float(rng.choice([0.0, 0.8])), "tone": rng.uniform(0.9, 1.05)}, rng.uniform(1.1, 1.4)
    if pick == 4:
        return basalt, {"lichen": 0.0, "tone": rng.uniform(0.9, 1.1)}, rng.uniform(1.08, 1.25)
    if pick == 5:
        return scree, {"lichen": 0.0, "warm": rng.uniform(0.0, 1.0), "bed": 1.0, "tone": rng.uniform(0.85, 1.1)}, rng.uniform(1.3, 1.55)
    return quartz, {"stain": rng.uniform(0.0, 0.6), "tone": rng.uniform(0.85, 0.95)}, rng.uniform(1.15, 1.4)


def _hummock(solid, rng, x, wide, high, deep, stones, biggest, z=0.0, look=None, peak=0.0, sharp=0.75):
    """One hummock of till, `wide` its half-width: not an egg but a heap that has slumped and been rained
    on, so it is built of lumps whose tops follow a rough tent, highest at `peak` (a share of its
    half-width off the middle), `sharp` 1 for a crest and less for a round top. Stones of all sizes
    are bedded in it and lie on it."""
    look = look or {}
    lumps = []
    count = int(rng.integers(6, 10))
    for n in range(count):
        at = (n / (count - 1) * 2.0 - 1.0) * 0.72 + rng.normal(0.0, 0.07)
        reach = 1.0 - np.sign(at - peak) * peak
        up = high * max(1.0 - (abs(at - peak) / reach) ** (1.0 / max(sharp, 0.3)) * 0.9, 0.12) ** sharp * rng.uniform(0.86, 1.06)
        r = wide * rng.uniform(0.3, 0.44) * (0.75 + 0.25 * up / high)
        centre = np.array([x + at * wide * 0.8, -up * 0.5, z + rng.uniform(-0.3, 0.3) * deep])
        radii = np.array([r * 1.06, up * 1.5, deep * rng.uniform(0.6, 0.9)])
        lumps.append((centre, radii))
        solid.stone(centre, radii, till, turned(rng.uniform(-0.3, 0.3)), [], _toned(look, rng, 0.035))
    for n in range(stones):
        centre, radii = lumps[int(rng.integers(0, count))]
        way = np.array([rng.uniform(-0.98, 0.98), rng.uniform(0.3, 1.0), rng.uniform(0.25, 1.0)])
        way /= np.linalg.norm(way)
        at = centre + radii * way
        r = 0.035 + (biggest - 0.035) * rng.random() ** 4.5
        if at[1] < r * 0.3:
            continue
        stuff, mine, square = _stone_of(rng)
        block(solid, rng, at - way * r * rng.uniform(0.1, 0.6) + np.array([0.0, 0.0, 0.02]), (r * rng.uniform(1.0, 1.4), r * rng.uniform(0.6, 0.9), r), stuff, square, turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.3)), 1, mine)


def _washed(solid, rng, low, high, count):
    """Stones washed out of the till, lying at its foot."""
    for n in range(count):
        r = 0.03 + 0.2 * rng.random() ** 3.0
        stuff, mine, square = _stone_of(rng)
        before = rng.uniform(0.0, 0.5)
        block(solid, rng, (rng.uniform(low, high), -before * 0.22 + r * 0.3, 2.0 + before), (r * rng.uniform(1.0, 1.4), r * 0.7, r), stuff, square, turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.2)), 1, mine, grounded=False)


def _knob(solid, rng, spec, side):
    """One steep-sided hummock, with a boulder or two too big for the rain to move."""
    wide, high = rng.uniform(1.3, 2.4), rng.uniform(0.8, 1.5)
    _hummock(solid, rng, 0.0, wide, high, wide * 0.5, int(wide * high * 34), rng.uniform(0.3, 0.5), look=spec["look"], peak=side * rng.uniform(0.0, 0.3), sharp=0.6)
    _washed(solid, rng, -wide * 1.05, wide * 1.05, int(rng.integers(8, 16)))


def _ridge(solid, rng, spec, side):
    """A short length of moraine ridge: two or three hummocks run together, one end higher."""
    wide = rng.uniform(1.0, 1.5)
    x = -side * wide * 1.2
    for n in range(int(rng.integers(2, 4))):
        mine = wide * rng.uniform(0.8, 1.2)
        high = rng.uniform(0.8, 1.4) * (1.0 - 0.22 * n)
        _hummock(solid, rng, x, mine, high, mine * 0.6, int(mine * high * 34), rng.uniform(0.22, 0.42), z=0.15 * n, look=spec["look"], peak=rng.uniform(-0.3, 0.3))
        x += side * mine * rng.uniform(0.95, 1.2)
    _washed(solid, rng, -wide * 2.2, wide * 2.2, int(rng.integers(10, 20)))


def _boulder_till(solid, rng, spec, side):
    """Till with the fines washed off its top: a low heap that is mostly boulders."""
    wide, high = rng.uniform(1.4, 2.4), rng.uniform(0.5, 0.8)
    _hummock(solid, rng, 0.0, wide, high, wide * 0.5, int(wide * high * 80), rng.uniform(0.4, 0.6), look=spec["look"], peak=side * rng.uniform(0.0, 0.4), sharp=0.5)
    for n in range(int(rng.integers(1, 3))):
        r = rng.uniform(0.3, 0.5)
        stuff, mine, square = _stone_of(rng)
        block(solid, rng, (rng.uniform(-0.6, 0.6) * wide, high * 0.6 + r * 0.3, 0.3), (r * 1.25, r * 0.85, r), stuff, square, turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.2)), 1, mine)
    _washed(solid, rng, -wide * 1.1, wide * 1.1, int(rng.integers(12, 22)))


def _sharp_crest(solid, rng, spec, side):
    """The end of a young moraine ridge: a sharp crest, its sides as steep as loose till will stand, one
    of them raw where it is still sliding, the stones it has let go lying below."""
    wide, high = rng.uniform(1.5, 2.3), rng.uniform(1.2, 1.9)
    _hummock(solid, rng, 0.0, wide, high, wide * 0.5, int(wide * high * 26), rng.uniform(0.25, 0.4), look={**spec["look"], "wet": 0.5}, peak=side * rng.uniform(0.15, 0.45), sharp=1.0)
    for n in range(int(rng.integers(5, 10))):
        r = 0.06 + 0.3 * rng.random() ** 2.0
        stuff, mine, square = _stone_of(rng)
        block(solid, rng, (side * wide * rng.uniform(0.5, 1.1), r * 0.4, 0.6 + rng.uniform(0.0, 0.5)), (r * 1.3, r * 0.75, r), stuff, square, turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.25)), 1, mine)
    _washed(solid, rng, -wide * 1.05, wide * 1.1, int(rng.integers(8, 16)))


# ---- the painter ----

def things(rng: np.random.Generator, spec: dict) -> Solid:
    """One picture of the kind `spec` describes: spec["forms"] names the forms it takes and the picture's
    number picks which; a second picture of a form lies the other way."""
    number = spec.get("number", 0)
    forms = spec["forms"]
    solid = Solid(seed=int(rng.integers(1, 10000)), foot=spec.get("foot", 0.035), shadow=spec.get("shadow", 0.4))
    side = (-1.0 if (number // len(forms)) % 2 else 1.0) * (-1.0 if (number % len(forms)) % 2 else 1.0)
    FORMS[forms[number % len(forms)]](solid, rng, spec, side)
    return solid


FORMS = {"perched": _perched, "rolled": _rolled, "banded": _banded, "frost split": _frost_split, "trio": _trio, "standing": _standing, "table": _table, "strewn": _strewn,
         "back": _back, "moutonnee": _moutonnee, "pavement": _pavement, "swells": _swells,
         "fan": _fan, "apron": _apron, "block field": _block_field, "slabs": _slabs,
         "knob": _knob, "ridge": _ridge, "boulder till": _boulder_till, "sharp crest": _sharp_crest}

KINDS = {
    "glacial_erratic": ("na_thing", "M", 12, {"forms": ["perched", "rolled", "banded", "trio", "frost split", "strewn", "table", "standing"], "look": {"lichen": 0.55}}),
    "shield_outcrop": ("na_thing", "M", 8, {"forms": ["back", "moutonnee", "pavement", "swells"], "look": {"lichen": 0.55}}),
    "talus": ("na_thing", "M", 8, {"forms": ["fan", "apron", "block field", "slabs"], "look": {"lichen": 0.25}}),
    "moraine_rubble": ("na_thing", "M", 8, {"forms": ["knob", "ridge", "boulder till", "sharp crest"], "look": {}}),
}
PAINTERS = {"na_thing": {"grow": things, "sway": 0.0, "lies": True}}
