class_name JobBoard
extends PanelContainer
## The work panel of the map screen: the board of the settlement the rig is at, the card of the job picked
## from it, or the job in hand. It shows what it is given and says what was clicked; the map screen and
## Haulage do the working out.

signal picked(offer: int)   # a job on the board was clicked
signal take_requested       # the job picked is taken
signal give_up_requested    # the job in hand is given up

const WIDTH := 480.0
const SMALLEST := 300.0   # how narrow the board can be made: its lines wrap or end in ... below WIDTH
const SURE := "Sure? Click again to leave the load"

var _heading := Label.new()
var _under := Label.new()
var _rows := VBoxContainer.new()
var _card := Label.new()
var _take := PanelKit.button("Take it", func() -> void: take_requested.emit())
var _give_up: Button
var _last := Label.new()
var _line := HSeparator.new()


func _init() -> void:
	add_theme_stylebox_override("panel", PanelKit.BOX)
	custom_minimum_size.x = SMALLEST
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	add_child(column)
	column.add_child(PanelKit.text(_heading, "", 22, PanelKit.INK))
	column.add_child(PanelKit.text(_under, "", 14, PanelKit.DIM))
	_rows.add_theme_constant_override("separation", 4)
	column.add_child(_rows)
	column.add_child(PanelKit.text(_card, "", 15, PanelKit.INK))
	_give_up = PanelKit.button("Give it up", _give_up_pressed)
	var buttons := PanelKit.row()
	column.add_child(buttons)
	_take.custom_minimum_size.x = 150.0
	_take.add_theme_font_size_override("font_size", 18)
	buttons.add_child(_take)
	buttons.add_child(_give_up)
	column.add_child(_line)
	column.add_child(PanelKit.text(_last, "", 14, PanelKit.AMBER))
	for label: Label in [_heading, _under, _card, _last]:
		label.custom_minimum_size.x = SMALLEST - 30.0   # words wrap to the panel's width, however narrow it is made


## A settlement's board: a line for each job on it, which of them is picked (-1: none) and its card.
## last: what came of the last job, if it is still news.
func show_offers(heading: String, under: String, offers: PackedStringArray, chosen: int, card: String, last: PackedStringArray) -> void:
	_fill(heading, under, card, last)
	for n in offers.size():
		var row := Button.new()
		row.text = offers[n]
		row.tooltip_text = offers[n]
		row.clip_text = true   # a long line ends in ... inside the panel; the whole line shows when the mouse is on it
		row.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.toggle_mode = true
		row.button_pressed = n == chosen
		row.focus_mode = Control.FOCUS_NONE
		row.custom_minimum_size.y = 36.0
		row.add_theme_font_size_override("font_size", 15)
		row.pressed.connect(func() -> void: picked.emit(n))
		_rows.add_child(row)
	_take.visible = chosen >= 0


## The job in hand.
func show_job(heading: String, under: String, card: String, last: PackedStringArray) -> void:
	_fill(heading, under, card, last)
	_give_up.visible = true


## No board to read here: say why, and where there is one.
func show_words(heading: String, words: String, last: PackedStringArray) -> void:
	_fill(heading, "", words, last)


func _fill(heading: String, under: String, card: String, last: PackedStringArray) -> void:
	_heading.text = heading
	_under.text = under
	_under.visible = under != ""
	_card.text = card
	_card.visible = card != ""
	for row in _rows.get_children():
		_rows.remove_child(row)
		row.queue_free()
	_take.visible = false
	_give_up.visible = false
	_give_up.text = "Give it up"
	_last.text = "\n".join(last)
	_last.visible = not last.is_empty()
	_line.visible = _last.visible
	size = Vector2.ZERO   # as small as what it now holds


# Giving a load up is asked for twice: it cannot be taken back.
func _give_up_pressed() -> void:
	if _give_up.text == SURE:
		give_up_requested.emit()
	else:
		_give_up.text = SURE
