"""Painting a plant as a sprite with clean edges.

A plant is made as shapes in its own metres (x to the right, y up from the ground it stands on, z toward
the eye) and nothing is drawn until all of it is known. So the picture is fitted to the whole plant, with a
clear margin all round, and nothing can be cut off by the frame. It is painted far shapes first at several
times the final size and averaged down, so every edge is the true share of each pixel the plant covers:
no keying, no cutting out, no fringe. Colour is then carried outward into the empty pixels, so when the
game shrinks or stretches the sprite no dark or pale rim can creep in from outside the plant."""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

OVER = 3     # times the final size the painting is done at
MARGIN = 6   # the fewest clear pixels kept all round the plant in the final picture


def margin_of(width: int, height: int) -> int:
    """The clear pixels to keep round a plant in a picture this size: a sixteenth of its shorter side. The
    game draws far plants from the picture made 2, 4, 8 and 16 times smaller, and the margin must still be a
    whole pixel there or the plant would run into the picture's edge and be cut square."""
    return max(MARGIN, min(width, height) // 16)


class Plant:
    """The shapes of one plant, gathered before any painting."""

    def __init__(self):
        self._polygons = []  # (z, [(x, y), ...], (r, g, b))
        self._lines = []     # (z, [(x, y), ...], width in metres, (r, g, b))
        self.leafing = 0     # over 0 while leaves are being painted (make_flora_art wraps the leaf painters)
        self._leaf_polygons = set()   # which shapes are leaves (and flowers and fruit): left off a bare twin
        self._leaf_lines = set()
        self.low = np.array([np.inf, np.inf])
        self.high = np.array([-np.inf, -np.inf])

    def polygon(self, z: float, points, colour) -> None:
        points = np.asarray(points, np.float64)
        if self.leafing:
            self._leaf_polygons.add(len(self._polygons))
        self._polygons.append((z, points, _colour(colour)))
        self.low = np.minimum(self.low, points.min(axis=0))
        self.high = np.maximum(self.high, points.max(axis=0))

    def veil(self, z: float, points, colour, solid: float) -> None:
        """A see-through polygon, `solid` 0 to 1, laid over what is painted under it: the edge of a sand
        mound fading into the ground the plant stands on, so no hard rim of the wrong sand shows."""
        self.polygon(z, points, colour)
        z, points, c = self._polygons[-1]
        self._polygons[-1] = (z, points, c[:3] + (int(round(255 * min(max(solid, 0.0), 1.0))),))

    def line(self, z: float, points, width: float, colour) -> None:
        points = np.asarray(points, np.float64)
        if self.leafing:
            self._leaf_lines.add(len(self._lines))
        self._lines.append((z, points, width, _colour(colour)))
        self.low = np.minimum(self.low, points.min(axis=0) - width * 0.5)
        self.high = np.maximum(self.high, points.max(axis=0) + width * 0.5)

    def disc(self, z: float, centre, radius: float, colour, sides: int = 10, squash: float = 1.0, turn: float = 0.0) -> None:
        angles = np.linspace(0.0, 2.0 * np.pi, sides, endpoint=False)
        ring = np.stack([np.cos(angles) * radius, np.sin(angles) * radius * squash], axis=1)
        if turn:
            ring = ring @ np.array([[np.cos(turn), np.sin(turn)], [-np.sin(turn), np.cos(turn)]])
        self.polygon(z, ring + np.asarray(centre), colour)

    def empty(self) -> bool:
        return not self._polygons and not self._lines

    def leaves(self) -> int:
        """How many of its shapes are leaves (and flowers and fruit)."""
        return len(self._leaf_polygons) + len(self._leaf_lines)

    def paint(self, width: int, height: int, bare: bool = False) -> tuple[Image.Image, dict]:
        """The plant fitted into a picture this size. Also where it stands in it: the pixels to a metre,
        the column of x = 0, the row of the ground (y = 0), and its top, left and right edges. `bare`: its
        leaves are left off (and nothing else changes: it is fitted to the leafy plant's frame, so the two
        pictures lie exactly one over the other)."""
        margin = margin_of(width, height)
        room = np.array([width - 2 * margin, height - 2 * margin], np.float64)
        size = np.maximum(self.high - self.low, 1e-6)
        scale = float(np.min(room / size)) * OVER  # painting pixels to a metre
        # centred side to side, standing on the bottom margin
        left = (width * OVER - (self.high[0] - self.low[0]) * scale) * 0.5 - self.low[0] * scale
        ground = height * OVER - margin * OVER + self.low[1] * scale
        image = Image.new("RGBA", (width * OVER, height * OVER), (0, 0, 0, 0))
        draw = ImageDraw.Draw(image)
        shapes = [(z, 0, n) for n, (z, _, _) in enumerate(self._polygons) if not (bare and n in self._leaf_polygons)]
        shapes += [(z, 1, n) for n, (z, _, _, _) in enumerate(self._lines) if not (bare and n in self._leaf_lines)]
        shapes.sort()
        for _, kind, n in shapes:
            if kind == 0:
                _, points, colour = self._polygons[n]
                if colour[3] < 255:   # see-through: laid over what is under it, not put in its place
                    layer = Image.new("RGBA", image.size, (0, 0, 0, 0))
                    ImageDraw.Draw(layer).polygon(_to_pixels(points, scale, left, ground), fill=colour)
                    image.alpha_composite(layer)
                    draw = ImageDraw.Draw(image)
                else:
                    draw.polygon(_to_pixels(points, scale, left, ground), fill=colour)
            else:
                _, points, wide, colour = self._lines[n]
                draw.line(_to_pixels(points, scale, left, ground), fill=colour, width=max(1, round(wide * scale)), joint="curve")
        final = _finish(np.asarray(image, np.float32) / 255.0)
        clear = final[..., 3] > 0
        if not clear.any():
            clear[int(ground / OVER) - 1, int(left / OVER)] = True
        rows = np.flatnonzero(clear.any(axis=1))
        columns = np.flatnonzero(clear.any(axis=0))
        where = {
            "per_m": scale / OVER, "x": left / OVER, "ground": ground / OVER,
            "top": int(rows[0]), "bottom": int(rows[-1]) + 1, "left": int(columns[0]), "right": int(columns[-1]) + 1,
        }
        return Image.fromarray(final), where


def _colour(colour) -> tuple[int, int, int, int]:
    r, g, b = (int(min(max(round(float(part)), 0), 255)) for part in colour[:3])
    return (r, g, b, 255)


def _to_pixels(points: np.ndarray, scale: float, left: float, ground: float) -> list[tuple[float, float]]:
    return [(left + x * scale, ground - y * scale) for x, y in points]


def _finish(painted: np.ndarray) -> np.ndarray:
    """Average the painting down to its final size, weighing each colour by how solid it is, then carry
    the plant's colour out over the empty pixels."""
    rows, columns = painted.shape[0] // OVER, painted.shape[1] // OVER
    alpha = painted[..., 3:4]
    blocks = lambda a: a.reshape(rows, OVER, columns, OVER, -1).mean(axis=(1, 3))
    covered = blocks(alpha)
    colour = blocks(painted[..., :3] * alpha) / np.maximum(covered, 1e-6)
    return bleed(np.dstack([colour, covered]))


def bleed(picture: np.ndarray) -> np.ndarray:
    """A float picture (0..1, straight alpha) as bytes, every empty pixel given the colour of the nearest
    pixel that has any of the plant in it. Its alpha stays 0: the colour only matters when the game blends
    neighbouring pixels."""
    solid = picture[..., 3] > 0.0
    if solid.any():
        _, nearest = ndimage.distance_transform_edt(~solid, return_indices=True)
        colour = picture[..., :3][nearest[0], nearest[1]]
    else:
        colour = picture[..., :3]
    out = np.dstack([colour, picture[..., 3:4]])
    return np.clip(np.rint(out * 255.0), 0, 255).astype(np.uint8)


def edges_clear(image: Image.Image) -> bool:
    """True if nothing of the plant comes nearer the picture's frame than its margin, less two pixels for
    the softness of a painted edge."""
    margin = margin_of(*image.size) - 2
    alpha = np.asarray(image)[..., 3]
    return not (alpha[:margin].any() or alpha[-margin:].any() or alpha[:, :margin].any() or alpha[:, -margin:].any())
