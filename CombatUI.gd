class_name CombatUI
extends Control

# ============================================================
# ИНТЕРФЕЙС БОЯ
# Плохая История Игроков v8.7
# Отображает арену, юнитов, инициативу, действия, лог.
# ============================================================

# ============================================================
# СИГНАЛЫ
# ============================================================
signal action_attack(target: Node)
signal action_move(target_tile: Vector2i)
signal action_ability(ability_name: String)
signal action_use_scroll(scroll: ScrollData)
signal action_use_potion(potion: ItemData)
signal action_flee
signal unit_selected(unit: Node)

# ============================================================
# НАСТРОЙКИ В ИНСПЕКТОРЕ
# ============================================================
@export_group("🔗 Связи")
@export var combat_system: CombatSystem = null

@export_group("🎨 Цвета")
@export var panel_bg: Color = Color(0.05, 0.05, 0.08, 0.9)
@export var accent_color: Color = Color(1, 0.82, 0.4)
@export var player_color: Color = Color(0.3, 0.7, 1.0)
@export var enemy_color: Color = Color(1.0, 0.3, 0.3)
@export var slot_bg: Color = Color(0.15, 0.15, 0.2, 0.9)
@export var slot_border: Color = Color(0.5, 0.5, 0.6, 0.8)

@export_group("📐 Размеры")
@export var side_panel_width: int = 280
@export var bottom_panel_height: int = 180
@export var unit_icon_size: int = 64
@export var action_button_size: Vector2 = Vector2(120, 50)

# ============================================================
# ВНУТРЕННИЕ ССЫЛКИ
# ============================================================
var _top_bar: HBoxContainer
var _turn_label: Label
var _phase_label: Label
var _close_button: Button

var _left_panel: VBoxContainer
var _initiative_list: VBoxContainer
var _synergy_list: VBoxContainer

var _right_panel: VBoxContainer
var _selected_unit_name: Label
var _selected_unit_hp: Label
var _selected_unit_stats: RichTextLabel
var _selected_unit_faction: Label

var _bottom_panel: VBoxContainer
var _action_buttons: HBoxContainer
var _combat_log: RichTextLabel

var _selected_unit: Node = null
var _current_action: String = ""  # "move", "attack", "ability"

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	_resolve_combat_system()
	_build_ui()
	_connect_signals()
	set_visible(false)
	print("✅ CombatUI построен")

func _resolve_combat_system() -> void:
	if combat_system != null:
		return
	if has_node("/root/CombatSystem"):
		combat_system = get_node("/root/CombatSystem")
		return
	var parent: Node = get_parent()
	while parent != null:
		if parent is CombatSystem:
			combat_system = parent
			return
		parent = parent.get_parent()
	push_warning("CombatUI: CombatSystem не найден!")

func _connect_signals() -> void:
	if combat_system == null:
		return
	combat_system.combat_started.connect(_on_combat_started)
	combat_system.combat_ended.connect(_on_combat_ended)
	combat_system.unit_turn_started.connect(_on_unit_turn_started)
	combat_system.combat_log_message.connect(_on_combat_log)
	combat_system.faction_synergy_activated.connect(_on_synergy_activated)

# ============================================================
# ПОСТРОЕНИЕ UI
# ============================================================
func _build_ui() -> void:
	anchors_preset = Control.PRESET_FULL_RECT
	mouse_filter = Control.MOUSE_FILTER_STOP

	# Фон затемнения
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0, 0, 0, 0.3)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	# Верхняя панель
	_top_bar = HBoxContainer.new()
	_top_bar.custom_minimum_size = Vector2(0, 50)
	_top_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_top_bar.add_theme_constant_override("separation", 20)
	add_child(_top_bar)

	_turn_label = _make_label("Раунд: 1", 22)
	_top_bar.add_child(_turn_label)

	_phase_label = _make_label("Фаза: Ожидание", 22)
	_phase_label.add_theme_color_override("font_color", accent_color)
	_top_bar.add_child(_phase_label)

	_close_button = Button.new()
	_close_button.text = "✕ Сдаться"
	_close_button.custom_minimum_size = Vector2(150, 40)
	_close_button.pressed.connect(_on_flee_clicked)
	_top_bar.add_child(_close_button)

	# Левая панель (инициатива + синергии)
	_left_panel = VBoxContainer.new()
	_left_panel.custom_minimum_size = Vector2(side_panel_width, 0)
	_left_panel.position = Vector2(10, 60)
	_left_panel.add_theme_constant_override("separation", 10)
	add_child(_left_panel)

	var init_header: Label = _make_label("📊 ИНИЦИАТИВА", 18)
	_left_panel.add_child(init_header)

	_initiative_list = VBoxContainer.new()
	_initiative_list.add_theme_constant_override("separation", 4)
	_left_panel.add_child(_initiative_list)

	var syn_header: Label = _make_label("🔥 СИНЕРГИИ", 18)
	_left_panel.add_child(syn_header)

	_synergy_list = VBoxContainer.new()
	_synergy_list.add_theme_constant_override("separation", 4)
	_left_panel.add_child(_synergy_list)

	# Правая панель (детали выбранного юнита)
	_right_panel = VBoxContainer.new()
	_right_panel.custom_minimum_size = Vector2(side_panel_width, 0)
	_right_panel.position = Vector2(get_viewport().size.x - side_panel_width - 10, 60)
	_right_panel.add_theme_constant_override("separation", 8)
	add_child(_right_panel)

	var sel_header: Label = _make_label("🎯 ВЫБРАННЫЙ ЮНИТ", 18)
	_right_panel.add_child(sel_header)

	_selected_unit_name = _make_label("—", 22)
	_right_panel.add_child(_selected_unit_name)

	_selected_unit_faction = _make_label("", 16)
	_right_panel.add_child(_selected_unit_faction)

	_selected_unit_hp = _make_label("HP: — / —", 18)
	_right_panel.add_child(_selected_unit_hp)

	_selected_unit_stats = RichTextLabel.new()
	_selected_unit_stats.bbcode_enabled = true
	_selected_unit_stats.fit_content = true
	_selected_unit_stats.scroll_active = false
	_selected_unit_stats.custom_minimum_size = Vector2(0, 100)
	_right_panel.add_child(_selected_unit_stats)

	# Нижняя панель (действия + лог)
	_bottom_panel = VBoxContainer.new()
	_bottom_panel.custom_minimum_size = Vector2(0, bottom_panel_height)
	_bottom_panel.position = Vector2(10, get_viewport().size.y - bottom_panel_height - 10)
	_bottom_panel.size.x = get_viewport().size.x - 20
	_bottom_panel.add_theme_constant_override("separation", 8)
	add_child(_bottom_panel)

	_action_buttons = HBoxContainer.new()
	_action_buttons.add_theme_constant_override("separation", 10)
	_bottom_panel.add_child(_action_buttons)

	# Кнопки действий
	_add_action_button("⚔️ Атака", Color(1, 0.4, 0.4), _on_attack_clicked)
	_add_action_button("🚶 Двигаться", Color(0.4, 1, 0.4), _on_move_clicked)
	_add_action_button("✨ Способность", Color(0.4, 0.6, 1), _on_ability_clicked)
	_add_action_button("📜 Свиток", Color(0.8, 0.4, 1), _on_scroll_clicked)
	_add_action_button("🧪 Зелье", Color(0.4, 1, 0.8), _on_potion_clicked)
	_add_action_button("🏃 Сбежать", Color(1, 0.8, 0.3), _on_flee_clicked)

	_combat_log = RichTextLabel.new()
	_combat_log.bbcode_enabled = true
	_combat_log.fit_content = true
	_combat_log.scroll_active = true
	_combat_log.custom_minimum_size = Vector2(0, 80)
	_combat_log.add_theme_color_override("default_color", Color(0.8, 0.8, 0.8))
	_bottom_panel.add_child(_combat_log)

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ ФАБРИКИ
# ============================================================
func _make_label(text: String, size: int) -> Label:
	var lbl: Label = Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", accent_color)
	return lbl

func _add_action_button(text: String, color: Color, callback: Callable) -> void:
	var btn: Button = Button.new()
	btn.text = text
	btn.custom_minimum_size = action_button_size
	btn.add_theme_color_override("font_color", color)
	btn.pressed.connect(callback)
	_action_buttons.add_child(btn)

# ============================================================
# ОБРАБОТКА СОБЫТИЙ БОЯ
# ============================================================
func _on_combat_started(player_units: Array, enemy_units: Array) -> void:
	set_visible(true)
	_combat_log.text = ""
	_log("⚔️ Бой начался!")
	_refresh_initiative()
	_refresh_synergies()

func _on_combat_ended(result: Dictionary) -> void:
	var winner: String = result.get("winner", "unknown")
	if winner == "player":
		_log("🏆 ПОБЕДА!")
	else:
		_log("☠️ ПОРАЖЕНИЕ...")
	_log("Награды: %s" % str(result.get("rewards", {})))

func _on_unit_turn_started(unit: Node) -> void:
	_selected_unit = unit
	_refresh_selected_unit()
	var is_player: bool = combat_system.player_units.has(unit)
	_phase_label.text = "Фаза: %s" % ("Игрок" if is_player else "Враг")
	_log("➡️ Ход: %s" % _get_unit_display_name(unit))

func _on_combat_log(message: String) -> void:
	_log(message)

func _on_synergy_activated(faction: String, level: int) -> void:
	_refresh_synergies()
	_log("🔥 Синергия %s (ур. %d) активирована!" % [faction, level])

func _log(message: String) -> void:
	_combat_log.text += "\n" + message
	# Автопрокрутка вниз
	_combat_log.scroll_vertical = _combat_log.get_v_scroll_bar().max_value

# ============================================================
# ОБНОВЛЕНИЕ ОТОБРАЖЕНИЯ
# ============================================================
func _refresh_initiative() -> void:
	# Очистить список
	for child in _initiative_list.get_children():
		child.queue_free()
	
	if combat_system == null:
		return
	
	for entry in combat_system.initiative_order:
		var unit: Node = entry["unit"]
		var init: int = entry["initiative"]
		var is_player: bool = entry["is_player"]
		
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		
		var name_lbl: Label = Label.new()
		name_lbl.text = _get_unit_display_name(unit)
		name_lbl.add_theme_font_size_override("font_size", 14)
		name_lbl.add_theme_color_override("font_color", player_color if is_player else enemy_color)
		row.add_child(name_lbl)
		
		var init_lbl: Label = Label.new()
		init_lbl.text = str(init)
		init_lbl.add_theme_font_size_override("font_size", 14)
		init_lbl.add_theme_color_override("font_color", accent_color)
		init_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		init_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(init_lbl)
		
		_initiative_list.add_child(row)

func _refresh_synergies() -> void:
	for child in _synergy_list.get_children():
		child.queue_free()
	
	if combat_system == null:
		return
	
	for syn in combat_system.active_synergies:
		var lbl: Label = Label.new()
		lbl.text = "• %s (ур. %d): %s" % [syn.get("faction", "?"), syn.get("level", 1), syn.get("description", "")]
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(0.7, 0.3, 1))
		_synergy_list.add_child(lbl)

func _refresh_selected_unit() -> void:
	if _selected_unit == null:
		_selected_unit_name.text = "—"
		_selected_unit_hp.text = "HP: — / —"
		_selected_unit_stats.text = ""
		_selected_unit_faction.text = ""
		return
	
	_selected_unit_name.text = _get_unit_display_name(_selected_unit)
	var hp: int = _get_stat(_selected_unit, "hp", 0)
	var max_hp: int = _get_stat(_selected_unit, "max_hp", 10)
	_selected_unit_hp.text = "HP: %d / %d" % [hp, max_hp]
	
	var atk: int = _get_stat(_selected_unit, "atk", 0)
	var def: int = _get_stat(_selected_unit, "def", 0)
	var spd: int = _get_stat(_selected_unit, "spd", 0)
	_selected_unit_stats.text = "[b]ATK:[/b] %d  [b]DEF:[/b] %d  [b]SPD:[/b] %d" % [atk, def, spd]
	
	var faction: String = _get_unit_faction(_selected_unit)
	_selected_unit_faction.text = "Фракция: %s" % faction if faction != "" else ""

func _get_unit_display_name(unit: Node) -> String:
	if unit.has_method("get_display_name"):
		return unit.call("get_display_name")
	return unit.name

func _get_unit_faction(unit: Node) -> String:
	if unit.has_method("get_faction"):
		return unit.call("get_faction")
	return ""

func _get_stat(unit: Node, stat: String, default: Variant) -> Variant:
	if unit.has_method("get_stat"):
		return unit.call("get_stat", stat, default)
	return default

# ============================================================
# ДЕЙСТВИЯ ИГРОКА
# ============================================================
func _on_attack_clicked() -> void:
	_current_action = "attack"
	_log("🎯 Выбери цель для атаки")

func _on_move_clicked() -> void:
	_current_action = "move"
	_log("🎯 Выбери тайл для перемещения")

func _on_ability_clicked() -> void:
	_current_action = "ability"
	_log("✨ Выбери способность")

func _on_scroll_clicked() -> void:
	_current_action = "scroll"
	_log("📜 Выбери свиток")

func _on_potion_clicked() -> void:
	_current_action = "potion"
	_log("🧪 Выбери зелье")

func _on_flee_clicked() -> void:
	action_flee.emit()
	_log("🏃 Попытка сбежать...")

# ============================================================
# ВЗАИМОДЕЙСТВИЕ С АРЕНОЙ (вызов из CombatSystem)
# ============================================================
func select_unit(unit: Node) -> void:
	_selected_unit = unit
	_refresh_selected_unit()
	unit_selected.emit(unit)

func select_tile(tile_pos: Vector2i) -> void:
	if _current_action == "move":
		action_move.emit(tile_pos)
		_current_action = ""
	elif _current_action == "attack":
		# Найти юнита на этом тайле
		var target: Node = _find_unit_at_tile(tile_pos)
		if target != null:
			action_attack.emit(target)
			_current_action = ""

func _find_unit_at_tile(tile_pos: Vector2i) -> Node:
	if combat_system == null:
		return null
	for unit in combat_system.all_units:
		if not is_instance_valid(unit):
			continue
		var pos: Vector2i = unit.get_meta("tile_pos", Vector2i(-1, -1))
		if pos == tile_pos:
			return unit
	return null

func show_combat_ended(result: Dictionary) -> void:
	# Показать окно результатов
	var popup: PopupPanel = PopupPanel.new()
	popup.title = "Бой окончен"
	popup.custom_minimum_size = Vector2(400, 300)
	
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	popup.add_child(vbox)
	
	var winner: String = result.get("winner", "unknown")
	var result_lbl: Label = Label.new()
	result_lbl.text = "🏆 %s" % ("ПОБЕДА!" if winner == "player" else "ПОРАЖЕНИЕ...")
	result_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result_lbl.add_theme_font_size_override("font_size", 28)
	result_lbl.add_theme_color_override("font_color", Color(0.3, 1, 0.3) if winner == "player" else Color(1, 0.3, 0.3))
	vbox.add_child(result_lbl)
	
	var rewards: Dictionary = result.get("rewards", {})
	var rewards_lbl: RichTextLabel = RichTextLabel.new()
	rewards_lbl.bbcode_enabled = true
	rewards_lbl.text = "[b]Награды:[/b]\n"
	rewards_lbl.text += "• XP: %d\n" % rewards.get("xp", 0)
	rewards_lbl.text += "• Изумруды: %d\n" % rewards.get("emeralds", 0)
	rewards_lbl.text += "• Эссенции: %d\n" % rewards.get("essences", 0)
	rewards_lbl.text += "• Артефакты: %d\n" % rewards.get("artifacts", 0)
	vbox.add_child(rewards_lbl)
	
	var close_btn: Button = Button.new()
	close_btn.text = "Закрыть"
	close_btn.pressed.connect(func(): popup.queue_free())
	vbox.add_child(close_btn)
	
	add_child(popup)
	popup.popup_centered()
