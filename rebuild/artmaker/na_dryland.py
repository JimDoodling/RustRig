"""The plants of North America's dry country: cactus, yucca, agave and the shrubs of desert, sagebrush steppe and chaparral.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). PAINTERS names any painter of this module's own that the shared ones do not cover:
name -> {"grow": function(rng, spec) giving something with paint(wide, high), "sway": how far its top leans in
a breeze as a share of its height, "lies": True for a thing that lies on the ground and takes its slope.

The shrubs are grown by wood.py as Australia's are. The succulents have painters of their own here, all laid
on paint.Plant so their edges are as clean as a tree's:

A cactus stem is a `Stems` column: a round length that runs along any bent line in space, fluted with ribs.
Every flank of every rib is its own strip, lit by the way it truly faces (wood.SUN, the open sky), darker
down in the groove, and shaded by any other stem that stands between it and the sun; strips are laid far
ones first, so an arm that comes toward the eye crosses in front of its trunk. Spines are set on the rib
crests and stand out past the outline. Which shape a picture takes goes by its number (spec["shapes"]), so
a kind's pictures differ in build and age and not only in chance."""
import numpy as np

import plants
import tufts
import wood
from paint import Plant
from wood import SKY, SUN

UP = np.array([0.0, 1.0, 0.0])


def _ramp(value, low, high):
    t = np.clip((np.asarray(value, np.float64) - low) / (high - low), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def _tone(colours, lit):
    """The colour between dark, middle and sunlit for a light of 0 to 1."""
    dark, mid, bright = (np.asarray(colour, np.float64) for colour in colours)
    lit = float(np.clip(lit, 0.0, 1.0))
    return dark + (mid - dark) * (lit / 0.5) if lit < 0.5 else mid + (bright - mid) * ((lit - 0.5) / 0.5)


def _light(normal, shade=0.0, hollow=0.0):
    """How lit a surface facing `normal` is, 0 to 1: the sun (less whatever shades it), and the open sky."""
    sun = max(float(normal @ SUN), 0.0) * (1.0 - 0.9 * shade)
    sky = 0.5 + 0.5 * normal[1]
    return float(np.clip((0.13 + 1.28 * sun + 0.2 * sky) * (1.0 - hollow), 0.0, 1.0))


def _level(angle):
    """The level direction `angle` round the upright: 0 to the right, a quarter turn toward the eye."""
    return np.array([np.cos(angle), 0.0, np.sin(angle)])


def _course(rng, start, heading, pitches, step=0.04, wander=0.0):
    """The middle line of a stem: from `start` it heads out along `heading` (level), pitched up from level
    by pitches[0][1] at first; each later (length, pitch) is how far it runs to reach that pitch (radians,
    a quarter turn is straight up). It bends smoothly, and wanders a little from side to side."""
    lengths = np.array([length for length, _ in pitches[1:]], np.float64)
    knots = np.concatenate([[0.0], np.cumsum(lengths)])
    count = max(int(knots[-1] / step), 3) + 1
    s = np.linspace(0.0, knots[-1], count)
    pitch = np.zeros(count)
    for n in range(len(lengths)):
        inside = (s >= knots[n]) & (s <= knots[n + 1])
        pitch[inside] = pitches[n][1] + (pitches[n + 1][1] - pitches[n][1]) * _ramp(s[inside], knots[n], knots[n + 1])
    side = np.cross(UP, heading)
    sway = wander * (np.sin(s * rng.uniform(0.5, 1.1) + rng.uniform(0.0, 6.28)) + 0.5 * np.sin(s * rng.uniform(1.5, 2.6) + rng.uniform(0.0, 6.28)))
    pitch = pitch + wander * 0.6 * np.sin(s * rng.uniform(0.6, 1.3) + rng.uniform(0.0, 6.28)) * _ramp(s, 0.0, 0.6)
    ways = heading[None, :] * np.cos(pitch)[:, None] + UP[None, :] * np.sin(pitch)[:, None] + side[None, :] * (sway * _ramp(s, 0.0, 0.8))[:, None]
    ways /= np.linalg.norm(ways, axis=1, keepdims=True)
    points = np.asarray(start, np.float64) + np.concatenate([[[0.0, 0.0, 0.0]], np.cumsum((ways[:-1] + ways[1:]) * 0.5 * (s[1] - s[0]), axis=0)])
    return points, s


def _girth(s, radius, cap=1.0, foot=1.0, top=1.0, neck=0.0, waists=()):
    """How thick a stem is along its length `s`: `foot` and `top` are its width at each end as shares of its
    middle, `neck` narrows the first of it (an arm where it leaves its trunk), each waist (where, how deep,
    how long) pinches it as a hard winter does, and its tip is rounded over the last `cap` half-widths."""
    long = s[-1]
    t = s / long
    r = radius * (foot + (1.0 - foot) * _ramp(t, 0.0, 0.3)) * (1.0 - (1.0 - top) * _ramp(t, 0.45, 1.0))
    if neck > 0.0:
        r *= 1.0 - neck * (1.0 - _ramp(s, 0.0, radius * 2.2))
    for at, deep, wide in waists:
        r *= 1.0 - deep * np.exp(-((s - at) / wide) ** 2)
    if cap > 0.0:
        reach = min(cap * radius * top, long * 0.5)
        back = np.clip((s - (long - reach)) / reach, 0.0, 1.0)
        r = r * np.sqrt(np.maximum(1.0 - back ** 2, 0.0006))
    return r


class Stems:
    """The fleshy stems of one plant, gathered before any is painted so that each can shade the others."""

    def __init__(self, plant: Plant, rng: np.random.Generator):
        self.plant, self.rng, self.all = plant, rng, []

    def add(self, points, s, radii, skin, ribs=16, deep=0.1, spines=None, bark=None, groove=1.0) -> dict:
        """One stem along `points` (n, 3), `radii` thick. skin: its colours dark, middle, sunlit. ribs: how
        many flutes run round it (0 for a smooth stem); deep: how deep the grooves are, as a share of its
        half-width. spines: {"every": metres between spine clusters up a rib, "long", "colours": [in shade,
        in sun], "size": the pale dot of a cluster, "fuzz": how many spines stand out past the outline}.
        bark: (up to this height, colours, how ragged): old corky skin on the foot of the stem."""
        points = np.asarray(points, np.float64)
        ways = np.gradient(points, axis=0)
        ways /= np.maximum(np.linalg.norm(ways, axis=1, keepdims=True), 1e-9)
        flat = np.hypot(ways[:, 0], ways[:, 1])
        across = np.stack([ways[:, 1], -ways[:, 0], np.zeros(len(points))], axis=1) / np.maximum(flat, 1e-6)[:, None]
        good = np.flatnonzero(flat > 0.12)   # a stem pointing straight at the eye has no side: it borrows its neighbour's
        if len(good) and len(good) < len(points):
            across = across[good[np.abs(np.arange(len(points))[:, None] - good[None, :]).argmin(axis=1)]]
        toward = np.cross(across, ways)
        stem = {"at": points, "s": np.asarray(s, np.float64), "r": np.asarray(radii, np.float64), "way": ways, "across": across, "toward": toward,
                "skin": skin, "ribs": ribs, "deep": deep, "spines": spines, "bark": bark, "groove": groove,
                "phase": self.rng.uniform(0.0, 6.28), "marks": []}
        self.all.append(stem)
        return stem

    def on(self, stem, n: int, angle: float, lift: float = 1.0):
        """The place on a stem's skin at its node n, `angle` round it from the side that faces the eye: where
        it is in the picture (x, y), how near the eye, and the way the skin faces there."""
        out = stem["across"][n] * np.sin(angle) + stem["toward"][n] * np.cos(angle)
        place = stem["at"][n] + out * stem["r"][n] * lift
        return place[:2], place[2], out

    def paint(self) -> None:
        beads = [(stem["at"], stem["r"], np.full(len(stem["r"]), number)) for number, stem in enumerate(self.all)]
        centres, sizes, owner = (np.concatenate(part) for part in zip(*beads))
        for number, stem in enumerate(self.all):
            others = owner != number
            self._paint(stem, centres[others], sizes[others])

    def _shade(self, places, centres, sizes):
        """How much of the sun other stems keep off each place (0 none, 1 all)."""
        if not len(centres):
            return np.zeros(len(places))
        shade = np.zeros(len(places))
        for a in range(0, len(places), 400):
            to = centres[None, :, :] - places[a:a + 400, None, :]
            along = to @ SUN
            off = np.sqrt(np.maximum((to * to).sum(axis=2) - along * along, 0.0))
            cover = np.clip((sizes[None, :] - off) / (0.35 * sizes[None, :]), 0.0, 1.0) * (along > 0.0)
            shade[a:a + 400] = cover.max(axis=1)
        return shade

    def _paint(self, stem, centres, sizes) -> None:
        plant, rng = self.plant, self.rng
        at, r, across, toward, way = stem["at"], stem["r"], stem["across"], stem["toward"], stem["way"]
        count = len(at)
        ribs, deep = stem["ribs"], stem["deep"]
        # the stem's section: places round it (angle from the side facing the eye, distance out as a share of
        # the half-width), crest, flank, groove, flank for every rib; a smooth stem is cut into plain strips
        if ribs:
            each = 4
            u = np.arange(ribs * each) / each
            angles = stem["phase"] + 2.0 * np.pi * u / ribs
            dip = 1.0 - np.abs(np.cos(np.pi * u)) ** stem["groove"]
            out = 1.0 - deep * dip
        else:
            each = 1
            angles = stem["phase"] + 2.0 * np.pi * np.arange(22) / 22
            dip = np.zeros(22)
            out = np.ones(22)
        section = np.stack([np.sin(angles), np.cos(angles)], axis=1) * out[:, None]
        after = np.roll(section, -1, axis=0)
        run = after - section
        faces = np.stack([-run[:, 1], run[:, 0]], axis=1)
        faces /= np.linalg.norm(faces, axis=1, keepdims=True)
        middle = (section + after) * 0.5
        hollow = (dip + np.roll(dip, -1)) * 0.5
        shown = np.flatnonzero(faces[:, 1] > -0.12)
        # the skin's slope where the stem thins or swells turns the light too
        slope = np.gradient(r, stem["s"])
        tilt = np.arctan(-slope)
        skin = stem["skin"]
        bark = stem["bark"]
        rib_of = (np.arange(len(section)) + each // 2) // each % max(ribs, 1)
        rib_tint = rng.normal(1.0, 0.035, max(ribs, 1))
        ragged = rng.uniform(0.0, 1.0, max(ribs, 1))
        far_side = np.clip(-np.mean(at[:, 2]) * 0.03, 0.0, 0.2)   # stems at the back are a little dimmer and bluer
        for m in shown:
            places = at + (across * middle[m, 0] + toward * middle[m, 1]) * r[:, None] * 1.03
            normals = (across * faces[m, 0] + toward * faces[m, 1]) * np.cos(tilt)[:, None] + way * np.sin(tilt)[:, None]
            shade = self._shade(places, centres, sizes)
            a_xy = at[:, :2] + (across[:, :2] * section[m, 0] + toward[:, :2] * section[m, 1]) * r[:, None]
            b_xy = at[:, :2] + (across[:, :2] * after[m, 0] + toward[:, :2] * after[m, 1]) * r[:, None]
            depth = at[:, 2] + toward[:, 2] * middle[m, 1] * r
            for n in range(count - 1):
                lit = _light(normals[n], shade[n], hollow[m] * 0.42)
                colours = skin["colours"]
                if bark is not None:
                    reach = bark[0] * (1.0 - bark[2] * ragged[rib_of[m]])
                    if at[n, 1] < reach + 0.08 * np.sin(n * 0.9 + m):
                        colours = bark[1]
                colour = _tone(colours, lit) * rib_tint[rib_of[m]] * (1.0 + rng.normal(0.0, skin.get("vary", 0.025)))
                tip = skin.get("tip")   # (colour, over how many metres from the end): the new growth of the year
                if tip is not None and colours is skin["colours"]:
                    share = 1.0 - _ramp(stem["s"][-1] - stem["s"][n], 0.0, tip[1])
                    colour = colour + (np.asarray(tip[0], np.float64) * (0.45 + 0.6 * lit) - colour) * float(share) * 0.6
                if far_side > 0.0:
                    colour = colour * (1.0 - far_side) + SKY * 0.55 * far_side
                plant.polygon(float(depth[n]), [a_xy[n], a_xy[n + 1], b_xy[n + 1], b_xy[n]], colour)
        for mark in stem["marks"]:
            mark()
        spines = stem["spines"]
        if spines:
            self._spines(stem, spines, centres, sizes)

    def _spines(self, stem, spines, centres, sizes) -> None:
        plant, rng = self.plant, self.rng
        at, r, across, toward, s = stem["at"], stem["r"], stem["across"], stem["toward"], stem["s"]
        ribs = stem["ribs"] or 12
        crests = stem["phase"] + 2.0 * np.pi * np.arange(ribs) / ribs
        every = spines["every"]
        dull, pale = (np.asarray(colour, np.float64) for colour in spines["colours"])
        steps = np.arange(every * 0.5, s[-1], every)
        for crest in crests:
            turn = np.array([np.sin(crest), np.cos(crest)])
            if turn[1] < -0.2:
                continue
            for far in steps + rng.uniform(-0.5, 0.5) * every + rng.normal(0.0, 0.18, len(steps)) * every:
                n = int(np.clip(np.searchsorted(s, far), 0, len(s) - 1))
                if r[n] < spines.get("least", 0.0):
                    continue
                out = across[n] * turn[0] + toward[n] * turn[1]
                place = at[n] + out * r[n]
                lit = _light(out, float(self._shade(place[None, :], centres, sizes)[0]))
                colour = (dull + (pale - dull) * lit) * rng.normal(1.0, 0.05)
                z = float(place[2]) + 0.004
                size = spines.get("size", 0.02)
                if size > 0.0 and turn[1] > 0.0:
                    plant.disc(z, place[:2], size * 0.5 * rng.uniform(0.8, 1.2), colour, sides=5)
                flat = out[:2]
                edge = np.hypot(*flat)
                for k in range(rng.poisson(spines.get("fuzz", 1.5) * (spines.get("all_over", 0.35) + (1.0 - spines.get("all_over", 0.35)) * edge ** 3))):
                    aim = np.arctan2(flat[1], flat[0]) + rng.normal(0.0, spines.get("fan", 0.7) + (1.0 - edge) * 2.5)
                    long = spines["long"] * rng.uniform(0.5, 1.1) * (0.4 + 0.6 * edge)
                    tip = place[:2] + np.array([np.cos(aim), np.sin(aim)]) * long
                    hook = spines.get("hook", 0.0)
                    if hook:   # a stout spine that curves down to a hooked point
                        way, sag = tip - place[:2], np.array([0.0, -long * hook])
                        line = [place[:2], place[:2] + way * 0.4 + sag * 0.05, place[:2] + way * 0.75 + sag * 0.3, tip + sag]
                    else:
                        line = [place[:2], tip]
                    plant.line(z + 0.001, line, spines.get("wide", 0.006), colour * rng.uniform(0.85, 1.1))


def _blooms(stems: Stems, stem, count, petals, heart, size=0.05, back=(0.3, 1.2), buds=0, fruit=None, round_only=False) -> None:
    """Flowers set round the tip of a stem, as a saguaro's are: each on a short green tube, open toward
    the way the skin faces. `back` is how far down from the tip they sit, in half-widths of the stem."""
    plant, rng = stems.plant, stems.rng
    wide = float(np.max(stem["r"][-max(len(stem["r"]) // 3, 2):]))
    for k in range(count + buds):
        far = stem["s"][-1] - rng.uniform(*back) * wide
        n = int(np.clip(np.searchsorted(stem["s"], far), 0, len(stem["s"]) - 1))
        angle = rng.uniform(-1.9, 1.9)
        place, z, out = stems.on(stem, n, angle)
        if out[2] < -0.3:
            continue
        aim = out[:2] + stem["way"][n][:2] * 0.8
        aim = aim / max(np.hypot(*aim), 1e-6) * min(1.0, np.hypot(*out[:2]) + 0.35)
        tube = size * rng.uniform(0.9, 1.5)
        end = place + aim * tube
        lit = 0.75 + 0.25 * _light(out)
        if k >= count:   # a bud
            plant.line(z + 0.006, [place, end], size * 0.42, np.array((120, 140, 84)) * lit)
            continue
        if fruit is not None and rng.uniform() < fruit[1]:
            plant.line(z + 0.006, [place, end], size * 0.55, np.asarray(fruit[0], np.float64) * lit * rng.normal(1.0, 0.07))
            continue
        plant.line(z + 0.006, [place, end], size * 0.36, np.array((128, 146, 90)) * lit)
        facing = np.clip(out[2], 0.0, 1.0)   # one that faces the eye is seen open and round, one at the outline edge on
        turn = np.arctan2(aim[0], aim[1])
        plant.disc(z + 0.008, end, size * rng.uniform(0.85, 1.15), np.asarray(petals, np.float64) * lit * rng.normal(1.0, 0.03), sides=9, squash=0.45 + 0.55 * facing, turn=turn)
        plant.disc(z + 0.009, end + aim * size * 0.12 * (1.0 - facing), size * 0.36, np.asarray(heart, np.float64) * lit, sides=6, squash=0.5 + 0.5 * facing, turn=turn)


# ---- the giant cacti ----

SAGUARO_SKIN = {"colours": [(38, 54, 36), (96, 118, 70), (166, 178, 112)], "tip": ((180, 186, 118), 0.5)}
SAGUARO_BARK = [(60, 50, 40), (118, 102, 82), (166, 150, 124)]
SAGUARO_SPINES = {"every": 0.07, "long": 0.05, "colours": [(104, 104, 88), (224, 218, 190)], "size": 0.026, "fuzz": 1.4, "wide": 0.007}
CARDON_SKIN = {"colours": [(40, 54, 46), (96, 118, 98), (164, 180, 148)], "tip": ((170, 184, 140), 0.6)}
CARDON_BARK = [(64, 58, 50), (124, 114, 100), (172, 162, 144)]
CARDON_SPINES = {"every": 0.12, "long": 0.035, "colours": [(96, 96, 86), (206, 204, 186)], "size": 0.03, "fuzz": 0.5, "wide": 0.007}
ORGAN_SKIN = {"colours": [(30, 48, 30), (78, 104, 58), (146, 166, 96)], "tip": ((150, 128, 84), 0.25)}
ORGAN_SPINES = {"every": 0.045, "long": 0.03, "colours": [(70, 62, 50), (190, 180, 150)], "size": 0.016, "fuzz": 1.2, "wide": 0.005}

# a saguaro's shapes: its height, and each arm as (how far up the trunk it leaves, which way round, how far
# out it reaches before it turns up, how long it rises, and how it is: "up", "bud", "droop" or "twist")
SAGUAROS = [
    {"high": 11.0, "arms": [(0.42, 3.0, 0.9, 3.6, "up"), (0.55, 0.25, 0.8, 2.6, "up")]},
    {"high": 5.6, "arms": [], "fat": 1.1},
    {"high": 13.6, "arms": [(0.36, 3.3, 1.0, 5.0, "up"), (0.44, -0.2, 1.1, 4.2, "up"), (0.5, 1.2, 0.8, 3.4, "up"), (0.56, 2.6, 0.7, 2.2, "droop"), (0.62, 0.5, 0.6, 1.6, "up"), (0.4, 4.6, 0.8, 3.0, "up")], "bloom": 1, "holes": 3, "bark": 1.6},
    {"high": 12.0, "arms": [(0.4, 0.1, 1.0, 4.2, "up"), (0.48, 1.45, 0.9, 3.0, "up"), (0.58, 3.2, 0.8, 2.0, "up")], "bloom": 1, "holes": 1},
    {"high": 8.2, "arms": [(0.6, 2.9, 0.3, 0.0, "bud"), (0.66, 0.4, 0.3, 0.0, "bud")], "lean": 0.03},
    {"high": 10.0, "arms": [(0.5, 0.0, 1.2, 3.4, "up"), (0.62, 3.4, 0.4, 0.0, "bud")], "lean": -0.04, "holes": 2, "bark": 1.0},
    {"high": 12.8, "arms": [(0.38, 3.1, 1.1, 4.6, "up"), (0.4, 0.0, 1.0, 4.0, "twist"), (0.5, 2.2, 0.9, 3.2, "up"), (0.52, 5.4, 0.8, 2.8, "up")], "holes": 2, "bark": 1.3, "fruit": 1},
    {"high": 9.0, "arms": [(0.5, 3.14, 0.9, 2.6, "up"), (0.52, 0.0, 0.9, 2.9, "up")], "bloom": 1, "fat": 1.05},
    {"high": 13.2, "arms": [(0.34, 0.3, 1.2, 5.4, "up"), (0.42, 2.8, 1.0, 4.4, "up"), (0.47, 1.7, 0.9, 3.0, "up"), (0.55, 4.4, 0.7, 2.4, "up"), (0.66, 3.3, 0.4, 0.0, "bud")], "holes": 3, "bark": 1.8, "lean": 0.02},
]


def _holes(stems: Stems, stem, count: int) -> None:
    """Woodpecker holes in the upper trunk: a dark mouth with a paler callused lip."""
    plant, rng = stems.plant, stems.rng
    for k in range(count):
        n = int(len(stem["s"]) * rng.uniform(0.5, 0.86))
        place, z, out = stems.on(stem, n, rng.uniform(-0.8, 0.8))
        size = rng.uniform(0.04, 0.06)
        plant.disc(z + 0.003, place, size * 1.35, (120, 110, 86), sides=9, squash=1.25)
        plant.disc(z + 0.004, place + np.array([0.004, -0.004]), size, (26, 22, 20), sides=9, squash=1.25)


def saguaro(rng: np.random.Generator, spec: dict) -> Plant:
    """One saguaro (Carnegiea gigantea): a fluted column, a little narrower at its foot than a third of
    the way up, with a domed top; its arms leave the trunk level through a narrow neck, turn up in an elbow
    and rise as columns of their own, never as tall as the trunk."""
    shape = spec["shapes"][spec.get("number", 0) % len(spec["shapes"])]
    plant = Plant()
    stems = Stems(plant, rng)
    high = shape["high"] * rng.uniform(0.96, 1.04)
    radius = min(0.2 + 0.011 * high, 0.36) * shape.get("fat", 1.0) * rng.uniform(0.95, 1.05)
    lean = shape.get("lean", 0.0)
    ribs = int(rng.integers(19, 25))
    skin, spines, bark_colours = spec["skin"], spec["spines"], spec["bark"]
    points, s = _course(rng, (0.0, -0.03, 0.0), _level(0.0), [(0.0, np.pi / 2 - lean), (high, np.pi / 2 - lean * 0.3)], step=0.045, wander=0.012)
    waists = [(high * rng.uniform(0.3, 0.85), rng.uniform(0.05, 0.1), rng.uniform(0.12, 0.3)) for _ in range(int(rng.integers(1, 4)))]
    bark = (shape["bark"], bark_colours, 0.6) if shape.get("bark") else None
    trunk = stems.add(points, s, _girth(s, radius, cap=1.15, foot=0.84, top=0.86, waists=waists), skin, ribs, 0.11, spines, bark, groove=1.25)
    tips = [trunk]
    for up, around, reach, rise, how in shape["arms"]:
        n = int(np.searchsorted(s, up * high))
        around = around + rng.normal(0.0, 0.12)
        heading = _level(around)
        start = points[n] + heading * trunk["r"][n] * 0.35
        thick = radius * rng.uniform(0.78, 0.93)
        reach = reach * 0.8 + trunk["r"][n]
        if how == "bud":   # an arm of a few years: a ball on the trunk's side
            arm, arm_s = _course(rng, start, heading, [(0.0, 0.1), (reach, 0.5)], step=0.03)
            stems.add(arm, arm_s, _girth(arm_s, thick * 0.95, cap=1.6, neck=0.3), skin, ribs - 4, 0.11, spines, groove=1.25)
            continue
        if how == "droop":   # an arm a frost has bent: it hangs, and its tip turns up again
            pitches = [(0.0, 0.1), (reach, -0.7), (rise * 0.6, -1.2), (rise * 0.4, 0.1)]
        elif how == "twist":
            pitches = [(0.0, -0.35), (reach * 0.8, -0.2), (1.0, 1.2), (rise * 0.5, 1.75), (rise * 0.5, 1.45)]
        else:
            pitches = [(0.0, rng.uniform(-0.25, 0.1)), (reach * 0.7, 0.15), (rng.uniform(0.75, 1.0), np.pi / 2 + rng.normal(0.0, 0.05)), (rise, np.pi / 2 + rng.normal(0.02, 0.05))]
        arm, arm_s = _course(rng, start, heading, pitches, step=0.04, wander=0.015)
        waist = [(arm_s[-1] * rng.uniform(0.4, 0.85), rng.uniform(0.04, 0.09), rng.uniform(0.12, 0.25))]
        tips.append(stems.add(arm, arm_s, _girth(arm_s, thick, cap=1.15, top=0.9, neck=0.34, waists=waist), skin, ribs - int(rng.integers(3, 7)), 0.11, spines, groove=1.25))
    if shape.get("holes"):
        trunk["marks"].append(lambda: _holes(stems, trunk, shape["holes"]))
    stems.paint()
    for tip in tips:
        if shape.get("bloom"):
            _blooms(stems, tip, int(rng.integers(7, 13)), (250, 248, 236), (236, 214, 110), size=0.055, buds=int(rng.integers(3, 7)))
        elif shape.get("fruit"):
            _blooms(stems, tip, int(rng.integers(5, 9)), (196, 44, 50), (60, 20, 24), size=0.045, fruit=((170, 52, 60), 0.5))
    return plant


CARDONS = [
    {"high": 14.0, "arms": 7, "from": (0.1, 0.26)},
    {"high": 17.0, "arms": 11, "from": (0.08, 0.3), "forks": 3},
    {"high": 11.0, "arms": 5, "from": (0.12, 0.24), "lean": 0.03},
]


def cardon(rng: np.random.Generator, spec: dict) -> Plant:
    """One cardon (Pachycereus pringlei): a short trunk a metre through, and from a man's height up it
    many heavy arms that turn straight up beside it and stand close together to nearly its own height, so
    the whole is a great sheaf of columns. Blue-grey green, with few deep ribs; its old trunk is grey bark."""
    shape = spec["shapes"][spec.get("number", 0) % len(spec["shapes"])]
    plant = Plant()
    stems = Stems(plant, rng)
    high = shape["high"] * rng.uniform(0.95, 1.05)
    radius = 0.36 + 0.012 * high
    skin, spines = spec["skin"], spec["spines"]
    lean = shape.get("lean", 0.0)
    points, s = _course(rng, (0.0, -0.03, 0.0), _level(0.0), [(0.0, np.pi / 2 - lean), (high, np.pi / 2)], step=0.06, wander=0.01)
    low = high * shape["from"][1]
    girth = _girth(s, radius, cap=1.1, foot=0.95, top=1.0) * (1.0 - 0.42 * _ramp(s, low * 0.8, low * 1.6))
    bark = (low * 1.25, spec["bark"], 0.35)
    trunk = stems.add(points, s, girth, skin, int(rng.integers(13, 17)), 0.17, spines, bark, groove=1.1)
    count = shape["arms"]
    turns = (np.arange(count) + rng.uniform(0.0, 1.0)) * 2.4 + rng.normal(0.0, 0.2, count)   # spread all round
    arms = []
    for k in range(count):
        up = high * rng.uniform(*shape["from"])
        n = int(np.searchsorted(s, up))
        heading = _level(turns[k])
        thick = radius * rng.uniform(0.5, 0.7)
        reach = trunk["r"][n] + thick + rng.uniform(0.1, 0.9) + 0.3 * k / count
        rise = max(high * rng.uniform(0.62, 0.97) - up - 0.6, 1.5)
        pitches = [(0.0, rng.uniform(0.1, 0.5)), (reach, 0.7), (rng.uniform(0.6, 0.9), np.pi / 2 + rng.normal(0.0, 0.03)), (rise, np.pi / 2 + rng.normal(0.0, 0.03))]
        arm, arm_s = _course(rng, points[n] + heading * trunk["r"][n] * 0.3, heading, pitches, step=0.06, wander=0.012)
        waist = [(arm_s[-1] * rng.uniform(0.3, 0.9), rng.uniform(0.04, 0.08), rng.uniform(0.15, 0.3)) for _ in range(2)]
        arms.append((arm, arm_s, stems.add(arm, arm_s, _girth(arm_s, thick, cap=1.1, top=0.92, neck=0.2, waists=waist), skin, int(rng.integers(11, 15)), 0.17, spines,
                                           (low * 0.7, spec["bark"], 0.6), groove=1.1), heading, thick))
    for k in range(shape.get("forks", 0)):   # an arm's own arm, turning up beside it
        arm, arm_s, parent, heading, thick = arms[int(rng.integers(len(arms)))]
        n = int(np.searchsorted(arm_s, arm_s[-1] * rng.uniform(0.35, 0.6)))
        side = _level(np.arctan2(heading[2], heading[0]) + rng.choice([-1.0, 1.0]) * rng.uniform(0.4, 1.3))
        rise = (arm_s[-1] - arm_s[n]) * rng.uniform(0.5, 0.9)
        twig, twig_s = _course(rng, arm[n] + side * thick * 0.3, side, [(0.0, 0.2), (thick + rng.uniform(0.2, 0.5), 0.6), (0.6, np.pi / 2), (rise, np.pi / 2)], step=0.06, wander=0.01)
        stems.add(twig, twig_s, _girth(twig_s, thick * 0.85, cap=1.1, neck=0.25), skin, 12, 0.17, spines, groove=1.1)
    stems.paint()
    return plant


def organ_pipe(rng: np.random.Generator, spec: dict) -> Plant:
    """One organ pipe cactus (Stenocereus thurberi): a dozen or more slim columns that leave the ground
    together, lean out a little and then rise, of every height; no trunk at all."""
    shape = spec["shapes"][spec.get("number", 0) % len(spec["shapes"])]
    plant = Plant()
    stems = Stems(plant, rng)
    high = shape["high"] * rng.uniform(0.95, 1.05)
    count = shape["stems"]
    spread = shape.get("spread", 0.45)
    turns = (np.arange(count) + rng.uniform(0.0, 1.0, count)) * 2.4
    for k in range(count):
        heading = _level(turns[k])
        out = np.sqrt((k + 0.5) / count)   # the outer stems are the younger and lean the most
        tall = high * (1.0 - 0.55 * out ** 2 * rng.uniform(0.3, 1.0)) * rng.uniform(0.82, 1.0)
        if rng.uniform() < shape.get("young", 0.15):
            tall *= rng.uniform(0.25, 0.5)
        thick = rng.uniform(0.07, 0.095)
        start = heading * out * spread * rng.uniform(0.6, 1.0) + np.array([0.0, -0.03, 0.0])
        first = np.pi / 2 - min(out * rng.uniform(0.35, 0.75) * shape.get("splay", 1.0), 1.25)
        pitches = [(0.0, first), (rng.uniform(0.9, 1.8) * (0.4 + 0.6 * out), np.pi / 2 - out * rng.uniform(0.08, 0.3)), (max(tall - 1.2, 0.4), np.pi / 2 - out * rng.uniform(-0.02, 0.12))]
        stem, stem_s = _course(rng, start, heading, pitches, step=0.03, wander=0.02)
        waists = [(stem_s[-1] * rng.uniform(0.2, 0.9), rng.uniform(0.06, 0.14), rng.uniform(0.04, 0.09)) for _ in range(int(rng.integers(1, 4)))]
        stems.add(stem, stem_s, _girth(stem_s, thick, cap=1.2, foot=0.9, top=0.95, waists=waists), spec["skin"], int(rng.integers(13, 18)), 0.13, spec["spines"],
                  (rng.uniform(0.1, 0.5), spec["bark"], 0.7), groove=1.0)
    stems.paint()
    return plant


ORGAN_PIPES = [
    {"high": 5.4, "stems": 14, "spread": 0.9, "splay": 1.5},
    {"high": 6.6, "stems": 22, "spread": 1.2, "splay": 1.6},
    {"high": 4.2, "stems": 9, "spread": 0.6, "young": 0.3, "splay": 1.3},
    {"high": 5.0, "stems": 17, "spread": 1.3, "splay": 1.9},
]

BARREL_SKIN = {"colours": [(34, 56, 40), (76, 116, 76), (136, 168, 108)]}
BARREL_SPINES = {"every": 0.045, "long": 0.065, "colours": [(104, 40, 38), (226, 128, 108)], "size": 0.014, "fuzz": 5.5, "wide": 0.0042, "all_over": 0.7, "hook": 0.3, "fan": 0.9}
BARREL_SPINES_PALE = {**BARREL_SPINES, "colours": [(120, 84, 60), (232, 190, 130)]}
BARRELS = [
    {"high": 0.9, "lean": 0.2, "bloom": (244, 170, 40)},
    {"high": 0.55, "lean": -0.08, "round": 1},
    {"high": 1.4, "lean": 0.28, "bloom": (244, 208, 60)},
    {"high": 1.1, "lean": -0.22, "fruit": 1, "pale": 1},
    {"high": 0.7, "lean": 0.12, "pup": 1},
]


def barrel(rng: np.random.Generator, spec: dict) -> Plant:
    """One barrel cactus (Ferocactus): a single fat ribbed stem, round when young and a leaning keg when
    old, caged in stout hooked red spines; its flowers and yellow fruit stand in a ring on the crown."""
    shape = spec["shapes"][spec.get("number", 0) % len(spec["shapes"])]
    plant = Plant()
    stems = Stems(plant, rng)
    high = shape["high"] * rng.uniform(0.92, 1.08)
    radius = (0.19 + 0.07 * high) * (1.15 if shape.get("round") else 1.0)
    lean = shape["lean"]
    spines = BARREL_SPINES_PALE if shape.get("pale") else BARREL_SPINES

    def one(start, tall, thick, lean):
        points, s = _course(rng, start, _level(0.0), [(0.0, np.pi / 2 - lean * 0.4), (tall, np.pi / 2 - lean)], step=0.012)
        girth = _girth(s, thick, cap=0.85, foot=0.78, top=0.94)
        return stems.add(points, s, girth, spec["skin"], int(rng.integers(20, 27)), 0.2, spines, (rng.uniform(0.04, 0.12) * tall + 0.03, [(70, 58, 46), (120, 104, 84), (160, 146, 120)], 0.8), groove=0.9)

    body = one((0.0, -0.02, 0.0), high, radius, lean)
    if shape.get("pup"):
        one((np.sign(lean) * -radius * 1.5, -0.02, 0.12), high * 0.42, radius * 0.6, -lean)
    stems.paint()
    if shape.get("bloom"):
        _blooms(stems, body, int(rng.integers(6, 11)), shape["bloom"], (250, 230, 120), size=0.045, back=(0.05, 0.55), buds=3)
    elif shape.get("fruit"):
        _blooms(stems, body, int(rng.integers(7, 12)), (236, 214, 90), (150, 130, 60), size=0.04, back=(0.05, 0.5), fruit=((232, 208, 84), 1.0))
    return plant


# ---- prickly pear ----

PEAR_SKIN = [(40, 66, 50), (100, 138, 96), (172, 198, 134)]
PEAR_OLD = [(56, 66, 46), (112, 128, 88), (166, 178, 126)]
_PAD = np.concatenate([np.linspace(0.0, 0.56, 5), 0.56 + 0.44 * np.sin(np.linspace(0.0, np.pi / 2, 7))[1:]])
# a pad's half-width from its joint to its tip: narrow at the joint, widest past the middle, round at the top
_PAD_WIDE = np.where(_PAD < 0.56, 0.24 + 0.76 * np.sin(np.pi / 2 * np.clip(_PAD / 0.56, 0.0, 1.0)) ** 1.15, np.sqrt(np.clip(1.0 - ((_PAD - 0.56) / 0.44) ** 2, 0.0, 1.0)))
PEARS = [
    {"high": 1.2, "starts": 7, "fruit": 0.45},
    {"high": 0.6, "starts": 4},
    {"high": 1.9, "starts": 8, "bloom": 0.3, "upright": 1.3, "sprawl": 0.85},
    {"high": 0.9, "starts": 8, "sprawl": 1.5},
    {"high": 1.5, "starts": 8, "fruit": 0.5, "sprawl": 1.1},
    {"high": 0.8, "starts": 5, "bloom": 0.45},
]


def _pad(plant, rng, foot, way, flat, long, wide, colours, lit, spines=True, dress=None):
    """One flat pad: it grows from `foot` along `way`, and `flat` is the way its face looks (both in space).
    Seen face on it is an egg, edge on a thick blade. Returns the places along its top rim (x, y, how near)."""
    across = np.cross(way, flat)
    side = np.array([-way[1], way[0]]) / max(np.hypot(way[0], way[1]), 1e-6)
    half = np.hypot(across[:2] @ side * wide * 0.5, flat[:2] @ side * wide * 0.09)   # as wide as it shows from here
    seen = np.hypot(way[0], way[1]) * long
    ahead = way[:2] / max(np.hypot(way[0], way[1]), 1e-6)
    z = float(foot[2] + way[2] * long * 0.5)
    middle = foot[:2][None, :] + ahead[None, :] * (_PAD * seen)[:, None]
    left = middle + side[None, :] * (_PAD_WIDE * half)[:, None]
    right = middle - side[None, :] * (_PAD_WIDE * half)[:, None]
    rim = np.concatenate([left, right[::-1]])
    face = _tone(colours, lit) * rng.normal(1.0, 0.04)
    plant.polygon(z, rim, _tone(colours, lit * 0.45))   # its thick edge, in shade down the side away from the light
    lift = np.array([-0.035, 0.03]) * half * 2.0
    centre = middle.mean(axis=0)
    plant.polygon(z + 1e-4, (rim - centre) * 0.9 + centre + lift, face)
    showing = abs(flat[2])
    if showing > 0.3:   # light pooled on the upper shoulder of the face
        plant.polygon(z + 2e-4, (rim - centre) * np.array([0.62, 0.62]) + centre + lift * 3.2 + ahead * seen * 0.08, _tone(colours, min(lit + 0.16, 1.0)) * rng.normal(1.0, 0.03))
    if spines and showing > 0.25:   # spine clusters in slanting rows across the face
        gap = 0.042
        rows = int(seen / gap)
        for row in range(1, rows):
            t = row / rows
            reach = float(np.interp(t, _PAD, _PAD_WIDE)) * half * 0.86
            for k in range(-int(reach / gap), int(reach / gap) + 1):
                spot = foot[:2] + ahead * seen * t + side * (k + 0.5 * (row % 2)) * gap * min(1.0, half / (wide * 0.5) + 0.15)
                if abs((k + 0.5 * (row % 2)) * gap) > reach:
                    continue
                plant.disc(z + 3e-4, spot, 0.006, (150, 116, 70), sides=5)
                if rng.uniform() < 0.75:
                    aim = rng.normal(-1.57, 0.7)
                    plant.line(z + 4e-4, [spot, spot + np.array([np.cos(aim), np.sin(aim)]) * rng.uniform(0.015, 0.035)], 0.004, np.array((236, 228, 196)) * (0.72 + 0.3 * lit))
    else:   # edge on: its spines stand off both faces
        for k in range(int(seen / 0.03)):
            t = rng.uniform(0.15, 1.0)
            spot = foot[:2] + ahead * seen * t + side * float(np.interp(t, _PAD, _PAD_WIDE)) * half * rng.choice([-1.0, 1.0])
            aim = rng.uniform(0.0, 6.28)
            plant.line(z + 4e-4, [spot, spot + np.array([np.cos(aim), np.sin(aim)]) * rng.uniform(0.015, 0.03)], 0.004, np.array((230, 222, 190)) * (0.7 + 0.3 * lit))
    if dress is not None:   # fruit or flowers standing in a row on the top rim
        what, colour, heart = dress
        for k in range(int(rng.integers(2, 6))):
            t = rng.uniform(0.62, 1.0)
            edge = rng.choice([-1.0, 1.0]) if t < 0.95 else 0.0
            spot = foot[:2] + ahead * seen * t + side * float(np.interp(t, _PAD, _PAD_WIDE)) * half * edge * 0.95
            out = ahead * 0.75 + side * edge * 0.65 + rng.normal(0.0, 0.15, 2)
            out /= np.hypot(*out)
            shade = 0.72 + 0.3 * lit
            if what == "fruit":
                plant.disc(z + 5e-4, spot + out * 0.025, 0.017, np.asarray(colour, np.float64) * shade * rng.normal(1.0, 0.08), sides=8, squash=1.6, turn=np.arctan2(out[0], out[1]))
                plant.disc(z + 6e-4, spot + out * 0.03 + np.array([-0.005, 0.005]), 0.006, np.minimum(np.asarray(colour, np.float64) * 1.5 + 30.0, 255.0) * shade, sides=6, squash=1.5, turn=np.arctan2(out[0], out[1]))
            else:
                plant.line(z + 5e-4, [spot, spot + out * 0.035], 0.02, np.array((112, 140, 84)) * shade)
                plant.disc(z + 6e-4, spot + out * 0.05, 0.036, np.asarray(colour, np.float64) * shade * rng.normal(1.0, 0.04), sides=9, squash=0.62, turn=np.arctan2(out[0], out[1]))
                plant.disc(z + 7e-4, spot + out * 0.055, 0.012, np.asarray(heart, np.float64) * shade, sides=6, squash=0.7, turn=np.arctan2(out[0], out[1]))


def prickly_pear(rng: np.random.Generator, spec: dict) -> Plant:
    """One prickly pear (Opuntia engelmannii and its kin): pad set on pad, each turned its own way, piling
    into a mound wider than it is high. Old pads at the foot are yellowed and corky; the fruit (tunas) and
    the flowers stand in rows along the top rims of the outer pads."""
    shape = spec["shapes"][spec.get("number", 0) % len(spec["shapes"])]
    plant = Plant()
    high = shape["high"] * rng.uniform(0.9, 1.1)
    size = float(np.clip(0.2 + 0.05 * high, 0.2, 0.32))
    sprawl = shape.get("sprawl", 1.0)
    half = high * 0.95 * sprawl   # the mound's half-width: it is wider than it is high
    pads = []   # (foot, way, flat, long, wide, age from the ground, whether it carries younger pads)
    todo = []
    for k in range(shape["starts"]):
        x = (k + rng.uniform(0.1, 0.9)) / shape["starts"] * 1.3 - 0.65
        todo.append((np.array([x * half, -0.06, rng.uniform(-0.3, 0.3) * half]), 0, rng.uniform(0.0, 6.28)))
    while todo and len(pads) < 420:
        foot, age, turn = todo.pop(int(rng.integers(len(todo))))
        tip_over = min(abs(rng.normal(0.45, 0.35)) / shape.get("upright", 1.0), 1.3)
        aim = turn + rng.normal(0.0, 1.0)
        way = UP * np.cos(tip_over) + _level(aim) * np.sin(tip_over)
        spin = rng.uniform(0.0, np.pi)
        level = np.cross(way, UP)
        level = level / np.linalg.norm(level) if np.linalg.norm(level) > 1e-3 else np.array([1.0, 0.0, 0.0])
        flat = level * np.cos(spin) + np.cross(way, level) * np.sin(spin)
        if flat[2] < 0.0:
            flat = -flat
        long = size * rng.uniform(0.8, 1.15)
        wide = long * rng.uniform(0.7, 0.92)
        top = foot + way * long
        roof = high * max(1.0 - (top[0] / half) ** 2, 0.0) ** 0.6 * rng.uniform(0.85, 1.08)   # the mound's outline
        if top[1] > roof or abs(top[2]) > half * 0.6:
            if age and pads:
                continue
            way = way * np.array([0.3, 1.0, 0.3])
            way /= np.linalg.norm(way)
            long *= 0.75
            wide *= 0.75
        room = roof - top[1]
        children = 0 if room < long * 0.4 else int(rng.choice([1, 2, 3], p=[0.4, 0.44, 0.16] if age > 1 else [0.0, 0.6, 0.4]))
        pads.append((foot, way, flat, long, wide, age, children > 0))
        for k in range(children):
            t = rng.uniform(0.72, 1.0)
            off = np.cross(way, flat) * rng.uniform(-0.4, 0.4) * wide * (1.0 - t) * 3.0
            todo.append((foot + way * long * t * 0.94 + off, age + 1, aim))
    top_of = max(foot[1] + way[1] * long for foot, way, flat, long, wide, age, parent in pads)
    for foot, way, flat, long, wide, age, parent in pads:
        height = (foot[1] + way[1] * long * 0.5) / max(top_of, 1e-6)
        lit = (0.2 + 0.7 * _light(flat)) * (0.6 + 0.4 * _ramp(height, 0.0, 0.7)) * (0.85 + 0.15 * _ramp(foot[2], -0.5 * high, 0.3 * high)) + rng.normal(0.0, 0.04)
        old = age == 0 or (age == 1 and rng.uniform() < 0.4)
        colours = PEAR_OLD if old else PEAR_SKIN
        if not parent and age > 1 and rng.uniform() < 0.5:
            long, wide = long * 0.8, wide * 0.8
            colours = [np.asarray(colour) * np.array([1.04, 1.06, 0.9]) for colour in PEAR_SKIN]   # the year's new pads are a yellower green
        dress = None
        outer = not parent and age >= 2
        if outer and shape.get("fruit") and rng.uniform() < shape["fruit"]:
            dress = ("fruit", (150, 28, 64), None)
        if outer and shape.get("bloom") and rng.uniform() < shape["bloom"]:
            dress = ("bloom", (248, 216, 60), (236, 150, 50))
        _pad(plant, rng, foot, way, flat, long, wide, colours, lit, dress=dress)
    return plant


# ---- cholla ----

CHOLLAS = [
    {"high": 1.5, "trunk": 0.5, "arms": 8, "joints": 3},
    {"high": 2.6, "trunk": 0.5, "arms": 9, "joints": 4, "chains": 12},
    {"high": 1.1, "trunk": 0.45, "arms": 6, "joints": 2},
    {"high": 2.0, "trunk": 0.45, "arms": 9, "joints": 3, "lean": 0.2},
    {"high": 3.0, "trunk": 0.45, "arms": 11, "joints": 4, "chains": 18, "lean": -0.1},
]
CHOLLA_TRUNK = [(22, 18, 16), (56, 46, 38), (96, 82, 66)]
CHOLLA_OLD = [(48, 40, 30), (96, 82, 58), (150, 130, 92)]
CHOLLA_FLESH = [(70, 84, 50), (128, 142, 84), (186, 190, 120)]
CHOLLA_SPINES = [(150, 136, 92), (226, 212, 150), (255, 246, 200)]


def _joint(plant, rng, a, b, thick, age, lit, glow=1.0):
    """One joint of a cholla from a to b. age 0 is this year's, sheathed in pale spines that hold the light;
    by 3 it is dark and its spines are dull."""
    z = float((a[2] + b[2]) * 0.5)
    dead = age >= 5
    old = min(age / 3.0, 1.0)
    if dead:
        lit *= 0.5
    flesh = _tone(CHOLLA_FLESH, lit) * (1.0 - old) + _tone(CHOLLA_OLD, lit) * old
    way = (b - a)[:2]
    long = max(np.hypot(*way), 1e-6)
    side = np.array([-way[1], way[0]]) / long
    if side[0] > 0.0:
        side = -side
    plant.line(z, [a[:2], b[:2]], thick * 0.86, flesh * 0.84)
    plant.line(z + 1e-4, [a[:2] + side * thick * 0.14, b[:2] + side * thick * 0.14], thick * 0.42, flesh * 1.1)
    plant.disc(z, b[:2], thick * 0.43, flesh * 0.88, sides=8)
    plant.disc(z, a[:2], thick * 0.43, flesh * 0.84, sides=8)
    spines = _tone(CHOLLA_SPINES, 0.3 + 0.7 * lit) * (1.0 - old * (0.9 if dead else 0.62)) + np.array((40, 32, 26)) * old * (0.9 if dead else 0.62)
    count = int(np.linalg.norm(b - a) * thick * 15000 * (1.0 - 0.5 * old) * glow)
    for k in range(count):
        t = rng.uniform(-0.02, 1.04)
        off = rng.uniform(-1.0, 1.0)
        spot = a[:2] + way * t + side * off * thick * 0.5
        aim = np.arctan2(side[1], side[0]) + (0.0 if off > 0 else np.pi) + rng.normal(0.0, 0.9)
        reach = rng.uniform(0.014, 0.03) * (0.6 + 0.4 * abs(off))
        tone = spines * rng.uniform(0.8, 1.14) * (1.08 if off > 0.3 else 0.94)
        plant.line(z + 2e-4 + 1e-5 * abs(off), [spot, spot + np.array([np.cos(aim), np.sin(aim)]) * reach], 0.003, tone)


def cholla(rng: np.random.Generator, spec: dict) -> Plant:
    """One cholla (teddy-bear and chain-fruit, Cylindropuntia bigelovii and fulgida): a dark woody trunk
    under a head of short jointed cylinders, each so thick with straw spines that it has a pale halo; the
    old joints below are brown, and loose joints lie where they fell."""
    shape = spec["shapes"][spec.get("number", 0) % len(spec["shapes"])]
    plant = Plant()
    high = shape["high"] * rng.uniform(0.92, 1.08)
    lean = shape.get("lean", 0.0) + rng.normal(0.0, 0.04)
    thick = 0.055 + 0.012 * high
    # the trunk: stout, dark and a little crooked, its old spine cushions showing as pale flecks
    stems = Stems(plant, rng)
    side = 0.0 if lean >= 0.0 else np.pi
    points, s = _course(rng, (0.0, -0.02, 0.0), _level(side), [(0.0, np.pi / 2 - abs(lean) * 0.4), (high * shape["trunk"], np.pi / 2 - abs(lean) * 1.6)], step=0.025, wander=0.06)
    trunk = stems.add(points, s, thick * (0.98 - 0.25 * s / s[-1]), {"colours": CHOLLA_TRUNK, "vary": 0.04}, ribs=0)
    stems.paint()
    for k in range(int(s[-1] * 260)):
        n = int(rng.integers(1, len(s) - 1))
        place, z, out = stems.on(trunk, n, rng.uniform(-1.4, 1.4))
        aim = rng.uniform(0.0, 6.28)
        plant.line(z + 0.003, [place, place + np.array([np.cos(aim), np.sin(aim)]) * rng.uniform(0.008, 0.024)], 0.004, np.array(CHOLLA_TRUNK[int(rng.integers(0, 3))]) * rng.uniform(0.6, 1.5))
    trunk_top = points[-1]

    def on_trunk(up):
        return points[int(np.clip(up * (len(points) - 1), 0, len(points) - 1))]

    joints = []   # (a, b, thick, joints from here to a tip)

    def branch(start, way, left, wide):
        long = rng.uniform(0.11, 0.19) * (1.0 + 0.1 * high)
        way = way + rng.normal(0.0, 0.22, 3) + UP * 0.12
        way /= np.linalg.norm(way)
        end = start + way * long
        if end[1] < high * 0.2:
            end[1] = high * 0.2 + rng.uniform(0.0, 0.1)
        deepest = 0
        if left > 0:
            for k in range(int(rng.choice([1, 2, 3], p=[0.35, 0.45, 0.2]))):
                turn = rng.uniform(0.0, 6.28)
                out = _level(turn) * rng.uniform(0.5, 1.1) + UP * rng.uniform(0.1, 0.9)
                deepest = max(deepest, 1 + branch(end, way * 0.5 + out / np.linalg.norm(out), left - 1 - int(rng.uniform() < 0.3), wide * 0.92))
        joints.append((start, end, wide, deepest))
        return deepest

    for k in range(shape["arms"]):
        turn = 2.4 * k + rng.uniform(0.0, 1.0)
        up = rng.uniform(0.5, 1.0)
        out = _level(turn) * rng.uniform(0.5, 1.0) + UP * rng.uniform(0.3, 1.0)
        branch(on_trunk(up), out / np.linalg.norm(out), shape["joints"], thick)
    for k in range(int(rng.integers(4, 9))):   # dead joints of other years still hanging on the trunk, dark and drooping
        up = rng.uniform(0.3, 0.9)
        turn = rng.uniform(0.0, 6.28)
        a = on_trunk(up) + _level(turn) * thick * 0.5
        mid = a + (_level(turn) * rng.uniform(0.6, 1.0) - UP * rng.uniform(0.2, 0.7)) * rng.uniform(0.09, 0.14)
        b = mid + (_level(turn) * rng.uniform(0.0, 0.4) - UP) * rng.uniform(0.08, 0.13)
        joints.append((a, mid, thick * 0.7, 5))
        joints.append((mid, b, thick * 0.65, 5))
    top = max(b[1] for a, b, wide, age in joints)
    for a, b, wide, age in joints:
        lit = float(np.clip(0.3 + 0.55 * _ramp(b[1] / top, 0.3, 1.0) + 0.15 * b[2] / high - 0.12 * b[0] / high + rng.normal(0.0, 0.06), 0.0, 1.0)) if age < 5 else 0.5
        _joint(plant, rng, a, b, wide, age, lit)
    for k in range(shape.get("chains", 0)):   # chain-fruit: strings of green fruit hanging under the head
        a, b, wide, age = joints[int(rng.integers(len(joints)))]
        at = b.copy()
        for link in range(int(rng.integers(2, 6))):
            below = at + np.array([rng.normal(0.0, 0.012), -0.045, 0.0])
            if below[1] < high * 0.25:
                break
            plant.disc(float(at[2]) + 3e-4, (at[:2] + below[:2]) * 0.5, 0.018, np.array((122, 140, 84)) * rng.uniform(0.85, 1.1), sides=7, squash=1.5)
            at = below
    for k in range(int(rng.integers(1, 5))):   # fallen joints
        x = float(np.clip(rng.normal(0.0, 0.25 * high), -0.45 * high, 0.45 * high)) + lean * high * 0.5
        a = np.array([x, rng.uniform(0.01, 0.04), rng.uniform(0.2, 0.5)])
        turn = rng.uniform(-0.5, 0.5)
        b = a + np.array([np.cos(turn), np.sin(turn) * 0.3, 0.0]) * rng.uniform(0.1, 0.17)
        _joint(plant, rng, a, b, thick * 0.95, int(rng.integers(0, 3)), rng.uniform(0.5, 0.85))
    return plant


# ---- ocotillo ----

OCOTILLOS = [
    {"high": 4.6, "canes": 24, "leafy": 1, "flame": 0.85},
    {"high": 5.6, "canes": 30, "leafy": 0, "flame": 0.0, "splay": 0.75},
    {"high": 3.4, "canes": 14, "leafy": 1, "flame": 0.6, "splay": 0.55},
    {"high": 4.0, "canes": 20, "leafy": 0, "flame": 0.7, "splay": 0.7},
    {"high": 5.0, "canes": 36, "leafy": 1, "flame": 0.9, "splay": 0.8},
]
CANE = [(74, 70, 62), (136, 132, 118), (196, 190, 170)]
CANE_GREEN = [(60, 72, 50), (118, 134, 92), (176, 186, 136)]
OCOTILLO_LEAF = [(38, 70, 30), (86, 132, 54), (150, 190, 84)]


def ocotillo(rng: np.random.Generator, spec: dict) -> Plant:
    """One ocotillo (Fouquieria splendens): long thorny canes that all leave one root crown and lean out
    in a spray, hardly branching. Bare, they are grey and furrowed; after rain every cane is sleeved in small
    green leaves, and in spring each ends in a flame of red flowers."""
    shape = spec["shapes"][spec.get("number", 0) % len(spec["shapes"])]
    plant = Plant()
    high = shape["high"] * rng.uniform(0.94, 1.06)
    splay = shape.get("splay", 0.65)
    leafy = shape["leafy"]
    for k in range(7):   # the woody crown the canes leave: low grey lumps
        plant.disc(rng.uniform(-0.1, 0.1), (rng.normal(0.0, 0.05 + 0.01 * high), 0.02 + rng.uniform(0.0, 0.04)), rng.uniform(0.04, 0.07) + 0.006 * high, _tone(CANE, rng.uniform(0.25, 0.6)), sides=9, squash=0.7)
    count = shape["canes"]
    for k in range(count):
        turn = 2.4 * k + rng.uniform(0.0, 1.0)
        tip_over = splay * np.sqrt((k + 0.6) / count) * rng.uniform(0.7, 1.1)
        heading = _level(turn)
        long = high * rng.uniform(0.62, 1.0) / max(np.cos(tip_over * 0.8), 0.6)
        if rng.uniform() < 0.12:
            long *= rng.uniform(0.35, 0.6)
        bow = rng.normal(0.0, 0.12)   # canes bow in or out along their length
        points, s = _course(rng, heading * rng.uniform(0.0, 0.1) + np.array([0.0, 0.0, 0.0]), heading,
                            [(0.0, np.pi / 2 - tip_over * 0.55), (long * 0.3, np.pi / 2 - tip_over), (long * 0.7, np.pi / 2 - tip_over * (1.0 + bow) - bow * 0.3)], step=0.05, wander=0.035)
        thick = (0.022 + 0.004 * high) * rng.uniform(0.8, 1.15) * (1.0 - 0.72 * s / s[-1]) + 0.004
        z = points[:, 2]
        out = heading[2] * np.sin(tip_over)   # a cane leaning toward the eye shows its lit upper side
        lit = float(np.clip(0.55 - 0.3 * heading[0] * np.sin(tip_over) + 0.3 * out + rng.normal(0.0, 0.07), 0.0, 1.0))
        back = float(np.clip(-heading[2] * np.sin(tip_over), 0.0, 1.0)) * 0.22
        colours = CANE_GREEN if leafy else CANE
        for n in range(len(points) - 1):
            colour = _tone(colours, lit * (0.6 + 0.4 * s[n] / s[-1])) * (1.0 - back) + SKY * 0.55 * back
            plant.line(float(z[n]), [points[n, :2], points[n + 1, :2]], float(thick[n]), colour)
            if n % 2 == 0:   # the furrows of the bark
                plant.line(float(z[n]) + 1e-4, [points[n, :2] + np.array([thick[n] * 0.2, 0.0]), points[n + 1, :2] + np.array([thick[n] * 0.2, 0.0])], float(thick[n]) * 0.3, colour * 0.72)
        ways = np.gradient(points[:, :2], axis=0)
        ways /= np.maximum(np.linalg.norm(ways, axis=1, keepdims=True), 1e-9)
        sides = np.stack([-ways[:, 1], ways[:, 0]], axis=1)
        for far in np.arange(0.12, s[-1], 0.03 if leafy else 0.05):   # leaves in bunches up the cane, or bare thorns
            n = int(np.searchsorted(s, far))
            flip = rng.choice([-1.0, 1.0])
            spot = points[n, :2] + sides[n] * flip * thick[n] * 0.4
            if leafy:
                for leaf in range(3):
                    aim = np.arctan2(sides[n][1] * flip, sides[n][0] * flip) + rng.normal(0.3 * flip * -1.0, 0.7)
                    size = rng.uniform(0.022, 0.04)
                    here = float(np.clip(lit + rng.normal(0.1, 0.18), 0.0, 1.0))
                    colour = _tone(OCOTILLO_LEAF, here) * (1.0 - back) + SKY * 0.55 * back
                    plant.disc(float(z[n]) + 2e-4, spot + np.array([np.cos(aim), np.sin(aim)]) * size * 0.8, size * 0.5, colour, sides=6, squash=0.55, turn=-aim + np.pi / 2)
            else:
                aim = np.arctan2(sides[n][1] * flip, sides[n][0] * flip) + rng.normal(0.0, 0.3)
                plant.line(float(z[n]) + 2e-4, [spot, spot + np.array([np.cos(aim), np.sin(aim)]) * rng.uniform(0.015, 0.03)], 0.005, _tone(CANE, lit * 0.8))
        if rng.uniform() < shape["flame"] and long > high * 0.5:   # the flame: a tapering bunch of red tubes at the tip
            tip, way = points[-1, :2], ways[-1]
            reach = rng.uniform(0.16, 0.3)
            for f in range(int(reach * 260)):
                t = rng.uniform(0.0, 1.0) ** 0.8
                spot = tip + way * reach * t
                aim = np.arctan2(way[1], way[0]) + rng.normal(0.0, 0.75) * (1.0 - 0.6 * t)
                size = rng.uniform(0.018, 0.03)
                colour = np.array([(224, 52, 30), (240, 84, 36), (196, 36, 30), (250, 120, 50)][int(rng.integers(0, 4))], np.float64) * (0.72 + 0.34 * lit) * (1.0 - back)
                plant.line(float(z[-1]) + 3e-4 + 1e-5 * f, [spot, spot + np.array([np.cos(aim), np.sin(aim)]) * size], 0.011 * (1.0 - 0.5 * t), colour)
    return plant


# ---- yuccas ----

JOSHUA_BARK = {"colours": [(52, 44, 38), (104, 92, 78), (156, 142, 122)], "vary": 0.06}
JOSHUA_LEAF = [(28, 44, 34), (72, 100, 68), (142, 162, 104)]
THATCH = [(62, 52, 40), (126, 110, 86), (186, 168, 134)]
SOAPTREE_LEAF = [(50, 70, 46), (112, 138, 90), (186, 202, 146)]
SOAPTREE_THATCH = [(78, 66, 48), (150, 132, 98), (206, 190, 150)]


def _basis(way):
    """Two directions square to `way` and to each other."""
    first = np.cross(way, UP if abs(way[1]) < 0.95 else np.array([1.0, 0.0, 0.0]))
    first /= np.linalg.norm(first)
    return first, np.cross(way, first)


def _head(plant, rng, at, way, count, long, wide, colours, spread=1.9, deep=0.3, dead=None, dry=0.06):
    """A yucca's head: stiff dagger leaves bursting from the end of a limb, the youngest standing along it
    and the oldest laid back down it. `deep` is how far down the limb the head reaches; `dead` are the
    colours of the spent leaves at its lower edge."""
    first, second = _basis(way)
    for k in range(count):
        u = rng.uniform(0.0, 1.0)
        tip_over = spread * (0.08 + 0.92 * u ** 0.85)
        around = rng.uniform(0.0, 6.28)
        aim = way * np.cos(tip_over) + (first * np.cos(around) + second * np.sin(around)) * np.sin(tip_over)
        foot = at - way * deep * u + (first * np.cos(around) + second * np.sin(around)) * 0.03
        seen = np.hypot(aim[0], aim[1])
        lean = np.arctan2(aim[0], aim[1])
        lit = float(np.clip(0.3 + 0.55 * max(aim @ SUN, 0.0) + 0.22 * aim[2] + 0.12 * aim[1] + rng.normal(0.0, 0.08), 0.0, 1.0))
        tones = colours
        if dead is not None and (u > 0.86 or rng.uniform() < dry):
            tones = dead
        low, high = _tone(tones, lit * 0.45), _tone(tones, 0.3 + lit * 0.7) * rng.normal(1.0, 0.05)
        back = float(np.clip(-aim[2], 0.0, 1.0)) * 0.18
        low, high = low * (1.0 - back) + SKY * 0.5 * back, high * (1.0 - back) + SKY * 0.5 * back
        tufts.blade(plant, float(foot[2] + aim[2] * long * 0.5), foot[:2], lean, long * rng.uniform(0.75, 1.1) * max(seen, 0.3), 0.0, wide * (0.6 + 0.4 * seen), low, high, pieces=2)


def _thatch(stems: Stems, stem, start: float, end: float, colours, long: float, dense: float) -> None:
    """The dead leaves a yucca keeps: turned down along the limb between `start` and `end` (metres along
    it), overlapping like a grass skirt."""
    plant, rng = stems.plant, stems.rng
    s = stem["s"]
    end = min(end, s[-1])
    if end <= start:
        return
    count = int((end - start) * dense * float(np.mean(stem["r"])) * 620)
    for k in range(count):
        n = int(np.clip(np.searchsorted(s, rng.uniform(start, end)), 0, len(s) - 1))
        angle = rng.uniform(-1.75, 1.75)
        place, z, out = stems.on(stem, n, angle, 1.02)
        aim = -stem["way"][n] * 0.9 + out * rng.uniform(0.25, 0.7) - UP * 0.45
        aim /= np.linalg.norm(aim)
        lit = _light(out) * rng.uniform(0.75, 1.1)
        reach = long * rng.uniform(0.6, 1.1)
        tip = place + aim[:2] * reach
        tip[1] = max(tip[1], 0.0)
        plant.line(z + 0.004 + 0.002 * rng.uniform(), [place, tip], 0.012 + 0.012 * rng.uniform(), _tone(colours, lit) * rng.normal(1.0, 0.07))


def _bark_plates(stems: Stems, stem, upto: float, dark, pale) -> None:
    """The checked bark of an old yucca trunk, where the thatch has gone: small plates between dark cracks."""
    plant, rng = stems.plant, stems.rng
    s = stem["s"]
    for k in range(int(min(upto, s[-1]) * float(np.mean(stem["r"])) * 900)):
        n = int(np.clip(np.searchsorted(s, rng.uniform(0.0, min(upto, s[-1]))), 1, len(s) - 2))
        angle = rng.uniform(-1.35, 1.35)
        place, z, out = stems.on(stem, n, angle, 1.01)
        lit = _light(out)
        along = stem["way"][n][:2] * rng.uniform(0.03, 0.07)
        colour = np.asarray(dark if rng.uniform() < 0.6 else pale, np.float64) * (0.6 + 0.6 * lit)
        plant.line(z + 0.003, [place - along, place + along], 0.012, colour)


def _panicle(plant, rng, foot, way, z, long, wide, colours, stalk, fresh=True):
    """A flower stalk standing out of a yucca's head: bare below, and above a plume of cream bells on short
    side stems (or, when it is spent, the dry brown stems alone)."""
    side = np.array([-way[1], way[0]])
    top = foot + way * long
    plant.line(z, [foot, top], 0.03, np.asarray(stalk) * 0.9)
    plant.line(z + 1e-4, [foot + side * 0.006 * -np.sign(side[0] or 1.0), top], 0.012, np.minimum(np.asarray(stalk) * 1.25, 255.0))
    low = 0.4
    for k in range(int(long * (110 if fresh else 26))):
        t = rng.uniform(low, 1.0)
        fat = np.sin(np.pi * ((t - low) / (1.0 - low)) ** 0.75) ** 0.8 * wide
        out = rng.uniform(-1.0, 1.0)
        spot = foot + way * long * t
        end = spot + side * out * fat + way * abs(out) * fat * 0.5
        depth = rng.uniform(-1.0, 1.0)
        lit = float(np.clip(0.62 - 0.22 * out * np.sign(side[0] or 1.0) * -1.0 + 0.2 * depth + rng.normal(0.0, 0.08), 0.0, 1.0))
        plant.line(z + 2e-4 + depth * 1e-3, [spot, end], 0.007, np.asarray(stalk) * (0.7 + 0.3 * lit))
        if fresh:
            for bell in range(3):
                where = spot + (end - spot) * rng.uniform(0.3, 1.0) + rng.normal(0.0, 0.012, 2)
                plant.disc(z + 3e-4 + depth * 1e-3 + 1e-5 * bell, where + np.array([0.0, -0.016]), 0.019, _tone(colours, lit) * rng.normal(1.0, 0.03), sides=7, squash=1.5)
        else:
            plant.disc(z + 3e-4, end, 0.012, np.asarray(stalk) * 0.7, sides=6, squash=1.6)


JOSHUAS = [
    {"high": 8.6, "forks": 5, "trunk": 2.6, "thick": 0.36, "spread": 1.0},
    {"high": 5.6, "forks": 3, "trunk": 2.2, "thick": 0.26, "spread": 0.8, "bloom": 0.4},
    {"high": 7.4, "forks": 4, "trunk": 3.0, "thick": 0.32, "spread": 1.15, "lean": 0.14},
    {"high": 2.8, "forks": 0, "trunk": 2.8, "thick": 0.12},
]


def joshua_tree(rng: np.random.Generator, spec: dict) -> Plant:
    """One Joshua tree (Yucca brevifolia). Young, it is one unbranched spike, leaves to the ground. Each
    time a head flowers the limb forks, so an old tree is a thick checked trunk under crooked arms, every arm
    shaggy with turned-down dead leaves and ending in a ball of short dark daggers."""
    shape = spec["shapes"][spec.get("number", 0) % len(spec["shapes"])]
    plant = Plant()
    stems = Stems(plant, rng)
    high = shape["high"] * rng.uniform(0.94, 1.06)
    forks = shape["forks"]
    each = (high - shape["trunk"] - 0.4) / max(forks, 1) * 1.25   # the run of a limb between forks
    heads, limbs = [], []

    def limb(start, turn, pitch, thick, left, long):
        heading = _level(turn)
        bend = rng.normal(0.25, 0.3) if left < forks else 0.0
        points, s = _course(rng, start, heading, [(0.0, pitch), (long, min(pitch + bend, 1.75))], step=max(thick * 0.35, 0.03), wander=0.03 if left < forks else 0.012)
        ends = thick * (0.8 if left else 0.9)
        radii = thick + (ends - thick) * s / s[-1]
        if left == forks and forks:   # the trunk spreads where it meets the ground
            radii = radii * (1.0 + 0.3 * (1.0 - _ramp(s, 0.0, 0.7)) ** 2)
        stem = stems.add(points, s, radii, spec["bark"], ribs=0)
        limbs.append((stem, left))
        end, way = points[-1], stem["way"][-1]
        if left <= 0 or (left < forks - 1 and rng.uniform() < 0.14):
            heads.append((end, way, stem))
            return
        count = 2 if rng.uniform() < 0.8 else 3
        first = rng.uniform(0.0, 6.28)
        for k in range(count):
            around = first + k * 6.28 / count + rng.normal(0.0, 0.4)
            lift = float(np.clip(rng.normal(0.85, 0.3) / shape.get("spread", 1.0), 0.25, 1.4))
            limb(end - way * thick * 0.5, around, lift, thick * rng.uniform(0.72, 0.82), left - 1, each * rng.uniform(0.6, 1.25))

    lean = shape.get("lean", 0.0)
    limb(np.array([0.0, -0.03, 0.0]), 0.0 if lean >= 0.0 else np.pi, np.pi / 2 - abs(lean), shape["thick"], forks, shape["trunk"] * rng.uniform(0.9, 1.1))
    for stem, left in limbs:
        if forks == 0:
            continue
        if left >= forks - 1:   # the trunk and the oldest limbs have shed their thatch and show bark
            stem["marks"].append(lambda stem=stem: _bark_plates(stems, stem, 99.0, (40, 32, 28), (150, 136, 116)))
    stems.paint()
    for stem, left in limbs:
        long = stem["s"][-1]
        if forks == 0:
            _thatch(stems, stem, 0.0, long * 0.5, THATCH, 0.3, 1.6)
        elif left == 0:
            _thatch(stems, stem, 0.0, long, THATCH, 0.28, 1.3)
        elif left < forks - 1:
            _thatch(stems, stem, long * rng.uniform(0.0, 0.5), long, THATCH, 0.24, 0.8)
    for end, way, stem in heads:
        if forks:
            _head(plant, rng, end, way, 150, 0.3, 0.03, spec["leaf"], spread=2.0, deep=0.45, dead=THATCH)
        else:   # a young one is green daggers for most of its length
            _head(plant, rng, end, way, 620, 0.36, 0.032, spec["leaf"], spread=1.75, deep=stem["s"][-1] * 0.66, dead=THATCH, dry=0.03)
        if shape.get("bloom") and rng.uniform() < shape["bloom"]:   # a tight cream cluster sitting in the head
            for k in range(150):
                t = rng.uniform(0.0, 1.0)
                spot = end[:2] + way[:2] * (0.08 + 0.4 * t) + rng.normal(0.0, 0.085 * np.sin(np.pi * (0.15 + 0.8 * t)), 2)
                plant.disc(float(end[2]) + 0.2 + 1e-4 * k, spot, 0.019, np.array((232, 230, 196)) * rng.uniform(0.74, 1.05), sides=7, squash=1.4)
    return plant


SOAPTREES = [
    {"high": 2.6, "heads": 1, "stalk": 1.9, "fresh": 1},
    {"high": 1.3, "heads": 1, "stalk": 0.0},
    {"high": 3.8, "heads": 2, "stalk": 1.7, "fresh": 1, "lean": 0.08},
    {"high": 3.0, "heads": 3, "stalk": 1.5, "fresh": 0, "lean": -0.1},
]


def soaptree_yucca(rng: np.random.Generator, spec: dict) -> Plant:
    """One soaptree yucca (Yucca elata): a round burst of very narrow pale leaves on a trunk skirted to the
    ground in straw-coloured dead ones, sometimes forked into two or three heads; from a head a tall stalk
    with a plume of cream bells, which stands on, brown and bare, long after."""
    shape = spec["shapes"][spec.get("number", 0) % len(spec["shapes"])]
    plant = Plant()
    stems = Stems(plant, rng)
    high = shape["high"] * rng.uniform(0.92, 1.08)
    lean = shape.get("lean", 0.0) + rng.normal(0.0, 0.03)
    thick = 0.09 + 0.012 * high
    heads = []
    trunk_long = high * (1.0 if shape["heads"] == 1 else rng.uniform(0.5, 0.65))
    points, s = _course(rng, (0.0, -0.03, 0.0), _level(0.0 if lean >= 0 else np.pi), [(0.0, np.pi / 2 - abs(lean)), (trunk_long, np.pi / 2 - abs(lean) * 0.5)], step=0.04, wander=0.02)
    trunk = stems.add(points, s, np.full(len(s), thick), JOSHUA_BARK, ribs=0)
    limbs = [trunk]
    if shape["heads"] == 1:
        heads.append((points[-1], trunk["way"][-1]))
    else:
        first = rng.uniform(0.0, 6.28)
        for k in range(shape["heads"]):
            around = first + k * 6.28 / shape["heads"] + rng.normal(0.0, 0.3)
            arm, arm_s = _course(rng, points[-1] - trunk["way"][-1] * 0.05, _level(around), [(0.0, rng.uniform(0.6, 1.0)), ((high - trunk_long) * rng.uniform(0.7, 1.25), 1.45)], step=0.04, wander=0.02)
            stem = stems.add(arm, arm_s, np.full(len(arm_s), thick * 0.85), JOSHUA_BARK, ribs=0)
            limbs.append(stem)
            heads.append((arm[-1], stem["way"][-1]))
    stems.paint()
    for stem in limbs:
        _thatch(stems, stem, 0.0, 99.0, SOAPTREE_THATCH, 0.42, 2.4)
    for n, (end, way) in enumerate(heads):
        _head(plant, rng, end, way, 300, 0.62 + 0.03 * high, 0.016, SOAPTREE_LEAF, spread=2.25, deep=0.35, dead=SOAPTREE_THATCH, dry=0.1)
        if shape["stalk"] and (n == 0 or rng.uniform() < 0.5):
            aim = way[:2] + np.array([rng.normal(0.0, 0.08), 0.6])
            aim /= np.hypot(*aim)
            _panicle(plant, rng, end[:2] + way[:2] * 0.1, aim, float(end[2]) + 0.05, shape["stalk"] * rng.uniform(0.85, 1.15), 0.3, [(170, 164, 130), (232, 226, 196), (255, 252, 236)],
                     (150, 150, 100) if shape.get("fresh") else (120, 96, 70), fresh=bool(shape.get("fresh")))
    return plant


# ---- agave ----

AGAVE_LEAF = [(66, 88, 88), (128, 154, 150), (198, 214, 202)]
AGAVE_DEAD = [(84, 70, 52), (150, 130, 98), (198, 180, 144)]
AGAVES = [
    {"across": 1.7, "blades": 38},
    {"across": 1.1, "blades": 26, "pups": 3},
    {"across": 2.0, "blades": 46, "mast": 6.5, "bloom": 1},
    {"across": 1.4, "blades": 32, "open": 1.2},
    {"across": 1.8, "blades": 36, "mast": 5.4, "bloom": 0, "dying": 1},
]


def _agave_blade(plant, rng, foot, first, last, long, wide, colours, sag=0.0):
    """One thick agave blade: it leaves `foot` along `first` and has turned to `last` by its tip, broad a
    third of the way out, guttered down its middle, toothed along both edges and ending in a dark spine."""
    pieces = 7
    t = np.linspace(0.0, 1.0, pieces + 1)
    ways = first[None, :] * (1.0 - t)[:, None] + last[None, :] * t[:, None] - UP[None, :] * (sag * t ** 2)[:, None]
    ways /= np.linalg.norm(ways, axis=1, keepdims=True)
    spine = foot + np.concatenate([[[0.0, 0.0, 0.0]], np.cumsum(ways[:-1] * (long / pieces), axis=0)])
    half = wide * 0.5 * (0.78 + 0.22 * np.sin(np.pi * np.clip(t / 0.36, 0.0, 1.0) * 0.5)) * (1.0 - t ** 2.2) ** 0.95
    mid = ways[pieces // 2]
    level = np.cross(mid, UP)
    level = level / np.linalg.norm(level) if np.linalg.norm(level) > 1e-3 else np.array([1.0, 0.0, 0.0])
    upper = np.cross(level, mid)
    if upper[1] < 0.0:
        upper = -upper
    faces_eye = upper[2] > 0.0   # we look onto its guttered upper face, or under it at its keel
    lit = _light(upper if faces_eye else -upper) * (1.0 if faces_eye else 0.8)
    flat = ways[:, :2] / np.maximum(np.linalg.norm(ways[:, :2], axis=1, keepdims=True), 1e-6)
    side = np.stack([-flat[:, 1], flat[:, 0]], axis=1)
    shows = np.hypot(abs(level[:2] @ side[pieces // 2]), 0.5)   # edge on, a blade still shows its thickness
    left = spine[:, :2] + side * (half * shows)[:, None]
    right = spine[:, :2] - side * (half * shows)[:, None]
    z = float(spine[pieces // 2, 2])
    fade = 1.0 + rng.normal(0.0, 0.04)
    for n in range(pieces):
        tone = lit * (0.72 + 0.28 * t[n])   # darker down in the heart of the rosette
        a = _tone(colours, min(tone + 0.07, 1.0)) * fade
        b = _tone(colours, max(tone - 0.09, 0.0)) * fade
        if side[n, 0] > 0.0:
            a, b = b, a
        plant.polygon(z, [left[n], left[n + 1], spine[n + 1, :2], spine[n, :2]], a)
        plant.polygon(z, [right[n], right[n + 1], spine[n + 1, :2], spine[n, :2]], b)
    if shows > 0.45:
        plant.line(z + 1e-4, spine[1:-1, :2], 0.008, _tone(colours, lit * 0.5) if faces_eye else _tone(colours, min(lit + 0.25, 1.0)))
    tooth = np.array((70, 50, 40))
    for edge in (left, right):
        for n in range(1, pieces):
            plant.disc(z + 2e-4, edge[n], 0.004 + 0.001 * long, tooth, sides=4)
    plant.line(z + 2e-4, [spine[-1, :2] - flat[-1] * 0.03, spine[-1, :2] + flat[-1] * 0.012], 0.008, (70, 48, 38))


def _rosette(plant, rng, at, across, blades, colours, open_to=1.0, sag=0.0, upright=0.0):
    long = across * 0.5 * 1.06
    for k in range(blades):
        u = (k + 0.5) / blades
        turn = k * 2.39996 + rng.normal(0.0, 0.15)
        tip_over = (0.1 + 1.32 * u ** 0.8) * open_to * (1.0 - upright) + rng.normal(0.0, 0.05)
        heading = _level(turn)
        first = UP * np.cos(tip_over * 0.55) + heading * np.sin(tip_over * 0.55)
        last = UP * np.cos(min(tip_over * 1.12, 1.9)) + heading * np.sin(min(tip_over * 1.12, 1.9))
        size = long * (0.6 + 0.4 * u ** 0.5) * rng.uniform(0.9, 1.06)
        foot = np.asarray(at, np.float64) + heading * 0.05 * across * u + UP * 0.1 * across * (1.0 - u)
        _agave_blade(plant, rng, foot, first, last, size, size * rng.uniform(0.2, 0.25), colours, sag=sag * u)


def agave(rng: np.random.Generator, spec: dict) -> Plant:
    """One agave (century plant, Agave americana, parryi and their kin): a great rosette of thick grey-blue
    blades, the inner ones a closed spike, the outer ones laid down. Once in its life it sends up a mast
    like a giant asparagus that branches into level arms, each holding up a plate of yellow flowers; then
    the rosette yellows and dies under the standing dry mast."""
    shape = spec["shapes"][spec.get("number", 0) % len(spec["shapes"])]
    plant = Plant()
    across = shape["across"] * rng.uniform(0.92, 1.08)
    dying = shape.get("dying")
    if shape.get("mast"):
        stems = Stems(plant, rng)
        high = shape["mast"] * rng.uniform(0.94, 1.06)
        lean = rng.normal(0.0, 0.03)
        points, s = _course(rng, (0.0, across * 0.12, 0.0), _level(0.0), [(0.0, np.pi / 2 - lean), (high, np.pi / 2 - lean * 2.0)], step=0.05, wander=0.006)
        skin = {"colours": [(72, 62, 50), (136, 122, 100), (186, 172, 146)] if dying else [(62, 78, 56), (122, 144, 100), (184, 198, 146)], "vary": 0.04}
        thick = 0.075 * (1.0 - 0.72 * s / s[-1])
        mast = stems.add(points, s, thick, skin, ribs=0)
        stems.paint()
        for far in np.arange(across * 0.5, high * 0.52, 0.16):   # the bracts up the bare part of the mast
            n = int(np.searchsorted(s, far))
            place, z, out = stems.on(mast, n, rng.uniform(-1.3, 1.3))
            plant.polygon(z + 0.004, [place + np.array([-0.022, 0.0]), place + np.array([0.022, 0.0]), place + np.array([0.0, 0.11])], _tone(skin["colours"], 0.25 + 0.4 * _light(out)))
        arms = int(rng.integers(15, 22))
        for k in range(arms):
            u = k / (arms - 1)
            n = int(np.searchsorted(s, high * (0.56 + 0.42 * u)))
            turn = k * 2.39996
            heading = _level(turn)
            reach = (0.3 + 0.75 * np.sin(np.pi * (0.12 + 0.8 * u)) ** 0.9) * across * 0.42 * rng.uniform(0.85, 1.1)
            arm = np.array([points[n], points[n] + heading * reach * 0.6 + UP * reach * 0.12, points[n] + heading * reach + UP * reach * 0.42])
            z = float(arm[-1, 2])
            lit = float(np.clip(0.55 + 0.3 * heading[2] - 0.2 * heading[0], 0.0, 1.0))
            plant.line(z, arm[:, :2], 0.022, _tone(skin["colours"], lit * 0.8))
            plate = reach * 0.34 + 0.06
            top = arm[-1, :2]
            for f in range(int(plate * 260)):   # the plate of flowers: upright tubes packed side by side
                x = rng.uniform(-1.0, 1.0)
                spot = top + np.array([x * plate, rng.uniform(-0.02, 0.03) + (1.0 - x * x) * 0.03])
                here = float(np.clip(lit + 0.25 - 0.3 * x + rng.normal(0.0, 0.1), 0.0, 1.0))
                if dying:
                    colour = _tone([(60, 48, 38), (112, 94, 72), (160, 140, 110)], here)
                    plant.line(z + 1e-4 * f, [spot, spot + np.array([rng.normal(0.0, 0.01), 0.05])], 0.014, colour)
                else:
                    colour = _tone([(120, 116, 40), (204, 190, 60), (250, 236, 110)], here)
                    plant.line(z + 1e-4 * f, [spot - np.array([0.0, 0.03]), spot], 0.012, np.array((120, 140, 76)) * (0.7 + 0.3 * here))
                    plant.line(z + 1e-4 * f + 5e-5, [spot, spot + np.array([rng.normal(0.0, 0.012), 0.06])], 0.016, colour)
    colours = AGAVE_DEAD if dying else spec["leaf"]
    _rosette(plant, rng, (0.0, 0.0, 0.0), across, shape["blades"], colours, open_to=shape.get("open", 1.0) * (1.2 if dying else 1.0), sag=0.9 if dying else 0.12)
    for k in range(shape.get("pups", 0)):   # offsets at its foot
        turn = rng.uniform(0.0, 6.28)
        where = _level(turn) * across * rng.uniform(0.5, 0.7) * np.array([1.0, 0.0, 0.4])
        _rosette(plant, rng, where, across * rng.uniform(0.25, 0.4), 14, colours, open_to=0.85)
    return plant


# ---- boojum ----

BOOJUM_BARK = {"colours": [(96, 96, 78), (170, 168, 140), (226, 222, 196)], "vary": 0.012}
BOOJUM_TWIG = [(70, 62, 50), (126, 114, 92), (178, 166, 138)]
BOOJUMS = [
    {"high": 11.0, "top": "straight", "leafy": 1},
    {"high": 14.0, "top": "forked", "leafy": 0, "bloom": 1},
    {"high": 9.0, "top": "bowed", "leafy": 1},
]


def boojum(rng: np.random.Generator, spec: dict) -> Plant:
    """One boojum (cirio, Fouquieria columnaris): a pale trunk like a carrot stood on its root, thick as a
    barrel at the ground and running to a whip, bristling all the way up with pencil twigs that stand
    straight out; the top may fork into two or three whips, or bow right over."""
    shape = spec["shapes"][spec.get("number", 0) % len(spec["shapes"])]
    plant = Plant()
    stems = Stems(plant, rng)
    high = shape["high"] * rng.uniform(0.94, 1.06)
    thick = 0.2 + 0.014 * high
    lean = rng.normal(0.0, 0.03)
    side = rng.choice([0.0, np.pi])
    whips = []
    if shape["top"] == "bowed":
        pitches = [(0.0, np.pi / 2 - lean), (high * 0.72, np.pi / 2 - 0.08), (high * 0.2, 0.75), (high * 0.2, -0.5), (high * 0.14, -1.2)]
    else:
        pitches = [(0.0, np.pi / 2 - lean), (high, np.pi / 2 + lean)]
    points, s = _course(rng, (0.0, -0.03, 0.0), _level(side), pitches, step=0.05, wander=0.02)
    fine = 0.035 if shape["top"] == "forked" else 0.016
    taper = (1.0 - s / s[-1]) ** 0.8 * (1.0 - 0.12 * _ramp(s / s[-1], 0.3, 0.9))
    radii = fine + (thick - fine) * taper * (0.86 + 0.14 * _ramp(s, 0.0, high * 0.12))
    trunk = stems.add(points, s, radii, spec["bark"], ribs=0)
    whips.append(trunk)
    if shape["top"] == "forked":
        for k in range(int(rng.integers(2, 4))):
            around = rng.uniform(0.0, 6.28)
            n = int(np.searchsorted(s, s[-1] * rng.uniform(0.72, 0.86)))
            long = (s[-1] - s[n]) * rng.uniform(0.8, 1.5)
            arm, arm_s = _course(rng, points[n], _level(around), [(0.0, rng.uniform(0.7, 1.1)), (long * 0.4, 1.4), (long * 0.6, np.pi / 2 + rng.normal(0.0, 0.15))], step=0.05, wander=0.04)
            whips.append(stems.add(arm, arm_s, 0.012 + (radii[n] * 0.7 - 0.012) * (1.0 - arm_s / arm_s[-1]), spec["bark"], ribs=0))
    stems.paint()
    for whip in whips:
        ws = whip["s"]
        for far in np.arange(0.25, ws[-1], 0.022):   # twigs all the way up, a few to every hand's breadth
            n = int(np.clip(np.searchsorted(ws, far), 0, len(ws) - 1))
            angle = rng.uniform(-np.pi, np.pi)
            place, z, out = stems.on(whip, n, angle)
            aim = out + whip["way"][n] * rng.uniform(0.0, 0.45) + rng.normal(0.0, 0.12, 3)
            aim /= np.linalg.norm(aim)
            reach = (0.16 + 0.34 * (whip["r"][n] / thick) ** 0.5) * rng.uniform(0.5, 1.15)
            lit = float(np.clip(_light(aim) + rng.normal(0.0, 0.08), 0.0, 1.0))
            end = place + aim[:2] * reach
            depth = z + aim[2] * reach * 0.5 + (0.004 if aim[2] > 0 else -0.004)
            plant.line(depth, [place, end], 0.011, _tone(BOOJUM_TWIG, lit))
            if shape.get("leafy"):
                for leaf in range(int(reach * 26)):
                    spot = place + (end - place) * rng.uniform(0.15, 1.0) + rng.normal(0.0, 0.012, 2)
                    plant.disc(depth + 1e-4, spot, 0.016, _tone([(46, 70, 34), (100, 136, 62), (166, 190, 96)], float(np.clip(lit + rng.normal(0.1, 0.15), 0.0, 1.0))), sides=5, squash=0.7, turn=rng.uniform(0.0, 3.14))
        if shape.get("bloom"):   # a tuft of cream-yellow flowers at the very tip
            tip, way = whip["at"][-1], whip["way"][-1]
            for k in range(70):
                t = rng.uniform(0.0, 1.0)
                spot = tip[:2] + way[:2] * (t * 0.5 - 0.1) + rng.normal(0.0, 0.05 * (1.0 - 0.6 * t), 2)
                plant.disc(float(tip[2]) + 0.01 + 1e-4 * k, spot, 0.022, np.array((240, 226, 150)) * rng.uniform(0.8, 1.05), sides=6, squash=1.3)
    return plant


# ---- shrubs: grown by wood.py, with flowers and seed heads set on them here ----

def shrub(rng: np.random.Generator, spec: dict) -> Plant:
    """One shrub: spec["each"] holds a wood.py settings for each picture in turn (so a kind's pictures can be
    young and old, in flower and out), and each may carry "flowers" for what stands on or over its leaves."""
    own = spec["each"][spec.get("number", 0) % len(spec["each"])]
    plant = Plant()
    height = own["height"] * rng.uniform(0.94, 1.06)
    nodes, parents = wood._skeleton(rng, own, height)
    radii, carried = wood._thickness(nodes, parents, own, height)
    leaves = wood._leaves(rng, nodes, parents, radii, carried, own, height)
    shade = wood._Shade(leaves["at"], own.get("dense", 1.0)) if len(leaves["at"]) else None
    wood._paint_wood(plant, rng, nodes, parents, radii, own, height, shade, np.zeros(3))
    if shade is not None:
        wood._paint_leaves(plant, rng, leaves, own, shade, np.zeros(3), height)
        for flowers in own.get("flowers", ()):
            _flowers(plant, rng, leaves["at"], shade, flowers, height)
    return plant


def _flowers(plant, rng, places, shade, flowers, height):
    """Flowers on a shrub. kind "tuft": bunches of small flowers on the sunlit twig ends; "daisy": single
    daisies held above the leaves on bare forking stalks; "wand": thin upright seed stalks standing out of
    the top; "dot": single small flowers or seed balls among the leaves."""
    lit = shade.light(places) * (0.4 + 0.6 * shade.facing(places))
    lit = np.clip(lit / max(np.percentile(lit, 97), 1e-6), 0.0, 1.0)
    kind = flowers["kind"]
    colour = np.asarray(flowers["colour"], np.float64)
    size = flowers["size"]
    top = places[:, 1].max()
    if kind in ("daisy", "wand"):
        weight = np.clip((places[:, 1] / top - 0.45) / 0.55, 0.0, 1.0) ** 1.5 + 1e-6
    else:
        weight = lit ** flowers.get("sun", 2.0) + 1e-6
    count = int(flowers["count"])
    chosen = rng.choice(len(places), size=count, p=weight / weight.sum())
    for n in chosen:
        at, here = places[n], float(lit[n])
        z = float(at[2])
        tone = colour * (0.62 + 0.42 * here) * rng.normal(1.0, 0.05)
        if kind == "dot":
            plant.disc(z + 0.02, at[:2], size * rng.uniform(0.7, 1.2), tone, sides=6)
        elif kind == "tuft":
            reach = flowers.get("long", size * 2.0)
            aim = rng.normal(0.0, 0.35)
            way = np.array([np.sin(aim), np.cos(aim)])
            for k in range(flowers.get("each", 6)):
                t = rng.uniform(0.0, 1.0)
                spot = at[:2] + way * reach * t + rng.normal(0.0, size * (1.0 - 0.5 * t), 2)
                plant.disc(z + 0.02 + 1e-4 * k, spot, size * rng.uniform(0.6, 1.1), tone * rng.uniform(0.86, 1.1), sides=6, squash=rng.uniform(0.7, 1.0))
        elif kind == "wand":
            reach = flowers["long"] * rng.uniform(0.5, 1.15)
            aim = rng.normal(0.0, 0.22)
            end = at[:2] + np.array([np.sin(aim), np.cos(aim)]) * reach
            plant.line(z + 0.02, [at[:2], end], size * 0.45, tone * 0.85)
            for k in range(int(reach / size * 0.8)):
                spot = at[:2] + (end - at[:2]) * rng.uniform(0.3, 1.0) + rng.normal(0.0, size * 0.5, 2)
                plant.disc(z + 0.021, spot, size * 0.55, tone * rng.uniform(0.85, 1.1), sides=5)
        else:   # daisy
            stalk = np.asarray(flowers["stalk"], np.float64) * (0.7 + 0.35 * here)
            reach = flowers["long"] * rng.uniform(0.6, 1.2)
            aim = rng.normal(0.0, 0.3) + 0.35 * at[0] / max(top, 1e-6)
            fork = at[:2] + np.array([np.sin(aim), np.cos(aim)]) * reach * 0.6
            plant.line(z + 0.02, [at[:2], fork], 0.007, stalk)
            for k in range(int(rng.integers(1, 4))):
                out = aim + rng.normal(0.0, 0.5)
                end = fork + np.array([np.sin(out), np.cos(out)]) * reach * rng.uniform(0.3, 0.6)
                plant.line(z + 0.02, [fork, end], 0.006, stalk)
                if flowers.get("spent"):   # the dry seed head left when the rays have fallen
                    plant.disc(z + 0.022, end, size * 0.45, tone, sides=7)
                    continue
                tilt = rng.uniform(0.45, 1.0)
                plant.disc(z + 0.022, end, size, tone, sides=11, squash=tilt, turn=out)
                plant.disc(z + 0.023, end, size * 0.38, np.asarray(flowers["eye"], np.float64) * (0.7 + 0.35 * here), sides=7, squash=tilt, turn=out)


CREOSOTE_WOOD = {"colours": [(30, 27, 25), (70, 62, 56), (120, 110, 98)], "marks": ("fleck", [(18, 16, 15), (40, 36, 32)], 1.4)}
CREOSOTE_LEAF = [(34, 46, 22), (80, 98, 42), (140, 152, 74)]
SAGE_WOOD = {"colours": [(56, 48, 42), (108, 96, 84), (160, 148, 132)], "marks": ("streak", [(40, 34, 30), (176, 164, 146), (130, 116, 100)], 1.6)}
SAGE_LEAF = [(60, 72, 66), (118, 134, 120), (180, 192, 172)]
RABBIT_WOOD = {"colours": [(84, 90, 72), (150, 158, 128), (206, 210, 180)]}
RABBIT_LEAF = [(56, 74, 54), (112, 136, 98), (176, 192, 148)]
SHAD_WOOD = {"colours": [(92, 82, 68), (154, 142, 120), (204, 194, 170)]}
SHAD_LEAF = [(84, 90, 80), (140, 146, 130), (192, 196, 178)]
GREASEWOOD_LEAF = [(48, 70, 40), (98, 128, 68), (160, 180, 110)]
BRITTLE_LEAF = [(84, 98, 88), (142, 160, 142), (204, 216, 196)]
CHAMISE_WOOD = {"colours": [(50, 34, 28), (98, 70, 56), (146, 114, 94)], "marks": ("streak", [(36, 26, 22), (160, 140, 124)], 1.4)}
CHAMISE_LEAF = [(22, 34, 20), (60, 82, 40), (124, 140, 74)]
MANZANITA_BARK = {"colours": [(64, 18, 18), (136, 44, 34), (198, 96, 68)], "marks": ("streak", [(150, 144, 136), (90, 30, 26), (176, 170, 160)], 0.35)}
MANZANITA_LEAF = [(44, 68, 48), (100, 132, 90), (168, 190, 138)]
SCRUB_OAK_LEAF = [(16, 28, 16), (46, 68, 34), (100, 122, 62)]
GAMBEL_LEAF = [(24, 46, 20), (66, 106, 42), (136, 168, 76)]
YELLOW = (242, 204, 44)
FULL = {"clumps": 26, "clump": 0.12, "points": 1700, "shell": 0.6}   # a crown with no holes in it


def _creosote(height, stems, wide=0.62, flowers=(), outline="vee", low=1.0):
    """Creosote bush (Larrea tridentata): thin dark stems fanning from the ground, leafy only at their ends."""
    spec = plants.gum(height, 0.03 + height * 0.008, CREOSOTE_WOOD, CREOSOTE_LEAF, outline, wide, 0.3, 17, 6500, trunks=stems, stems_spread=0.05, splay=0.62, lean=0.12, wave=0.05,
                      gnarl=0.16, up=0.25, flare=0.0, dense=0.55, dead=0.5, step=0.028, twig=0.004 + 0.0012 * height,
                      crown={"clump": 0.085, "shell": 0.85, "points": 800, "from": low},
                      leaf={"count": int(7000 + 3500 * height), "shape": "oval", "habit": "any", "long": 0.022, "wide": 0.012, "spread": 0.03, "odd": [(0.03, (160, 150, 84), "any")]})
    return {**spec, "flowers": list(flowers)}


def _sagebrush(height, stems, outline="dome", wide=0.66, bole=0.07, lean=0.14, dead=0.5, wands=0):
    """Big sagebrush (Artemisia tridentata): a rounded silver-grey crown, leafy nearly to the ground, on a
    short twisted trunk with grey bark that hangs in shreds; in autumn thin seed stalks stand out of the top."""
    spec = plants.bush(height, wide, SAGE_LEAF, wood=SAGE_WOOD, stems=stems, count=int(6000 + 6000 * height), shape="lance", leaf_long=0.034, outline=outline, bole=bole, girth=0.05 + 0.06 * height,
                       gnarl=0.34, wave=0.14, lean=lean, stems_spread=0.05, splay=0.5, dead=dead, dense=1.0, crown={"clumps": 20, "clump": 0.11, "points": 1400, "shell": 0.65, "from": 2.2},
                       leaf={"wide": 0.013, "spread": 0.04})
    flowers = [{"kind": "wand", "colour": (176, 172, 120), "size": 0.011, "long": 0.14 + 0.06 * height, "count": wands}] if wands else []
    return {**spec, "flowers": flowers}


def _rabbitbrush(height, stems, outline="round", wide=0.62, bloom=None, share=1.0):
    """Rubber rabbitbrush (Ericameria nauseosa): a round broom of fine pale felted stems with thread leaves,
    capped all over with yellow in autumn, then with the buff fluff of its seed."""
    spec = plants.bush(height, wide, RABBIT_LEAF, wood=RABBIT_WOOD, stems=stems, count=int(8000 + 7000 * height), shape="needle", habit="up", leaf_long=0.05, outline=outline, splay=0.55, dense=0.9,
                       crown={**FULL, "from": 3.0}, leaf={"wide": 0.007, "spread": 0.035})
    flowers = [{"kind": "tuft", "colour": bloom, "size": 0.012, "long": 0.03, "each": 9, "count": int((700 + 900 * height) * share), "sun": 0.8}] if bloom else []
    return {**spec, "flowers": flowers}


def _shadscale(height, wide, leaves=SHAD_LEAF, count=1.0, dead=1.6, odd=None, needle=False):
    """Shadscale (Atriplex confertifolia) and greasewood (Sarcobatus): low, stiff, round, the twig ends bare
    and spiny; shadscale grey and scurfy with small round leaves, greasewood green with fleshy needles."""
    spec = plants.bush(height, wide, leaves, wood=SHAD_WOOD, stems=9, count=int((5000 + 5000 * height) * count), shape="needle" if needle else "oval", leaf_long=0.03 if needle else 0.016, outline="dome",
                       dead=dead, dense=1.1, crown={"clumps": 22, "clump": 0.12, "points": 1500, "shell": 0.6}, leaf={"wide": 0.007 if needle else 0.013, "spread": 0.035, "odd": odd})
    return {**spec, "flowers": []}


def _brittlebush(height, wide=0.85, leaves=BRITTLE_LEAF, count=1.0, daisies=0, spent=False, dead=0.2):
    """Brittlebush (Encelia farinosa): a low silver dome of felted leaves; its yellow daisies stand clear above
    it on bare forking stalks, which stay on, brown, when the flowers are done."""
    spec = plants.bush(height, wide, leaves, stems=7, count=int((2600 + 3000 * height) * count), leaf_long=0.055, outline="dome", dead=dead, crown={**FULL}, leaf={"wide": 0.036, "spread": 0.04})
    flowers = []
    if daisies:
        flowers = [{"kind": "daisy", "colour": (120, 100, 70) if spent else (250, 214, 40), "eye": (80, 60, 40) if spent else (214, 140, 30), "stalk": (150, 134, 100) if spent else (150, 150, 110),
                    "size": 0.026, "long": 0.26 + 0.1 * height, "count": daisies, "spent": spent}]
    return {**spec, "flowers": flowers}


def _chamise(height, stems, outline="vee", wide=0.46, bloom=None, share=1.0):
    """Chamise (Adenostoma fasciculatum): many slender upright stems from a burl, clothed in bundles of
    needle leaves a centimetre long; cream flower plumes at the stem tips in late spring, which dry rust brown."""
    spec = plants.bush(height, wide, CHAMISE_LEAF, wood=CHAMISE_WOOD, stems=stems, count=int(9000 + 5000 * height), shape="needle", habit="up", leaf_long=0.04, outline=outline, splay=0.42, dense=1.3,
                       crown={"clumps": 20, "clump": 0.09, "points": 1400, "shell": 0.7}, leaf={"wide": 0.01, "spread": 0.028}, up=0.3)
    flowers = [{"kind": "tuft", "colour": bloom, "size": 0.016, "long": 0.1, "each": 12, "count": int((120 + 110 * height) * share), "sun": 1.5}] if bloom else []
    return {**spec, "flowers": flowers}


def _manzanita(height, stems, outline="umbrella", wide=0.56, lean=0.15, flowers=()):
    """Manzanita (Arctostaphylos): smooth mahogany stems, bare and twisting below a crown of stiff leaves."""
    spec = plants.gum(height, 0.06 + height * 0.035, MANZANITA_BARK, MANZANITA_LEAF, outline, wide, 0.3, 16, 8000, trunks=stems, stems_spread=0.05, splay=0.5, lean=lean, wave=0.14,
                      gnarl=0.36, up=0.1, flare=0.1, dense=1.15, dead=0.5, step=0.024, pipe=2.15,
                      crown={"clump": 0.085, "shell": 0.7, "points": 1300},
                      leaf={"count": int(5000 + 4500 * height), "shape": "oval", "habit": "up", "long": 0.04, "wide": 0.027, "spread": 0.04, "odd": [(0.02, (176, 150, 96), "any")]})
    return {**spec, "flowers": list(flowers)}


def _scrub_oak(height, wide, stems, leaves=SCRUB_OAK_LEAF, outline="dome", leaf=0.035, bole=0.04, new=None):
    """Scrub oak (Quercus berberidifolia and its kin; Gambel oak where the leaf is larger and brighter): a
    dense rounded thicket of small hard dark leaves on many grey stems, leafy to the ground."""
    spec = plants.bush(height, wide, leaves, wood=plants.ROUGH_GREY, stems=stems, count=int(9000 + 6000 * height), leaf_long=leaf, outline=outline, dense=1.5, dead=0.12, girth=0.03 + 0.03 * height, bole=bole,
                       crown={**FULL, "clumps": 32, "from": 2.0 if bole == 0.04 else 1.2}, leaf={"wide": leaf * 0.62, "spread": 0.04, "odd": [new or (0.03, (150, 128, 70), "any")]})
    return {**spec, "flowers": []}


SHRUBS = {
    "creosote": [
        _creosote(2.0, 10, flowers=[{"kind": "dot", "colour": YELLOW, "size": 0.012, "count": 140}]),
        _creosote(1.2, 7, wide=0.6, outline="round", low=0.7),
        _creosote(2.8, 13, wide=0.55, flowers=[{"kind": "dot", "colour": (236, 232, 220), "size": 0.012, "count": 180}]),
        _creosote(1.6, 9, wide=0.6, outline="tall", low=0.8),
        _creosote(2.3, 11, wide=0.5, outline="round", low=0.75, flowers=[{"kind": "dot", "colour": YELLOW, "size": 0.012, "count": 70}, {"kind": "dot", "colour": (236, 232, 220), "size": 0.012, "count": 70}]),
    ],
    "big_sagebrush": [
        _sagebrush(1.2, 3, wands=70),
        _sagebrush(0.7, 4, wide=0.74),
        _sagebrush(1.9, 2, outline="round", wide=0.56, bole=0.14, dead=0.7, wands=110),
        _sagebrush(1.0, 3, wide=0.7),
        _sagebrush(1.5, 2, outline="round", wide=0.62, bole=0.16, lean=0.26, dead=0.9, wands=50),
    ],
    "rabbitbrush": [
        _rabbitbrush(1.0, 14, bloom=YELLOW),
        _rabbitbrush(0.6, 10, outline="dome", wide=0.7),
        _rabbitbrush(1.4, 16, wide=0.58, bloom=YELLOW, share=1.2),
        _rabbitbrush(0.9, 12, wide=0.66, bloom=(214, 196, 150), share=0.6),
        _rabbitbrush(1.2, 14, wide=0.6),
        _rabbitbrush(0.75, 11, outline="dome", wide=0.68, bloom=YELLOW),
    ],
    "shadscale": [
        _shadscale(0.5, 0.8),
        _shadscale(0.35, 0.95),
        _shadscale(0.95, 0.62, leaves=GREASEWOOD_LEAF, dead=1.2, needle=True),
        _shadscale(0.6, 0.78, count=0.3, dead=2.6, odd=[(0.25, (190, 150, 124), "any")]),
        _shadscale(0.75, 0.7, odd=[(0.12, (196, 160, 136), "sun")]),
    ],
    "brittlebush": [
        _brittlebush(0.6, daisies=55),
        _brittlebush(0.45, wide=0.9),
        _brittlebush(0.9, wide=0.8, daisies=100),
        _brittlebush(0.7, wide=0.82, leaves=[(104, 108, 98), (164, 170, 156), (216, 220, 208)], count=0.6, daisies=45, spent=True, dead=1.2),
        _brittlebush(0.55, wide=0.88, daisies=22),
    ],
    "chamise": [
        _chamise(2.4, 9, bloom=(236, 228, 196)),
        _chamise(1.6, 8, wide=0.52),
        _chamise(3.3, 10, wide=0.42, bloom=(150, 84, 50), share=1.2),
        _chamise(2.0, 9, wide=0.5, outline="tall", bloom=(150, 84, 50), share=0.6),
    ],
    "manzanita": [
        _manzanita(2.6, 4),
        _manzanita(1.6, 3, outline="round", wide=0.62),
        _manzanita(3.8, 3, wide=0.5, lean=0.22),
        _manzanita(2.1, 5, wide=0.66, flowers=[{"kind": "tuft", "colour": (240, 214, 214), "size": 0.012, "each": 5, "count": 220, "sun": 1.0}]),
        _manzanita(3.0, 2, outline="round", wide=0.5, lean=0.3),
    ],
    "scrub_oak": [
        _scrub_oak(2.6, 0.78, 7),
        _scrub_oak(1.6, 0.9, 8),
        _scrub_oak(3.8, 0.6, 6, leaves=GAMBEL_LEAF, outline="round", leaf=0.07, bole=0.1, new=(0.03, (176, 140, 60), "any")),
        _scrub_oak(2.2, 0.85, 9, new=(0.06, (150, 150, 84), "sun")),
    ],
}


# ---- saw palmetto ----

PALMETTO_GREEN = [(30, 54, 28), (78, 116, 52), (154, 182, 94)]
PALMETTO_SILVER = [(52, 72, 60), (112, 140, 116), (184, 204, 172)]
PALMETTO_DEAD = [(86, 66, 44), (146, 118, 80), (190, 164, 120)]
PALMETTOS = [
    {"high": 1.4, "crowns": 4, "colours": PALMETTO_GREEN},
    {"high": 1.0, "crowns": 2, "colours": PALMETTO_GREEN},
    {"high": 1.9, "crowns": 5, "colours": PALMETTO_SILVER, "trunk": 0.45},
    {"high": 1.5, "crowns": 5, "colours": PALMETTO_GREEN, "wide": 1.5},
]


def _fan(plant, rng, hub, aim, size, colours, lit, z, ribs=20):
    """One palmetto fan: stiff folded segments spread from the end of its stalk through more than half a
    circle, joined for the inner half of their length and split beyond. `aim` is the way its middle segment
    points (in space); the fan's face is turned mostly toward the eye or away, never quite edge on."""
    face = np.array([rng.normal(0.0, 0.5), rng.normal(0.0, 0.5), 1.0])
    face -= aim * (face @ aim)
    face /= np.linalg.norm(face)
    first = np.cross(face, aim)
    reach = 1.85
    turns = (np.arange(ribs) / (ribs - 1) - 0.5) * 2.0 * reach
    ways = aim[None, :] * np.cos(turns)[:, None] + first[None, :] * np.sin(turns)[:, None] + face[None, :] * 0.12
    ways /= np.linalg.norm(ways, axis=1, keepdims=True)
    longs = size * (1.0 - 0.16 * (np.abs(turns) / reach) ** 2) * rng.uniform(0.92, 1.05, ribs)
    web = hub[:2][None, :] + ways[:, :2] * (longs * 0.5)[:, None]
    plant.polygon(z, np.concatenate([[hub[:2]], web]), _tone(colours, lit * 0.55))   # the joined heart of the fan
    for k in range(ribs):
        here = float(np.clip(lit + 0.22 * (ways[k] @ SUN) + (0.07 if k % 2 else -0.07) + rng.normal(0.0, 0.04), 0.0, 1.0))
        low, high = _tone(colours, here * 0.6), _tone(colours, 0.25 + 0.75 * here)
        seen = np.hypot(ways[k, 0], ways[k, 1])
        tufts.blade(plant, z + 1e-4 * (k + 1), hub[:2], np.arctan2(ways[k, 0], ways[k, 1]), longs[k] * max(seen, 0.2), 0.1, size * 0.105, low, high, pieces=3)


def saw_palmetto(rng: np.random.Generator, spec: dict) -> Plant:
    """One clump of saw palmetto (Serenoa repens): stiff fans the best part of a metre across on thin
    saw-edged stalks, rising in crowns from stems that creep along the ground, with the dead brown fans of
    other years hanging under them."""
    shape = spec["shapes"][spec.get("number", 0) % len(spec["shapes"])]
    plant = Plant()
    high = shape["high"] * rng.uniform(0.92, 1.08)
    half = high * shape.get("wide", 1.0) * 0.7
    count = shape["crowns"]
    for c in range(count):
        x = ((c + rng.uniform(0.2, 0.8)) / count * 2.0 - 1.0) * half
        depth = rng.uniform(-0.4, 0.4) * half
        tall = high * rng.uniform(0.7, 1.0) * (1.0 - 0.2 * abs(x) / half)
        crown = np.array([x, shape.get("trunk", 0.1) * rng.uniform(0.4, 1.0), depth])
        # the creeping stem it grows from: a scaly brown length lying on the ground behind it
        side = rng.choice([-1.0, 1.0])
        tail = crown + np.array([side * rng.uniform(0.25, 0.5), -crown[1] + 0.03, 0.0])
        for n, t in enumerate(np.linspace(0.0, 1.0, 9)):
            plant.disc(depth - 0.02 + 1e-4 * n, tail[:2] + (crown[:2] - tail[:2]) * t, 0.075 * (0.8 + 0.3 * t), _tone(PALMETTO_DEAD, 0.12 + 0.1 * (n % 2) + 0.2 * t), sides=8, squash=0.9)
        fans = int(rng.integers(5, 9))
        for f in range(fans + int(rng.integers(1, 3))):
            dead = f >= fans
            turn = rng.uniform(0.0, 6.28)
            tip_over = rng.uniform(0.1, 1.0) ** 0.8 * 1.1 if not dead else rng.uniform(1.25, 1.7)
            stalk_way = UP * np.cos(tip_over) + _level(turn) * np.sin(tip_over)
            reach = tall * rng.uniform(0.38, 0.56) * (0.8 if dead else 1.0)
            hub = crown + stalk_way * reach
            hub[1] = max(hub[1], 0.1)
            z = depth + stalk_way[2] * reach
            lit = float(np.clip(0.46 + 0.3 * stalk_way[2] - 0.14 * stalk_way[0] + 0.24 * hub[1] / high + rng.normal(0.0, 0.07), 0.0, 1.0))
            colours = PALMETTO_DEAD if dead else shape["colours"]
            plant.line(z - 1e-3, [crown[:2], hub[:2]], 0.02, _tone(colours, lit * 0.6))
            aim = stalk_way + UP * (0.35 if not dead else -1.0)
            aim /= np.linalg.norm(aim)
            _fan(plant, rng, hub, aim, tall * rng.uniform(0.4, 0.5) * (0.8 if dead else 1.0), colours, lit * (0.7 if dead else 1.0), z)
    return plant


# ---- tumbleweed ----

TUMBLE = [(96, 80, 56), (164, 142, 104), (220, 202, 160)]
TUMBLEWEEDS = [{"across": 0.7}, {"across": 0.45, "squash": 0.95}, {"across": 1.0, "squash": 0.78}, {"across": 0.6, "grey": 1, "squash": 0.84}, {"across": 0.85, "squash": 0.68}]


def tumbleweed(rng: np.random.Generator, spec: dict) -> Plant:
    """One tumbleweed (Russian thistle, Salsola, dead and broken off): a ball of stiff straw twigs, forking
    and forking again from one short stem, dense at its heart and open at its rim, a little flattened where
    it rests."""
    shape = spec["shapes"][spec.get("number", 0) % len(spec["shapes"])]
    plant = Plant()
    radius = shape["across"] * 0.5 * rng.uniform(0.92, 1.08)
    squash = shape.get("squash", 0.88)
    colours = [np.asarray(colour, np.float64) * (np.array([0.92, 0.94, 0.98]) if shape.get("grey") else 1.0) for colour in TUMBLE]
    centre = np.array([0.0, radius * squash, 0.0])
    lobes = (rng.uniform(0.04, 0.12), rng.uniform(0.0, 6.28), rng.uniform(0.03, 0.09), rng.uniform(0.0, 6.28))
    root_turn = rng.uniform(0.0, 6.28)
    root = centre + (np.array([np.cos(root_turn) * 0.5, -0.75, np.sin(root_turn) * 0.3])) * radius * 0.7

    def twig(start, way, long, thick, left):
        bend = rng.normal(0.0, 0.3, 3)
        middle = start + way * long * 0.5 + bend * long * 0.22
        end = start + way * long + bend * long * 0.3
        off = (end - centre) / np.array([radius, radius * squash, radius])
        around = np.arctan2(off[1], off[0])
        rim = (1.0 + lobes[0] * np.sin(2.0 * around + lobes[1]) + lobes[2] * np.sin(3.0 * around + lobes[3])) * rng.uniform(0.86, 1.06)
        far = np.linalg.norm(off) / rim
        if far > 1.0:   # it stops at the ball's rim, which is ragged and never quite round
            end = centre + (end - centre) / far
            middle = (start + end) * 0.5 + bend * long * 0.1
        height = end[1] / (2.0 * radius * squash)
        lit = float(np.clip(0.2 + 0.55 * height + 0.22 * end[2] / radius - 0.12 * end[0] / radius + rng.normal(0.0, 0.08), 0.0, 1.0))
        back = float(np.clip(-end[2] / radius, 0.0, 1.0)) * 0.3
        colour = _tone(colours, lit) * (1.0 - back) + np.asarray(colours[0]) * 0.85 * back
        plant.line(float(middle[2]), [start[:2], middle[:2], end[:2]], thick, colour)
        if left > 0:
            for k in range(int(rng.integers(2, 4))):
                out = way * 0.7 + rng.normal(0.0, 0.7, 3)
                out /= np.linalg.norm(out)
                twig(start + (end - start) * rng.uniform(0.3, 1.0), out, long * rng.uniform(0.55, 0.8), max(thick * 0.66, 0.0026), left - 1)

    for k in range(int(20 + radius * 30)):
        way = rng.normal(0.0, 1.0, 3) + (centre - root) / radius * 0.9
        way /= np.linalg.norm(way)
        twig(root, way, radius * rng.uniform(0.7, 1.15), 0.007 + 0.008 * radius, 5)
    return plant


KINDS = {
    "saguaro": ("dryland_saguaro", "T", 9, {"shapes": SAGUAROS, "skin": SAGUARO_SKIN, "spines": SAGUARO_SPINES, "bark": SAGUARO_BARK}),
    "cardon": ("dryland_cardon", "T", 3, {"shapes": CARDONS, "skin": CARDON_SKIN, "spines": CARDON_SPINES, "bark": CARDON_BARK}),
    "organ_pipe": ("dryland_organ_pipe", "M", 4, {"shapes": ORGAN_PIPES, "skin": ORGAN_SKIN, "spines": ORGAN_SPINES, "bark": [(56, 50, 38), (104, 96, 70), (150, 140, 104)]}),
    "barrel_cactus": ("dryland_barrel", "S", 5, {"shapes": BARRELS, "skin": BARREL_SKIN}),
    "prickly_pear": ("dryland_prickly_pear", "M", 6, {"shapes": PEARS}),
    "cholla": ("dryland_cholla", "M", 5, {"shapes": CHOLLAS}),
    "ocotillo": ("dryland_ocotillo", "M", 5, {"shapes": OCOTILLOS}),
    "joshua_tree": ("dryland_joshua_tree", "W", 4, {"shapes": JOSHUAS, "bark": JOSHUA_BARK, "leaf": JOSHUA_LEAF}),
    "soaptree_yucca": ("dryland_soaptree", "M", 4, {"shapes": SOAPTREES}),
    "agave": ("dryland_agave", "M", 5, {"shapes": AGAVES, "leaf": AGAVE_LEAF}),
    "boojum": ("dryland_boojum", "T", 3, {"shapes": BOOJUMS, "bark": BOOJUM_BARK}),
    "creosote": ("dryland_shrub", "M", 5, {"each": SHRUBS["creosote"]}),
    "big_sagebrush": ("dryland_shrub", "M", 5, {"each": SHRUBS["big_sagebrush"]}),
    "rabbitbrush": ("dryland_shrub", "M", 6, {"each": SHRUBS["rabbitbrush"]}),
    "shadscale": ("dryland_shrub", "S", 5, {"each": SHRUBS["shadscale"]}),
    "brittlebush": ("dryland_shrub", "S", 5, {"each": SHRUBS["brittlebush"]}),
    "chamise": ("dryland_shrub", "M", 4, {"each": SHRUBS["chamise"]}),
    "manzanita": ("dryland_shrub", "M", 5, {"each": SHRUBS["manzanita"]}),
    "scrub_oak": ("dryland_shrub", "M", 4, {"each": SHRUBS["scrub_oak"]}),
    "saw_palmetto": ("dryland_saw_palmetto", "M", 4, {"shapes": PALMETTOS}),
    "tumbleweed": ("dryland_tumbleweed", "S", 5, {"shapes": TUMBLEWEEDS}),
}
PAINTERS = {
    "dryland_saguaro": {"grow": saguaro, "sway": 0.0, "lies": False},
    "dryland_cardon": {"grow": cardon, "sway": 0.0, "lies": False},
    "dryland_organ_pipe": {"grow": organ_pipe, "sway": 0.002, "lies": False},
    "dryland_barrel": {"grow": barrel, "sway": 0.0, "lies": False},
    "dryland_prickly_pear": {"grow": prickly_pear, "sway": 0.0, "lies": False},
    "dryland_cholla": {"grow": cholla, "sway": 0.003, "lies": False},
    "dryland_ocotillo": {"grow": ocotillo, "sway": 0.02, "lies": False},
    "dryland_joshua_tree": {"grow": joshua_tree, "sway": 0.003, "lies": False},
    "dryland_soaptree": {"grow": soaptree_yucca, "sway": 0.01, "lies": False},
    "dryland_agave": {"grow": agave, "sway": 0.004, "lies": False},
    "dryland_boojum": {"grow": boojum, "sway": 0.012, "lies": False},
    "dryland_shrub": {"grow": shrub, "sway": 0.012, "lies": False},
    "dryland_saw_palmetto": {"grow": saw_palmetto, "sway": 0.02, "lies": False},
    "dryland_tumbleweed": {"grow": tumbleweed, "sway": 0.01, "lies": False},
}
