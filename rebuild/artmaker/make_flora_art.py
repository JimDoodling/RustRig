#!/usr/bin/env python3
"""Paints every plant and thing in plants.py and packs them into the sheets the game scatters over the land.

  art/flora/flora_T.png ...   one sheet for each picture size: a grid of equal cells, one plant to a cell
  data/flora/sprites.json     for each kind, where its pictures are and how they stand: the pixels to a
                              metre, where the ground line and the plant's middle are, and its edges

Every picture is checked: nothing of the plant may come near the edge of its cell, so nothing is ever cut
off. The same plants come out every time (each is grown from a number made from its name).

Usage: python3 make_flora_art.py --out ../game [--only kind,kind] [--look contact_sheet.png]
Needs numpy, scipy and pillow."""
import argparse
import json
import math
import os
import sys
import zlib
from multiprocessing import Pool

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import forms
import mounds
import stone
import timber
import tufts
import wood
from paint import edges_clear, margin_of
from plants import KINDS

# The size of a picture on each sheet. Each side is a power of two: the game's graphics card format wants
# that, and the engine would stretch any other size up to the next one, blurring it for no saving.
CELLS = {"T": (512, 1024), "W": (1024, 1024), "M": (512, 512), "S": (256, 256)}
ACROSS = {"T": 12, "W": 8, "M": 16, "S": 16}  # cells in a row of each sheet
# How far the top of a plant leans in a steady breeze, as a share of its height. Stone does not move.
SWAY = {"tree": 0.012, "tussock": 0.05, "hummock": 0.01, "stems": 0.05, "rosette": 0.03, "thicket": 0.015,
        "rocks": 0.0, "mound": 0.0, "log": 0.0}
LIES = ("rocks", "mound", "log")  # painters of things that lie on the ground and take its slope; a plant stands upright whatever the slope
IMPORT = """[remap]

importer="2d_array_texture"
type="CompressedTexture2DArray"

[params]

compress/mode=2
compress/high_quality=false
mipmaps/generate=true
mipmaps/limit=-1
slices/horizontal={across}
slices/vertical={down}
"""


def grow(kind: str, number: int):
    painter, cell, _, spec = KINDS[kind]
    spec = {**spec, "number": number}  # some painters take a picture's shape or facing from its number
    rng = np.random.default_rng(zlib.crc32(f"{kind} {number}".encode()))
    if painter == "tree":
        plant = wood.grow(rng, spec)
        if spec.get("props"):
            forms.prop_roots(plant, rng, 0.0, spec["height"] * 0.3, spec["height"] * 0.35, spec["props"], spec["girth"] * 0.35, spec["bark"]["colours"])
    else:
        plant = {"tussock": tufts.tussock, "hummock": tufts.hummock, "stems": tufts.stems, "rosette": forms.rosette,
                 "thicket": forms.thicket, "rocks": stone.rocks, "mound": mounds.mound, "log": timber.logs}[painter](rng, spec)
    image, where = plant.paint(*CELLS[cell])
    if not edges_clear(image):
        raise SystemExit(f"{kind} {number}: the plant comes too near the edge of its picture")
    where["foot"] = _foot(image, where)
    return kind, number, image, where


def _foot(image, where) -> list:
    """The columns between which the thing meets the ground: the game sets it down on the lowest ground
    under all of that, so no end of it hangs in the air on a slope. Its shadow does not count."""
    solid = np.asarray(image)[:, :, 3] >= 160
    ground = int(round(where["ground"]))
    band = max(4, int((ground - where["top"]) * 0.06))
    columns = np.nonzero(solid[max(ground - band, 0):ground + 2].any(axis=0))[0]
    if columns.size == 0:
        return [where["left"], where["right"]]
    return [int(columns[0]), int(columns[-1]) + 1]


def _grow(job):
    return grow(*job)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", help="the game's folder: sheets go in art/flora, the list in data/flora")
    parser.add_argument("--only", help="paint only these kinds (for looking at them): no sheets are written")
    parser.add_argument("--look", help="write a contact sheet of what was painted, on sky and soil, to this file")
    parser.add_argument("--shrink", type=int, default=1, help="make the contact sheet this many times smaller")
    args = parser.parse_args()
    kinds = args.only.split(",") if args.only else list(KINDS)
    jobs = [(kind, number) for kind in kinds for number in range(KINDS[kind][2])]
    with Pool(os.cpu_count()) as pool:
        painted = pool.map(_grow, jobs, chunksize=1)

    if args.look:
        _contact_sheet(painted, args.look, args.shrink)
    if args.only or not args.out:
        return
    sheets = {}
    plants = {kind: {"sway": SWAY[KINDS[kind][0]], "lies": int(KINDS[kind][0] in LIES), "forms": len(KINDS[kind][3].get("forms", [])), "pictures": []} for kind in KINDS}
    for size, (wide, high) in CELLS.items():
        mine = [entry for entry in painted if KINDS[entry[0]][1] == size]
        rows = max(1, math.ceil(len(mine) / ACROSS[size]))
        sheet = Image.new("RGBA", (wide * ACROSS[size], high * rows), (0, 0, 0, 0))
        for layer, (kind, number, image, where) in enumerate(mine):
            sheet.paste(image, (layer % ACROSS[size] * wide, layer // ACROSS[size] * high))
            plants[kind]["pictures"].append({
                "sheet": size, "layer": layer, "per_m": round(where["per_m"], 4), "x": round(where["x"], 2), "ground": round(where["ground"], 2),
                "top": where["top"], "bottom": where["bottom"], "left": where["left"], "right": where["right"], "foot": where["foot"]})
        name = f"flora_{size}.png"
        os.makedirs(os.path.join(args.out, "art", "flora"), exist_ok=True)
        sheet.save(os.path.join(args.out, "art", "flora", name), compress_level=9)
        _say_how_to_cut(os.path.join(args.out, "art", "flora", name + ".import"), ACROSS[size], rows)
        sheets[size] = {"file": f"res://art/flora/{name}", "cell": [wide, high], "across": ACROSS[size], "down": rows, "pictures": len(mine), "margin": margin_of(wide, high) - 2}
        print(f"{name}: {len(mine)} pictures, {sheet.size[0]} x {sheet.size[1]}")
    listing = {
        "format": 1,
        "about": "The plant and terrain pictures the scatter draws, made by rebuild/artmaker/make_flora_art.py; do not edit "
                 "by hand. A sheet is a grid of equal cells read left to right, top to bottom; a picture's `layer` is its "
                 "place in that order. sway is how far the top of the kind leans in a breeze, as a share of its height. forms is how many forms the kind's pictures take turns at (0: every picture is its own): pictures that many apart show the same form, and the scatter keeps them from standing together. per_m is the picture's pixels to a metre of the real plant; x and ground are the "
                 "column of the plant's middle and the row of the ground it stands on, within its cell. foot is the columns between which it meets the ground: the game sets it on the lowest ground under all of that, and a kind that `lies` (rock, log, mound) is leant to the slope between them, so nothing hangs in the air at one end. Every plant keeps "
                 "a sheet's `margin` of clear pixels from the edge of its cell (a sixteenth of the cell, less two), so it "
                 "stays clear of the edge however small it is drawn.",
        "sheets": sheets, "plants": plants,
    }
    os.makedirs(os.path.join(args.out, "data", "flora"), exist_ok=True)
    with open(os.path.join(args.out, "data", "flora", "sprites.json"), "w", encoding="utf-8") as out:
        json.dump(listing, out, indent="\t")
        out.write("\n")


def _say_how_to_cut(path: str, across: int, down: int) -> None:
    """The game engine reads a sheet as a stack of pictures; this tells it how many cells the sheet has each
    way. An engine-written file is kept and only its two counts are changed."""
    if not os.path.exists(path):
        with open(path, "w", encoding="utf-8") as out:
            out.write(IMPORT.format(across=across, down=down))
        return
    with open(path, encoding="utf-8") as old:
        lines = old.read().split("\n")
    for at, line in enumerate(lines):
        if line.startswith("slices/horizontal="):
            lines[at] = f"slices/horizontal={across}"
        if line.startswith("slices/vertical="):
            lines[at] = f"slices/vertical={down}"
    with open(path, "w", encoding="utf-8") as out:
        out.write("\n".join(lines))


def _contact_sheet(painted, path: str, shrink: int) -> None:
    """Everything painted side by side at one scale per row, the top half on sky and the bottom on soil, so
    edges can be judged against light and dark."""
    gap = 8
    wide = sum(image.size[0] + gap for _, _, image, _ in painted) + gap
    high = max(image.size[1] for _, _, image, _ in painted) + 2 * gap
    limit = 4200
    rows, row, used = [], [], gap
    for entry in painted:
        if used + entry[2].size[0] + gap > limit and row:
            rows.append(row)
            row, used = [], gap
        row.append(entry)
        used += entry[2].size[0] + gap
    rows.append(row)
    heights = [max(image.size[1] for _, _, image, _ in row) + 2 * gap for row in rows]
    sheet = Image.new("RGBA", (min(wide, limit), sum(heights)), (0, 0, 0, 255))
    y = 0
    for row, tall in zip(rows, heights):
        sky = Image.new("RGBA", (sheet.size[0], tall // 2), (124, 164, 212, 255))
        soil = Image.new("RGBA", (sheet.size[0], tall - tall // 2), (176, 112, 76, 255))
        sheet.paste(sky, (0, y))
        sheet.paste(soil, (0, y + tall // 2))
        x = gap
        for _, _, image, _ in row:
            sheet.alpha_composite(image, (x, y + tall - gap - image.size[1]))
            x += image.size[0] + gap
        y += tall
    sheet = sheet.convert("RGB")
    if shrink > 1:
        sheet = sheet.resize((sheet.size[0] // shrink, sheet.size[1] // shrink), Image.LANCZOS)
    sheet.save(path)


if __name__ == "__main__":
    main()
