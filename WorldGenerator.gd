extends Node

# ============================================================
# ГЕНЕРАТОР МИРА
# Плохая История Игроков v8.7
# Использует сид и шум Перлина для генерации биомов и тайлов
# ============================================================

# ============================================================
# СИГНАЛЫ
# ============================================================
signal world_generation_started(seed: int)
signal biome_generated(biome_name: String, center: Vector2i, size: int)
signal tile_generated(tile_pos: Vector2i, tile_data: TileBiomeData)
signal world_generation_completed(tile_count: int)

# ============================================================
# НАСТРОЙКИ
# ============================================================
@export_group("🎲 Сид и шум")
@export var use_random_seed: bool = true
@export var world_seed: int = 12345
@export var noise_scale: float = 0.1  # Масштаб шума (меньше = больше деталей)
@export var biome_threshold: float = 0.3  # Порог смены биома

@export_group("🗺️ Размер мира")
@export var world_size: Vector2i = Vector2i(50, 50)  # Размер мира в тайлах
@export var min_biome_size: int = 5  # Минимальный размер биома
@export var max_biome_size: int = 15  # Максимальный размер биома

@export_group("🌿 Биомы")
@export var available_biomes: Array[String] = [
	"PLAINS", "FOREST", "DESERT", "SWAMP", "MOUNTAINS",
	"JUNGLE", "SNOW", "NETHER", "END"
]

# ============================================================
# ВНУТРЕННИЕ ПЕРЕМЕННЫЕ
# ============================================================
var _noise: FastNoiseLite = null
var _biome_noise: FastNoiseLite = null
var _generated_tiles: Dictionary = {}  # {Vector2i: TileBiomeData}
var _biome_map: Dictionary = {}  # {Vector2i: String}  # Карта биомов

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	print("✅ WorldGenerator готов")

# ============================================================
# ГЛАВНЫЙ МЕТОД: ГЕНЕРАЦИЯ МИРА
# ============================================================
func generate_world(seed: int = -1) -> Dictionary:
	# Устанавливаем сид
	if seed == -1:
		if use_random_seed:
			seed = randi()
		else:
			seed = world_seed
	
	world_generation_started.emit(seed)
	print("🌍 Генерация мира с сидом: %d" % seed)
	
	# Инициализируем шум
	_init_noise(seed)
	
	# Очищаем старые данные
	_generated_tiles.clear()
	_biome_map.clear()
	
	# Шаг 1: Генерируем карту биомов
	var biome_centers: Array[Dictionary] = _generate_biome_map()
	
	# Шаг 2: Генерируем тайлы для каждого биома
	for biome_info in biome_centers:
		_generate_biome_tiles(biome_info)
	
	world_generation_completed.emit(_generated_tiles.size())
	print("✅ Мир сгенерирован: %d тайлов" % _generated_tiles.size())
	
	return {
		"seed": seed,
		"tile_count": _generated_tiles.size(),
		"biome_count": biome_centers.size(),
		"tiles": _generated_tiles,
		"biome_map": _biome_map
	}

func _init_noise(seed: int) -> void:
	_noise = FastNoiseLite.new()
	_noise.seed = seed
	_noise.noise_type = FastNoiseLite.TYPE_PERLIN
	_noise.frequency = noise_scale
	
	_biome_noise = FastNoiseLite.new()
	_biome_noise.seed = seed + 1
	_biome_noise.noise_type = FastNoiseLite.TYPE_PERLIN
	_biome_noise.frequency = noise_scale * 0.5  # Более крупный шум для биомов

func _generate_biome_map() -> Array[Dictionary]:
	"""Генерирует карту биомов."""
	var biome_centers: Array[Dictionary] = []
	var half_size: Vector2i = world_size / 2
	
	# Размещаем центры биомов
	var attempts: int = 0
	var max_attempts: int = 100
	
	while biome_centers.size() < available_biomes.size() and attempts < max_attempts:
		attempts += 1
		
		# Случайная позиция
		var center: Vector2i = Vector2i(
			randi_range(-half_size.x, half_size.x),
			randi_range(-half_size.y, half_size.y)
		)
		
		# Проверяем расстояние до других биомов
		var too_close: bool = false
		for existing in biome_centers:
			var dist: int = abs(center.x - existing["center"].x) + abs(center.y - existing["center"].y)
			if dist < min_biome_size * 2:
				too_close = true
				break
		
		if too_close:
			continue
		
		# Выбираем биом
		var biome_name: String = available_biomes[biome_centers.size() % available_biomes.size()]
		
		# Размер биома
		var size: int = randi_range(min_biome_size, max_biome_size)
		
		biome_centers.append({
			"center": center,
			"biome": biome_name,
			"size": size
		})
		
		biome_generated.emit(biome_name, center, size)
	
	return biome_centers

func _generate_biome_tiles(biome_info: Dictionary) -> void:
	"""Генерирует тайлы для биома."""
	var center: Vector2i = biome_info["center"]
	var biome_name: String = biome_info["biome"]
	var size: int = biome_info["size"]
	
	# Генерируем тайлы в радиусе биома
	for x in range(center.x - size, center.x + size):
		for y in range(center.y - size, center.y + size):
			var pos: Vector2i = Vector2i(x, y)
			
			# Проверяем, не занят ли тайл другим биомом
			if _biome_map.has(pos):
				continue
			
			# Проверяем расстояние до центра биома
			var dist: int = abs(x - center.x) + abs(y - center.y)
			if dist > size:
				continue
			
			# Добавляем шум для естественности
			var noise_val: float = _biome_noise.get_noise_2d(x, y)
			if noise_val < -biome_threshold:
				continue  # Пропускаем некоторые тайлы для естественных границ
			
			# Генерируем тайл
			var tile_data: TileBiomeData = _create_tile_for_biome(biome_name, pos)
			if tile_data != null:
				_generated_tiles[pos] = tile_data
				_biome_map[pos] = biome_name
				tile_generated.emit(pos, tile_data)

func _create_tile_for_biome(biome_name: String, pos: Vector2i) -> TileBiomeData:
	"""Создаёт тайл для биома."""
	var tile: TileBiomeData = TileBiomeData.new()
	
	# Базовые настройки по биому
	match biome_name:
		"PLAINS":
			tile.tile_type = TileBiomeData.TileType.GRASS
			tile.color = Color(0.4, 0.7, 0.3)
			tile.resource_type = "wood"
			tile.resource_chance = 0.3
		"FOREST":
			tile.tile_type = TileBiomeData.TileType.FOREST
			tile.color = Color(0.2, 0.5, 0.2)
			tile.resource_type = "wood"
			tile.resource_chance = 0.6
			tile.structure_type = "TREE"
			tile.structure_chance = 0.5
		"DESERT":
			tile.tile_type = TileBiomeData.TileType.SAND
			tile.color = Color(0.9, 0.8, 0.5)
			tile.resource_type = "stone"
			tile.resource_chance = 0.2
		"SWAMP":
			tile.tile_type = TileBiomeData.TileType.SWAMP
			tile.color = Color(0.3, 0.4, 0.3)
			tile.resource_type = "herb"
			tile.resource_chance = 0.4
			tile.status_type = CardData.StatusType.POISON_DAMAGE
			tile.status_value = 1
		"MOUNTAINS":
			tile.tile_type = TileBiomeData.TileType.MOUNTAIN
			tile.color = Color(0.6, 0.6, 0.7)
			tile.resource_type = "stone"
			tile.resource_chance = 0.7
			tile.structure_type = "ROCK"
			tile.structure_chance = 0.4
		"JUNGLE":
			tile.tile_type = TileBiomeData.TileType.JUNGLE
			tile.color = Color(0.1, 0.6, 0.2)
			tile.resource_type = "wood"
			tile.resource_chance = 0.7
		"SNOW":
			tile.tile_type = TileBiomeData.TileType.SNOW
			tile.color = Color(0.9, 0.9, 1.0)
			tile.resource_type = "stone"
			tile.resource_chance = 0.2
		"NETHER":
			tile.tile_type = TileBiomeData.TileType.NETHER
			tile.color = Color(0.6, 0.1, 0.1)
			tile.resource_type = "netherite"
			tile.resource_chance = 0.3
		"END":
			tile.tile_type = TileBiomeData.TileType.END
			tile.color = Color(0.8, 0.7, 0.9)
			tile.resource_type = "end_stone"
			tile.resource_chance = 0.3
	
	tile.biome_name = biome_name
	tile.tile_name = tile.get_display_name()
	
	# Добавляем шум для вариативности
	var noise_val: float = _noise.get_noise_2d(pos.x, pos.y)
	if noise_val > 0.5:
		tile.rarity = TileBiomeData.TileRarity.UNCOMMON
	elif noise_val > 0.8:
		tile.rarity = TileBiomeData.TileRarity.RARE
	
	return tile

# ============================================================
# ПОЛУЧЕНИЕ ДАННЫХ
# ============================================================
func get_tile_at(pos: Vector2i) -> TileBiomeData:
	return _generated_tiles.get(pos, null)

func get_biome_at(pos: Vector2i) -> String:
	return _biome_map.get(pos, "")

func get_all_tiles() -> Dictionary:
	return _generated_tiles.duplicate()

func get_biome_map() -> Dictionary:
	return _biome_map.duplicate()

func get_tile_count() -> int:
	return _generated_tiles.size()

# ============================================================
# УТИЛИТЫ
# ============================================================
func _log(message: String) -> void:
	print("🌍 " + message)
