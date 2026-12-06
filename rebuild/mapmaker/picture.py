"""The map the player looks at: the real ground's colour worked out from what covers it, shaded by the real
relief, with the sea darkening as it deepens. And the land map: the same ground colour with no light on it,
for the game to light itself when it draws the land beside a route."""
import numpy as np

import surfaces
from grid import Grid

COVER_COLOURS = {  # what each kind of cover looks like from above
    "tree": (58, 92, 52), "shrub": (150, 112, 74), "grass": (176, 128, 80), "crop": (186, 170, 96),
    "built": (150, 146, 140), "bare": (196, 142, 96), "wetland": (84, 112, 88), "water": (72, 132, 170),
}
SURFACE_TINT = {  # the surface the rig will meet shows through the cover
    surfaces.MUD: ((112, 104, 88), 0.55), surfaces.SAND: ((224, 160, 92), 0.55),
    surfaces.DIRT: ((170, 92, 60), 0.35), surfaces.ROCK: ((132, 116, 104), 0.45),
}
SALT = (226, 220, 208)
FRESH_WATER = (84, 150, 190)
SHALLOW_SEA, DEEP_SEA = (70, 128, 168), (22, 52, 92)
SEA_FROM_SHORE = (52, 104, 146)  # the sea seen across its surface
RELIEF = 9.0  # how much taller the relief is drawn than it is, so ranges read at continent scale


def ground_colour(cover: dict[str, np.ndarray], surface: np.ndarray) -> np.ndarray:
    """The colour of the land at every map pixel with no light or shade on it (float, 0..255)."""
    colour = np.zeros(surface.shape + (3,), np.float32)
    weight = np.zeros(surface.shape, np.float32)
    for kind, rgb in COVER_COLOURS.items():
        colour += cover[kind][..., None] * np.array(rgb, np.float32)
        weight += cover[kind]
    colour /= np.maximum(weight, 1e-3)[..., None]
    for kind, (rgb, strength) in SURFACE_TINT.items():
        here = surface == kind
        colour[here] = colour[here] * (1.0 - strength) + np.array(rgb, np.float32) * strength
    salt = (surface == surfaces.MUD) & (cover["bare"] > 0.8)
    colour[salt] = SALT
    return colour


def land(cover: dict[str, np.ndarray], surface: np.ndarray, shrink: int) -> np.ndarray:
    """The land map: ground colour, fresh water and sea, `shrink` map pixels to each of its own."""
    colour = ground_colour(cover, surface)
    colour[surface == surfaces.WATER] = FRESH_WATER
    colour[surface == surfaces.SEA] = SEA_FROM_SHORE
    rows, columns = surface.shape[0] // shrink, surface.shape[1] // shrink
    blocks = colour[:rows * shrink, :columns * shrink].reshape(rows, shrink, columns, shrink, 3)
    return np.clip(np.rint(blocks.mean(axis=(1, 3))), 0, 255).astype(np.uint8)


def render(grid: Grid, metres: np.ndarray, cover: dict[str, np.ndarray], surface: np.ndarray) -> np.ndarray:
    colour = ground_colour(cover, surface)

    # light from the north-west, on relief drawn taller than life
    ns, ew = grid.pixel_metres()
    down, across = np.gradient(metres)
    dzdy, dzdx = -down / ns * RELIEF, across / ew[:, None] * RELIEF  # +y north, +x east
    light = np.array([-0.5, 0.5, 0.7]); light /= np.linalg.norm(light)
    shade = (-dzdx * light[0] - dzdy * light[1] + light[2]) / np.sqrt(dzdx ** 2 + dzdy ** 2 + 1.0)
    shade = np.clip(0.35 + 0.95 * shade, 0.25, 1.35)
    land = colour * shade[..., None]

    depth = np.clip(-metres / 4000.0, 0.0, 1.0) ** 0.5
    sea = np.array(SHALLOW_SEA, np.float32) * (1.0 - depth[..., None]) + np.array(DEEP_SEA, np.float32) * depth[..., None]
    out = np.where((surface == surfaces.SEA)[..., None], sea, land)
    out[surface == surfaces.WATER] = FRESH_WATER
    return np.clip(out, 0, 255).astype(np.uint8)
