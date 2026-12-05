"""Rusty big-block V8, built from parts.json by sections, rendered as a RustRig part sprite.

  python build_v8.py <parts.json> <out_dir> [--samples N] [--size PX] [--save]

Each section is one function (block, heads, covers, intake, carb, air_cleaner, oil_pan, front, exhaust, ignition,
hoses, extras). Every number comes from parts.json; positions derived here say how.
Camera: orthographic, near side, turned 30 deg toward the front and 14 deg down, so the pulleys read. Front faces right.
"""
import bpy, bmesh, json, math, os, sys, random
from mathutils import Vector, Matrix, Euler

args = sys.argv[1:]
P = json.load(open(args[0]))
OUT = args[1]
SAMPLES = int(args[args.index("--samples") + 1]) if "--samples" in args else 96
SIZE = int(args[args.index("--size") + 1]) if "--size" in args else 1024
VIEW = args[args.index("--view") + 1] if "--view" in args else "hero"
VARIANT = P["variants"][args[args.index("--variant") + 1] if "--variant" in args else "stock"]
os.makedirs(OUT, exist_ok=True)
random.seed(7)

bpy.ops.wm.read_factory_settings(use_empty=True)
scn = bpy.context.scene
COL = {}


def collection(name):
    if name not in COL:
        c = bpy.data.collections.new(name); scn.collection.children.link(c); COL[name] = c
    return COL[name]


def link(ob, sec):
    for c in ob.users_collection:
        c.objects.unlink(ob)
    collection(sec).objects.link(ob)
    return ob


# ---------------------------------------------------------------- materials
def nodes_mat(name):
    m = bpy.data.materials.new(name); m.use_nodes = True
    nt = m.node_tree; nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(bsdf.outputs[0], out.inputs[0])
    return m, nt, bsdf


def mix(nt, fac, a, b):
    n = nt.nodes.new("ShaderNodeMix"); n.data_type = "RGBA"
    for v, i in ((fac, 0), (a, 6), (b, 7)):
        if isinstance(v, (tuple, list)):
            n.inputs[i].default_value = (*v, 1.0) if len(v) == 3 else v
        elif isinstance(v, (int, float)):
            n.inputs[i].default_value = v
        else:
            nt.links.new(v, n.inputs[i])
    return n.outputs[2]


def ramp(nt, src, stops):
    r = nt.nodes.new("ShaderNodeValToRGB"); nt.links.new(src, r.inputs[0])
    els = r.color_ramp.elements
    els[0].position, els[0].color = stops[0][0], (*stops[0][1], 1)
    els[1].position, els[1].color = stops[-1][0], (*stops[-1][1], 1)
    for pos, c in stops[1:-1]:
        e = els.new(pos); e.color = (*c, 1)
    return r.outputs[0]


def noise(nt, scale, detail=6, rough=0.6, w=None):
    n = nt.nodes.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = scale
    g = nt.nodes.new("ShaderNodeNewGeometry"); nt.links.new(g.outputs["Position"], n.inputs["Vector"])
    n.inputs["Detail"].default_value = detail; n.inputs["Roughness"].default_value = rough
    if w is not None:
        n.noise_dimensions = "4D"; n.inputs["W"].default_value = w
    return n.outputs["Fac"]


def weathered(name, base, rust_amt=0.45, dust_amt=0.6, metal=0.0, rough=0.55, rust_col=(0.20, 0.075, 0.03), scale=9.0):
    """Paint or bare metal with rust patches, grime in the creases (AO) and dust on the upward faces."""
    m, nt, b = nodes_mat(name)
    seed = random.random() * 10
    # rust mask: low-frequency patches broken up by fine noise
    big = noise(nt, scale, 8, 0.65, seed)
    msk = ramp(nt, big, [(0.0, (0, 0, 0)), (max(0.01, 0.62 - rust_amt * 0.3), (0, 0, 0)), (0.66 - rust_amt * 0.2, (1, 1, 1)), (1.0, (1, 1, 1))])
    fine = noise(nt, 120, 4, 0.7, seed + 3)
    rust_var = mix(nt, fine, rust_col, (rust_col[0] * 1.6, rust_col[1] * 1.3, rust_col[2] * 1.1))
    col = mix(nt, msk, base, rust_var)
    # grime in creases
    ao = nt.nodes.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = 0.05; ao.samples = 8
    grime = ramp(nt, ao.outputs["AO"], [(0.0, (1, 1, 1)), (0.85, (0, 0, 0))])
    col = mix(nt, grime, col, (0.035, 0.028, 0.022))
    col = mix(nt, 0.55, col, col)  # passthrough keeps node tidy
    # dust on top faces
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ"); nt.links.new(geo.outputs["Normal"], sep.inputs[0])
    up = ramp(nt, sep.outputs["Z"], [(0.35, (0, 0, 0)), (0.9, (1, 1, 1))])
    dn = noise(nt, 40, 3, 0.5, seed + 5)
    dmask = mix(nt, dn, up, (0, 0, 0))
    dmask = mix(nt, 1.0 - dust_amt, dmask, (0, 0, 0))
    col = mix(nt, dmask, col, (0.42, 0.37, 0.31))
    nt.links.new(col, b.inputs["Base Color"])
    rmix = mix(nt, msk, (rough,) * 3, (0.9,) * 3)
    nt.links.new(rmix, b.inputs["Roughness"])
    if metal:
        mm = mix(nt, msk, (metal,) * 3, (0.0,) * 3); nt.links.new(mm, b.inputs["Metallic"])
    # bump from rust
    bump = nt.nodes.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.35
    nt.links.new(mix(nt, msk, fine, (0.5, 0.5, 0.5)), bump.inputs["Height"])
    nt.links.new(bump.outputs[0], b.inputs["Normal"])
    return m


def plain(name, col, rough=0.6, metal=0.0):
    m, nt, b = nodes_mat(name)
    b.inputs["Base Color"].default_value = (*col, 1); b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    return m


M = {
    "paint": weathered("engine_paint", tuple(VARIANT["paint"]), rust_amt=0.45, dust_amt=0.45, rough=0.5, scale=16),
    "iron": weathered("cast_iron", (0.10, 0.075, 0.06), rust_amt=0.8, dust_amt=0.4, rough=0.8, rust_col=(0.18, 0.07, 0.03), scale=14),
    "steel": weathered("bare_steel", (0.38, 0.36, 0.33), rust_amt=0.5, dust_amt=0.6, metal=0.85, rough=0.35, scale=7),
    "alu": weathered("aluminium", (0.45, 0.43, 0.40), rust_amt=0.15, dust_amt=0.7, metal=0.7, rough=0.45, rust_col=(0.22, 0.2, 0.17)),
    "filter": weathered("filter_mesh", (0.30, 0.28, 0.25), rust_amt=0.35, dust_amt=0.9, metal=0.4, rough=0.7, scale=20),
    "cast_alu": weathered("cast_alu", (0.55, 0.53, 0.5), rust_amt=0.2, dust_amt=0.6, metal=0.3, rough=0.5, rust_col=(0.2, 0.17, 0.13), scale=12),
    "rubber": plain("rubber", (0.025, 0.024, 0.023), 0.75),
    "wire": plain("plug_wire", (0.03, 0.028, 0.026), 0.55),
    "wire_red": plain("wire_red", (0.22, 0.03, 0.02), 0.5),
    "brass": weathered("brass", (0.35, 0.25, 0.1), rust_amt=0.3, dust_amt=0.5, metal=0.8, rough=0.4, rust_col=(0.1, 0.12, 0.07)),
}


# ---------------------------------------------------------------- shapes
def finish(ob, mat, bevel=0.0, segs=2, smooth=True):
    ob.data.materials.append(mat)
    if bevel:
        bm = ob.modifiers.new("bevel", "BEVEL"); bm.width = bevel; bm.segments = segs; bm.limit_method = "ANGLE"
    if smooth:
        for p in ob.data.polygons:
            p.use_smooth = True
        ob.modifiers.new("wn", "WEIGHTED_NORMAL") if bevel else None
    return ob


def box(name, sec, center, size, mat, bevel=0.006, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=center, rotation=rot)
    ob = bpy.context.active_object; ob.name = name; ob.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return link(finish(ob, mat, bevel), sec)


AX = {"x": (0, math.pi / 2, 0), "y": (math.pi / 2, 0, 0), "z": (0, 0, 0)}


def cyl(name, sec, center, r, depth, mat, axis="z", verts=32, bevel=0.003, rot=None):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=center, rotation=rot or AX[axis])
    ob = bpy.context.active_object; ob.name = name
    return link(finish(ob, mat, bevel), sec)


def tube(name, sec, pts, r, mat, res=12):
    cu = bpy.data.curves.new(name, "CURVE"); cu.dimensions = "3D"
    cu.bevel_depth = r; cu.bevel_resolution = 4; cu.use_fill_caps = True; cu.resolution_u = res
    sp = cu.splines.new("BEZIER"); sp.bezier_points.add(len(pts) - 1)
    for bp, p in zip(sp.bezier_points, pts):
        bp.co = p; bp.handle_left_type = bp.handle_right_type = "AUTO"
    ob = bpy.data.objects.new(name, cu); scn.collection.objects.link(ob)
    ob.data.materials.append(mat)
    return link(ob, sec)


def bank_frame(side):
    """Unit vectors of a cylinder bank: out (from crank to deck) and across (in the deck plane). side -1 = near."""
    a = math.radians(45)
    out = Vector((0, side * math.sin(a), math.cos(a)))
    across = Vector((0, math.cos(a), -side * math.sin(a)))
    return out, across, (side * -a, 0, 0)


B = P["block"]; L = B["len"]


# ---------------------------------------------------------------- sections
def s_block():
    box("crankcase", "block", (L / 2, 0, sum(B["crankcase_z"]) / 2), (L, B["crankcase_w"], B["crankcase_z"][1] - B["crankcase_z"][0]), M["paint"], 0.012)
    # pan rail flange
    box("pan_rail", "block", (L / 2, 0, B["crankcase_z"][0] + 0.006), (L - 0.02, B["crankcase_w"] + 0.03, 0.014), M["paint"], 0.004)
    for side in (-1, 1):
        out, across, rot = bank_frame(side)
        dx = -B["bank_stagger"] / 2 if side < 0 else B["bank_stagger"] / 2
        c = out * (B["deck_dist"] / 2 + 0.03)
        box(f"bank_{side}", "block", (L / 2 + dx, c.y, c.z), (L - 0.03, B["bank_w"], B["deck_dist"] - 0.02), M["paint"], 0.012, rot)
    # engine mounts
    for x in (L - 0.14,):
        box("mount_near", "block", (x, -0.23, 0.04), (0.09, 0.06, 0.08), M["iron"], 0.008)
        cyl("mount_rubber", "block", (x, -0.27, 0.04), 0.03, 0.04, M["rubber"], "y")
    # rear block face / bellhousing flange
    box("rear_flange", "block", (0.01, 0, 0.05), (0.02, 0.5, 0.36), M["paint"], 0.01)


def s_heads():
    H = P["heads"]
    for side in (-1, 1):
        out, across, rot = bank_frame(side)
        dx = -B["bank_stagger"] / 2 if side < 0 else B["bank_stagger"] / 2
        c = out * (B["deck_dist"] + H["h"] / 2)
        box(f"head_{side}", "heads", (L / 2 + dx, c.y, c.z), (H["len"], H["w"], H["h"]), M["paint"], 0.012, rot)
        # head gasket line
        g = out * (B["deck_dist"] + 0.002)
        box(f"gasket_{side}", "heads", (L / 2 + dx, g.y, g.z), (H["len"] + 0.004, H["w"] + 0.004, 0.004), M["iron"], 0.0, rot)


def s_covers():
    V = P["valve_covers"]; H = P["heads"]
    for side in (-1, 1):
        out, across, rot = bank_frame(side)
        dx = -B["bank_stagger"] / 2 if side < 0 else B["bank_stagger"] / 2
        d = B["deck_dist"] + H["h"] + V["h"] / 2
        c = out * d
        box(f"valve_cover_{side}", "covers", (L / 2 + dx, c.y, c.z), (V["len"], V["w"], V["h"]), M["paint"], 0.03, rot).modifiers["bevel"].segments = 5
        # rail / flange
        f = out * (B["deck_dist"] + H["h"] + 0.006)
        box(f"cover_rail_{side}", "covers", (L / 2 + dx, f.y, f.z), (V["len"] + 0.02, V["w"] + 0.02, 0.012), M["paint"], 0.004, rot)
        # oil filler cap on the near cover, breather on the far
        t = out * (d + V["h"] / 2 + 0.012)
        cap = cyl(f"cap_{side}", "covers", (L / 2 + dx + (0.17 if side < 0 else -0.17), t.y, t.z), 0.032, 0.03, M["steel"],
                  rot=rot, verts=24)
        # hold-down bolts along the outer edge
        for k in range(4):
            e = out * (d - V["h"] / 2 + 0.01) + across * (-side * (V["w"] / 2 + 0.006))
            cyl(f"cover_bolt_{side}_{k}", "covers", (0.1 + k * 0.15 + dx, e.y, e.z), 0.009, 0.016, M["steel"], rot=rot, verts=12)


def s_intake():
    I = P["intake"]
    x0, x1 = I["x"]; z0, z1 = I["z"]
    box("intake_base", "intake", ((x0 + x1) / 2, 0, (z0 + z1) / 2), (x1 - x0, I["w"], z1 - z0), M["paint"], 0.02)
    # runners bulging toward each head
    for side in (-1, 1):
        for i in range(4):
            x = L - 0.085 - i * 0.123 + (-B["bank_stagger"] / 2 if side < 0 else B["bank_stagger"] / 2)
            tube(f"runner_{side}_{i}", "intake", [(x, side * 0.06, z1 - 0.01), (x, side * 0.12, z1 - 0.03), (x, side * 0.17, z0 + 0.04)], 0.028, M["paint"])
    # carb pad
    C = P["carb"]
    box("carb_pad", "intake", (C["x"], 0, z1 + 0.008), (0.17, 0.17, 0.016), M["paint"], 0.004)
    # thermostat housing + gooseneck at the front
    cyl("thermostat", "intake", (x1 + 0.02, 0, z1 - 0.03), 0.035, 0.05, M["iron"], "z", verts=20)
    tube("upper_hose", "hoses", [(x1 + 0.03, 0, z1 + 0.005), (x1 + 0.1, 0.02, z1 + 0.0), (x1 + 0.16, 0.04, z1 - 0.05)], 0.022, M["rubber"])


def s_carb():
    C = P["carb"]; x = C["x"]; sx, sy, sz = C["size"]
    zb = P["intake"]["z"][1] + 0.016
    box("carb_body", "carb", (x, 0, zb + sz / 2), (sx, sy, sz), M["alu"], 0.01)
    box("float_bowl_front", "carb", (x + sx / 2 + 0.02, 0, zb + sz / 2 - 0.005), (0.04, sy * 0.9, sz * 0.8), M["alu"], 0.008)
    box("float_bowl_rear", "carb", (x - sx / 2 - 0.02, 0, zb + sz / 2 - 0.005), (0.04, sy * 0.9, sz * 0.8), M["alu"], 0.008)
    cyl("throttle_shaft", "carb", (x, -sy / 2 - 0.02, zb + 0.02), 0.012, 0.05, M["steel"], "y", verts=12)
    box("linkage", "carb", (x - 0.03, -sy / 2 - 0.045, zb + 0.03), (0.06, 0.006, 0.02), M["steel"], 0.002)
    tube("fuel_line", "carb", [(x + sx / 2 + 0.04, -0.03, zb + 0.06), (x + 0.2, -0.12, zb + 0.02), (L + 0.02, -0.2, 0.15), (L - 0.02, -0.22, -0.02)], 0.006, M["brass"])


def s_air_cleaner():
    A = P["air_cleaner"]; C = P["carb"]
    z0 = P["intake"]["z"][1] + 0.016 + C["size"][2]
    cyl("cleaner_base", "air_cleaner", (C["x"], 0, z0 + 0.005), A["r"] + 0.008, 0.01, M["steel"], verts=64, bevel=0.003)
    f = cyl("filter_element", "air_cleaner", (C["x"], 0, z0 + 0.01 + A["filter_h"] / 2), A["r"] - 0.004, A["filter_h"], M["filter"], verts=96, bevel=0.0)
    # pleats: a displace by vertical stripes
    tex = bpy.data.textures.new("pleats", "WOOD"); tex.wood_type = "BANDS"; tex.noise_basis_2 = "SIN"; tex.turbulence = 0
    tex.noise_scale = 0.01
    lid = cyl("cleaner_lid", "air_cleaner", (C["x"], 0, z0 + 0.01 + A["filter_h"] + A["lid_h"] / 2), A["r"] + 0.008, A["lid_h"], M["steel"], verts=64, bevel=0.008)
    # domed centre and wing nut
    bpy.ops.mesh.primitive_uv_sphere_add(radius=A["r"] * 0.7, location=(C["x"], 0, z0 + 0.01 + A["filter_h"] + A["lid_h"] - 0.004))
    d = bpy.context.active_object; d.name = "lid_dome"; d.scale = (1, 1, 0.07)
    link(finish(d, M["steel"]), "air_cleaner")
    cyl("wing_nut", "air_cleaner", (C["x"], 0, z0 + 0.01 + A["filter_h"] + A["lid_h"] + 0.012), 0.015, 0.02, M["steel"], verts=16)
    box("wing", "air_cleaner", (C["x"], 0, z0 + 0.01 + A["filter_h"] + A["lid_h"] + 0.02), (0.05, 0.008, 0.016), M["steel"], 0.003)
    # pleat ribs as thin boxes around the element (reads as the mesh/pleated filter)
    n = 72
    for k in range(n):
        a = 2 * math.pi * k / n
        r = A["r"] - 0.001
        box(f"pleat_{k}", "air_cleaner", (C["x"] + r * math.cos(a), r * math.sin(a), z0 + 0.01 + A["filter_h"] / 2),
            (0.004, 0.006, A["filter_h"] - 0.004), M["filter"], 0.0, (0, 0, a))


def s_oil_pan():
    O = P["oil_pan"]; x0, x1 = O["x"]; z0, z1 = O["z"]
    box("pan", "oil_pan", ((x0 + x1) / 2, 0, (z0 + O["sump_extra"] + z1) / 2), (x1 - x0, O["w"], z1 - z0 - O["sump_extra"]), M["paint"], 0.02)
    sx0, sx1 = O["sump_x"]
    box("sump", "oil_pan", ((sx0 + sx1) / 2, 0, (z0 + z1) / 2 - 0.01), (sx1 - sx0, O["w"] - 0.03, z1 - z0 - 0.02), M["paint"], 0.025)
    box("pan_flange", "oil_pan", ((x0 + x1) / 2, 0, z1 - 0.004), (x1 - x0 + 0.015, O["w"] + 0.02, 0.008), M["paint"], 0.003)
    for k in range(7):
        cyl(f"pan_bolt_{k}", "oil_pan", (x0 + 0.03 + k * (x1 - x0 - 0.06) / 6, -O["w"] / 2 - 0.012, z1 - 0.004), 0.007, 0.012, M["steel"], "y", verts=10)
    cyl("drain_plug", "oil_pan", ((sx0 + sx1) / 2, -0.05, z0 - 0.004), 0.012, 0.012, M["steel"], verts=6)
    # oil filter, near side rear, angled down
    cyl("oil_filter", "oil_pan", (0.12, -0.23, 0.0), 0.047, 0.13, M["paint"], rot=(math.radians(80), 0, 0), verts=32, bevel=0.008)
    tube("dipstick", "oil_pan", [(0.2, -0.2, -0.02), (0.22, -0.26, 0.15), (0.25, -0.3, 0.3)], 0.004, M["steel"])
    cyl("dipstick_handle", "oil_pan", (0.25, -0.30, 0.31), 0.012, 0.01, M["steel"], "y", verts=12)


def s_front():
    F = P["front"]
    tx0, tx1 = F["timing_x"]
    box("timing_cover", "front", ((tx0 + tx1) / 2, 0, 0.02), (tx1 - tx0, 0.24, 0.2), M["paint"], 0.015)
    wx0, wx1 = F["water_pump_x"]
    box("water_pump_body", "front", ((wx0 + wx1) / 2, 0, 0.13), (wx1 - wx0, 0.3, 0.14), M["iron"], 0.02)
    cyl("water_pump_snout", "front", (wx1 + 0.01, 0, F["pump_pulley"]["z"]), 0.04, 0.04, M["iron"], "x", verts=24)
    for side in (-1, 1):
        cyl(f"pump_outlet_{side}", "front", ((wx0 + wx1) / 2, side * 0.12, 0.08), 0.03, 0.05, M["iron"], "x", verts=20)
    # crank pulley + harmonic balancer
    cp = F["crank_pulley"]
    cyl("balancer", "front", (tx1 + 0.03, 0, 0), cp["r"] * 0.95, 0.05, M["iron"], "x", verts=48)
    for g in range(2):
        cyl(f"crank_pulley_{g}", "front", (cp["x"] + g * 0.022, 0, 0), cp["r"], 0.014, M["steel"], "x", verts=48, bevel=0.002)
    cyl("crank_bolt", "front", (cp["x"] + 0.04, 0, 0), 0.02, 0.02, M["steel"], "x", verts=6)
    pp = F["pump_pulley"]
    for g in range(2):
        cyl(f"pump_pulley_{g}", "front", (pp["x"] + g * 0.022, 0, pp["z"]), pp["r"], 0.014, M["steel"], "x", verts=48, bevel=0.002)
    for k in range(0):
        a = k * math.pi / 2 + 0.3
        box(f"fan_blade_{k}", "front", (pp["x"] + 0.07, 0.11 * math.cos(a), pp["z"] + 0.11 * math.sin(a)), (0.006, 0.17, 0.07), M["steel"], 0.004, (a, math.radians(20), 0))
    0 and cyl("fan_hub", "front", (pp["x"] + 0.07, 0, pp["z"]), 0.045, 0.02, M["steel"], "x", verts=24)
    # alternator
    al = F["alternator"]
    alt = cyl("alternator", "front", (al["x"], al["y"], al["z"]), al["r"], al["len"], M["alu"], "x", verts=40, bevel=0.01)
    for k in range(10):
        a = 2 * math.pi * k / 10
        box(f"alt_fin_{k}", "front", (al["x"], al["y"] + (al["r"] + 0.003) * math.cos(a), al["z"] + (al["r"] + 0.003) * math.sin(a)), (al["len"] * 0.8, 0.008, 0.012), M["alu"], 0.002, (a, 0, 0))
    cyl("alt_pulley", "front", (al["x"] + al["len"] / 2 + 0.02, al["y"], al["z"]), 0.035, 0.016, M["steel"], "x", verts=32)
    cyl("alt_fan", "front", (al["x"] + al["len"] / 2 + 0.005, al["y"], al["z"]), al["r"] * 0.85, 0.012, M["steel"], "x", verts=32)
    box("alt_bracket", "front", (al["x"] - 0.02, al["y"] + 0.06, al["z"] - 0.06), (0.03, 0.12, 0.02), M["steel"], 0.003, (math.radians(35), 0, 0))
    tube("alt_wire", "wires", [(al["x"] - 0.05, al["y"] - 0.05, al["z"] + 0.03), (al["x"] - 0.15, al["y"] - 0.06, al["z"] + 0.12), (0.4, -0.25, 0.28)], 0.005, M["wire_red"])
    # belt: crank -> alternator -> water pump, as a loop around the pulley rims (in the YZ plane at the belt's x)
    bx = cp["x"] + 0.007
    circles = [((0.0, 0.0), cp["r"] + 0.004), ((al["y"], al["z"]), 0.039), ((0.0, pp["z"]), pp["r"] + 0.004)]
    pts = []
    for (cy, cz), r in circles:
        for k in range(36):
            a = 2 * math.pi * k / 36
            pts.append((cy + r * math.cos(a), cz + r * math.sin(a)))
    hull = convex_hull(pts)
    cu = bpy.data.curves.new("belt", "CURVE"); cu.dimensions = "3D"
    cu.extrude = 0.0; cu.bevel_depth = 0.0
    sp = cu.splines.new("POLY"); sp.points.add(len(hull) - 1)
    for p, (y, z) in zip(sp.points, hull):
        p.co = (bx, y, z, 1)
    sp.use_cyclic_u = True
    prof = bpy.data.curves.new("belt_prof", "CURVE"); ps = prof.splines.new("POLY"); ps.points.add(3)
    for p, (a, b) in zip(ps.points, [(-0.007, -0.004), (0.007, -0.004), (0.007, 0.004), (-0.007, 0.004)]):
        p.co = (a, b, 0, 1)
    ps.use_cyclic_u = True
    po = bpy.data.objects.new("belt_prof", prof); scn.collection.objects.link(po)
    cu.bevel_mode = "OBJECT"; cu.bevel_object = po
    ob = bpy.data.objects.new("belt", cu); scn.collection.objects.link(ob); ob.data.materials.append(M["rubber"])
    link(ob, "front"); po.hide_render = True
    tube("lower_hose", "hoses", [(wx1 - 0.02, 0.12, 0.08), (wx1 + 0.04, 0.15, 0.03), (wx1 + 0.08, 0.17, -0.03)], 0.022, M["rubber"])


def convex_hull(pts):
    pts = sorted(set(pts))
    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])
    lo, hi = [], []
    for p in pts:
        while len(lo) >= 2 and cross(lo[-2], lo[-1], p) <= 0:
            lo.pop()
        lo.append(p)
    for p in reversed(pts):
        while len(hi) >= 2 and cross(hi[-2], hi[-1], p) <= 0:
            hi.pop()
        hi.append(p)
    return lo[:-1] + hi[:-1]


def s_exhaust():
    E = P["exhaust"]; H = P["heads"]
    side = -1
    out, across, rot = bank_frame(side)
    dx = -B["bank_stagger"] / 2
    # outer face of the near head, low edge: ports
    port = out * (B["deck_dist"] + 0.04) + across * (-side * 0) + Vector((0, -H["w"] / 2 * math.cos(math.radians(45)) - 0.02, -0.0))
    xs = [L - 0.085 - i * 0.123 + dx for i in range(4)]
    for i, x in enumerate(xs):
        p0 = Vector((x, port.y - 0.005, port.z - 0.02))
        box(f"ex_flange_{i}", "exhaust", (x, p0.y + 0.006, p0.z), (0.07, 0.014, 0.05), M["iron"], 0.004)
        # header-style runners sweeping down and back to a collector at the rear
        tube(f"ex_runner_{i}", "exhaust", [tuple(p0), (x, p0.y - 0.07, p0.z - 0.04), (x - 0.04 * (i + 1) + 0.02, p0.y - 0.11, E["collector_z"] + 0.07),
                                             (0.17, p0.y - 0.1, E["collector_z"])], E["runner_r"], M["iron"])
    cyl("collector", "exhaust", (0.11, port.y - 0.1, E["collector_z"]), 0.04, 0.12, M["iron"], "x", verts=24)
    cyl("collector_flange", "exhaust", (0.05, port.y - 0.1, E["collector_z"]), 0.055, 0.012, M["iron"], "x", verts=24)
    # far side manifold peeks out below
    tube("ex_far", "exhaust", [(L - 0.05, 0.33, 0.14), (0.35, 0.36, 0.1), (0.15, 0.35, -0.02)], 0.03, M["iron"])


def s_ignition():
    H = P["heads"]
    # distributor at the rear of the intake
    dx_ = 0.06; dz = P["intake"]["z"][1]
    cyl("dist_body", "ignition", (dx_, 0, dz + 0.02), 0.035, 0.09, M["alu"], verts=24)
    cyl("dist_cap", "ignition", (dx_, 0, dz + 0.085), 0.055, 0.05, M["rubber"], verts=32, bevel=0.01)
    cap_top = Vector((dx_, 0, dz + 0.11))
    # spark plugs along the near head's outer face, wires from the cap
    for side in (-1, 1):
        out, across, rot = bank_frame(side)
        dxx = -B["bank_stagger"] / 2 if side < 0 else B["bank_stagger"] / 2
        plug = out * (B["deck_dist"] + 0.05) + Vector((0, side * (H["w"] / 2) * 0.71 + side * 0.01, 0.0))
        for i in range(4):
            x = L - 0.085 - i * 0.123 + dxx + 0.03
            boot = Vector((x, plug.y + side * 0.015, plug.z + 0.03))
            cyl(f"plug_boot_{side}_{i}", "ignition", tuple(boot), 0.011, 0.05, M["rubber"], rot=(-side * math.radians(70), 0, 0), verts=12)
            a = (k := random.random()) * 0.03
            mid = Vector((x - 0.02, side * (0.2 + a), dz + 0.06 + 0.02 * (i % 2)))
            tube(f"plug_wire_{side}_{i}", "wires", [tuple(cap_top + Vector((0.02 * math.cos(i + side), 0.02 * side, 0))),
                                                    ((dx_ + x) / 2, side * 0.12, dz + 0.10 + 0.012 * i), tuple(mid), tuple(boot + Vector((0, side * 0.02, 0.03)))],
                 0.0045, M["wire"])
        # wire loom brackets on the valve cover edge
    box("coil", "ignition", (0.14, -0.15, dz + 0.04), (0.05, 0.05, 0.1), M["paint"], 0.01, (math.radians(-20), 0, 0))


def s_extras():
    # loose wiring, a red wire and a vacuum line, like the photos
    tube("vacuum_line", "wires", [(P["carb"]["x"] - 0.08, -0.08, 0.45), (0.12, -0.1, 0.42), (0.06, -0.04, 0.4)], 0.004, M["rubber"])
    tube("loose_wire", "wires", [(0.02, -0.26, 0.3), (0.12, -0.3, 0.22), (0.3, -0.31, 0.25), (0.5, -0.29, 0.2)], 0.004, M["wire_red"])
    # fuel pump on the near front of the block
    cyl("fuel_pump", "extras", (L - 0.03, -0.17, -0.03), 0.04, 0.07, M["alu"], "y", verts=24)
    # starter, near side rear low
    cyl("starter", "extras", (0.1, -0.17, -0.09), 0.05, 0.16, M["paint"], "x", verts=24, bevel=0.01)



def belt_loop(name, sec, x, circles, width, mat):
    pts = []
    for (cy, cz), r in circles:
        for k in range(48):
            a = 2 * math.pi * k / 48
            pts.append((cy + r * math.cos(a), cz + r * math.sin(a)))
    hull = convex_hull(pts)
    cu = bpy.data.curves.new(name, "CURVE"); cu.dimensions = "3D"
    sp = cu.splines.new("POLY"); sp.points.add(len(hull) - 1)
    for p, (y, z) in zip(sp.points, hull):
        p.co = (x, y, z, 1)
    sp.use_cyclic_u = True
    prof = bpy.data.curves.new(name + "_prof", "CURVE"); ps = prof.splines.new("POLY"); ps.points.add(3)
    for p, (a, b) in zip(ps.points, [(-width / 2, -0.005), (width / 2, -0.005), (width / 2, 0.005), (-width / 2, 0.005)]):
        p.co = (a, b, 0, 1)
    ps.use_cyclic_u = True
    po = bpy.data.objects.new(name + "_prof", prof); scn.collection.objects.link(po); po.hide_render = True
    cu.bevel_mode = "OBJECT"; cu.bevel_object = po
    ob = bpy.data.objects.new(name, cu); scn.collection.objects.link(ob); ob.data.materials.append(mat)
    return link(ob, sec)


def s_blower():
    W = P["blower"]; C = W["case"]; cx = W["x"]
    z0 = P["intake"]["z"][1] + 0.016
    box("blower_adapter", "blower", (cx, 0, z0 + W["adapter_h"] / 2), (C["len"] + 0.02, C["w"] + 0.03, W["adapter_h"]), M["paint"], 0.006)
    zc = z0 + W["adapter_h"] + C["h"] / 2
    case = box("blower_case", "blower", (cx, 0, zc), (C["len"], C["w"], C["h"]), M["cast_alu"], 0.05)
    case.modifiers["bevel"].segments = 6
    # side ribs along the case, and the end plates
    for side in (-1, 1):
        for k in range(5):
            box(f"blower_rib_{side}_{k}", "blower", (cx, side * (C["w"] / 2 + 0.004), zc - C["h"] * 0.3 + k * C["h"] * 0.15), (C["len"] - 0.06, 0.01, 0.012), M["cast_alu"], 0.003)
    for e in (-1, 1):
        box(f"blower_end_{e}", "blower", (cx + e * (C["len"] / 2 + 0.008), 0, zc), (0.018, C["w"] + 0.02, C["h"] + 0.02), M["cast_alu"], 0.012)
        for k in range(6):
            a = 2 * math.pi * k / 6
            cyl(f"end_bolt_{e}_{k}", "blower", (cx + e * (C["len"] / 2 + 0.019), 0.1 * math.cos(a), zc + 0.08 * math.sin(a)), 0.008, 0.01, M["steel"], "x", verts=6)
    # snout and drive pulley at the front
    front = cx + C["len"] / 2 + 0.017
    sn = W["pulley"]
    cyl("blower_snout", "blower", ((front + sn["x"]) / 2 - 0.01, 0, zc - 0.02), 0.04, sn["x"] - front - 0.02, M["cast_alu"], "x", verts=24)
    cyl("blower_pulley", "blower", (sn["x"], 0, zc - 0.02), sn["r"], W["belt_w"] + 0.01, M["steel"], "x", verts=48, bevel=0.003)
    cd = W["crank_drive"]
    cyl("crank_drive_pulley", "blower", (cd["x"], 0, 0), cd["r"], W["belt_w"] + 0.01, M["steel"], "x", verts=48, bevel=0.003)
    cyl("crank_drive_hub", "blower", ((cd["x"] + P["front"]["crank_pulley"]["x"]) / 2, 0, 0), 0.04, cd["x"] - P["front"]["crank_pulley"]["x"], M["steel"], "x", verts=24)
    belt_loop("blower_belt", "blower", cd["x"], [((0, 0), cd["r"] + 0.004), ((0, zc - 0.02), sn["r"] + 0.004)], W["belt_w"], M["rubber"])
    # two four-barrels front to back and a shotgun scoop over them
    ztop = zc + C["h"] / 2
    sx, sy, sz = W["carbs"]["size"]
    for i, x in enumerate(W["carbs"]["x"]):
        box(f"blower_carb_{i}", "blower", (x, 0, ztop + sz / 2), (sx, sy, sz), M["cast_alu"], 0.01)
        box(f"blower_bowl_{i}", "blower", (x + sx / 2 + 0.015, 0, ztop + sz / 2), (0.03, sy * 0.9, sz * 0.8), M["cast_alu"], 0.006)
    S = W["scoop"]; zs = ztop + sz + S["h"] / 2 - 0.01
    sc = box("scoop", "blower", (cx, 0, zs), (S["len"], S["w"], S["h"]), M["steel"], 0.04)
    sc.modifiers["bevel"].segments = 6
    lip = box("scoop_mouth", "blower", (cx + S["len"] / 2 + 0.012, 0, zs + 0.005), (0.03, S["w"] - 0.02, S["h"] - 0.02), M["steel"], 0.025)
    lip.modifiers["bevel"].segments = 5
    box("scoop_mesh", "blower", (cx + S["len"] / 2 + 0.026, 0, zs + 0.005), (0.004, S["w"] - 0.06, S["h"] - 0.06), M["filter"], 0.01)
    for k in range(7):
        box(f"scoop_bar_{k}", "blower", (cx + S["len"] / 2 + 0.03, -S["w"] / 2 + 0.04 + k * (S["w"] - 0.08) / 6, zs + 0.005), (0.004, 0.004, S["h"] - 0.06), M["iron"], 0.0)
    tube("blower_fuel_line", "blower", [(W["carbs"]["x"][0] + sx / 2 + 0.03, -0.06, ztop + 0.05), (cx, -0.1, ztop + 0.07), (W["carbs"]["x"][1] + sx / 2 + 0.03, -0.06, ztop + 0.05)], 0.006, M["brass"])

for f in (s_block, s_heads, s_covers, s_intake, s_oil_pan, s_front, s_exhaust, s_ignition, s_extras) + ((s_blower,) if VARIANT.get("blower") else (s_carb, s_air_cleaner)):
    f()

# ---------------------------------------------------------------- light, camera, render
def bounds():
    lo = Vector((1e9,) * 3); hi = Vector((-1e9,) * 3)
    dg = bpy.context.evaluated_depsgraph_get()
    for ob in scn.objects:
        if ob.type not in ("MESH", "CURVE") or ob.hide_render:
            continue
        for c in ob.bound_box:
            w = ob.matrix_world @ Vector(c)
            lo = Vector(map(min, lo, w)); hi = Vector(map(max, hi, w))
    return lo, hi


lo, hi = bounds()
print("BOUNDS m", tuple(round(v, 3) for v in lo), tuple(round(v, 3) for v in hi), "size", tuple(round(v, 3) for v in hi - lo))
ctr = (lo + hi) / 2

cam_d = bpy.data.cameras.new("cam"); cam_d.type = "ORTHO"
cam = bpy.data.objects.new("cam", cam_d); scn.collection.objects.link(cam); scn.camera = cam
yaw = {"hero": 30, "side": 0, "front": 90}[VIEW]; pitch = 14 if VIEW != "front" else 10
d = Vector((math.sin(math.radians(yaw)) * math.cos(math.radians(pitch)), -math.cos(math.radians(yaw)) * math.cos(math.radians(pitch)), math.sin(math.radians(pitch))))
cam.location = ctr + d * 5
cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
# fit the ortho scale to the projected bounds
inv = cam.matrix_world.inverted()
bpy.context.view_layer.update(); inv = cam.matrix_world.inverted()
corners = [Vector((x, y, z)) for x in (lo.x, hi.x) for y in (lo.y, hi.y) for z in (lo.z, hi.z)]
pc = [inv @ c for c in corners]
w = max(p.x for p in pc) - min(p.x for p in pc); h = max(p.y for p in pc) - min(p.y for p in pc)
cam_d.ortho_scale = max(w, h) * 1.04
off = Vector(((max(p.x for p in pc) + min(p.x for p in pc)) / 2, (max(p.y for p in pc) + min(p.y for p in pc)) / 2, 0))
cam.location = cam.matrix_world @ off
print("ortho", cam_d.ortho_scale)


def light(name, typ, energy, rot, size=None, color=(1, 1, 1)):
    ld = bpy.data.lights.new(name, typ); ld.energy = energy; ld.color = color
    if size is not None:
        ld.angle = size
    ob = bpy.data.objects.new(name, ld); scn.collection.objects.link(ob); ob.rotation_euler = rot
    return ob


light("key", "SUN", 4.2, (math.radians(50), 0, math.radians(-130)), math.radians(8), (1.0, 0.93, 0.82))
light("fill", "SUN", 0.9, (math.radians(70), 0, math.radians(110)), math.radians(30), (0.75, 0.82, 1.0))
light("front_fill", "SUN", 1.3, (math.radians(80), 0, math.radians(-15)), math.radians(25), (0.95, 0.95, 1.0))
light("rim", "SUN", 1.6, (math.radians(-60), 0, math.radians(-20)), math.radians(10), (1.0, 0.85, 0.7))
w = bpy.data.worlds.new("w"); scn.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.16, 0.15, 0.14, 1); w.node_tree.nodes["Background"].inputs[1].default_value = 0.6

scn.render.engine = "CYCLES"; scn.cycles.device = "CPU"; scn.cycles.samples = SAMPLES; scn.cycles.use_denoising = True
scn.render.film_transparent = True
scn.render.resolution_x = scn.render.resolution_y = SIZE
scn.view_settings.view_transform = "AgX"; scn.view_settings.look = "AgX - Medium High Contrast"
scn.render.image_settings.file_format = "PNG"; scn.render.image_settings.color_mode = "RGBA"
scn.render.filepath = os.path.join(OUT, f"v8_{VIEW}{'_blown' if VARIANT.get('blower') else ''}.png")
bpy.ops.render.render(write_still=True)
if "--save" in args:
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "v8_engine_blown.blend" if VARIANT.get("blower") else "v8_engine.blend"))
print("DONE", scn.render.filepath)
