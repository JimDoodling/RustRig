class_name RigCode
## A rig as a share code: one line of text to paste in a chat or a forum, that the garage turns back into
## the rig. It is the rig as built (no damage, no marks of a drive), its numbers rounded to the millimetre,
## packed (zstd) and written in letters and digits that survive being pasted (base64, url-safe), after a
## prefix that says what it is and which format: "RR1-". A code is someone else's rig like any in a mod: it
## is checked (RigFile.faults) before the game trusts it, and nothing in it is ever run.

const PREFIX := "RR1-"
const BYTES_MOST := RigFile.BYTES_MOST   # unpacked


## The share code for a rig file's contents (RigModel.to_data of a rig as built).
static func make(data: Dictionary) -> String:
	var text := JSON.stringify(_rounded(RigFile.as_built(data)), "", false)
	var bytes := text.to_utf8_buffer()
	var packed := bytes.compress(FileAccess.COMPRESSION_ZSTD)
	var head := PackedByteArray()   # how long it is unpacked, so that it can be unpacked without guessing
	head.resize(4)
	head.encode_u32(0, bytes.size())
	return PREFIX + Marshalls.raw_to_base64(head + packed).replace("+", "-").replace("/", "_").trim_suffix("=").trim_suffix("=")


## A code turned back into a rig file's contents: { ok, data, said }. Whatever was pasted round the code
## (spaces, line breaks, quotes) is passed over; anything else wrong is said in plain words.
static func read(pasted: String, catalog: PartsCatalog) -> Dictionary:
	var at := pasted.find(PREFIX)
	if at < 0:
		return { "ok": false, "said": "That is not a rig code: a rig code starts with %s." % PREFIX }
	var code := ""
	for letter in pasted.substr(at + PREFIX.length()):
		if (letter >= "A" and letter <= "Z") or (letter >= "a" and letter <= "z") or (letter >= "0" and letter <= "9") or letter == "-" or letter == "_":
			code += letter
		elif letter in [" ", "\n", "\r", "\t"]:
			continue
		else:
			break
	if code.length() > BYTES_MOST:
		return { "ok": false, "said": "That rig code is far too long to be a rig." }
	code = code.replace("-", "+").replace("_", "/")
	while code.length() % 4 != 0:
		code += "="
	var raw := Marshalls.base64_to_raw(code)
	if raw.size() < 5:
		return { "ok": false, "said": "That rig code is cut short: copy all of it." }
	var size := raw.decode_u32(0)
	if size <= 0 or size > BYTES_MOST:
		return { "ok": false, "said": "That rig code is not one this game can read (cut short, or changed?)." }
	var bytes := raw.slice(4).decompress(size, FileAccess.COMPRESSION_ZSTD)
	if bytes.size() != size:
		return { "ok": false, "said": "That rig code is cut short or has a letter changed: copy all of it again." }
	var json := JSON.new()
	if json.parse(bytes.get_string_from_utf8()) != OK:
		return { "ok": false, "said": "That rig code is not one this game can read (cut short, or changed?)." }
	var faults := RigFile.faults(json.data, catalog)
	if not faults.is_empty():
		return { "ok": false, "said": "That rig cannot be built here: %s." % "; ".join(faults) }
	return { "ok": true, "data": RigFile.as_built(json.data), "left_off": RigFile.left_off(json.data, catalog),
			"said": "\"%s\" is on the floor from its rig code." % String(json.data.get("name", "A rig")) }


# Every number to the millimetre (or a thousandth): shorter, and nothing a rig needs finer.
static func _rounded(value: Variant) -> Variant:
	if value is float:
		return snappedf(value, 0.001)
	if value is Array:
		return value.map(func(one: Variant) -> Variant: return _rounded(one))
	if value is Dictionary:
		var out := {}
		for key: Variant in value:
			out[key] = _rounded(value[key])
		return out
	return value
