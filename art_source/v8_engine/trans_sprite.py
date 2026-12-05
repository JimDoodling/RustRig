"""Cut the transmission sprite out of build_trans.py's renders, registered to the engine sprite made by sprite.py.

  python trans_sprite.py <engine_render> <trans_render> <out_png> <engine_px> <scale> [--meta out.json --key id]

sprite.py crops the engine render to its alpha box, centres it in a square (2% pad, bottom aligned) and shrinks
it to <engine_px>. The same mapping applied to the transmission render (rendered in the same frame) says where the
transmission sits against that engine sprite. The png is cut at <scale> x the engine sprite's pixel size; the
meta gives its box and the output yoke's centre, in engine-sprite pixels (0..engine_px).
"""
import json, sys
from PIL import Image, ImageFilter

a = sys.argv[1:]
eng = Image.open(a[0]).convert("RGBA"); tr = Image.open(a[1]).convert("RGBA")
out, px, sc = a[2], int(a[3]), float(a[4])
E = eng.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
ew, eh = E[2] - E[0], E[3] - E[1]; s = max(ew, eh); pad = int(s * 0.02)
k = px / (s + 2 * pad)
ox = -E[0] + (s - ew) // 2 + pad; oy = -E[1] + s + pad - eh


def to_sprite(x, y):
    return ((x + ox) * k, (y + oy) * k)


T = tr.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
x0, y0 = to_sprite(T[0], T[1]); x1, y1 = to_sprite(T[2], T[3])
cut = tr.crop(T)
w, h = max(1, round((x1 - x0) * sc)), max(1, round((y1 - y0) * sc))
cut = cut.resize((w, h), Image.LANCZOS).filter(ImageFilter.UnsharpMask(1, 60, 2))
cut.save(out)
# the output yoke: the middle of the alpha in the transmission's last few columns (its tail end, at the left)
al = tr.getchannel("A")
rows = [y for y in range(T[1], T[3]) if any(al.getpixel((x, y)) > 128 for x in range(T[0], T[0] + 6))]
yy = (rows[0] + rows[-1]) / 2 if rows else (T[1] + T[3]) / 2
yoke = to_sprite(T[0], yy)
meta = {"box": [round(x0, 2), round(y0, 2), round(x1 - x0, 2), round(y1 - y0, 2)], "yoke": [round(yoke[0], 2), round(yoke[1], 2)], "engine_px": px}
print(json.dumps(meta))
if "--meta" in a:
    mp = a[a.index("--meta") + 1]; key = a[a.index("--key") + 1]
    try:
        M = json.load(open(mp))
    except Exception:
        M = {}
    M[key] = meta
    json.dump(M, open(mp, "w"), indent=1)
