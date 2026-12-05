class_name JsonFile
## Reads a JSON data file and says exactly where it is broken if it does not parse.


static func read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		push_error("Data file is missing: %s" % path)
		return null
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		push_error("%s, line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return null
	return json.data


static func vec(pair: Variant) -> Vector2:
	return Vector2(pair[0], pair[1])
