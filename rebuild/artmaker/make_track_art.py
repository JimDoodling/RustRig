#!/usr/bin/env python3
"""The crawler track's own pictures, painted in the manner of the other parts (make_side_parts.py's Side: dark
lines round each piece, rusty steel lit from above, brushwork in it). Read by scripts/view/track_art.gd,
track_wheel_art.gd and idler_arm_art.gd from art/parts/tracks; the game draws them in code if one is missing.

  sprocket_<part>_<links>.png   the drive sprocket for each sprocket part and each kind of track: one tooth for
                                every link round it, the teeth reaching out to the pins in the middle of the links.
  idler_<part>.png              each idler: a steel wheel in two halves either side of the guide horns.
  roller_<part>.png             a return roller.
  link_<links>.png              one link of each kind of track, as seen from the side, a little more than a pitch
                                wide with the link in the middle: its guide horn up (inside the loop), the shoe
                                with its wheel path on top, the end connector over the pins at its right end, the
                                bar (or rubber pad, or lug) below (on the ground).
  pod_frame_<pod>.png           a track pod's frame (track_pods shelf), the hub where TrackPods.frame_corner says:
                                the triangle from the hub's adapter down to the corner idlers' axles, the lower
                                rail and the bogie rockers. Its sprocket, idlers, bogie wheels and band are
                                sprocket_<pod>_<pod>.png, idler_<pod>.png, roller_<pod>.png and link_<pod>.png.
  idler_arm.png, adjuster.png   the idler's crank arm (pivot at the left, idler at the right) and the barrel of
                                its track adjuster.

  python3 make_track_art.py --game ../game [--look sheet.png]
"""
import argparse
import json
import math
import os

import numpy as np
from PIL import Image

from make_side_parts import Side, STEEL, DARK_STEEL, BRIGHT, LINE

PX_PER_M = 400.0       # pictures are painted at this many pixels a metre (the game scales them)
RUBBER = (34, 31, 30)
PATH = (132, 124, 116)  # a wheel path polished by the road wheels
HOLE = (24, 18, 16)


def _ring(side, cx, cy, points, tone, **how):
    side.shape(points, tone, **how)


def sprocket(radius: float, teeth: int, thick: float) -> Image.Image:
    tips = radius + 0.5 * thick
    size = 2.0 * tips + 0.02
    side = Side(size, size, PX_PER_M, seed=31 + teeth)
    c = size / 2.0
    root = radius * 0.86
    points = []
    for k in range(teeth):
        a = 2.0 * math.pi * k / teeth
        w = 2.0 * math.pi / teeth
        for at, r in ((a - w * 0.5, root), (a - w * 0.22, tips - 0.004), (a - w * 0.08, tips), (a + w * 0.08, tips), (a + w * 0.22, tips - 0.004)):
            points.append((c + r * math.cos(at), c + r * math.sin(at)))
    across, down = (side.x - c) / tips, (side.y - c) / tips
    side.shape(points, STEEL, light=1.05 - 0.12 * down - 0.05 * across, rust=0.55)
    side.disc(c, c, radius * 0.8, DARK_STEEL, dome=0.12, rust=0.45)                 # the web
    side.disc(c, c, radius * 0.72, STEEL, dome=0.1, rust=0.5, line=0.6)
    for k in range(6):                                                                # lightening holes in the web
        a = 2.0 * math.pi * k / 6
        side.disc(c + radius * 0.48 * math.cos(a), c + radius * 0.48 * math.sin(a), radius * 0.11, HOLE, dome=0.0, rust=0.0, line=0.8)
    side.disc(c, c, radius * 0.27, DARK_STEEL, dome=0.25, rust=0.35)                 # the hub
    for k in range(8):
        a = 2.0 * math.pi * k / 8
        side.disc(c + radius * 0.19 * math.cos(a), c + radius * 0.19 * math.sin(a), radius * 0.028, BRIGHT, dome=0.5, rust=0.2, line=0.7)
    side.disc(c, c, radius * 0.08, BRIGHT, dome=0.5, rust=0.2, line=0.8)
    return side.done()


def idler(radius: float) -> Image.Image:
    size = 2.0 * radius + 0.02
    side = Side(size, size, PX_PER_M, seed=41)
    c = size / 2.0
    side.disc(c, c, radius, STEEL, dome=0.15, rust=0.3)                                # the rim the links run on
    side.disc(c, c, radius * 0.86, DARK_STEEL, dome=0.12, rust=0.25, line=0.8)       # the dish
    for k in range(5):
        a = 2.0 * math.pi * (k + 0.5) / 5
        side.disc(c + radius * 0.52 * math.cos(a), c + radius * 0.52 * math.sin(a), radius * 0.16, HOLE, dome=0.0, rust=0.0, line=0.8)
    side.disc(c, c, radius * 0.28, STEEL, dome=0.3, rust=0.4)
    for k in range(6):
        a = 2.0 * math.pi * k / 6
        side.disc(c + radius * 0.19 * math.cos(a), c + radius * 0.19 * math.sin(a), radius * 0.03, BRIGHT, dome=0.5, rust=0.2, line=0.7)
    side.disc(c, c, radius * 0.09, BRIGHT, dome=0.5, rust=0.2, line=0.8)
    return side.done()


def roller(radius: float) -> Image.Image:
    size = 2.0 * radius + 0.02
    side = Side(size, size, PX_PER_M, seed=43)
    c = size / 2.0
    side.disc(c, c, radius, RUBBER, dome=0.2, rust=0.0)                                # its rubber tyre
    side.disc(c, c, radius * 0.66, STEEL, dome=0.25, rust=0.45, line=0.8)
    side.disc(c, c, radius * 0.25, BRIGHT, dome=0.5, rust=0.2, line=0.8)
    return side.done()


def idler_arm() -> Image.Image:
    """0.6 m between the pivot (0.08 m from the left) and the idler's axle (0.08 m from the right), 0.16 m tall."""
    side = Side(0.76, 0.16, PX_PER_M, seed=47)
    side.rod([(0.08, 0.08), (0.68, 0.08)], 0.075, STEEL, rust=0.5)
    side.box(0.18, 0.06, 0.58, 0.1, DARK_STEEL, round_by=0.01, rust=0.45, line=0.7)   # the web cast into it
    side.disc(0.08, 0.08, 0.065, STEEL, dome=0.3, rust=0.45)                           # the boss on the pivot
    side.disc(0.08, 0.08, 0.025, BRIGHT, dome=0.5, rust=0.2, line=0.8)
    side.disc(0.68, 0.08, 0.06, STEEL, dome=0.3, rust=0.45)                            # the boss the idler turns in
    side.disc(0.38, 0.08, 0.018, BRIGHT, dome=0.5, rust=0.2, line=0.8)                 # where the adjuster pushes
    return side.done()


def adjuster() -> Image.Image:
    """The adjuster's barrel, 0.3 m long and 0.1 m across, its mounting eye at the left."""
    side = Side(0.34, 0.12, PX_PER_M, seed=53)
    side.disc(0.04, 0.06, 0.03, STEEL, dome=0.3, rust=0.4)
    side.box(0.05, 0.015, 0.3, 0.105, DARK_STEEL, round_by=0.012, rust=0.45)
    side.box(0.27, 0.01, 0.31, 0.11, STEEL, round_by=0.008, rust=0.4)                # its end cap
    side.box(0.13, 0.0, 0.15, 0.02, BRIGHT, rust=0.2, line=0.7)                       # the grease nipple
    side.disc(0.04, 0.06, 0.012, HOLE, dome=0.0, rust=0.0, line=0.6)
    return side.done()


POD_MARGIN = 0.06   # m of picture round a pod frame's wheel axles and hub, and the sprocket's radius more (TrackPods.frame_corner)
POD_PAINT = (78, 82, 84)   # the pods' frames come painted, a dark grey gone to rust at the edges


def pod_frame(pod: dict) -> Image.Image:
    """The frame of a track pod, the pod level: the hub at (m - least x, m + highest y) of the picture, m = POD_MARGIN
    and the sprocket's radius."""
    wheels = pod["wheels"]
    xs = [w[0] for w in wheels] + [0.0]
    ys = [w[1] for w in wheels] + [0.0]
    left, right, top, low = min(xs), max(xs), max(ys), min(ys)
    m = POD_MARGIN + pod["sprocket_radius"]
    side = Side(right - left + 2 * m, top - low + 2 * m, PX_PER_M, seed=71 + len(wheels))
    def at(x, y):   # pod metres (y up) to picture metres (y down)
        return (x - left + m, top - y + m)
    corners = sorted(wheels, key=lambda w: w[0])
    front, back = corners[-1], corners[0]
    bogies = [w for w in wheels if w is not front and w is not back]
    hub = at(0.0, 0.0)
    rs = pod["sprocket_radius"]
    beam = 0.05 + 0.08 * rs
    # the triangle: two legs from the hub's housing down to the corner axles, and a lower rail between them
    rail_y = (front[1] + back[1]) / 2.0 + 0.25 * (min(w[1] for w in bogies) - front[1]) if bogies else front[1]
    plate = [at(-rs * 0.55, rs * 0.2), at(rs * 0.55, rs * 0.2), at(front[0], front[1] + beam * 0.5), at(front[0], front[1] - beam * 0.5),
             at(back[0], back[1] - beam * 0.5), at(back[0], back[1] + beam * 0.5)]
    side.shape(plate, POD_PAINT, rust=0.35, light=1.12 - 0.3 * (side.y - hub[1]) / max(top - low, 0.1))
    # lightening holes cut in the plate
    for f in (0.36, 0.64):
        hx = back[0] + (front[0] - back[0]) * f
        side.disc(*at(hx * 0.8, front[1] * 0.42), rs * 0.28, HOLE, dome=0.0, rust=0.0, line=0.8)
    side.rod([at(back[0], back[1]), at(0.0, 0.0), at(front[0], front[1])], beam, POD_PAINT, rust=0.4)       # the legs
    side.rod([at(back[0], back[1]), at(front[0], front[1])], beam * 0.8, DARK_STEEL, rust=0.45)              # the lower rail
    # the bogie rockers: a short beam on a pivot under the rail, a wheel at each end (one wheel: on a stub)
    pairs = [bogies[k:k + 2] for k in range(0, len(bogies), 2)]
    for pair in pairs:
        mid_x = sum(w[0] for w in pair) / len(pair)
        pivot = at(mid_x, rail_y)
        ends = [at(w[0], w[1]) for w in pair]
        side.rod([ends[0], pivot] + ([ends[1]] if len(ends) > 1 else []), beam * 0.7, STEEL, rust=0.5)
        side.disc(*pivot, beam * 0.55, DARK_STEEL, dome=0.3, rust=0.4)
        side.disc(*pivot, beam * 0.22, BRIGHT, dome=0.5, rust=0.2, line=0.7)
    for w in (front, back) + tuple(bogies):   # the axle bosses
        side.disc(*at(w[0], w[1]), beam * 0.5, STEEL, dome=0.3, rust=0.4)
    # the tensioner on the front leg: a screw barrel pushing the front idler out
    a, b = at(front[0] * 0.45, front[1] * 0.45), at(front[0] * 0.8, front[1] * 0.8)
    side.rod([a, b], beam * 0.45, BRIGHT, rust=0.25, line=0.8)
    # the housing the sprocket turns on, about the hub
    side.disc(hub[0], hub[1], rs * 0.6, POD_PAINT, dome=0.2, rust=0.4)
    return side.done()


def link(entry: dict) -> Image.Image:
    pitch, thick, grouser = entry["pitch"], entry["thickness"], max(entry["grouser"], 0.004)
    guide = entry.get("guide", 0.1)
    rubber = entry["rubber"]
    margin = 0.15 * pitch
    wide = pitch + 2.0 * margin
    tall = guide + thick + grouser + 0.02
    side = Side(wide, tall, PX_PER_M, seed=61 + int(pitch * 1000))
    mid = wide / 2.0
    top = 0.01 + guide                     # the inside face, where the wheels run
    under = top + thick                    # the outside face
    half = pitch / 2.0
    if rubber >= 0.99:   # an endless rubber band: a stretch of it with its lug below and its guide lug above
        side.box(0.0, top, wide, under, RUBBER, rust=0.0, line=0.0)
        side.shape([(mid - half * 0.3, top + 0.002), (mid + half * 0.3, top + 0.002), (mid + half * 0.18, 0.01), (mid - half * 0.18, 0.01)], RUBBER, rust=0.0, light=1.15 - 0.3 * (side.y - 0.01) / guide)
        side.shape([(mid - half * 0.45, under - 0.002), (mid + half * 0.45, under - 0.002), (mid + half * 0.3, under + grouser), (mid - half * 0.3, under + grouser)], RUBBER, rust=0.0)
        return side.done()
    # the guide horn, up into the loop from the middle of the shoe
    side.shape([(mid - half * 0.42, top + 0.004), (mid + half * 0.42, top + 0.004), (mid + half * 0.24, 0.012), (mid - half * 0.24, 0.012)], STEEL, rust=0.55,
            light=1.2 - 0.35 * (side.y - 0.01) / guide)
    # the shoe
    side.box(mid - half * 0.92, top, mid + half * 0.92, under, STEEL, round_by=0.004, rust=0.5)
    side.box(mid - half * 0.88, top + 0.002, mid + half * 0.88, top + 0.2 * thick, PATH, rust=0.15, line=0.0)   # the wheel path
    if rubber > 0.5:   # a rubber pad bolted under it
        side.box(mid - half * 0.86, under - 0.002, mid + half * 0.86, under + grouser + 0.006, RUBBER, round_by=0.004, rust=0.0)
    else:              # its bar across
        side.shape([(mid - pitch * 0.13, under - 0.002), (mid + pitch * 0.13, under - 0.002), (mid + pitch * 0.07, under + grouser), (mid - pitch * 0.07, under + grouser)], STEEL, rust=0.55)
    # the end connector over the pins where it joins the next link
    side.disc(mid + half, top + thick * 0.5, thick * 0.34, DARK_STEEL, dome=0.3, rust=0.4)
    side.disc(mid + half, top + thick * 0.5, thick * 0.13, BRIGHT, dome=0.5, rust=0.2, line=0.7)
    return side.done()


if __name__ == "__main__":
    args = argparse.ArgumentParser()
    args.add_argument("--game", default="../game")
    args.add_argument("--look", default="")
    chosen = args.parse_args()
    with open(os.path.join(chosen.game, "data/parts.json")) as f:
        parts = json.load(f)
    shelf = parts["track_links"]
    made = {}
    for pid, part in parts["parts"].items():
        if "track" not in part:
            continue
        role, radius = part["track"]["role"], part["track"]["radius"]
        if role == "sprocket":
            for lid, entry in shelf.items():
                teeth = max(6, round(2.0 * math.pi * (radius + 0.5 * entry["thickness"]) / entry["pitch"]))
                made[f"sprocket_{pid}_{lid}.png"] = sprocket(radius, teeth, entry["thickness"])
        elif role == "idler":
            made[f"idler_{pid}.png"] = idler(radius)
        else:
            made[f"roller_{pid}.png"] = roller(radius)
    for lid, entry in shelf.items():
        made[f"link_{lid}.png"] = link(entry)
    for pid, pod in parts.get("track_pods", {}).items():
        if pid == "about":
            continue
        belt = pod["belt"]
        rs = pod["sprocket_radius"]
        teeth = max(6, round(2.0 * math.pi * (rs + 0.5 * belt["thickness"]) / belt["pitch"]))
        made[f"sprocket_{pid}_{pid}.png"] = sprocket(rs, teeth, belt["thickness"])
        corners = sorted(pod["wheels"], key=lambda w: w[0])
        made[f"idler_{pid}.png"] = idler(corners[0][2])
        made[f"roller_{pid}.png"] = roller(min(w[2] for w in pod["wheels"]))
        made[f"link_{pid}.png"] = link(belt)
        made[f"pod_frame_{pid}.png"] = pod_frame(pod)
    made["idler_arm.png"] = idler_arm()
    made["adjuster.png"] = adjuster()
    out = os.path.join(chosen.game, "art/parts/tracks")
    os.makedirs(out, exist_ok=True)
    for name, picture in made.items():
        picture.save(os.path.join(out, name))
        print(name, picture.size)
    if chosen.look:
        sheet = Image.new("RGBA", (1800, 900), (60, 66, 80, 255))
        x, y, row = 10, 10, 0
        for picture in made.values():
            if x + picture.width > 1790:
                x, y, row = 10, y + row + 10, 0
            sheet.alpha_composite(picture, (x, y))
            x += picture.width + 10
            row = max(row, picture.height)
        sheet.convert("RGB").save(chosen.look, quality=92)
