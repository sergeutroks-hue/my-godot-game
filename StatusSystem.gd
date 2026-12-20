class_name StatusSystem
extends Node
# ============================================================
# СИСТЕМА СТАТУСОВ БИОМОВ
# Применяется ТОЛЬКО при переходе между биомами
# Плохая История Игроков v8.7 "Эпоха Веры"
# ============================================================

# Ссылка на систему спасбросков
var _save_throw_system: SaveThrowSystem = null

# Сигналы
signal status_applied(biome_name: String, status_name: String, result: Dictionary)
signal status_immune(biome_name: String, entity_name: String)
signal status_bonus_applied(biome_name: String, entity_name: String, bonus: String)

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	_save_throw_system = SaveThrowSystem.new()
	add_child(_save_throw_system)

# ============================================================
# ОСНОВНОЙ МЕТОД: ПРОВЕРКА ПРИ ПЕРЕХОДЕ
# ============================================================
func check_biome_transition(
	entity: Node,
	from_biome: CardData,
	to_biome: CardData,
	is_player: bool = false
) -> Dictionary:
	# Если биомы одинаковые — проверка не нужна
	if from_biome == to_biome:
		return {"applied": false, "reason": "same_biome"}
	
	# Если в новом биоме нет статуса — проверка не нужна
	if not to_biome.has_status():
		return {"applied": false, "reason": "no_status"}
	
	# Получаем данные сущности
	var entity_data: Dictionary = _get_entity_data(entity)
	var home_biome: String = entity_data.get("home_biome", "")
	var spd: int = entity_data.get("spd", 0)
	var artifacts: Array = entity_data.get("artifacts", [])
	
	# Проверяем иммунитет (родной биом)
	if home_biome == to_biome.biome:
		status_immune.emit(to_biome.get_biome_display_name(), entity_data.get("name", "???"))
		return {"applied": false, "reason": "immune", "biome": to_biome.biome}
	
	# Применяем позитивные статусы (бонусы)
	if _is_positive_status(to_biome.status_type):
		_apply_positive_status(entity, to_biome, entity_data)
		return {"applied": true, "type": "bonus", "biome": to_biome.biome}
	
	# Негативный статус — делаем спасбросок
	var save_result: Dictionary = _make_biome_save_throw(
		to_biome,
		entity,
		is_player,
		home_biome,
		spd,
		artifacts
	)
	
	# Эмитим сигнал
	status_applied.emit(
		to_biome.get_biome_display_name(),
		to_biome.get_status_display_name(),
		save_result
	)
	
	return {
		"applied": true,
		"type": "save_throw",
		"biome": to_biome.biome,
		"status": to_biome.status_type,
		"result": save_result
	}

# ============================================================
# СПАСБРОСОК ПРОТИВ СТАТУСА БИОМА
# ============================================================
func _make_biome_save_throw(
	biome: CardData,
	_entity: Node,
	is_player: bool,
	home_biome: String,
	spd: int,
	artifacts: Array
) -> Dictionary:
	# Определяем тип спасброска
	var save_type: SaveThrowSystem.SaveType = _get_save_type_for_status(biome.status_type)
	
	# Получаем бонусы от артефактов
	var artifact_bonus: int = _get_artifact_bonus(artifacts, biome.status_type)
	var artifact_penalty: int = _get_artifact_penalty(artifacts, biome.status_type)
	
	# Делаем спасбросок
	var result: Dictionary
	if is_player:
		result = _save_throw_system.make_player_save_throw(
			save_type,
			biome.status_value,
			0,  # bonus
			artifact_bonus,
			artifact_penalty,
			0   # class_modifier
		)
	else:
		# Мобы: d6 + SPD/2
		var home_biome_bonus: bool = (home_biome == biome.biome)
		result = _save_throw_system.make_mob_save_throw(
			save_type,
			biome.status_value,
			spd,
			home_biome_bonus
		)
	
	# Добавляем информацию о статусе
	result["status_name"] = biome.get_status_display_name()
	result["status_value"] = biome.status_value
	result["biome_name"] = biome.get_biome_display_name()
	
	return result

# ============================================================
# ПРИМЕНЕНИЕ ПОЗИТИВНЫХ СТАТУСОВ
# ============================================================
func _apply_positive_status(_entity: Node, biome: CardData, entity_data: Dictionary) -> void:
	var bonus: String = ""
	
	match biome.status_type:
		CardData.StatusType.ATK_BONUS:
			bonus = "+%d ATK" % biome.status_value
		CardData.StatusType.DEF_BONUS:
			bonus = "+%d DEF" % biome.status_value
		CardData.StatusType.SPD_BONUS:
			bonus = "+%d SPD" % biome.status_value
	
	if not bonus.is_empty():
		status_bonus_applied.emit(biome.get_biome_display_name(), entity_data.get("name", "???"), bonus)

# ============================================================
# УТИЛИТЫ
# ============================================================
func _get_entity_data(entity: Node) -> Dictionary:
	if entity is PlayerPawn:
		return {
			"name": entity.character_name,
			"home_biome": "",  # У игроков нет родного биома
			"spd": entity.spd,
			"artifacts": entity.artifacts
		}
	elif entity is MobPawn:
		var mob_data: MobData = entity.mob_data
		return {
			"name": mob_data.get_display_name(),
			"home_biome": mob_data.home_biome,
			"spd": mob_data.spd,
			"artifacts": []  # У мобов нет артефактов
		}
	return {}

func _get_save_type_for_status(status_type: CardData.StatusType) -> SaveThrowSystem.SaveType:
	match status_type:
		CardData.StatusType.HEAT_DAMAGE, CardData.StatusType.COLD_DAMAGE, CardData.StatusType.POISON_DAMAGE, CardData.StatusType.SUFFOCATION:
			return SaveThrowSystem.SaveType.CONSTITUTION
		CardData.StatusType.SPD_PENALTY, CardData.StatusType.ATK_PENALTY:
			return SaveThrowSystem.SaveType.DEXTERITY
		CardData.StatusType.BLINDNESS, CardData.StatusType.SILENCE, CardData.StatusType.CURSED:
			return SaveThrowSystem.SaveType.WILLPOWER
		_:
			return SaveThrowSystem.SaveType.CONSTITUTION

func _is_positive_status(status_type: CardData.StatusType) -> bool:
	return status_type in [
		CardData.StatusType.ATK_BONUS,
		CardData.StatusType.DEF_BONUS,
		CardData.StatusType.SPD_BONUS,
		CardData.StatusType.SAFE_ZONE
	]

func _get_artifact_bonus(_artifacts: Array, _status_type: CardData.StatusType) -> int:
	var bonus: int = 0
	# Здесь будет логика проверки артефактов
	# Например: если артефакт имеет save_bonus_against = [status_type]
	return bonus

func _get_artifact_penalty(_artifacts: Array, _status_type: CardData.StatusType) -> int:
	var penalty: int = 0
	# Здесь будет логика проверки артефактов
	# Например: если артефакт имеет save_penalty_against = [status_type]
	return penalty
