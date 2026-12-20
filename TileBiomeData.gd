class_name TileBiomeData
extends Resource

# ============================================================
# ДАННЫЕ ТАЙЛА БИОМА
# Плохая История Игроков v8.7
# Каждый тайл имеет тип биома, ресурсы, мобы и визуал
# ============================================================

# Типы тайлов
enum TileType {
	GRASS,          # Трава
	DIRT,           # Земля
	SAND,           # Песок
	WATER,          # Вода
	STONE,          # Камень
	SNOW,           # Снег
	LAVA,           # Лава
	VOID,           # Пустота
	FOREST,         # Лес
	SWAMP,          # Болото
	DESERT,         # Пустыня
	MOUNTAIN,       # Гора
	JUNGLE,         # Джунгли
	NETHER,         # Ад
	END             # Край
}

# Редкость тайла
enum TileRarity {
	COMMON,         # Обычный
	UNCOMMON,       # Необычный
	RARE,           # Редкий
	EPIC,           # Эпический
	LEGENDARY       # Легендарный
}

# ============================================================
# ОСНОВНЫЕ ДАННЫЕ
# ============================================================
@export_group("🗺️ Основное")
@export var tile_name: String = "Тайл"
@export var tile_type: TileType = TileType.GRASS
@export var rarity: TileRarity = TileRarity.COMMON
@export var biome_name: String = "PLAINS"  # К какому биому относится

@export_group("🎨 Визуал")
@export var color: Color = Color(0.4, 0.7, 0.3)
@export var texture: Texture2D = null
@export var show_in_bestiary: bool = true

@export_group("🎁 Ресурсы на тайле")
@export var resource_type: String = ""  # Например: "wood", "stone", "iron"
@export_range(0.0, 1.0, 0.05) var resource_chance: float = 0.3
@export_range(1, 10) var resource_amount_min: int = 1
@export_range(1, 10) var resource_amount_max: int = 3

@export_group("👹 Мобы на тайле")
@export var mob_spawn_table: Resource = null  # Ссылка на MobSpawnTable
@export_range(0.0, 1.0, 0.05) var mob_spawn_chance: float = 0.1
@export var night_only: bool = false

@export_group("⚠️ Статус тайла")
@export var status_type: CardData.StatusType = CardData.StatusType.NONE
@export var status_value: int = 1
@export var status_description: String = ""

@export_group("🏗️ Структуры")
@export var structure_type: String = "NONE"  # "TREE", "ROCK", "CHEST", "RUIN"
@export var structure_chance: float = 0.2

@export_group("📊 Метаданные")
@export var spawn_weight: float = 1.0  # Вес при генерации
@export var passable: bool = true  # Можно ли ходить
@export var tags: Array[String] = []  # Теги для фильтрации

# ============================================================
# МЕТОДЫ
# ============================================================

func get_display_name() -> String:
	if tile_name.is_empty():
		return _get_default_name()
	return tile_name

func _get_default_name() -> String:
	match tile_type:
		TileType.GRASS: return "Трава"
		TileType.DIRT: return "Земля"
		TileType.SAND: return "Песок"
		TileType.WATER: return "Вода"
		TileType.STONE: return "Камень"
		TileType.SNOW: return "Снег"
		TileType.LAVA: return "Лава"
		TileType.VOID: return "Пустота"
		TileType.FOREST: return "Лес"
		TileType.SWAMP: return "Болото"
		TileType.DESERT: return "Пустыня"
		TileType.MOUNTAIN: return "Гора"
		TileType.JUNGLE: return "Джунгли"
		TileType.NETHER: return "Ад"
		TileType.END: return "Край"
		_: return "Неизвестно"

func get_rarity_name() -> String:
	match rarity:
		TileRarity.COMMON: return "Обычный"
		TileRarity.UNCOMMON: return "Необычный"
		TileRarity.RARE: return "Редкий"
		TileRarity.EPIC: return "Эпический"
		TileRarity.LEGENDARY: return "Легендарный"
		_: return "???"

func get_rarity_color() -> Color:
	match rarity:
		TileRarity.COMMON: return Color(0.7, 0.7, 0.7)
		TileRarity.UNCOMMON: return Color(0.3, 0.9, 0.3)
		TileRarity.RARE: return Color(0.3, 0.6, 1.0)
		TileRarity.EPIC: return Color(0.7, 0.3, 1.0)
		TileRarity.LEGENDARY: return Color(1.0, 0.85, 0.2)
		_: return Color.WHITE

func is_passable() -> bool:
	return passable

func has_resource() -> bool:
	return not resource_type.is_empty() and resource_chance > 0.0

func has_mobs() -> bool:
	return is_instance_valid(mob_spawn_table) and mob_spawn_chance > 0.0

func has_structure() -> bool:
	return structure_type != "NONE" and structure_chance > 0.0

func get_bestiary_description() -> String:
	var desc: String = "[b][color=%s]%s[/color][/b]
" % [get_rarity_color().to_html(), get_display_name()]
	desc += "Тип: %s
" % get_default_type_name()
	desc += "Биом: %s
" % biome_name
	
	if has_resource():
		desc += "
[color=#ffd166]🎁 Ресурс:[/color] %s (%.0f%% шанс, %d-%d шт.)
" % [
			resource_type,
			resource_chance * 100,
			resource_amount_min,
			resource_amount_max
		]
	
	if has_mobs():
		desc += "[color=#ff6b6d]👹 Мобы:[/color] %.0f%% шанс
" % [mob_spawn_chance * 100]
	
	if has_structure():
		desc += "[color=#4cc9f0]🏗️ Структура:[/color] %s (%.0f%%)
" % [structure_type, structure_chance * 100]
	
	if status_type != CardData.StatusType.NONE:
		desc += "[color=#e74c3c]⚠️ Статус:[/color] %s
" % status_description
	
	if not tags.is_empty():
		desc += "
[color=#888]Теги: %s[/color]" % ", ".join(tags)
	
	return desc

func get_default_type_name() -> String:
	match tile_type:
		TileType.GRASS: return "🌿 Трава"
		TileType.DIRT: return "🟫 Земля"
		TileType.SAND: return "🏖️ Песок"
		TileType.WATER: return "💧 Вода"
		TileType.STONE: return "🪨 Камень"
		TileType.SNOW: return "❄️ Снег"
		TileType.LAVA: return "🔥 Лава"
		TileType.VOID: return "⚫ Пустота"
		TileType.FOREST: return "🌲 Лес"
		TileType.SWAMP: return "🌾 Болото"
		TileType.DESERT: return "🏜️ Пустыня"
		TileType.MOUNTAIN: return "⛰️ Гора"
		TileType.JUNGLE: return "🌴 Джунгли"
		TileType.NETHER: return "🔥 Ад"
		TileType.END: return "🌌 Край"
		_: return "❓ Неизвестно"
