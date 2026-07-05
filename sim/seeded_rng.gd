class_name SeededRng
extends RefCounted

const FNV_OFFSET := -3750763034362895579
const FNV_PRIME := 1099511628211

var base_seed: int


func _init(seed_value: int) -> void:
	base_seed = seed_value


func stream(stream_name: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = _fnv1a(str(base_seed) + ":" + stream_name)
	return rng


func _fnv1a(text: String) -> int:
	var h := FNV_OFFSET
	for byte in text.to_utf8_buffer():
		h ^= byte
		h *= FNV_PRIME
	return h
