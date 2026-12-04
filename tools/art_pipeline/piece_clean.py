"""Clean a cut sprite piece in place: keep only its main connected shape (drops slivers of a neighbour left by a
column cut) and feather straight cuts at the image's left and right edges so nothing ends in a hard vertical line.

  python -I piece_clean.py [--no-feather] <piece.png> [...]

--no-feather: keep the left and right edges as they are (pieces split by shape, not by column cuts)
"""
import sys
from collections import deque
import numpy as np
from PIL import Image, ImageFilter

FEATHER = 14
NO_FEATHER = "--no-feather" in sys.argv
for path in [a for a in sys.argv[1:] if a != "--no-feather"]:
    im = Image.open(path).convert("RGBA")
    A = np.asarray(im).copy()
    solid = A[..., 3] > 30
    grown = np.asarray(Image.fromarray((solid * 255).astype(np.uint8), "L").filter(ImageFilter.MaxFilter(7))) > 0
    H, W = solid.shape
    lab = np.zeros((H, W), np.int32)
    n = 0
    sizes = {}
    for y in range(H):
        for x in range(W):
            if grown[y, x] and lab[y, x] == 0:
                n += 1
                q = deque([(y, x)])
                lab[y, x] = n
                cnt = 0
                while q:
                    cy, cx = q.popleft()
                    cnt += 1
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        ny, nx = cy + dy, cx + dx
                        if 0 <= ny < H and 0 <= nx < W and grown[ny, nx] and lab[ny, nx] == 0:
                            lab[ny, nx] = n
                            q.append((ny, nx))
                sizes[n] = cnt
    if not sizes:
        continue
    main = max(sizes, key=sizes.get)
    alpha = np.where(lab == main, A[..., 3], 0).astype(np.float32)
    # feather the side edges (where a column cut ran through leaves)
    xs = np.arange(W, dtype=np.float32)
    ramp = np.clip(xs / FEATHER, 0, 1) * np.clip((W - 1 - xs) / FEATHER, 0, 1)
    if not NO_FEATHER:
        alpha *= ramp[None, :] ** 0.8
    A[..., 3] = alpha.clip(0, 255).astype(np.uint8)
    out = Image.fromarray(A, "RGBA")
    out = out.crop(out.getbbox())
    out.save(path)
    print("cleaned", path, out.size)
