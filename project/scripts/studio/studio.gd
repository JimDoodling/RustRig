extends Control
## RustRig Asset Studio: browse every asset in the project with its file info, import settings, every JSON entry that
## places or describes it and every line of code that uses it; edit images with layers, masks, blend modes, selections,
## a floating layer for transforms, paint and retouch tools, adjustments, batch work and sprite sheets; edit a backdrop
## theme on one canvas the size of the game's screen, with each layer where the game draws it.
##
## Two modes (top right, or Tab... see Help):
##   Browse  folders and search on the left, thumbnails in the middle, the picked asset's info / data on the right
##   Edit    tool strip on the left with the colours, an options bar over the canvas for the current tool, the canvas
##           with a live preview under it, and Layers + History (and Backdrop on a stage) on the right
## Run it with AssetStudio.exe or asset_studio.bat (it needs the project folder, not the exported game).

var idx := StudioIndex.new()
var doc: StudioDoc
var cur: Dictionary = {}           # the asset picked in the browser
var cur_dir := "res://art"
var clipboard: Image
var mode := 0                      # 0 browse, 1 edit, 2 generate
var loot: StudioLootPanel           # Loot mode: the loot table (data/loot/*.csv) with a live drop preview
var gen: StudioGenPanel            # Generate mode: prompts in our pipeline's recipes, sent to Krea

var canvas: StudioCanvas
var tree: Tree
var search: LineEdit
var kind_pick: OptionButton
var grid: ItemList
var tabs: TabContainer             # the centre pages: 0 browser, 1 editor (its tab bar is hidden; the mode buttons switch)
var opts: HFlowContainer           # the options bar for the current tool (and the floating layer)
var info: RichTextLabel
var sign_chk: CheckBox             # the asset's sign-off tick (Signoff): unticked, the game doesn't load it
var meta_tree: Tree
var seat_chk: CheckBox
var seat_pose: OptionButton
var seat_off: Array = []          # [SpinBox x, SpinBox y]
var seat_nudge: CheckButton
var seat_layer: OptionButton
var _seat_ref := {}               # the library entry being edited: {json, keys}
var _seat_loading := false
# the Weapon box (per item, in the library entry's stats: w_ballistics, w_look, w_sound, w_hit_sound, w_spd, w_dmg,
# w_cool, w_range, w_life, w_pivot [x, y] m, w_muzzle m)
var wpn_box: VBoxContainer
var wpn_type: OptionButton
var wpn_look: OptionButton
var wpn_snd: OptionButton
var wpn_hit: OptionButton
var wpn_stat := {}               # key -> SpinBox
var wpn_piv: Array = []          # [SpinBox x, SpinBox y]
var wpn_muzzle: SpinBox
var wpn_nudge: CheckButton
var _wpn_file_for := ""          # which sound the file dialog is attaching ("w_sound" / "w_hit_sound")
const STOCK_SOUNDS := ["gun", "gun_light", "gatling", "autocannon", "cannon", "recoilless", "thump", "flak", "twang",
	"harpoon", "whoosh", "laser", "laser_big", "rail", "flame", "hiss", "boom", "boom_s", "thud", "thunk", "clang",
	"ricochet", "sizzle", "splat", "splash", "click"]
var import_box: VBoxContainer
var status: Label                  # the status bar's message
var file_dlg: FileDialog
var _file_cb: Callable
var _tool_btns := {}
var _thumb_queue: Array = []
var _xf_fields := {}
var _player: AudioStreamPlayer
var _side: TabContainer
var preview: StudioPreview
var preview_dock: Control
var browse_split: VSplitContainer   # the preview dock moves between these: under the thumbnails, or under the canvas
var edit_split: VSplitContainer
var bd_theme := ""                 # the backdrop theme open on the stage ("" = a plain image)
var bd_box: VBoxContainer
var _bd_fields := {}
var used_list: ItemList
var used_head: Label
var layer_tree: Tree
var layer_opacity: SpinBox
var layer_blend: OptionButton
var hist_list: ItemList
var _hist_syncing := false
var _layer_syncing := false
var _place_dirty := false          # backdrop placements changed and not saved to layout.json
var left_browse: Control
var tool_strip: Control
var options_panel: Control
var doc_title: Label
var _mode_btns: Array = []
var fg_btn: ColorPickerButton
var bg_btn: ColorPickerButton
var st_tool: Label
var st_xy: Label
var st_col: ColorRect
var st_hex: Label
var st_size: Label
var st_zoom: Label
var st_dirty: Label
var _msg_until := 0
var _thumb := 96
var _tree_items := {}
var _side_tab := {0: "Asset", 1: "Layers"}     # the last side tab used in each mode
var _live_at := 0
var _live_dirty := false
var _float_shown := false
var cfg := ConfigFile.new()
const CFG_PATH := "user://studio.cfg"

## a working palette for RustRig art (rust, leather, sand, ink, steel, the red scarf ...) and the last colours used
const PALETTE := [Color("1a110b"), Color("3b2e26"), Color("5e4a3e"), Color("8a3a2a"), Color("b8875f"), Color("b08a3a"), Color("c8a46a"), Color("d8c8a4"),
	Color("6b6148"), Color("4a4034"), Color("5f6468"), Color("3a3e41"), Color("9aa0a4"), Color("3f8f8a"), Color("4a90c8"), Color("e8f4ff"),
	Color("ff3a20"), Color("ffb040"), Color("2c2118"), Color("ffffff")]
var recent_colors: Array = []

# ---------------- look ----------------
const C_APP := Color("16171a")
const C_PANEL := Color("1f2024")
const C_RAISED := Color("2a2c31")
const C_HOVER := Color("34373d")
const C_INPUT := Color("121316")
const C_BORDER := Color("3a3d44")
const C_TEXT := Color("e6e6e6")
const C_DIM := Color("a3a6ad")
const C_FAINT := Color("6f737b")
const C_ACCENT := Color("e8b45a")
const C_ACCENT_BG := Color("3d321e")
const C_DANGER := Color("e06c5a")
const C_CANVAS := Color("2b2c30")

## tools in groups (null = a gap): [id, name, key hint]
const TOOLS := [["move", "Move", "V"], ["transform", "Transform", "T"], null,
	["rect", "Rect", "M"], ["ellipse", "Ellipse", "Shift+M"], ["lasso", "Lasso", "L"], ["wand", "Wand", "W"], ["colorsel", "Colour select", "Shift+W"], ["crop", "Crop", "C"], null,
	["brush", "Brush", "B"], ["eraser", "Eraser", "E"], ["clone", "Clone", "S"], ["smudge", "Smudge", "K"], ["tone", "Dodge/burn", "O"], null,
	["bucket", "Bucket", "G"], ["gradient", "Gradient", "Shift+G"], ["shape", "Shape", "U"], null,
	["picker", "Eyedropper", "I"], ["pan", "Pan", "H"], ["place", "Place layer", "P"]]
## single keys (and Shift+key) for tools: Photoshop / Krita habits
const TOOL_KEYS := {KEY_V: "move", KEY_T: "transform", KEY_M: "rect", KEY_L: "lasso", KEY_W: "wand", KEY_C: "crop",
	KEY_B: "brush", KEY_E: "eraser", KEY_S: "clone", KEY_K: "smudge", KEY_O: "tone", KEY_G: "bucket", KEY_U: "shape",
	KEY_I: "picker", KEY_H: "pan", KEY_P: "place"}
const TOOL_SHIFT_KEYS := {KEY_M: "ellipse", KEY_W: "colorsel", KEY_G: "gradient"}
const TOOL_TIPS := {
	"move": "Drag to move the selection (or the whole layer). Arrow keys nudge 1 px, Shift 10 px. Enter applies, Esc cancels.",
	"transform": "Corners scale (Shift keeps aspect), the blue dot rotates (Shift snaps 15°), Alt+drag skews.",
	"rect": "Drag to select. Shift adds, Alt subtracts, Shift+Alt intersects.", "ellipse": "Drag to select. Shift adds, Alt subtracts.",
	"lasso": "Drag round the area. Shift adds, Alt subtracts.", "wand": "Click a colour: the touching area of similar colour.",
	"colorsel": "Click a colour: every similar pixel.", "crop": "Drag the area to keep.",
	"brush": "Paint. [ ] size, Shift+[ ] hardness, Alt+click picks a colour.", "eraser": "Erase. [ ] size, Alt+click picks a colour.",
	"clone": "Alt+click where to copy from, then paint.", "smudge": "Drag to push colours along.", "tone": "Paint to lighten; tick Burn to darken.",
	"bucket": "Fill the touching area of similar colour.", "gradient": "Drag from the first colour to the second.", "shape": "Drag a line, rectangle or ellipse. Shift: square / circle.",
	"picker": "Click to pick the colour (from every visible layer).", "pan": "Drag to pan (Space+drag or middle button with any tool).",
	"place": "Backdrops: drag the edited layer on the game screen; Alt+drag up / down resizes it."}

func _remember_color(c: Color) -> void:
	c.a = 1.0
	recent_colors.erase(c)
	recent_colors.push_front(c)
	if recent_colors.size() > 10: recent_colors.resize(10)

## the studio's theme, built in code: dark panels, one amber accent for whatever is active, readable sizes
func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 15
	var sb := func(bg: Color, border := Color(0, 0, 0, 0), bw := 0, radius := 3, m := Vector4(8, 4, 8, 4)) -> StyleBoxFlat:
		var s := StyleBoxFlat.new(); s.bg_color = bg
		s.border_color = border; s.set_border_width_all(bw); s.set_corner_radius_all(radius)
		s.content_margin_left = m.x; s.content_margin_top = m.y; s.content_margin_right = m.z; s.content_margin_bottom = m.w
		return s
	for t in ["Button", "MenuButton", "OptionButton"]:
		th.set_stylebox("normal", t, sb.call(C_RAISED, C_BORDER, 1))
		th.set_stylebox("hover", t, sb.call(C_HOVER, C_BORDER, 1))
		var pr: StyleBoxFlat = sb.call(C_ACCENT_BG, C_ACCENT, 1); pr.border_width_left = 3
		th.set_stylebox("pressed", t, pr)
		th.set_stylebox("hover_pressed", t, pr)
		th.set_stylebox("focus", t, StyleBoxEmpty.new())
		th.set_stylebox("disabled", t, sb.call(C_PANEL, C_BORDER, 1))
		th.set_color("font_color", t, C_TEXT); th.set_color("font_pressed_color", t, C_ACCENT); th.set_color("font_hover_pressed_color", t, C_ACCENT)
		th.set_color("font_disabled_color", t, C_FAINT)
	th.set_stylebox("normal", "MenuButton", sb.call(Color(0, 0, 0, 0)))
	th.set_stylebox("hover", "MenuButton", sb.call(C_HOVER))
	th.set_stylebox("pressed", "MenuButton", sb.call(C_HOVER))
	for t in ["LineEdit"]:
		th.set_stylebox("normal", t, sb.call(C_INPUT, C_BORDER, 1, 3, Vector4(6, 3, 6, 3)))
		th.set_stylebox("focus", t, sb.call(C_INPUT, C_ACCENT, 1, 3, Vector4(6, 3, 6, 3)))
		th.set_color("font_color", t, C_TEXT)
	for t in ["ItemList", "Tree"]:
		th.set_stylebox("panel", t, sb.call(C_INPUT, C_BORDER, 1, 3, Vector4(4, 4, 4, 4)))
		th.set_stylebox("focus", t, StyleBoxEmpty.new())
		var sel: StyleBoxFlat = sb.call(C_ACCENT_BG, C_ACCENT, 0, 2, Vector4(6, 2, 4, 2))
		th.set_stylebox("selected", t, sel); th.set_stylebox("selected_focus", t, sel)
		th.set_stylebox("cursor", t, StyleBoxEmpty.new()); th.set_stylebox("cursor_unfocused", t, StyleBoxEmpty.new())
		th.set_color("font_color", t, C_TEXT); th.set_color("font_selected_color", t, C_ACCENT)
	th.set_constant("draw_relationship_lines", "Tree", 0)
	th.set_color("guide_color", "ItemList", Color(0, 0, 0, 0))
	th.set_stylebox("panel", "TabContainer", sb.call(C_PANEL, Color(0, 0, 0, 0), 0, 0, Vector4(6, 6, 6, 6)))
	var tsel: StyleBoxFlat = sb.call(C_PANEL, C_ACCENT, 0, 0, Vector4(10, 4, 10, 4)); tsel.border_width_top = 2
	th.set_stylebox("tab_selected", "TabContainer", tsel)
	th.set_stylebox("tab_unselected", "TabContainer", sb.call(C_APP, Color(0, 0, 0, 0), 0, 0, Vector4(10, 4, 10, 4)))
	th.set_stylebox("tab_hovered", "TabContainer", sb.call(C_HOVER, Color(0, 0, 0, 0), 0, 0, Vector4(10, 4, 10, 4)))
	th.set_color("font_selected_color", "TabContainer", C_TEXT); th.set_color("font_unselected_color", "TabContainer", C_DIM)
	th.set_stylebox("panel", "PanelContainer", sb.call(C_PANEL, Color(0, 0, 0, 0), 0, 0, Vector4(6, 4, 6, 4)))
	th.set_color("font_color", "Label", C_TEXT)
	th.set_color("font_color", "CheckBox", C_TEXT); th.set_color("font_pressed_color", "CheckBox", C_TEXT); th.set_color("font_hover_color", "CheckBox", C_TEXT)
	# tick boxes that can be seen when unticked
	var box := func(on: bool) -> ImageTexture:
		var im := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
		for y in 16:
			for x in 16:
				var edge := x < 2 or y < 2 or x > 13 or y > 13
				if on:
					im.set_pixel(x, y, C_ACCENT if (edge or (x >= 4 and x <= 11 and y >= 4 and y <= 11)) else C_INPUT)
				else:
					im.set_pixel(x, y, C_DIM if edge else C_INPUT)
		return ImageTexture.create_from_image(im)
	var off_t: ImageTexture = box.call(false); var on_t: ImageTexture = box.call(true)
	for t in ["CheckBox"]:
		th.set_icon("unchecked", t, off_t); th.set_icon("checked", t, on_t)
		th.set_icon("unchecked_disabled", t, off_t); th.set_icon("checked_disabled", t, on_t)
		th.set_stylebox("normal", t, StyleBoxEmpty.new()); th.set_stylebox("pressed", t, StyleBoxEmpty.new())
		th.set_stylebox("hover", t, StyleBoxEmpty.new()); th.set_stylebox("hover_pressed", t, StyleBoxEmpty.new()); th.set_stylebox("focus", t, StyleBoxEmpty.new())
	th.set_icon("checked", "Tree", on_t); th.set_icon("unchecked", "Tree", off_t)
	th.set_stylebox("panel", "PopupMenu", sb.call(C_PANEL, C_BORDER, 1, 3, Vector4(4, 4, 4, 4)))
	th.set_color("font_color", "PopupMenu", C_TEXT); th.set_color("font_accelerator_color", "PopupMenu", C_FAINT)
	th.set_stylebox("hover", "PopupMenu", sb.call(C_ACCENT_BG))
	th.set_color("font_hover_color", "PopupMenu", C_ACCENT)
	return th

## a button that never takes keyboard focus (so Enter / Space / letters always reach the canvas and the shortcuts)
func _btn(text: String, cb: Callable, tip := "", primary := false, danger := false) -> Button:
	var b := Button.new(); b.text = text; b.focus_mode = Control.FOCUS_NONE; b.tooltip_text = tip
	b.pressed.connect(cb)
	if primary:
		var s := StyleBoxFlat.new(); s.bg_color = C_ACCENT; s.set_corner_radius_all(3)
		s.content_margin_left = 8; s.content_margin_right = 8; s.content_margin_top = 4; s.content_margin_bottom = 4
		b.add_theme_stylebox_override("normal", s); b.add_theme_stylebox_override("hover", s)
		b.add_theme_color_override("font_color", C_APP); b.add_theme_color_override("font_hover_color", C_APP)
	if danger:
		b.add_theme_color_override("font_color", C_DANGER)
	return b

func _check(text: String, on: bool, cb: Callable, tip := "") -> CheckBox:
	var c := CheckBox.new(); c.text = text; c.button_pressed = on; c.focus_mode = Control.FOCUS_NONE; c.tooltip_text = tip
	c.toggled.connect(cb)
	return c

func _caption(text: String, col := C_DIM, sz := 13, wrap := false) -> Label:
	var l := Label.new(); l.text = text; l.add_theme_color_override("font_color", col); l.add_theme_font_size_override("font_size", sz)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

## a section header: short, uppercase, accent; any explanation goes in its tooltip
func _section(parent: Control, title: String, tip := "") -> VBoxContainer:
	var l := Label.new(); l.text = title.to_upper(); l.tooltip_text = tip; l.mouse_filter = Control.MOUSE_FILTER_STOP if tip != "" else Control.MOUSE_FILTER_IGNORE
	l.add_theme_color_override("font_color", C_ACCENT); l.add_theme_font_size_override("font_size", 13)
	var gap := Control.new(); gap.custom_minimum_size.y = 6
	parent.add_child(gap); parent.add_child(l)
	var b := VBoxContainer.new(); parent.add_child(b)
	return b

# ---------------- building the window ----------------
func _ready() -> void:
	# the editor's own icon in the taskbar and title bar (the game keeps icon.png)
	var ic := Image.load_from_file(ProjectSettings.globalize_path("res://studio_icon.png"))
	if ic != null and not ic.is_empty():
		DisplayServer.set_icon(ic)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = _make_theme()
	cfg.load(CFG_PATH)
	get_tree().set_auto_accept_quit(false)
	var bg := ColorRect.new(); bg.color = C_APP; bg.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(bg)
	_player = AudioStreamPlayer.new(); add_child(_player)
	var root := VBoxContainer.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_theme_constant_override("separation", 0); add_child(root)
	root.add_child(_build_top())
	options_panel = PanelContainer.new(); options_panel.custom_minimum_size.y = 40; root.add_child(options_panel)
	opts = HFlowContainer.new(); opts.add_theme_constant_override("h_separation", 10); options_panel.add_child(opts)
	var split := HSplitContainer.new(); split.size_flags_vertical = Control.SIZE_EXPAND_FILL; root.add_child(split)
	var left := HBoxContainer.new(); split.add_child(left)
	left_browse = _build_left(); left.add_child(left_browse)
	tool_strip = _build_tool_strip(); left.add_child(tool_strip)
	var split2 := HSplitContainer.new(); split2.size_flags_horizontal = Control.SIZE_EXPAND_FILL; split.add_child(split2)
	tabs = TabContainer.new(); tabs.tabs_visible = false; tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL; split2.add_child(tabs)
	tabs.add_child(_build_browser_page())
	tabs.add_child(_build_editor_page())
	split2.add_child(_build_right())
	gen = StudioGenPanel.new(); gen.name = "Generate"; tabs.add_child(gen)
	loot = StudioLootPanel.new(); loot.name = "Loot"; tabs.add_child(loot)
	root.add_child(_build_status())
	file_dlg = FileDialog.new(); file_dlg.access = FileDialog.ACCESS_FILESYSTEM; file_dlg.use_native_dialog = true; add_child(file_dlg)
	file_dlg.file_selected.connect(func(p): if _file_cb.is_valid(): _file_cb.call(p))
	gen.setup(self)
	loot.setup(self)
	_apply_ui_scale(float(cfg.get_value("ui", "scale", 1.0)))
	canvas.col2 = Color.WHITE
	fg_btn.color = Color(canvas.col, 1.0); bg_btn.color = canvas.col2
	_set_tool("rect")
	_set_mode(0)
	_rescan()

func _build_top() -> Control:
	var pc := PanelContainer.new()
	var s := StyleBoxFlat.new(); s.bg_color = C_APP; s.border_color = C_BORDER; s.border_width_bottom = 1
	s.content_margin_left = 4; s.content_margin_right = 8; s.content_margin_top = 2; s.content_margin_bottom = 2
	pc.add_theme_stylebox_override("panel", s)
	var h := HBoxContainer.new(); pc.add_child(h)
	for m in _menus(): h.add_child(m)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(sp)
	doc_title = Label.new(); doc_title.add_theme_color_override("font_color", C_DIM); doc_title.clip_text = true
	doc_title.custom_minimum_size.x = 300; doc_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; doc_title.size_flags_horizontal = Control.SIZE_SHRINK_END; h.add_child(doc_title)
	var gap := Control.new(); gap.custom_minimum_size.x = 12; h.add_child(gap)
	var grp := ButtonGroup.new()
	for m in [["Browse", 0, "Browse assets (F3)"], ["Edit", 1, "Edit the open image (F4)"], ["Generate", 2, "Make new art with Krea in our pipeline's recipes (F5)"], ["Loot", 3, "Edit the loot table: tiers, sources and every part's drop odds (F6)"]]:
		var b := Button.new(); b.text = m[0]; b.toggle_mode = true; b.button_group = grp; b.focus_mode = Control.FOCUS_NONE; b.tooltip_text = m[2]
		b.pressed.connect(_set_mode.bind(m[1])); h.add_child(b); _mode_btns.append(b)
	return pc

func _menu(title: String, items: Array) -> MenuButton:
	# shortcut text is shown beside the item; the keys themselves are handled in _unhandled_key_input (with focus
	# rules), never by menu accelerators that fire wherever the focus is
	var mb := MenuButton.new(); mb.text = title; mb.flat = true; mb.focus_mode = Control.FOCUS_NONE
	var pm := mb.get_popup()
	for i in items.size():
		var it = items[i]
		if it == null:
			pm.add_separator(); continue
		pm.add_item(it[0] + ("      " + it[2] if it.size() > 2 else ""), i)
	pm.id_pressed.connect(func(id): items[id][1].call())
	return mb

func _menus() -> Array:
	var out: Array = []
	out.append(_menu("File", [["New image...", _new_image, "Ctrl+N"], ["Open selected", _open_current, "Ctrl+O"],
		["Open file from disk...", _open_external], ["Import into this folder...", _import_file], null,
		["Save", _save, "Ctrl+S"], ["Save as...", _save_as, "Ctrl+Shift+S"], ["Export copy...", _export],
		["Next file", func(): _step_file(1, false), "Ctrl+Right"], ["Previous file", func(): _step_file(-1, false), "Ctrl+Left"],
		["Save and next", func(): _step_file(1, true), "Ctrl+Shift+Right"],
		["Revert to saved", _revert], null, ["Duplicate asset", _duplicate], ["Rename asset...", _rename], ["Move asset to _trash", _trash], null,
		["Reimport for the game", _reimport], ["Rescan project", _rescan], ["Open asset folder", func(): OS.shell_open(StudioIndex.abs_path(cur_dir))]]))
	out.append(_menu("Edit", [["Undo", func(): _doc_do(func(): doc.undo()), "Ctrl+Z"], ["Redo", func(): _doc_do(func(): doc.redo()), "Ctrl+Shift+Z / Ctrl+Y"], null,
		["Cut", _cut, "Ctrl+X"], ["Copy", _copy, "Ctrl+C"], ["Copy merged", _copy_merged, "Ctrl+Shift+C"], ["Paste", _paste, "Ctrl+V"], ["Paste from system clipboard", _paste_system],
		["Delete (clear to transparent)", func(): _doc_do(func(): doc.clear_sel()), "Delete"], ["Fill with colour", func(): _doc_do(func(): doc.fill(canvas.col))], null,
		["Apply floating layer", func(): _doc_do(func(): doc.anchor()), "Enter"], ["Cancel floating layer", func(): _doc_do(func(): doc.cancel_float()), "Esc"]]))
	out.append(_menu("Select", [["All", func(): _doc_do(func(): doc.select_all()), "Ctrl+A"], ["None", func(): _doc_do(func(): doc.select_none()), "Ctrl+D"],
		["Invert", func(): _doc_do(func(): doc.select_invert()), "Ctrl+Shift+I"], ["Opaque pixels", func(): _doc_do(func(): doc.select_opaque())], null,
		["Grow...", func(): _ask("Grow selection", [["Pixels", 2, 1, 200]], func(v): doc.select_grow(int(v[0])))],
		["Shrink...", func(): _ask("Shrink selection", [["Pixels", 2, 1, 200]], func(v): doc.select_grow(-int(v[0])))],
		["Border...", func(): _ask("Border selection", [["Pixels", 3, 1, 100]], func(v): doc.select_border(int(v[0])))],
		["Feather...", func(): _ask("Feather selection", [["Radius", 4, 1, 100]], func(v): doc.select_feather(int(v[0])))], null,
		["Save selection to slot 1", func(): _sel_slot(1, true)], ["Save selection to slot 2", func(): _sel_slot(2, true)], ["Save selection to slot 3", func(): _sel_slot(3, true)],
		["Load selection 1", func(): _sel_slot(1, false)], ["Load selection 2", func(): _sel_slot(2, false)], ["Load selection 3", func(): _sel_slot(3, false)], null,
		["By colour (foreground colour)...", func(): _ask("Select by colour", [["Tolerance %", 12, 0, 100]], func(v): _select_pick_color(v[0] / 100.0))]]))
	out.append(_menu("Image", [["Crop to selection", func(): _doc_do(func(): doc.crop(doc.sel_bounds()))], ["Trim transparent edges", func(): _doc_do(func(): doc.trim())], null,
		["Resize image...", _ask_resize], ["Canvas size...", _ask_canvas], null,
		["Flip horizontal", func(): _doc_do(func(): doc.flip(true))], ["Flip vertical", func(): _doc_do(func(): doc.flip(false))],
		["Rotate 90 clockwise", func(): _doc_do(func(): doc.rotate90(true))], ["Rotate 90 anticlockwise", func(): _doc_do(func(): doc.rotate90(false))], null,
		["Offset half width (wrap: brings a tile seam to the middle)", func(): _doc_do(func(): doc.offset_wrap(doc.w() / 2, 0)), "Shift+O"],
		["Offset...", func(): _ask("Offset with wrap", [["X px", 0, -8192, 8192], ["Y px", 0, -8192, 8192]], func(v): doc.offset_wrap(int(v[0]), int(v[1])))], null,
		["Lift selection to floating layer", func(): _doc_do(func(): doc.lift()), "Ctrl+T"],
		["Scale floating layer...", func(): _ask("Scale floating layer", [["X %", 100, 1, 1000], ["Y %", 100, 1, 1000]], func(v): _float_set({"sx": v[0], "sy": v[1]}))],
		["Rotate floating layer...", func(): _ask("Rotate floating layer", [["Degrees", 0, -360, 360]], func(v): _float_set({"rot": v[0]}))],
		["Skew floating layer...", func(): _ask("Skew floating layer", [["X degrees", 0, -80, 80], ["Y degrees", 0, -80, 80]], func(v): _float_set({"kx": v[0], "ky": v[1]}))]]))
	out.append(_menu("Adjust", [["Hue / saturation / value...", func(): _ask("Hue / saturation / value", [["Hue shift °", 0, -180, 180], ["Saturation %", 0, -100, 200], ["Value %", 0, -100, 200]], func(v): doc.hsv_shift(v[0] / 360.0, v[1] / 100.0, v[2] / 100.0), true)],
		["Brightness / contrast...", func(): _ask("Brightness / contrast", [["Brightness %", 0, -100, 100], ["Contrast %", 0, -100, 300]], func(v): doc.brightness_contrast(v[0] / 100.0, v[1] / 100.0), true)],
		["Levels...", func(): _ask("Levels", [["Black point %", 0, 0, 99], ["White point %", 100, 1, 100], ["Gamma x100", 100, 10, 400]], func(v): doc.levels(v[0] / 100.0, v[1] / 100.0, v[2] / 100.0), true)],
		["Colorize (foreground)...", func(): _ask("Colorize", [["Amount %", 60, 0, 100]], func(v): doc.colorize(canvas.col, v[0] / 100.0), true)],
		["Desaturate", func(): _doc_do(func(): doc.desaturate())], ["Invert colours", func(): _doc_do(func(): doc.invert_colors())], null,
		["Colour to alpha (foreground)...", func(): _ask("Colour to alpha", [["Tolerance %", 10, 0, 100], ["Softness %", 10, 0, 100]], func(v): doc.color_to_alpha(canvas.col, v[0] / 100.0, v[1] / 100.0), true)],
		["Remove white background...", func(): _ask("Remove white", [["Tolerance %", 8, 0, 100], ["Softness %", 10, 0, 100]], func(v): doc.color_to_alpha(Color.WHITE, v[0] / 100.0, v[1] / 100.0), true)],
		["Replace colour (background -> foreground)...", func(): _ask("Replace colour", [["Tolerance %", 10, 0, 100]], func(v): doc.replace_color(canvas.col2, canvas.col, v[0] / 100.0), true)],
		["Opacity...", func(): _ask("Opacity", [["Percent", 100, 0, 100]], func(v): doc.alpha_scale(v[0] / 100.0), true)], null,
		["Clean edges (threshold, defringe, erode)...", func(): _ask("Clean edges", [["Alpha threshold %", 50, 1, 99], ["Defringe px", 1, 0, 8], ["Erode px", 0, 0, 8]], func(v): doc.clean_edges(v[0] / 100.0, int(v[1]), int(v[2])), true)],
		["Alpha threshold...", func(): _ask("Alpha threshold", [["Threshold %", 50, 1, 99]], func(v): doc.alpha_threshold(v[0] / 100.0), true)],
		["Defringe...", func(): _ask("Defringe", [["Pixels", 1, 1, 8]], func(v): doc.defringe(int(v[0])), true)],
		["Erode alpha...", func(): _ask("Erode alpha", [["Pixels", 1, 1, 8]], func(v): doc.erode_alpha(int(v[0])), true)], null,
		["Sharpen...", func(): _ask("Sharpen", [["Radius", 1, 1, 10], ["Amount %", 60, 1, 300]], func(v): doc.sharpen(int(v[0]), v[1] / 100.0), true)],
		["Add noise...", func(): _ask("Add noise", [["Amount %", 6, 1, 50], ["Mono (1) / colour (0)", 1, 0, 1]], func(v): doc.add_noise(v[0] / 100.0, v[1] > 0.5), true)],
		["Pixelate...", func(): _ask("Pixelate", [["Block px", 4, 2, 64]], func(v): doc.pixelate(int(v[0])), true)],
		["Posterize...", func(): _ask("Posterize", [["Levels", 6, 2, 64]], func(v): doc.posterize(int(v[0])), true)],
		["Blur...", func(): _ask("Blur", [["Radius", 2, 1, 50]], func(v): doc.blur(int(v[0])), true)],
		["Outline (foreground)...", func(): _ask("Outline", [["Width px", 2, 1, 30]], func(v): doc.outline(int(v[0]), canvas.col), true)]]))
	out.append(_menu("Layer", [["New layer", func(): _doc_do(func(): doc.add_layer())], ["Duplicate layer", func(): _doc_do(func(): doc.duplicate_layer())],
		["Delete layer", func(): _doc_do(func(): doc.delete_layer())], null, ["Move up", func(): _doc_do(func(): doc.move_layer(1))], ["Move down", func(): _doc_do(func(): doc.move_layer(-1))], null,
		["New layer from selection", func(): _doc_do(func(): doc.layer_from_selection())], ["Merge down", func(): _doc_do(func(): doc.merge_down())], ["Flatten", func(): _doc_do(func(): doc.flatten())], null,
		["Mask: show selection", func(): _doc_do(func(): doc.mask_from_selection())], ["Mask: hide selection", func(): _doc_do(func(): doc.mask_hide_selection())],
		["Invert mask", func(): _doc_do(func(): doc.mask_invert())], ["Mask to selection", func(): _doc_do(func(): doc.mask_to_selection())],
		["Apply mask", func(): _doc_do(func(): doc.mask_apply())], ["Delete mask", func(): _doc_do(func(): doc.mask_delete())]]))
	out.append(_menu("View", [["Fit", func(): canvas.fit(), "Ctrl+0"], ["100%", func(): canvas.set_zoom(1.0), "Ctrl+1"],
		["Zoom in", func(): canvas.set_zoom(canvas.zoom_step(1)), "+"], ["Zoom out", func(): canvas.set_zoom(canvas.zoom_step(-1)), "-"], null,
		["Show / hide side panels", _toggle_docks, "Tab"], ["Show / hide preview", _toggle_preview, "F2"], null,
		["Pixel grid on / off", func(): canvas.pixel_grid = not canvas.pixel_grid; canvas.queue_redraw()],
		["Part cell grid on / off", func(): canvas.cell_grid = Vector2i.ZERO if canvas.cell_grid.x > 0 else _part_cells(); canvas.queue_redraw()],
		["Backdrop tile seams on / off", func(): canvas.show_seams = not canvas.show_seams; canvas.queue_redraw()], null,
		["Background: checker", func(): _bg(0)], ["Background: dark", func(): _bg(1)], ["Background: light", func(): _bg(2)], ["Background: sky", func(): _bg(3)], null,
		["Interface size 100%", func(): _apply_ui_scale(1.0)], ["Interface size 125%", func(): _apply_ui_scale(1.25)],
		["Interface size 150%", func(): _apply_ui_scale(1.5)], ["Interface size 175%", func(): _apply_ui_scale(1.75)]]))
	out.append(_menu("Batch", [["Clean edges (threshold, defringe, erode)...", func(): _batch("Clean edges", [["Alpha threshold %", 50, 1, 99], ["Defringe px", 1, 0, 8], ["Erode px", 0, 0, 8]], func(d, v): d.clean_edges(v[0] / 100.0, int(v[1]), int(v[2])))],
		["Trim transparent edges", func(): _batch("Trim", [], func(d, v): d.trim())],
		["Resize %...", func(): _batch("Resize", [["Percent", 50, 1, 800]], func(d, v): d.resize_image(int(d.w() * v[0] / 100.0), int(d.h() * v[0] / 100.0)))],
		["Pad (add a transparent margin)...", func(): _batch("Pad", [["Pixels", 8, 1, 512]], func(d, v): d.canvas_size(d.w() + int(v[0]) * 2, d.h() + int(v[0]) * 2))],
		["Outline...", func(): _batch("Outline", [["Width px", 2, 1, 30]], func(d, v): d.outline(int(v[0]), v[1]), true)],
		["Remove white background...", func(): _batch("Remove white", [["Tolerance %", 8, 0, 100], ["Softness %", 10, 0, 100]], func(d, v): d.color_to_alpha(Color.WHITE, v[0] / 100.0, v[1] / 100.0))],
		["Colour to alpha...", func(): _batch("Colour to alpha", [["Tolerance %", 10, 0, 100], ["Softness %", 10, 0, 100]], func(d, v): d.color_to_alpha(v[2], v[0] / 100.0, v[1] / 100.0), true)],
		["Hue / saturation / value...", func(): _batch("Hue / saturation / value", [["Hue shift °", 0, -180, 180], ["Saturation %", 0, -100, 200], ["Value %", 0, -100, 200]], func(d, v): d.hsv_shift(v[0] / 360.0, v[1] / 100.0, v[2] / 100.0))],
		["Brightness / contrast...", func(): _batch("Brightness / contrast", [["Brightness %", 0, -100, 100], ["Contrast %", 0, -100, 300]], func(d, v): d.brightness_contrast(v[0] / 100.0, v[1] / 100.0))],
		["Opacity...", func(): _batch("Opacity", [["Percent", 100, 0, 100]], func(d, v): d.alpha_scale(v[0] / 100.0))],
		["Flip horizontal", func(): _batch("Flip", [], func(d, v): d.flip(true))], null,
		["Pack selected into a sprite sheet...", _pack_sheet], ["Slice the open image into tiles...", _slice_tiles]]))
	out.append(_menu("Help", [["Keys and tools", _help, "F1"]]))
	return out

func _build_left() -> VBoxContainer:
	var v := VBoxContainer.new(); v.custom_minimum_size = Vector2(250, 0)
	search = LineEdit.new(); search.placeholder_text = "Search all assets"; search.clear_button_enabled = true
	search.text_changed.connect(func(_t): _fill_grid()); v.add_child(search)
	kind_pick = OptionButton.new(); kind_pick.focus_mode = Control.FOCUS_NONE
	for k in ["All types", "Images", "Data", "Audio", "Models", "Code", "Other"]: kind_pick.add_item(k)
	kind_pick.item_selected.connect(func(_i): _fill_grid()); v.add_child(kind_pick)
	tree = Tree.new(); tree.size_flags_vertical = Control.SIZE_EXPAND_FILL; tree.hide_root = true
	tree.item_selected.connect(func(): cur_dir = tree.get_selected().get_metadata(0); _fill_grid())
	v.add_child(tree)
	return v

## Edit mode's left edge: the tools in groups, then the foreground / background colours
func _build_tool_strip() -> VBoxContainer:
	var v := VBoxContainer.new(); v.custom_minimum_size = Vector2(150, 0); v.add_theme_constant_override("separation", 2)
	var grp := ButtonGroup.new()
	for t in TOOLS:
		if t == null:
			var gap := Control.new(); gap.custom_minimum_size.y = 6; v.add_child(gap); continue
		var b := Button.new(); b.text = t[1]; b.toggle_mode = true; b.button_group = grp; b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.tooltip_text = "%s  (%s)\n%s" % [t[1], t[2], TOOL_TIPS.get(t[0], "")]
		b.add_theme_font_size_override("font_size", 14)
		var kl := Label.new(); kl.text = String(t[2]).replace("Shift+", "Sh "); kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kl.add_theme_color_override("font_color", C_FAINT); kl.add_theme_font_size_override("font_size", 12)
		kl.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE); kl.offset_left = -50; kl.offset_right = -6
		kl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; kl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(kl)
		b.pressed.connect(_set_tool.bind(t[0])); v.add_child(b); _tool_btns[t[0]] = b
	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(sp)
	var cl := _caption("COLOURS", C_ACCENT, 12); v.add_child(cl)
	var ch := HBoxContainer.new(); v.add_child(ch)
	fg_btn = ColorPickerButton.new(); fg_btn.custom_minimum_size = Vector2(40, 30); fg_btn.focus_mode = Control.FOCUS_NONE
	fg_btn.tooltip_text = "Foreground colour (paints). X swaps, D resets."
	fg_btn.color_changed.connect(func(c): canvas.col = Color(c, canvas.col.a))
	fg_btn.popup_closed.connect(func(): _remember_color(canvas.col); _build_opts())
	bg_btn = ColorPickerButton.new(); bg_btn.custom_minimum_size = Vector2(40, 30); bg_btn.focus_mode = Control.FOCUS_NONE
	bg_btn.tooltip_text = "Background colour (the gradient's far end, replace colour's source). X swaps, D resets."
	bg_btn.color_changed.connect(func(c): canvas.col2 = c)
	ch.add_child(fg_btn); ch.add_child(_btn("⇆", _swap_colors, "Swap (X)")); ch.add_child(bg_btn)
	return v

func _build_browser_page() -> VSplitContainer:
	browse_split = VSplitContainer.new(); browse_split.name = "Browser"
	var v := VBoxContainer.new(); v.size_flags_vertical = Control.SIZE_EXPAND_FILL; browse_split.add_child(v)
	var bar := HBoxContainer.new(); v.add_child(bar)
	bar.add_child(_caption("Thumbnails", C_DIM, 13))
	var sz := HSlider.new(); sz.min_value = 48; sz.max_value = 192; sz.step = 8; sz.value = _thumb; sz.custom_minimum_size.x = 160; sz.focus_mode = Control.FOCUS_NONE
	sz.value_changed.connect(func(val):
		_thumb = int(val); grid.fixed_icon_size = Vector2i(_thumb, _thumb); grid.fixed_column_width = _thumb + 48; _fill_grid())
	bar.add_child(sz)
	bar.add_child(_caption("   Sign-off", C_DIM, 13))
	bar.add_child(_btn("Tick selected", func(): _sign_selected(true), "Tick every selected asset: the game loads it"))
	bar.add_child(_btn("Untick selected", func(): _sign_selected(false), "Untick every selected asset: the game leaves it out"))
	grid = ItemList.new(); grid.max_columns = 0; grid.icon_mode = ItemList.ICON_MODE_TOP; grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.fixed_icon_size = Vector2i(_thumb, _thumb); grid.fixed_column_width = _thumb + 48; grid.same_column_width = true
	grid.max_text_lines = 2; grid.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	grid.select_mode = ItemList.SELECT_MULTI
	grid.multi_selected.connect(func(i, sel): if sel: _on_grid_selected(i))
	grid.item_selected.connect(_on_grid_selected); grid.item_activated.connect(func(_i): _open_current())
	grid.draw.connect(_draw_sign_boxes)
	grid.gui_input.connect(_grid_sign_input)
	v.add_child(grid)
	return browse_split

## sign-off: a tick box in the top-left corner of every image, sound and model in the grid. Everything starts ticked;
## an asset you untick doesn't load in the game (Signoff blanks it). Clicking the box toggles it without selecting
const SIGN_BOX := 18.0

static func _signable(f: Dictionary) -> bool:
	return String(f.get("kind", "")) in Signoff.KINDS and String(f.get("path", "")).begins_with("res://")

func _sign_rect(i: int) -> Rect2:
	var r := grid.get_item_rect(i)
	r.position.y -= grid.get_v_scroll_bar().value
	return Rect2(r.position + Vector2(4, 4), Vector2(SIGN_BOX, SIGN_BOX))

func _draw_sign_boxes() -> void:
	var vis := Rect2(Vector2.ZERO, grid.size)
	for i in grid.item_count:
		var f = grid.get_item_metadata(i)
		if not (f is Dictionary) or not _signable(f):
			continue
		var b := _sign_rect(i)
		if not vis.intersects(b):
			continue
		var on := Signoff.signed(String(f.path))
		if not on:
			var tile := grid.get_item_rect(i)
			tile.position.y -= grid.get_v_scroll_bar().value
			grid.draw_rect(tile, Color(0, 0, 0, 0.5))   # unticked: the whole tile dimmed
		grid.draw_rect(b, Color(0.08, 0.09, 0.1, 0.92))
		grid.draw_rect(b, C_ACCENT if on else Color(0.85, 0.3, 0.25), false, 2.0)
		if on:
			var a := b.position
			grid.draw_polyline(PackedVector2Array([a + Vector2(4, 9.5), a + Vector2(7.5, 13.5), a + Vector2(14, 4.5)]), C_ACCENT, 2.5, true)

func _grid_sign_input(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT):
		return
	var i := grid.get_item_at_position(ev.position, true)
	if i < 0:
		return
	var f = grid.get_item_metadata(i)
	if not (f is Dictionary) or not _signable(f) or not _sign_rect(i).grow(2).has_point(ev.position):
		return
	_set_sign(f, not Signoff.signed(String(f.path)))
	grid.accept_event()

func _set_sign(f: Dictionary, on: bool) -> void:
	Signoff.set_signed(String(f.path), on)
	grid.queue_redraw()
	if not cur.is_empty() and cur.abs == f.abs and sign_chk != null:
		sign_chk.set_pressed_no_signal(on)
	_msg("%s %s: the game %s" % [f.name, "ticked" if on else "unticked", "loads it" if on else "leaves it out (blank)"])

func _sign_selected(on: bool) -> void:
	var n := 0
	for i in grid.get_selected_items():
		var f = grid.get_item_metadata(i)
		if f is Dictionary and _signable(f) and Signoff.signed(String(f.path)) != on:
			Signoff.set_signed(String(f.path), on)
			n += 1
	grid.queue_redraw()
	if not cur.is_empty() and sign_chk != null and _signable(cur):
		sign_chk.set_pressed_no_signal(Signoff.signed(String(cur.path)))
	_msg("%d asset%s %s" % [n, "" if n == 1 else "s", "ticked" if on else "unticked: the game leaves them out"])

func _build_editor_page() -> VSplitContainer:
	var vs := VSplitContainer.new(); vs.name = "Editor"; edit_split = vs
	canvas = StudioCanvas.new(); canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL; vs.add_child(canvas)
	canvas.info.connect(_msg)
	canvas.placement_changed.connect(func(): _place_dirty = true; _bd_sync(); _update_title())
	canvas.hover.connect(_on_hover)
	canvas.picked.connect(func(c):
		canvas.col = Color(c, canvas.col.a); fg_btn.color = Color(c, 1.0); _remember_color(c); _build_opts(); _msg("Picked #%s" % c.to_html(false)))
	canvas.mouse_entered.connect(func():
		var fo := get_viewport().gui_get_focus_owner()
		if fo != search and not (fo is TextEdit) and not (fo != null and fo.get_window() != get_window()): canvas.grab_focus())
	preview_dock = _build_preview(); preview_dock.custom_minimum_size.y = 220; vs.add_child(preview_dock)
	preview_dock.visible = bool(cfg.get_value("ui", "preview", false))
	return vs

func _build_right() -> TabContainer:
	var side := TabContainer.new(); side.custom_minimum_size = Vector2(340, 0); side.clip_tabs = true
	side.add_theme_font_size_override("font_size", 14)
	_side = side
	_build_layers(side)
	_build_backdrop(side)
	# the asset: what it is, what uses it, how it is imported
	var sc2 := ScrollContainer.new(); sc2.name = "Asset"; sc2.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; side.add_child(sc2)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc2.add_child(v)
	var ib := _section(v, "Asset")
	info = RichTextLabel.new(); info.fit_content = true; info.bbcode_enabled = true; info.selection_enabled = true; ib.add_child(info)
	sign_chk = _check("Signed off: the game loads it", true, func(on): if not cur.is_empty() and _signable(cur): _set_sign(cur, on),
		"Untick and the game leaves this asset out (it loads blank)")
	sign_chk.visible = false
	ib.add_child(sign_chk)
	var row := HBoxContainer.new(); ib.add_child(row)
	row.add_child(_btn("Open", _open_current, "Open to edit (or play / open in its own program)", true))
	row.add_child(_btn("Show in folder", func(): if not cur.is_empty(): OS.shell_open(String(cur.abs).get_base_dir())))
	var ub := _section(v, "Used by", "Scripts, scenes and data that name this file. Greyer lines match only its family name. Double-click opens the file.")
	used_head = _caption("", C_DIM, 13, true); ub.add_child(used_head)
	used_list = ItemList.new(); used_list.custom_minimum_size = Vector2(0, 200); used_list.auto_height = false
	used_list.add_theme_font_override("font", _mono()); used_list.add_theme_font_size_override("font_size", 13)
	used_list.item_activated.connect(func(i):
		var u = used_list.get_item_metadata(i)
		if u is Dictionary: OS.shell_open(ProjectSettings.globalize_path(u.file)))
	ub.add_child(used_list)
	import_box = _section(v, "Import", "Godot's import settings for this file (<file>.import). Press Enter in a field to save it; reimport to apply.")
	# the game data naming it
	var v3 := VBoxContainer.new(); v3.name = "Data"; side.add_child(v3)
	# seats: per item, is it one, how he sits in it, and a nudge for where (arrow keys nudge when ticked)
	var sb := _section(v3, "Seat", "Is this item a seat the driver can sit in; upright (box, crate, stool) or reclined (bucket seat); and an offset in metres for where his hips go. Shown on the preview. Save with Save changed JSON files.")
	seat_chk = CheckBox.new(); seat_chk.text = "Is a seat"; sb.add_child(seat_chk)
	seat_chk.toggled.connect(func(on): _seat_set("seat", on))
	seat_pose = OptionButton.new(); seat_pose.add_item("Upright (box, crate, stool)"); seat_pose.add_item("Reclined (bucket seat)"); sb.add_child(seat_pose)
	seat_pose.item_selected.connect(func(i): _seat_set("seat_pose", "upright" if i == 0 else "recline"))
	var oh := HBoxContainer.new(); sb.add_child(oh)
	var ol := Label.new(); ol.text = "Offset m"; oh.add_child(ol)
	for axis in 2:
		var spn := SpinBox.new(); spn.min_value = -3.0; spn.max_value = 3.0; spn.step = 0.01; spn.custom_minimum_size.x = 90
		spn.prefix = "x" if axis == 0 else "y"
		spn.value_changed.connect(func(_v): _seat_offset_changed())
		oh.add_child(spn); seat_off.append(spn)
	seat_layer = OptionButton.new(); seat_layer.add_item("Driver in front of the seat"); seat_layer.add_item("Driver behind the seat (its sides wrap round him)"); sb.add_child(seat_layer)
	seat_layer.item_selected.connect(func(i): _seat_set("seat_layer", "front" if i == 0 else "behind"))
	seat_nudge = CheckButton.new(); seat_nudge.text = "Arrow keys nudge the seat offset (Shift: x5)"; sb.add_child(seat_nudge)
	_build_weapon_box(v3)
	var mb := _section(v3, "Game data", "Every JSON entry that names this asset: size, art rect, pivots, axles, stats ... Double-click a value to edit.")
	mb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	meta_tree = Tree.new(); meta_tree.columns = 2; meta_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL; meta_tree.hide_root = true
	meta_tree.set_column_expand(0, false); meta_tree.set_column_custom_minimum_width(0, 130)
	meta_tree.item_edited.connect(_on_meta_edited); mb.add_child(meta_tree)
	mb.add_child(_btn("Save changed JSON files", _save_meta, "", true))
	return side

func _mono() -> Font:
	var f := SystemFont.new(); f.font_names = PackedStringArray(["Consolas", "Cascadia Mono", "Courier New", "monospace"])
	return f

func _build_status() -> PanelContainer:
	var pc := PanelContainer.new()
	var s := StyleBoxFlat.new(); s.bg_color = C_APP; s.border_color = C_BORDER; s.border_width_top = 1
	s.content_margin_left = 10; s.content_margin_right = 10; s.content_margin_top = 3; s.content_margin_bottom = 3
	pc.add_theme_stylebox_override("panel", s)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 16); pc.add_child(h)
	status = Label.new(); status.size_flags_horizontal = Control.SIZE_EXPAND_FILL; status.clip_text = true; status.text = "Scanning..."
	h.add_child(status)
	var lab := func(w: int) -> Label:
		var l := Label.new(); l.custom_minimum_size.x = w; l.add_theme_color_override("font_color", C_DIM); l.add_theme_font_size_override("font_size", 13); l.clip_text = true
		h.add_child(l); return l
	st_tool = lab.call(100)
	st_xy = lab.call(110)
	st_col = ColorRect.new(); st_col.color = Color(0, 0, 0, 0); st_col.custom_minimum_size = Vector2(14, 14); st_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER; h.add_child(st_col)
	st_hex = lab.call(80)
	st_size = lab.call(150)
	st_zoom = lab.call(70)
	st_dirty = lab.call(80); st_dirty.add_theme_color_override("font_color", C_ACCENT)
	return pc

# ---------------- modes, docks, scale ----------------
func _set_mode(m: int) -> void:
	_side_tab[mode] = _side.get_tab_title(_side.current_tab) if _side.get_tab_count() > 0 else ""
	mode = m
	tabs.current_tab = m
	left_browse.visible = m == 0
	tool_strip.visible = m == 1
	options_panel.visible = m == 1
	_side.visible = m < 2
	for c in [st_tool, st_xy, st_col, st_hex, st_zoom]: if c != null: c.visible = m == 1
	for i in _mode_btns.size(): _mode_btns[i].set_pressed_no_signal(i == m)
	_update_side_tabs()
	_show_side(_side_tab.get(m, "Asset" if m == 0 else "Layers"))
	# the preview dock goes with the mode: the picked asset while browsing, the open document (live) while editing
	var host: VSplitContainer = browse_split if m == 0 else edit_split
	if preview_dock.get_parent() != host:
		preview_dock.get_parent().remove_child(preview_dock); host.add_child(preview_dock)
	if m == 0:
		if not cur.is_empty() and preview_dock.visible: preview.show_asset(cur, idx.refs(cur)); _sync_preview_bar()
	elif m == 1:
		_preview_doc()
		canvas.grab_focus()

## which side tabs exist in this mode: Browse: Asset, Data; Edit: Layers, Backdrop (on a stage), Asset, Data
func _update_side_tabs() -> void:
	for i in _side.get_tab_count():
		var t := _side.get_tab_title(i)
		var hide := (t == "Layers" and mode == 0) or (t == "Backdrop" and (mode == 0 or not canvas.in_stage()))
		_side.set_tab_hidden(i, hide)

func _show_side(title: String) -> void:
	for i in _side.get_tab_count():
		if _side.get_tab_title(i) == title and not _side.is_tab_hidden(i):
			_side.current_tab = i; return

func _toggle_docks() -> void:
	if mode >= 2: return
	var on := not _side.visible
	_side.visible = on
	if mode == 0: left_browse.visible = on
	else: tool_strip.visible = on

func _toggle_preview() -> void:
	show_preview(not preview_dock.visible)

func show_preview(on: bool) -> void:
	preview_dock.visible = on
	cfg.set_value("ui", "preview", on); cfg.save(CFG_PATH)
	if on: _set_mode(mode)

func _apply_ui_scale(s: float) -> void:
	get_window().content_scale_factor = s
	cfg.set_value("ui", "scale", s); cfg.save(CFG_PATH)

# ---------------- layers and history (one tab, history under the layers) ----------------
func _build_layers(side: TabContainer) -> void:
	var vs := VSplitContainer.new(); vs.name = "Layers"; side.add_child(vs)
	var v := VBoxContainer.new(); v.size_flags_vertical = Control.SIZE_EXPAND_FILL; vs.add_child(v)
	var top := HBoxContainer.new(); v.add_child(top)
	layer_blend = OptionButton.new(); layer_blend.focus_mode = Control.FOCUS_NONE; layer_blend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layer_blend.tooltip_text = "Blend mode of the highlighted layer"
	for m in StudioDoc.BLENDS: layer_blend.add_item(m)
	layer_blend.item_selected.connect(func(i): if doc != null and not _layer_syncing: doc.set_layer_prop(doc.active, "blend", StudioDoc.BLENDS[i]))
	top.add_child(layer_blend)
	layer_opacity = SpinBox.new(); layer_opacity.min_value = 0; layer_opacity.max_value = 100; layer_opacity.suffix = "%"; layer_opacity.custom_minimum_size.x = 90
	layer_opacity.tooltip_text = "Opacity of the highlighted layer"
	layer_opacity.value_changed.connect(func(val): if doc != null and not _layer_syncing: doc.set_layer_prop(doc.active, "opacity", val / 100.0))
	top.add_child(layer_opacity)
	layer_tree = Tree.new(); layer_tree.allow_search = false; layer_tree.focus_mode = Control.FOCUS_CLICK; layer_tree.columns = 2; layer_tree.hide_root = true; layer_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layer_tree.set_column_expand(0, false); layer_tree.set_column_custom_minimum_width(0, 30)
	layer_tree.tooltip_text = "Top layer first. Click a layer to paint on it, tick to show or hide it, double-click a name to rename it. Right-click for more."
	layer_tree.item_selected.connect(func():
		if doc == null or _layer_syncing: return
		doc.set_active(int(layer_tree.get_selected().get_metadata(1)))
		_build_opts()
		if mode == 1: canvas.grab_focus.call_deferred())
	layer_tree.item_edited.connect(func():
		if doc == null or _layer_syncing: return
		var it := layer_tree.get_edited(); var i := int(it.get_metadata(1))
		if layer_tree.get_edited_column() == 0: doc.set_layer_prop(i, "visible", it.is_checked(0))
		else: doc.set_layer_prop(i, "name", it.get_text(1)))
	layer_tree.item_mouse_selected.connect(func(_p, b): if b == MOUSE_BUTTON_RIGHT: _layer_menu())
	layer_tree.empty_clicked.connect(func(_p, b): if b == MOUSE_BUTTON_RIGHT: _layer_menu())
	v.add_child(layer_tree)
	var foot := HBoxContainer.new(); v.add_child(foot)
	for b in [["+", func(): doc.add_layer(), "New layer"], ["Dup", func(): doc.duplicate_layer(), "Duplicate layer"], ["▲", func(): doc.move_layer(1), "Move up"],
			["▼", func(): doc.move_layer(-1), "Move down"], ["Mask", func(): doc.mask_from_selection(), "Add a mask that shows the selection (hides the rest without erasing)"]]:
		foot.add_child(_btn(b[0], func(): _doc_do(b[1]), b[2]))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; foot.add_child(sp)
	foot.add_child(_btn("More", _layer_menu, "Merge, flatten, layer from selection, mask operations"))
	foot.add_child(_btn("Delete", func(): _doc_do(func(): doc.delete_layer()), "Delete layer", false, true))
	# history under the layers
	var hv := VBoxContainer.new(); hv.custom_minimum_size.y = 160; hv.size_flags_vertical = Control.SIZE_EXPAND_FILL; vs.add_child(hv)
	var hh := Label.new(); hh.text = "HISTORY"; hh.add_theme_color_override("font_color", C_ACCENT); hh.add_theme_font_size_override("font_size", 13)
	hh.tooltip_text = "Every step, oldest first. Click a step to go back or forward to it; grey steps are undone and go at the next edit."
	hh.mouse_filter = Control.MOUSE_FILTER_STOP; hv.add_child(hh)
	hist_list = ItemList.new(); hist_list.allow_search = false; hist_list.focus_mode = Control.FOCUS_NONE; hist_list.size_flags_vertical = Control.SIZE_EXPAND_FILL; hist_list.add_theme_font_size_override("font_size", 14)
	hist_list.item_selected.connect(func(i):
		if _hist_syncing or doc == null: return
		doc.history_jump(i); _sync_xf())
	hv.add_child(hist_list)

func _layer_menu() -> void:
	if doc == null: return
	var pm := PopupMenu.new()
	var items := [["Merge down", func(): doc.merge_down()], ["Flatten", func(): doc.flatten()], ["New layer from selection", func(): doc.layer_from_selection()], null,
		["Mask: show selection", func(): doc.mask_from_selection()], ["Mask: hide selection", func(): doc.mask_hide_selection()], ["Invert mask", func(): doc.mask_invert()],
		["Mask to selection", func(): doc.mask_to_selection()], ["Apply mask", func(): doc.mask_apply()], ["Delete mask", func(): doc.mask_delete()]]
	for i in items.size():
		if items[i] == null: pm.add_separator()
		else: pm.add_item(items[i][0], i)
	pm.id_pressed.connect(func(id): _doc_do(items[id][1]); pm.queue_free())
	pm.popup_hide.connect(pm.queue_free)
	add_child(pm); pm.popup(Rect2i(get_viewport().get_mouse_position() as Vector2i, Vector2i.ZERO))

func _refresh_layers() -> void:
	if layer_tree == null or _layer_syncing: return
	_layer_syncing = true
	layer_tree.clear()
	if doc != null:
		var root := layer_tree.create_item()
		for i in range(doc.layers.size() - 1, -1, -1):
			var L: Dictionary = doc.layers[i]
			var it := layer_tree.create_item(root)
			if it == null: break
			it.set_cell_mode(0, TreeItem.CELL_MODE_CHECK); it.set_checked(0, L.visible); it.set_editable(0, true)
			var extra := ""
			if L.opacity < 0.999: extra += "  %d%%" % int(L.opacity * 100)
			if L.blend != "normal": extra += "  " + String(L.blend)
			if L.lmask != null: extra += "  ◐ mask"
			it.set_text(1, String(L.name) + extra)
			it.set_editable(1, true); it.set_metadata(1, i)
			if i == doc.active:
				it.select(1)
		layer_opacity.set_value_no_signal(doc.layers[doc.active].opacity * 100.0)
		layer_blend.select(StudioDoc.BLENDS.find(doc.layers[doc.active].blend))
	_layer_syncing = false

func _refresh_history() -> void:
	if hist_list == null: return
	_hist_syncing = true
	hist_list.clear()
	if doc != null:
		var hs := doc.history()
		var cur_i := doc.history_pos()
		for i in hs.size():
			var k := hist_list.add_item("%d   %s" % [i, hs[i][0]])
			if not hs[i][1]:
				hist_list.set_item_custom_fg_color(k, C_FAINT)
		hist_list.select(cur_i); hist_list.ensure_current_is_visible()
	_hist_syncing = false
	_update_title()

## hook a document up to the canvas and the panels
func _attach(d: StudioDoc, set_canvas := true) -> void:
	doc = d
	if not doc.float_changed.is_connected(_on_doc_float):
		doc.float_changed.connect(_on_doc_float)
		doc.layers_changed.connect(func(): _refresh_layers.call_deferred())
		doc.history_changed.connect(_refresh_history)
		doc.changed.connect(func(): _live_dirty = true; _live_at = Time.get_ticks_msec())
	if set_canvas:
		canvas.set_doc(doc)
	_refresh_layers(); _refresh_history(); _build_opts(); _update_title()
	_preview_doc()

func _on_doc_float() -> void:
	_sync_xf()
	if (doc != null and doc.flt != null) != _float_shown:
		_build_opts()

func _update_title() -> void:
	var n := "(no image)"
	var dirty := _any_unsaved()
	if doc != null:
		n = doc.path.get_file() if doc.path != "" else "untitled"
		if canvas.in_stage(): n = "%s  (%s backdrop)" % [n, bd_theme]
	if doc_title != null: doc_title.text = n + ("  •" if dirty else "")
	get_window().title = "RustRig Asset Studio — %s%s" % [n, " *" if dirty else ""]
	if st_dirty != null: st_dirty.text = "● unsaved" if dirty else ""

# ---------------- backdrop stage ----------------
func _clear_dirty() -> void:
	if canvas.in_stage():
		for e in canvas.stage: e.doc.dirty = false
	if doc != null: doc.dirty = false
	_place_dirty = false
	idx.json_dirty.clear()

## a backdrop theme on one canvas: every layer it has (far, mid, near), each where the game draws it, editing `layer`
func _open_backdrop(theme_name: String, layer: String) -> void:
	if _any_unsaved():
		_ask_save(func(): _open_backdrop(theme_name, layer)); return
	var dir := ProjectSettings.globalize_path("res://art/backdrop")
	var entries: Array = []
	var act := 0
	for ln in SkyView.LAYERS:
		var p := dir.path_join("%s_%s.png" % [theme_name, ln])
		if not FileAccess.file_exists(p): continue
		var d := StudioDoc.open(p)
		if d == null: continue
		if ln == layer: act = entries.size()
		entries.append({"name": ln, "doc": d, "visible": true, "place": SkyView.place(theme_name, ln, Vector2(d.w(), d.h())).duplicate()})
	if entries.is_empty():
		_msg("No layers found for %s" % theme_name); return
	bd_theme = theme_name
	_place_dirty = false
	canvas.set_stage(entries, act)
	for e in entries:
		e.doc.changed.connect(func(): _live_dirty = true; _live_at = Time.get_ticks_msec())
	_attach(entries[act].doc, false)
	_set_mode(1)
	_set_tool("place")
	_update_side_tabs(); _show_side("Backdrop")
	_refresh_backdrop()
	await get_tree().process_frame
	canvas.fit()
	_msg("Backdrop %s: %d layers on the game screen, editing %s" % [theme_name, entries.size(), layer])

func _build_backdrop(side: TabContainer) -> void:
	var sc := ScrollContainer.new(); sc.name = "Backdrop"; sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; side.add_child(sc)
	var v := VBoxContainer.new(); v.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sc.add_child(v)
	bd_box = VBoxContainer.new(); v.add_child(bd_box)

func _refresh_backdrop() -> void:
	if bd_box == null: return
	for c in bd_box.get_children(): c.queue_free()
	_bd_fields = {}
	_update_side_tabs()
	if not canvas.in_stage(): return
	var hdr := _section(bd_box, "Backdrop: %s" % bd_theme, "The whole theme on the game's screen. Tick to show a layer, click its name to edit it (Page Up / Page Down step nearer / further). The Place tool (P) moves the edited layer. Save layout and the game draws the layers where they sit here.")
	var grp := ButtonGroup.new()
	for i in range(canvas.stage.size() - 1, -1, -1):          # nearest first, like the Layers list
		var e: Dictionary = canvas.stage[i]
		var h := HBoxContainer.new(); hdr.add_child(h)
		h.add_child(_check("", e.visible, func(on): e.visible = on; canvas.queue_redraw(), "Show / hide this layer"))
		var ed := Button.new(); ed.toggle_mode = true; ed.button_group = grp; ed.focus_mode = Control.FOCUS_NONE; ed.alignment = HORIZONTAL_ALIGNMENT_LEFT
		ed.text = "%s%s" % [String(e.name).capitalize(), "  •" if e.doc.dirty else ""]
		ed.tooltip_text = "Edit the %s layer (%d × %d px)" % [e.name, e.doc.w(), e.doc.h()]
		ed.button_pressed = i == canvas.stage_active; ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ed.pressed.connect(func(): _bd_edit(i)); h.add_child(ed)
		var slot := OptionButton.new(); slot.focus_mode = Control.FOCUS_NONE; slot.fit_to_longest_item = true
		slot.tooltip_text = "Which slot this picture is in: far is drawn first (behind, hazier, slowest), near last (in front). Picking a slot taken by another picture swaps the two."
		for ln in SkyView.LAYERS: slot.add_item(String(ln).capitalize())
		slot.select(SkyView.LAYERS.find(e.name))
		slot.item_selected.connect(func(k): _bd_set_slot(e, SkyView.LAYERS[k]))
		h.add_child(slot)
	var e2: Dictionary = canvas.stage[canvas.stage_active]
	var pl := _section(bd_box, "%s placement" % e2.name, "Shares of the game screen: bottom edge, height, and how far the tiling slides across.")
	var g := GridContainer.new(); g.columns = 2; pl.add_child(g)
	for f in [["foot", "Bottom %", 0.0, 150.0], ["height", "Height %", 1.0, 200.0], ["x", "Slide %", -100.0, 100.0]]:
		var lb := _caption(f[1], C_DIM, 14); lb.custom_minimum_size.x = 90; g.add_child(lb)
		var sb := SpinBox.new(); sb.min_value = f[2]; sb.max_value = f[3]; sb.step = 0.1; sb.value = float(e2.place.get(f[0], 0.0)) * 100.0
		sb.custom_minimum_size.x = 110
		sb.value_changed.connect(func(val): e2.place[f[0]] = val / 100.0; _place_dirty = true; _update_title(); canvas.queue_redraw())
		g.add_child(sb); _bd_fields[f[0]] = sb
	pl.add_child(_check("Fill below", e2.place.get("fill_below", false), func(on): e2.place["fill_below"] = on; _place_dirty = true; _update_title(); canvas.queue_redraw(),
		"Carry the layer's bottom colour on down to the screen's edge"))
	var row := HBoxContainer.new(); pl.add_child(row)
	row.add_child(_btn("Reset", _bd_reset, "Put this layer back where the game had it"))
	row.add_child(_btn("Save layout", _bd_save_layout, "Write every layer's placement to art/backdrop/layout.json: the game draws them there", true))
	pl.add_child(_btn("Save changed layer images", _bd_save_all, "Save every edited layer's pixels (Ctrl+S on a stage saves these and the layout)"))

var auto_reimport := true          # tests turn it off
## move a backdrop picture to another slot (far / mid / near): its files are renamed, a picture already in that slot
## takes the old one, each keeps its placement (layout.json is updated to match), and Godot reimports them
func _bd_set_slot(e: Dictionary, to: String) -> void:
	var from := String(e.name)
	if from == to or not canvas.in_stage(): return
	if _any_dirty():
		_ask_save(func(): _bd_set_slot(e, to)); _refresh_backdrop.call_deferred(); return
	if doc != null: doc.anchor()
	var other: Dictionary = {}
	for x in canvas.stage:
		if x.name == to: other = x
	var dir := ProjectSettings.globalize_path("res://art/backdrop")
	var tmp := "%s__slot_tmp" % bd_theme
	_slot_files(dir, "%s_%s" % [bd_theme, from], tmp)
	if not other.is_empty(): _slot_files(dir, "%s_%s" % [bd_theme, to], "%s_%s" % [bd_theme, from])
	_slot_files(dir, tmp, "%s_%s" % [bd_theme, to])
	e.name = to; e.doc.path = dir.path_join("%s_%s.png" % [bd_theme, to])
	if not other.is_empty():
		other.name = from; other.doc.path = dir.path_join("%s_%s.png" % [bd_theme, from])
	# the saved layout follows the pictures
	var lay: Dictionary = SkyView.layout().duplicate(true)
	if lay.has(bd_theme):
		var th: Dictionary = lay[bd_theme]
		var a = th.get(from); var b = th.get(to)
		th.erase(from); th.erase(to)
		if a != null: th[to] = a
		if b != null: th[from] = b
		StudioIndex.write_json(ProjectSettings.globalize_path(SkyView.LAYOUT_PATH), lay)
		SkyView.reload_layout()
	# back to far, mid, near order, still editing the same picture
	var edited: Dictionary = canvas.stage[canvas.stage_active]
	var ents: Array = canvas.stage.duplicate()
	ents.sort_custom(func(p, q): return SkyView.LAYERS.find(p.name) < SkyView.LAYERS.find(q.name))
	canvas.set_stage(ents, ents.find(edited))
	_attach(edited.doc, false)
	_refresh_backdrop(); _update_title()
	_rescan()
	if auto_reimport: _reimport()
	_msg("%s_%s is now the %s layer%s; each keeps its placement" % [bd_theme, from, to, (" (the old %s is now %s)" % [to, from]) if not other.is_empty() else ""])

## rename a backdrop picture and everything kept beside it (layered copy, backup); its import file goes (Godot remakes it)
static func _slot_files(dir: String, stem: String, to_stem: String) -> void:
	for suf in [".png", ".bak.png", ".layers", ".layers.bak"]:
		var a := dir.path_join(stem + suf); var b := dir.path_join(to_stem + suf)
		if FileAccess.file_exists(a) or DirAccess.dir_exists_absolute(a):
			DirAccess.rename_absolute(a, b)
	if FileAccess.file_exists(dir.path_join(stem + ".png.import")):
		DirAccess.remove_absolute(dir.path_join(stem + ".png.import"))

func _bd_edit(i: int) -> void:
	if not canvas.in_stage(): return
	if doc != null: doc.anchor()
	canvas.set_stage_active(i)
	_attach(canvas.stage[i].doc, false)
	_refresh_backdrop()
	_msg("Editing %s_%s" % [bd_theme, canvas.stage[i].name])

## the placement fields follow a drag with the Place tool
func _bd_sync() -> void:
	if not canvas.in_stage() or _bd_fields.is_empty(): return
	var pl: Dictionary = canvas.stage[canvas.stage_active].place
	for k in _bd_fields:
		_bd_fields[k].set_value_no_signal(float(pl.get(k, 0.0)) * 100.0)

func _bd_reset() -> void:
	if not canvas.in_stage(): return
	var e: Dictionary = canvas.stage[canvas.stage_active]
	e.place = SkyView.default_place(bd_theme, e.name, Vector2(e.doc.w(), e.doc.h())).duplicate()
	_place_dirty = true
	_refresh_backdrop(); _update_title(); canvas.queue_redraw()

## every layer's placement written to res://art/backdrop/layout.json (safely; a .bak kept), which the game reads
func _bd_save_layout() -> void:
	if not canvas.in_stage(): return
	var lay: Dictionary = SkyView.layout().duplicate(true)
	var th := {}
	for e in canvas.stage:
		th[e.name] = {"foot": snappedf(float(e.place.foot), 0.0001), "height": snappedf(float(e.place.height), 0.0001),
			"x": snappedf(float(e.place.get("x", 0.0)), 0.0001), "fill_below": bool(e.place.get("fill_below", false))}
	lay[bd_theme] = th
	var err := StudioIndex.write_json(ProjectSettings.globalize_path(SkyView.LAYOUT_PATH), lay)
	if err != OK:
		_msg("Could not write layout.json: %s" % error_string(err)); return
	SkyView.reload_layout()
	_place_dirty = false; _update_title()
	_msg("Saved the %s layout: the game draws the layers where they sit here" % bd_theme)

func _bd_save_all() -> void:
	if not canvas.in_stage(): return
	var n := 0
	for e in canvas.stage:
		if e.doc.dirty and e.doc.save() == OK: n += 1
	_refresh_backdrop(); _update_title()
	_msg("Saved %d changed layer image(s); originals kept as .bak.png" % n)

# ---------------- tool options bar ----------------
func _set_tool(t: String) -> void:
	canvas.tool = t
	for k in _tool_btns: _tool_btns[k].set_pressed_no_signal(k == t)
	_build_opts()
	if st_tool != null: st_tool.text = String(_tool_btns[t].text) if _tool_btns.has(t) else t
	canvas.queue_redraw()

func _opt_spin(label: String, val: float, lo: float, hi: float, step: float, cb: Callable, w := 74, suffix := "") -> SpinBox:
	var h := HBoxContainer.new(); opts.add_child(h)
	if label != "": h.add_child(_caption(label, C_DIM, 14))
	var s := SpinBox.new(); s.min_value = lo; s.max_value = hi; s.step = step; s.value = val; s.custom_minimum_size.x = w; s.suffix = suffix
	s.value_changed.connect(cb); h.add_child(s)
	# Enter in the field hands the keys back to the canvas
	s.get_line_edit().text_submitted.connect(func(_t): s.get_line_edit().release_focus(); canvas.grab_focus())
	return s

## the options bar: the tool's name, its settings, the palette for painting tools, and while something floats, its
## position / scale / angle / skew with Apply and Cancel
func _build_opts() -> void:
	if opts == null: return
	for c in opts.get_children(): c.queue_free()
	var t := canvas.tool
	var name_l := Label.new(); name_l.text = String(_tool_btns[t].text) if _tool_btns.has(t) else t
	name_l.add_theme_color_override("font_color", C_ACCENT); name_l.tooltip_text = TOOL_TIPS.get(t, ""); name_l.mouse_filter = Control.MOUSE_FILTER_STOP
	opts.add_child(name_l)
	if t in ["wand", "colorsel", "bucket"]:
		_opt_spin("Tolerance", canvas.tol * 100.0, 0, 100, 1, func(v): canvas.tol = v / 100.0, 80, "%")
	if t == "wand":
		opts.add_child(_check("Contiguous", canvas.contiguous, func(on): canvas.contiguous = on))
	if t in ["brush", "eraser", "clone", "smudge", "tone"]:
		_opt_spin("Size", canvas.brush_r, 0.5, 300, 0.5, func(v): canvas.brush_r = v; canvas.queue_redraw(), 80, "px")
		_opt_spin("Hardness", canvas.hardness * 100.0, 0, 100, 1, func(v): canvas.hardness = v / 100.0, 80, "%")
	if t in ["brush", "eraser", "clone"]:
		_opt_spin("Opacity", canvas.col.a * 100.0, 1, 100, 1, func(v): canvas.col.a = v / 100.0, 80, "%")
	if t in ["smudge", "tone"]:
		_opt_spin("Strength", canvas.strength * 100.0, 1, 100, 1, func(v): canvas.strength = v / 100.0, 80, "%")
	if t == "tone":
		opts.add_child(_check("Burn", canvas.burn, func(on): canvas.burn = on, "Darken instead of lighten"))
	if t in ["brush", "eraser"] and doc != null and doc.layers[doc.active].get("lmask") == null:
		opts.add_child(_btn("Add mask", _add_mask,
			"Give this layer a mask, to hide parts of it without erasing"))
	elif t in ["brush", "eraser"] and doc != null:
		opts.add_child(_check("Paint on mask", doc.edit_mask, func(on): doc.edit_mask = on, "Paint the layer's mask: the brush reveals, the eraser hides"))
	if t == "gradient":
		opts.add_child(_check("Radial", canvas.radial, func(on): canvas.radial = on))
		opts.add_child(_btn("Fade out", func(): canvas.col2 = Color(canvas.col, 0.0); bg_btn.color = canvas.col2, "Background = foreground, transparent"))
	if t == "shape":
		var kp := OptionButton.new(); kp.focus_mode = Control.FOCUS_NONE
		for k in ["line", "rect", "ellipse"]: kp.add_item(k)
		kp.select(["line", "rect", "ellipse"].find(canvas.shape_kind)); kp.item_selected.connect(func(i): canvas.shape_kind = ["line", "rect", "ellipse"][i]); opts.add_child(kp)
		opts.add_child(_check("Filled", canvas.shape_fill, func(on): canvas.shape_fill = on))
		_opt_spin("Width", canvas.shape_width, 0.5, 100, 0.5, func(v): canvas.shape_width = v, 80, "px")
	if t in ["transform", "move"]:
		opts.add_child(_check("Keep aspect", canvas.keep_aspect, func(on): canvas.keep_aspect = on, "Scale both ways together (or hold Shift)"))
	if t in ["brush", "eraser", "bucket", "shape", "gradient"]:
		var sg := HBoxContainer.new(); sg.add_theme_constant_override("separation", 2); opts.add_child(sg)
		for c in PALETTE + recent_colors:
			var b := ColorRect.new(); b.color = c; b.custom_minimum_size = Vector2(18, 22); b.mouse_filter = Control.MOUSE_FILTER_STOP
			b.tooltip_text = "#%s  (click: foreground, Alt+click: background)" % c.to_html(false)
			b.gui_input.connect(func(e):
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
					if e.alt_pressed:
						canvas.col2 = Color(c, 1.0); bg_btn.color = canvas.col2
					else:
						canvas.col = Color(c, canvas.col.a); fg_btn.color = Color(c, 1.0))
			sg.add_child(b)
	_float_shown = doc != null and doc.flt != null
	if _float_shown:
		opts.add_child(VSeparator.new())
		opts.add_child(_caption("Floating", C_ACCENT, 14))
		_xf_fields = {}
		for f in [["x", "X", -10000, 10000, 1.0, ""], ["y", "Y", -10000, 10000, 1.0, ""], ["sx", "W", -1000, 1000, 0.5, "%"], ["sy", "H", -1000, 1000, 0.5, "%"],
				["rot", "Angle", -360, 360, 0.5, "°"], ["kx", "Skew X", -80, 80, 0.5, "°"], ["ky", "Skew Y", -80, 80, 0.5, "°"]]:
			_xf_fields[f[0]] = _opt_spin(f[1], 0.0, f[2], f[3], f[4], func(val): _float_field(f[0], val), 76, f[5])
		opts.add_child(_btn("Flip H", func(): _float_set({"fx": true})))
		opts.add_child(_btn("Flip V", func(): _float_set({"fy": true})))
		opts.add_child(_btn("Apply", func(): _doc_do(func(): doc.anchor()), "Merge it down (Enter)", true))
		opts.add_child(_btn("Cancel", func(): _doc_do(func(): doc.cancel_float()), "Put it back as it was (Esc)", false, true))
		_sync_xf()

## a mask for the active layer: the selection shows (or, with nothing selected, everything shows)
func _add_mask() -> void:
	if doc == null: return
	if doc.has_sel:
		doc.mask_from_selection()
	else:
		doc.select_all(); doc.mask_from_selection(); doc.select_none()
	_build_opts()

# ---------------- browsing ----------------
func _rescan() -> void:
	idx.scan()
	tree.clear()
	_tree_items = {}
	var root := tree.create_item()
	var items := {}
	var src := idx.source_dir()
	for d in idx.dirs():
		var parent := root
		var acc := ""
		var shown := String(d).replace(src, "Art sources") if String(d).begins_with(src) else String(d).replace("res://", "Project/")
		var parts := shown.split("/", false)
		for i in parts.size():
			acc = parts[i] if i == 0 else acc + "/" + parts[i]
			if not items.has(acc):
				var it := tree.create_item(parent); it.set_text(0, parts[i])
				var meta := acc.replace("Art sources", src) if acc.begins_with("Art sources") else acc.replace("Project/", "res://").replace("Project", "res://")
				it.set_metadata(0, meta)
				it.collapsed = i > 1
				items[acc] = it
				_tree_items[meta] = it
			parent = items[acc]
	if _tree_items.has(cur_dir):
		var it: TreeItem = _tree_items[cur_dir]
		var p := it.get_parent()
		while p != null: p.collapsed = false; p = p.get_parent()
		it.select(0); tree.scroll_to_item(it)
	_fill_grid()
	_msg("%d assets, %d JSON files indexed" % [idx.files.size(), idx.json.size()])

const KINDS := ["all", "image", "data", "audio", "model", "code", "other"]
func _visible_files() -> Array:
	var q := search.text.strip_edges().to_lower()
	var k: String = KINDS[kind_pick.selected]
	var out: Array = []
	for f in idx.files:
		if k != "all" and f.kind != k: continue
		if q != "":
			if not String(f.path).to_lower().contains(q): continue
		elif not String(f.dir).begins_with(cur_dir): continue
		out.append(f)
	return out

func _fill_grid() -> void:
	grid.clear()
	_thumb_queue.clear()
	var fs := _visible_files()
	for f in fs:
		var i := grid.add_item(String(f.name).get_basename().replace("_", "_\u200b"))
		grid.set_item_metadata(i, f)
		grid.set_item_tooltip(i, "%s\n%s" % [f.name, f.path])
		if f.kind == "image":
			_thumb_queue.append(i)
		if not cur.is_empty() and f.abs == cur.abs:
			grid.select(i, false); grid.ensure_current_is_visible()
	if search.text != "" and tree.get_selected() != null: tree.deselect_all()
	if not cur.is_empty() and not fs.any(func(f): return f.abs == cur.abs):
		cur = {}; info.text = "[color=#a3a6ad]Pick an asset[/color]"; _show_usages(); _show_meta()
		for c in import_box.get_children(): c.queue_free()
	_msg("%s: %d files" % [cur_dir if search.text == "" else "search", fs.size()])

func _process(_d: float) -> void:
	# thumbnails, a few a frame
	var n := 0
	while not _thumb_queue.is_empty() and n < 6:
		var i: int = _thumb_queue.pop_front()
		if i >= grid.item_count: continue
		var f: Dictionary = grid.get_item_metadata(i)
		var im := Image.load_from_file(f.abs)
		if im != null and not im.is_empty():
			var s := float(_thumb) / maxf(im.get_width(), im.get_height())
			if s < 1.0: im.resize(maxi(1, int(im.get_width() * s)), maxi(1, int(im.get_height() * s)), Image.INTERPOLATE_BILINEAR)
			grid.set_item_icon(i, ImageTexture.create_from_image(im))
		n += 1
	# the live preview follows the canvas a moment after an edit
	if _live_dirty and Time.get_ticks_msec() - _live_at > 200 and preview_dock != null and preview_dock.visible:
		_live_dirty = false
		_preview_live()
	# a passing message gives way to the tool's hint
	if _msg_until > 0 and Time.get_ticks_msec() > _msg_until:
		_msg_until = 0
		status.text = ""
		if mode == 1 and doc != null:
			status.text = "%s   ·   %s" % [String(doc.layers[doc.active].name), TOOL_TIPS.get(canvas.tool, "")]
	if st_zoom != null and doc != null:
		var zt := "%d%%" % int(round(canvas.px_scale() * 100))
		if st_zoom.text != zt: st_zoom.text = zt

func _on_grid_selected(i: int) -> void:
	cur = grid.get_item_metadata(i)
	_show_asset()

func _show_asset() -> void:
	var f := cur
	var t := "[font_size=18][b]%s[/b][/font_size]\n[color=#a3a6ad]%s[/color]" % [f.name, f.path]
	var fa := FileAccess.open(f.abs, FileAccess.READ)
	var bits: Array = [String(f.kind)]
	if fa:
		bits.append("%.1f KB" % (fa.get_length() / 1024.0))
	if f.kind == "image":
		var im := Image.load_from_file(f.abs)
		if im:
			bits.append("%d × %d px" % [im.get_width(), im.get_height()])
			var ur := im.get_used_rect()
			if ur.size != im.get_size(): bits.append("drawn area %d × %d" % [ur.size.x, ur.size.y])
	t += "\n" + "  ·  ".join(bits)
	if fa: t += "\n[color=#6f737b]modified %s[/color]" % Time.get_datetime_string_from_unix_time(FileAccess.get_modified_time(f.abs)).replace("T", " ")
	info.text = t
	sign_chk.visible = _signable(f)
	if sign_chk.visible: sign_chk.set_pressed_no_signal(Signoff.signed(String(f.path)))
	_show_import()
	_show_meta()
	_show_usages()
	if preview != null and mode == 0 and preview_dock.visible: preview.show_asset(cur, idx.refs(cur)); _sync_preview_bar()

func _show_usages() -> void:
	if used_list == null: return
	used_list.clear()
	if cur.is_empty(): return
	var us := idx.usages(cur)
	var direct := us.filter(func(u): return u.how in ["exact", "name"])
	var maybe := us.filter(func(u): return not u.how in ["exact", "name"])
	if us.is_empty():
		used_head.text = "Nothing names this file: it may be built by name in code, or unused."
	else:
		used_head.text = "%d line(s) name it%s" % [direct.size(), ("; %s%d may build its name (grey)" % ["" if us.size() < 200 else "200+ in all, ", maybe.size()]) if not maybe.is_empty() else ""]
	for u in direct + maybe:
		var i := used_list.add_item("%s:%d  %s" % [String(u.file).trim_prefix("res://"), u.line, u.text])
		used_list.set_item_tooltip(i, "%s:%d\n%s\n(matched by %s)" % [u.file, u.line, u.text, u.how])
		used_list.set_item_metadata(i, u)
		if not u.how in ["exact", "name"]: used_list.set_item_custom_fg_color(i, C_FAINT)

const IMPORT_NAMES := {"compress/mode": "Compression", "mipmaps/generate": "Mipmaps", "process/fix_alpha_border": "Fix alpha border",
	"process/premult_alpha": "Premultiply alpha", "process/size_limit": "Size limit (0 = none)", "detect_3d/compress_to": "If used in 3D"}
const IMPORT_ENUMS := {"compress/mode": ["Lossless", "Lossy", "VRAM compressed", "VRAM uncompressed", "Basis Universal"]}
func _show_import() -> void:
	for c in import_box.get_children(): c.queue_free()
	var icfg := StudioIndex.import_cfg(cur)
	if icfg == null:
		import_box.add_child(_caption("No import settings")); return
	var g := GridContainer.new(); g.columns = 2; import_box.add_child(g)
	var adv_btn := _btn("Advanced settings ▸", func(): pass, "Every import setting Godot keeps for this file")
	var g2 := GridContainer.new(); g2.columns = 2; g2.visible = false
	adv_btn.pressed.connect(func(): g2.visible = not g2.visible; adv_btn.text = "Advanced settings ▾" if g2.visible else "Advanced settings ▸")
	import_box.add_child(adv_btn); import_box.add_child(g2)
	var keys: Array = Array(icfg.get_section_keys("params")) if icfg.has_section("params") else []
	for k in keys:
		var common: bool = IMPORT_NAMES.has(k)
		var gg := g if common else g2
		var l := _caption(IMPORT_NAMES.get(k, k), C_DIM, 13); l.custom_minimum_size.x = 150; l.autowrap_mode = TextServer.AUTOWRAP_OFF; l.clip_text = true; l.tooltip_text = k
		l.mouse_filter = Control.MOUSE_FILTER_STOP; gg.add_child(l)
		var val = icfg.get_value("params", k)
		if IMPORT_ENUMS.has(k):
			var ob := OptionButton.new(); ob.focus_mode = Control.FOCUS_NONE
			for o in IMPORT_ENUMS[k]: ob.add_item(o)
			ob.select(int(val))
			ob.item_selected.connect(func(i): icfg.set_value("params", k, i); icfg.save(String(cur.abs) + ".import"); _msg("Saved %s.import (reimport to apply)" % cur.name))
			gg.add_child(ob)
		elif val is bool:
			gg.add_child(_check("", val, func(on): icfg.set_value("params", k, on); icfg.save(String(cur.abs) + ".import"); _msg("Saved %s.import (reimport to apply)" % cur.name)))
		else:
			var e := LineEdit.new(); e.text = var_to_str(val); e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			e.text_submitted.connect(func(txt):
				var nv = str_to_var(txt)
				if (nv == null and txt.strip_edges() != "null") or typeof(nv) != typeof(val) and not (typeof(nv) in [TYPE_INT, TYPE_FLOAT] and typeof(val) in [TYPE_INT, TYPE_FLOAT]):
					_msg("Not saved: %s should be a %s" % [k, type_string(typeof(val))]); e.text = var_to_str(icfg.get_value("params", k)); return
				icfg.set_value("params", k, nv); icfg.save(String(cur.abs) + ".import"); _msg("Saved %s.import (reimport to apply)" % cur.name))
			gg.add_child(e)

## the Seat box: from the picked asset's library entry (the first JSON entry naming it with a footprint)
func _show_seat() -> void:
	_seat_ref = {}
	if seat_chk == null: return
	if not cur.is_empty() and cur.kind == "image":
		for r in idx.refs(cur):
			if r.node is Dictionary and r.node.has("w") and r.node.has("h"):
				_seat_ref = {"json": r.json, "keys": r.keys}
				break
	var on := not _seat_ref.is_empty()
	for c in [seat_chk, seat_pose, seat_layer, seat_nudge]: (c as BaseButton).disabled = not on
	for c in seat_off: (c as SpinBox).editable = on
	_seat_loading = true
	var st: Dictionary = _seat_stats() if on else {}
	seat_chk.button_pressed = bool(st.get("seat", false))
	seat_pose.select(0 if String(st.get("seat_pose", "recline")) == "upright" else 1)
	seat_layer.select(1 if String(st.get("seat_layer", "front")) == "behind" else 0)
	var off = st.get("seat_offset", [0, 0])
	(seat_off[0] as SpinBox).value = float(off[0]) if off is Array and off.size() == 2 else 0.0
	(seat_off[1] as SpinBox).value = float(off[1]) if off is Array and off.size() == 2 else 0.0
	_seat_loading = false

func _seat_stats() -> Dictionary:
	var node = StudioIndex.get_at(idx.json[_seat_ref.json], _seat_ref.keys)
	if not node.has("stats") or not node.stats is Dictionary:
		idx.set_value(_seat_ref.json, _seat_ref.keys + ["stats"], {})
	return node.stats

func _seat_set(key: String, v) -> void:
	if _seat_loading or _seat_ref.is_empty(): return
	_seat_stats()
	idx.set_value(_seat_ref.json, _seat_ref.keys + ["stats", key], v)
	if key == "seat" and v and not _seat_stats().has("seat_pose"):
		idx.set_value(_seat_ref.json, _seat_ref.keys + ["stats", "seat_pose"], "upright" if seat_pose.selected == 0 else "recline")
	_update_title(); _show_meta()
	_msg("Seat: %s = %s (unsaved: Save changed JSON files)" % [key, str(v)])
	if preview != null and preview_dock.visible: preview.show_asset(cur, idx.refs(cur))

func _seat_offset_changed() -> void:
	if _seat_loading: return
	_seat_set("seat_offset", [snappedf((seat_off[0] as SpinBox).value, 0.001), snappedf((seat_off[1] as SpinBox).value, 0.001)])

func _show_meta() -> void:
	_show_seat()
	_show_weapon()
	meta_tree.clear()
	var root := meta_tree.create_item()
	if cur.is_empty(): return
	if cur.kind == "data" and idx.json.has(cur.path):
		var it := meta_tree.create_item(root); it.set_text(0, cur.name)
		_meta_add(it, idx.json[cur.path], cur.path, [])
		return
	var rs := idx.refs(cur)
	if rs.is_empty():
		var it := meta_tree.create_item(root); it.set_text(0, "No JSON entry names this file")
		it.set_custom_color(0, C_DIM)
	for r in rs:
		var it := meta_tree.create_item(root)
		it.set_text(0, "%s  %s" % [String(r.json).get_file(), "/".join(r.keys.map(func(k): return str(k)))])
		it.set_custom_color(0, C_ACCENT)
		_meta_add(it, r.node, r.json, r.keys)
	canvas.cell_grid = Vector2i.ZERO

func _meta_add(parent: TreeItem, v, jp: String, keys: Array) -> void:
	if v is Dictionary:
		for k in v:
			var it := meta_tree.create_item(parent); it.set_text(0, str(k))
			_meta_leaf(it, v[k], jp, keys + [k])
	elif v is Array:
		for i in v.size():
			var it := meta_tree.create_item(parent); it.set_text(0, "[%d]" % i)
			_meta_leaf(it, v[i], jp, keys + [i])
			if i > 200: break

func _meta_leaf(it: TreeItem, v, jp: String, keys: Array) -> void:
	if v is Dictionary or v is Array:
		_meta_add(it, v, jp, keys)
		it.collapsed = keys.size() > 3
		if v is Array and v.size() <= 6 and v.all(func(x): return x is float or x is int):
			it.set_text(1, JSON.stringify(v))
			it.set_editable(1, true); it.set_metadata(1, [jp, keys])
		return
	it.set_text(1, JSON.stringify(v))
	it.set_editable(1, true)
	it.set_metadata(1, [jp, keys])

func _on_meta_edited() -> void:
	var it := meta_tree.get_edited()
	var m = it.get_metadata(1)
	if m == null: return
	var old = StudioIndex.get_at(idx.json[m[0]], m[1])
	var txt := it.get_text(1)
	var v = JSON.parse_string(txt)
	if v == null and txt != "null":
		v = txt     # a bare word: a string
	# a typo must not quietly turn a number into text (or a list into a number)
	var num := func(x): return x is int or x is float
	if (num.call(old) and not num.call(v)) or (old is Array and not v is Array) or (old is bool and not v is bool):
		_msg("Not changed: %s should stay a %s" % [str(m[1].back()), type_string(typeof(old))])
		it.set_text(1, JSON.stringify(old)); return
	idx.set_value(m[0], m[1], v)
	_update_title()
	_msg("Edited %s (unsaved: Save changed JSON files)" % String(m[0]).get_file())
	if cur.kind == "image":
		_apply_part_grid()

func _save_meta() -> void:
	var n := 0
	for jp in idx.json_dirty.keys():
		if idx.save_json(jp) == OK: n += 1
	_update_title()
	_msg("Saved %d JSON file(s); originals kept as .bak" % n)

## placement points named in the metadata, in image pixels: wheel axles (ax, ay), an origin
func _markers() -> Array:
	var out: Array = []
	for r in idx.refs(cur):
		var n = r.node
		if not n is Dictionary: continue
		if n.has("ax") and n.has("ay"):
			for x in n.ax: out.append([Vector2(float(x), float(n.ay)), "axle"])
		if n.has("origin") and n.origin is Array:
			out.append([Vector2(n.origin[0], n.origin[1]), "origin"])
	if String(cur.get("dir", "")).ends_with("art/driver") and idx.json.has("res://art/driver/meta.json"):
		var m: Dictionary = idx.json["res://art/driver/meta.json"]
		out.append([Vector2(m.origin[0], m.origin[1]), "feet"])
	return out

## a part's footprint and art_rect from its library entry, for the cell grid over the art
func _part_cells() -> Vector2i:
	for r in idx.refs(cur):
		var n = r.node
		if n is Dictionary and n.has("w") and n.has("h") and n.has("art_rect"):
			var ar: Array = n.art_rect
			canvas.cell_rect = Rect2(ar[0], ar[1], ar[2], ar[3])
			return Vector2i(int(n.w), int(n.h))
		if n is Dictionary and n.has("w") and n.has("h") and String(r.json).ends_with("skins.json"):
			canvas.cell_rect = Rect2(0, 0, n.w, n.h)
			return Vector2i(int(n.w), int(n.h))
	return Vector2i.ZERO

func _apply_part_grid() -> void:
	# only when the open image is the asset picked in the browser (a file opened from disk has no settings)
	if cur.is_empty() or doc == null or String(cur.abs) != doc.path:
		canvas.cell_grid = Vector2i.ZERO; canvas.markers = []; canvas.queue_redraw(); return
	canvas.cell_grid = _part_cells()
	canvas.markers = _markers()
	canvas.queue_redraw()

# ---------------- preview dock ----------------
var _pv_play: Button
var _pv_anim: Array = []
var _pv_speed: Array = []
## the preview bar shows what applies: frame controls for an animation, a speed for a scrolling backdrop
func _sync_preview_bar() -> void:
	if _pv_play == null: return
	var anim := preview.mode == "anim"; var moving := anim or preview.mode == "backdrop"
	_pv_play.visible = moving; _pv_play.text = "Pause" if preview.playing else "Play"
	for c in _pv_anim: c.visible = anim
	for c in _pv_speed: c.visible = moving
	(_pv_speed[1] as Label).text = ("%d fps" % int(preview.fps)) if anim else ("speed %d" % int(preview.fps))
func _build_preview() -> VBoxContainer:
	var v := VBoxContainer.new(); v.name = "Preview"
	var bar := HBoxContainer.new(); v.add_child(bar)
	bar.add_child(_caption("PREVIEW", C_ACCENT, 13))
	_pv_play = _btn("Pause", func(): pass, "Play / pause (Space over the preview)")
	_pv_play.pressed.connect(func(): preview.playing = not preview.playing; _sync_preview_bar())
	bar.add_child(_pv_play)
	var pb := _btn("◀", func(): preview.step(-1); _sync_preview_bar(), "Previous frame (,)"); bar.add_child(pb)
	var nb := _btn("▶", func(): preview.step(1); _sync_preview_bar(), "Next frame (.)"); bar.add_child(nb)
	_pv_anim = [pb, nb]
	var fl := Button.new(); fl.text = "Face left"; fl.toggle_mode = true; fl.focus_mode = Control.FOCUS_NONE
	fl.toggled.connect(func(on): preview.flip = on; preview.queue_redraw()); bar.add_child(fl); _pv_anim.append(fl)
	var on := Button.new(); on.text = "Onion"; on.toggle_mode = true; on.focus_mode = Control.FOCUS_NONE; on.tooltip_text = "Show the frames before (red) and after (blue)"
	on.toggled.connect(func(o): preview.onion = o; preview.queue_redraw()); bar.add_child(on); _pv_anim.append(on)
	var spl := _caption("8 fps", C_DIM, 13); spl.custom_minimum_size.x = 56
	var sp := HSlider.new(); sp.min_value = 1; sp.max_value = 30; sp.value = 8; sp.custom_minimum_size = Vector2(140, 0); sp.focus_mode = Control.FOCUS_NONE
	sp.value_changed.connect(func(val): preview.fps = val; preview.speed = val * 15.0; _sync_preview_bar()); bar.add_child(sp); bar.add_child(spl)
	_pv_speed = [sp, spl]
	for b in [["Sky", Color(0.55, 0.62, 0.7)], ["Sand", Color(0.84, 0.78, 0.65)], ["Dark", Color(0.12, 0.12, 0.13)], ["Light", Color(0.92, 0.92, 0.9)]]:
		var chip := _btn(b[0], func(): preview.bg = b[1]; preview.queue_redraw(), "Preview background")
		chip.add_theme_font_size_override("font_size", 12); bar.add_child(chip)
	preview = StudioPreview.new(); preview.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(preview)
	return v

## the preview shows the open document's asset (its animation, its backdrop theme, its part on cells)
func _preview_doc() -> void:
	if preview == null or doc == null or not preview_dock.visible: return
	var f := _entry_for(doc.path)
	if f.is_empty():
		# a file from outside the project, or a new image: shown on its own
		f = {"name": doc.path.get_file() if doc.path != "" else "untitled.png", "abs": doc.path, "path": doc.path, "dir": doc.path.get_base_dir(), "kind": "image", "ext": "png"}
	preview.show_asset(f, idx.refs(f)); _sync_preview_bar()
	_preview_live()

## the open document's current pixels replace its file in the preview (no saving needed to see an edit in place)
func _preview_live() -> void:
	if preview == null or doc == null: return
	if canvas.in_stage():
		for e in canvas.stage: preview.refresh_live(e.doc.path, e.doc.composite())
	else:
		preview.refresh_live(doc.path, doc.composite())

func _entry_for(abs_path: String) -> Dictionary:
	for f in idx.files:
		if f.abs == abs_path: return f
	return {}

# ---------------- opening and saving ----------------
func _open_current() -> void:
	if cur.is_empty(): return
	if cur.kind != "image":
		_play_or_open(); return
	_open_entry(cur)

func _open_entry(f: Dictionary) -> void:
	var stem := String(f.name).get_basename()
	if String(f.dir).ends_with("art/backdrop"):
		for ln in SkyView.LAYERS:
			if stem.ends_with("_" + ln):
				_open_backdrop(stem.trim_suffix("_" + ln), ln); return
	_open_path(f.abs)

func _any_dirty() -> bool:
	if canvas.in_stage():
		for e in canvas.stage:
			if e.doc.dirty: return true
		return false
	return doc != null and doc.dirty

## anything not yet saved: pixels, backdrop placements, JSON edits
func _any_unsaved() -> bool:
	return _any_dirty() or _place_dirty or not idx.json_dirty.is_empty()

func _is_open(abs_path: String) -> bool:
	if doc != null and doc.path == abs_path: return true
	for e in canvas.stage:
		if e.doc.path == abs_path: return true
	return false

## Save / Don't save / Cancel before something that would drop unsaved work; `then` runs after Save or Don't save
func _ask_save(then: Callable) -> void:
	if not _any_unsaved():
		then.call(); return
	var dlg := ConfirmationDialog.new(); dlg.title = "Unsaved changes"
	dlg.dialog_text = "Save your changes first?"
	dlg.ok_button_text = "Save"
	dlg.add_button("Don't save", true, "discard")
	dlg.confirmed.connect(func(): dlg.queue_free(); if _save_everything(): then.call())
	dlg.custom_action.connect(func(a): if a == "discard": dlg.queue_free(); _clear_dirty(); then.call())
	dlg.canceled.connect(dlg.queue_free)
	add_child(dlg); dlg.popup_centered()

## save everything unsaved: the open image (or every changed stage layer and the layout) and changed JSON
func _save_everything() -> bool:
	var ok := true
	if canvas.in_stage():
		for e in canvas.stage:
			if e.doc.dirty and e.doc.save() != OK: ok = false
		if _place_dirty: _bd_save_layout()
	elif doc != null and doc.dirty:
		if doc.path == "": _msg("Use Save as for a new image"); return false
		var err := doc.save()
		if err != OK: _msg("Save failed: %s" % error_string(err)); ok = false
	if not idx.json_dirty.is_empty(): _save_meta()
	_update_title()
	return ok

func _open_path(p: String) -> void:
	if _any_unsaved():
		_ask_save(func(): _open_path(p)); return
	var keep_zoom := doc != null and not canvas.in_stage()
	var old_size := Vector2i(doc.w(), doc.h()) if keep_zoom else Vector2i.ZERO
	var z := canvas.zoom; var pn := canvas.pan
	var d := StudioDoc.open(p)
	if d == null:
		_msg("Could not open %s" % p); return
	canvas.clear_stage(); bd_theme = ""; _place_dirty = false; _refresh_backdrop()
	_attach(d)
	_set_mode(1)
	await get_tree().process_frame
	if keep_zoom and old_size == Vector2i(d.w(), d.h()):
		canvas.zoom = z; canvas.pan = pn; canvas._filter(); canvas.queue_redraw()    # stepping through same-size files keeps the view
	else:
		canvas.fit()
	_apply_part_grid()
	_msg("Opened %s (%d × %d)" % [p.get_file(), doc.w(), doc.h()])

## Ctrl+Right / Ctrl+Left: the next / previous image in the browser's order (Save and next with Shift)
func _step_file(dir: int, save_first: bool) -> void:
	if doc == null: return
	var fs := _visible_files().filter(func(f): return f.kind == "image")
	var i := -1
	for k in fs.size():
		if fs[k].abs == doc.path: i = k
	if fs.is_empty(): return
	var j := (i + dir + fs.size()) % fs.size() if i >= 0 else 0
	cur = fs[j]
	if save_first and _any_unsaved(): _save_everything()
	_open_entry(cur)

func _play_or_open() -> void:
	if cur.is_empty(): return
	match cur.kind:
		"audio":
			var s = load(cur.path) if ResourceLoader.exists(cur.path) else null
			if s: _player.stream = s; _player.play(); _msg("Playing %s" % cur.name)
		"image": _open_current()
		_:
			if cur.ext == "blend" and FileAccess.file_exists("E:/Blender/blender.exe"):
				OS.create_process("E:/Blender/blender.exe", [cur.abs]); _msg("Opening %s in Blender" % cur.name)
			else:
				OS.shell_open(cur.abs)

func _save() -> void:
	if doc == null: return
	if canvas.in_stage():
		_save_everything(); _refresh_backdrop(); _msg("Saved the changed backdrop layers%s" % (" and the layout" if not _place_dirty else "")); return
	if doc.path == "": _save_as(); return
	var e := doc.save()
	if e == ERR_FILE_UNRECOGNIZED:
		_msg("This file type can't be written: use Save as to save a PNG"); _save_as(); return
	_msg("Saved %s (the original is kept once as .bak)" % doc.path.get_file() if e == OK else "Save failed: %s" % error_string(e))
	_refresh_thumb(doc.path); _update_title()

func _save_as() -> void:
	if doc == null: return
	_pick_file(FileDialog.FILE_MODE_SAVE_FILE, ["*.png", "*.webp", "*.jpg"], func(p):
		var e := doc.save(p); _msg("Saved as %s" % p if e == OK else "Save failed: %s" % error_string(e)); _rescan(); _update_title())

func _export() -> void:
	if doc == null: return
	_pick_file(FileDialog.FILE_MODE_SAVE_FILE, ["*.png", "*.webp", "*.jpg"], func(p):
		doc.anchor()
		var flat := doc.composite()
		var e: Error = flat.save_png(p) if p.get_extension() == "png" else (flat.save_webp(p) if p.get_extension() == "webp" else flat.save_jpg(p))
		_msg("Exported %s" % p if e == OK else "Export failed"))

func _revert() -> void:
	if doc == null or doc.path == "": return
	_confirm("Revert %s to the saved file? Your changes are lost." % doc.path.get_file(), func():
		var p := doc.path; _clear_dirty(); _open_path(p))

func _open_external() -> void:
	_pick_file(FileDialog.FILE_MODE_OPEN_FILE, ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.bmp", "*.tga"], func(p): _open_path(p))

func _import_file() -> void:
	_pick_file(FileDialog.FILE_MODE_OPEN_FILE, ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.ogg", "*.wav", "*.json", "*.glb", "*.blend"], func(p):
		var dst := StudioIndex.abs_path(cur_dir).path_join(p.get_file())
		if FileAccess.file_exists(dst):
			_msg("%s already exists in this folder" % p.get_file()); return
		DirAccess.copy_absolute(p, dst)
		_rescan(); _msg("Imported %s into %s (Reimport for the game)" % [p.get_file(), cur_dir]))

func _new_image() -> void:
	if _any_unsaved():
		_ask_save(_new_image); return
	_ask("New image", [["Width", 256, 1, 8192], ["Height", 256, 1, 8192]], func(v):
		canvas.clear_stage(); bd_theme = ""; _place_dirty = false; _refresh_backdrop()
		_attach(StudioDoc.blank(int(v[0]), int(v[1]))); _set_mode(1)
		await get_tree().process_frame
		canvas.fit())

func _duplicate() -> void:
	if cur.is_empty(): return
	var b := String(cur.abs).get_basename(); var n := 1
	while FileAccess.file_exists("%s_copy%d.%s" % [b, n, cur.ext]): n += 1
	DirAccess.copy_absolute(cur.abs, "%s_copy%d.%s" % [b, n, cur.ext])
	_rescan(); _msg("Duplicated %s" % cur.name)

func _rename() -> void:
	if cur.is_empty(): return
	if _is_open(cur.abs):
		_msg("%s is open: close it (open another file) before renaming it" % cur.name); return
	_ask_text("Rename %s to" % cur.name, String(cur.name), func(nn: String):
		var src := String(cur.abs)
		var dst := src.get_base_dir().path_join(nn)
		if FileAccess.file_exists(dst): _msg("%s exists" % nn); return
		if DirAccess.rename_absolute(src, dst) != OK: _msg("Could not rename %s" % cur.name); return
		# its layered copy and its backup go with it; Godot makes a new import file
		for pair in [[src.get_basename() + ".layers", dst.get_basename() + ".layers"], ["%s.bak.%s" % [src.get_basename(), cur.ext], "%s.bak.%s" % [dst.get_basename(), nn.get_extension()]]]:
			if DirAccess.dir_exists_absolute(pair[0]) or FileAccess.file_exists(pair[0]): DirAccess.rename_absolute(pair[0], pair[1])
		if FileAccess.file_exists(src + ".import"): DirAccess.remove_absolute(src + ".import")
		_rescan(); _msg("Renamed to %s (JSON entries naming the old file are not changed)" % nn))

func _trash() -> void:
	if cur.is_empty(): return
	if _is_open(cur.abs):
		_msg("%s is open: open another file before moving it to _trash" % cur.name); return
	_confirm("Move %s to the _trash folder beside it? (It can be moved back by hand.)" % cur.name, func():
		var src := String(cur.abs)
		var tdir := src.get_base_dir().path_join("_trash")
		DirAccess.make_dir_recursive_absolute(tdir)
		var dst := tdir.path_join(cur.name)
		if FileAccess.file_exists(dst): dst = tdir.path_join("%s_%d.%s" % [String(cur.name).get_basename(), Time.get_unix_time_from_system(), cur.ext])
		if DirAccess.rename_absolute(src, dst) != OK: _msg("Could not move %s" % cur.name); return
		if FileAccess.file_exists(src + ".import"): DirAccess.remove_absolute(src + ".import")
		_rescan(); _msg("Moved %s to _trash" % cur.name))

## Godot reimports changed files so the game uses them (runs the engine headless on the project)
func _reimport() -> void:
	var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--import"])
	_msg("Reimporting in the background (process %d)..." % pid)

func _refresh_thumb(p: String) -> void:
	for i in grid.item_count:
		var f: Dictionary = grid.get_item_metadata(i)
		if f.abs == p: _thumb_queue.append(i)

# ---------------- batch work and sprite sheets ----------------
func _selected_images() -> Array:
	var out: Array = []
	for i in grid.get_selected_items():
		var f: Dictionary = grid.get_item_metadata(i)
		if f.kind == "image" and f.ext in ["png", "jpg", "jpeg", "webp"]: out.append(f)
	return out

## run `fn(doc, values)` on every selected image and save each (the original kept once as <name>.bak.<ext>);
## with `colour` the dialog has its own colour field (passed as the last value). Files open in the editor are skipped.
func _batch(title: String, spec: Array, fn: Callable, colour := false) -> void:
	var files := _selected_images()
	if files.is_empty():
		_msg("Select images in the Browser first (Ctrl+click or Shift+click for several)"); return
	var run := func(vals: Array):
		var n := 0; var skipped := 0
		for f in files:
			if _is_open(f.abs):
				skipped += 1; continue
			var d := StudioDoc.open(f.abs)
			if d == null: continue
			fn.call(d, vals)
			if d.save() == OK: n += 1
			_msg("%s: %d / %d  %s" % [title, n, files.size(), f.name])
			await get_tree().process_frame
		_msg("%s done on %d file(s)%s; originals kept as .bak. File > Reimport for the game." % [title, n, (", %d skipped (open in the editor)" % skipped) if skipped > 0 else ""])
		for f in files: _refresh_thumb(f.abs)
	var dlg := ConfirmationDialog.new(); dlg.title = "%s: %d image(s)" % [title, files.size()]
	var v := VBoxContainer.new(); dlg.add_child(v)
	v.add_child(_caption("Changes and saves %d file(s). Each original is copied to <name>.bak first." % files.size(), C_DIM, 14, true))
	var fields: Array = []
	for sp in spec:
		var hb := HBoxContainer.new(); v.add_child(hb)
		var lb := Label.new(); lb.text = sp[0]; lb.custom_minimum_size = Vector2(170, 0); hb.add_child(lb)
		var sb := SpinBox.new(); sb.min_value = sp[2]; sb.max_value = sp[3]; sb.value = sp[1]; sb.custom_minimum_size = Vector2(120, 0); hb.add_child(sb)
		fields.append(sb)
	var cp: ColorPickerButton = null
	if colour:
		var hb := HBoxContainer.new(); v.add_child(hb)
		var lb := Label.new(); lb.text = "Colour"; lb.custom_minimum_size = Vector2(170, 0); hb.add_child(lb)
		cp = ColorPickerButton.new(); cp.color = Color(canvas.col, 1.0); cp.custom_minimum_size = Vector2(120, 28); hb.add_child(cp)
	dlg.confirmed.connect(func():
		var vals: Array = fields.map(func(x): return x.value)
		if cp != null: vals.append(cp.color)
		run.call(vals); dlg.queue_free())
	dlg.canceled.connect(dlg.queue_free)
	add_child(dlg); dlg.popup_centered()

## the selected images laid out in a grid on one sheet, with a JSON of where each one is
func _pack_sheet() -> void:
	var files := _selected_images()
	if files.size() < 2:
		_msg("Select two or more images in the Browser to pack"); return
	var dlg_vals := func(vals: Array):
		var cols := maxi(1, int(vals[0])); var pad := int(vals[1])
		var ims: Array = []
		var cw := 0; var ch := 0
		for f in files:
			var im := Image.load_from_file(f.abs); im.convert(Image.FORMAT_RGBA8)
			ims.append(im); cw = maxi(cw, im.get_width()); ch = maxi(ch, im.get_height())
		var rows := ceili(float(ims.size()) / cols)
		var sheet := Image.create_empty(cols * (cw + pad) + pad, rows * (ch + pad) + pad, false, Image.FORMAT_RGBA8)
		var frames: Array = []
		for k in ims.size():
			var x := pad + (k % cols) * (cw + pad); var y := pad + (k / cols) * (ch + pad)
			var im: Image = ims[k]
			sheet.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(x, y))
			frames.append({"file": files[k].name, "x": x, "y": y, "w": im.get_width(), "h": im.get_height()})
		_pick_file(FileDialog.FILE_MODE_SAVE_FILE, ["*.png"], func(p):
			sheet.save_png(p)
			StudioIndex.write_json(p.get_basename() + ".json", {"cell": [cw, ch], "columns": cols, "padding": pad, "frames": frames})
			_rescan(); _msg("Packed %d images into %s (+ .json of the frames)" % [ims.size(), p.get_file()]))
	_ask("Pack %d images" % files.size(), [["Columns", mini(8, files.size()), 1, 64], ["Padding px", 2, 0, 64]], dlg_vals, false, true)

## cut the open image into a grid of tiles saved beside it as <name>_r<row>_c<col>.png
func _slice_tiles() -> void:
	if doc == null or doc.path == "":
		_msg("Open (and save) an image first"); return
	_ask("Slice into tiles", [["Columns", 4, 1, 64], ["Rows", 1, 1, 64], ["Skip empty tiles (1 / 0)", 1, 0, 1]], func(v):
		var ts := doc.tiles(int(v[0]), int(v[1]), v[2] > 0.5)
		for t in ts:
			t[2].save_png("%s_r%d_c%d.png" % [doc.path.get_basename(), t[0], t[1]])
		_rescan(); _msg("Saved %d tiles beside %s" % [ts.size(), doc.path.get_file()]))

# ---------------- editing helpers ----------------
func _doc_do(fn: Callable) -> void:
	if doc == null: return
	fn.call()
	_sync_xf()

func _cut() -> void:
	if doc == null: return
	clipboard = doc.copy_sel(); doc.clear_sel(); _msg("Cut %d × %d" % [clipboard.get_width(), clipboard.get_height()])

func _copy_merged() -> void:
	if doc == null: return
	clipboard = doc.copy_merged(); _msg("Copied merged %d × %d" % [clipboard.get_width(), clipboard.get_height()])

func _sel_slot(n: int, store: bool) -> void:
	if doc == null: return
	if store:
		doc.store_selection(n); _msg("Selection kept in slot %d" % n)
	else:
		doc.load_selection(n); _msg("Selection %d loaded" % n if doc.saved_sel.has(n) else "Slot %d is empty" % n)

func _copy() -> void:
	if doc == null: return
	clipboard = doc.copy_sel(); _msg("Copied %d × %d" % [clipboard.get_width(), clipboard.get_height()])

func _paste() -> void:
	if doc == null or clipboard == null: return
	doc.paste(clipboard, canvas.to_img(canvas.size * 0.5).clamp(Vector2.ZERO, Vector2(doc.w(), doc.h())).round())
	_set_tool("transform"); _msg("Pasted as a floating layer: move / transform it, Enter applies, Esc cancels")

func _paste_system() -> void:
	if doc == null: return
	if DisplayServer.clipboard_has_image():
		clipboard = DisplayServer.clipboard_get_image(); _paste()
	else:
		_msg("The system clipboard has no image")

func _select_pick_color(t: float) -> void:
	# select every pixel near the foreground colour (pick it with the eyedropper first)
	var d := doc.img.get_data(); var c := canvas.col
	var r8 := int(c.r * 255); var g8 := int(c.g * 255); var b8 := int(c.b * 255)
	for i in range(0, d.size(), 4):
		if absi(d[i] - r8) <= 3 and absi(d[i + 1] - g8) <= 3 and absi(d[i + 2] - b8) <= 3:
			var k := i / 4
			doc.select_color(Vector2i(k % doc.w(), k / doc.w()), t, false); return
	_msg("That colour is not in the layer")

func _swap_colors() -> void:
	var a := Color(canvas.col, 1.0); var b := Color(canvas.col2, 1.0); var alpha := canvas.col.a
	canvas.col = Color(b, alpha); canvas.col2 = a
	fg_btn.color = b; bg_btn.color = a

func _reset_colors() -> void:
	canvas.col = Color(0, 0, 0, canvas.col.a); canvas.col2 = Color.WHITE
	fg_btn.color = Color.BLACK; bg_btn.color = Color.WHITE

func _float_set(d: Dictionary) -> void:
	if doc == null: return
	if doc.flt == null: doc.lift()
	if d.has("sx"): doc.flt_scale = Vector2(d.sx / 100.0, d.sy / 100.0)
	if d.has("rot"): doc.flt_rot = deg_to_rad(d.rot)
	if d.has("kx"): doc.flt_skew = Vector2(deg_to_rad(d.kx), deg_to_rad(d.ky))
	if d.get("fx", false): doc.flt_flip.x *= -1
	if d.get("fy", false): doc.flt_flip.y *= -1
	doc.float_changed.emit()

var _syncing := false
func _sync_xf() -> void:
	if doc == null or doc.flt == null or _xf_fields.is_empty() or not is_instance_valid(_xf_fields.get("x")): return
	_syncing = true
	_xf_fields.x.set_value_no_signal(doc.flt_pos.x); _xf_fields.y.set_value_no_signal(doc.flt_pos.y)
	_xf_fields.sx.set_value_no_signal(doc.flt_scale.x * 100.0); _xf_fields.sy.set_value_no_signal(doc.flt_scale.y * 100.0)
	_xf_fields.rot.set_value_no_signal(rad_to_deg(doc.flt_rot)); _xf_fields.kx.set_value_no_signal(rad_to_deg(doc.flt_skew.x)); _xf_fields.ky.set_value_no_signal(rad_to_deg(doc.flt_skew.y))
	_syncing = false

var _field_step := ""
func _float_field(k: String, v: float) -> void:
	if _syncing or doc == null or doc.flt == null: return
	# one history step per field being changed (a run of arrow clicks in the same field is one step)
	var top := String(doc.history()[doc.history_pos()][0]) if doc.history().size() > 0 else ""
	if top != "Transform: " + k or _field_step != k:
		doc.snapshot("Transform: " + k); _field_step = k
	match k:
		"x": doc.flt_pos.x = v
		"y": doc.flt_pos.y = v
		"sx": doc.flt_scale.x = v / 100.0
		"sy": doc.flt_scale.y = v / 100.0
		"rot": doc.flt_rot = deg_to_rad(v)
		"kx": doc.flt_skew.x = deg_to_rad(v)
		"ky": doc.flt_skew.y = deg_to_rad(v)
	_syncing = true; doc.float_changed.emit(); _syncing = false
	canvas.queue_redraw()

## arrows: nudge the floating layer (lifting the selection first) by 1 px, or 10 with Shift
func _nudge(dv: Vector2) -> void:
	if doc == null: return
	if doc.flt == null:
		if not doc.has_sel: _msg("Select something to nudge it"); return
		doc.lift()
	var hs := doc.history()
	if String(hs[doc.history_pos()][0]) != "Nudge": doc.snapshot("Nudge")
	doc.flt_pos += dv
	doc.float_changed.emit()

func _ask_resize() -> void:
	if doc == null: return
	_ask("Resize image", [["Width", doc.w(), 1, 16384], ["Height", doc.h(), 1, 16384], ["Smooth (1) / pixel (0)", 1, 0, 1]], func(v):
		doc.resize_image(int(v[0]), int(v[1]), Image.INTERPOLATE_LANCZOS if v[2] > 0.5 else Image.INTERPOLATE_NEAREST))

func _ask_canvas() -> void:
	if doc == null: return
	_ask("Canvas size", [["Width", doc.w(), 1, 16384], ["Height", doc.h(), 1, 16384], ["Anchor X % (0 left)", 50, 0, 100], ["Anchor Y % (0 top)", 50, 0, 100]], func(v):
		doc.canvas_size(int(v[0]), int(v[1]), Vector2(v[2] / 100.0, v[3] / 100.0)))

func _bg(m: int) -> void:
	canvas.bg_mode = m; canvas.queue_redraw()

# ---------------- dialogs ----------------
## a dialog of number fields: spec [[label, default, min, max], ...]; cb gets the values. With `live` the change is
## tried on the image as the values move (each value change undoes the last try), and Cancel puts it back.
func _ask(title: String, spec: Array, cb: Callable, live := false, no_doc := false) -> void:
	if doc == null and title != "New image" and not no_doc: _msg("Open an image first"); return
	var dlg := ConfirmationDialog.new(); dlg.title = title
	var v := VBoxContainer.new(); dlg.add_child(v)
	var fields: Array = []
	var trial := {"on": false}
	var try_it := func():
		if trial.on: doc.undo()
		cb.call(fields.map(func(f): return f.value)); trial.on = true
	for s in spec:
		var h := HBoxContainer.new(); v.add_child(h)
		var l := Label.new(); l.text = s[0]; l.custom_minimum_size = Vector2(170, 0); h.add_child(l)
		var sp := SpinBox.new(); sp.min_value = s[2]; sp.max_value = s[3]; sp.step = 1 if float(s[3]) > 2 else 0.01; sp.value = s[1]; sp.custom_minimum_size = Vector2(120, 0); h.add_child(sp)
		fields.append(sp)
		if live:
			var sl := HSlider.new(); sl.min_value = s[2]; sl.max_value = s[3]; sl.step = sp.step; sl.value = s[1]; sl.custom_minimum_size.x = 200; sl.focus_mode = Control.FOCUS_NONE
			sl.share(sp); h.add_child(sl)
	var lv: CheckBox = null
	if live and doc != null:
		lv = _check("Preview on the image", false, func(on):
			if on: try_it.call()
			elif trial.on: doc.undo(); trial.on = false)
		v.add_child(lv)
		for f in fields:
			f.value_changed.connect(func(_x): if lv.button_pressed: try_it.call())
	dlg.confirmed.connect(func():
		var t0 := Time.get_ticks_msec()
		if not trial.on: cb.call(fields.map(func(f): return f.value))
		_sync_xf()
		_msg("%s done (%d ms)" % [title, Time.get_ticks_msec() - t0])
		dlg.queue_free())
	dlg.canceled.connect(func():
		if trial.on: doc.undo()
		dlg.queue_free())
	add_child(dlg); dlg.popup_centered()

func _ask_text(title: String, def: String, cb: Callable) -> void:
	var dlg := ConfirmationDialog.new(); dlg.title = title
	var e := LineEdit.new(); e.text = def; e.custom_minimum_size = Vector2(320, 0); dlg.add_child(e)
	dlg.confirmed.connect(func(): cb.call(e.text); dlg.queue_free())
	dlg.canceled.connect(dlg.queue_free)
	add_child(dlg); dlg.popup_centered()

func _confirm(text: String, cb: Callable) -> void:
	var dlg := ConfirmationDialog.new(); dlg.dialog_text = text
	dlg.confirmed.connect(func(): cb.call(); dlg.queue_free())
	dlg.canceled.connect(dlg.queue_free)
	add_child(dlg); dlg.popup_centered()

func _pick_file(mode_: int, filters: Array, cb: Callable) -> void:
	file_dlg.file_mode = mode_; file_dlg.filters = PackedStringArray(filters)
	file_dlg.current_dir = StudioIndex.abs_path(cur_dir)
	_file_cb = cb
	file_dlg.popup_centered_ratio(0.7)

func _help() -> void:
	var dlg := AcceptDialog.new(); dlg.title = "Asset Studio keys"
	var lines := ["TOOLS"]
	for t in TOOLS:
		if t != null: lines.append("  %-14s %s" % [t[1], t[2]])
	lines += ["", "COLOURS   X swap foreground / background, D reset to black / white, Alt+click (painting tools) picks a colour",
		"BRUSH     [ ] size, Shift+[ ] hardness",
		"SELECT    Shift adds, Alt subtracts, Shift+Alt intersects; Ctrl+A all, Ctrl+D none, Ctrl+Shift+I invert",
		"FLOATING  Ctrl+T lift, arrows nudge (Shift ×10), Enter applies, Esc cancels (the pixels go back)",
		"EDIT      Ctrl+Z undo, Ctrl+Shift+Z / Ctrl+Y redo, Ctrl+X / C / V, Ctrl+Shift+C copy merged, Delete clears",
		"VIEW      wheel zooms (whole steps above 100%), Space+drag or middle button pans, Ctrl+0 fit, Ctrl+1 100%, Tab hides panels, F2 preview",
		"FILES     Ctrl+S save (on a backdrop: changed layers and the layout), Ctrl+Shift+S save as, Ctrl+Right / Left next / previous file, Ctrl+Shift+Right save and next",
		"BACKDROP  Page Up / Page Down edit the nearer / further layer, P place tool, Shift+O offset half width (tile seams)",
		"MODES     F3 Browse, F4 Edit, F5 Generate (Krea, in our recipes)"]
	var l := Label.new(); l.text = "\n".join(lines); l.add_theme_font_override("font", _mono()); l.add_theme_font_size_override("font_size", 14)
	dlg.add_child(l)
	add_child(dlg); dlg.popup_centered()

# ---------------- keys ----------------
## typing in a field, or editing a list cell: the shortcuts keep out of the way
func _typing() -> bool:
	var fo := get_viewport().gui_get_focus_owner()
	return fo is LineEdit or fo is TextEdit or (fo is Tree and (fo as Tree).get_edited() != null and false)

## the canvas (or nothing) has the focus: the keys that change pixels are safe to act on
func _canvas_keys() -> bool:
	var fo := get_viewport().gui_get_focus_owner()
	return mode == 1 and (fo == null or fo == canvas)

func _input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k == null: return
	# Space held over the canvas pans, wherever the keyboard focus is (not while typing)
	if k.keycode == KEY_SPACE and k.pressed and not k.echo and not _typing() and preview_dock.visible and preview.get_global_rect().has_point(preview.get_global_mouse_position()):
		preview.playing = not preview.playing; _sync_preview_bar(); get_viewport().set_input_as_handled(); return
	if k.keycode == KEY_SPACE and not _typing() and mode == 1 and canvas.get_global_rect().has_point(canvas.get_global_mouse_position()):
		canvas.set_space(k.pressed); get_viewport().set_input_as_handled(); return
	if k.keycode == KEY_TAB and k.pressed and not k.echo and not _typing() and not k.ctrl_pressed:
		_toggle_docks(); get_viewport().set_input_as_handled()

func _unhandled_key_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k == null or not k.pressed: return
	if _typing(): return
	# held keys repeat for nudging and brush size only
	if k.echo and not k.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_BRACKETLEFT, KEY_BRACKETRIGHT]: return
	# the Weapon box's nudge: arrows move the gun's pivot 1 cm (5 cm with Shift), y up
	if wpn_nudge != null and wpn_nudge.button_pressed and wpn_box.visible and k.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN] and not k.ctrl_pressed:
		var st2 := 0.05 if k.shift_pressed else 0.01
		var dv2: Vector2 = {KEY_LEFT: Vector2(-st2, 0), KEY_RIGHT: Vector2(st2, 0), KEY_UP: Vector2(0, st2), KEY_DOWN: Vector2(0, -st2)}[k.keycode]
		(wpn_piv[0] as SpinBox).value += dv2.x
		(wpn_piv[1] as SpinBox).value += dv2.y
		get_viewport().set_input_as_handled()
		return
	# the Seat box's nudge: arrows move the seat offset 1 cm (5 cm with Shift), y up
	if seat_nudge != null and seat_nudge.button_pressed and not _seat_ref.is_empty() and k.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN] and not k.ctrl_pressed:
		var stp := 0.05 if k.shift_pressed else 0.01
		var dv: Vector2 = {KEY_LEFT: Vector2(-stp, 0), KEY_RIGHT: Vector2(stp, 0), KEY_UP: Vector2(0, stp), KEY_DOWN: Vector2(0, -stp)}[k.keycode]
		(seat_off[0] as SpinBox).value += dv.x
		(seat_off[1] as SpinBox).value += dv.y
		get_viewport().set_input_as_handled()
		return
	if k.ctrl_pressed:
		match k.keycode:
			KEY_Z:
				if k.shift_pressed: _doc_do(func(): doc.redo())
				else: _doc_do(func(): doc.undo())
			KEY_Y: _doc_do(func(): doc.redo())
			KEY_X: _cut()
			KEY_C:
				if k.shift_pressed: _copy_merged()
				else: _copy()
			KEY_V: _paste()
			KEY_A: _doc_do(func(): doc.select_all())
			KEY_D: _doc_do(func(): doc.select_none())
			KEY_I:
				if k.shift_pressed: _doc_do(func(): doc.select_invert())
			KEY_S:
				if k.shift_pressed: _save_as()
				elif doc != null and doc.path == "" and not canvas.in_stage(): _save_as()
				else:
					var any := _any_unsaved()
					if _save_everything(): _msg("Saved everything" if any else "Nothing to save")
					_refresh_backdrop(); _refresh_thumb(doc.path if doc != null else "")
			KEY_N: _new_image()
			KEY_O: _open_current()
			KEY_T: _doc_do(func(): doc.lift()); _set_tool("transform")
			KEY_0: canvas.fit()
			KEY_1: canvas.set_zoom(1.0)
			KEY_RIGHT: _step_file(1, k.shift_pressed)
			KEY_LEFT: _step_file(-1, false)
		get_viewport().set_input_as_handled()
		return
	match k.keycode:
		KEY_COMMA, KEY_PERIOD:
			if preview_dock.visible and not preview.frames.is_empty():
				preview.step(1 if k.keycode == KEY_PERIOD else -1); _sync_preview_bar()
			return
		KEY_F1: _help(); return
		KEY_F2: _toggle_preview(); return
		KEY_F3: _set_mode(0); return
		KEY_F4: _set_mode(1); return
		KEY_F5: _set_mode(2); return
		KEY_F6: _set_mode(3); return
	if mode != 1: return
	match k.keycode:
		KEY_PAGEUP, KEY_PAGEDOWN:
			# on a backdrop stage: step the edited layer nearer (Page Up) or further (Page Down)
			if canvas.in_stage():
				_bd_edit(clampi(canvas.stage_active + (1 if k.keycode == KEY_PAGEUP else -1), 0, canvas.stage.size() - 1))
			return
		KEY_DELETE, KEY_BACKSPACE:
			if _canvas_keys(): _doc_do(func(): doc.clear_sel())
			return
		KEY_ENTER, KEY_KP_ENTER:
			if _canvas_keys(): _doc_do(func(): doc.anchor())
			return
		KEY_ESCAPE:
			if doc != null: _doc_do(func(): doc.cancel_float())
			return
		KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN:
			if _canvas_keys():
				var st := 10.0 if k.shift_pressed else 1.0
				_nudge({KEY_LEFT: Vector2(-st, 0), KEY_RIGHT: Vector2(st, 0), KEY_UP: Vector2(0, -st), KEY_DOWN: Vector2(0, st)}[k.keycode])
			return
		KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
			var up := k.keycode == KEY_BRACKETRIGHT
			if k.shift_pressed:
				canvas.hardness = clampf(canvas.hardness + (0.1 if up else -0.1), 0.0, 1.0)
			else:
				canvas.brush_r = clampf(canvas.brush_r * (1.18 if up else 1.0 / 1.18), 0.5, 300.0)
				if canvas.brush_r > 2.0: canvas.brush_r = roundf(canvas.brush_r)
			_build_opts(); canvas.queue_redraw()
			_msg("Brush %d px, hardness %d%%" % [int(canvas.brush_r), int(canvas.hardness * 100)])
			return
		KEY_0: canvas.fit(); return
		KEY_1: canvas.set_zoom(1.0); return
		KEY_EQUAL, KEY_KP_ADD: canvas.set_zoom(canvas.zoom_step(1)); return
		KEY_MINUS, KEY_KP_SUBTRACT: canvas.set_zoom(canvas.zoom_step(-1)); return
		KEY_X: _swap_colors(); return
		KEY_D: _reset_colors(); return
		KEY_O:
			if k.shift_pressed:
				_doc_do(func(): doc.offset_wrap(doc.w() / 2, 0))
				_msg("Offset by half the width (wrapped): the tile join is now in the middle. Shift+O again puts it back."); return
	if k.shift_pressed and TOOL_SHIFT_KEYS.has(k.keycode):
		_set_tool(TOOL_SHIFT_KEYS[k.keycode])
	elif TOOL_KEYS.has(k.keycode):
		_set_tool(TOOL_KEYS[k.keycode])

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		# closing the window asks before unsaved work is thrown away
		if _any_unsaved():
			_ask_save(func(): get_tree().quit())
		else:
			get_tree().quit()

# ---------------- status bar ----------------
func _on_hover(px: Vector2i, c: Color) -> void:
	st_xy.text = "x %d  y %d" % [px.x, px.y]
	st_col.color = c
	st_hex.text = "#%s" % c.to_html(c.a < 1.0)
	if doc != null:
		st_size.text = "%d × %d%s" % [doc.w(), doc.h(), ("   sel %d×%d" % [doc.sel_bounds().size.x, doc.sel_bounds().size.y]) if doc.has_sel and doc.w() * doc.h() < 600000 else ""]
	st_zoom.text = "%d%%" % int(round(canvas.zoom * 100))

func _msg(t: String) -> void:
	if status:
		status.text = t
		_msg_until = Time.get_ticks_msec() + 5000
	print("STUDIO ", t)


# ---------------------------------------------------------------- the Weapon box
func _build_weapon_box(v3: Control) -> void:
	wpn_box = _section(v3, "Weapon", "How this gun fires, per item: straight like a bullet or lobbed in an arc; its effect (tracer, shell, bolt ...); its fire and hit sounds (a stock sound or an attached file); damage, rate, speed, range; and where it pivots and where the muzzle is (shown on the preview). 0 or Default keeps the game's value. Save with Save changed JSON files.")
	wpn_type = OptionButton.new(); wpn_box.add_child(wpn_type)
	for t in ["Auto (from the weapon kind)", "Bullet: flies straight", "Lobbed: arcs and falls (bombs, mines, bolts, firebombs)"]:
		wpn_type.add_item(t)
	wpn_type.item_selected.connect(func(i): _wpn_set("w_ballistics", ["auto", "bullet", "lobbed"][i]))
	var lr := HBoxContainer.new(); wpn_box.add_child(lr)
	var ll := Label.new(); ll.text = "Effect"; ll.custom_minimum_size.x = 70; lr.add_child(ll)
	wpn_look = OptionButton.new(); wpn_look.size_flags_horizontal = Control.SIZE_EXPAND_FILL; lr.add_child(wpn_look)
	wpn_look.item_selected.connect(func(i): _wpn_set("w_look", "" if i == 0 else wpn_look.get_item_text(i)))
	wpn_snd = _wpn_sound_row("Fire sound", "w_sound")
	wpn_hit = _wpn_sound_row("Hit sound", "w_hit_sound")
	var g := GridContainer.new(); g.columns = 2; wpn_box.add_child(g)
	for row in [["w_dmg", "Damage", 0.1], ["w_cool", "Reload s", 0.01], ["w_spd", "Speed m/s", 0.5], ["w_range", "Range m", 0.5], ["w_life", "Flight s", 0.05]]:
		var l := Label.new(); l.text = row[1]; g.add_child(l)
		var sp := SpinBox.new(); sp.min_value = 0.0; sp.max_value = 500.0; sp.step = row[2]; sp.custom_minimum_size.x = 110
		var key: String = row[0]
		sp.value_changed.connect(func(v): _wpn_set(key, snappedf(v, 0.001)))
		g.add_child(sp); wpn_stat[key] = sp
	var ph := HBoxContainer.new(); wpn_box.add_child(ph)
	var pl := Label.new(); pl.text = "Pivot m"; ph.add_child(pl)
	for axis in 2:
		var spn := SpinBox.new(); spn.min_value = -3.0; spn.max_value = 3.0; spn.step = 0.01; spn.custom_minimum_size.x = 90
		spn.prefix = "x" if axis == 0 else "y"
		spn.value_changed.connect(func(_v): _wpn_set("w_pivot", [snappedf((wpn_piv[0] as SpinBox).value, 0.001), snappedf((wpn_piv[1] as SpinBox).value, 0.001)]))
		ph.add_child(spn); wpn_piv.append(spn)
	var mh := HBoxContainer.new(); wpn_box.add_child(mh)
	var ml := Label.new(); ml.text = "Muzzle m from pivot (0 = default)"; mh.add_child(ml)
	wpn_muzzle = SpinBox.new(); wpn_muzzle.min_value = 0.0; wpn_muzzle.max_value = 6.0; wpn_muzzle.step = 0.01; mh.add_child(wpn_muzzle)
	wpn_muzzle.value_changed.connect(func(v): _wpn_set("w_muzzle", snappedf(v, 0.001)))
	wpn_nudge = CheckButton.new(); wpn_nudge.text = "Arrow keys nudge the pivot (Shift: x5)"; wpn_box.add_child(wpn_nudge)
	wpn_box.visible = false

func _wpn_sound_row(label: String, key: String) -> OptionButton:
	var h := HBoxContainer.new(); wpn_box.add_child(h)
	var l := Label.new(); l.text = label; l.custom_minimum_size.x = 70; h.add_child(l)
	var ob := OptionButton.new(); ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(ob)
	ob.item_selected.connect(func(i): _wpn_set(key, "" if i == 0 else String(ob.get_item_metadata(i))))
	h.add_child(_btn("Attach...", func(): _wpn_attach(key), "Attach a sound file (.ogg, .wav, .mp3) from the project"))
	h.add_child(_btn("Play", func(): _wpn_play(String(ob.get_item_metadata(ob.selected)) if ob.selected > 0 else ""), "Play an attached sound file (stock sounds are made by the game at run time)"))
	return ob

func _wpn_fill_sounds(ob: OptionButton, cur_v: String, default_name: String) -> void:
	ob.clear()
	ob.add_item("Default (%s)" % default_name); ob.set_item_metadata(0, "")
	var names: Array = STOCK_SOUNDS.duplicate()
	var da := DirAccess.open("res://audio")
	if da != null:
		for f in da.get_files():
			if f.get_extension() in ["ogg", "wav", "mp3"]:
				names.append("res://audio/" + f)
	if cur_v != "" and not cur_v in names:
		names.append(cur_v)
	for n in names:
		ob.add_item(String(n).get_file() if String(n).begins_with("res://") else String(n))
		ob.set_item_metadata(ob.item_count - 1, n)
		if n == cur_v:
			ob.select(ob.item_count - 1)
	if cur_v == "":
		ob.select(0)

func _wpn_attach(key: String) -> void:
	if _seat_ref.is_empty(): return
	_wpn_file_for = key
	var fd := FileDialog.new()
	fd.file_mode = FileDialog.FILE_MODE_OPEN_FILE; fd.access = FileDialog.ACCESS_RESOURCES
	fd.filters = PackedStringArray(["*.ogg, *.wav, *.mp3 ; Sound files"]); fd.current_dir = "res://audio"
	fd.title = "Attach a sound"
	fd.file_selected.connect(func(path):
		_wpn_set(_wpn_file_for, String(path))
		fd.queue_free())
	fd.canceled.connect(func(): fd.queue_free())
	add_child(fd); fd.popup_centered(Vector2i(720, 480))

var _wpn_player: AudioStreamPlayer
func _wpn_play(path: String) -> void:
	if not path.begins_with("res://") or not ResourceLoader.exists(path):
		_msg("Stock sounds are synthesised by the game: attach a file to preview it here")
		return
	if _wpn_player == null:
		_wpn_player = AudioStreamPlayer.new(); add_child(_wpn_player)
	_wpn_player.stream = load(path); _wpn_player.play()

func _wpn_id() -> String:
	if _seat_ref.is_empty(): return ""
	var node = StudioIndex.get_at(idx.json[_seat_ref.json], _seat_ref.keys)
	return String(node.get("id", "")) if node is Dictionary else ""

func _show_weapon() -> void:
	if wpn_box == null: return
	Catalog.ensure()
	var id := _wpn_id()
	var is_w: bool = id != "" and Catalog.parts.has(id) and Parts.def(id).role == "weapon"
	if id != "" and not Catalog.parts.has(id):
		# a library entry the catalog hasn't loaded (added since): go by its base part
		var node = StudioIndex.get_at(idx.json[_seat_ref.json], _seat_ref.keys)
		is_w = node is Dictionary and Catalog.parts.has(String(node.get("base", ""))) and Parts.def(String(node.base)).role == "weapon"
	wpn_box.visible = is_w
	wpn_box.get_parent().get_child(wpn_box.get_index() - 1).visible = is_w   # its heading
	if not is_w: return
	_seat_loading = true
	var st: Dictionary = _seat_stats()
	wpn_type.select(["auto", "bullet", "lobbed"].find(String(st.get("w_ballistics", "auto"))) if String(st.get("w_ballistics", "auto")) in ["auto", "bullet", "lobbed"] else 0)
	var base_lk := WeaponFx.base_look_for(id) if Catalog.parts.has(id) else "tracer"
	wpn_look.clear(); wpn_look.add_item("Default (%s)" % base_lk)
	var lk := String(st.get("w_look", ""))
	for k in WeaponFx.LOOKS.keys():
		wpn_look.add_item(String(k))
		if String(k) == lk: wpn_look.select(wpn_look.item_count - 1)
	if lk == "": wpn_look.select(0)
	var bl: Dictionary = WeaponFx.LOOKS.get(base_lk, WeaponFx.LOOKS.tracer)
	_wpn_fill_sounds(wpn_snd, String(st.get("w_sound", "")), String(bl.get("snd", "gun")))
	_wpn_fill_sounds(wpn_hit, String(st.get("w_hit_sound", "")), String(bl.get("hit", "")))
	var W: Dictionary = Parts.def(id).get("weapon", {}) if Catalog.parts.has(id) else {}
	for key in wpn_stat:
		var sp: SpinBox = wpn_stat[key]
		sp.value = float(st.get(key, 0.0))
		sp.tooltip_text = "0 = the game's value (%s)" % str(snappedf(float(W.get(key.substr(2), 0.0)), 0.01))
	var o = st.get("w_pivot", [0, 0])
	(wpn_piv[0] as SpinBox).value = float(o[0]) if o is Array and o.size() == 2 else 0.0
	(wpn_piv[1] as SpinBox).value = float(o[1]) if o is Array and o.size() == 2 else 0.0
	wpn_muzzle.value = float(st.get("w_muzzle", 0.0))
	_seat_loading = false

func _wpn_set(key: String, v) -> void:
	if _seat_loading or _seat_ref.is_empty(): return
	_seat_stats()
	idx.set_value(_seat_ref.json, _seat_ref.keys + ["stats", key], v)
	_update_title(); _show_meta()
	_msg("Weapon: %s = %s (unsaved: Save changed JSON files)" % [key, str(v)])
	if preview != null and preview_dock.visible: preview.show_asset(cur, idx.refs(cur))
