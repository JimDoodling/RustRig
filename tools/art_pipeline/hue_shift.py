"""Shift a cut backdrop layer's hue and saturation (keeps alpha). Used on far layers that the magenta key tinted mauve.

  python -I hue_shift.py <in.png> <out.png> [hue_steps=-39] [sat=0.7]

hue_steps is in Pillow's HSV units (256 per turn): -39 takes magenta (~300 deg) to blue-violet (~245 deg).
"""
import sys
import numpy as np
from PIL import Image

src, dst = sys.argv[1], sys.argv[2]
dh = float(sys.argv[3]) if len(sys.argv) > 3 else -39.0
sat = float(sys.argv[4]) if len(sys.argv) > 4 else 0.7
a = np.asarray(Image.open(src).convert("RGBA"))
hsv = np.asarray(Image.fromarray(a[..., :3], "RGB").convert("HSV")).astype(np.float32)
hsv[..., 0] = (hsv[..., 0] + dh) % 256
hsv[..., 1] *= sat
rgb = np.asarray(Image.fromarray(hsv.clip(0, 255).astype(np.uint8), "HSV").convert("RGB"))
Image.fromarray(np.dstack([rgb, a[..., 3]]), "RGBA").save(dst)
print("hue", src, "->", dst)
