"""Take the free model's own animations (Quaternius "Man", CC0: idle, walk, run, jump) as the side-view joint
angles the game's jointed body is posed by. Writes data/driver_clips.json.
/tmp/bvenv/bin/python clips.py -- MODEL.glb OUT.json

Each frame: hip [forward, up] in metres from the standing hips, lean (body forward from upright, radians),
nod (head forward of the body's own lean), arms [up from hanging forward, elbow bend] near then far, legs
[forward from hanging, knee bend] near then far. Near is the model's left side (the side the camera sees).
"""
import bpy, json, math, sys
from mathutils import Vector

args = sys.argv[sys.argv.index("--") + 1:]
model, out = args[0], args[1]
S = 1.75 / 4.845
CLIPS = {"idle": "Man_Idle", "walk": "Man_Walk", "run": "Man_Run", "jump": "Man_Jump"}

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=model)
rig = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]


def side(p: Vector) -> Vector:   # model faces -y: forward is -y, up is z
    return Vector((-p.y, p.z))


def at(name: str) -> Vector:
    return side(rig.matrix_world @ rig.pose.bones[name].head)


def hanging(v: Vector) -> float:   # angle forward from straight down
    return math.atan2(v.x, -v.y)


def upright(v: Vector) -> float:   # angle forward from straight up
    return math.atan2(v.x, v.y)


def frame() -> dict:
    hip = (at("UpperLeg.L") + at("UpperLeg.R")) / 2
    sh = (at("UpperArm.L") + at("UpperArm.R")) / 2
    lean = upright(sh - hip)
    neck = upright(at("Head") - at("Neck"))
    arms, legs = [], []
    for s in "LR":
        up = hanging(at("LowerArm." + s) - at("UpperArm." + s))
        fore = hanging(at("MiddleHand." + s) - at("LowerArm." + s))
        arms.append([round(up, 4), round(fore - up, 4)])
        fwd = hanging(at("LowerLeg." + s) - at("UpperLeg." + s))
        shin = hanging(at("Foot." + s) - at("LowerLeg." + s))
        legs.append([round(fwd, 4), round(fwd - shin, 4)])
    feet = min(at("Foot.L").y, at("Foot.R").y)
    return {"hip": [round(hip.x * S, 4), round((hip.y - feet) * S, 4)], "lean": round(lean, 4),
            "nod": round(neck - lean * 0.5, 4), "arms": arms, "legs": legs}


result = {"about": "Joint angles from Quaternius 'Man' (CC0, poly.pizza/m/HMnuH5geEG) animations, made by rebuild/artmaker/driver_body/clips.py", "fps": 24, "clips": {}}
scene = bpy.context.scene
rig.animation_data_create()
for key, name in CLIPS.items():
    action = [a for a in bpy.data.actions if a.name.endswith(name)][0]
    rig.animation_data.action = action
    first, last = int(action.frame_range[0]), int(action.frame_range[1])
    frames = []
    for f in range(first, last):
        scene.frame_set(f)
        bpy.context.view_layer.update()
        frames.append(frame())
    result["clips"][key] = frames
    print(key, len(frames), "hip", frames[0]["hip"], "lean", frames[0]["lean"])
json.dump(result, open(out, "w"), indent=None, separators=(",", ":"))
