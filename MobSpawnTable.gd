extends Resource
class_name MobSpawnTable
# ============================================================
# ТАБЛИЦА СПАВНА МОБОВ — УНИВЕРСАЛЬНЫЙ КОНТЕЙНЕР
# Плохая История Игроков — Black Edition v7.0
# Используется в CardData (биомы), сундуках, событиях
# ============================================================

@export var table_name: String = "Таблица спавна"
@export var entries: Array[MobSpawnEntry] = []

# ============================================================
# ОСНОВНОЙ МЕТОД: ВЫБОР МОБА ДЛЯ СПАВНА
# ============================================================
func roll_spawn(current_counts: Dictionary, is_night: bool, player_level: int, has_herald: bool) -> MobData:
	var valid_entries: Array[MobSpawnEntry] = []
	
	for entry: MobSpawnEntry in entries:
		if not is_instance_valid(entry) or not is_instance_valid(entry.mob):
			continue
		
		var mob_name: String = entry.mob.mob_name
		var global_count: int = int(current_counts.get("global_" + mob_name, 0))
		var biome_count: int = int(current_counts.get("biome_" + mob_name, 0))
		
		if entry.can_spawn(global_count, biome_count, is_night, player_level, has_herald):
			valid_entries.append(entry)
	
	if valid_entries.is_empty():
		return null
	
	# Выбираем случайного моба из валидных
	var idx: int = randi() % valid_entries.size()
	return valid_entries[idx].mob

# ============================================================
# УТИЛИТЫ
# ============================================================
func add_entry(mob: MobData, chance: float = 0.3, min_biome: int = 0, max_biome: int = 3, max_global: int = 10) -> void:
	if not is_instance_valid(mob):
		return
	
	var entry: MobSpawnEntry = MobSpawnEntry.new()
	entry.mob = mob
	entry.spawn_chance = clampf(chance, 0.0, 1.0)
	entry.min_per_biome = maxi(0, min_biome)
	entry.max_per_biome = maxi(entry.min_per_biome, max_biome)
	entry.max_global = maxi(1, max_global)
	
	entries.append(entry)

func remove_entry(index: int) -> void:
	if index >= 0 and index < entries.size():
		entries.remove_at(index)

func get_total_entries() -> int:
	return entries.size()

func get_all_mobs() -> Array[MobData]:
	var result: Array[MobData] = []
	for entry: MobSpawnEntry in entries:
		if is_instance_valid(entry) and is_instance_valid(entry.mob):
			result.append(entry.mob)
	return result

func get_display_text() -> String:
	if entries.is_empty():
		return "Таблица пуста"
	
	var text: String = "[b]%s[/b] (%d мобов):\n" % [table_name, entries.size()]
	for entry: MobSpawnEntry in entries:
		if is_instance_valid(entry):
			text += "• %s\n" % entry.get_display_text()
	
	return text

func get_statistics() -> Dictionary:
	var stats: Dictionary = {
		"total_entries": entries.size(),
		"common": 0,      # > 50%
		"uncommon": 0,    # 20-50%
		"rare": 0,        # 5-20%
		"very_rare": 0,   # 1-5%
		"legendary": 0,   # < 1%
		"night_only": 0,
		"day_only": 0,
		"requires_herald": 0
	}
	
	for entry: MobSpawnEntry in entries:
		if not is_instance_valid(entry):
			continue
		
		if entry.spawn_chance >= 0.5:
			stats["common"] += 1
		elif entry.spawn_chance >= 0.2:
			stats["uncommon"] += 1
		elif entry.spawn_chance >= 0.05:
			stats["rare"] += 1
		elif entry.spawn_chance >= 0.01:
			stats["very_rare"] += 1
		else:
			stats["legendary"] += 1
		
		if entry.spawn_only_at_night:
			stats["night_only"] += 1
		if entry.spawn_only_at_day:
			stats["day_only"] += 1
		if entry.requires_herald:
			stats["requires_herald"] += 1
	
	return stats
