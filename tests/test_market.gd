extends GutTest

var balance: Dictionary


func before_each() -> void:
	balance = Balance.load_data()


func _make_market(seed_value: int = 42) -> Market:
	return Market.new(balance, SeededRng.new(seed_value).stream("market"))


func _world_state() -> Dictionary:
	return World.new(balance, SeededRng.new(42).stream("world")).tick()


func test_spawns_competitors() -> void:
	var m: Market = _make_market()
	assert_eq(m.competitors.size(), int(balance["market"]["competitor_count"]))
	for c in m.competitors:
		assert_true(Market.ARCHETYPES.has(c["archetype"]))


func test_tick_returns_modifiers() -> void:
	var state: Dictionary = _make_market().tick(_world_state(), null)
	for key in ["demand_multiplier", "competition_pressure", "market_salary_index"]:
		assert_true(state.has(key), key)
	assert_eq(state["market_salary_index"], 1.0)


func test_zero_competitors_yields_zero_pressure() -> void:
	var b := balance.duplicate(true)
	b["market"]["competitor_count"] = 0
	var state: Dictionary = Market.new(b, SeededRng.new(1).stream("market")).tick(
		_world_state(), null
	)
	assert_true(is_finite(state["competition_pressure"]))
	assert_eq(state["competition_pressure"], 0.0)


func test_bubble_hype_inflates_salaries() -> void:
	var bubble := Bubble.new("X", balance, SeededRng.new(1).stream("bubble"))
	bubble.phase = Bubble.Phase.HYPE
	var state: Dictionary = _make_market().tick(_world_state(), bubble)
	assert_gt(state["market_salary_index"], 1.0)
