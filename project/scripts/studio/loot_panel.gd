class_name StudioLootPanel
extends HSplitContainer
## The Asset Studio's Loot mode: the game's loot table (data/loot/*.csv, LootTable) edited in place, with what it
## means shown live.
## Loot doesn't depend on how far along the road you are: every tier can drop anywhere, better ones just rarely.
##   Left:   TIERS (how common each tier is) and SOURCES (each kind of find: its chance of
##           holding a part, a better part, extra parts, a beaten raider's fate, abandoned rigs on the road)
##   Middle: PARTS, every part that can drop: tier, weight multiplier (0 = never), which
##           sources it comes from, notes. Search and filter; pick several rows to set them together
##   Right:  DROP PREVIEW for a source: each tier's share of the finds (a plain find, or a better one: the rarest of
##           a few rolls) and the most likely parts, worked out from the table as it stands now (saved or not)
## Save writes the three sheets (a .bak of each the first time); Reload throws away unsaved edits. The sheets are
## still plain CSV: Excel edits show up here after Reload.

const SHEETS := {"tiers": "tiers.csv", "sources": "sources.csv", "parts": "parts.csv"}
## what each column means (tooltips on the column titles)
const TIPS := {
	"tier": "The part's tier: 1 scrap, 2 salvaged, 3 steel, 4 alloy, 5 composite, 6 past the terminus",
	"weight": "How common the tier is against the others (only the ratios matter)",
	"weight_x": "Multiplies the tier's weight for this part: 1 normal, 0.1 rare, 0 never drops, 2 twice as common",
	"sources": "Which sources it can come from, split by ; (blank: any). E.g. raider;cache",
	"part_chance": "The chance a find of this kind holds a part (0 to 1)",
	"better_chance": "The chance of a second, better part",
	"better_rolls": "A better part rolls this many times and keeps the rarest (1 = no better than a plain find)",
	"extra_parts": "Extra parts, each a better find (warlords)",
	"explode": "A beaten raider: weight for blowing up (a wreck to salvage)",
	"burn": "A beaten raider: weight for sitting and burning (strip it once the fire dies)",
	"abandon": "A beaten raider or a rig found on the road: weight for being left intact (E takes it over)",
	"burnt": "A rig found on the road: weight for being burnt out",
	"spawn_chance": "Abandoned rigs on the road: the chance per wreck slot past 300 m",
	"trunk_parts": "Loot parts in an abandoned rig's boot",
	"notes": "Your notes: the game ignores them",
}
const TIER_NAMES := {1: "scrap", 2: "salvaged", 3: "steel", 4: "alloy", 5: "composite", 6: "terminus+"}
const TIER_COLORS := [Color("9a8e7c"), Color("b8875f"), Color("9aa0a4"), Color("4a90c8"), Color("b06cd8"), Color("e8b45a")]

var studio
var sheets := {}        # name -> {"head": PackedStringArray, "rows": [Dictionary]}
var dirty := false
var tier_tree: Tree
var src_tree: Tree
var part_tree: Tree
var search: LineEdit
var tier_pick: OptionButton
var cat_pick: OptionButton
var only_changed: CheckBox
var count_lbl: Label
var dirty_lbl: Label
var better: CheckBox
var src_pick: OptionButton
var share_box: VBoxContainer
var top_list: ItemList
var fate_lbl: Label
var set_tier: OptionButton
var set_wx: LineEdit
var _orig := {}         # part id -> its row as loaded (for "only changed")
var _filling := false
var _sort_col := ""
var _sort_desc := false

func setup(s) -> void:
	studio = s
	Catalog.ensure()
	_build()
	reload()

# ---------------- reading and writing the sheets ----------------
static func read_sheet(path: String) -> Dictionary:
	var out := {"head": PackedStringArray(), "rows": []}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	while not f.eof_reached():
		var row: PackedStringArray = f.get_csv_line()
		if row.is_empty() or (row.size() == 1 and String(row[0]).strip_edges() == ""):
			continue
		if String(row[0]).begins_with("#"):
			continue
		if out.head.is_empty():
			for h in row:
				out.head.append(String(h).strip_edges().to_lower())
			continue
		var d := {}
		for i in out.head.size():
			d[out.head[i]] = String(row[i]).strip_edges() if i < row.size() else ""
		out.rows.append(d)
	return out

static func write_sheet(path: String, sh: Dictionary) -> bool:
	var abs := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path) and not FileAccess.file_exists(path + ".bak"):
		DirAccess.copy_absolute(abs, abs + ".bak")
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_csv_line(sh.head)
	for r in sh.rows:
		var line := PackedStringArray()
		for h in sh.head:
			line.append(String(r.get(h, "")))
		f.store_csv_line(line)
	f.close()
	return true

func reload() -> void:
	for k in SHEETS:
		sheets[k] = read_sheet(LootTable.DIR + SHEETS[k])
	_orig.clear()
	for r in sheets.parts.rows:
		_orig[String(r.id)] = r.duplicate()
	_set_dirty(false)
	_fill_tiers()
	_fill_sources()
	_fill_filters()
	_fill_parts()
	_apply()

func save() -> void:
	var ok := true
	for k in SHEETS:
		ok = write_sheet(LootTable.DIR + SHEETS[k], sheets[k]) and ok
	if not ok:
		studio._msg("Couldn't write the loot sheets (is one open in Excel?)")
		return
	for r in sheets.parts.rows:
		_orig[String(r.id)] = r.duplicate()
	_set_dirty(false)
	LootTable.reload()
	Wrecks.clear_loot_pools()
	studio._msg("Loot table saved: data/loot/tiers.csv, sources.csv, parts.csv")

func _set_dirty(on: bool) -> void:
	dirty = on
	if dirty_lbl != null:
		dirty_lbl.text = "unsaved changes" if on else "saved"
		dirty_lbl.add_theme_color_override("font_color", studio.C_ACCENT if on else studio.C_FAINT)

## the table as it stands (unsaved edits too) into the game's loot code, for the preview
func _apply() -> void:
	LootTable.load_rows(sheets.tiers.rows, sheets.sources.rows, sheets.parts.rows)
	Wrecks.clear_loot_pools()
	_preview()

# ---------------- building the page ----------------
func _tree(cols: Array) -> Tree:
	var t := Tree.new()
	t.columns = cols.size()
	t.hide_root = true
	t.column_titles_visible = true
	t.select_mode = Tree.SELECT_ROW
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for i in cols.size():
		t.set_column_title(i, String(cols[i][0]))
		t.set_column_expand(i, cols[i][2] > 0)
		if cols[i][2] > 0:
			t.set_column_expand_ratio(i, int(cols[i][2]))
		else:
			t.set_column_custom_minimum_width(i, -int(cols[i][2]))
		t.set_column_clip_content(i, true)
	return t

func _build() -> void:
	split_offset = 430
	# ---- left: tiers and sources ----
	var left := VBoxContainer.new(); left.custom_minimum_size.x = 380; add_child(left)
	var bar := HBoxContainer.new(); left.add_child(bar)
	bar.add_child(studio._btn("Save", save, "Write the three sheets (data/loot/*.csv)", true))
	bar.add_child(studio._btn("Reload", reload, "Read the sheets again from disk (drops unsaved edits)"))
	bar.add_child(studio._btn("Open folder", func(): OS.shell_open(ProjectSettings.globalize_path(LootTable.DIR)), "Open data/loot in Explorer (edit the CSVs in Excel)"))
	dirty_lbl = studio._caption("saved", studio.C_FAINT); bar.add_child(dirty_lbl)
	var tb: VBoxContainer = studio._section(left, "Tiers", "When each tier of part starts dropping, and how common it is against the others")
	tier_tree = _tree([["Tier", "tier", -54], ["Weight", "weight", -70], ["Notes", "notes", 1]])
	tier_tree.custom_minimum_size.y = 190
	tier_tree.item_edited.connect(_on_tier_edited)
	tb.add_child(tier_tree)
	var sb: VBoxContainer = studio._section(left, "Sources", "Each kind of find. Hover a column title for what it does")
	src_tree = _tree([["Source", "source", -84], ["Part", "part_chance", -54], ["Better", "better_chance", -58], ["Rolls", "better_rolls", -52],
		["Extra", "extra_parts", -50], ["Expl", "explode", -48], ["Burn", "burn", -48], ["Aband", "abandon", -56], ["Burnt", "burnt", -54], ["Spawn", "spawn_chance", -58], ["Boot", "trunk_parts", -48]])
	src_tree.item_edited.connect(_on_src_edited)
	src_tree.custom_minimum_size.y = 230
	sb.add_child(src_tree)
	fate_lbl = studio._caption("", studio.C_DIM, 13, true); sb.add_child(fate_lbl)
	# ---- middle and right ----
	var rest := HSplitContainer.new(); rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL; add_child(rest)
	rest.split_offset = -40
	var mid := VBoxContainer.new(); mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL; rest.add_child(mid)
	var pb: VBoxContainer = studio._section(mid, "Parts", "Every part that can drop. Click a value to edit it; pick several rows (Ctrl/Shift) to set them together")
	pb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var fl := HBoxContainer.new(); pb.add_child(fl)
	search = LineEdit.new(); search.placeholder_text = "Search parts (name or id)"; search.clear_button_enabled = true
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL; search.text_changed.connect(func(_t): _fill_parts()); fl.add_child(search)
	tier_pick = OptionButton.new(); tier_pick.focus_mode = Control.FOCUS_NONE; tier_pick.item_selected.connect(func(_i): _fill_parts()); fl.add_child(tier_pick)
	cat_pick = OptionButton.new(); cat_pick.focus_mode = Control.FOCUS_NONE; cat_pick.item_selected.connect(func(_i): _fill_parts()); fl.add_child(cat_pick)
	only_changed = studio._check("Changed", false, func(_on): _fill_parts(), "Only parts you've changed since the last save"); fl.add_child(only_changed)
	count_lbl = studio._caption("", studio.C_FAINT); fl.add_child(count_lbl)
	part_tree = _tree([["Part", "name", 3], ["Category", "category", -110], ["Tier", "tier", -50], ["Weight ×", "weight_x", -78],
		["Sources", "sources", 1], ["Notes", "notes", 2]])
	part_tree.select_mode = Tree.SELECT_MULTI
	part_tree.item_edited.connect(_on_part_edited)
	part_tree.column_title_clicked.connect(_on_sort)
	pb.add_child(part_tree)
	var batch := HBoxContainer.new(); pb.add_child(batch)
	batch.add_child(studio._caption("Selected rows:"))
	set_tier = OptionButton.new(); set_tier.focus_mode = Control.FOCUS_NONE
	set_tier.add_item("tier…", 0)
	for t in range(1, 7):
		set_tier.add_item("%d %s" % [t, TIER_NAMES[t]], t)
	batch.add_child(set_tier)
	batch.add_child(studio._btn("Set tier", func(): _batch("tier", str(set_tier.get_selected_id()) if set_tier.get_selected_id() > 0 else ""), "Give every selected part this tier"))
	set_wx = LineEdit.new(); set_wx.placeholder_text = "weight ×"; set_wx.custom_minimum_size.x = 80; batch.add_child(set_wx)
	batch.add_child(studio._btn("Set weight", func(): _batch("weight_x", set_wx.text.strip_edges()), "Give every selected part this weight multiplier (0 = never drops)"))
	batch.add_child(studio._btn("Never drops", func(): _batch("weight_x", "0"), "Weight 0 for the selected parts", false, true))
	# ---- right: the preview ----
	var right := VBoxContainer.new(); right.custom_minimum_size.x = 330; rest.add_child(right)
	var vb: VBoxContainer = studio._section(right, "Drop preview", "What a find holds, anywhere on the road, from the table as it stands (saved or not)")
	var sr := HBoxContainer.new(); vb.add_child(sr)
	sr.add_child(studio._caption("Source"))
	src_pick = OptionButton.new(); src_pick.focus_mode = Control.FOCUS_NONE; src_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	src_pick.item_selected.connect(func(_i): _preview()); sr.add_child(src_pick)
	better = studio._check("Better find", false, func(_on): _preview(), "The tier shares of a better find: the source's better_rolls rolls, the rarest kept")
	vb.add_child(better)
	share_box = VBoxContainer.new(); vb.add_child(share_box)
	var tl: VBoxContainer = studio._section(right, "Most likely parts", "The parts a roll gives most often here (double-click: find it in the table)")
	tl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_list = ItemList.new(); top_list.size_flags_vertical = Control.SIZE_EXPAND_FILL; top_list.focus_mode = Control.FOCUS_NONE
	top_list.item_activated.connect(_on_top_activated)
	tl.add_child(top_list)

# ---------------- tiers and sources ----------------
func _fill_tiers() -> void:
	_filling = true
	tier_tree.clear()
	var root := tier_tree.create_item()
	for r in sheets.tiers.rows:
		var it := tier_tree.create_item(root)
		it.set_metadata(0, r)
		var cols := ["tier", "weight", "notes"]
		for i in cols.size():
			it.set_text(i, String(r.get(cols[i], "")))
			it.set_editable(i, i > 0)
		var t := int(LootTable._num(r.get("tier", ""), 0))
		if t >= 1 and t <= 6:
			it.set_custom_color(0, TIER_COLORS[t - 1])
	_filling = false

func _on_tier_edited() -> void:
	if _filling:
		return
	var it := tier_tree.get_edited()
	var c := tier_tree.get_edited_column()
	var r: Dictionary = it.get_metadata(0)
	r[["tier", "weight", "notes"][c]] = it.get_text(c).strip_edges()
	_changed()

const SRC_COLS := ["source", "part_chance", "better_chance", "better_rolls", "extra_parts", "explode", "burn", "abandon", "burnt", "spawn_chance", "trunk_parts"]
func _fill_sources() -> void:
	_filling = true
	src_tree.clear()
	var root := src_tree.create_item()
	for r in sheets.sources.rows:
		var it := src_tree.create_item(root)
		it.set_metadata(0, r)
		it.set_tooltip_text(0, String(r.get("notes", "")))
		for i in SRC_COLS.size():
			it.set_text(i, String(r.get(SRC_COLS[i], "")))
			it.set_editable(i, i > 0)
	# the preview's source list follows
	var keep := src_pick.get_item_text(src_pick.selected) if src_pick.item_count > 0 and src_pick.selected >= 0 else "raider"
	src_pick.clear()
	src_pick.add_item("any")
	for r in sheets.sources.rows:
		src_pick.add_item(String(r.source))
	for i in src_pick.item_count:
		if src_pick.get_item_text(i) == keep:
			src_pick.select(i)
	_filling = false

func _on_src_edited() -> void:
	if _filling:
		return
	var it := src_tree.get_edited()
	var c := src_tree.get_edited_column()
	var r: Dictionary = it.get_metadata(0)
	if not SRC_COLS[c] in sheets.sources.head:
		sheets.sources.head.insert(maxi(0, sheets.sources.head.size() - 1), SRC_COLS[c])
	r[SRC_COLS[c]] = it.get_text(c).strip_edges()
	_changed()

# ---------------- parts ----------------
func _fill_filters() -> void:
	var cats := {}
	for r in sheets.parts.rows:
		cats[String(r.get("category", ""))] = true
	tier_pick.clear()
	tier_pick.add_item("All tiers")
	for t in range(1, 7):
		tier_pick.add_item("Tier %d %s" % [t, TIER_NAMES[t]])
	cat_pick.clear()
	cat_pick.add_item("All categories")
	var cl: Array = cats.keys()
	cl.sort()
	for c in cl:
		cat_pick.add_item(String(c))

const PART_COLS := ["name", "category", "tier", "weight_x", "sources", "notes"]
func _row_changed(r: Dictionary) -> bool:
	var o: Dictionary = _orig.get(String(r.id), {})
	for k in ["tier", "weight_x", "sources", "notes"]:
		if String(o.get(k, "")) != String(r.get(k, "")):
			return true
	return false

func _fill_parts() -> void:
	if part_tree == null or not sheets.has("parts"):
		return
	_filling = true
	part_tree.clear()
	var root := part_tree.create_item()
	var q := search.text.strip_edges().to_lower()
	var want_tier := tier_pick.selected   # 0 = all
	var want_cat := cat_pick.get_item_text(cat_pick.selected) if cat_pick.selected > 0 else ""
	var rows: Array = sheets.parts.rows
	if _sort_col != "":
		rows = rows.duplicate()
		var num := _sort_col in ["tier", "weight_x"]
		var col := _sort_col
		var desc := _sort_desc
		rows.sort_custom(func(a, b):
			var va = LootTable._num(a.get(col, ""), -1.0) if num else String(a.get(col, "")).to_lower()
			var vb = LootTable._num(b.get(col, ""), -1.0) if num else String(b.get(col, "")).to_lower()
			return va > vb if desc else va < vb)
	var n := 0
	for r in rows:
		if q != "" and not String(r.get("name", "")).to_lower().contains(q) and not String(r.id).to_lower().contains(q):
			continue
		if want_tier > 0 and int(LootTable._num(r.get("tier", ""), 0)) != want_tier:
			continue
		if want_cat != "" and String(r.get("category", "")) != want_cat:
			continue
		if only_changed.button_pressed and not _row_changed(r):
			continue
		n += 1
		if n > 600:
			continue   # counted, not listed: narrow the search to see them
		var it := part_tree.create_item(root)
		it.set_metadata(0, r)
		for i in PART_COLS.size():
			it.set_text(i, String(r.get(PART_COLS[i], "")))
			it.set_editable(i, i >= 2)
		it.set_tooltip_text(0, String(r.id))
		var t := int(LootTable._num(r.get("tier", ""), 0))
		if t >= 1 and t <= 6:
			it.set_custom_color(2, TIER_COLORS[t - 1])
		if LootTable._num(r.get("weight_x", ""), 1.0) <= 0.0:
			for i in PART_COLS.size():
				it.set_custom_color(i, studio.C_FAINT)
		elif _row_changed(r):
			it.set_custom_color(0, studio.C_ACCENT)
	count_lbl.text = "%d parts" % n + (" (first 600 shown)" if n > 600 else "")
	_filling = false

func _on_part_edited() -> void:
	if _filling:
		return
	var it := part_tree.get_edited()
	var c := part_tree.get_edited_column()
	var r: Dictionary = it.get_metadata(0)
	r[PART_COLS[c]] = it.get_text(c).strip_edges()
	it.set_custom_color(0, studio.C_ACCENT if _row_changed(r) else studio.C_TEXT)
	_changed()

func _on_sort(col: int, _mouse: int) -> void:
	var k: String = PART_COLS[col]
	if _sort_col == k:
		_sort_desc = not _sort_desc
	else:
		_sort_col = k
		_sort_desc = false
	_fill_parts()

## set column k to v on every selected part row
func _batch(k: String, v: String) -> void:
	if k == "tier" and v == "":
		studio._msg("Pick a tier first")
		return
	var n := 0
	var it := part_tree.get_next_selected(null)
	while it != null:
		var r: Dictionary = it.get_metadata(0)
		r[k] = v
		n += 1
		it = part_tree.get_next_selected(it)
	if n == 0:
		studio._msg("Select some parts first (Ctrl or Shift click for several)")
		return
	_fill_parts()
	_changed()
	studio._msg("Set %s to %s on %d part%s" % [k, v if v != "" else "(blank)", n, "" if n == 1 else "s"])

func _changed() -> void:
	_set_dirty(true)
	_apply()

# ---------------- the preview ----------------
func _preview() -> void:
	if top_list == null or not sheets.has("parts"):
		return
	var source := "" if src_pick.selected <= 0 else src_pick.get_item_text(src_pick.selected)
	var pool: Array = Wrecks.loot_pool(source)
	var total: float = float(pool[-1][1]) if not pool.is_empty() else 0.0
	var by_tier := {}
	var items := []
	var prev := 0.0
	for e in pool:
		var w: float = float(e[1]) - prev
		prev = float(e[1])
		var id := String(e[0])
		var t: int = LootTable.part_tier(id, int(Parts.def(id).get("tier", 1)))
		by_tier[t] = float(by_tier.get(t, 0.0)) + w
		items.append([w, id, t])
	for c in share_box.get_children():
		c.queue_free()
	if source != "":
		var pc: float = LootTable.src(source, "part_chance", Wrecks.PART_CHANCE.get(source, 0.08))
		share_box.add_child(studio._caption("A %s holds a part %d%% of the time" % [source, int(round(pc * 100.0))], studio.C_DIM, 13, true))
	var rolls: int = maxi(1, int(LootTable.src(source, "better_rolls", 3.0))) if better.button_pressed else 1
	share_box.add_child(studio._caption("%d parts can drop%s" % [pool.size(), (" · better find: the rarest of %d rolls" % rolls) if better.button_pressed else ""], studio.C_FAINT, 13))
	var below := 0.0   # the chance one roll is this tier or lower
	for t in range(1, 7):
		var p1: float = float(by_tier.get(t, 0.0)) / maxf(total, 0.0001)
		var share: float = pow(below + p1, rolls) - pow(below, rolls)   # the best of `rolls` is tier t
		below += p1
		var row := HBoxContainer.new(); share_box.add_child(row)
		var l: Label = studio._caption("Tier %d %s" % [t, TIER_NAMES[t]], TIER_COLORS[t - 1], 13); l.custom_minimum_size.x = 130; row.add_child(l)
		var bar := ProgressBar.new(); bar.min_value = 0; bar.max_value = 100; bar.value = share * 100.0; bar.show_percentage = false
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL; bar.custom_minimum_size.y = 12; bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var fill := StyleBoxFlat.new(); fill.bg_color = TIER_COLORS[t - 1]; fill.set_corner_radius_all(2)
		var bgs := StyleBoxFlat.new(); bgs.bg_color = studio.C_INPUT; bgs.set_corner_radius_all(2)
		bar.add_theme_stylebox_override("fill", fill); bar.add_theme_stylebox_override("background", bgs)
		row.add_child(bar)
		var pl: Label = studio._caption(("%.1f%%" % (share * 100.0)) + ("  1 in %d" % roundi(1.0 / share) if share > 0.0 and share < 0.5 else "") if share > 0.0 else "-", studio.C_TEXT, 13); pl.custom_minimum_size.x = 120
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; row.add_child(pl)
	items.sort_custom(func(a, b): return a[0] > b[0])
	top_list.clear()
	for k in mini(40, items.size()):
		var e: Array = items[k]
		var i := top_list.add_item("%5.2f%%   %s" % [100.0 * float(e[0]) / maxf(total, 0.0001), String(Parts.def(String(e[1])).get("name", e[1]))])
		top_list.set_item_metadata(i, e[1])
		top_list.set_item_custom_fg_color(i, TIER_COLORS[clampi(int(e[2]), 1, 6) - 1])
		top_list.set_item_tooltip(i, "%s · tier %d" % [e[1], e[2]])
	_fates()

## what happens to a beaten raider, and to rigs found on the road, in words
func _fates() -> void:
	var rx := {"explode": LootTable.src("raider", "explode", 35.0), "burn": LootTable.src("raider", "burn", 30.0), "abandon": LootTable.src("raider", "abandon", 35.0)}
	var rt: float = maxf(0.0001, rx.explode + rx.burn + rx.abandon)
	var dx := {"abandon": LootTable.src("derelict", "abandon", 60.0), "burnt": LootTable.src("derelict", "burnt", 40.0)}
	var dt: float = maxf(0.0001, dx.abandon + dx.burnt)
	fate_lbl.text = "A beaten raider: explodes %d%%, burns %d%%, abandoned %d%%.  Rigs on the road: %.0f%% of wreck slots, intact %d%%, burnt out %d%%." % [
		int(round(100.0 * rx.explode / rt)), int(round(100.0 * rx.burn / rt)), int(round(100.0 * rx.abandon / rt)),
		100.0 * LootTable.src("derelict", "spawn_chance", 0.06), int(round(100.0 * dx.abandon / dt)), int(round(100.0 * dx.burnt / dt))]

func _on_top_activated(i: int) -> void:
	var id := String(top_list.get_item_metadata(i))
	search.text = id
	tier_pick.select(0)
	cat_pick.select(0)
	only_changed.button_pressed = false
	_fill_parts()
