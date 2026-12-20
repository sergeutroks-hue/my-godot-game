extends Resource
class_name ItemData

# ============================================================
# КИРПИЧИК: ПРЕДМЕТ
# ============================================================

enum ItemCategory {
	RESOURCE,
	EQUIPMENT,
	FOOD,
	ARTIFACT,
	QUEST
}

enum EquipSlot {
	NONE,
	HEAD,
	CHEST,
	LEGS,
	FEET,
	HAND,
	OFFHAND,
	ACCESSORY
}

enum ItemRarity {
	COMMON,
	UNCOMMON,
	RARE,
	EPIC,
	LEGENDARY,
	MYTHIC
}

# ============================================================
# ОСНОВНЫЕ ДАННЫЕ
# ============================================================
@export_group("📦 Основное")
@export var item_name: String = "Неизвестный предмет"
@export_multiline var description: String = ""
@export var category: ItemCategory = ItemCategory.RESOURCE

@export_group("🎨 Визуал")
@export var icon: Texture2D = null
@export var rarity: ItemRarity = ItemRarity.COMMON
@export var show_in_bestiary: bool = true

@export_group("⚔️ Экипировка")
@export var equip_slot: EquipSlot = EquipSlot.NONE
@export_range(-20, 20) var atk_bonus: int = 0
@export_range(-20, 20) var def_bonus: int = 0
@export_range(-10, 10) var spd_bonus: int = 0

@export_group("❤️ Еда и лечение")
@export_range(0, 100) var heal_amount: int = 0
@export var hunger_reset: bool = false

@export_group("💰 Торговля и стаки")
@export_range(0, 10000) var trade_value: int = 0
@export_range(1, 10) var slots_taken: int = 1
@export var stackable: bool = false
@export_range(1, 999) var max_stack: int = 99

@export_group("🏷️ Теги")
@export var tags: Array[String] = []

@export_group("⭐ Уникальное свойство")
@export var unique_property: String = ""
@export_multiline var unique_property_description: String = ""

@export_group("🔨 Крафт")
@export var is_crafting_ingredient: bool = false
@export_range(1, 10) var craft_output_count: int = 1

# ============================================================
# ПУБЛИЧНЫЕ МЕТОДЫ
# ============================================================

func get_category_name() -> String:
	match category:
		ItemCategory.RESOURCE: return "Ресурс"
		ItemCategory.EQUIPMENT: return "Экипировка"
		ItemCategory.FOOD: return "Еда"
		ItemCategory.ARTIFACT: return "Артефакт"
		ItemCategory.QUEST: return "Квестовый"
		_: return "Неизвестно"

func get_slot_name() -> String:
	match equip_slot:
		EquipSlot.NONE: return ""
		EquipSlot.HEAD: return "Голова"
		EquipSlot.CHEST: return "Тело"
		EquipSlot.LEGS: return "Ноги"
		EquipSlot.FEET: return "Обувь"
		EquipSlot.HAND: return "Рука"
		EquipSlot.OFFHAND: return "Вторая рука"
		EquipSlot.ACCESSORY: return "Аксессуар"
		_: return ""

func get_rarity_name() -> String:
	match rarity:
		ItemRarity.COMMON: return "Обычный"
		ItemRarity.UNCOMMON: return "Необычный"
		ItemRarity.RARE: return "Редкий"
		ItemRarity.EPIC: return "Эпический"
		ItemRarity.LEGENDARY: return "Легендарный"
		ItemRarity.MYTHIC: return "Мифический"
		_: return "Неизвестно"

func get_rarity_color() -> Color:
	match rarity:
		ItemRarity.COMMON: return Color(0.8, 0.8, 0.8, 1)
		ItemRarity.UNCOMMON: return Color(0.3, 0.9, 0.3, 1)
		ItemRarity.RARE: return Color(0.3, 0.7, 1.0, 1)
		ItemRarity.EPIC: return Color(0.7, 0.5, 1.0, 1)
		ItemRarity.LEGENDARY: return Color(1.0, 0.85, 0.2, 1)
		ItemRarity.MYTHIC: return Color(1.0, 0.3, 0.3, 1)
		_: return Color(0.8, 0.8, 0.8, 1)

# НОВОЕ: Проверка стакования
func can_stack_with(other: ItemData) -> bool:
	if not is_instance_valid(other):
		return false
	if not stackable:
		return false
	if item_name != other.item_name:
		return false
	return true

# НОВОЕ: Проверка наличия тега
func has_tag(tag: String) -> bool:
	return tags.has(tag.to_upper())

func is_equipment() -> bool:
	return category == ItemCategory.EQUIPMENT and equip_slot != EquipSlot.NONE

func is_food() -> bool:
	return category == ItemCategory.FOOD and heal_amount > 0

func is_artifact() -> bool:
	return category == ItemCategory.ARTIFACT

func is_resource() -> bool:
	return category == ItemCategory.RESOURCE

func get_bestiary_description() -> String:
	var desc: String = "[b][color=%s]%s[/color][/b]\n" % [get_rarity_color().to_html(), item_name]
	desc += "Категория: %s\n" % get_category_name()
	
	if not description.is_empty():
		desc += "\n%s\n" % description
	
	if equip_slot != EquipSlot.NONE:
		desc += "\n[b]Слот:[/b] %s\n" % get_slot_name()
		if atk_bonus != 0:
			desc += "[color=#ff6b6d]⚔ ATK %+d[/color]\n" % atk_bonus
		if def_bonus != 0:
			desc += "[color=#4cc9f0]🛡 DEF %+d[/color]\n" % def_bonus
		if spd_bonus != 0:
			desc += "[color=#4cc9f0]👟 SPD %+d[/color]\n" % spd_bonus
	
	if heal_amount > 0:
		desc += "\n[color=#2ecc71]❤ +%d HP[/color]\n" % heal_amount
	
	if not tags.is_empty():
		desc += "\n[b]Теги:[/b] %s\n" % ", ".join(tags)
	
	if not unique_property.is_empty():
		desc += "\n[b][color=#ffd166]★ %s[/color][/b]\n" % unique_property
		if not unique_property_description.is_empty():
			desc += "%s\n" % unique_property_description
	
	if trade_value > 0:
		desc += "\n[color=#f2c138]💰 Цена: %d[/color]\n" % trade_value
	
	if stackable:
		desc += "\n[color=#888888]📦 Стакается (макс %d)[/color]\n" % max_stack
	
	return desc
