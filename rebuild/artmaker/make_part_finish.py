#!/usr/bin/env python3
"""Makes the finish layer for the finished paintings of parts (engines, gearboxes, tanks...), so the game
can paint and rust them: for each `name.png` in game/art/parts a `name_finish.png` beside it.

  red    where paint goes: the part's body. Not its outline and deepest gaps, and not bright bare metal
         (polished covers, alloy, chrome), which stays as painted.
  green  where wear starts first: hollows, edges and wherever the painting is rusty already.
  blue   the painting's own light and shade, for paint and rust put over it to take (mid grey: where the
         body is well lit; never much brighter, so paint keeps its colour).

Parts marked "paints": false in data/parts.json (the driver, the seats) get none and cannot be painted.

  python3 make_part_finish.py --game ../game [--only file.png,file.png] [--look sheet.png]
"""
import argparse
import json
import os

import numpy as np
from PIL import Image, ImageFilter


def soft(values, radius):
    """A 0..1 field blurred."""
    picture = Image.fromarray(np.uint8(np.clip(values, 0.0, 1.0) * 255.0))
    return np.asarray(picture.filter(ImageFilter.GaussianBlur(radius)), dtype=np.float64) / 255.0


def between(low, high, values):
    part = np.clip((values - low) / (high - low), 0.0, 1.0)
    return part * part * (3.0 - 2.0 * part)


def finish_of(picture):
    rgba = np.asarray(picture.convert("RGBA"), dtype=np.float64) / 255.0
    rgb, solid = rgba[..., :3], rgba[..., 3]
    light = rgb @ np.array([0.3, 0.5, 0.2])
    most, least = rgb.max(axis=2), rgb.min(axis=2)
    colourful = (most - least) / np.maximum(most, 1e-3)
    size = max(picture.size)
    # paint: the body, less the dark outline and gaps, less bright metal with no colour in it
    bare_metal = between(0.36, 0.5, light) * (1.0 - between(0.1, 0.2, colourful))
    paint = between(0.02, 0.06, light) * (1.0 - bare_metal) * between(0.5, 0.9, solid)
    paint = soft(paint, size / 400.0)
    # wear: hollows (darker than their surroundings), the rim of the part, and rust that is there already
    around = soft(light, size / 24.0)
    hollow = np.clip((around - light) * 3.0, -0.35, 0.5)
    rim = 1.0 - soft(solid, size / 40.0)
    red, green, blue = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    rusty = between(0.08, 0.3, (red - blue) / np.maximum(most, 1e-3) - 0.25) * between(0.02, 0.12, red - green)
    wear = np.clip(0.5 + 0.5 * hollow + 0.6 * rim + 0.3 * soft(rusty, size / 120.0), 0.0, 1.0) * np.ceil(solid)
    # light: the painting's brightness against its body where that is well lit, softened a little so paint
    # is not as pitted as the rust it covers
    body = paint > 0.5
    usual = np.percentile(light[body], 85) if body.any() else 0.3
    shade = np.clip(0.5 * (0.5 * soft(light, size / 150.0) + 0.5 * light) / max(usual, 0.05), 0.0, 0.6)
    out = np.dstack([paint, wear, shade])
    return Image.fromarray(np.uint8(np.clip(out, 0.0, 1.0) * 255.0 + 0.5), "RGB")


IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=0
mipmaps/generate=true
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--game", required=True)
    parser.add_argument("--only", default="")
    parser.add_argument("--look", default="")
    args = parser.parse_args()
    parts = json.load(open(os.path.join(args.game, "data", "parts.json")))["parts"]
    files = []
    for part in parts.values():
        name = part.get("sprite", {}).get("file")
        if name and part.get("paints", True) and name not in files:
            files.append(name)
    if args.only:
        files = [name for name in files if name in args.only.split(",")]
    folder = os.path.join(args.game, "art", "parts")
    shown = []
    for name in files:
        picture = Image.open(os.path.join(folder, name))
        made = finish_of(picture)
        path = os.path.join(folder, name[:-4] + "_finish.png")
        made.save(path)
        if not os.path.exists(path + ".import"):
            open(path + ".import", "w").write(IMPORT)
        shown.append((picture.convert("RGBA"), made))
    if args.look:
        cell = 256
        sheet = Image.new("RGB", (cell * 4, cell * len(shown)), (70, 80, 95))
        for row, (picture, made) in enumerate(shown):
            scale = cell / max(picture.size)
            size = (max(1, int(picture.width * scale)), max(1, int(picture.height * scale)))
            sheet.paste(picture.resize(size), (0, row * cell), picture.resize(size))
            for k in range(3):
                sheet.paste(made.getchannel(k).resize(size), (cell * (k + 1), row * cell))
        sheet.save(args.look)
    print("%d part pictures given a finish layer" % len(files))


if __name__ == "__main__":
    main()
