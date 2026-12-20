extends Camera3D
class_name CameraController

# ============================================================
# КИРПИЧИК: УПРАВЛЕНИЕ КАМЕРОЙ
# WASD + зум колесиком + перетаскивание средней кнопкой
# ============================================================

@export_group("Движение")
@export var move_speed: float = 8.0
@export var pan_speed: float = 0.015
@export var bounds_limit: Vector2 = Vector2(75.0, 18.0)

@export_group("Зум и высота")
@export var zoom_step: float = 0.7
@export var min_height: float = 2.0
@export var max_height: float = 7.0
@export var smooth_speed: float = 10.0

var target_position: Vector3
var is_panning: bool = false

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	target_position = position
	target_position.y = clampf(target_position.y, min_height, max_height)
	position = target_position

# ============================================================
# ВВОД
# ============================================================
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			target_position.y -= zoom_step
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			target_position.y += zoom_step
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			is_panning = event.pressed
		target_position.y = clampf(target_position.y, min_height, max_height)
	
	if event is InputEventMouseMotion and is_panning:
		var height_factor: float = position.y / max_height
		target_position.x -= event.relative.x * pan_speed * (0.5 + height_factor)
		target_position.z -= event.relative.y * pan_speed * (0.5 + height_factor)

# ============================================================
# ДВИЖЕНИЕ
# ============================================================
func _process(delta: float) -> void:
	# Если игрок печатает — не реагируем на WASD
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	
	var input_dir: Vector2 = Vector2.ZERO
	if Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_D):
		input_dir.x += 1
	if Input.is_action_pressed("ui_left") or Input.is_key_pressed(KEY_A):
		input_dir.x -= 1
	if Input.is_action_pressed("ui_down") or Input.is_key_pressed(KEY_S):
		input_dir.y += 1
	if Input.is_action_pressed("ui_up") or Input.is_key_pressed(KEY_W):
		input_dir.y -= 1
	
	if input_dir != Vector2.ZERO:
		input_dir = input_dir.normalized()
		target_position.x += input_dir.x * move_speed * delta
		target_position.z += input_dir.y * move_speed * delta
	
	# Ограничиваем границы
	target_position.x = clampf(target_position.x, -bounds_limit.x, bounds_limit.x)
	target_position.z = clampf(target_position.z, -bounds_limit.y, bounds_limit.y)
	
	# Плавное перемещение
	position = position.lerp(target_position, smooth_speed * delta)

# ============================================================
# ПУБЛИЧНЫЕ МЕТОДЫ (для интеграции с Board)
# ============================================================
func focus_on(world_pos: Vector3, height: float = 5.0) -> void:
	target_position = Vector3(world_pos.x, height, world_pos.z + 3.5)

func set_height(h: float) -> void:
	target_position.y = clampf(h, min_height, max_height)
