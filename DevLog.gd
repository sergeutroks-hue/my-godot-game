extends Node
# ============================================================
# DEV LOG — ПОДРОБНЫЙ ЛОГ ИГРЫ
# Плохая История Игроков v8.7
# Записывает ВСЁ: ходы, действия, бои, события, ошибки
# Открывается по клавише P, экспорт в user://dev_log.txt
# ============================================================

signal log_opened
signal log_closed
signal log_cleared
signal log_exported(file_path: String)

enum Category {
	SYSTEM, COMBAT, ECONOMY, VILLAGE, BOSS, FAITH, EVENT,
	SEASON, UNIQUE_ITEM, ECOSYSTEM, FACTION, REPUTATION,
	LEGACY, PLAYER, MOB, DICE, GENERAL, DEBUG, ERROR, WARNING
}

enum Level {
	INFO, WARNING, ERROR, SUCCESS, DEBUG
}

const CATEGORY_NAMES: Dictionary = {
	Category.SYSTEM: "⚙️ СИСТЕМА",
	Category.COMBAT: "⚔️ БОЙ",
	Category.ECONOMY: "💰 ЭКОНОМИКА",
	Category.VILLAGE: "🏘️ ДЕРЕВНЯ",
	Category.BOSS: "👹 БОСС",
	Category.FAITH: "🙏 ВЕРА",
	Category.EVENT: "🎲 СОБЫТИЕ",
	Category.SEASON: "🌦️ СЕЗОН",
	Category.UNIQUE_ITEM: "💎 УНИК.ПРЕДМЕТ",
	Category.ECOSYSTEM: "🌿 ЭКОСИСТЕМА",
	Category.FACTION: "⚔️ ФРАКЦИЯ",
	Category.REPUTATION: "⚖️ РЕПУТАЦИЯ",
	Category.LEGACY: "👻 НАСЛЕДИЕ",
	Category.PLAYER: "👤 ИГРОК",
	Category.MOB: "👹 МОБ",
	Category.DICE: "🎲 КУБИКИ",
	Category.GENERAL: "📋 ОБЩЕЕ",
	Category.DEBUG: "🔍 ОТЛАДКА",
	Category.ERROR: "❌ ОШИБКА",
	Category.WARNING: "⚠️ ПРЕДУПР."
}

const CATEGORY_COLORS: Dictionary = {
	Category.SYSTEM: Color(0.4, 0.8, 1.0),
	Category.COMBAT: Color(1.0, 0.5, 0.3),
	Category.ECONOMY: Color(1.0, 0.8, 0.3),
	Category.VILLAGE: Color(0.6, 0.8, 0.4),
	Category.BOSS: Color(0.8, 0.3, 1.0),
	Category.FAITH: Color(1.0, 0.9, 0.4),
	Category.EVENT: Color(0.9, 0.4, 0.9),
	Category.SEASON: Color(0.4, 1.0, 0.6),
	Category.UNIQUE_ITEM: Color(0.3, 0.9, 0.9),
	Category.ECOSYSTEM: Color(0.5, 0.7, 0.3),
	Category.FACTION: Color(0.7, 0.5, 1.0),
	Category.REPUTATION: Color(1.0, 0.7, 0.3),
	Category.LEGACY: Color(0.6, 0.6, 0.8),
	Category.PLAYER: Color(0.3, 1.0, 0.3),
	Category.MOB: Color(1.0, 0.4, 0.4),
	Category.DICE: Color(0.9, 0.9, 0.9),
	Category.GENERAL: Color(0.8, 0.8, 0.8),
	Category.DEBUG: Color(0.5, 0.5, 0.5),
	Category.ERROR: Color(1.0, 0.2, 0.2),
	Category.WARNING: Color(1.0, 0.8, 0.3)
}

const LEVEL_ICONS: Dictionary = {
	Level.INFO: "ℹ️",
	Level.WARNING: "⚠️",
	Level.ERROR: "❌",
	Level.SUCCESS: "✅",
	Level.DEBUG: "🔍"
}

const MAX_LOG_ENTRIES: int = 5000
const MAX_VISIBLE_ENTRIES: int = 8
const LOG_FILE_PATH: String = "user://dev_log.txt"

var _entries: Array[Dictionary] = []
var _is_open: bool = false
var _log_ui: Control = null
var _mini_chat: VBoxContainer = null
var _filter_enabled: Dictionary = {}
var _search_text: String = ""
var _game_start_time: String = ""

func _ready() -> void:
	for cat in Category.values():
		_filter_enabled[cat] = true
	_game_start_time = Time.get_datetime_string_from_system()
	_create_mini_chat()
	info(Category.SYSTEM, "=== НАЧАЛО ИГРОВОЙ СЕССИИ ===")
	info(Category.SYSTEM, "Время старта: %s" % _game_start_time)
	info(Category.SYSTEM, "DevLog готов. Нажми P для открытия полного лога.")

# ============================================================
# ГЛАВНЫЕ МЕТОДЫ ЗАПИСИ
# ============================================================
func info(category: int, message: String) -> void:
	_write(category, message, Level.INFO)

func warning(category: int, message: String) -> void:
	_write(category, message, Level.WARNING)

func error(category: int, message: String) -> void:
	_write(category, message, Level.ERROR)

func success(category: int, message: String) -> void:
	_write(category, message, Level.SUCCESS)

func debug(category: int, message: String) -> void:
	_write(category, message, Level.DEBUG)

func system(message: String) -> void: info(Category.SYSTEM, message)
func combat(message: String) -> void: info(Category.COMBAT, message)
func economy(message: String) -> void: info(Category.ECONOMY, message)
func village(message: String) -> void: info(Category.VILLAGE, message)
func boss(message: String) -> void: info(Category.BOSS, message)
func faith(message: String) -> void: info(Category.FAITH, message)
func event(message: String) -> void: info(Category.EVENT, message)
func season(message: String) -> void: info(Category.SEASON, message)
func unique_item(message: String) -> void: info(Category.UNIQUE_ITEM, message)
func ecosystem(message: String) -> void: info(Category.ECOSYSTEM, message)
func faction(message: String) -> void: info(Category.FACTION, message)
func reputation(message: String) -> void: info(Category.REPUTATION, message)
func legacy(message: String) -> void: info(Category.LEGACY, message)
func player(message: String) -> void: info(Category.PLAYER, message)
func mob(message: String) -> void: info(Category.MOB, message)
func dice(message: String) -> void: info(Category.DICE, message)
func general(message: String) -> void: info(Category.GENERAL, message)

func _write(category: int, message: String, level: int) -> void:
	var entry: Dictionary = {
		"timestamp": Time.get_time_string_from_system(),
		"datetime": Time.get_datetime_string_from_system(),
		"category": category,
		"level": level,
		"message": message,
		"turn": _get_current_turn(),
		"phase": _get_current_phase()
	}
	_entries.append(entry)
	if _entries.size() > MAX_LOG_ENTRIES:
		_entries.pop_front()
	_update_mini_chat()
	if _is_open and is_instance_valid(_log_ui):
		_refresh_log_ui()
	# Вывод в консоль Godot
	var cat_name: String = CATEGORY_NAMES.get(category, "???")
	var icon: String = LEVEL_ICONS.get(level, "")
	var turn: int = entry["turn"]
	print("%s [%s] Ход %d: %s" % [icon, cat_name, turn, message])

# ============================================================
# МИНИ-ЧАТ В УГЛУ
# ============================================================
func _create_mini_chat() -> void:
	var root: Node = get_tree().root
	var current_scene: Node = root.get_child(root.get_child_count() - 1)
	if not is_instance_valid(current_scene):
		return
	var canvas: CanvasLayer = CanvasLayer.new()
	canvas.name = "DevLogCanvas"
	canvas.layer = 100
	current_scene.add_child(canvas)
	_mini_chat = VBoxContainer.new()
	_mini_chat.name = "MiniChat"
	_mini_chat.position = Vector2(20, 20)
	_mini_chat.size = Vector2(600, 200)
	_mini_chat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(_mini_chat)

func _update_mini_chat() -> void:
	if not is_instance_valid(_mini_chat):
		return
	for child in _mini_chat.get_children():
		child.queue_free()
	var visible: Array[Dictionary] = []
	for entry in _entries:
		if not _filter_enabled.get(entry["category"], true):
			continue
		if entry["level"] == Level.DEBUG:
			continue  # DEBUG не показываем в мини-чате
		if _search_text != "" and _search_text.to_lower() not in entry["message"].to_lower():
			continue
		visible.append(entry)
	var start_idx: int = max(0, visible.size() - MAX_VISIBLE_ENTRIES)
	for i in range(start_idx, visible.size()):
		var entry: Dictionary = visible[i]
		var label: RichTextLabel = RichTextLabel.new()
		label.bbcode_enabled = true
		label.fit_content = true
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cat_color: Color = CATEGORY_COLORS.get(entry["category"], Color.WHITE)
		var icon: String = LEVEL_ICONS.get(entry["level"], "")
		label.text = "[color=%s]%s %s[/color]" % [cat_color.to_html(), icon, entry["message"]]
		_mini_chat.add_child(label)

# ============================================================
# ПОЛНЫЙ ЛОГ (по клавише P)
# ============================================================
func toggle_log() -> void:
	if _is_open:
		_close_log()
	else:
		_open_log()

func _open_log() -> void:
	if is_instance_valid(_log_ui):
		_log_ui.queue_free()
	var root: Node = get_tree().root
	var current_scene: Node = root.get_child(root.get_child_count() - 1)
	if not is_instance_valid(current_scene):
		return
	var canvas: CanvasLayer = CanvasLayer.new()
	canvas.name = "DevLogFull"
	canvas.layer = 200
	current_scene.add_child(canvas)
	_log_ui = _build_log_ui()
	canvas.add_child(_log_ui)
	_is_open = true
	log_opened.emit()
	_refresh_log_ui()

func _close_log() -> void:
	if is_instance_valid(_log_ui):
		_log_ui.queue_free()
		_log_ui = null
	_is_open = false
	log_closed.emit()

func _build_log_ui() -> Control:
	var root: Control = Control.new()
	root.name = "DevLogUI"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.08, 0.97)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 30)
	root.add_child(margin)
	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 15)
	margin.add_child(hbox)
	# Левая панель: фильтры
	var left_panel: VBoxContainer = VBoxContainer.new()
	left_panel.custom_minimum_size = Vector2(280, 0)
	left_panel.add_theme_constant_override("separation", 6)
	hbox.add_child(left_panel)
	var filter_title: Label = Label.new()
	filter_title.text = "🔍 ФИЛЬТРЫ КАТЕГОРИЙ"
	filter_title.add_theme_font_size_override("font_size", 18)
	filter_title.add_theme_color_override("font_color", Color(1, 0.82, 0.4))
	left_panel.add_child(filter_title)
	var btn_all: Button = Button.new()
	btn_all.text = "✅ Все категории"
	btn_all.pressed.connect(_on_filter_all.bind(true))
	left_panel.add_child(btn_all)
	var btn_none: Button = Button.new()
	btn_none.text = "❌ Сбросить все"
	btn_none.pressed.connect(_on_filter_all.bind(false))
	left_panel.add_child(btn_none)
	var btn_debug: CheckBox = CheckBox.new()
	btn_debug.text = "🔍 Показать DEBUG"
	btn_debug.button_pressed = false
	btn_debug.toggled.connect(_on_show_debug_toggled)
	left_panel.add_child(btn_debug)
	var sep: HSeparator = HSeparator.new()
	left_panel.add_child(sep)
	for cat in Category.values():
		var check: CheckBox = CheckBox.new()
		check.text = CATEGORY_NAMES.get(cat, "???")
		check.button_pressed = _filter_enabled.get(cat, true)
		check.toggled.connect(_on_filter_toggled.bind(cat))
		left_panel.add_child(check)
	# Статистика внизу левой панели
	left_panel.add_child(HSeparator.new())
	var stats_lbl: Label = Label.new()
	stats_lbl.name = "LeftStats"
	stats_lbl.add_theme_font_size_override("font_size", 12)
	stats_lbl.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	left_panel.add_child(stats_lbl)
	# Центр: список логов
	var center_panel: VBoxContainer = VBoxContainer.new()
	center_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_panel.add_theme_constant_override("separation", 10)
	hbox.add_child(center_panel)
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 15)
	center_panel.add_child(header)
	var title: Label = Label.new()
	title.text = "📋 ПОДРОБНЫЙ ЛОГ ИГРЫ"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(1, 0.82, 0.4))
	header.add_child(title)
	var count_label: Label = Label.new()
	count_label.name = "CountLabel"
	count_label.add_theme_font_size_override("font_size", 14)
	count_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	header.add_child(count_label)
	header.add_spacer(true)
	var close_btn: Button = Button.new()
	close_btn.text = "✕ Закрыть (P)"
	close_btn.custom_minimum_size = Vector2(150, 40)
	close_btn.pressed.connect(_close_log)
	header.add_child(close_btn)
	# Поиск
	var search_box: HBoxContainer = HBoxContainer.new()
	search_box.add_theme_constant_override("separation", 10)
	center_panel.add_child(search_box)
	var search_label: Label = Label.new()
	search_label.text = "🔎 Поиск:"
	search_box.add_child(search_label)
	var search_input: LineEdit = LineEdit.new()
	search_input.name = "SearchInput"
	search_input.placeholder_text = "Введите текст для поиска..."
	search_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_input.text_changed.connect(_on_search_changed)
	search_box.add_child(search_input)
	# Список логов
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_panel.add_child(scroll)
	var log_list: VBoxContainer = VBoxContainer.new()
	log_list.name = "LogList"
	log_list.add_theme_constant_override("separation", 3)
	scroll.add_child(log_list)
	# Нижняя панель: кнопки
	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 15)
	center_panel.add_child(bottom)
	var clear_btn: Button = Button.new()
	clear_btn.text = "🗑️ Очистить"
	clear_btn.custom_minimum_size = Vector2(150, 40)
	clear_btn.pressed.connect(_on_clear_pressed)
	bottom.add_child(clear_btn)
	var export_btn: Button = Button.new()
	export_btn.text = "💾 Экспорт в файл"
	export_btn.custom_minimum_size = Vector2(200, 40)
	export_btn.add_theme_color_override("font_color", Color(0.4, 1, 0.4))
	export_btn.pressed.connect(_on_export_pressed)
	bottom.add_child(export_btn)
	bottom.add_spacer(true)
	var stats: Label = Label.new()
	stats.name = "StatsLabel"
	stats.add_theme_font_size_override("font_size", 13)
	stats.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	bottom.add_child(stats)
	return root

func _refresh_log_ui() -> void:
	if not is_instance_valid(_log_ui):
		return
	var log_list: VBoxContainer = _log_ui.get_node_or_null("MarginContainer/HBoxContainer/VBoxContainer/ScrollContainer/LogList")
	var count_label: Label = _log_ui.get_node_or_null("MarginContainer/HBoxContainer/VBoxContainer/HBoxContainer/CountLabel")
	var stats_label: Label = _log_ui.get_node_or_null("MarginContainer/HBoxContainer/VBoxContainer/HBoxContainer2/StatsLabel")
	var left_stats: Label = _log_ui.get_node_or_null("MarginContainer/HBoxContainer/VBoxContainer/LeftStats")
	if not is_instance_valid(log_list):
		return
	for child in log_list.get_children():
		child.queue_free()
	var filtered: Array[Dictionary] = []
	for entry in _entries:
		if not _filter_enabled.get(entry["category"], true):
			continue
		if entry["level"] == Level.DEBUG and not _show_debug:
			continue
		if _search_text != "" and _search_text.to_lower() not in entry["message"].to_lower():
			continue
		filtered.append(entry)
	# Показываем последние сначала
	for i in range(filtered.size() - 1, -1, -1):
		var entry: Dictionary = filtered[i]
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var cat_color: Color = CATEGORY_COLORS.get(entry["category"], Color.WHITE)
		var icon: String = LEVEL_ICONS.get(entry["level"], "")
		var time_lbl: Label = Label.new()
		time_lbl.text = entry["timestamp"]
		time_lbl.custom_minimum_size = Vector2(70, 0)
		time_lbl.add_theme_font_size_override("font_size", 11)
		time_lbl.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5))
		row.add_child(time_lbl)
		var turn_lbl: Label = Label.new()
		turn_lbl.text = "Ход %d" % entry["turn"]
		turn_lbl.custom_minimum_size = Vector2(60, 0)
		turn_lbl.add_theme_font_size_override("font_size", 11)
		turn_lbl.add_theme_color_override("font_color", Color(0.6, 0.8, 0.6))
		row.add_child(turn_lbl)
		var cat_lbl: Label = Label.new()
		cat_lbl.text = CATEGORY_NAMES.get(entry["category"], "???")
		cat_lbl.custom_minimum_size = Vector2(140, 0)
		cat_lbl.add_theme_font_size_override("font_size", 11)
		cat_lbl.add_theme_color_override("font_color", cat_color)
		row.add_child(cat_lbl)
		var msg_lbl: RichTextLabel = RichTextLabel.new()
		msg_lbl.bbcode_enabled = true
		msg_lbl.fit_content = true
		msg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		msg_lbl.text = "[color=%s]%s %s[/color]" % [cat_color.to_html(), icon, entry["message"]]
		row.add_child(msg_lbl)
		log_list.add_child(row)
	if is_instance_valid(count_label):
		count_label.text = "(%d / %d записей)" % [filtered.size(), _entries.size()]
	if is_instance_valid(stats_label):
		stats_label.text = "Всего: %d | Отфильтровано: %d | Макс: %d" % [_entries.size(), filtered.size(), MAX_LOG_ENTRIES]
	if is_instance_valid(left_stats):
		var cats_count: Dictionary = {}
		for entry in _entries:
			var cat: int = entry["category"]
			cats_count[cat] = cats_count.get(cat, 0) + 1
		var stats_text: String = "📊 Статистика:\n"
		for cat in Category.values():
			if cats_count.get(cat, 0) > 0:
				stats_text += "%s: %d\n" % [CATEGORY_NAMES.get(cat, "???"), cats_count[cat]]
		left_stats.text = stats_text

var _show_debug: bool = false
func _on_show_debug_toggled(pressed: bool) -> void:
	_show_debug = pressed
	_refresh_log_ui()

func _on_filter_toggled(pressed: bool, category: int) -> void:
	_filter_enabled[category] = pressed
	_refresh_log_ui()
	_update_mini_chat()

func _on_filter_all(enable: bool) -> void:
	for cat in Category.values():
		_filter_enabled[cat] = enable
	_refresh_log_ui()
	_update_mini_chat()

func _on_search_changed(new_text: String) -> void:
	_search_text = new_text
	_refresh_log_ui()

func _on_clear_pressed() -> void:
	_entries.clear()
	_refresh_log_ui()
	_update_mini_chat()
	log_cleared.emit()
	info(Category.SYSTEM, "Лог очищен пользователем")

func _on_export_pressed() -> void:
	var file: FileAccess = FileAccess.open(LOG_FILE_PATH, FileAccess.WRITE)
	if not is_instance_valid(file):
		error(Category.SYSTEM, "Ошибка: не удалось создать файл лога")
		return
	# Заголовок
	file.store_string("========================================\n")
	file.store_string("ПОДРОБНЫЙ ЛОГ ИГРЫ\n")
	file.store_string("Плохая История Игроков v8.7\n")
	file.store_string("========================================\n")
	file.store_string("Время старта сессии: %s\n" % _game_start_time)
	file.store_string("Время экспорта: %s\n" % Time.get_datetime_string_from_system())
	file.store_string("Всего записей: %d\n" % _entries.size())
	file.store_string("========================================\n\n")
	# Считаем статистику по категориям
	var cats_count: Dictionary = {}
	for entry in _entries:
		var cat: int = entry["category"]
		cats_count[cat] = cats_count.get(cat, 0) + 1
	file.store_string("--- СТАТИСТИКА ПО КАТЕГОРИЯМ ---\n")
	for cat in Category.values():
		if cats_count.get(cat, 0) > 0:
			file.store_string("%s: %d записей\n" % [CATEGORY_NAMES.get(cat, "???"), cats_count[cat]])
	file.store_string("\n--- ПОЛНЫЙ ЛОГ ---\n\n")
	# Записываем все entries
	for entry in _entries:
		var cat_name: String = CATEGORY_NAMES.get(entry["category"], "???")
		var icon: String = LEVEL_ICONS.get(entry["level"], "")
		var line: String = "[%s] [%s] Ход %d | %s %s\n" % [
			entry["datetime"],
			cat_name,
			entry["turn"],
			icon,
			entry["message"]
		]
		file.store_string(line)
	file.close()
	success(Category.SYSTEM, "Лог экспортирован: %s" % LOG_FILE_PATH)
	log_exported.emit(LOG_FILE_PATH)
	# Показываем путь в мини-чате
	info(Category.SYSTEM, "Файл сохранён: %s" % LOG_FILE_PATH)
	info(Category.SYSTEM, "Скопируй этот файл и пришли мне для анализа")

# ============================================================
# ВВОД (клавиша P)
# ============================================================
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_P:
			toggle_log()
			get_viewport().set_input_as_handled()

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ
# ============================================================
func _get_current_turn() -> int:
	var board: Node = get_node_or_null("/root/Board")
	if is_instance_valid(board) and "current_turn" in board:
		return int(board.get("current_turn"))
	return 0

func _get_current_phase() -> String:
	var turn_order: Node = get_node_or_null("/root/TurnOrderManager")
	if is_instance_valid(turn_order) and turn_order.has_method("get_current_phase_name"):
		return turn_order.call("get_current_phase_name")
	return "—"

func get_entry_count() -> int:
	return _entries.size()

func clear() -> void:
	_entries.clear()
	_update_mini_chat()
	if _is_open:
		_refresh_log_ui()
