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


def _lump(solid, rng, centre, half, stuff, look, frame=None, flats=2, swells=3, planes=(), grounded=True, blocky=0.0):
    """A boulder worn round: an egg made lopsided by a few swells, with one or two worn flats that do not
    face the eye. `planes` cut it (and its swells) off: each is (way, far) in metres from its centre, in
    its own frame."""
    frame = np.eye(3) if frame is None else frame
    centre, half = np.asarray(centre, np.float64), np.asarray(half, np.float64)
    planes = [(np.asarray(way, np.float64) / np.linalg.norm(way), far) for way, far in planes]
    if blocky:   # it was a joint block: its sides, top and back are still nearly flat, though every edge is round
        for axis, sign in ((0, -1.0), (0, 1.0), (1, 1.0), (1, -1.0), (2, -1.0)):
            way = rng.normal(0.0, 0.12, 3)
            way[axis] = sign
            way /= np.linalg.norm(way)
            if (frame @ way)[2] < 0.3 and rng.random() < 0.85:
                planes.append((way, half[axis] * (1.0 - blocky * rng.uniform(0.6, 1.2))))
    cuts = [_plane(half, way, far) for way, far in planes]
    for n in range(flats):
        way = rng.normal(0.0, 1.0, 3)
        way /= np.linalg.norm(way)
        if (frame @ (way / half))[2] > 0.0:
            way = -way
        cuts.append((way, rng.uniform(0.86, 0.97), None))
    solid.stone(centre, half, stuff, frame, cuts, look, grounded)
    for n in range(swells):
        way = rng.normal(0.0, 1.0, 3)
        off = way / np.linalg.norm(way) * half * rng.uniform(0.28, 0.4)
        mine = half * rng.uniform(0.62, 0.72)
        solid.stone(centre + frame @ off, mine, stuff, frame, [_plane(mine, way, far - way @ off) for way, far in planes], look, grounded)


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


def _heaped(solid, rng, stuff, look_of, profile, wide, deep, count, size, square=(1.48, 1.7), flat=(0.4, 0.8), sorted_down=1.0, slabby=0.5, behind=None, lay=None):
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
        at = np.array([x, max(up - r * 0.45, r * 0.25), (1.0 - back) * deep + rng.normal(0.0, 0.05)])
        if lay is not None:
            lay(at, r, tilt)
            continue
        half = (r * rng.uniform(1.0, 1.7), r * rng.uniform(*flat), r * rng.uniform(0.8, 1.1))
        block(solid, rng, at, half, stuff, rng.uniform(*square), turned(rng.uniform(0.0, 3.14), tilt, rng.normal(0.25, 0.2)), 2, look_of())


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


# ---- lava ----

@material(tone=1.0, rust=0.3, dense=0.0)
def clinker(p, own, n, s):
    """Aa: clinker, black-brown and rough as a rasp, oxidised to rust in patches and heaps; `dense` is the
    grey solid lava of the flow's inside, seen in a broken slab."""
    colour = _rgb(76, 70, 68) * (0.78 + 0.44 * cloud(p, 0.22, 1.0))[:, None]
    rusty = ramp(cloud(p, 0.7, 2.0) + (s["rust"] - 0.5) * 0.9 + 0.2 * (dabs(p, 0.3, 9.0) - 0.5), 0.46, 0.6)
    colour = mix(colour, _rgb(132, 76, 52) * (0.8 + 0.4 * cloud(p, 0.15, 3.0))[:, None], rusty * 0.85)
    colour = mix(colour, _rgb(168, 112, 66), ramp(noise(p, 0.06, 4.0), 0.72, 0.8) * rusty * 0.6)
    colour = mix(colour, _rgb(104, 102, 108) * (0.92 + 0.16 * cloud(p, 0.3, 5.0))[:, None], s["dense"])
    hole = ramp(noise(p, 0.028, 6.0), 0.58, 0.68) * (1.0 - 0.6 * s["dense"])
    colour = mix(colour, _rgb(34, 30, 30), hole * 0.65)
    glint = ramp(noise(p, 0.02, 7.0), 0.78, 0.84) * ramp(n[:, 1], 0.0, 0.6) * (1.0 - s["dense"])   # glassy points catching the sun
    colour = mix(colour, _rgb(150, 146, 150), glint * 0.5)
    rough = cloud(p, 0.07, 8.0, 3)
    return colour * s["tone"][:, None], (rough * 0.075 - hole * 0.02) * (1.0 - 0.8 * s["dense"])


def _jag(solid, rng, at, r, look, tall=1.0):
    """One lump of clinker: all points and hollows."""
    cuts = []
    for n in range(int(rng.integers(5, 10))):
        way = rng.normal(0.0, 1.0, 3)
        way /= np.linalg.norm(way)
        cuts.append((way, rng.uniform(0.3, 0.72), None))
    solid.stone(at, (r * rng.uniform(0.9, 1.4), r * rng.uniform(0.8, 1.3) * tall, r * rng.uniform(0.8, 1.1)), clinker, turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.5), rng.normal(0.0, 0.3)), cuts, look)


def _crust_slab(solid, rng, at, long, look, tilt):
    """A plate of the flow's crust, broken and tipped up: dense grey lava inside, clinker stuck to its back."""
    thick = long * rng.uniform(0.2, 0.34)
    frame = turned(rng.normal(0.0, 0.6), tilt, rng.normal(0.0, 0.2))
    block(solid, rng, at, (long, thick, long * rng.uniform(0.5, 0.8)), clinker, rng.uniform(1.4, 1.58), frame, 4, {**look, "dense": rng.uniform(0.6, 1.0), "rust": 0.1})
    for n in range(int(rng.integers(3, 7))):
        r = thick * rng.uniform(0.5, 0.9)
        _jag(solid, rng, np.asarray(at) + frame @ np.array([rng.uniform(-0.9, 0.9) * long, thick * 0.9, rng.uniform(-0.3, 0.5) * long]), r, look)


def _aa(solid, rng, spec, wide, high, peak, rust, slabs, shape=1.0, balls=0):
    look = {**spec["look"], "rust": rust}
    profile = _steady(lambda x: high * max(1.0 - (abs(x - peak) / (wide - np.sign(x - peak) * peak)) ** (1.6 / shape), 0.0) ** shape, wide)
    look_of = lambda: {**look, "tone": rng.normal(1.0, 0.1), "rust": rust + rng.normal(0.0, 0.25)}
    deep = rng.uniform(0.9, 1.3)
    lay = lambda at, r, tilt: _jag(solid, rng, at, r * rng.uniform(0.9, 1.5), look_of(), rng.uniform(0.8, 1.5))
    _heaped(solid, rng, clinker, look_of, profile, wide, deep, int(wide * (high + 0.4) * 30), (0.08, 0.34), sorted_down=0.4, lay=lay)
    for n in range(slabs):
        x = rng.uniform(-0.75, 0.75) * wide
        long = rng.uniform(0.3, 0.6)
        _crust_slab(solid, rng, (x, profile(x) * rng.uniform(0.4, 0.85) + long * 0.2, rng.uniform(0.3, 0.7) * deep), long, look_of(), rng.choice([-1.0, 1.0]) * rng.uniform(0.15, 0.8))
    for n in range(balls):   # balls of lava rolled up in the flow
        r = rng.uniform(0.25, 0.5)
        x = rng.uniform(-0.8, 0.8) * wide
        at = np.array([x, profile(x) * rng.uniform(0.2, 0.6) + r * 0.3, deep * 0.8])
        mine = {**look_of(), "dense": 0.3}
        _lump(solid, rng, at, (r * 1.15, r * 0.9, r), clinker, mine, turned(rng.uniform(0.0, 3.14)), flats=1, swells=4)
        for k in range(int(rng.integers(5, 10))):   # clinker stuck to it
            way = rng.normal(0.0, 1.0, 3)
            way /= np.linalg.norm(way)
            _jag(solid, rng, at + way * r * np.array([1.1, 0.85, 0.95]), r * rng.uniform(0.15, 0.3), look_of())
    for n in range(int(wide * 14)):   # spines standing up along its top
        x = rng.uniform(-0.95, 0.95) * wide
        r = rng.uniform(0.05, 0.14)
        _jag(solid, rng, (x, profile(x) + r * rng.uniform(0.2, 1.0), rng.uniform(0.0, 0.4)), r, look_of(), rng.uniform(1.2, 2.4))
    carpet(solid, rng, clinker, wide * 2.1, 0.45, int(rng.integers(18, 34)), (0.02, 0.09), look, flat=0.8, square=1.6, front=0.03)


def _clinker_heap(solid, rng, spec, side):
    """A heap of clinker a flow pushed up, chest to head high."""
    wide = rng.uniform(1.3, 2.3)
    _aa(solid, rng, spec, wide, rng.uniform(1.0, 1.8), side * rng.uniform(0.0, 0.35) * wide, rng.uniform(0.15, 0.5), int(rng.integers(1, 4)), balls=int(rng.integers(0, 2)))


def _flow_front(solid, rng, spec, side):
    """The steep front of an aa flow: a bank of rubble two or three metres high, highest at its lip."""
    wide = rng.uniform(1.9, 2.5)
    _aa(solid, rng, spec, wide, rng.uniform(1.8, 2.7), side * rng.uniform(0.3, 0.5) * wide, rng.uniform(0.1, 0.4), int(rng.integers(2, 5)), shape=0.7, balls=int(rng.integers(0, 3)))


def _slab_jumble(solid, rng, spec, side):
    """Where the crust broke up as it moved: plates of it on edge among the clinker."""
    wide = rng.uniform(1.4, 2.3)
    _aa(solid, rng, spec, wide, rng.uniform(0.6, 1.0), side * rng.uniform(0.0, 0.3) * wide, rng.uniform(0.05, 0.3), int(rng.integers(4, 7)), shape=0.6)


def _rusty_knoll(solid, rng, spec, side):
    """An old flow's surface: low, all rust and brown, as on a malpais."""
    wide = rng.uniform(0.8, 1.6)
    _aa(solid, rng, spec, wide, rng.uniform(0.45, 0.9), side * rng.uniform(0.0, 0.3) * wide, rng.uniform(0.75, 1.0), int(rng.integers(0, 3)), shape=0.6, balls=int(rng.integers(0, 2)))


@material(tone=1.0, old=0.0, sheen=0.7, inside=0.0)
def ropy(p, own, n, s):
    """Pahoehoe: a smooth skin, grey-black with a silver and bronze shine where it faces the sky, finely
    cracked; `inside` is what a broken toe shows, red-brown and full of bubbles."""
    colour = mix(_rgb(72, 72, 78), _rgb(100, 88, 80), s["old"]) * (0.86 + 0.28 * cloud(p, 0.45, 1.0))[:, None]
    shine = ramp(n @ np.array([-0.3, 0.86, 0.4]), 0.35, 0.92) * ramp(cloud(p, 0.4, 2.0) + 0.3 * dabs(p, 0.12, 8.0), 0.36, 0.62) * s["sheen"]
    colour = mix(colour, _rgb(168, 176, 194), shine * 0.72)
    colour = mix(colour, _rgb(128, 102, 74), ramp(cloud(p, 0.22, 3.0), 0.64, 0.74) * 0.4 * (1.0 - shine))   # bronze
    crack = ramp(np.abs(noise(p, 0.5, 4.0) - 0.5), 0.006, 0.002) * 0.7 + ramp(np.abs(noise(p, 0.11, 5.0) - 0.5), 0.008, 0.002) * ramp(cloud(p, 0.5, 6.0), 0.56, 0.68) * 0.6
    colour = mix(colour, _rgb(30, 28, 30), np.clip(crack, 0.0, 1.0) * 0.7)
    raw = mix(_rgb(96, 60, 50), _rgb(40, 34, 34), ramp(noise(p, 0.03, 7.0), 0.5, 0.62))
    colour = mix(colour, raw, s["inside"])
    return colour * s["tone"][:, None], -0.012 * np.clip(crack, 0.0, 1.0) + cloud(p, 0.14, 9.0, 2) * 0.006


def _toe(solid, rng, at, r, look, flat=None, ropes=0, toward=None):
    """One lobe of pahoehoe: a swollen cushion of skin. With `ropes`, that many wrinkles pushed up across
    its back, each a sagging arc, bowed the way the lava ran (`toward`: 0 toward the eye, 1 along the picture)."""
    radii = np.array([r * rng.uniform(1.0, 1.5), r * (flat or rng.uniform(0.38, 0.6)), r * rng.uniform(0.8, 1.2)])
    centre = np.asarray(at, np.float64)
    mine = _toned(look, rng, 0.06)
    solid.stone(centre, radii, ropy, turned(rng.uniform(-0.4, 0.4), rng.normal(0.0, 0.08)), [], mine)
    if not ropes:
        return centre, radii
    toward = rng.random() < 0.6 if toward is None else toward
    thick = rng.uniform(0.016, 0.028)
    start = rng.uniform(-0.3, 0.0)
    bow = rng.uniform(0.2, 0.45)
    way = rng.choice([-1.0, 1.0])
    along = start
    for k in range(ropes):
        along += thick * rng.uniform(1.7, 2.3) / (radii[2] if toward else radii[0])
        if rng.random() < 0.12:   # a gap, then the next festoon
            along += rng.uniform(0.1, 0.25)
            bow = rng.uniform(0.2, 0.45)
        line = []
        for t in np.linspace(-1.0, 1.0, 13):
            u, v = t * 0.9, along + bow * (1.0 - t * t)
            ux, uz = (u, v) if toward else (way * v, u * 0.9 + 0.1)
            inside = 1.0 - ux * ux - uz * uz
            if inside > 0.02 and uz > -0.3:
                line.append(centre + radii * np.array([ux, np.sqrt(inside), uz]) * 0.985)
        if len(line) > 3:
            solid.limb(np.array(line), thick * rng.uniform(0.8, 1.2), ropy, {**mine, "tone": mine["tone"] * rng.uniform(0.95, 1.1)})
    return centre, radii


def _toes(solid, rng, x0, x1, count, size, look, z=(0.0, 0.8), ropes=0.3, height=0.0):
    for n in range(count):
        r = rng.uniform(*size)
        _toe(solid, rng, (rng.uniform(x0, x1), height + r * rng.uniform(0.05, 0.3), rng.uniform(*z)), r, look, ropes=int(rng.integers(8, 16)) if rng.random() < ropes else 0)


def _sheet_of(solid, rng, wide, high, look, z=0.0):
    """The flow itself: a low swelling sheet, not level, made of the lobes that fed it."""
    spots = []
    for n in range(int(rng.integers(3, 6))):
        r = wide * rng.uniform(0.4, 0.62)
        x = rng.uniform(-1.0, 1.0) * (wide - r * 0.9)
        up = high * rng.uniform(0.6, 1.0)
        centre, radii = _toe(solid, rng, (x, -up * 0.6, z + rng.uniform(-0.2, 0.2)), r, look, flat=up * 1.6 / r, ropes=int(rng.integers(16, 30)) if rng.random() < 0.85 else 0)
        spots.append((centre, radii))
    return spots


def _ropy_sheet(solid, rng, spec, side):
    """The edge of a sheet flow: knee high, its back wrinkled into ropes, toes budded out along its foot."""
    look = {**spec["look"], "old": rng.uniform(0.0, 0.4)}
    wide = rng.uniform(1.8, 2.8)
    _sheet_of(solid, rng, wide, rng.uniform(0.35, 0.6), look)
    _toes(solid, rng, -wide, wide, int(rng.integers(5, 10)), (0.2, 0.45), look, z=(0.6, 1.3), ropes=0.4)


def _toe_field(solid, rng, spec, side):
    """Toes on toes: each broke out of the one behind, swelled, skinned over and stopped."""
    look = {**spec["look"], "old": rng.uniform(0.0, 0.3)}
    wide = rng.uniform(1.4, 2.4)
    for row in range(3):
        big = 0.22 * (2 - row)
        _toes(solid, rng, -wide * (1.0 - 0.2 * (2 - row)), wide * (1.0 - 0.2 * (2 - row)), int(rng.integers(4, 8)), (0.25 + big, 0.5 + big * 1.4), look, z=(0.5 * row, 0.5 * row + 0.4), ropes=0.4)
    if rng.random() < 0.7:   # one toe broken open
        r = rng.uniform(0.25, 0.4)
        radii = np.array([r * 1.2, r * 0.6, r])
        solid.stone((side * wide * rng.uniform(0.3, 0.8), r * 0.2, 1.5), radii, ropy, None, [(np.array([side * 0.6, 0.3, 0.7]) / np.linalg.norm([0.6, 0.3, 0.7]), 0.3, solid.face((0, 0, 0), np.eye(3), (1, 1, 1), ropy, {"inside": 1.0}))], look)


def _tumulus(solid, rng, spec, side):
    """A tumulus: the crust heaved up into a low dome by the lava under it and cracked along its top, the
    two halves leaning apart."""
    look = {**spec["look"], "old": rng.uniform(0.2, 0.6), "sheen": 0.5}
    wide, high = rng.uniform(2.0, 3.0), rng.uniform(0.45, 0.75)
    radii = np.array([wide * 1.04, high * 3.0, wide * 0.5])
    crack = rng.uniform(-0.2, 0.2) * wide
    raw = solid.face((0, 0, 0), np.eye(3), (1, 1, 1), ropy, {"inside": 0.7, "tone": 0.9})
    lean = rng.uniform(0.04, 0.1)
    for half in (-1.0, 1.0):
        way = np.array([-half, rng.normal(0.0, 0.1), rng.normal(0.0, 0.25)])
        frame = turned(0.0, half * lean)
        solid.stone((half * (0.03 + lean * high), -high * 2.0, 0.0), radii, ropy, frame, [(way / np.linalg.norm(way) , -half * crack / radii[0] - 0.01, raw)], _toned(look, rng, 0.04))
    solid.stone((crack, -high * 2.05, -0.1), radii * np.array([0.3, 0.97, 0.9]), ropy, None, [], {**look, "tone": 0.45, "inside": 0.6})
    for n in range(int(rng.integers(1, 4))):   # plates of crust broken off the lip of the crack
        r = rng.uniform(0.1, 0.2)
        x = crack + rng.normal(0.0, 0.35) * wide
        block(solid, rng, (x, max(high * (1.0 - (x / wide) ** 2) * 0.8, 0.05) + r * 0.1, radii[2] * 0.75), (r * 1.4, r * 0.25, r), ropy, 1.6, turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.4), rng.normal(0.3, 0.2)), 2, look)
    _toes(solid, rng, -wide * 1.1, wide * 1.1, int(rng.integers(4, 8)), (0.2, 0.42), look, z=(0.9, 1.5), ropes=0.3)


def _billows(solid, rng, spec, side):
    """Billowy pahoehoe: smooth swells shoulder to shoulder, waist high at most, with ropes in the sags between."""
    look = {**spec["look"], "old": rng.uniform(0.0, 0.5)}
    wide = rng.uniform(1.6, 2.6)
    x = -wide
    while x < wide:
        r = rng.uniform(0.5, 0.95)
        _toe(solid, rng, (x + r * 0.6, r * rng.uniform(-0.15, 0.1), rng.uniform(-0.2, 0.3)), r, look, flat=rng.uniform(0.6, 0.85), ropes=int(rng.integers(12, 24)) if rng.random() < 0.7 else 0)
        x += r * rng.uniform(0.9, 1.4)
    _toes(solid, rng, -wide, wide, int(rng.integers(4, 9)), (0.18, 0.4), look, z=(0.8, 1.4), ropes=0.4)


# ---- the Colorado Plateau ----

@material(tone=1.0, seed=0.0, cap=0.0, slope=0.0)
def claron(p, own, n, s):
    """The soft banded beds hoodoos are cut from: pink, orange, salmon and white, lying level, the same
    bed at the same height in every spire of a picture. Each bed weathers its own way, nubbly, and the
    red ones wash down over the pale ones in drips. `cap` is the hard pale-grey bed that roofs a hoodoo;
    `slope` the pink-white waste they stand in."""
    seed = float(s["seed"][0])
    up = p[:, 1] + 0.05 * noise(p, 1.2, 1.0)
    broad = _level(p, up, 1.3, 2.0 + seed) * 0.5 + _level(p, up, 0.3, 3.0 + seed) * 0.35 + _level(p, up, 0.07, 4.0 + seed) * 0.15
    colour = mix(_rgb(212, 122, 86), _rgb(232, 150, 108), ramp(broad, 0.32, 0.4))
    colour = mix(colour, _rgb(240, 178, 144), ramp(broad, 0.44, 0.5))
    colour = mix(colour, _rgb(246, 226, 204), ramp(broad, 0.56, 0.6))
    colour = mix(colour, _rgb(228, 138, 102), ramp(broad, 0.68, 0.74))
    thin = ramp(_level(p, up, 0.14, 5.0 + seed), 0.74, 0.8)   # thin hard white ledges
    colour = mix(colour, _rgb(244, 230, 210), thin * 0.85)
    wash = ramp(noise(p * np.array([1.0, 0.05, 1.0]), 0.09, 6.0), 0.56, 0.72) * ramp(-n[:, 1], -0.7, -0.2)   # red mud run down from above
    colour = mix(colour, _rgb(214, 124, 84), wash * 0.45)
    colour = mix(colour, _rgb(232, 222, 204) * (0.9 + 0.2 * cloud(p, 0.3, 7.0))[:, None], s["cap"])
    colour = mix(colour, _rgb(140, 130, 122), s["cap"] * ramp(n[:, 1], 0.2, 0.8) * ramp(cloud(p, 0.25, 8.0), 0.45, 0.65) * 0.55)
    colour = mix(colour, _rgb(238, 190, 160) * (0.94 + 0.12 * cloud(p, 0.4, 9.0))[:, None], s["slope"])
    rill = ramp(noise(p * np.array([1.0, 0.05, 1.0]), 0.06, 10.0), 0.52, 0.7) * ramp(-n[:, 1], -0.8, -0.2)
    nub = cloud(p, 0.1, 11.0, 2)
    return colour * (s["tone"] * (0.94 + 0.12 * cloud(p, 0.5, 12.0)) * _speckle(p, 13.0, 0.03))[:, None], nub * 0.008 + cloud(p, 0.35, 14.0, 2) * 0.03 - rill * 0.014 * (1.0 - s["cap"]) + 0.006 * thin


def _hard(y, seed):
    """How well the bed at height y stands (0 soft, 1 hard): one answer for a whole picture."""
    at = np.array([[seed * 7.3, y, 0.0]])
    return float(noise(at, 0.55, 3.0)[0] * 0.6 + noise(at, 0.17, 4.0)[0] * 0.4)


def _spire(solid, rng, x, high, girth, look, cap=0.0, z=0.0, lean=0.0, point=1.0, start=0.0, flare=0.5):
    """One hoodoo: beds stacked from the ground up, the hard ones standing out as collars and the soft
    ones eaten in to necks, thinning upward. With `cap`, a hard bed that much wider than its neck roofs it
    (and it is the cap that made it: the neck under it is the thinnest thing there). `point` < 1 leaves
    the top blunt."""
    seed = look["seed"]
    y = start
    drift = 0.0
    while y < high:
        share = (y - start) / max(high - start, 0.1)
        thick = rng.uniform(0.14, 0.42) * (0.7 + 0.3 * girth)
        hard = _hard(y + thick * 0.5, seed)
        r = girth * (1.0 - (0.62 * point) * share ** 0.75) * (0.8 + 0.2 * hard + 0.3 * max(hard - 0.6, 0.0)) * (1.0 + flare * np.exp(-share * 6.0))
        if cap and share > 0.82:
            r *= 0.8
        drift += rng.normal(0.0, 0.02) * girth
        square = 1.26 + 0.24 * hard + rng.uniform(0.0, 0.06)
        block(solid, rng, (x + lean * y + drift, y + thick * 0.5, z + rng.normal(0.0, 0.03)), (r, thick * (0.8 + 0.5 * (1.0 - hard)), r * rng.uniform(0.82, 0.98)), claron, square, turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.03)), 1, _toned(look, rng, 0.02))
        top = (x + lean * y + drift, y + thick, r)
        y += thick
    if cap:
        at, y, r = top
        thick = rng.uniform(0.3, 0.55) * (0.6 + 0.4 * girth)
        wide = max(r * cap, girth * 0.42 * cap)
        block(solid, rng, (at + rng.normal(0.0, 0.05) * wide, y + thick * 0.45, z), (wide, thick * 0.6, wide * 0.9), claron, rng.uniform(1.4, 1.55), turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.06)), 2, {**look, "cap": 1.0})
        if rng.random() < 0.5:   # a second, smaller block of the cap bed on top
            block(solid, rng, (at + rng.normal(0.0, 0.2) * wide, y + thick * 1.15, z), (wide * 0.6, thick * 0.4, wide * 0.5), claron, 1.45, turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.08)), 2, {**look, "cap": 1.0})


def _waste(solid, rng, x, wide, high, look):
    """The slope of pink waste a hoodoo stands in, and what has fallen from it."""
    solid.stone((x, -high * 0.6, 0.35), (wide, high * 1.6, wide * 0.5), claron, None, [], {**look, "slope": 1.0})
    for n in range(int(rng.integers(3, 8))):
        r = rng.uniform(0.08, 0.25)
        block(solid, rng, (x + rng.uniform(-1.0, 1.0) * wide, r * 0.4, 0.9 + rng.uniform(0.0, 0.4)), (r * 1.3, r * 0.8, r), claron, 1.45, turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.3)), 2, {**look, "cap": float(rng.random() < 0.5), "slope": 0.3})
    carpet(solid, rng, claron, wide * 1.9, 0.5, int(rng.integers(10, 24)), (0.03, 0.1), {**look, "slope": 0.6}, flat=0.7, square=1.4, middle=x, front=0.05)


def _hoodoo_look(rng, spec):
    return {**spec["look"], "seed": float(rng.uniform(0.0, 9.0)), "tone": rng.normal(1.0, 0.03)}


def _one_spire(solid, rng, spec, side):
    """A single tall spire tapering to a point."""
    look = _hoodoo_look(rng, spec)
    high, girth = rng.uniform(7.0, 10.0), rng.uniform(0.95, 1.3)
    _spire(solid, rng, 0.0, high, girth, look, lean=side * rng.normal(0.0, 0.015))
    _spire(solid, rng, side * girth * rng.uniform(1.1, 1.5), high * rng.uniform(0.25, 0.4), girth * 0.6, look, z=0.3, point=0.7)
    _waste(solid, rng, 0.0, girth * 2.3, rng.uniform(0.5, 0.9), look)


def _capped(solid, rng, spec, side):
    """The classic: a column under a cap stone wider than its neck."""
    look = _hoodoo_look(rng, spec)
    high, girth = rng.uniform(5.5, 8.5), rng.uniform(1.0, 1.3)
    _spire(solid, rng, 0.0, high, girth, look, cap=rng.uniform(1.5, 2.0), lean=side * rng.normal(0.0, 0.015), point=0.85)
    _waste(solid, rng, 0.0, girth * 2.2, rng.uniform(0.4, 0.8), look)


def _pair_of(solid, rng, spec, side):
    """Two on one foot, one capped and one that has lost its cap and is going."""
    look = _hoodoo_look(rng, spec)
    high, girth = rng.uniform(6.0, 9.0), rng.uniform(0.9, 1.2)
    _spire(solid, rng, -side * girth * 0.9, high, girth, look, cap=rng.uniform(1.4, 1.9), point=0.85)
    _spire(solid, rng, side * girth * 1.0, high * rng.uniform(0.5, 0.75), girth * 0.85, look, z=0.2)
    _spire(solid, rng, 0.0, high * 0.28, girth * 1.9, look, z=-0.3, point=0.35, flare=0.1)   # the wall they are both cut from
    _waste(solid, rng, 0.0, girth * 3.0, rng.uniform(0.5, 0.9), look)


def _fin(solid, rng, spec, side):
    """A fin being cut into hoodoos: a wall with four to six spires standing along its top, tallest toward one end."""
    look = _hoodoo_look(rng, spec)
    high, girth = rng.uniform(6.5, 9.0), rng.uniform(0.7, 0.9)
    count = int(rng.integers(4, 7))
    span = girth * 1.5 * count
    x = -span * 0.5
    for n in range(count):
        mine = high * (1.0 - 0.55 * (n / (count - 1)) * rng.uniform(0.6, 1.0)) * rng.uniform(0.82, 1.0)
        _spire(solid, rng, side * (x + girth * 0.75), mine, girth * rng.uniform(0.85, 1.15), look, cap=rng.uniform(1.35, 1.8) if rng.random() < 0.45 else 0.0, z=rng.normal(0.0, 0.12), start=high * 0.2, point=rng.uniform(0.7, 1.0))
        x += girth * 1.5
    for n in range(count):   # the wall
        _spire(solid, rng, side * (-span * 0.5 + (n + 0.5) * span / count), high * rng.uniform(0.3, 0.42), girth * rng.uniform(1.3, 1.6), look, z=-0.2, point=0.3, flare=0.1)
    _waste(solid, rng, 0.0, span * 0.62, rng.uniform(0.5, 0.9), look)


def _totem(solid, rng, spec, side):
    """A thin one, as tall as a three-storey house, that has kept its cap."""
    look = _hoodoo_look(rng, spec)
    high, girth = rng.uniform(9.5, 11.5), rng.uniform(0.8, 1.0)
    _spire(solid, rng, 0.0, high, girth, look, cap=rng.uniform(1.3, 1.6), lean=side * rng.normal(0.0, 0.012), point=0.9)
    _spire(solid, rng, -side * girth * 1.3, high * rng.uniform(0.3, 0.5), girth * 0.7, look, z=0.25, cap=rng.uniform(1.4, 1.8) if rng.random() < 0.5 else 0.0)
    _waste(solid, rng, 0.0, girth * 2.4, rng.uniform(0.5, 0.9), look)


def _goblin(solid, rng, spec, side):
    """Short and stout, three or four metres: a knob on a neck on a broad foot."""
    look = _hoodoo_look(rng, spec)
    high, girth = rng.uniform(2.8, 4.2), rng.uniform(1.0, 1.4)
    _spire(solid, rng, 0.0, high, girth, look, cap=rng.uniform(1.6, 2.2), point=1.0)
    if rng.random() < 0.6:
        _spire(solid, rng, side * girth * rng.uniform(1.5, 1.9), high * rng.uniform(0.45, 0.7), girth * 0.7, look, z=0.2, cap=rng.uniform(1.5, 2.0), point=1.0)
    _waste(solid, rng, 0.0, girth * 2.4, rng.uniform(0.3, 0.5), look)


def _cluster_of(solid, rng, spec, side):
    """Three or four of different heights standing close, as a ridge end breaks up."""
    look = _hoodoo_look(rng, spec)
    high, girth = rng.uniform(5.0, 8.0), rng.uniform(0.85, 1.1)
    x = -side * girth * 2.2
    for n in range(int(rng.integers(3, 5))):
        _spire(solid, rng, x, high * rng.uniform(0.45, 1.0), girth * rng.uniform(0.8, 1.15), look, cap=rng.uniform(1.4, 1.9) if rng.random() < 0.5 else 0.0, z=rng.uniform(-0.3, 0.3), lean=rng.normal(0.0, 0.015), point=rng.uniform(0.8, 1.0))
        x += side * girth * rng.uniform(1.5, 2.1)
    _waste(solid, rng, 0.0, girth * 4.0, rng.uniform(0.5, 0.9), look)


@material(tone=1.0, red=0.5, streaks=0.6, seed=0.0, check=0.0)
def navajo(p, own, n, s):
    """Dune sandstone weathered bare: buff to salmon to red. It is all cross-beds: sets a stride or two
    thick, each one's fine layers sloping one way and cut off flat by the set above; the weather etches
    every layer. Black and brown streaks run down it from wherever water pours off, and its backs are
    paler than its sides."""
    seed = float(s["seed"][0])
    # set boundaries are never ruled lines: they dip a little and wander up and down along the rock
    up = (p[:, 1] + (seed - 4.5) * 0.03 * p[:, 0] + 0.16 * noise(p * np.array([1.0, 0.3, 1.0]), 1.6, 1.0 + seed)
          + 0.35 * noise(p * np.array([1.0, 0.2, 1.0]), 4.0, 2.5 + seed) + 0.12 * np.sin(p[:, 0] * 0.9 + seed * 2.0)) / 0.85 + 2.2 * _level(p, p[:, 1], 2.4, 2.0 + seed)
    which = np.floor(up)
    part = up - which
    dip = np.sin(which * 12.9898 + seed * 5.0) * 43758.5453
    dip = dip - np.floor(dip)
    slope = (0.3 + 0.35 * dip) * np.where(np.sin(which * 3.7 + seed) > -0.5, 1.0, -1.0)
    lamina = np.sin((p[:, 1] - slope * p[:, 0] * (1.0 - 0.5 * part) + 0.03 * noise(p, 0.5, 3.0)) / 0.021)   # the layers flatten toward the foot of each set
    etched = ramp(lamina, 0.3, 0.9) * (0.35 + 0.65 * dip) * (0.5 + 0.5 * ramp(cloud(p, 0.9, 10.0 + seed), 0.3, 0.6))   # some sets show their layers more than others
    bound = (ramp(part, 0.05, 0.0) + ramp(part, 0.95, 1.0)) * 0.6
    base = mix(mix(_rgb(232, 204, 160), _rgb(226, 160, 116), ramp(s["red"] + (dip - 0.5) * 0.5 + (cloud(p, 2.5, 4.0 + seed) - 0.5) * 0.8, 0.2, 0.55)), _rgb(196, 106, 72), ramp(s["red"] + (dip - 0.5) * 0.4 + (cloud(p, 2.5, 4.0 + seed) - 0.5) * 0.8, 0.6, 0.95))
    colour = base * (1.0 - 0.1 * etched - 0.22 * np.clip(bound, 0.0, 1.0))[:, None]
    colour = mix(colour, colour * 1.06 + 10.0, ramp(n[:, 1], 0.4, 0.9) * 0.5)
    run = cloud(p * np.array([1.0, 0.04, 1.0]), 0.3, 5.0 + seed, 2)
    fine = cloud(p * np.array([1.0, 0.05, 1.0]), 0.07, 6.0, 2)
    streak = ramp(run + 0.5 * (fine - 0.5), 0.58, 0.64) * ramp(-n[:, 1], -0.9, -0.35) * s["streaks"]
    colour = mix(colour, mix(_rgb(104, 64, 50), _rgb(52, 42, 42), ramp(run + 0.3 * (fine - 0.5), 0.62, 0.7)), streak * 0.8)
    colour = mix(colour, _rgb(240, 226, 200), ramp(run, 0.36, 0.3) * ramp(fine, 0.6, 0.7) * 0.3)   # pale runs of salt and bleaching
    joint = ramp(np.abs(_level(p, p[:, 0] + 0.1 * noise(p, 0.8, 11.0), 0.7, 7.0 + seed) - 0.5), 0.016, 0.004) * s["check"] * ramp(cloud(p, 1.2, 12.0), 0.3, 0.5)
    colour = mix(colour, colour * 0.5, joint)
    return colour * (s["tone"] * _speckle(p, 8.0, 0.025))[:, None], -0.014 * etched - 0.03 * np.clip(bound, 0.0, 1.0) - 0.03 * joint + cloud(p, 0.5, 9.0, 2) * 0.03


def _swell(solid, rng, at, wide, high, deep, look, lean=0.0, yaw=0.0, under=None):
    """One smooth swell of slickrock standing `high` out of the ground."""
    under = high * rng.uniform(0.25, 0.5) if under is None else under
    radii = np.array([wide / np.sqrt(1.0 - (under / (under + high)) ** 2), under + high, deep])
    frame = turned(yaw, lean)
    centre = np.array([at[0], -under, at[1]])
    # never a clean egg: sheets of rock have spalled off its shoulders in flat-ish scars, and now and
    # then a joint has dropped one side off as a steep face
    cuts = []
    for n in range(int(rng.integers(1, 4))):
        way = np.array([rng.choice([-1.0, 1.0]) * rng.uniform(0.4, 1.0), rng.uniform(0.3, 1.0), rng.uniform(-0.6, 0.2)])
        cuts.append(_plane(radii, way, float(np.linalg.norm(way / np.linalg.norm(way) * radii)) * rng.uniform(0.74, 0.9)))
    if rng.random() < 0.45:
        way = np.array([rng.choice([-1.0, 1.0]), rng.uniform(-0.1, 0.25), rng.uniform(-0.3, 0.1)])
        cuts.append(_plane(radii, way, radii[0] * rng.uniform(0.62, 0.85)))
    solid.stone(centre, radii, navajo, frame, cuts, look)
    # lesser swells weathered out of its back, so the skyline is lumpy and no two are alike
    for n in range(int(rng.integers(2, 6))):
        a = rng.uniform(0.15, 0.85) * np.pi
        on = np.array([np.cos(a) * radii[0] * rng.uniform(0.55, 0.85), -under + np.sin(a) * (under + high) * rng.uniform(0.6, 0.85), rng.uniform(-0.3, 0.2) * deep])
        size = rng.uniform(0.18, 0.42)
        mine = np.array([radii[0] * size * rng.uniform(0.9, 1.6), (under + high) * size * rng.uniform(0.5, 0.9), deep * size * 1.2])
        solid.stone((at[0] + on[0], on[1], at[1] + on[2]), mine, navajo, turned(yaw, lean + rng.normal(0.0, 0.15)), [], {**look, "tone": look.get("tone", 1.0) * rng.normal(1.0, 0.03)})
    return centre, radii


def _sand(solid, rng, x, wide, look):
    """Sand shed by the rock, drifted against its foot."""
    for n in range(int(rng.integers(2, 4))):
        solid.stone((x + rng.uniform(-0.8, 0.8) * wide, -0.12, 0.9 + rng.uniform(0.0, 0.5)), (wide * rng.uniform(0.3, 0.6), rng.uniform(0.22, 0.34), 0.6), navajo, None, [], {**look, "streaks": 0.0, "check": 0.0, "tone": 1.08})


def _slick_look(rng, spec):
    return {**spec["look"], "seed": float(rng.uniform(0.0, 9.0)), "red": rng.uniform(0.15, 0.9), "tone": rng.normal(1.0, 0.03), "streaks": rng.uniform(0.4, 0.9)}


def _dome_of(solid, rng, spec, side):
    """A beehive dome: steep-sided, round-topped, with a lesser one grown against it."""
    look = _slick_look(rng, spec)
    wide, high = rng.uniform(2.4, 3.4), rng.uniform(2.6, 3.8)
    _swell(solid, rng, (0.0, 0.0), wide, high, wide * 0.8, look, lean=side * rng.normal(0.0, 0.04))
    _swell(solid, rng, (side * wide * rng.uniform(0.8, 1.1), 0.3), wide * rng.uniform(0.5, 0.7), high * rng.uniform(0.4, 0.6), wide * 0.5, look)
    if rng.random() < 0.6:
        _swell(solid, rng, (-side * wide * rng.uniform(0.9, 1.2), 0.5), wide * rng.uniform(0.3, 0.5), high * rng.uniform(0.15, 0.3), wide * 0.4, look)
    _sand(solid, rng, 0.0, wide * 1.3, look)


def _fin_of(solid, rng, spec, side):
    """A fin: a long narrow wall with a rounded top, seen at a slant so its thin end comes toward the eye."""
    look = {**_slick_look(rng, spec), "check": float(rng.random() < 0.4)}
    long, high = rng.uniform(3.2, 4.4), rng.uniform(2.4, 3.6)
    yaw = side * rng.uniform(0.2, 0.7)
    _swell(solid, rng, (0.0, 0.0), long, high, rng.uniform(0.8, 1.2), look, yaw=yaw, under=high * 1.2)
    _swell(solid, rng, (side * long * rng.uniform(0.3, 0.6), 0.0), long * 0.5, high * rng.uniform(1.05, 1.2), rng.uniform(0.7, 1.0), look, yaw=yaw, under=high * 0.8)
    _swell(solid, rng, (-side * long * rng.uniform(0.6, 0.9), 1.0), long * 0.35, high * rng.uniform(0.2, 0.35), 0.8, look)
    _sand(solid, rng, 0.0, long, look)


def _turtlebacks(solid, rng, spec, side):
    """Low rounded backs run together, head high, the kind you walk over."""
    look = {**_slick_look(rng, spec), "check": float(rng.random() < 0.3)}
    wide = rng.uniform(3.2, 4.6)
    x = -wide
    while x < wide * 0.8:
        mine = rng.uniform(0.9, 1.8)
        _swell(solid, rng, (x + mine, rng.uniform(-0.3, 0.4)), mine * rng.uniform(1.0, 1.25), rng.uniform(0.7, 1.9), mine * 0.8, look, lean=rng.normal(0.0, 0.05))
        x += mine * rng.uniform(1.0, 1.5)
    _sand(solid, rng, 0.0, wide, look)


def _tiered(solid, rng, spec, side):
    """A dome weathered in tiers: each set of cross-beds stands back a little from the one under it."""
    look = _slick_look(rng, spec)
    wide, high = rng.uniform(2.6, 3.6), rng.uniform(2.2, 3.4)
    tiers = int(rng.integers(3, 5))
    for n in range(tiers):
        share = n / tiers
        _swell(solid, rng, (side * share * wide * rng.uniform(0.0, 0.25), -0.1 * n), wide * (1.0 - share * 0.8) * rng.uniform(0.95, 1.05), high * (share + 1.0 / tiers) * rng.uniform(0.96, 1.04), wide * 0.8 * (1.0 - share * 0.7), look,
               under=high * (0.2 + 0.25 * share))
    _swell(solid, rng, (-side * wide * rng.uniform(0.9, 1.2), 0.4), wide * rng.uniform(0.35, 0.55), high * rng.uniform(0.2, 0.4), wide * 0.4, look)
    _sand(solid, rng, 0.0, wide * 1.2, look)


# ---- desert granite ----

@material(tone=1.0, varnish=0.5, seed=0.0, hollow=0.0)
def varnished(p, own, n, s):
    """Desert granite: coarse and tan inside, but what shows is its skin, varnished brown to near black
    by ten thousand years of dust and dew, darkest on the shoulders; where a flake has come off lately the
    pale rock shows with a sharp edge. Grainy and rough as coarse sandpaper, with no lichen and no moss."""
    seed = float(s["seed"][0])
    fresh = _rgb(222, 196, 156) * (0.92 + 0.16 * cloud(p, 0.6, 1.0))[:, None]
    fresh = mix(fresh, _rgb(150, 132, 112), ramp(noise(p, 0.03, 2.0), 0.66, 0.74) * 0.4)
    fresh = mix(fresh, _rgb(244, 232, 208), ramp(noise(p, 0.045, 3.0), 0.7, 0.78) * 0.4)
    coat = ramp(cloud(p, 0.9, 4.0 + seed) + 0.3 * n[:, 1] - 0.12 * n[:, 0] + (s["varnish"] - 0.5) * 1.1, 0.3, 0.75)
    brown = mix(_rgb(190, 146, 104), _rgb(112, 76, 58), ramp(cloud(p, 0.5, 5.0 + seed) + 0.9 * (s["varnish"] - 0.5), 0.3, 0.8))
    colour = mix(fresh, brown * (0.9 + 0.2 * dabs(p, 0.08, 6.0))[:, None], coat * 0.9)
    scar = ramp(cloud(p, 0.28, 7.0 + seed, 2) + 0.12 * dabs(p, 0.2, 8.0), 0.7, 0.715) * ramp(cloud(p, 0.9, 15.0 + seed), 0.45, 0.55)   # a flake gone
    colour = mix(colour, fresh * 1.03, scar * 0.8)
    foot = ramp(p[:, 1], 0.35 + 0.2 * noise(p, 0.5, 9.0), 0.05)   # the band the soil once covered
    colour = mix(colour, fresh * 0.97, foot * 0.7)
    pit = ramp(noise(p * np.array([1.0, 1.4, 1.0]), 0.12, 10.0), 0.7, 0.8) * ramp(cloud(p, 0.8, 11.0 + seed), 0.55, 0.66) * ramp(-n[:, 1], -0.5, 0.1)   # tafoni under the shoulders
    cave = ramp(noise(p * np.array([1.0, 1.5, 1.0]), 0.3, 16.0 + seed), 0.6, 0.66) * ramp(-n[:, 1], -0.45, -0.05) * ramp(n[:, 0] * 0.6 - n[:, 1], -0.4, 0.2) * s["hollow"]
    pit = np.maximum(pit, cave)
    colour = mix(colour, _rgb(72, 54, 46), pit * 0.75)
    return colour * (s["tone"] * _speckle(p, 12.0, 0.06))[:, None], cloud(p, 0.05, 13.0, 2) * 0.012 + cloud(p, 0.5, 14.0, 2) * 0.05 - 0.05 * pit - 0.012 * scar


def _joint_block(solid, rng, centre, half, look, square=None, yaw=None, tilt=None, slices=0, lean=0.0):
    """A joint block of desert granite, every corner worn round. With `slices`, cracked through that many
    times along one set of joints (`lean` off upright), the pieces still in place."""
    frame = turned(rng.normal(0.0, 0.5) if yaw is None else yaw, rng.normal(0.0, 0.1) if tilt is None else tilt)
    half = np.asarray(half, np.float64)
    if not slices:
        _lump(solid, rng, centre, half * 1.12, varnished, _toned(look, rng, 0.04), frame, flats=int(rng.integers(0, 2)), swells=int(rng.integers(2, 5)), blocky=rng.uniform(0.12, 0.22))
        return
    way = np.array([np.cos(lean), np.sin(lean), rng.normal(0.0, 0.15)])
    way /= np.linalg.norm(way)
    marks = np.sort(rng.uniform(-0.55, 0.55, slices)) * (abs(way[0]) * half[0] + abs(way[1]) * half[1])
    solid.stone(np.asarray(centre) - np.array([0.0, 0.0, 0.08]), half * 0.93, varnished, frame, [], {**look, "tone": 0.45})
    state = rng.bit_generator.state
    for n in range(slices + 1):
        planes = []
        if n > 0:
            planes.append((-way, -marks[n - 1] - 0.03))
        if n < slices:
            planes.append((way, marks[n] - 0.03))
        rng.bit_generator.state = state   # every piece is cut from the same boulder
        _lump(solid, rng, centre, half * 1.12, varnished, {**look, "tone": look.get("tone", 1.0) * (1.0 + 0.03 * np.sin(n * 2.3))}, frame, flats=1, swells=3, planes=planes, blocky=0.17)


def _grus(solid, rng, x, wide, look):
    """Grus: the coarse pale sand the boulders are rotting to, and a few small ones in it."""
    for n in range(int(rng.integers(2, 4))):
        solid.stone((x + rng.uniform(-0.6, 0.6) * wide, -0.1, 0.8 + rng.uniform(0.0, 0.4)), (wide * rng.uniform(0.25, 0.45), rng.uniform(0.14, 0.2), 0.5), varnished, None, [], {**look, "varnish": -0.6, "tone": 0.97})
    for n in range(int(rng.integers(2, 6))):
        r = rng.uniform(0.08, 0.2)
        block(solid, rng, (x + rng.uniform(-1.0, 1.0) * wide, r * 0.4, 1.3 + rng.uniform(0.0, 0.3)), (r * 1.2, r * 0.8, r), varnished, rng.uniform(1.1, 1.3), turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.2)), 1, _toned(look, rng, 0.06))


def _varnish_look(rng, spec):
    return {**spec["look"], "seed": float(rng.uniform(0.0, 9.0)), "varnish": rng.uniform(0.3, 0.9), "tone": rng.normal(1.0, 0.03)}


def _pile(solid, rng, spec, side):
    """A boulder pile as at Joshua Tree: great rounded joint blocks, the biggest on the ground, lesser ones
    lodged in the saddles between them and one on top, some cracked through; sand at the foot."""
    from stone import _resting
    look = _varnish_look(rng, spec)
    size = rng.uniform(0.95, 1.3)
    placed = []
    x = -side * size * 2.0
    rows = []
    for n in range(int(rng.integers(3, 5))):   # the ground row
        r = size * rng.uniform(0.75, 1.1)
        x += side * r * 0.95
        rows.append((x, r))
        x += side * r * rng.uniform(0.85, 1.0)
    for n in range(len(rows) - 1):   # one in each saddle, or nearly
        if rng.random() < 0.8:
            rows.append(((rows[n][0] + rows[n + 1][0]) * 0.5 + rng.normal(0.0, 0.1), min(rows[n][1], rows[n + 1][1]) * rng.uniform(0.6, 0.85)))
    if len(rows) > 3 and rng.random() < 0.7:
        rows.append(((rows[-1][0] + rows[-2][0]) * 0.5 if len(rows) > 4 else rows[-1][0] + rng.normal(0.0, 0.2), size * rng.uniform(0.4, 0.55)))
    for n, (x, r) in enumerate(rows):
        y = _resting(placed, x, r, sink=0.15)
        placed.append((x, y, r))
        tall = rng.uniform(0.8, 1.3)
        _joint_block(solid, rng, (x, y + r * (tall - 0.85) * 0.4, rng.normal(0.0, 0.08) * size + (0.25 if y > r else 0.0)), (r * rng.uniform(0.95, 1.2), r * tall, r * rng.uniform(0.9, 1.05)), look,
                     slices=int(rng.integers(1, 3)) if rng.random() < 0.3 else 0, lean=rng.choice([0.0, 1.57]) + rng.normal(0.0, 0.2))
    for n in range(int(rng.integers(1, 4))):   # what has rolled off
        r = size * rng.uniform(0.2, 0.36)
        _joint_block(solid, rng, (rng.choice([-1.0, 1.0]) * size * rng.uniform(1.6, 2.6), r * 0.6, 0.4), (r * 1.2, r * 0.85, r), look)
    _grus(solid, rng, 0.0, size * 2.0, look)


def _loaf(solid, rng, spec, side):
    """One great block cracked into slices like a loaf, the slices leaning."""
    look = _varnish_look(rng, spec)
    r = rng.uniform(1.1, 1.7)
    half = (r * rng.uniform(1.2, 1.6), r * rng.uniform(0.7, 0.95), r * 0.85)
    _joint_block(solid, rng, (0.0, half[1] * 0.8, 0.0), half, look, yaw=rng.normal(0.0, 0.15), tilt=side * rng.normal(0.0, 0.05), slices=int(rng.integers(2, 4)), lean=side * rng.uniform(0.1, 0.5))
    _joint_block(solid, rng, (-side * half[0] * rng.uniform(1.15, 1.4), r * 0.3, 0.3), (r * 0.4, r * 0.34, r * 0.36), look)
    _grus(solid, rng, 0.0, half[0] * 1.2, look)


def _stacked_two(solid, rng, spec, side):
    """Two or three blocks one on another along level joints, the top one smallest: what is left of a tall joint column."""
    look = _varnish_look(rng, spec)
    r = rng.uniform(0.9, 1.4)
    y = -0.1 * r
    x = 0.0
    for n in range(2):
        half = np.array([r * rng.uniform(1.05, 1.35), r * rng.uniform(0.6, 0.8), r * 0.9])
        _joint_block(solid, rng, (x, y + half[1] * 0.92, 0.0), half, look, tilt=rng.normal(0.0, 0.04), slices=1 if rng.random() < 0.3 else 0, lean=rng.normal(0.0, 0.2))
        y += half[1] * 1.72
        x += side * r * rng.uniform(-0.1, 0.3)
        r *= rng.uniform(0.6, 0.8)
    _joint_block(solid, rng, (side * rng.uniform(1.5, 2.2), 0.3, 0.3), (0.5, 0.4, 0.45), look)
    _grus(solid, rng, 0.0, 1.8, look)


def _lone(solid, rng, spec, side):
    """One or two boulders alone on the desert floor, waist to head high, dark with varnish."""
    look = {**_varnish_look(rng, spec), "varnish": rng.uniform(0.6, 1.0)}
    r = rng.uniform(0.5, 0.95)
    _joint_block(solid, rng, (0.0, r * 0.62, 0.0), (r * rng.uniform(1.0, 1.3), r * rng.uniform(0.75, 0.95), r), look)
    if rng.random() < 0.7:
        small = r * rng.uniform(0.4, 0.7)
        _joint_block(solid, rng, (side * (r + small) * rng.uniform(0.95, 1.3), small * 0.6, 0.2), (small * 1.2, small * 0.8, small), look)
    _grus(solid, rng, 0.0, r * 1.8, look)


def _tafoni(solid, rng, spec, side):
    """A boulder the weather has hollowed from underneath: caves and pockets in its shaded side, a hard
    varnished shell over them."""
    look = {**_varnish_look(rng, spec), "varnish": rng.uniform(0.5, 0.9), "hollow": 1.0}
    r = rng.uniform(1.0, 1.6)
    half = np.array([r * rng.uniform(1.0, 1.25), r * rng.uniform(0.8, 1.0), r * 0.9])
    centre = np.array([0.0, half[1] * 0.85, 0.0])
    _joint_block(solid, rng, centre, half, look, yaw=rng.uniform(0.0, 3.14))
    _joint_block(solid, rng, (-side * r * rng.uniform(1.4, 1.8), r * 0.25, 0.3), (r * 0.36, r * 0.3, r * 0.32), look)
    _grus(solid, rng, 0.0, r * 1.5, look)


# ---- tropical karst ----

@material(tone=1.0, soil=0.5, green=0.3)
def dogtooth(p, own, n, s):
    """Limestone under tropical rain: its skin grey-black with algae, paler in the flutes the rain runs
    down and where a point has snapped; pitted all over, with holes eaten right in; red earth round its
    foot and a green film in the damp."""
    pale = _rgb(196, 194, 186) * (0.9 + 0.2 * cloud(p, 0.3, 1.0))[:, None]
    skin = ramp(cloud(p, 0.4, 2.0) + 0.25 * n[:, 1] + 0.1, 0.3, 0.6)
    colour = mix(pale, _rgb(112, 112, 116) * (0.85 + 0.3 * dabs(p, 0.07, 3.0))[:, None], skin * 0.9)
    flute = ramp(noise(p * np.array([1.0, 0.05, 1.0]), 0.035, 4.0), 0.5, 0.7) * ramp(-np.abs(n[:, 1]), -0.9, -0.5)
    colour = mix(colour, pale * 0.95, flute * 0.5)
    pit = ramp(noise(p, 0.04, 5.0), 0.68, 0.76)
    colour = mix(colour, _rgb(44, 44, 48), pit * 0.7)
    hole = ramp(noise(p * np.array([1.0, 0.75, 1.0]), 0.12, 6.0), 0.73, 0.77) * ramp(p[:, 1], 0.05, 0.2)
    colour = mix(colour, _rgb(26, 26, 30), hole * 0.92)
    colour = mix(colour, _rgb(112, 124, 84), ramp(cloud(p, 0.3, 7.0), 0.55, 0.7) * ramp(-n[:, 0], -0.2, 0.6) * s["green"] * (1.0 - hole) * 0.6)
    colour = mix(colour, _rgb(156, 92, 64), ramp(p[:, 1], 0.22 + 0.2 * noise(p, 0.3, 8.0), 0.0) * s["soil"] * 0.75)
    return colour * (s["tone"] * _speckle(p, 9.0, 0.05))[:, None], -0.03 * pit - 0.07 * hole - 0.03 * flute + cloud(p, 0.08, 10.0, 2) * 0.02


def _tooth(solid, rng, x, high, r, look, lean=0.0, z=0.0, blunt=0.0):
    """One tooth of rain-eaten limestone: two or three blades grown together, each cut by steep facets
    that meet in edges and a point, so its outline is all notches. `blunt` rounds the tops off."""
    for k in range(int(rng.integers(2, 4))):
        tall = high * (1.0 if k == 0 else rng.uniform(0.4, 0.85))
        wide = r * (1.0 if k == 0 else rng.uniform(0.6, 0.9))
        at = x + (0.0 if k == 0 else rng.choice([-1.0, 1.0]) * r * rng.uniform(0.45, 0.95))
        cuts = []
        for flank in (-1.0, 1.0):
            for j in range(int(rng.integers(2, 4))):
                off = rng.uniform(0.12, 0.8) + 0.5 * blunt   # how far the facet lies back from upright
                way = np.array([flank * np.cos(off), np.sin(off), rng.normal(0.0, 0.25)])
                cuts.append((way / np.linalg.norm(way), rng.uniform(0.3, 0.62) + 0.2 * blunt, None))
        for j in range(int(rng.integers(1, 3))):
            way = np.array([rng.normal(0.0, 0.3), rng.uniform(0.15, 0.5), 1.0])
            cuts.append((way / np.linalg.norm(way), rng.uniform(0.35, 0.7), None))
        solid.stone((at, -tall * 0.3, z + 0.08 * k), (wide * 1.35, tall * 1.3, wide * rng.uniform(0.55, 0.85)), dogtooth, turned(rng.normal(0.0, 0.35), lean + rng.normal(0.0, 0.07)), cuts, _toned(look, rng, 0.05))


def _karst_foot(solid, rng, low, high, look, tall=0.3):
    """What the teeth stand on: the same rock, low and hackly, so they are one mass and not a row of pegs; and loose bits of it."""
    x = low
    while x < high:
        r = rng.uniform(0.25, 0.5)
        cuts = []
        for k in range(int(rng.integers(5, 9))):
            turn = rng.uniform(0.0, 2.0 * np.pi)
            way = np.array([np.cos(turn), rng.uniform(0.5, 1.4), np.sin(turn)])
            cuts.append((way / np.linalg.norm(way), rng.uniform(0.5, 0.8), None))
        solid.stone((x + r * 0.7, tall * 0.05, rng.uniform(0.1, 0.35)), (r, tall * rng.uniform(0.7, 1.5), r * 0.8), dogtooth, turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.08)), cuts, _toned(look, rng, 0.05))
        x += r * rng.uniform(0.6, 1.0)
    carpet(solid, rng, dogtooth, high - low + 0.5, 0.45, int(rng.integers(8, 18)), (0.03, 0.1), {**look, "soil": 0.2}, flat=0.7, square=1.6, middle=(low + high) * 0.5, front=0.03)


def _teeth(solid, rng, spec, side):
    """Dogtooth limestone: a ragged row of knee to waist high teeth, no two alike, all one rock."""
    look = spec["look"]
    x = -1.4
    while x < 1.4:
        r = rng.uniform(0.2, 0.42)
        _tooth(solid, rng, x + r * 0.8, rng.uniform(0.4, 1.15), r, look, lean=side * rng.normal(0.05, 0.1), z=rng.normal(0.0, 0.12))
        x += r * rng.uniform(0.9, 1.7)
    _karst_foot(solid, rng, -1.5, 1.45, look, tall=0.3)


def _pinnacle(solid, rng, spec, side):
    """One blade standing over head height, with its lesser teeth round it."""
    look = spec["look"]
    high, r = rng.uniform(2.2, 3.0), rng.uniform(0.6, 0.85)
    _tooth(solid, rng, 0.0, high, r, look, lean=side * rng.normal(0.03, 0.05))
    _tooth(solid, rng, side * r * 0.9, high * rng.uniform(0.5, 0.75), r * 0.8, look, lean=side * rng.normal(0.05, 0.05), z=0.15)
    for n in range(int(rng.integers(3, 6))):
        mine = rng.uniform(0.22, 0.4)
        _tooth(solid, rng, rng.choice([-1.0, 1.0]) * (r * 0.8 + rng.uniform(0.1, 0.9)), high * rng.uniform(0.15, 0.4), mine, look, lean=rng.normal(0.0, 0.12), z=rng.uniform(0.15, 0.5))
    _karst_foot(solid, rng, -r * 2.2, r * 2.2, look, tall=0.45)


def _knobs(solid, rng, spec, side):
    """Rounded knobs full of holes: limestone that has been under soil, now washed bare."""
    look = {**spec["look"], "soil": 0.8}
    x = -1.1
    for n in range(int(rng.integers(2, 5))):
        r = rng.uniform(0.35, 0.65)
        tall = r * rng.uniform(0.55, 1.0)
        _lump(solid, rng, (x + r, tall * 0.4, rng.normal(0.0, 0.1)), (r * 1.2, tall, r * 0.9), dogtooth, _toned(look, rng, 0.05), turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.2)), flats=3, swells=7, blocky=0.15)
        for k in range(int(rng.integers(1, 4))):
            _tooth(solid, rng, x + r * rng.uniform(0.3, 1.7), tall * rng.uniform(0.9, 1.7), r * rng.uniform(0.3, 0.5), look, lean=rng.normal(0.0, 0.12), z=rng.uniform(-0.2, 0.2), blunt=rng.uniform(0.2, 0.6))
        x += r * rng.uniform(1.3, 2.0)
    _karst_foot(solid, rng, -1.2, x, look, tall=0.2)


def _blades(solid, rng, spec, side):
    """Blades all leaning one way along the rock's grain, shoulder high, with slots between."""
    look = spec["look"]
    lean = side * rng.uniform(0.12, 0.3)
    x = -1.6
    while x < 1.6:
        r = rng.uniform(0.28, 0.5)
        _tooth(solid, rng, x + r * 0.8, rng.uniform(0.9, 2.0), r, look, lean=lean, z=rng.normal(0.0, 0.15))
        x += r * rng.uniform(1.0, 1.7)
    _karst_foot(solid, rng, -1.7, 1.65, look, tall=0.4)


# ---- the fallen giants of the Pacific forest ----

def _wood_settings(s, **changed):
    """A part's settings as timber.wood wants them, some of them changed."""
    base = {key: s[key] for key in timber.wood.settings}
    for key, value in changed.items():
        base[key] = np.full(len(s["tone"]), value)
    return base


@material(**timber.wood.settings, rot=0.0)
def conifer(p, own, n, s):
    """A great conifer long down in the rain forest: timber.wood's grain and cracks under its own skin.
    Its bark is thick, red-brown and deeply furrowed, and comes off in slabs; where it is bare and
    old the wood has gone to red rot, breaking into brick-shaped blocks (`rot`); and moss lies thick
    on it, yellow-green in the light and deep green in the folds, with the forest's brown needles
    caught on top."""
    colour, relief = timber.wood(p, own, n, _wood_settings(s, moss=0.0, bark=0.0, tone=1.0))
    cube = dabs(own, (0.14, 0.09, 0.09), 20.0)
    rotten = ramp(cloud(p, 0.5, 21.0) + (s["rot"] - 0.5), 0.42, 0.58) * (s["rot"] > 0.0)
    colour = mix(colour, mix(_rgb(156, 88, 56), _rgb(108, 60, 42), cube), rotten * 0.85)
    relief = relief - rotten * 0.02 * ramp(cube, 0.3, 0.2)
    sheet = ramp(cloud(own / np.array([2.5, 0.6, 0.6]), 0.5, 5.0), 0.62 - 0.5 * s["bark"], 0.66 - 0.5 * s["bark"]) * (s["bark"] > 0.0)
    ridge = dabs(own, (0.9, 0.08, 0.08), 22.0)
    furrow = ramp(noise(own / np.array([1.2, 0.05, 0.05]), 1.0, 23.0), 0.56, 0.68)
    rind = mix(_rgb(136, 98, 76), _rgb(116, 102, 92), s["black"]) * (0.78 + 0.4 * ridge)[:, None]
    rind = mix(rind, _rgb(56, 42, 36), furrow * 0.85)
    colour = mix(colour, rind, sheet)
    relief = relief + sheet * (0.03 - 0.04 * furrow)
    grows = n[:, 1] * 0.85 + 0.3 * n[:, 0] + 1.3 * (cloud(p, 0.7, 10.0, 2) - 0.5) + 0.4 * (dabs(p, 0.15, 15.0) - 0.5)
    cap = ramp(grows, 1.05 - 1.6 * s["moss"], 1.2 - 1.6 * s["moss"]) * (s["moss"] > 0.0)
    green = mix(_rgb(126, 144, 58), _rgb(70, 98, 44), dabs(p, 0.09, 11.0)) * (0.86 + 0.28 * dabs(p, 0.04, 12.0))[:, None]
    green = mix(green, _rgb(152, 158, 70), ramp(cloud(p, 0.35, 14.0), 0.6, 0.7) * 0.6)
    green = mix(green, _rgb(112, 86, 58), ramp(n[:, 1], 0.75, 0.92) * ramp(dabs(p, 0.1, 16.0), 0.66, 0.74) * 0.7)
    colour = mix(colour, green, cap)
    relief = relief + cap * (0.03 + 0.05 * cloud(p, 0.16, 13.0))
    return colour * s["tone"][:, None], relief


@material(**timber.end_wood.settings, ring=0.035, silver=0.0)
def ring_end(p, own, n, s):
    """The end of a big log, sawn or broken: its growth rings round the heart (as many as the picture can
    show), red-brown heartwood inside a pale band of sapwood, brown rot round any hollow; `silver` is
    the same bleached by the sea."""
    base = {key: s[key] for key in timber.end_wood.settings}
    colour, relief = timber.end_wood(p, own, n, {**base, "tone": np.ones(len(p))})
    r = np.maximum(s["r"], 1e-6)
    across = np.hypot(own[:, 1], own[:, 2]) / r
    rings = np.sin((across + 0.04 * noise(own, 0.3, 30.0)) * r / s["ring"] * 2.0 * np.pi)
    hole = ramp(-across, -s["pipe"] - 0.06, -s["pipe"] + 0.03) * (s["pipe"] > 0.0)
    heart = mix(_rgb(212, 172, 124), _rgb(176, 104, 68), np.clip(ramp(-across, -0.8, -0.55) * (0.55 + 0.45 * s["red"]), 0.0, 1.0))
    heart = mix(heart, _rgb(204, 200, 192), s["silver"] * 0.85) * (1.0 + (0.07 - 0.03 * s["silver"]) * rings)[:, None]
    colour = mix(colour, heart, (1.0 - hole) * (0.72 - 0.25 * s["silver"]) * (1.0 - s["char"]))
    colour = mix(colour, _rgb(122, 70, 48), ramp(-across, -s["pipe"] - 0.3, -s["pipe"]) * (s["pipe"] > 0.0) * (s["pipe"] < 2.0) * (1.0 - hole) * 0.7)
    return colour * s["tone"][:, None], relief - 0.004 * rings


@material(tone=1.0, dry=0.0)
def frond(p, own, n, s):
    """A sword fern's frond: dark shining green, toothed down both edges."""
    green = mix(_rgb(48, 94, 40), _rgb(100, 146, 56), dabs(own, (0.08, 0.2, 0.2), 1.0))
    gap = ramp(np.sin(own[:, 0] / 0.03 * 2.0 * np.pi), 0.3, 0.9)
    colour = mix(green * (1.0 - 0.4 * gap)[:, None], _rgb(150, 110, 64), s["dry"])
    return colour * s["tone"][:, None], -0.006 * gap


@material(tone=1.0)
def needles(p, own, n, s):
    """A young hemlock's sprays: flat, dark blue-green above, paler where the light catches the new growth."""
    green = mix(_rgb(36, 76, 50), _rgb(82, 124, 70), dabs(p, 0.05, 1.0)) * (0.85 + 0.3 * dabs(p, 0.02, 2.0))[:, None]
    green = mix(green, _rgb(126, 160, 86), ramp(n[:, 1], 0.5, 0.95) * ramp(dabs(p, 0.03, 4.0), 0.5, 0.7) * 0.6)
    return green * s["tone"][:, None], cloud(p, 0.05, 3.0, 2) * 0.02


def _reskin(solid, start, wood=conifer, end=ring_end, settings=None):
    """Give every part timber.py has laid since `start` this module's own wood and log ends (timber's
    shapes take no material of their own)."""
    for at in range(start, len(solid._look)):
        stuff, along, look = solid._look[at]
        if stuff is timber.wood:
            solid._look[at] = (wood, along, {**look, **(settings or {})})
        elif stuff is timber.end_wood and look.get("pipe", 0.0) < 2.0:
            solid._look[at] = (end, along, {**look, **(settings or {})})


def _fern(solid, rng, at, size, fronds=None):
    """A sword fern: a shuttlecock of arching fronds from one crown, `size` metres long."""
    at = np.asarray(at, np.float64)
    t = np.linspace(0.03, 1.0, 9)
    for n in range(fronds or int(rng.integers(7, 12))):
        turn = rng.uniform(0.0, 2.0 * np.pi)
        out = np.array([np.cos(turn), 0.0, np.sin(turn) * 0.8])
        long = size * rng.uniform(0.7, 1.15)
        rise, droop = rng.uniform(0.6, 1.2), rng.uniform(0.9, 1.5)
        line = at + out[None, :] * (long * t * (1.0 - 0.2 * t))[:, None] + UP[None, :] * (long * (rise * t - droop * t * t))[:, None]
        wide = long * 0.1 * np.sin(np.pi * t ** 0.75) ** 0.8 + 0.018
        solid.limb(line, wide, frond, {"tone": rng.uniform(0.8, 1.15), "dry": float(rng.random() < 0.1)}, squash=(0.5, 1.0), grounded=False, start=rng.uniform(0.0, 5.0))


def _seedling(solid, rng, at, high, stilts=0.0):
    """A young western hemlock started on a log: a thin stem with a nodding tip and flat drooping sprays in
    tiers, widest low down. With `stilts`, its roots have gone down round the log to the ground."""
    at = np.asarray(at, np.float64)
    lean = rng.normal(0.0, 0.05)
    top = at + np.array([lean * high, high, 0.0])
    nod = top + np.array([rng.choice([-1.0, 1.0]) * high * 0.08, -high * 0.02, 0.0])
    r = 0.012 + high * 0.012
    solid.limb(np.array([at - UP * 0.05, (at + top) * 0.5, top, nod]), np.array([r, r * 0.8, r * 0.5, r * 0.45]), timber.wood, {"warm": 0.6, "dark": 0.3, "bark": 1.0}, grounded=False)
    tiers = int(high / 0.17) + 2
    for k in range(tiers):
        share = (k + 0.5) / tiers
        y = high * (0.2 + 0.8 * share)
        reach = high * 0.3 * (1.0 - share) ** 0.8 + 0.06
        for b in range(int(rng.integers(2, 5))):
            turn = rng.uniform(0.0, 2.0 * np.pi)
            out = np.array([np.cos(turn), -rng.uniform(0.15, 0.4), np.sin(turn) * 0.7])
            out /= np.linalg.norm(out)
            solid.stone(at + np.array([lean * y, y, 0.0]) + out * reach * 0.55, (reach * 0.55, reach * 0.14 + 0.02, reach * 0.32), needles, frame_along(out), [], {"tone": rng.uniform(0.85, 1.15)}, grounded=False)
    for n in range(int(stilts)):
        turn = rng.uniform(-0.3, 3.44)
        out = np.array([np.cos(turn), 0.0, abs(np.sin(turn)) * 0.8 + 0.1])
        drop = at[1]
        solid.limb(np.array([at + UP * 0.1, at + out * drop * 0.5 - UP * drop * 0.2, at + out * drop * 0.75 - UP * (drop + 0.1)]), np.array([r * 1.6, r * 1.3, r * 0.9]), timber.wood, {"warm": 0.6, "dark": 0.3, "bark": 1.0})


def _conk(solid, rng, at, r):
    """A bracket fungus on the side of a log: a shelf, brown above and pale under."""
    solid.stone(at, (r, r * 0.34, r * 0.7), cobble, None, [(np.array([0.0, -1.0, 0.0]), 0.12, None)], {"hue": float(rng.choice([0.55, 0.25])), "tone": rng.uniform(0.95, 1.15)}, grounded=False)


def _dress(solid, rng, line, wide, ferns=0, seedlings=0, conks=0, cushions=0, tall=(0.4, 2.0), span=(0.06, 0.94), stilts=0):
    """What grows on a nurse log: young hemlocks in a row along its back, sword ferns on its back and
    shoulder, cushions of moss, and brackets on its side."""
    t = np.linspace(0.0, 1.0, len(line))

    def upon(share, off):
        centre = np.array([np.interp(share, t, line[:, k]) for k in range(3)])
        w = float(np.interp(share, t, wide))
        ahead = np.array([np.interp(min(share + 0.05, 1.0), t, line[:, k]) for k in range(3)]) - np.array([np.interp(max(share - 0.05, 0.0), t, line[:, k]) for k in range(3)])
        toward = np.cross(ahead, UP)
        toward = toward / max(np.linalg.norm(toward), 1e-9) * (1.0 if toward[2] >= 0.0 else -1.0)
        return centre + UP * w * 0.9 * np.cos(off) + toward * w * np.sin(off), w

    for n in range(cushions):
        at, w = upon(rng.uniform(*span), rng.uniform(-0.3, 0.8))
        solid.stone(at, (rng.uniform(0.25, 0.6), rng.uniform(0.07, 0.14), 0.3), timber.moss, None, [], {"tone": rng.uniform(0.9, 1.2)}, grounded=False)
    for n in range(seedlings):
        at, w = upon(rng.uniform(*span), rng.normal(0.0, 0.25))
        _seedling(solid, rng, at - UP * 0.04, tall[0] + (tall[1] - tall[0]) * rng.random() ** 1.6, stilts=stilts if n == 0 else 0)
    for n in range(ferns):
        at, w = upon(rng.uniform(*span), rng.uniform(-0.2, 1.0))
        _fern(solid, rng, at - UP * 0.03, rng.uniform(0.5, 0.95))
    for n in range(conks):
        at, w = upon(rng.uniform(*span), rng.uniform(1.25, 1.75))
        _conk(solid, rng, at, rng.uniform(0.1, 0.22))


def _conifer_look(rng, spec, **more):
    return {**spec["look"], "tone": spec["look"].get("tone", 1.0) * rng.normal(1.0, 0.04), **more}


def _ground_ferns(solid, rng, low, high, count):
    for n in range(count):
        _fern(solid, rng, (rng.uniform(low, high), 0.02, rng.uniform(2.2, 2.6)), rng.uniform(0.5, 0.85))


def _nurse_log(solid, rng, spec, side):
    """The nurse log: a giant lying across the picture, green all along its back, a row of young hemlocks
    and ferns growing on it."""
    look = _conifer_look(rng, spec, moss=rng.uniform(0.75, 0.92), bark=rng.uniform(0.1, 0.4), rot=rng.uniform(0.3, 0.7))
    long, r = rng.uniform(9.0, 11.5), rng.uniform(0.75, 1.1)
    line, wide = timber.lying(solid, rng, long, r, look, side, yaw=rng.uniform(0.05, 0.3), sunk=rng.uniform(0.2, 0.3), taper=0.82, pipe=float(rng.choice([0.0, 0.45])), squash=(0.9, 1.0), wobble=0.02, lumps=0.07, swell=0.25, end_look={"red": 0.5})
    timber.litter(solid, rng, -long * 0.5, long * 0.5, int(rng.integers(6, 12)), {**look, "wet": 0.6}, long=(0.4, 1.4))
    _reskin(solid, 0)
    _dress(solid, rng, line, wide, ferns=int(rng.integers(3, 7)), seedlings=int(rng.integers(4, 8)), conks=int(rng.integers(0, 4)), cushions=int(rng.integers(2, 5)), tall=(0.4, 2.4))
    _ground_ferns(solid, rng, -long * 0.45, long * 0.45, int(rng.integers(1, 4)))


def _bucked(solid, rng, spec, side):
    """A windfall the trail crew or the loggers sawed through: two or three lengths with clean round ends, rings showing."""
    look = _conifer_look(rng, spec, moss=rng.uniform(0.2, 0.5), bark=rng.uniform(0.6, 0.95))
    r = rng.uniform(0.65, 1.0)
    yaw = rng.uniform(0.5, 0.9)
    x = -side * 3.2
    pieces = []
    for n in range(int(rng.integers(2, 4))):
        part = rng.uniform(1.8, 3.4)
        mine = yaw + rng.normal(0.0, 0.12)
        reach = part * np.cos(mine) + 2.0 * r * np.sin(mine)
        pieces.append(timber.lying(solid, rng, part, r * rng.uniform(0.92, 1.0), {**look, "tone": look["tone"] * rng.normal(1.0, 0.03)}, side, yaw=mine, sunk=rng.uniform(0.08, 0.16), taper=0.97, swell=0.0, broken="no", middle=x + side * reach * 0.5,
                                   end_look={"red": rng.uniform(0.4, 0.9)}, lumps=0.04, wobble=0.005))
        x += side * (reach + rng.uniform(0.2, 0.7))
    timber.litter(solid, rng, -3.5, 3.5, int(rng.integers(5, 10)), {**look, "wet": 0.5}, long=(0.3, 1.0))
    _reskin(solid, 0)
    for line, wide in pieces:
        _dress(solid, rng, line, wide, ferns=int(rng.integers(0, 2)), seedlings=int(rng.integers(0, 2)), cushions=1, tall=(0.3, 0.9), span=(0.2, 0.8))
    _ground_ferns(solid, rng, -3.5, 3.5, int(rng.integers(1, 3)))


def _springboard_stump(solid, rng, spec, side):
    """An old-growth stump as the hand fallers left it: cut two or three metres up, above the swell of the
    butt, with the notches their springboards stood in still in its sides; grey, part charred by the slash
    fire, with moss, a fern and a young tree on its top."""
    look = _conifer_look(rng, spec, moss=rng.uniform(0.3, 0.6), wet=0.2, warm=0.2, pale=0.2)
    high, r = rng.uniform(2.4, 3.6), rng.uniform(0.85, 1.25)
    timber._stump(solid, rng, {**spec, "look": look}, side, high=high, r=r, char=float(rng.choice([0.0, 0.45])), flare=rng.uniform(0.45, 0.62))
    _reskin(solid, 0, settings={"rot": rng.uniform(0.0, 0.5)})
    for n in range(int(rng.integers(2, 5))):
        solid.stone((rng.uniform(-0.6, 0.6) * r, high + 0.03, rng.uniform(-0.2, 0.6) * r), (rng.uniform(0.25, 0.5), rng.uniform(0.08, 0.16), 0.35), timber.moss, None, [], {"tone": rng.uniform(0.9, 1.2)}, grounded=False)
    if rng.random() < 0.8:
        _seedling(solid, rng, (rng.uniform(-0.4, 0.4) * r, high, 0.2 * r), rng.uniform(0.7, 1.8))
    for n in range(int(rng.integers(1, 3))):
        _fern(solid, rng, (rng.uniform(-0.6, 0.6) * r, high + 0.02, rng.uniform(0.0, 0.7) * r), rng.uniform(0.4, 0.7))
    _ground_ferns(solid, rng, -r * 2.2, r * 2.2, int(rng.integers(1, 4)))


def _root_wad(solid, rng, spec, side):
    """A giant the wind threw: its plate of roots standing three metres on edge, earth and stones in it, the trunk run out behind."""
    look = _conifer_look(rng, spec, moss=rng.uniform(0.4, 0.7))
    long, r, plate = rng.uniform(7.0, 9.0), rng.uniform(0.7, 0.95), rng.uniform(2.2, 2.9)
    timber._root_plate(solid, rng, {**spec, "look": look}, side, long=long, r=r, plate=plate)
    _reskin(solid, 0)
    butt, end = np.array([-side * long * 0.35, plate * 0.82, 0.0]), np.array([-side * long * 0.35 + side * long * 0.97, r * 0.75, 0.0])
    line = butt + (end - butt) * np.linspace(0.0, 1.0, 9)[:, None] + np.array([0.0, 0.0, r * 0.6])   # near enough to where timber laid it
    _dress(solid, rng, line, np.full(9, r * 0.92), ferns=int(rng.integers(2, 5)), seedlings=int(rng.integers(1, 4)), cushions=int(rng.integers(1, 4)), tall=(0.3, 1.2), span=(0.25, 0.9))
    for n in range(int(rng.integers(1, 3))):   # ferns have taken to the top of the root plate
        _fern(solid, rng, (butt[0] + rng.normal(0.0, 0.2), plate * 1.55, 0.3), rng.uniform(0.4, 0.7))
    _ground_ferns(solid, rng, -long * 0.3, long * 0.5, int(rng.integers(1, 3)))


def _butt_on(solid, rng, spec, side):
    """A giant lying nearly end on: the great round of its butt, two metres and more across, rot at its heart, moss and ferns over its top."""
    look = _conifer_look(rng, spec, moss=rng.uniform(0.6, 0.85), bark=rng.uniform(0.3, 0.8), rot=0.3)
    long, r = rng.uniform(7.0, 10.0), rng.uniform(1.0, 1.4)
    line, wide = timber.lying(solid, rng, long, r, look, side, yaw=rng.uniform(1.25, 1.46), sunk=rng.uniform(0.1, 0.18), pipe=float(rng.choice([0.0, 0.3, 0.5])), taper=0.8, swell=0.2, end_look={"red": rng.uniform(0.3, 0.8)}, lumps=0.05, wobble=0.01)
    timber.litter(solid, rng, -r * 2.5, r * 2.5, int(rng.integers(4, 9)), {**look, "wet": 0.6})
    _reskin(solid, 0)
    _dress(solid, rng, line, wide, ferns=int(rng.integers(2, 5)), seedlings=int(rng.integers(1, 4)), cushions=2, tall=(0.4, 1.6), span=(0.03, 0.45))
    _ground_ferns(solid, rng, -r * 2.2, r * 2.2, int(rng.integers(1, 4)))


def _top_toward(solid, rng, spec, side):
    """A giant lying slantwise, its butt away in the trees and its broken top come toward the eye."""
    look = _conifer_look(rng, spec, moss=rng.uniform(0.5, 0.8), bark=rng.uniform(0.2, 0.7), rot=rng.uniform(0.0, 0.5))
    long, r = rng.uniform(10.0, 13.0), rng.uniform(0.75, 1.05)
    line, wide = timber.lying(solid, rng, long, r, look, side, yaw=-rng.uniform(0.75, 1.1), sunk=rng.uniform(0.12, 0.2), pipe=float(rng.choice([0.0, 0.4])), taper=0.62, swell=0.25, wobble=0.02, lumps=0.06)
    timber.stubs(solid, rng, line, wide, look, int(rng.integers(1, 4)), long=(1.0, 2.5), thick=(0.14, 0.24))
    timber.litter(solid, rng, line[0][0], line[-1][0], int(rng.integers(5, 10)), {**look, "wet": 0.6})
    _reskin(solid, 0)
    _dress(solid, rng, line, wide, ferns=int(rng.integers(2, 6)), seedlings=int(rng.integers(2, 5)), conks=int(rng.integers(0, 3)), cushions=2, tall=(0.4, 1.8), span=(0.4, 0.95))
    _ground_ferns(solid, rng, -3.0, 3.0, int(rng.integers(1, 3)))


def _snapped(solid, rng, spec, side):
    """A trunk the wind snapped four or five metres up: the splintered stub still standing in its bark, and the top lying beside it."""
    look = _conifer_look(rng, spec, moss=rng.uniform(0.2, 0.45), bark=rng.uniform(0.6, 0.95))
    high, r = rng.uniform(3.6, 5.4), rng.uniform(0.6, 0.85)
    lean = side * rng.uniform(0.0, 0.05) * high
    x = -side * 3.2
    top = timber.end_face(solid, (x + lean, high, 0.0), (side * 0.3, 1.0, 0.2), r * 0.8, {"pipe": 0.5, "red": 0.6})
    line, wide = timber.trunk(solid, rng, (x, -0.2, 0.0), (x + lean, high, 0.0), r * 1.3, r * 0.82, look, swell=0.45, wobble=0.012, lumps=0.06, sawn=(None, top))
    timber.splinters(solid, rng, line[-1], (side * rng.normal(0.2, 0.1), 1.0, 0.0), wide[-1], {**look, "bark": 0.0, "moss": 0.0, "warm": 0.8}, count=12, long=3.0)
    for n in range(int(rng.integers(4, 7))):   # the spurs of its roots
        turn = rng.uniform(-0.2, 3.34)
        out = np.array([np.cos(turn), 0.0, abs(np.sin(turn)) * 0.8 + 0.1])
        solid.limb(np.array([x, 0.0, 0.0]) + np.array([out * r * 0.8 + UP * r * rng.uniform(0.8, 1.3), out * r * 1.4 + UP * r * 0.35, out * r * rng.uniform(1.8, 2.4) - UP * 0.1]), np.array([r * 0.45, r * 0.36, r * 0.2]), timber.wood, look, squash=(1.3, 0.6))
    fallen = timber.lying(solid, rng, rng.uniform(5.0, 6.5), r * 0.8, {**look, "moss": look["moss"] * 0.6}, side, yaw=rng.uniform(0.1, 0.4), sunk=0.14, middle=side * rng.uniform(1.6, 2.0), taper=0.6, pipe=0.0, end_look={"red": 0.7}, swell=0.0)
    timber.stubs(solid, rng, fallen[0], fallen[1], look, int(rng.integers(1, 4)), long=(1.0, 2.5), thick=(0.14, 0.24))
    timber.litter(solid, rng, -4.0, 4.5, int(rng.integers(8, 14)), {**look, "bark": 1.0}, long=(0.4, 1.4))
    _reskin(solid, 0)
    for n in range(int(rng.integers(1, 4))):
        _conk(solid, rng, (x + lean * 0.5 + rng.uniform(-0.5, 0.5) * r, high * rng.uniform(0.3, 0.8), r * 1.0), rng.uniform(0.12, 0.22))
    _dress(solid, rng, fallen[0], fallen[1], ferns=int(rng.integers(1, 3)), seedlings=int(rng.integers(0, 2)), cushions=1, tall=(0.3, 0.9))
    _ground_ferns(solid, rng, -4.0, 4.0, int(rng.integers(2, 4)))


def _crossed_giants(solid, rng, spec, side):
    """One giant fallen across another that lies end on to the eye."""
    under = _conifer_look(rng, spec, moss=rng.uniform(0.6, 0.85), bark=rng.uniform(0.2, 0.6), rot=0.4)
    r0 = rng.uniform(0.8, 1.05)
    low = timber.lying(solid, rng, rng.uniform(5.0, 7.0), r0, under, -side, yaw=rng.uniform(0.95, 1.25), sunk=0.18, pipe=float(rng.choice([0.0, 0.45])), broken="no", middle=side * 1.4, end_look={"red": 0.5}, lumps=0.05)
    look = _conifer_look(rng, spec, moss=rng.uniform(0.3, 0.6), bark=rng.uniform(0.5, 0.9))
    long, r = rng.uniform(9.0, 11.0), rng.uniform(0.45, 0.62)
    rise = np.arcsin(np.clip((r0 * 2.0 * 0.8) / (long * 0.6), 0.0, 0.5))
    way = np.array([side * np.cos(rise), np.sin(rise), -0.12])
    a = np.array([-side * long * 0.45, r * 0.7, 1.3])
    face = timber.end_face(solid, a, -way, r * 1.1, {"pipe": 0.0, "red": 0.7})
    line, wide = timber.trunk(solid, rng, a, a + way * long, r, r * 0.72, look, sawn=(face, None), swell=0.14, wobble=0.012, lumps=0.05)
    timber.splinters(solid, rng, line[-1], line[-1] - line[-2], wide[-1], {**look, "bark": 0.0, "moss": 0.0, "warm": 0.8})
    timber.stubs(solid, rng, line, wide, look, int(rng.integers(1, 4)), long=(1.2, 3.0), thick=(0.16, 0.26))
    timber.litter(solid, rng, -long * 0.5, long * 0.5, int(rng.integers(6, 12)), {**look, "wet": 0.6}, long=(0.4, 1.4))
    _reskin(solid, 0)
    _dress(solid, rng, low[0], low[1], ferns=int(rng.integers(1, 4)), seedlings=int(rng.integers(1, 3)), cushions=1, tall=(0.4, 1.4), span=(0.03, 0.3))
    _dress(solid, rng, line, wide, ferns=int(rng.integers(1, 3)), cushions=1, span=(0.05, 0.4))
    _ground_ferns(solid, rng, -long * 0.4, long * 0.4, int(rng.integers(2, 4)))


def _mouldering(solid, rng, spec, side):
    """A log two centuries down: slumped, broken into lengths of red rot, all moss, a sapling astride it with its roots gone down to the ground."""
    look = _conifer_look(rng, spec, moss=rng.uniform(0.9, 1.0), wet=0.7, rot=1.0)
    long, r = rng.uniform(7.0, 9.5), rng.uniform(0.75, 1.0)
    x = -side * long * 0.5
    yaw = rng.uniform(0.05, 0.3)
    pieces = []
    for n in range(int(rng.integers(2, 4))):
        part = long * rng.uniform(0.28, 0.42)
        pieces.append(timber.lying(solid, rng, part, r, look, side, yaw=yaw + rng.normal(0.0, 0.12), sunk=rng.uniform(0.25, 0.36), taper=0.9, squash=(rng.uniform(0.55, 0.75), 1.1), wobble=0.03, lumps=0.14, broken="no", middle=x + side * part * 0.5, swell=0.0,
                                   pipe=0.35, end_look={"red": 1.0}))
        x += side * (part * np.cos(yaw) + rng.uniform(0.1, 0.5))
        r *= rng.uniform(0.8, 0.94)
    carpet(solid, rng, cobble, long * 0.9, 0.5, int(rng.integers(20, 40)), (0.03, 0.09), {"hue": 0.7, "tone": 0.9}, flat=0.7, square=1.5, front=0.02)   # crumbs of red rot
    _reskin(solid, 0)
    for n, (line, wide) in enumerate(pieces):
        _dress(solid, rng, line, wide * 0.72, ferns=int(rng.integers(1, 4)), seedlings=int(rng.integers(1, 3)), cushions=int(rng.integers(1, 3)), tall=(1.4, 3.2) if n == 0 else (0.4, 1.6), stilts=4 if n == 0 else 0, span=(0.15, 0.85))
    _ground_ferns(solid, rng, -long * 0.45, long * 0.45, int(rng.integers(2, 5)))


def _butt_toward(solid, rng, spec, side):
    """A giant not long down, lying at a slant with its butt toward the eye: bark still on it in its furrows, slabs of it shed on the ground."""
    look = _conifer_look(rng, spec, moss=rng.uniform(0.15, 0.4), bark=rng.uniform(0.75, 1.0), wet=0.2)
    long, r = rng.uniform(8.0, 10.0), rng.uniform(0.85, 1.2)
    line, wide = timber.lying(solid, rng, long, r, look, side, yaw=rng.uniform(0.5, 0.85), sunk=0.12, taper=0.72, pipe=0.0, end_look={"red": rng.uniform(0.6, 1.0)}, wobble=0.015, lumps=0.05, swell=0.3)
    timber.stubs(solid, rng, line, wide, look, int(rng.integers(1, 4)), long=(1.0, 2.2), thick=(0.14, 0.24))
    timber.litter(solid, rng, line[0][0], line[-1][0], int(rng.integers(6, 12)), {**look, "bark": 1.0}, long=(0.5, 1.6))
    for n in range(int(rng.integers(2, 5))):   # slabs of bark
        w = rng.uniform(0.3, 0.6)
        block(solid, rng, (line[0][0] + side * rng.uniform(-0.5, 3.0), 0.02, 2.2 + rng.uniform(0.0, 0.3)), (w, 0.05, w * 0.5), timber.wood, 1.5, turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.15)), 2, {**look, "bark": 1.0, "moss": 0.0}, grounded=False)
    _reskin(solid, 0)
    _dress(solid, rng, line, wide, ferns=int(rng.integers(0, 3)), conks=int(rng.integers(1, 4)), cushions=1, span=(0.1, 0.9))
    _ground_ferns(solid, rng, -long * 0.4, long * 0.4, int(rng.integers(1, 4)))


# ---- the thin dead wood of the north ----

def _pole_look(rng, spec, char=0.0):
    return {**spec["look"], "tone": spec["look"].get("tone", 1.0) * rng.normal(1.0, 0.06), "bark": float(rng.choice([0.0, 0.0, 0.3, 0.6])) * (char < 0.5), "char": char * rng.uniform(0.75, 1.1) if char else 0.0, "pale": rng.uniform(0.2, 0.6)}


def _pole(solid, rng, a, b, r, look, stubs=1.0, grounded=True, taper=0.5, plate=0.0, snapped=False):
    """One spruce or pine pole from butt `a` to top `b`: straight, thin, evenly tapered, and bristling with
    the stubs of its dead branches. With `plate`, the flat plate of its roots (so wide) stands at its butt."""
    a, b = np.asarray(a, np.float64), np.asarray(b, np.float64)
    long = np.linalg.norm(b - a)
    way = (b - a) / long
    face = timber.end_face(solid, a, -way, r, {"tone": look.get("tone", 1.0), "char": look.get("char", 0.0)})
    line, wide = timber.trunk(solid, rng, a, b, r, r * taper, look, wobble=0.005, lumps=0.03, sawn=(None if plate else face, None), grounded=grounded, swell=0.25)
    if snapped:
        timber.splinters(solid, rng, line[-1], way, wide[-1], look, count=5, long=2.4)
    frame = frame_along(way)
    for n in range(int(long * rng.uniform(1.6, 3.2) * stubs)):
        share = rng.uniform(0.2, 0.97)
        turn = rng.uniform(0.0, 2.0 * np.pi)
        out = frame @ np.array([rng.uniform(-0.1, 0.5), np.cos(turn), np.sin(turn)])
        tip = a + (b - a) * share + out / np.linalg.norm(out) * rng.uniform(0.12, 0.5) * (0.5 + share)
        if tip[1] > 0.03 or not grounded:
            solid.limb(np.array([a + (b - a) * share, tip]), np.array([max(r * (1.0 + (taper - 1.0) * share) * 0.24, 0.013), 0.011]), timber.wood, {**look, "bark": 0.0}, grounded=grounded)
    if plate:
        solid.stone(a - way * 0.06, (0.1, plate * 0.5, plate * 0.5), timber.soil, frame, [], {"tone": 0.9})
        for n in range(int(rng.integers(7, 12))):
            turn = rng.uniform(0.0, 2.0 * np.pi)
            out = frame @ np.array([0.0, np.cos(turn), np.sin(turn)])
            reach = plate * rng.uniform(0.6, 1.1)
            tip = a + out * reach - way * rng.uniform(-0.1, 0.25)
            solid.limb(np.array([a, a + out * reach * 0.5 - way * 0.12, tip]), np.array([r * 0.6, r * 0.4, 0.014]), timber.wood, {**look, "bark": 0.0, "dark": 0.4, "tone": rng.uniform(0.7, 0.95)}, grounded=grounded)
    return a, b, r


def _crossing(a, b, c, d):
    """Where, seen from above, the line a-b crosses c-d: the share of the way along each, or None."""
    p, q, w = (b - a)[[0, 2]], (d - c)[[0, 2]], (c - a)[[0, 2]]
    cross = p[0] * q[1] - p[1] * q[0]
    if abs(cross) < 1e-9:
        return None
    s, t = (w[0] * q[1] - w[1] * q[0]) / cross, (w[0] * p[1] - w[1] * p[0]) / cross
    return (s, t) if 0.03 < s < 0.97 and 0.03 < t < 0.97 else None


def _jackstraw(solid, rng, spec, count, char=0.0, spread=1.3, same_way=None, plates=0.0, stubs=1.0):
    """Poles fallen across each other. Each lies where it must: flat on the ground, or with one end on the
    ground and its length propped on whatever it fell across."""
    placed = []
    for n in range(count):
        look = _pole_look(rng, spec, char)
        long, r = rng.uniform(4.5, 7.5), rng.uniform(0.055, 0.17)
        if same_way is None:
            yaw = float(rng.choice([rng.uniform(-0.45, 0.45), rng.uniform(0.5, 1.15), -rng.uniform(0.5, 1.15)]))
            flip = float(rng.choice([-1.0, 1.0]))
        else:
            yaw, flip = same_way[1] + rng.normal(0.0, 0.14), same_way[0]
        way = np.array([flip * np.cos(yaw), 0.0, -np.sin(yaw)])
        mid = np.array([rng.normal(0.0, spread), 0.0, rng.normal(0.0, 0.5)])
        a, b = mid - way * long * 0.5, mid + way * long * 0.5
        needs = []   # (share of the way from a, height its middle line must have there)
        for c, d, other in placed:
            met = _crossing(a, b, c, d)
            if met:
                needs.append((met[0], c[1] + (d[1] - c[1]) * met[1] + other + r * 0.9))
        low = r * 0.75
        rise_b = max([(h - low) / s for s, h in needs], default=0.0)          # butt on the ground
        rise_a = max([(h - low) / (1.0 - s) for s, h in needs], default=0.0)  # top on the ground
        a[1], b[1] = (low, low + max(rise_b, 0.0)) if rise_b <= rise_a else (low + max(rise_a, 0.0), low)
        _pole(solid, rng, a, b, r, look, stubs=stubs, grounded=True, plate=(rng.uniform(0.5, 0.9) if rng.random() < plates else 0.0), snapped=rng.random() < 0.4)
        placed.append((a, b, r))
    return placed


def _pick_up_sticks(solid, rng, spec, side):
    """Jackstraws: six or eight poles down across each other every way."""
    _jackstraw(solid, rng, spec, int(rng.integers(5, 9)))
    timber.litter(solid, rng, -3.0, 3.0, int(rng.integers(8, 16)), _pole_look(rng, spec), long=(0.3, 1.2))


def _burn(solid, rng, spec, side):
    """An old burn: the poles black, or silver where the char has weathered off, down across each other under a snag that still stands."""
    _jackstraw(solid, rng, spec, int(rng.integers(4, 7)), char=rng.uniform(0.6, 1.0), stubs=0.5)
    look = _pole_look(rng, spec, 1.0)
    x = side * rng.uniform(1.5, 2.8)
    high = rng.uniform(2.6, 4.2)
    _pole(solid, rng, (x, -0.1, -0.3), (x + rng.normal(0.0, 0.1), high, -0.3), rng.uniform(0.1, 0.16), look, stubs=0.6, taper=0.7, snapped=True)
    carpet(solid, rng, cobble, 5.0, 0.5, int(rng.integers(14, 28)), (0.015, 0.06), {"hue": 0.4, "tone": 0.35}, flat=0.7, square=1.5, front=0.0)   # charcoal


def _windthrow(solid, rng, spec, side):
    """One gust's work: three to five poles thrown the same way, their flat root plates tipped up at their butts."""
    _jackstraw(solid, rng, spec, int(rng.integers(3, 6)), same_way=(side, rng.uniform(0.1, 0.5)), plates=0.8, spread=0.9)
    timber.litter(solid, rng, -3.0, 3.0, int(rng.integers(6, 12)), _pole_look(rng, spec), long=(0.3, 1.2))


def _leaners(solid, rng, spec, side):
    """Poles hung up on a snag: they slant up out of the tangle and lean in its fork of stubs."""
    look = _pole_look(rng, spec)
    high = rng.uniform(2.8, 4.0)
    x = side * rng.uniform(0.8, 1.6)
    _pole(solid, rng, (x, -0.1, 0.0), (x + rng.normal(0.0, 0.08), high, 0.0), rng.uniform(0.11, 0.17), look, stubs=0.8, taper=0.7, snapped=True)
    for n in range(int(rng.integers(2, 4))):
        long, r = rng.uniform(5.0, 7.0), rng.uniform(0.06, 0.13)
        up = high * rng.uniform(0.45, 0.85)
        foot = np.array([x - side * np.sqrt(max(long * long * 0.7 ** 2 - up * up, 1.0)) * rng.uniform(0.9, 1.1), r * 0.7, rng.uniform(0.2, 0.9)])
        meet = np.array([x, up, 0.12 + 0.1 * n])
        _pole(solid, rng, foot, foot + (meet - foot) / 0.7, r, _pole_look(rng, spec), grounded=True, snapped=rng.random() < 0.5)
    _jackstraw(solid, rng, spec, int(rng.integers(1, 3)), spread=1.0)
    timber.litter(solid, rng, -3.0, 3.0, int(rng.integers(6, 12)), look, long=(0.3, 1.2))


def _one_down(solid, rng, spec, side):
    """A single pole, snapped where it fell across a rock or a rise, its two lengths at an angle."""
    look = _pole_look(rng, spec, float(rng.choice([0.0, 0.0, 0.7])))
    long, r = rng.uniform(5.5, 7.5), rng.uniform(0.1, 0.17)
    yaw = rng.uniform(0.0, 0.4)
    way = np.array([side * np.cos(yaw), 0.0, -np.sin(yaw)])
    a = -way * long * 0.5 + np.array([0.0, r * 0.75, 0.0])
    knee = a + way * long * rng.uniform(0.45, 0.6) + np.array([0.0, rng.uniform(0.0, 0.25), 0.0])
    _pole(solid, rng, a, knee, r, look, plate=rng.uniform(0.6, 1.0) if rng.random() < 0.6 else 0.0, taper=0.75, snapped=True)
    turn = yaw + rng.normal(0.0, 0.35)
    b = knee + np.array([side * np.cos(turn), 0.0, -np.sin(turn)]) * long * 0.45
    b[1] = r * 0.4
    _pole(solid, rng, knee + np.array([side * 0.15, -0.03, 0.05]), b, r * 0.74, look, taper=0.5)
    timber.litter(solid, rng, -3.0, 3.0, int(rng.integers(5, 10)), look, long=(0.3, 1.0))


# ---- driftwood ----

@material(**timber.wood.settings, sand=-9.0)
def silvered(p, own, n, s):
    """Wood the sea has had: barkless, rubbed smooth and bleached silver, with long fine checks along the grain,
    dark eyes where the limbs were, a little warm where it is newer, and sand blown against its foot."""
    grain = dabs(own, (0.9, 0.035, 0.035), 1.0)
    fine = dabs(own, (0.3, 0.012, 0.012), 2.0)
    colour = mix(_rgb(210, 206, 198), _rgb(224, 208, 182), np.clip(ramp(cloud(p, 0.8, 3.0), 0.45, 0.7) * 0.6 + s["warm"] * 0.5, 0.0, 1.0))
    colour = mix(colour, _rgb(134, 118, 104), s["dark"] * 0.8)
    colour = colour * (0.9 + 0.12 * grain + 0.06 * fine)[:, None]
    check = ramp(noise(own / np.array([1.2, 0.02, 0.02]), 1.0, 4.0), 0.74, 0.8) * ramp(cloud(own, 0.6, 5.0), 0.4, 0.6)
    colour = mix(colour, _rgb(98, 92, 88), check * 0.8)
    eye = ramp(noise(own / np.array([0.16, 0.07, 0.07]), 1.0, 6.0), 0.84, 0.88)
    colour = mix(colour, _rgb(124, 110, 98), eye * 0.7)
    colour = mix(colour, colour * _rgb(0.8, 0.8, 0.82), ramp(-n[:, 1], 0.1, 0.8) * 0.5)
    under = ramp(-p[:, 1], -s["sand"] - 0.08 * cloud(p, 0.4, 7.0), -s["sand"] + 0.05)
    colour = mix(colour, _rgb(218, 202, 168) * (0.94 + 0.1 * fine)[:, None], under * 0.85)
    return colour * s["tone"][:, None], -0.014 * check + 0.004 * grain - 0.006 * eye


def _drift_look(rng, spec, **more):
    return {**spec["look"], "tone": spec["look"].get("tone", 1.0) * rng.normal(1.0, 0.04), "warm": rng.uniform(0.0, 0.7), "sand": rng.uniform(0.02, 0.2), "dark": float(rng.random() < 0.15) * rng.uniform(0.4, 0.8), **more}


def _wad(solid, rng, butt, out, r, look, reach=(1.6, 3.4)):
    """The root wad of a drifted tree: no earth left in it, the roots worn back to blunt arms round a swollen knob."""
    out = np.asarray(out, np.float64) / np.linalg.norm(out)
    frame = frame_along(out)
    solid.stone(np.asarray(butt) + out * r * 0.2, (r * 0.9, r * 1.35, r * 1.35), timber.wood, frame, [], look)
    for n in range(int(rng.integers(8, 13))):
        turn = rng.uniform(0.0, 2.0 * np.pi)
        way = frame @ np.array([rng.uniform(0.0, 0.7), np.cos(turn), np.sin(turn)])
        way /= np.linalg.norm(way)
        bend = frame @ np.array([rng.uniform(0.0, 0.5), -np.sin(turn), np.cos(turn)]) * rng.normal(0.0, 0.35)
        long = r * rng.uniform(*reach)
        thick = r * rng.uniform(0.22, 0.42)
        tip = np.asarray(butt) + (way + bend) * long
        tip[1] = max(tip[1], thick * 0.3)
        solid.limb(np.array([np.asarray(butt), np.asarray(butt) + (way + bend * 0.4) * long * 0.55, tip]), np.array([thick * 1.5, thick, thick * 0.4]), timber.wood, {**look, "tone": look["tone"] * rng.uniform(0.92, 1.05)}, start=rng.uniform(0.0, 50.0))


def _drift_log(solid, rng, spec, long, r, side, yaw, middle=0.0, wad=False, sawn=False, lift=0.0, taper=0.7, z=0.0, stubs=0):
    """One drift log; with `wad` its root wad is still on its butt. `lift` raises its far end onto another."""
    look = _drift_look(rng, spec)
    way = np.array([side * np.cos(yaw), 0.0, -np.sin(yaw)])
    a = np.array([middle, r * 0.72 + (r * 0.5 if wad else 0.0), z]) - way * long * 0.5
    b = a + way * long
    b[1] = r * taper * 0.72 + lift
    near = timber.end_face(solid, a, -way, r * 1.1, {"tone": look["tone"]})
    far = timber.end_face(solid, b, way, r * taper, {"tone": look["tone"]})
    line, wide = timber.trunk(solid, rng, a, b, r, r * taper, look, wobble=0.012, lumps=0.05, sawn=((near if sawn else None) if not wad else None, far if sawn else None), swell=0.0 if sawn else 0.3)
    if wad:
        _wad(solid, rng, a, -way, r, look)
    if stubs:
        timber.stubs(solid, rng, line, wide, look, stubs, long=(0.8, 2.2), thick=(0.2, 0.34))
    return line, wide


def _drift_sticks(solid, rng, low, high, count, spec):
    timber.litter(solid, rng, low, high, count, _drift_look(rng, spec), long=(0.3, 1.4))


def _wad_log(solid, rng, spec, side):
    """A whole tree come down a river and thrown up the beach: ten metres of silver trunk and the root wad at its butt."""
    long, r = rng.uniform(8.5, 11.0), rng.uniform(0.45, 0.72)
    _drift_log(solid, rng, spec, long, r, side, rng.uniform(0.05, 0.35), wad=True, stubs=int(rng.integers(0, 3)))
    if rng.random() < 0.7:
        _drift_log(solid, rng, spec, rng.uniform(3.0, 5.0), rng.uniform(0.15, 0.25), -side, rng.uniform(-0.3, 0.3), middle=side * rng.uniform(0.5, 2.5), z=1.2)
    _drift_sticks(solid, rng, -long * 0.5, long * 0.5, int(rng.integers(8, 16)), spec)
    _reskin(solid, 0, wood=silvered, settings={"silver": 1.0})


def _drift_pile(solid, rng, spec, side):
    """The drift line after a winter storm: logs of every size laid along the beach by the same waves, some ridden up on others."""
    lie = rng.uniform(0.05, 0.3)
    r0 = rng.uniform(0.5, 0.72)
    _drift_log(solid, rng, spec, rng.uniform(8.0, 11.0), r0, side, lie, z=-0.6, sawn=rng.random() < 0.5)
    for n in range(int(rng.integers(3, 6))):
        r = rng.uniform(0.16, 0.42)
        long = rng.uniform(3.5, 8.0)
        _drift_log(solid, rng, spec, long, r, float(rng.choice([-1.0, 1.0])), lie + rng.normal(0.0, 0.14), middle=rng.normal(0.0, 1.6), z=0.3 + 0.5 * n, sawn=rng.random() < 0.4,
                   lift=rng.uniform(0.0, 0.5) if rng.random() < 0.4 else 0.0, wad=rng.random() < 0.2)
    _drift_log(solid, rng, spec, rng.uniform(4.0, 6.0), rng.uniform(0.14, 0.22), side, rng.uniform(0.7, 1.1), middle=rng.normal(0.0, 1.5), z=0.5, lift=r0 * 1.7)   # one thrown across the rest
    _drift_sticks(solid, rng, -5.0, 5.0, int(rng.integers(10, 20)), spec)
    _reskin(solid, 0, wood=silvered, settings={"silver": 1.0})


def _drift_butt(solid, rng, spec, side):
    """A big saw log lost from a boom, lying at a slant with its sawn butt to the eye, a metre and more across."""
    long, r = rng.uniform(6.0, 8.5), rng.uniform(0.55, 0.75)
    _drift_log(solid, rng, spec, long, r, side, rng.uniform(0.7, 1.05), sawn=True, taper=0.85)
    for n in range(int(rng.integers(1, 3))):
        _drift_log(solid, rng, spec, rng.uniform(3.0, 5.0), rng.uniform(0.15, 0.28), float(rng.choice([-1.0, 1.0])), rng.uniform(-0.3, 0.4), middle=-side * rng.uniform(1.0, 3.0), z=1.6 + 0.4 * n)
    _drift_sticks(solid, rng, -4.0, 4.0, int(rng.integers(8, 16)), spec)
    _reskin(solid, 0, wood=silvered, settings={"silver": 1.0})


def _drift_stump(solid, rng, spec, side):
    """A root wad on its own, its trunk broken off short: a silver star of worn roots taller than a man."""
    r = rng.uniform(0.5, 0.75)
    look = _drift_look(rng, spec)
    way = np.array([side * np.cos(0.3), 0.12, -np.sin(0.3)])
    butt = np.array([-side * 0.8, r * 2.0, 0.0])
    far = timber.end_face(solid, butt + way * r * 4.5, way, r * 0.9, {"tone": look["tone"]})
    line, wide = timber.trunk(solid, rng, butt, butt + way * r * rng.uniform(3.5, 5.0), r, r * 0.85, look, wobble=0.01, lumps=0.05, swell=0.3)
    timber.splinters(solid, rng, line[-1], way, wide[-1], look, count=6, long=1.2)
    _wad(solid, rng, butt, -way, r, look, reach=(2.2, 3.8))
    _drift_log(solid, rng, spec, rng.uniform(3.0, 5.0), rng.uniform(0.14, 0.24), -side, rng.uniform(-0.2, 0.4), middle=side * rng.uniform(1.0, 2.5), z=1.5)
    _drift_sticks(solid, rng, -3.5, 3.5, int(rng.integers(8, 16)), spec)
    _reskin(solid, 0, wood=silvered, settings={"silver": 1.0})


def _spar(solid, rng, spec, side):
    """A long thin spar, limb stubs still on it, lying with one end up on a stouter log."""
    r0 = rng.uniform(0.35, 0.55)
    _drift_log(solid, rng, spec, rng.uniform(3.5, 5.0), r0, -side, rng.uniform(0.9, 1.25), middle=side * rng.uniform(2.0, 3.0), sawn=True, taper=0.9)
    _drift_log(solid, rng, spec, rng.uniform(10.0, 12.0), rng.uniform(0.2, 0.3), side, rng.uniform(0.02, 0.15), z=0.6, lift=r0 * 1.9, taper=0.5, stubs=int(rng.integers(3, 7)))
    _drift_sticks(solid, rng, -5.0, 5.0, int(rng.integers(8, 16)), spec)
    _reskin(solid, 0, wood=silvered, settings={"silver": 1.0})


def _drift_bucked(solid, rng, spec, side):
    """Sawn lengths rolled together by the surf, round ends every way."""
    x = -side * 3.0
    for n in range(int(rng.integers(3, 5))):
        r = rng.uniform(0.3, 0.7)
        long = rng.uniform(1.6, 3.6)
        yaw = float(rng.choice([rng.uniform(-0.3, 0.3), rng.uniform(0.6, 1.0), rng.uniform(1.2, 1.45), -rng.uniform(0.6, 1.0)]))
        reach = long * abs(np.cos(yaw)) + 2.0 * r * abs(np.sin(yaw))
        _drift_log(solid, rng, spec, long, r, side, yaw, middle=x + side * reach * 0.5, sawn=True, taper=rng.uniform(0.9, 1.0), z=rng.normal(0.0, 0.2))
        x += side * (reach + rng.uniform(0.0, 0.6))
    _drift_sticks(solid, rng, -4.0, 4.0, int(rng.integers(8, 16)), spec)
    _reskin(solid, 0, wood=silvered, settings={"silver": 1.0})


# ---- what animals build ----

@material(tone=1.0, dry=0.3)
def mud(p, own, n, s):
    """Pond mud packed on a lodge: dark where it is wet, drying pale on top, with weed and grass in it."""
    colour = mix(_rgb(92, 80, 68), _rgb(146, 130, 108), ramp(cloud(p, 0.5, 1.0) + 0.5 * (s["dry"] - 0.5) + 0.2 * n[:, 1], 0.4, 0.7)) * (0.9 + 0.2 * dabs(p, 0.08, 2.0))[:, None]
    colour = mix(colour, _rgb(120, 116, 72), ramp(noise(p, 0.05, 3.0), 0.76, 0.82) * 0.5)
    return colour * s["tone"][:, None], cloud(p, 0.12, 4.0, 2) * 0.035


@material(tone=1.0, fresh=0.0, bark=0.0)
def stick(p, own, n, s):
    """A stick a beaver has peeled: cream when new, grey in a year; some lengths still in their bark."""
    colour = mix(_rgb(186, 180, 168), _rgb(234, 214, 170), s["fresh"]) * (0.88 + 0.2 * dabs(own, (0.3, 0.02, 0.02), 1.0))[:, None]
    rind = ramp(_level(p, own[:, 0], 0.3, 2.0) + (s["bark"] - 0.5), 0.5, 0.6) * (s["bark"] > 0.0)
    colour = mix(colour, _rgb(88, 72, 62) * (0.85 + 0.3 * dabs(own, (0.1, 0.02, 0.02), 3.0))[:, None], rind)
    return colour * s["tone"][:, None], np.zeros(len(p))


def _rod(solid, rng, a, b, r, stuff, look, belly=1.25, grounded=True):
    """A straight stick from a to b as one piece: a round length cut off square at both ends, a little thinner toward them."""
    a, b = np.asarray(a, np.float64), np.asarray(b, np.float64)
    long = np.linalg.norm(b - a)
    frame = frame_along((b - a) / long)
    solid.stone((a + b) * 0.5, (long * 0.5 * belly, r, r), stuff, frame, [(np.array([1.0, 0.0, 0.0]), 1.0 / belly, None), (np.array([-1.0, 0.0, 0.0]), 1.0 / belly, None)], look, grounded, tube=True, along=rng.uniform(0.0, 50.0))


def _stick_look(rng, age):
    kind = rng.random()
    return {"tone": rng.uniform(0.85, 1.1), "fresh": max(rng.uniform(0.5, 1.0) - age, 0.0) if kind < 0.45 else 0.0, "bark": rng.uniform(0.5, 1.0) if kind > 0.8 else 0.0}


def _lodge(solid, rng, wide, high, age=0.0, sticks=1.0):
    """A beaver lodge: a dome of mud with sticks laid all over it, most of them pointing down its sides,
    their ends bristling from its outline; the heaviest poles low down."""
    centre = np.array([0.0, -high * 0.35, 0.0])
    radii = np.array([wide / np.sqrt(1.0 - (0.35 / 1.35) ** 2), high * 1.35, wide * 0.6])
    solid.stone(centre, radii, mud, None, [], {"dry": 0.3 + 0.5 * age})
    for n in range(int(rng.integers(3, 6))):   # it is heaped, not turned: shoulders and slumps
        way = np.array([rng.uniform(-0.9, 0.9), rng.uniform(0.2, 0.9), rng.uniform(0.2, 0.7)])
        way /= np.linalg.norm(way)
        r = wide * rng.uniform(0.25, 0.45)
        solid.stone(centre + radii * way * 0.86, (r, r * rng.uniform(0.4, 0.7), r * 0.7), mud, turned(rng.uniform(0.0, 3.14)), [], {"dry": 0.3 + 0.5 * age, "tone": rng.uniform(0.92, 1.05)})
    for n in range(int(wide * high * 46 * sticks)):
        u = np.array([rng.uniform(-1.0, 1.0), 0.0, rng.uniform(0.05, 1.0)])
        if u @ u >= 0.98:
            continue
        u[1] = np.sqrt(1.0 - u @ u)
        at = centre + radii * u
        if at[1] < 0.03:
            continue
        out = u / radii
        out /= np.linalg.norm(out)
        down = -UP + (UP @ out) * out
        down = down / max(np.linalg.norm(down), 1e-6)
        across = np.cross(out, down)
        spin = rng.normal(0.0, 0.6) if rng.random() < 0.8 else rng.uniform(0.0, 3.14)
        way = down * np.cos(spin) + across * np.sin(spin) + out * rng.uniform(-0.04, 0.3)
        way /= np.linalg.norm(way)
        low = at[1] / (centre[1] + radii[1])
        r = rng.uniform(0.014, 0.03) + 0.035 * rng.random() ** 3 * (1.3 - low)
        long = rng.uniform(0.5, 1.9) * (1.2 - 0.4 * low)
        middle = at + out * (r + rng.uniform(0.0, 0.07)) + way * rng.uniform(-0.2, 0.2) * long
        a, b = middle - way * long * 0.5, middle + way * long * 0.5
        a[1], b[1] = max(a[1], r), max(b[1], r)
        _rod(solid, rng, a, b, r, stick, _stick_look(rng, age))
    for n in range(int(rng.integers(6, 14))):   # sticks dropped at its foot
        long, r = rng.uniform(0.6, 1.8), rng.uniform(0.015, 0.04)
        x, before, turn = rng.uniform(-1.1, 1.1) * wide, rng.uniform(0.05, 0.5), rng.normal(0.0, 0.5)
        a = np.array([x, -before * 0.22 + r, 3.0 + before])
        _rod(solid, rng, a, a + np.array([np.cos(turn) * long, -np.sin(turn) * long * 0.22, np.sin(turn) * long]), r, stick, _stick_look(rng, age), grounded=False)


def _gnawed(solid, rng, x, r, high, z=0.4, felled=0.0, side=1.0):
    """A stump a beaver cut: bark below, and above it the wood whittled to a blunt pencil point, pale and
    new, in a ring of chips. With `felled`, the tree lies beside it, so long, its butt pointed to match."""
    _rod(solid, rng, (x, -0.05, z), (x, high, z), r, stick, {"bark": 2.0, "tone": 0.9}, belly=3.0)
    solid.limb(np.array([[x, high - r * 0.2, z], [x + rng.normal(0.0, 0.2) * r, high + r * rng.uniform(1.0, 1.5), z]]), np.array([r * 0.98, r * 0.22]), stick, {"fresh": rng.uniform(0.7, 1.0), "tone": 1.05})
    carpet(solid, rng, stick, r * 9.0, 0.35, int(rng.integers(10, 22)), (0.012, 0.03), {"fresh": 0.9}, flat=0.4, square=1.5, middle=x, front=0.02)
    if felled:
        yaw = rng.uniform(0.1, 0.5)
        way = np.array([side * np.cos(yaw), 0.0, -np.sin(yaw)])
        a = np.array([x + side * r * 2.5, r * 0.9, z + 0.3])
        _rod(solid, rng, a, a + way * felled, r * 0.9, stick, {"bark": 2.0, "tone": 0.9}, belly=1.6)
        solid.limb(np.array([a + way * r * 0.2, a - way * r * rng.uniform(1.0, 1.4)]), np.array([r * 0.9, r * 0.2]), stick, {"fresh": 0.9, "tone": 1.05})
        for n in range(int(rng.integers(2, 5))):   # the limbs he has not yet cut off
            at = a + way * felled * rng.uniform(0.4, 0.95)
            _rod(solid, rng, at, at + np.array([side * rng.uniform(0.2, 0.8), rng.uniform(0.2, 0.8), rng.normal(0.0, 0.4)]) * rng.uniform(0.6, 1.3), r * 0.3, stick, {"bark": 2.0, "tone": 0.85})


def _plain_lodge(solid, rng, spec, side):
    """A lodge in use: two metres high and six across, fresh mud and new cream-coloured sticks on it."""
    _lodge(solid, rng, rng.uniform(2.4, 3.6), rng.uniform(1.6, 2.3))


def _lodge_and_stumps(solid, rng, spec, side):
    """A lodge with the stumps of the aspens that went into it, and one felled and not yet cut up."""
    wide = rng.uniform(2.1, 2.9)
    _lodge(solid, rng, wide, rng.uniform(1.5, 2.1))
    x = side * (wide + 0.5)
    for n in range(int(rng.integers(2, 5))):
        r = rng.uniform(0.05, 0.13)
        _gnawed(solid, rng, x, r, rng.uniform(0.25, 0.5), z=rng.uniform(0.2, 0.8), felled=rng.uniform(1.6, 2.6) if n == 0 else 0.0, side=side)
        x += side * rng.uniform(0.4, 0.9)


def _old_lodge(solid, rng, spec, side):
    """An old lodge, given up: slumped lower and wider, every stick weathered grey, the mud dried and washing out."""
    _lodge(solid, rng, rng.uniform(2.6, 3.8), rng.uniform(1.2, 1.6), age=1.0, sticks=0.8)


@material(tone=1.0, fresh=0.0, pale=0.0, gravel=0.0)
def tamped(p, own, n, s):
    """Prairie earth thrown out of a burrow and tamped hard: buff, cloddy, crazed where it has dried,
    darker and crumbly where it was dug today; `gravel` is a harvester ant's roof of fine gravel instead."""
    colour = mix(_rgb(192, 166, 128), _rgb(216, 198, 162), s["pale"]) * (0.92 + 0.16 * cloud(p, 0.3, 1.0))[:, None]
    clod = dabs(p, 0.05, 2.0)
    colour = colour * (0.92 + 0.16 * clod)[:, None]
    new = ramp(cloud(p, 0.25, 3.0) + (s["fresh"] - 0.5), 0.5, 0.62) * (s["fresh"] > 0.0)
    colour = mix(colour, _rgb(150, 122, 92) * (0.85 + 0.3 * dabs(p, 0.03, 4.0))[:, None], new * 0.85)
    craze = ramp(np.abs(noise(p, 0.14, 5.0) - 0.5), 0.012, 0.003) * (1.0 - new) * (1.0 - s["gravel"])
    colour = mix(colour, colour * 0.72, craze)
    stones = np.array([(182, 166, 146), (150, 128, 110), (204, 190, 170), (122, 110, 102), (176, 124, 98), (212, 204, 190)], np.float64)
    grit = stones[(dabs(p, 0.016, 6.0) * 5.999).astype(int)] * (0.9 + 0.2 * noise(p, 0.012, 7.0))[:, None]
    colour = mix(colour, grit, s["gravel"] * 0.9)
    return colour * (s["tone"] * _speckle(p, 8.0, 0.04))[:, None], cloud(p, 0.06, 9.0, 2) * (0.012 + 0.02 * new) - 0.008 * craze + s["gravel"] * dabs(p, 0.016, 6.0) * 0.006


def _heap(solid, rng, x, wide, high, deep, stuff, look, peak=0.0, sharp=0.75, z=0.0, grounded=True, base=0.0):
    """A heap built of lumps whose tops follow a tent (as _hummock, of anything)."""
    count = int(rng.integers(7, 11))
    for n in range(count):
        at = (n / (count - 1) * 2.0 - 1.0) * 0.72 + rng.normal(0.0, 0.05)
        reach = 1.0 - np.sign(at - peak) * peak
        up = high * max(1.0 - (abs(at - peak) / reach) ** (1.0 / max(sharp, 0.3)) * 0.92, 0.1) ** sharp * rng.uniform(0.92, 1.04)
        r = wide * rng.uniform(0.3, 0.42) * (0.75 + 0.25 * up / high)
        solid.stone((x + at * wide * 0.8, base - up * 0.5, z + rng.uniform(-0.2, 0.2) * deep), (r * 1.06, up * 1.5, deep * rng.uniform(0.7, 0.9)), stuff, turned(rng.uniform(-0.3, 0.3)), [], _toned(look, rng, 0.03), grounded)


def _mouth(solid, rng, at, wide, tilt=0.0):
    """The dark mouth of a burrow, seen a little from above."""
    solid.stone(at, (wide, wide * rng.uniform(0.5, 0.7), 0.04), timber.end_wood, turned(0.0, tilt), [], {"pipe": 3.0, "r": 1.0}, grounded=False)


def _rim_crater(solid, rng, spec, side):
    """A rim crater: a steep little volcano of tamped earth, knee high, the burrow's mouth in its top."""
    look = {**spec["look"], "pale": rng.uniform(0.0, 0.8), "fresh": float(rng.choice([0.0, 0.5]))}
    wide, high = rng.uniform(0.6, 0.95), rng.uniform(0.32, 0.5)
    _heap(solid, rng, 0.0, wide, high, wide * 0.6, tamped, look, peak=side * rng.uniform(0.0, 0.15), sharp=0.85)
    rim = wide * rng.uniform(0.2, 0.28)
    for n in range(12):   # the rim: higher at the back, lower in front, so the mouth shows
        turn = n / 12.0 * 2.0 * np.pi
        r = rim * rng.uniform(0.32, 0.46)
        solid.stone((np.cos(turn) * rim * 1.1, high * 0.93 + np.sin(turn) * rim * 0.3 + rng.normal(0.0, 0.01), wide * 0.35 - np.sin(turn) * rim * 0.8), (r * 1.3, r, r), tamped, None, [], _toned(look, rng, 0.04))
    _mouth(solid, rng, (0.0, high * 0.95, wide * 0.38), rim * 0.82)
    _spoil(solid, rng, wide, look)


def _spoil(solid, rng, wide, look):
    """Loose earth and pellets scattered round a mound, on ground cropped bare."""
    carpet(solid, rng, tamped, wide * 2.4, 0.45, int(rng.integers(10, 22)), (0.012, 0.04), look, flat=0.6, square=1.2, front=0.02)


def _dome_mound(solid, rng, spec, side):
    """A dome mound: low and broad, shin high, the hole a little off its top, a fan of new diggings down one side."""
    look = {**spec["look"], "pale": rng.uniform(0.0, 0.8)}
    wide, high = rng.uniform(0.7, 1.05), rng.uniform(0.18, 0.3)
    _heap(solid, rng, 0.0, wide, high, wide * 0.6, tamped, look, peak=side * rng.uniform(0.0, 0.2), sharp=0.5)
    solid.stone((-side * wide * 0.3, high * 0.3, wide * 0.45), (wide * 0.45, high * 0.6, wide * 0.3), tamped, None, [], {**look, "fresh": 1.0})
    _mouth(solid, rng, (side * wide * 0.08, high * 0.86, wide * 0.5), wide * rng.uniform(0.14, 0.18), tilt=-side * 0.2)
    _spoil(solid, rng, wide, {**look, "fresh": 0.5})


def _twin_holes(solid, rng, spec, side):
    """Two mounds of one burrow close together: a crater and a lower dome."""
    look = {**spec["look"], "pale": rng.uniform(0.0, 0.8)}
    wide, high = rng.uniform(0.45, 0.6), rng.uniform(0.28, 0.42)
    x = -side * 0.5
    _heap(solid, rng, x, wide, high, wide * 0.6, tamped, look, sharp=0.85)
    rim = wide * 0.26
    for n in range(10):
        turn = n / 10.0 * 2.0 * np.pi
        r = rim * rng.uniform(0.32, 0.46)
        solid.stone((x + np.cos(turn) * rim * 1.1, high * 0.93 + np.sin(turn) * rim * 0.3, wide * 0.35 - np.sin(turn) * rim * 0.8), (r * 1.3, r, r), tamped, None, [], _toned(look, rng, 0.04))
    _mouth(solid, rng, (x, high * 0.95, wide * 0.38), rim * 0.82)
    _heap(solid, rng, side * 0.55, wide * 0.9, high * 0.55, wide * 0.5, tamped, {**look, "fresh": 0.5}, sharp=0.5, z=0.1)
    _mouth(solid, rng, (side * 0.55, high * 0.48, wide * 0.52), wide * 0.16)
    _spoil(solid, rng, 1.0, look)


def _old_mound(solid, rng, spec, side):
    """An old mound, rained on for years: spread wide and low, pale and crazed, the hole fallen in to a dimple."""
    look = {**spec["look"], "pale": rng.uniform(0.6, 1.0)}
    wide, high = rng.uniform(0.8, 1.0), rng.uniform(0.16, 0.24)
    _heap(solid, rng, 0.0, wide, high, wide * 0.6, tamped, look, peak=side * rng.uniform(0.0, 0.2), sharp=0.45)
    _mouth(solid, rng, (side * wide * 0.1, high * 0.8, wide * 0.5), wide * 0.1)
    _spoil(solid, rng, wide, look)


@material(tone=1.0)
def thatch(p, own, n, s):
    """A thatch ant's roof: short bits of twig, grass stem and needle laid every way, brown, grey and straw."""
    bits = np.array([(128, 102, 78), (166, 146, 118), (98, 82, 68), (188, 172, 146), (148, 118, 90), (112, 106, 94)], np.float64)
    a = dabs(p, (0.07, 0.01, 0.01), 1.0)
    b = dabs(p @ turned(0.0, 1.0, 0.4), (0.07, 0.01, 0.01), 2.0)
    c = dabs(p @ turned(0.9, -0.7, 0.0), (0.07, 0.01, 0.01), 3.0)
    which = noise(p, 0.025, 4.0)
    lay = np.where(which < 0.42, a, np.where(which < 0.58, b, c))
    return bits[(lay * 5.999).astype(int)] * (s["tone"] * (0.9 + 0.2 * cloud(p, 0.2, 5.0)))[:, None], lay * 0.012


def _cleared(solid, rng, wide, look):
    """The disc the ants keep bare round the nest, seen a little from above, with the gravel they have carried out on it."""
    thick = min(wide * 0.1, 0.09)   # a wide disc is no deeper: it must not run off the foot of the picture
    solid.stone((0.0, -thick - 0.02, 2.0), (wide, thick, 0.3), tamped, None, [], {**look, "gravel": 0.25, "pale": 0.7, "tone": 1.04}, grounded=False)


def _gravel_cone(solid, rng, spec, side):
    """A harvester ant's nest: a cone of fine gravel a metre across and shin to knee high, a little steeper to
    one side, its door low on the sunny flank, in the middle of a disc of ground the ants keep bare."""
    look = {**spec["look"], "gravel": 1.0, "tone": rng.normal(1.0, 0.04), "pale": rng.uniform(0.0, 0.6)}
    wide, high = rng.uniform(0.45, 0.72), rng.uniform(0.2, 0.42)
    _cleared(solid, rng, wide * rng.uniform(1.9, 2.4), look)
    drop = min(wide * 0.16, 0.085)
    _heap(solid, rng, 0.0, wide, high, wide * 0.6, tamped, look, peak=side * rng.uniform(0.05, 0.25), sharp=1.0, grounded=False, base=-drop, z=1.0)
    _mouth(solid, rng, (-side * wide * rng.uniform(0.25, 0.45), high * 0.22 - drop, 1.0 + wide * 0.56), 0.035)


def _thatch_dome(solid, rng, spec, side):
    """A thatch ant's nest: a dome of twigs and stems on a low base of earth, knee to thigh high, loose bits bristling from it."""
    look = {"tone": rng.normal(1.0, 0.05)}
    wide, high = rng.uniform(0.38, 0.7), rng.uniform(0.3, 0.75)
    solid.stone((0.0, -0.03, 0.0), (wide * 1.45, 0.09, wide * 0.8), tamped, None, [], {**spec["look"], "pale": 0.3})
    _heap(solid, rng, 0.0, wide, high, wide * 0.65, thatch, look, peak=side * rng.uniform(0.0, 0.15), sharp=0.5)
    for n in range(int(wide * high * 260)):   # loose twigs on it
        u = np.array([rng.uniform(-1.0, 1.0), rng.uniform(0.05, 1.0), rng.uniform(0.0, 1.0)])
        u /= np.linalg.norm(u)
        at = np.array([u[0] * wide * 0.9, u[1] * high * 0.95, u[2] * wide * 0.6])
        way = rng.normal(0.0, 1.0, 3) + u * 0.6
        way /= np.linalg.norm(way)
        long = rng.uniform(0.06, 0.2)
        _rod(solid, rng, at - way * long * 0.3, at + way * long * 0.7, rng.uniform(0.006, 0.011), stick, {"tone": rng.uniform(0.6, 1.0), "bark": float(rng.choice([0.0, 2.0]))})
    carpet(solid, rng, thatch, wide * 2.6, 0.4, int(rng.integers(10, 20)), (0.01, 0.03), look, flat=0.5, square=1.3, front=0.02)


# ---- ice and snow ----

class Cold(Solid):
    """Snow and ice are not lit as rock is: their shade is light and blue, since the light goes into them
    and comes back out. So for these the painter's tones are changed while it paints, and put back."""
    TONES = np.array([0.62, 0.72, 0.83, 0.93, 1.0])

    def paint(self, width, height):
        kept = lit.TONES, lit.COOL, lit.WARM, lit.SHADOW
        lit.TONES, lit.COOL, lit.WARM, lit.SHADOW = self.TONES, np.array([0.84, 0.93, 1.07]), np.array([1.02, 1.0, 0.97]), np.array([66.0, 84.0, 110.0])
        try:
            return super().paint(width, height)
        finally:
            lit.TONES, lit.COOL, lit.WARM, lit.SHADOW = kept


@material(tone=1.0, blue=0.5, dirt=0.3, seed=0.0, rock=0.0)
def ice(p, own, n, s):
    """Glacier ice: its weathered top white and granular, its broken faces blue-white, bluer the deeper
    the crack or hollow; grey bands of dirt lie through it, tilted with the block, and grit has melted out
    on its top. `rock` is debris lying on it."""
    seed = float(s["seed"][0])
    face = ramp(-n[:, 1], -0.8, -0.15)
    deep = cloud(p, 0.5, 1.0 + seed, 2)
    colour = mix(_rgb(240, 246, 252), mix(_rgb(196, 230, 246), _rgb(118, 186, 228), ramp(deep, 0.38, 0.68)), face * (0.45 + 0.55 * s["blue"]))
    hollow = ramp(noise(p * np.array([1.0, 0.6, 1.0]), 0.3, 2.0 + seed), 0.64, 0.74) * face
    colour = mix(colour, _rgb(64, 146, 208), hollow * 0.8)
    crack = ramp(np.abs(noise(p * np.array([1.0, 0.25, 1.0]), 0.5, 3.0 + seed) - 0.5), 0.014, 0.004) * face
    colour = mix(colour, _rgb(52, 128, 196), crack * 0.85)
    layer = own[:, 1] + 0.04 * noise(own, 0.4, 4.0)
    band = ramp(_level(p, layer, 0.16, 5.0 + seed), 0.7, 0.76) * ramp(_level(p, layer, 0.5, 6.0 + seed), 0.35, 0.5) * s["dirt"]
    colour = mix(colour, _rgb(126, 120, 114), np.clip(band * 1.6, 0.0, 1.0) * 0.75)
    grit = ramp(cloud(p, 0.3, 7.0 + seed) + 0.4 * (s["dirt"] - 0.5), 0.56, 0.72) * ramp(n[:, 1], 0.2, 0.8)
    colour = mix(colour, _rgb(150, 146, 140) * (0.8 + 0.4 * dabs(p, 0.03, 8.0))[:, None], grit * 0.55)
    colour = mix(colour, _rgb(96, 92, 90) * (0.75 + 0.5 * dabs(p, 0.05, 9.0))[:, None], s["rock"])
    cup = noise(p, 0.16, 10.0)
    return colour * s["tone"][:, None], (cup - 0.5) * 0.03 * (1.0 - face * 0.6) - 0.03 * crack - 0.05 * hollow + cloud(p, 0.6, 11.0, 2) * 0.05


def _ice_look(rng, spec):
    return {**spec["look"], "seed": float(rng.uniform(0.0, 9.0)), "blue": rng.uniform(0.3, 0.9), "dirt": rng.uniform(0.15, 0.7)}


def _ice(solid, rng, centre, half, look, tilt=0.0, square=None, chips=3, yaw=None):
    block(solid, rng, centre, half, ice, square or rng.uniform(1.5, 1.7), turned(rng.uniform(0.0, 3.14) if yaw is None else yaw, tilt, rng.normal(0.0, 0.08)), chips, _toned(look, rng, 0.02))


def _ice_rubble(solid, rng, low, high, count, look, size=(0.1, 0.4)):
    for n in range(count):
        r = size[0] + (size[1] - size[0]) * rng.random() ** 2.0
        _ice(solid, rng, (rng.uniform(low, high), r * rng.uniform(0.2, 0.5), 0.8 + rng.uniform(0.0, 0.6)), (r * rng.uniform(1.0, 1.5), r * rng.uniform(0.6, 0.9), r), look, tilt=rng.normal(0.0, 0.4), chips=2)


def _serac(solid, rng, spec, side):
    """A serac: a tower of ice split off at a crevasse, five or six metres, leaning, its dirt bands tipped with it."""
    look = _ice_look(rng, spec)
    high, wide = rng.uniform(4.2, 5.8), rng.uniform(1.1, 1.6)
    lean = side * rng.uniform(0.04, 0.16)
    _ice(solid, rng, (0.0, high * 0.42, 0.0), (wide, high * 0.6, wide * 0.8), look, tilt=lean, square=rng.uniform(1.5, 1.62), chips=5, yaw=rng.normal(0.0, 0.3))
    _ice(solid, rng, (-side * wide * 0.9, high * 0.2, 0.3), (wide * 0.7, high * 0.32, wide * 0.6), look, tilt=-lean * 0.5, chips=4)
    solid.stone((lean * high * 0.5, high * 1.0, 0.0), (wide * 0.7, 0.14, wide * 0.5), ice, turned(0.0, lean), [], {**look, "blue": 0.0, "dirt": 0.0})   # old snow on its top
    _ice_rubble(solid, rng, -wide * 2.0, wide * 2.0, int(rng.integers(5, 11)), look)


def _ice_blocks(solid, rng, spec, side):
    """Icefall debris: blocks from the size of a chair to the size of a car, tumbled every way."""
    look = _ice_look(rng, spec)
    x = -2.0
    for n in range(int(rng.integers(3, 6))):
        r = rng.uniform(0.45, 1.1)
        _ice(solid, rng, (x + r, r * rng.uniform(0.45, 0.7), rng.normal(0.0, 0.2)), (r * rng.uniform(1.0, 1.4), r * rng.uniform(0.65, 1.0), r * 0.9), look, tilt=rng.normal(0.0, 0.45), chips=4)
        x += r * rng.uniform(1.3, 2.1)
    _ice_rubble(solid, rng, -2.2, x, int(rng.integers(6, 14)), look)


def _ice_fin(solid, rng, spec, side):
    """A pinnacle: a thin blade of ice the sun has left standing, three or four metres, sharp along its top."""
    look = {**_ice_look(rng, spec), "blue": rng.uniform(0.6, 1.0)}
    high, wide = rng.uniform(2.8, 4.2), rng.uniform(0.8, 1.2)
    for n in range(int(rng.integers(2, 4))):
        mine = high * (1.0 if n == 0 else rng.uniform(0.4, 0.75))
        cuts = []
        for flank in (-1.0, 1.0):
            for j in range(int(rng.integers(2, 4))):
                off = rng.uniform(0.15, 0.7)
                way = np.array([flank * np.cos(off), np.sin(off), rng.normal(0.0, 0.25)])
                cuts.append((way / np.linalg.norm(way), rng.uniform(0.3, 0.6), None))
        way = np.array([rng.normal(0.0, 0.3), rng.uniform(0.15, 0.4), 1.0])
        cuts.append((way / np.linalg.norm(way), rng.uniform(0.4, 0.7), None))
        x = 0.0 if n == 0 else rng.choice([-1.0, 1.0]) * wide * rng.uniform(0.6, 1.1)
        solid.stone((x, -mine * 0.3, 0.1 * n), (wide * (1.3 if n == 0 else 0.9), mine * 1.3, wide * 0.6), ice, turned(rng.normal(0.0, 0.3), side * rng.uniform(0.0, 0.12)), cuts, _toned(look, rng, 0.02))
    _ice_rubble(solid, rng, -wide * 2.0, wide * 2.0, int(rng.integers(4, 9)), look, size=(0.08, 0.3))


def _glacier_table(solid, rng, spec, side):
    """A glacier table: a boulder that has shaded the ice under it while all the rest melted down, left perched on a stalk of ice."""
    look = _ice_look(rng, spec)
    high, r = rng.uniform(0.8, 1.5), rng.uniform(0.7, 1.1)
    lean = side * rng.uniform(0.02, 0.1)
    solid.stone((0.0, -0.1, 0.0), (r * 0.62, high * 1.15, r * 0.5), ice, turned(0.0, lean), [(UP, 0.92, None)], look)
    solid.stone((0.0, -0.05, 0.1), (r * 1.2, high * 0.35, r * 0.8), ice, None, [], {**look, "blue": 0.2})
    _erratic(solid, rng, lean * high, r, {"lichen": 0.0, "stain": 0.2, "band": float(rng.choice([0.0, 1.0])), "tone": 0.82}, str(rng.choice(["between", "angular"])), z=0.0, sink=-high * 0.95 / (2.0 * r * 0.6) + 0.1, tilt=lean * 1.5, flat=rng.uniform(0.5, 0.65))
    _ice_rubble(solid, rng, -r * 2.0, r * 2.0, int(rng.integers(2, 6)), look, size=(0.06, 0.2))
    carpet(solid, rng, carried, r * 3.5, 0.5, int(rng.integers(6, 14)), (0.03, 0.1), {"lichen": 0.0, "tone": 0.8}, flat=0.7, square=1.4, front=0.02)


def _ice_slab(solid, rng, spec, side):
    """A great slab tipped on edge, its underside deep blue, its top still carrying last winter's snow."""
    look = {**_ice_look(rng, spec), "blue": rng.uniform(0.6, 1.0)}
    long, thick = rng.uniform(2.2, 3.0), rng.uniform(0.6, 0.9)
    tilt = side * rng.uniform(0.3, 0.6)
    _ice(solid, rng, (0.0, long * np.sin(abs(tilt)) * 0.8 + thick * 0.4, 0.0), (long, thick, long * 0.5), look, tilt=tilt, square=1.62, chips=4, yaw=rng.normal(0.0, 0.25))
    _ice(solid, rng, (side * long * 0.9, 0.5, 0.4), (long * 0.4, 0.5, long * 0.3), look, tilt=-tilt * 0.6, chips=3)
    _ice_rubble(solid, rng, -long * 1.2, long * 1.2, int(rng.integers(6, 12)), look)


def _dirt_cone(solid, rng, spec, side):
    """A dirt cone: a cone of ice kept from melting by the skin of grit on it, grey outside, the ice showing where the grit has slid."""
    look = {**_ice_look(rng, spec), "dirt": 1.0}
    wide, high = rng.uniform(1.2, 2.0), rng.uniform(1.0, 1.8)
    _heap(solid, rng, 0.0, wide, high, wide * 0.6, ice, {**look, "rock": 0.85}, peak=side * rng.uniform(0.0, 0.2), sharp=1.0)
    for n in range(int(rng.integers(2, 5))):   # where the grit has slid off
        x = rng.uniform(-0.5, 0.5) * wide
        solid.stone((x, high * rng.uniform(0.2, 0.6), wide * 0.42), (wide * rng.uniform(0.12, 0.25), high * rng.uniform(0.15, 0.3), 0.12), ice, turned(0.0, rng.normal(0.0, 0.3)), [], {**look, "blue": 0.9, "dirt": 0.2})
    _ice_rubble(solid, rng, -wide * 1.3, wide * 1.3, int(rng.integers(3, 8)), look, size=(0.08, 0.3))
    carpet(solid, rng, carried, wide * 2.4, 0.5, int(rng.integers(10, 20)), (0.03, 0.1), {"lichen": 0.0, "tone": 0.8}, flat=0.7, square=1.4, front=0.02)


@material(tone=1.0, dirt=0.4, pink=0.0, seed=0.0)
def snow(p, own, n, s):
    """Old snow in summer: white, dished all over into sun cups, grey with dust, needles and grit that
    gather as it melts down (most toward its edges), faintly pink in patches with snow algae, and
    blue-grey where its melting edge stands as a little wall or overhangs."""
    seed = float(s["seed"][0])
    cup = noise(p * np.array([1.0, 0.6, 1.0]), 0.26, 1.0 + seed)
    edge = ramp(p[:, 1], 0.28, 0.0)
    dirty = ramp(cloud(p, 0.7, 2.0 + seed, 3) + 0.4 * edge + 0.25 * (0.5 - cup) + (s["dirt"] - 0.5) * 0.7, 0.5, 0.8)
    colour = mix(_rgb(246, 249, 253), _rgb(184, 176, 162), dirty * 0.6)
    colour = mix(colour, _rgb(112, 104, 96), ramp(noise(p, 0.028, 3.0), 0.8, 0.86) * (0.15 + 0.6 * dirty))   # needles and grit
    colour = mix(colour, _rgb(240, 206, 208), ramp(cloud(p, 0.8, 4.0 + seed), 0.6, 0.72) * s["pink"] * 0.5)
    steep = ramp(-n[:, 1], -0.55, 0.05)
    colour = mix(colour, _rgb(150, 178, 212), steep * 0.75)
    return colour * s["tone"][:, None], (cup - 0.5) * 0.075 + cloud(p, 0.9, 5.0, 2) * 0.04


def _drift(solid, rng, x, wide, high, deep, look, bank=0.0, z=0.0):
    """One lens of old snow, `high` at its thickest. With `bank` (-1 or 1) that end is melting back as a
    scalloped wall a hand or two high, undercut, instead of thinning to nothing."""
    under = high * rng.uniform(1.8, 2.6)
    radii = np.array([wide / np.sqrt(1.0 - (under / (under + high)) ** 2), under + high, deep])
    cuts = []
    if bank:
        for n in range(int(rng.integers(2, 5))):
            way = np.array([bank, rng.uniform(-0.45, 0.1), rng.normal(0.0, 0.5)])
            cuts.append(_plane(radii, way, wide * rng.uniform(0.62, 0.82)))
    solid.stone((x, -under, z), radii, snow, turned(0.0, rng.normal(0.0, 0.015)), cuts, _toned(look, rng, 0.015))


def _snow_look(rng, spec):
    return {**spec["look"], "seed": float(rng.uniform(0.0, 9.0)), "dirt": rng.uniform(0.2, 0.75), "pink": float(rng.choice([0.0, 0.0, 0.7]))}


def _snowbank(solid, rng, spec, side):
    """A snowbank lying in a hollow: thickest toward one end, where it stands as a low melting wall; thinning away to nothing at the other."""
    look = _snow_look(rng, spec)
    wide, high = rng.uniform(2.2, 3.6), rng.uniform(0.45, 0.85)
    _drift(solid, rng, 0.0, wide, high, wide * 0.4, look, bank=side)
    _drift(solid, rng, -side * wide * rng.uniform(0.5, 0.8), wide * rng.uniform(0.5, 0.7), high * rng.uniform(0.35, 0.6), wide * 0.35, look, z=0.3)
    _outliers(solid, rng, side * wide * 1.0, side, look)


def _outliers(solid, rng, x, side, look, count=None):
    """The last scraps left where the bank has melted back."""
    for n in range(int(rng.integers(1, 4)) if count is None else count):
        w = rng.uniform(0.25, 0.6)
        x += side * w * rng.uniform(1.2, 2.2)
        _drift(solid, rng, x, w, rng.uniform(0.06, 0.16), w * 0.5, {**look, "dirt": min(look["dirt"] + 0.3, 1.0)}, z=rng.uniform(0.0, 0.5))


def _long_bank(solid, rng, spec, side):
    """A long thin bank, shin high, as lies all summer under a north-facing lip: its edges grey with what has melted out of it."""
    look = {**_snow_look(rng, spec), "dirt": rng.uniform(0.5, 0.9)}
    wide, high = rng.uniform(3.0, 4.0), rng.uniform(0.25, 0.45)
    _drift(solid, rng, 0.0, wide, high, wide * 0.3, look)
    _drift(solid, rng, side * wide * 0.3, wide * 0.5, high * rng.uniform(1.1, 1.5), wide * 0.25, look, z=-0.2)
    _outliers(solid, rng, -side * wide * 0.95, -side, look)


def _two_lobes(solid, rng, spec, side):
    """A bank melted nearly through in the middle: two swells joined by a thin grey saddle."""
    look = _snow_look(rng, spec)
    wide, high = rng.uniform(1.3, 2.0), rng.uniform(0.4, 0.8)
    _drift(solid, rng, -side * wide * 0.95, wide, high, wide * 0.5, look, bank=-side if rng.random() < 0.5 else 0.0)
    _drift(solid, rng, side * wide * 0.85, wide * rng.uniform(0.7, 0.95), high * rng.uniform(0.5, 0.8), wide * 0.45, look, z=0.2)
    _drift(solid, rng, 0.0, wide * 0.8, high * 0.22, wide * 0.4, {**look, "dirt": 0.9}, z=0.3)
    _outliers(solid, rng, side * wide * 1.8, side, look, count=int(rng.integers(0, 3)))


# ---- the painter ----

def things(rng: np.random.Generator, spec: dict) -> Solid:
    """One picture of the kind `spec` describes: spec["forms"] names the forms it takes and the picture's
    number picks which; a second picture of a form lies the other way."""
    number = spec.get("number", 0)
    forms = spec["forms"]
    solid = (Cold if spec.get("cold") else Solid)(seed=int(rng.integers(1, 10000)), foot=spec.get("foot", 0.035), shadow=spec.get("shadow", 0.4))
    side = (-1.0 if (number // len(forms)) % 2 else 1.0) * (-1.0 if (number % len(forms)) % 2 else 1.0)
    FORMS[forms[number % len(forms)]](solid, rng, spec, side)
    return solid


FORMS = {"perched": _perched, "rolled": _rolled, "banded": _banded, "frost split": _frost_split, "trio": _trio, "standing": _standing, "table": _table, "strewn": _strewn,
         "back": _back, "moutonnee": _moutonnee, "pavement": _pavement, "swells": _swells,
         "fan": _fan, "apron": _apron, "block field": _block_field, "slabs": _slabs,
         "knob": _knob, "ridge": _ridge, "boulder till": _boulder_till, "sharp crest": _sharp_crest,
         "clinker heap": _clinker_heap, "flow front": _flow_front, "slab jumble": _slab_jumble, "rusty knoll": _rusty_knoll,
         "ropy sheet": _ropy_sheet, "toe field": _toe_field, "tumulus": _tumulus, "billows": _billows,
         "spire": _one_spire, "capped": _capped, "pair of": _pair_of, "fin": _fin, "totem": _totem, "goblin": _goblin, "cluster of": _cluster_of,
         "dome of": _dome_of, "fin of": _fin_of, "turtlebacks": _turtlebacks, "tiered": _tiered,
         "pile": _pile, "loaf": _loaf, "stacked two": _stacked_two, "lone": _lone, "tafoni": _tafoni,
         "teeth": _teeth, "pinnacle": _pinnacle, "knobs": _knobs, "blades": _blades,
         "nurse log": _nurse_log, "bucked": _bucked, "springboard stump": _springboard_stump, "root wad": _root_wad, "butt on": _butt_on, "top toward": _top_toward, "snapped": _snapped,
         "crossed giants": _crossed_giants, "mouldering": _mouldering, "butt toward": _butt_toward,
         "pick up sticks": _pick_up_sticks, "burn": _burn, "windthrow": _windthrow, "leaners": _leaners, "one down": _one_down,
         "wad log": _wad_log, "drift pile": _drift_pile, "drift butt": _drift_butt, "drift stump": _drift_stump, "spar": _spar, "drift bucked": _drift_bucked,
         "plain lodge": _plain_lodge, "lodge and stumps": _lodge_and_stumps, "old lodge": _old_lodge,
         "rim crater": _rim_crater, "dome mound": _dome_mound, "twin holes": _twin_holes, "old mound": _old_mound,
         "gravel cone": _gravel_cone, "thatch dome": _thatch_dome,
         "serac": _serac, "ice blocks": _ice_blocks, "ice fin": _ice_fin, "glacier table": _glacier_table, "ice slab": _ice_slab, "dirt cone": _dirt_cone,
         "snowbank": _snowbank, "long bank": _long_bank, "two lobes": _two_lobes}

KINDS = {
    "glacial_erratic": ("na_thing", "M", 16, {"forms": ["perched", "rolled", "banded", "trio", "frost split", "strewn", "table", "standing"], "look": {"lichen": 0.55}}),
    "shield_outcrop": ("na_thing", "M", 8, {"forms": ["back", "moutonnee", "pavement", "swells"], "look": {"lichen": 0.55}}),
    "talus": ("na_thing", "M", 8, {"forms": ["fan", "apron", "block field", "slabs"], "look": {"lichen": 0.25}}),
    "moraine_rubble": ("na_thing", "M", 8, {"forms": ["knob", "ridge", "boulder till", "sharp crest"], "look": {}}),
    "lava_aa": ("na_thing", "M", 8, {"forms": ["clinker heap", "flow front", "slab jumble", "rusty knoll"], "look": {}, "foot": 0.05}),
    "lava_pahoehoe": ("na_thing", "M", 8, {"forms": ["ropy sheet", "toe field", "tumulus", "billows"], "look": {}}),
    "hoodoo": ("na_stander", "W", 8, {"forms": ["capped", "spire", "fin", "goblin", "pair of", "totem", "cluster of", "capped"], "look": {}}),
    "slickrock_dome": ("na_thing", "M", 16, {"forms": ["dome of", "fin of", "turtlebacks", "tiered"], "look": {}}),
    "varnished_boulders": ("na_thing", "M", 10, {"forms": ["pile", "lone", "loaf", "stacked two", "tafoni"], "look": {}}),
    "karst_pinnacle": ("na_thing", "M", 8, {"forms": ["teeth", "pinnacle", "knobs", "blades"], "look": {}}),
    "log_conifer": ("na_thing", "W", 10, {"forms": ["nurse log", "springboard stump", "butt on", "root wad", "bucked", "top toward", "snapped", "mouldering", "crossed giants", "butt toward"], "foot": 0.05, "shadow": 0.45,
                                          "look": {"wet": 0.4, "warm": 0.45, "tone": 0.92}}),
    "log_boreal": ("na_thing", "M", 10, {"forms": ["pick up sticks", "burn", "windthrow", "leaners", "one down"], "foot": 0.05, "shadow": 0.45, "look": {}}),
    "driftwood": ("na_thing", "W", 6, {"forms": ["wad log", "drift pile", "drift butt", "drift stump", "spar", "drift bucked"], "foot": 0.05, "shadow": 0.45, "look": {}}),
    "beaver_lodge": ("na_thing", "M", 6, {"forms": ["plain lodge", "lodge and stumps", "old lodge"], "foot": 0.03, "shadow": 0.45, "look": {}}),
    "prairie_dog_town": ("na_thing", "S", 10, {"forms": ["rim crater", "dome mound", "twin holes", "old mound", "rim crater"], "foot": 0.02, "shadow": 0.4, "look": {}}),
    "ant_mound": ("na_thing", "S", 10, {"forms": ["gravel cone", "thatch dome"], "foot": 0.02, "shadow": 0.4, "look": {}}),
    "ice_block": ("na_thing", "M", 8, {"forms": ["serac", "ice blocks", "ice fin", "glacier table", "ice slab", "ice blocks", "dirt cone", "serac"], "cold": True, "shadow": 0.3, "look": {}}),
    "snow_patch": ("na_thing", "M", 6, {"forms": ["snowbank", "long bank", "two lobes"], "cold": True, "shadow": 0.22, "foot": 0.02, "look": {}}),
}
PAINTERS = {"na_thing": {"grow": things, "sway": 0.0, "lies": True},
            "na_stander": {"grow": things, "sway": 0.0, "lies": False}}   # a hoodoo stands upright whatever the slope
