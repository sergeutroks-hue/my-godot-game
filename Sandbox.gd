extends RefCounted
class_name Sandbox

# ============================================================
# ПЕСОЧНИЦА ПРАРОДИТЕЛЯ (Draft Dimension)
# Тестирует идеи в изоляции перед тем, как они попадут в мир.
# Вдохновлена RimWorld AI Storyteller + XCOM.
# ============================================================

# ============================================================
# МАНЕКЕНЫ ДЛЯ ТЕСТОВ
# Три типа виртуальных игроков: слабый, средний, сильный
# ============================================================
const DUMMY_WEAK: Dictionary = {
	"name": "Новичок",
	"hp": 8, "atk": 2, "def": 0, "spd": 2,
	"has_iron_armor": false,
	"has_diamond_weapon": false,
	"has_artifact": false
}

const DUMMY_MEDIUM: Dictionary = {
	"name": "Средний",
	"hp": 12, "atk": 4, "def": 1, "spd": 3,
	"has_iron_armor": true,
	"has_diamond_weapon": false,
	"has_artifact": false
}

const DUMMY_STRONG: Dictionary = {
	"name": "Легенда",
	"hp": 16, "atk": 6, "def": 2, "spd": 4,
	"has_iron_armor": true,
	"has_diamond_weapon": true,
	"has_artifact": true
}

const ALL_DUMMIES: Array[Dictionary] = [DUMMY_WEAK, DUMMY_MEDIUM, DUMMY_STRONG]

# ============================================================
# ПОРОГИ ОДОБРЕНИЯ
# ============================================================
const MOB_MIN_WIN_RATE: float = 0.35   # Моб должен проигрывать хотя бы 35% боёв
const MOB_MAX_WIN_RATE: float = 0.85   # Моб не должен побеждать больше 85%
const QUEST_MIN_COMPLETE_RATE: float = 0.70  # Квест должен выполняться в 70% случаев
const SCENE_MIN_INTEREST: float = 7.0  # Минимальная интересность сцены (из 10)

# Количество симуляций
const SIMULATION_COUNT: int = 100

# ============================================================
# СТАТИСТИКА ПЕСОЧНИЦЫ
# ============================================================
var _total_tests: int = 0
var _approved_tests: int = 0
var _rejected_tests: int = 0
var _test_log: Array[Dictionary] = []

# ============================================================
# ГЛАВНЫЙ МЕТОД: ТЕСТИРОВАНИЕ ИДЕИ
# ============================================================
func test_idea(idea: Dictionary) -> Dictionary:
	_total_tests += 1
	
	var kind: String = str(idea.get("kind", "OBJECT")).to_upper()
	var test_result: Dictionary = {}
	
	match kind:
		"MOB", "MOB_VARIATION":
			test_result = _test_mob(idea)
		"QUEST":
			test_result = _test_quest(idea)
		"SCENE", "LOCATION":
			test_result = _test_scene(idea)
		"ARENA":
			test_result = _test_arena(idea)
		"ARTIFACT":
			test_result = _test_artifact(idea)
		"GLOBAL_EVENT":
			test_result = _test_global_event(idea)
		_:
			test_result = _test_generic(idea)
	
	# Записываем в лог
	var log_entry: Dictionary = {
		"test_id": _total_tests,
		"kind": kind,
		"title": str(idea.get("title", "")),
		"approved": test_result.get("approved", false),
		"details": test_result,
		"timestamp": Time.get_unix_time_from_system()
	}
	_test_log.append(log_entry)
	
	# Ограничиваем лог 100 записями
	if _test_log.size() > 100:
		_test_log.pop_front()
	
	if test_result.get("approved", false):
		_approved_tests += 1
	else:
		_rejected_tests += 1
	
	return test_result

# ============================================================
# ТЕСТ МОБА: 100 симуляций боя против каждого манекена
# ============================================================
func _test_mob(idea: Dictionary) -> Dictionary:
	var mob_data: Dictionary = idea.get("mob_data", {})
	var mob_hp: int = int(mob_data.get("max_hp", 10))
	var mob_atk: int = int(mob_data.get("atk", 3))
	var mob_def: int = int(mob_data.get("defense", 1))
	var mob_spd: int = int(mob_data.get("spd", 2))
	
	var results_per_dummy: Dictionary = {}
	var all_passed: bool = true
	var reasons: Array[String] = []
	
	for dummy: Dictionary in ALL_DUMMIES:
		var wins: int = 0
		var total_simulations: int = SIMULATION_COUNT
		
		for i: int in range(total_simulations):
			if _simulate_battle(dummy, mob_hp, mob_atk, mob_def, mob_spd):
				wins += 1
		
		var win_rate: float = float(wins) / float(total_simulations)
		results_per_dummy[dummy["name"]] = {
			"dummy_wins": wins,
			"win_rate": win_rate,
			"passed": win_rate >= MOB_MIN_WIN_RATE and win_rate <= MOB_MAX_WIN_RATE
		}
		
		# Проверка: моб не должен быть слишком лёгким или слишком сложным
		if win_rate < MOB_MIN_WIN_RATE:
			all_passed = false
			reasons.append("Моб слишком силён против %s (побед: %.0f%%)" % [dummy["name"], win_rate * 100])
		elif win_rate > MOB_MAX_WIN_RATE:
			all_passed = false
			reasons.append("Моб слишком слаб против %s (побед: %.0f%%)" % [dummy["name"], win_rate * 100])
	
	return {
		"approved": all_passed,
		"reasons": reasons,
		"dummy_results": results_per_dummy,
		"simulations": SIMULATION_COUNT * ALL_DUMMIES.size()
	}

# ============================================================
# СИМУЛЯЦИЯ ОДНОГО БОЯ
# Возвращает true если манекен (игрок) победил
# ============================================================
func _simulate_battle(dummy: Dictionary, mob_hp: int, mob_atk: int, mob_def: int, mob_spd: int) -> bool:
	var player_hp: int = int(dummy["hp"])
	var player_atk: int = int(dummy["atk"])
	var player_def: int = int(dummy["def"])
	var player_spd: int = int(dummy["spd"])
	
	var current_mob_hp: int = mob_hp
	
	# Бонусы экипировки
	if dummy.get("has_iron_armor", false):
		player_def += 2
	if dummy.get("has_diamond_weapon", false):
		player_atk += 3
	
	# Инициатива
	var player_first: bool = (randi_range(1, 6) + player_spd) >= (randi_range(1, 6) + mob_spd)
	
	# Максимум 20 ходов, чтобы не зациклиться
	var max_rounds: int = 20
	
	for round_idx: int in range(max_rounds):
		if current_mob_hp <= 0:
			return true  # Игрок победил
		if player_hp <= 0:
			return false  # Моб победил
		
		# Ход игрока
		if player_first or round_idx % 2 == 0:
			var roll: int = randi_range(1, 6)
			if roll == 1:
				continue  # Промах
			var damage: int = player_atk + roll - mob_def
			if roll == 6:
				damage = player_atk + roll  # Крит
			damage = maxi(1, damage)
			current_mob_hp -= damage
		else:
			# Ход моба
			var roll: int = randi_range(1, 6)
			if roll == 1:
				continue
			var damage: int = mob_atk + roll - player_def
			if roll == 6:
				damage = mob_atk + roll
			damage = maxi(1, damage)
			player_hp -= damage
	
	# Если бой не закончился — считаем по оставшемуся HP
	return current_mob_hp <= player_hp

# ============================================================
# ТЕСТ КВЕСТА: проверка выполнимости
# ============================================================
func _test_quest(idea: Dictionary) -> Dictionary:
	var reward_xp: int = int(idea.get("reward_xp", 5))
	var difficulty: float = float(idea.get("difficulty", 5.0))
	var fun_score: int = int(idea.get("fun", 5))
	var utility_score: int = int(idea.get("utility", 5))
	
	# Квест выполним, если:
	# 1. Награда адекватна сложности
	# 2. Fun + Utility >= 7
	# 3. Сложность не зашкаливает
	
	var complete_rate: float = 1.0
	
	# Сложные квесты выполняются реже
	if difficulty > 7.0:
		complete_rate -= 0.2
	if difficulty > 9.0:
		complete_rate -= 0.2
	
	# Награда должна соответствовать сложности
	var expected_xp: float = difficulty * 1.5
	if float(reward_xp) < expected_xp * 0.5:
		complete_rate -= 0.15  # Недостаточно награда
	elif float(reward_xp) > expected_xp * 2.0:
		complete_rate -= 0.10  # Слишком щедрая награда
	
	# Интересность
	var interest_score: float = float(fun_score + utility_score) / 2.0
	if interest_score < 5.0:
		complete_rate -= 0.2
	
	complete_rate = clampf(complete_rate, 0.0, 1.0)
	
	var approved: bool = complete_rate >= QUEST_MIN_COMPLETE_RATE
	var reasons: Array[String] = []
	
	if not approved:
		reasons.append("Квест слишком сложен или неинтересен (выполнимость: %.0f%%)" % [complete_rate * 100])
	
	return {
		"approved": approved,
		"reasons": reasons,
		"complete_rate": complete_rate,
		"interest_score": interest_score,
		"expected_xp": expected_xp,
		"actual_xp": reward_xp
	}

# ============================================================
# ТЕСТ СЦЕНЫ: оценка интересности
# ============================================================
func _test_scene(idea: Dictionary) -> Dictionary:
	var fun_score: int = int(idea.get("fun", 5))
	var visual_score: int = int(idea.get("visual", 5))
	var utility_score: int = int(idea.get("utility", 5))
	var balance_score: int = int(idea.get("balance", 5))
	
	# Средневзвешенная оценка
	var interest: float = (
		float(fun_score) * 0.35 +
		float(visual_score) * 0.25 +
		float(utility_score) * 0.25 +
		float(balance_score) * 0.15
	) * 10.0 / 10.0  # Нормализация к 0-10
	
	var approved: bool = interest >= SCENE_MIN_INTEREST
	var reasons: Array[String] = []
	
	if not approved:
		reasons.append("Сцена недостаточно интересна (оценка: %.1f/10)" % interest)
	
	return {
		"approved": approved,
		"reasons": reasons,
		"interest_score": interest,
		"component_scores": {
			"fun": fun_score,
			"visual": visual_score,
			"utility": utility_score,
			"balance": balance_score
		}
	}

# ============================================================
# ТЕСТ АРЕНЫ
# ============================================================
func _test_arena(idea: Dictionary) -> Dictionary:
	var size: int = int(idea.get("size", 10))
	var obstacle_count: int = int(idea.get("obstacle_count", 4))
	
	var approved: bool = true
	var reasons: Array[String] = []
	
	# Размер в пределах 6-14
	if size < 6 or size > 14:
		approved = false
		reasons.append("Размер арены вне диапазона 6-14")
	
	# Препятствий не больше 14% поля
	var total_cells: int = size * size
	var max_obstacles: int = int(float(total_cells) * 0.14)
	if obstacle_count > max_obstacles:
		approved = false
		reasons.append("Слишком много препятствий (макс %d для размера %d)" % [max_obstacles, size])
	
	return {
		"approved": approved,
		"reasons": reasons,
		"size": size,
		"obstacle_count": obstacle_count,
		"free_space_ratio": 1.0 - float(obstacle_count) / float(total_cells)
	}

# ============================================================
# ТЕСТ АРТЕФАКТА
# ============================================================
func _test_artifact(idea: Dictionary) -> Dictionary:
	var atk_bonus: int = int(idea.get("atk_bonus", 0))
	var def_bonus: int = int(idea.get("def_bonus", 0))
	var spd_bonus: int = int(idea.get("spd_bonus", 0))
	var passive_bonus_count: int = int(idea.get("passive_bonus_count", 1))
	
	var approved: bool = true
	var reasons: Array[String] = []
	
	# Проверка на имбу
	if atk_bonus > 5:
		approved = false
		reasons.append("ATK бонус слишком высок (>5)")
	if def_bonus > 5:
		approved = false
		reasons.append("DEF бонус слишком высок (>5)")
	if spd_bonus > 3:
		approved = false
		reasons.append("SPD бонус слишком высок (>3)")
	if passive_bonus_count > 3:
		approved = false
		reasons.append("Слишком много пассивных бонусов (>3)")
	
	# Суммарная сила
	var total_power: int = atk_bonus + def_bonus + spd_bonus
	if total_power > 8:
		approved = false
		reasons.append("Суммарный бонус слишком высок (%d > 8)" % total_power)
	
	return {
		"approved": approved,
		"reasons": reasons,
		"total_power": total_power,
		"passive_bonus_count": passive_bonus_count
	}

# ============================================================
# ТЕСТ ГЛОБАЛЬНОГО СОБЫТИЯ
# ============================================================
func _test_global_event(idea: Dictionary) -> Dictionary:
	var affected_tiles: int = int(idea.get("affected_tiles", 1))
	var duration: int = int(idea.get("duration_rounds", 1))
	var impact: float = float(idea.get("impact", 5.0))
	
	var approved: bool = true
	var reasons: Array[String] = []
	
	# Глобальное событие может влиять на много тайлов
	if affected_tiles > 50:
		approved = false
		reasons.append("Слишком большая зона влияния (>50 тайлов)")
	
	if duration > 15:
		approved = false
		reasons.append("Слишком долгий эффект (>15 кругов)")
	
	if impact > 8.0:
		approved = false
		reasons.append("Слишком сильное воздействие (%.1f > 8.0)" % impact)
	
	return {
		"approved": approved,
		"reasons": reasons,
		"affected_tiles": affected_tiles,
		"duration": duration,
		"impact": impact
	}

# ============================================================
# ОБЩИЙ ТЕСТ (фолбэк)
# ============================================================
func _test_generic(idea: Dictionary) -> Dictionary:
	var fun_score: int = int(idea.get("fun", 5))
	var balance_score: int = int(idea.get("balance", 5))
	
	var approved: bool = (fun_score + balance_score) >= 7
	var reasons: Array[String] = []
	
	if not approved:
		reasons.append("Недостаточно высокая оценка fun+balance")
	
	return {
		"approved": approved,
		"reasons": reasons
	}

# ============================================================
# СТАТИСТИКА
# ============================================================
func get_stats() -> Dictionary:
	var approval_rate: float = 0.0
	if _total_tests > 0:
		approval_rate = float(_approved_tests) / float(_total_tests)
	
	return {
		"total_tests": _total_tests,
		"approved_tests": _approved_tests,
		"rejected_tests": _rejected_tests,
		"approval_rate": approval_rate
	}

func get_test_log() -> Array[Dictionary]:
	return _test_log

func get_last_n_tests(n: int) -> Array[Dictionary]:
	var start_idx: int = maxi(0, _test_log.size() - n)
	return _test_log.slice(start_idx)

# ============================================================
# АНАЛИЗ АРХИВА ОТКАЗОВ
# ============================================================
func analyze_rejection_patterns() -> Dictionary:
	var patterns: Dictionary = {
		"too_strong": 0,
		"too_weak": 0,
		"too_difficult": 0,
		"boring": 0,
		"imba": 0,
		"other": 0
	}
	
	for entry: Dictionary in _test_log:
		if bool(entry.get("approved", true)):
			continue
		var reasons: Array = entry.get("details", {}).get("reasons", [])
		for reason: String in reasons:
			var reason_lower: String = reason.to_lower()
			if reason_lower.contains("слишком силён"):
				patterns["too_strong"] += 1
			elif reason_lower.contains("слишком слаб"):
				patterns["too_weak"] += 1
			elif reason_lower.contains("слож"):
				patterns["too_difficult"] += 1
			elif reason_lower.contains("интерес") or reason_lower.contains("скучн"):
				patterns["boring"] += 1
			elif reason_lower.contains("имб") or reason_lower.contains("бонус слишком"):
				patterns["imba"] += 1
			else:
				patterns["other"] += 1
	
	return patterns

# ============================================================
# ОЧИСТКА
# ============================================================
func clear_log() -> void:
	_test_log.clear()
	_total_tests = 0
	_approved_tests = 0
	_rejected_tests = 0
