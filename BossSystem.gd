extends Node

# ============================================================
# СИСТЕМА БОССОВ
# Плохая История Игроков v8.7
# Боссы привязаны к биомам, имеют миньонов и уникальные действия.
# Вдохновение: Dark Souls (аренные боссы) + Minecraft (логво боссов).
# ============================================================

# ============================================================
# СИГНАЛЫ
# ============================================================
signal boss_spawned(boss_pawn: Node3D, biome_center: Vector2i)
signal boss_died(boss_pawn: Node3D, rewards: Dictionary)
signal boss_action_used(boss_pawn: Node3D, action_name: String)
signal minion_summoned(boss_pawn: Node3D, minion_pawn: Node3D)
signal boss_territory_entered(boss_pawn: Node3D, intruder: Node)
signal boss_biome_transformed(biome_center: Vector2i, new_status: String)

# ============================================================
# ТИПЫ ДЕЙСТВИЙ БОССОВ
# ============================================================
enum BossAction {
	ATTACK,           # Обычная атака
	SPECIAL_1,        # Уникальное действие 1
	SPECIAL_2,        # Уникальное действие 2
	SPECIAL_3,        # Уникальное действие 3
	SUMMON_MINION,    # Призыв миньона
	DEFEND,           # Защитная поза
	ENRAGE,           # Режим ярости (при низком HP)
	TELEPORT,         # Телепортация по биома
	HEAL,             # Исцеление
	FINAL_BLOW        # Финальный удар при смерти
}

# ============================================================
# НАСТРОЙКИ В ИНСПЕКТОРЕ
# ============================================================
@export_group("👹 Общие настройки боссов")
@export var boss_biome_min_size: int = 9
@export var boss_biome_max_size: int = 13
@export var boss_movement_range: int = 1  # тайлов за ход
@export var boss_perception_range: int = 6

@export_group("🧟 Миньоны")
@export var max_minions_per_boss: int = 3
@export var minion_spawn_interval: int = 3  # ходов между призывами
@export var minion_hp_percent_min: float = 0.3
@export var minion_hp_percent_max: float = 0.5
@export var minion_atk_percent_min: float = 0.4
@export var minion_atk_percent_max: float = 0.6
@export var minion_def_percent_min: float = 0.3
@export var minion_def_percent_max: float = 0.5
@export var minion_spd_percent_min: float = 0.8
@export var minion_spd_percent_max: float = 1.2

@export_group("💀 Смерть босса")
@export var boss_revival_base_turns: int = 10
@export var boss_revival_max_count: int = 3
@export var boss_stat_increase_per_revival: float = 0.2  # +20% статов за каждое воскрешение

@export_group("🗺️ Территория")
@export var territory_glow_color: Color = Color(0.7, 0.3, 1.0, 0.3)
@export var territory_warning_distance: int = 2

# ============================================================
# ВНУТРЕННИЕ ПЕРЕМЕННЫЕ
# ============================================================
var active_bosses: Array[Dictionary] = []  # [{"pawn": Node, "data": MobData, "biome_tiles": Array, "turns_since_summon": int, "revival_count": int}]
var boss_actions_db: Dictionary = {}  # База данных действий по типам боссов
var _turn_count: int = 0

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	_init_boss_actions_db()
	print("✅ BossSystem инициализирован")
	print("📊 Загружено действий для боссов: %d типов" % boss_actions_db.size())

func _init_boss_actions_db() -> void:
	"""Инициализирует базу данных действий боссов."""
	
	# Иссушитель
	boss_actions_db["wither"] = {
		"biome_size": 9,
		"movement_range": 1,
		"minion_interval": 3,
		"max_minions": 3,
		"actions": [
			{"name": "explosive_skull", "type": BossAction.SPECIAL_1, "priority": 1, "condition": "3+ enemies in range", "cooldown": 0, "description": "Урон 5 всем в радиусе 2 тайлов"},
			{"name": "wither_curse", "type": BossAction.SPECIAL_2, "priority": 2, "condition": "target with max HP", "cooldown": 2, "description": "CURSED -2 ко всем статам на 3 хода"},
			{"name": "summon_minion", "type": BossAction.SUMMON_MINION, "priority": 3, "condition": "minions < 3", "cooldown": 0, "description": "Призывает 1 миньона"},
			{"name": "dark_dash", "type": BossAction.TELEPORT, "priority": 4, "condition": "HP < 40%", "cooldown": 3, "description": "Телепорт + взрыв на старом месте"},
			{"name": "corruption_shield", "type": BossAction.DEFEND, "priority": 5, "condition": "every 5 turns", "cooldown": 5, "description": "Иммунитет к урону на 1 ход"},
			{"name": "final_explosion", "type": BossAction.FINAL_BLOW, "priority": 0, "condition": "on death", "cooldown": 0, "description": "Урон 20 всем на арене"}
		],
		"minion_templates": ["wither_skeleton", "wither_shadow"]
	}
	
	# Дракон Края
	boss_actions_db["ender_dragon"] = {
		"biome_size": 13,
		"movement_range": 2,
		"minion_interval": 4,
		"max_minions": 2,
		"actions": [
			{"name": "fire_breath", "type": BossAction.SPECIAL_1, "priority": 1, "condition": "enemies in line", "cooldown": 0, "description": "Урон 4 по линии 5 тайлов + облако огня"},
			{"name": "fly", "type": BossAction.TELEPORT, "priority": 2, "condition": "every 3 turns", "cooldown": 3, "description": "Перемещение на любой тайл, неуязвимость"},
			{"name": "summon_endermen", "type": BossAction.SUMMON_MINION, "priority": 3, "condition": "minions < 2", "cooldown": 0, "description": "Призывает 2 эндерменов"},
			{"name": "tail_swipe", "type": BossAction.SPECIAL_2, "priority": 4, "condition": "enemy adjacent", "cooldown": 0, "description": "Урон 6 + отбрасывание на 3 тайла"},
			{"name": "roar", "type": BossAction.SPECIAL_3, "priority": 5, "condition": "every 4 turns", "cooldown": 4, "description": "-2 SPD всем врагам на 2 хода"},
			{"name": "dive", "type": BossAction.ATTACK, "priority": 6, "condition": "enemy HP < 30%", "cooldown": 0, "description": "Двойной урон одной цели"}
		],
		"minion_templates": ["enderman_guard", "baby_dragon"]
	}
	
	# Варден
	boss_actions_db["warden"] = {
		"biome_size": 9,
		"movement_range": 1,
		"minion_interval": 2,
		"max_minions": 2,
		"actions": [
			{"name": "seismic_strike", "type": BossAction.SPECIAL_1, "priority": 1, "condition": "enemies moved this turn", "cooldown": 0, "description": "Урон 8 всем двигавшимся, игнорирует DEF"},
			{"name": "scream", "type": BossAction.SPECIAL_2, "priority": 2, "condition": "every 3 turns", "cooldown": 3, "description": "Оглушение всех врагов на 1 ход"},
			{"name": "absorb", "type": BossAction.HEAL, "priority": 3, "condition": "after attack", "cooldown": 0, "description": "Лечится на 50% от нанесённого урона"},
			{"name": "blind_rage", "type": BossAction.ENRAGE, "priority": 4, "condition": "HP < 50%", "cooldown": 0, "description": "+5 ATK, -2 DEF на 3 хода, случайная цель"},
			{"name": "underground_strike", "type": BossAction.SPECIAL_3, "priority": 5, "condition": "enemies far", "cooldown": 2, "description": "Урон 10 из-под земли по случайному тайлу"},
			{"name": "regenerate", "type": BossAction.HEAL, "priority": 6, "condition": "HP < 40% and no enemies nearby", "cooldown": 0, "description": "+15 HP"}
		],
		"minion_templates": ["blind_guardian", "sculk_creeper"]
	}
	
	# Древний страж
	boss_actions_db["ancient_guardian"] = {
		"biome_size": 11,
		"movement_range": 1,
		"minion_interval": 3,
		"max_minions": 4,
		"actions": [
			{"name": "time_curse", "type": BossAction.SPECIAL_1, "priority": 1, "condition": "always", "cooldown": 0, "description": "-1 действие всем врагам на 2 хода"},
			{"name": "summon_skeletons", "type": BossAction.SUMMON_MINION, "priority": 2, "condition": "minions < 4", "cooldown": 0, "description": "Призывает 3 скелетов"},
			{"name": "dark_shield", "type": BossAction.DEFEND, "priority": 3, "condition": "HP < 60%", "cooldown": 4, "description": "+5 DEF всем союзникам на 3 хода"},
			{"name": "death_wave", "type": BossAction.SPECIAL_2, "priority": 4, "condition": "every 5 turns", "cooldown": 5, "description": "Мгновенно убивает врагов с HP < 20%"},
			{"name": "teleport_swap", "type": BossAction.TELEPORT, "priority": 5, "condition": "when attacked", "cooldown": 2, "description": "Меняется местами с случайным миньоном"},
			{"name": "final_curse", "type": BossAction.FINAL_BLOW, "priority": 0, "condition": "on death", "cooldown": 0, "description": "CURSED -3 ко всем статам всем врагам до конца партии"}
		],
		"minion_templates": ["ancient_skeleton", "guardian_shadow"]
	}

# ============================================================
# СОЗДАНИЕ БОССА
# ============================================================
func spawn_boss(boss_data: MobData, center_tile: Vector2i, board: Node) -> Node3D:
	"""Создаёт босса и его территорию."""
	if boss_data == null:
		push_warning("BossSystem: boss_data is null!")
		return null
	
	# Определяем тип босса
	var boss_type: String = _get_boss_type(boss_data)
	var config: Dictionary = boss_actions_db.get(boss_type, {})
	
	if config.is_empty():
		push_warning("BossSystem: неизвестный тип босса: %s" % boss_type)
		config = _get_default_config()
	
	# Генерируем тайлы биома босса
	var biome_tiles: Array[Vector2i] = _generate_boss_biome(center_tile, config.get("biome_size", 9))
	
	# Создаём визуального босса
	var boss_pawn: Node3D = _create_boss_pawn(boss_data, center_tile, board)
	if boss_pawn == null:
		return null
	
	# Регистрируем босса
	var boss_record: Dictionary = {
		"pawn": boss_pawn,
		"data": boss_data,
		"type": boss_type,
		"config": config,
		"biome_tiles": biome_tiles,
		"center": center_tile,
		"turns_since_summon": 0,
		"minion_count": 0,
		"minions": [],
		"revival_count": 0,
		"action_cooldowns": {},
		"current_action": null
	}
	
	active_bosses.append(boss_record)
	
	# Визуализируем территорию
	_mark_boss_territory(biome_tiles, board)
	
	boss_spawned.emit(boss_pawn, center_tile)
	_log("👹 Босс %s заспавнен на (%d, %d), биом %d тайлов" % [boss_data.mob_name, center_tile.x, center_tile.y, biome_tiles.size()])
	
	return boss_pawn

func _get_boss_type(boss_data: MobData) -> String:
	"""Определяет тип босса по имени."""
	var name_lower: String = boss_data.mob_name.to_lower()
	
	if "иссушитель" in name_lower or "wither" in name_lower:
		return "wither"
	elif "дракон" in name_lower or "dragon" in name_lower:
		return "ender_dragon"
	elif "варден" in name_lower or "warden" in name_lower:
		return "warden"
	elif "древний" in name_lower or "ancient" in name_lower or "страж" in name_lower:
		return "ancient_guardian"
	
	return "unknown"

func _get_default_config() -> Dictionary:
	return {
		"biome_size": 9,
		"movement_range": 1,
		"minion_interval": 3,
		"max_minions": 2,
		"actions": [],
		"minion_templates": []
	}

func _generate_boss_biome(center: Vector2i, size: int) -> Array[Vector2i]:
	"""Генерирует тайлы биома босса."""
	var tiles: Array[Vector2i] = []
	var radius: int = int(sqrt(float(size))) / 2
	
	for x in range(-radius, radius + 1):
		for y in range(-radius, radius + 1):
			if tiles.size() < size:
				tiles.append(Vector2i(center.x + x, center.y + y))
	
	return tiles

func _create_boss_pawn(boss_data: MobData, center: Vector2i, board: Node) -> Node3D:
	"""Создаёт визуального босса. Если есть mob_pawn_scene — используем его."""
	if board == null:
		return null
	
	# Пробуем получить сцену моба из Board
	if board.has_method("get_mob_pawn_scene"):
		var scene: PackedScene = board.call("get_mob_pawn_scene")
		if scene != null:
			var pawn: Node3D = scene.instantiate()
			board.add_child(pawn)
			pawn.global_position = Vector3(center.x * 2.0, 0.5, center.y * 2.0)
			if pawn.has_method("setup"):
				pawn.call("setup", boss_data, center)
			return pawn
	
	# Заглушка если сцены нет
	var placeholder: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(1.5, 1.5, 1.5)
	placeholder.mesh = box
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 0.2, 0.8)
	mat.emission = Color(0.5, 0.2, 0.8)
	mat.emission_energy_multiplier = 2.0
	placeholder.material_override = mat
	board.add_child(placeholder)
	placeholder.global_position = Vector3(center.x * 2.0, 0.75, center.y * 2.0)
	
	return placeholder

func _mark_boss_territory(tiles: Array[Vector2i], board: Node) -> void:
	"""Визуально помечает территорию босса."""
	# Здесь можно добавить визуальные эффекты на тайлах
	# Например, изменить цвет тайлов или добавить частицы
	pass

# ============================================================
# ХОД БОССА
# ============================================================
func process_boss_turns() -> void:
	"""Обрабатывает ходы всех активных боссов."""
	_turn_count += 1
	
	for boss_record in active_bosses:
		if not is_instance_valid(boss_record["pawn"]):
			continue
		
		boss_record["turns_since_summon"] += 1
		
		# Уменьшаем кулдауны действий
		_update_cooldowns(boss_record)
		
		# Выбираем и выполняем действие
		var action: Dictionary = _choose_boss_action(boss_record)
		if not action.is_empty():
			_execute_boss_action(boss_record, action)
		
		# Проверяем призыв миньонов
		if boss_record["turns_since_summon"] >= boss_record["config"].get("minion_interval", 3):
			if boss_record["minion_count"] < boss_record["config"].get("max_minions", 3):
				_summon_minion(boss_record)
				boss_record["turns_since_summon"] = 0

func _update_cooldowns(boss_record: Dictionary) -> void:
	"""Уменьшает кулдауны действий."""
	var cooldowns: Dictionary = boss_record["action_cooldowns"]
	for action_name in cooldowns.keys():
		cooldowns[action_name] = max(0, cooldowns[action_name] - 1)

func _choose_boss_action(boss_record: Dictionary) -> Dictionary:
	"""Выбирает лучшее действие босса на основе приоритетов и условий."""
	var actions: Array = boss_record["config"].get("actions", [])
	var boss_data: MobData = boss_record["data"]
	var cooldowns: Dictionary = boss_record["action_cooldowns"]
	
	var available: Array[Dictionary] = []
	
	for action in actions:
		var action_name: String = action.get("name", "")
		var cooldown: int = action.get("cooldown", 0)
		
		# Проверяем кулдаун
		if cooldowns.get(action_name, 0) > 0:
			continue
		
		# Проверяем условие
		if _check_action_condition(boss_record, action):
			available.append(action)
	
	if available.is_empty():
		# Если нет доступных действий — обычная атака
		return {"name": "basic_attack", "type": BossAction.ATTACK}
	
	# Сортируем по приоритету (меньше = важнее)
	available.sort_custom(func(a, b): return int(a.get("priority", 99)) < int(b.get("priority", 99)))
	
	return available[0]

func _check_action_condition(boss_record: Dictionary, action: Dictionary) -> bool:
	"""Проверяет условие использования действия."""
	var condition: String = action.get("condition", "")
	var boss_data: MobData = boss_record["data"]
	
	if condition == "always":
		return true
	
	if condition == "on death":
		return boss_data.max_hp <= 0
	
	if condition == "every 3 turns":
		return boss_record["turns_since_summon"] % 3 == 0
	
	if condition == "every 4 turns":
		return boss_record["turns_since_summon"] % 4 == 0
	
	if condition == "every 5 turns":
		return boss_record["turns_since_summon"] % 5 == 0
	
	if condition.begins_with("HP <"):
		var threshold_str: String = condition.replace("HP < ", "").replace("%", "")
		var threshold: float = float(threshold_str) / 100.0
		var hp_percent: float = float(boss_data.max_hp) / float(boss_data.max_hp)  # TODO: использовать current_hp
		return hp_percent < threshold
	
	if condition.begins_with("minions <"):
		var max_minions: int = int(condition.replace("minions < ", ""))
		return boss_record["minion_count"] < max_minions
	
	# По умолчанию — доступно
	return true

func _execute_boss_action(boss_record: Dictionary, action: Dictionary) -> void:
	"""Выполняет действие босса."""
	var action_name: String = action.get("name", "unknown")
	var action_type: int = action.get("type", BossAction.ATTACK)
	var cooldown: int = action.get("cooldown", 0)
	
	# Устанавливаем кулдаун
	if cooldown > 0:
		boss_record["action_cooldowns"][action_name] = cooldown
	
	# Выполняем в зависимости от типа
	match action_type:
		BossAction.ATTACK:
			_boss_basic_attack(boss_record)
		BossAction.SPECIAL_1, BossAction.SPECIAL_2, BossAction.SPECIAL_3:
			_boss_special_attack(boss_record, action)
		BossAction.SUMMON_MINION:
			_summon_minion(boss_record)
		BossAction.DEFEND:
			_boss_defend(boss_record, action)
		BossAction.ENRAGE:
			_boss_enrage(boss_record, action)
		BossAction.TELEPORT:
			_boss_teleport(boss_record, action)
		BossAction.HEAL:
			_boss_heal(boss_record, action)
		BossAction.FINAL_BLOW:
			_boss_final_blow(boss_record, action)
	
	boss_action_used.emit(boss_record["pawn"], action_name)
	_log("👹 %s использует: %s" % [boss_record["data"].mob_name, action_name])

# ============================================================
# ДЕЙСТВИЯ БОССОВ
# ============================================================

func _boss_basic_attack(boss_record: Dictionary) -> void:
	"""Обычная атака босса."""
	# Здесь должна быть логика атаки ближайшего врага
	pass

func _boss_special_attack(boss_record: Dictionary, action: Dictionary) -> void:
	"""Уникальная атака босса."""
	# Реализация зависит от конкретного действия
	pass

func _boss_defend(boss_record: Dictionary, action: Dictionary) -> void:
	"""Защитная поза."""
	pass

func _boss_enrage(boss_record: Dictionary, action: Dictionary) -> void:
	"""Режим ярости."""
	pass

func _boss_teleport(boss_record: Dictionary, action: Dictionary) -> void:
	"""Телепортация по биома."""
	var biome_tiles: Array[Vector2i] = boss_record["biome_tiles"]
	if biome_tiles.is_empty():
		return
	
	var new_tile: Vector2i = biome_tiles[randi() % biome_tiles.size()]
	var pawn: Node3D = boss_record["pawn"]
	
	if pawn.has_method("move_to"):
		pawn.call("move_to", new_tile)
	else:
		pawn.global_position = Vector3(new_tile.x * 2.0, 0.5, new_tile.y * 2.0)

func _boss_heal(boss_record: Dictionary, action: Dictionary) -> void:
	"""Исцеление."""
	var boss_data: MobData = boss_record["data"]
	var heal_amount: int = int(boss_data.max_hp * 0.1)
	boss_data.heal(heal_amount)

func _boss_final_blow(boss_record: Dictionary, action: Dictionary) -> void:
	"""Финальный удар при смерти."""
	pass

# ============================================================
# МИНЬОНЫ
# ============================================================

func _summon_minion(boss_record: Dictionary) -> void:
	"""Призывает миньона для босса."""
	var boss_data: MobData = boss_record["data"]
	var boss_type: String = boss_record["type"]
	var config: Dictionary = boss_record["config"]
	
	var templates: Array = config.get("minion_templates", [])
	if templates.is_empty():
		return
	
	# Выбираем случайный шаблон
	var template_name: String = templates[randi() % templates.size()]
	
	# Генерируем миньона на основе босса
	var minion_data: MobData = _generate_minion_from_boss(boss_data, template_name)
	if minion_data == null:
		return
	
	# Находим свободный тайл в биоме
	var spawn_tile: Vector2i = _find_free_boss_tile(boss_record)
	if spawn_tile == Vector2i(-1, -1):
		return
	
	# Создаём миньона
	var board: Node = _get_board()
	if board == null:
		return
	
	var minion_pawn: Node3D = _create_boss_pawn(minion_data, spawn_tile, board)
	if minion_pawn == null:
		return
	
	# Регистрируем миньона
	boss_record["minions"].append(minion_pawn)
	boss_record["minion_count"] += 1
	
	minion_summoned.emit(boss_record["pawn"], minion_pawn)
	_log("🧟 %s призвал миньона %s на (%d, %d)" % [boss_data.mob_name, minion_data.mob_name, spawn_tile.x, spawn_tile.y])

func _generate_minion_from_boss(boss_data: MobData, template_name: String) -> MobData:
	"""Генерирует миньона на основе босса."""
	var minion: MobData = MobData.new()
	
	# Базовые статы от босса с процентами
	minion.mob_name = _get_minion_name(boss_data.mob_name, template_name)
	minion.faction = boss_data.faction
	minion.max_hp = _random_percent(boss_data.max_hp, minion_hp_percent_min, minion_hp_percent_max)
	minion.atk = _random_percent(boss_data.atk, minion_atk_percent_min, minion_atk_percent_max)
	minion.defense = _random_percent(boss_data.defense, minion_def_percent_min, minion_def_percent_max)
	minion.spd = _random_percent(boss_data.spd, minion_spd_percent_min, minion_spd_percent_max)
	minion.xp_reward = int(boss_data.xp_reward * 0.3)
	
	# Способность — случайная из возможных
	minion.ability = _get_random_minion_ability()
	minion.description = "Миньон босса %s" % boss_data.mob_name
	
	return minion

func _get_minion_name(boss_name: String, template: String) -> String:
	"""Генерирует имя миньона."""
	var prefixes: Dictionary = {
		"wither_skeleton": "Скелет-иссушитель",
		"wither_shadow": "Тень Иссушителя",
		"enderman_guard": "Эндермен-страж",
		"baby_dragon": "Дракончик",
		"blind_guardian": "Слепой страж",
		"sculk_creeper": "Скалк-крипер",
		"ancient_skeleton": "Древний скелет",
		"guardian_shadow": "Тень стража"
	}
	
	return prefixes.get(template, "Миньон %s" % boss_name)

func _random_percent(base: int, min_pct: float, max_pct: float) -> int:
	"""Возвращает случайное значение в процентном диапазоне от base."""
	var pct: float = randf_range(min_pct, max_pct)
	return max(1, int(base * pct))

func _get_random_minion_ability() -> int:
	"""Возвращает случайную способность для миньона."""
	var abilities: Array[int] = [
		MobData.SpecialAbility.POISON,
		MobData.SpecialAbility.TELEPORT,
		MobData.SpecialAbility.SHIELD,
		MobData.SpecialAbility.CURSE,
		MobData.SpecialAbility.BERSERK
	]
	return abilities[randi() % abilities.size()]

func _find_free_boss_tile(boss_record: Dictionary) -> Vector2i:
	"""Находит свободный тайл в биоме босса."""
	var biome_tiles: Array[Vector2i] = boss_record["biome_tiles"]
	var occupied: Array[Vector2i] = []
	
	# Собираем занятые тайлы (босс + миньоны)
	occupied.append(boss_record["center"])
	for minion in boss_record["minions"]:
		if is_instance_valid(minion) and minion.has_method("get_position_tile"):
			occupied.append(minion.call("get_position_tile"))
	
	# Ищем свободный
	for tile in biome_tiles:
		if not tile in occupied:
			return tile
	
	return Vector2i(-1, -1)

# ============================================================
# СМЕРТЬ БОССА
# ============================================================

func handle_boss_death(boss_record: Dictionary) -> Dictionary:
	"""Обрабатывает смерть босса."""
	var boss_data: MobData = boss_record["data"]
	var rewards: Dictionary = {}
	
	# Проверяем воскрешение
	if boss_data.revival_timer > 0 and boss_record["revival_count"] < boss_revival_max_count:
		boss_record["revival_count"] += 1
		boss_data.reset_revival_timer()
		
		# Усиливаем босса
		var multiplier: float = 1.0 + (boss_stat_increase_per_revival * boss_record["revival_count"])
		boss_data.max_hp = int(boss_data.max_hp * multiplier)
		boss_data.atk = int(boss_data.atk * multiplier)
		
		_log("🔄 %s воскрес! (%d раз, +%.0f%% статов)" % [boss_data.mob_name, boss_record["revival_count"], (multiplier - 1.0) * 100])
		return {"revived": true}
	
	# Босс умирает окончательно
	rewards = _calculate_boss_rewards(boss_data)
	boss_died.emit(boss_record["pawn"], rewards)
	
	# Удаляем миньонов
	for minion in boss_record["minions"]:
		if is_instance_valid(minion):
			minion.queue_free()
	
	# Удаляем босса из активных
	active_bosses.erase(boss_record)
	
	# Трансформируем биом
	_transform_boss_biome(boss_record)
	
	_log("💀 %s погиб окончательно! Награды: %s" % [boss_data.mob_name, str(rewards)])
	
	return {"revived": false, "rewards": rewards}

func _calculate_boss_rewards(boss_data: MobData) -> Dictionary:
	"""Рассчитывает награды за босса."""
	return {
		"xp": boss_data.xp_reward * 5,
		"emeralds": randi_range(50, 150),
		"essences": randi_range(3, 8),
		"artifact_chance": 1.0,  # 100% шанс артефакта с босса
		"unique_item_chance": 0.3  # 30% шанс уникального предмета
	}

func _transform_boss_biome(boss_record: Dictionary) -> void:
	"""Трансформирует биом после смерти босса."""
	var center: Vector2i = boss_record["center"]
	boss_biome_transformed.emit(center, "cleansed")
	_log("🗺️ Биом босса на (%d, %d) очищен" % [center.x, center.y])

# ============================================================
# ПРОВЕРКА ТЕРРИТОРИИ
# ============================================================

func check_territory_intrusion(intruder_pos: Vector2i) -> Dictionary:
	"""Проверяет, вторгся ли кто-то на территорию босса."""
	for boss_record in active_bosses:
		if intruder_pos in boss_record["biome_tiles"]:
			var distance_to_center: int = abs(intruder_pos.x - boss_record["center"].x) + abs(intruder_pos.y - boss_record["center"].y)
			
			if distance_to_center <= territory_warning_distance:
				return {
					"boss": boss_record,
					"distance": distance_to_center,
					"warning": true
				}
	
	return {}

func is_tile_in_boss_biome(tile: Vector2i) -> bool:
	"""Проверяет, находится ли тайл в биоме какого-либо босса."""
	for boss_record in active_bosses:
		if tile in boss_record["biome_tiles"]:
			return true
	return false

func get_boss_at_tile(tile: Vector2i) -> Dictionary:
	"""Возвращает босса, чей биом содержит этот тайл."""
	for boss_record in active_bosses:
		if tile in boss_record["biome_tiles"]:
			return boss_record
	return {}

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# ============================================================

func _get_board() -> Node:
	"""Получает ссылку на Board."""
	if has_node("/root/Board"):
		return get_node("/root/Board")
	return null

func _log(message: String) -> void:
	print("👹 " + message)

# ============================================================
# ПУБЛИЧНЫЕ МЕТОДЫ
# ============================================================

func get_active_bosses() -> Array[Dictionary]:
	return active_bosses.duplicate()

func get_boss_count() -> int:
	return active_bosses.size()

func is_boss_active(boss_data: MobData) -> bool:
	for boss_record in active_bosses:
		if boss_record["data"] == boss_data:
			return true
	return false
