extends Node

# ============================================================
# БРОСОК КУБИКОВ
# Плохая История Игроков v8.7
# Утилита для всех бросков в игре: d4, d6, d8, d10, d12, d20, d100.
# Используется в спасбросках, инициативе, лут-таблицах, критах.
# ============================================================

# ============================================================
# СИГНАЛЫ
# ============================================================
signal dice_rolled(dice_type: int, count: int, results: Array[int], total: int)

# ============================================================
# ТИПЫ КУБИКОВ
# ============================================================
enum DiceType {
	D4 = 4,
	D6 = 6,
	D8 = 8,
	D10 = 10,
	D12 = 12,
	D20 = 20,
	D100 = 100
}

# ============================================================
# НАСТРОЙКИ В ИНСПЕКТОРЕ
# ============================================================
@export_group("⚙️ Общие")
@export var log_rolls: bool = false  # Логировать все броски
@export var use_true_random: bool = false  # Использовать RandomNumberGenerator для лучшего рандома

# ============================================================
# ВНУТРЕННИЕ ПЕРЕМЕННЫЕ
# ============================================================
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _roll_history: Array[Dictionary] = []  # История бросков для отладки

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	_rng.randomize()
	print("✅ DiceRoller готов")

# ============================================================
# ОСНОВНЫЕ МЕТОДЫ БРОСКА
# ============================================================

func roll_d4() -> int:
	"""Бросок d4."""
	return _roll_single(DiceType.D4)

func roll_d6() -> int:
	"""Бросок d6."""
	return _roll_single(DiceType.D6)

func roll_d8() -> int:
	"""Бросок d8."""
	return _roll_single(DiceType.D8)

func roll_d10() -> int:
	"""Бросок d10."""
	return _roll_single(DiceType.D10)

func roll_d12() -> int:
	"""Бросок d12."""
	return _roll_single(DiceType.D12)

func roll_d20() -> int:
	"""Бросок d20."""
	return _roll_single(DiceType.D20)

func roll_d100() -> int:
	"""Бросок d100 (процентный)."""
	return _roll_single(DiceType.D100)

# ============================================================
# МНОЖЕСТВЕННЫЕ БРОСКИ
# ============================================================

func roll_multiple(dice_type: int, count: int) -> Array[int]:
	"""Бросает несколько кубиков одного типа. Возвращает массив результатов."""
	if count <= 0:
		return []
	
	var results: Array[int] = []
	for i in range(count):
		results.append(_roll_single(dice_type))
	
	var total: int = _sum_array(results)
	dice_rolled.emit(dice_type, count, results, total)
	
	if log_rolls:
		_log("🎲 %dd%d = %s (всего: %d)" % [count, dice_type, str(results), total])
	
	_add_to_history("%dd%d" % [count, dice_type], results, total)
	
	return results

func roll_with_modifier(dice_type: int, modifier: int) -> Dictionary:
	"""Бросок кубика с модификатором. Возвращает {roll, modifier, total}."""
	var roll: int = _roll_single(dice_type)
	var total: int = roll + modifier
	
	var result: Dictionary = {
		"roll": roll,
		"modifier": modifier,
		"total": total,
		"dice_type": dice_type
	}
	
	if log_rolls:
		_log("🎲 d%d(%d) %+d = %d" % [dice_type, roll, modifier, total])
	
	_add_to_history("d%d%+d" % [dice_type, modifier], [roll], total)
	
	return result

func roll_advantage(dice_type: int) -> int:
	"""Бросок с преимуществом (берёт больший из двух)."""
	var roll1: int = _roll_single(dice_type)
	var roll2: int = _roll_single(dice_type)
	var result: int = max(roll1, roll2)
	
	if log_rolls:
		_log("🎲 Преимущество d%d: %d, %d → %d" % [dice_type, roll1, roll2, result])
	
	_add_to_history("d%d(adv)" % dice_type, [roll1, roll2], result)
	return result

func roll_disadvantage(dice_type: int) -> int:
	"""Бросок с помехой (берёт меньший из двух)."""
	var roll1: int = _roll_single(dice_type)
	var roll2: int = _roll_single(dice_type)
	var result: int = min(roll1, roll2)
	
	if log_rolls:
		_log("🎲 Помеха d%d: %d, %d → %d" % [dice_type, roll1, roll2, result])
	
	_add_to_history("d%d(dis)" % dice_type, [roll1, roll2], result)
	return result

# ============================================================
# СПАСБРОСКИ (D&D-стиль)
# ============================================================

func saving_throw(dice_type: int, difficulty: int, modifier: int = 0) -> Dictionary:
	"""Спасбросок. Возвращает {roll, total, difficulty, success, critical}."""
	var roll: int = _roll_single(dice_type)
	var total: int = roll + modifier
	var success: bool = total >= difficulty
	var critical: bool = (roll == dice_type)  # Натуральный максимум = критический успех
	
	var result: Dictionary = {
		"roll": roll,
		"modifier": modifier,
		"total": total,
		"difficulty": difficulty,
		"success": success,
		"critical": critical,
		"critical_fail": (roll == 1)  # Натуральная единица = критический провал
	}
	
	if log_rolls:
		var status: String = "✅" if success else "❌"
		if critical:
			status = "🌟 КРИТ!"
		elif result["critical_fail"]:
			status = "💀 КРИТ. ПРОВАЛ!"
		_log("%s Спасбросок d%d: %d %+d = %d vs %d" % [status, dice_type, roll, modifier, total, difficulty])
	
	_add_to_history("save d%d vs %d" % [dice_type, difficulty], [roll], total)
	
	return result

# ============================================================
# ИНИЦИАТИВА (специальный бросок для боёв)
# ============================================================

func roll_initiative(spd: int, ally_count: int, enemy_count: int, base: int = 150) -> int:
	"""Бросок инициативы по формуле: d20 + SPD + (союзники×2) - враги + база."""
	var roll: int = roll_d20()
	var initiative: int = base + roll + spd + (ally_count * 2) - enemy_count
	
	if log_rolls:
		_log("🎯 Инициатива: d20(%d) + SPD(%d) + союзники(%d) - враги(%d) + база(%d) = %d" % 
			[roll, spd, ally_count * 2, enemy_count, base, initiative])
	
	return initiative

# ============================================================
# ЛУТ-ТАБЛИЦА
# ============================================================

func roll_loot_rarity() -> String:
	"""Определяет редкость лута по шансам."""
	var roll: int = roll_d100()
	
	if roll <= 2:
		return "legendary"   # 2%
	elif roll <= 10:
		return "epic"        # 8%
	elif roll <= 30:
		return "rare"        # 20%
	elif roll <= 60:
		return "uncommon"    # 30%
	else:
		return "common"      # 40%

func roll_essence_count(min_count: int, max_count: int) -> int:
	"""Определяет количество выпавших эссенций."""
	return randi_range(min_count, max_count)

# ============================================================
# ВНУТРЕННИЕ МЕТОДЫ
# ============================================================

func _roll_single(dice_type: int) -> int:
	"""Бросает один кубик указанного типа."""
	if use_true_random:
		return _rng.randi_range(1, dice_type)
	else:
		return randi() % dice_type + 1

func _sum_array(arr: Array[int]) -> int:
	"""Суммирует массив чисел."""
	var total: int = 0
	for n in arr:
		total += n
	return total

func _add_to_history(description: String, results: Array[int], total: int) -> void:
	"""Добавляет бросок в историю."""
	_roll_history.append({
		"description": description,
		"results": results,
		"total": total,
		"turn": _get_current_turn()
	})
	
	# Ограничиваем историю
	if _roll_history.size() > 100:
		_roll_history.pop_front()

func _get_current_turn() -> int:
	"""Получает текущий ход из TurnOrderSystem."""
	var turn_order: Node = get_node_or_null("/root/TurnOrderManager")
	if turn_order != null and turn_order.has_method("get_current_turn"):
		return turn_order.call("get_current_turn")
	return 0

func _log(message: String) -> void:
	print("🎲 " + message)

# ============================================================
# ИСТОРИЯ БРОСКОВ
# ============================================================

func get_roll_history() -> Array[Dictionary]:
	"""Возвращает историю бросков."""
	return _roll_history.duplicate()

func clear_roll_history() -> void:
	"""Очищает историю бросков."""
	_roll_history.clear()

func get_last_roll() -> Dictionary:
	"""Возвращает последний бросок."""
	if _roll_history.is_empty():
		return {}
	return _roll_history[-1]
