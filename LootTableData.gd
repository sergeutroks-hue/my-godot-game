extends Resource
class_name LootTableData
# ============================================================
# ТАБЛИЦА ЛУТА — УНИВЕРСАЛЬНЫЙ КОНТЕЙНЕР
# Плохая История Игроков — Black Edition v7.0
# Используется в MobData, CardData, сундуках, квестах и т.д.
# ============================================================

@export var table_name: String = "Таблица лута"
@export var entries: Array[LootEntry] = []

# ============================================================
# ОСНОВНОЙ МЕТОД: БРОСОК ЛУТА
# ============================================================
func roll(is_elite: bool = false, is_boss: bool = false) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	
	for entry: LootEntry in entries:
		if not is_instance_valid(entry) or not is_instance_valid(entry.item):
			continue
		
		var rolled: Dictionary = entry.roll(is_elite, is_boss)
		if not rolled.is_empty():
			result.append(rolled)
	
	return result

# ============================================================
# УТИЛИТЫ
# ============================================================
func add_entry(item: ItemData, chance: float = 1.0, min_amt: int = 1, max_amt: int = 1) -> void:
	if not is_instance_valid(item):
		return
	
	var entry: LootEntry = LootEntry.new()
	entry.item = item
	entry.chance = clampf(chance, 0.0, 1.0)
	entry.min_amount = maxi(1, min_amt)
	entry.max_amount = maxi(entry.min_amount, max_amt)
	
	entries.append(entry)

func remove_entry(index: int) -> void:
	if index >= 0 and index < entries.size():
		entries.remove_at(index)

func get_total_entries() -> int:
	return entries.size()

func get_guaranteed_items() -> Array[ItemData]:
	var result: Array[ItemData] = []
	for entry: LootEntry in entries:
		if is_instance_valid(entry) and is_instance_valid(entry.item) and entry.chance >= 1.0:
			result.append(entry.item)
	return result

func get_rarest_item() -> ItemData:
	var rarest: ItemData = null
	var min_chance: float = 2.0
	
	for entry: LootEntry in entries:
		if not is_instance_valid(entry) or not is_instance_valid(entry.item):
			continue
		if entry.chance < min_chance:
			min_chance = entry.chance
			rarest = entry.item
	
	return rarest

func get_display_text() -> String:
	if entries.is_empty():
		return "Таблица пуста"
	
	var text: String = "[b]%s[/b] (%d предметов):\n" % [table_name, entries.size()]
	for entry: LootEntry in entries:
		if is_instance_valid(entry):
			text += "• %s\n" % entry.get_display_text()
	
	return text

func get_statistics() -> Dictionary:
	var stats: Dictionary = {
		"total_entries": entries.size(),
		"guaranteed": 0,
		"common": 0,      # > 50%
		"uncommon": 0,    # 20-50%
		"rare": 0,        # 5-20%
		"very_rare": 0,   # 1-5%
		"legendary": 0    # < 1%
	}
	
	for entry: LootEntry in entries:
		if not is_instance_valid(entry):
			continue
		
		if entry.chance >= 1.0:
			stats["guaranteed"] += 1
		elif entry.chance >= 0.5:
			stats["common"] += 1
		elif entry.chance >= 0.2:
			stats["uncommon"] += 1
		elif entry.chance >= 0.05:
			stats["rare"] += 1
		elif entry.chance >= 0.01:
			stats["very_rare"] += 1
		else:
			stats["legendary"] += 1
	
	return stats
