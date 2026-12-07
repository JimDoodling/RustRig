"""The low plants of North America: prairie and marsh grasses, the tundra's mats, tussocks and dwarf shrubs, forest understorey, wildflowers and crops.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). PAINTERS names any painter of this module's own that the shared ones do not cover:
name -> {"grow": function(rng, spec) giving something with paint(wide, high), "sway": how far its top leans in
a breeze as a share of its height, "lies": True for a thing that lies on the ground and takes its slope}.

Every kind here has `looks`: one set of changes to its settings for each picture, taken in turn by the
picture's number, so a kind's pictures differ in size, age and season and not only by chance. (They are not
called `forms`: the scatter keeps two pictures of one form apart, and a prairie in autumn is copper from
end to end.) Sizes are real, in metres.

The painters: "grass" (bunches and swards of blades, with flowering stems and seed heads; also the tussock
sedge), "mat" (cushions of dwarf shrubs or lichen), "shrub" (wood.py's shrubs, alone or in a thicket, with
flowers, catkins, cones, berries or bolls set on them), "fern" (a crown of once-divided fronds), "herbs"
(flowering stems of several sorts standing together) and "corn" (a few plants of a maize row)."""
import numpy as np

import plants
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
            for k in range(4):  # the silvery hairs of the seeds: wisps, not balls
                start = at + (end - at) * rng.uniform(0.4, 1.0)
                plant.line(z + 1e-5, [start, start + _way(way + rng.normal(0.0, 0.6)) * wide * rng.uniform(1.4, 2.6)], wide * 0.5, np.array(head["fluff"]) * rng.uniform(0.84, 1.0) * (0.8 + 0.2 * lit))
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
            t = 1.0 - 0.45 * n / head.get("tiers", 5) - rng.uniform(0.0, 0.04)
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
        lean = (x / foot) * splay + rng.normal(0.0, s.get("ruffle", 0.2)) + s.get("tilt", 0.0)  # tilt: the whole bunch combed over by the wind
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
            lean = (x / foot) * culm.get("splay", splay * 0.6) + rng.normal(0.0, culm.get("lean", 0.1)) + s.get("tilt", 0.0) * 1.2
            long = culm["height"] * size * rng.uniform(culm.get("least", 0.7), 1.05)
            lit = np.clip(0.6 - 0.25 * x / foot + 0.25 * z / foot + rng.normal(0.0, 0.1), 0.0, 1.0)
            low = _far(np.array(culm["colours"][0], np.float64) * (0.8 + 0.25 * lit) * dim, -z / foot)
            high = _far(np.array(culm["colours"][1], np.float64) * rng.normal(1.0, 0.05) * (0.8 + 0.25 * lit) * dim, -z / foot)
            bend = rng.normal(0.0, culm.get("bend", 0.15)) + np.sign(lean) * culm.get("nod", 0.0) * rng.uniform(0.4, 1.2) + s.get("tilt", 0.0) * 1.5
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
    the ends are smaller, so a sward's picture has no square shoulders. A bunch with a `mound` is a tussock
    sedge (see _mop); `herbs` puts clover and the odd yellow flower through a sward (see _herbs)."""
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


# ---- shrubs ----

# leaf outlines wood's leaf painter has not got: an egg with a point (salal), and a leaf cut into three lobes (cotton);
# along the leaf 0..1, across it -0.5..0.5
wood._LEAF_SHAPES.setdefault("egg", np.array([[0.0, 0.0], [0.12, 0.34], [0.35, 0.5], [0.65, 0.4], [1.0, 0.0], [0.65, -0.4], [0.35, -0.5], [0.12, -0.34]]))
wood._LEAF_SHAPES.setdefault("lobed", np.array([[0.0, 0.0], [0.1, 0.24], [0.5, 0.5], [0.5, 0.2], [0.7, 0.22], [1.0, 0.0], [0.7, -0.22], [0.5, -0.2], [0.5, -0.5], [0.1, -0.24]]))


def _woody(plant: Plant, rng, spec: dict, at=(0.0, 0.0)) -> dict:
    """wood.add, giving back what it grew so flowers and fruit can be set on it."""
    height = spec["height"] * rng.uniform(0.9, 1.08)
    nodes, parents = wood._skeleton(rng, spec, height)
    radii, carried = wood._thickness(nodes, parents, spec, height)
    leaves = wood._leaves(rng, nodes, parents, radii, carried, spec, height)
    shade = wood._Shade(leaves["at"], spec.get("dense", 1.0)) if len(leaves["at"]) else None
    shift = np.array([at[0], 0.0, at[1]])
    wood._paint_wood(plant, rng, nodes + shift, parents, radii, spec, height, shade, shift)
    if len(leaves["at"]):
        wood._paint_leaves(plant, rng, leaves, spec, shade, shift, height)
    ends = np.bincount(parents[parents >= 0], minlength=len(nodes)) == 0
    return {"nodes": nodes, "ends": ends, "carried": carried, "shade": shade, "shift": shift, "height": height}


def _blooms(plant: Plant, rng, bloom: dict, grown: dict) -> None:
    """Flowers, fruit, catkins or cones on a shrub: on its twig ends, or (`where`: "twigs") anywhere along
    its thin twigs; mostly where the sun reaches unless `sun` is False."""
    nodes, shade, shift = grown["nodes"], grown["shade"], grown["shift"]
    pool = nodes[grown["carried"] <= bloom.get("leafy", 6.0)] if bloom.get("where") == "twigs" else nodes[grown["ends"]]
    pool = pool[pool[:, 1] > bloom.get("above", 0.15) * grown["height"]]
    if len(pool) == 0:
        return
    if shade is not None:
        light = shade.light(pool) * (0.4 + 0.6 * shade.facing(pool))
        light = np.clip(light / max(np.percentile(light, 95), 1e-6), 0.0, 1.0)
        back = np.clip((shade.centre[2] - pool[:, 2]) / shade.half[2], -1.0, 1.0)
    else:
        light, back = np.full(len(pool), 0.8), np.zeros(len(pool))
    odds = bloom["share"] * (0.25 + 1.2 * light if bloom.get("sun", True) else 1.0)
    size = bloom.get("size", 0.05)
    colours = [np.array(colour, np.float64) for colour in bloom["colours"]]
    kind = bloom["kind"]
    for n in np.flatnonzero(rng.uniform(0.0, 1.0, len(pool)) < odds):
        at = pool[n, :2] + shift[:2]
        z = pool[n, 2] + shift[2] + max(size * 0.6, bloom.get("forward", 0.0) * grown["height"])
        lit = float(light[n])
        dim = lambda colour, b=float(max(back[n], 0.0)), l=lit: _far(np.asarray(colour) * (0.72 + 0.3 * l), b)
        if back[n] > 0.5 and rng.uniform() < 0.6:
            continue  # the far side's are hidden in the leaves
        if kind == "truss":  # rhododendron, Labrador tea: a dome of open flowers, deeper in the throat and in bud
            big = size * rng.uniform(0.8, 1.15)
            for k in range(bloom.get("florets", 12)):
                around = rng.uniform(0.0, np.pi)
                far = np.sqrt(rng.uniform(0.0, 1.0))
                off = np.array([np.cos(around) * far, np.sin(around) * far * 0.8 + 0.1]) * big
                tone = colours[1] if rng.uniform() < 0.25 else colours[0]
                tone = tone + (colours[2] - tone) * np.clip(0.5 * off[1] / big - 0.5 * off[0] / big + 0.2, 0.0, 1.0) * lit
                plant.disc(z + 1e-5 * k, at + off, big * rng.uniform(0.3, 0.42), dim(tone * rng.normal(1.0, 0.04)), sides=7, squash=rng.uniform(0.75, 1.0), turn=rng.uniform(0.0, 3.0))
        elif kind == "boll":  # cotton: the burst boll, four locks of lint in a dry brown burr
            big = size * rng.uniform(0.75, 1.15)
            for k in range(4):
                way = rng.uniform(0.0, 2.0 * np.pi)
                plant.line(z, [at, at + np.array([np.cos(way), np.sin(way) * 0.7 - 0.5]) * big * 0.75], big * 0.14, dim(colours[2]))
            for k, off in enumerate([(-0.3, -0.12), (0.3, -0.14), (-0.22, 0.26), (0.24, 0.24)]):
                off = (np.array(off) + rng.normal(0.0, 0.07, 2)) * big
                tone = colours[1] if off[1] < 0 and off[0] > -0.1 * big else colours[0]
                plant.disc(z + 1e-5 * (k + 1), at + off, big * rng.uniform(0.34, 0.44), dim(tone) if lit < 0.4 else tone * (0.9 + 0.1 * lit), sides=8, squash=rng.uniform(0.8, 1.0), turn=rng.uniform(0.0, 3.0))
        elif kind == "catkin":  # willows hold theirs up; alder's hang
            hang = bloom.get("hang", False)
            for k in range(int(rng.integers(1, bloom.get("most", 2) + 1))):
                way = (np.pi + rng.normal(0.0, 0.25)) if hang else rng.normal(0.0, 0.5)
                _ribbon(plant, z + 1e-5 * k, at + rng.normal(0.0, size * 0.15, 2), way, size * rng.uniform(0.7, 1.2), rng.normal(0.0, 0.3), size * bloom.get("thick", 0.3), dim(colours[1]), dim(colours[0]), pieces=3, outline="oval")
        elif kind == "cone":  # alder: a spray of small woody cones
            for k in range(int(rng.integers(2, 5))):
                off = rng.normal(0.0, size * 0.9, 2)
                plant.line(z, [at, at + off], size * 0.2, dim(colours[1]))
                plant.disc(z + 1e-5, at + off, size * rng.uniform(0.4, 0.55), dim(colours[0]), sides=7, squash=1.5, turn=rng.uniform(0.0, 3.0))
        elif kind == "bells":  # salal, blueberry: a short one-sided string of small urn flowers
            way = rng.choice([-1.0, 1.0]) * rng.uniform(1.0, 1.9)
            for k in range(int(rng.integers(4, 8))):
                place = at + _way(way) * size * 0.5 * k + np.array([0.0, -size * 0.25])
                plant.disc(z + 1e-5 * k, place, size * 0.3, dim(colours[k % 2]), sides=6, squash=1.2)
        else:  # "berry": one, or a few together
            for k in range(int(rng.integers(1, bloom.get("most", 3) + 1))):
                place = at + rng.normal(0.0, size * 1.1, 2)
                plant.disc(z + 1e-5 * k, place, size * 0.5, dim(colours[0]), sides=7)
                plant.disc(z + 2e-5 * k + 1e-6, place + np.array([-0.3, 0.3]) * size * 0.5, size * 0.18, dim(colours[1]), sides=5)


def shrub(rng: np.random.Generator, spec: dict) -> Plant:
    """A shrub or a thicket of them: `bush` holds what plants.bush is told (height, how wide, leaves and so
    on); `bushes` [fewest, most] of them stand along `across` metres either side of the middle. `blooms`
    lists what is set on the twigs (see _blooms)."""
    s = _look(spec)
    plant = Plant()
    fewest, most = s.get("bushes", (1, 1))
    count = int(rng.integers(fewest, most + 1))
    across, deep = s.get("across", 0.0), s.get("deep", 0.0)
    xs = (np.arange(count) + rng.uniform(0.2, 0.8, count)) / count * 2.0 - 1.0 if count > 1 else np.zeros(1)
    for x in xs:
        told = dict(s["bush"])
        told["height"] = told["height"] * (1.0 - s.get("ends", 0.3) * abs(x) ** 2) * rng.uniform(1.0 - s.get("vary", 0.2), 1.0)
        grown = _woody(plant, rng, plants.bush(**told), (x * across, rng.uniform(-deep, deep)))
        for bloom in s.get("blooms", []):
            _blooms(plant, rng, bloom, grown)
    return plant


# ---- ferns ----

def _frond(plant: Plant, rng, z: float, foot, lean: float, long: float, bend: float, colours, lit: float, half: float, pinnae: int, back: float = 0.0, stalk=(96, 70, 44)) -> None:
    """One once-divided frond: a stalk with a ladder of narrow leaflets down both sides, broadest below the
    middle and running out to a point. The frond is seen a little from one side, so one row of leaflets
    looks shorter than the other."""
    pieces = 9
    t = np.linspace(0.0, 1.0, pieces + 1)
    angle = lean + bend * t ** 1.5
    steps = np.stack([np.sin(angle), np.cos(angle)], axis=1) * (long / pieces)
    spine = np.asarray(foot, np.float64) + np.concatenate([[[0.0, 0.0]], np.cumsum(steps[:-1], axis=0)])
    plant.line(z, spine, 0.007, _far(np.array(stalk) * (0.7 + 0.4 * lit), back))
    turned = rng.uniform(0.35, 1.0)
    near = rng.choice([-1.0, 1.0])
    low, high = _far(_tones(colours, lit * 0.45), back), _far(_tones(colours, 0.3 + lit * 0.7), back)
    for k in range(pinnae):
        share = 0.1 + 0.9 * (k + rng.uniform(0.2, 0.8)) / pinnae
        at, heading = _along(spine, angle, share)
        reach = half * np.sin(np.pi * min(share * 0.9 + 0.12, 1.0) ** 0.7) ** 0.8
        for side in (-1.0, 1.0):
            seen = 1.0 if side == near else turned
            _ribbon(plant, z + 1e-5 * (1 + (side == near)), at, heading + side * (1.3 - 0.45 * share) + rng.normal(0.0, 0.06), reach * seen * rng.uniform(0.85, 1.1), side * 0.3,
                    half * 0.2, low, high * rng.normal(1.0, 0.05) * (1.0 if side == near else 0.9), pieces=2, outline="lance")


def fern(rng: np.random.Generator, spec: dict) -> Plant:
    """A clump of fronds from one crown on the ground: the inner ones stand, the outer arch over to the
    ground, and last year's lie brown beneath them."""
    s = _look(spec)
    plant = Plant()
    long = s["long"] * rng.uniform(0.9, 1.08)
    for n in range(s.get("fronds", 40)):
        around = rng.uniform(0.0, 2.0 * np.pi)
        tip_over = s.get("spread", 1.35) * rng.uniform(0.0, 1.0) ** 0.7
        if "side" in s and rng.uniform() < 0.6:  # grown out to one side, as on a bank or under a log
            around = rng.normal(0.0 if s["side"] > 0 else np.pi, 0.9)
        dead = rng.uniform() < s.get("dead", 0.12)
        if dead:
            tip_over = rng.uniform(1.35, 1.6)
        lean = np.arctan2(np.sin(tip_over) * np.cos(around), np.cos(tip_over))
        seen = np.hypot(np.sin(tip_over) * np.cos(around), np.cos(tip_over))
        depth = np.sin(tip_over) * np.sin(around)
        lit = np.clip(0.5 + 0.35 * np.cos(tip_over) - 0.22 * np.sin(lean) + 0.2 * depth + rng.normal(0.0, 0.08), 0.0, 1.0)
        here = long * rng.uniform(0.6, 1.05) * max(seen, 0.4)
        bend = np.sign(lean if lean != 0.0 else 1.0) * s.get("droop", 0.9) * rng.uniform(0.5, 1.3) * (0.4 + 0.6 * tip_over / 1.35)
        z = depth * 0.3 + 1e-3 * n * 0.01
        foot = (rng.normal(0.0, 0.04), -0.09 * depth)
        if dead:
            _frond(plant, rng, z - 0.2, foot, lean, here * 0.8, bend * 0.3, s["old"], lit, s["half"] * 0.8, s.get("pinnae", 30), back=max(-depth, 0.0))
        else:
            _frond(plant, rng, z, foot, lean, here, bend, s["colours"], lit, s["half"] * rng.uniform(0.85, 1.1), s.get("pinnae", 30), back=max(-depth, 0.0))
    return plant


# ---- flowering herbs ----

def _stalk(plant: Plant, rng, z: float, foot, long: float, wide: float, colours, lean: float = 0.08, bend: float = 0.15, lit: float = 0.6):
    low = np.array(colours[0], np.float64) * (0.8 + 0.25 * lit)
    high = np.array(colours[1], np.float64) * (0.8 + 0.25 * lit)
    return _ribbon(plant, z, foot, rng.normal(0.0, lean), long, rng.normal(0.0, bend), wide, low, high, pieces=6, outline="stem", power=1.6)


def _stem_leaves(plant: Plant, rng, z: float, spine, angle, leaves: dict, lit: float) -> None:
    """Leaves up a stem, turn about on either side: `from` and `to` are shares of the stem, `long` is the
    lowest leaf's length and `short` the top one's as a share of it."""
    side = rng.choice([-1.0, 1.0])
    for k in range(leaves["count"]):
        share = leaves.get("from", 0.1) + (leaves.get("to", 0.7) - leaves.get("from", 0.1)) * (k + rng.uniform(0.0, 1.0)) / leaves["count"]
        at, heading = _along(spine, angle, share)
        side = -side
        t = k / max(leaves["count"] - 1, 1)
        long = leaves["long"] * (1.0 - (1.0 - leaves.get("short", 0.5)) * t) * rng.uniform(0.5, 1.1)  # some point at the eye and look short
        here = np.clip(lit + rng.normal(0.0, 0.15) - 0.15 * side, 0.0, 1.0)
        colours = leaves["colours"]
        if "tired" in leaves and rng.uniform() < leaves["tired"][0] * (1.0 - t):
            colours = leaves["tired"][1]
        _ribbon(plant, z + 1e-5 * (k % 7 + 1), at, heading + side * leaves.get("angle", 1.1) * rng.uniform(0.75, 1.2), long, side * leaves.get("droop", 0.5) * rng.uniform(0.3, 1.5), leaves["wide"],
                _tones(colours, here * 0.5), _tones(colours, 0.3 + here * 0.7), pieces=3, outline=leaves.get("outline", "lance"))


def _daisy(plant: Plant, rng, z: float, at, rays: int, long: float, ray_colours, eye: float, eye_colours, face: float, droop: float = 0.0, lit: float = 0.7) -> None:
    """A daisy head seen from the side or part face-on (`face` 0 edge-on to 1 full face); with `droop` its
    rays hang back from the eye, as a coneflower's do."""
    at = np.asarray(at, np.float64)
    for k in range(rays):
        around = 2.0 * np.pi * (k + rng.uniform(0.0, 0.6)) / rays
        out = np.array([np.cos(around), np.sin(around) * max(face, 0.25)])
        if droop:
            out = np.array([np.cos(around) * 0.9, -droop * (0.55 + 0.45 * abs(np.sin(around))) + 0.15 * np.sin(around) * face])
        tone = np.array(ray_colours[int(rng.integers(len(ray_colours)))], np.float64) * (0.74 + 0.3 * lit) * rng.normal(1.0, 0.05)
        heading = np.arctan2(out[0], out[1])
        _ribbon(plant, z + (1e-5 if np.sin(around) < 0 else -1e-5), at + out * eye * 0.5, heading, long * np.hypot(*out) * rng.uniform(0.85, 1.1), rng.normal(0.0, 0.2), long * 0.34, tone * 0.92, tone, pieces=2, outline="oval")
    dark, bright = (np.array(colour, np.float64) for colour in eye_colours)
    plant.disc(z + 2e-5, at + np.array([0.0, eye * 0.25 if droop else 0.0]), eye, dark * (0.8 + 0.2 * lit), sides=9, squash=max(face, 0.55) if not droop else 0.85)
    plant.disc(z + 3e-5, at + np.array([-eye * 0.25, eye * (0.5 if droop else 0.2)]), eye * 0.5, bright * (0.8 + 0.2 * lit), sides=7, squash=0.8)


def _fireweed(plant: Plant, rng, z: float, foot, s: dict, lit: float) -> None:
    """Chamerion angustifolium: one wand, willow leaves all the way up it, the top third a spire that flowers
    from the bottom up: long thin pods below, open magenta flowers in the middle, drooping buds at the tip."""
    long = s["height"] * rng.uniform(0.6, 1.05)
    spine, angle = _stalk(plant, rng, z, foot, long, 0.011, s.get("stalk", [(96, 80, 60), (150, 96, 96)]), 0.09, 0.2, lit)
    _stem_leaves(plant, rng, z, spine, angle, {**s["leaves"], "count": int(s["leaves"]["count"] * long / s["height"])}, lit)
    start = s.get("spire", 0.62)
    pods, buds = s.get("pods", 0.2), s.get("buds", 0.25)
    count = int(s.get("flowers", 46) * long / s["height"])
    for k in range(count):
        share = (k + rng.uniform(0.0, 1.0)) / count
        at, heading = _along(spine, angle, start + (1.0 - start) * share)
        side = rng.choice([-1.0, 1.0])
        wide = 0.05 * (1.0 - 0.55 * share)
        if share < pods:  # seed pods standing up off the stem, some split and spilling down
            way = heading + side * rng.uniform(0.45, 0.85)
            end = at + _way(way) * rng.uniform(0.05, 0.085)
            plant.line(z + 1e-5, [at, end], 0.005, np.array(s.get("pod", (150, 70, 96))) * (0.8 + 0.3 * lit) * rng.normal(1.0, 0.06))
            if rng.uniform() < s.get("fluff", 0.0):
                for j in range(3):  # the silk of the seeds, pulling out of the split pod
                    plant.line(z + 2e-5, [end, end + rng.normal(0.0, 0.013, 2) + np.array([0.0, 0.006])], 0.0045, np.array((226, 220, 214)) * rng.uniform(0.84, 1.0) * (0.8 + 0.2 * lit))
        elif share < 1.0 - buds:  # open flowers: four petals, paler toward the light
            place = at + np.array([side * rng.uniform(0.3, 1.0) * wide, rng.normal(0.0, 0.008)])
            plant.line(z + 1e-5, [at, place], 0.003, np.array(s.get("pod", (150, 70, 96))) * 0.9)
            tone = np.array(s["flower"][int(rng.integers(len(s["flower"])))], np.float64) * rng.normal(1.0, 0.05) * (0.76 + 0.28 * lit)
            size = s.get("petal", 0.014) * rng.uniform(0.85, 1.15)
            for j in range(4):
                around = rng.uniform(0.0, 2.0 * np.pi)
                plant.disc(z + 2e-5 + 1e-6 * j, place + np.array([np.cos(around), np.sin(around)]) * size * 0.6, size * 0.62, tone * (1.0 if j else 0.82), sides=6, squash=rng.uniform(0.6, 1.0), turn=around)
            plant.disc(z + 3e-5, place, size * 0.2, np.minimum(tone * 1.25 + 20.0, 255.0), sides=5)
        else:  # buds, hanging at first
            hang = (share - (1.0 - buds)) / buds
            way = heading + side * (2.3 - 1.9 * hang)
            end = at + _way(way) * 0.022 * (1.0 - 0.5 * hang)
            plant.line(z + 1e-5, [at, end], 0.007 * (1.0 - 0.5 * hang), np.array(s.get("bud", (170, 50, 110))) * (0.8 + 0.3 * lit) * rng.normal(1.0, 0.06))


def _lupine(plant: Plant, rng, z: float, foot, s: dict, lit: float) -> None:
    """A lupine's flower stem: bare below, then whorl on whorl of pea flowers, the lowest oldest and
    reddest-purple, the tip still tight grey-green bud."""
    long = s["height"] * rng.uniform(0.6, 1.05)
    spine, angle = _stalk(plant, rng, z, foot, long, 0.008, s.get("stalk", [(70, 96, 60), (130, 150, 110)]), 0.2, 0.2, lit)
    start = s.get("spire", 0.5)
    whorls = int((1.0 - start) * long / 0.016)
    old, young, pale, bud = (np.array(colour, np.float64) for colour in s["flower"])
    for k in range(whorls):
        share = k / max(whorls - 1, 1)
        at, heading = _along(spine, angle, start + (1.0 - start) * share)
        wide = s.get("thick", 0.022) * (1.0 - 0.72 * share ** 1.5)
        pods = share < s.get("pods", 0.0)
        for j in range(4):
            off = (j - 1.5) / 1.5
            place = at + np.array([np.cos(heading), -np.sin(heading)]) * off * wide + rng.normal(0.0, 0.002, 2)
            tone = old + (young - old) * min(share * 1.6, 1.0)
            if share > 0.82:
                tone = young + (bud - young) * (share - 0.82) / 0.18
            if pods:
                tone = np.array(s.get("pod", (140, 150, 120)))
            elif rng.uniform() < 0.3:
                tone = pale
            tone = tone * rng.normal(1.0, 0.06) * (0.74 + 0.3 * lit - 0.12 * off)
            if pods and (j in (1, 2) or k % 2):  # a pod here and there, standing off the stem
                continue
            plant.disc(z + 1e-5 + 1e-6 * (j == 1 or j == 2), place, 0.0095 * (1.0 - 0.5 * share) * (0.7 if pods else 1.0), tone, sides=6, squash=2.6 if pods else rng.uniform(0.8, 1.1), turn=-heading - off * 0.5)


def _palm_leaf(plant: Plant, rng, z: float, at, size: float, colours, lit: float, fingers: int = 8) -> None:
    """A lupine leaf: narrow leaflets spread like the fingers of a hand from the top of its stalk, seen at a slant."""
    tilt = rng.uniform(0.35, 0.9)
    turn = rng.uniform(0.0, 2.0 * np.pi)
    for k in range(fingers):
        around = turn + 2.0 * np.pi * k / fingers
        out = np.array([np.cos(around), np.sin(around) * tilt])
        tone = _tones(colours, np.clip(lit + 0.2 * out[1] - 0.15 * out[0] + rng.normal(0.0, 0.08), 0.0, 1.0))
        _ribbon(plant, z + 1e-6 * k, at, np.arctan2(out[0], out[1]), size * np.hypot(*out) * rng.uniform(0.85, 1.1), 0.0, size * 0.3, tone * 0.85, tone, pieces=2, outline="lance")


def _coneflower(plant: Plant, rng, z: float, foot, s: dict, lit: float) -> None:
    long = s["height"] * rng.uniform(0.6, 1.05)
    spine, angle = _stalk(plant, rng, z, foot, long, 0.007, s.get("stalk", [(70, 90, 50), (120, 130, 80)]), 0.1, 0.12, lit)
    _stem_leaves(plant, rng, z, spine, angle, s["leaves"], lit)
    _daisy(plant, rng, z + 1e-4, spine[-1], 14, s.get("ray", 0.045) * rng.uniform(0.85, 1.15), s["flower"], 0.02, s["eye"], rng.uniform(0.3, 0.8), droop=rng.uniform(0.5, 1.0), lit=lit)


def _sunflower(plant: Plant, rng, z: float, foot, s: dict, lit: float) -> None:
    """A prairie sunflower: a leafy stem with a head at its top and more on short side stalks below it."""
    long = s["height"] * rng.uniform(0.65, 1.05)
    spine, angle = _stalk(plant, rng, z, foot, long, 0.011, s.get("stalk", [(70, 90, 50), (126, 140, 84)]), 0.08, 0.15, lit)
    _stem_leaves(plant, rng, z, spine, angle, s["leaves"], lit)
    heads = [(spine[-1], 0.0)]
    for k in range(int(rng.integers(s.get("heads", (2, 5))[0], s.get("heads", (2, 5))[1] + 1))):
        at, heading = _along(spine, angle, rng.uniform(0.62, 0.95))
        end = at + _way(heading + rng.choice([-1.0, 1.0]) * rng.uniform(0.4, 0.9)) * rng.uniform(0.06, 0.16)
        plant.line(z, [at, end], 0.005, np.array(s.get("stalk", [(70, 90, 50), (126, 140, 84)])[1]) * 0.9)
        heads.append((end, 1e-5 * (k + 1)))
    for at, front in heads:
        _daisy(plant, rng, z + 1e-4 + front, at, 15, s.get("ray", 0.034) * rng.uniform(0.8, 1.15), s["flower"], s.get("disc", 0.013), s["eye"], rng.uniform(0.45, 1.0), lit=lit)


def _blazing_star(plant: Plant, rng, z: float, foot, s: dict, lit: float) -> None:
    """Liatris: a stiff wand, grassy leaves crowded up it and shortening, the top half a dense fuzzy spike
    that opens from the tip downward."""
    long = s["height"] * rng.uniform(0.6, 1.05)
    spine, angle = _stalk(plant, rng, z, foot, long, 0.009, s.get("stalk", [(70, 90, 56), (120, 130, 90)]), 0.07, 0.1, lit)
    _stem_leaves(plant, rng, z, spine, angle, s["leaves"], lit)
    start = s.get("spire", 0.52)
    open_, shut = (np.array(colour, np.float64) for colour in s["flower"])
    count = int((1.0 - start) * long / 0.011)
    for k in range(count):
        share = k / max(count - 1, 1)
        at, heading = _along(spine, angle, start + (1.0 - start) * share)
        for j in range(3):
            off = (j - 1.0) + rng.normal(0.0, 0.25)
            place = at + np.array([np.cos(heading), -np.sin(heading)]) * off * 0.009
            tone = (shut if share < s.get("shut", 0.3) else open_) * rng.normal(1.0, 0.07) * (0.76 + 0.3 * lit - 0.14 * off)
            plant.disc(z + 1e-5 + 1e-6 * (j == 1), place, 0.008, tone, sides=6, squash=rng.uniform(0.7, 1.0), turn=rng.uniform(0.0, 3.0))
            if share >= s.get("shut", 0.3) and j != 1:  # the fuzz of styles
                plant.line(z + 2e-5, [place, place + np.array([off * 0.014, rng.uniform(-0.006, 0.012)])], 0.003, np.minimum(tone * 1.15, 255.0))


def _goldenrod(plant: Plant, rng, z: float, foot, s: dict, lit: float) -> None:
    """Solidago: a leafy wand ending in a plume of arching one-sided branches, the flowers along their upper sides."""
    long = s["height"] * rng.uniform(0.6, 1.05)
    spine, angle = _stalk(plant, rng, z, foot, long, 0.008, s.get("stalk", [(70, 90, 50), (126, 130, 80)]), 0.09, 0.2, lit)
    _stem_leaves(plant, rng, z, spine, angle, s["leaves"], lit)
    start = s.get("spire", 0.74)
    dull, gold, bright = (np.array(colour, np.float64) for colour in s["flower"])
    branches = s.get("branches", 11)
    for k in range(branches):
        share = k / max(branches - 1, 1)
        at, heading = _along(spine, angle, start + (1.0 - start) * share)
        side = 1.0 if k % 2 else -1.0
        reach = s.get("plume", 0.17) * (1.0 - 0.75 * share) * rng.uniform(0.7, 1.1)
        branch, branch_angle = _ribbon(plant, z + 1e-5, at, heading + side * rng.uniform(0.5, 0.9), reach, side * rng.uniform(0.6, 1.3), 0.004, dull * 0.8, dull, pieces=4, outline="stem")
        for j in range(int(reach / 0.0035)):
            place, way = _along(branch, branch_angle, rng.uniform(0.05, 1.0))
            up = np.array([-np.cos(way), np.sin(way)]) * side  # the upper side of the branch
            tone = (gold + (bright - gold) * rng.uniform(0.0, 1.0) * lit) if rng.uniform() > 0.2 else dull
            plant.disc(z + 2e-5, place + up * rng.uniform(0.0, 0.014) + rng.normal(0.0, 0.003, 2), rng.uniform(0.005, 0.008), tone * rng.normal(1.0, 0.05), sides=6)


_HERBS = {"fireweed": _fireweed, "lupine": _lupine, "coneflower": _coneflower, "sunflower": _sunflower, "blazing star": _blazing_star, "goldenrod": _goldenrod}


def herbs(rng: np.random.Generator, spec: dict) -> Plant:
    """A stand of flowering stems: `stems` lists, for each sort, [which of _HERBS, fewest, most, its settings];
    they stand along `across` metres either side of the middle. `mound` is a clump of hand-shaped leaves at
    their feet (lupine); `grass` a little bunch grass in among them (see _tuft)."""
    s = _look(spec)
    plant = Plant()
    across, deep = s.get("across", 0.4), s.get("deep", 0.15)
    mound = s.get("mound")  # [leaves, height, leaf size, colours]
    if mound:
        for _ in range(mound[0]):
            lean = rng.normal(0.0, 0.55)
            z = rng.uniform(-1.0, 1.0) * deep
            x = rng.normal(0.0, across * 0.35)
            lit = np.clip(0.55 - 0.3 * np.sin(lean) + 0.25 * z / max(deep, 1e-6) + rng.normal(0.0, 0.1), 0.0, 1.0)
            spine, angle = _ribbon(plant, z, (x, -0.3 * z), lean, mound[1] * rng.uniform(0.1, 1.0), rng.normal(0.0, 0.4), 0.004, _tones(mound[3], 0.2), _tones(mound[3], 0.5), pieces=3, outline="stem")
            _palm_leaf(plant, rng, z + 1e-5, spine[-1], mound[2] * rng.uniform(0.75, 1.15), mound[3], lit)
    if s.get("grass"):
        for _ in range(s.get("grass_tufts", 2)):
            _tuft(plant, rng, s["grass"], (rng.uniform(-0.7, 0.7) * across, rng.uniform(-1.0, 0.5) * deep))
    for name, fewest, most, told in s["stems"]:
        for _ in range(int(rng.integers(fewest, most + 1))):
            x = np.clip(rng.normal(0.0, 0.5), -1.0, 1.0) * across
            z = rng.uniform(-1.0, 1.0) * deep
            lit = np.clip(0.62 - 0.2 * x / max(across, 1e-6) + 0.22 * z / max(deep, 1e-6) + rng.normal(0.0, 0.08), 0.0, 1.0)
            size = 1.0 - s.get("ends", 0.3) * abs(x / max(across, 1e-6)) ** 2
            _HERBS[name](plant, rng, z, (x, -0.3 * z), {**told, "height": told["height"] * size}, lit)
    return plant


# ---- maize ----

def corn(rng: np.random.Generator, spec: dict) -> Plant:
    """A few plants of a maize row, seen from the side of the row: a jointed stalk, a long arching leaf from
    every joint turn about, the tassel on top and an ear or two at half height. `dry` is the crop left
    standing to dry down: tan, its leaves hanging and tattered, the ears tipped over."""
    s = _look(spec)
    plant = Plant()
    dry = s.get("dry", False)
    count = int(rng.integers(s["plants"][0], s["plants"][1] + 1))
    colours = s["colours"]
    for n in range(count):
        x = ((n + rng.uniform(0.3, 0.7)) / count * 2.0 - 1.0) * s["across"]
        z = rng.uniform(-1.0, 1.0) * s.get("deep", 0.08)
        long = s["height"] * rng.uniform(0.86, 1.05)
        lit = np.clip(0.6 + 0.3 * z / max(s.get("deep", 0.08), 1e-6) + rng.normal(0.0, 0.08), 0.0, 1.0)
        stalk = [np.array(colour, np.float64) * (0.8 + 0.25 * lit) for colour in s["stalk"]]
        spine, angle = _ribbon(plant, z, (x, -0.3 * z), rng.normal(0.0, 0.035), long, rng.normal(0.0, 0.07), s.get("thick", 0.03), stalk[0], stalk[1], pieces=8, outline="stem", power=1.5)
        joints = int(long / 0.19)
        side = rng.choice([-1.0, 1.0])
        ear_at = int(joints * rng.uniform(0.4, 0.5))
        for k in range(1, joints):
            share = k / joints * 0.93
            at, heading = _along(spine, angle, share)
            across = np.array([np.cos(heading), -np.sin(heading)]) * s.get("thick", 0.03) * 0.5 * (1.0 - 0.55 * share)
            plant.line(z + 1e-5, [at - across, at + across], 0.006, stalk[0] * 0.8)
            side = -side
            seen = rng.uniform(0.4, 1.0)
            reach = s.get("leaf", 0.85) * (0.55 + 0.45 * np.sin(np.pi * min(share * 1.15, 1.0))) * rng.uniform(0.85, 1.1)
            here = np.clip(lit + 0.2 * share - 0.15 * side + rng.normal(0.0, 0.1), 0.0, 1.0)
            wide = s.get("leaf_wide", 0.085) * rng.uniform(0.8, 1.1)
            if dry:  # limp and frayed: out a little way, then straight down the stalk
                reach *= rng.uniform(0.45, 0.8)
                wide *= rng.uniform(0.3, 0.5)
                first = rng.uniform(0.4, 0.9)
                bend, power = side * (rng.uniform(2.75, 3.2) - first), 0.28
            else:
                bend, power, first = side * rng.uniform(1.1, 2.1) * (0.6 + 0.4 * seen), 1.7, rng.uniform(0.35, 0.65)
            if k <= 2 and not dry:
                colours_here = s.get("fired", colours)  # the lowest leaves yellow off first
            else:
                colours_here = colours
            _ribbon(plant, z + (2e-5 if side * SUN[0] > 0 else -2e-5) + 1e-6 * k, at, heading + side * first, reach * (0.55 + 0.45 * seen), bend, wide,
                    _tones(colours_here, here * 0.45), _tones(colours_here, 0.35 + here * 0.65) * rng.normal(1.0, 0.05), pieces=7, outline="lance", power=power, rib=_tones(s["rib"], 0.4 + 0.5 * here))
            if k == ear_at or (k == ear_at + 1 and rng.uniform() < s.get("second_ear", 0.25)):  # the ear in its husk, silk at its tip
                way = heading - side * (rng.uniform(2.3, 2.9) if dry else rng.uniform(0.3, 0.5))
                ear, ear_angle = _ribbon(plant, z + 3e-5, at, way, s.get("ear", 0.24) * rng.uniform(0.85, 1.1), rng.normal(0.0, 0.1), 0.058, _tones(s["husk"], 0.35 * here), _tones(s["husk"], 0.45 + 0.5 * here), pieces=4, outline="oval")
                for j in range(9):
                    silk = ear_angle[-1] + rng.normal(0.0, 0.7)
                    plant.line(z + 4e-5, [ear[-1] - _way(ear_angle[-1]) * 0.02, ear[-1] + _way(silk) * rng.uniform(0.02, 0.06)], 0.004, np.array(s["silk"]) * rng.uniform(0.8, 1.1))
        if s.get("tassel", True) and rng.uniform() < s.get("tasselled", 1.0):
            top, heading = spine[-1], float(angle[-1])
            tone = np.array(s["tassel_colour"], np.float64)
            _ribbon(plant, z, top, heading, 0.26 * rng.uniform(0.8, 1.1), rng.normal(0.0, 0.2), 0.012, tone * 0.8, tone, pieces=3, outline="stem")
            for j in range(int(rng.integers(7, 13)) if not dry else int(rng.integers(3, 7))):
                way = heading + rng.choice([-1.0, 1.0]) * rng.uniform(0.3, 1.1)
                start = top + _way(heading) * rng.uniform(0.0, 0.1)
                _ribbon(plant, z + 1e-5, start, way, rng.uniform(0.1, 0.2), np.sign(way - heading) * rng.uniform(0.2, 0.9), 0.007, tone * 0.8, tone * rng.uniform(0.9, 1.1), pieces=3, outline="stem")
    return plant


# ---- colours: dark, middle, sunlit ----
BLUESTEM = [(38, 64, 46), (84, 124, 82), (148, 180, 118)]
COPPER = [(86, 44, 34), (148, 82, 56), (204, 136, 92)]
LITTLE_BLUE = [(44, 72, 66), (98, 138, 122), (164, 196, 170)]
RUST = [(118, 52, 28), (188, 100, 50), (236, 160, 94)]
GRAMA = [(74, 86, 58), (132, 146, 98), (194, 200, 144)]
GRAMA_CURED = [(128, 110, 70), (188, 168, 112), (230, 214, 160)]
BUNCH = [(64, 82, 62), (120, 140, 102), (184, 196, 150)]
BUNCH_CURED = [(124, 110, 72), (184, 168, 116), (228, 216, 166)]
DESERT_STRAW = [(132, 120, 90), (190, 178, 136), (232, 222, 182)]
CORD_GREEN = [(34, 78, 28), (92, 152, 48), (176, 210, 88)]
CORD_GOLD = [(118, 92, 38), (194, 160, 66), (240, 212, 120)]
SAW_GREEN = [(52, 72, 50), (110, 134, 88), (176, 190, 130)]
CATTAIL = [(28, 66, 40), (78, 128, 72), (150, 190, 114)]
CATTAIL_FALL = [(110, 96, 50), (176, 160, 88), (224, 208, 136)]
MEADOW = [(34, 72, 28), (84, 138, 52), (156, 196, 92)]

COTTONGRASS = [(62, 76, 44), (120, 136, 72), (178, 188, 112)]

STRAW_CULM = [(150, 132, 84), (220, 204, 150)]

BIRCH_GREEN = [(22, 50, 24), (60, 108, 46), (136, 174, 82)]
BIRCH_GOLD = [(140, 64, 16), (210, 116, 32), (240, 170, 66)]
BIRCH_RED = [(96, 20, 16), (172, 46, 28), (222, 96, 46)]
WILLOW_GREY = [(48, 66, 54), (108, 132, 106), (178, 194, 160)]
WILLOW_FALL = [(96, 90, 40), (168, 158, 70), (220, 208, 110)]
ALDER = [(12, 38, 20), (38, 90, 40), (102, 152, 68)]
SALAL = [(8, 28, 18), (26, 68, 36), (112, 158, 84)]
RHODO = [(8, 26, 16), (26, 62, 32), (82, 122, 62)]
BLUEBERRY = [(30, 58, 28), (78, 124, 54), (152, 188, 96)]
BLUEBERRY_FALL = [(88, 14, 22), (164, 30, 36), (220, 74, 56)]
LABRADOR_TEA = [(22, 38, 24), (58, 82, 48), (118, 138, 86)]
COTTON_LEAF = [(28, 56, 28), (70, 114, 52), (140, 174, 94)]
COTTON_DRY = [(84, 60, 40), (136, 104, 70), (180, 150, 108)]

SWORD_FERN = [(10, 34, 18), (32, 84, 38), (104, 154, 72)]
FERN_OLD = [(70, 50, 30), (124, 92, 56), (170, 136, 90)]
HERB_LEAF = [(30, 62, 32), (72, 118, 56), (144, 178, 98)]
FIREWEED_FALL = [(120, 30, 30), (196, 70, 50), (236, 150, 70)]
LUPINE_LEAF = [(34, 66, 44), (80, 126, 78), (150, 188, 128)]
CORN_GREEN = [(22, 66, 28), (58, 126, 46), (138, 188, 86)]
CORN_FIRED = [(110, 104, 40), (176, 164, 70), (220, 206, 110)]
CORN_DRY = [(128, 100, 58), (194, 166, 108), (232, 212, 158)]

FIREWEED = {"height": 1.6, "spire": 0.6, "flowers": 54, "pods": 0.18, "buds": 0.28, "flower": [(214, 60, 150), (226, 84, 168), (196, 46, 132)], "petal": 0.015,
            "leaves": {"count": 34, "from": 0.08, "to": 0.62, "long": 0.13, "short": 0.6, "wide": 0.017, "angle": 1.15, "droop": 0.5, "colours": HERB_LEAF, "tired": [0.07, FIREWEED_FALL]}}
LUPINE = {"height": 0.75, "spire": 0.5, "thick": 0.024, "flower": [(110, 70, 170), (84, 84, 200), (214, 208, 248), (150, 166, 150)]}
PRAIRIE_LEAF = [(40, 66, 36), (86, 120, 60), (150, 176, 100)]
CONEFLOWER = {"height": 0.9, "flower": [(214, 124, 180), (196, 96, 164), (230, 150, 196)], "eye": [(104, 50, 26), (206, 116, 40)], "ray": 0.056,
              "leaves": {"count": 6, "from": 0.05, "to": 0.5, "long": 0.14, "short": 0.5, "wide": 0.03, "angle": 0.8, "droop": 0.4, "colours": PRAIRIE_LEAF}}
SUNFLOWER = {"height": 1.45, "flower": [(244, 198, 28), (250, 216, 60), (236, 180, 20)], "eye": [(100, 66, 24), (170, 120, 40)], "ray": 0.036, "disc": 0.013, "heads": (2, 5),
             "leaves": {"count": 16, "from": 0.1, "to": 0.85, "long": 0.16, "short": 0.5, "wide": 0.028, "angle": 1.0, "droop": 0.9, "colours": [(50, 74, 44), (100, 130, 76), (164, 184, 120)]}}
BLAZING_STAR = {"height": 1.1, "spire": 0.5, "shut": 0.3, "flower": [(186, 84, 190), (120, 96, 110)],
                "leaves": {"count": 30, "from": 0.03, "to": 0.5, "long": 0.2, "short": 0.2, "wide": 0.007, "angle": 0.6, "droop": 0.5, "outline": "blade", "colours": PRAIRIE_LEAF}}
GOLDENROD = {"height": 1.2, "spire": 0.72, "plume": 0.2, "branches": 15, "flower": [(150, 130, 40), (232, 190, 34), (250, 222, 90)],
             "leaves": {"count": 26, "from": 0.1, "to": 0.76, "long": 0.1, "short": 0.5, "wide": 0.015, "angle": 1.0, "droop": 0.4, "colours": PRAIRIE_LEAF}}
PRAIRIE_GRASS = {"height": 0.45, "blades": 90, "foot": 0.1, "splay": 0.6, "droop": 0.7, "wide": 0.008, "colours": BLUESTEM, "dry": (190, 170, 110), "dry_share": 0.3}

# woods: dark, middle, sunlit (and what marks the bark)
BIRCH_TWIG = {"colours": [(26, 20, 20), (58, 44, 40), (96, 78, 70)]}
WILLOW_WOOD = {"colours": [(70, 56, 32), (128, 108, 62), (182, 162, 104)]}
ALDER_BARK = {"colours": [(62, 60, 56), (116, 112, 104), (164, 160, 148)], "marks": ("fleck", [(196, 190, 176), (80, 76, 70)], 0.7)}
SALAL_TWIG = {"colours": [(76, 30, 28), (146, 66, 52), (190, 110, 84)]}
RHODO_BARK = {"colours": [(60, 42, 36), (110, 82, 68), (156, 126, 106)], "marks": ("streak", [(84, 60, 50), (140, 112, 94)], 0.8)}
BLUEBERRY_TWIG = {"colours": [(60, 62, 34), (110, 104, 56), (160, 150, 90)]}
COTTON_STALK = {"colours": [(66, 46, 34), (116, 86, 62), (164, 132, 100)]}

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
            {"height": 1.0, "foot": 0.2, "blades": 420, "droop": 0.95, "culms": {"count": 9, "height": 1.7}},   # early summer: mostly leaf, the first few stems up
            {"height": 1.2, "foot": 0.28, "blades": 520, "tilt": 0.16, "culms": {"count": 54, "height": 2.35}},
            {"colours": COPPER, "dry": (214, 168, 110), "dry_share": 0.35, "droop": 0.95, "culms": {"colours": [(120, 60, 44), (190, 104, 70)], "head": {"colour": (140, 84, 70)}}},
            {"colours": COPPER, "dry": (214, 168, 110), "dry_share": 0.35, "droop": 0.95, "height": 0.95, "foot": 0.26, "tilt": -0.2, "culms": {"count": 50, "height": 2.3, "colours": [(120, 60, 44), (190, 104, 70)], "head": {"colour": (140, 84, 70)}}},
        ]}),
    # Schizachyrium scoparium: a fine upright bunch, blue-green with purplish stems; in autumn rust-orange, its upper stems flecked with white fluff
    "little_bluestem": ("grass", "S", 5, {
        "height": 0.42, "blades": 240, "foot": 0.09, "splay": 0.45, "droop": 0.6, "wide": 0.007, "colours": LITTLE_BLUE, "dry": (190, 150, 110), "dry_share": 0.12, "flat": 0.15,
        "thatch": [24, (156, 132, 100)],
        "culms": {"count": 46, "height": 0.85, "least": 0.6, "splay": 0.38, "lean": 0.08, "bend": 0.2, "wide": 0.005, "colours": [(84, 100, 96), (136, 104, 124)],
                  "leaves": [3, 0.16, 0.005, 0.45, 0.8, 0.7], "head": {"kind": "fluff", "colour": (150, 120, 130), "fluff": (214, 206, 204), "long": 0.04, "wide": 0.006, "count": 2, "share": 0.4}},
        "looks": [
            {},
            {"height": 0.34, "foot": 0.07, "tilt": 0.2, "culms": {"count": 34, "height": 0.6}},
            {"colours": RUST, "dry": (226, 176, 116), "dry_share": 0.3, "culms": {"colours": [(140, 60, 36), (214, 120, 66)], "head": {"colour": (206, 130, 80), "fluff": (250, 244, 232), "count": 6, "share": 0.9}}},
            {"colours": RUST, "dry": (226, 176, 116), "dry_share": 0.3, "height": 0.48, "foot": 0.12, "tilt": -0.18, "culms": {"count": 60, "height": 1.0, "colours": [(140, 60, 36), (214, 120, 66)], "head": {"colour": (206, 130, 80), "fluff": (250, 244, 232), "count": 6, "share": 0.9}}},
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
            {"colours": BUNCH_CURED, "dry_share": 0.5, "height": 0.32, "tilt": 0.22, "culms": {"count": 46, "height": 0.85}},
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
            {"tufts": (1, 1), "height": 0.36, "foot": 0.09, "blades": 110, "tilt": -0.2, "culms": {"count": 26, "height": 0.66}},
            {"colours": [(96, 110, 74), (156, 164, 108), (212, 212, 150)], "dry_share": 0.3, "culms": {"count": 10, "height": 0.45, "head": {"kind": "eyelash", "colour": (150, 120, 96), "long": 0.03, "wide": 0.007}}},  # black grama after rain
            {"tufts": (2, 3), "across": 0.26, "height": 0.26, "dry": (150, 148, 138), "dry_share": 0.7, "culms": {"count": 8, "height": 0.48, "nod": 0.5}},
        ]}),
    # ---- marsh ----
    # Spartina alterniflora: stiff shoots in an even sward, each stem's leaves standing off it alternately; yellow-green, gold by autumn
    "cordgrass": ("grass", "M", 4, {
        "tufts": (64, 76), "across": 1.15, "deep": 0.3, "ends": 0.4, "vary": 0.25,
        "height": 0.6, "blades": 9, "foot": 0.03, "splay": 0.3, "droop": 0.3, "wide": 0.012, "colours": CORD_GREEN, "dry": (200, 190, 110), "dry_share": 0.15, "flat": 0.0, "ruffle": 0.15,
        "culms": {"count": 1.6, "height": 1.35, "least": 0.75, "splay": 0.1, "lean": 0.07, "bend": 0.08, "wide": 0.012, "colours": [(70, 96, 40), (150, 180, 80)],
                  "leaves": [7, 0.5, 0.014, 0.3, 0.5, 1.0], "leaf_power": 2.2, "head": {"kind": "cord", "colour": (190, 184, 120), "long": 0.16, "wide": 0.007, "share": 0.05}},
        "looks": [
            {},
            {"culms": {"height": 1.75, "leaves": [9, 0.6, 0.016, 0.3, 0.5, 1.0]}, "height": 0.8, "tufts": (52, 60), "across": 1.0},
            {"culms": {"height": 0.7, "leaves": [5, 0.32, 0.01, 0.36, 0.45, 1.0]}, "height": 0.35, "tufts": (70, 84), "across": 0.9, "deep": 0.2},
            {"colours": CORD_GOLD, "dry": (226, 206, 150), "dry_share": 0.4, "culms": {"height": 1.2, "colours": [(130, 104, 44), (206, 176, 84)], "head": {"colour": (226, 208, 150), "share": 0.5}}},
        ]}),
    # Cladium jamaicense: fans of long stiff keeled leaves that arch over only at their tips, grey-green and brown-tipped; rusty flower heads nod above them
    "sawgrass": ("grass", "M", 4, {
        "tufts": (10, 13), "across": 0.95, "deep": 0.22, "ends": 0.3, "vary": 0.2,
        "height": 1.7, "blades": 40, "foot": 0.07, "splay": 0.32, "droop": 1.0, "power": 3.2, "wide": 0.02, "colours": SAW_GREEN, "dry": (186, 150, 92), "dry_share": 0.45, "flat": 0.06, "ruffle": 0.13,
        "rib": (190, 200, 140), "thatch": [8, (150, 124, 84)], "least": 0.5,
        "culms": {"count": 0.7, "height": 2.6, "least": 0.8, "splay": 0.12, "lean": 0.05, "bend": 0.1, "wide": 0.014, "colours": [(96, 110, 60), (150, 140, 84)],
                  "head": {"kind": "saw", "colour": (124, 76, 46), "long": 0.24, "wide": 0.011, "tiers": 7}},
        "looks": [
            {},
            {"height": 1.3, "tilt": 0.12, "culms": {"count": 0.25, "height": 1.8}, "tufts": (11, 14), "across": 0.8},
            {"height": 2.0, "culms": {"count": 1.0, "height": 3.0}, "tufts": (9, 11)},
            {"colours": [(70, 76, 44), (136, 136, 76), (196, 186, 112)], "dry_share": 0.65, "height": 1.6, "culms": {"count": 0.5, "height": 2.3}},
        ]}),
    # Typha: erect strap leaves a finger or two wide, some bent over, and the brown sausage heads on their own stalks among them
    "cattail": ("grass", "M", 4, {
        "tufts": (10, 14), "across": 0.6, "deep": 0.16, "ends": 0.3, "vary": 0.2,
        "height": 2.05, "blades": 9, "foot": 0.035, "splay": 0.14, "droop": 0.3, "power": 4.0, "wide": 0.024, "outline": "strap", "colours": CATTAIL, "dry": (196, 180, 118), "dry_share": 0.2, "flat": 0.0, "ruffle": 0.07,
        "broken": 0.1, "least": 0.6, "thatch": [3, (176, 156, 104)], "pieces": 12,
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
            {"wide": 1.1, "height": 0.12, "lumps": (12, 15), "covers": [LICHEN_CREAM, LICHEN_CREAM, LICHEN_GREEN, SPRIGS]},
            {"wide": 0.6, "height": 0.07, "lumps": (6, 8), "covers": [LICHEN_GREY, LICHEN_GREY, LICHEN_GREEN]},
            {"wide": 1.0, "height": 0.12, "covers": [LICHEN_GREY, LICHEN_CREAM, LICHEN_GREEN, SPRIGS]},
            {"wide": 0.9, "height": 0.12, "lumps": (8, 10), "covers": [LICHEN_GREEN, LICHEN_CREAM, SPRIGS]},
        ]}),
    # ---- dwarf shrubs and thickets of the north ----
    # Betula nana and glandulosa: thin dark ascending stems and coin-round leaves no bigger than a thumbnail; orange to red in autumn
    "dwarf_birch": ("shrub", "S", 5, {
        "bush": {"height": 0.7, "wide": 0.8, "leaves": BIRCH_GREEN, "wood": BIRCH_TWIG, "stems": 14, "count": 3000, "leaf_long": 0.02, "shape": "oval", "habit": "any", "outline": "dome",
                 "leaf": {"wide": 0.019, "spread": 0.02}, "girth": 0.012, "splay": 0.8, "gnarl": 0.3, "dense": 0.6, "dead": 0.5, "up": 0.3, "twig": 0.003, "leafy": 16.0, "stems_spread": 0.2,
                 "crown": {"from": 0.8, "clumps": 26, "clump": 0.07, "shell": 0.45, "points": 1400}},
        "looks": [
            {},
            {"bush": {"height": 0.42, "wide": 1.1, "count": 2400}},
            {"bush": {"height": 0.98, "wide": 0.65, "count": 3800, "stems": 11}},
            {"bush": {"height": 0.6, "wide": 0.9, "leaves": BIRCH_GOLD}},
            {"bush": {"height": 0.85, "wide": 0.7, "leaves": BIRCH_RED, "count": 2600}},
        ]}),
    # the low willows of tundra and northern rivers (diamondleaf, grayleaf, feltleaf): many upright wands, grey-green lance leaves, pale catkins in spring
    "arctic_willow": ("shrub", "M", 4, {
        "bushes": (2, 3), "across": 0.5, "deep": 0.2,
        "bush": {"height": 1.3, "wide": 0.5, "leaves": WILLOW_GREY, "wood": WILLOW_WOOD, "stems": 8, "count": 4200, "leaf_long": 0.06, "shape": "lance", "habit": "up", "outline": "vee",
                 "leaf": {"wide": 0.017, "spread": 0.04}, "splay": 0.45, "gnarl": 0.16, "up": 0.3, "dense": 0.9, "dead": 0.25, "leafy": 10.0, "crown": {"from": 1.6, "clumps": 18}},
        "looks": [
            {},
            {"bushes": (3, 4), "across": 0.6, "bush": {"height": 0.5, "wide": 0.9, "count": 2600, "outline": "dome", "leaf_long": 0.045}},
            {"bush": {"height": 2.0, "wide": 0.42, "count": 5200}, "across": 0.7, "blooms": [{"kind": "catkin", "share": 0.16, "size": 0.05, "thick": 0.32, "most": 1, "colours": [(238, 232, 190), (176, 176, 120)]}]},
            {"bush": {"height": 0.9, "wide": 0.65, "leaves": WILLOW_FALL, "count": 3400}},
        ]}),
    # Alnus viridis: a wall of brush, the stems bowed out and up from the root, dark green toothed oval leaves, little dark cones
    "alder_thicket": ("shrub", "M", 4, {
        "bushes": (3, 4), "across": 1.5, "deep": 0.5, "ends": 0.2,
        "bush": {"height": 3.0, "wide": 0.48, "leaves": ALDER, "wood": ALDER_BARK, "stems": 9, "count": 6000, "leaf_long": 0.09, "shape": "oval", "habit": "any", "outline": "dome",
                 "leaf": {"wide": 0.066, "spread": 0.03}, "splay": 0.7, "wave": 0.08, "gnarl": 0.2, "up": 0.3, "dense": 1.3, "dead": 0.15, "girth": 0.07, "leafy": 9.0, "stems_spread": 0.16,
                 "crown": {"from": 1.2, "clumps": 22, "clump": 0.08, "shell": 0.6, "points": 1400}},
        "blooms": [{"kind": "cone", "share": 0.07, "size": 0.022, "colours": [(50, 36, 28), (84, 64, 48)], "sun": False}],
        "looks": [
            {},
            {"bush": {"height": 2.3, "wide": 0.5, "outline": "tall", "count": 4200, "leafy": 6.0, "splay": 0.85, "stems": 7, "crown": {"from": 1.8}}, "across": 0.9, "bushes": (2, 3), "vary": 0.4},   # young and open: the bowed stems show
            {"bush": {"height": 3.9, "wide": 0.36, "count": 6800}, "bushes": (3, 4), "across": 1.5, "vary": 0.35},
            {"bush": {"height": 2.9, "wide": 0.5, "outline": "round", "leafy": 7.0, "crown": {"from": 1.6}}, "bushes": (2, 3), "across": 1.3, "vary": 0.3, "blooms": [{"kind": "catkin", "share": 0.14, "size": 0.07, "thick": 0.16, "most": 3, "hang": True, "colours": [(196, 186, 96), (140, 120, 60)]}]},
        ]}),
    # ---- forest understorey ----
    # Gaultheria shallon: a dense bank of leathery egg-shaped leaves on zigzag reddish twigs; pinkish bells, then dark berries
    "salal": ("shrub", "M", 4, {
        "bushes": (2, 3), "across": 0.6, "deep": 0.3, "ends": 0.25,
        "bush": {"height": 1.2, "wide": 0.75, "leaves": SALAL, "wood": SALAL_TWIG, "stems": 10, "count": 3600, "leaf_long": 0.09, "shape": "egg", "habit": "out", "outline": "dome",
                 "leaf": {"wide": 0.062, "spread": 0.03, "vary": 0.12, "curl": 0.1}, "gnarl": 0.34, "dense": 1.5, "dead": 0.12, "splay": 0.65, "up": 0.35, "leafy": 9.0, "twig": 0.006,
                 "crown": {"from": 1.0, "clumps": 24, "clump": 0.09, "shell": 0.6, "points": 1300}},
        "looks": [
            {"blooms": [{"kind": "bells", "share": 0.1, "size": 0.03, "colours": [(240, 214, 214), (226, 170, 180)]}]},
            {"bush": {"height": 0.6, "wide": 1.0, "count": 2400}, "bushes": (3, 4), "across": 0.7},
            {"bush": {"height": 1.9, "wide": 0.6, "count": 4600}, "across": 0.8, "blooms": [{"kind": "berry", "share": 0.08, "size": 0.022, "colours": [(30, 24, 50), (90, 84, 130)]}]},
            {"bush": {"height": 0.95, "wide": 0.85}},
        ]}),
    # great laurel, Catawba and Pacific rhododendron: crooked bare limbs under whorls of long leathery leaves; domed trusses of rose-pink flowers
    "rhododendron": ("shrub", "M", 5, {
        "bush": {"height": 3.0, "wide": 0.62, "leaves": RHODO, "wood": RHODO_BARK, "stems": 5, "count": 5200, "leaf_long": 0.15, "shape": "lance", "habit": "any", "outline": "dome",
                 "leaf": {"wide": 0.05, "spread": 0.022, "curl": 0.12}, "leafy": 3.0, "gnarl": 0.3, "wave": 0.1, "lean": 0.16, "splay": 0.55, "dense": 1.4, "dead": 0.1, "girth": 0.1,
                 "crown": {"clumps": 18, "clump": 0.09}},
        "looks": [
            {},
            {"blooms": [{"kind": "truss", "share": 0.6, "size": 0.11, "florets": 16, "forward": 0.06, "colours": [(222, 96, 152), (190, 60, 120), (248, 176, 208)]}]},
            {"bush": {"height": 2.2, "wide": 0.75}, "blooms": [{"kind": "truss", "share": 0.3, "size": 0.11, "florets": 16, "forward": 0.06, "colours": [(230, 124, 168), (200, 80, 134), (250, 196, 220)]}]},
            {"bush": {"height": 3.8, "wide": 0.55, "stems": 4, "count": 6000}},
            {"bush": {"height": 2.6, "wide": 0.7}, "blooms": [{"kind": "truss", "share": 0.45, "size": 0.1, "florets": 16, "forward": 0.06, "colours": [(244, 226, 232), (232, 170, 196), (255, 248, 248)]}]},  # great laurel: white flushed pink
        ]}),
    # lowbush blueberry and huckleberry of the barrens, with Labrador tea: knee-high and twiggy; the barrens go crimson in autumn
    "blueberry_heath": ("shrub", "S", 6, {
        "bushes": (3, 5), "across": 0.4, "deep": 0.15, "ends": 0.35, "vary": 0.3,
        "bush": {"height": 0.35, "wide": 0.7, "leaves": BLUEBERRY, "wood": BLUEBERRY_TWIG, "stems": 9, "count": 1700, "leaf_long": 0.026, "shape": "oval", "habit": "up", "outline": "dome",
                 "leaf": {"wide": 0.014, "spread": 0.03}, "girth": 0.009, "splay": 0.7, "dense": 0.8, "dead": 0.3, "twig": 0.003, "leafy": 12.0, "up": 0.3, "crown": {"from": 1.0, "clumps": 20, "clump": 0.08}},
        "looks": [
            {"blooms": [{"kind": "berry", "share": 0.12, "size": 0.012, "most": 3, "colours": [(60, 70, 130), (140, 150, 196)]}]},
            {"bush": {"height": 0.22, "wide": 0.9, "count": 1100}, "bushes": (4, 6)},
            {"bush": {"height": 0.7, "wide": 0.55, "count": 2600, "leaves": LABRADOR_TEA, "leaf_long": 0.04, "shape": "lance", "leaf": {"wide": 0.011}, "wood": BIRCH_TWIG}, "bushes": (2, 3), "across": 0.3,
             "blooms": [{"kind": "truss", "share": 0.3, "size": 0.028, "florets": 8, "colours": [(244, 244, 236), (220, 224, 206), (255, 255, 250)]}]},
            {"bush": {"leaves": BLUEBERRY_FALL}},
            {"bush": {"height": 0.24, "wide": 0.9, "count": 1100, "leaves": BLUEBERRY_FALL}, "bushes": (4, 6)},
            {"bush": {"height": 0.5, "wide": 0.6, "count": 2000, "leaves": [(96, 30, 20), (176, 80, 36), (230, 150, 60)]}, "bushes": (3, 4), "across": 0.3},   # huckleberry turning
        ]}),
    # ---- crops ----
    # upland cotton at picking: a waist-high bush on one stem, the bolls burst white all through it, the leaves going or gone
    "cotton": ("shrub", "S", 5, {
        "bushes": (2, 3), "across": 0.28, "deep": 0.08, "ends": 0.1, "vary": 0.15,
        "bush": {"height": 1.05, "wide": 0.3, "leaves": COTTON_LEAF, "wood": COTTON_STALK, "stems": 1, "count": 620, "leaf_long": 0.1, "shape": "lobed", "habit": "any", "outline": "tall",
                 "leaf": {"wide": 0.1, "spread": 0.04, "curl": 0.0, "odd": [(0.12, (150, 110, 60), "any")]}, "girth": 0.022, "gnarl": 0.2, "dense": 0.8, "dead": 0.2, "bole": 0.08, "up": 0.2,
                 "crown": {"clumps": 12, "clump": 0.12, "from": 1.5}},
        "blooms": [{"kind": "boll", "share": 0.2, "size": 0.05, "where": "twigs", "leafy": 5.0, "sun": False, "above": 0.2, "forward": 0.06, "colours": [(252, 252, 248), (212, 214, 220), (110, 80, 56)]}],
        "looks": [
            {},
            {"bush": {"height": 0.85, "count": 500}},
            {"bush": {"count": 110, "leaves": COTTON_DRY}, "blooms": [{"kind": "boll", "share": 0.24, "size": 0.05, "where": "twigs", "leafy": 5.0, "sun": False, "above": 0.2, "forward": 0.06, "colours": [(252, 252, 248), (212, 214, 220), (110, 80, 56)]}]},   # defoliated for the picker
            {"bush": {"height": 1.25, "count": 720}, "bushes": (2, 2)},
            {"bush": {"height": 0.95, "count": 60, "leaves": COTTON_DRY}, "bushes": (3, 3), "blooms": [{"kind": "boll", "share": 0.28, "size": 0.05, "where": "twigs", "leafy": 5.0, "sun": False, "above": 0.2, "forward": 0.06, "colours": [(252, 252, 248), (212, 214, 220), (110, 80, 56)]}]},
        ]}),
    # Polystichum munitum: a big round shuttlecock of dark leathery fronds, each a ladder of sword-shaped leaflets; old brown fronds lie under it
    "sword_fern": ("fern", "M", 4, {
        "long": 1.1, "fronds": 70, "half": 0.1, "pinnae": 36, "spread": 1.35, "droop": 0.9, "dead": 0.1, "colours": SWORD_FERN, "old": FERN_OLD,
        "looks": [
            {},
            {"long": 0.7, "fronds": 44, "half": 0.07, "pinnae": 28, "spread": 1.2},
            {"long": 1.5, "fronds": 90, "half": 0.12, "pinnae": 42, "spread": 1.25, "droop": 0.8},
            {"long": 1.25, "fronds": 56, "half": 0.11, "spread": 1.5, "droop": 1.25, "dead": 0.2, "side": 1},
        ]}),
    # ---- wildflowers ----
    # Chamerion angustifolium: drifts of leafy wands topped with magenta spires; late in summer the pods split and it goes to fluff and red leaves
    "fireweed": ("herbs", "M", 4, {
        "across": 0.55, "deep": 0.2, "ends": 0.35,
        "stems": [["fireweed", 12, 16, FIREWEED]],
        "looks": [
            {},
            {"across": 0.4, "stems": [["fireweed", 7, 9, {**FIREWEED, "height": 1.2, "flowers": 44}]]},
            {"across": 0.7, "stems": [["fireweed", 16, 20, {**FIREWEED, "height": 1.95, "flowers": 62}]]},
            {"stems": [["fireweed", 11, 15, {**FIREWEED, "height": 1.5, "pods": 0.62, "buds": 0.12, "fluff": 0.35, "leaves": {**FIREWEED["leaves"], "tired": [0.9, FIREWEED_FALL]}}]]},
        ]}),
    # Lupinus: a mound of hand-shaped leaves with blue-purple spires standing out of it
    "lupine": ("herbs", "S", 5, {
        "across": 0.3, "deep": 0.12, "ends": 0.3, "mound": [130, 0.36, 0.055, LUPINE_LEAF],
        "stems": [["lupine", 7, 10, LUPINE]],
        "looks": [
            {},
            {"across": 0.2, "mound": [80, 0.22, 0.04, LUPINE_LEAF], "stems": [["lupine", 3, 5, {**LUPINE, "height": 0.42, "thick": 0.02}]]},
            {"across": 0.38, "mound": [180, 0.48, 0.07, LUPINE_LEAF], "stems": [["lupine", 10, 14, {**LUPINE, "height": 1.0, "thick": 0.028}]]},
            {"stems": [["lupine", 5, 8, {**LUPINE, "height": 0.6, "flower": [(120, 60, 150), (104, 76, 190), (236, 226, 250), (150, 166, 150)]}]]},
            {"mound": [140, 0.4, 0.06, LUPINE_LEAF], "stems": [["lupine", 5, 7, {**LUPINE, "height": 0.8, "pods": 0.45, "pod": (132, 146, 116)}]]},   # going to seed from the bottom up
        ]}),
    # the prairie's forbs: purple coneflower, sunflower, blazing star and goldenrod, standing through the grass
    "prairie_flowers": ("herbs", "M", 4, {
        "across": 0.5, "deep": 0.2, "ends": 0.2, "grass": PRAIRIE_GRASS, "grass_tufts": 3,
        "stems": [["coneflower", 6, 9, CONEFLOWER], ["blazing star", 3, 5, BLAZING_STAR]],
        "looks": [
            {},
            {"stems": [["sunflower", 3, 5, SUNFLOWER], ["goldenrod", 3, 4, GOLDENROD]]},
            {"stems": [["goldenrod", 6, 8, GOLDENROD], ["coneflower", 2, 4, CONEFLOWER]]},
            {"stems": [["blazing star", 6, 8, BLAZING_STAR], ["sunflower", 1, 2, {**SUNFLOWER, "height": 1.2}], ["coneflower", 2, 3, CONEFLOWER]]},
        ]}),
    # Zea mays, a few plants of a row: tasselled and green in summer; left standing to dry, tan with hanging leaves and tipped ears
    "corn": ("corn", "M", 4, {
        "plants": (4, 5), "across": 0.48, "deep": 0.08, "height": 2.6, "thick": 0.032, "leaf": 0.9, "leaf_wide": 0.09, "ear": 0.24,
        "colours": CORN_GREEN, "fired": CORN_FIRED, "rib": [(60, 110, 50), (110, 160, 76), (170, 206, 116)], "stalk": [(60, 100, 44), (120, 160, 80)],
        "husk": [(70, 120, 50), (130, 176, 84), (190, 214, 130)], "silk": (140, 70, 40), "tassel_colour": (214, 194, 124),
        "looks": [
            {},
            {"height": 2.9, "plants": (3, 4), "silk": (226, 214, 150)},
            {"dry": True, "height": 2.4, "colours": CORN_DRY, "rib": [(136, 110, 66), (200, 174, 116), (236, 218, 168)], "stalk": [(130, 104, 60), (200, 176, 120)],
             "husk": [(150, 124, 80), (214, 194, 140), (240, 228, 186)], "silk": (80, 50, 34), "tassel_colour": (176, 150, 104)},
            {"dry": True, "height": 2.15, "plants": (4, 6), "tasselled": 0.6, "colours": CORN_DRY, "rib": [(136, 110, 66), (200, 174, 116), (236, 218, 168)], "stalk": [(130, 104, 60), (200, 176, 120)],
             "husk": [(150, 124, 80), (214, 194, 140), (240, 228, 186)], "silk": (80, 50, 34), "tassel_colour": (176, 150, 104)},
        ]}),
}

PAINTERS = {
    "grass": {"grow": grass, "sway": 0.05, "lies": False},
    "mat": {"grow": mat, "sway": 0.004, "lies": False},
    "shrub": {"grow": shrub, "sway": 0.012, "lies": False},
    "fern": {"grow": fern, "sway": 0.02, "lies": False},
    "herbs": {"grow": herbs, "sway": 0.04, "lies": False},
    "corn": {"grow": corn, "sway": 0.03, "lies": False},
}
