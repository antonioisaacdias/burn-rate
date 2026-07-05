class_name Bubble
extends RefCounted

enum Phase { EMERGING, HYPE, PEAK, RESOLVED }

var display_name: String
var substance: float
var phase: int = Phase.EMERGING
var age: int = 0
var viable: bool = false
var params: Dictionary
var rng: RandomNumberGenerator


func _init(bubble_name: String, balance: Dictionary, bubble_rng: RandomNumberGenerator) -> void:
	display_name = bubble_name
	params = balance["bubble"]
	rng = bubble_rng
	substance = rng.randf_range(0.0, 100.0)


func tick() -> void:
	if phase == Phase.RESOLVED:
		return
	age += 1
	var durations: Array = params["phase_durations"]
	var threshold := 0
	for i in range(mini(phase + 1, durations.size())):
		threshold += int(durations[i])
	if age >= threshold:
		phase += 1
		if phase == Phase.RESOLVED:
			viable = substance >= params["viability_threshold"]


func signal_sample(quality: float) -> float:
	var noise_scale: float = params["signal_noise"] * (1.0 - quality)
	return clampf(substance + rng.randfn(0.0, noise_scale), 0.0, 100.0)


func is_active() -> bool:
	return phase != Phase.RESOLVED
