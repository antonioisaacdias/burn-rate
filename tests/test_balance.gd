extends GutTest


func test_loads_balance_json() -> void:
	var data := Balance.load_data()
	assert_true(data.has("world"))
	assert_true(data.has("company"))
	assert_true(data.has("market"))
	assert_true(data.has("bubble"))
	assert_true(data.has("event_limits"))
	assert_gt(float(data["company"]["start_cash"]), 0.0)
