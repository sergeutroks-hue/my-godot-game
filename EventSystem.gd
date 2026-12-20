extends Node

# ============================================================
# СИСТЕМА СОБЫТИЙ (КАРТЫ СУДЬБЫ)
# Плохая История Игроков v8.7
# Временные события в биомах: ураган, дождь, землетрясение и т.д.
# Срабатывают случайно каждые 5-10 ходов.
# Вдохновение: RimWorld (рассказчик) + Don't Starve (события).
# ============================================================

# ============================================================
# СИГНАЛЫ
# ============================================================
signal event_triggered(event_type: int, biome: String, duration: int)
signal event_ended(event_type: int, biome: String)
signal event_applied_to_entity(entity: Node, event_type: int, effect: Dictionary)

# ============================================================
# ТИПЫ СОБЫТИЙ
# ============================================================
enum EventType {
	HURRICANE = 0,     # Ураган
	RAIN = 1,          # Дождь
	EARTHQUAKE = 2,    # Землетрясение
	METEOR = 3,        # Метеорит
	BLESSING = 4,      # Благословение
	CURSE = 5,         # Проклятие
	INVASION = 6,      # Нашествие
	ABUNDANCE = 7      # Изобилие
}

const EVENT_NAMES: Dictionary = {
	EventType.HURRICANE: "Ураган",
	EventType.RAIN: "Дождь",
	EventType.EARTHQUAKE: "Землетрясение",
	EventType.METEOR: "Метеорит",
	EventType.BLESSING: "Благословение",
	EventType.CURSE: "Проклятие",
	EventType.INVASION: "Нашествие",
	EventType.ABUNDANCE: "Изобилие"
}

const EVENT_ICONS: Dictionary = {
	EventType.HURRICANE: "🌪️",
	EventType.RAIN: "🌧️",
	EventType.EARTHQUAKE: "🌋",
	EventType.METEOR: "☄️",
	EventType.BLESSING: "✨",
	EventType.CURSE: "💀",
	EventType.INVASION: "👹",
	EventType.ABUNDANCE: "🌟"
}

# ============================================================
# ЭФФЕКТЫ СОБЫТИЙ
# ============================================================
const EVENT_EFFECTS: Dictionary = {
	EventType.HURRICANE: {
		"duration": 3,
		"effects": [
			{"type": "spd_penalty", "value": -2, "description": "-2 SPD всем в биоме"},
			{"type": "blow_chance", "value": 0.1, "description": "10% шанс сдуть с тайла"}
		]
	},
	EventType.RAIN: {
		"duration": 5,
		"effects": [
			{"type": "hp_regen", "value": 1, "description": "+1 HP/ход всем в биоме"},
			{"type": "extinguish_fire", "value": 0, "description": "Тушит огонь"}
		]
	},
	EventType.EARTHQUAKE: {
		"duration": 1,
		"effects": [
			{"type": "damage", "value": 2, "description": "2 урона всем в биоме"},
			{"type": "destroy_obstacle", "value": 1, "description": "Разрушает 1 препятствие"}
		]
	},
	EventType.METEOR: {
		"duration": 0,  # Постоянный эффект
		"effects": [
			{"type": "destroy_tile", "value": 1, "description": "Уничтожает 1 тайл (становится непроходимым)"}
		]
	},
	EventType.BLESSING: {
		"duration": 3,
		"effects": [
			{"type": "all_stats_bonus", "value": 1, "description": "+1 ко всем статам всем в биоме"}
		]
	},
	EventType.CURSE: {
		"duration": 5,
		"effects": [
			{"type": "all_stats_penalty", "value": -1, "description": "-1 ко всем статам всем в биоме"}
		]
	},
	EventType.INVASION: {
		"duration": 1,
		"effects": [
			{"type": "spawn_mobs", "value": 4, "description": "Спавнит 3-5 враждебных мобов в биоме"}
		]
	},
	EventType.ABUNDANCE: {
		"duration": 5,
		"effects": [
			{"type": "resource_chance_bonus", "value": 1.0, "description": "+100% шанс найти ресурс на тайлах"}
		]
	}
}

# ============================================================
# НАСТРОЙКИ В ИНСПЕКТОРЕ
# ============================================================
@export_group("🎲 Вероятности")
@export var event_check_interval: int = 5  # проверять события каждые N ходов
@export var event_chance: float = 0.15  # 15% шанс события при проверке
@export var min_event_duration: int = 1
@export var max_event_duration: int = 5

@export_group("🌍 Биомы")
@export var event_biome_range: int = 3  # радиус биома для события
@export var max_concurrent_events: int = 3  # максимум одновременных событий

@export_group("⚔️ Нашествие")
@export var invasion_mob_count_min: int = 3
@export var invasion_mob_count_max: int = 5
@export var invasion_mob_types: PackedStringArray = ["zombie", "skeleton", "spider"]

# ============================================================
# ВНУТРЕННИЕ ПЕРЕМЕННЫЕ
# ============================================================
var active_events: Array[Dictionary] = []  # [{"type": int, "biome": String, "tile": Vector2i, "turns_remaining": int, "affected_entities": Array}]
var _turn_count: int = 0
var _event_history: Array[Dictionary] = []  # История событий для статистики

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	print("✅ EventSystem инициализирован")
	print("🎲 Загружено типов событий: %d" % EVENT_NAMES.size())

# ============================================================
# ПРОВЕРКА И ЗАПУСК СОБЫТИЙ
# ============================================================

func process_turn(turn: int) -> void:
	"""Вызывается каждый ход из TurnOrderSystem."""
	_turn_count = turn
	
	# Уменьшаем длительность активных событий
	_update_active_events()
	
	# Проверяем новое событие
	if _turn_count % event_check_interval == 0:
		if randf() < event_chance:
			_try_trigger_random_event()

func _update_active_events() -> void:
	"""Обновляет активные события."""
	var expired: Array[int] = []
	
	for i in range(active_events.size()):
		active_events[i]["turns_remaining"] -= 1
		
		if active_events[i]["turns_remaining"] <= 0:
			expired.append(i)
	
	# Удаляем истёкшие
	for i in range(expired.size() - 1, -1, -1):
		var idx: int = expired[i]
		var event: Dictionary = active_events[idx]
		event_ended.emit(event["type"], event["biome"])
		_log("⏰ Событие '%s' в биоме %s завершено" % [EVENT_NAMES[event["type"]], event["biome"]])
		active_events.remove_at(idx)

func _try_trigger_random_event() -> void:
	"""Пытается запустить случайное событие."""
	if active_events.size() >= max_concurrent_events:
		return  # Слишком много активных событий
	
	# Выбираем случайный тип события
	var event_type: int = randi() % EVENT_NAMES.size()
	
	# Выбираем случайный биом (из активных)
	var biome: String = _get_random_active_biome()
	if biome == "":
		return
	
	# Выбираем тайл в биоме
	var tile: Vector2i = _get_random_tile_in_biome(biome)
	if tile == Vector2i(-1, -1):
		return
	
	# Запускаем событие
	_trigger_event(event_type, biome, tile)

func _trigger_event(event_type: int, biome: String, tile: Vector2i) -> void:
	"""Запускает событие."""
	var effects_data: Dictionary = EVENT_EFFECTS.get(event_type, {})
	var duration: int = effects_data.get("duration", randi_range(min_event_duration, max_event_duration))
	
	var event: Dictionary = {
		"type": event_type,
		"biome": biome,
		"tile": tile,
		"duration": duration,
		"turns_remaining": duration,
		"effects": effects_data.get("effects", []),
		"affected_entities": []
	}
	
	active_events.append(event)
	_event_history.append(event.duplicate())
	
	event_triggered.emit(event_type, biome, duration)
	
	var icon: String = EVENT_ICONS.get(event_type, "?")
	var name: String = EVENT_NAMES.get(event_type, "???")
	_log("%s Событие '%s' началось в биоме %s на %d ходов!" % [icon, name, biome, duration])
	
	# Применяем эффекты
	_apply_event_effects(event)

# ============================================================
# ПРИМЕНЕНИЕ ЭФФЕКТОВ
# ============================================================

func _apply_event_effects(event: Dictionary) -> void:
	"""Применяет эффекты события к сущностям в биоме."""
	var effects: Array = event.get("effects", [])
	var biome: String = event["biome"]
	var tile: Vector2i = event["tile"]
	
	for effect in effects:
		var effect_type: String = effect.get("type", "")
		var value: Variant = effect.get("value", 0)
		var description: String = effect.get("description", "")
		
		match effect_type:
			"spd_penalty":
				_apply_stat_modifier_in_biome(biome, "spd", int(value))
			"hp_regen":
				_apply_hp_regen_in_biome(biome, int(value))
			"damage":
				_apply_damage_in_biome(biome, int(value))
			"all_stats_bonus":
				_apply_all_stats_modifier(biome, int(value))
			"all_stats_penalty":
				_apply_all_stats_modifier(biome, int(value))
			"resource_chance_bonus":
				_apply_resource_chance_bonus(biome, float(value))
			"spawn_mobs":
				_spawn_invasion_mobs(tile, biome)
			"destroy_tile":
				_destroy_tile(tile)
			"destroy_obstacle":
				_destroy_obstacle(tile)
			"blow_chance":
				_apply_blow_chance(biome, float(value))
			"extinguish_fire":
				_extinguish_fire_in_biome(biome)

func _apply_stat_modifier_in_biome(biome: String, stat: String, value: int) -> void:
	"""Применяет модификатор стата ко всем сущностям в биоме."""
	# Здесь должна быть интеграция с Board и мобами/игроками
	# Пока заглушка
	pass

func _apply_hp_regen_in_biome(biome: String, amount: int) -> void:
	"""Восстанавливает HP всем в биоме."""
	pass

func _apply_damage_in_biome(biome: String, damage: int) -> void:
	"""Наносит урон всем в биоме."""
	pass

func _apply_all_stats_modifier(biome: String, value: int) -> void:
	"""Модифицирует все статы в биоме."""
	pass

func _apply_resource_chance_bonus(biome: String, bonus: float) -> void:
	"""Увеличивает шанс нахождения ресурсов."""
	pass

func _spawn_invasion_mobs(tile: Vector2i, biome: String) -> void:
	"""Спавнит мобов при нашествии."""
	var count: int = randi_range(invasion_mob_count_min, invasion_mob_count_max)
	_log("👹 Нашествие: спавн %d мобов в биоме %s" % [count, biome])
	# Здесь интеграция с Board._spawn_mob_at_tile()

func _destroy_tile(tile: Vector2i) -> void:
	"""Уничтожает тайл (метеорит)."""
	_log("☄️ Метеорит уничтожил тайл (%d, %d)" % [tile.x, tile.y])

func _destroy_obstacle(tile: Vector2i) -> void:
	"""Разрушает препятствие (землетрясение)."""
	pass

func _apply_blow_chance(biome: String, chance: float) -> void:
	"""Применяет шанс сдувания (ураган)."""
	pass

func _extinguish_fire_in_biome(biome: String) -> void:
	"""Тушит огонь в биоме (дождь)."""
	pass

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# ============================================================

func _get_random_active_biome() -> String:
	"""Возвращает случайный активный биом."""
	# Здесь должна быть интеграция с Board для получения списка биомов
	# Пока заглушка
	var biomes: Array[String] = ["plains", "forest", "desert", "mountains"]
	if biomes.is_empty():
		return ""
	return biomes[randi() % biomes.size()]

func _get_random_tile_in_biome(biome: String) -> Vector2i:
	"""Возвращает случайный тайл в биоме."""
	# Заглушка
	return Vector2i(randi_range(-5, 5), randi_range(-5, 5))

func get_active_events() -> Array[Dictionary]:
	"""Возвращает все активные события."""
	return active_events.duplicate()

func get_events_in_biome(biome: String) -> Array[Dictionary]:
	"""Возвращает события в определённом биоме."""
	var result: Array[Dictionary] = []
	for event in active_events:
		if event["biome"] == biome:
			result.append(event)
	return result

func is_event_active_in_biome(biome: String, event_type: int = -1) -> bool:
	"""Проверяет, активно ли событие в биоме."""
	for event in active_events:
		if event["biome"] == biome:
			if event_type == -1 or event["type"] == event_type:
				return true
	return false

func get_event_history() -> Array[Dictionary]:
	"""Возвращает историю событий."""
	return _event_history.duplicate()

func force_event(event_type: int, biome: String = "", tile: Vector2i = Vector2i(-1, -1)) -> void:
	"""Принудительно запускает событие (для тестирования)."""
	if biome == "":
		biome = _get_random_active_biome()
	if tile == Vector2i(-1, -1):
		tile = _get_random_tile_in_biome(biome)
	
	_trigger_event(event_type, biome, tile)

func _log(message: String) -> void:
	print("🎲 " + message)
	
	var chat: Node = get_node_or_null("/root/GameChat")
	if is_instance_valid(chat) and chat.has_method("post_system"):
		chat.call("post_system", message)
