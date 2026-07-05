class_name World
extends RefCounted

var turn: int = 0
var interest_rate: float
var inflation: float
var regulation: float
var params: Dictionary
var rng: RandomNumberGenerator


func _init(balance: Dictionary, world_rng: RandomNumberGenerator) -> void:
	params = balance["world"]
	rng = world_rng
	interest_rate = params["interest_base"]
	inflation = params["inflation_base"]
	regulation = params["regulation_base"]


func tick() -> Dictionary:
	turn += 1
	var phase: float = TAU * float(turn) / float(params["cycle_period"])
	var noise: float = params["noise"]
	interest_rate = clampf(
		params["interest_base"] + params["interest_amp"] * sin(phase) + rng.randfn(0.0, noise),
		0.0,
		0.3
	)
	inflation = clampf(
		(
			params["inflation_base"]
			+ params["inflation_amp"] * sin(phase + 1.7)
			+ rng.randfn(0.0, noise)
		),
		-0.02,
		0.25
	)
	regulation = clampf(regulation + rng.randfn(0.0, params["regulation_drift"]), 0.0, 1.0)
	return snapshot()


func snapshot() -> Dictionary:
	return {
		"interest_rate": interest_rate,
		"inflation": inflation,
		"regulation": regulation,
		"funding_availability": clampf(1.0 - interest_rate * 5.0, 0.0, 1.0),
		"cost_multiplier": 1.0 + inflation,
		"compliance_cost": regulation * params["compliance_scale"],
	}
