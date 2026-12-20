class_name EssenceData
extends Resource
# ============================================================
# ЭССЕНЦИЯ — БАЗОВАЯ ВАЛЮТА МИРА
# Плохая История Игроков v8.7 "Эпоха Веры"
# ============================================================

# Типы эссенций
enum EssenceType {
	BAD,        # Плохая (серо-зелёная)
	NORMAL,     # Нормальная (зелёная)
	GOOD,       # Хорошая (синяя)
	RARE,       # Редкая (фиолетовая)
	MYTHIC,     # Мифическая (оранжевая)
	LEGENDARY,  # Легендарная (золотая)
	FIRE        # Огненная (красная, только Ад)
}

# ============================================================
# ЭКСПОРТИРУЕМЫЕ ПОЛЯ (для инспектора)
# ============================================================
@export_group("✨ Основное")
@export var show_in_bestiary: bool = true
@export var essence_name: String = ""
@export var essence_type: EssenceType = EssenceType.BAD
@export_multiline var description: String = ""
@export var icon: Texture2D = null

@export_group("💎 Характеристики")
@export_range(1, 1000) var value: int = 1
@export_range(0.0, 1.0, 0.05) var drop_chance: float = 0.8
@export var stackable: bool = true
@export_range(1, 999) var max_stack: int = 99

@export_group("🎨 Визуал")
@export var color: Color = Color.GREEN
@export_range(0.0, 5.0, 0.1) var glow_intensity: float = 0.5

# ============================================================
# МЕТОДЫ
# ============================================================
func get_display_name() -> String:
	if essence_name.is_empty():
		return _get_default_name()
	return essence_name

func _get_default_name() -> String:
	match essence_type:
		EssenceType.BAD: return "Плохая эссенция"
		EssenceType.NORMAL: return "Нормальная эссенция"
		EssenceType.GOOD: return "Хорошая эссенция"
		EssenceType.RARE: return "Редкая эссенция"
		EssenceType.MYTHIC: return "Мифическая эссенция"
		EssenceType.LEGENDARY: return "Легендарная эссенция"
		EssenceType.FIRE: return "Огненная эссенция"
		_: return "???"

func get_color() -> Color:
	return color

func get_value() -> int:
	return value

func is_stackable() -> bool:
	return stackable

# ============================================================
# СТАТИЧЕСКИЕ МЕТОДЫ (для быстрого доступа)
# ============================================================
static func get_all_types() -> Array:
	return [
		EssenceType.BAD,
		EssenceType.NORMAL,
		EssenceType.GOOD,
		EssenceType.RARE,
		EssenceType.MYTHIC,
		EssenceType.LEGENDARY,
		EssenceType.FIRE
	]

static func get_type_name(type: EssenceType) -> String:
	match type:
		EssenceType.BAD: return "Плохая"
		EssenceType.NORMAL: return "Нормальная"
		EssenceType.GOOD: return "Хорошая"
		EssenceType.RARE: return "Редкая"
		EssenceType.MYTHIC: return "Мифическая"
		EssenceType.LEGENDARY: return "Легендарная"
		EssenceType.FIRE: return "Огненная"
		_: return "???"

static func get_type_color(type: EssenceType) -> Color:
	match type:
		EssenceType.BAD: return Color(0.5, 0.7, 0.5)
		EssenceType.NORMAL: return Color(0.3, 0.9, 0.3)
		EssenceType.GOOD: return Color(0.3, 0.6, 1.0)
		EssenceType.RARE: return Color(0.7, 0.3, 1.0)
		EssenceType.MYTHIC: return Color(1.0, 0.6, 0.2)
		EssenceType.LEGENDARY: return Color(1.0, 0.85, 0.2)
		EssenceType.FIRE: return Color(1.0, 0.2, 0.1)
		_: return Color.WHITE
