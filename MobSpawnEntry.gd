extends Resource
class_name MobSpawnEntry
# ============================================================
# ОДНА ЗАПИСЬ В ТАБЛИЦЕ СПАВНА МОБОВ
# Плохая История Игроков — Black Edition v7.0
# ============================================================

@export_group("Моб")
@export var mob: MobData = null  # ← Сюда перетаскиваешь MobData.tres

@export_group("Вероятность спавна")
@export_range(0.0, 1.0, 0.05) var spawn_chance: float = 0.3
# 1.0 = 100% (всегда спавнится)
# 0.5 = 50%
# 0.1 = 10%
# 0.01 = 1%

@export_group("Лимиты на биом")
@export_range(0, 10) var min_per_biome: int = 0  # Минимум на этом биоме
@export_range(0, 20) var max_per_biome: int = 3  # Максимум на этом биоме

@export_group("Глобальный лимит (на всю карту)")
@export_range(0, 100) var max_global: int = 10  # Максимум на всю карту

@export_group("Механика Вестника")
@export var requires_herald: bool = false  # Спавнится только если есть Вестник
@export_range(0, 10) var herald_bonus: int = 2  # Сколько дополнительных мобов спавнится с Вестником

@export_group("Требования к уровню игроков")
@export_range(0, 100) var min_player_level: int = 0  # Минимальный уровень игроков для спавна
@export_range(0, 100) var max_player_level: int = 999  # Максимальный уровень

@export_group("Дополнительно")
@export var spawn_only_at_night: bool = false  # Спавнится только ночью
@export var spawn_only_at_day: bool = false  # Спавнится только днём
@export var comment: String = ""  # Комментарий для себя

# ============================================================
# МЕТОДЫ
# ============================================================
func can_spawn(current_count_global: int, current_count_biome: int, is_night: bool, player_level: int, has_herald: bool) -> bool:
	# Проверка уровня игроков
	if player_level < min_player_level or player_level > max_player_level:
		return false
	
	# Проверка времени суток
	if spawn_only_at_night and not is_night:
		return false
	if spawn_only_at_day and is_night:
		return false
	
	# Проверка Вестника
	if requires_herald and not has_herald:
		return false
	
	# Проверка лимитов
	var effective_max_global: int = max_global
	if has_herald:
		effective_max_global += herald_bonus
	
	if current_count_global >= effective_max_global:
		return false
	
	if current_count_biome >= max_per_biome:
		return false
	
	# Бросок вероятности
	if randf() > spawn_chance:
		return false
	
	return true

func get_display_text() -> String:
	if not is_instance_valid(mob):
		return "[пусто]"
	
	var chance_str: String = "%.0f%%" % (spawn_chance * 100.0)
	var limits_str: String = "лимит: %d-%d/биом, %d глоб." % [min_per_biome, max_per_biome, max_global]
	
	var suffix: String = ""
	if spawn_only_at_night:
		suffix += " [ночь]"
	if spawn_only_at_day:
		suffix += " [день]"
	if requires_herald:
		suffix += " [вестник +%d]" % herald_bonus
	
	return "%s (%s) — %s%s" % [mob.mob_name, chance_str, limits_str, suffix]
