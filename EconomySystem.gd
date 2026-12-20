extends Node

# ============================================================
# СИСТЕМА ЭКОНОМИКИ
# Плохая История Игроков v8.7
# Торговля, аукционы, динамические цены, временные тайлы торговцев.
# Вдохновение: Civilization 6 (торговля) + MMO (аукционы).
# ============================================================

# ============================================================
# СИГНАЛЫ
# ============================================================
signal trader_arrived(trader_type: int, tile: Vector2i, duration: int)
signal trader_left(trader_type: int, tile: Vector2i)
signal item_sold(seller: String, buyer: String, item: Resource, price: int)
signal item_bought(buyer: String, item: Resource, price: int)
signal auction_created(auction_id: int, item: Resource, starting_price: int)
signal auction_bid(auction_id: int, bidder: String, amount: int)
signal auction_won(auction_id: int, winner: String, amount: int)
signal auction_expired(auction_id: int)
signal price_changed(item_type: String, old_price: int, new_price: int)

# ============================================================
# ТИПЫ ТОРГОВЦЕВ
# ============================================================
enum TraderType {
	REGULAR,      # Обычный торговец
	ESSENCE,      # Торговец эссенциями
	ARTIFACT      # Торговец артефактами
}

# ============================================================
# НАСТРОЙКИ В ИНСПЕКТОРЕ
# ============================================================
@export_group("🛒 Торговцы")
@export var regular_trader_interval: int = 10  # ходов между визитами
@export var essence_trader_interval: int = 15
@export var artifact_trader_interval: int = 20
@export var trader_visit_duration: int = 3  # ходов пребывания
@export var trader_bonus_duration: int = 5  # с районом "Хижина торговца"
@export var market_trader_interval: int = 1  # каждый ход с рынком

@export_group("💰 Базовые цены")
@export var ration_bad_price: int = 2
@export var ration_poor_price: int = 4
@export var ration_good_price: int = 8
@export var ration_standard_price: int = 15

@export_group("📜 Цены свитков")
@export var scroll_common_price: int = 10
@export var scroll_uncommon_price: int = 20
@export var scroll_rare_price: int = 35
@export var scroll_legendary_price: int = 100

@export_group("✨ Цены эссенций")
@export var essence_bad_price: int = 1
@export var essence_normal_price: int = 3
@export var essence_good_price: int = 7
@export var essence_rare_price: int = 15
@export var essence_mythic_price: int = 30
@export var essence_legendary_price: int = 50
@export var essence_fire_price: int = 20

@export_group("🪵 Цены ресурсов")
@export var wood_price: int = 1
@export var stone_price: int = 2
@export var iron_price: int = 5
@export var gold_price: int = 10
@export var diamond_price: int = 25

@export_group("💎 Цены артефактов")
@export var artifact_common_price: int = 25
@export var artifact_uncommon_price: int = 75
@export var artifact_rare_price: int = 200
@export var artifact_epic_price: int = 500
@export var artifact_legendary_price: int = 1000

@export_group("🏛️ Аукционы")
@export var auction_duration: int = 5  # ходов
@export var auction_min_bid_increase: float = 0.1  # минимум +10%
@export var auction_commission: float = 0.1  # 10% комиссия

@export_group("📊 Динамические цены")
@export var price_fluctuation_range: float = 0.3  # ±30%
@export var demand_increase_threshold: int = 5  # покупок за период
@export var supply_decrease_threshold: int = 5  # продаж за период

# ============================================================
# ВНУТРЕННИЕ ПЕРЕМЕННЫЕ
# ============================================================
var active_traders: Array[Dictionary] = []  # [{"type": int, "tile": Vector2i, "turns_remaining": int, "inventory": Array}]
var active_auctions: Array[Dictionary] = []  # [{"id": int, "seller": String, "item": Resource, "current_price": int, "highest_bidder": String, "turns_remaining": int}]
var price_history: Dictionary = {}  # {item_type: [prices]}
var demand_tracker: Dictionary = {}  # {item_type: buy_count}
var supply_tracker: Dictionary = {}  # {item_type: sell_count}
var _auction_id_counter: int = 0
var _turn_count: int = 0

# Базовые цены (копия экспортируемых для динамического изменения)
var base_prices: Dictionary = {}

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	_init_base_prices()
	print("✅ EconomySystem инициализирован")
	print("📊 Базовых цен загружено: %d" % base_prices.size())

func _init_base_prices() -> void:
	"""Инициализирует базовые цены из экспортируемых переменных."""
	base_prices = {
		"ration_bad": ration_bad_price,
		"ration_poor": ration_poor_price,
		"ration_good": ration_good_price,
		"ration_standard": ration_standard_price,
		"scroll_common": scroll_common_price,
		"scroll_uncommon": scroll_uncommon_price,
		"scroll_rare": scroll_rare_price,
		"scroll_legendary": scroll_legendary_price,
		"essence_bad": essence_bad_price,
		"essence_normal": essence_normal_price,
		"essence_good": essence_good_price,
		"essence_rare": essence_rare_price,
		"essence_mythic": essence_mythic_price,
		"essence_legendary": essence_legendary_price,
		"essence_fire": essence_fire_price,
		"wood": wood_price,
		"stone": stone_price,
		"iron": iron_price,
		"gold": gold_price,
		"diamond": diamond_price,
		"artifact_common": artifact_common_price,
		"artifact_uncommon": artifact_uncommon_price,
		"artifact_rare": artifact_rare_price,
		"artifact_epic": artifact_epic_price,
		"artifact_legendary": artifact_legendary_price
	}

# ============================================================
# ТОРГОВЦЫ
# ============================================================

func spawn_trader(trader_type: int, tile: Vector2i, duration: int = -1) -> void:
	"""Спавнит торговца на тайле."""
	if duration == -1:
		duration = trader_visit_duration
	
	var trader: Dictionary = {
		"type": trader_type,
		"tile": tile,
		"turns_remaining": duration,
		"inventory": _generate_trader_inventory(trader_type)
	}
	
	active_traders.append(trader)
	trader_arrived.emit(trader_type, tile, duration)
	
	var type_names: Array[String] = ["Обычный", "Эссенций", "Артефактов"]
	var type_name: String = type_names[trader_type] if trader_type < type_names.size() else "???"
	_log("🛒 %s торговец прибыл на (%d, %d) на %d ходов" % [type_name, tile.x, tile.y, duration])

func _generate_trader_inventory(trader_type: int) -> Array[Dictionary]:
	"""Генерирует инвентарь торговца."""
	var inventory: Array[Dictionary] = []
	
	match trader_type:
		TraderType.REGULAR:
			# Пайки и свитки COMMON/UNCOMMON
			for i in range(randi_range(3, 6)):
				inventory.append({"type": "ration", "quality": randi_range(0, 2)})
			for i in range(randi_range(2, 4)):
				inventory.append({"type": "scroll", "rarity": randi_range(0, 1)})
		
		TraderType.ESSENCE:
			# Эссенции и свитки RARE
			for i in range(randi_range(4, 8)):
				inventory.append({"type": "essence", "tier": randi_range(0, 4)})
			for i in range(randi_range(1, 3)):
				inventory.append({"type": "scroll", "rarity": 2})
		
		TraderType.ARTIFACT:
			# Артефакты и свитки LEGENDARY
			for i in range(randi_range(1, 3)):
				inventory.append({"type": "artifact", "rarity": randi_range(2, 4)})
			for i in range(randi_range(1, 2)):
				inventory.append({"type": "scroll", "rarity": 3})
	
	return inventory

func process_traders() -> void:
	"""Обрабатывает ходы торговцев."""
	var expired: Array[int] = []
	
	for i in range(active_traders.size()):
		active_traders[i]["turns_remaining"] -= 1
		
		if active_traders[i]["turns_remaining"] <= 0:
			expired.append(i)
	
	# Удаляем истёкших (с конца)
	for i in range(expired.size() - 1, -1, -1):
		var idx: int = expired[i]
		var trader: Dictionary = active_traders[idx]
		trader_left.emit(trader["type"], trader["tile"])
		active_traders.remove_at(idx)

func get_traders_at_tile(tile: Vector2i) -> Array[Dictionary]:
	"""Возвращает торговцев на тайле."""
	var result: Array[Dictionary] = []
	for trader in active_traders:
		if trader["tile"] == tile:
			result.append(trader)
	return result

func get_nearest_trader(tile: Vector2i, trader_type: int = -1) -> Dictionary:
	"""Находит ближайшего торговца определённого типа."""
	var nearest: Dictionary = {}
	var min_distance: int = 999
	
	for trader in active_traders:
		if trader_type != -1 and trader["type"] != trader_type:
			continue
		
		var distance: int = abs(tile.x - trader["tile"].x) + abs(tile.y - trader["tile"].y)
		if distance < min_distance:
			min_distance = distance
			nearest = trader
	
	return nearest

# ============================================================
# ПОКУПКА/ПРОДАЖА
# ============================================================

func buy_item(buyer: String, item_type: String, quantity: int = 1) -> int:
	"""Покупает предмет. Возвращает общую стоимость."""
	var base_price: int = base_prices.get(item_type, 0)
	if base_price == 0:
		return 0
	
	var dynamic_price: int = get_dynamic_price(item_type)
	var total_cost: int = dynamic_price * quantity
	
	# Обновляем спрос
	if not demand_tracker.has(item_type):
		demand_tracker[item_type] = 0
	demand_tracker[item_type] += quantity
	
	_log("💰 %s купил %d x %s за %d" % [buyer, quantity, item_type, total_cost])
	
	item_bought.emit(buyer, item_type, total_cost)
	
	return total_cost

func sell_item(seller: String, buyer: String, item_type: String, quantity: int = 1) -> int:
	"""Продаёт предмет. Возвращает выручку."""
	var base_price: int = base_prices.get(item_type, 0)
	if base_price == 0:
		return 0
	
	var dynamic_price: int = get_dynamic_price(item_type)
	var total_revenue: int = int(dynamic_price * quantity * 0.8)  # 80% от цены
	
	# Обновляем предложение
	if not supply_tracker.has(item_type):
		supply_tracker[item_type] = 0
	supply_tracker[item_type] += quantity
	
	_log("💰 %s продал %d x %s за %d" % [seller, quantity, item_type, total_revenue])
	
	item_sold.emit(seller, buyer, item_type, total_revenue)
	
	return total_revenue

# ============================================================
# ДИНАМИЧЕСКИЕ ЦЕНЫ
# ============================================================

func get_dynamic_price(item_type: String) -> int:
	"""Возвращает динамическую цену с учётом спроса/предложения."""
	var base: int = base_prices.get(item_type, 0)
	if base == 0:
		return 0
	
	var demand: int = demand_tracker.get(item_type, 0)
	var supply: int = supply_tracker.get(item_type, 0)
	
	# Формула: базовая цена × (1 + спрос/предложение)
	var multiplier: float = 1.0
	
	if supply > 0:
		multiplier += float(demand) / float(supply) * 0.5
	else:
		multiplier += 0.5  # Если нет предложения — цена растёт
	
	# Ограничиваем колебания
	multiplier = clamp(multiplier, 1.0 - price_fluctuation_range, 1.0 + price_fluctuation_range)
	
	var final_price: int = int(base * multiplier)
	
	# Записываем в историю
	if not price_history.has(item_type):
		price_history[item_type] = []
	price_history[item_type].append(final_price)
	if price_history[item_type].size() > 10:
		price_history[item_type].pop_front()
	
	return final_price

func reset_market() -> void:
	"""Сбрасывает спрос и предложение (например, раз в день)."""
	demand_tracker.clear()
	supply_tracker.clear()
	_log("📊 Рынок обновлён")

# ============================================================
# АУКЦИОНЫ
# ============================================================

func create_auction(seller: String, item: Resource, starting_price: int) -> int:
	"""Создаёт аукцион. Возвращает ID."""
	_auction_id_counter += 1
	
	var auction: Dictionary = {
		"id": _auction_id_counter,
		"seller": seller,
		"item": item,
		"starting_price": starting_price,
		"current_price": starting_price,
		"highest_bidder": "",
		"turns_remaining": auction_duration
	}
	
	active_auctions.append(auction)
	auction_created.emit(auction["id"], item, starting_price)
	
	_log("🏛️ Аукцион #%d создан: %s (стартовая цена: %d)" % [auction["id"], _get_item_name(item), starting_price])
	
	return auction["id"]

func place_bid(auction_id: int, bidder: String, amount: int) -> bool:
	"""Делает ставку на аукционе."""
	var auction: Dictionary = _find_auction(auction_id)
	if auction.is_empty():
		return false
	
	# Проверяем минимальное повышение
	var min_increase: int = int(auction["current_price"] * auction_min_bid_increase)
	if amount < auction["current_price"] + min_increase:
		_log("⚠️ Ставка слишком низкая! Минимум: %d" % (auction["current_price"] + min_increase))
		return false
	
	auction["current_price"] = amount
	auction["highest_bidder"] = bidder
	auction["turns_remaining"] = auction_duration  # Сброс таймера
	
	auction_bid.emit(auction_id, bidder, amount)
	_log("🏛️ Аукцион #%d: %s поставил %d" % [auction_id, bidder, amount])
	
	return true

func process_auctions() -> void:
	"""Обрабатывает ходы аукционов."""
	var expired: Array[int] = []
	
	for i in range(active_auctions.size()):
		active_auctions[i]["turns_remaining"] -= 1
		
		if active_auctions[i]["turns_remaining"] <= 0:
			expired.append(i)
	
	# Завершаем истёкшие
	for i in range(expired.size() - 1, -1, -1):
		var idx: int = expired[i]
		var auction: Dictionary = active_auctions[idx]
		
		if auction["highest_bidder"] != "":
			# Аукцион выигран
			var commission: int = int(auction["current_price"] * auction_commission)
			var seller_revenue: int = auction["current_price"] - commission
			
			auction_won.emit(auction["id"], auction["highest_bidder"], auction["current_price"])
			_log("🏆 Аукцион #%d выигран: %s за %d (комиссия: %d)" % [auction["id"], auction["highest_bidder"], auction["current_price"], commission])
		else:
			# Никто не купил
			auction_expired.emit(auction["id"])
			_log("⏰ Аукцион #%d истёк без ставок" % auction["id"])
		
		active_auctions.remove_at(idx)

func _find_auction(auction_id: int) -> Dictionary:
	"""Находит аукцион по ID."""
	for auction in active_auctions:
		if auction["id"] == auction_id:
			return auction
	return {}

func get_active_auctions() -> Array[Dictionary]:
	"""Возвращает все активные аукционы."""
	return active_auctions.duplicate()

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# ============================================================

func _get_item_name(item: Resource) -> String:
	"""Возвращает имя предмета."""
	if item is ItemData:
		return item.item_name
	if item is ScrollData:
		return item.scroll_name
	if item is RationData:
		return item.ration_name
	if item is EssenceData:
		return item.essence_name
	return "???"

func _log(message: String) -> void:
	print("💰 " + message)

# ============================================================
# ПУБЛИЧНЫЕ МЕТОДЫ
# ============================================================

func get_price_history(item_type: String) -> Array[int]:
	"""Возвращает историю цен."""
	return price_history.get(item_type, []).duplicate()

func get_demand(item_type: String) -> int:
	"""Возвращает текущий спрос."""
	return demand_tracker.get(item_type, 0)

func get_supply(item_type: String) -> int:
	"""Возвращает текущее предложение."""
	return supply_tracker.get(item_type, 0)
