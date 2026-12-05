import sys
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance
src, out, px = sys.argv[1], sys.argv[2], int(sys.argv[3])
im = Image.open(src).convert("RGBA"); bb = im.getchannel("A").point(lambda a: 255 if a > 8 else 0).getbbox()
im = im.crop(bb); s = max(im.size); pad = int(s * 0.02)
sq = Image.new("RGBA", (s + 2 * pad, s + 2 * pad)); sq.alpha_composite(im, ((s - im.size[0]) // 2 + pad, s + pad - im.size[1]))
sm = sq.resize((px, px), Image.LANCZOS)
sm = sm.filter(ImageFilter.UnsharpMask(1, 60, 2))
sm.save(out)
