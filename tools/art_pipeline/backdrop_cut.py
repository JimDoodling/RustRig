"""Cut a backdrop layer painted on a flat key colour (magenta) into a tiling transparent strip for IRONROAD.

  python -I backdrop_cut.py <in.png> <out.png> [key_hex] [--keep] [--edge]

--keep: key and clean only (no crop, no tiling): for asset sheets that sheet_split.py cuts into pieces
--edge: on a white (light) key, only remove the background that reaches the picture's edge, so white windows and light
  highlights inside a shape stay (for cabs and bodies; enclosed gaps stay white too, so not for parts sheets).
  Without it every patch near the key colour goes. A magenta key always cuts everywhere.

1. key: alpha from the colour distance to the key (sampled from the image's corners), with a soft ramp
2. pockets: any leftover enclosed patch close to the key colour (gaps between leaves, under arches, that the painter
   tinted instead of leaving clean) is cut too
3. despill: edge pixels lose the key colour's tint, so no magenta halo rims the foliage
4. crop to the alpha bounding box, and blend the last 60 px into the first 60 px so the strip tiles
"""
import sys
import numpy as np
from PIL import Image

KEEP = "--keep" in sys.argv
EDGE = "--edge" in sys.argv
sys.argv = [a for a in sys.argv if a not in ("--keep", "--edge")]
src, dst = sys.argv[1], sys.argv[2]
im = np.asarray(Image.open(src).convert("RGB")).astype(np.float32)
H, W, _ = im.shape
if len(sys.argv) > 3:
    k = sys.argv[3].lstrip("#")
    key = np.array([int(k[0:2], 16), int(k[2:4], 16), int(k[4:6], 16)], np.float32)
else:
    corners = np.concatenate([im[:12, :12].reshape(-1, 3), im[:12, -12:].reshape(-1, 3)])
    key = np.median(corners, axis=0)

# 1. distance to the key, in a space that weights the key's own hue (magenta: high R and B, low G)
d = np.sqrt(((im - key) ** 2).sum(axis=2))
LO, HI = 34.0, 64.0                        # fully keyed below LO, fully kept above HI (the key paint is flat)
alpha = np.clip((d - LO) / (HI - LO), 0.0, 1.0)

# 1b. a light key: only the background joined to the picture's edge goes (highlights and windows inside stay)
if key.min() > 200 and EDGE:
    from scipy import ndimage
    lab, _n = ndimage.label(alpha < 1.0)
    edge_ids = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    edge_ids = edge_ids[edge_ids > 0]
    alpha = np.where((lab > 0) & ~np.isin(lab, edge_ids), 1.0, alpha)

# 2. pockets: magenta-ish pixels (R and B well above G) that survived get cut harder
mag = (np.minimum(im[..., 0], im[..., 2]) - im[..., 1])
pocket = (mag > 70) & (alpha < 0.9) & (d < 80)
alpha[pocket] = 0.0

# 3. choke and feather: shrink the cutout 2 px (the outermost pixels carry the key's colour) and soften the edge
from PIL import ImageFilter
a8 = Image.fromarray((alpha * 255).astype(np.uint8), "L")
a8 = a8.filter(ImageFilter.MinFilter(5))              # erode 2 px
a8 = a8.filter(ImageFilter.GaussianBlur(1.2))         # feather
alpha = np.asarray(a8).astype(np.float32) / 255.0
# 4. despill: within a few pixels of the edge, any magenta tint (R and B above G) is pulled back to neutral
core8 = a8.filter(ImageFilter.MinFilter(9))                       # well inside the shape: clean paint
near_edge = np.asarray(core8).astype(np.float32) / 255.0 < 0.99
# the edge takes its colour from the clean paint just inside it (bled outward), not from the keyed fringe
core = (np.asarray(core8).astype(np.float32) / 255.0 >= 0.99).astype(np.float32)
def blur(ch, r):
    # three box passes each way (close to a Gaussian), in float so faint weights keep their precision
    r = max(1, int(r))
    out = ch.astype(np.float64)
    for axis in (0, 1):
        for _ in range(3):
            c = np.cumsum(np.pad(out, [(r + 1, r) if a == axis else (0, 0) for a in (0, 1)], mode="edge"), axis=axis)
            hi = np.take(c, range(2 * r + 1, c.shape[axis]), axis=axis)
            lo = np.take(c, range(0, c.shape[axis] - 2 * r - 1), axis=axis)
            out = (hi - lo) / (2 * r + 1)
    return out.astype(np.float32)
wsum = blur(core, 5.0) + 1e-4
out = im.copy()
for c in range(3):
    fill = blur(im[..., c] * core, 5.0) / wsum
    out[..., c] = np.where(near_edge & (wsum > 0.02), fill, im[..., c])
out = np.clip(out, 0, 255)

rgba = np.dstack([out, alpha * 255.0]).astype(np.uint8)
img = Image.fromarray(rgba, "RGBA")
if KEEP:
    img.save(dst)
    print("keyed", src, "->", dst)
    sys.exit(0)
bb = img.split()[3].point(lambda v: 255 if v > 8 else 0).getbbox()
if bb:
    img = img.crop((0, bb[1], W, H))
a = np.asarray(img).astype(np.float32)
N = 60
o = a.copy()
w = a.shape[1]
for i in range(N):
    t = (i + 1) / (N + 1)
    o[:, w - N + i] = a[:, w - N + i] * (1 - t) + a[:, i] * t
Image.fromarray(o.clip(0, 255).astype(np.uint8), "RGBA").save(dst)
print("cut", src, "->", dst, Image.open(dst).size, "key", key.astype(int).tolist())
