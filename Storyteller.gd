extends RefCounted
class_name Storyteller

# ============================================================
# УПРАВЛЕНИЕ НАПРЯЖЕНИЕМ
# Анализирует состояние мира и решает, когда Прародителю
# нужно вмешаться. Вдохновлён RimWorld AI Storyteller.
# ============================================================

# Типы напряжения
const TENSION_NONE: String = "NONE"
const TENSION_HUNGER: String = "HUNGER"
const TENSION_COLD: String = "COLD"
const TENSION_STRESS: String = "STRESS"
const TENSION_FATIGUE: String = "FATIGUE"
const TENSION_DANGER: String = "DANGER"
const TENSION_BOREDOM: String = "BOREDOM"

# Пороги напряжения
const TENSION_LOW: float = 0.3
const TENSION_MEDIUM: float = 0.6
const TENSION_HIGH: float = 0.8

# ============================================================
# РАСЧЁТ НАПРЯЖЕНИЯ
# Возвращает уровень (0.0-1.0) и тип напряжения
# ============================================================
func calculate_tension(world_data: Dictionary) -> Dictionary:
	var tension: float = 0.0
	var primary_type: String = TENSION_NONE
	
	# 1. Голод (0.0-0.25)
	var avg_hunger: float = float(world_data.get("avg_hunger", 0.0))
	if avg_hunger > 0.7:
		tension += 0.25
		primary_type = TENSION_HUNGER
	elif avg_hunger > 0.5:
		tension += 0.15
		if primary_type == TENSION_NONE:
			primary_type = TENSION_HUNGER
	
	# 2. Холод (0.0-0.20)
	var avg_cold: float = float(world_data.get("avg_cold", 0.0))
	if avg_cold > 0.7:
		tension += 0.20
		if tension > 0.25:
			primary_type = TENSION_COLD
	elif avg_cold > 0.5:
		tension += 0.10
	
	# 3. Стресс (0.0-0.20)
	var avg_stress: float = float(world_data.get("avg_stress", 0.0))
	if avg_stress > 0.7:
		tension += 0.20
		if tension > 0.45:
			primary_type = TENSION_STRESS
	elif avg_stress > 0.5:
		tension += 0.10
	
	# 4. Усталость (0.0-0.15)
	var avg_fatigue: float = float(world_data.get("avg_fatigue", 0.0))
	if avg_fatigue > 0.7:
		tension += 0.15
		if tension > 0.65:
			primary_type = TENSION_FATIGUE
	
	# 5. Опасность (ночь, боссы рядом) (0.0-0.30)
	var is_night: bool = bool(world_data.get("is_night", false))
	var nearby_bosses: int = int(world_data.get("nearby_bosses", 0))
	
	if is_night:
		tension += 0.15
		if primary_type == TENSION_NONE:
			primary_type = TENSION_DANGER
	
	if nearby_bosses > 0:
		tension += 0.15 * float(nearby_bosses)
		primary_type = TENSION_DANGER
	
	# 6. Скука (мало событий за последние круги) (0.0-0.20)
	var rounds_without_events: int = int(world_data.get("rounds_without_events", 0))
	if rounds_without_events >= 3:
		tension += 0.20
		if primary_type == TENSION_NONE:
			primary_type = TENSION_BOREDOM
	elif rounds_without_events >= 2:
		tension += 0.10
	
	# Ограничиваем диапазон
	tension = clampf(tension, 0.0, 1.0)
	
	return {
		"level": tension,
		"type": primary_type,
		"severity": _get_severity(tension)
	}

# ============================================================
# ОПРЕДЕЛЕНИЕ СЕРЬЁЗНОСТИ
# ============================================================
func _get_severity(tension: float) -> String:
	if tension < TENSION_LOW:
		return "LOW"
	elif tension < TENSION_MEDIUM:
		return "MEDIUM"
	elif tension < TENSION_HIGH:
		return "HIGH"
	else:
		return "CRITICAL"

# ============================================================
# РЕКОМЕНДАЦИИ ДЛЯ ПРАРОДИТЕЛЯ
# Что делать при каждом типе напряжения
# ============================================================
func get_recommendations(tension_data: Dictionary, _world_data: Dictionary) -> Dictionary:
	var tension: float = float(tension_data.get("level", 0.0))
	var type: String = str(tension_data.get("type", TENSION_NONE))
	var severity: String = str(tension_data.get("severity", "LOW"))
	
	var recommendations: Array[String] = []
	var suggested_actions: Array[String] = []
	var urgency: float = 0.0
	
	match type:
		TENSION_HUNGER:
			recommendations.append("Партия голодает. Создай квест на поиск еды.")
			recommendations.append("Спавни мирных мобов (коровы, свиньи) рядом.")
			recommendations.append("Добавь тайл с бонусом еды.")
			suggested_actions.append("QUEST:food_quest")
			suggested_actions.append("SCENE:peaceful_mobs")
			urgency = 0.7
		
		TENSION_COLD:
			recommendations.append("Партия мёрзнет. Создай укрытие или костёр.")
			recommendations.append("Добавь тайл Деревни рядом.")
			recommendations.append("Выдай предмет 'Шерстяная одежда'.")
			suggested_actions.append("SCENE:shelter")
			suggested_actions.append("ITEM:wool_clothes")
			urgency = 0.6
		
		TENSION_STRESS:
			recommendations.append("Партия в стрессе. Дай передышку.")
			recommendations.append("Спавни союзника (Железный Голем).")
			recommendations.append("Выдай карту судьбы 'Благословение'.")
			suggested_actions.append("EVENT:ally_spawn")
			suggested_actions.append("FATE_CARD:blessing")
			urgency = 0.5
		
		TENSION_FATIGUE:
			recommendations.append("Партия устала. Позволь отдохнуть.")
			recommendations.append("Добавь тайл с кроватью.")
			recommendations.append("Снизь сложность следующего боя.")
			suggested_actions.append("SCENE:rest_area")
			suggested_actions.append("MODIFIER:easier_battle")
			urgency = 0.4
		
		TENSION_DANGER:
			recommendations.append("Высокая опасность! Партия нуждается в помощи.")
			recommendations.append("Дай подсказку через чат.")
			recommendations.append("Спавни аптечку или зелье лечения.")
			suggested_actions.append("HINT:survival_tip")
			suggested_actions.append("ITEM:healing_potion")
			urgency = 0.8
		
		TENSION_BOREDOM:
			recommendations.append("Партия скучает. Добавь событие.")
			recommendations.append("Спавни элитного моба.")
			recommendations.append("Создай квест с наградой.")
			suggested_actions.append("EVENT:mystery")
			suggested_actions.append("MOB:elite_variant")
			suggested_actions.append("QUEST:treasure_hunt")
			urgency = 0.3
		
		_:
			recommendations.append("Напряжение низкое. Наблюдай.")
			urgency = 0.1
	
	# Если напряжение критическое — добавляем экстренные меры
	if severity == "CRITICAL":
		recommendations.append("⚠️ КРИТИЧЕСКОЕ НАПРЯЖЕНИЕ! Немедленное вмешательство!")
		urgency = 1.0
	
	return {
		"recommendations": recommendations,
		"suggested_actions": suggested_actions,
		"urgency": urgency,
		"should_intervene": tension > TENSION_LOW
	}

# ============================================================
# ПРОВЕРКА ПРАВИЛА УМЕРЕННОСТИ
# Прародитель не может вмешиваться чаще 1 раза за 2 круга
# ============================================================
func check_moderation_rule(world_data: Dictionary) -> bool:
	var last_intervention_round: int = int(world_data.get("last_intervention_round", 0))
	var current_round: int = int(world_data.get("current_round", 1))
	var rounds_since_intervention: int = current_round - last_intervention_round
	
	# Если прошло меньше 2 кругов — нельзя вмешиваться
	if rounds_since_intervention < 2:
		return false
	
	return true

# ============================================================
# ЭСКАЛАЦИЯ УГРОЗЫ
# Определяет уровень угрозы в зависимости от круга
# ============================================================
func get_threat_level(current_round: int) -> Dictionary:
	var threat_level: int = 1
	var allowed_mob_tiers: Array[String] = ["T1"]
	var allowed_events: Array[String] = ["basic"]
	
	if current_round <= 5:
		threat_level = 1
		allowed_mob_tiers = ["T1"]
		allowed_events = ["basic", "resource"]
	elif current_round <= 10:
		threat_level = 2
		allowed_mob_tiers = ["T1", "T2"]
		allowed_events = ["basic", "resource", "elite_mob"]
	elif current_round <= 15:
		threat_level = 3
		allowed_mob_tiers = ["T1", "T2", "T3"]
		allowed_events = ["basic", "resource", "elite_mob", "boss"]
	else:
		threat_level = 4
		allowed_mob_tiers = ["T1", "T2", "T3", "BOSS"]
		allowed_events = ["basic", "resource", "elite_mob", "boss", "global_event"]
	
	return {
		"level": threat_level,
		"allowed_mob_tiers": allowed_mob_tiers,
		"allowed_events": allowed_events
	}
