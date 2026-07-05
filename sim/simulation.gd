class_name Simulation
extends RefCounted

var balance: Dictionary
var world: World
var market: Market
var company: Company
var events: EventSystem
var bubble: Bubble = null
var bubble_history: Array = []
var bubble_rng: RandomNumberGenerator
var turn: int = 0
var pending_event: Variant = null
var last_market_state: Dictionary = {}
var last_dre: Dictionary = {}


func _init(seed_value: int, balance_data: Dictionary, deck: Array) -> void:
	balance = balance_data
	var seeds := SeededRng.new(seed_value)
	world = World.new(balance, seeds.stream("world"))
	market = Market.new(balance, seeds.stream("market"))
	company = Company.new(balance)
	events = EventSystem.new(deck, balance, seeds.stream("events"))
	bubble_rng = seeds.stream("bubble")


func advance_turn(alloc: Dictionary, decisions: Dictionary) -> Dictionary:
	turn += 1
	var world_state := world.tick()
	_update_bubble()
	last_market_state = market.tick(world_state, bubble)
	var ctx := world_state.duplicate()
	ctx.merge(last_market_state)
	ctx["bubble"] = bubble
	last_dre = company.tick(alloc, decisions, ctx)
	events.tick_scheduled(company)
	if pending_event == null:
		pending_event = events.draw(state_snapshot())
	return {
		"turn": turn,
		"dre": last_dre,
		"event": pending_event,
		"world": world_state,
		"market": last_market_state,
		"bubble": bubble_state(),
	}


func choose(option_index: int) -> void:
	if pending_event == null:
		return
	events.apply_option(pending_event["options"][option_index], company)
	pending_event = null


func is_game_over() -> bool:
	return not company.alive


func state_snapshot() -> Dictionary:
	var runway := 999.0
	if last_dre.has("runway"):
		runway = last_dre["runway"]
	var bubble_phase := -1.0
	if bubble != null and bubble.is_active():
		bubble_phase = float(bubble.phase)
	return {
		"company.cash": company.cash,
		"company.morale": company.morale,
		"company.reputation": company.reputation,
		"company.product_quality": company.product_quality,
		"company.tech_debt": company.tech_debt,
		"company.customers": company.customers,
		"company.runway": runway,
		"world.regulation": world.regulation,
		"world.inflation": world.inflation,
		"market.salary_index": last_market_state.get("market_salary_index", 1.0),
		"bubble.phase": bubble_phase,
	}


func bubble_state() -> Dictionary:
	if bubble == null:
		return {"active": false, "name": "", "phase": -1}
	return {"active": bubble.is_active(), "name": bubble.display_name, "phase": bubble.phase}


func _update_bubble() -> void:
	if bubble != null and bubble.is_active():
		bubble.tick()
		if not bubble.is_active():
			company.resolve_bubble(bubble.viable)
			bubble_history.append({"name": bubble.display_name, "viable": bubble.viable})
		return
	if bubble_rng.randf() < balance["bubble"]["spawn_chance"]:
		bubble = Bubble.new("Wave %d" % (bubble_history.size() + 1), balance, bubble_rng)
