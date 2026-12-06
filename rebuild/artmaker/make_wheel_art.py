#!/usr/bin/env python3
"""Draws every tyre and rim in the game's parts list (game/data/parts.json) and writes their pictures to
game/art/wheels: for each, the plain picture, its finish and its bumps (see wheels.py for what those are).

A tyre is drawn from its real radius, rim size, lug depth and groove share, so the picture is the tyre the
physics rolls on. All tyre pictures are one size and all rim pictures another (the list's `wheel_art`), with
the wheel filling its picture but for a margin; the game sizes each from the tyre's real measurements.

Usage: python3 make_wheel_art.py --game ../game [--only id,id] [--look sheet.png]
Needs numpy, scipy and pillow."""
import argparse
import json
import os
import sys
from multiprocessing import Pool

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import wheels

IMPORT = """[remap]

importer="texture"
type="CompressedTexture2D"

[params]

compress/mode=0
mipmaps/generate=true
"""
SUN = np.array([-0.47, -0.88])  # toward the light, as the game's finish shader has it (y down)


def _draw(job):
    shelf, name, spec, sizes = job
    if shelf == "tyres":
        return shelf, name, wheels.tyre(spec, sizes["tyre_px"], sizes["tyre_margin"])
    return shelf, name, wheels.rim(spec, sizes["rim_px"], sizes["rim_margin"])


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--game", required=True, help="the game's folder")
    parser.add_argument("--only", help="draw only these tyres and rims (for looking at them): nothing is written")
    parser.add_argument("--look", help="write a sheet of every tyre on every other rim, lit as the game lights them")
    args = parser.parse_args()
    with open(os.path.join(args.game, "data", "parts.json"), encoding="utf-8") as file:
        parts = json.load(file)
    sizes = parts["wheel_art"]
    only = args.only.split(",") if args.only else None
    jobs = [(shelf, name, spec, sizes) for shelf in ("tyres", "rims") for name, spec in parts[shelf].items() if only is None or name in only]
    with Pool(os.cpu_count()) as pool:
        drawn = pool.map(_draw, jobs, chunksize=1)
    if args.look:
        _sheet(drawn, parts, args.look)
    if only:
        return
    folder = os.path.join(args.game, "art", "wheels")
    os.makedirs(folder, exist_ok=True)
    for shelf, name, pictures in drawn:
        for kind, pixels in pictures.items():
            path = os.path.join(folder, f"{shelf[:-1]}_{name}{kind}.png")
            Image.fromarray(pixels).save(path, compress_level=9)
            if not os.path.exists(path + ".import"):
                with open(path + ".import", "w", encoding="utf-8") as out:
                    out.write(IMPORT)
    print(f"{len(drawn)} tyres and rims drawn, {len(drawn) * 3} pictures")


def _lit(pictures: dict, paint: str) -> Image.Image:
    """A picture as the game's finish shader shows it, new and clean, lit from above."""
    base = pictures[""].astype(np.float64) / 255.0
    finish = pictures["_finish"].astype(np.float64) / 255.0
    bumps = pictures["_bumps"].astype(np.float64) / 255.0 * 2.0 - 1.0
    colour = base[..., :3]
    if paint:
        coat = np.array([int(paint[k:k + 2], 16) for k in (0, 2, 4)]) / 255.0
        colour = colour + (coat - colour) * finish[..., :1]
    light = finish[..., 2:3] * 2.0 * (1.0 + (bumps[..., :2] @ SUN)[..., None] * 0.75)
    return Image.fromarray((np.clip(np.dstack([colour * light, base[..., 3:]]), 0.0, 1.0) * 255.0).astype(np.uint8))


def _sheet(drawn, parts: dict, path: str) -> None:
    sizes = parts["wheel_art"]
    tyres = [(name, pictures) for shelf, name, pictures in drawn if shelf == "tyres"]
    rims = [(name, pictures) for shelf, name, pictures in drawn if shelf == "rims"]
    across = 4
    cell = sizes["tyre_px"] + 12
    rows = -(-max(len(tyres), 1) // across)
    sheet = Image.new("RGBA", (cell * across + 12, cell * rows + 12), (124, 164, 212, 255))
    sheet.paste((176, 112, 76, 255), (0, sheet.size[1] // 2, sheet.size[0], sheet.size[1]))
    for n, (name, pictures) in enumerate(tyres):
        spec = parts["tyres"][name]
        wheel = _lit(pictures, "")
        if rims:
            rim_name, rim_pictures = rims[n % len(rims)]
            rim = _lit(rim_pictures, parts["rims"][rim_name]["paint"])
            per_m = (sizes["tyre_px"] / 2.0 - sizes["tyre_margin"]) / spec["radius"]
            wide = round(sizes["rim_px"] * (spec["rim_radius"] + sizes["rim_lip_m"]) * per_m / (sizes["rim_px"] / 2.0 - sizes["rim_margin"]))
            rim = rim.resize((wide, wide), Image.LANCZOS)
            wheel.alpha_composite(rim, ((wheel.size[0] - wide) // 2,) * 2)
        sheet.alpha_composite(wheel, (12 + n % across * cell, 12 + n // across * cell))
    sheet.convert("RGB").save(path)


if __name__ == "__main__":
    main()
