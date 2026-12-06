"""Grasses, hummocks, reeds and low ground plants: anything made of blades or stems rising from the ground.
Everything is in metres; see paint.py for how shapes become a sprite."""
import numpy as np

from paint import Plant
from wood import SKY, SUN


def blade(plant: Plant, z: float, foot, lean: float, long: float, droop: float, wide: float, low_colour, high_colour, pieces: int = 4) -> np.ndarray:
    """One grass blade from `foot`, leaning `lean` radians from upright (to the right when positive), bending
    over further toward its tip. Dark at the foot, light at the tip. Returns where the tip is."""
    t = np.linspace(0.0, 1.0, pieces + 1)
    angle = lean + droop * t ** 1.6 * np.sign(lean if lean != 0.0 else 1.0)
    steps = np.stack([np.sin(angle), np.cos(angle)], axis=1) * (long / pieces)
    spine = np.asarray(foot, np.float64) + np.concatenate([[[0.0, 0.0]], np.cumsum(steps[:-1], axis=0)])
    across = np.stack([np.cos(angle), -np.sin(angle)], axis=1)
    half = (wide * 0.5 * (1.0 - t ** 1.5 * 0.92))[:, None]
    left, right = spine - across * half, spine + across * half
    low_colour, high_colour = np.asarray(low_colour, np.float64), np.asarray(high_colour, np.float64)
    for n in range(pieces):
        colour = low_colour + (high_colour - low_colour) * ((n + 0.5) / pieces) ** 0.8
        plant.polygon(z, [left[n], left[n + 1], right[n + 1], right[n]], colour)
    return spine[-1]


def tussock(rng: np.random.Generator, spec: dict) -> Plant:
    """A clump of grass: blades rising from a patch of ground and fanning out."""
    plant = Plant()
    add_tussock(plant, rng, spec)
    return plant


def add_tussock(plant: Plant, rng: np.random.Generator, spec: dict, at=(0.0, 0.0)) -> None:
    height = spec["height"] * rng.uniform(0.8, 1.15)
    foot = spec.get("foot", 0.12) * height * rng.uniform(0.8, 1.25)   # how wide the base is
    splay = spec.get("splay", 0.55)                                    # how far the outer blades lean (radians)
    count = spec.get("blades", 220)
    dark, mid, bright = (np.array(colour, np.float64) for colour in spec["colours"])
    dry = np.array(spec.get("dry", (190, 170, 110)), np.float64)
    dry_share = spec.get("dry_share", 0.25)
    for _ in range(count):
        r = np.sqrt(rng.uniform(0.0, 1.0))
        angle = rng.uniform(0.0, 2.0 * np.pi)
        x, z = np.cos(angle) * r * foot, np.sin(angle) * r * foot * 0.6
        lean = (x / foot) * splay + rng.normal(0.0, spec.get("ruffle", 0.2))
        long = height * rng.uniform(0.45, 1.0) * (1.0 - 0.25 * r)
        if r > 0.6 and rng.uniform() < 0.25:  # round the outside, old blades lie almost flat
            lean = np.sign(x if x != 0.0 else 1.0) * rng.uniform(1.0, 1.5)
            long *= 0.55
        # the clump's foot is a round patch of ground seen from a little above: its near blades start lower
        # in the picture than its far ones, so it has no straight cut along the ground
        foot_y = -0.3 * z + rng.normal(0.0, 0.012) * height
        lit = np.clip(0.55 + 0.3 * (-x / foot) * (-np.sign(SUN[0])) + 0.25 * z / foot + rng.normal(0.0, 0.12), 0.0, 1.0)
        tip = dry if rng.uniform() < dry_share else bright
        low = dark * (0.75 + 0.35 * lit)
        high = (mid + (tip - mid) * lit) * rng.normal(1.0, 0.06)
        end = blade(plant, z + at[1], (x + at[0], foot_y), lean, long, spec.get("droop", 0.5) * rng.uniform(0.3, 1.4), spec.get("wide", 0.012) * rng.uniform(0.7, 1.3), low, high)
        head = spec.get("heads")  # [share of blades, colour, length, width]: seed heads
        if head and rng.uniform() < head[0] and long > 0.7 * height:
            heading = lean * 1.4
            run = head[2] * rng.uniform(0.6, 1.2)
            middle = end + np.array([np.sin(heading), np.cos(heading)]) * run * 0.4
            plant.disc(z + at[1] + 1e-4, middle, head[3] * 0.5, np.array(head[1]) * rng.normal(1.0, 0.07) * (0.8 + 0.3 * lit), sides=8, squash=max(run / head[3], 1.0), turn=-heading)


def hummock(rng: np.random.Generator, spec: dict) -> Plant:
    """A spinifex hummock: a dome of stiff needle leaves pointing out all over; old ones die out in the
    middle and become a ring. Seed stalks stand above it."""
    plant = Plant()
    add_hummock(plant, rng, spec)
    return plant


def add_hummock(plant: Plant, rng: np.random.Generator, spec: dict, at=(0.0, 0.0)) -> None:
    high = spec["height"] * rng.uniform(0.8, 1.2)
    half = spec.get("wide", 1.4) * high * rng.uniform(0.85, 1.2)   # half its width
    deep = half * 0.8
    ring = spec.get("ring", 0.0)  # share of the middle that has died out
    dark, mid, bright = (np.array(colour, np.float64) for colour in spec["colours"])
    dry = np.array(spec.get("dry", (196, 178, 120)), np.float64)
    lumps = [(rng.uniform(-0.5, 0.5) * half, rng.uniform(-0.5, 0.5) * deep, rng.uniform(0.55, 1.0)) for _ in range(spec.get("lumps", 5))]
    made = 0
    while made < spec.get("needles", 1500):
        lump = lumps[rng.integers(len(lumps))]
        way = rng.normal(0.0, 1.0, 3)
        way[1] = abs(way[1]) * 0.9 + 0.05
        way /= np.linalg.norm(way)
        size = lump[2]
        place = np.array([lump[0], 0.0, lump[1]]) + way * np.array([half * 0.55, high, deep * 0.55]) * size * rng.uniform(0.75, 1.0)
        if ring > 0.0 and np.hypot(place[0] / half, place[2] / deep) < ring * rng.uniform(0.6, 1.0):
            continue
        made += 1
        lit = np.clip(0.5 + 0.5 * (way @ SUN) + rng.normal(0.0, 0.1), 0.0, 1.0) * np.clip(0.35 + place[1] / high, 0.0, 1.0)
        colour = dark + (mid - dark) * min(lit * 2.0, 1.0) + (bright - mid) * max(lit * 2.0 - 1.0, 0.0)
        if rng.uniform() < spec.get("dry_share", 0.3):
            colour = dry * (0.55 + 0.5 * lit)
        back = np.clip(-place[2] / deep, 0.0, 1.0) * 0.2
        colour = colour * (1.0 - back) + SKY * 0.5 * back
        needle = spec.get("needle", 0.22) * rng.uniform(0.6, 1.2)
        flat = np.array([way[0], way[1]]) + rng.normal(0.0, 0.25, 2)
        flat /= max(np.linalg.norm(flat), 1e-6)
        start = place[:2] + np.array([at[0], 0.0])
        plant.line(place[2] + at[1], [start, start + flat * needle], spec.get("needle_wide", 0.012), colour)
    stalks = spec.get("stalks")  # [how many, how far above, colour]
    if stalks:
        for _ in range(rng.poisson(stalks[0])):
            lump = lumps[rng.integers(len(lumps))]
            foot = np.array([lump[0] + rng.normal(0.0, half * 0.25), high * 0.6 * lump[2]])
            lean = rng.normal(0.0, 0.25)
            top = foot + np.array([np.sin(lean), np.cos(lean)]) * stalks[1] * rng.uniform(0.6, 1.1)
            z = lump[1] + rng.normal(0.0, deep * 0.2) + at[1]
            colour = np.array(stalks[2]) * rng.normal(1.0, 0.06)
            plant.line(z, [foot + np.array([at[0], 0.0]), top + np.array([at[0], 0.0])], 0.008, colour * 0.9)
            plant.line(z + 1e-4, [top + np.array([at[0], 0.0]), top + np.array([at[0] + np.sin(lean * 2.0) * 0.16, np.cos(lean * 2.0) * 0.16])], 0.022, colour)


def stems(rng: np.random.Generator, spec: dict) -> Plant:
    """Upright stems with leaves or segments up them: reeds, cane grass, samphire, bracken, low herbs.
    Each stem is a blade; side leaves and flower heads are set along it."""
    plant = Plant()
    height = spec["height"]
    spread = spec.get("spread", 0.5) * height
    dark, mid, bright = (np.array(colour, np.float64) for colour in spec["colours"])
    for _ in range(spec.get("stems", 40)):
        x = rng.normal(0.0, spread * 0.5)
        z = rng.normal(0.0, spread * 0.3)
        lean = rng.normal(0.0, spec.get("lean", 0.15)) + (x / max(spread, 1e-6)) * spec.get("splay", 0.2)
        long = height * rng.uniform(0.55, 1.05)
        lit = np.clip(0.55 + 0.25 * z / max(spread, 1e-6) + rng.normal(0.0, 0.12), 0.0, 1.0)
        low = dark * (0.8 + 0.3 * lit)
        high = (mid + (bright - mid) * lit) * rng.normal(1.0, 0.06)
        tip = blade(plant, z, (x, -0.3 * z + rng.normal(0.0, 0.01) * height), lean, long, spec.get("droop", 0.25) * rng.uniform(0.3, 1.3), spec.get("wide", 0.02) * rng.uniform(0.8, 1.2), low, high)
        side = spec.get("side")  # [how many up a stem, length, width, colour or None, angle from the stem]
        if side:
            for k in range(side[0]):
                t = rng.uniform(0.25, 0.98)
                way = lean + side[4] * (1 if rng.uniform() < 0.5 else -1) + rng.normal(0.0, 0.2)
                foot = np.array([x + np.sin(lean) * long * t, np.cos(lean) * long * t])
                colour = (np.array(side[3], np.float64) if side[3] else high) * rng.normal(1.0, 0.08) * (0.7 + 0.4 * lit)
                blade(plant, z + 1e-4 * k, foot, way, side[1] * rng.uniform(0.6, 1.1) * (1.15 - t), 0.5, side[2], colour * 0.8, colour, pieces=2)
        top = spec.get("top")  # [share of stems, colour, length, width]: a flower or seed head on the tip
        if top and rng.uniform() < top[0]:
            heading = lean * 1.3
            long = top[2] * rng.uniform(0.7, 1.1)
            centre = tip + np.array([np.sin(heading), np.cos(heading)]) * long * 0.4
            colour = np.array(top[1]) * rng.normal(1.0, 0.07) * (0.75 + 0.35 * lit)
            plant.disc(z + 2e-4, centre, top[3] * 0.5, colour, sides=9, squash=max(long / top[3], 0.4), turn=-heading)
            if top[3] > long:  # a daisy: a darker eye in the middle
                plant.disc(z + 3e-4, centre, top[3] * 0.16, colour * 0.72, sides=6, squash=max(long / top[3], 0.4), turn=-heading)
            else:  # a spike or a fluffy head: lighter up its sunny side
                plant.disc(z + 3e-4, centre + np.array([-0.12 * top[3], 0.08 * long]), top[3] * 0.3, np.minimum(colour * 1.18 + 10.0, 255.0), sides=7, squash=max(long / top[3], 0.4) * 0.8, turn=-heading)
    return plant
