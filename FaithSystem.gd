class_name FaithSystem
extends Node
# ============================================================
# СИСТЕМА ВЕРЫ МОБОВ
# Плохая История Игроков v8.7 "Эпоха Веры"
# ============================================================

# Сигналы
signal mob_became_believer(mob: MobData, stage: MobData.FaithStage)
signal mob_became_prophet(mob: MobData)
signal mob_became_believer_boss(mob: MobData)
signal faith_progress_checked(mob: MobData, chance: float)

# ============================================================
# ОСНОВНОЙ МЕТОД: ПРОВЕРКА ПРОГРЕССА ВЕРЫ
# ============================================================
func check_faith_progression(mob: MobData, nearby_believers: int = 0, has_prophet: bool = false) -> void:
	# Мобы с faith_affinity = 0 не могут стать верующими
	if mob.faith_affinity <= 0.0:
		return
	
	# Рассчитываем шанс
	var chance: float = calculate_faith_chance(mob, nearby_believers, has_prophet)
	
	# Эмитим сигнал
	faith_progress_checked.emit(mob, chance)
	
	# Бросок d100
	var roll: int = randi_range(1, 100)
	var success: bool = (roll / 100.0) <= chance
	
	if success:
		_advance_faith_stage(mob)

# ============================================================
# РАСЧЁТ ШАНСА ВЕРЫ
# ============================================================
func calculate_faith_chance(
	mob: MobData,
	nearby_believers: int = 0,
	has_prophet: bool = false,
	has_apostle: bool = false,
	has_believer_boss: bool = false,
	in_home_biome: bool = true
) -> float:
	# Базовый шанс = faith_affinity
	var base_chance: float = mob.faith_affinity
	
	# Модификаторы
	var modifier: float = 0.0
	
	# Благословения
	modifier += float(mob.blessings_count) * 0.10
	
	# Выжитые ходы
	modifier += float(mob.survived_turns) * 0.02
	
	# Убийства
	modifier += float(mob.kills) * 0.05
	
	# Верующие рядом
	modifier += float(nearby_believers) * 0.05
	
	# Пророк рядом
	if has_prophet:
		modifier += 0.15
	
	# Апостол рядом
	if has_apostle:
		modifier += 0.10
	
	# Верующий босс рядом
	if has_believer_boss:
		modifier += 0.20
	
	# В чужом биоме
	if not in_home_biome:
		modifier -= 0.10
	
	# Хаотичность (бросок d20)
	var chaos_roll: int = randi_range(1, 20)
	var chaos_modifier: float = float(chaos_roll) * 0.05
	
	# Итоговый шанс
	var final_chance: float = base_chance + modifier + chaos_modifier
	
	# Ограничения
	final_chance = clampf(final_chance, 0.05, 0.95)
	
	return final_chance

# ============================================================
# ПЕРЕХОД НА СЛЕДУЮЩУЮ СТАДИЮ
# ============================================================
func _advance_faith_stage(mob: MobData) -> void:
	var old_stage: MobData.FaithStage = mob.faith_stage
	var new_stage: MobData.FaithStage = old_stage
	
	match old_stage:
		MobData.FaithStage.NONE:
			new_stage = MobData.FaithStage.BLESSED
		MobData.FaithStage.BLESSED:
			if mob.survived_turns >= 3:
				new_stage = MobData.FaithStage.NOVICE
		MobData.FaithStage.NOVICE:
			if mob.survived_turns >= 5:
				new_stage = MobData.FaithStage.BELIEVER
		MobData.FaithStage.BELIEVER:
			if mob.survived_turns >= 10 and mob.kills >= 1:
				new_stage = MobData.FaithStage.ZEALOT
		MobData.FaithStage.ZEALOT:
			if mob.survived_turns >= 15 and mob.kills >= 3:
				new_stage = MobData.FaithStage.FANATIC
		MobData.FaithStage.FANATIC:
			# Пророк — первый верующий в биоме
			# Эта проверка делается отдельно
			pass
		MobData.FaithStage.PROPHET:
			if mob.kills >= 10:
				new_stage = MobData.FaithStage.APOSTLE
		MobData.FaithStage.APOSTLE:
			if mob.can_become_believer_boss():
				new_stage = MobData.FaithStage.BELIEVER_BOSS
	
	# Применяем новую стадию
	if new_stage != old_stage:
		mob.faith_stage = new_stage
		mob.is_believer = (new_stage >= MobData.FaithStage.BELIEVER)
		mob.is_prophet = (new_stage == MobData.FaithStage.PROPHET)
		mob.is_believer_boss = (new_stage == MobData.FaithStage.BELIEVER_BOSS)
		
		# Эмитим сигналы
		mob_became_believer.emit(mob, new_stage)
		
		if new_stage == MobData.FaithStage.PROPHET:
			mob_became_prophet.emit(mob)
		elif new_stage == MobData.FaithStage.BELIEVER_BOSS:
			mob_became_believer_boss.emit(mob)

# ============================================================
# ПРОВЕРКА НА ПРОРОКА
# ============================================================
func check_prophet_status(mob: MobData, is_first_believer_in_biome: bool) -> void:
	if mob.faith_stage == MobData.FaithStage.FANATIC and is_first_believer_in_biome:
		# Бросок d6: 1-3 = становится пророком
		var roll: int = randi_range(1, 6)
		if roll <= 3:
			mob.faith_stage = MobData.FaithStage.PROPHET
			mob.is_prophet = true
			mob_became_prophet.emit(mob)

# ============================================================
# ЗАРАЖЕНИЕ ИГРОКА (в 5 раз сложнее)
# ============================================================
func check_player_infection(
	player: PlayerPawn,
	nearby_believer_mob: MobData,
	nearby_prophet: bool = false,
	nearby_believer_boss: bool = false,
	believers_in_biome: int = 0,
	player_low_hp: bool = false,
	player_is_outcast: bool = false
) -> bool:
	# Базовый шанс = faith_affinity моба × 0.2 (в 5 раз меньше)
	var base_chance: float = nearby_believer_mob.faith_affinity * 0.2
	
	# Модификаторы
	var modifier: float = 0.0
	
	# Рядом с верующим мобом 3+ хода
	modifier += 0.10
	
	# Рядом с пророком
	if nearby_prophet:
		modifier += 0.20
	
	# Рядом с верующим боссом
	if nearby_believer_boss:
		modifier += 0.30
	
	# В биоме с 5+ верующими
	if believers_in_biome >= 5:
		modifier += 0.15
	
	# Низкое HP (<30%)
	if player_low_hp:
		modifier += 0.10
	
	# Изгой
	if player_is_outcast:
		modifier += 0.25
	
	# Хаотичность (бросок d20)
	var chaos_roll: int = randi_range(1, 20)
	var chaos_modifier: float = float(chaos_roll) * 0.05
	
	# Итоговый шанс
	var final_chance: float = base_chance + modifier + chaos_modifier
	final_chance = clampf(final_chance, 0.05, 0.95)
	
	# Бросок d100
	var roll: int = randi_range(1, 100)
	var success: bool = (roll / 100.0) <= final_chance
	
	if success:
		player.become_believer()
	
	return success

# ============================================================
# УТИЛИТЫ
# ============================================================
func get_faith_stage_name(stage: MobData.FaithStage) -> String:
	match stage:
		MobData.FaithStage.NONE: return "Обычный"
		MobData.FaithStage.BLESSED: return "Благословлённый"
		MobData.FaithStage.NOVICE: return "Послушник"
		MobData.FaithStage.BELIEVER: return "Верующий"
		MobData.FaithStage.ZEALOT: return "Ревностный"
		MobData.FaithStage.FANATIC: return "Фанатик"
		MobData.FaithStage.PROPHET: return "Пророк"
		MobData.FaithStage.APOSTLE: return "Апостол"
		MobData.FaithStage.BELIEVER_BOSS: return "Верующий босс"
		_: return "???"

func get_faith_income_per_round(stage: MobData.FaithStage) -> int:
	match stage:
		MobData.FaithStage.NONE: return 0
		MobData.FaithStage.BLESSED, MobData.FaithStage.NOVICE: return 1
		MobData.FaithStage.BELIEVER: return 2
		MobData.FaithStage.ZEALOT: return 3
		MobData.FaithStage.FANATIC: return 4
		MobData.FaithStage.PROPHET: return 5
		MobData.FaithStage.APOSTLE: return 7
		MobData.FaithStage.BELIEVER_BOSS: return 10
		_: return 0
