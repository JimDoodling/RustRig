"""Fallen timber, as it lies in each kind of country.

A log is not one thing. In the wet tall forests it is a giant: a metre or two through, capped with moss,
sunk into the ground, hollow down the middle, and beside it the tall stumps the old fallers left, and the
plate of roots of a tree the wind threw. In dry forest and woodland it is grey and bare, checked along the
grain, piped by termites, often lying on what is left of its limbs, sometimes burnt to two shells and a
bed of ash. In mulga and mallee country it is small, dark, twisted and hard, and lasts for decades: a whole
dead tree tipped over, a mallee root with its spray of sticks, a cypress pole. On a river it is a red gum
with its root ball, coated in silt, with the flood's sticks rafted against it. In the tropical savanna it
is thin, piped, charred down one side and gone in a few years. (Sizes and habits from the sources listed in
data/flora/country.json under `sources`.)

Which form a picture takes goes by its number; a second picture of a form lies the other way, since a
picture is never turned over in the game."""
import numpy as np

from solid import Solid, cloud, dabs, frame_along, material, mix, noise, ramp, turned
from stone import _rgb, block, carpet, cobble


@material(tone=1.0, dark=0.0, warm=0.0, bark=0.0, black=0.0, char=0.0, moss=0.0, silt=-9.0, wet=0.0, pale=0.0)
def wood(p, own, n, s):
    """Dead wood, painted in strokes that follow the grain. dark: mulga and gidgee; warm: browner, less
    weathered; bark: how much bark is still on it, and black: how near ironbark's black that bark is;
    char: how much of it is burnt; moss: how far down from its top the moss has come; silt: the height
    under which a flood has coated it; wet: sodden; pale: bleached by sun or fire."""
    grain = dabs(own, (0.7, 0.03, 0.03), 1.0)
    fine = dabs(own, (0.25, 0.012, 0.012), 2.0)
    colour = mix(mix(_rgb(172, 168, 158), _rgb(150, 124, 100), s["warm"]), _rgb(88, 76, 70), s["dark"])
    colour = mix(colour, _rgb(204, 202, 194), s["pale"] * 0.8)
    colour = mix(colour, _rgb(92, 72, 54), s["wet"] * 0.8)
    colour = colour * (0.84 + 0.2 * grain + 0.12 * fine)[:, None]
    silver = ramp(grain, 0.8, 0.9) * s["dark"]   # the silver shine on old mulga
    colour = mix(colour, _rgb(156, 150, 144), silver * 0.7)
    # cracks along the grain
    crack = ramp(noise(own / np.array([0.9, 0.022, 0.022]), 1.0, 3.0), 0.7, 0.76) * ramp(cloud(own, 0.5, 4.0), 0.35, 0.55)
    colour = mix(colour, _rgb(56, 50, 46), crack * 0.85)
    relief = -0.02 * crack + 0.006 * grain
    # bark still on it, in sheets with furrows
    sheet = ramp(cloud(own / np.array([2.5, 0.6, 0.6]), 0.5, 5.0), 0.62 - 0.5 * s["bark"], 0.66 - 0.5 * s["bark"]) * (s["bark"] > 0.0)
    furrow = dabs(own, (0.4, 0.045, 0.045), 6.0)
    rind = mix(_rgb(124, 98, 78), _rgb(54, 48, 46), s["black"]) * (0.72 + 0.5 * furrow)[:, None]
    colour = mix(colour, rind, sheet)
    relief += sheet * (0.012 + 0.012 * furrow)
    # silt left by the flood
    under = ramp(-p[:, 1], -s["silt"] - 0.1 * cloud(p, 0.4, 7.0), -s["silt"] + 0.08)
    colour = mix(colour, _rgb(172, 158, 130) * (0.92 + 0.12 * fine)[:, None], under * 0.85)
    # fire: charred in blocks like a crocodile's back
    burnt = ramp(cloud(p, 0.6, 8.0) + 0.25 * n[:, 0] + (s["char"] - 0.5) * 1.3, 0.48, 0.56) * (s["char"] > 0.0)
    scale = dabs(own, (0.09, 0.05, 0.05), 9.0)
    colour = mix(colour, _rgb(52, 48, 46) * (0.75 + 0.5 * scale)[:, None], burnt)
    relief += burnt * 0.012 * scale
    # moss: in patches, heaviest on the top and the flank away from the sun, with brown litter caught on it
    grows = n[:, 1] * 0.7 + 0.35 * n[:, 0] + 1.7 * (cloud(p, 0.55, 10.0, 2) - 0.5) + 0.5 * (dabs(p, 0.12, 15.0) - 0.5)
    cap = ramp(grows, 1.0 - 1.4 * s["moss"], 1.12 - 1.4 * s["moss"]) * (s["moss"] > 0.0)
    green = mix(_rgb(92, 102, 56), _rgb(60, 74, 46), dabs(p, 0.07, 11.0)) * (0.86 + 0.28 * dabs(p, 0.035, 12.0))[:, None]
    green = mix(green, _rgb(120, 118, 60), ramp(cloud(p, 0.3, 14.0), 0.62, 0.7) * 0.6)
    green = mix(green, _rgb(98, 80, 60), ramp(n[:, 1], 0.7, 0.9) * ramp(dabs(p, 0.09, 16.0), 0.62, 0.7) * 0.8)
    colour = mix(colour, green, cap)
    relief += cap * (0.02 + 0.03 * cloud(p, 0.12, 13.0))
    return colour * s["tone"][:, None], relief


@material(tone=1.0, r=0.3, pipe=0.0, red=0.0, char=0.0, earth=0.0, dark=0.0)
def end_wood(p, own, n, s):
    """The end of a log: weathered heart with cracks running out from the middle; `pipe` is how much of
    its width is hollow; `red` shows fresh red heartwood where it broke; `earth`: the pipe is packed with
    termites' earth; `char`: burnt inside."""
    across = np.hypot(own[:, 1], own[:, 2]) / np.maximum(s["r"], 1e-6)
    turn = np.arctan2(own[:, 2], own[:, 1])
    round_p = np.stack([np.cos(turn), np.sin(turn), across * 0.3], axis=1)
    colour = mix(mix(_rgb(176, 166, 150), _rgb(96, 82, 74), s["dark"]), _rgb(150, 66, 48), s["red"]) * (0.86 + 0.28 * dabs(own, (0.5, 0.05, 0.05), 1.0))[:, None]
    crack = ramp(noise(round_p, 0.16, 2.0), 0.66, 0.74) * ramp(across, 0.15, 0.5)
    colour = mix(colour, _rgb(60, 52, 48), crack * 0.8)
    colour = mix(colour, colour * 0.72, ramp(across, 0.86, 0.97))   # the weathered rim
    edge = s["pipe"] * (0.85 + 0.3 * noise(round_p, 0.5, 3.0))
    hole = ramp(-across, -edge - 0.03, -edge + 0.03) * (s["pipe"] > 0.0)
    inside = mix(_rgb(40, 34, 32), _rgb(84, 72, 62), ramp(-own[:, 1] / np.maximum(s["r"], 1e-6), 0.1, 0.6) * 0.6)   # the floor of the pipe catches a little light
    inside = mix(inside, _rgb(150, 112, 84) * (0.85 + 0.3 * dabs(p, 0.05, 4.0))[:, None], s["earth"] * ramp(-own[:, 1] / np.maximum(s["r"], 1e-6), -0.25, 0.05))
    colour = mix(colour, inside, hole)
    colour = mix(colour, _rgb(46, 42, 42), s["char"] * ramp(across, edge + 0.35, edge) * (1.0 - hole) * 0.9)
    return colour * s["tone"][:, None], -0.02 * crack


@material(tone=1.0, ash=0.0)
def soil(p, own, n, s):
    """Earth held in a plate of roots, with stones in it; or with `ash`, the white bed a log leaves when
    it burns right out."""
    colour = mix(_rgb(116, 88, 66), _rgb(86, 66, 54), ramp(cloud(p, 0.2, 1.0), 0.4, 0.6)) * (0.85 + 0.3 * dabs(p, 0.06, 2.0))[:, None]
    colour = mix(colour, _rgb(160, 150, 136), ramp(noise(p, 0.06, 3.0), 0.82, 0.86) * 0.7)
    pale = mix(_rgb(206, 202, 194), _rgb(64, 60, 60), ramp(noise(p, 0.05, 4.0), 0.68, 0.74) * 0.8) * (0.9 + 0.2 * dabs(p, 0.08, 5.0))[:, None]
    return mix(colour, pale, s["ash"]) * s["tone"][:, None], cloud(p, 0.09, 6.0, 2) * 0.03 * (1.0 - s["ash"])


@material(tone=1.0)
def moss(p, own, n, s):
    green = mix(_rgb(100, 124, 60), _rgb(64, 90, 46), dabs(p, 0.07, 1.0)) * (0.84 + 0.3 * dabs(p, 0.035, 2.0))[:, None]
    return green * s["tone"][:, None], cloud(p, 0.1, 3.0, 2) * 0.04


# ---- pieces ----

def _course(rng, a, b, wobble: float, points: int = 9, sag: float = 0.0) -> np.ndarray:
    """The middle line of a limb from a to b: not straight, since no limb is."""
    a, b = np.asarray(a, np.float64), np.asarray(b, np.float64)
    t = np.linspace(0.0, 1.0, points)
    line = a + (b - a) * t[:, None]
    long = np.linalg.norm(b - a)
    drift = np.cumsum(rng.normal(0.0, 1.0, (points, 3)), axis=0)
    drift -= drift[0] + (drift[-1] - drift[0]) * t[:, None]   # both ends stay where they were put
    line += drift * wobble * long / np.sqrt(points) * np.array([0.3, 1.0, 0.6])
    line[:, 1] -= sag * long * np.sin(np.pi * t)
    return line


def trunk(solid, rng, a, b, r_a, r_b, look, wobble=0.025, lumps=0.07, squash=(1.0, 1.0), sawn=(None, None), grounded=True, sag=0.0, swell=0.0, start=None):
    """A length of trunk or limb from a to b, thinning from r_a to r_b, a little crooked and lumpy; `swell`
    widens the first end as a butt does. Gives back its middle line and widths."""
    line = _course(rng, a, b, wobble, sag=sag)
    t = np.linspace(0.0, 1.0, len(line))
    wide = (r_a + (r_b - r_a) * t) * (1.0 + np.convolve(np.pad(rng.normal(0.0, lumps, len(line)), 1, mode="edge"), [0.25, 0.5, 0.25], mode="valid")) * (1.0 + swell * np.exp(-t * 7.0))
    solid.limb(line, wide, wood, look, squash, grounded, sawn, start=rng.uniform(0.0, 50.0) if start is None else start)
    return line, wide


def end_face(solid, at, out, r, look) -> int:
    """The look of a log's end at `at`, facing `out`."""
    return solid.face(at, frame_along(np.asarray(out, np.float64) / np.linalg.norm(out)), (r, r, r), end_wood, {**look, "r": r})


def splinters(solid, rng, at, out, r, look, count=7, long=1.6) -> None:
    """The torn end where a trunk broke: slivers standing out of it, longest round the rim."""
    out = np.asarray(out, np.float64) / np.linalg.norm(out)
    frame = frame_along(out)
    for n in range(count):
        turn, far = rng.uniform(0.0, 2.0 * np.pi), rng.uniform(0.35, 0.8)
        thick = r * rng.uniform(0.16, 0.3)
        foot = np.asarray(at) + frame @ np.array([-0.4 * r, np.cos(turn) * far * r, np.sin(turn) * far * r])
        reach = r * rng.uniform(0.5, long) * (0.5 + far)
        tip = foot + out * (0.4 * r + reach) + frame @ np.array([0.0, np.cos(turn) * rng.uniform(-0.1, 0.25), np.sin(turn) * rng.uniform(-0.1, 0.25)]) * reach
        solid.limb(np.array([foot, foot + (tip - foot) * 0.6, tip]), np.array([thick, thick * 0.8, thick * 0.12]), wood, look, squash=(1.0, 0.6), start=rng.uniform(0.0, 50.0))


def stubs(solid, rng, line, wide, look, count, long=(1.5, 4.0), down=False, thick=(0.18, 0.4)) -> list:
    """What is left of the limbs: crooked, broken short. With `down` they reach the ground and prop the log."""
    feet = []
    for n in range(count):
        at = int(rng.integers(len(line) // 4, len(line) - 1))
        r = wide[at] * rng.uniform(*thick)
        turn = rng.uniform(-1.0, 1.0)
        way = np.array([rng.normal(0.0, 0.7), -1.0 if down else abs(np.cos(turn)) * 0.6 + 0.1, np.sin(turn) * 0.9 + (0.5 if n % 2 else -0.3)])
        way /= np.linalg.norm(way)
        reach = (line[at][1] / max(-way[1], 0.3) * 1.05) if down else wide[at] * rng.uniform(*long)
        elbow = line[at] + way * reach * 0.55 + rng.normal(0.0, 0.06, 3) * reach
        tip = line[at] + way * reach + rng.normal(0.0, 0.08, 3) * reach
        solid.limb(np.array([line[at], elbow, tip]), np.array([r * 1.25, r, r * (0.8 if down else 0.45)]), wood, look, start=rng.uniform(0.0, 50.0))
        feet.append(tip)
    return feet


def litter(solid, rng, low, high, count, look, long=(0.2, 0.9)) -> None:
    """Shed bark and sticks lying on the ground before a log and at its ends."""
    low, high = min(low, high), max(low, high)
    for n in range(count):
        reach = rng.uniform(*long)
        x = rng.uniform(low - 0.3, high + 0.3)
        before = rng.uniform(0.02, 0.6)
        turn = rng.normal(0.0, 0.5)
        a = np.array([x, -before * 0.22, 3.0 + before])
        b = a + np.array([np.cos(turn) * reach, -np.sin(turn) * reach * 0.22, np.sin(turn) * reach])
        r = rng.uniform(0.012, 0.035)
        solid.limb(np.array([a, (a + b) * 0.5 + np.array([rng.normal(0.0, 0.06) * reach, rng.uniform(0.0, 0.03), 0.0]), b]), r, wood, {**look, "tone": look.get("tone", 1.0) * rng.uniform(1.0, 1.3), "moss": 0.0, "char": 0.0}, squash=(0.5, 1.0), grounded=False,
                   start=rng.uniform(0.0, 50.0))


def lying(solid, rng, long, r, look, side=1.0, yaw=0.15, sunk=0.2, taper=0.8, pipe=0.0, broken="far", middle=0.0, end_look=None, swell=0.15, **more):
    """A log lying on the ground: `long` metres, `r` its half-width at the butt, turned `yaw` radians from
    lying straight across (so its butt comes toward the eye), sunk into the ground by a share of its
    thickness. The butt is to the left when side is 1. Gives back its line and widths."""
    way = np.array([side * np.cos(yaw), 0.0, -np.sin(yaw)])
    a = np.array([middle, r * (1.0 - 2.0 * sunk), 0.0]) - way * long * 0.5
    b = a + way * long + np.array([0.0, (taper - 1.0) * r * (1.0 - 2.0 * sunk) + rng.normal(0.0, 0.01) * long, 0.0])
    face = end_face(solid, a, -way, r * (1.0 + swell), {**(end_look or {}), "pipe": pipe, "dark": look.get("dark", 0.0), "tone": look.get("tone", 1.0)})
    far = end_face(solid, b, way, r * taper, {**(end_look or {}), "pipe": pipe * 0.8, "dark": look.get("dark", 0.0), "tone": look.get("tone", 1.0)})
    line, wide = trunk(solid, rng, a, b, r, r * taper, look, sawn=(face, far), swell=swell, **more)
    if broken == "far":
        splinters(solid, rng, line[-1], line[-1] - line[-2], wide[-1], {**look, "bark": 0.0, "moss": 0.0})
    return line, wide


def logs(rng: np.random.Generator, spec: dict) -> Solid:
    """One picture of fallen timber of the kind `spec` describes (as stone.rocks)."""
    number = spec.get("number", 0)
    solid = Solid(seed=int(rng.integers(1, 10000)), foot=spec.get("foot", 0.05), shadow=0.45)
    form = spec["forms"][number % len(spec["forms"])]
    FORMS[form](solid, rng, spec, -1.0 if (number // len(spec["forms"])) % 2 else 1.0)
    return solid


def _look(rng, spec, **more):
    return {**spec["look"], "tone": spec["look"].get("tone", 1.0) * rng.normal(1.0, 0.05), **more}


# ---- wet forest ----

def _giant(solid, rng, spec, side):
    """A forest giant long down: thick at the butt and thinning, bowed, broken in two where it fell across
    something, sunk in the ground; a third of them bare with bark in strips, the rest mossed in patches."""
    look = _look(rng, spec, moss=float(rng.choice([0.0, 0.4, 0.62])), bark=rng.uniform(0.2, 0.7))
    long, r = rng.uniform(9.0, 13.0), rng.uniform(0.75, 1.25)
    yaw = rng.uniform(0.1, 0.4)
    first = long * rng.uniform(0.5, 0.65)
    line, wide = lying(solid, rng, first, r, look, side, yaw=yaw, sunk=rng.uniform(0.18, 0.28), taper=0.8, pipe=rng.choice([0.0, 0.5]), squash=(0.92, 1.0), wobble=0.03, lumps=0.06, swell=0.3, middle=-side * (long - first) * 0.5)
    rest = long - first
    lying(solid, rng, rest, r * 0.76, look, side, yaw=yaw + rng.normal(0.0, 0.12), sunk=rng.uniform(0.25, 0.36), taper=0.62, squash=(0.85, 1.0), wobble=0.04, lumps=0.08, swell=0.0, middle=side * (first * 0.5 + rng.uniform(0.2, 0.6)), broken="far")
    for n in range(rng.integers(0, 3)):   # cushions of moss on its back
        at = int(rng.integers(2, len(line) - 2))
        solid.stone(line[at] + np.array([rng.normal(0.0, 0.3), wide[at] * 0.8, 0.1]), (rng.uniform(0.25, 0.5), rng.uniform(0.08, 0.14), 0.35), moss, None, [], {"tone": 0.8})
    litter(solid, rng, -long * 0.5, long * 0.5, int(rng.integers(8, 16)), {**look, "wet": 0.6}, long=(0.4, 1.6))


def _pipe(solid, rng, spec, side):
    """A giant lying at a slant with its pipe open to the eye and rot spilling out of it."""
    look = _look(rng, spec, moss=rng.uniform(0.15, 0.5), bark=rng.uniform(0.0, 0.4))
    long, r = rng.uniform(7.0, 9.0), rng.uniform(0.6, 0.9)
    yaw = rng.uniform(0.6, 0.95)
    line, wide = lying(solid, rng, long, r, look, side, yaw=yaw, sunk=0.18, taper=0.72, pipe=rng.uniform(0.55, 0.72), end_look={"red": 0.25}, wobble=0.025, lumps=0.06, swell=0.25)
    carpet(solid, rng, cobble, r * 2.4, 0.5, int(rng.integers(14, 26)), (0.02, 0.07), {"hue": 0.7, "tone": 0.85}, flat=0.7, square=1.5, middle=line[0][0], front=0.02)   # crumbs of brown rot
    litter(solid, rng, line[0][0], line[-1][0], int(rng.integers(6, 12)), {**look, "wet": 0.6}, long=(0.4, 1.4))


def _nurse(solid, rng, spec, side):
    """An old log slumped nearly into the ground and broken into lengths, mossed, with the forest's litter on it."""
    look = _look(rng, spec, moss=rng.uniform(0.6, 0.8), wet=0.7)
    long, r = rng.uniform(6.0, 9.0), rng.uniform(0.5, 0.8)
    x = -side * long * 0.5
    yaw = rng.uniform(0.05, 0.4)
    for n in range(rng.integers(2, 4)):
        part = long * rng.uniform(0.25, 0.45)
        lying(solid, rng, part, r, look, side, yaw=yaw + rng.normal(0.0, 0.15), sunk=rng.uniform(0.28, 0.4), taper=0.85, squash=(rng.uniform(0.55, 0.8), 1.1), wobble=0.03, lumps=0.16, broken="no", middle=x + side * part * 0.5, swell=0.0, pipe=0.4)
        x += side * (part * np.cos(yaw) + rng.uniform(0.1, 0.5))
        r *= rng.uniform(0.75, 0.92)
    litter(solid, rng, -long * 0.5, long * 0.5, int(rng.integers(6, 12)), {**look, "wet": 0.6}, long=(0.3, 1.2))


def _end_on(solid, rng, spec, side):
    """A log lying nearly end on to the eye: its round butt, and its length run back short behind it."""
    girth = spec.get("girth", 0.3)
    look = _look(rng, spec, bark=float(rng.choice([0.0, 0.3, 0.6])), moss=spec["look"].get("moss", 0.0) * rng.uniform(0.3, 1.0), char=float(rng.choice([0.0, 0.0, 0.35])) + spec["look"].get("char", 0.0))
    long, r = girth * rng.uniform(9.0, 16.0), girth * rng.uniform(0.85, 1.25)
    line, wide = lying(solid, rng, long, r, look, side, yaw=rng.uniform(1.25, 1.48), sunk=rng.uniform(0.1, 0.22), pipe=float(rng.choice([0.0, 0.55, 0.7])), taper=0.75, swell=0.2, end_look={"red": float(rng.choice([0.0, 0.3]))}, lumps=0.08)
    stubs(solid, rng, line, wide, look, int(rng.integers(0, 3)))
    litter(solid, rng, -r * 3.0, r * 3.0, int(rng.integers(4, 9)), look)


def _away(solid, rng, spec, side):
    """A log lying slantwise with its butt away from the eye and its broken top come toward it."""
    girth = spec.get("girth", 0.3)
    look = _look(rng, spec, bark=float(rng.choice([0.0, 0.4])), moss=spec["look"].get("moss", 0.0) * rng.uniform(0.3, 1.0), char=float(rng.choice([0.0, 0.0, 0.3])) + spec["look"].get("char", 0.0))
    long, r = girth * rng.uniform(12.0, 20.0), girth * rng.uniform(0.8, 1.15)
    line, wide = lying(solid, rng, long, r, look, side, yaw=-rng.uniform(0.75, 1.15), sunk=rng.uniform(0.08, 0.2), pipe=float(rng.choice([0.0, 0.5])), taper=0.7, swell=0.25, wobble=0.035, lumps=0.09)
    stubs(solid, rng, line, wide, look, int(rng.integers(1, 3)))
    litter(solid, rng, line[0][0], line[-1][0], int(rng.integers(4, 9)), look)


def _billets(solid, rng, spec, side):
    """Short lengths of a log that broke up as it fell or was cut for the fire: each lying its own way."""
    girth = spec.get("girth", 0.3)
    x = -side * girth * 5.0
    for n in range(rng.integers(2, 5)):
        look = _look(rng, spec, bark=float(rng.choice([0.0, 0.3])), moss=spec["look"].get("moss", 0.0) * rng.uniform(0.0, 0.8), char=float(rng.choice([0.0, 0.0, 0.5])) + spec["look"].get("char", 0.0))
        long, r = girth * rng.uniform(2.5, 6.5), girth * rng.uniform(0.7, 1.1)
        yaw = float(rng.choice([rng.uniform(-0.3, 0.3), rng.uniform(0.6, 1.0), rng.uniform(1.25, 1.5), -rng.uniform(0.7, 1.1)]))
        reach = long * abs(np.cos(yaw)) + 2.0 * r
        lying(solid, rng, long, r, look, side, yaw=yaw, sunk=rng.uniform(0.08, 0.25), pipe=float(rng.choice([0.0, 0.5, 0.7])), taper=rng.uniform(0.85, 1.0), swell=0.0, broken=str(rng.choice(["far", "no"])), middle=x + side * reach * 0.5, lumps=0.1)
        x += side * (reach + girth * rng.uniform(0.5, 2.5))
    litter(solid, rng, -girth * 6.0, girth * 6.0, int(rng.integers(5, 10)), _look(rng, spec))


def _whole_tree(solid, rng, spec, side):
    """A whole tree down, crown and all: the long trunk, then its limbs broken and propped where they hit."""
    girth = spec.get("girth", 0.3)
    look = _look(rng, spec, bark=rng.uniform(0.0, 0.5))
    long, r = rng.uniform(6.5, 9.0), girth * rng.uniform(0.9, 1.2)
    line, wide = lying(solid, rng, long, r, look, side, yaw=rng.uniform(0.1, 0.35), sunk=0.1, taper=0.6, swell=0.35, broken="no", pipe=float(rng.choice([0.0, 0.5])), middle=-side * 2.0, wobble=0.03)
    fork = line[-1]
    for n in range(rng.integers(3, 5)):
        rise = rng.uniform(-0.1, 0.5)
        reach = rng.uniform(2.5, 4.5)
        tip = fork + np.array([side * np.cos(rise) * reach, np.sin(rise) * reach, rng.normal(0.0, 0.8)])
        tip[1] = max(tip[1], 0.1)
        limb, thick = trunk(solid, rng, fork, tip, wide[-1] * rng.uniform(0.6, 0.85), wide[-1] * 0.2, look, wobble=0.07)
        stubs(solid, rng, limb, thick, look, int(rng.integers(1, 4)), thick=(0.35, 0.55), long=(3.0, 8.0))
    stubs(solid, rng, line, wide, look, 1, down=True)
    litter(solid, rng, -long * 0.6, long * 0.6, int(rng.integers(8, 16)), look)


def _scar(solid, at, wide, high, depth=0.05):
    """A burnt-out hollow in a trunk's foot, seen as its black mouth."""
    solid.stone(at, (wide, high, depth), end_wood, None, [], {"pipe": 3.0, "r": 1.0, "char": 1.0})


def _stump(solid, rng, spec, side, high=None, r=None, char=0.5, flare=0.45, notches=True):
    """A tall stump left by the old fallers, who cut above the swell of the butt from boards set in notches."""
    look = _look(rng, spec, moss=rng.uniform(0.0, 0.5) * spec["look"].get("moss", 0.0), char=char * rng.uniform(0.6, 1.0), bark=rng.uniform(0.2, 0.6))
    high = high or rng.uniform(2.4, 3.2)
    r = r or rng.uniform(0.8, 1.05)
    lean = side * rng.normal(0.0, 0.03) * high
    top = end_face(solid, (lean, high, 0.0), (0.0, 1.0, 0.0), r, {})
    line, wide = trunk(solid, rng, (0.0, -0.2, 0.0), (lean, high, 0.0), r * (1.0 + flare), r, look, wobble=0.008, lumps=0.05, sawn=(None, top), swell=0.3)
    for n in range(rng.integers(4, 7)):   # the spurs of its roots
        turn = rng.uniform(-0.2, 3.34)
        out = np.array([np.cos(turn), 0.0, abs(np.sin(turn)) * 0.8 + 0.1])
        foot = out * r * rng.uniform(1.7, 2.3) + np.array([0.0, -0.1, 0.0])
        solid.limb(np.array([out * r * 0.8 + np.array([0.0, r * rng.uniform(0.8, 1.3), 0.0]), out * r * 1.3 + np.array([0.0, r * 0.35, 0.0]), foot]), np.array([r * 0.4, r * 0.34, r * 0.2]), wood, look, squash=(1.3, 0.6))
    if notches:
        for n in range(2):
            solid.stone((side * (n - 0.4) * r * 1.1, high * rng.uniform(0.3, 0.55), r * 1.1), (0.16, 0.07, 0.1), end_wood, None, [], {"pipe": 3.0, "r": 1.0})
    if char > 0.0 and rng.random() < 0.8:
        _scar(solid, (-side * r * rng.uniform(0.2, 0.6), high * 0.12, r * 1.25), r * rng.uniform(0.3, 0.45), high * rng.uniform(0.16, 0.3))
    for n in range(rng.integers(2, 5)):   # splinters standing where the hinge tore
        solid.limb(np.array([(lean + rng.uniform(-0.7, 0.7) * r, high - 0.1, rng.uniform(-0.3, 0.6) * r), (lean + rng.uniform(-0.7, 0.7) * r, high + r * rng.uniform(0.2, 0.6), 0.0)]), np.array([r * 0.09, r * 0.02]), wood, look)
    litter(solid, rng, -r * 2.0, r * 2.0, int(rng.integers(5, 10)), look, long=(0.3, 1.2))


def _root_plate(solid, rng, spec, side, long=None, r=None, plate=None, silt=-9.0):
    """A tree the wind threw: the plate of its roots stands on edge, earth and stones still in it."""
    look = _look(rng, spec, bark=rng.uniform(0.2, 0.6), silt=silt)
    r = r or rng.uniform(0.45, 0.6)
    long = long or rng.uniform(3.5, 5.0)
    plate = plate or rng.uniform(1.5, 1.9)
    yaw = rng.uniform(0.1, 0.35)
    way = np.array([side * np.cos(yaw), 0.0, -np.sin(yaw)])
    butt = np.array([-side * long * 0.35, plate * 0.82, 0.0])
    end = butt + way * long
    end[1] = r * 0.75
    line, wide = trunk(solid, rng, butt, end, r, r * 0.8, look, swell=0.35, sag=-0.01)
    splinters(solid, rng, line[-1], line[-1] - line[-2], wide[-1], look)
    stubs(solid, rng, line, wide, look, int(rng.integers(0, 2)))
    frame = frame_along(way)
    solid.stone(butt - way * 0.15, (rng.uniform(0.3, 0.42), plate * 0.82, plate * 0.82), soil, frame, [(np.array([-1.0, 0.0, 0.0]), 0.5, None)], {})   # the plate of earth, flat where it tore off the ground
    for n in range(rng.integers(2, 4)):   # and not round: lobes of it hang on where the big roots held
        turn = rng.uniform(0.0, 2.0 * np.pi)
        solid.stone(butt - way * 0.15 + frame @ np.array([0.0, np.cos(turn), np.sin(turn)]) * plate * 0.55, (rng.uniform(0.25, 0.36), plate * rng.uniform(0.4, 0.6), plate * rng.uniform(0.4, 0.6)), soil, frame,
                    [(np.array([-1.0, 0.0, 0.0]), 0.5, None)], {"tone": rng.uniform(0.85, 1.05)})
    for n in range(rng.integers(10, 16)):   # clods on it
        turn, far = rng.uniform(0.0, 2.0 * np.pi), np.sqrt(rng.random()) * 0.8
        at = butt + frame @ np.array([-rng.uniform(0.1, 0.3), np.cos(turn) * far * plate, np.sin(turn) * far * plate])
        solid.stone(at, (rng.uniform(0.12, 0.22), plate * rng.uniform(0.12, 0.25), plate * rng.uniform(0.12, 0.25)), soil, frame, [], {"tone": rng.uniform(0.8, 1.1)})
    for n in range(rng.integers(6, 10)):   # roots, torn off short, curving out of the earth and back
        turn = rng.uniform(0.0, 2.0 * np.pi)
        out = frame @ np.array([0.0, np.cos(turn), np.sin(turn)])
        bend = frame @ np.array([0.0, -np.sin(turn), np.cos(turn)]) * rng.normal(0.0, 0.3)
        reach = plate * rng.uniform(0.6, 1.08)
        middle = butt + (out + bend * 0.5) * reach * 0.6 - way * rng.uniform(0.3, 0.5)
        tip = butt + (out + bend) * reach - way * rng.uniform(0.0, 0.3) + rng.normal(0.0, 0.08, 3)
        thick = r * rng.uniform(0.2, 0.4)
        solid.limb(np.array([butt - way * 0.1, middle, tip]), np.array([thick * 1.5, thick, thick * 0.35]), wood, {**look, "bark": 0.0, "wet": 0.6, "silt": -9.0, "tone": rng.uniform(0.65, 0.95)}, start=rng.uniform(0.0, 50.0))
    carpet(solid, rng, cobble, plate * 1.6, 0.5, int(rng.integers(6, 14)), (0.03, 0.09), {"hue": 0.3}, flat=0.7, middle=butt[0], front=0.02)   # stones shaken out of it


def _crossed(solid, rng, spec, side):
    """One log lying over another, with ribbons of bark hanging from it."""
    under = _look(rng, spec, moss=rng.uniform(0.3, 0.6) * spec["look"].get("moss", 0.0) / 0.6)
    r0 = rng.uniform(0.3, 0.42)
    lying(solid, rng, rng.uniform(3.0, 4.5), r0, under, -side, yaw=rng.uniform(0.9, 1.2), sunk=0.15, pipe=rng.choice([0.0, 0.55]), broken="no", middle=side * 0.8)
    look = _look(rng, spec, bark=rng.uniform(0.3, 0.6))
    long, r = rng.uniform(6.0, 7.5), rng.uniform(0.22, 0.3)
    rise = np.arcsin(np.clip((r0 * 2.0 * 0.85) / (long * 0.62), 0.0, 0.5))
    way = np.array([side * np.cos(rise), np.sin(rise), -0.15])
    a = np.array([-side * long * 0.45, r * 0.7, 0.9])
    face = end_face(solid, a, -way, r * 1.1, {"pipe": 0.0})
    line, wide = trunk(solid, rng, a, a + way * long, r, r * 0.75, look, sawn=(face, None), swell=0.12)
    splinters(solid, rng, line[-1], line[-1] - line[-2], wide[-1], look)
    stubs(solid, rng, line, wide, look, int(rng.integers(1, 4)))
    for n in range(rng.integers(3, 7)):   # ribbons of bark
        at = int(rng.integers(2, len(line) - 1))
        drop = rng.uniform(0.3, 0.9) * min(line[at][1], 1.0)
        solid.limb(np.array([line[at] + np.array([0.0, -wide[at] * 0.5, wide[at] * 0.8]), line[at] + np.array([rng.normal(0.0, 0.1), -wide[at] - drop, wide[at] * 0.9])]), 0.03, wood,
                   {**look, "bark": 1.0, "tone": 0.9}, squash=(1.0, 0.3))
    litter(solid, rng, -long * 0.5, long * 0.5, int(rng.integers(6, 12)), look)


# ---- dry forest and woodland ----

def _grey_hollow(solid, rng, spec, side):
    """An old grey trunk, piped by termites, its hollow open at the butt."""
    look = _look(rng, spec, char=float(rng.choice([0.0, 0.0, 0.35])), bark=float(rng.choice([0.0, 0.25])))
    long, r = rng.uniform(4.5, 6.5), rng.uniform(0.24, 0.34)
    line, wide = lying(solid, rng, long, r, look, side, yaw=rng.uniform(0.35, 0.8), sunk=rng.uniform(0.1, 0.2), pipe=rng.uniform(0.5, 0.7), lumps=0.09)
    stubs(solid, rng, line, wide, look, int(rng.integers(1, 4)))
    litter(solid, rng, -long * 0.5, long * 0.5, int(rng.integers(5, 10)), look)


def _crown_limb(solid, rng, spec, side):
    """A forked limb out of the crown, lying on its own stubs with daylight under it."""
    look = _look(rng, spec)
    long, r = rng.uniform(4.0, 5.5), rng.uniform(0.14, 0.2)
    a = np.array([-side * long * 0.5, r * 1.1, 0.0])
    fork = a + np.array([side * long * rng.uniform(0.4, 0.55), rng.uniform(0.25, 0.45), rng.normal(0.0, 0.2)])
    face = end_face(solid, a, (-side, 0.0, 0.3), r * 1.1, {"red": rng.choice([0.0, 0.5])})
    line, wide = trunk(solid, rng, a, fork, r, r * 0.85, look, sawn=(face, None), wobble=0.05)
    for n in range(2):
        tip = fork + np.array([side * long * rng.uniform(0.35, 0.5), (0.9 if n == 0 else -0.15) * rng.uniform(0.3, 0.6) + (0.0 if n == 0 else r), rng.normal(0.0, 0.5)])
        tip[1] = max(tip[1], r * 0.5)
        limb, thick = trunk(solid, rng, fork, tip, r * 0.7, r * 0.3, look, wobble=0.08)
        stubs(solid, rng, limb, thick, look, int(rng.integers(1, 3)), thick=(0.3, 0.5), long=(2.0, 6.0))
    stubs(solid, rng, line, wide, look, 2, down=True)
    stubs(solid, rng, line, wide, look, int(rng.integers(1, 3)))
    litter(solid, rng, -long * 0.5, long * 0.5, int(rng.integers(6, 12)), look)


def _half_buried(solid, rng, spec, side):
    """An old log nearly gone into the ground: only its back shows."""
    look = _look(rng, spec, warm=0.3)
    long, r = rng.uniform(3.2, 4.6), rng.uniform(0.22, 0.3)
    lying(solid, rng, long, r, look, side, yaw=rng.uniform(0.0, 0.3), sunk=rng.uniform(0.3, 0.38), squash=(0.8, 1.1), lumps=0.14, broken="no", pipe=rng.choice([0.0, 0.5]))
    litter(solid, rng, -long * 0.5, long * 0.5, int(rng.integers(8, 14)), look)


def _fresh_fall(solid, rng, spec, side):
    """A tree not long down: its bark still on, black as ironbark's is, and red heartwood where it broke."""
    look = _look(rng, spec, bark=0.95, black=rng.uniform(0.6, 1.0), warm=0.5)
    long, r = rng.uniform(5.5, 7.0), rng.uniform(0.22, 0.28)
    line, wide = lying(solid, rng, long, r, look, side, yaw=rng.uniform(0.5, 0.9), sunk=0.08, end_look={"red": 0.9}, lumps=0.05)
    stubs(solid, rng, line, wide, look, int(rng.integers(2, 5)), long=(2.0, 6.0))
    stubs(solid, rng, line, wide, look, 1, down=True)
    litter(solid, rng, -long * 0.5, long * 0.5, int(rng.integers(6, 12)), {**look, "bark": 1.0})


def _stag(solid, rng, spec, side):
    """A dead tree snapped off above a man's height, its top lying beside it."""
    look = _look(rng, spec, char=rng.choice([0.0, 0.4]))
    high, r = rng.uniform(1.3, 3.4), rng.uniform(0.24, 0.36)
    lean = side * rng.uniform(0.04, 0.16) * high
    top = end_face(solid, (lean, high, 0.0), (side * 0.25, 1.0, 0.2), r * 0.8, {"pipe": 0.6})
    line, wide = trunk(solid, rng, (0.0, -0.15, 0.0), (lean, high, 0.0), r * 1.25, r * 0.8, look, swell=0.4, wobble=0.03, lumps=0.12, sawn=(None, top))
    splinters(solid, rng, line[-1], (side * rng.normal(0.2, 0.1), 1.0, 0.0), wide[-1], look, count=10, long=3.4)
    stubs(solid, rng, line, wide, look, int(rng.integers(0, 3)), long=(1.0, 2.5))
    if rng.random() < 0.6:
        _scar(solid, (-side * r * 0.3, high * 0.14, r * 1.3), r * 0.4, high * 0.2)
    lying(solid, rng, rng.uniform(2.5, 3.6), r * 0.85, look, side, yaw=rng.uniform(0.1, 0.5), sunk=0.12, middle=side * (2.2 + r), broken="far", pipe=rng.choice([0.0, 0.5]))
    litter(solid, rng, -1.0, 4.0 * side if side > 0 else 1.0, int(rng.integers(6, 12)), look)


def _paddock(solid, rng, spec, side):
    """What clearing leaves: a stump cut low with the saw, and the split posts of an old fence in a heap."""
    look = _look(rng, spec)
    high, r = rng.uniform(0.35, 0.6), rng.uniform(0.3, 0.42)
    top = end_face(solid, (0.0, high, 0.0), (0.0, 1.0, 0.0), r, {})
    trunk(solid, rng, (-side * 1.2, -0.1, 0.0), (-side * 1.2, high, 0.0), r * 1.35, r, look, sawn=(None, top), swell=0.3, wobble=0.0)
    for n in range(rng.integers(4, 8)):
        long = rng.uniform(1.4, 1.8)
        turn = rng.normal(0.0, 0.35)
        a = np.array([side * rng.uniform(0.0, 0.8), 0.08 + n * 0.035 + rng.uniform(0.0, 0.1), n * 0.07])
        b = a + np.array([np.cos(turn) * long, rng.normal(0.05, 0.08), np.sin(turn) * long]) * side
        ends = [end_face(solid, a, a - b, 0.09, {}), end_face(solid, b, b - a, 0.09, {})]
        solid.limb(np.array([a, b]), 0.09, wood, {**look, "tone": rng.uniform(0.8, 1.05)}, squash=(0.8, 1.0), sawn=ends, start=rng.uniform(0.0, 50.0))
    litter(solid, rng, -1.6, 1.6, int(rng.integers(4, 8)), look)


def _burnt_out(solid, rng, spec, side):
    """A log the fire burnt right out: two charred shells and the white bed of its ash between them."""
    look = _look(rng, spec, char=1.0)
    long, r = rng.uniform(4.0, 5.5), rng.uniform(0.22, 0.32)
    for n in range(rng.integers(4, 8)):   # the ash, in patches where the log lay
        solid.stone((rng.uniform(-0.36, 0.36) * long, -0.03 - rng.uniform(0.0, 0.05), 2.4 + rng.uniform(0.0, 0.3)), (rng.uniform(0.15, 0.4), rng.uniform(0.03, 0.05), 0.3), soil, None, [],
                    {"ash": 1.0, "tone": rng.uniform(0.72, 0.9)}, grounded=False)
    carpet(solid, rng, cobble, long * 0.85, 0.5, int(rng.integers(24, 44)), (0.015, 0.07), {"hue": 0.4, "tone": 0.35}, flat=0.7, square=1.5, front=0.0)   # charcoal
    for end in ((-1.0, 1.0) if rng.random() < 0.55 else (float(rng.choice([-1.0, 1.0])),)):
        part = long * rng.uniform(0.14, 0.26)
        middle = end * (long * 0.5 - part * 0.5)
        line, wide = lying(solid, rng, part, r * rng.uniform(0.8, 1.0), look, side * end, yaw=rng.uniform(0.1, 0.5), sunk=0.15, pipe=0.75, middle=middle, end_look={"char": 1.0}, swell=0.0, taper=rng.uniform(0.6, 0.8),
                           squash=(rng.uniform(0.65, 0.9), 1.0), lumps=0.16)
    litter(solid, rng, -long * 0.4, long * 0.4, int(rng.integers(5, 10)), {**look, "char": 1.0}, long=(0.15, 0.5))


def _slanted(solid, rng, spec, side):
    """A grey log lying nearly end on, its butt to the eye."""
    look = _look(rng, spec, bark=rng.choice([0.0, 0.3]))
    long, r = rng.uniform(3.5, 5.0), rng.uniform(0.26, 0.36)
    line, wide = lying(solid, rng, long, r, look, side, yaw=rng.uniform(0.95, 1.3), sunk=0.12, pipe=rng.choice([0.0, 0.6]))
    stubs(solid, rng, line, wide, look, int(rng.integers(1, 4)))
    litter(solid, rng, line[0][0] - 0.5, line[-1][0] + 0.5, int(rng.integers(4, 8)), look)


# ---- arid ----

def _dead_tree(solid, rng, spec, side):
    """A whole dead mulga tipped over: a fan of dark twisted stems off one butt."""
    look = _look(rng, spec)
    long, r = rng.uniform(3.2, 4.5), rng.uniform(0.09, 0.13)
    butt = np.array([-side * long * 0.45, r * 1.2, 0.0])
    fork = butt + np.array([side * long * rng.uniform(0.15, 0.3), rng.uniform(0.05, 0.25), 0.0])
    trunk(solid, rng, butt, fork, r * 1.2, r, look, swell=0.5, wobble=0.04)
    for n in range(rng.integers(4, 7)):
        rise = rng.uniform(-0.05, 0.42)
        reach = long * rng.uniform(0.45, 0.8)
        tip = fork + np.array([side * np.cos(rise) * reach, max(np.sin(rise) * reach, 0.0) + 0.04, rng.normal(0.0, 0.5)])
        stem, thick = trunk(solid, rng, fork, tip, r * rng.uniform(0.5, 0.8), r * 0.15, look, wobble=0.1, lumps=0.12)
        stubs(solid, rng, stem, thick, look, int(rng.integers(1, 4)), thick=(0.4, 0.6), long=(3.0, 9.0))
    litter(solid, rng, -long * 0.5, long * 0.5, int(rng.integers(6, 12)), look, long=(0.2, 0.7))


def _twisted(solid, rng, spec, side):
    """One hard dark stem, twisted, lying on the surface where it will lie for decades."""
    look = _look(rng, spec)
    long, r = rng.uniform(2.4, 3.4), rng.uniform(0.08, 0.12)
    line, wide = lying(solid, rng, long, r, look, side, yaw=rng.uniform(0.0, 0.5), sunk=0.05, taper=0.5, wobble=0.09, lumps=0.14, swell=0.4)
    stubs(solid, rng, line, wide, look, int(rng.integers(2, 5)), thick=(0.35, 0.6), long=(2.0, 6.0))
    litter(solid, rng, -long * 0.5, long * 0.5, int(rng.integers(4, 9)), look, long=(0.15, 0.5))


def _mallee_root(solid, rng, spec, side):
    """A mallee root dug or burnt out: the knobbly lump the stems grew from, with a spray of dead sticks."""
    look = _look(rng, spec, dark=0.3, pale=0.3)
    r = rng.uniform(0.25, 0.45)
    for n in range(rng.integers(4, 8)):
        solid.stone((rng.normal(0.0, r * 0.5), r * rng.uniform(0.2, 0.7), rng.normal(0.0, r * 0.3)), np.array([1.0, 0.8, 0.9]) * r * rng.uniform(0.4, 0.75), wood, turned(rng.uniform(0, 3), rng.normal(0.0, 0.4)), [],
                    {**look, "tone": rng.uniform(0.8, 1.05)})
    for n in range(rng.integers(3, 6)):
        rise = rng.uniform(0.05, 0.6)
        reach = rng.uniform(1.4, 3.2)
        tip = np.array([side * np.cos(rise) * reach, np.sin(rise) * reach * 0.6 + 0.05, rng.normal(0.0, 0.4)])
        stem, thick = trunk(solid, rng, (0.0, r * 0.6, 0.0), tip, rng.uniform(0.03, 0.055), 0.012, look, wobble=0.06)
    litter(solid, rng, -1.5, 1.5, int(rng.integers(5, 10)), look, long=(0.2, 0.8))


def _sticks(solid, rng, spec, side):
    """Dead branches dropped in a heap."""
    look = _look(rng, spec)
    for n in range(rng.integers(5, 9)):
        long = rng.uniform(1.0, 2.6)
        turn, rise = rng.normal(0.0, 0.6), abs(rng.normal(0.0, 0.2))
        a = np.array([rng.normal(0.0, 0.5) - side * 0.5, 0.05 + rng.uniform(0.0, 0.15), rng.normal(0.0, 0.3)])
        b = a + np.array([side * np.cos(turn) * np.cos(rise), np.sin(rise), np.sin(turn)]) * long * rng.choice([1.0, 1.0, -1.0])
        b[1] = max(b[1], 0.04)
        stem, thick = trunk(solid, rng, a, b, rng.uniform(0.03, 0.06), 0.012, {**look, "tone": rng.uniform(0.8, 1.05)}, wobble=0.07)
        stubs(solid, rng, stem, thick, look, int(rng.integers(1, 4)), thick=(0.4, 0.6), long=(4.0, 10.0))
    litter(solid, rng, -1.5, 1.5, int(rng.integers(5, 10)), look, long=(0.15, 0.5))


# ---- rivers ----

def _snag(solid, rng, spec, side):
    """A river red gum the flood undermined: root ball and all, grey above and coated in silt below."""
    _root_plate(solid, rng, spec, side, long=rng.uniform(3.5, 5.0), r=rng.uniform(0.5, 0.7), plate=rng.uniform(1.2, 1.6), silt=rng.uniform(0.4, 0.9))


def _raft(solid, rng, spec, side):
    """A log with the flood's sticks rafted against its upstream side, all pointing the way the water went."""
    silt = rng.uniform(0.5, 0.9)
    look = _look(rng, spec, silt=silt)
    long, r = rng.uniform(4.5, 6.0), rng.uniform(0.4, 0.55)
    lying(solid, rng, long, r, look, side, yaw=rng.uniform(0.1, 0.3), sunk=0.2, pipe=rng.choice([0.0, 0.6]), middle=side * 0.5)
    flow = rng.normal(0.15, 0.08)
    for n in range(rng.integers(28, 44)):
        reach = rng.uniform(0.6, 2.2)
        a = np.array([-side * (long * 0.2 + rng.uniform(0.0, 2.0)) + side * 0.5, rng.uniform(0.03, r * 1.7) * rng.random() ** 0.6, r + rng.uniform(0.05, 0.9)])
        tilt = flow + rng.normal(0.0, 0.14)
        b = a + np.array([side * np.cos(tilt), np.sin(tilt) * 0.6, rng.normal(0.0, 0.15)]) * reach
        solid.limb(np.array([a, (a + b) * 0.5 + rng.normal(0.0, 0.04, 3), b]), np.array([rng.uniform(0.015, 0.05), 0.02, 0.01]), wood, {**look, "silt": 3.0 if rng.random() < 0.4 else -9.0, "tone": rng.uniform(0.75, 1.05)},
                   start=rng.uniform(0.0, 50.0))


def _elbow(solid, rng, spec, side):
    """One of a red gum's great limbs: hollow, and bent at the elbow where it grew out and up."""
    look = _look(rng, spec, silt=rng.choice([-9.0, 0.3]), bark=rng.uniform(0.0, 0.3))
    long, r = rng.uniform(6.5, 8.5), rng.uniform(0.34, 0.46)
    yaw = rng.uniform(0.3, 0.6)
    way = np.array([side * np.cos(yaw), 0.0, -np.sin(yaw)])
    a = np.array([-side * long * 0.42, r * 0.7, 0.0])
    elbow = a + way * long * rng.uniform(0.45, 0.6)
    turn = rng.uniform(0.35, 0.6)
    b = elbow + np.array([side * np.cos(turn), np.sin(turn) * 0.75, -0.2]) * long * 0.45
    face = end_face(solid, a, -way, r * 1.15, {"pipe": rng.uniform(0.55, 0.7), "red": 0.3})
    line, wide = trunk(solid, rng, a, elbow, r, r * 0.9, look, sawn=(face, None), swell=0.15, lumps=0.08)
    limb, thick = trunk(solid, rng, elbow, b, r * 0.9, r * 0.6, look, lumps=0.08)
    splinters(solid, rng, limb[-1], limb[-1] - limb[-2], thick[-1], look)
    stubs(solid, rng, limb, thick, look, int(rng.integers(1, 3)))
    stubs(solid, rng, limb, thick, look, 1, down=True, thick=(0.4, 0.55))
    litter(solid, rng, -long * 0.5, long * 0.5, int(rng.integers(6, 12)), look, long=(0.3, 1.2))


# ---- tropical savanna ----

def _piped(solid, rng, spec, side):
    """A thin trunk the termites piped while it stood, charred down one side, their earth still in the pipe."""
    look = _look(rng, spec, char=rng.uniform(0.35, 0.6))
    long, r = rng.uniform(3.5, 5.5), rng.uniform(0.12, 0.19)
    line, wide = lying(solid, rng, long, r, look, side, yaw=rng.uniform(0.35, 0.8), sunk=0.08, pipe=rng.uniform(0.6, 0.75), end_look={"earth": 1.0}, taper=0.7)
    stubs(solid, rng, line, wide, look, int(rng.integers(0, 3)))
    litter(solid, rng, -long * 0.5, long * 0.5, int(rng.integers(3, 7)), {**look, "char": 0.8}, long=(0.15, 0.5))


FORMS = {"giant": _giant, "pipe": _pipe, "nurse": _nurse, "stump": _stump, "root plate": _root_plate, "crossed": _crossed,
         "grey hollow": _grey_hollow, "crown limb": _crown_limb, "half buried": _half_buried, "fresh fall": _fresh_fall, "stag": _stag, "paddock": _paddock, "burnt out": _burnt_out, "slanted": _slanted,
         "dead tree": _dead_tree, "twisted": _twisted, "mallee root": _mallee_root, "sticks": _sticks,
         "end on": _end_on, "away": _away, "billets": _billets, "whole tree": _whole_tree,
         "snag": _snag, "raft": _raft, "elbow": _elbow, "piped": _piped}
