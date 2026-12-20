extends Node

# ============================================================
# СИСТЕМА ФРАКЦИЙ И СИНЕРГИЙ
# Плохая История Игроков v8.7
# TFT-стиль: чем больше мобов одной фракции на арене, тем сильнее бонус.
# Работает как в бою, так и в глобальном мире.
# ============================================================

# ============================================================
# СИГНАЛЫ
# ============================================================
signal synergy_activated(faction: String, level: int, bonus_description: String)
signal synergy_deactivated(faction: String, level: int)
signal faction_count_changed(faction: String, new_count: int)

# ============================================================
# ФРАКЦИИ
# ============================================================
const FACTIONS: Array[String] = [
	"undead",        # Нежить
	"arthropod",     # Членистоногие
	"ender",         # Эндер
	"nether",        # Адская
	"ancient",       # Древние
	"peaceful",      # Мирные
	"bandit"         # Поборники
]

# ============================================================
# ТАБЛИЦА СИНЕРГИЙ (TFT-стиль)
# ============================================================
const FACTION_SYNERGIES: Dictionary = {
	"undead": {
		3: {"level": 1, "description": "+10% урона всем нежитям", "stat": "atk", "multiplier": 1.1},
		5: {"level": 2, "description": "+20% урона + воскрешение 1 нежити при смерти", "stat": "atk", "multiplier": 1.2, "special": "resurrect"},
		7: {"level": 3, "description": "+30% урона + воскрешение + вампиризм 15%", "stat": "atk", "multiplier": 1.3, "special": "vampirism"}
	},
	"arthropod": {
		2: {"level": 1, "description": "+15% к скорости атаки", "stat": "spd", "multiplier": 1.15},
		4: {"level": 2, "description": "+30% скорости + яд при атаке", "stat": "spd", "multiplier": 1.3, "special": "poison"},
		6: {"level": 3, "description": "+45% скорости + яд + шанс парализовать", "stat": "spd", "multiplier": 1.45, "special": "paralyze"}
	},
	"ender": {
		2: {"level": 1, "description": "+1 к уклонению", "stat": "dodge", "bonus": 1},
		4: {"level": 2, "description": "+2 к уклонению + телепортация при HP < 30%", "stat": "dodge", "bonus": 2, "special": "teleport_low_hp"},
		6: {"level": 3, "description": "+3 к уклонению + телепортация + кража предмета", "stat": "dodge", "bonus": 3, "special": "steal_item"}
	},
	"nether": {
		3: {"level": 1, "description": "+15% к урону от статусов", "stat": "status_damage", "multiplier": 1.15},
		5: {"level": 2, "description": "+30% к урону от статусов + поджог при атаке", "stat": "status_damage", "multiplier": 1.3, "special": "ignite"},
		7: {"level": 3, "description": "+45% к урону + поджог + иммунитет к оглушению", "stat": "status_damage", "multiplier": 1.45, "special": "stun_immune"}
	},
	"ancient": {
		1: {"level": 1, "description": "+20% ко всем статам", "stat": "all", "multiplier": 1.2},
		2: {"level": 2, "description": "+40% ко всем статам + аура страха", "stat": "all", "multiplier": 1.4, "special": "fear_aura"},
		3: {"level": 3, "description": "+60% ко всем статам + аура страха + регенерация", "stat": "all", "multiplier": 1.6, "special": "regeneration"}
	},
	"peaceful": {
		2: {"level": 1, "description": "+1 сытость за ход", "stat": "satiety", "bonus": 1},
		4: {"level": 2, "description": "+2 сытости + лечение союзников 2 HP/ход", "stat": "satiety", "bonus": 2, "special": "heal_ally"},
		6: {"level": 3, "description": "+3 сытости + лечение + иммунитет к яду и проклятию", "stat": "satiety", "bonus": 3, "special": "poison_curse_immune"}
	},
	"bandit": {
		3: {"level": 1, "description": "+1 ATK всем поборникам", "stat": "atk", "bonus": 1},
		5: {"level": 2, "description": "+2 ATK + шанс украсть ресурс при убийстве", "stat": "atk", "bonus": 2, "special": "steal_on_kill"},
		7: {"level": 3, "description": "+3 ATK + кража + первый ход +2 ATK (засада)", "stat": "atk", "bonus": 3, "special": "ambush"}
	}
}

# Специальные атаки фракций (уровень 2+)
const FACTION_SPECIAL_ATTACKS: Dictionary = {
	"undead": {"name": "Волна смерти", "damage": 2, "cooldown": 4, "description": "Все нежити наносят 2 урона всем врагам"},
	"arthropod": {"name": "Паутина", "effect": "slow", "cooldown": 3, "description": "Замедляет всех врагов на 2 хода"},
	"ender": {"name": "Взгляд пустоты", "effect": "perception_debuff", "cooldown": 4, "description": "-2 PERCEPTION всем врагам на 3 хода"},
	"nether": {"name": "Адское пламя", "effect": "fire_zone", "cooldown": 5, "description": "Создаёт зону огня на 3 тайла"},
	"ancient": {"name": "Проклятие", "effect": "all_debuff", "cooldown": 5, "description": "-2 ко всем статам всем врагам на 3 хода"},
	"peaceful": {"name": "Стадо", "effect": "def_buff", "cooldown": 4, "description": "+2 DEF всем мирным на 3 хода"},
	"bandit": {"name": "Окружение", "effect": "surround_damage", "cooldown": 3, "description": "Если цель окружена с 3 сторон — урон ×2"}
}

# ============================================================
# НАСТРОЙКИ В ИНСПЕКТОРЕ
# ============================================================
@export_group("⚙️ Общие")
@export var check_interval: int = 1  # ходов между проверками синергий
@export var notify_on_activation: bool = true
@export var notify_on_deactivation: bool = true

# ============================================================
# ВНУТРЕННИЕ ПЕРЕМЕННЫЕ
# ============================================================
var faction_counts: Dictionary = {}  # {faction: count}
var active_synergies: Dictionary = {}  # {faction: {"level": int, "data": Dictionary}}
var special_attack_cooldowns: Dictionary = {}  # {faction: turns_remaining}

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	# Инициализируем счётчики
	for faction in FACTIONS:
		faction_counts[faction] = 0
		special_attack_cooldowns[faction] = 0
	
	print("✅ FactionSystem инициализирован")
	print("📊 Загружено синергий: %d фракций" % FACTIONS.size())

# ============================================================
# ПОДСЧЁТ ФРАКЦИЙ
# ============================================================

func count_factions(units: Array[Node]) -> Dictionary:
	"""Подсчитывает количество юнитов каждой фракции."""
	# Сбрасываем счётчики
	for faction in FACTIONS:
		faction_counts[faction] = 0
	
	# Считаем
	for unit in units:
		if not is_instance_valid(unit):
			continue
		
		var faction: String = _get_unit_faction(unit)
		if faction != "" and faction in faction_counts:
			faction_counts[faction] += 1
	
	# Эмитим сигналы об изменениях
	for faction in FACTIONS:
		faction_count_changed.emit(faction, faction_counts[faction])
	
	return faction_counts.duplicate()

func get_faction_count(faction: String) -> int:
	"""Возвращает количество юнитов фракции."""
	return faction_counts.get(faction, 0)

func get_all_counts() -> Dictionary:
	"""Возвращает все счётчики."""
	return faction_counts.duplicate()

# ============================================================
# ПРОВЕРКА СИНЕРГИЙ
# ============================================================

func check_synergies() -> Dictionary:
	"""Проверяет и активирует синергии на основе текущих счётчиков."""
	var activated: Array[Dictionary] = []
	var deactivated: Array[String] = []
	
	for faction in FACTIONS:
		var count: int = faction_counts.get(faction, 0)
		var synergies: Dictionary = FACTION_SYNERGIES.get(faction, {})
		
		# Находим максимальный активный уровень
		var best_level: int = 0
		var best_data: Dictionary = {}
		
		# Сортируем пороги по убыванию и берём первый подходящий
		var thresholds: Array[int] = []
		for threshold in synergies.keys():
			thresholds.append(int(threshold))
		thresholds.sort()
		thresholds.reverse()
		
		for threshold in thresholds:
			if count >= threshold:
				best_level = int(threshold)
				best_data = synergies[threshold]
				break
		
		# Проверяем, изменился ли уровень
		var current_active: Dictionary = active_synergies.get(faction, {})
		var current_level: int = current_active.get("level", 0)
		
		if best_level > current_level:
			# Синергия активирована или улучшена
			active_synergies[faction] = {"level": best_level, "data": best_data}
			activated.append({"faction": faction, "level": best_level, "data": best_data})
			if notify_on_activation:
				synergy_activated.emit(faction, best_level, best_data.get("description", ""))
		elif best_level < current_level:
			# Синергия деактивирована или понижена
			if current_level > 0:
				deactivated.append(faction)
				if notify_on_deactivation:
					synergy_deactivated.emit(faction, current_level)
			if best_level > 0:
				active_synergies[faction] = {"level": best_level, "data": best_data}
			else:
				active_synergies.erase(faction)
	
	return {"activated": activated, "deactivated": deactivated}

func get_active_synergies() -> Dictionary:
	"""Возвращает все активные синергии."""
	return active_synergies.duplicate()

func is_synergy_active(faction: String) -> bool:
	"""Проверяет, активна ли синергия фракции."""
	return faction in active_synergies

func get_synergy_level(faction: String) -> int:
	"""Возвращает уровень синергии фракции (0 если не активна)."""
	if faction in active_synergies:
		return active_synergies[faction]["level"]
	return 0

func get_synergy_data(faction: String) -> Dictionary:
	"""Возвращает данные синергии фракции."""
	if faction in active_synergies:
		return active_synergies[faction]["data"]
	return {}

# ============================================================
# ПРИМЕНЕНИЕ БОНУСОВ
# ============================================================

func apply_synergy_bonus(unit: Node, faction: String) -> Dictionary:
	"""Применяет бонус синергии к юниту. Возвращает применённые бонусы."""
	if not is_synergy_active(faction):
		return {}
	
	var data: Dictionary = get_synergy_data(faction)
	var applied: Dictionary = {}
	
	var stat: String = data.get("stat", "")
	var multiplier: float = data.get("multiplier", 1.0)
	var bonus: int = data.get("bonus", 0)
	
	match stat:
		"atk":
			if unit.has_method("get_stat") and unit.has_method("set_stat"):
				var current_atk: int = unit.call("get_stat", "atk", 0)
				var new_atk: int = int(current_atk * multiplier) + bonus
				unit.call("set_stat", "atk", new_atk)
				applied["atk"] = new_atk
		"spd":
			if unit.has_method("get_stat") and unit.has_method("set_stat"):
				var current_spd: int = unit.call("get_stat", "spd", 0)
				var new_spd: int = int(current_spd * multiplier) + bonus
				unit.call("set_stat", "spd", new_spd)
				applied["spd"] = new_spd
		"dodge":
			if unit.has_method("get_stat") and unit.has_method("set_stat"):
				var current_dodge: int = unit.call("get_stat", "dodge", 0)
				unit.call("set_stat", "dodge", current_dodge + bonus)
				applied["dodge"] = current_dodge + bonus
		"all":
			# Применяем ко всем статам
			for s in ["atk", "def", "spd", "hp"]:
				if unit.has_method("get_stat") and unit.has_method("set_stat"):
					var current: int = unit.call("get_stat", s, 0)
					unit.call("set_stat", s, int(current * multiplier))
					applied[s] = int(current * multiplier)
		"satiety":
			applied["satiety_per_turn"] = bonus
		"status_damage":
			applied["status_damage_multiplier"] = multiplier
	
	# Специальные эффекты
	var special: String = data.get("special", "")
	if special != "":
		applied["special"] = special
	
	return applied

# ============================================================
# СПЕЦИАЛЬНЫЕ АТАКИ ФРАКЦИЙ
# ============================================================

func can_use_special_attack(faction: String) -> bool:
	"""Проверяет, можно ли использовать специальную атаку фракции."""
	if not is_synergy_active(faction):
		return false
	if get_synergy_level(faction) < 2:
		return false
	return special_attack_cooldowns.get(faction, 0) <= 0

func use_special_attack(faction: String) -> Dictionary:
	"""Использует специальную атаку фракции. Возвращает данные атаки."""
	if not can_use_special_attack(faction):
		return {}
	
	var attack_data: Dictionary = FACTION_SPECIAL_ATTACKS.get(faction, {})
	if attack_data.is_empty():
		return {}
	
	# Устанавливаем кулдаун
	special_attack_cooldowns[faction] = attack_data.get("cooldown", 3)
	
	return attack_data

func process_cooldowns() -> void:
	"""Уменьшает кулдауны специальных атак."""
	for faction in special_attack_cooldowns.keys():
		if special_attack_cooldowns[faction] > 0:
			special_attack_cooldowns[faction] -= 1

func get_special_attack_data(faction: String) -> Dictionary:
	"""Возвращает данные специальной атаки фракции."""
	return FACTION_SPECIAL_ATTACKS.get(faction, {})

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# ============================================================

func _get_unit_faction(unit: Node) -> String:
	"""Получает фракцию юнита."""
	if unit.has_method("get_faction"):
		var result = unit.call("get_faction")
		return str(result) if result != null else ""
	if "faction" in unit:
		return str(unit.get("faction"))
	return ""

func reset_all() -> void:
	"""Сбрасывает все синергии и счётчики."""
	for faction in FACTIONS:
		faction_counts[faction] = 0
		special_attack_cooldowns[faction] = 0
	active_synergies.clear()
