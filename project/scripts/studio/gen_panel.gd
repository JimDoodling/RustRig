class_name StudioGenPanel
extends HSplitContainer
## The Asset Studio's Generate mode: build a prompt from one of our pipeline's recipes (parts sheet, cabs and bodies,
## people sheet, backdrop layer, foreground sheet, world assets, or your own words), pick any Krea image model and its
## settings, add our own art as style references, see the price, and send it. Pictures land in
## art_source/generated/<recipe>/ with a .json beside each holding the prompt and settings; from the results you can
## open one in the editor, reuse its settings, use it as a reference, key out its background, split a sheet into
## pieces or people, or cut a backdrop layer straight into art/backdrop.
##
## Left: recipe, its fields, model and settings, house style, references. Middle: the prompt (edit it freely), the
## price, Generate, and a large view of the picked result. Right: results and what to do with them.

const RECIPES_PATH := "res://scripts/studio/gen_recipes.json"
const TURBO := "krea/krea-2/medium-turbo"
const REF_PROPS := ["image_style_references", "style_images", "image_urls", "reference_images", "character_reference_images"]
const SKIP_PROPS := ["prompt", "image_url", "mask_url", "styles", "moodboards", "regions", "image_style_references", "style_images", "image_urls", "reference_images", "character_reference_images"]
const MAIN_PROPS := ["aspect_ratio", "resolution", "quality", "creativity", "strength", "width", "height", "seed", "thinking_mode", "background", "mode", "thinking_level"]
## how many items a sheet holds before it gets crowded (our parts-sheet rule)
const SHEET_MAX := {"parts": 20, "bodies": 12, "foreground": 12, "world": 12, "people": 8}
const BILLING_NOTE := "Pictures made here are billed to Krea's API balance (USD), which is separate from your plan's monthly compute units. Top it up at krea.ai/app/api."

var studio                      # the Studio: its look helpers, the open document, the browser, opening files
var krea: KreaClient
var recipes: Array = []
var style := ""
var recipe: Dictionary = {}
var vals := {}                  # recipe field values
var model_id := TURBO
var mparams := {}               # model settings chosen (only these and the required ones are sent)
var refs: Array = []            # absolute paths of reference pictures (for this recipe)
var refs_by_recipe := {}        # recipe id -> its reference pictures, kept while the studio is open
var ref_strength := 0.5
var base_img := ""              # the picture a "base" recipe starts from (image-to-image)
var out_root := ""
var only_recipe := false        # results: just this recipe's

var left_col: VBoxContainer
var recipe_pick: OptionButton
var recipe_about: Label
var fields_box: VBoxContainer
var style_edit: TextEdit
var refs_list: ItemList
var refs_note: Label
var strength_row: HBoxContainer
var strength_val: Label
var model_pick: OptionButton
var model_about: Label
var params_box: VBoxContainer
var more_box: VBoxContainer
var prompt_edit: TextEdit
var hand_note: HBoxContainer
var cost_lbl: Label
var count_spin: SpinBox
var go_btn: Button
var stop_btn: Button
var gen_status: Label
var view_tex: TextureRect
var view_lbl: Label
var results: ItemList
var key_lbl: Label
var after_btns := {}            # name -> Button under the results
var base_box: VBoxContainer
var base_lbl: Label
var base_tex: TextureRect
var theme_refs_btn: Button
var filter_pick: OptionButton
var _pending := -1              # the results tile of the picture being made
var _hand_edited := false
var _setting_prompt := false
var _busy := false
var _post_busy := false
var _post_thread: Thread
var _cancel := {}

func setup(s) -> void:
	studio = s
	krea = KreaClient.new(); add_child(krea)
	krea.status.connect(func(t): _status(t))
	out_root = ProjectSettings.globalize_path("res://").path_join("../art_source/generated").simplify_path()
	var d = JSON.parse_string(FileAccess.get_file_as_string(RECIPES_PATH))
	recipes = d.recipes if d is Dictionary else []
	style = String(studio.cfg.get_value("gen", "style", d.get("style", "") if d is Dictionary else ""))
	_build()
	_pick_recipe(int(studio.cfg.get_value("gen", "recipe", 0)))
	_scan_results()
	_update_key_note()
	_sync_after()
	get_window().files_dropped.connect(_on_files_dropped)

## pictures dragged in from Explorer: the base picture of a base recipe that has none yet, else style references
func _on_files_dropped(files: PackedStringArray) -> void:
	if not is_visible_in_tree() or _busy: return
	var n := 0
	for f in files:
		if not f.get_extension().to_lower() in ["png", "jpg", "jpeg", "webp"]: continue
		if recipe.get("base", false) and base_img == "": _set_base(f)
		else: _add_ref(f)
		n += 1
	if n == 0: _status("Only PNG, JPG and WEBP pictures can be dropped here")

func _exit_tree() -> void:
	if _post_thread != null and _post_thread.is_started(): _post_thread.wait_to_finish()

## Ctrl+Enter generates, Esc stops
func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not (e is InputEventKey) or not e.pressed or e.echo: return
	if e.keycode in [KEY_ENTER, KEY_KP_ENTER] and e.ctrl_pressed:
		_generate(); get_viewport().set_input_as_handled()
	elif e.keycode == KEY_ESCAPE and _busy:
		_cancel["stop"] = true; _status("Stopping..."); get_viewport().set_input_as_handled()

# ---------------- layout ----------------
func _build() -> void:
	# left: what to make
	var lsc := ScrollContainer.new(); lsc.custom_minimum_size.x = 380; lsc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; add_child(lsc)
	left_col = VBoxContainer.new(); left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL; lsc.add_child(left_col)
	var left := left_col
	var rb: VBoxContainer = studio._section(left, "Recipe", "Our pipeline's ways of making each kind of art. Edit scripts/studio/gen_recipes.json to change or add recipes.")
	recipe_pick = OptionButton.new()
	for r in recipes: recipe_pick.add_item(String(r.name))
	recipe_pick.item_selected.connect(_pick_recipe); rb.add_child(recipe_pick)
	recipe_about = studio._caption("", studio.C_DIM, 13, true); rb.add_child(recipe_about)
	fields_box = VBoxContainer.new(); rb.add_child(fields_box)
	base_box = studio._section(left, "Base picture", "The picture this recipe starts from. Strength (under Model): low keeps more of it, 1 ignores it.")
	var bh := HBoxContainer.new(); base_box.add_child(bh)
	base_tex = TextureRect.new(); base_tex.custom_minimum_size = Vector2(96, 64); base_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; bh.add_child(base_tex)
	base_lbl = studio._caption("None yet: pick one, or drop a file on the window.", studio.C_DIM, 13, true); base_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bh.add_child(base_lbl)
	var bb := HFlowContainer.new(); base_box.add_child(bb)
	bb.add_child(studio._btn("Picked result", func():
		if _selected_result() != "": _set_base(_selected_result())
		else: _status("Pick a result first"), "The picture picked in Results"))
	bb.add_child(studio._btn("Open image", func():
		if studio.doc != null and studio.doc.path != "": _set_base(studio.doc.path)
		else: _status("No saved image is open in the editor"), "The image open in the editor"))
	bb.add_child(studio._btn("File...", func(): studio._pick_file(FileDialog.FILE_MODE_OPEN_FILE, ["*.png", "*.jpg", "*.jpeg", "*.webp"], func(p): _set_base(p))))
	bb.add_child(studio._btn("Clear", func(): _set_base("")))
	var base_gap: Control = base_box.get_parent().get_child(base_box.get_index() - 2)
	var base_title: Control = base_box.get_parent().get_child(base_box.get_index() - 1)
	base_box.set_meta("head", [base_gap, base_title])

	var mb: VBoxContainer = studio._section(left, "Model", "Every Krea image model, with its USD price per picture from Krea's own API spec.")
	var mh := HBoxContainer.new(); mb.add_child(mh)
	model_pick = OptionButton.new(); model_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL; model_pick.fit_to_longest_item = false
	model_pick.item_selected.connect(func(i): _pick_model(String(model_pick.get_item_metadata(i)))); mh.add_child(model_pick)
	mh.add_child(studio._btn("↻", _refresh_models, "Fetch Krea's current model list and prices"))
	model_about = studio._caption("", studio.C_DIM, 13, true); mb.add_child(model_about)
	params_box = VBoxContainer.new(); mb.add_child(params_box)
	var more_btn: Button = studio._btn("More settings ▸", func(): pass)
	more_box = VBoxContainer.new(); more_box.visible = false
	more_btn.pressed.connect(func(): more_box.visible = not more_box.visible; more_btn.text = "More settings ▾" if more_box.visible else "More settings ▸")
	mb.add_child(more_btn); mb.add_child(more_box)

	var sb: VBoxContainer = studio._section(left, "House style", "The style words that go into every recipe as {style}, so everything matches. Saved for next time.")
	style_edit = TextEdit.new(); style_edit.text = style; style_edit.custom_minimum_size.y = 60; style_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	style_edit.scroll_fit_content_height = true
	style_edit.text_changed.connect(func(): style = style_edit.text; studio.cfg.set_value("gen", "style", style); studio.cfg.save(studio.CFG_PATH); _rebuild_prompt())
	sb.add_child(style_edit)

	var fb: VBoxContainer = studio._section(left, "Style references", "Our own art sent with the prompt so the model matches it (each is uploaded to Krea once). Each recipe keeps its own. Models that take no references ignore them.")
	refs_list = ItemList.new(); refs_list.custom_minimum_size.y = 96; refs_list.max_columns = 0; refs_list.icon_mode = ItemList.ICON_MODE_TOP
	refs_list.fixed_icon_size = Vector2i(64, 64); refs_list.fixed_column_width = 92; refs_list.select_mode = ItemList.SELECT_MULTI; fb.add_child(refs_list)
	refs_list.gui_input.connect(func(e):
		if e is InputEventKey and e.pressed and e.keycode == KEY_DELETE: _remove_refs())
	var rr := HFlowContainer.new(); fb.add_child(rr)
	rr.add_child(studio._btn("Add open image", func():
		if studio.doc != null and studio.doc.path != "": _add_ref(studio.doc.path)
		else: _status("No saved image is open in the editor"), "The image open in the editor"))
	rr.add_child(studio._btn("Add browser picks", func():
		var picks: Array = studio._selected_images()
		if picks.is_empty(): _status("Nothing is selected in Browse")
		for f in picks: _add_ref(f.abs), "The images selected in Browse"))
	rr.add_child(studio._btn("Add file...", func(): studio._pick_file(FileDialog.FILE_MODE_OPEN_FILE, ["*.png", "*.jpg", "*.jpeg", "*.webp"], func(p): _add_ref(p))))
	rr.add_child(studio._btn("Remove", _remove_refs, "Remove the selected references (Delete)"))
	theme_refs_btn = studio._btn("Add this theme's layers", _add_theme_refs, "The theme's layers already in art/backdrop, so a new layer matches them (references cost a little more each)")
	rr.add_child(theme_refs_btn)
	strength_row = HBoxContainer.new(); fb.add_child(strength_row)
	strength_row.add_child(studio._caption("Strength", studio.C_DIM, 13))
	var ss := HSlider.new(); ss.min_value = 0.05; ss.max_value = 1.0; ss.step = 0.05; ss.value = ref_strength; ss.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ss.tooltip_text = "How strongly the references steer the style"
	strength_val = studio._caption("%.2f" % ref_strength, studio.C_DIM, 13)
	ss.value_changed.connect(func(v): ref_strength = v; strength_val.text = "%.2f" % v); strength_row.add_child(ss)
	strength_row.add_child(strength_val)
	refs_note = studio._caption("", studio.C_FAINT, 12, true); fb.add_child(refs_note)
	_fill_models()

	# middle: the prompt, the button, and a big view of the picked result
	var mid := VBoxContainer.new(); mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL; mid.custom_minimum_size.x = 420
	var mid_split := HSplitContainer.new(); mid_split.size_flags_horizontal = Control.SIZE_EXPAND_FILL; add_child(mid_split)
	mid_split.add_child(mid)
	var pb: VBoxContainer = studio._section(mid, "Prompt", "Built from the recipe as you fill it in. Edit it freely; Rebuild puts the recipe's version back.")
	prompt_edit = TextEdit.new(); prompt_edit.custom_minimum_size.y = 190; prompt_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	prompt_edit.add_theme_font_size_override("font_size", 15)
	prompt_edit.text_changed.connect(func():
		if _setting_prompt: return
		_hand_edited = true; hand_note.visible = true)
	pb.add_child(prompt_edit)
	hand_note = HBoxContainer.new(); hand_note.visible = false; pb.add_child(hand_note)
	hand_note.add_child(studio._caption("Edited by hand: recipe changes won't overwrite it.", studio.C_ACCENT, 13))
	hand_note.add_child(studio._btn("Rebuild from recipe", func():
		studio._confirm("Throw away your edits to the prompt and rebuild it from the recipe?", func():
			_hand_edited = false; hand_note.visible = false; _rebuild_prompt())))
	var gb := HBoxContainer.new(); mid.add_child(gb)
	gb.add_child(studio._caption("Pictures", studio.C_DIM, 14))
	count_spin = SpinBox.new(); count_spin.min_value = 1; count_spin.max_value = 12; count_spin.value = 1; count_spin.custom_minimum_size.x = 80
	count_spin.tooltip_text = "How many pictures (one request each)"
	count_spin.value_changed.connect(func(_v): _update_cost()); gb.add_child(count_spin)
	go_btn = studio._btn("Generate", _generate, "Send it to Krea (Ctrl+Enter)", true); go_btn.custom_minimum_size = Vector2(190, 36); gb.add_child(go_btn)
	stop_btn = studio._btn("Stop", func(): _cancel["stop"] = true; _status("Stopping..."), "Cancel the pictures still waiting (Esc). Cancelled ones aren't billed.", false, true)
	stop_btn.visible = false; gb.add_child(stop_btn)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; gb.add_child(sp)
	gb.add_child(studio._btn("API key...", _ask_key, "Your Krea API key and where to get one"))
	cost_lbl = studio._caption("", studio.C_TEXT, 14, true); mid.add_child(cost_lbl)
	cost_lbl.tooltip_text = BILLING_NOTE; cost_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
	key_lbl = studio._caption("", studio.C_FAINT, 12, true); mid.add_child(key_lbl)
	gen_status = studio._caption("", studio.C_ACCENT, 14, true); mid.add_child(gen_status)
	view_tex = TextureRect.new(); view_tex.size_flags_vertical = Control.SIZE_EXPAND_FILL; view_tex.custom_minimum_size.y = 120
	view_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; view_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mid.add_child(view_tex)
	view_lbl = studio._caption("", studio.C_DIM, 13, true); mid.add_child(view_lbl)

	# right: results
	var right := VBoxContainer.new(); right.custom_minimum_size.x = 400; mid_split.add_child(right)
	var resb: VBoxContainer = studio._section(right, "Results", "Pictures made here (newest first), from art_source/generated. Double-click opens one in the editor.")
	resb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	filter_pick = OptionButton.new(); filter_pick.add_item("All recipes"); filter_pick.add_item("This recipe only")
	filter_pick.item_selected.connect(func(i): only_recipe = i == 1; _scan_results(); _sync_after()); resb.add_child(filter_pick)
	results = ItemList.new(); results.size_flags_vertical = Control.SIZE_EXPAND_FILL; results.max_columns = 0; results.icon_mode = ItemList.ICON_MODE_TOP
	results.fixed_icon_size = Vector2i(170, 110); results.fixed_column_width = 180; results.max_text_lines = 2; results.same_column_width = true
	results.item_activated.connect(func(i): studio._open_path(String(results.get_item_metadata(i))))
	results.item_selected.connect(func(_i): _sync_after())
	resb.add_child(results)
	var ra := HFlowContainer.new(); resb.add_child(ra)
	var add := func(key: String, text: String, cb: Callable, tip: String):
		var b: Button = studio._btn(text, func(): _with_result(cb), tip); ra.add_child(b); after_btns[key] = b
	add.call("open", "Open", func(p): studio._open_path(p), "Open in the editor")
	add.call("reuse", "Reuse settings", _reuse, "Load this picture's recipe, prompt, model and settings")
	add.call("ref", "Use as reference", _add_ref, "Add it to this recipe's style references")
	add.call("folder", "Show in folder", func(p): OS.shell_open(p.get_base_dir()), "Open its folder")
	add.call("key", "Key out background", _post_key, "Make the white or magenta background transparent (tools/art_pipeline/backdrop_cut.py --keep): <name>_keyed.png. On a Cabs and bodies sheet only the background reaching the edge goes, so the white windows stay.")
	add.call("pieces", "Split pieces", func(p): _post_split(p, false), "Key out, then one PNG per separate piece (sheet_split.py + piece_clean.py) in <name>_pieces/")
	add.call("people", "Split people", func(p): _post_split(p, true), "Key out, then one PNG per figure, grouped by character (people_split.py) in <name>_people/")
	add.call("backdrop", "Cut & install backdrop", _post_backdrop, "Cut this layer (backdrop_cut.py; a mauve far layer is hue-fixed) into art/backdrop/<theme>_<layer>.png")

# ---------------- recipe ----------------
func _pick_recipe(i: int) -> void:
	if recipes.is_empty(): return
	i = clampi(i, 0, recipes.size() - 1)
	if not recipe.is_empty(): refs_by_recipe[String(recipe.get("id", ""))] = refs
	recipe = recipes[i]; recipe_pick.select(i)
	refs = (refs_by_recipe.get(String(recipe.get("id", "")), []) as Array).duplicate()
	studio.cfg.set_value("gen", "recipe", i); studio.cfg.save(studio.CFG_PATH)
	recipe_about.text = String(recipe.get("about", ""))
	if gen_status: gen_status.text = ""
	vals = {}
	for c in fields_box.get_children(): c.queue_free()
	for f in recipe.get("fields", []):
		vals[f.key] = f.get("default", "")
		var l: Label = studio._caption(String(f.label), studio.C_DIM, 13); fields_box.add_child(l)
		match String(f.get("kind", "text")):
			"list":
				var te := TextEdit.new(); te.text = String(vals[f.key]); te.custom_minimum_size.y = 60; te.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
				te.scroll_fit_content_height = true
				var base := String(f.label)
				var count := func():
					if f.key != "items": return
					var n := _items().size()
					var mx := int(SHEET_MAX.get(String(recipe.get("id", "")), 0))
					l.text = "%s  ·  %d%s" % [base, n, ("   (more than %d gets crowded: make two sheets)" % mx) if mx > 0 and n > mx else ""]
					l.add_theme_color_override("font_color", studio.C_DANGER if mx > 0 and n > mx else studio.C_DIM)
				te.text_changed.connect(func(): vals[f.key] = te.text; count.call(); _rebuild_prompt()); fields_box.add_child(te)
				count.call()
			"choice":
				var ob := OptionButton.new()
				for o in f.options: ob.add_item(String(o))
				ob.select(maxi(0, f.options.find(vals[f.key])))
				ob.item_selected.connect(func(k): vals[f.key] = f.options[k]; _rebuild_prompt()); fields_box.add_child(ob)
			_:
				var le := LineEdit.new(); le.text = String(vals[f.key])
				le.text_changed.connect(func(t): vals[f.key] = t; _rebuild_prompt()); fields_box.add_child(le)
	# the recipe's model and settings
	mparams = (recipe.get("params", {}) as Dictionary).duplicate()
	_hand_edited = false; hand_note.visible = false
	_pick_model(String(recipe.get("model", TURBO)))
	_show_refs()
	var has_base: bool = recipe.get("base", false)
	base_box.visible = has_base
	for c in base_box.get_meta("head", []): c.visible = has_base
	theme_refs_btn.visible = String(recipe.get("id", "")) == "backdrop"
	if only_recipe and results != null: _scan_results(); _sync_after()
	_rebuild_prompt()

func _set_base(p: String) -> void:
	base_img = p
	var im := Image.load_from_file(p) if p != "" else null
	base_tex.texture = ImageTexture.create_from_image(im) if im != null and not im.is_empty() else null
	base_lbl.text = p.get_file() if p != "" else "None yet: pick one, or drop a file on the window."
	base_lbl.tooltip_text = p
	_update_cost()

## the backdrop theme's layers already installed, as references
func _add_theme_refs() -> void:
	var theme := String(vals.get("theme", ""))
	var n := 0
	for ln in SkyView.LAYERS:
		var f := ProjectSettings.globalize_path("res://art/backdrop/%s_%s.png" % [theme, ln])
		if FileAccess.file_exists(f) and not refs.has(f): _add_ref(f); n += 1
	_status("Added %d of %s's layers as references" % [n, theme] if n > 0 else "No layers of \"%s\" in art/backdrop yet" % theme)

## the recipe's items, one a line, without a full stop at the end
func _items() -> Array:
	var items: Array = []
	for line in String(vals.get("items", "")).split("\n"):
		var t := line.strip_edges().trim_suffix(".").trim_suffix(";").strip_edges()
		if t != "": items.append(t)
	return items

## the prompt the recipe makes from the fields
func build_prompt() -> String:
	var t := String(recipe.get("template", "{prompt}"))
	if recipe.has("templates"):
		t = String(recipe.templates.get(String(vals.get("layer", "far")), t))
	var items := _items()
	# no (1) (2) numbering: numbers in a prompt get drawn
	var sub := {"count": str(items.size()), "items_numbered": "; ".join(items), "items": ", ".join(items), "style": style.strip_edges().trim_suffix(".")}
	for k in vals: if not sub.has(k): sub[k] = String(vals[k]).strip_edges()
	var extra := String(sub.get("extra", ""))
	if extra != "" and not extra.ends_with("."): sub["extra"] = extra + "."
	for k in sub: t = t.replace("{%s}" % k, String(sub[k]))
	while t.contains("  "): t = t.replace("  ", " ")
	t = t.replace(" .", ".").replace(" ,", ",").replace(".,", ",").replace(",,", ",").replace(", .", ".")
	while t.contains(".."): t = t.replace("..", ".")
	return _sentence_case(t.strip_edges())

## a capital letter at the start and after every full stop
static func _sentence_case(t: String) -> String:
	var out := ""
	var up := true
	for i in t.length():
		var ch := t[i]
		if up and ch != " ":
			ch = ch.to_upper(); up = false
		out += ch
		if t[i] == "." and i + 1 < t.length() and t[i + 1] == " ": up = true
	return out

func _rebuild_prompt() -> void:
	if _hand_edited or prompt_edit == null: return
	_setting_prompt = true
	prompt_edit.text = build_prompt()
	_setting_prompt = false
	_update_cost()

# ---------------- references ----------------
func _add_ref(p: String) -> void:
	if p == "" or refs.has(p): return
	refs.append(p); _show_refs()

func _remove_refs() -> void:
	var sel := refs_list.get_selected_items(); sel.reverse()
	for i in sel: refs.remove_at(i)
	_show_refs()

func _show_refs() -> void:
	refs_list.clear()
	for p in refs:
		var i := refs_list.add_item(String(p).get_file().get_basename().left(18))
		refs_list.set_item_tooltip(i, p)
		var im := Image.load_from_file(p)
		if im != null and not im.is_empty():
			var s := 64.0 / maxf(im.get_width(), im.get_height()); im.resize(maxi(1, int(im.get_width() * s)), maxi(1, int(im.get_height() * s)))
			refs_list.set_item_icon(i, ImageTexture.create_from_image(im))
	strength_row.visible = not refs.is_empty()
	_update_cost()

## which request field the references go in for this model, and how many it takes
func _ref_prop() -> Array:
	var m := krea.model(model_id)
	var props: Dictionary = m.get("properties", {})
	for k in REF_PROPS:
		if props.has(k): return [k, int(props[k].get("maxItems", 10))]
	return ["", 0]

# ---------------- models ----------------
func _fill_models() -> void:
	model_pick.clear()
	var ms: Array = krea.models.duplicate()
	ms.sort_custom(func(a, b):
		if a.id == TURBO or b.id == TURBO: return a.id == TURBO
		return String(a.name) < String(b.name))
	for m in ms:
		var p := KreaClient.price(m, {}, 0)
		var tag := ("  ·  %s%s" % ["from " if p[1] else "", usd(p[0])]) if p[0] >= 0 else ""
		model_pick.add_item("%s%s" % [m.name, tag])
		model_pick.set_item_metadata(model_pick.item_count - 1, m.id)
		model_pick.set_item_tooltip(model_pick.item_count - 1, "%s\n%s" % [m.id, m.description])

func _refresh_models() -> void:
	var err := await krea.refresh_models()
	_fill_models(); _pick_model(model_id)
	_status(err if err != "" else "Model list updated: %d image models" % krea.models.size())

func _pick_model(id: String) -> void:
	if krea.model(id).is_empty(): id = TURBO
	model_id = id
	for i in model_pick.item_count:
		if model_pick.get_item_metadata(i) == id: model_pick.select(i)
	var m := krea.model(id)
	model_about.text = "%s\n%s" % [m.get("description", ""), id]
	_build_params(m)
	_update_cost()

## a value the model accepts for a numeric setting: within its range, whole when it must be
static func _fit_num(pr: Dictionary, v: float, whole := false) -> Variant:
	if pr.has("minimum"): v = maxf(v, float(pr.minimum))
	if pr.has("maximum"): v = minf(v, float(pr.maximum))
	var t = pr.get("type", "number")
	if whole or (t is String and t == "integer") or (t is Array and "integer" in t): return int(v)
	return v

## a control for every setting the model takes (from its schema): lists for choices, ticks, numbers, text
func _build_params(m: Dictionary) -> void:
	for c in params_box.get_children(): c.queue_free()
	for c in more_box.get_children(): c.queue_free()
	var props: Dictionary = m.get("properties", {})
	var req: Array = m.get("required", [])
	# keep what still applies; fit the aspect ratio to the model; drop choices it doesn't offer; fill in required settings
	var keep := {}
	for k in mparams:
		if props.has(k): keep[k] = mparams[k]
	if mparams.has("aspect_ratio") and props.has("aspect_ratio") and props.aspect_ratio.has("enum"):
		keep["aspect_ratio"] = _nearest_ratio(String(mparams.aspect_ratio), props.aspect_ratio.enum)
	for k in keep.keys():
		var pr: Dictionary = props[k]
		if pr.has("enum") and not pr.enum.has(keep[k]):
			keep.erase(k)          # a required one is put back from its default just below
	var want_ratio := String(mparams.get("aspect_ratio", recipe.get("params", {}).get("aspect_ratio", "16:9")))
	if (props.has("width") and not props.has("aspect_ratio")) or ("width" in req and not keep.has("width")):
		var wh := _wh_for(want_ratio)
		# keep the ratio when the model's size limit is smaller than our 1536
		var lim := INF
		for k in ["width", "height"]:
			if props.has(k) and props[k].has("maximum"): lim = minf(lim, float(props[k].maximum))
		if lim < 1536.0:
			var sc := lim / 1536.0
			wh = Vector2i(int(floor(wh.x * sc / 16.0)) * 16, int(floor(wh.y * sc / 16.0)) * 16)
		if props.has("width"): keep["width"] = _fit_num(props.width, float(keep.get("width", wh.x)), true)
		if props.has("height"): keep["height"] = _fit_num(props.height, float(keep.get("height", wh.y)), true)
	for k in req:
		if k in SKIP_PROPS or keep.has(k): continue
		var pr: Dictionary = props[k]
		if pr.has("enum"): keep[k] = pr.get("default", pr.enum[0])
		elif pr.has("default"): keep[k] = pr.default
	mparams = keep
	var keys: Array = props.keys()
	keys.sort_custom(func(a, b):
		var ia := MAIN_PROPS.find(a); var ib := MAIN_PROPS.find(b)
		return (ia if ia >= 0 else 99) < (ib if ib >= 0 else 99))
	for k in keys:
		if k in SKIP_PROPS: continue
		var pr: Dictionary = props[k]
		var box: VBoxContainer = params_box if (k in MAIN_PROPS or k in req) else more_box
		var h := HBoxContainer.new(); box.add_child(h)
		var l: Label = studio._caption(String(k).replace("_", " ").capitalize() + ("" if not k in req else " *"), studio.C_DIM, 13)
		l.custom_minimum_size.x = 130; l.tooltip_text = String(pr.get("description", k)); l.mouse_filter = Control.MOUSE_FILTER_STOP; h.add_child(l)
		var t = pr.get("type", "string")
		if pr.has("enum"):
			var ob := OptionButton.new(); ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ob.tooltip_text = l.tooltip_text
			if not k in req: ob.add_item("(model default%s)" % ((": " + str(pr.default)) if pr.has("default") else ""))
			for o in pr.enum: ob.add_item(str(o))
			var cur = mparams.get(k, null)
			ob.select(maxi(0, pr.enum.find(cur)) + (0 if k in req else 1) if cur != null else 0)
			ob.item_selected.connect(func(i):
				var off := 0 if k in req else 1
				if i - off < 0: mparams.erase(k)
				else: mparams[k] = pr.enum[i - off]
				_update_cost())
			h.add_child(ob)
		elif t is String and t == "boolean":
			h.add_child(studio._check("", bool(mparams.get(k, pr.get("default", false))), func(on): mparams[k] = on))
		elif (t is String and t in ["integer", "number"]) or (t is Array and ("number" in t or "integer" in t)):
			var le := LineEdit.new(); le.size_flags_horizontal = Control.SIZE_EXPAND_FILL; le.tooltip_text = l.tooltip_text
			le.placeholder_text = ("random" if k == "seed" else "default %s" % str(pr.get("default", ""))) + ("   (%s to %s)" % [str(pr.minimum), str(pr.maximum)] if pr.has("minimum") and pr.has("maximum") else "")
			le.text = str(mparams[k]) if mparams.has(k) else ""
			le.text_changed.connect(func(tx):
				if tx.strip_edges() == "": mparams.erase(k)
				elif tx.is_valid_float(): mparams[k] = _fit_num(pr, float(tx), k in ["width", "height", "seed"])
				_update_cost())
			h.add_child(le)
		else:
			var le := LineEdit.new(); le.size_flags_horizontal = Control.SIZE_EXPAND_FILL; le.text = str(mparams.get(k, "")); le.tooltip_text = l.tooltip_text
			le.text_changed.connect(func(tx): if tx == "": mparams.erase(k) else: mparams[k] = tx)
			h.add_child(le)

static func usd(x: float) -> String:
	var t := "%.4f" % x
	while t.ends_with("0") and t.length() > 4: t = t.left(t.length() - 1)
	return "$" + t

static func _ratio(s: String) -> float:
	var p := s.split(":")
	return float(p[0]) / maxf(0.001, float(p[1])) if p.size() == 2 else 1.0

static func _nearest_ratio(want: String, options: Array) -> String:
	var best := String(options[0]); var bd := INF
	for o in options:
		var d := absf(log(_ratio(String(o))) - log(_ratio(want)))
		if d < bd: bd = d; best = String(o)
	return best

static func _wh_for(ratio: String) -> Vector2i:
	var r := _ratio(ratio)
	if r >= 1.0: return Vector2i(1536, int(round(1536.0 / r / 16.0)) * 16)
	return Vector2i(int(round(1536.0 * r / 16.0)) * 16, 1536)

# ---------------- price ----------------
func _price_one() -> Array:
	var nref := mini(refs.size(), _ref_prop()[1]) if _ref_prop()[0] != "" else 0
	var pp := mparams.duplicate()
	if _sends_base(): pp["image_url"] = "x"
	return KreaClient.price(krea.model(model_id), pp, nref)

## a base picture is set, the recipe uses one, and the model can start from a picture
func _sends_base() -> bool:
	return base_img != "" and recipe.get("base", false) and krea.model(model_id).get("properties", {}).has("image_url")

## "Krea 2 Turbo · 1K · 16:9": the model and the settings that set the price and shape
func _model_line() -> String:
	var bits: Array = [String(krea.model(model_id).get("name", model_id))]
	for k in ["resolution", "quality", "aspect_ratio"]:
		if mparams.has(k): bits.append(str(mparams[k]))
	if mparams.has("width") and mparams.has("height"): bits.append("%s×%s" % [mparams.width, mparams.height])
	return "  ·  ".join(bits)

func _update_cost() -> void:
	if cost_lbl == null: return
	var p := _price_one()
	var n := int(count_spin.value) if count_spin else 1
	var rp := _ref_prop()
	if refs_note:
		if refs.is_empty(): refs_note.text = ""
		elif rp[0] == "": refs_note.text = "This model takes no reference images: they won't be sent."
		else: refs_note.text = "%d of %d will be sent, as %s." % [mini(refs.size(), rp[1]), refs.size(), rp[0]]
	if base_lbl and recipe.get("base", false) and base_img != "":
		base_lbl.text = base_img.get_file() + ("" if _sends_base() else "\nThis model can't start from a picture: pick another (Krea 2, Flux dev, Seededit...).")
	var line := _model_line()
	if p[0] < 0:
		cost_lbl.text = "%s\n%d picture(s): Krea's spec gives no price for this model (check krea.ai/app/api/pricing)." % [line, n]
		if go_btn: go_btn.text = "Generate"
	else:
		var turbo_p: float = KreaClient.price(krea.model(TURBO), {"resolution": "1K"}, 0)[0]
		cost_lbl.text = "%s\n%d × %s%s = %s%s" % [line, n, "from " if p[1] else "", usd(p[0]), usd(p[0] * n),
			("   (%.0f× Turbo)" % (p[0] / turbo_p)) if turbo_p > 0 and p[0] > turbo_p * 1.5 else ""]
		if go_btn: go_btn.text = "Generate  ·  %s" % usd(p[0] * n)
	var un := krea.month_unpriced()
	cost_lbl.text += "\nThis month here: %s of API balance%s  (hover for billing)" % [usd(krea.month_spend()), (", plus %d unpriced" % un) if un > 0 else ""]

func _update_key_note() -> void:
	key_lbl.text = "API key set." if krea.has_key() else "No API key yet: press API key... to add yours."

# ---------------- generating ----------------
## the request body for one picture (prompt, the model's settings, references as uploaded URLs)
func request_body(ref_urls: Array, base_url := "") -> Dictionary:
	var body := {"prompt": prompt_edit.text.strip_edges()}
	for k in mparams: body[k] = mparams[k]
	if base_url != "": body["image_url"] = base_url
	elif body.has("strength") and not recipe.get("base", false): body.erase("strength")      # only means something with a base picture
	var rp := _ref_prop()
	if rp[0] != "" and not ref_urls.is_empty():
		var props: Dictionary = krea.model(model_id).properties
		var items: Dictionary = props[rp[0]].get("items", {})
		var arr: Array = []
		for u in ref_urls.slice(0, rp[1]):
			if String(items.get("type", "string")) == "object":
				var o := {"url": u}
				var ip: Dictionary = items.get("properties", {})
				if ip.has("strength"):
					var hi := float(ip.strength.get("maximum", 1.0))
					o["strength"] = snappedf(ref_strength * (2.0 if hi > 1.5 else 1.0), 0.01)
				if ip.has("tag"): o["tag"] = "ref%d" % (arr.size() + 1)
				arr.append(o)
			else:
				arr.append(u)
		body[rp[0]] = arr
	# a backdrop theme keeps one seed, so its far, mid and near layers match
	var props2: Dictionary = krea.model(model_id).get("properties", {})
	if String(recipe.get("id", "")) == "backdrop" and props2.has("seed") and not body.has("seed"):
		var key := "seed_" + String(vals.get("theme", "x"))
		var sd := int(studio.cfg.get_value("gen", key, -1))
		if sd < 0:
			sd = int(_fit_num(props2.seed, float(randi() % 2000000000), true))
			studio.cfg.set_value("gen", key, sd); studio.cfg.save(studio.CFG_PATH)
		body["seed"] = sd
	return body

func _generate() -> void:
	if _busy: return
	if prompt_edit.text.strip_edges().length() < 3:
		_status("Write a prompt first"); return
	if not krea.has_key():
		_ask_key(); return
	var n := int(count_spin.value)
	var p := _price_one()
	var total: float = maxf(0.0, p[0]) * n
	# anything but a few Turbo pictures asks first, with the price
	if model_id != TURBO or p[0] < 0 or total > 0.1:
		var msg := "Generate %d picture(s) with %s?\n\n%s\n\n%s" % [n, _model_line(),
			("Price: %s%s each, %s in all." % ["from " if p[1] else "", usd(p[0]), usd(total)]) if p[0] >= 0 else "Krea's spec gives no price for this model: check krea.ai/app/api/pricing first.",
			BILLING_NOTE]
		studio._confirm(msg, func(): _run(n, p[0]))
	else:
		_run(n, p[0])

## grey out the settings while pictures are being made (the run uses what was set when it started)
func _lock(on: bool) -> void:
	go_btn.disabled = on; stop_btn.visible = on; count_spin.editable = not on
	# nothing that changes the recipe, prompt or results list while a run reads them
	prompt_edit.editable = not on; filter_pick.disabled = on
	for k in ["reuse", "ref"]: after_btns[k].disabled = on or after_btns[k].disabled
	left_col.modulate.a = 0.55 if on else 1.0
	var stack: Array = [left_col]
	while not stack.is_empty():
		var c: Node = stack.pop_back()
		if c is BaseButton: c.disabled = on
		elif c is LineEdit or c is TextEdit: c.editable = not on
		elif c is Slider: c.editable = not on
		elif c is ItemList: c.mouse_filter = Control.MOUSE_FILTER_IGNORE if on else Control.MOUSE_FILTER_STOP
		stack.append_array(c.get_children())

func _run(n: int, each: float) -> void:
	if _busy: return
	_busy = true; _cancel = {}
	var cancel := _cancel
	_lock(true)
	# everything this run needs, taken now: changing the panel meanwhile can't mix two runs up
	var run := {"model": model_id, "recipe": String(recipe.get("id", "custom")), "fields": vals.duplicate(), "style": style,
		"refs": refs.duplicate(), "slug": _slug()}
	var rp := _ref_prop()
	var ref_urls: Array = []
	var errs: Array = []
	if rp[0] != "":
		for path in run.refs.slice(0, rp[1]):
			if cancel.get("stop", false): break
			var u := await krea.upload(path)
			if u == "":
				errs.append("could not upload the reference %s, so nothing was sent" % String(path).get_file()); break
			ref_urls.append(u)
	var base_url := ""
	if errs.is_empty() and recipe.get("base", false):
		if not _sends_base():
			errs.append("set a base picture (and a model that can start from one) first")
		else:
			base_url = await krea.upload(base_img)
			if base_url == "": errs.append("could not upload the base picture %s, so nothing was sent" % base_img.get_file())
	run["base"] = base_img if base_url != "" else ""
	var body := request_body(ref_urls, base_url)
	var stamp := Time.get_datetime_string_from_system().replace(":", "").replace("-", "").replace("T", "_")
	var dir := out_root.path_join(run.recipe)
	var made := 0
	var failed := 0
	var stopped := 0
	for k in n:
		if not errs.is_empty(): break
		if cancel.get("stop", false):
			stopped += n - k; break
		_status("Picture %d of %d: sending..." % [k + 1, n]); _pending_tile("Picture %d of %d\nsending..." % [k + 1, n])
		# a fixed theme seed would give n copies of one picture: the others step it on
		var b := body.duplicate()
		if k > 0 and b.has("seed"): b["seed"] = int(b.seed) + k
		var sent := await krea.submit(run.model, b, cancel)
		if sent.has("error"):
			if sent.error == "stopped": stopped += n - k
			else: errs.append(sent.error); failed += n - k
			break
		_status("Picture %d of %d: waiting for Krea..." % [k + 1, n]); _pending_tile("Picture %d of %d\nKrea is painting..." % [k + 1, n])
		var job := await krea.poll_job(sent.job_id, cancel)
		if job.has("error") and not job.has("status"):
			errs.append(String(job.error)); failed += 1; continue
		if job.get("unsure", false):
			errs.append("lost touch with job %s: it may still have been made and billed" % String(sent.job_id)); failed += 1; continue
		if String(job.get("status", "")) != "completed":
			if job.get("status") == "cancelled" and not job.get("timed_out", false): stopped += 1
			else: errs.append(KreaClient.job_error(job)); failed += 1
			continue
		krea.log_spend(run.model, each)
		var urls := KreaClient.result_urls(job)
		for ui in urls.size():
			var name := "%s_%s%s.png" % [stamp, run.slug, "_%d" % (made + 1) if n > 1 or urls.size() > 1 else ""]
			var dest := dir.path_join(name)
			var dup := 2
			while FileAccess.file_exists(dest):
				dest = dir.path_join(name.get_basename() + "_%d.png" % dup); dup += 1
			_status("Picture %d of %d: downloading..." % [k + 1, n]); _pending_tile("Picture %d of %d\ndownloading..." % [k + 1, n])
			var got := await krea.download(urls[ui], dest)
			_pending_tile("")
			if got:
				made += 1
				_write_sidecar(dest, b, String(job.get("job_id", sent.job_id)), each, run)
				_add_result(dest, true)
			else:
				errs.append("could not download a finished picture (it was billed; job %s)" % String(sent.job_id)); failed += 1
	_pending_tile("")
	_busy = false
	_lock(false)
	_sync_after()
	_update_cost()
	var msg := "%d of %d made in art_source/generated/%s" % [made, n, run.recipe]
	if stopped > 0: msg += ", %d stopped" % stopped
	if failed > 0 or not errs.is_empty(): msg += ", %d failed: %s" % [maxi(failed, 1), errs[0] if not errs.is_empty() else "?"]
	if errs.size() > 1: msg += " (and %d more problems)" % (errs.size() - 1)
	_status(msg)
	if made > 0: studio._rescan()

## a tile at the top of the results while a picture is on its way ("" removes it)
func _pending_tile(text: String) -> void:
	if text == "":
		if _pending >= 0 and _pending < results.item_count: results.remove_item(_pending)
		_pending = -1; return
	if _pending < 0:
		_pending = results.add_item(text); results.move_item(_pending, 0); _pending = 0
		results.set_item_selectable(0, false); results.set_item_custom_fg_color(0, studio.C_ACCENT)
	else:
		results.set_item_text(_pending, text)

func _slug() -> String:
	var s := String(vals.get("theme", "")) + ("_" + String(vals.get("layer", "")) if vals.has("layer") else "")
	if s == "":
		var first := String(vals.get("items", vals.get("prompt", recipe.get("id", "")))).split("\n")[0]
		s = first
	var out := ""
	for ch in s.to_lower().left(28):
		out += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") else "_"
	while out.contains("__"): out = out.replace("__", "_")
	return out.strip_edges().trim_suffix("_").trim_prefix("_")

func _write_sidecar(png: String, body: Dictionary, job_id: String, price: float, run: Dictionary) -> void:
	var meta := {"recipe": run.recipe, "fields": run.fields, "style": run.style, "model": run.model, "request": body,
		"refs": run.refs, "base": run.get("base", ""), "job_id": job_id, "usd": price if price >= 0 else null, "made": Time.get_datetime_string_from_system()}
	var f := FileAccess.open(png.get_basename() + ".json", FileAccess.WRITE)
	f.store_string(JSON.stringify(meta, " ")); f.close()

# ---------------- results ----------------
func _scan_results() -> void:
	results.clear()
	_pending = -1          # the tile went with the list; the run puts it back at its next step
	var found: Array = []
	if DirAccess.dir_exists_absolute(out_root):
		for sub in DirAccess.get_directories_at(out_root):
			if sub.begins_with("_"): continue      # _backups
			if only_recipe and sub != String(recipe.get("id", "")): continue
			for fn in DirAccess.get_files_at(out_root.path_join(sub)):
				if fn.get_extension() == "png" and not fn.ends_with("_keyed.png"):
					var p := out_root.path_join(sub).path_join(fn)
					found.append([FileAccess.get_modified_time(p), p])
	found.sort_custom(func(a, b): return a[0] > b[0])
	for e in found.slice(0, 80): _add_result(e[1], false)

static func _meta(p: String):
	var side := p.get_basename() + ".json"
	return JSON.parse_string(FileAccess.get_file_as_string(side)) if FileAccess.file_exists(side) else null

func _add_result(p: String, at_top: bool) -> void:
	var m = _meta(p)
	var fn := p.get_file().get_basename()
	# names start with a 15-character stamp: YYYYMMDD_HHMMSS_
	var slug := fn.substr(16) if fn.length() > 16 and fn[8] == "_" else fn
	var when := "%s:%s" % [fn.substr(9, 2), fn.substr(11, 2)] if fn.length() > 16 and fn[8] == "_" else ""
	# two short lines that fit the tile: what it is, and when / what it cost (the recipe is in the tooltip and filter)
	var line2 := "%s/%s %s" % [fn.substr(6, 2), fn.substr(4, 2), when] if when != "" else p.get_base_dir().get_file()
	if m is Dictionary and m.get("usd") != null: line2 += " · " + usd(float(m.usd))
	var i := results.add_item("%s\n%s" % [slug.left(19), line2])
	results.set_item_metadata(i, p)
	var tip := p
	if m is Dictionary: tip = "%s\n%s  ·  %s\n\n%s" % [p.get_file(), m.get("recipe", ""), m.get("model", ""), String(m.get("request", {}).get("prompt", "")).left(400)]
	results.set_item_tooltip(i, tip)
	var im := Image.load_from_file(p)
	if im != null and not im.is_empty():
		var s := minf(170.0 / im.get_width(), 110.0 / im.get_height())
		im.resize(maxi(1, int(im.get_width() * s)), maxi(1, int(im.get_height() * s)), Image.INTERPOLATE_BILINEAR)
		results.set_item_icon(i, ImageTexture.create_from_image(im))
	if at_top:
		results.move_item(i, 0); results.select(0); _sync_after()

func _selected_result() -> String:
	var sel := results.get_selected_items()
	return "" if sel.is_empty() else String(results.get_item_metadata(sel[0]))

func _with_result(fn: Callable) -> void:
	var p := _selected_result()
	if p == "":
		_status("Pick a result first"); return
	fn.call(p)

## the buttons under the results: only the ones that fit the picked picture, its usual next step highlighted;
## and the big view in the middle
func _sync_after() -> void:
	var p := _selected_result()
	var m = _meta(p) if p != "" else null
	var rid := String(m.get("recipe", "")) if m is Dictionary else ""
	var fits := {"open": p != "", "folder": p != "", "ref": p != "" and not _busy, "reuse": m is Dictionary and not _busy, "key": p != "" and not _post_busy,
		"pieces": p != "" and not _post_busy and rid in ["parts", "bodies", "foreground", "world", "wheels", "icons", "variant", "custom", ""],
		"people": p != "" and not _post_busy and rid in ["people", "custom", ""],
		"backdrop": p != "" and not _post_busy and rid == "backdrop"}
	var next: String = {"parts": "pieces", "bodies": "pieces", "foreground": "pieces", "world": "pieces", "wheels": "pieces", "icons": "pieces", "people": "people", "backdrop": "backdrop", "ground": "key", "variant": "key"}.get(rid, "")
	for k in after_btns:
		var b: Button = after_btns[k]
		b.disabled = not fits.get(k, false)
		if k == next and not b.disabled: b.add_theme_color_override("font_color", studio.C_ACCENT)
		else: b.remove_theme_color_override("font_color")
	if view_tex == null: return
	if p == "":
		view_tex.texture = null; view_lbl.text = ""; return
	var im := Image.load_from_file(p)
	view_tex.texture = ImageTexture.create_from_image(im) if im != null and not im.is_empty() else null
	view_lbl.text = "%s%s" % [p.get_file(), ("   ·   %s" % m.get("model", "")) if m is Dictionary else ""]

## load a result's recipe, fields, style, model, settings and prompt back into the panel
func _reuse(p: String) -> void:
	var m = _meta(p)
	if not m is Dictionary:
		_status("No settings saved beside that picture"); return
	var ri := -1
	for i in recipes.size():
		if recipes[i].id == m.get("recipe", ""): ri = i
	if ri < 0:
		_status("That picture's recipe (%s) isn't in gen_recipes.json any more" % str(m.get("recipe", ""))); return
	_pick_recipe(ri)
	vals = m.get("fields", vals)
	_pick_recipe_fields_from_vals()
	var req: Dictionary = m.get("request", {})
	mparams = {}
	for k in req:
		if k != "prompt" and not k in REF_PROPS: mparams[k] = req[k]
	_pick_model(String(m.get("model", TURBO)))
	refs = (m.get("refs", []) as Array).filter(func(x): return FileAccess.file_exists(x)); _show_refs()
	_set_base(String(m.get("base", "")) if FileAccess.file_exists(String(m.get("base", ""))) else "")
	_setting_prompt = true; prompt_edit.text = String(req.get("prompt", "")); _setting_prompt = false
	_hand_edited = prompt_edit.text != build_prompt(); hand_note.visible = _hand_edited
	_update_cost()
	_status("Loaded the settings of %s" % p.get_file())

func _pick_recipe_fields_from_vals() -> void:
	# refill the field controls with vals (they were rebuilt by _pick_recipe)
	var i := 0
	var fs: Array = recipe.get("fields", [])
	var ctrls: Array = fields_box.get_children().filter(func(c): return not c is Label and not c.is_queued_for_deletion())
	for f in fs:
		if i >= ctrls.size(): break
		var c = ctrls[i]; i += 1
		var v := String(vals.get(f.key, ""))
		if c is TextEdit:
			c.text = v; c.text_changed.emit()        # setting text doesn't emit it: the count and vals follow
		elif c is LineEdit: c.text = v
		elif c is OptionButton: c.select(maxi(0, f.options.find(v)))

# ---------------- after-steps (our art_pipeline scripts) ----------------
func _pipe(script: String) -> String:
	return ProjectSettings.globalize_path("res://").path_join("../tools/art_pipeline").path_join(script).simplify_path()

## run the pipeline's python scripts one after another without freezing the window; `then` gets true when all worked.
## One after-step at a time.
func _run_py(steps: Array, then: Callable) -> void:
	if _post_busy:
		_status("Another step is still running"); return
	_post_busy = true; _sync_after()
	var ok := true
	for i in steps.size():
		var st: Array = steps[i]
		_status("Step %d of %d: %s..." % [i + 1, steps.size(), String(st[0]).get_file()])
		var out: Array = []
		_post_thread = Thread.new()
		_post_thread.start(func(): return OS.execute("python", ["-I", st[0]] + st.slice(1), out, true))
		while _post_thread.is_alive(): await get_tree().process_frame
		var code: int = _post_thread.wait_to_finish()
		_post_thread = null
		if code != 0:
			_status("%s failed: %s" % [String(st[0]).get_file(), (", ".join(out)).strip_edges().right(300)])
			ok = false; break
	_post_busy = false; _sync_after()
	then.call(ok)

## the keyed copy of a picture, made again when the picture is newer
func _key_step(p: String, keyed: String) -> Array:
	if FileAccess.file_exists(keyed) and FileAccess.get_modified_time(keyed) >= FileAccess.get_modified_time(p): return []
	return [_key_args(p, keyed)]

## keying a picture: cabs and bodies keep their white windows (only the background joined to the edge goes)
func _key_args(p: String, keyed: String) -> Array:
	var m = _meta(p)
	var a: Array = [_pipe("backdrop_cut.py"), p, keyed, "--keep"]
	if m is Dictionary and m.get("recipe") == "bodies": a.append("--edge")
	return a

## the colour in a picture's corners, and whether it is a key we can cut (flat white or magenta)
static func bg_check(path: String) -> Array:
	var im := Image.load_from_file(path)
	if im == null or im.is_empty(): return [Color.BLACK, false]
	var w := im.get_width(); var h := im.get_height()
	var sum := Color(0, 0, 0, 0); var n := 0
	for c in [Vector2i(0, 0), Vector2i(w - 12, 0)]:
		for y in 12:
			for x in 12:
				var px := im.get_pixel(clampi(c.x + x, 0, w - 1), clampi(c.y + y, 0, h - 1))
				sum += px; n += 1
	var k := sum / n
	var white := k.r > 0.85 and k.g > 0.85 and k.b > 0.85
	var magenta := k.r > 0.55 and k.b > 0.5 and k.g < minf(k.r, k.b) - 0.2
	return [k, white or magenta]

## run an after-step that keys the picture, asking first when its background isn't one we can cut
func _key_guard(p: String, go: Callable) -> void:
	var bc := bg_check(p)
	if bc[1]: go.call(); return
	studio._confirm("The top corners of this picture are #%s, not flat white or magenta, so keying will probably cut into the picture itself (the model may have ignored the background colour). Go on anyway?" % (bc[0] as Color).to_html(false), go)

func _post_key(p: String) -> void:
	_key_guard(p, func(): _post_key_go(p))

func _post_key_go(p: String) -> void:
	var keyed := p.get_basename() + "_keyed.png"
	_run_py([_key_args(p, keyed)], func(ok):
		if ok: _status("Keyed: %s" % keyed.get_file()); studio._rescan())

func _post_split(p: String, people: bool) -> void:
	_key_guard(p, func(): _post_split_go(p, people))

func _post_split_go(p: String, people: bool) -> void:
	var keyed := p.get_basename() + "_keyed.png"
	var final := p.get_basename() + ("_people" if people else "_pieces")
	# split into a fresh scratch folder; last time's pieces are only replaced once this split has worked
	var outd := final + "_new"
	DirAccess.make_dir_recursive_absolute(outd)
	for fn in DirAccess.get_files_at(outd): DirAccess.remove_absolute(outd.path_join(fn))
	var m = _meta(p)
	var rid := String(m.get("recipe", "")) if m is Dictionary else ""
	var stem := p.get_file().get_basename().right(20).trim_suffix("_")
	var steps: Array = _key_step(p, keyed)
	if people:
		var n := 0
		if m is Dictionary:
			for line in String(m.get("fields", {}).get("items", "")).split("\n"): if line.strip_edges() != "": n += 1
		steps.append([_pipe("people_split.py"), keyed, outd, stem + "_", str(maxi(1, n if n > 0 else 4))])
		_run_py(steps, func(ok): if ok: _swap_in(outd, final); _status("People saved in %s" % final); studio._rescan())
	else:
		# rows of trees touch: cut at the gaps between columns (and feather those cuts); parts keep small bits
		var cols := rid == "foreground"
		# parts-type sheets: tight merging (neighbours close together stay apart) and small bits kept
		var tight := rid in ["parts", "bodies", "wheels", "icons"]
		var split := [_pipe("sheet_split.py"), keyed, outd, stem, "6" if tight else "14", "800" if tight else "3000"]
		if cols: split.append("--columns")
		steps.append(split)
		_run_py(steps, func(ok):
			if not ok: return
			var pieces: Array = []
			for fn in DirAccess.get_files_at(outd): if fn.get_extension() == "png": pieces.append(outd.path_join(fn))
			if pieces.is_empty(): _status("No pieces found"); return
			var clean: Array = [_pipe("piece_clean.py")]
			if not cols: clean.append("--no-feather")
			_run_py([clean + pieces], func(ok2): if ok2: _swap_in(outd, final); _status("%d pieces saved in %s" % [pieces.size(), final]); studio._rescan()))

## a finished split replaces the old one
static func _swap_in(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for fn in DirAccess.get_files_at(to):
		if fn.get_extension() in ["png", "import"]: DirAccess.remove_absolute(to.path_join(fn))
	for fn in DirAccess.get_files_at(from): DirAccess.rename_absolute(from.path_join(fn), to.path_join(fn))
	DirAccess.remove_absolute(from)

## how much of a picture's coloured paint is mauve (hue 270-340°): an average hue would put orange + blue in purple
static func _mauve_share(path: String) -> float:
	var im := Image.load_from_file(path)
	if im == null or im.is_empty(): return 0.0
	im.resize(maxi(1, im.get_width() / 8), maxi(1, im.get_height() / 8))
	var mauve := 0; var n := 0
	for y in im.get_height():
		for x in im.get_width():
			var c := im.get_pixel(x, y)
			if c.a > 0.5 and c.s > 0.12:
				n += 1
				if c.h * 360.0 >= 270.0 and c.h * 360.0 <= 340.0: mauve += 1
	return float(mauve) / n if n > 0 else 0.0

func _post_backdrop(p: String) -> void:
	_key_guard(p, func(): _post_backdrop_go(p))

func _post_backdrop_go(p: String) -> void:
	var m = _meta(p)
	var theme := ""; var layer := ""
	if m is Dictionary and m.get("recipe") == "backdrop":
		theme = String(m.fields.get("theme", "")); layer = String(m.fields.get("layer", ""))
	if theme == "" or not layer in SkyView.LAYERS:
		_status("That picture wasn't made with the Backdrop layer recipe (no theme / layer)"); return
	var dest := ProjectSettings.globalize_path("res://art/backdrop/%s_%s.png" % [theme, layer])
	var go := func():
		if FileAccess.file_exists(dest):
			# every replaced layer is kept, outside the game's art folder
			var bk := out_root.path_join("_backups")
			DirAccess.make_dir_recursive_absolute(bk)
			var stamp := Time.get_datetime_string_from_system().replace(":", "").replace("-", "").replace("T", "_")
			DirAccess.copy_absolute(dest, bk.path_join("%s_%s_%s.png" % [theme, layer, stamp]))
		_run_py([[_pipe("backdrop_cut.py"), p, dest]], func(ok):
			if not ok: return
			# a far layer that came out mauve gets our hue fix, so it sits back; other palettes are left as they are
			var tint := layer == "far" and _mauve_share(dest) > 0.4
			var done := func(ok2):
				if not ok2: return
				studio._rescan(); studio._reimport()
				_status("Installed %s_%s%s. New theme? Add it to SkyView.THEMES so the game uses it." % [theme, layer, " (mauve hue fixed)" if tint else ""])
			if tint:
				_run_py([[_pipe("hue_shift.py"), dest, dest, "-39", "0.7"]], done)
			else:
				done.call(true))
	if FileAccess.file_exists(dest):
		studio._confirm("Replace art/backdrop/%s_%s.png? (The old one is kept in art_source/generated/_backups.)" % [theme, layer], go)
	else:
		go.call()

# ---------------- key ----------------
func _ask_key() -> void:
	var dlg := ConfirmationDialog.new(); dlg.title = "Krea API key"; dlg.ok_button_text = "Save key"
	var v := VBoxContainer.new(); dlg.add_child(v)
	# wrapped labels need a set width, or the dialog measures them one word wide and grows past the screen
	var a: Label = studio._caption("Paste your own API token from Krea (krea.ai > API > Tokens), then press Enter or Save key. It is kept on this computer only, in the studio's settings (user://krea.cfg). The KREA_API_KEY environment variable works too.", studio.C_TEXT, 14, true)
	a.custom_minimum_size.x = 520; v.add_child(a)
	var b: Label = studio._caption(BILLING_NOTE, studio.C_ACCENT, 13, true); b.custom_minimum_size.x = 520; v.add_child(b)
	var le := LineEdit.new(); le.secret = true; le.placeholder_text = "API token"; le.text = krea.api_key; v.add_child(le)
	dlg.register_text_enter(le)        # Enter in the box saves, like the button
	var row := HBoxContainer.new(); v.add_child(row)
	row.add_child(studio._btn("Open Krea's API tokens page", func(): OS.shell_open("https://www.krea.ai/app/api/tokens")))
	row.add_child(studio._check("Show", false, func(on): le.secret = not on))
	dlg.confirmed.connect(func():
		krea.api_key = le.text.strip_edges(); krea.save_settings(); _update_key_note(); _update_cost()
		_status("API key saved." if krea.has_key() else "API key cleared.")
		dlg.queue_free())
	dlg.canceled.connect(dlg.queue_free)
	studio.add_child(dlg)
	dlg.reset_size()
	dlg.popup_centered()
	le.grab_focus(); le.caret_column = le.text.length()

func _status(t: String) -> void:
	if gen_status: gen_status.text = t
	studio._msg(t)
