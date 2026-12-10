"""The grasses, ground cover, crops and roadside things of Europe (eu_ground).

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). As in na_ground.py, a kind's `looks` are one set of changes to its settings for each
picture, taken in turn by the picture's number, so its pictures differ in size, age and season.

Painters reused: na_ground's "grass" (steppe_fescue, esparto, purple_moor_grass with its tussock "mound",
marram, lyme_grass) and sa_ground's "sa_ground_cairn" (road_cairn). This module's own painters, all named
"eu_ground_...":
  eu_ground_stipa     feather grass: a fine tuft (na_ground's _tuft) and culms whose awns are long silky
                      feathers streaming off sideways
  eu_ground_marsh     sea lavender (a flat rosette and wiry stems forking into a flat lilac spray) and sea
                      aster (upright fleshy stems with lilac, yellow-eyed daisies: na_ground's _daisy)
  eu_ground_moss      Racomitrium over lava as a lit solid (solid.py): woolly hoary grey-green pillows run
                      together over black clinker (na_things' clinker) that shows through in places
  eu_ground_bog       sphagnum hummocks (na_ground's mat with moss covers) with heather sprigs and
                      cottongrass tufts (na_ground's _tuft) standing in them
  eu_ground_meadow    a field-edge strip of grass (na_ground's _tuft) with poppies, cornflowers and mayweed
  eu_ground_rape      oilseed rape: branching stems, blue-green leaves low, a solid yellow top of racemes
                      with green pods forming under it
  eu_ground_sunflower a row of field sunflowers: one stout stem, big heart leaves, one heavy head nodding
  eu_ground_crop      a row of low crop plants on its ridge: sugar beet's glossy rosettes, potato's bushy haulm
  eu_ground_vines     a vineyard row seen along its side: posts and wires, gnarled stocks, the leafy curtain
                      on the wires with bunches under it; bare canes in winter
  eu_ground_lavender  lavandin in a field row: shaggy grey-green bushes with long-stalked flower wands
                      fanning out of them, never clipped smooth
  eu_ground_hay       round bales (straw or wrapped) lying on the field; as eu_ground_stack (standing
                      upright, not laid to the slope) the Carpathian or Balkan haystack round its pole:
                      lit solids with a hay material of their own
  eu_ground_cross     a wayside cross under its little roof, a stone cross on a plinth, a Bildstock pillar
                      shrine: lit solids with jp_ground's _Build and sa_ground's paint and plastic flowers

Sizes are real, in metres. From the reviewed research (muse-bridge/reviewed/2026-12-10-europe-plants-side-
on-v2.csv and -v2.md with its critic notes): Stipa pennata 0.6-0.9 m (drawn 0.75), S. capillata to 0.7 m;
Festuca valesiaca culms 0.2-0.35 m; esparto tussock 1 m (to 1.2; flowering culms above it, to 1.5-2 m
on the species page); Molinia 0.9 m in flower (to 1.2), tussock 0.4 m across; marram to 1.2 m; lyme grass
1-1.5 m (drawn 1.2); sea lavender 0.3 m with flower sprays to 0.45 m, 0.1-0.5 m across; sea aster to
0.5 m; Racomitrium mat 0.1 m, old mats over lava to 0.3-0.4 m; rape 1 m; sunflower 2 m (farm-typical,
species 1.5-3.5 m); sugar beet foliage 0.35 m; potato 0.6 m (to 1 m); lavandin 0.9 m by 1 m, unclipped.
The vineyard is drawn as the crop it is (the brief): stocks and the leaf curtain on wires about 1.5-1.8 m,
posts about 1.8 m, every 5 m or so, vines a metre apart (the research's "green walls ~1.5 m"). My own
judgement, from what these look like in photographs: Stipa's feather awns 0.25-0.35 m; the bog hummocks
0.3-0.5 m; poppy 0.5-0.7 m, cornflower 0.6-0.8 m; round bales 1.2-1.5 m across and as long (the usual
balers' sizes); a Carpathian/Balkan haystack (stog, claie) 3-5 m with its pole standing 0.5-1 m out of the
top; a wayside cross 2.2-3.2 m, a Bildstock 2-3 m, a stone cross 1.5-2.5 m on its plinth; a fell cairn
0.8-1.8 m; and all colours (dark, middle, sunlit), matched by eye.

Merged or dropped: none dropped. Sea aster is a look of sea_lavender (they stand together on the same upper
marsh, both low and lilac, and side-on at a distance would be one haze); everything else reads apart."""
import numpy as np

import jp_ground as jg
import na_ground as ng
import sa_ground as sg
import stone
import timber
from na_things import clinker
from paint import Plant
from solid import Solid, cloud, dabs, frame_along, material, mix, noise, ramp, turned
from stone import _rgb

_ribbon, _along, _way, _tones, _far, _look, _tuft = ng._ribbon, ng._along, ng._way, ng._tones, ng._far, ng._look, ng._tuft
ng._OUTLINES.setdefault("heart", lambda t: np.maximum(np.sin(np.pi * (0.25 + 0.75 * t)) ** 0.7, 0.06))   # a sunflower leaf: blunt broad base, widest a third along, a long point

# ---- colours: dark, middle, sunlit ----
STIPA = [(70, 84, 64), (128, 144, 112), (190, 198, 164)]
STIPA_DRY = [(116, 104, 70), (174, 160, 112), (222, 212, 166)]
FESCUE = [(62, 80, 74), (116, 140, 126), (176, 196, 176)]
FESCUE_DRY = [(110, 104, 78), (166, 158, 120), (212, 206, 170)]
ESPARTO = [(66, 78, 54), (124, 136, 96), (184, 190, 142)]
ESPARTO_DRY = [(116, 100, 62), (170, 154, 104), (216, 204, 154)]
MOLINIA = [(48, 70, 40), (98, 128, 70), (162, 184, 112)]
MOLINIA_WINTER = [(132, 112, 76), (190, 172, 126), (232, 220, 180)]
MOLINIA_AUTUMN = [(120, 84, 44), (182, 138, 72), (222, 186, 116)]
MARRAM = [(76, 90, 70), (134, 150, 118), (196, 204, 170)]
MARRAM_DRY = [(130, 116, 80), (186, 172, 126), (230, 220, 180)]
LYME = [(60, 84, 94), (114, 146, 154), (180, 204, 206)]
LYME_DRY = [(120, 116, 98), (174, 170, 146), (214, 210, 190)]


def stipa(rng: np.random.Generator, spec: dict) -> Plant:
    """Feather grass: a tuft of fine rolled leaves (na_ground's _tuft, with no culms of its own), and out of
    it `culms` [fewest, most] slender stems, each carrying a long awn `feather` metres long: twisted and bare
    at its foot, then a silky plume that arches over and streams off downwind (`wind`: radians it is
    combed over, its sign the way), so the plant is a fountain of silver hair."""
    s = _look(spec)
    plant = Plant()
    fewest, most = s.get("tufts", (1, 1))
    count = int(rng.integers(fewest, most + 1))
    across = s.get("across", 0.0)
    xs = [0.0] if count == 1 else list(((np.arange(count) + rng.uniform(0.2, 0.8, count)) / count * 2.0 - 1.0) * across)
    wind = s.get("wind", 0.6) * (1.0 if spec.get("number", 0) % 2 == 0 else -1.0)
    for x0 in xs:
        size = rng.uniform(0.8, 1.05) if count > 1 else 1.0
        z0 = rng.uniform(-0.08, 0.08) if count > 1 else 0.0
        leaves = {**s, "culms": None, "height": s["height"] * size}
        _tuft(plant, rng, leaves, (x0, z0), 1.0)
        foot = s.get("foot", 0.08)
        dark, mid, bright = (np.array(c, np.float64) for c in s["colours"])
        plume = np.array(s.get("plume", (232, 230, 220)), np.float64)
        for _ in range(int(rng.integers(*s["culms"]) * size)):
            r = np.sqrt(rng.uniform()) * 0.8
            a = rng.uniform(0.0, 2.0 * np.pi)
            x, z = np.cos(a) * r * foot + x0, np.sin(a) * r * foot * 0.6 + z0
            lit = np.clip(0.6 - 0.3 * np.cos(a) * r + 0.3 * np.sin(a) * r + rng.normal(0.0, 0.1), 0.0, 1.0)
            lean = np.cos(a) * r * 0.5 + rng.normal(0.0, 0.08) + wind * 0.2
            long = s["culm"] * size * rng.uniform(0.75, 1.05)
            stalk = np.array(s.get("stalk", (176, 168, 120)), np.float64)
            spine, angle = _ribbon(plant, z + 1e-4, (x, -0.3 * z), lean, long, rng.normal(0.0, 0.08) + wind * 0.15, 0.003, _far(dark, -z), _far(stalk * (0.8 + 0.25 * lit), -z), pieces=5, outline="stem")
            tip, heading = spine[-1], float(angle[-1])
            # the twisted bare column of the awn, then the feather arching over
            col, col_angle = _ribbon(plant, z + 2e-4, tip, heading + rng.normal(0.0, 0.1), s["feather"] * 0.22, rng.normal(0.0, 0.15), 0.002, stalk * 0.7, stalk * 0.9, pieces=3, outline="stem")
            if s.get("bare"):
                continue
            arch = wind * rng.uniform(0.7, 1.5) + rng.normal(0.0, 0.5)
            tone = _far(plume * (0.8 + 0.2 * lit) * rng.normal(1.0, 0.03), -z)
            feather, fa = _ribbon(plant, z + 3e-4, col[-1], float(col_angle[-1]), s["feather"] * rng.uniform(0.7, 1.1), arch, s.get("plume_wide", 0.014),
                                  tone * 0.82, tone, pieces=8, outline="lance", power=1.3)
            for k in range(6):   # stray hairs off the plume, softening its edge
                at, here = _along(feather, fa, rng.uniform(0.2, 0.95))
                plant.line(z + 4e-4, [at, at + _way(here + rng.choice([-1.0, 1.0]) * rng.uniform(0.3, 1.0)) * rng.uniform(0.01, 0.025)], 0.0015, tone)
    return plant


# ---- salt marsh ----

def _limonium_spray(plant, rng, z, start, heading, long, level, s, lit):
    """One branch of a sea lavender's flower stem: it forks, zigzagging, two or three times; the last
    branches carry one-sided spikes of small lilac flowers, so the tops together make a flat airy spray."""
    stalk = np.array(s.get("stalk", (110, 120, 80)), np.float64) * (0.8 + 0.25 * lit)
    spine, angle = _ribbon(plant, z, start, heading, long, rng.normal(0.0, 0.3), 0.003 * (1.0 - 0.25 * level), stalk * 0.85, stalk, pieces=3, outline="stem")
    if level >= s.get("forks", 3):
        colours = [np.array(c, np.float64) for c in s["flower"]]
        for k in range(int(rng.integers(5, 10))):
            at, here = _along(spine, angle, rng.uniform(0.3, 1.0))
            tone = colours[int(rng.integers(len(colours)))] * (0.72 + 0.35 * lit) * rng.normal(1.0, 0.05)
            plant.disc(z + 1e-5, at + np.array([0.0, 0.003]) + rng.normal(0.0, 0.002, 2), s.get("floret", 0.0045) * rng.uniform(0.8, 1.2), tone, sides=6)
        return
    for k in range(int(rng.integers(2, 4))):
        at, here = _along(spine, angle, rng.uniform(0.45, 1.0))
        side = rng.choice([-1.0, 1.0])
        _limonium_spray(plant, rng, z + 1e-6 * k, at, here + side * rng.uniform(0.35, 0.8), long * rng.uniform(0.45, 0.7), level + 1, s, lit)


def marsh(rng: np.random.Generator, spec: dict) -> Plant:
    """Upper salt marsh plants in a low patch, `plants` [fewest, most] of them along `across` metres either
    side of the middle. `form` "limonium": a flat rosette of spoon-shaped leathery leaves on the mud and
    wiry stems forking into flat lilac sprays (`height` the top of them); "aster": sea aster, a few upright
    fleshy stems with narrow fleshy leaves, branching at the top into loose heads of lilac daisies with
    yellow eyes; `dead` the winter stems, bare and brown."""
    s = _look(spec)
    plant = Plant()
    count = int(rng.integers(s["plants"][0], s["plants"][1] + 1))
    across, deep = s["across"], s.get("deep", 0.12)
    leaf = s["leaves"]
    for n in range(count):
        x0 = ((n + rng.uniform(0.2, 0.8)) / count * 2.0 - 1.0) * across
        z0 = rng.uniform(-1.0, 1.0) * deep
        size = (1.0 - 0.35 * abs(x0 / max(across, 1e-6)) ** 2) * rng.uniform(0.75, 1.05)
        lit0 = np.clip(0.6 + 0.3 * z0 / max(deep, 1e-6), 0.2, 1.0)
        if s["form"] == "limonium":
            for k in range(int(rng.integers(6, 11))):   # the rosette, leaves lying out over the mud
                side = rng.choice([-1.0, 1.0])
                here = np.clip(lit0 + rng.normal(0.0, 0.15), 0.0, 1.0)
                _ribbon(plant, z0 + rng.normal(0.0, 0.03), (x0 + rng.normal(0.0, 0.02), -0.3 * z0), side * rng.uniform(0.7, 1.4), s.get("leaf", 0.12) * rng.uniform(0.6, 1.1) * size,
                        side * rng.uniform(0.1, 0.5), s.get("leaf_wide", 0.035), _tones(leaf, here * 0.4), _tones(leaf, 0.3 + 0.7 * here), pieces=4, outline="oval")
            for k in range(int(rng.integers(*s.get("stems", (3, 7))) * size)):
                z = z0 + rng.normal(0.0, 0.03) + 1e-3
                lit = np.clip(lit0 + rng.normal(0.0, 0.1), 0.0, 1.0)
                if s.get("dead"):
                    lit *= 0.6
                _limonium_spray(plant, rng, z, (x0 + rng.normal(0.0, 0.02), -0.3 * z0), rng.normal(0.0, 0.25), s["height"] * size * rng.uniform(0.35, 0.5), 0, s, lit)
        else:
            stalk = [np.array(c, np.float64) for c in s.get("stalks", [(80, 100, 60), (120, 140, 80)])]
            for k in range(int(rng.integers(*s.get("stems", (2, 5))))):
                z = z0 + rng.normal(0.0, 0.03)
                lit = np.clip(lit0 + rng.normal(0.0, 0.1), 0.0, 1.0)
                spine, angle = ng._stalk(plant, rng, z, (x0 + rng.normal(0.0, 0.03), -0.3 * z), s["height"] * size * rng.uniform(0.6, 1.0), 0.007, stalk, 0.12, 0.15, lit)
                ng._stem_leaves(plant, rng, z, spine, angle, {"count": 7, "long": 0.09, "short": 0.4, "wide": 0.012, "colours": leaf, "angle": 0.6, "droop": 0.3, "from": 0.05, "to": 0.65}, lit)
                for j in range(int(rng.integers(*s.get("heads", (4, 9))))):
                    at, here = _along(spine, angle, rng.uniform(0.65, 0.95))
                    side = rng.choice([-1.0, 1.0])
                    end = at + _way(here + side * rng.uniform(0.3, 0.9)) * rng.uniform(0.03, 0.1)
                    plant.line(z + 1e-5, [at, end], 0.0025, stalk[1] * 0.9)
                    if s.get("dead"):
                        plant.disc(z + 2e-5, end, 0.007, (196, 184, 160), sides=7)   # the pappus of the seed heads, buff fluff
                        continue
                    ng._daisy(plant, rng, z + 1e-4 + 1e-6 * j, end, 12, s.get("ray", 0.011) * rng.uniform(0.85, 1.1), s["flower"], 0.0045, [(170, 120, 20), (236, 196, 50)], rng.uniform(0.4, 1.0), lit=lit)
    return plant


# ---- Iceland's moss over lava ----

@material(tone=1.0, hoar=0.5, wet=0.0, brown=0.0)
def eu_ground_racomitrium(p, own, n, s):
    """Woolly fringe-moss: a pile of tiny shoots whose hair points make it hoary grey-green, greener where
    it is wet (`wet`), whiter and greyer in the dry (`hoar`), with dead brown patches (`brown`); finely
    woolly, in soft lumps, so the light on it is never smooth."""
    green = mix(_rgb(104, 116, 70), _rgb(84, 118, 52), s["wet"])
    hoary = _rgb(176, 178, 156)
    lumps = cloud(p, 0.12, 1.0, 3)
    colour = mix(green, hoary, np.clip(s["hoar"] * (0.4 + 0.9 * lumps) * (1.0 - 0.6 * s["wet"]), 0.0, 1.0))
    wool = dabs(p, 0.012, 2.0)
    colour = colour * (0.82 + 0.3 * wool)[:, None]
    brown = ramp(cloud(p, 0.3, 3.0, 2), 0.75 - 0.3 * s["brown"], 0.8 - 0.3 * s["brown"]) * (s["brown"] > 0.0)
    colour = mix(colour, _rgb(130, 108, 70) * (0.85 + 0.3 * wool)[:, None], brown * 0.8)
    tips = ramp(n[:, 1], 0.3, 0.9) * ramp(noise(p, 0.02, 4.0), 0.6, 0.75)   # the hair points catching the light on the tops
    colour = mix(colour, _rgb(214, 214, 196), tips * 0.35 * (1.0 - 0.5 * s["wet"]))
    return colour * s["tone"][:, None], wool * 0.006 + lumps * 0.03


def moss(rng: np.random.Generator, spec: dict) -> Solid:
    """A stretch of lava field under its moss: `wide` metres of black clinker lumps and blocks (na_things'
    clinker) heaped `height` high, with the moss lying over all of it in swollen woolly pillows, each
    crowded with smaller swellings so the skin is lumpy; `bare` [fewest, most] crags of lava stick out
    through the moss, and some lumps of it in front are bare."""
    s = _look(spec)
    solid = Solid(seed=int(rng.integers(1, 10000)), foot=0.02, shadow=0.35)
    half = s["wide"] * 0.5 * rng.uniform(0.9, 1.1)
    high = s["height"] * rng.uniform(0.85, 1.15)
    lava = {"rust": s.get("rust", 0.15)}
    look = {"hoar": s.get("hoar", 0.5), "wet": s.get("wet", 0.0), "brown": s.get("brown", 0.0)}
    count = int(rng.integers(*s.get("pillows", (5, 8))))
    for k in range(count):
        t = (k + rng.uniform(0.2, 0.8)) / count * 2.0 - 1.0
        x = t * half * 0.85
        r = half / count * rng.uniform(*s.get("merge", (1.0, 1.6)))   # how far the pillows overlap and run together
        h = high * rng.uniform(s.get("even", 0.5), 1.0) * (1.0 - 0.5 * t * t)
        z = rng.normal(0.0, half * 0.12)
        solid.stone((x, -h * 0.3, z), (r, h * 1.3, r * rng.uniform(0.8, 1.1)), eu_ground_racomitrium, turned(rng.uniform(0, 3), rng.normal(0.0, 0.1)), [], {**look, "tone": rng.uniform(0.9, 1.06)})
        for _ in range(int(rng.integers(*s.get("bumps", (4, 9))))):   # the lumps on its back: moss over the clinker's knobs, sunk into it so they swell, never overhang
            a = rng.uniform(-0.7, 0.7)
            b = rng.uniform(-0.4, 0.8)
            up = np.sqrt(max(1.0 - a * a - b * b * (1.0 - a * a), 0.0))
            br = r * rng.uniform(*s.get("bump", (0.25, 0.45)))
            bh = br * rng.uniform(0.45, 0.7)
            at = (x + a * r, -h * 0.3 + up * h * 1.3 - bh * 0.55, z + b * r * 0.8)
            solid.stone(at, (br, bh, br), eu_ground_racomitrium, turned(rng.uniform(0, 3)), [], {**look, "tone": rng.uniform(0.9, 1.06)}, grounded=False)
    for _ in range(int(rng.integers(*s.get("bare", (1, 4))))):   # crags of lava the moss has not covered
        x = rng.uniform(-0.9, 0.9) * half
        r = high * rng.uniform(0.2, 0.45)
        cuts = []
        for j in range(int(rng.integers(5, 9))):
            way = rng.normal(0.0, 1.0, 3)
            way /= np.linalg.norm(way)
            cuts.append((way, rng.uniform(0.35, 0.75), None))
        solid.stone((x, high * rng.uniform(0.3, 0.8), half * rng.uniform(0.0, 0.25)), (r * 1.2, r, r), clinker, turned(rng.uniform(0, 3), rng.normal(0.0, 0.4)), cuts, lava, grounded=False)
    for _ in range(int(rng.integers(*s.get("rubble", (2, 5))))):   # bare clinker at the foot in front
        x = rng.uniform(-1.0, 1.0) * half
        r = high * rng.uniform(0.08, 0.2)
        solid.stone((x, r * 0.3, half * 0.3), (r * 1.3, r, r), clinker, turned(rng.uniform(0, 3), rng.normal(0.0, 0.5)), [((0.0, 1.0, 0.0), 0.6, None), ((1.0, 0.0, 0.0), 0.7, None)], lava)
    return solid


# ---- bog ----

SPHAGNUM_RED = {"colours": [(80, 30, 30), (136, 60, 50), (180, 108, 84)], "size": 0.0075, "count": 1700, "vary": 0.06}
SPHAGNUM_GREEN = {"colours": [(52, 68, 32), (102, 124, 56), (154, 168, 94)], "size": 0.0075, "count": 1700, "vary": 0.06}
SPHAGNUM_OCHRE = {"colours": [(96, 78, 38), (156, 132, 70), (202, 182, 116)], "size": 0.0075, "count": 1700, "vary": 0.06}
BOG_HEATHER = {"kind": "needle", "colours": [(36, 34, 26), (74, 70, 46), (124, 112, 76)], "size": 0.008, "count": 700, "tall": 1.4, "share": 0.5,
               "dots": [0.05, (176, 120, 160), 0.005], "twigs": [10, 0.08, (70, 50, 40), 8]}
COTTON = {"height": 0.22, "blades": 70, "foot": 0.05, "splay": 0.6, "droop": 0.7, "wide": 0.004, "colours": [(58, 72, 40), (112, 128, 66), (172, 178, 106)], "dry": (176, 120, 70),
          "dry_share": 0.35, "flat": 0.1, "least": 0.5,
          "culms": {"count": 5, "height": 0.42, "least": 0.7, "splay": 0.3, "lean": 0.1, "bend": 0.2, "wide": 0.0025, "colours": [(100, 110, 70), (150, 150, 100)],
                    "head": {"kind": "cotton", "colour": (252, 252, 248), "wide": 0.02}}}


def bog(rng: np.random.Generator, spec: dict) -> Plant:
    """A stretch of raised bog: sphagnum hummocks in reds, greens and ochre (na_ground's mat, the moss as
    small packed heads), heather and crowberry sprigs on their tops, and cottongrass (`cotton`: [fewest,
    most] tufts, na_ground's _tuft with its white heads) standing up out of them; set just behind the
    hummocks' crests so they rise from the moss, not from the ground in front of it."""
    s = _look(spec)
    plant = ng.mat(rng, s)
    half = s["wide"] * 0.5
    for _ in range(int(rng.integers(*s.get("cotton", (2, 5))))):
        x = rng.uniform(-0.8, 0.8) * half
        rise = s["height"] * rng.uniform(0.4, 0.8) * (1.0 - 0.5 * (x / half) ** 2)
        _tuft(plant, rng, s.get("tuft", COTTON), (x, -rise / 0.3), rng.uniform(0.7, 1.1))
    return plant


# ---- the edge of a cornfield ----

def _poppy(plant, rng, z, foot, s, lit):
    """Papaver rhoeas: a thin hairy stalk, one or two cut leaves low down; a scarlet cup of four crumpled
    petals with a dark eye, or a nodding hairy bud, or a grey-green seed capsule."""
    stalk = [(70, 100, 50), (120, 140, 80)]
    long = s["height"] * rng.uniform(0.55, 1.05)
    spine, angle = ng._stalk(plant, rng, z, foot, long, 0.004, stalk, 0.15, 0.3, lit)
    ng._stem_leaves(plant, rng, z, spine, angle, {"count": 2, "long": 0.08, "wide": 0.018, "colours": s["leaves"], "from": 0.05, "to": 0.3, "angle": 0.9}, lit)
    top, heading = spine[-1], float(angle[-1])
    what = rng.uniform()
    if what < s.get("buds", 0.15):   # a bud hangs its head
        end = top + _way(heading + rng.choice([-1.0, 1.0]) * 2.4) * 0.02
        plant.line(z, [top, end], 0.004, np.array(stalk[1]) * 0.9)
        plant.disc(z + 1e-5, end, 0.011, np.array((90, 120, 60)) * (0.8 + 0.3 * lit), sides=8, squash=1.4, turn=-heading)
        return
    if what < s.get("buds", 0.15) + s.get("pods", 0.1):
        plant.disc(z + 1e-5, top + np.array([0.0, 0.01]), 0.011, np.array((110, 130, 100)) * (0.8 + 0.3 * lit), sides=8, squash=1.2)
        plant.disc(z + 2e-5, top + np.array([0.0, 0.021]), 0.009, np.array((80, 90, 80)), sides=8, squash=0.35)
        return
    red = np.array(s.get("red", (214, 30, 26)), np.float64)
    size = s.get("flower", 0.045) * rng.uniform(0.8, 1.15)
    face = rng.uniform(0.2, 0.8)
    at = top + np.array([0.0, size * 0.45])
    for k, (dx, dy, tone) in enumerate([(-0.45, 0.1, 0.82), (0.45, 0.1, 0.88), (0.0, 0.25, 0.95), (0.0, -0.05, 1.0)]):
        petal = red * tone * (0.82 + 0.25 * lit) * rng.normal(1.0, 0.04)
        plant.disc(z + 1e-5 * (k + 1), at + np.array([dx, dy]) * size * rng.uniform(0.8, 1.1), size * rng.uniform(0.5, 0.62), petal, sides=8, squash=rng.uniform(0.7, 1.0) * (0.6 + 0.4 * face), turn=rng.uniform(0.0, 3.0))
    plant.disc(z + 6e-5, at + np.array([0.0, size * 0.25 * face]), size * 0.18, (40, 34, 30), sides=7, squash=0.6)


def _cornflower(plant, rng, z, foot, s, lit):
    """Centaurea cyanus: a wiry grey-green stem forking above, thin grey leaves, on each branch a
    ragged head of bright blue florets standing out round a darker eye on a scaly green cup."""
    stalk = [(90, 110, 90), (140, 156, 130)]
    long = s["height"] * rng.uniform(0.55, 1.05)
    spine, angle = ng._stalk(plant, rng, z, foot, long, 0.0035, stalk, 0.15, 0.25, lit)
    ng._stem_leaves(plant, rng, z, spine, angle, {"count": 4, "long": 0.07, "wide": 0.006, "colours": [(70, 90, 76), (120, 140, 120), (170, 186, 166)], "from": 0.1, "to": 0.6, "angle": 0.5}, lit)
    heads = [(spine[-1], float(angle[-1]))]
    for k in range(int(rng.integers(0, 3))):
        at, here = _along(spine, angle, rng.uniform(0.55, 0.85))
        end = at + _way(here + rng.choice([-1.0, 1.0]) * rng.uniform(0.3, 0.6)) * rng.uniform(0.06, 0.14)
        plant.line(z, [at, end], 0.003, np.array(stalk[1]) * 0.85)
        heads.append((end, here))
    blue = [np.array(c, np.float64) for c in s.get("blue", [(40, 80, 210), (70, 110, 230), (30, 60, 180)])]
    for at, here in heads:
        size = s.get("flower", 0.024) * rng.uniform(0.8, 1.2)
        plant.disc(z + 1e-5, at + np.array([0.0, size * 0.3]), size * 0.45, np.array((70, 100, 60)) * (0.8 + 0.3 * lit), sides=7, squash=1.2)
        for j in range(9):
            a = rng.uniform(-1.3, 1.3)
            tone = blue[int(rng.integers(len(blue)))] * (0.75 + 0.35 * lit)
            _ribbon(plant, z + 2e-5 + 1e-6 * j, at + np.array([0.0, size * 0.7]), a, size * rng.uniform(0.8, 1.2), rng.normal(0.0, 0.2), size * 0.5, tone * 0.85, tone, pieces=2, outline="oval")
        plant.disc(z + 4e-5, at + np.array([0.0, size * 0.85]), size * 0.28, (50, 50, 140), sides=6, squash=0.6)


def _mayweed(plant, rng, z, foot, s, lit):
    """Scentless mayweed and ox-eye: a bushy branching stem, feathery leaves, white daisies with yellow eyes."""
    stalk = [(70, 100, 50), (120, 140, 80)]
    long = s["height"] * rng.uniform(0.6, 1.0)
    spine, angle = ng._stalk(plant, rng, z, foot, long, 0.004, stalk, 0.15, 0.2, lit)
    ng._stem_leaves(plant, rng, z, spine, angle, {"count": 6, "long": 0.05, "wide": 0.006, "colours": s["leaves"], "from": 0.05, "to": 0.7, "angle": 0.9}, lit)
    tips = [spine[-1]]
    for k in range(int(rng.integers(1, 4))):
        at, here = _along(spine, angle, rng.uniform(0.5, 0.85))
        end = at + _way(here + rng.choice([-1.0, 1.0]) * rng.uniform(0.3, 0.7)) * rng.uniform(0.05, 0.12)
        plant.line(z, [at, end], 0.003, np.array(stalk[1]) * 0.85)
        tips.append(end)
    for at in tips:
        ng._daisy(plant, rng, z + 1e-4, at, 14, 0.018 * rng.uniform(0.85, 1.15), [(250, 250, 246), (240, 240, 236)], 0.006, [(190, 140, 20), (246, 206, 50)], rng.uniform(0.3, 0.9), lit=lit)


def _ear(plant, rng, z, foot, s, lit):
    """A stalk of the crop behind: a straw stem with a long ear, bearded or not."""
    straw = [np.array(c, np.float64) for c in s.get("straw", [(150, 130, 70), (214, 192, 120)])]
    long = s["height"] * rng.uniform(0.85, 1.05)
    spine, angle = _ribbon(plant, z, foot, rng.normal(0.0, 0.06), long, rng.normal(0.0, 0.1), 0.004, straw[0] * (0.8 + 0.25 * lit), straw[1] * (0.8 + 0.25 * lit), pieces=5, outline="stem")
    ear, ea = _ribbon(plant, z + 1e-5, spine[-1], float(angle[-1]), 0.08, rng.normal(0.0, 0.15), 0.014, straw[0], straw[1] * 1.05, pieces=3, outline="lance")
    if s.get("awns"):
        for k in range(6):
            at, here = _along(ear, ea, rng.uniform(0.2, 1.0))
            plant.line(z + 2e-5, [at, at + _way(here + rng.normal(0.0, 0.25)) * 0.06], 0.0012, straw[1])


_FIELD = {"poppy": _poppy, "cornflower": _cornflower, "mayweed": _mayweed, "ear": _ear}


def meadow(rng: np.random.Generator, spec: dict) -> Plant:
    """The flowery edge of a field or a hay meadow, `across` metres either side of the middle: a sward of
    grass bunches (`grass`, na_ground's _tuft), and among them flowers standing up out of it (`stems`:
    [which of _FIELD, fewest, most, settings]); "ear" is a stalk of the crop itself, behind them."""
    s = _look(spec)
    plant = Plant()
    across, deep = s["across"], s.get("deep", 0.15)
    tufts = int(rng.integers(*s.get("tufts", (6, 9))))
    for k in range(tufts):
        x = ((k + rng.uniform(0.2, 0.8)) / tufts * 2.0 - 1.0) * across
        _tuft(plant, rng, s["grass"], (x, rng.uniform(-deep, deep)), (1.0 - 0.4 * abs(x / across) ** 2) * rng.uniform(0.75, 1.05), shade=0.0)
    for name, fewest, most, told in s["stems"]:
        for _ in range(int(rng.integers(fewest, most + 1))):
            x = np.clip(rng.normal(0.0, 0.5), -0.95, 0.95) * across
            z = rng.uniform(-1.0, 1.0) * deep - (0.1 if name == "ear" else 0.0)
            lit = np.clip(0.62 - 0.2 * x / across + 0.22 * z / deep + rng.normal(0.0, 0.08), 0.0, 1.0)
            size = 1.0 - 0.35 * abs(x / across) ** 2
            _FIELD[name](plant, rng, z, (x, -0.3 * z), {**told, "height": told["height"] * size}, lit)
    return plant


# ---- field crops ----

def rape(rng: np.random.Generator, spec: dict) -> Plant:
    """Oilseed rape seen along the edge of the field: `plants` [fewest, most] crowded plants along `across`
    metres either side of the middle and `deep` toward and away; each a stem `height` high branching in its
    upper part, a few big lobed blue-green leaves low down and small clasping ones up it; on every branch
    end a raceme, the pods (`pods`: how far up it they reach) below and a tight dome of yellow flowers and
    buds on top (`bloom`: how much of the top is still in flower), so the field's top is solid yellow.
    `rosette` paints the low winter plant instead; `ripe` the dry brown pods."""
    s = _look(spec)
    plant = Plant()
    count = int(rng.integers(*s["plants"]))
    across, deep = s["across"], s.get("deep", 0.3)
    leaves = s["leaves"]
    yellow = [np.array(c, np.float64) for c in s.get("flower", [(250, 214, 20), (255, 230, 60), (232, 190, 10)])]
    stalk = [np.array(c, np.float64) for c in s.get("stalk", [(70, 100, 60), (126, 150, 96)])]
    pod = np.array(s.get("pod", (110, 140, 76)), np.float64)
    for n in range(count):
        x0 = ((n + rng.uniform(0.0, 1.0)) / count * 2.0 - 1.0) * across
        z0 = rng.uniform(-1.0, 1.0) * deep
        lit0 = np.clip(0.6 + 0.3 * z0 / deep, 0.2, 1.0)
        dim = 1.0 - 0.25 * np.clip(-z0 / deep, 0.0, 1.0)
        size = (1.0 - 0.4 * abs(x0 / across) ** 3) * rng.uniform(0.85, 1.05)
        if s.get("rosette"):
            for k in range(int(rng.integers(6, 10))):
                side = rng.choice([-1.0, 1.0])
                here = np.clip(lit0 + rng.normal(0.0, 0.15), 0.0, 1.0)
                _ribbon(plant, z0 + rng.normal(0.0, 0.03), (x0, -0.3 * z0), side * rng.uniform(0.2, 1.1), s["height"] * rng.uniform(0.6, 1.1) * size, side * rng.uniform(0.2, 0.9), 0.07,
                        _tones(leaves, here * 0.4) * dim, _tones(leaves, 0.3 + 0.7 * here) * dim, pieces=5, outline="oval", rib=_tones(leaves, 0.85))
            continue
        long = s["height"] * size
        spine, angle = _ribbon(plant, z0, (x0, -0.3 * z0), rng.normal(0.0, 0.06), long * rng.uniform(0.75, 0.9), rng.normal(0.0, 0.08), 0.009, stalk[0] * dim, stalk[1] * dim, pieces=6, outline="stem")
        for k in range(int(rng.integers(2, 4))):   # the big lower leaves
            at, here = _along(spine, angle, rng.uniform(0.05, 0.3))
            side = rng.choice([-1.0, 1.0])
            tone = np.clip(lit0 + rng.normal(0.0, 0.12), 0.0, 1.0)
            _ribbon(plant, z0 + 1e-5 * k, at, here + side * rng.uniform(0.6, 1.1), s.get("leaf", 0.2) * rng.uniform(0.6, 1.1), side * rng.uniform(0.3, 0.8), s.get("leaf", 0.2) * 0.4,
                    _tones(leaves, tone * 0.4) * dim, _tones(leaves, 0.3 + 0.7 * tone) * dim, pieces=4, outline="oval", rib=_tones(leaves, 0.8) * dim)
        for k in range(int(s.get("stem_leaves", 4))):   # the small clasping leaves up the stem, blue-green
            at, here = _along(spine, angle, rng.uniform(0.3, 0.8))
            side = rng.choice([-1.0, 1.0])
            tone = np.clip(lit0 + rng.normal(0.0, 0.12), 0.0, 1.0)
            _ribbon(plant, z0 + 1e-4 + 1e-5 * k, at, here + side * rng.uniform(0.4, 0.9), s.get("leaf", 0.2) * rng.uniform(0.35, 0.6), side * rng.uniform(0.2, 0.6), s.get("leaf", 0.2) * 0.22,
                    _tones(leaves, tone * 0.4) * dim, _tones(leaves, 0.3 + 0.7 * tone) * dim, pieces=3, outline="lance")
        tips = [(spine[-1], float(angle[-1]))]
        for k in range(int(rng.integers(3, 7))):   # the branches, from the upper half, reaching up to about the main top
            at, here = _along(spine, angle, rng.uniform(0.4, 0.9))
            side = rng.choice([-1.0, 1.0])
            reach = long - at[1] - 0.3 * z0
            b, ba = _ribbon(plant, z0 + 1e-4, at, here + side * rng.uniform(0.25, 0.55), max(reach, 0.08) * rng.uniform(0.85, 1.1), -side * rng.uniform(0.1, 0.4), 0.004, stalk[0] * dim, stalk[1] * dim, pieces=4, outline="stem")
            tips.append((b[-1], float(ba[-1])))
        for tip, heading in tips:
            raceme = s.get("raceme", 0.22) * rng.uniform(0.7, 1.1)
            r, ra = _ribbon(plant, z0 + 2e-4, tip, heading, raceme, rng.normal(0.0, 0.2), 0.003, stalk[1] * dim, stalk[1] * dim, pieces=3, outline="stem")
            for j in range(int(s.get("pod_count", 12))):   # pods standing off the raceme
                t = rng.uniform(0.0, s.get("pods", 0.6))
                at, here = _along(r, ra, t)
                way = here + rng.choice([-1.0, 1.0]) * rng.uniform(0.3, 0.8)
                plant.line(z0 + 3e-4, [at, at + _way(way) * s.get("pod_long", 0.05) * rng.uniform(0.7, 1.1)], 0.003, pod * (0.75 + 0.35 * lit0) * dim * rng.normal(1.0, 0.05))
            if s.get("bloom", 1.0) <= 0.0:
                continue
            top, _ = _along(r, ra, 1.0)
            spread = s.get("head", 0.05) * s.get("bloom", 1.0) ** 0.5
            for j in range(int(s.get("florets", 22) * s.get("bloom", 1.0)) + 3):
                off = rng.normal(0.0, 1.0, 2) * np.array([spread * 0.6, spread * 0.35])
                off[1] = -abs(off[1]) * 1.3 + spread * 0.25
                here = np.clip(lit0 + 0.6 * off[1] / spread - 0.3 * off[0] / spread + rng.normal(0.0, 0.15), 0.0, 1.0)
                tone = yellow[int(rng.integers(len(yellow)))] * (0.68 + 0.38 * here) * dim
                plant.disc(z0 + 4e-4 + 1e-7 * j, top + off, s.get("floret", 0.011) * rng.uniform(0.7, 1.2), tone, sides=6, squash=rng.uniform(0.7, 1.0), turn=rng.uniform(0.0, 3.0))
    return plant


def sunflower(rng: np.random.Generator, spec: dict) -> Plant:
    """A few plants of a sunflower field, seen from its edge: `plants` [fewest, most] along `across` metres;
    each one stout bristly stem `height` metres, big rough heart-shaped leaves on long stalks all the way up,
    hanging more the older they are, and one heavy head at the top that the stem's neck bends over (`nod`,
    radians), a ring of golden rays round a broad dark disc (`face`: how much of its face is seen). `ripe`
    heads have shed their rays and hang down brown-backed; `dead` plants are black-brown, leaves shrivelled."""
    s = _look(spec)
    plant = Plant()
    count = int(rng.integers(*s["plants"]))
    across, deep = s["across"], s.get("deep", 0.2)
    leaves = s["leaves"]
    stalk = [np.array(c, np.float64) for c in s.get("stalk", [(70, 100, 50), (130, 150, 90)])]
    side_to = 1.0 if spec.get("number", 0) % 2 == 0 else -1.0   # a field's heads all face the same way
    for n in range(count):
        x0 = ((n + rng.uniform(0.3, 0.7)) / count * 2.0 - 1.0) * across
        z0 = rng.uniform(-1.0, 1.0) * deep
        lit = np.clip(0.6 + 0.3 * z0 / max(deep, 1e-6) + rng.normal(0.0, 0.06), 0.2, 1.0)
        long = s["height"] * rng.uniform(0.82, 1.06)
        nod = s.get("nod", 0.6) * rng.uniform(0.7, 1.2)
        spine, angle = _ribbon(plant, z0, (x0, -0.3 * z0), rng.normal(0.0, 0.03), long, side_to * nod, s.get("thick", 0.032), stalk[0] * (0.8 + 0.2 * lit), stalk[1] * (0.8 + 0.2 * lit),
                               pieces=10, outline="stem", power=4.0)
        joints = int(s.get("leaves_up", 14) * rng.uniform(0.85, 1.1))
        side = rng.choice([-1.0, 1.0])
        for k in range(joints):
            share = 0.06 + 0.8 * (k + rng.uniform(-0.3, 0.3)) / joints
            at, heading = _along(spine, angle, share)
            side = -side
            size = s.get("leaf", 0.28) * (0.6 + 0.6 * np.sin(np.pi * min(share * 1.2, 1.0))) * rng.uniform(0.8, 1.1)
            here = np.clip(lit + 0.25 * share - 0.15 * side + rng.normal(0.0, 0.1), 0.0, 1.0)
            colours = s.get("old", leaves) if share < s.get("withered", 0.2) else leaves
            seen = rng.uniform(0.5, 1.0)
            petiole = size * 0.5
            hang = s.get("hang", 0.6) * (1.3 - share)
            p_end = at + _way(heading + side * rng.uniform(0.7, 1.1)) * petiole * seen
            plant.line(z0 + 1e-5, [at, p_end], 0.006, stalk[1] * 0.85)
            _ribbon(plant, z0 + (2e-5 if side > 0 else -2e-5) + 1e-6 * k, p_end, heading + side * (1.0 + hang * rng.uniform(0.6, 1.3)), size * seen, side * rng.uniform(0.3, 0.9) * hang, size * 0.85 * s.get("leaf_wide", 1.0),
                    _tones(colours, 0.2 + here * 0.5), _tones(colours, 0.3 + here * 0.6) * rng.normal(1.0, 0.04), pieces=10, outline="heart", rib=_tones(colours, 0.3 + 0.55 * here))
        tip, heading = spine[-1], float(angle[-1])
        r = s.get("head", 0.13) * rng.uniform(0.8, 1.15)
        face = s.get("face", 0.5) * rng.uniform(0.7, 1.2)
        way = _way(heading)
        centre = tip + way * r * 0.35
        across_head = np.array([way[1], -way[0]])
        turn = -np.arctan2(across_head[1], across_head[0])
        back = np.array(s.get("back", (80, 110, 50)), np.float64) * (0.7 + 0.3 * lit)
        plant.disc(z0 - 1e-4, centre - way * r * 0.12, r * 1.02, back, sides=18, squash=0.55 + 0.4 * face, turn=turn)   # the green back and bracts
        for j in range(14):   # the bracts' points round the back
            a = 2.0 * np.pi * j / 14
            point = centre - way * r * 0.12 + across_head * np.cos(a) * r * 0.98 + way * np.sin(a) * r * (0.55 + 0.4 * face) * 0.98
            plant.disc(z0 - 2e-4, point, r * 0.08, back * 0.85, sides=4, squash=1.8, turn=a)
        if s.get("rays", True):
            rays = [np.array(c, np.float64) for c in s["flower"]]
            for j in range(26):
                a = 2.0 * np.pi * (j + rng.uniform(0.0, 0.5)) / 26
                out = across_head * np.cos(a) + way * np.sin(a) * (0.5 + 0.45 * face)
                tone = rays[int(rng.integers(len(rays)))] * (0.75 + 0.3 * lit) * rng.normal(1.0, 0.04)
                start = centre + out * r * 0.62
                _ribbon(plant, z0 + 1e-4 + 1e-6 * j, start, np.arctan2(out[0], out[1]), r * 0.55 * np.hypot(*out) * rng.uniform(0.8, 1.1) + r * 0.08, rng.normal(0.0, 0.2), r * 0.2, tone * 0.9, tone, pieces=2, outline="lance")
        disc = [np.array(c, np.float64) for c in s.get("disc", [(60, 40, 20), (110, 76, 34)])]
        if face > 0.2:
            plant.disc(z0 + 3e-4, centre, r * 0.66, disc[0] * (0.8 + 0.2 * lit), sides=16, squash=0.45 + 0.5 * face, turn=turn)
            plant.disc(z0 + 4e-4, centre + way * r * 0.08 - across_head * r * 0.06, r * 0.4, disc[1] * (0.8 + 0.2 * lit), sides=14, squash=0.45 + 0.5 * face, turn=turn)
    return plant


def crop(rng: np.random.Generator, spec: dict) -> Plant:
    """A stretch of a row crop seen across the rows: `plants` [fewest, most] plants along `across` metres in
    the near row, the next row behind it a little dimmer (`rows`), each on its earthed-up `ridge` (its
    height, and the soil's colour) when the crop has one. `form` "beet": a rosette of big glossy spoon
    leaves on pale stalks, arching up and out; "potato": a bushy haulm of stems carrying leaves of paired
    oval leaflets, with clusters of small white or lilac flowers on top; `dying` lets it yellow and slump."""
    s = _look(spec)
    plant = Plant()
    across = s["across"]
    leaves = s["leaves"]
    for row in range(s.get("rows", 2)):
        z_row = -row * s.get("apart", 0.5)
        dim = 1.0 - 0.18 * row
        ridge = s.get("ridge")
        if ridge:
            xs = np.linspace(-across * 1.08, across * 1.08, 24)
            top = ridge[0] * (0.85 + 0.15 * np.cos(xs * 7.0 + row)) * (1.0 - (np.abs(xs) / (across * 1.1)) ** 6)
            soil = np.array(ridge[1], np.float64) * dim
            pts = np.concatenate([np.stack([xs, top - 0.3 * z_row], axis=1), [[across * 1.08, -0.3 * z_row - 0.01], [-across * 1.08, -0.3 * z_row - 0.01]]])
            plant.polygon(z_row - 0.05, pts, soil)
            for k in range(30):   # clods on the ridge
                x = rng.uniform(-1.0, 1.0) * across
                plant.disc(z_row - 0.04, (x, ridge[0] * rng.uniform(0.3, 0.95) - 0.3 * z_row), rng.uniform(0.01, 0.025), soil * rng.uniform(0.8, 1.2), sides=6, squash=0.6)
        lift = (ridge[0] * 0.85 if ridge else 0.0)
        count = int(rng.integers(*s["plants"]))
        for n in range(count):
            x0 = ((n + rng.uniform(0.3, 0.7)) / count * 2.0 - 1.0) * across + (0.5 / count * across if row else 0.0)
            z0 = z_row + rng.normal(0.0, 0.04)
            foot = np.array([x0, lift - 0.3 * z0])
            size = (1.0 - 0.3 * abs(x0 / across) ** 4) * rng.uniform(0.8, 1.05)
            lit0 = np.clip(0.62 - 0.1 * row + rng.normal(0.0, 0.05), 0.2, 1.0)
            if s["form"] == "beet":
                for k in range(int(rng.integers(*s.get("leaf_count", (10, 15))))):
                    side = rng.choice([-1.0, 1.0])
                    out = rng.uniform(0.1, 1.2) * s.get("splay", 1.0)
                    here = np.clip(lit0 + 0.2 * (1.0 - out) - 0.1 * side + rng.normal(0.0, 0.12), 0.0, 1.0)
                    z = z0 + rng.uniform(-0.08, 0.08)
                    long = s["height"] * size * rng.uniform(0.75, 1.1)
                    stalk, sa = _ribbon(plant, z, foot, side * out, long * 0.35, side * 0.1, 0.012, np.array((180, 186, 140)) * dim, np.array((150, 170, 110)) * dim, pieces=2, outline="stem")
                    colours = s.get("yellow", leaves) if rng.uniform() < s.get("yellowed", 0.08) * (1.0 + out) else leaves
                    _ribbon(plant, z + 1e-5, stalk[-1], float(sa[-1]), long * 0.75, side * rng.uniform(0.2, 0.9) * s.get("droop", 1.0), s.get("leaf_wide", 0.11) * rng.uniform(0.75, 1.1),
                            _tones(colours, here * 0.4) * dim, _tones(colours, 0.35 + 0.65 * here) * dim, pieces=5, outline="oval", rib=_tones(colours, 0.9) * dim)
                continue
            # potato: a bushy haulm
            dying = s.get("dying", 0.0)
            tips = []
            for k in range(int(rng.integers(*s.get("stems", (4, 7))))):
                side = rng.choice([-1.0, 1.0])
                lean = side * rng.uniform(0.0, 0.7) * (1.0 + dying)
                spine, angle = _ribbon(plant, z0 + rng.normal(0.0, 0.05), foot, lean, s["height"] * size * rng.uniform(0.6, 1.0), side * rng.uniform(0.1, 0.6) * (1.0 + 2.0 * dying), 0.008,
                                       np.array((70, 90, 50)) * dim, np.array((110, 130, 70)) * dim, pieces=4, outline="stem")
                tips.append((spine[-1], float(angle[-1])))
                for j in range(int(rng.integers(4, 7))):   # compound leaves: a stalk with pairs of oval leaflets
                    at, here = _along(spine, angle, rng.uniform(0.15, 1.0))
                    way = here + rng.choice([-1.0, 1.0]) * rng.uniform(0.5, 1.3)
                    reach = s.get("leaf", 0.18) * rng.uniform(0.7, 1.1)
                    z = z0 + rng.normal(0.0, 0.08)
                    tone = np.clip(lit0 + 0.3 * (at[1] / s["height"]) + rng.normal(0.0, 0.12), 0.0, 1.0)
                    colours = s.get("yellow", leaves) if rng.uniform() < dying else leaves
                    end = at + _way(way) * reach
                    plant.line(z, [at, end], 0.004, _tones(colours, 0.3) * dim)
                    for q in range(4):
                        t = 0.3 + 0.7 * q / 3
                        place = at + (end - at) * t
                        for sgn in ((-1.0, 1.0) if q < 3 else (0.0,)):
                            leaflet = place + np.array([np.cos(way), -np.sin(way)]) * sgn * reach * 0.16
                            plant.disc(z + 1e-5 * q, leaflet, reach * 0.13 * rng.uniform(0.8, 1.15), _tones(colours, np.clip(tone + rng.normal(0.0, 0.1), 0.0, 1.0)) * dim, sides=7, squash=0.65, turn=-way + rng.normal(0.0, 0.3))
            if s.get("flowers") and dying < 0.3:
                colour = np.array(s["flowers"], np.float64)
                for tip, heading in tips:
                    if rng.uniform() < 0.6:
                        for j in range(int(rng.integers(3, 7))):
                            at = tip + _way(heading) * 0.03 + rng.normal(0.0, 0.025, 2)
                            plant.disc(z0 + 0.12, at, 0.013, colour * dim * rng.uniform(0.85, 1.0), sides=5)
                            plant.disc(z0 + 0.12 + 1e-5, at, 0.004, (236, 200, 40), sides=5)
    return plant


# ---- vineyard ----

def _vine_leaf(plant, rng, z, at, size, colours, lit):
    """A vine leaf seen at a slant: five rounded lobes round a heart-shaped base."""
    turn = rng.uniform(0.0, 2.0 * np.pi)
    tilt = rng.uniform(0.45, 1.0)
    tone = _tones(colours, lit)
    plant.disc(z, at, size * 0.55, tone * 0.9, sides=8, squash=tilt, turn=turn)
    for k in range(5):
        a = turn + (k - 2) * 0.75 + np.pi * 0.5
        off = np.array([np.cos(a), np.sin(a) * tilt]) * size * 0.42
        plant.disc(z + 1e-6 * (k + 1), at + off, size * 0.34, tone * rng.uniform(0.92, 1.06), sides=7, squash=0.85)


def vines(rng: np.random.Generator, spec: dict) -> Plant:
    """A stretch of a vineyard row seen along its side, `across` metres either side of the middle: vines
    every `apart` metres, each a gnarled old stock and its arm along the fruiting wire; in a `trained`
    row, posts every few vines carrying the wires, the year's shoots tied up between them into a leafy
    curtain to `height` with bunches hanging under it (`grapes`: their colour), the tops of the shoots
    flopping over; unwired bush vines (gobelet) are free-standing goblets of shoots. `bare` is winter:
    the stocks, arms and a few pruned spurs only; `colours` the leaves (gold and red in autumn)."""
    s = _look(spec)
    plant = Plant()
    across, apart = s["across"], s.get("apart", 1.0)
    trained = s.get("trained", True)
    leaves = s["colours"]
    bark = [np.array(c, np.float64) for c in s.get("bark", [(56, 44, 36), (104, 86, 70)])]
    post = np.array(s.get("post", (120, 112, 100)), np.float64)
    wire_y = s.get("wire", 0.65)
    high = s.get("height", 1.7)
    if trained:
        xs = np.arange(-across, across + 1e-6, s.get("posts", 5.0) * apart * 0.5)
        if len(xs) < 2:
            xs = np.array([-across, across])
        for k, x in enumerate(xs):
            lean = rng.normal(0.0, 0.025)
            top = np.array([x + lean * high, s.get("post_high", 1.8)])
            plant.polygon(-0.02, [(x - 0.035, -0.02), (x + 0.035, -0.02), top + (0.03, 0.0), top - (0.03, 0.0)], post * rng.uniform(0.85, 1.05))
            plant.line(-0.019, [(x + 0.015, 0.0), top + (0.012, -0.02)], 0.012, np.minimum(post * 1.2, 255))
        for y in s.get("wires", (wire_y, 1.05, 1.45)):
            pts = np.stack([np.linspace(xs[0], xs[-1], 20), y + 0.015 * np.sin(np.linspace(0.0, np.pi * (len(xs) - 1), 20)) - 0.015], axis=1)
            plant.line(0.05, pts, 0.004, (70, 70, 72))
    count = int(round(2.0 * across / apart))
    for n in range(count):
        x = (n + 0.5) / count * 2.0 * across - across + rng.normal(0.0, 0.05)
        z = rng.normal(0.0, 0.03)
        # the stock: thick, twisted and gnarled, bark in shreds
        head = wire_y if trained else s.get("head", 0.45)
        pts = [np.array([x, -0.02])]
        for t in np.linspace(0.2, 1.0, 5):
            pts.append(np.array([x + rng.normal(0.0, 0.022) * (1.0 if t < 1.0 else 0.4), head * t]))
        pts = np.array(pts)
        girth = s.get("girth", 0.07) * rng.uniform(0.8, 1.2)
        plant.line(z, pts, girth, bark[0] * rng.uniform(0.9, 1.1))
        plant.line(z + 1e-5, pts + np.array([-girth * 0.2, 0.0]), girth * 0.4, bark[1] * rng.uniform(0.9, 1.1))
        arms = []
        if trained:
            for side in (-1.0, 1.0):
                if rng.uniform() < s.get("two_arms", 0.6) or side > 0:
                    reach = apart * rng.uniform(0.4, 0.55)
                    arm = np.array([pts[-1], pts[-1] + (side * reach * 0.3, 0.04), pts[-1] + (side * reach, 0.0)])
                    plant.line(z + 2e-5, arm, girth * 0.45, bark[0] * 1.1)
                    arms.append(arm)
        else:   # a goblet: four or five short thick arms spreading up and out from the head
            for k in range(int(rng.integers(4, 6))):
                a = (k / 4.0 - 0.5) * 1.6 + rng.normal(0.0, 0.15)
                end = pts[-1] + _way(a) * rng.uniform(0.18, 0.3)
                arm = np.array([pts[-1], (pts[-1] + end) * 0.5 + rng.normal(0.0, 0.02, 2), end])
                plant.line(z + 2e-5, arm, girth * 0.5, bark[0] * 1.1)
                arms.append(arm)
        # spurs and the year's shoots
        for arm in arms:
            for t in np.linspace(0.2, 1.0, 3 if trained else 1):
                base = arm[0] + (arm[-1] - arm[0]) * t if trained else arm[-1]
                if s.get("bare"):
                    plant.line(z + 3e-5, [base, base + _way(rng.normal(0.0, 0.4)) * rng.uniform(0.05, 0.12)], 0.012, bark[1])
                    if rng.uniform() < s.get("canes", 0.0):   # unpruned canes, long and whippy
                        _ribbon(plant, z + 3e-5, base, rng.normal(0.0, 0.5), rng.uniform(0.5, 1.0), rng.normal(0.0, 0.6), 0.009, bark[0], bark[1] * 1.15, pieces=4, outline="stem")
                    continue
                for k in range(int(rng.integers(*s.get("shoots", (2, 4))))):
                    zz = z + rng.normal(0.0, 0.12)
                    if trained:
                        long = (high - base[1]) * rng.uniform(0.75, 1.15)
                        lean, bend = rng.normal(0.0, 0.12), rng.choice([-1.0, 1.0]) * rng.uniform(0.0, 1.8) * (rng.uniform() < 0.4)
                    else:
                        long = s.get("shoot", 0.8) * rng.uniform(0.6, 1.1)
                        lean, bend = np.arctan2(*(arm[-1] - arm[0])) * 1.1, rng.normal(0.0, 1.2)
                    shoot, sa = _ribbon(plant, zz, base, lean, long, bend, 0.008, np.array((110, 96, 60)), np.array((130, 140, 70)), pieces=6, outline="stem", power=2.5)
                    step = s.get("step", 0.05)
                    for j in range(int(long / step)):
                        at, here = _along(shoot, sa, (j + rng.uniform(0.2, 0.9)) * step / long)
                        side = rng.choice([-1.0, 1.0])
                        place = at + _way(here + side * rng.uniform(0.6, 1.4)) * rng.uniform(0.04, 0.09)
                        lit = np.clip(0.4 + 0.4 * (at[1] / high) + 0.3 * (zz / 0.12) * 0.5 + rng.normal(0.0, 0.15), 0.0, 1.0)
                        colours = s.get("odd", leaves) if rng.uniform() < s.get("odd_share", 0.0) else leaves
                        _vine_leaf(plant, rng, zz + 1e-4 + 1e-6 * j, place, s.get("leaf", 0.075) * rng.uniform(0.75, 1.2), colours, lit)
                    grapes = s.get("grapes")
                    if grapes and rng.uniform() < s.get("bunches", 0.7):
                        at, _ = _along(shoot, sa, rng.uniform(0.08, 0.25))
                        colour = np.array(grapes, np.float64)
                        _bunch(plant, rng, zz + 0.2, at + (rng.normal(0.0, 0.03), -0.02), colour)
    return plant


def _bunch(plant, rng, z, top, colour):
    """A hanging bunch of grapes: berries crowded in a cone that narrows downward, bloom-dusted and lit from above."""
    long = rng.uniform(0.12, 0.2)
    for j in range(40):
        t = rng.uniform(0.0, 1.0) ** 0.8
        w = 0.05 * (1.0 - 0.8 * t)
        p = np.asarray(top) + np.array([rng.uniform(-1.0, 1.0) * w, -t * long])
        lit = np.clip(0.8 - 0.6 * t + rng.normal(0.0, 0.15) - 2.0 * (p[0] - top[0]), 0.2, 1.1)
        plant.disc(z + 1e-6 * j, p, 0.011, colour * (0.6 + 0.45 * lit), sides=7)
        if lit > 0.8:
            plant.disc(z + 1e-6 * j + 5e-7, p + (-0.003, 0.003), 0.003, np.minimum(colour * 1.5 + 50, 255), sides=5)


# ---- lavender ----

def lavender(rng: np.random.Generator, spec: dict) -> Plant:
    """Lavandin standing in a field row: `bushes` [fewest, most] along `across` metres, each a woody base
    under a shaggy heap of narrow grey-green leaves (`leafy` metres high), and out of it a fan of long bare
    flower stalks, hundreds of them (`stalks`), each ending in a slim spike of `flower` florets, reaching
    out to `height`: the outline is a soft, uneven fan of wands, never a clipped ball. `flower` None is the
    plant out of flower; `faded` the grey-violet after the bloom."""
    s = _look(spec)
    plant = Plant()
    count = int(rng.integers(*s["bushes"]))
    across = s["across"]
    leaves = s["leaves"]
    for n in range(count):
        x0 = ((n + rng.uniform(0.35, 0.65)) / count * 2.0 - 1.0) * across if count > 1 else 0.0
        z0 = rng.normal(0.0, 0.05)
        size = rng.uniform(0.85, 1.08)
        half = s.get("wide", 1.0) * 0.5 * size
        leafy = s.get("leafy", 0.42) * size
        # the leaf heap: short narrow leaves on shoots all over a lumpy mound, lit from the upper left
        lumps = [(x0 + rng.uniform(-0.55, 0.55) * half, rng.uniform(0.6, 1.0), rng.uniform(0.35, 0.6) * half) for _ in range(5)]
        for k in range(int(s.get("leaves_count", 1800) * size)):
            cx, ch, cr = lumps[int(rng.integers(len(lumps)))]
            a = rng.uniform(0.05, np.pi - 0.05)
            b = rng.uniform(-1.0, 1.0)
            r = np.sqrt(rng.uniform(0.3, 1.0))
            x = cx + np.cos(a) * cr * r * 1.6
            y = np.sin(a) * leafy * ch * r * np.sqrt(1.0 - 0.5 * b * b)
            z = z0 + b * half * 0.6
            lit = np.clip(0.3 + 0.5 * np.sin(a) * r - 0.3 * np.cos(a) + 0.25 * b + rng.normal(0.0, 0.12), 0.0, 1.0) * (0.5 + 0.5 * y / leafy)
            way = np.arctan2(np.cos(a), np.sin(a)) + rng.normal(0.0, 0.5)
            p = np.array([x, y - 0.3 * (z - z0)])
            plant.line(z, [p, p + _way(way) * rng.uniform(0.025, 0.045)], 0.006, _tones(leaves, lit) * rng.normal(1.0, 0.05))
        flower = s.get("flower")
        stalk = np.array(s.get("stalk", (120, 136, 100)), np.float64)
        for k in range(int(s.get("stalks", 260) * size)):
            a = float(np.clip(rng.normal(0.0, 0.5), -1.05, 1.05))   # leaning out from upright, the outer ones most
            b = rng.uniform(-1.0, 1.0)
            start = np.array([x0 + np.sin(a) * half * s.get("base", 0.35) + rng.normal(0.0, 0.05), leafy * rng.uniform(0.4, 0.85) * np.cos(a)])
            z = z0 + b * half * 0.55
            long = (s["height"] - leafy * 0.6) * rng.uniform(0.75, 1.1) * size
            lit = np.clip(0.55 - 0.4 * np.sin(a) + 0.25 * b + rng.normal(0.0, 0.1), 0.0, 1.0)
            start[1] = max(start[1] - 0.3 * (z - z0), 0.03)
            spine, angle = _ribbon(plant, z + 0.5, start, a * s.get("fan", 1.25), long, a * 0.3 + rng.normal(0.0, 0.1), 0.003, stalk * (0.7 + 0.3 * lit), stalk * (0.8 + 0.3 * lit), pieces=3, outline="stem")
            if flower:
                spike = s.get("spike", 0.07) * rng.uniform(0.7, 1.2)
                tone = np.array(flower[int(rng.integers(len(flower)))], np.float64) * (0.68 + 0.42 * lit)
                _ribbon(plant, z + 0.5 + 1e-5, spine[-1], float(angle[-1]), spike, rng.normal(0.0, 0.1), s.get("spike_wide", 0.014), tone * 0.8, tone, pieces=3, outline="lance")
    return plant


# ---- hay ----

@material(tone=1.0, green=0.3, weather=0.0, ends=0.0, shag=0.0)
def eu_ground_hay(p, own, n, s):
    """Hay or straw: stalks in strokes along the part's own first axis (`ends` > 0: a round bale's flat
    end shows the rolled spiral instead), greener where `green`, gone grey-brown where weathered
    (`weather`, most on the top and the sunny side)."""
    straw = mix(_rgb(206, 176, 104), _rgb(156, 150, 90), s["green"])
    stroke = dabs(own, (0.25, 0.012, 0.012), 1.0)
    fine = dabs(own, (0.08, 0.006, 0.006), 2.0)
    colour = straw * (0.78 + 0.22 * stroke + 0.14 * fine)[:, None]
    radius = np.hypot(own[:, 1], own[:, 2])
    rings = 0.5 + 0.5 * np.sin(radius * 2.0 * np.pi / 0.045 + np.arctan2(own[:, 2], own[:, 1]) * 0.5 + 4.0 * noise(own, 0.2, 3.0))
    end = ramp(np.abs(own[:, 0]), s["ends"], s["ends"] + 0.02) * (s["ends"] != 0.0)
    colour = mix(colour, straw * (0.7 + 0.35 * rings + 0.1 * fine)[:, None], end)
    grey = ramp(n[:, 1] * 0.7 + 0.3 * cloud(p, 0.4, 4.0, 2), 0.6 - s["weather"], 0.9 - s["weather"]) * s["weather"]
    colour = mix(colour, _rgb(120, 110, 90) * (0.85 + 0.3 * stroke)[:, None], np.clip(grey, 0.0, 1.0))
    # a hand-built stack (`shag`): forkfuls laid on in lumps, loose wisps hanging, so its skin is never even
    forkfuls = cloud(p, 0.22, 5.0, 3)
    wisps = dabs(p * np.array([3.0, 0.6, 3.0]), 0.05, 6.0)
    colour = colour * (1.0 + s["shag"] * (0.3 * (forkfuls - 0.5) + 0.12 * (wisps - 0.5)))[:, None]
    return colour * s["tone"][:, None], stroke * 0.01 + fine * 0.006 + rings * end * 0.006 + s["shag"] * (forkfuls * 0.07 + wisps * 0.02)


@material(r=230.0, g=230.0, b=226.0)
def eu_ground_wrap(p, own, n, s):
    """Bale wrap: stretched plastic film in bands spiralling round, glossy where it faces the sky, a crease here and there."""
    colour = np.stack([s["r"], s["g"], s["b"]], axis=1)
    band = dabs(own, (0.05, 0.3, 0.3), 1.0)
    colour = colour * (0.92 + 0.1 * band)[:, None]
    sheen = ramp(n[:, 1] * 0.6 - n[:, 0] * 0.4 + n[:, 2] * 0.3, 0.45, 0.75)
    colour = mix(colour, np.minimum(colour * 1.3 + 40.0, 255.0), sheen * 0.45)
    crease = ramp(noise(own * np.array([4.0, 1.0, 1.0]), 0.12, 2.0), 0.72, 0.78)
    colour = mix(colour, colour * 0.7, crease * 0.5)
    return colour, crease * 0.004


def _bale(solid, rng, x, z, r, long, yaw, look, wrap=None, on=0.0):
    """A round bale lying on its curved side: a short fat cylinder with flat ends (a limb sawn off square at
    both ends, the ends showing the rolled spiral), its axis turned `yaw` from across the picture."""
    way = np.array([np.cos(yaw), 0.0, -np.sin(yaw)])
    r = r * rng.uniform(0.97, 1.02)
    centre = np.array([x, on + r * 0.97, z])
    a, b = centre - way * long * 0.5, centre + way * long * 0.5
    if wrap:
        stuff, settings = eu_ground_wrap, {"r": float(wrap[0]), "g": float(wrap[1]), "b": float(wrap[2])}
        ends = (solid.face(a, frame_along(way), (1.0, 1.0, 1.0), stuff, settings), solid.face(b, frame_along(way), (1.0, 1.0, 1.0), stuff, settings))
    else:
        stuff, settings = eu_ground_hay, {**look, "tone": rng.uniform(0.92, 1.05)}
        ends = tuple(solid.face(e, frame_along(way), (1.0, 1.0, 1.0), stuff, {**settings, "ends": -1.0}) for e in (a, b))
    bulge = r * 1.03   # a bale swells a little in the middle of its length
    solid.limb([a + way * 0.02, centre, b - way * 0.02], [r * 0.97, bulge, r * 0.97], stuff, settings, grounded=on == 0.0, sawn=ends)


def hay(rng: np.random.Generator, spec: dict) -> Solid:
    """Hay in the field. `form` "bales": `count` [fewest, most] round bales `size` metres across lying about
    (some side-on, some end-on, now and then one on another), straw or hay or plastic-wrapped (`wrap`:
    its colour); "stack": the haystack of the Carpathians and the Balkans, hay heaped round a tall pole to
    `height` metres, swelling from a narrower foot to its widest a third of the way up and drawn in to a
    rounded point, weathered grey on its shoulders, the pole standing out of the top and a few sticks
    leant against it to hold it in the wind."""
    s = _look(spec)
    number = spec.get("number", 0)
    solid = Solid(seed=int(rng.integers(1, 10000)), foot=0.015, shadow=0.45)
    look = {"green": s.get("green", 0.3), "weather": s.get("weather", 0.0)}
    if s["form"] == "bales":
        r = s.get("size", 1.4) * 0.5
        fewest, most = s.get("count", (1, 3))
        count = int(rng.integers(fewest, most + 1))
        x = -(count - 1) * r * 1.3
        for k in range(count):
            yaw = rng.choice([rng.uniform(-0.3, 0.3), np.pi * 0.5 + rng.uniform(-0.35, 0.35)]) if k or not s.get("end_on") else np.pi * 0.5 + rng.uniform(-0.3, 0.3)
            long = s.get("long", 1.2) * rng.uniform(0.95, 1.05)
            _bale(solid, rng, x, rng.uniform(-0.5, 0.5), r * rng.uniform(0.95, 1.05), long, yaw, look, s.get("wrap"))
            x += r * rng.uniform(2.2, 3.4)
        if s.get("stacked"):   # one up on the others
            _bale(solid, rng, -r * 0.3, -0.3, r, s.get("long", 1.2), rng.uniform(-0.2, 0.2), look, s.get("wrap"), on=r * 1.55)
        return solid
    high = s["height"] * rng.uniform(0.92, 1.08)
    wide = s.get("wide", 0.45) * high * rng.uniform(0.9, 1.1)
    lean = (1.0 if number % 2 else -1.0) * rng.uniform(0.0, 0.05)
    # the body: a beehive round the pole, narrower at its foot, widest a third of the way up, drawn in to a
    # rounded point; a little lopsided where the wind has leant it
    ys = np.linspace(0.0, 1.0, 12)
    profile = np.where(ys < 0.3, 0.86 + 0.14 * np.sin(ys / 0.3 * np.pi * 0.5), np.cos((ys - 0.3) / 0.7 * np.pi * 0.5) ** 0.75)
    profile = np.maximum(profile, 0.08) * wide * 0.5 * (1.0 + rng.normal(0.0, 0.06, len(ys)))
    spine = np.stack([lean * high * ys ** 1.5 + rng.normal(0.0, 0.01, len(ys)), ys * (high - profile[-1]), np.zeros_like(ys)], axis=1)
    solid.limb(spine, profile, eu_ground_hay, {**look, "tone": 1.0, "shag": 1.0}, grounded=True)
    # loose hay slumped round the foot, raked up against it
    solid.stone((spine[0, 0], 0.0, 0.0), (wide * 0.56, high * 0.1, wide * 0.5), eu_ground_hay, None, [], {**look, "tone": 0.95, "shag": 1.0}, grounded=True)
    solid.stone(spine[-1], (profile[-1] * 1.6, profile[-1] * 1.4, profile[-1] * 1.6), eu_ground_hay, None, [], {**look, "weather": min(look["weather"] + 0.3, 1.0), "tone": 0.92}, grounded=False)
    wood = {"warm": 0.4, "pale": 0.2, "tone": 0.85}
    top = np.array([lean * high * 0.9, high + s.get("pole", 0.7) * rng.uniform(0.8, 1.2), 0.0])
    solid.limb([(0.0, -0.05, 0.0), (lean * high * 0.5, high * 0.6, 0.0), top], 0.05, timber.wood, wood, grounded=True)
    for _ in range(int(rng.integers(*s.get("sticks", (2, 5))))):   # sticks leant against it, weighting the hay down
        a = rng.uniform(-1.3, 1.3) + (0.0 if rng.uniform() < 0.7 else np.pi)
        foot = np.array([np.sin(a) * wide * 0.65, -0.05, np.cos(a) * wide * 0.6])
        tip = np.array([np.sin(a) * wide * 0.05, high * rng.uniform(0.75, 0.95), np.cos(a) * wide * 0.1])
        solid.limb([foot, tip], 0.022, timber.wood, wood, grounded=True)
    if s.get("platform"):   # the stack built up off the wet ground on a bed of branches
        for k in range(5):
            x = (k - 2) * wide * 0.25
            solid.limb([(x, 0.05, -wide * 0.6), (x + rng.normal(0.0, 0.05), 0.05, wide * 0.6)], 0.04, timber.wood, wood, grounded=True)
    return solid


# ---- wayside crosses and shrines ----

FLESH = (226, 196, 170)


def _corpus(build, x, y, arm, look):
    """A carved Christ on the cross, small and painted: head, body, loincloth, arms out along the bar."""
    paint = sg.sa_ground_paint
    build.egg((x, y + 0.02, 0.045), (0.045, 0.055, 0.04), paint, sg._paint_look(look, 0.2))
    build.box((x, y - 0.06, 0.045), (x, y - 0.3, 0.045), 0.08, 0.05, paint, sg._paint_look(look, 0.2))
    build.box((x, y - 0.3, 0.05), (x, y - 0.38, 0.05), 0.095, 0.055, paint, sg._paint_look((240, 238, 230), 0.2))
    build.box((x - 0.02, y - 0.38, 0.045), (x - 0.01, y - 0.62, 0.045), 0.04, 0.04, paint, sg._paint_look(look, 0.2))
    build.box((x + 0.02, y - 0.38, 0.045), (x + 0.01, y - 0.62, 0.045), 0.04, 0.04, paint, sg._paint_look(look, 0.2))
    for side in (-1.0, 1.0):
        build.box((x + side * 0.04, y - 0.08, 0.045), (x + side * arm, y + 0.02, 0.045), 0.035, 0.035, paint, sg._paint_look(look, 0.2))


def cross(rng: np.random.Generator, spec: dict) -> Solid:
    """A wayside cross or shrine `height` metres high. `form` "roofed": the wooden Wegkreuz of the Alps and
    the Catholic east, a tall post and bar under a little gabled roof of boards, the carved Christ painted
    on it, flowers at its foot; "stone": a stone cross on a stepped plinth, lichened; "shrine": a Bildstock,
    a rendered pillar carrying a niche with its picture under a pitched roof and a small iron cross."""
    s = _look(spec)
    number = spec.get("number", 0)
    solid = Solid(seed=int(rng.integers(1, 10000)), foot=0.012, shadow=0.45)
    side = -1.0 if number % 2 else 1.0
    build = jg._Build(solid, turned(about_y=side * rng.uniform(0.25, 0.55)))
    high = s["height"] * rng.uniform(0.93, 1.07)
    form = s["form"]
    paint = sg.sa_ground_paint
    if form == "roofed":
        wood = (timber.wood, {"warm": s.get("warm", 0.6), "pale": 0.1, "tone": s.get("wood_tone", 0.75)})
        g = s.get("girth", 0.12)
        build.box((0.0, -0.05, 0.0), (0.0, high, 0.0), g, g, *wood)
        bar = high * 0.74
        arm = s.get("arm", 0.55)
        build.box((-arm, bar, 0.0), (arm, bar, 0.0), g * 0.9, g * 0.9, *wood)
        roof = s.get("roof", (110, 90, 70))
        span = arm + 0.18
        for k in (-1.0, 1.0):   # the little gabled roof: two sloping boards
            build.box((k * (span + 0.05), high - 0.12, 0.0), (0.0, high + 0.22, 0.0), 0.035, g * 2.4, paint, sg._paint_look(roof, 0.4))
        build.box((-span * 0.95, high - 0.08, -g * 0.7), (span * 0.95, high - 0.08, -g * 0.7), 0.04, 0.03, paint, sg._paint_look(roof, 0.4))   # the board behind
        if s.get("corpus", True):
            _corpus(build, 0.0, bar + 0.06, arm * 0.85, s.get("flesh", FLESH))
        if s.get("plaque"):
            build.box((-0.12, high * 0.45, g * 0.55), (0.12, high * 0.45, g * 0.55), 0.16, 0.015, paint, sg._paint_look(s["plaque"], 0.2))
        if s.get("flowers", 0):
            sg._flowers(build, rng, (0.0, 0.15, 0.2), s["flowers"], 0.12)
        if s.get("fence"):   # a low picket fence round the foot
            for x in np.linspace(-0.45, 0.45, 6):
                for zz in (-0.4, 0.4):
                    build.box((x, -0.03, zz), (x, 0.45, zz), 0.04, 0.025, paint, sg._paint_look(s["fence"], 0.4))
            for zz in (-0.4, 0.4):
                build.box((-0.5, 0.35, zz), (0.5, 0.35, zz), 0.04, 0.025, paint, sg._paint_look(s["fence"], 0.4))
    elif form == "stone":
        stuff = getattr(stone, s.get("stuff", "granite"))
        look = dict(s.get("look", {"lichen": 0.6, "streaks": 0.6}))
        build.box((-0.42, 0.1, 0.0), (0.42, 0.1, 0.0), 0.22, 0.6, stuff, look, grounded=True, round_=0.45)
        build.box((-0.3, 0.3, 0.0), (0.3, 0.3, 0.0), 0.2, 0.44, stuff, look, round_=0.45)
        base = 0.4
        if s.get("pedestal", True):
            build.box((0.0, base - 0.02, 0.0), (0.0, base + 0.55, 0.0), 0.28, 0.28, stuff, look, round_=0.45)
            base += 0.55
        w = s.get("shaft", 0.16)
        build.box((0.0, base - 0.02, 0.0), (0.0, high, 0.0), w, w * 0.8, stuff, look, round_=0.45)
        bar = base + (high - base) * 0.68
        arm = (high - base) * 0.3
        build.box((-arm, bar, 0.0), (arm, bar, 0.0), w, w * 0.8, stuff, look, round_=0.45)
        if s.get("ring"):   # a Celtic ring
            for k in range(12):
                a0, a1 = k / 12 * 2 * np.pi, (k + 1) / 12 * 2 * np.pi
                r = arm * 0.6
                build.box((np.cos(a0) * r, bar + np.sin(a0) * r, -0.01), (np.cos(a1) * r, bar + np.sin(a1) * r, -0.01), w * 0.45, w * 0.6, stuff, look)
        if s.get("flowers", 0):
            sg._flowers(build, rng, (0.0, 0.42, 0.25), s["flowers"], 0.1)
    else:   # a Bildstock
        walls = s.get("walls", (236, 232, 222))
        wear = s.get("wear", 0.35)
        w = s.get("pillar", 0.34)
        build.box((-w * 0.75, 0.08, 0.0), (w * 0.75, 0.08, 0.0), 0.18, w * 1.5, paint, sg._paint_look(walls, wear), grounded=True, round_=0.45)
        top = high * 0.62
        build.box((0.0, 0.0, 0.0), (0.0, top, 0.0), w, w, paint, sg._paint_look(walls, wear), round_=0.45)
        niche = s.get("niche", 0.5)
        build.box((0.0, top - 0.02, 0.0), (0.0, top + niche, 0.0), w * 1.5, w * 1.4, paint, sg._paint_look(walls, wear), round_=0.45)
        build.box((-w * 0.4, top + niche * 0.45, w * 0.72), (w * 0.4, top + niche * 0.45, w * 0.72), niche * 0.72, 0.03, paint, sg._paint_look((50, 44, 46), 0.0))   # the niche, dark inside
        build.box((-w * 0.22, top + niche * 0.42, w * 0.75), (w * 0.22, top + niche * 0.42, w * 0.75), niche * 0.48, 0.02, paint, sg._paint_look(s.get("picture", (70, 90, 170)), 0.0))   # its picture
        roof = s.get("roof", (150, 60, 44))
        ridge = top + niche + w * 0.55
        for k in (-1.0, 1.0):
            build.box((k * w * 1.0, top + niche - 0.02, 0.0), (0.0, ridge, 0.0), 0.04, w * 1.75, paint, sg._paint_look(roof, 0.4))
        iron = (40, 38, 36)
        build.box((0.0, ridge - 0.02, 0.0), (0.0, ridge + 0.32, 0.0), 0.022, 0.022, paint, sg._paint_look(iron, 0.0))
        build.box((-0.09, ridge + 0.22, 0.0), (0.09, ridge + 0.22, 0.0), 0.022, 0.022, paint, sg._paint_look(iron, 0.0))
        if s.get("flowers", 0):
            sg._flowers(build, rng, (0.0, 0.32, w * 0.9), s["flowers"], 0.1)
    return solid


KINDS = {
    # ---- steppe ----
    # Stipa pennata and S. capillata: a tight tuft of fine grey-green rolled leaves, and above it in late spring and summer the silky
    # feather awns that stream off sideways in the wind, so the steppe goes silver
    "feather_grass": ("eu_ground_stipa", "S", 6, {
        "height": 0.4, "blades": 380, "foot": 0.08, "splay": 0.6, "droop": 0.9, "power": 1.5, "wide": 0.0035, "colours": STIPA, "dry": (206, 196, 150), "dry_share": 0.3,
        "flat": 0.15, "ruffle": 0.2, "least": 0.5, "thatch": [30, (150, 140, 110)],
        "culms": (18, 28), "culm": 0.42, "feather": 0.3, "wind": 0.7,
        "looks": [
            {},
            {"wind": 1.2, "culms": (24, 34)},
            {"tufts": (2, 3), "across": 0.22, "culms": (12, 18), "feather": 0.26},
            {"height": 0.32, "culms": (10, 14), "culm": 0.36, "wind": 0.3},
            {"colours": STIPA_DRY, "dry_share": 0.5, "plume": (214, 206, 180), "culms": (20, 26), "feather": 0.28, "wind": 1.0, "stalk": (196, 180, 130)},   # high summer, gone straw
            {"colours": STIPA_DRY, "dry_share": 0.6, "bare": True, "culms": (14, 20), "culm": 0.5},                                                          # S. capillata: hair-like awns, no feathers
        ]}),
    # Festuca valesiaca: the matrix of the steppe, a low dense grey-green cushion of hair-fine leaves, thin culms with small narrow panicles
    "steppe_fescue": ("grass", "S", 6, {
        "tufts": (3, 5), "across": 0.32, "deep": 0.1, "ends": 0.35, "vary": 0.3,
        "height": 0.15, "blades": 360, "foot": 0.06, "splay": 0.8, "droop": 0.9, "power": 1.6, "wide": 0.0025, "colours": FESCUE, "dry": (196, 186, 146), "dry_share": 0.3,
        "flat": 0.2, "ruffle": 0.25, "least": 0.5, "thatch": [24, (146, 140, 116)],
        "culms": {"count": 14, "height": 0.32, "least": 0.65, "splay": 0.45, "lean": 0.1, "bend": 0.15, "wide": 0.002, "colours": [(130, 130, 100), (196, 186, 140)],
                  "head": {"kind": "panicle", "colour": (118, 104, 100), "long": 0.05, "wide": 0.006, "branches": 4, "open": 0.3, "spikelets": 2, "share": 0.9}},
        "looks": [
            {},
            {"tufts": (4, 6), "across": 0.4, "culms": {"count": 22, "height": 0.36}},
            {"colours": FESCUE_DRY, "dry_share": 0.5, "culms": {"count": 18, "colours": [(170, 156, 110), (220, 206, 160)], "head": {"colour": (160, 144, 110)}}},
            {"tufts": (2, 3), "across": 0.2, "height": 0.12, "culms": {"count": 4}},
            {"height": 0.18, "blades": 420, "culms": {"count": 10, "height": 0.3}, "tilt": 0.2},
            {"colours": FESCUE_DRY, "dry_share": 0.6, "tufts": (4, 5), "across": 0.36, "height": 0.13, "culms": {"count": 0}},       # grazed, cured
        ]}),
    # Macrochloa tenacissima: a dense stiff fountain of long rolled grey-green leaves, waist high, a skirt of dead straw; in spring tall
    # culms carry long narrow straw panicles above it
    "esparto": ("grass", "S", 6, {
        "height": 0.95, "blades": 900, "foot": 0.2, "splay": 0.7, "droop": 0.55, "power": 1.8, "wide": 0.0045, "colours": ESPARTO, "dry": (204, 190, 140), "dry_share": 0.35,
        "flat": 0.12, "ruffle": 0.14, "least": 0.45, "thatch": [80, (150, 136, 104)],
        "culms": {"count": 14, "height": 1.45, "least": 0.7, "splay": 0.35, "lean": 0.07, "bend": 0.1, "wide": 0.004, "colours": [(150, 136, 96), (210, 196, 150)],
                  "head": {"kind": "spike", "colour": (204, 188, 140), "long": 0.3, "wide": 0.012, "awns": 10, "share": 0.9}},
        "looks": [
            {},
            {"culms": {"count": 0}},
            {"height": 1.1, "foot": 0.26, "blades": 1100, "culms": {"count": 24, "height": 1.7}},
            {"colours": ESPARTO_DRY, "dry_share": 0.55, "culms": {"count": 6}},
            {"height": 0.7, "foot": 0.16, "blades": 700, "culms": {"count": 4, "height": 1.1}},
            {"tufts": (2, 2), "across": 0.32, "deep": 0.08, "ends": 0.2, "vary": 0.3, "blades": 650, "culms": {"count": 8}},
        ]}),
    # ---- Atlantic moor ----
    # Molinia caerulea: a tussock on a pedestal of old leaf bases, soft arching leaves, tall stiff culms with narrow dark purple panicles;
    # bleached to pale straw all winter (the "white moor")
    "purple_moor_grass": ("grass", "S", 6, {
        "height": 0.55, "blades": 800, "foot": 0.18, "splay": 0.8, "droop": 1.1, "power": 1.5, "wide": 0.006, "colours": MOLINIA, "dry": (200, 184, 130), "dry_share": 0.2, "ruffle": 0.2, "least": 0.45,
        "mound": [0.3, [(70, 56, 40), (120, 100, 70), (166, 146, 106)]],
        "culms": {"count": 24, "height": 0.9, "least": 0.7, "splay": 0.35, "lean": 0.08, "bend": 0.15, "wide": 0.0035, "colours": [(110, 110, 70), (170, 150, 110)],
                  "head": {"kind": "spike", "colour": (96, 64, 84), "long": 0.16, "wide": 0.012, "share": 0.95}},
        "looks": [
            {},
            {"height": 0.6, "foot": 0.22, "blades": 950, "culms": {"count": 34, "height": 1.05}},
            {"colours": MOLINIA_AUTUMN, "dry": (226, 196, 130), "dry_share": 0.4, "culms": {"colours": [(150, 120, 70), (210, 180, 120)], "head": {"colour": (150, 110, 80)}}},
            {"colours": MOLINIA_WINTER, "dry": (236, 228, 196), "dry_share": 0.6, "droop": 1.5, "culms": {"count": 10, "colours": [(170, 150, 110), (226, 214, 176)], "head": {"colour": (200, 186, 150)}}},   # the white moor
            {"tufts": (2, 3), "across": 0.3, "deep": 0.1, "ends": 0.2, "vary": 0.3, "blades": 600, "culms": {"count": 14}},
            {"height": 0.4, "foot": 0.15, "blades": 600, "culms": {"count": 0}},                                                               # early summer, leaf only
        ]}),
    # ---- dunes ----
    # Ammophila arenaria: stiff, sharp, tightly rolled grey-green leaves standing up in dense clumps, pale dense cylindrical spikes; straw all winter
    "marram": ("grass", "S", 6, {
        "tufts": (2, 3), "across": 0.3, "deep": 0.1, "ends": 0.25, "vary": 0.3,
        "height": 0.85, "blades": 420, "foot": 0.12, "splay": 0.45, "droop": 0.35, "power": 2.2, "wide": 0.005, "colours": MARRAM, "dry": (214, 200, 150), "dry_share": 0.3,
        "flat": 0.08, "ruffle": 0.15, "least": 0.5, "thatch": [40, (170, 156, 120)],
        "culms": {"count": 8, "height": 1.15, "least": 0.75, "splay": 0.25, "lean": 0.06, "bend": 0.05, "wide": 0.0045, "colours": [(150, 150, 110), (210, 204, 160)],
                  "head": {"kind": "club", "colour": (206, 196, 160), "long": 0.18, "wide": 0.022, "share": 0.9}},
        "looks": [
            {},
            {"tilt": 0.25, "culms": {"count": 12}},
            {"colours": MARRAM_DRY, "dry_share": 0.55, "culms": {"count": 6, "colours": [(170, 156, 110), (220, 208, 166)], "head": {"colour": (190, 176, 140)}}},
            {"tufts": (3, 4), "across": 0.45, "height": 0.7, "culms": {"count": 3}},
            {"height": 1.0, "blades": 520, "culms": {"count": 12, "height": 1.25}},
            {"tufts": (1, 1), "height": 0.6, "blades": 300, "foot": 0.1, "culms": {"count": 2}, "tilt": -0.2},
        ]}),
    # Leymus arenarius: loose clumps of broad, flat, arching blue-grey leaves, stout culms with thick wheat-like spikes; straw and blue-grey in autumn
    "lyme_grass": ("grass", "S", 6, {
        "tufts": (2, 3), "across": 0.35, "deep": 0.12, "ends": 0.25, "vary": 0.3,
        "height": 0.75, "blades": 130, "foot": 0.12, "splay": 0.7, "droop": 1.0, "power": 1.6, "wide": 0.02, "colours": LYME, "dry": (200, 196, 170), "dry_share": 0.15,
        "flat": 0.15, "ruffle": 0.25, "least": 0.45, "rib": (196, 214, 214),
        "culms": {"count": 6, "height": 1.2, "least": 0.75, "splay": 0.3, "lean": 0.08, "bend": 0.1, "wide": 0.006, "colours": [(110, 136, 136), (180, 196, 190)],
                  "leaves": [2, 0.3, 0.014, 0.5, 0.9, 0.5], "head": {"kind": "spike", "colour": (122, 140, 132), "long": 0.24, "wide": 0.026, "awns": 0, "share": 0.9}},
        "looks": [
            {},
            {"blades": 170, "culms": {"count": 10, "height": 1.35}},
            {"tilt": 0.3, "droop": 1.3, "culms": {"count": 4}},
            {"colours": LYME_DRY, "dry_share": 0.4, "culms": {"count": 8, "colours": [(160, 150, 110), (214, 204, 160)], "head": {"colour": (160, 148, 110)}}},
            {"tufts": (1, 1), "height": 0.6, "blades": 90, "culms": {"count": 2}},
            {"tufts": (3, 4), "across": 0.5, "culms": {"count": 4}},
        ]}),
    # ---- salt marsh ----
    # Limonium vulgare: flat leathery rosettes on the upper marsh mud, wiry forking stems holding a flat airy lilac spray (July-August);
    # with it Tripolium pannonicum, sea aster: upright fleshy stems, loose heads of lilac yellow-eyed daisies
    "sea_lavender": ("eu_ground_marsh", "S", 6, {
        "form": "limonium", "plants": (6, 9), "across": 0.6, "deep": 0.15, "height": 0.38, "leaf": 0.12, "leaf_wide": 0.035, "stems": (5, 9), "forks": 4,
        "leaves": [(40, 66, 40), (84, 116, 72), (146, 170, 120)], "flower": [(150, 110, 190), (176, 140, 210), (130, 96, 170)], "stalk": (110, 118, 80),
        "looks": [
            {},
            {"plants": (8, 11), "across": 0.7, "height": 0.42, "stems": (6, 10)},
            {"form": "aster", "plants": (2, 4), "across": 0.3, "height": 0.45, "stems": (2, 4), "heads": (4, 9), "leaves": [(40, 70, 44), (88, 128, 80), (150, 186, 130)],
             "flower": [(170, 140, 210), (186, 160, 220), (150, 120, 196)]},
            {"plants": (6, 9), "across": 0.55, "height": 0.32, "flower": [(170, 130, 200), (196, 166, 220), (150, 116, 186)], "floret": 0.005},
            {"form": "aster", "plants": (3, 5), "across": 0.4, "height": 0.5, "stems": (2, 5), "heads": (6, 11), "leaves": [(40, 70, 44), (88, 128, 80), (150, 186, 130)],
             "flower": [(176, 150, 214), (200, 180, 226), (156, 126, 200)]},
            {"plants": (6, 9), "across": 0.55, "height": 0.34, "dead": True, "leaves": [(60, 54, 40), (110, 96, 70), (160, 146, 110)], "flower": [(120, 96, 76), (150, 122, 96), (100, 80, 64)], "stalk": (120, 100, 76)},   # winter: papery brown sprays
        ]}),
    # ---- Iceland ----
    # Racomitrium lanuginosum over lava: a continuous woolly grey-green upholstery heaped over the clinker, 0.1-0.4 m deep, crags of black
    # lava standing through it; hoary grey-white when dry, startling green after rain
    "moss_carpet": ("eu_ground_moss", "M", 6, {
        "wide": 2.6, "height": 0.35, "pillows": (8, 12), "merge": (1.7, 2.5), "even": 0.7, "bumps": (6, 12), "bump": (0.15, 0.3), "bare": (0, 2), "rubble": (1, 3), "hoar": 0.55,
        "looks": [
            {},
            {"wet": 0.9, "hoar": 0.2},                                                         # after rain
            {"wide": 3.2, "height": 0.45, "pillows": (9, 13), "bare": (1, 3), "hoar": 0.7},
            {"wide": 2.4, "height": 0.6, "pillows": (5, 8), "bare": (0, 2)},                    # deep old moss over a lava hump
            {"wide": 2.0, "height": 0.22, "pillows": (6, 9), "bare": (2, 4), "rubble": (3, 5), "brown": 0.4, "rust": 0.4},   # thin cover, crags showing
            {"wet": 0.5, "hoar": 0.4, "wide": 2.8, "height": 0.3},
        ]}),
    # ---- bog ----
    # a raised bog's surface: sphagnum hummocks red, green and ochre, heather and crowberry on their crowns, the white heads of
    # common cottongrass standing out of them in early summer
    "sphagnum_bog": ("eu_ground_bog", "S", 6, {
        "wide": 1.4, "height": 0.32, "deep": 0.22, "lumps": (4, 6), "dense": 1.6, "mixed": 0.3, "runners": 0,
        "covers": [SPHAGNUM_RED, SPHAGNUM_GREEN, SPHAGNUM_OCHRE, BOG_HEATHER], "cotton": (2, 5),
        "looks": [
            {},
            {"covers": [SPHAGNUM_RED, SPHAGNUM_RED, SPHAGNUM_GREEN, BOG_HEATHER], "cotton": (4, 7)},
            {"wide": 1.6, "height": 0.45, "lumps": (4, 5), "covers": [SPHAGNUM_GREEN, SPHAGNUM_OCHRE, BOG_HEATHER, BOG_HEATHER], "cotton": (1, 3)},
            {"covers": [SPHAGNUM_OCHRE, SPHAGNUM_RED, BOG_HEATHER], "cotton": (2, 4), "tuft": {**COTTON, "culms": {**COTTON["culms"], "count": 0}, "colours": [(110, 60, 40), (170, 110, 60), (210, 160, 100)]}},   # autumn: the cottongrass gone rust
            {"wide": 1.1, "height": 0.25, "lumps": (3, 4), "covers": [SPHAGNUM_GREEN, SPHAGNUM_RED], "cotton": (3, 5)},
            {"covers": [SPHAGNUM_RED, SPHAGNUM_GREEN, BOG_HEATHER], "cotton": (0, 1)},
        ]}),
    # ---- farmland ----
    # the unsprayed edge of a cornfield or a hay meadow: grass, scarlet field poppies, blue cornflowers and white mayweed, the crop behind
    "meadow_flowers": ("eu_ground_meadow", "S", 6, {
        "across": 0.5, "deep": 0.15, "tufts": (5, 8),
        "grass": {"height": 0.3, "blades": 90, "foot": 0.06, "splay": 0.6, "droop": 0.8, "wide": 0.006, "colours": [(36, 70, 30), (86, 130, 56), (156, 190, 96)], "dry": (196, 186, 120), "dry_share": 0.15, "flat": 0.2,
                  "culms": {"count": 4, "height": 0.55, "least": 0.6, "splay": 0.4, "lean": 0.1, "bend": 0.15, "wide": 0.003, "colours": [(90, 120, 60), (170, 176, 110)],
                            "head": {"kind": "panicle", "colour": (160, 160, 110), "long": 0.07, "wide": 0.006, "branches": 5, "open": 0.6, "share": 0.9}}},
        "stems": [["poppy", 8, 12, {"height": 0.6, "leaves": [(40, 70, 36), (84, 120, 60), (150, 176, 100)]}], ["cornflower", 3, 5, {"height": 0.65}], ["mayweed", 1, 3, {"height": 0.45, "leaves": [(40, 70, 36), (84, 120, 60), (150, 176, 100)]}]],
        "looks": [
            {},
            {"stems": [["poppy", 16, 22, {"height": 0.6, "leaves": [(40, 70, 36), (84, 120, 60), (150, 176, 100)]}], ["cornflower", 0, 2, {"height": 0.65}], ["mayweed", 0, 1, {"height": 0.45, "leaves": [(40, 70, 36), (84, 120, 60), (150, 176, 100)]}]]},
            {"stems": [["ear", 18, 26, {"height": 0.95, "awns": True}], ["poppy", 6, 10, {"height": 0.65, "leaves": [(40, 70, 36), (84, 120, 60), (150, 176, 100)]}], ["cornflower", 4, 7, {"height": 0.7}]]},
            {"stems": [["cornflower", 10, 14, {"height": 0.7}], ["poppy", 2, 4, {"height": 0.55, "leaves": [(40, 70, 36), (84, 120, 60), (150, 176, 100)]}], ["mayweed", 3, 5, {"height": 0.45, "leaves": [(40, 70, 36), (84, 120, 60), (150, 176, 100)]}]]},
            {"stems": [["mayweed", 8, 12, {"height": 0.5, "leaves": [(40, 70, 36), (84, 120, 60), (150, 176, 100)]}], ["poppy", 4, 7, {"height": 0.6, "leaves": [(40, 70, 36), (84, 120, 60), (150, 176, 100)]}]]},
            {"stems": [["ear", 22, 30, {"height": 0.9, "awns": False, "straw": [(170, 146, 70), (226, 204, 120)]}], ["poppy", 10, 14, {"height": 0.6, "pods": 0.25, "leaves": [(40, 70, 36), (84, 120, 60), (150, 176, 100)]}]]},   # ripe wheat, poppies going to seed
        ]}),
    # Brassica napus: the solid chest-high yellow of April and May; branching stems, the flowers in a tight yellow dome on every raceme,
    # the pods forming below them; then a field of grey-green and brown pods; in winter a low dark rosette
    "rapeseed": ("eu_ground_rape", "S", 6, {
        "plants": (24, 30), "across": 0.65, "deep": 0.3, "height": 1.0, "leaf": 0.22, "raceme": 0.2, "pods": 0.45, "pod_count": 8, "bloom": 1.0, "florets": 34, "head": 0.065, "stem_leaves": 5,
        "leaves": [(40, 70, 60), (86, 122, 102), (150, 180, 160)],
        "looks": [
            {},
            {"plants": (30, 36), "across": 0.75, "height": 1.1},
            {"pods": 0.75, "pod_count": 16, "bloom": 0.45, "raceme": 0.3},                                        # late in flower, pods filling
            {"height": 0.7, "bloom": 0.8, "pods": 0.05, "pod_count": 1, "raceme": 0.1, "florets": 18, "flower": [(214, 206, 60), (240, 220, 70), (190, 190, 60)]},   # coming into flower, buds green-gold
            {"bloom": 0.0, "pods": 1.0, "pod_count": 26, "raceme": 0.32, "pod": (130, 110, 70), "pod_long": 0.06, "stem_leaves": 0, "stalk": [(110, 96, 60), (170, 150, 100)], "leaves": [(90, 80, 50), (140, 126, 80), (190, 176, 120)], "leaf": 0.0},   # ripe, before the harvest
            {"rosette": True, "height": 0.25, "plants": (8, 10), "leaves": [(20, 50, 36), (50, 96, 70), (110, 150, 120)]},       # winter rape
        ]}),
    # Helianthus annuus: field sunflowers, one stout stem with big rough leaves, a single heavy head nodding at the top, all the heads of a field
    # facing one way; in late summer the heads hang brown, and an unharvested field goes black
    "sunflower": ("eu_ground_sunflower", "M", 5, {
        "plants": (5, 7), "across": 0.7, "deep": 0.25, "height": 2.0, "nod": 0.8, "face": 0.5, "head": 0.14, "leaf": 0.3, "leaves_up": 11, "hang": 0.9,
        "leaves": [(26, 58, 24), (64, 108, 46), (138, 172, 88)], "old": [(80, 70, 30), (140, 126, 60), (190, 176, 100)], "withered": 0.15,
        "flower": [(246, 192, 20), (250, 210, 50), (236, 170, 14)],
        "looks": [
            {},
            {"plants": (4, 6), "across": 0.8, "height": 1.8, "face": 0.75, "nod": 0.4},
            {"height": 2.3, "nod": 1.0, "face": 0.3},
            {"rays": False, "nod": 2.2, "face": 0.0, "withered": 0.5, "hang": 1.1, "back": (120, 120, 60), "leaves": [(60, 70, 30), (110, 120, 56), (170, 170, 96)]},      # ripening: rays gone, heads hanging
            {"rays": False, "nod": 2.4, "face": 0.0, "withered": 1.0, "hang": 1.6, "leaf_wide": 0.5, "back": (50, 40, 32), "stalk": [(46, 38, 30), (90, 76, 60)],
             "old": [(30, 26, 22), (62, 52, 42), (100, 86, 70)]},                                                                                                   # dead ripe, black, waiting for the combine
        ]}),
    # Beta vulgaris: sugar beet, flat glossy dark green rosettes knee-high in rows on loess and clay
    "sugar_beet": ("eu_ground_crop", "S", 6, {
        "form": "beet", "plants": (5, 7), "across": 0.65, "rows": 2, "apart": 0.5, "height": 0.36, "leaf_wide": 0.12, "leaf_count": (10, 15),
        "leaves": [(14, 46, 22), (44, 98, 42), (130, 176, 90)], "yellow": [(90, 90, 30), (156, 150, 60), (210, 200, 110)],
        "looks": [
            {},
            {"height": 0.42, "leaf_count": (13, 18), "plants": (5, 6)},
            {"height": 0.22, "leaf_count": (6, 9), "leaf_wide": 0.08, "splay": 0.7},                       # young, rows still open
            {"yellowed": 0.3, "droop": 1.6, "splay": 1.3},                                                   # late summer, outer leaves flopping and yellowing
            {"rows": 1, "plants": (6, 8), "height": 0.38},
            {"height": 0.3, "leaves": [(20, 50, 26), (56, 108, 50), (140, 184, 100)], "leaf_count": (9, 12)},
        ]}),
    # Solanum tuberosum: bushy haulms 0.5-0.7 m on earthed-up ridges, leaves of paired oval leaflets, white or lilac flowers in midsummer
    "potato": ("eu_ground_crop", "S", 6, {
        "form": "potato", "plants": (4, 5), "across": 0.65, "rows": 2, "apart": 0.6, "height": 0.6, "ridge": [0.12, (112, 86, 62)], "stems": (4, 7), "leaf": 0.17,
        "leaves": [(22, 52, 26), (54, 100, 46), (128, 168, 86)], "yellow": [(100, 90, 40), (160, 146, 70), (204, 190, 120)], "flowers": (244, 242, 236),
        "looks": [
            {},
            {"flowers": (196, 166, 220)},
            {"height": 0.4, "stems": (3, 5), "flowers": None, "plants": (5, 6)},
            {"dying": 0.6, "height": 0.5, "flowers": None},                                       # haulm dying back before lifting
            {"height": 0.7, "stems": (5, 8), "plants": (3, 4), "flowers": (240, 236, 240)},
            {"ridge": [0.1, (80, 64, 50)], "flowers": (186, 150, 214)},                           # on dark wet soil
        ]}),
    # Vitis vinifera as the crop: a row of old gnarled stocks on posts and wires, the shoots tied up into a green curtain ~1.7 m,
    # bunches hanging under it; bare stocks and wires in winter; and the unwired bush vines (gobelet) of Spain and the south
    "vineyard": ("eu_ground_vines", "W", 6, {
        "across": 2.6, "apart": 1.0, "height": 1.7, "wire": 0.65, "posts": 5.0, "colours": [(30, 62, 26), (74, 118, 50), (150, 184, 96)], "grapes": (66, 40, 76), "leaf": 0.08,
        "looks": [
            {},
            {"grapes": (176, 176, 86), "colours": [(36, 66, 28), (86, 126, 52), (164, 190, 100)]},
            {"colours": [(110, 76, 20), (190, 140, 40), (236, 196, 90)], "odd": [(100, 26, 20), (170, 50, 30), (214, 96, 56)], "odd_share": 0.3, "grapes": None},     # autumn
            {"bare": True, "canes": 0.5},                                                                                                                      # winter, before pruning
            {"trained": False, "across": 2.0, "apart": 1.3, "head": 0.4, "shoot": 0.8, "shoots": (2, 3), "grapes": (60, 36, 70), "bunches": 0.5},                                # bush vines, gobelet
            {"trained": False, "across": 2.0, "apart": 1.3, "head": 0.35, "bare": True, "canes": 0.0, "girth": 0.09},                                           # bush vines in winter
        ]}),
    # Lavandula x intermedia, the Provence and Brihuega crop: rows of shaggy grey-green bushes 0.9 m by 1 m, a fan of long purple wands
    "lavender_field": ("eu_ground_lavender", "S", 6, {
        "bushes": (2, 3), "across": 0.75, "wide": 0.95, "height": 0.85, "leafy": 0.45, "leaves_count": 3600, "base": 0.8, "fan": 0.85, "stalks": 600, "spike": 0.1, "spike_wide": 0.024, "stalk": (110, 124, 96),
        "leaves": [(60, 74, 66), (118, 136, 124), (182, 196, 184)], "flower": [(110, 80, 170), (132, 100, 190), (96, 70, 150), (150, 120, 200)],
        "looks": [
            {},
            {"bushes": (1, 2), "across": 0.5, "stalks": 560},
            {"flower": [(120, 100, 160), (140, 124, 170), (110, 96, 140)], "stalk": (130, 130, 100)},                       # past its best, greying
            {"height": 0.7, "leafy": 0.35, "stalks": 340, "wide": 0.8},
            {"flower": None, "stalks": 0, "height": 0.55, "leafy": 0.55, "leaves_count": 6000, "wide": 1.0},                                                      # cut, or before it flowers
            {"flower": [(90, 70, 160), (110, 90, 186), (80, 60, 140), (124, 100, 200)], "stalks": 540, "height": 0.95},
        ]}),
    # ---- hay ----
    # round bales lying on the mown field: straw gold, greener hay, and plastic-wrapped silage in white, green and black
    "hay_bales": ("eu_ground_hay", "M", 6, {
        "form": "bales", "size": 1.4, "long": 1.2, "count": (1, 3), "green": 0.15,
        "looks": [
            {},
            {"count": (2, 3), "green": 0.55, "end_on": True},
            {"wrap": (236, 236, 230), "count": (2, 3)},
            {"count": (1, 1), "end_on": True, "green": 0.3, "weather": 0.5},
            {"wrap": (50, 92, 50), "count": (2, 3), "end_on": True},
            {"count": (2, 2), "stacked": True, "green": 0.0, "weather": 0.3, "wrap": None},
        ]}),
    # the hand-built haystack of the Carpathians and the Balkans (stog, claie): hay heaped round a pole, pear-shaped, the pole out of the top
    "haystack": ("eu_ground_stack", "M", 5, {
        "form": "stack", "height": 3.8, "wide": 0.5, "pole": 0.7, "green": 0.45, "weather": 0.25, "sticks": (2, 5),
        "looks": [
            {},
            {"height": 4.5, "wide": 0.45, "weather": 0.5, "green": 0.3},
            {"height": 3.0, "wide": 0.58, "green": 0.6, "weather": 0.05, "platform": True},
            {"height": 4.0, "weather": 0.75, "green": 0.2, "pole": 1.0, "sticks": (4, 7)},      # last year's, gone grey
            {"height": 3.4, "wide": 0.52, "sticks": (0, 2)},
        ]}),
    # ---- roadside things ----
    # a wayside cross of the Alps and Catholic Europe under its little roof, a stone cross on its plinth, a Bildstock pillar shrine
    "wayside_cross": ("eu_ground_cross", "S", 6, {
        "form": "roofed", "height": 2.9, "arm": 0.55, "flowers": 5,
        "looks": [
            {},
            {"form": "shrine", "height": 2.6, "walls": (236, 232, 220), "roof": (150, 60, 44), "flowers": 4},
            {"form": "stone", "height": 2.0, "stuff": "granite", "look": {"lichen": 0.7, "streaks": 0.7, "moss": 0.3}},
            {"height": 3.2, "roof": (60, 56, 52), "plaque": (230, 220, 190), "fence": (236, 234, 226), "flowers": 3, "warm": 0.3, "wood_tone": 0.6},
            {"form": "shrine", "height": 2.3, "walls": (240, 226, 180), "roof": (80, 76, 70), "picture": (170, 50, 40), "wear": 0.6, "flowers": 0},
            {"form": "stone", "height": 1.7, "stuff": "limestone", "look": {}, "pedestal": False, "ring": True, "shaft": 0.2},
        ]}),
    # a cairn on a fell or a pass: the stones of the hill heaped by walkers, grey and lichened
    "road_cairn": ("sa_ground_cairn", "S", 6, {
        "height": 1.2, "base": 0.6, "stone": 0.15, "stuff": "granite", "look": {"lichen": 0.7, "streaks": 0.3},
        "looks": [
            {},
            {"height": 1.6, "base": 0.5, "stuff": "basalt", "look": {"lichen": 0.8}, "shape": 0.7},
            {"height": 0.8, "base": 0.7, "stone": 0.13, "stuff": "limestone", "look": {}},
            {"height": 1.8, "base": 0.45, "stone": 0.17, "stuff": "granite", "look": {"lichen": 0.9, "moss": 0.3}, "shape": 0.6},     # a Norwegian varde, tall and steep
            {"height": 1.0, "stuff": "sandstone", "look": {"pale": 0.5}},
            {"height": 1.3, "base": 0.6, "stuff": "granite", "look": {"lichen": 0.5}, "flag": (200, 40, 40)},                            # with a waymark pole
        ]}),
}

PAINTERS = {
    "eu_ground_stipa": {"grow": stipa, "sway": 0.06, "lies": False},
    "eu_ground_marsh": {"grow": marsh, "sway": 0.03, "lies": False},
    "eu_ground_moss": {"grow": moss, "sway": 0.0, "lies": True},       # a carpet over rock takes its slope, as the rock does
    "eu_ground_bog": {"grow": bog, "sway": 0.02, "lies": False},
    "eu_ground_meadow": {"grow": meadow, "sway": 0.04, "lies": False},
    "eu_ground_rape": {"grow": rape, "sway": 0.03, "lies": False},
    "eu_ground_sunflower": {"grow": sunflower, "sway": 0.012, "lies": False},
    "eu_ground_crop": {"grow": crop, "sway": 0.015, "lies": False},
    "eu_ground_vines": {"grow": vines, "sway": 0.008, "lies": False},
    "eu_ground_lavender": {"grow": lavender, "sway": 0.02, "lies": False},
    "eu_ground_hay": {"grow": hay, "sway": 0.0, "lies": True},           # bales settle on their slope
    "eu_ground_stack": {"grow": hay, "sway": 0.0, "lies": False},        # a haystack is built upright round its pole
    "eu_ground_cross": {"grow": cross, "sway": 0.0, "lies": False},      # set upright whatever the slope
}
