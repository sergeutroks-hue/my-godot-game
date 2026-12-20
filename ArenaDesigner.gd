extends RefCounted
class_name ArenaDesigner

# ============================================================
# ПРОЕКТИРОВЩИК АРЕН
# Создаёт арены для боёв в зависимости от биома и моба.
# ============================================================

const ARENA_SIZE_SLOW: int = 12    # SPD <= 1
const ARENA_SIZE_MEDIUM: int = 10  # SPD 2-3
const ARENA_SIZE_FAST: int = 8     # SPD >= 4

func design_arena(biome: String, mob_spd: int) -> Dictionary:
	var size: int = ARENA_SIZE_MEDIUM
	if mob_spd <= 1:
		size = ARENA_SIZE_SLOW
	elif mob_spd >= 4:
		size = ARENA_SIZE_FAST

	# Препятствия занимают не более 35% арены
	var max_obstacles: int = int((size * size) * 0.35)
	var obstacles: int = mini(randi_range(3, 6), max_obstacles)

	var arena_data: Dictionary = {
		"size": size,
		"biome": biome,
		"obstacle_count": obstacles,
		"title": _get_biome_title(biome),
		"atk_bonus": 0,
		"spd_bonus": 0
	}

	# Применяем модификаторы биома
	match biome.to_lower():
		"swamp", "болото":
			arena_data["spd_bonus"] = -1
		"nether", "ад", "нижний мир":
			arena_data["atk_bonus"] = 1
		"end", "край":
			arena_data["spd_bonus"] = 1

	return arena_data

func _get_biome_title(biome: String) -> String:
	match biome.to_lower():
		"swamp", "болото": return "Гнилое Болото"
		"nether", "ад", "нижний мир": return "Пылающий Ад"
		"end", "край": return "Пустой Край"
		_: return "Неизвестные Земли"

func get_arena_description(arena_data: Dictionary) -> String:
	var title: String = arena_data.get("title", "Арена")
	var size: int = arena_data.get("size", 10)
	var obstacles: int = arena_data.get("obstacle_count", 0)
	var desc: String = "[b]%s[/b] (%dx%d, %d препятствий)" % [title, size, size, obstacles]
	
	var spd_bonus: int = arena_data.get("spd_bonus", 0)
	var atk_bonus: int = arena_data.get("atk_bonus", 0)
	
	if spd_bonus != 0:
		desc += " [color=#ffd166](SPD %+d)[/color]" % spd_bonus
	if atk_bonus != 0:
		desc += " [color=#ff5555](ATK %+d)[/color]" % atk_bonus
		
	return desc
