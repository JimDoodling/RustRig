## The preset rigs (art/rig/presets): every one builds from painted parts that exist, holds together as one rig,
## has no two parts in the same cell, carries a crew cab, an engine and wheels or a track.
##   godot --headless --path project -s tests/presetcheck.gd
extends SceneTree

func _initialize() -> void:
	Catalog.ensure()
	var idx: Array = Catalog._json("res://art/rig/presets/index.json").get("presets", [])
	var bad := 0
	var used := {}
	for e in idx:
		var rows: Array = Catalog._json("res://art/rig/presets/" + String(e.json)).parts
		var ps := []
		var why := []
		for a in rows:
			if not Catalog.parts.has(a.id):
				why.append("no part " + a.id)
				continue
			used[a.id] = true
			ps.append({"t": a.id, "x": int(a.x), "y": int(a.y), "rot": 0})
		var seen := {}
		var overlap := 0
		for p in ps:
			for c in Parts.cells(p):
				if seen.has(c):
					overlap += 1
				seen[c] = true
		if overlap:
			why.append("%d overlapping cells" % overlap)
		if not Parts.connected_ok(ps):
			why.append("not connected")
		for role in ["cockpit", "engine"]:
			if not ps.any(func(p): return Parts.def(p.t).role == role):
				why.append("no " + role)
		if not ps.any(func(p): return Parts.def(p.t).role in ["wheel", "track"]):
			why.append("no wheel or track")
		print("PRESET %-18s %2d parts %s" % [e.name, ps.size(), "ok" if why.is_empty() else "FAIL " + ", ".join(why)])
		bad += 0 if why.is_empty() else 1
	var lib: Array = Catalog._json(Catalog.ART_LIBRARY).parts
	# body panels are weld-on parts (main.welds), not grid parts, so presets (grid builds) needn't use them
	var unused: Array = lib.filter(func(a): return not used.has(a.id) and not a.get("stats", {}).get("body_panel", false) and not a.get("stats", {}).get("weld_only", false)).map(func(a): return a.id)
	# the presets are a chosen set (the street cars and trucks), so a painted part left out is fine: listed, not failed
	if not unused.is_empty():
		print("PRESET %d painted parts in no preset" % unused.size())
	print("PRESETCHECK %d rigs, %d problems %s" % [idx.size(), bad, "OK" if bad == 0 else "FAIL"])
	quit(1 if bad else 0)
