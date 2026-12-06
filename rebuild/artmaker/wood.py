"""Trees and shrubs, grown rather than drawn.

A woody plant gets its shape here the way a real one does: its twigs grow toward the open space of its
crown (the "space colonisation" method of Runions, Lane and Prusinkiewicz, 2007), so limbs fork, bend and
thin out by themselves, and each kind of tree only has to say what its crown is like: how wide, how high it
starts, how clumped, whether its leaves hang or reach up. Limbs are as thick as the twigs they carry need
(Leonardo's rule). Leaves are then set on the twigs one by one, and each is lit by how much of the tree
stands between it and the sun, so a crown has bright shoulders, a dark heart and holes the sky shows
through. Everything is in metres."""
import numpy as np
from scipy.spatial import cKDTree

from paint import Plant

SUN = np.array([-0.42, 0.80, 0.43])  # the way to the sun: high, a little to the left and toward the eye
SUN /= np.linalg.norm(SUN)
SKY = np.array([150.0, 170.0, 190.0])  # what shaded things pick up from the open sky

# How wide a crown is at each height, from its lowest leaves (0) to its top (1), as a share of its widest.
CROWNS = {
    "round": lambda t: np.sqrt(np.clip(1.0 - (2.0 * t - 1.0) ** 2, 0.0, 1.0)),
    "tall": lambda t: np.clip(np.sin(np.pi * t ** 0.8), 0.0, 1.0) ** 0.7,
    "umbrella": lambda t: np.where(t < 0.75, 0.25 + 0.75 * (t / 0.75) ** 1.6, np.sqrt(np.clip(1.0 - ((t - 0.75) / 0.25) ** 2, 0.0, 1.0))),
    "vee": lambda t: np.where(t < 0.85, 0.12 + 0.88 * (t / 0.85), np.sqrt(np.clip(1.0 - ((t - 0.85) / 0.15) ** 2, 0.0, 1.0))),
    "cone": lambda t: np.clip(1.0 - t, 0.0, 1.0) ** 0.8 * np.clip(t * 12.0, 0.0, 1.0),
    "column": lambda t: np.clip(np.sin(np.pi * np.clip(t, 0.0, 1.0)), 0.0, 1.0) ** 0.35,
    "dome": lambda t: np.sqrt(np.clip(1.0 - t ** 2, 0.0, 1.0)),
}


def grow(rng: np.random.Generator, spec: dict) -> Plant:
    """One tree or shrub of the kind `spec` describes (see plants.py for what the words mean)."""
    plant = Plant()
    add(plant, rng, spec)
    return plant


def add(plant: Plant, rng: np.random.Generator, spec: dict, at=(0.0, 0.0), z_shift: float = 0.0) -> None:
    """Grow one into a plant that may already hold others, standing at `at` (x, z)."""
    height = spec["height"] * rng.uniform(0.9, 1.08)
    nodes, parents = _skeleton(rng, spec, height)
    radii, carried = _thickness(nodes, parents, spec, height)
    leaves = _leaves(rng, nodes, parents, radii, carried, spec, height)
    shade = _Shade(leaves["at"], spec.get("dense", 1.0)) if len(leaves["at"]) else None
    shift = np.array([at[0], 0.0, at[1] + z_shift])
    _paint_wood(plant, rng, nodes + shift, parents, radii, spec, height, shade, shift)
    burl = spec.get("burl", 0.0)  # a mallee's lignotuber: the woody swelling at the ground its stems rise from
    if burl > 0.0:
        dark, mid, _ = (np.array(colour, np.float64) for colour in spec["bark"]["colours"])
        plant.disc(shift[2] + 0.5 * burl, (at[0], burl * 0.1), burl, dark * 0.9, sides=12, squash=0.42)
        plant.disc(shift[2] + 0.5 * burl + 1e-4, (at[0] - burl * 0.12, burl * 0.14), burl * 0.8, (dark + mid) * 0.5, sides=10, squash=0.4)
    if len(leaves["at"]):
        _paint_leaves(plant, rng, leaves, spec, shade, shift, height)


# ---- the skeleton ----

def _skeleton(rng, spec, height):
    crown = spec["crown"]
    step = height * spec.get("step", 0.014)
    bole = height * spec["bole"]
    wide = height * crown["wide"]
    trunks = spec.get("trunks", 1)
    nodes = []
    parents = []
    spread = spec.get("stems_spread", 0.0) * height
    for trunk in range(trunks):
        angle = rng.uniform(0.0, 2.0 * np.pi)
        out = np.array([np.cos(angle), 0.0, np.sin(angle)])
        place = out * (spread * rng.uniform(0.3, 1.0) if trunks > 1 else 0.0)
        lean = spec.get("lean", 0.05) * rng.normal(0.0, 1.0, 3) * np.array([1.0, 0.0, 1.0])
        if trunks > 1:
            lean += out * spec.get("splay", 0.35)
        wave = spec.get("wave", 0.05)
        phase = rng.uniform(0.0, 6.28, 2)
        sway = rng.uniform(0.5, 1.6, 2)
        count = max(2, int(round(bole * rng.uniform(0.85, 1.15) / step)))
        before = -1
        for n in range(count + 1):
            y = n * step
            t = y / height
            wobble = np.array([np.sin(t * 6.28 * sway[0] + phase[0]), 0.0, np.sin(t * 6.28 * sway[1] + phase[1])]) * wave * height * t
            nodes.append(place + lean * y + wobble + np.array([0.0, y, 0.0]))
            parents.append(before)
            before = len(nodes) - 1
    nodes = np.array(nodes)
    parents = np.array(parents)
    goals = _crown_points(rng, crown, height, bole, wide)
    return _colonise(rng, nodes, parents, goals, step, spec)


def _crown_points(rng, crown, height, bole, wide):
    """Places in the crown's space that twigs will grow toward: in clumps, mostly toward the outside."""
    profile = CROWNS[crown["shape"]]
    low = bole * crown.get("from", 1.0)
    top = height
    clumps = crown.get("clumps", 30)
    each = max(1, crown.get("points", 1600) // clumps)
    shell = crown.get("shell", 0.55)
    points = []
    made = 0
    while made < clumps:
        t = rng.uniform(0.02, 0.98)
        reach = profile(np.array(t)) * wide
        if reach <= 0.02 * wide:
            continue
        far = reach * (1.0 - shell * (1.0 - np.sqrt(rng.uniform(0.0, 1.0)))) * rng.uniform(0.55, 1.0) ** (1.0 - shell)
        angle = rng.uniform(0.0, 2.0 * np.pi)
        centre = np.array([np.cos(angle) * far, low + t * (top - low), np.sin(angle) * far])
        size = crown.get("clump", 0.07) * height * rng.uniform(0.6, 1.3)
        cloud = centre + rng.normal(0.0, 1.0, (each, 3)) * size * np.array([1.0, crown.get("flat", 0.7), 1.0])
        # keep them inside the crown's outline, above the ground
        t_of = np.clip((cloud[:, 1] - low) / (top - low), 0.0, 1.0)
        inside = (np.hypot(cloud[:, 0], cloud[:, 2]) <= profile(t_of) * wide * 1.08) & (cloud[:, 1] > max(low * 0.8, 0.03 * height)) & (cloud[:, 1] < top)
        points.append(cloud[inside])
        made += 1
    return np.concatenate(points)


def _colonise(rng, nodes, parents, goals, step, spec):
    kill = step * spec.get("kill", 2.0)
    pull_up = spec.get("up", 0.0)       # more than 0: limbs reach up; less: they sag
    wobble = spec.get("gnarl", 0.12)
    nodes = list(nodes)
    parents = list(parents)
    for _ in range(spec.get("grow_steps", 260)):
        if len(goals) == 0:
            break
        have = np.array(nodes)
        tree = cKDTree(have)
        _, nearest = tree.query(goals)
        pulls = goals - have[nearest]
        pulls /= np.maximum(np.linalg.norm(pulls, axis=1, keepdims=True), 1e-9)
        sums = np.zeros_like(have)
        np.add.at(sums, nearest, pulls)
        growing = np.flatnonzero(np.abs(sums).sum(axis=1) > 0.0)
        way = sums[growing]
        way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)
        way += np.array([0.0, pull_up, 0.0]) + rng.normal(0.0, wobble, way.shape)
        way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9)
        fresh = have[growing] + way * step
        apart, _ = tree.query(fresh)
        keep = apart > step * 0.45
        if not keep.any():
            break
        fresh = fresh[keep]
        nodes.extend(fresh)
        parents.extend(growing[keep])
        reached, _ = cKDTree(fresh).query(goals)
        goals = goals[reached > kill]
    return _without_stubs(np.array(nodes), np.array(parents))


def _without_stubs(nodes, parents):
    """Take off side shoots that never got past their first step: they would show as thorns."""
    children = np.bincount(parents[parents >= 0], minlength=len(nodes))
    stub = (children == 0) & (parents >= 0)
    stub[stub] = children[parents[stub]] > 1
    keep = ~stub
    renumber = np.cumsum(keep) - 1
    kept_parents = parents[keep]
    kept_parents[kept_parents >= 0] = renumber[kept_parents[kept_parents >= 0]]
    return nodes[keep], kept_parents


def _thickness(nodes, parents, spec, height):
    """Every limb as thick as what it carries: the area of a limb is the sum of its branches' (nearly)."""
    power = spec.get("pipe", 2.4)
    count = len(nodes)
    carried = np.zeros(count)
    has_child = np.zeros(count, bool)
    has_child[parents[parents >= 0]] = True
    carried[~has_child] = 1.0
    grows = 1.0 + spec.get("taper", 0.012)
    for n in range(count - 1, 0, -1):  # children always come after their parents
        if parents[n] >= 0:
            carried[parents[n]] += carried[n] * grows
    radii = carried ** (1.0 / power)
    roots = np.flatnonzero(parents < 0)
    radii *= spec["girth"] * 0.5 / radii[roots].max()
    radii = np.maximum(radii, spec.get("twig", 0.004 * height / 10.0 + 0.004))
    flare_to = height * 0.06
    low = nodes[:, 1] < flare_to
    radii[low] *= 1.0 + spec.get("flare", 0.45) * (1.0 - nodes[low, 1] / flare_to) ** 2
    swell = spec.get("bottle")  # a bottle trunk: [how much fatter, share of the height where it is fattest]
    if swell:
        t = nodes[:, 1] / (height * spec["bole"])
        trunk = t <= 1.15
        radii[trunk] *= 1.0 + swell[0] * np.exp(-((t[trunk] - swell[1]) / 0.55) ** 2)
    return radii, carried


# ---- leaves ----

def _leaves(rng, nodes, parents, radii, carried, spec, height):
    leaf = spec.get("leaf")
    if not leaf or leaf.get("count", 0) <= 0:
        return {"at": np.zeros((0, 3))}
    has_child = np.zeros(len(nodes), bool)
    has_child[parents[parents >= 0]] = True
    twiggy = carried <= spec.get("leafy", 5.0)  # the last few steps of every twig
    twiggy &= nodes[:, 1] > spec.get("bare_below", 0.0) * height
    bare = spec.get("dead", 0.0)
    if bare > 0.0:  # some small limbs have died back: whole sprays of twigs with no leaves
        children = np.bincount(parents[parents >= 0], minlength=len(nodes))
        starts = np.zeros(len(nodes), bool)
        starts[1:] = (children[parents[1:]] > 1) & (radii[1:] < spec["girth"] * 0.12)
        lost = starts & (rng.uniform(0.0, 1.0, len(nodes)) < bare * 0.25)
        for n in range(1, len(nodes)):
            lost[n] |= lost[parents[n]]
        twiggy &= ~lost
    spots = np.flatnonzero(twiggy)
    if len(spots) == 0:
        return {"at": np.zeros((0, 3))}
    weight = np.where(has_child[spots], 1.0, 2.5)  # twig ends carry the most
    chosen = rng.choice(spots, size=leaf["count"], p=weight / weight.sum())
    spread = leaf.get("spread", 0.035) * height
    places = nodes[chosen] + rng.normal(0.0, 1.0, (leaf["count"], 3)) * spread
    if leaf.get("droop", 0.0) > 0.0:  # weeping sprays hang below their twig
        places[:, 1] -= np.abs(rng.normal(0.0, leaf["droop"] * height, leaf["count"]))
    places[:, 1] = np.maximum(places[:, 1], 0.01 * height)
    return {"at": places, "twig": chosen}


class _Shade:
    """How much of the tree stands between a place and the sun."""

    CELLS = 26
    MARCH = 14

    def __init__(self, leaves: np.ndarray, dense: float):
        self.low = leaves.min(axis=0) - 1e-3
        size = (leaves.max(axis=0) - self.low).max() + 2e-3
        self.cell = size / self.CELLS
        index = np.clip(((leaves - self.low) / self.cell).astype(int), 0, self.CELLS - 1)
        self.grid = np.zeros((self.CELLS,) * 3)
        np.add.at(self.grid, (index[:, 0], index[:, 1], index[:, 2]), 1.0)
        filled = self.grid[self.grid > 0]
        # a ray that crosses half the crown through average foliage loses about (1 - e^-1.6 * dense) of its light
        self.thick = 2.6 * dense / (filled.mean() * self.CELLS * 0.5)
        self.centre = (leaves.min(axis=0) + leaves.max(axis=0)) * 0.5
        self.half = np.maximum((leaves.max(axis=0) - leaves.min(axis=0)) * 0.5, 1e-6)

    def light(self, places: np.ndarray) -> np.ndarray:
        """0 (deep in shade) to 1 (in the open) for each place: mostly the sun, partly the sky overhead."""
        return 0.72 * self._through(places, SUN) + 0.28 * self._through(places, np.array([0.0, 1.0, 0.0]))

    def _through(self, places: np.ndarray, toward: np.ndarray) -> np.ndarray:
        depth = np.zeros(len(places))
        for n in range(1, self.MARCH + 1):
            index = ((places + toward * (n * self.cell) - self.low) / self.cell).astype(int)
            inside = ((index >= 0) & (index < self.CELLS)).all(axis=1)
            index = np.clip(index, 0, self.CELLS - 1)
            depth += np.where(inside, self.grid[index[:, 0], index[:, 1], index[:, 2]], 0.0)
        return np.exp(-depth * self.thick)

    def facing(self, places: np.ndarray) -> np.ndarray:
        """How squarely the crown's surface near each place faces the sun, 0..1."""
        out = (places - self.centre) / self.half
        out /= np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-6)
        return np.clip(out @ SUN * 0.5 + 0.5, 0.0, 1.0)


def _paint_leaves(plant, rng, leaves, spec, shade, shift, height):
    leaf = spec["leaf"]
    places = leaves["at"]
    count = len(places)
    lit = shade.light(places) * (0.4 + 0.6 * shade.facing(places))
    lit = lit / max(np.percentile(lit, 97), 1e-6)  # the brightest leaves are in full sun
    lit = np.clip(lit + rng.normal(0.0, 0.07, count), 0.0, 1.0)
    dark, mid, bright = (np.array(colour, np.float64) for colour in leaf["colours"])
    low = lit[:, None] < 0.5
    colours = np.where(low, dark + (mid - dark) * (lit[:, None] / 0.5), mid + (bright - mid) * ((lit[:, None] - 0.5) / 0.5))
    colours *= rng.normal(1.0, leaf.get("vary", 0.06), (count, 1))
    # the far side of the crown is a little dimmer and bluer, as if through air
    back = np.clip((shade.centre[2] - places[:, 2]) / shade.half[2], 0.0, 1.0)[:, None] * 0.22
    colours = colours * (1.0 - back) + SKY * 0.55 * back
    odd = leaf.get("odd")  # [share of leaves, colour]: dry leaves, new red tips, flowers
    if odd:
        for share, colour, where in odd:
            pick = rng.uniform(0.0, 1.0, count) < share * (np.where(lit > 0.5, 1.6, 0.4) if where == "sun" else 1.0)
            colours[pick] = np.array(colour) * rng.normal(1.0, 0.08, (int(pick.sum()), 1)) * (0.6 + 0.4 * lit[pick, None])
    long = leaf["long"] * rng.uniform(0.55, 1.15, count)
    wide = leaf["wide"] * rng.uniform(0.7, 1.2, count)
    habit = leaf.get("habit", "hang")
    if habit == "hang":
        angle = rng.normal(-np.pi / 2, 0.6, count)
    elif habit == "up":
        angle = rng.normal(np.pi / 2, 0.55, count)
    elif habit == "out":
        away = places - shade.centre
        angle = np.arctan2(away[:, 1], away[:, 0]) + rng.normal(0.0, 0.7, count)
    else:
        angle = rng.uniform(0.0, 2.0 * np.pi, count)
    shape = leaf.get("shape", "lance")
    order = places[:, 2] + rng.normal(0.0, 0.002 * height, count)
    if shape == "needle":
        ends = np.stack([np.cos(angle), np.sin(angle)], axis=1) * long[:, None]
        for n in range(count):
            start = places[n, :2] + shift[[0, 1]]
            plant.line(order[n] + shift[2], [start, start + ends[n]], wide[n], colours[n])
        return
    outline = _LEAF_SHAPES[shape]
    curl = rng.normal(0.0, leaf.get("curl", 0.25), count)
    for n in range(count):
        points = outline * np.array([long[n], wide[n]])
        points[:, 1] += curl[n] * long[n] * (outline[:, 0] ** 2)
        c, s = np.cos(angle[n]), np.sin(angle[n])
        turned = points @ np.array([[c, s], [-s, c]])
        plant.polygon(order[n] + shift[2], turned + places[n, :2] + shift[[0, 1]], colours[n])


_LEAF_SHAPES = {  # along the leaf 0..1, across it -0.5..0.5
    "lance": np.array([[0.0, 0.0], [0.25, 0.42], [0.6, 0.36], [1.0, 0.0], [0.6, -0.36], [0.25, -0.42]]),
    "oval": np.array([[0.0, 0.0], [0.2, 0.42], [0.55, 0.5], [0.85, 0.36], [1.0, 0.0], [0.85, -0.36], [0.55, -0.5], [0.2, -0.42]]),
    "strap": np.array([[0.0, 0.12], [0.5, 0.3], [1.0, 0.0], [0.5, -0.3], [0.0, -0.12]]),
}


# ---- wood ----

def _bands(count: int) -> list:
    """Bands across a limb from the sun's side (1) to the far side (-1): where each starts and ends, and how
    lit it is. A round limb is brightest a little in from its sunny edge and darkest at its far edge."""
    edges = np.linspace(1.0, -1.0, count + 1)
    middles = (edges[:-1] + edges[1:]) * 0.5
    tones = np.clip(0.5 + 0.62 * (middles * 0.75 + np.sqrt(1.0 - middles ** 2) * 0.66) - 0.3, 0.03, 1.0)
    return [(edges[n], edges[n + 1], float(tones[n])) for n in range(count)]



_ROUND = _bands(5)
_ROUND_FINE = _bands(11)

def _paint_wood(plant, rng, nodes, parents, radii, spec, height, shade, shift):
    bark = spec["bark"]
    fine = height * 0.004            # limbs thinner than this are single strokes
    stocking = bark.get("stocking")  # [share of the height, colours]: rough bark on the lower trunk only
    local = nodes - shift
    light = shade.light(local) if shade is not None else np.ones(len(nodes))
    light = 0.35 + 0.65 * light
    # the light on a limb changes slowly along it (leaf by leaf it would come out as a quilt of patches),
    # and a trunk below its crown is evenly lit
    under = local[:, 1] < height * spec["bole"] * 0.8
    if under.any():
        light[under] = float(np.mean(light[under]))
    for n in range(1, len(nodes)):  # children always come after their parents
        if parents[n] >= 0:
            light[n] = 0.82 * light[parents[n]] + 0.18 * light[n]
    across_at = _across(nodes, parents, radii)
    main = _main_child(parents, radii)
    for n in range(1, len(nodes)):
        p = parents[n]
        if p < 0:
            continue
        a, b = nodes[p], nodes[n]
        ra, rb = radii[p], radii[n]
        colours = bark["colours"]
        if stocking and local[n, 1] < stocking[0] * height * (1.0 + 0.15 * np.sin(n * 0.7)):
            colours = stocking[1]
        dark, mid, bright = (np.array(colour, np.float64) * light[n] + SKY * 0.12 * (1.0 - light[n]) for colour in colours)
        along = b[:2] - a[:2]
        length = np.hypot(*along)
        if length < 1e-9:
            continue
        along /= length
        z = b[2]
        if max(ra, rb) < fine:
            plant.line(z, [a[:2], b[:2]], ra + rb, mid * rng.uniform(0.9, 1.08))
            continue
        across_b = across_at[n]
        if main[p] == n:
            across_a = across_at[p]  # the limb carries on: its sides run on unbroken
        else:
            across_a, ra = across_b, min(ra, rb * 1.15)  # a side limb starts at its own width, square to itself
            plant.disc(z - 1e-4, a[:2], ra, mid, sides=8)
        # the round of the limb, in bands from its sunny flank to its dark one
        for near, far, tone in (_ROUND_FINE if max(ra, rb) > height * 0.025 else _ROUND):
            colour = dark + (mid - dark) * (tone / 0.5) if tone < 0.5 else mid + (bright - mid) * ((tone - 0.5) / 0.5)
            plant.polygon(z, [a[:2] + across_a * ra * near, b[:2] + across_b * rb * near, b[:2] + across_b * rb * far, a[:2] + across_a * ra * far], colour)
        marks = bark.get("marks")
        if marks and max(ra, rb) > fine * 2.5:
            _bark_marks(plant, rng, a[:2], along, across_b, length, ra, rb, z + 2e-4, marks, light[n], mid, height)


def _across(nodes, parents, radii):
    """For every node, the way across its limb as the eye sees it, pointing to the sun's side. The limb's
    heading is taken over a stretch at least as long as the limb is thick, so a fat trunk's sides run smooth."""
    across = np.zeros((len(nodes), 2))
    for n in range(len(nodes)):
        back = n
        while parents[back] >= 0 and np.hypot(*(nodes[n, :2] - nodes[back, :2])) < max(2.0 * radii[n], 1e-6):
            back = parents[back]
        heading = nodes[n, :2] - nodes[back, :2]
        if back == n or np.hypot(*heading) < 1e-9:
            heading = np.array([0.0, 1.0])
        heading = heading / np.hypot(*heading)
        side = np.array([-heading[1], heading[0]])
        across[n] = -side if side[0] > 0 else side
    for n in range(len(nodes)):  # a trunk's first node stands as the one above it does
        if parents[n] < 0:
            above = np.flatnonzero(parents == n)
            if len(above):
                across[n] = across[above[0]]
    return across


def _main_child(parents, radii):
    """For every node, which of its children carries the limb on (the thickest), or -1."""
    main = np.full(len(parents), -1)
    for n in range(1, len(parents)):
        p = parents[n]
        if p >= 0 and (main[p] < 0 or radii[n] > radii[main[p]]):
            main[p] = n
    return main


def _bark_marks(plant, rng, start, along, across, length, ra, rb, z, marks, light, bark, height):
    """What the bark is like close up: streaks running up it, flecks, or the patches smooth bark sheds in.
    `bark` is the limb's own middle colour here, as lit. No mark reaches below the ground the tree stands on."""
    kind, colours, share = marks
    area = length * (ra + rb)
    count = rng.poisson(area / (height * 0.0035) ** 2 * share * 0.12)
    for _ in range(count):
        t = rng.uniform(0.0, 1.0)
        r = ra + (rb - ra) * t
        off = rng.uniform(-0.85, 0.85)
        centre = start + along * length * t + across * r * off
        colour = np.array(colours[rng.integers(len(colours))], np.float64) * light * (1.0 + 0.25 * off)
        if kind == "streak":
            run = rng.uniform(0.6, 2.2) * height * 0.012
            wide = height * rng.uniform(0.0012, 0.0026)
            back = min(run, max(centre[1] - wide, 0.0) / max(abs(along[1]), 0.2))
            plant.line(z, [centre - along * back, centre + along * run], wide, colour)
        elif kind == "patch":
            size = rng.uniform(0.35, 1.0) * min(r * 0.7, height * 0.02)
            if abs(off) * r + size > r:
                size = max(r - abs(off) * r, 0.0)
            long = rng.uniform(1.2, 2.4)
            size = min(size, max(centre[1], 0.0) / long)
            if size > 0.0:
                plant.disc(z, centre, size, colour, sides=7, squash=long, turn=np.arctan2(along[0], along[1]) + rng.normal(0, 0.3))
        else:  # fleck: small, and only half as strong as its colour, or a trunk comes out spotted
            size = min(height * rng.uniform(0.0012, 0.0028), rng.uniform(0.012, 0.022), r * (1.0 - abs(off)))
            if size > 0.0:
                plant.disc(z, centre, size, (colour + bark) * 0.5, sides=5, squash=rng.uniform(1.0, 1.8), turn=np.arctan2(along[0], along[1]))
