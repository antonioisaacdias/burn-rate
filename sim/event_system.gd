class_name EventSystem
extends RefCounted

var deck: Array
var limits: Dictionary
var rng: RandomNumberGenerator
var fired: Dictionary = {}
var scheduled: Array = []


func _init(events: Array, balance: Dictionary, event_rng: RandomNumberGenerator) -> void:
	deck = events
	limits = balance["event_limits"]
	rng = event_rng


func draw(state: Dictionary) -> Variant:
	var pool := []
	for e in deck:
		if not fired.has(e["id"]) and _matches(e["trigger"], state):
			pool.append(e)
	if pool.is_empty():
		return null
	var chosen: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	fired[chosen["id"]] = true
	return chosen


func apply_option(option: Dictionary, company: Company) -> void:
	for effect in option["effects"]:
		apply_effect(effect, company)
	for d in option["delayed"]:
		scheduled.append({"turns": int(d["turns"]), "effects": d["effects"]})


func tick_scheduled(company: Company) -> void:
	var remaining := []
	for item in scheduled:
		item["turns"] -= 1
		if item["turns"] <= 0:
			for effect in item["effects"]:
				apply_effect(effect, company)
		else:
			remaining.append(item)
	scheduled = remaining


func apply_effect(effect: Dictionary, company: Company) -> void:
	var target: String = effect["target"]
	if not limits.has(target):
		return
	var cap: float = limits[target]
	var amount: float = clampf(effect["amount"], -cap, cap)
	match target:
		"company.cash":
			company.cash += amount
		"company.morale":
			company.morale = clampf(company.morale + amount, 0.0, 100.0)
		"company.reputation":
			company.reputation = clampf(company.reputation + amount, 0.0, 100.0)
		"company.product_quality":
			company.product_quality = clampf(company.product_quality + amount, 0.0, 100.0)
		"company.tech_debt":
			company.tech_debt = clampf(company.tech_debt + amount, 0.0, 100.0)
		"company.customers":
			company.customers = maxf(company.customers + amount, 0.0)
		"company.headcount":
			company.headcount = maxi(company.headcount + int(amount), 1)


func _matches(conditions: Array, state: Dictionary) -> bool:
	for c in conditions:
		if not state.has(c["path"]):
			return false
		var value: float = state[c["path"]]
		match c["op"]:
			"<":
				if value >= c["value"]:
					return false
			">":
				if value <= c["value"]:
					return false
	return true
