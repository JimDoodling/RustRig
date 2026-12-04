"""Cut a Turbo parts sheet on white into separate parts: body panels, doors, shells.

  python -I panel_cut.py <sheet.png> <out_dir> <prefix> [min_area=2500]

The background is the near-white region connected to the sheet's border (a flood fill), so white paint and glass
inside a part survive. Parts are the connected pieces left (pieces within 6 px are one part), numbered in reading
order (rows top to bottom by their centre, then left to right). Each is cropped to its shape, its outermost pale
ring trimmed, and given a 2 px dark outline. A labelled contact sheet <prefix>_labels.png shows the numbers.
"""
import os
import sys
from collections import deque
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

src, out_dir, prefix = sys.argv[1], sys.argv[2], sys.argv[3]
min_area = int(sys.argv[4]) if len(sys.argv) > 4 else 2500
merge = int(sys.argv[5]) if len(sys.argv) > 5 else 13
img = Image.open(src).convert("RGB")
A = np.asarray(img).astype(np.int16)
H, W, _ = A.shape
pale = (A.min(2) > 222) & ((A.max(2) - A.min(2)) < 22)
bg = np.zeros((H, W), bool)
q = deque()
for x in range(W):
    for y in (0, H - 1):
        if pale[y, x] and not bg[y, x]:
            bg[y, x] = True; q.append((y, x))
for y in range(H):
    for x in (0, W - 1):
        if pale[y, x] and not bg[y, x]:
            bg[y, x] = True; q.append((y, x))
while q:
    y, x = q.popleft()
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        ny, nx = y + dy, x + dx
        if 0 <= ny < H and 0 <= nx < W and pale[ny, nx] and not bg[ny, nx]:
            bg[ny, nx] = True; q.append((ny, nx))
solid = ~bg
# drop the soft pale halo a pixel or two wide around each part
solid = np.asarray(Image.fromarray((solid * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(3))) > 0
grown = np.asarray(Image.fromarray((solid * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(merge))) > 0
lab = np.zeros((H, W), np.int32)
parts = []
n = 0
for y in range(0, H, 2):
    for x in range(0, W, 2):
        if grown[y, x] and lab[y, x] == 0:
            n += 1
            q = deque([(y, x)]); lab[y, x] = n; ys = []; xs = []
            while q:
                cy, cx = q.popleft(); ys.append(cy); xs.append(cx)
                for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < H and 0 <= nx < W and grown[ny, nx] and lab[ny, nx] == 0:
                        lab[ny, nx] = n; q.append((ny, nx))
            m = (lab == n) & solid
            if m.sum() < min_area:
                continue
            yy, xx = np.nonzero(m)
            parts.append({"m": m, "bb": (xx.min(), yy.min(), xx.max() + 1, yy.max() + 1)})
if not parts:
    sys.exit("no parts")
rh = np.median([p["bb"][3] - p["bb"][1] for p in parts])
parts.sort(key=lambda p: (round(((p["bb"][1] + p["bb"][3]) / 2) / (rh * 0.9)), p["bb"][0]))
os.makedirs(out_dir, exist_ok=True)
lbl = img.copy(); d = ImageDraw.Draw(lbl)
for i, p in enumerate(parts):
    x0, y0, x1, y1 = p["bb"]
    rgba = np.dstack([np.asarray(img), (p["m"] * 255).astype(np.uint8)])[y0:y1, x0:x1]
    im = Image.fromarray(rgba.astype(np.uint8), "RGBA")
    # a 2 px dark outline just inside the edge
    a = np.asarray(im)[..., 3] > 128
    inner = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).filter(ImageFilter.MinFilter(5))) > 0
    ring = a & ~inner
    arr = np.asarray(im).copy()
    arr[ring] = [34, 26, 22, 255]
    Image.fromarray(arr, "RGBA").save(os.path.join(out_dir, "%s_%d.png" % (prefix, i)))
    d.rectangle(p["bb"], outline=(255, 0, 0), width=2)
    d.text((x0 + 4, y0 + 4), str(i), fill=(255, 0, 0))
lbl.save(os.path.join(out_dir, prefix + "_labels.png"))
print(len(parts), "parts")
