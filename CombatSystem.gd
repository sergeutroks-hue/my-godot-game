extends Node

# ============================================================
# СИСТЕМА БОЁВ
# Плохая История Игроков v8.7
# Пошаговые тактические бои на арене 12x12.
# Вдохновение: Heroes 5 (расстановка) + TFT (синергии фракций).
# ============================================================

# ============================================================
# СИГНАЛЫ
# ============================================================
signal combat_started(player_units: Array, enemy_units: Array)
signal combat_ended(result: Dictionary)  # {"winner": "player"/"enemy", "rewards": {...}}
signal unit_turn_started(unit: Node)
signal unit_turn_ended(unit: Node)
signal unit_damaged(unit: Node, damage: int)
signal unit_died(unit: Node)
signal faction_synergy_activated(faction: String, level: int)
signal combat_log_message(message: String)

# ============================================================
# НАСТРОЙКИ В ИНСПЕКТОРЕ
# ============================================================
@export_group("🎯 Арена")
@export var arena_size: Vector2i = Vector2i(12, 12)
@export var tile_size: float = 64.0
@export var max_units_per_side: int = 5
@export var max_initiative_rolls: int = 3

@export_group("⚔️ Баланс")
@export var base_damage_multiplier: float = 1.0
@export var defense_reduction: float = 0.5  # DEF снижает урон на 50%
@export var critical_chance: float = 0.1  # 10% шанс крита
@export var critical_multiplier: float = 2.0
@export var dodge_chance_base: float = 0.05  # 5% базовый шанс уклонения

@export_group("🏆 Награды")
@export var xp_multiplier: float = 1.0
@export var essence_drop_chance: float = 0.6
@export var artifact_drop_chance: float = 0.05

@export_group("🎲 Инициатива")
@export var initiative_base: int = 150
@export var initiative_spd_multiplier: int = 1
@export var initiative_ally_bonus: int = 2
@export var initiative_enemy_penalty: int = 1

# ============================================================
# ВНУТРЕННИЕ ПЕРЕМЕННЫЕ
# ============================================================
enum CombatPhase { SETUP, PLAYER_TURN, ENEMY_TURN, RESOLUTION, ENDED }
var current_phase: CombatPhase = CombatPhase.SETUP

var player_units: Array[Node] = []
var enemy_units: Array[Node] = []
var all_units: Array[Node] = []
var initiative_order: Array[Dictionary] = []  # [{"unit": Node, "initiative": int}]
var current_unit_index: int = 0

var arena_tiles: Array[Array] = []  # 2D массив тайлов
var obstacles: Array[Dictionary] = []  # [{"pos": Vector2i, "type": String}]

var faction_counts: Dictionary = {}  # {"undead": 3, "arthropod": 2, ...}
var active_synergies: Array[Dictionary] = []

var combat_log: Array[String] = []
var turn_count: int = 0

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	print("✅ CombatSystem инициализирован")

# ============================================================
# НАЧАЛО БОЯ
# ============================================================
func start_combat(player_team: Array, enemy_team: Array, biome: CardData = null) -> void:
	"""Начинает бой. player_team и enemy_team — массивы узлов (юнитов)."""
	if player_team.is_empty() or enemy_team.is_empty():
		push_warning("CombatSystem: одна из команд пуста!")
		return
	
	# Очистка предыдущего боя
	_cleanup_combat()
	
	# Установка команд
	player_units = player_team.duplicate()
	enemy_units = enemy_team.duplicate()
	all_units = player_units + enemy_units
	
	# Проверка лимитов
	if player_units.size() > max_units_per_side:
		push_warning("CombatSystem: игрок превысил лимит юнитов (%d/%d)" % [player_units.size(), max_units_per_side])
		player_units = player_units.slice(0, max_units_per_side)
	if enemy_units.size() > max_units_per_side:
		push_warning("CombatSystem: враг превысил лимит юнитов (%d/%d)" % [enemy_units.size(), max_units_per_side])
		enemy_units = enemy_units.slice(0, max_units_per_side)
	
	# Генерация арены
	if biome != null:
		_generate_arena(biome)
	else:
		_generate_default_arena()
	
	# Расстановка юнитов (пока случайная, потом будет UI)
	_place_units_randomly()
	
	# Подсчёт фракций
	_calculate_faction_counts()
	
	# Расчёт инициативы
	_calculate_initiative()
	
	# Начало
	current_phase = CombatPhase.PLAYER_TURN
	turn_count = 0
	combat_started.emit(player_units, enemy_units)
	_log("⚔️ Бой начался! Игроков: %d, Врагов: %d" % [player_units.size(), enemy_units.size()])
	
	# Первый ход
	_process_next_turn()

func _cleanup_combat() -> void:
	"""Очищает данные предыдущего боя."""
	player_units.clear()
	enemy_units.clear()
	all_units.clear()
	initiative_order.clear()
	arena_tiles.clear()
	obstacles.clear()
	faction_counts.clear()
	active_synergies.clear()
	combat_log.clear()
	current_unit_index = 0
	turn_count = 0
	current_phase = CombatPhase.SETUP

# ============================================================
# ГЕНЕРАЦИЯ АРЕНЫ
# ============================================================
func _generate_arena(biome: CardData) -> void:
	"""Генерирует арену на основе биома."""
	arena_tiles.resize(arena_size.x)
	for x in range(arena_size.x):
		arena_tiles[x] = []
		arena_tiles[x].resize(arena_size.y)
		for y in range(arena_size.y):
			arena_tiles[x][y] = {
				"passable": true,
				"obstacle": null,
				"biome_effect": null
			}
	
	# Добавляем препятствия в зависимости от биома
	_add_biome_obstacles(biome)

func _generate_default_arena() -> void:
	"""Генерирует стандартную арену без препятствий."""
	arena_tiles.resize(arena_size.x)
	for x in range(arena_size.x):
		arena_tiles[x] = []
		arena_tiles[x].resize(arena_size.y)
		for y in range(arena_size.y):
			arena_tiles[x][y] = {"passable": true, "obstacle": null, "biome_effect": null}

func _add_biome_obstacles(biome: CardData) -> void:
	"""Добавляет препятствия в зависимости от биома."""
	var biome_type: String = str(biome.get("biome")) if "biome" in biome else ""
	
	match biome_type.to_upper():
		"PLAINS":
			_add_obstacles("tree", 4)
			_add_obstacles("rock", 2)
		"DESERT":
			_add_obstacles("dune", 5)
			_add_obstacles("cactus", 2)
		"MOUNTAINS":
			_add_obstacles("rock", 6)
			_add_obstacles("cliff", 1)
		"SWAMP":
			_add_obstacles("swamp", 5)
			_add_obstacles("tree", 2)
		"DARK_FOREST":
			_add_obstacles("tree", 7)
		"NETHER":
			_add_obstacles("lava", 3)
			_add_obstacles("basalt", 4)
		"END":
			_add_obstacles("void", 3)
			_add_obstacles("crystal", 2)
		_:
			_add_obstacles("rock", 3)

func _add_obstacles(type: String, count: int) -> void:
	"""Добавляет случайные препятствия на арену."""
	for i in range(count):
		var pos: Vector2i = Vector2i(randi() % arena_size.x, randi() % arena_size.y)
		# Не ставим на стартовые позиции (первые 2 и последние 2 колонки)
		if pos.x < 2 or pos.x >= arena_size.x - 2:
			pos.x = 2 + randi() % (arena_size.x - 4)
		
		if arena_tiles[pos.x][pos.y]["passable"]:
			arena_tiles[pos.x][pos.y]["passable"] = false
			arena_tiles[pos.x][pos.y]["obstacle"] = type
			obstacles.append({"pos": pos, "type": type})

# ============================================================
# РАССТАНОВКА ЮНИТОВ
# ============================================================
func _place_units_randomly() -> void:
	"""Расставляет юнитов случайно (временная заглушка)."""
	# Игроки слева (колонки 0-2)
	for unit in player_units:
		var pos: Vector2i = _find_free_tile(0, 2)
		if pos != Vector2i(-1, -1):
			unit.global_position = Vector2(pos.x * tile_size, pos.y * tile_size)
			unit.set_meta("tile_pos", pos)
	
	# Враги справа (колонки 9-11)
	for unit in enemy_units:
		var pos: Vector2i = _find_free_tile(arena_size.x - 3, arena_size.x - 1)
		if pos != Vector2i(-1, -1):
			unit.global_position = Vector2(pos.x * tile_size, pos.y * tile_size)
			unit.set_meta("tile_pos", pos)

func _find_free_tile(min_x: int, max_x: int) -> Vector2i:
	"""Находит свободный тайл в диапазоне колонок."""
	for attempt in range(20):
		var x: int = min_x + randi() % (max_x - min_x + 1)
		var y: int = randi() % arena_size.y
		if arena_tiles[x][y]["passable"]:
			return Vector2i(x, y)
	return Vector2i(-1, -1)

# ============================================================
# ИНИЦИАТИВА
# ============================================================
func _calculate_initiative() -> void:
	"""Рассчитывает инициативу для всех юнитов."""
	initiative_order.clear()
	
	for unit in all_units:
		if not is_instance_valid(unit):
			continue
		
		var spd: int = _get_unit_stat(unit, "spd", 2)
		var is_player: bool = player_units.has(unit)
		var ally_count: int = player_units.size() if is_player else enemy_units.size()
		var enemy_count: int = enemy_units.size() if is_player else player_units.size()
		
		var roll: int = randi() % 20 + 1  # d20
		var initiative: int = initiative_base + roll + (spd * initiative_spd_multiplier) + (ally_count * initiative_ally_bonus) - (enemy_count * initiative_enemy_penalty)
		
		initiative_order.append({"unit": unit, "initiative": initiative, "is_player": is_player})
	
	# Сортировка по инициативе (по убыванию)
	initiative_order.sort_custom(func(a, b): return a["initiative"] > b["initiative"])
	var initiatives_text: String = ""
	for entry in initiative_order:
		if initiatives_text != "":
			initiatives_text += ", "
		initiatives_text += str(entry["initiative"])
	_log("📊 Порядок хода: " + initiatives_text)


# ============================================================
# ОБРАБОТКА ХОДОВ
# ============================================================
func _process_next_turn() -> void:
	"""Переходит к следующему юниту в порядке инициативы."""
	if current_phase == CombatPhase.ENDED:
		return
	
	# Проверяем конец боя
	if _check_combat_end():
		return
	
	# Находим следующего живого юнита
	var found: bool = false
	while current_unit_index < initiative_order.size():
		var entry: Dictionary = initiative_order[current_unit_index]
		var unit: Node = entry["unit"]
		
		if is_instance_valid(unit) and _is_unit_alive(unit):
			found = true
			break
		
		current_unit_index += 1
	
	if not found:
		# Все походили — новый раунд
		_start_new_round()
		return
	
	# Ход юнита
	var unit: Node = initiative_order[current_unit_index]["unit"]
	var is_player: bool = initiative_order[current_unit_index]["is_player"]
	
	current_phase = CombatPhase.PLAYER_TURN if is_player else CombatPhase.ENEMY_TURN
	unit_turn_started.emit(unit)
	_log("➡️ Ход: %s" % _get_unit_name(unit))
	
	# AI или игрок делает действие
	if is_player:
		# Ждём ввода игрока (через UI)
		pass
	else:
		# AI ходит автоматически
		_ai_take_turn(unit)
	
	current_unit_index += 1

func _start_new_round() -> void:
	"""Начинает новый раунд (все походили)."""
	turn_count += 1
	current_unit_index = 0
	
	# Пересчёт инициативы каждый раунд (опционально)
	var initiatives_text: String = ""
	for entry in initiative_order:
		if initiatives_text != "":
			initiatives_text += ", "
		initiatives_text += str(entry["initiative"])
	_log("📊 Порядок хода: " + initiatives_text)
	
	# Проверка синергий
	_check_faction_synergies()
	
	_log("🔄 Раунд %d начался" % turn_count)
	_process_next_turn()

# ============================================================
# ДЕЙСТВИЯ ЮНИТА
# ============================================================
func unit_attack(attacker: Node, target: Node) -> void:
	"""Атака одного юнита другим."""
	if not is_instance_valid(attacker) or not is_instance_valid(target):
		return
	
	if not _is_unit_alive(attacker) or not _is_unit_alive(target):
		return
	
	# Расчёт урона
	var atk: int = _get_unit_stat(attacker, "atk", 3)
	var def: int = _get_unit_stat(target, "def", 1)
	var base_damage: int = max(1, atk - int(def * defense_reduction))
	
	# Критический удар
	var is_critical: bool = randf() < critical_chance
	if is_critical:
		base_damage = int(base_damage * critical_multiplier)
		_log("💥 Критический удар! %s наносит %d урона %s" % [_get_unit_name(attacker), base_damage, _get_unit_name(target)])
	else:
		_log("⚔️ %s атакует %s на %d урона" % [_get_unit_name(attacker), _get_unit_name(target), base_damage])
	
	# Уклонение
	var dodge_chance: float = dodge_chance_base + (_get_unit_stat(target, "spd", 2) * 0.01)
	if randf() < dodge_chance:
		_log("💨 %s уклонился от атаки!" % _get_unit_name(target))
		unit_turn_ended.emit(attacker)
		_process_next_turn()
		return
	
	# Применение урона
	_apply_damage(target, base_damage)
	unit_damaged.emit(target, base_damage)
	
	# Проверка смерти
	if not _is_unit_alive(target):
		_unit_die(target)
	
	unit_turn_ended.emit(attacker)
	_process_next_turn()

func unit_move(unit: Node, new_pos: Vector2i) -> bool:
	"""Перемещение юнита на новый тайл."""
	if not is_instance_valid(unit):
		return false
	
	if not _is_tile_passable(new_pos):
		_log("❌ Тайл непроходим!")
		return false
	
	var old_pos: Vector2i = unit.get_meta("tile_pos", Vector2i(-1, -1))
	if old_pos == Vector2i(-1, -1):
		return false
	
	# Проверка дистанции (SPD определяет дальность)
	var spd: int = _get_unit_stat(unit, "spd", 2)
	var distance: int = abs(new_pos.x - old_pos.x) + abs(new_pos.y - old_pos.y)
	if distance > spd:
		_log("❌ Слишком далеко! Максимум: %d" % spd)
		return false
	
	# Перемещение
	unit.global_position = Vector2(new_pos.x * tile_size, new_pos.y * tile_size)
	unit.set_meta("tile_pos", new_pos)
	_log("🚶 %s переместился на (%d, %d)" % [_get_unit_name(unit), new_pos.x, new_pos.y])
	
	return true

func unit_use_ability(unit: Node, ability_name: String) -> void:
	"""Использование способности юнита."""
	_log("✨ %s использует способность: %s" % [_get_unit_name(unit), ability_name])
	# Здесь будет логика способностей (зависит от типа юнита)
	unit_turn_ended.emit(unit)
	_process_next_turn()

# ============================================================
# AI
# ============================================================
func _ai_take_turn(unit: Node) -> void:
	"""AI делает ход за врага."""
	if not is_instance_valid(unit):
		return
	
	# Находим ближайшего живого врага
	var target: Node = _find_nearest_enemy(unit)
	if target == null:
		_log("⚠️ %s не нашёл цель!" % _get_unit_name(unit))
		unit_turn_ended.emit(unit)
		_process_next_turn()
		return
	
	# Проверяем дистанцию
	var unit_pos: Vector2i = unit.get_meta("tile_pos", Vector2i(-1, -1))
	var target_pos: Vector2i = target.get_meta("tile_pos", Vector2i(-1, -1))
	var distance: int = abs(unit_pos.x - target_pos.x) + abs(unit_pos.y - target_pos.y)
	
	var atk_range: int = _get_unit_stat(unit, "atk_range", 1)
	
	if distance <= atk_range:
		# Атакуем
		unit_attack(unit, target)
	else:
		# Двигаемся к цели
		var new_pos: Vector2i = _find_path_toward(unit_pos, target_pos)
		if unit_move(unit, new_pos):
			unit_turn_ended.emit(unit)
			_process_next_turn()
		else:
			unit_turn_ended.emit(unit)
			_process_next_turn()

func _find_nearest_enemy(unit: Node) -> Node:
	"""Находит ближайшего живого врага."""
	var unit_pos: Vector2i = unit.get_meta("tile_pos", Vector2i(-1, -1))
	var is_player: bool = player_units.has(unit)
	var enemies: Array = enemy_units if is_player else player_units
	
	var nearest: Node = null
	var min_distance: int = 999
	
	for enemy in enemies:
		if not is_instance_valid(enemy) or not _is_unit_alive(enemy):
			continue
		
		var enemy_pos: Vector2i = enemy.get_meta("tile_pos", Vector2i(-1, -1))
		var distance: int = abs(unit_pos.x - enemy_pos.x) + abs(unit_pos.y - enemy_pos.y)
		
		if distance < min_distance:
			min_distance = distance
			nearest = enemy
	
	return nearest

func _find_path_toward(from: Vector2i, to: Vector2i) -> Vector2i:
	"""Находит следующий тайл на пути к цели (простой алгоритм)."""
	var dx: int = sign(to.x - from.x)
	var dy: int = sign(to.y - from.y)
	
	# Пробуем по X
	var new_pos: Vector2i = Vector2i(from.x + dx, from.y)
	if _is_tile_passable(new_pos):
		return new_pos
	
	# Пробуем по Y
	new_pos = Vector2i(from.x, from.y + dy)
	if _is_tile_passable(new_pos):
		return new_pos
	
	# Если оба заняты — остаёмся
	return from

# ============================================================
# УРОН И СМЕРТЬ
# ============================================================
func _apply_damage(unit: Node, damage: int) -> void:
	"""Применяет урон к юниту."""
	if not is_instance_valid(unit):
		return
	
	var current_hp: int = _get_unit_stat(unit, "hp", 10)
	var new_hp: int = max(0, current_hp - damage)
	_set_unit_stat(unit, "hp", new_hp)
	
	_log("💔 %s: %d → %d HP" % [_get_unit_name(unit), current_hp, new_hp])

func _unit_die(unit: Node) -> void:
	"""Юнит умирает."""
	_log("💀 %s погиб!" % _get_unit_name(unit))
	unit_died.emit(unit)
	
	# Удаляем из списков
	if player_units.has(unit):
		player_units.erase(unit)
	if enemy_units.has(unit):
		enemy_units.erase(unit)
	if all_units.has(unit):
		all_units.erase(unit)
	
	# Визуально скрываем
	if is_instance_valid(unit):
		unit.queue_free()

func _is_unit_alive(unit: Node) -> bool:
	"""Проверяет, жив ли юнит."""
	if not is_instance_valid(unit):
		return false
	var hp: int = _get_unit_stat(unit, "hp", 0)
	return hp > 0

# ============================================================
# ПРОВЕРКА КОНЦА БОЯ
# ============================================================
func _check_combat_end() -> bool:
	var player_alive: int = 0
	var enemy_alive: int = 0
	var i: int = 0
	while i < player_units.size():
		var u: Node = player_units[i]
		if is_instance_valid(u) and _is_unit_alive(u):
			player_alive += 1
		i += 1
	i = 0
	while i < enemy_units.size():
		var u: Node = enemy_units[i]
		if is_instance_valid(u) and _is_unit_alive(u):
			enemy_alive += 1
		i += 1
	if player_alive == 0 or enemy_alive == 0:
		var winner: String = "player"
		if enemy_alive != 0:
			winner = "enemy"
		_end_combat(winner)
		return true
	return false

func _end_combat(winner: String) -> void:
	"""Завершает бой."""
	current_phase = CombatPhase.ENDED
	
	var rewards: Dictionary = {}
	if winner == "player":
		rewards = _calculate_rewards()
		_log("🏆 Победа! Награды: %s" % str(rewards))
	else:
		_log("☠️ Поражение...")
	
	combat_ended.emit({"winner": winner, "rewards": rewards})

func _calculate_rewards() -> Dictionary:
	"""Рассчитывает награды за победу."""
	var rewards: Dictionary = {
		"xp": 0,
		"emeralds": 0,
		"essences": [],
		"artifacts": []
	}
	
	# XP за каждого убитого врага
	for unit in enemy_units:
		if not is_instance_valid(unit):
			continue
		var xp: int = _get_unit_stat(unit, "xp_reward", 5)
		rewards["xp"] += int(xp * xp_multiplier)
	
	# Изумруды
	rewards["emeralds"] = randi() % 20 + 10
	
	# Эссенции (шанс)
	if randf() < essence_drop_chance:
		var essence_count: int = randi() % 3 + 1
		rewards["essences"] = essence_count
	
	# Артефакты (редкий шанс)
	if randf() < artifact_drop_chance:
		rewards["artifacts"] = 1
	
	return rewards

# ============================================================
# ФРАКЦИОННЫЕ СИНЕРГИИ
# ============================================================
func _calculate_faction_counts() -> void:
	"""Подсчитывает количество юнитов каждой фракции."""
	faction_counts.clear()
	
	for unit in all_units:
		if not is_instance_valid(unit):
			continue
		var faction: String = _get_unit_faction(unit)
		if faction != "":
			faction_counts[faction] = faction_counts.get(faction, 0) + 1
	
	_log("🏰 Фракции: " + str(faction_counts))

func _check_faction_synergies() -> void:
	"""Проверяет и активирует синергии фракций."""
	active_synergies.clear()
	
	for faction in faction_counts.keys():
		var count: int = faction_counts[faction]
		var synergy: Dictionary = _get_faction_synergy(faction, count)
		if not synergy.is_empty():
			active_synergies.append(synergy)
			faction_synergy_activated.emit(faction, synergy.get("level", 1))
			_log("🔥 Синергия %s (уровень %d): %s" % [faction, synergy.get("level", 1), synergy.get("description", "")])

func _get_faction_synergy(faction: String, count: int) -> Dictionary:
	"""Возвращает синергию фракции по количеству."""
	# Здесь будут данные из аудита (TFT-стиль)
	var synergies: Dictionary = {
		"undead": {
			3: {"level": 1, "description": "+10% урона", "bonus": {"stat": "atk", "value": 0.1}},
			5: {"level": 2, "description": "+20% урона + воскрешение", "bonus": {"stat": "atk", "value": 0.2}}
		},
		"arthropod": {
			2: {"level": 1, "description": "+15% скорости атаки", "bonus": {"stat": "spd", "value": 0.15}},
			4: {"level": 2, "description": "+30% скорости + яд", "bonus": {"stat": "spd", "value": 0.3}}
		}
		# ... остальные фракции
	}
	
	if faction in synergies:
		for threshold in synergies[faction].keys():
			if count >= threshold:
				return synergies[faction][threshold]
	
	return {}

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# ============================================================
func _get_unit_stat(unit: Node, stat_name: String, default: Variant) -> Variant:
	"""Получает статистику юнита."""
	if unit.has_method("get_stat"):
		return unit.call("get_stat", stat_name, default)
	if stat_name in unit:
		return unit.get(stat_name)
	return default

func _set_unit_stat(unit: Node, stat_name: String, value: Variant) -> void:
	"""Устанавливает статистику юнита."""
	if unit.has_method("set_stat"):
		unit.call("set_stat", stat_name, value)
	elif stat_name in unit:
		unit.set(stat_name, value)

func _get_unit_name(unit: Node) -> String:
	"""Получает имя юнита."""
	if unit.has_method("get_name"):
		return unit.call("get_name")
	return unit.name

func _get_unit_faction(unit: Node) -> String:
	"""Получает фракцию юнита."""
	if unit.has_method("get_faction"):
		return unit.call("get_faction")
	return ""

func _is_tile_passable(pos: Vector2i) -> bool:
	"""Проверяет, проходим ли тайл."""
	if pos.x < 0 or pos.x >= arena_size.x or pos.y < 0 or pos.y >= arena_size.y:
		return false
	return arena_tiles[pos.x][pos.y]["passable"]

func _log(message: String) -> void:
	combat_log.append(message)
	combat_log_message.emit(message)
	var dev_log: Node = get_node_or_null("/root/DevLog")
	if is_instance_valid(dev_log) and dev_log.has_method("combat"):
		dev_log.call("combat", message)
	else:
		print("⚔️ " + message)

# ============================================================
# ПОЛУЧЕНИЕ ДАННЫХ (для UI)
# ============================================================
func get_combat_data() -> Dictionary:
	"""Возвращает все данные боя для UI."""
	return {
		"phase": current_phase,
		"turn": turn_count,
		"player_units": player_units.size(),
		"enemy_units": enemy_units.size(),
		"initiative_order": initiative_order,
		"faction_counts": faction_counts,
		"active_synergies": active_synergies,
		"combat_log": combat_log
	}

func get_arena_data() -> Array[Array]:
	"""Возвращает данные арены для отрисовки."""
	return arena_tiles
