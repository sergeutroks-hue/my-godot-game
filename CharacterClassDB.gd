extends Node
# ============================================================
# БАЗА ДАННЫХ КЛАССОВ И ПРЕДЫСТОРИЙ
# Плохая История Игроков — Black Edition v7.0
# 12 классов × 3 предыстории = 36 комбинаций
# ============================================================

signal class_db_loaded()

# ============================================================
# КОНСТАНТЫ
# ============================================================
const CLASS_LIST: Array[String] = [
	"Воин", "Лучник", "Маг", "Плут", "Жрец", "Следопыт",
	"Паладин", "Варвар", "Чародей", "Друид", "Монах", "Бард"
]

const BACKGROUND_LIST: Array[String] = [
	"Благородный", "Бродяга", "Мудрец"
]

# ============================================================
# ХРАНИЛИЩЕ ДАННЫХ
# ============================================================
var classes: Dictionary = {}
var class_descriptions: Dictionary = {}
var class_abilities: Dictionary = {}

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	_initialize_classes()
	_initialize_descriptions()
	_initialize_abilities()
	emit_signal("class_db_loaded")
	print("✅ CharacterClassDB загружен: %d классов × %d предысторий = %d комбинаций" % [
		CLASS_LIST.size(), BACKGROUND_LIST.size(),
		CLASS_LIST.size() * BACKGROUND_LIST.size()
	])

func _initialize_classes() -> void:
	# Базовые статы классов (HP, ATK, SPD, DEF)
	var class_stats: Dictionary = {
		"Воин":      {"hp": 14, "atk": 3, "spd": 2, "defense": 2},
		"Лучник":    {"hp": 10, "atk": 3, "spd": 3, "defense": 1},
		"Маг":       {"hp": 8,  "atk": 4, "spd": 2, "defense": 0},
		"Плут":      {"hp": 10, "atk": 2, "spd": 4, "defense": 1},
		"Жрец":      {"hp": 12, "atk": 1, "spd": 2, "defense": 1},
		"Следопыт":  {"hp": 12, "atk": 2, "spd": 3, "defense": 1},
		"Паладин":   {"hp": 16, "atk": 3, "spd": 2, "defense": 3},
		"Варвар":    {"hp": 18, "atk": 4, "spd": 3, "defense": 1},
		"Чародей":   {"hp": 7,  "atk": 5, "spd": 2, "defense": 0},
		"Друид":     {"hp": 11, "atk": 2, "spd": 3, "defense": 1},
		"Монах":     {"hp": 10, "atk": 3, "spd": 4, "defense": 2},
		"Бард":      {"hp": 9,  "atk": 2, "spd": 3, "defense": 1}
	}
	
	for c_name: String in CLASS_LIST:
		classes[c_name] = {}
		for bg: String in BACKGROUND_LIST:
			var base_stats: Dictionary = class_stats[c_name]
			var bg_bonus: Dictionary = _get_background_bonus(bg)
			
			classes[c_name][bg] = {
				"hp": int(base_stats["hp"]) + int(bg_bonus["hp"]),
				"atk": int(base_stats["atk"]) + int(bg_bonus["atk"]),
				"spd": int(base_stats["spd"]) + int(bg_bonus["spd"]),
				"defense": int(base_stats["defense"]) + int(bg_bonus["defense"]),
				"description": _build_description(c_name, bg),
				"background": bg,
				"class_name": c_name
			}

func _get_background_bonus(bg: String) -> Dictionary:
	match bg:
		"Благородный":
			return {"hp": 1, "atk": 0, "spd": 0, "defense": 1}
		"Бродяга":
			return {"hp": 0, "atk": 1, "spd": 1, "defense": 0}
		"Мудрец":
			return {"hp": 1, "atk": 1, "spd": 0, "defense": 0}
		_:
			return {"hp": 0, "atk": 0, "spd": 0, "defense": 0}

func _build_description(c_name: String, bg: String) -> String:
	return "%s с прошлым: %s" % [c_name, bg]

func _initialize_descriptions() -> void:
	class_descriptions = {
		"Воин":      "Мастер ближнего боя. Высокая защита и здоровье.",
		"Лучник":    "Стрелок дальнего боя. Быстрый и меткий.",
		"Маг":       "Повелитель стихий. Мощные заклинания, но хрупок.",
		"Плут":      "Мастер скрытности и критических ударов.",
		"Жрец":      "Целитель и защитник. Лечит союзников.",
		"Следопыт":  "Охотник и разведчик. Знает все биомы.",
		"Паладин":   "Святой воин. Сочетает атаку и защиту.",
		"Варвар":    "Яростный боец. Огромное здоровье и урон.",
		"Чародей":   "Мастер магии крови. Самый мощный, но хрупкий.",
		"Друид":     "Хранитель природы. Превращается в животных.",
		"Монах":     "Мастер боевых искусств. Быстрые удары.",
		"Бард":      "Вдохновитель. Усиливает союзников."
	}

func _initialize_abilities() -> void:
	class_abilities = {
		"Воин":      {"passive": "Блок: -2 урона раз за ход", "active": "Рывок: +2 шага"},
		"Лучник":    {"passive": "Дальний бой без штрафа", "active": "Двойной выстрел"},
		"Маг":       {"passive": "1 заклинание за бой", "active": "Огненный шар"},
		"Плут":      {"passive": "Крит = двойной урон", "active": "Удар в спину"},
		"Жрец":      {"passive": "Лечение союзника 1 раз за ход", "active": "Святой свет"},
		"Следопыт":  {"passive": "+1 шаг в знакомом биоме", "active": "Ловушка"},
		"Паладин":   {"passive": "Святая аура: союзники +1 DEF", "active": "Божественный удар"},
		"Варвар":    {"passive": "Ярость: +2 ATK, -1 DEF", "active": "Берсерк"},
		"Чародей":   {"passive": "3 заклинания, но хрупкий", "active": "Тёмная магия"},
		"Друид":     {"passive": "Превращение в животное", "active": "Призыв зверя"},
		"Монах":     {"passive": "2 атаки за 1 ОД", "active": "Вихрь ударов"},
		"Бард":      {"passive": "Бафф союзникам +1 ко всем статам", "active": "Песнь победы"}
	}

# ============================================================
# ПУБЛИЧНЫЕ МЕТОДЫ
# ============================================================

# Получить статы конкретного класса + предыстории
func get_class_stats(c_name: String, bg: String = "Бродяга") -> Dictionary:
	if classes.has(c_name) and classes[c_name].has(bg):
		return classes[c_name][bg]
	
	return {"hp": 10, "atk": 2, "spd": 2, "defense": 0, "description": "Неизвестный класс"}

# Получить описание класса
func get_class_description(c_name: String) -> String:
	if class_descriptions.has(c_name):
		return str(class_descriptions[c_name])
	return "Описание недоступно"

# Получить способности класса
func get_class_abilities(c_name: String) -> Dictionary:
	if class_abilities.has(c_name):
		return class_abilities[c_name]
	return {"passive": "Нет", "active": "Нет"}

# Получить все комбинации классов и предысторий
func get_all_playable_characters() -> Array:
	var result: Array = []
	for c_name: String in CLASS_LIST:
		for bg: String in BACKGROUND_LIST:
			if classes.has(c_name) and classes[c_name].has(bg):
				result.append({
					"class_name": c_name,
					"background": bg,
					"data": classes[c_name][bg]
				})
	return result

# Получить список всех классов
func get_all_classes() -> Array[String]:
	return CLASS_LIST

# Получить список всех предысторий
func get_all_backgrounds() -> Array[String]:
	return BACKGROUND_LIST

# Создать готового персонажа
func create_character(c_name: String, bg: String, character_name: String) -> Dictionary:
	var stats: Dictionary = get_class_stats(c_name, bg)
	var abilities: Dictionary = get_class_abilities(c_name)
	var description: String = get_class_description(c_name)
	
	return {
		"character_name": character_name,
		"class_name": c_name,
		"background": bg,
		"max_hp": int(stats["hp"]),
		"atk": int(stats["atk"]),
		"spd": int(stats["spd"]),
		"defense": int(stats["defense"]),
		"description": "%s\n\n%s" % [description, stats["description"]],
		"passive_ability": str(abilities["passive"]),
		"active_ability": str(abilities["active"])
	}

# Получить случайный класс
func get_random_class() -> String:
	if CLASS_LIST.is_empty():
		return "Воин"
	return CLASS_LIST[randi() % CLASS_LIST.size()]

# Получить случайную предысторию
func get_random_background() -> String:
	if BACKGROUND_LIST.is_empty():
		return "Бродяга"
	return BACKGROUND_LIST[randi() % BACKGROUND_LIST.size()]
