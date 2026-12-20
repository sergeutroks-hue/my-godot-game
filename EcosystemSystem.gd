extends Node

# ============================================================
# СИСТЕМА ЭКОСИСТЕМЫ МОБОВ
# Плохая История Игроков v8.7
# Интеллект мобов, поведенческие паттерны, взаимодействия фракций.
# Мобы принимают решения на основе окружения, фракций и целей.
# ============================================================

# ============================================================
# СИГНАЛЫ
# ============================================================
signal mob_decided_action(mob: Node, action: String, target: Node)
signal alliance_formed(faction_a: String, faction_b: String, duration: int)
signal alliance_broken(faction_a: String, faction_b: String)
signal mob_fled(mob: Node, from: Node)
signal mob_hunted(mob: Node, target: Node)
signal territory_claimed(mob: Node, tile: Vector2i)
signal ecosystem_tick(turn: int)

# ============================================================
# ПОВЕДЕНЧЕСКИЕ ПАТТЕРНЫ
# ============================================================
enum BehaviorPattern {
	AGGRESSIVE,      # Атакует всё что движется
	DEFENSIVE,       # Защищает территорию, атакует при вторжении
	AVOIDANT,        # Избегает конфликтов, убегает
	NEUTRAL,         # Атакует только если атакован
	OPPORTUNISTIC,   # Атакует слабых, убегает от сильных
	TERRITORIAL,     # Защищает конкретную зону
	PACK_HUNTER,     # Охотится в группе
	SCAVENGER        # Подбирает остатки после боёв
}

# ============================================================
# ОТНОШЕНИЯ МЕЖДУ ФРАКЦИЯМИ
# ============================================================
enum Relationship {
	ALLIED,          # Союзники
	FRIENDLY,        # Дружелюбные
	NEUTRAL,         # Нейтральные
	HOSTILE,         # Враждебные
	ENEMY,           # Заклятые враги
	PREDATOR_PREY    # Хищник-жертва
}

# ============================================================
# НАСТРОЙКИ В ИНСПЕКТОРЕ
# ============================================================
@export_group("🧠 Интеллект")
@export var decision_interval: int = 2  # ходов между решениями
@export var perception_range: int = 5   # радиус восприятия моба
@export var memory_duration: int = 10   # ходов "помнит" врага

@export_group("⚖️ Веса решений")
@export var hunger_weight: float = 1.5
@export var danger_weight: float = 2.0
@export var territory_weight: float = 1.2
@export var pack_weight: float = 1.3
@export var opportunism_weight: float = 1.1

@export_group("🤝 Союзы")
@export var max_alliance_duration: int = 4  # ходов
@export var believer_bandit_alliance_chance: float = 0.3
@export var same_faction_alliance_bonus: float = 0.5

@export_group("🏃 Движение")
@export var flee_distance: int = 4
@export var hunt_patience: int = 5  # ходов преследования
@export var wander_chance: float = 0.3

# ============================================================
# ТАБЛИЦА ОТНОШЕНИЙ ФРАКЦИЙ
# ============================================================
var faction_relationships: Dictionary = {}

# Активные союзы
var active_alliances: Array[Dictionary] = []

# Память мобов (кто кого видел)
var mob_memories: Dictionary = {}  # {mob_id: [{target, turns_ago, threat_level}]}

# Территории
var claimed_territories: Dictionary = {}  # {tile: mob}

# Счётчики решений
var _decision_counters: Dictionary = {}

func _log_eco(message: String) -> void:
	var dev_log: Node = get_node_or_null("/root/DevLog")
	if is_instance_valid(dev_log) and dev_log.has_method("ecosystem"):
		dev_log.call("ecosystem", message)
	else:
		_log_eco("🌿 " + message)

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	_init_faction_relationships()
	_log_eco("✅ EcosystemSystem инициализирован")
	_log_eco("📊 Загружено отношений между фракциями: %d" % faction_relationships.size())

func _init_faction_relationships() -> void:
	"""Инициализирует таблицу отношений между фракциями."""
	var factions: Array[String] = [
		"undead", "arthropod", "ender", "nether", "ancient",
		"peaceful", "bandit", "player"
	]
	
	# Заполняем матрицу отношений
	for faction_a in factions:
		faction_relationships[faction_a] = {}
		for faction_b in factions:
			faction_relationships[faction_a][faction_b] = _get_default_relationship(faction_a, faction_b)

func _get_default_relationship(faction_a: String, faction_b: String) -> int:
	"""Возвращает отношение по умолчанию между фракциями."""
	# Одинаковая фракция — союз
	if faction_a == faction_b:
		return Relationship.ALLIED
	
	# Особые случаи
	var special_cases: Dictionary = {
		"undead-peaceful": Relationship.PREDATOR_PREY,
		"peaceful-undead": Relationship.PREDATOR_PREY,
		"bandit-player": Relationship.HOSTILE,
		"player-bandit": Relationship.HOSTILE,
		"ender-ender": Relationship.ALLIED,
		"ancient-peaceful": Relationship.FRIENDLY,
		"peaceful-ancient": Relationship.FRIENDLY,
		"nether-ender": Relationship.ENEMY,
		"ender-nether": Relationship.ENEMY,
		"undead-ancient": Relationship.HOSTILE,
		"ancient-undead": Relationship.HOSTILE,
		"arthropod-peaceful": Relationship.HOSTILE,
		"peaceful-arthropod": Relationship.HOSTILE,
	}
	
	var key: String = "%s-%s" % [faction_a, faction_b]
	if key in special_cases:
		return special_cases[key]
	
	# По умолчанию — нейтральные
	return Relationship.NEUTRAL

# ============================================================
# ОСНОВНОЙ ЦИКЛ (вызывается каждый ход)
# ============================================================
func process_ecosystem_tick(mobs: Array[Node], turn: int) -> void:
	"""Обрабатывает тик экосистемы для всех мобов."""
	# Уменьшаем счётчики решений
	for mob in mobs:
		if not is_instance_valid(mob):
			continue
		var mob_id: String = _get_mob_id(mob)
		if not _decision_counters.has(mob_id):
			_decision_counters[mob_id] = 0
		_decision_counters[mob_id] += 1
	
	# Мобы, готовые принять решение
	var ready_mobs: Array[Node] = []
	for mob in mobs:
		if not is_instance_valid(mob):
			continue
		var mob_id: String = _get_mob_id(mob)
		if _decision_counters.get(mob_id, 0) >= decision_interval:
			ready_mobs.append(mob)
			_decision_counters[mob_id] = 0
	
	# Каждый моб принимает решение
	for mob in ready_mobs:
		_process_mob_decision(mob, mobs)
	
	# Обновляем союзы
	_update_alliances()
	
	# Обновляем память
	_update_memories()
	
	ecosystem_tick.emit(turn)

# ============================================================
# ПРИНЯТИЕ РЕШЕНИЙ МОБОМ
# ============================================================
func _process_mob_decision(mob: Node, all_mobs: Array[Node]) -> void:
	"""Моб анализирует окружение и принимает решение."""
	var behavior: int = _get_mob_behavior(mob)
	var faction: String = _get_mob_faction(mob)
	var mob_pos: Vector2i = _get_mob_position(mob)
	
	if mob_pos == Vector2i(-1, -1):
		return
	
	# Собираем информацию об окружении
	var nearby_mobs: Array[Dictionary] = _scan_surroundings(mob, all_mobs)
	var threats: Array[Dictionary] = []
	var prey: Array[Dictionary] = []
	var allies: Array[Dictionary] = []
	var neutrals: Array[Dictionary] = []
	
	for info in nearby_mobs:
		var relationship: int = _get_relationship(faction, info["faction"])
		info["relationship"] = relationship
		
		match relationship:
			Relationship.ENEMY, Relationship.HOSTILE:
				threats.append(info)
			Relationship.PREDATOR_PREY:
				# Определяем кто хищник
				if _is_predator_of(faction, info["faction"]):
					prey.append(info)
				else:
					threats.append(info)
			Relationship.ALLIED, Relationship.FRIENDLY:
				allies.append(info)
			_:
				neutrals.append(info)
	
	# Оцениваем варианты действий
	var action_scores: Dictionary = {
		"flee": 0.0,
		"attack": 0.0,
		"hunt": 0.0,
		"defend": 0.0,
		"wander": wander_chance * 10.0,
		"rest": 0.0,
		"form_alliance": 0.0
	}
	
	# Оценка: бегство
	if not threats.is_empty():
		var strongest_threat: Dictionary = _get_strongest(threats)
		var danger_level: float = strongest_threat["power"] / max(1.0, _get_mob_power(mob))
		action_scores["flee"] = danger_level * danger_weight * 10.0
	
	# Оценка: атака
	if not threats.is_empty() and behavior == BehaviorPattern.AGGRESSIVE:
		var weakest_threat: Dictionary = _get_weakest(threats)
		action_scores["attack"] = (1.0 / max(1.0, weakest_threat["power"])) * 10.0
	
	# Оценка: охота
	if not prey.is_empty():
		var nearest_prey: Dictionary = _get_nearest(prey, mob_pos)
		var hunger_factor: float = _get_mob_hunger(mob)
		action_scores["hunt"] = hunger_factor * hunger_weight * 10.0 * (1.0 / max(1.0, nearest_prey["distance"]))
	
	# Оценка: защита территории
	if behavior == BehaviorPattern.TERRITORIAL or behavior == BehaviorPattern.DEFENSIVE:
		var home_tile: Vector2i = _get_mob_home(mob)
		if home_tile != Vector2i(-1, -1):
			var dist_to_home: int = _manhattan_distance(mob_pos, home_tile)
			if dist_to_home <= perception_range:
				action_scores["defend"] = territory_weight * 10.0
	
	# Оценка: союз
	if behavior == BehaviorPattern.PACK_HUNTER and not allies.is_empty():
		var pack_size: int = allies.size()
		if pack_size >= 2:
			action_scores["form_alliance"] = pack_weight * float(pack_size) * 5.0
	
	# Выбираем лучшее действие
	var best_action: String = "wander"
	var best_score: float = 0.0
	
	for action in action_scores.keys():
		var score: float = action_scores[action]
		if score > best_score:
			best_score = score
			best_action = action
	
	# Выполняем действие
	var target: Node = null
	match best_action:
		"flee":
			if not threats.is_empty():
				target = _get_strongest(threats)["node"]
		"attack":
			if not threats.is_empty():
				target = _get_weakest(threats)["node"]
		"hunt":
			if not prey.is_empty():
				target = _get_nearest(prey, mob_pos)["node"]
		"defend":
			target = mob  # защита себя/территории
		"form_alliance":
			if not allies.is_empty():
				target = allies[0]["node"]
	
	_execute_action(mob, best_action, target)
	mob_decided_action.emit(mob, best_action, target)

# ============================================================
# ВЫПОЛНЕНИЕ ДЕЙСТВИЙ
# ============================================================
func _execute_action(mob: Node, action: String, target: Node) -> void:
	"""Выполняет выбранное действие."""
	match action:
		"flee":
			_flee_from(mob, target)
		"attack":
			_attack_target(mob, target)
		"hunt":
			_hunt_target(mob, target)
		"defend":
			_defend_territory(mob)
		"wander":
			_wander(mob)
		"rest":
			_rest(mob)
		"form_alliance":
			_form_alliance(mob, target)

func _flee_from(mob: Node, threat: Node) -> void:
	"""Моб убегает от угрозы."""
	var mob_pos: Vector2i = _get_mob_position(mob)
	var threat_pos: Vector2i = _get_mob_position(threat)
	
	if threat_pos == Vector2i(-1, -1):
		return
	
	# Направление от угрозы
	var dx: int = sign(mob_pos.x - threat_pos.x)
	var dy: int = sign(mob_pos.y - threat_pos.y)
	
	# Пытаемся убежать на flee_distance тайлов
	var new_pos: Vector2i = Vector2i(
		mob_pos.x + dx * flee_distance,
		mob_pos.y + dy * flee_distance
	)
	
	# Проверяем проходимость (если есть Board)
	if _is_tile_passable(new_pos):
		_move_mob_to(mob, new_pos)
		mob_fled.emit(mob, threat)

func _attack_target(mob: Node, target: Node) -> void:
	"""Моб атакует цель."""
	if target == null or not is_instance_valid(target):
		return
	
	# Если есть CombatSystem — инициируем бой
	if has_node("/root/CombatSystem") or has_node("/root/CombatManager"):
		var combat: Node = null
		if has_node("/root/CombatSystem"):
			combat = get_node("/root/CombatSystem")
		elif has_node("/root/CombatManager"):
			combat = get_node("/root/CombatManager")
		
		if combat != null and combat.has_method("start_combat"):
			combat.call("start_combat", [mob], [target])
			return
	
	# Иначе — простая атака
	if mob.has_method("attack"):
		mob.call("attack", target)

func _hunt_target(mob: Node, prey: Node) -> void:
	"""Моб охотится на жертву."""
	if prey == null or not is_instance_valid(prey):
		return
	
	var mob_pos: Vector2i = _get_mob_position(mob)
	var prey_pos: Vector2i = _get_mob_position(prey)
	
	if prey_pos == Vector2i(-1, -1):
		return
	
	# Двигаемся к жертве
	var dx: int = sign(prey_pos.x - mob_pos.x)
	var dy: int = sign(prey_pos.y - mob_pos.y)
	var new_pos: Vector2i = Vector2i(mob_pos.x + dx, mob_pos.y + dy)
	
	if _is_tile_passable(new_pos):
		_move_mob_to(mob, new_pos)
		
		# Если рядом — атакуем
		if _manhattan_distance(new_pos, prey_pos) <= 1:
			_attack_target(mob, prey)
			mob_hunted.emit(mob, prey)

func _defend_territory(mob: Node) -> void:
	"""Моб защищает территорию."""
	var home: Vector2i = _get_mob_home(mob)
	if home == Vector2i(-1, -1):
		return
	
	var mob_pos: Vector2i = _get_mob_position(mob)
	
	# Если далеко от дома — возвращаемся
	if _manhattan_distance(mob_pos, home) > 2:
		var dx: int = sign(home.x - mob_pos.x)
		var dy: int = sign(home.y - mob_pos.y)
		var new_pos: Vector2i = Vector2i(mob_pos.x + dx, mob_pos.y + dy)
		if _is_tile_passable(new_pos):
			_move_mob_to(mob, new_pos)

func _wander(mob: Node) -> void:
	"""Моб бродит случайным образом."""
	if randf() > wander_chance:
		return
	
	var mob_pos: Vector2i = _get_mob_position(mob)
	var directions: Array[Vector2i] = [
		Vector2i(1, 0), Vector2i(-1, 0),
		Vector2i(0, 1), Vector2i(0, -1)
	]
	
	# Перемешиваем направления
	directions.shuffle()
	
	for dir in directions:
		var new_pos: Vector2i = mob_pos + dir
		if _is_tile_passable(new_pos):
			_move_mob_to(mob, new_pos)
			break

func _rest(mob: Node) -> void:
	"""Моб отдыхает (пропускает ход)."""
	# Ничего не делаем — моб пропускает ход
	pass

func _form_alliance(mob: Node, ally: Node) -> void:
	"""Моб формирует союз."""
	if ally == null or not is_instance_valid(ally):
		return
	
	var faction_a: String = _get_mob_faction(mob)
	var faction_b: String = _get_mob_faction(ally)
	
	if faction_a == "" or faction_b == "":
		return
	
	# Проверяем, нет ли уже такого союза
	for alliance in active_alliances:
		if (alliance["faction_a"] == faction_a and alliance["faction_b"] == faction_b) or \
		   (alliance["faction_a"] == faction_b and alliance["faction_b"] == faction_a):
			alliance["duration"] = max_alliance_duration  # Обновляем длительность
			return
	
	# Создаём новый союз
	var alliance: Dictionary = {
		"faction_a": faction_a,
		"faction_b": faction_b,
		"duration": max_alliance_duration,
		"formed_turn": _get_current_turn()
	}
	
	active_alliances.append(alliance)
	alliance_formed.emit(faction_a, faction_b, max_alliance_duration)

# ============================================================
# ОТНОШЕНИЯ И СОЮЗЫ
# ============================================================
func _get_relationship(faction_a: String, faction_b: String) -> int:
	"""Возвращает отношение между фракциями с учётом союзов."""
	# Проверяем активные союзы
	for alliance in active_alliances:
		if (alliance["faction_a"] == faction_a and alliance["faction_b"] == faction_b) or \
		   (alliance["faction_a"] == faction_b and alliance["faction_b"] == faction_a):
			return Relationship.ALLIED
	
	# Базовое отношение
	if faction_a in faction_relationships and faction_b in faction_relationships[faction_a]:
		return faction_relationships[faction_a][faction_b]
	
	return Relationship.NEUTRAL

func _is_predator_of(predator: String, prey: String) -> bool:
	"""Проверяет, является ли predator хищником для prey."""
	var predator_prey_pairs: Dictionary = {
		"undead": ["peaceful"],
		"arthropod": ["peaceful"],
		"nether": ["peaceful", "arthropod"],
		"ancient": ["undead"]
	}
	
	if predator in predator_prey_pairs:
		return prey in predator_prey_pairs[predator]
	
	return false

func _update_alliances() -> void:
	"""Обновляет длительность союзов."""
	var expired: Array[int] = []
	
	for i in range(active_alliances.size()):
		active_alliances[i]["duration"] -= 1
		if active_alliances[i]["duration"] <= 0:
			expired.append(i)
	
	# Удаляем истёкшие союзы (с конца, чтобы не сбить индексы)
	for i in range(expired.size() - 1, -1, -1):
		var idx: int = expired[i]
		var alliance: Dictionary = active_alliances[idx]
		alliance_broken.emit(alliance["faction_a"], alliance["faction_b"])
		active_alliances.remove_at(idx)

# ============================================================
# ПАМЯТЬ МОБОВ
# ============================================================
func _update_memories() -> void:
	"""Обновляет память мобов (забывает старое)."""
	var to_remove: Array[String] = []
	
	for mob_id in mob_memories.keys():
		var memories: Array[Dictionary] = mob_memories[mob_id]
		var fresh_memories: Array[Dictionary] = []
		
		for memory in memories:
			memory["turns_ago"] += 1
			if memory["turns_ago"] <= memory_duration:
				fresh_memories.append(memory)
		
		if fresh_memories.is_empty():
			to_remove.append(mob_id)
		else:
			mob_memories[mob_id] = fresh_memories
	
	for mob_id in to_remove:
		mob_memories.erase(mob_id)

func record_memory(mob: Node, target: Node, threat_level: int) -> void:
	"""Запоминает встречу с другим мобом."""
	var mob_id: String = _get_mob_id(mob)
	var target_id: String = _get_mob_id(target)
	
	if not mob_memories.has(mob_id):
		mob_memories[mob_id] = []
	
	# Проверяем, есть ли уже такая запись
	for memory in mob_memories[mob_id]:
		if memory["target_id"] == target_id:
			memory["turns_ago"] = 0
			memory["threat_level"] = max(memory["threat_level"], threat_level)
			return
	
	# Добавляем новую запись
	mob_memories[mob_id].append({
		"target_id": target_id,
		"target": target,
		"turns_ago": 0,
		"threat_level": threat_level
	})

# ============================================================
# ТЕРРИТОРИИ
# ============================================================
func claim_territory(mob: Node, tile: Vector2i) -> void:
	"""Моб захватывает территорию."""
	claimed_territories[tile] = mob
	territory_claimed.emit(mob, tile)

func is_territory_claimed(tile: Vector2i) -> bool:
	"""Проверяет, захвачена ли территория."""
	return tile in claimed_territories

func get_territory_owner(tile: Vector2i) -> Node:
	"""Возвращает владельца территории."""
	return claimed_territories.get(tile, null)

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# ============================================================
func _scan_surroundings(mob: Node, all_mobs: Array[Node]) -> Array[Dictionary]:
	"""Сканирует окружение моба."""
	var mob_pos: Vector2i = _get_mob_position(mob)
	var result: Array[Dictionary] = []
	
	if mob_pos == Vector2i(-1, -1):
		return result
	
	for other in all_mobs:
		if other == mob or not is_instance_valid(other):
			continue
		
		var other_pos: Vector2i = _get_mob_position(other)
		if other_pos == Vector2i(-1, -1):
			continue
		
		var distance: int = _manhattan_distance(mob_pos, other_pos)
		if distance <= perception_range:
			result.append({
				"node": other,
				"faction": _get_mob_faction(other),
				"power": _get_mob_power(other),
				"distance": distance,
				"position": other_pos
			})
	
	return result

func _get_strongest(mobs: Array[Dictionary]) -> Dictionary:
	"""Возвращает самого сильного моба из списка."""
	if mobs.is_empty():
		return {}
	
	var strongest: Dictionary = mobs[0]
	for info in mobs:
		if info["power"] > strongest["power"]:
			strongest = info
	return strongest

func _get_weakest(mobs: Array[Dictionary]) -> Dictionary:
	"""Возвращает самого слабого моба из списка."""
	if mobs.is_empty():
		return {}
	
	var weakest: Dictionary = mobs[0]
	for info in mobs:
		if info["power"] < weakest["power"]:
			weakest = info
	return weakest

func _get_nearest(mobs: Array[Dictionary], from_pos: Vector2i) -> Dictionary:
	"""Возвращает ближайшего моба."""
	if mobs.is_empty():
		return {}
	
	var nearest: Dictionary = mobs[0]
	for info in mobs:
		if info["distance"] < nearest["distance"]:
			nearest = info
	return nearest

func _get_mob_behavior(mob: Node) -> int:
	"""Возвращает поведенческий паттерн моба."""
	if mob.has_method("get_behavior"):
		return mob.call("get_behavior")
	if "behavior" in mob:
		return mob.get("behavior")
	return BehaviorPattern.NEUTRAL

func _get_mob_faction(mob: Node) -> String:
	"""Возвращает фракцию моба."""
	if mob.has_method("get_faction"):
		return mob.call("get_faction")
	if "faction" in mob:
		return mob.get("faction")
	return ""

func _get_mob_position(mob: Node) -> Vector2i:
	"""Возвращает позицию моба."""
	if mob.has_method("get_position_tile"):
		return mob.call("get_position_tile")
	if mob.has_meta("tile_pos"):
		return mob.get_meta("tile_pos")
	return Vector2i(-1, -1)

func _get_mob_power(mob: Node) -> float:
	"""Возвращает силу моба (для сравнения)."""
	if mob.has_method("get_power"):
		return float(mob.call("get_power"))
	var atk: int = 1
	var hp: int = 10
	if "atk" in mob:
		var v: Variant = mob.get("atk")
		if v != null:
			atk = int(v)
	if "hp" in mob:
		var v: Variant = mob.get("hp")
		if v != null:
			hp = int(v)
	return float(atk + hp)

func _get_mob_hunger(mob: Node) -> float:
	"""Возвращает уровень голода (0-1)."""
	if mob.has_method("get_hunger"):
		return mob.call("get_hunger")
	return 0.5  # По умолчанию средний голод

func _get_mob_home(mob: Node) -> Vector2i:
	"""Возвращает домашний тайл моба."""
	if mob.has_method("get_home"):
		return mob.call("get_home")
	if mob.has_meta("home_tile"):
		return mob.get_meta("home_tile")
	return Vector2i(-1, -1)

func _get_mob_id(mob: Node) -> String:
	"""Возвращает уникальный ID моба."""
	if mob.has_method("get_unique_id"):
		return mob.call("get_unique_id")
	return str(mob.get_instance_id())

func _get_current_turn() -> int:
	"""Возвращает текущий ход игры."""
	if has_node("/root/Board"):
		var board: Node = get_node("/root/Board")
		if board.has_method("get_turn"):
			return board.call("get_turn")
		if "turn" in board:
			return board.get("turn")
	return 0

func _move_mob_to(mob: Node, new_pos: Vector2i) -> void:
	"""Перемещает моба на новый тайл."""
	if mob.has_method("move_to"):
		mob.call("move_to", new_pos)
	elif mob.has_method("set_position"):
		mob.call("set_position", new_pos)
	else:
		mob.set_meta("tile_pos", new_pos)

func _manhattan_distance(a: Vector2i, b: Vector2i) -> int:
	"""Вычисляет манхэттенское расстояние."""
	return abs(a.x - b.x) + abs(a.y - b.y)

func _is_tile_passable(pos: Vector2i) -> bool:
	"""Проверяет проходимость тайла."""
	if has_node("/root/Board"):
		var board: Node = get_node("/root/Board")
		if board.has_method("is_tile_passable"):
			return board.call("is_tile_passable", pos)
	return true  # По умолчанию всё проходимо

func _set_mob_behavior(mob: Node, behavior: int) -> void:
	"""Устанавливает поведенческий паттерн моба."""
	if mob.has_method("set_behavior"):
		mob.call("set_behavior", behavior)
	else:
		mob.set("behavior", behavior)

# ============================================================
# ПУБЛИЧНЫЕ МЕТОДЫ (для других систем)
# ============================================================
func are_factions_allied(faction_a: String, faction_b: String) -> bool:
	"""Проверяет, в союзе ли фракции."""
	return _get_relationship(faction_a, faction_b) == Relationship.ALLIED

func get_relationship(faction_a: String, faction_b: String) -> int:
	"""Публичный метод получения отношения."""
	return _get_relationship(faction_a, faction_b)

func set_relationship(faction_a: String, faction_b: String, relationship: int) -> void:
	"""Устанавливает отношение между фракциями."""
	if faction_a in faction_relationships:
		faction_relationships[faction_a][faction_b] = relationship

func get_active_alliances() -> Array[Dictionary]:
	"""Возвращает все активные союзы."""
	return active_alliances.duplicate()

func get_mob_memory(mob: Node) -> Array[Dictionary]:
	"""Возвращает память моба."""
	var mob_id: String = _get_mob_id(mob)
	return mob_memories.get(mob_id, []).duplicate()
