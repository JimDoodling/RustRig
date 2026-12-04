class_name LootTable
## The loot table: three spreadsheets in res://data/loot/ (CSV: open them in Excel or any spreadsheet, save as CSV).
##   tiers.csv    tier, weight: how common each tier of part is against the others. Loot doesn't depend on how far
##                along the road you are: every tier can turn up anywhere, the better ones just rarely
##   sources.csv  one row per kind of find (field wreck, raider, outpost, cache, warlord, abandoned rig on the road):
##                the chance it holds a part, the chance of a better one (better_rolls rolls, the rarest kept), extra
##                (better) parts, and for raiders what happens when they're beaten (explode / burn / abandoned, as weights)
##   parts.csv    every part that can drop: its tier, a weight multiplier (0 = never drops), and which sources it may
##                come from (blank = any; else names split by ; )
## A part's chance against the others = its tier's weight x its weight_x.
## Blank cells mean "the default". Rows for parts that aren't in parts.csv (new ones) use their catalog tier.
## tests/_loot_report.gd writes data/loot/report.csv: the top drops and tier shares for each source.

const DIR := "res://data/loot/"

static var _loaded := false
static var tiers := {}     # tier -> {"weight": float}
static var sources := {}   # name -> {column: value}
static var parts := {}     # id -> {"tier": int (-1 catalog), "weight_x": float, "only": Array}

## rows of a CSV with a header line, as dictionaries (empty cells: ""). Lines starting with # are notes
static func read_csv(path: String) -> Array:
	var out := []
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return out
	var head: PackedStringArray = []
	while not f.eof_reached():
		var row: PackedStringArray = f.get_csv_line()
		if row.is_empty() or (row.size() == 1 and String(row[0]).strip_edges() == ""):
			continue
		if String(row[0]).begins_with("#"):
			continue
		if head.is_empty():
			for h in row:
				head.append(String(h).strip_edges().to_lower())
			continue
		var d := {}
		for i in head.size():
			d[head[i]] = String(row[i]).strip_edges() if i < row.size() else ""
		out.append(d)
	return out

static func _num(s, def: float) -> float:
	var t := String(s).strip_edges().trim_suffix("%")
	if t == "" or not t.is_valid_float():
		return def
	return float(t) / (100.0 if String(s).strip_edges().ends_with("%") else 1.0)

static func ensure() -> void:
	if _loaded:
		return
	load_rows(read_csv(DIR + "tiers.csv"), read_csv(DIR + "sources.csv"), read_csv(DIR + "parts.csv"))

## the table from rows already read (the Asset Studio's Loot page passes its unsaved edits, to preview them)
static func load_rows(tier_rows: Array, source_rows: Array, part_rows: Array) -> void:
	_loaded = true
	tiers.clear()   # (cleared in place: a static dictionary reassigned here reads empty from other scripts)
	for r in tier_rows:
		var t := int(_num(r.get("tier", ""), 0))
		if t > 0:
			tiers[t] = {"weight": _num(r.get("weight", ""), 1.0)}
	if tiers.is_empty():   # the table is missing: the old built-in numbers
		tiers.merge({1: {"weight": 60.0}, 2: {"weight": 24.0}, 3: {"weight": 10.0}, 4: {"weight": 4.0}, 5: {"weight": 1.5}, 6: {"weight": 0.5}})
	sources.clear()
	for r in source_rows:
		var n := String(r.get("source", ""))
		if n != "":
			sources[n] = r
	parts.clear()
	for r in part_rows:
		var id := String(r.get("id", ""))
		if id == "":
			continue
		var only := []
		for s in String(r.get("sources", "")).split(";", false):
			if s.strip_edges() != "":
				only.append(s.strip_edges())
		parts[id] = {"tier": int(_num(r.get("tier", ""), -1)), "weight_x": _num(r.get("weight_x", ""), 1.0), "only": only}

## how many rows each sheet gave: {tiers, sources, parts} (other scripts read the table through functions: a static
## dictionary of this class read directly from elsewhere can come back empty)
static func counts() -> Dictionary:
	ensure()
	return {"tiers": tiers.size(), "sources": sources.size(), "parts": parts.size()}

static func reload() -> void:
	_loaded = false
	ensure()

static func tier_weight(t: int) -> float:
	ensure()
	return float(tiers.get(t, {}).get("weight", 0.2))

## a number from sources.csv (a % sign works too), or `def`
static func src(name: String, col: String, def: float) -> float:
	ensure()
	return _num(sources.get(name, {}).get(col, ""), def)

## a part's tier (the sheet's, else the catalog's)
static func part_tier(id: String, catalog_tier: int) -> int:
	ensure()
	var t: int = int(parts.get(id, {}).get("tier", -1))
	return t if t > 0 else catalog_tier

static func part_weight(id: String, tier: int, default_x: float) -> float:
	ensure()
	var x: float = float(parts.get(id, {}).get("weight_x", default_x)) if parts.has(id) else default_x
	return tier_weight(tier) * x

static func allowed(id: String, source: String) -> bool:
	ensure()
	var only: Array = parts.get(id, {}).get("only", [])
	return source == "" or only.is_empty() or only.has(source)

## a weighted pick from {name: weight}, with u in 0..1
static func pick(weights: Dictionary, u: float) -> String:
	var tot := 0.0
	for k in weights:
		tot += maxf(0.0, float(weights[k]))
	if tot <= 0.0:
		return "" if weights.is_empty() else String(weights.keys()[0])
	var acc := 0.0
	for k in weights:
		acc += maxf(0.0, float(weights[k]))
		if u * tot <= acc:
			return String(k)
	return String(weights.keys()[-1])
