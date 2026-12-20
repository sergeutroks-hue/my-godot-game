extends RefCounted
class_name Memory

# ============================================================
# ПАМЯТЬ ПАРТИЙ И НАСЛЕДИЕ
# Хранит историю всех партий, учится на ошибках,
# формирует наследие между партиями
# Вдохновлён Hades, Gloomhaven Legacy, Pandemic Legacy
# ============================================================

const SAVE_PATH: String = "user://praroditel_memory.json"
const LEGACY_PATH: String = "user://praroditel_legacy.json"

# ============================================================
# СТРУКТУРА ПАМЯТИ
# ============================================================
var _party_memory: Dictionary = {}  # Память текущей партии
var _legacy_data: Dictionary = {}   # Наследие между партиями

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _init() -> void:
	load_from_file()
	load_legacy()

# ============================================================
# ПАМЯТЬ ТЕКУЩЕЙ ПАРТИИ
# ============================================================

# Записать действие Прародителя
func record_action(action: Dictionary, world_data: Dictionary) -> void:
	var action_id: String = str(action.get("id", "unknown"))
	var action_type: String = str(action.get("type", "EVENT"))
	
	if not _party_memory.has("actions"):
		_party_memory["actions"] = []
	
	var action_record: Dictionary = {
		"id": action_id,
		"type": action_type,
		"description": str(action.get("description", "")),
		"round": int(world_data.get("round_count", 1)),
		"biome": str(world_data.get("active_biome", "overworld")),
		"timestamp": Time.get_unix_time_from_system()
	}
	
	(_party_memory["actions"] as Array).append(action_record)
	
	# Обновляем статистику
	_update_action_stats(action_type)

# Обновить статистику действий
func _update_action_stats(action_type: String) -> void:
	if not _party_memory.has("stats"):
		_party_memory["stats"] = {
			"total_actions": 0,
			"quests_created": 0,
			"mobs_spawned": 0,
			"events_triggered": 0,
			"scenes_created": 0
		}
	
	var stats: Dictionary = _party_memory["stats"]
	stats["total_actions"] = int(stats.get("total_actions", 0)) + 1
	
	match action_type:
		"QUEST":
			stats["quests_created"] = int(stats.get("quests_created", 0)) + 1
		"MOB":
			stats["mobs_spawned"] = int(stats.get("mobs_spawned", 0)) + 1
		"EVENT":
			stats["events_triggered"] = int(stats.get("events_triggered", 0)) + 1
		"SCENE":
			stats["scenes_created"] = int(stats.get("scenes_created", 0)) + 1

# Записать результат действия (успех/провал)
func record_outcome(action_id: String, success: bool, outcome_data: Dictionary = {}) -> void:
	if not _party_memory.has("outcomes"):
		_party_memory["outcomes"] = {}
	
	_party_memory["outcomes"][action_id] = {
		"success": success,
		"data": outcome_data,
		"timestamp": Time.get_unix_time_from_system()
	}

# Получить успешные действия
func get_successful_actions() -> Array:
	var actions: Array = _party_memory.get("actions", [])
	var successful: Array = []
	var outcomes: Dictionary = _party_memory.get("outcomes", {})
	
	for action: Dictionary in actions:
		var action_id: String = str(action.get("id", ""))
		if outcomes.has(action_id):
			var outcome: Dictionary = outcomes[action_id]
			if bool(outcome.get("success", false)):
				successful.append(action)
	
	return successful

# Получить проваленные действия
func get_failed_actions() -> Array:
	var actions: Array = _party_memory.get("actions", [])
	var failed: Array = []
	var outcomes: Dictionary = _party_memory.get("outcomes", {})
	
	for action: Dictionary in actions:
		var action_id: String = str(action.get("id", ""))
		if outcomes.has(action_id):
			var outcome: Dictionary = outcomes[action_id]
			if not bool(outcome.get("success", true)):
				failed.append(action)
	
	return failed

# ============================================================
# НАСЛЕДИЕ МЕЖДУ ПАРТИЯМИ
# ============================================================

# Записать завершение партии
func record_party_completion(party_data: Dictionary) -> void:
	if not _legacy_data.has("parties"):
		_legacy_data["parties"] = []
	
	var party_record: Dictionary = {
		"completion_date": Time.get_datetime_string_from_system(),
		"winner": str(party_data.get("winner", "")),
		"total_rounds": int(party_data.get("total_rounds", 0)),
		"total_xp": int(party_data.get("total_xp", 0)),
		"bosses_killed": int(party_data.get("bosses_killed", 0)),
		"deaths": int(party_data.get("deaths", 0)),
		"biomes_visited": party_data.get("biomes_visited", []),
		"mobs_killed": party_data.get("mobs_killed", {}),
		"items_crafted": int(party_data.get("items_crafted", 0))
	}
	
	(_legacy_data["parties"] as Array).append(party_record)
	
	# Обновляем глобальную статистику
	_update_legacy_stats(party_record)
	
	save_legacy()

# Обновить глобальную статистику наследия
func _update_legacy_stats(party_record: Dictionary) -> void:
	if not _legacy_data.has("global_stats"):
		_legacy_data["global_stats"] = {
			"total_parties": 0,
			"total_wins": 0,
			"total_deaths": 0,
			"total_bosses_killed": 0,
			"total_xp_earned": 0,
			"most_killed_mob": "",
			"most_visited_biome": ""
		}
	
	var stats: Dictionary = _legacy_data["global_stats"]
	stats["total_parties"] = int(stats.get("total_parties", 0)) + 1
	stats["total_wins"] = int(stats.get("total_wins", 0)) + (1 if int(party_record.get("total_xp", 0)) >= 50 else 0)
	stats["total_deaths"] = int(stats.get("total_deaths", 0)) + int(party_record.get("deaths", 0))
	stats["total_bosses_killed"] = int(stats.get("total_bosses_killed", 0)) + int(party_record.get("bosses_killed", 0))
	stats["total_xp_earned"] = int(stats.get("total_xp_earned", 0)) + int(party_record.get("total_xp", 0))
	
	# Обновляем самых убитых мобов
	var mobs_killed: Dictionary = party_record.get("mobs_killed", {})
	for mob_name: String in mobs_killed.keys():
		var count: int = int(mobs_killed[mob_name])
		var current_max: int = int(stats.get("most_killed_mob_count", 0))
		if count > current_max:
			stats["most_killed_mob"] = mob_name
			stats["most_killed_mob_count"] = count
	
	# Обновляем самые посещаемые биомы
	var biomes_visited: Array = party_record.get("biomes_visited", [])
	for biome: String in biomes_visited:
		if not stats.has("biome_counts"):
			stats["biome_counts"] = {}
		var biome_counts: Dictionary = stats["biome_counts"]
		biome_counts[biome] = int(biome_counts.get(biome, 0)) + 1

# Получить бонусы наследия для новой партии
func get_legacy_bonuses() -> Dictionary:
	var bonuses: Dictionary = {
		"starting_xp": 0,
		"starting_hp_bonus": 0,
		"unlocked_classes": [],
		"unlocked_artifacts": [],
		"world_modifiers": {}
	}
	
	var stats: Dictionary = _legacy_data.get("global_stats", {})
	var total_xp: int = int(stats.get("total_xp_earned", 0))
	var total_parties: int = int(stats.get("total_parties", 0))
	var total_wins: int = int(stats.get("total_wins", 0))
	
	# Бонус XP за прошлые победы
	bonuses["starting_xp"] = total_wins * 1
	
	# Штраф HP за старение (каждая партия = -1 HP)
	bonuses["starting_hp_bonus"] = -total_parties
	
	# Разблокировка классов (каждые 100 XP = новый класс)
	var unlocked_count: int = int(float(total_xp) / 100.0)
	var all_classes: Array = [
		"Воин", "Разбойник", "Лучник", "Чародей",
		"Некромант", "Друид", "Кузнец", "Алхимик",
		"Паладин", "Охотник на Теней", "Монах", "Инженер"
	]
	for i: int in range(mini(unlocked_count, all_classes.size())):
		bonuses["unlocked_classes"].append(all_classes[i])
	
	# Разблокировка артефактов (за убийство боссов)
	var bosses_killed: int = int(stats.get("total_bosses_killed", 0))
	if bosses_killed >= 1:
		bonuses["unlocked_artifacts"].append("TOTEM_OF_UNDYING")
	if bosses_killed >= 3:
		bonuses["unlocked_artifacts"].append("ELYTRA")
	if bosses_killed >= 5:
		bonuses["unlocked_artifacts"].append("DRAGON_EGG")
	
	# Модификаторы мира (мир "помнит" прошлые события)
	var parties: Array = _legacy_data.get("parties", [])
	if not parties.is_empty():
		var last_party: Dictionary = parties.back()
		var mobs_killed: Dictionary = last_party.get("mobs_killed", {})
		
		# Если убили много Криперов → Криперы +1 ATK
		if int(mobs_killed.get("Крипер", 0)) >= 5:
			bonuses["world_modifiers"]["creeper_atk_bonus"] = 1
		
		# Если часто были в болоте → Болото -1 SPD вместо -2
		var biomes_visited: Array = last_party.get("biomes_visited", [])
		var swamp_visits: int = 0
		for biome: String in biomes_visited:
			if biome == "swamp":
				swamp_visits += 1
		if swamp_visits >= 3:
			bonuses["world_modifiers"]["swamp_spd_penalty"] = -1
	
	return bonuses

# ============================================================
# СОХРАНЕНИЕ И ЗАГРУЗКА
# ============================================================

func save_to_file() -> void:
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if is_instance_valid(file):
		file.store_string(JSON.stringify(_party_memory, "\t"))
		
func load_from_file() -> Dictionary: # <-- Убедись, что тип возврата Dictionary
	if not FileAccess.file_exists(SAVE_PATH):
		return {} # <-- ДОБАВЛЕНО
	
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not is_instance_valid(file):
		return {} # <-- ДОБАВЛЕНО
		
	var json: JSON = JSON.new()
	var result: Error = json.parse(file.get_as_text())
	if result == OK and json.data is Dictionary:
		return json.data as Dictionary
		
	return {} # <-- ДОБАВЛЕНО (гарантия возврата словаря)

func save_legacy() -> void:
	var file: FileAccess = FileAccess.open(LEGACY_PATH, FileAccess.WRITE)
	if is_instance_valid(file):
		file.store_string(JSON.stringify(_legacy_data, "\t"))

func load_legacy() -> void:
	if not FileAccess.file_exists(LEGACY_PATH):
		return
	var file: FileAccess = FileAccess.open(LEGACY_PATH, FileAccess.READ)
	if is_instance_valid(file):
		var json: JSON = JSON.new()
		var result: Error = json.parse(file.get_as_text())
		if result == OK and json.data is Dictionary:
			_legacy_data = json.data as Dictionary

# ============================================================
# ОЧИСТКА ПАМЯТИ ПАРТИИ
# ============================================================

func clear_party_memory() -> void:
	_party_memory.clear()
	save_to_file()

# ============================================================
# ПУБЛИЧНЫЕ МЕТОДЫ
# ============================================================

func get_party_memory() -> Dictionary:
	return _party_memory

func get_legacy_data() -> Dictionary:
	return _legacy_data

func get_total_parties() -> int:
	return int(_legacy_data.get("global_stats", {}).get("total_parties", 0))

func get_total_wins() -> int:
	return int(_legacy_data.get("global_stats", {}).get("total_wins", 0))
