extends RefCounted
class_name RulesValidator

# ============================================================
# АРХИТЕКТОР ПРАВИЛ ПРАРОДИТЕЛЯ
# Проверяет идеи Прародителя по Кодексу v7.0
# Не даёт идеям ломать баланс, правила и структуру игры.
# ============================================================

const CRITERIA_FUN: String = "fun"
const CRITERIA_UTILITY: String = "utility"
const CRITERIA_VISUAL: String = "visual"
const CRITERIA_BALANCE: String = "balance"

const MIN_SCORE: int = 0
const MAX_SCORE: int = 10
const MIN_ACCEPTABLE_SCORE: int = 3

const MIN_INFLUENCE_COST: float = 1.0
const MAX_INFLUENCE_COST: float = 40.0

# ============================================================
# ОСНОВНАЯ ПРОВЕРКА ИДЕИ
# ============================================================
func validate_idea(idea: Dictionary) -> Dictionary:
	var reasons: Array[String] = []
	var warnings: Array[String] = []
	
	if idea.is_empty():
		return _make_result(false, ["Пустая идея."], [], idea)
	
	var normalized: Dictionary = normalize_idea(idea)
	
	# Пользовательские .tres-кирпичики не оцениваем как творения Прародителя.
	# Но если Прародитель использует их для изменения мира, проверяем влияние.
	if _bool(normalized, "is_base_content"):
		normalized["approved"] = true
		normalized["architect_approved"] = true
		normalized["architect_reason"] = "Базовый кирпичик контента. Полная проверка баланса пропущена."
		return _make_result(true, [], warnings, normalized)
	
	_check_codex_violations(normalized, reasons)
	_check_scores(normalized, reasons, warnings)
	_check_rewards(normalized, reasons, warnings)
	_check_artifact_rules(normalized, reasons, warnings)
	_check_world_rules(normalized, reasons, warnings)
	_check_fairness_rules(normalized, reasons, warnings)
	
	var cost: float = estimate_influence_cost(normalized)
	var interaction_reward: float = estimate_interaction_reward(normalized)
	
	normalized["influence_cost"] = cost
	normalized["interaction_reward"] = interaction_reward
	
	var approved: bool = reasons.is_empty()
	var reason_text: String = "Одобрено Архитектором правил."
	if not approved:
		reason_text = " ".join(reasons)
	
	normalized["approved"] = approved
	normalized["architect_approved"] = approved
	normalized["architect_reason"] = reason_text
	normalized["warnings"] = warnings
	
	return _make_result(approved, reasons, warnings, normalized)

# ============================================================
# НОРМАЛИЗАЦИЯ ИДЕИ
# Приводит черновик к понятному виду.
# ============================================================
func normalize_idea(idea: Dictionary) -> Dictionary:
	var d: Dictionary = idea.duplicate(true)
	
	var kind: String = _str(d, "kind", "OBJECT").to_upper()
	d["kind"] = kind
	
	if _str(d, "title", "").strip_edges().is_empty():
		d["title"] = _default_title_for_kind(kind)
	
	if _str(d, "description", "").strip_edges().is_empty():
		d["description"] = _default_description_for_kind(kind)
	
	var defaults: Dictionary = _default_scores_for_kind(kind)
	
	if not d.has(CRITERIA_FUN):
		d[CRITERIA_FUN] = defaults[CRITERIA_FUN]
	if not d.has(CRITERIA_UTILITY):
		d[CRITERIA_UTILITY] = defaults[CRITERIA_UTILITY]
	if not d.has(CRITERIA_VISUAL):
		d[CRITERIA_VISUAL] = defaults[CRITERIA_VISUAL]
	if not d.has(CRITERIA_BALANCE):
		d[CRITERIA_BALANCE] = defaults[CRITERIA_BALANCE]
	
	d[CRITERIA_FUN] = _score(d, CRITERIA_FUN)
	d[CRITERIA_UTILITY] = _score(d, CRITERIA_UTILITY)
	d[CRITERIA_VISUAL] = _score(d, CRITERIA_VISUAL)
	d[CRITERIA_BALANCE] = _score(d, CRITERIA_BALANCE)
	
	d["color_hex"] = _safe_hex(_str(d, "color_hex", "#c77dff"), "#c77dff")
	
	return d

# ============================================================
# ПРОВЕРКА НАРУШЕНИЙ КОДЕКСА
# ============================================================
func _check_codex_violations(d: Dictionary, reasons: Array[String]) -> void:
	if _bool(d, "bypasses_hunger"):
		reasons.append("Идея полностью обходит механику голода.")
	
	if _bool(d, "bypasses_cold"):
		reasons.append("Идея полностью обходит механику тепла/холода.")
	
	if _bool(d, "bypasses_stress"):
		reasons.append("Идея полностью обходит механику стресса.")
	
	if _bool(d, "bypasses_fatigue"):
		reasons.append("Идея полностью обходит механику усталости.")
	
	if _bool(d, "allows_village_craft_outside_village"):
		reasons.append("Идея разрешает деревенский крафт вне Деревни/нужного здания.")
	
	if _bool(d, "spawns_boss_without_cost"):
		reasons.append("Идея спавнит босса без стоимости и подготовки.")
	
	if _bool(d, "instant_win"):
		reasons.append("Идея даёт мгновенную победу без условия Кодекса.")
	
	if _int(d, "free_xp", 0) > 5:
		reasons.append("Слишком много бесплатного XP. Максимум без испытания: 5.")
	
	if _int(d, "free_heal", 0) > 5:
		reasons.append("Слишком много бесплатного лечения. Максимум без испытания: 5 HP.")
	
	if _int(d, "extra_actions", 0) > 1:
		reasons.append("Идея даёт слишком много дополнительных действий.")
	
	if _bool(d, "removes_outcast_penalty_for_free"):
		reasons.append("Идея бесплатно снимает штрафы Изгоя.")

# ============================================================
# ПРОВЕРКА ОЦЕНОК
# ============================================================
func _check_scores(d: Dictionary, reasons: Array[String], warnings: Array[String]) -> void:
	var fun_score: int = _score(d, CRITERIA_FUN)
	var utility_score: int = _score(d, CRITERIA_UTILITY)
	var visual_score: int = _score(d, CRITERIA_VISUAL)
	var balance_score: int = _score(d, CRITERIA_BALANCE)
	
	if fun_score < MIN_ACCEPTABLE_SCORE:
		reasons.append("Мало интереса/фана.")
	
	if utility_score < MIN_ACCEPTABLE_SCORE:
		warnings.append("Мало практической пользы. Идея может быть пустышкой.")
	
	if visual_score < MIN_ACCEPTABLE_SCORE:
		warnings.append("Слабый визуальный образ. Желательно доработать описание/иконку.")
	
	if balance_score < MIN_ACCEPTABLE_SCORE:
		reasons.append("Плохой баланс.")
	
	var average: float = float(fun_score + utility_score + visual_score + balance_score) / 4.0
	if average < float(MIN_ACCEPTABLE_SCORE):
		reasons.append("Средняя оценка идеи ниже допустимого порога.")

# ============================================================
# ПРОВЕРКА НАГРАД
# ============================================================
func _check_rewards(d: Dictionary, reasons: Array[String], warnings: Array[String]) -> void:
	var kind: String = _str(d, "kind", "OBJECT")
	var reward_xp: int = _int(d, "reward_xp", 0)
	var reward_heal: int = _int(d, "reward_heal", 0)
	var reward_artifacts: int = _int(d, "reward_artifacts", 0)
	
	if reward_xp > 15:
		reasons.append("Слишком большая награда XP для одного творения.")
	
	if reward_heal > 10:
		reasons.append("Слишком сильное лечение от одного творения.")
	
	if reward_artifacts > 1:
		reasons.append("Одно творение не должно выдавать больше 1 артефакта.")
	
	if kind == "QUEST" and reward_xp <= 0 and reward_artifacts <= 0:
		warnings.append("Квест без награды может быть неинтересным.")

# ============================================================
# ПРОВЕРКА АРТЕФАКТОВ
# ============================================================
func _check_artifact_rules(d: Dictionary, reasons: Array[String], warnings: Array[String]) -> void:
	var kind: String = _str(d, "kind", "OBJECT")
	var artifact_slots: int = _int(d, "artifact_slots_required", 1)
	var passive_bonus_count: int = _int(d, "passive_bonus_count", 0)
	
	if kind == "ARTIFACT":
		if artifact_slots > 10:
			reasons.append("Артефакт требует больше 10 слотов. Лимит артефактов: 10.")
		
		if passive_bonus_count > 3:
			reasons.append("Артефакт имеет слишком много пассивных бонусов.")
		
		if _bool(d, "activates_manually"):
			warnings.append("По новому правилу артефакты работают пассивно: надел → работает.")
	
	if _bool(d, "ignores_artifact_limit"):
		reasons.append("Идея игнорирует лимит артефактов.")

# ============================================================
# ПРОВЕРКА ПРАВИЛ МИРА
# ============================================================
func _check_world_rules(d: Dictionary, reasons: Array[String], warnings: Array[String]) -> void:
	var kind: String = _str(d, "kind", "OBJECT")
	var affected_tiles: int = _int(d, "affected_tiles", 1)
	var duration: int = _int(d, "duration_rounds", 0)
	
	if affected_tiles > 25 and kind != "GLOBAL_EVENT":
		reasons.append("Обычное творение не может менять больше 25 тайлов.")
	
	if duration > 10 and kind != "GLOBAL_EVENT":
		warnings.append("Очень долгий эффект. Проверь, не мешает ли он игре.")
	
	if kind == "GLOBAL_EVENT":
		if affected_tiles <= 0:
			warnings.append("Глобальное событие не указывает область влияния.")
		
		if duration <= 0:
			warnings.append("Глобальное событие без длительности может быть непонятным.")

# ============================================================
# ПРОВЕРКА СПРАВЕДЛИВОСТИ
# Прародитель не может только помогать или только вредить.
# ============================================================
func _check_fairness_rules(d: Dictionary, reasons: Array[String], warnings: Array[String]) -> void:
	var help_value: float = _float(d, "help_value", 0.0)
	var harm_value: float = _float(d, "harm_value", 0.0)
	var mastery_reward: int = _int(d, "mastery_reward", 0)
	
	# Если Прародитель хочет получить награду за помощь,
	# помощь должна иметь цену, риск или ограничение.
	if help_value > 0.0 and mastery_reward > 0:
		var has_cost: bool = _bool(d, "has_player_cost") or _bool(d, "has_risk") or _bool(d, "has_condition")
		if not has_cost:
			reasons.append("Прародитель не может получать награду за бесплатную помощь без цены/риска/условия.")
	
	# Если идея слишком жестокая, но не даёт игрокам шанса ответить.
	if harm_value >= 8.0 and not _bool(d, "has_counterplay"):
		reasons.append("Слишком вредная идея без контригры для игроков.")
	
	# Если идея даёт благословение существу, должен быть лимит.
	if _bool(d, "gives_blessing") and not _bool(d, "blessing_has_limit"):
		warnings.append("Благословение существа без лимита может нарушить справедливость.")

# ============================================================
# ЦЕНА ВНЕДРЕНИЯ
# ============================================================
func estimate_influence_cost(idea: Dictionary) -> float:
	if _bool(idea, "is_base_content"):
		return 0.0
	
	var kind: String = _str(idea, "kind", "OBJECT").to_upper()
	var title: String = _str(idea, "title", "").to_lower()
	
	var fun_score: int = _score(idea, CRITERIA_FUN)
	var utility_score: int = _score(idea, CRITERIA_UTILITY)
	var visual_score: int = _score(idea, CRITERIA_VISUAL)
	var balance_score: int = _score(idea, CRITERIA_BALANCE)
	
	var base_cost: float = 6.0
	
	match kind:
		"QUEST":
			base_cost = 4.0
		"OBJECT":
			base_cost = 5.0
		"ARTIFACT":
			base_cost = 8.0
		"SCENE", "LOCATION":
			base_cost = 10.0
		"TILE_EFFECT", "RIFT":
			base_cost = 7.0
		"MOB":
			base_cost = 9.0
		"MOB_VARIATION":
			base_cost = 5.0
		"ARENA":
			base_cost = 5.0
		"GLOBAL_EVENT":
			base_cost = 20.0
		_:
			base_cost = 8.0
	
	if title.contains("портал"):
		base_cost += 4.0
	if title.contains("дракон"):
		base_cost += 8.0
	if title.contains("варден"):
		base_cost += 6.0
	if title.contains("босс"):
		base_cost += 5.0
	
	var quality_tax: float = float(visual_score + utility_score) * 0.25
	var balance_discount: float = float(balance_score) * 0.15
	var fun_bonus: float = float(fun_score) * 0.10
	
	var final_cost: float = base_cost + quality_tax - balance_discount + fun_bonus
	
	if _bool(idea, "has_player_cost"):
		final_cost -= 1.0
	if _bool(idea, "has_risk"):
		final_cost -= 0.5
	
	final_cost = clampf(final_cost, MIN_INFLUENCE_COST, MAX_INFLUENCE_COST)
	return roundf(final_cost)

# ============================================================
# ВОЗВРАТ ОЧКОВ ВЛИЯНИЯ
# ============================================================
func estimate_interaction_reward(idea: Dictionary) -> float:
	if _bool(idea, "is_base_content"):
		return 0.0
	
	var kind: String = _str(idea, "kind", "OBJECT").to_upper()
	var cost: float = estimate_influence_cost(idea)
	var utility_score: int = _score(idea, CRITERIA_UTILITY)
	var fun_score: int = _score(idea, CRITERIA_FUN)
	var balance_score: int = _score(idea, CRITERIA_BALANCE)
	
	var reward_rate: float = 0.18
	
	match kind:
		"QUEST":
			reward_rate = 0.30
		"MOB_VARIATION":
			reward_rate = 0.25
		"SCENE", "LOCATION":
			reward_rate = 0.22
		"GLOBAL_EVENT":
			reward_rate = 0.15
		_:
			reward_rate = 0.18
	
	reward_rate += float(utility_score + fun_score) * 0.006
	
	if balance_score >= 8:
		reward_rate = minf(reward_rate, 0.32)
	else:
		reward_rate = minf(reward_rate, 0.25)
	
	return maxf(1.0, roundf(cost * reward_rate))

# ============================================================
# Быстрая проверка: можно ли отправлять идею в Песочницу
# ============================================================
func can_send_to_sandbox(idea: Dictionary) -> bool:
	var result: Dictionary = validate_idea(idea)
	return bool(result.get("approved", false))

# ============================================================
# Вспомогательный результат
# ============================================================
func _make_result(approved: bool, reasons: Array[String], warnings: Array[String], idea: Dictionary) -> Dictionary:
	return {
		"approved": approved,
		"reasons": reasons,
		"warnings": warnings,
		"reason": "Одобрено." if approved else " ".join(reasons),
		"idea": idea,
		"influence_cost": estimate_influence_cost(idea),
		"interaction_reward": estimate_interaction_reward(idea)
	}

# ============================================================
# Безопасные чтения Dictionary
# ============================================================
func _str(d: Dictionary, key: String, default_value: String = "") -> String:
	if d.has(key):
		return str(d[key])
	return default_value

func _int(d: Dictionary, key: String, default_value: int = 0) -> int:
	if d.has(key):
		return int(d[key])
	return default_value

func _float(d: Dictionary, key: String, default_value: float = 0.0) -> float:
	if d.has(key):
		return float(d[key])
	return default_value

func _bool(d: Dictionary, key: String, default_value: bool = false) -> bool:
	if d.has(key):
		return bool(d[key])
	return default_value

func _score(d: Dictionary, key: String) -> int:
	return clampi(_int(d, key, 0), MIN_SCORE, MAX_SCORE)

# ============================================================
# Значения по умолчанию
# ============================================================
func _default_scores_for_kind(kind: String) -> Dictionary:
	match kind:
		"QUEST":
			return {
				CRITERIA_FUN: 4,
				CRITERIA_UTILITY: 4,
				CRITERIA_VISUAL: 3,
				CRITERIA_BALANCE: 4
			}
		"SCENE", "LOCATION":
			return {
				CRITERIA_FUN: 4,
				CRITERIA_UTILITY: 3,
				CRITERIA_VISUAL: 5,
				CRITERIA_BALANCE: 3
			}
		"MOB", "MOB_VARIATION":
			return {
				CRITERIA_FUN: 4,
				CRITERIA_UTILITY: 3,
				CRITERIA_VISUAL: 4,
				CRITERIA_BALANCE: 4
			}
		"ARENA":
			return {
				CRITERIA_FUN: 5,
				CRITERIA_UTILITY: 5,
				CRITERIA_VISUAL: 5,
				CRITERIA_BALANCE: 5
			}
		"ARTIFACT":
			return {
				CRITERIA_FUN: 4,
				CRITERIA_UTILITY: 4,
				CRITERIA_VISUAL: 4,
				CRITERIA_BALANCE: 3
			}
		_:
			return {
				CRITERIA_FUN: 3,
				CRITERIA_UTILITY: 3,
				CRITERIA_VISUAL: 3,
				CRITERIA_BALANCE: 3
			}

func _default_title_for_kind(kind: String) -> String:
	match kind:
		"QUEST":
			return "Задание Прародителя"
		"SCENE", "LOCATION":
			return "Тайное место"
		"MOB":
			return "Существо Прародителя"
		"MOB_VARIATION":
			return "Вариация существа"
		"ARENA":
			return "Арена Прародителя"
		"ARTIFACT":
			return "Артефакт Прародителя"
		"GLOBAL_EVENT":
			return "Глобальное событие"
		_:
			return "Творение Прародителя"

func _default_description_for_kind(kind: String) -> String:
	match kind:
		"QUEST":
			return "Задание, созданное Прародителем для проверки игроков."
		"MOB":
			return "Существо, сотканное из воли Прародителя и законов Кодекса."
		"MOB_VARIATION":
			return "Изменённая версия существа с новой механикой."
		"SCENE", "LOCATION":
			return "Место, появившееся по воле Прародителя."
		"ARENA":
			return "Арена, меняющая условия боя."
		"ARTIFACT":
			return "Пассивный артефакт с особым эффектом."
		"GLOBAL_EVENT":
			return "Событие, влияющее на весь мир."
		_:
			return "Необычное творение Прародителя."

# ============================================================
# Безопасный HEX-цвет
# ============================================================
func _safe_hex(raw_value: String, fallback: String) -> String:
	var text_value: String = raw_value.strip_edges()
	
	if not text_value.begins_with("#"):
		return fallback
	
	if text_value.length() != 7 and text_value.length() != 9:
		return fallback
	
	var hex_chars: String = "0123456789abcdefABCDEF"
	for i: int in range(1, text_value.length()):
		var ch: String = text_value.substr(i, 1)
		if hex_chars.find(ch) == -1:
			return fallback
	
	return text_value
