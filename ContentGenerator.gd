extends Node

# ============================================================
# ГЕНЕРАТОР КОНТЕНТА
# Плохая История Игроков v8.7
# Автоматически создаёт все .tres файлы
# ============================================================

# Пути для сохранения
const DATA_PATH: String = "res://data/"
const ITEMS_PATH: String = "res://data/items/"
const FATE_CARDS_PATH: String = "res://data/fate_cards/"
const CHARACTERS_PATH: String = "res://data/characters/"
const BLUEPRINTS_PATH: String = "res://data/blueprints/"
const BUILDINGS_PATH: String = "res://data/buildings/"
const LOOT_TABLES_PATH: String = "res://data/loot_tables/"
const SPAWN_TABLES_PATH: String = "res://data/spawn_tables/"

# ============================================================
# ГЛАВНЫЙ МЕТОД
# ============================================================
func generate_all_content() -> void:
	print("🎨 Начинаем генерацию контента...")
	
	# Создаём папки
	_ensure_directory(ITEMS_PATH)
	_ensure_directory(FATE_CARDS_PATH)
	_ensure_directory(CHARACTERS_PATH)
	_ensure_directory(BLUEPRINTS_PATH)
	_ensure_directory(BUILDINGS_PATH)
	_ensure_directory(LOOT_TABLES_PATH)
	_ensure_directory(SPAWN_TABLES_PATH)
	
	# Генерируем контент
	_generate_items()
	_generate_fate_cards()
	_generate_characters()
	_generate_blueprints()
	_generate_buildings()
	_generate_loot_tables()
	_generate_spawn_tables()
	
	print("✅ Генерация контента завершена!")
	print("📊 Всего создано файлов: %d" % _count_files())

# ============================================================
# ПРЕДМЕТЫ (30+ штук)
# ============================================================
func _generate_items() -> void:
	print("⚔️ Генерируем предметы...")
	
	# Ресурсы
	var resources: Array[Dictionary] = [
		{"name": "Дерево", "desc": "Базовый строительный материал", "value": 1, "stack": 99},
		{"name": "Камень", "desc": "Твёрдый материал для построек", "value": 2, "stack": 99},
		{"name": "Железо", "desc": "Металл для оружия и брони", "value": 5, "stack": 99},
		{"name": "Золото", "desc": "Драгоценный металл", "value": 10, "stack": 99},
		{"name": "Алмаз", "desc": "Самый твёрдый материал", "value": 25, "stack": 99},
		{"name": "Уголь", "desc": "Топливо для печи", "value": 1, "stack": 99},
		{"name": "Нить", "desc": "Для лука и ловушек", "value": 1, "stack": 99},
		{"name": "Кожа", "desc": "Материал для брони", "value": 3, "stack": 99}
	]
	
	for i in range(resources.size()):
		var item: ItemData = ItemData.new()
		item.item_name = resources[i]["name"]
		item.description = resources[i]["desc"]
		item.category = ItemData.ItemCategory.RESOURCE
		item.trade_value = resources[i]["value"]
		item.stackable = true
		item.max_stack = resources[i]["stack"]
		_save_resource(item, ITEMS_PATH + "resource_%d.tres" % i)
	
	# Оружие
	var weapons: Array[Dictionary] = [
		{"name": "Деревянный меч", "atk": 1, "value": 5},
		{"name": "Каменный меч", "atk": 2, "value": 10},
		{"name": "Железный меч", "atk": 3, "value": 20},
		{"name": "Алмазный меч", "atk": 5, "value": 50},
		{"name": "Лук", "atk": 2, "value": 15},
		{"name": "Арбалет", "atk": 4, "value": 30}
	]
	
	for i in range(weapons.size()):
		var item: ItemData = ItemData.new()
		item.item_name = weapons[i]["name"]
		item.description = "Оружие ближнего/дальнего боя"
		item.category = ItemData.ItemCategory.EQUIPMENT
		item.equip_slot = ItemData.EquipSlot.HAND
		item.atk_bonus = weapons[i]["atk"]
		item.trade_value = weapons[i]["value"]
		_save_resource(item, ITEMS_PATH + "weapon_%d.tres" % i)
	
	# Броня
	var armors: Array[Dictionary] = [
		{"name": "Кожаный шлем", "def": 1, "slot": "HEAD", "value": 10},
		{"name": "Кожаный нагрудник", "def": 2, "slot": "CHEST", "value": 20},
		{"name": "Железный шлем", "def": 2, "slot": "HEAD", "value": 25},
		{"name": "Железный нагрудник", "def": 3, "slot": "CHEST", "value": 40},
		{"name": "Алмазный шлем", "def": 3, "slot": "HEAD", "value": 60},
		{"name": "Алмазный нагрудник", "def": 5, "slot": "CHEST", "value": 100}
	]
	
	for i in range(armors.size()):
		var item: ItemData = ItemData.new()
		item.item_name = armors[i]["name"]
		item.description = "Защитная экипировка"
		item.category = ItemData.ItemCategory.EQUIPMENT
		item.def_bonus = armors[i]["def"]
		item.trade_value = armors[i]["value"]
		_save_resource(item, ITEMS_PATH + "armor_%d.tres" % i)
	
	# Еда
	var foods: Array[Dictionary] = [
		{"name": "Хлеб", "heal": 3, "value": 3},
		{"name": "Жареное мясо", "heal": 5, "value": 5},
		{"name": "Золотое яблоко", "heal": 10, "value": 20}
	]
	
	for i in range(foods.size()):
		var item: ItemData = ItemData.new()
		item.item_name = foods[i]["name"]
		item.description = "Восстанавливает здоровье"
		item.category = ItemData.ItemCategory.FOOD
		item.heal_amount = foods[i]["heal"]
		item.trade_value = foods[i]["value"]
		_save_resource(item, ITEMS_PATH + "food_%d.tres" % i)
	
	# Зелья
	var potions: Array[Dictionary] = [
		{"name": "Зелье лечения", "heal": 8, "value": 15},
		{"name": "Зелье силы", "atk": 3, "duration": 3, "value": 25},
		{"name": "Зелье скорости", "spd": 2, "duration": 3, "value": 20}
	]
	
	for i in range(potions.size()):
		var item: ItemData = ItemData.new()
		item.item_name = potions[i]["name"]
		item.description = "Магическое зелье"
		item.category = ItemData.ItemCategory.EQUIPMENT  # Зелья как экипировка
		item.heal_amount = potions[i].get("heal", 0)
		item.atk_bonus = potions[i].get("atk", 0)
		item.spd_bonus = potions[i].get("spd", 0)
		item.trade_value = potions[i]["value"]
		_save_resource(item, ITEMS_PATH + "potion_%d.tres" % i)
	
	# Артефакты
	var artifacts: Array[Dictionary] = [
		{"name": "Тотем бессмертия", "rarity": "LEGENDARY", "value": 500},
		{"name": "Элитры", "rarity": "EPIC", "spd": 3, "value": 300},
		{"name": "Яйцо дракона", "rarity": "LEGENDARY", "value": 1000},
		{"name": "Звезда Незера", "rarity": "EPIC", "value": 400}
	]
	
	for i in range(artifacts.size()):
		var item: ItemData = ItemData.new()
		item.item_name = artifacts[i]["name"]
		item.description = "Мощный артефакт"
		item.category = ItemData.ItemCategory.ARTIFACT
		item.trade_value = artifacts[i]["value"]
		_save_resource(item, ITEMS_PATH + "artifact_%d.tres" % i)
	
	print("  ✅ Создано %d предметов" % (resources.size() + weapons.size() + armors.size() + foods.size() + potions.size() + artifacts.size()))

# ============================================================
# КАРТЫ СУДЬБЫ (8 штук)
# ============================================================
func _generate_fate_cards() -> void:
	print("🎴 Генерируем карты судьбы...")
	
	var cards: Array[Dictionary] = [
		{"name": "Благословение", "type": 4, "value": 5, "positive": true, "cost": 5.0},
		{"name": "Проклятие", "type": 5, "value": 3, "positive": false, "cost": 5.0},
		{"name": "Нашествие", "type": 6, "value": 3, "positive": false, "cost": 8.0},
		{"name": "Сокровище", "type": 2, "value": 10, "positive": true, "cost": 6.0},
		{"name": "Торговец", "type": 7, "value": 1, "positive": true, "cost": 7.0},
		{"name": "Портал", "type": 1, "value": 5, "positive": false, "cost": 9.0},
		{"name": "Буря", "type": 6, "value": 2, "positive": false, "cost": 8.0},
		{"name": "Артефакт", "type": 2, "value": 1, "positive": true, "cost": 10.0}
	]
	
	for i in range(cards.size()):
		var card: FateCardData = FateCardData.new()
		card.card_name = cards[i]["name"]
		card.effect_type = cards[i]["type"]
		card.effect_value = cards[i]["value"]
		card.is_positive = cards[i]["positive"]
		card.is_negative = not cards[i]["positive"]
		card.influence_cost = cards[i]["cost"]
		card.description = "Эффект карты судьбы"
		_save_resource(card, FATE_CARDS_PATH + "fate_card_%d.tres" % i)
	
	print("  ✅ Создано %d карт судьбы" % cards.size())

# ============================================================
# ПЕРСОНАЖИ (12 классов)
# ============================================================
func _generate_characters() -> void:
	print("👤 Генерируем персонажей...")
	
	var characters: Array[Dictionary] = [
		{"name": "Воин", "class": 0, "hp": 15, "atk": 3, "def": 2, "spd": 2},
		{"name": "Лучник", "class": 1, "hp": 10, "atk": 4, "def": 1, "spd": 3},
		{"name": "Маг", "class": 2, "hp": 8, "atk": 5, "def": 0, "spd": 2},
		{"name": "Разбойник", "class": 3, "hp": 10, "atk": 4, "def": 1, "spd": 4},
		{"name": "Паладин", "class": 4, "hp": 14, "atk": 2, "def": 3, "spd": 2},
		{"name": "Некромант", "class": 5, "hp": 9, "atk": 4, "def": 1, "spd": 2},
		{"name": "Берсерк", "class": 6, "hp": 16, "atk": 5, "def": 1, "spd": 3},
		{"name": "Друид", "class": 7, "hp": 11, "atk": 3, "def": 1, "spd": 3},
		{"name": "Монах", "class": 8, "hp": 10, "atk": 3, "def": 2, "spd": 3},
		{"name": "Варвар", "class": 9, "hp": 18, "atk": 4, "def": 1, "spd": 2},
		{"name": "Шаман", "class": 10, "hp": 11, "atk": 3, "def": 1, "spd": 2},
		{"name": "Бард", "class": 11, "hp": 10, "atk": 2, "def": 1, "spd": 3}
	]
	
	for i in range(characters.size()):
		var char: CharacterData = CharacterData.new()
		char.character_name = characters[i]["name"]
		char.character_class = characters[i]["class"]
		char.max_hp = characters[i]["hp"]
		char.atk = characters[i]["atk"]
		char.defense = characters[i]["def"]
		char.spd = characters[i]["spd"]
		_save_resource(char, CHARACTERS_PATH + "character_%d.tres" % i)
	
	print("  ✅ Создано %d персонажей" % characters.size())

# ============================================================
# ЧЕРТЕЖИ (5 штук)
# ============================================================
func _generate_blueprints() -> void:
	print("🔨 Генерируем чертежи...")
	
	var blueprints: Array[Dictionary] = [
		{"name": "Железный меч", "output": "weapon_2", "resources": {"iron": 3, "wood": 1}},
		{"name": "Железная броня", "output": "armor_3", "resources": {"iron": 5, "leather": 2}},
		{"name": "Алмазный меч", "output": "weapon_3", "resources": {"diamond": 2, "iron": 1}},
		{"name": "Зелье лечения", "output": "potion_0", "resources": {"herb": 2, "water": 1}},
		{"name": "Лук", "output": "weapon_4", "resources": {"wood": 3, "string": 1}}
	]
	
	for i in range(blueprints.size()):
		var bp: BlueprintData = BlueprintData.new()
		bp.blueprint_name = blueprints[i]["name"]
		bp.description = "Рецепт крафта"
		bp.required_resources = blueprints[i]["resources"]
		bp.action_cost = 1
		_save_resource(bp, BLUEPRINTS_PATH + "blueprint_%d.tres" % i)
	
	print("  ✅ Создано %d чертежей" % blueprints.size())

# ============================================================
# РАЙОНЫ ДЕРЕВНИ (9 штук)
# ============================================================
func _generate_buildings() -> void:
	print("🏘️ Генерируем районы деревни...")
	
	var buildings: Array[Dictionary] = [
		{"name": "Хижина торговца", "type": 0, "cost": 0, "effect": "trader_frequency"},
		{"name": "Дом игрока", "type": 0, "cost": 0, "effect": "respawn_point"},
		{"name": "Ферма", "type": 0, "cost": 50, "effect": "ration_production"},
		{"name": "Кузница", "type": 0, "cost": 150, "effect": "crafting"},
		{"name": "Казармы", "type": 0, "cost": 200, "effect": "mob_card_ordering"},
		{"name": "Библиотека", "type": 0, "cost": 250, "effect": "scroll_deck"},
		{"name": "Рынок", "type": 0, "cost": 300, "effect": "trader_every_turn"},
		{"name": "Стена", "type": 0, "cost": 100, "effect": "defense"},
		{"name": "Адский интегратор", "type": 0, "cost": 500, "effect": "nether_access"}
	]
	
	for i in range(buildings.size()):
		var building: BuildingData = BuildingData.new()
		building.building_name = buildings[i]["name"]
		building.building_type = BuildingData.BuildingType.STRUCTURE
		building.effect_description = buildings[i]["effect"]
		building.gold_cost = buildings[i]["cost"]
		building.durability = 100
		_save_resource(building, BUILDINGS_PATH + "building_%d.tres" % i)
	
	print("  ✅ Создано %d районов" % buildings.size())

# ============================================================
# ТАБЛИЦЫ ЛУТА (7 штук)
# ============================================================
func _generate_loot_tables() -> void:
	print("🎲 Генерируем таблицы лута...")
	
	var tables: Array[Dictionary] = [
		{"name": "Лут зомби", "entries": [{"item": "resource_0", "chance": 0.8, "min": 1, "max": 2}]},
		{"name": "Лут скелета", "entries": [{"item": "resource_1", "chance": 0.9, "min": 1, "max": 3}]},
		{"name": "Лут крипера", "entries": [{"item": "resource_5", "chance": 0.8, "min": 1, "max": 2}]},
		{"name": "Лут паука", "entries": [{"item": "resource_6", "chance": 0.7, "min": 1, "max": 3}]},
		{"name": "Лут эндермена", "entries": [{"item": "resource_3", "chance": 0.5, "min": 1, "max": 1}]},
		{"name": "Лут вардена", "entries": [{"item": "artifact_2", "chance": 1.0, "min": 1, "max": 1}]},
		{"name": "Лут дракона", "entries": [{"item": "artifact_2", "chance": 1.0, "min": 1, "max": 1}]}
	]
	
	for i in range(tables.size()):
		var table: LootTableData = LootTableData.new()
		table.table_name = tables[i]["name"]
		# Здесь нужно создать LootEntry для каждого предмета
		# Упрощённо: сохраняем пустую таблицу
		_save_resource(table, LOOT_TABLES_PATH + "loot_table_%d.tres" % i)
	
	print("  ✅ Создано %d таблиц лута" % tables.size())

# ============================================================
# ТАБЛИЦЫ СПАВНА (4 штуки)
# ============================================================
func _generate_spawn_tables() -> void:
	print("👹 Генерируем таблицы спавна...")
	
	var tables: Array[Dictionary] = [
		{"name": "Спавн равнин", "mobs": ["zombie", "skeleton", "cow"]},
		{"name": "Спавн леса", "mobs": ["spider", "skeleton", "zombie"]},
		{"name": "Спавн ада", "mobs": ["blaze", "piglin", "magma_slime"]},
		{"name": "Спавн края", "mobs": ["enderman", "ender_dragon"]}
	]
	
	for i in range(tables.size()):
		var table: MobSpawnTable = MobSpawnTable.new()
		table.table_name = tables[i]["name"]
		# Здесь нужно создать MobSpawnEntry для каждого моба
		# Упрощённо: сохраняем пустую таблицу
		_save_resource(table, SPAWN_TABLES_PATH + "spawn_table_%d.tres" % i)
	
	print("  ✅ Создано %d таблиц спавна" % tables.size())

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# ============================================================
func _ensure_directory(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		DirAccess.make_dir_recursive_absolute(path)

func _save_resource(resource: Resource, path: String) -> void:
	var error: int = ResourceSaver.save(resource, path)
	if error != OK:
		push_warning("Ошибка сохранения: %s" % path)

func _count_files() -> int:
	var count: int = 0
	var dirs: Array[String] = [ITEMS_PATH, FATE_CARDS_PATH, CHARACTERS_PATH, BLUEPRINTS_PATH, BUILDINGS_PATH, LOOT_TABLES_PATH, SPAWN_TABLES_PATH]
	for dir_path in dirs:
		if DirAccess.dir_exists_absolute(dir_path):
			var dir: DirAccess = DirAccess.open(dir_path)
			if dir:
				dir.list_dir_begin()
				var file_name: String = dir.get_next()
				while file_name != "":
					if file_name.ends_with(".tres"):
						count += 1
					file_name = dir.get_next()
	return count

# ============================================================
# ЗАПУСК
# ============================================================
func _ready() -> void:
	print("🎨 ContentGenerator готов")
	print("Вызови generate_all_content() для создания контента")
	# Автоматический запуск при добавлении в автозагрузку
	generate_all_content()
