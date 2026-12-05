"""Heavy-duty automatic transmission that bolts onto the big-block V8 (build_v8.py), rendered as a RustRig sprite.

  python build_trans.py <parts.json> <out_dir> [--samples N] [--size PX] [--variant stock|blown] [--save]

Builds the V8 from build_v8.py first (so the camera and the bellhousing face line up exactly), adds the
transmission from parts.json["transmission"], then renders three images in the same frame: the engine alone,
the transmission alone and both together. trans_sprite.py turns them into the game sprite and its anchor.
"""
import bpy, json, math, os, sys
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = open(os.path.join(HERE, "build_v8.py")).read()
CUT = "# ---------------------------------------------------------------- light, camera, render"
exec(compile(SRC[:SRC.index(CUT)], "build_v8.py", "exec"))   # the engine, the materials and the shape helpers

T = P["transmission"]
# oily, grimy cast aluminium: the case weeps fluid and the road dust sticks to it
M["trans_alu"] = weathered("trans_alu", (0.34, 0.32, 0.29), rust_amt=0.4, dust_amt=0.7, metal=0.3, rough=0.6, rust_col=(0.09, 0.065, 0.04), scale=11)


def cone(name, sec, x0, x1, r0, r1, mat, verts=48, bevel=0.004):
    """A cone along x from x0 (radius r0) to x1 (radius r1)."""
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r0, radius2=r1, depth=abs(x1 - x0), location=((x0 + x1) / 2, 0, 0),
                                    rotation=(0, math.pi / 2 if x1 > x0 else -math.pi / 2, 0))
    ob = bpy.context.active_object; ob.name = name
    return link(finish(ob, mat, bevel), sec)


def t_bell():
    b = T["bell"]
    cone("bellhousing", "trans", b["x"][1] - 0.012, b["x"][0], b["r_face"], b["r_back"], M["trans_alu"], bevel=0.01)
    cyl("bell_flange", "trans", (b["x"][1] - 0.008, 0, 0), b["flange_r"], 0.016, M["trans_alu"], "x", verts=64, bevel=0.004)
    for k in range(b["bolts"]):
        a = 2 * math.pi * (k + 0.5) / b["bolts"]
        cyl(f"bell_bolt_{k}", "trans", (b["x"][1] - 0.02, b["flange_r"] * 0.93 * math.cos(a), b["flange_r"] * 0.93 * math.sin(a)), 0.011, 0.014, M["steel"], "x", verts=6)
    # cast stiffening ribs fanning back along the bell, and the flexplate inspection cover underneath
    for k, a in enumerate((-50, -20, 20, 50, 160, 200)):
        r = math.radians(a)
        box(f"bell_rib_{k}", "trans", ((b["x"][0] + b["x"][1]) / 2, 0.2 * math.sin(r), 0.2 * math.cos(r)), (b["x"][1] - b["x"][0] - 0.03, 0.012, 0.03), M["trans_alu"], 0.004, (r, math.atan2(b["r_face"] - b["r_back"], b["x"][1] - b["x"][0]) * (-1 if math.cos(r) > 0 else 1), 0))
    box("inspection_cover", "trans", (-0.06, 0, -0.2), (0.1, 0.2, 0.03), M["steel"], 0.008)


def t_case():
    c = T["case"]; x0, x1 = c["x"]
    body = box("case", "trans", ((x0 + x1) / 2, 0, c["z"]), (x1 - x0, c["w"], c["h"]), M["trans_alu"], 0.07)
    body.modifiers["bevel"].segments = 6
    for k in range(c["ribs"]):
        x = x0 + 0.04 + k * (x1 - x0 - 0.08) / max(1, c["ribs"] - 1)
        b = box(f"case_rib_{k}", "trans", (x, 0, c["z"]), (0.014, c["w"] + 0.016, c["h"] + 0.016), M["trans_alu"], 0.07)
        b.modifiers["bevel"].segments = 6
    # the shift lever and its linkage on the near side, the speedo drive at the back
    box("shift_lever", "trans", (x0 + 0.12, -c["w"] / 2 - 0.012, c["z"] - 0.03), (0.02, 0.012, 0.1), M["steel"], 0.003, (0, math.radians(20), 0))
    tube("shift_rod", "trans", [(x0 + 0.1, -c["w"] / 2 - 0.02, c["z"] - 0.07), (x0 + 0.3, -c["w"] / 2 - 0.03, c["z"] - 0.09), (x1 + 0.05, -c["w"] / 2 - 0.035, c["z"] - 0.06)], 0.005, M["steel"])
    cyl("speedo_drive", "trans", (x0 + 0.03, -c["w"] / 2 - 0.01, c["z"] - 0.05), 0.016, 0.04, M["trans_alu"], "y", verts=12)
    md = T["modulator"]
    cyl("modulator", "trans", (md["x"], -c["w"] / 2 - md["len"] / 2, md["z"]), md["r"], md["len"], M["steel"], "y", verts=20)
    tube("vacuum_line", "trans", [(md["x"], -c["w"] / 2 - md["len"], md["z"]), (md["x"] + 0.2, -0.2, 0.02), (0.1, -0.12, 0.3)], 0.004, M["rubber"])


def t_pan():
    p = T["pan"]; x0, x1 = p["x"]; z0, z1 = p["z"]
    pan = box("pan", "trans", ((x0 + x1) / 2, 0, (z0 + z1) / 2), (x1 - x0, p["w"] - 0.02, z1 - z0), M["steel"], 0.02)
    box("pan_lip", "trans", ((x0 + x1) / 2, 0, z1 - 0.004), (x1 - x0 + 0.03, p["w"] + 0.01, 0.01), M["steel"], 0.003)
    for k in range(p["bolts"]):
        x = x0 + 0.005 + k * (x1 - x0 - 0.01) / (p["bolts"] - 1)
        cyl(f"pan_bolt_{k}", "trans", (x, -p["w"] / 2 - 0.002, z1 - 0.004), 0.008, 0.012, M["steel"], "y", verts=6)
    box("drain_plug", "trans", (x0 + 0.08, 0, z0 - 0.006), (0.025, 0.025, 0.012), M["steel"], 0.003)


def t_tail():
    t = T["tail"]
    cone("tail_housing", "trans", t["x"][1], t["x"][0], t["r_front"], t["r_back"], M["trans_alu"], bevel=0.006)
    cyl("tail_seal", "trans", (t["x"][0] - 0.01, 0, 0), t["r_back"] + 0.006, 0.02, M["trans_alu"], "x", verts=32)
    m = T["mount"]
    box("trans_mount", "trans", (m["x"], 0, m["z"]), tuple(m["size"]), M["rubber"], 0.01)
    box("crossmember_pad", "trans", (m["x"], 0, m["z"] - m["size"][2] / 2 - 0.012), (m["size"][0] + 0.04, m["size"][1] + 0.04, 0.016), M["iron"], 0.004)
    y = T["yoke"]
    cyl("slip_yoke", "trans", ((y["x"][0] + y["x"][1]) / 2, 0, 0), y["r"], y["x"][1] - y["x"][0], M["steel"], "x", verts=24)
    for s in (-1, 1):
        box(f"yoke_ear_{s}", "trans", (y["x"][0] - 0.012, s * 0.03, 0), (0.035, 0.012, 0.05), M["steel"], 0.006)


def t_lines():
    d = T["dipstick"]
    tube("dipstick_tube", "trans", [tuple(v) for v in d], 0.007, M["steel"])
    cyl("dipstick_handle", "trans", (d[-1][0] + 0.01, d[-1][1], d[-1][2] + 0.02), 0.014, 0.008, M["wire_red"], "y", verts=16)
    c = T["cooler_lines"]
    for k, z in enumerate(c["z"]):
        tube(f"cooler_line_{k}", "trans", [(c["from_x"], c["y"] - 0.01 * k, z), ((c["from_x"] + c["to_x"]) / 2, c["y"] - 0.03 - 0.01 * k, z - 0.04), (c["to_x"], c["y"] - 0.02 - 0.01 * k, z - 0.02)], 0.005, M["steel"])


for f in (t_bell, t_case, t_pan, t_tail, t_lines):
    f()

# render in the frame that holds both, then the engine alone and the transmission alone in the same frame
rest = SRC[SRC.index(CUT):]
rest = rest.replace('bpy.ops.render.render(write_still=True)', 'pass')
rest = rest[:rest.index('if "--save" in args:')]
exec(compile(rest, "build_v8.py(render)", "exec"))
tag = "_blown" if VARIANT.get("blower") else ""
def shot(name, show_eng, show_trans):
    for c, on in ((COL[n], show_trans if n == "trans" else show_eng) for n in COL):
        c.hide_render = not on
    scn.render.filepath = os.path.join(OUT, f"{name}{tag}.png")
    bpy.ops.render.render(write_still=True)
shot("combo_" + VIEW, True, True)
shot("engine_" + VIEW, True, False)
shot("trans_" + VIEW, False, True)
if "--save" in args:
    for c in COL.values():
        c.hide_render = False
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, f"v8_with_trans{tag}.blend"))
print("DONE")
