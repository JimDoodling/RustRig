"""Export cut controls, seats and clutter (panel_cut.py output) into the painted parts library as weld-on parts.

  python -I export_props.py <cut_dir> <project_dir>

- Steering (stats.controls "wheel" / "levers"): a rig drives only with one on it (Parts.controls_of).
- Seats (stats.seat): the driver sits on the one nearest the steering.
- Clutter (stats.clutter): decoration, a couple of kilos each; every piece on the two clutter sheets that is big
  enough to read.
Each row keeps its real size in metres (stats.size_m: the weld is drawn and picked at that size, not its whole cells)
and stats.weld_only (they're not grid parts, so presets needn't use them). Ids: pp_ctl_*, pp_chair_*, pp_bits_* (not pp_seat_*: the library's own seats use that);
earlier rows with those prefixes are replaced.
"""
import json
import os
import sys
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from art_util import glaze, resize_clean  # noqa: E402  (dark glass / holes for enclosed pure white)

cut, proj = sys.argv[1], sys.argv[2]
C = 200.0   # px per metre on the controls sheet
CONTROLS = [
    (0, "ctl_wheel_truck", "Truck Steering Wheel", "wheel"), (1, "ctl_wheel_column", "Column Steering Wheel", "wheel"),
    (4, "ctl_wheel_chain", "Chain Steering Wheel", "wheel"), (5, "ctl_wheel_ship", "Ship's Wheel", "wheel"),
    (6, "ctl_wheel_rally", "Rally Steering Wheel", "wheel"),
    (7, "ctl_levers_tank", "Tank Steering Levers", "levers"), (8, "ctl_levers_dozer", "Dozer Steering Levers", "levers"),
    (9, "ctl_levers_tall", "Tall Steering Levers", "levers"), (10, "ctl_levers_box", "Boxed Steering Levers", "levers"),
    (13, "ctl_levers_heavy", "Heavy Steering Levers", "levers"), (14, "ctl_levers_steel", "Steel Steering Levers", "levers"),
]
SEATS = [
    (11, "seat_gear_stick", "Gear Stick", False), (12, "seat_throttle", "Throttle Lever", False),
    (15, "seat_bucket", "Bucket Seat", True), (16, "seat_taped", "Taped-Up Seat", True), (17, "seat_tractor", "Tractor Seat", True),
    (18, "seat_office", "Office Chair", True), (19, "seat_camp", "Camp Chair", True), (20, "seat_kitchen", "Kitchen Chair", True),
    (21, "seat_bucket_dark", "Dark Bucket Seat", True), (22, "seat_stool", "Bar Stool", True), (23, "seat_bus", "Bus Seat", True),
    (24, "seat_crate_red", "Red Milk Crate", True), (25, "seat_crate_blue", "Blue Milk Crate", True),
    (26, "seat_crate_yellow", "Yellow Milk Crate", True), (27, "seat_crate_cushion", "Milk Crate with Cushion", True),
]
CLUTTER = [("clutter1", 190.0, 113), ("clutter2", 260.0, 158)]
MIN_PX = 900   # smaller pieces (lone bulbs, specks) are skipped
out_dir = os.path.join(proj, "art", "parts")
lib_path = os.path.join(out_dir, "library.json")
lib = json.load(open(lib_path, encoding="utf-8"))
lib["parts"] = [r for r in lib["parts"] if not r["id"].startswith(("pp_ctl_", "pp_chair_", "pp_bits_"))]


HEIGHT = {"ctl_wheel": 0.5, "ctl_levers": 0.6, "seat_gear_stick": 0.5, "seat_throttle": 0.4, "seat_bucket": 0.95,
          "seat_taped": 0.9, "seat_tractor": 0.8, "seat_office": 1.0, "seat_camp": 0.9, "seat_kitchen": 0.95,
          "seat_stool": 0.75, "seat_bus": 1.0, "seat_crate_cushion": 0.42, "seat_crate": 0.33}


def height_for(stem):
    for k in sorted(HEIGHT, key=len, reverse=True):
        if stem.startswith(k):
            return HEIGHT[k]
    return None


def add(src, pid, name, pxm, stats, mass, hp, mirror=False):
    im = glaze(Image.open(src).convert("RGBA"))
    if mirror:
        im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    hm_want = height_for(pid[3:].replace("chair_", "seat_"))
    if hm_want:
        pxm = im.height / hm_want
    wm, hm = im.width / pxm, im.height / pxm
    w, h = max(1, round(wm / 0.5 + 0.49)), max(1, round(hm / 0.5 + 0.49))   # cells it reaches into
    scale = min(1.0, 160.0 / max(im.width, im.height))                      # at most 160 px a side in the game
    resize_clean(im, (max(1, int(im.width * scale)), max(1, int(im.height * scale)))).save(os.path.join(out_dir, pid + ".png"))
    st = dict(stats)
    st["size_m"] = [round(wm, 3), round(hm, 3)]
    st["weld_only"] = True
    lib["parts"].append({"id": pid, "base": "block_1x1_scrap", "w": w, "h": h, "art": pid + ".png", "name": name,
                         "art_rect": [0, 0, w, h], "stats": st, "mass_kg": mass, "armor": 0, "hp": hp})


for i, stem, name, kind in CONTROLS:
    add(os.path.join(cut, "controls_%d.png" % i), "pp_" + stem, name, C, {"controls": kind}, 12.0, 40, mirror=(kind == "wheel"))
for i, stem, name, seat in SEATS:
    add(os.path.join(cut, "controls_%d.png" % i), "pp_chair_" + stem[5:], name, C, {"seat": True} if seat else {"clutter": True}, 14.0 if seat else 4.0, 30)
n = 0
for sheet, pxm, count in CLUTTER:
    for i in range(count):
        src = os.path.join(cut, "%s_%d.png" % (sheet, i))
        if not os.path.exists(src):
            continue
        im = Image.open(src)
        a = im.getchannel("A")
        if sum(1 for v in a.getdata() if v > 128) < MIN_PX:
            continue
        n += 1
        add(src, "pp_bits_%s_%d" % (sheet[-1], i), "Odds and Ends %d" % n, pxm, {"clutter": True}, 2.0, 10)
json.dump(lib, open(lib_path, "w", encoding="utf-8"), indent=1)
print(len(CONTROLS), "steering,", len(SEATS), "seats and levers,", n, "clutter")
