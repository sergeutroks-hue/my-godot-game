extends Resource
class_name BlueprintData

# ============================================================
# КИРПИЧИК: ЧЕРТЁЖ КРАФТА
# Описывает рецепт крафта предмета
# ============================================================

# ============================================================
# ОСНОВНЫЕ ДАННЫЕ
# ============================================================
@export_group("🔨 Основное")
@export var blueprint_name: String = "Неизвестный чертёж"
@export_multiline var description: String = ""
@export var output_item: ItemData = null
@export_range(1, 100) var output_count: int = 1

@export_group("📋 Требования")
@export var required_items: Dictionary = {}
@export var required_resources: Dictionary = {}

@export_group("🏗️ Здание")
@export var required_building: String = ""
@export var requires_village: bool = false

@export_group("💰 Стоимость")
@export_range(1, 10) var action_cost: int = 1
@export_range(0, 100) var time_cost: int = 0

@export_group("📊 Метаданные")
@export var category: String = "BASIC"
@export_range(1, 5) var difficulty: int = 1
@export var show_in_bestiary: bool = true

# ============================================================
# ПУБЛИЧНЫЕ МЕТОДЫ
# ============================================================

func can_craft(player_inventory: Dictionary, player_resources: Dictionary, has_building: bool = true, in_village: bool = false) -> Dictionary:
	var result: Dictionary = {
		"can_craft": true,
		"missing_items": [],
		"missing_resources": [],
		"reason": ""
	}
	
	# Проверка здания
	if not required_building.is_empty() and not has_building:
		result["can_craft"] = false
		result["reason"] = "Нужно здание: %s" % required_building
		return result
	
	# Проверка Деревни
	if requires_village and not in_village:
		result["can_craft"] = false
		result["reason"] = "Нужно быть в Деревне"
		return result
	
	# Проверка предметов
	for item: Variant in required_items.keys():
		var item_data: ItemData = item as ItemData
		if not is_instance_valid(item_data):
			continue
		var required: int = int(required_items[item])
		var has: int = 0
		for inv_item: ItemData in player_inventory.keys():
			if is_instance_valid(inv_item) and inv_item.item_name == item_data.item_name:
				has += int(player_inventory[inv_item])
		if has < required:
			result["can_craft"] = false
			result["missing_items"].append({"item": item_data, "need": required, "has": has})
	
	# Проверка ресурсов
	for res_type: Variant in required_resources.keys():
		var required: int = int(required_resources[res_type])
		var has: int = int(player_resources.get(res_type, 0))
		if has < required:
			result["can_craft"] = false
			result["missing_resources"].append({"resource": res_type, "need": required, "has": has})
	
	if not result["can_craft"]:
		var reasons: Array[String] = []
		if not result["missing_items"].is_empty():
			reasons.append("Не хватает предметов")
		if not result["missing_resources"].is_empty():
			reasons.append("Не хватает ресурсов")
		result["reason"] = ", ".join(reasons)
	
	return result

func get_category_name() -> String:
	match category:
		"BASIC": return "Базовый"
		"WEAPON": return "Оружие"
		"ARMOR": return "Броня"
		"FOOD": return "Еда"
		"SPECIAL": return "Особый"
		_: return "Неизвестно"

func get_bestiary_description() -> String:
	var desc: String = "[b]%s[/b]\n" % blueprint_name
	desc += "Категория: %s\n" % get_category_name()
	
	if not description.is_empty():
		desc += "\n%s\n" % description
	
	desc += "\n[b]Результат:[/b] %s × %d\n" % [
		output_item.item_name if is_instance_valid(output_item) else "???",
		output_count
	]
	
	if not required_items.is_empty():
		desc += "\n[b]Требуется:[/b]\n"
		for item: Variant in required_items.keys():
			var item_data: ItemData = item as ItemData
			if is_instance_valid(item_data):
				desc += "• %s × %d\n" % [item_data.item_name, int(required_items[item])]
	
	if not required_resources.is_empty():
		desc += "\n[b]Ресурсы:[/b]\n"
		for res_type: Variant in required_resources.keys():
			# ИСПРАВЛЕНО: безопасное преобразование типа ресурса в строку
			var res_name: String = str(res_type) 
			desc += "• %s × %d\n" % [res_name, int(required_resources[res_type])]
	
	if not required_building.is_empty():
		desc += "\n[color=#f39c12]🏗️ Нужно здание: %s[/color]\n" % required_building
	
	if requires_village:
		desc += "[color=#f39c12]🏘️ Нужно быть в Деревне[/color]\n"
	
	desc += "\n[color=#888888]Стоимость: %d ОД[/color]\n" % action_cost
	
	return desc
