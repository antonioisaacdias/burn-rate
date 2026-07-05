class_name Market
extends RefCounted

const ARCHETYPES := {"price_aggressor": 0.8, "innovator": 0.6, "consolidator": 0.4}

var competitors: Array = []
var params: Dictionary
var rng: RandomNumberGenerator


func _init(balance: Dictionary, market_rng: RandomNumberGenerator) -> void:
	params = balance["market"]
	rng = market_rng
	var names: Array = params["competitor_names"]
	var keys := ARCHETYPES.keys()
	for i in range(int(params["competitor_count"])):
		var archetype: String = keys[i % keys.size()]
		(
			competitors
			. append(
				{
					"name": names[i % names.size()],
					"archetype": archetype,
					"aggression": ARCHETYPES[archetype] * rng.randf_range(0.8, 1.2),
				}
			)
		)


func tick(world_state: Dictionary, bubble: Bubble) -> Dictionary:
	var pressure := 0.0
	if not competitors.is_empty():
		for c in competitors:
			pressure += c["aggression"]
		pressure = pressure / competitors.size() * rng.randf_range(0.9, 1.1)
	var demand: float = (
		(1.0 + params["base_growth"])
		* (1.0 - world_state["interest_rate"] * params["interest_drag"])
	)
	var salary_index := 1.0
	if bubble != null and bubble.is_active() and bubble.phase >= Bubble.Phase.HYPE:
		salary_index += params["bubble_salary_bonus"]
	return {
		"demand_multiplier": maxf(demand, 0.5),
		"competition_pressure": pressure,
		"market_salary_index": salary_index,
	}
