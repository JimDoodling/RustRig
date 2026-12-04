"""Make a backdrop strip wrap with no visible seam.

    python -I backdrop_wrap.py <in.png> <out.png> [--trim-left N] [--panels b.png c.png ...] [--debug dbg.png]

How (the standard texture-quilting recipe, Efros & Freeman 2001, plus Burt & Adelson multi-band blending):
1. The strip's end is laid over its own start across an overlap band. Several overlap widths are tried and the one
   whose two layers agree best (silhouette first, then colour and edges) wins: the wrap period is chosen where the
   picture repeats itself most naturally.
2. A minimum-error boundary cut runs top to bottom through that band (dynamic programming): the join follows the
   places where both copies already look alike - through open sky, along a gap, down a shadow - instead of a
   straight vertical line.
3. The two sides are merged along that cut with a Laplacian pyramid: broad tone and haze differences fade over a
   wide distance while fine detail (rock texture, grass blades) switches sharply at the cut, so there is neither a
   hard step nor a ghosted double image.
Extra panels (--panels) are chained the same way first (A -> B -> C), giving a longer loop that repeats less.
The output's first and last columns continue into each other, so tiling it needs nothing more.
"""
import sys
import numpy as np
from PIL import Image
import cv2


def load(p, trim_left=0):
    a = np.asarray(Image.open(p).convert("RGBA")).astype(np.float32) / 255.0
    if trim_left:
        a = a[:, trim_left:]
    return a


MAG_SAT = 110
FILL_HOLES = 0


def demagenta(a):
    """repaint leftover key-colour spill (saturated magenta the cut missed) from the paint around it"""
    rgb = (np.clip(a[..., :3], 0, 1) * 255).astype(np.uint8)
    hsv = cv2.cvtColor(rgb, cv2.COLOR_RGB2HSV_FULL).astype(np.float32)
    hue = hsv[..., 0] * 360.0 / 255.0
    m = (hue > 280) & (hue < 328) & (hsv[..., 1] > MAG_SAT) & (hsv[..., 2] > 100) & (a[..., 3] > 0.05)
    m = cv2.dilate(m.astype(np.uint8), np.ones((5, 5), np.uint8))
    n = int(m.sum())
    if FILL_HOLES:
        # see-through pockets inside the land smaller than FILL_HOLES px (key holes in painted snow and haze, not
        # the arches and gaps meant to show through) are filled from the paint around them
        hole = (a[..., 3] < 0.5).astype(np.uint8)
        k, lab, st, _ = cv2.connectedComponentsWithStats(hole, connectivity=4)
        for i in range(1, k):
            x, y, w, h, area = st[i]
            if area <= FILL_HOLES and y > 0:
                m[lab == i] = 1
        n = int(m.sum())
    if n == 0:
        return a, 0
    fixed = cv2.inpaint(rgb, m, 6, cv2.INPAINT_TELEA).astype(np.float32) / 255.0
    o = a.copy()
    o[..., :3] = np.where(m[..., None] > 0, fixed, a[..., :3])
    if FILL_HOLES:
        o[..., 3] = np.where(m > 0, 1.0, a[..., 3])
    return o, n


def solid_foot(a):
    """every column is solid from its lowest painted pixel down to the bottom edge (a layer stands on its foot: a
    ragged lower edge would show sky between it and the layer in front)"""
    al = a[..., 3]
    h, w = al.shape
    solid = al > 0.6
    out = a.copy()
    rows = np.arange(h)[:, None]
    has = solid.any(0)
    low = np.where(has, h - 1 - np.argmax(solid[::-1], 0), h)   # lowest solid row per column
    # columns with nothing solid near the bottom take their neighbours' lowest row
    if has.any():
        idx = np.arange(w)
        low = np.interp(idx, idx[has], low[has]).astype(int)
    # below the foot the ground carries on: the gap is filled from the strip's own full-height columns (their
    # ground, row for row), walked through in order so the texture runs on naturally; no smeared streaks
    below = rows > low[None, :]
    full = np.where(low >= h - 2)[0]
    if len(full) >= 8:
        gap = np.where(low < h - 2)[0]
        src_x = np.zeros(w, int)
        src_x[gap] = full[np.arange(len(gap)) % len(full)]
        src = a[:, src_x]
        out[..., :3] = np.where(below[..., None] & (low < h - 2)[None, :, None], src[..., :3], out[..., :3])
    else:
        src_y = np.clip(low[None, :] - 1 - np.maximum(rows - low[None, :], 0) % 10, 0, h - 1)
        out[..., :3] = np.where(below[..., None], a[src_y, np.arange(w)[None, :], :3], out[..., :3])
    out[..., 3] = np.where(below, 1.0, out[..., 3])
    return out


def premul(a):
    o = a.copy()
    o[..., :3] *= a[..., 3:4]
    return o


def unpremul(a):
    o = a.copy()
    al = np.clip(a[..., 3:4], 1e-4, 1.0)
    o[..., :3] = np.where(a[..., 3:4] > 1e-4, a[..., :3] / al, 0.0)
    return np.clip(o, 0, 1)


def pad_to(a, h):
    """bottom-align to height h (backdrop layers stand on their foot)"""
    if a.shape[0] == h:
        return a
    o = np.zeros((h, a.shape[1], 4), np.float32)
    o[h - a.shape[0]:] = a
    return o


def cost_map(A, B):
    """per-pixel disagreement of two premultiplied RGBA patches (same shape)"""
    d = np.abs(A - B)
    c = d[..., :3].sum(-1) + 3.0 * d[..., 3]
    ga = cv2.Sobel(A[..., 3], cv2.CV_32F, 1, 0) - cv2.Sobel(B[..., 3], cv2.CV_32F, 1, 0)
    lum_a = A[..., :3].mean(-1)
    lum_b = B[..., :3].mean(-1)
    gl = cv2.Sobel(lum_a, cv2.CV_32F, 1, 0) - cv2.Sobel(lum_b, cv2.CV_32F, 1, 0)
    c = c + 0.5 * np.abs(ga) + 0.5 * np.abs(gl)
    return cv2.GaussianBlur(c, (0, 0), 1.5)


def min_cut(C, margin):
    """vertical min-cost path through C (h x w), kept `margin` px off both sides; returns x per row"""
    h, w = C.shape
    big = 1e9
    E = C.copy()
    E[:, :margin] = big
    E[:, w - margin:] = big
    back = np.zeros((h, w), np.int32)
    for y in range(1, h):
        prev = E[y - 1]
        cand = np.stack([np.r_[big, big, prev[:-2]], np.r_[big, prev[:-1]], prev,
                         np.r_[prev[1:], big], np.r_[prev[2:], big, big]])
        k = cand.argmin(0)
        E[y] += cand[k, np.arange(w)]
        back[y] = np.arange(w) + (k - 2)
    path = np.zeros(h, np.int32)
    path[-1] = int(E[-1].argmin())
    for y in range(h - 1, 0, -1):
        path[y - 1] = back[y, path[y]]
    total = E[-1, path[-1]] / h
    return path, total


def pyr_blend(A, B, mask, levels=6):
    """Laplacian-pyramid blend: mask 1 -> A, 0 -> B (all float32, premultiplied RGBA)"""
    ga, gb, gm = [A], [B], [mask]
    for _ in range(levels):
        ga.append(cv2.pyrDown(ga[-1]))
        gb.append(cv2.pyrDown(gb[-1]))
        gm.append(cv2.pyrDown(gm[-1]))
    out = None
    for i in range(levels, -1, -1):
        if i == levels:
            la, lb = ga[i], gb[i]
        else:
            size = (ga[i].shape[1], ga[i].shape[0])
            la = ga[i] - cv2.pyrUp(ga[i + 1], dstsize=size)
            lb = gb[i] - cv2.pyrUp(gb[i + 1], dstsize=size)
        m = gm[i][..., None]
        lvl = la * m + lb * (1 - m)
        out = lvl if out is None else cv2.pyrUp(out, dstsize=(lvl.shape[1], lvl.shape[0])) + lvl
    return out


def join_band(A, B, feather=2.0):
    """A's columns hand over to B's along a min cut; returns the merged band and the cut cost"""
    C = cost_map(A, B)
    path, total = min_cut(C, margin=max(4, A.shape[1] // 10))
    h, w = C.shape
    xs = np.arange(w)[None, :]
    mask = (xs < path[:, None]).astype(np.float32)      # left of the cut = A
    mask = cv2.GaussianBlur(mask, (0, 0), feather)
    # pyramid levels limited by the band width so low frequencies blend across the whole band
    levels = int(max(2, min(6, np.log2(max(8, w)) - 2)))
    return pyr_blend(A, B, mask, levels), total, path


def best_overlap(S, lo, hi, step=8):
    """try overlap widths; the cheapest seam wins"""
    best = None
    W = S.shape[1]
    for O in range(lo, hi + 1, step):
        P = W - O
        A = S[:, P:P + O]      # the end, which carries on past the period
        B = S[:, 0:O]          # the start, which the end must hand over to
        C = cost_map(A, B)
        _, tot = min_cut(C, margin=max(4, O // 10))
        if best is None or tot < best[1]:
            best = (O, tot)
    return best


def blend_ctx(left, A, B, right, pad):
    """merge band A -> B with context: `left` is what precedes A (pad cols), `right` what follows B (pad cols).
    Both layers are given the same context outside the band, so the pyramid's coarse levels flow smoothly into the
    untouched picture on either side (blending the band alone leaves a faint box at its edges)"""
    Ae = np.concatenate([left, A, right], 1)
    Be = np.concatenate([left, B, right], 1)
    C = cost_map(A, B)
    path, total = min_cut(C, margin=max(4, A.shape[1] // 10))
    h, w = Ae.shape[:2]
    xs = np.arange(w)[None, :]
    mask = (xs < (path[:, None] + pad)).astype(np.float32)
    mask = cv2.GaussianBlur(mask, (0, 0), 2.0)
    return pyr_blend(Ae, Be, mask, LEVELS), total, path


def chain(S, T, lo, hi, step=8):
    """append strip T after S, overlapping by the best width; returns the joined strip"""
    best = None
    for O in range(lo, hi + 1, step):
        A = S[:, S.shape[1] - O:]
        B = T[:, :O]
        _, tot = min_cut(cost_map(A, B), margin=max(4, O // 10))
        if best is None or tot < best[1]:
            best = (O, tot)
    O = best[0]
    pad = min(PAD, S.shape[1] - O, T.shape[1] - O)
    ext, _, _ = blend_ctx(S[:, S.shape[1] - O - pad:S.shape[1] - O], S[:, S.shape[1] - O:], T[:, :O], T[:, O:O + pad], pad)
    return np.concatenate([S[:, :S.shape[1] - O - pad], ext, T[:, O + pad:]], 1), best[1]


PAD = 96
# pyramid levels in a join: the blend reaches about 2**LEVELS px either side of the cut. Few levels keep two
# different objects from averaging into a see-through ghost; more hide a colour step better (--levels N)
LEVELS = 3


def wrap(S, lo_f=0.10, hi_f=0.30):
    W = S.shape[1]
    lo, hi = max(48, int(W * lo_f)), max(64, min(320, int(W * hi_f)))
    O, tot = best_overlap(S, lo, hi)
    P = W - O
    pad = PAD
    # the band continues from S[P-1] (wrapping) into S[O]; its context: S[P-pad:P] before, S[O:O+pad] after
    ext, tot, path = blend_ctx(S[:, P - pad:P], S[:, P:P + O], S[:, 0:O], S[:, O:O + pad], pad)
    pre, band, post = ext[:, :pad], ext[:, pad:pad + O], ext[:, pad + O:]
    out = np.concatenate([band, post, S[:, O + pad:P - pad], pre], 1)   # width P, wraps seamlessly
    return out, O, tot, path


def main():
    global FILL_HOLES, MAG_SAT, LEVELS
    args = sys.argv[1:]
    src, dst = args[0], args[1]
    trim = 0
    crop_bottom = 0
    open_foot = False     # see-through layers (gaps between trunks reach the bottom): leave the foot as painted
    panels = []
    dbg = None
    i = 2
    while i < len(args):
        if args[i] == "--trim-left":
            trim = int(args[i + 1]); i += 2
        elif args[i] == "--open-foot":
            open_foot = True; i += 1
        elif args[i] == "--crop-bottom":
            crop_bottom = int(args[i + 1]); i += 2
        elif args[i] == "--fill-holes":
            FILL_HOLES = int(args[i + 1]); i += 2
        elif args[i] == "--magenta-sat":
            MAG_SAT = int(args[i + 1]); i += 2
        elif args[i] == "--levels":
            LEVELS = int(args[i + 1]); i += 2
        elif args[i] == "--debug":
            dbg = args[i + 1]; i += 2
        elif args[i] == "--panels":
            i += 1
            while i < len(args) and not args[i].startswith("--"):
                panels.append(args[i]); i += 1
        else:
            i += 1
    S = load(src, trim)
    if crop_bottom:
        S = S[:-crop_bottom]
    # empty rows under the painting are kept out of the work and put back at the end (the game places the layer by
    # its full frame, so they keep its place on screen)
    filled = np.where(S[..., 3].max(1) > 0.3)[0]
    empty_bottom = S.shape[0] - 1 - int(filled[-1]) if len(filled) else 0
    if empty_bottom > 0:
        S = S[:S.shape[0] - empty_bottom]
    S, nm = demagenta(S)
    for p in panels:
        T = load(p, 0)
        if crop_bottom:
            T = T[:T.shape[0] - crop_bottom]     # the panels are scaled to the strip's height: same rows off
        T, nm2 = demagenta(T)
        nm += nm2
        h = max(S.shape[0], T.shape[0])
        S, T = pad_to(S, h), pad_to(T, h)
        S = premul(S); T = premul(T)
        W = min(S.shape[1], T.shape[1])
        S, c = chain(S, T, max(48, int(W * 0.10)), min(320, int(W * 0.30)))
        S = unpremul(S)
        print("  chained %s cost %.3f" % (p, c))
    if not open_foot:
        S = solid_foot(S)
    pm = premul(S)
    out, O, tot, path = wrap(pm)
    res = unpremul(np.clip(out, 0, 1))
    res[..., 3] = np.clip(out[..., 3], 0, 1)
    if empty_bottom > 0:
        res = np.concatenate([res, np.zeros((empty_bottom, res.shape[1], 4), np.float32)], 0)
    img = (res * 255 + 0.5).astype(np.uint8)
    # drop empty rows at the top (crop to the alpha box vertically)
    rows = np.where(img[..., 3].max(1) > 8)[0]
    if len(rows):
        img = img[max(0, rows[0] - 2):]
    Image.fromarray(img, "RGBA").save(dst)
    print("%s: %dx%d -> period %d (overlap %d, seam cost %.3f, magenta px fixed %d)" % (src, S.shape[1], S.shape[0], img.shape[1], O, tot, nm))
    if dbg:
        # two copies side by side over a sky colour, the join marked at the top
        w = img.shape[1]
        two = np.concatenate([img, img], 1).astype(np.float32) / 255
        bg = np.ones_like(two[..., :3]) * np.array([0.47, 0.6, 0.75])
        comp = two[..., :3] * two[..., 3:4] + bg * (1 - two[..., 3:4])
        comp = (comp * 255).astype(np.uint8)
        comp[:6, w - 1:w + 1] = [255, 0, 0]
        Image.fromarray(comp[:, w // 2: w + w // 2]).save(dbg)


if __name__ == "__main__":
    main()
