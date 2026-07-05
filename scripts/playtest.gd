extends SceneTree


func _init() -> void:
	var seed_value := 42
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		seed_value = int(args[0])
	var sim := Simulation.new(seed_value, Balance.load_data(), DeckLoader.load_deck())
	for t in range(120):
		var report := sim.advance_turn({"product": 0.6, "infra": 0.4}, _decisions(sim))
		_print_turn(report, sim)
		if sim.pending_event != null:
			sim.choose(0)
		if sim.is_game_over():
			print("=== GAME OVER no turno %d ===" % report["turn"])
			break
	quit()


func _decisions(sim: Simulation) -> Dictionary:
	var marketing := 5.0
	if sim.last_dre.has("revenue"):
		marketing = sim.last_dre["revenue"] * 0.1
	return {
		"hire": 0,
		"fire": 0,
		"price_delta": 0.0,
		"marketing_spend": marketing,
		"take_debt": 0.0,
		"pay_debt": 0.0,
		"bubble_stance": "explore",
	}


func _print_turn(report: Dictionary, sim: Simulation) -> void:
	var dre: Dictionary = report["dre"]
	var line := (
		"T%03d cash=%.0f rev=%.0f profit=%.0f morale=%.0f custs=%.0f"
		% [
			report["turn"],
			dre["cash"],
			dre["revenue"],
			dre["profit"],
			sim.company.morale,
			sim.company.customers,
		]
	)
	var bubble_info: Dictionary = report["bubble"]
	if bubble_info["active"]:
		line += " | bolha:%s fase=%d" % [bubble_info["name"], bubble_info["phase"]]
	if report["event"] != null:
		line += " | EVENTO: %s" % report["event"]["title"]
	print(line)
