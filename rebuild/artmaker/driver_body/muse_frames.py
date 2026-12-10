# The driver as whole pictures from Muse's model (driver_rigged_apose.glb: Jim's chosen face, made by Muse with
# local AI tools, 34 bones bone_0..33, faces -y, 1.003 units tall for 1.78 m). Posed to joint points (Ragdoll's
# order): the model's own moves from clip_points.py, the rest from tests/_export_poses.gd. Renders each pose
# side-on, shaded and flat (the texture's own colours, no light), for paint_frames.py --free.
#   /tmp/bvenv/bin/python muse_frames.py -- MODEL.glb OUT PX_PER_M POINTS.json [POINTS.json ...] [--tools=DIR]
#       [--seat] [--only=clip,clip]
# --seat: the seat's poses (no feet kept on the ground; legs reach the floor), each with a <clip>_near picture of the
# near arm and leg alone, drawn in the game over the steering wheel and column.
# Each POINTS.json: {"clips": {name: {"frames": [[11 or 13 points]], "fps"?, "tool"?, "model_frames"?}},
# "hip"?: standing hip height of those points, m}. Points are scaled so that standing hips match this model's.
import bpy, bmesh, sys, os, json, math
from mathutils import Vector, Matrix, Quaternion
args = sys.argv[sys.argv.index('--') + 1:]
MODEL, OUT, PXM = args[0], args[1], float(args[2])
SOURCES = [a for a in args[3:] if not a.startswith('--')]
TOOLS = next((a[8:] for a in args if a.startswith('--tools=')), '')
ONLY = next((a[7:].split(',') for a in args if a.startswith('--only=')), None)
SEAT = '--seat' in args
PIECES = '--pieces' in args   # the jointed pieces for the thrown driver (RagdollView), not frames
HEIGHT = 1.78
CURL = math.radians(float(next((a[7:] for a in args if a.startswith('--curl=')), 35)))   # each finger joint
TWIST = math.radians(float(next((a[8:] for a in args if a.startswith('--twist=')), 90)))   # forearm turn, palm up to palm in
ARM_STRETCH = 1.35   # the model's arms are short (0.39 m shoulder to wrist for 1.78 m): drawn this much longer
FAR_DARK = 0.86       # the far arm and leg darker, as frames.py does
HEAD, SHOULDER, HIP, ELBOW, HAND, KNEE, FOOT, ELBOW_FAR, HAND_FAR, KNEE_FAR, FOOT_FAR = range(11)
os.makedirs(OUT, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=MODEL)
for o in list(bpy.data.objects):
    if o.name.startswith('Icosphere'):
        bpy.data.objects.remove(o)
arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
me = [o for o in bpy.data.objects if o.type == 'MESH'][0]
lowest = min((me.matrix_world @ v.co).z for v in me.data.vertices)
top = max((me.matrix_world @ v.co).z for v in me.data.vertices)
K = HEIGHT / (top - lowest)
# the trouser knees stand well out in front of the leg's line (the model's baggy knee pads) and read as huge knees
# side-on: what stands out past a line from the thigh's front to the shin's is pulled most of the way back to it
KNEE_KEPT = 0.35
_g = {g.index: g.name for g in me.vertex_groups}
_inv = me.matrix_world.inverted()
for v in me.data.vertices:
    if not v.groups or _g[max(v.groups, key=lambda g: g.weight).group] not in ('bone_26', 'bone_27', 'bone_30', 'bone_31'):
        continue
    w = me.matrix_world @ v.co; z = (w.z - lowest) * K
    if not 0.36 < z < 0.60: continue
    front = (-0.01 + (z - 0.36) / 0.24 * (-0.095 + 0.01)) / K   # -y is ahead
    if w.y < front:
        w.y = front + (w.y - front) * KNEE_KEPT
        v.co = _inv @ w
arm.scale = arm.scale * K; arm.location.z -= lowest * K
bpy.context.view_layer.update()

# the near side faces the camera at +x: bones 6-15 (arm) and 26-29 (leg); 16-25 and 30-33 are the far side
NEAR_ARM, FAR_ARM = ('bone_7', 'bone_8', 'bone_9'), ('bone_17', 'bone_18', 'bone_19')
NEAR_LEG, FAR_LEG = ('bone_26', 'bone_27', 'bone_28', 'bone_29'), ('bone_30', 'bone_31', 'bone_32', 'bone_33')
FAR_BONES = {'bone_%d' % i for i in list(range(16, 26)) + list(range(30, 34))}

# knees and elbows: the model's weights blend thigh into shin (and upper arm into forearm) over 15 cm, which swells
# a bent knee into a ball; the blend is narrowed about the joint (SHARP times steeper)
SHARP = 3.0
def sharpen(a, b):
    ga, gb = me.vertex_groups[a], me.vertex_groups[b]
    for v in me.data.vertices:
        w = {x.group: x.weight for x in v.groups}
        wa, wb = w.get(ga.index, 0.0), w.get(gb.index, 0.0)
        t = wa + wb
        if wa <= 0.0 or wb <= 0.0: continue
        share = min(max((wb / t - 0.5) * SHARP + 0.5, 0.0), 1.0)
        ga.add([v.index], t * (1.0 - share), 'REPLACE'); gb.add([v.index], t * share, 'REPLACE')
for a, b in (('bone_26', 'bone_27'), ('bone_30', 'bone_31'), ('bone_7', 'bone_8'), ('bone_17', 'bone_18')):
    sharpen(a, b)

# the far side darker: faces mostly weighted to far bones get a darkened copy of the material
mat = me.data.materials[0]
far = mat.copy(); far.name = 'far'
nt = far.node_tree; tex = nt.nodes['Image Texture']; bsdf = nt.nodes['Principled BSDF']
mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'; mix.blend_type = 'MULTIPLY'; mix.inputs['Factor'].default_value = 1.0
mix.inputs[7].default_value = (FAR_DARK, FAR_DARK, FAR_DARK, 1)
nt.links.new(tex.outputs['Color'], mix.inputs[6]); nt.links.new(mix.outputs[2], bsdf.inputs['Base Color'])
me.data.materials.append(far)
gname = {g.index: g.name for g in me.vertex_groups}
def far_share(v):
    t = sum(g.weight for g in v.groups); f = sum(g.weight for g in v.groups if gname[g.group] in FAR_BONES)
    return f / t if t else 0
share = [far_share(v) for v in me.data.vertices]
for p in me.data.polygons:
    if sum(share[i] for i in p.vertices) / len(p.vertices) > 0.5:
        p.material_index = 1

# the flat pass: the texture's colour as emission, nothing else
def emitting(m):
    nt = m.node_tree; e = nt.nodes.new('ShaderNodeEmission'); out = nt.nodes['Material Output']
    src = nt.nodes.get('Mix') or nt.nodes['Image Texture']
    nt.links.new(src.outputs[2] if src.bl_idname == 'ShaderNodeMix' else src.outputs['Color'], e.inputs['Color'])
    return e
flats = {m.name: (emitting(m), m.node_tree.nodes['Principled BSDF']) for m in me.data.materials}
tool_mats = []
def flat(on):
    for m in list(me.data.materials) + tool_mats:
        if flats.get(m.name) is None: continue
        e, b = flats[m.name]; out = m.node_tree.nodes['Material Output']
        m.node_tree.links.new((e.outputs['Emission'] if on else b.outputs['BSDF']), out.inputs['Surface'])
    scene.world.color = (0, 0, 0) if on else (0.55, 0.55, 0.55)
    light.hide_render = on; fill.hide_render = on

# longer arms: the arm bones stretched along their length, the hands kept their own size
bpy.context.view_layer.objects.active = arm
for s in (NEAR_ARM, FAR_ARM):
    arm.data.bones[s[2]].inherit_scale = 'NONE'
    for b in s[:2]:
        pb = arm.pose.bones[b]; pb.scale = (1.0, ARM_STRETCH, 1.0)
for b in arm.data.bones:   # a child of a stretched bone keeps its own size
    if b.parent and b.parent.name in (NEAR_ARM[0], FAR_ARM[0]) and b.name not in (NEAR_ARM[1], FAR_ARM[1]):
        b.inherit_scale = 'NONE'
arm.data.bones[NEAR_ARM[1]].inherit_scale = 'NONE'; arm.data.bones[FAR_ARM[1]].inherit_scale = 'NONE'
bpy.context.view_layer.update()
STRETCH = {pb.name: tuple(pb.scale) for pb in arm.pose.bones}

AW = arm.matrix_world
def at(b):   # a bone's head now, in metres (world)
    return AW @ arm.pose.bones[b].head
def side(dx, dy, across=0.0):   # a side-view direction (x ahead, y up) in world axes, leaning out by across
    return Vector((across, -dx, dy)).normalized()
def aim(bone, child, want):      # turn a bone about its head so its child's head lies along want (world)
    bpy.context.view_layer.update()
    pb = arm.pose.bones[bone]
    now = at(child) - at(bone)
    if now.length < 1e-6:
        return
    q = now.normalized().rotation_difference(want.normalized())
    h = AW @ pb.head
    Mw = AW @ pb.matrix
    Mw = Matrix.Translation(h) @ q.to_matrix().to_4x4() @ Matrix.Translation(-h) @ Mw
    pb.matrix = AW.inverted() @ Mw
    pb.scale = STRETCH[bone]

def turn_about(bone, R):   # turn a bone (and all it carries) about its head by a world rotation
    bpy.context.view_layer.update()
    pb = arm.pose.bones[bone]; h = AW @ pb.head
    pb.matrix = AW.inverted() @ Matrix.Translation(h) @ R @ Matrix.Translation(-h) @ AW @ pb.matrix
    pb.scale = STRETCH[bone]
    bpy.context.view_layer.update()
def legs_mid():
    return (at(NEAR_LEG[0]) + at(FAR_LEG[0])) / 2
def shoulders():
    return (at(NEAR_ARM[0]) + at(FAR_ARM[0])) / 2
def reset():
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4); pb.scale = STRETCH[pb.name]
    bpy.context.view_layer.update()
reset()
HIP_H = legs_mid().z
ARM_LEN = ((at(NEAR_ARM[1]) - at(NEAR_ARM[0])).length, (((at(NEAR_ARM[2]) + at('bone_12')) / 2) - at(NEAR_ARM[1])).length)
print('arm', [round(x, 3) for x in ARM_LEN])
LEG_LEN = ((at(NEAR_LEG[1]) - at(NEAR_LEG[0])).length, (at(NEAR_LEG[2]) - at(NEAR_LEG[1])).length)
ANKLE_H = at(NEAR_LEG[2]).z   # the ankle above the sole, standing
print('leg', [round(x, 3) for x in LEG_LEN], 'ankle', round(ANKLE_H, 3))
rest_feet = {s[2]: (AW @ arm.pose.bones[s[2]].matrix).to_3x3() for s in (NEAR_LEG, FAR_LEG)}
print('hips at', round(HIP_H, 3), 'shoulders', round(shoulders().z, 3))

SOLE_VERTS = [v.index for v in me.data.vertices
              if v.groups and gname[max(v.groups, key=lambda g: g.weight).group] in (NEAR_LEG[2], NEAR_LEG[3], FAR_LEG[2], FAR_LEG[3])]
def sole():   # the lowest point of the boots as posed, m
    dg = bpy.context.evaluated_depsgraph_get(); ev = me.evaluated_get(dg); m = ev.to_mesh()
    z = min((ev.matrix_world @ m.vertices[i].co).z for i in SOLE_VERTS)
    ev.to_mesh_clear()
    return z

def pose_to(p, scale, keep_feet):
    reset()
    P = [Vector((x * scale, y * scale)) for x, y in p]
    d = lambda a, b: side(*(P[b] - P[a]))
    # the hips where the points have them (bone_0 holds the whole body)
    want = Vector((legs_mid().x, -P[HIP].x, P[HIP].y))
    pb = arm.pose.bones['bone_0']
    pb.matrix = AW.inverted() @ Matrix.Translation(want - legs_mid()) @ AW @ pb.matrix
    bpy.context.view_layer.update()
    # the back: the spine's three bones share the turn from hips to shoulders
    now = shoulders() - legs_mid(); now.x = 0
    q = now.normalized().rotation_difference(d(HIP, SHOULDER))
    for b in ('bone_1', 'bone_2', 'bone_3'):
        pb = arm.pose.bones[b]; h = AW @ pb.head
        part = Quaternion().slerp(q, 1 / 3)
        pb.matrix = AW.inverted() @ Matrix.Translation(h) @ part.to_matrix().to_4x4() @ Matrix.Translation(-h) @ AW @ pb.matrix
        bpy.context.view_layer.update()
    # the head: nods at most 0.25 rad off the body's line
    body = (P[SHOULDER] - P[HIP]).normalized(); hd = (P[HEAD] - P[SHOULDER]).normalized()
    bend = max(-0.25, min(0.25, body.angle_signed(hd)))
    turn_about('bone_4', Matrix.Rotation(bend, 4, 'X'))   # the neck keeps its own set from the body, nodding by bend
    for (u, l, h), (e, w), out in ((NEAR_ARM, (ELBOW, HAND), 0.18), (FAR_ARM, (ELBOW_FAR, HAND_FAR), -0.18)):
        # the hand where the points put it from the shoulder (two-bone reach with this model's own arm lengths),
        # the elbow bent the way the points bend it
        sh2 = Vector((-at(u).y, at(u).z))
        want = sh2 + (P[w] - P[SHOULDER])
        a_len, b_len = ARM_LEN
        to = want - sh2; dist = max(min(to.length, a_len + b_len - 1e-3), abs(a_len - b_len) + 1e-3)
        way = to.normalized() if to.length > 1e-6 else Vector((0, -1))
        along = (a_len * a_len - b_len * b_len + dist * dist) / (2 * dist)
        up = math.sqrt(max(a_len * a_len - along * along, 0.0))
        across2 = Vector((-way.y, way.x))
        bend = 1.0 if (P[e] - P[SHOULDER]).cross(P[w] - P[SHOULDER]) < 0 else -1.0   # which side of the line the elbow is
        elbow = sh2 + way * along + across2 * up * bend
        hand = sh2 + way * dist
        aim(u, l, side(*(elbow - sh2), out))
        aim(l, h, side(*(hand - elbow), -out * 0.5))
    for (t, s, f, toe), (k, a) in ((NEAR_LEG, (KNEE, FOOT)), (FAR_LEG, (KNEE_FAR, FOOT_FAR))):
        if not SEAT:
            aim(t, s, d(HIP, k)); aim(s, f, d(k, a))
        else:   # in the seat the sole goes where the points put the foot (on the floor): two-bone reach, the knee
            hip2 = Vector((-at(t).y, at(t).z))   # bent up the way the points bend it
            want = P[a] + Vector((0.0, ANKLE_H))
            a_len, b_len = LEG_LEN
            to = want - hip2; dist = max(min(to.length, a_len + b_len - 1e-3), abs(a_len - b_len) + 1e-3)
            way = to.normalized()
            along = (a_len * a_len - b_len * b_len + dist * dist) / (2 * dist)
            up = math.sqrt(max(a_len * a_len - along * along, 0.0))
            bend = 1.0 if (P[k] - P[HIP]).cross(P[a] - P[HIP]) < 0 else -1.0
            knee = hip2 + way * along + Vector((-way.y, way.x)) * up * bend
            aim(t, s, side(*(knee - hip2))); aim(s, f, side(*(hip2 + way * dist - knee)))
        bpy.context.view_layer.update()
        pb = arm.pose.bones[f]   # the boot flat, as at rest
        Mw = AW @ pb.matrix
        pb.matrix = AW.inverted() @ Matrix.Translation(Mw.to_translation()) @ rest_feet[f].to_4x4()
    bpy.context.view_layer.update()
    # the hands straight on from the forearms (the model's rest pose has them cocked up at the wrist)
    for fore, hand, finger in ((NEAR_ARM[1], NEAR_ARM[2], 'bone_10'), (FAR_ARM[1], FAR_ARM[2], 'bone_20')):
        aim(hand, finger, at(hand) - at(fore))
    # the hands turned palm in, toward the body (the model's rest pose has them palm up): about the forearm
    for fore, hand, sign in ((NEAR_ARM[1], NEAR_ARM[2], 1.0), (FAR_ARM[1], FAR_ARM[2], -1.0)):
        axis = (at(hand) - at(fore)).normalized()
        turn_about(fore, Matrix.Rotation(sign * TWIST, 4, axis))
    for chain in (('bone_10', 'bone_11', 'bone_12'), ('bone_20', 'bone_21', 'bone_22')):   # the fingers half curled
        for b in chain:
            pb = arm.pose.bones[b]; R = (AW @ pb.matrix).to_3x3()
            axis = R.col[0].normalized()
            turn_about(b, Matrix.Rotation(CURL, 4, axis))
    bpy.context.view_layer.update()
    if keep_feet:   # on the ground: the lowest sole on it (the points' own foot heights are another body's ankles)
        low = sole()
        pb = arm.pose.bones['bone_0']
        pb.matrix = AW.inverted() @ Matrix.Translation(Vector((0, 0, -low))) @ AW @ pb.matrix
        bpy.context.view_layer.update()

# tools from pick.py --blend, held through the near hand
tools = {}
if TOOLS:
    for t in ('pick', 'shovel'):
        with bpy.data.libraries.load(os.path.join(TOOLS, t + '.blend')) as (src, dst):
            dst.objects = [n for n in src.objects if n not in ('c', 's')]
        holder = bpy.data.objects.new(t, None); bpy.context.scene.collection.objects.link(holder)
        for o in dst.objects:
            if o is None or o.type != 'MESH': continue
            bpy.context.scene.collection.objects.link(o); o.parent = holder
        tools[t] = holder
    for m in {m for h in tools.values() for c in h.children for m in c.data.materials if m}:
        b = m.node_tree.nodes['Principled BSDF']; e = m.node_tree.nodes.new('ShaderNodeEmission')
        e.inputs['Color'].default_value = b.inputs['Base Color'].default_value
        flats[m.name] = (e, b)
    tool_mats[:] = [m for m in bpy.data.materials if m.name in flats and m.name not in me.data.materials]
def hold(tool, end, head, scale, hand=None, level=False):   # the tool's handle through the near hand (as pick.py made it:
    for t, h in tools.items():                    # grip end at its origin, the head along -y, the side along x)
        for c in h.children: c.hide_render = t != tool
    if tool not in tools: return
    w = Vector((0, -(head[0] - end[0]), head[1] - end[1])).normalized()
    X = Vector((1, 0, 0)); Y = -w; Z = X.cross(Y)
    R = Matrix((X, Y, Z)).transposed().to_4x4()
    if level:   # a shovelful carried: the blade's face turned up, so the load sits on it
        R = Matrix.Rotation(math.pi / 2, 4, w) @ R
    grip = (at(NEAR_ARM[2]) + at('bone_12')) / 2   # the middle of the near hand
    along = (Vector(hand) - Vector(end)).dot(Vector((head[0] - end[0], head[1] - end[1])).normalized()) * scale
    o = tools[tool]; o.matrix_world = Matrix.Translation(Vector((grip.x + 0.03, grip.y, grip.z)) - w * along) @ R
scene = bpy.context.scene
scene.render.engine = 'CYCLES'; scene.cycles.samples = 32; scene.cycles.device = 'CPU'
scene.cycles.transparent_max_bounces = 128   # hidden pieces (--pieces) are see-through layers
scene.render.film_transparent = True
scene.view_settings.view_transform = 'Standard'
scene.world = bpy.data.worlds.new('w')
L = bpy.data.lights.new('sun', 'SUN'); L.energy = 3.2; L.angle = 0.3
L.use_shadow = False   # no cast shadows: the far arm and leg behind the body would go near black
light = bpy.data.objects.new('sun', L); scene.collection.objects.link(light)
light.rotation_euler = (math.radians(35), 0, math.radians(70))   # from up front, on the camera's side
F = bpy.data.lights.new('fill', 'SUN'); F.energy = 1.4; F.use_shadow = False
fill = bpy.data.objects.new('fill', F); scene.collection.objects.link(fill)
fill.rotation_euler = (math.radians(60), 0, math.radians(-110))  # from behind the far side, so the far arm and leg are not lost
cam_data = bpy.data.cameras.new('cam'); cam_data.type = 'ORTHO'
cam = bpy.data.objects.new('cam', cam_data); scene.collection.objects.link(cam); scene.camera = cam
cam.rotation_euler = (math.pi / 2, 0, math.pi / 2)   # looking along -x
WIDE, TALL, BELOW = 2.8, 3.0, 0.15
W, H = int(WIDE * PXM) // 2 * 2, int(TALL * PXM) // 2 * 2
scene.render.resolution_x = W; scene.render.resolution_y = H; cam_data.ortho_scale = max(WIDE, TALL)

def px(q, cz):   # a world point in the picture's pixels (the camera looks along -x: +y is the picture's right)
    return [round(q.y * PXM + W / 2, 1), round(H / 2 - (q.z - cz) * PXM, 1)]

if PIECES or SEAT:   # parts of the body alone: the rest of the faces see-through (a third material)
    hidden = bpy.data.materials.new('hidden'); hidden.use_nodes = True
    hn = hidden.node_tree; hn.nodes.remove(hn.nodes['Principled BSDF'])
    hn.links.new(hn.nodes.new('ShaderNodeBsdfTransparent').outputs[0], hn.nodes['Material Output'].inputs['Surface'])
    me.data.materials.append(hidden)
    flats['hidden'] = None
    def top_bone(v):
        return gname[max(v.groups, key=lambda g: g.weight).group] if len(v.groups) else ''
    vb = [top_bone(v) for v in me.data.vertices]
    face_bone = [max(set(vb[i] for i in p.vertices), key=lambda b: sum(1 for i in p.vertices if vb[i] == b)) for p in me.data.polygons]
    first = [p.material_index for p in me.data.polygons]
    def only(bones):   # show only the faces of these bones (None: all)
        for p, b, m in zip(me.data.polygons, face_bone, first):
            p.material_index = m if bones is None or b in bones else 2
# in the seat, the near arm and leg again on their own (seat_near): drawn over the steering wheel and column
NEAR_LIMBS = {'bone_%d' % i for i in list(range(7, 16)) + list(range(26, 30))}

if PIECES:
    # pieces by the bones that weigh most on each face; near side only (the far limbs are the same pictures)
    OF = {'head': ('bone_4', 'bone_5'), 'torso': ('bone_0', 'bone_1', 'bone_2', 'bone_3', 'bone_6', 'bone_16'),
          'upper_arm': ('bone_7',), 'forearm': tuple('bone_%d' % i for i in range(8, 16)),
          'thigh': ('bone_26',), 'shin': ('bone_27', 'bone_28', 'bone_29')}
    # standing straight, arms hanging a little ahead
    st = [[0, 1.62], [0, 1.37], [0, 0.88], [0.02, 1.08], [0.06, 0.78], [0.01, 0.47], [0, 0.0], [0.02, 1.08], [0.06, 0.78], [0.01, 0.47], [0, 0.0]]
    pose_to(st, 1.0, True)
    sh, hip = shoulders(), legs_mid()
    head_top = max((AW @ arm.pose.bones['bone_5'].head).z, max((me.matrix_world @ v.co).z for v in me.data.vertices))
    head_mid = at('bone_5'); head_mid.z = (head_mid.z + HEIGHT) / 2
    hand_mid = (at('bone_9') + at('bone_12')) / 2
    sole = at('bone_28'); sole.z = 0.0
    ends = {'head': (sh, head_mid), 'torso': (sh, hip), 'upper_arm': (at('bone_7'), at('bone_8')),
            'forearm': (at('bone_8'), hand_mid), 'thigh': (at('bone_26'), at('bone_27')), 'shin': (at('bone_27'), sole)}
    info = {'px_per_m': PXM, 'source': 'Muse driver (Jim\'s chosen face), driver_rigged_apose.glb', 'clips': {}}
    cz = -BELOW + TALL / 2; cam.location = (5.0, 0.0, cz)
    for name, bones in OF.items():
        only(bones)
        scene.render.filepath = os.path.join(OUT, name + '.png'); bpy.ops.render.render(write_still=True)
        flat(True); scene.cycles.samples = 4
        scene.render.filepath = os.path.join(OUT, name + '_flat.png'); bpy.ops.render.render(write_still=True)
        flat(False); scene.cycles.samples = 32
        a, b = ends[name]
        info['clips'][name] = {'fps': 1.0, 'frames': [{'name': name, 'ground': px(a, cz), 'to': px(b, cz), 'frame': 0}]}
        print(name, round((b - a).length, 3))
    json.dump(info, open(os.path.join(OUT, 'frames.json'), 'w'), indent=1)
    sys.exit(0)

info = {'px_per_m': PXM, 'source': 'Muse driver (Jim\'s chosen face), driver_rigged_apose.glb', 'clips': {}}
for path in SOURCES:
    src = json.load(open(path))
    for clip, c in src['clips'].items():
        if ONLY and clip not in ONLY: continue
        # scale the points so their standing hips meet this model's
        stand = src.get('hip') or c['frames'][0][HIP][1]
        scale = HIP_H / stand
        frames = []; near_frames = []
        for n, p in enumerate(c['frames']):
            pose_to(p[:11], scale, not SEAT and clip != 'climb')
            hold(c.get('tool', ''), p[11] if len(p) > 12 else None, p[12] if len(p) > 12 else None, scale, p[HAND], clip in ('carry', 'hold'))
            cz = -BELOW + TALL / 2
            cam.location = (5.0, 0.0, cz)
            name = '%s_%d' % (clip, n)
            scene.render.filepath = os.path.join(OUT, name + '.png'); bpy.ops.render.render(write_still=True)
            flat(True); scene.cycles.samples = 4
            scene.render.filepath = os.path.join(OUT, name + '_flat.png'); bpy.ops.render.render(write_still=True)
            flat(False); scene.cycles.samples = 32
            ground = Vector((0, 0, 0))
            px = lambda q: [round((0.0 - q.y) * PXM + W / 2, 1), round(H / 2 - (q.z - cz) * PXM, 1)]
            frames.append({'name': name, 'ground': px(ground), 'frame': (c.get('model_frames') or list(range(len(c['frames']))))[n]})
            if SEAT:
                only(NEAR_LIMBS)
                near = '%s_near_%d' % (clip, n)
                scene.render.filepath = os.path.join(OUT, near + '.png'); bpy.ops.render.render(write_still=True)
                flat(True); scene.cycles.samples = 4
                scene.render.filepath = os.path.join(OUT, near + '_flat.png'); bpy.ops.render.render(write_still=True)
                flat(False); scene.cycles.samples = 32
                only(None)
                near_frames.append(dict(frames[-1], name=near))
        info['clips'][clip] = {'fps': c.get('fps') or (len(c['frames']) / c['seconds'] if c.get('seconds') else 1.0), 'frames': frames, 'scale': scale}
        if near_frames:
            info['clips'][clip + '_near'] = dict(info['clips'][clip], frames=near_frames)
        print(clip, len(frames))
json.dump(info, open(os.path.join(OUT, 'frames.json'), 'w'), indent=1)
