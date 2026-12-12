"""Painting solid things (stone, fallen timber, termite mounds) as sprites with clean edges.

Where paint.py lays flat shapes over one another, a solid thing is built here as a real shape in metres (x
to the right, y up from the ground, z toward the eye) out of two pieces: a `stone`, which is a rounded lump
that planes may be cut off, and a `limb`, a round length that may bend, thin and be sawn off. The eye looks
straight along z. For every pixel the nearest surface is found, with the way it faces, and it is then lit
as the trees are: by the sun (wood.SUN), by the open sky, and by its own shadow cast over itself. What a
surface is made of (its colour, stains, lichen, bark, and the small relief that catches the light) comes
from a `material`: a function of where each pixel is on the thing, in metres, so a big rock is not a small
one blown up.

So that it sits beside painted trees and is not a rendering pasted in, the light is not left smooth: it is
gathered into a few tones (crevice, shadow, half tone, light, top light) whose borders are broken into dabs,
warm in the sun and cool in the shade, and never black or white. A thing is cut off along a wandering
ground line instead of a ruled one, may have its own rubble lying in front of its foot, and carries a short
soft shadow where it meets the ground. It is painted at twice the final size and averaged down."""
import numpy as np
from PIL import Image
from scipy import ndimage

from paint import bleed, edges_clear, margin_of
from wood import SUN

OVER = 2
TONES = np.array([0.36, 0.52, 0.71, 0.88, 1.0])   # how bright each tone is, as a share of the sunlit colour
STEPS = np.array([0.13, 0.30, 0.52, 0.78])        # the light at which one tone gives way to the next
WARM = np.array([1.05, 1.0, 0.93])                # the sun's colour on what it lights
COOL = np.array([0.93, 0.96, 1.05])               # the sky's colour in the shade
SHADOW = np.array([34.0, 30.0, 34.0])             # the shadow where a thing meets the ground

_rng = np.random.default_rng(20261207)
_TABLE = _rng.random((64, 64, 64)).astype(np.float32)


# ---- noise: the same everywhere, measured in metres ----

def noise(p: np.ndarray, size: float, seed: float = 0.0) -> np.ndarray:
    """Smooth noise from 0 to 1 at the points p (n, 3), with lumps about `size` metres across."""
    q = p / size + seed * 17.3
    i = np.floor(q).astype(np.int64)
    f = (q - i).astype(np.float32)
    f = f * f * (3.0 - 2.0 * f)
    i0, i1 = i & 63, (i + 1) & 63
    x0, y0, z0, x1, y1, z1 = i0[:, 0], i0[:, 1], i0[:, 2], i1[:, 0], i1[:, 1], i1[:, 2]
    fx, fy, fz = f[:, 0], f[:, 1], f[:, 2]
    a = _TABLE[x0, y0, z0] * (1 - fx) + _TABLE[x1, y0, z0] * fx
    b = _TABLE[x0, y1, z0] * (1 - fx) + _TABLE[x1, y1, z0] * fx
    c = _TABLE[x0, y0, z1] * (1 - fx) + _TABLE[x1, y0, z1] * fx
    d = _TABLE[x0, y1, z1] * (1 - fx) + _TABLE[x1, y1, z1] * fx
    return (a * (1 - fy) + b * fy) * (1 - fz) + (c * (1 - fy) + d * fy) * fz


def cloud(p: np.ndarray, size: float, seed: float = 0.0, layers: int = 3) -> np.ndarray:
    """Noise with finer noise laid over it, 0 to 1."""
    total, weight, share = 0.0, 0.0, 1.0
    for n in range(layers):
        total = total + noise(p, size / 2 ** n, seed + n * 3.1) * share
        weight += share
        share *= 0.5
    return total / weight


_SKEW = np.array([[0.80, 0.36, -0.48], [-0.48, 0.80, -0.36], [0.36, 0.48, 0.80]])   # so dabs do not line up with the picture


def dabs(p: np.ndarray, size, seed: float = 0.0) -> np.ndarray:
    """A number from 0 to 1 that is the same all over one dab of the brush and different in the next. Dabs
    are about `size` metres across (three sizes, one for each axis of p, make strokes along the first),
    with edges that bend, so they read as paint and not as tiles."""
    size = np.broadcast_to(np.asarray(size, np.float64), (3,))
    least = size.min()
    bend = np.stack([noise(p, least * 3.0, seed + 5.0 + k * 4.0) - 0.5 + (noise(p, least * 0.9, seed + 6.0 + k * 4.0) - 0.5) * 0.45 for k in range(3)], axis=1)
    q = p / size
    if size.max() == least:
        q = q @ _SKEW
    i = np.floor(q + bend * 2.2 + seed * 7.7).astype(np.int64)
    return _TABLE[(i[:, 0] * 7 + i[:, 2] * 13) & 63, (i[:, 1] * 11 + i[:, 0] * 3) & 63, (i[:, 2] * 5 + i[:, 1] * 17) & 63]


def ramp(value, low: float, high: float):
    """0 below low, 1 above high, smooth between."""
    t = np.clip((value - low) / (high - low), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def mix(a, b, share):
    return a + (np.asarray(b) - a) * np.asarray(share)[..., None]


def turned(about_y: float = 0.0, tilt: float = 0.0, roll: float = 0.0) -> np.ndarray:
    """A frame turned `about_y` round the upright (so its side comes toward the eye), then tilted over to
    the right by `tilt` and toward the eye by `roll` (radians). Its columns are the thing's own axes."""
    c, s = np.cos(about_y), np.sin(about_y)
    turn = np.array([[c, 0.0, s], [0.0, 1.0, 0.0], [-s, 0.0, c]])
    c, s = np.cos(tilt), np.sin(tilt)
    over = np.array([[c, s, 0.0], [-s, c, 0.0], [0.0, 0.0, 1.0]])
    c, s = np.cos(roll), np.sin(roll)
    fore = np.array([[1.0, 0.0, 0.0], [0.0, c, -s], [0.0, s, c]])
    return fore @ over @ turn


class Solid:
    """The pieces of one thing, gathered before any painting."""

    def __init__(self, seed: int = 0, foot: float = 0.035, shadow: float = 0.4):
        self._parts = []      # (centre, frame, radii, cuts, tube, grounded)
        self._look = []       # for each part: (material, along, settings)
        self._seed = seed
        self._foot = foot     # how far the ground line wanders up and down, metres
        self._shadow = shadow

    def stone(self, centre, radii, material, frame=None, cuts=(), settings=None, grounded: bool = True, tube: bool = False, along: float = 0.0) -> int:
        """A rounded lump: an egg with these three half-widths along the axes of `frame` (its columns),
        less whatever lies beyond each cut. A cut is (way, far, face): what is further than `far` along
        `way` is taken off, both measured in the lump's own half-widths (so far = 1 just touches it), and
        `face` is the number of another part whose material the cut face shows, or None for the lump's own."""
        frame = np.eye(3) if frame is None else np.asarray(frame, np.float64)
        self._parts.append((np.asarray(centre, np.float64), frame, np.asarray(radii, np.float64), list(cuts), tube, grounded))
        self._look.append((material, along, settings or {}))
        return len(self._parts) - 1

    def face(self, centre, frame, radii, material, settings=None) -> int:
        """Not a shape: the look of a cut face (a sawn end, a fresh break). Its place within the face is
        measured from `centre` along `frame` in these half-widths. Give its number to a cut."""
        self._parts.append((np.asarray(centre, np.float64), np.asarray(frame, np.float64), np.asarray(radii, np.float64), None, False, False))
        self._look.append((material, 0.0, settings or {}))
        return len(self._parts) - 1

    def limb(self, points, radii, material, settings=None, squash=(1.0, 1.0), grounded: bool = True, sawn=(None, None), start: float = 0.0) -> None:
        """A round length through these points (n, 3) with these half-widths, as a string of beads close
        enough to be smooth. `squash` flattens it (its height, its width, as shares of round). `sawn` gives
        the face to show where the first and last ends are cut off square, instead of rounding them."""
        points = np.asarray(points, np.float64)
        radii = np.broadcast_to(np.asarray(radii, np.float64), (len(points),))
        lengths = np.linalg.norm(np.diff(points, axis=0), axis=1)
        far = np.concatenate([[0.0], np.cumsum(lengths)])
        if far[-1] <= 0.0:
            return
        count = int(np.clip(far[-1] / max(radii.min() * 0.3, far[-1] / 400.0), 2, 400)) + 1
        at = np.linspace(0.0, far[-1], count)
        centres = np.stack([np.interp(at, far, points[:, k]) for k in range(3)], axis=1)
        wide = np.interp(at, far, radii)
        ways = np.gradient(centres, axis=0)
        ways /= np.maximum(np.linalg.norm(ways, axis=1, keepdims=True), 1e-9)
        for n in range(count):
            frame = frame_along(ways[n])
            cuts = []
            for end, face in ((0, sawn[0]), (count - 1, sawn[1])):
                if face is not None and abs(n - end) * (at[1] - at[0]) < wide[n] * 1.2:
                    out = -ways[0] if end == 0 else ways[-1]
                    # the plane through the limb's end, written in this bead's own half-widths
                    way = (out @ frame) * np.array([wide[n], wide[n] * squash[0], wide[n] * squash[1]])
                    cuts.append((way, float(out @ (centres[end] - centres[n])), face))
            self.stone(centres[n], (wide[n], wide[n] * squash[0], wide[n] * squash[1]), material, frame, cuts, settings, grounded, tube=True, along=start + at[n])

    # ---- painting ----

    def paint(self, width: int, height: int) -> tuple[Image.Image, dict]:
        """The thing fitted into a picture this size, and where it stands in it (as paint.Plant.paint). It
        is painted a little smaller again if any of it, its shadow too, came inside the picture's margin."""
        smaller = 1.0
        while True:
            image, where = self._painted(width, height, smaller)
            if edges_clear(image) or smaller < 0.75:
                return image, where
            smaller *= 0.94

    def _painted(self, width: int, height: int, smaller: float) -> tuple[Image.Image, dict]:
        low, high = self._reach()
        margin = margin_of(width, height)
        # a quick small painting first, only to find how much room the thing really takes
        rough = 96.0 / max(high[0] - low[0], high[1] - low[1])
        solid, _, _, _ = self._nearest(rough, -low[0] * rough + 2, high[1] * rough + 2, int((high[0] - low[0]) * rough) + 5, int((high[1] - low[1]) * rough) + 5)
        rows, columns = np.flatnonzero(solid.any(axis=1)), np.flatnonzero(solid.any(axis=0))
        pad = 1.5 / rough
        # the shadow on the ground lies wider than the thing: a little to the left, more to the right, and below
        shadow = 1.0 if self._shadow > 0.0 else 0.0
        left_most = low[0] + (columns[0] - 2) / rough - pad - 0.13 * shadow
        right_most = low[0] + (columns[-1] - 1) / rough + pad + 0.17 * shadow
        lowest = min(high[1] - (rows[-1] - 1) / rough - pad, -0.16 * shadow)
        highest = high[1] - (rows[0] - 2) / rough + pad
        low, high = np.array([left_most, lowest]), np.array([right_most, highest])
        room = np.array([width - 2 * margin - 4, height - 2 * margin - 4], np.float64)
        scale = float(np.min(room / (high - low))) * OVER * smaller
        wide, tall = width * OVER, height * OVER
        left = (wide - (high[0] - low[0]) * scale) * 0.5 - low[0] * scale
        ground = tall - (margin + 2) * OVER + low[1] * scale

        solid, depth, facing, part = self._nearest(scale, left, ground, wide, tall)
        rows, columns = np.nonzero(solid)
        p = np.stack([(columns + 0.5 - left) / scale, (ground - rows - 0.5) / scale, depth[rows, columns]], axis=1)
        n = facing[rows, columns]
        which = part[rows, columns]
        colour = np.zeros((len(p), 3))
        relief = np.zeros(len(p))
        centres = np.array([c for c, *_ in self._parts])
        frames = np.array([f for _, f, *_ in self._parts])
        for material in {look[0] for look in self._look}:
            mine = np.flatnonzero(np.array([look[0] is material for look in self._look])[which])
            if not len(mine):
                continue
            ids = which[mine]
            own = np.zeros((len(mine), 3))  # each pixel's place on its own part: along it and across it, metres
            for a in range(0, len(mine), 200000):
                own[a:a + 200000] = np.einsum("nj,nji->ni", p[mine[a:a + 200000]] - centres[ids[a:a + 200000]], frames[ids[a:a + 200000]])
            own[:, 0] += np.array([look[1] for look in self._look])[ids]
            settings = {key: np.array([look[2].get(key, default) for look in self._look])[ids] for key, default in material.settings.items()}
            colour[mine], relief[mine] = material(p[mine], own, n[mine], settings)

        # the small relief of the surface turns the light a little
        bumps = np.zeros(solid.shape, np.float32)
        bumps[rows, columns] = relief
        slope_y, slope_x = np.gradient(ndimage.gaussian_filter(bumps, 0.7))
        push = np.stack([-slope_x[rows, columns], slope_y[rows, columns]], axis=1) * scale
        push = np.clip(push, -1.2, 1.2)
        n = n + np.concatenate([push, np.zeros((len(p), 1))], axis=1)
        n /= np.linalg.norm(n, axis=1, keepdims=True)

        lit = self._lit(solid, depth, scale)[rows, columns]
        hollow = self._hollows(solid, depth, scale)[rows, columns]
        near_ground = 0.84 + 0.16 * ramp(p[:, 1], 0.0, 0.18)
        sun = np.clip(n @ SUN, 0.0, 1.0) * lit
        sky = (0.5 + 0.5 * n[:, 1]) * hollow * near_ground
        light = (sun * 1.0 + sky * 0.42) / 1.42 + 0.05 * np.clip(-n[:, 1], 0.0, 1.0) * (1.0 - ramp(p[:, 1], 0.0, 0.5))
        light = light * (0.9 + 0.1 * hollow) + (dabs(p, 0.1, self._seed + 1.0) - 0.5) * 0.07 + (noise(p, 0.4, self._seed + 2.0) - 0.5) * 0.04
        tone = np.full(len(p), TONES[0])
        for step, (a, b) in zip(STEPS, zip(TONES[:-1], TONES[1:])):
            tone += (b - a) * ramp(light, step - 0.018, step + 0.018)
        tone *= 0.97 + 0.06 * dabs(p, 0.06, self._seed + 3.0)
        in_sun = ramp(light, STEPS[1] - 0.05, STEPS[1] + 0.05)
        grey = colour.mean(axis=1, keepdims=True)
        colour = mix(grey + (colour - grey) * 0.88, colour, in_sun)  # shade is a little greyer
        colour = colour * tone[:, None] * mix(np.broadcast_to(COOL, colour.shape), WARM, in_sun)

        picture = np.zeros((tall, wide, 4), np.float32)
        picture[rows, columns, :3] = np.clip(colour, 0.0, 255.0) / 255.0
        picture[rows, columns, 3] = 1.0
        if self._shadow > 0.0:
            self._meet_the_ground(picture, solid, scale, ground)
        _drop_floating(picture, ground)
        final = _averaged(picture)
        clear = final[..., 3] > 0
        rows, columns = np.flatnonzero(clear.any(axis=1)), np.flatnonzero(clear.any(axis=0))
        where = {"per_m": scale / OVER, "x": left / OVER, "ground": ground / OVER,
                 "top": int(rows[0]), "bottom": int(rows[-1]) + 1, "left": int(columns[0]), "right": int(columns[-1]) + 1}
        return Image.fromarray(final), where

    def _reach(self):
        low, high = np.array([np.inf, np.inf]), np.array([-np.inf, -np.inf])
        for centre, frame, radii, cuts, _, grounded in self._parts:
            if cuts is None:
                continue
            reach = np.sqrt(((frame[:2] * radii) ** 2).sum(axis=1))
            low = np.minimum(low, centre[:2] - reach)
            high = np.maximum(high, centre[:2] + reach)
        low[1] = max(low[1], -0.6)
        return low - 0.05, high + 0.05

    def _nearest(self, scale: float, left: float, ground: float, wide: int, tall: int):
        """For each pixel: whether anything is there, how near the eye its surface is (metres), which way
        the surface faces, and which part it belongs to."""
        depth = np.full((tall, wide), -np.inf, np.float64)
        facing = np.zeros((tall, wide, 3), np.float32)
        part = np.full((tall, wide), -1, np.int32)
        columns = np.arange(wide)
        x_of = (columns + 0.5 - left) / scale
        # the ground line: not ruled, and notched here and there
        along = np.stack([x_of, np.zeros(wide), np.full(wide, self._seed * 0.37)], axis=1)
        line = (cloud(along, 0.5, 3.0, 3) - 0.5) * 2.4 * self._foot - 1.0 * self._foot * ramp(noise(along, 0.16, 8.0), 0.7, 0.9)
        for number, (centre, frame, radii, cuts, tube, grounded) in enumerate(self._parts):
            if cuts is None:
                continue
            reach = np.sqrt(((frame[:2] * radii) ** 2).sum(axis=1))
            c0 = max(int(np.floor(left + (centre[0] - reach[0]) * scale)), 0)
            c1 = min(int(np.ceil(left + (centre[0] + reach[0]) * scale)) + 1, wide)
            r0 = max(int(np.floor(ground - (centre[1] + reach[1]) * scale)), 0)
            r1 = min(int(np.ceil(ground - (centre[1] - reach[1]) * scale)) + 1, tall)
            if c1 <= c0 or r1 <= r0:
                continue
            x = (np.arange(c0, c1) + 0.5 - left) / scale - centre[0]
            y = (ground - np.arange(r0, r1) - 0.5) / scale - centre[1]
            # in the lump's own half-widths a point is u0 + z * w, and the lump is where that is no longer than 1
            u0 = (x[None, :, None] * frame[0] + y[:, None, None] * frame[1] - centre[2] * frame[2]) / radii
            w = frame[2] / radii
            a = w @ w
            b = u0 @ w
            under = b * b - a * ((u0 * u0).sum(axis=2) - 1.0)
            here = under > 0.0
            root = np.sqrt(np.where(here, under, 0.0))
            front = (-b + root) / a
            back = (-b - root) / a
            shown = np.full(front.shape, -1, np.int32)   # which cut each pixel shows, if any
            for at, (way, far, _) in enumerate(cuts):
                way = np.asarray(way, np.float64)
                lean = way @ w
                gone = u0 @ way
                if abs(lean) < 1e-9:
                    here &= gone <= far
                    continue
                edge = (far - gone) / lean
                if lean > 0.0:
                    cut = edge < front
                    front = np.where(cut, edge, front)
                    shown = np.where(cut, at, shown)
                else:
                    back = np.maximum(back, edge)
            here &= front > back
            if grounded:
                here &= y[:, None] + centre[1] >= line[None, c0:c1]
            z = front
            here &= z > depth[r0:r1, c0:c1]
            if not here.any():
                continue
            u = u0 + front[..., None] * w
            if tube:
                u = u * np.array([0.0, 1.0, 1.0])
            way_out = (u / radii) @ frame.T
            ids = np.full(front.shape, number, np.int32)
            for at, (way, far, face) in enumerate(cuts):
                of = shown == at
                if of.any():
                    way_out[of] = (np.asarray(way) / radii) @ frame.T
                    if face is not None:
                        ids[of] = face
            way_out /= np.maximum(np.linalg.norm(way_out, axis=2, keepdims=True), 1e-9)
            depth[r0:r1, c0:c1][here] = z[here]
            facing[r0:r1, c0:c1][here] = way_out[here]
            part[r0:r1, c0:c1][here] = ids[here]
        return part >= 0, depth, facing, part

    def _lit(self, solid, depth, scale: float) -> np.ndarray:
        """How much of the sun reaches each pixel past the rest of the thing (1 all of it, 0 none)."""
        tall, wide = solid.shape
        shade = np.zeros(solid.shape, bool)
        far = 0.02
        while far < 3.0:
            dx, dy = int(round(SUN[0] * far * scale)), int(round(-SUN[1] * far * scale))
            if abs(dx) < wide and abs(dy) < tall and (dx or dy):
                moved = np.full(solid.shape, -np.inf)
                moved[max(-dy, 0):tall - max(dy, 0), max(-dx, 0):wide - max(dx, 0)] = depth[max(dy, 0):tall - max(-dy, 0), max(dx, 0):wide - max(-dx, 0)]
                shade |= moved > depth + SUN[2] * far + 0.012 + 0.03 * far
            far *= 1.22
        return 1.0 - ndimage.gaussian_filter(shade.astype(np.float32), 1.2) * solid

    def _hollows(self, solid, depth, scale: float) -> np.ndarray:
        """How open each pixel is to the sky: less in creases and gaps, where the surface lies deeper than
        what is round it."""
        open_to = np.ones(solid.shape, np.float32)
        for reach, weight in ((0.05, 0.5), (0.16, 0.5)):
            sigma = reach * scale
            flat = np.where(solid, depth, 0.0).astype(np.float32)
            cover = ndimage.gaussian_filter(solid.astype(np.float32), sigma)
            around = ndimage.gaussian_filter(flat, sigma) / np.maximum(cover, 1e-4)
            open_to -= weight * np.clip((around - depth) / reach, 0.0, 1.0) * 0.8
        return np.clip(np.where(solid, open_to, 1.0), 0.3, 1.0)

    def _meet_the_ground(self, picture, solid, scale: float, ground: float) -> None:
        """A short soft shadow where the thing meets the ground, under its foot and a little to the right."""
        tall, wide = solid.shape
        low = np.zeros(solid.shape, np.float32)
        top = max(int(ground - 0.3 * scale), 0)
        low[top:] = solid[top:]
        reach = 0.05 * scale
        cast = ndimage.shift(ndimage.gaussian_filter(low, reach), (reach * 0.55, reach * 0.4), order=1)
        rows = (ground - np.arange(tall) - 0.5) / scale  # metres above the ground line
        cast *= (ramp(rows, -0.14, -0.03) * (1.0 - ramp(rows, 0.1, 0.3)))[:, None]
        cast = np.clip(cast * 1.6, 0.0, 1.0) * self._shadow * (1.0 - picture[..., 3])
        picture[..., :3] = np.where(picture[..., 3:4] == 0.0, SHADOW / 255.0, picture[..., :3])
        picture[..., 3] += cast


def _averaged(painted: np.ndarray) -> np.ndarray:
    """The painting brought down to its final size, each colour weighed by how solid it is, and the thing's
    colour carried out over the empty pixels round it (paint.bleed)."""
    rows, columns = painted.shape[0] // OVER, painted.shape[1] // OVER
    blocks = lambda a: a.reshape(rows, OVER, columns, OVER, -1).mean(axis=(1, 3))
    covered = blocks(painted[..., 3:4])
    colour = blocks(painted[..., :3] * painted[..., 3:4]) / np.maximum(covered, 1e-6)
    return bleed(np.dstack([colour, covered]))


def frame_along(way: np.ndarray) -> np.ndarray:
    """A frame whose first axis is `way`, second as near upright as it can be, third toward the eye or away."""
    up = np.array([0.0, 1.0, 0.0]) if abs(way[1]) < 0.9 else np.array([0.0, 0.0, 1.0])
    second = up - (up @ way) * way
    second /= np.linalg.norm(second)
    return np.stack([way, second, np.cross(way, second)], axis=1)


def material(**settings):
    """Marks a function (p, own, n, settings) -> (colour (n, 3) in sunlight, relief (n,) in metres) as a
    material, with the settings a part may give and what each is when it does not."""
    def mark(function):
        function.settings = settings
        return function
    return mark


def _drop_floating(picture, ground: float) -> None:
    """Takes away any piece of the picture that hangs in the air: a part that touches nothing that reaches
    the ground (a stone put behind a heap whose foot is hidden, a slab lifted off a sheet). Seen side-on,
    with sky between it and the rest, it reads as a chunk floating above the rock (Jim, 2026-12-11)."""
    from scipy import ndimage
    solid = picture[..., 3] > 0.05
    parts, count = ndimage.label(solid, structure=np.ones((3, 3)))
    if count < 2:
        return
    lowest = ndimage.maximum(np.arange(solid.shape[0])[:, None] * np.ones_like(solid, int), parts, range(1, count + 1))
    sizes = ndimage.sum(solid, parts, range(1, count + 1))
    rows = np.flatnonzero(solid.any(axis=1))
    tall = max(ground - rows[0], 1.0)
    for n in range(count):
        if ground - lowest[n] > max(4.0 * OVER, 0.03 * tall) and sizes[n] < 0.25 * sizes.max():
            picture[parts == n + 1] = 0.0
