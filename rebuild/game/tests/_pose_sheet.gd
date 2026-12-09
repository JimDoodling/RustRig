extends SceneTree
## Dev probe: every pose of the person on foot in a row, saved as a picture.
## xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path rebuild/game -s tests/_pose_sheet.gd -- --out=/tmp/poses.png [--facing=-1]

var _frames := 0
var _out := "/tmp/poses.png"


func _initialize() -> void:
	var facing := 1.0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			_out = arg.trim_prefix("--out=")
		if arg.begins_with("--facing="):
			facing = float(arg.trim_prefix("--facing="))
	var back := ColorRect.new()
	back.color = Color("708a68")
	back.size = Vector2(1920, 1080)
	root.add_child(back)
	var poses: Array = []
	for k in 4:
		poses.append(WalkerPose.standing(k * 0.7))
	for k in 8:
		poses.append(WalkerPose.striding(k / 8.0, 0.0))
	for k in 8:
		poses.append(WalkerPose.striding(k / 8.0, 1.0))
	for r in [3.0, 1.0, 0.0, -1.5, -3.0]:
		poses.append(WalkerPose.jumping(r))
	for s in [0.0, 0.3, 0.6, 0.9]:
		poses.append(WalkerPose.landing(s))
	for k in 4:
		poses.append(WalkerPose.climbing(k * 0.15, 0.6))
	for k in 8:
		poses.append(WalkerPose.swinging(k / 8.0, 0.65))
	poses.append(WalkerPose.holding(WalkerView.SHOVELFUL, 0.0))
	for k in 4:
		poses.append(WalkerPose.shovelling(k / 4.0))
	var scale := 70.0
	for i in poses.size():
		var view := RagdollView.new()
		root.add_child(view)
		var at := Vector2(60 + (i % 15) * 125, 230 + (i / 15) * 260)
		var pts: Array[Vector2] = []
		for p: Vector2 in poses[i]:
			pts.append(Vector2(p.x * facing, p.y))
		view.tool = "pick" if i >= poses.size() - 14 and i < poses.size() - 5 else "shovel"
		view.show_points(pts, facing, 1.0, Transform2D(0.0, Vector2(scale, -scale), 0.0, at))


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames == 5:
		root.get_texture().get_image().save_png(_out)
		return true
	return false
