extends SceneTree
## dev: screenshots of painted raider outposts (a plain camp, a fortress, a depot, a destroyed one)
##   godot --path project --resolution 1600x900 -s tests/_outpost_shot.gd -- --out=<prefix>
var main: Node
var f := 0
var out := ""
var picks := []
var k := -1
var t0 := 0
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		var c = main.combat
		var want := {"": -1, "fortress": -1, "depot": -1, "stronghold": -1}
		for i in range(1, 80):
			var o: Dictionary = c.outpost_for(i)
			if want.has(o.variant) and want[o.variant] < 0:
				want[o.variant] = i
		picks = [["stronghold", want["stronghold"], false], ["camp", want[""], false]]
		t0 = 30
	if f >= 30 and f == t0:
		if k >= 0:
			root.get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out, picks[k][0]])
		k += 1
		if k >= picks.size():
			quit()
			return false
		var c = main.combat
		c.outposts.clear()
		c.dev_clear()
		var o: Dictionary = c.outpost_for(picks[k][1])
		o.dead = picks[k][2]
		o.warned = true
		c.outposts.append(o)
		c._outpost_k_done = 999
		main.dev_teleport(o.x - 4.0)
		main.zoom = 0.6
		c.set_process(false)
		t0 = f + 90
	return false
