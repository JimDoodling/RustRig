"""Turn a photographed motion sequence (e.g. Muybridge's public-domain walking plates, an animated GIF of light figures on
a dark ground) into a gray clay pose sheet on magenta, as a pose guide for an image model to dress a character over.

  python -I pose_from_photos.py <frames.gif> <out.png> [cols=6] [thresh=110]

Each frame: the figure is the biggest bright shape; its shading is blurred and posterised into three flat grays (so it
reads as a smooth mannequin, not a photo), cropped, and set into a grid cell at one shared scale, feet on the cell's
ground line, facing as photographed.
"""
import sys
import numpy as np
from PIL import Image, ImageFilter
from collections import deque

src, out = sys.argv[1], sys.argv[2]
cols = int(sys.argv[3]) if len(sys.argv) > 3 else 6
th = int(sys.argv[4]) if len(sys.argv) > 4 else 110
im = Image.open(src)
figs = []
for i in range(im.n_frames):
    im.seek(i)
    g = np.asarray(im.convert("L").filter(ImageFilter.GaussianBlur(1.2))).astype(np.float32)
    H, W = g.shape
    mask = g > th
    mask[int(H * .955):, :] = False                    # the walkway plank and frame numbers
    # biggest connected bright shape nearest the middle
    lab = np.zeros(mask.shape, np.int32); best = None; n = 0
    for y in range(0, H, 2):
        for x in range(0, W, 2):
            if mask[y, x] and lab[y, x] == 0:
                n += 1; q = deque([(y, x)]); lab[y, x] = n; pts = []
                while q:
                    cy, cx = q.popleft(); pts.append((cy, cx))
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        ny, nx = cy + dy, cx + dx
                        if 0 <= ny < H and 0 <= nx < W and mask[ny, nx] and lab[ny, nx] == 0:
                            lab[ny, nx] = n; q.append((ny, nx))
                if len(pts) > 2000:
                    xs = np.array([p[1] for p in pts])
                    score = len(pts) - abs(xs.mean() - W / 2) * 20
                    if best is None or score > best[0]:
                        best = (score, n)
    m = lab == best[1]
    mi = Image.fromarray((m * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3))
    m = np.asarray(mi) > 0
    # clay: smooth the shading hard, then three flat grays
    sm = np.asarray(Image.fromarray(g.astype(np.uint8)).filter(ImageFilter.GaussianBlur(4))).astype(np.float32)
    v = sm[m]; lo, hi = np.percentile(v, 15), np.percentile(v, 85)
    t = np.clip((sm - lo) / max(1.0, hi - lo), 0, 1)
    tone = np.where(t < .33, 95, np.where(t < .7, 150, 200)).astype(np.uint8)
    ys, xs = np.nonzero(m)
    bb = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
    rgba = np.zeros((H, W, 4), np.uint8); rgba[..., 0] = rgba[..., 1] = rgba[..., 2] = tone; rgba[..., 3] = m * 255
    figs.append(Image.fromarray(rgba, "RGBA").crop(bb))
rows = (len(figs) + cols - 1) // cols
SW, SH = 2520, 1080
cw, ch = SW / cols, SH / rows
hmax = max(f.height for f in figs); wmax = max(f.width for f in figs)
s = min(ch * .86 / hmax, cw * .96 / wmax)
sheet = Image.new("RGB", (SW, SH), (255, 0, 255))
for i, f in enumerate(figs):
    r, c = divmod(i, cols)
    f2 = f.resize((max(1, int(f.width * s)), max(1, int(f.height * s))), Image.LANCZOS)
    x = int(cw * (c + .5) - f2.width / 2); y = int(ch * (r + 1) - ch * .05 - f2.height)
    sheet.paste(f2, (x, y), f2)
sheet.save(out)
print("saved", out, len(figs), "frames, scale", round(s, 3))
