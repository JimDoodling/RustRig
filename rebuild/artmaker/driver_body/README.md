# The driver's body pieces (game/art/driver_body, game/data/driver_body.json)

Made from "Man" by Quaternius (CC0), https://poly.pizza/m/HMnuH5geEG (glb downloaded 2026-12-09).

1. `python build.py -- OUT 426.67` (Blender's Python, bpy 5.3): recolours the model to the walker's clothes
   (jacket, belt, khaki trousers, boots, red collar), adds the air tank and strap, cuts it into pieces by bone,
   hangs the arm down and renders each piece side-on (shaded and flat) with the bone ends in OUT/parts.json.
   The glb path is at the top of the script.
2. `python paint.py OUT PAINTED 213.33`: faces right, rounds the joint ends, steps the light into bands of paint,
   adds grain, dark lines where the cloth changes and the outline.
3. `python assemble.py PAINTED sheet.png`: the pieces stood and sat beside the walker, for a look.
4. Copy PAINTED/*.png to game/art/driver_body and the "from"/"to" of PAINTED/parts.json into
   game/data/driver_body.json. If the bone lengths change, change Ragdoll's too.

Animations: `/tmp/bvenv/bin/python clips.py -- MODEL.glb ../../game/data/driver_clips.json` takes the model's own
idle, walk, run and jump (CC0, same download) as side-view joint angles; scripts/foot/walker_pose.gd plays them
on the jointed body. paint.py also trims the seat of the trousers on the torso to a hand's width behind the hip.
The steering wheel alone (art/parts/cockpit_over.png, cut from cockpit.png, with the seat's near side bar) is drawn again over the seated
driver so the hands are seen to grip it.

## Whole pictures of the driver on foot (walker_*.png, data/walker_frames.json)

On foot the driver is whole rendered pictures, not jointed pieces (the seat and the thrown ragdoll still use the pieces).

1. Clips the model has (idle, walk, run, jump): `python frames.py -- MODEL.glb OUT 400 Idle:5 Walk:1 Run:1 Jump:2`
   (Blender's Python). It dresses the model as build.py does, renders every chosen frame side-on, shaded and flat, and
   writes OUT/frames.json (ground point under the hips in pixels).
2. Poses the model has no clip for (pick, shovel, ladder, carrying, holding): `godot -s tests/_export_poses.gd` writes
   /tmp/poses.json from WalkerPose; `python frames.py -- MODEL.glb OUT 400 --poses=/tmp/poses.json --tools=DIR`
   poses the model to those points and puts the pick or shovel (DIR/pick.blend, shovel.blend from `pick.py --blend`)
   in its hand.
3. Put both renders in one folder with one frames.json, then
   `python paint_frames.py OUT ../../game/art/driver_body ../../game/data/walker_frames.json 300`.
4. Run Godot with `--import`.
