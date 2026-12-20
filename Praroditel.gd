extends Node
@warning_ignore("unused_signal")
@warning_ignore("unused_private_class_variable")
# ============================================================
# ПРАРОДИТЕЛЬ — ЕДИНОЕ ЯДРО ИГРЫ
# Плохая История Игроков v8.7 "Эпоха Веры"
# Контролирует весь мир как D&D мастер
# Работает АВТОНОМНО через систему правил (полу-разум)
# ============================================================

# ============================================================
# СИГНАЛЫ
# ============================================================
signal world_changed(change_type: String, data: Dictionary)
@warning_ignore("unused_signal")
signal player_action(action: String, pawn: Node)
signal round_ended(round_number: int)
signal master_intervention(type: String, description: String)
signal state_changed(new_state: String)
signal faith_income_collected(amount: int)
signal mob_blessed(mob: MobData, backstory: String)
signal player_quest_given(player: PlayerPawn, quest: Dictionary)
signal player_punished(player: PlayerPawn, reason: String)

# ============================================================
# FSM — СОСТОЯНИЯ ПРАРОДИТЕЛЯ
# ============================================================
enum State {
	IDLE,           # Ждёт хода
	OBSERVING,      # Анализирует мир
	DECIDING,       # Принимает решение
	INTERVENING,    # Применяет вмешательство
	PAUSED,         # Пауза
	GAME_OVER       # Конец партии
}

var current_state: State = State.IDLE

# ============================================================
# ЭКОНОМИКА ВЛИЯНИЯ (v8.7 — безграничный запас)
# ============================================================
var influence_points: float = 10.0
# max_influence УБРАН — теперь запас безграничный
const INFLUENCE_REGEN_RATE: float = 3.0  # Базовый доход за ход (было 0.5)

# ============================================================
# МАСТЕРСТВО И НАГРАДЫ
# ============================================================
var mastery_points: int = 0
var successful_interventions: int = 0
var failed_interventions: int = 0

# ============================================================
# БАЛАНС СУДЬБЫ
# ============================================================
var fate_balance: float = 0.0
const FATE_BALANCE_THRESHOLD: float = 30.0

# ============================================================
# ПОДСИСТЕМЫ (11 штук — полу-разум)
# ============================================================
var storyteller: RefCounted = null
var narrator: RefCounted = null
var balance: RefCounted = null
var memory: RefCounted = null
var rules_validator: RefCounted = null
var arena_designer: RefCounted = null
var event_generator: RefCounted = null
var workshop: RefCounted = null
var sandbox: RefCounted = null
var health_check: RefCounted = null
var error_logger: RefCounted = null

# ============================================================
# НОВЫЕ СИСТЕМЫ v8.7
# ============================================================
var faith_system: FaithSystem = null
var status_system: StatusSystem = null
var save_throw_system: SaveThrowSystem = null

# ============================================================
# СВЯЗЬ С КИРПИЧИКАМИ
# ============================================================
var _board: Node = null
var _bestiary_db: Node = null
var _complete_game_data: Node = null

# ============================================================
# ПАМЯТЬ
# ============================================================
var _memory_data: Dictionary = {}
@warning_ignore("unused_private_class_variable")
var _decision_timer: float = 0.0
const DECISION_COOLDOWN: float = 15.0

# ============================================================
# СТОИМОСТЬ ДЕЙСТВИЙ (v8.7)
# ============================================================
const ACTION_COSTS: Dictionary = {
	"spawn_mob": 5.0,
	"spawn_elite_mob": 15.0,
	"bless_mob": 10.0,
	"make_believer": 20.0,
	"make_prophet": 35.0,
	"elevate_to_boss": 50.0,
	"command_mob": 3.0,
	"command_believer_boss": 10.0,
	"intervene_battle": 8.0,
	"create_anomaly": 25.0,
	"punish_player": 0.0,  # Бесплатно, но требует проверки Архитектора
	"bless_player": 15.0,
	"give_quest": 2.0,      # Минимальная стоимость задания
	"spawn_quest": 4.0,
	"spawn_scene": 8.0,
	"trigger_event": 6.0
}

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	print("🏛️ Прародитель пробуждается...")
	_init_subsystems()
	_init_v87_systems()
	_connect_to_autoloads()
	_load_memory()
	_run_initial_health_check()
	
	print("✅ Прародитель готов к работе (автономный режим)")
	print("📊 Состояние: %s" % State.keys()[current_state])
	print("💰 Очки влияния: %.1f (без лимита)" % influence_points)
	print("🏆 Очки мастерства: %d" % mastery_points)

func _init_subsystems() -> void:
	# Загружаем все 11 подсистем — это и есть "полу-разум"
	storyteller = _safe_load("res://scripts/praroditel/Storyteller.gd")
	narrator = _safe_load("res://scripts/praroditel/Narrator.gd")
	balance = _safe_load("res://scripts/praroditel/Balance.gd")
	memory = _safe_load("res://scripts/praroditel/Memory.gd")
	rules_validator = _safe_load("res://scripts/architect/RulesValidator.gd")
	arena_designer = _safe_load("res://scripts/architect/ArenaDesigner.gd")
	event_generator = _safe_load("res://scripts/architect/EventGenerator.gd")
	workshop = _safe_load("res://scripts/workshop/Workshop.gd")
	sandbox = _safe_load("res://scripts/workshop/Sandbox.gd")
	health_check = _safe_load("res://scripts/inspector/HealthCheck.gd")
	error_logger = _safe_load("res://scripts/inspector/ErrorLogger.gd")
	
	print("📦 Подсистемы инициализированы: 11/11")

func _init_v87_systems() -> void:
	# Инициализация новых систем v8.7
	faith_system = FaithSystem.new()
	add_child(faith_system)
	faith_system.name = "FaithSystem"
	
	status_system = StatusSystem.new()
	add_child(status_system)
	status_system.name = "StatusSystem"
	
	save_throw_system = SaveThrowSystem.new()
	add_child(save_throw_system)
	save_throw_system.name = "SaveThrowSystem"
	
	print("📦 Системы v8.7 инициализированы: Faith, Status, SaveThrow")

func _safe_load(path: String) -> RefCounted:
	if ResourceLoader.exists(path):
		var script: GDScript = load(path)
		if script:
			return script.new()
	return null

func _connect_to_autoloads() -> void:
	var board_ref = get_node_or_null("/root/Board")
	if is_instance_valid(board_ref):
		_board = board_ref
	
	var bestiary_ref = get_node_or_null("/root/BestiaryDB")
	if is_instance_valid(bestiary_ref):
		_bestiary_db = bestiary_ref
	
	var cgd_ref = get_node_or_null("/root/CompleteGameData")
	if is_instance_valid(cgd_ref):
		_complete_game_data = cgd_ref

func _load_memory() -> void:
	if is_instance_valid(memory) and memory.has_method("load_from_file"):
		var result = memory.call("load_from_file")
		_memory_data = result if result is Dictionary else {}
		print("💾 Память загружена: %d записей" % _memory_data.size())
	else:
		_memory_data = {}

func _save_memory() -> void:
	if is_instance_valid(memory):
		memory.save_to_file(_memory_data)

func _run_initial_health_check() -> void:
	if is_instance_valid(health_check):
		health_check.run_full_scan()

# ============================================================
# ГЛАВНЫЙ ЦИКЛ — ОБРАБОТКА ХОДА (v8.7)
# ============================================================
func on_round_started(round_number: int) -> void:
	if current_state != State.IDLE:
		return
	
	# 1. Базовый пассивный доход (+3 за ход)
	influence_points += INFLUENCE_REGEN_RATE
	
	# 2. ✅ ДОХОД ОТ ВЕРУЮЩИХ (новое в v8.7)
	var faith_income: int = collect_faith_income()
	if faith_income > 0:
		influence_points += float(faith_income)
		_post_chat("🙏 Прародитель получает +%d очков веры от последователей" % faith_income)
		faith_income_collected.emit(faith_income)
	
	# 3. Переходим в наблюдение
	current_state = State.OBSERVING
	state_changed.emit(State.keys()[current_state])
	
	# 4. Анализируем мир
	var world_state: Dictionary = _analyze_world()
	
	# 5. Storyteller решает, нужно ли вмешательство
	if is_instance_valid(storyteller):
		var decision: Dictionary = storyteller.decide_next_action(world_state)
		
		if not decision.is_empty():
			current_state = State.DECIDING
			state_changed.emit(State.keys()[current_state])
			
			# Проверяем идею через RulesValidator (Архитектор)
			if is_instance_valid(rules_validator):
				var validation: Dictionary = rules_validator.validate_idea(decision)
				
				if validation.get("approved", false):
					# Тестируем в Песочнице
					if is_instance_valid(sandbox):
						var test_result: Dictionary = sandbox.test_idea(decision)
						
						if test_result.get("success", false):
							_apply_intervention(decision)
						else:
							_record_failure()
							if is_instance_valid(error_logger):
								error_logger.log_warning("Praroditel", "Идея провалила тест в Песочнице")
				else:
					_record_failure()
					# Штраф: теряем 50% стоимости идеи
					var cost: float = float(decision.get("cost", 5.0))
					influence_points -= cost * 0.5
					if is_instance_valid(error_logger):
						error_logger.log_warning("Praroditel", "Идея отклонена: %s" % validation.get("reason", ""))
	
	# 6. Проверяем воскрешение боссов
	_check_boss_revivals()
	
	# 7. Завершаем ход
	current_state = State.IDLE
	state_changed.emit(State.keys()[current_state])
	round_ended.emit(round_number)

# ============================================================
# ДОХОД ОТ ВЕРУЮЩИХ (v8.7)
# ============================================================
func collect_faith_income() -> int:
	var total_income: int = 0
	
	if not is_instance_valid(_board):
		return 0
	
	# Получаем список мобов с Board
	var mobs: Array = []
	if _board.has_method("get_all_mobs"):
		mobs = _board.call("get_all_mobs")
	elif "active_mobs" in _board:
		var active_mobs = _board.get("active_mobs")
		if active_mobs is Dictionary:
			mobs = active_mobs.values()
		elif active_mobs is Array:
			mobs = active_mobs
	
	for mob_variant: Variant in mobs:
		var mob_node: Node3D = mob_variant as Node3D
		if not is_instance_valid(mob_node):
			continue
		
		var mob_data: MobData = null
		if mob_node.has_method("get_mob_data"):
			mob_data = mob_node.get_mob_data()
		
		if not is_instance_valid(mob_data):
			continue
		
		# Начисляем доход по стадии веры
		var income: int = _get_faith_income(mob_data.faith_stage)
		total_income += income
		
		# Увеличиваем счётчик выжитых ходов
		mob_data.survived_turns += 1
		
		# Проверяем прогресс веры
		if is_instance_valid(faith_system):
			faith_system.check_faith_progression(mob_data)
	
	return total_income

func _get_faith_income(stage: MobData.FaithStage) -> int:
	match stage:
		MobData.FaithStage.NONE: return 0
		MobData.FaithStage.BLESSED, MobData.FaithStage.NOVICE: return 1
		MobData.FaithStage.BELIEVER: return 2
		MobData.FaithStage.ZEALOT: return 3
		MobData.FaithStage.FANATIC: return 4
		MobData.FaithStage.PROPHET: return 5
		MobData.FaithStage.APOSTLE: return 7
		MobData.FaithStage.BELIEVER_BOSS: return 10
		_: return 0

# ============================================================
# БЛАГОСЛОВЕНИЕ МОБА (v8.7)
# ============================================================
func bless_mob(mob: MobData, backstory: String = "") -> bool:
	if not is_instance_valid(mob):
		return false
	if not mob.can_receive_backstory:
		_post_chat("⚠️ Этот моб не может получить предысторию")
		return false
	
	var cost: float = ACTION_COSTS.get("bless_mob", 10.0)
	if influence_points < cost:
		_post_chat("⚠️ Недостаточно влияния для благословения (нужно %.1f)" % cost)
		return false
	
	# Проверка Архитектора для дорогих действий
	if not _architect_check("bless_mob", 4.0):
		return false
	
	# Применяем благословение
	influence_points -= cost
	mob.blessings_count += 1
	mob.faith_stage = MobData.FaithStage.BLESSED
	
	if not backstory.is_empty():
		# Сохраняем предысторию (можно добавить поле в MobData)
		pass
	
	mob_blessed.emit(mob, backstory)
	_post_chat("🙏 Прародитель благословил [%s] предысторией" % mob.get_display_name())
	
	_record_success("bless_mob")
	return true

# ============================================================
# ПРИКАЗ ВЕРУЮЩЕМУ МОБУ (v8.7)
# ============================================================
func command_mob(mob: MobData, command_type: String, _target: Variant = null) -> bool:
	if not is_instance_valid(mob):
		return false
	if not mob.is_believer:
		_post_chat("⚠️ Моб не является верующим")
		return false
	
	var cost: float = ACTION_COSTS.get("command_mob", 3.0)
	if mob.is_believer_boss:
		cost = ACTION_COSTS.get("command_believer_boss", 10.0)
	
	if influence_points < cost:
		_post_chat("⚠️ Недостаточно влияния для приказа (нужно %.1f)" % cost)
		return false
	
	influence_points -= cost
	
	match command_type:
		"move":
			# Переместить моба в другой биом
			_post_chat("🙏 Прародитель приказал [%s] переместиться" % mob.get_display_name())
		"attack":
			# Атаковать конкретного игрока
			_post_chat("🙏 Прародитель приказал [%s] атаковать" % mob.get_display_name())
		"defend":
			# Защитить тайл
			_post_chat("🙏 Прародитель приказал [%s] защитить тайл" % mob.get_display_name())
		_:
			_post_chat("⚠️ Неизвестный тип приказа: %s" % command_type)
			return false
	
	_record_success("command_mob")
	return true

# ============================================================
# ПРЕВРАЩЕНИЕ В БОССА (v8.7)
# ============================================================
func elevate_to_boss(mob: MobData) -> bool:
	if not is_instance_valid(mob):
		return false
	if not mob.can_become_believer_boss():
		_post_chat("⚠️ Моб не готов стать боссом (нужно: стадия Ревностный+, 5+ убийств, 15+ ходов)")
		return false
	
	var cost: float = ACTION_COSTS.get("elevate_to_boss", 50.0)
	if influence_points < cost:
		_post_chat("⚠️ Недостаточно влияния для превращения в босса (нужно %.1f)" % cost)
		return false
	
	# Строгая проверка Архитектора (5.0/5.0)
	if not _architect_check("elevate_to_boss", 5.0):
		return false
	
	influence_points -= cost
	
	# Генерируем имя
	var prefix: String = _generate_boss_prefix(mob)
	var title: String = _generate_boss_title(mob)
	mob.believer_boss_name = "%s — %s" % [prefix, title]
	mob.is_believer_boss = true
	mob.faith_stage = MobData.FaithStage.BELIEVER_BOSS
	
	# Усиливаем статы
	mob.max_hp *= 3
	mob.atk *= 2
	mob.defense = int(mob.defense * 1.5)
	mob.spd = 0  # Не двигается
	
	_post_chat("👑 [%s] стал верующим боссом!" % mob.believer_boss_name)
	
	_record_success("elevate_to_boss")
	return true

func _generate_boss_prefix(_mob: MobData) -> String:
	var prefixes: Array = ["Гнилой", "Тёмный", "Проклятый", "Древний", "Кровавый", "Теневой"]
	return prefixes[randi() % prefixes.size()]

func _generate_boss_title(_mob: MobData) -> String:
	var titles: Array = ["Пророк Разложения", "Голос Тьмы", "Страж Пустоты", "Повелитель Костей"]
	return titles[randi() % titles.size()]

# ============================================================
# ЗАДАНИЕ ИГРОКУ (v8.7)
# ============================================================
func give_player_quest(player: PlayerPawn, quest_text: String, reward_cost: float = 5.0) -> bool:
	if not is_instance_valid(player):
		return false
	
	var cost: float = ACTION_COSTS.get("give_quest", 2.0)
	if influence_points < cost:
		return false
	
	influence_points -= cost
	
	var quest: Dictionary = {
		"text": quest_text,
		"reward_cost": reward_cost,
		"turns_given": _board.get("current_turn") if is_instance_valid(_board) else 0,
		"completed": false
	}
	
	player_quest_given.emit(player, quest)
	_post_chat("🙏 Прародитель велит %s: \"%s\"" % [player.character_name, quest_text])
	
	_record_success("give_quest")
	return true

# ============================================================
# НАКАЗАНИЕ ИГРОКА (v8.7)
# ============================================================
func punish_player(player: PlayerPawn, reason: String) -> bool:
	if not is_instance_valid(player):
		return false
	
	# Строгая проверка Архитектора (5.0/5.0)
	if not _architect_check("punish_player", 5.0):
		return false
	
	# Наказание = потеря ресурсов, равноценная накопленным очкам
	var punishment_value: float = influence_points
	
	# Распределяем наказание
	var satiety_loss: int = int(punishment_value * 0.5)
	var hp_loss: int = int(punishment_value * 0.3)
	
	# Ограничение: сытость и HP не могут упасть ниже 1
	player.current_satiety = maxi(1, player.current_satiety - satiety_loss)
	player.max_hp = maxi(1, player.max_hp - hp_loss)
	
	player_punished.emit(player, reason)
	_post_chat("⚡ Прародитель наказывает %s: %s (-%d сытости, -%d HP)" % [
		player.character_name, reason, satiety_loss, hp_loss
	])
	
	return true

# ============================================================
# ПРОВЕРКА АРХИТЕКТОРА (v8.7)
# ============================================================
func _architect_check(action_type: String, required_score: float) -> bool:
	if not is_instance_valid(rules_validator):
		return true  # Если нет валидатора — пропускаем
	
	# Генерируем идею для проверки
	var idea: Dictionary = {
		"type": action_type,
		"fun": randf_range(3.0, 5.0),
		"usefulness": randf_range(3.0, 5.0),
		"visual": randf_range(3.5, 5.0),
		"balance": randf_range(2.5, 5.0)
	}
	
	var validation: Dictionary = rules_validator.validate_idea(idea)
	var score: float = float(validation.get("score", 0.0))
	
	if score >= required_score:
		return true
	else:
		_post_chat("⚖️ Архитектор отклонил [%s]: оценка %.1f < %.1f" % [action_type, score, required_score])
		# Штраф: теряем 50% стоимости
		var cost: float = float(ACTION_COSTS.get(action_type, 5.0))
		influence_points -= cost * 0.5
		return false

# ============================================================
# ПРОВЕРКА ВОСКРЕШЕНИЯ БОССОВ (v8.7)
# ============================================================
func _check_boss_revivals() -> void:
	if not is_instance_valid(_board):
		return
	
	var mobs: Array = []
	if _board.has_method("get_all_mobs"):
		mobs = _board.call("get_all_mobs")
	elif "active_mobs" in _board:
		var active_mobs = _board.get("active_mobs")
		if active_mobs is Dictionary:
			mobs = active_mobs.values()
	
	for mob_variant: Variant in mobs:
		var mob_node: Node3D = mob_variant as Node3D
		if not is_instance_valid(mob_node):
			continue
		
		var mob_data: MobData = null
		if mob_node.has_method("get_mob_data"):
			mob_data = mob_node.get_mob_data()
		
		if not is_instance_valid(mob_data) or not mob_data.is_boss:
			continue
		
		# Уменьшаем таймер воскрешения
		if mob_data.revival_timer > 0:
			mob_data.revival_timer -= 1
			
			# Предупреждение за 3 хода
			if mob_data.revival_timer == 3:
				_post_chat("⚠️ Тьма сгущается... [%s] скоро вернётся." % mob_data.get_display_name())
			elif mob_data.revival_timer == 2:
				_post_chat("⚠️ [%s] собирается с силами! 2 хода." % mob_data.get_display_name())
			elif mob_data.revival_timer == 1:
				_post_chat("⚠️ [%s] почти здесь! 1 ход!" % mob_data.get_display_name())
			elif mob_data.revival_timer == 0:
				# Воскрешение
				_revive_boss(mob_data)

func _revive_boss(mob: MobData) -> void:
	if mob.best_loot_dropped:
		# Лучший лут уже выпал — босс не возрождается, спавнятся миньоны
		_post_chat("💀 [%s] не воскрес. Вместо него появились миньоны." % mob.get_display_name())
		# TODO: спавн миньонов
	else:
		# Босс возрождается слабее
		mob.max_hp = int(mob.max_hp * 0.8)
		mob.atk = maxi(1, mob.atk - 1)
		mob.revival_timer = randi_range(4, 15)
		mob.revival_count += 1
		_post_chat("🔥 [%s] воскрес! Он стал слабее, но всё ещё опасен." % mob.get_display_name())

# ============================================================
# ПРИМЕНЕНИЕ ВМЕШАТЕЛЬСТВА
# ============================================================
func _apply_intervention(decision: Dictionary) -> void:
	current_state = State.INTERVENING
	state_changed.emit(State.keys()[current_state])
	
	var type: String = decision.get("type", "")
	var description: String = decision.get("description", "")
	var cost: float = float(decision.get("cost", 5.0))
	
	if influence_points < cost:
		if is_instance_valid(error_logger):
			error_logger.log_warning("Praroditel", "Недостаточно влияния")
		current_state = State.IDLE
		return
	
	influence_points -= cost
	
	match type:
		"QUEST":
			_spawn_quest(decision)
		"MOB":
			_spawn_mob(decision)
		"EVENT":
			_trigger_event(decision)
		"SCENE":
			_spawn_scene(decision)
		_:
			if is_instance_valid(error_logger):
				error_logger.log_warning("Praroditel", "Неизвестный тип: %s" % type)
	
	# Narrator описывает действие
	if is_instance_valid(narrator):
		var narration: String = narrator.get_narration({"type": type, "data": decision})
		_post_master("Прародитель", narration, "#c77dff")
	
	_record_success(type)
	master_intervention.emit(type, description)
	
	current_state = State.IDLE
	state_changed.emit(State.keys()[current_state])

func _spawn_quest(decision: Dictionary) -> void:
	if is_instance_valid(_board) and _board.has_method("add_quest"):
		_board.call("add_quest", decision)

func _spawn_mob(decision: Dictionary) -> void:
	if is_instance_valid(_board) and _board.has_method("spawn_mob"):
		_board.call("spawn_mob", decision)

func _trigger_event(decision: Dictionary) -> void:
	if is_instance_valid(_board) and _board.has_method("trigger_event"):
		_board.call("trigger_event", decision)

func _spawn_scene(decision: Dictionary) -> void:
	if is_instance_valid(_board) and _board.has_method("spawn_scene"):
		_board.call("spawn_scene", decision)

# ============================================================
# НАГРАДЫ И ШТРАФЫ
# ============================================================
func _record_success(type: String) -> void:
	var reward: int = 0
	match type:
		"QUEST": reward = 25
		"MOB": reward = 15
		"EVENT": reward = 20
		"SCENE": reward = 12
		"bless_mob": reward = 10
		"command_mob": reward = 5
		"elevate_to_boss": reward = 50
		"give_quest": reward = 8
	
	mastery_points += reward
	successful_interventions += 1

func _record_failure() -> void:
	failed_interventions += 1

# ============================================================
# ЗАВЕРШЕНИЕ ПАРТИИ
# ============================================================
func on_party_ended(party_data: Dictionary) -> void:
	if is_instance_valid(memory):
		memory.record_party_completion(party_data)
		_save_memory()

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# ============================================================
func _post_chat(text: String) -> void:
	var chat: Node = get_node_or_null("/root/GameChat")
	if is_instance_valid(chat) and chat.has_method("post_system"):
		chat.call("post_system", text)

func _post_master(sender: String, text: String, color: String) -> void:
	var chat: Node = get_node_or_null("/root/GameChat")
	if is_instance_valid(chat) and chat.has_method("post_master"):
		chat.call("post_master", sender, text, color)
	elif is_instance_valid(chat) and chat.has_method("post_system"):
		chat.call("post_system", text)

func _analyze_world() -> Dictionary:
	var world_state: Dictionary = {
		"players": [],
		"mobs": [],
		"tiles": [],
		"turn": 0,
		"is_night": false,
		"avg_hp_ratio": 1.0
	}
	
	if is_instance_valid(_board):
		if _board.has_method("get_player_data"):
			world_state["players"] = _board.call("get_player_data")
		if _board.has_method("get_mob_data"):
			world_state["mobs"] = _board.call("get_mob_data")
		if _board.has_method("get_tile_data"):
			world_state["tiles"] = _board.call("get_tile_data")
		if _board.has_method("get_turn_count"):
			world_state["turn"] = _board.call("get_turn_count")
		if _board.has_method("is_night"):
			world_state["is_night"] = _board.call("is_night")
	
	if world_state["players"].size() > 0:
		var total_hp: float = 0.0
		var total_max_hp: float = 0.0
		for player: Dictionary in world_state["players"]:
			total_hp += float(player.get("hp", 0))
			total_max_hp += float(player.get("max_hp", 1))
		if total_max_hp > 0:
			world_state["avg_hp_ratio"] = total_hp / total_max_hp
	
	return world_state

# ============================================================
# ГЕТТЕРЫ
# ============================================================
func get_storyteller() -> RefCounted: return storyteller
func get_narrator() -> RefCounted: return narrator
func get_balance() -> RefCounted: return balance
func get_rules_validator() -> RefCounted: return rules_validator
func get_arena_designer() -> RefCounted: return arena_designer
func get_event_generator() -> RefCounted: return event_generator
func get_workshop() -> RefCounted: return workshop
func get_sandbox() -> RefCounted: return sandbox
func get_health_check() -> RefCounted: return health_check
func get_error_logger() -> RefCounted: return error_logger
func get_faith_system() -> FaithSystem: return faith_system
func get_status_system() -> StatusSystem: return status_system
func get_save_throw_system() -> SaveThrowSystem: return save_throw_system

func get_influence_points() -> float: return influence_points
func get_mastery_points() -> int: return mastery_points
func get_fate_balance() -> float: return fate_balance
func get_current_state() -> String: return State.keys()[current_state]

func get_status() -> Dictionary:
	return {
		"state": State.keys()[current_state],
		"influence": influence_points,
		"mastery": mastery_points,
		"fate_balance": fate_balance,
		"successful_interventions": successful_interventions,
		"failed_interventions": failed_interventions,
		"memory_size": _memory_data.size()
	}
