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
    up = (p[:, 1] + (seed - 4.5) * 0.012 * p[:, 0] + 0.16 * noise(p * np.array([1.0, 0.3, 1.0]), 1.6, 1.0 + seed)) / 0.85 + 2.2 * _level(p, p[:, 1], 2.4, 2.0 + seed)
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
    solid.stone((at[0], -under, at[1]), radii, navajo, turned(yaw, lean), [], look)
    return np.array([at[0], -under, at[1]]), radii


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
         "knob": _knob, "ridge": _ridge, "boulder till": _boulder_till, "sharp crest": _sharp_crest,
         "clinker heap": _clinker_heap, "flow front": _flow_front, "slab jumble": _slab_jumble, "rusty knoll": _rusty_knoll,
         "ropy sheet": _ropy_sheet, "toe field": _toe_field, "tumulus": _tumulus, "billows": _billows,
         "spire": _one_spire, "capped": _capped, "pair of": _pair_of, "fin": _fin, "totem": _totem, "goblin": _goblin, "cluster of": _cluster_of,
         "dome of": _dome_of, "fin of": _fin_of, "turtlebacks": _turtlebacks, "tiered": _tiered,
         "pile": _pile, "loaf": _loaf, "stacked two": _stacked_two, "lone": _lone, "tafoni": _tafoni,
         "teeth": _teeth, "pinnacle": _pinnacle, "knobs": _knobs, "blades": _blades}

KINDS = {
    "glacial_erratic": ("na_thing", "M", 12, {"forms": ["perched", "rolled", "banded", "trio", "frost split", "strewn", "table", "standing"], "look": {"lichen": 0.55}}),
    "shield_outcrop": ("na_thing", "M", 8, {"forms": ["back", "moutonnee", "pavement", "swells"], "look": {"lichen": 0.55}}),
    "talus": ("na_thing", "M", 8, {"forms": ["fan", "apron", "block field", "slabs"], "look": {"lichen": 0.25}}),
    "moraine_rubble": ("na_thing", "M", 8, {"forms": ["knob", "ridge", "boulder till", "sharp crest"], "look": {}}),
    "lava_aa": ("na_thing", "M", 8, {"forms": ["clinker heap", "flow front", "slab jumble", "rusty knoll"], "look": {}, "foot": 0.05}),
    "lava_pahoehoe": ("na_thing", "M", 8, {"forms": ["ropy sheet", "toe field", "tumulus", "billows"], "look": {}}),
    "hoodoo": ("na_stander", "W", 8, {"forms": ["capped", "spire", "fin", "goblin", "pair of", "totem", "cluster of", "capped"], "look": {}}),
    "slickrock_dome": ("na_thing", "M", 8, {"forms": ["dome of", "fin of", "turtlebacks", "tiered"], "look": {}}),
    "varnished_boulders": ("na_thing", "M", 10, {"forms": ["pile", "lone", "loaf", "stacked two", "tafoni"], "look": {}}),
    "karst_pinnacle": ("na_thing", "M", 8, {"forms": ["teeth", "pinnacle", "knobs", "blades"], "look": {}}),
}
PAINTERS = {"na_thing": {"grow": things, "sway": 0.0, "lies": True},
            "na_stander": {"grow": things, "sway": 0.0, "lies": False}}   # a hoodoo stands upright whatever the slope
