# The driver from Quaternius's Universal Base Characters (CC0, the free Standard pack: Superhero_Male_FullBody.gltf,
# Hair_Beard, Hair_Buzzed, Eyebrows_Regular) with moves from his Universal Animation Library 1 and 2 (CC0, Standard,
# UAL1_Standard.glb, UAL2_Standard.glb: the same 65-bone rig, so the moves play on the body as they are).
# The body comes in underwear: dress() paints on the driver's clothes (Jim's chosen look: grey beard, khaki shirt,
# green cargo pants, boots) by which bone carries each part of the skin, and stands the cloth a little off the body.
# Imported by ubc_frames.py; PACKS is the folder the three zips were unpacked into (one folder each).
import bpy, os, math
from mathutils import Vector

HEIGHT = 1.78
SKIN_BONES = {'Head', 'neck_01'}
HAND = ('hand_', 'index_', 'middle_', 'pinky_', 'ring_', 'thumb_')
SHIRT = (0.60, 0.53, 0.37)   # khaki
SHIRT_DARK = (0.46, 0.40, 0.27)  # pocket flaps and seams
PANTS = (0.25, 0.28, 0.17)   # olive cargo green
POCKET = (0.21, 0.24, 0.14)
BELT = (0.16, 0.10, 0.06)
BOOT = (0.20, 0.13, 0.08)
SOLE = (0.07, 0.06, 0.05)
HAIR_GREY = (0.62, 0.60, 0.57)

def files(packs):
    base = os.path.join(packs, 'UniversalBaseCharactersStandard', 'Universal Base Characters[Standard]')
    hair = os.path.join(base, 'Hairstyles', 'Origin at 0', 'glTF (Godot)')
    return {'body': os.path.join(base, 'Base Characters', 'Godot - UE', 'Superhero_Male_FullBody.gltf'),
            'hair': [os.path.join(hair, n + '.gltf') for n in ('Hair_Beard', 'Hair_Buzzed', 'Eyebrows_Regular')],
            'ual': [os.path.join(packs, 'UniversalAnimationLibraryStandard', 'Universal Animation Library[Standard]', 'Unreal-Godot', 'UAL1_Standard.glb'),
                    os.path.join(packs, 'UniversalAnimationLibrary2Standard', 'Universal Animation Library 2[Standard]', 'Unreal-Godot', 'UAL2_Standard.glb')]}

def load(packs):
    """The dressed driver, 1.78 m tall, feet at z=0, and every move of both libraries as actions by name."""
    F = files(packs)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=F['body'])
    for o in list(bpy.data.objects):
        if o.name.startswith('Icosphere'): bpy.data.objects.remove(o)
    arm = [o for o in bpy.data.objects if o.type == 'ARMATURE'][0]
    body = bpy.data.objects['SuperHero_Male']
    # the moves: import each library, keep its actions, drop its mannequin
    keep = set(bpy.data.objects)
    actions = {}
    for f in F['ual']:
        before = set(bpy.data.actions)
        bpy.ops.import_scene.gltf(filepath=f)
        for a in set(bpy.data.actions) - before:
            a.use_fake_user = True; actions.setdefault(a.name.split('.')[0], a)
        for o in list(bpy.data.objects):
            if o not in keep: bpy.data.objects.remove(o)
    # the hair: placed for the body at rest (origin at 0), carried by the head bone
    for f in F['hair']:
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=f)
        for o in set(bpy.data.objects) - before:
            if o.type != 'MESH': continue
            mw = o.matrix_world.copy()
            o.parent = arm; o.parent_type = 'BONE'; o.parent_bone = 'Head'
            bpy.context.view_layer.update()
            o.matrix_world = mw
            for m in o.data.materials:
                grey(m)
    for o in list(bpy.data.objects):
        if o.type == 'EMPTY': bpy.data.objects.remove(o)
    dress(body, arm)
    # 1.78 m, feet on the ground
    bpy.context.view_layer.update()
    zs = [(body.matrix_world @ v.co).z for v in body.data.vertices]
    k = HEIGHT / (max(zs) - min(zs))
    arm.scale = arm.scale * k; arm.location.z -= min(zs) * k
    bpy.context.view_layer.update()
    if arm.animation_data is None: arm.animation_data_create()
    return arm, body, actions

def grey(m):
    """Hair and beard grey: the texture's light and dark kept, its colour taken out."""
    if not m.use_nodes: return
    nt = m.node_tree; b = nt.nodes.get('Principled BSDF')
    src = b.inputs['Base Color'].links[0].from_socket if b and b.inputs['Base Color'].links else None
    if src is None: return
    bw = nt.nodes.new('ShaderNodeRGBToBW'); nt.links.new(src, bw.inputs[0])
    mul = nt.nodes.new('ShaderNodeMix'); mul.data_type = 'RGBA'; mul.blend_type = 'MULTIPLY'; mul.inputs['Factor'].default_value = 1.0
    ramp = nt.nodes.new('ShaderNodeMapRange'); ramp.inputs['To Min'].default_value = 0.55; ramp.inputs['To Max'].default_value = 1.25
    nt.links.new(bw.outputs[0], ramp.inputs[0])
    nt.links.new(ramp.outputs[0], mul.inputs[6]); mul.inputs[7].default_value = (*HAIR_GREY, 1)
    nt.links.new(mul.outputs[2], b.inputs['Base Color'])

def dress(body, arm):
    me = body.data
    gname = {g.index: g.name for g in body.vertex_groups}
    mw = body.matrix_world
    zs = [(mw @ v.co).z for v in me.vertices]; z0, z1 = min(zs), max(zs); T = z1 - z0
    h = lambda z: (z - z0) / T * HEIGHT   # height on a 1.78 m man
    def top(v):
        return gname[max(v.groups, key=lambda g: g.weight).group] if len(v.groups) else ''
    col = me.color_attributes.new('cloth', 'FLOAT_COLOR', 'POINT')
    mask = me.attributes.new('cloth_on', 'FLOAT', 'POINT')
    push = []
    for v in me.vertices:
        b = top(v); w = mw @ v.co; z = h(w.z); x = abs(w.x)
        c, m, out = (1, 1, 1), 0.0, 0.0
        if b.startswith(HAND) or b == 'Head':
            pass
        elif b == 'neck_01':
            if z < 1.50: c, m, out = SHIRT_DARK, 1.0, 0.010   # the collar
        elif b.startswith(('lowerarm_',)):
            # sleeves rolled to a hand's width below the elbow
            elbow = arm.data.bones['lowerarm_l' if w.x > 0 else 'lowerarm_r'].head_local
            el = (arm.matrix_world @ elbow)
            if abs(w.x) - abs(el.x) < 0.085 / HEIGHT * T: c, m, out = SHIRT_DARK, 1.0, 0.016
        elif b.startswith(('upperarm_', 'clavicle_', 'spine_')) or (b == 'pelvis' and z > 1.02):
            c, m, out = SHIRT, 1.0, 0.012
            # chest pockets
            if b.startswith('spine_') and 1.25 < z < 1.37 and 0.05 < x < 0.15 and w.y < 0: c = SHIRT_DARK
        elif b in ('pelvis',) or b.startswith(('thigh_', 'calf_')):
            c, m, out = PANTS, 1.0, 0.016
            if 0.97 < z <= 1.03 and b == 'pelvis': c, out = BELT, 0.018
            if b.startswith('thigh_') and 0.52 < z < 0.70 and x > 0.12: c, out = POCKET, 0.026   # cargo pockets on the outside
            if z < 0.20: c, out = BOOT, 0.022
        elif b.startswith(('foot_', 'ball_')):
            c, m, out = BOOT, 1.0, 0.020
            if z < 0.025: c = SOLE
        col.data[v.index].color = (*[q ** 2.2 for q in c], 1)   # the colours above are as seen (sRGB)
        mask.data[v.index].value = m
        push.append(out)
    # the mesh is split where its texture is (the same point is several vertices): those move as one, or the cloth tears
    groups = {}
    for v in me.vertices:
        groups.setdefault(tuple(round(c, 5) for c in v.co), []).append(v.index)
    twins = [None] * len(me.vertices)
    for g in groups.values():
        for i in g: twins[i] = g
    near = [set() for _ in me.vertices]
    for e in me.edges:
        a, b = e.vertices
        for i in twins[a]: near[i].update(twins[b])
    # the edge of the cloth: the skin beside it takes its colour too, so the boundary does not fade through white
    # (the cloth reaches one ring of skin further, half as far off it, so the cuff is no sharp step and the
    # texture's seams at the edge never show)
    edge = []
    for v in me.vertices:
        if mask.data[v.index].value == 0.0:
            j = next((j for j in near[v.index] if mask.data[j].value > 0.0), None)
            if j is not None: edge.append((v.index, j))
    for i, j in edge:
        col.data[i].color = col.data[j].color; push[i] = push[j] * 0.5
    for i, j in edge:
        mask.data[i].value = 1.0
    # every bare vertex takes the colour of the nearest cloth, so a face that fades from cloth to skin never fades
    # through the plain white the bare skin was given
    from collections import deque
    seen = [mask.data[i].value > 0.0 for i in range(len(me.vertices))]
    todo = deque(i for i in range(len(me.vertices)) if seen[i])
    while todo:
        i = todo.popleft()
        for j in near[i]:
            if not seen[j]:
                seen[j] = True; col.data[j].color = col.data[i].color; todo.append(j)
    # under the cloth the muscles go soft and the toes go (boots): the skin smoothed toward its neighbours, then the
    # cloth stood off it along the normals
    soft = [(8 if top(v).startswith(('foot_', 'ball_')) else 1) if out else 0 for v, out in zip(me.vertices, push)]
    for g in groups.values():   # twins share the most of any of them
        k = max(soft[i] for i in g); o = max(push[i] for i in g)
        for i in g: soft[i] = k; push[i] = o
    for it in range(8):
        now = [v.co.copy() for v in me.vertices]
        for v in me.vertices:
            if soft[v.index] > it and near[v.index]:
                avg = sum((now[j] for j in near[v.index]), Vector()) / len(near[v.index])
                v.co = now[v.index] * 0.5 + avg * 0.5
    me.update()
    inv = 1.0 / (mw.to_scale().x or 1.0)
    for g in groups.values():
        o = push[g[0]]
        if not o: continue
        n = sum((me.vertices[i].normal for i in g), Vector()).normalized()
        for i in g: me.vertices[i].co += n * o / HEIGHT * T * inv
    # the imported normals were for the old shape: shade from the new one, smooth
    for a in ('custom_normal', 'sharp_face', 'sharp_edge'):
        if a in me.attributes: me.attributes.remove(me.attributes[a])
    for p in me.polygons: p.use_smooth = True
    me.update()
    mat = me.materials[0]; nt = mat.node_tree; b = nt.nodes['Principled BSDF']
    src = b.inputs['Base Color'].links[0].from_socket
    a = nt.nodes.new('ShaderNodeAttribute'); a.attribute_name = 'cloth'
    am = nt.nodes.new('ShaderNodeAttribute'); am.attribute_name = 'cloth_on'
    mix = nt.nodes.new('ShaderNodeMix'); mix.data_type = 'RGBA'
    nt.links.new(am.outputs['Fac'], mix.inputs['Factor']); nt.links.new(src, mix.inputs[6]); nt.links.new(a.outputs['Color'], mix.inputs[7])
    nt.links.new(mix.outputs[2], b.inputs['Base Color'])
    b.inputs['Roughness'].default_value = 0.85
    if 'Specular IOR Level' in b.inputs: b.inputs['Specular IOR Level'].default_value = 0.2
    for l in list(b.inputs['Roughness'].links): nt.links.remove(l)
    nm = next((n for n in nt.nodes if n.bl_idname == 'ShaderNodeNormalMap'), None)
    if nm:   # no muscles through the cloth: the normal map only on the skin
        inv1 = nt.nodes.new('ShaderNodeMath'); inv1.operation = 'SUBTRACT'; inv1.inputs[0].default_value = 1.0
        nt.links.new(am.outputs['Fac'], inv1.inputs[1]); nt.links.new(inv1.outputs[0], nm.inputs['Strength'])
    mat['flat_src'] = mix.name   # the colour the flat pass emits

def play(arm, action, frame):
    """Pose the armature as action (a name or bpy action) at frame."""
    a = action if not isinstance(action, str) else bpy.data.actions[action]
    ad = arm.animation_data
    ad.action = a
    if hasattr(ad, 'action_slot') and a.slots:
        ad.action_slot = a.slots[0]
    bpy.context.scene.frame_set(int(frame))
    bpy.context.view_layer.update()
