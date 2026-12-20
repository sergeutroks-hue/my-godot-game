extends Node

# ============================================================
# СИСТЕМА РЕПУТАЦИИ (ГЕРОЙ/ЗЛОДЕЙ)
# Плохая История Игроков v8.7
# Счётчик репутации от -100 до +100.
# Не накапливается вечно — стремится к 0 каждые 20 ходов.
# ============================================================

# ============================================================
# СИГНАЛЫ
# ============================================================
signal reputation_changed(player: String, old_score: int, new_score: int, new_status: int)
signal status_changed(player: String, old_status: int, new_status: int)
signal reputation_threshold_reached(player: String, threshold: int)

# ============================================================
# СТАТУСЫ РЕПУТАЦИИ
# ============================================================
enum ReputationStatus {
	VILLAIN = 0,    # Злодей (-100 до -50)
	NEUTRAL = 1,    # Нейтрал (-49 до +49)
	HERO = 2        # Герой (+50 до +100)
}

const STATUS_NAMES: Dictionary = {
	ReputationStatus.VILLAIN: "Злодей",
	ReputationStatus.NEUTRAL: "Нейтрал",
	ReputationStatus.HERO: "Герой"
}

const STATUS_COLORS: Dictionary = {
	ReputationStatus.VILLAIN: Color(0.9, 0.3, 0.3),
	ReputationStatus.NEUTRAL: Color(0.7, 0.7, 0.7),
	ReputationStatus.HERO: Color(0.3, 0.9, 0.3)
}

# ============================================================
# НАСТРОЙКИ В ИНСПЕКТОРЕ
# ============================================================
@export_group("⚖️ Пороги")
@export var hero_threshold: int = 50
@export var villain_threshold: int = -50
@export var min_reputation: int = -100
@export var max_reputation: int = 100

@export_group("📉 Затухание")
@export var decay_interval: int = 20  # ходов между затуханием
@export var decay_amount: int = 5  # на сколько стремится к 0
@export var decay_towards_zero: bool = true  # затухание к нулю

@export_group("🎯 Действия")
@export var help_npc_reputation: int = 10
@export var share_resources_reputation: int = 5
@export var betray_ally_reputation: int = -10
@export var steal_reputation: int = -10
@export var attack_peaceful_reputation: int = -5
@export var destroy_district_reputation: int = -10

# ============================================================
# ВНУТРЕННИЕ ПЕРЕМЕННЫЕ
# ============================================================
var player_reputations: Dictionary = {}  # {player_name: score}
var _turn_count: int = 0

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	print("✅ ReputationSystem инициализирован")
	print("⚖️ Пороги: Герой +%d, Злодей %d" % [hero_threshold, villain_threshold])

# ============================================================
# УПРАВЛЕНИЕ РЕПУТАЦИЕЙ
# ============================================================

func initialize_player(player_name: String, initial_score: int = 0) -> void:
	"""Инициализирует репутацию игрока."""
	player_reputations[player_name] = clamp(initial_score, min_reputation, max_reputation)
	_log("👤 Игрок %s инициализирован с репутацией %d" % [player_name, initial_score])

func add_reputation(player_name: String, amount: int) -> void:
	"""Добавляет репутацию игроку."""
	if not player_name in player_reputations:
		initialize_player(player_name)
	
	var old_score: int = player_reputations[player_name]
	var old_status: int = _get_status_from_score(old_score)
	
	var new_score: int = clamp(old_score + amount, min_reputation, max_reputation)
	player_reputations[player_name] = new_score
	
	var new_status: int = _get_status_from_score(new_score)
	
	reputation_changed.emit(player_name, old_score, new_score, new_status)
	
	if new_status != old_status:
		status_changed.emit(player_name, old_status, new_status)
		_log("🎭 %s теперь %s!" % [player_name, STATUS_NAMES[new_status]])
	
	# Проверяем пороги
	_check_thresholds(player_name, new_score)
	
	_log("⚖️ %s: %d → %d (%s)" % [player_name, old_score, new_score, STATUS_NAMES[new_status]])

func get_reputation(player_name: String) -> int:
	"""Возвращает репутацию игрока."""
	return player_reputations.get(player_name, 0)

func get_status(player_name: String) -> int:
	"""Возвращает статус игрока."""
	var score: int = get_reputation(player_name)
	return _get_status_from_score(score)

func get_status_name(player_name: String) -> String:
	"""Возвращает название статуса."""
	var status: int = get_status(player_name)
	return STATUS_NAMES.get(status, "???")

func get_status_color(player_name: String) -> Color:
	"""Возвращает цвет статуса."""
	var status: int = get_status(player_name)
	return STATUS_COLORS.get(status, Color.WHITE)

# ============================================================
# ЗАТУХАНИЕ
# ============================================================

func process_turn(turn: int) -> void:
	"""Вызывается каждый ход."""
	_turn_count = turn
	
	if decay_towards_zero and _turn_count % decay_interval == 0:
		_apply_decay()

func _apply_decay() -> void:
	"""Применяет затухание репутации к нулю."""
	for player_name in player_reputations.keys():
		var score: int = player_reputations[player_name]
		var old_status: int = _get_status_from_score(score)
		
		var new_score: int = score
		if score > 0:
			new_score = max(0, score - decay_amount)
		elif score < 0:
			new_score = min(0, score + decay_amount)
		
		if new_score != score:
			player_reputations[player_name] = new_score
			var new_status: int = _get_status_from_score(new_score)
			
			reputation_changed.emit(player_name, score, new_score, new_status)
			
			if new_status != old_status:
				status_changed.emit(player_name, old_status, new_status)
				_log("📉 %s: статус изменился на %s" % [player_name, STATUS_NAMES[new_status]])

# ============================================================
# ДЕЙСТВИЯ
# ============================================================

func help_npc(player_name: String) -> void:
	"""Помощь NPC."""
	add_reputation(player_name, help_npc_reputation)

func share_resources(player_name: String) -> void:
	"""Поделиться ресурсами."""
	add_reputation(player_name, share_resources_reputation)

func betray_ally(player_name: String) -> void:
	"""Предать союзника."""
	add_reputation(player_name, betray_ally_reputation)

func steal(player_name: String) -> void:
	"""Украсть."""
	add_reputation(player_name, steal_reputation)

func attack_peaceful(player_name: String) -> void:
	"""Атаковать мирного моба."""
	add_reputation(player_name, attack_peaceful_reputation)

func destroy_district(player_name: String) -> void:
	"""Разрушить район."""
	add_reputation(player_name, destroy_district_reputation)

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# ============================================================

func _get_status_from_score(score: int) -> int:
	"""Определяет статус по очкам."""
	if score >= hero_threshold:
		return ReputationStatus.HERO
	elif score <= villain_threshold:
		return ReputationStatus.VILLAIN
	else:
		return ReputationStatus.NEUTRAL

func _check_thresholds(player_name: String, score: int) -> void:
	"""Проверяет достижение порогов."""
	if score == hero_threshold or score == villain_threshold:
		reputation_threshold_reached.emit(player_name, score)

func get_all_reputations() -> Dictionary:
	"""Возвращает все репутации."""
	return player_reputations.duplicate()

func reset_player(player_name: String) -> void:
	"""Сбрасывает репутацию игрока."""
	if player_name in player_reputations:
		player_reputations[player_name] = 0
		_log("🔄 Репутация %s сброшена" % player_name)

func _log(message: String) -> void:
	print("⚖️ " + message)
	
	var chat: Node = get_node_or_null("/root/GameChat")
	if is_instance_valid(chat) and chat.has_method("post_system"):
		chat.call("post_system", message)
