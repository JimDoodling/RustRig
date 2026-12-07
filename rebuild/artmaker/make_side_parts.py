#!/usr/bin/env python3
"""Bolt-on parts drawn by code as true side views of the rig (front to the right), in the manner of the
paintings beside them: dark lines, rusty steel lit from above.

  winch.png      a winch across the rig, seen end on: its end plate and gear cover, the control box on
                 top, the rope out through the rollers at the front to its hook.
  light_bar.png  a bar of lamps across the rig: the one lamp at the near end (the spotlight painting,
                 shorter) on the end of its bar.

  python3 make_side_parts.py --game ../game [--look sheet.png]
"""
import argparse
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

FINE = 4                      # painted this many times too big, then brought down
LINE = (22, 15, 13)
STEEL = (78, 68, 66)
DARK_STEEL = (52, 44, 43)
RUST = (112, 54, 38)
ROPE = (58, 48, 44)
HOOK = (112, 42, 32)
BRIGHT = (124, 113, 108)


class Side:
    """A picture built up piece by piece, each with a dark line about it."""

    def __init__(self, wide: float, tall: float, px_per_m: float, seed: int = 7):
        self.scale = px_per_m * FINE
        self.size = (round(wide * px_per_m), round(tall * px_per_m))
        big = (self.size[0] * FINE, self.size[1] * FINE)
        self.colour = np.zeros((big[1], big[0], 3))
        self.solid = np.zeros((big[1], big[0]))
        random = np.random.default_rng(seed)
        self.blotch = self._cloud(random, big, 9.0 * FINE)    # where rust has taken
        self.grain = self._cloud(random, big, 1.6 * FINE)     # the brushwork
        rows, columns = np.mgrid[0:big[1], 0:big[0]]
        self.x, self.y = columns / self.scale, rows / self.scale

    @staticmethod
    def _cloud(random, size, radius) -> np.ndarray:
        noise = Image.fromarray(np.uint8(random.random((size[1], size[0])) * 255.0)).filter(ImageFilter.GaussianBlur(radius))
        values = np.asarray(noise, dtype=np.float64)
        return (values - values.mean()) / (values.std() + 1e-6)

    def mask(self) -> tuple:
        picture = Image.new("L", (self.colour.shape[1], self.colour.shape[0]), 0)
        return picture, ImageDraw.Draw(picture)

    def px(self, *metres) -> list:
        return [value * self.scale for value in metres]

    def lay(self, picture: Image.Image, tone, light=None, rust: float = 0.5, line: float = 1.3) -> None:
        """Puts a piece down. `light` is its shading as an array (1 = as painted); `rust` how rusty."""
        inside = np.asarray(picture, dtype=np.float64) / 255.0
        if line > 0.0:
            reach = max(int(round(line * FINE)), 1)
            edge = np.asarray(picture.filter(ImageFilter.MaxFilter(reach * 2 + 1)), dtype=np.float64) / 255.0
            self._put(edge, np.array(LINE, dtype=np.float64) * np.ones_like(self.colour))
        rusty = np.clip((self.blotch + rust * 2.0 - 1.0) * 0.8, 0.0, 1.0)[..., None]
        paint = np.array(tone, dtype=np.float64) * (1.0 - rusty) + np.array(RUST, dtype=np.float64) * rusty
        shade = (1.0 if light is None else light) * (1.0 + 0.07 * self.grain)
        self._put(inside, paint * np.clip(shade, 0.25, 1.8)[..., None])

    def _put(self, share: np.ndarray, paint: np.ndarray) -> None:
        self.colour = self.colour * (1.0 - share[..., None]) + paint * share[..., None]
        self.solid = np.maximum(self.solid, share)

    def box(self, left, top, right, bottom, tone, round_by: float = 0.0, **how) -> None:
        picture, draw = self.mask()
        draw.rounded_rectangle(self.px(left, top, right, bottom), radius=round_by * self.scale, fill=255)
        how.setdefault("light", 1.14 - 0.3 * (self.y - top) / max(bottom - top, 1e-6))
        self.lay(picture, tone, **how)

    def disc(self, x, y, radius, tone, dome: float = 0.25, **how) -> None:
        picture, draw = self.mask()
        draw.ellipse(self.px(x - radius, y - radius, x + radius, y + radius), fill=255)
        across, down = (self.x - x) / radius, (self.y - y) / radius
        how.setdefault("light", 1.0 - dome * (0.45 * across + 0.9 * down) - 0.12 * dome * (across * across + down * down))
        self.lay(picture, tone, **how)

    def shape(self, points, tone, **how) -> None:
        picture, draw = self.mask()
        draw.polygon([tuple(self.px(*point)) for point in points], fill=255)
        self.lay(picture, tone, **how)

    def rod(self, points, thick, tone, **how) -> None:
        """A round bar or rope along the points, lit along its upper side."""
        picture, draw = self.mask()
        path = [tuple(self.px(*point)) for point in points]
        draw.line(path, fill=255, width=round(thick * self.scale), joint="curve")
        for end in (path[0], path[-1]):
            half = thick * self.scale / 2.0
            draw.ellipse([end[0] - half, end[1] - half, end[0] + half, end[1] + half], fill=255)
        self.lay(picture, tone, **how)

    def done(self) -> Image.Image:
        rgba = np.dstack([np.clip(self.colour, 0.0, 255.0), self.solid * 255.0])
        return Image.fromarray(np.uint8(rgba), "RGBA").resize(self.size, Image.LANCZOS)


def winch() -> Image.Image:
    """0.38 m long and 0.29 m tall at 400 px a metre. Its drum runs across the rig."""
    side = Side(0.38, 0.29, 400.0)
    axle = (0.13, 0.15)
    # the control box and its lead, behind the end plate
    side.rod([(0.055, 0.05), (0.03, 0.075), (0.028, 0.16), (0.05, 0.2)], 0.009, ROPE, rust=0.1, line=0.9)
    side.box(0.05, 0.018, 0.165, 0.085, DARK_STEEL, round_by=0.008, rust=0.35)
    side.box(0.062, 0.03, 0.153, 0.04, (30, 24, 23), line=0.0, rust=0.0)
    # the plate the winch and its rollers are bolted to
    side.box(0.015, 0.243, 0.335, 0.258, STEEL, rust=0.75)
    # the rope from under the drum, out between the rollers
    side.rod([(0.2, 0.2), (0.332, 0.2)], 0.011, ROPE, rust=0.15, line=0.9)
    # the end plate: flat on its feet, round over the drum
    picture, draw = side.mask()
    draw.ellipse(side.px(axle[0] - 0.09, axle[1] - 0.09, axle[0] + 0.09, axle[1] + 0.09), fill=255)
    draw.rectangle(side.px(axle[0] - 0.09, axle[1], axle[0] + 0.09, 0.243), fill=255)
    side.lay(picture, STEEL, light=1.16 - 0.42 * (side.y - 0.06) / 0.18, rust=0.6)
    side.box(0.03, 0.228, 0.23, 0.243, STEEL, rust=0.7)                      # its feet
    for bar in ((0.062, 0.212), (0.198, 0.212), (0.13, 0.073)):              # the ends of the tie bars
        side.disc(bar[0], bar[1], 0.009, BRIGHT, dome=0.5, rust=0.3, line=0.9)
    side.disc(axle[0], axle[1], 0.063, DARK_STEEL, dome=0.3, rust=0.45)      # the gear cover
    for turn in range(6):
        angle = math.radians(30.0 + 60.0 * turn)
        side.disc(axle[0] + 0.049 * math.cos(angle), axle[1] + 0.049 * math.sin(angle), 0.0055, BRIGHT, dome=0.6, rust=0.25, line=0.8)
    side.disc(axle[0], axle[1], 0.027, STEEL, dome=0.5, rust=0.4)
    side.disc(axle[0], axle[1], 0.01, BRIGHT, dome=0.6, rust=0.2, line=0.9)
    side.rod([(0.176, 0.098), (0.2, 0.062)], 0.011, STEEL, rust=0.3, line=1.0)   # the free spool lever
    side.disc(0.203, 0.058, 0.011, HOOK, dome=0.5, rust=0.1, line=1.0)
    # the rollers at the front, in their frame
    side.box(0.286, 0.142, 0.316, 0.243, STEEL, round_by=0.004, rust=0.6)
    side.box(0.293, 0.186, 0.309, 0.214, (26, 19, 17), line=0.0, rust=0.0, light=np.ones_like(side.x))
    side.rod([(0.288, 0.2), (0.332, 0.2)], 0.011, ROPE, rust=0.15, line=0.0)
    for roller in (0.166, 0.228):
        side.disc(0.301, roller, 0.0125, BRIGHT, dome=0.5, rust=0.3, line=0.9)
        side.disc(0.301, roller, 0.004, DARK_STEEL, dome=0.0, rust=0.0, line=0.0)
    # the hook on the end of the rope
    side.box(0.322, 0.191, 0.342, 0.209, DARK_STEEL, round_by=0.004, rust=0.3, line=1.0)
    hook = [(0.348 + 0.02 * math.cos(math.radians(turn)), 0.228 + 0.02 * math.sin(math.radians(turn))) for turn in range(-100, 190, 10)]
    side.rod([(0.342, 0.203)] + hook, 0.011, HOOK, rust=0.25, line=1.0)
    return side.done()


LAMP_BODY = 44      # columns of the spotlight painting that are its body, behind the lens ring
LAMP_SHORT = 0.6    # a bar lamp's body is this much of the spotlight's length
LAMP_ROWS = 46      # rows of the painting kept: the head and a short leg


def light_bar(game: str) -> Image.Image:
    """0.22 m long and 0.27 m tall at 256 px a metre: the near lamp on the end of the bar."""
    whole = Image.open(os.path.join(game, "art/parts/spotlight.png")).convert("RGBA").crop((0, 0, 64, LAMP_ROWS))
    short = round(LAMP_BODY * LAMP_SHORT)
    lamp = Image.new("RGBA", (short + 64 - LAMP_BODY, LAMP_ROWS), (0, 0, 0, 0))
    lamp.paste(whole.crop((0, 0, LAMP_BODY, LAMP_ROWS)).resize((short, LAMP_ROWS), Image.LANCZOS), (0, 0))
    lamp.paste(whole.crop((LAMP_BODY, 0, 64, LAMP_ROWS)), (short, 0))
    side = Side(0.22, 0.27, 256.0, seed=11)
    side.shape([(0.075, 0.262), (0.09, 0.225), (0.145, 0.225), (0.16, 0.262)], DARK_STEEL, rust=0.45,
            light=1.1 - 0.3 * (side.y - 0.225) / 0.04)                              # the foot it bolts on by
    side.box(0.085, 0.172, 0.15, 0.232, DARK_STEEL, round_by=0.006, rust=0.4)           # the end of the bar
    side.disc(0.1175, 0.202, 0.011, BRIGHT, dome=0.5, rust=0.3, line=0.9)
    picture = side.done()
    picture.alpha_composite(lamp, ((picture.width - lamp.width) // 2 + 2, 0))
    return picture


if __name__ == "__main__":
    args = argparse.ArgumentParser()
    args.add_argument("--game", default="../game")
    args.add_argument("--look", default="")
    chosen = args.parse_args()
    made = {"winch.png": winch(), "light_bar.png": light_bar(chosen.game)}
    for name, picture in made.items():
        picture.save(os.path.join(chosen.game, "art/parts", name))
        print(name, picture.size)
    if chosen.look:
        sheet = Image.new("RGBA", (sum(p.width for p in made.values()) * 5 + 60, max(p.height for p in made.values()) * 5 + 40), (60, 66, 80, 255))
        at = 20
        for picture in made.values():
            sheet.alpha_composite(picture.resize((picture.width * 5, picture.height * 5), Image.NEAREST), (at, 20))
            at += picture.width * 5 + 20
        sheet.convert("RGB").save(chosen.look, quality=92)
