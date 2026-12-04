"""Splice pieces of a painting together without visible joins: the backdrop healing tools for any art job.

Whenever art is assembled from pieces (a nine-slice frame from a painted panel, a sheet stitched from crops, a
strip chained from panels), each join goes through the same two passes as the backdrop wraps:

1. Min-cut and Laplacian blend (backdrop_wrap.py): the two pieces overlap. A minimum-error path through the overlap
   picks where one hands over to the other, following gaps and flat paint instead of cutting through a rivet or a
   streak. The two sides are merged along it with a Laplacian pyramid, with matching context on both sides, so broad
   tone differences fade out and fine detail stays sharp.
2. Frequency-separation heal: within `width` px of each join, a wide low-pass that runs across the join replaces the
   local low frequency (tone and colour), and the high-frequency grain stays as painted. This takes out any colour
   step the blend left. Strong painted lines (a bevel, a seam, an outline) are masked out of the heal and kept crisp.
3. Put the joins in flat paint: choose the slice lines so a deliberate feature lies whole inside one piece (for a
   nine-slice, the margin takes in the whole frame, inner bevel and all), never across a join.

Usage:
  python -I splice_heal.py nine <src.png> <out.png> --box L,T,R,B --margin M --edge-x X0,X1 --edge-y Y0,Y1
        [--overlap 16] [--center-dim 0.62] [--scale 0.5]
      A nine-slice frame from a keyed panel painting. `box` is the panel's outer edge, `margin` the frame
      thickness (source px). The edges come from a rivet-free stretch (edge-x along the top and bottom, edge-y down
      the sides), so they can stretch in game. The centre is the panel's recess, resized and darkened by
      `center-dim` for text. Every join is spliced and healed. The output's margin is margin*scale (printed).
  python -I splice_heal.py heal <in.png> <out.png> [--x 65,235] [--y 65,175] [--width 8] [--radius 14]
      Pass 2 only, on art that was already spliced at those columns and rows.
"""
import sys
import numpy as np
import cv2
from PIL import Image, ImageEnhance

sys.path.insert(0, __import__('os').path.dirname(__file__))
import backdrop_wrap as bw   # noqa: E402  (cost_map, min_cut, pyr_blend, premul, unpremul)


def to_f(im):
    return bw.premul(np.asarray(im.convert('RGBA'), np.float32) / 255.0)


def to_im(a):
    return Image.fromarray((bw.unpremul(a) * 255.0 + 0.5).astype(np.uint8), 'RGBA')


def splice_h(S, T, O, levels=3):
    """S then T, side by side, overlapping by O px: the cut runs through the overlap, blended with context"""
    A = S[:, S.shape[1] - O:]
    B = T[:, :O]
    pad = max(0, min(24, S.shape[1] - O, T.shape[1] - O))
    left = S[:, S.shape[1] - O - pad:S.shape[1] - O]
    right = T[:, O:O + pad]
    Ae = np.concatenate([left, A, right], 1)
    Be = np.concatenate([left, B, right], 1)
    path, _ = bw.min_cut(bw.cost_map(A, B), margin=max(2, O // 8))
    xs = np.arange(Ae.shape[1])[None, :]
    mask = cv2.GaussianBlur((xs < (path[:, None] + pad)).astype(np.float32), (0, 0), 1.5)
    band = bw.pyr_blend(Ae, Be, mask, levels)
    return np.concatenate([S[:, :S.shape[1] - O - pad], band, T[:, O + pad:]], 1)


def splice_v(S, T, O, levels=3):
    """S above T, overlapping by O px"""
    tr = lambda a: np.ascontiguousarray(a.transpose(1, 0, 2))
    return tr(splice_h(tr(S), tr(T), O, levels))


def _protect(a, axis):
    """1 where the paint is flat, 0 on a deliberate line that a blur across the join would smear: a bevel, a seam,
    an outline. axis 1 guards lines running down (hit by a sideways blur), axis 0 lines running across"""
    lum = a[..., :3].mean(-1).astype(np.float32)
    g = np.abs(cv2.Sobel(lum, cv2.CV_32F, 1 if axis == 1 else 0, 0 if axis == 1 else 1, ksize=3))
    g = cv2.dilate(g, np.ones((5, 5), np.uint8))          # a margin round each line, so its glow isn't pulled off it
    return 1.0 - np.clip((g - 0.04) / 0.10, 0.0, 1.0)


def heal(a, xs=(), ys=(), width=8.0, radius=14.0):
    """frequency-separation heal at the given join columns and rows (premultiplied float RGBA). Deliberate features
    (strong lines: bevels, seams, outlines) are kept: the heal only evens out tone in flat paint"""
    out = a.copy()
    h, w = a.shape[:2]
    if xs:
        keep = _protect(a, 1)[..., None]
        lo_wide = cv2.blur(a, (int(radius) * 2 + 1, 1))
        lo_loc = cv2.blur(a, (5, 1))
        for x0 in xs:
            wgt = np.clip(1.0 - np.abs(np.arange(w) - x0) / width, 0.0, 1.0)[None, :, None]
            out = out + wgt * keep * (lo_wide - lo_loc)
    if ys:
        keep = _protect(out, 0)[..., None]
        lo_wide = cv2.blur(out, (1, int(radius) * 2 + 1))
        lo_loc = cv2.blur(out, (1, 5))
        for y0 in ys:
            wgt = np.clip(1.0 - np.abs(np.arange(h) - y0) / width, 0.0, 1.0)[:, None, None]
            out = out + wgt * keep * (lo_wide - lo_loc)
    out[..., 3] = np.clip(out[..., 3], 0, 1)
    out[..., :3] = np.clip(out[..., :3], 0, out[..., 3:4])
    return out


def nine(src, box, m, ex, ey, ov=16, dim=0.62):
    im = Image.open(src).convert('RGBA')
    L, T, R, B = box
    ew, eh = ex[1] - ex[0], ey[1] - ey[0]
    crop = lambda x0, y0, x1, y1: to_f(im.crop((x0, y0, x1, y1)))
    # the centre: the recess, resized to the edges' length, darkened, with an ov border of its own for the overlaps
    c = im.crop((L + m - ov, T + m - ov, R - m + ov, B - m + ov)).resize((ew + 2 * ov, eh + 2 * ov), Image.Resampling.LANCZOS)
    c = to_f(ImageEnhance.Brightness(c).enhance(dim))
    rows = []
    for (y0, y1, cy) in [(T, T + m + ov, None), (ey[0] - ov, ey[1] + ov, 'mid'), (B - m - ov, B, None)]:
        left = crop(L, y0, L + m + ov, y1)
        right = crop(R - m - ov, y0, R, y1)
        mid = c if cy == 'mid' else crop(ex[0] - ov, y0, ex[1] + ov, y1)
        row = splice_h(splice_h(left, mid, 2 * ov), right, 2 * ov)
        rows.append(row)
    a = splice_v(splice_v(rows[0], rows[1], 2 * ov), rows[2], 2 * ov)
    # where the joins ended up (the min cuts sit inside each overlap, about its middle)
    js_x = [m, m + ew]
    js_y = [m, m + eh]
    return heal(a, js_x, js_y), js_x, js_y


def main():
    a = sys.argv[1:]
    opt = {}
    pos = []
    i = 0
    while i < len(a):
        if a[i].startswith('--'):
            opt[a[i][2:]] = a[i + 1]
            i += 2
        else:
            pos.append(a[i])
            i += 1
    ints = lambda k: [int(v) for v in opt[k].split(',')] if k in opt else []
    if pos[0] == 'nine':
        out, jx, jy = nine(pos[1], ints('box'), int(opt['margin']), ints('edge-x'), ints('edge-y'),
                           int(opt.get('overlap', 16)), float(opt.get('center-dim', 0.62)))
        img = to_im(out)
        s = float(opt.get('scale', 1.0))
        if s != 1.0:
            img = img.resize((round(img.width * s), round(img.height * s)), Image.Resampling.LANCZOS)
        img.save(pos[2])
        print('nine-slice %s: %dx%d, margin %d px, joins healed at x %s y %s' % (pos[2], img.width, img.height, round(int(opt['margin']) * s), [round(v * s) for v in jx], [round(v * s) for v in jy]))
    elif pos[0] == 'heal':
        out = heal(to_f(Image.open(pos[1])), ints('x'), ints('y'), float(opt.get('width', 8)), float(opt.get('radius', 14)))
        to_im(out).save(pos[2])
        print('healed', pos[2])
    else:
        print(__doc__)


if __name__ == '__main__':
    main()
