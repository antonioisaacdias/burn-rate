class_name Balance
extends RefCounted


static func load_data(path: String = "res://data/balance.json") -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	assert(parsed != null, "balance data missing or malformed at: " + path)
	return parsed
