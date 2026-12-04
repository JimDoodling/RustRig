extends SceneTree
func _initialize() -> void:
	Catalog.ensure()
	var d := Parts.def("mg_light")
	print("PDEF mg_light w=", d.w, " h=", d.h, " role=", d.role, " sub=", d.sub, " stats=", d.stats.keys(), " weld_size=", Parts.weld_size("mg_light"))
	quit()
