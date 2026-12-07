"""The low plants of North America: prairie and marsh grasses, the tundra's mats, tussocks and dwarf shrubs, forest understorey, wildflowers and crops.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). PAINTERS names any painter of this module's own that the shared ones do not cover:
name -> {"grow": function(rng, spec) giving something with paint(wide, high), "sway": how far its top leans in
a breeze as a share of its height, "lies": True for a thing that lies on the ground and takes its slope}.

Every kind here has `looks`: one set of changes to its settings for each picture, taken in turn by the
picture's number, so a kind's pictures differ in size, age and season and not only by chance. (They are not
called `forms`: the scatter keeps two pictures of one form apart, and a prairie in autumn is copper from
end to end.) Sizes are real, in metres."""
import numpy as np

import wood
from paint import Plant
from wood import SKY, SUN


# ---- small tools ----

def _merged(base: dict, changes: dict) -> dict:
    out = dict(base)
    for key, value in changes.items():
        out[key] = _merged(out[key], value) if isinstance(value, dict) and isinstance(out.get(key), dict) else value
    return out


def _look(spec: dict) -> dict:
    """The kind's settings as this picture has them."""
    looks = spec.get("looks")
    if not looks:
        return spec
    return _merged(spec, looks[spec.get("number", 0) % len(looks)])


def _tones(colours, lit: float) -> np.ndarray:
    dark, mid, bright = (np.array(colour, np.float64) for colour in colours)
    lit = float(np.clip(lit, 0.0, 1.0))
    return dark + (mid - dark) * (lit / 0.5) if lit < 0.5 else mid + (bright - mid) * ((lit - 0.5) / 0.5)


def _far(colour, back: float) -> np.ndarray:
    """A colour as it is on the far side of a plant: a little dimmer and bluer."""
    back = float(np.clip(back, 0.0, 1.0)) * 0.22
    return np.asarray(colour, np.float64) * (1.0 - back) + SKY * 0.5 * back


_OUTLINES = {
    "blade": lambda t: 1.0 - t ** 1.5 * 0.92,                              # widest at the foot, a long point
    "strap": lambda t: 1.0 - t ** 5 * 0.9,                                 # as wide all the way, a short point
    "lance": lambda t: np.maximum(np.sin(np.pi * t ** 0.75) ** 0.8, 0.1),  # widest below the middle, narrow at both ends
    "oval": lambda t: np.maximum(np.sin(np.pi * t) ** 0.55, 0.12),
    "stem": lambda t: 1.0 - t * 0.55,
}


def _ribbon(plant: Plant, z: float, foot, lean: float, long: float, bend: float, wide: float, low, high, pieces: int = 5,
            outline: str = "blade", power: float = 1.6, rib=None):
    """A blade, leaf or stem from `foot`, leaning `lean` radians from upright (to the right when positive)
    and turning `bend` radians further by its tip. Dark at the foot, light at the tip; `rib` is the colour
    of a pale midrib. Gives back the points of its middle line and its heading at each."""
    t = np.linspace(0.0, 1.0, pieces + 1)
    angle = lean + bend * t ** power
    steps = np.stack([np.sin(angle), np.cos(angle)], axis=1) * (long / pieces)
    spine = np.asarray(foot, np.float64) + np.concatenate([[[0.0, 0.0]], np.cumsum(steps[:-1], axis=0)])
    across = np.stack([np.cos(angle), -np.sin(angle)], axis=1)
    half = (wide * 0.5 * _OUTLINES[outline](t))[:, None]
    left, right = spine - across * half, spine + across * half
    low, high = np.asarray(low, np.float64), np.asarray(high, np.float64)
    for n in range(pieces):
        colour = low + (high - low) * ((n + 0.5) / pieces) ** 0.8
        plant.polygon(z, [left[n], left[n + 1], right[n + 1], right[n]], colour)
    if rib is not None:
        plant.line(z + 2e-5, spine[:-1], max(wide * 0.16, 0.003), rib)
    return spine, angle


def _along(spine: np.ndarray, angle: np.ndarray, t: float):
    """The place and heading a share `t` of the way along a ribbon."""
    at = t * (len(spine) - 1)
    n = min(int(at), len(spine) - 2)
    return spine[n] + (spine[n + 1] - spine[n]) * (at - n), float(angle[n] + (angle[n + 1] - angle[n]) * (at - n))


def _way(heading: float) -> np.ndarray:
    return np.array([np.sin(heading), np.cos(heading)])


# ---- seed heads ----

def _head(plant: Plant, rng, z: float, spine, angle, head: dict, lit: float) -> None:
    """A grass's seed head on the culm whose middle line is `spine`."""
    kind = head["kind"]
    tip, heading = spine[-1], float(angle[-1])
    colour = np.array(head["colour"], np.float64) * rng.normal(1.0, 0.07) * (0.78 + 0.32 * lit)
    long = head.get("long", 0.08) * rng.uniform(0.7, 1.15)
    wide = head.get("wide", 0.007)
    pale = np.minimum(colour * 1.25 + 14.0, 255.0)
    if kind == "turkey":  # big bluestem: two to six fingers from one point, most often three
        fingers = int(rng.choice([2, 3, 3, 3, 4, 5]))
        for n in range(fingers):
            way = heading + (n / max(fingers - 1, 1) - 0.5) * rng.uniform(0.55, 0.95) + rng.normal(0.0, 0.07)
            _ribbon(plant, z, tip, way, long * rng.uniform(0.75, 1.1), rng.normal(0.0, 0.25), wide, colour * 0.9, pale if n == 0 else colour, pieces=3, outline="lance")
    elif kind == "fluff":  # little bluestem: white tufts down the upper stem, each on a short side stalk
        for n in range(head.get("count", 7)):
            at, here = _along(spine, angle, rng.uniform(0.5, 1.0))
            way = here + rng.choice([-1.0, 1.0]) * rng.uniform(0.25, 0.6)
            end = at + _way(way) * long * rng.uniform(0.6, 1.1)
            plant.line(z, [at, end], wide * 0.5, colour * 0.7)
            for k in range(2):
                plant.disc(z + 1e-5, at + (end - at) * rng.uniform(0.5, 1.0) + rng.normal(0.0, wide * 0.3, 2), wide * rng.uniform(0.55, 0.95), np.array(head["fluff"]) * rng.uniform(0.84, 1.0) * (0.8 + 0.2 * lit), sides=6, squash=1.8, turn=-way)
    elif kind == "eyelash":  # blue grama: one to three combs held out sideways, the teeth all on one side
        for n in range(int(rng.choice([1, 2, 2, 3]))):
            at, here = _along(spine, angle, 1.0 - 0.16 * n)
            side = rng.choice([-1.0, 1.0])
            way = here + side * rng.uniform(0.9, 1.5)
            curve = side * rng.uniform(0.2, 0.9) * head.get("curl", 1.0)
            comb, comb_angle = _ribbon(plant, z + 1e-5, at, way, long * rng.uniform(0.8, 1.1), curve, wide * 0.45, colour * 0.75, colour * 0.75, pieces=4, outline="stem")
            down = np.stack([np.cos(comb_angle), -np.sin(comb_angle)], axis=1) * (1.0 if comb_angle[0] > 0 else -1.0)
            fringe = comb + down * wide * 1.6 * np.array([0.5, 1.0, 1.0, 0.9, 0.5])[:, None]
            plant.polygon(z, np.concatenate([comb, fringe[::-1]]), pale if lit > 0.5 else colour)
    elif kind == "spike":  # wheatgrass and its like: a slender spike carrying on up the culm, awns standing off it
        ear, ear_angle = _ribbon(plant, z, tip, heading, long, rng.normal(0.0, 0.2), wide, colour * 0.9, pale, pieces=4, outline="lance")
        for n in range(head.get("awns", 0)):
            at, here = _along(ear, ear_angle, rng.uniform(0.1, 0.95))
            way = here + rng.choice([-1.0, 1.0]) * rng.uniform(0.5, 1.1)
            plant.line(z, [at, at + _way(way) * long * rng.uniform(0.12, 0.25)], 0.0025, pale)
    elif kind == "panicle":  # fescue, needlegrass, orchard grass: an open head of side branches with spikelets on their ends
        axis, axis_angle = _ribbon(plant, z, tip, heading, long, rng.normal(0.0, 0.35), wide * 0.35, colour * 0.8, colour, pieces=4, outline="stem")
        for n in range(head.get("branches", 6)):
            t = rng.uniform(0.0, 0.95)
            at, here = _along(axis, axis_angle, t)
            way = here + rng.choice([-1.0, 1.0]) * rng.uniform(0.3, 0.9) * head.get("open", 1.0)
            reach = long * (0.5 - 0.35 * t) * rng.uniform(0.6, 1.1)
            end = at + _way(way) * reach
            plant.line(z, [at, end], wide * 0.25, colour * 0.85)
            for k in range(head.get("spikelets", 2)):
                plant.disc(z + 1e-5, at + (end - at) * rng.uniform(0.5, 1.0), wide * rng.uniform(0.5, 0.8), pale if rng.uniform() < lit else colour, sides=6, squash=1.7, turn=-way)
    elif kind == "cord":  # cordgrass: a narrow head of spikes pressed close against its stalk
        for n in range(head.get("branches", 7)):
            at, here = _along(spine, angle, 1.0 - rng.uniform(0.0, 0.2))
            way = here + rng.normal(0.0, 0.12)
            _ribbon(plant, z, at, way, long * rng.uniform(0.5, 1.0), rng.normal(0.0, 0.1), wide, colour * 0.85, pale, pieces=2, outline="lance")
    elif kind == "saw":  # sawgrass: tiers of rusty spikelet clusters nodding from the upper stalk
        for n in range(head.get("tiers", 5)):
            t = 1.0 - 0.42 * n / head.get("tiers", 5) - rng.uniform(0.0, 0.04)
            at, here = _along(spine, angle, t)
            for k in range(rng.integers(2, 5)):
                way = here + rng.choice([-1.0, 1.0]) * rng.uniform(0.3, 1.0)
                branch, branch_angle = _ribbon(plant, z, at, way, long * rng.uniform(0.5, 1.1) * (0.6 + 0.6 * (1.0 - t) / 0.42), np.sign(way) * rng.uniform(0.5, 1.3), wide * 0.25, colour * 0.8, colour, pieces=3, outline="stem")
                for j in range(6):
                    place, _ = _along(branch, branch_angle, rng.uniform(0.35, 1.0))
                    plant.disc(z + 1e-5, place + rng.normal(0.0, wide * 0.6, 2), wide * rng.uniform(0.55, 1.0), (pale if rng.uniform() < 0.3 * lit else colour) * rng.uniform(0.85, 1.05), sides=6)
    elif kind == "sausage":  # cattail: the brown seed head, and the thin spike of spent flowers standing on it
        body = tip + _way(heading) * long * 0.5
        dark = np.array(head["colour"], np.float64) * 0.62
        plant.line(z, [tip - _way(heading) * 0.02, tip + _way(heading) * (long + head.get("spike", 0.12) * rng.uniform(0.6, 1.2))], wide * 0.22, np.array(head.get("spike_colour", (196, 176, 120))) * (0.8 + 0.2 * lit))
        plant.disc(z + 1e-5, body, wide * 0.5, dark, sides=12, squash=long / wide, turn=-heading)
        sun = np.array([np.cos(heading), -np.sin(heading)]) * (-1.0 if np.cos(heading) > 0 else 1.0)
        plant.disc(z + 2e-5, body + sun * wide * 0.1, wide * 0.36, colour, sides=10, squash=long / wide * 1.15, turn=-heading)
        plant.disc(z + 3e-5, body + sun * wide * 0.2, wide * 0.14, pale, sides=8, squash=long / wide * 2.2, turn=-heading)
    elif kind == "cotton":  # cottongrass: one white tuft to a stalk, a little ragged, shaded underneath
        size = wide * rng.uniform(0.75, 1.2)
        white = np.array(head["colour"], np.float64)
        for k in range(5):
            off = rng.normal(0.0, size * 0.35, 2) + np.array([0.0, size * 0.2])
            plant.disc(z + 1e-5 * k, tip + off, size * rng.uniform(0.5, 0.8), white * (0.8 + 0.2 * np.clip(0.5 + off[1] / size - off[0] / size * 0.5, 0.0, 1.0)), sides=7, squash=rng.uniform(0.7, 1.0), turn=rng.uniform(0.0, 3.0))
    else:  # "club": timothy, foxtail, plantain: a tight cylinder
        body = tip + _way(heading) * long * 0.45
        plant.disc(z + 1e-5, body, wide * 0.5, colour, sides=9, squash=long / wide, turn=-heading)
        plant.disc(z + 2e-5, body + np.array([-0.12 * wide, 0.05 * long]), wide * 0.26, pale, sides=7, squash=long / wide * 0.9, turn=-heading)


# ---- grasses ----

def _tuft(plant: Plant, rng, s: dict, at=(0.0, 0.0), size: float = 1.0, shade: float = 0.0) -> None:
    """One bunch of grass standing at `at` (x, z): leaf blades fanning from a round foot, and the taller
    flowering stems (culms) with their leaves and seed heads. `foot` is the foot's radius in metres."""
    height = s["height"] * size * rng.uniform(0.85, 1.12)
    foot = max(s.get("foot", 0.1) * size * rng.uniform(0.85, 1.2), 1e-3)
    splay = s.get("splay", 0.55)
    dark, mid, bright = (np.array(colour, np.float64) for colour in s["colours"])
    dry = np.array(s.get("dry", (196, 176, 120)), np.float64)
    dry_share = s.get("dry_share", 0.25)
    curl = s.get("curl", 0.0)
    dim = 1.0 - 0.4 * shade
    mound = s.get("mound")
    if mound:
        _mop(plant, rng, s, at, height, foot, dim)
    for _ in range(0 if mound else int(round(s.get("blades", 200) * (0.5 + 0.5 * size)))):
        r = np.sqrt(rng.uniform(0.0, 1.0))
        around = rng.uniform(0.0, 2.0 * np.pi)
        x, z = np.cos(around) * r * foot, np.sin(around) * r * foot * 0.6
        lean = (x / foot) * splay + rng.normal(0.0, s.get("ruffle", 0.2))
        long = height * rng.uniform(s.get("least", 0.45), 1.0) * (1.0 - 0.25 * r)
        if r > 0.6 and rng.uniform() < s.get("flat", 0.25):  # round the outside, old blades lie almost flat
            lean = np.sign(x if x != 0.0 else 1.0) * rng.uniform(1.0, 1.5)
            long *= 0.55
        foot_y = -0.3 * (z + at[1]) + rng.normal(0.0, 0.012) * height
        lit = np.clip(0.55 - 0.3 * x / foot + 0.25 * z / foot + rng.normal(0.0, 0.12), 0.0, 1.0)
        tip = dry if rng.uniform() < dry_share else bright
        low = _far(dark * (0.75 + 0.35 * lit) * dim, -z / foot)
        high = _far((mid + (tip - mid) * lit) * rng.normal(1.0, 0.06) * dim, -z / foot)
        droop = s.get("droop", 0.5) * rng.uniform(0.3, 1.4) * np.sign(lean if lean != 0.0 else 1.0)
        if curl:
            droop = rng.normal(0.0, curl) + np.sign(lean) * curl * 0.5
        power = s.get("power", 1.6)
        if rng.uniform() < s.get("broken", 0.0):  # a leaf bent over on itself near its top
            droop, power = rng.choice([-1.0, 1.0]) * rng.uniform(1.6, 2.7), rng.uniform(4.0, 9.0)
        _ribbon(plant, z + at[1], (x + at[0], foot_y), lean, long, droop, s.get("wide", 0.012) * rng.uniform(0.7, 1.3), low, high,
                pieces=7 if curl else s.get("pieces", 6), outline=s.get("outline", "blade"), power=power, rib=None if "rib" not in s else np.array(s["rib"]) * (0.7 + 0.3 * lit) * dim)
    thatch = s.get("thatch")  # [how many, colour]: last year's dead leaves, short and grey, at the foot
    if thatch:
        for _ in range(int(thatch[0] * size)):
            x, z = rng.normal(0.0, foot * 0.6), rng.normal(0.0, foot * 0.35)
            lean = (x / foot) * splay * 1.5 + rng.normal(0.0, 0.5)
            colour = np.array(thatch[1], np.float64) * rng.uniform(0.75, 1.1) * dim
            _ribbon(plant, z + at[1], (x + at[0], -0.3 * (z + at[1])), lean, height * rng.uniform(0.2, 0.6), np.sign(lean) * rng.uniform(0.3, 1.6), s.get("wide", 0.012), colour * 0.7, colour, pieces=3)
    culms = s.get("culms") or []
    for culm in ([culms] if isinstance(culms, dict) else culms):
        count = culm["count"] * (0.4 + 0.6 * size)
        for _ in range(int(count) + int(rng.uniform() < count % 1.0)):
            r = np.sqrt(rng.uniform(0.0, 1.0)) * 0.85
            around = rng.uniform(0.0, 2.0 * np.pi)
            x, z = np.cos(around) * r * foot, np.sin(around) * r * foot * 0.6
            lean = (x / foot) * culm.get("splay", splay * 0.6) + rng.normal(0.0, culm.get("lean", 0.1))
            long = culm["height"] * size * rng.uniform(culm.get("least", 0.7), 1.05)
            lit = np.clip(0.6 - 0.25 * x / foot + 0.25 * z / foot + rng.normal(0.0, 0.1), 0.0, 1.0)
            low = _far(np.array(culm["colours"][0], np.float64) * (0.8 + 0.25 * lit) * dim, -z / foot)
            high = _far(np.array(culm["colours"][1], np.float64) * rng.normal(1.0, 0.05) * (0.8 + 0.25 * lit) * dim, -z / foot)
            bend = rng.normal(0.0, culm.get("bend", 0.15)) + np.sign(lean) * culm.get("nod", 0.0) * rng.uniform(0.4, 1.2)
            here = z + at[1] + 1e-4
            up = height * mound[0] * np.sqrt(max(1.0 - r * r, 0.0)) * 0.8 if mound else 0.0  # from the crown of a tussock's heap
            spine, angle = _ribbon(plant, here, (x + at[0], up - 0.3 * (z + at[1])), lean, long, bend, culm.get("wide", 0.006), low, high, pieces=6, outline="stem", power=culm.get("power", 2.0))
            leaves = culm.get("leaves")  # [how many, length, width, angle from the culm, droop, highest share of the culm]
            if leaves:
                side = rng.choice([-1.0, 1.0])
                for k in range(leaves[0]):
                    t = (k + rng.uniform(0.2, 0.8)) / leaves[0] * leaves[5]
                    place, heading = _along(spine, angle, t)
                    side = -side
                    seen = rng.uniform(0.45, 1.0)  # a leaf pointing at the eye looks short
                    tone = _far((mid + ((dry if rng.uniform() < dry_share else bright) - mid) * lit) * rng.normal(1.0, 0.06) * dim, -z / foot)
                    _ribbon(plant, here + 1e-5 * (k + 1), place, heading + side * leaves[3] * rng.uniform(0.7, 1.3), leaves[1] * size * seen * rng.uniform(0.7, 1.1) * (1.0 - 0.35 * t),
                            side * leaves[4] * rng.uniform(0.4, 1.4), leaves[2], _far(dark * (0.8 + 0.3 * lit) * dim, -z / foot), tone, pieces=4, outline=culm.get("leaf_outline", "blade"), power=culm.get("leaf_power", 1.6))
            head = culm.get("head")
            if head and rng.uniform() < head.get("share", 1.0):
                _head(plant, rng, here + 2e-4, spine, angle, head, lit)


def _mop(plant: Plant, rng, s: dict, at, height: float, foot: float, dim: float) -> None:
    """A tussock sedge: a firm round heap of old leaf bases (`mound`: its height as a share of the whole, and
    its colours), wiry leaves standing out of it all over and falling away down its sides. The crown is this
    year's green; the skirt is years of straw."""
    share, colours = s["mound"]
    core = height * share
    dark, mid, bright = (np.array(colour, np.float64) for colour in s["colours"])
    dry = np.array(s.get("dry", (196, 176, 120)), np.float64)
    plant.disc(at[1] - foot * 0.3, (at[0], core * 0.52 - 0.3 * at[1]), foot * 0.8, _tones(colours, 0.25) * dim, sides=18, squash=core * 0.5 / (foot * 0.8))
    for _ in range(s.get("blades", 600)):
        way = rng.normal(0.0, 1.0, 3)
        way[1] = abs(way[1]) * 1.1 + 0.05
        if rng.uniform() < 0.75:
            way[2] = abs(way[2])
        way /= np.linalg.norm(way)
        start = np.array([way[0] * foot * 0.8, way[1] * core * rng.uniform(0.75, 1.0)])
        z = way[2] * foot * 0.5
        lean = np.arctan2(way[0], way[1] * 1.3) + rng.normal(0.0, s.get("ruffle", 0.2))
        long = (height - core * 0.7) * rng.uniform(s.get("least", 0.5), 1.0) * (0.75 + 0.5 * way[1])
        side = np.sign(lean if lean != 0.0 else 1.0)
        droop = side * s.get("droop", 1.2) * rng.uniform(0.5, 1.3) * (1.2 - way[1])
        old = rng.uniform() < s.get("dry_share", 0.5) + 0.45 * (1.0 - way[1]) - 0.25 * way[1]
        lit = np.clip(0.3 + 0.45 * way[1] - 0.25 * way[0] + 0.2 * way[2] + rng.normal(0.0, 0.1), 0.0, 1.0)
        if old:
            low, high = _tones(colours, lit * 0.6), (dry * (0.62 + 0.42 * lit)) * rng.normal(1.0, 0.06)
        else:
            low, high = dark * (0.8 + 0.3 * lit), (mid + (bright - mid) * lit) * rng.normal(1.0, 0.06)
        back = -way[2]
        _ribbon(plant, z + at[1], start + np.array([at[0], -0.3 * (z + at[1])]), lean, long, droop, s.get("wide", 0.004) * rng.uniform(0.7, 1.3),
                _far(low * dim, back), _far(high * dim, back), pieces=5, power=s.get("power", 1.4))


def grass(rng: np.random.Generator, spec: dict) -> Plant:
    """A bunch of grass, a few bunches, or a stretch of sward: `tufts` [fewest, most] bunches are set along
    `across` metres either side of the middle and `deep` metres toward and away from the eye. Those near
    the ends are smaller, so a sward's picture has no square shoulders."""
    s = _look(spec)
    plant = Plant()
    fewest, most = s.get("tufts", (1, 1))
    count = int(rng.integers(fewest, most + 1))
    across, deep = s.get("across", 0.0), s.get("deep", 0.0)
    if count == 1:
        places = [(0.0, 0.0, 1.0)]
    else:
        xs = (np.arange(count) + rng.uniform(0.1, 0.9, count)) / count * 2.0 - 1.0  # spread evenly, then jostled
        places = [(x * across, rng.uniform(-deep, deep), (1.0 - s.get("ends", 0.45) * abs(x) ** 2.2) * rng.uniform(1.0 - s.get("vary", 0.2), 1.0)) for x in xs]
    for x, z, size in places:
        _tuft(plant, rng, s, (x, z), size, shade=np.clip(-z / max(deep, 1e-6), 0.0, 1.0) if deep else 0.0)
    herbs = s.get("herbs")
    if herbs:
        _herbs(plant, rng, herbs, across, deep)
    return plant


def _herbs(plant: Plant, rng, herbs: dict, across: float, deep: float) -> None:
    """What grows in among farm grass: clover in patches (three round leaflets to a leaf, white or pink globe
    heads just above them) and the odd yellow flower."""
    dark, mid, bright = (np.array(colour, np.float64) for colour in herbs["colours"])
    for _ in range(herbs.get("patches", 3)):
        middle = np.array([rng.uniform(-0.55, 0.55) * across, rng.uniform(0.0, 1.0) * deep])
        reach = herbs.get("patch", 0.12) * rng.uniform(0.7, 1.3)
        for _ in range(herbs.get("leaves", 40)):
            x, z = middle + rng.normal(0.0, 1.0, 2) * np.array([reach, reach * 0.4])
            high = herbs.get("height", 0.08) * rng.uniform(0.5, 1.2)
            foot = np.array([x + rng.normal(0.0, 0.02), -0.3 * z])
            top = np.array([x, -0.3 * z + high])
            lit = np.clip(0.6 + rng.normal(0.0, 0.2), 0.0, 1.0)
            plant.line(z, [foot, top], 0.003, mid * 0.8)
            size = herbs.get("leaf", 0.016) * rng.uniform(0.75, 1.2)
            turn = rng.uniform(0.0, 2.0 * np.pi)
            for k in range(3):
                way = turn + k * 2.0 * np.pi / 3.0
                plant.disc(z + 1e-5 * (k + 1), top + np.array([np.cos(way), np.sin(way) * 0.6]) * size * 0.75, size * 0.62, (mid + (bright - mid) * lit) * rng.normal(1.0, 0.06) * (0.9 + 0.1 * k), sides=7, squash=0.7)
        for _ in range(rng.poisson(herbs.get("heads", 4))):
            x, z = middle + rng.normal(0.0, 1.0, 2) * np.array([reach, reach * 0.4])
            high = herbs.get("height", 0.08) * rng.uniform(1.2, 2.0)
            top = np.array([x + rng.normal(0.0, 0.015), -0.3 * z + high])
            colour = np.array(herbs["flower"][rng.integers(len(herbs["flower"]))], np.float64) * rng.uniform(0.9, 1.0)
            size = herbs.get("head", 0.011) * rng.uniform(0.8, 1.2)
            plant.line(z, [(x, -0.3 * z), top], 0.003, mid * 0.9)
            plant.disc(z + 1e-4, top, size, colour * 0.84, sides=8)
            plant.disc(z + 2e-4, top + np.array([-0.2, 0.25]) * size, size * 0.6, colour, sides=7)
    for _ in range(rng.poisson(herbs.get("yellow", 0.0))):
        x, z = rng.uniform(-0.85, 0.85) * across, rng.uniform(-1.0, 1.0) * deep
        top = np.array([x + rng.normal(0.0, 0.02), -0.3 * z + herbs.get("height", 0.08) * rng.uniform(1.5, 3.0)])
        plant.line(z, [(x, -0.3 * z), top], 0.003, mid * 0.9)
        plant.disc(z + 1e-4, top, 0.013, (236, 196, 36), sides=9, squash=0.6)
        plant.disc(z + 2e-4, top + np.array([0.0, 0.002]), 0.006, (250, 226, 90), sides=6, squash=0.6)


# ---- mats and cushions ----

def mat(rng: np.random.Generator, spec: dict) -> Plant:
    """A low mat of dwarf shrubs or lichen: a row of cushions `wide` metres across in all and up to `height`
    high, each cushion covered in one of the kind's `covers` (so a mat is a patchwork, as tundra is):
      leaf    small leaves, [dark, middle, sunlit], with `twigs` standing out of it and `dots` (berries, flowers)
      needle  short needle sprays (crowberry, heather)
      puff    the round pale heads of a cushion lichen, with forked tips along its skyline
    The light on each leaf is worked out as it is for a tree's crown."""
    s = _look(spec)
    plant = Plant()
    half = s["wide"] * 0.5 * rng.uniform(0.88, 1.1)
    deep = s.get("deep", 0.22)
    count = int(rng.integers(s["lumps"][0], s["lumps"][1] + 1))
    covers = s["covers"]
    odds = np.array([cover.get("share", 1.0) for cover in covers], np.float64)
    lumps = []
    for k in range(count):
        cx = ((k + rng.uniform(0.15, 0.85)) / count * 2.0 - 1.0) * half * 0.86
        high = s["height"] * rng.uniform(0.45, 1.0) * (1.0 - 0.45 * abs(cx / half) ** 2)
        reach = half / count * rng.uniform(1.5, 2.6)
        cover = covers[rng.choice(len(covers), p=odds / odds.sum())]
        lumps.append((cx, rng.uniform(-1.0, 1.0) * deep, reach, high * cover.get("tall", 1.0), cover))
    places, ways, owners = [], [], []
    for n, (cx, cz, reach, high, cover) in enumerate(lumps):
        many = int(cover.get("count", 500) * reach / (half / count * 1.6) * s.get("thick", 1.0))
        way = rng.normal(0.0, 1.0, (many, 3))
        way[:, 1] = np.abs(way[:, 1]) * 0.85 + 0.03
        front = rng.uniform(0.0, 1.0, many) < 0.7
        way[front, 2] = np.abs(way[front, 2])
        way /= np.linalg.norm(way, axis=1, keepdims=True)
        size = np.array([reach, high, min(reach, deep * 1.2)])
        places.append(np.array([cx, 0.0, cz]) + way * size * rng.uniform(0.72, 1.0, (many, 1)))
        ways.append(way)
        # a cushion is mostly one plant, with its neighbours growing through it
        owners.append(np.where(rng.uniform(0.0, 1.0, many) < s.get("mixed", 0.25), np.clip(n + rng.choice([-1, 1], many), 0, count - 1), n))
    places, ways, owners = np.concatenate(places), np.concatenate(ways), np.concatenate(owners)
    shade = wood._Shade(places, s.get("dense", 1.4))
    lit = shade.light(places) * (0.35 + 0.65 * np.clip(ways @ SUN * 0.5 + 0.5, 0.0, 1.0))
    lit = np.clip(lit / max(np.percentile(lit, 96), 1e-6) + rng.normal(0.0, 0.06, len(places)), 0.0, 1.0)
    flat = places[:, :2] + np.stack([np.zeros(len(places)), -0.3 * places[:, 2]], axis=1)
    for n in range(len(places)):
        cover = lumps[owners[n]][4]
        z = places[n, 2] + rng.normal(0.0, 0.004)
        back = -(places[n, 2] - lumps[owners[n]][1]) / deep
        colours = cover["colours"]
        patch = cover.get("patch")  # [share, colours]: another colour through the cushion, as leaves turn one by one
        if patch and rng.uniform() < patch[0]:
            colours = patch[1]
        colour = _far(_tones(colours, lit[n]) * rng.normal(1.0, cover.get("vary", 0.07)), back)
        size = cover.get("size", 0.012) * rng.uniform(0.65, 1.25)
        kind = cover.get("kind", "leaf")
        if kind == "needle":
            way = ways[n, :2] + rng.normal(0.0, 0.5, 2)
            way /= max(np.linalg.norm(way), 1e-6)
            plant.line(z, [flat[n], flat[n] + way * size * 2.6], size * 0.42, colour)
        elif kind == "puff":
            colour = _far(_tones(colours, lit[n] ** 1.8 * rng.uniform(0.7, 1.0)), back)  # pale all over, so its shadows must carry its shape
            plant.disc(z, flat[n], size, colour * 0.86, sides=7, squash=rng.uniform(0.75, 1.0), turn=rng.uniform(0.0, 3.0))
            plant.disc(z + 1e-5, flat[n] + np.array([-0.22, 0.26]) * size, size * 0.6, np.minimum(colour * 1.06 + 4.0, 255.0), sides=6)
            if rng.uniform() < cover.get("tips", 0.5):  # the forked tips: fine antlers all over it, plainest against the sky
                for k in range(3):
                    way = np.arctan2(ways[n, 0], ways[n, 1]) + rng.normal(0.0, 0.7)
                    plant.line(z + 2e-5, [flat[n], flat[n] + _way(way) * size * rng.uniform(1.0, 1.9)], size * 0.28, np.minimum(colour * 1.1, 255.0))
        else:
            plant.disc(z, flat[n], size, colour, sides=6, squash=rng.uniform(0.45, 0.9), turn=rng.uniform(0.0, 3.14))
        dots = cover.get("dots")  # [share of leaves, colour, size]: berries and small flowers, on the near side
        if dots and ways[n, 2] > 0.2 and rng.uniform() < dots[0]:
            plant.disc(z + 2e-4, flat[n] + rng.normal(0.0, size, 2), dots[2] * rng.uniform(0.8, 1.2), np.array(dots[1], np.float64) * (0.7 + 0.35 * lit[n]), sides=7)
            if len(dots) > 3:  # a flower's eye
                plant.disc(z + 3e-4, flat[n], dots[2] * 0.35, dots[3], sides=5)
    for n, (cx, cz, reach, high, cover) in enumerate(lumps):
        twigs = cover.get("twigs")  # [how many, how long, colour, leaves to a twig]: shoots standing out of the cushion
        if not twigs:
            continue
        for _ in range(int(twigs[0] * reach / (half / count * 1.6))):
            x = rng.uniform(-0.95, 0.95)
            z = rng.uniform(-0.6, 1.0) * min(reach, deep * 1.2)
            start = np.array([cx + x * reach, high * np.sqrt(max(1.0 - x * x, 0.0)) * rng.uniform(0.6, 0.95) - 0.3 * (cz + z)])
            lean = x * 0.9 + rng.normal(0.0, 0.35)
            long = twigs[1] * rng.uniform(0.5, 1.2)
            here = np.clip(0.55 - 0.3 * x + rng.normal(0.0, 0.12), 0.0, 1.0)
            spine, angle = _ribbon(plant, cz + z, start, lean, long, rng.normal(0.0, 0.5), 0.004, np.array(twigs[2]) * 0.8, twigs[2], pieces=3, outline="stem")
            for k in range(twigs[3]):
                at, heading = _along(spine, angle, rng.uniform(0.15, 1.0))
                colours = cover.get("patch", [0, cover["colours"]])[1] if rng.uniform() < cover.get("patch", [0])[0] else cover["colours"]
                plant.disc(cz + z + 1e-4, at + rng.normal(0.0, 0.005, 2), cover.get("size", 0.012) * rng.uniform(0.6, 1.0), _tones(colours, 0.35 + 0.6 * here + rng.normal(0.0, 0.12)), sides=6, squash=rng.uniform(0.5, 0.9), turn=rng.uniform(0.0, 3.14))
    # the mat's edge: shoots creeping out over the ground, so no cushion ends in a clean curve
    for _ in range(s.get("runners", 40)):
        n = int(rng.integers(count))
        cx, cz, reach, high, cover = lumps[n]
        if cover.get("kind") == "puff" and rng.uniform() < 0.7:
            continue
        side = rng.choice([-1.0, 1.0])
        z = cz + rng.uniform(0.2, 1.1) * min(reach, deep * 1.2)
        start = np.array([cx + side * reach * rng.uniform(0.5, 0.95), -0.3 * z + rng.uniform(0.0, 0.015)])
        spine, angle = _ribbon(plant, z, start, side * rng.uniform(1.0, 1.6), reach * rng.uniform(0.2, 0.55), rng.normal(0.0, 0.4), 0.003, np.array(_TWIG) * 0.8, _TWIG, pieces=3, outline="stem")
        for k in range(7):
            at, _ = _along(spine, angle, rng.uniform(0.0, 1.0))
            tone = _tones(cover["colours"], rng.uniform(0.25, 0.8))
            if cover.get("kind") == "needle":
                plant.line(z + 1e-4, [at, at + _way(rng.normal(0.0, 1.0)) * cover["size"] * 2.0], cover["size"] * 0.42, tone)
            else:
                plant.disc(z + 1e-4, at + rng.normal(0.0, 0.004, 2), cover.get("size", 0.012) * rng.uniform(0.6, 1.0), tone, sides=6, squash=rng.uniform(0.5, 0.9), turn=rng.uniform(0.0, 3.14))
    return plant


# ---- colours: dark, middle, sunlit ----
BLUESTEM = [(38, 64, 46), (84, 124, 82), (148, 180, 118)]
COPPER = [(92, 46, 30), (164, 88, 50), (220, 146, 88)]
LITTLE_BLUE = [(44, 72, 66), (98, 138, 122), (164, 196, 170)]
RUST = [(118, 52, 28), (188, 100, 50), (236, 160, 94)]
GRAMA = [(74, 86, 58), (132, 146, 98), (194, 200, 144)]
GRAMA_CURED = [(128, 110, 70), (188, 168, 112), (230, 214, 160)]
BUNCH = [(64, 82, 62), (120, 140, 102), (184, 196, 150)]
BUNCH_CURED = [(124, 110, 72), (184, 168, 116), (228, 216, 166)]
DESERT_STRAW = [(132, 120, 90), (190, 178, 136), (232, 222, 182)]
CORD_GREEN = [(34, 78, 28), (92, 152, 48), (176, 210, 88)]
CORD_GOLD = [(118, 92, 38), (194, 160, 66), (240, 212, 120)]
SAW_GREEN = [(52, 74, 44), (112, 138, 76), (182, 192, 116)]
CATTAIL = [(28, 66, 40), (78, 128, 72), (150, 190, 114)]
CATTAIL_FALL = [(110, 96, 50), (176, 160, 88), (224, 208, 136)]
MEADOW = [(34, 72, 28), (84, 138, 52), (156, 196, 92)]

COTTONGRASS = [(62, 76, 44), (120, 136, 72), (178, 188, 112)]

STRAW_CULM = [(150, 132, 84), (220, 204, 150)]

# what a cushion of the tundra's mat is covered in (see mat)
_TWIG = (70, 50, 40)
CROWBERRY = {"kind": "needle", "colours": [(14, 30, 18), (38, 68, 36), (88, 120, 60)], "size": 0.008, "count": 1100, "share": 1.3, "dots": [0.01, (20, 18, 28), 0.005]}
BEARBERRY = {"colours": [(16, 38, 20), (44, 84, 40), (104, 144, 68)], "size": 0.01, "count": 800, "tall": 0.6, "dots": [0.015, (190, 34, 30), 0.006], "twigs": [6, 0.05, _TWIG, 6]}
BOG_BLUEBERRY = {"colours": [(28, 50, 38), (66, 104, 70), (126, 160, 104)], "size": 0.01, "count": 760, "tall": 1.2, "dots": [0.01, (60, 70, 120), 0.006], "twigs": [14, 0.08, _TWIG, 8]}
AVENS = {"colours": [(20, 40, 22), (50, 84, 44), (112, 140, 78)], "size": 0.009, "count": 760, "tall": 0.5, "dots": [0.03, (248, 246, 236), 0.012, (232, 196, 60)]}
LICHEN_PATCH = {"kind": "puff", "colours": [(112, 118, 96), (176, 180, 150), (222, 222, 196)], "size": 0.009, "count": 700, "tall": 0.45, "share": 0.4, "tips": 0.3}
BEARBERRY_RED = {**BEARBERRY, "colours": [(78, 12, 16), (158, 28, 30), (220, 70, 48)], "patch": [0.2, BEARBERRY["colours"]]}
BLUEBERRY_RED = {**BOG_BLUEBERRY, "colours": [(70, 16, 28), (140, 34, 44), (196, 72, 60)], "patch": [0.25, [(96, 60, 30), (160, 104, 44), (206, 150, 70)]]}
WILLOW_GOLD = {"colours": [(106, 78, 26), (172, 134, 46), (216, 182, 84)], "size": 0.01, "count": 700, "tall": 0.9, "share": 0.6, "patch": [0.3, [(60, 80, 40), (112, 132, 66), (160, 174, 96)]], "twigs": [12, 0.07, _TWIG, 8]}
LICHEN_GREY = {"kind": "puff", "colours": [(92, 100, 94), (160, 170, 160), (214, 220, 210)], "size": 0.0095, "count": 1000, "tips": 0.7}
LICHEN_CREAM = {"kind": "puff", "colours": [(104, 104, 72), (178, 176, 128), (228, 226, 180)], "size": 0.011, "count": 900, "tips": 0.45}
LICHEN_GREEN = {"kind": "puff", "colours": [(84, 100, 82), (148, 168, 140), (204, 216, 188)], "size": 0.009, "count": 1000, "tips": 0.6}
SPRIGS = {"colours": [(16, 36, 20), (44, 80, 40), (104, 140, 66)], "size": 0.008, "count": 400, "tall": 0.7, "share": 0.35, "dots": [0.03, (190, 30, 34), 0.006], "twigs": [8, 0.05, _TWIG, 7]}


KINDS = {
    # ---- prairie ----
    # Andropogon gerardii: leafy to about a metre, the culms standing far above with a "turkey foot" of three or so purplish fingers
    "big_bluestem": ("grass", "M", 5, {
        "height": 1.1, "blades": 420, "foot": 0.22, "splay": 0.5, "droop": 0.75, "wide": 0.018, "colours": BLUESTEM, "dry": (176, 150, 96), "dry_share": 0.15, "flat": 0.12,
        "thatch": [30, (150, 124, 86)],
        "culms": {"count": 40, "height": 2.2, "least": 0.6, "splay": 0.3, "lean": 0.07, "bend": 0.12, "wide": 0.011, "colours": [(86, 84, 70), (140, 100, 104)],
                  "leaves": [6, 0.62, 0.016, 0.45, 1.3, 0.8], "head": {"kind": "turkey", "colour": (118, 62, 84), "long": 0.1, "wide": 0.012, "share": 0.85}},
        "looks": [
            {},
            {"height": 0.9, "foot": 0.15, "blades": 300, "culms": {"count": 26, "height": 1.8}},
            {"height": 1.2, "foot": 0.28, "blades": 520, "culms": {"count": 54, "height": 2.5}},
            {"colours": COPPER, "dry": (214, 168, 110), "dry_share": 0.35, "droop": 0.95, "culms": {"colours": [(120, 60, 44), (190, 104, 70)], "head": {"colour": (140, 84, 70)}}},
            {"colours": COPPER, "dry": (214, 168, 110), "dry_share": 0.35, "droop": 0.95, "height": 0.95, "foot": 0.26, "culms": {"count": 50, "height": 2.4, "colours": [(120, 60, 44), (190, 104, 70)], "head": {"colour": (140, 84, 70)}}},
        ]}),
    # Schizachyrium scoparium: a fine upright bunch, blue-green with purplish stems; in autumn rust-orange, its upper stems flecked with white fluff
    "little_bluestem": ("grass", "S", 5, {
        "height": 0.42, "blades": 240, "foot": 0.09, "splay": 0.45, "droop": 0.6, "wide": 0.007, "colours": LITTLE_BLUE, "dry": (190, 150, 110), "dry_share": 0.12, "flat": 0.15,
        "thatch": [24, (156, 132, 100)],
        "culms": {"count": 46, "height": 0.85, "least": 0.6, "splay": 0.38, "lean": 0.08, "bend": 0.2, "wide": 0.005, "colours": [(84, 100, 96), (136, 104, 124)],
                  "leaves": [3, 0.16, 0.005, 0.45, 0.8, 0.7], "head": {"kind": "fluff", "colour": (150, 120, 130), "fluff": (214, 206, 204), "long": 0.04, "wide": 0.006, "count": 2, "share": 0.4}},
        "looks": [
            {},
            {"height": 0.34, "foot": 0.07, "culms": {"count": 34, "height": 0.6}},
            {"colours": RUST, "dry": (226, 176, 116), "dry_share": 0.3, "culms": {"colours": [(140, 60, 36), (214, 120, 66)], "head": {"colour": (206, 130, 80), "fluff": (250, 244, 232), "count": 6, "share": 0.9}}},
            {"colours": RUST, "dry": (226, 176, 116), "dry_share": 0.3, "height": 0.48, "foot": 0.12, "culms": {"count": 60, "height": 1.0, "colours": [(140, 60, 36), (214, 120, 66)], "head": {"colour": (206, 130, 80), "fluff": (250, 244, 232), "count": 6, "share": 0.9}}},
            {"colours": [(96, 70, 48), (150, 130, 84), (190, 184, 124)], "dry": (214, 140, 80), "dry_share": 0.45, "height": 0.38, "culms": {"count": 40, "height": 0.75, "colours": [(120, 76, 60), (186, 120, 84)], "head": {"fluff": (236, 228, 216), "count": 4, "share": 0.7}}},
        ]}),
    # Bouteloua gracilis (and buffalo grass): a low mat of fine curling leaves, the thin culms each flying one to three eyelash combs
    "blue_grama": ("grass", "S", 5, {
        "tufts": (7, 9), "across": 0.36, "deep": 0.1, "ends": 0.5, "vary": 0.35,
        "height": 0.14, "blades": 240, "foot": 0.08, "splay": 1.0, "droop": 0.9, "curl": 1.5, "wide": 0.006, "colours": GRAMA, "dry": (206, 190, 140), "dry_share": 0.35, "flat": 0.4, "least": 0.4,
        "culms": {"count": 5, "height": 0.3, "least": 0.55, "splay": 0.5, "lean": 0.16, "bend": 0.3, "wide": 0.004, "colours": [(120, 124, 84), (176, 160, 110)],
                  "head": {"kind": "eyelash", "colour": (112, 70, 78), "long": 0.03, "wide": 0.006, "share": 0.9}},
        "looks": [
            {},
            {"tufts": (8, 11), "across": 0.46, "culms": {"count": 9, "height": 0.36}},
            {"colours": GRAMA_CURED, "dry_share": 0.6, "culms": {"colours": [(160, 140, 90), (214, 196, 140)], "head": {"colour": (178, 150, 100), "curl": 2.2}}},
            {"tufts": (9, 12), "across": 0.42, "height": 0.09, "culms": {"count": 1.2, "height": 0.16}},   # buffalo grass, or grama grazed down
            {"colours": GRAMA_CURED, "dry_share": 0.6, "tufts": (6, 8), "across": 0.3, "culms": {"count": 10, "height": 0.4, "colours": [(160, 140, 90), (214, 196, 140)], "head": {"colour": (178, 150, 100), "curl": 2.2}}},
        ]}),
    # ---- the dry West ----
    # bluebunch wheatgrass and Idaho fescue: one tight tuft of fine grey-green leaves with a spray of slim straw culms, bare ground all round
    "bunchgrass": ("grass", "S", 5, {
        "height": 0.3, "blades": 260, "foot": 0.075, "splay": 0.6, "droop": 0.5, "wide": 0.005, "colours": BUNCH, "dry": (200, 186, 136), "dry_share": 0.3, "flat": 0.2,
        "thatch": [40, (146, 140, 122)],
        "culms": {"count": 38, "height": 0.75, "least": 0.55, "splay": 0.5, "lean": 0.09, "bend": 0.16, "wide": 0.004, "colours": STRAW_CULM,
                  "head": {"kind": "spike", "colour": (206, 190, 134), "long": 0.11, "wide": 0.007, "awns": 6, "share": 0.9}},
        "looks": [
            {},
            {"height": 0.22, "foot": 0.06, "culms": {"count": 24, "height": 0.5}},
            {"height": 0.26, "foot": 0.1, "blades": 340, "splay": 0.75, "droop": 0.9, "wide": 0.004, "colours": [(60, 84, 76), (112, 142, 126), (176, 198, 176)],
             "culms": {"count": 30, "height": 0.6, "head": {"kind": "panicle", "long": 0.1, "wide": 0.008, "branches": 6, "open": 0.6, "spikelets": 2}}},  # fescue
            {"colours": BUNCH_CURED, "dry_share": 0.5, "height": 0.32, "culms": {"count": 46, "height": 0.85}},
            {"colours": BUNCH_CURED, "dry_share": 0.5, "height": 0.24, "foot": 0.06, "culms": {"count": 18, "height": 0.6, "splay": 0.7}},
        ]}),
    # tobosa, galleta and black grama: coarse, wiry, sparse and straw-pale, grey with old growth, green only at the heart after rain
    "desert_grass": ("grass", "S", 5, {
        "tufts": (2, 4), "across": 0.3, "deep": 0.08, "ends": 0.3, "vary": 0.45,
        "height": 0.3, "blades": 90, "foot": 0.07, "splay": 0.55, "droop": 0.35, "wide": 0.008, "colours": DESERT_STRAW, "dry": (160, 156, 140), "dry_share": 0.4, "flat": 0.2, "ruffle": 0.3, "power": 2.4,
        "thatch": [16, (140, 136, 124)],
        "culms": {"count": 14, "height": 0.52, "least": 0.5, "splay": 0.5, "lean": 0.2, "bend": 0.3, "wide": 0.006, "colours": [(150, 140, 108), (214, 204, 164)],
                  "leaves": [2, 0.1, 0.005, 0.7, 0.6, 0.7], "head": {"kind": "spike", "colour": (214, 204, 160), "long": 0.06, "wide": 0.008, "awns": 3, "share": 0.7}},
        "looks": [
            {},
            {"tufts": (3, 5), "across": 0.38, "height": 0.22, "culms": {"count": 9, "height": 0.4}},
            {"tufts": (1, 1), "height": 0.36, "foot": 0.09, "blades": 110, "culms": {"count": 26, "height": 0.66}},
            {"colours": [(96, 110, 74), (156, 164, 108), (212, 212, 150)], "dry_share": 0.3, "culms": {"count": 10, "height": 0.45, "head": {"kind": "eyelash", "colour": (150, 120, 96), "long": 0.03, "wide": 0.007}}},  # black grama after rain
            {"tufts": (2, 3), "across": 0.26, "height": 0.26, "dry": (150, 148, 138), "dry_share": 0.7, "culms": {"count": 8, "height": 0.48, "nod": 0.5}},
        ]}),
    # ---- marsh ----
    # Spartina alterniflora: stiff shoots in an even sward, each stem's leaves standing off it alternately; yellow-green, gold by autumn
    "cordgrass": ("grass", "M", 4, {
        "tufts": (64, 76), "across": 1.15, "deep": 0.3, "ends": 0.4, "vary": 0.25,
        "height": 0.6, "blades": 5, "foot": 0.03, "splay": 0.3, "droop": 0.3, "wide": 0.012, "colours": CORD_GREEN, "dry": (200, 190, 110), "dry_share": 0.15, "flat": 0.0, "ruffle": 0.15,
        "culms": {"count": 1.6, "height": 1.35, "least": 0.75, "splay": 0.1, "lean": 0.07, "bend": 0.08, "wide": 0.012, "colours": [(70, 96, 40), (150, 180, 80)],
                  "leaves": [7, 0.5, 0.014, 0.3, 0.5, 1.0], "leaf_power": 2.2, "head": {"kind": "cord", "colour": (190, 184, 120), "long": 0.16, "wide": 0.007, "share": 0.15}},
        "looks": [
            {},
            {"culms": {"height": 1.9, "leaves": [9, 0.6, 0.016, 0.3, 0.5, 1.0]}, "height": 0.8, "tufts": (52, 60), "across": 1.0},
            {"culms": {"height": 0.7, "leaves": [5, 0.32, 0.01, 0.36, 0.45, 1.0]}, "height": 0.35, "tufts": (70, 84), "across": 0.9, "deep": 0.2},
            {"colours": CORD_GOLD, "dry": (226, 206, 150), "dry_share": 0.4, "culms": {"height": 1.2, "colours": [(130, 104, 44), (206, 176, 84)], "head": {"colour": (226, 208, 150), "share": 0.5}}},
        ]}),
    # Cladium jamaicense: fans of long stiff keeled leaves that arch over only at their tips, grey-green and brown-tipped; rusty flower heads nod above them
    "sawgrass": ("grass", "M", 4, {
        "tufts": (10, 13), "across": 0.95, "deep": 0.22, "ends": 0.3, "vary": 0.2,
        "height": 2.1, "blades": 38, "foot": 0.07, "splay": 0.3, "droop": 1.0, "power": 3.2, "wide": 0.02, "colours": SAW_GREEN, "dry": (186, 150, 92), "dry_share": 0.45, "flat": 0.06, "ruffle": 0.13,
        "rib": (190, 200, 140), "thatch": [8, (150, 124, 84)], "least": 0.5,
        "culms": {"count": 0.55, "height": 2.7, "least": 0.85, "splay": 0.12, "lean": 0.05, "bend": 0.1, "wide": 0.014, "colours": [(96, 110, 60), (150, 140, 84)],
                  "head": {"kind": "saw", "colour": (128, 78, 46), "long": 0.2, "wide": 0.012, "tiers": 6}},
        "looks": [
            {},
            {"height": 1.6, "culms": {"count": 0.2, "height": 2.0}, "tufts": (9, 12), "across": 0.8},
            {"height": 2.5, "culms": {"count": 0.8, "height": 3.0}, "tufts": (7, 9)},
            {"colours": [(70, 76, 44), (136, 136, 76), (196, 186, 112)], "dry_share": 0.65, "height": 1.9, "culms": {"count": 0.4, "height": 2.4}},
        ]}),
    # Typha: erect strap leaves a finger or two wide, some bent over, and the brown sausage heads on their own stalks among them
    "cattail": ("grass", "M", 4, {
        "tufts": (10, 14), "across": 0.6, "deep": 0.16, "ends": 0.3, "vary": 0.2,
        "height": 2.05, "blades": 9, "foot": 0.035, "splay": 0.14, "droop": 0.3, "power": 4.0, "wide": 0.024, "outline": "strap", "colours": CATTAIL, "dry": (196, 180, 118), "dry_share": 0.2, "flat": 0.0, "ruffle": 0.07,
        "broken": 0.1, "least": 0.6, "thatch": [3, (176, 156, 104)],
        "culms": {"count": 0.7, "height": 1.6, "least": 0.85, "splay": 0.08, "lean": 0.04, "bend": 0.05, "wide": 0.012, "colours": [(70, 104, 56), (140, 160, 90)],
                  "head": {"kind": "sausage", "colour": (122, 74, 42), "long": 0.19, "wide": 0.032, "spike": 0.14}},
        "looks": [
            {},
            {"height": 2.4, "tufts": (8, 11), "across": 0.5, "culms": {"count": 0.9, "height": 1.95}},
            {"colours": CATTAIL_FALL, "dry": (214, 196, 140), "dry_share": 0.5, "broken": 0.25, "height": 1.8, "culms": {"count": 0.8, "height": 1.5, "colours": [(130, 116, 64), (190, 172, 108)], "head": {"colour": (112, 66, 40)}}},
            # tule, the hardstem bulrush: round dark leafless stems, a small brown cluster nodding just under each tip
            {"height": 2.2, "blades": 22, "wide": 0.012, "outline": "stem", "splay": 0.18, "ruffle": 0.1, "broken": 0.05, "colours": [(26, 62, 40), (64, 112, 70), (128, 168, 110)],
             "culms": {"count": 7, "height": 2.2, "least": 0.6, "splay": 0.18, "lean": 0.1, "wide": 0.012, "colours": [(40, 80, 50), (110, 150, 96)], "head": {"kind": "panicle", "colour": (112, 74, 46), "long": 0.05, "wide": 0.011, "branches": 4, "spikelets": 2, "open": 1.3, "share": 0.6}}},
        ]}),
    # ---- farm grass ----
    # mown and grazed pasture of the east and the Pacific coast: ryegrass, timothy and orchard grass kept short, clover through it, a few seed heads the stock have left
    "hay_meadow": ("grass", "S", 6, {
        "tufts": (11, 14), "across": 0.42, "deep": 0.12, "ends": 0.45, "vary": 0.3,
        "height": 0.14, "blades": 200, "foot": 0.1, "splay": 0.75, "droop": 0.9, "wide": 0.006, "colours": MEADOW, "dry": (176, 180, 100), "dry_share": 0.12, "flat": 0.3, "ruffle": 0.35,
        "culms": {"count": 0.7, "height": 0.38, "least": 0.6, "splay": 0.4, "lean": 0.12, "bend": 0.2, "wide": 0.004, "colours": [(84, 120, 56), (160, 176, 100)],
                  "head": {"kind": "club", "colour": (150, 160, 104), "long": 0.06, "wide": 0.009}},
        "herbs": {"colours": [(24, 66, 30), (58, 122, 52), (112, 170, 84)], "patches": 2, "patch": 0.1, "leaves": 34, "height": 0.07, "heads": 4, "flower": [(244, 242, 232), (236, 226, 220), (226, 150, 176)], "yellow": 0.6},
        "looks": [
            {},
            {"height": 0.09, "culms": {"count": 0.15, "height": 0.2}, "herbs": {"patches": 3, "heads": 6}},                       # grazed tight, clover showing
            {"height": 0.24, "blades": 260, "culms": {"count": 2.2, "height": 0.5, "head": {"kind": "panicle", "colour": (170, 170, 110), "long": 0.09, "wide": 0.007, "branches": 6, "open": 0.7}}, "herbs": {"patches": 1, "yellow": 1.5}},  # shut up for hay
            {"height": 0.12, "tufts": (12, 15), "across": 0.48, "herbs": {"patches": 1, "heads": 2, "yellow": 2.5}},
            {"height": 0.18, "culms": {"count": 1.3, "height": 0.45}, "dry_share": 0.3, "herbs": {"patches": 2, "flower": [(226, 150, 176), (214, 120, 160)], "head": 0.014, "height": 0.1}},  # red clover
            {"height": 0.1, "tufts": (9, 12), "across": 0.36, "dry_share": 0.35, "culms": {"count": 0.4, "height": 0.3}, "herbs": {"patches": 1}},
        ]}),
    # ---- tundra ----
    # Eriophorum vaginatum: a firm round head of wiry leaves, mostly last year's straw hanging down its sides, green at the crown; one white tuft to a stalk in early summer
    "cottongrass_tussock": ("grass", "S", 6, {
        "height": 0.34, "blades": 900, "foot": 0.17, "splay": 0.9, "droop": 1.5, "power": 1.4, "wide": 0.004, "colours": COTTONGRASS, "dry": (204, 180, 122), "dry_share": 0.3, "ruffle": 0.22, "least": 0.5,
        "mound": [0.62, [(60, 48, 34), (112, 92, 60), (160, 138, 94)]],
        "culms": {"count": 14, "height": 0.36, "least": 0.6, "splay": 0.7, "lean": 0.14, "bend": 0.25, "wide": 0.003, "colours": [(110, 120, 70), (170, 170, 110)],
                  "head": {"kind": "cotton", "colour": (252, 252, 248), "wide": 0.019}},
        "looks": [
            {},
            {"height": 0.45, "foot": 0.24, "blades": 1200, "culms": {"count": 26, "height": 0.42}},
            {"height": 0.24, "foot": 0.13, "blades": 700, "culms": {"count": 0}},
            {"height": 0.4, "foot": 0.2, "blades": 1000, "dry_share": 0.7, "colours": [(84, 76, 48), (150, 132, 80), (204, 184, 122)], "culms": {"count": 0}},     # autumn: all straw and rust
            {"height": 0.3, "foot": 0.15, "culms": {"count": 5, "height": 0.34}},
            {"tufts": (2, 2), "across": 0.2, "deep": 0.08, "ends": 0.0, "vary": 0.35, "height": 0.32, "foot": 0.14, "blades": 700, "culms": {"count": 8}},  # two grown together
        ]}),
    # the dwarf shrub mat: crowberry's dark needles, bearberry and blueberry leaves, mountain avens in flower, a little pale lichen; crimson and gold in autumn
    "tundra_heath": ("mat", "S", 6, {
        "wide": 1.1, "height": 0.16, "deep": 0.2, "lumps": (7, 9), "dense": 1.5, "mixed": 0.3,
        "covers": [CROWBERRY, BEARBERRY, BOG_BLUEBERRY, AVENS, LICHEN_PATCH],
        "looks": [
            {},
            {"wide": 1.4, "height": 0.24, "lumps": (8, 10), "covers": [CROWBERRY, BOG_BLUEBERRY, BEARBERRY]},
            {"wide": 0.9, "height": 0.09, "lumps": (6, 8), "covers": [AVENS, AVENS, CROWBERRY, LICHEN_PATCH]},          # the exposed ridge: avens and lichen, pressed flat
            {"covers": [CROWBERRY, BEARBERRY_RED, BLUEBERRY_RED, WILLOW_GOLD, LICHEN_PATCH]},
            {"wide": 1.4, "height": 0.26, "lumps": (8, 10), "covers": [BEARBERRY_RED, BLUEBERRY_RED, BLUEBERRY_RED, WILLOW_GOLD, CROWBERRY]},
            {"wide": 1.0, "height": 0.12, "covers": [BEARBERRY_RED, CROWBERRY, CROWBERRY, WILLOW_GOLD, LICHEN_PATCH]},
        ]}),
    # Cladonia: pale cushions packed like small cauliflowers, grey-white to cream, a few dark sprigs of the heath coming through
    "reindeer_lichen": ("mat", "S", 5, {
        "wide": 0.8, "height": 0.1, "deep": 0.18, "lumps": (9, 12), "dense": 1.7, "mixed": 0.15, "runners": 14,
        "covers": [LICHEN_GREY, LICHEN_CREAM, LICHEN_GREEN],
        "looks": [
            {},
            {"wide": 1.1, "height": 0.13, "lumps": (12, 15), "covers": [LICHEN_CREAM, LICHEN_CREAM, LICHEN_GREEN, SPRIGS]},
            {"wide": 0.6, "height": 0.07, "lumps": (6, 8), "covers": [LICHEN_GREY, LICHEN_GREY, LICHEN_GREEN]},
            {"wide": 1.0, "height": 0.12, "covers": [LICHEN_GREY, LICHEN_CREAM, LICHEN_GREEN, SPRIGS]},
            {"wide": 0.9, "height": 0.14, "lumps": (8, 10), "covers": [LICHEN_GREEN, LICHEN_CREAM, SPRIGS]},
        ]}),
}

PAINTERS = {
    "grass": {"grow": grass, "sway": 0.05, "lies": False},
    "mat": {"grow": mat, "sway": 0.004, "lies": False},
}
