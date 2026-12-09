"""The low plants and roadside things of Japan: dwarf bamboo, timber bamboo groves, susuki, rice and tea, wild
azalea, kudzu and the high meadows' flowers; shrine gates, stone lanterns and rice drying racks.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). PAINTERS names this module's own painters (all named "jp_..."): name -> {"grow":
function(rng, spec) giving something with paint(wide, high), "sway": how far its top leans in a breeze as a
share of its height, "lies": True for a thing that lies on the ground and takes its slope}.

As in na_ground.py, a kind's `looks` are one set of changes to its settings for each picture, taken in turn
by the picture's number, so its pictures differ in size, age and season and not only by chance.

Sizes are real, in metres, from the usual grown size of the plant or the usual build of the thing:
  sasa           Sasa kurilensis, S. veitchii, S. nipponica: canes 0.5-2.5 m, each topped by a fan of
                 broad lance leaves 15-25 cm long and 3-6 cm wide; S. veitchii's withered white margins in winter
  bamboo         moso (Phyllostachys edulis) and madake (P. bambusoides): culms 10-20 m, 8-15 cm thick,
                 internodes to about 40 cm, branched from a third of the way up, leaves 8-15 cm
  susuki         Miscanthus sinensis: a fountain of leaves 0.7-1.2 m long and 1-2 cm wide with a white
                 midrib, flowering stems to 2 m, the plume of 10-25 racemes 15-30 cm long
  rice_paddy     transplanted rice: hills 15-20 cm apart in rows 30 cm apart, 0.6-1 m tall
  tea_rows       clipped Camellia sinensis: rows 0.8-1 m high and 1.5 m wide, 1.8 m apart
  azalea         Rhododendron kaempferi, R. kiusianum (Kirishima), R. dilatatum: 1-3 m, leaves 2-5 cm,
                 flowers 3-5 cm in twos and threes
  kudzu          Pueraria montana: three leaflets of 8-18 cm to a leaf, climbing over trees to 10 m
  alpine_meadow  Nikko kisuge (Hemerocallis middendorffii) 0.6-0.8 m, Hakusan furo (Geranium yesoense)
                 0.3-0.8 m, Hakusan ichige (Anemone narcissiflora) 0.2-0.4 m, chinguruma (Sieversia
                 pentapetala) 0.1 m, cotton sedge (Eriophorum vaginatum) 0.3-0.5 m
  torii          a village shrine's myojin gate: 3-6 m high, posts 0.25-0.4 m thick, the posts as far apart
                 as about three quarters of the height, the top beam half as long again
  stone_lantern  a kasuga lantern: 1.5-2.5 m in six stacked stones; the jizo of the roadside 0.5-0.9 m
  hasa_rack      a hazakake: poles 2-4 m, 2 m apart, a rail every 40-50 cm, 5-10 m long, the sheaves hung
                 head down astride the rails

The painters: "jp_sasa" (a carpet of canes, each with a fan of leaves), "jp_bamboo" (a clump of jointed
culms with feathery tops), "jp_susuki" (na_ground's grass for the leaves, with silky plumes on the
stems), "jp_paddy" (rice hills in rows, standing in a strip of water), "jp_hedge" (clipped hedge rows),
"jp_kudzu" (a blanket of leaves over buried trees and shrubs), "jp_meadow" (a mix of alpine flowers) and
"jp_stander" (the gates, lanterns and racks, built as lit solids as na_things.py builds its stone).
The azalea is na_ground's "shrub"."""
import numpy as np

import na_ground as ng
import timber
from paint import Plant
from solid import Solid, cloud, dabs, frame_along, material, mix, noise, ramp, turned
from stone import _rgb, granite
from wood import SKY, SUN, _Shade

_ribbon, _along, _way, _tones, _far, _look = ng._ribbon, ng._along, ng._way, ng._tones, ng._far, ng._look


def _leaf(plant: Plant, z: float, base, heading: float, long: float, wide: float, colour, shape: str = "lance") -> None:
    """One small flat leaf as a single shape, from its base, pointing `heading` radians from upright."""
    outline = _SHAPES[shape] * np.array([long, wide])
    c, s = np.cos(heading), np.sin(heading)
    plant.polygon(z, outline @ np.array([[s, c], [c, -s]]) + np.asarray(base), colour)


_SHAPES = {  # along the leaf 0..1, across it -0.5..0.5
    "lance": np.array([[0.0, 0.0], [0.12, 0.3], [0.35, 0.5], [0.7, 0.34], [1.0, 0.0], [0.7, -0.34], [0.35, -0.5], [0.12, -0.3]]),
    "oval": np.array([[0.0, 0.0], [0.1, 0.36], [0.4, 0.5], [0.75, 0.38], [1.0, 0.0], [0.75, -0.38], [0.4, -0.5], [0.1, -0.36]]),
    "petal": np.array([[0.0, 0.0], [0.3, 0.32], [0.7, 0.5], [0.95, 0.3], [1.0, 0.0], [0.95, -0.3], [0.7, -0.5], [0.3, -0.32]]),
}


# ---- dwarf bamboo ----

def sasa(rng: np.random.Generator, spec: dict) -> Plant:
    """A stretch of sasa: `canes` thin canes over `across` metres either side of the middle and `deep` toward
    and away from the eye, shorter toward the ends. Each carries a fan of `fan` [fewest, most] broad leaves at
    its top (and often a second just below), held out flat and dipping at the tip, so the patch is a wall of
    leaves layered one over the next. `margin`, a colour, is the withered white edge S. veitchii's leaves
    take in winter."""
    s = _look(spec)
    plant = Plant()
    across, deep, top = s["across"], s.get("deep", 0.4), s["height"]
    margin = s.get("margin")
    for n in range(s["canes"]):
        x = rng.uniform(-1.0, 1.0) * across
        z = rng.uniform(-1.0, 1.0) * deep
        size = 1.0 - s.get("ends", 0.5) * abs(x / across) ** 2.4
        long = top * size * rng.uniform(0.3, 1.0) ** 0.6                     # young canes fill the wall down low
        lean = rng.normal(0.0, 0.1) + 0.2 * x / across
        here = np.clip(0.5 + 0.25 * z / deep + rng.normal(0.0, 0.1), 0.0, 1.0)
        cane = [np.array(colour, np.float64) * (0.75 + 0.35 * here) for colour in s["cane"]]
        spine, angle = _ribbon(plant, z, (x, -0.3 * z), lean, long, rng.normal(0.0, 0.15), s.get("cane_wide", 0.007), cane[0], cane[1], pieces=5, outline="stem")
        fans = [1.0] + sorted([rng.uniform(0.45, 0.9) for _ in range(int(rng.uniform() < s.get("second", 0.5)) + int(rng.uniform() < s.get("second", 0.5) * 0.6))], reverse=True)
        for f, share in enumerate(fans):
            at, heading = _along(spine, angle, share)
            count = int(rng.integers(s["fan"][0], s["fan"][1] + 1))
            turn = rng.uniform(0.0, 2.0 * np.pi)
            for k in range(count):
                around = turn + 2.0 * np.pi * k / count + rng.normal(0.0, 0.3)
                rise = rng.normal(s.get("tilt", 0.0), 0.22) - 0.15 * min(f, 1)               # held flat-ish, the lower fan drooping more
                out = np.array([np.cos(rise) * np.cos(around), np.sin(rise), np.cos(rise) * np.sin(around)])
                seen = max(np.hypot(out[0], out[1]), 0.28)                             # a leaf pointing at the eye looks short
                leaf_long = s["leaf"] * rng.uniform(0.75, 1.12) * seen * (0.85 if f else 1.0)
                tip = np.arctan2(out[0], out[1])
                bend = np.sign(out[0] if out[0] != 0.0 else 1.0) * rng.uniform(0.15, 0.5)  # the tip dips
                wide = s["leaf_wide"] * rng.uniform(0.85, 1.15)
                # sunlit on top of the wall, darker down in it and at the back
                lit = np.clip(0.12 + 0.75 * (at[1] / top) ** 1.6 + 0.2 * z / deep + 0.18 * out[2] - 0.12 * out[0] + rng.normal(0.0, 0.1), 0.0, 1.0)
                lz = z + out[2] * leaf_long * 0.5 + 1e-5 * k + 1e-3 * (2 - f)
                low, high = _far(_tones(s["colours"], lit * 0.55), -z / deep), _far(_tones(s["colours"], 0.25 + lit * 0.75) * rng.normal(1.0, 0.04), -z / deep)
                if margin is not None and rng.uniform() < s.get("margined", 0.9):
                    pale = np.array(margin, np.float64) * (0.62 + 0.4 * lit)
                    _ribbon(plant, lz, at, tip, leaf_long, bend, wide, pale * 0.9, pale, pieces=4, outline="lance", power=1.8)
                    _ribbon(plant, lz + 2e-6, at, tip, leaf_long * 0.9, bend * 0.9, wide * 0.6, low, high, pieces=4, outline="lance", power=1.8)
                else:
                    _ribbon(plant, lz, at, tip, leaf_long, bend, wide, low, high, pieces=4, outline="lance", power=1.8,
                            rib=_tones(s["colours"], 0.45 + 0.55 * lit) if s.get("rib") else None)
    return plant


# ---- timber bamboo ----

def bamboo(rng: np.random.Generator, spec: dict) -> Plant:
    """A clump of `culms` [fewest, most] timber bamboo over `across` metres either side of the middle: each
    culm a smooth tube jointed every `internode` metres (shorter near the foot and the top), a pale ring at
    every joint (two on madake, `rings`), bare of branches for its lower `bare` share, then whorls of thin
    branches with sprays of slim leaves hanging from their twigs; the top arches over and nods."""
    s = _look(spec)
    plant = Plant()
    count = int(rng.integers(s["culms"][0], s["culms"][1] + 1))
    across, deep = s["across"], s.get("deep", 0.8)
    xs = (np.arange(count) + rng.uniform(0.2, 0.8, count)) / count * 2.0 - 1.0 if count > 1 else np.zeros(1)
    # a running bamboo's culms come up apart from one another along the rhizome and stand near parallel; their
    # tops nod mostly the one way, to the light or the wind, not splayed out from the middle like a fountain
    nod_way = rng.choice([-1.0, 1.0])
    places, ways, lengths, widths = [], [], [], []   # the leaves, painted all together at the end
    for n, x0 in enumerate(xs):
        x = x0 * across
        z = rng.uniform(-1.0, 1.0) * deep
        foot = np.array([x, -0.3 * z])
        tall = s["height"] * rng.uniform(0.78, 1.05) * (1.0 - 0.2 * abs(x0) ** 2)
        thick = s["thick"] * rng.uniform(0.8, 1.1) * (tall / s["height"]) ** 0.7
        side = nod_way if rng.uniform() < 0.75 else -nod_way
        lean = rng.normal(0.0, 0.02) + 0.015 * x0
        arch = s.get("arch", 0.9) * rng.uniform(0.6, 1.3)
        pieces = 48
        t = np.linspace(0.0, 1.0, pieces + 1)
        angle = lean + side * arch * t ** 3.2
        steps = np.stack([np.sin(angle), np.cos(angle)], axis=1) * (tall / pieces)
        spine = foot + np.concatenate([[[0.0, 0.0]], np.cumsum(steps[:-1], axis=0)])
        half = thick * 0.5 * (1.0 - 0.8 * t ** 1.4) + 0.004
        across_ = np.stack([np.cos(angle), -np.sin(angle)], axis=1)   # to the culm's right
        old = rng.uniform() < s.get("old", 0.3)
        colours = s["old_colours"] if old else s["colours"]
        here = 0.85 + 0.15 * z / deep
        dark, mid, bright = (np.array(c, np.float64) * here * rng.normal(1.0, 0.04) for c in colours)
        # the tube: lit from the left, darkest down its right side
        for lo, hi, tone in ((-1.0, -0.55, 0.85), (-0.55, 0.15, 0.6), (0.15, 0.6, 0.42), (0.6, 1.0, 0.2)):
            colour = _tones([dark, mid, bright], tone)
            for k in range(pieces):
                a, b = spine[k], spine[k + 1]
                ra, rb = half[k], half[k + 1]
                plant.polygon(z + 1e-5 * (tone > 0.5), [a + across_[k] * ra * lo, b + across_[k + 1] * rb * lo, b + across_[k + 1] * rb * hi, a + across_[k] * ra * hi], colour)
        # the joints
        joints, at = [], s["internode"] * 0.35
        while at < tall * 0.97:
            joints.append(at)
            share = at / tall
            at += s["internode"] * (0.35 + 0.65 * np.sin(np.pi * min(share * 1.6, 1.0)) ** 0.6) * (1.0 - 0.45 * max(share - 0.6, 0.0) / 0.4) * rng.uniform(0.9, 1.1)
        node = np.array(s["node"], np.float64) * here
        for k, share in enumerate(np.array(joints) / tall):
            place, heading = _along(spine, angle, share)
            r = np.interp(share, t, half) * 1.08
            right = np.array([np.cos(heading), -np.sin(heading)])
            up = _way(heading)
            sag = -up * r * 0.12
            plant.line(z + 3e-5, [place - right * r, place + sag, place + right * r], max(thick * 0.07, 0.006), dark * 0.7)
            for ring in range(s.get("rings", 1)):
                lift = -up * thick * (0.08 + 0.13 * ring)
                plant.line(z + 3e-5, [place - right * r + lift, place + sag + lift, place + right * r + lift], max(thick * 0.06, 0.005), node * (0.8 + 0.2 * (ring == 0)))
            # whorls of branches above the bare foot: two from a joint (one from the lowest), turning about
            if share < s.get("bare", 0.35) or rng.uniform() < 0.1:
                continue
            up_share = (share - s.get("bare", 0.35)) / (1.0 - s.get("bare", 0.35))
            for b in range(1 if up_share < 0.08 else 2):
                around = rng.uniform(0.0, 2.0 * np.pi)
                rise = rng.uniform(0.45, 0.85) - 0.25 * up_share
                reach = s["reach"] * tall * np.sin(np.pi * (0.18 + 0.82 * up_share)) ** 0.7 * (1.0 - 0.35 * up_share) * rng.uniform(0.7, 1.15)
                out = np.array([np.cos(rise) * np.cos(around), np.sin(rise), np.cos(rise) * np.sin(around)])
                _branch(plant, rng, place, z, out, reach, side * up_share, s, places, ways, lengths, widths)
        # the nodding top carries leaves all along it
        for k in range(int(tall * s.get("top_leaves", 4.0))):
            share = rng.uniform(0.82, 1.0)
            place, heading = _along(spine, angle, share)
            out = np.array([np.sin(heading) + rng.normal(0.0, 0.4), np.cos(heading) - 0.5, rng.normal(0.0, 0.6)])
            _spray(rng, np.array([place[0], place[1], z]) + rng.normal(0.0, 0.1, 3), out, s, places, ways, lengths, widths)
    _paint_leaves(plant, rng, np.array(places), np.array(ways), np.array(lengths), np.array(widths), s["leaves"], s.get("dense", 1.0))
    return plant


def _branch(plant, rng, start, z, out, reach, nod, s, places, ways, lengths, widths) -> None:
    """A thin branch from a culm's joint along `out` (3D), drooping at its end, with twigs and leaf sprays."""
    pieces = 5
    point = np.array([start[0], start[1], z])
    line = [point.copy()]
    way = out.copy()
    for k in range(pieces):
        way = way + np.array([nod * 0.08, -0.16, 0.0])   # it bows down under its leaves
        way /= np.linalg.norm(way)
        point = point + way * reach / pieces
        line.append(point.copy())
    line = np.array(line)
    colour = np.array(s["twig"], np.float64)
    plant.line(z + out[2] * reach * 0.3, line[:, :2], s.get("branch_wide", 0.012), colour)
    for k in range(int(reach * s.get("twigs", 5.0)) + 1):
        at = line[0] + (line[-1] - line[0]) * rng.uniform(0.25, 1.0)
        twig = out + rng.normal(0.0, 0.5, 3)
        twig[1] = twig[1] * 0.5 - 0.15
        twig /= np.linalg.norm(twig)
        end = at + twig * rng.uniform(0.15, 0.4)
        plant.line(at[2] + 1e-4, [at[:2], end[:2]], 0.005, colour * 1.05)
        _spray(rng, end, twig, s, places, ways, lengths, widths)


def _spray(rng, at, out, s, places, ways, lengths, widths) -> None:
    """A spray of slim leaves at a twig's end: they splay out and hang, like fingers held down."""
    side = np.sign(out[0] if out[0] != 0.0 else 1.0)
    for k in range(int(rng.integers(s.get("spray", (3, 7))[0], s.get("spray", (3, 7))[1] + 1))):
        places.append(at + rng.normal(0.0, s["leaf"] * 0.35, 3))
        ways.append(-np.pi / 2 + side * rng.uniform(0.2, 1.3) + rng.normal(0.0, 0.25))
        lengths.append(s["leaf"] * rng.uniform(0.7, 1.15))
        widths.append(s["leaf"] * s.get("narrow", 0.16) * rng.uniform(0.8, 1.2))


def _paint_leaves(plant, rng, places, ways, lengths, widths, colours, dense: float, shape: str = "lance", odd=None) -> None:
    """Small leaves at 3D places, each lit by how much of the rest stands between it and the sun (as a
    tree's crown is in wood.py). `ways` is each leaf's heading in the picture in radians from the +x axis,
    as wood's leaves are (so -pi/2 hangs straight down)."""
    if not len(places):
        return
    shade = _Shade(places, dense)
    lit = shade.light(places) * (0.4 + 0.6 * shade.facing(places))
    lit = np.clip(lit / max(np.percentile(lit, 97), 1e-6) + rng.normal(0.0, 0.07, len(places)), 0.0, 1.0)
    back = np.clip((shade.centre[2] - places[:, 2]) / shade.half[2], 0.0, 1.0)
    for n in np.argsort(places[:, 2] + rng.normal(0.0, 0.01, len(places))):
        colour = _tones(colours, lit[n]) * rng.normal(1.0, 0.05)
        if odd and rng.uniform() < odd[0]:
            colour = np.array(odd[1], np.float64) * (0.6 + 0.45 * lit[n])
        outline = _SHAPES[shape] * np.array([lengths[n], widths[n]])
        c, s = np.cos(ways[n]), np.sin(ways[n])
        plant.polygon(places[n, 2], outline @ np.array([[c, s], [-s, c]]) + places[n, :2], _far(colour, back[n]))


# ---- susuki ----

def susuki(rng: np.random.Generator, spec: dict) -> Plant:
    """Miscanthus: a fountain of long arching leaves, each with its white midrib (na_ground's bunch grass,
    told by `leaves`), and `stems` [fewest, most] flowering stems standing out of it with a few leaves up
    them and a plume at the top: a short axis with `racemes` silky racemes, close and upright when fresh
    (and reddish), spreading and nodding as they open, and ragged in winter."""
    s = _look(spec)
    plant = Plant()
    tufts = s.get("tufts", 1)
    for k in range(tufts):
        at = (0.0, 0.0) if tufts == 1 else ((k / (tufts - 1) - 0.5) * 2.0 * s.get("across", 0.5), rng.uniform(-0.2, 0.2))
        size = 1.0 if tufts == 1 else rng.uniform(0.7, 1.0)
        ng._tuft(plant, rng, s["leaves"], at, size)
        foot = s["leaves"]["foot"] * size
        stem = s["stem"]
        for _ in range(int(rng.integers(stem["count"][0], stem["count"][1] + 1) * size)):
            r = np.sqrt(rng.uniform(0.0, 1.0)) * 0.8
            around = rng.uniform(0.0, 2.0 * np.pi)
            x, z = np.cos(around) * r * foot, np.sin(around) * r * foot * 0.6
            lean = x / foot * stem.get("splay", 0.25) + rng.normal(0.0, stem.get("lean", 0.08))
            long = stem["height"] * size * rng.uniform(0.75, 1.05)
            lit = np.clip(0.6 - 0.25 * x / foot + 0.25 * z / foot + rng.normal(0.0, 0.1), 0.0, 1.0)
            here = z + at[1] + 1e-3
            bend = rng.normal(0.0, 0.08) + np.sign(lean) * stem.get("nod", 0.15) * rng.uniform(0.3, 1.2)
            low, high = (np.array(c, np.float64) * (0.78 + 0.3 * lit) for c in stem["colours"])
            spine, angle = _ribbon(plant, here, (x + at[0], -0.3 * (z + at[1])), lean, long, bend, stem.get("wide", 0.007), low, high, pieces=6, outline="stem", power=2.0)
            leaf_colours = s["leaves"]["colours"]
            side = rng.choice([-1.0, 1.0])
            for j in range(stem.get("leaves", 3)):   # a few leaves up the stem, arching off it
                share = 0.1 + 0.5 * (j + rng.uniform(0.0, 1.0)) / stem.get("leaves", 3)
                place, heading = _along(spine, angle, share)
                side = -side
                tone = _tones(leaf_colours, 0.3 + 0.6 * lit)
                _ribbon(plant, here + 1e-5 * (j + 1), place, heading + side * rng.uniform(0.25, 0.6), s["leaves"]["height"] * rng.uniform(0.45, 0.8), side * rng.uniform(0.8, 1.8),
                        s["leaves"]["wide"] * 0.9, _tones(leaf_colours, 0.2 * lit), tone, pieces=5, outline="blade", power=1.5, rib=np.array(s["leaves"].get("rib", (220, 224, 200))) * (0.7 + 0.3 * lit))
            _plume(plant, rng, here + 2e-4, spine, angle, s["plume"], lit)
    return plant


def _plume(plant, rng, z, spine, angle, p: dict, lit: float) -> None:
    tip, heading = spine[-1], float(angle[-1])
    axis = p["long"] * p.get("axis", 0.45)
    colour = np.array(p["colour"], np.float64) * (0.8 + 0.25 * lit)
    sheen = np.array(p["sheen"], np.float64) * (0.82 + 0.2 * lit)
    count = int(rng.integers(p["racemes"][0], p["racemes"][1] + 1))
    base = tip - _way(heading) * axis   # the racemes spring from the top part of the stem
    for k in range(count):
        share = k / max(count - 1, 1)
        start = base + _way(heading) * axis * share
        side = 1.0 if k % 2 else -1.0
        way = heading + side * p.get("open", 0.3) * rng.uniform(0.2, 1.0) * (1.2 - 0.6 * share)
        long = p["long"] * rng.uniform(0.6, 1.0) * (1.0 - 0.4 * share)
        bend = side * p.get("droop", 0.4) * rng.uniform(0.3, 1.3) + rng.normal(0.0, 0.1)
        line, line_angle = _ribbon(plant, z + 1e-5 * k, start, way, long, bend, p.get("body", 0.01), colour * 0.8, colour, pieces=4, outline="lance")
        for j in range(p.get("hairs", 9)):   # the silky hairs: wisps along the raceme, catching the light
            place, here = _along(line, line_angle, rng.uniform(0.1, 1.0))
            hair = here + rng.normal(0.0, p.get("fluff", 0.35))
            tone = sheen if rng.uniform() < 0.35 + 0.5 * lit else colour
            plant.line(z + 1e-5 * k + 1e-6, [place, place + _way(hair) * p.get("hair", 0.035) * rng.uniform(0.6, 1.2)], p.get("hair_wide", 0.006), tone * rng.normal(1.0, 0.04))


# ---- rice ----

def paddy(rng: np.random.Generator, spec: dict) -> Plant:
    """A strip of a rice field seen from the side of its rows: `rows` rows `row` metres apart, a hill every
    `spacing` metres along each over `across` metres either side of the middle. Each hill is na_ground's
    bunch grass (`hill`). The water lies round their feet, pale with the sky, the hills dark in it."""
    s = _look(spec)
    plant = Plant()
    across, rows, apart = s["across"], s["rows"], s["row"]
    zs = (np.arange(rows) - (rows - 1) * 0.5) * apart
    water = s.get("water")
    if water:
        near, far = -0.3 * zs[-1] - 0.06, -0.3 * zs[0] + 0.03
        ends = np.linspace(0.0, 1.0, 9)
        left = [(-across - 0.12 - 0.08 * np.sin(np.pi * e) + rng.normal(0.0, 0.02), near + (far - near) * e) for e in ends]
        right = [(across + 0.12 + 0.08 * np.sin(np.pi * e) + rng.normal(0.0, 0.02), far + (near - far) * e) for e in ends]
        plant.polygon(zs[0] - 1.0, left + right, water[0])
        for n, z in enumerate(zs):   # a darker band of the hills' own reflection just in front of each row
            plant.polygon(zs[0] - 0.9 + 0.01 * n, [(-across, -0.3 * z - 0.005), (across, -0.3 * z - 0.005), (across, -0.3 * z - apart * 0.22), (-across, -0.3 * z - apart * 0.22)], water[1])
    for n, z in enumerate(zs):
        count = int(2.0 * across / s["spacing"]) + 1
        start = -across + (2.0 * across - (count - 1) * s["spacing"]) * 0.5 + rng.normal(0.0, 0.03)
        for k in range(count):
            x = start + k * s["spacing"] + rng.normal(0.0, 0.015)
            size = rng.uniform(0.88, 1.05) * (1.0 - 0.12 * abs(x / across) ** 4)
            ng._tuft(plant, rng, s["hill"], (x, z + rng.normal(0.0, 0.02)), size, shade=0.35 * (rows - 1 - n) / max(rows - 1, 1))
            if water:
                foot = -0.3 * z
                for j in range(5):   # its reflection, a few dark strokes down into the water
                    dx = rng.normal(0.0, 0.03)
                    plant.line(zs[0] - 0.8, [(x + dx, foot - 0.006), (x + dx * 1.6, foot - rng.uniform(0.03, 0.07))], 0.008, water[2])
    return plant


# ---- tea ----

def hedge(rng: np.random.Generator, spec: dict) -> Plant:
    """Clipped hedge rows (tea): each is a long round-backed hump `high` metres high and `wide` across, its
    skin a close mat of small glossy leaves lit by the sun, the clipped top paler with new leaf. `along`
    "x": the rows run across the picture, one behind another `apart` metres; "z": they run away from the
    eye, side by side, and are seen end on. Under the skin's edge at the foot the dark stems show."""
    s = _look(spec)
    plant = Plant()
    high, half = s["high"], s["wide"] * 0.5
    rows = s["rows"]
    end_on = s.get("along", "x") == "z"
    length = s["length"]
    pieces = []
    for n in range(rows):
        if end_on:
            centre = np.array([(n - (rows - 1) * 0.5) * s["apart"] + rng.normal(0.0, 0.05), 0.0, -length * 0.5])
        else:
            centre = np.array([rng.normal(0.0, 0.2), 0.0, -n * s["apart"]])
        pieces.append((centre, length * rng.uniform(0.92, 1.05), high * rng.uniform(0.94, 1.05), half * rng.uniform(0.95, 1.05)))
    places, normals = [], []
    power = s.get("square", 3.0)   # how flat-topped the clipped back is
    for centre, long, tall, wide in pieces:
        count = int(s.get("leaves", 1500) * long * (tall + wide))
        u = rng.uniform(-0.5, 0.5, count) * long                   # along the row
        theta = rng.uniform(0.0, np.pi, count)                     # round its back, from one foot to the other
        c, si = np.cos(theta), np.sin(theta)
        across = wide * np.sign(c) * np.abs(c) ** (2.0 / power)
        up = tall * np.abs(si) ** (2.0 / power)
        end = np.clip((np.abs(u) - (long * 0.5 - wide)) / wide, 0.0, 1.0)   # the rounded ends
        squeeze = np.sqrt(np.clip(1.0 - end ** 2, 0.0, 1.0))
        across, up = across * squeeze, up * (0.75 + 0.25 * squeeze)
        normal_a, normal_u = np.sign(c) * np.abs(c) ** (2.0 - 2.0 / power) / wide, np.abs(si) ** (2.0 - 2.0 / power) / tall
        normal_l = np.sign(u) * end * 1.2 / wide
        if end_on:
            p = np.stack([centre[0] + across, up, centre[2] + u], axis=1)
            nrm = np.stack([normal_a, normal_u, normal_l], axis=1)
        else:
            p = np.stack([centre[0] + u, up, centre[2] + across], axis=1)
            nrm = np.stack([normal_l, normal_u, normal_a], axis=1)
        nrm /= np.linalg.norm(nrm, axis=1, keepdims=True)
        keep = (nrm[:, 2] > -0.1) & (p[:, 1] > s.get("skirt", 0.12) * tall)   # only the side toward the eye, and not the bare foot
        places.append(p[keep] + nrm[keep] * rng.uniform(-0.02, 0.0, (int(keep.sum()), 1)))
        normals.append(nrm[keep])
        # the dark under the skirt, and the stems in it
        foot = np.array([centre[0], -0.3 * (centre[2] + (long * 0.5 if end_on else wide) * 0.85)])   # the near edge of its foot
        if end_on:
            plant.polygon(centre[2] + long * 0.5 - wide * 0.4, [foot + (-wide * 0.85, 0.0), foot + (wide * 0.85, 0.0), foot + (wide * 0.8, s.get("skirt", 0.12) * tall * 1.6), foot + (-wide * 0.8, s.get("skirt", 0.12) * tall * 1.6)], s["stems"])
            for k in range(7):
                x = rng.uniform(-0.75, 0.75) * wide
                plant.line(centre[2] + long * 0.5 - wide * 0.39, [foot + (x, 0.0), foot + (x * 1.15, s.get("skirt", 0.12) * tall * 1.5)], 0.02, np.array(s["stems"]) * 1.6)
        else:
            plant.polygon(centre[2] + wide * 0.2, [foot + (-long * 0.47, 0.0), foot + (long * 0.47, 0.0), foot + (long * 0.45, s.get("skirt", 0.12) * tall * 1.6), foot + (-long * 0.45, s.get("skirt", 0.12) * tall * 1.6)], s["stems"])
            for k in range(int(long * 4)):
                x = rng.uniform(-0.46, 0.46) * long
                plant.line(centre[2] + wide * 0.21, [foot + (x, 0.0), foot + (x + rng.normal(0.0, 0.04), s.get("skirt", 0.12) * tall * 1.5)], 0.02, np.array(s["stems"]) * 1.6)
    places, normals = np.concatenate(places), np.concatenate(normals)
    sun = np.clip(normals @ SUN, 0.0, 1.0)
    sky = 0.5 + 0.5 * normals[:, 1]
    lit = np.clip(0.75 * sun + 0.35 * sky - 0.18 + rng.normal(0.0, 0.05, len(places)), 0.0, 1.0)
    fresh = normals[:, 1] > s.get("flush_from", 0.8)
    order = np.argsort(places[:, 2] + rng.normal(0.0, 0.004, len(places)))
    size = s.get("leaf", 0.035)
    for n in order:
        colours = s["flush"] if fresh[n] and rng.uniform() < s.get("flush_share", 0.85) else s["colours"]
        colour = _tones(colours, lit[n]) * rng.normal(1.0, 0.05)
        if rng.uniform() < 0.05 * lit[n]:   # glossy leaves throw back the sky
            colour = np.minimum(colour * 1.25 + 25.0, 255.0)
        at = places[n, :2] + np.array([0.0, -0.3 * places[n, 2]])
        plant.disc(places[n, 2], at, size * rng.uniform(0.7, 1.15), colour, sides=6, squash=rng.uniform(0.45, 0.8), turn=rng.uniform(0.0, np.pi))
    fan = s.get("fan")   # [height]: a frost fan on its pole, as Shizuoka's tea fields have
    if fan:
        x = rng.uniform(-0.3, 0.3) * length if not end_on else 0.5 * s["apart"]
        z = -s["apart"] * 0.5 if not end_on else 0.0
        foot = np.array([x, -0.3 * z])
        plant.line(z, [foot, foot + (0.0, fan)], 0.09, (118, 120, 120))
        plant.line(z + 1e-4, [foot + (-0.02, 0.0), foot + (-0.02, fan)], 0.03, (170, 172, 170))
        hub = foot + (0.0, fan + 0.05)
        plant.disc(z + 2e-4, hub + (0.12, 0.0), 0.16, (176, 178, 176), sides=10, squash=0.7)
        plant.disc(z + 3e-4, hub + (0.33, 0.0), 0.06, (60, 62, 64), sides=8)
        for k in (-1.0, 1.0):
            plant.polygon(z + 4e-4, [hub + (0.36, 0.0), hub + (0.42, 0.5 * k), hub + (0.48, 0.48 * k), hub + (0.4, 0.0)], (196, 198, 196))
    return plant


# ---- kudzu ----

def kudzu(rng: np.random.Generator, spec: dict) -> Plant:
    """Kudzu over what it has buried, as it grows on a Japanese roadside: never a clean dome. `trees` [fewest,
    most] small trees and `shrubs` [fewest, most] bushes over `across` metres either side of the middle, and
    between them a low sprawl of vine over the ground. Each buried thing is a lumpy heap of `lumps` [fewest,
    most] uneven bulges of every size (a tree's crown, its leaning limbs, a bush beneath), so no two heaps
    have one outline; from a tree's crown the vine hangs in a ragged, folded curtain whose hem is torn high
    in places and that is holed, so the dark inside and the buried trunk and limbs show through. Leaves stand
    off the heap by uneven amounts and some are flung out loose; patches differ in colour (new growth, old
    and sun-scorched leaves); bare vine tips and leafy runners reach up and out of the tops and sides; a dead
    limb of the buried tree may stick out bare. (Jim, 2026-12-08: "I need all the topiary replaced by
    natural versions": the first kudzu was smooth balls on smooth curtains.)"""
    s = _look(spec)
    plant = Plant()
    across = s["across"]
    deep = s.get("deep", 1.5)
    lumps = s.get("lumps", (4, 9))
    blobs = []     # (owner, centre xyz, radii xyz, tint)
    trees = []     # (owner, x, z, tall, crown low, rx, rz, phase, trunk lean)

    def tint():
        return np.array([rng.normal(1.0, 0.06), rng.normal(1.0, 0.07), rng.normal(1.0, 0.1)]) * rng.uniform(0.85, 1.12)

    owner = 0
    count = int(rng.integers(s["trees"][0], s["trees"][1] + 1))
    xs = (np.arange(count) + rng.uniform(0.15, 0.85, count)) / count * 2.0 - 1.0 if count > 1 else np.array([rng.uniform(-0.3, 0.3)])
    for x in xs:
        x = x * across * 0.8
        z = rng.uniform(-0.6, 0.6) * deep
        tall = rng.uniform(*s["tall"]) * rng.uniform(0.75, 1.1)
        rx = tall * rng.uniform(0.22, 0.4)
        rz = rx * rng.uniform(0.7, 1.0)
        lean = rng.normal(0.0, 0.25)
        top = np.array([x + lean * tall * 0.5, tall, z])
        low = tall * rng.uniform(0.45, 0.65)
        # the crown: bulges of all sizes round the tree's top, one side often higher, one limb often reaching out
        for k in range(int(rng.integers(*lumps))):
            size = rx * rng.uniform(0.3, 0.75)
            cy = low + rng.uniform(0.1, 0.75) * (tall - low)
            ry = max(size * rng.uniform(0.55, 1.0), cy - low + 0.12 * rx)   # every bulge reaches down into the curtain: no crown floats
            c = np.array([top[0] + rng.normal(0.0, rx * 0.5), cy, z + rng.normal(0.0, rz * 0.35)])
            blobs.append((owner, c, np.array([size * rng.uniform(0.8, 1.35), ry, size * rng.uniform(0.7, 1.1)]), tint()))
        if rng.uniform() < 0.7:   # a limb reaching out sideways, draped
            side = rng.choice([-1.0, 1.0])
            for k in range(int(rng.integers(2, 4))):
                size = rx * rng.uniform(0.25, 0.45)
                c = np.array([top[0] + side * rx * (0.7 + 0.3 * k), low * rng.uniform(0.8, 1.05) - size * 0.4 * k, z + rng.normal(0.0, rz * 0.3)])
                blobs.append((owner, c, np.array([size * 1.1, size * 0.75, size]), tint()))
                blobs.append((owner, c - np.array([0.0, size * 0.9, 0.0]), np.array([size * 0.75, size * 1.1, size * 0.8]), tint()))   # and the vine sagging from it
        trees.append((owner, x, z, tall, low, rx, rz, rng.uniform(0.0, 6.3), lean))
        owner += 1
    for _ in range(int(rng.integers(s["shrubs"][0], s["shrubs"][1] + 1))):
        x, z = rng.uniform(-1.0, 1.0) * across, rng.uniform(-0.2, 1.0) * deep
        tall = rng.uniform(*s["low"])
        for k in range(int(rng.integers(2, 6))):
            size = tall * rng.uniform(0.35, 0.8)
            c = np.array([x + rng.normal(0.0, tall * 0.6), size * rng.uniform(0.2, 0.7), z + rng.normal(0.0, tall * 0.3)])
            blobs.append((owner, c, np.array([size * rng.uniform(0.9, 1.6), size * rng.uniform(0.6, 1.0), size * rng.uniform(0.7, 1.1)]), tint()))
        owner += 1
    for _ in range(int(rng.integers(*s.get("sprawl", (4, 8))))):   # the low mat of vine over the ground between
        size = rng.uniform(0.25, 0.6)
        c = np.array([rng.uniform(-1.05, 1.05) * across, size * rng.uniform(-0.2, 0.3), rng.uniform(0.0, 1.0) * deep])
        blobs.append((owner, c, np.array([size * rng.uniform(1.5, 3.0), size, size * rng.uniform(1.0, 1.6)]), tint()))
        owner += 1

    def in_blobs(p, skip):
        hit = np.zeros(len(p), bool)
        for k, (who, c, r, _) in enumerate(blobs):
            if k != skip:
                hit |= (((p - c) / r) ** 2).sum(axis=1) < 0.95
        return hit

    def in_curtain(p, skip):
        hit = np.zeros(len(p), bool)
        for who, x, z, tall, low, rx, rz, phase, lean in trees:
            if who == skip:
                continue
            d = p - np.array([x, 0.0, z])
            r = _curtain(d[:, 1] / low, np.arctan2(d[:, 2] / rz, d[:, 0] / rx), phase)
            hit |= (d[:, 1] < low) & ((d[:, 0] / rx) ** 2 + (d[:, 2] / rz) ** 2 < (r * 0.95) ** 2)
        return hit

    places, normals, tints = [], [], []
    density = s.get("density", 26.0)
    for k, (who, c, r, t) in enumerate(blobs):
        many = int(density * np.pi * (r[0] * r[1] + r[1] * r[2] + r[0] * r[2]) * 1.4)
        around = rng.uniform(-0.4, np.pi + 0.4, many)
        up = np.arcsin(rng.uniform(-1.0, 1.0, many))   # the whole of the near half, underside too
        d = np.stack([np.cos(around) * np.cos(up), np.sin(up), np.sin(around) * np.cos(up)], axis=1)
        ways = rng.normal(0.0, 1.0, (4, 3))
        bumps = sum(np.sin(d @ w * rng.uniform(2.5, 5.0) + rng.uniform(0.0, 6.3)) for w in ways) / 4.0   # a lumpy skin, not a ball
        p = c + d * r * (1.0 + s.get("lumpy", 0.22) * bumps[:, None])
        nrm = d / r
        nrm /= np.linalg.norm(nrm, axis=1, keepdims=True)
        keep = ~in_blobs(p, k) & (p[:, 1] > -0.02)   # the crown's underside keeps its leaves, so no dark saucer shows under it
        places.append(p[keep])
        normals.append(nrm[keep])
        tints.append(np.repeat(t[None, :], int(keep.sum()), axis=0))
    for who, x, z, tall, low, rx, rz, phase, lean in trees:   # the curtain under the crown, torn and holed
        many = int(density * np.pi * (rx + rz) * 0.5 * low * 1.2)
        around = rng.uniform(-0.4, np.pi + 0.4, many)
        h = rng.uniform(0.0, 1.0, many)
        r = _curtain(h, around, phase)
        q = np.stack([x + np.cos(around) * r * rx, h * low * 1.15, z + np.sin(around) * r * rz], axis=1)
        m = np.stack([np.cos(around) / rx, 0.25 * (1.0 - h) ** 3 + 0.05, np.sin(around) / rz], axis=1)
        m /= np.linalg.norm(m, axis=1, keepdims=True)
        hem = 0.5 * low * np.clip(np.sin(around * rng.uniform(2.0, 4.0) + phase) + rng.uniform(-0.4, 0.3), 0.0, 1.0)   # torn high in places
        holes = (np.sin(around * rng.uniform(7.0, 12.0) + phase * 3.0) * np.sin(h * rng.uniform(6.0, 10.0) + phase) + 0.3 * np.sin(around * 19.0 + h * 13.0)) > rng.uniform(0.7, 0.9)   # small, odd-shaped holes
        keep = (q[:, 1] > hem) & ~holes & ~in_blobs(q, -1) & ~in_curtain(q, who)
        places.append(q[keep])
        normals.append(m[keep])
        tints.append(np.repeat(tint()[None, :], int(keep.sum()), axis=0))
    places, normals, tints = np.concatenate(places), np.concatenate(normals), np.concatenate(tints)
    places = places + normals * rng.uniform(-0.08, 0.2, (len(places), 1))   # leaves stand off the heap by uneven amounts
    loose = rng.uniform(0.0, 1.0, len(places)) < s.get("loose", 0.06)   # and some are flung out on runners
    places[loose] += normals[loose] * rng.uniform(0.15, 0.5, (int(loose.sum()), 1)) + np.array([0.0, 0.1, 0.0])
    shade = _Shade(places, s.get("dense", 1.4))
    lit = shade.light(places) * (0.35 + 0.65 * np.clip(normals @ SUN * 0.5 + 0.5, 0.0, 1.0))
    lit = np.clip(lit / max(np.percentile(lit, 96), 1e-6) + rng.normal(0.0, 0.09, len(places)), 0.0, 1.0)
    vine = np.array(s.get("vine", (96, 84, 52)), np.float64)
    bark = np.array(s.get("bark", (62, 52, 40)), np.float64)
    # the dark inside of each heap, so a gap shows shadow and not the sky
    under = _tones(s["colours"], 0.06)
    ring = np.linspace(0.0, 2.0 * np.pi, 25)[:-1]
    for who, c, r, t in blobs:
        wob = 0.72 + 0.06 * np.sin(ring * 3.0 + c[0] * 5.0)   # well inside the leaves, so no dark rim shows
        pts = np.stack([c[0] + np.cos(ring) * r[0] * wob, np.maximum(c[1] + np.sin(ring) * r[1] * wob, 0.0)], axis=1)
        plant.polygon(c[2] - r[2] * 0.3, pts, under)
    for who, x, z, tall, low, rx, rz, phase, lean in trees:
        hh = np.linspace(0.0, 1.0, 12)
        edge = _curtain(hh, 0.0, phase) * rx * 0.7   # kept inside the leaves, so it never shows as a straight dark edge
        plant.polygon(z - rz * 0.3, np.concatenate([np.stack([x + edge, hh * low], axis=1), np.stack([x - edge[::-1], hh[::-1] * low], axis=1)]), under)
        # the buried tree's trunk and limbs, seen where the curtain is holed or torn
        foot, crown = np.array([x, 0.0]), np.array([x + lean * tall * 0.5, low])
        plant.line(z - rz * 0.25, [foot, (foot + crown) * 0.5 + (rng.normal(0.0, 0.1), 0.0), crown], max(0.06, rx * 0.12), bark * 0.55)
        for _ in range(int(rng.integers(2, 4))):
            way = rng.uniform(-1.0, 1.0)
            start = foot + (crown - foot) * rng.uniform(0.4, 0.9)
            plant.line(z - rz * 0.24, [start, start + (way * rx * 0.8, rx * rng.uniform(0.3, 0.8))], max(0.03, rx * 0.06), bark * 0.5)
        if rng.uniform() < s.get("dead_limb", 0.4):   # a dead limb of the buried tree poking out bare
            side = rng.choice([-1.0, 1.0])
            start = crown + (side * rx * 0.5, rng.uniform(0.0, 0.3) * (tall - low))
            tip = start + (side * rng.uniform(0.5, 1.1), rng.uniform(0.2, 0.9))
            plant.line(z + rz * 0.5, [start, (start + tip) * 0.5 + (0.0, 0.08), tip], 0.04, bark)
            plant.line(z + rz * 0.5 + 1e-4, [(start + tip) * 0.5, (start + tip) * 0.5 + (side * 0.25, 0.3)], 0.02, bark * 1.1)
    # bare vine tips and leafy runners reaching up and out of the heaps
    for who, c, r, t in blobs:
        if c[1] + r[1] < 0.6:
            continue
        for _ in range(int(rng.integers(*s.get("tips", (0, 4))))):
            th = rng.uniform(0.15, np.pi - 0.15)
            start = np.array([c[0] + np.cos(th) * r[0] * 0.95, c[1] + np.sin(th) * r[1] * 0.95])
            outward = np.pi / 2 - th
            line, line_angle = _ribbon(plant, c[2] + r[2] * 0.8, start, outward * 0.8 + rng.normal(0.0, 0.3), rng.uniform(0.3, 1.4), rng.normal(0.0, 1.8), 0.012, vine * 0.8, vine, pieces=7, outline="stem")
            for j in range(int(rng.integers(0, 4))):
                at, _ = _along(line, line_angle, rng.uniform(0.15, 0.8))
                _trefoil(plant, rng, c[2] + r[2] * 0.8 + 1e-4, at, s["leaf"] * rng.uniform(0.45, 0.8), _tones(s["colours"], rng.uniform(0.5, 0.85)), rng.uniform(-np.pi, np.pi))
    for who, x, z, tall, low, rx, rz, phase, lean in trees:   # strings of leaves hanging from the crown's edges
        for _ in range(int(rng.integers(*s.get("strings", (2, 6))))):
            side = rng.choice([-1.0, 1.0])
            start = np.array([x + side * rx * rng.uniform(0.75, 1.15), low * rng.uniform(0.9, 1.1)])
            drop = rng.uniform(0.3, 0.9) * low
            front = z + rz * rng.uniform(0.2, 0.7)
            plant.line(front, [start, start + (side * rng.uniform(0.0, 0.25), -drop)], 0.01, vine * 0.7)
            for j in range(int(drop * 5)):
                at = start + (side * 0.1, -drop * rng.uniform(0.05, 1.0))
                _trefoil(plant, rng, front + 1e-4 * j, at + rng.normal(0.0, 0.05, 2), s["leaf"] * rng.uniform(0.6, 0.9), _tones(s["colours"], rng.uniform(0.25, 0.6)), rng.normal(-np.pi / 2, 0.5))
    order = np.argsort(places[:, 2] + rng.normal(0.0, 0.03, len(places)))
    flowers = s.get("flowers")
    old = np.array(s.get("old", (120, 122, 52)), np.float64)
    for n in order:
        colour = _tones(s["colours"], lit[n]) * tints[n] * rng.normal(1.0, 0.06)
        roll = rng.uniform()
        if roll < s.get("pale", 0.06):   # a leaf turned over by the wind shows its silvery underside
            colour = np.array((158, 176, 130), np.float64) * (0.7 + 0.35 * lit[n])
        elif roll < s.get("pale", 0.06) + s.get("scorched", 0.05):   # an old leaf, yellowed or scorched
            colour = old * (0.6 + 0.5 * lit[n]) * rng.uniform(0.85, 1.15)
        colour = _far(np.clip(colour, 0.0, 255.0), np.clip(-places[n, 2] / max(deep, 1e-6), 0.0, 1.0) * 0.5)
        at = places[n, :2]
        hang = -np.pi / 2 + normals[n, 0] * 0.9 + rng.normal(0.0, 0.6)   # leaves hang on their stalks, tipped out from the heap
        _trefoil(plant, rng, places[n, 2], at, s["leaf"] * rng.uniform(0.65, 1.25), colour, hang)
        if flowers and normals[n, 1] > 0.0 and rng.uniform() < flowers[0] * lit[n]:   # an upright raceme of purple-red pea flowers
            way = rng.normal(0.0, 0.3)
            base = at + _way(way) * 0.04
            for j in range(7):
                plant.disc(places[n, 2] + 1e-4, base + _way(way) * 0.035 * j, 0.03 * (1.0 - 0.07 * j), np.array(flowers[1 + j % 2], np.float64) * (0.75 + 0.3 * lit[n]), sides=6, squash=0.8)
    return plant


def _curtain(h, around, phase):
    """How far out the curtain under a buried tree's crown hangs at height share h, as a share of the
    crown's half width: drawn in under the crown's edge, flaring out over the ground, deeply folded."""
    return (0.78 + 0.35 * (1.0 - np.clip(h, 0.0, 1.0)) ** 4) * (1.0 + 0.14 * np.sin(around * 5.0 + phase) + 0.08 * np.sin(around * 11.0 + phase * 2.0) + 0.05 * np.sin(around * 23.0 + phase * 3.0))


def _trefoil(plant, rng, z, at, size, colour, hang) -> None:
    """A kudzu leaf: three broad leaflets, the middle one straight on from the stalk, the side ones lopsided."""
    colour = np.asarray(colour, np.float64)
    for k, (off, scale, tone) in enumerate(((0.0, 1.0, 1.0), (-1.35, 0.85, 0.9), (1.35, 0.85, 0.94))):
        way = hang + off * rng.uniform(0.8, 1.1)
        base = np.asarray(at) + _way(hang) * size * 0.12 * (k > 0)
        _leaf(plant, z + 1e-6 * (k == 0), base, way, size * scale, size * scale * 0.82, colour * tone, "oval")


# ---- the high meadows ----

def _daylily(plant, rng, z, foot, s, lit) -> None:
    """Nikko kisuge: arching strap leaves from the foot, a bare scape with a few orange-yellow trumpets and
    buds at its top, the flowers facing out."""
    for k in range(int(rng.integers(4, 8))):
        lean = rng.normal(0.0, 0.5)
        _ribbon(plant, z - 1e-3, foot, lean, s["leaf"] * rng.uniform(0.6, 1.0), np.sign(lean) * rng.uniform(0.6, 1.4), 0.016, _tones(s["leaves"], 0.25), _tones(s["leaves"], 0.4 + 0.5 * lit), pieces=5, outline="strap")
    long = s["height"] * rng.uniform(0.7, 1.05)
    spine, angle = ng._stalk(plant, rng, z, foot, long, 0.007, [(70, 100, 50), (120, 150, 80)], 0.1, 0.15, lit)
    top, heading = spine[-1], float(angle[-1])
    yellow = np.array(s["flower"], np.float64) * (0.8 + 0.22 * lit)
    for k in range(int(rng.integers(2, 5))):
        side = rng.choice([-1.0, 1.0])
        out = top + _way(heading + side * rng.uniform(0.3, 1.0)) * rng.uniform(0.02, 0.06)
        plant.line(z + 1e-5, [top, out], 0.004, (100, 130, 60))
        if rng.uniform() < 0.3:   # a bud
            plant.disc(z + 2e-5, out + _way(heading + side * 0.4) * 0.025, 0.009, (190, 170, 70), sides=6, squash=3.0, turn=-(heading + side * 0.4))
            continue
        face = heading + side * rng.uniform(0.6, 1.4)   # a trumpet looking out and a little up
        throat = out + _way(face) * 0.03
        plant.polygon(z + 2e-5, [out + _way(face + 1.57) * 0.006, throat + _way(face + 1.57) * 0.02, throat - _way(face + 1.57) * 0.02, out - _way(face + 1.57) * 0.006], yellow * 0.86)
        for j in range(5):   # the six tepals flaring back from the mouth
            way = face + (j / 4.0 - 0.5) * 2.4
            _leaf(plant, z + 3e-5 + 1e-6 * j, throat - _way(face) * 0.006, way, s.get("tepal", 0.042) * rng.uniform(0.85, 1.1), 0.018, yellow * (0.92 + 0.08 * (j % 2)), "petal")
        plant.disc(z + 4e-5, throat, 0.006, np.array((214, 120, 30)) * (0.8 + 0.2 * lit), sides=6)


def _geranium(plant, rng, z, foot, s, lit) -> None:
    """Hakusan furo: a forking leafy stem with hand-shaped leaves and open pink-purple flowers of five petals."""
    long = s["height"] * rng.uniform(0.6, 1.05)
    spine, angle = ng._stalk(plant, rng, z, foot, long, 0.005, [(80, 90, 50), (130, 120, 80)], 0.15, 0.3, lit)
    for k in range(int(rng.integers(3, 6))):
        at, heading = _along(spine, angle, rng.uniform(0.15, 0.75))
        end = at + _way(heading + rng.choice([-1.0, 1.0]) * rng.uniform(0.5, 1.1)) * rng.uniform(0.03, 0.08)
        plant.line(z, [at, end], 0.003, (90, 110, 60))
        ng._palm_leaf(plant, rng, z + 1e-5, end, s["leaf"] * rng.uniform(0.8, 1.2), s["leaves"], lit, fingers=7)
    heads = [(spine[-1], float(angle[-1]))]
    for k in range(int(rng.integers(1, 4))):
        at, heading = _along(spine, angle, rng.uniform(0.7, 0.95))
        heads.append((at + _way(heading + rng.choice([-1.0, 1.0]) * rng.uniform(0.4, 0.9)) * rng.uniform(0.04, 0.1), heading))
    for at, heading in heads:
        plant.line(z, [spine[int(len(spine) * 0.8)], at], 0.003, (100, 110, 70))
        face = rng.uniform(0.35, 1.0)
        tone = np.array(s["flower"][int(rng.integers(len(s["flower"])))], np.float64) * (0.8 + 0.22 * lit)
        turn = rng.uniform(0.0, 2.0 * np.pi)
        for j in range(5):
            around = turn + j * 2.0 * np.pi / 5.0
            out = np.array([np.cos(around), np.sin(around) * face])
            _leaf(plant, z + 2e-5 + 1e-6 * j, at, np.arctan2(out[0], out[1]), s.get("petal", 0.022) * np.hypot(*out), 0.016, tone * (0.9 + 0.1 * np.sin(around)), "petal")
        plant.disc(z + 3e-5, at, 0.004, tone * 0.6, sides=5)


def _anemone(plant, rng, z, foot, s, lit) -> None:
    """Hakusan ichige: a stem with a ruff of cut leaves and a few white flowers on stalks above it."""
    long = s["height"] * rng.uniform(0.7, 1.05)
    spine, angle = ng._stalk(plant, rng, z, foot, long * 0.65, 0.004, [(70, 100, 50), (110, 140, 80)], 0.12, 0.2, lit)
    ng._palm_leaf(plant, rng, z + 1e-5, spine[-1], s["leaf"], s["leaves"], lit, fingers=6)
    for k in range(int(rng.integers(1, 4))):
        stalk, stalk_angle = _ribbon(plant, z + 2e-5, spine[-1], float(angle[-1]) + rng.normal(0.0, 0.35), long * 0.4 * rng.uniform(0.7, 1.1), rng.normal(0.0, 0.3), 0.003, (80, 110, 60), (120, 150, 90), pieces=3, outline="stem")
        ng._daisy(plant, rng, z + 3e-5, stalk[-1], 6, 0.016, [(250, 250, 244), (240, 242, 236)], 0.006, [(170, 170, 60), (230, 220, 90)], rng.uniform(0.4, 1.0), lit=lit)


def _chinguruma(plant, rng, z, foot, s, lit) -> None:
    """Chinguruma: a creeping dwarf shrub, a mat of small glossy cut leaves with white cups of five petals
    on short stalks, or after flowering the pink feathery seed heads it is named for (a child's pinwheel)."""
    foot = np.asarray(foot, np.float64)
    for k in range(40):
        at = foot + (rng.normal(0.0, s.get("spread", 0.09)), rng.uniform(0.0, 0.05))
        _leaf(plant, z + rng.normal(0.0, 0.01), at, rng.uniform(-1.6, 1.6), 0.035, 0.016, _tones(s["leaves"], np.clip(lit * 0.6 + at[1] / 0.08 * 0.4 + rng.normal(0.0, 0.1), 0.0, 1.0)), "oval")
    for k in range(int(rng.integers(3, 7))):
        start = foot + (rng.normal(0.0, s.get("spread", 0.09) * 0.8), 0.03)
        end = start + _way(rng.normal(0.0, 0.25)) * rng.uniform(0.04, 0.1)
        plant.line(z + 0.02, [start, end], 0.003, (110, 90, 60))
        if s.get("seed"):
            for j in range(12):   # the feathery plumes, twisting out from the middle
                plant.line(z + 0.02 + 1e-5, [end, end + _way(j * 0.52 + rng.normal(0.0, 0.15)) * rng.uniform(0.018, 0.028)], 0.003, np.array((220, 170, 180)) * (0.8 + 0.2 * lit))
            continue
        turn = rng.uniform(0.0, 1.3)
        for j in range(5):
            around = turn + j * 2.0 * np.pi / 5.0
            out = np.array([np.cos(around), np.sin(around) * 0.7])
            _leaf(plant, z + 0.02 + 1e-5 * (j + 1), end, np.arctan2(out[0], out[1]), 0.013 * np.hypot(*out), 0.013, np.array((250, 250, 244)) * (0.82 + 0.18 * lit), "petal")
        plant.disc(z + 0.02 + 1e-4, end, 0.004, (230, 200, 60), sides=6)


def _cotton(plant, rng, z, foot, s, lit) -> None:
    """Cotton sedge: a wiry stalk with one white tuft on it."""
    long = s["height"] * rng.uniform(0.7, 1.05)
    spine, angle = _ribbon(plant, z, foot, rng.normal(0.0, 0.12), long, rng.normal(0.0, 0.2), 0.003, (100, 110, 60), (160, 160, 100), pieces=4, outline="stem")
    ng._head(plant, rng, z + 1e-4, spine, angle, {"kind": "cotton", "colour": (252, 252, 248), "wide": 0.018}, lit)


_MEADOW = {"daylily": _daylily, "geranium": _geranium, "anemone": _anemone, "chinguruma": _chinguruma, "cotton": _cotton}


def meadow(rng: np.random.Generator, spec: dict) -> Plant:
    """A patch of alpine meadow: some grass and sedge for a floor (`grass`, na_ground's bunch grass, in
    `grass_tufts` bunches), and `stems` lists the flowers in it: [which of _MEADOW, fewest, most, settings],
    standing along `across` metres either side of the middle."""
    s = _look(spec)
    plant = Plant()
    across, deep = s.get("across", 0.5), s.get("deep", 0.2)
    for _ in range(s.get("grass_tufts", 4)):
        x = rng.uniform(-0.85, 0.85) * across
        ng._tuft(plant, rng, s["grass"], (x, rng.uniform(-1.0, 0.6) * deep), 1.0 - 0.4 * abs(x / across) ** 2)
    floor = s.get("floor")   # [how many, height, leaf size]: the low leaves of everything, hand-shaped and cut, filling the gaps
    if floor:
        for _ in range(floor[0]):
            x = np.clip(rng.normal(0.0, 0.45), -0.95, 0.95) * across
            z = rng.uniform(-1.0, 1.0) * deep
            lit = np.clip(0.5 + 0.25 * z / deep + rng.normal(0.0, 0.12), 0.0, 1.0)
            spine, _ = _ribbon(plant, z, (x, -0.3 * z), rng.normal(0.0, 0.5), floor[1] * rng.uniform(0.3, 1.0) * (1.0 - 0.5 * abs(x / across) ** 2), rng.normal(0.0, 0.4), 0.003, _tones(HERB_GREEN, 0.2), _tones(HERB_GREEN, 0.45), pieces=3, outline="stem")
            ng._palm_leaf(plant, rng, z + 1e-5, spine[-1], floor[2] * rng.uniform(0.7, 1.2), HERB_GREEN, lit, fingers=int(rng.integers(5, 8)))
    for name, fewest, most, told in s["stems"]:
        for _ in range(int(rng.integers(fewest, most + 1))):
            x = np.clip(rng.normal(0.0, 0.5), -1.0, 1.0) * across
            z = rng.uniform(-1.0, 1.0) * deep
            lit = np.clip(0.62 - 0.2 * x / max(across, 1e-6) + 0.22 * z / max(deep, 1e-6) + rng.normal(0.0, 0.08), 0.0, 1.0)
            size = 1.0 - s.get("ends", 0.3) * abs(x / max(across, 1e-6)) ** 2
            _MEADOW[name](plant, rng, z, np.array([x, -0.3 * z]), {**told, "height": told.get("height", 0.3) * size}, lit)
    return plant


# ---- things: gates, lanterns, racks ----

@material(r=200.0, g=60.0, b=40.0, wear=0.0)
def jp_paint(p, own, n, s):
    """Lacquer or paint of colour r, g, b: a little uneven, and with `wear` streaked with dirt where the rain
    runs down and peeled back to grey wood here and there."""
    colour = np.stack([s["r"], s["g"], s["b"]], axis=1) * (0.93 + 0.1 * dabs(p, 0.07, 1.0))[:, None]
    run = ramp(cloud(p * np.array([1.0, 0.12, 1.0]), 0.05, 2.0, 2), 0.58, 0.7) * s["wear"]
    colour = mix(colour, colour * 0.62, run * 0.7)
    peel = ramp(cloud(p, 0.12, 3.0, 2), 0.86 - 0.3 * s["wear"], 0.88 - 0.3 * s["wear"]) * (s["wear"] > 0.0)
    colour = mix(colour, _rgb(132, 124, 112) * (0.9 + 0.2 * dabs(p, 0.03, 4.0))[:, None], peel)
    return colour, cloud(p, 0.05, 5.0, 2) * 0.004 + peel * 0.003


@material(tone=1.0, ears=0.4, fresh=0.0)
def jp_straw(p, own, n, s):
    """A sheaf of rice straw hung head down: golden stalks in strokes down its length (own y), the ears
    bunched browner and knobbly at its lower end, below `ears` metres under the sheaf's middle."""
    colour = mix(_rgb(206, 170, 92), _rgb(150, 112, 58), dabs(own, (0.012, 0.35, 0.012), 1.0))
    colour = mix(colour, _rgb(176, 168, 88), s["fresh"] * 0.6)
    colour = colour * (0.82 + 0.3 * dabs(own, (0.006, 0.12, 0.006), 2.0))[:, None]
    ear = ramp(-own[:, 1] - s["ears"], -0.04, 0.04)
    grain = dabs(own, 0.018, 3.0)
    colour = mix(colour, mix(_rgb(170, 122, 54), _rgb(118, 82, 42), grain), ear)
    return colour * s["tone"][:, None], ear * grain * 0.02 + dabs(own, (0.01, 0.2, 0.01), 4.0) * 0.006


@material(tone=1.0, red=0.0)
def jp_cloth(p, own, n, s):
    """A jizo's bib or cap: red cotton gone soft and dusty, creased."""
    colour = mix(_rgb(200, 44, 36), _rgb(176, 64, 58), s["red"]) * (0.88 + 0.2 * cloud(p, 0.04, 1.0, 2))[:, None]
    return colour * s["tone"][:, None], cloud(p, 0.03, 2.0, 2) * 0.006


def _plane(radii, way, far):
    """A cut given in metres in a part's own frame, as Solid.stone wants it (as in na_things.py)."""
    way = np.asarray(way, np.float64)
    scaled = way / np.linalg.norm(way) * np.asarray(radii, np.float64)
    return (scaled / np.linalg.norm(scaled), far / np.linalg.norm(scaled), None)


class _Build:
    """Places parts in a thing's own frame (x along it, y up, z toward the eye before it is turned), turned
    by `frame` about its foot at `at`, into a Solid."""

    def __init__(self, solid: Solid, frame=None, at=(0.0, 0.0, 0.0)):
        self.solid = solid
        self.frame = np.eye(3) if frame is None else np.asarray(frame, np.float64)
        self.at = np.asarray(at, np.float64)

    def _place(self, point):
        return self.at + self.frame @ np.asarray(point, np.float64)

    def box(self, a, b, high, deep, stuff, look=None, grounded=False, round_=0.5):
        """A squared beam or block from a to b (its middle line), `high` and `deep` metres across; its
        edges rounded a little (less with a higher `round_`)."""
        a, b = np.asarray(a, np.float64), np.asarray(b, np.float64)
        along = b - a
        long = np.linalg.norm(along)
        frame = self.frame @ frame_along(along / long)
        ends, sides = 0.68, round_
        radii = (long * 0.5 / ends, high * 0.5 / sides, deep * 0.5 / sides)
        cuts = [((1.0, 0.0, 0.0), ends, None), ((-1.0, 0.0, 0.0), ends, None), ((0.0, 1.0, 0.0), sides, None), ((0.0, -1.0, 0.0), sides, None),
                ((0.0, 0.0, 1.0), sides, None), ((0.0, 0.0, -1.0), sides, None)]
        return self.solid.stone(self._place((a + b) * 0.5), radii, stuff, frame, cuts, look, grounded)

    def bar(self, points, high, deep, stuff, look=None):
        """A beam along a bent line: short squared pieces, each a little longer than its step so they join."""
        points = np.asarray(points, np.float64)
        for k in range(len(points) - 1):
            a, b = points[k], points[k + 1]
            stretch = (b - a) * 0.08
            self.box(a - stretch, b + stretch, high, deep, stuff, look)

    def rod(self, points, r, stuff, look=None, grounded=True, sawn=(None, None)):
        self.solid.limb([self._place(q) for q in points], r, stuff, look, grounded=grounded, sawn=sawn)

    def prism(self, y0, y1, r0, r1, stuff, look=None, sides=6, grounded=False, turn=0.0, x=0.0):
        """A six- (or n-) sided stone from y0 to y1, `r0` across its corners at the foot and `r1` at the
        top, standing on the thing's own upright (its sides lean in or out between the two)."""
        r = max(r0, r1)
        high = (y1 - y0) * 0.5
        radii = np.array([r / 0.72, high / 0.55, r / 0.72])
        cuts = [_plane(radii, (0.0, -1.0, 0.0), high), _plane(radii, (0.0, 1.0, 0.0), high)]
        apothem = np.cos(np.pi / sides)
        for k in range(sides):
            around = turn + (k + 0.5) * 2.0 * np.pi / sides
            way = np.array([np.cos(around), (r0 - r1) * apothem / (2.0 * high), np.sin(around)])
            cuts.append(_plane(radii, way, (r0 + r1) * 0.5 * apothem / np.linalg.norm(way)))
        return self.solid.stone(self._place((x, (y0 + y1) * 0.5, 0.0)), radii, stuff, self.frame, cuts, look, grounded)

    def egg(self, centre, radii, stuff, look=None, cuts=(), grounded=False, frame=None):
        frame = self.frame if frame is None else self.frame @ frame
        return self.solid.stone(self._place(centre), radii, stuff, frame, [_plane(radii, w, f) for w, f in cuts], look, grounded)


def _paint_look(colour, wear):
    return {"r": float(colour[0]), "g": float(colour[1]), "b": float(colour[2]), "wear": wear}


VERMILION = (214, 72, 38)
BLACK_LACQUER = (40, 36, 36)


def _torii(solid, rng, s, side):
    """A myojin torii: two round posts leaning in a little, black sleeves at their feet; the nuki tie beam
    through them, its ends standing out; a short strut in the middle; and the double top beam (shimaki
    under kasagi), longer than the gap between the posts and swept up at its ends."""
    high = s["height"] * rng.uniform(0.92, 1.08)
    gap = high * s.get("gap", 0.78) * 0.5
    girth = high * s.get("girth", 0.07)
    lean = 0.035
    stuff = s.get("stuff", "paint")
    wear = s.get("wear", 0.15)
    if stuff == "stone":
        main = top = foot = (granite, {"lichen": 0.6, "moss": 0.5, "streaks": 0.7})
    elif stuff == "wood":
        grey = {"pale": 0.5, "warm": 0.3, "tone": 1.05}
        main = top = foot = (timber.wood, grey)
    else:
        main = (jp_paint, _paint_look(s.get("colour", VERMILION), wear))
        top = (jp_paint, _paint_look(BLACK_LACQUER, wear * 0.5))
        foot = top
    yaw = side * rng.uniform(*s.get("turn", (0.25, 0.55)))
    build = _Build(solid, turned(about_y=yaw))
    beam = high * 0.1
    for x in (-gap, gap):
        top_x = x - np.sign(x) * high * lean
        build.rod([(x, -0.05, 0.0), (top_x, high - beam * 1.5, 0.0)], girth * 0.5, *main, sawn=(None, None))
        if stuff == "paint":
            build.rod([(x, -0.05, 0.0), (x - np.sign(x) * 0.5 * lean, high * 0.12, 0.0)], girth * 0.56, *foot)   # the black sleeve
        else:
            build.prism(-0.05, girth * 0.8, girth * 0.9, girth * 0.8, *foot, sides=8, grounded=True, x=x)
    nuki = high * 0.72
    reach = gap + girth * 1.6
    build.box((-reach, nuki, 0.0), (reach, nuki, 0.0), beam * 0.75, girth * 0.5, *main)
    build.box((0.0, nuki, 0.0), (0.0, high - beam * 1.7, 0.0), girth * 0.7, girth * 0.45, *main)    # gakuzuka
    if s.get("plaque"):
        build.box((0.0, nuki + beam * 0.5, girth * 0.25), (0.0, high - beam * 1.9, girth * 0.25), girth * 1.3, girth * 0.12, *top)
    span = gap * 1.42 + girth
    xs = np.linspace(-span, span, 15)
    sweep = high * 0.035 * (np.abs(xs) / span) ** 3.0
    shimaki = np.stack([xs * 0.97, high - beam * 1.45 + sweep * 0.8, np.zeros_like(xs)], axis=1)
    build.bar(shimaki, beam * 0.75, girth * 0.62, *(top if stuff == "paint" and s.get("black_shimaki", False) else main))
    kasagi = np.stack([xs * 1.04, high - beam * 0.55 + sweep * 1.4, np.zeros_like(xs)], axis=1)
    build.bar(kasagi, beam * 1.05, girth * 0.8, *top)


def _lantern(solid, rng, s, side):
    """A kasuga lantern: a broad foot stone, a round post with a band at its middle, a six-sided table,
    the fire box with its windows (only dark hollow behind them), a six-sided roof turning up at its
    corners, and the jewel on top; grey granite, mossed on the flats."""
    high = s["height"] * rng.uniform(0.92, 1.08)
    k = high / 2.0
    look = {"lichen": 0.7, "moss": s.get("moss", 0.6), "streaks": 0.8, "tone": rng.uniform(0.85, 0.98)}
    tilt = side * s.get("tilt", 0.0)
    build = _Build(solid, turned(about_y=rng.uniform(0.0, 1.0), tilt=tilt))
    y = 0.0
    def layer(h, r0, r1, sides=6, grounded=False):
        nonlocal y
        build.prism(y - 0.01, y + h * k, r0 * k, r1 * k, granite, look, sides=sides, grounded=grounded)
        y += h * k
    layer(0.1, 0.36, 0.32, grounded=True)                 # kiso
    layer(0.07, 0.24, 0.16, sides=12)                     # its lotus collar
    post = y
    build.rod([(0.0, post - 0.02, 0.0), (0.0, post + 0.62 * k, 0.0)], 0.085 * k, granite, look, grounded=False)
    build.prism(post + 0.29 * k, post + 0.33 * k, 0.1 * k, 0.1 * k, granite, look, sides=12)
    y = post + 0.62 * k
    layer(0.05, 0.13, 0.22, sides=12)                     # chudai, flaring out
    layer(0.08, 0.27, 0.27)
    box = y
    h = 0.32 * k
    build.prism(box + 0.02 * k, box + h, 0.15 * k, 0.15 * k, granite, {**look, "tone": look["tone"] * 0.32, "moss": 0.0}, sides=6)   # the hollow inside, in shadow
    for c in range(6):
        around = (c + 0.5) * 2.0 * np.pi / 6.0 + np.pi / 6.0
        at = np.array([np.cos(around), 0.0, np.sin(around)]) * 0.2 * k
        build.box(at + (0.0, box, 0.0), at + (0.0, box + h, 0.0), 0.06 * k, 0.06 * k, granite, look)
    build.prism(box, box + 0.05 * k, 0.23 * k, 0.23 * k, granite, look)
    y = box + h
    # the roof: a wide low six-sided slab with its top sloping up to the middle
    build.prism(y, y + 0.08 * k, 0.44 * k, 0.44 * k, granite, look)
    build.prism(y + 0.06 * k, y + 0.2 * k, 0.42 * k, 0.12 * k, granite, look)
    for c in range(6):
        around = c * 2.0 * np.pi / 6.0
        corner = np.array([np.cos(around), 0.0, np.sin(around)]) * 0.45 * k
        build.egg(corner + (0.0, y + 0.09 * k, 0.0), (0.035 * k, 0.04 * k, 0.035 * k), granite, look)   # warabide, the curled-up corners
    y += 0.2 * k
    build.egg((0.0, y + 0.03 * k, 0.0), (0.08 * k, 0.04 * k, 0.08 * k), granite, look)                    # ukebana
    build.egg((0.0, y + 0.11 * k, 0.0), (0.065 * k, 0.07 * k, 0.065 * k), granite, look)                  # hoju
    build.egg((0.0, y + 0.19 * k, 0.0), (0.022 * k, 0.04 * k, 0.022 * k), granite, look)


def _jizo(solid, rng, s, side):
    """Roadside jizo: small stone figures with round heads and folded hands, red bibs tied round their
    necks and sometimes red knitted caps, standing in a row on a stone kerb."""
    count = int(rng.integers(*s.get("figures", (1, 2))))
    look = {"lichen": 0.6, "moss": 0.7, "streaks": 0.6}
    build = _Build(solid, turned(about_y=side * 0.2))
    tall = s.get("height", 0.75)
    step = tall * 0.55
    if count > 1:
        build.box((-(count - 1) * step * 0.5 - step * 0.5, 0.05, 0.0), ((count - 1) * step * 0.5 + step * 0.5, 0.05, 0.0), 0.1, step * 0.8, granite, look, grounded=True)
    for n in range(count):
        x = (n - (count - 1) * 0.5) * step + rng.normal(0.0, 0.02)
        h = tall * rng.uniform(0.85, 1.08)
        base = 0.1 if count > 1 else 0.0
        if count == 1:
            build.prism(-0.03, 0.14, 0.24, 0.22, granite, look, sides=8, grounded=True, x=x)
            base = 0.14
        body = h * 0.62
        look_n = {**look, "tone": rng.uniform(0.82, 1.0)}
        build.egg((x, base + body * 0.5, 0.0), (h * 0.19, body * 0.52, h * 0.15), granite, look_n, cuts=[((0.0, -1.0, 0.0), body * 0.5)])
        head = h * 0.13
        build.egg((x, base + body + head * 0.8, 0.0), (head, head * 1.08, head), granite, look_n)
        build.egg((x, base + body * 0.62, h * 0.12), (h * 0.06, h * 0.06, h * 0.04), granite, look_n)       # the hands, together
        # the bib (yodarekake): an apron of red cloth tied at the neck and hanging down the front over the chest and
        # the folded hands, narrow at the neck, flaring to a broad hem halfway down the figure, and only in front:
        # its back is cut away, so from the side it is a sheet standing off the stone, never a ring round the neck
        hem = base + body * rng.uniform(0.4, 0.5)
        neck = base + body * 1.02
        build.egg((x, hem, h * 0.03), (h * 0.225, (neck - hem) * 1.06, h * 0.175), jp_cloth, {"red": rng.uniform(0.0, 0.6)},
                  cuts=[((0.0, -1.0, 0.0), 0.0), ((0.0, 1.0, 0.0), neck - hem), ((0.0, 0.0, -1.0), h * 0.06)])
        if rng.uniform() < s.get("caps", 0.5):
            build.egg((x, base + body + head * 1.35, 0.0), (head * 1.04, head * 0.7, head * 1.04), jp_cloth, {"red": rng.uniform(0.0, 0.5)}, cuts=[((0.0, -1.0, 0.0), 0.0)])


def _hasa(solid, rng, s, side):
    """A hazakake: poles standing in a line `long` metres, a rail every `apart` metres up them for `tiers`
    rails, propped at the ends with leaning poles; the sheaves hung astride each rail head down, so
    the rack is a fence of golden curtains (`full`: how much of each rail is hung)."""
    long = s["long"] * rng.uniform(0.9, 1.1)
    tiers = int(rng.integers(s["tiers"][0], s["tiers"][1] + 1))
    first, apart = s.get("first", 0.9), s.get("apart", 0.45)
    top = first + apart * (tiers - 1) + rng.uniform(0.25, 0.5)
    posts = max(int(round(long / 2.0)), 2) + 1
    wood = (timber.wood, {"warm": 0.55, "pale": 0.15, "tone": 0.95})
    build = _Build(solid, turned(about_y=side * rng.uniform(*s.get("turn", (0.12, 0.35)))))
    xs = np.linspace(-long * 0.5, long * 0.5, posts) + np.concatenate([[0.0], rng.normal(0.0, 0.1, posts - 2), [0.0]])
    for x in xs:
        h = top * rng.uniform(0.96, 1.06)
        build.rod([(x, -0.05, 0.0), (x + rng.normal(0.0, 0.04), h, rng.normal(0.0, 0.03))], 0.055 * rng.uniform(0.85, 1.1), *wood)
    for x in (xs[0], xs[-1]):   # the props at the ends, leaning in from front and back
        for z in (-1.0, 1.0):
            build.rod([(x + np.sign(x) * 0.5, -0.05, z * top * 0.45), (x, top * 0.85, 0.0)], 0.04, *wood)
    full = s.get("full", 1.0)
    for tier in range(tiers):
        y = first + tier * apart
        build.rod([(xs[0] - 0.25, y, 0.07), (xs[-1] + 0.25, y + rng.normal(0.0, 0.03), 0.07)], 0.03, *wood, grounded=False)
        if full <= 0.0:
            continue
        x = xs[0] + 0.1
        end = xs[0] + (xs[-1] - xs[0]) * full * rng.uniform(0.85, 1.0) if full < 1.0 else xs[-1] - 0.1
        while x < end:
            hang = rng.uniform(0.5, 0.65)
            look = {"tone": rng.uniform(0.85, 1.05), "ears": hang * 0.35, "fresh": s.get("fresh", 0.0) * rng.uniform(0.5, 1.0)}
            w = rng.uniform(0.07, 0.09)
            z = 0.03 * tier
            for face in (1.0, -1.0):   # the two halves of the sheaf, one each side of the rail
                build.egg((x, y - hang * 0.5 + 0.06, 0.07 + face * (0.07 + z)), (w, hang * 0.55, 0.06), jp_straw, look)
            build.egg((x, y + 0.02, 0.07), (w * 0.9, 0.06, 0.11), jp_straw, look)   # the fold over the rail
            x += w * rng.uniform(1.35, 1.6)


_FORMS = {"torii": _torii, "lantern": _lantern, "jizo": _jizo, "hasa": _hasa}


def stander(rng: np.random.Generator, spec: dict) -> Solid:
    """One picture of a thing that stands upright on the ground: `form` names which (see _FORMS); a
    picture's number sets its look and which way it is turned."""
    s = _look(spec)
    number = spec.get("number", 0)
    solid = Solid(seed=int(rng.integers(1, 10000)), foot=0.015, shadow=0.45)
    side = -1.0 if (number // max(len(spec.get("looks", [0])), 1) + number) % 2 else 1.0
    _FORMS[s["form"]](solid, rng, s, side)
    return solid


# ---- colours: dark, middle, sunlit ----
SASA = [(10, 32, 16), (38, 86, 36), (118, 160, 72)]
SASA_YELLOW = [(24, 44, 18), (70, 108, 44), (156, 182, 88)]
SASA_CANE = [(58, 70, 40), (112, 124, 72)]
SASA_MARGIN = (232, 226, 196)
MOSO = [(52, 82, 40), (108, 142, 66), (180, 200, 122)]
MOSO_OLD = [(98, 102, 58), (160, 160, 96), (212, 206, 146)]
MADAKE = [(28, 62, 30), (66, 112, 52), (140, 176, 96)]
BAMBOO_LEAF = [(26, 54, 24), (78, 122, 46), (166, 196, 92)]
SUSUKI = [(30, 54, 30), (78, 112, 58), (150, 172, 104)]
SUSUKI_WINTER = [(104, 86, 58), (170, 146, 102), (220, 200, 150)]
RICE = [(28, 78, 28), (68, 140, 46), (150, 204, 80)]
RICE_GOLD = [(104, 86, 34), (170, 142, 60), (208, 180, 98)]  # ochre gold, not lemon: ripe rice and its yellowed leaves
TEA = [(8, 28, 16), (26, 66, 32), (80, 124, 54)]
TEA_FLUSH = [(44, 80, 28), (104, 146, 50), (172, 204, 96)]
AZALEA_LEAF = [(14, 38, 18), (46, 86, 38), (116, 152, 70)]
AZALEA_WOOD = {"colours": [(56, 42, 36), (100, 80, 66), (146, 122, 102)]}
KUDZU = [(16, 40, 20), (54, 94, 44), (126, 160, 84)]   # duller than first painted: Jim saw "one saturated bright green"
HERB_GREEN = [(28, 60, 30), (70, 112, 50), (142, 174, 92)]

DAYLILY = {"height": 0.72, "leaf": 0.5, "leaves": [(30, 66, 30), (72, 122, 50), (144, 182, 90)], "flower": (248, 194, 30)}
GERANIUM = {"height": 0.55, "leaf": 0.06, "leaves": HERB_GREEN, "flower": [(176, 92, 196), (156, 82, 186), (196, 120, 206)]}
ANEMONE = {"height": 0.36, "leaf": 0.055, "leaves": HERB_GREEN}
CHINGURUMA = {"leaves": [(18, 48, 22), (48, 94, 40), (118, 158, 70)], "spread": 0.1}
COTTON_SEDGE = {"height": 0.42}
ALPINE_GRASS = {"height": 0.24, "blades": 60, "foot": 0.04, "splay": 0.7, "droop": 0.8, "wide": 0.005, "colours": [(48, 80, 40), (100, 140, 70), (170, 190, 110)], "dry_share": 0.15}

SUSUKI_LEAVES = {"height": 1.3, "blades": 210, "foot": 0.14, "splay": 0.95, "droop": 1.35, "power": 1.5, "wide": 0.017, "colours": SUSUKI, "dry": (196, 176, 120),
                 "dry_share": 0.15, "rib": (196, 208, 170), "flat": 0.25, "least": 0.5, "pieces": 7, "ruffle": 0.25}
SUSUKI_STEM = {"count": (14, 22), "height": 1.75, "splay": 0.4, "lean": 0.1, "nod": 0.2, "wide": 0.008, "colours": [(110, 112, 70), (176, 156, 112)], "leaves": 3}
SILVER_PLUME = {"long": 0.26, "axis": 0.4, "racemes": (12, 20), "colour": (186, 176, 166), "sheen": (248, 246, 240), "open": 0.45, "droop": 0.7, "hairs": 16, "fluff": 0.3, "hair": 0.02, "hair_wide": 0.007, "body": 0.012}
RED_PLUME = {"long": 0.24, "axis": 0.35, "racemes": (10, 16), "colour": (150, 74, 74), "sheen": (214, 156, 146), "open": 0.12, "droop": 0.15, "hairs": 8, "fluff": 0.2, "hair": 0.016, "body": 0.009}

RICE_HILL = {"height": 0.78, "blades": 46, "foot": 0.035, "splay": 0.38, "droop": 0.4, "wide": 0.009, "colours": RICE, "dry": (170, 196, 90), "dry_share": 0.05, "flat": 0.04, "ruffle": 0.12, "least": 0.6}
RICE_EARS = {"count": 12, "height": 0.95, "least": 0.85, "splay": 0.3, "lean": 0.1, "nod": 1.5, "bend": 0.12, "wide": 0.004, "colours": [(150, 140, 70), (210, 190, 110)],
             "head": {"kind": "panicle", "colour": (206, 170, 80), "long": 0.2, "wide": 0.013, "branches": 9, "open": 0.22, "spikelets": 4}}
RICE_RIPE = {**RICE_EARS, "count": 14, "splay": 0.16, "lean": 0.05, "nod": 2.3, "bend": 0.06, "colours": [(140, 120, 56), (196, 168, 90)],
             "head": {"kind": "panicle", "colour": (172, 136, 62), "long": 0.2, "wide": 0.015, "branches": 7, "open": 0.1, "spikelets": 5}}
WATER = [(156, 176, 184), (96, 118, 104), (72, 98, 72)]

AZALEA_BUSH = {"height": 1.6, "wide": 0.68, "leaves": AZALEA_LEAF, "wood": AZALEA_WOOD, "stems": 8, "count": 7500, "leaf_long": 0.035, "shape": "oval", "habit": "any", "outline": "dome",
               "leaf": {"wide": 0.02, "spread": 0.03}, "dense": 1.5, "dead": 0.1, "splay": 0.6, "gnarl": 0.3, "leafy": 14.0, "girth": 0.04,
               "crown": {"from": 1.0, "clumps": 24, "clump": 0.08, "shell": 0.6, "points": 1400}}


def _azalea_flowers(share, colours, size=0.055):
    return [{"kind": "truss", "share": share, "size": size, "florets": 6, "forward": 0.03, "colours": colours}]


KINDS = {
    # Sasa: knee- to head-high canes, each with its fan of broad leaves; a wall of leaves under the beech and over the hills
    "sasa": ("jp_sasa", "M", 5, {
        "height": 1.2, "across": 1.4, "deep": 0.5, "canes": 280, "fan": (5, 9), "leaf": 0.22, "leaf_wide": 0.045, "colours": SASA, "cane": SASA_CANE, "second": 0.45, "tilt": 0.05,
        "looks": [
            {},
            {"height": 2.3, "canes": 320, "leaf": 0.25, "leaf_wide": 0.05, "across": 1.6, "colours": SASA_YELLOW},     # chishima-zasa of Hokkaido's hills
            {"height": 0.9, "margin": SASA_MARGIN, "leaf": 0.21, "leaf_wide": 0.058, "canes": 260},                   # kuma-zasa in winter, its edges withered white
            {"height": 0.6, "canes": 240, "leaf": 0.17, "leaf_wide": 0.036, "across": 1.1},                           # miyako-zasa, low under the trees
            {"height": 1.6, "canes": 300, "leaf": 0.23},
        ]}),
    # moso and madake: a grove of tall jointed culms, bare below, feathery leaf sprays above, the tops nodding over
    "bamboo": ("jp_bamboo", "T", 5, {
        "height": 15.0, "culms": (7, 10), "across": 2.6, "deep": 1.0, "thick": 0.12, "internode": 0.38, "rings": 1, "bare": 0.36, "reach": 0.11, "arch": 0.85, "old": 0.3,
        "colours": MOSO, "old_colours": MOSO_OLD, "node": (222, 220, 196), "twig": (106, 116, 62), "leaf": 0.15, "narrow": 0.15, "leaves": BAMBOO_LEAF, "spray": (4, 8), "twigs": 7.0, "top_leaves": 10.0, "dense": 1.3,
        "looks": [
            {},
            {"colours": MADAKE, "rings": 2, "height": 16.0, "thick": 0.1, "old": 0.15, "internode": 0.34, "arch": 0.6},
            {"height": 11.0, "culms": (3, 4), "thick": 0.09, "across": 1.2, "old": 0.0},
            {"height": 18.0, "culms": (9, 12), "across": 3.0, "thick": 0.14, "arch": 1.1},
            {"height": 13.0, "culms": (4, 6), "old": 0.7, "arch": 0.7},
        ]}),
    # Miscanthus sinensis: the arching fountain of leaves, and above it the plumes, silver in autumn, reddish when fresh, ragged straw in winter
    "susuki": ("jp_susuki", "M", 6, {
        "leaves": SUSUKI_LEAVES, "stem": {**SUSUKI_STEM, "height": 1.9}, "plume": SILVER_PLUME,
        "looks": [
            {},
            {"plume": RED_PLUME, "stem": {"count": (10, 16)}},
            {"leaves": {"height": 1.5, "foot": 0.17, "blades": 250}, "stem": {"height": 2.1, "count": (18, 26)}},
            {"leaves": {"height": 1.0, "foot": 0.11, "blades": 160}, "stem": {"height": 1.4, "count": (8, 12)}},
            {"plume": RED_PLUME, "leaves": {"height": 1.4}, "stem": {"height": 1.9, "count": (16, 22)}},
            {"leaves": {"colours": SUSUKI_WINTER, "dry": (226, 210, 168), "dry_share": 0.4, "rib": (236, 226, 200), "droop": 1.6}, "stem": {"colours": [(150, 126, 90), (206, 186, 146)]},
             "plume": {"colour": (196, 178, 150), "sheen": (236, 228, 210), "open": 0.8, "droop": 1.1, "fluff": 0.9}},
        ]}),
    # transplanted rice in its rows, the water round its feet; gold and bowed under its ears before the harvest
    "rice_paddy": ("jp_paddy", "W", 5, {
        "across": 2.0, "rows": 4, "row": 0.3, "spacing": 0.18, "hill": RICE_HILL, "water": WATER,
        "looks": [
            {},
            {"hill": {"height": 0.38, "blades": 22, "foot": 0.02, "splay": 0.5}, "spacing": 0.2},                                # a few weeks after planting
            {"hill": {"height": 0.95, "blades": 56, "culms": {**RICE_EARS, "nod": 0.9, "colours": [(70, 120, 50), (130, 170, 80)], "head": {**RICE_EARS["head"], "colour": (122, 146, 74), "open": 0.12, "branches": 7, "spikelets": 5}}}},   # in ear, still green
            # ripe: each culm stands up and then hooks over, its heavy ear hanging head down, packed close and narrow; the
            # field's top a level golden nap of bowed ears, not a froth of open heads
            {"hill": {"colours": RICE_GOLD, "dry": (196, 172, 104), "dry_share": 0.2, "height": 0.7, "tilt": 0.08, "culms": RICE_RIPE}, "water": None},
            {"hill": {"colours": RICE_GOLD, "dry": (192, 160, 98), "dry_share": 0.3, "height": 0.75, "tilt": 0.22, "culms": {**RICE_RIPE, "nod": 2.6}}, "water": None},
        ]}),
    # clipped tea: rounded rows a metre high, glossy dark green with a fresh pale top; seen along the rows or end on
    "tea_rows": ("jp_hedge", "W", 5, {
        "high": 0.9, "wide": 1.5, "rows": 3, "apart": 1.8, "length": 6.0, "along": "x", "leaves": 1300, "leaf": 0.026, "colours": TEA, "flush": TEA_FLUSH, "stems": (34, 30, 26),
        "looks": [
            {},
            {"along": "z", "rows": 4, "length": 2.4},
            {"rows": 2, "length": 5.0, "flush_share": 0.25},                     # after the first picking, the tops cut back dark
            {"along": "z", "rows": 5, "length": 2.0},
            {"rows": 3, "length": 6.5, "high": 0.8, "fan": 6.0},
        ]}),
    # tsutsuji: rounded shrubs of small leaves on the hills and the volcanic highlands; in May covered in red, pink or magenta
    "azalea": ("shrub", "M", 5, {
        "bush": AZALEA_BUSH,
        "looks": [
            {},
            {"blooms": _azalea_flowers(0.8, [(236, 84, 60), (206, 56, 44), (252, 150, 116)])},                                   # yama-tsutsuji, brick to orange-red
            {"bush": {"height": 0.8, "wide": 1.0, "count": 3600, "leaf_long": 0.025}, "bushes": (2, 3), "across": 0.6,
             "blooms": _azalea_flowers(0.95, [(214, 60, 150), (186, 40, 120), (244, 140, 200)], 0.045)},                        # miyama-kirishima on the volcano
            {"bush": {"height": 2.4, "wide": 0.6, "count": 2200, "dead": 0.3}, "blooms": _azalea_flowers(0.9, [(170, 90, 190), (140, 64, 170), (214, 160, 226)], 0.06)},   # mitsuba-tsutsuji, flowering before its leaves
            {"bush": {"height": 2.0, "wide": 0.7}, "blooms": _azalea_flowers(0.6, [(242, 140, 160), (220, 100, 130), (252, 200, 210)])},
        ]}),
    # Pueraria montana: a draped blanket of three-part leaves over buried trees and shrubs, curtains hanging to the ground
    "kudzu": ("jp_kudzu", "W", 5, {
        "trees": (2, 4), "shrubs": (2, 4), "across": 4.5, "deep": 1.5, "tall": (3.5, 7.0), "low": (0.8, 1.8), "leaf": 0.12, "colours": KUDZU, "density": 52,
        "looks": [
            {},
            {"trees": (1, 2), "tall": (2.5, 4.0), "shrubs": (4, 6), "across": 4.0},
            {"flowers": [0.05, (150, 46, 110), (196, 90, 150)]},
            {"trees": (3, 4), "tall": (5.0, 9.0), "across": 5.0},
            {"trees": (1, 1), "tall": (6.0, 8.0), "shrubs": (1, 2), "across": 2.5, "flowers": [0.04, (150, 46, 110), (196, 90, 150)]},
        ]}),
    # the flower meadows of the high mountains and Hokkaido: day-lily, geranium, anemone, chinguruma and cotton sedge
    "alpine_meadow": ("jp_meadow", "S", 6, {
        "across": 0.42, "deep": 0.2, "grass": ALPINE_GRASS, "grass_tufts": 8, "floor": [70, 0.2, 0.05],
        "stems": [["daylily", 3, 4, DAYLILY], ["geranium", 4, 6, GERANIUM], ["anemone", 4, 7, ANEMONE], ["chinguruma", 1, 2, CHINGURUMA]],
        "looks": [
            {},
            {"stems": [["daylily", 9, 12, DAYLILY], ["geranium", 1, 2, GERANIUM]]},                                       # a kisuge meadow, yellow from end to end
            {"stems": [["geranium", 7, 10, GERANIUM], ["anemone", 6, 9, ANEMONE]]},
            {"stems": [["cotton", 22, 30, COTTON_SEDGE], ["daylily", 1, 2, DAYLILY]], "grass_tufts": 12, "floor": [20, 0.1, 0.04]},                  # the bog meadow, as at Oze
            {"across": 0.4, "stems": [["chinguruma", 4, 5, CHINGURUMA], ["chinguruma", 2, 3, {**CHINGURUMA, "seed": True}], ["anemone", 1, 2, ANEMONE]], "grass_tufts": 3, "grass": {"height": 0.12}, "floor": [0, 0.1, 0.04]},
            {"stems": [["daylily", 3, 4, DAYLILY], ["geranium", 3, 4, GERANIUM], ["anemone", 3, 4, ANEMONE], ["cotton", 5, 7, COTTON_SEDGE]]},
        ]}),
    # ---- things ----
    # a village shrine's gate: vermilion with black top beam and feet, at the foot of a hill or the edge of a village; one of stone, one of old bare wood
    "torii": ("jp_stander", "M", 5, {
        "form": "torii", "height": 4.2,
        "looks": [
            {},
            {"height": 3.2, "plaque": True},
            {"height": 5.6, "black_shimaki": True, "wear": 0.05},
            {"height": 3.6, "stuff": "stone"},
            {"height": 3.4, "stuff": "wood", "gap": 0.72},
        ]}),
    # a kasuga lantern of weathered granite with moss on its flats; one leaning; roadside jizo in red bibs
    "stone_lantern": ("jp_stander", "M", 5, {
        "form": "lantern", "height": 2.0,
        "looks": [
            {},
            {"height": 1.6, "moss": 0.9},
            {"height": 2.4, "moss": 0.4},
            {"height": 1.8, "tilt": 0.12, "moss": 0.9},
            {"form": "jizo", "height": 0.75, "figures": (3, 7), "caps": 0.5},
        ]}),
    # hazakake: rice sheaves hung head down over the rails of a pole fence to dry after the harvest
    "hasa_rack": ("jp_stander", "W", 5, {
        "form": "hasa", "long": 7.0, "tiers": (1, 2), "first": 1.0, "apart": 0.45,
        "looks": [
            {},
            {"long": 9.0, "tiers": (4, 5), "first": 0.8},                     # the tall racks of Niigata and Ishikawa
            {"long": 5.5, "tiers": (2, 3), "fresh": 0.6},                    # just hung, still greenish
            {"long": 6.0, "tiers": (3, 3), "full": 0.0},                     # bare, waiting for the harvest
            {"long": 8.0, "tiers": (2, 3), "full": 0.6},
        ]}),
}

PAINTERS = {
    "jp_sasa": {"grow": sasa, "sway": 0.02, "lies": False},
    "jp_bamboo": {"grow": bamboo, "sway": 0.02, "lies": False},
    "jp_susuki": {"grow": susuki, "sway": 0.05, "lies": False},
    "jp_paddy": {"grow": paddy, "sway": 0.03, "lies": False},
    "jp_hedge": {"grow": hedge, "sway": 0.002, "lies": False},
    "jp_kudzu": {"grow": kudzu, "sway": 0.006, "lies": False},
    "jp_meadow": {"grow": meadow, "sway": 0.04, "lies": False},
    "jp_stander": {"grow": stander, "sway": 0.0, "lies": False},   # a gate, lantern or rack stands upright whatever the slope
}
