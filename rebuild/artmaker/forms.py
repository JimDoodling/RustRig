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


def boulder(plant: Plant, rng, at, half_wide: float, high: float, spec: dict) -> None:
    """One rock: its outline, then its round shown in steps of lighter stone toward the sun, then what
    marks it: cracks, the bedding of sandstone, lichen."""
    x, z = at
    ring = _outline(rng, half_wide, high, spec.get("points", 14), spec.get("rough", 0.12))
    ring[:, 0] += x
    dark, mid, bright = (np.array(colour, np.float64) * rng.normal(1.0, 0.05) for colour in spec["colours"])
    centre = np.array([x, high * 0.35])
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
        spot = np.array([x + (rng.uniform(-0.75, 0.75)) * half_wide * np.sqrt(1.0 - t ** 2), high * t * 0.9])
        facing = np.clip(0.5 + 0.5 * (((spot - centre) / size) @ sun), 0.0, 1.0)
        tone = dark + (mid - dark) * min(facing * 2.0, 1.0) + (bright - mid) * max(facing * 2.0 - 1.0, 0.0) * 0.7
        plant.disc(z + 9e-4, spot, high * rng.uniform(0.012, 0.03), tone * rng.choice([0.9, 1.07]), sides=5, squash=rng.uniform(0.5, 1.0), turn=rng.uniform(0.0, 3.14))
    marks = spec.get("marks", "")
    if "bedding" in marks:
        for n in range(rng.integers(2, 5)):
            y = high * rng.uniform(0.15, 0.8)
            reach = half_wide * np.sqrt(max(1.0 - (y / high) ** 2, 0.0)) * 0.8
            tilt = rng.normal(0.0, 0.05)
            plant.line(z + 1e-3, [(x - reach, y - tilt * reach), (x + reach, y + tilt * reach)], high * 0.025, dark * 0.85)
    if "crack" in marks:
        for n in range(rng.integers(1, 4)):
            start = np.array([x + rng.uniform(-0.5, 0.5) * half_wide, high * rng.uniform(0.5, 0.85)])
            path = [start]
            for _ in range(4):
                path.append(path[-1] + np.array([rng.normal(0.0, 0.1) * half_wide, -high * rng.uniform(0.08, 0.2)]))
            path = [p for p in path if p[1] > 0.02 * high]
            if len(path) > 1:
                plant.line(z + 1e-3, path, high * 0.018, dark * 0.7)
    if "lichen" in marks:
        for n in range(rng.poisson(5)):
            spot = np.array([x + rng.uniform(-0.6, 0.4) * half_wide, high * rng.uniform(0.3, 0.8)])
            plant.disc(z + 1e-3, spot, high * rng.uniform(0.02, 0.06), np.array(spec.get("lichen", (150, 160, 120))) * rng.normal(1.0, 0.1), sides=6, squash=rng.uniform(0.5, 1.0))


def rocks(rng: np.random.Generator, spec: dict) -> Plant:
    """A rock, an outcrop of several, or a scatter of small stones."""
    plant = Plant()
    count = rng.integers(spec["count"][0], spec["count"][1] + 1)
    across = spec.get("across", 0.0)
    for n in range(count):
        size = spec["size"] * rng.uniform(0.45, 1.0) ** spec.get("mixed", 1.0)
        at = (rng.uniform(-0.5, 0.5) * across * (0.0 if count == 1 else 1.0), rng.uniform(-0.5, 0.5) * across * 0.3)
        boulder(plant, rng, at, size * rng.uniform(0.5, 0.9) * spec.get("squat", 1.0), size * rng.uniform(0.55, 1.0) / spec.get("squat", 1.0), spec)
    return plant


# ---- termite mounds ----

def mound(rng: np.random.Generator, spec: dict) -> Plant:
    """A termite mound: spires and buttresses of hard earth packed together (cathedral), a thin slab (magnetic),
    or a low dome."""
    plant = Plant()
    high = spec["height"] * rng.uniform(0.7, 1.15)
    half = spec.get("wide", 0.3) * high
    dark, mid, bright = (np.array(colour, np.float64) * rng.normal(1.0, 0.04) for colour in spec["colours"])
    spires = spec.get("spires", 7)
    for n in range(spires):
        x = rng.normal(0.0, half * 0.45) if spires > 1 else 0.0
        z = rng.normal(0.0, half * 0.3)
        top = high * (rng.uniform(0.45, 1.0) if spires > 1 else 1.0) * (1.0 - 0.4 * min(abs(x) / half, 1.0))
        foot = half * rng.uniform(0.3, 0.55) if spires > 1 else half
        levels = 20
        t = np.sin(np.linspace(0.0, 1.0, levels) * np.pi * 0.5)  # more levels toward the top, so it ends round
        # a spire is a fat column with a rounded top; `point` over 2 makes a slab that keeps its width far up
        point = spec.get("point", 0.0)
        outline = np.sqrt(np.clip(1.0 - t ** point, 0.0, 1.0)) if point else (0.72 + 0.28 * (1.0 - t)) * np.sqrt(np.clip(1.0 - t ** 5.0, 0.0, 1.0))
        lumpy = np.convolve(np.pad(rng.normal(0.0, 0.1, levels), 2, mode="edge"), [0.1, 0.25, 0.3, 0.25, 0.1], mode="valid")
        wide = foot * outline * (1.0 + lumpy) + 0.006 * high * (1.0 - t)
        lean = rng.normal(0.0, 0.05)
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

def log(rng: np.random.Generator, spec: dict) -> Plant:
    """A fallen trunk lying on the ground, with the stubs of its limbs and one broken end."""
    plant = Plant()
    long = spec["long"] * rng.uniform(0.7, 1.2)
    thick = spec["thick"] * rng.uniform(0.8, 1.2)
    dark, mid, bright = (np.array(colour, np.float64) for colour in spec["colours"])
    tilt = rng.normal(0.0, 0.04)
    a = np.array([-long * 0.5, thick * 0.5])
    b = np.array([long * 0.5, thick * 0.42 + tilt * long])
    pieces = 8
    for n in range(pieces):
        s0, s1 = n / pieces, (n + 1) / pieces
        p0, p1 = a + (b - a) * s0, a + (b - a) * s1
        r0, r1 = thick * 0.5 * (1.0 - 0.3 * s0), thick * 0.5 * (1.0 - 0.3 * s1)
        up = np.array([0.0, 1.0])
        plant.polygon(0.0, [p0 + up * r0, p1 + up * r1, p1 - up * r1, p0 - up * r0], mid)
        plant.polygon(1e-4, [p0 + up * r0, p1 + up * r1, p1 + up * r1 * 0.35, p0 + up * r0 * 0.35], bright)
        plant.polygon(1e-4, [p0 - up * r0 * 0.3, p1 - up * r1 * 0.3, p1 - up * r1, p0 - up * r0], dark)
    plant.disc(2e-4, a, thick * 0.5, dark * 0.75, sides=9, squash=1.0)
    plant.disc(3e-4, a, thick * 0.3, mid * 0.7, sides=7)
    for n in range(rng.integers(2, 6)):
        s = rng.uniform(0.2, 0.95)
        start = a + (b - a) * s
        way = rng.normal(0.0, 0.7)
        reach = thick * rng.uniform(0.8, 3.0)
        plant.line(rng.normal(0.0, 0.1), [start, start + np.array([np.sin(way), abs(np.cos(way))]) * reach], thick * rng.uniform(0.12, 0.25), mid * rng.uniform(0.85, 1.05))
    for n in range(rng.poisson(long * 3.0)):
        s = rng.uniform(0.02, 0.98)
        at = a + (b - a) * s + np.array([0.0, rng.uniform(-0.3, 0.4) * thick * (1.0 - 0.3 * s)])
        run = min(thick * rng.uniform(0.3, 1.2), long * (0.99 - s))  # a crack in the wood stops at the log's end
        plant.line(4e-4, [at, at + (b - a) / long * run], thick * 0.04, dark * rng.uniform(0.7, 1.0))
    return plant
