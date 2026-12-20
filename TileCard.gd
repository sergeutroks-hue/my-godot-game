class_name TileCard
extends Node3D

var data: CardData = null
var grid_pos: Vector2i = Vector2i.ZERO
var is_revealed: bool = false

func setup(p_data: CardData, p_grid_pos: Vector2i) -> void:
	data = p_data
	grid_pos = p_grid_pos
	
	if data == null:
		print_rich("[color=yellow]TileCard: Данные карточки отсутствуют, используется заглушка.[/color]")
		_apply_stub_visuals()
	else:
		_apply_visuals()

func _apply_stub_visuals() -> void:
	if has_node("Visuals/BodyMesh"):
		var mat = StandardMaterial3D.new()
		mat.albedo_color = Color.GRAY
		$ClosedVisual/BodyMesh.material_override = mat
		$Visuals/BodyMesh.material_override = mat

func _apply_visuals() -> void:
	if data == null:
		return
	
	var col: Color = _get_biome_color(data.biome)
	
	if has_node("Visuals/BodyMesh"):
		var body: MeshInstance3D = get_node("Visuals/BodyMesh")
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = col
		mat.roughness = 0.85
		body.material_override = mat

func _get_biome_color(biome: String) -> Color:
	match biome.to_upper():
		"PLAINS": return Color("#6ec238")
		"SWAMP": return Color("#485e36")
		"MOUNTAINS": return Color("#7d838a")
		"DARK_FOREST": return Color("#2e5c26")
		"JUNGLE": return Color("#48b524")
		"SAVANNA": return Color("#a4ab3c")
		"NETHER", "BASALT_DELTAS": return Color("#872424")
		"END", "END_CRYSTAL": return Color("#e0dc9e")
		_: return Color("#888888")
