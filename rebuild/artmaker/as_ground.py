"""The grasses, ground cover, crops and roadside things of Asia (as_ground): the steppe's giant chiy tussocks,
Tibet's sedge turf, the Himalaya's cushion plants and noble rhubarb, the kans grass of the Indian river flats,
Southeast Asia's lalang, North India's mustard and the rice terraces of the monsoon hills; prayer flags,
chortens and mani walls, the Mongolian ovoo and ger, and the roadside shrines of India, Thailand and China.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). As in na_ground.py, a kind's `looks` are one set of changes to its settings for each
picture, taken in turn by the picture's number, so its pictures differ in size, age and season.

Painters reused: na_ground's "grass" (achnatherum, with a second set of culms for last year's grey straw;
lalang, with white "club" spikes), jp_ground's "jp_susuki" (kans_grass: Saccharum's narrow-leaved canes
and silky white plumes, taller and looser than Japan's susuki or the pampas grass), eu_ground's
"eu_ground_rape" (mustard: taller and airier than Europe's rape, its leaves green, not blue), and inside
this module's own: na_ground's mat (the cushions) and _tuft (the turf's hummocks, the terraces' rice),
sa_ground's cairn (the ovoo and the pass's flag cairn), its paint and bottles, jp_ground's _Build.
This module's own painters, all named "as_ground_...":
  as_ground_turf      Kobresia turf: a thin lawn of short stiff sedge blades on its root mat; the same broken
                      into blocks, a peaty slab on an eaten-back soil pedestal; the wet meadow's hummocks
  as_ground_cushion   cushion plants (na_ground's mat, tight and fine-leaved, starred with flowers) among
                      scree stones, and Saussurea's woolly snowballs
  as_ground_rhubarb   Rheum nobile: a tower of hanging cream bracts in tiers over red-ribbed leaves
  as_ground_terraces  rice terraces contouring round a hill facing the eye: banks (or dry-stone walls) and
                      the level fields above them, rice, water or stubble, the ends stepping in
  as_ground_flags     prayer flags as a lit solid: strings between poles, a fan from one pole, Bhutan's darchor
  as_ground_chorten   a whitewashed chorten (stepped throne, dome, harmika, ringed spire), or a mani wall
                      heaped with carved slates and a chorten at its ends; own materials for the lime wash
                      and the carved stones
  as_ground_ovoo      sa_ground's cairn with a bundle of poles in its top tied with blue khadag scarves
  as_ground_yurt      a ger: canvas-covered felt wall and roof (own felt material), ropes, crown and flap,
                      painted door, stove pipe; a solar panel and a dish on some
  as_ground_shrine    a Hindu shrine with its shikhara and pennant, a Thai spirit house on its post, a Chinese
                      earth god's shrine with its incense pot, a vermilion-daubed stone with a trident

Sizes are real, in metres. From the reviewed research (muse-bridge/reviewed/2026-12-10-asia-plants-side-on-
v2.csv and -v2.md with the critic notes): Kobresia pygmaea 1-4 cm (lawns about 2 cm, drawn 3.5 cm blades),
3,000 to nearly 6,000 m, closed lawns to 98% cover, brown and dormant in winter (Miehe et al. 2019); Stipa
steppe grass knee-high (Achnatherum is the exception, far taller); rice about 1-1.2 m (Kew POWO), the
terrace steps being the silhouette. The research gives no height for the cushion plants ("under 10 cm" is
its own guess); these and the rest are from my own knowledge and are judgements: Achnatherum splendens
tussock 0.6-0.8 m of leaf, culms 1.5-2.2 m (Flora of China gives culms 0.5-2.5 m), panicles 0.3-0.5 m;
Saccharum spontaneum 2.4-3.5 m (to 4 m and more), plumes 0.3-0.45 m; Imperata cylindrica 0.5-0.95 m, its
spikes 0.1-0.2 m; Brassica juncea 1-1.8 m; cushions 0.1-0.25 m high and 0.45-1 m across (Arenaria,
Thylacospermum, Androsace), Saussurea snowballs 0.15-0.3 m; Rheum nobile 1-1.8 m, about 0.4 m across, with
leaves 0.25-0.4 m; turf slabs 0.12-0.2 m thick on pedestals up to 0.25 m; terrace risers 0.9-1.8 m (Banaue's
walls the tallest), the drawn hill 14-18 m across; prayer-flag squares 0.24 m, poles 3-7 m; a chorten
2.2-4.2 m; a mani wall 7-9 m long and 1-1.3 m high; an ovoo 1.1-2.4 m of stones with poles 1.5-3 m above
it; a ger 4.6-6.6 m across, wall 1.4-1.6 m, roof rise 0.85-1 m (a Kazakh yurt's 1.6 m and domed), stove pipe
1 m; a Hindu roadside shrine 2-3 m to its finial, a spirit house on a 1.1-1.2 m post, the tudi shrine about
1.2 m. All colours (dark, middle, sunlit) are matched by eye to photographs.

Checked against what other packs already have, and merged or dropped:
  - Arabia's desert grass: dropped. Panicum turgidum is Africa's desert_panicum, the same plant, and serves.
  - elephant_grass (Africa), spinifex (Australia), wheat, cotton, sugar_cane, corn, pearl_millet, sorghum and
    tea_rows are borrowed as they are; hay_stack_asia dropped: Europe's haystack and hay_bales serve.
  - kans_grass is kept apart from susuki and pampas_grass: half as tall again, narrow-leaved, stands of
    canes, looser white plumes.
  - mustard is kept apart from rapeseed: half as tall again, airy, green-leaved.
  - cushion_plant is kept apart from the yareta: small, fine, flowering cushions among scree, not a hard
    green mound metres across; the noble rhubarb has a kind of its own (noble_rhubarb), being a 1.5 m tower.
  - the mani wall is a look of chorten (they stand together: a chorten at the wall's end), not a kind.
  - ovoo is its own kind, not apacheta or road_cairn: the poles and blue scarves make it."""
import numpy as np

import jp_ground as jg
import na_ground as ng
import sa_ground as sg
import stone
import timber
from paint import Plant
from solid import Solid, cloud, dabs, frame_along, material, mix, noise, ramp, turned
from stone import _rgb

_ribbon, _along, _way, _tones, _far, _look, _tuft = ng._ribbon, ng._along, ng._way, ng._tones, ng._far, ng._look, ng._tuft

# ---- colours: dark, middle, sunlit ----
CHIY = [(70, 80, 62), (128, 138, 108), (190, 194, 160)]
CHIY_DRY = [(118, 106, 74), (176, 162, 120), (224, 214, 176)]
KANS = [(34, 62, 34), (84, 118, 62), (156, 182, 110)]
KANS_DRY = [(110, 96, 62), (170, 152, 106), (216, 202, 156)]
LALANG = [(44, 82, 28), (104, 150, 52), (186, 214, 100)]
LALANG_DRY = [(120, 100, 56), (178, 150, 92), (224, 200, 140)]
MUSTARD_LEAF = [(30, 66, 30), (74, 120, 56), (146, 182, 106)]

KOBRESIA = [(58, 70, 32), (114, 128, 56), (174, 178, 98)]
KOBRESIA_WINTER = [(96, 78, 52), (150, 126, 84), (198, 178, 132)]
KOBRESIA_TUSSOCK = {"height": 0.35, "blades": 700, "foot": 0.16, "colours": [(40, 60, 30), (92, 116, 52), (156, 170, 92)], "dry": (176, 150, 100), "dry_share": 0.35, "droop": 1.1,
                    "ruffle": 0.25, "least": 0.5, "wide": 0.0035, "power": 1.4, "mound": [0.5, [(60, 46, 32), (100, 80, 56), (140, 118, 86)]]}
PLATEAU_FLOWERS = [0.012, [(60, 90, 220), (250, 220, 60), (240, 240, 230)], 0.006]
ARENARIA = {"colours": [(40, 66, 30), (90, 128, 52), (156, 186, 92)], "size": 0.0055, "count": 1500, "vary": 0.05, "dots": [0.09, (250, 250, 244), 0.0045, (210, 200, 120)]}
THYLACO = {"colours": [(72, 80, 30), (132, 140, 56), (192, 196, 104)], "size": 0.0055, "count": 1500, "vary": 0.06}
ANDROSACE = {"colours": [(96, 100, 88), (156, 160, 144), (214, 214, 200)], "size": 0.006, "count": 1400, "vary": 0.05, "dots": [0.07, (236, 196, 214), 0.0045, (230, 200, 90)]}
DEAD_CUSHION = {"colours": [(80, 66, 46), (130, 112, 82), (178, 162, 128)], "size": 0.006, "count": 1200, "vary": 0.07}
SCREE = [(70, 68, 66), (124, 120, 114), (176, 172, 164)]

CHIY_CULMS = {"count": 70, "height": 1.9, "least": 0.6, "splay": 0.55, "lean": 0.1, "bend": 0.12, "wide": 0.005, "colours": [(120, 120, 86), (196, 190, 150)], "power": 1.6,
              "leaves": [2, 0.25, 0.004, 0.25, 0.3, 0.4],
              "head": {"kind": "panicle", "colour": (172, 164, 150), "long": 0.42, "wide": 0.012, "branches": 16, "open": 0.18, "spikelets": 3, "share": 0.95}}
CHIY_OLD = {"count": 40, "height": 1.7, "least": 0.5, "splay": 0.7, "lean": 0.15, "bend": 0.3, "wide": 0.004, "colours": [(130, 124, 104), (200, 194, 174)], "power": 1.4,
            "head": {"kind": "panicle", "colour": (190, 184, 166), "long": 0.3, "wide": 0.01, "branches": 8, "open": 0.3, "spikelets": 1, "share": 0.6}}

KANS_LEAVES = {"height": 1.6, "blades": 260, "foot": 0.2, "splay": 0.7, "droop": 1.0, "power": 1.6, "wide": 0.011, "colours": KANS, "dry": (196, 180, 120),
               "dry_share": 0.2, "rib": (190, 204, 170), "flat": 0.15, "least": 0.5, "pieces": 7, "ruffle": 0.22}
KANS_STEM = {"count": (22, 32), "height": 3.0, "splay": 0.35, "lean": 0.08, "nod": 0.25, "wide": 0.011, "colours": [(110, 110, 70), (176, 160, 116)], "leaves": 4}
KANS_PLUME = {"long": 0.45, "axis": 0.6, "racemes": (14, 22), "colour": (206, 204, 198), "sheen": (250, 250, 246), "open": 0.28, "droop": 0.6, "hairs": 20, "fluff": 0.45,
              "hair": 0.035, "hair_wide": 0.005, "body": 0.01}


# ---- small tools ----

def _count(rng, pair):
    """A whole number from fewest to most, both included."""
    return int(rng.integers(pair[0], pair[1] + 1))


def _pebble(plant, rng, z, x, r, colours, flat=0.6):
    """A loose stone lying on the ground, seen from the side: an irregular lump, lit on its upper left."""
    dark, mid, bright = (np.array(c, np.float64) for c in colours)
    a = np.linspace(0.0, 2.0 * np.pi, 11, endpoint=False) + rng.uniform(0.0, 0.5)
    rad = r * rng.uniform(0.75, 1.15, len(a))
    pts = np.stack([x + np.cos(a) * rad, np.maximum(np.sin(a) * rad * flat, -0.02 * r) + r * flat * 0.55], axis=1)
    pts[:, 1] += -0.3 * z
    tone = rng.uniform(0.85, 1.1)
    plant.polygon(z, pts, mid * tone)
    centre = pts.mean(axis=0)
    plant.polygon(z + 1e-5, centre + (pts - centre) * 0.55 + np.array([-0.25, 0.3]) * r * flat, bright * tone)
    low = pts[pts[:, 1] < centre[1] + 0.1 * r]
    if len(low) > 2:
        plant.polygon(z + 2e-5, np.concatenate([low, [centre + np.array([0.3 * r, -0.05 * r])]]), dark * tone)


# ---- the Tibetan plateau's sedge turf ----

def _sedge_blades(plant, rng, z, xs, tops, s, lit0=0.6):
    """Short stiff sedge leaves standing thick along a turf's top edge, a few dark spikelets and flowers among them."""
    colours = s["colours"]
    tall = s.get("blade", 0.035)
    for k in range(int(len(xs) * s.get("thick", 1.0))):
        n = int(rng.integers(len(xs)))
        x = xs[n] + rng.normal(0.0, (xs[1] - xs[0]) * 0.5)
        zz = z + rng.uniform(-0.1, 0.1)
        foot = np.array([x, tops[n] - rng.uniform(0.0, 0.01)])
        lit = np.clip(lit0 + rng.normal(0.0, 0.18) + 0.5 * (zz - z), 0.0, 1.0)
        long = tall * rng.uniform(0.4, 1.1)
        dead = rng.uniform() < s.get("brown", 0.2)
        tone = np.array(s.get("dead", (150, 126, 86)), np.float64) * (0.7 + 0.4 * lit) if dead else _tones(colours, lit)
        _ribbon(plant, zz, foot, rng.normal(0.0, 0.35), long, rng.normal(0.0, 0.4), s.get("blade_wide", 0.003), _tones(colours, lit * 0.3), tone, pieces=2)
        if rng.uniform() < s.get("spikes", 0.04):
            plant.disc(zz + 1e-5, foot + np.array([0.0, long * 1.05]), long * 0.12, np.array((70, 52, 38)) * (0.8 + 0.3 * lit), sides=6, squash=2.0)
        flowers = s.get("flowers")   # [share, [colours], size]: gentians, potentillas, edelweiss in the turf
        if flowers and rng.uniform() < flowers[0]:
            c = np.array(flowers[1][int(rng.integers(len(flowers[1])))], np.float64)
            plant.disc(zz + 2e-5, foot + np.array([rng.normal(0.0, 0.01), long * rng.uniform(0.4, 0.9)]), flowers[2] * rng.uniform(0.7, 1.2), c * (0.75 + 0.3 * lit), sides=7, squash=0.8)


def turf(rng: np.random.Generator, spec: dict) -> Plant:
    """Kobresia turf. `form` "lawn": the plateau's closed sedge lawn, `wide` metres of it a few centimetres high
    (`blade`), on a thin edge of dark root mat; "eroded": the same lawn broken into blocks: a slab of turf
    `slab` metres thick, its tough black root mat showing in the cut faces, standing on a pedestal of paler
    soil `lift` high that the wind and frost have eaten back under it, so the edges overhang; "hummock":
    the wet meadow's Kobresia tussocks, firm mounds of old leaf bases (na_ground's tussock sedge)."""
    s = _look(spec)
    plant = Plant()
    half = s["wide"] * 0.5 * rng.uniform(0.9, 1.1)
    form = s.get("form", "lawn")
    soil = [np.array(c, np.float64) for c in s.get("soil", [(120, 96, 70), (166, 138, 104), (198, 176, 140)])]
    mat = [np.array(c, np.float64) for c in s.get("mat", [(52, 38, 28), (86, 66, 46), (124, 100, 72)])]
    if form == "hummock":
        count = _count(rng, s.get("hummocks", (2, 4)))
        for k in range(count):
            x = ((k + rng.uniform(0.2, 0.8)) / count * 2.0 - 1.0) * half * 0.8
            _tuft(plant, rng, s["tussock"], (x, rng.uniform(-0.15, 0.15)), rng.uniform(0.7, 1.05))
        xs = np.linspace(-half, half, int(half * 2 / 0.01))
        _sedge_blades(plant, rng, -0.3, xs, np.zeros(len(xs)), {**s, "blade": s.get("blade", 0.05)}, 0.45)
        return plant
    slab, lift = s.get("slab", 0.0), s.get("lift", 0.0)
    pieces = _count(rng, s.get("pieces", (1, 2)))
    edges = np.sort(rng.uniform(-half, half, pieces - 1)) if pieces > 1 else np.array([])
    bounds = np.concatenate([[-half], edges, [half]])
    for k in range(pieces):
        gap = s.get("gap", 0.08) * rng.uniform(0.5, 1.5)
        x0 = bounds[k] + (gap * 0.5 if k > 0 else 0.0)
        x1 = bounds[k + 1] - (gap * 0.5 if k < pieces - 1 else 0.0)
        if x1 - x0 < 0.1:
            continue
        sink = rng.uniform(0.0, 0.5) * lift   # blocks slumped at different heights
        base = lift - sink
        n = max(int((x1 - x0) / 0.01), 6)
        xs = np.linspace(x0, x1, n)
        wobble = np.cumsum(rng.normal(0.0, 0.004, n))
        wobble -= wobble.mean()
        top = base + slab + wobble + 0.012 * np.sin(np.linspace(0.0, np.pi, n)) + 0.005
        z = rng.uniform(-0.05, 0.05)
        if slab > 0.0:
            over = slab * s.get("over", 0.4)   # how far the turf overhangs its pedestal
            if base > 0.0:   # the soil pedestal, eaten back under the turf, crumbs fallen in front
                foot_l, foot_r = x0 + over * rng.uniform(0.6, 1.4), x1 - over * rng.uniform(0.6, 1.4)
                ped = [(foot_l - base * 0.4, -0.01), (foot_l + over * 0.2, base * 0.5), (x0 + over, base + 0.005), (x1 - over, base + 0.005), (foot_r - over * 0.2, base * 0.5), (foot_r + base * 0.4, -0.01)]
                plant.polygon(z - 0.02, ped, soil[1] * rng.uniform(0.92, 1.05))
                plant.polygon(z - 0.019, [(foot_l - base * 0.3, -0.01), (foot_l + over * 0.2, base * 0.45), (x0 + over * 1.1, base), (x0 + over * 1.6, base * 0.2)], soil[2])
                plant.polygon(z - 0.019, [(foot_r + base * 0.3, -0.01), (foot_r - over * 0.2, base * 0.45), (x1 - over * 1.1, base), (x1 - over * 1.6, base * 0.2)], soil[0])
                for j in range(int(rng.integers(3, 8))):
                    _pebble(plant, rng, z + 0.05, rng.uniform(x0 - base * 0.3, x1 + base * 0.3), rng.uniform(0.01, 0.03), [soil[0], soil[1], soil[2]])
            # the turf slab: a dark peaty root mat, its cut sides ragged and slumping, under the living lawn
            left = [(x0 + rng.uniform(-0.03, 0.04) + over * 0.3 * (1.0 - t), base + slab * t + rng.normal(0.0, 0.01)) for t in (0.0, 0.25, 0.5, 0.75, 0.92)]
            right = [(x1 - rng.uniform(-0.03, 0.04) - over * 0.3 * (1.0 - t), base + slab * t + rng.normal(0.0, 0.01)) for t in (0.92, 0.75, 0.5, 0.25, 0.0)]
            bottom = [(x, base + rng.uniform(-0.01, 0.025)) for x in np.linspace(x1 - over * 0.3, x0 + over * 0.3, 7)[1:-1]]
            body = left + list(zip(xs, top - 0.004)) + right + bottom
            plant.polygon(z, body, mat[1])
            for j in range(int((x1 - x0) / 0.05)):   # lumps of peat and fibre on the cut face, lit above, dark below
                x = rng.uniform(x0 + 0.03, x1 - 0.03)
                y = base + slab * rng.uniform(0.2, 0.8)
                plant.disc(z + 1e-5, (x, y), slab * rng.uniform(0.12, 0.25), mat[int(rng.integers(0, 2))] * rng.uniform(0.85, 1.0), sides=7, squash=rng.uniform(0.4, 0.7), turn=rng.normal(0.0, 0.3))
            for j in range(int((x1 - x0) / 0.04)):   # roots hanging out of the underside
                x = rng.uniform(x0 + over * 0.3, x1 - over * 0.3)
                plant.line(z + 2e-5, [(x, base + 0.01), (x + rng.normal(0.0, 0.01), base - rng.uniform(0.01, 0.04))], 0.003, mat[2])
            # the lawn's own skin: a band of live turf over the peat, so the top reads green
            plant.polygon(z + 3e-5, list(zip(xs, top)) + list(zip(xs[::-1], top[::-1] - slab * 0.18)), _tones(s["colours"], 0.25) * 0.8 + mat[1] * 0.2)
        else:   # a lawn: only the edge of its dark mat shows under the leaves
            plant.polygon(z, [(x0, -0.005)] + list(zip(xs, top * 0.6)) + [(x1, -0.005)], mat[1])
        _sedge_blades(plant, rng, z + 0.05, xs, top, s)
    for _ in range(_count(rng, s.get("dung", (0, 1)))):   # dried yak dung, the plateau's fuel
        x = rng.uniform(-half, half)
        y = (slab + lift * 0.7) if slab else 0.0
        plant.disc(0.2, (x, y + 0.012), 0.05 * rng.uniform(0.7, 1.2), np.array((70, 58, 44)) * rng.uniform(0.85, 1.15), sides=9, squash=0.28)
    return plant


# ---- cushion plants and the snowball ----

def _snowball(plant, rng, z, x, high, s):
    """Saussurea gossipiphora and its kin: a cone of white wool hiding the flowers, purple tips peering out of the top."""
    wide = high * rng.uniform(0.4, 0.55)
    wool = np.array(s.get("wool", (236, 232, 224)), np.float64)
    for k in range(70):
        t = rng.uniform(0.0, 1.0) ** 0.8
        r = wide * 0.5 * (1.0 - t ** 1.6) * rng.uniform(0.5, 1.0)
        side = rng.uniform(-1.0, 1.0)
        at = np.array([x + side * r, t * high - 0.3 * z])
        lit = np.clip(0.6 - 0.45 * side + 0.3 * t + rng.normal(0.0, 0.1), 0.0, 1.0)
        plant.disc(z + 0.01 * (1.0 - abs(side)) + 1e-5 * k, at, wide * rng.uniform(0.12, 0.2), wool * (0.62 + 0.4 * lit), sides=7, squash=rng.uniform(0.7, 1.0), turn=rng.uniform(0.0, 3.0))
    for k in range(5):
        plant.disc(z + 0.02, (x + rng.normal(0.0, wide * 0.08), high * rng.uniform(0.88, 1.0) - 0.3 * z), wide * 0.06, s.get("tips", (110, 60, 120)), sides=6)
    for side in (-1.0, 1.0):   # a few grey toothed leaves splayed round its foot
        for k in range(3):
            _ribbon(plant, z - 0.01, (x + side * wide * 0.2, -0.3 * z + 0.005), side * rng.uniform(0.9, 1.4), wide * rng.uniform(0.5, 0.8), side * 0.3, wide * 0.18, (70, 80, 64), (140, 148, 124), pieces=3, outline="lance")


def cushion(rng: np.random.Generator, spec: dict) -> Plant:
    """A cushion plant of the high Himalaya and Tibet (na_ground's mat, made tight and fine-leaved, dotted with
    its flowers), among the loose stones of a scree or moraine (`stones` [fewest, most], `stone` their
    colours), with `snowballs` [fewest, most] woolly Saussurea cones standing among them."""
    s = _look(spec)
    plant = ng.mat(rng, s) if s.get("covers") else Plant()
    half = s["wide"] * 0.5
    for _ in range(_count(rng, s.get("stones", (0, 1)))):
        r = rng.uniform(0.03, 0.12) * s.get("stone_size", 1.0)
        _pebble(plant, rng, rng.uniform(-0.3, 0.35), rng.uniform(-1.25, 1.25) * half, r, s.get("stone", SCREE), flat=rng.uniform(0.6, 0.9))
    for _ in range(_count(rng, s.get("snowballs", (0, 0)))):
        _snowball(plant, rng, rng.uniform(0.0, 0.3), rng.uniform(-1.0, 1.0) * half * 0.9, s.get("snow_high", 0.22) * rng.uniform(0.7, 1.15), s)
    return plant


# ---- the noble rhubarb ----

def _bract(plant, z, top, wide, long, colour, edge):
    """One of the noble rhubarb's hanging bracts: a broad rounded tongue, a little cupped, hanging from `top`."""
    t = np.linspace(0.0, np.pi, 9)
    rim = np.stack([np.cos(t) * wide * 0.5, -np.sin(t) * long], axis=1)
    pts = np.concatenate([[[-wide * 0.42, 0.0]], rim[::-1] * np.array([1.0, 1.0]), [[wide * 0.42, 0.0]]]) + np.asarray(top)
    plant.polygon(z, pts, edge)
    inner = np.concatenate([[[-wide * 0.36, 0.0]], rim[::-1] * np.array([0.82, 0.88]), [[wide * 0.36, 0.0]]]) + np.asarray(top)
    plant.polygon(z + 1e-6, inner, colour)


def rhubarb(rng: np.random.Generator, spec: dict) -> Plant:
    """Rheum nobile: a tower `height` metres high and `wide` across, widest a third of the way up, made of tier
    on tier of big translucent cream bracts hanging down over each other like shingles, green-tinged low
    down and flushed pink at their edges as they age (`flush`); a rosette of big glossy leaves with red ribs
    and stalks round its foot. `dead` is the winter stalk: brown, bracts gone, seed clusters on short arms."""
    s = _look(spec)
    plant = Plant()
    high = s["height"] * rng.uniform(0.85, 1.12)
    half = s["wide"] * 0.5 * rng.uniform(0.9, 1.1)
    lean = rng.normal(0.0, 0.04)
    leaves = s.get("leaves", [(20, 50, 24), (50, 100, 44), (120, 160, 80)])
    for k in range(int(rng.integers(5, 9))):   # the basal leaves, lying out over the scree
        side = rng.choice([-1.0, 1.0])
        lit = rng.uniform(0.3, 0.9)
        long = s.get("leaf", 0.35) * rng.uniform(0.7, 1.1)
        stalk, sa = _ribbon(plant, rng.uniform(-0.1, 0.15), (side * rng.uniform(0.0, 0.05), 0.0), side * rng.uniform(0.9, 1.4), long * 0.25, side * 0.2, 0.014, (110, 40, 36), (150, 70, 60), pieces=2, outline="stem")
        _ribbon(plant, rng.uniform(-0.1, 0.15), stalk[-1], float(sa[-1]), long, side * rng.uniform(0.3, 0.7), long * 0.75, _tones(leaves, lit * 0.4), _tones(leaves, 0.3 + 0.7 * lit), pieces=5, outline="oval", rib=(150, 90, 70))
    if s.get("dead"):
        spine = np.array([[lean * high * t, high * t] for t in np.linspace(0.0, 1.0, 9)])
        plant.line(0.0, spine, half * 0.18, (96, 66, 44))
        plant.line(1e-4, spine + np.array([-half * 0.04, 0.0]), half * 0.06, (140, 104, 74))
        for k in range(46):
            t = rng.uniform(0.1, 0.98)
            at = np.array([lean * high * t, high * t])
            side = rng.choice([-1.0, 1.0])
            end = at + np.array([side * half * (0.25 + 0.7 * np.sin(np.pi * (0.3 + 0.7 * (1 - t)))) * rng.uniform(0.4, 0.9), -rng.uniform(0.02, 0.06)])
            plant.line(0.01, [at, end], 0.006, (110, 80, 56))
            for j in range(5):
                plant.disc(0.011 + 1e-5 * j, end + rng.normal(0.0, 0.015, 2), 0.014, np.array((120, 70, 46)) * rng.uniform(0.8, 1.2), sides=6)
        return plant
    cream = np.array(s.get("cream", (232, 224, 190)), np.float64)
    green = np.array(s.get("green", (176, 196, 130)), np.float64)
    pink = np.array(s.get("pink", (214, 150, 130)), np.float64)
    flush = s.get("flush", 0.2)
    tiers = int(s.get("tiers", 16))
    bract = high / tiers * 2.4
    for k in range(tiers):
        t = (k + 0.5) / tiers
        y = high * (t * 0.95 + 0.05) + bract * 0.6
        r = half * (np.sin(np.pi * min(t * 0.85 + 0.15, 1.0)) ** 0.7) * (1.0 - 0.6 * t ** 3)
        r = max(r, half * 0.15)
        cx = lean * y
        count = max(int(2 * r / (half * 0.42)) + 1, 2)
        for j in range(count):
            u = (j + 0.5) / count * 2.0 - 1.0 + rng.normal(0.0, 0.05)
            x = cx + u * r
            face = np.sqrt(max(1.0 - u * u, 0.0))
            lit = np.clip(0.55 - 0.35 * u + 0.25 * face + rng.normal(0.0, 0.06), 0.0, 1.0)
            base = cream * (1.0 - 0.6 * max(0.4 - t, 0.0)) + green * 0.6 * max(0.4 - t, 0.0)
            if rng.uniform() < flush * (0.4 + t):
                base = base * 0.7 + pink * 0.3
            colour = base * (0.62 + 0.42 * lit)
            edge = (base * 0.75 + pink * 0.25 * (flush > 0.0)) * (0.55 + 0.35 * lit)
            w = r * 2.0 / count * 1.35 * (0.55 + 0.45 * face)
            _bract(plant, t + 1e-3 * face, (x, y), w, bract * rng.uniform(0.9, 1.1), colour, edge)
    plant.disc(1.2, (lean * high, high + bract * 0.2), half * 0.12, cream * 0.9, sides=9, squash=1.2)
    return plant


# ---- roadside things: materials ----

@material(tone=1.0, wear=0.3, mud=0.0, r=246.0, g=244.0, b=236.0)
def as_ground_whitewash(p, own, n, s):
    """Lime wash over mud plaster or stone (or a colour wash, r g b): brushed on unevenly, a fresh coat over
    an old one in patches, rain runs of grey and ochre down it, and with `wear` flaking to show the mud
    under it (`mud`: how brown that is) low down and on the shoulders the weather strikes."""
    white = np.stack([s["r"], s["g"], s["b"]], axis=1) * (0.97 + 0.04 * cloud(p, 0.3, 1.0, 2))[:, None] * (0.985 + 0.02 * dabs(p, 0.05, 2.0))[:, None]
    run = ramp(cloud(p * np.array([1.0, 0.12, 1.0]), 0.06, 3.0, 2), 0.6, 0.72) * s["wear"]
    colour = mix(white, white * np.array([0.9, 0.87, 0.8]), run * 0.45)
    flake = ramp(cloud(p, 0.14, 4.0, 3) + 0.25 * ramp(-p[:, 1], -0.5, 0.0) + 0.15 * ramp(n[:, 1], 0.3, 0.9), 0.95 - 0.35 * s["wear"], 0.98 - 0.35 * s["wear"])
    plaster = mix(_rgb(196, 178, 150), _rgb(150, 116, 84), s["mud"]) * (0.88 + 0.2 * dabs(p, 0.03, 5.0))[:, None]
    colour = mix(colour, plaster, flake * (s["wear"] > 0.0))
    return colour * s["tone"][:, None], cloud(p, 0.1, 6.0, 2) * 0.004 - flake * 0.004


@material(tone=1.0, dirt=0.3, r=236.0, g=232.0, b=220.0)
def as_ground_felt(p, own, n, s):
    """A ger's canvas over its felt: off-white cloth drawn tight, soft creases, grey with dust and smoke
    near the ground and round the crown (`dirt`), a few darker stains."""
    cloth = np.stack([s["r"], s["g"], s["b"]], axis=1) * (0.95 + 0.06 * cloud(p, 0.3, 1.0, 2))[:, None]
    crease = dabs(own * np.array([1.0, 0.25, 1.0]), 0.15, 2.0)
    colour = cloth * (0.94 + 0.08 * crease)[:, None]
    dust = ramp(-p[:, 1], -0.6, -0.05) * s["dirt"] * (0.6 + 0.4 * cloud(p, 0.2, 3.0, 2))
    colour = mix(colour, colour * np.array([0.8, 0.76, 0.7]), dust)
    stain = ramp(cloud(p, 0.25, 4.0, 3), 0.8 - 0.1 * s["dirt"], 0.84 - 0.1 * s["dirt"])
    colour = mix(colour, colour * np.array([0.82, 0.8, 0.76]), stain * 0.6)
    return colour * s["tone"][:, None], crease * 0.006


def _wash(colour=(246, 244, 236), wear=0.3, mud=0.0, tone=1.0):
    return {"r": float(colour[0]), "g": float(colour[1]), "b": float(colour[2]), "wear": wear, "mud": mud, "tone": tone}


_paint = sg._paint_look
WIND_HORSE = [(40, 90, 190), (240, 240, 236), (200, 40, 40), (40, 140, 70), (240, 200, 40)]   # sky, air, fire, water, earth: always in this order
GOLD = (206, 160, 60)
POLE = {"warm": 0.4, "pale": 0.3, "tone": 0.85}


def _faded(colour, fade):
    return tuple(float(c) * (1.0 - fade) + 214.0 * fade for c in colour)


def _flag_string(build, rng, a, b, sag, s, start=0):
    """A string of prayer flags from a to b, sagging `sag` metres in the middle: little cloth squares in the
    five colours in turn, hanging from it, faded and some torn short, stirring this way and that."""
    a, b = np.asarray(a, np.float64), np.asarray(b, np.float64)
    long = np.linalg.norm(b - a)
    size = s.get("flag", 0.24)
    count = max(int(long / (size * 1.15)), 2)
    pts = [a + (b - a) * t - np.array([0.0, sag * 4.0 * t * (1.0 - t), 0.0]) for t in np.linspace(0.0, 1.0, 9)]
    build.rod(pts, 0.004, sg.sa_ground_paint, _paint((90, 80, 70), 0.0), grounded=False)
    fade = s.get("fade", 0.3)
    for k in range(count):
        t = (k + 0.5) / count
        at = a + (b - a) * t - np.array([0.0, sag * 4.0 * t * (1.0 - t), 0.0])
        colour = _faded(WIND_HORSE[(k + start) % 5], np.clip(fade + rng.normal(0.0, 0.1), 0.0, 0.8))
        drop = size * (rng.uniform(0.45, 0.85) if rng.uniform() < s.get("torn", 0.15) else rng.uniform(0.9, 1.1))
        wide = size * 0.9 * rng.uniform(0.9, 1.0)
        blow = rng.normal(0.0, 0.25) * size + s.get("wind", 0.0) * drop
        stir = rng.normal(0.0, 0.03)
        top = at + np.array([0.0, -0.01, stir])
        bottom = top + np.array([blow, -drop, rng.normal(0.0, 0.05)])
        middle = top + (bottom - top) * 0.5
        build.box(middle - np.array([wide * 0.5, 0.0, 0.0]), middle + np.array([wide * 0.5, rng.normal(0.0, 0.02), rng.normal(0.0, 0.03)]), drop, 0.008, sg.sa_ground_paint, _paint(colour, 0.15))


def _pole(build, rng, x, high, z=0.0, lean=0.0, r=0.045, top="spear"):
    """A wooden flag pole, sunk in a little heap of stones, topped with a spearhead or a knot of juniper."""
    foot = np.array([x, -0.05, z])
    tip = np.array([x + lean * high, high, z])
    build.rod([foot, (foot + tip) * 0.5 + np.array([rng.normal(0.0, 0.03), 0.0, 0.0]), tip], [r, r * 0.85, r * 0.65], timber.wood, POLE)
    if top == "spear":
        build.egg(tip + np.array([0.0, 0.08, 0.0]), (0.035, 0.1, 0.035), sg.sa_ground_paint, _paint(GOLD, 0.1))
    elif top == "juniper":
        build.egg(tip + np.array([0.0, 0.05, 0.0]), (0.16, 0.12, 0.14), sg.sa_ground_paint, _paint((60, 80, 50), 0.0))
    return tip


def flags(rng: np.random.Generator, spec: dict) -> Solid:
    """Prayer flags (lungta). `form` "line": strings of them sagging between two poles `span` metres apart and
    `height` high, and down to pegs; "fan": strings running down every way from one tall pole to the ground
    (a pass, a bridge, a chorten); "darchor": tall poles each carrying one long upright banner printed with
    prayers, Bhutan's way; `cairn` heaps stones (sa_ground's cairn) round the foot."""
    s = _look(spec)
    number = spec.get("number", 0)
    side = -1.0 if number % 2 else 1.0
    if s.get("cairn"):
        solid = sg.cairn(rng, {"height": s["cairn"], "base": 0.6, "stone": 0.15, "stuff": s.get("stuff", "granite"), "look": s.get("look", {"lichen": 0.4}), "number": number})
    else:
        solid = Solid(seed=int(rng.integers(1, 10000)), foot=0.02, shadow=0.35)
    build = jg._Build(solid, turned(about_y=side * rng.uniform(0.15, 0.35)))
    high = s["height"] * rng.uniform(0.9, 1.1)
    form = s.get("form", "line")
    if form == "line":
        span = s.get("span", 5.0) * rng.uniform(0.9, 1.1)
        left = _pole(build, rng, -span * 0.5, high, lean=rng.normal(0.0, 0.03), top=s.get("top", "spear"))
        right = _pole(build, rng, span * 0.5, high * rng.uniform(0.75, 1.0), z=rng.normal(0.0, 0.3), lean=rng.normal(0.0, 0.03), top=s.get("top", "spear"))
        for k in range(int(s.get("strings", 3))):
            drop = k * 0.35
            _flag_string(build, rng, left - (0.0, drop + 0.15, 0.0), right - (0.0, drop + 0.15, 0.0), s.get("sag", 0.5) * rng.uniform(0.7, 1.3), s, start=k)
        for end, sgn in ((left, -1.0), (right, 1.0)):   # strings run on down to the ground beyond each pole
            if rng.uniform() < s.get("guys", 0.7):
                _flag_string(build, rng, end - (0.0, 0.2, 0.0), end + np.array([sgn * high * 0.8, -end[1] + 0.05, rng.normal(0.0, 0.4)]), 0.2, s)
    elif form == "fan":
        tip = _pole(build, rng, 0.0, high, lean=rng.normal(0.0, 0.02), top=s.get("top", "juniper"))
        count = int(s.get("strings", 6))
        for k in range(count):
            a = (k + rng.uniform(0.2, 0.8)) / count * 2.0 * np.pi
            reach = high * rng.uniform(0.7, 1.1)
            end = np.array([np.cos(a) * reach, 0.05, np.sin(a) * reach * 0.6])
            _flag_string(build, rng, tip - (0.0, rng.uniform(0.1, 0.4), 0.0), end, reach * 0.06, s, start=k)
    else:   # darchor: tall white or coloured banners down the poles
        count = int(s.get("poles", 4))
        for k in range(count):
            x = ((k + rng.uniform(0.3, 0.7)) / count * 2.0 - 1.0) * s.get("span", 3.0) * 0.5
            z = rng.normal(0.0, 0.5)
            h = high * rng.uniform(0.75, 1.05)
            tip = _pole(build, rng, x, h, z=z, lean=rng.normal(0.0, 0.025), r=0.05, top="spear")
            colours = s.get("banners", [(240, 240, 236)])
            colour = _faded(colours[int(rng.integers(len(colours)))], rng.uniform(0.0, 0.3))
            long = h * rng.uniform(0.55, 0.7)
            wide = s.get("banner", 0.45) * rng.uniform(0.85, 1.1)
            blow = s.get("wind", 0.15) * rng.uniform(0.3, 1.2)
            # the banner sewn up the pole's side, one long strip of cloth standing out a little in the breeze
            build.box((tip[0] + 0.03, tip[1] - 0.25 - long * 0.5, z), (tip[0] + 0.03 + wide + blow * 0.3, tip[1] - 0.25 - long * 0.5 - blow * 0.2, z + 0.02), long, 0.03, sg.sa_ground_paint, _paint(colour, 0.0))
    return solid


# ---- chorten and mani wall ----

def _chorten(build, rng, x, high, s, z=0.0):
    """A chorten `high` metres: a stepped square base, a whitewashed dome (bumpa) on its steps, the small
    square box (harmika) above, a tapering spire of thirteen rings, and a parasol, moon and sun on top."""
    w = high * s.get("broad", 0.42)
    wash = _wash(s.get("wash", (246, 244, 236)), s.get("wear", 0.3), s.get("mud", 0.3))
    y = 0.0
    for k, (share, tall) in enumerate([(1.0, 0.16), (0.86, 0.1), (0.74, 0.08), (0.64, 0.07)]):   # the throne and its steps
        h = high * tall
        build.box((x - w * share * 0.5, y + h * 0.5, z), (x + w * share * 0.5, y + h * 0.5, z), h, w * share, as_ground_whitewash, {**wash, "tone": 1.0 - 0.03 * k}, grounded=k == 0, round_=0.62)
        y += h
    if s.get("band"):   # a red-ochre band round the top of the throne
        build.box((x - w * 0.33, y - high * 0.035, z), (x + w * 0.33, y - high * 0.035, z), high * 0.05, w * 0.66, as_ground_whitewash, _wash(s["band"], 0.2))
    dome = high * 0.22
    build.prism(y - 0.01, y + dome * 0.12, w * 0.36, w * 0.36, as_ground_whitewash, wash, sides=20, x=x)   # the dome's lotus ring
    build.egg((x, y + dome * 0.3, z), (w * 0.35, dome * 0.68, w * 0.35), as_ground_whitewash, wash, cuts=[((0.0, -1.0, 0.0), dome * 0.3)])
    y += dome * 0.95
    build.box((x - w * 0.11, y + high * 0.04, z), (x + w * 0.11, y + high * 0.04, z), high * 0.08, w * 0.22, as_ground_whitewash, wash, round_=0.62)
    if s.get("eyes"):   # the Buddha's eyes painted on the harmika, as in Nepal
        build.box((x - w * 0.06, y + high * 0.045, z + w * 0.115), (x + w * 0.06, y + high * 0.045, z + w * 0.115), high * 0.025, 0.01, sg.sa_ground_paint, _paint((40, 40, 60), 0.0))
    y += high * 0.08
    spire = high * 0.26
    ring = s.get("spire", GOLD)
    for k in range(13 if high > 2.5 else 8):
        t = k / 13
        r = w * 0.1 * (1.0 - 0.6 * t)
        build.prism(y + spire * t, y + spire * (t + 1 / 13) * 0.98, r, r * 0.93, sg.sa_ground_paint, _paint(ring, 0.3), sides=10)
    y += spire
    build.prism(y, y + high * 0.03, w * 0.11, w * 0.05, sg.sa_ground_paint, _paint(ring, 0.2), sides=10)   # the parasol
    build.egg((x, y + high * 0.06, z), (w * 0.03, high * 0.025, w * 0.03), sg.sa_ground_paint, _paint(GOLD, 0.0))
    build.egg((x, y + high * 0.1, z), (w * 0.02, high * 0.03, w * 0.02), sg.sa_ground_paint, _paint(GOLD, 0.0))
    return y + high * 0.13


@material(tone=1.0, ink=0.4)
def as_ground_mani(p, own, n, s):
    """The top of a mani wall: flat slates heaped edge on edge, grey and blue-grey and brown, each carved with
    the six syllables, the letters cut pale or painted white, red, blue or yellow (`ink`)."""
    slab = dabs(p, (0.25, 0.08, 0.25), 1.0)
    colour = mix(mix(_rgb(96, 96, 100), _rgb(130, 116, 96), ramp(slab, 0.3, 0.7)), _rgb(70, 76, 90), ramp(slab, 0.8, 0.95))
    colour = colour * (0.85 + 0.25 * dabs(p, 0.05, 2.0))[:, None]
    letters = ramp(noise(p * np.array([1.0, 3.0, 1.0]), 0.025, 3.0), 0.68, 0.74) * ramp(dabs(p, (0.25, 0.08, 0.25), 4.0), 1.0 - s["ink"], 1.05 - s["ink"])
    pick = (dabs(p, (0.25, 0.08, 0.25), 5.0) * 5).astype(int) % 5
    inks = np.array([(236, 232, 220), (236, 232, 220), (196, 50, 40), (60, 90, 170), (220, 180, 50)], np.float64)[pick]
    colour = mix(colour, inks, letters * 0.9)
    edge = ramp(noise(p, 0.08, 6.0), 0.78, 0.84)
    return mix(colour, colour * 0.5, edge) * s["tone"][:, None], slab * 0.02 - edge * 0.01


def chorten(rng: np.random.Generator, spec: dict) -> Solid:
    """A chorten (stupa) of Tibet, Ladakh, Nepal and Bhutan, or a `mani` wall: a long low wall of stones
    and mud `long` metres, `wall` high, whitewashed or bare, its flat top heaped with carved prayer
    stones, a chorten at one or both ends (`ends`)."""
    s = _look(spec)
    number = spec.get("number", 0)
    side = -1.0 if number % 2 else 1.0
    solid = Solid(seed=int(rng.integers(1, 10000)), foot=0.02, shadow=0.42)
    build = jg._Build(solid, turned(about_y=side * rng.uniform(0.15, 0.4)))
    high = s["height"] * rng.uniform(0.92, 1.08)
    if not s.get("mani"):
        top = _chorten(build, rng, 0.0, high, s)
        if s.get("flags"):   # a string of flags from its spire to the ground
            _flag_string(build, rng, (0.0, top - high * 0.1, 0.0), (high * 1.1 * side, 0.05, 0.6), 0.2, {"flag": 0.18, "fade": 0.35})
        return solid
    long = s["long"] * rng.uniform(0.9, 1.1)
    wall = s.get("wall", 1.4)
    thick = s.get("thick", 1.2)
    stuff, look = (as_ground_whitewash, _wash(s.get("wash", (240, 236, 226)), s.get("wear", 0.5), s.get("mud", 0.4))) if s.get("washed", True) else (stone.granite, {"lichen": 0.5})
    build.box((-long * 0.5, wall * 0.5, 0.0), (long * 0.5, wall * 0.5, 0.0), wall, thick, stuff, look, grounded=True, round_=0.6)
    for k in range(int(long / 0.3)):   # the heap of carved stones along the top, edge on and leaning
        x = -long * 0.5 + (k + rng.uniform(0.1, 0.9)) * 0.3
        for j in range(2):
            zz = rng.uniform(-0.35, 0.35) * thick
            h = rng.uniform(0.15, 0.32)
            build.box((x - 0.12, wall + h * 0.45, zz), (x + 0.12 + rng.normal(0.0, 0.03), wall + h * 0.45 + rng.normal(0.0, 0.03), zz + rng.normal(0.0, 0.04)), h, 0.06, as_ground_mani,
                      {"ink": s.get("ink", 0.4), "tone": rng.uniform(0.85, 1.1)}, round_=0.7)
    for k in range(int(long / 1.2)):   # big carved slabs propped against its face
        if rng.uniform() < s.get("slabs", 0.4):
            x = rng.uniform(-0.45, 0.45) * long
            h = rng.uniform(0.35, 0.6)
            build.box((x - 0.2, h * 0.5, thick * 0.55), (x + 0.2, h * 0.5 + 0.02, thick * 0.6), h, 0.07, as_ground_mani, {"ink": 0.7, "tone": rng.uniform(0.9, 1.1)}, grounded=True, round_=0.7)
    for end in s.get("ends", (-1.0, 1.0)):
        _chorten(jg._Build(solid, build.frame, build._place((end * (long * 0.5 + high * 0.2), 0.0, 0.0))), rng, 0.0, high, s)
    return solid



# ---- ovoo ----

KHADAG = [(60, 120, 210), (90, 150, 220), (50, 100, 190), (230, 230, 226), (240, 200, 50)]


def _scarf(build, rng, a, b, colour, wide=0.12, z=0.0):
    """A khadag: a long silk scarf tied on at `a` and hanging or streaming to `b`, a little twisted."""
    a, b = np.asarray(a, np.float64), np.asarray(b, np.float64)
    pts = [a + (b - a) * t + np.array([0.0, -np.sin(np.pi * t) * 0.08, rng.normal(0.0, 0.02)]) for t in np.linspace(0.0, 1.0, 6)]
    build.bar(pts, wide * rng.uniform(0.7, 1.1), 0.01, sg.sa_ground_paint, _paint(colour, 0.1))


def ovoo(rng: np.random.Generator, spec: dict) -> Solid:
    """A Mongolian ovoo: a cairn of the place's stones (sa_ground's cairn) heaped at a pass or a hilltop, with
    a bundle of poles and dead branches (`sticks`) stood in its top, tied all over with blue khadag scarves
    (and white, yellow, green) that hang and stream off in the wind, more draped over the stones; a ring of
    stones on the ground round it in some (`ring`). Travellers walk round it three times."""
    s = _look(spec)
    number = spec.get("number", 0)
    side = -1.0 if number % 2 else 1.0
    high = s["height"] * rng.uniform(0.9, 1.1)
    solid = sg.cairn(rng, {"height": high, "base": s.get("base", 0.7), "stone": s.get("stone", 0.2), "stuff": s.get("stuff", "granite"), "look": s.get("look", {"lichen": 0.5}),
                           "shape": s.get("shape", 1.1), "number": number})
    build = jg._Build(solid, turned(about_y=side * rng.uniform(0.1, 0.3)))
    wind = side * s.get("wind", 0.5)
    tips = []
    for k in range(int(s.get("sticks", 7))):   # the bundle of poles and branches stood up in the cairn
        lean = rng.normal(0.0, 0.18)
        long = high * s.get("pole", 1.0) * rng.uniform(0.5, 1.1)
        foot = np.array([rng.normal(0.0, 0.08), high * 0.75, rng.normal(0.0, 0.08)])
        tip = foot + np.array([np.sin(lean) * long, np.cos(lean) * long, rng.normal(0.0, 0.1)])
        mid = (foot + tip) * 0.5 + rng.normal(0.0, 0.04, 3)
        build.rod([foot, mid, tip], [0.035, 0.028, 0.015], timber.wood, {"warm": 0.2, "pale": 0.5, "tone": 0.8}, grounded=False)
        if rng.uniform() < 0.5:   # a twig off it
            way = np.array([rng.choice([-1.0, 1.0]) * 0.5, 0.8, 0.0])
            build.rod([mid, mid + way * long * 0.25], 0.012, timber.wood, {"warm": 0.2, "pale": 0.5, "tone": 0.8}, grounded=False)
        tips.append((foot, tip))
    colours = s.get("scarves", KHADAG)
    for k in range(int(s.get("khadag", 24))):
        foot, tip = tips[int(rng.integers(len(tips)))]
        at = foot + (tip - foot) * rng.uniform(0.35, 1.0)
        long = rng.uniform(0.3, 0.9)
        streams = rng.uniform() < 0.5
        end = at + (np.array([wind * long, -long * 0.25, rng.normal(0.0, 0.2)]) if streams else np.array([rng.normal(0.0, 0.1), -long, rng.normal(0.0, 0.1)]))
        _scarf(build, rng, at, end, colours[int(rng.integers(len(colours)))])
    base = high * s.get("base", 0.7)
    for k in range(int(s.get("draped", 6))):   # scarves laid over the stones
        a = rng.uniform(0.2, np.pi - 0.2)
        at = np.array([np.cos(a) * base * 0.2, high * rng.uniform(0.5, 0.8), np.sin(a) * base * 0.2])
        end = np.array([np.cos(a) * base * 0.85, high * rng.uniform(0.05, 0.25), np.sin(a) * base * 0.75])
        _scarf(build, rng, at, end, colours[int(rng.integers(len(colours)))])
    if s.get("bottles"):   # offerings: vodka and milk bottles stood among the stones
        for k in range(int(s["bottles"])):
            a = rng.uniform(0.3, np.pi - 0.3)
            sg._bottle(build, rng, (np.cos(a) * base * 0.9, 0.02, np.sin(a) * base * 0.8), colour=[(220, 230, 236), (140, 190, 150)][k % 2])
    return solid


# ---- ger ----

def yurt(rng: np.random.Generator, spec: dict) -> Solid:
    """A Mongolian ger or Kazakh kiyiz üy: a round wall of felt under white canvas `wall` metres high and
    `wide` across, girdled by ropes, a low cone of roof (`rise`, a Kazakh one higher and rounder) to the
    crown ring, the crown's felt flap folded back, a painted wooden door facing the track, and the stove
    pipe standing out of the crown with its little cap; a `panel` (a solar panel leant against it) and a
    `dish` as many have now."""
    s = _look(spec)
    number = spec.get("number", 0)
    side = -1.0 if number % 2 else 1.0
    solid = Solid(seed=int(rng.integers(1, 10000)), foot=0.02, shadow=0.45)
    build = jg._Build(solid, turned(about_y=side * rng.uniform(0.25, 0.6)))
    r = s["wide"] * 0.5 * rng.uniform(0.95, 1.05)
    wall = s.get("wall", 1.5) * rng.uniform(0.95, 1.05)
    rise = s.get("rise", 1.0) * rng.uniform(0.95, 1.05)
    felt = {"dirt": s.get("dirt", 0.3), "r": float(s.get("cloth", (236, 232, 220))[0]), "g": float(s.get("cloth", (236, 232, 220))[1]), "b": float(s.get("cloth", (236, 232, 220))[2])}
    build.prism(0.0, wall, r, r * 1.01, as_ground_felt, felt, sides=28, grounded=True)
    if s.get("skirt"):   # a darker felt skirt round the foot, or the border's band of pattern
        build.prism(0.0, wall * 0.16, r * 1.012, r * 1.012, sg.sa_ground_paint, _paint(s["skirt"], 0.3), sides=28)
    rope = (70, 56, 44)
    for y in s.get("ropes", (0.35, 0.95)):   # the girdling ropes
        build.prism(wall * y - 0.025, wall * y + 0.025, r * 1.02, r * 1.02, sg.sa_ground_paint, _paint(rope, 0.0), sides=28)
    crown = r * 0.2
    cap = {**felt, "dirt": felt["dirt"] + 0.2}
    if s.get("dome"):   # Kazakh: the roof poles bent, so the roof swells
        build.prism(wall - 0.06, wall + rise * 0.5, r * 1.04, r * 0.72, as_ground_felt, cap, sides=28)
        build.prism(wall + rise * 0.5 - 0.03, wall + rise, r * 0.72, crown, as_ground_felt, cap, sides=28)
    else:
        build.prism(wall - 0.06, wall + rise, r * 1.05, crown, as_ground_felt, cap, sides=28)
    top = wall + rise
    build.prism(top - 0.02, top + 0.08, crown * 1.05, crown * 0.95, sg.sa_ground_paint, _paint(s.get("door", (196, 90, 40)), 0.4), sides=16)   # the crown ring
    for k in range(4):   # ropes over the roof from the crown down to the wall
        a = (k + 0.5) / 4 * np.pi
        pts = [np.array([np.cos(a) * (crown + (r * 1.06 - crown) * t), top + 0.03 - (rise + 0.03) * t ** 0.9, np.sin(a) * (crown + (r * 1.06 - crown) * t)]) for t in np.linspace(0.0, 1.0, 6)]
        build.rod(pts, 0.012, sg.sa_ground_paint, _paint(rope, 0.0), grounded=False)
    # the crown's felt cover, a square flap half drawn back over the roof
    build.box((-crown * 1.1, top + 0.02, -crown * 0.6), (crown * 1.1, top - rise * 0.25, -crown * 2.2), 0.05, crown * 2.2, as_ground_felt, cap)
    # the door: a low painted wooden door in its frame, facing the eye
    door = s.get("door", (196, 90, 40))
    dw, dh = 0.8, min(wall * 0.9, 1.35)
    build.box((-dw * 0.6, dh * 0.5, r * 1.0), (dw * 0.6, dh * 0.5, r * 1.0), dh + 0.1, 0.08, sg.sa_ground_paint, _paint(door, 0.35), grounded=True)
    build.box((-dw * 0.38, dh * 0.5, r * 1.04), (dw * 0.38, dh * 0.5, r * 1.04), dh * 0.85, 0.02, sg.sa_ground_paint, _paint(s.get("panel_colour", (60, 120, 170)), 0.3))
    build.box((-dw * 0.25, dh * 0.62, r * 1.055), (dw * 0.25, dh * 0.62, r * 1.055), dh * 0.25, 0.01, sg.sa_ground_paint, _paint((230, 180, 60), 0.3))
    # the stove pipe, off the crown's middle, with a cap
    pipe = np.array([crown * 0.3, top - 0.1, -crown * 0.2])
    end = pipe + np.array([rng.normal(0.0, 0.03), s.get("pipe", 1.0), 0.0])
    build.rod([pipe, end], 0.06, sg.sa_ground_paint, _paint((70, 68, 66), 0.5), grounded=False)
    build.prism(end[1], end[1] + 0.06, 0.13, 0.05, sg.sa_ground_paint, _paint((60, 58, 56), 0.5), sides=8, x=end[0])
    if s.get("panel"):   # a solar panel on its stand beside the door
        x = side * r * 0.75
        build.box((x - 0.4, 0.55, r * 0.95), (x + 0.4, 0.75, r * 1.1), 0.9, 0.04, sg.sa_ground_paint, _paint((40, 50, 80), 0.0))
        build.rod([(x, -0.03, r * 1.2), (x, 0.6, r * 1.05)], 0.02, sg.sa_ground_paint, _paint((120, 120, 120), 0.2))
    if s.get("dish"):
        build.egg((-side * r * 0.55, wall + 0.3, r * 0.6), (0.3, 0.3, 0.06), sg.sa_ground_paint, _paint((220, 220, 220), 0.2), frame=turned(about_y=0.6))
    return solid


# ---- roadside shrines ----

SAFFRON = (232, 120, 30)
VERMILION = (200, 40, 30)


def _pennant(build, rng, x, high, colour, z=0.0):
    """A bamboo pole with a triangular pennant, saffron or red, flying from its top."""
    tip = np.array([x, high, z])
    build.rod([(x, -0.03, z), tip], 0.02, timber.wood, {"warm": 0.6, "pale": 0.5, "tone": 0.9})
    for k in range(5):   # the triangle in strips, narrowing to its point
        t0, t1 = k / 5, (k + 1) / 5
        h = 0.35 * (1.0 - (t0 + t1) * 0.5)
        build.box((x + 0.02 + 0.55 * t0, high - 0.2, z), (x + 0.02 + 0.55 * t1, high - 0.2 - 0.02 * k, z + rng.normal(0.0, 0.01)), h, 0.008, sg.sa_ground_paint, _paint(colour, 0.2))


def _spire(build, x, y, w, h, colour, wear):
    """A shikhara: the curved tower of a Hindu shrine, in courses that narrow upward, ribbed, with the
    ribbed disc (amalaka) and the pot (kalasha) on its top."""
    look = _wash(colour, wear, 0.2)
    for k in range(7):
        t0, t1 = k / 7, (k + 1) / 7
        r0, r1 = w * 0.5 * np.cos(t0 * 1.25), w * 0.5 * np.cos(t1 * 1.25)
        build.prism(y + h * t0, y + h * t1 * 0.995, r0, r1, as_ground_whitewash, {**look, "tone": 1.0 - 0.04 * (k % 2)}, sides=8, turn=np.pi / 8)
    top = y + h
    build.prism(top - 0.01, top + w * 0.1, w * 0.22, w * 0.2, as_ground_whitewash, look, sides=16)
    build.egg((x, top + w * 0.16, 0.0), (w * 0.08, w * 0.08, w * 0.08), sg.sa_ground_paint, _paint(GOLD, 0.1))
    build.egg((x, top + w * 0.27, 0.0), (w * 0.03, w * 0.07, w * 0.03), sg.sa_ground_paint, _paint(GOLD, 0.1))


def shrine(rng: np.random.Generator, spec: dict) -> Solid:
    """A roadside shrine. `form` "hindu": a small whitewashed or saffron-washed temple on a plinth, a square
    cell with a dark doorway (the god's image inside, smeared vermilion), a shikhara on top, a pennant on its
    pole beside it; "spirit": the Thai and Lao spirit house, a little ornate house of steep tiered roofs on a
    post, garlands of marigolds and offerings on its platform; "tudi": the Chinese earth god's shrine, a
    small red-painted brick house under a tiled roof with upturned eaves and an incense pot before it;
    "stone": a stone smeared with vermilion under a little canopy of tin, with a trident."""
    s = _look(spec)
    number = spec.get("number", 0)
    side = -1.0 if number % 2 else 1.0
    solid = Solid(seed=int(rng.integers(1, 10000)), foot=0.015, shadow=0.45)
    build = jg._Build(solid, turned(about_y=side * rng.uniform(0.25, 0.55)))
    form = s.get("form", "hindu")
    wear = s.get("wear", 0.3)
    if form == "hindu":
        w = s.get("cell", 0.9) * rng.uniform(0.92, 1.08)
        plinth = s.get("plinth", 0.4)
        build.box((-w * 0.85, plinth * 0.5, 0.0), (w * 0.85, plinth * 0.5, 0.0), plinth, w * 1.6, as_ground_whitewash, _wash(s.get("base", (220, 210, 196)), wear, 0.4), grounded=True, round_=0.62)
        build.box((-w * 0.3, plinth * 0.25, w * 0.85), (w * 0.3, plinth * 0.25, w * 0.85), plinth * 0.5, w * 0.25, as_ground_whitewash, _wash(s.get("base", (220, 210, 196)), wear, 0.4), grounded=True, round_=0.62)   # the step
        colour = s.get("walls", (246, 244, 236))
        h = w * 1.05
        build.box((-w * 0.5, plinth + h * 0.5, 0.0), (w * 0.5, plinth + h * 0.5, 0.0), h, w, as_ground_whitewash, _wash(colour, wear, 0.3), round_=0.62)
        build.box((-w * 0.6, plinth + h, 0.0), (w * 0.6, plinth + h, 0.0), w * 0.1, w * 1.2, as_ground_whitewash, _wash(s.get("trim", SAFFRON), wear, 0.2), round_=0.62)
        build.box((-w * 0.2, plinth + h * 0.4, w * 0.5), (w * 0.2, plinth + h * 0.4, w * 0.5), h * 0.62, 0.03, sg.sa_ground_paint, _paint((40, 30, 28), 0.0))   # the doorway
        build.egg((0.0, plinth + h * 0.22, w * 0.5), (w * 0.08, h * 0.12, 0.03), sg.sa_ground_paint, _paint(VERMILION, 0.1))   # the image, smeared vermilion
        build.box((-w * 0.25, plinth + h * 0.72, w * 0.52), (w * 0.25, plinth + h * 0.72, w * 0.52), h * 0.05, 0.02, sg.sa_ground_paint, _paint(s.get("trim", SAFFRON), 0.1))
        _spire(build, 0.0, plinth + h + w * 0.05, w * 0.95, w * s.get("tower", 1.3), s.get("tower_colour", colour), wear)
        if s.get("pennant", True):
            _pennant(build, rng, side * w * 1.1, plinth + h + w * 1.6, s.get("flag", SAFFRON), z=-w * 0.3)
        if s.get("bell"):
            build.egg((side * -w * 0.65, plinth + h * 0.85, w * 0.4), (0.05, 0.06, 0.05), sg.sa_ground_paint, _paint(GOLD, 0.2))
    elif form == "spirit":
        post = s.get("post", 1.2)
        w = s.get("house", 0.55) * rng.uniform(0.92, 1.08)
        build.box((0.0, -0.05, 0.0), (0.0, post, 0.0), 0.14, 0.14, as_ground_whitewash, _wash(s.get("post_colour", (236, 232, 222)), wear, 0.2), grounded=True)
        build.box((-w * 0.95, post, 0.0), (w * 0.95, post, 0.0), 0.05, w * 1.5, as_ground_whitewash, _wash(s.get("post_colour", (236, 232, 222)), wear, 0.2))   # the platform
        walls = s.get("walls", (240, 236, 226))
        h = w * 0.7
        build.box((-w * 0.5, post + h * 0.5, 0.0), (w * 0.5, post + h * 0.5, 0.0), h, w * 0.8, as_ground_whitewash, _wash(walls, wear * 0.5, 0.0))
        for k in range(4):   # pillars along its front, gilded
            x = (k / 3 - 0.5) * w
            build.box((x, post, w * 0.45), (x, post + h, w * 0.45), 0.03, 0.03, sg.sa_ground_paint, _paint(GOLD, wear))
        roof = s.get("roof", (170, 40, 36))
        trim = s.get("roof_trim", (40, 110, 60))
        y = post + h
        for tier in range(int(s.get("tiers", 2))):   # steep gabled roofs, one on another, each smaller
            span = w * (0.62 - 0.14 * tier)
            rise = w * 0.55 * (1.0 - 0.2 * tier)
            for sgn in (-1.0, 1.0):
                build.box((sgn * span, y - 0.04, 0.0), (0.0, y + rise, 0.0), 0.025, w * (0.95 - 0.15 * tier), sg.sa_ground_paint, _paint(roof if tier % 2 == 0 else trim, wear))
                # the chofa, a gilded hook rising from each end of the ridge, and the gilded barge boards
                build.box((sgn * span, y - 0.04, w * 0.49), (0.0, y + rise, w * 0.49), 0.03, 0.02, sg.sa_ground_paint, _paint(GOLD, wear))
            build.egg((0.0, y + rise + 0.04, 0.0), (0.02, 0.07, 0.02), sg.sa_ground_paint, _paint(GOLD, wear))
            y += rise * 0.45
        for k in range(int(s.get("garlands", 6))):   # marigold garlands and offerings on the platform
            x = rng.uniform(-0.8, 0.8) * w
            build.egg((x, post + 0.06, w * 0.62), (0.05, 0.05, 0.05), sg.sa_ground_paint, _paint([(240, 150, 20), (250, 200, 40), (230, 60, 90)][k % 3], 0.0))
        for k in range(int(s.get("figures", 3))):   # little figures and a red soda bottle
            x = rng.uniform(-0.8, 0.8) * w
            build.egg((x, post + 0.1, w * 0.68), (0.025, 0.07, 0.025), sg.sa_ground_paint, _paint([(236, 230, 210), (200, 40, 40), (230, 180, 60)][k % 3], 0.1))
    elif form == "tudi":
        w = s.get("house", 0.9) * rng.uniform(0.92, 1.08)
        h = w * 0.85
        build.box((-w * 0.55, 0.1, 0.0), (w * 0.55, 0.1, 0.0), 0.2, w * 0.95, stone.granite, {"lichen": 0.2}, grounded=True, round_=0.62)
        build.box((-w * 0.5, 0.2 + h * 0.5, 0.0), (w * 0.5, 0.2 + h * 0.5, 0.0), h, w * 0.8, as_ground_whitewash, _wash(s.get("walls", (190, 50, 40)), wear, 0.1))
        build.box((-w * 0.22, 0.2 + h * 0.42, w * 0.4), (w * 0.22, 0.2 + h * 0.42, w * 0.4), h * 0.6, 0.03, sg.sa_ground_paint, _paint((30, 26, 24), 0.0))
        for sgn in (-1.0, 1.0):   # red paper couplets either side of the niche
            build.box((sgn * w * 0.34, 0.2 + h * 0.2, w * 0.41), (sgn * w * 0.34, 0.2 + h * 0.75, w * 0.41), 0.09, 0.01, sg.sa_ground_paint, _paint((220, 40, 36), 0.3))
        tiles = s.get("tiles", (70, 90, 80))
        y = 0.2 + h
        for sgn in (-1.0, 1.0):   # the tiled roof, its eaves swept up at the corners
            build.bar([(sgn * w * 0.82, y + 0.08, 0.0), (sgn * w * 0.6, y - 0.01, 0.0), (sgn * w * 0.3, y + w * 0.14, 0.0), (0.0, y + w * 0.3, 0.0)], 0.06, w * 1.1, sg.sa_ground_paint, _paint(tiles, wear))
        build.box((-w * 0.35, y + w * 0.3, 0.0), (w * 0.35, y + w * 0.3, 0.0), 0.07, 0.08, sg.sa_ground_paint, _paint(tiles, wear))   # the ridge
        front = jg._Build(solid, build.frame, build._place((0.0, 0.0, w * 0.85)))
        front.prism(0.0, 0.3, 0.16, 0.2, sg.sa_ground_paint, _paint((60, 56, 50), 0.2), sides=10, grounded=True)   # the incense pot before it, joss sticks in it
        for k in range(5):
            front.rod([(rng.normal(0.0, 0.05), 0.28, 0.0), (rng.normal(0.0, 0.07), 0.55, rng.normal(0.0, 0.03))], 0.004, sg.sa_ground_paint, _paint((180, 60, 40), 0.0), grounded=False)
    else:   # a stone daubed with vermilion and ghee under a scrap of tin roof, a trident
        build.box((-0.6, 0.12, 0.0), (0.6, 0.12, 0.0), 0.24, 0.9, as_ground_whitewash, _wash((214, 206, 190), 0.6, 0.5), grounded=True, round_=0.62)
        stone.block(solid, rng, build._place((0.0, 0.45, 0.0)), (0.2, 0.25, 0.16), as_ground_whitewash, 1.15, turned(rng.uniform(0, 3)), 1, _wash(s.get("daub", VERMILION), 0.3, 0.0))
        for k in range(int(rng.integers(2, 5))):
            x = rng.uniform(-0.45, 0.45)
            stone.block(solid, rng, build._place((x, 0.3, rng.uniform(-0.1, 0.3))), (0.07, 0.06, 0.06), as_ground_whitewash, 1.2, None, 1, _wash([(220, 110, 30), VERMILION][k % 2], 0.3, 0.0))
        trident = np.array([0.35, 0.24, -0.15])
        build.rod([trident, trident + (0.0, 1.3, 0.0)], 0.015, sg.sa_ground_paint, _paint((120, 120, 124), 0.3), grounded=False)
        for dx in (-0.1, 0.0, 0.1):
            build.rod([trident + (dx * 0.4, 1.15, 0.0), trident + (dx, 1.2, 0.0), trident + (dx, 1.42 if dx == 0.0 else 1.35, 0.0)], 0.012, sg.sa_ground_paint, _paint((120, 120, 124), 0.3), grounded=False)
        _pennant(build, rng, -0.5, 2.2, s.get("flag", VERMILION), z=-0.3)
        if s.get("canopy", False):
            for x in (-0.55, 0.55):
                build.rod([(x, 0.2, -0.35), (x, 1.5, -0.35)], 0.02, timber.wood, POLE)
            build.box((-0.75, 1.55, -0.05), (0.75, 1.5, -0.05), 0.02, 0.9, sg.sa_ground_paint, _paint((150, 150, 150), 0.7))
    return solid



# ---- rice terraces ----

def _lifted(plant, sub, z, y, dim=1.0, haze=0.0):
    """Copy what was painted into `sub` (standing on the ground) into `plant`, raised `y` metres onto a
    terrace's tread, dimmed and hazed as the far terraces are."""
    for zz, pts, colour in sub._polygons:
        plant.polygon(z + zz, pts + np.array([0.0, y]), np.array(colour[:3], np.float64) * dim + haze)
    for zz, pts, wide, colour in sub._lines:
        plant.line(z + zz, pts + np.array([0.0, y]), wide, np.array(colour[:3], np.float64) * dim + haze)


def terraces(rng: np.random.Generator, spec: dict) -> Plant:
    """Rice terraces contouring round a hillside that faces the eye: `steps` [fewest, most] terraces, each
    riser `riser` metres high (an earth bank grassed over, or at Banaue a dry-stone `wall`), the hill `wide`
    metres across at its foot and narrowing upward, so the ends step in like stairs. Seen this way the
    terraces are stacked bands following the contour, each a bank with a level field above it holding rice
    (na_ground's bunch grass, `hill`, on a solid band of its own green), or standing water with the sky in
    it (`crop` "water"), or stubble; the near terraces overlap the foot of the ones behind them."""
    s = _look(spec)
    plant = Plant()
    bank = s.get("bank", [(50, 74, 36), (84, 116, 52), (132, 160, 84)])
    soil = np.array(s.get("soil", (110, 86, 62)), np.float64)
    n = _count(rng, s.get("steps", (4, 5)))
    half0 = s["wide"] * 0.5 * rng.uniform(0.9, 1.1)
    levels = np.concatenate([[0.0], np.cumsum(s.get("riser", 1.2) * rng.uniform(0.8, 1.2, n))])
    top = levels[-1] + s.get("riser", 1.2) * 0.5
    lean = rng.normal(0.0, 0.15) * half0   # the hill's crown off to one side
    def half(y):
        return half0 * (1.0 - (y / top) ** s.get("shape", 1.4)) ** 0.6

    def edge(y, k, xs):   # the contour line at level y, wandering a little up and down
        return y + 0.12 * np.sin(xs * 0.5 + k * 1.7) + 0.06 * np.sin(xs * 1.3 + k * 4.1) - 0.15 * np.cos(np.clip(xs / max(half(y), 0.5), -1.0, 1.0) * np.pi * 0.5) * s.get("bow", 1.0)

    crop = s.get("crop", "rice")
    hill = s["hill"]
    for i in range(n - 1, -1, -1):   # from the top terrace (furthest) down to the nearest
        z = float(i) * -1.0
        y0, y1 = levels[i], levels[i + 1]
        h0 = half(y0)
        h1 = half(y1)
        c = lean * y0 / top
        # the field on top of this riser: from here back to the next riser
        xs = np.linspace(c - h1 * 0.98, c + h1 * 0.98, max(int(h1 * 2 / 0.25), 6))
        ys = edge(y1, i + 1, xs)
        if crop in ("rice", "water"):
            band = hill["height"] * 0.8
            green = np.array(hill["colours"][1], np.float64) * 0.75
            if crop == "water":   # a sheet of sky-bright water
                plant.polygon(z - 0.6, list(zip(xs, ys + 0.3)) + list(zip(xs[::-1], ys[::-1] - 0.02)), (182, 200, 212))
            else:
                plant.polygon(z - 0.6, list(zip(xs, ys + band * rng.uniform(0.9, 1.0, len(xs)))) + list(zip(xs[::-1], ys[::-1] - 0.02)), green)
            for k in range(int((xs[-1] - xs[0]) / s.get("spacing", 0.35))):
                x = xs[0] + (k + rng.uniform(0.2, 0.8)) * s.get("spacing", 0.35)
                sub = Plant()
                ng._tuft(sub, rng, hill, (x, 0.0), rng.uniform(0.85, 1.05))
                _lifted(plant, sub, z - 0.55, float(np.interp(x, xs, ys)))
        elif crop == "stubble":
            plant.polygon(z - 0.6, list(zip(xs, ys + 0.12)) + list(zip(xs[::-1], ys[::-1] - 0.02)), soil * 1.1)
            for k in range(int((xs[-1] - xs[0]) / 0.07)):
                x = xs[0] + rng.uniform(0.0, 1.0) * (xs[-1] - xs[0])
                y = float(np.interp(x, xs, ys)) + 0.05
                plant.line(z - 0.55, [(x, y), (x + rng.normal(0.0, 0.02), y + rng.uniform(0.1, 0.25))], 0.025, np.array((186, 160, 104)) * rng.uniform(0.75, 1.1))
        # the riser: a bank (or wall) from the field below up to this field, its ends stepping in
        xs0 = np.linspace(c - h0, c + h0, max(int(h0 * 2 / 0.25), 6))
        bottom = edge(y0, i, xs0) if i > 0 else np.full(len(xs0), -0.02)
        batter = (y1 - y0) * s.get("batter", 0.3)
        xs1 = np.linspace(c - h1 - batter * 0.3, c + h1 + batter * 0.3, len(xs0))
        upper = edge(y1, i + 1, xs1)
        face = list(zip(xs1, upper)) + list(zip(xs0[::-1], bottom[::-1]))
        if s.get("wall"):
            plant.polygon(z, face, (118, 110, 98))
            for k in range(int((xs0[-1] - xs0[0]) * (y1 - y0) / 0.05)):
                t = rng.uniform(0.0, 1.0)
                x = xs1[0] + 0.1 + (xs1[-1] - xs1[0] - 0.2) * rng.uniform(0.0, 1.0)
                lo, hi = float(np.interp(x, xs0, bottom)), float(np.interp(x, xs1, upper))
                if hi <= lo + 0.1:
                    continue
                plant.disc(z + 1e-3, (x, lo + 0.08 + (hi - lo - 0.16) * t), rng.uniform(0.07, 0.11), np.array([(92, 86, 78), (132, 124, 112), (164, 156, 142)][int(rng.integers(3))]) * rng.uniform(0.9, 1.1), sides=6, squash=0.6)
            for k in range(int((xs0[-1] - xs0[0]) / 0.3)):   # ferns and grass in the wall's joints
                x = rng.uniform(xs0[0], xs0[-1])
                y = float(np.interp(x, xs1, upper)) - rng.uniform(0.0, 0.3)
                tone = _tones(bank, rng.uniform(0.3, 0.9))
                _ribbon(plant, z + 2e-3, (x, y), rng.normal(0.0, 0.8), rng.uniform(0.1, 0.3), rng.normal(0.0, 0.8), 0.04, tone * 0.8, tone, pieces=2)
        else:
            plant.polygon(z, face, _tones(bank, 0.45))
            # light across the bank's face: lit high, in shadow under the lip of the field below's crop
            plant.polygon(z + 1e-4, list(zip(xs1, upper)) + list(zip(xs1[::-1], upper[::-1] - (y1 - y0) * 0.35)), _tones(bank, 0.62))
            for k in range(int((xs0[-1] - xs0[0]) * (y1 - y0) * 14)):   # grass and weeds on the bank
                x = rng.uniform(xs0[0], xs0[-1])
                lo, hi = float(np.interp(x, xs0, bottom)), float(np.interp(x, xs1, upper))
                y = lo + (hi - lo) * rng.uniform(0.05, 1.0)
                tone = _tones(bank, np.clip(0.3 + 0.6 * (y - lo) / max(hi - lo, 0.1) + rng.normal(0.0, 0.15), 0.0, 1.0))
                _ribbon(plant, z + 2e-3, (x, y), rng.normal(0.0, 0.5), rng.uniform(0.1, 0.3), rng.normal(0.0, 0.6), 0.035, tone * 0.85, tone, pieces=2)
        if crop == "water":   # the water's edge along the bund, and the bund's mud lip
            plant.polygon(z + 3e-3, list(zip(xs1, upper + 0.03)) + list(zip(xs1[::-1], upper[::-1] - 0.06)), soil * 0.9)
    return plant


KINDS = {
    # ---- steppe ----
    # Achnatherum splendens (chiy, dérisün): giant dense tussocks of the Mongolian and Kazakh steppe, salt flats and Tibet: a fountain of stiff
    # rolled grey-green leaves, and a sheaf of tall straight culms carrying long narrow silvery panicles that go straw and stand all winter
    "achnatherum": ("grass", "M", 6, {
        "height": 0.8, "blades": 900, "foot": 0.26, "splay": 0.8, "droop": 0.6, "power": 1.7, "wide": 0.005, "colours": CHIY, "dry": (206, 196, 160), "dry_share": 0.35,
        "flat": 0.12, "ruffle": 0.16, "least": 0.4, "thatch": [120, (150, 140, 116)],
        "culms": [CHIY_CULMS, CHIY_OLD],
        "looks": [
            {},
            {"foot": 0.34, "blades": 1200, "culms": [{**CHIY_CULMS, "count": 110, "height": 2.2}, CHIY_OLD]},
            {"colours": CHIY_DRY, "dry_share": 0.6, "culms": [{**CHIY_CULMS, "colours": [(150, 138, 100), (220, 208, 166)], "head": {**CHIY_CULMS["head"], "colour": (214, 200, 160)}}, CHIY_OLD]},   # autumn, cured
            {"height": 0.6, "foot": 0.2, "blades": 700, "culms": [{**CHIY_CULMS, "count": 40, "height": 1.5}, {**CHIY_OLD, "count": 20}]},
            {"colours": CHIY_DRY, "dry_share": 0.8, "blades": 600, "height": 0.55, "culms": [{**CHIY_OLD, "count": 90, "height": 1.8, "colours": [(150, 140, 116), (214, 206, 186)]}]},  # winter: grey straw
            {"tufts": (2, 2), "across": 0.55, "deep": 0.15, "ends": 0.2, "vary": 0.3, "blades": 700, "culms": [{**CHIY_CULMS, "count": 50}, {**CHIY_OLD, "count": 25}]},
        ]}),
    # ---- river flats ----
    # Saccharum spontaneum, kans or kash: a tall stand of narrow-leaved canes on the sand and silt of the Ganga, Brahmaputra and Terai rivers,
    # white with silky plumes after the monsoon (September-October), so a whole flat goes white
    "kans_grass": ("jp_susuki", "M", 6, {
        "tufts": 2, "across": 0.45, "leaves": KANS_LEAVES, "stem": KANS_STEM, "plume": KANS_PLUME,
        "looks": [
            {},
            {"tufts": 3, "across": 0.7, "stem": {"height": 3.5, "count": (24, 34)}},
            {"tufts": 1, "leaves": {"height": 1.3, "foot": 0.16, "blades": 200}, "stem": {"height": 2.4, "count": (14, 20)}},
            {"stem": {"count": (0, 0)}, "leaves": {"height": 2.0, "blades": 320, "droop": 0.8}},                                                         # monsoon: green canes, no plumes yet
            {"leaves": {"colours": KANS_DRY, "dry_share": 0.5, "rib": (210, 200, 170)}, "stem": {"colours": [(140, 120, 86), (196, 178, 136)]},
             "plume": {"colour": (188, 180, 166), "sheen": (226, 220, 206), "open": 0.8, "droop": 1.3, "fluff": 1.0, "hairs": 14}},                    # winter: the plumes blown ragged
            {"tufts": 2, "across": 0.5, "plume": {"open": 0.3, "droop": 0.5}, "stem": {"nod": 0.6}},
        ]}),
    # ---- the humid tropics ----
    # Imperata cylindrica, lalang, alang-alang, cogon: a dense sward of stiff upright yellow-green blades on cleared and burnt ground all over
    # Southeast Asia; fluffy white cylindrical spikes stand out of it after a burn and in the dry season
    "lalang": ("grass", "S", 6, {
        "tufts": (9, 12), "across": 0.65, "deep": 0.2, "ends": 0.35, "vary": 0.3,
        "height": 0.75, "blades": 90, "foot": 0.05, "splay": 0.35, "droop": 0.35, "power": 2.0, "wide": 0.012, "colours": LALANG, "dry": (200, 184, 120), "dry_share": 0.12,
        "flat": 0.1, "ruffle": 0.15, "least": 0.5,
        "culms": {"count": 3, "height": 0.6, "least": 0.6, "splay": 0.2, "lean": 0.08, "bend": 0.08, "wide": 0.003, "colours": [(110, 110, 80), (170, 160, 120)],
                  "head": {"kind": "club", "colour": (238, 236, 228), "long": 0.15, "wide": 0.028, "share": 0.95}},
        "looks": [
            {},
            {"culms": {"count": 8, "height": 0.7}},                                                    # flowering after a burn: white with spikes
            {"culms": {"count": 0}, "height": 0.95, "blades": 110},                                    # rank and green, no spikes
            {"colours": LALANG_DRY, "dry_share": 0.45, "culms": {"count": 2, "head": {"colour": (214, 208, 196)}}},   # dry season, browned
            {"tufts": (3, 4), "across": 0.35, "height": 0.5, "culms": {"count": 4, "height": 0.45}},
            {"tilt": 0.25, "culms": {"count": 5}},
        ]}),
    # ---- the high plateau ----
    # Kobresia pygmaea: the Tibetan plateau's closed sedge lawn, 1-4 cm high, yellow-green in summer, brown all winter; broken by frost, wind
    # and pikas into blocks, a turf slab on its black root mat standing on eaten-back soil; in wet hollows, Kobresia tibetica's hummocks
    "tibetan_sedge": ("as_ground_turf", "S", 6, {
        "form": "lawn", "wide": 1.6, "blade": 0.035, "colours": KOBRESIA, "flowers": PLATEAU_FLOWERS, "dung": (0, 2),
        "looks": [
            {},
            {"form": "eroded", "wide": 1.4, "slab": 0.16, "lift": 0.12, "pieces": (1, 2)},
            {"colours": KOBRESIA_WINTER, "brown": 0.5, "flowers": None, "dung": (1, 3)},                                       # winter: dormant brown
            {"form": "eroded", "wide": 1.8, "slab": 0.2, "lift": 0.25, "pieces": (2, 3), "colours": KOBRESIA_WINTER, "brown": 0.4, "flowers": None, "over": 0.6},
            {"form": "hummock", "wide": 1.4, "tussock": KOBRESIA_TUSSOCK, "hummocks": (2, 3), "blade": 0.06},
            {"form": "eroded", "wide": 1.0, "slab": 0.12, "lift": 0.05, "pieces": (1, 1), "flowers": [0.03, [(60, 90, 220), (250, 220, 60)], 0.006], "dung": (0, 1)},
        ]}),
    # the cushion plants of the Himalaya's and Tibet's screes above about 4,500 m: Arenaria's bright green moss-like domes starred white,
    # Thylacospermum's hard yellow-green ones, Androsace's grey woolly mats with pink flowers; Saussurea's woolly snowballs among them
    "cushion_plant": ("as_ground_cushion", "S", 6, {
        "wide": 0.6, "height": 0.16, "deep": 0.2, "lumps": (3, 5), "dense": 1.6, "mixed": 0.15, "runners": 8, "covers": [ARENARIA], "stones": (4, 8),
        "looks": [
            {},
            {"covers": [THYLACO], "wide": 0.9, "height": 0.25, "lumps": (4, 6), "stones": (3, 6)},
            {"covers": [ANDROSACE], "wide": 0.45, "height": 0.1, "lumps": (3, 4), "stones": (5, 9)},
            {"covers": None, "wide": 0.6, "snowballs": (2, 4), "snow_high": 0.25, "stones": (6, 10)},                     # Saussurea snowballs on bare scree
            {"covers": [THYLACO, THYLACO, DEAD_CUSHION], "wide": 1.0, "height": 0.22, "lumps": (5, 7), "stones": (2, 4), "snowballs": (0, 1)},   # old, part dead
            {"covers": [ARENARIA, ANDROSACE], "wide": 0.7, "height": 0.13, "lumps": (4, 6), "stones": (4, 7)},
        ]}),
    # Rheum nobile, the noble rhubarb of the Sikkim, Nepal and Bhutan Himalaya at 4,000-4,800 m: a glowing cream tower of hanging bracts over
    # a rosette of big glossy leaves, seen from far across the screes; a brown seed stalk after it has flowered
    "noble_rhubarb": ("as_ground_rhubarb", "S", 5, {
        "height": 1.4, "wide": 0.38, "leaf": 0.26, "tiers": 16, "flush": 0.15,
        "looks": [
            {},
            {"height": 1.8, "wide": 0.42, "tiers": 19},
            {"height": 1.0, "wide": 0.34, "tiers": 12, "flush": 0.0},
            {"height": 1.5, "flush": 0.6, "cream": (224, 206, 176)},                    # late summer, flushing pink-brown
            {"height": 1.3, "dead": True},                                              # the dead seed stalk
        ]}),
    # ---- roadside things ----
    # lungta, wind horses: strings of prayer flags in the five colours (blue, white, red, green, yellow) on every pass, bridge, chorten and
    # roof of Tibet, Ladakh, Nepal and Bhutan; and Bhutan's darchor, tall poles with one long upright banner each
    "prayer_flags": ("as_ground_flags", "M", 6, {
        "form": "line", "height": 4.0, "span": 6.0, "strings": 3, "sag": 0.6, "flag": 0.24, "fade": 0.3,
        "looks": [
            {},
            {"form": "fan", "height": 5.0, "strings": 7, "cairn": 1.2, "fade": 0.45},                                  # a pass: a pole in its cairn, strings down every way
            {"form": "darchor", "height": 7.0, "poles": 4, "span": 3.0},                                                # Bhutan: white banners
            {"form": "line", "height": 3.2, "span": 4.0, "strings": 2, "fade": 0.6, "torn": 0.45, "top": "juniper"},     # old and torn
            {"form": "fan", "height": 6.0, "strings": 9, "fade": 0.2},
            {"form": "darchor", "height": 6.0, "poles": 5, "span": 3.5, "banners": [(240, 240, 236), (240, 240, 236), (60, 110, 200), (230, 190, 40), (200, 50, 40)]},
        ]}),
    # a chorten (stupa) by the track in Ladakh, Tibet, Nepal and Bhutan, whitewashed over mud and stone; and the mani wall, a long low wall of
    # stones heaped with slates carved with the six syllables, a chorten at each end, passed on the left
    "chorten": ("as_ground_chorten", "M", 6, {
        "height": 3.6, "broad": 0.42, "wear": 0.3, "mud": 0.3, "spire": GOLD,
        "looks": [
            {},
            {"height": 3.0, "wear": 0.75, "mud": 0.6, "spire": (226, 214, 196), "wash": (236, 228, 214)},                        # Ladakh: weathered, mud showing
            {"height": 2.2, "flags": True, "spire": (236, 232, 222)},
            {"mani": True, "long": 9.0, "wall": 1.3, "thick": 1.3, "height": 3.0, "ends": (-1.0, 1.0), "spire": (230, 224, 210)},  # mani wall
            {"height": 4.2, "band": (150, 50, 36), "eyes": True},                                                                # Nepal: red band, eyes
            {"mani": True, "long": 7.0, "wall": 1.0, "thick": 1.1, "height": 2.0, "ends": (1.0,), "washed": False, "spire": (226, 220, 206), "wear": 0.6},
        ]}),
    # an ovoo: the Mongolian cairn at a pass, hilltop or spring, a stack of poles and branches in its top tied with blue khadag scarves
    "ovoo": ("as_ground_ovoo", "M", 6, {
        "height": 1.6, "base": 0.7, "stone": 0.2, "stuff": "granite", "look": {"lichen": 0.5}, "sticks": 9, "pole": 1.4, "khadag": 36, "draped": 8,
        "looks": [
            {},
            {"height": 2.4, "stone": 0.24, "sticks": 10, "khadag": 40, "draped": 10, "bottles": 3},
            {"height": 1.1, "base": 0.8, "stuff": "basalt", "look": {"lichen": 0.3}, "sticks": 4, "khadag": 14, "pole": 1.4},
            {"height": 1.8, "stuff": "sandstone", "look": {"red": 0.4}, "khadag": 30, "wind": 0.9},            # the Gobi
            {"height": 2.0, "stuff": "limestone", "look": {}, "sticks": 9, "scarves": [(60, 120, 210), (60, 120, 210), (230, 230, 226), (200, 50, 50), (50, 150, 80), (240, 200, 50)]},
            {"height": 1.3, "khadag": 12, "draped": 3, "scarves": [(110, 140, 190), (150, 170, 200), (200, 200, 196)], "sticks": 5},   # old, faded
        ]}),
    # a ger (Mongolia) or kiyiz üy (Kazakh yurt): a round felt house under white canvas beside the track, its painted door and stove pipe
    "yurt": ("as_ground_yurt", "M", 5, {
        "wide": 5.8, "wall": 1.5, "rise": 1.0, "pipe": 1.0, "door": (196, 90, 40), "dirt": 0.3,
        "looks": [
            {},
            {"wide": 6.6, "panel": True, "dish": True, "door": (200, 60, 40)},
            {"wide": 4.6, "wall": 1.4, "rise": 0.85, "dirt": 0.6, "cloth": (220, 214, 200), "door": (176, 110, 50)},
            {"wide": 6.2, "wall": 1.6, "rise": 1.6, "dome": True, "skirt": (130, 40, 36), "ropes": (0.3, 0.8), "door": (100, 60, 40), "panel_colour": (180, 50, 40)},   # Kazakh
            {"wide": 5.4, "panel": True, "skirt": (60, 90, 150), "door": (210, 110, 40)},
        ]}),
    # a roadside shrine: India's and Nepal's little whitewashed or saffron temples and vermilion-daubed stones, the spirit houses of Thailand
    # and Laos, and the Chinese earth god's shrine
    "roadside_shrine": ("as_ground_shrine", "S", 6, {
        "form": "hindu", "cell": 0.9, "plinth": 0.4, "walls": (246, 244, 236), "trim": SAFFRON, "tower": 1.3,
        "looks": [
            {},
            {"walls": (236, 140, 50), "trim": VERMILION, "tower_colour": (236, 140, 50), "flag": VERMILION, "wear": 0.5},
            {"form": "spirit", "post": 1.2, "house": 0.7, "tiers": 2},
            {"form": "tudi", "house": 0.9, "walls": (180, 50, 40), "tiles": (70, 90, 80), "wear": 0.5},
            {"form": "stone"},
            {"form": "spirit", "post": 1.1, "house": 0.65, "tiers": 3, "walls": (236, 220, 170), "roof": (60, 110, 60), "roof_trim": (170, 40, 36), "wear": 0.5, "garlands": 9},
        ]}),
    # ---- rice terraces ----
    # paddy terraces stepping up a hillside (Banaue and the Cordillera, Bali, Yuanyang, Sa Pa, the Himalayan foothills): banks grassed
    # over or dry-stone walled, each tread a level field of rice (1-1.2 m) in standing water, gold before the harvest, mirror-flooded at planting
    "rice_terraces": ("as_ground_terraces", "W", 6, {
        "steps": (4, 5), "wide": 16.0, "riser": 1.3, "batter": 0.3, "crop": "rice", "spacing": 0.25,
        "hill": {**jg.RICE_HILL, "height": 0.95, "blades": 40},
        "looks": [
            {},
            {"crop": "water", "hill": {**jg.RICE_HILL, "height": 0.3, "blades": 14, "foot": 0.02}, "spacing": 0.3},       # just planted, the water shining
            {"hill": {**jg.RICE_HILL, "colours": jg.RICE_GOLD, "dry": (196, 172, 104), "dry_share": 0.2, "height": 0.95, "blades": 40, "culms": jg.RICE_RIPE}},   # ripe
            {"wall": True, "riser": 1.6, "steps": (4, 4), "batter": 0.08, "wide": 16.0},                                     # Banaue: dry-stone walls
            {"crop": "stubble", "bank": [(90, 96, 50), (130, 132, 74), (176, 172, 110)], "soil": (120, 92, 66)},             # after the harvest
            {"riser": 0.9, "steps": (6, 7), "wide": 18.0, "bow": 2.0},
        ]}),
    # ---- farmland ----
    # Brassica juncea, Indian mustard (sarson): the yellow of the Punjab, Rajasthan and the Gangetic plain in January and February, taller and
    # airier than Europe's rape, its leaves fresh green, not blue
    "mustard": ("eu_ground_rape", "S", 6, {
        "plants": (20, 26), "across": 0.65, "deep": 0.3, "height": 1.5, "leaf": 0.2, "raceme": 0.3, "pods": 0.5, "pod_count": 10, "bloom": 1.0, "florets": 28, "head": 0.06,
        "floret": 0.012, "stem_leaves": 3, "leaves": MUSTARD_LEAF, "stalk": [(80, 110, 60), (140, 160, 100)],
        "flower": [(250, 222, 40), (255, 236, 80), (240, 204, 20)],
        "looks": [
            {},
            {"plants": (20, 24), "across": 0.75, "height": 1.7},
            {"pods": 0.8, "pod_count": 18, "bloom": 0.4, "raceme": 0.4},                                 # late, pods filling
            {"height": 1.0, "bloom": 0.8, "pods": 0.05, "pod_count": 1, "raceme": 0.12, "florets": 14},  # coming into flower
            {"bloom": 0.0, "pods": 1.0, "pod_count": 26, "raceme": 0.4, "pod": (150, 130, 80), "pod_long": 0.045, "stem_leaves": 0, "stalk": [(120, 104, 64), (180, 160, 106)],
             "leaves": [(96, 86, 50), (146, 132, 84), (196, 182, 126)], "leaf": 0.0},                     # ripe, March
            {"plants": (12, 15), "height": 1.8, "florets": 16},
        ]}),
}

PAINTERS = {
    "as_ground_turf": {"grow": turf, "sway": 0.005, "lies": True},           # a slab of turf lies on its slope
    "as_ground_cushion": {"grow": cushion, "sway": 0.002, "lies": False},
    "as_ground_rhubarb": {"grow": rhubarb, "sway": 0.01, "lies": False},
    "as_ground_terraces": {"grow": terraces, "sway": 0.0, "lies": False},
    "as_ground_flags": {"grow": flags, "sway": 0.0, "lies": False},
    "as_ground_chorten": {"grow": chorten, "sway": 0.0, "lies": False},
    "as_ground_ovoo": {"grow": ovoo, "sway": 0.0, "lies": False},
    "as_ground_yurt": {"grow": yurt, "sway": 0.0, "lies": False},
    "as_ground_shrine": {"grow": shrine, "sway": 0.0, "lies": False},
}
