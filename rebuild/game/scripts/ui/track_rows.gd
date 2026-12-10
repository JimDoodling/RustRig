class_name TrackRows
## The rows in the garage that set up a rig's crawler track: what its belt is made of and how tight its
## adjuster is set, with what that makes of it. Shown in the Wheels & tracks tab.


## Add the rows to a tool's panel (nothing if the rig has no track, but a line on what it still needs if it
## has some of its parts).
const ROAD_WHEEL := "road_wheel_60"
const ROAD_RIM := "road_disc"


static func add(into: Container, garage: Garage) -> void:
	var model := garage.model
	var track := RigTrack.of(model)
	into.add_child(PanelKit.text(Label.new(), "Crawler track", 18, PanelKit.INK))
	if track.is_empty():
		var on := RigTrack.parts_on(model)
		var needs := "No track yet. It needs a drive sprocket and an idler on the frame (from the list below), with wheels hung between them."
		if on["sprocket"] > 0 or on["idler"] > 0:
			needs = "No track yet: it still needs %s on the frame." % ("an idler" if on["sprocket"] > 0 else "a drive sprocket")
		into.add_child(PanelKit.text(Label.new(), needs, 14, PanelKit.AMBER if on["sprocket"] + on["idler"] > 0 else PanelKit.DIM))
		return
	var stations: PackedInt32Array = track["stations"]
	into.add_child(PanelKit.text(Label.new(), "Over %d road wheels a side: %d links each side, %d kg of track in all." % [stations.size(), RigTrack.link_count(model), roundi(RigTrack.links_mass(model))], 15, PanelKit.INK))
	# what is wrong with it first
	if stations.is_empty():
		into.add_child(PanelKit.text(Label.new(), "Hang wheels between the sprocket and the idler (click under the frame) for the track to run under.", 14, PanelKit.AMBER))
	var driven := false
	for i in model.shafted():
		driven = driven or stations.has(i)
	if not driven:
		into.add_child(PanelKit.text(Label.new(), "Nothing turns the sprocket yet: run a shaft to the track (Driveline, click any of its wheels). It goes to the drive sprocket.", 14, PanelKit.AMBER))
	var idle := RigDriveline.new(model).on_track
	if not idle.is_empty():
		into.add_child(PanelKit.text(Label.new(), "A track is driven by its sprocket alone: one shaft goes to it, and the %d other shaft%s to the road wheels %s left off. The road wheels turn freely with the belt." % [idle.size(), "" if idle.size() == 1 else "s", "is" if idle.size() == 1 else "are"], 14, PanelKit.DIM))
	var tyred := PackedInt32Array()   # wheels under the track still on ordinary tyres
	for i in stations:
		if not model.tyre_of(i).get("road_wheel", false):
			tyred.append(i)
	if not tyred.is_empty():
		into.add_child(PanelKit.text(Label.new(), "%d of the wheels under the track are ordinary tyres: they rise far into it and throw it. A track runs on small road wheels in pairs, either side of the guide horns." % tyred.size(), 14, PanelKit.AMBER))
		into.add_child(PanelKit.button("Fit road wheels under the track", func() -> void:
			garage.remember()
			fit_road_wheels(model, tyred)
			garage.changed()
			garage.refresh_panel.call_deferred()))
	# how tight
	var row := PanelKit.row()
	into.add_child(row)
	row.add_child(PanelKit.line("Track tension", 15, PanelKit.INK))
	var tension := PanelKit.slider(0.0, RigTrack.MOST_TENSION_KN, 1.0, model.track_tension_kn)
	var shown := PanelKit.line("", 15, PanelKit.AMBER)
	shown.custom_minimum_size.x = 130.0
	shown.text = RigTrack.tension_words(model.track_tension_kn)
	tension.drag_started.connect(garage.remember)
	tension.value_changed.connect(func(value: float) -> void:
		model.track_tension_kn = value
		shown.text = RigTrack.tension_words(value)
		garage.changed())
	row.add_child(tension)
	row.add_child(shown)
	into.add_child(PanelKit.text(Label.new(), "Lower, the top run hangs on its own weight onto the return rollers; higher pulls it straight over them. A spring under the idler's arm takes up 8 cm of slack. Below 8 kN it is too slack to stay on in rough going; very tight wastes power and can shear a pin.", 13, PanelKit.DIM))
	# what it is made of
	var ids := model.catalog.ids("track_links")
	var names := PackedStringArray()
	for id in ids:
		names.append(model.catalog.entry("track_links", id)["name"])
	row = PanelKit.row()
	into.add_child(row)
	var label := PanelKit.line("Track links", 15, PanelKit.INK)
	label.custom_minimum_size.x = 84.0
	row.add_child(label)
	row.add_child(PanelKit.chooser(names, ids.find(track["links"]), func(at: int) -> void:
		garage.remember()
		model.track_links = ids[at]
		garage.changed()
		garage.refresh_panel.call_deferred()))
	into.add_child(PanelKit.text(Label.new(), track["link"].get("about", ""), 13, PanelKit.DIM))
	# where the idler's arm hangs
	into.add_child(PanelKit.text(Label.new(), "Click the idler on the rig to drag its arm's pivot and the adjuster's mount where you want them.", 13, PanelKit.DIM))
	if model.track_arm_pivot != Vector2.INF or model.track_adjuster != Vector2.INF:
		into.add_child(PanelKit.button("Put the idler's arm back where it was", func() -> void:
			garage.remember()
			model.track_arm_pivot = Vector2.INF
			model.track_adjuster = Vector2.INF
			garage.changed()
			garage.refresh_panel.call_deferred()))


## Put 600 mm road wheels on these stations in place of their tyres, each hub lowered so the bottom of the
## wheel (and so the track under it) stays where it was.
static func fit_road_wheels(model: RigModel, stations: PackedInt32Array) -> void:
	for i in stations:
		var station: Dictionary = model.stations[i]
		var was: float = model.tyre_of(i)["radius"]
		station["tyre"] = ROAD_WHEEL
		station["rim"] = ROAD_RIM
		station["hub"] = station["hub"] + Vector2(0.0, model.tyre_of(i)["radius"] - was)
