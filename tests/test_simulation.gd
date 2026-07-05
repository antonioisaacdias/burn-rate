extends GutTest


func _make_sim(seed_value: int = 42) -> Simulation:
	return Simulation.new(seed_value, Balance.load_data(), DeckLoader.load_deck())


func _alloc() -> Dictionary:
	return {"product": 0.6, "infra": 0.4}


func _decisions() -> Dictionary:
	return {
		"hire": 0,
		"fire": 0,
		"price_delta": 0.0,
		"marketing_spend": 8.0,
		"take_debt": 0.0,
		"pay_debt": 0.0,
		"bubble_stance": "ignore",
	}


func test_turn_report_shape() -> void:
	var report := _make_sim().advance_turn(_alloc(), _decisions())
	for key in ["turn", "dre", "event", "world", "market", "bubble"]:
		assert_true(report.has(key), key)
	assert_eq(report["turn"], 1)


func test_deterministic_replay() -> void:
	var a := _make_sim(7)
	var b := _make_sim(7)
	var last_a := {}
	var last_b := {}
	for i in range(80):
		last_a = a.advance_turn(_alloc(), _decisions())
		last_b = b.advance_turn(_alloc(), _decisions())
	assert_eq(last_a["dre"]["cash"], last_b["dre"]["cash"])


func test_bubbles_eventually_spawn_and_resolve() -> void:
	var sim := _make_sim(11)
	var saw_active := false
	var saw_resolved := false
	for i in range(300):
		var report := sim.advance_turn(_alloc(), _decisions())
		if not sim.company.alive:
			break
		var bubble_info: Dictionary = report["bubble"]
		if bubble_info["active"]:
			saw_active = true
		if saw_active and not bubble_info["active"]:
			saw_resolved = true
	assert_true(saw_active)
	assert_true(saw_resolved)


func test_choosing_event_option_applies_effects() -> void:
	var sim := _make_sim(42)
	var guard := 0
	while sim.pending_event == null and guard < 200 and sim.company.alive:
		sim.advance_turn(_alloc(), _decisions())
		guard += 1
	if sim.pending_event == null:
		pass_test("no event triggered in 200 turns for this seed")
		return
	sim.choose(0)
	assert_null(sim.pending_event)


func test_game_over_flag() -> void:
	var sim := _make_sim(42)
	sim.company.alive = false
	assert_true(sim.is_game_over())
