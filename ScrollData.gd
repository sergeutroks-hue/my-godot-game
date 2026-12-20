class_name ScrollData
extends Resource
# ============================================================
# СВИТОК — ОДНОРАЗОВАЯ КАРТА РИТУАЛА
# 3 типа: Боевой, Мировой, Временной
# ============================================================

# Тип свитка
enum ScrollType {
	COMBAT,    # ⚔️ Боевой (только на арене)
	WORLD,     # 🌍 Мировой (только в мире)
	TEMPORAL   # ⏳ Временной (в любое время)
}

# Редкость свитка
enum ScrollRarity {
	COMMON,
	UNCOMMON,
	RARE,
	LEGENDARY
}

# ============================================================
# ЭКСПОРТИРУЕМЫЕ ПОЛЯ
# ============================================================
@export_group("📜 Основное")
@export var show_in_bestiary: bool = true
@export var scroll_name: String = ""
@export var scroll_type: ScrollType = ScrollType.TEMPORAL
@export var rarity: ScrollRarity = ScrollRarity.COMMON
@export_multiline var description: String = ""
@export var icon: Texture2D = null

@export_group("✨ Эффект")
@export_multiline var effect_description: String = ""
@export var effect_type: String = ""
@export_range(-100, 100) var effect_value: int = 0
@export_range(0, 50) var effect_duration: int = 0

@export_group("💎 Стоимость (эссенции)")
@export_range(0, 100) var essence_cost_bad: int = 0
@export_range(0, 100) var essence_cost_normal: int = 0
@export_range(0, 100) var essence_cost_good: int = 0
@export_range(0, 100) var essence_cost_rare: int = 0
@export_range(0, 100) var essence_cost_mythic: int = 0
@export_range(0, 100) var essence_cost_legendary: int = 0
@export_range(0, 100) var essence_cost_fire: int = 0

@export_group("⚠️ Ограничения")
@export var requires_altar: bool = false
@export var requires_biome: String = ""
@export var requires_combat: bool = false
@export var requires_world: bool = false

@export_group("🎁 Дроп")
@export_range(0.0, 1.0, 0.05) var drop_chance: float = 0.1
@export var stackable: bool = false
@export_range(1, 10) var max_stack: int = 1

@export_group("🎨 Визуал")
@export var color: Color = Color.WHITE

# ============================================================
# МЕТОДЫ
# ============================================================
func get_display_name() -> String:
	if scroll_name.is_empty():
		return "Свиток"
	return scroll_name

func get_type_name() -> String:
	match scroll_type:
		ScrollType.COMBAT: return "⚔️ Боевой"
		ScrollType.WORLD: return "🌍 Мировой"
		ScrollType.TEMPORAL: return "⏳ Временной"
		_: return "???"

func get_rarity_name() -> String:
	match rarity:
		ScrollRarity.COMMON: return "Обычный"
		ScrollRarity.UNCOMMON: return "Необычный"
		ScrollRarity.RARE: return "Редкий"
		ScrollRarity.LEGENDARY: return "Легендарный"
		_: return "???"

func get_total_essence_cost() -> Dictionary:
	return {
		"bad": essence_cost_bad,
		"normal": essence_cost_normal,
		"good": essence_cost_good,
		"rare": essence_cost_rare,
		"mythic": essence_cost_mythic,
		"legendary": essence_cost_legendary,
		"fire": essence_cost_fire
	}

func can_use_in_combat() -> bool:
	return scroll_type == ScrollType.COMBAT or scroll_type == ScrollType.TEMPORAL

func can_use_in_world() -> bool:
	return scroll_type == ScrollType.WORLD or scroll_type == ScrollType.TEMPORAL

func is_instant() -> bool:
	return effect_duration == 0

func get_effect_display() -> String:
	var text: String = effect_description
	if effect_duration > 0:
		text += " (%d хода)" % effect_duration
	return text

# ============================================================
# СТАТИЧЕСКИЕ МЕТОДЫ
# ============================================================
static func get_rarity_color(rarity: ScrollRarity) -> Color:
	match rarity:
		ScrollRarity.COMMON: return Color(0.8, 0.8, 0.8)
		ScrollRarity.UNCOMMON: return Color(0.4, 1.0, 0.4)
		ScrollRarity.RARE: return Color(0.4, 0.6, 1.0)
		ScrollRarity.LEGENDARY: return Color(1.0, 0.8, 0.2)
		_: return Color.WHITE
