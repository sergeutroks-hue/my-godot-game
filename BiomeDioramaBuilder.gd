class_name BiomeDioramaBuilder
extends RefCounted

# ============================================================
# КИРПИЧИК: ГЕНЕРАТОР 3D-ДИОРАМ БИОМОВ
# Создаёт воксельные 3D-модели для каждого биома.
# Используется TileCard для визуализации тайла.
# ============================================================

static var _mat_cache: Dictionary = {}

# ============================================================
# ГЛАВНЫЙ МЕТОД: ПОСТРОЕНИЕ ДИОРАМЫ
# ============================================================
static func build_for_biome(biome: CardData.BiomeType) -> Node3D:
	var root: Node3D = Node3D.new()
	
	# Базовые цвета (равнины по умолчанию)
	var top_a: Color = Color("#63b332")
	var top_b: Color = Color("#4e9424")
	var side_a: Color = Color("#5e3f2b")
	var side_b: Color = Color("#472e1e")
	
	# Цвета по биомам
	match biome:
		CardData.BiomeType.GOLEM_HOUSE:
			top_a = Color("#6e757d"); top_b = Color("#545961")
			side_a = Color("#45494f"); side_b = Color("#2f3236")
		CardData.BiomeType.SPIDER_RIFT:
			top_a = Color("#3b4232"); top_b = Color("#272b21")
			side_a = Color("#241e1a"); side_b = Color("#14110e")
		CardData.BiomeType.TRADER_HUT:
			top_a = Color("#76bd42"); top_b = Color("#5da12f")
		CardData.BiomeType.TEMPLE:
			top_a = Color("#c7b88b"); top_b = Color("#a6976c")
			side_a = Color("#8f8159"); side_b = Color("#6e6240")
		CardData.BiomeType.PLAINS:
			top_a = Color("#6ec238"); top_b = Color("#569e28")
		CardData.BiomeType.SWAMP:
			top_a = Color("#485e36"); top_b = Color("#364728")
			side_a = Color("#3b2f26"); side_b = Color("#29201a")
		CardData.BiomeType.MOUNTAINS:
			top_a = Color("#858b91"); top_b = Color("#6b7075")
			side_a = Color("#595d61"); side_b = Color("#43464a")
		CardData.BiomeType.DARK_FOREST:
			top_a = Color("#2e5c26"); top_b = Color("#21451b")
		CardData.BiomeType.JUNGLE:
			top_a = Color("#48b524"); top_b = Color("#368f19")
		CardData.BiomeType.SAVANNA:
			top_a = Color("#a4ab3c"); top_b = Color("#858c2b")
		CardData.BiomeType.PALE_GARDEN:
			top_a = Color("#949c9a"); top_b = Color("#78807e")
			side_a = Color("#4f5251"); side_b = Color("#3b3d3c")
		CardData.BiomeType.VILLAGE:
			top_a = Color("#76bd42"); top_b = Color("#5da12f")
		CardData.BiomeType.MINE:
			top_a = Color("#63686e"); top_b = Color("#4c5054")
			side_a = Color("#3f4247"); side_b = Color("#2c2f33")
		CardData.BiomeType.BASALT_DELTAS, CardData.BiomeType.NETHER_FORTRESS:
			top_a = Color("#872424"); top_b = Color("#611616")
			side_a = Color("#4f1313"); side_b = Color("#360b0b")
		CardData.BiomeType.PORTAL_NETHER, CardData.BiomeType.PORTAL_END:
			top_a = Color("#4b2e6e"); top_b = Color("#341e4f")
			side_a = Color("#261936"); side_b = Color("#180f24")
		CardData.BiomeType.END, CardData.BiomeType.END_CRYSTAL:
			top_a = Color("#e0dc9e"); top_b = Color("#c2be82")
			side_a = Color("#b5b176"); side_b = Color("#96925e")
	
	# Создаём материалы
	var mat_top: StandardMaterial3D = _get_voxel_material("top_%d" % biome, top_a, top_b)
	var mat_side: StandardMaterial3D = _get_voxel_material("side_%d" % biome, side_a, side_b)
	
	# Строим основание 4×4 вокселя
	var step: float = 0.24
	var start: float = -0.36
	for gx: int in range(4):
		for gz: int in range(4):
			var px: float = start + float(gx) * step
			var pz: float = start + float(gz) * step
			var h_offset: float = 0.0
			if (gx == 0 or gx == 3) and (gz == 0 or gz == 3):
				h_offset = -0.025
			elif randf() < 0.35:
				h_offset = 0.025
			_add_voxel(root, Vector3(step, 0.12 + h_offset, step), Vector3(px, (0.12 + h_offset) * 0.5, pz), mat_side)
			_add_voxel(root, Vector3(step + 0.004, 0.05, step + 0.004), Vector3(px, 0.12 + h_offset + 0.025, pz), mat_top)
	
	# Добавляем детали биома
	_populate_biome_details(root, biome)
	
	return root

# ============================================================
# ДЕТАЛИ БИОМА
# ============================================================
static func _populate_biome_details(root: Node3D, biome: CardData.BiomeType) -> void:
	match biome:
		CardData.BiomeType.PLAINS:
			var mat_wheat: StandardMaterial3D = _get_voxel_material("wheat", Color("#f2c438"), Color("#c9991e"))
			var mat_grass: StandardMaterial3D = _get_voxel_material("tall_grass", Color("#76cc3b"), Color("#529924"))
			for i: int in range(6):
				var p: Vector3 = Vector3(randf_range(-0.34, 0.34), 0.21, randf_range(-0.34, 0.34))
				if i < 3:
					_add_voxel(root, Vector3(0.11, 0.12, 0.11), p, mat_wheat)
				else:
					_add_voxel(root, Vector3(0.06, 0.1, 0.06), p, mat_grass)
			_add_voxel(root, Vector3(0.05, 0.09, 0.05), Vector3(0.24, 0.2, -0.22), _get_voxel_material("flower_r", Color("#ff3b4e"), Color("#ba1e2d")))
			_add_voxel(root, Vector3(0.05, 0.08, 0.05), Vector3(-0.26, 0.2, 0.18), _get_voxel_material("flower_y", Color("#ffe135"), Color("#d4b415")))
		
		CardData.BiomeType.DARK_FOREST:
			var mat_log: StandardMaterial3D = _get_voxel_material("oak_log", Color("#543822"), Color("#3b2514"))
			var mat_leaf: StandardMaterial3D = _get_voxel_material("dark_leaf", Color("#28591e"), Color("#1a3d13"))
			var trees: Array[Vector2] = [Vector2(-0.2, -0.18), Vector2(0.22, 0.16)]
			for t: Vector2 in trees:
				var h: float = randf_range(0.32, 0.44)
				_add_voxel(root, Vector3(0.11, h, 0.11), Vector3(t.x, 0.16 + h * 0.5, t.y), mat_log)
				_add_voxel(root, Vector3(0.36, 0.14, 0.36), Vector3(t.x, 0.16 + h + 0.04, t.y), mat_leaf)
				_add_voxel(root, Vector3(0.26, 0.12, 0.26), Vector3(t.x, 0.16 + h + 0.16, t.y), mat_leaf)
				_add_voxel(root, Vector3(0.14, 0.08, 0.14), Vector3(t.x, 0.16 + h + 0.25, t.y), mat_leaf)
			_add_voxel(root, Vector3(0.04, 0.06, 0.04), Vector3(0.15, 0.19, -0.24), _get_voxel_material("m_stem", Color("#e8e1d5"), Color("#cfc6b8")))
			_add_voxel(root, Vector3(0.09, 0.05, 0.09), Vector3(0.15, 0.23, -0.24), _get_voxel_material("m_cap", Color("#d92b2b"), Color("#ffffff")))
		
		CardData.BiomeType.MOUNTAINS:
			var mat_stone: StandardMaterial3D = _get_voxel_material("m_stone", Color("#7d838a"), Color("#5d6269"))
			var mat_snow: StandardMaterial3D = _get_voxel_material("m_snow", Color("#f7fbff"), Color("#dce6f2"))
			_add_voxel(root, Vector3(0.46, 0.22, 0.46), Vector3(-0.14, 0.27, -0.14), mat_stone)
			_add_voxel(root, Vector3(0.34, 0.22, 0.34), Vector3(-0.14, 0.48, -0.14), mat_stone)
			_add_voxel(root, Vector3(0.22, 0.16, 0.22), Vector3(-0.14, 0.66, -0.14), mat_snow)
			_add_voxel(root, Vector3(0.36, 0.05, 0.36), Vector3(-0.14, 0.59, -0.14), mat_snow)
			_add_voxel(root, Vector3(0.26, 0.16, 0.26), Vector3(0.24, 0.24, 0.22), mat_stone)
		
		CardData.BiomeType.GOLEM_HOUSE:
			var mat_g: StandardMaterial3D = _get_voxel_material("golem_st", Color("#8c949e"), Color("#636970"))
			_add_voxel(root, Vector3(0.44, 0.08, 0.44), Vector3(0.0, 0.2, 0.0), mat_g)
			_add_voxel(root, Vector3(0.24, 0.32, 0.16), Vector3(0.0, 0.4, 0.0), mat_g)
			_add_voxel(root, Vector3(0.14, 0.14, 0.14), Vector3(0.0, 0.62, 0.0), mat_g)
		
		CardData.BiomeType.SPIDER_RIFT:
			_add_voxel(root, Vector3(0.52, 0.04, 0.22), Vector3(0.0, 0.165, 0.0), _get_voxel_material("rift_void", Color("#0d0b0f"), Color("#050405")))
			var mat_web: StandardMaterial3D = _get_voxel_material("cobweb", Color("#f0f4f7"), Color("#cdd4db"))
			_add_voxel(root, Vector3(0.28, 0.03, 0.28), Vector3(-0.18, 0.19, 0.15), mat_web)
			_add_voxel(root, Vector3(0.24, 0.03, 0.24), Vector3(0.2, 0.19, -0.15), mat_web)
		
		CardData.BiomeType.TRADER_HUT:
			_add_voxel(root, Vector3(0.42, 0.24, 0.36), Vector3(0.0, 0.28, -0.08), _get_voxel_material("tent_blue", Color("#28559e"), Color("#1a3a70")))
			_add_voxel(root, Vector3(0.46, 0.07, 0.4), Vector3(0.0, 0.42, -0.08), _get_voxel_material("tent_gold", Color("#f2c138"), Color("#c4961a")))
			_add_warm_light(root, Vector3(0.0, 0.35, 0.18), Color("#ffcf4d"), 1.0)
		
		CardData.BiomeType.TEMPLE:
			var mat_t: StandardMaterial3D = _get_voxel_material("temple_st", Color("#d4c394"), Color("#ab9b6e"))
			_add_voxel(root, Vector3(0.64, 0.14, 0.64), Vector3(0.0, 0.23, 0.0), mat_t)
			_add_voxel(root, Vector3(0.44, 0.14, 0.44), Vector3(0.0, 0.37, 0.0), mat_t)
			_add_voxel(root, Vector3(0.24, 0.14, 0.24), Vector3(0.0, 0.51, 0.0), mat_t)
			_add_voxel(root, Vector3(0.1, 0.1, 0.1), Vector3(0.0, 0.64, 0.0), _get_voxel_material("t_gem", Color("#47f598"), Color("#19b562"), 0.1, true))
		
		CardData.BiomeType.SWAMP:
			var mat_water: StandardMaterial3D = _get_voxel_material("swamp_water", Color("#2a4f43"), Color("#1e3b31"), 0.1)
			_add_voxel(root, Vector3(0.58, 0.03, 0.58), Vector3(0.08, 0.165, 0.08), mat_water)
			var mat_pad: StandardMaterial3D = _get_voxel_material("lilypad", Color("#4c9638"), Color("#367026"))
			_add_voxel(root, Vector3(0.14, 0.02, 0.14), Vector3(0.02, 0.185, 0.12), mat_pad)
			_add_voxel(root, Vector3(0.11, 0.02, 0.11), Vector3(0.22, 0.185, -0.05), mat_pad)
			var mat_reed: StandardMaterial3D = _get_voxel_material("reed", Color("#6a853c"), Color("#4d6328"))
			_add_voxel(root, Vector3(0.04, 0.24, 0.04), Vector3(-0.28, 0.28, -0.25), mat_reed)
			_add_voxel(root, Vector3(0.04, 0.18, 0.04), Vector3(-0.23, 0.25, -0.28), mat_reed)
		
		CardData.BiomeType.JUNGLE:
			var mat_jlog: StandardMaterial3D = _get_voxel_material("j_log", Color("#63472b"), Color("#47311b"))
			var mat_jleaf: StandardMaterial3D = _get_voxel_material("j_leaf", Color("#3ea822"), Color("#297a13"))
			_add_voxel(root, Vector3(0.12, 0.54, 0.12), Vector3(-0.18, 0.43, -0.18), mat_jlog)
			_add_voxel(root, Vector3(0.48, 0.12, 0.48), Vector3(-0.18, 0.72, -0.18), mat_jleaf)
			_add_voxel(root, Vector3(0.06, 0.24, 0.06), Vector3(-0.38, 0.56, -0.18), mat_jleaf)
			_add_voxel(root, Vector3(0.06, 0.2, 0.06), Vector3(-0.18, 0.58, -0.38), mat_jleaf)
			_add_voxel(root, Vector3(0.22, 0.16, 0.22), Vector3(0.24, 0.24, 0.22), _get_voxel_material("j_stone", Color("#6e7378"), Color("#4e5257")))
			_add_voxel(root, Vector3(0.09, 0.09, 0.09), Vector3(0.24, 0.32, 0.22), _get_voxel_material("gold_ore", Color("#ffd53d"), Color("#d49e17"), 0.3, true))
		
		CardData.BiomeType.SAVANNA:
			var mat_alog: StandardMaterial3D = _get_voxel_material("a_log", Color("#6b625c"), Color("#4f4843"))
			var mat_aleaf: StandardMaterial3D = _get_voxel_material("a_leaf", Color("#87992c"), Color("#68781d"))
			_add_voxel(root, Vector3(0.09, 0.38, 0.09), Vector3(0.14, 0.35, -0.14), mat_alog)
			_add_voxel(root, Vector3(0.52, 0.09, 0.52), Vector3(0.14, 0.56, -0.14), mat_aleaf)
			_add_voxel(root, Vector3(0.24, 0.13, 0.22), Vector3(-0.22, 0.22, 0.2), _get_voxel_material("sav_rock", Color("#7b7e82"), Color("#5a5d61")))
		
		CardData.BiomeType.PALE_GARDEN:
			var mat_plog: StandardMaterial3D = _get_voxel_material("p_log", Color("#d7dedc"), Color("#adb5b3"))
			var mat_pleaf: StandardMaterial3D = _get_voxel_material("p_leaf", Color("#a2aba9"), Color("#7e8785"))
			_add_voxel(root, Vector3(0.11, 0.42, 0.11), Vector3(-0.24, 0.37, -0.22), mat_plog)
			_add_voxel(root, Vector3(0.34, 0.18, 0.34), Vector3(-0.24, 0.64, -0.22), mat_pleaf)
			_add_voxel(root, Vector3(0.26, 0.06, 0.07), Vector3(0.14, 0.19, 0.14), _get_voxel_material("c_log", Color("#4a321f"), Color("#2e1d10")))
			_add_voxel(root, Vector3(0.07, 0.06, 0.26), Vector3(0.14, 0.19, 0.14), _get_voxel_material("c_log", Color("#4a321f"), Color("#2e1d10")))
			_add_voxel(root, Vector3(0.11, 0.16, 0.11), Vector3(0.14, 0.27, 0.14), _get_voxel_material("fire", Color("#ff8c1a"), Color("#ff4500"), 0.1, true))
			_add_warm_light(root, Vector3(0.14, 0.45, 0.14), Color("#ff8c2b"), 1.2)
		
		CardData.BiomeType.VILLAGE:
			var mat_wall: StandardMaterial3D = _get_voxel_material("v_wall", Color("#e3d5b8"), Color("#c4b495"))
			var mat_roof: StandardMaterial3D = _get_voxel_material("v_roof", Color("#a84832"), Color("#7d301e"))
			var mat_path: StandardMaterial3D = _get_voxel_material("v_path", Color("#c7b289"), Color("#9e8b66"))
			_add_voxel(root, Vector3(0.4, 0.28, 0.36), Vector3(-0.14, 0.3, -0.14), mat_wall)
			_add_voxel(root, Vector3(0.46, 0.1, 0.42), Vector3(-0.14, 0.48, -0.14), mat_roof)
			_add_voxel(root, Vector3(0.32, 0.08, 0.28), Vector3(-0.14, 0.56, -0.14), mat_roof)
			_add_voxel(root, Vector3(0.22, 0.02, 0.48), Vector3(0.24, 0.175, 0.18), mat_path)
			_add_voxel(root, Vector3(0.05, 0.22, 0.05), Vector3(0.14, 0.27, -0.1), _get_voxel_material("f_post", Color("#543822"), Color("#3b2514")))
			_add_voxel(root, Vector3(0.08, 0.08, 0.08), Vector3(0.14, 0.4, -0.1), _get_voxel_material("lantern", Color("#ffcf4d"), Color("#ff9900"), 0.1, true))
			_add_warm_light(root, Vector3(0.14, 0.45, -0.1), Color("#ffbe42"), 0.9)
		
		CardData.BiomeType.MINE:
			var mat_mstone: StandardMaterial3D = _get_voxel_material("mine_st", Color("#585c61"), Color("#3e4145"))
			_add_voxel(root, Vector3(0.56, 0.36, 0.44), Vector3(0.0, 0.34, -0.18), mat_mstone)
			_add_voxel(root, Vector3(0.26, 0.24, 0.12), Vector3(0.0, 0.28, 0.05), _get_voxel_material("dark_cave", Color("#141517"), Color("#0a0a0c")))
			var mat_gem: StandardMaterial3D = _get_voxel_material("gem", Color("#47f5eb"), Color("#19b5ad"), 0.15, true)
			_add_voxel(root, Vector3(0.09, 0.12, 0.09), Vector3(-0.28, 0.22, 0.24), mat_gem)
			_add_voxel(root, Vector3(0.07, 0.08, 0.07), Vector3(0.28, 0.2, 0.22), mat_gem)
		
		CardData.BiomeType.BASALT_DELTAS, CardData.BiomeType.NETHER_FORTRESS:
			var mat_lava: StandardMaterial3D = _get_voxel_material("lava", Color("#ff5900"), Color("#ffae00"), 0.1, true)
			_add_voxel(root, Vector3(0.52, 0.03, 0.52), Vector3(0.1, 0.165, 0.1), mat_lava)
			_add_voxel(root, Vector3(0.28, 0.26, 0.28), Vector3(-0.22, 0.29, -0.2), _get_voxel_material("netherrack", Color("#6b1919"), Color("#470d0d")))
			_add_warm_light(root, Vector3(0.1, 0.35, 0.1), Color("#ff5500"), 1.1)
		
		CardData.BiomeType.PORTAL_NETHER, CardData.BiomeType.PORTAL_END:
			var mat_obs: StandardMaterial3D = _get_voxel_material("obsidian", Color("#22192e"), Color("#110b17"))
			var mat_port: StandardMaterial3D = _get_voxel_material("portal_glow", Color("#a838ff"), Color("#6b14b8"), 0.1, true)
			_add_voxel(root, Vector3(0.08, 0.45, 0.08), Vector3(-0.22, 0.38, 0.0), mat_obs)
			_add_voxel(root, Vector3(0.08, 0.45, 0.08), Vector3(0.22, 0.38, 0.0), mat_obs)
			_add_voxel(root, Vector3(0.52, 0.08, 0.08), Vector3(0.0, 0.62, 0.0), mat_obs)
			_add_voxel(root, Vector3(0.36, 0.38, 0.02), Vector3(0.0, 0.38, 0.0), mat_port)
			_add_warm_light(root, Vector3(0.0, 0.38, 0.0), Color("#b44cff"), 1.3)
		
		CardData.BiomeType.END, CardData.BiomeType.END_CRYSTAL:
			var mat_obs: StandardMaterial3D = _get_voxel_material("obsidian", Color("#22192e"), Color("#110b17"))
			var mat_crys: StandardMaterial3D = _get_voxel_material("end_crys", Color("#e048ff"), Color("#9b1cb8"), 0.1, true)
			_add_voxel(root, Vector3(0.22, 0.56, 0.22), Vector3(0.0, 0.44, 0.0), mat_obs)
			_add_voxel(root, Vector3(0.14, 0.14, 0.14), Vector3(0.0, 0.86, 0.0), mat_crys)
			_add_warm_light(root, Vector3(0.0, 0.86, 0.0), Color("#d442f5"), 1.0)

# ============================================================
# СОЗДАНИЕ МАТЕРИАЛА (с кэшем)
# ============================================================
static func _get_voxel_material(key: String, col_a: Color, col_b: Color, rough: float = 0.88, emissive: bool = false) -> StandardMaterial3D:
	if _mat_cache.has(key):
		return _mat_cache[key]
	
	var img: Image = Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = key.hash()
	for x: int in range(16):
		for y: int in range(16):
			var t: float = rng.randf()
			var c: Color = col_a.lerp(col_b, t)
			if x == 0 or y == 0:
				c = c.lightened(0.06)
			elif x == 15 or y == 15:
				c = c.darkened(0.08)
			img.set_pixel(x, y, c)
	
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = rough
	mat.metallic = 0.0
	if emissive:
		mat.emission_enabled = true
		mat.emission = col_a
		mat.emission_energy_multiplier = 1.6
	
	_mat_cache[key] = mat
	return mat

# ============================================================
# УТИЛИТЫ
# ============================================================
static func _add_voxel(parent: Node3D, size: Vector3, pos: Vector3, mat: StandardMaterial3D) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mi.material_override = mat
	parent.add_child(mi)

static func _add_warm_light(parent: Node3D, pos: Vector3, color: Color, energy: float) -> void:
	var light: OmniLight3D = OmniLight3D.new()
	light.position = pos
	light.light_color = color
	light.light_energy = energy
	light.omni_range = 1.8
	light.shadow_enabled = false
	parent.add_child(light)
