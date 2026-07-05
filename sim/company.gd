class_name Company
extends RefCounted

var cash: float
var debt: float = 0.0
var headcount: int
var avg_salary: float
var morale: float
var seniority: float
var product_quality: float
var tech_debt: float
var reputation: float
var customers: float
var bubble_customers: float = 0.0
var price: float
var bubble_stance: String = "ignore"
var alive: bool = true
var params: Dictionary


func _init(balance: Dictionary) -> void:
	params = balance["company"]
	cash = params["start_cash"]
	headcount = int(params["start_headcount"])
	avg_salary = params["start_salary"]
	morale = params["start_morale"]
	seniority = params["start_seniority"]
	product_quality = params["start_quality"]
	tech_debt = params["start_tech_debt"]
	reputation = params["start_reputation"]
	customers = params["start_customers"]
	price = params["start_price"]


func productivity() -> float:
	var focus_cost := 0.0
	if bubble_stance == "explore":
		focus_cost = params["explore_focus_cost"]
	elif bubble_stance == "all_in":
		focus_cost = params["all_in_focus_cost"]
	return (
		headcount
		* (0.5 + morale / 200.0 + seniority / 200.0)
		* (1.0 - tech_debt / 200.0)
		* (1.0 - focus_cost)
	)


func tick(alloc: Dictionary, decisions: Dictionary, ctx: Dictionary) -> Dictionary:
	if not alive:
		return {}
	bubble_stance = decisions["bubble_stance"]
	var fired: int = int(decisions["fire"])
	headcount = maxi(headcount + int(decisions["hire"]) - fired, 1)
	price = maxf(price + decisions["price_delta"], 0.1)
	_update_people(fired > 0, ctx)
	_update_product(alloc)
	_update_bubble_exposure(ctx)
	var dre := _resolve_finances(decisions, ctx)
	_check_survival(ctx)
	dre["cash"] = cash
	if dre["profit"] < 0.0:
		dre["runway"] = maxf(cash / -dre["profit"], 0.0)
	return dre


func resolve_bubble(viable: bool) -> void:
	if viable:
		customers += bubble_customers
	else:
		if bubble_stance == "all_in":
			morale = clampf(morale - params["bubble_collapse_morale_all_in"], 0.0, 100.0)
			cash -= bubble_customers * price * params["bubble_collapse_writeoff_ratio"]
		elif bubble_stance == "explore":
			morale = clampf(morale - params["bubble_collapse_morale_explore"], 0.0, 100.0)
	bubble_customers = 0.0
	bubble_stance = "ignore"


func _update_people(fired_this_turn: bool, ctx: Dictionary) -> void:
	var salary_ratio: float = avg_salary / (params["start_salary"] * ctx["market_salary_index"])
	morale += params["morale_salary_w"] * (salary_ratio - 1.0)
	morale += params["morale_regression"] * (60.0 - morale)
	if fired_this_turn:
		morale -= params["fire_morale_hit"]
	morale = clampf(morale, 0.0, 100.0)
	seniority = clampf(seniority + params["seniority_drift"], 0.0, 100.0)


func _update_product(alloc: Dictionary) -> void:
	var effort_per_head := productivity() / maxf(1.0, float(headcount))
	product_quality += (
		params["quality_rate"] * alloc["product"] * effort_per_head - params["quality_decay"]
	)
	tech_debt += params["debt_growth"] * alloc["product"] - params["debt_paydown"] * alloc["infra"]
	product_quality = clampf(product_quality, 0.0, 100.0)
	tech_debt = clampf(tech_debt, 0.0, 100.0)


func _update_bubble_exposure(ctx: Dictionary) -> void:
	var bubble: Bubble = ctx["bubble"]
	if bubble == null or not bubble.is_active():
		return
	if bubble.phase >= Bubble.Phase.HYPE and bubble_stance != "ignore":
		var growth: float = params["bubble_growth_explore"]
		if bubble_stance == "all_in":
			growth = params["bubble_growth_all_in"]
		bubble_customers += customers * growth
	if bubble.phase == Bubble.Phase.PEAK and bubble_stance == "ignore":
		reputation = clampf(reputation - params["fomo_rep_hit"], 0.0, 100.0)


func _resolve_finances(decisions: Dictionary, ctx: Dictionary) -> Dictionary:
	var churn: float = clampf(
		(
			params["base_churn"]
			* (1.0 + ctx["competition_pressure"])
			* (1.5 - product_quality / 100.0)
		),
		0.01,
		0.5
	)
	var marketing: float = decisions["marketing_spend"]
	var new_customers: float = (
		marketing * params["marketing_eff"] * ctx["demand_multiplier"] * (0.5 + reputation / 100.0)
	)
	customers = maxf(customers * (1.0 - churn) + new_customers, 0.0)
	var billed := customers + bubble_customers
	var revenue := billed * price
	var payroll: float = headcount * avg_salary * ctx["cost_multiplier"]
	var infra: float = billed * params["infra_unit"] * ctx["cost_multiplier"]
	var interest: float = debt * ctx["interest_rate"]
	var compliance: float = ctx["compliance_cost"]
	var profit := revenue - payroll - infra - marketing - compliance - interest
	debt = maxf(debt + decisions["take_debt"] - decisions["pay_debt"], 0.0)
	cash += profit + decisions["take_debt"] - decisions["pay_debt"]
	var runway := 999.0
	if profit < 0.0:
		runway = maxf(cash / -profit, 0.0)
	return {
		"revenue": revenue,
		"payroll": payroll,
		"infra": infra,
		"marketing": marketing,
		"compliance": compliance,
		"interest": interest,
		"profit": profit,
		"cash": cash,
		"runway": runway,
	}


func _check_survival(ctx: Dictionary) -> void:
	if cash >= 0.0:
		return
	if ctx["funding_availability"] > params["emergency_funding_min"]:
		var rescue := -cash * 1.2
		debt += rescue
		cash += rescue
	else:
		alive = false
