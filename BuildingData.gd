class_name BuildingData
extends Resource
# ============================================================
# ПОСТРОЙКА — ТЕРРИТОРИЯ ИГРОКА
# 7 типов построек + 5 ловушек
# Каждая постройка имеет 3 слота для карт мобов (охрана)
# ============================================================

# Тип постройки
enum BuildingType {
	STRUCTURE,  # Обычная постройка (шахта, костёр и т.д.)
	TRAP        # Ловушка
}

# ============================================================
# ЭКСПОРТИРУЕМЫЕ ПОЛЯ
# ============================================================
@export_group("Основное")
@export var show_in_bestiary: bool = true
@export var building_name: String = ""
@export var building_type: BuildingType = BuildingType.STRUCTURE
@export var description: String = ""
@export var icon: Texture2D = null

@export_group("Стоимость")
@export var wood_cost: int = 0
@export var stone_cost: int = 0
@export var iron_cost: int = 0
@export var gold_cost: int = 0
@export var essence_cost_bad: int = 0
@export var essence_cost_normal: int = 0
@export var essence_cost_good: int = 0
@export var essence_cost_rare: int = 0
@export var essence_cost_mythic: int = 0

@export_group("Эффект")
@export var effect_description: String = ""
@export var passive_bonus: String = ""      # Пассивный бонус (например, "+1 эссенция за 5 ходов")
@export var active_ability: String = ""     # Активная способность (требует действия)
@export var durability: int = 10            # Прочность (сколько ударов выдержит)

@export_group("Охрана")
@export var mob_slots: int = 3              # Количество слотов для карт мобов (макс 3)
@export var mob_slots_used: int = 0         # Сколько слотов занято

@export_group("Уязвимость")
@export var can_be_captured: bool = true    # Можно захватить
@export var can_be_destroyed: bool = true   # Можно разрушить
@export var capture_difficulty: int = 1     # Сложность захвата (1-5)
@export var destroy_difficulty: int = 1     # Сложность разрушения (1-5)

@export_group("Ловушка (если тип = TRAP)")
@export var trap_damage: int = 0            # Урон ловушки
@export var trap_effect: String = ""        # Эффект ловушки (например, "SLOW", "POISON")
@export var trap_duration: int = 0          # Длительность эффекта
@export var is_one_time: bool = true        # Одноразовая?

@export_group("Визуал")
@export var color: Color = Color.BROWN

# ============================================================
# МЕТОДЫ
# ============================================================
func get_display_name() -> String:
	if building_name.is_empty():
		return "Постройка"
	return building_name

func get_total_resource_cost() -> Dictionary:
	return {
		"wood": wood_cost,
		"stone": stone_cost,
		"iron": iron_cost,
		"gold": gold_cost
	}

func get_total_essence_cost() -> Dictionary:
	return {
		"bad": essence_cost_bad,
		"normal": essence_cost_normal,
		"good": essence_cost_good,
		"rare": essence_cost_rare,
		"mythic": essence_cost_mythic
	}

func is_structure() -> bool:
	return building_type == BuildingType.STRUCTURE

func is_trap() -> bool:
	return building_type == BuildingType.TRAP

func has_mob_slots_available() -> bool:
	return mob_slots_used < mob_slots

func add_mob_card() -> bool:
	if has_mob_slots_available():
		mob_slots_used += 1
		return true
	return false

func remove_mob_card() -> bool:
	if mob_slots_used > 0:
		mob_slots_used -= 1
		return true
	return false

func get_mob_slots_info() -> String:
	return "%d/%d" % [mob_slots_used, mob_slots]

func take_damage(amount: int) -> bool:
	durability -= amount
	if durability <= 0:
		return true  # Разрушена
	return false

func is_destroyed() -> bool:
	return durability <= 0

# ============================================================
# СТАТИЧЕСКИЕ МЕТОДЫ
# ============================================================
static func get_type_name(building_type: BuildingType) -> String:
	match building_type:
		BuildingType.STRUCTURE: return "🏗️ Постройка"
		BuildingType.TRAP: return "🪤 Ловушка"
		_: return "???"
