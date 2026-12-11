class_name CreativePanel
extends VBoxContainer
## Creative drive, on the map screen: the player's wishes for a random expedition (where, how long, what
## country, how rough, how winding, round trip or not, what water) and the seed that makes it, with the
## buttons that make one. The map screen lays the route it makes (ExpeditionMaker) and puts the rig at its
## start for nothing. The wishes are kept with the panel.

signal make_requested(maker: ExpeditionMaker)
signal kept_changed

const WIDTH := 400.0

var maker := ExpeditionMaker.new()
var game_m_per_real_km := 150.0   # the map's scale now, for the real km beside the km to drive
var _length := PanelKit.slider(5.0, 300.0, 5.0, 40.0)
var _length_value := Label.new()
var _area_km := PanelKit.slider(50.0, 3000.0, 50.0, 300.0)
var _area_km_value := Label.new()
var _area_row: Control
var _seed := LineEdit.new()
var _said := Label.new()
var _choosers := {}   # wish name: OptionButton
var _round := CheckBox.new()


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	custom_minimum_size.x = WIDTH - 40.0
	var how := PanelKit.hint("Wish for an expedition and the game lays a random route to fit. The rig is put at its start for nothing.")
	add_child(how)
	_row("Where", _chooser("area", ExpeditionMaker.AREA_NAMES, ExpeditionMaker.AREAS))
	_area_row = _slider_row("Within", _area_km, _area_km_value)
	_row("Country", _chooser("biome", ExpeditionMaker.BIOME_NAMES, ExpeditionMaker.BIOMES))
	_row("The going", _chooser("rough", ExpeditionMaker.ROUGH_NAMES, ExpeditionMaker.ROUGH))
	_row("The way", _chooser("twist", ExpeditionMaker.TWIST_NAMES, ExpeditionMaker.TWISTS))
	_row("Water", _chooser("water", ExpeditionMaker.WATER_NAMES, ExpeditionMaker.WATERS))
	_slider_row("To drive", _length, _length_value)
	PanelKit.tick_box(_round, "A round trip, back to where it starts", maker.round_trip)
	_round.add_theme_font_size_override("font_size", 14)
	_round.toggled.connect(func(on: bool) -> void:
		maker.round_trip = on
		kept_changed.emit())
	add_child(_round)
	var seed_row := PanelKit.row()
	var seed_name := PanelKit.line("Seed", 15, PanelKit.INK)
	seed_name.custom_minimum_size.x = 90.0
	seed_row.add_child(seed_name)
	_seed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seed.tooltip_text = "The same wishes and the same seed make the same expedition again: note it down to drive it again, or give it to a friend."
	_seed.text_submitted.connect(func(_text: String) -> void: _read_seed())
	_seed.focus_exited.connect(_read_seed)
	seed_row.add_child(_seed)
	add_child(seed_row)
	var buttons := PanelKit.row()
	buttons.add_child(PanelKit.primary("Make expedition", func() -> void:
		_read_seed()
		make_requested.emit(maker)))
	buttons.add_child(PanelKit.button("Another", another))
	add_child(buttons)
	add_child(PanelKit.text(_said, "", 15, PanelKit.AMBER))
	_length.value_changed.connect(func(to: float) -> void:
		maker.length_km = to
		_show()
		kept_changed.emit())
	_area_km.value_changed.connect(func(to: float) -> void:
		maker.area_km = to
		_show()
		kept_changed.emit())
	if maker.seed <= 1:
		maker.seed = randi_range(1000, 99999)
	_show()


## A new seed, and an expedition made from it.
func another() -> void:
	maker.seed = randi_range(1000, 99999)
	_show()
	kept_changed.emit()
	make_requested.emit(maker)


## Say what came of the last try.
func say(words: String) -> void:
	_said.text = words


func _read_seed() -> void:
	var digits := _seed.text.strip_edges()
	if digits.is_valid_int() and int(digits) != maker.seed:
		maker.seed = int(digits)
		kept_changed.emit()
	_show()


func _show() -> void:
	_length.set_value_no_signal(maker.length_km)
	_area_km.set_value_no_signal(maker.area_km)
	_length_value.text = "%d km  (%d real)" % [roundi(maker.length_km), roundi(maker.length_km * 1000.0 / maxf(game_m_per_real_km, 1.0))]
	_area_km_value.text = "%d km" % roundi(maker.area_km)
	_seed.text = str(maker.seed)
	_round.set_pressed_no_signal(maker.round_trip)
	if _area_row != null:
		_area_row.visible = maker.area in ["view", "rig"]
	for wish: String in _choosers:
		var chooser: OptionButton = _choosers[wish]
		var allowed: Array[String] = chooser.get_meta("values")
		chooser.select(maxi(allowed.find(String(maker.get(wish))), 0))


## The map's scale changed: the real km beside the km to drive follow it.
func use_map_scale(m_per_km: float) -> void:
	game_m_per_real_km = m_per_km
	_show()


func _chooser(wish: String, names: Array[String], values: Array[String]) -> OptionButton:
	var made := PanelKit.chooser(PackedStringArray(names), maxi(values.find(String(maker.get(wish))), 0), func(picked: int) -> void:
		maker.set(wish, values[picked])
		_show()
		kept_changed.emit())
	made.set_meta("values", values)
	_choosers[wish] = made
	return made


func _row(words: String, control: Control) -> Control:
	var row := PanelKit.row()
	var name := PanelKit.line(words, 15, PanelKit.INK)
	name.custom_minimum_size.x = 90.0
	row.add_child(name)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	add_child(row)
	return row


func _slider_row(words: String, slider: HSlider, value: Label) -> Control:
	var row := _row(words, slider)
	value.custom_minimum_size.x = 120.0
	row.add_child(PanelKit.text(value, "", 15, PanelKit.AMBER))
	return row


# What the panel keeps between runs (FloatingPanel asks).
func _kept() -> Dictionary:
	return maker.wishes()


func _take(kept: Dictionary) -> void:
	maker.take(kept)
	if is_inside_tree():
		_show()
