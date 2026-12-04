"""Shared art helpers for the export scripts."""
from PIL import Image


def glaze(im):
    """fill window openings (pure white patches enclosed by the panel: the sheet's background showing through) with
    dark glass, a little lighter at the top; off-white paint has texture and stays"""
    import numpy as np
    from collections import deque
    A = np.asarray(im).astype(np.int16).copy()
    white = (A[..., :3].min(2) > 238) & (A[..., 3] > 0)
    H, W = white.shape
    seen = np.zeros((H, W), bool)
    for y0 in range(H):
        for x0 in range(W):
            if white[y0, x0] and not seen[y0, x0]:
                q = deque([(y0, x0)]); seen[y0, x0] = True; pts = []
                while q:
                    y, x = q.popleft(); pts.append((y, x))
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        ny, nx = y + dy, x + dx
                        if 0 <= ny < H and 0 <= nx < W and white[ny, nx] and not seen[ny, nx]:
                            seen[ny, nx] = True; q.append((ny, nx))
                if len(pts) < 120:
                    continue
                ys = np.array([p[0] for p in pts]); xs = np.array([p[1] for p in pts])
                t = (ys - ys.min()) / max(1, ys.max() - ys.min())
                A[ys, xs, 0] = (62 - 26 * t).astype(np.int16)
                A[ys, xs, 1] = (74 - 28 * t).astype(np.int16)
                A[ys, xs, 2] = (84 - 28 * t).astype(np.int16)
                A[ys, xs, 3] = 150   # see-through: the driver shows behind a window
    return Image.fromarray(A.astype("uint8"), "RGBA")


def bleed(im, rounds=10):
    """give every transparent pixel the colour of the nearest opaque one (its alpha stays 0), so resizing, filtering
    and mipmaps never blend the old background (white, magenta) into the edges as a pale fringe"""
    import numpy as np
    A = np.asarray(im.convert("RGBA")).astype(np.float32)
    rgb = A[..., :3].copy()
    known = A[..., 3] > 8
    for _ in range(rounds):
        if known.all():
            break
        acc = np.zeros_like(rgb)
        cnt = np.zeros(known.shape, np.float32)
        for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            k = np.roll(np.roll(known, dy, 0), dx, 1)
            c = np.roll(np.roll(rgb, dy, 0), dx, 1)
            acc += c * k[..., None]
            cnt += k
        grow = (~known) & (cnt > 0)
        rgb[grow] = acc[grow] / cnt[grow][:, None]
        known = known | grow
    rgb[~known] = rgb[known].mean(0) if known.any() else 0
    out = np.dstack([rgb, A[..., 3]]).clip(0, 255).astype("uint8")
    return Image.fromarray(out, "RGBA")


def resize_clean(im, size):
    """resize with premultiplied alpha (no background colour creeps into the edge), then bleed the edge colours"""
    return bleed(bleed(im).convert("RGBa").resize(size, Image.Resampling.LANCZOS).convert("RGBA"))


def windows(im):
    """split a panel's windows off: (the panel with its window holes see-through, the glass on its own or None).
    Windows are the pure white patches the panel encloses (the sheet's background showing through); the glass is
    painted dark, lighter at the top, fully opaque, for the game to draw rolled up (clear), tinted or rolled down"""
    import numpy as np
    g = glaze(im)
    A = np.asarray(im.convert("RGBA")).copy()
    G = np.asarray(g).copy()
    win = (G[..., 3] == 150) & (A[..., 3] > 0)
    # painted glass too: pale blue-grey patches (brighter than any blue or teal paint), big enough to be a window
    from collections import deque
    R, Gc, B = A[..., 0].astype(int), A[..., 1].astype(int), A[..., 2].astype(int)
    pale = (A[..., :3].min(2) > 140) & (B > R + 8) & (B >= Gc - 12) & (A[..., 3] > 0)
    H, W = pale.shape
    seen = np.zeros((H, W), bool)
    for y0 in range(H):
        for x0 in range(W):
            if pale[y0, x0] and not seen[y0, x0]:
                q = deque([(y0, x0)]); seen[y0, x0] = True; pts = []
                while q:
                    y, x = q.popleft(); pts.append((y, x))
                    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        ny, nx = y + dy, x + dx
                        if 0 <= ny < H and 0 <= nx < W and pale[ny, nx] and not seen[ny, nx]:
                            seen[ny, nx] = True; q.append((ny, nx))
                if len(pts) >= 250:
                    ys = np.array([p[0] for p in pts]); xs = np.array([p[1] for p in pts])
                    win[ys, xs] = True
                    t = (ys - ys.min()) / max(1, ys.max() - ys.min())
                    G[ys, xs, 0] = (62 - 26 * t).astype(np.uint8)
                    G[ys, xs, 1] = (74 - 28 * t).astype(np.uint8)
                    G[ys, xs, 2] = (84 - 28 * t).astype(np.uint8)
    # the glare streaks painted on the glass are glass too: light pixels a window closes around
    from PIL import ImageFilter
    wm = Image.fromarray((win * 255).astype(np.uint8))
    closed = np.asarray(wm.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.MinFilter(9))) > 0
    glare = closed & ~win & (A[..., :3].min(2) > 105) & (A[..., 3] > 0)
    if glare.any():
        ys, xs = np.nonzero(glare)
        win[ys, xs] = True
        G[ys, xs, 0], G[ys, xs, 1], G[ys, xs, 2] = 52, 62, 72
    if win.sum() < 120:
        return im, None
    A[win, 3] = 0
    G[~win, 3] = 0
    G[win, 3] = 255
    return Image.fromarray(A, "RGBA"), Image.fromarray(G, "RGBA")
