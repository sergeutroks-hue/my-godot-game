extends RefCounted
class_name Workshop

# ============================================================
# МАСТЕРСКАЯ ПРАРОДИТЕЛЯ
# Хранит черновики, одобренные и материализованные творения.
# Работает в связке с RulesValidator (проверка идей).
# ============================================================

# Состояние мастерской
var _drafts: Dictionary = {}           # Черновики идей
var _approved: Dictionary = {}         # Одобренные идеи
var _materialized: Dictionary = {}     # Материализованные (уже в мире)
var _archive: Dictionary = {}          # Архив отвергнутых

# Ссылка на RulesValidator
var _validator: RefCounted = null

# Путь для сохранения
const WORKSHOP_PATH: String = "user://praroditel_workshop.json"

# ============================================================
# ИНИЦИАЛИЗАЦИЯ
# ============================================================
func _init(validator_ref: RefCounted = null) -> void:
	if is_instance_valid(validator_ref):
		_validator = validator_ref
	else:
		# Создаём валидатор по умолчанию
		_validator = load("res://scripts/architect/RulesValidator.gd").new()
	
	_load_workshop()
	print("🏭 Мастерская загружена: %d черновиков, %d одобренных" % [_drafts.size(), _approved.size()])

# ============================================================
# ПРИЁМ ЧЕРНОВИКА
# ============================================================
func submit_draft(idea_id: String, idea_data: Dictionary) -> Dictionary:
	if idea_id.is_empty():
		return {"success": false, "reason": "Пустой ID идеи"}
	
	# Нормализуем идею через валидатор
	var normalized: Dictionary = _validator.normalize_idea(idea_data)
	normalized["id"] = idea_id
	normalized["submitted_time"] = Time.get_unix_time_from_system()
	normalized["status"] = "DRAFT"
	
	_drafts[idea_id] = normalized
	_save_workshop()
	
	print("📝 Черновик принят: %s" % idea_id)
	return {"success": true, "idea": normalized}

# ============================================================
# ПРОВЕРКА И ОДОБРЕНИЕ ЧЕРНОВИКА
# ============================================================
func evaluate_draft(idea_id: String) -> Dictionary:
	if not _drafts.has(idea_id):
		return {"success": false, "reason": "Черновик не найден"}
	
	var idea: Dictionary = _drafts[idea_id]
	var validation: Dictionary = _validator.validate_idea(idea)
	
	if bool(validation.get("approved", false)):
		# Одобряем
		_approved[idea_id] = idea
		_approved[idea_id]["status"] = "APPROVED"
		_approved[idea_id]["approved_time"] = Time.get_unix_time_from_system()
		_drafts.erase(idea_id)
		_save_workshop()
		print("✅ Идея одобрена: %s" % idea_id)
		return {"success": true, "verdict": "APPROVED", "idea": _approved[idea_id]}
	else:
		# Отклоняем в архив
		_archive[idea_id] = idea
		_archive[idea_id]["status"] = "REJECTED"
		_archive[idea_id]["rejection_reasons"] = validation.get("reasons", [])
		_archive[idea_id]["rejected_time"] = Time.get_unix_time_from_system()
		_drafts.erase(idea_id)
		_save_workshop()
		print("❌ Идея отклонена: %s" % idea_id)
		return {"success": true, "verdict": "REJECTED", "reasons": validation.get("reasons", [])}

# ============================================================
# МАТЕРИАЛИЗАЦИЯ (перенос в реальный мир)
# ============================================================
func materialize_idea(idea_id: String) -> Dictionary:
	if not _approved.has(idea_id):
		return {"success": false, "reason": "Идея не одобрена"}
	
	var idea: Dictionary = _approved[idea_id].duplicate(true)
	idea["status"] = "MATERIALIZED"
	idea["materialized_time"] = Time.get_unix_time_from_system()
	
	_materialized[idea_id] = idea
	_approved.erase(idea_id)
	_save_workshop()
	
	print("✨ Идея материализована: %s" % idea_id)
	return {"success": true, "idea": idea}

# ============================================================
# ПОЛУЧЕНИЕ ИДЕЙ
# ============================================================
func get_draft(idea_id: String) -> Dictionary:
	return _drafts.get(idea_id, {})

func get_approved(idea_id: String) -> Dictionary:
	return _approved.get(idea_id, {})

func get_materialized(idea_id: String) -> Dictionary:
	return _materialized.get(idea_id, {})

func get_archived(idea_id: String) -> Dictionary:
	return _archive.get(idea_id, {})

# ============================================================
# СПИСКИ
# ============================================================
func get_all_drafts() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id: Variant in _drafts.keys():
		result.append(_drafts[id] as Dictionary)
	return result

func get_all_approved() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id: Variant in _approved.keys():
		result.append(_approved[id] as Dictionary)
	return result

func get_all_materialized() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id: Variant in _materialized.keys():
		result.append(_materialized[id] as Dictionary)
	return result

func get_all_archived() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id: Variant in _archive.keys():
		result.append(_archive[id] as Dictionary)
	return result

# ============================================================
# СЛУЧАЙНЫЙ ВЫБОР
# ============================================================
func get_random_approved() -> Dictionary:
	if _approved.is_empty():
		return {}
	var keys: Array = _approved.keys()
	var random_key: Variant = keys[randi() % keys.size()]
	return _approved[random_key] as Dictionary

func get_random_draft() -> Dictionary:
	if _drafts.is_empty():
		return {}
	var keys: Array = _drafts.keys()
	var random_key: Variant = keys[randi() % keys.size()]
	return _drafts[random_key] as Dictionary

# ============================================================
# ФИЛЬТРАЦИЯ ПО ТИПУ
# ============================================================
func get_approved_by_kind(kind: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id: Variant in _approved.keys():
		var idea: Dictionary = _approved[id]
		if str(idea.get("kind", "")).to_upper() == kind.to_upper():
			result.append(idea)
	return result

func get_materialized_by_kind(kind: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for id: Variant in _materialized.keys():
		var idea: Dictionary = _materialized[id]
		if str(idea.get("kind", "")).to_upper() == kind.to_upper():
			result.append(idea)
	return result

# ============================================================
# УДАЛЕНИЕ
# ============================================================
func remove_draft(idea_id: String) -> bool:
	if _drafts.has(idea_id):
		_drafts.erase(idea_id)
		_save_workshop()
		return true
	return false

func remove_approved(idea_id: String) -> bool:
	if _approved.has(idea_id):
		_approved.erase(idea_id)
		_save_workshop()
		return true
	return false

func remove_materialized(idea_id: String) -> bool:
	if _materialized.has(idea_id):
		_materialized.erase(idea_id)
		_save_workshop()
		return true
	return false

# ============================================================
# СТАТИСТИКА
# ============================================================
func get_stats() -> Dictionary:
	return {
		"drafts_count": _drafts.size(),
		"approved_count": _approved.size(),
		"materialized_count": _materialized.size(),
		"archived_count": _archive.size(),
		"total_ideas": _drafts.size() + _approved.size() + _materialized.size() + _archive.size()
	}

# ============================================================
# ОЧИСТКА
# ============================================================
func clear_all() -> void:
	_drafts.clear()
	_approved.clear()
	_materialized.clear()
	_archive.clear()
	_save_workshop()
	print("🗑️ Мастерская очищена")

func clear_drafts() -> void:
	_drafts.clear()
	_save_workshop()

func clear_archived() -> void:
	_archive.clear()
	_save_workshop()

# ============================================================
# СОХРАНЕНИЕ И ЗАГРУЗКА
# ============================================================
func _save_workshop() -> void:
	var file: FileAccess = FileAccess.open(WORKSHOP_PATH, FileAccess.WRITE)
	if not is_instance_valid(file):
		return
	
	var data: Dictionary = {
		"drafts": _drafts,
		"approved": _approved,
		"materialized": _materialized,
		"archive": _archive,
		"saved_time": Time.get_datetime_string_from_system()
	}
	
	file.store_string(JSON.stringify(data, "\t"))
	file.close()

func _load_workshop() -> void:
	if not FileAccess.file_exists(WORKSHOP_PATH):
		return
	
	var file: FileAccess = FileAccess.open(WORKSHOP_PATH, FileAccess.READ)
	if not is_instance_valid(file):
		return
	
	var json: JSON = JSON.new()
	var result: Error = json.parse(file.get_as_text())
	file.close()
	
	if result != OK or not (json.data is Dictionary):
		return
	
	var data: Dictionary = json.data as Dictionary
	_drafts = data.get("drafts", {}) as Dictionary
	_approved = data.get("approved", {}) as Dictionary
	_materialized = data.get("materialized", {}) as Dictionary
	_archive = data.get("archive", {}) as Dictionary
