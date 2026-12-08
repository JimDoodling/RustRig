extends SceneTree
## Writes rebuild/ENGINE_NOTICES.txt: the engine's own list of the third-party work built into it, which
## make_credits.py puts in the CREDITS.txt that ships beside the game. Run it again when the engine changes
## (game_check says when the file is stale):
##   godot --headless --path game -s tools/engine_notices.gd


func _initialize() -> void:
	var path := ProjectSettings.globalize_path("res://").path_join("../ENGINE_NOTICES.txt").simplify_path()
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % path)
	else:
		file.store_string(CreditsScreen.engine_notices())
		print("Wrote %s" % path)
	quit()
