extends SceneTree
## dev: the Asset Studio's Loot mode (F6): sheets loaded, preview for raiders (a better find), an edit shows unsaved and
## moves the preview, Reload drops it. -- --out=<png>
var s: Control
var f := 0
var out := ""
func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	s = load("res://scenes/studio.tscn").instantiate()
	root.add_child(s)
func _process(_d: float) -> bool:
	f += 1
	if f == 10:
		s._set_mode(3)
		s.loot.better.button_pressed = true
		for i in s.loot.src_pick.item_count:
			if s.loot.src_pick.get_item_text(i) == "raider": s.loot.src_pick.select(i)
		s.loot._preview()
	if f == 30:
		var L = s.loot
		print("LOOT tiers=%d sources=%d parts=%d listed=%s top=%d" % [L.sheets.tiers.rows.size(), L.sheets.sources.rows.size(), L.sheets.parts.rows.size(), L.count_lbl.text, L.top_list.item_count])
		var before: String = L.top_list.get_item_text(0)
		L.sheets.tiers.rows[0].weight = "600"
		L._changed()
		print("LOOT edit dirty=%s top before=[%s] after=[%s]" % [L.dirty, before, L.top_list.get_item_text(0)])
		L.reload()
		print("LOOT reload dirty=%s top=[%s]" % [L.dirty, L.top_list.get_item_text(0)])
	if f == 50:
		root.get_viewport().get_texture().get_image().save_png(out)
		return true
	return false
