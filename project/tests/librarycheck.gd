## The painted parts library (art/parts/library.json): every row loads as a buildable part with its art.
##   godot --headless --path project -s tests/librarycheck.gd
extends SceneTree

func _initialize() -> void:
	Catalog.ensure()
	var rows: Array = Catalog._json(Catalog.ART_LIBRARY).get("parts", [])
	var bad := 0
	for a in rows:
		if not Catalog.parts.has(a.id):
			print("LIBCHECK missing %s (base %s)" % [a.id, a.base]); bad += 1; continue
		var p: Dictionary = Catalog.parts[a.id]
		if not ResourceLoader.exists(String(p.stats.get("art", ""))):
			print("LIBCHECK no art for %s" % a.id); bad += 1
		if Parts.category(a.id) == "":
			print("LIBCHECK no category for %s" % a.id); bad += 1
	print("LIBCHECK %d parts, %d problems %s" % [rows.size(), bad, "OK" if bad == 0 else "FAIL"])
	quit(1 if bad else 0)
