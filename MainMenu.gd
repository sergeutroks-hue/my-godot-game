extends Control
# ============================================================
# ГЛАВНОЕ МЕНЮ ИГРЫ
# Плохая История Игроков — Black Edition v7.0
# ============================================================

@onready var btn_start: Button = get_node_or_null("CenterContainer/VBoxContainer/BtnStart")
@onready var btn_bestiary: Button = get_node_or_null("CenterContainer/VBoxContainer/BtnBestiary")
@onready var btn_settings: Button = get_node_or_null("CenterContainer/VBoxContainer/BtnSettings")
@onready var btn_credits: Button = get_node_or_null("CenterContainer/VBoxContainer/BtnCredits")
@onready var btn_quit: Button = get_node_or_null("CenterContainer/VBoxContainer/BtnQuit")

var _modal_root: Control = null

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	if is_instance_valid(btn_start): btn_start.pressed.connect(_on_start_pressed)
	if is_instance_valid(btn_bestiary): btn_bestiary.pressed.connect(_on_bestiary_pressed)
	if is_instance_valid(btn_settings): btn_settings.pressed.connect(_on_settings_pressed)
	if is_instance_valid(btn_credits): btn_credits.pressed.connect(_on_credits_pressed)
	if is_instance_valid(btn_quit): btn_quit.pressed.connect(_on_quit_pressed)
	
	var chat: Node = get_node_or_null("/root/GameChat")
	if is_instance_valid(chat) and chat.has_method("post_system"):
		chat.post_system("Добро пожаловать в Плохую Историю Игроков! Откройте Кодекс, чтобы узнать правила.")
	print("✅ MainMenu загружен")

# ============================================================
# ОБРАБОТЧИКИ КНОПОК
# ============================================================
func _on_start_pressed() -> void:
	var setup_path: String = "res://scenes/GameSetup.tscn"
	var settings: Node = get_node_or_null("/root/GameSettings")
	if is_instance_valid(settings) and settings.get("setup_scene_path") != null:
		var path: String = str(settings.get("setup_scene_path"))
		if not path.is_empty(): setup_path = path
	
	if ResourceLoader.exists(setup_path):
		get_tree().change_scene_to_file(setup_path)
	else:
		print("⚠️ Сцена настройки не найдена: %s" % setup_path)

func _on_bestiary_pressed() -> void:
	var bestiary: Node = get_node_or_null("/root/BestiaryDB")
	if is_instance_valid(bestiary) and bestiary.has_method("open_bestiary"):
		bestiary.call("open_bestiary")

func _on_settings_pressed() -> void:
	_open_settings_modal()

func _on_credits_pressed() -> void:
	_open_codex_modal()

func _on_quit_pressed() -> void:
	get_tree().quit()

# ============================================================
# МОДАЛКА: НАСТРОЙКИ
# ============================================================
func _open_settings_modal() -> void:
	_close_modal()
	_modal_root = Control.new()
	_modal_root.name = "SettingsModal"
	_modal_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_modal_root)
	
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.08, 0.95)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_root.add_child(bg)
	
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 100)
	margin.add_theme_constant_override("margin_right", 100)
	margin.add_theme_constant_override("margin_top", 50)
	margin.add_theme_constant_override("margin_bottom", 50)
	_modal_root.add_child(margin)
	
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 20)
	margin.add_child(vbox)
	
	var title: Label = Label.new()
	title.text = "⚙ НАСТРОЙКИ"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(1, 0.82, 0.4))
	vbox.add_child(title)
	
	var settings: Node = get_node_or_null("/root/GameSettings")
	vbox.add_child(_create_slider("🔊 Общая громкость", 0.0, 1.0, 0.05, settings.get("master_volume") if is_instance_valid(settings) else 0.8, _on_master_volume_changed))
	vbox.add_child(_create_slider("🎵 Музыка", 0.0, 1.0, 0.05, settings.get("music_volume") if is_instance_valid(settings) else 0.6, _on_music_volume_changed))
	vbox.add_child(_create_slider("🔔 Эффекты", 0.0, 1.0, 0.05, settings.get("sfx_volume") if is_instance_valid(settings) else 0.8, _on_sfx_volume_changed))
	
	vbox.add_child(HSeparator.new())
	
	var graphics_label: Label = Label.new()
	graphics_label.text = "🖥️ Графика"
	graphics_label.add_theme_font_size_override("font_size", 20)
	graphics_label.add_theme_color_override("font_color", Color(1, 0.82, 0.4))
	vbox.add_child(graphics_label)
	
	var fullscreen_check: CheckBox = CheckBox.new()
	fullscreen_check.text = "Полноэкранный режим"
	fullscreen_check.button_pressed = bool(settings.get("fullscreen")) if is_instance_valid(settings) else false
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	vbox.add_child(fullscreen_check)
	
	var vsync_check: CheckBox = CheckBox.new()
	vsync_check.text = "Вертикальная синхронизация (VSync)"
	vsync_check.button_pressed = bool(settings.get("vsync_enabled")) if is_instance_valid(settings) else true
	vsync_check.toggled.connect(_on_vsync_toggled)
	vbox.add_child(vsync_check)
	
	vbox.add_child(HSeparator.new())
	
	var btn_panel: HBoxContainer = HBoxContainer.new()
	btn_panel.add_theme_constant_override("separation", 30)
	btn_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(btn_panel)
	
	var save_btn: Button = Button.new()
	save_btn.text = "💾 Сохранить и Применить"
	save_btn.custom_minimum_size = Vector2(250, 50)
	save_btn.pressed.connect(_on_settings_save_pressed)
	btn_panel.add_child(save_btn)
	
	var close_btn: Button = Button.new()
	close_btn.text = "✕ Закрыть (ESC)"
	close_btn.custom_minimum_size = Vector2(250, 50)
	close_btn.pressed.connect(_close_modal)
	btn_panel.add_child(close_btn)

func _create_slider(label_text: String, min_val: float, max_val: float, step_val: float, default_val: float, callback: Callable) -> VBoxContainer:
	var container: VBoxContainer = VBoxContainer.new()
	container.add_theme_constant_override("separation", 5)
	var lbl: Label = Label.new()
	lbl.text = label_text
	lbl.add_theme_font_size_override("font_size", 18)
	container.add_child(lbl)
	var slider: HSlider = HSlider.new()
	slider.min_value = min_val
	slider.max_value = max_val
	slider.step = step_val
	slider.value = default_val
	slider.custom_minimum_size = Vector2(400, 30)
	slider.value_changed.connect(callback)
	container.add_child(slider)
	return container

func _on_master_volume_changed(value: float) -> void:
	var s = get_node_or_null("/root/GameSettings")
	if is_instance_valid(s) and s.has_method("set_master_volume"): s.call("set_master_volume", value)

func _on_music_volume_changed(value: float) -> void:
	var s = get_node_or_null("/root/GameSettings")
	if is_instance_valid(s) and s.has_method("set_music_volume"): s.call("set_music_volume", value)

func _on_sfx_volume_changed(value: float) -> void:
	var s = get_node_or_null("/root/GameSettings")
	if is_instance_valid(s) and s.has_method("set_sfx_volume"): s.call("set_sfx_volume", value)

func _on_fullscreen_toggled(pressed: bool) -> void:
	var s = get_node_or_null("/root/GameSettings")
	if is_instance_valid(s) and s.has_method("set_fullscreen"): s.call("set_fullscreen", pressed)

func _on_vsync_toggled(pressed: bool) -> void:
	var s = get_node_or_null("/root/GameSettings")
	if is_instance_valid(s) and s.has_method("set_vsync"): s.call("set_vsync", pressed)

func _on_settings_save_pressed() -> void:
	var s = get_node_or_null("/root/GameSettings")
	if is_instance_valid(s):
		if s.has_method("save_settings"): s.call("save_settings")
		if s.has_method("apply_graphics_settings"): s.call("apply_graphics_settings")
		var chat: Node = get_node_or_null("/root/GameChat")
		if is_instance_valid(chat) and chat.has_method("post_system"):
			chat.post_system("[color=#2ecc71]✓ Настройки сохранены и применены[/color]")

# ============================================================
# МОДАЛКА: КОДЕКС (ГОРИЗОНТАЛЬНЫЕ ВКЛАДКИ + МАКСИМАЛЬНАЯ ДЕТАЛИЗАЦИЯ)
# ============================================================
const CODEX_CHAPTERS: Array = [
	{
		"title": "I. ОСНОВЫ ВЫЖИВАНИЯ",
		"text": "[b]Зачем это знать:[/b] Без контроля этих параметров ваша команда быстро погибнет.\n\n" +
		"• [color=#e57373][b]Голод:[/b][/color] У каждого игрока есть шкала голода. Если пройти 3 хода без еды, персонаж начинает терять 1 HP каждый ход. Еда восстанавливает шкалу.\n" +
		"• [color=#64b5f6][b]Тепло:[/b][/color] В холодных биомах (Горы, Снежная тундра) без источника тепла или статуса «Тепло» персонаж теряет 1 HP за ход.\n" +
		"• [color=#ffd166][b]Цикл дня и ночи:[/b][/color] Каждые 5 раундов наступает Ночь. Мобы становятся агрессивнее, получают бонусы к статам, а видимость снижается.\n" +
		"• [color=#81c784][b]Сон:[/b][/color] Использование Кровати в безопасной зоне полностью восстанавливает HP и сбрасывает шкалу голода.\n" +
		"• [color=#ba68c8][b]Механика Изгоя:[/b][/color] Если игрок атакует союзников или крадёт ресурсы, он получает метку «Изгой». NPC будут отказывать ему в торговле, а некоторые события станут недоступны.\n" +
		"• [color=#f06292][b]Наследие:[/b][/color] Прогресс сохраняется между партиями. Разблокированные классы, артефакты и знания переходят к новым героям."
	},
{
		"title": "II. ИСКУССТВО ВОЙНЫ",
		"text": "[b]Зачем это знать:[/b] Бой пошаговый и тактический. Понимание формул спасает жизнь.\n\n" +
		"• [color=#ffd166][b]Инициатива:[/b][/color] Определяет порядок ходов. Формула: `d6 + SPD` (Скорость). Кто выбросил больше, ходит первым.\n" +
		"• [color=#e57373][b]Расчёт урона:[/b][/color] `Урон = ATK атакующего + результат d6 − DEF защищающегося`. Минимальный урон от обычной атаки всегда равен 1 (если не сработал Блок).\n" +
		"• [color=#4db6ac][b]Критический удар (6 на кубике):[/b][/color] Атака игнорирует защиту (DEF) врага полностью. Наносит максимальный потенциальный урон.\n" +
		"• [color=#90a4ae][b]Промах (1 на кубике):[/b][/color] Действие тратится впустую. Оружие может получить штраф на износ.\n" +
		"• [color=#81c784][b]Очки Действий (ОД):[/b][/color] У каждого персонажа 2-3 ОД на ход. Перемещение, атака или использование предмета тратят 1 ОД.\n" +
		"• [color=#64b5f6][b]Дальний бой:[/b][/color] Эффективен до 2 чанков. За каждый чанк сверх нормы накладывается штраф -1 к урону.\n" +
		"• [color=#ffb74d][b]Арена:[/b][/color] Размер тактической сетки зависит от Скорости (SPD) моба. Препятствия занимают до 35% поля, используйте их для укрытий."
	},
	{
		"title": "III. КЛАССЫ И ПРЕДЫСТОРИИ",
		"text": "[b]Зачем это знать:[/b] Правильный выбор класса и предыстории определяет вашу роль в команде.\n\n" +
		"[b]12 Игровых Классов:[/b] У каждого есть 2 пассивных и 1 активная способность.\n" +
		"• [color=#e57373]Воин[/color]: Танк. Высокая защита, умеет провоцировать врагов.\n" +
		"• [color=#81c784]Лучник[/color]: Дальний бой. Получает бонусы с возвышенностей.\n" +
		"• [color=#64b5f6]Маг[/color]: Контроль толпы. Заморозка, поджог, замедление.\n" +
		"• [color=#ffb74d]Разбойник[/color]: Убийца. Высокий шанс крита, бонус за удары в спину.\n" +
		"• [color=#fff176]Паладин[/color]: Поддержка. Лечение союзников, ауры защиты.\n" +
		"• [color=#ba68c8]Некромант[/color]: Призыватель. Может поднимать павших врагов как миньонов.\n" +
		"• [color=#ef5350]Берсерк[/color]: Чем меньше HP, тем выше его урон и скорость.\n" +
		"• [color=#4db6ac]Друид[/color]: Мастер природы. Трансформация, бонусы в лесных биомах.\n" +
		"• [color=#a1887f]Монах[/color]: Ближний бой без оружия. Создаёт комбо-удары.\n" +
		"• [color=#90a4ae]Варвар[/color]: Грубая сила. Может разрушать препятствия на арене.\n" +
		"• [color=#4fc3f7]Шаман[/color]: Ставит тотемы, дающие стихийные баффы команде.\n" +
		"• [color=#f06292]Бард[/color]: Баффы команды, поднятие морали, уникальные торговые цены.\n\n" +
		"[b]Предыстории:[/b] Дают уникальный пассивный бонус на всю партию. Например: «Забытый герой» (+1 к любому стату), «Ленивый мастер» (крафт занимает 0 действий 1 раз за ход)."
	},
	{
		"title": "IV. МИР И БИОМЫ",
		"text": "[b]Зачем это знать:[/b] Окружение влияет на статы. Игнорирование биома = смерть.\n\n" +
		"Мир разделён на 3 измерения: [color=#81c784]Верхний мир[/color], [color=#e57373]Ад (Незер)[/color], [color=#b39ddb]Край (Энд)[/color].\n\n" +
		"[b]Эффекты биомов Верхнего мира:[/b]\n" +
		"• [b]Болото:[/b] -1 к SPD (Скорости), высокий риск получения статуса «Отравление».\n" +
		"• [b]Густой лес:[/b] -2 к SPD, если на персонаже не надет шлем (ветки мешают обзору).\n" +
		"• [b]Пустыня:[/b] Жара. Песчаные бури снижают точность дальнобойных атак.\n" +
		"• [b]Горы:[/b] Холод. -1 HP за ход без источника тепла или тёплой брони.\n" +
		"• [b]Бледный сад:[/b] Тихая угроза. Высокий шанс появления Варденов и статусов слепоты.\n" +
		"• [b]Равнины:[/b] Стартовый биом. Безопасен, но ресурсы здесь базовые."
	},
	{
		"title": "V. ИНВЕНТАРЬ, КРАФТ И СТРОИТЕЛЬСТВО",
		"text": "[b]Зачем это знать:[/b] Как добывать, хранить и улучшать снаряжение.\n\n" +
		"• [color=#ffd166][b]Инвентарь:[/b][/color] В стиле Minecraft Dungeons. Хранение ресурсов [b]безлимитно[/b]. Интерфейс разделён на вкладки: Ресурсы, Предметы, Артефакты, Чертежи. Перегрузка отсутствует.\n" +
		"• [color=#81c784][b]Крафт:[/b][/color] Доступен [b]ТОЛЬКО[/b] в Деревне или у специальных станций (Верстак, Наковальня). В интерфейсе есть сетка крафта 3x3. Вы не можете крафтить сложные предметы в поле.\n" +
		"• [color=#64b5f6][b]Строительство:[/b][/color] В безопасных зонах можно возводить 7 типов зданий:\n" +
		"  1. [b]Кровать[/b]: Точка сохранения, восстановление HP.\n" +
		"  2. [b]Печь[/b]: Переплавка руды в слитки.\n" +
		"  3. [b]Сундук[/b]: Расширенное хранение для команды.\n" +
		"  4. [b]Верстак[/b]: Открывает продвинутые рецепты крафта.\n" +
		"  5. [b]Наковальня[/b]: Починка и улучшение экипировки.\n" +
		"  6. [b]Стол зачарований[/b]: Наложение случайных положительных модификаторов.\n" +
		"  7. [b]Зельеварка[/b]: Создание зелий лечения и сопротивлений."
	},
	{
		"title": "VI. БЕСТИАРИЙ И МЕХАНИКИ МОБОВ",
		"text": "[b]Зачем это знать:[/b] У каждого врага есть уникальная механика. Знание — половина победы.\n\n" +
		"Мобы делятся на: [b]Мирные, Враждебные, Нейтральные, Элитные (Вестники), Боссы[/b].\n\n" +
		"[b]Уникальные механики:[/b]\n" +
		"• [color=#e57373][b]Крипер:[/b][/color] Если находится в радиусе 1 чанка от игрока в конце его хода → взрывается, нанося урон по площади и игнорируя часть защиты.\n" +
		"• [color=#b39ddb][b]Эндермен:[/b][/color] Нейтрален, пока на него не посмотрят или не атаковали. При получении урона от дальнобойной атаки мгновенно телепортируется к атакующему.\n" +
		"• [color=#ffd166][b]Вестники (Элиты):[/b][/color] Усиленные враги с особыми способностями. [b]Важно:[/b] При их появлении на карте лимит мобов временно увеличивается. Они дают улучшенный лут и много XP.\n" +
		"• [color=#ba68c8][b]Боссы:[/b][/color] Имеют несколько фаз боя. При потере 50% HP меняют поведение или призывают подкрепление."
	},
	{
		"title": "VII. КАРТЫ СУДЬБЫ",
		"text": "[b]Зачем это знать:[/b] Игра динамична. Карты меняют правила прямо во время партии.\n\n" +
		"В начале некоторых ходов или при входе в новые зоны вытягивается Карта Судьбы. Существует 4 основных типа:\n\n" +
		"• [color=#81c784][b]Благословение:[/b][/color] Временные баффы команде, находки редких ресурсов, неожиданная помощь NPC.\n" +
		"• [color=#e57373][b]Проклятие:[/b][/color] Дебаффы (например, «Сломанное оружие»), ухудшение погоды, появление дополнительных патрулей мобов.\n" +
		"• [color=#64b5f6][b]Событие:[/b][/color] Глобальные изменения: смена биома, появление торгового каравана, активация древнего портала.\n" +
		"• [color=#ffd166][b]Сокровище / Ловушка:[/b][/color] Либо сундук с ценным лутом, либо скрытый механизм, наносящий урон или призывающий врагов при наступании на определённые чанки."
	},
	{
		"title": "VIII. ПРАРОДИТЕЛЬ И АРХИТЕКТОР (ИИ-МАСТЕР)",
		"text": "[b]Зачем это знать:[/b] Вы играете не против скрипта, а против адаптивного ИИ-Мастера.\n\n" +
		"• [color=#ffd166][b]Прародитель:[/b][/color] ИИ-ядро игры. Он помнит все смерти ваших персонажей, учится на ваших тактиках и управляет миром. Каждый ход он накапливает [b]Очки Влияния[/b], которые тратит на глобальные события (спавн босса, изменение погоды, закрытие портала).\n\n" +
		"• [color=#64b5f6][b]Архитектор (Наставник):[/b][/color] Внутренняя система контроля. Прежде чем Прародитель внедрит новую идею в игру, Архитектор проверяет её в «Песочнице» по 4 критериям (оценка 0-5):\n" +
		"  1. [color=#81c784]FUN (Веселье):[/color] Насколько это интересно и весело для игроков?\n" +
		"  2. [color=#64b5f6]ПОЛЬЗА:[/color] Продвигает ли это сюжет или тактику вперёд?\n" +
		"  3. [color=#ffd166]ВИЗУАЛ:[/color] Вписывается ли это в стилистику Minecraft Dungeons?\n" +
		"  4. [color=#e57373]БАЛАНС:[/color] Не ломает ли это правила Кодекса и не делает ли игру невозможной?\n\n" +
		"[b]Итог:[/b] Если оценка идеи ниже порога, она отправляется на доработку и [b]не попадает[/b] в вашу текущую партию, сохраняя честность игры."
	}
]

func _open_codex_modal() -> void:
	_close_modal()
	_modal_root = Control.new()
	_modal_root.name = "CodexModal"
	_modal_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_modal_root)
	
	# Фон
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.05, 0.08, 0.97)
	_modal_root.add_child(bg)
	
	# Отступы
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_bottom", 40)
	_modal_root.add_child(margin)
	
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 15)
	margin.add_child(vbox)
	
	# Заголовок
	var title: Label = Label.new()
	title.text = "📜 КОДЕКС: Плохая История Игроков v7.0"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(1, 0.82, 0.4))
	vbox.add_child(title)
	
	# Горизонтальные вкладки (TabContainer)
	var tabs: TabContainer = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", 16)
	vbox.add_child(tabs)
	
	# Генерация вкладок
	for chapter in CODEX_CHAPTERS:
		var tab_vbox: VBoxContainer = VBoxContainer.new()
		tab_vbox.name = chapter["title"]
		tab_vbox.add_theme_constant_override("separation", 10)
		tabs.add_child(tab_vbox)
		
		# Скролл-контейнер ГАРАНТИРУЕТ, что текст не вылезет за пределы экрана
		var scroll: ScrollContainer = ScrollContainer.new()
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		tab_vbox.add_child(scroll)
		
		# RichTextLabel для красивого форматирования (цвета, жирный шрифт)
		var content: RichTextLabel = RichTextLabel.new()
		content.bbcode_enabled = true
		content.fit_content = true
		content.scroll_active = true
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.add_theme_font_size_override("font_size", 16)
		content.add_theme_color_override("default_color", Color(0.9, 0.9, 0.9))
		
		# Форматируем текст: заголовок жирным и цветным, остальной текст с переносами
		content.text = "[b][color=#ffd166]%s[/color][/b]\n\n%s" % [chapter["title"], chapter["text"]]
		
		scroll.add_child(content)
	
	# Кнопка закрытия
	var close_btn: Button = Button.new()
	close_btn.text = "✕ Закрыть (ESC)"
	close_btn.custom_minimum_size = Vector2(200, 48)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_btn.pressed.connect(_close_modal)
	vbox.add_child(close_btn)
	
	print("📜 Кодекс открыт (горизонтальные вкладки, полная версия)")

# ============================================================
# УПРАВЛЕНИЕ МОДАЛКАМИ И ВВОД
# ============================================================
func _close_modal() -> void:
	if is_instance_valid(_modal_root):
		_modal_root.queue_free()
		_modal_root = null

func _unhandled_input(event: InputEvent) -> void:
	# Единая обработка ESC для ЛЮБОЙ открытой модалки (Настройки или Кодекс)
	if event.is_action_pressed("ui_cancel"):
		if is_instance_valid(_modal_root):
			_close_modal()
			get_viewport().set_input_as_handled()
