extends SceneTree
## Dev: write the jointed body's poses that the model has no animation for (pick swing, shovelling, the ladder,
## holding and carrying a shovelful) as points, for rebuild/artmaker/driver_body/pose_frames.py to render.
## godot --headless --path . -s tests/_export_poses.gd -- --out=/tmp/poses.json
func _initialize() -> void:
	var out := "/tmp/poses.json"
	var seat := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		seat = seat or a == "--seat"
	var clips := {}
	if seat:   # the driver in the seat, by lean (rows) and nod: in a whole body's metres, lifted by SEAT_LIFT
		var body: Dictionary = (JsonFile.read("res://data/parts.json") as Dictionary)
		body = _seat_body(body)
		var frames := []
		for lean in RigView.SEAT_LEANS:
			for nod in RigView.SEAT_NODS:
				var flat := []
				for q in SeatedBody.pose(body, lean, nod, 0.0):
					var u: Vector2 = q / float(body["size"]) + Vector2(0.0, RigView.SEAT_LIFT)
					flat.append([snappedf(u.x, 0.0001), snappedf(u.y, 0.0001)])
				frames.append(flat)
		clips["seat"] = { "frames": frames, "seconds": 0.0, "tool": "" }
		_write(out, clips)
		return
	clips["pick"] = _run(16, func(s: float) -> Array[Vector2]: return WalkerPose.swinging(s, WalkerView.LIFT), WalkerView.SWING_TIME, "pick")
	clips["shovel"] = _run(10, func(s: float) -> Array[Vector2]: return WalkerPose.shovelling(s), WalkerView.SWING_TIME, "shovel")
	clips["climb"] = _run(12, func(s: float) -> Array[Vector2]: return WalkerPose.climbing(s * WalkerView.CLIMB_STRIDE, WalkerView.CLIMB_STRIDE), 0.0, "")
	clips["hold"] = _run(1, func(_s: float) -> Array[Vector2]: return WalkerPose.holding(WalkerView.SHOVELFUL, 0.0), 0.0, "shovel")
	var carry := func(s: float) -> Array[Vector2]:
		var pose := WalkerPose.striding(s, 0.0)
		var held := WalkerPose.holding(WalkerView.SHOVELFUL, 0.0)
		var lift := pose[Ragdoll.SHOULDER] - held[Ragdoll.SHOULDER]
		pose = WalkerPose._arms_to(pose, held[Ragdoll.HAND] + lift, held[Ragdoll.HAND_FAR] + lift)
		pose.append(held[Ragdoll.FOOT_FAR + 1] + lift)
		pose.append(held[Ragdoll.FOOT_FAR + 2] + lift)
		return pose
	clips["carry"] = _run(12, carry, 0.0, "shovel")
	_write(out, clips)


func _write(out: String, clips: Dictionary) -> void:
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify({ "lengths": { "neck": Ragdoll.NECK, "spine": Ragdoll.SPINE, "upper_arm": Ragdoll.UPPER_ARM, "forearm": Ragdoll.FOREARM, "thigh": Ragdoll.THIGH, "shin": Ragdoll.SHIN }, "clips": clips }))
	f.close()
	quit()


## The first driver part's "body" in the catalogue.
func _seat_body(parts: Dictionary) -> Dictionary:
	for list in parts.values():
		if list is Array:
			for d in list:
				if d is Dictionary and d.has("body"):
					return d["body"]
		elif list is Dictionary:
			for d in list.values():
				if d is Dictionary and d.has("body"):
					return d["body"]
	return {}


func _run(n: int, make: Callable, seconds: float, tool: String) -> Dictionary:
	var frames := []
	for i in n:
		var pts: Array[Vector2] = make.call(float(i) / n)
		var flat := []
		for p in pts:
			flat.append([snappedf(p.x, 0.0001), snappedf(p.y, 0.0001)])
		frames.append(flat)
	return { "frames": frames, "seconds": seconds, "tool": tool }
