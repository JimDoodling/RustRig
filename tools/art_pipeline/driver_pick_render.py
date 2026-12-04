import bpy, bmesh, math, os, sys
from mathutils import Matrix, Vector
args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = args[0]
SAVE = len(args) > 1 and args[1] == "save"
os.makedirs(OUT, exist_ok=True)
scn = bpy.context.scene
ns = {}; exec(bpy.data.texts["driver_poses.py"].as_string(), ns)
arm = bpy.data.objects["DriverRig2"]; rifle = bpy.data.objects["drv2_rifle"]; pole = bpy.data.objects["ik_pole"]
rifle.hide_render = True

def mat(name, col, rough):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*col, 1.0); b.inputs["Roughness"].default_value = rough
    if "Metallic" in b.inputs: b.inputs["Metallic"].default_value = 0.6 if "steel" in name else 0.0
    return m

def box(bm, x0, x1, z0, z1, w):
    vs = [bm.verts.new((x, y, z)) for x in (x0, x1) for y in (-w, w) for z in (z0, z1)]
    bmesh.ops.convex_hull(bm, input=vs)

def poly_prism(bm, pts, w):
    vs = []
    for x, z in pts:
        vs.append(bm.verts.new((x, -w, z))); vs.append(bm.verts.new((x, w, z)))
    bmesh.ops.convex_hull(bm, input=vs)

def make_pick():
    o = bpy.data.objects.get("drv2_pick")
    if o is not None:
        return o
    L = 0.86
    # the handle (wood), along +x from the butt
    me = bpy.data.meshes.new("drv2_pick_handle"); bm = bmesh.new()
    box(bm, 0.0, L + 0.04, -0.018, 0.018, 0.018)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("drv2_pick", me); scn.collection.objects.link(o)
    o.data.materials.append(mat("pick_wood", (0.30, 0.17, 0.08), 0.7))
    # the steel head: the eye, the pick point on -z (the leading side of the swing, curving back), the adze on +z
    me2 = bpy.data.meshes.new("drv2_pick_head"); bm = bmesh.new()
    box(bm, L - 0.05, L + 0.06, -0.05, 0.05, 0.028)
    for a, b in [((L - 0.03, -0.04), (L + 0.04, -0.04)), ((L - 0.02, -0.16), (L + 0.03, -0.16))]:
        pass
    # the pick: a tapering curved spike in three convex pieces
    poly_prism(bm, [(L - 0.03, -0.04), (L + 0.05, -0.04), (L + 0.02, -0.15), (L - 0.04, -0.15)], 0.022)
    poly_prism(bm, [(L - 0.04, -0.15), (L + 0.02, -0.15), (L - 0.04, -0.25), (L - 0.08, -0.24)], 0.017)
    poly_prism(bm, [(L - 0.08, -0.24), (L - 0.04, -0.25), (L - 0.13, -0.32)], 0.011)
    # the adze: a flat blade flaring at the edge
    poly_prism(bm, [(L - 0.025, 0.04), (L + 0.045, 0.04), (L + 0.035, 0.17), (L - 0.04, 0.2)], 0.024)
    bm.to_mesh(me2); bm.free()
    h = bpy.data.objects.new("drv2_pick_steel", me2); scn.collection.objects.link(h); h.parent = o
    h.data.materials.append(mat("pick_steel", (0.42, 0.44, 0.46), 0.35))
    for nm, x in (("pgrip_rear", 0.07), ("pgrip_fore", 0.33)):
        e = bpy.data.objects.new(nm, None); scn.collection.objects.link(e); e.parent = o
        e.location = (x, 0, 0)
    return o

pick = make_pick()
steel = bpy.data.objects["drv2_pick_steel"]
cons = [arm.pose.bones["forearm.R"].constraints["rifle"], arm.pose.bones["forearm.L"].constraints["rifle"]]
old_t = [c.target for c in cons]

def set_pick(on):
    pick.hide_render = not on; steel.hide_render = not on
    cons[0].target = bpy.data.objects["pgrip_fore"] if on else old_t[0]
    cons[1].target = bpy.data.objects["pgrip_rear"] if on else old_t[1]
    for c in cons: c.influence = 1.0 if on else 0.0

def place(a, P):
    ns["apply"](P)
    for c in cons: c.influence = 0.0
    bpy.context.view_layer.update()
    sh = arm.matrix_world @ arm.pose.bones["upperarm.R"].head
    d = Vector((math.cos(a), 0, math.sin(a)))
    reach = 0.10 + 0.12 * max(0.0, min(1.0, (1.2 - a) / 2.2))     # arms out further as the blow comes down
    pick.matrix_world = Matrix.Translation(sh + Vector((0.02, -0.12, -0.06)) + d * (reach - 0.2)) @ Matrix.Rotation(-a, 4, 'Y')
    # the elbows: down and out in front when the pick is low, up and forward when it is overhead
    up = max(0.0, min(1.0, (a + 0.2) / 2.2))
    pole.matrix_world = Matrix.Translation(sh + Vector((0.35 + 0.1 * up, 0, -0.55 + 0.75 * up)))
    for c in cons: c.influence = 1.0

def swing_pose(a):
    """standing to swing: the feet apart, leaning into a low blow and back on the wind-up"""
    P = ns["idle"](0.0)
    low = max(0.0, min(1.0, (0.6 - a) / 1.8))      # 1 at the bottom of the blow
    high = max(0.0, min(1.0, (a - 1.2) / 1.0))     # 1 at the top of the wind-up
    P["ft"] = 0.28 + 0.15 * low; P["fk"] = 0.12 + 0.35 * low
    P["bt"] = -0.25; P["bk"] = 0.1 + 0.25 * low
    P["lean"] = 0.05 + 0.35 * low - 0.12 * high
    P["root"] = (0.0, -0.05 * low)
    P["head"] = max(-0.5, min(0.3, a * 0.25)) - 0.2 * low
    return P

def place_carry(P):
    """over the shoulder: the near hand at the butt in front of the chest, the head hanging behind the back"""
    ns["apply"](P)
    for c in cons: c.influence = 0.0
    bpy.context.view_layer.update()
    sh = arm.matrix_world @ arm.pose.bones["upperarm.R"].head
    a = 2.45
    pick.matrix_world = Matrix.Translation(sh + Vector((0.3, -0.13, -0.3))) @ Matrix.Rotation(-a, 4, 'Y')
    pole.matrix_world = Matrix.Translation(sh + Vector((0.1, 0, -0.6)))
    for c in cons: c.influence = 1.0
    cons[1].influence = 0.0     # the far hand swings free

def shot(name, a, P):
    set_pick(True)
    if a is None:
        place_carry(P)
    else:
        place(a, P)
    scn.render.filepath = os.path.join(OUT, name + ".png"); bpy.ops.render.render(write_still=True)

N = 20
for i in (range(N) if "swing" in args else []):
    a = -1.4 + 0.2 * i
    shot("pick_%d" % i, a, swing_pose(a))
for i in range(8):
    P = ns["gait"](2 * math.pi * i / 8, 0.29)
    shot("pickwalk_%d" % i, None, P)
for i in range(8):
    shot("pickidle_%d" % i, None, ns["idle"](i / 8 * (2 * math.pi / 1.9)))
set_pick(False)
pick.hide_render = True; steel.hide_render = True
if SAVE:
    bpy.ops.wm.save_mainfile()
print("PICKRENDER done")
