extends Node
## 一天的现金采购和每道菜的销售流水。旧版总计仍存放在 session.counters。

var served := 0
var perfect := 0
var revenue := 0
var food_cost := 0.0
var purchase_spend := 0
var seed_spend := 0
var auxiliary_spend := 0
var upgrade_spend := 0
var reputation_start := -1
var dishes: Dictionary = {}

func begin_day(reputation: int) -> void:
	served = 0
	perfect = 0
	revenue = 0
	food_cost = 0.0
	purchase_spend = 0
	seed_spend = 0
	auxiliary_spend = 0
	upgrade_spend = 0
	reputation_start = reputation
	dishes.clear()

func record_purchase(amount: int, seeds: bool) -> void:
	purchase_spend += amount
	if seeds:
		seed_spend += amount
	else:
		auxiliary_spend += amount

func record_upgrade(amount: int) -> void:
	upgrade_spend += amount

func record_sale(recipe: Dictionary, amount: int, cost: float) -> void:
	served += 1
	revenue += amount
	food_cost += cost
	var row: Dictionary = dishes.get(recipe.id, {"name": recipe.name, "sold": 0, "revenue": 0, "cost": 0.0})
	row.sold += 1
	row.revenue += amount
	row.cost += cost
	dishes[recipe.id] = row

func _gross(row: Dictionary) -> float:
	return int(row.revenue) - float(row.cost)

func summary(reputation_now: int) -> Dictionary:
	var best_seller: Dictionary = {}
	var best_profit: Dictionary = {}
	for row: Dictionary in dishes.values():
		if best_seller.is_empty() or int(row.sold) > int(best_seller.sold) or (int(row.sold) == int(best_seller.sold) and _gross(row) > _gross(best_seller)):
			best_seller = row
		if best_profit.is_empty() or _gross(row) > _gross(best_profit):
			best_profit = row
	return {
		"served": served, "perfect": perfect, "revenue": revenue, "food_cost": food_cost,
		"seed_spend": seed_spend, "auxiliary_spend": auxiliary_spend, "purchase_spend": purchase_spend,
		"upgrade_spend": upgrade_spend, "cash_net": revenue - purchase_spend - upgrade_spend,
		"reputation_start": reputation_start, "reputation_now": reputation_now,
		"best_seller": best_seller.duplicate(), "best_profit": best_profit.duplicate(),
	}

func save_detail() -> Dictionary:
	return {"seed_spend": seed_spend, "auxiliary_spend": auxiliary_spend, "upgrade_spend": upgrade_spend,
		"reputation_start": reputation_start, "dishes": dishes.duplicate(true)}

func restore_detail(data: Dictionary, current_reputation: int, has_session: bool) -> void:
	begin_day(current_reputation)
	if has_session:
		reputation_start = int(data.get("reputation_start", -1))
	seed_spend = int(data.get("seed_spend", 0))
	auxiliary_spend = int(data.get("auxiliary_spend", 0))
	upgrade_spend = int(data.get("upgrade_spend", 0))
	var saved: Variant = data.get("dishes")
	if saved is Dictionary:
		dishes = saved.duplicate(true)
