extends SceneTree
## story landmarks: six named sites between 10 and 20 km, clear of trading posts; driving up to one tells its story,
## counts for the Road Log and lays a relic stash with a 3-star part beside it, once; the state saves.
## Run: godot --headless --path project --script res://tests/storycheck.gd

var main: Node
var f := 0
var fails := []

func _check(ok: bool, what: String) -> void:
	print(("STORYCHECK PASS  " if ok else "STORYCHECK FAIL  ") + what)
	if not ok:
		fails.append(what)

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	f += 1
	if f == 20:
		main.esc_menu.visible = false
		get_root().get_tree().paused = false
		main.combat.set_process(false)
		var xs := []
		for i in Story.SITES.size():
			xs.append(Story.site_x(i))
		_check(xs.size() == 6 and xs.min() > 10000.0 and xs.max() < 20000.0, "six landmarks between 10 and 20 km %s" % [xs.map(func(x): return int(x))])
		var clear := true
		for x in xs:
			for k in 20:
				if absf(main.trade.post_x(k) - x) < 60.0:
					clear = false
		_check(clear, "landmarks keep clear of trading posts")
		main.dev_teleport(Story.site_x(0))
	if f == 80:
		var id: String = Story.SITES[0][0]
		_check(main.story.found.has(id), "parking at the first landmark tells its story")
		_check(int(main.road_log.counts.get("landmarks", 0)) == 1, "it counts once for the Road Log")
		var rel: Array = main.wrecks.list.filter(func(w): return String(w.get("story", "")) == id)
		_check(rel.size() == 1 and rel[0].parts.any(func(p): return int(p.stars) == 3), "a relic stash with a 3-star part lies beside it")
		var saved: Dictionary = main.story.to_save()
		main.story.from_save({})
		_check(main.story.found.is_empty(), "(a fresh state has it unfound)")
		main.story.from_save(saved)
		_check(main.story.found.has(id) and main.story.stashed.has(id), "the save keeps it found and stashed")
	if f == 90:
		var id: String = Story.SITES[0][0]
		_check(int(main.road_log.counts.get("landmarks", 0)) == 1 and main.wrecks.list.filter(func(w): return String(w.get("story", "")) == id).size() == 1, "staying put doesn't count it again or lay a second stash")
		print("STORYCHECK %s" % ("OK" if fails.is_empty() else "FAILED %s" % [fails]))
		quit(1 if not fails.is_empty() else 0)
	return false
