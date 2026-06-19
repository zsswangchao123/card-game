extends RefCounted
class_name GameDataManager


func load_json(path: String) -> Variant:
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if parsed == null:
		push_error("Could not parse JSON: " + path)
	return parsed
