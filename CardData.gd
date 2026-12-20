class_name CardData
extends Resource
# ============================================================
# ДАННЫЕ БИОМА (КАРТОЧКА ПОЛЯ)
# Плохая История Игроков v8.7 "Эпоха Веры"
# ============================================================
# ============================================================
# ENUMS (ВЕРНУЛИ ДЛЯ СОВМЕСТИМОСТИ)
# ============================================================
enum BiomeType {
	PLAINS, SWAMP, MOUNTAINS, DARK_FOREST, JUNGLE,
	SAVANNA, PALE_GARDEN, MINE, BASALT_DELTAS,
	NETHER_FORTRESS, END, VILLAGE, DESERT,
	GOLEM_HOUSE, SPIDER_RIFT, TEMPLE, TRADER_HUT,
	PORTAL_NETHER, PORTAL_END, END_CRYSTAL
}

enum Dimension {
	OVERWORLD,
	NETHER,
	END
}

# Типы статусов биома
enum StatusType {
	NONE,
	HEAT_DAMAGE,       # Урон от жары
	COLD_DAMAGE,       # Урон от холода
	POISON_DAMAGE,     # Урон от яда/миазмов
	SUFFOCATION,       # Урон от удушья
	ATK_PENALTY,       # Штраф к атаке
	DEF_PENALTY,       # Штраф к защите
	SPD_PENALTY,       # Штраф к скорости
	ATK_BONUS,         # Бонус к атаке
	DEF_BONUS,         # Бонус к защите
	SPD_BONUS,         # Бонус к скорости
	BLINDNESS,         # Слепота
	INVISIBILITY,      # Невидимость
	SILENCE,           # Нельзя использовать свитки
	SAFE_ZONE,         # Мобы не атакуют
	CURSED             # Проклятие
}

# Тип спасброска
enum SaveThrowType {
	NONE,
	CONSTITUTION,  # Стойкость (жара, холод, яд)
	DEXTERITY,     # Ловкость (паутина, ловушки)
	WILLPOWER,     # Воля (проклятия, слепота)
	PERCEPTION     # Наблюдательность (засады)
}

# ============================================================
# ЭКСПОРТИРУЕМЫЕ ПОЛЯ
# ============================================================
@export_group("🗺️ Основное")
@export var card_name: String = ""
@export var biome: String = "PLAINS"
@export var dimension: Dimension = Dimension.OVERWORLD
@export_multiline var description: String = ""
@export var icon: Texture2D = null

@export_group("⚠️ Статус Биома")
@export var status_name: String = ""
@export var status_type: StatusType = StatusType.NONE
@export_range(1, 10) var status_value: int = 1
@export var status_save_type: SaveThrowType = SaveThrowType.NONE
@export var protection_item: String = ""
@export var protection_status: String = ""
@export_multiline var status_description: String = ""

@export_group("🎁 Ресурсы и Мобы")
@export var special_resource: String = ""
@export_range(0.0, 1.0, 0.05) var special_resource_chance: float = 0.3
@export var mob_spawn_table: Resource = null
@export_range(0, 10) var night_spawn_limit: int = 2

@export_group("🏛️ Уникальные структуры")
@export var unique_structure: String = "NONE"

@export_group("📊 Метаданные")
@export_range(0.1, 10.0, 0.1) var spawn_weight: float = 1.0
@export var show_in_bestiary: bool = true

# ============================================================
# МЕТОДЫ
# ============================================================
func get_biome_display_name() -> String:
	if not card_name.is_empty():
		return card_name
	match biome.to_upper():
		"PLAINS": return "Равнины"
		"SWAMP": return "Болото"
		"MOUNTAINS": return "Горы"
		"DARK_FOREST": return "Тёмный лес"
		"JUNGLE": return "Джунгли"
		"SAVANNA": return "Саванна"
		"PALE_GARDEN": return "Бледный сад"
		"MINE": return "Шахта"
		"NETHER": return "Ад"
		"END": return "Край"
		_: return biome

func get_dimension_name() -> String:
	match dimension:
		Dimension.OVERWORLD: return "Верхний мир"
		Dimension.NETHER: return "Ад"
		Dimension.END: return "Край"
		_: return "???"

func get_status_display_name() -> String:
	if not status_name.is_empty():
		return status_name
	match status_type:
		StatusType.HEAT_DAMAGE: return "Жара"
		StatusType.COLD_DAMAGE: return "Холод"
		StatusType.POISON_DAMAGE: return "Миазмы"
		StatusType.SUFFOCATION: return "Удушье"
		StatusType.ATK_PENALTY: return "Штраф к ATK"
		StatusType.DEF_PENALTY: return "Штраф к DEF"
		StatusType.SPD_PENALTY: return "Штраф к SPD"
		StatusType.ATK_BONUS: return "Бонус к ATK"
		StatusType.DEF_BONUS: return "Бонус к DEF"
		StatusType.SPD_BONUS: return "Бонус к SPD"
		StatusType.BLINDNESS: return "Слепота"
		StatusType.SILENCE: return "Тишина"
		StatusType.SAFE_ZONE: return "Безопасная зона"
		StatusType.CURSED: return "Проклятие"
		_: return "Нет статуса"

func get_save_throw_name() -> String:
	match status_save_type:
		SaveThrowType.NONE: return "Нет"
		SaveThrowType.CONSTITUTION: return "Стойкость"
		SaveThrowType.DEXTERITY: return "Ловкость"
		SaveThrowType.WILLPOWER: return "Воля"
		SaveThrowType.PERCEPTION: return "Наблюдательность"
		_: return "???"

func is_safe_zone() -> bool:
	return status_type == StatusType.SAFE_ZONE

func has_status() -> bool:
	return status_type != StatusType.NONE
