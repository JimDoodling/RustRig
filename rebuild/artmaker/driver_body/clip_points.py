# The model's own animations (Quaternius "Man": Idle, Walk, Run, Jump) as side-view joint points in Ragdoll's
# order, so another model (muse_frames.py) can be posed to the same moves.
#   /tmp/bvenv/bin/python clip_points.py -- QUATERNIUS.glb OUT.json [Clip:every ...]
# Points are metres, x ahead, y up, the hips straight above x = 0; feet on y = 0 (the jump keeps the hips at
# standing height, as frames.py does: the game moves the body in the air).
import bpy, sys, json
from mathutils import Vector
args = sys.argv[sys.argv.index('--') + 1:]
MODEL, OUT = args[0], args[1]
CLIPS = [(a.split(':')[0], int(a.split(':')[1])) for a in args[2:]] or [('Idle', 5), ('Walk', 1), ('Run', 1), ('Jump', 2)]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=MODEL)
arm = bpy.data.objects['HumanArmature']
S = 1.75 / 4.845
scene = bpy.context.scene
W = lambda b, tail=False: (arm.matrix_world @ (arm.pose.bones[b].tail if tail else arm.pose.bones[b].head)) * S
rest_hip = ((arm.matrix_world @ arm.data.bones['Hips'].head_local) * S).z
out = {}
for clip, every in CLIPS:
    action = [a for a in bpy.data.actions if a.name.endswith('Man_' + clip)][0]
    arm.animation_data.action = action
    first, last = int(action.frame_range[0]), int(action.frame_range[1])
    frames, numbers = [], []
    for f in range(first, last, every):
        scene.frame_set(f); bpy.context.view_layer.update()
        mid = lambda a, b: (W(a) + W(b)) / 2
        pts = [W('Head', True), mid('UpperArm.L', 'UpperArm.R'), mid('UpperLeg.L', 'UpperLeg.R'),
               W('LowerArm.L'), W('MiddleHand.L'), W('LowerLeg.L'), W('Foot.L'),
               W('LowerArm.R'), W('MiddleHand.R'), W('LowerLeg.R'), W('Foot.R')]
        hip = pts[2]; lift = (W('Hips').z - rest_hip) if clip == 'Jump' else 0.0
        frames.append([[round(-(p.y - hip.y), 4), round(p.z - lift, 4)] for p in pts]); numbers.append(f)
    out[clip.lower()] = {'frames': frames, 'model_frames': numbers, 'fps': 24.0 / every, 'tool': '', 'seconds': 0.0}
    print(clip, len(frames))
json.dump({'clips': out}, open(OUT, 'w'))
