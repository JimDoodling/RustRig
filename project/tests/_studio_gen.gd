extends SceneTree
## dev: the Generate mode against a local mock of Krea's API (no key, no credits): recipe prompt, model settings from
## the schema, prices, references uploaded and sent, job polling, download, sidecar, and the price check before
## anything but Turbo
var s: Control
var f := 0
var out := ""
var fails := 0
var srv := TCPServer.new()
var conns: Array = []
var bufs := {}
var got: Array = []           # [method, path, body]
var polls := 0
const PORT := 18765

func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	srv.listen(PORT, "127.0.0.1")
	s = load("res://scenes/studio.tscn").instantiate()
	root.add_child(s)

func _ok(what: String, c: bool) -> void:
	print("STUDIO %s %s" % ["ok  " if c else "FAIL", what])
	if not c: fails += 1

func _serve() -> void:
	while srv.is_connection_available():
		var c := srv.take_connection(); conns.append(c); bufs[c] = PackedByteArray()
	for c in conns.duplicate():
		c.poll()
		var n: int = c.get_available_bytes()
		if n > 0: bufs[c].append_array(c.get_data(n)[1])
		var b: PackedByteArray = bufs[c]
		var txt := b.get_string_from_ascii()
		var he := txt.find("\r\n\r\n")
		if he < 0: continue
		var head := txt.left(he)
		var clen := 0
		for line in head.split("\r\n"):
			if line.to_lower().begins_with("content-length:"): clen = int(line.split(":")[1].strip_edges())
		if b.size() < he + 4 + clen: continue
		var first := head.split("\r\n")[0].split(" ")
		var body := b.slice(he + 4, he + 4 + clen)
		got.append([first[0], first[1], body.get_string_from_utf8() if not first[1].begins_with("/assets") else "<multipart %d bytes>" % body.size(), head])
		var code := 200; var ctype := "application/json"; var resp := PackedByteArray()
		var base := "http://127.0.0.1:%d" % PORT
		if first[1] == "/assets": resp = JSON.stringify({"id": "a1", "image_url": base + "/ref.png", "uploaded_at": "x", "width": 1, "height": 1, "size_bytes": 1, "mime_type": "image/png"}).to_utf8_buffer()
		elif first[1].begins_with("/generate/image/"): resp = JSON.stringify({"job_id": "job-1", "status": "queued"}).to_utf8_buffer()
		elif first[1] == "/jobs/job-1":
			polls += 1
			var j := {"job_id": "job-1", "status": "processing", "result": null} if polls < 2 else {"job_id": "job-1", "status": "completed", "result": {"urls": [base + "/out.png"]}}
			resp = JSON.stringify(j).to_utf8_buffer()
		elif first[1] == "/out.png":
			var im := Image.create_empty(320, 180, false, Image.FORMAT_RGBA8); im.fill(Color(0.8, 0.4, 0.2)); resp = im.save_png_to_buffer(); ctype = "image/png"
		else: code = 404; resp = "{}".to_utf8_buffer()
		var hdr := "HTTP/1.1 %d OK\r\nContent-Type: %s\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % [code, ctype, resp.size()]
		c.put_data(hdr.to_utf8_buffer()); c.put_data(resp)
		c.disconnect_from_host(); conns.erase(c); bufs.erase(c)

func _process(_d: float) -> bool:
	_serve()
	f += 1
	var g: StudioGenPanel = s.gen
	match f:
		5:
			g.krea.base_url = "http://127.0.0.1:%d" % PORT; g.krea.api_key = "test-key"; g.krea.poll_every = 0.2; g.krea.log_enabled = false
			g.out_root = out.path_join("generated")
			g.krea._uploads = {}
			s._set_mode(2)
			_ok("Generate mode shows the panel, no side dock", s.tabs.current_tab == 2 and not s._side.visible)
			g._pick_recipe(0)
			var p := g.prompt_edit.text
			_ok("parts recipe prompt: count, items without numbers, white, style", p.contains("5 separate vehicle parts") and p.contains("rusty V8") and not p.contains("(1)") and p.contains("pure white background") and p.contains("rust, sand"))
			_ok("the house style starts its sentence with a capital", p.contains(". Flat hand-painted"))
			_ok("Turbo with the recipe's settings", g.model_id == "krea/krea-2/medium-turbo" and g.mparams.get("aspect_ratio") == "16:9" and g.mparams.get("creativity") == "medium")
			_ok("Turbo price $0.015", is_equal_approx(g._price_one()[0], 0.015))
			g._add_ref(ProjectSettings.globalize_path("res://art/parts/pp_anchor.png"))
			_ok("with a reference: the style-reference price ($0.0175)", is_equal_approx(g._price_one()[0], 0.0175))
			g._generate()
		59:
			if g._busy and f < 2000: f -= 1; return false      # wait for the job (the mock takes a few polls)
		60:
			_ok("finished (busy %s)" % g._busy, not g._busy)
			var gen_req: Array = []
			for r in got: if String(r[1]).begins_with("/generate/image/"): gen_req = r
			_ok("the reference was uploaded first", got.size() > 0 and got[0][1] == "/assets")
			_ok("sent to the Turbo path", gen_req.size() > 0 and gen_req[1] == "/generate/image/krea/krea-2/medium-turbo")
			var body = JSON.parse_string(gen_req[2]) if gen_req.size() > 0 else {}
			_ok("body: prompt, 16:9, 1K, medium, style reference at 0.5", body is Dictionary and String(body.prompt).contains("separate vehicle parts") and body.aspect_ratio == "16:9" and body.resolution == "1K"
				and body.creativity == "medium" and body.image_style_references.size() == 1 and is_equal_approx(float(body.image_style_references[0].strength), 0.5))
			_ok("bearer key sent", gen_req.size() > 0 and String(gen_req[3]).contains("Authorization: Bearer test-key"))
			var files: Array = []
			var dir := out.path_join("generated/parts")
			if DirAccess.dir_exists_absolute(dir):
				for fn in DirAccess.get_files_at(dir): files.append(fn)
			_ok("picture and its settings saved (%s)" % ", ".join(files), files.any(func(x): return x.ends_with(".png")) and files.any(func(x): return x.ends_with(".json")))
			_ok("result listed first", g.results.item_count > 0 and String(g.results.get_item_metadata(0)).begins_with(dir))
			# other models: settings follow each model's schema
			g._pick_recipe(3)    # backdrop layer: 2.35:1
			_ok("backdrop recipe: far template, magenta", g.prompt_edit.text.contains("far distance") and g.prompt_edit.text.contains("#FF00FF"))
			g._pick_model("google/nano-banana-2")
			_ok("nano banana 2: 2.35:1 becomes its nearest ratio (%s), $0.08 at 1K" % g.mparams.get("aspect_ratio"), g.mparams.get("aspect_ratio") == "21:9" and is_equal_approx(g._price_one()[0], 0.08))
			_ok("its style references go in image_urls", g._ref_prop()[0] == "image_urls")
			g._pick_model("bytedance/seedream-5-lite")
			_ok("seedream: width / height from the ratio (%s x %s)" % [g.mparams.get("width"), g.mparams.get("height")], int(g.mparams.get("width", 0)) == 1536 and int(g.mparams.get("height", 0)) == 656)
			var n0 := got.size()
			g._pick_model("google/nano-banana-2")
			g._generate()
			s.set_meta("n0", n0)
		64:
			var dlg := false
			for c in s.get_children(): if c is ConfirmationDialog and c.visible and String(c.dialog_text).contains("$"): dlg = true; c.hide()
			_ok("a pricier model asks first, with the price, and sends nothing", dlg and got.size() == s.get_meta("n0"))
			g._pick_recipe(2)
			_ok("people recipe on magenta, 4 characters", g.prompt_edit.text.contains("4 different") and g.prompt_edit.text.contains("magenta"))
			# the critics' fixes: settings a model doesn't offer, size limits, prices of model defaults
			g._pick_model("ideogram/ideogram-4.5")
			_ok("ideogram 4.5: the recipe's 1K is dropped (it only does 2K): %s" % str(g.mparams.get("resolution")), g.mparams.get("resolution", "") != "1K")
			_ok("ideogram 4.5 at its default quality (high) is not priced as very low ($%s)" % str(g._price_one()[0]), g._price_one()[0] > 0.05)
			g._pick_model("bfl/flux-1.1-pro")
			_ok("flux 1.1 pro: width / height within its 1440 limit (%s x %s)" % [g.mparams.get("width"), g.mparams.get("height")], int(g.mparams.get("width", 9999)) <= 1440 and int(g.mparams.get("height", 9999)) <= 1440)
			var parts_dir := out.path_join("generated/parts")
			_ok("no download leftovers", Array(DirAccess.get_files_at(parts_dir)).all(func(x): return not x.ends_with(".part")))
			g._pick_recipe(2)
			g.results.select(0); g._sync_after()
			_ok("a parts result: Split pieces on, Split people and Cut & install off", not g.after_btns.pieces.disabled and g.after_btns.people.disabled and g.after_btns.backdrop.disabled)
			_ok("the picked result shows big in the middle", g.view_tex.texture != null)
			# a variant starts from a base picture: image_url and strength go with it
			for i in g.recipes.size(): if g.recipes[i].id == "variant": g._pick_recipe(i)
			_ok("variant recipe shows the Base picture section", g.base_box.visible)
			g._set_base(ProjectSettings.globalize_path("res://art/parts/pp_anchor.png"))
			var vb: Dictionary = g.request_body([], "https://example.invalid/base.png")
			_ok("variant body: image_url and strength 0.55", g._sends_base() and vb.get("image_url") == "https://example.invalid/base.png" and is_equal_approx(float(vb.get("strength", 0)), 0.55))
			g._pick_recipe(0)
			_ok("other recipes hide it and send no strength", not g.base_box.visible and not g.request_body([]).has("strength") and not g.request_body([]).has("image_url"))
			g.filter_pick.select(1); g.filter_pick.item_selected.emit(1)
			var all_parts := true
			for i in g.results.item_count: all_parts = all_parts and String(g.results.get_item_metadata(i)).get_base_dir().get_file() == "parts"
			_ok("results filter: this recipe only", all_parts and g.results.item_count > 0)
			g.filter_pick.select(0); g.filter_pick.item_selected.emit(0)
			g._pending_tile("Picture 1 of 1
sending...")
			_ok("a tile shows the picture on its way", g.results.get_item_text(0).begins_with("Picture 1"))
			g._pending_tile("")
			_ok("and goes when it lands", g._pending == -1 and not g.results.get_item_text(0).begins_with("Picture"))
			# the API key dialog: fits the window with its buttons showing, and Enter saves
			var key0: String = g.krea.api_key
			g._ask_key()
			var kd: ConfirmationDialog = null
			for c in s.get_children(): if c is ConfirmationDialog and c.title == "Krea API key": kd = c
			var win := root.get_visible_rect().size
			_ok("API key dialog fits the window (%s in %s)" % [kd.size if kd else "none", win], kd != null and kd.size.y < win.y and kd.size.x < win.x and kd.get_ok_button().is_visible_in_tree())
			var kle: LineEdit = kd.find_children("*", "LineEdit", true, false)[0]
			kle.text = "typed-key"; kle.text_submitted.emit("typed-key")
			_ok("Enter in the key box saves it", g.krea.api_key == "typed-key" and g.key_lbl.text == "API key set.")
			g.krea.api_key = key0
			_ok("sentence case and items without a full stop", StudioGenPanel._sentence_case("a. b c. d") == "A. B c. D")
		70:
			root.get_viewport().get_texture().get_image().save_png(out + "/studio_generate.png")
			print("STUDIO gen fails: ", fails)
			quit(1 if fails > 0 else 0)
	return false
