"""The grasses, shrubs, low plants and roadside things of South America: the ichu of the puna and the
páramo's tussocks, the yareta cushion and the tola and chuquiraga shrubs of the high Andes; the coirón,
neneo, calafate and mata negra of the Patagonian steppe; pampas grass and flechilla of the pampas; the
Llanos' and cerrado's savanna bunchgrass; chusquea bamboo, nalca and fuchsia of the cloud and Valdivian
forests; aninga of the Amazon's channel banks; and two things travellers leave by the road, the animita and
the apacheta.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). As in na_ground.py, a kind's `looks` are one set of changes to its settings for each
picture, taken in turn by the picture's number, so its pictures differ in size, age and season.

Painters reused: na_ground's "grass" (ichu, paramo_grass with its "mound" skirt of dead leaves, coiron,
flechilla, llanos_grass) and "shrub" (tola, chuquiraga, calafate, mata_negra, fuchsia, with its blooms: the
chuquiraga's orange heads and the fuchsia's hanging flowers are its upright and hanging "catkins"),
jp_ground's "jp_susuki" (pampas_grass: Miscanthus's fountain and plumes, the plumes made dense and cream).
This module's own painters, all named "sa_ground_...":
  sa_ground_hummock  tufts.hummock (spinifex) with looks and dotted flowers: the neneo's spiny dome
  sa_ground_cushion  the yareta as a lit solid (solid.py): lobes run together, knobbly, a pebbled green skin
                     with dead brown patches, sometimes over boulders (stone.py); it "lies" on its slope
  sa_ground_gunnera  nalca: prickly stalks, giant lobed cupped leaves, the low ones in front, a flower cone
  sa_ground_aninga   crowded straight ringed stems, each crowned with arrow-shaped leaves hanging tip down
  sa_ground_canes    a chusquea thicket: thin canes arching over every way, whorls of leafy twigs at the
                     joints (jp_ground's leaf sprays and leaf painter)
  sa_ground_shrine   the animita as a lit solid built with jp_ground's _Build: a painted house on a post or
                     plinth, cross, plastic flowers, and the Difunta Correa's heap of water bottles
  sa_ground_cairn    the apacheta: stones of the hillside laid course on course, lopsided, a few fallen

Sizes are real, in metres. From the reviewed research (muse-bridge/reviewed/2026-12-08-south-america-plants-
side-on.csv with the 2026-12-10 critic notes, and the Amazon add-on for aninga): yareta 0.5 m high by 3 m
(to 1.2 m high; the critics' width), ichu 0.8 m (to 1.2), páramo tussock 0.8 m (to 1.2), tola 1 m by 1.5 m,
chuquiraga 1 m by 1.2 m, coirón 0.5 m (to 0.8), neneo 0.6 m by 1 m (a dome, as the critics corrected), calafate
1.2 m (to 2.5), mata negra 0.6 m by 1 m, pampas grass 2.5 m (plumes to 3.5), flechilla 0.6 m, Trachypogon
0.8 m (to 1.2), chusquea 5 m and quila 4 m, nalca 1.5 m (to 2.5) with leaves over a metre across, Bolivian
fuchsia 3 m (F. magellanica 2-3 m is my own figure), aninga stems usually 3 m. My own judgement: the leaf
and blade sizes, stem counts and thicknesses, the pampas grass's flowering stems (about 3 m), the nalca's
flower cone (0.5-0.8 m), the animita (0.9-1.4 m, a house 0.4-0.55 m wide) and apacheta (0.8-1.5 m), and all
colours (the table's hex values are estimates; these are matched by eye to what the plants look like in
photographs, dark, middle, sunlit)."""
import numpy as np

import jp_ground as jg
import na_ground as ng
import stone
import tufts
from paint import Plant
from solid import Solid, cloud, dabs, material, mix, noise, ramp, turned
from stone import _rgb
from wood import SUN

_ribbon, _along, _way, _tones, _far, _look = ng._ribbon, ng._along, ng._way, ng._tones, ng._far, ng._look

# ---- colours: dark, middle, sunlit ----
ICHU = [(112, 88, 44), (178, 150, 84), (226, 204, 136)]
ICHU_GREEN = [(70, 76, 40), (136, 138, 74), (200, 194, 120)]
PARAMO = [(66, 74, 38), (128, 136, 72), (186, 188, 112)]
COIRON = [(70, 78, 62), (128, 134, 106), (184, 186, 152)]
COIRON_YELLOW = [(104, 92, 56), (162, 150, 94), (210, 198, 140)]
FLECHILLA = [(92, 96, 56), (160, 160, 100), (214, 210, 150)]
FLECHILLA_GREEN = [(50, 76, 40), (104, 136, 70), (168, 190, 112)]
LLANOS_GREEN = [(40, 70, 32), (92, 130, 56), (160, 186, 96)]
LLANOS_DRY = [(118, 96, 54), (176, 152, 92), (220, 200, 140)]
PAMPAS_LEAF = [(36, 58, 34), (90, 120, 66), (162, 182, 118)]
PAMPAS_WINTER = [(96, 84, 58), (156, 140, 100), (206, 192, 150)]

STRAW_STALK = [(150, 130, 84), (214, 196, 140)]

PAMPAS_LEAVES = {"height": 1.9, "blades": 700, "foot": 0.42, "splay": 1.0, "droop": 1.6, "power": 1.5, "wide": 0.016, "colours": PAMPAS_LEAF, "dry": (190, 176, 130),
                 "dry_share": 0.22, "rib": (176, 192, 150), "flat": 0.3, "least": 0.45, "pieces": 7, "ruffle": 0.25}
PAMPAS_STEM = {"count": (14, 22), "height": 2.9, "splay": 0.3, "lean": 0.07, "nod": 0.12, "wide": 0.014, "colours": [(130, 130, 92), (206, 196, 150)], "leaves": 2}
PAMPAS_PLUME = {"long": 0.55, "axis": 0.8, "racemes": (26, 36), "colour": (206, 196, 172), "sheen": (252, 248, 236), "open": 0.12, "droop": 0.12, "hairs": 22, "fluff": 0.45,
                "hair": 0.05, "hair_wide": 0.012, "body": 0.03}

# woods and leaves of the shrubs
TOLA_LEAF = [(52, 62, 44), (106, 118, 86), (164, 172, 132)]
TOLA_WOOD = {"colours": [(50, 42, 34), (98, 86, 70), (146, 132, 110)], "marks": ("streak", [(36, 30, 24), (130, 116, 96)], 1.2)}
CHUQUI_LEAF = [(22, 40, 20), (62, 94, 44), (138, 164, 88)]
CHUQUI_WOOD = {"colours": [(52, 40, 30), (98, 80, 62), (144, 124, 100)]}
CALAFATE_LEAF = [(14, 30, 18), (40, 70, 38), (96, 128, 70)]
CALAFATE_WOOD = {"colours": [(60, 42, 30), (110, 82, 60), (158, 126, 96)]}
MATA_NEGRA_LEAF = [(10, 18, 12), (30, 46, 30), (70, 92, 60)]
MATA_NEGRA_WOOD = {"colours": [(36, 30, 26), (70, 60, 50), (110, 98, 84)]}
FUCHSIA_LEAF = [(14, 36, 18), (42, 86, 40), (110, 152, 74)]
FUCHSIA_WOOD = {"colours": [(66, 44, 36), (124, 90, 72), (170, 136, 110)], "marks": ("streak", [(150, 120, 96), (80, 54, 44)], 0.8)}
NENEO = [(70, 82, 40), (132, 146, 66), (196, 204, 110)]
NENEO_DRY = [(100, 92, 56), (156, 146, 90), (206, 196, 140)]


def hummock(rng: np.random.Generator, spec: dict) -> Plant:
    """tufts.hummock (a dome of stiff needles pointing out all over, from `lumps` overlapping heaps, dying out
    in the middle by `ring`) with the kind's `looks`, and `flowers` [how many, colour, size]: small umbels
    of flowers dotted over its sunny upper side."""
    s = _look(spec)
    plant = Plant()
    count = s.get("heaps", 1)
    for k in range(count):
        at = (0.0, 0.0) if count == 1 else ((k / (count - 1) - 0.5) * 2.0 * s.get("across", 0.5), rng.uniform(-0.2, 0.2))
        if s.get("spiny"):
            _spiny_dome(plant, rng, s, at)
        else:
            tufts.add_hummock(plant, rng, s, at)
    flowers = s.get("flowers")
    if flowers:
        half = (plant.high[0] - plant.low[0]) * 0.5
        middle = (plant.high[0] + plant.low[0]) * 0.5
        top = plant.high[1]
        for _ in range(int(flowers[0])):
            x = rng.uniform(-0.85, 0.85)
            y = top * np.sqrt(max(1.0 - x * x, 0.0)) * rng.uniform(0.7, 1.0)
            colour = np.array(flowers[1], np.float64) * rng.uniform(0.75, 1.05)
            plant.disc(1.0 + rng.uniform(0.0, 0.1), (middle + x * half * 0.9, y), flowers[2] * rng.uniform(0.7, 1.2), colour, sides=7, squash=0.7)
    return plant


def _spiny_dome(plant, rng, s, at) -> None:
    """A neneo: a lumpy hemisphere of rigid forked twigs packed so close it looks solid, each twig end a tiny
    three-pronged spiny leaf. Drawn as a dark, shaded body of overlapping lobes (the dense inside the eye sees
    between the twigs) bristling all over its surface with short pale-tipped forks, lit as the dome is: so
    from afar it reads as a spiky cushion, close up as a thicket of thorns, never as a tuft of grass."""
    high = s["height"] * rng.uniform(0.85, 1.15)
    half = s["wide"] * 0.5 * rng.uniform(0.85, 1.15)
    deep = half * 0.8
    dark, mid, bright = (np.array(c, np.float64) for c in s["colours"])
    dry = np.array(s.get("dry", (170, 156, 100)), np.float64)
    count = s.get("lumps", 6)
    lumps = []
    for k in range(count):
        t = (k + rng.uniform(0.2, 0.8)) / count * 2.0 - 1.0
        x = t * half * 0.62
        r = half * rng.uniform(0.38, 0.55) * (1.0 - 0.2 * abs(t))
        h = high * rng.uniform(0.7, 1.0) * np.sqrt(max(1.0 - 0.75 * t * t, 0.1))
        lumps.append((x, rng.normal(0.0, deep * 0.2), r, h))
    # the body: each lobe a half ellipse in bands, lit from the upper left, darkest low and inside
    for x, z, r, h in lumps:
        for band in range(6):
            f = 1.0 - band / 6.0
            a = np.linspace(0.0, np.pi, 24)
            pts = np.stack([x + np.cos(a) * r * f - r * 0.12 * (1.0 - f), np.sin(a) * h * (0.35 + 0.65 * f)], axis=1) + np.array([at[0], 0.0])
            pts[0, 1] = pts[-1, 1] = -0.01
            tone = dark * (0.55 + 0.5 * (1.0 - f)) + (mid - dark) * 0.25 * (1.0 - f)
            plant.polygon(z + at[1] - 0.2 + 1e-4 * band, pts, tone)
    # the spines: little forks all over the lobes' skins, standing out from them
    made, want = 0, s.get("needles", 6000)
    while made < want:
        x, z, r, h = lumps[rng.integers(len(lumps))]
        a = rng.uniform(0.02, np.pi - 0.02)
        b = rng.uniform(-1.0, 1.0)
        out = np.array([np.cos(a), np.sin(a)])
        place = np.array([x + out[0] * r * np.sqrt(1.0 - 0.6 * b * b), out[1] * h * np.sqrt(1.0 - 0.5 * b * b)]) * rng.uniform(0.9, 1.02)
        if place[1] < 0.01:
            continue
        made += 1
        normal = np.array([out[0] * h, out[1] * r, b * r])
        normal /= np.linalg.norm(normal)
        lit = float(np.clip(0.45 + 0.55 * (normal @ SUN) + rng.normal(0.0, 0.1), 0.0, 1.0)) * np.clip(0.4 + place[1] / high, 0.0, 1.0)
        colour = dark + (mid - dark) * min(lit * 2.0, 1.0) + (bright - mid) * max(lit * 2.0 - 1.0, 0.0)
        if rng.uniform() < s.get("dry_share", 0.2):
            colour = dry * (0.5 + 0.5 * lit)
        long = s.get("needle", 0.03) * rng.uniform(0.6, 1.2)
        aim = np.arctan2(out[1], out[0]) + rng.normal(0.0, 0.35)
        foot = place + np.array([at[0], 0.0])
        zz = z + at[1] + b * r
        for k, turn in enumerate((-0.45, 0.0, 0.45)):   # a three-pronged leaf
            way = np.array([np.cos(aim + turn), np.sin(aim + turn)])
            plant.line(zz + 1e-5 * k, [foot, foot + way * long * (1.0 if k == 1 else 0.8)], s.get("needle_wide", 0.004), colour * (1.0 if k == 1 else 0.9))


# ---- yareta: a cushion as hard as the rock it grows over ----

@material(tone=1.0, dead=0.25, yellow=0.0)
def sa_ground_azorella(p, own, n, s):
    """The skin of a yareta: thousands of tiny packed rosettes, bright green, each a pinhead of light with a
    dark seam round it, so the whole is finely pebbled; brown dead patches where a part of it has died
    (`dead`: how much), and a yellower cast in some (`yellow`)."""
    green = mix(_rgb(84, 134, 44), _rgb(132, 150, 46), s["yellow"])
    pebble = dabs(p, 0.022, 1.0)
    colour = green * (0.8 + 0.34 * pebble)[:, None] * (0.92 + 0.14 * cloud(p, 0.25, 2.0, 2))[:, None]
    # dead patches: rust brown going grey, ragged edged, most on the windward shoulders and low down
    blotch = cloud(p, 0.22, 3.0, 3) + (noise(p, 0.9, 4.0) - 0.5) * 0.4
    dead = ramp(blotch, 0.78 - 0.32 * s["dead"], 0.8 - 0.32 * s["dead"]) * (s["dead"] > 0.0)
    brown = mix(_rgb(128, 94, 58), _rgb(150, 140, 120), dabs(p, 0.15, 5.0)) * (0.82 + 0.3 * pebble)[:, None]
    colour = mix(colour, brown, dead)
    seam = ramp(noise(p, 0.03, 6.0), 0.72, 0.8)   # the dark cracks where the cushion has split into domes
    colour = mix(colour, colour * 0.55, seam * 0.6)
    return colour * s["tone"][:, None], pebble * 0.004 + cloud(p, 0.12, 7.0, 2) * 0.02 - seam * 0.008


def cushion(rng: np.random.Generator, spec: dict) -> Solid:
    """A yareta: `domes` [fewest, most] swollen lobes run together into one hard mound `wide` metres across
    and `height` high, each lobe its own height so the top is lumpy and never one smooth ball, flattened
    on top; where `rock` is given, boulders the cushion has grown over stick out of it and beside it."""
    s = _look(spec)
    solid = Solid(seed=int(rng.integers(1, 10000)), foot=0.02, shadow=0.4)
    half = s["wide"] * 0.5 * rng.uniform(0.9, 1.1)
    high = s["height"] * rng.uniform(0.9, 1.1)
    count = int(rng.integers(s["domes"][0], s["domes"][1] + 1))
    look = {"dead": s.get("dead", 0.25), "yellow": s.get("yellow", 0.0)}
    for k in range(count):
        t = (k + rng.uniform(0.2, 0.8)) / count * 2.0 - 1.0
        x = t * half * 0.72
        r = half * rng.uniform(0.32, 0.5) * (1.0 - 0.25 * abs(t))
        h = high * rng.uniform(0.6, 1.0) * (1.0 - 0.45 * t * t)
        z = rng.normal(0.0, half * 0.15)
        # an egg sunk into the ground, so a lobe is a low swelling; smaller swellings crowd its back, so its
        # skyline is knobbly and no lobe is a smooth ball
        cy = -h * 0.4
        ry = h * 1.4
        rz = r * rng.uniform(0.8, 1.1)
        solid.stone((x, cy, z), (r, ry, rz), sa_ground_azorella, turned(rng.uniform(0, 3), rng.normal(0.0, 0.08)), [], {**look, "tone": rng.uniform(0.9, 1.05)})
        for _ in range(int(rng.integers(5, 11))):
            a = rng.uniform(-0.85, 0.85)
            b = rng.uniform(-0.6, 0.9)
            ux, uz = a, b * np.sqrt(max(1.0 - a * a, 0.0))
            up = np.sqrt(max(1.0 - ux * ux - uz * uz, 0.0))
            at = (x + ux * r * 0.92, cy + up * ry * 0.95, z + uz * rz * 0.92)
            br = r * rng.uniform(0.18, 0.38)
            solid.stone(at, (br, br * rng.uniform(0.45, 0.7), br), sa_ground_azorella, turned(rng.uniform(0, 3)), [], {**look, "tone": rng.uniform(0.88, 1.06)})
    for _ in range(int(rng.integers(*s.get("small", (2, 5))))):   # small young lobes round the edge
        x = rng.choice([-1.0, 1.0]) * half * rng.uniform(0.7, 1.05)
        r = half * rng.uniform(0.1, 0.2)
        solid.stone((x, -r * 0.3, rng.normal(0.0, half * 0.3) + half * 0.15), (r, r * 0.8, r), sa_ground_azorella, None, [], {**look, "tone": rng.uniform(0.9, 1.05)})
    rock = s.get("rock")   # [how many, stone, settings]: boulders it grows over
    if rock:
        stuff = getattr(stone, rock[1])
        for _ in range(int(rng.integers(1, rock[0] + 1))):
            x = rng.uniform(-1.0, 1.0) * half * 0.9
            r = high * rng.uniform(0.25, 0.45)
            stone.block(solid, rng, (x, r * 0.45, rng.uniform(-0.2, 0.25) * half), (r * rng.uniform(1.0, 1.5), r * 0.75, r), stuff, rng.uniform(1.15, 1.4),
                        turned(rng.uniform(0, 3), rng.normal(0.0, 0.15)), 2, dict(rock[2]))
    return solid


# ---- nalca ----

def _gunnera_leaf(plant, rng, z, at, size, tilt, turn, colours, lit, lobes=7):
    """A giant rhubarb leaf seen from the side: a round blade `size` metres across, deeply cut into `lobes`
    toothed lobes, held tilted `tilt` (0 edge on, 1 facing the eye from above) and cupped, its veins fanning
    pale from the stalk."""
    k = 72
    a = np.linspace(0.0, 2.0 * np.pi, k, endpoint=False)
    lobe = np.abs(np.cos(a * lobes / 2.0)) ** 0.6
    tooth = 0.04 * np.sin(a * lobes * 6.0) + rng.normal(0.0, 0.015, k)
    r = size * 0.5 * (0.72 + 0.28 * lobe + tooth)
    x, depth = np.cos(a) * r, np.sin(a) * r
    y = depth * tilt - (r / (size * 0.5)) ** 2 * size * 0.16 * (1.0 - tilt * 0.4) * (0.6 + 0.4 * np.abs(np.cos(a)))   # the rim droops: cupped
    c, s_ = np.cos(turn), np.sin(turn)
    pts = np.stack([x * c - y * s_, x * s_ + y * c], axis=1) + np.asarray(at)
    under = tilt < 0.15
    dark, mid, bright = (np.array(colour, np.float64) for colour in colours)
    base = _tones(colours, lit * (0.55 if under else 1.0)) * rng.normal(1.0, 0.04)
    plant.polygon(z, pts, base)
    # light and shade across the blade's folds: the lobes facing the sun lighter
    for j in range(lobes):
        mid_a = (j + 0.5) / lobes * 2.0 * np.pi
        span = np.pi / lobes * 0.8
        sel = np.abs(((a - mid_a + np.pi) % (2.0 * np.pi)) - np.pi) < span
        idx = np.flatnonzero(sel)
        if len(idx) < 2:
            continue
        shade = rng.uniform(0.7, 1.2) * (1.0 + 0.25 * np.cos(mid_a + 2.3))
        plant.polygon(z + 1e-5, np.concatenate([[np.asarray(at)], pts[idx] * 0.94 + np.asarray(at) * 0.06]), np.clip(base * shade, 0, 255))
    for j in range(140):   # the blade is puckered and crinkled between the veins
        i = int(rng.integers(0, k))
        spot = np.asarray(at) + (pts[i] - np.asarray(at)) * rng.uniform(0.2, 0.9)
        plant.disc(z + 1.5e-5, spot, size * rng.uniform(0.02, 0.05), np.clip(base * rng.uniform(0.78, 1.18), 0, 255), sides=6, squash=max(tilt, 0.3))
    vein = np.minimum(base * 1.3 + 18.0, 255.0)
    for j in range(lobes):
        mid_a = (j + 0.5) / lobes * 2.0 * np.pi
        i = int(mid_a / (2.0 * np.pi) * k) % k
        plant.line(z + 2e-5, [at, np.asarray(at) + (pts[i] - np.asarray(at)) * 0.85], size * 0.012, vein)


def gunnera(rng: np.random.Generator, spec: dict) -> Plant:
    """Nalca (Gunnera tinctoria): `leaves` [fewest, most] giant leaves, each on its own thick, red-flushed,
    prickly stalk rising from a crown at the ground and leaning out, the blades `blade` metres across held
    near level at the top, tilted every way, the youngest still half folded; in a `spike` look the stout
    reddish cone of flowers (or fruit) stands among the stalks."""
    s = _look(spec)
    plant = Plant()
    count = int(rng.integers(s["leaves"][0], s["leaves"][1] + 1))
    tall = s["height"]
    stalk = [np.array(c, np.float64) for c in s["stalk"]]
    for k in range(count):
        out = (k + rng.uniform(0.0, 1.0)) / count * 2.0 - 1.0
        h = tall * rng.uniform(0.3, 1.0) * (1.0 - 0.3 * abs(out))
        z = ((1.0 - h / tall) - 0.4 + rng.normal(0.0, 0.15)) * s.get("deep", 0.6)   # the low leaves stand in front of the tall
        foot = np.array([out * 0.2, -0.3 * z])
        lean = out * rng.uniform(0.25, 0.55)
        size = s["blade"] * rng.uniform(0.7, 1.1) * (h / tall) ** 0.3
        lit = np.clip(0.55 + 0.3 * z / s.get("deep", 0.6) + rng.normal(0.0, 0.12), 0.1, 1.0)
        spine, angle = _ribbon(plant, z, foot, lean, h, lean * rng.uniform(0.2, 0.8), s.get("thick", 0.06), stalk[0] * (0.8 + 0.3 * lit), stalk[1] * (0.8 + 0.3 * lit), pieces=6, outline="stem")
        for j in range(int(h * 28)):   # the prickles: short, soft, pale-tipped spines all up it
            place, heading = _along(spine, angle, rng.uniform(0.0, 0.95))
            side = rng.choice([-1.0, 1.0])
            plant.line(z + 1e-4, [place, place + _way(heading + side * rng.uniform(0.8, 1.4)) * rng.uniform(0.01, 0.025)], 0.006, stalk[1] * rng.uniform(0.9, 1.2))
        top = spine[-1]
        tilt = rng.uniform(0.3, 0.95)   # held up at a slant toward the light: most show their face, wrinkled and veined, few are seen edge on
        turn = -lean * 1.1 + rng.normal(0.0, 0.3)
        _gunnera_leaf(plant, rng, z + 1e-3, top + np.array([0.0, size * 0.05]), size, tilt, turn, s["colours"], lit, lobes=int(rng.integers(5, 9)))
    spike = s.get("spike")   # [how many, height, colour]: the flower cones
    if spike:
        for k in range(spike[0]):
            x = rng.uniform(-0.3, 0.3)
            z = 0.4 + 0.01 * k
            h = spike[1] * rng.uniform(0.7, 1.1)
            colour = np.array(spike[2], np.float64)
            # a cone of short side spikes packed round a thick axis
            plant.polygon(z, [(x - h * 0.18, 0.0), (x + h * 0.18, 0.0), (x + h * 0.02, h), (x - h * 0.02, h)], colour * 0.7)
            for j in range(int(h * 160)):
                t = rng.uniform(0.0, 1.0)
                y = h * t
                w = h * 0.2 * (1.0 - t) ** 0.9 + 0.01
                px = x + rng.uniform(-1.0, 1.0) * w
                lit = np.clip(0.5 - 0.5 * (px - x) / w * 0.6 + rng.normal(0.0, 0.15), 0.0, 1.0)
                plant.disc(z + 1e-4 + 1e-6 * j, (px, y), h * 0.025 * rng.uniform(0.7, 1.3), colour * (0.65 + 0.5 * lit), sides=6, squash=1.4)
    return plant


# ---- aninga ----

def _arrow(plant, z, base, heading, long, wide, colour, rib, lobes=0.38):
    """An arrow-shaped (sagittate) leaf from where its stalk joins, pointing `heading` radians from upright,
    with two back-pointing basal lobes `lobes` of its length."""
    outline = np.array([[0.0, 0.0], [0.15, 0.26], [0.45, 0.5], [0.75, 0.34], [1.0, 0.0], [0.75, -0.34], [0.45, -0.5], [0.15, -0.26],
                        [0.0, 0.0], [-lobes * 0.6, -0.42], [-lobes, -0.3], [-lobes * 0.7, -0.12]])
    outline = np.concatenate([outline, [[0.0, 0.0], [-lobes * 0.7, 0.12], [-lobes, 0.3], [-lobes * 0.6, 0.42]]])
    pts = outline * np.array([long, wide])
    c, s_ = np.cos(heading), np.sin(heading)
    rot = pts @ np.array([[s_, c], [c, -s_]]) + np.asarray(base)
    plant.polygon(z, rot, colour)
    tip = np.asarray(base) + np.array([s_, c]) * long * 0.95
    plant.line(z + 1e-5, [base, tip], max(wide * 0.04, 0.004), rib)


def aninga(rng: np.random.Generator, spec: dict) -> Plant:
    """Aninga (Montrichardia arborescens): a stand of `stems` [fewest, most] straight, unbranched, pale green
    stems `height` metres tall, ringed with leaf scars and a little prickly low down, crowded in mud and
    water, each crowned by a few big arrow-shaped leaves on long stalks that arch out and let the blade
    hang tip down."""
    s = _look(spec)
    plant = Plant()
    count = int(rng.integers(s["stems"][0], s["stems"][1] + 1))
    across, deep = s.get("across", 1.0), s.get("deep", 0.5)
    stem_c = [np.array(c, np.float64) for c in s["stem"]]
    for k in range(count):
        x = rng.uniform(-1.0, 1.0) * across
        z = rng.uniform(-1.0, 1.0) * deep
        h = s["height"] * rng.uniform(0.55, 1.05) * (1.0 - 0.3 * (x / across) ** 2)
        lean = rng.normal(0.0, 0.05) + 0.04 * x / across
        lit = np.clip(0.5 + 0.3 * z / deep + rng.normal(0.0, 0.1), 0.1, 1.0)
        wide = s.get("thick", 0.05) * rng.uniform(0.8, 1.15)
        spine, angle = _ribbon(plant, z, (x, -0.3 * z), lean, h, rng.normal(0.0, 0.04), wide, stem_c[0] * (0.75 + 0.3 * lit), stem_c[1] * (0.75 + 0.3 * lit), pieces=8, outline="stem")
        for j in range(int(h / 0.12)):   # leaf scars
            place, heading = _along(spine, angle, (j + 0.5) * 0.12 / h)
            right = np.array([np.cos(heading), -np.sin(heading)]) * wide * 0.45
            plant.line(z + 1e-5, [place - right, place + right], 0.004, stem_c[0] * 0.7)
        top = spine[-1]
        for j in range(int(rng.integers(s["leaves"][0], s["leaves"][1] + 1))):
            side = rng.choice([-1.0, 1.0])
            out = side * rng.uniform(0.2, 0.9)
            reach = s["stalk"] * rng.uniform(0.7, 1.1)
            lz = z + rng.normal(0.0, 0.05) + 0.001 * j
            pet, pet_angle = _ribbon(plant, lz, top, out * 0.6, reach, out * 0.8, wide * 0.4, stem_c[0], stem_c[1] * (0.8 + 0.3 * lit), pieces=4, outline="stem")
            seen = rng.uniform(0.35, 1.0)   # a blade turned edge on looks narrow
            long = s["blade"] * rng.uniform(0.75, 1.1)
            heading = side * rng.uniform(1.9, 2.8)   # hanging tip down and out
            tone = _tones(s["colours"], np.clip(lit * (0.5 + 0.6 * seen) + rng.normal(0.0, 0.08), 0.0, 1.0))
            _arrow(plant, lz + 5e-4, pet[-1], heading, long, long * 0.6 * seen, tone, np.minimum(tone * 1.25 + 12, 255.0))
        if rng.uniform() < s.get("spathe", 0.0):   # a pale yellow-white spathe among the stalk bases
            plant.disc(z + 0.002, top + np.array([side * 0.05, -0.05]), 0.03, (230, 222, 170), sides=8, squash=3.0, turn=0.2 * side)
    return plant


# ---- roadside things ----

@material(r=230.0, g=230.0, b=226.0, wear=0.2)
def sa_ground_paint(p, own, n, s):
    """House paint on render, tin or wood: flat colour a little uneven in broad soft patches, sun-faded on top,
    and dirtier low down where rain splashes it, never streaked."""
    colour = np.stack([s["r"], s["g"], s["b"]], axis=1) * (0.96 + 0.06 * cloud(p, 0.12, 1.0, 2))[:, None]
    dirt = ramp(-p[:, 1], -0.25, 0.05) * s["wear"] * (0.6 + 0.4 * cloud(p, 0.06, 2.0, 2))
    colour = mix(colour, colour * np.array([0.78, 0.7, 0.62]), dirt * 0.6)
    fade = ramp(cloud(p, 0.15, 3.0, 2), 0.55, 0.85) * s["wear"]
    colour = mix(colour, np.minimum(colour * 0.92 + 30.0, 255.0), fade * 0.4)
    return colour, np.zeros(len(p))


@material(r=200.0, g=220.0, b=230.0, clear=0.6)
def sa_ground_plastic(p, own, n, s):
    """A plastic bottle or flower: its colour, with a bright sheen down the side that faces the sky and
    (where `clear`) the pale greyed look of clear plastic full of dust."""
    colour = np.stack([s["r"], s["g"], s["b"]], axis=1)
    colour = mix(colour, _rgb(200, 204, 200), s["clear"] * 0.4)
    sheen = ramp(n[:, 0] * -0.6 + n[:, 1] * 0.4 + n[:, 2] * 0.6, 0.55, 0.75)
    colour = mix(colour, _rgb(250, 252, 252), sheen * 0.6)
    return colour * (0.95 + 0.1 * dabs(p, 0.02, 1.0))[:, None], np.zeros(len(p))


def _house(build, rng, x, y, w, h, d, walls, roof, wear, door=True):
    """A small house-shaped box on its floor at height y: walls, a gable roof of two slabs, and a dark
    opening (often glazed) in the front gable end facing the road."""
    build.box((x - w * 0.5, y + h * 0.5, 0.0), (x + w * 0.5, y + h * 0.5, 0.0), h, d, sa_ground_paint, _paint_look(walls, wear))
    pitch = h * rng.uniform(0.45, 0.7)
    for side in (-1.0, 1.0):
        a = np.array([x + side * (w * 0.5 + 0.03), y + h - 0.01, 0.0])
        b = np.array([x, y + h + pitch, 0.0])
        build.box(a, b, 0.03, d * 1.15, sa_ground_paint, _paint_look(roof, wear))
    build.box((x - w * 0.36, y + h + pitch * 0.25, 0.0), (x + w * 0.36, y + h + pitch * 0.25, 0.0), pitch * 0.5, d * 0.95, sa_ground_paint, _paint_look(walls, wear))
    if door:   # the opening, dark inside, with a candle's soot round it
        build.box((x - w * 0.27, y + h * 0.48, d * 0.5), (x + w * 0.27, y + h * 0.48, d * 0.5), h * 0.62, 0.02, sa_ground_paint, _paint_look((40, 34, 32), 0.0))
    return y + h + pitch


def _paint_look(colour, wear):
    return {"r": float(colour[0]), "g": float(colour[1]), "b": float(colour[2]), "wear": wear}


def _bottle(build, rng, at, lying=False, colour=None, z=0.0):
    """A plastic water bottle left for the Difunta Correa, mostly clear and part full, with a coloured cap."""
    colour = colour or [(200, 222, 236), (196, 226, 214), (226, 230, 232), (170, 210, 236), (140, 196, 150)][int(rng.integers(0, 5))]
    look = {"r": float(colour[0]), "g": float(colour[1]), "b": float(colour[2]), "clear": rng.uniform(0.2, 0.6)}
    cap = [(30, 80, 200), (230, 230, 230), (40, 140, 60), (210, 40, 40)][int(rng.integers(0, 4))]
    cap_look = {"r": float(cap[0]), "g": float(cap[1]), "b": float(cap[2]), "clear": 0.0}
    long, r = rng.uniform(0.26, 0.34), rng.uniform(0.04, 0.05)
    a = np.asarray(at, np.float64)
    if lying:
        way = rng.uniform(0.0, 2.0 * np.pi)
        a = a + np.array([0.0, r, 0.0])
        d = np.array([np.cos(way), 0.0, np.sin(way)])
    else:
        d = np.array([rng.normal(0.0, 0.08), 1.0, rng.normal(0.0, 0.08)])
        d /= np.linalg.norm(d)
    build.rod([a, a + d * long * 0.72, a + d * long * 0.86, a + d * long], [r, r, r * 0.4, r * 0.35], sa_ground_plastic, look, grounded=False)
    build.egg(a + d * long * 1.02, (r * 0.4, r * 0.3, r * 0.4), sa_ground_plastic, cap_look)


def _flowers(build, rng, at, count, spread):
    colours = [(226, 40, 60), (240, 220, 60), (250, 250, 250), (220, 90, 170), (90, 120, 230), (250, 140, 40)]
    for _ in range(count):
        c = colours[int(rng.integers(0, len(colours)))]
        p = np.asarray(at, np.float64) + rng.normal(0.0, spread, 3) * np.array([1.0, 0.4, 0.6])
        build.rod([p - (0.0, 0.18, 0.0), p], 0.006, sa_ground_plastic, {"r": 60.0, "g": 120.0, "b": 50.0, "clear": 0.0}, grounded=False)
        build.egg(p, (0.035, 0.03, 0.035), sa_ground_plastic, {"r": float(c[0]), "g": float(c[1]), "b": float(c[2]), "clear": 0.0})


def shrine(rng: np.random.Generator, spec: dict) -> Solid:
    """An animita: a little painted house for the soul of someone who died on the road, about `height`
    metres to its roof's ridge, on a `stand` ("post", "plinth" or "ground"), with plastic flowers and a
    cross; `bottles` [fewest, most] water bottles heaped round it make a Difunta Correa shrine."""
    s = _look(spec)
    number = spec.get("number", 0)
    solid = Solid(seed=int(rng.integers(1, 10000)), foot=0.01, shadow=0.45)
    side = -1.0 if number % 2 else 1.0
    build = jg._Build(solid, turned(about_y=side * rng.uniform(0.25, 0.6)))
    wear = s.get("wear", 0.25)
    walls, roof = s.get("walls", (236, 236, 230)), s.get("roof", (40, 90, 170))
    stand = s.get("stand", "post")
    w = s.get("house", 0.4) * rng.uniform(0.9, 1.1)
    h, d = w * 0.75, w * 0.8
    if stand == "post":
        y = s["height"] - h * 1.6
        build.box((0.0, -0.05, 0.0), (0.0, y, 0.0), 0.09, 0.09, sa_ground_paint, _paint_look(s.get("post", (120, 110, 100)), 0.5), grounded=True)
        build.box((-w * 0.6, y + 0.015, 0.0), (w * 0.6, y + 0.015, 0.0), 0.03, d * 1.2, sa_ground_paint, _paint_look(walls, wear))
    elif stand == "plinth":
        y = s["height"] - h * 1.6
        build.box((-w * 0.75, y * 0.5 - 0.03, 0.0), (w * 0.75, y * 0.5 - 0.03, 0.0), y + 0.06, d * 1.4, sa_ground_paint, _paint_look(s.get("base", (200, 196, 186)), wear), grounded=True)
    else:
        y = 0.0
    ridge = _house(build, rng, 0.0, y, w, h, d, walls, roof, wear)
    cross = s.get("cross", (250, 250, 250))
    build.box((0.0, ridge - 0.02, 0.0), (0.0, ridge + w * 0.4, 0.0), 0.025, 0.025, sa_ground_paint, _paint_look(cross, 0.1))
    build.box((-w * 0.12, ridge + w * 0.28, 0.0), (w * 0.12, ridge + w * 0.28, 0.0), 0.025, 0.025, sa_ground_paint, _paint_look(cross, 0.1))
    if s.get("flowers", 0):
        _flowers(build, rng, (0.0, y + 0.12 if stand != "ground" else 0.12, d * 0.7), s["flowers"], 0.12)
        if stand != "ground":
            _flowers(build, rng, (0.0, 0.12, d * 0.8), s["flowers"] // 2, 0.15)
    bottles = s.get("bottles")
    if bottles:
        n = int(rng.integers(bottles[0], bottles[1] + 1))
        reach = s.get("heap", 0.8)
        pile = s.get("pile", 0.3)
        # the heap itself: bottles on bottles, a low mound of pale plastic under the ones that show, and in
        # front of it row on row of bottles standing shoulder to shoulder, climbing the mound to the shrine
        build.egg((0.0, -pile * 0.3, 0.2), (reach * 0.8, pile * 0.95, reach * 0.45), sa_ground_plastic, {"r": 176.0, "g": 196.0, "b": 206.0, "clear": 0.7}, grounded=True)
        placed = 0
        rows = int(reach / 0.09)
        for row in range(rows):
            r = reach * (1.0 - row / rows)
            ring = int(np.pi * r / 0.085)
            for k in range(ring):
                if placed >= n:
                    break
                a = (k + rng.uniform(0.2, 0.8)) / max(ring, 1) * np.pi
                x, z = np.cos(a) * r, np.sin(a) * r * 0.5 + 0.2
                top = pile * max(0.0, 1.0 - (r / reach) ** 2) ** 0.5 * 0.85
                _bottle(build, rng, (x, top, z), lying=rng.uniform() < 0.15)
                placed += 1
    return solid


def cairn(rng: np.random.Generator, spec: dict) -> Solid:
    """An apacheta: a cairn of loose stones heaped by passing travellers at a pass or a bend, `height` metres,
    rough and lopsided, the stones of the hillside (`stuff`, a stone.py material, with its `look`), each
    one laid on the ones below; the biggest at the foot, a pointed one on top."""
    s = _look(spec)
    number = spec.get("number", 0)
    solid = Solid(seed=int(rng.integers(1, 10000)), foot=0.02, shadow=0.42)
    stuff = getattr(stone, s.get("stuff", "basalt"))
    high = s["height"] * rng.uniform(0.9, 1.1)
    base = high * s.get("base", 0.55) * rng.uniform(0.85, 1.15)
    lean = (-1.0 if number % 2 else 1.0) * rng.uniform(0.0, 0.12) * high
    y = 0.0
    size = s.get("stone", 0.16)
    while y < high * 0.9:
        t = y / high
        r = base * (1.0 - t) ** s.get("shape", 0.9) + size * 0.3
        middle = lean * t
        ring = max(int(2.0 * np.pi * r / (size * 1.6)), 1)
        for k in range(ring):
            a = (k + rng.uniform(0.0, 0.6)) / ring * 2.0 * np.pi
            if np.sin(a) < -0.5 and rng.uniform() < 0.6:
                continue   # the back half is hidden anyway
            rr = size * rng.uniform(0.7, 1.3) * (1.25 - 0.5 * t)
            at = (middle + np.cos(a) * r * rng.uniform(0.75, 1.0), y + rr * 0.55, np.sin(a) * r * 0.8)
            look = {**s.get("look", {}), "tone": s.get("look", {}).get("tone", 1.0) * rng.normal(1.0, 0.06)}
            stone.block(solid, rng, at, (rr * rng.uniform(1.0, 1.6), rr * rng.uniform(0.55, 0.85), rr * rng.uniform(0.8, 1.2)), stuff, rng.uniform(1.15, 1.4),
                        turned(rng.uniform(0, 3), rng.normal(0.0, 0.2)), 2, look, grounded=y < size)
        # a core so no sky shows through
        solid.stone((middle, y + size * 0.4, 0.0), (r * 0.8, size * 0.9, r * 0.7), stuff, None, [], {**s.get("look", {}), "tone": 0.6})
        y += size * rng.uniform(0.75, 1.0) * (1.2 - 0.4 * t)
    top = size * 0.9
    stone.block(solid, rng, (lean, y + top * 0.8, 0.0), (top * 0.6, top * 1.2, top * 0.6), stuff, 1.2, turned(rng.uniform(0, 3), rng.normal(0.0, 0.15)), 1, s.get("look", {}))
    for _ in range(int(rng.integers(2, 6))):   # stones fallen from it
        x = rng.choice([-1.0, 1.0]) * base * rng.uniform(1.0, 1.5)
        r = size * rng.uniform(0.5, 0.9)
        stone.block(solid, rng, (x, r * 0.4, rng.uniform(0.0, 0.5) * base), (r * 1.2, r * 0.6, r), stuff, 1.25, turned(rng.uniform(0, 3), 0.0), 1, s.get("look", {}))
    if s.get("flag"):   # a cross or a stick with a scrap of cloth, as some carry
        colour = s["flag"]
        b = jg._Build(solid)
        b.rod([(lean, y, 0.0), (lean, y + high * 0.5, 0.0)], 0.015, sa_ground_paint, _paint_look((130, 110, 80), 0.3), grounded=False)
        b.box((lean - 0.12, y + high * 0.38, 0.0), (lean + 0.12, y + high * 0.38, 0.0), 0.03, 0.03, sa_ground_paint, _paint_look((130, 110, 80), 0.3))
        b.box((lean + 0.02, y + high * 0.47, 0.02), (lean + 0.2, y + high * 0.42, 0.02), 0.08, 0.01, sa_ground_paint, _paint_look(colour, 0.4))
    return solid


# ---- chusquea ----

def canes(rng: np.random.Generator, spec: dict) -> Plant:
    """A Chusquea thicket: `canes` [fewest, most] thin solid canes from clumps along `across` metres, fanning
    out from the foot and arching over under their own weight (`arch`: how far a cane's top turns, radians),
    so the thicket is a heap of hoops, not a grove of poles; at every joint above the bare foot a whorl of
    many short twigs, each ending in a spray of small narrow leaves (jp_ground's sprays and leaf painter)."""
    s = _look(spec)
    plant = Plant()
    count = int(rng.integers(s["canes"][0], s["canes"][1] + 1))
    across, deep = s["across"], s.get("deep", 0.6)
    many = s.get("clumps", 3)
    # the clumps spread evenly along the thicket, each a little off its place, so no gap opens in the middle
    clumps = [((k + 0.5) / many * 2.0 - 1.0 + rng.uniform(-0.25, 0.25) / many) * across * 0.75 for k in range(many)]
    places, ways, lengths, widths = [], [], [], []
    for n in range(count):
        middle = clumps[n % len(clumps)]
        x = middle + rng.normal(0.0, 0.25)
        z = rng.uniform(-1.0, 1.0) * deep
        out = np.clip(0.5 * x / across + rng.normal(0.0, 0.5), -2.0, 2.0) * 0.5   # leaning a little out from the thicket's middle
        side = 1.0 if rng.normal(0.5 * x / across, 0.7) > 0.0 else -1.0     # but arching over either way, so the top is a tangle of hoops
        tall = s["height"] * rng.uniform(0.55, 1.1)
        lean = out * s.get("splay", 0.25)
        bend = side * s.get("arch", 1.4) * rng.uniform(0.5, 1.3)
        here = np.clip(0.75 + 0.25 * z / deep, 0.4, 1.0)
        old = rng.uniform() < s.get("old", 0.25)
        cane = [np.array(c, np.float64) * here for c in (s["old_colours"] if old else s["colours"])]
        spine, angle = _ribbon(plant, z, (x, -0.3 * z), lean, tall, bend, s.get("thick", 0.016), cane[0], cane[1], pieces=14, outline="stem", power=s.get("power", 1.6))
        joint = s.get("internode", 0.2)
        at = joint * rng.uniform(0.6, 1.4)
        while at < tall * 0.98:
            share = at / tall
            place, heading = _along(spine, angle, share)
            plant.line(z + 1e-5, [place - np.array([np.cos(heading), -np.sin(heading)]) * 0.012, place + np.array([np.cos(heading), -np.sin(heading)]) * 0.012], 0.006, np.array(s["node"]) * here)
            if share > s.get("bare", 0.15):
                for _ in range(int(rng.integers(*s.get("whorl", (3, 7))))):
                    way = np.array([rng.normal(0.0, 1.0), rng.uniform(-0.6, 0.5), rng.normal(0.0, 1.0)])
                    way /= np.linalg.norm(way)
                    reach = s.get("twig", 0.2) * rng.uniform(0.5, 1.2) * (1.2 - 0.5 * share)
                    start = np.array([place[0], place[1], z])
                    end = start + way * reach
                    plant.line(z + way[2] * reach * 0.5, [start[:2], end[:2]], 0.004, np.array(s["twig_colour"]) * here)
                    jg._spray(rng, end, way, s, places, ways, lengths, widths)
            at += joint * rng.uniform(0.8, 1.2)
    jg._paint_leaves(plant, rng, np.array(places), np.array(ways), np.array(lengths), np.array(widths), s["leaves"], s.get("dense", 1.2))
    return plant


KINDS = {
    # Jarava ichu and its kin: a dense golden-straw tussock of fine stiff blades arching out, feathery silver heads above in summer
    "ichu": ("grass", "S", 6, {
        "height": 0.7, "blades": 620, "foot": 0.16, "splay": 0.7, "droop": 0.9, "wide": 0.0055, "colours": ICHU, "dry": (232, 214, 160), "dry_share": 0.4, "flat": 0.15, "least": 0.5, "power": 1.8,
        "thatch": [50, (150, 132, 96)],
        "culms": {"count": 40, "height": 0.95, "least": 0.65, "splay": 0.45, "lean": 0.09, "bend": 0.15, "nod": 0.35, "wide": 0.004, "colours": STRAW_STALK,
                  "head": {"kind": "panicle", "colour": (196, 182, 140), "long": 0.22, "wide": 0.005, "branches": 12, "open": 0.18, "spikelets": 3, "share": 0.9}},
        "looks": [
            {},
            {"height": 0.55, "foot": 0.13, "blades": 480, "culms": {"count": 8, "height": 0.75}},
            {"height": 0.85, "foot": 0.2, "blades": 760, "tilt": 0.18, "culms": {"count": 50, "height": 1.15}},
            {"colours": ICHU_GREEN, "dry_share": 0.3, "culms": {"count": 20, "colours": [(130, 130, 80), (190, 184, 120)]}},   # after the summer rains, a green heart
            {"tufts": (2, 3), "across": 0.35, "deep": 0.1, "ends": 0.2, "vary": 0.35, "height": 0.6, "blades": 520, "culms": {"count": 26}},
            {"height": 0.4, "foot": 0.12, "blades": 400, "dry_share": 0.6, "culms": {"count": 0}},       # grazed by llamas, all straw
        ]}),
    # Calamagrostis of the páramo: a coarse upright tussock, straw-green at the heart, a skirt of dead grey-brown leaves hanging round it
    "paramo_grass": ("grass", "S", 6, {
        "height": 0.8, "blades": 1100, "foot": 0.22, "splay": 0.6, "droop": 0.8, "power": 1.6, "wide": 0.007, "colours": PARAMO, "dry": (170, 160, 130), "dry_share": 0.35, "ruffle": 0.18, "least": 0.45,
        "mound": [0.35, [(66, 58, 46), (118, 108, 90), (160, 152, 132)]],
        "culms": {"count": 18, "height": 0.75, "least": 0.6, "splay": 0.3, "lean": 0.08, "bend": 0.12, "wide": 0.004, "colours": [(120, 120, 80), (188, 180, 130)],
                  "head": {"kind": "spike", "colour": (196, 184, 140), "long": 0.13, "wide": 0.012, "share": 0.9}},
        "looks": [
            {},
            {"height": 0.95, "foot": 0.26, "blades": 1300, "culms": {"count": 26, "height": 0.9}},
            {"height": 0.6, "foot": 0.18, "blades": 900, "dry_share": 0.55, "culms": {"count": 6}},
            {"tufts": (2, 3), "across": 0.4, "deep": 0.12, "ends": 0.2, "vary": 0.3, "blades": 800, "culms": {"count": 10}},
            {"height": 0.75, "dry_share": 0.25, "colours": [(56, 72, 40), (110, 132, 70), (170, 186, 108)], "culms": {"count": 12}},
            {"height": 0.85, "foot": 0.24, "dry_share": 0.7, "colours": [(80, 76, 54), (140, 132, 96), (190, 182, 140)], "culms": {"count": 4}},   # burnt back and regrowing grey
        ]}),
    # Festuca gracillima, Pappostipa speciosa: a tight hard grey-green tussock of wiry rolled leaves, straw tips, knee-high at most
    "coiron": ("grass", "S", 6, {
        "height": 0.4, "blades": 520, "foot": 0.1, "splay": 0.55, "droop": 0.35, "power": 2.0, "wide": 0.004, "colours": COIRON, "dry": (196, 184, 140), "dry_share": 0.35, "flat": 0.1, "ruffle": 0.14, "least": 0.55,
        "thatch": [40, (140, 132, 112)],
        "culms": {"count": 16, "height": 0.55, "least": 0.6, "splay": 0.35, "lean": 0.08, "bend": 0.1, "wide": 0.003, "colours": STRAW_STALK,
                  "head": {"kind": "panicle", "colour": (200, 188, 150), "long": 0.07, "wide": 0.007, "branches": 4, "open": 0.3, "spikelets": 2, "share": 0.8}},
        "looks": [
            {},
            {"colours": COIRON_YELLOW, "dry_share": 0.5, "tilt": 0.18},                                        # the wind-combed, yellowed coirón of late summer
            {"height": 0.3, "foot": 0.08, "blades": 380, "culms": {"count": 4}},
            {"height": 0.5, "foot": 0.13, "blades": 680, "culms": {"count": 24, "height": 0.7}},
            {"tufts": (2, 3), "across": 0.3, "deep": 0.08, "ends": 0.25, "vary": 0.35, "blades": 380, "colours": COIRON_YELLOW, "dry_share": 0.45},
            {"height": 0.45, "colours": COIRON, "dry_share": 0.2, "tilt": -0.15, "culms": {"count": 30, "height": 0.62}},
        ]}),
    # Nassella tenuissima and the pampas needle grasses: a soft fountain of hair-fine leaves, pale silky heads
    "flechilla": ("grass", "S", 6, {
        "height": 0.45, "blades": 900, "foot": 0.08, "splay": 0.9, "droop": 1.5, "power": 1.3, "wide": 0.0032, "colours": FLECHILLA, "dry": (226, 214, 166), "dry_share": 0.35, "flat": 0.05, "ruffle": 0.25, "least": 0.6,
        "culms": {"count": 60, "height": 0.62, "least": 0.6, "splay": 0.8, "lean": 0.12, "bend": 0.3, "nod": 0.7, "wide": 0.0025, "colours": [(160, 156, 106), (220, 212, 164)],
                  "head": {"kind": "fluff", "colour": (206, 196, 150), "fluff": (240, 234, 210), "long": 0.05, "wide": 0.006, "count": 5, "share": 0.95}},
        "looks": [
            {},
            {"tilt": 0.35, "culms": {"count": 70}},                                    # blown over
            {"colours": FLECHILLA_GREEN, "dry_share": 0.12, "culms": {"count": 14, "colours": [(110, 130, 70), (170, 180, 110)]}},    # early spring, fresh green
            {"height": 0.55, "foot": 0.1, "blades": 1100, "culms": {"count": 80, "height": 0.75}},
            {"tufts": (3, 4), "across": 0.35, "deep": 0.1, "ends": 0.3, "vary": 0.3, "blades": 600, "culms": {"count": 40}},
            {"height": 0.35, "blades": 700, "tilt": -0.25, "culms": {"count": 45, "height": 0.5}},
        ]}),
    # Trachypogon spicatus and the savanna bunchgrasses of the Llanos and cerrado: an open wiry bunch, tall culms with feathery awned racemes
    "llanos_grass": ("grass", "S", 6, {
        "height": 0.55, "blades": 260, "foot": 0.1, "splay": 0.5, "droop": 0.7, "wide": 0.008, "colours": LLANOS_GREEN, "dry": (190, 172, 110), "dry_share": 0.2, "flat": 0.2, "ruffle": 0.25,
        "thatch": [24, (150, 130, 90)],
        "culms": {"count": 22, "height": 1.15, "least": 0.65, "splay": 0.3, "lean": 0.09, "bend": 0.15, "wide": 0.004, "colours": [(110, 100, 64), (176, 150, 96)],
                  "leaves": [3, 0.18, 0.006, 0.45, 0.8, 0.6],
                  "head": {"kind": "spike", "colour": (166, 120, 76), "long": 0.15, "wide": 0.008, "awns": 14, "share": 0.85}},
        "looks": [
            {},
            {"colours": LLANOS_DRY, "dry": (226, 206, 150), "dry_share": 0.5, "culms": {"colours": [(160, 130, 80), (214, 190, 130)], "head": {"colour": (196, 170, 120)}}},   # dry season, cured straw
            {"height": 0.45, "culms": {"count": 8, "height": 0.85}},
            {"colours": LLANOS_DRY, "dry": (226, 206, 150), "dry_share": 0.6, "height": 0.6, "foot": 0.13, "tilt": 0.2, "culms": {"count": 30, "colours": [(160, 130, 80), (214, 190, 130)], "head": {"colour": (196, 170, 120)}}},
            {"tufts": (2, 3), "across": 0.3, "deep": 0.1, "ends": 0.2, "vary": 0.35, "culms": {"count": 14}},
            {"height": 0.25, "foot": 0.09, "blades": 200, "colours": [(30, 74, 30), (72, 136, 52), (140, 196, 90)], "dry_share": 0.05, "culms": {"count": 0}},   # green flush after the dry-season fire
        ]}),
    # Cortaderia selloana: a huge fountain of long saw-edged leaves, tall stems carrying dense silky cream plumes in late summer and autumn
    "pampas_grass": ("jp_susuki", "M", 5, {
        "leaves": PAMPAS_LEAVES, "stem": PAMPAS_STEM, "plume": PAMPAS_PLUME,
        "looks": [
            {},
            {"leaves": {"height": 2.1, "foot": 0.36, "blades": 400}, "stem": {"height": 3.3, "count": (22, 30)}},
            {"stem": {"count": (0, 0)}},                                                                                          # spring and early summer: leaves only
            {"leaves": {"height": 1.4, "foot": 0.22, "blades": 240}, "stem": {"height": 2.2, "count": (8, 12)}, "plume": {"colour": (196, 170, 160), "sheen": (240, 222, 214)}},   # pink-flushed fresh plumes
            {"leaves": {"colours": PAMPAS_WINTER, "dry": (206, 192, 150), "dry_share": 0.5, "rib": (214, 204, 170)}, "stem": {"colours": [(140, 120, 86), (196, 178, 136)]},
             "plume": {"colour": (178, 164, 136), "sheen": (220, 210, 190), "open": 0.35, "droop": 0.4, "fluff": 0.8}},                                                    # winter, plumes gone ragged
        ]}),
    # ---- shrubs ----
    # Parastrephia lepidophylla and Baccharis tola: a low, open, twiggy grey-green shrub of scale leaves, resinous, never a neat dome
    "tola": ("shrub", "M", 5, {
        "bushes": (2, 3), "across": 0.35, "deep": 0.2, "ends": 0.3, "vary": 0.35,
        "bush": {"height": 1.0, "wide": 0.6, "leaves": TOLA_LEAF, "wood": TOLA_WOOD, "stems": 9, "count": 9000, "leaf_long": 0.026, "shape": "lance", "habit": "up", "outline": "round",
                 "leaf": {"wide": 0.012, "spread": 0.045}, "girth": 0.016, "splay": 0.85, "gnarl": 0.55, "wave": 0.16, "dense": 1.1, "dead": 0.5, "twig": 0.003, "leafy": 14.0, "up": 0.25,
                 "crown": {"from": 1.2, "clumps": 8, "clump": 0.15, "shell": 0.85, "points": 1100}},
        "looks": [
            {},
            {"bush": {"height": 0.7, "wide": 0.75, "count": 7000}, "across": 0.45},
            {"bush": {"height": 1.4, "wide": 0.55, "count": 11000, "outline": "vee"}, "bushes": (2, 2), "across": 0.3},
            {"bush": {"count": 5500, "dead": 0.9}, "bushes": (1, 2)},                                                  # old and half dead, browsed
            {"bush": {"height": 0.9, "leaves": [(70, 70, 40), (130, 126, 80), (184, 176, 120)]}, "blooms": [{"kind": "berry", "share": 0.12, "size": 0.012, "most": 4, "colours": [(220, 186, 60), (240, 214, 100)]}]},   # in flower
        ]}),
    # Chuquiraga jussieui: stiff upright stems clothed in tiny sharp glossy leaves, an orange flower head on the end of nearly every one
    "chuquiraga": ("shrub", "S", 5, {
        "bushes": (2, 3), "across": 0.25, "deep": 0.15, "ends": 0.25, "vary": 0.35,
        "bush": {"height": 0.9, "wide": 0.45, "leaves": CHUQUI_LEAF, "wood": CHUQUI_WOOD, "stems": 16, "count": 8000, "leaf_long": 0.02, "shape": "lance", "habit": "any", "outline": "round",
                 "leaf": {"wide": 0.01, "spread": 0.03}, "girth": 0.014, "splay": 0.7, "gnarl": 0.2, "dense": 1.2, "dead": 0.3, "twig": 0.004, "leafy": 16.0, "up": 0.4,
                 "crown": {"from": 1.0, "clumps": 22, "clump": 0.09, "shell": 0.6, "points": 1200}},
        "blooms": [{"kind": "catkin", "share": 0.55, "size": 0.045, "thick": 0.55, "most": 1, "colours": [(250, 140, 30), (210, 96, 24)]}],
        "looks": [
            {},
            {"bush": {"height": 0.6, "wide": 0.55, "count": 6000}, "bushes": (3, 4), "across": 0.3},
            {"bush": {"height": 1.3, "count": 10000}, "blooms": [{"kind": "catkin", "share": 0.8, "size": 0.05, "thick": 0.55, "most": 1, "colours": [(250, 150, 36), (214, 100, 26)]}]},
            {"blooms": [{"kind": "catkin", "share": 0.2, "size": 0.04, "thick": 0.55, "most": 1, "colours": [(220, 130, 50), (150, 90, 40)]}]},
            {"bush": {"height": 1.0, "wide": 0.5}, "bushes": (2, 2)},
        ]}),
    # Berberis microphylla: a stiff, dense, spiny bush of tiny dark leaves; yellow flowers in spring, blue-black berries in summer
    "calafate": ("shrub", "M", 5, {
        "bushes": (2, 3), "across": 0.4, "deep": 0.25, "ends": 0.3, "vary": 0.35,
        "bush": {"height": 1.3, "wide": 0.62, "leaves": CALAFATE_LEAF, "wood": CALAFATE_WOOD, "stems": 8, "count": 4200, "leaf_long": 0.018, "shape": "oval", "habit": "any", "outline": "vee",
                 "leaf": {"wide": 0.011, "spread": 0.03}, "girth": 0.03, "splay": 0.7, "gnarl": 0.55, "wave": 0.14, "dense": 1.3, "dead": 0.55, "twig": 0.004, "leafy": 12.0, "up": 0.35,
                 "crown": {"from": 1.2, "clumps": 10, "clump": 0.13, "shell": 0.85, "points": 1200}},
        "looks": [
            {"blooms": [{"kind": "berry", "share": 0.35, "size": 0.012, "where": "twigs", "leafy": 12.0, "most": 3, "colours": [(255, 206, 40), (255, 232, 120)]}]},     # spring, yellow
            {"blooms": [{"kind": "berry", "share": 0.3, "size": 0.012, "where": "twigs", "leafy": 12.0, "most": 3, "colours": [(30, 30, 56), (96, 100, 140)]}]},       # summer, berries
            {"bush": {"height": 2.2, "wide": 0.55, "count": 5600}, "bushes": (2, 3), "across": 0.55},
            {"bush": {"height": 0.8, "wide": 0.75, "count": 3000}},
            {"bush": {"leaves": [(40, 26, 20), (96, 60, 40), (150, 104, 70)]}},                                                                                        # autumn, bronzed
        ]}),
    # Mulguraea (Junellia) tridens: a low, dense bush of tiny dark leaves on stiff upright twigs, almost black from a distance; cream flowers in spring
    "mata_negra": ("shrub", "S", 5, {
        "bushes": (2, 4), "across": 0.35, "deep": 0.15, "ends": 0.3, "vary": 0.4,
        "bush": {"height": 0.6, "wide": 0.7, "leaves": MATA_NEGRA_LEAF, "wood": MATA_NEGRA_WOOD, "stems": 12, "count": 3400, "leaf_long": 0.012, "shape": "lance", "habit": "up", "outline": "round",
                 "leaf": {"wide": 0.007, "spread": 0.025}, "girth": 0.02, "splay": 0.6, "gnarl": 0.35, "dense": 1.4, "dead": 0.6, "twig": 0.004, "leafy": 16.0, "up": 0.25,
                 "crown": {"from": 1.2, "clumps": 18, "clump": 0.09, "shell": 0.6, "points": 1000}},
        "looks": [
            {},
            {"blooms": [{"kind": "berry", "share": 0.4, "size": 0.012, "most": 4, "colours": [(236, 230, 206), (250, 246, 230)]}]},
            {"bush": {"height": 0.45, "wide": 0.85, "count": 2600}, "bushes": (3, 4), "across": 0.45},
            {"bush": {"height": 0.8, "wide": 0.6, "count": 4200}},
            {"bush": {"count": 2400, "dead": 1.2}, "bushes": (2, 3)},
        ]}),
    # Fuchsia magellanica: an arching, open shrub of thin reddish stems hung all over with red-and-purple bells
    "fuchsia": ("shrub", "M", 5, {
        "bushes": (1, 2), "across": 0.4, "deep": 0.2,
        "bush": {"height": 2.6, "wide": 0.6, "leaves": FUCHSIA_LEAF, "wood": FUCHSIA_WOOD, "stems": 8, "count": 4200, "leaf_long": 0.04, "shape": "lance", "habit": "hang", "outline": "umbrella",
                 "leaf": {"wide": 0.016, "spread": 0.04, "droop": 0.02}, "girth": 0.04, "splay": 0.85, "gnarl": 0.3, "wave": 0.12, "lean": 0.18, "dense": 1.0, "dead": 0.25, "twig": 0.005, "leafy": 8.0, "up": -0.1,
                 "crown": {"from": 1.0, "clumps": 20, "clump": 0.1, "shell": 0.6, "points": 1200}},
        "blooms": [{"kind": "catkin", "share": 0.45, "size": 0.05, "thick": 0.3, "most": 3, "hang": True, "where": "twigs", "leafy": 8.0, "colours": [(110, 40, 140), (214, 30, 54)]}],
        "looks": [
            {},
            {"bush": {"height": 2.0, "wide": 0.7, "count": 3400}},
            {"bush": {"height": 3.0, "wide": 0.55, "count": 5000}, "bushes": (2, 2), "across": 0.6},
            {"bush": {"height": 1.6, "wide": 0.75, "count": 3000}, "blooms": [{"kind": "catkin", "share": 0.6, "size": 0.06, "thick": 0.28, "most": 3, "hang": True, "where": "twigs", "leafy": 8.0, "colours": [(236, 90, 40), (220, 40, 40)]}]},   # an Andean fuchsia: long red-orange trumpets
            {"bush": {"height": 2.4}, "blooms": [{"kind": "catkin", "share": 0.2, "size": 0.05, "thick": 0.3, "most": 2, "hang": True, "where": "twigs", "leafy": 8.0, "colours": [(110, 40, 140), (214, 30, 54)]}]},
        ]}),
    # Mulinum spinosum: a loose, lumpy hemisphere of rigid spiny three-forked leaves, yellow-green, hollow-looking, yellow umbels in spring
    "neneo": ("sa_ground_hummock", "S", 5, {
        "spiny": True, "height": 0.55, "wide": 1.0, "needles": 4500, "needle": 0.035, "needle_wide": 0.0045, "lumps": 6, "colours": NENEO, "dry": (170, 156, 100), "dry_share": 0.15,
        "looks": [
            {},
            {"flowers": [130, (236, 204, 50), 0.009]},
            {"height": 0.4, "wide": 1.2, "needles": 4000, "lumps": 7},
            {"height": 0.7, "wide": 0.9, "needles": 5000, "colours": NENEO_DRY, "dry_share": 0.35},
            {"heaps": 2, "across": 0.35, "height": 0.45, "wide": 0.7, "needles": 3000, "lumps": 4},
        ]}),
    # ---- cushions, giant herbs, bamboo ----
    # Azorella compacta: a hard, bright green cushion like a moss-covered boulder, lumpy, with dead brown patches, often moulded over rocks
    "yareta": ("sa_ground_cushion", "M", 6, {
        "height": 0.5, "wide": 1.8, "domes": (4, 7), "dead": 0.25,
        "looks": [
            {},
            {"wide": 2.8, "height": 0.6, "domes": (6, 9), "rock": [2, "basalt", {"lichen": 0.6}]},
            {"wide": 1.0, "height": 0.35, "domes": (2, 4), "dead": 0.1, "small": (1, 3)},
            {"wide": 2.2, "height": 0.55, "dead": 0.55, "yellow": 0.4},
            {"wide": 1.5, "height": 0.7, "domes": (3, 5), "rock": [1, "granite", {"lichen": 0.5, "tone": 0.85}]},   # grown up over a boulder
            {"wide": 3.2, "height": 0.45, "domes": (7, 10), "dead": 0.35},
        ]}),
    # Gunnera tinctoria: leaves a metre or more across on thick prickly red-flushed stalks; the reddish cone of flowers among them in spring
    "nalca": ("sa_ground_gunnera", "M", 5, {
        "height": 1.7, "blade": 1.3, "leaves": (8, 12), "thick": 0.07, "deep": 0.6, "colours": [(20, 50, 22), (56, 104, 42), (130, 170, 80)], "stalk": [(110, 60, 44), (140, 136, 74)],
        "looks": [
            {},
            {"spike": [2, 0.7, (150, 70, 60)]},
            {"height": 2.1, "blade": 1.5, "leaves": (10, 14)},
            {"height": 1.1, "blade": 1.0, "leaves": (4, 6)},
            {"height": 1.8, "leaves": (8, 10), "spike": [3, 0.6, (176, 96, 70)]},
        ]}),
    # Montrichardia arborescens: a crowded stand of straight green stems on the channel bank, each topped by big arrow-shaped leaves
    "aninga": ("sa_ground_aninga", "M", 5, {
        "height": 3.0, "stems": (18, 26), "across": 1.0, "deep": 0.5, "thick": 0.07, "leaves": (2, 4), "stalk": 0.5, "blade": 0.65,
        "stem": [(60, 92, 50), (140, 170, 100)], "colours": [(18, 50, 22), (50, 104, 42), (124, 170, 80)],
        "looks": [
            {},
            {"stems": (28, 36), "across": 1.5, "spathe": 0.2},
            {"height": 2.2, "stems": (10, 14), "across": 0.6},
            {"height": 3.6, "stems": (14, 20), "blade": 0.58},
            {"stems": (8, 10), "across": 0.4, "height": 2.6},
        ]}),
    # Chusquea (cloud forest) and quila (C. quila, Valdivian forest edge): a thicket of thin solid canes arching over, whorls of small leaves at every joint
    "chusquea": ("sa_ground_canes", "W", 5, {
        "height": 4.5, "canes": (60, 75), "clumps": 4, "across": 1.6, "deep": 0.7, "thick": 0.018, "internode": 0.2, "bare": 0.12, "arch": 2.3, "splay": 0.18, "power": 2.2, "old": 0.25,
        "colours": [(70, 90, 46), (130, 150, 84)], "old_colours": [(110, 104, 66), (170, 160, 110)], "node": (90, 96, 60), "twig_colour": (90, 106, 56),
        "whorl": (5, 9), "twig": 0.25, "leaf": 0.1, "narrow": 0.13, "spray": (3, 6), "leaves": [(20, 46, 22), (62, 108, 44), (140, 176, 86)], "dense": 1.4,
        "looks": [
            {},
            {"height": 5.2, "canes": (70, 85), "across": 2.0, "clumps": 5, "arch": 2.6},
            {"height": 3.5, "canes": (45, 55), "across": 1.2, "arch": 2.0, "leaf": 0.11, "clumps": 3},                                                               # quila under the forest edge
            {"height": 4.8, "old": 0.6, "leaves": [(40, 52, 24), (98, 116, 56), (170, 176, 100)]},                                                                # sun-yellowed at the clearing
            {"height": 4.0, "canes": (60, 70), "across": 1.8, "arch": 2.8, "clumps": 5},
        ]}),
    # ---- roadside things ----
    # an animita: the little house-shrine where someone died on the road, white with a blue or red roof, flowers and a cross; the Difunta Correa's under heaps of water bottles
    "animita": ("sa_ground_shrine", "S", 6, {
        "height": 1.2, "house": 0.42, "stand": "post", "flowers": 6,
        "looks": [
            {},
            {"stand": "plinth", "height": 1.0, "walls": (236, 236, 228), "roof": (190, 40, 40), "flowers": 8},
            {"stand": "ground", "house": 0.55, "walls": (60, 110, 190), "roof": (236, 236, 236), "cross": (236, 236, 236), "flowers": 4},
            {"stand": "plinth", "height": 0.9, "walls": (196, 40, 40), "roof": (196, 40, 40), "cross": (240, 240, 240), "house": 0.5, "bottles": (70, 90), "heap": 0.8, "pile": 0.6, "flowers": 2},   # Difunta Correa: red, and water left for her
            {"stand": "post", "height": 1.4, "walls": (250, 246, 236), "roof": (60, 140, 200), "wear": 0.6, "flowers": 3},
            {"stand": "plinth", "height": 1.25, "house": 0.5, "base": (200, 40, 40), "walls": (200, 40, 40), "roof": (180, 30, 30), "cross": (250, 250, 250), "bottles": (90, 120), "heap": 0.9, "pile": 0.5, "flowers": 0},
        ]}),
    # an apacheta: a rough cairn of the hillside's stones at a pass or a bend, each traveller's stone added to the heap
    "apacheta": ("sa_ground_cairn", "S", 6, {
        "height": 1.1, "base": 0.55, "stone": 0.15, "stuff": "basalt", "look": {"lichen": 0.5},
        "looks": [
            {},
            {"height": 1.4, "stuff": "sandstone", "look": {"red": 0.8}},
            {"height": 0.8, "base": 0.7, "stone": 0.13, "stuff": "granite", "look": {"lichen": 0.6}},
            {"height": 1.2, "flag": (200, 40, 50)},
            {"height": 1.5, "base": 0.45, "stuff": "granite", "look": {"pink": 0.4, "lichen": 0.3}, "shape": 0.7},
            {"height": 0.9, "stuff": "sandstone", "look": {"pale": 0.8}, "flag": (240, 220, 60)},
        ]}),
}

PAINTERS = {
    "sa_ground_hummock": {"grow": hummock, "sway": 0.01, "lies": False},
    "sa_ground_cushion": {"grow": cushion, "sway": 0.0, "lies": True},      # a yareta takes the slope it grows on, as a rock does
    "sa_ground_gunnera": {"grow": gunnera, "sway": 0.02, "lies": False},
    "sa_ground_aninga": {"grow": aninga, "sway": 0.02, "lies": False},
    "sa_ground_canes": {"grow": canes, "sway": 0.03, "lies": False},
    "sa_ground_shrine": {"grow": shrine, "sway": 0.0, "lies": False},
    "sa_ground_cairn": {"grow": cairn, "sway": 0.0, "lies": True},
}
