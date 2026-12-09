# Make the driver's body parts from Quaternius "Man" (CC0): recolour to the walker's clothes, add tank, collar,
# boots and belt, cut into parts, lay each limb straight down, render side-on (facing right) one by one.
import bpy, bmesh, mathutils, math, json, sys, os
from mathutils import Vector, Matrix
OUT = sys.argv[sys.argv.index('--')+1]
PXM = float(sys.argv[sys.argv.index('--')+2])   # render pixels per metre
os.makedirs(OUT, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath='/mnt/user-data/uploads/ragdoll_model/quaternius_man.glb')
bpy.data.objects.remove(bpy.data.objects['Icosphere'])
arm = bpy.data.objects['HumanArmature']; me = bpy.data.objects['BaseHuman']
arm.data.pose_position = 'REST'
bpy.context.view_layer.update()
S = 1.75 / 4.845
def J(name):  # a joint in metres, world
    return (arm.matrix_world @ arm.data.bones[name].head_local) * S
dg = bpy.context.evaluated_depsgraph_get()
src = me.evaluated_get(dg).to_mesh()
mats = [m.name for m in me.data.materials]
groups = {g.index: g.name for g in me.vertex_groups}
PART_OF = {'Head':'head','Neck':'head','Body':'torso','Hips':'torso','Abdomen':'torso','Torso':'torso',
           'Shoulder.L':'torso','Shoulder.R':'torso','UpperArm.L':'upper_arm.L','UpperArm.R':'upper_arm.R',
           'UpperLeg.L':'thigh.L','UpperLeg.R':'thigh.R','LowerLeg.L':'shin.L','LowerLeg.R':'shin.R','Foot.L':'shin.L','Foot.R':'shin.R'}
HANDS = ('LowerArm','Palm','MiddleHand','Fingers','Thumb1','Thumb2')
for s in ('L','R'):
    for h in HANDS: PART_OF[h+'.'+s] = 'forearm.'+s
HANDISH = {g for g in PART_OF if g.split('.')[0] in HANDS[1:]}
FOOTISH = {'Foot.L','Foot.R'}
# per-vertex part weights
vw = []
for v in src.vertices:
    d = {}
    hand = 0.0; foot = 0.0
    for g in v.groups:
        n = groups.get(g.group)
        if n in PART_OF:
            d[PART_OF[n]] = d.get(PART_OF[n], 0) + g.weight
            if n in HANDISH: hand += g.weight
            if n in FOOTISH: foot += g.weight
    t = sum(d.values()) or 1
    vw.append(({k: w/t for k, w in d.items()}, hand/t, foot/t))
COL = {'jacket':'5c4330','sleeve':'543d2b','trousers':'8f7f5a','boot':'463224','skin':'c98863','hand':'bd7d58','hair':'3a2a1e',
       'eyes':'2a1c14','belt':'8a6a42','collar':'c04a2c','tank':'8f9aa3','band':'6a4a2c'}
def mat(name):
    m = bpy.data.materials.get('rd_'+name)
    if m: return m
    m = bpy.data.materials.new('rd_'+name); m.use_nodes = True
    b = m.node_tree.nodes['Principled BSDF']
    c = Color = mathutils.Color(); h = COL[name]
    lin = [((int(h[i:i+2],16)/255) ** 2.2) for i in (0,2,4)]
    b.inputs['Base Color'].default_value = (*lin, 1); b.inputs['Roughness'].default_value = 0.9
    if 'Specular IOR Level' in b.inputs: b.inputs['Specular IOR Level'].default_value = 0.1
    return m
ws = [Vector(me.matrix_world @ v.co) * S for v in src.vertices]
hip_z = J('UpperLeg.L').z; belt_lo = hip_z - 0.02; belt_hi = hip_z + 0.08
def faces_for(part, share=0.3):
    out = []
    for p in src.polygons:
        tot = sum(vw[i][0].get(part, 0) for i in p.vertices) / len(p.vertices)
        if tot >= share: out.append(p)
    return out
def clothe(part, p):
    m = mats[p.material_index]
    zs = [ws[i].z for i in p.vertices]; z = sum(zs)/len(zs)
    hand = sum(vw[i][1] for i in p.vertices)/len(p.vertices)
    foot = sum(vw[i][2] for i in p.vertices)/len(p.vertices)
    if m == 'Hair': return 'hair'
    if m == 'Eyes': return 'eyes'
    if part == 'head':
        return 'skin' if m in ('Skin',) else ('collar' if m == 'Shirt' else 'skin')
    if part == 'torso':
        if z < hip_z + 0.13: return 'trousers'
        if z < hip_z + 0.185: return 'belt'
        if m == 'Skin' and z > J('Neck').z - 0.02: return 'skin'
        return 'jacket'
    if part.startswith('upper_arm'): return 'sleeve'
    if part.startswith('forearm'):
        xs = [ws[i].x for i in p.vertices]; return 'skin' if sum(xs)/len(xs) > J('Palm.L').x - 0.015 else 'sleeve'
    if part.startswith('thigh'): return 'trousers'
    if part.startswith('shin'): return 'boot' if z < 0.19 else 'trousers'
    return 'jacket'
def clothe2(part, m, c):
    z = c.z
    if m == 'Hair': return 'hair'
    if m == 'Eyes': return 'eyes'
    if part == 'head': return 'skin' if m != 'Shirt' else 'collar'
    if part == 'torso':
        if z < hip_z + 0.13: return 'trousers'
        if z < hip_z + 0.185: return 'belt'
        if m == 'Skin' and z > J('Neck').z - 0.02: return 'skin'
        return 'jacket'
    if part == 'upper_arm': return 'sleeve'
    if part == 'forearm': return 'hand' if c.x > J('Palm.L').x - 0.02 else 'sleeve'
    if part == 'thigh': return 'trousers'
    if part == 'shin': return 'boot' if z < 0.19 else 'trousers'
    return 'jacket'
CUTS = {'torso': [((0, 0, hip_z + 0.13), (0, 0, 1)), ((0, 0, hip_z + 0.185), (0, 0, 1))],
        'forearm': [((J('Palm.L').x - 0.02, 0, 0), (1, 0, 0))], 'shin': [((0, 0, 0.19), (0, 0, 1))]}
PUFF = {'hair':0.007,'jacket':0.022,'sleeve':0.016,'trousers':0.012,'boot':0.03,'belt':0.026,'collar':0.012}
def make(part):
    bm = bmesh.new(); vmap = {}
    keep = faces_for(part)
    for p in keep:
        vs = []
        for i in p.vertices:
            if i not in vmap: vmap[i] = bm.verts.new(ws[i])
            vs.append(vmap[i])
        try:
            f = bm.faces.new(vs); f.material_index = mats.index(mats[p.material_index])
        except ValueError: pass
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.004)
    for co, no in CUTS.get(part.split('.')[0], []):
        g = bm.verts[:] + bm.edges[:] + bm.faces[:]
        bmesh.ops.bisect_plane(bm, geom=g, plane_co=co, plane_no=no)
    for f in bm.faces:
        c = f.calc_center_median()
        f.material_index = list(COL).index(clothe2(part.split('.')[0], mats[f.material_index], c))
    bm.normal_update()
    # puff clothes out along their normals (a jacket, baggy trousers, big boots)
    push = {}
    for f in bm.faces:
        a = PUFF.get(list(COL)[f.material_index], 0.0)
        for v in f.verts: push[v] = max(push.get(v, 0), a)
    for v, a in push.items(): v.co += v.normal * a
    if part == 'head':   # a smaller head, as the walker's
        nz = J('Neck'); 
        for v in bm.verts: v.co = nz + (v.co - nz) * 0.95
    if part.startswith('forearm'):   # smaller hands
        wr = J('Palm.L')
        for v in bm.verts:
            if v.co.x > wr.x - 0.02: v.co = wr + (v.co - wr) * 0.75
    if part == 'torso':   # a fuller chest
        for v in bm.verts:
            if v.co.y < -0.02 and hip_z + 0.25 < v.co.z < J('Neck').z - 0.05: v.co.y -= 0.02
    if part.startswith('shin'):   # big work boots
        boot = [v for v in bm.verts if v.co.z < 0.2]
        ax = sum((v.co for v in boot), Vector()) / max(1, len(boot))
        for v in boot:
            d = v.co - ax
            v.co = Vector((ax.x + d.x * 1.25, ax.y + d.y * 1.2 - (0.025 if d.y < 0 else 0.0), max(0.0, v.co.z + (0.02 if v.co.z > 0.03 else 0.0))))
    bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary], sides=0)
    mesh = bpy.data.meshes.new(part); bm.to_mesh(mesh); bm.free()
    for c in COL: mesh.materials.append(mat(c))
    ob = bpy.data.objects.new(part, mesh); bpy.context.scene.collection.objects.link(ob)
    for p in mesh.polygons: p.use_smooth = True
    sub = ob.modifiers.new('sub', 'SUBSURF'); sub.levels = 2; sub.render_levels = 2
    return ob
def cyl(name, r, h, at, colour, parent):
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=h, location=at, vertices=24)
    o = bpy.context.active_object; o.name = name; o.data.materials.append(mat(colour)); o.parent = parent
    bpy.ops.object.shade_smooth()
    return o
parts = {}
for part in ['head','torso','upper_arm.L','forearm.L','thigh.L','shin.L']:
    parts[part] = make(part)
# joints (metres, world: x out to the left side, y back (front is -y), z up)
sh = J('UpperArm.L'); el = J('LowerArm.L'); hand = J('MiddleHand.L'); wrist = J('Palm.L')
hipj = J('UpperLeg.L'); knee = J('LowerLeg.L')
head_mid = (J('Head') + Vector((0, 0, 1.75))) / 2; head_mid.y = J('Head').y - 0.01
sole = Vector((knee.x, knee.y + 0.02, 0.0))
# lay the arm down: turn the arm pieces about the shoulder so the arm hangs straight
turn = Matrix.Rotation(-(math.atan2(-(el.z - sh.z), el.x - sh.x) + math.pi/2) * -1, 4, 'Y')
def hang(ob, pivot, ang):
    R = Matrix.Translation(pivot) @ Matrix.Rotation(ang, 4, 'Y') @ Matrix.Translation(-pivot)
    ob.data.transform(R)
ang = math.atan2(el.x - sh.x, -(el.z - sh.z))   # angle of the arm from straight down, about +y
hang(parts['upper_arm.L'], sh, ang); hang(parts['forearm.L'], sh, ang)
R = Matrix.Translation(sh) @ Matrix.Rotation(ang, 4, 'Y') @ Matrix.Translation(-sh)
el2 = R @ el; hand2 = R @ hand; wrist2 = R @ wrist
# bring the arm in beside the body: move arm pieces to x = shoulder x
for k in ('upper_arm.L', 'forearm.L'):
    pass
# tank on the back, collar at the neck, belt done by colour
back = min((v for v in ws), key=lambda v: 0)  # unused
tor = parts['torso']
back_y = max(v.co.y for v in tor.data.vertices if v.co.z > hipj.z + 0.2 and v.co.z < sh.z - 0.05)
tank_mid = Vector((0.0, back_y + 0.025, (sh.z + hipj.z) / 2 + 0.06))
t1 = cyl('tank1', 0.058, 0.34, tank_mid + Vector((0.07, 0, 0)), 'tank', None)
t2 = cyl('tank2', 0.058, 0.34, tank_mid + Vector((-0.07, 0, 0)), 'tank', None)
bands = [cyl('band%d' % i, 0.062, 0.04, tank_mid + Vector((dx, 0, dz)), 'band', None) for i, (dx, dz) in enumerate([(0.07, 0.1), (0.07, -0.1), (-0.07, 0.1), (-0.07, -0.1)])]
caps = [cyl('cap%d' % i, 0.025, 0.05, tank_mid + Vector((dx, 0, 0.19)), 'band', None) for i, dx in enumerate([0.07, -0.07])]
neck = J('Neck')
bpy.ops.mesh.primitive_torus_add(major_radius=0.07, minor_radius=0.026, location=(0, neck.y + 0.01, neck.z + 0.015))
col = bpy.context.active_object; col.name = 'collar'; col.data.materials.append(mat('collar'))
col.scale = (1.0, 1.1, 1.0); col.rotation_euler = (math.radians(-12), 0, 0)
bpy.ops.mesh.primitive_torus_add(major_radius=0.13, minor_radius=0.014, location=(0.11, (back_y + J('Neck').y) / 2 - 0.03, sh.z - 0.05))
strap = bpy.context.active_object; strap.rotation_euler = (0, math.pi / 2, 0); strap.scale = (1.4, 1.0, 1.0); strap.data.materials.append(mat('band'))
torso_extras = [t1, t2, col, strap] + bands + caps
# camera: looking from +x at the left side, the front (-y) on the image's right
scene = bpy.context.scene
cam_data = bpy.data.cameras.new('cam'); cam_data.type = 'ORTHO'
cam = bpy.data.objects.new('cam', cam_data); scene.collection.objects.link(cam); scene.camera = cam
cam.rotation_euler = (math.pi/2, 0, math.pi/2)   # looks toward -x; image right = -y? checked below
cam.location = (5, 0, 0)
right = cam.matrix_world.to_3x3() @ Vector((1, 0, 0))
print('image right is', right)
sun = bpy.data.lights.new('sun', 'SUN'); sun.energy = 3.2; sun.angle = math.radians(20)
so = bpy.data.objects.new('sun', sun); scene.collection.objects.link(so)
so.rotation_euler = (math.radians(50), 0, math.radians(50))  # from above, the camera side and the front
fill = bpy.data.lights.new('fill', 'SUN'); fill.energy = 0.7
fo = bpy.data.objects.new('fill', fill); scene.collection.objects.link(fo); fo.rotation_euler = (math.radians(100), 0, math.radians(150))
world = bpy.data.worlds.new('w'); scene.world = world; world.use_nodes = True
world.node_tree.nodes['Background'].inputs[0].default_value = (0.35, 0.33, 0.3, 1); world.node_tree.nodes['Background'].inputs[1].default_value = 0.6
scene.render.engine = 'CYCLES'; scene.cycles.samples = 48; scene.cycles.device = 'CPU'
scene.render.film_transparent = True; scene.render.image_settings.file_format = 'PNG'; scene.render.image_settings.color_mode = 'RGBA'
scene.view_settings.view_transform = 'Standard'; scene.render.dither_intensity = 0
def to_px(p, c, W, H):   # world point to pixel in an image centred on c (y,z plane)
    u = (p.y - c.y) * PXM + W / 2; v = -(p.z - c.z) * PXM + H / 2
    return [round(u, 2), round(v, 2)]
info = {'px_per_m': PXM, 'source': 'Quaternius "Man" (CC0), poly.pizza/m/HMnuH5geEG', 'parts': {}}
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
def render(name, obs, a, b, pad=0.12):
    for o in scene.objects:
        if o.type in ('MESH',): o.hide_render = o not in obs
    me.hide_render = True
    lo = Vector((9, 9, 9)); hi = Vector((-9, -9, -9))
    for o in obs:
        for v in o.data.vertices:
            w = o.matrix_world @ v.co
            lo = Vector(map(min, lo, w)); hi = Vector(map(max, hi, w))
    c = (lo + hi) / 2
    W = int((hi.y - lo.y + 2*pad) * PXM) // 2 * 2; H = int((hi.z - lo.z + 2*pad) * PXM) // 2 * 2
    scene.render.resolution_x = W; scene.render.resolution_y = H
    cam_data.ortho_scale = max(W, H) / PXM
    cam.location = (5, c.y, c.z)
    scene.render.filepath = os.path.join(OUT, name + '.png')
    bpy.ops.render.render(write_still=True)
    flat(True); scene.render.filepath = os.path.join(OUT, name + '_flat.png'); scene.cycles.samples = 4
    bpy.ops.render.render(write_still=True); flat(False); scene.cycles.samples = 48
    info['parts'][name] = {'from': to_px(a, c, W, H), 'to': to_px(b, c, W, H), 'size': [W, H]}
render('head', [parts['head']], sh, head_mid)
render('torso', [parts['torso']] + torso_extras, sh, hipj)
render('upper_arm', [parts['upper_arm.L']], sh, el2)
render('forearm', [parts['forearm.L']], el2, hand2)
render('thigh', [parts['thigh.L']], hipj, knee)
render('shin', [parts['shin.L']], knee, sole)
info['lengths'] = {'neck': (Vector((0, head_mid.y, head_mid.z)) - Vector((0, sh.y, sh.z))).length, 'spine': (Vector((0, sh.y, sh.z)) - Vector((0, hipj.y, hipj.z))).length,
    'upper_arm': (el2 - sh).length, 'forearm': (hand2 - el2).length, 'thigh': (knee - hipj).length, 'shin': (sole - knee).length,
    'shoulder_h': sh.z, 'hip_h': hipj.z, 'head_mid_h': head_mid.z}
json.dump(info, open(os.path.join(OUT, 'parts.json'), 'w'), indent=1)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, 'driver_parts.blend'))
print(json.dumps(info['lengths']))
