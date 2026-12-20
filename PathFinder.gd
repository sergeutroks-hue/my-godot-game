extends Node

# ============================================================
# ПОИСК ПУТИ (A*)
# Плохая История Игроков v8.7
# Алгоритм A* для поиска пути по сетке.
# Используется мобами для навигации к целям с обходом препятствий.
# ============================================================

# ============================================================
# СИГНАЛЫ
# ============================================================
signal path_found(from: Vector2i, to: Vector2i, path: Array[Vector2i])
signal path_not_found(from: Vector2i, to: Vector2i)

# ============================================================
# НАСТРОЙКИ В ИНСПЕКТОРЕ
# ============================================================
@export_group("⚙️ Общие")
@export var max_path_length: int = 50  # максимальная длина пути
@export var max_search_nodes: int = 500  # максимальное количество проверенных узлов
@export var allow_diagonal: bool = false  # разрешить движение по диагонали
@export var diagonal_cost: float = 1.414  # стоимость диагонального шага (√2)
@export var straight_cost: float = 1.0  # стоимость прямого шага

@export_group("🗺️ Карта")
@export var grid_width: int = 100
@export var grid_height: int = 100

# ============================================================
# ВНУТРЕННИЕ ПЕРЕМЕННЫЕ
# ============================================================
var _obstacles: Dictionary = {}  # {Vector2i: true}
var _passable_cache: Dictionary = {}  # кэш проходимости

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	print("✅ PathFinder готов (A* алгоритм)")

# ============================================================
# УПРАВЛЕНИЕ ПРЕПЯТСТВИЯМИ
# ============================================================

func add_obstacle(pos: Vector2i) -> void:
	"""Добавляет препятствие."""
	_obstacles[pos] = true
	_passable_cache.clear()

func remove_obstacle(pos: Vector2i) -> void:
	"""Убирает препятствие."""
	_obstacles.erase(pos)
	_passable_cache.clear()

func clear_obstacles() -> void:
	"""Очищает все препятствия."""
	_obstacles.clear()
	_passable_cache.clear()

func set_obstacles(obstacle_list: Array[Vector2i]) -> void:
	"""Устанавливает список препятствий."""
	_obstacles.clear()
	for pos in obstacle_list:
		_obstacles[pos] = true
	_passable_cache.clear()

func is_obstacle(pos: Vector2i) -> bool:
	"""Проверяет, является ли тайл препятствием."""
	return _obstacles.has(pos)

# ============================================================
# ПРОВЕРКА ПРОХОДИМОСТИ
# ============================================================

func is_tile_passable(pos: Vector2i) -> bool:
	"""Проверяет проходимость тайла (с кэшем)."""
	if _passable_cache.has(pos):
		return _passable_cache[pos]
	
	var passable: bool = _check_passable(pos)
	_passable_cache[pos] = passable
	return passable

func _check_passable(pos: Vector2i) -> bool:
	"""Реальная проверка проходимости."""
	# За пределами карты
	if pos.x < 0 or pos.x >= grid_width or pos.y < 0 or pos.y >= grid_height:
		return false
	
	# Препятствие
	if _obstacles.has(pos):
		return false
	
	# Интеграция с Board (если доступен)
	var board: Node = get_node_or_null("/root/Board")
	if board != null and board.has_method("is_tile_passable"):
		return board.call("is_tile_passable", pos)
	
	return true

# ============================================================
# A* ПОИСК ПУТИ
# ============================================================

func find_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	"""Находит путь от from до то. Возвращает массив тайлов."""
	# Проверка валидности
	if not is_tile_passable(from):
		_log("❌ Начальный тайл непроходим: %s" % str(from))
		path_not_found.emit(from, to)
		return []
	
	if not is_tile_passable(to):
		_log("❌ Конечный тайл непроходим: %s" % str(to))
		path_not_found.emit(from, to)
		return []
	
	# Если уже на месте
	if from == to:
		return [from]
	
	# Открытый и закрытый списки
	var open_set: Array[Dictionary] = []  # [{pos, g, h, f, parent}]
	var closed_set: Dictionary = {}  # {pos: true}
	var came_from: Dictionary = {}  # {pos: parent_pos}
	var g_score: Dictionary = {}  # {pos: cost}
	
	# Инициализация
	var start_node: Dictionary = {
		"pos": from,
		"g": 0.0,
		"h": _heuristic(from, to),
		"f": 0.0
	}
	start_node["f"] = start_node["h"]
	
	open_set.append(start_node)
	g_score[from] = 0.0
	
	var nodes_checked: int = 0
	
	# Основной цикл A*
	while not open_set.is_empty() and nodes_checked < max_search_nodes:
		nodes_checked += 1
		
		# Находим узел с наименьшим f
		var current_idx: int = _find_lowest_f(open_set)
		var current: Dictionary = open_set[current_idx]
		var current_pos: Vector2i = current["pos"]
		
		# Достигли цели?
		if current_pos == to:
			var path: Array[Vector2i] = _reconstruct_path(came_from, current_pos)
			path_found.emit(from, to, path)
			_log("✅ Путь найден: %s → %s (длина: %d, проверено: %d)" % [str(from), str(to), path.size(), nodes_checked])
			return path
		
		# Перемещаем из открытого в закрытый
		open_set.remove_at(current_idx)
		closed_set[current_pos] = true
		
		# Проверяем соседей
		var neighbors: Array[Vector2i] = _get_neighbors(current_pos)
		
		for neighbor in neighbors:
			if closed_set.has(neighbor):
				continue
			
			if not is_tile_passable(neighbor):
				continue
			
			# Стоимость перехода
			var move_cost: float = straight_cost
			if allow_diagonal and abs(neighbor.x - current_pos.x) == 1 and abs(neighbor.y - current_pos.y) == 1:
				move_cost = diagonal_cost
			
			var tentative_g: float = g_score[current_pos] + move_cost
			
			# Проверяем, лучше ли этот путь
			var better_path: bool = false
			if not g_score.has(neighbor):
				better_path = true
			elif tentative_g < g_score[neighbor]:
				better_path = true
			
			if better_path:
				came_from[neighbor] = current_pos
				g_score[neighbor] = tentative_g
				
				var f_score: float = tentative_g + _heuristic(neighbor, to)
				
				# Добавляем или обновляем в открытом списке
				var existing_idx: int = _find_in_open_set(open_set, neighbor)
				if existing_idx >= 0:
					open_set[existing_idx]["f"] = f_score
					open_set[existing_idx]["g"] = tentative_g
				else:
					open_set.append({
						"pos": neighbor,
						"g": tentative_g,
						"h": _heuristic(neighbor, to),
						"f": f_score
					})
	
	# Путь не найден
	_log("❌ Путь не найден: %s → %s (проверено: %d)" % [str(from), str(to), nodes_checked])
	path_not_found.emit(from, to)
	return []

# ============================================================
# ПРОСТОЙ ПОИСК (для случаев когда A* избыточен)
# ============================================================

func find_simple_path(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	"""Простой поиск пути (жадный алгоритм). Быстрее, но не всегда оптимален."""
	var path: Array[Vector2i] = [from]
	var current: Vector2i = from
	
	while current != to:
		var neighbors: Array[Vector2i] = _get_neighbors(current)
		var best: Vector2i = current
		var best_distance: int = _manhattan_distance(current, to)
		
		for neighbor in neighbors:
			if not is_tile_passable(neighbor):
				continue
			
			var distance: int = _manhattan_distance(neighbor, to)
			if distance < best_distance:
				best_distance = distance
				best = neighbor
		
		if best == current:
			# Застряли
			break
		
		path.append(best)
		current = best
		
		if path.size() > max_path_length:
			break
	
	if current == to:
		return path
	else:
		return []  # Не удалось добраться

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# ============================================================

func _heuristic(a: Vector2i, b: Vector2i) -> float:
	"""Эвристика (манхэттенское расстояние)."""
	if allow_diagonal:
		# Октагональное расстояние
		var dx: int = abs(a.x - b.x)
		var dy: int = abs(a.y - b.y)
		return float(dx + dy) + (diagonal_cost - 2.0) * min(dx, dy)
	else:
		return float(_manhattan_distance(a, b))

func _manhattan_distance(a: Vector2i, b: Vector2i) -> int:
	"""Манхэттенское расстояние."""
	return abs(a.x - b.x) + abs(a.y - b.y)

func _get_neighbors(pos: Vector2i) -> Array[Vector2i]:
	"""Возвращает соседние тайлы."""
	var neighbors: Array[Vector2i] = []
	
	# Прямые соседи
	neighbors.append(Vector2i(pos.x + 1, pos.y))
	neighbors.append(Vector2i(pos.x - 1, pos.y))
	neighbors.append(Vector2i(pos.x, pos.y + 1))
	neighbors.append(Vector2i(pos.x, pos.y - 1))
	
	# Диагональные соседи
	if allow_diagonal:
		neighbors.append(Vector2i(pos.x + 1, pos.y + 1))
		neighbors.append(Vector2i(pos.x + 1, pos.y - 1))
		neighbors.append(Vector2i(pos.x - 1, pos.y + 1))
		neighbors.append(Vector2i(pos.x - 1, pos.y - 1))
	
	return neighbors

func _find_lowest_f(open_set: Array[Dictionary]) -> int:
	"""Находит индекс узла с наименьшим f."""
	var lowest_idx: int = 0
	var lowest_f: float = open_set[0]["f"]
	
	for i in range(1, open_set.size()):
		if open_set[i]["f"] < lowest_f:
			lowest_f = open_set[i]["f"]
			lowest_idx = i
	
	return lowest_idx

func _find_in_open_set(open_set: Array[Dictionary], pos: Vector2i) -> int:
	"""Находит индекс узла в открытом списке."""
	for i in range(open_set.size()):
		if open_set[i]["pos"] == pos:
			return i
	return -1

func _reconstruct_path(came_from: Dictionary, current: Vector2i) -> Array[Vector2i]:
	"""Восстанавливает путь из came_from."""
	var path: Array[Vector2i] = [current]
	
	while came_from.has(current):
		current = came_from[current]
		path.append(current)
	
	path.reverse()
	return path

# ============================================================
# УТИЛИТЫ
# ============================================================

func get_distance(a: Vector2i, b: Vector2i) -> int:
	"""Возвращает расстояние между двумя тайлами."""
	return _manhattan_distance(a, b)

func is_in_line_of_sight(from: Vector2i, to: Vector2i) -> bool:
	"""Проверяет прямую видимость между тайлами (алгоритм Брезенхэма)."""
	var dx: int = abs(to.x - from.x)
	var dy: int = abs(to.y - from.y)
	var sx: int = 1 if from.x < to.x else -1
	var sy: int = 1 if from.y < to.y else -1
	var err: int = dx - dy
	
	var x: int = from.x
	var y: int = from.y
	
	while true:
		if Vector2i(x, y) == to:
			return true
		
		if not is_tile_passable(Vector2i(x, y)):
			return false
		
		var e2: int = 2 * err
		if e2 > -dy:
			err -= dy
			x += sx
		if e2 < dx:
			err += dx
			y += sy
		
		if x == from.x and y == from.y:
			break
	
	return false

func _log(message: String) -> void:
	print("🗺️ " + message)
