"""Antarctica's own ground (an_ground): what the two Antarctic packs (antarctic_peninsula, ross_sea) have that no other
pack's pictures show. There are no trees and no shrubs anywhere; the two flowering plants grow only on the
Peninsula's and the South Shetlands' ice-free coasts; everything else is stone, snow and ice.

  hair_grass      Antarctic hair grass (Deschampsia antarctica): small loose tufts of fine yellow-green leaves, most
                  of them 5-12 cm (the wild range 0.5-25 cm; typical tufts 10-12 cm), short flowering stems with a
                  small purplish panicle, in sheltered meltwater-fed gravel near the shore. The Peninsula only, to
                  68 deg 21' S (Refuge Islands)
  pearlwort       Antarctic pearlwort (Colobanthus quitensis): hard bright green cushions 1.5-5 cm high and up to
                  about 18 cm across, tiny yellowish flowers sunk in them, among the stones beside the grass
  moss_bank       the moss banks of the maritime Antarctic (Chorisodontium aciphyllum and Polytrichum strictum):
                  turf grown on its own peat, hummocky, green-gold on top and brown below, its eroded front a dark
                  peat face; from knee-high hummocks to banks a metre and more deep (Signy, Green Island, the
                  Argentine Islands)
  lichen_boulder  boulders of the coast and the nunataks crusted with lichen: orange and yellow Xanthoria and
                  Caloplaca (brightest under bird cliffs and round penguin colonies), black and grey crusts, and
                  Usnea's small grey-green and black-tipped tufts on the tops
  ventifact       the Dry Valleys' wind-carved stones: dolerite boulders cut into flat facets meeting at sharp
                  keels, granite fluted and hollowed into caverns by sand-laden wind, wind-polished
  desert_pavement the Dry Valleys' lag gravel: a close mosaic of dark wind-polished pebbles and cobbles left lying
                  when the wind took the sand from between them, a few faceted cobbles among them
  sastrugi        the wind-carved snow ridges of the ice sheet and the shelves (0.1 to about 1 m high), long ridges
                  along the wind with steep, often overhanging prows at their upwind ends, and flat-scoured troughs
  pressure_ridge  ice and snow pushed up into a ridge where a shelf grinds against land or ice rises (1-3 m): slabs
                  tipped on edge, blocks between, drifted over with snow

KINDS is read like plants.KINDS (see the top of plants.py). Painters reused: na_ground's "grass" (the hair grass),
as_ground's "as_ground_cushion" (the pearlwort and the moss banks). One painter is this module's own, "an_thing":
lit solids (solid.py) in the way na_things builds them, its forms listed in FORMS; snow and ice are lit by
na_things.Cold. Sizes and colours: Muse's reviewed Antarctic research of 2026-12-10 (the plants' wild heights;
sastrugi 0.1-1 m; pressure ridges 1-3 m; Dry Valleys gravel #4D4F5C, bare rock #382D23 overcast and lighter in
sun, sastrugi #D8DCE2); the rest (moss bank depth, lichen colours, ventifact shapes) general knowledge."""
import numpy as np

import na_things as nt
from na_things import Cold, _crusts, _lump, _plane, _toned
from solid import Solid, cloud, dabs, material, mix, noise, ramp, turned
from stone import _rgb, _speckle, block, carpet

# ---- materials ----


@material(tone=1.0, warm=0.5, lichen=0.5, orange=0.5, seed=0.0)
def polar_rock(p, own, n, s):
    """The Peninsula's and Victoria Land's coast rock (andesite, granodiorite, basalt, dolerite): dark grey to
    grey-brown, frost-shattered, a little rusty in its seams; crusted with lichen, the orange Xanthoria and
    Caloplaca thickest on the tops where the birds sit (`orange`), black and grey crusts on the sides."""
    seed = float(s["seed"][0])
    colour = mix(_rgb(138, 136, 132), _rgb(150, 132, 112), s["warm"])
    colour = colour * (0.86 + 0.26 * cloud(p, 0.7, 1.0 + seed))[:, None]
    colour = mix(colour, _rgb(70, 66, 64), ramp(noise(p, 0.03, 2.0), 0.66, 0.74) * 0.4)
    colour = mix(colour, _rgb(150, 146, 138), ramp(noise(p, 0.05, 3.0), 0.72, 0.8) * 0.3)
    rust = ramp(cloud(p * np.array([1.0, 0.2, 1.0]), 0.15, 4.0 + seed, 2), 0.66, 0.76) * ramp(-n[:, 1], -0.6, 0.0)
    colour = mix(colour, _rgb(130, 92, 64), rust * 0.5)
    amount = s["lichen"]
    colour = _crusts(colour, p, n, amount * 0.9, 5.0 + seed, [(62, 60, 58), (172, 174, 162), (196, 198, 186), (150, 152, 140), (80, 76, 70)], 0.16, 0.6)
    top = ramp(n[:, 1], 0.0, 0.7)
    colour = _crusts(colour, p, n, amount * s["orange"] * (0.4 + 0.8 * top), 9.0 + seed, [(222, 110, 32), (232, 140, 40), (206, 86, 30), (236, 178, 60)], 0.12, 0.25)
    colour = _crusts(colour, p, n, amount * 0.5, 13.0 + seed, [(198, 200, 168), (176, 186, 120), (60, 58, 54)], 0.06, 0.5)
    return colour * (s["tone"] * _speckle(p, 14.0, 0.06))[:, None], cloud(p, 0.12, 15.0, 2) * 0.02 + cloud(p, 0.5, 16.0, 2) * 0.05


@material(tone=1.0, black=0.6)
def usnea(p, own, n, s):
    """Usnea antarctica and U. aurantiacoatra: small shrubby tufts, grey-green, their tips black (or the second's
    golden with black-tipped fruit discs)."""
    colour = mix(_rgb(150, 160, 120), _rgb(186, 176, 90), ramp(cloud(p, 0.2, 1.0), 0.6, 0.7) * 0.5)
    colour = mix(colour, _rgb(36, 36, 34), ramp(dabs(p, 0.012, 2.0) + 0.3 * n[:, 1], 0.6, 0.8) * s["black"])
    return colour * (s["tone"] * (0.85 + 0.3 * dabs(p, 0.008, 3.0)))[:, None], (dabs(p, 0.01, 4.0) - 0.5) * 0.02


@material(tone=1.0, kind=0.0, varnish=0.4, flute=0.5, seed=0.0)
def wind_cut(p, own, n, s):
    """The Dry Valleys' stone as the wind leaves it: Ferrar dolerite (`kind` 0) near black and fine-grained,
    or the basement granite (`kind` 1) pale grey-pink and coarse; polished on the faces toward the wind,
    with a red-brown iron skin in patches (`varnish`), grooved by flutes along the wind and pitted where the
    sand blast found a soft grain (`flute`)."""
    seed = float(s["seed"][0])
    k = s["kind"]
    dolerite = _rgb(92, 90, 92) * (0.9 + 0.2 * cloud(p, 0.4, 1.0 + seed))[:, None]
    dolerite = mix(dolerite, _rgb(100, 98, 96), ramp(noise(p, 0.02, 2.0), 0.7, 0.78) * 0.35)
    granite = _rgb(176, 166, 158) * (0.9 + 0.18 * cloud(p, 0.6, 3.0 + seed))[:, None]
    granite = mix(granite, _rgb(84, 80, 84), ramp(noise(p, 0.026, 4.0), 0.66, 0.72) * 0.45)
    granite = mix(granite, _rgb(206, 176, 164), ramp(noise(p, 0.045, 5.0), 0.68, 0.76) * 0.4)
    colour = mix(dolerite, granite, k)
    coat = ramp(cloud(p, 0.6, 6.0 + seed) + (s["varnish"] - 0.5) * 0.9, 0.45, 0.75)
    colour = mix(colour, _rgb(120, 80, 60) * (0.9 + 0.2 * dabs(p, 0.06, 7.0))[:, None], coat * (0.55 - 0.3 * k))
    groove = ramp(np.abs(noise(p * np.array([0.12, 1.0, 1.0]), 0.08, 8.0 + seed) - 0.5), 0.025, 0.0) * s["flute"]
    pit = ramp(noise(p, 0.05, 9.0 + seed), 0.72, 0.8) * s["flute"] * (0.5 + 0.5 * k)
    colour = mix(colour, colour * 0.6, np.maximum(groove * 0.5, pit * 0.7))
    shine = ramp(n[:, 0] * 0.7 + n[:, 1] * 0.3, 0.3, 0.9) * (1.0 - k * 0.6)
    colour = mix(colour, _rgb(150, 154, 162), shine * 0.25)
    return colour * (s["tone"] * _speckle(p, 10.0, 0.04))[:, None], cloud(p, 0.3, 11.0, 2) * 0.012 - 0.02 * groove - 0.03 * pit


@material(tone=1.0, seed=0.0, grain=0.5)
def polar_snow(p, own, n, s):
    """Wind-packed polar snow: white and fine, polished where the wind scours it, streaked along the wind
    (along the thing's own long axis, `own` x) in fine layers that show on the cut faces; light grey-blue
    in its own shade (Cold does that), no dust, no sun cups."""
    seed = float(s["seed"][0])
    colour = _rgb(240, 243, 247) * (0.97 + 0.04 * cloud(p, 0.5, 1.0 + seed))[:, None]
    layer = own[:, 1] + 0.03 * noise(own * np.array([0.2, 1.0, 1.0]), 0.3, 2.0 + seed)
    beds = nt._level(p, layer, 0.035, 3.0 + seed)
    face = ramp(np.abs(n[:, 0]) + np.abs(n[:, 2]) * 0.3 - n[:, 1] * 0.4, 0.4, 0.9)
    colour = mix(colour, _rgb(214, 222, 232), ramp(beds, 0.55, 0.7) * face * 0.6)
    streak = ramp(noise(own * np.array([0.08, 1.0, 1.0]), 0.05, 4.0 + seed), 0.6, 0.75) * ramp(n[:, 1], 0.3, 0.9)
    colour = mix(colour, _rgb(250, 252, 255), streak * 0.5)
    relief = (noise(own * np.array([0.15, 1.0, 1.0]), 0.04, 5.0 + seed) - 0.5) * 0.012 * s["grain"] + cloud(p, 0.8, 6.0, 2) * 0.02
    return colour * s["tone"][:, None], relief - 0.006 * ramp(beds, 0.55, 0.7) * face


@material(tone=1.0, seed=0.0)
def peat(p, own, n, s):
    """The moss bank's own peat where its front has slumped or been blown out: dark brown, fibrous, in
    layers, with the bright edge of living moss along its lip."""
    seed = float(s["seed"][0])
    layer = own[:, 1] + 0.02 * noise(own, 0.2, 1.0 + seed)
    beds = nt._level(p, layer, 0.05, 2.0 + seed)
    colour = mix(_rgb(70, 50, 34), _rgb(104, 76, 50), ramp(beds, 0.35, 0.7))
    colour = mix(colour, _rgb(46, 34, 26), ramp(noise(p * np.array([1.0, 3.0, 1.0]), 0.02, 3.0), 0.68, 0.74) * 0.5)
    lip = ramp(n[:, 1], 0.55, 0.9)
    colour = mix(colour, _rgb(120, 140, 60), lip * 0.7)
    return colour * (s["tone"] * _speckle(p, 4.0, 0.06))[:, None], (beds - 0.5) * 0.01 + cloud(p, 0.1, 5.0, 2) * 0.01


# ---- lichen boulders ----

def _rock_look(rng, spec, orange=None):
    return {**spec["look"], "seed": float(rng.uniform(0.0, 9.0)), "warm": rng.uniform(0.0, 1.0), "tone": rng.normal(1.0, 0.05),
            "orange": rng.uniform(0.3, 1.0) if orange is None else orange, "lichen": spec["look"].get("lichen", 0.6) * rng.uniform(0.8, 1.15)}


def _tufts(solid, rng, centre, half, count, look):
    """Usnea tufts on a boulder's top: small dark lumps standing a finger high out of the rock."""
    for n in range(count):
        u = rng.uniform(-0.65, 0.65)
        w = rng.uniform(-0.5, 0.4)
        y = centre[1] + half[1] * np.sqrt(max(1.0 - u * u - w * w, 0.05)) * 0.95
        r = rng.uniform(0.018, 0.04)
        solid.stone((centre[0] + u * half[0], y + r * 0.4, centre[2] + w * half[2]), (r * 1.3, r * 1.1, r), usnea, turned(rng.uniform(0.0, 3.0)), [], {"tone": rng.normal(1.0, 0.08), "black": rng.uniform(0.3, 0.9)}, grounded=False)


def _frost_rubble(solid, rng, low, high, count, look, size=(0.04, 0.16)):
    """Frost-shattered bits of the same rock lying round it."""
    carpet(solid, rng, polar_rock, high - low, 0.5, count, size, {**look, "lichen": look["lichen"] * 0.5}, flat=0.6, square=1.55, middle=(low + high) * 0.5, front=0.04)


def _crusted(solid, rng, spec, side):
    """One frost-split angular boulder, knee to waist high, orange on its top and black down its sides."""
    look = _rock_look(rng, spec)
    r = rng.uniform(0.45, 0.85)
    half = np.array([r * rng.uniform(1.0, 1.4), r * rng.uniform(0.6, 0.85), r * 0.85])
    centre = (0.0, half[1] * 0.8, 0.0)
    block(solid, rng, centre, half, polar_rock, rng.uniform(1.5, 1.68), turned(rng.uniform(0.0, 3.14), side * rng.uniform(0.0, 0.15)), 3, look)
    _tufts(solid, rng, centre, half, int(rng.integers(0, 5)), look)
    _frost_rubble(solid, rng, -r * 2.2, r * 2.2, int(rng.integers(5, 12)), look)


def _pair_crusted(solid, rng, spec, side):
    """Two boulders of the same shattered outcrop, a big one and one half its size beside it."""
    look = _rock_look(rng, spec)
    r = rng.uniform(0.55, 0.95)
    for k, (x, size, z) in enumerate(((0.0, 1.0, 0.0), (side * r * rng.uniform(1.6, 2.1), rng.uniform(0.45, 0.65), 0.25))):
        mine = r * size
        half = np.array([mine * rng.uniform(1.0, 1.3), mine * rng.uniform(0.6, 0.9), mine * 0.85])
        centre = (x, half[1] * 0.8, z)
        block(solid, rng, centre, half, polar_rock, rng.uniform(1.45, 1.66), turned(rng.uniform(0.0, 3.14), rng.normal(0.0, 0.15)), 3, _toned(look, rng, 0.03))
        _tufts(solid, rng, centre, half, int(rng.integers(1, 6)), look)
    _frost_rubble(solid, rng, -r * 2.0 + min(side, 0.0) * r * 1.6, r * 2.0 + max(side, 0.0) * r * 1.6, int(rng.integers(6, 12)), look)


def _bird_rock(solid, rng, spec, side):
    """A rounded boulder under a bird cliff or by a penguin colony, its top glowing orange with Xanthoria."""
    look = _rock_look(rng, spec, orange=1.0)
    look["lichen"] = min(look["lichen"] * 1.4, 1.0)
    r = rng.uniform(0.6, 1.0)
    half = np.array([r * rng.uniform(1.1, 1.35), r * rng.uniform(0.62, 0.8), r * 0.9])
    _lump(solid, rng, (0.0, half[1] * 0.75, 0.0), half, polar_rock, look, turned(rng.uniform(0.0, 3.14), side * rng.uniform(0.0, 0.1)), flats=1, swells=3, blocky=rng.uniform(0.1, 0.25))
    _frost_rubble(solid, rng, -r * 2.0, r * 2.0, int(rng.integers(4, 9)), look)


def _slab_crusted(solid, rng, spec, side):
    """A flat slab of bedded rock tipped a little, its broad top patched grey, black and orange, Usnea along its edge."""
    look = _rock_look(rng, spec)
    r = rng.uniform(0.8, 1.3)
    half = np.array([r * 1.3, r * rng.uniform(0.25, 0.38), r * 0.9])
    tilt = side * rng.uniform(0.05, 0.22)
    centre = (0.0, half[1] * 0.9 + abs(np.sin(tilt)) * half[0] * 0.4, 0.0)
    block(solid, rng, centre, half, polar_rock, rng.uniform(1.6, 1.72), turned(rng.normal(0.0, 0.3), tilt), 3, look)
    _tufts(solid, rng, centre, half, int(rng.integers(3, 8)), look)
    _frost_rubble(solid, rng, -r * 2.2, r * 2.2, int(rng.integers(6, 12)), look)


# ---- ventifacts and the pavement ----

def _wind_look(rng, spec, kind=None):
    return {**spec["look"], "seed": float(rng.uniform(0.0, 9.0)), "kind": float(rng.choice([0.0, 0.0, 1.0])) if kind is None else kind,
            "varnish": rng.uniform(0.1, 0.8), "flute": rng.uniform(0.3, 0.9), "tone": rng.normal(1.0, 0.04)}


def _faceted(solid, rng, centre, r, look, side, keel=True):
    """A stone cut by the wind into flat facets: two or three faces on its windward side meeting in a sharp
    keel (a dreikanter), the lee side still rough and round."""
    half = np.array([r * rng.uniform(1.1, 1.5), r * rng.uniform(0.55, 0.8), r * rng.uniform(0.8, 1.0)])
    cuts = []
    rise = rng.uniform(0.45, 0.8)
    for z in ((-1.0, 1.0) if keel else (rng.choice([-1.0, 1.0]),)):
        way = np.array([side * rng.uniform(0.3, 0.7), rise, z * rng.uniform(0.6, 1.0)])
        cuts.append((way / np.linalg.norm(way), rng.uniform(0.45, 0.6), None))
    way = np.array([side, rng.uniform(0.1, 0.4), rng.normal(0.0, 0.2)])
    cuts.append((way / np.linalg.norm(way), rng.uniform(0.55, 0.7), None))
    frame = turned(rng.normal(0.0, 0.25), rng.normal(0.0, 0.06))
    solid.stone(centre, half * 1.25, wind_cut, frame, cuts, _toned(look, rng, 0.03))
    return half


def _dreikanter(solid, rng, spec, side):
    """A dolerite boulder the size of a crouching man, cut into facets meeting at a keel, smaller faceted stones about it."""
    look = _wind_look(rng, spec, kind=0.0)
    r = rng.uniform(0.45, 0.75)
    _faceted(solid, rng, (0.0, r * 0.45, 0.0), r, look, side)
    for k in range(int(rng.integers(2, 5))):
        small = rng.uniform(0.08, 0.2)
        _faceted(solid, rng, (rng.uniform(-2.2, 2.2) * r, small * 0.35, rng.uniform(0.3, 0.9)), small, _wind_look(rng, spec), side, keel=rng.random() < 0.6)
    _lag(solid, rng, -r * 2.4, r * 2.4, look)


def _fluted(solid, rng, spec, side):
    """A granite boulder as tall as a man, grooved along the wind and hollowed into pits and caverns on its lee."""
    look = {**_wind_look(rng, spec, kind=1.0), "flute": rng.uniform(0.7, 1.0)}
    r = rng.uniform(0.7, 1.05)
    half = np.array([r * rng.uniform(1.2, 1.5), r * rng.uniform(0.7, 0.9), r])
    frame = turned(rng.normal(0.0, 0.3), side * rng.uniform(0.0, 0.1))
    way = np.array([side, 0.35, 0.0])
    planes = [(way / np.linalg.norm(way), half[0] * rng.uniform(0.55, 0.75))]
    _lump(solid, rng, (0.0, half[1] * 0.8, 0.0), half, wind_cut, look, frame, flats=1, swells=3, planes=planes, blocky=0.12)
    _lag(solid, rng, -r * 2.2, r * 2.2, look)


def _hollowed(solid, rng, spec, side):
    """A granite boulder hollowed out from below by the wind into a shell (cavernous weathering, tafoni):
    a roof of rock over a dark scooped cave."""
    look = {**_wind_look(rng, spec, kind=1.0), "flute": rng.uniform(0.5, 0.9)}
    r = rng.uniform(0.7, 1.1)
    half = np.array([r * 1.3, r * 0.8, r * 0.95])
    centre = np.array([0.0, half[1] * 0.85, 0.0])
    frame = turned(rng.normal(0.0, 0.2), side * rng.uniform(0.0, 0.08))
    # the shell: cut away underneath toward the eye, the cut face showing the dark inside
    inside = solid.face(centre, frame, half, wind_cut, {**look, "tone": 0.42, "varnish": 0.0})
    way = np.array([-side * 0.3, -0.75, 0.6])
    solid.stone(centre, half * 1.12, wind_cut, frame, [(way / np.linalg.norm(way), rng.uniform(0.62, 0.76), inside)], _toned(look, rng, 0.03))
    _lag(solid, rng, -r * 2.0, r * 2.0, look)


def _strewn_stones(solid, rng, spec, side):
    """A scatter of faceted cobbles and small boulders, dolerite and granite, on the pavement."""
    x = -1.6
    while x < 1.5:
        r = rng.uniform(0.1, 0.32)
        x += r
        _faceted(solid, rng, (x, r * 0.4, rng.uniform(-0.2, 0.6)), r, _wind_look(rng, spec), side, keel=rng.random() < 0.5)
        x += r * rng.uniform(1.3, 3.0)
    _lag(solid, rng, -1.9, 1.9, _wind_look(rng, spec))


def _lag(solid, rng, low, high, look):
    """The lag gravel the wind leaves: small dark stones lying close, a few pale ones."""
    for kind, share in ((0.0, 0.75), (1.0, 0.25)):
        carpet(solid, rng, wind_cut, high - low, 0.6, int(rng.integers(14, 26) * share) + 2, (0.015, 0.06), {**look, "kind": kind, "flute": 0.2}, flat=0.55, square=1.4, middle=(low + high) * 0.5, front=0.03)


def _pavement(solid, rng, spec, side):
    """Desert pavement: a mosaic of wind-polished pebbles and cobbles packed edge to edge over the grit, ankle high at most."""
    look = _wind_look(rng, spec)
    wide = rng.uniform(2.2, 3.0)
    for kind, share in ((0.0, 0.7), (1.0, 0.3)):
        carpet(solid, rng, wind_cut, wide, 1.2, int(rng.integers(70, 110) * share), (0.02, 0.09), {**look, "kind": kind, "flute": 0.25}, flat=0.45, square=1.45, front=0.02)
    for k in range(int(rng.integers(1, 4))):
        r = rng.uniform(0.07, 0.15)
        _faceted(solid, rng, (rng.uniform(-0.4, 0.4) * wide, r * 0.3, rng.uniform(0.2, 1.2)), r, _wind_look(rng, spec), side, keel=True)


def _polygon_edge(solid, rng, spec, side):
    """The trough of an ice-wedge polygon: the pavement sagging into a shallow furrow, coarser stones gathered along it."""
    look = _wind_look(rng, spec)
    wide = rng.uniform(2.4, 3.2)
    carpet(solid, rng, wind_cut, wide, 1.0, int(rng.integers(50, 80)), (0.02, 0.07), {**look, "kind": 0.0, "flute": 0.2}, flat=0.45, square=1.45, front=0.02, lift=0.18)
    carpet(solid, rng, wind_cut, wide * 0.9, 0.3, int(rng.integers(12, 20)), (0.06, 0.14), {**look, "kind": float(rng.choice([0.0, 1.0])), "flute": 0.4}, flat=0.6, square=1.5, front=0.5, lift=0.1)


# ---- snow: sastrugi ----

def _snow_look(rng, spec):
    return {**spec["look"], "seed": float(rng.uniform(0.0, 9.0)), "tone": rng.normal(1.0, 0.01), "grain": rng.uniform(0.4, 1.0)}


def _sastruga(solid, rng, x, z, long, high, look, side, prow=0.6, deep=None):
    """One sastruga: a ridge `long` half-metres along the wind (x), standing `high` out of the snow, its
    upwind end (toward `side`) cut off steep in a prow that leans out over its foot by `prow`, its flanks
    scoured flat, its back trailing off low downwind."""
    deep = deep or long * rng.uniform(0.22, 0.35)
    sunk = high * rng.uniform(1.2, 1.8)
    radii = np.array([long, high + sunk, deep])
    cuts = []
    # the prow: steep, overhanging the snow at its foot
    way = np.array([side, -prow * rng.uniform(0.3, 0.6), rng.normal(0.0, 0.15)])
    cuts.append(_plane(radii, way, long * rng.uniform(0.45, 0.7)))
    # the top scoured into a plane that rises toward the prow
    way = np.array([-side * rng.uniform(0.15, 0.35), 1.0, rng.normal(0.0, 0.1)])
    cuts.append(_plane(radii, way, sunk + high * rng.uniform(0.85, 1.0)))
    for flank in (-1.0, 1.0):   # its flanks
        if rng.random() < 0.7:
            way = np.array([rng.normal(0.0, 0.2), rng.uniform(0.3, 0.8), flank])
            cuts.append(_plane(radii, way, deep * rng.uniform(0.6, 0.85)))
    frame = turned(rng.normal(0.0, 0.12), 0.0)
    solid.stone((x, -sunk, z), radii, polar_snow, frame, cuts, _toned(look, rng, 0.01))


def _ridge_field(solid, rng, spec, side):
    """A field of sastrugi a shin to a knee high: four to seven ridges along the wind, one behind another, of
    every length."""
    look = _snow_look(rng, spec)
    for k in range(int(rng.integers(4, 8))):
        long = rng.uniform(0.6, 1.6)
        _sastruga(solid, rng, rng.uniform(-1.6, 1.6), rng.uniform(-1.0, 0.8), long, rng.uniform(0.12, 0.4), look, side, prow=rng.uniform(0.2, 0.8))


def _prow(solid, rng, spec, side):
    """One big sastruga, up to a metre high: a sharp anvil prow overhanging its foot, layered on its cut face,
    lesser ridges trailing from it downwind."""
    look = _snow_look(rng, spec)
    high = rng.uniform(0.6, 1.0)
    long = rng.uniform(1.6, 2.4)
    _sastruga(solid, rng, side * long * 0.3, 0.0, long, high, look, side, prow=rng.uniform(0.6, 1.0), deep=long * 0.32)
    _sastruga(solid, rng, side * long * 0.1, 0.3, long * 0.8, high * rng.uniform(0.5, 0.7), look, side, prow=0.5)
    for k in range(int(rng.integers(2, 4))):
        _sastruga(solid, rng, -side * rng.uniform(0.6, 2.0), rng.uniform(-0.6, 0.6), rng.uniform(0.5, 1.0), rng.uniform(0.1, 0.25), look, side, prow=0.3)


def _tiers(solid, rng, spec, side):
    """Sastrugi in tiers: a ridge cut down in steps, each layer of old snow standing out a little beyond the one above."""
    look = _snow_look(rng, spec)
    long, high = rng.uniform(1.4, 2.2), rng.uniform(0.35, 0.6)
    steps = int(rng.integers(2, 4))
    for k in range(steps):
        share = 1.0 - k / steps
        _sastruga(solid, rng, side * long * 0.15 * k, 0.1 * k, long * (0.6 + 0.4 * share), high * (k + 1) / steps, look, side, prow=rng.uniform(0.2, 0.5), deep=long * 0.3)
    for k in range(int(rng.integers(1, 3))):
        _sastruga(solid, rng, rng.uniform(-2.0, 2.0), rng.uniform(0.3, 0.9), rng.uniform(0.4, 0.8), rng.uniform(0.08, 0.2), look, side)


def _scoured(solid, rng, spec, side):
    """Low scoured sastrugi on hard firn: many short ridges a hand high, sharp-edged, all the same way."""
    look = _snow_look(rng, spec)
    for k in range(int(rng.integers(8, 13))):
        _sastruga(solid, rng, rng.uniform(-1.8, 1.8), rng.uniform(-1.0, 1.0), rng.uniform(0.25, 0.7), rng.uniform(0.05, 0.15), look, side, prow=rng.uniform(0.1, 0.5))


# ---- pressure ridges ----

def _pressure(solid, rng, spec, side, high):
    """Slabs of ice and old snow pushed up along a line and tipped every way, blocks between them, the hollows
    drifted full of snow."""
    look = nt._ice_look(rng, spec)
    look["dirt"] = rng.uniform(0.0, 0.15)
    snow = _snow_look(rng, spec)
    x = -2.4
    while x < 2.2:
        long = rng.uniform(0.6, 1.2) * high
        thick = rng.uniform(0.25, 0.45)
        tilt = rng.choice([-1.0, 1.0]) * rng.uniform(0.5, 1.2)
        nt._ice(solid, rng, (x + long * 0.4, long * np.sin(abs(tilt)) * 0.55, rng.normal(0.0, 0.25)), (long, thick, long * rng.uniform(0.4, 0.7)), look, tilt=tilt, square=1.6, chips=3, yaw=rng.normal(0.0, 0.35))
        x += long * rng.uniform(0.7, 1.2)
    for k in range(int(rng.integers(3, 6))):   # snow drifted over its foot and into its hollows
        w = rng.uniform(0.6, 1.4)
        solid.stone((rng.uniform(-2.2, 2.2), -w * 0.5, rng.uniform(0.2, 0.9)), (w * 1.6, w * 0.5 + high * rng.uniform(0.1, 0.35), w * 0.8), polar_snow, turned(rng.normal(0.0, 0.3)), [], _toned(snow, rng, 0.01))
    nt._ice_rubble(solid, rng, -2.4, 2.4, int(rng.integers(5, 11)), look, size=(0.08, 0.3))


def _ridge_low(solid, rng, spec, side):
    """A pressure ridge a metre or so high, mostly drifted over."""
    _pressure(solid, rng, spec, side, rng.uniform(0.8, 1.3))


def _ridge_high(solid, rng, spec, side):
    """A ridge of tipped slabs two to three metres high."""
    _pressure(solid, rng, spec, side, rng.uniform(1.8, 2.6))


# ---- the painter ----

def things(rng: np.random.Generator, spec: dict) -> Solid:
    """One picture of the kind `spec` describes, as na_things.things: the picture's number picks its form,
    and a second picture of a form faces the other way."""
    number = spec.get("number", 0)
    forms = spec["forms"]
    solid = (Cold if spec.get("cold") else Solid)(seed=int(rng.integers(1, 10000)), foot=spec.get("foot", 0.035), shadow=spec.get("shadow", 0.4))
    side = (-1.0 if (number // len(forms)) % 2 else 1.0) * (-1.0 if (number % len(forms)) % 2 else 1.0)
    FORMS[forms[number % len(forms)]](solid, rng, spec, side)
    return solid


FORMS = {"crusted": _crusted, "pair crusted": _pair_crusted, "bird rock": _bird_rock, "slab crusted": _slab_crusted,
         "dreikanter": _dreikanter, "fluted": _fluted, "hollowed": _hollowed, "strewn stones": _strewn_stones,
         "pavement": _pavement, "polygon edge": _polygon_edge,
         "ridge field": _ridge_field, "prow": _prow, "tiers": _tiers, "scoured": _scoured,
         "ridge low": _ridge_low, "ridge high": _ridge_high}

PAINTERS = {"an_thing": {"grow": things, "sway": 0.0, "lies": True}}

# ---- the plants' colours ----
HAIR_GRASS = [(54, 78, 30), (112, 140, 52), (182, 196, 96)]           # yellow-green, glossy
HAIR_GRASS_DRY = [(92, 86, 46), (150, 140, 76), (204, 192, 124)]      # late summer, the old leaves straw
HAIR_CULMS = {"count": 8, "height": 0.16, "least": 0.55, "splay": 0.5, "lean": 0.15, "bend": 0.25, "nod": 0.3, "wide": 0.0018, "colours": [(110, 104, 66), (170, 160, 104)],
              "head": {"kind": "panicle", "colour": (150, 120, 120), "long": 0.045, "wide": 0.006, "branches": 5, "open": 0.4, "spikelets": 2, "share": 0.9}}
PEARLWORT = {"colours": [(40, 74, 26), (88, 140, 44), (160, 200, 86)], "size": 0.0022, "count": 1400, "vary": 0.05, "dots": [0.04, (226, 222, 150), 0.0016, (190, 200, 120)]}
PEARLWORT_RED = {"colours": [(72, 60, 30), (126, 120, 48), (186, 176, 92)], "size": 0.0022, "count": 1400, "vary": 0.06}   # sun-reddened, late season
MOSS_GOLD = {"colours": [(70, 74, 30), (128, 130, 52), (190, 182, 96)], "size": 0.012, "count": 1800, "vary": 0.06}       # Chorisodontium, golden-green
MOSS_GREEN = {"colours": [(36, 60, 26), (74, 110, 44), (140, 170, 84)], "size": 0.012, "count": 1800, "vary": 0.05}       # Polytrichum, dark green
MOSS_BROWN = {"colours": [(70, 52, 34), (116, 90, 58), (164, 138, 96)], "size": 0.012, "count": 1600, "vary": 0.06, "share": 0.6}   # dead and wind-burnt
GRAVEL = [(78, 74, 70), (112, 106, 98), (150, 144, 134)]               # the coast's dark gravel the plants sit among

KINDS = {
    # Antarctic hair grass: tufts of fine leaves 5-15 cm in the gravel, alone or a few together
    "hair_grass": ("grass", "S", 6, {
        "tufts": (1, 1), "height": 0.1, "blades": 90, "foot": 0.03, "splay": 0.85, "droop": 0.9, "power": 1.6, "wide": 0.0016, "colours": HAIR_GRASS, "dry": (196, 184, 120),
        "dry_share": 0.3, "flat": 0.25, "ruffle": 0.3, "least": 0.45, "culms": {**HAIR_CULMS, "count": 0},
        "looks": [
            {},
            {"culms": HAIR_CULMS, "height": 0.12},                                                               # flowering, late summer
            {"tufts": (3, 5), "across": 0.18, "deep": 0.06, "ends": 0.35, "height": 0.08, "blades": 60},        # a few small tufts together
            {"colours": HAIR_GRASS_DRY, "dry_share": 0.5, "height": 0.11, "culms": {**HAIR_CULMS, "count": 5}},
            {"height": 0.15, "foot": 0.04, "blades": 130, "culms": {**HAIR_CULMS, "count": 10, "height": 0.2}}, # a big tuft on deep soil
            {"tufts": (2, 3), "across": 0.12, "deep": 0.05, "height": 0.06, "blades": 50, "splay": 1.0},         # wind-pressed, small
        ]}),
    # Antarctic pearlwort: hard bright green cushions a few centimetres high among the stones
    "pearlwort": ("as_ground_cushion", "S", 6, {
        "wide": 0.14, "height": 0.04, "deep": 0.05, "lumps": (1, 2), "dense": 2.0, "mixed": 0.05, "runners": 0, "covers": [PEARLWORT], "stones": (0, 0),
        "looks": [
            {},
            {"wide": 0.18, "height": 0.05, "lumps": (2, 3)},
            {"wide": 0.08, "height": 0.025, "lumps": (1, 1)},
            {"covers": [PEARLWORT, PEARLWORT_RED], "wide": 0.16, "lumps": (2, 3)},
            {"wide": 0.12, "height": 0.035, "lumps": (2, 2)},
            {"covers": [PEARLWORT_RED], "wide": 0.1, "height": 0.03, "lumps": (1, 2)},
        ]}),
    # moss banks: turf on its own peat, from knee-high hummocks to deep banks
    "moss_bank": ("as_ground_cushion", "M", 6, {
        "wide": 2.6, "height": 0.45, "deep": 0.6, "lumps": (6, 9), "dense": 1.6, "mixed": 0.25, "runners": 0, "covers": [MOSS_GOLD, MOSS_GREEN, MOSS_BROWN], "stones": (2, 6), "stone": GRAVEL,
        "looks": [
            {},
            {"wide": 3.4, "height": 0.9, "lumps": (8, 11)},                                                     # a deep old bank
            {"wide": 1.6, "height": 0.3, "lumps": (4, 6), "covers": [MOSS_GREEN, MOSS_GOLD]},
            {"wide": 2.8, "height": 0.6, "covers": [MOSS_GOLD, MOSS_GOLD, MOSS_BROWN]},
            {"wide": 2.0, "height": 0.4, "covers": [MOSS_BROWN, MOSS_GOLD, MOSS_GREEN], "stones": (5, 9)},      # wind-burnt and broken up
            {"wide": 3.0, "height": 0.7, "lumps": (7, 10), "covers": [MOSS_GREEN, MOSS_GOLD, MOSS_GREEN]},
        ]}),
    "lichen_boulder": ("an_thing", "M", 8, {"forms": ["crusted", "pair crusted", "bird rock", "slab crusted"], "look": {"lichen": 0.65}}),
    "ventifact": ("an_thing", "M", 8, {"forms": ["dreikanter", "hollowed", "strewn stones", "fluted"], "look": {}}),
    "desert_pavement": ("an_thing", "M", 6, {"forms": ["pavement", "polygon edge"], "foot": 0.01, "shadow": 0.3, "look": {}}),
    "sastrugi": ("an_thing", "M", 8, {"forms": ["ridge field", "prow", "tiers", "scoured"], "cold": True, "shadow": 0.18, "foot": 0.015, "look": {}}),
    "pressure_ridge": ("an_thing", "M", 6, {"forms": ["ridge low", "ridge high", "ridge low"], "cold": True, "shadow": 0.25, "look": {}}),
}
