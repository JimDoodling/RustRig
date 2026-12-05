class_name TradePanel
extends Control
## The trade window (N beside a trading post or a parked caravan): what the trader sells on the left (part, tier,
## size, price in scrap metal, Buy), and your salvaged parts on the right with what the trader pays for each (Sell).
## Esc, N or Close shuts it; it closes by itself when the rig drives off.

const AMBER := Color("ffb347")
const TEXT := Color("e8dcc8")
const DIM := Color("9a8e7c")
const GOOD := Color("8fd18a")
const BAD := Color("ff8060")
const ROW := 30.0

var main = null
var tr: Dictionary = {}
var _btns: Array = []    # [Rect2, action, arg]
var scroll_sell := 0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

func open(t: Dictionary) -> void:
	tr = t
	scroll_sell = 0
	visible = true
	_layout()
	queue_redraw()
	PanelGrip.bring_to_front(self)

func close() -> void:
	visible = false
	tr = {}

func mouse_over() -> bool:
	return visible and get_global_rect().has_point(get_global_mouse_position())

var grip := PanelGrip.new("trade", "size", Vector2(640, 320))   # drag an empty spot to move, the corner to resize

func _layout() -> void:
	var vs: Vector2 = get_viewport_rect().size
	var sz := grip.size_for(self, Vector2(minf(980.0, vs.x - 60.0), minf(520.0, vs.y - 120.0)))
	grip.place(self, ((vs - sz) * 0.5).floor(), sz)

func _process(_dt: float) -> void:
	if not visible or main == null:
		return
	var st: Dictionary = main.sim.vehicle_state()
	var gone: bool = main.city.city_at(float(st.pos.x)) != int(tr.get("k", -1)) if tr.get("kind", "") == "city" else (tr.get("kind", "") != "market" and absf(float(st.pos.x) - float(tr.get("x", 0.0))) > Trade.TRADE_R + 4.0)
	if st.is_empty() or gone:
		close()   # drove off
		return
	_layout()
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if grip.drag_input(self, event):
		return
	if event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				scroll_sell = maxi(0, scroll_sell - 1)
			MOUSE_BUTTON_WHEEL_DOWN:
				scroll_sell += 1
			MOUSE_BUTTON_LEFT:
				var hit := false
				for b in _btns:
					if b[0].has_point(event.position):
						_act(b[1], b[2])
						hit = true
						break
				if not hit:
					grip.start_move(self, event)
		accept_event()
	elif event is InputEventKey and event.pressed and (event.keycode == KEY_ESCAPE or event.keycode == KEY_N):
		close()
		accept_event()

func _act(action: String, arg) -> void:
	match action:
		"buy":
			main.trade.buy(tr, int(arg))
		"sell":
			main.trade.sell(String(arg), tr)
		"close":
			close()
		"bounty":
			main.trade.take_bounty(tr)
		"claim":
			main.trade.claim_bounty()
		"repair":
			main.hud.toast(main.city.repair())
		"refuel":
			main.hud.toast(main.city.refuel())
		"rumour":
			main.roadside.head_there(int(arg))
		"chart":
			main.road_map.buy_chart(float(main.ref_pos.x))
	queue_redraw()

## the salvaged parts you carry, grouped: [[id, count]]
func _mine() -> Array:
	var counts := {}
	for s in main.econ.stock:
		counts[String(s.t)] = int(counts.get(String(s.t), 0)) + 1
	var out := []
	for id in counts:
		out.append([id, counts[id]])
	out.sort_custom(func(a, b): return Trade.sell_price(a[0]) > Trade.sell_price(b[0]))
	return out

func _button(r: Rect2, label: String, action: String, arg, on := true) -> void:
	draw_rect(r, Color(0.2, 0.16, 0.12, 0.95) if on else Color(0.12, 0.1, 0.09, 0.9))
	draw_rect(r, AMBER if on else DIM, false, 1.0)
	draw_string(get_theme_default_font(), r.position + Vector2(8, r.size.y * 0.5 + 5), label, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 10, 14, TEXT if on else DIM)
	if on:
		_btns.append([r, action, arg])

func _draw() -> void:
	_btns.clear()
	if tr.is_empty():
		return
	var font := get_theme_default_font()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.06, 0.05, 0.94))
	draw_rect(Rect2(Vector2.ZERO, size), AMBER, false, 1.5)
	var title: String = {"post": "TRADING POST", "caravan": "TRADER CARAVAN", "market": "YOUR MARKET", "city": "MOBILE CITY · %s" % String(tr.get("name", "")), "camp": "ROADSIDE CAMP · %s" % String(tr.get("name", ""))}.get(tr.kind, "TRADER")
	if tr.kind == "city":
		var rc: int = main.city.repair_cost()
		_button(Rect2(size.x - 330, 12, 112, 28), "Repair  %d" % rc if rc > 0 else "Repair", "repair", rc > 0)
		_button(Rect2(size.x - 212, 12, 104, 28), "Fuel 40", "refuel", true)
	draw_string(font, Vector2(16, 28), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, AMBER)
	var scrap: int = int(main.econ.cargo.get(Trade.CURRENCY, 0))
	var sub: String = {"post": "You have %d scrap metal · stock turns over every %d min" % [scrap, int(Trade.RESTOCK_S / 60.0)],
		"camp": "You have %d scrap metal · travelling traders, pulled up by the road for a while" % scrap,
		"city": "You have %d scrap metal · the biggest market on the road: rare parts, the best prices for salvage, repairs and fuel" % scrap}.get(tr.kind, "You have %d scrap metal · a caravan sells better gear but moves on" % scrap)
	draw_string(font, Vector2(16, 50), sub, HORIZONTAL_ALIGNMENT_LEFT, size.x - 360, 13, DIM)
	_button(Rect2(size.x - 100, 12, 84, 28), "Close", "close", null)
	if tr.kind != "market":   # every trader on the road sells survey charts of the way east
		_button(Rect2(size.x - 486, 12, 148, 28), "Survey chart  %d" % RoadMap.CHART_PRICE, "chart", null)
	# the bounty line: what this trader wants done, or the one you hold
	var by: float = size.y - 44.0
	draw_rect(Rect2(12, by - 6, size.x - 24, 36), Color(0.14, 0.11, 0.08, 0.9))
	var tb: Dictionary = main.trade.bounty
	if tr.kind == "camp":
		# a camp has no bounty: it has news of the road ahead, which you can make your destination
		var ru: Array = main.roadside.rumour(int(tr.k))
		var dest: Dictionary = main.roadside.destination
		var going: bool = not dest.is_empty() and absf(float(dest.x) - float(ru[1])) < 1.0
		draw_string(font, Vector2(22, by + 17), "RUMOUR · %s" % String(ru[3]), HORIZONTAL_ALIGNMENT_LEFT, size.x - 200, 14, GOOD if going else AMBER)
		var done_before: bool = main.roadside.told.has(int(tr.k)) and not going
		_button(Rect2(size.x - 148, by - 2, 132, 28), "Heading there" if going else ("Followed" if done_before else "Head there"), "rumour", int(tr.k), not going and not done_before)
	elif tb.is_empty():
		var off: Dictionary = main.trade.bounty_offer(tr)
		draw_string(font, Vector2(22, by + 17), "BOUNTY · %s  ·  pays %d scrap metal + a %s" % [off.text, int(off.scrap), Parts.def(off.part).name], HORIZONTAL_ALIGNMENT_LEFT, size.x - 200, 14, AMBER)
		_button(Rect2(size.x - 148, by - 2, 132, 28), "Take bounty", "bounty", null)
	else:
		var pr: int = main.trade.bounty_progress()
		var done: bool = pr >= int(tb.need)
		draw_string(font, Vector2(22, by + 17), "YOUR BOUNTY · %s  ·  %d / %d%s" % [tb.text, mini(pr, int(tb.need)), int(tb.need), "  ·  done!" if done else ""], HORIZONTAL_ALIGNMENT_LEFT, size.x - 200, 14, GOOD if done else TEXT)
		_button(Rect2(size.x - 148, by - 2, 132, 28), "Claim reward", "claim", null, done)
	var half: float = (size.x - 48.0) * 0.5
	# for sale
	var x0 := 16.0
	var y := 74.0
	draw_string(font, Vector2(x0, y), "FOR SALE", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, AMBER)
	y += 10.0
	var list: Array = main.trade.offers(tr)
	for i in list.size():
		var o: Dictionary = list[i]
		var d := Parts.def(o.t)
		var sold: bool = o.get("sold", false)
		var line: String = "%s   T%d · %dx%d" % [d.name, int(d.get("tier", 1)), d.w, d.h]
		draw_string(font, Vector2(x0, y + 20), line, HORIZONTAL_ALIGNMENT_LEFT, half - 140, 14, DIM if sold else TEXT)
		if sold:
			draw_string(font, Vector2(x0 + half - 120, y + 20), "sold", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, DIM)
		else:
			var ok: bool = scrap >= int(o.price) or main.get("dev_free_build")
			_button(Rect2(x0 + half - 128, y + 2, 124, ROW - 4), "Buy  %d" % int(o.price), "buy", i, ok)
		y += ROW
	# your parts
	var x1: float = 32.0 + half
	y = 74.0
	draw_string(font, Vector2(x1, y), "YOUR SALVAGED PARTS", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, AMBER)
	y += 10.0
	var mine := _mine()
	if mine.is_empty():
		draw_string(font, Vector2(x1, y + 20), "None yet: salvage wrecks (hold F) to find parts to sell.", HORIZONTAL_ALIGNMENT_LEFT, half, 13, DIM)
	var rows: int = int((size.y - y - 20.0) / ROW)
	scroll_sell = clampi(scroll_sell, 0, maxi(0, mine.size() - rows))
	for j in range(scroll_sell, mini(mine.size(), scroll_sell + rows)):
		var e: Array = mine[j]
		var d := Parts.def(e[0])
		draw_string(font, Vector2(x1, y + 20), "%s  x%d" % [d.name, int(e[1])], HORIZONTAL_ALIGNMENT_LEFT, half - 140, 14, TEXT)
		_button(Rect2(x1 + half - 128, y + 2, 124, ROW - 4), "Sell  %d" % Trade.sell_price_at(e[0], tr), "sell", e[0])
		y += ROW
	PanelGrip.draw_corner(self, size)
