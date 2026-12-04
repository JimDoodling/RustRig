class_name KreaClient
extends Node
## Talks to Krea's public API (https://api.krea.ai) for the Asset Studio's Generate mode.
##   - models: every /generate/image/<provider>/<model> path with its request schema and USD prices, from Krea's own
##     OpenAPI spec (bundled in krea_models.json, refreshed with refresh_models())
##   - submit(): one request = one image; poll_job() waits for it; download() saves the picture
##   - upload(): a local reference image becomes a Krea asset URL (cached, so the same file isn't sent twice)
## The API key is the user's own (Krea > API > tokens), typed into the Generate settings and kept in user://krea.cfg,
## or taken from the KREA_API_KEY environment variable. API use is billed to the API balance, which Krea keeps apart
## from the plan's compute units.

signal status(text: String)

const DEFAULT_BASE := "https://api.krea.ai"
const SPEC_URL := "https://api.krea.ai/openapi.json"
const CFG := "user://krea.cfg"
const MODELS_CACHE := "user://krea_models.json"
const UPLOADS := "user://krea_uploads.json"
const SPEND := "user://krea_spend.json"
const DONE := ["completed", "failed", "cancelled"]

var base_url := DEFAULT_BASE
var api_key := ""
var models: Array = []          # [{id, name, description, required, properties, pricing}]
var models_date := ""
var poll_every := 3.0           # seconds between job checks
var log_enabled := true         # tests turn the spend log off
var _uploads := {}

func _ready() -> void:
	load_settings()
	load_models()
	var u = _read_json(UPLOADS)
	_uploads = u if u is Dictionary else {}

# ---------------- settings ----------------
func load_settings() -> void:
	var c := ConfigFile.new(); c.load(CFG)
	api_key = String(c.get_value("krea", "api_key", ""))
	if api_key == "": api_key = OS.get_environment("KREA_API_KEY")
	base_url = String(c.get_value("krea", "base_url", DEFAULT_BASE))

func save_settings() -> void:
	if not log_enabled: return          # off in tests: nothing written to the real user folder
	var c := ConfigFile.new(); c.load(CFG)
	c.set_value("krea", "api_key", api_key)
	c.set_value("krea", "base_url", base_url)
	c.save(CFG)

func has_key() -> bool:
	return api_key.strip_edges() != ""

# ---------------- models ----------------
func load_models() -> void:
	var d = _read_json(MODELS_CACHE)
	if not (d is Dictionary and d.get("models") is Array and not d.models.is_empty()):
		d = _read_json("res://scripts/studio/krea_models.json")
	if d is Dictionary:
		models = d.get("models", [])
		models_date = String(d.get("fetched", ""))

func model(id: String) -> Dictionary:
	for m in models:
		if m.id == id: return m
	return {}

## download Krea's current OpenAPI spec and keep the image models from it (new models and prices appear)
func refresh_models() -> String:
	status.emit("Fetching Krea's model list...")
	var r := await _http(HTTPClient.METHOD_GET, SPEC_URL, PackedByteArray(), false)
	if r.code != 200 or not r.json is Dictionary:
		return "Could not fetch the model list (%s)" % _why(r)
	var out: Array = []
	var paths: Dictionary = r.json.get("paths", {})
	for p in paths:
		if not String(p).begins_with("/generate/image/"): continue
		var op: Dictionary = paths[p].get("post", {})
		var sc: Dictionary = op.get("requestBody", {}).get("content", {}).get("application/json", {}).get("schema", {})
		var props: Dictionary = sc.get("properties", {})
		if not props.has("prompt"): continue
		var pr: Array = []
		for x in op.get("x-krea-pricing", {}).get("price_points", []):
			pr.append({"amount": x.get("amount", 0.0), "dims": x.get("dimensions", {})})
		out.append({"id": String(p).trim_prefix("/generate/image/"), "name": op.get("summary", ""), "description": op.get("description", ""),
			"required": sc.get("required", []), "properties": props, "pricing": pr})
	if out.is_empty(): return "The model list came back empty"
	models = out
	models_date = Time.get_date_string_from_system()
	var f := FileAccess.open(MODELS_CACHE, FileAccess.WRITE)
	f.store_string(JSON.stringify({"source": SPEC_URL, "fetched": models_date, "models": out}))
	f.close()
	return ""

## the USD price of one request with these settings (-1 when Krea's spec gives none), and whether it is a "from" price
static func price(m: Dictionary, params: Dictionary, refs: int) -> Array:
	var pts: Array = m.get("pricing", [])
	if pts.is_empty(): return [-1.0, false]
	# a setting left at the model default is priced at that default
	var props: Dictionary = m.get("properties", {})
	var eff := params.duplicate()
	for k in props:
		if not eff.has(k) and props[k] is Dictionary and props[k].has("default"): eff[k] = props[k].default
	var res := String(eff.get("resolution", ""))
	var tier := res.to_lower()
	if res == "" and eff.has("width"):
		var side := maxf(float(eff.get("width", 1024)), float(eff.get("height", 1024)))
		tier = "1k" if side <= 1100 else ("1.5k" if side <= 1600 else ("2k" if side <= 2200 else "4k"))
		res = tier.to_upper()
	if res == "": res = "1K"; tier = "1k"
	var known := {"resolution": res, "resolutionTier": tier, "quality": eff.get("quality", null),
		"k2BillingTier": "srefs" if refs > 0 else "text-to-image", "referenceImageCount": refs, "hasBaseImage": false,
		"hasCharacterRefs": false, "mode": eff.get("mode", "standard")}
	var best := -1; var best_score := -1
	for i in pts.size():
		var dims: Dictionary = pts[i].dims
		var score := 0; var ok := true
		for k in dims:
			if known.has(k) and known[k] != null:
				if str(known[k]) == str(dims[k]): score += 1
				else: ok = false
		# equal matches (a setting we can't tell): take the dearer, so the price shown is never too low
		if ok and (score > best_score or (score == best_score and float(pts[i].amount) > float(pts[best].amount))):
			best = i; best_score = score
	if best >= 0: return [float(pts[best].amount), false]
	var lo := INF
	for p in pts: lo = minf(lo, float(p.amount))
	return [lo, true]

# ---------------- jobs ----------------
## start one image; returns {job_id} or {error}
func submit(model_id: String, body: Dictionary, cancel_flag: Dictionary = {}) -> Dictionary:
	var tries := 0
	while true:
		if cancel_flag.get("stop", false): return {"error": "stopped"}
		var r := await _http(HTTPClient.METHOD_POST, base_url + "/generate/image/" + model_id, JSON.stringify(body).to_utf8_buffer())
		if r.code == 429 and tries < 6:
			tries += 1
			status.emit("Krea is busy (too many at once); trying again in %d s" % (tries * 5))
			for _w in tries * 5:
				if cancel_flag.get("stop", false): return {"error": "stopped"}
				await get_tree().create_timer(1.0).timeout
			continue
		if r.code == 200 and r.json is Dictionary and r.json.has("job_id"):
			return {"job_id": String(r.json.job_id), "status": r.json.get("status", "")}
		return {"error": _why(r)}
	return {}

## wait for a job to finish; returns the job ({status, result, error ...}) or {error}
func poll_job(job_id: String, cancel_flag: Dictionary = {}, max_wait := 600.0) -> Dictionary:
	var fails := 0
	var t0 := Time.get_ticks_msec()
	while true:
		var too_long := (Time.get_ticks_msec() - t0) / 1000.0 > max_wait
		if cancel_flag.get("stop", false) or too_long:
			# cancel, then look again: a job that finished meanwhile is billed and is kept
			await _http(HTTPClient.METHOD_DELETE, base_url + "/jobs/" + job_id, PackedByteArray())
			var r2 := await _http(HTTPClient.METHOD_GET, base_url + "/jobs/" + job_id, PackedByteArray())
			if r2.code == 200 and r2.json is Dictionary and String(r2.json.get("status", "")) == "completed": return r2.json
			if r2.code != 200: return {"status": "cancelled", "unsure": true}
			if too_long: return {"status": "cancelled", "error": {"code": "timeout"}, "timed_out": true}
			return {"status": "cancelled"}
		var r := await _http(HTTPClient.METHOD_GET, base_url + "/jobs/" + job_id, PackedByteArray())
		if r.code == 200 and r.json is Dictionary:
			fails = 0
			var st := String(r.json.get("status", ""))
			if st in DONE: return r.json
			status.emit("Generating... %s" % st)
		else:
			fails += 1
			if fails > 5:
				# give up, but don't leave it running to be billed unseen
				await _http(HTTPClient.METHOD_DELETE, base_url + "/jobs/" + job_id, PackedByteArray())
				return {"error": "%s (job %s cancelled; check it on krea.ai if unsure)" % [_why(r), job_id]}
		await get_tree().create_timer(poll_every).timeout
	return {}

## the picture URLs of a finished job (Krea gives a list of strings, a list of {url}, or a map)
static func result_urls(job: Dictionary) -> Array:
	var res = job.get("result")
	var out: Array = []
	if res is Dictionary and res.has("urls"):
		var u = res.urls
		if u is Array:
			for x in u:
				if x is String: out.append(x)
				elif x is Dictionary and x.has("url") and x.get("type", "model") != "preview": out.append(String(x.url))
		elif u is Dictionary:
			for k in u: out.append(String(u[k]))
	return out

static func job_error(job: Dictionary) -> String:
	var e = job.get("error")
	if e is Dictionary:
		var code := String(e.get("code", "internal"))
		var why := {"content_policy": "the prompt or image was refused by the model's content filter",
			"insufficient_balance": "the API balance is empty: top it up at krea.ai/app/api",
			"model_unavailable": "the model is unavailable right now", "timeout": "it took too long",
			"invalid_request": "a setting was not accepted", "validation_failed": "a setting was not accepted"}
		return "%s%s" % [why.get(code, code), (" (%s)" % e.get("param")) if e.get("param") else ""]
	return String(job.get("status", "failed"))

func download(url: String, dest: String) -> bool:
	DirAccess.make_dir_recursive_absolute(dest.get_base_dir())
	# into a .part file first, so a failed download never leaves a broken picture behind
	var part := dest + ".part"
	var h := HTTPRequest.new(); h.download_file = part; h.timeout = 180; add_child(h)
	if h.request(url) != OK:
		h.queue_free(); return false
	var res: Array = await h.request_completed
	h.queue_free()
	var ok: bool = res[0] == HTTPRequest.RESULT_SUCCESS and res[1] == 200 and FileAccess.file_exists(part)
	if ok: ok = DirAccess.rename_absolute(part, dest) == OK
	if not ok and FileAccess.file_exists(part): DirAccess.remove_absolute(part)
	return ok

## a local image as a Krea asset URL (for reference images); cached by file and its modified time
func upload(path: String) -> String:
	var key := "%s|%s|%d" % [base_url, path, FileAccess.get_modified_time(path)]
	if _uploads.has(key): return _uploads[key]
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty(): return ""
	var boundary := "----ironroad%d" % Time.get_ticks_usec()
	var body := PackedByteArray()
	body.append_array(("--%s\r\nContent-Disposition: form-data; name=\"file\"; filename=\"%s\"\r\nContent-Type: %s\r\n\r\n" % [
		boundary, path.get_file(), {"jpg": "image/jpeg", "jpeg": "image/jpeg", "webp": "image/webp"}.get(path.get_extension().to_lower(), "image/png")]).to_utf8_buffer())
	body.append_array(bytes)
	body.append_array(("\r\n--%s--\r\n" % boundary).to_utf8_buffer())
	status.emit("Uploading %s..." % path.get_file())
	var r := await _http(HTTPClient.METHOD_POST, base_url + "/assets", body, true, "multipart/form-data; boundary=" + boundary)
	if r.code == 200 and r.json is Dictionary and r.json.has("image_url"):
		_uploads[key] = String(r.json.image_url)
		if log_enabled:      # off in tests: nothing written to the real user folder
			var f := FileAccess.open(UPLOADS, FileAccess.WRITE); f.store_string(JSON.stringify(_uploads)); f.close()
		return _uploads[key]
	status.emit("Upload failed: %s" % _why(r))
	return ""

# ---------------- spend log (what this tool has spent, by its own count) ----------------
func log_spend(model_id: String, usd: float) -> void:
	if not log_enabled: return
	var d = _read_json(SPEND)
	if not d is Array and FileAccess.file_exists(SPEND):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(SPEND), ProjectSettings.globalize_path(SPEND) + ".bad")
	var rows: Array = d if d is Array else []
	# usd < 0: the spec had no price for it; logged so the count shows it happened
	rows.append({"t": Time.get_datetime_string_from_system(), "model": model_id, "usd": usd if usd >= 0 else null, "unpriced": usd < 0})
	var f := FileAccess.open(SPEND, FileAccess.WRITE); f.store_string(JSON.stringify(rows)); f.close()

func month_spend() -> float:
	var d = _read_json(SPEND)
	var ym := Time.get_datetime_string_from_system().left(7)
	var t := 0.0
	if d is Array:
		for r in d:
			if String(r.get("t", "")).begins_with(ym) and r.get("usd") != null: t += float(r.get("usd"))
	return t

func month_unpriced() -> int:
	var d = _read_json(SPEND)
	var ym := Time.get_datetime_string_from_system().left(7)
	var n := 0
	if d is Array:
		for r in d:
			if String(r.get("t", "")).begins_with(ym) and r.get("unpriced", false): n += 1
	return n

# ---------------- plumbing ----------------
func _http(method: int, url: String, body: PackedByteArray, auth := true, ctype := "application/json") -> Dictionary:
	var h := HTTPRequest.new(); h.timeout = 120; add_child(h)
	var hdr := PackedStringArray(["Accept: application/json", "User-Agent: IRONROAD-AssetStudio"])
	if auth: hdr.append("Authorization: Bearer " + api_key.strip_edges())
	if not body.is_empty(): hdr.append("Content-Type: " + ctype)
	var err := h.request_raw(url, hdr, method, body)
	if err != OK:
		h.queue_free(); return {"code": 0, "error": "could not connect (%s)" % error_string(err)}
	var res: Array = await h.request_completed
	h.queue_free()
	var out := {"code": int(res[1]), "result": int(res[0])}
	var txt := (res[3] as PackedByteArray).get_string_from_utf8()
	out["text"] = txt
	out["json"] = JSON.parse_string(txt) if txt.length() > 0 and txt.length() < 4000000 else null
	return out

static func _why(r: Dictionary) -> String:
	if r.has("error"): return String(r.error)
	if int(r.get("result", 0)) != HTTPRequest.RESULT_SUCCESS: return "no connection (is the internet up?)"
	var j = r.get("json")
	var msg := ""
	if j is Dictionary:
		msg = String(j.get("message", j.get("error", "")))
		if j.get("details") is Array and not j.details.is_empty():
			msg += " " + ", ".join(j.details.map(func(x): return "%s: %s" % [x.get("field", "?"), x.get("message", "")] if x is Dictionary else str(x)))
	match int(r.code):
		401: return "the API key was not accepted (check it in Generate settings)"
		402: return "out of API balance: Krea bills the API apart from your plan's credits; top up at krea.ai/app/api"
		404: return "Krea doesn't know that model any more (refresh the model list)"
		410: return "that model has been retired (refresh the model list)"
		422: return "a setting was not accepted: " + msg
		429: return "too many requests at once; try again shortly"
	return "HTTP %d %s" % [r.code, msg]

static func _read_json(p: String):
	if not FileAccess.file_exists(p): return null
	return JSON.parse_string(FileAccess.get_file_as_string(p))
