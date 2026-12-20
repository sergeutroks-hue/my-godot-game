extends Node

# ============================================================
# СИСТЕМА СЕЗОНОВ
# Плохая История Игроков v8.7
# Смена сезонов каждые 20 ходов с модификаторами для биомов.
# Вдохновение: Don't Starve (сезоны).
# ============================================================

# ============================================================
# СИГНАЛЫ
# ============================================================
signal season_changed(old_season: int, new_season: int)
signal season_warning(season: int, turns_remaining: int)
signal season_effect_applied(season: int, biome: String, effect: String)

# ============================================================
# СЕЗОНЫ
# ============================================================
enum Season {
	SPRING = 0,   # Весна
	SUMMER = 1,   # Лето
	AUTUMN = 2,   # Осень
	WINTER = 3    # Зима
}

const SEASON_NAMES: Dictionary = {
	Season.SPRING: "Весна",
	Season.SUMMER: "Лето",
	Season.AUTUMN: "Осень",
	Season.WINTER: "Зима"
}

const SEASON_COLORS: Dictionary = {
	Season.SPRING: Color(0.6, 0.9, 0.6),
	Season.SUMMER: Color(1.0, 0.9, 0.4),
	Season.AUTUMN: Color(0.9, 0.6, 0.3),
	Season.WINTER: Color(0.8, 0.9, 1.0)
}

# ============================================================
# ЭФФЕКТЫ СЕЗОНОВ ПО БИОМАМ
# ============================================================
const SEASON_BIOME_EFFECTS: Dictionary = {
	Season.SPRING: {
		"all": {"type": "status_reduction", "value": -1, "description": "-1 ко всем статусам"},
		"plains": {"type": "treasure_bonus", "value": 0.1, "description": "+10% шанс найти тайник"}
	},
	Season.SUMMER: {
		"desert": {"type": "heat_damage", "value": 1, "description": "+1 HEAT_DAMAGE"},
		"nether": {"type": "heat_damage", "value": 1, "description": "+1 HEAT_DAMAGE"},
		"savanna": {"type": "heat_damage", "value": 1, "description": "+1 HEAT_DAMAGE"},
		"all": {"type": "atk_bonus", "value": 1, "description": "+1 ATK всем"}
	},
	Season.AUTUMN: {
		"swamp": {"type": "poison_damage", "value": 1, "description": "+1 POISON_DAMAGE"},
		"mushroom_caves": {"type": "poison_damage", "value": 1, "description": "+1 POISON_DAMAGE"},
		"all": {"type": "perception_bonus", "value": 1, "description": "+1 PERCEPTION"}
	},
	Season.WINTER: {
		"overworld": {"type": "cold_damage", "value": 1, "description": "+1 COLD_DAMAGE ко всем Overworld биомам"},
		"all": {"type": "spd_penalty", "value": -1, "description": "-1 SPD"}
	}
}

# ============================================================
# НАСТРОЙКИ В ИНСПЕКТОРЕ
# ============================================================
@export_group("⚙️ Общие")
@export var season_duration: int = 20  # ходов на сезон
@export var warning_turns: Array[int] = [3, 2, 1]  # за сколько ходов предупреждать

@export_group("🎨 Визуал")
@export var show_season_notification: bool = true

# ============================================================
# ВНУТРЕННИЕ ПЕРЕМЕННЫЕ
# ============================================================
var current_season: Season = Season.SPRING
var turns_in_season: int = 0
var _notified_warnings: Array[int] = []

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	print("✅ SeasonSystem инициализирован")
	print("🌱 Текущий сезон: %s" % SEASON_NAMES[current_season])

# ============================================================
# ОБРАБОТКА ХОДА
# ============================================================

func process_turn(turn: int) -> void:
	"""Вызывается каждый ход из TurnOrderSystem."""
	turns_in_season += 1
	
	# Проверяем предупреждения
	_check_warnings()
	
	# Проверяем смену сезона
	if turns_in_season >= season_duration:
		_change_season()

func _check_warnings() -> void:
	"""Проверяет, нужно ли предупредить о смене сезона."""
	var turns_left: int = season_duration - turns_in_season
	
	for warning_turn in warning_turns:
		if turns_left == warning_turn and not warning_turn in _notified_warnings:
			_notified_warnings.append(warning_turn)
			var next_season: Season = _get_next_season()
			season_warning.emit(next_season, warning_turn)
			_log("⚠️ Сезон сменится через %d ходов! Следующий: %s" % [warning_turn, SEASON_NAMES[next_season]])

func _change_season() -> void:
	"""Меняет сезон."""
	var old_season: Season = current_season
	current_season = _get_next_season()
	turns_in_season = 0
	_notified_warnings.clear()
	
	season_changed.emit(old_season, current_season)
	
	if show_season_notification:
		_log("🌦️ Наступил сезон: %s!" % SEASON_NAMES[current_season])
	
	# Применяем эффекты сезона
	_apply_season_effects()

func _get_next_season() -> Season:
	"""Возвращает следующий сезон."""
	match current_season:
		Season.SPRING: return Season.SUMMER
		Season.SUMMER: return Season.AUTUMN
		Season.AUTUMN: return Season.WINTER
		Season.WINTER: return Season.SPRING
		_: return Season.SPRING

# ============================================================
# ЭФФЕКТЫ СЕЗОНОВ
# ============================================================

func _apply_season_effects() -> void:
	"""Применяет эффекты текущего сезона."""
	var effects: Dictionary = SEASON_BIOME_EFFECTS.get(current_season, {})
	
	for biome_key in effects.keys():
		var effect: Dictionary = effects[biome_key]
		season_effect_applied.emit(current_season, biome_key, effect.get("description", ""))

func get_season_modifier(biome: String) -> Dictionary:
	"""Возвращает модификатор сезона для биома."""
	var effects: Dictionary = SEASON_BIOME_EFFECTS.get(current_season, {})
	
	# Сначала ищем специфичный для биома
	if biome in effects:
		return effects[biome]
	
	# Потом общий
	if "all" in effects:
		return effects["all"]
	
	# Специальные случаи
	if biome in ["plains", "forest", "jungle", "swamp", "mountains", "desert"]:
		if "overworld" in effects:
			return effects["overworld"]
	
	return {}

func get_current_season() -> int:
	"""Возвращает текущий сезон."""
	return current_season

func get_current_season_name() -> String:
	"""Возвращает название текущего сезона."""
	return SEASON_NAMES.get(current_season, "???")

func get_turns_in_season() -> int:
	"""Возвращает количество ходов в текущем сезоне."""
	return turns_in_season

func get_turns_until_change() -> int:
	"""Возвращает ходов до смены сезона."""
	return max(0, season_duration - turns_in_season)

func get_season_color() -> Color:
	"""Возвращает цвет сезона."""
	return SEASON_COLORS.get(current_season, Color.WHITE)

func is_season_active(season: int) -> bool:
	"""Проверяет, активен ли указанный сезон."""
	return current_season == season

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# ============================================================

func force_season(season: int) -> void:
	"""Принудительно устанавливает сезон (для тестирования)."""
	if season < 0 or season > 3:
		return
	var old: Season = current_season
	current_season = season
	turns_in_season = 0
	_notified_warnings.clear()
	season_changed.emit(old, current_season)
	_log("🔧 Сезон принудительно изменён на: %s" % SEASON_NAMES[current_season])

func _log(message: String) -> void:
	print("🌦️ " + message)
	
	var chat: Node = get_node_or_null("/root/GameChat")
	if is_instance_valid(chat) and chat.has_method("post_system"):
		chat.call("post_system", message)
