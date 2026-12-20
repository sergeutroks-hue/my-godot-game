extends Control
# ============================================================
# СЦЕНА НАСТРОЙКИ ПАРТИИ
# Плохая История Игроков — Эпоха Веры v8.7
# Полностью переработан: без крашей, с кнопкой удаления в каждом слоте
# ============================================================

const MIN_PLAYERS: int = 1
const MAX_PLAYERS: int = 4

# Данные слотов
var player_slots: Array[Dictionary] = []

# UI элементы (кэшированные ссылки)
var _player_list_container: VBoxContainer = null
var _start_button: Button = null
var _add_player_button: Button = null
var _player_count_label: Label = null

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	# Гарантируем что корень растянут на весь экран
	if anchors_preset != Control.PRESET_FULL_RECT:
		anchors_preset = Control.PRESET_FULL_RECT
		anchor_right = 1.0
		anchor_bottom = 1.0
		grow_horizontal = Control.GROW_DIRECTION_BOTH
		grow_vertical = Control.GROW_DIRECTION_BOTH
	
	_build_ui()
	_add_player_slot()  # Создаём первого игрока по умолчанию
	_update_ui_state()
	_post_chat("🎭 Экран настройки партии открыт")

# ============================================================
# ЧАТ
# ============================================================
func _post_chat(text: String) -> void:
	var chat: Node = get_node_or_null("/root/GameChat")
	if is_instance_valid(chat) and chat.has_method("post_system"):
		chat.post_system(text)

# ============================================================
# БАЗА ДАННЫХ КЛАССОВ
# ============================================================
func _get_class_db() -> Node:
	return get_node_or_null("/root/CharacterClassDB")

func _get_all_classes() -> Array[String]:
	var db: Node = _get_class_db()
	if is_instance_valid(db) and db.has_method("get_all_classes"):
		var result = db.call("get_all_classes")
		if result is Array:
			return result as Array[String]
	return ["Воин", "Лучник", "Маг", "Плут", "Жрец", "Следопыт",
			"Паладин", "Варвар", "Чародей", "Друид", "Монах", "Бард"]

func _get_all_backgrounds() -> Array[String]:
	var db: Node = _get_class_db()
	if is_instance_valid(db) and db.has_method("get_all_backgrounds"):
		var result = db.call("get_all_backgrounds")
		if result is Array:
			return result as Array[String]
	return ["Благородный", "Бродяга", "Мудрец"]

func _get_class_stats(c_name: String, bg: String) -> Dictionary:
	var db: Node = _get_class_db()
	if is_instance_valid(db) and db.has_method("get_class_stats"):
		var result = db.call("get_class_stats", c_name, bg)
		if result is Dictionary:
			return result
	return {"hp": 10, "atk": 2, "spd": 2, "defense": 0}

func _create_character(c_name: String, bg: String, character_name: String) -> Dictionary:
	var db: Node = _get_class_db()
	if is_instance_valid(db) and db.has_method("create_character"):
		var result = db.call("create_character", c_name, bg, character_name)
		if result is Dictionary:
			return result
	
	# Fallback если CharacterClassDB недоступен
	var stats: Dictionary = _get_class_stats(c_name, bg)
	return {
		"character_name": character_name,
		"class_name": c_name,
		"background": bg,
		"max_hp": int(stats.get("hp", 10)),
		"atk": int(stats.get("atk", 2)),
		"spd": int(stats.get("spd", 2)),
		"defense": int(stats.get("defense", 0))
	}

# ============================================================
# ПОСТРОЕНИЕ UI
# ============================================================
func _build_ui() -> void:
	# Тёмный фон на весь экран
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.08, 0.08, 0.12, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	
	# Основной контейнер с отступами
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 100)
	margin.add_theme_constant_override("margin_right", 100)
	margin.add_theme_constant_override("margin_top", 50)
	margin.add_theme_constant_override("margin_bottom", 50)
	add_child(margin)
	
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 20)
	margin.add_child(vbox)
	
	# Заголовок
	var title: Label = Label.new()
	title.text = "🎭 НАСТРОЙКА ПАРТИИ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color(1, 0.82, 0.4))
	vbox.add_child(title)
	
	var subtitle: Label = Label.new()
	subtitle.text = "Выберите героев для вашего приключения"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7))
	vbox.add_child(subtitle)
	
	var sep: HSeparator = HSeparator.new()
	vbox.add_child(sep)
	
	# Список игроков (скроллируемый)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)
	
	_player_list_container = VBoxContainer.new()
	_player_list_container.add_theme_constant_override("separation", 15)
	_player_list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_player_list_container)
	
	# Панель управления (добавить/убрать)
	var control_panel: HBoxContainer = HBoxContainer.new()
	control_panel.add_theme_constant_override("separation", 20)
	control_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(control_panel)
	
	_add_player_button = Button.new()
	_add_player_button.text = "➕ Добавить игрока"
	_add_player_button.custom_minimum_size = Vector2(200, 50)
	_add_player_button.pressed.connect(_on_add_player_pressed)
	control_panel.add_child(_add_player_button)
	
	
	_player_count_label = Label.new()
	_player_count_label.text = "Игроков: 1"
	_player_count_label.add_theme_font_size_override("font_size", 20)
	_player_count_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	control_panel.add_child(_player_count_label)
	
	# Кнопки действий (Назад / Начать)
	var action_panel: HBoxContainer = HBoxContainer.new()
	action_panel.add_theme_constant_override("separation", 30)
	action_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(action_panel)
	
	var back_button: Button = Button.new()
	back_button.text = "← Назад в меню"
	back_button.custom_minimum_size = Vector2(200, 60)
	back_button.pressed.connect(_on_back_pressed)
	action_panel.add_child(back_button)
	
	_start_button = Button.new()
	_start_button.text = "▶ НАЧАТЬ ИГРУ"
	_start_button.custom_minimum_size = Vector2(250, 60)
	_start_button.add_theme_color_override("font_color", Color(0.4, 1, 0.4))
	_start_button.pressed.connect(_on_start_pressed)
	action_panel.add_child(_start_button)

# ============================================================
# СОЗДАНИЕ СЛОТА ИГРОКА
# ============================================================
func _add_player_slot() -> void:
	if player_slots.size() >= MAX_PLAYERS:
		_post_chat("⚠️ Максимум %d игроков!" % MAX_PLAYERS)
		return
	
	var slot_index: int = player_slots.size()
	var slot_data: Dictionary = {
		"index": slot_index,
		"name": "Игрок %d" % (slot_index + 1),
		"class": _get_default_class(slot_index),
		"background": "Бродяга",
		"container": null,
		"stats_label": null  # Кэшированная ссылка на StatsLabel
	}
	
	var container: PanelContainer = _build_player_slot_ui(slot_data)
	slot_data["container"] = container
	
	# Находим StatsLabel внутри контейнера и кэшируем
	var hbox: HBoxContainer = container.get_child(0) as HBoxContainer
	if is_instance_valid(hbox):
		for child in hbox.get_children():
			if child is Label and child.name == "StatsLabel":
				slot_data["stats_label"] = child
				break
	
	player_slots.append(slot_data)
	_player_list_container.add_child(container)
	_update_ui_state()

func _build_player_slot_ui(slot_data: Dictionary) -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 120)
	panel.name = "PlayerSlot_%d" % slot_data["index"]
	
	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 15)
	panel.add_child(hbox)
	
	# Номер игрока
	var num_label: Label = Label.new()
	num_label.text = "👤 %d" % (slot_data["index"] + 1)
	num_label.add_theme_font_size_override("font_size", 24)
	num_label.add_theme_color_override("font_color", Color(1, 0.82, 0.4))
	num_label.custom_minimum_size = Vector2(80, 0)
	hbox.add_child(num_label)
	
	# Имя героя
	var name_edit: LineEdit = LineEdit.new()
	name_edit.text = slot_data["name"]
	name_edit.custom_minimum_size = Vector2(200, 0)
	name_edit.placeholder_text = "Имя героя"
	name_edit.text_changed.connect(_on_player_name_changed.bind(slot_data["index"]))
	hbox.add_child(name_edit)
	
	# Класс
	var class_option: OptionButton = OptionButton.new()
	class_option.custom_minimum_size = Vector2(200, 0)
	var class_list: Array[String] = _get_all_classes()
	for c_name: String in class_list:
		class_option.add_item(c_name)
	var current_class_idx: int = class_list.find(slot_data["class"])
	if current_class_idx >= 0:
		class_option.selected = current_class_idx
	class_option.item_selected.connect(_on_class_changed.bind(slot_data["index"]))
	hbox.add_child(class_option)
	
	# Предыстория
	var bg_option: OptionButton = OptionButton.new()
	bg_option.custom_minimum_size = Vector2(200, 0)
	var bg_list: Array[String] = _get_all_backgrounds()
	for bg: String in bg_list:
		bg_option.add_item(bg)
	var current_bg_idx: int = bg_list.find(slot_data["background"])
	if current_bg_idx >= 0:
		bg_option.selected = current_bg_idx
	bg_option.item_selected.connect(_on_background_changed.bind(slot_data["index"]))
	hbox.add_child(bg_option)
	
	# Статы (с именем для поиска)
	var stats_label: Label = Label.new()
	stats_label.name = "StatsLabel"
	stats_label.custom_minimum_size = Vector2(250, 0)
	_update_stats_label(stats_label, slot_data)
	hbox.add_child(stats_label)
	
	# Кнопка удаления (в самом слоте!)
	var delete_btn: Button = Button.new()
	delete_btn.text = "🗑️"
	delete_btn.tooltip_text = "Удалить этого игрока"
	delete_btn.custom_minimum_size = Vector2(50, 40)
	delete_btn.add_theme_color_override("font_color", Color(1, 0.4, 0.4))
	delete_btn.pressed.connect(_on_delete_player_slot.bind(slot_data["index"]))
	hbox.add_child(delete_btn)
	
	return panel

func _update_stats_label(label: Label, slot_data: Dictionary) -> void:
	if not is_instance_valid(label):
		return
	var stats: Dictionary = _get_class_stats(slot_data["class"], slot_data["background"])
	var hp: int = int(stats.get("hp", 10))
	var atk: int = int(stats.get("atk", 2))
	var spd: int = int(stats.get("spd", 2))
	var defense: int = int(stats.get("defense", 0))
	label.text = "HP:%d ATK:%d SPD:%d DEF:%d" % [hp, atk, spd, defense]
	label.add_theme_color_override("font_color", Color(0.6, 1, 0.6))

func _get_default_class(slot_index: int) -> String:
	var default_classes: Array[String] = ["Воин", "Лучник", "Маг", "Жрец"]
	if slot_index < default_classes.size():
		return default_classes[slot_index]
	return "Воин"

# ============================================================
# ОБНОВЛЕНИЕ СТАТОВ СЛОТА (БЕЗОПАСНОЕ)
# ============================================================
func _refresh_slot_stats(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= player_slots.size():
		return
	
	var slot_data: Dictionary = player_slots[slot_index]
	
	# Используем кэшированную ссылку
	var stats_label: Label = slot_data.get("stats_label")
	if is_instance_valid(stats_label):
		_update_stats_label(stats_label, slot_data)
		return
	
	# Fallback: ищем вручную
	var container: PanelContainer = slot_data.get("container")
	if not is_instance_valid(container):
		return
	
	var hbox: HBoxContainer = container.get_child(0) as HBoxContainer
	if not is_instance_valid(hbox):
		return
	
	for child in hbox.get_children():
		if child is Label and child.name == "StatsLabel":
			_update_stats_label(child, slot_data)
			slot_data["stats_label"] = child  # Кэшируем
			break

# ============================================================
# ОБРАБОТЧИКИ ИЗМЕНЕНИЙ
# ============================================================
func _on_player_name_changed(new_text: String, slot_index: int) -> void:
	if slot_index >= 0 and slot_index < player_slots.size():
		player_slots[slot_index]["name"] = new_text

func _on_class_changed(class_idx: int, slot_index: int) -> void:
	if slot_index < 0 or slot_index >= player_slots.size():
		return
	var class_list: Array[String] = _get_all_classes()
	if class_idx >= 0 and class_idx < class_list.size():
		player_slots[slot_index]["class"] = class_list[class_idx]
		_refresh_slot_stats(slot_index)

func _on_background_changed(bg_idx: int, slot_index: int) -> void:
	if slot_index < 0 or slot_index >= player_slots.size():
		return
	var bg_list: Array[String] = _get_all_backgrounds()
	if bg_idx >= 0 and bg_idx < bg_list.size():
		player_slots[slot_index]["background"] = bg_list[bg_idx]
		_refresh_slot_stats(slot_index)

# ============================================================
# УДАЛЕНИЕ ИГРОКА (БЕЗОПАСНОЕ)
# ============================================================
func _on_delete_player_slot(slot_index: int) -> void:
	"""Удаляет конкретного игрока по индексу. БЕЗ КРАШЕЙ."""
	if player_slots.size() <= MIN_PLAYERS:
		_post_chat("⚠️ Нельзя удалить последнего игрока!")
		return
	
	if slot_index < 0 or slot_index >= player_slots.size():
		return
	
	# Сохраняем имя для сообщения
	var removed_name: String = player_slots[slot_index].get("name", "???")
	
	# 1. Удаляем из массива данных
	player_slots.remove_at(slot_index)
	
	# 2. Перестраиваем весь UI (это надёжнее чем пытаться удалить один узел)
	_rebuild_player_slots()
	
	_post_chat("🗑️ Игрок '%s' удалён. Осталось: %d" % [removed_name, player_slots.size()])


func _rebuild_player_slots() -> void:
	"""Полностью перестраивает UI слотов с правильными индексами."""
	# 1. Сохраняем данные
	var saved_data: Array[Dictionary] = []
	for slot_data in player_slots:
		saved_data.append({
			"name": slot_data.get("name", "Игрок"),
			"class": slot_data.get("class", "Воин"),
			"background": slot_data.get("background", "Бродяга")
		})
	
	# 2. Очищаем UI
	for child in _player_list_container.get_children():
		child.queue_free()
	
	# 3. Очищаем массив
	player_slots.clear()
	
	# 4. Пересоздаём с правильными индексами
	for i in range(saved_data.size()):
		var slot_data: Dictionary = {
			"index": i,
			"name": saved_data[i]["name"],
			"class": saved_data[i]["class"],
			"background": saved_data[i]["background"],
			"container": null,
			"stats_label": null
		}
		var container: PanelContainer = _build_player_slot_ui(slot_data)
		slot_data["container"] = container
		
		# Кэшируем StatsLabel
		var hbox: HBoxContainer = container.get_child(0) as HBoxContainer
		if is_instance_valid(hbox):
			for child in hbox.get_children():
				if child is Label and child.name == "StatsLabel":
					slot_data["stats_label"] = child
					break
		
		player_slots.append(slot_data)
		_player_list_container.add_child(container)
	
	# 5. Обновляем состояние UI
	_update_ui_state()

# ============================================================
# КНОПКИ УПРАВЛЕНИЯ
# ============================================================
func _on_add_player_pressed() -> void:
	_add_player_slot()
	_post_chat("➕ Добавлен игрок %d" % player_slots.size())

func _on_back_pressed() -> void:
	_post_chat("← Возврат в главное меню")
	var settings: Node = get_node_or_null("/root/GameSettings")
	if is_instance_valid(settings):
		var menu_path: String = ""
		if settings.has_method("get"):
			var val = settings.get("menu_scene_path")
			if val != null:
				menu_path = str(val)
		if not menu_path.is_empty() and ResourceLoader.exists(menu_path):
			get_tree().change_scene_to_file(menu_path)
			return
	get_tree().quit()

func _on_start_pressed() -> void:
	if player_slots.is_empty():
		_post_chat("❌ Добавьте хотя бы одного игрока!")
		return
	
	# Собираем данные партии
	var local_party_data: Array = []
	for slot: Dictionary in player_slots:
		var character_data: Dictionary = _create_character(
			slot.get("class", "Воин"),
			slot.get("background", "Бродяга"),
			slot.get("name", "Игрок")
		)
		if not character_data.is_empty():
			local_party_data.append(character_data)
	
	# Сохраняем в GameSettings
	var settings: Node = get_node_or_null("/root/GameSettings")
	if is_instance_valid(settings):
		if settings.has_method("set_party_data"):
			settings.call("set_party_data", local_party_data)
		elif settings.has_method("set"):
			settings.set("party_data", local_party_data)
	
	_post_chat("✅ Партия создана: %d героев" % local_party_data.size())
	for character: Dictionary in local_party_data:
		_post_chat("  • %s (%s, %s)" % [
			str(character.get("character_name", "???")),
			str(character.get("class_name", "???")),
			str(character.get("background", "???"))
		])
	
	# Переход в игру
	var game_path: String = "res://scenes/Main.tscn"
	if is_instance_valid(settings):
		var val = null
		if settings.has_method("get"):
			val = settings.get("game_scene_path")
		if val != null:
			var path: String = str(val)
			if not path.is_empty() and ResourceLoader.exists(path):
				game_path = path
	
	if ResourceLoader.exists(game_path):
		get_tree().change_scene_to_file(game_path)
	else:
		_post_chat("❌ Игровая сцена не найдена: %s" % game_path)

# ============================================================
# ОБНОВЛЕНИЕ UI
# ============================================================
func _update_ui_state() -> void:
	var count: int = player_slots.size()
	
	if is_instance_valid(_player_count_label):
		_player_count_label.text = "Игроков: %d / %d" % [count, MAX_PLAYERS]
	
	if is_instance_valid(_add_player_button):
		_add_player_button.disabled = count >= MAX_PLAYERS
	
	
	if is_instance_valid(_start_button):
		_start_button.disabled = count < MIN_PLAYERS

# ============================================================
# ВВОД
# ============================================================
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
