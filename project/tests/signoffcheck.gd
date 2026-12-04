extends SceneTree
## asset sign-off: an asset unticked in the Asset Studio loads blank in the game (same size, see-through); ticked
## again it loads as itself. The test leaves art/signoff.json as it found it.
## Prints SIGNOFFCHECK lines and "SIGNOFFCHECK PASS" / "SIGNOFFCHECK FAIL"
var fails := []
func _check(ok: bool, what: String) -> void:
	print("SIGNOFFCHECK %s %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		fails.append(what)
func _initialize() -> void:
	var had := FileAccess.file_exists(Signoff.FILE)
	var saved := FileAccess.get_file_as_string(Signoff.FILE) if had else ""
	var p := "res://art/ui/dash/pod.png"
	var real: Texture2D = load(p)
	_check(real is CompressedTexture2D and Signoff.signed(p), "everything starts ticked and loads as itself")
	Signoff.set_signed(p, false)
	_check(not Signoff.signed(p) and Signoff.off_list().has(p), "unticking is stored")
	var node := Signoff.new()
	node.install()
	var blank = ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_IGNORE)
	_check(blank is ImageTexture and Vector2i(blank.get_size()) == Vector2i(real.get_size()), "an unticked texture loads blank, the same size (%s)" % [blank])
	var other = ResourceLoader.load("res://icon.svg", "", ResourceLoader.CACHE_MODE_IGNORE) if ResourceLoader.exists("res://icon.svg") else real
	_check(not (other is ImageTexture), "other assets load as themselves")
	Signoff.set_signed(p, true)
	node.install()
	var back = ResourceLoader.load(p, "", ResourceLoader.CACHE_MODE_IGNORE)
	_check(back is CompressedTexture2D, "ticked again it loads as itself")
	node.free()
	if had:
		var f := FileAccess.open(Signoff.FILE, FileAccess.WRITE); f.store_string(saved)
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Signoff.FILE))
	Signoff.reload()
	print("SIGNOFFCHECK PASS" if fails.is_empty() else "SIGNOFFCHECK FAIL (%d failures)" % fails.size())
	quit(0 if fails.is_empty() else 1)
