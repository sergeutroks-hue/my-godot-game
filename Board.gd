extends Node3D
# ============================================================
# ГЛАВНЫЙ СКРИПТ КАРТЫ
# Плохая История Игроков v8.7 "Эпоха Веры"
# ============================================================

# ============================================================
# АВТОЗАГРУЗКИ И СИСТЕМЫ
# ============================================================
@onready var fate_manager: Node = get_node_or_null("/root/FateDeckManager")
@onready var ecosystem_manager: Node = get_node_or_null("/root/EcosystemSystem")
@onready var unique_item_manager: Node = get_node_or_null("/root/UniqueItemSystem")
@onready var village_manager: Node = get_node_or_null("/root/VillageSystem")
@onready var combat_manager: Node = get_node_or_null("/root/CombatSystem")
@onready var inventory_system: Node = get_node_or_null("/root/InventorySystem")
@onready var boss_manager: Node = get_node_or_null("/root/BossSystem")
@onready var economy_manager: Node = get_node_or_null("/root/EconomySystem")
@onready var faction_manager: Node = get_node_or_null("/root/FactionSystem")
@onready var turn_order_manager: Node = get_node_or_null("/root/TurnOrderSystem")
@onready var season_manager: Node = get_node_or_null("/root/SeasonSystem")
@onready var event_manager: Node = get_node_or_null("/root/EventSystem")
@onready var reputation_manager: Node = get_node_or_null("/root/ReputationSystem")
@onready var legacy_manager: Node = get_node_or_null("/root/LegacySystem")
@onready var signal_bus: Node = get_node_or_null("/root/SignalBus")
@onready var dice_roller: Node = get_node_or_null("/root/DiceRoller")
@onready var path_finder: Node = get_node_or_null("/root/PathFinder")
@onready var dev_log: Node = get_node_or_null("/root/DevLog")

# ============================================================
# ЭКСПОРТИРУЕМЫЕ СЦЕНЫ
# ============================================================
@export_group("Сцены")
@export var tile_scene: PackedScene
@export var pawn_scene: PackedScene
@export var mob_pawn_scene: PackedScene
@export var battle_scene: PackedScene

# ============================================================
# НАСТРОЙКИ ПОЛЯ
# ============================================================
@export_group("Настройки поля")
@export var total_tiles: int = 85
@export var use_pools: bool = false

# ============================================================
# СОСТОЯНИЕ МИРА
# ============================================================
var tiles: Dictionary = {}  # Ключ: [dimension, grid_pos], Значение: TileCard
var pawns: Array[Node3D] = []
var active_mobs: Dictionary = {}  # Ключ: [dimension, grid_pos], Значение: MobPawn
var current_turn: int = 1
var current_player_idx: int = 0
var is_night: bool = false
var player_home_village: Dictionary = {}
var subordinate_villages: Array[Dictionary] = []
var in_combat: bool = false
var current_combat_arena: Node = null

# ============================================================
# СИСТЕМНЫЕ МОДУЛИ (v8.7)
# ============================================================
var _status_system: StatusSystem = null
var _faith_system: FaithSystem = null
var _save_throw_system: SaveThrowSystem = null

# ============================================================
# ЛИМИТЫ МОБОВ
# ============================================================
var base_mob_limit: int = 10
var herald_mob_bonus: int = 5
var player_level_bonus: int = 0
var has_active_herald: bool = false

# ============================================================
# UI
# ============================================================
var _action_buttons_panel: Control = null
var _turn_info_label: Label = null
var _season_info_label: Label = null

# ============================================================
# ЖИЗНЕННЫЙ ЦИКЛ
# ============================================================
func _ready() -> void:
	# 1. Инициализация систем
	_init_systems()
	
	# 2. Генерация мира
	_generate_world()
	
	# 3. Спавн начальных мобов
	_spawn_initial_mobs()
	
	# 4. Спавн тестовых игроков
	_spawn_test_players()
	
	# 5. Панель действий (бестиарий и т.д.)
	_build_action_buttons_panel()
	
	# 6. CanvasLayer для UI (инвентарь поверх 3D мира)
	var ui_layer: CanvasLayer = CanvasLayer.new()
	ui_layer.name = "UILayer"
	ui_layer.layer = 10
	add_child(ui_layer)
	
	# 7. Инвентарь
	var inv_ui: InventoryUI = preload("res://scenes/UI/InventoryUI.tscn").instantiate()
	ui_layer.add_child(inv_ui)
	
	# 8. Кнопка инвентаря
	var btn_inv := Button.new()
	btn_inv.text = "📦 Инвентарь (I)"
	btn_inv.position = Vector2(20, 20)
	btn_inv.pressed.connect(inv_ui.open_inventory)
	ui_layer.add_child(btn_inv)
	
	# 9. Кнопка "Следующий ход"
	var next_turn_btn := Button.new()
	next_turn_btn.text = "⏭️ Следующий ход"
	next_turn_btn.position = Vector2(20, 70)
	next_turn_btn.pressed.connect(next_turn)
	ui_layer.add_child(next_turn_btn)
	
	# 10. Информация о ходе и сезоне
	_turn_info_label = Label.new()
	_turn_info_label.text = "Ход: 1 | Фаза: Ожидание"
	_turn_info_label.position = Vector2(20, 120)
	_turn_info_label.add_theme_font_size_override("font_size", 16)
	_turn_info_label.add_theme_color_override("font_color", Color(1, 1, 1))
	ui_layer.add_child(_turn_info_label)
	
	_season_info_label = Label.new()
	_season_info_label.text = "Сезон: Весна"
	_season_info_label.position = Vector2(20, 145)
	_season_info_label.add_theme_font_size_override("font_size", 16)
	_season_info_label.add_theme_color_override("font_color", Color(0.8, 1, 0.8))
	ui_layer.add_child(_season_info_label)
	
	# 11. Генерация контента (только один раз!)
	if not FileAccess.file_exists("res://data/artifacts/artifact_0.tres"):
		var generator: Node = load("res://scripts/tools/ContentGenerator.gd").new()
		generator.generate_all_content()
		add_child(generator)
	
	_log_system("✅ Board готов. Систем: %d, Тайлов: %d" % [get_child_count(), tiles.size()])

# ============================================================
# ВВОД
# ============================================================
func _unhandled_input(event: InputEvent) -> void:
	# ESC — панель действий
	if event.is_action_pressed("ui_cancel"):
		if is_instance_valid(_action_buttons_panel):
			_action_buttons_panel.visible = not _action_buttons_panel.visible
	
	# Клик мышью по тайлу — движение игрока или бой
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_handle_tile_click(event.position)

# ============================================================
# КЛИК ПО ТАЙЛУ / МОБУ
# ============================================================
func _handle_tile_click(screen_pos: Vector2) -> void:
	var camera: Camera3D = get_node_or_null("Camera3D")
	if not is_instance_valid(camera):
		return
	
	var from: Vector3 = camera.project_ray_origin(screen_pos)
	var to: Vector3 = from + camera.project_ray_normal(screen_pos) * 1000.0
	
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(from, to)
	var result: Dictionary = space_state.intersect_ray(query)
	
	if result.is_empty():
		return
	
	var world_pos: Vector3 = result["position"]
	var grid_pos: Vector2i = Vector2i(
		int(round(world_pos.x / 2.0)),
		int(round(world_pos.z / 2.0))
	)
	
	# Проверяем, есть ли моб на этом тайле
	var mob_key: Array = [0, grid_pos]
	if active_mobs.has(mob_key):
		var mob_pawn: Node3D = active_mobs[mob_key]
		if is_instance_valid(mob_pawn):
			start_combat_with_mob(mob_pawn)
			return
	
	# Если моба нет — двигаем игрока
	if pawns.is_empty():
		return
	
	var player: Node3D = pawns[0]
	if not is_instance_valid(player):
		return
	
	if player.has_method("move_to"):
		player.call("move_to", grid_pos)

# ============================================================
# ИНИЦИАЛИЗАЦИЯ СИСТЕМ
# ============================================================
func _init_systems() -> void:
	# Берём системы из Praroditel (они уже созданы там)
	var pr: Node = get_node_or_null("/root/Praroditel")
	if is_instance_valid(pr):
		if pr.has_method("get_faith_system"):
			_faith_system = pr.call("get_faith_system")
		if pr.has_method("get_status_system"):
			_status_system = pr.call("get_status_system")
		if pr.has_method("get_save_throw_system"):
			_save_throw_system = pr.call("get_save_throw_system")
		_log_system("📦 Системы взяты из Praroditel (без дублирования)")
	else:
		_status_system = StatusSystem.new()
		add_child(_status_system)
		_status_system.name = "StatusSystem"
		_faith_system = FaithSystem.new()
		add_child(_faith_system)
		_faith_system.name = "FaithSystem"
		_save_throw_system = SaveThrowSystem.new()
		add_child(_save_throw_system)
		_save_throw_system.name = "SaveThrowSystem"
		_log_system("📦 Системы созданы в Board (Praroditel недоступен)")
	
	# Подключение сигналов статуса
	if is_instance_valid(_status_system):
		_status_system.status_applied.connect(_on_biome_status_applied)
		_status_system.status_immune.connect(_on_biome_status_immune)
		_status_system.status_bonus_applied.connect(_on_biome_status_bonus)
	
	# Подключаем автозагрузки новых систем
	if is_instance_valid(ecosystem_manager):
		if ecosystem_manager.has_signal("mob_decided_action"):
			ecosystem_manager.mob_decided_action.connect(_on_mob_decided_action)
		if ecosystem_manager.has_signal("alliance_formed"):
			ecosystem_manager.alliance_formed.connect(_on_alliance_formed)
		if ecosystem_manager.has_signal("mob_fled"):
			ecosystem_manager.mob_fled.connect(_on_mob_fled)
		_log_system("🌿 EcosystemManager подключён")
	
	if is_instance_valid(unique_item_manager):
		if unique_item_manager.has_signal("item_generated"):
			unique_item_manager.item_generated.connect(_on_item_generated)
		if unique_item_manager.has_signal("item_evolved"):
			unique_item_manager.item_evolved.connect(_on_item_evolved)
		if unique_item_manager.has_signal("item_broken"):
			unique_item_manager.item_broken.connect(_on_item_broken)
		_log_system("💎 UniqueItemManager подключён")
	
	if is_instance_valid(village_manager):
		if village_manager.has_signal("bandit_attack_started"):
			village_manager.bandit_attack_started.connect(_on_bandit_attack)
		if village_manager.has_signal("village_claimed"):
			village_manager.village_claimed.connect(_on_village_claimed)
		if village_manager.has_signal("trader_arrived"):
			village_manager.trader_arrived.connect(_on_trader_arrived)
		_log_system("🏘️ VillageManager подключён")
	
	if is_instance_valid(boss_manager):
		if boss_manager.has_signal("boss_spawned"):
			boss_manager.boss_spawned.connect(_on_boss_spawned)
		if boss_manager.has_signal("boss_died"):
			boss_manager.boss_died.connect(_on_boss_died)
		_log_system("👹 BossManager подключён")
	
	if is_instance_valid(economy_manager):
		if economy_manager.has_signal("trader_arrived"):
			economy_manager.trader_arrived.connect(_on_trader_arrived)
		if economy_manager.has_signal("auction_won"):
			economy_manager.auction_won.connect(_on_auction_won)
		_log_system("💰 EconomyManager подключён")
	
	if is_instance_valid(faction_manager):
		if faction_manager.has_signal("synergy_activated"):
			faction_manager.synergy_activated.connect(_on_synergy_activated)
			_log_system("⚔️ FactionManager подключён")
		else:
			_log_system("⚠️ faction_manager не имеет сигнал synergy_activated")
	
	if is_instance_valid(season_manager):
		if season_manager.has_signal("season_changed"):
			season_manager.season_changed.connect(_on_season_changed)
		if season_manager.has_signal("season_warning"):
			season_manager.season_warning.connect(_on_season_warning)
		_log_system("🌦️ SeasonManager подключён")
	
	if is_instance_valid(event_manager):
		if event_manager.has_signal("event_triggered"):
			event_manager.event_triggered.connect(_on_event_triggered)
		if event_manager.has_signal("event_ended"):
			event_manager.event_ended.connect(_on_event_ended)
		_log_system("🎲 EventManager подключён")
	
	if is_instance_valid(reputation_manager):
		if reputation_manager.has_signal("reputation_changed"):
			reputation_manager.reputation_changed.connect(_on_reputation_changed)
		if reputation_manager.has_signal("status_changed"):
			reputation_manager.status_changed.connect(_on_status_changed)
		_log_system("⚖️ ReputationManager подключён")
	
	if is_instance_valid(legacy_manager):
		if legacy_manager.has_signal("echo_created"):
			legacy_manager.echo_created.connect(_on_echo_created)
		if legacy_manager.has_signal("legacy_mob_spawned"):
			legacy_manager.legacy_mob_spawned.connect(_on_legacy_mob_spawned)
		_log_system("👻 LegacyManager подключён")
	
	_log_system("✅ Системы v8.7 инициализированы")

# ============================================================
# ЛОГИРОВАНИЕ
# ============================================================
func _post_chat(text: String) -> void:
	var chat: Node = get_node_or_null("/root/GameChat")
	if is_instance_valid(chat) and chat.has_method("post_system"):
		chat.call("post_system", text)

func _log_system(text: String) -> void:
	if is_instance_valid(dev_log) and dev_log.has_method("system"):
		dev_log.call("system", text)
	else:
		print("⚙️ [Board] %s" % text)

func _log(category: int, message: String) -> void:
	if is_instance_valid(dev_log) and dev_log.has_method("info"):
		dev_log.call("info", category, message)
	else:
		print("📋 [Board] %s" % message)

# ============================================================
# ГЕНЕРАЦИЯ МИРА
# ============================================================
func _generate_world() -> void:
	# Используем WorldGenerator для генерации
	var world_gen: Node = get_node_or_null("/root/WorldGenerator")
	if not is_instance_valid(world_gen):
		# Если WorldGenerator не в автозагрузке, создаём временно
		world_gen = load("res://scripts/systems/WorldGenerator.gd").new()
		add_child(world_gen)
	
	# Подключаем сигналы
	world_gen.world_generation_started.connect(_on_world_gen_started)
	world_gen.world_generation_completed.connect(_on_world_gen_completed)
	world_gen.tile_generated.connect(_on_tile_generated)
	
	# Генерируем мир
	var result: Dictionary = world_gen.call("generate_world")
	
	# Создаём визуальные тайлы
	for pos in result["tiles"].keys():
		var tile_data: TileBiomeData = result["tiles"][pos]
		_create_visual_tile(pos, tile_data)
	
	_post_chat("🌍 Мир сгенерирован: %d тайлов" % result["tile_count"])

func _create_visual_tile(pos: Vector2i, tile_data: TileBiomeData) -> void:
	"""Создаёт визуальный тайл на карте."""
	if not is_instance_valid(tile_scene):
		return
	
	var tile: Node3D = tile_scene.instantiate()
	add_child(tile)
	tile.global_position = Vector3(pos.x * 2.0, 0, pos.y * 2.0)
	
	# Передаём данные тайла
	if tile.has_method("setup_tile"):
		tile.call("setup_tile", tile_data, pos)
	
	# Сохраняем в словарь
	var tile_key: Array = [0, pos]
	tiles[tile_key] = tile

func _on_world_gen_started(seed: int) -> void:
	_post_chat("🌍 Генерация мира (сид: %d)..." % seed)

func _on_world_gen_completed(tile_count: int) -> void:
	_post_chat("✅ Генерация завершена: %d тайлов" % tile_count)

func _on_tile_generated(pos: Vector2i, tile_data: TileBiomeData) -> void:
	# Можно добавить логирование или визуальные эффекты
	pass

func _spawn_initial_mobs() -> void:
	if not is_instance_valid(BestiaryDB) or BestiaryDB.all_mobs.is_empty():
		return
	
	var hostile_mobs: Array = []
	for mob in BestiaryDB.all_mobs:
		if mob is MobData and mob.faction == MobData.MobFaction.HOSTILE:
			hostile_mobs.append(mob)
	
	if hostile_mobs.is_empty():
		return
	
	var spawn_count: int = randi_range(3, 5)
	var tile_keys: Array = tiles.keys()
	
	for i in range(spawn_count):
		if tile_keys.is_empty():
			break
		
		var mob_data: MobData = hostile_mobs[randi() % hostile_mobs.size()]
		var random_key: Array = tile_keys[randi() % tile_keys.size()]
		var dimension: int = random_key[0]
		var grid_pos: Vector2i = random_key[1]
		
		_spawn_mob_at_tile(mob_data.mob_name, dimension, grid_pos)
	
	_log_system("👹 Заспавнено %d мобов" % spawn_count)

func _generate_island(dimension: int, card_pool: Array, tile_count: int) -> void:
	if card_pool.is_empty() or not is_instance_valid(tile_scene):
		return
	
	# Строим плотный круг без дыр
	var radius: int = int(ceil(sqrt(float(tile_count)))) + 1
	var candidates: Array[Vector2i] = []
	for x in range(-radius, radius + 1):
		for y in range(-radius, radius + 1):
			var dist_sq: int = x * x + y * y
			if dist_sq <= radius * radius:
				candidates.append(Vector2i(x, y))
	
	# Сортируем по расстоянию от центра
	candidates.sort_custom(func(a, b):
		var da: int = a.x * a.x + a.y * a.y
		var db: int = b.x * b.x + b.y * b.y
		return da < db
	)
	
	if candidates.size() > tile_count:
		candidates.resize(tile_count)
	
	# Создаём тайлы
	for grid_pos in candidates:
		var tile_key: Array = [dimension, grid_pos]
		if tiles.has(tile_key):
			continue
		
		var card: Resource = card_pool[randi() % card_pool.size()]
		if not is_instance_valid(card):
			continue
		
		var tile: Node3D = tile_scene.instantiate()
		add_child(tile)
		tile.global_position = Vector3(grid_pos.x * 2.0, 0, grid_pos.y * 2.0)
		
		if tile.has_method("setup"):
			tile.call("setup", card, grid_pos)
		
		tiles[tile_key] = tile

func _pick_biome_centers(card_pool: Array, positions: Array[Vector2i]) -> Array[Dictionary]:
	var centers: Array[Dictionary] = []
	var biome_count: int = mini(6, card_pool.size())
	for i in range(biome_count):
		var card: Resource = card_pool[i % card_pool.size()]
		if not is_instance_valid(card):
			continue
		var pos: Vector2i = positions[randi() % positions.size()]
		centers.append({
			"pos": pos,
			"card": card,
			"biome": str(card.get("biome")) if card.get("biome") != null else "PLAINS"
		})
	return centers

func _get_biome_for_position(pos: Vector2i, centers: Array[Dictionary], card_pool: Array) -> Resource:
	if centers.is_empty():
		return card_pool[randi() % card_pool.size()]
	
	var best_card: Resource = null
	var best_dist: int = 999999
	for center in centers:
		var cp: Vector2i = center["pos"]
		var d: int = abs(pos.x - cp.x) + abs(pos.y - cp.y)
		if d < best_dist:
			best_dist = d
			best_card = center["card"]
	
	return best_card if is_instance_valid(best_card) else card_pool[randi() % card_pool.size()]


func _pick_weighted_card(card_pool: Array) -> Resource:
	if card_pool.is_empty():
		return null
	
	var total_weight: float = 0.0
	for card_variant: Variant in card_pool:
		var card: Resource = card_variant as Resource
		if is_instance_valid(card) and card.has_method("get") and card.get("spawn_weight") != null:
			total_weight += maxf(0.0, float(card.get("spawn_weight")))
	
	if total_weight <= 0.0:
		return card_pool[randi() % card_pool.size()]
	
	var roll: float = randf() * total_weight
	var cumulative: float = 0.0
	for card_variant: Variant in card_pool:
		var card: Resource = card_variant as Resource
		if not is_instance_valid(card):
			continue
		var weight: float = float(card.get("spawn_weight")) if card.has_method("get") else 1.0
		cumulative += maxf(0.0, weight)
		if roll <= cumulative:
			return card
	
	return card_pool.back()

# ============================================================
# СПАВН ИГРОКОВ
# ============================================================
func _spawn_test_players() -> void:
	if not is_instance_valid(pawn_scene):
		return
	
	var pawn: Node3D = pawn_scene.instantiate()
	add_child(pawn)
	pawn.global_position = Vector3(0, 0.5, 0)
	
	if pawn.has_method("setup"):
		pawn.call("setup", null, Vector2i.ZERO, Vector3(0, 0.5, 0))
	
	pawns.append(pawn)
	pawn.add_to_group("players")
	_log_system("Игрок создан.")

# ============================================================
# ЛИМИТЫ МОБОВ
# ============================================================
func _update_mob_limits() -> void:
	player_level_bonus = 0

func _get_effective_mob_limit() -> int:
	var limit: int = base_mob_limit + player_level_bonus
	if has_active_herald:
		limit += herald_mob_bonus
	return limit

# ============================================================
# UI: ПАНЕЛЬ ДЕЙСТВИЙ
# ============================================================
func _build_action_buttons_panel() -> void:
	if is_instance_valid(_action_buttons_panel):
		return
	
	_action_buttons_panel = VBoxContainer.new()
	_action_buttons_panel.name = "ActionButtonsPanel"
	_action_buttons_panel.position = Vector2(20, 300)
	add_child(_action_buttons_panel)
	
	var btn_bestiary: Button = Button.new()
	btn_bestiary.text = "📖 Бестиарий"
	btn_bestiary.custom_minimum_size = Vector2(200, 36)
	btn_bestiary.pressed.connect(_on_bestiary_pressed)
	_action_buttons_panel.add_child(btn_bestiary)

func _on_bestiary_pressed() -> void:
	if is_instance_valid(BestiaryDB) and BestiaryDB.has_method("open_bestiary"):
		BestiaryDB.call("open_bestiary")
	else:
		_log_system("[color=#ff6b6d]Бестиарий недоступен[/color]")

# ============================================================
# ПРОВЕРКА ПЕРЕХОДА МЕЖДУ БИОМАМИ
# ============================================================
func check_biome_transition_for_player(pawn: PlayerPawn, new_tile: Node3D) -> void:
	if not is_instance_valid(_status_system):
		return
	if not is_instance_valid(new_tile) or not new_tile.has_method("get_card_data"):
		return
	
	var old_biome: CardData = _get_player_current_biome(pawn)
	var new_biome: CardData = new_tile.get_card_data()
	
	if not is_instance_valid(old_biome) or not is_instance_valid(new_biome):
		return
	
	if old_biome.biome == new_biome.biome:
		return
	
	var result: Dictionary = _status_system.check_biome_transition(
		pawn, old_biome, new_biome, true
	)
	
	if result.get("applied", false):
		if result.get("type") == "bonus":
			_apply_biome_bonus(pawn, new_biome)
		elif result.get("type") == "save_throw":
			_handle_biome_save_result(pawn, new_biome, result.get("result", {}))
	
	_check_player_faith_infection(pawn, new_tile)

func _get_player_current_biome(pawn: PlayerPawn) -> CardData:
	var tile_key: Array = [pawn.current_dimension, pawn.grid_pos]
	var tile: Node3D = tiles.get(tile_key) as Node3D
	if is_instance_valid(tile) and tile.has_method("get_card_data"):
		return tile.get_card_data()
	return null

func _apply_biome_bonus(pawn: PlayerPawn, biome: CardData) -> void:
	match biome.status_type:
		CardData.StatusType.ATK_BONUS:
			pass
		CardData.StatusType.DEF_BONUS:
			pass
		CardData.StatusType.SPD_BONUS:
			pass
		CardData.StatusType.SAFE_ZONE:
			_log_system("🛡️ %s входит в безопасную зону: %s" % [
				pawn.character_name, biome.get_biome_display_name()
			])

func _handle_biome_save_result(pawn: PlayerPawn, biome: CardData, result: Dictionary) -> void:
	var success: bool = result.get("success", false)
	var partial: bool = result.get("partial", false)
	var status_name: String = result.get("status_name", "???")
	var biome_name: String = result.get("biome_name", "???")
	
	if success:
		_log_system("✅ %s успешно прошёл проверку против [%s] в [%s]" % [
			pawn.character_name, status_name, biome_name
		])
	elif partial:
		var half_damage: int = max(1, biome.status_value / 2)
		pawn.max_hp -= half_damage
		_log_system("⚠️ %s частично устоял против [%s]: -%d HP" % [
			pawn.character_name, status_name, half_damage
		])
	else:
		var damage: int = biome.status_value
		pawn.max_hp -= damage
		_log_system("❌ %s провалил проверку против [%s]: -%d HP" % [
			pawn.character_name, status_name, damage
		])
	
	if pawn.is_dead():
		_log_system("💀 %s погиб от статуса [%s] в [%s]!" % [
			pawn.character_name, status_name, biome_name
		])

func _check_player_faith_infection(pawn: PlayerPawn, _tile: Node3D) -> void:
	if not is_instance_valid(_faith_system):
		return
	if pawn.is_believer:
		return
	
	var nearby_believer: MobData = null
	var nearby_prophet: bool = false
	var believers_count: int = 0
	
	for mob_key: Variant in active_mobs.keys():
		var mob: Node3D = active_mobs[mob_key] as Node3D
		if not is_instance_valid(mob) or not mob.has_method("get_mob_data"):
			continue
		var mob_data: MobData = mob.get_mob_data()
		if not is_instance_valid(mob_data) or not mob_data.is_believer:
			continue
		
		var mob_pos: Vector2i = mob_key[1] as Vector2i
		var distance: int = abs(pawn.grid_pos.x - mob_pos.x) + abs(pawn.grid_pos.y - mob_pos.y)
		
		if distance <= 2:
			believers_count += 1
			if nearby_believer == null:
				nearby_believer = mob_data
			if mob_data.is_prophet:
				nearby_prophet = true
	
	if believers_count > 0 and is_instance_valid(nearby_believer):
		var infected: bool = _faith_system.check_player_infection(
			pawn, nearby_believer, nearby_prophet, false,
			believers_count,
			pawn.max_hp < (pawn.max_hp * 0.3),
			false
		)
		
		if infected:
			_log_system("🙏 %s заразился верой от [%s]!" % [
				pawn.character_name, nearby_believer.get_display_name()
			])

# ============================================================
# ОБРАБОТЧИКИ СИГНАЛОВ СТАТУСОВ
# ============================================================
func _on_biome_status_applied(_biome_name: String, status_name: String, result: Dictionary) -> void:
	var roll: int = result.get("roll", 0)
	var total: int = result.get("total", 0)
	var target: int = result.get("target", 0)
	_log_system("🎲 %s: d6(%d) = %d vs %d" % [status_name, roll, total, target])

func _on_biome_status_immune(_biome_name: String, entity_name: String) -> void:
	_log_system("🛡️ %s иммунен к статусу" % entity_name)

func _on_biome_status_bonus(_biome_name: String, entity_name: String, bonus: String) -> void:
	_log_system("✨ %s получает бонус: %s" % [entity_name, bonus])

# ============================================================
# ДОСТУП К ТАЙЛАМ
# ============================================================
func get_tile_at(dimension: int, grid_pos: Vector2i) -> Node3D:
	var tile_key: Array = [dimension, grid_pos]
	return tiles.get(tile_key, null)

func get_all_tile_keys() -> Array:
	return tiles.keys()

func is_tile_passable(pos: Vector2i) -> bool:
	var tile_key: Array = [0, pos]
	return tiles.has(tile_key)

# ============================================================
# УПРАВЛЕНИЕ ХОДАМИ
# ============================================================
func next_turn() -> void:
	if is_instance_valid(turn_order_manager) and turn_order_manager.has_method("start_new_turn"):
		turn_order_manager.call("start_new_turn")
	else:
		_fallback_next_turn()

func _fallback_next_turn() -> void:
	current_turn += 1
	is_night = (current_turn % 10) >= 5
	
	var time_str: String = "ночь" if is_night else "день"
	_log_system("🌙 Ход %d (%s)" % [current_turn, time_str])
	
	if is_night and current_turn % 10 == 5:
		_spawn_night_mobs()
	
	_update_turn_info()

# ============================================================
# ПОМОЩНИКИ ДЛЯ ЭКОСИСТЕМЫ
# ============================================================
func _get_all_active_mob_nodes() -> Array[Node]:
	var result: Array[Node] = []
	for mob_key in active_mobs.keys():
		var mob: Node = active_mobs[mob_key]
		if is_instance_valid(mob):
			result.append(mob)
	return result

# ============================================================
# ОБРАБОТЧИКИ СИГНАЛОВ ЭКОСИСТЕМЫ
# ============================================================
func _on_mob_decided_action(mob: Node, action: String, target: Node) -> void:
	var mob_name: String = "???"
	if mob.has_method("get_mob_data"):
		var data: MobData = mob.call("get_mob_data")
		if is_instance_valid(data):
			mob_name = data.mob_name
	
	match action:
		"flee":
			_log_system("🏃 %s убегает от угрозы" % mob_name)
		"hunt":
			var target_name: String = "???"
			if target != null and target.has_method("get_mob_data"):
				var tdata: MobData = target.call("get_mob_data")
				if is_instance_valid(tdata):
					target_name = tdata.mob_name
			_log_system("🎯 %s охотится на %s" % [mob_name, target_name])
		"attack":
			_log_system("⚔️ %s атакует!" % mob_name)

func _on_alliance_formed(faction_a: String, faction_b: String, duration: int) -> void:
	_log_system("🤝 Союз: %s + %s на %d ходов" % [faction_a, faction_b, duration])

func _on_mob_fled(_mob: Node, _threat: Node) -> void:
	pass

# ============================================================
# ОБРАБОТЧИКИ УНИКАЛЬНЫХ ПРЕДМЕТОВ
# ============================================================
func _on_item_generated(item: UniqueItemData, biome: String) -> void:
	_log_system("💎 Создан уникальный предмет: %s (в %s)" % [item.item_name, biome])

func _on_item_evolved(item: UniqueItemData, new_level: int) -> void:
	_log_system("📈 %s эволюционировал до уровня %d!" % [item.item_name, new_level])

func _on_item_broken(item: UniqueItemData) -> void:
	_log_system("💔 %s сломался!" % item.item_name)

# ============================================================
# ОБРАБОТЧИКИ ДЕРЕВЕНЬ
# ============================================================
func _on_bandit_attack(village: Dictionary, wave: int) -> void:
	_log_system("⚠️ Атака поборников на деревню! Волна %d" % wave)
	_spawn_bandit_wave(village, wave)

func _on_village_claimed(village: Dictionary, _player: Node) -> void:
	player_home_village = village
	_log_system("🏠 Игрок захватил деревню!")

func _on_trader_arrived(trader_type: int, tile: Vector2i, _duration: int) -> void:
	var type_names: Array[String] = ["Обычный", "Эссенций", "Артефактов"]
	var name: String = type_names[trader_type] if trader_type < type_names.size() else "???"
	_log_system("🛒 %s торговец прибыл на (%d, %d)!" % [name, tile.x, tile.y])

func _spawn_bandit_wave(village: Dictionary, wave: int) -> void:
	if not is_instance_valid(mob_pawn_scene):
		return
	
	var bandit_types: Array[String] = [
		"bandit_novice", "bandit_archer", "bandit_captain", "bandit_mage", "bandit_chief"
	]
	
	var count: int = 3 + wave * 2
	var center: Vector2i = village.get("center", Vector2i.ZERO)
	
	for i in range(count):
		var angle: float = randf() * TAU
		var dist: float = randf() * 5.0 + 2.0
		var spawn_pos: Vector2i = Vector2i(
			center.x + int(cos(angle) * dist),
			center.y + int(sin(angle) * dist)
		)
		
		var bandit_type: String = bandit_types[randi() % bandit_types.size()]
		_spawn_mob_at_tile(bandit_type, 0, spawn_pos)

func _spawn_mob_at_tile(mob_name: String, dimension: int, grid_pos: Vector2i) -> void:
	if not is_instance_valid(mob_pawn_scene):
		return
	
	if not is_instance_valid(BestiaryDB):
		return
	
	var mob_data: MobData = null
	for data in BestiaryDB.all_mobs:
		if data is MobData and data.mob_name.to_lower() == mob_name.to_lower():
			mob_data = data
			break
	
	if mob_data == null:
		return
	
	var pawn: Node3D = mob_pawn_scene.instantiate()
	add_child(pawn)
	pawn.global_position = Vector3(grid_pos.x * 2.0, 0.5, grid_pos.y * 2.0)
	
	if pawn.has_method("setup"):
		pawn.call("setup", mob_data, grid_pos)
	
	var mob_key: Array = [dimension, grid_pos]
	active_mobs[mob_key] = pawn

# ============================================================
# БОЙ
# ============================================================
func start_combat_with_mob(mob_pawn: Node3D, biome: CardData = null) -> void:
	if in_combat:
		_log_system("⚠️ Уже идёт бой!")
		return
	
	if not is_instance_valid(combat_manager):
		_log_system("❌ CombatSystem не найден!")
		return
	
	in_combat = true
	
	var player_team: Array = []
	for pawn in pawns:
		if is_instance_valid(pawn):
			player_team.append(pawn)
			break
	
	var enemy_team: Array = [mob_pawn]
	
	var arena_scene: PackedScene = preload("res://scenes/CombatArena.tscn")
	var arena: Node3D = arena_scene.instantiate()
	add_child(arena)
	current_combat_arena = arena
	
	var combat: CombatSystem = arena.get_node_or_null("CombatSystem")
	if combat != null:
		combat.combat_ended.connect(_on_combat_ended)
		combat.start_combat(player_team, enemy_team, biome)

func _on_combat_ended(result: Dictionary) -> void:
	in_combat = false
	var winner: String = result.get("winner", "unknown")
	
	if winner == "player":
		_log_system("🏆 Победа! Награды: %s" % str(result.get("rewards", {})))
		_apply_combat_rewards(result.get("rewards", {}))
		
		if randf() < 0.001:
			_log_system("💎 НАЙДЕН УНИКАЛЬНЫЙ ПРЕДМЕТ!")
			if is_instance_valid(unique_item_manager):
				var unique_item = unique_item_manager.call("generate_unique_item", "combat")
				if unique_item != null:
					_log_system("✨ %s добавлен в инвентарь!" % unique_item.item_name)
	else:
		_log_system("☠️ Поражение в бою...")
		if is_instance_valid(inventory_system):
			inventory_system.consume_satiety(3)
	
	if is_instance_valid(current_combat_arena):
		current_combat_arena.queue_free()
	current_combat_arena = null

func _apply_combat_rewards(rewards: Dictionary) -> void:
	if not is_instance_valid(inventory_system):
		return
	
	if pawns.is_empty():
		return
	var player: Node3D = pawns[0]
	if not is_instance_valid(player):
		return
	
	var xp: int = rewards.get("xp", 0)
	if xp > 0 and player.has_method("add_xp"):
		player.call("add_xp", xp)
		_log_system("✨ %s получил %d XP" % [player.character_name, xp])
	
	var emeralds: int = rewards.get("emeralds", 0)
	if emeralds > 0:
		inventory_system.add_emeralds(emeralds)
		_log_system("💎 Получено %d изумрудов" % emeralds)
	
	var essences: int = rewards.get("essences", 0)
	if essences > 0 and player.has_method("add_essence"):
		player.call("add_essence", "bad", essences)
		_log_system("✨ Получено %d эссенций" % essences)

# ============================================================
# ДЕРЕВНЯ
# ============================================================
func open_village_ui(village: Dictionary) -> void:
	var village_ui_scene: PackedScene = load("res://scenes/UI/VillageUI.tscn")
	if village_ui_scene == null:
		_log_system("❌ VillageUI.tscn не найден!")
		return
	
	var village_ui: Control = village_ui_scene.instantiate()
	village_ui.village_system = village_manager
	village_ui.inventory = inventory_system
	add_child(village_ui)
	village_ui.open_village_ui(village)
	village_ui.closed.connect(func(): village_ui.queue_free())

# ============================================================
# НОЧНОЙ СПАВН МОБОВ
# ============================================================
func _spawn_night_mobs() -> void:
	if not is_instance_valid(BestiaryDB):
		return
	
	var spawn_count: int = randi_range(1, 3)
	var hostile_mobs: Array = []
	for data in BestiaryDB.all_mobs:
		if data is MobData and data.faction == MobData.MobFaction.HOSTILE:
			hostile_mobs.append(data)
	
	if hostile_mobs.is_empty():
		return
	
	for i in range(spawn_count):
		var mob_data: MobData = hostile_mobs[randi() % hostile_mobs.size()]
		var tile_keys: Array = tiles.keys()
		if tile_keys.is_empty():
			continue
		var random_key: Array = tile_keys[randi() % tile_keys.size()]
		var dimension: int = random_key[0]
		var grid_pos: Vector2i = random_key[1]
		_spawn_mob_at_tile(mob_data.mob_name, dimension, grid_pos)
	
	_log_system("🌙 Ночь наступила. Заспавнено %d мобов" % spawn_count)

# ============================================================
# ЛУТ С МОБОВ
# ============================================================
func _get_mob_loot(mob_data: MobData) -> Dictionary:
	var loot: Dictionary = {
		"emeralds": 0,
		"essences": {},
		"items": [],
		"unique_item_chance": 0.001
	}
	
	loot["emeralds"] = randi_range(1, 5)
	
	if randf() < 0.3:
		var essence_types: Array[String] = ["bad", "normal", "good"]
		var essence_type: String = essence_types[randi() % essence_types.size()]
		loot["essences"][essence_type] = randi_range(1, 3)
	
	if mob_data.is_boss:
		loot["emeralds"] = randi_range(50, 150)
		if randf() < 0.5:
			loot["items"].append("rare_artifact")
	elif mob_data.is_elite:
		loot["emeralds"] = randi_range(20, 50)
		if randf() < 0.2:
			loot["items"].append("uncommon_item")
	else:
		if randf() < 0.1:
			loot["items"].append("common_item")
	
	return loot

# ============================================================
# ОБНОВЛЕНИЕ UI ХОДА
# ============================================================
func _update_turn_info() -> void:
	if _turn_info_label == null:
		return
	
	var phase_name: String = "Ожидание"
	if is_instance_valid(turn_order_manager):
		if turn_order_manager.has_method("get_current_phase_name"):
			phase_name = turn_order_manager.call("get_current_phase_name")
	
	_turn_info_label.text = "Ход: %d | Фаза: %s" % [current_turn, phase_name]
	
	if _season_info_label != null and is_instance_valid(season_manager):
		if season_manager.has_method("get_current_season_name"):
			var season_name: String = season_manager.call("get_current_season_name")
			_season_info_label.text = "Сезон: %s" % season_name

# ============================================================
# ОБРАБОТЧИКИ ОСТАЛЬНЫХ СИГНАЛОВ
# ============================================================
func _on_boss_spawned(_boss_pawn: Node3D, biome_center: Vector2i) -> void:
	_log_system("👹 Босс появился на (%d, %d)!" % [biome_center.x, biome_center.y])

func _on_boss_died(_boss_pawn: Node3D, rewards: Dictionary) -> void:
	_log_system("💀 Босс повержен! Награды: %s" % str(rewards))

func _on_auction_won(auction_id: int, winner: String, amount: int) -> void:
	_log_system("🏆 Аукцион #%d выигран: %s за %d изумрудов" % [auction_id, winner, amount])

func _on_synergy_activated(faction: String, level: int, description: String) -> void:
	_log_system("⚔️ Синергия %s (ур. %d): %s" % [faction, level, description])

func _on_season_changed(_old_season: int, new_season: int) -> void:
	var season_names: Array[String] = ["Весна", "Лето", "Осень", "Зима"]
	var name: String = season_names[new_season] if new_season < season_names.size() else "???"
	_log_system("🌦️ Наступил сезон: %s!" % name)

func _on_season_warning(_season: int, turns_remaining: int) -> void:
	_log_system("⚠️ Сезон сменится через %d ходов!" % turns_remaining)

func _on_event_triggered(_event_type: int, biome: String, duration: int) -> void:
	_log_system("🎲 Событие в биоме %s на %d ходов!" % [biome, duration])

func _on_event_ended(_event_type: int, biome: String) -> void:
	_log_system("⏰ Событие в биоме %s завершено" % biome)

func _on_reputation_changed(_player: String, _old_score: int, new_score: int, _new_status: int) -> void:
	_log_system("⚖️ Репутация изменена: %d" % new_score)

func _on_status_changed(player: String, _old_status: int, new_status: int) -> void:
	var status_names: Array[String] = ["Злодей", "Нейтрал", "Герой"]
	_log_system("🎭 %s теперь %s!" % [player, status_names[new_status]])

func _on_echo_created(_tile: Vector2i, _biome: String, player_name: String) -> void:
	_log_system("👻 Эхо прошлого: место смерти %s" % player_name)

func _on_legacy_mob_spawned(_mob_data: Resource, player_name: String) -> void:
	_log_system("🧟 Призрак %s появился в мире!" % player_name)
