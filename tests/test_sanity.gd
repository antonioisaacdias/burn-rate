extends GutTest


func _heuristic_decisions(sim: Simulation) -> Dictionary:
	var marketing := 0.0
	if sim.last_dre.has("revenue"):
		marketing = sim.last_dre["revenue"] * 0.1
	var hire := 0
	if sim.company.cash > sim.company.headcount * sim.company.avg_salary * 6.0:
		hire = 1
	var fire := 0
	if sim.last_dre.has("runway") and sim.last_dre["runway"] < 4.0 and sim.company.headcount > 2:
		fire = 1
	return {
		"hire": hire,
		"fire": fire,
		"price_delta": 0.0,
		"marketing_spend": marketing,
		"take_debt": 0.0,
		"pay_debt": 0.0,
		"bubble_stance": "explore",
	}


func test_economy_survives_long_runs_without_exploding() -> void:
	var balance := Balance.load_data()
	var deck := DeckLoader.load_deck()
	var survivals := []
	for seed_value in range(20):
		var sim := Simulation.new(seed_value, balance, deck)
		var lived := 0
		for t in range(400):
			var report := sim.advance_turn(
				{"product": 0.6, "infra": 0.4}, _heuristic_decisions(sim)
			)
			if sim.pending_event != null:
				sim.choose(0)
			var dre: Dictionary = report["dre"]
			for key in dre:
				assert_true(
					is_finite(dre[key]), "non-finite %s seed %d turn %d" % [key, seed_value, t]
				)
			assert_lt(absf(sim.company.cash), 1.0e9, "cash exploded seed %d" % seed_value)
			if sim.is_game_over():
				break
			lived = t + 1
		survivals.append(lived)
	var total := 0
	for s in survivals:
		total += s
	var avg := float(total) / survivals.size()
	gut.p("average survival: %.1f turns, min %d, max %d" % [avg, survivals.min(), survivals.max()])
	assert_gt(avg, 12.0, "economy too brutal, average survival %.1f" % avg)
	assert_true(survivals.min() < 400 or avg > 100.0, "nobody ever dies, economy has no teeth")
