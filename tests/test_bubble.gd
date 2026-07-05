extends GutTest

var balance: Dictionary


func before_each() -> void:
	balance = Balance.load_data()


func _make_bubble(seed_value: int = 7) -> Bubble:
	return Bubble.new("Neural Fridges", balance, SeededRng.new(seed_value).stream("bubble"))


func test_substance_is_hidden_but_bounded() -> void:
	var b := _make_bubble()
	assert_between(b.substance, 0.0, 100.0)


func test_phases_advance_to_resolution() -> void:
	var b := _make_bubble()
	assert_eq(b.phase, Bubble.Phase.EMERGING)
	for i in range(30):
		b.tick()
	assert_eq(b.phase, Bubble.Phase.RESOLVED)
	assert_false(b.is_active())


func test_viability_follows_substance() -> void:
	var b := _make_bubble()
	b.substance = 90.0
	for i in range(30):
		b.tick()
	assert_true(b.viable)
	var c := _make_bubble()
	c.substance = 10.0
	for i in range(30):
		c.tick()
	assert_false(c.viable)


func test_signal_sample_noisy_but_bounded() -> void:
	var b := _make_bubble()
	for i in range(100):
		assert_between(b.signal_sample(0.5), 0.0, 100.0)


func test_high_quality_signal_is_tighter() -> void:
	var b := _make_bubble()
	b.substance = 50.0
	var spread_low := 0.0
	var spread_high := 0.0
	for i in range(200):
		spread_low += absf(b.signal_sample(0.0) - 50.0)
		spread_high += absf(b.signal_sample(0.9) - 50.0)
	assert_lt(spread_high, spread_low)
