class_name PlayerPawn
extends Node3D
# ============================================================
# КИРПИЧИК: ФИШКА ИГРОКА
# Плохая История Игроков v8.7 "Эпоха Веры"
# ============================================================

# Классы игроков
enum PlayerClass {
	WARRIOR,    # Воин
	ARCHER,     # Лучник
	MAGE,       # Маг
	ROGUE,      # Разбойник
	PALADIN,    # Паладин
	NECROMANCER,# Некромант
	BERSERKER,  # Берсерк
	DRUID,      # Друид
	MONK,       # Монах
	BARBARIAN,  # Варвар
	SHAMAN,     # Шаман
	BARD        # Бард
}

# ============================================================
# ЭКСПОРТИРУЕМЫЕ ПОЛЯ
# ============================================================
@export_group("Основное")
@export var character_name: String = "Игрок"
@export var player_class: PlayerClass = PlayerClass.WARRIOR
@export var background: String = "Бродяга"
@export var color: Color = Color.BLUE

@export_group("Характеристики")
@export var max_hp: int = 10
@export var atk: int = 2
@export var defense: int = 1
@export var spd: int = 2

@export_group("Сытость (Новое!)")
@export var max_satiety: int = 15      # Максимальная сытость
@export var current_satiety: int = 15  # Текущая сытость
@export var satiety_per_turn: int = 1  # Трата за ход

@export_group("Прогресс")
@export var xp: int = 0
@export var level: int = 1
@export var faith_points: int = 0      # Очки веры (для системы веры)
@export var is_believer: bool = false  # Стал ли верующим

@export_group("Инвентарь")
@export var emeralds: int = 0          # Валюта
@export var essences: Dictionary = {}  # {essence_type: count}
@export var rations: Array[Resource] = []  # Пайки
@export var scrolls: Array[Resource] = []  # Свитки
@export var artifacts: Array[Resource] = []  # Артефакты
@export var mob_cards: Array[Resource] = []  # Карты мобов

@export_group("Позиция")
@export var current_dimension: int = 0  # 0=Overworld, 1=Nether, 2=End
@export var grid_pos: Vector2i = Vector2i.ZERO

# ============================================================
# ВНУТРЕННИЕ ПЕРЕМЕННЫЕ
# ============================================================
var _label_3d: Label3D = null
var _glow_mesh: MeshInstance3D = null

# ============================================================
# ТАБЛИЦА КЛАССОВ (баланс v8.7)
# ============================================================
const CLASS_STATS: Dictionary = {
	PlayerClass.WARRIOR: {"hp": 15, "atk": 3, "def": 2, "spd": 2, "satiety": 18, "satiety_per_turn": 1},
	PlayerClass.ARCHER: {"hp": 10, "atk": 4, "def": 1, "spd": 3, "satiety": 14, "satiety_per_turn": 1},
	PlayerClass.MAGE: {"hp": 8, "atk": 5, "def": 0, "spd": 2, "satiety": 10, "satiety_per_turn": 1},
	PlayerClass.ROGUE: {"hp": 10, "atk": 4, "def": 1, "spd": 4, "satiety": 12, "satiety_per_turn": 1},
	PlayerClass.PALADIN: {"hp": 14, "atk": 2, "def": 3, "spd": 2, "satiety": 16, "satiety_per_turn": 1},
	PlayerClass.NECROMANCER: {"hp": 9, "atk": 4, "def": 1, "spd": 2, "satiety": 8, "satiety_per_turn": 1},
	PlayerClass.BERSERKER: {"hp": 16, "atk": 5, "def": 1, "spd": 3, "satiety": 20, "satiety_per_turn": 2},
	PlayerClass.DRUID: {"hp": 11, "atk": 3, "def": 1, "spd": 3, "satiety": 12, "satiety_per_turn": 1},
	PlayerClass.MONK: {"hp": 10, "atk": 3, "def": 2, "spd": 3, "satiety": 10, "satiety_per_turn": 1},
	PlayerClass.BARBARIAN: {"hp": 18, "atk": 4, "def": 1, "spd": 2, "satiety": 22, "satiety_per_turn": 2},
	PlayerClass.SHAMAN: {"hp": 11, "atk": 3, "def": 1, "spd": 2, "satiety": 14, "satiety_per_turn": 1},
	PlayerClass.BARD: {"hp": 10, "atk": 2, "def": 1, "spd": 3, "satiety": 12, "satiety_per_turn": 1}
}

const CLASS_NAMES: Dictionary = {
	PlayerClass.WARRIOR: "Воин",
	PlayerClass.ARCHER: "Лучник",
	PlayerClass.MAGE: "Маг",
	PlayerClass.ROGUE: "Разбойник",
	PlayerClass.PALADIN: "Паладин",
	PlayerClass.NECROMANCER: "Некромант",
	PlayerClass.BERSERKER: "Берсерк",
	PlayerClass.DRUID: "Друид",
	PlayerClass.MONK: "Монах",
	PlayerClass.BARBARIAN: "Варвар",
	PlayerClass.SHAMAN: "Шаман",
	PlayerClass.BARD: "Бард"
}

# ============================================================
# ЖИЗНЕННЫЙ ЦИКЛ
# ============================================================
func _ready() -> void:
	_apply_class_stats()
	_create_visuals()

func _apply_class_stats() -> void:
	var stats: Dictionary = CLASS_STATS.get(player_class, CLASS_STATS[PlayerClass.WARRIOR])
	max_hp = int(stats["hp"])
	atk = int(stats["atk"])
	defense = int(stats["def"])
	spd = int(stats["spd"])
	max_satiety = int(stats["satiety"])
	current_satiety = max_satiety
	satiety_per_turn = int(stats["satiety_per_turn"])

func _create_visuals() -> void:
	# Табличка с именем
	_label_3d = Label3D.new()
	_label_3d.name = "NameLabel"
	_label_3d.text = character_name
	_label_3d.font_size = 24
	_label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label_3d.position = Vector3(0, 2.0, 0)
	add_child(_label_3d)
	
	# Свечение (если верующий)
	if is_believer:
		_glow_mesh = MeshInstance3D.new()
		_glow_mesh.name = "GlowMesh"
		var sphere: SphereMesh = SphereMesh.new()
		sphere.radius = 0.6
		sphere.height = 1.2
		_glow_mesh.mesh = sphere
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.8, 0.0, 0.3)
		mat.emission = Color(1.0, 0.8, 0.0, 1.0)
		mat.emission_energy_multiplier = 2.0
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glow_mesh.material_override = mat
		add_child(_glow_mesh)

# ============================================================
# МЕТОДЫ ДВИЖЕНИЯ
# ============================================================
func move_to(new_pos: Vector2i) -> bool:
	if current_satiety < 1:
		_log_player("⚠️ Слишком голоден для движения!")
		return false
	var distance: int = abs(new_pos.x - grid_pos.x) + abs(new_pos.y - grid_pos.y)
	if distance > spd:
		_log_player("❌ Слишком далеко! Максимум: %d тайлов" % spd)
		return false
	var board: Node = get_node_or_null("/root/Board")
	if is_instance_valid(board) and board.has_method("is_tile_passable"):
		if not board.call("is_tile_passable", new_pos):
			_log_player("❌ Тайл непроходим!")
			return false
	var old_pos: Vector2i = grid_pos
	grid_pos = new_pos
	global_position = Vector3(new_pos.x * 2.0, 0.5, new_pos.y * 2.0)
	consume_satiety(1)
	update_label()
	_log_player("🚶 Перемещение: (%d,%d) → (%d,%d), сытость: %d/%d" % [old_pos.x, old_pos.y, new_pos.x, new_pos.y, current_satiety, max_satiety])
	if is_instance_valid(board) and board.has_method("check_biome_transition_for_player"):
		var new_tile: Node3D = board.call("get_tile_at", current_dimension, new_pos)
		if is_instance_valid(new_tile):
			board.call("check_biome_transition_for_player", self, new_tile)
	return true

func can_move() -> bool:
	"""Проверяет, может ли игрок двигаться."""
	return current_satiety >= 1

# Обработка клавиш WASD/стрелок
func _unhandled_input(event: InputEvent) -> void:
	# Реагируем только если это наш игрок (первый в списке pawns)
	var board: Node = get_node_or_null("/root/Board")
	if not is_instance_valid(board):
		return
	
	var pawns: Array = board.get("pawns") if "pawns" in board else []
	if pawns.is_empty() or pawns[0] != self:
		return  # Не наш ход
	
	if event is InputEventKey and event.pressed and not event.echo:
		var direction: Vector2i = Vector2i.ZERO
		
		match event.keycode:
			KEY_W, KEY_UP:
				direction = Vector2i(0, -1)
			KEY_S, KEY_DOWN:
				direction = Vector2i(0, 1)
			KEY_A, KEY_LEFT:
				direction = Vector2i(-1, 0)
			KEY_D, KEY_RIGHT:
				direction = Vector2i(1, 0)
		
		if direction != Vector2i.ZERO:
			var new_pos: Vector2i = grid_pos + direction
			move_to(new_pos)
			get_viewport().set_input_as_handled()

# ============================================================
# МЕТОДЫ СЫТОСТИ
# ============================================================
func consume_satiety(amount: int = 1) -> bool:
	if current_satiety >= amount:
		current_satiety -= amount
		return true
	return false

func restore_satiety(amount: int) -> void:
	current_satiety = mini(current_satiety + amount, max_satiety)

func is_hungry() -> bool:
	return current_satiety <= 5

func is_starving() -> bool:
	return current_satiety <= 0

func apply_hunger_damage() -> int:
	if is_starving():
		max_hp -= 1
		return 1
	return 0

# ============================================================
# МЕТОДЫ ДЕЙСТВИЙ (стоят сытость)
# ============================================================
func can_attack() -> bool:
	return current_satiety >= 1

func can_use_item() -> bool:
	return current_satiety >= 1

func can_craft() -> bool:
	return current_satiety >= 2

func can_build() -> bool:
	return current_satiety >= 3

func can_use_scroll() -> bool:
	return current_satiety >= 1

func can_search_resources() -> bool:
	return current_satiety >= 2

# ============================================================
# МЕТОДЫ БОЯ
# ============================================================
func take_damage(amount: int) -> int:
	var actual_damage: int = max(1, amount - defense)
	max_hp -= actual_damage
	return actual_damage

func is_dead() -> bool:
	return max_hp <= 0

func heal(amount: int) -> void:
	max_hp = mini(max_hp + amount, max_hp)

func add_xp(amount: int) -> void:
	xp += amount
	_check_level_up()

func _check_level_up() -> void:
	var xp_needed: int = level * 10
	if xp >= xp_needed:
		level += 1
		max_hp += 2
		atk += 1
		# Восстановление при уровне
		max_hp = max_hp + 2
		print("⬆️ %s достиг уровня %d!" % [character_name, level])

# ============================================================
# МЕТОДЫ ИНВЕНТАРЯ
# ============================================================
func add_essence(essence_type: String, amount: int = 1) -> void:
	var current: int = int(essences.get(essence_type, 0))
	essences[essence_type] = current + amount

func remove_essence(essence_type: String, amount: int = 1) -> bool:
	var current: int = int(essences.get(essence_type, 0))
	if current >= amount:
		essences[essence_type] = current - amount
		return true
	return false

func get_essence_count(essence_type: String) -> int:
	return int(essences.get(essence_type, 0))

func add_ration(ration: Resource) -> void:
	rations.append(ration)

func add_scroll(scroll: Resource) -> void:
	scrolls.append(scroll)

func add_artifact(artifact: Resource) -> void:
	artifacts.append(artifact)

func add_mob_card(card: Resource) -> void:
	mob_cards.append(card)

func add_emeralds(amount: int) -> void:
	emeralds += amount

func remove_emeralds(amount: int) -> bool:
	if emeralds >= amount:
		emeralds -= amount
		return true
	return false

# ============================================================
# МЕТОДЫ ВЕРЫ
# ============================================================
func add_faith_points(amount: int) -> void:
	faith_points += amount

func remove_faith_points(amount: int) -> bool:
	if faith_points >= amount:
		faith_points -= amount
		return true
	return false

func become_believer() -> void:
	is_believer = true
	# Добавляем свечение
	if not is_instance_valid(_glow_mesh):
		_glow_mesh = MeshInstance3D.new()
		_glow_mesh.name = "GlowMesh"
		var sphere: SphereMesh = SphereMesh.new()
		sphere.radius = 0.6
		sphere.height = 1.2
		_glow_mesh.mesh = sphere
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.8, 0.0, 0.3)
		mat.emission = Color(1.0, 0.8, 0.0, 1.0)
		mat.emission_energy_multiplier = 2.0
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glow_mesh.material_override = mat
		add_child(_glow_mesh)

func lose_believer_status() -> void:
	is_believer = false
	faith_points = 0
	if is_instance_valid(_glow_mesh):
		_glow_mesh.queue_free()
		_glow_mesh = null

# ============================================================
# ОТОБРАЖЕНИЕ ИНФОРМАЦИИ
# ============================================================
func get_display_name() -> String:
	return character_name

func get_class_name() -> String:
	return CLASS_NAMES.get(player_class, "Неизвестно")

func get_status_text() -> String:
	var status: String = "%s [%s] Ур.%d\n" % [character_name, get_class_name(), level]
	status += "HP: %d/%d | Сытость: %d/%d\n" % [max_hp, max_hp, current_satiety, max_satiety]
	status += "ATK: %d | DEF: %d | SPD: %d\n" % [atk, defense, spd]
	status += "XP: %d | Изумруды: %d" % [xp, emeralds]
	if is_believer:
		status += "\n🙏 Верующий (Очки веры: %d)" % faith_points
	return status

func update_label() -> void:
	if is_instance_valid(_label_3d):
		_label_3d.text = "%s\nHP:%d/%d Сыт:%d/%d" % [
			character_name, max_hp, max_hp, current_satiety, max_satiety
		]

func _log_player(message: String) -> void:
	var dev_log: Node = get_node_or_null("/root/DevLog")
	if is_instance_valid(dev_log) and dev_log.has_method("player"):
		dev_log.call("player", message)
	else:
		print("👤 [%s] %s" % [character_name, message])
