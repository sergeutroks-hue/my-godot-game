extends Node

# ============================================================
# СИСТЕМА ДЕРЕВЕНЬ
# Плохая История Игроков v8.7
# Управляет деревнями, районами, захватом, прокачкой.
# Вдохновение: Civilization 6 (районы) + Minecraft (деревни).
# ============================================================

# ============================================================
# СИГНАЛЫ
# ============================================================
signal village_created(village: Dictionary)
signal village_claimed(village: Dictionary, player: Node)
signal village_upgraded(village: Dictionary, new_level: int)
signal district_built(village: Dictionary, district: Dictionary, tile: Vector2i)
signal district_destroyed(village: Dictionary, district: Dictionary)
signal bandit_attack_started(village: Dictionary, wave: int)
signal bandit_attack_defended(village: Dictionary)
signal village_destroyed(village: Dictionary)
signal trader_arrived(village: Dictionary, trader_type: int)
signal village_income(village: Dictionary, resources: Dictionary)

# ============================================================
# НАСТРОЙКИ В ИНСПЕКТОРЕ
# ============================================================
@export_group("🏘️ Общие настройки")
@export var max_villages_per_world: int = 5
@export var village_spawn_radius: int = 50  # минимальное расстояние между деревнями
@export var default_village_size: int = 9  # тайлов в деревне (3x3)

@export_group("⚔️ Атаки поборников")
@export var bandit_spawn_radius: int = 5  # радиус спавна вокруг деревни
@export var bandit_wave_size: Array[int] = [3, 5, 7, 10]  # размер волны по уровню сложности
@export var bandit_attack_cooldown: int = 20  # ходов между атаками
@export var bandit_difficulty_scale: float = 1.2  # множитель сложности за каждую атаку

@export_group("💰 Экономика")
@export var base_village_income: int = 5  # изумрудов за ход
@export var district_income_multiplier: float = 0.2  # +20% за каждый район
@export var trader_visit_interval: int = 10  # ходов между визитами торговца
@export var trader_visit_bonus_interval: int = 7  # с районом "Хижина торговца"

@export_group("🏗️ Районы")
@export var max_districts_per_village: int = 8
@export var district_build_range: int = 2  # тайлов от центра деревни

# ============================================================
# ТИПЫ РАЙОНОВ (константы)
# ============================================================
const DISTRICT_TYPES = {
	"trader_hut": {
		"name": "Хижина торговца",
		"icon": "🏪",
		"cost_emeralds": 0,
		"cost_essences": 0,
		"cost_resources": {},
		"effect": "trader_frequency",
		"description": "Торговец приходит чаще (каждые 7 ходов вместо 10).",
		"required_level": 1
	},
	"player_home": {
		"name": "Дом игрока",
		"icon": "🏠",
		"cost_emeralds": 0,
		"cost_essences": 0,
		"cost_resources": {},
		"effect": "respawn_point",
		"description": "Деревня становится домом игрока. Точка возрождения.",
		"required_level": 1
	},
	"farm": {
		"name": "Ферма",
		"icon": "🌾",
		"cost_emeralds": 50,
		"cost_essences": 5,
		"cost_resources": {},
		"effect": "ration_production",
		"description": "+1 паёк за ход.",
		"required_level": 1
	},
	"blueprint_workshop": {
		"name": "Мастерская чертежей",
		"icon": "📐",
		"cost_emeralds": 150,
		"cost_essences": 15,
		"cost_resources": {"stone": 20},
		"effect": "blueprint_creation",
		"description": "Позволяет создавать чертежи для добычи ресурсов.",
		"required_level": 2
	},
	"barracks": {
		"name": "Казармы",
		"icon": "⚔️",
		"cost_emeralds": 200,
		"cost_essences": 20,
		"cost_resources": {"iron": 30},
		"effect": "mob_card_ordering",
		"description": "Позволяет заказывать карты мобов-союзников.",
		"required_level": 2
	},
	"library": {
		"name": "Библиотека",
		"icon": "📚",
		"cost_emeralds": 250,
		"cost_essences": 25,
		"cost_resources": {},
		"effect": "scroll_deck",
		"description": "+1 свиток в стартовой колоде.",
		"required_level": 3
	},
	"market": {
		"name": "Рынок",
		"icon": "🏛️",
		"cost_emeralds": 300,
		"cost_essences": 30,
		"cost_resources": {},
		"effect": "trader_every_turn",
		"description": "Торговец приходит каждый ход. Доступ к аукционам.",
		"required_level": 3
	},
	"wall": {
		"name": "Стена",
		"icon": "🧱",
		"cost_emeralds": 100,
		"cost_essences": 0,
		"cost_resources": {"stone": 50},
		"effect": "defense",
		"description": "+5 DEF деревне. Защита от атак поборников.",
		"required_level": 4
	},
	"nether_integrator": {
		"name": "Адский интегратор",
		"icon": "🔥",
		"cost_emeralds": 500,
		"cost_essences": 50,
		"cost_resources": {},
		"effect": "nether_access",
		"description": "Доступ к адским мобам и крафту.",
		"required_level": 5
	}
}

# ============================================================
# УРОВНИ ДЕРЕВНИ
# ============================================================
const VILLAGE_LEVELS = {
	1: {"name": "Деревня", "max_districts": 3, "required_influence": 100, "required_quests": 3},
	2: {"name": "Посёлок", "max_districts": 5, "required_emeralds": 50, "required_essences": 10},
	3: {"name": "Город", "max_districts": 6, "required_emeralds": 150, "required_essences": 20},
	4: {"name": "Крепость", "max_districts": 7, "required_emeralds": 300, "required_essences": 30, "required_artifacts": 1},
	5: {"name": "Столица", "max_districts": 8, "required_emeralds": 500, "required_essences": 50, "required_artifacts": 3}
}

# ============================================================
# ВНУТРЕННИЕ ПЕРЕМЕННЫЕ
# ============================================================
var villages: Array[Dictionary] = []
var player_home_village: Dictionary = {}
var subordinate_villages: Array[Dictionary] = []
var bandit_camps: Array[Dictionary] = []
var _turn_count: int = 0

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	print("✅ VillageSystem инициализирован")

# ============================================================
# СОЗДАНИЕ ДЕРЕВЕНЬ
# ============================================================
func create_village(center_tile: Vector2i, biome: String = "PLAINS") -> Dictionary:
	"""Создаёт новую деревню на карте."""
	if villages.size() >= max_villages_per_world:
		push_warning("VillageSystem: достигнут лимит деревень (%d)" % max_villages_per_world)
		return {}
	
	# Проверка расстояния до других деревень
	for existing in villages:
		var dist: int = abs(center_tile.x - existing["center"].x) + abs(center_tile.y - existing["center"].y)
		if dist < village_spawn_radius:
			push_warning("VillageSystem: слишком близко к другой деревне!")
			return {}
	
	var village: Dictionary = {
		"center": center_tile,
		"biome": biome,
		"level": 1,
		"owner": null,  # Node игрока
		"is_home": false,
		"is_subordinate": false,
		"districts": [],  # [{"type": String, "tile": Vector2i, "built_turn": int}]
		"influence": 0,
		"quests_completed": 0,
		"last_bandit_attack": 0,
		"bandit_difficulty": 1.0,
		"defense_bonus": 0,
		"income_multiplier": 1.0,
		"trader_interval": trader_visit_interval,
		"last_trader_visit": 0,
		"tiles": _generate_village_tiles(center_tile)
	}
	
	villages.append(village)
	village_created.emit(village)
	_log("🏘️ Деревня создана на (%d, %d)" % [center_tile.x, center_tile.y])
	
	return village

func _generate_village_tiles(center: Vector2i) -> Array[Vector2i]:
	"""Генерирует тайлы деревни (3x3 по умолчанию)."""
	var tiles: Array[Vector2i] = []
	var half_size: int = int(sqrt(default_village_size)) / 2
	
	for x in range(-half_size, half_size + 1):
		for y in range(-half_size, half_size + 1):
			tiles.append(Vector2i(center.x + x, center.y + y))
	
	return tiles

# ============================================================
# ЗАХВАТ ДЕРЕВНИ
# ============================================================
func claim_village(village: Dictionary, player: Node) -> bool:
	"""Игрок захватывает деревню (становится его домом)."""
	if village.is_empty():
		return false
	
	if village["owner"] != null:
		push_warning("VillageSystem: деревня уже захвачена!")
		return false
	
	# Проверка условий
	if village["influence"] < 100:
		push_warning("VillageSystem: недостаточно влияния (нужно 100)")
		return false
	if village["quests_completed"] < 3:
		push_warning("VillageSystem: нужно выполнить 3 квеста")
		return false
	
	# Если у игрока уже есть дом — старая становится подконтрольной
	if player_home_village != {}:
		player_home_village["is_subordinate"] = true
		player_home_village["owner"] = null
		subordinate_villages.append(player_home_village)
	
	# Новая деревня становится домом
	village["owner"] = player
	village["is_home"] = true
	player_home_village = village
	
	village_claimed.emit(village, player)
	_log("🏠 Игрок захватил деревню на (%d, %d)!" % [village["center"].x, village["center"].y])
	
	return true

func upgrade_village(village: Dictionary, new_level: int) -> bool:
	"""Прокачивает деревню до нового уровня."""
	if village.is_empty():
		return false
	if new_level <= village["level"]:
		return false
	if new_level > 5:
		return false
	
	var requirements: Dictionary = VILLAGE_LEVELS.get(new_level, {})
	if requirements.is_empty():
		return false
	
	# Проверка ресурсов (упрощённо)
	# В реальной реализации нужно проверять инвентарь игрока
	
	village["level"] = new_level
	village_upgraded.emit(village, new_level)
	_log("⬆️ Деревня улучшена до уровня %d (%s)" % [new_level, requirements.get("name", "")])
	
	return true

# ============================================================
# РАЙОНЫ
# ============================================================
func build_district(village: Dictionary, district_type: String, tile: Vector2i, player_inventory: Node = null) -> bool:
	"""Строит район в деревне."""
	if village.is_empty():
		return false
	
	var district_data: Dictionary = DISTRICT_TYPES.get(district_type, {})
	if district_data.is_empty():
		push_warning("VillageSystem: неизвестный тип района: " + district_type)
		return false
	
	# Проверка уровня деревни
	if village["level"] < district_data.get("required_level", 1):
		push_warning("VillageSystem: нужен уровень деревни %d" % district_data.get("required_level", 1))
		return false
	
	# Проверка лимита районов
	var max_districts: int = VILLAGE_LEVELS.get(village["level"], {}).get("max_districts", 3)
	if village["districts"].size() >= max_districts:
		push_warning("VillageSystem: достигнут лимит районов (%d)" % max_districts)
		return false
	
	# Проверка расстояния от центра
	var dist: int = abs(tile.x - village["center"].x) + abs(tile.y - village["center"].y)
	if dist > district_build_range:
		push_warning("VillageSystem: слишком далеко от центра деревни!")
		return false
	
	# Проверка стоимости (если передан инвентарь)
	if player_inventory != null:
		if not _can_afford_district(player_inventory, district_data):
			push_warning("VillageSystem: недостаточно ресурсов!")
			return false
		_pay_district_cost(player_inventory, district_data)
	
	# Строительство
	var district: Dictionary = {
		"type": district_type,
		"tile": tile,
		"built_turn": _turn_count,
		"name": district_data.get("name", ""),
		"icon": district_data.get("icon", ""),
		"effect": district_data.get("effect", "")
	}
	
	village["districts"].append(district)
	
	# Применение эффектов
	_apply_district_effect(village, district)
	
	district_built.emit(village, district, tile)
	_log("🏗️ Построен район: %s на (%d, %d)" % [district_data.get("name", ""), tile.x, tile.y])
	
	return true

func _can_afford_district(inventory: Node, district_data: Dictionary) -> bool:
	"""Проверяет, может ли игрок оплатить район."""
	# Упрощённая проверка
	return true  # В реальной реализации проверять инвентарь

func _pay_district_cost(inventory: Node, district_data: Dictionary) -> void:
	"""Списывает ресурсы за район."""
	# Упрощённая реализация
	pass

func _apply_district_effect(village: Dictionary, district: Dictionary) -> void:
	"""Применяет эффект района."""
	match district["effect"]:
		"trader_frequency":
			village["trader_interval"] = trader_visit_bonus_interval
		"defense":
			village["defense_bonus"] += 5
		"ration_production":
			village["income_multiplier"] += 0.2
		"trader_every_turn":
			village["trader_interval"] = 1
		_:
			pass

func destroy_district(village: Dictionary, district: Dictionary) -> void:
	"""Разрушает район."""
	if village["districts"].has(district):
		village["districts"].erase(district)
		district_destroyed.emit(village, district)
		_log("💥 Район разрушен: %s" % district.get("name", ""))

# ============================================================
# АТАКИ ПОБОРНИКОВ
# ============================================================
func check_bandit_attack(village: Dictionary) -> void:
	"""Проверяет, нужна ли атака поборников."""
	if village.is_empty():
		return
	
	var turns_since_attack: int = _turn_count - village["last_bandit_attack"]
	if turns_since_attack < bandit_attack_cooldown:
		return
	
	# Шанс атаки (увеличивается со временем)
	var attack_chance: float = 0.1 + (turns_since_attack * 0.01)
	if randf() > attack_chance:
		return
	
	# Начинаем атаку
	var wave: int = min(int(village["bandit_difficulty"]), bandit_wave_size.size() - 1)
	var wave_size: int = bandit_wave_size[wave]
	
	village["last_bandit_attack"] = _turn_count
	village["bandit_difficulty"] *= bandit_difficulty_scale
	
	bandit_attack_started.emit(village, wave)
	_log("⚠️ Атака поборников! Волна %d (%d врагов)" % [wave, wave_size])
	
	# Спавн поборников (в реальной реализации через MobSystem)
	_spawn_bandit_wave(village, wave_size)

func _spawn_bandit_wave(village: Dictionary, count: int) -> void:
	"""Спавнит волну поборников вокруг деревни."""
	# В реальной реализации создавать мобов через MobSystem
	for i in range(count):
		var angle: float = randf() * TAU
		var dist: float = randf() * bandit_spawn_radius
		var spawn_pos: Vector2i = Vector2i(
			village["center"].x + int(cos(angle) * dist),
			village["center"].y + int(sin(angle) * dist)
		)
		# Создать моба-разбойника на spawn_pos
		_log("🗡️ Разбойник заспавнен на (%d, %d)" % [spawn_pos.x, spawn_pos.y])

func defend_village(village: Dictionary) -> bool:
	"""Игрок успешно отбил атаку."""
	bandit_attack_defended.emit(village)
	village["influence"] += 10  # Бонус за защиту
	_log("🛡️ Деревня защищена! +10 влияния")
	return true

# ============================================================
# ЭКОНОМИКА
# ============================================================
func process_village_income() -> void:
	"""Начисляет доход от деревень (вызывается каждый ход)."""
	for village in villages:
		if village["owner"] == null:
			continue
		
		var base_income: int = base_village_income
		var district_bonus: int = village["districts"].size() * int(base_income * district_income_multiplier)
		var total_income: int = int((base_income + district_bonus) * village["income_multiplier"])
		
		var income: Dictionary = {
			"emeralds": total_income,
			"rations": 0,
			"resources": {}
		}
		
		# Бонусы от районов
		for district in village["districts"]:
			match district["effect"]:
				"ration_production":
					income["rations"] += 1
				_:
					pass
		
		village_income.emit(village, income)
		_log("💰 Деревня на (%d, %d) принесла: %d изумрудов" % [village["center"].x, village["center"].y, total_income])

func check_trader_visit(village: Dictionary) -> void:
	"""Проверяет, должен ли прийти торговец."""
	if village.is_empty():
		return
	
	var turns_since_visit: int = _turn_count - village["last_trader_visit"]
	if turns_since_visit >= village["trader_interval"]:
		village["last_trader_visit"] = _turn_count
		var trader_type: int = randi() % 3  # 0=обычный, 1=эссенции, 2=артефакты
		trader_arrived.emit(village, trader_type)
		_log("🛒 Торговец прибыл в деревню на (%d, %d)!" % [village["center"].x, village["center"].y])

# ============================================================
# УНИЧТОЖЕНИЕ ДЕРЕВНИ
# ============================================================
func destroy_village(village: Dictionary) -> void:
	"""Уничтожает деревню (атака игрока или поборников)."""
	if village.is_empty():
		return
	
	if village["is_home"]:
		player_home_village = {}
	if village["is_subordinate"]:
		subordinate_villages.erase(village)
	
	villages.erase(village)
	village_destroyed.emit(village)
	_log("💀 Деревня на (%d, %d) уничтожена!" % [village["center"].x, village["center"].y])

# ============================================================
# ОБНОВЛЕНИЕ КАЖДЫЙ ХОД
# ============================================================
func process_turn() -> void:
	"""Вызывается в конце каждого хода."""
	_turn_count += 1
	
	for village in villages:
		check_bandit_attack(village)
		if village["owner"] != null:
			process_village_income()
			check_trader_visit(village)

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# ============================================================
func get_village_at_tile(tile: Vector2i) -> Dictionary:
	"""Находит деревню на заданном тайле."""
	for village in villages:
		if village["tiles"].has(tile):
			return village
	return {}

func get_player_home() -> Dictionary:
	"""Возвращает домашнюю деревню игрока."""
	return player_home_village

func get_subordinate_villages() -> Array[Dictionary]:
	"""Возвращает подконтрольные деревни."""
	return subordinate_villages

func get_villages_by_level(level: int) -> Array[Dictionary]:
	"""Возвращает деревни определённого уровня."""
	return villages.filter(func(v): return v["level"] == level)

func _log(message: String) -> void:
	"""Логирование."""
	print("🏘️ " + message)

# ============================================================
# ПОЛУЧЕНИЕ ДАННЫХ (для UI)
# ============================================================
func get_all_villages() -> Array[Dictionary]:
	"""Возвращает все деревни."""
	return villages

func get_village_data(village: Dictionary) -> Dictionary:
	"""Возвращает подробные данные деревни."""
	if village.is_empty():
		return {}
	
	return {
		"center": village["center"],
		"level": village["level"],
		"level_name": VILLAGE_LEVELS.get(village["level"], {}).get("name", ""),
		"owner": village["owner"],
		"is_home": village["is_home"],
		"is_subordinate": village["is_subordinate"],
		"districts": village["districts"],
		"influence": village["influence"],
		"quests_completed": village["quests_completed"],
		"defense_bonus": village["defense_bonus"],
		"income_multiplier": village["income_multiplier"],
		"trader_interval": village["trader_interval"]
	}

func get_available_districts(village: Dictionary) -> Array[Dictionary]:
	"""Возвращает доступные для строительства районы."""
	var available: Array[Dictionary] = []
	for type_key in DISTRICT_TYPES.keys():
		var data: Dictionary = DISTRICT_TYPES[type_key]
		if village["level"] >= data.get("required_level", 1):
			available.append({"type": type_key, "data": data})
	return available
