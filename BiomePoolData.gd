extends Resource
class_name BiomePoolData
# ============================================================
# ГРУППА БИОМОВ ДЛЯ ОДНОГО ИЗМЕРЕНИЯ
# Позволяет настроить вероятности спавна для всех биомов сразу
# Плохая История Игроков — Black Edition v7.0
# ============================================================

@export_group("Основное")
@export var pool_name: String = "Overworld Biomes"
@export var dimension: CardData.Dimension = CardData.Dimension.OVERWORLD
@export var description: String = ""

@export_group("Биомы и их вероятности")
@export var biomes: Array[CardData] = []
@export var weights: Array[float] = []
# weights должен быть того же размера, что и biomes
# Если размер меньше — автоматически дополняется значениями 1.0

@export_group("Настройки генерации")
@export_range(5, 100) var min_tiles: int = 20
@export_range(5, 200) var max_tiles: int = 40

func _init() -> void:
	pass

# ============================================================
# МЕТОДЫ ВЫБОРА БИОМА
# ============================================================
func get_weighted_random_biome() -> CardData:
	if biomes.is_empty():
		return null
	
	# Синхронизируем размеры массивов
	_sync_weights()
	
	var total_weight: float = get_total_weight()
	if total_weight <= 0.0:
		return biomes[0]
	
	var roll: float = randf() * total_weight
	var cumulative: float = 0.0
	
	for i: int in range(biomes.size()):
		var card: CardData = biomes[i]
		if not is_instance_valid(card):
			continue
		cumulative += maxf(0.0, weights[i])
		if roll <= cumulative:
			return card
	
	return biomes.back()

func get_biome_by_index(index: int) -> CardData:
	if index < 0 or index >= biomes.size():
		return null
	return biomes[index]

# ============================================================
# СТАТИСТИКА
# ============================================================
func get_total_weight() -> float:
	_sync_weights()
	var total: float = 0.0
	for w: float in weights:
		total += maxf(0.0, w)
	return total

func get_biome_probability(biome_index: int) -> float:
	if biome_index < 0 or biome_index >= biomes.size():
		return 0.0
	
	_sync_weights()
	var total: float = get_total_weight()
	if total <= 0.0:
		return 0.0
	
	return weights[biome_index] / total

func get_biome_count() -> int:
	return biomes.size()

func get_valid_biome_count() -> int:
	var count: int = 0
	for card: CardData in biomes:
		if is_instance_valid(card):
			count += 1
	return count

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# ============================================================
func _sync_weights() -> void:
	while weights.size() < biomes.size():
		weights.append(1.0)
	while weights.size() > biomes.size() and weights.size() > 0:
		weights.pop_back()

func set_biome_weight(biome_index: int, weight: float) -> void:
	if biome_index < 0 or biome_index >= biomes.size():
		return
	_sync_weights()
	weights[biome_index] = maxf(0.0, weight)

func add_biome(card: CardData, weight: float = 1.0) -> void:
	if not is_instance_valid(card):
		return
	biomes.append(card)
	weights.append(maxf(0.0, weight))

func remove_biome(biome_index: int) -> void:
	if biome_index < 0 or biome_index >= biomes.size():
		return
	biomes.remove_at(biome_index)
	_sync_weights()
	if biome_index < weights.size():
		weights.remove_at(biome_index)

func get_statistics() -> Dictionary:
	_sync_weights()
	var stats: Dictionary = {
		"total_biomes": biomes.size(),
		"valid_biomes": get_valid_biome_count(),
		"total_weight": get_total_weight(),
		"probabilities": {}
	}
	
	for i: int in range(biomes.size()):
		var card: CardData = biomes[i]
		if is_instance_valid(card):
			stats["probabilities"][card.biome] = get_biome_probability(i)
	
	return stats
