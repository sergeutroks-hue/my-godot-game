extends Node

# ============================================================
# СИСТЕМА ПОРЯДКА ХОДОВ
# Плохая История Игроков v8.7
# Стиль Civilization 6: все игроки → все мобы → Прародитель → конец хода.
# Координирует вызовы всех систем в правильной последовательности.
# ============================================================

# ============================================================
# СИГНАЛЫ
# ============================================================
signal phase_started(phase: int, phase_name: String)
signal phase_ended(phase: int, phase_name: String)
signal turn_started(turn_number: int)
signal turn_ended(turn_number: int)
signal all_phases_complete(turn_number: int)

# ============================================================
# ФАЗЫ ХОДА
# ============================================================
enum Phase {
	NONE = 0,
	PLAYERS = 1,       # Ходы игроков
	MOBS = 2,          # Ходы мобов (экосистема)
	PRARODITEL = 3,    # Действия Прародителя
	END = 4            # Конец хода (статусы, сезоны, события)
}

const PHASE_NAMES: Dictionary = {
	Phase.NONE: "Ожидание",
	Phase.PLAYERS: "Игроки",
	Phase.MOBS: "Мобы",
	Phase.PRARODITEL: "Прародитель",
	Phase.END: "Конец хода"
}

# ============================================================
# НАСТРОЙКИ В ИНСПЕКТОРЕ
# ============================================================
@export_group("⚙️ Общие")
@export var auto_advance: bool = true  # Автоматически переходить к следующей фазе
@export var notify_phases: bool = true  # Уведомлять о смене фаз в чате

@export_group("🌦️ Сезоны")
@export var season_change_interval: int = 20  # ходов между сменой сезона

@export_group("🎲 Случайные события")
@export var event_check_interval: int = 5  # проверять события каждые N ходов
@export var event_chance: float = 0.2  # 20% шанс события

# ============================================================
# ВНУТРЕННИЕ ПЕРЕМЕННЫЕ
# ============================================================
var current_phase: Phase = Phase.NONE
var current_turn: int = 0
var is_processing: bool = false

# Ссылки на системы (заполняются при инициализации)
var _board: Node = null
var _ecosystem: Node = null
var _village: Node = null
var _unique_items: Node = null
var _boss: Node = null
var _economy: Node = null
var _faction: Node = null
var _season: Node = null
var _event_manager: Node = null
var _reputation_manager: Node = null
var _legacy_manager: Node = null

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	_resolve_systems()
	print("✅ TurnOrderSystem инициализирован")
	print("📊 Фазы: Игроки → Мобы → Прародитель → Конец хода")

func _resolve_systems() -> void:
	"""Находит все системы через автозагрузку."""
	var root: Node = get_tree().root
	
	# Board
	for child in root.get_children():
		if child.name == "Board":
			_board = child
			break
	if _board == null and root.has_node("Board"):
		_board = root.get_node("Board")
	
	# Остальные системы через автозагрузку (имена как в Project Settings)
	_ecosystem = root.get_node_or_null("EcosystemSystem")
	_village = root.get_node_or_null("VillageSystem")
	_unique_items = root.get_node_or_null("UniqueItemSystem")
	_boss = root.get_node_or_null("BossSystem")
	_economy = root.get_node_or_null("EconomySystem")
	_faction = root.get_node_or_null("FactionSystem")
	_season = root.get_node_or_null("SeasonSystem")
	_event_manager = root.get_node_or_null("EventSystem")
	_reputation_manager = root.get_node_or_null("ReputationSystem")
	_legacy_manager = root.get_node_or_null("LegacySystem")

# ============================================================
# ОСНОВНОЙ ЦИКЛ ХОДА
# ============================================================

func start_new_turn() -> void:
	"""Начинает новый ход."""
	if is_processing:
		push_warning("TurnOrderSystem: ход уже обрабатывается!")
		return
	
	is_processing = true
	current_turn += 1
	turn_started.emit(current_turn)
	
	if notify_phases:
		_log("🌅 === Ход %d начался ===" % current_turn)
	
	# Запускаем фазы по очереди
	await _run_phase(Phase.PLAYERS)
	await _run_phase(Phase.MOBS)
	await _run_phase(Phase.PRARODITEL)
	await _run_phase(Phase.END)
	
	is_processing = false
	turn_ended.emit(current_turn)
	all_phases_complete.emit(current_turn)
	
	if notify_phases:
		_log("🌙 === Ход %d завершён ===" % current_turn)

func _run_phase(phase: Phase) -> void:
	"""Запускает одну фазу хода."""
	current_phase = phase
	var phase_name: String = PHASE_NAMES.get(phase, "Неизвестно")
	
	phase_started.emit(phase, phase_name)
	if notify_phases:
		_log("▶️ Фаза: %s" % phase_name)
	
	match phase:
		Phase.PLAYERS:
			_process_players_phase()
		Phase.MOBS:
			await _process_mobs_phase()
		Phase.PRARODITEL:
			_process_praroditel_phase()
		Phase.END:
			await _process_end_phase()
	
	phase_ended.emit(phase, phase_name)

# ============================================================
# ФАЗА 1: ИГРОКИ
# ============================================================

func _process_players_phase() -> void:
	"""Фаза ходов игроков."""
	if _board == null:
		return
	
	# Здесь игроки делают свои действия
	# В реальной реализации — ждать ввода от каждого игрока
	# Пока просто уведомляем
	pass

# ============================================================
# ФАЗА 2: МОБЫ
# ============================================================

func _process_mobs_phase() -> void:
	"""Фаза ходов мобов (экосистема)."""
	# Экосистема
	if _ecosystem != null and _ecosystem.has_method("process_ecosystem_tick"):
		var mobs: Array = _get_all_mobs()
		_ecosystem.call("process_ecosystem_tick", mobs, current_turn)
	
	# Боссы
	if _boss != null and _boss.has_method("process_boss_turns"):
		_boss.call("process_boss_turns")
	
	# Фракционные синергии
	if _faction != null and _faction.has_method("process_cooldowns"):
		_faction.call("process_cooldowns")

# ============================================================
# ФАЗА 3: ПРОРАДИТЕЛЬ
# ============================================================

func _process_praroditel_phase() -> void:
	"""Фаза действий Прародителя."""
	# Вызываем Praroditel.on_round_started()
	var praroditel: Node = _board.get_node_or_null("/root/Praroditel") if _board != null else null
	if praroditel == null:
		praroditel = get_node_or_null("/root/Praroditel")
	
	if is_instance_valid(praroditel) and praroditel.has_method("on_round_started"):
		praroditel.call("on_round_started", current_turn)
		_log("👁️ Прародитель действует...")

# ============================================================
# ФАЗА 4: КОНЕЦ ХОDI
# ============================================================

func _process_end_phase() -> void:
	"""Фаза конца хода (статусы, сезоны, события)."""
	# Деревни
	if _village != null and _village.has_method("process_turn"):
		_village.call("process_turn")
	
	# Уникальные предметы
	if _unique_items != null and _unique_items.has_method("process_turn"):
		_unique_items.call("process_turn")
	
	# Экономика
	if _economy != null:
		_economy.call("process_traders")
		_economy.call("process_auctions")
		
		# Сброс рынка каждые 20 ходов
		if current_turn % 20 == 0 and _economy.has_method("reset_market"):
			_economy.call("reset_market")
	
	# Сезоны
	if _season != null and _season.has_method("process_turn"):
		_season.call("process_turn", current_turn)
	
	# События
	if _event_manager != null and _event_manager.has_method("process_turn"):
		_event_manager.call("process_turn", current_turn)
	
	# Репутация
	if _reputation_manager != null and _reputation_manager.has_method("process_turn"):
		_reputation_manager.call("process_turn", current_turn)
	
	# Наследие
	if _legacy_manager != null and _legacy_manager.has_method("process_turn"):
		_legacy_manager.call("process_turn", current_turn)
	
	# Случайные события
	if current_turn % event_check_interval == 0:
		if randf() < event_chance:
			_trigger_random_event()

# ============================================================
# СЛУЧАЙНЫЕ СОБЫТИЯ
# ============================================================

func _trigger_random_event() -> void:
	"""Запускает случайное событие."""
	# Здесь будет интеграция с EventSystem (Карты Судьбы)
	# Пока заглушка
	pass

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# ============================================================

func _get_all_mobs() -> Array:
	"""Получает всех активных мобов из Board."""
	if _board != null and _board.has_method("_get_all_active_mob_nodes"):
		return _board.call("_get_all_active_mob_nodes")
	return []

func get_current_phase() -> int:
	"""Возвращает текущую фазу."""
	return current_phase

func get_current_phase_name() -> String:
	"""Возвращает название текущей фазы."""
	return PHASE_NAMES.get(current_phase, "Неизвестно")

func get_current_turn() -> int:
	"""Возвращает текущий ход."""
	return current_turn

func is_processing_turn() -> bool:
	"""Проверяет, обрабатывается ли сейчас ход."""
	return is_processing

func _log(message: String) -> void:
	var dev_log: Node = get_node_or_null("/root/DevLog")
	if is_instance_valid(dev_log) and dev_log.has_method("system"):
		dev_log.call("system", message)
	else:
		print("🔄 " + message)
	var chat: Node = get_node_or_null("/root/GameChat")
	if is_instance_valid(chat) and chat.has_method("post_system"):
		chat.call("post_system", message)
