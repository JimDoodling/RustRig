"""The picture the game wraps round its globe: the whole world in plain longitude and latitude
(equirectangular, 180 W at the left, 90 N at the top), with every map pack's own picture laid in its box
and the land no pack covers yet drawn in a plain muted colour, so the player sees at a glance which
country can be driven. Land, ice and lakes outside the packs come from Natural Earth (public domain, 1:50m).

    python3 rebuild/mapmaker/world_globe.py [--width 8192] [--work /tmp/world] [--out rebuild/game/data/maps/world_globe.jpg]

Run it again after a pack's picture is rebuilt or a pack is added (it reads data/maps/packs.json)."""
import argparse
import json
import os
import urllib.request

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

Image.MAX_IMAGE_PIXELS = None

HERE = os.path.dirname(os.path.abspath(__file__))
MAPS = os.path.join(HERE, "..", "game", "data", "maps")
NATURAL_EARTH = "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_50m_%s.geojson"
SEA = (22, 52, 92)              # the packs' own deep sea (picture.py DEEP_SEA)
SHELF = (40, 82, 124)           # sea near any coast, a little lighter
OTHER_LAND = (118, 112, 98)     # land no pack covers yet: plain and muted
OTHER_ICE = (196, 202, 208)
OTHER_LAKE = (60, 96, 128)
FEATHER_DEG = 0.6               # a pack's picture fades in over this much of its box's edge on land,
SEA_FEATHER_DEG = 4.0           # and over this much on the sea, so its shallows meet the plain sea softly
# Packs whose box also holds a corner of a neighbour another pack draws better: where that other pack's box
# reaches, only this country (and the sea just off it) is taken from this pack's picture. Japan's satellite
# picture has no pictures of Korea's corner of its box; East Asia draws Korea, and the bit of Primorye no
# other pack covers is drawn as plain land.
KEEP_TO = {"japan": ["Japan"]}
KEEP_REACH = 7                  # world pixels (about 30 km) of sea round the kept country taken with it


def fetch(layer: str, work: str) -> dict:
    path = os.path.join(work, "ne_50m_%s.geojson" % layer)
    if not os.path.exists(path):
        urllib.request.urlretrieve(NATURAL_EARTH % layer, path)
    with open(path) as f:
        return json.load(f)


def rings(geometry: dict):
    """Each outline of a (multi)polygon: the outer ring and its holes, as (outer, holes)."""
    if geometry["type"] == "Polygon":
        yield geometry["coordinates"][0], geometry["coordinates"][1:]
    elif geometry["type"] == "MultiPolygon":
        for polygon in geometry["coordinates"]:
            yield polygon[0], polygon[1:]


def paint(draw: ImageDraw.ImageDraw, layer: dict, colour, back, width: int, height: int):
    for feature in layer["features"]:
        for outer, holes in rings(feature["geometry"]):
            draw.polygon([((lon + 180.0) / 360.0 * width, (90.0 - lat) / 180.0 * height) for lon, lat in outer], fill=colour)
            for hole in holes:
                draw.polygon([((lon + 180.0) / 360.0 * width, (90.0 - lat) / 180.0 * height) for lon, lat in hole], fill=back)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--width", type=int, default=8192)
    parser.add_argument("--work", default="/tmp/world_globe")
    parser.add_argument("--out", default=os.path.join(MAPS, "world_globe.jpg"))
    args = parser.parse_args()
    os.makedirs(args.work, exist_ok=True)
    width, height = args.width, args.width // 2

    # The world beyond the packs: sea, a lighter shelf by every coast, plain land, ice and lakes
    land = Image.new("L", (width, height), 0)
    paint(ImageDraw.Draw(land), fetch("land", args.work), 255, 0, width, height)
    shelf = np.asarray(land.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(6)), np.float32)[..., None] / 255.0
    world = np.asarray(Image.new("RGB", (width, height), SEA), np.float32) * (1.0 - shelf) + np.array(SHELF, np.float32) * shelf
    plain = Image.fromarray(world.astype(np.uint8))
    draw = ImageDraw.Draw(plain)
    paint(draw, fetch("land", args.work), OTHER_LAND, SEA, width, height)
    paint(draw, fetch("glaciated_areas", args.work), OTHER_ICE, OTHER_LAND, width, height)
    paint(draw, fetch("lakes", args.work), OTHER_LAKE, OTHER_LAND, width, height)
    world = np.asarray(plain, np.float32)
    covered = np.zeros((height, width), np.float32)   # how much of each pixel the packs laid so far cover
    countries = None

    # Every pack's picture in its own box, biggest first so a small pack inside a big one's box (Hawaii) comes out on top
    with open(os.path.join(MAPS, "packs.json")) as f:
        packs = json.load(f)["packs"]
    boxes = []
    for pack in packs:
        info_path = os.path.join(MAPS, pack, "map.json")
        if not os.path.exists(info_path):
            continue
        with open(info_path) as f:
            info = json.load(f)
        boxes.append((pack, info))
    boxes.sort(key=lambda b: -(b[1]["east"] - b[1]["west"]) * (b[1]["north"] - b[1]["south"]))
    for pack, info in boxes:
        x0 = (info["west"] + 180.0) / 360.0 * width
        x1 = (info["east"] + 180.0) / 360.0 * width
        y0 = (90.0 - info["north"]) / 180.0 * height
        y1 = (90.0 - info["south"]) / 180.0 * height
        left, right, top, bottom = int(np.floor(x0)), int(np.ceil(x1)), int(np.floor(y0)), int(np.ceil(y1))
        picture = Image.open(os.path.join(MAPS, pack, info["picture"]))
        picture.draft("RGB", (max(1, right - left) * 2, max(1, bottom - top) * 2))   # read a JPEG at a fraction of its size: far quicker
        picture = picture.convert("RGB").resize((right - left, bottom - top), Image.LANCZOS)
        pixels = np.asarray(picture, np.float32)
        # how far in from the box's edge each pixel is, in degrees: the picture fades in over FEATHER_DEG
        deg_x = 360.0 / width
        deg_y = 180.0 / height
        xs = (np.arange(left, right) + 0.5 - x0) * deg_x
        xs = np.minimum(xs, (x1 - np.arange(left, right) - 0.5) * deg_x)
        ys = (np.arange(top, bottom) + 0.5 - y0) * deg_y
        ys = np.minimum(ys, (y1 - np.arange(top, bottom) - 0.5) * deg_y)
        inside = np.minimum(ys[:, None], xs[None, :])
        sea = (pixels[..., 2] > pixels[..., 0] + 25.0) & (pixels[..., 2] > pixels[..., 1])
        fade = np.clip(np.where(sea, inside / SEA_FEATHER_DEG, inside / FEATHER_DEG), 0.0, 1.0)
        if pack in KEEP_TO:
            if countries is None:
                countries = fetch("admin_0_countries", args.work)
            kept = Image.new("L", (width, height), 0)
            paint(ImageDraw.Draw(kept), {"features": [f for f in countries["features"] if f["properties"]["ADMIN"] in KEEP_TO[pack]]}, 255, 0, width, height)
            kept = kept.filter(ImageFilter.MaxFilter(2 * KEEP_REACH + 1)).filter(ImageFilter.GaussianBlur(KEEP_REACH / 2))
            kept = np.asarray(kept, np.float32)[top:bottom, left:right] / 255.0
            fade = fade * np.where(sea, np.maximum(kept, 1.0 - covered[top:bottom, left:right]), kept)   # its land only in the country
        covered[top:bottom, left:right] = np.maximum(covered[top:bottom, left:right], fade)
        fade = fade[..., None]
        world[top:bottom, left:right] = world[top:bottom, left:right] * (1.0 - fade) + pixels * fade
        print("laid", pack, right - left, "x", bottom - top)

    Image.fromarray(np.clip(world, 0, 255).astype(np.uint8)).save(args.out, quality=88, optimize=True)
    print("wrote", args.out, os.path.getsize(args.out) // 1024, "KB")


if __name__ == "__main__":
    main()
