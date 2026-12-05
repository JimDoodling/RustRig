import sys
from PIL import Image, ImageEnhance, ImageFilter, ImageChops
src, out = sys.argv[1], sys.argv[2]
COL = float(sys.argv[3]) if len(sys.argv) > 3 else 0.72
BRI = float(sys.argv[4]) if len(sys.argv) > 4 else 0.78
im = Image.open(src).convert("RGBA"); a = im.getchannel("A")
rgb = ImageEnhance.Color(im.convert("RGB")).enhance(COL)
rgb = ImageEnhance.Brightness(rgb).enhance(BRI)
rgb = ImageEnhance.Contrast(rgb).enhance(1.08)
res = rgb.convert("RGBA"); res.putalpha(a)
# 1px dark outline like the painted parts
hard = a.point(lambda v: 255 if v > 60 else 0)
ring = ImageChops.subtract(hard.filter(ImageFilter.MaxFilter(3)), hard)
line = Image.new("RGBA", im.size, (22, 16, 12, 255)); line.putalpha(ring)
base = Image.new("RGBA", im.size); base.alpha_composite(line); base.alpha_composite(res)
base.save(out)
