extends Node

# ============================================================
# СИСТЕМА НАСЛЕДИЯ (ЭХО ПРОШЛОГО)
# Плохая История Игроков v8.7
# Места смертей становятся опасными зонами.
# Умершие игроки оставляют наследство.
# Остатки прошлых партий появляются как мобы.
# ============================================================

# ============================================================
# СИГНАЛЫ
# ============================================================
signal echo_created(tile: Vector2i, biome: String, player_name: String)
signal echo_cleared(tile: Vector2i)
signal legacy_distributed(player_name: String, essences: Dictionary)
signal legacy_mob_spawned(mob_data: Resource, player_name: String)

# ============================================================
# НАСТРОЙКИ В ИНСПЕКТОРЕ
# ============================================================
@export_group("👻 Эхо прошлого")
@export var echo_duration: int = 50  # ходов существования эха
@export var echo_difficulty_bonus: int = 1  # +1 к сложности статуса
@export var echo_cleanup_reward: int = 10  # изумрудов за очистку эха

@export_group("💰 Наследство")
@export var legacy_loss_percent: float = 0.5  # 50% эссенций теряется
@export var legacy_share_percent: float = 0.25  # 25% другим игрокам
@export var legacy_fund_percent: float = 0.25  # 25% в фонд наследия

@export_group("🧟 Мобы из прошлых партий")
@export var legacy_mob_spawn_chance: float = 0.1  # 10% шанс появления
@export var legacy_mob_stat_reduction: float = 0.3  # -30% статов для баланса

# ============================================================
# ВНУТРЕННИЕ ПЕРЕМЕННЫЕ
# ============================================================
var active_echoes: Array[Dictionary] = []  # [{"tile": Vector2i, "biome": String, "player_name": String, "turns_remaining": int}]
var legacy_fund: Dictionary = {}  # {essence_type: count}
var legacy_mobs_spawned: Array[String] = []  # Имена игроков, чьи мобы уже заспавнены

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	print("✅ LegacySystem инициализирован")
	print("👻 Эхо существует %d ходов" % echo_duration)

# ============================================================
# ЭХО ПРОШЛОГО
# ============================================================

func create_echo(tile: Vector2i, biome: String, player_name: String) -> void:
	"""Создаёт эхо прошлого на месте смерти игрока."""
	var echo: Dictionary = {
		"tile": tile,
		"biome": biome,
		"player_name": player_name,
		"turns_remaining": echo_duration,
		"difficulty_bonus": echo_difficulty_bonus
	}
	
	active_echoes.append(echo)
	echo_created.emit(tile, biome, player_name)
	_log("👻 Эхо прошлого создано на (%d, %d) — место смерти %s" % [tile.x, tile.y, player_name])

func process_turn(turn: int) -> void:
	"""Обновляет эхо."""
	var expired: Array[int] = []
	
	for i in range(active_echoes.size()):
		active_echoes[i]["turns_remaining"] -= 1
		
		if active_echoes[i]["turns_remaining"] <= 0:
			expired.append(i)
	
	for i in range(expired.size() - 1, -1, -1):
		var idx: int = expired[i]
		var echo: Dictionary = active_echoes[idx]
		echo_cleared.emit(echo["tile"])
		active_echoes.remove_at(idx)

func get_echo_at_tile(tile: Vector2i) -> Dictionary:
	"""Возвращает эхо на тайле (если есть)."""
	for echo in active_echoes:
		if echo["tile"] == tile:
			return echo
	return {}

func is_tile_echoed(tile: Vector2i) -> bool:
	"""Проверяет, есть ли эхо на тайле."""
	return not get_echo_at_tile(tile).is_empty()

func clear_echo(tile: Vector2i) -> int:
	"""Очищает эхо. Возвращает награду."""
	var echo: Dictionary = get_echo_at_tile(tile)
	if echo.is_empty():
		return 0
	
	active_echoes.erase(echo)
	echo_cleared.emit(tile)
	_log("✨ Эхо очищено на (%d, %d). Награда: %d изумрудов" % [tile.x, tile.y, echo_cleanup_reward])
	return echo_cleanup_reward

func get_active_echoes() -> Array[Dictionary]:
	"""Возвращает все активные эхо."""
	return active_echoes.duplicate()

# ============================================================
# НАСЛЕДСТВО
# ============================================================

func distribute_legacy(player_name: String, essences: Dictionary, other_players: Array[String]) -> Dictionary:
	"""Распределяет наследство умершего игрока."""
	var total_essences: Dictionary = essences.duplicate()
	var lost: Dictionary = {}
	var shared: Dictionary = {}
	var fund: Dictionary = {}
	
	# Рассчитываем распределение
	for essence_type in total_essences.keys():
		var total: int = total_essences[essence_type]
		var lost_amount: int = int(total * legacy_loss_percent)
		var shared_amount: int = int(total * legacy_share_percent)
		var fund_amount: int = total - lost_amount - shared_amount
		
		lost[essence_type] = lost_amount
		fund[essence_type] = fund_amount
		
		# Делим между другими игроками
		if not other_players.is_empty():
			var per_player: int = shared_amount / other_players.size()
			for other_player in other_players:
				if not shared.has(other_player):
					shared[other_player] = {}
				shared[other_player][essence_type] = per_player
	
	# Добавляем в фонд наследия
	for essence_type in fund.keys():
		if not legacy_fund.has(essence_type):
			legacy_fund[essence_type] = 0
		legacy_fund[essence_type] += fund[essence_type]
	
	legacy_distributed.emit(player_name, shared)
	_log("💰 Наследство %s распределено: потеряно %d, в фонд %d" % [player_name, _sum_dict(lost), _sum_dict(fund)])
	
	return {"lost": lost, "shared": shared, "fund": fund}

func get_legacy_fund() -> Dictionary:
	"""Возвращает фонд наследия."""
	return legacy_fund.duplicate()

func use_legacy_fund(essence_type: int, amount: int) -> bool:
	"""Использует эссенции из фонда наследия."""
	if not legacy_fund.has(essence_type):
		return false
	if legacy_fund[essence_type] < amount:
		return false
	
	legacy_fund[essence_type] -= amount
	_log("🏛️ Использовано %d эссенций типа %d из фонда наследия" % [amount, essence_type])
	return true

# ============================================================
# МОБЫ ИЗ ПРОШЛЫХ ПАРТИЙ
# ============================================================

func try_spawn_legacy_mob(player_name: String, board: Node) -> bool:
	"""Пытается заспавнить моба из прошлой партии."""
	if player_name in legacy_mobs_spawned:
		return false  # Уже спавнили
	
	if randf() > legacy_mob_spawn_chance:
		return false  # Не повезло
	
	# Создаём ослабленную версию игрока как моба
	var mob_data: MobData = MobData.new()
	mob_data.mob_name = "Призрак %s" % player_name
	mob_data.faction = MobData.MobFaction.HOSTILE
	mob_data.max_hp = int(20 * (1.0 - legacy_mob_stat_reduction))
	mob_data.atk = int(5 * (1.0 - legacy_mob_stat_reduction))
	mob_data.defense = int(2 * (1.0 - legacy_mob_stat_reduction))
	mob_data.spd = int(3 * (1.0 - legacy_mob_stat_reduction))
	mob_data.xp_reward = 15
	mob_data.description = "Остатки прошлой партии %s" % player_name
	
	# Спавним на случайном тайле
	if board != null and board.has_method("_spawn_mob_at_tile"):
		var tile_keys: Array = board.get_all_tile_keys()
		if not tile_keys.is_empty():
			var random_key: Array = tile_keys[randi() % tile_keys.size()]
			var dimension: int = random_key[0]
			var grid_pos: Vector2i = random_key[1]
			board.call("_spawn_mob_at_tile", mob_data.mob_name, dimension, grid_pos)
	
	legacy_mobs_spawned.append(player_name)
	legacy_mob_spawned.emit(mob_data, player_name)
	_log("🧟 Моб из прошлой партии: Призрак %s заспавнен!" % player_name)
	
	return true

func reset_legacy_mobs() -> void:
	"""Сбрасывает список заспавненных мобов (новая партия)."""
	legacy_mobs_spawned.clear()
	_log("🔄 Список мобов из прошлых партий сброшен")

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# ============================================================

func _sum_dict(d: Dictionary) -> int:
	"""Суммирует значения словаря."""
	var total: int = 0
	for key in d.keys():
		total += int(d[key])
	return total

func _log(message: String) -> void:
	print("👻 " + message)
	
	var chat: Node = get_node_or_null("/root/GameChat")
	if is_instance_valid(chat) and chat.has_method("post_system"):
		chat.call("post_system", message)
