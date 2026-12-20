extends Node
# ============================================================
# ГЛОБАЛЬНЫЕ НАСТРОЙКИ ИГРЫ
# Плохая История Игроков — Black Edition v7.0
# ============================================================

@warning_ignore("unused_signal")
signal settings_changed()
@warning_ignore("unused_signal")
signal volume_changed(bus_name: String, value: float)
@warning_ignore("unused_signal")
signal graphics_changed()
signal party_data_updated()

const SETTINGS_FILE_PATH: String = "user://game_settings.cfg"
const DEFAULT_MASTER_VOLUME: float = 0.8
const DEFAULT_MUSIC_VOLUME: float = 0.6
const DEFAULT_SFX_VOLUME: float = 0.8
const DEFAULT_VOICES_VOLUME: float = 0.9

# ============================================================
# ПУТИ К СЦЕНАМ
# ============================================================
@export_group("Пути к сценам")
@export var menu_scene_path: String = "res://scenes/MainMenu.tscn"
@export var setup_scene_path: String = "res://scenes/GameSetup.tscn"
@export var game_scene_path: String = "res://scenes/Main.tscn"
@export var codex_scene_path: String = "res://scenes/CodexScreen.tscn"
@export var settings_scene_path: String = "res://scenes/SettingsScreen.tscn"
@export var inventory_panel_scene_path: String = "res://scenes/PlayerInventoryPanel.tscn"
@export var battle_scene_path: String = "res://scenes/BattleScene.tscn"

# ============================================================
# ЗВУК
# ============================================================
@export_group("Звук")
@export_range(0.0, 1.0, 0.05) var master_volume: float = DEFAULT_MASTER_VOLUME
@export_range(0.0, 1.0, 0.05) var music_volume: float = DEFAULT_MUSIC_VOLUME
@export_range(0.0, 1.0, 0.05) var sfx_volume: float = DEFAULT_SFX_VOLUME
@export_range(0.0, 1.0, 0.05) var voices_volume: float = DEFAULT_VOICES_VOLUME
@export var mute_all: bool = false

# ============================================================
# ГРАФИКА
# ============================================================
@export_group("Графика")
@export var fullscreen: bool = true
@export var vsync_enabled: bool = true
@export var window_width: int = 1280
@export var window_height: int = 720
@export var texture_quality: int = 2

# ============================================================
# ИГРОВЫЕ НАСТРОЙКИ
# ============================================================
@export_group("Игровые настройки")
@export_range(1, 8) var player_count: int = 1
@export var difficulty: int = 1
@export var fate_cards_enabled: bool = true
@export var pvp_enabled: bool = false
@export var auto_save_enabled: bool = true
@export var show_tutorials: bool = true

# ============================================================
# ДАННЫЕ ПАРТИИ
# ============================================================
@export_group("Данные партии")
var party_data: Array = []
var current_biome: String = "PLAINS"
var current_dimension: int = 0
var game_seed: int = 0

var _config: ConfigFile = null
var _is_loading: bool = false

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _ready() -> void:
	print("⚙️ GameSettings: Инициализация...")
	
	# ✅ АВТОМАТИЧЕСКОЕ ОПРЕДЕЛЕНИЕ РАЗМЕРА ЭКРАНА
	var screen_size: Vector2i = DisplayServer.screen_get_size()
	print("🖥️ Обнаружен экран: %dx%d" % [screen_size.x, screen_size.y])
	window_width = screen_size.x
	window_height = screen_size.y
	
	# Генерируем новый сид, если не задан
	if game_seed == 0:
		game_seed = randi()
		print("🎲 Новый сид мира: %d" % game_seed)
	
	# Загружаем сохранённые настройки
	_load_settings()
	
	# ✅ ПРИМЕНЯЕМ НАСТРОЙКИ С ЗАДЕРЖКОЙ В 1 КАДР
	# Это критически важно — иначе Godot перезапишет наши настройки
	call_deferred("_apply_graphics_settings")
	
	print("✅ GameSettings: Готов к работе")
	print(" • Главное меню: %s" % menu_scene_path)
	print(" • Настройка партии: %s" % setup_scene_path)
	print(" • Игровая сцена: %s" % game_scene_path)
	print(" • Размер окна: %dx%d" % [window_width, window_height])
	print(" • Полный экран: %s" % str(fullscreen))

# ============================================================
# СОХРАНЕНИЕ НАСТРОЕК
# ============================================================
func save_settings() -> void:
	_config = ConfigFile.new()
	_config.set_value("scenes", "menu", menu_scene_path)
	_config.set_value("scenes", "setup", setup_scene_path)
	_config.set_value("scenes", "game", game_scene_path)
	_config.set_value("audio", "master", master_volume)
	_config.set_value("audio", "music", music_volume)
	_config.set_value("audio", "sfx", sfx_volume)
	_config.set_value("graphics", "fullscreen", fullscreen)
	_config.set_value("graphics", "vsync", vsync_enabled)
	_config.set_value("graphics", "width", window_width)
	_config.set_value("graphics", "height", window_height)
	_config.set_value("game", "player_count", player_count)
	var error: int = _config.save(SETTINGS_FILE_PATH)
	if error == OK:
		print("💾 Настройки сохранены")

# ============================================================
# ЗАГРУЗКА НАСТРОЕК
# ============================================================
func _load_settings() -> void:
	_is_loading = true
	if not FileAccess.file_exists(SETTINGS_FILE_PATH):
		_is_loading = false
		return
	_config = ConfigFile.new()
	var error: int = _config.load(SETTINGS_FILE_PATH)
	if error != OK:
		_is_loading = false
		return
	
	menu_scene_path = str(_config.get_value("scenes", "menu", menu_scene_path))
	setup_scene_path = str(_config.get_value("scenes", "setup", setup_scene_path))
	game_scene_path = str(_config.get_value("scenes", "game", game_scene_path))
	master_volume = float(_config.get_value("audio", "master", DEFAULT_MASTER_VOLUME))
	music_volume = float(_config.get_value("audio", "music", DEFAULT_MUSIC_VOLUME))
	sfx_volume = float(_config.get_value("audio", "sfx", DEFAULT_SFX_VOLUME))
	fullscreen = bool(_config.get_value("graphics", "fullscreen", true))
	vsync_enabled = bool(_config.get_value("graphics", "vsync", true))
	var saved_width: int = int(_config.get_value("graphics", "width", 1280))
	var saved_height: int = int(_config.get_value("graphics", "height", 720))
	if saved_width > 0 and saved_height > 0:
		window_width = saved_width
		window_height = saved_height
	player_count = int(_config.get_value("game", "player_count", 1))
	_is_loading = false
	print("✅ GameSettings: Настройки загружены")

# ============================================================
# ПРИМЕНЕНИЕ ГРАФИЧЕСКИХ НАСТРОЕК (ЕДИНСТВЕННАЯ ФУНКЦИЯ!)
# ============================================================
func _apply_graphics_settings() -> void:
	print("🔄 Применяем графические настройки...")
	
	# 1. Громкость
	_set_bus_volume("Master", master_volume)
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("SFX", sfx_volume)
	
	# 2. VSync
	var vsync_mode: int = DisplayServer.VSYNC_ENABLED if vsync_enabled else DisplayServer.VSYNC_DISABLED
	DisplayServer.window_set_vsync_mode(vsync_mode)
	
	# 3. Режим окна
	if fullscreen:
		# Пробуем несколько режимов для надёжности
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		print("✅ Режим: ПОЛНЫЙ ЭКРАН")
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var w: int = int(window_width)
		var h: int = int(window_height)
		DisplayServer.window_set_size(Vector2i(w, h))
		var screen_size: Vector2i = DisplayServer.screen_get_size()
		var window_pos: Vector2i = Vector2i(
			int((screen_size.x - w) / 2.0),
			int((screen_size.y - h) / 2.0)
		)
		DisplayServer.window_set_position(window_pos)
		print("✅ Режим: ОКНО %dx%d" % [w, h])

# ============================================================
# ПУБЛИЧНЫЕ МЕТОДЫ ДЛЯ НАСТРОЕК
# ============================================================
func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	_set_bus_volume("Master", master_volume)
	if not _is_loading:
		volume_changed.emit("Master", master_volume)

func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	_set_bus_volume("Music", music_volume)
	if not _is_loading:
		volume_changed.emit("Music", music_volume)

func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	_set_bus_volume("SFX", sfx_volume)
	if not _is_loading:
		volume_changed.emit("SFX", sfx_volume)

func set_fullscreen(value: bool) -> void:
	fullscreen = value
	_apply_graphics_settings()
	if not _is_loading:
		graphics_changed.emit()

func set_vsync(value: bool) -> void:
	vsync_enabled = value
	_apply_graphics_settings()
	if not _is_loading:
		graphics_changed.emit()

# ============================================================
# ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ ДЛЯ ЗВУКА (С ЗАЩИТОЙ)
# ============================================================
func _set_bus_volume(bus_name: String, volume: float) -> void:
	var bus_idx: int = AudioServer.get_bus_index(bus_name)
	if bus_idx < 0:
		return  # Шина не существует — пропускаем без ошибки
	
	var clamped_volume: float = clampf(volume, 0.0, 1.0)
	var db_value: float = linear_to_db(maxf(0.0001, clamped_volume))
	AudioServer.set_bus_volume_db(bus_idx, db_value)

func _set_bus_mute(bus_name: String, muted: bool) -> void:
	var bus_idx: int = AudioServer.get_bus_index(bus_name)
	if bus_idx < 0:
		return
	AudioServer.set_bus_mute(bus_idx, muted)

# ============================================================
# ДАННЫЕ ПАРТИИ
# ============================================================
func set_party_data(data: Array) -> void:
	party_data = data
	party_data_updated.emit()

# ============================================================
# ГЛОБАЛЬНОЕ УПРАВЛЕНИЕ (F11 для полного экрана)
# ============================================================
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11:
			fullscreen = not fullscreen
			_apply_graphics_settings()
			save_settings()
			get_viewport().set_input_as_handled()
