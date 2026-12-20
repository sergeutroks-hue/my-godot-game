class_name UniqueItemData
extends Resource

# ============================================================
# УНИКАЛЬНЫЙ ПРЕДМЕТ
# Плохая История Игроков v8.7
# Ресурс для уникальных предметов WorldBox-стиль.
# Каждый предмет имеет уникальный ID и набор аспектов.
# ============================================================

# ============================================================
# ИДЕНТИФИКАЦИЯ
# ============================================================
@export_group("🆔 Идентификация")
@export var unique_id: String = ""
@export var item_name: String = "Безымянный предмет"
@export var display_name: String = ""

@export_group("🎨 Аспекты")
@export var material_aspect: String = ""
@export var form_aspect: String = ""
@export var property_aspects: Array[String] = []
@export var origin_aspect: String = ""
@export var history_aspects: Array[String] = []

@export_group("📈 Уровень и эволюция")
@export_range(1, 3) var item_level: int = 1
@export_range(0, 10000) var usage_count: int = 0
@export_range(0, 10000) var kill_count: int = 0
@export_range(0, 100000) var age_turns: int = 0

@export_group("💔 Состояние")
@export_range(0, 10000) var durability: int = 1000
@export_range(1, 10000) var max_durability: int = 1000
@export_range(0.0, 1.0, 0.001) var break_chance: float = 0.01
@export var can_be_lost: bool = true
@export var is_broken: bool = false

@export_group("🎨 Визуал")
@export var icon: Texture2D = null
@export var tint_color: Color = Color.WHITE
@export var glow_color: Color = Color(1, 1, 1, 0)

@export_group("💰 Экономика")
@export_range(0, 100000) var trade_value: int = 10
@export var can_be_sold: bool = true
@export var can_be_traded: bool = true

@export_group("⚔️ Статистика")
@export_range(-50, 50) var atk_bonus: int = 0
@export_range(-50, 50) var def_bonus: int = 0
@export_range(-50, 50) var spd_bonus: int = 0
@export_range(-100, 100) var hp_bonus: int = 0

@export_group("🛡️ Защита от статусов")
@export var status_protection: Array[String] = []

@export_group("📖 Описание")
@export_multiline var description: String = ""
@export_multiline var lore: String = ""

@export_group("👤 Владелец")
@export var current_owner: String = ""
@export var previous_owners: Array[String] = []

# ============================================================
# МЕТОДЫ
# ============================================================

func _init() -> void:
	if unique_id == "":
		unique_id = "item_%d_%d" % [Time.get_unix_time_from_system(), randi() % 1000000]
	if display_name == "":
		display_name = item_name

func get_display_name() -> String:
	"""Возвращает отображаемое имя с префиксом уровня."""
	var prefix: String = ""
	match item_level:
		2: prefix = "Улучшенный "
		3: prefix = "Легендарный "
	return "%s%s" % [prefix, display_name]

func get_rarity_color() -> Color:
	"""Возвращает цвет редкости по уровню."""
	match item_level:
		1: return Color(0.7, 0.7, 0.7)  # Серый
		2: return Color(0.3, 0.6, 1.0)  # Синий
		3: return Color(1.0, 0.85, 0.2)  # Золотой
		_: return Color.WHITE

func get_durability_percent() -> float:
	"""Возвращает процент прочности."""
	if max_durability <= 0:
		return 0.0
	return float(durability) / float(max_durability)

func is_durability_low() -> bool:
	"""Проверяет, низкая ли прочность."""
	return get_durability_percent() < 0.2

func get_stats_bbcode() -> String:
	"""Возвращает статистику в формате BBCode."""
	var lines: Array[String] = []
	
	if atk_bonus != 0:
		lines.append("[color=#ff6b6d]⚔️ ATK %+d[/color]" % atk_bonus)
	if def_bonus != 0:
		lines.append("[color=#54a0ff]🛡️ DEF %+d[/color]" % def_bonus)
	if spd_bonus != 0:
		lines.append("[color=#48dbfb]💨 SPD %+d[/color]" % spd_bonus)
	if hp_bonus != 0:
		lines.append("[color=#ff6b81]❤️ HP %+d[/color]" % hp_bonus)
	
	if not status_protection.is_empty():
		lines.append("[color=#6bff6b]🛡️ Защита: %s[/color]" % ", ".join(status_protection))
	
	if not property_aspects.is_empty():
		lines.append("[color=#a29bfe]✨ Свойства: %d[/color]" % property_aspects.size())
	
	if lines.is_empty():
		return "[color=#999]Нет бонусов[/color]"
	
	return "\n".join(lines)

func get_description_bbcode() -> String:
	"""Возвращает полное описание в BBCode."""
	var text: String = ""
	
	if description != "":
		text += description + "\n\n"
	
	text += "[color=#999]Материал: %s[/color]\n" % material_aspect.replace("_", " ").capitalize()
	text += "[color=#999]Форма: %s[/color]\n" % form_aspect.replace("_", " ").capitalize()
	text += "[color=#999]Происхождение: %s[/color]\n" % origin_aspect.replace("_", " ").capitalize()
	
	if not history_aspects.is_empty():
		text += "[color=#999]История: %s[/color]\n" % ", ".join(history_aspects)
	
	text += "\n[color=#999]Уровень: %d | Использование: %d | Убийств: %d[/color]" % [item_level, usage_count, kill_count]
	text += "\n[color=#999]Прочность: %d / %d[/color]" % [durability, max_durability]
	
	return text

func take_damage(durability_loss: int = 1) -> bool:
	"""Получает урон прочности. Возвращает true если сломался."""
	if is_broken:
		return true
	
	durability -= durability_loss
	
	if durability <= 0:
		durability = 0
		is_broken = true
		return true
	
	return false

func repair(amount: int) -> void:
	"""Чинит предмет."""
	durability = min(durability + amount, max_durability)
	if durability > 0:
		is_broken = false

func evolve_to_level(new_level: int) -> void:
	"""Эволюционирует предмет на новый уровень."""
	if new_level <= item_level:
		return
	
	item_level = new_level
	
	# Увеличиваем максимальную прочность
	max_durability = int(max_durability * 1.5)
	durability = max_durability
	
	# Увеличиваем стоимость
	trade_value = int(trade_value * (2.0 if new_level == 2 else 5.0))
	
	# Увеличиваем бонусы
	atk_bonus = int(atk_bonus * (1.5 if new_level == 2 else 2.5))
	def_bonus = int(def_bonus * (1.5 if new_level == 2 else 2.5))
	
	# Обновляем отображаемое имя
	match new_level:
		2: display_name = "Улучшенный " + item_name
		3: display_name = "Легендарный " + item_name

func transfer_ownership(new_owner: String) -> void:
	"""Передаёт предмет новому владельцу."""
	if current_owner != "":
		previous_owners.append(current_owner)
	current_owner = new_owner

func get_summary() -> String:
	"""Возвращает краткое описание для логов."""
	return "%s [%s, ур.%d, прочность %d/%d]" % [
		get_display_name(),
		material_aspect.replace("_", " ").capitalize(),
		item_level,
		durability,
		max_durability
	]
