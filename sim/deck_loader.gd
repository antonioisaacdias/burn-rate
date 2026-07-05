class_name DeckLoader
extends RefCounted


static func load_deck(path: String = "res://data/events.json") -> Array:
	var text := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	assert(parsed != null, "events data missing or malformed at: " + path)
	return parsed
