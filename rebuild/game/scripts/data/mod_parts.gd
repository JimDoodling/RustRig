class_name ModParts
## New parts that come in a mod. A mod cannot draw a part or say how it works: each of its parts is one of
## the game's own ("like") with some of its numbers changed. Only numbers the game's part already has can be
## changed, and each stays within MOST times (or a MOST-th) of the game's own, so a mod can make a tyre a
## little stiffer or an engine a lot stronger, but never one that weighs nothing or makes a million horsepower.
## The picture is the game's part's own. A mod's parts.json:
##   { "tyres": { "mud_40": { "like": "mud_37", "name": "40 in mud terrain", "radius": 0.508 } },
##     "coilovers": { ... }, "parts": { ... } }
## Each is put on the shelf as "<mod id>/<its key>", so two mods never clash with each other or the game.

const FILE := "parts.json"
const SHELVES := ["tyres", "coilovers", "parts"]
const BYTES_MOST := 512 * 1024
const PARTS_MOST := 200      # in one mod
const MOST := 4.0            # how far a number may move from the game's own, either way
const GROUP_MOST := 40
## What a mod part may not change: what it looks like, what comes bolted to it and the rules of where it fits.
const FIXED := ["like", "sprite", "with", "look", "one_per_rig", "fitted_only", "art_of", "mod", "carried", "middle", "mass_at"]


## A mod's parts, checked and made: { parts: [{ shelf, id, name, def }], notes: [what was left out or
## brought back, in words] }. `held` is the parts.json's contents.
static func read(held: Variant, mod_id: String, catalog: PartsCatalog) -> Dictionary:
	var out := { "parts": [], "notes": PackedStringArray() }
	if not (held is Dictionary):
		out["notes"].append("it cannot be read")
		return out
	for shelf: Variant in held:
		if not SHELVES.has(shelf) or not (held[shelf] is Dictionary):
			out["notes"].append("'%s' is not a kind of part a mod can add (it can add %s)" % [str(shelf).left(40), ", ".join(SHELVES)])
			continue
		for key: Variant in held[shelf]:
			if out["parts"].size() >= PARTS_MOST:
				out["notes"].append("it holds more than %d parts; the rest are left out" % PARTS_MOST)
				return out
			var made := make(shelf, key, held[shelf][key], mod_id, catalog)
			if made.has("fault"):
				out["notes"].append("%s is left out: %s" % [str(key).left(40), made["fault"]])
				continue
			out["parts"].append(made)
			for note: String in made["notes"]:
				out["notes"].append("%s: %s" % [made["name"], note])
	return out


## One mod part: { shelf, id, name, def, notes } or { fault }.
static func make(shelf: String, key: Variant, row: Variant, mod_id: String, catalog: PartsCatalog) -> Dictionary:
	if not (key is String and Mods.plain(key) == key and key != ""):
		return { "fault": "its key is not lower-case letters, digits and _" }
	if not (row is Dictionary):
		return { "fault": "it is not a part" }
	var like: Variant = row.get("like")
	if not (like is String and catalog.has(shelf, like)):
		return { "fault": "it is not written as like one of the game's own %s" % shelf }
	var under: Dictionary = catalog.entry(shelf, like)
	if under.has("mod") or CarriedRig.is_one(under):
		return { "fault": "it is like a part that is not one of the game's own" }
	if not (row.get("name") is String and row["name"].strip_edges() != "" and row["name"].length() <= Mods.TEXT_MOST):
		return { "fault": "it has no name, or one over %d letters" % Mods.TEXT_MOST }
	var notes := PackedStringArray()
	var def := under.duplicate(true)
	def["name"] = row["name"].strip_edges()
	def["mod"] = mod_id
	def["art_of"] = under.get("art_of", like)
	for line: Variant in row:
		if line in ["like", "name"]:
			continue
		if not (line is String) or FIXED.has(line):
			notes.append("'%s' cannot be changed by a mod" % str(line).left(40))
		elif line == "about":
			if row[line] is String:
				def["about"] = row[line].left(Mods.ABOUT_MOST)
		elif line == "group" and shelf == "parts":
			if row[line] is String and row[line].strip_edges() != "":
				def["group"] = row[line].strip_edges().left(GROUP_MOST)
		elif not under.has(line):
			notes.append("'%s' is not something %s has" % [line.left(40), under.get("name", like)])
		else:
			var laid: Variant = lay(under[line], row[line], notes, line)
			if laid != null:
				def[line] = laid
	return { "shelf": shelf, "id": "%s/%s" % [mod_id, key], "name": def["name"], "def": def, "notes": notes }


## `over` laid on the game's own `under`, kept to the same shape and within MOST of each number; null (with a
## note) where it is not the same kind of thing.
static func lay(under: Variant, over: Variant, notes: PackedStringArray, where: String) -> Variant:
	if _is_number(under):
		if not _is_number(over):
			notes.append("%s is not a number" % where)
			return null
		var low: float = minf(under / MOST, under * MOST)
		var high: float = maxf(under / MOST, under * MOST)
		var kept := clampf(over, low, high)
		if kept != float(over):
			notes.append("%s brought back to %s (at most %d times the game's own, either way)" % [where, str(snappedf(kept, 0.001)), int(MOST)])
		return kept
	if under is bool:
		if not (over is bool):
			notes.append("%s is not true or false" % where)
			return null
		return over
	if under is String:
		if over != under:
			notes.append("%s cannot be changed" % where)
		return null if over != under else under
	if under is Array:
		if not (over is Array and over.size() == under.size()):
			notes.append("%s is not a list of %d" % [where, under.size()])
			return null
		var out := []
		for n in under.size():
			var one: Variant = lay(under[n], over[n], notes, "%s[%d]" % [where, n])
			out.append(one if one != null else under[n])
		return out
	if under is Dictionary:
		if not (over is Dictionary):
			notes.append("%s is not a set of lines" % where)
			return null
		var out: Dictionary = under.duplicate(true)
		for key: Variant in over:
			if not (key is String and under.has(key)) or FIXED.has(key):
				notes.append("%s.%s cannot be changed" % [where, str(key).left(40)])
				continue
			var one: Variant = lay(under[key], over[key], notes, "%s.%s" % [where, key])
			if one != null:
				out[key] = one
		return out
	return null


static func _is_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))
