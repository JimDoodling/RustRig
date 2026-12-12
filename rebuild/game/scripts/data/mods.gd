class_name Mods
extends RefCounted
## What other people have made for the game, and what the player has made to hand on. A mod is a folder:
##   <folder>/mod.json    { format, id ("maker.name"), name, author, version, about, game (the build it was made with) }
##   <folder>/preview.png a picture of it, for whoever looks through mods (not needed)
##   <folder>/rigs/*.json rigs, as the garage saves them
##   <folder>/obstacles.json   { kinds: [...] } obstacles, as the obstacle panel (F3) draws them
##   <folder>/settings/*.json  the settings files a player keeps beside the game (SettingsFile)
##   <folder>/parts.json  new parts, each one of the game's own with some numbers changed (ModParts)
## A mod the player has turned off is listed (`off`) and nothing in it is used.
## Mods are looked for in the folders given to `read`: the `mods` folder beside the game and, when the game
## is on Steam, the folders Steam puts Workshop items in. A mod holds data and pictures and nothing that
## runs: no script, scene or pack in a mod folder is ever opened. Each file is checked before it is used
## (RigFile), and a mod or a file that does not pass is turned away with its reason in plain words
## (`refused`), never a crash.
## Load order: the player puts the mods in a list (the Mods and sharing screen), and the one higher in the
## list wins. Where two mods give a rig or an obstacle of the same name, the higher one's is used and the
## lower one is told it was covered (`covered` on the mod), never a silent clash.
## Formats: a mod.json says which format it is written in. An older format is brought up to this one as it
## is read (`migrate`), without touching the file; one newer than this game reads is turned away with that
## reason. A mod whose files no longer pass in this game is flagged outdated with the reasons (`status`),
## only from what actually failed, so a mod that works is never flagged.

const FORMAT := 2                # format 2: "made_for" { build, formats } in place of format 1's "game"
const OLDEST_FORMAT := 1         # the oldest one `migrate` brings up
const ZIPS := "zips"             # in the mods folder: where the zips the player makes to hand on go
const ZIP_BYTES_MOST := 64 * 1024 * 1024
const ZIP_FILES_MOST := 2000
const ZIP_KINDS := ["json", "png", "jpg", "jpeg", "webp", "txt", "md"]   # all a zip may hold; anything else in it is left in the zip
const FOLDER := "mods"
const FILE := "mod.json"
const PREVIEW := "preview.png"
const RIGS := "rigs"
const OBSTACLES := "obstacles.json"
const SETTINGS := "settings"
const OBSTACLES_BYTES_MOST := 1024 * 1024
const OBSTACLES_MOST := 300      # kinds in one mod
const MOD_FILE_BYTES_MOST := 64 * 1024
const MODS_MOST := 2000          # folders looked at in one place
const RIGS_MOST := 200           # in one mod
const TEXT_MOST := 80            # letters in a mod's name, maker or version
const ABOUT_MOST := 2000

## Where this game keeps and looks for mods, set once as the game starts: { folder (the player's own mods
## folder, where what they share is written), folders (everywhere mods are looked for), maker_file (where
## the name they share under is kept), build (which build of the game this is), catalog (the parts),
## off_file (where the ids of the mods the player turned off are kept) }.
static var home := {}

## The mods that passed: { id, name, author, version, about, game, folder, rigs: [{ name, file, left_off }],
## obstacles: [a kind, as Obstacles keeps one, without an id], settings: { file name: its cleaned contents },
## parts: [{ shelf, id, name }] }.
var found: Array[Dictionary] = []
## The mods the player turned off, as `found` has them but with nothing read inside: no rigs, obstacles,
## settings or parts.
var off: Array[Dictionary] = []
## What was turned away: { what (a folder or a file), why }.
var refused: Array[Dictionary] = []
## Every mod looked at, found and off, in the player's load order (top wins).
var listed: Array[Dictionary] = []
var _turned_off := PackedStringArray()


## The mods in this game's folders, as they are now.
static func look() -> Mods:
	return read(home.get("folders", PackedStringArray()), home.get("catalog"))


## The name the player shares under ("" if they have not given one).
static func maker() -> String:
	var path: String = home.get("maker_file", "")
	var kept: Variant = _read_json(path, MOD_FILE_BYTES_MOST) if path != "" and FileAccess.file_exists(path) else null
	return String(kept["maker"]).left(TEXT_MOST) if kept is Dictionary and kept.get("maker") is String else ""


static func keep_maker(name: String) -> void:
	if home.get("maker_file", "") != "":
		_write_json(home["maker_file"], { "maker": name.strip_edges().left(TEXT_MOST) })


## The ids of the mods the player has turned off.
static func off_ids() -> PackedStringArray:
	var path: String = home.get("off_file", "")
	var kept: Variant = _read_json(path, MOD_FILE_BYTES_MOST) if path != "" and FileAccess.file_exists(path) else null
	var out := PackedStringArray()
	if kept is Dictionary and kept.get("off") is Array:
		for id: Variant in kept["off"]:
			if id is String and is_id(id):
				out.append(id)
	return out


## Turn a mod on or off. It takes effect the next time mods are looked for (`look`, or `read`); a part a mod
## added stays on the shelf until the game is started again, so that a rig built with it is not broken.
static func turn(id: String, on: bool) -> void:
	var path: String = home.get("off_file", "")
	if path == "":
		return
	var ids := off_ids()
	if on:
		while ids.has(id):
			ids.remove_at(ids.find(id))
	elif not ids.has(id):
		ids.append(id)
	_write_json(path, { "about": "The mods turned off on the Mods and sharing screen, by id.", "off": Array(ids) })


## Look through `folders` for mods. Rigs are checked against `catalog`, and the mods' parts are put on its
## shelves first (ModParts). A folder that is not there yet is no fault. Mods are read in the player's load
## order (`order_ids`; ones not in it yet come after, by name), so the higher one wins any clash. Of two
## copies of one mod (one id), the first found is kept and the other turned away, saying where.
static func read(folders: PackedStringArray, catalog: PartsCatalog) -> Mods:
	var mods := Mods.new()
	mods._turned_off = off_ids()
	var seen: Array[Dictionary] = []   # { folder, data, name }
	for folder in folders:
		if not DirAccess.dir_exists_absolute(folder):
			continue
		var inside := Array(DirAccess.get_directories_at(folder))
		inside.sort()
		for sub: String in inside.slice(0, MODS_MOST):
			var file := folder.path_join(sub).path_join(FILE)
			if not FileAccess.file_exists(file):
				continue   # a folder that is no mod: nothing to say
			var data: Variant = _read_json(file, MOD_FILE_BYTES_MOST)
			var from := int(data.get("format", 0)) if data is Dictionary and (data.get("format") is float or data.get("format") is int) else 0
			data = migrate(data)
			var why := _mod_fault(data)
			if why != "":
				mods.refused.append({ "what": folder.path_join(sub), "why": why })
				continue
			data["from_format"] = from
			seen.append({ "folder": folder.path_join(sub), "data": data, "i": seen.size() })
	var order := order_ids()
	var place := func(one: Dictionary) -> int:
		var at := order.find(one["data"]["id"])
		return at if at >= 0 else order.size()
	seen.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: int = place.call(a)
		var pb: int = place.call(b)
		if pa != pb:
			return pa < pb
		if pa == order.size():   # neither in the list yet: by name, the first folder first for one name
			var by_name: int = String(a["data"]["name"]).naturalnocasecmp_to(b["data"]["name"])
			return by_name < 0 if by_name != 0 else a["i"] < b["i"]
		return a["i"] < b["i"])
	for one in seen:
		mods._read_mod(one["folder"], one["data"], catalog)
	return mods


## Bring a mod.json's contents written in an older format up to this game's (FORMAT), as it is read: the
## file is not changed. Anything that is not a mod.json of a format this game knows comes back as it was,
## for `_mod_fault` to say what is wrong.
static func migrate(data: Variant) -> Variant:
	if not (data is Dictionary and (data.get("format") is float or data.get("format") is int)):
		return data
	var out: Dictionary = data.duplicate(true)
	var format := int(out["format"])
	if format < OLDEST_FORMAT or format > FORMAT:
		return out
	if format == 1:   # 1 -> 2: the build it was made with moves into made_for; which formats it used were 1s
		out["made_for"] = { "build": out.get("game", "") if out.get("game") is String else "", "formats": { "mod": 1, "rig": 1 } }
		out.erase("game")
		format = 2
	out["format"] = format
	return out


## The formats of what a mod may hold, as this game writes them: what a mod is "made for".
static func formats() -> Dictionary:
	return { "mod": FORMAT, "rig": RigModel.FORMAT }


## The ids of the mods in the player's load order, top (wins) first. Mods not in it are read after these.
static func order_ids() -> PackedStringArray:
	var path: String = home.get("order_file", "")
	var kept: Variant = _read_json(path, MOD_FILE_BYTES_MOST) if path != "" and FileAccess.file_exists(path) else null
	var out := PackedStringArray()
	if kept is Dictionary and kept.get("order") is Array:
		for id: Variant in kept["order"]:
			if id is String and is_id(id) and not out.has(id):
				out.append(id)
	return out


## Keep the load order: `ids` top first.
static func keep_order(ids: PackedStringArray) -> void:
	var path: String = home.get("order_file", "")
	if path != "":
		_write_json(path, { "about": "The load order on the Mods and sharing screen, top first: the one higher up wins.", "order": Array(ids) })


## Move a mod `by` places in the load order (-1 up, +1 down). `now`: every mod's id as listed now (`listed`).
## Returns the order as kept.
static func move(id: String, by: int, now: PackedStringArray) -> PackedStringArray:
	var ids := now.duplicate()
	var at := ids.find(id)
	if at < 0:
		return ids
	var to := clampi(at + by, 0, ids.size() - 1)
	ids.remove_at(at)
	ids.insert(to, id)
	keep_order(ids)
	return ids


## Turn every mod in `ids` on or off at once.
static func turn_all(ids: PackedStringArray, on: bool) -> void:
	var path: String = home.get("off_file", "")
	if path == "":
		return
	var off := off_ids()
	for id in ids:
		if on:
			while off.has(id):
				off.remove_at(off.find(id))
		elif not off.has(id):
			off.append(id)
	_write_json(path, { "about": "The mods turned off on the Mods and sharing screen, by id.", "off": Array(off) })


## Whether this game reads mods in a newer format than the last time it was started (a big update): the
## player is then offered to turn every mod off. The first start ever is no update.
static func formats_changed() -> bool:
	var path: String = home.get("seen_file", "")
	var kept: Variant = _read_json(path, MOD_FILE_BYTES_MOST) if path != "" and FileAccess.file_exists(path) else null
	if not (kept is Dictionary and kept.get("formats") is Dictionary):
		return false
	var now := formats()
	for key: String in now:
		var was: Variant = kept["formats"].get(key, 0)
		if (was is float or was is int) and int(was) < int(now[key]):
			return true
	return false


## Remember the formats this game reads, so that the next start knows whether they changed.
static func keep_formats_seen() -> void:
	var path: String = home.get("seen_file", "")
	if path != "":
		_write_json(path, { "about": "The mod formats the game read when it was last started.", "formats": formats() })


## What is wrong with a mod in this game, in words, or "": "outdated: ..." when what failed may be because
## it was made for an older game, "problems: ..." when it was made for this one.
static func status(one: Dictionary) -> String:
	if one.get("problems", []).is_empty():
		return ""
	var older: bool = int(one.get("from_format", FORMAT)) < FORMAT or (one.get("game", "") != "" and one.get("game", "") != home.get("build", one.get("game", "")))
	return ("Outdated: " if older else "Problems: ") + "; ".join(PackedStringArray(one["problems"]))


## How big a mod's folder is, in bytes (its files, three folders deep).
static func size_of(folder: String, depth: int = 0) -> int:
	var total := 0
	for name in DirAccess.get_files_at(folder):
		var file := FileAccess.open(folder.path_join(name), FileAccess.READ)
		if file != null:
			total += file.get_length()
	if depth < 3:
		for sub in DirAccess.get_directories_at(folder):
			total += size_of(folder.path_join(sub), depth + 1)
	return total


## A size in words: "12 KB", "3.4 MB".
static func size_words(bytes: int) -> String:
	return "%d KB" % maxi(1, ceili(bytes / 1024.0)) if bytes < 1024 * 1024 else "%.1f MB" % (bytes / 1048576.0)


## Every rig the mods hold: { name, by (its maker), mod (the mod's id), file, left_off }, in the order of
## the alphabet.
func rigs() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for mod in found:
		for rig: Dictionary in mod["rigs"]:
			out.append({ "name": rig["name"], "by": mod["author"], "mod": mod["id"], "file": rig["file"], "left_off": rig["left_off"] })
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["name"].naturalnocasecmp_to(b["name"]) < 0)
	return out


## A mod's rig as its file's contents, checked again and as built, for RigModel.read; null if the file has
## gone or no longer passes.
static func take_rig(file: String, catalog: PartsCatalog) -> Variant:
	var data: Variant = _read_json(file, RigFile.BYTES_MOST)
	return RigFile.as_built(data) if RigFile.faults(data, catalog).is_empty() else null


## Every obstacle the mods hold: { name, by, mod, kind }, in the order of the alphabet.
func obstacles() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for one in found:
		for kind: Dictionary in one["obstacles"]:
			out.append({ "name": kind["name"], "by": one["author"], "mod": one["id"], "kind": kind })
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["name"].naturalnocasecmp_to(b["name"]) < 0)
	return out


## Every set of settings the mods hold: { name (the mod's), by, mod, files: { file name: contents } }.
func settings() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for one in found:
		if not one["settings"].is_empty():
			out.append({ "name": one["name"], "by": one["author"], "mod": one["id"], "files": one["settings"] })
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["name"].naturalnocasecmp_to(b["name"]) < 0)
	return out


## What a mod holds, in words: "2 rigs, 1 obstacle, settings (soils, damage)".
static func holds(one: Dictionary) -> String:
	var out := PackedStringArray()
	if not one["rigs"].is_empty():
		out.append("%d rig%s" % [one["rigs"].size(), "" if one["rigs"].size() == 1 else "s"])
	if not one["obstacles"].is_empty():
		out.append("%d obstacle%s" % [one["obstacles"].size(), "" if one["obstacles"].size() == 1 else "s"])
	if not one["settings"].is_empty():
		out.append("settings (%s)" % SettingsFile.words(one["settings"].keys()))
	if not one.get("parts", []).is_empty():
		out.append("%d part%s" % [one["parts"].size(), "" if one["parts"].size() == 1 else "s"])
	return ", ".join(out) if not out.is_empty() else "nothing this game reads"


## Every part the mods added: { shelf, id, name, by, mod }.
func parts() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for one in found:
		for part: Dictionary in one["parts"]:
			out.append({ "shelf": part["shelf"], "id": part["id"], "name": part["name"], "by": one["author"], "mod": one["id"] })
	return out


## The mod with this id, or {} (one turned off too).
func mod(id: String) -> Dictionary:
	for one in found + off:
		if one["id"] == id:
			return one
	return {}


## One line for a report of how the game stands: the mods in use and how many were turned away.
func summary() -> String:
	var names := PackedStringArray()
	if found.is_empty() and refused.is_empty() and off.is_empty():
		return "none"
	for one in found:
		names.append("%s %s" % [one["id"], one["version"]])
	return (", ".join(names) if not names.is_empty() else "none in use") + ("" if off.is_empty() else " (%d off)" % off.size()) + ("" if refused.is_empty() else " (%d turned away)" % refused.size())


## Make a mod of one rig in `mods_folder`, to hand on: the rig as built, under its maker's name, with a
## picture if there is one. A mod the same maker shared under the same rig name before is replaced.
## Returns { ok, said, folder, id }.
static func share_rig(rig: RigModel, maker: String, mods_folder: String, picture: Image, game_build: String) -> Dictionary:
	var made := _begin_mod(plain(rig.name), rig.name, "A rig built in the RustRig garage.", maker, mods_folder, game_build, "rig")
	if not made["ok"]:
		return made
	DirAccess.make_dir_recursive_absolute(made["folder"].path_join(RIGS))
	if not rig.as_built().save_file(made["folder"].path_join(RIGS).path_join(plain(rig.name) + ".json")):
		return { "ok": false, "said": "Could not write the mod in %s." % made["folder"] }
	if picture != null and not picture.is_empty():
		picture.save_png(made["folder"].path_join(PREVIEW))
	return made


## Make a mod of obstacles (kinds, as Obstacles keeps them) under `title`. They go without their ids and
## without the places any were put down by hand: whoever takes one gets the drawing and its rules.
static func share_obstacles(kinds: Array, title: String, maker: String, mods_folder: String, game_build: String) -> Dictionary:
	var made := _begin_mod("obstacle_" + plain(title), title, "Obstacles drawn in RustRig (F3 on a drive).", maker, mods_folder, game_build, "obstacle" if kinds.size() == 1 else "obstacles")
	if not made["ok"]:
		return made
	var rows := []
	for kind: Dictionary in kinds:
		var row := kind.duplicate(true)
		row.erase("id")
		row["shape"] = Array(kind["shape"]).map(func(high: float) -> float: return snappedf(high, 0.001))
		rows.append(row)
	if not _write_json(made["folder"].path_join(OBSTACLES), { "about": "Obstacles for RustRig. shape: heights from -1 to 1, shares of `tall`, evenly spaced along `length`.", "kinds": rows }):
		return { "ok": false, "said": "Could not write the mod in %s." % made["folder"] }
	return made


## Make a mod of settings under `title`. files: { file name: where the player's own is kept }; the ones
## they have are cleaned (SettingsFile) and copied. Nothing to share is no mod.
static func share_settings(files: Dictionary, title: String, maker: String, mods_folder: String, game_build: String) -> Dictionary:
	var cleaned := {}
	for file: String in files:
		var data: Variant = SettingsFile.clean(file, _read_json(files[file], SettingsFile.BYTES_MOST))
		if data != null:
			cleaned[file] = data
	if cleaned.is_empty():
		return { "ok": false, "said": "There are no settings of your own to share yet: every slider is where the game set it." }
	var made := _begin_mod("settings_" + plain(title), title, "Settings for RustRig: %s." % SettingsFile.words(cleaned.keys()), maker, mods_folder, game_build, "settings")
	if not made["ok"]:
		return made
	var into: String = made["folder"].path_join(SETTINGS)
	DirAccess.make_dir_recursive_absolute(into)
	for old in DirAccess.get_files_at(into):   # a file the settings no longer have does not linger from the last time
		DirAccess.remove_absolute(into.path_join(old))
	for file: String in cleaned:
		if not _write_json(into.path_join(file), cleaned[file]):
			return { "ok": false, "said": "Could not write the mod in %s." % made["folder"] }
	made["said"] += " It holds your %s." % SettingsFile.words(cleaned.keys())
	return made


# Make a mod's folder and its mod.json: { ok, said, folder, id }. `slug` is the half of its id after the
# maker's; `what` names what it is in the words said ("rig", "settings").
static func _begin_mod(slug: String, title: String, about: String, maker: String, mods_folder: String, game_build: String, what: String) -> Dictionary:
	var author := maker.strip_edges().left(TEXT_MOST)
	if author == "":
		return { "ok": false, "said": "Type your name in \"Made by\" first, so people know whose it is." }
	if title.strip_edges() == "":
		return { "ok": false, "said": "Give it a name first." }
	var id := "%s.%s" % [plain(author), slug]
	var folder := mods_folder.path_join(id)
	var existing: Variant = _read_json(folder.path_join(FILE), MOD_FILE_BYTES_MOST) if FileAccess.file_exists(folder.path_join(FILE)) else null
	var version := int(String(existing.get("version", "0"))) + 1 if existing is Dictionary else 1
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		return { "ok": false, "said": "Could not make the folder %s." % folder }
	if not _write_json(folder.path_join(FILE), { "format": FORMAT, "id": id, "name": title.strip_edges().left(TEXT_MOST), "author": author, "version": str(version), "about": about,
			"made_for": { "build": game_build, "formats": formats() } }):
		return { "ok": false, "said": "Could not write the mod in %s." % folder }
	return { "ok": true, "folder": folder, "id": id, "said": "Shared: the folder \"%s\" in your mods folder is the %s, ready to hand on.%s" % [id, what, " (version %d)" % version if version > 1 else ""] }


static func _write_json(path: String, data: Dictionary) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data, "\t"))
	return true


## Text as part of a mod's id or a file's name: its letters and digits in lower case, the rest as "_".
static func plain(text: String) -> String:
	var out := ""
	for letter in text.strip_edges().to_lower():
		out += letter if (letter >= "a" and letter <= "z") or (letter >= "0" and letter <= "9") else "_"
	while out.contains("__"):
		out = out.replace("__", "_")
	out = out.trim_prefix("_").trim_suffix("_")
	return out.left(40) if out != "" else "x"


## Whether text is a mod's id: "maker.name", each side of the one dot lower-case letters, digits and "_".
static func is_id(text: String) -> bool:
	var sides := text.split(".")
	return sides.size() == 2 and sides[0] != "" and sides[1] != "" and plain(sides[0]) == sides[0] and plain(sides[1]) == sides[1]


func _read_mod(folder: String, data: Dictionary, catalog: PartsCatalog) -> void:
	if not mod(data["id"]).is_empty():
		refused.append({ "what": folder, "why": "it is another copy of the mod %s, which is used from %s" % [data["id"], mod(data["id"])["folder"]] })
		return
	var made_for: Dictionary = data.get("made_for", {})
	var one := { "id": data["id"], "name": data["name"], "author": data.get("author", "unknown"), "version": data.get("version", "1"),
			"about": data.get("about", ""), "game": made_for.get("build", ""), "folder": folder, "rigs": [], "obstacles": [], "settings": {}, "parts": [],
			"from_format": data.get("from_format", FORMAT), "problems": [], "covered": [], "bytes": size_of(folder) }
	listed.append(one)
	var refused_before := refused.size()
	if _turned_off.has(data["id"]):   # listed, with nothing read inside it
		off.append(one)
		return
	var parts_file := folder.path_join(ModParts.FILE)   # before the rigs: a rig in the mod may be built with them
	if FileAccess.file_exists(parts_file) and catalog != null:
		var made := ModParts.read(_read_json(parts_file, ModParts.BYTES_MOST), data["id"], catalog)
		for part: Dictionary in made["parts"]:
			catalog.put(part["shelf"], part["id"], part["def"])
			one["parts"].append({ "shelf": part["shelf"], "id": part["id"], "name": part["name"] })
		for note: String in made["notes"]:
			refused.append({ "what": parts_file, "why": note })
	var rigs_in := folder.path_join(RIGS)
	if DirAccess.dir_exists_absolute(rigs_in):
		var files := Array(DirAccess.get_files_at(rigs_in))
		files.sort()
		for name: String in files:
			if name.get_extension().to_lower() != "json":
				continue
			if one["rigs"].size() >= RIGS_MOST:
				refused.append({ "what": rigs_in, "why": "it holds more than %d rigs; the rest are left out" % RIGS_MOST })
				break
			var rig_file := rigs_in.path_join(name)
			var rig: Variant = _read_json(rig_file, RigFile.BYTES_MOST)
			var faults := RigFile.faults(rig, catalog) if rig != null else PackedStringArray([unreadable(rig_file, RigFile.BYTES_MOST)])
			if not faults.is_empty():
				refused.append({ "what": rig_file, "why": "; ".join(faults) })
				continue
			var rig_name := String(rig.get("name", name.get_basename()))
			var above := _higher_with("rigs", rig_name)
			if above != "":
				one["covered"].append("rig \"%s\" (%s, higher in the list, has one of that name)" % [rig_name, above])
				continue
			var left := RigFile.left_off(rig, catalog)
			if left > 0:
				one["problems"].append("%d part%s of the rig \"%s\" %s not in this game and %s left off" % [left, "" if left == 1 else "s", rig_name, "is" if left == 1 else "are", "is" if left == 1 else "are"])
			one["rigs"].append({ "name": rig_name, "file": rig_file, "left_off": left })
	for name in DirAccess.get_files_at(folder):   # a program in a mod is never opened: say so, so nobody thinks it ran
		if name.get_extension().to_lower() in ["gd", "gdc", "pck", "zip", "dll", "so", "dylib", "exe", "tscn", "scn", "tres", "res", "cs", "lua", "py", "bat", "sh"]:
			refused.append({ "what": folder.path_join(name), "why": "left alone: a mod holds numbers and pictures only, and nothing in it is ever run" })
	var obstacles_file := folder.path_join(OBSTACLES)
	if FileAccess.file_exists(obstacles_file):
		var held: Variant = _read_json(obstacles_file, OBSTACLES_BYTES_MOST)
		if not (held is Dictionary and held.get("kinds") is Array and held["kinds"].size() <= OBSTACLES_MOST):
			refused.append({ "what": obstacles_file, "why": "it is not a list of at most %d obstacles" % OBSTACLES_MOST })
		else:
			for row: Variant in held["kinds"]:
				var fault := Obstacles.fault(row)
				if fault != "":
					refused.append({ "what": obstacles_file, "why": "one of its obstacles is left out: %s" % fault })
				elif _higher_with("obstacles", row["name"]) != "":
					one["covered"].append("obstacle \"%s\" (%s, higher in the list, has one of that name)" % [row["name"], _higher_with("obstacles", row["name"])])
				else:
					one["obstacles"].append(Obstacles.as_shared(row))
	var settings_in := folder.path_join(SETTINGS)
	if DirAccess.dir_exists_absolute(settings_in):
		var files := Array(DirAccess.get_files_at(settings_in))
		files.sort()
		for name: String in files.slice(0, 40):
			if name.get_extension().to_lower() != "json":
				continue
			var path := settings_in.path_join(name)
			if not SettingsFile.is_name(name):
				refused.append({ "what": path, "why": "it is not one of the game's settings files (soil_tuning, land_tuning, damage_tuning, route_scale or route_scale_<map>)" })
				continue
			var held: Variant = _read_json(path, SettingsFile.BYTES_MOST)
			var cleaned: Variant = SettingsFile.clean(name, held) if held != null else null
			if held == null:
				refused.append({ "what": path, "why": unreadable(path, SettingsFile.BYTES_MOST) })
			elif cleaned == null:
				refused.append({ "what": path, "why": SettingsFile.fault(name) })
			else:
				one["settings"][name] = cleaned
	for row in refused.slice(refused_before):   # what of its own failed here is why it is outdated, or broken
		if not String(row["why"]).begins_with("left alone"):
			one["problems"].append("%s: %s" % [String(row["what"]).trim_prefix(folder).trim_prefix("/"), row["why"]])
	found.append(one)


# The id of a mod read before this one (higher in the load order) that has a rig or obstacle (`what`) of
# this name, or "".
func _higher_with(what: String, name: String) -> String:
	for one in found:
		for thing: Dictionary in one[what]:
			if String(thing["name"]).to_lower() == name.to_lower():
				return one["id"]
	return ""


# What is wrong with a mod.json's contents ("" if nothing).
static func _mod_fault(data: Variant) -> String:
	if not (data is Dictionary):
		return "its %s cannot be read" % FILE
	if not (data.get("format") is float or data.get("format") is int):
		return "its %s does not say which format it is written in" % FILE
	if int(data["format"]) > FORMAT:
		return "\"%s\" is made for a newer game (mod format %d; this game reads up to %d): update the game to use it" % [String(data.get("name", "?")).left(TEXT_MOST), int(data["format"]), FORMAT]
	if int(data["format"]) != FORMAT:
		return "it is written in a mod format this game no longer reads (%d)" % int(data["format"])
	if not (data.get("id") is String and is_id(data["id"])):
		return "its id is not of the form maker.name in lower-case letters, digits and _"
	if not (data.get("name") is String and data["name"].strip_edges() != "" and data["name"].length() <= TEXT_MOST):
		return "it has no name, or one over %d letters" % TEXT_MOST
	if data.has("made_for") and not (data["made_for"] is Dictionary and data["made_for"].get("build", "") is String and String(data["made_for"].get("build", "")).length() <= TEXT_MOST
			and data["made_for"].get("formats", {}) is Dictionary):
		return "what it says it was made for is not a build and formats"
	for key: String in ["author", "version"]:
		if data.has(key) and not (data[key] is String and data[key].length() <= TEXT_MOST):
			return "its %s is not a short piece of text" % key
	if data.has("about") and not (data["about"] is String and data["about"].length() <= ABOUT_MOST):
		return "what it says about itself is not text of at most %d letters" % ABOUT_MOST
	return ""


## Make a zip of a mod's folder in the mods folder's `zips` folder, to hand on as one file. Returns { ok, said, file }.
static func zip_mod(one: Dictionary, mods_folder: String) -> Dictionary:
	var into := mods_folder.path_join(ZIPS)
	DirAccess.make_dir_recursive_absolute(into)
	var path := into.path_join("%s-%s.zip" % [one["id"], plain(String(one["version"]))])
	var zip := ZIPPacker.new()
	if zip.open(path) != OK:
		return { "ok": false, "said": "Could not make %s." % path }
	var count := _zip_folder(zip, one["folder"], String(one["id"]), 0)
	zip.close()
	return { "ok": true, "file": path, "said": "Zipped: %s (%d files). Send that one file; whoever gets it drops it in their mods folder." % [ProjectSettings.globalize_path(path), count] }


static func _zip_folder(zip: ZIPPacker, folder: String, inside: String, depth: int) -> int:
	var count := 0
	for name in DirAccess.get_files_at(folder):
		if not ZIP_KINDS.has(name.get_extension().to_lower()):
			continue
		zip.start_file(inside.path_join(name))
		zip.write_file(FileAccess.get_file_as_bytes(folder.path_join(name)))
		zip.close_file()
		count += 1
	if depth < 3:
		for sub in DirAccess.get_directories_at(folder):
			count += _zip_folder(zip, folder.path_join(sub), inside.path_join(sub), depth + 1)
	return count


## Unpack every mod zip dropped in the mods folder (at its top) into a folder of its own, so it is read like
## any other mod. A zip is taken in only if it holds one mod.json that passes; only data and pictures come
## out of it (ZIP_KINDS), and nothing is written outside the mod's own folder. A newer version of a mod
## already there takes its place; the same or an older one is passed by. The zip itself is left where it is.
## Returns { taken: [ids], refused: [{ what, why }] }.
static func take_in_zips(mods_folder: String) -> Dictionary:
	var out := { "taken": [], "refused": [] }
	if not DirAccess.dir_exists_absolute(mods_folder):
		return out
	for name in DirAccess.get_files_at(mods_folder):
		if name.get_extension().to_lower() != "zip":
			continue
		var path := mods_folder.path_join(name)
		var why := _take_in_zip(path, mods_folder, out)
		if why != "":
			out["refused"].append({ "what": path, "why": why })
	return out


static func _take_in_zip(path: String, mods_folder: String, out: Dictionary) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > ZIP_BYTES_MOST:
		return "it cannot be opened, or is over %d MB" % (ZIP_BYTES_MOST / 1048576)
	file.close()
	var zip := ZIPReader.new()
	if zip.open(path) != OK:
		return "it is not a zip the game can open"
	var names := zip.get_files()
	if names.size() > ZIP_FILES_MOST:
		zip.close()
		return "it holds more than %d files" % ZIP_FILES_MOST
	var top := ""   # where its mod.json is: at the top, or in one folder
	for entry in names:
		if entry.get_file() == FILE and entry.count("/") <= 1:
			if top != "" and top != entry.get_base_dir():
				zip.close()
				return "it holds more than one mod; zip each on its own"
			top = entry.get_base_dir()
	var json := JSON.new()
	var data: Variant = migrate(json.data if names.has(top.path_join(FILE)) and json.parse(zip.read_file(top.path_join(FILE)).get_string_from_utf8()) == OK else null)
	var fault := _mod_fault(data) if names.has(top.path_join(FILE)) else "there is no %s in it" % FILE
	if fault != "":
		zip.close()
		return fault
	var folder := mods_folder.path_join(data["id"])
	var there: Variant = migrate(_read_json(folder.path_join(FILE), MOD_FILE_BYTES_MOST)) if FileAccess.file_exists(folder.path_join(FILE)) else null
	if there is Dictionary and there.get("id") == data["id"] and String(there.get("version", "1")).naturalnocasecmp_to(String(data.get("version", "1"))) >= 0:
		zip.close()
		return ""   # already in, as new or newer: nothing to do or say
	if DirAccess.dir_exists_absolute(folder) and not (there is Dictionary and there.get("id") == data["id"]):
		zip.close()
		return "the folder %s is there already and is not this mod" % data["id"]
	var total := 0
	var writes := {}
	for entry in names:
		if entry.ends_with("/") or (top != "" and not entry.begins_with(top + "/")):
			continue
		var inner := entry.trim_prefix(top + "/") if top != "" else entry
		if inner.begins_with("/") or inner.contains("..") or inner.contains("\\") or inner.contains(":") or inner.count("/") > 3 or not ZIP_KINDS.has(inner.get_extension().to_lower()):
			continue   # outside the mod, too deep, or something other than data and pictures: left in the zip
		var bytes := zip.read_file(entry)
		total += bytes.size()
		if total > ZIP_BYTES_MOST:
			zip.close()
			return "unpacked it is over %d MB" % (ZIP_BYTES_MOST / 1048576)
		writes[inner] = bytes
	zip.close()
	if there != null:
		_remove_tree(folder)
	for inner: String in writes:
		DirAccess.make_dir_recursive_absolute(folder.path_join(inner).get_base_dir())
		var written := FileAccess.open(folder.path_join(inner), FileAccess.WRITE)
		if written == null:
			return "could not write %s" % folder.path_join(inner)
		written.store_buffer(writes[inner])
		written.close()
	out["taken"].append(data["id"])
	return ""


# Delete a folder and everything in it (a mod's own folder, being replaced by a newer version).
static func _remove_tree(folder: String) -> void:
	for sub in DirAccess.get_directories_at(folder):
		_remove_tree(folder.path_join(sub))
	for name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)


## Why a file `_read_json` gave nothing for could not be read, in words.
static func unreadable(path: String, bytes_most: int) -> String:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return "it cannot be opened"
	if file.get_length() > bytes_most:
		return "it is %d KB, over the %d KB a file of its kind may be" % [ceili(file.get_length() / 1024.0), bytes_most / 1024]
	return "it is not written as JSON the game can read (a bracket or comma out of place?)"


# A JSON file's contents, or null if it is missing, too big or broken. Says nothing: the caller gives the reason.
static func _read_json(path: String, bytes_most: int) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > bytes_most:
		return null
	var json := JSON.new()
	return json.data if json.parse(file.get_as_text()) == OK else null
