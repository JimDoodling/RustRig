# Turn the renders into painted pieces in the walker's style: face right, round joint ends, painted bands of
# light, paper grain, dark lines where the clothes change, and the thick dark brown outline.
import sys, os, json, math, random
import numpy as np
from scipy.ndimage import gaussian_filter, zoom
from PIL import Image, ImageFilter
src, dst, final_pxm = sys.argv[1], sys.argv[2], float(sys.argv[3])
os.makedirs(dst, exist_ok=True)
info = json.load(open(os.path.join(src, 'parts.json')))
k = final_pxm / info['px_per_m']
OUTLINE = np.array([0x2e, 0x20, 0x15], float)
EDGE_PX = max(2, round(0.007 * final_pxm))   # a thin line round each piece; the game draws the thick one round the whole body     # the walker's outline is about 2.6 cm
LINE_PX = max(1, round(0.012 * final_pxm))
PALETTE = ['5c4330','543d2b','8f7f5a','463224','c08a6c','b08060','3a2a1e','2a1c14','4a3320','9c3a22','8a8580','a0582c','33241a','5d6268','a46a4c','b08a3c','7a5634','9aa0a4']
LIMBS = {'upper_arm', 'forearm', 'thigh', 'shin'}
rng = np.random.default_rng(7)
def grain(h, w):
    g = np.zeros((h, w))
    for s0, a in ((3, 0.5), (9, 0.35), (25, 0.25)):
        s = max(2, round(s0 * final_pxm / 213.33))
        n = rng.standard_normal((h // s + 2, w // s + 2))
        g += a * zoom(n, (s, s), order=3)[:h, :w]
    return g / 1.1
def dilate(mask, r):
    im = Image.fromarray((mask * 255).astype(np.uint8))
    return np.array(im.filter(ImageFilter.MaxFilter(2 * r + 1))) / 255.0
def capsule(h, w, a, b, ra, rb):
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    ab = b - a; L = max(np.hypot(*ab), 1e-6); u = ab / L
    t = ((xx - a[0]) * u[0] + (yy - a[1]) * u[1]) / L
    tc = np.clip(t, 0, 1)
    px = a[0] + tc * ab[0]; py = a[1] + tc * ab[1]
    r = ra + (rb - ra) * tc
    d = np.hypot(xx - px, yy - py)
    return np.clip(r - d + 0.5, 0, 1)
def width_at(alpha, a, b, t):
    ab = b - a; L = np.hypot(*ab); u = ab / L; n = np.array([-u[1], u[0]])
    c = a + ab * t; hits = []
    for s in np.arange(-L, L, 0.5):
        p = c + n * s
        x, y = int(round(p[0])), int(round(p[1]))
        if 0 <= y < alpha.shape[0] and 0 <= x < alpha.shape[1] and alpha[y, x] > 0.5: hits.append(s)
    return (max(hits) - min(hits)) / 2 if hits else 0
out = {'px_per_m': final_pxm, 'source': info['source'], 'lengths': info['lengths'], 'parts': {}}
for name, p in info['parts'].items():
    sh = Image.open(os.path.join(src, name + '.png')).convert('RGBA').transpose(Image.FLIP_LEFT_RIGHT)
    fl = Image.open(os.path.join(src, name + '_flat.png')).convert('RGBA').transpose(Image.FLIP_LEFT_RIGHT)
    W0, H0 = sh.size
    a = np.array([W0 - p['from'][0], p['from'][1]]); b = np.array([W0 - p['to'][0], p['to'][1]])
    pad = EDGE_PX + 2
    W = int(W0 * k) + 2 * pad; H = int(H0 * k) + 2 * pad
    def fit(im, how):
        c = Image.new('RGBA', (W, H)); c.paste(im.resize((int(W0 * k), int(H0 * k)), how), (pad, pad)); return c
    sh = np.array(fit(sh, Image.LANCZOS), float) / 255; fl = np.array(fit(fl, Image.NEAREST), float) / 255
    a = a * k + pad; b = b * k + pad
    alpha = sh[..., 3]
    alpha = np.clip((gaussian_filter(alpha, 0.6 if name == 'head' else 1.0) - 0.5) * 3.0 + 0.5, 0, 1)   # smooth the edge before the outline
    if name in LIMBS:
        ra = width_at(alpha, a, b, 0.18); rb = width_at(alpha, a, b, 0.82)
        if name in ('forearm', 'shin'):   # the hand and the boot go past the joint: round only the top
            yy, xx = np.mgrid[0:H, 0:W].astype(float); ab = b - a
            past = (((xx - a[0]) * ab[0] + (yy - a[1]) * ab[1]) / (ab @ ab) > 0.45).astype(float)
            cap = np.maximum(capsule(H, W, a, b, ra, ra), past)
        else:
            cap = capsule(H, W, a, b, ra, rb)
        alpha = np.minimum(alpha, cap)
    if name == 'torso':   # the seat of the trousers: no further back than a hand's width behind the hip joint
        yy, xx = np.mgrid[0:H, 0:W].astype(float)
        back = b[0] - 0.11 * final_pxm + np.clip((yy - b[1]) / final_pxm, 0, None) * 0.4 * final_pxm
        below = np.clip((yy - (b[1] - 0.16 * final_pxm)) / 4.0, 0, 1)
        alpha = alpha * (1 - below * (1 - np.clip((xx - back) / 2.0, 0, 1)))
    rgb = sh[..., :3]
    # light as bands of paint: how bright each pixel is against its own cloth, stepped
    lum = lambda c: c[..., 0] * 0.3 + c[..., 1] * 0.59 + c[..., 2] * 0.11
    pal = np.array([[int(h[i:i+2], 16) for i in (0, 2, 4)] for h in PALETTE], float) / 255
    if name in ('pick', 'shovel'):
        pal = np.array([[0x7a, 0x56, 0x34], [0x9a, 0xa0, 0xa4]], float) / 255
    key = np.argmin(((fl[..., None, :3] - pal[None, None]) ** 2).sum(-1), axis=-1)
    base = pal[key]
    light = np.clip(lum(rgb) / np.maximum(lum(base), 0.03), 0, 2.0)
    light = gaussian_filter(light, 1.2 * final_pxm / 213)
    steps = np.array([0.6, 0.84, 1.04])
    q = steps[np.argmin(np.abs(light[..., None] - steps), axis=-1)]
    keep = 0.95   # the face keeps more of its modelling
    shade = keep * q + (1 - keep) * np.clip(light, 0.5, 1.15)
    g = grain(H, W)
    col = base * shade[..., None] * (1 + 0.055 * g[..., None])
    # dark lines where the cloth changes (sleeve to hand, jacket to belt, trousers to boot)
    pal = np.array([[int(h[i:i+2], 16) for i in (0, 2, 4)] for h in PALETTE], float) / 255
    key = np.argmin(((fl[..., None, :3] - pal[None, None]) ** 2).sum(-1), axis=-1)
    base = pal[key]
    edge = np.zeros((H, W), bool)
    for dy, dx in ((0, 1), (1, 0)):
        diff = key != np.roll(np.roll(key, dy, 0), dx, 1)
        edge |= diff & (fl[..., 3] > 0.5) & (np.roll(np.roll(fl[..., 3], dy, 0), dx, 1) > 0.5)
    edge = dilate(edge.astype(float), LINE_PX // 2) if LINE_PX > 1 and name != 'head' else edge.astype(float)
    if name in ('pick', 'shovel'): edge[:] = 0
    col = col * (1 - edge[..., None] * 0.85) + OUTLINE / 255 * edge[..., None] * 0.85
    # the thick outline around the piece
    solid = (alpha > 0.5).astype(float)
    ring = dilate(solid, EDGE_PX)
    ring = gaussian_filter(ring, 0.35)
    rim = np.clip(ring - alpha, 0, 1)
    yy, xx = np.mgrid[0:H, 0:W].astype(float)
    if name in ('forearm', 'shin', 'thigh'):   # no line across the limb where it joins the piece above
        rim *= np.clip((np.hypot(xx - a[0], yy - a[1]) - ra * 1.05) / 3.0, 0, 1)
    if name in ('upper_arm', 'thigh'):         # nor round the end that covers the joint below
        rim *= np.clip((np.hypot(xx - b[0], yy - b[1]) - rb * 1.1) / 3.0, 0, 1)
    ink = OUTLINE / 255 * (1 + 0.08 * g[..., None])
    print(name, "shade", shade[alpha>0.5].mean(), "edge", edge[alpha>0.5].mean(), "base", base[alpha>0.5].mean(0), "rgb", rgb[alpha>0.5].mean(0))
    rgbo = col * alpha[..., None] + ink * rim[..., None]
    ao = np.clip(alpha + rim, 0, 1)
    rgbo = np.where(ao[..., None] > 0, rgbo / np.maximum(ao[..., None], 1e-6), 0)
    img = np.dstack([np.clip(rgbo, 0, 1), ao])
    Image.fromarray((img * 255).astype(np.uint8)).save(os.path.join(dst, name + '.png'))
    out['parts'][name] = {'from': [round(a[0], 1), round(a[1], 1)], 'to': [round(b[0], 1), round(b[1], 1)], 'size': [W, H]}
json.dump(out, open(os.path.join(dst, 'parts.json'), 'w'), indent=1)
print(json.dumps(out['parts']))
