class_name RationData
extends Resource
# ============================================================
# ПАЁК — ЕДА В ИГРЕ
# Только качество, без типов (мясо/вегетарианское)
# ============================================================

# Качество пайка
enum RationQuality {
	BAD,        # 😖 Плохой (сухая корка)
	POOR,       # 😐 Неплохо (вчерашний хлеб)
	GOOD,       # 🙂 Нормально (жареное мясо)
	STANDARD    # 😎 Стандарт (пир героя)
}

# ============================================================
# ЭКСПОРТИРУЕМЫЕ ПОЛЯ
# ============================================================
@export_group("🍖 Основное")
@export var show_in_bestiary: bool = true
@export var ration_name: String = ""
@export var quality: RationQuality = RationQuality.BAD
@export_multiline var description: String = ""
@export var icon: Texture2D = null

@export_group("🍽️ Характеристики")
@export_range(1, 20) var satiety_restore: int = 2
@export_range(0, 50) var hp_restore: int = 0
@export_range(0, 10) var hp_penalty: int = 0
@export var temporary_buff: String = ""
@export_range(0, 10) var buff_duration: int = 0

@export_group("🎁 Дроп")
@export_range(0.0, 1.0, 0.05) var drop_chance: float = 0.4
@export var stackable: bool = true
@export_range(1, 50) var max_stack: int = 10

@export_group("🎨 Визуал")
@export var color: Color = Color.BROWN

# ============================================================
# МЕТОДЫ
# ============================================================
func get_display_name() -> String:
	if ration_name.is_empty():
		return _get_default_name()
	return ration_name

func _get_default_name() -> String:
	match quality:
		RationQuality.BAD: return "Сухая корка"
		RationQuality.POOR: return "Вчерашний хлеб"
		RationQuality.GOOD: return "Жареное мясо"
		RationQuality.STANDARD: return "Пир героя"
		_: return "???"

func get_satiety_restore() -> int:
	return satiety_restore

func get_hp_restore() -> int:
	return hp_restore

func get_hp_penalty() -> int:
	return hp_penalty

func has_buff() -> bool:
	return not temporary_buff.is_empty() and buff_duration > 0

func get_buff_description() -> String:
	if has_buff():
		return "%s (%d хода)" % [temporary_buff, buff_duration]
	return ""

# ============================================================
# СТАТИЧЕСКИЕ МЕТОДЫ
# ============================================================
static func get_quality_name(quality: RationQuality) -> String:
	match quality:
		RationQuality.BAD: return "😖 Плохой"
		RationQuality.POOR: return "😐 Неплохо"
		RationQuality.GOOD: return "🙂 Нормально"
		RationQuality.STANDARD: return "😎 Стандарт"
		_: return "???"

static func get_quality_color(quality: RationQuality) -> Color:
	match quality:
		RationQuality.BAD: return Color(0.6, 0.4, 0.3)
		RationQuality.POOR: return Color(0.7, 0.6, 0.4)
		RationQuality.GOOD: return Color(0.6, 0.8, 0.4)
		RationQuality.STANDARD: return Color(1.0, 0.8, 0.3)
		_: return Color.WHITE
