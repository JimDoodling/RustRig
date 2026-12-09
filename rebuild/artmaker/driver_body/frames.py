# Whole-body pictures of the driver, frame by frame, from Quaternius "Man" (CC0) and its own animations.
# The skinned model itself is dressed as the walker (the same colours, puffed clothes, boots, tank, collar, scarf
# and buckle as build.py gives the jointed pieces) and stretched to the same proportions, then posed by each
# clip and rendered side-on, facing left as build.py does (paint_frames.py turns them to face right).
#   /tmp/bvenv/bin/python frames.py -- MODEL.glb OUT PX_PER_M [clip:every ...]
# OUT/<clip>_<n>.png, <clip>_<n>_flat.png and OUT/frames.json (where the ground under the hips is in each).
import bpy, bmesh, mathutils, math, json, sys, os
from mathutils import Vector, Matrix

args = sys.argv[sys.argv.index('--') + 1:]
MODEL, OUT, PXM = args[0], args[1], float(args[2])
CLIPS = [(a.split(':')[0], int(a.split(':')[1])) for a in args[3:]] or [('Idle', 5), ('Walk', 1), ('Run', 1), ('Jump', 1)]
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=MODEL)
bpy.data.objects.remove(bpy.data.objects['Icosphere'])
arm = bpy.data.objects['HumanArmature']; me = bpy.data.objects['BaseHuman']
arm.data.pose_position = 'REST'
bpy.context.view_layer.update()
S = 1.75 / 4.845
Mw = me.matrix_world.copy(); Mi = Mw.inverted()
def J(name): return (arm.matrix_world @ arm.data.bones[name].head_local) * S
def to_m(co): return (Mw @ co) * S
def from_m(p): return Mi @ (p / S)

groups = {g.index: g.name for g in me.vertex_groups}
PART_OF = {'Head': 'head', 'Neck': 'head', 'Body': 'torso', 'Hips': 'torso', 'Abdomen': 'torso', 'Torso': 'torso',
           'Shoulder.L': 'torso', 'Shoulder.R': 'torso', 'UpperArm.L': 'upper_arm.L', 'UpperArm.R': 'upper_arm.R',
           'UpperLeg.L': 'thigh.L', 'UpperLeg.R': 'thigh.R', 'LowerLeg.L': 'shin.L', 'LowerLeg.R': 'shin.R', 'Foot.L': 'shin.L', 'Foot.R': 'shin.R'}
HANDS = ('LowerArm', 'Palm', 'MiddleHand', 'Fingers', 'Thumb1', 'Thumb2')
for s in ('L', 'R'):
    for h in HANDS: PART_OF[h + '.' + s] = 'forearm.' + s
COL = {'jacket': '5c4330', 'sleeve': '543d2b', 'trousers': '8f7f5a', 'boot': '463224', 'skin': 'c08a6c', 'hair': '3a2a1e',
       'eyes': '2a1c14', 'belt': '4a3320', 'collar': '9c3a22', 'tank': '8a8580', 'band': 'a0582c', 'hand': 'b08060', 'sole': '33241a',
       'steel': '5d6268', 'brass': 'b08a3c'}
FAR = 0.8   # the far arm and leg in the shade of the body
def mat(name, far=False):
    key = 'rd_' + name + ('_far' if far else '')
    m = bpy.data.materials.get(key)
    if m: return m
    m = bpy.data.materials.new(key); m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']; h = COL[name]
    lin = [((int(h[i:i + 2], 16) / 255 * (FAR if far else 1.0)) ** 2.2) for i in (0, 2, 4)]
    b.inputs['Base Color'].default_value = (*lin, 1); b.inputs['Roughness'].default_value = 0.9
    if 'Specular IOR Level' in b.inputs: b.inputs['Specular IOR Level'].default_value = 0.1
    return m

# --- the mesh: cut where the clothes change, colour, puff, reshape (rest pose, metres) -----------------------
bm = bmesh.new(); bm.from_mesh(me.data)
deform = bm.verts.layers.deform.active
K = Mw.to_scale().x * S   # metres for one unit of the mesh
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.004 / K)
hip_z = J('UpperLeg.L').z; neck_z = J('Neck').z; palm_x = abs(J('Palm.L').x)
for co, no in [((0, 0, neck_z - 0.02), (0, 0, 1)), ((0, 0, hip_z + 0.13), (0, 0, 1)), ((0, 0, hip_z + 0.185), (0, 0, 1)),
               ((0, 0, 0.235), (0, 0, 1)), ((0, 0, 0.04), (0, 0, 1)), ((palm_x - 0.02, 0, 0), (1, 0, 0)), ((-(palm_x - 0.02), 0, 0), (1, 0, 0))]:
    pco = from_m(Vector(co)); pno = (Mi.to_3x3() @ Vector(no)).normalized()
    g = bm.verts[:] + bm.edges[:] + bm.faces[:]
    bmesh.ops.bisect_plane(bm, geom=g, plane_co=pco, plane_no=pno)
def parts_of(v):
    d = {}
    for gi, w in v[deform].items():
        n = groups.get(gi)
        if n in PART_OF: d[PART_OF[n]] = d.get(PART_OF[n], 0) + w
    t = sum(d.values()) or 1
    return {k: w / t for k, w in d.items()}
vparts = {v: parts_of(v) for v in bm.verts}
mats = [m.name for m in me.data.materials]
def clothe(part, m, c):
    z = c.z; side = part.split('.')[0]
    if m == 'Hair': return 'hair'
    if m == 'Eyes': return 'eyes'
    if side == 'head': return 'collar' if m == 'Shirt' else 'skin'
    if side == 'torso':
        if z < hip_z + 0.13: return 'trousers'
        if z < hip_z + 0.185: return 'belt'
        if m == 'Skin' and z > neck_z - 0.02: return 'skin'
        return 'jacket'
    if side == 'upper_arm': return 'sleeve'
    if side == 'forearm': return 'hand' if abs(c.x) > palm_x - 0.02 else 'sleeve'
    if side == 'thigh': return 'trousers'
    if side == 'shin': return ('sole' if z < 0.04 else 'boot') if z < 0.235 else 'trousers'
    return 'jacket'
names = list(COL)
me.data.materials.clear()
for n in names: me.data.materials.append(mat(n))
for n in names: me.data.materials.append(mat(n, True))
for f in bm.faces:
    share = {}
    for v in f.verts:
        for k, w in vparts[v].items(): share[k] = share.get(k, 0) + w
    part = max(share, key=share.get) if share else 'torso'
    c = to_m(f.calc_center_median())
    colour = clothe(part, mats[f.material_index] if f.material_index < len(mats) else 'Shirt', c)
    far = part.endswith('.R') and colour not in ('hair', 'eyes')
    f.material_index = names.index(colour) + (len(names) if far else 0)
    f.smooth = True
bm.normal_update()
PUFF = {'hair': 0.012, 'jacket': 0.022, 'sleeve': 0.016, 'trousers': 0.016, 'boot': 0.024, 'belt': 0.026, 'collar': 0.012}
push = {}
for f in bm.faces:
    a = PUFF.get(names[f.material_index % len(names)], 0.0)
    for v in f.verts: push[v] = max(push.get(v, 0), a)
moved = {}
for v in bm.verts:
    p = to_m(v.co); n = (Mw.to_3x3() @ v.normal).normalized()
    p = p + n * push.get(v, 0.0)
    w = vparts[v]
    if any(names[f.material_index % len(names)] == 'hair' for f in v.link_faces):   # tufts
        p = p + n * 0.016 * max(0.0, mathutils.noise.noise(p * 28.0) + 0.35)
    head = w.get('head', 0)
    if head: nz = J('Neck'); p = p.lerp(nz + (p - nz) * 0.95, head)
    for s in 'LR':   # smaller hands
        if w.get('forearm.' + s, 0) and abs(p.x) > palm_x - 0.02:
            wr = J('Palm.' + s); p = wr + (p - wr) * 0.7
    tor = w.get('torso', 0)
    if tor:   # a broader body, a fuller chest
        mid = (J('Torso').y + J('Hips').y) / 2
        q = Vector((p.x, mid + (p.y - mid) * 1.15, p.z))
        if q.y < -0.02 and hip_z + 0.25 < q.z < neck_z - 0.05: q.y -= 0.02
        p = p.lerp(q, tor)
    if p.z < 0.25 and (w.get('shin.L', 0) + w.get('shin.R', 0)) > 0.5:   # big work boots
        s = 'L' if p.x > 0 else 'R'; ax = J('Foot.' + s) * 1.0; ax.z = 0.12
        d = p - ax
        p = Vector((ax.x + d.x * 1.15, ax.y + d.y * (0.95 if d.y < 0 else 1.1), max(0.0, p.z + (0.025 if p.z > 0.04 else 0.0))))
    moved[v] = p
# the walker's proportions: longer thighs, a shorter shin and body (as build.py squashes the pieces)
THIGH_X, SHIN_X, BODY_X = 1.27, 0.94, 0.93
knee_z = J('LowerLeg.L').z
new_knee = knee_z * SHIN_X; new_hip = new_knee + (hip_z - knee_z) * THIGH_X
def stretch_z(z):
    if z <= knee_z: return z * SHIN_X
    if z <= hip_z: return new_knee + (z - knee_z) * THIGH_X
    return new_hip + (z - hip_z) * BODY_X
sh_z = J('UpperArm.L').z
ARMS = ('upper_arm', 'forearm')
for v, p in moved.items():
    w = vparts[v]; armw = sum(x for k, x in w.items() if k.split('.')[0] in ARMS)
    z = (1 - armw) * stretch_z(p.z) + armw * (p.z + stretch_z(sh_z) - sh_z)
    v.co = from_m(Vector((p.x, p.y, z)))
bm.to_mesh(me.data); bm.free()
me.data.update()
# the bones to match (the feet and their targets stay on the ground)
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode='EDIT')
AM = arm.matrix_world; AI = AM.inverted()
for eb in arm.data.edit_bones:
    if eb.name.startswith(('Foot', 'PoleTarget')) or eb.name == 'Bone': continue
    for end in ('head', 'tail'):
        p = (AM @ getattr(eb, end)) * S
        armw = 1.0 if eb.name.split('.')[0] in ('UpperArm', 'LowerArm', 'Palm', 'MiddleHand', 'Fingers', 'Thumb1', 'Thumb2') else 0.0
        z = (1 - armw) * stretch_z(p.z) + armw * (p.z + stretch_z(sh_z) - sh_z)
        setattr(eb, end, AI @ (Vector((p.x, p.y, z)) / S))
bpy.ops.object.mode_set(mode='OBJECT')
arm.data.pose_position = 'POSE'

# --- what is worn on top, riding on the bones -----------------------------------------------------------
def ride(ob, bone):
    bpy.context.view_layer.update()
    keep = ob.matrix_world.copy()
    ob.parent = arm; ob.parent_type = 'BONE'; ob.parent_bone = bone
    bpy.context.view_layer.update()
    ob.matrix_world = keep
def cyl(r, h, at, colour):
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=h, location=at, vertices=24)
    o = bpy.context.active_object; o.data.materials.append(mat(colour)); bpy.ops.object.shade_smooth(); return o
arm.data.pose_position = 'REST'; bpy.context.view_layer.update()
def Jn(name): return (arm.matrix_world @ arm.data.bones[name].head_local) * S
dg = bpy.context.evaluated_depsgraph_get(); ev = me.evaluated_get(dg).to_mesh()
pts = [to_m(v.co) for v in ev.vertices]
sh = Jn('UpperArm.L'); hipj = Jn('UpperLeg.L'); neck = Jn('Neck')
back_y = max(p.y for p in pts if hipj.z + 0.2 < p.z < sh.z - 0.05 and abs(p.x) < 0.15)
front_y = min(p.y for p in pts if abs(p.z - (hipj.z + 0.157 * BODY_X)) < 0.03 and abs(p.x) < 0.05)
me.evaluated_get(dg).to_mesh_clear()
tank_mid = Vector((0.0, back_y + 0.035, (sh.z + hipj.z) / 2 + 0.11 * BODY_X))
worn = []
for dx in (0.07, -0.07):
    worn.append((cyl(0.07, 0.42 * BODY_X, tank_mid + Vector((dx, 0, 0)), 'tank'), 'Torso'))
    for dz in (0.13, -0.13): worn.append((cyl(0.074, 0.045, tank_mid + Vector((dx, 0, dz * BODY_X)), 'band'), 'Torso'))
    worn.append((cyl(0.022, 0.06, tank_mid + Vector((dx, 0, 0.235 * BODY_X)), 'steel'), 'Torso'))
bpy.ops.mesh.primitive_torus_add(major_radius=0.078, minor_radius=0.02, location=(0, neck.y + 0.005, neck.z - 0.008))
o = bpy.context.active_object; o.data.materials.append(mat('collar')); o.scale = (1.0, 1.1, 1.0); o.rotation_euler = (math.radians(-12), 0, 0); worn.append((o, 'Torso'))
bpy.ops.mesh.primitive_torus_add(major_radius=0.066, minor_radius=0.022, location=(0, neck.y + 0.008, neck.z + 0.005))
o = bpy.context.active_object; o.data.materials.append(mat('collar')); o.scale = (1.0, 1.1, 1.35); o.rotation_euler = (math.radians(-15), 0, 0); worn.append((o, 'Neck'))
bpy.ops.mesh.primitive_cube_add(size=1, location=(0.0, front_y - 0.006, hipj.z + 0.157 * BODY_X)); o = bpy.context.active_object
o.scale = (0.07, 0.02, 0.05); o.data.materials.append(mat('brass')); worn.append((o, 'Hips'))
for o, bone in worn:   # into the model's own units, then onto the bone
    o.location = o.location / S; o.scale = o.scale / S; ride(o, bone)
sub = me.modifiers.new('sub', 'SUBSURF'); sub.levels = 1; sub.render_levels = 2
arm.data.pose_position = 'POSE'

# --- camera, light, the two passes --------------------------------------------------------------------
scene = bpy.context.scene
cam_data = bpy.data.cameras.new('cam'); cam_data.type = 'ORTHO'
cam = bpy.data.objects.new('cam', cam_data); scene.collection.objects.link(cam); scene.camera = cam
cam.rotation_euler = (math.pi / 2, 0, math.pi / 2)
sun = bpy.data.lights.new('sun', 'SUN'); sun.energy = 3.2; sun.angle = math.radians(20)
so = bpy.data.objects.new('sun', sun); scene.collection.objects.link(so); so.rotation_euler = (math.radians(50), 0, math.radians(50))
fill = bpy.data.lights.new('fill', 'SUN'); fill.energy = 0.7
fo = bpy.data.objects.new('fill', fill); scene.collection.objects.link(fo); fo.rotation_euler = (math.radians(100), 0, math.radians(150))
world = bpy.data.worlds.new('w'); scene.world = world; world.use_nodes = True
world.node_tree.nodes['Background'].inputs[0].default_value = (0.35, 0.33, 0.3, 1); world.node_tree.nodes['Background'].inputs[1].default_value = 0.6
scene.render.engine = 'CYCLES'; scene.cycles.samples = 32; scene.cycles.device = 'CPU'
scene.render.film_transparent = True; scene.render.image_settings.file_format = 'PNG'; scene.render.image_settings.color_mode = 'RGBA'
scene.view_settings.view_transform = 'Standard'; scene.render.dither_intensity = 0
def flat(on):
    for m in bpy.data.materials:
        if not m.name.startswith('rd_'): continue
        nt = m.node_tree; out = nt.nodes['Material Output']
        if on:
            e = nt.nodes.get('em') or nt.nodes.new('ShaderNodeEmission'); e.name = 'em'
            e.inputs[0].default_value = nt.nodes['Principled BSDF'].inputs['Base Color'].default_value
            nt.links.new(e.outputs[0], out.inputs[0])
        else:
            nt.links.new(nt.nodes['Principled BSDF'].outputs[0], out.inputs[0])
WIDE, TALL, BELOW = 1.7, 2.4, 0.15   # metres of picture across, up, and below the ground
W, H = int(WIDE * PXM) // 2 * 2, int(TALL * PXM) // 2 * 2
scene.render.resolution_x = W; scene.render.resolution_y = H
cam_data.ortho_scale = max(WIDE, TALL) / S
info = {'px_per_m': PXM, 'source': 'Quaternius "Man" (CC0), poly.pizza/m/HMnuH5geEG', 'clips': {}}
arm.animation_data_create()
for clip, every in CLIPS:
    action = [a for a in bpy.data.actions if a.name.endswith('Man_' + clip)][0]
    arm.animation_data.action = action
    first, last = int(action.frame_range[0]), int(action.frame_range[1])
    frames = []
    for n, f in enumerate(range(first, last, every)):
        scene.frame_set(f); bpy.context.view_layer.update()
        hips = (arm.matrix_world @ arm.pose.bones['Hips'].head) * S
        feet = [(arm.matrix_world @ arm.pose.bones['Foot.' + s].head) * S for s in 'LR']
        ground = Vector((0, hips.y, 0))   # straight under the hips, on the ground the feet walk on
        cy, cz = ground.y, ground.z - BELOW + TALL / 2
        cam.location = (5 / S, cy / S, cz / S)
        name = '%s_%d' % (clip.lower(), n)
        scene.render.filepath = os.path.join(OUT, name + '.png'); bpy.ops.render.render(write_still=True)
        flat(True); scene.cycles.samples = 4
        scene.render.filepath = os.path.join(OUT, name + '_flat.png'); bpy.ops.render.render(write_still=True)
        flat(False); scene.cycles.samples = 32
        # the camera looks along -x; the front (-y) is on the picture's right, as build.py renders
        px = lambda p: [round((cy - p.y) * PXM + W / 2, 1), round(H / 2 - (p.z - cz) * PXM, 1)]
        frames.append({'name': name, 'ground': px(ground), 'feet': [px(p) for p in feet], 'frame': f})
    info['clips'][clip.lower()] = {'fps': 24.0 / every, 'frames': frames}
    print(clip, len(frames))
info['size'] = [W, H]
json.dump(info, open(os.path.join(OUT, 'frames.json'), 'w'), indent=1)
