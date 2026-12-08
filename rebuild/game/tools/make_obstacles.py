#!/usr/bin/env python3
"""Writes data/obstacles.json: the obstacles the game comes with (none in use until the player turns it on).

Most are real obstacles side on, from Muse's point lists (tools/obstacle_profiles.csv, a copy of the
muse-bridge outbox file 2026-12-08-obstacle-profiles-side-on-points.csv: sizes from its catalogue of track
obstacles, shapes estimated from photos). A few are made here by formula. A starter's id is under 0 and
never changes: the game adds the starters a player has not been offered yet to the player's own list by
id (Obstacles.load_file), so do not renumber them. Add new ones at the end.

    python3 tools/make_obstacles.py        (from rebuild/game)
"""
import csv
import json
import math
import os

N = 48
APART = 6   # each starter comes this many times as far apart as its `every` below says: with thirty in use at once
            # the first spacing put one every 25 m (Jim, 2026-12-08: "too busy, less often please"). `every_was` is
            # that first spacing: a player's list from before takes the new one for each starter still at the old
            # (Obstacles.load_file, STARTERS_AT)


def ss(a, b, x):
    t = min(max((x - a) / (b - a), 0.0), 1.0)
    return t * t * (3.0 - 2.0 * t)


def lumps(seed, count, sharp=1.0):
    """A row of `count` uneven lumps from 0 to 1 high, the same every time for a seed."""
    def chance(n):
        n = (n * 2654435761 + seed * 40503) & 0xffffffff
        n ^= n >> 15
        n = (n * 2246822519) & 0xffffffff
        n ^= n >> 13
        return (n & 0xffff) / 65535.0

    def high(t):
        at = t * count
        cell = int(min(at, count - 1e-9))
        inside = at - cell
        middle = 0.3 + 0.4 * chance(cell * 3)
        tall = 0.45 + 0.55 * chance(cell * 3 + 1)
        side = inside / middle if inside < middle else (1.0 - inside) / (1.0 - middle)
        return tall * ss(0.0, 1.0, side) ** sharp
    return high


KINDS = []
HERE = os.path.dirname(os.path.abspath(__file__))
PROFILES = {}
with open(os.path.join(HERE, "obstacle_profiles.csv"), encoding="utf-8") as file:
    for row in csv.DictReader(file):
        PROFILES.setdefault(row["obstacle"], {"material": row["material"], "points": []})["points"].append((float(row["along_m"]), float(row["height_m"])))

EVERYWHERE_BUT = ("track",)
WET_OR_LOOSE = ("track", "sand", "dunes", "mud")   # where there is no rock to show
ONLY_SNOW = ("track", "dirt", "sand", "mud", "rock", "dunes")
ONLY_SAND = ("track", "dirt", "mud", "rock", "ice", "dunes")
ONLY_MUD = ("track", "dirt", "sand", "rock", "ice", "dunes")
SOFT_GROUND = ("track", "dunes", "ice", "rock")    # earth that holds a hole
OWN_SOIL = ("red_dirt", "loam")                    # drawn in these, an obstacle is of whatever ground it lies on


def add(name, length, tall, shape, every=400, size=(0.7, 1.3), soil="", soil_m=0.2, flips=True, not_on=EVERYWHERE_BUT, not_in=()):
    heights = [round(max(-1.0, min(1.0, shape(n / N))), 3) for n in range(N + 1)]
    heights[0] = heights[-1] = 0.0
    KINDS.append({"id": -(len(KINDS) + 1), "name": name, "on": False, "length": length, "tall": tall, "shape": heights,
                  "every_m": every * APART, "every_was": every, "size": list(size), "flips": flips, "not_on": list(not_on), "not_in": list(not_in),
                  "soil": soil, "soil_m": soil_m})


def real(name, profile, soil=None, **rules):
    """One of the profiles: its points read across at N even steps, its soil the profile's own unless said."""
    points = PROFILES[profile]["points"]
    length = points[-1][0] - points[0][0]
    tall = max(0.1, math.ceil(max(abs(high) for _, high in points) * 20.0 - 1e-9) / 20.0)

    def shape(t):
        x = points[0][0] + t * length
        for (x0, y0), (x1, y1) in zip(points, points[1:]):
            if x <= x1:
                return (y0 + (y1 - y0) * (x - x0) / (x1 - x0) if x1 > x0 else y1) / tall
        return points[-1][1] / tall
    material = PROFILES[profile]["material"]
    add(name, length, tall, shape, soil=("" if material in OWN_SOIL else material) if soil is None else soil, **rules)


# The first five keep the names they had before the starters had ids of their own.
real("Washout", "Washout across the track", every=500)
real("Rock step", "Rock step", every=400, soil_m=0.3, not_on=WET_OR_LOOSE)
add("Mud hole", 12.0, 0.5, lambda t: -0.7 * ss(0.03, 0.3, t) * (1 - ss(0.7, 0.97, t)), every=800, soil="mud", soil_m=0.4)
add("Mound", 7.0, 0.8, lambda t: 0.9 * math.sin(math.pi * t) ** 2 * (1 - 0.25 * math.sin(2 * math.pi * t)), every=350)
add("Cross ruts", 6.0, 0.4, lambda t: -0.8 * ss(0.0, 0.08, t) * (1 - ss(0.92, 1.0, t)) * (0.5 - 0.5 * math.cos(2 * math.pi * 3 * t)) * (0.7 + 0.3 * math.sin(5 * t)), every=250)
# washed and cut ground
real("Deep washout", "Deep washout gully", every=2500, size=(0.6, 1.0), not_on=("track", "dunes", "ice"))
real("Gully", "Gully crossing", every=900, not_on=("track", "dunes", "ice"))
real("Whoa-boy", "Whoa-boy / spoon drain", every=400, flips=False, not_on=("track", "dunes", "ice"))
real("Pothole", "Pothole", every=80, size=(0.6, 1.5), not_on=("track", "dunes", "sand", "ice"))
real("Creek bank drop", "Creek bank drop", every=1500, soil_m=0.25, not_on=("track", "dunes", "ice", "sand"))
real("Dry riverbed", "Dry riverbed crossing", every=2500, soil_m=0.5, not_on=("track", "dunes", "ice", "mud"))
real("Soil crack", "Soil crack (black-soil plain)", every=600, not_on=("track", "sand", "dunes", "rock", "ice"))
real("Wombat hole", "Wombat hole (collapsed burrow)", every=1500, size=(0.7, 1.2), not_on=SOFT_GROUND, not_in=("north_america", "hawaii"))
# rock
real("Tall rock ledge", "Tall rock ledge", every=2500, size=(0.6, 1.0), soil_m=0.4, not_on=WET_OR_LOOSE)
real("Boulder", "Single boulder", every=600, size=(0.45, 0.9), not_on=WET_OR_LOOSE)   # (bigger, the starting buggy hangs up on it)
real("Boulder field", "Boulder field", every=1500, not_on=WET_OR_LOOSE)
real("Rock garden", "Rock garden", every=2000, not_on=WET_OR_LOOSE)
add("Rockfall", 10.0, 0.6, lumps(7, 7), every=1500, soil="rock", soil_m=0.15, not_on=WET_OR_LOOSE)
real("Lava ridge", "Lava ridge (a'a clinker)", every=700, soil_m=0.3, not_on=WET_OR_LOOSE, not_in=("australia", "north_america"))
# mud
real("Bog hole", "Bog hole", every=900, soil_m=0.5, not_on=SOFT_GROUND)
real("Deep ruts", "Deep ruts (mud)", every=1200, soil_m=0.3, not_on=SOFT_GROUND)
real("Deep mud", "Deep mud section", every=2500, soil_m=0.45, not_on=SOFT_GROUND)
real("Dug mud hole", "Dug mud hole (spinning tyres)", every=1500, soil_m=0.4, flips=False, not_on=SOFT_GROUND)
real("Salt crust break", "Salt crust break-through", every=1200, soil_m=0.5, not_on=ONLY_MUD)
# sand and dust
real("Soft sand bowl", "Soft sand bowl", every=800, soil_m=0.4, not_on=("track", "mud", "ice", "rock"))
real("Sand drift", "Sand drift across the road", every=900, soil_m=0.1, not_on=("track", "mud", "ice", "dunes"))
real("Beach exit bank", "Beach exit bank", every=600, soil_m=0.3, not_on=ONLY_SAND)
real("Bulldust hole", "Bulldust hole", soil="dry_sand", every=700, soil_m=0.35, not_on=("track", "dunes", "ice", "rock", "mud"), not_in=("north_america", "hawaii"))
real("Whoops", "Whoops", every=1200, not_on=("track", "rock", "ice", "mud"))
# snow and ice
real("Snow drift", "Snow drift across the road", every=500, soil_m=0.1, not_on=ONLY_SNOW)
real("Frozen creek", "Frozen creek crossing (ice sheet)", every=1500, soil_m=0.3, not_on=ONLY_SNOW)
add("Frost heaves", 24.0, 0.25, lambda t: ss(0.0, 0.08, t) * (1 - ss(0.92, 1.0, t)) * (0.5 - 0.5 * math.cos(2 * math.pi * 3 * t)) * (0.6 + 0.4 * math.sin(7 * t) ** 2), every=1500, not_on=("track", "sand", "dunes", "rock", "mud"), not_in=("australia", "hawaii"))

about = ("Obstacles to start from: none is in use until the player turns it on in the game (F3 on a drive). The player's own are kept in "
         "obstacles.json beside the game, and take in any of these they have not been offered yet. Written by tools/make_obstacles.py: change them there. "
         "shape: heights from -1 to 1, shares of `tall`, evenly spaced along `length`.")
with open(os.path.join(HERE, "..", "data", "obstacles.json"), "w") as file:
    json.dump({"about": about, "kinds": KINDS, "placed": []}, file, indent="\t")
for kind in KINDS:
    steepest = max(abs(kind["shape"][n + 1] - kind["shape"][n]) * kind["tall"] / (kind["length"] / N) for n in range(N))
    print("%3d  %-16s %5.1f m long, %+.2f to %+.2f m, steepest about %2.0f degrees, %s" % (kind["id"], kind["name"], kind["length"], min(kind["shape"]) * kind["tall"],
          max(kind["shape"]) * kind["tall"], math.degrees(math.atan(steepest)), kind["soil"] or "the ground's own soil"))
