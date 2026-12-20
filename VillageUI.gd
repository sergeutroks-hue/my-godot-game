class_name VillageUI
extends Control

# ============================================================
# ИНТЕРФЕЙС ДЕРЕВНИ
# Плохая История Игроков v8.7
# Отображает информацию о деревне, районы, позволяет строить.
# Стиль: Civilization 6 (панель районов) + Minecraft (карта).
# ============================================================

# ============================================================
# СИГНАЛЫ
# ============================================================
signal closed
signal district_build_requested(village: Dictionary, district_type: String, tile: Vector2i)
signal village_upgrade_requested(village: Dictionary, new_level: int)
signal village_claim_requested(village: Dictionary)
signal village_destroy_requested(village: Dictionary)
signal defend_village_requested(village: Dictionary)

# ============================================================
# НАСТРОЙКИ В ИНСПЕКТОРЕ
# ============================================================
@export_group("🔗 Связи")
@export var village_system: VillageSystem = null
@export var inventory: InventorySystem = null

@export_group("📐 Размеры")
@export var panel_size: Vector2 = Vector2(1100, 650)
@export var tile_size: int = 64
@export var village_map_size: Vector2i = Vector2i(7, 7)

@export_group("🎨 Цвета")
@export var bg_color: Color = Color(0.05, 0.05, 0.08, 0.85)
@export var panel_color: Color = Color(0.08, 0.08, 0.12, 0.97)
@export var accent_color: Color = Color(1, 0.82, 0.4)
@export var tile_empty: Color = Color(0.2, 0.25, 0.2, 0.9)
@export var tile_center: Color = Color(0.4, 0.3, 0.2, 0.9)
@export var tile_district: Color = Color(0.3, 0.5, 0.7, 0.9)
@export var tile_hover: Color = Color(0.5, 0.7, 0.5, 0.9)
@export var tile_selected: Color = Color(1, 0.82, 0.4, 0.9)

@export_group("🏗️ Иконки районов")
@export var icon_trader_hut: String = "🏪"
@export var icon_player_home: String = "🏠"
@export var icon_farm: String = "🌾"
@export var icon_workshop: String = "📐"
@export var icon_barracks: String = "⚔️"
@export var icon_library: String = "📚"
@export var icon_market: String = "🏛️"
@export var icon_wall: String = "🧱"
@export var icon_nether: String = "🔥"

# ============================================================
# ВНУТРЕННИЕ ССЫЛКИ
# ============================================================
var _title_label: Label
var _close_button: Button

# Левая панель: информация
var _village_name_label: Label
var _village_level_label: Label
var _village_owner_label: Label
var _influence_label: Label
var _quests_label: Label
var _defense_label: Label
var _income_label: Label
var _trader_label: Label
var _districts_count_label: Label

# Центр: карта деревни
var _village_map: GridContainer
var _map_tiles: Array[PanelContainer] = []
var _selected_tile: Vector2i = Vector2i(-1, -1)

# Правая панель: районы
var _district_list: VBoxContainer
var _district_buttons: Array[Button] = []

# Низ: действия + лог
var _action_buttons: HBoxContainer
var _village_log: RichTextLabel

# Состояние
var _current_village: Dictionary = {}
var _selected_district_type: String = ""
var _build_mode: bool = false

# Словарь иконок
var _district_icons: Dictionary = {}

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	_resolve_systems()
	_init_district_icons()
	_build_ui()
	_connect_signals()
	set_visible(false)
	print("✅ VillageUI построен")

func _resolve_systems() -> void:
	if village_system != null and inventory != null:
		return
	# Автопоиск
	var root = get_tree().root
	for child in root.get_children():
		if child is VillageSystem and village_system == null:
			village_system = child
		if child is InventorySystem and inventory == null:
			inventory = child

func _init_district_icons() -> void:
	_district_icons = {
		"trader_hut": icon_trader_hut,
		"player_home": icon_player_home,
		"farm": icon_farm,
		"blueprint_workshop": icon_workshop,
		"barracks": icon_barracks,
		"library": icon_library,
		"market": icon_market,
		"wall": icon_wall,
		"nether_integrator": icon_nether
	}

func _connect_signals() -> void:
	if village_system != null:
		village_system.village_created.connect(_on_village_created)
		village_system.district_built.connect(_on_district_built)
		village_system.village_upgraded.connect(_on_village_upgraded)
		village_system.bandit_attack_started.connect(_on_bandit_attack)

# ============================================================
# ПОСТРОЕНИЕ UI
# ============================================================
func _build_ui() -> void:
	anchors_preset = Control.PRESET_FULL_RECT
	mouse_filter = Control.MOUSE_FILTER_STOP

	# Фон
	var bg: ColorRect = ColorRect.new()
	bg.color = bg_color
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Главная панель
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = panel_size
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.add_theme_stylebox_override("panel", _make_panel_style())
	add_child(panel)

	var main_vbox: VBoxContainer = VBoxContainer.new()
	main_vbox.add_theme_constant_override("separation", 12)
	panel.add_child(main_vbox)

	# Заголовок
	_build_title_bar(main_vbox)

	# Контент
	var content: HBoxContainer = HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 15)
	main_vbox.add_child(content)

	_build_left_panel(content)
	_build_center_panel(content)
	_build_right_panel(content)

	# Низ
	_build_bottom_panel(main_vbox)

# ============================================================
# ЗАГОЛОВОК
# ============================================================
func _build_title_bar(parent: VBoxContainer) -> void:
	var bar: HBoxContainer = HBoxContainer.new()
	bar.custom_minimum_size = Vector2(0, 50)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	parent.add_child(bar)

	_title_label = Label.new()
	_title_label.text = "🏘️ ДЕРЕВНЯ"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 28)
	_title_label.add_theme_color_override("font_color", accent_color)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(_title_label)

	_close_button = Button.new()
	_close_button.text = "✕ Закрыть"
	_close_button.custom_minimum_size = Vector2(150, 40)
	_close_button.pressed.connect(close_village_ui)
	bar.add_child(_close_button)

# ============================================================
# ЛЕВАЯ ПАНЕЛЬ: ИНФОРМАЦИЯ
# ============================================================
func _build_left_panel(parent: HBoxContainer) -> void:
	var left: VBoxContainer = VBoxContainer.new()
	left.custom_minimum_size = Vector2(280, 0)
	left.add_theme_constant_override("separation", 10)
	parent.add_child(left)

	var header: Label = _make_label("📋 ИНФОРМАЦИЯ", 20)
	left.add_child(header)

	_village_name_label = _make_info_row("Название:", "—")
	_village_level_label = _make_info_row("Уровень:", "—")
	_village_owner_label = _make_info_row("Владелец:", "—")
	_influence_label = _make_info_row("Влияние:", "0")
	_quests_label = _make_info_row("Квесты:", "0 / 3")
	_defense_label = _make_info_row("Защита:", "+0")
	_income_label = _make_info_row("Доход:", "0 💎/ход")
	_trader_label = _make_info_row("Торговец:", "—")
	_districts_count_label = _make_info_row("Районы:", "0 / 3")

	left.add_child(_village_name_label)
	left.add_child(_village_level_label)
	left.add_child(_village_owner_label)
	left.add_child(_influence_label)
	left.add_child(_quests_label)
	left.add_child(_defense_label)
	left.add_child(_income_label)
	left.add_child(_trader_label)
	left.add_child(_districts_count_label)

	# Список районов
	var sep: HSeparator = HSeparator.new()
	left.add_child(sep)

	var dist_header: Label = _make_label("🏗️ ПОСТРОЕННЫЕ РАЙОНЫ", 18)
	left.add_child(dist_header)

	var districts_scroll: ScrollContainer = ScrollContainer.new()
	districts_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	districts_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(districts_scroll)

	_district_list = VBoxContainer.new()
	_district_list.add_theme_constant_override("separation", 4)
	districts_scroll.add_child(_district_list)

# ============================================================
# ЦЕНТР: КАРТА ДЕРЕВНИ
# ============================================================
func _build_center_panel(parent: HBoxContainer) -> void:
	var center: VBoxContainer = VBoxContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 8)
	parent.add_child(center)

	var header: Label = _make_label("🗺️ КАРТА ДЕРЕВНИ", 20)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(header)

	var hint: Label = Label.new()
	hint.text = "Выберите тайл для строительства"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	center.add_child(hint)

	var map_container: PanelContainer = PanelContainer.new()
	map_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_container.add_theme_stylebox_override("panel", _make_panel_style(Color(0.1, 0.1, 0.15, 0.9)))
	center.add_child(map_container)

	_village_map = GridContainer.new()
	_village_map.columns = village_map_size.x
	_village_map.add_theme_constant_override("h_separation", 2)
	_village_map.add_theme_constant_override("v_separation", 2)
	map_container.add_child(_village_map)

	# Создаём сетку тайлов
	_create_village_map_tiles()

# ============================================================
# ПРАВАЯ ПАНЕЛЬ: РАЙОНЫ ДЛЯ ПОСТРОЙКИ
# ============================================================
func _build_right_panel(parent: HBoxContainer) -> void:
	var right: VBoxContainer = VBoxContainer.new()
	right.custom_minimum_size = Vector2(300, 0)
	right.add_theme_constant_override("separation", 8)
	parent.add_child(right)

	var header: Label = _make_label("🔨 ДОСТУПНЫЕ РАЙОНЫ", 20)
	right.add_child(header)

	var hint: Label = Label.new()
	hint.text = "Выберите район, затем тайл"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	right.add_child(hint)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)

	var list: VBoxContainer = VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	# Создаём кнопки для каждого типа района
	for district_type in VillageSystem.DISTRICT_TYPES.keys():
		var data: Dictionary = VillageSystem.DISTRICT_TYPES[district_type]
		var btn: Button = _create_district_button(district_type, data)
		list.add_child(btn)
		_district_buttons.append(btn)

# ============================================================
# НИЗНЯЯ ПАНЕЛЬ: ДЕЙСТВИЯ + ЛОГ
# ============================================================
func _build_bottom_panel(parent: VBoxContainer) -> void:
	var bottom: VBoxContainer = VBoxContainer.new()
	bottom.add_theme_constant_override("separation", 8)
	parent.add_child(bottom)

	# Кнопки действий
	_action_buttons = HBoxContainer.new()
	_action_buttons.add_theme_constant_override("separation", 10)
	bottom.add_child(_action_buttons)

	var claim_btn: Button = _make_action_button("🏠 Захватить", Color(0.3, 0.8, 0.4), _on_claim_clicked)
	var upgrade_btn: Button = _make_action_button("⬆️ Улучшить", Color(0.3, 0.6, 1.0), _on_upgrade_clicked)
	var destroy_btn: Button = _make_action_button("💥 Разрушить", Color(0.9, 0.3, 0.3), _on_destroy_clicked)
	var defend_btn: Button = _make_action_button("🛡️ Защитить", Color(1.0, 0.8, 0.3), _on_defend_clicked)
	var cancel_btn: Button = _make_action_button("❌ Отмена", Color(0.7, 0.7, 0.7), _on_cancel_build)

	_action_buttons.add_child(claim_btn)
	_action_buttons.add_child(upgrade_btn)
	_action_buttons.add_child(destroy_btn)
	_action_buttons.add_child(defend_btn)
	_action_buttons.add_child(cancel_btn)

	# Лог
	_village_log = RichTextLabel.new()
	_village_log.bbcode_enabled = true
	_village_log.fit_content = true
	_village_log.scroll_active = true
	_village_log.custom_minimum_size = Vector2(0, 80)
	_village_log.add_theme_color_override("default_color", Color(0.8, 0.8, 0.8))
	bottom.add_child(_village_log)

# ============================================================
# СОЗДАНИЕ ТАЙЛОВ КАРТЫ
# ============================================================
func _create_village_map_tiles() -> void:
	for child in _village_map.get_children():
		child.queue_free()
	_map_tiles.clear()

	for x in range(village_map_size.x):
		for y in range(village_map_size.y):
			var tile: PanelContainer = PanelContainer.new()
			tile.custom_minimum_size = Vector2(tile_size, tile_size)
			tile.mouse_filter = Control.MOUSE_FILTER_STOP
			tile.add_theme_stylebox_override("panel", _make_tile_style(tile_empty))
			tile.set_meta("tile_pos", Vector2i(x, y))

			var icon: Label = Label.new()
			icon.name = "Icon"
			icon.text = ""
			icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			icon.add_theme_font_size_override("font_size", 24)
			tile.add_child(icon)

			tile.gui_input.connect(_on_tile_input.bind(tile))
			_village_map.add_child(tile)
			_map_tiles.append(tile)

# ============================================================
# КНОПКИ РАЙОНОВ
# ============================================================
func _create_district_button(district_type: String, data: Dictionary) -> Button:
	var btn: Button = Button.new()
	btn.text = "%s %s\n💎%d ✨%d" % [
		_district_icons.get(district_type, "🏗️"),
		data.get("name", ""),
		data.get("cost_emeralds", 0),
		data.get("cost_essences", 0)
	]
	btn.toggle_mode = true
	btn.custom_minimum_size = Vector2(0, 70)
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", accent_color)
	btn.pressed.connect(_on_district_selected.bind(district_type))
	btn.set_meta("district_type", district_type)
	return btn

# ============================================================
# ВЗАИМОДЕЙСТВИЕ
# ============================================================
func _on_tile_input(event: InputEvent, tile: PanelContainer) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var tile_pos: Vector2i = tile.get_meta("tile_pos")
		_select_tile(tile_pos)

func _select_tile(tile_pos: Vector2i) -> void:
	# Сброс подсветки
	for t in _map_tiles:
		var pos: Vector2i = t.get_meta("tile_pos")
		var is_district: bool = _is_tile_occupied(pos)
		t.add_theme_stylebox_override("panel", _make_tile_style(tile_district if is_district else tile_empty))

	_selected_tile = tile_pos

	# Подсветка выбранного
	var idx: int = tile_pos.x * village_map_size.y + tile_pos.y
	if idx < _map_tiles.size():
		_map_tiles[idx].add_theme_stylebox_override("panel", _make_tile_style(tile_selected))

	# Если выбран район — строим
	if _build_mode and _selected_district_type != "":
		_build_district_on_tile(tile_pos)

func _on_district_selected(district_type: String) -> void:
	_selected_district_type = district_type
	_build_mode = true
	_log("🔨 Выбран район: %s. Теперь выберите тайл." % VillageSystem.DISTRICT_TYPES[district_type].get("name", ""))

func _on_cancel_build() -> void:
	_build_mode = false
	_selected_district_type = ""
	for btn in _district_buttons:
		btn.button_pressed = false
	_log("❌ Режим строительства отменён")

func _build_district_on_tile(tile_pos: Vector2i) -> void:
	if _current_village.is_empty():
		return
	if _is_tile_occupied(tile_pos):
		_log("❌ Тайл уже занят!")
		return
	district_build_requested.emit(_current_village, _selected_district_type, tile_pos)
	_build_mode = false
	_selected_district_type = ""
	for btn in _district_buttons:
		btn.button_pressed = false

func _on_claim_clicked() -> void:
	if _current_village.is_empty():
		return
	village_claim_requested.emit(_current_village)

func _on_upgrade_clicked() -> void:
	if _current_village.is_empty():
		return
	var new_level: int = _current_village.get("level", 1) + 1
	if new_level > 5:
		_log("❌ Максимальный уровень достигнут!")
		return
	village_upgrade_requested.emit(_current_village, new_level)

func _on_destroy_clicked() -> void:
	if _current_village.is_empty():
		return
	village_destroy_requested.emit(_current_village)

func _on_defend_clicked() -> void:
	if _current_village.is_empty():
		return
	defend_village_requested.emit(_current_village)

# ============================================================
# ОБНОВЛЕНИЕ ОТОБРАЖЕНИЯ
# ============================================================
func show_village(village: Dictionary) -> void:
	_current_village = village
	_refresh_info()
	_refresh_map()
	_refresh_districts()
	show()

func _refresh_info() -> void:
	if _current_village.is_empty():
		return

	var data: Dictionary = village_system.get_village_data(_current_village) if village_system else {}

	_village_name_label.text = "Название: %s" % data.get("level_name", "Деревня")
	_village_level_label.text = "Уровень: %d / 5" % data.get("level", 1)
	_village_owner_label.text = "Владелец: %s" % ("Вы" if data.get("is_home") else "—" if data.get("owner") == null else "Другой")
	_influence_label.text = "Влияние: %d / 100" % data.get("influence", 0)
	_quests_label.text = "Квесты: %d / 3" % data.get("quests_completed", 0)
	_defense_label.text = "Защита: +%d" % data.get("defense_bonus", 0)
	_income_label.text = "Доход: %d 💎/ход" % int(5 * data.get("income_multiplier", 1.0))
	_trader_label.text = "Торговец: каждые %d ходов" % data.get("trader_interval", 10)

	var max_districts: int = VillageSystem.VILLAGE_LEVELS.get(data.get("level", 1), {}).get("max_districts", 3)
	_districts_count_label.text = "Районы: %d / %d" % [data.get("districts", []).size() if data.has("districts") else 0, max_districts]

func _refresh_map() -> void:
	_create_village_map_tiles()
	if _current_village.is_empty():
		return

	var center: Vector2i = _current_village.get("center", Vector2i(0, 0))
	var districts: Array = _current_village.get("districts", [])

	for tile in _map_tiles:
		var local_pos: Vector2i = tile.get_meta("tile_pos")
		var world_pos: Vector2i = center + local_pos - Vector2i(village_map_size.x / 2, village_map_size.y / 2)

		# Центр деревни
		if local_pos == Vector2i(village_map_size.x / 2, village_map_size.y / 2):
			tile.add_theme_stylebox_override("panel", _make_tile_style(tile_center))
			var icon: Label = tile.get_node("Icon")
			icon.text = "🏘️"
			continue

		# Районы
		for district in districts:
			if district.get("tile") == world_pos:
				tile.add_theme_stylebox_override("panel", _make_tile_style(tile_district))
				var icon: Label = tile.get_node("Icon")
				icon.text = _district_icons.get(district.get("type", ""), "🏗️")
				break

func _refresh_districts() -> void:
	# Очистить список
	for child in _district_list.get_children():
		child.queue_free()

	if _current_village.is_empty():
		return

	var districts: Array = _current_village.get("districts", [])
	for district in districts:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var icon: Label = Label.new()
		icon.text = _district_icons.get(district.get("type", ""), "🏗️")
		icon.add_theme_font_size_override("font_size", 18)
		row.add_child(icon)

		var name: Label = Label.new()
		name.text = district.get("name", "")
		name.add_theme_font_size_override("font_size", 14)
		row.add_child(name)

		_district_list.add_child(row)

# ============================================================
# ОБРАБОТКА СИГНАЛОВ СИСТЕМЫ
# ============================================================
func _on_village_created(village: Dictionary) -> void:
	_log("🏘️ Новая деревня создана!")

func _on_district_built(village: Dictionary, district: Dictionary, tile: Vector2i) -> void:
	_log("✅ Район '%s' построен!" % district.get("name", ""))
	if village == _current_village:
		_refresh_map()
		_refresh_districts()
		_refresh_info()

func _on_village_upgraded(village: Dictionary, new_level: int) -> void:
	_log("⬆️ Деревня улучшена до уровня %d!" % new_level)
	if village == _current_village:
		_refresh_info()

func _on_bandit_attack(village: Dictionary, wave: int) -> void:
	_log("⚠️ АТАКА ПОБОРНИКОВ! Волна %d!" % wave)
	if village == _current_village:
		# Визуальное предупреждение
		_title_label.add_theme_color_override("font_color", Color(1, 0.3, 0.3))

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ
# ============================================================
func _is_tile_occupied(tile_pos: Vector2i) -> bool:
	if _current_village.is_empty():
		return false
	var center: Vector2i = _current_village.get("center", Vector2i(0, 0))
	var world_pos: Vector2i = center + tile_pos - Vector2i(village_map_size.x / 2, village_map_size.y / 2)
	for district in _current_village.get("districts", []):
		if district.get("tile") == world_pos:
			return true
	return false

func _make_label(text: String, size: int) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", accent_color)
	return lbl

func _make_info_row(label_text: String, value_text: String) -> Label:
	var lbl: Label = Label.new()
	lbl.text = "%s %s" % [label_text, value_text]
	lbl.add_theme_font_size_override("font_size", 16)
	return lbl

func _make_action_button(text: String, color: Color, callback: Callable) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 40)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.add_theme_color_override("font_color", color)
	btn.pressed.connect(callback)
	return btn

func _make_panel_style(bg: Color = panel_color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_border_width_all(2)
	sb.border_color = Color(0.3, 0.3, 0.4, 1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 15
	sb.content_margin_right = 15
	sb.content_margin_top = 15
	sb.content_margin_bottom = 15
	return sb

func _make_tile_style(color: Color) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_border_width_all(1)
	sb.border_color = Color(0.4, 0.4, 0.5, 0.8)
	sb.set_corner_radius_all(3)
	return sb

func _log(message: String) -> void:
	_village_log.text += "\n" + message
	_village_log.scroll_vertical = _village_log.get_v_scroll_bar().max_value

# ============================================================
# ОТКРЫТИЕ / ЗАКРЫТИЕ
# ============================================================
func open_village_ui(village: Dictionary) -> void:
	show_village(village)

func close_village_ui() -> void:
	hide()
	closed.emit()

func is_open() -> bool:
	return is_visible()
