"""Split a keyed character sheet (from backdrop_cut.py --keep) into figures, and group the figures into characters by
their clothing colours, so each character gets its own numbered frames.

  python -I people_split.py <keyed.png> <out_dir> <prefix> <characters> [min_area=2500]

Figures are found as connected shapes. Each figure's colour signature is a coarse hue/value histogram of its opaque
pixels. A small k-means groups the figures into <characters> groups. Frames are saved per group in reading order
(rows top to bottom, left to right) as <prefix><group letter>_<n>.png, each cropped to the figure.
"""
import os
import sys
from collections import deque
import numpy as np
from PIL import Image, ImageFilter

src, out_dir, prefix, K = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
min_area = int(sys.argv[5]) if len(sys.argv) > 5 else 2500
img = Image.open(src).convert("RGBA")
A = np.asarray(img)
solid = A[..., 3] > 40
grown = np.asarray(Image.fromarray((solid * 255).astype(np.uint8), "L").filter(ImageFilter.MaxFilter(5))) > 0
H, W = solid.shape
lab = np.zeros((H, W), np.int32)
figs = []
n = 0
for y in range(H):
    for x in range(W):
        if grown[y, x] and lab[y, x] == 0:
            n += 1
            q = deque([(y, x)])
            lab[y, x] = n
            pts = []
            while q:
                cy, cx = q.popleft()
                pts.append((cy, cx))
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < H and 0 <= nx < W and grown[ny, nx] and lab[ny, nx] == 0:
                        lab[ny, nx] = n
                        q.append((ny, nx))
            ys = np.array([p[0] for p in pts]); xs = np.array([p[1] for p in pts])
            m = np.zeros((H, W), bool); m[ys, xs] = True; m &= solid
            if m.sum() < min_area:
                continue
            rgb = A[..., :3][m].astype(np.float32) / 255.0
            hsv = np.asarray(Image.fromarray(A[..., :3], "RGB").convert("HSV"))[m].astype(np.float32) / 255.0
            # signature: a 12-hue x 3-value histogram of colourful pixels, plus the mean colour
            sat = hsv[:, 1] > 0.18
            hh = np.floor(hsv[sat, 0] * 12).clip(0, 11).astype(int)
            vv = np.floor(hsv[sat, 2] * 3).clip(0, 2).astype(int)
            hist = np.zeros(36); np.add.at(hist, hh * 3 + vv, 1)
            hist /= max(1.0, hist.sum())
            sig = np.concatenate([hist * 3.0, rgb.mean(axis=0)])
            figs.append({"m": m, "bb": (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1), "sig": sig})
if not figs:
    sys.exit("no figures")
X = np.stack([f["sig"] for f in figs])
# k-means, seeded from the most different figures
rng = np.random.default_rng(1)
cent = [X[0]]
for _ in range(1, K):
    d = np.min([((X - c) ** 2).sum(1) for c in cent], axis=0)
    cent.append(X[int(d.argmax())])
cent = np.stack(cent)
for _ in range(30):
    lbl = np.argmin(((X[:, None, :] - cent[None]) ** 2).sum(2), axis=1)
    for k in range(K):
        if (lbl == k).any():
            cent[k] = X[lbl == k].mean(0)
os.makedirs(out_dir, exist_ok=True)
row_h = np.median([f["bb"][3] - f["bb"][1] for f in figs])
for k in range(K):
    group = [f for f, l in zip(figs, lbl) if l == k]
    group.sort(key=lambda f: (round(f["bb"][3] / row_h), f["bb"][0]))
    for i, f in enumerate(group):
        B = A.copy(); B[..., 3] = np.where(f["m"], A[..., 3], 0)
        Image.fromarray(B, "RGBA").crop(f["bb"]).save(os.path.join(out_dir, "%s%s_%d.png" % (prefix, ("abcdefghijklmnopqrstuvwxyz"[k] if k < 26 else "z%d" % k), i)))
    print("character", ("abcdefghijklmnopqrstuvwxyz"[k] if k < 26 else "z%d" % k), len(group), "frames")
