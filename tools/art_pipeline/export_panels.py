"""Export cut body panels (panel_cut.py output) into the painted parts library as weldable sheet-metal panels.

  python -I export_panels.py <cut_dir> <project_dir>

Each SPEC row: (sheet, index, id stem, name, px per metre on that sheet). The panel's real size comes from its pixel
size over px/m; its footprint is that in 0.5 m cells (at least 1), and the art is resized to fill the footprint at 64
px a cell. Rows go into art/parts/library.json as pp_panel_<stem> on the scrap armour plate's base, with a weight,
armour and HP for thin sheet metal (about 22 kg, 6 HP a square metre; 2 mm). Earlier pp_panel_ rows are replaced.
Body panels are weld parts (Structure group): weld them on anywhere over the rig, front layer to cover modules.
"""
import json
import os
import sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image

cut, proj = sys.argv[1], sys.argv[2]
D, Q, S = 140.0, 94.0, 118.0   # px per metre on the doors, quarter-panel and shell sheets (a sedan ~3.5 m long)
SPEC = [
    ("doors", 0, "door_pickup_rust", "Rusty Pickup Door", D),
    ("doors", 1, "door_sedan_pair", "Sedan Door Pair", D),
    ("doors", "1a", "door_sedan_rear", "Sedan Rear Door", D),
    ("doors", "1b", "door_sedan_front", "Sedan Front Door", D),
    ("doors", "9a", "door_police_rear", "Police Car Rear Door", D),
    ("doors", "9b", "door_police_front", "Police Car Front Door", D),
    ("shell", "3a", "door_van_rear_left", "Van Rear Door (left)", S),
    ("shell", "3b", "door_van_rear_right", "Van Rear Door (right)", S),
    ("doors", 2, "door_coupe_cream", "Cream Coupe Door", D),
    ("doors", 3, "door_semi_cab", "Semi Cab Door", D),
    ("doors", 4, "door_frame_stripped", "Stripped Door Frame", D),
    ("doors", 5, "door_military", "Military Truck Door", D),
    ("doors", 6, "door_van_white", "White Van Door", D),
    ("doors", 8, "door_olive", "Olive Sedan Door", D),
    ("doors", 9, "door_police_pair", "Police Car Doors", D),
    ("doors", 10, "door_wagon_wood", "Woodgrain Wagon Door", D),
    ("doors", 11, "door_taxi", "Taxi Door", D),
    ("doors", 12, "door_bus_folding", "Bus Folding Door", D),
    ("doors", 13, "door_rally", "Rally Car Door", D),
    ("doors", 14, "door_tractor", "Tractor Cab Door", D),
    ("doors", 15, "door_armored", "Armoured Truck Door", D),
    ("quarter", 0, "shell_sedan_red", "Red Sedan Body Side", Q),
    ("quarter", 1, "shell_sedan_rear", "Sedan Rear Half", Q),
    ("quarter", 2, "bed_pickup_rack", "Pickup Bed Side", Q),
    ("quarter", 3, "shell_fastback_teal", "Teal Fastback Body Side", Q),
    ("quarter", 4, "shell_hatch_cream", "Cream Hatchback Body Side", Q),
    ("quarter", 5, "shell_sedan_olive", "Olive Sedan Body Side", Q),
    ("quarter", 6, "shell_jeep_cab", "Jeep Cab Side", Q),
    ("quarter", 7, "shell_van", "Panel Van Body Side", Q),
    ("quarter", 8, "fender_truck_red", "Red Truck Fender", Q),
    ("quarter", 9, "shell_jeep_open", "Open Jeep Tub", Q),
    ("quarter", 10, "fender_red_front", "Red Front Quarter", Q),
    ("quarter", 11, "shell_coupe_teal", "Teal Coupe Body Side", Q),
    ("quarter", 12, "skirt_rocker", "Rocker Skirt", Q),
    ("quarter", 13, "panel_riveted", "Riveted Side Panel", Q),
    ("quarter", 14, "panel_corrugated", "Corrugated Cargo Panel", Q),
    ("shell", 0, "fender_sports_front", "Sports Car Front Quarter", S),
    ("shell", 2, "bed_pickup_side", "Pickup Bed Quarter", S),
    ("shell", 4, "side_school_bus", "School Bus Side", 86.0),
    ("shell", 5, "flare_wheel_arch", "Wheel Arch Flare", S),
    ("shell", 6, "side_box_cab", "Box Truck Cab Side", S),
    ("shell", 7, "fender_long_front", "Long Front Fender", S),
    ("shell", 8, "shell_sports_rear", "Sports Car Rear Quarter", S),
    ("shell", 9, "fender_truck_front", "Truck Front Clip", S),
    ("shell", 11, "shell_suv_long", "Long SUV Body Side", 140.0),
    ("shell", 12, "quarter_plain", "Plain Rear Quarter", S),
    ("shell", 13, "bed_flatbed_side", "Slatted Bed Side", S),
]
PX = 64


from art_util import glaze, windows, resize_clean  # noqa: E402

out_dir = os.path.join(proj, "art", "parts")
lib_path = os.path.join(out_dir, "library.json")
lib = json.load(open(lib_path, encoding="utf-8"))
lib["parts"] = [r for r in lib["parts"] if not r["id"].startswith("pp_panel_")]
for sheet, i, stem, name, pxm in SPEC:
    src = os.path.join(cut, "%s_%s.png" % (sheet, i))
    im, glass = windows(Image.open(src).convert("RGBA"))
    wm, hm = im.width / pxm, im.height / pxm
    w, h = max(1, round(wm / 0.5)), max(1, round(hm / 0.5))
    pid = "pp_panel_" + stem
    resize_clean(im, (w * PX, h * PX)).save(os.path.join(out_dir, pid + ".png"))
    st = {"body_panel": True}
    if glass is not None:
        resize_clean(glass, (w * PX, h * PX)).save(os.path.join(out_dir, pid + "_win.png"))
        st["window"] = pid + "_win.png"
    elif os.path.exists(os.path.join(out_dir, pid + "_win.png")):
        os.remove(os.path.join(out_dir, pid + "_win.png"))
    area = wm * hm
    lib["parts"].append({"id": pid, "base": "armor_plate_2x1_scrap", "w": w, "h": h, "art": pid + ".png", "name": name,
                         "art_rect": [0, 0, w, h], "stats": st,
                         "mass_kg": round(22.0 * area, 1), "armor": 2, "hp": max(20, round(60.0 * area))})
    print(pid, w, "x", h, "cells", "%.1f x %.1f m" % (wm, hm))
json.dump(lib, open(lib_path, "w", encoding="utf-8"), indent=1)
print(len(SPEC), "panels")
