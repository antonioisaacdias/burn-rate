extends GutTest

var balance: Dictionary


func before_each() -> void:
	balance = Balance.load_data()


func _deck() -> Array:
	return [
		{
			"id": "crunch",
			"urgency": "urgent",
			"title": "Crunch",
			"text": "t",
			"trigger": [{"path": "company.morale", "op": "<", "value": 40.0}],
			"options":
			[
				{
					"label": "push",
					"effects": [{"target": "company.morale", "amount": -10.0}],
					"delayed":
					[
						{
							"turns": 2,
							"effects": [{"target": "company.product_quality", "amount": 8.0}]
						}
					],
				},
				{
					"label": "rest",
					"effects": [{"target": "company.morale", "amount": 5.0}],
					"delayed": []
				},
			],
		},
	]


func _system() -> EventSystem:
	return EventSystem.new(_deck(), balance, SeededRng.new(3).stream("events"))


func test_trigger_gates_eligibility() -> void:
	var es := _system()
	assert_null(es.draw({"company.morale": 80.0}))
	assert_not_null(es.draw({"company.morale": 20.0}))


func test_event_fires_once() -> void:
	var es := _system()
	assert_not_null(es.draw({"company.morale": 20.0}))
	assert_null(es.draw({"company.morale": 20.0}))


func test_apply_option_immediate_and_delayed() -> void:
	var es := _system()
	var c := Company.new(balance)
	var e: Dictionary = es.draw({"company.morale": 20.0})
	var morale_before := c.morale
	var quality_before := c.product_quality
	es.apply_option(e["options"][0], c)
	assert_eq(c.morale, morale_before - 10.0)
	es.tick_scheduled(c)
	assert_eq(c.product_quality, quality_before)
	es.tick_scheduled(c)
	assert_eq(c.product_quality, quality_before + 8.0)


func test_effects_clamped_to_limits() -> void:
	var es := _system()
	var c := Company.new(balance)
	var cash_before := c.cash
	es.apply_effect({"target": "company.cash", "amount": -99999.0}, c)
	assert_eq(c.cash, cash_before - balance["event_limits"]["company.cash"])
