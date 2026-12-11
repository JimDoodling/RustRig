"""Paints the buildings of small towns, seen side on from the road, for the land beside the drive.

    python3 towns.py --out ../game [--only roadhouse,pub_brick] [--look look.png]

Every building is drawn by code, front on, at its real size in metres: walls, verandahs, corrugated iron,
signs and all. Each picture is one cell of 1024 x 512 pixels; the cells go to sheets/towns/<set>/ and their
list (how many pixels to a metre, where the building's foot is) to ../game/data/towns/<set>.json. Then
tools/pack_towns.gd packs the cells for the game.

Sizes, materials and colours are from Muse's checked research, towns seen from the road (2026-12-09):
the [sourced] numbers are kept (pub verandahs, 22,500 L tanks 3.56 m across and about 2.6 m tall, concrete
silo cells 9 to 10 m across and about 29 m tall, farm silos 4.4 m by 8 m); the rest are its estimates.
"""
from __future__ import annotations

import argparse
import json
import math
import os
from dataclasses import dataclass, field

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

from paint import bleed

CELL = (1024, 512)
MARGIN = 16           # pixels kept clear around every picture
SS = 3                # painted this many times larger, then shrunk: clean edges
MOST_PER_M = 44.0     # no picture has more pixels to a metre than this (a house would be needlessly sharp)
FONT_BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
FONT_SERIF = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"
SET = "outback"


def rgb(hex_colour: str) -> np.ndarray:
    h = hex_colour.lstrip("#")
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], dtype=np.float32) / 255.0


def noise(shape: tuple[int, int], scale: float, seed: int) -> np.ndarray:
    """Smooth value noise 0..1 over a picture, features about `scale` pixels across."""
    rng = np.random.default_rng(seed)
    h, w = shape
    gh, gw = max(2, int(h / scale) + 2), max(2, int(w / scale) + 2)
    grid = rng.random((gh, gw)).astype(np.float32)
    img = Image.fromarray((grid * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    return np.asarray(img, dtype=np.float32) / 255.0


@dataclass
class Painter:
    """A canvas in metres: x from the building's left, y up from the ground."""
    wide_m: float
    tall_m: float
    seed: int = 1
    per_m: float = field(init=False)
    rgb: np.ndarray = field(init=False)
    alpha: np.ndarray = field(init=False)

    def __post_init__(self) -> None:
        room_w = CELL[0] - 2 * MARGIN
        room_h = CELL[1] - 2 * MARGIN
        self.per_m = min(room_w / self.wide_m, room_h / self.tall_m, MOST_PER_M)
        self.s = self.per_m * SS
        self.w = CELL[0] * SS
        self.h = CELL[1] * SS
        # the building's middle stands at the cell's middle; its foot MARGIN above the cell's bottom
        self.left = (self.w - self.wide_m * self.s) / 2
        self.ground = self.h - MARGIN * SS
        self.rgb = np.zeros((self.h, self.w, 3), np.float32)
        self.alpha = np.zeros((self.h, self.w), np.float32)
        self.glow = np.zeros((self.h, self.w, 3), np.float32)   # light given off at night: lit windows and signs
        self.lit = 0.55   # the share of windows with a light on behind them
        self.rng = np.random.default_rng(self.seed)

    # metres to canvas pixels
    def px(self, x: float, y: float) -> tuple[float, float]:
        return self.left + x * self.s, self.ground - y * self.s

    def _mask(self, points: list[tuple[float, float]]) -> tuple[np.ndarray, tuple[int, int, int, int]]:
        pts = [self.px(x, y) for x, y in points]
        xs = [p[0] for p in pts]
        ys = [p[1] for p in pts]
        x0, y0 = max(0, int(min(xs)) - 2), max(0, int(min(ys)) - 2)
        x1, y1 = min(self.w, int(max(xs)) + 3), min(self.h, int(max(ys)) + 3)
        if x1 <= x0 or y1 <= y0:
            return np.zeros((0, 0), np.float32), (0, 0, 0, 0)
        img = Image.new("L", (x1 - x0, y1 - y0), 0)
        ImageDraw.Draw(img).polygon([(px - x0, py - y0) for px, py in pts], fill=255)
        return np.asarray(img, dtype=np.float32) / 255.0, (x0, y0, x1, y1)

    def _coords(self, box: tuple[int, int, int, int]) -> tuple[np.ndarray, np.ndarray]:
        """Metres x and y of every pixel in a box."""
        x0, y0, x1, y1 = box
        xs = (np.arange(x0, x1, dtype=np.float32) + 0.5 - self.left) / self.s
        ys = (self.ground - (np.arange(y0, y1, dtype=np.float32) + 0.5)) / self.s
        return np.meshgrid(xs, ys)

    def poly(self, points, colour, shade=None, opacity: float = 1.0, glow=None) -> None:
        """Fill a shape. shade(xm, ym) gives a brightness for each pixel (metres), or None. glow: the colour
        it gives off at night, or None. Whatever it covers stops giving off light."""
        mask, box = self._mask(points)
        if mask.size == 0:
            return
        x0, y0, x1, y1 = box
        col = np.broadcast_to(rgb(colour) if isinstance(colour, str) else np.asarray(colour, np.float32), (y1 - y0, x1 - x0, 3)).copy()
        if shade is not None:
            xm, ym = self._coords(box)
            col = col * np.clip(shade(xm, ym), 0.0, 2.0)[..., None]
        a = mask * opacity
        region = self.rgb[y0:y1, x0:x1]
        region[:] = region * (1 - a[..., None]) + col * a[..., None]
        self.alpha[y0:y1, x0:x1] = self.alpha[y0:y1, x0:x1] * (1 - a) + a
        lit = self.glow[y0:y1, x0:x1]
        lit *= (1 - a)[..., None]
        if glow is not None:
            g = np.broadcast_to(rgb(glow) if isinstance(glow, str) else np.asarray(glow, np.float32), col.shape)
            if shade is not None:
                g = g * np.clip(shade(xm, ym), 0.0, 2.0)[..., None]
            lit += g * a[..., None]

    def rect(self, x0, y0, x1, y1, colour, shade=None, opacity: float = 1.0, glow=None) -> None:
        self.poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], colour, shade, opacity, glow)

    def glow_soften(self, x: float, y: float, w: float, h: float) -> None:
        """A lit window is brightest low in its middle, dimmer at its edges and top (the curtain, the room)."""
        x0, y0 = self.px(x, y + h)
        x1, y1 = self.px(x + w, y)
        x0, y0, x1, y1 = int(x0), int(y0), int(x1) + 1, int(y1) + 1
        if x1 <= x0 or y1 <= y0:
            return
        xs = np.linspace(-1, 1, x1 - x0)[None, :]
        ys = np.linspace(1, 0, y1 - y0)[:, None]   # 1 at the top
        k = (1 - 0.45 * xs ** 2) * (1 - 0.5 * ys ** 1.5)
        self.glow[y0:y1, x0:x1] *= k[..., None].astype(np.float32)

    def darken(self, points, amount: float, soft_m: float = 0.0) -> None:
        """Shadow over what is already painted (keeps its alpha)."""
        mask, box = self._mask(points)
        if mask.size == 0:
            return
        if soft_m > 0:
            r = soft_m * self.s
            pad = int(r * 2) + 2
            x0, y0, x1, y1 = box
            big = np.zeros((y1 - y0 + 2 * pad, x1 - x0 + 2 * pad), np.float32)
            big[pad:-pad, pad:-pad] = mask
            big = np.asarray(Image.fromarray((big * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(r)), np.float32) / 255
            nx0, ny0 = max(0, x0 - pad), max(0, y0 - pad)
            nx1, ny1 = min(self.w, x1 + pad), min(self.h, y1 + pad)
            mask = big[ny0 - (y0 - pad):ny1 - (y0 - pad), nx0 - (x0 - pad):nx1 - (x0 - pad)]
            box = (nx0, ny0, nx1, ny1)
        x0, y0, x1, y1 = box
        self.rgb[y0:y1, x0:x1] *= (1 - mask * amount)[..., None]

    def line(self, x0, y0, x1, y1, width_m, colour, opacity: float = 1.0) -> None:
        dx, dy = x1 - x0, y1 - y0
        n = math.hypot(dx, dy) or 1.0
        ox, oy = -dy / n * width_m / 2, dx / n * width_m / 2
        self.poly([(x0 + ox, y0 + oy), (x1 + ox, y1 + oy), (x1 - ox, y1 - oy), (x0 - ox, y0 - oy)], colour, opacity=opacity)

    def text(self, words: str, x_mid: float, y_mid: float, tall_m: float, colour: str, font: str = FONT_BOLD, wide_m: float | None = None, glow: str | None = None) -> None:
        size = max(4, int(tall_m * self.s * 1.3))
        f = ImageFont.truetype(font, size)
        box = f.getbbox(words)
        tw, th = box[2] - box[0], box[3] - box[1]
        img = Image.new("L", (tw + 4, th + 4), 0)
        ImageDraw.Draw(img).text((2 - box[0], 2 - box[1]), words, font=f, fill=255)
        want_h = tall_m * self.s
        want_w = tw * want_h / th
        if wide_m is not None and want_w > wide_m * self.s:
            want_w = wide_m * self.s
        img = img.resize((max(1, int(want_w)), max(1, int(want_h))), Image.LANCZOS)
        cx, cy = self.px(x_mid, y_mid)
        x0, y0 = int(cx - img.width / 2), int(cy - img.height / 2)
        m = np.asarray(img, np.float32) / 255.0
        h, w = m.shape
        sx0, sy0 = max(0, x0), max(0, y0)
        sx1, sy1 = min(self.w, x0 + w), min(self.h, y0 + h)
        m = m[sy0 - y0:sy1 - y0, sx0 - x0:sx1 - x0]
        c = rgb(colour)
        region = self.rgb[sy0:sy1, sx0:sx1]
        region[:] = region * (1 - m[..., None]) + c * m[..., None]
        self.alpha[sy0:sy1, sx0:sx1] = np.maximum(self.alpha[sy0:sy1, sx0:sx1], m)
        self.glow[sy0:sy1, sx0:sx1] *= (1 - m)[..., None]
        if glow is not None:
            self.glow[sy0:sy1, sx0:sx1] += rgb(glow) * m[..., None]

    def weather(self, strength: float = 1.0) -> None:
        """Dust and grime over everything painted: darker and redder toward the ground, blotchy."""
        ys = (self.ground - np.arange(self.h, dtype=np.float32)) / self.s
        low = np.clip(1.0 - ys / 1.2, 0, 1)[:, None, None]
        blot = noise((self.h, self.w), 0.9 * self.s, self.seed + 7)
        dust = rgb("#9E5A3A")
        k = (low * 0.35 + (blot[..., None] - 0.5) * 0.10) * strength
        a = self.alpha[..., None]
        k = np.clip(k, 0, 1) * a
        self.rgb = self.rgb * (1 - k) + dust * k
        speck = noise((self.h, self.w), 0.08 * self.s, self.seed + 11)
        self.rgb *= (0.96 + 0.08 * speck)[..., None]

    def picture(self, name: str) -> tuple[Image.Image, dict]:
        """The finished cell and how it stands."""
        # the canvas holds colour already weighed by how solid it is (painted over nothing): average it down,
        # then carry the building's colour out over the empty pixels so no dark fringe shows when it is shrunk
        rows, cols = self.h // SS, self.w // SS
        blocks = lambda a: a.reshape(rows, SS, cols, SS, -1).mean(axis=(1, 3))
        covered = blocks(np.clip(self.alpha, 0, 1)[..., None])
        colour = blocks(np.clip(self.rgb, 0, 1)) / np.maximum(covered, 1e-6)
        arr = bleed(np.dstack([np.clip(colour, 0, 1), covered]))
        a = arr[..., 3]
        ys, xs = np.nonzero(a > 6)
        info = {
            "name": name,
            "per_m": round(self.per_m, 4),
            "x": round(self.left / SS + self.wide_m * self.per_m / 2, 2),   # the column of its middle
            "ground": round(self.ground / SS, 2),
            "left": int(xs.min()), "top": int(ys.min()), "right": int(xs.max()) + 1, "bottom": int(ys.max()) + 1,
            "wide_m": round(self.wide_m, 2),
        }
        lit = blocks(np.clip(self.glow, 0, 1))
        self.glow_picture = Image.fromarray(np.clip(np.rint(lit * 255), 0, 255).astype(np.uint8), "RGB")
        return Image.fromarray(arr, "RGBA"), info


# ---------------------------------------------------------------- textures (brightness by metres)

def corrugated(pitch: float = 0.13, depth: float = 0.16, vertical: bool = True):
    def f(x, y):
        t = x if vertical else y
        return 1.0 + depth * np.sin(t / pitch * 2 * math.pi) * 0.5 + depth * 0.3 * np.sin(t / pitch * 4 * math.pi + 1)
    return f


def weatherboard(board: float = 0.18):
    def f(x, y):
        k = np.mod(y, board) / board
        return 0.84 + 0.2 * np.clip(k * 1.4, 0, 1) - 0.12 * (k < 0.12)
    return f


def bricks(seed: int = 3):
    rng = np.random.default_rng(seed)
    table = rng.random(4096).astype(np.float32)

    def f(x, y):
        row = np.floor(y / 0.086).astype(int)
        col = np.floor((x + (row % 2) * 0.115) / 0.23).astype(int)
        v = table[(row * 131 + col * 17) % 4096]
        mortar = (np.mod(y, 0.086) < 0.012) | (np.mod(x + (row % 2) * 0.115, 0.23) < 0.012)
        return (0.88 + 0.2 * v) * np.where(mortar, 1.18, 1.0)
    return f


def render(seed: int = 5):
    def f(x, y):
        return 0.95 + 0.06 * np.sin(x * 3.1 + np.sin(y * 2.3) * 2) * np.sin(y * 1.7 + seed)
    return f


def both(*fs):
    def f(x, y):
        out = 1.0
        for g in fs:
            out = out * g(x, y)
        return out
    return f


def falloff(top: float, bottom: float, k: float = 0.12):
    """Lighter toward the top of a face, as the sky lights it."""
    def f(x, y):
        return 1.0 - k + k * np.clip((y - bottom) / max(top - bottom, 0.01), 0, 1) * 2 * 0.5 + k * 0.5
    return f


def rust_streaks(p: Painter, x0: float, x1: float, top: float, bottom: float, count: int, amount: float = 0.35) -> None:
    for _ in range(count):
        x = p.rng.uniform(x0, x1)
        length = p.rng.uniform(0.3, 1.0) * (top - bottom)
        w = p.rng.uniform(0.04, 0.12)
        mask_pts = [(x - w / 2, top), (x + w / 2, top), (x + w * 0.2, top - length), (x - w * 0.2, top - length)]
        p.poly(mask_pts, "#7A3B1E", opacity=amount * p.rng.uniform(0.4, 1.0))


# ---------------------------------------------------------------- parts

def window(p: Painter, x: float, y: float, w: float, h: float, frame: str = "#EDE8DC", panes: int = 2, glass: str = "#2B3440", lit: bool | None = None) -> None:
    p.rect(x - 0.06, y - 0.06, x + w + 0.06, y + h + 0.06, frame)
    lit = p.rng.random() < p.lit if lit is None else lit
    # a lamp inside: warm light, brightest low in the middle of the window, a blind or curtain dimming its top
    warm = p.rng.choice(["#FFC46E", "#FFD08A", "#FFB85A", "#F4E2B0"])
    p.rect(x, y, x + w, y + h, glass, shade=lambda xm, ym: 0.8 + 0.6 * np.clip((ym - y) / h, 0, 1) * (0.6 + 0.4 * np.sin(xm * 2 + ym)),
           glow=None)
    if lit:
        p.rect(x, y, x + w, y + h, glass, shade=lambda xm, ym: 0.8 + 0.6 * np.clip((ym - y) / h, 0, 1) * (0.6 + 0.4 * np.sin(xm * 2 + ym)), opacity=1.0,
               glow=warm)
        p.glow_soften(x, y, w, h)
    # a pale sky glint across the top
    p.poly([(x, y + h * 0.55), (x + w * 0.45, y + h), (x + w * 0.7, y + h), (x, y + h * 0.25)], "#8FA6B8", opacity=0.35)
    if panes >= 2:
        p.rect(x, y + h / 2 - 0.03, x + w, y + h / 2 + 0.03, frame)
    if panes >= 4:
        p.rect(x + w / 2 - 0.025, y, x + w / 2 + 0.025, y + h, frame)
    p.rect(x - 0.1, y - 0.1, x + w + 0.1, y - 0.03, frame)   # sill


def door(p: Painter, x: float, w: float, h: float, colour: str, glass: bool = False, frame: str = "#EDE8DC") -> None:
    p.rect(x - 0.07, 0, x + w + 0.07, h + 0.07, frame)
    p.rect(x, 0, x + w, h, colour, shade=falloff(h, 0, 0.15))
    if glass:
        window(p, x + 0.12, h * 0.45, w - 0.24, h * 0.45, frame, 1)
    else:
        p.rect(x + 0.12, h * 0.55, x + w - 0.12, h - 0.15, colour, shade=lambda a, b: 0.85)
        p.rect(x + 0.12, 0.2, x + w - 0.12, h * 0.48, colour, shade=lambda a, b: 0.85)
    p.rect(x + w - 0.16, h * 0.48, x + w - 0.1, h * 0.52, "#C8B070")


def tank(p: Painter, x: float, d: float = 3.56, h: float = 2.6, colour: str = "#B9BDC0", stand: float = 0.0, rusty: float = 0.2) -> None:
    """A corrugated round water tank; x is its left edge. Seen side on its ribs run across it."""
    base = stand
    if stand > 0:
        # a timber stand
        for sx in (x + 0.2, x + d - 0.35):
            p.rect(sx, 0, sx + 0.15, base, "#6B5440")
        p.rect(x, base - 0.18, x + d, base, "#5E4A38")
        p.line(x + 0.3, 0.1, x + d - 0.3, base - 0.2, 0.08, "#5E4A38")
    def shade(xm, ym):
        u = np.clip((xm - x) / d, 0, 1)
        round_light = 0.62 + 0.5 * np.maximum(np.sin(u * math.pi), 0) ** 0.6 - 0.18 * u
        ribs = 1.0 + 0.18 * np.sin((ym - base) / 0.076 * 2 * math.pi)
        return round_light * ribs
    p.rect(x, base, x + d, base + h, colour, shade)
    # shallow cone lid and an inlet
    p.poly([(x - 0.03, base + h), (x + d + 0.03, base + h), (x + d * 0.55, base + h + 0.38), (x + d * 0.45, base + h + 0.38)], colour,
           shade=lambda xm, ym: 0.75 + 0.35 * np.sin(np.clip((xm - x) / d, 0, 1) * math.pi))
    p.rect(x + d * 0.42, base + h + 0.36, x + d * 0.58, base + h + 0.48, colour, shade=lambda a, b: 0.8)
    p.rect(x + d * 0.7, base + 0.15, x + d * 0.7 + 0.08, base + 0.45, "#5B6066")   # tap
    if rusty > 0:
        rust_streaks(p, x + 0.1, x + d - 0.1, base + h, base, int(6 * rusty * d), 0.25)
        p.darken([(x, base), (x + d, base), (x + d, base + 0.35), (x, base + 0.35)], 0.25, 0.1)


def corrugated_roof_hip(p: Painter, x0: float, x1: float, eave: float, ridge: float, colour: str, overhang: float = 0.45, hip_in: float | None = None) -> None:
    """A hipped roof seen from the front: a trapezium with its ridge across the top."""
    hip_in = (ridge - eave) * 1.2 if hip_in is None else hip_in
    pts = [(x0 - overhang, eave), (x1 + overhang, eave), (x1 - hip_in, ridge), (x0 + hip_in, ridge)]
    p.poly(pts, colour, both(corrugated(0.16, 0.14), lambda xm, ym: 0.82 + 0.22 * np.clip((ym - eave) / (ridge - eave), 0, 1)))
    # the two hip ends turned from the eye are a little darker
    p.darken([(x0 - overhang, eave), (x0 + hip_in, ridge), (x0 + hip_in + 0.02, eave)], 0.12)
    p.darken([(x1 + overhang, eave), (x1 - hip_in, ridge), (x1 - hip_in - 0.02, eave)], 0.18)
    p.rect(x0 - overhang, eave - 0.12, x1 + overhang, eave, "#D8D5CC", shade=lambda a, b: 0.85)   # gutter
    p.rect(x0 + hip_in, ridge - 0.06, x1 - hip_in, ridge + 0.03, colour, shade=lambda a, b: 1.15)  # ridge capping


def gable_end(p: Painter, x0: float, x1: float, eave: float, ridge: float, wall: str, roof: str, wall_shade=None, overhang: float = 0.35) -> None:
    """A gable seen end on: the wall's triangle and the roof's edge over it."""
    mid = (x0 + x1) / 2
    p.poly([(x0, eave), (x1, eave), (mid, ridge)], wall, wall_shade)
    t = 0.18
    k = (ridge - eave) / (mid - x0)
    p.poly([(x0 - overhang, eave - overhang * k), (mid, ridge + t), (x1 + overhang, eave - overhang * k), (x1 + overhang, eave - overhang * k - t),
            (mid, ridge), (x0 - overhang, eave - overhang * k - t)], roof, lambda a, b: 0.9)
    p.darken([(x0, eave), (mid, ridge), (x1, eave), (x1, eave - 0.01), (mid, ridge - 0.5), (x0, eave - 0.01)], 0.25, 0.15)


def verandah(p: Painter, x0: float, x1: float, height: float, posts: int, roof: str, post_colour: str, depth_drop: float = 0.45,
             lace: bool = False, floor: float = 0.0, rail: bool = False) -> None:
    """A verandah across the front: a skillion of corrugated iron on posts. Its shadow falls on the wall."""
    # the shadow on the wall behind (sun high in the north west: about a metre and a half down)
    p.darken([(x0, height - 1.6), (x1, height - 1.6), (x1, height), (x0, height)], 0.38, 0.25)
    for i in range(posts):
        px_ = x0 + 0.08 + (x1 - x0 - 0.16) * i / max(posts - 1, 1)
        p.rect(px_ - 0.07, floor, px_ + 0.07, height, post_colour, falloff(height, floor, 0.2))
        if lace:
            p.rect(px_ - 0.13, height - 0.22, px_ + 0.13, height - 0.12, post_colour)
    if lace:
        span = (x1 - x0 - 0.16) / max(posts - 1, 1)
        for i in range(posts - 1):
            a = x0 + 0.08 + span * i + 0.07
            b = a + span - 0.14
            frieze(p, a, b, height - 0.42, height - 0.05, post_colour)
    if rail:
        p.rect(x0, floor + 0.95, x1, floor + 1.02, post_colour)
        n = int((x1 - x0) / 0.12)
        for i in range(n):
            bx = x0 + i * (x1 - x0) / n
            p.rect(bx, floor + 0.08, bx + 0.035, floor + 0.95, post_colour, opacity=0.9)
        p.rect(x0, floor, x1, floor + 0.08, post_colour)
    # the roof's front edge: a thin sloped sheet seen from below, darker underneath
    p.poly([(x0 - 0.2, height), (x1 + 0.2, height), (x1 + 0.2, height + depth_drop), (x0 - 0.2, height + depth_drop)], roof,
           both(corrugated(0.14, 0.2), lambda a, b: 0.75))
    p.rect(x0 - 0.2, height - 0.1, x1 + 0.2, height + 0.02, "#C9C4B8")   # its gutter


def frieze(p: Painter, a: float, b: float, y0: float, y1: float, colour: str) -> None:
    """Cast-iron lace between two posts: a row of little arches and circles."""
    p.rect(a, y1 - 0.05, b, y1, colour)
    p.rect(a, y0, b, y0 + 0.04, colour)
    n = max(2, int((b - a) / 0.32))
    w = (b - a) / n
    for i in range(n):
        cx = a + w * (i + 0.5)
        r = min(w, y1 - y0) * 0.33
        ring = [(cx + r * math.cos(t), (y0 + y1) / 2 + r * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 18)]
        inner = [(cx + r * 0.6 * math.cos(t), (y0 + y1) / 2 + r * 0.6 * math.sin(t)) for t in np.linspace(2 * math.pi, 0, 18)]
        p.poly(ring + inner[::-1][::-1], colour, opacity=0.9)
        p.line(a + w * i, y0, a + w * (i + 1), y1, 0.025, colour, 0.8)
        p.line(a + w * i, y1, a + w * (i + 1), y0, 0.025, colour, 0.8)


def balustrade(p: Painter, x0: float, x1: float, floor: float, colour: str) -> None:
    """Upstairs cast-iron lace panels between the posts."""
    p.rect(x0, floor + 0.95, x1, floor + 1.03, colour)
    p.rect(x0, floor + 0.08, x1, floor + 0.14, colour)
    n = int((x1 - x0) / 0.5)
    for i in range(n):
        a = x0 + i * (x1 - x0) / n
        b = a + (x1 - x0) / n
        cx = (a + b) / 2
        cy = floor + 0.55
        for t in range(4):
            ang = t * math.pi / 2 + math.pi / 4
            p.line(cx, cy, cx + 0.2 * math.cos(ang), cy + 0.36 * math.sin(ang), 0.03, colour, 0.85)
        ring = [(cx + 0.11 * math.cos(t), cy + 0.16 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 14)]
        p.poly(ring, colour, opacity=0.85)
        p.rect(a, floor + 0.1, a + 0.03, floor + 1.0, colour)


def foot_shadow(p: Painter, x0: float, x1: float, depth: float = 0.35, amount: float = 0.45) -> None:
    """A soft shadow on the ground at the foot of the building, so it sits on the land and does not float."""
    pts = [(x0 - 0.3, 0.02), (x1 + 0.3, 0.02), (x1 + 0.6, -depth), (x0 - 0.1, -depth)]
    mask, box = p._mask(pts)
    if mask.size == 0:
        return
    x0p, y0p, x1p, y1p = box
    blur = np.asarray(Image.fromarray((mask * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(depth * p.s * 0.3)), np.float32) / 255
    region_a = p.alpha[y0p:y1p, x0p:x1p]
    region = p.rgb[y0p:y1p, x0p:x1p]
    add = blur * amount * (1 - region_a)
    region[:] = region + np.array([0.18, 0.12, 0.09], np.float32) * add[..., None]
    p.alpha[y0p:y1p, x0p:x1p] = region_a + add


# ---------------------------------------------------------------- buildings

def roadhouse(seed: int = 1) -> Painter:
    """One long low building under one roof, its shop, cafe and bar in a row, ROADHOUSE across the fascia."""
    W = 26.0
    p = Painter(W + 1.6, 7.0, seed)
    x0, x1 = 0.8, W + 0.8
    wall = "#EDE6D0"
    roof = "#9AA0A0"
    eave = 3.3
    corrugated_roof_hip(p, x0, x1, eave, 5.0, roof, 0.5, 2.2)
    p.rect(x0, 0, x1, eave, wall, both(render(seed), falloff(eave, 0)))
    # fascia band and its lettering
    p.rect(x0 - 0.5, eave - 0.1, x1 + 0.5, eave + 0.85, "#B8322A", lambda a, b: 0.95, glow="#5A1A14")
    p.text("ROADHOUSE", (x0 + x1) / 2, eave + 0.38, 0.55, "#F4EDE0", glow="#FFF0D8")
    # shop windows and doors
    p.lit = 0.85   # open late
    for wx in (x0 + 0.8, x0 + 4.3, x0 + 12.2, x0 + 15.7, x0 + 21.5):
        window(p, wx, 0.8, 2.8, 1.6, "#E9E4D8", 4)
    door(p, x0 + 8.0, 1.6, 2.2, "#3E4A4E", glass=True)
    door(p, x0 + 19.2, 1.0, 2.1, "#6E2A2A")
    # posters and a drinks fridge sign
    p.rect(x0 + 10.3, 1.0, x0 + 11.4, 2.3, "#F3D04A")
    p.text("ICE", x0 + 10.85, 1.9, 0.35, "#1E4E8C")
    p.text("COLD", x0 + 10.85, 1.4, 0.25, "#1E4E8C")
    p.rect(x0 + 18.0, 1.2, x0 + 18.9, 2.4, "#1E6B3A")
    p.text("BAR", x0 + 18.45, 1.8, 0.3, "#F4EDE0")
    p.rect(x0, 0, x1, 0.3, "#B8AE98")   # plinth
    rust_streaks(p, x0, x1, eave + 0.85, eave - 0.6, 14, 0.18)
    p.weather(0.8)
    foot_shadow(p, x0, x1)
    return p


def fuel_canopy(seed: int = 2) -> Painter:
    """The wide flat canopy on posts over the bowsers, high enough to clear a road train."""
    W = 16.0
    p = Painter(W + 1.0, 6.6, seed)
    x0, x1 = 0.5, W + 0.5
    h = 5.0
    for px_ in (x0 + 1.0, x0 + W / 2, x1 - 1.0):
        p.rect(px_ - 0.17, 0, px_ + 0.17, h, "#D9D4C8", falloff(h, 0, 0.25))
    # bowser islands and the bowsers
    for ix in (x0 + 3.0, x0 + 10.2):
        p.rect(ix - 0.5, 0, ix + 3.4, 0.18, "#BDB6A6")
        p.rect(ix - 0.6, 0.18, ix + 0.1, 0.9, "#E9C42E")   # bollard
        for k, colour in enumerate(("#C42E2A", "#1F5FA8")):
            bx = ix + 0.5 + k * 1.4
            p.rect(bx, 0.18, bx + 0.9, 1.55, colour, falloff(1.55, 0.2, 0.25))
            p.rect(bx + 0.12, 0.85, bx + 0.78, 1.35, "#1A1E22")
            p.rect(bx + 0.18, 1.05, bx + 0.72, 1.25, "#9CD0A8", opacity=0.7, glow="#7ACC90")
            p.rect(bx + 0.2, 1.55, bx + 0.7, 1.72, "#EFEFEF")
            p.line(bx + 0.9, 1.2, bx + 1.05, 0.7, 0.05, "#222222")
            p.text("DIESEL" if colour == "#1F5FA8" else "ULP", bx + 0.45, 0.55, 0.14, "#F4F4F4")
    # the canopy itself: underside lit by lamps, a deep coloured fascia
    p.rect(x0 - 0.4, h, x1 + 0.4, h + 0.25, "#C8C4BA")
    p.rect(x0 - 0.4, h + 0.2, x1 + 0.4, h + 1.15, "#D33A2C", falloff(h + 1.15, h + 0.2, 0.2), glow="#5A1810")
    p.rect(x0 - 0.4, h + 0.2, x1 + 0.4, h + 0.36, "#F2E6CF")
    p.text("FUEL", x0 + W * 0.3, h + 0.72, 0.6, "#F7F1E4", glow="#FFF4E0")
    p.text("DIESEL", x0 + W * 0.72, h + 0.72, 0.6, "#F7F1E4", glow="#FFF4E0")
    for lx in (x0 + 2, x0 + 6, x0 + 10, x0 + 14):
        p.rect(lx, h - 0.06, lx + 1.2, h, "#FFF6D8", glow="#FFFFFF")
    p.weather(0.5)
    foot_shadow(p, x0, x1, 0.3, 0.35)
    return p


def pole_sign(seed: int = 3) -> Painter:
    """The tall sign at the road's edge: name board high up, the price board under it."""
    p = Painter(4.0, 9.0, seed)
    p.rect(1.85, 0, 2.15, 7.2, "#8A8F94", corrugated(0.5, 0.1))
    p.rect(0.2, 6.2, 3.8, 8.6, "#D33A2C", falloff(8.6, 6.2, 0.2))
    p.rect(0.32, 6.32, 3.68, 8.48, "#F2E6CF")
    p.rect(0.42, 6.42, 3.58, 8.38, "#D33A2C", glow="#6A2014")
    p.text("FUEL", 2.0, 7.95, 0.55, "#F7F1E4", glow="#FFF4E0")
    p.text("FOOD · BEDS", 2.0, 6.95, 0.42, "#F7F1E4", wide_m=3.0, glow="#FFF4E0")
    p.rect(0.5, 3.6, 3.5, 6.0, "#F4F1EA", glow="#B8B4A8")
    p.rect(0.5, 3.6, 3.5, 3.75, "#1A1A1A")
    p.rect(0.5, 5.85, 3.5, 6.0, "#1A1A1A")
    for k, (fuel, price) in enumerate((("ULP", "2.79"), ("DSL", "2.95"), ("LPG", "1.49"))):
        y = 5.4 - k * 0.65
        p.text(fuel, 1.1, y, 0.35, "#1A1A1A")
        p.text(price, 2.65, y, 0.42, "#B8322A", glow="#E03020")
    p.weather(0.6)
    foot_shadow(p, 1.7, 2.3, 0.2, 0.3)
    return p


def pub(seed: int = 4, brick: bool = True) -> Painter:
    """The landmark: two storeys, a verandah upstairs and down with lace, a parapet over the roof."""
    W = 22.0
    p = Painter(W + 1.2, 11.0, seed)
    x0, x1 = 0.6, W + 0.6
    wall = "#8A4A38" if brick else "#E8DCC0"
    posts = "#2E4A38" if brick else "#6E2A2A"
    face = bricks(seed) if brick else render(seed)
    f1 = 3.6   # first floor level
    parapet = 9.3
    p.rect(x0, 0, x1, parapet - 0.6, wall, both(face, falloff(parapet, 0, 0.1)))
    # the parapet: a cornice, a raised middle with the year, the name across it
    p.rect(x0 - 0.15, parapet - 0.7, x1 + 0.15, parapet - 0.45, "#E8DCC0", lambda a, b: 0.95)
    p.rect(x0, parapet - 0.45, x1, parapet + 0.3, wall, both(face, lambda a, b: 1.04))
    mid = (x0 + x1) / 2
    p.poly([(mid - 3.2, parapet + 0.3), (mid + 3.2, parapet + 0.3), (mid + 2.4, parapet + 1.1), (mid - 2.4, parapet + 1.1)], wall, face)
    p.rect(mid - 3.4, parapet + 0.25, mid + 3.4, parapet + 0.38, "#E8DCC0")
    p.text("1895", mid, parapet + 0.66, 0.42, "#E8DCC0" if brick else "#6E2A2A", FONT_SERIF)
    p.rect(x0 - 0.15, parapet + 0.25, x1 + 0.15, parapet + 0.38, "#E8DCC0")
    p.rect(x0 + 1.2, parapet - 0.38, x1 - 1.2, parapet + 0.2, "#E8DCC0" if brick else "#2E4A38")
    p.text("COMMERCIAL HOTEL", mid, parapet - 0.09, 0.42, "#6E2A2A" if brick else "#F2E9D6", FONT_SERIF, wide_m=W - 3)
    # windows upstairs: French doors onto the balcony; downstairs: doors and windows of the bars
    for k in range(6):
        wx = x0 + 1.4 + k * (W - 2.8) / 5 - 0.55
        window(p, wx, f1 + 0.5, 1.1, 2.3, "#E8DCC0", 4)
    for k, wx in enumerate((x0 + 1.2, x0 + 4.4, x0 + 13.6, x0 + 17.0)):
        window(p, wx, 0.9, 1.8, 1.9, "#E8DCC0", 4)
    door(p, x0 + 8.2, 1.6, 2.6, "#2E4A38" if brick else "#6E2A2A", glass=True)
    door(p, x0 + 11.6, 1.2, 2.4, "#2E4A38" if brick else "#6E2A2A")
    p.text("SALOON BAR", x0 + 9.0, 3.05, 0.22, "#E8DCC0")
    # beer sign on the wall
    p.rect(x0 + 19.6, 1.4, x0 + 21.0, 2.8, "#C42E2A")
    p.rect(x0 + 19.7, 1.5, x0 + 20.9, 2.7, "#F2C230")
    p.rect(x0 + 19.7, 1.5, x0 + 20.9, 2.7, "#F2C230", glow="#B08010")
    p.text("COLD", x0 + 20.3, 2.3, 0.28, "#C42E2A")
    p.text("BEER", x0 + 20.3, 1.85, 0.28, "#C42E2A")
    # verandahs: downstairs posts carry the floor upstairs, which carries its own roof
    verandah(p, x0, x1, f1, 8, "#9AA0A0", posts, 0.3, lace=True)
    p.rect(x0 - 0.2, f1 - 0.05, x1 + 0.2, f1 + 0.22, "#5A4632")   # balcony floor edge
    verandah(p, x0, x1, f1 + 3.4, 8, "#9AA0A0", posts, 0.45, lace=True, floor=f1 + 0.2)
    balustrade(p, x0, x1, f1 + 0.2, posts)
    p.weather(0.7)
    foot_shadow(p, x0, x1)
    return p


def general_store(seed: int = 5, name: str = "GENERAL STORE", wall: str = "#EFE9DC", trim: str = "#1E5B4A") -> Painter:
    """Single storey, a parapet front with its name painted on, a verandah over the footpath, one old bowser."""
    W = 12.0
    p = Painter(W + 2.6, 6.2, seed)
    x0, x1 = 0.6, W + 0.6
    top = 5.0
    p.rect(x0, 0, x1, top, wall, both(weatherboard(0.2), falloff(top, 0)))
    p.poly([(x0 + 3, top), (x1 - 3, top), (x1 - 3.6, top + 0.7), (x0 + 3.6, top + 0.7)], wall, weatherboard(0.2))
    p.rect(x0 - 0.1, top - 0.15, x1 + 0.1, top + 0.05, trim)
    p.rect(x0 + 0.5, 3.7, x1 - 0.5, 4.7, wall, lambda a, b: 1.04)
    p.text(name, (x0 + x1) / 2, 4.2, 0.6, trim, FONT_SERIF, wide_m=W - 1.4)
    window(p, x0 + 0.7, 0.6, 3.6, 2.1, "#E8E2D2", 4)
    window(p, x1 - 4.3, 0.6, 3.6, 2.1, "#E8E2D2", 4)
    door(p, x0 + 5.3, 1.4, 2.4, trim, glass=True)
    # goods in the windows
    for k in range(6):
        gx = x0 + 0.9 + k * 0.55
        p.rect(gx, 0.62, gx + 0.38, 0.62 + 0.3 + (k % 3) * 0.18, ("#C8402E", "#E0B43A", "#3D6E9E")[k % 3], opacity=0.8)
    verandah(p, x0, x1, 3.1, 5, "#9AA0A0", trim, 0.35)
    # the bowser outside, round-topped, older than the rest
    bx = x1 + 0.45
    p.rect(bx, 0, bx + 0.7, 1.9, "#C42E2A", falloff(1.9, 0, 0.3))
    p.poly([(bx - 0.05, 1.9), (bx + 0.75, 1.9), (bx + 0.6, 2.25), (bx + 0.1, 2.25)], "#C42E2A")
    p.rect(bx + 0.08, 2.25, bx + 0.62, 2.55, "#F3F0E6")
    p.rect(bx + 0.15, 1.1, bx + 0.55, 1.6, "#EFE9DC")
    p.line(bx + 0.7, 1.4, bx + 0.95, 0.5, 0.05, "#222222")
    p.weather(0.8)
    foot_shadow(p, x0, x1 + 1.2)
    return p


def post_office(seed: int = 6) -> Painter:
    """A small parapet-fronted building with the red POST sign and a mail box at the kerb."""
    W = 8.0
    p = Painter(W + 2.0, 6.0, seed)
    x0, x1 = 1.2, W + 1.2
    wall = "#E8DCC0"
    top = 4.4
    p.rect(x0, 0, x1, top, wall, both(render(seed), falloff(top, 0)))
    p.rect(x0 - 0.12, top - 0.1, x1 + 0.12, top + 0.12, "#D8CCB0")
    p.rect(x0 + 0.5, 3.3, x1 - 0.5, 4.1, "#DC1928", glow="#600810")
    p.text("POST OFFICE", (x0 + x1) / 2, 3.7, 0.45, "#FFFFFF", wide_m=W - 1.4, glow="#F0F0F0")
    window(p, x0 + 0.6, 0.8, 2.2, 1.8, "#F2EEE4", 4)
    door(p, x0 + 3.6, 1.2, 2.4, "#DC1928", glass=True)
    window(p, x1 - 2.6, 0.8, 2.0, 1.8, "#F2EEE4", 4)
    verandah(p, x0, x1, 2.9, 4, "#9AA0A0", "#F2EEE4", 0.3)
    # the street box
    bx = 0.15
    p.rect(bx + 0.1, 0, bx + 0.3, 0.6, "#5A1A1A")
    p.rect(bx, 0.6, bx + 0.55, 1.35, "#DC1928", falloff(1.35, 0.6, 0.3))
    p.poly([(bx, 1.35), (bx + 0.55, 1.35), (bx + 0.275, 1.55)], "#DC1928")
    p.rect(bx + 0.08, 1.15, bx + 0.47, 1.2, "#2A0A0A")
    p.weather(0.7)
    foot_shadow(p, x0 - 1.0, x1)
    return p


def police(seed: int = 7) -> Painter:
    """Deliberately ordinary: a house with an office at the front, the blue and white sign and a flagpole."""
    W = 10.0
    p = Painter(W + 3.0, 8.2, seed)
    x0, x1 = 0.8, W + 0.8
    wall = "#E8DCC0"
    eave = 3.3
    corrugated_roof_hip(p, x0, x1, eave, 5.2, "#8C3B2E")
    p.rect(x0, 0.4, x1, eave, wall, both(weatherboard(0.18), falloff(eave, 0)))
    p.rect(x0, 0, x1, 0.45, "#7E7466")   # stumps and skirting
    window(p, x0 + 0.8, 1.2, 1.4, 1.6, "#F2EEE4", 4)
    window(p, x1 - 2.2, 1.2, 1.4, 1.6, "#F2EEE4", 4)
    door(p, x0 + 4.4, 1.1, 2.6, "#1F3C6E")
    p.rect(x0 + 4.25, 0, x0 + 5.65, 0.45, "#B8AE98")
    verandah(p, x0 + 3.2, x0 + 7.2, 2.8, 2, "#8C3B2E", "#F2EEE4", 0.3)
    # the sign: blue and white chequer band, POLICE
    sx = x0 + 7.6
    p.rect(sx + 0.75, 0, sx + 0.85, 2.0, "#6A6E72")
    p.rect(sx, 2.0, sx + 1.6, 2.7, "#FFFFFF")
    for k in range(8):
        if k % 2 == 0:
            p.rect(sx + k * 0.2, 2.0, sx + k * 0.2 + 0.2, 2.15, "#1F3C6E")
        else:
            p.rect(sx + k * 0.2, 2.15, sx + k * 0.2 + 0.2, 2.3, "#1F3C6E")
    p.rect(sx, 2.3, sx + 1.6, 2.7, "#1F3C6E")
    p.text("POLICE", sx + 0.8, 2.5, 0.28, "#FFFFFF", glow="#E8F0FF")
    p.rect(sx + 0.65, 2.75, sx + 0.95, 2.95, "#3A6AD0", glow="#4A80FF")   # the blue lamp
    # flagpole and flag
    fx = x1 + 1.4
    p.rect(fx, 0, fx + 0.09, 7.6, "#DCDCDC")
    p.rect(fx + 0.09, 6.4, fx + 1.6, 7.4, "#1F3C8C")
    p.rect(fx + 0.09, 6.9, fx + 0.85, 7.4, "#1F3C8C")
    p.line(fx + 0.09, 6.9, fx + 0.85, 7.4, 0.08, "#FFFFFF")
    p.line(fx + 0.09, 7.4, fx + 0.85, 6.9, 0.08, "#FFFFFF")
    p.rect(fx + 0.09, 7.11, fx + 0.85, 7.19, "#C8102E")
    p.rect(fx + 0.43, 6.9, fx + 0.51, 7.4, "#C8102E")
    for sx2, sy in ((1.2, 6.65), (1.0, 7.05), (1.35, 7.2), (1.45, 6.85)):
        p.rect(fx + sx2, sy, fx + sx2 + 0.06, sy + 0.06, "#FFFFFF")
    p.weather(0.6)
    foot_shadow(p, x0, x1)
    return p


def church(seed: int = 8, stone: bool = False) -> Painter:
    """Small, end on to the street: a steep gable, a porch, pointed windows, a cross on top."""
    W = 7.5
    p = Painter(W + 2.0, 10.0, seed)
    x0, x1 = 1.0, W + 1.0
    wall = "#C9BBA3" if stone else "#EFE9DC"
    face = (lambda a, b: bricks(seed)(a * 1.6, b * 2.2)) if stone else weatherboard(0.17)
    eave = 3.6
    ridge = 7.4
    p.rect(x0, 0, x1, eave, wall, both(face, falloff(eave, 0)))
    gable_end(p, x0, x1, eave, ridge, wall, "#8F9596", both(face, falloff(ridge, 0)))
    mid = (x0 + x1) / 2
    # pointed windows either side and a round one high in the gable
    for wx in (x0 + 0.8, x1 - 1.7):
        p.rect(wx - 0.08, 0.9, wx + 0.98, 2.8, "#E8E2D2")
        p.poly([(wx - 0.08, 2.8), (wx + 0.98, 2.8), (wx + 0.45, 3.45)], "#E8E2D2")
        p.rect(wx, 1.0, wx + 0.9, 2.8, "#3A4A6A", lambda a, b: 0.9 + 0.3 * np.sin(a * 9) * np.sin(b * 7))
        p.poly([(wx, 2.8), (wx + 0.9, 2.8), (wx + 0.45, 3.35)], "#6A3A5A")
    ring = [(mid + 0.45 * math.cos(t), 5.2 + 0.45 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 24)]
    p.poly(ring, "#E8E2D2")
    p.poly([(mid + 0.35 * math.cos(t), 5.2 + 0.35 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 24)], "#4A5A7A")
    # porch with its own small gable
    p.rect(mid - 1.1, 0, mid + 1.1, 2.6, wall, both(face, falloff(2.6, 0)))
    gable_end(p, mid - 1.1, mid + 1.1, 2.6, 3.6, wall, "#8F9596", face, 0.2)
    p.rect(mid - 0.5, 0, mid + 0.5, 2.0, "#5A3A24")
    p.poly([(mid - 0.5, 2.0), (mid + 0.5, 2.0), (mid, 2.4)], "#5A3A24")
    p.rect(mid - 0.02, 0, mid + 0.02, 2.0, "#3A2414")
    # the cross
    p.rect(mid - 0.06, ridge + 0.1, mid + 0.06, ridge + 1.3, "#D8D4CA")
    p.rect(mid - 0.35, ridge + 0.8, mid + 0.35, ridge + 0.92, "#D8D4CA")
    p.weather(0.6)
    foot_shadow(p, x0, x1)
    return p


def school(seed: int = 9) -> Painter:
    """Low skillion-roofed pavilions with a covered way, a tank and a flagpole: nothing over about 4 m."""
    W = 26.0
    p = Painter(W + 2.0, 8.0, seed)
    x0 = 1.0
    wall = "#CFC8B8"
    trim = "#2E6B8E"
    p.lit = 0.05   # nobody at school at night
    for k, (a, b) in enumerate(((x0, x0 + 10), (x0 + 15, x0 + 25))):
        p.poly([(a - 0.4, 3.2), (b + 0.4, 3.2), (b + 0.4, 3.9), (a - 0.4, 3.55)], "#B5BCBE", corrugated(0.16, 0.15))
        p.rect(a, 0.5, b, 3.25, wall, both(bricks(seed + k), falloff(3.2, 0)))
        p.rect(a, 0, b, 0.5, "#8A8070")
        for j in range(4):
            window(p, a + 0.6 + j * 2.4, 1.2, 1.8, 1.5, "#F0F0EA", 4)
        p.rect(a - 0.4, 3.15, b + 0.4, 3.3, trim)
    # the covered way between, a door, the school's name
    p.rect(x0 + 10, 2.6, x0 + 15, 2.9, "#B5BCBE")
    for k in range(3):
        p.rect(x0 + 10.4 + k * 2.1, 0, x0 + 10.55 + k * 2.1, 2.6, trim)
    p.rect(x0 + 10.6, 3.0, x0 + 14.4, 3.7, "#F4F1EA")
    p.text("STATE SCHOOL", x0 + 12.5, 3.35, 0.38, trim, wide_m=3.6)
    tank(p, x0 + 25.4, 2.2, 2.0, "#C9CDB8", 0.0, 0.1)
    fx = x0 + 9.6
    p.rect(fx, 3.9, fx + 0.07, 7.4, "#DCDCDC")
    p.rect(fx + 0.07, 6.4, fx + 1.4, 7.2, "#1F3C8C")
    p.weather(0.6)
    foot_shadow(p, x0, x0 + 27.6)
    return p


def house(seed: int, wall: str, roof: str, trim: str, tank_side: int = 1) -> Painter:
    """A weatherboard cottage on short stumps: hipped iron roof, a verandah across the front, a tank at the side."""
    W = 10.0
    p = Painter(W + 5.2, 6.6, seed)
    x0 = 0.6 if tank_side > 0 else 4.6
    x1 = x0 + W
    eave = 3.4
    corrugated_roof_hip(p, x0, x1, eave, 5.6, roof, 0.4, 2.6)
    p.rect(x0, 0.5, x1, eave, wall, both(weatherboard(0.18), falloff(eave, 0)))
    p.rect(x0, 0, x1, 0.55, "#5E5046")
    for k in range(8):   # lattice under the floor
        lx = x0 + k * W / 7
        p.line(lx, 0.05, lx + 0.5, 0.5, 0.04, "#C8C0B0", 0.8)
        p.line(lx + 0.5, 0.05, lx, 0.5, 0.04, "#C8C0B0", 0.8)
    rng = np.random.default_rng(seed)
    layout = rng.integers(0, 3)
    door_x = x0 + (W / 2 - 0.5 if layout == 0 else 2.6 if layout == 1 else W - 3.6)
    for wx in (x0 + 0.8, x0 + 4.0, x1 - 2.2):
        if abs(wx - door_x) > 1.2:
            window(p, wx, 1.3, 1.3, 1.5, trim, 2)
    door(p, door_x, 0.95, 2.6, "#7A5A3A")
    p.rect(door_x - 0.3, 0, door_x + 1.25, 0.5, "#8E8676")   # steps
    p.rect(door_x - 0.3, 0.25, door_x + 1.25, 0.3, "#6E665A")
    verandah(p, x0, x1, 2.85, 5, roof, trim, 0.35, rail=bool(rng.integers(0, 2)), floor=0.5)
    tx = x1 + 0.4 if tank_side > 0 else x0 - 3.96
    tank(p, tx, 3.56, 2.6, "#B9BDC0", 0.5, 0.35)
    p.weather(0.9)
    foot_shadow(p, min(x0, tx), max(x1, tx + 3.56))
    return p


def shed(seed: int = 10) -> Painter:
    """The workshop: a corrugated-iron shed end on, a roller door, rust streaks, MECHANICAL REPAIRS."""
    W = 12.0
    p = Painter(W + 1.4, 6.2, seed)
    x0, x1 = 0.7, W + 0.7
    wall = "#A8A29A"
    p.lit = 0.3
    p.rect(x0, 0, x1, 3.8, wall, both(corrugated(0.13, 0.25), falloff(3.8, 0, 0.18)))
    gable_end(p, x0, x1, 3.8, 5.6, wall, "#8F9393", both(corrugated(0.13, 0.25), falloff(5.6, 3.8)), 0.25)
    # roller door, half up, the dark inside
    p.rect(x0 + 1.0, 0, x0 + 6.0, 3.3, "#2A2622")
    p.rect(x0 + 1.0, 1.9, x0 + 6.0, 3.3, "#B8B4AA", corrugated(0.09, 0.3, vertical=False))
    p.rect(x0 + 0.9, 3.3, x0 + 6.1, 3.45, "#6E6A64")
    # an engine block on a stand inside and a drum
    p.rect(x0 + 2.0, 0, x0 + 2.1, 0.8, "#3A3A3A")
    p.rect(x0 + 1.7, 0.8, x0 + 2.9, 1.5, "#4E3A2E")
    p.rect(x0 + 4.4, 0, x0 + 5.2, 1.0, "#2F5D8C")
    door(p, x0 + 7.6, 0.95, 2.2, "#7E8288")
    window(p, x0 + 9.3, 1.3, 1.4, 1.0, "#9A9690", 2, "#3A3E40")
    p.rect(x0 + 6.8, 3.85, x1 - 0.3, 4.65, "#F2EEDF")
    p.text("MECHANICAL REPAIRS", (x0 + 6.8 + x1 - 0.3) / 2, 4.25, 0.36, "#B8322A", wide_m=4.6)
    p.text("TYRES", (x0 + 6.8 + x1 - 0.3) / 2, 3.95, 0.0001, "#B8322A")
    rust_streaks(p, x0, x1, 3.8, 0.5, 30, 0.35)
    # old tyres stacked by the door
    for k in range(3):
        p.rect(x1 - 1.6, k * 0.27, x1 - 0.5, k * 0.27 + 0.25, "#1E1E1E", lambda a, b: 0.8 + 0.3 * np.abs(np.sin(b * 25)))
    p.weather(1.0)
    foot_shadow(p, x0, x1)
    return p


def silos(seed: int = 11) -> Painter:
    """Concrete town silos by the railway: four cells 9.5 m across and 29 m tall, a head house on top."""
    cell_d = 9.5
    n = 4
    W = cell_d * n + 6
    p = Painter(W + 2, 36.0, seed)
    x0 = 1.0
    top = 29.0
    for k in range(n):
        a = x0 + k * cell_d
        def shade(xm, ym, a=a):
            u = np.clip((xm - a) / cell_d, 0, 1)
            pour = 1 + 0.03 * np.sin(ym / 1.2 * 2 * math.pi)   # lines of each day's pour
            return (0.66 + 0.42 * np.maximum(np.sin(u * math.pi), 0) ** 0.7 - 0.12 * u) * pour
        p.rect(a, 0, a + cell_d, top, "#E8E4DA", shade)
    p.rect(x0, top, x0 + cell_d * n, top + 0.4, "#D8D4CA")
    # the head house on top and the elevator down the side
    p.rect(x0 + cell_d * 1.2, top + 0.4, x0 + cell_d * 2.8, top + 5.2, "#C9CCCE", both(corrugated(0.15, 0.2), falloff(top + 5, top, 0.2)))
    p.poly([(x0 + cell_d * 1.15, top + 5.2), (x0 + cell_d * 2.85, top + 5.2), (x0 + cell_d * 2.0, top + 6.4)], "#A8ACAE")
    ex = x0 + cell_d * n
    p.rect(ex, 0, ex + 2.2, top + 2.0, "#C9CCCE", both(corrugated(0.15, 0.2), falloff(top, 0, 0.15)))
    p.rect(ex + 2.2, 0, ex + 5.6, 5.5, "#B8BCBE", both(corrugated(0.15, 0.2), falloff(5.5, 0)))   # receival shed
    p.poly([(ex + 2.0, 5.5), (ex + 5.8, 5.5), (ex + 5.8, 6.2)], "#9CA0A2")
    for k in range(8):
        p.rect(ex + 0.3, 3 + k * 3.4, ex + 0.5, 3.2 + k * 3.4, "#6A6E70")
    # the town's name, painted high across the cells, weathered
    p.text("WHEAT", x0 + cell_d * 2, top - 4.0, 2.6, "#B8A890")
    for _ in range(26):   # stains running from the top
        sx = p.rng.uniform(x0, x0 + cell_d * n)
        p.poly([(sx - 0.15, top), (sx + 0.15, top), (sx + 0.05, top - p.rng.uniform(3, 14)), (sx - 0.05, top - p.rng.uniform(3, 14))],
               "#8A8070", opacity=0.25)
    p.weather(0.5)
    foot_shadow(p, x0, ex + 5.6, 0.6)
    return p


def farm_silos(seed: int = 12) -> Painter:
    """Three galvanised farm silos on legs, cone tops, 4.4 m across and 8 m tall."""
    d = 4.4
    p = Painter(3 * d + 3.0, 11.5, seed)
    for k in range(3):
        a = 0.6 + k * (d + 0.6)
        legs = 1.6
        for lx in (a + 0.3, a + d - 0.45, a + d / 2 - 0.08):
            p.rect(lx, 0, lx + 0.15, legs + 0.4, "#8E9294")
        p.poly([(a, legs + 1.4), (a + d, legs + 1.4), (a + d / 2 + 0.3, legs), (a + d / 2 - 0.3, legs)], "#C9CCCE",
               lambda xm, ym, a=a: 0.7 + 0.35 * np.sin(np.clip((xm - a) / d, 0, 1) * math.pi))
        def shade(xm, ym, a=a):
            u = np.clip((xm - a) / d, 0, 1)
            return (0.6 + 0.5 * np.maximum(np.sin(u * math.pi), 0) ** 0.6 - 0.15 * u) * (1 + 0.15 * np.sin(ym / 0.076 * math.pi))
        p.rect(a, legs + 1.4, a + d, legs + 6.4, "#C9CCCE", shade)
        p.poly([(a - 0.05, legs + 6.4), (a + d + 0.05, legs + 6.4), (a + d / 2 + 0.25, legs + 8.0), (a + d / 2 - 0.25, legs + 8.0)], "#C9CCCE",
               lambda xm, ym, a=a: 0.75 + 0.35 * np.sin(np.clip((xm - a) / d, 0, 1) * math.pi))
        p.rect(a + d * 0.8, legs + 1.4, a + d * 0.8 + 0.06, legs + 6.8, "#7E8284")   # ladder rail
        rust_streaks(p, a, a + d, legs + 6.4, legs + 1.4, 5, 0.15)
    p.weather(0.5)
    foot_shadow(p, 0.6, 3 * d + 1.8, 0.3)
    return p


def dongas(seed: int = 13) -> Painter:
    """A row of motel cabins: demountables with skillion roofs and an air conditioner each."""
    p = Painter(20.0, 4.2, seed)
    for k in range(3):
        a = 0.5 + k * 6.4
        p.poly([(a - 0.2, 2.9), (a + 6.2, 2.9), (a + 6.2, 3.3), (a - 0.2, 3.05)], "#B0B4B4", corrugated(0.14, 0.2))
        p.rect(a, 0.4, a + 6.0, 2.95, "#DAD3C2", both(corrugated(0.25, 0.08), falloff(2.9, 0)))
        p.rect(a + 0.2, 0, a + 0.4, 0.4, "#5A5248")
        p.rect(a + 5.6, 0, a + 5.8, 0.4, "#5A5248")
        door(p, a + 0.8, 0.85, 2.0, "#8C6B4A")
        window(p, a + 2.6, 1.3, 1.4, 1.0, "#ECE8DE", 2)
        p.rect(a + 4.5, 1.5, a + 5.5, 2.2, "#E4E2DC")
        p.rect(a + 4.6, 1.6, a + 5.4, 2.1, "#B8B6AE", corrugated(0.05, 0.3, vertical=False))
        p.rect(a + 0.6, 0, a + 1.9, 0.4, "#8E8676")
        p.text(str(k + 1), a + 1.23, 2.6, 0.22, "#5A4632")
    p.weather(0.8)
    foot_shadow(p, 0.5, 19.3)
    return p


def windmill(seed: int = 14) -> Painter:
    """A steel lattice windmill over a bore, its wheel side on to the road, a tank beside it."""
    p = Painter(9.0, 13.0, seed)
    mid = 3.0
    top = 10.5
    steel = "#6E7276"
    for side in (-1, 1):
        p.line(mid + side * 1.4, 0, mid + side * 0.25, top, 0.11, steel)
    for k in range(6):
        y0 = k * top / 6
        y1 = (k + 1) * top / 6
        w0 = 1.4 - 1.15 * y0 / top
        w1 = 1.4 - 1.15 * y1 / top
        p.line(mid - w0, y0, mid + w1, y1, 0.05, steel)
        p.line(mid + w0, y0, mid - w1, y1, 0.05, steel)
        p.rect(mid - w1, y1 - 0.03, mid + w1, y1 + 0.03, steel)
    # the wheel, seen nearly edge on as it faces into the wind, and the tail vane
    cy = top + 0.6
    for k in range(18):
        ang = k / 18 * 2 * math.pi
        p.line(mid, cy, mid + 1.9 * math.cos(ang) * 0.35, cy + 1.9 * math.sin(ang), 0.07, "#B8BCC0")
    ring = [(mid + 1.9 * 0.35 * math.cos(t), cy + 1.9 * math.sin(t)) for t in np.linspace(0, 2 * math.pi, 40)]
    for i in range(len(ring) - 1):
        p.line(ring[i][0], ring[i][1], ring[i + 1][0], ring[i + 1][1], 0.05, "#8E9296")
    p.rect(mid - 0.2, cy - 0.15, mid + 0.6, cy + 0.15, "#5A5E62")
    p.line(mid + 0.5, cy, mid + 3.0, cy + 0.2, 0.06, steel)
    p.poly([(mid + 2.4, cy - 0.5), (mid + 3.6, cy - 0.3), (mid + 3.6, cy + 0.9), (mid + 2.4, cy + 0.6)], "#C8CCCE")
    p.text("SOUTHERN", mid + 3.0, cy + 0.25, 0.18, "#3A3E40")
    p.rect(mid - 0.04, 0, mid + 0.04, top, "#8A6A4A")   # pump rod
    tank(p, mid + 2.2, 3.56, 2.6, "#B9BDC0", 0.0, 0.5)
    p.weather(0.4)
    foot_shadow(p, mid - 1.6, mid + 5.8, 0.3)
    return p


RAIL_LENGTH = 40.0   # metres of line in one picture; laid end to end along the town


def railway(seed: int = 15) -> Painter:
    """A length of railway on its low bank: ballast, sleeper ends, the rail, a telegraph pole and its wires.
    Its two ends are cut square so that lengths of it laid end to end run on as one line."""
    p = Painter(RAIL_LENGTH, 7.5, seed)
    L = RAIL_LENGTH
    bank = 0.9
    # the bank: earth below, ballast on top, both running out past the ends so they join with no gap
    p.rect(-0.05, 0, L + 0.05, bank * 0.55, "#8A5A3E", lambda x, y: 0.85 + 0.1 * np.sin(x * 1.7) * np.sin(y * 9))
    p.rect(-0.05, bank * 0.55, L + 0.05, bank, "#8E8A80", lambda x, y: 0.82 + 0.25 * noise_at(x, y, seed))
    # sleeper ends every 0.68 m and the rail on its chairs
    n = int(L / 0.68)
    for k in range(n):
        sx = k * L / n
        p.rect(sx, bank - 0.02, sx + 0.24, bank + 0.16, "#4A3A2C")
    p.rect(-0.05, bank + 0.16, L + 0.05, bank + 0.24, "#5A5450")
    p.rect(-0.05, bank + 0.24, L + 0.05, bank + 0.33, "#77726C", lambda x, y: 0.9 + 0.5 * np.clip((y - bank - 0.24) / 0.09, 0, 1))
    p.rect(-0.05, bank + 0.31, L + 0.05, bank + 0.335, "#D8D4CC")   # the polished top
    # a telegraph pole with two cross arms, and wires sagging to the next
    px_ = L * 0.5
    p.rect(px_ - 0.09, 0, px_ + 0.09, 7.0, "#6A5440", lambda x, y: 0.8 + 0.2 * np.sin(x * 40))
    for y in (6.7, 6.2):
        p.rect(px_ - 0.7, y, px_ + 0.7, y + 0.1, "#5A4636")
        for dx in (-0.6, -0.2, 0.2, 0.6):
            p.rect(px_ + dx - 0.03, y + 0.1, px_ + dx + 0.03, y + 0.2, "#D8D2C0")
    for y in (6.9, 6.4):
        for k in range(40):
            a = -0.05 + (L + 0.1) * k / 40
            b = -0.05 + (L + 0.1) * (k + 1) / 40
            sag = lambda x: 0.35 * ((x - px_) / (L / 2)) ** 2   # none at the pole, most halfway to the next
            p.line(a, y - sag(a), b, y - sag(b), 0.025, "#3A3A3A", 0.8)
    p.weather(0.5)
    return p


def noise_at(x, y, seed):
    return 0.5 + 0.5 * np.sin(x * 23.1 + seed) * np.sin(y * 31.7 + x * 3.3)


def goods_shed(seed: int = 16) -> Painter:
    """The railway goods shed on its high platform: corrugated iron, a sliding door, the station's name board."""
    W = 18.0
    p = Painter(W + 2.0, 8.0, seed)
    x0, x1 = 1.0, W + 1.0
    plat = 1.1
    p.rect(x0 - 0.6, 0, x1 + 0.6, plat, "#9A8A74", both(bricks(seed), lambda x, y: 0.9))
    p.rect(x0 - 0.7, plat - 0.12, x1 + 0.7, plat, "#7A6A58")
    wall = "#A9A59C"
    p.rect(x0, plat, x1, plat + 4.0, wall, both(corrugated(0.13, 0.22), falloff(plat + 4, plat, 0.15)))
    gable_end(p, x0, x1, plat + 4.0, plat + 6.2, wall, "#8F9393", both(corrugated(0.13, 0.22), falloff(plat + 6, plat + 4)), 0.4)
    p.rect(x0 + 6.0, plat, x0 + 11.0, plat + 3.4, "#5A5650", corrugated(0.13, 0.25))   # the sliding door
    p.rect(x0 + 5.6, plat + 3.4, x0 + 11.4, plat + 3.55, "#4A4640")
    p.rect(x0 + 10.6, plat + 1.5, x0 + 10.75, plat + 1.9, "#2A2622")
    p.rect(x0 + 1.0, plat + 2.6, x0 + 5.0, plat + 3.4, "#EFE9DC")
    p.text("GOODS", x0 + 3.0, plat + 3.0, 0.45, "#2A2A2A", FONT_SERIF)
    for k in range(3):   # wool bales or bags waiting on the platform
        p.rect(x1 - 4.5 + k * 1.2, plat, x1 - 3.5 + k * 1.2, plat + 1.0, "#D8CCB0", lambda x, y: 0.85 + 0.15 * np.sin(y * 20))
    rust_streaks(p, x0, x1, plat + 4.0, plat + 1.0, 20, 0.3)
    p.weather(0.8)
    foot_shadow(p, x0 - 0.6, x1 + 0.6)
    return p


def buildings() -> dict:
    """Every picture of the outback set, by name: (painter, kind, how deep the building is in metres)."""
    return {
        "roadhouse": (lambda: roadhouse(1), 14.0),
        "fuel_canopy": (lambda: fuel_canopy(2), 9.0),
        "pole_sign": (lambda: pole_sign(3), 1.0),
        "pub_brick": (lambda: pub(4, True), 18.0),
        "pub_render": (lambda: pub(41, False), 18.0),
        "store_green": (lambda: general_store(5), 14.0),
        "store_red": (lambda: general_store(51, "STORE & NEWSAGENCY", "#F2ECD8", "#8C2A22"), 14.0),
        "post_office": (lambda: post_office(6), 10.0),
        "police": (lambda: police(7), 12.0),
        "church_timber": (lambda: church(8, False), 14.0),
        "church_stone": (lambda: church(81, True), 14.0),
        "school": (lambda: school(9), 10.0),
        "house_cream": (lambda: house(21, "#EDE4CC", "#8C3B2E", "#2E4A38", 1), 11.0),
        "house_green": (lambda: house(22, "#A9B89A", "#9AA0A0", "#F2EEE4", -1), 11.0),
        "house_white": (lambda: house(23, "#F2EFE8", "#3E5A44", "#8C3B2E", 1), 11.0),
        "house_blue": (lambda: house(24, "#B8C6CC", "#B0B4B4", "#F2EEE4", -1), 11.0),
        "house_fibro": (lambda: house(25, "#D8D0BE", "#7E8A8C", "#6E2A2A", 1), 11.0),
        "shed": (lambda: shed(10), 16.0),
        "silos": (lambda: silos(11), 12.0),
        "farm_silos": (lambda: farm_silos(12), 6.0),
        "dongas": (lambda: dongas(13), 4.0),
        "windmill": (lambda: windmill(14), 4.0),
        "railway": (lambda: railway(15), 4.0),
        "goods_shed": (lambda: goods_shed(16), 12.0),
    }


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="../game")
    ap.add_argument("--sheets", default="sheets")
    ap.add_argument("--only", default="")
    ap.add_argument("--look", default="")
    args = ap.parse_args()
    wanted = set(filter(None, args.only.split(",")))
    folder = os.path.join(args.sheets, "towns", SET)
    os.makedirs(folder, exist_ok=True)
    list_path = os.path.join(args.out, "data", "towns", SET + ".json")
    os.makedirs(os.path.dirname(list_path), exist_ok=True)
    old = {}
    if os.path.exists(list_path):
        with open(list_path) as f:
            old = {p["name"]: p for p in json.load(f)["pictures"]}
    pictures = []
    looks = []
    nights = []
    for layer, (name, (make, deep)) in enumerate(buildings().items()):
        if wanted and name not in wanted:
            if name in old:
                pictures.append(old[name])
            continue
        painter = make()
        img, info = painter.picture(name)
        info["layer"] = layer
        info["deep_m"] = deep
        img.save(os.path.join(folder, name + ".png"))
        painter.glow_picture.save(os.path.join(folder, name + "_glow.png"))
        pictures.append(info)
        looks.append(img)
        nights.append((img, painter.glow_picture))
        print(f"{name}: {info['per_m']:.1f} px/m, {info['wide_m']} m wide")
    pictures.sort(key=lambda p: p["layer"])
    with open(list_path, "w") as f:
        json.dump({"format": 1, "about": "The outback town pictures, painted by rebuild/artmaker/towns.py; packed by tools/pack_towns.gd into outback.pictures. per_m: pixels to a metre; x: the column of the building's middle; ground: the row it stands on; left top right bottom: what is painted in the cell; deep_m: how far back from its front the building runs (plants keep off it).",
                   "cell": list(CELL), "pictures": pictures}, f, indent=1)
    if args.look and looks:
        cols = 3
        rows = math.ceil(len(looks) / cols)
        sheet = Image.new("RGBA", (CELL[0] * cols // 2, CELL[1] * rows // 2), (180, 205, 230, 255))
        for i, img in enumerate(looks):
            small = img.resize((CELL[0] // 2, CELL[1] // 2), Image.LANCZOS)
            sheet.alpha_composite(small, ((i % cols) * CELL[0] // 2, (i // cols) * CELL[1] // 2))
        sheet.convert("RGB").save(args.look)
        night = Image.new("RGB", sheet.size, (20, 24, 48))
        for i, (img, lit) in enumerate(nights):
            a = np.asarray(img.resize((CELL[0] // 2, CELL[1] // 2), Image.LANCZOS), np.float32) / 255
            g = np.asarray(lit.resize((CELL[0] // 2, CELL[1] // 2), Image.LANCZOS), np.float32) / 255
            col = a[..., :3] * np.array([0.16, 0.19, 0.33]) * (1 - g.max(axis=2, keepdims=True)) + g
            box = ((i % cols) * CELL[0] // 2, (i // cols) * CELL[1] // 2)
            tile = np.asarray(night.crop((box[0], box[1], box[0] + CELL[0] // 2, box[1] + CELL[1] // 2)), np.float32) / 255
            out = tile * (1 - a[..., 3:4]) + np.clip(col, 0, 1) * a[..., 3:4]
            night.paste(Image.fromarray((out * 255).astype(np.uint8)), box)
        night.save(args.look.replace(".png", "_night.png"))


if __name__ == "__main__":
    main()
