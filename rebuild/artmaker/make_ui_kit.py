"""The pictures the game's panels, buttons and other controls are drawn from (the "worn oiled steel" kit).

    python make_ui_kit.py        writes game/art/ui/*.png

Each picture is a nine-patch: its corners are drawn as they are, its edges and middle are stretched, so the
margins in game/scripts/ui/ui_theme.gd must match the ones here (MARGIN below). Everything is made from
noise, gradients and a few shapes with a fixed seed, so running it again gives the same pictures.
The look follows the art critic's spec of 2026-12-09: warm dark steel, a pressed bevel, wear only at the
edges, text areas kept clean (noise at 6% or less).
"""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "game", "art", "ui")

BODY_TOP = (0x2E, 0x24, 0x1E)
BODY_FOOT = (0x23, 0x1B, 0x17)
EDGE_DARK = (0x12, 0x0D, 0x0A)
BEVEL_LIGHT = (0x5A, 0x46, 0x36)
BEVEL_SHADE = (0x0E, 0x0A, 0x08)
CHIP = (0x6B, 0x52, 0x40)
RIVET = (0x4A, 0x3A, 0x2E)
RIVET_LIGHT = (0x7A, 0x63, 0x50)
RUST = (0x9E, 0x3A, 0x24)
OCHRE = (0xE0, 0xA0, 0x40)


def rng(seed):
    return np.random.default_rng(seed)


def noise(w, h, seed, scale=2):
    """Value noise in -1..1, blocks of `scale` pixels smoothed."""
    r = rng(seed)
    small = r.uniform(-1, 1, (h // scale + 2, w // scale + 2)).astype(np.float32)
    img = Image.fromarray(((small + 1) * 127.5).astype(np.uint8)).resize((w + 2 * scale, h + 2 * scale), Image.BICUBIC)
    a = np.asarray(img, dtype=np.float32)[scale:scale + h, scale:scale + w] / 127.5 - 1
    return a


def streaks(w, h, seed):
    """Faint brushed lines running across."""
    r = rng(seed)
    rows = r.uniform(-1, 1, (h, 1)).astype(np.float32)
    along = noise(w, h, seed + 1, 16) * 0.5
    return np.clip(rows + along, -1, 1)


def plate(w, h, top, foot, seed, grain=0.04, brushed=0.03, alpha=1.0):
    """A steel plate's body: a gradient top to foot, noise and brushed streaks, as float RGBA."""
    t = np.linspace(0, 1, h, dtype=np.float32)[:, None, None]
    col = np.array(top, np.float32)[None, None] * (1 - t) + np.array(foot, np.float32)[None, None] * t
    col = np.broadcast_to(col, (h, w, 3)).copy()
    n = noise(w, h, seed) * grain + streaks(w, h, seed + 7) * brushed
    col *= (1 + n)[..., None]
    out = np.zeros((h, w, 4), np.float32)
    out[..., :3] = col
    out[..., 3] = 255 * alpha
    return out


def rounded_mask(w, h, radius):
    m = Image.new("L", (w * 4, h * 4), 0)
    ImageDraw.Draw(m).rounded_rectangle((0, 0, w * 4 - 1, h * 4 - 1), radius * 4, fill=255)
    return np.asarray(m.resize((w, h), Image.LANCZOS), np.float32) / 255


def ring(mask, width):
    """The band `width` pixels in from the mask's edge."""
    m = Image.fromarray((mask * 255).astype(np.uint8))
    inner = m.filter(ImageFilter.MinFilter(width * 2 + 1))
    return np.clip(mask - np.asarray(inner, np.float32) / 255, 0, 1)


def paint(px, mask, colour, amount=1.0):
    a = (mask * amount)[..., None]
    px[..., :3] = px[..., :3] * (1 - a) + np.array(colour, np.float32) * a


def bevel(px, mask, light, shade, strength=0.6):
    """A one pixel highlight on the top and left inside edge and a shade on the bottom and right."""
    m = (mask > 0.5).astype(np.float32)
    up = np.zeros_like(m)
    up[1:, :] = m[1:, :] - m[:-1, :]
    left = np.zeros_like(m)
    left[:, 1:] = m[:, 1:] - m[:, :-1]
    down = np.zeros_like(m)
    down[:-1, :] = m[:-1, :] - m[1:, :]
    right = np.zeros_like(m)
    right[:, :-1] = m[:, :-1] - m[:, 1:]
    # shift each one pixel inward, under the dark border
    hl = np.clip(np.roll(up, 2, 0) + np.roll(left, 2, 1), 0, 1) * m
    sh = np.clip(np.roll(down, -2, 0) + np.roll(right, -2, 1), 0, 1) * m
    paint(px, hl, light, strength)
    paint(px, sh, shade, strength)


def chips(px, mask, seed, w, h, count_per_side=2, inset=2):
    """Wear: a few small light chips along the border, none in the middle."""
    r = rng(seed)
    d = Image.new("L", (w, h), 0)
    dr = ImageDraw.Draw(d)
    for side in range(4):
        for _ in range(r.integers(0, count_per_side + 1)):
            length = int(r.integers(3, 10))
            if side in (0, 1):
                x = int(r.integers(12, max(13, w - 12 - length)))
                y = inset if side == 0 else h - inset - 1
                dr.line((x, y, x + length, y), fill=255, width=1)
            else:
                y = int(r.integers(12, max(13, h - 12 - length)))
                x = inset if side == 2 else w - inset - 1
                dr.line((x, y, x, y + length), fill=255, width=1)
    paint(px, np.asarray(d, np.float32) / 255 * mask, CHIP, 0.7)


def rivets(px, w, h, inset=9, r=2.5):
    for cx, cy in ((inset, inset), (w - inset - 1, inset), (inset, h - inset - 1), (w - inset - 1, h - inset - 1)):
        d = Image.new("L", (w * 4, h * 4), 0)
        ImageDraw.Draw(d).ellipse(((cx - r) * 4, (cy - r) * 4, (cx + r) * 4, (cy + r) * 4), fill=255)
        disc = np.asarray(d.resize((w, h), Image.LANCZOS), np.float32) / 255
        paint(px, disc, RIVET, 1.0)
        d2 = Image.new("L", (w * 4, h * 4), 0)
        ImageDraw.Draw(d2).ellipse(((cx - r + 0.6) * 4, (cy - r + 0.2) * 4, (cx + r - 1.2) * 4, (cy - 0.2) * 4), fill=255)
        paint(px, np.asarray(d2.resize((w, h), Image.LANCZOS), np.float32) / 255, RIVET_LIGHT, 0.8)
        d3 = Image.new("L", (w * 4, h * 4), 0)
        ImageDraw.Draw(d3).ellipse(((cx - r + 0.8) * 4, (cy + 0.6) * 4, (cx + r - 0.4) * 4, (cy + r + 0.6) * 4), fill=255)
        paint(px, np.asarray(d3.resize((w, h), Image.LANCZOS), np.float32) / 255, BEVEL_SHADE, 0.5)


def save(px, mask, name):
    px = px.copy()
    px[..., 3] *= mask
    os.makedirs(OUT, exist_ok=True)
    Image.fromarray(np.clip(px, 0, 255).astype(np.uint8), "RGBA").save(os.path.join(OUT, name + ".png"), optimize=True)


def framed(w, h, top, foot, seed, radius, border=EDGE_DARK, grain=0.04, brushed=0.03, wear=True, studs=False,
           light=BEVEL_LIGHT, shade=BEVEL_SHADE, alpha=1.0, border_width=2):
    px = plate(w, h, top, foot, seed, grain, brushed, alpha)
    mask = rounded_mask(w, h, radius)
    bevel(px, mask, light, shade)
    if wear:
        chips(px, mask, seed + 3, w, h)
    if studs:
        rivets(px, w, h)
    paint(px, ring(mask, border_width), border, 1.0)
    return px, mask


def panel():
    px, mask = framed(128, 128, BODY_TOP, BODY_FOOT, 11, 6, wear=False, studs=True)
    save(px, mask, "panel")
    px, mask = framed(128, 128, BODY_TOP, BODY_FOOT, 12, 6, wear=False, studs=False)
    save(px, mask, "panel_plain")   # small panels and pop-up lists: no rivets


def title_bar():
    w, h = 128, 36
    px = plate(w, h, (0x3C, 0x2C, 0x22), (0x33, 0x25, 0x1D), 21, 0.04, 0.03)
    mask = np.ones((h, w), np.float32)
    px[h - 2:, :, :3] = RUST
    px[h - 3, :, :3] = px[h - 3, :, :3] * 0.6
    px[0, :, :3] = np.array(BEVEL_LIGHT, np.float32) * 0.9
    save(px, mask, "title_bar")


def buttons():
    shapes = {
        "button": ((0x44, 0x35, 0x2C), (0x38, 0x2B, 0x23), (0x6A, 0x54, 0x44), (0x1A, 0x13, 0x10)),
        "button_hover": ((0x52, 0x40, 0x34), (0x44, 0x35, 0x2C), (0x7A, 0x64, 0x52), OCHRE),
        "button_pressed": ((0x2A, 0x20, 0x1A), (0x32, 0x26, 0x1F), (0x14, 0x0E, 0x0B), (0x1A, 0x13, 0x10)),
        "button_disabled": ((0x30, 0x27, 0x21), (0x2D, 0x24, 0x1E), (0x30, 0x27, 0x21), (0x1E, 0x17, 0x13)),
        "primary": ((0xAE, 0x42, 0x2A), (0x8E, 0x33, 0x20), (0xD0, 0x64, 0x44), (0x5A, 0x1E, 0x12)),
        "primary_hover": ((0xC2, 0x4C, 0x30), (0xA2, 0x3C, 0x26), (0xE0, 0x76, 0x52), OCHRE),
        "primary_pressed": ((0x7A, 0x2C, 0x1B), (0x86, 0x30, 0x1E), (0x4A, 0x18, 0x0E), (0x5A, 0x1E, 0x12)),
        "primary_disabled": ((0x4A, 0x30, 0x28), (0x44, 0x2C, 0x25), (0x4A, 0x30, 0x28), (0x2A, 0x1A, 0x14)),
        "danger_hover": ((0x82, 0x30, 0x1E), (0x70, 0x28, 0x18), (0xA0, 0x48, 0x34), (0xF0, 0x7A, 0x55)),
    }
    for n, (name, (top, foot, light, border)) in enumerate(shapes.items()):
        pressed = name.endswith("pressed")
        px, mask = framed(48, 48, top, foot, 31 + n, 4, border=border, grain=0.035, brushed=0.02, wear=not name.endswith("disabled"),
                          light=(light if not pressed else BEVEL_SHADE), shade=(BEVEL_SHADE if not pressed else light), border_width=1)
        save(px, mask, name)


def tabs():
    for n, (name, top, foot, bar) in enumerate([("tab_on", BODY_TOP, BODY_TOP, OCHRE), ("tab_off", (0x2A, 0x21, 0x1C), (0x24, 0x1C, 0x18), None),
                                                ("tab_hover", (0x3A, 0x2D, 0x25), (0x30, 0x25, 0x1F), (0x8A, 0x6A, 0x44))]):
        w, h = 48, 40
        px = plate(w, h, top, foot, 41 + n, 0.035, 0.02)
        m = Image.new("L", (w * 4, (h + 8) * 4), 0)
        ImageDraw.Draw(m).rounded_rectangle((0, 0, w * 4 - 1, (h + 8) * 4 - 1), 16, fill=255)
        mask = np.asarray(m.resize((w, h + 8), Image.LANCZOS), np.float32)[:h] / 255
        if bar:
            px[0:3, :, :3] = bar
        bevel(px, mask, BEVEL_LIGHT, BEVEL_SHADE, 0.4)
        save(px, mask, name)


def field():
    px, mask = framed(32, 32, (0x16, 0x11, 0x10), (0x1A, 0x14, 0x12), 51, 3, border=(0x4A, 0x3A, 0x2E), grain=0.03, brushed=0.0,
                      wear=False, light=BEVEL_SHADE, shade=(0x3A, 0x2E, 0x26), border_width=1)
    save(px, mask, "field")
    px, mask = framed(32, 32, (0x16, 0x11, 0x10), (0x1A, 0x14, 0x12), 52, 3, border=OCHRE, grain=0.03, brushed=0.0,
                      wear=False, light=BEVEL_SHADE, shade=(0x3A, 0x2E, 0x26), border_width=1)
    save(px, mask, "field_focus")


def paper():
    w, h = 64, 64
    px = plate(w, h, (0xE8, 0xDB, 0xC0), (0xDF, 0xD0, 0xB2), 61, 0.05, 0.0)
    mask = rounded_mask(w, h, 3)
    yy, xx = np.mgrid[0:h, 0:w]
    edge = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy)).astype(np.float32)
    px[..., :3] *= (1 - 0.08 * np.clip(1 - edge / 6, 0, 1))[..., None]
    paint(px, ring(mask, 1), (0x8A, 0x74, 0x58), 1.0)
    save(px, mask, "paper")


def slider():
    w, h = 32, 8
    px = plate(w, h, (0x14, 0x0F, 0x0E), (0x18, 0x12, 0x10), 71, 0.03, 0.0)
    mask = rounded_mask(w, h, 3)
    px[h - 1, :, :3] = BEVEL_LIGHT
    save(px, mask, "slider_track")
    px = plate(w, h, (0xD6, 0x96, 0x44), (0xB8, 0x7C, 0x32), 72, 0.04, 0.0)
    px[0, :, :3] = (0xEA, 0xB8, 0x6A)
    save(px, mask, "slider_fill")
    for name, col in (("grabber", (0x8A, 0x81, 0x78)), ("grabber_hover", (0xB0, 0xA6, 0x9A)), ("grabber_pressed", (0x6E, 0x66, 0x5E))):
        gw, gh = 16, 22
        gx = plate(gw, gh, tuple(min(255, c + 18) for c in col), tuple(max(0, c - 18) for c in col), 73, 0.05, 0.02)
        gm = rounded_mask(gw, gh, 3)
        bevel(gx, gm, (0xD8, 0xD0, 0xC4), (0x3A, 0x32, 0x2C), 0.6)
        paint(gx, ring(gm, 1), (0x2A, 0x21, 0x1C), 1.0)
        gx[gh // 2 - 4:gh // 2 + 5, gw // 2 - 1:gw // 2 + 1, :3] = (0x2A, 0x21, 0x1C)   # the groove down the middle
        save(gx, gm, name)


def ticks():
    s = 20
    for name, on in (("tick_off", False), ("tick_on", True)):
        px, mask = framed(s, s, (0x16, 0x11, 0x10), (0x1A, 0x14, 0x12), 81, 3, border=(0xC8, 0xA0, 0x70), grain=0.02,
                          brushed=0.0, wear=False, light=BEVEL_SHADE, shade=(0x3A, 0x2E, 0x26), border_width=2)
        if on:
            inner = np.zeros((s, s), np.float32)
            inner[3:s - 3, 3:s - 3] = rounded_mask(s - 6, s - 6, 2)
            paint(px, inner, (0xC9, 0x8A, 0x3A), 1.0)
            d = Image.new("L", (s * 4, s * 4), 0)
            ImageDraw.Draw(d).line(((5.5 * 4, 10 * 4), (8.5 * 4, 13.5 * 4), (14.5 * 4, 6 * 4)), fill=255, width=10, joint="curve")
            paint(px, np.asarray(d.resize((s, s), Image.LANCZOS), np.float32) / 255, (0x2A, 0x21, 0x1C), 1.0)
        save(px, mask, name)


def chevron():
    s = 16
    d = Image.new("L", (s * 4, s * 4), 0)
    ImageDraw.Draw(d).line(((3 * 4, 6 * 4), (8 * 4, 11 * 4), (13 * 4, 6 * 4)), fill=255, width=9, joint="curve")
    a = np.asarray(d.resize((s, s), Image.LANCZOS), np.float32)
    px = np.zeros((s, s, 4), np.float32)
    px[..., :3] = OCHRE
    px[..., 3] = a
    Image.fromarray(px.astype(np.uint8), "RGBA").save(os.path.join(OUT, "chevron.png"), optimize=True)
    Image.fromarray(px.astype(np.uint8), "RGBA").rotate(90).save(os.path.join(OUT, "chevron_right.png"), optimize=True)


def grip():
    """The corner a panel is resized by: three short ridges."""
    s = 18
    d = Image.new("L", (s * 4, s * 4), 0)
    dr = ImageDraw.Draw(d)
    for k in (5, 10, 15):
        dr.line(((s * 4 - 4, (s - k) * 4), ((s - k) * 4, s * 4 - 4)), fill=255, width=5)
    a = np.asarray(d.resize((s, s), Image.LANCZOS), np.float32)
    px = np.zeros((s, s, 4), np.float32)
    px[..., :3] = (0xB5, 0xA3, 0x8C)
    px[..., 3] = a * 0.8
    Image.fromarray(px.astype(np.uint8), "RGBA").save(os.path.join(OUT, "grip.png"), optimize=True)


if __name__ == "__main__":
    panel()
    title_bar()
    buttons()
    tabs()
    field()
    paper()
    slider()
    ticks()
    chevron()
    grip()
    print("written to", os.path.normpath(OUT))
