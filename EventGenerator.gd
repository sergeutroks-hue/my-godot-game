extends RefCounted
class_name EventGenerator

# ============================================================
# ГЕНЕРАТОР СОБЫТИЙ
# Создаёт случайные события для мира на основе контекста.
# Вдохновлён FTL, RimWorld, Slay the Spire
# ============================================================

# Типы событий
const EVENT_MOB_SPAWN: String = "MOB_SPAWN"
const EVENT_RESOURCE_FIND: String = "RESOURCE_FIND"
const EVENT_WEATHER_CHANGE: String = "WEATHER_CHANGE"
const EVENT_MERCHANT: String = "MERCHANT"
const EVENT_MYSTERY: String = "MYSTERY"
const EVENT_ALLY: String = "ALLY"
const EVENT_TRAP: String = "TRAP"
const EVENT_BLESSING: String = "BLESSING"

# База событий
const EVENT_POOL: Dictionary = {
	EVENT_MOB_SPAWN: {
		"name": "Появление моба",
		"description": "Из тени выходит существо...",
		"influence_cost": 9.0,
		"min_tension": 0.3,
		"max_tension": 0.8,
		"weight": 0.3
	},
	EVENT_RESOURCE_FIND: {
		"name": "Находка ресурса",
		"description": "Ты находишь ценный ресурс!",
		"influence_cost": 3.0,
		"min_tension": 0.0,
		"max_tension": 0.5,
		"weight": 0.2
	},
	EVENT_WEATHER_CHANGE: {
		"name": "Смена погоды",
		"description": "Небо темнеет, ветер усиливается...",
		"influence_cost": 5.0,
		"min_tension": 0.2,
		"max_tension": 0.7,
		"weight": 0.15
	},
	EVENT_MERCHANT: {
		"name": "Странствующий торговец",
		"description": "К тебе подходит торговец с редкими товарами.",
		"influence_cost": 8.0,
		"min_tension": 0.0,
		"max_tension": 0.4,
		"weight": 0.1
	},
	EVENT_MYSTERY: {
		"name": "Таинственное событие",
		"description": "Нечто странное происходит...",
		"influence_cost": 6.0,
		"min_tension": 0.4,
		"max_tension": 0.9,
		"weight": 0.15
	},
	EVENT_ALLY: {
		"name": "Появление союзника",
		"description": "К тебе присоединяется помощник.",
		"influence_cost": 10.0,
		"min_tension": 0.5,
		"max_tension": 1.0,
		"weight": 0.05
	},
	EVENT_TRAP: {
		"name": "Ловушка",
		"description": "Ты попадаешь в ловушку!",
		"influence_cost": 4.0,
		"min_tension": 0.3,
		"max_tension": 0.7,
		"weight": 0.03
	},
	EVENT_BLESSING: {
		"name": "Благословение",
		"description": "Древние духи благословляют тебя.",
		"influence_cost": 7.0,
		"min_tension": 0.0,
		"max_tension": 0.3,
		"weight": 0.02
	}
}

# ============================================================
# ГЕНЕРАЦИЯ СОБЫТИЯ
# ============================================================
func generate_event(world_state: Dictionary, tension: Dictionary) -> Dictionary:
	var tension_level: float = float(tension.get("level", 0.0))
	var _tension_type: String = str(tension.get("type", "NONE"))
	
	# Фильтруем события по уровню напряжения
	var suitable_events: Array[String] = []
	var weights: Array[float] = []
	
	for event_key: Variant in EVENT_POOL.keys():
		var chosen_event_data: Dictionary = EVENT_POOL[event_key]
		var min_tension: float = float(chosen_event_data.get("min_tension", 0.0))
		var max_tension: float = float(chosen_event_data.get("max_tension", 1.0))
		var weight: float = float(chosen_event_data.get("weight", 0.1))
		
		# Проверяем, подходит ли событие под текущее напряжение
		if tension_level >= min_tension and tension_level <= max_tension:
			suitable_events.append(str(event_key))
			weights.append(weight)
	
	if suitable_events.is_empty():
		return {}
	
	# Выбираем событие с учётом весов
	var chosen_event: String = _weighted_random_choice(suitable_events, weights)
	var event_data: Dictionary = EVENT_POOL[chosen_event].duplicate(true)
	
	# Добавляем контекст
	event_data["type"] = chosen_event
	event_data["generated_round"] = int(world_state.get("round_count", 1))
	event_data["biome"] = str(world_state.get("active_biome", "overworld"))
	event_data["is_night"] = bool(world_state.get("is_night", false))
	
	# Генерируем параметры события
	event_data["parameters"] = _generate_event_parameters(chosen_event, world_state)
	
	return event_data

# ============================================================
# ГЕНЕРАЦИЯ ПАРАМЕТРОВ СОБЫТИЯ
# ============================================================
func _generate_event_parameters(event_type: String, world_state: Dictionary) -> Dictionary:
	var params: Dictionary = {}
	
	match event_type:
		EVENT_MOB_SPAWN:
			params["mob_type"] = _pick_mob_for_tension(world_state)
			params["count"] = randi_range(1, 3)
			params["spawn_location"] = "near_player"
		
		EVENT_RESOURCE_FIND:
			var resources: Array = ["WOOD", "COBBLESTONE", "IRON_ORE", "GOLD_ORE", "COAL"]
			params["resource_type"] = resources[randi() % resources.size()]
			params["amount"] = randi_range(2, 5)
		
		EVENT_WEATHER_CHANGE:
			var weathers: Array = ["RAIN", "STORM", "FOG", "SNOW"]
			params["weather_type"] = weathers[randi() % weathers.size()]
			params["duration"] = randi_range(2, 5)
		
		EVENT_MERCHANT:
			params["duration"] = randi_range(2, 4)
			params["inventory"] = _generate_merchant_inventory()
		
		EVENT_MYSTERY:
			var mysteries: Array = ["PORTAL_APPEARS", "ANCIENT_RUIN", "TREASURE_CHEST", "MYSTERIOUS_STRANGER"]
			params["mystery_type"] = mysteries[randi() % mysteries.size()]
		
		EVENT_ALLY:
			params["ally_type"] = "IRON_GOLEM"
			params["duration"] = randi_range(3, 5)
		
		EVENT_TRAP:
			var traps: Array = ["FALL_DAMAGE", "POISON", "AMBUSH"]
			params["trap_type"] = traps[randi() % traps.size()]
			params["damage"] = randi_range(2, 5)
		
		EVENT_BLESSING:
			var blessings: Array = ["HEAL", "BUFF_ATK", "BUFF_DEF", "BUFF_SPD"]
			params["blessing_type"] = blessings[randi() % blessings.size()]
			params["value"] = randi_range(1, 3)
			params["duration"] = randi_range(3, 5)
	
	return params

# ============================================================
# ВЫБОР МОБА ПОД НАПРЯЖЕНИЕ
# ============================================================
func _pick_mob_for_tension(world_state: Dictionary) -> String:
	var round_count: int = int(world_state.get("round_count", 1))
	var biome: String = str(world_state.get("active_biome", "overworld"))
	
	# Базовые мобы для ранних кругов
	var early_mobs: Array = ["Зомби", "Скелет", "Паук"]
	# Средние мобы
	var mid_mobs: Array = ["Крипер", "Эндермен", "Слайм"]
	# Сильные мобы
	var late_mobs: Array = ["Ёрик", "Пиглин", "Огненный слайм"]
	
	var chosen_mob: String = ""
	
	if round_count <= 5:
		chosen_mob = early_mobs[randi() % early_mobs.size()]
	elif round_count <= 10:
		chosen_mob = mid_mobs[randi() % mid_mobs.size()]
	else:
		chosen_mob = late_mobs[randi() % late_mobs.size()]
	
	# Специфика биомов
	match biome:
		"swamp":
			if randi() % 2 == 0:
				chosen_mob = "Слайм"
		"nether":
			if randi() % 2 == 0:
				chosen_mob = "Пиглин"
		"end":
			if randi() % 2 == 0:
				chosen_mob = "Эндермен"
	
	return chosen_mob

# ============================================================
# ГЕНЕРАЦИЯ ИНВЕНТАРЯ ТОРГОВЦА
# ============================================================
func _generate_merchant_inventory() -> Array[Dictionary]:
	var inventory: Array[Dictionary] = []
	
	# Базовые товары
	var basic_items: Array = [
		{"id": "BREAD", "price": 3, "stock": 5},
		{"id": "IRON_SWORD", "price": 15, "stock": 1},
		{"id": "LEATHER_HELMET", "price": 8, "stock": 2}
	]
	
	# Редкие товары
	var rare_items: Array = [
		{"id": "DIAMOND_SWORD", "price": 50, "stock": 1},
		{"id": "GOLDEN_APPLE", "price": 20, "stock": 2},
		{"id": "HEALING_POTION", "price": 12, "stock": 3}
	]
	
	# Добавляем 3-5 базовых товаров
	for i: int in range(randi_range(3, 5)):
		inventory.append(basic_items[randi() % basic_items.size()])
	
	# Добавляем 1-2 редких товара
	for i: int in range(randi_range(1, 2)):
		inventory.append(rare_items[randi() % rare_items.size()])
	
	return inventory

# ============================================================
# ВЗВЕШЕННЫЙ СЛУЧАЙНЫЙ ВЫБОР
# ============================================================
func _weighted_random_choice(items: Array[String], weights: Array[float]) -> String:
	if items.is_empty():
		return ""
	
	var total_weight: float = 0.0
	for w: float in weights:
		total_weight += w
	
	var random_value: float = randf() * total_weight
	var cumulative: float = 0.0
	
	for i: int in range(items.size()):
		cumulative += weights[i]
		if random_value <= cumulative:
			return items[i]
	
	return items[items.size() - 1]

# ============================================================
# ПУБЛИЧНЫЕ МЕТОДЫ
# ============================================================

# Получить описание события для чата
func get_event_description(event: Dictionary) -> String:
	var event_type: String = str(event.get("type", ""))
	var event_data: Dictionary = EVENT_POOL.get(event_type, {})
	return str(event_data.get("description", "Нечто происходит..."))

# Получить стоимость события
func get_event_cost(event: Dictionary) -> float:
	var event_type: String = str(event.get("type", ""))
	var event_data: Dictionary = EVENT_POOL.get(event_type, {})
	return float(event_data.get("influence_cost", 5.0))
