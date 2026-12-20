class_name SaveThrowSystem
extends Node
# ============================================================
# СИСТЕМА СПАСБРОСКОВ
# Плохая История Игроков v8.7 "Эпоха Веры"
# ============================================================

# Типы спасбросков
enum SaveType {
	CONSTITUTION,  # Стойкость (жара, холод, яд, удушье)
	DEXTERITY,     # Ловкость (паутина, ловушки, огонь)
	WILLPOWER,     # Воля (проклятия, слепота, тишина)
	PERCEPTION     # Наблюдательность (засады, скрытые мобы)
}

# Результаты спасброска
enum SaveResult {
	CRITICAL_SUCCESS,  # 6 на кубике
	SUCCESS,           # >= целевого числа
	PARTIAL_SUCCESS,   # < на 1-2
	FAILURE,           # < на 3+
	CRITICAL_FAILURE   # 1 на кубике
}

# Сигналы
signal save_throw_completed(save_type: int, result: int, roll: int, total: int)
signal critical_success(save_type: int)
signal critical_failure(save_type: int)

# ============================================================
# ОСНОВНОЙ МЕТОД: СПАСБРОСОК
# ============================================================
func make_save_throw(
	save_type: SaveType,
	target_number: int,
	bonus: int = 0,
	artifact_bonus: int = 0,
	artifact_penalty: int = 0,
	class_modifier: int = 0
) -> Dictionary:
	# Бросок d6
	var roll: int = randi_range(1, 6)
	
	# Итоговый модификатор
	var total_modifier: int = bonus + artifact_bonus - artifact_penalty + class_modifier
	
	# Итоговый результат
	var total: int = roll + total_modifier
	
	# Определяем результат
	var result: SaveResult = _calculate_result(roll, total, target_number)
	
	# Эмитим сигнал
	save_throw_completed.emit(int(save_type), int(result), roll, total)
	
	# Критические результаты
	if result == SaveResult.CRITICAL_SUCCESS:
		critical_success.emit(int(save_type))
	elif result == SaveResult.CRITICAL_FAILURE:
		critical_failure.emit(int(save_type))
	
	# Возвращаем результат
	return {
		"save_type": save_type,
		"roll": roll,
		"modifier": total_modifier,
		"total": total,
		"target": target_number,
		"result": result,
		"success": result == SaveResult.CRITICAL_SUCCESS or result == SaveResult.SUCCESS,
		"partial": result == SaveResult.PARTIAL_SUCCESS,
		"failure": result == SaveResult.FAILURE or result == SaveResult.CRITICAL_FAILURE
	}

# ============================================================
# СПАСБРОСОК ДЛЯ МОБА
# ============================================================
func make_mob_save_throw(
	save_type: SaveType,
	target_number: int,
	mob_spd: int = 0,
	home_biome_bonus: bool = false
) -> Dictionary:
	# Мобы получают бонус от SPD
	var spd_bonus: int = int(float(mob_spd) / 2.0)
	
	# Если моб в родном биоме — автоматический успех
	if home_biome_bonus:
		return {
			"save_type": save_type,
			"roll": 6,
			"modifier": 0,
			"total": 999,
			"target": target_number,
			"result": SaveResult.CRITICAL_SUCCESS,
			"success": true,
			"partial": false,
			"failure": false,
			"auto_success": true
		}
	
	# Обычный спасбросок
	return make_save_throw(save_type, target_number, spd_bonus)

# ============================================================
# СПАСБРОСОК ДЛЯ ИГРОКА (в 5 раз сложнее)
# ============================================================
func make_player_save_throw(
	save_type: SaveType,
	target_number: int,
	bonus: int = 0,
	artifact_bonus: int = 0,
	artifact_penalty: int = 0,
	class_modifier: int = 0
) -> Dictionary:
	# Увеличиваем целевое число в 5 раз для игрока
	var player_target: int = target_number * 5
	
	return make_save_throw(
		save_type,
		player_target,
		bonus,
		artifact_bonus,
		artifact_penalty,
		class_modifier
	)

# ============================================================
# ВНУТРЕННИЕ МЕТОДЫ
# ============================================================
func _calculate_result(roll: int, total: int, target: int) -> SaveResult:
	# Критический провал (1 на кубике)
	if roll == 1:
		return SaveResult.CRITICAL_FAILURE
	
	# Критический успех (6 на кубике)
	if roll == 6:
		return SaveResult.CRITICAL_SUCCESS
	
	# Успех
	if total >= target:
		return SaveResult.SUCCESS
	
	# Частичный успех (разница 1-2)
	var difference: int = target - total
	if difference <= 2:
		return SaveResult.PARTIAL_SUCCESS
	
	# Провал (разница 3+)
	return SaveResult.FAILURE

# ============================================================
# УТИЛИТЫ
# ============================================================
func get_save_type_name(save_type: SaveType) -> String:
	match save_type:
		SaveType.CONSTITUTION: return "Стойкость"
		SaveType.DEXTERITY: return "Ловкость"
		SaveType.WILLPOWER: return "Воля"
		SaveType.PERCEPTION: return "Наблюдательность"
		_: return "???"

func get_result_name(result: SaveResult) -> String:
	match result:
		SaveResult.CRITICAL_SUCCESS: return "🌟 Критический успех"
		SaveResult.SUCCESS: return "✅ Успех"
		SaveResult.PARTIAL_SUCCESS: return "⚠️ Частичный успех"
		SaveResult.FAILURE: return "❌ Провал"
		SaveResult.CRITICAL_FAILURE: return "💀 Критический провал"
		_: return "???"

func get_save_throw_description(save_type: SaveType, result: Dictionary) -> String:
	var type_name: String = get_save_type_name(save_type)
	var result_name: String = get_result_name(result["result"])
	
	return "%s: d6(%d) + %d = %d (цель: %d) → %s" % [
		type_name,
		result["roll"],
		result["modifier"],
		result["total"],
		result["target"],
		result_name
	]
