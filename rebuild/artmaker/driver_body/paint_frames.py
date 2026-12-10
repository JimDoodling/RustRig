# Paint the whole-body frames from frames.py in the walker's style (as paint.py does the pieces): face right,
# bands of light, paper grain, dark lines where the clothes change, a thick dark brown outline. Each clip's
# frames are trimmed and packed into one sheet.
#   python3 paint_frames.py RENDERS OUT_ART_DIR OUT_JSON PX_PER_M
# OUT_ART_DIR/walker_<clip>.png and OUT_JSON: for each clip its fps and, per frame, the region of the sheet and
# where in it the ground under the hips is.
import sys, os, json
import numpy as np
from scipy.ndimage import gaussian_filter, zoom
from PIL import Image, ImageFilter
src, art, out_json, final_pxm = sys.argv[1], sys.argv[2], sys.argv[3], float(sys.argv[4])
FREE = '--free' in sys.argv
BARE = '--no-outline' in sys.argv   # pieces of a jointed body: the game draws one outline round the whole body   # a textured model (muse_frames.py): its own colours, not the walker's palette
info = json.load(open(os.path.join(src, 'frames.json')))
k = final_pxm / info['px_per_m']
OUTLINE = np.array([0x2e, 0x20, 0x15], float) / 255
OUTLINE_PX = max(2, round(0.022 * final_pxm))   # the thick line round the whole body (RagdollView.OUTLINE_M)
LINE_PX = max(1, round(0.011 * final_pxm))      # lines where the clothes change
COLS = ['5c4330', '543d2b', '8f7f5a', '463224', 'c08a6c', '3a2a1e', '2a1c14', '4a3320', '9c3a22', '8a8580', 'a0582c', 'b08060',
        '33241a', '5d6268', 'b08a3c']
FAR = 0.8
pal = np.array([[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in COLS], float) / 255
pal = np.vstack([pal, pal * FAR])   # frames.py paints the far arm and leg darker
rng = np.random.default_rng(7)
if FREE:   # lines where the colour changes between the texture's main colours, found once for every frame
    from scipy.cluster.vq import kmeans2
    names = sorted(f for f in os.listdir(src) if f.endswith('_flat.png'))[::max(1, len(os.listdir(src)) // 40)]
    samples = []
    for n in names:
        a = np.array(Image.open(os.path.join(src, n)).convert('RGBA'), float) / 255
        px = a[a[..., 3] > 0.9][:, :3]
        samples.append(px[rng.choice(len(px), min(4000, len(px)), replace=False)])
    pal, _ = kmeans2(np.vstack(samples), 7, seed=7, minit='++')
def grain(h, w):
    g = np.zeros((h, w))
    for s0, a in ((3, 0.5), (9, 0.35), (25, 0.25)):
        s = max(2, round(s0 * final_pxm / 213.33))
        n = rng.standard_normal((h // s + 2, w // s + 2))
        g += a * zoom(n, (s, s), order=3)[:h, :w]
    return g / 1.1
def dilate(mask, r):
    im = Image.fromarray((np.clip(mask, 0, 1) * 255).astype(np.uint8))
    return np.array(im.filter(ImageFilter.MaxFilter(2 * r + 1))) / 255.0
lum = lambda c: c[..., 0] * 0.3 + c[..., 1] * 0.59 + c[..., 2] * 0.11

def paint(name):
    sh = Image.open(os.path.join(src, name + '.png')).convert('RGBA').transpose(Image.FLIP_LEFT_RIGHT)
    fl = Image.open(os.path.join(src, name + '_flat.png')).convert('RGBA').transpose(Image.FLIP_LEFT_RIGHT)
    W0, H0 = sh.size; pad = OUTLINE_PX + 3
    W, H = int(W0 * k) + 2 * pad, int(H0 * k) + 2 * pad
    def fit(im, how):
        c = Image.new('RGBA', (W, H)); c.paste(im.resize((int(W0 * k), int(H0 * k)), how), (pad, pad)); return c
    sh = np.array(fit(sh, Image.LANCZOS), float) / 255; fl = np.array(fit(fl, Image.NEAREST), float) / 255
    alpha = np.clip((gaussian_filter(sh[..., 3], 0.8) - 0.5) * 3.0 + 0.5, 0, 1)
    rgb = sh[..., :3]
    key = np.argmin(((fl[..., None, :3] - pal[None, None]) ** 2).sum(-1), axis=-1)
    base = pal[key]
    if FREE:   # the texture's own colour, softened a little so the paint reads as areas, not photo detail
        base = np.dstack([gaussian_filter(fl[..., i], 1.0 * final_pxm / 213) for i in range(3)])
        a = gaussian_filter(fl[..., 3], 1.0 * final_pxm / 213)
        base = np.where(a[..., None] > 0.05, base / np.maximum(a[..., None], 0.05), 0)
        # the texture's red glow round the eyes and nose eased back toward the skin's own tan
        red = np.clip((base[..., 0] - np.maximum(base[..., 1], base[..., 2]) * 1.45) / 0.2, 0, 1)[..., None]
        tan = np.array([0.66, 0.47, 0.36]) * np.maximum(lum(base), 0.05)[..., None] / 0.5
        base = base * (1 - red * 0.8) + np.clip(tan, 0, 1) * red * 0.8
        unlit = (lum(fl[..., :3]) < 0.03) & (sh[..., 3] > 0.5)   # things that are not the model (a tool) keep their rendered colour
        base = np.where(unlit[..., None], np.clip(sh[..., :3] * 1.15, 0, 1), base)
    light = np.clip(lum(rgb) / np.maximum(lum(base), 0.03), 0, 2.0)
    light = gaussian_filter(light, 1.2 * final_pxm / 213)
    steps = np.array([0.6, 0.84, 1.04])
    q = steps[np.argmin(np.abs(light[..., None] - steps), axis=-1)]
    shade = 0.95 * q + 0.05 * np.clip(light, 0.5, 1.15)
    g = grain(H, W)
    col = base * shade[..., None] * (1 + 0.09 * g[..., None])
    if FREE:   # the render's own light, eased into soft bands, over the texture's colours
        soft = np.dstack([gaussian_filter(rgb[..., i], 0.8 * final_pxm / 213) for i in range(3)])
        light = np.clip(lum(soft) / np.maximum(lum(base), 0.03), 0, 2.0)
        bands = np.array([0.82, 0.96, 1.08]); q = bands[np.argmin(np.abs(light[..., None] - bands), axis=-1)]
        shade = 0.85 * q + 0.15 * np.clip(light, 0.75, 1.2)
        col = base * shade[..., None] * (1 + 0.08 * g[..., None])
    # dark lines where the clothes change, and where a near limb passes over the body or the far limb
    edge = np.zeros((H, W), bool)
    solid = fl[..., 3] > 0.5
    for dy, dx in ((0, 1), (1, 0)):
        diff = key != np.roll(np.roll(key, dy, 0), dx, 1)
        if FREE:   # a texture's colours run into each other: only the outline is drawn
            diff &= False
        edge |= diff & solid & np.roll(np.roll(solid, dy, 0), dx, 1)
    edge = dilate(edge.astype(float), LINE_PX // 2) if LINE_PX > 1 else edge.astype(float)
    col = col * (1 - edge[..., None] * 0.85) + OUTLINE * edge[..., None] * 0.85
    ring = gaussian_filter(dilate((alpha > 0.5).astype(float), OUTLINE_PX), 0.5)
    rim = np.clip(ring - alpha, 0, 1) * (0.0 if BARE else 1.0)
    ink = OUTLINE * (1 + 0.08 * g[..., None])
    rgbo = col * alpha[..., None] + ink * rim[..., None]
    ao = np.clip(alpha + rim, 0, 1)
    rgbo = np.where(ao[..., None] > 0, rgbo / np.maximum(ao[..., None], 1e-6), 0)
    img = np.dstack([np.clip(rgbo, 0, 1), ao])
    ys, xs = np.nonzero(ao > 0.02)
    box = (xs.min(), ys.min(), xs.max() + 1, ys.max() + 1)
    return Image.fromarray((img * 255).astype(np.uint8)).crop(box), box, W0, pad

result = {'about': 'Whole-body pictures of the driver, rendered from ' + info.get('source', 'the 3D model') + ' by rebuild/artmaker/driver_body (frames.py or muse_frames.py, then paint_frames.py). Each frame: region [x, y, w, h] of the clip\'s sheet, and ground [x, y], the point on the ground under the hips, in that region\'s pixels; frame, the frame of the model\'s clip it shows (24 a second). scale: how much larger than the points it was posed to the clip was drawn (the seat is drawn that much smaller to fit the cockpit). The pictures face right.',
          'px_per_m': final_pxm, 'clips': {}}
os.makedirs(art, exist_ok=True)
ends = {}
for clip, c in info['clips'].items():
    pics = []
    for f in c['frames']:
        im, box, W0, pad = paint(f['name'])
        gx = (W0 - f['ground'][0]) * k + pad - box[0]   # flipped to face right
        gy = f['ground'][1] * k + pad - box[1]
        pics.append((im, [round(gx, 1), round(gy, 1)], f['frame']))
        if 'to' in f:   # a piece's far bone end, carried the same way
            ends[f['name']] = [round((W0 - f['to'][0]) * k + pad - box[0], 1), round(f['to'][1] * k + pad - box[1], 1)]
    # pack in rows no wider than 2048
    x = y = row_h = 0; regions = []
    for im, _, _ in pics:
        if x + im.width > 2048: x = 0; y += row_h + 2; row_h = 0
        regions.append([x, y, im.width, im.height]); x += im.width + 2; row_h = max(row_h, im.height)
    sheet = Image.new('RGBA', (min(2048, max(r[0] + r[2] for r in regions)), y + row_h))
    for (im, _, _), r in zip(pics, regions): sheet.paste(im, (r[0], r[1]))
    sheet.save(os.path.join(art, 'walker_%s.png' % clip))
    result['clips'][clip] = {'fps': c['fps'], 'scale': c.get('scale', 1.0), 'frames': [{'region': r, 'ground': gr, 'frame': fn} for r, (_, gr, fn) in zip(regions, pics)]}
    print(clip, len(pics), sheet.size)
result['ends'] = ends
json.dump(result, open(out_json, 'w'), indent=1)
