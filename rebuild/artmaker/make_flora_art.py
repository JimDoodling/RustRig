#!/usr/bin/env python3
"""Paints every plant and thing a continent pack has (packs.py) and packs them into the sheets the game
scatters over the land.

  sheets/<pack>/flora_T.png ...      one sheet for each picture size: a grid of equal cells, one plant to a cell
                                     (here, beside this file; not kept in the repository: they can be painted again)
  data/maps/<pack>/sprites.json      for each kind, where its pictures are and how they stand: the pixels to a
                                     metre, where the ground line and the plant's middle are, and its edges

The game does not read the sheets themselves. After painting, pack them for it:
  godot --headless --path ../game -s tools/pack_pictures.gd -- --pack <pack> --only=plants
which writes data/maps/<pack>/flora_T.pictures and so on (see the game's PackedPictures).

Every picture is checked: nothing of the plant may come near the edge of its cell, so nothing is ever cut
off. The same plants come out every time (each is grown from a number made from its name).

Usage: python3 make_flora_art.py --pack australia --out ../game [--only kind,kind] [--look contact_sheet.png]
Needs numpy, scipy and pillow."""
import argparse
import glob
import json
import math
import os
import sys
import zlib
from multiprocessing import Pool

import numpy as np
from PIL import Image

Image.MAX_IMAGE_PIXELS = None   # the sheets are big on purpose (a W sheet can pass 2^28 pixels before it is split in parts)

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import eu_trees
import forms
import leaf_habits
import na_broadleaf
import na_conifers
import na_ground
import packs
import wood
from paint import Plant, edges_clear, margin_of

KINDS = {}  # the pack's kinds, set by main before anything is painted

# The size of a picture on each sheet. Each side is a power of two: the game's graphics card format wants
# that, and the engine would stretch any other size up to the next one, blurring it for no saving.
CELLS = {"T": (512, 1024), "W": (1024, 1024), "M": (512, 512), "S": (256, 256)}
ACROSS = {"T": 12, "W": 8, "M": 16, "S": 16}  # cells in a row of each sheet
GODOT_MOST_PIXELS = 1 << 28   # the most pixels one picture Godot reads can have
# broadleaf trees' painters and how thick the leaves heap at their feet: the temperate forests' deepest
LEAF_PILES = {"eu_tree_broadleaf": 1.0, "as_tree_broadleaf": 1.0, "jp_tree": 1.0, "broadleaf_tree": 1.0,
              "af_tree_broadleaf": 0.6, "sa_tree_broadleaf": 0.7, "oc_tree_broadleaf": 0.7, "tree": 0.5}


# trees whose roots run out over the ground as ridges (Muse's reviewed surface-roots research, 2026-12-11), by a word
# in the kind's name, and the share of them mossy (the wet forests' beech, hornbeam and spruce)
SURFACE_ROOTS = (("beech", 0.6), ("hornbeam", 0.5), ("spruce", 0.5), ("larch", 0.2), ("sycamore", 0.3), ("maple", 0.3),
                 ("oak", 0.3), ("gum", 0.0), ("eucalypt", 0.0), ("box", 0.0), ("fig", 0.2), ("banyan", 0.2), ("peepal", 0.0),
                 ("kauri", 0.3), ("chestnut", 0.3), ("lime", 0.3), ("zelkova", 0.3), ("ironwood", 0.3), ("parrotia", 0.3),
                 ("rata", 0.4), ("pohutukawa", 0.1), ("totara", 0.4), ("rimu", 0.5), ("castanopsis", 0.4))

NO_SURFACE_ROOTS = ("gum_arabic", "kermes_oak", "desert_oak_young", "she_oak", "cork_oak")


def _leaves_of(paint_leaves):
    """A leaf painter that marks what it paints as leaves, so a bare twin of the plant can leave them off."""
    def marked(plant, *args, **more):
        plant.leafing += 1
        try:
            return paint_leaves(plant, *args, **more)
        finally:
            plant.leafing -= 1
    return marked


# the painters of leaves, flowers and fruit on the trees and shrubs that lose their leaves (looked up by every
# painter through its module at the time it paints, so marking them here reaches them all)
for _module, _name in ((wood, "_paint_leaves"), (na_broadleaf, "_tufts"), (eu_trees, "_fruit"), (na_conifers, "_paint_strokes"), (na_ground, "_blooms")):
    setattr(_module, _name, _leaves_of(getattr(_module, _name)))


FLOWERS = ("truss", "bells", "catkin")   # the blooms that are flowers, not fruit, catkins or cones


def _flowers_of(paint_blooms):
    """A bloom painter that marks a plant that it gives flowers, so its picture is shown only when they are out."""
    def marked(plant, rng, bloom, *args, **more):
        if bloom.get("kind") in FLOWERS and bloom.get("share", 0.0) > 0.0:
            plant.flowering = True
        return paint_blooms(plant, rng, bloom, *args, **more)
    return marked


na_ground._blooms = _flowers_of(na_ground._blooms)


def _leaf_colours(spec: dict):
    """The dark, middle and light colours of a picture's leaves, if its settings say."""
    if isinstance(spec.get("leaf"), dict) and spec["leaf"].get("colours"):
        return spec["leaf"]["colours"]
    if isinstance(spec.get("leaves"), (list, tuple)) and len(spec["leaves"]) == 3 and isinstance(spec["leaves"][0], (list, tuple)):
        return spec["leaves"]
    if isinstance(spec.get("bush"), dict):
        return _leaf_colours(spec["bush"])
    return None


def _season_of(spec: dict, plant) -> str:
    """When in the year a picture of a kind that loses its leaves may be shown: "bare" (painted in winter),
    "autumn" (its leaves painted in autumn colours), "spring" (in blossom), or "" (any time it is in leaf)."""
    if plant.leaves() == 0:
        return "bare"
    several = spec.get("each")
    own = several[spec.get("number", 0) % len(several)] if isinstance(several, list) and several and isinstance(several[0], dict) else spec
    colours = _leaf_colours(own)
    if not colours:
        return ""
    r, g, b = (float(part) for part in colours[1][:3])
    if min(r, g, b) > 150.0:
        return "spring"   # pale: blossom
    if r >= g - 5.0 and max(r, g, b) - min(r, g, b) > 60.0 and b < 0.55 * max(r, g):
        return "autumn"   # red, orange, gold, and the olive-yellow of a turning sycamore
    return ""


def grow(kind: str, number: int):
    painter, cell, _, spec = KINDS[kind]
    spec = {**spec, "number": number}  # some painters take a picture's shape or facing from its number
    rng = np.random.default_rng(zlib.crc32(f"{kind} {number}".encode()))
    plant = packs.PAINTERS[painter]["grow"](rng, spec)
    if painter == "tree" and spec.get("props"):
        forms.prop_roots(plant, rng, 0.0, spec["height"] * 0.3, spec["height"] * 0.35, spec["props"], spec["girth"] * 0.35, spec["bark"]["colours"])
    heap = None
    is_plant = isinstance(plant, Plant) and not plant.empty()   # rocks and other solids have no trunk or foot of leaves
    trunk = _trunk_colours(plant, float(spec.get("girth", float(spec.get("height", 10.0)) * 0.025))) if is_plant else None
    if painter in LEAF_PILES and is_plant and not spec.get("no_pile"):
        # fallen leaves and twigs heaped at its foot, within its own crown's width so the picture keeps its scale
        half = float(min(-plant.low[0], plant.high[0]))
        reach = min(float(spec.get("height", 10.0)) * 0.25, half * 0.95)
        heap = forms.leaf_pile(plant, rng, reach, float(spec.get("girth", float(spec.get("height", 10.0)) * 0.025)), LEAF_PILES[painter], _trunk_foot(plant, float(spec.get("height", 10.0))))
    rooty = next((much for word, much in SURFACE_ROOTS if word in kind), None) if (painter in LEAF_PILES or painter == "conifer") and kind not in NO_SURFACE_ROOTS else None
    if rooty is not None and is_plant and not spec.get("buttress"):
        half = float(min(-plant.low[0], plant.high[0]))
        height = float(spec.get("height", 10.0))
        colours = trunk
        forms.surface_roots(plant, rng, float(spec.get("girth", height * 0.025)), min(height * 0.15, half * 0.9, 5.0), colours[:3] if len(colours) >= 3 else [colours[0]] * 3, rooty, heap)
    image, where = plant.paint(*CELLS[cell])
    if not edges_clear(image):
        raise RuntimeError(f"{kind} {number}: the plant comes too near the edge of its picture")  # not SystemExit: that would hang the pool
    where["foot"] = _foot(image, where)
    habit, _ = leaf_habits.habit_of(kind)
    if habit != "evergreen" and isinstance(plant, Plant):
        where["season"] = _season_of(spec, plant)
        if plant.leaves() > 0:
            where["twin"] = plant.paint(*CELLS[cell], bare=True)[0]   # the same tree with its leaves off
    if getattr(plant, "flowering", False) and not where.get("season"):
        # in flower: shown in the growing season, not in winter nor under snow, when the kind's pictures out of
        # flower stand in its place (Jim's F2 of 2026-12-11 9:08 PM, Japan in December: "do these flowers stay
        # in bloom at this time of year and with snow?")
        where["season"] = "flowering"
    return kind, number, image, where


def _trunk_colours(plant, girth: float) -> list:
    """Dark, middle and light of the paint on the trunk's foot, for roots of the same bark."""
    found = [np.array(colour[:3], np.float64) for z, points, colour in plant._polygons
             if points[:, 1].min() < 0.6 and abs(points[:, 0].mean()) < girth and colour[3] == 255]
    if len(found) < 3:
        return [(70, 62, 54), (110, 100, 88), (150, 140, 124)]
    found.sort(key=lambda c: c.sum())
    return [found[len(found) // 8], found[len(found) // 2], found[len(found) * 7 // 8]]


def _trunk_foot(plant: Plant, height: float):
    """Where the trunk as drawn meets the ground, (left, right) in metres: what is drawn just above the ground
    near the middle (not low boughs further out). None if nothing is."""
    near = height * 0.12
    xs = []
    for _, points, _ in plant._polygons:
        p = np.asarray(points)
        p = p[(p[:, 1] > 0.02) & (p[:, 1] < 0.25) & (np.abs(p[:, 0]) < near)]
        xs.extend(p[:, 0])
    for _, points, wide, _ in plant._lines:
        p = np.asarray(points)
        p = p[(p[:, 1] > 0.02) & (p[:, 1] < 0.25) & (np.abs(p[:, 0]) < near)]
        xs.extend(p[:, 0] - wide * 0.5)
        xs.extend(p[:, 0] + wide * 0.5)
    return (float(min(xs)), float(max(xs))) if xs else None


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


def _know(pack):
    # a worker started fresh (as Windows starts them) has not run main: it is told the pack's kinds here
    KINDS.update(packs.KINDS[pack])


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--pack", default="australia", help="the continent pack to paint: " + ", ".join(packs.KINDS))
    parser.add_argument("--out", help="the game's folder: the list goes in data/maps/<pack> (the sheets stay here, in sheets/<pack>)")
    parser.add_argument("--only", help="paint only these kinds (for looking at them): no sheets are written")
    parser.add_argument("--look", help="write a contact sheet of what was painted, on sky and soil, to this file")
    parser.add_argument("--shrink", type=int, default=1, help="make the contact sheet this many times smaller")
    args = parser.parse_args()
    KINDS.update(packs.KINDS[args.pack])  # before the pool starts, so every painter sees them
    kinds = args.only.split(",") if args.only else list(KINDS)
    jobs = [(kind, number) for kind in kinds for number in range(KINDS[kind][2])]
    with Pool(os.cpu_count(), initializer=_know, initargs=(args.pack,)) as pool:
        painted = pool.map(_grow, jobs, chunksize=1)

    if args.look:
        # each leafy picture of a kind that loses its leaves is shown with its bare twin beside it
        _contact_sheet([shown for entry in painted for shown in [entry] + ([(entry[0], entry[1], entry[3]["twin"], entry[3])] if "twin" in entry[3] else [])], args.look, args.shrink)
    if args.only or not args.out:
        return
    sheets = {}
    plants = {kind: {"sway": packs.PAINTERS[KINDS[kind][0]]["sway"], "lies": int(packs.PAINTERS[KINDS[kind][0]]["lies"]), "forms": len(KINDS[kind][3].get("forms", [])), "pictures": []} for kind in KINDS}
    for kind in KINDS:
        if KINDS[kind][0] in leaf_habits.NEEDLE_PAINTERS:
            plants[kind]["needles"] = 1   # its floor is needles and cones, not leaves
        habit, autumn = leaf_habits.habit_of(kind)
        if habit != "evergreen":
            plants[kind]["habit"] = habit
            plants[kind]["autumn"] = list(leaf_habits.AUTUMN[autumn])
    for size, (wide, high) in CELLS.items():
        mine = [entry for entry in painted if KINDS[entry[0]][1] == size]
        twins = [entry for entry in mine if "twin" in entry[3]]   # bare twins go after every picture of the sheet
        rows = max(1, math.ceil((len(mine) + len(twins)) / ACROSS[size]))
        sheet = Image.new("RGBA", (wide * ACROSS[size], high * rows), (0, 0, 0, 0))
        twin_layer = len(mine)
        for layer, (kind, number, image, where) in enumerate(mine):
            sheet.paste(image, (layer % ACROSS[size] * wide, layer // ACROSS[size] * high))
            listed = {
                "sheet": size, "layer": layer, "per_m": round(where["per_m"], 4), "x": round(where["x"], 2), "ground": round(where["ground"], 2),
                "top": where["top"], "bottom": where["bottom"], "left": where["left"], "right": where["right"], "foot": where["foot"]}
            if where.get("season"):
                listed["season"] = where["season"]
            if "twin" in where:
                sheet.paste(where["twin"], (twin_layer % ACROSS[size] * wide, twin_layer // ACROSS[size] * high))
                listed["bare"] = twin_layer
                twin_layer += 1
            plants[kind]["pictures"].append(listed)
        name = f"flora_{size}.png"
        folder = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sheets", args.pack)
        os.makedirs(folder, exist_ok=True)
        # Godot reads no picture of more than 2^28 pixels, so a sheet bigger than that is saved in parts of
        # whole rows: flora_W.png, flora_W.1.png, ... (rebuild/game/tools/pack_pictures.gd reads them in turn)
        part_rows = max(1, GODOT_MOST_PIXELS // (sheet.size[0] * high))
        for stale in glob.glob(os.path.join(folder, f"flora_{size}.*.png")):
            os.remove(stale)
        for part in range(math.ceil(rows / part_rows)):
            piece = sheet.crop((0, part * part_rows * high, sheet.size[0], min(rows, (part + 1) * part_rows) * high)) if rows > part_rows else sheet
            piece.save(os.path.join(folder, name if part == 0 else f"flora_{size}.{part}.png"), compress_level=6)
        sheets[size] = {"file": f"flora_{size}.pictures", "cell": [wide, high], "across": ACROSS[size], "down": rows, "pictures": len(mine) + len(twins), "margin": margin_of(wide, high) - 2}
        print(f"{name}: {len(mine)} pictures and {len(twins)} bare twins, {sheet.size[0]} x {sheet.size[1]}")
    listing = {
        "format": 1,
        "about": "The plant and terrain pictures the scatter draws, made by rebuild/artmaker/make_flora_art.py; do not edit "
                 "by hand. A sheet is a grid of equal cells read left to right, top to bottom; a picture's `layer` is its "
                 "place in that order. sway is how far the top of the kind leans in a breeze, as a share of its height. forms is how many forms the kind's pictures take turns at (0: every picture is its own): pictures that many apart show the same form, and the scatter keeps them from standing together. per_m is the picture's pixels to a metre of the real plant; x and ground are the "
                 "column of the plant's middle and the row of the ground it stands on, within its cell. A kind that loses its leaves has a `habit` (deciduous, larch, dry, semi or reverse: see artmaker/leaf_habits.py; none is evergreen) and an `autumn` colour; each of its leafy pictures has a `bare` twin, the layer of the same tree with its leaves left off (after all the sheet's own pictures), and a picture painted for one time of year says which in `season` (bare, autumn, spring). foot is the columns between which it meets the ground: the game sets it on the lowest ground under all of that, and a kind that `lies` (rock, log, mound) is leant to the slope between them, so nothing hangs in the air at one end. Every plant keeps "
                 "a sheet's `margin` of clear pixels from the edge of its cell (a sixteenth of the cell, less two), so it "
                 "stays clear of the edge however small it is drawn.",
        "sheets": sheets, "plants": plants,
    }
    os.makedirs(os.path.join(args.out, "data", "maps", args.pack), exist_ok=True)
    with open(os.path.join(args.out, "data", "maps", args.pack, "sprites.json"), "w", encoding="utf-8") as out:
        json.dump(listing, out, indent="\t")
        out.write("\n")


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
