extends SceneTree
## Dev: write the jointed body's poses that the model has no animation for (pick swing, shovelling, the ladder,
## holding and carrying a shovelful) as points, for rebuild/artmaker/driver_body/pose_frames.py to render.
## godot --headless --path . -s tests/_export_poses.gd -- --out=/tmp/poses.json
func _initialize() -> void:
	var out := "/tmp/poses.json"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	var clips := {}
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
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify({ "lengths": { "neck": Ragdoll.NECK, "spine": Ragdoll.SPINE, "upper_arm": Ragdoll.UPPER_ARM, "forearm": Ragdoll.FOREARM, "thigh": Ragdoll.THIGH, "shin": Ragdoll.SHIN }, "clips": clips }))
	f.close()
	quit()


func _run(n: int, make: Callable, seconds: float, tool: String) -> Dictionary:
	var frames := []
	for i in n:
		var pts: Array[Vector2] = make.call(float(i) / n)
		var flat := []
		for p in pts:
			flat.append([snappedf(p.x, 0.0001), snappedf(p.y, 0.0001)])
		frames.append(flat)
	return { "frames": frames, "seconds": seconds, "tool": tool }
