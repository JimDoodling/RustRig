class_name ShoringView
extends Node2D
## Draws the timber of the diggings: ladders, the boards against soil, the props under a roof and the
## frames down a shaft. All of it sawn hardwood, as it would be.

const WOOD := Color("8a6a43")
const WOOD_DARK := Color("4f3a22")
const WOOD_PALE := Color("a98556")
const BOARD := 0.04        # metres thick
const PROP := 0.14         # metres across
const CAP := Vector2(0.44, 0.1)
const FRAME := 0.1         # metres deep
const LADDER_WIDE := 0.36  # metres between the outsides of the rails
const RAIL := 0.045
const RUNG_EVERY := 0.3

var _shoring: Shoring
var _space: ViewSpace
var _spans: Array[Vector2i] = []   # the runs of columns to draw, as (first, last)


func setup(shoring: Shoring, space: ViewSpace) -> void:
	_shoring = shoring
	_space = space


## Draw the timber in these runs of columns, as it stands now.
func show_columns(spans: Array[Vector2i]) -> void:
	_spans = spans
	queue_redraw()


func _draw() -> void:
	var c := Diggings.CELL
	for span in _spans:
		var timber := _shoring.timber(span.x, span.y)
		for board: Array in timber["boards"]:
			var side: Vector2i = board[2]
			var x: float = board[0] * c
			var y: float = board[1] * c
			if side.y > 0:
				_plank(x, y + c - BOARD, c, BOARD, board[0])
			else:
				_plank(x if side.x < 0 else x + c - BOARD, y, BOARD, c, board[1])
		for frame: Array in timber["frames"]:
			_plank(frame[1] * c, frame[0] * c, (frame[2] - frame[1] + 1) * c, FRAME, frame[0], true)
		for prop: Array in timber["props"]:
			var middle := Diggings.middle(prop[0])
			_plank(middle - 0.5 * PROP, prop[1] * c, PROP, (prop[2] - prop[1] + 1) * c - CAP.y, prop[0], true)
			_plank(middle - 0.5 * CAP.x, (prop[2] + 1) * c - CAP.y, CAP.x, CAP.y, prop[0] + 1, true)
		for ladder: Array in _shoring.ladders(span.x, span.y):
			_ladder(ladder)


# A piece of timber: its bottom-left corner and size in metres. `seed` picks its shade.
func _plank(x: float, y: float, wide: float, tall: float, seed: int, edged: bool = false) -> void:
	var corner := _space.point(x, y + tall)
	var rect := Rect2(corner, Vector2(wide, tall) * ViewSpace.PIXELS_PER_METRE)
	draw_rect(rect, WOOD.lerp(WOOD_PALE, 0.5 + 0.5 * sin(seed * 12.9898)))
	if edged:
		draw_rect(rect, WOOD_DARK, false, 2.0)
	else:
		draw_line(rect.position, rect.position + (Vector2(rect.size.x, 0.0) if wide < tall else Vector2(0.0, rect.size.y)), WOOD_DARK, 1.0)


func _ladder(ladder: Array) -> void:
	var c := Diggings.CELL
	var side: int = ladder[3]
	# it stands a hand's width off the wall it leans on
	var wall: float = (ladder[0] + (1 if side > 0 else 0)) * c
	var near := wall - side * 0.04
	var far := near - side * LADDER_WIDE
	var foot: float = ladder[1] * c
	var head: float = (ladder[2] + 1) * c
	var rung := foot + 0.5 * RUNG_EVERY
	while rung < head - 0.05:
		draw_line(_space.point(near, rung), _space.point(far, rung), WOOD_DARK, 4.0)
		draw_line(_space.point(near, rung + 0.012), _space.point(far, rung + 0.012), WOOD_PALE, 2.0)
		rung += RUNG_EVERY
	for rail: float in [near - side * 0.5 * RAIL, far + side * 0.5 * RAIL]:
		draw_line(_space.point(rail, foot), _space.point(rail, head), WOOD_DARK, RAIL * ViewSpace.PIXELS_PER_METRE + 2.0)
		draw_line(_space.point(rail, foot), _space.point(rail, head), WOOD, RAIL * ViewSpace.PIXELS_PER_METRE - 1.0)
