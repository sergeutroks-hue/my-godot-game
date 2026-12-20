class_name MobData
extends Resource
# ============================================================
# ДАННЫЕ МОБА
# Плохая История Игроков v8.7 "Эпоха Веры"
# ============================================================

# ============================================================
# ENUMS (ВЕРНУЛИ ДЛЯ СОВМЕСТИМОСТИ)
# ============================================================
enum SpecialAbility {
	NONE,
	EXPLODE,
	TELEPORT,
	SHOOT,
	POISON,
	SUMMON,
	REGENERATE,
	FIREBALL,
	FREEZE,
	LIGHTNING,
	HEAL,
	BERSERK,
	SHIELD,
	INVISIBILITY,
	FLY,
	BURROW,
	SPLIT,
	CURSE,
	DRAIN,
	REFLECT,
	SPIDER_CLIMB,     
	KNOCKBACK,         
	SUMMON_MINIONS
}

# Фракции мобов
enum MobFaction {
	PEACEFUL,   # Мирные (корова, свинья)
	NEUTRAL,    # Нейтральные (паук, эндермен)
	HOSTILE,    # Враждебные (зомби, скелет)
	BOSS        # Боссы
}

# Стадии веры
enum FaithStage {
	NONE,           # 0: Обычный
	BLESSED,        # 1: Благословлённый
	NOVICE,         # 2: Послушник
	BELIEVER,       # 3: Верующий
	ZEALOT,         # 4: Ревностный
	FANATIC,        # 5: Фанатик
	PROPHET,        # 6: Пророк
	APOSTLE,        # 7: Апостол
	BELIEVER_BOSS   # 8: Верующий босс
}

# ============================================================
# ЭКСПОРТИРУЕМЫЕ ПОЛЯ (УЛУЧШЕННЫЙ ИНСПЕКТОР)
# ============================================================

@export_group("👹 Основное")
@export var mob_name: String = ""
@export var faction: MobFaction = MobFaction.HOSTILE
@export_multiline var description: String = ""
@export var icon: Texture2D = null

@export_group("⚔️ Характеристики")
@export_range(1, 500) var max_hp: int = 10
@export_range(0, 50) var atk: int = 2
@export_range(0, 30) var defense: int = 0
@export_range(1, 10) var spd: int = 2
@export_range(1, 200) var xp_reward: int = 5

@export_group("🎭 Тип и статусы")
@export var is_elite: bool = false
@export var is_boss: bool = false
@export var preferred_biome: String = ""

@export_group("🎁 Лут")
@export var loot_table: Resource = null
@export var best_loot: Resource = null
@export_range(0.0, 1.0, 0.05) var best_loot_chance: float = 0.4
@export var best_loot_dropped: bool = false

@export_group("🔄 Воскрешение (только боссы)")
@export_range(0, 50) var revival_timer: int = 0
@export_range(0, 10) var revival_count: int = 0

@export_group("🙏 Система Веры")
@export_range(0.0, 1.0, 0.05) var faith_affinity: float = 0.2
@export var can_receive_backstory: bool = true
@export var faith_stage: FaithStage = FaithStage.NONE
@export_range(0, 100) var blessings_count: int = 0
@export_range(0, 1000) var survived_turns: int = 0
@export_range(0, 1000) var kills: int = 0
@export var is_believer: bool = false
@export var is_prophet: bool = false
@export var is_believer_boss: bool = false
@export var believer_boss_name: String = ""
@export var home_biome: String = ""

@export_group("✨ Способности")
@export var ability: SpecialAbility = SpecialAbility.NONE
@export_multiline var ability_description: String = ""
@export_range(0, 20) var ability_cooldown: int = 0

@export_group("🌿 Экосистема")
@export var behavior_pattern: int = 3
@export_range(1, 5) var atk_range: int = 1
@export var home_tile: Vector2i = Vector2i(-1, -1)
@export var faction_string: String = ""

@export_group("💎 Уникальные предметы")
@export var unique_item: UniqueItemData = null
@export var can_receive_unique_item: bool = false

@export_group("⚔️ Способности от количества (TFT)")
@export var abilities_by_count: Array[Dictionary] = []

@export_group("🧬 Мутации и вестники")
@export var is_herald: bool = false
@export var can_mutate: bool = false
@export var is_mutated: bool = false
@export var mutation_effects: Array[Dictionary] = []

# ============================================================
# МЕТОДЫ
# ============================================================
func get_display_name() -> String:
	if is_believer_boss and not believer_boss_name.is_empty():
		return believer_boss_name
	if mob_name.is_empty():
		return "Неизвестный моб"
	return mob_name

func get_faction_name() -> String:
	match faction:
		MobFaction.PEACEFUL: return "Мирный"
		MobFaction.NEUTRAL: return "Нейтральный"
		MobFaction.HOSTILE: return "Враждебный"
		MobFaction.BOSS: return "Босс"
		_: return "???"

func get_faith_stage_name() -> String:
	match faith_stage:
		FaithStage.NONE: return "Обычный"
		FaithStage.BLESSED: return "Благословлённый"
		FaithStage.NOVICE: return "Послушник"
		FaithStage.BELIEVER: return "Верующий"
		FaithStage.ZEALOT: return "Ревностный"
		FaithStage.FANATIC: return "Фанатик"
		FaithStage.PROPHET: return "Пророк"
		FaithStage.APOSTLE: return "Апостол"
		FaithStage.BELIEVER_BOSS: return "Верующий босс"
		_: return "???"

func get_faith_income_per_round() -> int:
	match faith_stage:
		FaithStage.NONE: return 0
		FaithStage.BLESSED, FaithStage.NOVICE: return 1
		FaithStage.BELIEVER: return 2
		FaithStage.ZEALOT: return 3
		FaithStage.FANATIC: return 4
		FaithStage.PROPHET: return 5
		FaithStage.APOSTLE: return 7
		FaithStage.BELIEVER_BOSS: return 10
		_: return 0

func can_become_believer_boss() -> bool:
	return (
		faith_stage >= FaithStage.ZEALOT and
		(kills >= 5) and
		survived_turns >= 15 and
		not is_believer_boss
	)

func take_damage(amount: int) -> int:
	var actual_damage: int = max(1, amount - defense)
	max_hp -= actual_damage
	return actual_damage

func is_dead() -> bool:
	return max_hp <= 0

func heal(amount: int) -> void:
	max_hp += amount

# ============================================================
# МЕТОДЫ ДЛЯ ЭКОСИСТЕМЫ
# ============================================================

func get_faction_string() -> String:
	"""Возвращает строковую фракцию для EcosystemSystem."""
	# Если задана явно — используем её
	if faction_string != "":
		return faction_string
	
	# Иначе конвертируем из enum
	match faction:
		MobFaction.PEACEFUL: return "peaceful"
		MobFaction.NEUTRAL: return "neutral"
		MobFaction.HOSTILE:
			# Определяем по имени
			if mob_name.to_lower() in ["зомби", "скелет", "ведьма", "варден", "скелет-иссушитель"]:
				return "undead"
			elif mob_name.to_lower() in ["паук", "пчела"]:
				return "arthropod"
			elif mob_name.to_lower() in ["странник края", "эндермен"]:
				return "ender"
			elif mob_name.to_lower() in ["ифрит", "гаст", "пиглин"]:
				return "nether"
			elif mob_name.to_lower() in ["хранитель", "иссушитель", "древний страж"]:
				return "ancient"
			elif mob_name.to_lower() in ["разбойник", "бандит"]:
				return "bandit"
			return "hostile"
		MobFaction.BOSS: return "ancient"
		_: return "neutral"

func get_behavior() -> int:
	"""Возвращает поведенческий паттерн."""
	return behavior_pattern

func set_behavior(pattern: int) -> void:
	"""Устанавливает поведенческий паттерн."""
	behavior_pattern = pattern

func get_power() -> float:
	"""Возвращает силу моба (для сравнения в EcosystemSystem)."""
	return float(atk + defense + spd + max_hp / 5.0)

func get_hunger() -> float:
	"""Возвращает уровень голода (0-1). Для мирных — всегда 0.5."""
	if faction == MobFaction.PEACEFUL:
		return 0.2  # Мирные почти не охотятся
	if faction == MobFaction.HOSTILE:
		return 0.8  # Враждебные голодные
	return 0.5

func get_home() -> Vector2i:
	"""Возвращает домашний тайл."""
	return home_tile

func set_home(tile: Vector2i) -> void:
	"""Устанавливает домашний тайл."""
	home_tile = tile

func get_atk_range() -> int:
	"""Возвращает дальность атаки."""
	return atk_range

func get_abilities_by_count() -> Array[Dictionary]:
	"""Возвращает способности от количества мобов на арене."""
	return abilities_by_count

func get_ability_for_count(count: int) -> Dictionary:
	"""Возвращает лучшую способность для данного количества мобов."""
	var best: Dictionary = {}
	for ability_info in abilities_by_count:
		if int(ability_info.get("count", 0)) <= count:
			if best.is_empty() or int(ability_info.get("count", 0)) > int(best.get("count", 0)):
				best = ability_info
	return best

func receive_unique_item(item: UniqueItemData) -> void:
	"""Моб получает уникальный предмет."""
	if not can_receive_unique_item:
		return
	unique_item = item
	# Обновляем статы от предмета
	if item != null:
		atk += item.atk_bonus
		defense += item.def_bonus
		spd += item.spd_bonus
		max_hp += item.hp_bonus
	print("🎁 %s получил предмет: %s" % [mob_name, item.get_display_name()])

func mutate() -> void:
	"""Мутация моба (только для вестников)."""
	if not can_mutate or is_mutated:
		return
	
	is_mutated = true
	
	# Случайные изменения
	var stats: Array[String] = ["atk", "defense", "spd", "max_hp"]
	var buffed_stat: String = stats[randi() % stats.size()]
	var nerfed_stat: String = stats[randi() % stats.size()]
	
	while nerfed_stat == buffed_stat:
		nerfed_stat = stats[randi() % stats.size()]
	
	# +50% к buffed, -25% к nerfed
	match buffed_stat:
		"atk": atk = int(atk * 1.5)
		"defense": defense = int(defense * 1.5)
		"spd": spd = int(spd * 1.5)
		"max_hp": max_hp = int(max_hp * 1.5)
	
	match nerfed_stat:
		"atk": atk = int(atk * 0.75)
		"defense": defense = int(defense * 0.75)
		"spd": spd = int(spd * 0.75)
		"max_hp": max_hp = int(max_hp * 0.75)
	
	mutation_effects.append({
		"buffed": buffed_stat,
		"nerfed": nerfed_stat,
		"turn": 0
	})
	
	print("🧬 %s мутировал! +%s, -%s" % [mob_name, buffed_stat, nerfed_stat])

func reset_revival_timer() -> void:
	if is_boss and not best_loot_dropped:
		revival_timer = randi_range(4, 15)
		revival_count += 1
		# Усиление при воскрешении
		max_hp += 2 * revival_count
		atk += 1 * revival_count
