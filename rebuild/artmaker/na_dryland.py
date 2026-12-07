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

import forms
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
                    line = [place[:2], tip] if not hook else [place[:2], (place[:2] + tip) * 0.5 + np.array([0.0, long * hook * 0.5]), tip + np.array([0.0, -long * hook])]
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

SAGUARO_SKIN = {"colours": [(36, 54, 38), (92, 118, 74), (160, 178, 116)], "tip": ((176, 186, 120), 0.5)}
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
        thick = radius * rng.uniform(0.72, 0.88)
        reach = reach * 0.8 + trunk["r"][n]
        if how == "bud":   # an arm of a few years: a ball on the trunk's side
            arm, arm_s = _course(rng, start, heading, [(0.0, 0.1), (reach, 0.5)], step=0.03)
            stems.add(arm, arm_s, _girth(arm_s, thick * 0.95, cap=1.6, neck=0.3), skin, ribs - 4, 0.11, spines, groove=1.25)
            continue
        if how == "droop":   # an arm a frost has bent: it hangs, and its tip turns up again
            pitches = [(0.0, 0.0), (reach, -0.9), (rise * 0.55, -1.25), (rise * 0.45, 0.6)]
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
        thick = radius * rng.uniform(0.4, 0.52)
        reach = trunk["r"][n] + rng.uniform(0.15, 0.9) + 0.25 * k / count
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
        first = np.pi / 2 - out * rng.uniform(0.35, 0.75) * shape.get("splay", 1.0)
        pitches = [(0.0, first), (rng.uniform(0.6, 1.2), np.pi / 2 - out * rng.uniform(0.0, 0.12)), (max(tall - 0.9, 0.4), np.pi / 2 - out * rng.uniform(-0.03, 0.08))]
        stem, stem_s = _course(rng, start, heading, pitches, step=0.03, wander=0.02)
        waists = [(stem_s[-1] * rng.uniform(0.2, 0.9), rng.uniform(0.06, 0.14), rng.uniform(0.04, 0.09)) for _ in range(int(rng.integers(1, 4)))]
        stems.add(stem, stem_s, _girth(stem_s, thick, cap=1.2, foot=0.9, top=0.95, waists=waists), spec["skin"], int(rng.integers(13, 18)), 0.13, spec["spines"],
                  (rng.uniform(0.1, 0.5), spec["bark"], 0.7), groove=1.0)
    stems.paint()
    return plant


ORGAN_PIPES = [
    {"high": 5.4, "stems": 14},
    {"high": 6.6, "stems": 20, "spread": 0.6},
    {"high": 4.2, "stems": 9, "spread": 0.35, "young": 0.3},
    {"high": 5.0, "stems": 16, "spread": 0.7, "splay": 1.3},
]

BARREL_SKIN = {"colours": [(34, 56, 40), (76, 116, 76), (136, 168, 108)]}
BARREL_SPINES = {"every": 0.05, "long": 0.075, "colours": [(110, 44, 40), (222, 124, 104)], "size": 0.022, "fuzz": 5.0, "wide": 0.008, "all_over": 0.8, "hook": 0.35, "fan": 0.9}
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


KINDS = {
    "saguaro": ("dryland_saguaro", "T", 7, {"shapes": SAGUAROS, "skin": SAGUARO_SKIN, "spines": SAGUARO_SPINES, "bark": SAGUARO_BARK}),
    "cardon": ("dryland_cardon", "T", 3, {"shapes": CARDONS, "skin": CARDON_SKIN, "spines": CARDON_SPINES, "bark": CARDON_BARK}),
    "organ_pipe": ("dryland_organ_pipe", "M", 4, {"shapes": ORGAN_PIPES, "skin": ORGAN_SKIN, "spines": ORGAN_SPINES, "bark": [(56, 50, 38), (104, 96, 70), (150, 140, 104)]}),
    "barrel_cactus": ("dryland_barrel", "S", 5, {"shapes": BARRELS, "skin": BARREL_SKIN}),
}
PAINTERS = {
    "dryland_saguaro": {"grow": saguaro, "sway": 0.0, "lies": False},
    "dryland_cardon": {"grow": cardon, "sway": 0.0, "lies": False},
    "dryland_organ_pipe": {"grow": organ_pipe, "sway": 0.002, "lies": False},
    "dryland_barrel": {"grow": barrel, "sway": 0.0, "lies": False},
}
