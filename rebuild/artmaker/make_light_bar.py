"""The bar of four spotlights, seen from the side of the rig.

The lamps point forward (to the right), one behind the other across the rig,
so each further lamp shows a little ahead of and above the nearer one, the way
the spotlight's own far leg does.  Built from the spotlight painting so the
two match:

    python3 make_light_bar.py --out ../game
"""
import argparse
import os

from PIL import Image, ImageDraw, ImageEnhance

LAMPS = 4
STEP = (19, -7)        # pixels each further lamp sits ahead of and above the nearer one
LEG = 50               # rows of the spotlight kept: the head and a short leg
BODY = 44              # columns of the spotlight that are its body, behind the lens ring
SHORT = 0.6            # a bar lamp's body is this much of the spotlight's length
FOOT = (20, 49)        # where a lamp's near leg meets the bar
FAR_FOOT = 37          # and its far leg
THICK = 8              # of the bar
OVER = 7               # the bar runs on this far past the end lamps
DIMS = 0.09            # each further lamp is this much darker
LINE = (24, 17, 16, 255)
STEEL = [(84, 46, 37, 255), (64, 36, 31, 255), (46, 27, 25, 255)]   # top, face, underside


def bar(draw: ImageDraw.ImageDraw, near: tuple, far: tuple) -> None:
    """A square bar from under the near lamp to under the far one."""
    for row in range(-1, THICK + 1):
        tone = LINE if row in (-1, THICK) else STEEL[0 if row < 2 else (2 if row > THICK - 3 else 1)]
        draw.line([(near[0], near[1] + row), (far[0], far[1] + row)], fill=tone, width=1)
    for end in (near, far):
        draw.line([(end[0], end[1] - 1), (end[0], end[1] + THICK)], fill=LINE, width=1)


def paint(game: str) -> Image.Image:
    whole = Image.open(os.path.join(game, "art/parts/spotlight.png")).convert("RGBA").crop((0, 0, 64, LEG))
    short = round(BODY * SHORT)
    lamp = Image.new("RGBA", (short + 64 - BODY, LEG), (0, 0, 0, 0))
    lamp.paste(whole.crop((0, 0, BODY, LEG)).resize((short, LEG), Image.LANCZOS), (0, 0))
    lamp.paste(whole.crop((BODY, 0, 64, LEG)), (short, 0))
    reach = (STEP[0] * (LAMPS - 1), -STEP[1] * (LAMPS - 1))
    wide = OVER + lamp.width + reach[0] + 1
    tall = reach[1] + FOOT[1] + THICK + 2
    picture = Image.new("RGBA", (wide + wide % 2, tall + tall % 2), (0, 0, 0, 0))
    draw = ImageDraw.Draw(picture)
    first = (OVER, reach[1])
    near = (first[0] + FOOT[0] - OVER - 6, first[1] + FOOT[1])
    far = (first[0] + reach[0] + FAR_FOOT + 6, near[1] - round((reach[0] + FAR_FOOT - FOOT[0] + 12 + OVER) * -STEP[1] / STEP[0]))
    bar(draw, near, far)
    for back in range(LAMPS - 1, -1, -1):
        one = lamp
        if back:
            alpha = one.getchannel("A")
            one = ImageEnhance.Brightness(one.convert("RGB")).enhance(1.0 - DIMS * back).convert("RGBA")
            one.putalpha(alpha)
        picture.alpha_composite(one, (first[0] + STEP[0] * back, first[1] + STEP[1] * back))
    return picture


if __name__ == "__main__":
    args = argparse.ArgumentParser()
    args.add_argument("--out", default="../game")
    out = args.parse_args().out
    made = paint(out)
    made.save(os.path.join(out, "art/parts/light_bar.png"))
    print("light_bar.png", made.size)
