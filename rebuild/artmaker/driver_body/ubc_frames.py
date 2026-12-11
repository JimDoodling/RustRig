# The driver as whole pictures from Quaternius's Universal Base Characters, dressed by ubc_dress.py (Jim 2026-12-10:
# "Try Quaternius and Kenney"). Standing, walking, running and jumping are his Universal Animation Library moves as
# they are; the poses those libraries have no move for (pick, shovel, ladder, a shovelful held and carried, the seat)
# are the model posed to the jointed body's points from tests/_export_poses.gd, as muse_frames.py did. Renders each
# frame side-on, shaded and flat (the colours alone, no light), for paint_frames.py --free.
#   /tmp/bvenv/bin/python ubc_frames.py -- PACKS OUT PX_PER_M [--moves] [POINTS.json ...] [--tools=DIR] [--seat]
#       [--pieces] [--only=clip,clip]
# PACKS: the folder the three Standard zips were unpacked into, one folder each (see ubc_dress.py).
# --moves: idle, walk, run and jump from the libraries (with each loop's stride measured from the root motion files).
import bpy, sys, os, json, math
from mathutils import Vector, Matrix, Quaternion
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import ubc_dress as U
args = sys.argv[sys.argv.index('--') + 1:]
PACKS, OUT, PXM = args[0], args[1], float(args[2])
SOURCES = [a for a in args[3:] if not a.startswith('--')]
TOOLS = next((a[8:] for a in args if a.startswith('--tools=')), '')
ONLY = next((a[7:].split(',') for a in args if a.startswith('--only=')), None)
SEAT = '--seat' in args
PIECES = '--pieces' in args
MOVES = '--moves' in args
CURL = math.radians(float(next((a[7:] for a in args if a.startswith('--curl=')), 30)))   # each finger joint, posed clips
FAR_DARK = 0.86
HEAD, SHOULDER, HIP, ELBOW, HAND, KNEE, FOOT, ELBOW_FAR, HAND_FAR, KNEE_FAR, FOOT_FAR = range(11)
os.makedirs(OUT, exist_ok=True)

arm, me, ACTS = U.load(PACKS)
hair = [o for o in bpy.data.objects if o.type == 'MESH' and o is not me]
gname = {g.index: g.name for g in me.vertex_groups}
AW = arm.matrix_world

# the model faces -y; its left side is at +x, toward the camera: the near side is the left
NEAR_ARM, FAR_ARM = ('upperarm_l', 'lowerarm_l', 'hand_l'), ('upperarm_r', 'lowerarm_r', 'hand_r')
NEAR_LEG, FAR_LEG = ('thigh_l', 'calf_l', 'foot_l', 'ball_l'), ('thigh_r', 'calf_r', 'foot_r', 'ball_r')
FAR_BONES = {b.name for b in arm.data.bones if b.name.endswith('_r')}
NEAR_LIMBS = {b.name for b in arm.data.bones if b.name.endswith('_l') and not b.name.startswith('clavicle')}
FINGERS = ('index', 'middle', 'ring', 'pinky')

# the far side darker: faces mostly weighted to far bones get a darkened copy of the material
mat = me.data.materials[0]
far = mat.copy(); far.name = 'far'
nt = far.node_tree; src = nt.nodes[mat['flat_src']]; bsdf = nt.nodes['Principled BSDF']
mul = nt.nodes.new('ShaderNodeMix'); mul.data_type = 'RGBA'; mul.blend_type = 'MULTIPLY'; mul.inputs['Factor'].default_value = 1.0
mul.inputs[7].default_value = (FAR_DARK, FAR_DARK, FAR_DARK, 1)
nt.links.new(src.outputs[2], mul.inputs[6]); nt.links.new(mul.outputs[2], bsdf.inputs['Base Color'])
far['flat_src'] = mul.name
me.data.materials.append(far)
def far_share(v):
    t = sum(g.weight for g in v.groups); f = sum(g.weight for g in v.groups if gname[g.group] in FAR_BONES)
    return f / t if t else 0
share = [far_share(v) for v in me.data.vertices]
for p in me.data.polygons:
    if sum(share[i] for i in p.vertices) / len(p.vertices) > 0.5:
        p.material_index = 1

# the flat pass: each material's colour as emission, nothing else
def emitting(m):
    nt = m.node_tree; e = nt.nodes.new('ShaderNodeEmission'); b = nt.nodes['Principled BSDF']
    if m.get('flat_src'):
        nt.links.new(nt.nodes[m['flat_src']].outputs[2], e.inputs['Color'])
    elif b.inputs['Base Color'].links:
        nt.links.new(b.inputs['Base Color'].links[0].from_socket, e.inputs['Color'])
    else:
        e.inputs['Color'].default_value = b.inputs['Base Color'].default_value
    return e
flats = {}
for m in set(list(me.data.materials) + [m for o in hair for m in o.data.materials]):
    if m.use_nodes and m.node_tree.nodes.get('Principled BSDF'):
        flats[m.name] = (emitting(m), m.node_tree.nodes['Principled BSDF'])
tool_mats = []
def flat(on):
    for m in bpy.data.materials:
        if flats.get(m.name) is None: continue
        e, b = flats[m.name]; out = m.node_tree.nodes['Material Output']
        m.node_tree.links.new((e.outputs['Emission'] if on else b.outputs['BSDF']), out.inputs['Surface'])
    scene.world.color = (0, 0, 0) if on else (0.55, 0.55, 0.55)
    light.hide_render = on; fill.hide_render = on

def at(b):   # a bone's head now, in metres (world)
    return AW @ arm.pose.bones[b].head
def side(dx, dy, across=0.0):   # a side-view direction (x ahead, y up) in world axes, leaning out by across
    return Vector((across, -dx, dy)).normalized()
def aim(bone, child, want):      # turn a bone about its head so its child's head lies along want (world)
    bpy.context.view_layer.update()
    pb = arm.pose.bones[bone]
    now = at(child) - at(bone)
    if now.length < 1e-6: return
    q = now.normalized().rotation_difference(want.normalized())
    h = AW @ pb.head
    pb.matrix = AW.inverted() @ Matrix.Translation(h) @ q.to_matrix().to_4x4() @ Matrix.Translation(-h) @ AW @ pb.matrix
def turn_about(bone, R):   # turn a bone (and all it carries) about its head by a world rotation
    bpy.context.view_layer.update()
    pb = arm.pose.bones[bone]; h = AW @ pb.head
    pb.matrix = AW.inverted() @ Matrix.Translation(h) @ R @ Matrix.Translation(-h) @ AW @ pb.matrix
    bpy.context.view_layer.update()
def legs_mid():
    return (at(NEAR_LEG[0]) + at(FAR_LEG[0])) / 2
def shoulders():
    return (at(NEAR_ARM[0]) + at(FAR_ARM[0])) / 2
def mid_hand(s):   # the middle of a hand: between the wrist and the middle finger's knuckle
    return (at(s[2]) + at('middle_01' + s[2][-2:])) / 2
def reset():
    arm.animation_data.action = None
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()
reset()
HIP_H = legs_mid().z
ARM_LEN = ((at(NEAR_ARM[1]) - at(NEAR_ARM[0])).length, (mid_hand(NEAR_ARM) - at(NEAR_ARM[1])).length)
LEG_LEN = ((at(NEAR_LEG[1]) - at(NEAR_LEG[0])).length, (at(NEAR_LEG[2]) - at(NEAR_LEG[1])).length)
ANKLE_H = at(NEAR_LEG[2]).z
print('hips', round(HIP_H, 3), 'arm', [round(x, 3) for x in ARM_LEN], 'leg', [round(x, 3) for x in LEG_LEN], 'ankle', round(ANKLE_H, 3))
rest_feet = {s[2]: (AW @ arm.pose.bones[s[2]].matrix).to_3x3() for s in (NEAR_LEG, FAR_LEG)}
rest_hands = {s[2]: (AW @ arm.pose.bones[s[2]].matrix).to_3x3() for s in (NEAR_ARM, FAR_ARM)}

SOLE_VERTS = [v.index for v in me.data.vertices
              if v.groups and gname[max(v.groups, key=lambda g: g.weight).group] in (NEAR_LEG[2], NEAR_LEG[3], FAR_LEG[2], FAR_LEG[3])]
def sole():   # the lowest point of the boots as posed, m
    dg = bpy.context.evaluated_depsgraph_get(); ev = me.evaluated_get(dg); m = ev.to_mesh()
    z = min((ev.matrix_world @ m.vertices[i].co).z for i in SOLE_VERTS)
    ev.to_mesh_clear()
    return z
def lift_by(dz):   # the whole body up or down (the root bone carries it all)
    pb = arm.pose.bones['root']
    pb.matrix = AW.inverted() @ Matrix.Translation(Vector((0, 0, dz))) @ AW @ pb.matrix
    bpy.context.view_layer.update()

def reach(root2, want, lens, bend_sign):   # two-bone reach in the side view: (joint, end) from root toward want
    a_len, b_len = lens
    to = want - root2; dist = max(min(to.length, a_len + b_len - 1e-3), abs(a_len - b_len) + 1e-3)
    way = to.normalized() if to.length > 1e-6 else Vector((0, -1))
    along = (a_len * a_len - b_len * b_len + dist * dist) / (2 * dist)
    up = math.sqrt(max(a_len * a_len - along * along, 0.0))
    joint = root2 + way * along + Vector((-way.y, way.x)) * up * bend_sign
    return joint, root2 + way * dist
flat2 = lambda v: Vector((-v.y, v.z))   # a world point in the side view (x ahead, y up)

def pose_to(p, scale, keep_feet):
    reset()
    P = [Vector((x * scale, y * scale)) for x, y in p]
    d = lambda a, b: side(*(P[b] - P[a]))
    want = Vector((legs_mid().x, -P[HIP].x, P[HIP].y))
    pb = arm.pose.bones['root']
    pb.matrix = AW.inverted() @ Matrix.Translation(want - legs_mid()) @ AW @ pb.matrix
    bpy.context.view_layer.update()
    now = shoulders() - legs_mid(); now.x = 0
    q = now.normalized().rotation_difference(d(HIP, SHOULDER))
    for b in ('spine_01', 'spine_02', 'spine_03'):
        turn_about(b, Quaternion().slerp(q, 1 / 3).to_matrix().to_4x4())
    body = (P[SHOULDER] - P[HIP]).normalized(); hd = (P[HEAD] - P[SHOULDER]).normalized()
    turn_about('neck_01', Matrix.Rotation(max(-0.25, min(0.25, body.angle_signed(hd))), 4, 'X'))
    for (u, l, h), (e, w), out in ((NEAR_ARM, (ELBOW, HAND), 0.18), (FAR_ARM, (ELBOW_FAR, HAND_FAR), -0.18)):
        sh2 = flat2(at(u))
        bend = 1.0 if (P[e] - P[SHOULDER]).cross(P[w] - P[SHOULDER]) < 0 else -1.0
        elbow, hand = reach(sh2, sh2 + (P[w] - P[SHOULDER]), ARM_LEN, bend)
        aim(u, l, side(*(elbow - sh2), out))
        bpy.context.view_layer.update()
        aim(l, h, side(*(hand - elbow), -out * 0.5))
    for (t, s, f, toe), (k, a) in ((NEAR_LEG, (KNEE, FOOT)), (FAR_LEG, (KNEE_FAR, FOOT_FAR))):
        if not SEAT:
            aim(t, s, d(HIP, k)); aim(s, f, d(k, a))
        else:   # in the seat the sole goes where the points put the foot (the cockpit floor)
            hip2 = flat2(at(t))
            bend = 1.0 if (P[k] - P[HIP]).cross(P[a] - P[HIP]) < 0 else -1.0
            knee, ankle = reach(hip2, P[a] + Vector((0.0, ANKLE_H)), LEG_LEN, bend)
            aim(t, s, side(*(knee - hip2))); aim(s, f, side(*(ankle - knee)))
        bpy.context.view_layer.update()
        pb = arm.pose.bones[f]   # the boot flat, as at rest
        pb.matrix = AW.inverted() @ Matrix.Translation((AW @ pb.matrix).to_translation()) @ rest_feet[f].to_4x4()
    bpy.context.view_layer.update()
    # the hands straight on from the forearms, palms in toward the body, fingers half curled round a grip
    for fore, hand, sign in ((NEAR_ARM[1], NEAR_ARM[2], 1.0), (FAR_ARM[1], FAR_ARM[2], -1.0)):
        aim(hand, 'middle_01' + hand[-2:], at(hand) - at(fore))
    for s in ('_l', '_r'):
        for f in FINGERS:
            for i in (1, 2, 3):
                b = '%s_0%d%s' % (f, i, s); pb = arm.pose.bones[b]
                R = (AW @ pb.matrix).to_3x3()
                turn_about(b, Matrix.Rotation(CURL, 4, R.col[2].normalized()))
    bpy.context.view_layer.update()
    if keep_feet:
        lift_by(-sole())

# tools from pick.py --blend, held through the near hand
tools = {}
if TOOLS:
    for t in ('pick', 'shovel'):
        with bpy.data.libraries.load(os.path.join(TOOLS, t + '.blend')) as (src_, dst):
            dst.objects = [n for n in src_.objects if n not in ('c', 's')]
        holder = bpy.data.objects.new(t, None); bpy.context.scene.collection.objects.link(holder)
        for o in dst.objects:
            if o is None or o.type != 'MESH': continue
            bpy.context.scene.collection.objects.link(o); o.parent = holder
        tools[t] = holder
    for m in {m for h in tools.values() for c in h.children for m in c.data.materials if m}:
        b = m.node_tree.nodes['Principled BSDF']; e = m.node_tree.nodes.new('ShaderNodeEmission')
        e.inputs['Color'].default_value = b.inputs['Base Color'].default_value
        flats[m.name] = (e, b)
def hold(tool, end, head, scale, hand=None, level=False):
    for t, h in tools.items():
        for c in h.children: c.hide_render = t != tool
    if tool not in tools: return
    w = Vector((0, -(head[0] - end[0]), head[1] - end[1])).normalized()
    X = Vector((1, 0, 0)); Y = -w; Z = X.cross(Y)
    R = Matrix((X, Y, Z)).transposed().to_4x4()
    if level: R = Matrix.Rotation(math.pi / 2, 4, w) @ R
    grip = mid_hand(NEAR_ARM)
    along = (Vector(hand) - Vector(end)).dot(Vector((head[0] - end[0], head[1] - end[1])).normalized()) * scale
    tools[tool].matrix_world = Matrix.Translation(Vector((grip.x + 0.03, grip.y, grip.z)) - w * along) @ R

scene = bpy.context.scene
scene.render.engine = 'CYCLES'; scene.cycles.samples = 32; scene.cycles.device = 'CPU'
scene.cycles.transparent_max_bounces = 128
scene.render.film_transparent = True
scene.view_settings.view_transform = 'Standard'
scene.world = bpy.data.worlds.new('w')
L = bpy.data.lights.new('sun', 'SUN'); L.energy = 3.2; L.angle = 0.3; L.use_shadow = False
light = bpy.data.objects.new('sun', L); scene.collection.objects.link(light)
light.rotation_euler = (math.radians(35), 0, math.radians(70))
F = bpy.data.lights.new('fill', 'SUN'); F.energy = 1.4; F.use_shadow = False
fill = bpy.data.objects.new('fill', F); scene.collection.objects.link(fill)
fill.rotation_euler = (math.radians(60), 0, math.radians(-110))
cam_data = bpy.data.cameras.new('cam'); cam_data.type = 'ORTHO'
cam = bpy.data.objects.new('cam', cam_data); scene.collection.objects.link(cam); scene.camera = cam
cam.rotation_euler = (math.pi / 2, 0, math.pi / 2)   # looking along -x
WIDE, TALL, BELOW = 2.8, 3.0, 0.15
W, H = int(WIDE * PXM) // 2 * 2, int(TALL * PXM) // 2 * 2
scene.render.resolution_x = W; scene.render.resolution_y = H; cam_data.ortho_scale = max(WIDE, TALL)
CZ = -BELOW + TALL / 2; cam.location = (5.0, 0.0, CZ)
def px(q):   # a world point in the picture's pixels (+y is the picture's right; paint_frames mirrors it to face right)
    return [round(q.y * PXM + W / 2, 1), round(H / 2 - (q.z - CZ) * PXM, 1)]
def ground_px():   # the point on the ground under the hips
    q = legs_mid(); q.z = 0.0
    return [round(-q.y * PXM + W / 2, 1), round(H / 2 - (0.0 - CZ) * PXM, 1)]

def shoot(name, samples=32):
    scene.cycles.samples = samples
    scene.render.filepath = os.path.join(OUT, name + '.png'); bpy.ops.render.render(write_still=True)
    flat(True); scene.cycles.samples = 4
    scene.render.filepath = os.path.join(OUT, name + '_flat.png'); bpy.ops.render.render(write_still=True)
    flat(False)

if PIECES or SEAT:   # parts of the body alone: the rest of the faces see-through
    hidden = bpy.data.materials.new('hidden'); hidden.use_nodes = True
    hn = hidden.node_tree; hn.nodes.remove(hn.nodes['Principled BSDF'])
    hn.links.new(hn.nodes.new('ShaderNodeBsdfTransparent').outputs[0], hn.nodes['Material Output'].inputs['Surface'])
    me.data.materials.append(hidden)
    vb = [gname[max(v.groups, key=lambda g: g.weight).group] if len(v.groups) else '' for v in me.data.vertices]
    face_bone = [max(set(vb[i] for i in p.vertices), key=lambda b: sum(1 for i in p.vertices if vb[i] == b)) for p in me.data.polygons]
    first = [p.material_index for p in me.data.polygons]
    HIDDEN = len(me.data.materials) - 1
    def only(bones):   # show only the faces of these bones (None: all); the hair goes with the head
        for p, b, m in zip(me.data.polygons, face_bone, first):
            p.material_index = m if bones is None or b in bones else HIDDEN
        for o in hair: o.hide_render = not (bones is None or 'Head' in bones)

info = {'px_per_m': PXM, 'source': 'Quaternius Universal Base Characters (CC0), dressed as the driver; moves from his Universal Animation Library 1 and 2 (CC0)', 'clips': {}}

if PIECES:
    OF = {'head': ('Head', 'neck_01'), 'torso': ('root', 'pelvis', 'spine_01', 'spine_02', 'spine_03', 'clavicle_l', 'clavicle_r'),
          'upper_arm': ('upperarm_l',), 'forearm': tuple(b.name for b in arm.data.bones if b.name.endswith('_l') and b.name.split('_')[0] in ('lowerarm', 'hand', 'index', 'middle', 'ring', 'pinky', 'thumb')),
          'thigh': ('thigh_l',), 'shin': ('calf_l', 'foot_l', 'ball_l')}
    st = [[0, 1.62], [0, 1.37], [0, 0.88], [0.02, 1.08], [0.06, 0.78], [0.01, 0.47], [0, 0.0], [0.02, 1.08], [0.06, 0.78], [0.01, 0.47], [0, 0.0]]
    pose_to(st, HIP_H / 0.88, True)
    sh, hip = shoulders(), legs_mid()
    head_mid = at('Head'); head_mid.z = (head_mid.z + U.HEIGHT) / 2
    sole_pt = at('foot_l'); sole_pt.z = 0.0
    ends = {'head': (sh, head_mid), 'torso': (sh, hip), 'upper_arm': (at('upperarm_l'), at('lowerarm_l')),
            'forearm': (at('lowerarm_l'), mid_hand(NEAR_ARM)), 'thigh': (at('thigh_l'), at('calf_l')), 'shin': (at('calf_l'), sole_pt)}
    for name, bones in OF.items():
        only(set(bones))
        shoot(name)
        a, b = ends[name]
        info['clips'][name] = {'fps': 1.0, 'frames': [{'name': name, 'ground': px(a), 'to': px(b), 'frame': 0}]}
        print(name, round((b - a).length, 3))
    json.dump(info, open(os.path.join(OUT, 'frames.json'), 'w'), indent=1)
    sys.exit(0)

if MOVES:
    # each clip: (library move, frames of it to render, fps the game plays them at, model-frame labels)
    # labels are the old model's frame numbers (24 a second) that WalkerFrames' jump constants name: leaving the
    # ground 8, at the top 12, reaching for the ground 16, landed 17, standing again 23
    JUMP = [('Jump_Start', 0, 0), ('Jump_Start', 1, 4), ('Jump_Start', 3, 8), ('Jump_Start', 6, 10), ('Jump_Start', 9, 12),
            ('Jump_Start', 18, 14), ('Jump_Land', 0, 16), ('Jump_Land', 3, 17), ('Jump_Land', 6, 18), ('Jump_Land', 10, 20),
            ('Jump_Land', 15, 21), ('Jump_Land', 20, 23)]
    walk_n = int(ACTS['Walk_Loop'].frame_range[1]); run_n = int(ACTS['Jog_Fwd_Loop'].frame_range[1])
    clips = {
        'idle': ([('Idle_Loop', f, f) for f in range(0, 60, 3)], 10.0),
        'walk': ([('Walk_Loop', f, f) for f in range(walk_n)], 30.0),
        'run': ([('Jog_Fwd_Loop', f, f) for f in range(run_n)], 30.0),
        'jump': (JUMP, 24.0),
    }
    for clip, (shots, fps) in clips.items():
        if ONLY and clip not in ONLY: continue
        frames = []
        for n, (act, f, label) in enumerate(shots):
            reset(); U.play(arm, ACTS[act], f)
            lift_by(-sole())   # the lowest boot on the ground (in the air the game lifts the whole picture)
            name = '%s_%d' % (clip, n)
            shoot(name)
            frames.append({'name': name, 'ground': ground_px(), 'frame': label})
        info['clips'][clip] = {'fps': fps, 'frames': frames, 'scale': 1.0}
        print(clip, len(frames))

for path in SOURCES:
    src_ = json.load(open(path))
    for clip, c in src_['clips'].items():
        if ONLY and clip not in ONLY: continue
        stand = src_.get('hip') or c['frames'][0][HIP][1]
        # on foot: by the hips, so the feet meet the ground. In the seat: by height (the points are a 1.75 m body),
        # so the man in the seat is the size the cockpit was measured for, the same man as on foot drawn at the seat's
        # size (this model's legs are long: by the hips he came out 1.20 m tall in a seat made for 1.37 m)
        scale = U.HEIGHT / 1.75 if SEAT else HIP_H / stand
        frames = []; near_frames = []
        for n, p in enumerate(c['frames']):
            pose_to(p[:11], scale, not SEAT and clip != 'climb')
            hold(c.get('tool', ''), p[11] if len(p) > 12 else None, p[12] if len(p) > 12 else None, scale, p[HAND], clip in ('carry', 'hold'))
            name = '%s_%d' % (clip, n)
            if SEAT: only(None)
            shoot(name)
            g = [round(W / 2, 1), round(H / 2 - (0.0 - CZ) * PXM, 1)]   # the points' own origin, as muse_frames.py
            frames.append({'name': name, 'ground': g, 'frame': (c.get('model_frames') or list(range(len(c['frames']))))[n]})
            if SEAT:
                only(NEAR_LIMBS)
                near = '%s_near_%d' % (clip, n)
                shoot(near)
                only(None)
                near_frames.append(dict(frames[-1], name=near))
        info['clips'][clip] = {'fps': c.get('fps') or (len(c['frames']) / c['seconds'] if c.get('seconds') else 1.0), 'frames': frames, 'scale': scale}
        if near_frames:
            info['clips'][clip + '_near'] = dict(info['clips'][clip], frames=near_frames)
        print(clip, len(frames))
json.dump(info, open(os.path.join(OUT, 'frames.json'), 'w'), indent=1)
