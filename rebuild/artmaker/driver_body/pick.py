# A pick (mattock) or, with --shovel, a long-handled shovel for the driver's hands: wooden handle, steel head,
# rendered side-on like the body pieces.
import bpy, math, json, os, sys
from mathutils import Vector
OUT = sys.argv[sys.argv.index('--')+1]; PXM = float(sys.argv[sys.argv.index('--')+2]); SHOVEL = '--shovel' in sys.argv; NAME = 'shovel' if SHOVEL else 'pick'
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
COL = {'wood': '7a5634', 'steel': '9aa0a4', 'band': '6a4a2c'}
def mat(name):
    m = bpy.data.materials.new('rd_' + name); m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']; h = COL[name]
    b.inputs['Base Color'].default_value = (*[(int(h[i:i+2], 16) / 255) ** 2.2 for i in (0, 2, 4)], 1)
    b.inputs['Roughness'].default_value = 0.6 if name == 'steel' else 0.9
    if name == 'steel': b.inputs['Metallic'].default_value = 0.3
    return m
L = 0.80   # handle, along -y (the image's left to right after the camera below: grip at y=0, head at y=-L)
bpy.ops.mesh.primitive_cylinder_add(radius=0.018, depth=L, location=(0, -L / 2, 0), rotation=(math.pi / 2, 0, 0), vertices=16)
h = bpy.context.active_object; h.data.materials.append(mat('wood'))
# taper the handle: thicker at the head
for v in h.data.vertices:
    t = (-v.co.z + L / 2) / L if False else 0
bpy.ops.object.shade_smooth()
# head: a curved bar across the handle's end (pick point one way, adze blade the other)
if SHOVEL:
    L = 1.0
    h.location = (0, -L / 2, 0); h.scale = (1, 1, L / 0.8)
bpy.ops.mesh.primitive_cube_add(size=1, location=(0, -L + 0.02, 0))
hd = bpy.context.active_object; hd.scale = (0.05, 0.065, 0.46)
if SHOVEL:   # a blade 0.22 wide and 0.3 long, dished, carrying on from the handle
    hd.location = (0, -L - 0.13, 0); hd.scale = (0.025, 0.3, 0.21)
bpy.ops.object.transform_apply(scale=True)
import bmesh
bm = bmesh.new(); bm.from_mesh(hd.data)
bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if abs((e.verts[0].co - e.verts[1].co).z) > 0.1 or (SHOVEL and abs((e.verts[0].co - e.verts[1].co).y) > 0.1)], cuts=10)
bm.to_mesh(hd.data); bm.free()
bpy.ops.object.modifier_add(type='SUBSURF'); hd.modifiers[-1].levels = 1
# taper both ends of the head to points
for v in (hd.data.vertices if SHOVEL else []):   # the blade rounds to a point
    t = max(0.0, (-L - 0.02 - v.co.y) / 0.3)
    v.co.z *= 1.0 - 0.55 * t * t
for v in ([] if SHOVEL else hd.data.vertices):
    k = abs(v.co.z) / 0.225
    y0 = -L + 0.02; v.co.y = y0 + (v.co.y - y0) * (1 - 0.6 * k * k) + 1.1 * v.co.z * v.co.z
hd.data.materials.append(mat('steel'))
bpy.ops.mesh.primitive_cylinder_add(radius=0.024, depth=0.06, location=(0, -L + 0.08, 0), rotation=(math.pi / 2, 0, 0), vertices=16)
bd = bpy.context.active_object; bd.data.materials.append(mat('steel'))
if '--blend' in sys.argv:   # the tool alone, for pose_frames in frames.py to hold
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, NAME + '.blend'))
scene = bpy.context.scene
cd = bpy.data.cameras.new('c'); cd.type = 'ORTHO'; cam = bpy.data.objects.new('c', cd); scene.collection.objects.link(cam); scene.camera = cam
cam.rotation_euler = (math.pi / 2, 0, math.pi / 2)
sun = bpy.data.lights.new('s', 'SUN'); sun.energy = 3.2; so = bpy.data.objects.new('s', sun); scene.collection.objects.link(so); so.rotation_euler = (math.radians(50), 0, math.radians(50))
w = bpy.data.worlds.new('w'); scene.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (0.35, 0.33, 0.3, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 0.6
scene.render.engine = 'CYCLES'; scene.cycles.samples = 48; scene.render.film_transparent = True
scene.view_settings.view_transform = 'Standard'; scene.render.dither_intensity = 0
bpy.context.view_layer.update()
lo, hi = Vector((9, 9, 9)), Vector((-9, -9, -9))
dg = bpy.context.evaluated_depsgraph_get()
bpy.context.view_layer.update()
for o in (h, hd, bd):
    m = o.evaluated_get(dg).to_mesh()
    for v in m.vertices:
        p = o.matrix_world @ v.co; lo = Vector(map(min, lo, p)); hi = Vector(map(max, hi, p))
pad = 0.08; c = (lo + hi) / 2
W = int((hi.y - lo.y + 2 * pad) * PXM) // 2 * 2; H = int((hi.z - lo.z + 2 * pad) * PXM) // 2 * 2
scene.render.resolution_x = W; scene.render.resolution_y = H; cd.ortho_scale = max(W, H) / PXM; cam.location = (5, c.y, c.z)
scene.render.filepath = os.path.join(OUT, NAME + '.png'); bpy.ops.render.render(write_still=True)
for m in bpy.data.materials:
    nt = m.node_tree; e = nt.nodes.new('ShaderNodeEmission'); e.inputs[0].default_value = nt.nodes['Principled BSDF'].inputs['Base Color'].default_value
    nt.links.new(e.outputs[0], nt.nodes['Material Output'].inputs[0])
scene.cycles.samples = 4; scene.render.filepath = os.path.join(OUT, NAME + '_flat.png'); bpy.ops.render.render(write_still=True)
px = lambda p: [round((p.y - c.y) * PXM + W / 2, 2), round(-(p.z - c.z) * PXM + H / 2, 2)]
json.dump({'px_per_m': PXM, 'source': 'made in Blender (ours)', 'lengths': {NAME: L},
           'parts': {NAME: {'from': px(Vector((0, 0, 0))), 'to': px(Vector((0, -L, 0))), 'size': [W, H]}}}, open(os.path.join(OUT, 'parts.json'), 'w'))
