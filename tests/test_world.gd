extends GutTest

var balance: Dictionary


func before_each() -> void:
	balance = Balance.load_data()


func _make_world(seed_value: int = 42) -> World:
	return World.new(balance, SeededRng.new(seed_value).stream("world"))


func test_tick_returns_derived_modifiers() -> void:
	var state: Dictionary = _make_world().tick()
	for key in [
		"interest_rate",
		"inflation",
		"regulation",
		"funding_availability",
		"cost_multiplier",
		"compliance_cost"
	]:
		assert_true(state.has(key), key)


func test_deterministic_for_same_seed() -> void:
	var a: World = _make_world()
	var b: World = _make_world()
	for i in range(50):
		a.tick()
		b.tick()
	assert_eq(a.interest_rate, b.interest_rate)


func test_values_stay_bounded_long_run() -> void:
	var w: World = _make_world()
	for i in range(1000):
		var s: Dictionary = w.tick()
		assert_between(s["interest_rate"], 0.0, 0.3)
		assert_between(s["regulation"], 0.0, 1.0)
		assert_true(is_finite(s["cost_multiplier"]))
