"""Cut a grid sheet of animation frames on magenta into frames that line up, plus a preview GIF.

  python -I cycle_cut.py <sheet.png> <out_dir> <name> <cols> <rows> [fps=10] [flip=0]

Every cell is keyed (soft edge by distance from magenta, magenta spill pulled out of the edge colour), then all frames
are cropped to ONE shared box relative to their cells, so the body's bob and the feet's ground line carry over exactly.
Saved as <name>_0.png ... and <name>_preview.gif (on a dusk gray). flip=1 mirrors them (to face right).
"""
import os
import sys
import numpy as np
from PIL import Image, ImageFilter

src, out_dir, name = sys.argv[1], sys.argv[2], sys.argv[3]
cols, rows = int(sys.argv[4]), int(sys.argv[5])
fps = float(sys.argv[6]) if len(sys.argv) > 6 else 10
flip = len(sys.argv) > 7 and sys.argv[7] == "1"
A = np.asarray(Image.open(src).convert("RGB")).astype(np.float32)
H, W, _ = A.shape
cw, ch = W / cols, H / rows
cells = []
for r in range(rows):
    for c in range(cols):
        cells.append(A[int(r * ch):int(r * ch) + int(ch), int(c * cw):int(c * cw) + int(cw)])
frames = []
box = None
# the background colour: the median of the sheet's border (image models drift off pure magenta)
edge = np.concatenate([A[:4].reshape(-1, 3), A[-4:].reshape(-1, 3), A[:, :4].reshape(-1, 3), A[:, -4:].reshape(-1, 3)])
bgc = np.median(edge, axis=0)
for C in cells:
    # alpha from the distance to the background colour; edge colour un-mixed from it
    dist = np.sqrt(((C - bgc) ** 2).sum(-1))
    alpha = np.clip((dist - 30.0) / 40.0, 0.0, 1.0)
    rgb = np.where(alpha[..., None] > 0.05, (C - (1 - alpha[..., None]) * bgc) / np.maximum(alpha[..., None], 0.05), C)
    rgb = np.clip(rgb, 0, 255)
    alpha[alpha < 0.08] = 0.0
    a8 = (alpha * 255).astype(np.uint8)
    # choke the edge a pixel (the outermost ring carries the background's tint), then soften it again
    a8 = np.asarray(Image.fromarray(a8).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.6)))
    ys, xs = np.nonzero(a8 > 30)
    b = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
    box = b if box is None else (min(box[0], b[0]), min(box[1], b[1]), max(box[2], b[2]), max(box[3], b[3]))
    frames.append(np.dstack([rgb.astype(np.uint8), a8]))
os.makedirs(out_dir, exist_ok=True)
imgs = []
for i, f in enumerate(frames):
    im = Image.fromarray(f, "RGBA").crop((box[0] - 4, box[1] - 4, box[2] + 4, box[3] + 4))
    if flip:
        im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    im.save(os.path.join(out_dir, "%s_%d.png" % (name, i)))
    imgs.append(im)
prev = []
for im in imgs:
    bg = Image.new("RGBA", im.size, (58, 56, 64, 255))
    bg.alpha_composite(im)
    prev.append(bg.convert("RGB").resize((im.width // 2, im.height // 2), Image.Resampling.LANCZOS))
prev[0].save(os.path.join(out_dir, name + "_preview.gif"), save_all=True, append_images=prev[1:], duration=int(1000 / fps), loop=0)
print(len(imgs), "frames", imgs[0].size)
