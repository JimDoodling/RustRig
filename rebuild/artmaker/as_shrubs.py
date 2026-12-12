"""Asia's shrubs, small palms and big herbs (as_shrubs): the leafless calligonum of the sand seas and the
ephedra, camelthorn (alhagi), pea shrub (caragana) and nitraria of the Gobi and the Kazakh and Turkmen plains;
the tugai's pink tamarisk and its sand cones; the dwarf rhododendrons and tree-line junipers of the Himalaya,
Tibet and the Pamir-Alai; the Sodom apple (calotropis) of the Thar and Arabia; coffee, cardamom and wild ginger
of the monsoon hills; and the palms Asia does not share with the other packs: areca, Arenga sugar palm,
palmyra, the windmill palm, nipa and rattan.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). As in na_ground.py, a kind's `looks` are one set of changes to its settings for each
picture, taken in turn by the picture's number; the palms (made with na_broadleaf.each) have one palm of
their own for each picture instead. So pictures differ in size, age and season (caragana yellow in May and
bare thorns in winter, tamarisk pink in summer, calligonum red with fruit in spring).

Painters reused: na_ground's "shrub" (wood.py's shrubs with blooms: calligonum, whose "leaves" are its drooping
green switches; ephedra, likewise with its upright jointed stems; alhagi, caragana, rhododendron_scrub,
calotropis, coffee), na_conifers' "juniper_conifer" with plants.gum as eu_shrubs' dwarf_juniper uses it
(juniper_scrub), sa_palms' "sa_palm_palm" (areca, sugar palm, nipa: single stems or clumps, crownshaft, fruit
bunches) and na_broadleaf's "broadleaf_palm" (palmyra with its swollen trunk and nuts, windmill palm with its
fibre "boots" all the way up). eu_shrubs' wands painter is wired into as_shrub_nebkha but no kind uses it now.
Three painters are this module's own:
  as_shrub_nebkha  na_ground's shrub (or eu_shrubs' wands) standing on the sand hill it has caught, each bush
                   set on the slope where it stands, feet buried: a lopsided mound, sunny face pale and shaded
                   face dark, wind ripples, stones and the ends of buried stems (nitraria, tamarisk cones).
                   With no mound it is the plain shrub.
  as_shrub_ginger  a clump of leafy shoots, each with two rows of long arching lance leaves in its own plane
                   (broadside or end on), dead brown leaves low down, and flower heads at the tips (Alpinia,
                   Hedychium) or at the foot (Zingiber cones, cardamom panicles). No existing painter makes
                   these fans of big leaves on false stems: sasa's are small, the banana's are paddles.
  as_shrub_rattan  a thicket of spiny canes arching over, feather fronds (na_broadleaf's _feather) all along
                   them, long hooked whips trailing from the frond ends and a pale spear at each tip. sa_palm_palm
                   puts a crown only at the top of a stem, which reads as an acai clump, not as rattan.

Sizes are real, in metres, wild-grown. From the reviewed research (muse-bridge/reviewed/2026-12-10-asia-plants-
side-on-v2.csv and .md with the critics' notes): Caragana microphylla 1-3 m tall and about 3 m across (Flora
of China to 2(-3) m, Bean 1.8-3 m; pictures 1.1-2.6 m, the bushes scattered, never a closed scrub); Tamarix
ramosissima 1-3 m (pictures 2-4 m: T. hispida and old tugai clumps reach 4-5 m); Juniperus pseudosabina 1-10 m,
drawn 3-6 m at the line and mats under 1 m on exposed ridges (pictures 1-3.6 m: the taller junipers are the
trees painter's). Not in the research, so my own judgement from floras and photographs: calligonum 1-3 m
(C. mongolicum about 1-1.5 m, C. comosum and phog to 3 m; pictures 1.2-2.6 m), ephedra 0.3-1 m (E. przewalskii
to 2 m; pictures 0.35-1.2 m), alhagi 0.4-1 m, nitraria 0.5-1.5 m on nebkhas 0.6-2.5 m high and 3-8 m long
(Gobi and Hexi corridor photographs; the mound sizes are estimates), tamarisk cones drawn 1.2-2.5 m (the
Taklamakan's reach 5-10 m and more: too big for one picture), the dwarf rhododendrons 0.25-0.7 m (R. anthopogon,
R. setosum, R. nivale) and R. campanulatum krummholz 2.4 m, Calotropis procera 1.6-4 m (to 6), leaves 15-30 cm;
unpruned coffee 3-6 m (robusta to 8-10 m); cardamom 2-4 m with leaves 0.6-0.9 m, Alpinia to 3.5 m, Zingiber and
Hedychium 1.5-2 m; areca trunk 10-20 m, 15-20 cm through, crownshaft about 1 m, fronds about 2 m; Arenga trunk
6-15 m, 0.4-0.5 m through, fronds 6-8 m; palmyra 7-25 m (to 30), trunk 0.6-0.9 m, fans 2.5-3 m on 1 m stalks;
Trachycarpus 4-12 m, fans about 1-1.5 m; nipa fronds 5-8 m from no trunk; rattan thickets 4-8 m. Leaf, frond
and stem counts and every colour (dark, middle, sunlit) are judged from photographs of the wild plants.

Checked against what Asia already borrows, and merged or dropped:
  sodom_apple is Calotropis procera's own common name: one kind, calotropis.
  camelthorn: Africa's camel_thorn is Vachellia erioloba, a tree; Alhagi is painted here as "alhagi".
  tamarisk: Africa's tamarisk is a weeping wadi tree; the tugai's pink shrub and its sand cone are
     "tamarisk_shrub" here.
  sagebrush_asia dropped: Europe's wormwood (silver Artemisia, 0.6-1.2 m, with a low wide look and a winter
     one) and North America's big_sagebrush already give the Gobi's and the Kazakh steppe's Artemisia
     side-on; a third grey sagebrush would look the same.
  juniper_scrub is kept apart from Europe's dwarf_juniper (blue prostrate mat and lowland column): these are
     near-black, lumpy, wind-leaning, much dead wood.
  rhododendron_scrub is kept apart from Europe's alpenrose (crimson, 1 m) and North America's rhododendron
     (big-leaved, pink, 3 m): knee-high carpets in cream, magenta and purple, and one R. campanulatum
     krummholz look in lilac.
  fan_palm_asia: Livistona is Australia's fan_palm as it stands; the windmill palm (Trachycarpus) is the
     Asian fan palm it lacks.
  sugar_palm: Arenga is "sugar_palm" and Borassus is "palmyra_palm"; side-on they are a ragged feather crown
     and a dense ball of fans, nothing alike.
  cardamom and the gingers are one kind, wild_ginger; lantana (Australia's), sea_buckthorn (Europe's),
     umbrella_thorn (Africa's, for the Arabian acacia), bamboo, pandanus (screw pine), tree_fern, banana and
     tea_rows are borrowed and not painted again; ghaf, saxaul and the grasses are the other Asian painters'."""
import numpy as np

import eu_shrubs as eus
import na_broadleaf as na
import na_ground as ng
import plants
from paint import Plant
from wood import SUN

_tones, _far, _look = ng._tones, ng._far, ng._look


# ---- the as_shrub_nebkha painter ----

def _lifted(plant: Plant, dy: float) -> Plant:
    """The same shapes raised `dy` metres."""
    out = Plant()
    for z, points, colour in plant._polygons:
        out.polygon(z, points + np.array([0.0, dy]), colour)
    for z, points, wide, colour in plant._lines:
        out.line(z, points + np.array([0.0, dy]), wide, colour)
    return out


def _mound(plant: Plant, rng, m: dict) -> float:
    """A nebkha: the sand a desert shrub has caught round its foot, a low lopsided hill longer on its lee
    (right) side, its sunny face pale and its shaded face darker, with wind ripples, a few stones and the
    grey ends of buried stems poking out. Gives back its outline (xs, heights)."""
    high, wide = m["height"] * rng.uniform(0.85, 1.1), m["wide"] * rng.uniform(0.9, 1.1)
    sand = m.get("colours", SAND)
    left, right = wide * rng.uniform(0.4, 0.46), wide * rng.uniform(0.54, 0.6)
    lumps = rng.uniform(0.0, 6.3, 3)
    xs = np.linspace(-left, right, 61)
    u = np.where(xs < 0, xs / left, xs / right)
    ys = high * np.clip(1.0 - np.abs(u) ** 1.7, 0.0, 1.0) ** 0.75 * (1.0 + 0.07 * np.sin(u * 7.0 + lumps[0]) + 0.04 * np.sin(u * 17.0 + lumps[1]))
    ys[0] = ys[-1] = 0.0
    smooth = high * np.clip(1.0 - np.abs(u) ** 1.7, 0.0, 1.0) ** 0.75 * (1.0 + 0.07 * np.sin(u * 7.0 + lumps[0]))
    slope = np.gradient(smooth, xs)
    z = m.get("z", 0.05)
    for n in range(len(xs) - 1):
        normal = np.array([-slope[n], 1.0]) / np.hypot(slope[n], 1.0)
        lit = float(np.clip(0.5 + 0.55 * (normal @ SUN[:2]) - 0.15 * (1.0 - ys[n] / high), 0.0, 1.0))
        a, b = xs[n] - 0.003, xs[n + 1] + 0.003
        # in three bands, the foot in the shade of the hill and the bushes, the crest in the sun
        for band, (lo, hi) in enumerate(((0.0, 0.35), (0.35, 0.7), (0.7, 1.0))):
            shade = (-0.16, -0.05, 0.04)[band]
            plant.polygon(z + 1e-5 * band, [(a, -0.02 if band == 0 else ys[n] * lo), (a, ys[n] * hi), (b, ys[n + 1] * hi), (b, -0.02 if band == 0 else ys[n + 1] * lo)],
                          _tones(sand, float(np.clip(lit + shade + rng.normal(0.0, 0.03), 0.0, 1.0))))
    # (Jim's F2 of 2026-12-11 4:39 PM, "the mound under this plant needs better texture": a flat fill with a few
    # lines read as a cut-out. Sand has grain, ripples that follow the slope, blown patches and litter from the bush)
    for k in range(int(260 * wide * high) + 60):   # the grain: pale and dark grains, coarser low down
        x = rng.uniform(-left, right) * 0.98
        top = float(np.interp(x, xs, ys))
        y = top * (1.0 - rng.uniform() ** 1.6)
        size = rng.uniform(0.006, 0.016) * (1.4 if y < top * 0.3 else 1.0) * max(high, 0.5)
        plant.disc(z + 1.5e-4 + 1e-7 * k, (x, y), size, _tones(sand, float(np.clip(rng.uniform(0.05, 1.0), 0.0, 1.0))), sides=5, squash=rng.uniform(0.5, 0.9), turn=rng.uniform(0.0, 3.1))
    # wind ripples: thin curved lines along the slopes, lit edge over shaded trough
    for k in range(int(m.get("ripples", 16))):
        x0 = rng.uniform(-left * 0.9, right * 0.9)
        span = wide * rng.uniform(0.05, 0.14)
        px = np.linspace(x0, x0 + span, 7)
        share = rng.uniform(0.2, 0.85)
        py = np.interp(px, xs, ys) * share + np.sin(np.linspace(0.0, np.pi, 7)) * high * rng.uniform(-0.03, 0.03)
        plant.line(z + 2e-4 + 1e-6 * k, np.stack([px, py], axis=1), high * 0.011, _tones(sand, 0.22))
        plant.line(z + 2.05e-4 + 1e-6 * k, np.stack([px, py + high * 0.012], axis=1), high * 0.007, _tones(sand, 0.95))
    for k in range(int(40 * wide)):   # fallen leaves and twigs from the bushes, most near the crest
        x = rng.uniform(-left, right) * 0.7
        top = float(np.interp(x, xs, ys))
        y = top * rng.uniform(0.55, 0.99)
        if rng.uniform() < 0.3:
            way = rng.uniform(0.0, 3.1)
            long = rng.uniform(0.05, 0.16)
            plant.line(z + 2.5e-4 + 1e-6 * k, [(x - np.cos(way) * long, y - np.sin(way) * long * 0.3), (x + np.cos(way) * long, y + np.sin(way) * long * 0.3)],
                       rng.uniform(0.006, 0.012), _tones(DEAD_WOOD, rng.uniform(0.2, 0.7)))
        else:
            plant.disc(z + 2.5e-4 + 1e-6 * k, (x, y), rng.uniform(0.012, 0.025), _tones(DEAD_WOOD, rng.uniform(0.1, 0.6)), sides=6, squash=0.35, turn=rng.normal(0.0, 0.3))
    for k in range(int(m.get("stones", 8))):
        x = rng.uniform(-left, right) * 0.95
        y = np.interp(x, xs, ys) * rng.uniform(0.0, 0.9)
        r = rng.uniform(0.012, 0.035)
        plant.disc(z + 3e-4 + 1e-6 * k, (x, y + r * 0.3), r, _tones(m.get("stone", STONE), rng.uniform(0.2, 0.8)), sides=7, squash=0.7)
    for k in range(int(m.get("dead", 6))):   # old stems the sand has buried, only their ends showing
        x = rng.uniform(-left, right) * 0.8
        y = np.interp(x, xs, ys) * 0.97
        way = np.sign(x) * rng.uniform(0.3, 1.1)
        long = rng.uniform(0.1, 0.35) * high
        end = np.array([x + np.sin(way) * long, y + np.cos(way) * long])
        mid = (np.array([x, y]) + end) * 0.5 + rng.normal(0.0, 0.03, 2)
        plant.line(z + 4e-4 + 1e-6 * k, [(x, y - 0.02), mid, end], rng.uniform(0.012, 0.025), _tones(DEAD_WOOD, rng.uniform(0.3, 0.9)))
    return xs, ys


GROWERS = {"shrub": ng.shrub, "eu_shrub_wands": eus.wands}


def _bushes_on(rng, s: dict, ground) -> Plant:
    """na_ground's shrub, each bush stood on the ground at its own place: `ground(x)` the height there."""
    plant = Plant()
    fewest, most = s.get("bushes", (1, 1))
    count = int(rng.integers(fewest, most + 1))
    across, deep = s.get("across", 0.0), s.get("deep", 0.0)
    xs = (np.arange(count) + rng.uniform(0.2, 0.8, count)) / count * 2.0 - 1.0 if count > 1 else np.zeros(1)
    for x in xs:
        told = dict(s["bush"])
        told["height"] = told["height"] * (1.0 - s.get("ends", 0.3) * abs(x) ** 2) * rng.uniform(1.0 - s.get("vary", 0.2), 1.0)
        one = Plant()
        grown = ng._woody(one, rng, plants.bush(**told), (x * across, rng.uniform(-deep, deep)))
        for bloom in s.get("blooms", []):
            ng._blooms(one, rng, bloom, grown)
        one = _lifted(one, ground(x * across))
        plant._polygons += one._polygons
        plant._lines += one._lines
        plant.low, plant.high = np.minimum(plant.low, one.low), np.maximum(plant.high, one.high)
    return plant


def nebkha(rng: np.random.Generator, spec: dict) -> Plant:
    """A desert shrub on its own sand hill (nitraria, tamarisk), or without one. `plant`: the painter that
    grows the shrub ("shrub" or "eu_shrub_wands") with the rest of the settings; `mound` [height, wide,
    colours ...] the hill under it, or None. Each bush stands where it is on the hill with its feet buried
    `bury` metres in the sand (a wands shrub stands on the crest)."""
    s = _look(spec)
    inner = {k: v for k, v in s.items() if k not in ("looks", "mound", "plant")}
    m = s.get("mound")
    if not m:
        return GROWERS[s["plant"]](rng, inner)
    hill = Plant()
    xs, ys = _mound(hill, rng, m)
    bury = m.get("bury", 0.15)
    ground = lambda x: max(float(np.interp(x, xs, ys)) - bury, 0.0)
    if s["plant"] == "shrub":
        plant = _bushes_on(rng, inner, ground)
    else:
        plant = _lifted(GROWERS[s["plant"]](rng, inner), ground(0.0))
    plant._polygons += hill._polygons
    plant._lines += hill._lines
    plant.low, plant.high = np.minimum(plant.low, hill.low), np.maximum(plant.high, hill.high)
    return plant


def _pair(colours, share: float) -> np.ndarray:
    """A colour `share` of the way from the first of two to the second."""
    a, b = (np.array(c, np.float64) for c in colours)
    return a + (b - a) * share


def _plain(**settings) -> dict:
    return settings


# ---- the as_shrub_ginger painter ----

def ginger(rng: np.random.Generator, spec: dict) -> Plant:
    """Cardamom, wild ginger, Alpinia and Hedychium: a clump of `stems` [fewest, most] leafy shoots (false
    stems of rolled leaf bases, `stem` colours) from a creeping rhizome along `across` metres, leaning out a
    little from the clump's middle by `splay`; each carries two rows of long lance leaves (`leaf` long,
    `wide`, `colours`) from `from` of its height to the top, alternate, held out `out` radians from the stem
    and drooping `droop` more by their tips. Each shoot's two rows lie in a plane of their own, so some are
    seen broadside, a fan of leaves, and some end on, leaves foreshortened toward the eye. The lowest leaves
    die brown (`dead` share). `heads` [kind, share of shoots, colours, size]: "tip" an upright raceme at the
    top of a shoot (Alpinia, Hedychium); "foot" cone heads on short stalks at the ground (wild ginger) or the
    sprawling flower panicles of cardamom."""
    s = _look(spec)
    plant = Plant()
    count = int(rng.integers(s["stems"][0], s["stems"][1] + 1))
    across, deep = s.get("across", 1.0), s.get("deep", 0.6)
    colours = s["colours"]
    sun_side = -1.0 if SUN[0] < 0 else 1.0
    shoots = []
    for n in range(count):
        x = rng.normal(0.0, across * 0.4)
        z = rng.uniform(-1.0, 1.0) * deep
        shoots.append((z, x))
    shoots.sort()
    heads = s.get("heads")
    for n, (z, x) in enumerate(shoots):
        here = float(np.clip(0.78 + 0.22 * z / max(deep, 1e-6), 0.5, 1.0))
        high = s["height"] * rng.uniform(0.5, 1.06)
        lean = np.clip(x / max(across, 1e-6), -1.0, 1.0) * s.get("splay", 0.25) + rng.normal(0.0, 0.06)
        stem = [np.array(c, np.float64) * here for c in s["stem"]]
        spine, angle = ng._ribbon(plant, z, (x, -0.02), lean, high, rng.normal(0.0, 0.08), s.get("thick", 0.025), stem[0], stem[1], pieces=8, outline="stem")
        t_spine = np.linspace(0.0, 1.0, len(spine))
        plane = rng.uniform(0.0, np.pi)
        broad = abs(np.cos(plane))           # 1: its rows of leaves lie across the eye; 0: end on
        leaves = int(s.get("leaves", 14) * (0.6 + 0.4 * high / s["height"]))
        start = s.get("from", 0.3)
        for k in range(leaves):
            t = start + (1.0 - start) * (k + rng.uniform(0.0, 0.6)) / leaves
            at = np.array([np.interp(t, t_spine, spine[:, 0]), np.interp(t, t_spine, spine[:, 1])])
            a = float(np.interp(t, t_spine, angle))
            side = 1.0 if k % 2 else -1.0
            out = s.get("out", 0.9) * rng.uniform(0.75, 1.2) * (0.5 + 0.5 * broad) * (1.0 - 0.4 * t ** 3)
            long = s["leaf"] * rng.uniform(0.8, 1.1) * (0.55 + 0.45 * np.sin(np.pi * min(0.15 + t, 1.0))) * (0.75 + 0.25 * broad)
            wide = s["wide"] * rng.uniform(0.85, 1.1) * (0.7 + 0.3 * broad)
            droop = side * s.get("droop", 0.9) * rng.uniform(0.6, 1.3) * (0.4 + 0.6 * broad)
            toward = side * np.cos(plane) * (1.0 if k % 4 < 2 else -1.0)
            lit = float(np.clip(0.42 + 0.25 * (side == sun_side) + 0.2 * t + rng.normal(0.0, 0.1), 0.0, 1.0)) * here
            dead = t < start + s.get("dead", 0.12)
            tones = s.get("dead_colours", DEAD_LEAF) if dead and rng.uniform() < 0.7 else colours
            zl = z + 0.02 * toward + 1e-4 * k
            ng._ribbon(plant, zl, at, a + side * out, long, droop * (1.4 if dead else 1.0), wide, _tones(tones, lit * 0.55), _tones(tones, 0.3 + lit * 0.7), pieces=7,
                       outline="lance", rib=_tones(tones, 0.2 + lit * 0.5))
        if heads and rng.uniform() < heads[1]:
            kind, _, hc, size = heads
            if kind == "tip":
                top = spine[-1]
                way = ng._way(float(angle[-1]) + rng.normal(0.0, 0.2))
                for k in range(14):
                    u = k / 13
                    plant.disc(z + 0.03 + 1e-5 * k, top + way * size * 1.6 * u + rng.normal(0.0, size * 0.12, 2), size * 0.3 * (1.0 - 0.5 * u),
                               _pair(hc, rng.uniform(0.0, 1.0)) * here, sides=6, squash=0.8, turn=rng.uniform(0.0, 3.0))
            else:
                foot = np.array([x + rng.normal(0.0, 0.15), 0.0])
                way = rng.choice([-1.0, 1.0]) * rng.uniform(0.6, 1.4)
                end = foot + np.array([np.sin(way), abs(np.cos(way))]) * size * 3.0
                plant.line(z + 0.05, [foot, end], size * 0.12, _tones(s["stem"], 0.4))
                for k in range(7):
                    u = 0.5 + 0.5 * k / 6
                    plant.disc(z + 0.05 + 1e-5 * k, foot + (end - foot) * u + rng.normal(0.0, size * 0.15, 2), size * rng.uniform(0.25, 0.4), _pair(hc, rng.uniform(0.0, 1.0)) * here, sides=7)
    return plant



# ---- the as_shrub_rattan painter ----

def rattan(rng: np.random.Generator, spec: dict) -> Plant:
    """A rattan thicket (Calamus, Daemonorops): `canes` [fewest, most] spiny sheathed stems from clumps along
    `across` metres, rising and arching over every way under their own weight (`arch` radians by the tip),
    since out of the forest they have nothing to climb; along each, from `from` of its length, feathery
    fronds (na_broadleaf's _feather, settings `crown`) leave alternately, `fronds` to a cane; the end of a
    frond runs on as a long thin whip (cirrus) armed with hooks, `whips` [share of fronds, length]; a pale
    unopened spear stands at a cane's tip."""
    s = _look(spec)
    plant = Plant()
    count = int(rng.integers(s["canes"][0], s["canes"][1] + 1))
    across, deep = s["across"], s.get("deep", 1.0)
    crown = s["crown"]
    whips = s.get("whips", [0.4, 1.2])
    feet = []
    for n in range(count):
        x = rng.normal(0.0, across * 0.35)
        feet.append((rng.uniform(-1.0, 1.0) * deep, x))
    feet.sort()
    for n, (z, x) in enumerate(feet):
        here = float(np.clip(0.8 + 0.2 * z / max(deep, 1e-6), 0.55, 1.0))
        tall = s["height"] * rng.uniform(0.45, 1.1)
        out = np.clip(x / max(across, 1e-6), -1.0, 1.0)
        side = 1.0 if rng.normal(out, 0.6) > 0.0 else -1.0
        lean = out * s.get("splay", 0.4) + rng.normal(0.0, 0.1)
        bend = side * s.get("arch", 1.6) * rng.uniform(0.5, 1.2)
        cane = [np.array(c, np.float64) * here for c in s["cane"]]
        spine, angle = ng._ribbon(plant, z, (x, -0.02), lean, tall, bend, s.get("thick", 0.05), cane[0], cane[1], pieces=14, outline="stem", power=1.4)
        t_spine = np.linspace(0.0, 1.0, len(spine))
        fronds = max(int(s.get("fronds", 9) * tall / s["height"]), 3)
        start = s.get("from", 0.3)
        for k in range(fronds):
            t = start + (1.0 - start) * (k + rng.uniform(0.0, 0.5)) / fronds
            at = np.array([np.interp(t, t_spine, spine[:, 0]), np.interp(t, t_spine, spine[:, 1])])
            a = float(np.interp(t, t_spine, angle))
            way = 1.0 if k % 2 else -1.0
            flean = a + way * rng.uniform(0.5, 1.1)
            long = crown["long"] * rng.uniform(0.7, 1.1) * (0.6 + 0.4 * t)
            seen = rng.uniform(0.45, 1.0)
            droop = crown.get("droop", 0.8) * rng.uniform(0.6, 1.3)
            lit = float(np.clip(0.45 + 0.2 * (way * np.sign(-SUN[0]) * -1.0 < 0) + 0.15 * t + rng.normal(0.0, 0.1), 0.0, 1.0)) * here
            zf = z + 0.01 * way + 1e-3 * k
            na._feather(plant, rng, zf, at, flean, long, seen, crown, lit, droop, crown["colours"])
            if rng.uniform() < whips[0]:
                fsign = np.sign(flean) if flean != 0.0 else 1.0
                tip_way = flean + droop * fsign * 0.75
                tip = at + ng._way(tip_way) * long * seen
                w = np.linspace(0.0, 1.0, 6)
                ang = tip_way + fsign * 0.5 * w + rng.normal(0.0, 0.05, 6).cumsum()
                pts = tip + np.cumsum(np.stack([np.sin(ang), np.cos(ang)], axis=1) * whips[1] * rng.uniform(0.6, 1.2) / 6, axis=0)
                plant.line(zf + 1e-4, np.concatenate([[tip], pts]), 0.012, _tones(s["cane"], 0.55) * here)
        spear = ng._way(float(angle[-1]) * 0.6) * s.get("spear", 0.8) * rng.uniform(0.6, 1.1)
        plant.line(z + 2e-3, [spine[-1], spine[-1] + spear], s.get("thick", 0.05) * 0.8, _tones(s["cane"], 0.85) * here)
    return plant


PAINTERS = {
    "as_shrub_nebkha": {"grow": nebkha, "sway": 0.02, "lies": False},
    "as_shrub_ginger": {"grow": ginger, "sway": 0.05, "lies": False},
    "as_shrub_rattan": {"grow": rattan, "sway": 0.04, "lies": False},
}


# ---- colours: dark, middle, sunlit ----
SAND = [(118, 98, 72), (172, 150, 114), (214, 196, 158)]        # the grey-buff sand of the Gobi and Taklamakan
SAND_RED = [(130, 90, 60), (186, 140, 98), (224, 186, 142)]     # the Thar's and Arabia's
STONE = [(60, 54, 48), (110, 100, 88), (160, 150, 134)]
DEAD_WOOD = [(70, 62, 54), (128, 118, 104), (186, 178, 164)]
DEAD_LEAF = [(70, 50, 30), (130, 100, 62), (184, 158, 112)]

CALLIGONUM = [(52, 70, 44), (112, 134, 88), (184, 198, 146)]     # pale grey-green switches
CALLIGONUM_WOOD = {"colours": [(86, 78, 66), (150, 140, 122), (210, 202, 186)]}   # whitish-grey, cracked old stems
CALLIGONUM_DRY = [(74, 72, 52), (132, 130, 98), (190, 188, 152)]
CALLIGONUM_FRUIT = (196, 70, 64)                                 # the bristly fruits, red to pink and cream
EPHEDRA = [(30, 56, 30), (70, 112, 56), (142, 172, 100)]
EPHEDRA_GREY = [(54, 64, 46), (108, 120, 86), (170, 178, 136)]
EPHEDRA_BARK = [(70, 60, 50), (120, 106, 88), (170, 156, 134)]
ALHAGI = [(30, 54, 30), (68, 108, 56), (138, 170, 104)]
ALHAGI_DRY = [(70, 66, 40), (128, 120, 78), (186, 176, 124)]
ALHAGI_WOOD = {"colours": [(50, 66, 40), (92, 112, 66), (140, 158, 106)]}    # the young spiny shoots are green
CARAGANA = [(46, 62, 44), (98, 120, 86), (164, 180, 140)]
CARAGANA_WOOD = {"colours": [(66, 56, 42), (118, 104, 82), (170, 158, 132)]}
CARAGANA_BARE = {"colours": [(78, 68, 54), (136, 124, 102), (194, 184, 160)]}
NITRARIA = [(56, 72, 58), (118, 138, 112), (186, 200, 172)]      # fleshy grey-green leaves
NITRARIA_WOOD = {"colours": [(84, 76, 66), (146, 136, 120), (204, 196, 180)]}
NITRARIA_BERRY = [(150, 24, 30), (230, 90, 90)]

# the Himalaya
RHODO_DWARF = [(20, 32, 20), (52, 70, 40), (112, 126, 78)]       # small dark leaves, rusty-scaled beneath
RHODO_DWARF_WOOD = {"colours": [(50, 38, 32), (96, 76, 62), (146, 124, 104)]}
RHODO_CAMPAN = [(16, 34, 20), (44, 74, 42), (104, 136, 80)]
RHODO_CAMPAN_WOOD = {"colours": [(58, 46, 40), (110, 92, 78), (160, 142, 122)]}
JUNIPER_BLACK = [(12, 22, 18), (32, 52, 38), (80, 104, 78)]      # the near-black green of the Himalayan and Pamir junipers
JUNIPER_RECURVA = [(36, 50, 44), (80, 102, 90), (148, 164, 146)]  # drooping, grey-green
JUNIPER_SCRUB_WOOD = {"colours": [(58, 40, 32), (110, 82, 66), (162, 134, 112)], "marks": ("streak", [(50, 36, 30), (140, 116, 96)], 0.6)}
# the hot lowlands
CALOTROPIS = [(40, 62, 46), (88, 118, 88), (142, 168, 130)]    # big waxy grey-green leaves
CALOTROPIS_WOOD = {"colours": [(98, 88, 74), (162, 150, 128), (212, 204, 184)]}   # pale corky stems
CALOTROPIS_FLOWER = [(150, 90, 150), (110, 50, 120), (240, 228, 236)]
CALOTROPIS_FRUIT = [(70, 110, 60), (170, 196, 140)]
COFFEE = [(10, 30, 16), (30, 70, 34), (96, 144, 76)]             # glossy dark green
COFFEE_WOOD = {"colours": [(66, 60, 50), (120, 112, 96), (170, 162, 144)]}
CARDAMOM = [(14, 40, 18), (40, 88, 38), (110, 160, 74)]
CARDAMOM_STEM = [(40, 70, 34), (96, 128, 64), (150, 176, 104)]
ALPINIA = [(16, 44, 22), (46, 96, 46), (120, 172, 90)]
# palms
ARECA_TRUNK = [(80, 84, 74), (140, 144, 130), (196, 198, 184)]     # slim, grey, closely ringed
ARECA_SHAFT = [(50, 90, 40), (100, 146, 66), (160, 194, 110)]     # the bright green crownshaft
ARECA = [(20, 50, 22), (56, 106, 42), (130, 176, 80)]
ARECA_NUTS = [(110, 50, 10), (210, 120, 30), (244, 176, 70)]
ARENGA_FIBRE = [(14, 12, 12), (40, 36, 32), (78, 72, 62)]         # the black horsehair fibre and old leaf bases
ARENGA = [(14, 34, 18), (40, 76, 38), (110, 140, 90)]            # dark above, silvery beneath
ARENGA_FRUIT = [(40, 50, 24), (94, 110, 50), (150, 160, 90)]
PALMYRA_TRUNK = [(30, 28, 26), (70, 66, 60), (120, 114, 104)]     # dark grey-black, rough
PALMYRA_BOOT = [(46, 40, 32), (96, 86, 70), (146, 134, 112)]
PALMYRA = [(34, 56, 44), (84, 116, 92), (150, 178, 150)]          # stiff glaucous fans
PALMYRA_NUTS = [(14, 12, 12), (40, 34, 30), (90, 80, 66)]
TRACHY_FIBRE = [(40, 28, 20), (84, 62, 44), (132, 106, 80)]       # the brown hessian of old leaf sheaths
TRACHY = [(16, 40, 22), (44, 84, 44), (110, 148, 88)]
NIPA = [(22, 48, 24), (60, 100, 44), (136, 168, 92)]
RATTAN = [(18, 46, 22), (52, 96, 42), (128, 166, 84)]
RATTAN_CANE = [(60, 66, 40), (112, 118, 74), (170, 170, 120)]   # the spiny leaf sheaths, olive and fawn
NIPA_BASE = [(60, 56, 40), (110, 104, 74), (160, 152, 112)]
TAMARIX = [(44, 62, 52), (98, 122, 102), (168, 186, 160)]
TAMARIX_WOOD = {"colours": [(70, 36, 30), (128, 70, 56), (176, 116, 96)]}
TAMARIX_PLUMES = {"kind": "catkin", "share": 0.9, "size": 0.09, "thick": 0.4, "most": 5, "colours": [(206, 120, 156), (234, 168, 198)]}
TAMARIX_HAZE = {"kind": "berry", "share": 0.8, "size": 0.035, "where": "twigs", "leafy": 5.0, "above": 0.35, "most": 5, "colours": [(220, 144, 178), (244, 196, 218)]}


KINDS = {
    # ---- the sand deserts ----
    # Calligonum (C. mongolicum, C. comosum, phog C. polygonoides): a few gnarled whitish woody stems, and from
    # them sheaves of thin leafless green-grey jointed switches, arching and drooping at their ends; in spring
    # the bush is hazed red and pink with bristly fruits
    "calligonum": ("shrub", "M", 5, {
        "bushes": (1, 2), "across": 0.5, "deep": 0.3, "ends": 0.2, "vary": 0.25,
        "bush": {"height": 1.8, "wide": 0.75, "leaves": CALLIGONUM, "wood": CALLIGONUM_WOOD, "stems": 6, "count": 7000, "leaf_long": 0.16, "shape": "needle", "habit": "hang", "outline": "round",
                 "leaf": {"wide": 0.0035, "spread": 0.05, "odd": [(0.05, (150, 140, 100), "any")]}, "girth": 0.06, "pipe": 2.0, "splay": 0.9, "gnarl": 0.6, "wave": 0.15, "lean": 0.2, "dense": 0.7,
                 "dead": 0.45, "twig": 0.004, "leafy": 5.0, "up": 0.15, "step": 0.025, "crown": {"from": 0.9, "clumps": 9, "clump": 0.16, "shell": 0.85, "points": 900}},
        "looks": [
            {},
            {"blooms": [{"kind": "berry", "share": 0.6, "size": 0.022, "where": "twigs", "leafy": 6.0, "most": 4, "colours": [CALLIGONUM_FRUIT, (240, 150, 140)]}]},
            {"bush": {"height": 1.2, "wide": 0.9, "count": 5000}},
            {"bushes": (2, 3), "across": 0.8, "bush": {"height": 2.6, "count": 12000}, "blooms": [{"kind": "berry", "share": 0.4, "size": 0.022, "where": "twigs", "leafy": 6.0, "most": 3, "colours": [(226, 200, 150), (246, 230, 196)]}]},
            {"bush": {"height": 1.5, "count": 2500, "leaves": CALLIGONUM_DRY, "dead": 0.7}},     # the long dry: most switches shed
        ]}),
    # Ephedra (E. przewalskii of the Gobi, E. intermedia, E. sinica): a rigid broom of green, jointed, leafless
    # stems crowded upright from a gnarled woody base; small red berry-like cones in late summer
    "ephedra": ("shrub", "S", 5, {
        "bushes": (2, 3), "across": 0.25, "deep": 0.15, "ends": 0.3, "vary": 0.35,
        "bush": {"height": 0.6, "wide": 0.6, "leaves": EPHEDRA, "wood": {"colours": EPHEDRA}, "stems": 12, "count": 7000, "leaf_long": 0.07, "shape": "needle", "habit": "up", "outline": "round",
                 "leaf": {"wide": 0.003, "spread": 0.025}, "girth": 0.012, "splay": 0.45, "gnarl": 0.3, "wave": 0.08, "dense": 1.0, "dead": 0.25, "twig": 0.0025, "leafy": 14.0, "up": 0.6,
                 "crown": {"from": 1.2, "clumps": 14, "clump": 0.1, "shell": 0.8, "points": 900}},
        "looks": [
            {},
            {"blooms": [{"kind": "berry", "share": 0.45, "size": 0.009, "where": "twigs", "leafy": 10.0, "most": 2, "colours": [(196, 36, 34), (240, 110, 90)]}]},
            {"bush": {"height": 0.35, "wide": 0.8, "leaves": EPHEDRA_GREY, "wood": {"colours": EPHEDRA_GREY}, "count": 5000}, "bushes": (3, 4), "across": 0.4},
            {"bush": {"height": 1.2, "wide": 0.55, "leaves": EPHEDRA_GREY, "wood": {"colours": EPHEDRA_BARK}, "count": 10000, "gnarl": 0.5, "up": 0.4}},    # E. przewalskii, tall and tangled
            {"bush": {"height": 0.5, "count": 6000}, "bushes": (3, 4), "across": 0.4, "blooms": [{"kind": "berry", "share": 0.3, "size": 0.009, "where": "twigs", "leafy": 10.0, "most": 2, "colours": [(210, 50, 40), (246, 120, 96)]}]},
        ]}),
    # Alhagi maurorum / A. sparsifolia (camelthorn of the Kazakh and Turkmen plains; Africa's camel_thorn is the
    # Kalahari acacia, so this is "alhagi"): knee-high patches of stiff green spiny stems, small oval leaves,
    # pink-red pea flowers in summer, straw-coloured in the autumn
    "alhagi": ("shrub", "S", 5, {
        "bushes": (3, 5), "across": 0.5, "deep": 0.2, "ends": 0.35, "vary": 0.4,
        "bush": {"height": 0.7, "wide": 0.6, "leaves": ALHAGI, "wood": ALHAGI_WOOD, "stems": 10, "count": 3000, "leaf_long": 0.016, "shape": "oval", "habit": "any", "outline": "round",
                 "leaf": {"wide": 0.009, "spread": 0.03}, "girth": 0.012, "splay": 0.7, "gnarl": 0.5, "wave": 0.12, "dense": 0.9, "dead": 0.35, "twig": 0.003, "leafy": 12.0, "up": 0.3, "step": 0.02,
                 "crown": {"from": 1.2, "clumps": 14, "clump": 0.1, "shell": 0.85, "points": 900}},
        "looks": [
            {},
            {"blooms": [{"kind": "berry", "share": 0.4, "size": 0.012, "where": "twigs", "leafy": 8.0, "most": 3, "colours": [(196, 50, 90), (236, 120, 150)]}]},
            {"bush": {"leaves": ALHAGI_DRY, "wood": {"colours": ALHAGI_DRY}, "count": 2200}},
            {"bushes": (4, 6), "across": 0.8, "bush": {"height": 0.5, "wide": 0.7}},
            {"bush": {"height": 1.0, "count": 4000}, "blooms": [{"kind": "berry", "share": 0.3, "size": 0.012, "where": "twigs", "leafy": 8.0, "most": 3, "colours": [(176, 40, 80), (226, 100, 140)]}]},
        ]}),
    # ---- the steppe ----
    # Caragana microphylla, C. korshinskii, C. stenophylla (pea shrubs of Mongolia, Inner Mongolia and the Kazakh
    # steppe): a scattered, spiny, many-stemmed bush, grey-green with tiny pinnate leaves, never a closed scrub;
    # bright yellow pea flowers in late spring, a grey leafless thorn thicket in winter
    "caragana": ("shrub", "M", 5, {
        "bushes": (2, 4), "across": 0.8, "deep": 0.4, "ends": 0.4, "vary": 0.45,
        "bush": {"height": 1.8, "wide": 0.6, "leaves": CARAGANA, "wood": CARAGANA_WOOD, "stems": 11, "count": 9000, "leaf_long": 0.02, "shape": "oval", "habit": "any", "outline": "round",
                 "leaf": {"wide": 0.008, "spread": 0.03}, "girth": 0.03, "splay": 0.75, "gnarl": 0.45, "wave": 0.12, "lean": 0.15, "dense": 1.0, "dead": 0.4, "twig": 0.004, "leafy": 10.0, "up": 0.3,
                 "crown": {"from": 1.2, "clumps": 12, "clump": 0.12, "shell": 0.85, "points": 1000}},
        "looks": [
            {"blooms": [{"kind": "berry", "share": 0.55, "size": 0.02, "where": "twigs", "leafy": 9.0, "most": 3, "colours": [(236, 190, 30), (255, 226, 110)]}]},
            {},
            {"bush": {"count": 0, "wood": CARAGANA_BARE}},                                           # winter: the bare thorn thicket
            {"bushes": (1, 2), "across": 0.4, "bush": {"height": 1.1, "wide": 0.9, "count": 6000}},
            {"bushes": (3, 4), "across": 1.2, "bush": {"height": 2.6, "count": 11000}, "blooms": [{"kind": "berry", "share": 0.25, "size": 0.02, "where": "twigs", "leafy": 9.0, "most": 2, "colours": [(230, 184, 40), (252, 222, 110)]}]},
        ]}),
    # Nitraria (N. sibirica, N. tangutorum, N. schoberi): low, sprawling, grey stems with fleshy grey-green
    # leaves; it catches the blown sand and rises with it, so in the Gobi and the Hexi corridor it stands on a
    # sand hill (nebkha) a metre or two high; small red berries in summer
    "nitraria": ("as_shrub_nebkha", "M", 5, {
        "plant": "shrub", "mound": {"height": 1.0, "wide": 4.0},
        "bushes": (6, 8), "across": 1.4, "deep": 0.6, "ends": 0.45, "vary": 0.35,
        "bush": {"height": 1.2, "wide": 0.9, "leaves": NITRARIA, "wood": NITRARIA_WOOD, "stems": 10, "count": 8000, "leaf_long": 0.025, "shape": "lance", "habit": "any", "outline": "umbrella",
                 "leaf": {"wide": 0.008, "spread": 0.03}, "girth": 0.03, "splay": 1.0, "gnarl": 0.5, "wave": 0.15, "lean": 0.2, "dense": 1.0, "dead": 0.4, "twig": 0.004, "leafy": 9.0, "up": 0.1,
                 "crown": {"from": 1.0, "clumps": 12, "clump": 0.13, "shell": 0.85, "points": 1000}},
        "looks": [
            {},
            {"blooms": [{"kind": "berry", "share": 0.35, "size": 0.012, "where": "twigs", "leafy": 8.0, "most": 3, "colours": NITRARIA_BERRY}]},
            {"mound": {"height": 1.8, "wide": 5.5}, "bushes": (7, 9), "across": 1.8, "bush": {"height": 1.4}},
            {"mound": None, "bushes": (2, 3), "across": 0.6},
            {"mound": {"height": 0.6, "wide": 3.0, "colours": SAND_RED}, "bush": {"height": 0.7, "count": 4000, "dead": 0.6}},
        ]}),
    # ---- the Himalaya ----
    # The dwarf rhododendrons above the tree line (R. anthopogon, R. setosum, R. lepidotum, R. nivale): knee-high
    # tangled scrub of small dark aromatic leaves over whole slopes, small trusses cream, pink, magenta or
    # purple in May-June; and at the tree line the head-high krummholz of R. campanulatum, crooked stems
    # leaning downhill, bigger leaves, lilac trusses
    "rhododendron_scrub": ("shrub", "M", 5, {
        "bushes": (4, 6), "across": 0.7, "deep": 0.4, "ends": 0.4, "vary": 0.35,
        "bush": {"height": 0.55, "wide": 1.1, "leaves": RHODO_DWARF, "wood": RHODO_DWARF_WOOD, "stems": 12, "count": 6000, "leaf_long": 0.02, "shape": "oval", "habit": "any", "outline": "round",
                 "leaf": {"wide": 0.01, "spread": 0.025, "odd": [(0.08, (120, 74, 44), "any")]}, "girth": 0.015, "gnarl": 0.5, "wave": 0.15, "lean": 0.25, "splay": 0.8, "dense": 1.4, "dead": 0.3,
                 "twig": 0.003, "leafy": 8.0, "up": 0.2, "crown": {"from": 1.2, "clumps": 14, "clump": 0.1, "shell": 0.8, "points": 900}},
        "blooms": [{"kind": "truss", "share": 0.45, "size": 0.022, "florets": 7, "forward": 0.02, "colours": [(236, 214, 200), (224, 180, 176), (252, 240, 232)]}],   # R. anthopogon
        "looks": [
            {},
            {"blooms": [{"kind": "truss", "share": 0.6, "size": 0.022, "florets": 7, "forward": 0.02, "colours": [(196, 50, 140), (156, 30, 110), (232, 120, 190)]}]},      # R. setosum, R. lepidotum
            {"bush": {"height": 0.3, "wide": 1.6, "count": 4000, "leaf_long": 0.012, "leaf": {"wide": 0.007}}, "bushes": (6, 8), "across": 1.0,
             "blooms": [{"kind": "truss", "share": 0.7, "size": 0.016, "florets": 6, "forward": 0.015, "colours": [(130, 60, 160), (100, 40, 130), (190, 130, 210)]}]},  # R. nivale, a purple carpet
            {"bushes": (2, 3), "across": 0.9, "deep": 0.5,
             "bush": {"height": 2.4, "wide": 0.7, "leaves": RHODO_CAMPAN, "wood": RHODO_CAMPAN_WOOD, "stems": 6, "count": 7000, "leaf_long": 0.1, "shape": "lance", "leaf": {"wide": 0.04, "spread": 0.02},
                      "girth": 0.08, "lean": 0.45, "gnarl": 0.6, "splay": 0.9, "leafy": 4.0, "up": 0.0, "dense": 1.3},
             "blooms": [{"kind": "truss", "share": 0.5, "size": 0.08, "florets": 12, "forward": 0.05, "colours": [(196, 170, 216), (160, 130, 190), (236, 222, 244)]}]},   # R. campanulatum krummholz
            {"bush": {"height": 0.7, "count": 5000}, "blooms": []},
        ]}),
    # Juniperus indica, J. squamata, J. pseudosabina (Turkestan juniper) and J. recurva: the tree-line junipers
    # of the Himalaya, Tibet and the Pamir-Alai: near-black-green, lumpy, wind-pruned shrubs on stony slopes,
    # sprawling heaps a metre or two high, shrub-trees of three or four metres at the line leaning away from
    # the wind, much bare silver dead wood; J. recurva grey-green and drooping. (Europe's dwarf_juniper is the
    # prostrate blue alpine mat and the upright lowland column.)
    "juniper_scrub": ("juniper_conifer", "M", 5, {**plants.gum(1.5, 0.12, JUNIPER_SCRUB_WOOD, JUNIPER_BLACK, "round", 1.6, 0.04, 14, 30000, trunks=6, stems_spread=0.3, splay=1.0, lean=0.3, wave=0.12,
                                                          gnarl=0.55, up=0.1, dense=1.7, dead=0.4, flare=0.0, step=0.025, dead_limbs=1,
                                                          crown={"clump": 0.2, "points": 1800, "shell": 0.75, "from": 1.4, "flat": 0.5, "clumps": 12},
                                                          leaf={"shape": "needle", "habit": "any", "long": 0.05, "wide": 0.012, "spread": 0.045, "odd": [(0.04, (120, 96, 60), "any")]}),
                                                  "each": [{}, {"height": 1.0, "crown": {"wide": 2.6}, "trunks": 8},
                                                           {"height": 3.6, "girth": 0.25, "trunks": 3, "stems_spread": 0.08, "splay": 0.6, "lean": 0.35, "bole": 0.15, "up": 0.2, "dead_limbs": 4, "dense": 1.2, "gnarl": 0.7,
                                                            "crown": {"wide": 0.65, "clump": 0.12, "flat": 0.45, "clumps": 9, "shell": 0.95}, "leaf": {"count": 26000, "long": 0.09, "wide": 0.02}},
                                                           {"height": 2.4, "girth": 0.18, "trunks": 4, "stems_spread": 0.1, "splay": 0.7, "lean": 0.45, "bole": 0.08, "up": 0.15, "dead_limbs": 2,
                                                            "crown": {"wide": 0.9, "flat": 0.6}, "leaf": {"count": 30000, "long": 0.08, "wide": 0.018}},
                                                           {"height": 3.0, "girth": 0.16, "trunks": 3, "stems_spread": 0.08, "splay": 0.5, "up": 0.2, "bole": 0.1,
                                                            "crown": {"wide": 0.7, "clump": 0.14}, "leaf": {"count": 30000, "habit": "hang", "long": 0.1, "wide": 0.02, "colours": JUNIPER_RECURVA}}]}),
    # ---- the hot lowlands ----
    # Calotropis procera (Sodom apple, aak, ushar) of the Thar, Arabia and every Indian wasteland: a few pale
    # corky stems and an open crown of big waxy grey-green leaves crowded toward the shoot tips; clusters of
    # white-and-purple waxy flowers, and fat green balloon fruits that split to loose silk
    "calotropis": ("shrub", "M", 5, {
        "bushes": (1, 2), "across": 0.5, "deep": 0.3, "ends": 0.2, "vary": 0.3,
        "bush": {"height": 2.8, "wide": 0.5, "leaves": CALOTROPIS, "wood": CALOTROPIS_WOOD, "stems": 4, "count": 1100, "leaf_long": 0.18, "shape": "oval", "habit": "up", "outline": "round",
                 "leaf": {"wide": 0.1, "spread": 0.02, "odd": [(0.06, (170, 160, 110), "any")]}, "girth": 0.09, "pipe": 2.0, "splay": 0.6, "gnarl": 0.3, "wave": 0.08, "lean": 0.1, "dense": 0.8,
                 "dead": 0.2, "twig": 0.012, "leafy": 2.5, "up": 0.35, "step": 0.04, "crown": {"from": 1.2, "clumps": 9, "clump": 0.16, "shell": 0.8, "points": 700}},
        "blooms": [{"kind": "truss", "share": 0.5, "size": 0.06, "florets": 8, "forward": 0.04, "colours": CALOTROPIS_FLOWER}],
        "looks": [
            {},
            {"blooms": [{"kind": "berry", "share": 0.35, "size": 0.1, "most": 2, "colours": CALOTROPIS_FRUIT}]},
            {"bush": {"height": 1.6, "count": 900}, "bushes": (2, 3), "across": 0.6},
            {"bush": {"height": 4.0, "count": 2400, "girth": 0.14}, "bushes": (1, 1), "blooms": [{"kind": "truss", "share": 0.3, "size": 0.06, "florets": 8, "forward": 0.04, "colours": CALOTROPIS_FLOWER},
                                                                                         {"kind": "berry", "share": 0.2, "size": 0.1, "most": 2, "colours": CALOTROPIS_FRUIT}]},
            {"bush": {"height": 2.2, "count": 1000, "dead": 0.45, "leaves": [(58, 68, 52), (104, 116, 92), (150, 160, 132)]}, "blooms": []},   # dusty, in the hot dry season
        ]}),
    # Coffea canephora (robusta) and C. arabica as they grow when nobody prunes them, under the shade trees of
    # Vietnam's, Sumatra's and the Western Ghats' smallholdings and gone wild in the forest: several slender
    # stems, long flexible branches in pairs drooping in tiers, glossy dark leaves, red and green cherries
    # packed along the branches, white jasmine-scented flowers after rain
    "coffee": ("shrub", "M", 5, {
        "bushes": (1, 2), "across": 0.4, "deep": 0.3, "ends": 0.2, "vary": 0.25,
        "bush": {"height": 4.5, "wide": 0.45, "leaves": COFFEE, "wood": COFFEE_WOOD, "stems": 4, "count": 3000, "leaf_long": 0.18, "shape": "lance", "habit": "hang", "outline": "tall",
                 "leaf": {"wide": 0.06, "spread": 0.02, "odd": [(0.03, (150, 130, 60), "any")]}, "girth": 0.06, "splay": 0.35, "stems_spread": 0.06, "gnarl": 0.2, "wave": 0.1, "lean": 0.08, "dense": 1.2,
                 "dead": 0.2, "leafy": 6.0, "up": -0.35, "crown": {"from": 1.5, "clumps": 22, "clump": 0.07, "shell": 0.9, "points": 900}},
        "blooms": [{"kind": "berry", "share": 0.8, "size": 0.028, "where": "twigs", "leafy": 10.0, "most": 10, "above": 0.2, "colours": [(186, 26, 30), (240, 100, 90)]}],
        "looks": [
            {},
            {"blooms": [{"kind": "berry", "share": 0.45, "size": 0.015, "where": "twigs", "leafy": 8.0, "most": 6, "above": 0.25, "colours": [(70, 120, 40), (140, 180, 80)]}]},
            {"blooms": [{"kind": "berry", "share": 0.7, "size": 0.014, "where": "twigs", "leafy": 8.0, "most": 6, "above": 0.25, "colours": [(246, 244, 236), (255, 255, 250)]}]},   # in flower
            {"bush": {"height": 6.0, "count": 9000, "stems": 3}, "blooms": [{"kind": "berry", "share": 0.3, "size": 0.016, "where": "twigs", "leafy": 8.0, "most": 6, "above": 0.25, "colours": [(150, 20, 26), (220, 70, 70)]}]},
            {"bush": {"height": 3.0, "count": 5000}, "bushes": (2, 2), "across": 0.5},
        ]}),
    # Cardamom (Elettaria cardamomum) of the Western Ghats' shola and Cardamom Hills, the wild gingers (Zingiber,
    # Alpinia, Hedychium) of the Himalayan foothills and the Southeast Asian forest floor: head-high to
    # three-metre clumps of leafy shoots, each a fan of long glossy lance leaves in two rows, arching over
    "wild_ginger": ("as_shrub_ginger", "M", 5, {
        "height": 2.6, "stems": (26, 34), "across": 1.4, "deep": 0.7, "splay": 0.45, "thick": 0.028, "leaves": 10, "leaf": 0.95, "wide": 0.12, "out": 1.45, "droop": 1.8, "from": 0.12,
        "colours": CARDAMOM, "stem": CARDAMOM_STEM, "dead": 0.15,
        "looks": [
            {},
            {"heads": ["foot", 0.5, [(190, 200, 170), (240, 240, 226)], 0.08]},                          # cardamom's sprawling flower panicles
            {"height": 3.4, "stems": (18, 24), "colours": ALPINIA, "leaf": 0.7, "wide": 0.13, "heads": ["tip", 0.6, [(200, 80, 90), (250, 226, 226)], 0.14]},    # Alpinia in flower
            {"height": 1.6, "stems": (20, 28), "across": 1.0, "leaf": 0.45, "wide": 0.08, "heads": ["foot", 0.6, [(150, 30, 30), (226, 80, 60)], 0.06]},   # Zingiber, red cones at its feet
            {"height": 2.0, "stems": (20, 26), "leaf": 0.55, "wide": 0.11, "out": 1.3, "heads": ["tip", 0.7, [(220, 180, 60), (252, 240, 170)], 0.12]},   # Hedychium, yellow and white spikes
        ]}),
    # ---- palms ----
    # Areca catechu, the betel-nut palm of every South and Southeast Asian village and forest garden: the
    # slimmest of tall palms, a grey pencil of a trunk closely ringed, a bright green crownshaft and a small
    # crown of stiff arching fronds, orange nut bunches below the shaft (a crop; drawn at its full height)
    "areca_palm": ("sa_palm_palm", "T", 4, na.each(_plain, dict(girth=0.2, taper=0.85, bark=ARECA_TRUNK, rings=0.1, lean_by=0.03, wave=0.02, shaft=[1.3, 0.24, ARECA_SHAFT],
                                                           crown={"kind": "feather", "fronds": 9, "long": 2.0, "spread": 2.0, "fall": 0.9, "droop": 1.0, "colours": ARECA, "pairs": 34, "leaflet": 0.65,
                                                                  "hang": 0.35, "wide": 0.045, "ruffle": 0.3, "rib": (140, 160, 80), "stalk": 0.08}),
        dict(trunk=15, bunches=[2, 0.6, ARECA_NUTS, 0.03]),
        dict(trunk=19, lean=0.05, bunches=[3, 0.6, ARECA_NUTS, 0.03]),
        dict(trunk=10, girth=0.18),
        dict(trunk=17, clump=[3, 2.5, 0.55], splay=0.04))),
    # Arenga pinnata, the sugar palm of Java, Sumatra and the Philippines: a trunk wrapped in black horsehair
    # fibre and the stubs of old leaves, a big ragged crown of long, rather upright fronds, their leaflets dark
    # above and silver beneath; long dangling fruit strings; it flowers once from the top down and dies
    "sugar_palm": ("sa_palm_palm", "T", 4, na.each(_plain, dict(girth=0.5, taper=0.9, bark=ARENGA_FIBRE, rings=0.0, lean_by=0.03, wave=0.03, boots=1.0, boot_colours=ARENGA_FIBRE,
                                                           crown={"kind": "feather", "fronds": 18, "long": 6.5, "spread": 1.9, "fall": 0.7, "droop": 1.0, "colours": ARENGA, "pairs": 60, "leaflet": 0.9,
                                                                  "hang": 0.4, "wide": 0.05, "ruffle": 1.0, "rib": (90, 100, 64), "skirt": [5, na.FROND_DEAD]}),
        dict(trunk=10, bunches=[4, 1.5, ARENGA_FRUIT, 0.035]),
        dict(trunk=13),
        dict(trunk=6, girth=0.55, crown={"long": 6.0, "fronds": 16}),
        dict(trunk=15, lean=0.06, bunches=[6, 1.6, ARENGA_FRUIT, 0.035], crown={"fronds": 12, "skirt": [9, na.FROND_DEAD]}))),   # old, flowering down the stem
    # Borassus flabellifer, the palmyra palm of Tamil Nadu, Sri Lanka, Myanmar and Cambodia's rice plains: a tall
    # black trunk, often swollen high up, and a dense round head of stiff grey-green fans on spiny stalks; the
    # young ones clad in the split bases of old stalks; black fruits in heavy clusters under the head
    "palmyra_palm": ("broadleaf_palm", "T", 5, na.each(_plain, dict(girth=0.7, taper=0.8, bark=PALMYRA_TRUNK, rings=0.18, lean_by=0.04, wave=0.02, boot_colours=PALMYRA_BOOT,
                                                               crown={"kind": "fan", "fronds": 30, "long": 2.8, "spread": 2.3, "fall": 0.9, "droop": 0.35, "colours": PALMYRA, "skirt": [3, na.FROND_DEAD],
                                                                      "heart": 6, "stalk": 0.45, "ribs": 19, "open": 2.6, "fold": 0.4}),
        dict(trunk=18, bulge=[0.18, 0.75], nuts=[10, 0.18, PALMYRA_NUTS]),
        dict(trunk=24, girth=0.65, bulge=[0.15, 0.7], lean=0.05),
        dict(trunk=7, boots=0.8, girth=0.8, crown={"skirt": [8, na.FROND_DEAD]}),
        dict(trunk=14, nuts=[8, 0.18, PALMYRA_NUTS]),
        dict(trunk=21, lean=-0.06, rise=0.5, bulge=[0.2, 0.8]))),
    # Trachycarpus (T. fortunei of south China and the eastern Himalaya, T. martianus of Nepal and Khasi Hills):
    # the windmill palm, a slim trunk shaggy all the way up in brown hessian fibre, a small head of stiff deeply
    # split fans, dead fans hanging under it. (The tall Livistona fan palms are Australia's fan_palm.)
    "windmill_palm": ("broadleaf_palm", "T", 4, na.each(_plain, dict(girth=0.24, taper=0.8, bark=TRACHY_FIBRE, rings=0.0, lean_by=0.05, wave=0.04, boots=1.0, boot_colours=TRACHY_FIBRE,
                                                                crown={"kind": "fan", "fronds": 16, "long": 1.5, "spread": 2.3, "fall": 0.85, "droop": 0.6, "colours": TRACHY, "skirt": [7, na.FROND_DEAD],
                                                                       "heart": 0, "stalk": 0.5, "ribs": 21, "open": 3.0, "web": 0.35}),
        dict(trunk=7),
        dict(trunk=10, lean=0.08),
        dict(trunk=4, girth=0.26),
        dict(trunk=12, girth=0.22, rise=0.8, lean=-0.1))),
    # Nypa fruticans, the nipa palm of the Sundarbans, the Irrawaddy and Mekong deltas and every Southeast Asian
    # tidal creek: no trunk above the mud, only huge stiff fronds rising almost upright from a creeping stem and
    # arching at the top, in dense stands along the water; a round brown fruit head among their feet
    "nipa_palm": ("sa_palm_palm", "W", 4, na.each(_plain, dict(girth=0.35, taper=0.9, bark=NIPA_BASE, rings=0.0, lean_by=0.05, wave=0.0, splay=0.15,
                                                          crown={"kind": "feather", "fronds": 9, "long": 6.5, "spread": 0.9, "fall": 0.9, "droop": 0.7, "colours": NIPA, "pairs": 60, "leaflet": 0.9,
                                                                 "hang": 0.2, "wide": 0.05, "ruffle": 0.3, "rib": (130, 130, 76), "stalk": 0.2}),
        dict(trunk=0.25, clump=[4, 4.0, 0.7]),
        dict(trunk=0.25, clump=[6, 6.0, 0.6]),
        dict(trunk=0.2, clump=[2, 1.5, 0.6], crown={"long": 5.0}),
        dict(trunk=0.3, clump=[5, 5.0, 0.8], crown={"long": 8.0, "fronds": 10}))),
    # Rattans (Calamus, Daemonorops) of the Malaysian, Bornean and Sumatran forest edge and the Western Ghats:
    # where there is nothing to climb, a thicket of spiny sheathed canes arching over every way, feathery
    # fronds along them and long hooked whips trailing from their ends; impassable
    "rattan": ("as_shrub_rattan", "W", 4, {
        "height": 6.0, "canes": (9, 13), "across": 3.0, "deep": 1.2, "splay": 0.6, "arch": 2.3, "thick": 0.05, "fronds": 9, "from": 0.3, "whips": [0.45, 1.3], "cane": RATTAN_CANE,
        "crown": {"kind": "feather", "long": 2.2, "droop": 1.1, "colours": RATTAN, "pairs": 30, "leaflet": 0.6, "hang": 0.55, "wide": 0.035, "ruffle": 0.35, "rib": (100, 110, 60), "stalk": 0.12, "rib_wide": 0.025},
        "looks": [
            {},
            {"height": 4.0, "canes": (7, 10), "across": 2.4},
            {"height": 8.0, "canes": (10, 14), "across": 3.6, "crown": {"long": 2.6}},
            {"height": 5.0, "canes": (12, 16), "across": 3.0, "crown": {"pairs": 36, "leaflet": 0.65, "hang": 0.75}, "whips": [0.6, 1.5]},
        ]}),
    # Tamarix ramosissima and T. hispida of the tugai, the Tarim and the Taklamakan's edge: a clump of many
    # thin upright red-brown stems clothed in feathery grey-green sprays of scale leaves, and in summer a froth
    # of pink flower plumes at every tip; on open sand it builds a tamarisk cone, a sand hill metres high that
    # it keeps growing out of (Africa's tamarisk is the tree of the Saharan wadis)
    "tamarisk_shrub": ("as_shrub_nebkha", "M", 6, {
        "plant": "shrub", "mound": None,
        "bushes": (3, 5), "across": 0.8, "deep": 0.5, "ends": 0.35, "vary": 0.35,
        "bush": {"height": 3.0, "wide": 0.45, "leaves": TAMARIX, "wood": TAMARIX_WOOD, "stems": 9, "count": 16000, "leaf_long": 0.07, "shape": "needle", "habit": "any", "outline": "tall",
                 "leaf": {"wide": 0.006, "spread": 0.04}, "girth": 0.04, "splay": 0.45, "gnarl": 0.3, "wave": 0.1, "lean": 0.12, "dense": 1.0, "dead": 0.3, "twig": 0.004, "leafy": 9.0, "up": 0.45,
                 "crown": {"from": 1.8, "clumps": 14, "clump": 0.12, "shell": 0.85, "points": 1000}},
        "looks": [
            {"blooms": [TAMARIX_PLUMES, TAMARIX_HAZE]},
            {},
            {"mound": {"height": 2.5, "wide": 8.0, "dead": 10}, "bushes": (7, 9), "across": 2.4, "bush": {"height": 2.8, "wide": 0.55}, "blooms": [TAMARIX_PLUMES, TAMARIX_HAZE]},
            {"bush": {"count": 0, "wood": TAMARIX_WOOD}},      # winter: bare red-brown wands
            {"mound": {"height": 1.2, "wide": 5.0}, "bushes": (6, 8), "across": 1.7, "bush": {"height": 2.6, "wide": 0.5}},
            {"bush": {"height": 4.0, "count": 20000}, "bushes": (2, 3), "blooms": [{**TAMARIX_PLUMES, "share": 0.5}, {**TAMARIX_HAZE, "share": 0.4}]},
        ]}),
}
