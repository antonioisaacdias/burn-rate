extends GutTest


func test_deck_loads_and_is_well_formed() -> void:
	var deck := DeckLoader.load_deck()
	assert_gte(deck.size(), 20)
	var limits: Dictionary = Balance.load_data()["event_limits"]
	var valid_paths := {
		"company.cash": true,
		"company.morale": true,
		"company.reputation": true,
		"company.product_quality": true,
		"company.tech_debt": true,
		"company.customers": true,
		"company.headcount": true,
		"company.runway": true,
		"world.regulation": true,
		"world.inflation": true,
		"market.salary_index": true,
		"bubble.phase": true,
	}
	var ids := {}
	for e in deck:
		assert_false(ids.has(e["id"]), "duplicate id " + str(e["id"]))
		ids[e["id"]] = true
		assert_true(e.has("trigger") and e.has("options") and e.has("urgency") and e.has("title"))
		for t in e["trigger"]:
			assert_true(t["op"] == "<" or t["op"] == ">", str(e["id"]) + " bad op " + str(t["op"]))
			assert_true(valid_paths.has(t["path"]), str(e["id"]) + " bad path " + str(t["path"]))
		assert_between(e["options"].size(), 2, 4)
		for o in e["options"]:
			for eff in o["effects"]:
				assert_true(
					limits.has(eff["target"]), str(e["id"]) + " bad target " + str(eff["target"])
				)
			for d in o["delayed"]:
				for eff in d["effects"]:
					assert_true(limits.has(eff["target"]), str(e["id"]) + " bad delayed target")
