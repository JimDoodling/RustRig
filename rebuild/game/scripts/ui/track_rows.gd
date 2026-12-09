class_name TrackRows
## The rows in the garage that set up a rig's crawler track: what its belt is made of and how tight its
## adjuster is set, with what that makes of it. Shown with the wheels under the track and with its parts.


## Add the rows to a tool's panel (nothing if the rig has no track, but a line on what it still needs if it
## has some of its parts).
static func add(into: Container, garage: Garage) -> void:
	var model := garage.model
	var track := RigTrack.of(model)
	if track.is_empty():
		var on := RigTrack.parts_on(model)
		if on["sprocket"] > 0 or on["idler"] > 0:
			into.add_child(PanelKit.text(Label.new(), "No track yet: it needs a drive sprocket and an idler on the frame (Parts, Crawler tracks), with road wheels hung between them (Wheels).", 14, PanelKit.AMBER))
		return
	into.add_child(HSeparator.new())
	var stations: PackedInt32Array = track["stations"]
	var count := RigTrack.link_count(model)
	into.add_child(PanelKit.text(Label.new(), "Crawler track over %d road wheels a side: %d links each side, %d kg of track in all." % [stations.size(), count, roundi(RigTrack.links_mass(model))], 16, PanelKit.INK))
	if stations.is_empty():
		into.add_child(PanelKit.text(Label.new(), "Hang road wheels between the sprocket and the idler (Wheels) for the track to run under.", 14, PanelKit.AMBER))
	var driven := false
	for i in model.shafted():
		driven = driven or stations.has(i)
	if not driven:
		into.add_child(PanelKit.text(Label.new(), "Nothing turns the sprocket yet: run a shaft to any of the track's wheels (Driveline).", 14, PanelKit.AMBER))
	var ids := model.catalog.ids("track_links")
	var names := PackedStringArray()
	for id in ids:
		names.append(model.catalog.entry("track_links", id)["name"])
	var row := PanelKit.row()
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
	row = PanelKit.row()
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
	into.add_child(PanelKit.text(Label.new(), "How tight the idler's adjuster pulls the track, each side. Below 8 kN it is not snug and sags on the frame. Slack, the track rolls easier and its wheels can rise further into it, but when a wheel lifts and the loop shortens it hangs loose and can climb off its teeth; tight, it stays on and spreads the weight better between the wheels, but wastes power in the pins and a hard pull or a stone caught in it can shear a pin.", 13, PanelKit.DIM))
