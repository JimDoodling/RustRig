"""Rock, as it lies about Australia: each kind built the way that rock breaks and weathers.

Granite rounds off from its joint blocks into corestones, stacks and tors, sheds its skin in slabs, and
carries black streaks down its faces and crusts of lichen on its shoulders. Sandstone is square: flat
tops, upright joint faces, hard beds standing out over soft ones in ledges, banded with iron. Limestone on
the plains is a low grey pitted pavement, sharp and fluted on the coast. Laterite is a dark knobbly cap
that breaks into blocks over pale clay (a breakaway); banded iron lies in tilted plates. Basalt is
grey-brown floaters half sunk in the paddock, heavy with lichen. Gibber is not a rock standing up but a
carpet of varnished stones lying flat. (Shapes, sizes and colours from the sources listed in
data/flora/country.json under `sources`.)

Which form a picture takes goes by its number, so every form of a kind is on the sheet, and forms that
lean do so both ways: a picture is never turned over in the game, since its light would turn with it."""
import numpy as np

from solid import Solid, cloud, dabs, material, mix, noise, ramp, turned


def _rgb(*colour):
    return np.array(colour, np.float64)


def _speckle(p, seed, strength=0.05):
    """Grain too fine to draw: a two-tone stipple."""
    return 1.0 + (noise(p, 0.022, seed) - 0.5) * 2.0 * strength


def _lichen(colour, p, n, amount, seed, crusts):
    """Crusts of lichen on the tops and shoulders of a rock: round blotches a hand or two across, each
    colony one of these colours."""
    blotch = cloud(p, 0.16, seed, 2) + (cloud(p, 0.7, seed + 1.0) - 0.5) * 0.5
    grows = ramp(n[:, 1], 0.1, 0.5) * ramp(blotch, 0.74 - 0.22 * amount, 0.77 - 0.22 * amount) * (amount > 0.0) * ramp(cloud(p, 1.1, seed + 4.0), 0.4, 0.55)
    pick = (dabs(p, 0.5, seed + 2.0) * len(crusts)).astype(int) % len(crusts)
    return mix(colour, np.array(crusts, np.float64)[pick] * (0.9 + 0.2 * dabs(p, 0.05, seed + 3.0))[:, None], grows * 0.8)


@material(pink=0.0, rust=0.0, lichen=0.4, streaks=0.5, tone=1.0, moss=0.0)
def granite(p, own, n, s):
    colour = mix(mix(_rgb(176, 170, 160), _rgb(198, 162, 140), s["pink"]), _rgb(178, 98, 60), s["rust"])
    colour = colour * (0.94 + 0.12 * cloud(p, 0.9, 1.0))[:, None] * (s["tone"] * _speckle(p, 2.0, 0.05))[:, None]
    # the weathered skin is darker and greyer where water sits, on the flats of the top
    colour = mix(colour, colour * _rgb(0.8, 0.8, 0.82), ramp(n[:, 1], 0.5, 0.9) * ramp(cloud(p, 0.4, 3.0), 0.4, 0.6) * 0.7)
    # black streaks of algae down the faces where the rain runs off
    run = cloud(p * np.array([1.0, 0.1, 1.0]), 0.11, 4.0, 2)
    streak = ramp(run, 0.56, 0.7) * ramp(cloud(p, 0.6, 5.0), 0.42, 0.62) * ramp(-n[:, 1], -0.6, -0.15) * s["streaks"]
    colour = mix(colour, _rgb(64, 60, 58), streak * 0.75)
    colour = _lichen(colour, p, n, s["lichen"], 6.0, [(196, 196, 184), (170, 178, 156), (190, 192, 180), (150, 156, 142), (178, 152, 112), (184, 186, 174)])
    moss = ramp(n[:, 1] - 0.5 * n[:, 0], 0.3, 0.8) * ramp(cloud(p, 0.3, 8.0), 0.8 - 0.5 * s["moss"], 0.88 - 0.5 * s["moss"]) * (s["moss"] > 0.0)   # on the tops, most on the shaded shoulder
    colour = mix(colour, _rgb(80, 98, 52) * (0.85 + 0.3 * dabs(p, 0.06, 9.0))[:, None], moss * 0.9)
    return colour, cloud(p, 0.16, 7.0, 2) * 0.014 + cloud(p, 0.6, 10.0, 2) * 0.07 + moss * 0.02


@material(tone=1.0, pale=0.0, red=0.0, skin=0.6, dip=-9.0)
def sandstone(p, own, n, s):
    """Banded by its beds, which lie across the block's own upright (own y), whichever way it has fallen:
    beds of orange, of deeper red and of cream, a hand to an arm thick, with dark partings between."""
    lies = s["dip"] > -8.0   # in an outcrop the beds run through every block at one dip; a loose block carries its own
    up = np.where(lies, p[:, 1] - np.tan(np.where(lies, s["dip"], 0.0)) * p[:, 0], own[:, 1])
    own = np.stack([np.where(lies, p[:, 0], own[:, 0]), up, np.where(lies, p[:, 2], own[:, 2])], axis=1)
    bed = np.stack([own[:, 0] * 0.05, own[:, 1], own[:, 2] * 0.05], axis=1)
    band = noise(bed, 0.42, 1.0) * 0.6 + noise(bed, 0.12, 2.0) * 0.4

    def beds(colours):
        colour = np.broadcast_to(_rgb(*colours[0]), (len(p), 3))
        for at, next_colour in zip((0.38, 0.5, 0.62), colours[1:]):
            colour = mix(colour, _rgb(*next_colour), ramp(band, at - 0.02, at + 0.02))
        return colour

    colour = mix(beds([(150, 76, 50), (200, 124, 76), (214, 150, 100), (224, 186, 140)]), beds([(140, 60, 40), (176, 84, 50), (190, 104, 62), (206, 140, 96)]), s["red"])
    colour = mix(colour, beds([(150, 96, 62), (204, 170, 122), (214, 184, 136), (226, 206, 168)]), s["pale"])
    even = mix(mix(_rgb(196, 128, 84), _rgb(180, 94, 58), s["red"]), _rgb(208, 180, 134), s["pale"])
    colour = mix(colour, even, 0.4)   # the beds differ less than a striped awning
    # the partings between beds, and the finer cross-bedding that slants within one
    level = np.stack([np.zeros(len(p)), own[:, 1] + 0.02 * noise(p, 0.6, 14.0), np.zeros(len(p))], axis=1)
    parting = ramp(np.abs(noise(level, 0.16, 4.0) - 0.5), 0.035, 0.0) * ramp(noise(own * np.array([1.0, 0.1, 1.0]), 0.6, 12.0), 0.35, 0.55)
    slant = np.sin((own[:, 1] + 0.36 * own[:, 0] + 0.2 * noise(p, 0.5, 5.0)) / 0.045) * ramp(noise(bed, 0.3, 6.0), 0.5, 0.6)
    colour = colour * (1.0 - 0.35 * parting + 0.04 * slant)[:, None] * (s["tone"] * _speckle(p, 7.0, 0.04) * (0.95 + 0.1 * cloud(p, 0.5, 8.0)))[:, None]
    # a dark grey skin on the tops, and streaks where water runs over the edge
    skin = ramp(n[:, 1], 0.4, 0.8) * ramp(cloud(p, 0.5, 9.0), 0.3, 0.55) + ramp(cloud(p * np.array([1.0, 0.1, 1.0]), 0.12, 10.0, 2), 0.6, 0.72) * ramp(cloud(p, 0.7, 13.0), 0.45, 0.6) * ramp(-n[:, 1], -0.6, 0.0) * 0.5
    colour = mix(colour, mix(_rgb(98, 86, 82), _rgb(132, 128, 122), s["pale"]), np.clip(skin, 0.0, 1.0) * s["skin"])
    # honeycomb: patches of pits eaten into the faces
    pit = ramp(noise(p, 0.05, 15.0), 0.6, 0.7) * ramp(cloud(p, 0.6, 16.0), 0.64, 0.72) * ramp(-np.abs(n[:, 1]), -0.6, -0.3)
    colour = colour * (1.0 - 0.4 * pit)[:, None]
    return colour, -0.05 * parting - 0.04 * pit + cloud(p, 0.1, 11.0, 2) * 0.012


@material(tone=1.0, fresh=0.0, calcrete=0.0)
def limestone(p, own, n, s):
    colour = mix(_rgb(150, 150, 146), _rgb(222, 204, 180), np.maximum(s["calcrete"], ramp(-n[:, 1], -0.6, -0.1) * 0.45)) * (0.92 + 0.16 * cloud(p, 0.4, 1.0))[:, None]
    pit = ramp(noise(p, 0.035, 2.0), 0.72, 0.8) * ramp(cloud(p, 0.3, 8.0), 0.35, 0.55) * (1.0 - 0.7 * s["calcrete"])
    flute = ramp(noise(p * np.array([1.0, 0.05, 1.0]), 0.03, 3.0), 0.6, 0.75) * ramp(-n[:, 1], -0.8, -0.3)
    colour = mix(colour, _rgb(92, 92, 94), np.clip(pit * 0.6 + flute * 0.35, 0.0, 0.8))
    colour = mix(colour, _rgb(226, 214, 190), np.maximum(s["fresh"], ramp(dabs(p, 0.2, 4.0), 0.9, 0.92) * 0.6))
    colour = _lichen(colour, p, n, 0.2, 5.0, [(200, 198, 186), (186, 160, 112), (200, 198, 186)])
    return colour * (s["tone"] * _speckle(p, 6.0, 0.04))[:, None], -0.025 * pit - 0.02 * flute + cloud(p, 0.07, 7.0, 2) * 0.012


@material(tone=1.0, pallid=0.0, banded=0.0, mottle=1.0)
def ironstone(p, own, n, s):
    """Laterite: dark red-brown, knobbly, with ochre in it; `pallid` is the white and mottled clay under
    the cap; `banded` is banded iron, plates of rust and blue-black."""
    colour = mix(_rgb(116, 62, 46), _rgb(170, 116, 62), ramp(cloud(p, 0.14, 1.0), 0.64, 0.74) * 0.55)
    colour = mix(colour, _rgb(70, 40, 36), ramp(noise(p, 0.035, 2.0), 0.55, 0.7) * 0.6)   # pea gravel, as stipple
    plate = np.sin(own[:, 1] / 0.032 + 3.0 * noise(own * np.array([0.1, 1.0, 0.1]), 0.2, 3.0))
    plates = mix(_rgb(132, 56, 42), _rgb(66, 58, 68), ramp(plate, -0.2, 0.2)) * (1.0 + 0.1 * (n[:, 1] > 0.5))[:, None]
    colour = mix(colour, plates, s["banded"])
    white = mix(_rgb(226, 214, 196), _rgb(206, 176, 150), ramp(cloud(p, 0.5, 4.0), 0.4, 0.7) * 0.6)
    mottled = mix(_rgb(214, 184, 156), _rgb(164, 84, 68), ramp(cloud(p, 0.22, 10.0), 0.44, 0.58) * 0.9)
    mottled = mix(mottled, _rgb(124, 80, 98), ramp(cloud(p, 0.2, 11.0), 0.6, 0.7) * 0.7)
    mottled = mix(mottled, _rgb(204, 166, 96), ramp(cloud(p, 0.2, 5.0), 0.62, 0.72) * 0.7)
    clay = mix(white, mottled, ramp(p[:, 1] / np.maximum(s["mottle"], 0.05) + 0.25 * (cloud(p, 0.5, 12.0) - 0.5), 0.5, 0.92))
    rill = ramp(noise(p * np.array([1.0, 0.08, 1.0]), 0.08, 6.0), 0.55, 0.7)
    clay = clay * (1.0 - 0.1 * rill)[:, None]
    colour = mix(colour, clay, s["pallid"])
    relief = cloud(p, 0.08, 7.0, 2) * 0.02 * (1.0 - s["pallid"]) - 0.02 * rill * s["pallid"] + 0.008 * plate * s["banded"]
    return colour * (s["tone"] * _speckle(p, 8.0, 0.05) * (0.92 + 0.16 * cloud(p, 0.4, 9.0)))[:, None], relief


@material(tone=1.0, lichen=0.6)
def basalt(p, own, n, s):
    colour = _rgb(124, 116, 108) * (0.86 + 0.28 * cloud(p, 0.3, 1.0))[:, None]
    hole = ramp(noise(p, 0.025, 2.0), 0.7, 0.78)
    colour = mix(colour, _rgb(78, 72, 70), hole * 0.5)
    colour = _lichen(colour, p, n, s["lichen"], 3.0, [(200, 200, 186), (200, 200, 186), (196, 150, 50), (150, 160, 140)])
    return colour * (s["tone"] * _speckle(p, 4.0, 0.05))[:, None], -0.012 * hole + cloud(p, 0.1, 5.0, 2) * 0.012


@material(tone=1.0, purple=0.0, shine=0.6, odd=0.0)
def varnished(p, own, n, s):
    """A gibber stone: red-brown to purple-black with the desert's varnish, shining a little on top."""
    colour = mix(_rgb(124, 62, 46), _rgb(60, 40, 48), s["purple"])
    colour = mix(colour, _rgb(176, 136, 96), ramp(s["odd"], 0.84, 0.86))
    colour = mix(colour, _rgb(206, 196, 180), ramp(s["odd"], 0.95, 0.97))
    colour = mix(colour, _rgb(206, 190, 196), ramp(n[:, 1], 0.72, 0.95) * s["shine"])
    return colour * s["tone"][:, None], np.zeros(len(p))


@material(tone=1.0, stain=0.3)
def quartz(p, own, n, s):
    colour = mix(_rgb(232, 228, 220), _rgb(196, 132, 84), ramp(cloud(p, 0.12, 1.0), 0.62 - 0.2 * s["stain"], 0.75 - 0.2 * s["stain"]) * 0.7)
    return colour * (s["tone"] * (0.94 + 0.12 * dabs(p, 0.05, 2.0)))[:, None], cloud(p, 0.05, 3.0, 2) * 0.01


@material(tone=1.0, hue=0.0)
def cobble(p, own, n, s):
    """Water-worn stones of a creek bed, of whatever the creek has carried: greys, tans, a red one."""
    kinds = np.array([(168, 162, 152), (150, 132, 112), (120, 116, 114), (176, 150, 120), (150, 96, 76), (198, 192, 180)], np.float64)
    colour = kinds[(s["hue"] * 5.999).astype(int) % len(kinds)]
    return colour * (s["tone"] * _speckle(p, 1.0, 0.05))[:, None], np.zeros(len(p))


# ---- shapes ----

def block(solid, rng, centre, half, stuff, square: float = 1.25, frame=None, chips: int = 2, settings=None, cuts=(), grounded=True) -> int:
    """A joint block weathered round: `half` is half its width, height and depth; `square` runs from 1 (an
    egg) to 1.7 (hardly rounded at all). A few corners are knocked off. A rounded rock (square under 1.4)
    is given no flat toward the eye: it shows its round, not a flat with a ring round it."""
    cuts = list(cuts)
    frame = np.eye(3) if frame is None else frame
    radii = np.asarray(half, np.float64) * square

    def to_eye(way):
        out = frame @ (way / radii)
        return out[2] / np.linalg.norm(out)

    if square > 1.0:
        for axis in range(3):
            for side in (-1.0, 1.0):
                way = rng.normal(0.0, 0.16, 3)   # no face is quite true
                way[axis] = side
                way /= np.linalg.norm(way)
                if square >= 1.4 or to_eye(way) < 0.45:
                    cuts.append((way, rng.uniform(0.94, 1.08) / square, None))
    for _ in range(chips):
        way = rng.normal(0.0, 1.0, 3)
        way /= np.linalg.norm(way)
        if square < 1.4 and to_eye(way) > 0.3:
            way = -way
        cuts.append((way, rng.uniform(0.8, 0.95) * (1.0 if square <= 1.0 else np.sqrt(3.0) / square * 0.8), None))
    return solid.stone(centre, radii, stuff, frame, cuts, settings, grounded)


def jointed(solid, rng, centre, half, stuff, square=1.3, beds=1, columns=1, gap=0.04, shift=0.03, out=None, frame=None, settings=None,
        missing=0.0, uneven=0.25, twist=0.03, rounded: float = 0.0, stagger: bool = False, reach=None) -> None:
    """One mass of rock broken by its joints into beds (lying one on another) and columns (side by side),
    with a gap at each joint. Each block is moved and turned a little. `out` gives for each bed, from the
    bottom, how far it stands out (1) or is worn back (less); `missing` is the chance that a bed above
    the first has lost a block from an end, and again, so the outcrop steps down and nothing is left
    standing on air. With `stagger` the upright joints of one bed do not line up with the next, as in
    sandstone. `reach` gives, per bed, how much of the width it keeps (a beehive). With `rounded` (the
    squareness of block()), each block has weathered round by itself, and the joints gape where their
    corners have gone; from 1.3 up the rock behind the joints is drawn too, so they are dark, not sky."""
    frame = np.eye(3) if frame is None else frame
    half = np.asarray(half, np.float64)

    def breaks(count):
        marks = np.linspace(-1.0, 1.0, count + 1)
        marks[1:-1] += rng.uniform(-uneven, uneven, count - 1) * 2.0 / count
        return marks / square

    levels, sides = breaks(beds), breaks(columns)
    kept = (-9.0, 9.0)   # how far the bed below still reaches: a block must have rock under its middle
    for bed in range(beds):
        if stagger and bed > 0:
            sides = breaks(max(columns + int(rng.integers(-1, 2)), 1))
        count = len(sides) - 1
        stands = 1.0 if out is None else out[bed % len(out)]
        limit = 9.0 if reach is None else reach[bed % len(reach)] / square
        there = [c for c in range(count) if kept[0] - 0.02 <= (sides[c] + sides[c + 1]) * 0.5 <= kept[1] + 0.02 and abs((sides[c] + sides[c + 1]) * 0.5) <= limit]
        for _ in range(2):
            if bed > 0 and len(there) > 1 and rng.random() < missing:
                there.pop(0 if rng.random() < 0.5 else -1)
        if not there:
            break
        kept = (sides[there[0]], sides[there[-1] + 1])
        for column in there:
            edge = bed == beds - 1 or column in (there[0], there[-1])
            tone = dict(settings or {})
            tone["tone"] = tone.get("tone", 1.0) * rng.normal(1.0, 0.04)
            if rounded:
                low = np.array([sides[column], levels[bed]]) * square
                high = np.array([sides[column + 1], levels[bed + 1]]) * square
                size = np.array([(high[0] - low[0]) * 0.5 * half[0] * 1.06 - gap * 0.3, (high[1] - low[1]) * 0.5 * half[1] * 1.1 - gap * 0.3, half[2] * rng.uniform(0.8, 1.0) * stands])
                at = centre + frame @ (np.array([(low[0] + high[0]) * 0.5 * half[0], (low[1] + high[1]) * 0.5 * half[1], 0.0]) + rng.normal(0.0, shift, 3) * np.array([1.0, 0.2, 1.0]))
                block(solid, rng, at, size, stuff, rounded * rng.uniform(0.94, 1.06), frame @ turned(rng.normal(0.0, 0.3 if rounded < 1.3 else 0.08), rng.normal(0.0, twist), 0.0), 3, tone)
                continue
            mass = half * square * np.array([stands, 1.0, stands * rng.uniform(0.9, 1.0)])
            push = gap * 0.5 / mass   # the joint's gap, in the block's own half-widths
            cuts = [(np.array([0.0, 1.0, 0.0]), levels[bed + 1] - push[1] * (bed < beds - 1), None), (np.array([0.0, -1.0, 0.0]), -levels[bed] - push[1] * (bed > 0), None),
                    (np.array([1.0, 0.0, 0.0]), sides[column + 1] / stands - push[0] if column < count - 1 else 1.0 / square, None),
                    (np.array([-1.0, 0.0, 0.0]), -sides[column] / stands - push[0] if column > 0 else 1.0 / square, None),
                    (np.array([0.0, 0.0, 1.0]), 1.0 / square, None), (np.array([0.0, 0.0, -1.0]), 1.0 / square, None)]
            for _ in range(rng.integers(1, 4)):
                way = rng.normal(0.0, 1.0, 3)
                way /= np.linalg.norm(way)
                cuts.append((way, rng.uniform(0.8, 0.98) * np.sqrt(3.0) / square * 0.85, None))
            moved = centre + frame @ (rng.normal(0.0, shift, 3) * np.array([1.0, 0.3, 1.0]))
            solid.stone(moved, mass, stuff, frame @ turned(rng.normal(0.0, twist), rng.normal(0.0, twist), 0.0), cuts, tone)
            # the rock behind the joints: the same block without its gaps, set a little back, so a joint is
            # a dark groove and not a slit of sky
            behind = [(way, far + (push[1] if abs(way[1]) == 1.0 else push[0] if abs(way[0]) == 1.0 else 0.0), None) for way, far, _ in cuts[:6]]
            solid.stone(centre - frame[:, 2] * 0.07, mass, stuff, frame, behind, {**tone, "tone": tone["tone"] * 0.6})
        if rounded >= 1.3:   # the rock behind this bed's joints
            wide = (kept[1] - kept[0]) * 0.5 * square * half[0] * 0.94
            tall = (levels[bed + 1] - levels[bed]) * 0.5 * square * half[1] * 0.9
            at = centre + frame @ np.array([(kept[0] + kept[1]) * 0.5 * square * half[0], (levels[bed] + levels[bed + 1]) * 0.5 * square * half[1], -0.12])
            dark = dict(settings or {})
            dark["tone"] = dark.get("tone", 1.0) * 0.5
            solid.stone(at, np.array([wide, tall, half[2] * 0.7 * stands]) * 1.5, stuff, frame, [(np.array(way, np.float64), 1.0 / 1.5, None) for way in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1))], dark)


def carpet(solid, rng, stuff, across, deep, count, size, settings=None, flat=0.5, square=1.0, lift=0.22, middle=0.0, front=0.0, vary=None) -> None:
    """Stones lying on the ground, seen from a little above: one further from the eye is drawn higher by
    `lift` of its distance. They reach `across` metres side to side and `deep` metres front to back, the
    nearest of them `front` metres before the ground line. `size` is (smallest, largest) half-width."""
    for n in range(count):
        r = size[0] + (size[1] - size[0]) * rng.random() ** 2.2
        x = middle + (rng.random() - 0.5) * across * (0.75 + 0.25 * rng.random())
        back = rng.random() * deep
        own = dict(settings or {})
        own["tone"] = own.get("tone", 1.0) * rng.normal(1.0, 0.09)
        for key, (low, high) in (vary or {}).items():
            own[key] = rng.uniform(low, high)
        before = front + deep - back   # how far before the ground line it lies
        centre = np.array([x, -before * lift + r * flat * 0.25, 2.0 + before])
        block(solid, rng, centre, (r, r * flat, r * rng.uniform(0.6, 0.9)), stuff, square, turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.15), 0.0), 1 if square > 1.0 else 0, own, grounded=False)


def _rubble(solid, rng, stuff, low, high, size, count, settings, square=1.35):
    """A thing's own broken stone lying before its foot and a little to each side."""
    carpet(solid, rng, stuff, (high - low) * 1.25, 0.5, count, size, settings, flat=0.7, square=square, middle=(low + high) * 0.5, front=0.05)


def rocks(rng: np.random.Generator, spec: dict) -> Solid:
    """One picture of the kind `spec` describes: spec["forms"] names the forms the kind takes, and the
    picture's number picks which."""
    number = spec.get("number", 0)
    solid = Solid(seed=int(rng.integers(1, 10000)), foot=spec.get("foot", 0.035), shadow=spec.get("shadow", 0.4))
    form = spec["forms"][number % len(spec["forms"])]
    FORMS[form](solid, rng, spec, -1.0 if (number // len(spec["forms"])) % 2 else 1.0)
    return solid


# ---- granite ----

def _whaleback(solid, rng, spec, side):
    size, look = spec["size"], spec["look"]
    block(solid, rng, (0.0, -0.22 * size, 0.0), (size * rng.uniform(0.95, 1.25), size * rng.uniform(0.55, 0.7), size * 0.8), granite, 1.12, turned(rng.normal(0.0, 0.3), side * rng.uniform(0.0, 0.08)), 4, look)
    if rng.random() < 0.6:
        block(solid, rng, (side * size * rng.uniform(0.9, 1.2), -0.1 * size, 0.3), np.array([0.3, 0.22, 0.28]) * size * rng.uniform(0.7, 1.2), granite, 1.15, turned(rng.uniform(0, 3)), 1, look)


def _split(solid, rng, spec, side):
    """A boulder split clean through, the halves fallen a little apart."""
    size, look = spec["size"], spec["look"]
    half = np.array([size * rng.uniform(0.8, 1.1), size * rng.uniform(0.6, 0.8), size * 0.7])
    frame = turned(rng.normal(0.0, 0.1), side * rng.uniform(0.05, 0.2))
    where = rng.uniform(-0.25, 0.25)
    gap = rng.uniform(0.015, 0.04) / half[0]
    centre = np.array([0.0, half[1] * 0.5, 0.0])
    block(solid, rng, centre, half, granite, 1.26, frame, 1, look, cuts=[(np.array([1.0, 0.0, 0.0]), (where - gap) / 1.26, None)])
    lean = frame @ turned(0.0, -side * rng.uniform(0.05, 0.14), rng.normal(0.0, 0.05))
    block(solid, rng, centre + np.array([side * 0.02, -0.03 * size, 0.0]), half, granite, 1.26, lean, 1, look, cuts=[(np.array([-1.0, 0.0, 0.0]), -(where + gap) / 1.26, None)])


def _spalled(solid, rng, spec, side):
    """A boulder that has shed a slab of its skin, which leans at its foot."""
    size, look = spec["size"], spec["look"]
    half = np.array([size * rng.uniform(0.8, 1.0), size * rng.uniform(0.62, 0.8), size * 0.75])
    centre = np.array([0.0, half[1] * 0.55, 0.0])
    frame = turned(rng.normal(0.0, 0.3), rng.normal(0.0, 0.08))
    block(solid, rng, centre, half, granite, 1.22, frame, 1, look)
    # what is left of the skin: a shell over the top and one shoulder, ending in a step
    way = np.array([-side * 0.5, 0.75, 0.35])
    way /= np.linalg.norm(way)
    solid.stone(centre, half * 1.22 * 1.035, granite, frame, [(-way, -rng.uniform(0.25, 0.5), None)], {**look, "tone": look.get("tone", 1.0) * 0.95})
    slab = np.array([size * rng.uniform(0.4, 0.55), size * rng.uniform(0.3, 0.42), size * 0.05])
    block(solid, rng, (side * half[0] * 1.02, slab[0] * 0.55, half[2] * 0.3), slab, granite, 1.4, turned(side * rng.uniform(0.9, 1.3), side * rng.uniform(0.9, 1.2)), 2, look)


def _pair(solid, rng, spec, side):
    size, look = spec["size"], spec["look"]
    a = size * rng.uniform(0.6, 0.75)
    block(solid, rng, (-side * 0.45 * size, a * 0.7, 0.0), (a * rng.uniform(0.9, 1.1), a, a * 0.9), granite, rng.uniform(1.18, 1.36), turned(rng.normal(0.0, 0.4), rng.normal(0.0, 0.1)), 2, look)
    b = size * rng.uniform(0.3, 0.42)
    block(solid, rng, (side * 0.5 * size, b * 0.65, 0.25), (b * rng.uniform(1.0, 1.3), b, b), granite, rng.uniform(1.15, 1.32), turned(rng.normal(0.0, 0.4), side * rng.uniform(0.0, 0.25)), 1, look)


def _corestones(solid, rng, spec, side):
    """Several small corestones showing through the soil."""
    size, look = spec["size"], spec["look"]
    x = -size * 1.1
    for n in range(rng.integers(3, 6)):
        r = size * rng.uniform(0.2, 0.5)
        x += r * rng.uniform(0.9, 1.3)
        block(solid, rng, (x, r * rng.uniform(-0.15, 0.45), rng.normal(0.0, 0.3)), (r * rng.uniform(1.0, 1.5), r * rng.uniform(0.7, 1.0), r), granite, rng.uniform(1.12, 1.34), turned(rng.uniform(0, 3), rng.normal(0.0, 0.15)), 1, look)
        x += r * rng.uniform(0.8, 1.4)


def _resting(placed, x, r, sink=0.2):
    """How high a boulder of half-width r sits at x on those already placed (x, y, r): on the ground, or in
    the saddle between two, or lapped on the shoulder of one; never balanced on a top."""
    y = r * 0.5
    for px, py, pr in placed:
        near = abs(x - px) / ((r + pr) * 0.9)
        if near < 1.0:
            y = max(y, py + (pr + r) * 0.62 * np.sqrt(max(1.0 - max(near, 0.45) ** 2, 0.0)) - r * sink)
    return y


def _boulder(solid, rng, placed, x, r, look, square=(1.14, 1.32), flat=(0.72, 0.95), z=0.0):
    """One boulder of a tor: a joint block worn round, wider than it is high, sitting on what is there."""
    for px, py, pr in placed:   # not perched on the very top of another: slid off to its shoulder
        if abs(x - px) < (r + pr) * 0.4:
            x = px + (1.0 if x >= px else -1.0) * (r + pr) * 0.42
    y = _resting(placed, x, r)
    placed.append((x, y, r))
    tone = {**look, "tone": look.get("tone", 1.0) * rng.normal(1.0, 0.04)}
    block(solid, rng, (x, y, z + rng.normal(0.0, 0.1) * r), (r * rng.uniform(1.0, 1.35), r * rng.uniform(*flat), r * rng.uniform(0.9, 1.1)), granite, rng.uniform(*square), turned(rng.uniform(0, 3), rng.normal(0.0, 0.16)), 1, tone)


def _marbles(solid, rng, spec, side):
    """Great rounded boulders left standing together where the rock between them rotted away: each a
    different size, shoulder to shoulder, one sometimes lodged in the saddle of two, small ones at their feet."""
    size, look = spec["size"], spec["look"]
    placed = []
    x = -side * size * 0.8
    for n in range(rng.integers(2, 5)):
        r = size * rng.uniform(0.3, 0.6) * (1.0 if n else 1.15)
        x += side * r * 0.9
        _boulder(solid, rng, placed, x, r, look, square=(1.06, 1.22), flat=(0.8, 1.0))
        x += side * r * rng.uniform(0.85, 1.1)
    if len(placed) > 1 and rng.random() < 0.6:
        a, b = placed[0], placed[1]
        _boulder(solid, rng, placed, (a[0] + b[0]) * 0.5, min(a[2], b[2]) * rng.uniform(0.5, 0.8), look, z=0.15)
    for n in range(rng.integers(1, 4)):
        r = size * rng.uniform(0.1, 0.2)
        _boulder(solid, rng, placed, rng.uniform(-1.3, 1.3) * size, r, look, z=0.45)


def _dome(solid, rng, spec, side):
    """A low dome of bare rock with the boulders of its last shell still sitting on its shoulders."""
    size, look = spec["size"], spec["look"]
    wide, high = size * rng.uniform(1.3, 1.8), size * rng.uniform(0.4, 0.62)
    solid.stone((0.0, -high * 1.1, 0.0), (wide, high * 2.1, wide * 0.5), granite, turned(0.0, side * rng.normal(0.0, 0.03)), [], {**look, "streaks": 0.9})
    for n in range(rng.integers(2, 5)):
        r = size * rng.uniform(0.16, 0.36)
        x = rng.uniform(-0.8, 0.8) * wide
        y = -high * 1.1 + high * 2.1 * np.sqrt(max(1.0 - (x / wide) ** 2, 0.0)) + r * 0.45
        block(solid, rng, (x, y, 0.25), (r * rng.uniform(1.0, 1.4), r * rng.uniform(0.7, 0.92), r), granite, rng.uniform(1.12, 1.32), turned(rng.uniform(0, 3), -x / wide * 0.35), 1, {**look, "tone": look.get("tone", 1.0) * rng.normal(1.0, 0.04)})
    for n in range(rng.integers(1, 3)):
        r = size * rng.uniform(0.12, 0.22)
        block(solid, rng, (rng.choice([-1.0, 1.0]) * wide * rng.uniform(0.9, 1.15), r * 0.5, 0.4), (r * 1.3, r * 0.8, r), granite, 1.25, turned(rng.uniform(0, 3), rng.normal(0.0, 0.2)), 1, look)


def _stacked(solid, rng, spec, side):
    """Granite still standing in its joints, as at the Devils Marbles: two or three courses of great blocks,
    every corner worn round and every joint gaping, each course shorter than the one it lies on and its
    joints not over the joints below, a long loaf on top; boulders that have come away lie round its foot."""
    size, look = spec["size"], spec["look"]
    wide, deep = size * rng.uniform(1.25, 1.7), size * rng.uniform(0.55, 0.7)
    left, right = -wide * rng.uniform(0.9, 1.1), wide * rng.uniform(0.9, 1.1)
    courses = int(rng.integers(2, 4))
    high = size * rng.uniform(0.5, 0.62) * (1.15 if courses == 2 else 1.0)
    y = -high * 0.12
    for course in range(courses):
        tall = high * rng.uniform(0.85, 1.15) * (1.0 - 0.14 * course)
        last = course == courses - 1
        count = 1 if last and right - left < tall * 4.2 else max(1, int(round((right - left) / (tall * rng.uniform(1.5, 2.3)))))
        marks = np.linspace(left, right, count + 1)
        marks[1:-1] += rng.uniform(-0.28, 0.28, count - 1) * (right - left) / count
        # the rock behind the joints, so they are dark and not slits of sky
        solid.stone(((left + right) * 0.5, y + tall * 0.5, -0.15), np.array([(right - left) * 0.46, tall * 0.42, deep * 0.6]) * 1.5, granite, None,
                    [(np.array(way, np.float64), 1.0 / 1.5, None) for way in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1))], {**look, "tone": look.get("tone", 1.0) * 0.5})
        for n in range(count):
            half = np.array([(marks[n + 1] - marks[n]) * 0.5 * 1.03, tall * rng.uniform(0.47, 0.54), deep * rng.uniform(0.8, 1.0) * (1.0 - 0.1 * course)])
            at = np.array([(marks[n] + marks[n + 1]) * 0.5, y + tall * 0.5 + rng.normal(0.0, 0.02) * tall, rng.normal(0.0, 0.06) * deep])
            block(solid, rng, at, half, granite, rng.uniform(1.24, 1.4), turned(rng.normal(0.0, 0.1), rng.normal(0.0, 0.035)), 1, {**look, "tone": look.get("tone", 1.0) * rng.normal(1.0, 0.045)})
        y += tall * 0.96
        span = right - left
        left, right = left + span * rng.uniform(0.06, 0.3), right - span * rng.uniform(0.06, 0.3)
    placed = []
    for n in range(rng.integers(3, 8)):   # what has come away
        r = size * rng.uniform(0.1, 0.26)
        end = rng.choice([-1.0, 1.0])
        x = end * wide * rng.uniform(0.75, 1.5) if rng.random() < 0.6 else rng.uniform(-1.0, 1.0) * wide
        _boulder(solid, rng, placed, x, r, look, square=(1.05, 1.25), flat=(0.75, 1.0), z=deep * rng.uniform(0.7, 1.0) if abs(x) < wide else rng.uniform(0.0, 0.5) * deep)


def _balanced(solid, rng, spec, side):
    """One or two great marbles left sitting on a low bare slab of the same rock, smaller ones beside them."""
    size, look = spec["size"], spec["look"]
    wide, high = size * rng.uniform(1.3, 1.8), size * rng.uniform(0.22, 0.34)
    solid.stone((0.0, -high * 1.1, 0.0), (wide, high * 2.1, wide * 0.45), granite, turned(0.0, side * rng.normal(0.0, 0.03)), [], {**look, "streaks": 0.9})
    x = -side * wide * rng.uniform(0.1, 0.35)
    for n in range(rng.integers(1, 3)):
        r = size * rng.uniform(0.42, 0.6) * (1.0 if n == 0 else rng.uniform(0.6, 0.9))
        y = -high * 1.1 + high * 2.1 * np.sqrt(max(1.0 - (x / wide) ** 2, 0.0)) + r * 0.82
        block(solid, rng, (x, y, 0.1), (r * rng.uniform(1.0, 1.2), r * rng.uniform(0.85, 1.0), r), granite, rng.uniform(1.03, 1.15), turned(rng.uniform(0, 3), rng.normal(0.0, 0.12)), 1, {**look, "tone": look.get("tone", 1.0) * rng.normal(1.0, 0.04)})
        x += side * r * rng.uniform(1.75, 2.1)
    for n in range(rng.integers(2, 5)):
        r = size * rng.uniform(0.1, 0.2)
        block(solid, rng, (rng.choice([-1.0, 1.0]) * wide * rng.uniform(0.7, 1.2), r * 0.6, 0.45), (r * 1.25, r * 0.85, r), granite, 1.2, turned(rng.uniform(0, 3), rng.normal(0.0, 0.2)), 1, look)


def _giant(solid, rng, spec, side):
    """One boulder the size of a house, split by a joint, with what has fallen from it at its foot."""
    _split(solid, rng, {**spec, "size": spec["size"] * 1.1}, side)
    size, look = spec["size"], spec["look"]
    placed = []
    for n in range(rng.integers(2, 5)):
        _boulder(solid, rng, placed, rng.choice([-1.0, 1.0]) * size * rng.uniform(1.0, 1.5), size * rng.uniform(0.12, 0.3), look, z=0.3)


def _slab(solid, rng, spec, side):
    """A joint block weathered out whole: flat-topped, its corners rounded, sitting square in the ground,
    with a flake of its skin peeling from one shoulder."""
    size, look = spec["size"], spec["look"]
    half = np.array([size * rng.uniform(0.9, 1.35), size * rng.uniform(0.45, 0.7), size * 0.7])
    centre = np.array([0.0, half[1] * 0.6, 0.0])
    frame = turned(rng.normal(0.0, 0.25), side * rng.normal(0.03, 0.04))
    block(solid, rng, centre, half, granite, rng.uniform(1.32, 1.44), frame, 2, look)
    way = np.array([side * 0.6, 0.7, 0.3])
    way /= np.linalg.norm(way)
    solid.stone(centre, half * 1.38 * 1.03, granite, frame, [(-way, -rng.uniform(0.35, 0.55), None)] + [(np.array(w, np.float64), 1.0 / 1.36, None) for w in ((0, 1, 0), (1, 0, 0), (-1, 0, 0), (0, 0, 1))],
                {**look, "tone": look.get("tone", 1.0) * 0.96})
    if rng.random() < 0.6:
        r = size * rng.uniform(0.2, 0.34)
        block(solid, rng, (-side * (half[0] + r * 1.2), r * 0.5, 0.2), (r * 1.3, r * 0.8, r), granite, 1.3, turned(rng.uniform(0, 3), rng.normal(0.0, 0.2)), 1, look)


def _cluster(solid, rng, spec, side):
    """One big boulder with two or three lesser ones lying against its foot, none over half its size."""
    size, look = spec["size"], spec["look"]
    a = size * rng.uniform(0.7, 0.9)
    block(solid, rng, (0.0, a * 0.5, 0.0), (a * rng.uniform(1.0, 1.3), a * rng.uniform(0.75, 0.9), a * 0.9), granite, rng.uniform(1.2, 1.36), turned(rng.normal(0.0, 0.4), side * rng.normal(0.0, 0.08)), 2, look)
    x = a * 1.1
    for n in range(rng.integers(2, 4)):
        r = a * rng.uniform(0.22, 0.45)
        way = side if n % 2 == 0 else -side
        block(solid, rng, (way * (x + r * rng.uniform(0.6, 1.0)), r * rng.uniform(0.3, 0.55), 0.25 + 0.1 * n), (r * rng.uniform(1.0, 1.4), r * rng.uniform(0.7, 0.9), r), granite, rng.uniform(1.15, 1.34), turned(rng.uniform(0, 3), rng.normal(0.0, 0.2)), 1, look)
        x += r * 0.6 * (n % 2)


def _heap(solid, rng, spec, side, stuff=granite, square=(1.15, 1.34)):
    """Boulders heaped where the rock between them has rotted away: one or two big ones on the ground and
    lesser ones leaning on them, each resting on the ground or on two others."""
    size, look = spec["size"], spec["look"]
    placed = []
    for n in range(rng.integers(4, 8)):
        r = size * (rng.uniform(0.34, 0.5) if n < 2 else rng.uniform(0.14, 0.28))
        x = (side * (n - 0.5) * size * 0.75 if n < 2 else rng.normal(0.0, size * 0.7)) + rng.normal(0.0, 0.05)
        if stuff is granite:
            _boulder(solid, rng, placed, x, r, look, square=square, z=0.0 if n < 2 else 0.25)
            continue
        y = _resting(placed, x, r)
        placed.append((x, y, r))
        tone = {**look, "tone": look.get("tone", 1.0) * rng.normal(1.0, 0.04)}
        block(solid, rng, (x, y, rng.normal(0.0, 0.12 * size) + (0.0 if n < 2 else 0.25)), (r * rng.uniform(1.0, 1.4), r * rng.uniform(0.75, 0.95), r * rng.uniform(0.9, 1.1)), stuff, rng.uniform(*square), turned(rng.uniform(0, 3), rng.normal(0.0, 0.2)), 1, tone)


def _sheet(solid, rng, spec, side):
    """Bare granite showing as a low dome, with a slab of its skin lifted and black with the run-off."""
    size, look = spec["size"], spec["look"]
    wide, high = size * rng.uniform(2.2, 3.2), size * rng.uniform(0.28, 0.45)
    solid.stone((0.0, -high * 1.2, 0.0), (wide, high * 2.3, wide * 0.5), granite, turned(0.0, side * rng.normal(0.0, 0.02)), [], {**look, "streaks": 0.9})
    slab = np.array([size * rng.uniform(0.5, 0.8), size * 0.07, size * 0.4])
    at = side * wide * rng.uniform(0.15, 0.4)
    block(solid, rng, (at, high * 1.02 + slab[1], 0.4), slab, granite, 1.5, turned(rng.normal(0.0, 0.3), side * rng.uniform(0.06, 0.2)), 2, look)
    if rng.random() < 0.7:
        r = size * rng.uniform(0.18, 0.3)
        block(solid, rng, (-side * wide * rng.uniform(0.1, 0.5), high * 0.95 + r * 0.8, 0.2), (r * 1.2, r, r), granite, 1.1, turned(rng.uniform(0, 3)), 1, look)


# ---- sandstone ----

def _talus(solid, rng, stuff, look, low, high, size, count, square=1.6, forward=0.6):
    """Blocks fallen from a ledge, lying at its foot at all angles."""
    for n in range(count):
        r = size * rng.uniform(0.35, 1.0)
        x = rng.uniform(low, high)
        block(solid, rng, (x, r * rng.uniform(0.15, 0.5), forward + rng.uniform(0.0, 0.4)), (r * rng.uniform(1.0, 1.6), r * rng.uniform(0.5, 0.8), r), stuff, square,
              turned(rng.uniform(0, 3), rng.normal(0.0, 0.35), rng.normal(0.0, 0.2)), 2, {**look, "tone": look.get("tone", 1.0) * rng.normal(1.0, 0.05)})


def _dipping(look, rng, side, most=0.17):
    """A dip for an outcrop's beds, and the look that makes the banding follow it through every block."""
    dip = side * rng.uniform(0.04, most)
    return dip, {**look, "dip": dip}


def _tabular(solid, rng, spec, side):
    """A joint block of sandstone: flat on top, its corners worn round, its beds showing."""
    size = spec["size"]
    dip, look = _dipping(spec["look"], rng, side, 0.12)
    half = np.array([size * rng.uniform(0.8, 1.3), size * rng.uniform(0.4, 0.6), size * 0.6])
    beds = int(rng.integers(1, 3))
    jointed(solid, rng, np.array([0.0, half[1] * 0.7, 0.0]), half, sandstone, 1.4, beds=beds, columns=int(rng.integers(1, 3)), gap=0.02, shift=0.02, out=rng.uniform(0.85, 1.0, beds), settings=look,
            frame=turned(rng.normal(0.0, 0.2), dip), missing=0.3, rounded=rng.uniform(1.34, 1.44), stagger=True)
    _talus(solid, rng, sandstone, spec["look"], -half[0] * 1.5, half[0] * 1.5, size * 0.16, int(rng.integers(1, 4)), square=1.4)


def _fallen_slab(solid, rng, spec, side):
    """A slab that has come off a ledge and lies tilted, one edge in the ground."""
    size, look = spec["size"], spec["look"]
    half = np.array([size * rng.uniform(0.8, 1.1), size * rng.uniform(0.16, 0.26), size * 0.6])
    tilt = side * rng.uniform(0.1, 0.34)
    block(solid, rng, np.array([0.0, abs(np.sin(tilt)) * half[0] * 0.55 + half[1] * 0.3, 0.0]), half, sandstone, rng.uniform(1.38, 1.5), turned(rng.normal(0.0, 0.3), tilt), 3, look)
    _talus(solid, rng, sandstone, look, -half[0], half[0], size * 0.18, int(rng.integers(2, 5)), square=1.4)


def _undercut(solid, rng, spec, side):
    """A hard bed standing a little out over a soft one that has weathered back under it."""
    size = spec["size"]
    dip, look = _dipping(spec["look"], rng, side, 0.12)
    half = np.array([size * rng.uniform(0.9, 1.3), size * rng.uniform(0.45, 0.6), size * 0.6])
    jointed(solid, rng, np.array([0.0, half[1] * 0.75, 0.0]), half, sandstone, 1.4, beds=3, columns=int(rng.integers(1, 3)), gap=0.02, shift=0.015, out=[rng.uniform(0.9, 1.0), rng.uniform(0.74, 0.84), 1.0], settings=look, uneven=0.4,
            frame=turned(rng.normal(0.0, 0.2), dip), rounded=rng.uniform(1.34, 1.44), stagger=True)


def _lump(solid, rng, spec, side):
    """A worn lump of cross-bedded sandstone, half rounded."""
    size, look = spec["size"], spec["look"]
    for n in range(rng.integers(1, 3)):
        r = size * rng.uniform(0.5, 0.8) / (1 + n)
        block(solid, rng, (side * n * size * 0.9, r * 0.4, n * 0.2), (r * rng.uniform(1.1, 1.5), r * rng.uniform(0.6, 0.85), r), sandstone, rng.uniform(1.2, 1.34), turned(rng.normal(0.0, 0.4), side * rng.normal(0.0, 0.15)), 3, look)


def _ledge(solid, rng, spec, side, out=None, tilt=None, talus=(2, 5), missing=0.4, reach=None, long=(1.2, 2.2), high=(0.4, 0.7)):
    """An outcrop: beds of sandstone dipping gently, broken by joints that do not line up from bed to bed,
    each block worn round at its corners, the hard beds standing out over the soft, the beds stepping
    back from the ends so it rises out of the ground."""
    size = spec["size"]
    dip, look = _dipping(spec["look"], rng, side)
    if tilt is not None:
        dip, look = tilt, {**look, "dip": tilt}
    half = np.array([size * rng.uniform(*long), size * rng.uniform(*high), size * 0.6])
    beds = int(rng.integers(2, 5))
    if out is None:
        out = [rng.uniform(0.92, 1.0) if n % 2 == 0 else rng.uniform(0.76, 0.88) for n in range(beds)]
    frame = turned(rng.normal(0.0, 0.15), dip)
    jointed(solid, rng, np.array([0.0, half[1] * (0.72 - abs(dip) * 0.3), 0.0]), half, sandstone, 1.4, beds=len(out), columns=int(rng.integers(3, 6)), gap=rng.uniform(0.02, 0.04), shift=0.012 * size,
            out=out, frame=frame, settings=look, missing=missing, uneven=0.6, twist=0.03, rounded=rng.uniform(1.32, 1.42), stagger=True, reach=reach)
    _talus(solid, rng, sandstone, spec["look"], -half[0] * 1.1, half[0] * 1.1, size * 0.17, int(rng.integers(*talus)), square=1.4)


def _overhang(solid, rng, spec, side):
    """A thick hard bed over a recess: a low rock shelter, dark inside."""
    _ledge(solid, rng, spec, side, out=[rng.uniform(0.9, 0.98), rng.uniform(0.66, 0.76), 1.0], missing=0.2, high=(0.5, 0.75))


def _beehive(solid, rng, spec, side):
    """A banded dome, each bed worn back further than the one under it."""
    beds = int(rng.integers(5, 8))
    worn = np.sqrt(1.0 - (np.arange(beds) / beds) ** 2)
    _ledge(solid, rng, {**spec, "size": spec["size"] * 0.8}, side, out=list(0.6 + 0.4 * worn), talus=(0, 3), missing=0.0, reach=list(worn + 0.08), long=(0.9, 1.2), high=(0.7, 0.95))


def _tilted(solid, rng, spec, side):
    """Beds tipped up by the folding of the range."""
    _ledge(solid, rng, spec, side, tilt=side * rng.uniform(0.25, 0.5), missing=0.5, long=(1.0, 1.4))


def _scree(solid, rng, spec, side):
    _ledge(solid, rng, {**spec, "size": spec["size"] * 0.75}, side, talus=(7, 12), missing=0.6)


def _long_ledge(solid, rng, spec, side):
    """One or two beds showing for many metres along a rise, hardly knee to waist high."""
    _ledge(solid, rng, spec, side, missing=0.5, long=(2.2, 3.2), high=(0.22, 0.36), out=[rng.uniform(0.85, 1.0), 1.0][:int(rng.integers(1, 3))])


# ---- limestone ----

def _pavement(solid, rng, spec, side):
    """Limestone lying nearly flush with the plain: a low grey pitted pavement, broken along its joints."""
    size, look = spec["size"], spec["look"]
    half = np.array([size * rng.uniform(2.2, 4.2), size * rng.uniform(0.14, 0.24), size * 0.5])
    jointed(solid, rng, np.array([0.0, -half[1] * 0.2, 0.0]), half, limestone, 1.5, beds=1, columns=int(rng.integers(5, 11)), gap=rng.uniform(0.04, 0.1), shift=0.03, settings=look, uneven=0.6,
            frame=turned(rng.normal(0.0, 0.1), side * rng.normal(0.0, 0.02)), twist=0.09)
    for n in range(rng.integers(2, 5)):   # knobs standing a little proud of it
        r = size * rng.uniform(0.12, 0.25)
        block(solid, rng, (rng.uniform(-1.0, 1.0) * half[0], half[1] * 0.75 + r * 0.2, rng.uniform(0.0, 0.3)), (r * 1.4, r, r), limestone, 1.45, turned(rng.uniform(0, 3), rng.normal(0.0, 0.2)), 3, look)


def _karren(solid, rng, spec, side):
    """Coastal limestone eaten by rain and spray: a low dark hackly mass, all pits and sharp little crests."""
    size, look = spec["size"], {**spec["look"], "tone": spec["look"].get("tone", 1.0) * 0.82}
    x = -size * 1.4
    for n in range(rng.integers(7, 13)):
        r = size * rng.uniform(0.3, 0.55)
        high = size * rng.uniform(0.18, 0.5)
        cuts = []
        for k in range(rng.integers(5, 9)):   # many small planes meeting in ridges and points
            turn = rng.uniform(0.0, 2.0 * np.pi)
            way = np.array([np.cos(turn), rng.uniform(0.5, 1.4), np.sin(turn)])
            cuts.append((way / np.linalg.norm(way), rng.uniform(0.5, 0.8), None))
        solid.stone((x, high * 0.05, rng.normal(0.0, 0.15)), (r, high, r), limestone, turned(rng.uniform(0, 3), side * rng.normal(0.03, 0.08)), cuts, {**look, "tone": look["tone"] * rng.normal(1.0, 0.05)})
        x += r * rng.uniform(0.5, 0.9)
    _rubble(solid, rng, limestone, -size * 1.4, x, (0.02, 0.07), int(rng.integers(4, 9)), look)


def _floaters(solid, rng, spec, side, stuff=None, square=(1.3, 1.5), sunk=(0.0, 0.5)):
    """Loose stones sitting in the soil, part sunk in it."""
    size, look = spec["size"], spec["look"]
    stuff = stuff or MATERIALS[spec.get("stuff", "limestone")]
    x = 0.0
    for n in range(rng.integers(2, 5)):
        r = size * rng.uniform(0.3, 1.0)
        x += r
        block(solid, rng, (x, r * 0.6 * rng.uniform(*sunk), rng.normal(0.0, 0.2)), (r * rng.uniform(1.0, 1.4), r * 0.7, r), stuff, rng.uniform(*square), turned(rng.uniform(0, 3), rng.normal(0.0, 0.2)), 2,
              {**look, "tone": look.get("tone", 1.0) * rng.normal(1.0, 0.05)})
        x += r * rng.uniform(1.0, 2.2)


def _strewn(solid, rng, spec, side):
    """Broken stone lying on the surface: calcrete rubble, laterite gravel, quartz, gibbers, creek cobbles."""
    size, look = spec["size"], spec["look"]
    stuff = MATERIALS[spec["stuff"]]
    across = spec.get("across", 2.4) * rng.uniform(0.75, 1.1)
    count = int(spec.get("count", 60) * rng.uniform(0.7, 1.3))
    carpet(solid, rng, stuff, across, spec.get("deep", 1.0), count, (size * 0.12, size), look, flat=spec.get("flat", 0.6), square=spec.get("square", 1.0), front=-spec.get("deep", 1.0) * 0.5, vary=spec.get("vary"))
    for n in range(rng.integers(*spec.get("big", (0, 1)))):
        r = size * rng.uniform(1.5, 3.0)
        block(solid, rng, (rng.uniform(-0.4, 0.4) * across, r * 0.3, 0.0), (r * 1.3, r * 0.8, r), stuff, max(spec.get("square", 1.0), 1.15), turned(rng.uniform(0, 3), rng.normal(0.0, 0.2)), 2, look)


# ---- laterite and banded iron ----

def _knobbly(solid, rng, centre, half, frame, stuff, look, count):
    """The lumps that stand out of a face of laterite."""
    for n in range(count):
        way = rng.normal(0.0, 1.0, 3)
        way[2] = abs(way[2])
        way /= np.linalg.norm(way)
        r = min(half) * rng.uniform(0.12, 0.26)
        solid.stone(np.asarray(centre) + frame @ (way * half * 0.92), (r, r * 0.8, r), stuff, None, [], look)


def _cap_blocks(solid, rng, spec, side):
    """Blocks of the hard dark cap, broken off and lying in their own gravel."""
    size, look = spec["size"], spec["look"]
    x = -size * 0.6
    for n in range(rng.integers(1, 4)):
        r = size * rng.uniform(0.45, 1.0)
        half = np.array([r * rng.uniform(0.9, 1.3), r * rng.uniform(0.6, 0.85), r * 0.8])
        frame = turned(rng.uniform(0, 3), rng.normal(0.0, 0.18))
        centre = (x + half[0], half[1] * rng.uniform(0.45, 0.7), n * 0.1)
        block(solid, rng, centre, half, ironstone, 1.42, frame, 3, look)
        _knobbly(solid, rng, centre, half, frame, ironstone, look, int(rng.integers(5, 10)))
        x += half[0] * 2.0 + r * rng.uniform(0.1, 0.6)
    carpet(solid, rng, ironstone, x + size * 1.2, 0.5, int(rng.integers(25, 50)), (0.01, 0.035), look, flat=0.6, square=1.2, middle=x * 0.5 - size * 0.3, front=0.02)


def _breakaway(solid, rng, spec, side):
    """A breakaway: a length of scarp where the hard dark cap still protects the clay under it. The cap is
    thin, broken and ragged at its lip; under it the clay is mottled red, purple and yellow, then white,
    and falls away in spurs and gullies; one end is a cliff, the other runs down into the ground; blocks
    of the cap lie at the foot where they fell."""
    size, look = spec["size"], spec["look"]
    wide = size * rng.uniform(2.4, 3.4)
    high = size * rng.uniform(0.9, 1.6)
    thick = rng.uniform(0.22, 0.4)
    flat = high - thick * 1.6   # where the cap sits
    clay = {**look, "pallid": 1.0, "mottle": flat}
    steep, easy = np.tan(rng.uniform(0.9, 1.2)), np.tan(rng.uniform(0.4, 0.62))
    rise = {1.0: (easy, steep), -1.0: (steep, easy)}[side]   # how fast it rises from its left end, and from its right
    radii = np.array([wide * 3.0, high * 4.0, size * 3.0])

    def cut(way, far):   # a plane given in metres, as a cut in the lump's half-widths
        way = np.asarray(way, np.float64)
        way /= np.linalg.norm(way)
        scaled = way * radii
        return (scaled / np.linalg.norm(scaled), far / np.linalg.norm(scaled), None)

    left, right, front = np.array([-rise[0], 1.0, 0.0]), np.array([rise[1], 1.0, 0.0]), np.array([0.0, 1.0, 1.1])
    cuts = [cut((0.0, 1.0, 0.0), flat), (cut(left, wide * rise[0] / np.hypot(rise[0], 1.0))), cut(right, wide * rise[1] / np.hypot(rise[1], 1.0)), cut(front, 0.9 * 1.1 / np.hypot(1.0, 1.1))]
    solid.stone((0.0, 0.0, -0.5), radii, ironstone, None, cuts, clay)

    def top(x):
        return min(flat, (x + wide) * rise[0], (wide - x) * rise[1])

    for n in range(int(wide * 1.8) + 4):   # spurs of clay standing out between the gullies, some only fans at the foot
        x = rng.uniform(-0.96, 0.96) * wide
        up = top(x) * rng.choice([1.0, 1.0, rng.uniform(0.45, 0.8)])
        if up < 0.25:
            continue
        solid.stone((x, -0.25 * up, 0.1 + rng.uniform(0.0, 0.4)), (size * rng.uniform(0.18, 0.42), up * rng.uniform(1.12, 1.24), size * rng.uniform(0.45, 0.75)), ironstone, turned(0.0, rng.normal(0.0, 0.08)), [], {**clay, "tone": rng.uniform(0.94, 1.04)})
    x, end = -wide + flat / rise[0] - 0.2, wide - flat / rise[1] + 0.2
    while x < end:   # the cap: blocks of different sizes, some gone
        w = rng.uniform(0.5, 1.5)
        t = thick * rng.uniform(0.7, 1.25)
        if rng.random() > 0.14:
            frame = turned(rng.normal(0.0, 0.15), rng.normal(0.0, 0.05))
            centre = (x + w * 0.5, flat + t * 0.8, 0.2 + rng.normal(0.0, 0.08))
            block(solid, rng, centre, (w * 0.52, t, size * rng.uniform(0.6, 0.8)), ironstone, rng.uniform(1.3, 1.46), frame, 3, {**look, "tone": look.get("tone", 1.0) * rng.normal(1.0, 0.05)})
            _knobbly(solid, rng, centre, np.array([w * 0.52, t, size * 0.7]), frame, ironstone, look, int(rng.integers(2, 5)))
        x += w
    _talus(solid, rng, ironstone, look, -wide * 0.9, wide * 0.9, size * 0.2, int(rng.integers(5, 11)), square=1.4, forward=1.7)
    carpet(solid, rng, ironstone, wide * 1.8, 0.6, int(rng.integers(40, 80)), (0.015, 0.05), look, flat=0.6, square=1.2, front=0.02)


def _plates(solid, rng, spec, side):
    """Banded iron: beds of rust and blue-black a finger to a hand thick, all dipping the one way, standing
    out of the hillside as two or three stepped ledges with their down-dip ends in the ground, and flat
    plates of it lying below."""
    size, look = spec["size"], {**spec["look"], "banded": 1.0}
    tilt = rng.uniform(0.14, 0.4)   # the same way in every picture: one range has one dip
    beds = int(rng.integers(2, 5))
    half = np.array([size * rng.uniform(1.1, 1.8), size * rng.uniform(0.3, 0.55), size * 0.5])
    jointed(solid, rng, np.array([0.0, half[0] * np.sin(tilt) * 0.2 + half[1] * 0.1, 0.0]), half, ironstone, 1.55, beds=beds, columns=int(rng.integers(2, 5)), gap=0.012, shift=0.012, out=rng.uniform(0.85, 1.0, beds), settings=look,
            frame=turned(rng.normal(0.0, 0.2), tilt), uneven=0.7, twist=0.02, missing=0.6, stagger=True)
    for n in range(rng.integers(4, 9)):   # plates of scree
        r = size * rng.uniform(0.08, 0.2)
        block(solid, rng, (rng.uniform(-1.1, 1.1) * half[0], r * 0.1, 0.7 + rng.uniform(0.0, 0.4)), (r * rng.uniform(1.2, 2.0), r * 0.22, r), ironstone, 1.55, turned(rng.uniform(0, 3), rng.normal(0.0, 0.25), rng.normal(0.0, 0.15)), 2, look)


# ---- basalt, quartz ----

def _basalt_floaters(solid, rng, spec, side):
    _floaters(solid, rng, spec, side, basalt, (1.1, 1.3), (-0.2, 0.5))


def _basalt_heap(solid, rng, spec, side):
    """Basalt cleared off the paddock, or a stony rise: blocky boulders that nearly fit together."""
    _heap(solid, rng, spec, side, basalt, (1.25, 1.45))


def _blow(solid, rng, spec, side):
    """A quartz blow: a reef of white quartz standing out of the ground, with its rubble round it."""
    size, look = spec["size"], spec["look"]
    x = -size * 0.8
    for n in range(rng.integers(2, 5)):
        r = size * rng.uniform(0.3, 0.7)
        block(solid, rng, (x + r, r * rng.uniform(0.2, 0.6), 0.0), (r * rng.uniform(0.8, 1.3), r, r * 0.7), quartz, 1.6, turned(rng.uniform(0, 3), rng.normal(0.0, 0.3), rng.normal(0.0, 0.2)), 4, look)
        x += r * rng.uniform(1.2, 2.0)
    carpet(solid, rng, quartz, x + size * 2.2, 0.6, int(rng.integers(20, 40)), (0.015, 0.07), look, flat=0.7, square=1.5, middle=(x - size * 0.8) * 0.5, front=-0.1)


MATERIALS = {"granite": granite, "sandstone": sandstone, "limestone": limestone, "ironstone": ironstone, "basalt": basalt, "varnished": varnished, "quartz": quartz, "cobble": cobble}
FORMS = {"whaleback": _whaleback, "split": _split, "spalled": _spalled, "pair": _pair, "corestones": _corestones,
         "marbles": _marbles, "stacked": _stacked, "balanced": _balanced, "dome": _dome, "giant": _giant, "slab": _slab, "cluster": _cluster, "heap": _heap, "sheet": _sheet,
         "tabular": _tabular, "fallen slab": _fallen_slab, "undercut": _undercut, "lump": _lump, "ledge": _ledge, "overhang": _overhang, "beehive": _beehive, "tilted": _tilted, "scree": _scree, "long ledge": _long_ledge,
         "pavement": _pavement, "karren": _karren, "floaters": _floaters, "strewn": _strewn, "cap blocks": _cap_blocks, "breakaway": _breakaway, "plates": _plates,
         "basalt floaters": _basalt_floaters, "basalt heap": _basalt_heap, "blow": _blow}
