extends Node
# ============================================================
# ЕДИНАЯ БАЗА ДАННЫХ ИГРЫ (BestiaryDB)
# Плохая История Игроков v8.7 "Эпоха Веры"
# Хранит ВСЕ ресурсы игры. Предоставляет UI бестиария.
# Поддерживает моды через систему регистрации.
# ============================================================

# ============================================================
# ЭНАУМЫ
# ============================================================
enum Dimension { OVERWORLD, NETHER, END }
enum BiomeType {
	PLAINS, SWAMP, MOUNTAINS, DARK_FOREST, JUNGLE,
	SAVANNA, PALE_GARDEN, MINE, BASALT_DELTAS,
	NETHER_FORTRESS, END, VILLAGE, DESERT,
	GOLEM_HOUSE, SPIDER_RIFT, TEMPLE, TRADER_HUT,
	PORTAL_NETHER, PORTAL_END, END_CRYSTAL
}

# ============================================================
# СИГНАЛЫ
# ============================================================
signal data_loaded()
signal bestyary_opened()
signal bestyary_closed()
signal mod_registered(mod_name: String)
signal mod_unregistered(mod_name: String)

# ============================================================
# ЭКСПОРТИРУЕМЫЕ МАССИВЫ РЕСУРСОВ (ОСНОВНЫЕ + v8.7)
# ============================================================
@export_group("Карточки биомов")
@export var all_cards: Array[Resource] = []

@export_group("Мобы")
@export var all_mobs: Array[Resource] = []

@export_group("Предметы")
@export var all_items: Array[Resource] = []

@export_group("Карты Судьбы")
@export var all_fate_cards: Array[Resource] = []

@export_group("Персонажи")
@export var all_characters: Array[Resource] = []

@export_group("Чертежи")
@export var all_blueprints: Array[Resource] = []

@export_group("Эссенции (v8.7)")
@export var all_essences: Array[Resource] = []

@export_group("Пайки (v8.7)")
@export var all_rations: Array[Resource] = []

@export_group("Свитки (v8.7)")
@export var all_scrolls: Array[Resource] = []

@export_group("Авто-сканирование (v8.7)")
@export var auto_scan_enabled: bool = true
@export var scan_folders: Array[String] = [
	"res://data/essences/",
	"res://data/rations/",
	"res://data/scrolls/",
	"res://data/buildings/",
	"res://data/mobs/",
	"res://data/cards/",
	"res://data/items/",
	"res://data/blueprints/",
	"res://data/fate_cards/",
	"res://data/characters/"
]

@export_group("Референсы")
@export var reference_art_db: Resource = null

# ============================================================
# СИСТЕМА МОДОВ (v8.7)
# ============================================================
var mod_resources: Dictionary = {}

# ============================================================
# ВНУТРЕННИЕ ПЕРЕМЕННЫЕ
# ============================================================
var _complete_game_data: Node = null
var _bestiary_ui: Control = null

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	call_deferred("_connect_game_data")
	call_deferred("_log_status")
	call_deferred("_auto_scan_resources") 

func _connect_game_data() -> void:
	_complete_game_data = get_node_or_null("/root/CompleteGameData")
	if is_instance_valid(_complete_game_data):
		print("✅ BestiaryDB: CompleteGameData подключён")
		sync_items_from_game_data()
	else:
		print("ℹ️ BestiaryDB: CompleteGameData не найден (это нормально на старте)")

func _log_status() -> void:
	var mod_count: int = mod_resources.size()
	print("📚 BestiaryDB загружен:")
	print("  Карточки: %d | Мобы: %d | Предметы: %d" % [all_cards.size(), all_mobs.size(), all_items.size()])
	print("  Карты Судьбы: %d | Персонажи: %d | Чертежи: %d" % [all_fate_cards.size(), all_characters.size(), all_blueprints.size()])
	print("  Эссенции: %d | Пайки: %d | Свитки: %d | Модов: %d" % [all_essences.size(), all_rations.size(), all_scrolls.size(), mod_count])
	emit_signal("data_loaded")

func sync_items_from_game_data() -> void:
	if not is_instance_valid(_complete_game_data): return

# ============================================================
# СИСТЕМА МОДОВ (v8.7)
# ============================================================
func register_mod(mod_name: String, resources: Dictionary) -> bool:
	if mod_resources.has(mod_name): return false
	var valid_keys: Array = ["mobs", "cards", "items", "fate_cards", "characters", "blueprints", "essences", "rations", "scrolls"]
	var is_valid: bool = false
	for key: String in valid_keys:
		if resources.has(key) and resources[key] is Array: is_valid = true
	if not is_valid: return false
	
	mod_resources[mod_name] = resources
	_integrate_mod_resources(resources)
	mod_registered.emit(mod_name)
	print("✅ BestiaryDB: Мод '%s' зарегистрирован" % mod_name)
	return true

func unregister_mod(mod_name: String) -> bool:
	if not mod_resources.has(mod_name): return false
	var resources: Dictionary = mod_resources[mod_name]
	_remove_mod_resources(resources)
	mod_resources.erase(mod_name)
	mod_unregistered.emit(mod_name)
	print("✅ BestiaryDB: Мод '%s' удалён" % mod_name)
	return true

func _integrate_mod_resources(resources: Dictionary) -> void:
	var maps: Dictionary = {"mobs": all_mobs, "cards": all_cards, "items": all_items, "fate_cards": all_fate_cards, "characters": all_characters, "blueprints": all_blueprints, "essences": all_essences, "rations": all_rations, "scrolls": all_scrolls}
	for key: String in maps.keys():
		if resources.has(key) and resources[key] is Array:
			var target: Array = maps[key]
			for res: Variant in resources[key]:
				if is_instance_valid(res) and not target.has(res): target.append(res)

func _remove_mod_resources(resources: Dictionary) -> void:
	var maps: Dictionary = {"mobs": all_mobs, "cards": all_cards, "items": all_items, "fate_cards": all_fate_cards, "characters": all_characters, "blueprints": all_blueprints, "essences": all_essences, "rations": all_rations, "scrolls": all_scrolls}
	for key: String in maps.keys():
		if resources.has(key) and resources[key] is Array:
			var target: Array = maps[key]
			for res: Variant in resources[key]:
				if target.has(res): target.erase(res)

# ============================================================
# МЕТОДЫ ПОИСКА И ФИЛЬТРАЦИИ
# ============================================================
func get_card_by_biome(biome_name: String) -> Resource:
	for card in all_cards:
		if is_instance_valid(card) and card.has_method("get_biome_display_name"):
			if card.get_biome_display_name().to_lower() == biome_name.to_lower(): return card
	return null

func get_mob_by_name(mob_name: String) -> Resource:
	for mob in all_mobs:
		if is_instance_valid(mob):
			var name_val: String = str(mob.get("mob_name")) if "mob_name" in mob else ""
			if name_val == mob_name: return mob
	return null

func get_item_by_name(item_name: String) -> Resource:
	for item in all_items:
		if is_instance_valid(item):
			var name_val: String = str(item.get("item_name")) if "item_name" in item else ""
			if name_val == item_name: return item
	return null

func get_blueprint_by_name(blueprint_name: String) -> Resource:
	for bp in all_blueprints:
		if is_instance_valid(bp):
			var name_val: String = str(bp.get("blueprint_name")) if "blueprint_name" in bp else ""
			if name_val == blueprint_name: return bp
	return null

func get_cards_by_dimension(dim: int) -> Array:
	var result: Array = []
	for card in all_cards:
		if is_instance_valid(card):
			var card_dim: int = int(card.get("dimension")) if "dimension" in card else -1
			if card_dim == dim: result.append(card)
	return result

func get_mobs_by_biome(biome: String) -> Array:
	var result: Array = []
	for mob in all_mobs:
		if is_instance_valid(mob):
			var mob_biome: String = str(mob.get("preferred_biome")) if "preferred_biome" in mob else ""
			if mob_biome == biome: result.append(mob)
	return result

func get_mobs_by_faction(faction: int) -> Array:
	var result: Array = []
	for mob in all_mobs:
		if is_instance_valid(mob):
			var mob_faction: int = int(mob.get("faction")) if "faction" in mob else -1
			if mob_faction == faction: result.append(mob)
	return result

func get_heralds() -> Array:
	var result: Array = []
	for mob in all_mobs:
		if not is_instance_valid(mob): continue
		var is_elite: bool = bool(mob.get("is_elite")) if "is_elite" in mob else false
		var is_boss: bool = bool(mob.get("is_boss")) if "is_boss" in mob else false
		var faction: int = int(mob.get("faction")) if "faction" in mob else 0
		if faction == 2 and not is_boss and is_elite: result.append(mob)
	return result

# ============================================================
# ИНТЕРФЕЙС БЕСТИАРИЯ
# ============================================================
func open_bestiary() -> void:
	if is_instance_valid(_bestiary_ui):
		_bestiary_ui.queue_free()
		_bestiary_ui = null
	
	var layer: CanvasLayer = CanvasLayer.new()
	layer.name = "BestiaryCanvasLayer"
	layer.layer = 100
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	
	var current_scene: Node = get_tree().current_scene
	if is_instance_valid(current_scene):
		current_scene.add_child(layer)
	else:
		push_warning("BestiaryDB: нет текущей сцены для отображения UI")
		return
	
	_bestiary_ui = _build_bestiary_ui()
	layer.add_child(_bestiary_ui)
	
	emit_signal("bestyary_opened")
	if is_instance_valid(GameChat): GameChat.post_system("📖 Бестиарий открыт")

func close_bestiary() -> void:
	if is_instance_valid(_bestiary_ui):
		var parent: Node = _bestiary_ui.get_parent()
		_bestiary_ui.queue_free()
		_bestiary_ui = null
		if is_instance_valid(parent) and parent is CanvasLayer: parent.queue_free()
	
	emit_signal("bestyary_closed")
	if is_instance_valid(GameChat): GameChat.post_system("📖 Бестиарий закрыт")

func _build_bestiary_ui() -> Control:
	var root: Control = Control.new()
	root.name = "BestiaryUI"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.08, 0.08, 0.12, 0.97)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 50)
	margin.add_theme_constant_override("margin_right", 50)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 40)
	root.add_child(margin)
	
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 15)
	margin.add_child(vbox)
	
	var title: Label = Label.new()
	title.text = "📖 БЕСТИАРИЙ — Плохая История Игроков v8.7"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(1, 0.82, 0.4))
	vbox.add_child(title)
	
	var stats_lbl: Label = Label.new()
	stats_lbl.text = "Мобов: %d | Биомов: %d | Предметов: %d | Карт Судьбы: %d | Персонажей: %d | Чертежей: %d | Эссенций: %d | Пайков: %d | Свитков: %d" % [
		all_mobs.size(), all_cards.size(), all_items.size(), all_fate_cards.size(), all_characters.size(), all_blueprints.size(), all_essences.size(), all_rations.size(), all_scrolls.size()
	]
	stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_lbl.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	vbox.add_child(stats_lbl)
	
	var tabs: TabContainer = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(tabs)
	
	# Создаем все вкладки
	var tab_configs: Array = [
		{"name": "👹 Мобы", "func": _populate_mobs_tab},
		{"name": "🗺️ Биомы", "func": _populate_biomes_tab},
		{"name": "⚔️ Предметы", "func": _populate_items_tab},
		{"name": "💎 Артефакты", "func": _populate_artifacts_tab},
		{"name": "✨ Эссенции", "func": _populate_essences_tab},
		{"name": "🍖 Пайки", "func": _populate_rations_tab},
		{"name": "📜 Свитки", "func": _populate_scrolls_tab},
		{"name": "🎴 Карты Судьбы", "func": _populate_fate_tab},
		{"name": "👤 Персонажи", "func": _populate_characters_tab},
		{"name": "🔨 Чертежи", "func": _populate_blueprints_tab},
		{"name": "⭐ Вестники", "func": _populate_heralds_tab},
		{"name": "🔌 Моды", "func": _populate_mods_tab},
		{"name": "📊 Статистика", "func": _populate_stats_tab}
	]
	
	for config: Dictionary in tab_configs:
		var tab_container: VBoxContainer = VBoxContainer.new()
		tab_container.name = config["name"]
		tabs.add_child(tab_container)
		config["func"].call(tab_container)
	
	var close_btn: Button = Button.new()
	close_btn.text = "✕ Закрыть (ESC)"
	close_btn.custom_minimum_size = Vector2(0, 40)
	close_btn.pressed.connect(close_bestiary)
	vbox.add_child(close_btn)
	
	return root

# ============================================================
# ВКЛАДКИ: СТАРЫЕ (СОХРАНЕНЫ 1-в-1)
# ============================================================
func _populate_mobs_tab(container: VBoxContainer) -> void:
	if all_mobs.is_empty():
		var lbl: Label = Label.new(); lbl.text = "Мобы не загружены."; container.add_child(lbl); return
	var scroll: ScrollContainer = ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; container.add_child(scroll)
	var vbox: VBoxContainer = VBoxContainer.new(); vbox.add_theme_constant_override("separation", 8); scroll.add_child(vbox)
	var factions: Array = [
		{"id": 2, "name": "Враждебные (HOSTILE)", "color": Color(1, 0.4, 0.4)},
		{"id": 0, "name": "Мирные (PEACEFUL)", "color": Color(0.4, 1, 0.4)},
		{"id": 1, "name": "Нейтральные (NEUTRAL)", "color": Color(1, 1, 0.4)},
		{"id": 3, "name": "Боссы (BOSS)", "color": Color(0.7, 0.3, 1)}
	]

	for faction_data: Dictionary in factions:
		var faction_mobs: Array = []
		for mob in all_mobs:
			if not is_instance_valid(mob): continue
			var mob_faction: int = int(mob.get("faction")) if "faction" in mob else 0
			var is_elite: bool = bool(mob.get("is_elite")) if "is_elite" in mob else false
			if mob_faction == faction_data["id"] and not is_elite: faction_mobs.append(mob)
		if faction_mobs.is_empty(): continue
		var faction_lbl: Label = Label.new()
		faction_lbl.text = "━━━ %s (%d) ━━━" % [faction_data["name"], faction_mobs.size()]
		faction_lbl.add_theme_color_override("font_color", faction_data["color"])
		faction_lbl.add_theme_font_size_override("font_size", 16)
		vbox.add_child(faction_lbl)
		for mob in faction_mobs:
			var btn: Button = _create_mob_button(mob, false)
			vbox.add_child(btn)

func _create_mob_button(mob: Resource, is_herald_view: bool) -> Button:
	var btn: Button = Button.new()
	var mob_name: String = str(mob.get("mob_name")) if "mob_name" in mob else "???"
	var max_hp: int = int(mob.get("max_hp")) if "max_hp" in mob else 0
	var atk: int = int(mob.get("atk")) if "atk" in mob else 0
	var defense: int = int(mob.get("defense")) if "defense" in mob else 0
	var spd: int = int(mob.get("spd")) if "spd" in mob else 0
	var is_boss: bool = bool(mob.get("is_boss")) if "is_boss" in mob else false
	var is_elite: bool = bool(mob.get("is_elite")) if "is_elite" in mob else false
	var faction: int = int(mob.get("faction")) if "faction" in mob else 0
	
	var loot_info: String = ""
	if "loot_table" in mob and is_instance_valid(mob.get("loot_table")):
		var loot_table: Resource = mob.get("loot_table")
		if loot_table.has_method("get_total_entries"):
			var total: int = int(loot_table.call("get_total_entries"))
			if total > 0: loot_info = " | 🎲 %d" % total
	
	var status_tag: String = ""
	if is_boss: status_tag = " [color=#b44cff][БОСС][/color]"
	elif is_elite: status_tag = " [color=#b44cff][ВЕСТНИК][/color]"
	
	btn.text = "%s%s — HP:%d ATK:%d DEF:%d SPD:%d%s" % [mob_name, status_tag, max_hp, atk, defense, spd, loot_info]
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	
	var color: Color = Color.WHITE
	match faction:
		0: color = Color(0.6, 1, 0.6)   # PEACEFUL
		1: color = Color(1, 1, 0.6)     # NEUTRAL
		2: color = Color(1, 0.6, 0.6)   # HOSTILE
		3: color = Color(0.8, 0.5, 1)   # BOSS
	if is_herald_view or is_elite: color = Color(0.8, 0.4, 1)
	
	btn.add_theme_color_override("font_color", color)
	btn.pressed.connect(_show_mob_details.bind(mob))
	return btn

func _populate_biomes_tab(container: VBoxContainer) -> void:
	if all_cards.is_empty():
		var lbl: Label = Label.new(); lbl.text = "Биомы не загружены."; container.add_child(lbl); return
	var scroll: ScrollContainer = ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; container.add_child(scroll)
	var vbox: VBoxContainer = VBoxContainer.new(); vbox.add_theme_constant_override("separation", 8); scroll.add_child(vbox)
	var dimensions: Array = [
		{"id": 0, "name": "🌳 Верхний мир (Overworld)"},
		{"id": 1, "name": "🔥 Ад (Nether)"},
		{"id": 2, "name": "🌌 Край (End)"}
	]
	for dim_data: Dictionary in dimensions:
		var dim_cards: Array = get_cards_by_dimension(dim_data["id"])
		if dim_cards.is_empty(): continue
		var dim_lbl: Label = Label.new()
		dim_lbl.text = "━━━ %s (%d) ━━━" % [dim_data["name"], dim_cards.size()]
		dim_lbl.add_theme_color_override("font_color", Color(1, 0.82, 0.4))
		dim_lbl.add_theme_font_size_override("font_size", 16)
		vbox.add_child(dim_lbl)
		for card in dim_cards:
			var card_name: String = str(card.get("card_name")) if "card_name" in card else "???"
			var biome: String = str(card.get("biome")) if "biome" in card else ""
			var weight: float = float(card.get("spawn_weight")) if "spawn_weight" in card else 1.0
			var mob_info: String = ""
			if "mob_spawn_table" in card and is_instance_valid(card.get("mob_spawn_table")):
				var spawn_table: Resource = card.get("mob_spawn_table")
				if spawn_table.has_method("get_total_entries"):
					var total: int = int(spawn_table.call("get_total_entries"))
					if total > 0: mob_info = " | 👹 %d" % total
			var btn: Button = Button.new()
			btn.text = "%s (%s) — Вес: %.1f%s" % [card_name, biome, weight, mob_info]
			btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
			btn.pressed.connect(_show_biome_details.bind(card))
			vbox.add_child(btn)

func _populate_items_tab(container: VBoxContainer) -> void:
	var regular_items: Array = []
	for item in all_items:
		if not is_instance_valid(item): continue
		var category: int = int(item.get("category")) if "category" in item else 0
		if category != 4: regular_items.append(item)
	if regular_items.is_empty():
		var lbl: Label = Label.new(); lbl.text = "Предметы не загружены."; container.add_child(lbl); return
	var scroll: ScrollContainer = ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; container.add_child(scroll)
	var vbox: VBoxContainer = VBoxContainer.new(); vbox.add_theme_constant_override("separation", 8); scroll.add_child(vbox)
	for item in regular_items:
		var item_name: String = str(item.get("item_name")) if "item_name" in item else "???"
		var desc: String = str(item.get("description")) if "description" in item else ""
		var category: int = int(item.get("category")) if "category" in item else 0
		var cat_name: String = ""
		match category:
			0: cat_name = "[Ресурс]"
			1: cat_name = "[Оружие]"
			2: cat_name = "[Броня]"
			3: cat_name = "[Еда]"
			5: cat_name = "[Зелье]"
			_: cat_name = "[Предмет]"
		var btn: Button = Button.new()
		btn.text = "%s %s — %s" % [cat_name, item_name, desc]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(_show_item_details.bind(item))
		vbox.add_child(btn)

func _populate_artifacts_tab(container: VBoxContainer) -> void:
	var artifacts: Array = []
	for item in all_items:
		if not is_instance_valid(item): continue
		var category: int = int(item.get("category")) if "category" in item else 0
		if category == 4: artifacts.append(item)
	if artifacts.is_empty():
		var lbl: Label = Label.new(); lbl.text = "Артефакты не загружены."; container.add_child(lbl); return
	var scroll: ScrollContainer = ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; container.add_child(scroll)
	var vbox: VBoxContainer = VBoxContainer.new(); vbox.add_theme_constant_override("separation", 8); scroll.add_child(vbox)
	for item in artifacts:
		var item_name: String = str(item.get("item_name")) if "item_name" in item else "???"
		var desc: String = str(item.get("description")) if "description" in item else ""
		var btn: Button = Button.new()
		btn.text = "💎 %s — %s" % [item_name, desc]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_color_override("font_color", Color(0.7, 0.3, 1))
		btn.pressed.connect(_show_item_details.bind(item))
		vbox.add_child(btn)

func _populate_fate_tab(container: VBoxContainer) -> void:
	if all_fate_cards.is_empty():
		var lbl: Label = Label.new(); lbl.text = "Карты Судьбы не загружены."; container.add_child(lbl); return
	var scroll: ScrollContainer = ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; container.add_child(scroll)
	var vbox: VBoxContainer = VBoxContainer.new(); vbox.add_theme_constant_override("separation", 8); scroll.add_child(vbox)
	for card in all_fate_cards:
		if not is_instance_valid(card): continue
		var card_name: String = str(card.get("card_name")) if "card_name" in card else "???"
		var desc: String = str(card.get("description")) if "description" in card else ""
		var card_type: String = ""
		if card.has_method("get_type_name"): card_type = str(card.call("get_type_name"))
		var btn: Button = Button.new()
		btn.text = "🎴 %s (%s) — %s" % [card_name, card_type, desc]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(_show_fate_details.bind(card))
		vbox.add_child(btn)

func _populate_characters_tab(container: VBoxContainer) -> void:
	if all_characters.is_empty():
		var lbl: Label = Label.new(); lbl.text = "Персонажи не загружены."; container.add_child(lbl); return
	var scroll: ScrollContainer = ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; container.add_child(scroll)
	var vbox: VBoxContainer = VBoxContainer.new(); vbox.add_theme_constant_override("separation", 8); scroll.add_child(vbox)
	for character in all_characters:
		if not is_instance_valid(character): continue
		var character_name: String = str(character.get("character_name")) if "character_name" in character else "???"
		var character_class: String = str(character.get("class_name")) if "class_name" in character else ""
		var background: String = str(character.get("background")) if "background" in character else ""
		var btn: Button = Button.new()
		btn.text = "👤 %s — %s (%s)" % [character_name, character_class, background]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(_show_character_details.bind(character))
		vbox.add_child(btn)

func _populate_blueprints_tab(container: VBoxContainer) -> void:
	if all_blueprints.is_empty():
		var lbl: Label = Label.new(); lbl.text = "Чертежи не загружены."; container.add_child(lbl); return
	var scroll: ScrollContainer = ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; container.add_child(scroll)
	var vbox: VBoxContainer = VBoxContainer.new(); vbox.add_theme_constant_override("separation", 8); scroll.add_child(vbox)
	for bp in all_blueprints:
		if not is_instance_valid(bp): continue
		var bp_name: String = str(bp.get("blueprint_name")) if "blueprint_name" in bp else "???"
		var desc: String = str(bp.get("description")) if "description" in bp else ""
		var btn: Button = Button.new()
		btn.text = "🔨 %s — %s" % [bp_name, desc]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(_show_blueprint_details.bind(bp))
		vbox.add_child(btn)

func _populate_heralds_tab(container: VBoxContainer) -> void:
	var heralds: Array = get_heralds()
	if heralds.is_empty():
		var empty_info: Label = Label.new()
		empty_info.text = "Вестники — это усиленные HOSTILE мобы (не боссы).\nПри появлении увеличивают лимит мобов на карте.\nДают бонусный XP и улучшенный лут.\n\nВестники не загружены. Добавьте .tres мобов с is_elite=true и faction=HOSTILE."
		empty_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_info.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
		container.add_child(empty_info)
		return
	var scroll: ScrollContainer = ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; container.add_child(scroll)
	var vbox: VBoxContainer = VBoxContainer.new(); vbox.add_theme_constant_override("separation", 8); scroll.add_child(vbox)
	var header_info: Label = Label.new()
	header_info.text = "★ ВЕСТНИКИ — усиленные HOSTILE мобы. При появлении увеличивают лимит мобов на карте."
	header_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header_info.add_theme_color_override("font_color", Color(0.8, 0.4, 1))
	vbox.add_child(header_info)
	for mob_variant: Variant in heralds:
		var mob: Resource = mob_variant as Resource
		if is_instance_valid(mob):
			var btn: Button = _create_mob_button(mob, true)
			vbox.add_child(btn)

func _populate_stats_tab(container: VBoxContainer) -> void:
	var scroll: ScrollContainer = ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; container.add_child(scroll)
	var vbox: VBoxContainer = VBoxContainer.new(); vbox.add_theme_constant_override("separation", 10); scroll.add_child(vbox)
	var title: Label = Label.new()
	title.text = "📊 СТАТИСТИКА БАЗЫ ДАННЫХ"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color(1, 0.82, 0.4))
	vbox.add_child(title)
	var stats_text: String = "[b]Всего ресурсов:[/b]\n"
	stats_text += "• Карточек биомов: %d\n" % all_cards.size()
	stats_text += "• Мобов: %d\n" % all_mobs.size()
	stats_text += "• Предметов: %d\n" % all_items.size()
	stats_text += "• Карт Судьбы: %d\n" % all_fate_cards.size()
	stats_text += "• Персонажей: %d\n" % all_characters.size()
	stats_text += "• Чертежей: %d\n" % all_blueprints.size()
	stats_text += "• Эссенций: %d\n" % all_essences.size()
	stats_text += "• Пайков: %d\n" % all_rations.size()
	stats_text += "• Свитков: %d\n\n" % all_scrolls.size()
	
	var hostile_count: int = 0; var peaceful_count: int = 0; var neutral_count: int = 0; var boss_count: int = 0; var herald_count: int = 0
	for mob in all_mobs:
		if not is_instance_valid(mob): continue
		var faction: int = int(mob.get("faction")) if "faction" in mob else 0
		var is_elite: bool = bool(mob.get("is_elite")) if "is_elite" in mob else false
		var is_boss: bool = bool(mob.get("is_boss")) if "is_boss" in mob else false
		if is_boss: boss_count += 1
		elif is_elite and faction == 2: herald_count += 1
		else:
			match faction:
				0: peaceful_count += 1
				1: neutral_count += 1
				2: hostile_count += 1
	stats_text += "[b]Мобы по фракциям:[/b]\n"
	stats_text += "[color=#ff6b6d]• Враждебные: %d[/color]\n" % hostile_count
	stats_text += "[color=#6bff6b]• Мирные: %d[/color]\n" % peaceful_count
	stats_text += "[color=#ffff6b]• Нейтральные: %d[/color]\n" % neutral_count
	stats_text += "[color=#b44cff]• Боссы: %d[/color]\n" % boss_count
	stats_text += "[color=#b44cff]• Вестники: %d[/color]\n\n" % herald_count
	
	var overworld_count: int = get_cards_by_dimension(0).size()
	var nether_count: int = get_cards_by_dimension(1).size()
	var end_count: int = get_cards_by_dimension(2).size()
	stats_text += "[b]Биомы по измерениям:[/b]\n"
	stats_text += "• Верхний мир: %d\n" % overworld_count
	stats_text += "• Ад: %d\n" % nether_count
	stats_text += "• Край: %d\n\n" % end_count
	
	var resource_count: int = 0; var weapon_count: int = 0; var armor_count: int = 0; var food_count: int = 0; var potion_count: int = 0; var artifact_count: int = 0
	for item in all_items:
		if not is_instance_valid(item): continue
		var category: int = int(item.get("category")) if "category" in item else 0
		match category:
			0: resource_count += 1
			1: weapon_count += 1
			2: armor_count += 1
			3: food_count += 1
			4: artifact_count += 1
			5: potion_count += 1
	stats_text += "[b]Предметы по категориям:[/b]\n"
	stats_text += "• Ресурсы: %d\n" % resource_count
	stats_text += "• Оружие: %d\n" % weapon_count
	stats_text += "• Броня: %d\n" % armor_count
	stats_text += "• Еда: %d\n" % food_count
	stats_text += "• Зелья: %d\n" % potion_count
	stats_text += "• Артефакты: %d\n" % artifact_count
	
	var stats_lbl: RichTextLabel = RichTextLabel.new()
	stats_lbl.bbcode_enabled = true; stats_lbl.fit_content = true; stats_lbl.scroll_active = false
	stats_lbl.text = stats_text
	vbox.add_child(stats_lbl)

# ============================================================
# ВКЛАДКИ: НОВЫЕ (v8.7)
# ============================================================
func _populate_essences_tab(container: VBoxContainer) -> void:
	if all_essences.is_empty():
		var lbl: Label = Label.new(); lbl.text = "Эссенции не загружены."; container.add_child(lbl); return
	var scroll: ScrollContainer = ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; container.add_child(scroll)
	var vbox: VBoxContainer = VBoxContainer.new(); vbox.add_theme_constant_override("separation", 8); scroll.add_child(vbox)
	for essence in all_essences:
		if not is_instance_valid(essence): continue
		var essence_name: String = str(essence.get("essence_name")) if "essence_name" in essence else "???"
		var essence_type: int = int(essence.get("essence_type")) if "essence_type" in essence else 0
		var value: int = int(essence.get("value")) if "value" in essence else 0
		var type_names: Array = ["Плохая", "Нормальная", "Хорошая", "Редкая", "Мифическая", "Легендарная", "Огненная"]
		var type_colors: Array = [Color(0.5, 0.7, 0.5), Color(0.3, 0.9, 0.3), Color(0.3, 0.6, 1.0), Color(0.7, 0.3, 1.0), Color(1.0, 0.6, 0.2), Color(1.0, 0.85, 0.2), Color(1.0, 0.2, 0.1)]
		var type_name: String = type_names[essence_type] if essence_type < type_names.size() else "???"
		var type_color: Color = type_colors[essence_type] if essence_type < type_colors.size() else Color.WHITE
		var btn: Button = Button.new()
		btn.text = "✨ %s [%s] — Ценность: %d" % [essence_name, type_name, value]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_color_override("font_color", type_color)
		btn.pressed.connect(_show_essence_details.bind(essence))
		vbox.add_child(btn)

func _populate_rations_tab(container: VBoxContainer) -> void:
	if all_rations.is_empty():
		var lbl: Label = Label.new(); lbl.text = "Пайки не загружены."; container.add_child(lbl); return
	var scroll: ScrollContainer = ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; container.add_child(scroll)
	var vbox: VBoxContainer = VBoxContainer.new(); vbox.add_theme_constant_override("separation", 8); scroll.add_child(vbox)
	for ration in all_rations:
		if not is_instance_valid(ration): continue
		var ration_name: String = str(ration.get("ration_name")) if "ration_name" in ration else "???"
		var quality: int = int(ration.get("quality")) if "quality" in ration else 0
		var satiety: int = int(ration.get("satiety_restore")) if "satiety_restore" in ration else 0
		var quality_names: Array = ["😖 Плохой", "😐 Неплохо", "🙂 Нормально", "😎 Стандарт"]
		var quality_colors: Array = [Color(0.6, 0.4, 0.3), Color(0.7, 0.6, 0.4), Color(0.6, 0.8, 0.4), Color(1.0, 0.8, 0.3)]
		var quality_name: String = quality_names[quality] if quality < quality_names.size() else "???"
		var quality_color: Color = quality_colors[quality] if quality < quality_colors.size() else Color.WHITE
		var btn: Button = Button.new()
		btn.text = "🍖 %s [%s] — Сытость: +%d" % [ration_name, quality_name, satiety]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_color_override("font_color", quality_color)
		btn.pressed.connect(_show_ration_details.bind(ration))
		vbox.add_child(btn)

func _populate_scrolls_tab(container: VBoxContainer) -> void:
	if all_scrolls.is_empty():
		var lbl: Label = Label.new(); lbl.text = "Свитки не загружены."; container.add_child(lbl); return
	var scroll: ScrollContainer = ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; container.add_child(scroll)
	var vbox: VBoxContainer = VBoxContainer.new(); vbox.add_theme_constant_override("separation", 8); scroll.add_child(vbox)
	for scroll_data in all_scrolls:
		if not is_instance_valid(scroll_data): continue
		var scroll_name: String = str(scroll_data.get("scroll_name")) if "scroll_name" in scroll_data else "???"
		var scroll_type: int = int(scroll_data.get("scroll_type")) if "scroll_type" in scroll_data else 0
		var rarity: int = int(scroll_data.get("rarity")) if "rarity" in scroll_data else 0
		var type_names: Array = ["⏳ Временной", "⚔️ Боевой", "🌍 Мировой"]
		var rarity_names: Array = ["Обычный", "Необычный", "Редкий", "Легендарный"]
		var rarity_colors: Array = [Color(0.8, 0.8, 0.8), Color(0.4, 1.0, 0.4), Color(0.4, 0.6, 1.0), Color(1.0, 0.8, 0.2)]
		var type_name: String = type_names[scroll_type] if scroll_type < type_names.size() else "???"
		var rarity_name: String = rarity_names[rarity] if rarity < rarity_names.size() else "???"
		var rarity_color: Color = rarity_colors[rarity] if rarity < rarity_colors.size() else Color.WHITE
		var btn: Button = Button.new()
		btn.text = "📜 %s [%s] [%s]" % [scroll_name, type_name, rarity_name]
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_color_override("font_color", rarity_color)
		btn.pressed.connect(_show_scroll_details.bind(scroll_data))
		vbox.add_child(btn)

func _populate_mods_tab(container: VBoxContainer) -> void:
	if mod_resources.is_empty():
		var lbl: Label = Label.new()
		lbl.text = "Моды не установлены.\n\nДля регистрации мода используйте:\nBestiaryDB.register_mod('mod_name', {\n  'mobs': [],\n  'cards': [],\n  'items': []\n})"
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		container.add_child(lbl)
		return
	var scroll: ScrollContainer = ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; container.add_child(scroll)
	var vbox: VBoxContainer = VBoxContainer.new(); vbox.add_theme_constant_override("separation", 10); scroll.add_child(vbox)
	var header: Label = Label.new()
	header.text = "🔌 УСТАНОВЛЕННЫЕ МОДЫ (%d)" % mod_resources.size()
	header.add_theme_font_size_override("font_size", 20)
	header.add_theme_color_override("font_color", Color(1, 0.82, 0.4))
	vbox.add_child(header)
	for mod_name: String in mod_resources.keys():
		var resources: Dictionary = mod_resources[mod_name]
		var count: int = 0
		for key: String in resources.keys():
			if resources[key] is Array: count += resources[key].size()
		var mod_lbl: Label = Label.new()
		mod_lbl.text = "📦 %s (%d ресурсов)" % [mod_name, count]
		mod_lbl.add_theme_font_size_override("font_size", 16)
		mod_lbl.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
		vbox.add_child(mod_lbl)
		var sep: HSeparator = HSeparator.new()
		vbox.add_child(sep)

# ============================================================
# ПОПАПЫ С ДЕТАЛЯМИ (СТАРЫЕ)
# ============================================================
func _show_mob_details(mob: Resource) -> void:
	if not is_instance_valid(mob): return
	var popup: PanelContainer = PanelContainer.new()
	popup.name = "MobDetailsPopup"
	popup.set_anchors_preset(Control.PRESET_CENTER)
	popup.custom_minimum_size = Vector2(600, 500)
	add_child(popup)
	var vbox: VBoxContainer = VBoxContainer.new(); vbox.add_theme_constant_override("separation", 10); popup.add_child(vbox)
	var mob_name: String = str(mob.get("mob_name")) if "mob_name" in mob else "???"
	var is_elite: bool = bool(mob.get("is_elite")) if "is_elite" in mob else false
	var is_boss: bool = bool(mob.get("is_boss")) if "is_boss" in mob else false
	var title: Label = Label.new()
	var status: String = ""
	if is_boss: status = " [БОСС]"
	elif is_elite: status = " [ВЕСТНИК]"
	title.text = "👹 %s%s" % [mob_name, status]
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	if is_elite or is_boss: title.add_theme_color_override("font_color", Color(0.8, 0.4, 1))
	vbox.add_child(title)
	var desc: RichTextLabel = RichTextLabel.new()
	desc.bbcode_enabled = true; desc.fit_content = true; desc.custom_minimum_size = Vector2(0, 200)
	if mob.has_method("get_bestiary_description"):
		desc.text = str(mob.call("get_bestiary_description"))
	else:
		var max_hp: int = int(mob.get("max_hp")) if "max_hp" in mob else 0
		var atk: int = int(mob.get("atk")) if "atk" in mob else 0
		var defense: int = int(mob.get("defense")) if "defense" in mob else 0
		var spd: int = int(mob.get("spd")) if "spd" in mob else 0
		var xp: int = int(mob.get("xp_reward")) if "xp_reward" in mob else 0
		var description: String = str(mob.get("description")) if "description" in mob else ""
		desc.text = "[b]%s[/b]\n%s\n\n" % [mob_name, description]
		desc.text += "[color=#ff6b6d]HP:[/color] %d  " % max_hp
		desc.text += "[color=#ff9f43]ATK:[/color] %d  " % atk
		desc.text += "[color=#54a0ff]DEF:[/color] %d  " % defense
		desc.text += "[color=#5f27cd]SPD:[/color] %d\n" % spd
		desc.text += "[color=#10ac84]XP:[/color] %d\n" % xp
	vbox.add_child(desc)
	if "loot_table" in mob and is_instance_valid(mob.get("loot_table")):
		var loot_table: Resource = mob.get("loot_table")
		if loot_table.has_method("get_statistics") and loot_table.has_method("get_display_text"):
			var stats: Dictionary = loot_table.call("get_statistics")
			var stats_lbl: Label = Label.new()
			stats_lbl.text = "Всего: %d | Гарантированных: %d | Редких: %d | Легендарных: %d" % [int(stats.get("total_entries", 0)), int(stats.get("guaranteed", 0)), int(stats.get("rare", 0)), int(stats.get("legendary", 0))]
			stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vbox.add_child(stats_lbl)
			var loot_scroll: ScrollContainer = ScrollContainer.new(); loot_scroll.custom_minimum_size = Vector2(0, 150); vbox.add_child(loot_scroll)
			var loot_list: VBoxContainer = VBoxContainer.new(); loot_scroll.add_child(loot_list)
			var loot_text: String = str(loot_table.call("get_display_text"))
			var loot_lbl: RichTextLabel = RichTextLabel.new(); loot_lbl.bbcode_enabled = true; loot_lbl.fit_content = true; loot_lbl.text = loot_text
			loot_list.add_child(loot_lbl)
	var close_btn: Button = Button.new(); close_btn.text = "✕ Закрыть"; close_btn.pressed.connect(func(): popup.queue_free()); vbox.add_child(close_btn)

func _show_biome_details(card: Resource) -> void:
	if not is_instance_valid(card): return
	var popup: PanelContainer = PanelContainer.new()
	popup.set_anchors_preset(Control.PRESET_CENTER); popup.custom_minimum_size = Vector2(550, 450); add_child(popup)
	var vbox: VBoxContainer = VBoxContainer.new(); popup.add_child(vbox)
	var card_name: String = str(card.get("card_name")) if "card_name" in card else "???"
	var title: Label = Label.new()
	title.text = "🗺️ %s" % card_name
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; title.add_theme_font_size_override("font_size", 24)
	vbox.add_child(title)
	var scroll: ScrollContainer = ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; vbox.add_child(scroll)
	var desc: RichTextLabel = RichTextLabel.new(); desc.bbcode_enabled = true; desc.fit_content = true
	if card.has_method("get_bestiary_description"):
		desc.text = str(card.call("get_bestiary_description"))
	else:
		var biome: String = str(card.get("biome")) if "biome" in card else ""
		var description: String = str(card.get("description")) if "description" in card else ""
		var weight: float = float(card.get("spawn_weight")) if "spawn_weight" in card else 1.0
		desc.text = "[b]%s[/b] (%s)\n%s\n\nВес спавна: %.1f" % [card_name, biome, description, weight]
	scroll.add_child(desc)
	var close_btn: Button = Button.new(); close_btn.text = "✕ Закрыть"; close_btn.pressed.connect(func(): popup.queue_free()); vbox.add_child(close_btn)

func _show_item_details(item: Resource) -> void:
	if not is_instance_valid(item): return
	var popup: PanelContainer = PanelContainer.new()
	popup.set_anchors_preset(Control.PRESET_CENTER); popup.custom_minimum_size = Vector2(500, 400); add_child(popup)
	var vbox: VBoxContainer = VBoxContainer.new(); popup.add_child(vbox)
	var item_name: String = str(item.get("item_name")) if "item_name" in item else "???"
	var category: int = int(item.get("category")) if "category" in item else 0
	var title: Label = Label.new()
	title.text = "⚔️ %s" % item_name
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; title.add_theme_font_size_override("font_size", 24)
	if category == 4: title.add_theme_color_override("font_color", Color(0.7, 0.3, 1))
	vbox.add_child(title)
	var desc: RichTextLabel = RichTextLabel.new(); desc.bbcode_enabled = true; desc.fit_content = true; desc.custom_minimum_size = Vector2(0, 200)
	var description: String = str(item.get("description")) if "description" in item else ""
	var trade_value: int = int(item.get("trade_value")) if "trade_value" in item else 0
	var stackable: bool = bool(item.get("stackable")) if "stackable" in item else false
	desc.text = "[b]%s[/b]\n%s\n\n" % [item_name, description]
	desc.text += "[color=#ffd166]Цена:[/color] %d\n" % trade_value
	desc.text += "[color=#54a0ff]Стакается:[/color] %s\n" % ("Да" if stackable else "Нет")
	vbox.add_child(desc)
	var close_btn: Button = Button.new(); close_btn.text = "✕ Закрыть"; close_btn.pressed.connect(func(): popup.queue_free()); vbox.add_child(close_btn)

func _show_fate_details(card: Resource) -> void:
	if not is_instance_valid(card): return
	var popup: PanelContainer = PanelContainer.new()
	popup.set_anchors_preset(Control.PRESET_CENTER); popup.custom_minimum_size = Vector2(500, 350); add_child(popup)
	var vbox: VBoxContainer = VBoxContainer.new(); popup.add_child(vbox)
	var card_name: String = str(card.get("card_name")) if "card_name" in card else "???"
	var title: Label = Label.new()
	title.text = "🎴 %s" % card_name
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; title.add_theme_font_size_override("font_size", 24)
	vbox.add_child(title)
	var desc: RichTextLabel = RichTextLabel.new(); desc.bbcode_enabled = true; desc.fit_content = true
	var description: String = str(card.get("description")) if "description" in card else ""
	var card_type: String = ""
	if card.has_method("get_type_name"): card_type = str(card.call("get_type_name"))
	desc.text = "[b]%s[/b] (%s)\n\n%s" % [card_name, card_type, description]
	vbox.add_child(desc)
	var close_btn: Button = Button.new(); close_btn.text = "✕ Закрыть"; close_btn.pressed.connect(func(): popup.queue_free()); vbox.add_child(close_btn)

func _show_character_details(characters: Resource) -> void:
	if not is_instance_valid(characters): return
	var popup: PanelContainer = PanelContainer.new()
	popup.set_anchors_preset(Control.PRESET_CENTER); popup.custom_minimum_size = Vector2(500, 400); add_child(popup)
	var vbox: VBoxContainer = VBoxContainer.new(); popup.add_child(vbox)
	var characters_name: String = str(characters.get("character_name")) if "character_name" in characters else "???"
	var title: Label = Label.new()
	title.text = "👤 %s" % characters_name
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; title.add_theme_font_size_override("font_size", 24)
	vbox.add_child(title)
	var desc: RichTextLabel = RichTextLabel.new(); desc.bbcode_enabled = true; desc.fit_content = true
	var characters_class: String = str(characters.get("class_name")) if "class_name" in characters else ""
	var background: String = str(characters.get("background")) if "background" in characters else ""
	var description: String = str(characters.get("description")) if "description" in characters else ""
	desc.text = "[b]%s[/b]\nКласс: %s\nПредыстория: %s\n\n%s" % [characters_name, characters_class, background, description]
	vbox.add_child(desc)
	var close_btn: Button = Button.new(); close_btn.text = "✕ Закрыть"; close_btn.pressed.connect(func(): popup.queue_free()); vbox.add_child(close_btn)

func _show_blueprint_details(bp: Resource) -> void:
	if not is_instance_valid(bp): return
	var popup: PanelContainer = PanelContainer.new()
	popup.set_anchors_preset(Control.PRESET_CENTER); popup.custom_minimum_size = Vector2(500, 350); add_child(popup)
	var vbox: VBoxContainer = VBoxContainer.new(); popup.add_child(vbox)
	var bp_name: String = str(bp.get("blueprint_name")) if "blueprint_name" in bp else "???"
	var title: Label = Label.new()
	title.text = "🔨 %s" % bp_name
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; title.add_theme_font_size_override("font_size", 24)
	vbox.add_child(title)
	var desc: RichTextLabel = RichTextLabel.new(); desc.bbcode_enabled = true; desc.fit_content = true
	var description: String = str(bp.get("description")) if "description" in bp else ""
	desc.text = "[b]%s[/b]\n\n%s" % [bp_name, description]
	vbox.add_child(desc)
	var close_btn: Button = Button.new(); close_btn.text = "✕ Закрыть"; close_btn.pressed.connect(func(): popup.queue_free()); vbox.add_child(close_btn)

# ============================================================
# ПОПАПЫ С ДЕТАЛЯМИ (НОВЫЕ v8.7)
# ============================================================
func _show_essence_details(essence: Resource) -> void:
	if not is_instance_valid(essence): return
	var popup: PanelContainer = PanelContainer.new()
	popup.set_anchors_preset(Control.PRESET_CENTER); popup.custom_minimum_size = Vector2(500, 400); add_child(popup)
	var vbox: VBoxContainer = VBoxContainer.new(); popup.add_child(vbox)
	var essence_name: String = str(essence.get("essence_name")) if "essence_name" in essence else "???"
	var description: String = str(essence.get("description")) if "description" in essence else ""
	var value: int = int(essence.get("value")) if "value" in essence else 0
	var title: Label = Label.new()
	title.text = "✨ %s" % essence_name
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; title.add_theme_font_size_override("font_size", 24)
	vbox.add_child(title)
	var desc: RichTextLabel = RichTextLabel.new(); desc.bbcode_enabled = true; desc.fit_content = true
	desc.text = "[b]Описание:[/b]\n%s\n\n[b]Ценность:[/b] %d" % [description, value]
	vbox.add_child(desc)
	var close_btn: Button = Button.new(); close_btn.text = "✕ Закрыть"; close_btn.pressed.connect(func(): popup.queue_free()); vbox.add_child(close_btn)

func _show_ration_details(ration: Resource) -> void:
	if not is_instance_valid(ration): return
	var popup: PanelContainer = PanelContainer.new()
	popup.set_anchors_preset(Control.PRESET_CENTER); popup.custom_minimum_size = Vector2(500, 400); add_child(popup)
	var vbox: VBoxContainer = VBoxContainer.new(); popup.add_child(vbox)
	var ration_name: String = str(ration.get("ration_name")) if "ration_name" in ration else "???"
	var description: String = str(ration.get("description")) if "description" in ration else ""
	var satiety: int = int(ration.get("satiety_restore")) if "satiety_restore" in ration else 0
	var title: Label = Label.new()
	title.text = "🍖 %s" % ration_name
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; title.add_theme_font_size_override("font_size", 24)
	vbox.add_child(title)
	var desc: RichTextLabel = RichTextLabel.new(); desc.bbcode_enabled = true; desc.fit_content = true
	desc.text = "[b]Описание:[/b]\n%s\n\n[b]Восстанавливает сытость:[/b] +%d" % [description, satiety]
	vbox.add_child(desc)
	var close_btn: Button = Button.new(); close_btn.text = "✕ Закрыть"; close_btn.pressed.connect(func(): popup.queue_free()); vbox.add_child(close_btn)

func _show_scroll_details(scroll_data: Resource) -> void:
	if not is_instance_valid(scroll_data): return
	var popup: PanelContainer = PanelContainer.new()
	popup.set_anchors_preset(Control.PRESET_CENTER); popup.custom_minimum_size = Vector2(500, 400); add_child(popup)
	var vbox: VBoxContainer = VBoxContainer.new(); popup.add_child(vbox)
	var scroll_name: String = str(scroll_data.get("scroll_name")) if "scroll_name" in scroll_data else "???"
	var description: String = str(scroll_data.get("description")) if "description" in scroll_data else ""
	var effect: String = str(scroll_data.get("effect_description")) if "effect_description" in scroll_data else ""
	var title: Label = Label.new()
	title.text = "📜 %s" % scroll_name
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; title.add_theme_font_size_override("font_size", 24)
	vbox.add_child(title)
	var desc: RichTextLabel = RichTextLabel.new(); desc.bbcode_enabled = true; desc.fit_content = true
	desc.text = "[b]Описание:[/b]\n%s\n\n[b]Эффект:[/b]\n%s" % [description, effect]
	vbox.add_child(desc)
	var close_btn: Button = Button.new(); close_btn.text = "✕ Закрыть"; close_btn.pressed.connect(func(): popup.queue_free()); vbox.add_child(close_btn)

# ============================================================
# АВТО-СКАНИРОВАНИЕ РЕСУРСОВ (v8.7)
# Сканирует папки и добавляет ресурсы в бестиарий
# ============================================================
func _auto_scan_resources() -> void:
	if not auto_scan_enabled:
		return
	
	var added_count: int = 0
	
	for folder_path: String in scan_folders:
		if not DirAccess.dir_exists_absolute(folder_path):
			continue
		
		var dir: DirAccess = DirAccess.open(folder_path)
		if not is_instance_valid(dir):
			continue
		
		dir.list_dir_begin()
		var file_name: String = dir.get_next()
		
		while file_name != "":
			if file_name.ends_with(".tres") or file_name.ends_with(".res"):
				var full_path: String = folder_path + file_name
				var resource: Resource = load(full_path)
				
				if is_instance_valid(resource):
					if _register_resource(resource):
						added_count += 1
			
			file_name = dir.get_next()
		
		dir.list_dir_end()
	
	if added_count > 0:
		print("📚 BestiaryDB: Авто-добавлено %d ресурсов из папок" % added_count)
		_log_status()  # Обновить лог

func _register_resource(resource: Resource) -> bool:
	# Проверяем поле show_in_bestiary
	var show_in_bestiary: bool = true
	if resource.has_method("get"):
		var value = resource.get("show_in_bestiary")
		if value != null:
			show_in_bestiary = value
	
	if not show_in_bestiary:
		return false
	
	# Определяем тип и добавляем в нужный массив
	var added: bool = false
	
	if resource is EssenceData:
		if not all_essences.has(resource):
			all_essences.append(resource)
			added = true
	elif resource is RationData:
		if not all_rations.has(resource):
			all_rations.append(resource)
			added = true
	elif resource is ScrollData:
		if not all_scrolls.has(resource):
			all_scrolls.append(resource)
			added = true
	elif resource is BuildingData:
		# BuildingData пока нет в BestiaryDB, но можно добавить позже
		pass
	elif resource is MobData:
		if not all_mobs.has(resource):
			all_mobs.append(resource)
			added = true
	elif resource is CardData:
		if not all_cards.has(resource):
			all_cards.append(resource)
			added = true
	elif resource is FateCardData:
		if not all_fate_cards.has(resource):
			all_fate_cards.append(resource)
			added = true
	elif resource is CharacterData:
		if not all_characters.has(resource):
			all_characters.append(resource)
			added = true
	elif resource is BlueprintData:
		if not all_blueprints.has(resource):
			all_blueprints.append(resource)
			added = true
	
	return added

# ============================================================
# ОБРАБОТКА ВВОДА
# ============================================================
func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(_bestiary_ui): return
	if event.is_action_pressed("ui_cancel"):
		close_bestiary()
		get_viewport().set_input_as_handled()
