"""Plants and things that are not branching trees or grass: crowns of fronds on a trunk (grass trees, palms,
pandanus, cycads, tree ferns), arching thickets (blackberry, lantana, lignum), boulders and stones, termite
mounds, fallen timber. Everything is in metres; see paint.py for how shapes become a sprite."""
import numpy as np

from paint import Plant
from tufts import blade
from wood import SKY, SUN


def _tones(colours, lit: float) -> np.ndarray:
    dark, mid, bright = (np.array(colour, np.float64) for colour in colours)
    lit = float(np.clip(lit, 0.0, 1.0))
    return dark + (mid - dark) * (lit / 0.5) if lit < 0.5 else mid + (bright - mid) * ((lit - 0.5) / 0.5)


# ---- trunks ----

def trunk(plant: Plant, rng, foot, top, wide_foot: float, wide_top: float, colours, z: float = 0.0, rings: float = 0.0, bend: float = 0.0, stands: bool = True) -> np.ndarray:
    """A plain trunk from foot to top, round-looking (lit on the sun's side), optionally ringed with old leaf
    scars. One that `stands` on the ground meets it level and a little spread, however it leans; an arm
    starts square to itself. Returns the points of its middle line."""
    foot, top = np.asarray(foot, np.float64), np.asarray(top, np.float64)
    pieces = 10
    t = np.linspace(0.0, 1.0, pieces + 1)[:, None]
    along = top - foot
    length = np.linalg.norm(along)
    across = np.array([-along[1], along[0]]) / max(length, 1e-9)
    middle = foot + along * t + across * bend * length * np.sin(np.pi * t)
    half = (wide_foot + (wide_top - wide_foot) * t) * 0.5
    if across[0] > 0:
        across = -across
    dark, mid, bright = (np.array(colour, np.float64) for colour in colours)
    level = np.array([-1.0, 0.0])
    for n in range(pieces):
        a, b, ra, rb = middle[n], middle[n + 1], half[n], half[n + 1]
        at_a = (level, ra * 1.18) if stands and n == 0 else (across, ra)
        side, ra = at_a
        plant.polygon(z, [a + side * ra, b + across * rb, b - across * rb, a - side * ra], mid)
        plant.polygon(z + 1e-4, [a + side * ra, b + across * rb, b + across * rb * 0.4, a + side * ra * 0.4], bright)
        plant.polygon(z + 1e-4, [a - side * ra * 0.35, b - across * rb * 0.35, b - across * rb, a - side * ra], dark)
    if rings > 0.0:
        for n in range(int(length / rings)):
            s = (n + rng.uniform(0.2, 0.8)) * rings / length
            at = foot + along * s + across * bend * length * np.sin(np.pi * s)
            r = (wide_foot + (wide_top - wide_foot) * s) * 0.5
            sag = -along / max(length, 1e-9) * r * 0.16  # a ring runs round the trunk: seen from the side it dips in the middle
            plant.line(z + 2e-4, [at - across * r * 0.92, at + sag, at + across * r * 0.92], min(rings * 0.1, 0.02), (dark + mid) * 0.5 * rng.uniform(0.85, 1.0))
    return middle


def prop_roots(plant: Plant, rng, at_x: float, from_y: float, reach: float, count: int, wide: float, colours, z: float = 0.0, lean: float = 0.0) -> None:
    """Stilt roots arching down to the ground from a trunk that leans `lean` radians, as pandanus and stilt
    mangroves have."""
    dark, mid, bright = (np.array(colour, np.float64) for colour in colours)
    for _ in range(count):
        side = rng.choice([-1.0, 1.0])
        up = from_y * rng.uniform(0.35, 1.0)
        start = np.array([at_x + np.tan(lean) * up, up])
        end = np.array([at_x + side * reach * rng.uniform(0.3, 1.0), -0.02])
        knee = np.array([(start[0] + end[0]) * 0.5 + side * reach * 0.25, start[1] * rng.uniform(0.6, 0.95)])
        t = np.linspace(0.0, 1.0, 7)[:, None]
        curve = (1 - t) ** 2 * start + 2 * (1 - t) * t * knee + t ** 2 * end
        depth = rng.normal(0.0, reach * 0.4)
        thick = wide * rng.uniform(0.7, 1.2)
        tone = (0.5 * (dark + mid) if depth > 0 else dark) * rng.normal(1.0, 0.06)
        plant.line(z + depth, curve, thick, tone)
        if depth > 0:  # the near ones catch the sun along their upper left
            plant.line(z + depth + 1e-4, curve + np.array([-0.2, 0.2]) * thick, thick * 0.45, (0.4 * mid + 0.6 * bright) * rng.normal(1.0, 0.05))


# ---- fronds ----

def frond(plant: Plant, rng, z: float, foot, lean: float, long: float, kind: str, colours, lit: float, droop: float = 0.6, wide: float = 0.03) -> None:
    low, high = _tones(colours, lit * 0.5), _tones(colours, 0.35 + lit * 0.65)
    if kind == "strap":
        blade(plant, z, foot, lean, long, droop, wide, low, high, pieces=5)
        return
    # a stalk, then leaflets: feathered all the way along (pinnate), or spread like a fan from its end
    pieces = 7
    t = np.linspace(0.0, 1.0, pieces + 1)
    angle = lean + droop * t ** 1.5 * np.sign(lean if lean != 0.0 else 1.0)
    steps = np.stack([np.sin(angle), np.cos(angle)], axis=1) * (long / pieces)
    spine = np.asarray(foot, np.float64) + np.concatenate([[[0.0, 0.0]], np.cumsum(steps[:-1], axis=0)])
    if kind == "fan":
        stalk = int(pieces * 0.55)
        plant.line(z, spine[:stalk + 1], wide * 0.5, low)
        hub = spine[stalk]
        heading = angle[stalk]
        ribs = 15
        for n in range(ribs):
            way = heading + (n / (ribs - 1) - 0.5) * 2.6
            blade(plant, z + 1e-4 * n, hub, way, long * 0.45 * rng.uniform(0.85, 1.1), 0.5, wide * 2.2, low, high * rng.normal(1.0, 0.05), pieces=3)
        return
    plant.line(z, spine, wide * 0.45, low)
    for n in range(1, pieces + 1):
        for k in range(3):
            s = (n - 1 + (k + rng.uniform(0.0, 1.0)) / 3.0) / pieces
            at = spine[n - 1] + (spine[n] - spine[n - 1]) * ((s * pieces) % 1.0)
            for side in (-1.0, 1.0):
                way = angle[n] + side * (1.15 - 0.4 * s) + rng.normal(0.0, 0.08)
                blade(plant, z + 1e-4, at, way, long * 0.2 * (1.0 - 0.75 * abs(s - 0.4)) * rng.uniform(0.8, 1.1), 0.35, wide, low, high * rng.normal(1.0, 0.05), pieces=2)


def crown_of_fronds(plant: Plant, rng, top, spec: dict, z: float = 0.0) -> None:
    """Fronds springing from one point in every direction: `spread` is how far the outer ones tip over from
    upright (radians), `skirt` adds dead ones hanging down under the crown."""
    count = spec["fronds"]
    for n in range(count):
        around = rng.uniform(0.0, 2.0 * np.pi)
        tip_over = spec.get("spread", 1.5) * rng.uniform(0.0, 1.0) ** 0.6
        lean = np.arctan2(np.sin(tip_over) * np.cos(around), np.cos(tip_over))
        seen = np.hypot(np.sin(tip_over) * np.cos(around), np.cos(tip_over))  # a frond pointing at the eye looks short
        depth = np.sin(tip_over) * np.sin(around)
        lit = np.clip(0.55 + 0.35 * np.cos(tip_over) - 0.25 * np.sin(lean) * np.sign(SUN[0]) * -1.0 + 0.2 * depth + rng.normal(0.0, 0.08), 0.0, 1.0)
        long = spec["long"] * rng.uniform(0.75, 1.1) * max(seen, 0.35)
        frond(plant, rng, z + depth * 0.3 + 1e-3 * n, top, lean, long, spec["kind"], spec["colours"], lit, spec.get("droop", 0.6) * rng.uniform(0.6, 1.3), spec.get("wide", 0.03))
    skirt = spec.get("skirt")  # [how many, colours]
    if skirt:
        for n in range(skirt[0]):
            lean = rng.choice([-1.0, 1.0]) * rng.uniform(1.9, 2.9)
            frond(plant, rng, z - 0.2 + 1e-3 * n, np.asarray(top) - np.array([0.0, spec["long"] * 0.05]), lean, spec["long"] * rng.uniform(0.5, 0.85), "strap" if spec["kind"] != "pinnate" else "pinnate",
                  skirt[1], rng.uniform(0.2, 0.7), 0.3, spec.get("wide", 0.03))


def rosette(rng: np.random.Generator, spec: dict) -> Plant:
    """A trunk (or none) with a crown of fronds on top, or on the end of each of a few arms."""
    plant = Plant()
    height = spec.get("trunk", 0.0) * rng.uniform(0.75, 1.2)
    lean = rng.normal(0.0, spec.get("lean", 0.06))
    top = np.array([np.sin(lean) * height, np.cos(lean) * height])
    bark = spec.get("bark")
    heads = [(top, 0.0)]
    if height > 0.0 and bark:
        trunk(plant, rng, (0.0, -0.02), top, spec["girth"], spec["girth"] * spec.get("taper", 0.85), bark, 0.0, spec.get("rings", 0.0), rng.normal(0.0, spec.get("bend", 0.03)))
        arms = spec.get("arms", 0)
        if arms:
            heads = []
            for n in range(rng.integers(max(1, arms - 1), arms + 2)):
                start = top * rng.uniform(0.55, 0.95)
                way = rng.normal(0.0, 0.75)
                reach = height * rng.uniform(0.25, 0.5)
                end = start + np.array([np.sin(way), np.cos(way)]) * reach
                depth = rng.normal(0.0, 0.3)
                trunk(plant, rng, start, end, spec["girth"] * 0.7, spec["girth"] * 0.55, bark, depth, spec.get("rings", 0.0), rng.normal(0.0, 0.08), stands=False)
                heads.append((end, depth))
            heads.append((top, 0.0))
        if spec.get("props"):
            prop_roots(plant, rng, 0.0, height * 0.35, height * 0.25 + 0.3, spec["props"], spec["girth"] * 0.3, bark, lean=lean)
    for at, depth in heads:
        crown_of_fronds(plant, rng, at, spec["crown"], depth)
    spike = spec.get("spike")  # [chance, length, width, colour]: a grass tree's flower spear
    if spike and rng.uniform() < spike[0]:
        way = lean + rng.normal(0.0, 0.12)
        end = top + np.array([np.sin(way), np.cos(way)]) * spike[1] * rng.uniform(0.7, 1.2)
        stalk = top + (end - top) * 0.45
        plant.line(0.5, [top, stalk], spike[2] * 0.45, np.array(spike[3]) * 0.8)
        plant.line(0.5, [stalk, end], spike[2], spike[3])
    return plant


# ---- thickets ----

def thicket(rng: np.random.Generator, spec: dict) -> Plant:
    """A mound of arching canes: each rises from the ground, arcs over and comes down again, leaves all
    along it. Blackberry and lantana make these; lignum is the same with hardly a leaf."""
    plant = Plant()
    high = spec["height"]
    half = spec.get("wide", 1.2) * high
    for _ in range(spec.get("canes", 60)):
        x0 = rng.normal(0.0, half * 0.45)
        depth = rng.normal(0.0, half * 0.35)
        span = rng.normal(0.0, half * 0.55)
        top = high * rng.uniform(0.45, 1.0) * (1.0 - 0.35 * min(abs(x0) / half, 1.0))
        t = np.linspace(0.0, 1.0, 9)
        fall = rng.uniform(0.55, 1.0)  # how far back down the cane comes
        xs = x0 + span * t
        ys = top * (1.0 - (2.0 * t * (0.5 + 0.5 * fall) - 1.0) ** 2) / 1.0
        ys = np.maximum(ys, 0.0)
        lit = np.clip(0.5 + 0.35 * top / high + 0.2 * depth / half + rng.normal(0.0, 0.1), 0.0, 1.0)
        plant.line(depth, np.stack([xs, ys], axis=1), spec.get("cane_wide", 0.018), _tones(spec["cane"], lit))
        leaves = spec.get("leaves")
        if not leaves:
            continue
        for _ in range(leaves["count"]):
            s = rng.uniform(0.05, 1.0)
            at = np.array([np.interp(s, t, xs), np.interp(s, t, ys)]) + rng.normal(0.0, leaves.get("spread", 0.08), 2)
            at[1] = max(at[1], 0.0)
            here = np.clip(0.3 + 0.6 * at[1] / high + 0.2 * depth / half + rng.normal(0.0, 0.12), 0.0, 1.0)
            odd = leaves.get("odd")
            colour = _tones(leaves["colours"], here)
            if odd and rng.uniform() < odd[0]:
                colour = np.array(odd[1]) * (0.7 + 0.4 * here)
            back = np.clip(-depth / half, 0.0, 1.0) * 0.18
            plant.disc(depth + rng.normal(0.0, 0.01), at, leaves["size"] * rng.uniform(0.6, 1.2), colour * (1.0 - back) + SKY * 0.5 * back,
                       sides=6, squash=rng.uniform(0.5, 0.9), turn=rng.uniform(0.0, 3.14))
    return plant


# ---- stone ----

def _outline(rng, half_wide: float, high: float, points: int, rough: float, flat_foot: bool = True) -> np.ndarray:
    """The outline of a lump sitting on the ground, going round from its right foot over the top."""
    angles = np.linspace(0.0, np.pi, points)
    reach = 1.0 + rng.normal(0.0, rough, points)
    reach = np.convolve(np.pad(reach, 1, mode="edge"), [0.25, 0.5, 0.25], mode="valid")
    ring = np.stack([np.cos(angles) * half_wide * reach, np.sin(angles) ** 0.8 * high * reach], axis=1)
    if flat_foot:
        ring[0, 1] = ring[-1, 1] = -0.03 * high
    return ring


def boulder(plant: Plant, rng, at, half_wide: float, high: float, spec: dict, lean: float = 0.0, flat: float = 0.0,
        lift: float = 0.0, corners: float = 1.0) -> None:
    """One rock: its outline, then its round shown in steps of lighter stone toward the sun, then what
    marks it: cracks, the bedding of sandstone, lichen. `lean` tips it over to one side, `flat` (a share of
    its height) cuts its top off level as a slab, `lift` stands it that far off the ground (on another
    rock), and `corners` under 1 gives it fewer, sharper corners."""
    x, z = at
    points = max(5, round(spec.get("points", 14) * corners))
    ring = _outline(rng, half_wide, high, points, spec.get("rough", 0.12) / corners ** 0.7)
    if flat:
        top = flat * high
        slope = rng.normal(0.0, 0.12)
        ring[:, 1] = np.minimum(ring[:, 1], np.maximum(top + slope * ring[:, 0], 0.3 * top))
        high = top
    ring[:, 0] += lean * ring[:, 1]
    ring[:, 0] += x
    ring[:, 1] += lift
    dark, mid, bright = (np.array(colour, np.float64) * rng.normal(1.0, 0.05) for colour in spec["colours"])
    centre = np.array([x + lean * high * 0.35, lift + high * 0.35])
    size = np.array([half_wide, high])
    sun = np.array([SUN[0], SUN[1]]) / np.hypot(SUN[0], SUN[1])
    out = (ring - centre) / size
    out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-6)
    away = np.clip(0.5 - 0.5 * (out @ sun), 0.0, 1.0)[:, None]  # 0 where the outline faces the sun, 1 on its far side
    steps = 9
    for n in range(steps):
        # each lighter face reaches the rock's edge on the sun's side and draws back from its far side and
        # its foot, so the stone is light toward the sun and dark below with no rim round it; the faces'
        # corners are shifted a little so they read as the flats of a broken stone, not as rings
        s = n / (steps - 1)
        colour = dark + (mid - dark) * min(s * 2.0, 1.0) + (bright - mid) * max(s * 2.0 - 1.0, 0.0) * 0.9
        shape = centre + (ring - centre) * (1.0 - s * (0.04 + 0.9 * away ** 0.8))
        if n > 0:
            shape += rng.normal(0.0, 0.018, shape.shape) * size * (0.3 + away)
            shape[:, 1] = np.maximum(shape[:, 1], ring[:, 1].min() + 0.03 * high * n)
        plant.polygon(z + 1e-4 * n, shape, colour * rng.normal(1.0, 0.012 if n else 0.0))
    for _ in range(rng.poisson(spec.get("grain", 14))):  # the grain of the stone: small specks a shade off
        t = rng.uniform(0.15, 0.85)
        spot = np.array([x + lean * high * t + (rng.uniform(-0.75, 0.75)) * half_wide * np.sqrt(1.0 - t ** 2) * (0.8 if flat else 1.0), lift + high * t * 0.9])
        facing = np.clip(0.5 + 0.5 * (((spot - centre) / size) @ sun), 0.0, 1.0)
        tone = dark + (mid - dark) * min(facing * 2.0, 1.0) + (bright - mid) * max(facing * 2.0 - 1.0, 0.0) * 0.7
        plant.disc(z + 9e-4, spot, high * rng.uniform(0.012, 0.03), tone * rng.choice([0.9, 1.07]), sides=5, squash=rng.uniform(0.5, 1.0), turn=rng.uniform(0.0, 3.14))
    marks = spec.get("marks", "")
    if "bedding" in marks:
        for n in range(rng.integers(2, 5)):
            y = high * rng.uniform(0.15, 0.8)
            reach = half_wide * np.sqrt(max(1.0 - (y / high) ** 2, 0.0)) * 0.8
            tilt = rng.normal(0.0, 0.05)
            plant.line(z + 1e-3, [(x + lean * y - reach, lift + y - tilt * reach), (x + lean * y + reach, lift + y + tilt * reach)], high * 0.025, dark * 0.85)
    if "crack" in marks:
        for n in range(rng.integers(1, 4)):
            start = np.array([x + lean * high * 0.7 + rng.uniform(-0.5, 0.5) * half_wide, lift + high * rng.uniform(0.5, 0.85)])
            path = [start]
            for _ in range(4):
                path.append(path[-1] + np.array([rng.normal(0.0, 0.1) * half_wide, -high * rng.uniform(0.08, 0.2)]))
            path = [p for p in path if p[1] > lift + 0.02 * high]
            if len(path) > 1:
                plant.line(z + 1e-3, path, high * 0.018, dark * 0.7)
    if "lichen" in marks:
        for n in range(rng.poisson(5)):
            spot = np.array([x + lean * high * 0.5 + rng.uniform(-0.6, 0.4) * half_wide, lift + high * rng.uniform(0.3, 0.8)])
            plant.disc(z + 1e-3, spot, high * rng.uniform(0.02, 0.06), np.array(spec.get("lichen", (150, 160, 120))) * rng.normal(1.0, 0.1), sides=6, squash=rng.uniform(0.5, 1.0))


ROCK_SHAPES = ["round", "lean", "slab", "tall", "sharp", "low", "stack", "lean back"]


def rocks(rng: np.random.Generator, spec: dict) -> Plant:
    """A rock, an outcrop of several, or a scatter of small stones. Each stone has a shape of its own (round,
    leaning either way, a level slab, a standing stone, sharp cornered, low, one stacked on another), taken
    in turn from the picture's number so that the pictures of one kind do not look alike."""
    plant = Plant()
    count = rng.integers(spec["count"][0], spec["count"][1] + 1)
    across = spec.get("across", 0.0)
    first = spec.get("number", int(rng.integers(0, 8)))
    for n in range(count):
        size = spec["size"] * rng.uniform(0.45, 1.0) ** spec.get("mixed", 1.0)
        at = (rng.uniform(-0.5, 0.5) * across * (0.0 if count == 1 else 1.0), rng.uniform(-0.5, 0.5) * across * 0.3)
        half_wide = size * rng.uniform(0.5, 0.9) * spec.get("squat", 1.0)
        high = size * rng.uniform(0.55, 1.0) / spec.get("squat", 1.0)
        shape = ROCK_SHAPES[(first * 3 + n) % len(ROCK_SHAPES)] if size > 0.25 else "round"
        if shape == "lean":
            boulder(plant, rng, at, half_wide, high, spec, lean=rng.uniform(0.25, 0.5))
        elif shape == "lean back":
            boulder(plant, rng, at, half_wide, high, spec, lean=-rng.uniform(0.25, 0.5), corners=0.8)
        elif shape == "slab":
            boulder(plant, rng, at, half_wide * 1.25, high, spec, flat=rng.uniform(0.45, 0.7), corners=0.8)
        elif shape == "tall":
            boulder(plant, rng, at, half_wide * 0.6, high * 1.45, spec, lean=rng.normal(0.0, 0.1))
        elif shape == "sharp":
            boulder(plant, rng, at, half_wide, high, spec, corners=0.55, lean=rng.normal(0.0, 0.12))
        elif shape == "low":
            boulder(plant, rng, at, half_wide * 1.45, high * 0.55, spec)
        elif shape == "stack":
            under = rng.uniform(0.5, 0.65)
            boulder(plant, rng, at, half_wide * 1.2, high, spec, flat=under, corners=0.8)
            boulder(plant, rng, (at[0] + rng.normal(0.0, 0.2) * half_wide, at[1] + 1e-2), half_wide * rng.uniform(0.5, 0.75), high * rng.uniform(0.5, 0.75), spec,
                    lift=high * under * 0.9, lean=rng.normal(0.0, 0.2))
        else:
            boulder(plant, rng, at, half_wide, high, spec)
    return plant


# ---- termite mounds ----

def mound(rng: np.random.Generator, spec: dict) -> Plant:
    """A termite mound: spires and buttresses of hard earth packed together (cathedral), a thin slab (magnetic),
    or a low dome."""
    plant = Plant()
    number = spec.get("number", int(rng.integers(0, 8)))
    high = spec["height"] * rng.uniform(0.55, 1.2)
    half = spec.get("wide", 0.3) * high * rng.uniform(0.75, 1.35)
    dark, mid, bright = (np.array(colour, np.float64) * rng.normal(1.0, 0.04) for colour in spec["colours"])
    spires = spec.get("spires", 7)
    facing = 1.0
    if spires == 1:  # a slab mound stands north and south: seen broadside, part turned, or nearly edge on
        facing = [1.0, 0.3, 0.6, 0.42][number % 4]
        half *= facing
        if facing < 0.5 and number % 8 >= 4:
            dark, bright = bright * 0.92, dark * 1.25  # edge on from the other side: its lit face is away
    else:
        spires = max(2, round(spires * [1.0, 0.5, 1.4, 0.75][number % 4]))
    side = rng.uniform(-0.45, 0.45) if number % 2 else 0.0  # where its tallest spire stands: not always the middle
    whole_lean = rng.normal(0.0, 0.05)
    for n in range(spires):
        x = rng.normal(0.0, half * 0.45) if spires > 1 else 0.0
        z = rng.normal(0.0, half * 0.3)
        top = high * (rng.uniform(0.45, 1.0) if spires > 1 else 1.0) * (1.0 - 0.4 * min(abs(x - side * half) / half, 1.0))
        foot = half * rng.uniform(0.3, 0.55) if spires > 1 else half
        levels = 20
        t = np.sin(np.linspace(0.0, 1.0, levels) * np.pi * 0.5)  # more levels toward the top, so it ends round
        # a spire is a fat column with a rounded top; `point` over 2 makes a slab that keeps its width far up
        point = spec.get("point", 0.0)
        outline = np.sqrt(np.clip(1.0 - t ** point, 0.0, 1.0)) if point else (0.72 + 0.28 * (1.0 - t)) * np.sqrt(np.clip(1.0 - t ** 5.0, 0.0, 1.0))
        lumpy = np.convolve(np.pad(rng.normal(0.0, 0.1, levels), 2, mode="edge"), [0.1, 0.25, 0.3, 0.25, 0.1], mode="valid")
        wide = foot * outline * (1.0 + lumpy) + 0.006 * high * (1.0 - t)
        lean = rng.normal(0.0, 0.05) + whole_lean
        middle = x + lean * top * t
        left = np.stack([middle - wide, top * t], axis=1)
        right = np.stack([middle + wide, top * t], axis=1)
        left[0, 1] = right[0, 1] = -0.02 * high
        shade = 1.0 - 0.15 * np.clip(-z / half, 0.0, 1.0)
        plant.polygon(z, np.concatenate([left, right[::-1]]), mid * shade)
        inner_l = np.stack([middle - wide * 0.35, top * t], axis=1)
        inner_r = np.stack([middle + wide * 0.3, top * t], axis=1)
        plant.polygon(z + 1e-4, np.concatenate([left, inner_l[::-1]]), bright * shade)
        plant.polygon(z + 1e-4, np.concatenate([inner_r, right[::-1]]), dark * shade)
        for k in range(rng.poisson(spec.get("flutes", 3))):
            off = rng.uniform(-0.8, 0.8)
            a, b = sorted(rng.uniform(0.0, 0.95, 2))
            s = np.linspace(a, b, 5)
            xs = np.interp(s, t, middle) + off * np.interp(s, t, wide) + rng.normal(0.0, 0.01 * high, 5)
            plant.line(z + 2e-4, np.stack([xs, top * s], axis=1), 0.012 * high + 0.004, (dark if off > -0.2 else mid) * 0.9 * shade)
    return plant


# ---- fallen timber ----

LOG_TONES = [  # weathered timber besides the kind's own colours: red gum, dark and sodden, pale and dry
    [(96, 62, 48), (150, 106, 86), (198, 162, 140)],
    [(62, 56, 50), (112, 102, 92), (164, 154, 142)],
    [(120, 104, 84), (172, 156, 132), (214, 202, 180)],
]
CHARRED = [(22, 20, 20), (50, 46, 44), (96, 92, 88)]
SOIL = np.array((92.0, 62.0, 46.0))


def _limb(plant: Plant, rng, a, b, r_a: float, r_b: float, tones, z: float = 0.0, turned: float = 0.2, hollow: bool = False,
        bark: float = 0.5, splinters: bool = True, cracks_pale: bool = False) -> None:
    """A length of fallen trunk from a to b (the middle of each end), lit from above. End a is the one seen:
    `turned` says how far it faces the eye, from 0 (the log lies across the view) to 1 (it points at the eye),
    and the end is drawn as that much of a round, solid with its rings or hollow."""
    dark, mid, bright = tones
    a = np.asarray(a, np.float64)
    b = np.asarray(b, np.float64)
    along = b - a
    long = max(float(np.hypot(*along)), 1e-6)
    way = along / long
    up = np.array([-way[1], way[0]])
    if up @ SUN[:2] < 0.0:
        up = -up
    pieces = 8
    lumps = 1.0 + np.convolve(np.pad(rng.normal(0.0, 0.05, pieces + 1), 1, mode="edge"), [0.25, 0.5, 0.25], mode="valid")

    def wide(share: float) -> float:
        return (r_a + (r_b - r_a) * share) * float(np.interp(share * pieces, np.arange(pieces + 1), lumps))

    for n in range(pieces):
        s0, s1 = n / pieces, (n + 1) / pieces
        p0, p1 = a + along * s0, a + along * s1
        r0, r1 = wide(s0), wide(s1)
        plant.polygon(z, [p0 + up * r0, p1 + up * r1, p1 - up * r1, p0 - up * r0], mid)
        plant.polygon(z + 1e-4, [p0 + up * r0, p1 + up * r1, p1 + up * r1 * 0.35, p0 + up * r0 * 0.35], bright)
        plant.polygon(z + 1e-4, [p0 - up * r0 * 0.3, p1 - up * r1 * 0.3, p1 - up * r1, p0 - up * r0], dark)
    if splinters:  # the far end is where it broke
        for n in range(3):
            off = rng.uniform(-0.75, 0.75)
            tip = b + way * r_b * rng.uniform(0.4, 1.6) + up * r_b * off
            plant.polygon(z + 1e-4, [b + up * r_b * min(off + 0.35, 1.0), tip, b + up * r_b * max(off - 0.35, -1.0)], mid if off < 0.3 else bright)
    for n in range(rng.poisson(bark * 3.0)):  # bark still on it, in strips
        s0 = rng.uniform(0.03, 0.8)
        s1 = min(s0 + rng.uniform(0.08, 0.35), 0.97)
        v0 = rng.uniform(-1.0, 0.6)
        v1 = min(v0 + rng.uniform(0.3, 0.8), 1.0)
        tone = dark * rng.uniform(0.7, 0.95) * np.array([1.05, 0.95, 0.85])
        plant.polygon(z + 2e-4, [a + along * s0 + up * wide(s0) * v0, a + along * s1 + up * wide(s1) * v0,
                a + along * s1 + up * wide(s1) * v1, a + along * (s0 + 0.02) + up * wide(s0) * v1], tone)
    for n in range(rng.poisson(long * 3.0)):  # cracks along the grain
        s = rng.uniform(0.04, 0.9)
        at = a + along * s + up * rng.uniform(-0.6, 0.8) * wide(s)
        run = min(r_a * rng.uniform(0.6, 2.4), long * (0.97 - s))
        plant.line(z + 4e-4, [at, at + way * run], max(r_a * 0.08, 0.004), (bright if cracks_pale else dark) * rng.uniform(0.7, 1.0))
    for n in range(rng.poisson(1.2)):  # knots
        s = rng.uniform(0.1, 0.9)
        plant.disc(z + 4e-4, a + along * s + up * rng.uniform(-0.4, 0.5) * wide(s), r_a * rng.uniform(0.12, 0.22), dark * 0.8, sides=7, squash=0.7)
    # the end that is seen
    turned = float(np.clip(turned, 0.12, 1.0))
    angles = np.linspace(0.0, 2.0 * np.pi, 16, endpoint=False)

    def end(share: float, shift: float = 0.0) -> np.ndarray:
        return a + way * shift * r_a + np.outer(np.cos(angles), way) * r_a * turned * share + np.outer(np.sin(angles), up) * r_a * share

    plant.polygon(z + 6e-4, end(1.0), dark * 0.8)
    heart = (mid + bright) * 0.5 * np.array([1.04, 1.0, 0.94])
    plant.polygon(z + 7e-4, end(0.84), heart if not cracks_pale else dark * 1.3)
    if hollow:
        plant.polygon(z + 8e-4, end(0.6), dark * 0.3)
        plant.polygon(z + 9e-4, end(0.42, 0.12 * turned), dark * 0.55)  # the far wall of the pipe, catching a little light
    elif turned > 0.3:
        for share in (0.55, 0.3):
            ring = end(share, rng.normal(0.0, 0.03))
            plant.line(z + 8e-4, np.concatenate([ring, ring[:1]]), max(r_a * 0.05, 0.004), mid * 0.82)
        crack = rng.uniform(0.0, np.pi)
        plant.line(z + 8e-4, [a, a + (way * np.cos(crack) * turned + up * np.sin(crack)) * r_a * 0.8], max(r_a * 0.05, 0.004), dark * 0.7)


def _stubs(plant: Plant, rng, a, b, thick: float, tones, count: int, z: float = 0.0) -> None:
    """What is left of the limbs: short broken stubs standing off a fallen trunk."""
    a = np.asarray(a, np.float64)
    b = np.asarray(b, np.float64)
    for n in range(count):
        start = a + (b - a) * rng.uniform(0.2, 0.95)
        way = rng.normal(0.0, 0.7)
        reach = thick * rng.uniform(0.8, 3.0)
        plant.line(z + rng.normal(0.0, 0.1), [start, start + np.array([np.sin(way), abs(np.cos(way))]) * reach], thick * rng.uniform(0.12, 0.25), tones[1] * rng.uniform(0.85, 1.05))


def log(rng: np.random.Generator, spec: dict) -> Plant:
    """Fallen timber. No two lie alike: across the view with the butt to either hand, at a slant with one end
    turned to the eye, pointing straight at it, forked, broken in two, torn up with its roots, propped on a
    limb, burnt out; and a stump, and a heap of fallen branches. Which one a picture is goes by its number,
    so every kind is on the sheet."""
    plant = Plant()
    style = spec.get("number", int(rng.integers(0, 16))) % 16
    flip = -1.0 if style in (1, 3, 5) or (style >= 6 and rng.random() < 0.5) else 1.0
    own = [np.array(colour, np.float64) for colour in spec["colours"]]
    pick = rng.integers(0, len(LOG_TONES) + 2)
    tones = own if pick >= len(LOG_TONES) else [np.array(colour, np.float64) for colour in LOG_TONES[pick]]
    tones = [tone * rng.normal(1.0, 0.04) for tone in tones]
    long = spec["long"] * rng.uniform(0.4, 1.5)
    thick = spec["thick"] * rng.uniform(0.6, 1.6)
    r = thick * 0.5
    taper = rng.uniform(0.6, 0.9)
    tilt = rng.normal(0.0, 0.04)

    def at(x: float, y: float) -> np.ndarray:
        return np.array([flip * x, y])

    if style in (0, 1):  # across the view
        a, b = at(-long * 0.5, r), at(long * 0.5, r * taper + max(tilt, 0.0) * long)
        _limb(plant, rng, a, b, r, r * taper, tones, turned=rng.uniform(0.15, 0.3), hollow=rng.random() < 0.3, bark=rng.uniform(0.0, 1.2))
        _stubs(plant, rng, a, b, thick, tones, rng.integers(1, 6))
    elif style in (2, 3, 4, 5, 14):  # at a slant, the near end turned to the eye
        slant = np.radians({2: 35.0, 3: 30.0, 4: 60.0, 5: 55.0, 14: 20.0}[style] + rng.normal(0.0, 5.0))
        if style == 14:
            long *= 0.6
            r *= 1.4
        seen = long * np.cos(slant)
        a, b = at(-seen * 0.5, r), at(seen * 0.5, r * taper + 0.1 * long * np.sin(slant))
        _limb(plant, rng, a, b, r, r * taper * (1.0 - 0.12 * np.sin(slant)), tones, turned=np.sin(slant), hollow=style in (2, 5), bark=rng.uniform(0.0, 1.0))
        _stubs(plant, rng, a, b, thick, tones, rng.integers(0, 4))
    elif style in (6, 15):  # pointing at the eye: little but its end is seen
        r *= 1.3
        a, b = at(0.0, r), at(long * rng.uniform(0.05, 0.14), r * 0.9 + 0.11 * long)
        _limb(plant, rng, a, b, r, r * taper * 0.85, tones, turned=1.0, hollow=style == 6, bark=0.3)
        _stubs(plant, rng, a + (b - a) * 0.5, b, thick, tones, rng.integers(0, 3), z=-1e-3)
    elif style == 7:  # forked: the trunk and its two great limbs
        fork = at(long * rng.uniform(-0.05, 0.15), r)
        a = at(-long * 0.5, r)
        _limb(plant, rng, fork, at(long * 0.5, r * 0.5 + long * rng.uniform(0.12, 0.28)), r * 0.62, r * 0.36, tones, z=-2e-3, turned=0.12, bark=0.4)
        _limb(plant, rng, fork, at(long * rng.uniform(0.38, 0.5), r * 0.45), r * 0.58, r * 0.34, tones, z=-1e-3, turned=0.12, bark=0.4)
        _limb(plant, rng, a, fork, r, r * 0.85, tones, turned=rng.uniform(0.15, 0.35), hollow=rng.random() < 0.4, bark=0.8, splinters=False)
        _stubs(plant, rng, a, fork, thick, tones, rng.integers(0, 3))
    elif style == 8:  # blown over: the plate of its roots stands at the butt, with earth still in it
        plate = thick * rng.uniform(1.5, 2.4)
        a, b = at(-long * 0.5, r * 1.3), at(long * 0.5, r * taper)
        _limb(plant, rng, a, b, r * 1.15, r * taper, tones, turned=0.12, bark=1.0)
        _stubs(plant, rng, a, b, thick, tones, rng.integers(1, 4))
        centre = at(-long * 0.5, plate * 0.85)
        angles = np.linspace(0.0, 2.0 * np.pi, 13, endpoint=False)
        ring = np.stack([np.cos(angles) * plate * 0.3, np.sin(angles) * plate * 0.85], axis=1) * (1.0 + rng.normal(0.0, 0.08, (13, 1)))
        plant.polygon(5e-3, ring + centre, SOIL * rng.uniform(0.8, 1.0))
        plant.polygon(5.1e-3, ring * 0.7 + centre + at(-plate * 0.05, plate * 0.05), SOIL * 1.2)
        for n in range(rng.integers(7, 12)):
            way = rng.uniform(0.25, 1.75) * np.pi  # out over the top and away from the trunk
            reach = plate * rng.uniform(0.6, 1.25)
            bend = rng.normal(0.0, 0.25)
            tip = centre + np.array([flip * -abs(np.sin(way)) * reach * 0.45, -np.cos(way) * reach * 0.9])
            middle = (centre + tip) * 0.5 + np.array([bend * 0.2 * reach, bend * 0.1 * reach])
            plant.line(5.2e-3 + n * 1e-5, [centre, middle, tip], thick * rng.uniform(0.08, 0.22), tones[0] * rng.uniform(0.7, 1.1))
    elif style == 9:  # broken in two where it fell
        gap = long * rng.uniform(0.03, 0.08)
        part = rng.uniform(0.35, 0.6)
        a, b = at(-long * 0.5, r), at(-long * 0.5 + long * part, r * 0.95)
        _limb(plant, rng, a, b, r, r * 0.92, tones, turned=rng.uniform(0.15, 0.3), bark=0.6)
        c, d = at(-long * 0.5 + long * part + gap, r * 0.85), at(long * 0.5, r * taper + rng.uniform(0.0, 0.12) * long)
        _limb(plant, rng, c, d, r * 0.9, r * taper, tones, turned=rng.uniform(0.2, 0.5), hollow=rng.random() < 0.5, bark=0.6)
        _stubs(plant, rng, c, d, thick, tones, rng.integers(1, 4))
    elif style == 10:  # a stump, with its top to the sky and its roots spread
        r = thick * rng.uniform(0.55, 0.95)
        high = thick * rng.uniform(1.0, 2.6)
        lean = rng.normal(0.0, 0.08) * high
        for side in (-1.0, 1.0):
            for n in range(rng.integers(1, 3)):
                foot = np.array([side * r * rng.uniform(1.6, 2.6), 0.03])
                plant.line(-1e-3, [np.array([side * r * 0.6, r * rng.uniform(0.5, 0.9)]), foot * np.array([0.6, 4.0]), foot], r * rng.uniform(0.3, 0.5), tones[0 if side > 0 else 1])
        _limb(plant, rng, np.array([lean, high]), np.array([0.0, 0.0]), r, r * 1.3, tones, turned=rng.uniform(0.25, 0.4), hollow=rng.random() < 0.4, bark=1.4, splinters=False)
        if rng.random() < 0.6:  # the splinter left standing where it was not cut through
            edge = np.array([lean + rng.uniform(-0.6, 0.6) * r, high])
            plant.polygon(1e-3, [edge + np.array([-0.2 * r, 0.0]), edge + np.array([rng.normal(0.0, 0.1) * r, rng.uniform(0.5, 1.4) * r]), edge + np.array([0.2 * r, 0.0])], tones[1])
    elif style == 11:  # fallen branches in a heap
        for n in range(rng.integers(4, 8)):
            reach = spec["long"] * rng.uniform(0.25, 0.7)
            girth = spec["thick"] * rng.uniform(0.08, 0.2)
            slope = rng.normal(0.0, 0.28)
            way = np.array([np.cos(slope), np.sin(slope)]) * rng.choice([-1.0, 1.0])
            centre = np.array([rng.normal(0.0, spec["long"] * 0.12), girth + abs(way[1]) * reach * 0.5 + rng.uniform(0.0, 0.1)])
            a, b = centre - way * reach * 0.5, centre + way * reach * 0.5
            _limb(plant, rng, a, b, girth, girth * 0.5, tones, z=n * 2e-3, turned=0.15, bark=0.3)
            for k in range(rng.integers(1, 4)):  # and their twigs
                start = a + (b - a) * rng.uniform(0.4, 1.0)
                turn = rng.normal(0.0, 0.9)
                twig = np.array([way[0] * np.cos(turn) - way[1] * np.sin(turn), abs(way[0] * np.sin(turn) + way[1] * np.cos(turn))])
                plant.line(n * 2e-3 + 1e-3, [start, start + twig * reach * rng.uniform(0.15, 0.4)], girth * 0.35, tones[1] * rng.uniform(0.8, 1.0))
    elif style == 12:  # burnt out
        charred = [np.array(colour, np.float64) for colour in CHARRED]
        long *= 0.8
        slant = np.radians(rng.uniform(0.0, 40.0))
        seen = long * np.cos(slant)
        a, b = at(-seen * 0.5, r), at(seen * 0.5, r * taper + 0.1 * long * np.sin(slant))
        _limb(plant, rng, a, b, r, r * taper, charred, turned=max(np.sin(slant), 0.2), hollow=True, bark=0.0, cracks_pale=True)
        _stubs(plant, rng, a, b, thick, charred, rng.integers(0, 3))
    else:  # 13: propped up on what is left of a limb
        rise = np.radians(rng.uniform(8.0, 18.0))
        a, b = at(-long * 0.5 * np.cos(rise), r), at(long * 0.5 * np.cos(rise), r + long * np.sin(rise))
        prop = a + (b - a) * rng.uniform(0.6, 0.85)
        plant.line(-1e-3, [prop, np.array([prop[0] + flip * rng.uniform(-0.1, 0.25) * long * 0.2, 0.0])], thick * rng.uniform(0.25, 0.4), tones[0])
        _limb(plant, rng, a, b, r, r * taper, tones, turned=rng.uniform(0.15, 0.3), bark=rng.uniform(0.0, 1.0))
        _stubs(plant, rng, a, b, thick, tones, rng.integers(1, 4))
    return plant
