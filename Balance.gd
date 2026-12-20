extends RefCounted
class_name Balance

# ============================================================
# БАЛАНС И СИНЕРГИИ
# ============================================================

const SYNERGIES: Dictionary = {
	"FIRE_OIL": {
		"name": "Огонь + Масло",
		"description": "Взрыв: +3 урона всем на соседних клетках",
		"items": ["FIRE_ASPECT", "OIL_BARREL"],
		"effect": "explosion",
		"value": 3
	},
	"POISON_REGEN": {
		"name": "Яд + Регенерация",
		"description": "Отравление усиливается: -2 HP/ход вместо -1",
		"items": ["POISON", "REGENERATION"],
		"effect": "enhanced_poison",
		"value": 2
	},
	"GOLD_PIGLIN": {
		"name": "Золото + Пиглин",
		"description": "Пиглины не атакуют игрока с золотом",
		"items": ["GOLD_ORE", "PIGLIN_NEUTRAL"],
		"effect": "neutral",
		"value": 1
	},
	"WATER_BLAZE": {
		"name": "Вода + Ифрит",
		"description": "Ифрит получает x2 урона от воды",
		"items": ["WATER_BUCKET", "BLAZE_WEAKNESS"],
		"effect": "double_damage",
		"value": 2
	},
	"DIAMOND_IRON": {
		"name": "Алмаз + Железо",
		"description": "Броня получает +1 прочность",
		"items": ["DIAMOND_ORE", "IRON_ORE"],
		"effect": "durability",
		"value": 1
	},
	"REDSTONE_GOLD": {
		"name": "Редстоун + Золото",
		"description": "SPD +1 на 3 хода",
		"items": ["REDSTONE", "GOLD_ORE"],
		"effect": "speed_boost",
		"value": 1
	},
	"COAL_WOOD": {
		"name": "Уголь + Дерево",
		"description": "Костёр: Тепло на 5 ходов",
		"items": ["COAL", "WOOD"],
		"effect": "warmth",
		"value": 5
	},
	"WHEAT_WATER": {
		"name": "Пшеница + Вода",
		"description": "Хлеб: +4 HP",
		"items": ["WHEAT", "WATER_BUCKET"],
		"effect": "food",
		"value": 4
	}
}

# ============================================================
# ПОИСК СИНЕРГИЙ В ИНВЕНТАРЕ
# ============================================================
func find_synergies(inventory: Dictionary) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	
	for synergy_key: Variant in SYNERGIES.keys():
		var synergy: Dictionary = SYNERGIES[synergy_key]
		var items: Array = synergy.get("items", [])
		
		var has_all: bool = true
		for item_id: Variant in items:
			# ✅ ИСПРАВЛЕНО: используем "in" вместо get(key, default)
			var count: int = int(inventory[item_id]) if item_id in inventory else 0
			if count <= 0:
				has_all = false
				break
		
		if has_all:
			found.append({
				"key": str(synergy_key),
				"name": str(synergy.get("name", "")),
				"description": str(synergy.get("description", "")),
				"effect": str(synergy.get("effect", "")),
				"value": int(synergy.get("value", 0))
			})
	
	return found

# ============================================================
# АНАЛИЗ СИЛЫ ПАРТИИ
# ============================================================
func analyze_party_strength(pawns: Array) -> Dictionary:
	if pawns.is_empty():
		return {
			"rating": 0.0,
			"tier": "NONE",
			"advice": "Нет игроков."
		}
	
	var total_hp_ratio: float = 0.0
	var total_xp: int = 0
	var has_iron_armor: bool = false
	var has_diamond_weapon: bool = false
	var has_artifact: bool = false
	var bosses_killed: int = 0
	
	for pawn_variant: Variant in pawns:
		var pawn: Node = pawn_variant
		if not is_instance_valid(pawn):
			continue
		
		# ✅ ИСПРАВЛЕНО: прямое обращение к свойствам Node
		var current_hp: int = int(pawn.get("current_hp")) if "current_hp" in pawn else 0
		var max_hp: int = 10
		if "data" in pawn and is_instance_valid(pawn.get("data")):
			var data = pawn.get("data")
			if "max_hp" in data:
				max_hp = int(data.max_hp)
		
		var hp_ratio: float = 0.0
		if max_hp > 0:
			hp_ratio = float(current_hp) / float(max_hp)
		total_hp_ratio += hp_ratio
		
		# ✅ ИСПРАВЛЕНО: прямое обращение
		var xp_val: int = int(pawn.get("xp")) if "xp" in pawn else 0
		total_xp += xp_val
		
		# Экипировка
		var items: Array = pawn.get("items") if "items" in pawn else []
		for item in items:
			if not is_instance_valid(item):
				continue
			var item_name: String = str(item.get("item_name", "")).to_lower()
			if item_name.contains("железн") and (item_name.contains("нагрудник") or item_name.contains("шлем")):
				has_iron_armor = true
			if item_name.contains("алмазн") and item_name.contains("меч"):
				has_diamond_weapon = true
			var cat_val = item.get("category") if "category" in item else 0
			if int(cat_val) == 6:  # ARTIFACT
				has_artifact = true
		
		# Боссы
		var xp_history: Array = pawn.get("xp_history") if "xp_history" in pawn else []
		for log_entry in xp_history:
			var entry_str: String = str(log_entry)
			if entry_str.contains("Варден") or entry_str.contains("Скрипун") or entry_str.contains("Голем") or entry_str.contains("Дракон"):
				bosses_killed += 1
	
	var avg_hp_ratio: float = 0.0
	if pawns.size() > 0:
		avg_hp_ratio = total_hp_ratio / float(pawns.size())
	
	var avg_xp: int = 0
	if pawns.size() > 0:
		avg_xp = int(float(total_xp) / float(pawns.size()))
	
	# Расчёт рейтинга
	var rating: float = 0.0
	rating += avg_hp_ratio * 2.0
	rating += minf(float(avg_xp) / 10.0, 3.0)
	if has_iron_armor:
		rating += 1.5
	if has_diamond_weapon:
		rating += 2.0
	if has_artifact:
		rating += 1.5
	rating += minf(float(bosses_killed) * 1.0, 2.0)
	rating = clampf(rating, 0.0, 10.0)
	
	var tier: String = "WEAK"
	var advice: String = ""
	
	if rating < 2.0:
		tier = "WEAK"
		advice = "Партия слабая. Использовать только базовых мобов Т1."
	elif rating < 4.0:
		tier = "NOVICE"
		advice = "Партия учится. Можно добавлять Т2 мобов."
	elif rating < 6.0:
		tier = "AVERAGE"
		advice = "Партия в норме. Подходит стандартный контент."
	elif rating < 8.0:
		tier = "STRONG"
		advice = "Сильная партия. Можно вызывать Элитных."
	else:
		tier = "LEGENDARY"
		advice = "Легенды. Пора доставать боссов."
	
	return {
		"rating": rating,
		"tier": tier,
		"advice": advice,
		"avg_hp_ratio": avg_hp_ratio,
		"avg_xp": avg_xp,
		"has_iron_armor": has_iron_armor,
		"has_diamond_weapon": has_diamond_weapon,
		"has_artifact": has_artifact,
		"bosses_killed": bosses_killed
	}

# ============================================================
# РАСЧЁТ СЛОЖНОСТИ МОБА
# ============================================================
func calculate_mob_difficulty(mob_data: Resource) -> float:
	if not is_instance_valid(mob_data):
		return 0.0
	
	# ✅ ИСПРАВЛЕНО: прямое обращение к свойствам Resource
	var max_hp: int = int(mob_data.get("max_hp")) if "max_hp" in mob_data else 1
	var atk: int = int(mob_data.get("atk")) if "atk" in mob_data else 1
	var defense: int = int(mob_data.get("defense")) if "defense" in mob_data else 0
	var spd: int = int(mob_data.get("spd")) if "spd" in mob_data else 1
	var xp_reward: int = int(mob_data.get("xp_reward")) if "xp_reward" in mob_data else 1
	
	var hp_score: float = clampf(float(max_hp) / 5.0, 0.0, 6.0)
	var atk_score: float = clampf(float(atk) / 2.0, 0.0, 5.0)
	var def_score: float = clampf(float(defense) / 1.0, 0.0, 3.0)
	var spd_score: float = clampf(float(spd) / 2.0, 0.0, 3.0)
	var xp_score: float = clampf(float(xp_reward) / 2.0, 0.0, 5.0)
	
	var ability: int = int(mob_data.get("ability")) if "ability" in mob_data else 0
	var ability_bonus: float = 0.0
	match ability:
		2:  # CREEPER_BOOM
			ability_bonus = 2.0
		4:  # ENDERMAN_TELEPORT
			ability_bonus = 1.5
		6:  # WITHER_EFFECT
			ability_bonus = 1.5
		3:  # SLIME_SPLIT
			ability_bonus = 1.0
		1:  # SKELETON_SNIPER
			ability_bonus = 1.0
		_:
			ability_bonus = 0.0
	
	var total: float = hp_score + atk_score + def_score + spd_score + xp_score + ability_bonus
	return clampf(total, 0.0, 15.0)

# ============================================================
# ПРОВЕРКА: ПОДХОДИТ ЛИ МОБ ДЛЯ ПАРТИИ?
# ============================================================
func is_mob_appropriate(mob_data: Resource, party_analysis: Dictionary) -> Dictionary:
	var mob_difficulty: float = calculate_mob_difficulty(mob_data)
	# ✅ ИСПРАВЛЕНО: используем "in" вместо get(key, default)
	var party_rating: float = float(party_analysis["rating"]) if "rating" in party_analysis else 0.0
	
	var ratio: float = 0.0
	if party_rating > 0.0:
		ratio = mob_difficulty / party_rating
	
	var verdict: String = "APPROPRIATE"
	var reason: String = ""
	
	if ratio < 0.3:
		verdict = "TOO_EASY"
		reason = "Слишком лёгкий для партии."
	elif ratio < 0.7:
		verdict = "EASY"
		reason = "Лёгкая встреча."
	elif ratio < 1.3:
		verdict = "APPROPRIATE"
		reason = "Идеальный баланс."
	elif ratio < 2.0:
		verdict = "HARD"
		reason = "Сложная встреча."
	else:
		verdict = "DEADLY"
		reason = "Смертельная встреча."
	
	return {
		"verdict": verdict,
		"reason": reason,
		"mob_difficulty": mob_difficulty,
		"party_rating": party_rating,
		"ratio": ratio
	}

# ============================================================
# РЕКОМЕНДАЦИИ ДЛЯ ПРАРОДИТЕЛЯ
# ============================================================
# ✅ ИСПРАВЛЕНО: неиспользуемый параметр помечен как _world_context
func recommend_intervention(party_analysis: Dictionary, _world_context: Dictionary) -> Dictionary:
	# ✅ ИСПРАВЛЕНО: переменная rating теперь используется
	var rating: float = float(party_analysis["rating"]) if "rating" in party_analysis else 0.0
	var tier: String = str(party_analysis["tier"]) if "tier" in party_analysis else "WEAK"
	var avg_hp_ratio: float = float(party_analysis["avg_hp_ratio"]) if "avg_hp_ratio" in party_analysis else 1.0
	
	if avg_hp_ratio < 0.3:
		return {
			"action": "MERCY",
			"reason": "Партия на грани смерти (рейтинг %.1f)." % rating,
			"suggested_kind": "HEALING_SCENE",
			"max_influence_cost": 3.0
		}
	
	if tier == "WEAK" or tier == "NOVICE":
		return {
			"action": "TEACH",
			"reason": "Партия учится (рейтинг %.1f)." % rating,
			"suggested_kind": "QUEST",
			"max_influence_cost": 4.0
		}
	
	if tier == "AVERAGE":
		return {
			"action": "CHALLENGE",
			"reason": "Партия готова к вызову (рейтинг %.1f)." % rating,
			"suggested_kind": "MOB_VARIATION",
			"max_influence_cost": 6.0
		}
	
	if tier == "STRONG":
		return {
			"action": "TEST",
			"reason": "Сильная партия (рейтинг %.1f)." % rating,
			"suggested_kind": "ELITE_MOB",
			"max_influence_cost": 10.0
		}
	
	return {
		"action": "EPIC",
		"reason": "Легенды (рейтинг %.1f)." % rating,
		"suggested_kind": "GLOBAL_EVENT",
		"max_influence_cost": 15.0
	}

# ============================================================
# РАЗМЕР АРЕНЫ ДЛЯ МОБА
# ============================================================
func get_arena_size_for_mob(mob_data: Resource) -> int:
	if not is_instance_valid(mob_data):
		return 10
	
	var spd: int = int(mob_data.get("spd")) if "spd" in mob_data else 1
	
	if spd <= 1:
		return 12
	elif spd <= 3:
		return 10
	else:
		return 8

# ============================================================
# АНАЛИЗ СОСТОЯНИЯ БОЯ
# ============================================================
func analyze_battle_state(player_hp: int, player_max_hp: int, mob_hp: int, mob_max_hp: int) -> Dictionary:
	var player_hp_ratio: float = 0.0
	if player_max_hp > 0:
		player_hp_ratio = float(player_hp) / float(player_max_hp)
	
	var mob_hp_ratio: float = 0.0
	if mob_max_hp > 0:
		mob_hp_ratio = float(mob_hp) / float(mob_max_hp)
	
	var situation: String = "BALANCED"
	
	if player_hp_ratio < 0.25:
		situation = "PLAYER_DYING"
	elif player_hp_ratio < 0.5:
		situation = "PLAYER_IN_DANGER"
	elif mob_hp_ratio < 0.25:
		situation = "MOB_DYING"
	elif mob_hp_ratio < 0.5:
		situation = "MOB_WEAKENED"
	
	return {
		"situation": situation,
		"player_hp_ratio": player_hp_ratio,
		"mob_hp_ratio": mob_hp_ratio
	}

# ============================================================
# СТОИТ ЛИ ПРАРОДИТЕЛЮ ВМЕШИВАТЬСЯ В БОЙ?
# ============================================================
func should_intervene_in_battle(battle_state: Dictionary, master_influence: float) -> Dictionary:
	# ✅ ИСПРАВЛЕНО: используем "in" вместо get(key, default)
	var situation: String = str(battle_state["situation"]) if "situation" in battle_state else "BALANCED"
	var player_hp_ratio: float = float(battle_state["player_hp_ratio"]) if "player_hp_ratio" in battle_state else 1.0
	
	if player_hp_ratio > 0.6:
		return {"should_intervene": false, "reason": "Игрок справляется сам."}
	
	if situation == "PLAYER_DYING" and master_influence >= 5.0:
		return {
			"should_intervene": true,
			"action": "HINT",
			"reason": "Игрок при смерти. Прародитель может дать подсказку.",
			"influence_cost": 2.0
		}
	
	return {"should_intervene": false, "reason": "Бой идёт честно."}
