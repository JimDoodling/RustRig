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


def leaf_pile(plant: Plant, rng, reach: float, girth: float, much: float = 1.0, foot=None):
    """Fallen leaves and twigs heaped about a tree's foot (Jim, 2026-12-10, with photos: "see how dense the leaf
    fall is around the base of this tree? You can't see the ground or the tree where they meet, see how there are
    less leaves further from the tree as it thins gradually", and "branches and twigs drawn in with the leaves").
    A low heap thickest against the trunk, hiding where it meets the ground, thinning out to `reach` metres
    with stragglers beyond; brown to rust to tan, a few yellow or still green, sticks among them."""
    browns = [(92, 62, 40), (122, 82, 50), (150, 102, 58), (170, 124, 70), (110, 74, 52), (78, 54, 38), (186, 146, 84)]
    fresh = [(196, 160, 60), (120, 132, 58), (168, 84, 44)]
    reach = max(reach, girth * 2.0)

    # `foot`: (left, right), where the trunk as drawn meets the ground, flare and all. The bank against it is
    # as wide as that and a good part of its width high, so the trunk goes down into the leaves: a thin heap
    # beside a wide old trunk left its whole foot showing (Jim's F2 of 2026-12-11 4:33 PM, "the leaf mound is
    # slipped on the tree so the base of the tree shows through")
    mid, half = ((foot[0] + foot[1]) * 0.5, max((foot[1] - foot[0]) * 0.5, girth * 0.5)) if foot else (0.0, girth * 0.5)
    bank = min(0.12 + 0.3 * half, 0.9) * much ** 0.5
    reach = max(reach, abs(mid) + half * 2.2)

    def heap(x):
        x = np.asarray(x)
        u = np.abs(x) / reach
        return ((0.08 + girth * 0.4) * much ** 0.5 * np.clip(1.0 - u, 0.0, 1.0) ** 2.4 + 0.03 * np.clip(1.0 - u, 0.0, 1.0) ** 0.7
                + bank * np.exp(-((x - mid) / (half * 1.25)) ** 4)   # banked up against the trunk, all across its foot
                + girth * 0.2 * np.exp(-((x - mid) / max(girth, 0.1)) ** 2))

    # the heap's body, so no ground shows through it, a little wobbly along its top; leaves cover it
    xs = np.linspace(-reach, reach, 61)
    lumpy = heap(xs) * (1.0 + 0.15 * np.sin(xs * rng.uniform(5.0, 9.0) + rng.uniform(0.0, 6.3)))
    plant.polygon(0.04, np.concatenate([np.stack([xs, lumpy * 0.92], axis=1), np.stack([xs[::-1], np.full(61, -0.02)], axis=1)]), (112, 78, 48))

    count = int(much * 900 * reach + 2500 * bank * half)
    for _ in range(count):
        # most near the trunk, thinning gradually, a few strays out past the reach
        if rng.uniform() < 0.3:   # against the trunk, across its foot
            x = mid + rng.normal(0.0, half * 0.8)
        else:
            u = rng.uniform(0.0, 1.0) ** 1.8 * (1.25 if rng.uniform() < 0.15 else 1.0)
            x = rng.choice([-1.0, 1.0]) * u * reach
        z = rng.uniform(0.05, 0.5)   # in front of the trunk's foot, under the roots and the low boughs
        top = float(heap(x))
        y = top * (1.02 - 0.97 * rng.uniform() ** 2.5)   # the heap's face as well as its top is leaves
        size = rng.uniform(0.035, 0.075) * (1.6 if rng.uniform() < 0.1 else 1.0)
        pick = rng.uniform()
        colour = np.array(fresh[rng.integers(len(fresh))] if pick < 0.08 else browns[rng.integers(len(browns))], np.float64)
        colour *= rng.uniform(0.75, 1.15) * (0.8 + 0.3 * (y / max(top, 1e-3)))   # deeper ones in the shade
        plant.disc(z, (x, y), size, np.clip(colour, 0, 255), sides=7, squash=rng.uniform(0.22, 0.5), turn=rng.normal(0.0, 0.25))
    for _ in range(int(much * 26 * reach)):   # twigs and a few fallen branches lying in it
        u = rng.uniform(0.0, 1.0) ** 1.4
        x = rng.choice([-1.0, 1.0]) * u * reach
        long = rng.uniform(0.15, 0.5) * (2.5 if rng.uniform() < 0.12 else 1.0)
        tilt = rng.normal(0.0, 0.12)
        y = float(heap(x)) * rng.uniform(0.6, 1.0)
        points = [(x - long * 0.5 * np.cos(tilt), y - long * 0.5 * np.sin(tilt)), (x, y + rng.normal(0.0, 0.01)), (x + long * 0.5 * np.cos(tilt), y + long * 0.5 * np.sin(tilt))]
        grey = np.array((92, 78, 64), np.float64) * rng.uniform(0.7, 1.25)
        plant.line(rng.uniform(0.05, 0.52), points, rng.uniform(0.008, 0.02) * (2.0 if long > 0.6 else 1.0), grey)
    return heap   # the heap's height along it, for roots laid over it


def surface_roots(plant: Plant, rng, girth: float, reach: float, colours, mossy: float = 0.0, heap=None) -> None:
    """Roots running out over the ground from the trunk's foot as low snaking ridges (Jim, 2026-12-11, with a photo of
    mossy beech roots across leaf litter: "trees like this have roots that spread like this along the ground").
    Muse's reviewed research (2026-12-11-surface-roots): beech, spruce, larch and gum roots show as ridges 5 to 30 cm
    high reaching 2 to 6 m from the trunk. Seen side on, one running across the view is a long tapering ridge, one
    running toward the eye a short hump in front of the trunk. `mossy` is the share with moss along their tops."""
    dark, mid, light = (np.array(c, np.float64) for c in colours)
    moss = np.array((86, 112, 48), np.float64)
    for _ in range(int(rng.integers(5, 10))):
        side = rng.choice([-1.0, 1.0])
        across = abs(np.cos(rng.uniform(0.0, np.pi)))   # how much of its run shows side on
        length = reach * rng.uniform(0.35, 1.0) * max(across, 0.18)
        thick = min(girth * rng.uniform(0.16, 0.3), 0.32)
        z = 0.55 + rng.uniform(0.0, 0.08)   # over the fallen leaves, under the low boughs in front
        t = np.linspace(0.0, 1.0, 24)
        x = side * (girth * 0.3 + length * t)
        wiggle = rng.uniform(0.0, 6.3)
        high = thick * (1.0 - t) ** 1.2 * (1.0 + 0.25 * np.sin(t * rng.uniform(6.0, 14.0) + wiggle)) + 0.015
        high += girth * 0.28 * np.clip(1.0 - t * 2.5, 0.0, 1.0) ** 1.6   # it flares up into the trunk
        base = heap(x) * 0.85 if heap is not None else np.zeros_like(t)   # it runs over the fallen leaves
        high = high + base
        under = base - 0.02 - 0.3 * thick
        shade = rng.uniform(0.85, 1.1)
        plant.polygon(z, np.concatenate([np.stack([x, high], axis=1), np.stack([x[::-1], under[::-1]], axis=1)]), np.clip(mid * shade, 0, 255))
        plant.line(z + 1e-4, np.stack([x, high * 0.92], axis=1)[:-2], max(thick * 0.25, 0.012), np.clip(light * shade, 0, 255))   # its lit top
        plant.line(z + 5e-5, np.stack([x, high * 0.25], axis=1)[:-2], max(thick * 0.3, 0.012), np.clip(dark * shade, 0, 255))   # the shade at its foot
        if rng.uniform() < mossy:
            plant.line(z + 2e-4, np.stack([x, high * 0.97], axis=1)[1:-3], max(thick * 0.4, 0.015), np.clip(moss * rng.uniform(0.8, 1.2), 0, 255))
