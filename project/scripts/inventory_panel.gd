class_name InventoryPanel
extends Control
## The rig's cargo as an inventory grid (J): every item a tile with its icon, name and count, in stacks you arrange
## however you like; the layout is kept (and saved) and never shuffles itself. New cargo tops up stacks of the same
## item first, then takes the first empty slot.
## Hands:  left click picks up a stack, or puts the one in hand down (on an empty slot: there; on the same item:
##         merged, the rest stays in hand; on another item: swapped)
##         right click picks up half a stack, or puts one down from the hand
##         shift+left click splits one off into the hand
##         drop a stack on DUMP to leave it on the ground as a pile (it's picked up again with F)
## J, Esc or Close shuts it (a stack still in hand goes back into the grid).

const AMBER := Color("ffb347")
const TEXT := Color("e8dcc8")
const DIM := Color("9a8e7c")
const COLS := 8
const TILE := 74.0
const GAP := 6.0
const STACK := 50          # most things stack to 50; raw ore and rock to 25 (bulky), fluids to 100 litres

var main = null
var slots: Array = []      # [{id, n} or null], COLS a row; the saved layout
var hand := {}             # the stack on the cursor ({} = nothing)
var _origin := -1          # the slot the hand's stack came from (it goes back there if the panel closes)
var _hover := -1

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

static func stack_max(id: String) -> int:
	if Catalog.is_fluid(id):
		return 100
	if Catalog.is_bulk(id):
		return 25
	return STACK

func open() -> void:
	sync()
	_layout()
	visible = true
	queue_redraw()
	PanelGrip.bring_to_front(self)

func close() -> void:
	_return_hand()
	visible = false

var grip := PanelGrip.new("cargo_grid", "zoom")   # drag an empty spot to move, the corner to scale it

func _layout() -> void:
	var vs: Vector2 = get_viewport_rect().size
	var rows: int = maxi(5, int(ceil(float(slots.size()) / COLS)))
	var sz := Vector2(COLS * (TILE + GAP) + GAP + 24.0, rows * (TILE + GAP) + 150.0)
	grip.place(self, ((vs - sz) * 0.5).floor(), sz)

## the grid's stacks against the cargo: what the cargo holds, the grid shows; counts that grew go onto stacks of the
## same item (then empty slots), counts that shrank come off the last stacks; the order otherwise stays put
func sync() -> void:
	if main == null:
		return
	var want := {}
	for k in main.econ.cargo:
		if int(main.econ.cargo[k]) > 0:
			want[k] = int(main.econ.cargo[k])
	var have := {}
	for s in slots:
		if s != null:
			have[s.id] = int(have.get(s.id, 0)) + int(s.n)
	if not hand.is_empty():
		have[hand.id] = int(have.get(hand.id, 0)) + int(hand.n)
	# fewer than shown: take off the last stacks (the hand last of all)
	for id in have.keys():
		var extra: int = int(have[id]) - int(want.get(id, 0))
		var i: int = slots.size() - 1
		while extra > 0 and i >= 0:
			var s = slots[i]
			if s != null and s.id == id:
				var take: int = mini(extra, int(s.n))
				s.n = int(s.n) - take
				extra -= take
				if int(s.n) <= 0:
					slots[i] = null
			i -= 1
		if extra > 0 and not hand.is_empty() and hand.id == id:
			hand.n = int(hand.n) - extra
			if int(hand.n) <= 0:
				hand = {}
	# more than shown: top up this item's stacks, then the first empty slots
	for id in want:
		var more: int = int(want[id]) - int(have.get(id, 0))
		for s in slots:
			if more <= 0:
				break
			if s != null and s.id == id and int(s.n) < stack_max(id):
				var add: int = mini(more, stack_max(id) - int(s.n))
				s.n = int(s.n) + add
				more -= add
		while more > 0:
			var add2: int = mini(more, stack_max(id))
			var e: int = slots.find(null)
			if e < 0:
				slots.append({"id": id, "n": add2})
			else:
				slots[e] = {"id": id, "n": add2}
			more -= add2
	# at least five rows, and room to put things down
	while slots.size() < COLS * 5 or slots.find(null) < 0:
		slots.append(null)
	while slots.size() > COLS * 5 and slots[-1] == null and slots.slice(slots.size() - COLS).all(func(q): return q == null) and slots.slice(0, slots.size() - COLS).find(null) >= 0:
		slots.resize(slots.size() - COLS)

func _process(_dt: float) -> void:
	if visible:
		sync()
		_layout()
		queue_redraw()

func _slot_rect(i: int) -> Rect2:
	var r: int = i / COLS
	var c: int = i % COLS
	return Rect2(Vector2(12.0 + GAP + c * (TILE + GAP), 60.0 + r * (TILE + GAP)), Vector2(TILE, TILE))

func _dump_rect() -> Rect2:
	return Rect2(Vector2(12.0 + GAP, size.y - 78.0), Vector2(TILE * 1.6, 60.0))

func _close_rect() -> Rect2:
	return Rect2(Vector2(size.x - 100.0, 14.0), Vector2(84.0, 28.0))

func _slot_at(p: Vector2) -> int:
	for i in slots.size():
		if _slot_rect(i).has_point(p):
			return i
	return -1

func _gui_input(event: InputEvent) -> void:
	if grip.drag_input(self, event):
		return
	if event is InputEventMouseMotion:
		var h: int = _slot_at(event.position)
		if h != _hover:
			_hover = h
	elif event is InputEventMouseButton and event.pressed:
		if _close_rect().has_point(event.position):
			close()
		elif _dump_rect().has_point(event.position):
			_dump_hand()
		else:
			var i: int = _slot_at(event.position)
			if i < 0 and event.button_index == MOUSE_BUTTON_LEFT:
				grip.start_move(self, event)
			if i >= 0:
				if event.button_index == MOUSE_BUTTON_LEFT:
					if event.shift_pressed:
						split_one(i)
					else:
						click(i)
				elif event.button_index == MOUSE_BUTTON_RIGHT:
					right_click(i)
		queue_redraw()
	elif event is InputEventKey and event.pressed and (event.keycode == KEY_ESCAPE or event.keycode == KEY_J):
		close()
	accept_event()

## left click on slot i: pick up / put down / merge / swap
func click(i: int) -> void:
	var s = slots[i]
	if hand.is_empty():
		if s != null:
			hand = s
			slots[i] = null
			_origin = i
		return
	if s == null:
		slots[i] = hand
		hand = {}
	elif s.id == hand.id:
		var room: int = stack_max(s.id) - int(s.n)
		var put: int = mini(room, int(hand.n))
		s.n = int(s.n) + put
		hand.n = int(hand.n) - put
		if int(hand.n) <= 0:
			hand = {}
	else:
		slots[i] = hand
		hand = s
		_origin = i

## right click on slot i: take half of a stack into an empty hand, or put one down from the hand
func right_click(i: int) -> void:
	var s = slots[i]
	if hand.is_empty():
		if s != null:
			var half: int = int(ceil(float(s.n) / 2.0))
			hand = {"id": s.id, "n": half}
			s.n = int(s.n) - half
			if int(s.n) <= 0:
				slots[i] = null
			_origin = i
		return
	if s == null:
		slots[i] = {"id": hand.id, "n": 1}
	elif s.id == hand.id and int(s.n) < stack_max(s.id):
		s.n = int(s.n) + 1
	else:
		return
	hand.n = int(hand.n) - 1
	if int(hand.n) <= 0:
		hand = {}

## shift+click: one off the stack into the hand (onto a matching stack in hand)
func split_one(i: int) -> void:
	var s = slots[i]
	if s == null or (not hand.is_empty() and hand.id != s.id):
		return
	if hand.is_empty():
		hand = {"id": s.id, "n": 0}
		_origin = i
	hand.n = int(hand.n) + 1
	s.n = int(s.n) - 1
	if int(s.n) <= 0:
		slots[i] = null

## the stack in hand onto the ground: out of the cargo, a pile left behind the rig
func _dump_hand() -> void:
	if hand.is_empty():
		main.hud.toast("Pick up a stack (click it), then click DUMP to leave it on the ground")
		return
	var id: String = hand.id
	var n: int = int(hand.n)
	hand = {}
	main.dump_n(id, n)

func _return_hand() -> void:
	if hand.is_empty():
		return
	if _origin >= 0 and _origin < slots.size() and slots[_origin] == null:
		slots[_origin] = hand
	else:
		var e: int = slots.find(null)
		if e < 0:
			slots.append(hand)
		else:
			slots[e] = hand
	hand = {}

# ---------------- drawing ----------------
func _draw() -> void:
	var font := get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.06, 0.05, 0.95))
	draw_rect(Rect2(Vector2.ZERO, size), AMBER, false, 1.5)
	draw_string(font, Vector2(16, 32), "CARGO", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, AMBER)
	var bulk: String = ""
	if main != null:
		bulk = "  ·  bulk %d / %d" % [Economy.ore_count(main.econ.cargo), int(main.econ.stats.get("cap", 20))]
	draw_string(font, Vector2(110, 32), "click: move a stack · right click: half, or one · shift+click: one" + bulk, HORIZONTAL_ALIGNMENT_LEFT, size.x - 230, 12, DIM)
	draw_rect(_close_rect(), Color(0.2, 0.16, 0.12, 0.95))
	draw_rect(_close_rect(), AMBER, false, 1.0)
	draw_string(font, _close_rect().position + Vector2(18, 19), "Close", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, TEXT)
	for i in slots.size():
		var r := _slot_rect(i)
		draw_rect(r, Color(0.13, 0.11, 0.09, 0.95) if i != _hover else Color(0.2, 0.17, 0.13, 0.95))
		draw_rect(r, Color(AMBER, 0.25), false, 1.0)
		var s = slots[i]
		if s != null:
			_tile(r, String(s.id), int(s.n), 1.0)
	var dr := _dump_rect()
	draw_rect(dr, Color(0.28, 0.1, 0.08, 0.9) if not hand.is_empty() else Color(0.16, 0.1, 0.08, 0.8))
	draw_rect(dr, Color("ff8060"), false, 1.0)
	draw_string(font, dr.position + Vector2(14, 26), "DUMP", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("ffb0a0"))
	draw_string(font, dr.position + Vector2(14, 46), "drop a stack here", HORIZONTAL_ALIGNMENT_LEFT, dr.size.x - 18, 11, DIM)
	PanelGrip.draw_corner(self, size)
	if not hand.is_empty():
		var mp: Vector2 = get_local_mouse_position()
		_tile(Rect2(mp - Vector2(TILE * 0.5, TILE * 0.5), Vector2(TILE, TILE)), String(hand.id), int(hand.n), 0.9)

## one item tile: its icon, its name under it, the count in the corner
func _tile(r: Rect2, id: String, n: int, a: float) -> void:
	var font := get_theme_default_font()
	ItemIcon.draw(self, Rect2(r.position + Vector2(10, 6), Vector2(r.size.x - 20, r.size.y - 30)), id, a)
	var nm: String = Catalog.item_name(id)
	draw_string(font, Vector2(r.position.x + 3, r.end.y - 6), nm, HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 6, 10, Color(TEXT, a))
	draw_string(font, Vector2(r.position.x, r.position.y + 15), str(n), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 5, 13, Color(AMBER, a))

func to_save() -> Array:
	_return_hand()
	return slots.map(func(s): return s if s == null else {"id": s.id, "n": int(s.n)})

func from_save(a: Array) -> void:
	slots = a.map(func(s): return null if s == null else {"id": String(s.id), "n": int(s.n)})
	hand = {}
