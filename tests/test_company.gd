extends GutTest

var balance: Dictionary


func before_each() -> void:
	balance = Balance.load_data()


func _ctx(overrides: Dictionary = {}) -> Dictionary:
	var ctx := {
		"interest_rate": 0.08,
		"inflation": 0.05,
		"regulation": 0.2,
		"funding_availability": 0.6,
		"cost_multiplier": 1.05,
		"compliance_cost": 6.0,
		"demand_multiplier": 1.0,
		"competition_pressure": 0.6,
		"market_salary_index": 1.0,
		"bubble": null,
	}
	ctx.merge(overrides, true)
	return ctx


func _alloc() -> Dictionary:
	return {"product": 0.6, "infra": 0.4}


func _decisions(overrides: Dictionary = {}) -> Dictionary:
	var d := {
		"hire": 0,
		"fire": 0,
		"price_delta": 0.0,
		"marketing_spend": 5.0,
		"take_debt": 0.0,
		"pay_debt": 0.0,
		"bubble_stance": "ignore",
	}
	d.merge(overrides, true)
	return d


func test_tick_produces_complete_dre() -> void:
	var c := Company.new(balance)
	var dre := c.tick(_alloc(), _decisions(), _ctx())
	for key in [
		"revenue",
		"payroll",
		"infra",
		"marketing",
		"compliance",
		"interest",
		"profit",
		"cash",
		"runway"
	]:
		assert_true(dre.has(key), key)
		assert_true(is_finite(dre[key]), key)


func test_firing_hits_morale() -> void:
	var c := Company.new(balance)
	var before := c.morale
	c.tick(_alloc(), _decisions({"fire": 2}), _ctx())
	assert_lt(c.morale, before)
	assert_eq(c.headcount, 3)


func test_low_quality_bleeds_customers() -> void:
	var c := Company.new(balance)
	c.product_quality = 5.0
	var before := c.customers
	c.tick(_alloc(), _decisions({"marketing_spend": 0.0}), _ctx())
	assert_lt(c.customers, before)


func test_all_in_on_viable_bubble_pays_off() -> void:
	var c := Company.new(balance)
	var bubble := Bubble.new("X", balance, SeededRng.new(1).stream("bubble"))
	bubble.phase = Bubble.Phase.HYPE
	var before := c.customers
	for i in range(5):
		c.tick(_alloc(), _decisions({"bubble_stance": "all_in"}), _ctx({"bubble": bubble}))
	assert_gt(c.bubble_customers, 0.0)
	c.resolve_bubble(true)
	assert_gt(c.customers, before)
	assert_eq(c.bubble_customers, 0.0)


func test_all_in_collapse_hurts() -> void:
	var c := Company.new(balance)
	var bubble := Bubble.new("X", balance, SeededRng.new(1).stream("bubble"))
	bubble.phase = Bubble.Phase.PEAK
	c.tick(_alloc(), _decisions({"bubble_stance": "all_in"}), _ctx({"bubble": bubble}))
	var cash_before := c.cash
	var morale_before := c.morale
	c.resolve_bubble(false)
	assert_lt(c.cash, cash_before)
	assert_lt(c.morale, morale_before)


func test_ignoring_peak_bubble_costs_reputation() -> void:
	var c := Company.new(balance)
	var bubble := Bubble.new("X", balance, SeededRng.new(1).stream("bubble"))
	bubble.phase = Bubble.Phase.PEAK
	var before := c.reputation
	c.tick(_alloc(), _decisions(), _ctx({"bubble": bubble}))
	assert_lt(c.reputation, before)


func test_bankruptcy_without_funding_kills() -> void:
	var c := Company.new(balance)
	c.cash = 1.0
	c.tick(_alloc(), _decisions({"marketing_spend": 500.0}), _ctx({"funding_availability": 0.0}))
	assert_false(c.alive)


func test_emergency_debt_saves_when_funding_open() -> void:
	var c := Company.new(balance)
	c.cash = 1.0
	c.tick(_alloc(), _decisions({"marketing_spend": 500.0}), _ctx({"funding_availability": 0.9}))
	assert_true(c.alive)
	assert_gt(c.debt, 0.0)


func test_rescue_turn_reports_post_rescue_cash() -> void:
	var c := Company.new(balance)
	c.cash = 1.0
	var dre := c.tick(
		_alloc(), _decisions({"marketing_spend": 500.0}), _ctx({"funding_availability": 0.9})
	)
	assert_true(c.alive)
	assert_eq(dre["cash"], c.cash)
	assert_gte(dre["cash"], 0.0)
