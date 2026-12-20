class_name InventoryUI
extends Control

# ============================================================
# ИНТЕРФЕЙС ИНВЕНТАРЯ
# Плохая История Игроков v8.7
# Строит UI программно. Связан с InventorySystem.
# Стиль: Minecraft Dungeons (персонаж слева, сетка в центре,
# детали справа, быстрый доступ снизу).
# ============================================================

# ============================================================
# СИГНАЛЫ
# ============================================================
signal closed
signal item_selected(item: Resource)
signal item_dropped(item: Resource)

# ============================================================
# НАСТРОЙКИ В ИНСПЕКТОРЕ
# ============================================================
@export_group("🔗 Связи")
@export var inventory: InventorySystem = null

@export_group("📐 Размеры")
@export var panel_size: Vector2 = Vector2(1200, 700)
@export var character_view_size: Vector2 = Vector2(200, 250)
@export var slot_size: int = 70
@export var equipment_slot_size: int = 80
@export var preview_size: Vector2 = Vector2(240, 240)
@export var item_grid_columns: int = 6

@export_group("🎨 Цвета")
@export var bg_color: Color = Color(0.05, 0.05, 0.08, 0.85)
@export var panel_color: Color = Color(0.08, 0.08, 0.12, 0.97)
@export var accent_color: Color = Color(1, 0.82, 0.4)
@export var slot_bg_color: Color = Color(0.15, 0.15, 0.2, 0.9)
@export var slot_border_color: Color = Color(0.5, 0.5, 0.6, 0.8)

@export_group("🌈 Цвета редкости")
@export var color_common: Color = Color(0.7, 0.7, 0.7)
@export var color_uncommon: Color = Color(0.3, 0.9, 0.3)
@export var color_rare: Color = Color(0.3, 0.6, 1.0)
@export var color_epic: Color = Color(0.7, 0.3, 1.0)
@export var color_legendary: Color = Color(1.0, 0.85, 0.2)

@export_group("📁 Иконки (опционально)")
@export var default_item_icon: Texture2D = null
@export var character_texture: Texture2D = null

# ============================================================
# ВНУТРЕННИЕ ССЫЛКИ НА УЗЛЫ
# ============================================================
var _root_panel: PanelContainer
var _title_label: Label
var _close_button: Button

# Левая панель
var _character_sprite: TextureRect
var _weapon_slot: PanelContainer
var _armor_slot: PanelContainer
var _artifact_slots: Array[PanelContainer] = []
var _level_label: Label
var _power_label: Label
var _satiety_bar: ProgressBar
var _satiety_label: Label
var _emeralds_label: Label

# Центр
var _category_buttons: Array[Button] = []
var _item_grid: GridContainer
var _item_slots: Array[PanelContainer] = []

# Правая панель
var _item_preview: TextureRect
var _item_name_label: Label
var _item_rarity_label: Label
var _item_stats_label: RichTextLabel
var _item_desc_label: RichTextLabel
var _equip_button: Button
var _use_button: Button
var _drop_button: Button

# Быстрый доступ
var _quick_slots: Array[PanelContainer] = []

# Состояние
var _selected_item: Variant = null
var _current_category: String = "all"
var _slot_to_item: Dictionary = {}  # {PanelContainer: Resource}

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	_resolve_inventory()
	_build_ui()
	_connect_signals()
	refresh_inventory()
	set_visible(false)
	print("✅ InventoryUI построен")

func _resolve_inventory() -> void:
	"""Пытается найти InventorySystem, если не назначен вручную."""
	if inventory != null:
		return
	# Пробуем автозагрузку
	if has_node("/root/InventorySystem"):
		inventory = get_node("/root/InventorySystem")
		return
	# Пробуем родителя
	var parent: Node = get_parent()
	while parent != null:
		if parent is InventorySystem:
			inventory = parent
			return
		for child in parent.get_children():
			if child is InventorySystem:
				inventory = child
				return
		parent = parent.get_parent()
	push_warning("InventoryUI: InventorySystem не найден! Назначь в инспекторе.")

func _connect_signals() -> void:
	if inventory == null:
		return
	inventory.inventory_changed.connect(refresh_inventory)
	inventory.satiety_changed.connect(_on_satiety_changed)
	inventory.emeralds_changed.connect(_on_emeralds_changed)
	inventory.item_equipped.connect(_on_item_equipped)

func _unhandled_input(event: InputEvent) -> void:
	if not is_visible():
		return
	if event.is_action_pressed("ui_cancel"):
		close_inventory()
		get_viewport().set_input_as_handled()

# ============================================================
# ПОСТРОЕНИЕ UI
# ============================================================
func _build_ui() -> void:
	# Корень
	anchors_preset = Control.PRESET_FULL_RECT
	mouse_filter = Control.MOUSE_FILTER_STOP

	# Фон затемнения
	var bg: ColorRect = ColorRect.new()
	bg.name = "Background"
	bg.color = bg_color
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(bg)

	# Центральная панель
	_root_panel = PanelContainer.new()
	_root_panel.name = "MainPanel"
	_root_panel.custom_minimum_size = panel_size
	_root_panel.set_anchors_preset(Control.PRESET_CENTER)
	_root_panel.add_theme_stylebox_override("panel", _make_panel_style())
	add_child(_root_panel)

	var main_vbox: VBoxContainer = VBoxContainer.new()
	main_vbox.name = "MainVBox"
	main_vbox.add_theme_constant_override("separation", 12)
	_root_panel.add_child(main_vbox)

	_build_title_bar(main_vbox)

	var content_hbox: HBoxContainer = HBoxContainer.new()
	content_hbox.name = "ContentHBox"
	content_hbox.add_theme_constant_override("separation", 15)
	content_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_vbox.add_child(content_hbox)

	_build_left_panel(content_hbox)
	_build_center_panel(content_hbox)
	_build_right_panel(content_hbox)

	_build_quick_access(main_vbox)

func _build_title_bar(parent: VBoxContainer) -> void:
	var title_bar: HBoxContainer = HBoxContainer.new()
	title_bar.name = "TitleBar"
	title_bar.custom_minimum_size = Vector2(0, 50)
	title_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(title_bar)

	_title_label = Label.new()
	_title_label.name = "TitleLabel"
	_title_label.text = "📦 ИНВЕНТАРЬ"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 28)
	_title_label.add_theme_color_override("font_color", accent_color)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_bar.add_child(_title_label)

	_close_button = Button.new()
	_close_button.name = "CloseButton"
	_close_button.text = "✕ Закрыть (I)"
	_close_button.custom_minimum_size = Vector2(150, 40)
	_close_button.pressed.connect(close_inventory)
	title_bar.add_child(_close_button)

func _build_left_panel(parent: HBoxContainer) -> void:
	var left: VBoxContainer = VBoxContainer.new()
	left.name = "LeftPanel"
	left.custom_minimum_size = Vector2(220, 0)
	left.add_theme_constant_override("separation", 10)
	parent.add_child(left)

	# Спрайт персонажа
	_character_sprite = TextureRect.new()
	_character_sprite.name = "CharacterSprite"
	_character_sprite.custom_minimum_size = character_view_size
	_character_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_character_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_character_sprite.texture = character_texture
	if _character_sprite.texture == null:
		_character_sprite.modulate = Color(0.6, 0.6, 0.7)
	left.add_child(_character_sprite)

	# Сетка экипировки
	var eq_grid: GridContainer = GridContainer.new()
	eq_grid.name = "EquipmentGrid"
	eq_grid.columns = 2
	eq_grid.add_theme_constant_override("h_separation", 10)
	eq_grid.add_theme_constant_override("v_separation", 10)
	left.add_child(eq_grid)

	_weapon_slot = _create_equipment_slot("⚔️", "Оружие")
	_armor_slot = _create_equipment_slot("🛡️", "Броня")
	eq_grid.add_child(_weapon_slot)
	eq_grid.add_child(_armor_slot)

	for i in range(3):
		var slot: PanelContainer = _create_equipment_slot("💎", "Артефакт")
		_artifact_slots.append(slot)
		eq_grid.add_child(slot)

	# Статы
	var stats: VBoxContainer = VBoxContainer.new()
	stats.name = "StatsPanel"
	stats.add_theme_constant_override("separation", 6)
	left.add_child(stats)

	_level_label = _make_stat_label("УРОВЕНЬ: 1")
	_power_label = _make_stat_label("МОЩНОСТЬ: 0")
	stats.add_child(_level_label)
	stats.add_child(_power_label)

	_satiety_bar = ProgressBar.new()
	_satiety_bar.name = "SatietyBar"
	_satiety_bar.custom_minimum_size = Vector2(0, 25)
	_satiety_bar.show_percentage = false
	_satiety_bar.max_value = 1.0
	_satiety_bar.value = 1.0
	_satiety_bar.add_theme_stylebox_override("fill", _make_fill_style(Color(0.4, 0.9, 0.4)))
	_satiety_bar.add_theme_stylebox_override("background", _make_fill_style(Color(0.2, 0.2, 0.2)))
	stats.add_child(_satiety_bar)

	_satiety_label = _make_stat_label("🍖 10 / 10")
	stats.add_child(_satiety_label)

	_emeralds_label = _make_stat_label("💎 0")
	_emeralds_label.add_theme_color_override("font_color", Color(0.3, 0.9, 0.5))
	stats.add_child(_emeralds_label)

func _build_center_panel(parent: HBoxContainer) -> void:
	var center: VBoxContainer = VBoxContainer.new()
	center.name = "CenterPanel"
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 10)
	parent.add_child(center)

	# Вкладки категорий
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.name = "CategoryTabs"
	tabs.add_theme_constant_override("separation", 5)
	center.add_child(tabs)

	var categories: Array = [
		["all", "Все"],
		["resources", "Ресурсы"],
		["artifacts", "Артефакты"],
		["scrolls", "Свитки"],
		["potions", "Зелья"],
		["rations", "Пайки"],
		["essences", "Эссенции"]
	]

	var group: ButtonGroup = ButtonGroup.new()
	for cat in categories:
		var btn: Button = Button.new()
		btn.name = "Tab_" + cat[0]
		btn.text = cat[1]
		btn.toggle_mode = true
		btn.button_group = group
		btn.custom_minimum_size = Vector2(90, 35)
		btn.pressed.connect(_on_category_changed.bind(cat[0]))
		tabs.add_child(btn)
		_category_buttons.append(btn)
		if cat[0] == "all":
			btn.button_pressed = true

	# Сетка предметов
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.name = "ItemGridScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	center.add_child(scroll)

	_item_grid = GridContainer.new()
	_item_grid.name = "ItemGrid"
	_item_grid.columns = item_grid_columns
	_item_grid.add_theme_constant_override("h_separation", 8)
	_item_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_item_grid)

func _build_right_panel(parent: HBoxContainer) -> void:
	var right: VBoxContainer = VBoxContainer.new()
	right.name = "RightPanel"
	right.custom_minimum_size = Vector2(280, 0)
	right.add_theme_constant_override("separation", 10)
	parent.add_child(right)

	_item_preview = TextureRect.new()
	_item_preview.name = "ItemPreview"
	_item_preview.custom_minimum_size = preview_size
	_item_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_item_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_item_preview.add_theme_stylebox_override("panel", _make_slot_style(accent_color))
	right.add_child(_item_preview)

	_item_name_label = Label.new()
	_item_name_label.name = "ItemNameLabel"
	_item_name_label.text = "—"
	_item_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_item_name_label.add_theme_font_size_override("font_size", 22)
	_item_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_item_name_label)

	_item_rarity_label = Label.new()
	_item_rarity_label.name = "ItemRarityLabel"
	_item_rarity_label.text = ""
	_item_rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_item_rarity_label.add_theme_font_size_override("font_size", 16)
	right.add_child(_item_rarity_label)

	_item_stats_label = RichTextLabel.new()
	_item_stats_label.name = "ItemStatsLabel"
	_item_stats_label.bbcode_enabled = true
	_item_stats_label.fit_content = true
	_item_stats_label.scroll_active = false
	_item_stats_label.custom_minimum_size = Vector2(0, 120)
	right.add_child(_item_stats_label)

	_item_desc_label = RichTextLabel.new()
	_item_desc_label.name = "ItemDescriptionLabel"
	_item_desc_label.bbcode_enabled = true
	_item_desc_label.fit_content = true
	_item_desc_label.scroll_active = false
	_item_desc_label.custom_minimum_size = Vector2(0, 80)
	_item_desc_label.add_theme_color_override("default_color", Color(0.7, 0.7, 0.7))
	right.add_child(_item_desc_label)

	var actions: HBoxContainer = HBoxContainer.new()
	actions.name = "ActionButtons"
	actions.add_theme_constant_override("separation", 8)
	right.add_child(actions)

	_equip_button = _make_action_button("Экипировать", Color(0.3, 0.8, 0.4))
	_use_button = _make_action_button("Использовать", Color(0.3, 0.6, 1.0))
	_drop_button = _make_action_button("Выбросить", Color(0.9, 0.3, 0.3))
	actions.add_child(_equip_button)
	actions.add_child(_use_button)
	actions.add_child(_drop_button)

	_equip_button.pressed.connect(_on_equip_clicked)
	_use_button.pressed.connect(_on_use_clicked)
	_drop_button.pressed.connect(_on_drop_clicked)

func _build_quick_access(parent: VBoxContainer) -> void:
	var bar: HBoxContainer = HBoxContainer.new()
	bar.name = "QuickAccessBar"
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 15)
	parent.add_child(bar)

	for i in range(3):
		var slot: PanelContainer = _create_equipment_slot("📜", "Слот %d" % (i + 1))
		_quick_slots.append(slot)
		bar.add_child(slot)

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ ФАБРИКИ УЗЛОВ
# ============================================================
func _create_equipment_slot(icon_text: String, tooltip: String) -> PanelContainer:
	var slot: PanelContainer = PanelContainer.new()
	slot.custom_minimum_size = Vector2(equipment_slot_size, equipment_slot_size)
	slot.tooltip_text = tooltip
	slot.mouse_filter = Control.MOUSE_FILTER_STOP
	slot.add_theme_stylebox_override("panel", _make_slot_style(slot_border_color))

	var icon: Label = Label.new()
	icon.name = "Icon"
	icon.text = icon_text
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	icon.add_theme_font_size_override("font_size", 28)
	slot.add_child(icon)
	return slot

func _make_stat_label(text: String) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", 18)
	lbl.add_theme_color_override("font_color", accent_color)
	return lbl

func _make_action_button(text: String, color: Color) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 38)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.add_theme_color_override("font_color", color)
	return btn

func _make_panel_style() -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = panel_color
	sb.set_border_width_all(2)
	sb.border_color = Color(0.3, 0.3, 0.4, 1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 15
	sb.content_margin_right = 15
	sb.content_margin_top = 15
	sb.content_margin_bottom = 15
	return sb

func _make_slot_style(border: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = slot_bg_color
	sb.set_border_width_all(2)
	sb.border_color = border
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb

func _make_fill_style(color: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(3)
	return sb

func _get_rarity_color(rarity: int) -> Color:
	match rarity:
		0: return color_common
		1: return color_uncommon
		2: return color_rare
		3: return color_epic
		4: return color_legendary
		_: return Color.WHITE

func _get_rarity_name(rarity: int) -> String:
	match rarity:
		0: return "Обычный"
		1: return "Необычный"
		2: return "Редкий"
		3: return "Эпический"
		4: return "Легендарный"
		_: return "???"

# ============================================================
# ОБНОВЛЕНИЕ ОТОБРАЖЕНИЯ
# ============================================================
func refresh_inventory() -> void:
	if inventory == null:
		return
	_refresh_equipment()
	_refresh_stats()
	_refresh_item_grid()

func _refresh_equipment() -> void:
	_set_slot_item(_weapon_slot, inventory.get_equipped_weapon())
	_set_slot_item(_armor_slot, inventory.get_equipped_armor())
	var artifacts: Array = inventory.get_artifacts()
	for i in range(_artifact_slots.size()):
		if i < artifacts.size():
			_set_slot_item(_artifact_slots[i], artifacts[i])
		else:
			_set_slot_item(_artifact_slots[i], null)

func _set_slot_item(slot: PanelContainer, item: Variant) -> void:
	var icon: Label = slot.get_node("Icon")
	if item == null:
		icon.text = _get_slot_placeholder(slot)
		slot.add_theme_stylebox_override("panel", _make_slot_style(slot_border_color))
		return

	var item_name: String = _get_item_name(item)
	icon.text = _get_item_emoji(item)
	var rarity: int = _get_item_rarity(item)
	slot.add_theme_stylebox_override("panel", _make_slot_style(_get_rarity_color(rarity)))
	slot.tooltip_text = item_name

func _get_slot_placeholder(slot: PanelContainer) -> String:
	if slot == _weapon_slot:
		return "⚔️"
	if slot == _armor_slot:
		return "🛡️"
	return "💎"

func _refresh_stats() -> void:
	_level_label.text = "УРОВЕНЬ: %d" % _get_level()
	_power_label.text = "МОЩНОСТЬ: %d" % inventory.get_power()
	var cur: int = inventory.get_satiety()
	var mx: int = inventory.get_max_satiety()
	_satiety_label.text = "🍖 %d / %d" % [cur, mx]
	_satiety_bar.value = float(cur) / float(mx) if mx > 0 else 0.0
	_emeralds_label.text = "💎 %d" % inventory.get_emeralds()

func _get_level() -> int:
	# Уровень берётся из персонажа, если есть; иначе 1
	var pawn: Node = get_parent()
	while pawn != null:
		if pawn.has_method("get_level"):
			return int(pawn.call("get_level"))
		pawn = pawn.get_parent()
	return 1

func _refresh_item_grid() -> void:
	# Очищаем сетку
	for child in _item_grid.get_children():
		child.queue_free()
	_item_slots.clear()
	_slot_to_item.clear()

	var items: Array = _collect_items_by_category()
	for item in items:
		var slot: PanelContainer = _create_item_slot(item)
		_item_grid.add_child(slot)
		_item_slots.append(slot)
		_slot_to_item[slot] = item

func _collect_items_by_category() -> Array:
	var result: Array = []
	match _current_category:
		"all":
			result.append_array(inventory.get_potions())
			result.append_array(inventory.get_scrolls())
			result.append_array(inventory.get_artifacts())
			result.append_array(inventory.get_rations())
			result.append_array(_resources_as_items())
			result.append_array(_essences_as_items())
		"resources":
			result.append_array(_resources_as_items())
		"artifacts":
			result.append_array(inventory.get_artifacts())
		"scrolls":
			result.append_array(inventory.get_scrolls())
		"potions":
			result.append_array(inventory.get_potions())
		"rations":
			result.append_array(inventory.get_rations())
		"essences":
			result.append_array(_essences_as_items())
	return result

func _resources_as_items() -> Array:
	var result: Array = []
	if inventory == null:
		return result
	var inv_data: Dictionary = inventory.get_inventory_data()
	var res_dict: Variant = inv_data["resources"]
	if not (res_dict is Dictionary):
		return result
	var real_dict: Dictionary = res_dict
	for res_name in real_dict.keys():
		var item: Resource = _find_item_data_by_name(res_name)
		if item != null:
			result.append(item)
		else:
			var count_val: Variant = real_dict[res_name]
			var count_int: int = int(count_val) if count_val != null else 0
			var stub: Dictionary = {"name": res_name, "count": count_int}
			result.append(stub)
	return result

func _essences_as_items() -> Array:
	var result: Array = []
	if inventory == null:
		return result
	var ess_dict: Variant = inventory.get_all_essences()
	if not (ess_dict is Dictionary):
		return result
	var real_dict: Dictionary = ess_dict
	for ess_type in real_dict.keys():
		var ess: Resource = _find_essence_by_type(ess_type)
		if ess != null:
			result.append(ess)
	return result

func _find_item_data_by_name(item_name: String) -> Resource:
	if has_node("/root/BestiaryDB"):
		var db = get_node("/root/BestiaryDB")
		if db.has_method("get_item_by_name"):
			return db.call("get_item_by_name", item_name)
	return null

func _find_essence_by_type(ess_type: int) -> Resource:
	if has_node("/root/BestiaryDB"):
		var db = get_node("/root/BestiaryDB")
		for ess in db.all_essences:
			if int(ess.get("essence_type")) == ess_type:
				return ess
	return null

func _create_item_slot(item: Variant) -> PanelContainer:
	var slot: PanelContainer = PanelContainer.new()
	slot.custom_minimum_size = Vector2(slot_size, slot_size)
	slot.mouse_filter = Control.MOUSE_FILTER_STOP
	slot.add_theme_stylebox_override("panel", _make_slot_style(slot_border_color))

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 0)
	slot.add_child(vbox)

	var icon: Label = Label.new()
	icon.name = "Icon"
	icon.text = _get_item_emoji(item)
	icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	icon.add_theme_font_size_override("font_size", 24)
	vbox.add_child(icon)

	var count_lbl: Label = Label.new()
	count_lbl.name = "Count"
	count_lbl.text = _get_item_count_text(item)
	count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count_lbl.add_theme_font_size_override("font_size", 12)
	count_lbl.add_theme_color_override("font_color", Color(1, 1, 0.7))
	vbox.add_child(count_lbl)

	slot.gui_input.connect(_on_item_slot_input.bind(slot, item))
	return slot

func _get_item_count_text(item: Variant) -> String:
	if item is Dictionary:
		var count_val: Variant = item.get("count")
		if count_val != null:
			return str(int(count_val))
		return "1"
	if item is EssenceData:
		var et_val: Variant = item.get("essence_type")
		if et_val != null:
			return str(inventory.get_essence_count(int(et_val)))
		return "0"
	if item is ItemData:
		var cat_val: Variant = item.get("category")
		if cat_val != null and int(cat_val) == 0:
			return str(inventory.get_resource_count(item.item_name))
	return ""

# ============================================================
# ПОМОЩНИКИ ПО ПРЕДМЕТАМ
# ============================================================
func _get_item_name(item: Variant) -> String:
	if item is ItemData:
		return item.item_name
	if item is ScrollData:
		return item.scroll_name
	if item is RationData:
		return item.ration_name
	if item is EssenceData:
		return item.essence_name
	if item is Dictionary:
		var n: Variant = item.get("name")
		if n != null:
			return str(n)
		return "???"
	return "???"

func _get_item_emoji(item: Variant) -> String:
	if item is ItemData:
		var cat: Variant = item.get("category")
		if cat != null:
			match int(cat):
				0: return "🪵"
				1: return "⚔️"
				2: return "🛡️"
				3: return "🍖"
				4: return "💎"
				5: return "🧪"
				_: return "📦"
	if item is ScrollData:
		return "📜"
	if item is RationData:
		return "🍔"
	if item is EssenceData:
		return "✨"
	if item is Dictionary:
		return "🪵"
	return "❓"

func _get_item_rarity(item: Variant) -> int:
	if item is ItemData:
		var cat: Variant = item.get("category")
		if cat != null and int(cat) == 4:
			var tv: Variant = item.get("trade_value")
			if tv != null:
				var tv_int: int = int(tv)
				if tv_int >= 500: return 4
				if tv_int >= 300: return 3
				if tv_int >= 150: return 2
				if tv_int >= 50: return 1
			return 0
		return 0
	if item is ScrollData:
		var r: Variant = item.get("rarity")
		if r != null:
			return int(r)
	if item is EssenceData:
		var et: Variant = item.get("essence_type")
		if et != null:
			return min(int(et) + 1, 4)
	if item is RationData:
		var q: Variant = item.get("quality")
		if q != null:
			return min(int(q) + 1, 4)
	return 0

func _get_item_description(item: Variant) -> String:
	if item is ItemData:
		var d: Variant = item.get("description")
		if d != null:
			return str(d)
	if item is ScrollData:
		var d: Variant = item.get("description")
		if d != null:
			return str(d)
	if item is RationData:
		var d: Variant = item.get("description")
		if d != null:
			return str(d)
	if item is EssenceData:
		var d: Variant = item.get("description")
		if d != null:
			return str(d)
	return ""

func _get_item_stats_bbcode(item: Variant) -> String:
	var lines: Array[String] = []
	
	if item is ItemData:
		var cat: Variant = item.get("category")
		var tv: Variant = item.get("trade_value")
		if cat != null:
			lines.append("[b]Категория:[/b] %s" % _category_name(int(cat)))
		if tv != null:
			lines.append("[b]Цена:[/b] %d 💎" % int(tv))
		if cat != null and int(cat) == 1:
			var atk_bonus: Variant = item.get("atk_bonus")
			if atk_bonus != null:
				lines.append("[color=#ff6b6d]⚔️ ATK +%d[/color]" % int(atk_bonus))
		if cat != null and int(cat) == 2:
			var def_bonus: Variant = item.get("defense_bonus")
			if def_bonus != null:
				lines.append("[color=#54a0ff]🛡️ DEF +%d[/color]" % int(def_bonus))
		if "status_protection" in item:
			var p: Variant = item.get("status_protection")
			if p is Array and not (p as Array).is_empty():
				lines.append("[color=#6bff6b]🛡️ Защита от статусов[/color]")
	
	elif item is ScrollData:
		var st: Variant = item.get("scroll_type")
		var ev: Variant = item.get("effect_value")
		var ecn: Variant = item.get("essence_cost_normal")
		if st != null:
			lines.append("[b]Тип:[/b] %s" % _scroll_type_name(int(st)))
		if ev != null:
			lines.append("[b]Эффект:[/b] %d" % int(ev))
		if ecn != null:
			lines.append("[b]Стоимость:[/b] %d ✨" % int(ecn))
	
	elif item is RationData:
		var sr: Variant = item.get("satiety_restore")
		var buff: Variant = item.get("temporary_buff")
		if sr != null:
			lines.append("[b]Сытость:[/b] +%d" % int(sr))
		if buff != null and str(buff) != "":
			lines.append("[color=#6bff6b]Бафф: %s[/color]" % str(buff))
	
	elif item is EssenceData:
		var val: Variant = item.get("value")
		var et: Variant = item.get("essence_type")
		if val != null:
			lines.append("[b]Ценность:[/b] %d" % int(val))
		if et != null:
			lines.append("[b]Тип:[/b] %s" % _essence_type_name(int(et)))
	
	elif item is Dictionary:
		var count: Variant = item.get("count")
		if count != null:
			lines.append("[b]Количество:[/b] %d" % int(count))
	
	if lines.is_empty():
		return "—"
	
	var result: String = ""
	for i in range(lines.size()):
		if i > 0:
			result += "\n"
		result += lines[i]
	return result

func _category_name(cat: int) -> String:
	match cat:
		0: return "Ресурс"
		1: return "Оружие"
		2: return "Броня"
		3: return "Еда"
		4: return "Артефакт"
		5: return "Зелье"
		_: return "Предмет"

func _scroll_type_name(t: int) -> String:
	match t:
		0: return "⚔️ Боевой"
		1: return "🌍 Мировой"
		2: return "⏳ Временной"
		_: return "???"

func _essence_type_name(t: int) -> String:
	var names: Array = ["Плохая", "Нормальная", "Хорошая", "Редкая", "Мифическая", "Легендарная", "Огненная"]
	return names[t] if t < names.size() else "???"

# ============================================================
# ВЗАИМОДЕЙСТВИЕ
# ============================================================
func _on_item_slot_input(event: InputEvent, slot: PanelContainer, item: Variant) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_select_item(slot, item)

func _select_item(slot: PanelContainer, item: Variant) -> void:
	_selected_item = item
	for s in _item_slots:
		var border: Color = _get_rarity_color(_get_item_rarity(_slot_to_item.get(s))) if _slot_to_item.has(s) else slot_border_color
		s.add_theme_stylebox_override("panel", _make_slot_style(border))
	slot.add_theme_stylebox_override("panel", _make_slot_style(accent_color))
	_show_item_details(item)
	item_selected.emit(item)

func _show_item_details(item: Variant) -> void:
	_item_name_label.text = _get_item_name(item)
	var rarity: int = _get_item_rarity(item)
	_item_rarity_label.text = _get_rarity_name(rarity)
	_item_rarity_label.add_theme_color_override("font_color", _get_rarity_color(rarity))
	_item_stats_label.text = _get_item_stats_bbcode(item)
	_item_desc_label.text = _get_item_description(item)
	_item_preview.texture = _get_item_icon(item)
	_equip_button.visible = _can_equip(item)
	_use_button.visible = _can_use(item)
	_drop_button.visible = true

func _get_item_icon(item: Variant) -> Texture2D:
	if item is ItemData:
		if "icon" in item:
			var ic: Variant = item.get("icon")
			if ic is Texture2D:
				return ic
	if item is ScrollData:
		if "icon" in item:
			var ic: Variant = item.get("icon")
			if ic is Texture2D:
				return ic
	if item is RationData:
		if "icon" in item:
			var ic: Variant = item.get("icon")
			if ic is Texture2D:
				return ic
	if item is EssenceData:
		if "icon" in item:
			var ic: Variant = item.get("icon")
			if ic is Texture2D:
				return ic
	return default_item_icon

func _can_equip(item: Variant) -> bool:
	if item is ItemData:
		var cat: Variant = item.get("category")
		if cat != null:
			var cat_int: int = int(cat)
			return cat_int == 1 or cat_int == 2 or cat_int == 4
	return false

func _can_use(item: Variant) -> bool:
	if item is ItemData:
		var cat: Variant = item.get("category")
		if cat != null:
			return int(cat) == 5
	if item is ScrollData:
		return true
	if item is RationData:
		return true
	return false

# ============================================================
# ДЕЙСТВИЯ
# ============================================================
func _on_equip_clicked() -> void:
	if _selected_item == null or inventory == null:
		return
	if _selected_item is ItemData:
		var cat: int = int(_selected_item.get("category"))
		if cat == 1:
			inventory.add_item(_selected_item, 1)
		elif cat == 2:
			inventory.add_item(_selected_item, 1)
		elif cat == 4:
			inventory.add_item(_selected_item, 1)
		_selected_item = null
		refresh_inventory()

func _on_use_clicked() -> void:
	if _selected_item == null or inventory == null:
		return
	if _selected_item is RationData:
		inventory.eat_ration(_selected_item)
	elif _selected_item is ScrollData:
		inventory.use_scroll(_selected_item, self)
	elif _selected_item is ItemData and int(_selected_item.get("category")) == 5:
		inventory.use_potion(_selected_item, self)
	_selected_item = null
	refresh_inventory()

func _on_drop_clicked() -> void:
	if _selected_item == null or inventory == null:
		return
	inventory.remove_item(_selected_item, 1)
	item_dropped.emit(_selected_item)
	_selected_item = null
	refresh_inventory()

# ============================================================
# КАТЕГОРИИ И СИГНАЛЫ ИНВЕНТАРЯ
# ============================================================
func _on_category_changed(category: String) -> void:
	_current_category = category
	_refresh_item_grid()

func _on_satiety_changed(current: int, max_val: int) -> void:
	if _satiety_label:
		_satiety_label.text = "🍖 %d / %d" % [current, max_val]
	if _satiety_bar and max_val > 0:
		_satiety_bar.value = float(current) / float(max_val)

func _on_emeralds_changed(amount: int) -> void:
	if _emeralds_label:
		_emeralds_label.text = "💎 %d" % amount

func _on_item_equipped(_item: Resource, _slot: String) -> void:
	_refresh_equipment()
	_refresh_stats()

# ============================================================
# ОТКРЫТИЕ / ЗАКРЫТИЕ
# ============================================================
func open_inventory() -> void:
	refresh_inventory()
	show()

func close_inventory() -> void:
	hide()
	closed.emit()

func is_open() -> bool:
	return is_visible()
