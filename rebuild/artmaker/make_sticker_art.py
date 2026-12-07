#!/usr/bin/env python3
"""Draws the stencils that can be painted on a panel: white shapes with clean edges, one picture each in
game/art/stickers, named as in data/parts.json "stickers". The game shows them in whatever colour is picked.

  python3 make_sticker_art.py --game ../game [--look sheet.png]
"""
import argparse
import json
import math
import os

from PIL import Image, ImageDraw, ImageFont

SIZE = 256
OVER = 4          # drawn this many times too big and shrunk, for clean edges
MARGIN = 10       # clear pixels round every shape, so no edge is cut off when it is shrunk on screen
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"


def canvas():
    picture = Image.new("L", (SIZE * OVER, SIZE * OVER), 0)
    return picture, ImageDraw.Draw(picture)


def scaled(points):
    """Points given 0..1 across the clear part of the picture, as pixels of the big canvas."""
    room = SIZE - 2 * MARGIN
    return [((MARGIN + x * room) * OVER, (MARGIN + y * room) * OVER) for x, y in points]


def star():
    picture, pen = canvas()
    points = []
    for k in range(10):
        angle = -math.pi / 2 + k * math.pi / 5
        radius = 0.5 if k % 2 == 0 else 0.2
        points.append((0.5 + radius * math.cos(angle), 0.52 + radius * math.sin(angle)))
    pen.polygon(scaled(points), fill=255)
    return picture


def roundel():
    picture, pen = canvas()
    for radius, ink in [(0.5, 255), (0.36, 0), (0.2, 255)]:
        box = scaled([(0.5 - radius, 0.5 - radius), (0.5 + radius, 0.5 + radius)])
        pen.ellipse(box[0] + box[1], fill=ink)
    return picture


def stripe():
    picture, pen = canvas()
    pen.polygon(scaled([(0.0, 0.36), (1.0, 0.36), (1.0, 0.56), (0.0, 0.56)]), fill=255)
    pen.polygon(scaled([(0.0, 0.61), (1.0, 0.61), (1.0, 0.66), (0.0, 0.66)]), fill=255)
    return picture


def chevrons():
    picture, pen = canvas()
    top, bottom, lean = 0.3, 0.7, 0.2
    x = -0.4
    while x < 1.2:
        pen.polygon(scaled([(x, bottom), (x + 0.14, bottom), (x + 0.14 + lean, top), (x + lean, top)]), fill=255)
        x += 0.28
    # trim to the band's own ends
    box = scaled([(0.0, top), (1.0, bottom)])
    mask = Image.new("L", picture.size, 0)
    ImageDraw.Draw(mask).rectangle(box[0] + box[1], fill=255)
    return Image.composite(picture, Image.new("L", picture.size, 0), mask)


def arrow():
    picture, pen = canvas()
    pen.polygon(scaled([(0.0, 0.4), (0.58, 0.4), (0.58, 0.22), (1.0, 0.5), (0.58, 0.78), (0.58, 0.6), (0.0, 0.6)]), fill=255)
    return picture


def bolt():
    picture, pen = canvas()
    pen.polygon(scaled([(0.62, 0.0), (0.2, 0.55), (0.46, 0.55), (0.3, 1.0), (0.8, 0.4), (0.53, 0.4), (0.72, 0.0)]), fill=255)
    return picture


def flames():
    """Flames streaming back from the right: licks with a round root and a curled, pointed tail."""
    picture, pen = canvas()
    for root_y, reach, curl, fat in [(0.5, 1.0, -0.06, 0.2), (0.27, 0.8, -0.2, 0.16), (0.73, 0.82, 0.2, 0.16), (0.12, 0.5, -0.1, 0.1), (0.88, 0.5, 0.1, 0.1)]:
        upper, lower = [], []
        for k in range(61):
            along = k / 60.0
            x = 1.0 - along * reach
            middle = root_y + curl * along * along + 0.045 * math.sin(along * 6.5 + root_y * 9.0) * along
            half = fat * (1.0 - along) ** 1.15 * (0.62 + 0.38 * math.sin(along * math.pi * 1.3))
            upper.append((x, middle - half))
            lower.append((x, middle + half))
        pen.polygon(scaled(upper + lower[::-1]), fill=255)
    pen.polygon(scaled([(0.84, 0.04), (1.0, 0.04), (1.0, 0.96), (0.84, 0.96)]), fill=255)
    return picture


def chequer():
    picture, pen = canvas()
    cells_x, cells_y = 6, 3
    top, cell = 0.25, 1.0 / cells_x
    for row in range(cells_y):
        for column in range(cells_x):
            if (row + column) % 2 == 0:
                box = scaled([(column * cell, top + row * cell), ((column + 1) * cell, top + (row + 1) * cell)])
                pen.rectangle(box[0] + box[1], fill=255)
    return picture


def digit(character):
    """A stencil numeral: bold, with the bridge a cut stencil needs down its middle."""
    picture, pen = canvas()
    font = ImageFont.truetype(FONT, int(SIZE * OVER * 0.92))
    box = pen.textbbox((0, 0), character, font=font)
    x = (SIZE * OVER - (box[2] - box[0])) / 2 - box[0]
    y = (SIZE * OVER - (box[3] - box[1])) / 2 - box[1]
    pen.text((x, y), character, fill=255, font=font)
    bridge = SIZE * OVER * 0.018
    middle = x + box[0] + (box[2] - box[0]) / 2
    if character != "1":
        pen.rectangle((middle - bridge, 0, middle + bridge, SIZE * OVER), fill=0)
    return picture


SHAPES = {"star": star, "roundel": roundel, "stripe": stripe, "chevrons": chevrons, "arrow": arrow, "bolt": bolt, "flames": flames, "chequer": chequer}

IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=0
mipmaps/generate=true
process/fix_alpha_border=true
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--game", required=True)
    parser.add_argument("--look", default="")
    args = parser.parse_args()
    stickers = json.load(open(os.path.join(args.game, "data", "parts.json")))["stickers"]
    folder = os.path.join(args.game, "art", "stickers")
    os.makedirs(folder, exist_ok=True)
    made = []
    for key, sticker in stickers.items():
        mask = SHAPES[key]() if key in SHAPES else digit(sticker["name"])
        mask = mask.resize((SIZE, SIZE), Image.LANCZOS)
        picture = Image.merge("RGBA", [Image.new("L", mask.size, 255)] * 3 + [mask])
        path = os.path.join(folder, sticker["file"])
        picture.save(path)
        if not os.path.exists(path + ".import"):
            open(path + ".import", "w").write(IMPORT)
        made.append(picture)
    if args.look:
        across = 6
        sheet = Image.new("RGB", (across * SIZE, ((len(made) + across - 1) // across) * SIZE), (150, 60, 40))
        for k, picture in enumerate(made):
            sheet.paste(picture, ((k % across) * SIZE, (k // across) * SIZE), picture)
        sheet.save(args.look)
    print("%d stencils drawn" % len(made))


if __name__ == "__main__":
    main()
