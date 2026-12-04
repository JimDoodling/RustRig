"""Split a keyed asset sheet (transparent background, from backdrop_cut.py --keep) into one PNG per element.

  python -I sheet_split.py <keyed.png> <out_dir> <prefix> [merge_px=14] [min_area=3000] [--columns]

--columns: split at the emptiest columns between elements instead (for things standing in a row whose roots or
leaves touch): the sheet is cut where a column's solid pixels drop to a local minimum

Pieces closer than merge_px are one element (a tree's stray leaves, a vine's tip); pieces smaller than min_area
pixels are dropped. Elements are numbered left to right: <prefix>_0.png, <prefix>_1.png ...
"""
import os
import sys
from collections import deque
import numpy as np
from PIL import Image, ImageFilter

COLS = "--columns" in sys.argv
sys.argv = [a for a in sys.argv if a != "--columns"]
src, out_dir, prefix = sys.argv[1], sys.argv[2], sys.argv[3]
merge = int(sys.argv[4]) if len(sys.argv) > 4 else 14
min_area = int(sys.argv[5]) if len(sys.argv) > 5 else 3000
img = Image.open(src).convert("RGBA")
A = np.asarray(img)
solid = A[..., 3] > 30
grown = np.asarray(Image.fromarray((solid * 255).astype(np.uint8), "L").filter(ImageFilter.MaxFilter(merge * 2 + 1))) > 0
H, W = solid.shape
if COLS:
    # cut lines: columns whose solid count is a deep local minimum (the gaps between elements)
    prof = solid.sum(axis=0).astype(np.float32)
    sm = np.convolve(prof, np.ones(15) / 15.0, mode="same")
    cuts = [0]
    x = 20
    while x < W - 20:
        win = sm[max(0, x - 60):x + 61]
        if sm[x] == win.min() and sm[x] < 0.35 * sm.max() and x - cuts[-1] > 120:
            cuts.append(x)
            x += 60
        x += 1
    cuts.append(W)
    os.makedirs(out_dir, exist_ok=True)
    k = 0
    for a, b in zip(cuts[:-1], cuts[1:]):
        m = np.zeros((H, W), bool)
        m[:, a:b] = solid[:, a:b]
        if m.sum() < min_area:
            continue
        ys, xs = np.nonzero(m)
        B = A.copy()
        B[..., 3] = np.where(m, A[..., 3], 0)
        piece = Image.fromarray(B, "RGBA").crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))
        path = os.path.join(out_dir, "%s_%d.png" % (prefix, k))
        piece.save(path)
        print(path, piece.size, "cols", a, b)
        k += 1
    sys.exit(0)
lab = np.zeros((H, W), np.int32)
n = 0
pieces = []
for y in range(H):
    for x in range(W):
        if grown[y, x] and lab[y, x] == 0:
            n += 1
            q = deque([(y, x)])
            lab[y, x] = n
            while q:
                cy, cx = q.popleft()
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < H and 0 <= nx < W and grown[ny, nx] and lab[ny, nx] == 0:
                        lab[ny, nx] = n
                        q.append((ny, nx))
for k in range(1, n + 1):
    m = (lab == k) & solid
    area = int(m.sum())
    if area < min_area:
        continue
    ys, xs = np.nonzero(m)
    pieces.append((xs.min(), k, m, (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1), area))
pieces.sort(key=lambda p: p[0])
os.makedirs(out_dir, exist_ok=True)
for i, (_, k, m, bb, area) in enumerate(pieces):
    B = A.copy()
    B[..., 3] = np.where(m, A[..., 3], 0)
    piece = Image.fromarray(B, "RGBA").crop(bb)
    path = os.path.join(out_dir, "%s_%d.png" % (prefix, i))
    piece.save(path)
    print(path, piece.size, "area", area)
