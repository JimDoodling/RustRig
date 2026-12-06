"""Tyres and rims seen side-on, drawn from their real measurements.

A wheel is worked out pixel by pixel as a shape with depth: for every point, how far it stands out toward the
eye (the bulge of a sidewall, a lug, the dish of a rim, a bolt head). From that depth come the three pictures
the game's finish shader puts together (see game/shaders/finish.gdshader):

  name.png          what each part is made of, evenly lit: rubber, bare steel, aluminium. No shading at all.
  name_finish.png   red: where paint goes. green: where wear starts first (edges, lips, tread).
                    blue: the shading that does not depend on where the light is: hollows are darker, raised
                    edges a little brighter. Mid grey means "leave as it is".
  name_bumps.png    which way each point of the surface faces (red: right, green: down, blue: toward the eye),
                    so the game can light a wheel from above however far it has turned.

Keeping the shading out of the first picture is what lets the game repaint a part, rust it, or one day light
it properly, without the art being made again. Lengths are metres; angles are radians, anticlockwise."""
import numpy as np
from scipy import ndimage

from paint import bleed

OVER = 3  # times the final size the working is done at

RUBBER = np.array([47.0, 45.0, 44.0])
RUBBER_WORN = np.array([70.0, 67.0, 63.0])    # the scuffed tops of lugs and raised edges
STEEL = np.array([122.0, 120.0, 118.0])        # bare or primed steel under a steel wheel's paint
ALUMINIUM = np.array([186.0, 188.0, 190.0])
PLATED = np.array([208.0, 208.0, 212.0])       # nuts and caps
DARK = np.array([16.0, 15.0, 15.0])            # what shows through a hole: the brake and hub in shadow


class Shape:
    """A square picture `size` pixels across with `per_m` of them to a metre, being worked out."""

    def __init__(self, size: int, per_m: float):
        self.size = size
        self.per_m = per_m
        n = size * OVER
        at = (np.arange(n) + 0.5) / OVER - size / 2.0
        self.x, down = np.meshgrid(at / per_m, at / per_m)
        self.y = -down
        self.r = np.hypot(self.x, self.y)
        self.angle = np.arctan2(self.y, self.x)
        self.soft = 0.75 / per_m                    # most of one final pixel, in metres: the width of a soft edge
        self.solid = np.zeros((n, n))                # 0 where there is nothing, 1 where the wheel is
        self.height = np.zeros((n, n))               # metres toward the eye
        self.colour = np.zeros((n, n, 3))
        self.paint = np.zeros((n, n))
        self.wear = np.zeros((n, n))

    def edge(self, inside: np.ndarray) -> np.ndarray:
        """0..1 from a distance in metres that is positive inside a shape: a soft edge one pixel wide."""
        return np.clip(inside / self.soft + 0.5, 0.0, 1.0)

    def lay(self, cover: np.ndarray, colour=None, paint=None, wear=None) -> None:
        """Put a material over what is there, as far as `cover` (0..1) says."""
        if colour is not None:
            self.colour += (np.asarray(colour, np.float64) - self.colour) * cover[..., None]
        if paint is not None:
            self.paint += (paint - self.paint) * cover
        if wear is not None:
            self.wear += (wear - self.wear) * cover

    def around(self, count: int, turn: float = 0.0) -> tuple[np.ndarray, np.ndarray]:
        """For `count` things set evenly round the wheel: for every point, which one it is nearest (0..count-1)
        and its angle from that one's middle line, in radians."""
        pitch = 2.0 * np.pi / count
        along = (self.angle - turn) / pitch
        which = np.floor(along + 0.5)
        return which.astype(int) % count, (along - which) * pitch

    def pictures(self) -> dict:
        """The three pictures, at their final size."""
        size, n = self.size, self.size * OVER
        smooth = ndimage.gaussian_filter(self.height, OVER * 0.8)
        per_step = 1.0 / (self.per_m * OVER)
        slope_down, slope_right = np.gradient(smooth, per_step)
        facing = np.dstack([-slope_right, -slope_down, np.ones((n, n))])
        facing /= np.linalg.norm(facing, axis=2, keepdims=True)
        # shading that needs no light: a point lower than what is round it is in a hollow, a higher one is an edge
        wide = ndimage.gaussian_filter(self.height, OVER * 5.0)
        near = ndimage.gaussian_filter(self.height, OVER * 1.6)
        hollow = np.clip((wide - self.height) / 0.012, 0.0, 1.0)
        ridge = np.clip((self.height - near) / 0.004, 0.0, 1.0)
        shade = 0.5 * (1.0 - 0.55 * hollow) * (0.8 + 0.2 * facing[..., 2]) + 0.16 * ridge
        wear = np.clip(self.wear + 0.5 * ridge, 0.0, 1.0)

        def down(a):
            return a.reshape(size, OVER, size, OVER, -1).mean(axis=(1, 3))

        solid = down(self.solid)
        weight = np.maximum(solid, 1e-6)
        colour = down(self.colour * self.solid[..., None]) / weight
        face = down(facing * self.solid[..., None]) / weight
        face /= np.maximum(np.linalg.norm(face, axis=2, keepdims=True), 1e-6)
        finish = np.dstack([down(self.paint * self.solid), down(wear * self.solid), down(shade * self.solid)]) / weight
        return {
            "": bleed(np.dstack([colour / 255.0, solid])),
            "_finish": _spread(np.clip(finish, 0.0, 1.0), solid),
            "_bumps": _spread(face * 0.5 + 0.5, solid),
        }


def _spread(values: np.ndarray, solid: np.ndarray) -> np.ndarray:
    """A picture with no alpha of its own, its values carried outward past the wheel's edge so that nothing
    odd is blended in where the game shrinks it."""
    return bleed(np.dstack([values, solid]))[..., :3]


def _pulse(shape: Shape, offset: np.ndarray, half: float, at_radius: np.ndarray) -> np.ndarray:
    """0..1 across a block `half` radians either side of its middle line, soft-edged, measured at a radius."""
    return shape.edge((half - np.abs(offset)) * at_radius)


def _box(along: np.ndarray, across: np.ndarray, half_along: float, half_across: float, corner: float) -> np.ndarray:
    """Distance inside a box with rounded corners (positive inside), metres."""
    qa = np.abs(along) - (half_along - corner)
    qb = np.abs(across) - (half_across - corner)
    outside = np.hypot(np.maximum(qa, 0.0), np.maximum(qb, 0.0))
    return corner - outside - np.minimum(np.maximum(qa, qb), 0.0)


def _grain(shape: Shape, seed: int) -> np.ndarray:
    """Slow unevenness about 1, the same every time: rubber and cast metal are never one flat colour."""
    rng = np.random.default_rng(seed)
    n = shape.size * OVER
    blotch = ndimage.gaussian_filter(rng.normal(0.0, 1.0, (n, n)), OVER * 5.0)
    blotch /= max(float(np.abs(blotch).max()), 1e-9)
    rings = np.interp(shape.r, np.linspace(0.0, shape.r.max(), 160), ndimage.gaussian_filter1d(rng.normal(0.0, 1.0, 160), 2.0))
    return 1.0 + 0.05 * blotch + 0.035 * rings


# ---- tyres ----

def tyre(spec: dict, size: int, margin: int) -> dict:
    """A tyre from its entry in the parts list: its real radius, rim size, lug depth and how much of its
    tread is groove decide the outline; `look` says what kind of tread it is."""
    look = spec["look"]
    radius, rim, deep, void = spec["radius"], spec["rim_radius"], spec["lug_depth"], spec["lug_void"]
    shape = Shape(size, (size / 2.0 - margin) / radius)
    r = shape.r
    carcass = radius - deep
    lugs = look["lugs"]
    half_lug = np.pi / lugs * (1.0 - void)
    lean = look.get("sweep", 0.0)                       # bars that lean back as they run down the sidewall
    swept = shape.angle + lean * (carcass - r) / radius
    _, offset = shape.around(lugs)
    which, swept_offset = _around(swept, lugs)
    tread = _pulse(shape, offset, half_lug, np.full_like(r, radius))
    # the far row of lugs shows through the gaps of the near one, half a step round
    _, far_offset = shape.around(lugs, np.pi / lugs)
    far = _pulse(shape, far_offset, half_lug, np.full_like(r, radius)) if look.get("staggered", True) else np.zeros_like(r)

    body = shape.edge(carcass - r) * shape.edge(r - (rim - 0.006))
    near_lugs = tread * shape.edge(radius - r) * shape.edge(r - (carcass - 0.004))
    far_lugs = far * shape.edge(radius - 0.12 * deep - r) * shape.edge(r - (carcass - 0.004))
    shape.solid = np.maximum(body, np.maximum(near_lugs, far_lugs))

    # the sidewall bulges toward the eye between the rim and the tread's shoulder
    span = carcass - rim
    across = np.clip((r - rim) / span, 0.0, 1.0)
    bulge = look.get("bulge", 0.16) * span
    shape.height = bulge * np.clip(1.0 - (2.0 * across - 1.0) ** 2, 0.0, 1.0) ** 0.6
    shape.height = np.where(r > carcass, -0.4 * bulge * np.clip((r - carcass) / max(deep, 1e-6), 0.0, 1.0), shape.height)
    shape.height -= 0.02 * far_lugs * (1.0 - near_lugs)

    shade = _grain(shape, lugs * 7 + int(radius * 1000))
    shape.lay(shape.solid, RUBBER[None, None, :] * shade[..., None], 0.0, 0.2 + 0.5 * across)
    shape.lay(far_lugs * (1.0 - near_lugs) * (r > carcass), RUBBER * 0.62)
    shape.lay(near_lugs * (r > carcass), RUBBER_WORN * 0.86, None, 0.9)

    # shoulder blocks: the tread's lugs carry on a way down the sidewall, every other one further
    reach = look.get("side", 0.14) * span
    if reach > 0.0:
        long = np.where(which % 2 == 0, 1.0, look.get("side_short", 0.6))
        down = shape.edge(r - (carcass - reach * long)) * shape.edge(carcass + 0.002 - r)
        block = _pulse(shape, swept_offset, half_lug * look.get("side_wide", 1.0), r) * down
        shape.height += look.get("side_high", 0.005) * block
        shape.lay(block * 0.6, RUBBER_WORN * 0.8)
    # rings moulded into the sidewall: a guard just outside the rim, and a fine one further out
    for at, wide, high in ((rim + 0.016, 0.007, 0.004), (rim + span * 0.52, 0.003, 0.0015)):
        ring = shape.edge(wide - np.abs(r - at))
        shape.height += high * ring
    # raised marks in three places round the sidewall, as a maker's lettering is: they also show the wheel turning
    for start in (0.3, 2.4, 4.5):
        for k in range(look.get("marks", 5)):
            middle = start + k * 0.085
            offset_here = np.angle(np.exp(1j * (shape.angle - middle)))
            mark = shape.edge(_box((r - (rim + span * 0.34)), offset_here * r, span * 0.07, 0.011 * (0.6 + 0.4 * ((k * 7) % 3) / 2.0), 0.003))
            shape.height += 0.002 * mark
            shape.lay(mark * 0.35, RUBBER_WORN * 0.8)
    return shape.pictures()


def _around(angle: np.ndarray, count: int) -> tuple[np.ndarray, np.ndarray]:
    pitch = 2.0 * np.pi / count
    along = angle / pitch
    which = np.floor(along + 0.5)
    return which.astype(int) % count, (along - which) * pitch


# ---- rims ----

def rim(spec: dict, size: int, margin: int) -> dict:
    """A rim, drawn 1 across its outer lip: the game sizes it to whatever tyre it is fitted to. `look` gives
    the metal, how deep the face sits, the openings round it, and its nuts, cap and ring."""
    look = spec["look"]
    outer = 0.235                                   # worked out as a 17 inch rim, lip included
    shape = Shape(size, (size / 2.0 - margin) / outer)
    r = shape.r
    metal = ALUMINIUM if look.get("metal", "steel") == "aluminium" else STEEL
    shape.solid = shape.edge(outer - r)
    shape.lay(shape.solid, metal[None, None, :] * _grain(shape, len(look) * 31 + int(look.get("deep", 0.03) * 1000))[..., None], 1.0, 0.25)

    lip = 0.93 * outer
    face = look.get("face", 0.80) * outer           # where the barrel ends and the face begins
    deep = look.get("deep", 0.03)
    # the lip is a rolled edge; inside it the barrel drops to the face, which rises again toward the hub
    shape.height = np.where(r > lip, 0.012 * np.sin(np.pi * np.clip((r - lip) / (outer - lip), 0.0, 1.0)) ** 0.8, 0.0)
    drop = np.clip((lip - r) / (lip - face), 0.0, 1.0)
    shape.height -= deep * (drop * drop * (3.0 - 2.0 * drop))
    shape.height += look.get("dome", 0.5) * deep * np.clip(1.0 - r / face, 0.0, 1.0) ** 0.7
    shape.wear += 0.45 * shape.edge(r - lip)

    ring = look.get("ring")                         # a bead lock: a bolted ring that clamps the tyre on
    if ring:
        band = shape.edge(r - ring["from"] * outer) * shape.solid
        shape.height = np.where(band > 0.5, 0.004 + 0.003 * shape.edge(r - 0.975 * outer), shape.height)
        shape.lay(band, ALUMINIUM * 0.97, 0.0, 0.5)
        _studs(shape, ring["bolts"], 0.5 * (ring["from"] + 1.0) * outer, ring.get("size", 0.022) * outer, 0.004, PLATED * 0.9)

    for opening in look.get("openings", []):
        which, offset = shape.around(opening["count"], opening.get("turn", 0.0))
        if "radius" in opening:                     # round holes
            centre = opening["at"] * outer
            inside = opening["radius"] * outer - np.hypot(r * np.cos(offset) - centre, r * np.sin(offset))
        else:                                       # windows from one radius to another, a share of the way round
            low, high = opening["from"] * outer, opening["to"] * outer
            half_angle = np.pi / opening["count"] * opening["share"]
            taper = opening.get("taper", 0.0)        # more than 0: narrower toward the hub, as between spokes
            wide = half_angle * (r if taper == 0.0 else (high * (1.0 - taper) + r * taper))
            corner = opening.get("corner", 0.25) * min(high - low, 2.0 * half_angle * low) * 0.5
            qa = np.abs(r - (low + high) * 0.5) - ((high - low) * 0.5 - corner)
            qb = np.abs(offset * r) - (np.minimum(wide, half_angle * r) - corner)
            inside = corner - np.hypot(np.maximum(qa, 0.0), np.maximum(qb, 0.0)) - np.minimum(np.maximum(qa, qb), 0.0)
        hole = shape.edge(inside)
        bevel = np.clip(inside / 0.005 + 1.0, 0.0, 1.0) * (1.0 - hole)   # the metal turns in toward a hole
        shape.height -= 0.006 * bevel
        shape.height = np.where(hole > 0.5, -deep - 0.05, shape.height)
        shape.lay(hole, DARK, 0.0, 0.0)
        shape.wear += 0.3 * bevel

    hub = look.get("hub")                           # the raised middle the nuts sit on
    if hub:
        pad = shape.edge(hub["radius"] * outer - r)
        shape.height += hub.get("high", 0.008) * pad
    nuts = look.get("nuts")
    if nuts:
        _studs(shape, nuts["count"], nuts["at"] * outer, nuts.get("size", 0.05) * outer, 0.012, PLATED, sides=6)
    cap = look.get("cap")                           # a cap over the hub's end, or the open end of the hub itself
    if cap:
        reach = cap["radius"] * outer
        cover = shape.edge(reach - r)
        if cap.get("open", False):
            shape.height = np.where(cover > 0.5, -deep - 0.03, shape.height)
            shape.lay(cover, DARK * 1.6, 0.0, 0.0)
        else:
            shape.height = np.where(cover > 0.5, _hub_top(look) + 0.02 * np.sqrt(np.clip(1.0 - (r / reach) ** 2, 0.0, 1.0)), shape.height)
            shape.lay(cover, PLATED if cap.get("plated", True) else metal, 0.0 if cap.get("plated", True) else 1.0, 0.2)
    if look.get("valve", True):                     # the valve stem: one small thing that shows the wheel turning
        at = np.array([np.cos(1.9), np.sin(1.9)]) * (face + (lip - face) * 0.45)
        stem = shape.edge(0.02 * outer - np.hypot(shape.x - at[0], shape.y - at[1]))
        shape.height += 0.01 * stem
        shape.lay(stem, DARK * 2.2, 0.0, 0.0)
    return shape.pictures()


def _hub_top(look: dict) -> float:
    """How far the top of the hub pad stands above the wheel's lip line (below it, mostly)."""
    hub = look.get("hub")
    deep = look.get("deep", 0.03)
    return -deep + look.get("dome", 0.5) * deep + (hub.get("high", 0.008) if hub else 0.0)


def _studs(shape: Shape, count: int, at: float, radius: float, high: float, colour, sides: int = 0) -> None:
    """Bolt heads or wheel nuts evenly round a circle; with `sides`, flat-sided as a nut is."""
    _, offset = shape.around(count)
    dx, dy = shape.r * np.cos(offset) - at, shape.r * np.sin(offset)
    away = np.hypot(dx, dy)
    if sides:
        turn = np.arctan2(dy, dx)
        away = away * np.cos((turn % (2.0 * np.pi / sides)) - np.pi / sides)   # distance to the nearest flat
    head = shape.edge(radius - away)
    shape.height += high * head * (0.7 + 0.3 * np.clip(1.0 - away / radius, 0.0, 1.0))
    shape.lay(head, colour, 0.0, 0.35)
