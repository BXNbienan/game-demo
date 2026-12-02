extends Node
## 夜市备货与开张入口。店内订单由 NightOrderManager 推进。

var game: Node2D

func _ready() -> void:
	game = get_parent()

func _finish_stocking_and_start_service() -> void:
	if game.service_started:
		game.panel_open = false
		return
	if game.total_ready_stock() <= 0:
		game.panel_feedback = "还没有制作好的成品。进店到厨房按 C，选择菜品后按 Enter 制作。"
		game.last_result = game.panel_feedback
		game.show_toast("先在厨房做一份成品，再开张。", true)
		game.play_sfx("error")
		return

	game.service_started = true
	game.panel_open = false
	game.last_result = "午夜小摊开张了，顾客会从右侧正门进店。"
	game.show_toast(game.last_result)
	game.play_sfx("shop_open")
	NightOrderManager.start()

func _buy_stock() -> void:
	var raw_index: int = clampi(game.selected_raw, 0, GameData.RAW_ITEMS.size() - 1)
	var raw: Dictionary = GameData.RAW_ITEMS[raw_index]
	if not GameConfig.is_unlocked(raw, game.reputation):
		game.panel_feedback = "%s需要口碑 %d 才能采购。" % [raw.name, raw.unlock_reputation]
		game.show_toast(game.panel_feedback, true)
		game.play_sfx("error")
		return
	var unit_cost: int = int(raw.get("cost", 5))
	var affordable = int(floor(float(game.cash) / float(unit_cost)))
	var limit: int = game.max_item_stock()
	var per_item_space = maxi(0, limit - game.raw_stock[raw_index])
	var amount = mini(game.requested_stock_qty, mini(affordable, mini(game.stock_space_left(), per_item_space)))
	if amount <= 0:
		if game.stock_space_left() <= 0:
			game.panel_feedback = "仓库已满（%d/%d），按 I 腾出仓位后再采购。" % [game.total_stock(), game.max_total_stock()]
		elif per_item_space <= 0:
			game.panel_feedback = "%s 已达单品上限 %d。按 I 整理库存。" % [String(raw.name), limit]
		else:
			game.panel_feedback = "现金不足：%s每份 ¥%d。" % [String(raw.name), unit_cost]
		game.show_toast(game.panel_feedback, true)
		game.play_sfx("error")
		return

	var total_cost = amount * unit_cost
	game.raw_stock[raw_index] += amount
	game.cash -= total_cost
	game.daily_stats.record_purchase(total_cost, false)
	game.panel_feedback = "辅料进货成功：%s ×%d，支出 ¥%d；现金剩余 ¥%d。" % [String(raw.name), amount, total_cost, game.cash]
	game.last_result = game.panel_feedback
	game.show_toast("购入 %s ×%d · −¥%d" % [raw.name, amount, total_cost])
	game.play_sfx("buy")
