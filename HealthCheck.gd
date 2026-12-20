extends RefCounted
class_name HealthCheck

# ============================================================
# АНТИВИРУС ПРАРОДИТЕЛЯ
# Проверяет целостность игры, находит проблемы, чинит их.
# ============================================================

const SEVERITY_CRITICAL: String = "CRITICAL"
const SEVERITY_WARNING: String = "WARNING"
const SEVERITY_INFO: String = "INFO"

# Обязательные автозагрузки (пока только ядро)
const REQUIRED_AUTOLOADS: Array[String] = [
	"Praroditel"
]

# Необязательные кирпичики (появятся позже — не считаем их absence ошибкой)
const OPTIONAL_AUTOLOADS: Array[String] = [
	"GameSettings", "BestiaryDB", "GameChat", "CompleteGameData",
	"CraftingSystem", "BuildingSystem", "FateDeckManager", "Board"
]

const REQUIRED_SCENES: Array[String] = [
	"res://scenes/Main.tscn"
]

const OPTIONAL_SCENES: Array[String] = [
	"res://scenes/DraftDimension.tscn",
	"res://scenes/MainMenu.tscn",
	"res://scenes/BattleScene.tscn"
]

var _issues: Array[Dictionary] = []
var _fixed_count: int = 0

# ============================================================
# БЕЗОПАСНЫЙ ДОСТУП К СВОЙСТВАМ УЗЛОВ И РЕСУРСОВ
# ============================================================
func _prop(obj: Object, prop_name: String, default_value: Variant) -> Variant:
	if not is_instance_valid(obj):
		return default_value
	if prop_name in obj:
		return obj.get(prop_name)
	return default_value

func _root() -> Node:
	var main_loop: Object = Engine.get_main_loop()
	if main_loop is SceneTree:
		return (main_loop as SceneTree).root
	return null

func _autoload(autoload_name: String) -> Node:
	var r: Node = _root()
	if not is_instance_valid(r):
		return null
	return r.get_node_or_null(autoload_name)

# ============================================================
# ГЛАВНАЯ ПРОВЕРКА
# ============================================================
func run_full_scan() -> Dictionary:
	_issues.clear()
	_fixed_count = 0
	
	_scan_autoloads()
	_scan_scenes()
	_scan_praroditel()
	_scan_subsystems()
	_scan_world_state()
	_scan_mobs()
	
	return {
		"total_issues": _issues.size(),
		"critical": _count_by_severity(SEVERITY_CRITICAL),
		"warnings": _count_by_severity(SEVERITY_WARNING),
		"info": _count_by_severity(SEVERITY_INFO),
		"fixed": _fixed_count,
		"issues": _issues.duplicate(true)
	}

# ============================================================
# АВТОЗАГРУЗКИ
# ============================================================
func _scan_autoloads() -> void:
	for autoload_name: String in REQUIRED_AUTOLOADS:
		var node: Node = _autoload(autoload_name)
		if is_instance_valid(node):
			_add_issue(SEVERITY_INFO, "Autoload", "%s загружен" % autoload_name)
		else:
			_add_issue(SEVERITY_CRITICAL, "Autoload", "%s НЕ НАЙДЕН!" % autoload_name)
	
	for autoload_name: String in OPTIONAL_AUTOLOADS:
		var node: Node = _autoload(autoload_name)
		if is_instance_valid(node):
			_add_issue(SEVERITY_INFO, "Autoload", "%s загружен" % autoload_name)
		else:
			_add_issue(SEVERITY_INFO, "Autoload", "%s ещё не добавлен (кирпичик)" % autoload_name)

# ============================================================
# СЦЕНЫ
# ============================================================
func _scan_scenes() -> void:
	for scene_path: String in REQUIRED_SCENES:
		if ResourceLoader.exists(scene_path):
			_add_issue(SEVERITY_INFO, "Scene", "%s найдена" % scene_path.get_file())
		else:
			_add_issue(SEVERITY_CRITICAL, "Scene", "%s НЕ НАЙДЕНА!" % scene_path.get_file())
	
	for scene_path: String in OPTIONAL_SCENES:
		if ResourceLoader.exists(scene_path):
			_add_issue(SEVERITY_INFO, "Scene", "%s найдена" % scene_path.get_file())
		else:
			_add_issue(SEVERITY_INFO, "Scene", "%s пока нет (будет позже)" % scene_path.get_file())

# ============================================================
# ПРАРОДИТЕЛЬ
# ============================================================
func _scan_praroditel() -> void:
	var pr: Node = _autoload("Praroditel")
	if not is_instance_valid(pr):
		_add_issue(SEVERITY_CRITICAL, "Praroditel", "Прародитель не загружен!")
		return
	
	var state: String = "UNKNOWN"
	if pr.has_method("get_current_state"):
		state = str(pr.call("get_current_state"))
	_add_issue(SEVERITY_INFO, "Praroditel", "Состояние: %s" % state)
	
	# Очки влияния
	var influence: float = float(_prop(pr, "influence_points", 0.0))
	var max_influence: float = float(_prop(pr, "max_influence", 50.0))
	if influence > max_influence:
		_add_issue(SEVERITY_WARNING, "Praroditel", "Влияние %.1f > %.1f — исправляю" % [influence, max_influence])
		pr.set("influence_points", max_influence)
		_fixed_count += 1
	elif influence < 0.0:
		_add_issue(SEVERITY_WARNING, "Praroditel", "Влияние < 0 — исправляю")
		pr.set("influence_points", 0.0)
		_fixed_count += 1
	else:
		_add_issue(SEVERITY_INFO, "Praroditel", "Влияние: %.1f / %.1f" % [influence, max_influence])
	
	# Баланс судьбы
	var fate: float = float(_prop(pr, "fate_balance", 0.0))
	if absf(fate) > 100.0:
		_add_issue(SEVERITY_WARNING, "Praroditel", "Баланс судьбы %.1f вне диапазона — исправляю" % fate)
		pr.set("fate_balance", clampf(fate, -100.0, 100.0))
		_fixed_count += 1
	else:
		_add_issue(SEVERITY_INFO, "Praroditel", "Баланс судьбы: %.1f" % fate)
	
	var mastery: int = int(_prop(pr, "mastery_points", 0))
	_add_issue(SEVERITY_INFO, "Praroditel", "Мастерство: %d" % mastery)

# ============================================================
# ПОДСИСТЕМЫ
# ============================================================
func _scan_subsystems() -> void:
	var pr: Node = _autoload("Praroditel")
	if not is_instance_valid(pr):
		return
	
	var subsystem_getters: Dictionary = {
		"Storyteller": "get_storyteller",
		"Narrator": "get_narrator",
		"Balance": "get_balance",
		"Memory": "get_memory",          # <-- ИСПРАВЛЕНО: было get_memory_system
		"RulesValidator": "get_rules_validator",
		"ArenaDesigner": "get_arena_designer",
		"EventGenerator": "get_event_generator",
		"Workshop": "get_workshop",
		"Sandbox": "get_sandbox",
		"ErrorLogger": "get_error_logger"
	}
	
	for sub_name: String in subsystem_getters.keys():
		var getter: String = str(subsystem_getters[sub_name])
		if not pr.has_method(getter):
			_add_issue(SEVERITY_WARNING, "Subsystem", "%s: нет метода %s" % [sub_name, getter])
			continue
		var sub: Object = pr.call(getter) as Object
		if is_instance_valid(sub):
			_add_issue(SEVERITY_INFO, "Subsystem", "%s работает" % sub_name)
		else:
			_add_issue(SEVERITY_CRITICAL, "Subsystem", "%s НЕ инициализирован!" % sub_name)

# ============================================================
# СОСТОЯНИЕ МИРА
# ============================================================
func _scan_world_state() -> void:
	var board: Node = _autoload("Board")
	if not is_instance_valid(board):
		var scene_root: Node = null
		var r: Node = _root()
		if is_instance_valid(r):
			var ml: Object = Engine.get_main_loop()
			if ml is SceneTree:
				scene_root = (ml as SceneTree).current_scene
		if is_instance_valid(scene_root):
			board = scene_root.find_child("Board", true, false)
	
	if not is_instance_valid(board):
		_add_issue(SEVERITY_INFO, "World", "Board ещё не создан (кирпичик не добавлен)")
		return
	
	var pawns: Array = _prop(board, "pawns", []) as Array
	for pawn_variant: Variant in pawns:
		var pawn: Node = pawn_variant as Node
		if not is_instance_valid(pawn):
			_add_issue(SEVERITY_WARNING, "World", "Невалидный игрок в pawns")
			continue
		var hp: int = int(_prop(pawn, "current_hp", 1))
		if hp < 0:
			_add_issue(SEVERITY_WARNING, "World", "%s: HP < 0 — исправляю" % pawn.name)
			pawn.set("current_hp", 0)
			_fixed_count += 1
	
	var round_count: int = int(_prop(board, "round_count", 1))
	if round_count < 1:
		_add_issue(SEVERITY_WARNING, "World", "Круг < 1 — исправляю")
		board.set("round_count", 1)
		_fixed_count += 1
	else:
		_add_issue(SEVERITY_INFO, "World", "Круг: %d" % round_count)
	
	var active_mobs: Dictionary = _prop(board, "active_mobs", {}) as Dictionary
	var keys_to_remove: Array = []
	for key: Variant in active_mobs.keys():
		if not is_instance_valid(active_mobs[key]):
			keys_to_remove.append(key)
	if not keys_to_remove.is_empty():
		for key: Variant in keys_to_remove:
			active_mobs.erase(key)
		_fixed_count += keys_to_remove.size()
		_add_issue(SEVERITY_WARNING, "World", "Удалено %d невалидных мобов" % keys_to_remove.size())
	else:
		_add_issue(SEVERITY_INFO, "World", "Активных мобов: %d" % active_mobs.size())

# ============================================================
# МОБЫ (когда появятся .tres)
# ============================================================
func _scan_mobs() -> void:
	var db: Node = _autoload("BestiaryDB")
	if not is_instance_valid(db):
		_add_issue(SEVERITY_INFO, "Mobs", "BestiaryDB ещё не добавлен")
		return
	
	var all_mobs: Array = _prop(db, "all_mobs", []) as Array
	if all_mobs.is_empty():
		_add_issue(SEVERITY_INFO, "Mobs", "Список мобов пуст (ты ещё не добавил .tres)")
		return
	
	for mob_variant: Variant in all_mobs:
		var mob: Resource = mob_variant as Resource
		if not is_instance_valid(mob):
			_add_issue(SEVERITY_WARNING, "Mobs", "Невалидный моб в all_mobs")
			continue
		_validate_mob(mob)
	
	_add_issue(SEVERITY_INFO, "Mobs", "Проверено мобов: %d" % all_mobs.size())

func _validate_mob(mob: Resource) -> void:
	var mob_name: String = str(_prop(mob, "mob_name", "???"))
	var max_hp: int = int(_prop(mob, "max_hp", 0))
	var atk: int = int(_prop(mob, "atk", 0))
	var spd: int = int(_prop(mob, "spd", 0))
	
	if max_hp <= 0:
		_add_issue(SEVERITY_WARNING, "Mob: " + mob_name, "HP <= 0 — исправляю на 1")
		mob.set("max_hp", 1)
		_fixed_count += 1
	if atk < 0:
		_add_issue(SEVERITY_WARNING, "Mob: " + mob_name, "ATK < 0 — исправляю на 0")
		mob.set("atk", 0)
		_fixed_count += 1
	if spd < 0:
		_add_issue(SEVERITY_WARNING, "Mob: " + mob_name, "SPD < 0 — исправляю на 0")
		mob.set("spd", 0)
		_fixed_count += 1
	if max_hp > 100:
		_add_issue(SEVERITY_WARNING, "Mob: " + mob_name, "HP > 100 — возможна имба")
	if atk > 20:
		_add_issue(SEVERITY_WARNING, "Mob: " + mob_name, "ATK > 20 — возможна имба")

# ============================================================
# УТИЛИТЫ
# ============================================================
func _add_issue(severity: String, category: String, message: String) -> void:
	_issues.append({
		"severity": severity,
		"category": category,
		"message": message,
		"timestamp": Time.get_unix_time_from_system()
	})

func _count_by_severity(severity: String) -> int:
	var count: int = 0
	for issue: Dictionary in _issues:
		if str(issue.get("severity", "")) == severity:
			count += 1
	return count

func is_game_healthy() -> bool:
	var result: Dictionary = run_full_scan()
	return int(result.get("critical", 0)) == 0

func get_critical_issues() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for issue: Dictionary in _issues:
		if str(issue.get("severity", "")) == SEVERITY_CRITICAL:
			result.append(issue)
	return result

func get_warnings() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for issue: Dictionary in _issues:
		if str(issue.get("severity", "")) == SEVERITY_WARNING:
			result.append(issue)
	return result

func get_report_text() -> String:
	var critical: int = _count_by_severity(SEVERITY_CRITICAL)
	var warnings: int = _count_by_severity(SEVERITY_WARNING)
	var info: int = _count_by_severity(SEVERITY_INFO)
	
	var text: String = "[b][color=#ffd166]ОТЧЁТ АНТИВИРУСА ПРАРОДИТЕЛЯ[/color][/b]\n\n"
	
	if critical > 0:
		text += "[b][color=#ff6b6d]❌ КРИТИЧЕСКИЕ (%d):[/color][/b]\n" % critical
		for issue: Dictionary in _issues:
			if str(issue.get("severity", "")) == SEVERITY_CRITICAL:
				text += "  • [%s] %s\n" % [issue.get("category", ""), issue.get("message", "")]
		text += "\n"
	
	if warnings > 0:
		text += "[b][color=#f39c12]⚠ ПРЕДУПРЕЖДЕНИЯ (%d):[/color][/b]\n" % warnings
		for issue: Dictionary in _issues:
			if str(issue.get("severity", "")) == SEVERITY_WARNING:
				text += "  • [%s] %s\n" % [issue.get("category", ""), issue.get("message", "")]
		text += "\n"
	
	if info > 0:
		text += "[b][color=#2ecc71]✓ ИНФОРМАЦИЯ (%d):[/color][/b]\n" % info
		for issue: Dictionary in _issues:
			if str(issue.get("severity", "")) == SEVERITY_INFO:
				text += "  • [%s] %s\n" % [issue.get("category", ""), issue.get("message", "")]
		text += "\n"
	
	text += "[b]ИТОГО:[/b] %d ✓ | %d ⚠ | %d ✗\n" % [info, warnings, critical]
	text += "[b]АВТОИСПРАВЛЕНО:[/b] %d\n" % _fixed_count
	
	if critical == 0:
		text += "\n[color=#2ecc71][b]✅ Критических проблем нет![/b][/color]"
	else:
		text += "\n[color=#ff6b6d][b]❌ Критических проблем: %d[/b][/color]" % critical
	
	return text
