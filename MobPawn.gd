class_name MobPawn
extends Node3D

var data: MobData = null
var grid_pos: Vector2i = Vector2i.ZERO
var current_hp: int = 0
var current_dimension: int = 0

# Визуальные элементы
var _herald_outline: MeshInstance3D = null
var _herald_particles: GPUParticles3D = null
var _believer_glow: MeshInstance3D = null
var _believer_particles: GPUParticles3D = null
var _prophet_crown: MeshInstance3D = null
var inventory: InventorySystem = null

func _ready() -> void:
	# MobPawn инициализируется через setup(), а не _ready()
	pass

func _resolve_inventory() -> void:
	"""Находит InventorySystem."""
	if has_node("/root/InventorySystem"):
		inventory = get_node("/root/InventorySystem")
		print("✅ %s: инвентарь подключён")

func setup(p_data: MobData, p_grid_pos: Vector2i, p_world_pos: Vector3) -> void:
	data = p_data
	grid_pos = p_grid_pos
	global_position = p_world_pos
	
	if data == null:
		_notify_and_stub()
	else:
		current_hp = data.max_hp
		_create_visual()
		
		# Если это Вестник — добавляем фиолетовую обводку и частицы
		if data.is_elite and data.can_be_herald():
			_apply_herald_visuals()
		
		# Если это верующий — добавляем жёлтое свечение
		if data.is_believer:
			_apply_believer_visuals()
		
		# Если это пророк — добавляем ярко-жёлтое свечение + корону
		if data.is_prophet:
			_apply_prophet_visuals()

func _create_visual() -> void:
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	mesh_inst.name = "BodyMesh"
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.8, 0.8, 0.8)
	mesh_inst.mesh = box
	
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = data.pawn_color if is_instance_valid(data) else Color.RED
	mesh_inst.material_override = mat
	
	add_child(mesh_inst)

# ✅ НОВОЕ: Метка HP над мобом
	var hp_label: Label3D = Label3D.new()
	hp_label.name = "HPLabel"
	hp_label.text = "HP: %d/%d" % [current_hp, data.max_hp]
	hp_label.font_size = 20
	hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	hp_label.position = Vector3(0, 1.2, 0)
	hp_label.modulate = Color(1.0, 0.3, 0.3)
	add_child(hp_label)

func update_hp_label() -> void:
	"""Обновляет метку HP."""
	var hp_label: Label3D = get_node_or_null("HPLabel")
	if is_instance_valid(hp_label) and is_instance_valid(data):
		hp_label.text = "HP: %d/%d" % [current_hp, data.max_hp]
		if current_hp < data.max_hp * 0.3:
			hp_label.modulate = Color(1.0, 0.0, 0.0)  # Красный при низком HP
		elif current_hp < data.max_hp * 0.6:
			hp_label.modulate = Color(1.0, 0.8, 0.0)  # Жёлтый при среднем HP
		else:
			hp_label.modulate = Color(1.0, 0.3, 0.3)  # Обычный цвет

func _apply_herald_visuals() -> void:
	# 1. Фиолетовая обводка (увеличенный полупрозрачный меш)
	_herald_outline = MeshInstance3D.new()
	_herald_outline.name = "HeraldOutline"
	var outline_box: BoxMesh = BoxMesh.new()
	outline_box.size = Vector3(0.95, 0.95, 0.95)  # Чуть больше тела
	_herald_outline.mesh = outline_box
	
	var outline_mat: StandardMaterial3D = StandardMaterial3D.new()
	outline_mat.albedo_color = Color(0.7, 0.3, 1.0, 0.4)  # Фиолетовый полупрозрачный
	outline_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outline_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outline_mat.cull_mode = BaseMaterial3D.CULL_FRONT  # Рендерим только заднюю грань = обводка
	_herald_outline.material_override = outline_mat
	
	add_child(_herald_outline)
	
	# 2. Частицы (фиолетовое сияние)
	_herald_particles = GPUParticles3D.new()
	_herald_particles.name = "HeraldParticles"
	_herald_particles.amount = 20
	_herald_particles.lifetime = 2.0
	_herald_particles.emitting = true
	
	var particle_mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	particle_mat.direction = Vector3(0, 1, 0)
	particle_mat.spread = 180.0
	particle_mat.initial_velocity_min = 0.2
	particle_mat.initial_velocity_max = 0.5
	particle_mat.gravity = Vector3(0, 0.3, 0)
	particle_mat.scale_min = 0.05
	particle_mat.scale_max = 0.1
	particle_mat.color = Color(0.8, 0.4, 1.0, 0.8)
	_herald_particles.process_material = particle_mat
	
	# Простая сфера для частиц
	var sphere_mesh: SphereMesh = SphereMesh.new()
	sphere_mesh.radius = 0.02
	sphere_mesh.height = 0.04
	_herald_particles.draw_pass_1 = sphere_mesh
	
	add_child(_herald_particles)
	
	# 3. Метка над головой
	var label: Label3D = Label3D.new()
	label.name = "HeraldLabel"
	label.text = "★ ВЕСТНИК"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, 1.0, 0)
	label.modulate = Color(0.8, 0.4, 1.0)
	label.font_size = 48
	add_child(label)

func _apply_believer_visuals() -> void:
	# Жёлтое свечение (emission)
	_believer_glow = MeshInstance3D.new()
	_believer_glow.name = "BelieverGlow"
	var glow_box: BoxMesh = BoxMesh.new()
	glow_box.size = Vector3(0.9, 0.9, 0.9)
	_believer_glow.mesh = glow_box
	
	var glow_mat: StandardMaterial3D = StandardMaterial3D.new()
	glow_mat.albedo_color = Color(1.0, 0.8, 0.0, 0.3)  # Жёлтый полупрозрачный
	glow_mat.emission = Color(1.0, 0.8, 0.0, 1.0)
	glow_mat.emission_energy_multiplier = 2.0
	glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_believer_glow.material_override = glow_mat
	
	add_child(_believer_glow)
	
	# Жёлтые частицы
	_believer_particles = GPUParticles3D.new()
	_believer_particles.name = "BelieverParticles"
	_believer_particles.amount = 15
	_believer_particles.lifetime = 1.5
	_believer_particles.emitting = true
	
	var particle_mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	particle_mat.direction = Vector3(0, 1, 0)
	particle_mat.spread = 180.0
	particle_mat.initial_velocity_min = 0.1
	particle_mat.initial_velocity_max = 0.3
	particle_mat.gravity = Vector3(0, 0.2, 0)
	particle_mat.scale_min = 0.03
	particle_mat.scale_max = 0.08
	particle_mat.color = Color(1.0, 0.8, 0.0, 0.6)
	_believer_particles.process_material = particle_mat
	
	var sphere_mesh: SphereMesh = SphereMesh.new()
	sphere_mesh.radius = 0.015
	sphere_mesh.height = 0.03
	_believer_particles.draw_pass_1 = sphere_mesh
	
	add_child(_believer_particles)
	
	# Метка над головой
	var label: Label3D = Label3D.new()
	label.name = "BelieverLabel"
	label.text = "🙏 Верующий"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, 1.2, 0)
	label.modulate = Color(1.0, 0.8, 0.0)
	label.font_size = 40
	add_child(label)

func _apply_prophet_visuals() -> void:
	# Ярко-жёлтое свечение (сильнее, чем у верующих)
	var prophet_glow: MeshInstance3D = MeshInstance3D.new()
	prophet_glow.name = "ProphetGlow"
	var glow_box: BoxMesh = BoxMesh.new()
	glow_box.size = Vector3(1.0, 1.0, 1.0)
	prophet_glow.mesh = glow_box
	
	var glow_mat: StandardMaterial3D = StandardMaterial3D.new()
	glow_mat.albedo_color = Color(1.0, 0.9, 0.2, 0.5)  # Ярко-жёлтый
	glow_mat.emission = Color(1.0, 0.9, 0.2, 1.0)
	glow_mat.emission_energy_multiplier = 4.0  # Сильнее свечение
	glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	prophet_glow.material_override = glow_mat
	
	add_child(prophet_glow)
	
	# Больше частиц (жёлтые + белые)
	var prophet_particles: GPUParticles3D = GPUParticles3D.new()
	prophet_particles.name = "ProphetParticles"
	prophet_particles.amount = 30
	prophet_particles.lifetime = 2.0
	prophet_particles.emitting = true
	
	var particle_mat: ParticleProcessMaterial = ParticleProcessMaterial.new()
	particle_mat.direction = Vector3(0, 1, 0)
	particle_mat.spread = 180.0
	particle_mat.initial_velocity_min = 0.2
	particle_mat.initial_velocity_max = 0.6
	particle_mat.gravity = Vector3(0, 0.1, 0)
	particle_mat.scale_min = 0.04
	particle_mat.scale_max = 0.12
	particle_mat.color = Color(1.0, 0.9, 0.3, 0.8)
	prophet_particles.process_material = particle_mat
	
	var sphere_mesh: SphereMesh = SphereMesh.new()
	sphere_mesh.radius = 0.02
	sphere_mesh.height = 0.04
	prophet_particles.draw_pass_1 = sphere_mesh
	
	add_child(prophet_particles)
	
	# Корона над головой
	_prophet_crown = MeshInstance3D.new()
	_prophet_crown.name = "ProphetCrown"
	var crown_mesh: CylinderMesh = CylinderMesh.new()
	crown_mesh.top_radius = 0.15
	crown_mesh.bottom_radius = 0.2
	crown_mesh.height = 0.1
	_prophet_crown.mesh = crown_mesh
	
	var crown_mat: StandardMaterial3D = StandardMaterial3D.new()
	crown_mat.albedo_color = Color(1.0, 0.85, 0.0)  # Золотой
	crown_mat.emission = Color(1.0, 0.85, 0.0, 1.0)
	crown_mat.emission_energy_multiplier = 3.0
	_prophet_crown.material_override = crown_mat
	_prophet_crown.position = Vector3(0, 0.6, 0)
	
	add_child(_prophet_crown)
	
	# Метка над головой
	var label: Label3D = Label3D.new()
	label.name = "ProphetLabel"
	label.text = "👑 ПРОРОК"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = Vector3(0, 1.4, 0)
	label.modulate = Color(1.0, 0.9, 0.2)
	label.font_size = 56
	add_child(label)

func _notify_and_stub() -> void:
	var msg: String = "ВНИМАНИЕ: Моб не добавлен в игру! Используется заглушка."
	print_rich("[color=red]%s[/color]" % msg)
	
	var chat: Node = get_node_or_null("/root/GameChat")
	if is_instance_valid(chat) and chat.has_method("post_system"):
		chat.post_system(msg)
	
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.8, 0.8, 0.8)
	mesh_inst.mesh = box
	
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color.RED
	mesh_inst.material_override = mat
	
	add_child(mesh_inst)

# ============================================================
# Делегирующие методы для EcosystemSystem
# ============================================================

func get_mob_data() -> MobData:
	return data

func get_faction() -> String:
	if data != null:
		return data.get_faction_string()
	return "neutral"

func get_behavior() -> int:
	if data != null:
		return data.get_behavior()
	return 3

func get_position_tile() -> Vector2i:
	return grid_pos

func get_home() -> Vector2i:
	if data != null:
		return data.get_home()
	return Vector2i(-1, -1)

func get_power() -> float:
	if data != null:
		return data.get_power()
	return 1.0

func get_hunger() -> float:
	if data != null:
		return data.get_hunger()
	return 0.5

func move_to(new_pos: Vector2i) -> void:
	"""Перемещение моба на новый тайл."""
	grid_pos = new_pos
	global_position = Vector3(new_pos.x * 2.0, 0.5, new_pos.y * 2.0)

func receive_unique_item(item: UniqueItemData) -> void:
	if data != null:
		data.receive_unique_item(item)

func get_unique_id() -> String:
	"""Уникальный ID моба для памяти экосистемы."""
	return str(get_instance_id())

func take_damage(amount: int) -> int:
	"""Получает урон. Возвращает фактический урон."""
	var actual_damage: int = max(1, amount - data.defense)
	current_hp -= actual_damage
	update_hp_label()
	
	if current_hp <= 0:
		current_hp = 0
		_on_death()
	
	return actual_damage

func _on_death() -> void:
	"""Смерть моба."""
	print("💀 %s погиб!" % data.mob_name)
	# Здесь можно добавить дроп лута, XP и т.д.
	queue_free()  # Удаляем моба
