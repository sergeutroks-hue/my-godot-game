extends Node

# ============================================================
# ГЕНЕРАТОР ТАЙЛОВ БИОМОВ (TileBiomeData)
# Создаёт .tres файлы в res://data/tiles/
# ============================================================

const TILES_PATH: String = "res://data/tiles/"
const FLAG_PATH: String = "user://tiles_generated.flag"

func _ready() -> void:
	# Запускаем только один раз
	if FileAccess.file_exists(FLAG_PATH):
		print("✅ Тайлы уже сгенерированы, пропускаем")
		queue_free()
		return
	await get_tree().process_frame
	generate()
	var f: FileAccess = FileAccess.open(FLAG_PATH, FileAccess.WRITE)
	if f:
		f.store_string("ok")
		f.close()

func generate() -> void:
	if not DirAccess.dir_exists_absolute(TILES_PATH):
		DirAccess.make_dir_recursive_absolute(TILES_PATH)
	
	# 15 базовых типов + вариации = ~22 тайла
	var tiles: Array[Dictionary] = [
		# --- РАВНИНЫ ---
		{"name": "Трава равнин", "type": 0, "rarity": 0, "color": Color("#6ec238"), "biome": "PLAINS",
			"res": "wood", "res_ch": 0.3, "res_min": 1, "res_max": 2, "struct": "NONE", "struct_ch": 0.0,
			"status": 0, "status_val": 0, "weight": 3.0, "pass": true, "tags": ["grass","plains","common"]},
		{"name": "Земля", "type": 1, "rarity": 0, "color": Color("#8b6f47"), "biome": "PLAINS",
			"res": "", "res_ch": 0.0, "res_min": 1, "res_max": 1, "struct": "NONE", "struct_ch": 0.0,
			"status": 0, "status_val": 0, "weight": 2.0, "pass": true, "tags": ["dirt","plains"]},
		{"name": "Цветущая поляна", "type": 0, "rarity": 1, "color": Color("#76cc3b"), "biome": "PLAINS",
			"res": "herb", "res_ch": 0.5, "res_min": 1, "res_max": 3, "struct": "FLOWER", "struct_ch": 0.3,
			"status": 7, "status_val": 1, "weight": 1.0, "pass": true, "tags": ["grass","plains","bonus"]},
		
		# --- ЛЕС ---
		{"name": "Лесной полог", "type": 8, "rarity": 0, "color": Color("#2e5c26"), "biome": "DARK_FOREST",
			"res": "wood", "res_ch": 0.6, "res_min": 2, "res_max": 5, "struct": "TREE", "struct_ch": 0.5,
			"status": 10, "status_val": 1, "weight": 2.0, "pass": true, "tags": ["forest","trees","wood"]},
		{"name": "Лесная поляна", "type": 0, "rarity": 1, "color": Color("#4a7c2a"), "biome": "DARK_FOREST",
			"res": "mushroom", "res_ch": 0.4, "res_min": 1, "res_max": 2, "struct": "NONE", "struct_ch": 0.0,
			"status": 0, "status_val": 0, "weight": 1.0, "pass": true, "tags": ["forest","clearing"]},
		
		# --- ПУСТЫНЯ ---
		{"name": "Песок", "type": 2, "rarity": 0, "color": Color("#e8c87a"), "biome": "DESERT",
			"res": "sand", "res_ch": 0.5, "res_min": 1, "res_max": 3, "struct": "NONE", "struct_ch": 0.0,
			"status": 1, "status_val": 1, "weight": 3.0, "pass": true, "tags": ["sand","desert","heat"]},
		{"name": "Дюна", "type": 2, "rarity": 1, "color": Color("#f0d68a"), "biome": "DESERT",
			"res": "gold", "res_ch": 0.15, "res_min": 1, "res_max": 1, "struct": "CACTUS", "struct_ch": 0.2,
			"status": 1, "status_val": 2, "weight": 1.5, "pass": true, "tags": ["sand","desert","treasure"]},
		
		# --- ГОРЫ ---
		{"name": "Камень", "type": 4, "rarity": 0, "color": Color("#7d838a"), "biome": "MOUNTAINS",
			"res": "stone", "res_ch": 0.7, "res_min": 2, "res_max": 4, "struct": "ROCK", "struct_ch": 0.4,
			"status": 2, "status_val": 1, "weight": 2.5, "pass": true, "tags": ["stone","mountain","cold"]},
		{"name": "Снежная вершина", "type": 5, "rarity": 2, "color": Color("#f7fbff"), "biome": "MOUNTAINS",
			"res": "ice", "res_ch": 0.4, "res_min": 1, "res_max": 3, "struct": "NONE", "struct_ch": 0.0,
			"status": 2, "status_val": 2, "weight": 1.0, "pass": true, "tags": ["snow","mountain","cold"]},
		{"name": "Рудная жила", "type": 4, "rarity": 2, "color": Color("#5d6269"), "biome": "MINE",
			"res": "iron", "res_ch": 0.8, "res_min": 1, "res_max": 4, "struct": "ROCK", "struct_ch": 0.5,
			"status": 3, "status_val": 1, "weight": 0.8, "pass": true, "tags": ["stone","ore","mine"]},
		
		# --- БОЛОТО ---
		{"name": "Грязь болота", "type": 9, "rarity": 0, "color": Color("#485e36"), "biome": "SWAMP",
			"res": "herb", "res_ch": 0.5, "res_min": 1, "res_max": 2, "struct": "REED", "struct_ch": 0.3,
			"status": 2, "status_val": 1, "weight": 1.5, "pass": true, "tags": ["swamp","poison","mud"]},
		{"name": "Застойная вода", "type": 3, "rarity": 1, "color": Color("#2a4f43"), "biome": "SWAMP",
			"res": "", "res_ch": 0.0, "res_min": 1, "res_max": 1, "struct": "LILYPAD", "struct_ch": 0.4,
			"status": 2, "status_val": 2, "weight": 1.0, "pass": false, "tags": ["water","swamp","impassable"]},
		
		# --- ДЖУНГЛИ ---
		{"name": "Тропическая чаща", "type": 12, "rarity": 0, "color": Color("#48b524"), "biome": "JUNGLE",
			"res": "wood", "res_ch": 0.7, "res_min": 2, "res_max": 6, "struct": "TREE", "struct_ch": 0.6,
			"status": 2, "status_val": 1, "weight": 1.5, "pass": true, "tags": ["jungle","trees","dense"]},
		{"name": "Джунглевый алтарь", "type": 12, "rarity": 3, "color": Color("#368f19"), "biome": "JUNGLE",
			"res": "gem", "res_ch": 0.6, "res_min": 1, "res_max": 2, "struct": "RUIN", "struct_ch": 0.8,
			"status": 0, "status_val": 0, "weight": 0.3, "pass": true, "tags": ["jungle","ruin","treasure"]},
		
		# --- ВОДА ---
		{"name": "Река", "type": 3, "rarity": 0, "color": Color("#4d94ff"), "biome": "PLAINS",
			"res": "fish", "res_ch": 0.3, "res_min": 1, "res_max": 2, "struct": "NONE", "struct_ch": 0.0,
			"status": 0, "status_val": 0, "weight": 1.0, "pass": false, "tags": ["water","river","impassable"]},
		{"name": "Озеро", "type": 3, "rarity": 1, "color": Color("#2f7de0"), "biome": "PLAINS",
			"res": "pearl", "res_ch": 0.1, "res_min": 1, "res_max": 1, "struct": "NONE", "struct_ch": 0.0,
			"status": 0, "status_val": 0, "weight": 0.5, "pass": false, "tags": ["water","lake","treasure"]},
		
		# --- АД ---
		{"name": "Незерит", "type": 13, "rarity": 2, "color": Color("#872424"), "biome": "NETHER",
			"res": "netherite", "res_ch": 0.4, "res_min": 1, "res_max": 2, "struct": "NONE", "struct_ch": 0.0,
			"status": 1, "status_val": 2, "weight": 2.0, "pass": true, "tags": ["nether","hot","ore"]},
		{"name": "Лавовое поле", "type": 6, "rarity": 2, "color": Color("#ff5900"), "biome": "NETHER",
			"res": "", "res_ch": 0.0, "res_min": 1, "res_max": 1, "struct": "LAVA", "struct_ch": 0.5,
			"status": 1, "status_val": 3, "weight": 1.0, "pass": false, "tags": ["lava","nether","deadly"]},
		{"name": "Базальт", "type": 4, "rarity": 1, "color": Color("#4f1313"), "biome": "BASALT_DELTAS",
			"res": "stone", "res_ch": 0.6, "res_min": 1, "res_max": 3, "struct": "ROCK", "struct_ch": 0.3,
			"status": 1, "status_val": 1, "weight": 1.5, "pass": true, "tags": ["basalt","nether"]},
		
		# --- КРАЙ ---
		{"name": "Энд-камень", "type": 14, "rarity": 2, "color": Color("#e0dc9e"), "biome": "END",
			"res": "end_stone", "res_ch": 0.5, "res_min": 1, "res_max": 3, "struct": "OBSIDIAN", "struct_ch": 0.2,
			"status": 14, "status_val": 2, "weight": 2.0, "pass": true, "tags": ["end","void","cursed"]},
		{"name": "Пустота", "type": 7, "rarity": 3, "color": Color("#0d0b0f"), "biome": "END",
			"res": "", "res_ch": 0.0, "res_min": 1, "res_max": 1, "struct": "NONE", "struct_ch": 0.0,
			"status": 14, "status_val": 3, "weight": 0.5, "pass": false, "tags": ["void","end","deadly"]},
		{"name": "Кристалл Края", "type": 14, "rarity": 4, "color": Color("#e048ff"), "biome": "END_CRYSTAL",
			"res": "crystal", "res_ch": 0.9, "res_min": 1, "res_max": 2, "struct": "CRYSTAL", "struct_ch": 0.7,
			"status": 14, "status_val": 2, "weight": 0.3, "pass": true, "tags": ["end","crystal","legendary"]}
	]
	
	var saved: int = 0
	for i in range(tiles.size()):
		var d: Dictionary = tiles[i]
		var tile: TileBiomeData = TileBiomeData.new()
		tile.tile_name = d["name"]
		tile.tile_type = d["type"]
		tile.rarity = d["rarity"]
		tile.color = d["color"]
		tile.biome_name = d["biome"]
		tile.resource_type = d["res"]
		tile.resource_chance = d["res_ch"]
		tile.resource_amount_min = d["res_min"]
		tile.resource_amount_max = d["res_max"]
		tile.structure_type = d["struct"]
		tile.structure_chance = d["struct_ch"]
		tile.status_type = d["status"]
		tile.status_value = d["status_val"]
		tile.spawn_weight = d["weight"]
		tile.passable = d["pass"]
		tile.tags = d["tags"]
		tile.show_in_bestiary = true
		
		var fname: String = TILES_PATH + "tile_%02d_%s.tres" % [i, d["biome"].to_lower()]
		var err: int = ResourceSaver.save(tile, fname)
		if err == OK:
			saved += 1
	
	print("✅ Создано тайлов биомов: %d" % saved)
