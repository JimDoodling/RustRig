"""Termite mounds, each built as its builders build it.

The cathedral mounds of the north (Nasutitermes triodiae) are one massive body, widest at the ground and
two to six metres high, wrapped in fluted buttress columns that are fused to it and end at different
heights in blunt turrets; they are the colour of the soil they stand on. The magnetic mounds of the
northern floodplains (Amitermes meridionalis, A. laurensis) are grey slabs that stand north and south,
three or four metres high, a metre thick at the ground and thin at the ragged crest. The small mounds of
the inland and the savanna are low pavements, domes, steep cones and slim fluted pillars, a
hand to a man high; those of the southern forests are dark domes of clay. (Sizes and habits from the
sources listed in data/flora/country.json under `sources`.)

Which form a picture takes goes by its number, as for stone."""
import numpy as np

from solid import Solid, cloud, dabs, material, mix, noise, ramp, turned
from stone import _rgb, carpet


@material(tone=1.0, red=0.0, grey=0.0, dark=0.0, top=3.0, old=0.3)
def earth(p, own, n, s):
    """The hard render of a mound: matte, lumpy, the colour of the soil (ochre unless told red, grey or
    dark), darker where it was built this season near the tops, stained grey on old crowns, and run
    with the rain down its flutes."""
    colour = mix(mix(mix(_rgb(184, 146, 106), _rgb(176, 116, 86), s["red"]), _rgb(158, 150, 138), s["grey"]), _rgb(126, 112, 98), s["dark"])
    colour = colour * (0.95 + 0.1 * cloud(p, 0.6, 1.0))[:, None]
    fresh = ramp(cloud(p, 0.3, 2.0) + 0.3 * ramp(p[:, 1] / np.maximum(s["top"], 0.1), 0.4, 1.0), 0.72, 0.8) * (1.0 - s["old"])
    colour = mix(colour, colour * _rgb(0.88, 0.84, 0.8), fresh)
    stain = ramp(n[:, 1], 0.3, 0.8) * ramp(cloud(p, 0.35, 3.0), 0.5 - 0.3 * s["old"], 0.7 - 0.3 * s["old"])
    colour = mix(colour, _rgb(128, 120, 114), stain * 0.3)
    run = ramp(cloud(p * np.array([1.0, 0.07, 1.0]), 0.07, 4.0, 2), 0.56, 0.7) * ramp(-n[:, 1], -0.7, -0.2)
    colour = colour * (1.0 - 0.06 * run)[:, None]
    return colour * s["tone"][:, None], cloud(p, 0.13, 5.0, 2) * 0.028 - 0.012 * run


def _skirt(solid, rng, x, wide, look):
    """The mound's own earth washed off it and spread round its foot."""
    solid.stone((x, -0.06, 0.3), (wide, 0.15, wide * 0.5), earth, None, [], {**look, "old": 1.0, "tone": look.get("tone", 1.0) * 1.05})
    carpet(solid, rng, earth, wide * 1.8, 0.5, int(rng.integers(6, 14)), (0.02, 0.07), look, flat=0.7, middle=x, front=0.02)


def _cathedral(solid, rng, x, high, wide, look, columns, lean=0.0, grounded=True, cone=False):
    """One cathedral mound: its body, steep-sided and blunt, and the buttress columns that stand round it
    like organ pipes and end at different heights in rounded tops. With `cone`, a plain steep cone."""
    look = {**look, "top": high}
    t = np.linspace(0.0, 1.0, 9)
    shape = (0.14 + 0.86 * (1.0 - t) ** 0.7) if cone else (0.34 + 0.66 * (1.0 - t ** 2.4))
    body = wide * shape * (1.0 + np.convolve(np.pad(rng.normal(0.0, 0.06, 9), 1, mode="edge"), [0.25, 0.5, 0.25], mode="valid"))
    axis = np.stack([x + lean * high * t ** 1.5, -0.2 + (high + 0.2) * t, np.zeros(9)], axis=1)
    solid.limb(axis, body, earth, look, grounded=grounded)
    for n in range(columns):
        turn = rng.uniform(-2.3, 2.3)   # 0 is toward the eye
        to = rng.uniform(0.25, 0.92) if cone else rng.uniform(0.4, 1.08)
        out = np.array([np.sin(turn), 0.0, np.cos(turn)])
        r = wide * (rng.uniform(0.2, 0.36) if cone else rng.uniform(0.26, 0.42))
        inside = min(to, 1.0)
        top = np.array([np.interp(inside, t, axis[:, 0]), high * to, 0.0]) + out * np.interp(inside, t, body) * (0.95 if cone else 0.8)
        foot = np.array([x, -0.2, 0.0]) + out * wide * (rng.uniform(0.7, 0.95) if cone else rng.uniform(0.85, 1.1))
        middle = (foot + top) * 0.5 + out * wide * 0.12 + rng.normal(0.0, 0.03, 3) * high
        solid.limb(np.array([foot, middle, top]), np.array([r, r * 0.9, r * rng.uniform(0.6, 0.85)]), earth, {**look, "tone": look.get("tone", 1.0) * rng.normal(1.0, 0.03)}, grounded=grounded)


def _spire(solid, rng, spec, side):
    look = spec["look"]
    high = spec["height"] * rng.uniform(0.85, 1.2)
    wide = high * rng.uniform(0.19, 0.25)
    _cathedral(solid, rng, 0.0, high, wide, look, int(rng.integers(9, 14)), lean=side * rng.normal(0.02, 0.02))
    _skirt(solid, rng, 0.0, wide * 1.7, look)


def _castle(solid, rng, spec, side):
    """Broad, with turrets at every height."""
    look = spec["look"]
    high = spec["height"] * rng.uniform(0.6, 0.85)
    wide = high * rng.uniform(0.3, 0.38)
    _cathedral(solid, rng, 0.0, high, wide, look, int(rng.integers(12, 18)))
    for n in range(rng.integers(1, 3)):   # shoulders with turrets of their own
        _cathedral(solid, rng, rng.choice([-1.0, 1.0]) * wide * rng.uniform(0.5, 0.9), high * rng.uniform(0.4, 0.7), wide * 0.5, look, int(rng.integers(3, 6)))
    _skirt(solid, rng, 0.0, wide * 1.8, look)


def _twin(solid, rng, spec, side):
    look = spec["look"]
    high = spec["height"] * rng.uniform(0.7, 1.0)
    wide = high * rng.uniform(0.2, 0.25)
    _cathedral(solid, rng, -side * wide * 0.45, high, wide, look, int(rng.integers(7, 11)), lean=-side * 0.02)
    _cathedral(solid, rng, side * wide * 0.7, high * rng.uniform(0.6, 0.85), wide * 0.8, look, int(rng.integers(6, 10)), lean=side * 0.04)
    _skirt(solid, rng, 0.0, wide * 2.2, look)


def _leaning(solid, rng, spec, side):
    look = spec["look"]
    high = spec["height"] * rng.uniform(0.75, 1.05)
    wide = high * rng.uniform(0.2, 0.26)
    _cathedral(solid, rng, 0.0, high, wide, look, int(rng.integers(8, 12)), lean=side * rng.uniform(0.07, 0.13))
    _skirt(solid, rng, 0.0, wide * 1.7, look)


def _veteran(solid, rng, spec, side):
    """Old and worn: lower, rounder, paler, stained grey on top, with a wide skirt of its own outwash."""
    look = {**spec["look"], "old": 0.9, "tone": spec["look"].get("tone", 1.0) * 1.06}
    high = spec["height"] * rng.uniform(0.5, 0.7)
    wide = high * rng.uniform(0.32, 0.4)
    _cathedral(solid, rng, 0.0, high, wide, look, int(rng.integers(5, 9)), lean=side * rng.normal(0.0, 0.03))
    _skirt(solid, rng, 0.0, wide * 2.3, look)


def _young(solid, rng, spec, side):
    """A young mound: a cone with its first flutes."""
    look = {**spec["look"], "old": 0.0}
    high = spec["height"] * rng.uniform(0.25, 0.5)
    wide = high * rng.uniform(0.26, 0.34)
    _cathedral(solid, rng, 0.0, high, wide, look, int(rng.integers(3, 7)), lean=side * rng.normal(0.0, 0.03), cone=True)
    _skirt(solid, rng, 0.0, wide * 1.5, look)


def _magnetic(solid, rng, spec, side):
    """A magnetic mound: a slab standing north and south, a metre thick at the ground and thin at its
    ragged crest, its faces ribbed with thin buttresses. It is seen part turned, so its thinness shows."""
    look = {**spec["look"], "grey": 1.0}
    high = spec["height"] * rng.uniform(0.65, 1.15)
    half, thick = rng.uniform(1.15, 1.5), rng.uniform(0.38, 0.48)
    look["top"] = high
    frame = turned(rng.uniform(*spec.get("turn", (0.1, 1.3))))
    thins = (thick - 0.06) / high
    radii = np.array([half * 1.5, high * 1.5, thick * 3.0])

    def cut(way, far):   # a plane given in metres, in the slab's own frame, as a cut in its half-widths
        way = np.asarray(way, np.float64) * radii
        return (way / np.linalg.norm(way), far / np.linalg.norm(way), None)

    cuts = [cut((0.0, thins, 1.0), thick), cut((0.0, thins, -1.0), thick), cut((1.0, rng.uniform(0.05, 0.2), 0.0), half), cut((-1.0, rng.uniform(0.05, 0.2), 0.0), half)]
    for n in range(rng.integers(3, 6)):   # the crest: not level
        cuts.append(cut((rng.normal(0.0, 0.3), 1.0, 0.0), high * rng.uniform(0.86, 1.0)))
    solid.stone((0.0, 0.0, 0.0), radii, earth, frame, cuts, look)

    def on(u, y, face):
        return frame @ np.array([u * half * (1.0 - 0.12 * y / high), y, face * (thick - thins * y) * 0.96])

    for n in range(rng.integers(12, 20)):   # thin buttresses up its faces
        u, face = rng.uniform(-0.9, 0.9), rng.choice([-1.0, 1.0])
        to = high * rng.uniform(0.45, 0.85)
        r = rng.uniform(0.05, 0.09)
        solid.limb(np.array([on(u, y, face) for y in np.linspace(-0.1, to, 6)]), np.linspace(r * 1.6, r * 0.5, 6), earth, {**look, "tone": rng.normal(1.0, 0.03)})
    u = -0.95
    while u < 0.95:   # its crest: flat teeth run together into one ragged ridge
        wide_tooth = rng.uniform(0.07, 0.15)
        up = high * rng.uniform(0.84, 0.99)
        slope = rng.uniform(0.5, 0.9)   # two planes meeting in a point make the tooth
        solid.stone(on(u * 0.82, up - 0.3, 0.0), (wide_tooth * 2.0, 0.36, 0.06), earth, frame @ turned(0.0, rng.normal(0.0, 0.1)),
                    [(np.array([slope, 1.0 - slope, 0.0]) / np.hypot(slope, 1.0 - slope), 0.42, None), (np.array([-slope, 1.0 - slope, 0.0]) / np.hypot(slope, 1.0 - slope), 0.42, None)], look)
        u += wide_tooth * rng.uniform(0.8, 1.4) / half
    _skirt(solid, rng, 0.0, half * 0.9, look)


def _lump(solid, rng, at, wide, high, look, lumps=4):
    """A rounded mass of mound earth, with low buttresses swelling out of its shoulders and foot (none on
    its top, where a knob would make it something else)."""
    solid.stone((at[0], -0.1 * high, at[1]), (wide, high * 1.1, wide * 0.8), earth, None, [], look)
    for n in range(lumps * 2):
        turn = rng.uniform(-1.9, 1.9)
        r = wide * rng.uniform(0.24, 0.4)
        up = rng.uniform(-0.1, 0.5)
        far = np.sqrt(max(1.0 - up * up, 0.0)) * 0.8
        solid.stone((at[0] + np.sin(turn) * wide * far, high * up, at[1] + np.cos(turn) * wide * 0.8 * far), (r, r * rng.uniform(1.3, 2.2), r), earth, None, [], {**look, "tone": look.get("tone", 1.0) * rng.normal(1.0, 0.03)})


def _pavement(solid, rng, spec, side):
    """A harvester termite's pavement: a hard low rise, bare of everything."""
    look = {**spec["look"], "top": 0.3, "old": 0.7}
    wide = rng.uniform(0.9, 1.5)
    solid.stone((0.0, -0.1, 0.0), (wide, rng.uniform(0.28, 0.36), wide * 0.6), earth, None, [], look)
    for n in range(rng.integers(0, 3)):
        r = rng.uniform(0.1, 0.2)
        solid.stone((rng.uniform(-0.6, 0.6) * wide, 0.12, 0.2), (r * 1.3, r, r), earth, None, [], look)


def _dome(solid, rng, spec, side):
    look = {**spec["look"], "top": 0.6}
    high = spec["height"] * rng.uniform(0.5, 1.0)
    wide = high * rng.uniform(0.5, 0.8) + 0.1
    _lump(solid, rng, (0.0, 0.0), wide, high, look, int(rng.integers(3, 7)))
    if rng.random() < 0.4:   # a second, younger dome built against it
        _lump(solid, rng, (side * wide * rng.uniform(0.9, 1.3), 0.1), wide * 0.55, high * rng.uniform(0.4, 0.65), look, 3)
    carpet(solid, rng, earth, wide * 2.6, 0.4, int(rng.integers(4, 9)), (0.015, 0.05), look, flat=0.7, front=0.02)


def _cone(solid, rng, spec, side, count=(1, 3)):
    """Steep cones, one or a few together."""
    look = spec["look"]
    x = 0.0
    for n in range(rng.integers(*count)):
        high = spec["height"] * rng.uniform(0.55, 1.5) / (1.0 + 0.5 * n)
        wide = high * rng.uniform(0.2, 0.32) + 0.06
        _cathedral(solid, rng, x, high, wide, {**look, "tone": look.get("tone", 1.0) * rng.normal(1.0, 0.04)}, int(rng.integers(1, 4)), lean=side * rng.normal(0.0, 0.04), cone=True)
        x += side * (wide * 2.0 + rng.uniform(0.1, 0.5))
    carpet(solid, rng, earth, abs(x) + 0.8, 0.4, int(rng.integers(4, 9)), (0.015, 0.045), look, flat=0.7, middle=x * 0.4, front=0.02)


def _pillar(solid, rng, spec, side):
    """A slim fluted pillar, a man high, with small turrets up its sides."""
    look = spec["look"]
    high = spec["height"] * rng.uniform(1.8, 2.8)
    wide = high * rng.uniform(0.2, 0.27) + 0.05
    _cathedral(solid, rng, 0.0, high, wide, look, int(rng.integers(8, 12)), lean=side * rng.normal(0.02, 0.03))
    _skirt(solid, rng, 0.0, wide * 1.6, look)


def mound(rng: np.random.Generator, spec: dict) -> Solid:
    """One picture of the kind of mound `spec` describes (as stone.rocks)."""
    number = spec.get("number", 0)
    solid = Solid(seed=int(rng.integers(1, 10000)), foot=0.03, shadow=0.45)
    form = spec["forms"][number % len(spec["forms"])]
    FORMS[form](solid, rng, {**spec, "look": {**spec["look"], "tone": spec["look"].get("tone", 1.0) * rng.normal(1.0, 0.04)}}, -1.0 if (number // len(spec["forms"])) % 2 else 1.0)
    return solid


FORMS = {"spire": _spire, "castle": _castle, "twin": _twin, "leaning": _leaning, "veteran": _veteran, "young": _young, "magnetic": _magnetic,
         "pavement": _pavement, "dome": _dome, "cone": _cone, "pillar": _pillar}
